/**
 * Axis 5 Inbox Contextual Message Actions for BizApps Common (`@mj-biz-apps/common-server`).
 *
 * Registers three `BaseInboxMessageAction` plugins discovered automatically by MJ Inbox's
 * `InboxMessageActionRegistry` via `MJGlobal.Instance.ClassFactory`:
 *
 *   1. `Common.LinkMessageToPerson` — matches sender email against `MJ_BizApps_Common: Contact Methods`
 *      and `MJ_BizApps_Common: People` under `ctx.ContextUser` and offers 1-click thread linking.
 *   2. `Common.LinkMessageToOrganization` — triggered once a Person is linked on the thread; queries
 *      active `MJ_BizApps_Common: Relationships` and `Person.CurrentOrganizationID` under
 *      `ctx.ContextUser` and offers 1-click Organization linking.
 *   3. `Common.LogPersonCommunication` — triggered once a Person or Organization is linked; renders
 *      Inbox's shared generic typed-input popover (with an explicit consent checkbox) and writes a
 *      manual timeline entry via `ActivityWriter.WriteManual` without ever copying private message
 *      body text automatically.
 *
 * SEAM NOTE: `@memberjunction/inbox-server` is not yet published on the npm edge channel targeted by
 * this repo's lockfile. Following the same optional-seam convention used across BizApps Open Apps,
 * `BaseInboxMessageAction` is stamped with `StampClassName(BaseInboxMessageAction, 'BaseInboxMessageAction')`
 * so `MJGlobal.Instance.ClassFactory` buckets all registrations identically with `@memberjunction/inbox-server`
 * at runtime. Swap the local base declaration to `import { BaseInboxMessageAction, ... } from '@memberjunction/inbox-server'`
 * once `@memberjunction/inbox-server` ships in the target MJ edge release.
 */
import { createHash } from 'node:crypto';
import {
    LogError,
    RunView,
    type DatabaseProviderBase,
    type IMetadataProvider,
    type UserInfo,
} from '@memberjunction/core';
import {
    EscapeSQLString,
    NormalizeUUID,
    RegisterClass,
    RequiresSubclass,
    StampClassName,
    UUIDsEqual,
} from '@memberjunction/global';
import { IsDatabaseProvider } from '@mj-biz-apps/common-entities/provider-utils';
import {
    ACTIVITY_SYNC_ENTITIES,
    ActivityWriter,
    type WriteActivityResult,
    type WriteManualActivityInput,
} from '@mj-biz-apps/common-activity-sync';

/** Maximum direct 1-click Person link offers emitted per message sender address. */
const MAX_PERSON_OFFERS = 3; // keeps Inbox right rail focused when multiple contacts share an address
/** Maximum direct 1-click Organization link offers emitted from linked people. */
const MAX_ORGANIZATION_OFFERS = 3; // avoids cluttering the right rail for multi-board contacts
/** Maximum manual communication log offers emitted per thread. */
const MAX_LOG_COMMUNICATION_OFFERS = 2; // prioritizes primary linked Person / Organization targets
/** Maximum display characters for default communication log title derived from thread subject. */
const MAX_DEFAULT_LOG_TITLE_LENGTH = 200; // fits comfortably inside Activity.Title without truncation noise

const ENTITY_RELATIONSHIPS = 'MJ_BizApps_Common: Relationships';
const LOG_COMMUNICATION_SOURCE_SYSTEM = 'InboxMessageAction';
const LOG_COMMUNICATION_ACTIVITY_TYPE_CODE = 'Email';

export type InboxActionInputFieldType = 'text' | 'textarea' | 'select' | 'checkbox' | 'number' | 'date';

export interface InboxActionInputFieldOption {
    Value: string;
    Label: string;
    Subtitle?: string;
}

export interface InboxActionInputField {
    Name: string;
    Label: string;
    Type: InboxActionInputFieldType;
    Required?: boolean;
    Placeholder?: string;
    HelpText?: string;
    DefaultValue?: string | number | boolean | null;
    Options?: ReadonlyArray<InboxActionInputFieldOption>;
}

export interface InboxMessageActionParticipant {
    Name?: string | null;
    Address?: string | null;
    Role?: string | null;
}

export interface InboxMessageActionLinkedRecord {
    LinkID: string;
    EntityID: string;
    EntityName: string;
    RecordID: string;
    DisplayName?: string | null;
    LinkType: string;
    State?: string;
}

export interface InboxCreateConfirmedLinkParams {
    EntityName: string;
    RecordID: string;
    DisplayName?: string | null;
    MessageID?: string | null;
}

export interface InboxCreatedLinkRef {
    LinkID: string;
    EntityID: string;
    EntityName: string;
    RecordID: string;
    DisplayName?: string | null;
}

export interface InboxMessageActionThreadRef {
    ID: string;
    Subject?: string | null;
}

export interface InboxMessageActionMessageRef {
    ID: string;
    Direction?: string | null;
    SentAt?: Date | string | null;
    ReceivedAt?: Date | string | null;
}

export interface InboxMessageActionContext {
    Provider: IMetadataProvider;
    ContextUser: UserInfo;
    Thread: InboxMessageActionThreadRef;
    Message?: InboxMessageActionMessageRef | null;
    Sender: InboxMessageActionParticipant;
    Participants: ReadonlyArray<InboxMessageActionParticipant>;
    LinkedRecords: ReadonlyArray<InboxMessageActionLinkedRecord>;
    CreateConfirmedLink?: (params: InboxCreateConfirmedLinkParams) => Promise<InboxCreatedLinkRef>;
}

export type InboxMessageActionGroup = 'Link' | 'Log' | 'Create' | 'Workflow';

export interface InboxMessageActionOffer {
    OfferID: string;
    ActionKey: string;
    Label: string;
    Subtitle?: string;
    IconClass: string;
    Group: InboxMessageActionGroup;
    Priority: number;
    AppName: string;
    InputFields?: ReadonlyArray<InboxActionInputField>;
}

export interface InboxMessageActionResult {
    Success: boolean;
    Message?: string;
    ErrorMessage?: string;
    RefreshConnectedRecords?: boolean;
    CreatedLinks?: ReadonlyArray<InboxCreatedLinkRef>;
    CreatedRecordEntityName?: string;
    CreatedRecordID?: string;
}

/**
 * Local seam base matching `@memberjunction/inbox-server`'s `BaseInboxMessageAction`.
 * Stamped with `'BaseInboxMessageAction'` so `MJGlobal.Instance.ClassFactory` discovers
 * subclasses identically across packages.
 */
@RequiresSubclass()
export abstract class BaseInboxMessageAction {
    public abstract readonly ActionKey: string;
    public abstract readonly AppName: string;
    public readonly TriggerEntityNames?: ReadonlyArray<string>;

    public abstract Evaluate(
        ctx: InboxMessageActionContext,
    ): Promise<ReadonlyArray<InboxMessageActionOffer>>;

    public abstract Execute(
        ctx: InboxMessageActionContext,
        offerID: string,
        inputs?: Record<string, unknown>,
    ): Promise<InboxMessageActionResult>;
}

StampClassName(BaseInboxMessageAction, 'BaseInboxMessageAction');

interface PersonRow {
    ID: string;
    DisplayName?: string | null;
    FirstName?: string | null;
    LastName?: string | null;
    Email?: string | null;
    PrimaryEmail?: string | null;
    Title?: string | null;
    CurrentOrganizationID?: string | null;
    CurrentOrganizationName?: string | null;
    CurrentJobTitle?: string | null;
}

interface ContactMethodRow {
    PersonID?: string | null;
    Value?: string | null;
}

interface RelationshipRow {
    FromPersonID?: string | null;
    ToPersonID?: string | null;
    FromOrganizationID?: string | null;
    ToOrganizationID?: string | null;
    Title?: string | null;
    RelationshipType?: string | null;
    Status?: string | null;
    EndDate?: Date | string | null;
}

interface OrganizationRow {
    ID: string;
    Name?: string | null;
    OrganizationType?: string | null;
    WebsiteDomain?: string | null;
}

function sqlInList(ids: ReadonlyArray<string>): string {
    return ids.map((id) => `'${EscapeSQLString(id)}'`).join(', ');
}

function buildLinkedRecordKeySet(
    ctx: InboxMessageActionContext,
    entityName: string,
): Set<string> {
    const targetLower = entityName.trim().toLowerCase();
    const keys = new Set<string>();
    for (const link of ctx.LinkedRecords) {
        if (link.EntityName.trim().toLowerCase() === targetLower && link.RecordID) {
            keys.add(NormalizeUUID(link.RecordID));
        }
    }
    return keys;
}

function collectLinkedRecordsForEntity(
    ctx: InboxMessageActionContext,
    entityName: string,
): InboxMessageActionLinkedRecord[] {
    const targetLower = entityName.trim().toLowerCase();
    return ctx.LinkedRecords.filter(
        (link) => link.EntityName.trim().toLowerCase() === targetLower && Boolean(link.RecordID),
    );
}

function formatPersonDisplayName(person: PersonRow): string {
    const direct = (person.DisplayName ?? '').trim();
    if (direct) return direct;
    const joined = [person.FirstName ?? '', person.LastName ?? '']
        .map((part) => part.trim())
        .filter(Boolean)
        .join(' ');
    return joined || (person.PrimaryEmail ?? person.Email ?? '').trim() || 'Person';
}

function parseOfferSuffix(offerID: string, prefix: string): string | null {
    if (!offerID.startsWith(prefix)) return null;
    const suffix = offerID.slice(prefix.length).trim();
    return suffix.length > 0 ? suffix : null;
}

function parseDateOrNow(raw: Date | string | null | undefined): Date {
    if (raw instanceof Date && !Number.isNaN(raw.getTime())) {
        return raw;
    }
    if (typeof raw === 'string' && raw.trim()) {
        const parsed = new Date(raw);
        if (!Number.isNaN(parsed.getTime())) {
            return parsed;
        }
    }
    return new Date();
}

function resolveActivityDirection(
    messageDirection: string | null | undefined,
): 'Inbound' | 'Outbound' | 'Internal' {
    const normalized = (messageDirection ?? '').trim().toLowerCase();
    if (normalized === 'inbound') return 'Inbound';
    if (normalized === 'outbound') return 'Outbound';
    return 'Internal';
}

function hasIndependentProviderFactory(
    provider: DatabaseProviderBase,
): provider is DatabaseProviderBase & {
    CreateIndependentInstance: () => Promise<DatabaseProviderBase>;
    ReleaseIndependentInstance: () => Promise<void>;
} {
    return (
        'CreateIndependentInstance' in provider &&
        typeof (provider as { CreateIndependentInstance?: unknown }).CreateIndependentInstance === 'function' &&
        'ReleaseIndependentInstance' in provider &&
        typeof (provider as { ReleaseIndependentInstance?: unknown }).ReleaseIndependentInstance === 'function'
    );
}

/**
 * Matches the message sender's email address against `MJ_BizApps_Common: Contact Methods`
 * and `MJ_BizApps_Common: People` (strictly under `ctx.ContextUser`) and offers 1-click
 * linking into the thread's Connected Records rail.
 */
@RegisterClass(BaseInboxMessageAction, 'Common.LinkMessageToPerson')
export class LinkMessageToPersonAction extends BaseInboxMessageAction {
    public readonly ActionKey = 'Common.LinkMessageToPerson';
    public readonly AppName = 'Common';

    public async Evaluate(
        ctx: InboxMessageActionContext,
    ): Promise<ReadonlyArray<InboxMessageActionOffer>> {
        const senderEmail = (ctx.Sender?.Address ?? '').trim().toLowerCase();
        if (!senderEmail || !senderEmail.includes('@')) {
            return [];
        }
        if (!ctx.Provider.EntityByName(ACTIVITY_SYNC_ENTITIES.People)) {
            return [];
        }

        const linkedPersonKeys = buildLinkedRecordKeySet(ctx, ACTIVITY_SYNC_ENTITIES.People);
        const candidates = await this.findMatchingPeople(ctx, senderEmail, linkedPersonKeys);
        return candidates.slice(0, MAX_PERSON_OFFERS).map((person) => {
            const displayName = formatPersonDisplayName(person);
            const subtitleParts = [person.Title, person.CurrentOrganizationName]
                .map((s) => (s ?? '').trim())
                .filter(Boolean);
            return {
                OfferID: `link-person:${person.ID}`,
                ActionKey: this.ActionKey,
                Label: `Link to Person: ${displayName}`,
                Subtitle: subtitleParts.length > 0 ? subtitleParts.join(' · ') : senderEmail,
                IconClass: 'fa-solid fa-user-plus',
                Group: 'Link',
                Priority: 10,
                AppName: this.AppName,
            };
        });
    }

    public async Execute(
        ctx: InboxMessageActionContext,
        offerID: string,
    ): Promise<InboxMessageActionResult> {
        const personId = parseOfferSuffix(offerID, 'link-person:');
        if (!personId) {
            return { Success: false, ErrorMessage: `Invalid offer identifier '${offerID}'.` };
        }
        if (!ctx.CreateConfirmedLink) {
            return { Success: false, ErrorMessage: 'Inbox link creation helper is unavailable.' };
        }
        const rv = RunView.FromMetadataProvider(ctx.Provider);
        const res = await rv.RunView<PersonRow>(
            {
                EntityName: ACTIVITY_SYNC_ENTITIES.People,
                Fields: ['ID', 'DisplayName', 'FirstName', 'LastName', 'Email', 'PrimaryEmail'],
                ExtraFilter: `ID = '${EscapeSQLString(personId)}'`,
                ResultType: 'simple',
            },
            ctx.ContextUser,
        );
        const person = res.Success ? res.Results[0] : undefined;
        if (!person) {
            return { Success: false, ErrorMessage: 'Target Person record was not found or is not accessible.' };
        }

        const displayName = formatPersonDisplayName(person);
        const created = await ctx.CreateConfirmedLink({
            EntityName: ACTIVITY_SYNC_ENTITIES.People,
            RecordID: person.ID,
            DisplayName: displayName,
            MessageID: ctx.Message?.ID ?? null,
        });
        return {
            Success: true,
            Message: `Linked thread to ${displayName}.`,
            RefreshConnectedRecords: true,
            CreatedLinks: [created],
        };
    }

    private async findMatchingPeople(
        ctx: InboxMessageActionContext,
        normalizedEmail: string,
        linkedPersonKeys: ReadonlySet<string>,
    ): Promise<PersonRow[]> {
        const rv = RunView.FromMetadataProvider(ctx.Provider);
        const escaped = EscapeSQLString(normalizedEmail);
        const hasContactMethods = Boolean(ctx.Provider.EntityByName(ACTIVITY_SYNC_ENTITIES.ContactMethods));

        const personQuery = {
            EntityName: ACTIVITY_SYNC_ENTITIES.People,
            Fields: [
                'ID',
                'DisplayName',
                'FirstName',
                'LastName',
                'Email',
                'Title',
                'CurrentOrganizationName',
            ],
            // Direct indexed equality on Email (avoids vwPeople.PrimaryEmail scan & LOWER() index defeat).
            ExtraFilter: `Email = '${escaped}'`,
            OrderBy: 'DisplayName ASC',
            ResultType: 'simple' as const,
        };

        let directPeople: PersonRow[] = [];
        let contactMethodPersonIds: string[] = [];

        if (hasContactMethods) {
            const [peopleRes, cmRes] = await rv.RunViews(
                [
                    personQuery,
                    {
                        EntityName: ACTIVITY_SYNC_ENTITIES.ContactMethods,
                        Fields: ['PersonID', 'Value'],
                        // Direct indexed equality on Value (matches ActivitySync/src/identity.ts).
                        ExtraFilter: `Value = '${escaped}' AND PersonID IS NOT NULL`,
                        ResultType: 'simple',
                    },
                ],
                ctx.ContextUser,
            );
            if (peopleRes && !peopleRes.Success) {
                LogError(`[${this.ActionKey}] People email lookup failed: ${peopleRes.ErrorMessage}`);
            }
            if (cmRes && !cmRes.Success) {
                LogError(`[${this.ActionKey}] Contact Methods email lookup failed: ${cmRes.ErrorMessage}`);
            }
            directPeople = peopleRes?.Success ? (peopleRes.Results as PersonRow[]) : [];
            const cmRows = cmRes?.Success ? (cmRes.Results as ContactMethodRow[]) : [];
            contactMethodPersonIds = cmRows
                .map((row) => (row.PersonID ?? '').trim())
                .filter((id) => id.length > 0);
        } else {
            const peopleRes = await rv.RunView<PersonRow>(personQuery, ctx.ContextUser);
            if (!peopleRes.Success) {
                LogError(`[${this.ActionKey}] People email lookup failed: ${peopleRes.ErrorMessage}`);
            }
            directPeople = peopleRes.Success ? peopleRes.Results : [];
        }

        const matchedByKey = new Map<string, PersonRow>();
        for (const person of directPeople) {
            const key = NormalizeUUID(person.ID);
            if (!linkedPersonKeys.has(key) && !matchedByKey.has(key)) {
                matchedByKey.set(key, person);
            }
        }

        const missingIds = contactMethodPersonIds.filter((id) => {
            const key = NormalizeUUID(id);
            return !linkedPersonKeys.has(key) && !matchedByKey.has(key);
        });

        if (missingIds.length > 0) {
            const extraRes = await rv.RunView<PersonRow>(
                {
                    EntityName: ACTIVITY_SYNC_ENTITIES.People,
                    Fields: [
                        'ID',
                        'DisplayName',
                        'FirstName',
                        'LastName',
                        'Email',
                        'PrimaryEmail',
                        'Title',
                        'CurrentOrganizationName',
                    ],
                    ExtraFilter: `ID IN (${sqlInList(missingIds)})`,
                    ResultType: 'simple',
                },
                ctx.ContextUser,
            );
            if (extraRes.Success) {
                for (const person of extraRes.Results) {
                    const key = NormalizeUUID(person.ID);
                    if (!linkedPersonKeys.has(key) && !matchedByKey.has(key)) {
                        matchedByKey.set(key, person);
                    }
                }
            }
        }

        return [...matchedByKey.values()];
    }
}

/**
 * Triggered when at least one `MJ_BizApps_Common: People` record is already linked to the thread.
 * Queries active Organization relationships (both `Person.CurrentOrganizationID` and
 * `MJ_BizApps_Common: Relationships`) strictly under `ctx.ContextUser` and offers 1-click
 * Organization linking — enabling seamless downstream chaining into Sales / Orders actions.
 */
@RegisterClass(BaseInboxMessageAction, 'Common.LinkMessageToOrganization')
export class LinkMessageToOrganizationAction extends BaseInboxMessageAction {
    public readonly ActionKey = 'Common.LinkMessageToOrganization';
    public readonly AppName = 'Common';
    public readonly TriggerEntityNames = [ACTIVITY_SYNC_ENTITIES.People];

    public async Evaluate(
        ctx: InboxMessageActionContext,
    ): Promise<ReadonlyArray<InboxMessageActionOffer>> {
        if (!ctx.Provider.EntityByName(ACTIVITY_SYNC_ENTITIES.Organizations)) {
            return [];
        }
        const linkedPeople = collectLinkedRecordsForEntity(ctx, ACTIVITY_SYNC_ENTITIES.People);
        if (linkedPeople.length === 0) {
            return [];
        }

        const linkedOrgKeys = buildLinkedRecordKeySet(ctx, ACTIVITY_SYNC_ENTITIES.Organizations);
        const candidates = await this.findCandidateOrganizations(ctx, linkedPeople, linkedOrgKeys);

        return candidates.slice(0, MAX_ORGANIZATION_OFFERS).map(({ Org, ContextSubtitle }) => {
            const orgName = (Org.Name ?? '').trim() || 'Organization';
            const fallbackSubtitle = [Org.OrganizationType, Org.WebsiteDomain]
                .map((s) => (s ?? '').trim())
                .filter(Boolean)
                .join(' · ');
            return {
                OfferID: `link-org:${Org.ID}`,
                ActionKey: this.ActionKey,
                Label: `Link to Organization: ${orgName}`,
                Subtitle: ContextSubtitle || fallbackSubtitle || 'Associated with linked contact',
                IconClass: 'fa-solid fa-building',
                Group: 'Link',
                Priority: 20,
                AppName: this.AppName,
            };
        });
    }

    public async Execute(
        ctx: InboxMessageActionContext,
        offerID: string,
    ): Promise<InboxMessageActionResult> {
        const orgId = parseOfferSuffix(offerID, 'link-org:');
        if (!orgId) {
            return { Success: false, ErrorMessage: `Invalid offer identifier '${offerID}'.` };
        }
        if (!ctx.CreateConfirmedLink) {
            return { Success: false, ErrorMessage: 'Inbox link creation helper is unavailable.' };
        }

        const rv = RunView.FromMetadataProvider(ctx.Provider);
        const res = await rv.RunView<OrganizationRow>(
            {
                EntityName: ACTIVITY_SYNC_ENTITIES.Organizations,
                Fields: ['ID', 'Name'],
                ExtraFilter: `ID = '${EscapeSQLString(orgId)}'`,
                ResultType: 'simple',
            },
            ctx.ContextUser,
        );
        const org = res.Success ? res.Results[0] : undefined;
        if (!org) {
            return {
                Success: false,
                ErrorMessage: 'Target Organization record was not found or is not accessible.',
            };
        }

        const orgName = (org.Name ?? '').trim() || 'Organization';
        const created = await ctx.CreateConfirmedLink({
            EntityName: ACTIVITY_SYNC_ENTITIES.Organizations,
            RecordID: org.ID,
            DisplayName: orgName,
            MessageID: ctx.Message?.ID ?? null,
        });
        return {
            Success: true,
            Message: `Linked thread to ${orgName}.`,
            RefreshConnectedRecords: true,
            CreatedLinks: [created],
        };
    }

    private async findCandidateOrganizations(
        ctx: InboxMessageActionContext,
        linkedPeople: ReadonlyArray<InboxMessageActionLinkedRecord>,
        linkedOrgKeys: ReadonlySet<string>,
    ): Promise<Array<{ Org: OrganizationRow; ContextSubtitle: string | null }>> {
        const rv = RunView.FromMetadataProvider(ctx.Provider);
        const personIds = linkedPeople.map((p) => p.RecordID);
        const personInClause = sqlInList(personIds);
        const hasRelationships = Boolean(ctx.Provider.EntityByName(ENTITY_RELATIONSHIPS));

        const peopleQuery = {
            EntityName: ACTIVITY_SYNC_ENTITIES.People,
            Fields: [
                'ID',
                'DisplayName',
                'CurrentOrganizationID',
                'CurrentOrganizationName',
                'CurrentJobTitle',
            ],
            ExtraFilter: `ID IN (${personInClause})`,
            ResultType: 'simple' as const,
        };

        let peopleRows: PersonRow[] = [];
        let relRows: RelationshipRow[] = [];

        const todayUtc = new Date().toISOString().slice(0, 10);

        if (hasRelationships) {
            const [peopleRes, relRes] = await rv.RunViews(
                [
                    peopleQuery,
                    {
                        EntityName: ENTITY_RELATIONSHIPS,
                        Fields: [
                            'FromPersonID',
                            'ToPersonID',
                            'FromOrganizationID',
                            'ToOrganizationID',
                            'Title',
                            'RelationshipType',
                            'Status',
                            'EndDate',
                        ],
                        ExtraFilter:
                            `((FromPersonID IN (${personInClause}) AND ToOrganizationID IS NOT NULL) ` +
                            `OR (ToPersonID IN (${personInClause}) AND FromOrganizationID IS NOT NULL)) ` +
                            `AND Status = 'Active' AND (EndDate IS NULL OR EndDate >= '${todayUtc}')`,
                        ResultType: 'simple',
                    },
                ],
                ctx.ContextUser,
            );
            if (peopleRes && !peopleRes.Success) {
                LogError(`[${this.ActionKey}] People lookup failed: ${peopleRes.ErrorMessage}`);
            }
            if (relRes && !relRes.Success) {
                LogError(`[${this.ActionKey}] Relationships lookup failed: ${relRes.ErrorMessage}`);
            }
            peopleRows = peopleRes?.Success ? (peopleRes.Results as PersonRow[]) : [];
            relRows = relRes?.Success ? (relRes.Results as RelationshipRow[]) : [];
        } else {
            const peopleRes = await rv.RunView<PersonRow>(peopleQuery, ctx.ContextUser);
            if (!peopleRes.Success) {
                LogError(`[${this.ActionKey}] People lookup failed: ${peopleRes.ErrorMessage}`);
            }
            peopleRows = peopleRes.Success ? peopleRes.Results : [];
        }

        const personNameByKey = new Map<string, string>();
        for (const link of linkedPeople) {
            const key = NormalizeUUID(link.RecordID);
            if (link.DisplayName) {
                personNameByKey.set(key, link.DisplayName);
            }
        }
        for (const person of peopleRows) {
            const key = NormalizeUUID(person.ID);
            personNameByKey.set(key, formatPersonDisplayName(person));
        }

        const candidateOrgIds = new Map<string, { OrgID: string; Subtitle: string | null }>();
        const recordCandidate = (orgId: string | null | undefined, subtitle: string | null): void => {
            const trimmed = (orgId ?? '').trim();
            if (!trimmed) return;
            const key = NormalizeUUID(trimmed);
            if (linkedOrgKeys.has(key) || candidateOrgIds.has(key)) return;
            candidateOrgIds.set(key, { OrgID: trimmed, Subtitle: subtitle });
        };

        for (const person of peopleRows) {
            if (person.CurrentOrganizationID) {
                const personName = formatPersonDisplayName(person);
                const role = (person.CurrentJobTitle ?? '').trim();
                const subtitle = role ? `${role} · via ${personName}` : `Via ${personName}`;
                recordCandidate(person.CurrentOrganizationID, subtitle);
            }
        }

        for (const rel of relRows) {
            const isFromPerson = Boolean(rel.FromPersonID && rel.ToOrganizationID);
            const targetOrgId = isFromPerson ? rel.ToOrganizationID : rel.FromOrganizationID;
            const sourcePersonId = isFromPerson ? rel.FromPersonID : rel.ToPersonID;
            const personName = sourcePersonId
                ? personNameByKey.get(NormalizeUUID(sourcePersonId))
                : undefined;
            const roleLabel = (rel.Title ?? rel.RelationshipType ?? '').trim();
            const parts = [roleLabel, personName ? `via ${personName}` : ''].filter(Boolean);
            recordCandidate(targetOrgId, parts.length > 0 ? parts.join(' · ') : null);
        }

        if (candidateOrgIds.size === 0) {
            return [];
        }

        // Verify caller RLS read access on every candidate Organization via RunView.
        const orgIds = [...candidateOrgIds.values()].map((c) => c.OrgID);
        const orgRes = await rv.RunView<OrganizationRow>(
            {
                EntityName: ACTIVITY_SYNC_ENTITIES.Organizations,
                Fields: ['ID', 'Name', 'OrganizationType', 'WebsiteDomain'],
                ExtraFilter: `ID IN (${sqlInList(orgIds)})`,
                ResultType: 'simple',
            },
            ctx.ContextUser,
        );
        if (!orgRes.Success) {
            return [];
        }

        const results: Array<{ Org: OrganizationRow; ContextSubtitle: string | null }> = [];
        for (const org of orgRes.Results) {
            const key = NormalizeUUID(org.ID);
            const meta = candidateOrgIds.get(key);
            if (!meta) continue;
            results.push({ Org: org, ContextSubtitle: meta.Subtitle });
        }
        return results;
    }
}

/**
 * Triggered when a `People` or `Organizations` record is linked to the thread.
 * Offers a typed-input popover to log a manual communication summary on that record's
 * BizApps Common unified timeline via `ActivityWriter.WriteManual`.
 *
 * PRIVACY GUARANTEE: Never reads or copies private inbox message body text automatically.
 * The caller must author a concise summary and explicitly tick `ConfirmShare` before writing.
 */
@RegisterClass(BaseInboxMessageAction, 'Common.LogPersonCommunication')
export class LogPersonCommunicationAction extends BaseInboxMessageAction {
    public readonly ActionKey = 'Common.LogPersonCommunication';
    public readonly AppName = 'Common';
    public readonly TriggerEntityNames = [
        ACTIVITY_SYNC_ENTITIES.People,
        ACTIVITY_SYNC_ENTITIES.Organizations,
    ];

    public async Evaluate(
        ctx: InboxMessageActionContext,
    ): Promise<ReadonlyArray<InboxMessageActionOffer>> {
        if (!ctx.Provider.EntityByName(ACTIVITY_SYNC_ENTITIES.Activities)) {
            return [];
        }

        const targets = this.collectUniqueTargets(ctx).slice(0, MAX_LOG_COMMUNICATION_OFFERS);
        if (targets.length === 0) {
            return [];
        }

        const defaultTitle = (ctx.Thread.Subject ?? '').trim().slice(0, MAX_DEFAULT_LOG_TITLE_LENGTH);
        return targets.map((target, index) => {
            const targetName = (target.Link.DisplayName ?? '').trim() ||
                (target.Kind === 'person' ? 'Contact' : 'Organization');
            return {
                OfferID: `log-comm:${target.Kind}:${target.Link.RecordID}`,
                ActionKey: this.ActionKey,
                Label: `Log Communication on ${targetName}`,
                Subtitle: `Add a manual timeline note to this ${target.Kind === 'person' ? 'person' : 'organization'}`,
                IconClass: 'fa-solid fa-clipboard-list',
                Group: 'Log',
                Priority: 40 + index,
                AppName: this.AppName,
                InputFields: [
                    {
                        Name: 'Title',
                        Label: 'Communication Title',
                        Type: 'text',
                        Required: true,
                        DefaultValue: defaultTitle,
                        Placeholder: 'Brief subject for the CRM timeline entry',
                    },
                    {
                        Name: 'Summary',
                        Label: 'Summary Note',
                        Type: 'textarea',
                        Required: true,
                        Placeholder: 'Enter a concise summary (private email body is never copied automatically)',
                    },
                    {
                        Name: 'Visibility',
                        Label: 'Timeline Visibility',
                        Type: 'select',
                        Required: true,
                        DefaultValue: 'Internal',
                        Options: [
                            { Value: 'Internal', Label: 'Internal (Team Timeline)' },
                            { Value: 'Private', Label: 'Private (Only Me)' },
                        ],
                    },
                    {
                        Name: 'ConfirmShare',
                        Label: `I confirm logging this summary onto ${targetName}'s timeline`,
                        Type: 'checkbox',
                        Required: true,
                        DefaultValue: false,
                        HelpText: 'Explicit confirmation is required before writing inbox context to the CRM timeline.',
                    },
                ],
            };
        });
    }

    public async Execute(
        ctx: InboxMessageActionContext,
        offerID: string,
        inputs?: Record<string, unknown>,
    ): Promise<InboxMessageActionResult> {
        const parsedTarget = this.parseTargetOffer(offerID);
        if (!parsedTarget) {
            return { Success: false, ErrorMessage: `Invalid offer identifier '${offerID}'.` };
        }

        if (inputs?.ConfirmShare !== true) {
            return {
                Success: false,
                ErrorMessage:
                    'Explicit confirmation is required before logging communication context to the timeline.',
            };
        }

        const title = typeof inputs.Title === 'string' ? inputs.Title.trim() : '';
        const summary = typeof inputs.Summary === 'string' ? inputs.Summary.trim() : '';
        if (!title) {
            return { Success: false, ErrorMessage: 'Communication Title is required.' };
        }
        if (!summary) {
            return { Success: false, ErrorMessage: 'Summary Note is required.' };
        }

        const targetEntityName =
            parsedTarget.Kind === 'person'
                ? ACTIVITY_SYNC_ENTITIES.People
                : ACTIVITY_SYNC_ENTITIES.Organizations;
        const matchedLink = ctx.LinkedRecords.find(
            (link) =>
                link.EntityName.trim().toLowerCase() === targetEntityName.toLowerCase() &&
                UUIDsEqual(link.RecordID, parsedTarget.RecordID),
        );
        if (!matchedLink) {
            return {
                Success: false,
                ErrorMessage: 'Target record is not currently linked to this thread.',
            };
        }

        const rawVisibility = inputs.Visibility;
        if (rawVisibility !== 'Internal' && rawVisibility !== 'Private') {
            return {
                Success: false,
                ErrorMessage: "Timeline Visibility must be 'Internal' or 'Private'.",
            };
        }
        const visibility = rawVisibility;
        // Include caller user ID + content hash in ExternalID so:
        //  - Exact double-clicks still dedupe idempotently
        //  - Distinct follow-up notes or visibility changes are never silently dropped
        //  - Different users on an Org Shared thread never collide on UQ_Activity_External
        const contentHash = createHash('sha256')
            .update(JSON.stringify([title, summary, visibility]))
            .digest('hex');
        const externalId = [
            NormalizeUUID(ctx.ContextUser.ID),
            NormalizeUUID(ctx.Thread.ID),
            ctx.Message ? NormalizeUUID(ctx.Message.ID) : 'thread',
            parsedTarget.Kind,
            NormalizeUUID(matchedLink.RecordID),
            contentHash,
        ].join(':');
        const manualInput: WriteManualActivityInput = {
            TypeCode: LOG_COMMUNICATION_ACTIVITY_TYPE_CODE,
            Title: title,
            Description: summary,
            StartedAt: parseDateOrNow(ctx.Message?.SentAt ?? ctx.Message?.ReceivedAt),
            Direction: resolveActivityDirection(ctx.Message?.Direction),
            Status: 'Logged',
            Visibility: visibility,
            Source: 'Manual',
            SourceSystem: LOG_COMMUNICATION_SOURCE_SYSTEM,
            ExternalID: externalId,
            Details: {
                ThreadID: ctx.Thread.ID,
                MessageID: ctx.Message?.ID ?? null,
                LoggedVia: this.ActionKey,
            },
            Links: [
                {
                    Role: 'Regarding',
                    EntityName: targetEntityName,
                    RecordID: matchedLink.RecordID,
                },
            ],
        };

        const writeResult = await this.writeManualActivity(ctx.Provider, manualInput, ctx.ContextUser);
        if (!writeResult.Success) {
            return {
                Success: false,
                ErrorMessage:
                    writeResult.Issues.join(' | ') || 'Failed to log communication on timeline.',
            };
        }

        const targetLabel = (matchedLink.DisplayName ?? '').trim() ||
            (parsedTarget.Kind === 'person' ? 'contact' : 'organization');
        return {
            Success: true,
            Message: writeResult.AlreadyPresent
                ? `Communication was already logged on ${targetLabel}'s timeline.`
                : `Logged communication on ${targetLabel}'s timeline.`,
            RefreshConnectedRecords: false,
            CreatedRecordEntityName: ACTIVITY_SYNC_ENTITIES.Activities,
            CreatedRecordID: writeResult.ActivityID ?? undefined,
        };
    }

    private collectUniqueTargets(
        ctx: InboxMessageActionContext,
    ): Array<{ Kind: 'person' | 'org'; Link: InboxMessageActionLinkedRecord }> {
        const seen = new Set<string>();
        const targets: Array<{ Kind: 'person' | 'org'; Link: InboxMessageActionLinkedRecord }> = [];

        const pushLinks = (kind: 'person' | 'org', entityName: string): void => {
            for (const link of collectLinkedRecordsForEntity(ctx, entityName)) {
                const key = `${kind}:${NormalizeUUID(link.RecordID)}`;
                if (seen.has(key)) continue;
                seen.add(key);
                targets.push({ Kind: kind, Link: link });
            }
        };

        pushLinks('person', ACTIVITY_SYNC_ENTITIES.People);
        pushLinks('org', ACTIVITY_SYNC_ENTITIES.Organizations);
        return targets;
    }

    private parseTargetOffer(offerID: string): { Kind: 'person' | 'org'; RecordID: string } | null {
        const personId = parseOfferSuffix(offerID, 'log-comm:person:');
        if (personId) {
            return { Kind: 'person', RecordID: personId };
        }
        const orgId = parseOfferSuffix(offerID, 'log-comm:org:');
        if (orgId) {
            return { Kind: 'org', RecordID: orgId };
        }
        return null;
    }

    private async writeManualActivity(
        provider: IMetadataProvider,
        input: WriteManualActivityInput,
        contextUser: UserInfo,
    ): Promise<WriteActivityResult> {
        const writer = new ActivityWriter();
        if (!IsDatabaseProvider(provider)) {
            return {
                Success: false,
                ActivityID: null,
                AlreadyPresent: false,
                Links: [],
                Activity: null,
                Issues: ['ActivityWriter requires a transactional server database provider.'],
            };
        }
        if (hasIndependentProviderFactory(provider)) {
            const own = await provider.CreateIndependentInstance();
            try {
                return await writer.WriteManual(input, own, contextUser);
            } finally {
                await own.ReleaseIndependentInstance();
            }
        }
        return writer.WriteManual(input, provider, contextUser);
    }
}

/**
 * Tree-shaking anchor invoked from `LoadBizAppsCommonServer()` so all three Axis 5
 * `BaseInboxMessageAction` subclasses stay registered in `MJGlobal.Instance.ClassFactory`.
 */
export function LoadBizAppsCommonInboxMessageActions(): void {
    void LinkMessageToPersonAction;
    void LinkMessageToOrganizationAction;
    void LogPersonCommunicationAction;
}
