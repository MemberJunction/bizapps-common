/**
 * One Activity plus N ActivityLink rows, atomically.
 *
 * ONE writer, TWO entry points (plans/mj-entity-action-workflow-adoption.md §3.2):
 * - `Write` — the sync engine's path. Synced rows take the connection's `Settings.Visibility`
 *   (default 'Private', see `SyncVisibilityFromSettings`) and dispatch registered extensions inside the write transaction.
 * - `WriteManual` — the manual / declarative path (`Common.LogActivity`, UI logging). Visibility
 *   defaults to the column's own 'Internal', no connection is stamped, and sync extensions do NOT
 *   run — those fire on ingest, not on a record being logged (see §8 of the same plan).
 *
 * Both share the same transactional core, dedupe, link writing and type resolution, so the
 * declarative path and the ingest path cannot drift.
 *
 * Unmatched participants become unresolved links — never a new Person.
 */
import {
    LogError,
    RunView,
    type RunViewParams,
    type DatabaseProviderBase,
    type IMetadataProvider,
    type UserInfo,
} from '@memberjunction/core';
import type {
    mjBizAppsCommonActivityEntity,
    mjBizAppsCommonActivityLinkEntity,
} from '@mj-biz-apps/common-entities';

import type { ResolvedParty, UnresolvedParty, ActivityWriteContext } from './BaseActivitySyncExtension.js';
import { ACTIVITY_LOCATION_MAX_LENGTH, FitToWidth, IDENTITY_VALUE_MAX_LENGTH } from './column-width.js';
import { ACTIVITY_SYNC_ENTITIES } from './entity-names.js';
import { DEFAULT_ACTIVITY_SYNC_LIMITS, ResolveActivitySyncLimits } from './limits.config.js';
import { EscapeText, RequireUUID } from './sql.js';
import type { ActivityDirection, ActivityIdentityKind, ActivityLinkRole, NormalizedItem } from './types.js';

/**
 * True when the provider can open a transaction — i.e. it is a server-side database provider.
 * Duck-typed rather than `instanceof`: two installed copies of `@memberjunction/core` would make a
 * real provider fail an `instanceof DatabaseProviderBase` check.
 */
export function IsDatabaseProvider(provider: IMetadataProvider): provider is DatabaseProviderBase {
    return (
        'BeginEntityTransaction' in provider &&
        typeof (provider as DatabaseProviderBase).BeginEntityTransaction === 'function'
    );
}

const NOT_A_DATABASE_PROVIDER = 'This provider cannot open a transaction; ActivityWriter is server-only.';

/** A single-row lookup: found / not found, or the read itself failed. */
type LookupResult = { Success: true; ID: string | null } | { Success: false; Error: string };

export type ActivitySourceValue = 'Manual' | 'System' | 'Integration';

/** Mirrors `CK_Activity_Status`. */
export type ActivityStatusValue = 'Logged' | 'Scheduled' | 'Completed' | 'Cancelled' | 'Failed';

/** Mirrors `CK_Activity_Visibility`. */
export type ActivityVisibilityValue = 'Internal' | 'Private';

/** The key under `ActivitySyncConnection.Settings` that chooses who may see synced activities. */
export const SYNC_VISIBILITY_SETTING = 'Visibility';

export type SyncVisibilityResult = { Visibility: ActivityVisibilityValue; Error?: undefined } | { Visibility?: undefined; Error: string };

/**
 * Who may see the activities a connection syncs (`Settings.Visibility`). Absent: `Private`, which is
 * what every synced row was before the setting existed.
 *
 * FAILS CLOSED, unlike `StoreBody`: a value that is present and not exactly `Private` or `Internal`
 * is an error, never a quiet default. A mistyped "internal" falling back to Private would hide a whole
 * team's mail from the people it was meant for, and a fallback the other way would publish it. The
 * engine refuses the run on the error, before the mailbox is read, so no row is written either way.
 */
export function SyncVisibilityFromSettings(settings: string | null | undefined): SyncVisibilityResult {
    const text = (settings ?? '').trim();
    if (!text) return { Visibility: 'Private' };
    let parsed: unknown;
    try {
        parsed = JSON.parse(text);
    } catch (e) {
        if (!(e instanceof SyntaxError)) throw e;
        return { Error: `ActivitySyncConnection.Settings is not JSON (${e.message}), so its ${SYNC_VISIBILITY_SETTING} cannot be read.` };
    }
    if (parsed === null || typeof parsed !== 'object' || Array.isArray(parsed)) {
        return { Error: `ActivitySyncConnection.Settings must be a JSON object, so its ${SYNC_VISIBILITY_SETTING} cannot be read.` };
    }
    if (!(SYNC_VISIBILITY_SETTING in parsed)) return { Visibility: 'Private' };
    const value = (parsed as Record<string, unknown>)[SYNC_VISIBILITY_SETTING];
    if (value === 'Private' || value === 'Internal') return { Visibility: value };
    return { Error: `Settings.${SYNC_VISIBILITY_SETTING} is ${JSON.stringify(value)}; use "Private" or "Internal".` };
}

/** How much of an included body to persist. Default Snippet — Full is a per-connection opt-in. */
export type StoreBodyPolicy = 'None' | 'Snippet' | 'Full';

export const BODY_SNIPPET_CHARS = DEFAULT_ACTIVITY_SYNC_LIMITS.Tuning.BodySnippetChars;

/** Read StoreBody from ActivitySyncConnection.Settings. Missing / invalid / unparseable → Snippet. */
export function StoreBodyFromSettings(settings: string | null | undefined): StoreBodyPolicy {
    if (!settings) return 'Snippet';
    try {
        const parsed: unknown = JSON.parse(settings);
        if (parsed !== null && typeof parsed === 'object' && 'StoreBody' in parsed) {
            const value = (parsed as { StoreBody: unknown }).StoreBody;
            if (value === 'None' || value === 'Full' || value === 'Snippet') return value;
        }
    } catch {
        // ignore
    }
    return 'Snippet';
}

export function BodyForStorage(
    body: string | null | undefined,
    policy: StoreBodyPolicy = 'Snippet',
): string | null {
    const text = body ?? '';
    if (policy === 'None') return null;
    if (policy === 'Full') return text.length > 0 ? text : null;
    if (!text) return null;
    const snippetChars = ResolveActivitySyncLimits().Tuning.BodySnippetChars;
    return text.length <= snippetChars ? text : text.slice(0, snippetChars);
}

/**
 * One link on an activity: either a resolved link to any entity's record (EntityName + RecordID)
 * or an unresolved identity (IdentityKind + IdentityValue). Exactly one of the two shapes.
 */
export interface ActivityLinkSpec {
    Role: ActivityLinkRole;
    EntityName?: string;
    RecordID?: string;
    IdentityKind?: ActivityIdentityKind;
    IdentityValue?: string;
}

export interface WriteActivityInput {
    Item: NormalizedItem;
    ConnectionID: string;
    SourceSystem: string;
    /** Integration for a live provider; System for a fixture — never Integration from a non-live source. */
    Source: ActivitySourceValue;
    /**
     * Who may see the row, from {@link SyncVisibilityFromSettings}. Required, so the writer never
     * decides it: a caller that forgot would otherwise get a default nobody chose for that connection.
     */
    Visibility: ActivityVisibilityValue;
    Resolved: ResolvedParty[];
    Unresolved: UnresolvedParty[];
    /** Default Snippet. Independent of SkippedContentPolicy. */
    StoreBody?: StoreBodyPolicy;
}

/**
 * A manually or declaratively logged activity — no sync connection, no ingest item.
 *
 * Defaults follow the column defaults for a manual log: Visibility 'Internal' (the sync path's
 * default 'Private' is for mail nobody chose to share), Status 'Logged', Direction 'Internal',
 * Source 'Manual'. 'Integration' is deliberately not accepted here — that word belongs to the
 * sync engine's entry point.
 */
export interface WriteManualActivityInput {
    /** `ActivityType.Code` — resolved by CODE so renaming a type never breaks callers. */
    TypeCode: string;
    Title: string;
    StartedAt: Date;
    EndedAt?: Date | null;
    Description?: string | null;
    Direction?: ActivityDirection;
    Status?: ActivityStatusValue;
    Visibility?: ActivityVisibilityValue;
    Source?: Exclude<ActivitySourceValue, 'Integration'>;
    Location?: string | null;
    /** JSON extras that are not query predicates. Stringified into `Activity.Details`. */
    Details?: Record<string, unknown> | null;
    /**
     * Optional idempotency pair. When BOTH are set, a second write with the same pair is a no-op
     * that reports `AlreadyPresent` — the same dedupe the sync path uses. SourceSystem is required
     * whenever ExternalID is set (the column contract).
     */
    SourceSystem?: string | null;
    ExternalID?: string | null;
    Links?: ActivityLinkSpec[];
}

export interface WriteActivityResult {
    Success: boolean;
    ActivityID: string | null;
    AlreadyPresent: boolean;
    Links: mjBizAppsCommonActivityLinkEntity[];
    Activity: mjBizAppsCommonActivityEntity | null;
    Issues: string[];
}

export interface WriteOptions {
    ProviderTypeCode: string;
    /**
     * Runs inside the open write transaction, after the activity and its party
     * links are saved and before commit. This is where registered extensions
     * add app-specific links. Throwing rolls the write back.
     */
    OnWritten?: (context: ActivityWriteContext) => Promise<void>;
}

/**
 * Guard-clause validation for the manual entry point. Returns problems rather than throwing so the
 * writer can report them on the result like every other failure.
 */
export function ValidateManualActivityInput(input: WriteManualActivityInput): string[] {
    const issues: string[] = [];
    if (!input.TypeCode?.trim()) issues.push('TypeCode is required.');
    if (!input.Title?.trim()) issues.push('Title is required.');
    if (!(input.StartedAt instanceof Date) || Number.isNaN(input.StartedAt.getTime())) {
        issues.push('StartedAt must be a valid date.');
    } else if (input.EndedAt instanceof Date && input.EndedAt.getTime() < input.StartedAt.getTime()) {
        issues.push('EndedAt must be on or after StartedAt.');
    }
    if (input.ExternalID && !input.SourceSystem) {
        issues.push('SourceSystem is required when ExternalID is set.');
    }
    for (const [index, link] of (input.Links ?? []).entries()) {
        const resolved = Boolean(link.EntityName && link.RecordID);
        const identity = Boolean(link.IdentityKind && link.IdentityValue);
        if (resolved === identity) {
            issues.push(`Link ${index + 1} must carry either EntityName + RecordID or IdentityKind + IdentityValue.`);
        }
    }
    return issues;
}

export class ActivityWriter {
    /** The sync engine's entry point: connection-stamped, the connection's Visibility, extensions dispatched. */
    public async Write(
        input: WriteActivityInput,
        provider: IMetadataProvider,
        contextUser: UserInfo,
        options?: WriteOptions,
    ): Promise<WriteActivityResult> {
        const result = this.emptyResult();

        if (!IsDatabaseProvider(provider)) {
            result.Issues.push(NOT_A_DATABASE_PROVIDER);
            return result;
        }

        const typeID = await this.runPreWriteReads(
            provider,
            input.Item.TypeCode,
            { SourceSystem: input.SourceSystem, ExternalID: input.Item.ExternalID },
            contextUser,
            result,
        );
        if (!typeID) return result;

        const onWritten = options?.OnWritten;
        const afterLinks = onWritten
            ? async (
                  activity: mjBizAppsCommonActivityEntity,
                  links: mjBizAppsCommonActivityLinkEntity[],
              ): Promise<mjBizAppsCommonActivityLinkEntity[]> => {
                  const writeContext = this.BuildWriteContext(
                      { ...result, Activity: activity, ActivityID: activity.ID, Success: true, Links: links },
                      input,
                      contextUser,
                      provider,
                      options.ProviderTypeCode,
                  );
                  if (!writeContext) return links;
                  await onWritten(writeContext);
                  return writeContext.Links;
              }
            : undefined;

        const planned = this.planLinks(input);
        result.Issues.push(...planned.Skipped);
        return this.writeWithLinks(
            provider,
            contextUser,
            result,
            `item ${input.Item.ExternalID} (connection ${input.ConnectionID})`,
            (activity) => this.fillSyncFields(activity, input, typeID, contextUser),
            planned.Links,
            afterLinks,
        );
    }

    /**
     * The manual / declarative entry point (`Common.LogActivity`, UI logging).
     *
     * Same transactional core, dedupe and link writing as `Write`; different defaults (Visibility
     * 'Internal', no connection) and NO extension dispatch — sync extensions enrich an item being
     * ingested, and a manually logged activity is not one.
     */
    public async WriteManual(
        input: WriteManualActivityInput,
        provider: IMetadataProvider,
        contextUser: UserInfo,
    ): Promise<WriteActivityResult> {
        const result = this.emptyResult();

        const problems = ValidateManualActivityInput(input);
        if (problems.length > 0) {
            result.Issues.push(...problems);
            return result;
        }

        if (!IsDatabaseProvider(provider)) {
            result.Issues.push(NOT_A_DATABASE_PROVIDER);
            return result;
        }

        const unknownEntities = [
            ...new Set(
                (input.Links ?? [])
                    .map((link) => link.EntityName)
                    .filter((name): name is string => typeof name === 'string' && !provider.EntityByName(name)),
            ),
        ];
        if (unknownEntities.length > 0) {
            result.Issues.push(`Links reference unknown entity name(s): ${unknownEntities.join(', ')}.`);
            return result;
        }

        const dedupeKey =
            input.SourceSystem && input.ExternalID
                ? { SourceSystem: input.SourceSystem, ExternalID: input.ExternalID }
                : null;
        const typeID = await this.runPreWriteReads(provider, input.TypeCode, dedupeKey, contextUser, result);
        if (!typeID) return result;

        return this.writeWithLinks(
            provider,
            contextUser,
            result,
            `a manual ${input.TypeCode} activity`,
            (activity) => this.fillManualFields(activity, input, typeID, contextUser),
            this.dedupeLinks(input.Links ?? []),
        );
    }

    public BuildWriteContext(
        result: WriteActivityResult,
        input: WriteActivityInput,
        contextUser: UserInfo,
        provider: IMetadataProvider,
        providerTypeCode: string,
    ): ActivityWriteContext | null {
        if (!result.Activity || !result.ActivityID) return null;
        return {
            Activity: result.Activity,
            Links: result.Links,
            Item: input.Item,
            ResolvedParties: input.Resolved,
            UnresolvedParties: input.Unresolved,
            ConnectionID: input.ConnectionID,
            ProviderTypeCode: providerTypeCode,
            ContextUser: contextUser,
            Provider: provider,
        };
    }

    /**
     * The shared transactional core: save the activity, write its links in sequence, run the
     * optional in-transaction callback, commit. Any failure rolls the whole write back.
     *
     * A refused save is logged as well as returned: the caller turns it into a run detail, but a run
     * detail can itself be refused, and the server log is then the only place the reason is kept.
     * `what` names the row for that log line.
     */
    private async writeWithLinks(
        provider: DatabaseProviderBase,
        contextUser: UserInfo,
        result: WriteActivityResult,
        what: string,
        fill: (activity: mjBizAppsCommonActivityEntity) => void,
        links: ActivityLinkSpec[],
        afterLinks?: (
            activity: mjBizAppsCommonActivityEntity,
            links: mjBizAppsCommonActivityLinkEntity[],
        ) => Promise<mjBizAppsCommonActivityLinkEntity[]>,
    ): Promise<WriteActivityResult> {
        const scope = await provider.BeginEntityTransaction();
        try {
            const activity = await provider.GetEntityObject<mjBizAppsCommonActivityEntity>(
                ACTIVITY_SYNC_ENTITIES.Activities,
                contextUser,
            );
            activity.NewRecord();
            fill(activity);

            if (!(await activity.Save())) {
                await scope.Rollback();
                const why = activity.LatestResult?.CompleteMessage ?? 'Activity.Save failed.';
                LogError(`ActivityWriter: the Activity for ${what} was refused: ${why}`);
                result.Issues.push(why);
                return result;
            }

            let sequence = 0;
            for (const link of links) {
                const written = await this.writeLink(link, activity.ID, ++sequence, provider, contextUser);
                if ('Issue' in written) {
                    await scope.Rollback();
                    const why = `Link could not be written (role ${link.Role}): ${written.Issue}`;
                    LogError(`ActivityWriter: a link of ${what} was refused: ${why}`);
                    result.Issues.push(why);
                    return result;
                }
                result.Links.push(written.Row);
            }

            if (afterLinks) {
                result.Links = await afterLinks(activity, result.Links);
            }

            await scope.Commit();
            result.Success = true;
            result.ActivityID = activity.ID;
            result.Activity = activity;
            return result;
        } catch (err) {
            LogError(`ActivityWriter.Write failed for ${what}: ${err}`);
            try {
                await scope.Rollback();
            } catch (rollbackErr) {
                // The write already failed and is reported below; a failed rollback is logged, not
                // thrown, so it cannot mask the original error.
                LogError(`ActivityWriter.Write rollback failed after "${err}": ${rollbackErr}`);
            }
            result.Issues.push(String(err));
            return result;
        }
    }

    private fillSyncFields(
        activity: mjBizAppsCommonActivityEntity,
        input: WriteActivityInput,
        typeID: string,
        contextUser: UserInfo,
    ): void {
        activity.ActivityTypeID = typeID;
        // ProtocolLimit: Activity.Title schema budget caps synced email subjects at 200 chars.
        activity.Title = (input.Item.Subject || '(no subject)').slice(0, 200);
        activity.StartedAt = input.Item.StartedAt;
        activity.EndedAt = input.Item.EndedAt;
        activity.Description = BodyForStorage(input.Item.Body, input.StoreBody ?? 'Snippet');
        activity.Direction = input.Item.Direction;
        activity.Status = input.Item.Cancelled ? 'Cancelled' : 'Logged';
        activity.Visibility = input.Visibility;
        activity.Source = input.Source;
        activity.Location = input.Item.Location === null ? null : FitToWidth(input.Item.Location, ACTIVITY_LOCATION_MAX_LENGTH);
        activity.Details = JSON.stringify(input.Item.Raw);
        activity.ExternalThreadID = input.Item.ExternalThreadID;
        activity.ActivitySyncConnectionID = input.ConnectionID;
        activity.SourceSystem = input.SourceSystem;
        activity.ExternalID = input.Item.ExternalID;
        activity.LoggedByUserID = contextUser.ID;
    }

    private fillManualFields(
        activity: mjBizAppsCommonActivityEntity,
        input: WriteManualActivityInput,
        typeID: string,
        contextUser: UserInfo,
    ): void {
        activity.ActivityTypeID = typeID;
        // ProtocolLimit: Activity.Title nvarchar(500) schema width caps manual activity titles at 500 chars.
        activity.Title = input.Title.slice(0, 500);
        activity.StartedAt = input.StartedAt;
        activity.EndedAt = input.EndedAt ?? null;
        activity.Description = input.Description ?? null;
        activity.Direction = input.Direction ?? 'Internal';
        activity.Status = input.Status ?? 'Logged';
        activity.Visibility = input.Visibility ?? 'Internal';
        activity.Source = input.Source ?? 'Manual';
        activity.Location = input.Location ? FitToWidth(input.Location, ACTIVITY_LOCATION_MAX_LENGTH) : null;
        activity.Details = input.Details ? JSON.stringify(input.Details) : null;
        activity.SourceSystem = input.SourceSystem ?? null;
        activity.ExternalID = input.ExternalID ?? null;
        activity.LoggedByUserID = contextUser.ID;
    }

    /**
     * The links for a synced item, and a note for each party that gets none. An address longer than the
     * `IdentityValue` column is not a deliverable address (RFC 5321 stops at 254), and storing it cut
     * would record someone else; dropping that one link keeps the Activity and its other parties.
     */
    private planLinks(input: WriteActivityInput): { Links: ActivityLinkSpec[]; Skipped: string[] } {
        const links: ActivityLinkSpec[] = [];
        const skipped: string[] = [];
        for (const party of input.Resolved) {
            links.push({
                Role: party.Role,
                EntityName: party.Kind === 'Person' ? ACTIVITY_SYNC_ENTITIES.People : ACTIVITY_SYNC_ENTITIES.Organizations,
                RecordID: party.RecordID,
            });
        }
        for (const party of input.Unresolved) {
            if (party.Value.length > IDENTITY_VALUE_MAX_LENGTH) {
                skipped.push(
                    `an address (role ${party.Role}) is longer than ${IDENTITY_VALUE_MAX_LENGTH} characters (${party.Value.length}), so no link was written for it.`,
                );
                continue;
            }
            links.push({
                Role: party.Role,
                IdentityKind: party.Kind,
                IdentityValue: party.Value,
            });
        }
        return { Links: this.dedupeLinks(links), Skipped: skipped };
    }

    private dedupeLinks(links: ActivityLinkSpec[]): ActivityLinkSpec[] {
        const seen = new Set<string>();
        const out: ActivityLinkSpec[] = [];
        for (const link of links) {
            const key = link.RecordID
                ? `r:${link.EntityName}:${link.RecordID.toLowerCase()}`
                : `i:${link.IdentityKind}:${(link.IdentityValue ?? '').toLowerCase()}`;
            if (seen.has(key)) continue;
            seen.add(key);
            out.push(link);
        }
        return out;
    }

    private emptyResult(): WriteActivityResult {
        return {
            Success: false,
            ActivityID: null,
            AlreadyPresent: false,
            Links: [],
            Activity: null,
            Issues: [],
        };
    }

    private async writeLink(
        link: ActivityLinkSpec,
        activityID: string,
        sequence: number,
        provider: IMetadataProvider,
        contextUser: UserInfo,
    ): Promise<{ Row: mjBizAppsCommonActivityLinkEntity } | { Issue: string }> {
        // Every legitimate RecordID is an MJ record id (UNIQUEIDENTIFIER) — reject anything
        // else before it can be stored. Throws InvalidFilterInputError; the transactional
        // core rolls back and surfaces the message as an Issue.
        if (link.RecordID) {
            RequireUUID(link.RecordID, `ActivityLink.RecordID (role ${link.Role})`);
        }
        const entityID = link.EntityName
            ? (provider.EntityByName?.(link.EntityName)?.ID ?? provider.Entities.find((e) => e.Name === link.EntityName)?.ID)
            : undefined;
        if (link.EntityName && !entityID) return { Issue: `entity "${link.EntityName}" is not in metadata` };

        const row = await provider.GetEntityObject<mjBizAppsCommonActivityLinkEntity>(
            ACTIVITY_SYNC_ENTITIES.ActivityLinks,
            contextUser,
        );
        row.NewRecord();
        row.ActivityID = activityID;
        row.Role = link.Role;
        row.Sequence = sequence;
        if (link.RecordID && entityID) {
            row.EntityID = entityID;
            row.RecordID = link.RecordID;
        } else {
            row.IdentityKind = link.IdentityKind ?? 'Email';
            row.IdentityValue = link.IdentityValue ?? '';
        }
        if (!(await row.Save())) return { Issue: row.LatestResult?.CompleteMessage ?? 'ActivityLink.Save failed.' };
        return { Row: row };
    }

    /**
     * The reads both entry points make before opening the write transaction: the ActivityType id,
     * and — when a dedupe key is given — whether that SourceSystem/ExternalID was already written,
     * batched into a single `RunViews` round trip.
     *
     * Returns the type id to write with, or null when `result` is already final: an unseeded type,
     * a failed read, or an idempotent repeat (Success + AlreadyPresent). A failed read is reported as
     * a failure — never mistaken for "not seeded" or "not written yet", which would mislabel a
     * database error or write a duplicate.
     */
    private async runPreWriteReads(
        provider: DatabaseProviderBase,
        typeCode: string,
        dedupeKey: { SourceSystem: string; ExternalID: string } | null,
        contextUser: UserInfo,
        result: WriteActivityResult,
    ): Promise<string | null> {
        const rv = new RunView(provider);
        const typeQuery = {
            EntityName: ACTIVITY_SYNC_ENTITIES.ActivityTypes,
            ExtraFilter: `Code = '${EscapeText(typeCode)}'`,
            Fields: ['ID'],
            MaxRows: 1,
            ResultType: 'simple' as const,
        };
        const existingQuery = dedupeKey
            ? {
                  EntityName: ACTIVITY_SYNC_ENTITIES.Activities,
                  ExtraFilter:
                      `SourceSystem = '${EscapeText(dedupeKey.SourceSystem)}' AND ExternalID = '${EscapeText(dedupeKey.ExternalID)}'`,
                  Fields: ['ID'],
                  MaxRows: 1,
                  ResultType: 'simple' as const,
              }
            : null;

        const requests: RunViewParams[] = existingQuery ? [typeQuery, existingQuery] : [typeQuery];
        const responses = typeof rv.RunViews === 'function'
            ? await rv.RunViews(requests, contextUser)
            : await Promise.all(requests.map((req) => rv.RunView<{ ID: string }>(req, contextUser)));

        const typeRes = responses[0];
        const type: LookupResult = typeRes?.Success
            ? { Success: true, ID: (typeRes.Results as Array<{ ID: string }> | undefined)?.[0]?.ID ?? null }
            : { Success: false, Error: typeRes?.ErrorMessage || 'RunView failed with no message.' };
        if (!type.Success) {
            result.Issues.push(`Could not look up ActivityType '${typeCode}': ${type.Error}`);
            return null;
        }
        if (!type.ID) {
            result.Issues.push(`No ActivityType with Code '${typeCode}' is seeded.`);
            return null;
        }

        if (!dedupeKey) return type.ID;
        const existingRes = responses[1];
        const existing: LookupResult = existingRes?.Success
            ? { Success: true, ID: (existingRes.Results as Array<{ ID: string }> | undefined)?.[0]?.ID ?? null }
            : { Success: false, Error: existingRes?.ErrorMessage || 'RunView failed with no message.' };
        if (!existing.Success) {
            result.Issues.push(
                `Could not check for an existing activity (${dedupeKey.SourceSystem} / ${dedupeKey.ExternalID}): ${existing.Error}`,
            );
            return null;
        }
        if (existing.ID) {
            result.Success = true;
            result.ActivityID = existing.ID;
            result.AlreadyPresent = true;
            return null;
        }
        return type.ID;
    }
}
