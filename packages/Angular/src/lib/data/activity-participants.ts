/**
 * Copyright (c) MemberJunction.com
 * SPDX-License-Identifier: BUSL-1.1
 */
import { CompositeKey, RunView, type EntityRecordNameInput, type IMetadataProvider, type RunViewParams } from '@memberjunction/core';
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
 * came from, in one batched request plus one batched name lookup. Throws with context on failure,
 * so a caller can show "couldn't load" instead of "none" (#542 item 6).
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
    if (connectionID) {
        batch.push({
            EntityName: ACTIVITY_SYNC_CONNECTIONS,
            Fields: ['Name', 'Mailbox', 'OwnerUser'],
            ExtraFilter: `ID = '${EscapeFilterValue(connectionID)}'`,
            ResultType: 'simple',
            CacheLocal: false,
        });
    }
    const results = await RunView.FromMetadataProvider(provider).RunViews(batch, provider.CurrentUser);
    const failed = results.find((r) => !r.Success);
    if (failed || results.length !== batch.length) {
        throw new Error(`Could not load participants for activity ${activityID}: ${failed?.ErrorMessage ?? 'incomplete result'}`);
    }
    const links = (results[0].Results ?? []) as ActivityLinkRow[];
    const mailboxRow = (results[1]?.Results?.[0] ?? null) as ActivityMailbox | null;
    return { Participants: await nameParticipants(links, provider), Mailbox: mailboxRow };
}

/**
 * Gives every link a name. Resolved links are named in one `GetEntityRecordNames` call, which
 * works for any entity a consumer app links (deals, orders) without Common naming it. A record the
 * user cannot read, or a lookup that fails, falls back to the address or the entity name, so the
 * participant still shows.
 */
async function nameParticipants(links: ActivityLinkRow[], provider: IMetadataProvider): Promise<ActivityParticipant[]> {
    const inputs: EntityRecordNameInput[] = [];
    for (const link of links) {
        const entity = link.Entity ? provider.EntityByName(link.Entity) : undefined;
        if (entity && link.RecordID) {
            inputs.push({ EntityName: entity.Name, CompositeKey: CompositeKey.FromURLSegment(entity, link.RecordID) });
        }
    }
    const names = new Map<string, string>();
    if (inputs.length) {
        const results = await provider.GetEntityRecordNames(inputs, provider.CurrentUser);
        for (const r of results) {
            if (r.Success && r.RecordName) names.set(nameKey(r.EntityName, r.CompositeKey.ToCompactURLSegment()), r.RecordName);
        }
    }
    return links.map((link) => {
        const resolved = !!(link.Entity && link.RecordID);
        const name = resolved ? names.get(nameKey(link.Entity ?? '', link.RecordID ?? '')) : undefined;
        return {
            ...link,
            IsResolved: resolved,
            DisplayName: name ?? link.IdentityValue ?? DisplayEntityName(link.Entity) ?? 'Linked record',
        };
    });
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
