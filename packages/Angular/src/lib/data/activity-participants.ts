/**
 * Copyright (c) MemberJunction.com
 * SPDX-License-Identifier: BUSL-1.1
 */
import { CompositeKey, LogError, RunView, type EntityRecordNameInput, type IMetadataProvider, type RunViewParams } from '@memberjunction/core';
import { NormalizeUUID } from '@memberjunction/global';
import { COMMON_ENTITIES } from './entity-names';
import { EscapeFilterValue } from './directory-stats';

/** One Activity Link: a participant (From/To/Cc/Attendee…) or a record the activity is about. */
export interface ActivityLinkRow {
    ID: string;
    Role: string;
    EntityID: string | null;
    RecordID: string | null;
    Entity: string | null;
    IdentityKind: string | null;
    IdentityValue: string | null;
}

/** A link with the name a person reads: the linked record's name, or the raw address it carries. */
export interface ActivityParticipant extends ActivityLinkRow {
    DisplayName: string;
    /** True when the link points at a record that can be opened. */
    IsResolved: boolean;
}

/** The mailbox an activity was synced from, shown because `LoggedByUser` is the sync user (#395). */
export interface ActivityMailbox {
    Name: string;
    Mailbox: string | null;
    OwnerUser: string | null;
}

export interface ActivityContext {
    Participants: ActivityParticipant[];
    Mailbox: ActivityMailbox | null;
}

const LINK_FIELDS: ReadonlyArray<keyof ActivityLinkRow> = ['ID', 'Role', 'EntityID', 'RecordID', 'Entity', 'IdentityKind', 'IdentityValue'];
const ACTIVITY_SYNC_CONNECTIONS = 'MJ_BizApps_Common: Activity Sync Connections';

/**
 * Loads an activity's participants (with record names) and, for a synced activity, the mailbox it
 * came from, in one batched request plus one batched name lookup. Throws with context when the
 * participants cannot be read, so a caller can show "couldn't load" instead of "none" (#542 item 6).
 * The mailbox and the names are extras: their failure is logged and the participants still show.
 */
export async function LoadActivityContext(activityID: string, connectionID: string | null, provider: IMetadataProvider): Promise<ActivityContext> {
    if (!activityID) throw new Error('LoadActivityContext: an activity ID is required');
    const batch: RunViewParams[] = [{
        EntityName: COMMON_ENTITIES.ActivityLink,
        Fields: [...LINK_FIELDS],
        ExtraFilter: `ActivityID = '${EscapeFilterValue(activityID)}'`,
        OrderBy: 'Sequence ASC, __mj_CreatedAt ASC',
        ResultType: 'simple',
        CacheLocal: false,
    }];
    const askMailbox = !!connectionID && canRead(provider, ACTIVITY_SYNC_CONNECTIONS);
    if (askMailbox && connectionID) {
        batch.push({
            EntityName: ACTIVITY_SYNC_CONNECTIONS,
            Fields: ['Name', 'Mailbox', 'OwnerUser'],
            ExtraFilter: `ID = '${EscapeFilterValue(connectionID)}'`,
            ResultType: 'simple',
            CacheLocal: false,
        });
    }
    const [links, mailbox] = await RunView.FromMetadataProvider(provider).RunViews(batch, provider.CurrentUser);
    if (!links?.Success) {
        throw new Error(`Could not load participants for activity ${activityID}: ${links?.ErrorMessage ?? 'no result'}`);
    }
    if (askMailbox && !mailbox?.Success) {
        LogError(`LoadActivityContext: the mailbox of activity ${activityID} could not be read: ${mailbox?.ErrorMessage ?? 'no result'}`);
    }
    const mailboxRow = (mailbox?.Success ? mailbox.Results?.[0] ?? null : null) as ActivityMailbox | null;
    return { Participants: await nameParticipants((links.Results ?? []) as ActivityLinkRow[], provider), Mailbox: mailboxRow };
}

function canRead(provider: IMetadataProvider, entityName: string): boolean {
    const user = provider.CurrentUser;
    return !!user && !!provider.EntityByName(entityName)?.GetUserPermisions(user)?.CanRead;
}

/**
 * Gives every link a name. Resolved links are named in one `GetEntityRecordNames` call, which
 * works for any entity a consumer app links (deals, orders) without Common naming it. A record the
 * user cannot read, or a lookup that fails (logged), falls back to the address or the entity name,
 * so the participant still shows. A link is openable only when its entity is in metadata.
 */
async function nameParticipants(links: ActivityLinkRow[], provider: IMetadataProvider): Promise<ActivityParticipant[]> {
    const inputs: EntityRecordNameInput[] = [];
    const openable = new Set<ActivityLinkRow>();
    for (const link of links) {
        const entity = link.Entity ? provider.EntityByName(link.Entity) : undefined;
        if (entity && link.RecordID) {
            openable.add(link);
            inputs.push({ EntityName: entity.Name, CompositeKey: CompositeKey.FromURLSegment(entity, link.RecordID) });
        }
    }
    const names = await lookupNames(inputs, provider);
    return links.map((link) => {
        const resolved = openable.has(link);
        const name = resolved ? names.get(nameKey(link.Entity ?? '', link.RecordID ?? '')) : undefined;
        return {
            ...link,
            IsResolved: resolved,
            DisplayName: name ?? link.IdentityValue ?? DisplayEntityName(link.Entity) ?? 'Linked record',
        };
    });
}

async function lookupNames(inputs: EntityRecordNameInput[], provider: IMetadataProvider): Promise<Map<string, string>> {
    const names = new Map<string, string>();
    if (!inputs.length) return names;
    try {
        const results = await provider.GetEntityRecordNames(inputs, provider.CurrentUser);
        for (const r of results) {
            if (r.Success && r.RecordName) names.set(nameKey(r.EntityName, r.CompositeKey.ToCompactURLSegment()), r.RecordName);
        }
    } catch (err) {
        LogError(`LoadActivityContext: naming ${inputs.length} linked records failed; showing addresses instead`, undefined, err);
    }
    return names;
}

function nameKey(entityName: string, recordID: string): string {
    return `${entityName.toLowerCase()}|${NormalizeUUID(recordID)}`;
}

/** "MJ_BizApps_Common: Organizations" → "Organizations": the app prefix means nothing to a reader. */
export function DisplayEntityName(entityName: string | null | undefined): string | null {
    if (!entityName) return null;
    const colon = entityName.indexOf(': ');
    return colon >= 0 ? entityName.slice(colon + 2) : entityName;
}

/** The participants in a role group, in the order the drawer lists them. */
export const PARTICIPANT_ROLE_ORDER = ['From', 'Organizer', 'To', 'Cc', 'Bcc', 'Attendee', 'Participant', 'LoggedFor', 'Regarding'] as const;

/** Groups participants by role in {@link PARTICIPANT_ROLE_ORDER}; unknown roles go last. */
export function GroupParticipantsByRole(participants: readonly ActivityParticipant[]): Array<{ Role: string; People: ActivityParticipant[] }> {
    const order: readonly string[] = PARTICIPANT_ROLE_ORDER;
    const groups = new Map<string, ActivityParticipant[]>();
    for (const p of participants) {
        const list = groups.get(p.Role) ?? [];
        list.push(p);
        groups.set(p.Role, list);
    }
    const rank = (role: string): number => (order.includes(role) ? order.indexOf(role) : order.length);
    return [...groups.entries()]
        .sort(([a], [b]) => rank(a) - rank(b))
        .map(([Role, People]) => ({ Role, People }));
}
