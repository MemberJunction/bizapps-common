/**
 * @fileoverview `PositionChangeEvaluator` — evaluates person job/title/employer transitions
 * against the `Activity.MeaningfulnessScore` warmth gate and records idempotent
 * `PersonPositionChangeEvent` rows in `__mj_BizAppsCommon`.
 *
 * Architectural guarantees:
 * - **Vendor-neutral match methods:** Maps external provider match channels (e.g. `ApolloPersonID`,
 *   `LinkedInURL`) to the canonical `ExternalIdentity` match method and populates the real
 *   `ExternalIdentityID` FK — zero vendor-specific lookup codes.
 * - **Consumer blindness:** Never imports or names downstream consumer apps (e.g., Tasks or Orders).
 *   Optional downstream dispatch is injected via {@link PositionChangeAlertDispatcher}, storing
 *   only generic soft references (`TaskID`, `StandingOrderSignalID`).
 * - **RLS-safe two-step warmth read:** Queries `ActivityLink` first via `RunView`, then reads
 *   `Activity.MeaningfulnessScore` by `ID IN (...)` with `CacheLocal: false` and `ResultType: 'simple'`.
 * - **Idempotent persistence:** Uses a deterministic `IdempotencyKey` (`UQ_PersonPositionChangeEvent_IdempotencyKey`)
 *   so replayed move/title events never create duplicate alerts.
 */

import { createHash } from 'node:crypto';
import {
    RunView,
    type IEntityDataProvider,
    type IMetadataProvider,
    type IRunViewProvider,
    type RunViewParams,
    type UserInfo,
} from '@memberjunction/core';
import {
    EscapeSQLString,
    IsValidUUID,
    NormalizeUUID,
    UUIDsEqual,
} from '@memberjunction/global';
import type { mjBizAppsCommonPersonPositionChangeEventEntity } from '@mj-biz-apps/common-entities';
import type {
    CommonPersonMatchChannel,
    PersonEmployerMovedEvent,
    PersonEmployerMovedListener,
} from './apollo-mover-sync-adapter.js';
import { CommonExternalIdentityEntityStore } from './external-identity-entity-store.js';

/** Entity names queried or persisted by {@link PositionChangeEvaluator}. */
export const POSITION_CHANGE_ENTITIES = {
    Person: 'MJ_BizApps_Common: People',
    Activity: 'MJ_BizApps_Common: Activities',
    ActivityLink: 'MJ_BizApps_Common: Activity Links',
    PositionChangeEventType: 'MJ_BizApps_Common: Position Change Event Types',
    PositionChangeMatchMethod: 'MJ_BizApps_Common: Position Change Match Methods',
    PersonPositionChangeEvent: 'MJ_BizApps_Common: Person Position Change Events',
} as const;

/** Canonical `PositionChangeEventType.Code` values seeded in `metadata/position-change-event-types/`. */
export type PositionChangeEventTypeCode = 'MovedOrganization' | 'ChangedTitle' | 'NewTopExecutive';

/** Canonical `PositionChangeMatchMethod.Code` values seeded in `metadata/position-change-match-methods/`. */
export type PositionChangeMatchMethodCode = 'ExternalIdentity' | 'Email' | 'HistoricalEmail' | 'Manual';

export type PositionChangePriority = 'Critical' | 'High' | 'Medium' | 'Low';
export type PositionChangeAlertStatus = 'Pending' | 'TaskCreated' | 'Suppressed' | 'Dismissed' | 'Actioned';

/** Default `Activity.MeaningfulnessScore` threshold for an activity to count as warm/meaningful. */
export const DEFAULT_WARMTH_MEANINGFULNESS_THRESHOLD = 3.0;

/** Default minimum count of meaningful activities required to pass the warmth gate. */
export const DEFAULT_MIN_MEANINGFUL_ACTIVITIES = 1;

/** Default lookback window (in days) for querying person activities. */
export const DEFAULT_WARMTH_LOOKBACK_DAYS = 365;

/** Provider interface required by {@link PositionChangeEvaluator}. */
export type PositionChangeEvaluatorProvider = IEntityDataProvider & IMetadataProvider & IRunViewProvider;

/** Candidate position change signal submitted to {@link PositionChangeEvaluator.Evaluate}. */
export interface PositionChangeCandidateInput {
    PersonID: string;
    PreviousOrganizationID?: string | null;
    NewOrganizationID?: string | null;
    PreviousTitle?: string | null;
    NewTitle?: string | null;
    IsNewTopExecutive?: boolean;
    EffectiveDate: Date;
    /** Explicit event type code; when omitted, inferred from org change & `IsNewTopExecutive`. */
    EventTypeCode?: PositionChangeEventTypeCode;
    /** Match method code or upstream `CommonPersonMatchChannel` (automatically normalized). */
    MatchMethod: PositionChangeMatchMethodCode | CommonPersonMatchChannel;
    /** Optional explicit `ExternalIdentity.ID` FK; auto-resolved when matched via ExternalIdentity. */
    ExternalIdentityID?: string | null;
    /** Optional external provider code hint (`'Apollo'`, `'LinkedIn'`, etc.) for auto-resolving `ExternalIdentityID`. */
    ExternalProviderCode?: string | null;
    /** Optional explicit idempotency key; defaults to deterministic key from transition attributes. */
    IdempotencyKey?: string;
}

/** Activity warmth summary computed from `Activity.MeaningfulnessScore`. */
export interface PersonActivityWarmthSummary {
    MaxMeaningfulnessScore: number | null;
    MeaningfulActivityCount: number;
    TotalScoredActivities: number;
    PassesWarmthGate: boolean;
}

/** Optional downstream alert dispatcher (e.g. creating a Task or signaling a StandingOrder). */
export type PositionChangeAlertDispatcher = (
    event: mjBizAppsCommonPersonPositionChangeEventEntity,
    warmth: PersonActivityWarmthSummary,
) => Promise<{
    TaskID?: string | null;
    StandingOrderSignalID?: string | null;
} | null>;

/** Outcome returned by {@link PositionChangeEvaluator.Evaluate}. */
export interface PositionChangeEvaluationResult {
    Created: boolean;
    DuplicateSkipped: boolean;
    EventID: string;
    IdempotencyKey: string;
    EventTypeCode: PositionChangeEventTypeCode;
    MatchMethodCode: PositionChangeMatchMethodCode;
    ExternalIdentityID: string | null;
    Priority: PositionChangePriority;
    AlertStatus: PositionChangeAlertStatus;
    Warmth: PersonActivityWarmthSummary;
    TaskID: string | null;
    StandingOrderSignalID: string | null;
}

/** Configuration for {@link PositionChangeEvaluator}. */
export interface PositionChangeEvaluatorConfig {
    Provider: PositionChangeEvaluatorProvider;
    ContextUser: UserInfo;
    /** Minimum `Activity.MeaningfulnessScore` (0..5) required to pass warmth gate (default `3.0`). */
    WarmthMeaningfulnessThreshold?: number;
    /** Minimum count of activities >= threshold required to pass warmth gate (default `1`). */
    MinMeaningfulActivityCount?: number;
    /** Activity lookback window in days (default `365`). */
    WarmthLookbackDays?: number;
    /**
     * When `true`, `NewTopExecutive` events bypass the warmth gate so new CEO / Executive Director
     * transitions at cold accounts still raise `Pending` alerts (default `false` — strict warmth gate).
     */
    BypassWarmthGateForNewTopExecutive?: boolean;
    /** Score threshold at or above which `Medium` / `High` alerts escalate one priority tier (default `4.0`). */
    HighWarmthEscalationScore?: number;
    /** Optional downstream dispatcher invoked when an alert passes the warmth gate. */
    AlertDispatcher?: PositionChangeAlertDispatcher;
    /** Clock override for deterministic testing. */
    Now?: () => Date;
}

interface EventTypeLookupRow {
    ID: string;
    Code: string;
    DefaultPriority: PositionChangePriority;
    IsActive: boolean;
}

interface MatchMethodLookupRow {
    ID: string;
    Code: string;
    IsActive: boolean;
}

interface ActivityLinkRow {
    ID: string;
    ActivityID: string;
}

interface ActivityScoreRow {
    ID: string;
    MeaningfulnessScore: number | string | null;
    StartedAt: string | Date | null;
}

interface ExistingEventRow {
    ID: string;
    IdempotencyKey: string;
    ExternalIdentityID: string | null;
    Priority: PositionChangePriority;
    AlertStatus: PositionChangeAlertStatus;
    MaxMeaningfulnessScore: number | string | null;
    MeaningfulActivityCount: number;
    TaskID: string | null;
    StandingOrderSignalID: string | null;
}

function parseNumericScore(raw: number | string | null | undefined): number | null {
    if (typeof raw === 'number') {
        return Number.isFinite(raw) ? raw : null;
    }
    if (typeof raw === 'string' && raw.trim().length > 0) {
        const parsed = Number(raw);
        return Number.isFinite(parsed) ? parsed : null;
    }
    return null;
}

const ACTIVITY_IN_CHUNK_SIZE = 200;
const PRIORITY_ORDER: readonly PositionChangePriority[] = ['Low', 'Medium', 'High', 'Critical'];

/**
 * Normalizes any upstream match channel (including provider-specific channels like
 * `ApolloPersonID` or `LinkedInURL`) into the vendor-neutral `PositionChangeMatchMethod.Code`.
 */
export function NormalizePositionChangeMatchMethod(
    raw: PositionChangeMatchMethodCode | CommonPersonMatchChannel,
): { MatchMethodCode: PositionChangeMatchMethodCode; InferredProviderCode: string | null } {
    switch (raw) {
        case 'ExternalIdentity':
            return { MatchMethodCode: 'ExternalIdentity', InferredProviderCode: null };
        case 'ApolloPersonID':
            return { MatchMethodCode: 'ExternalIdentity', InferredProviderCode: 'Apollo' };
        case 'LinkedInURL':
            return { MatchMethodCode: 'ExternalIdentity', InferredProviderCode: 'LinkedIn' };
        case 'Email':
            return { MatchMethodCode: 'Email', InferredProviderCode: null };
        case 'HistoricalEmail':
            return { MatchMethodCode: 'HistoricalEmail', InferredProviderCode: null };
        case 'Manual':
        case 'None':
        default:
            return { MatchMethodCode: 'Manual', InferredProviderCode: null };
    }
}

/**
 * Determines the canonical `PositionChangeEventTypeCode` for a position change candidate.
 */
export function ResolvePositionChangeEventTypeCode(
    input: Pick<
        PositionChangeCandidateInput,
        'EventTypeCode' | 'IsNewTopExecutive' | 'PreviousOrganizationID' | 'NewOrganizationID'
    >,
): PositionChangeEventTypeCode {
    if (input.EventTypeCode) {
        return input.EventTypeCode;
    }
    if (input.IsNewTopExecutive) {
        return 'NewTopExecutive';
    }
    if (
        input.NewOrganizationID &&
        (!input.PreviousOrganizationID || !UUIDsEqual(input.PreviousOrganizationID, input.NewOrganizationID))
    ) {
        return 'MovedOrganization';
    }
    return 'ChangedTitle';
}

/**
 * Computes a deterministic, bounded (`<= 150` chars) `IdempotencyKey` for a position change event.
 */
export function ComputePositionChangeIdempotencyKey(params: {
    EventTypeCode: PositionChangeEventTypeCode;
    PersonID: string;
    PreviousOrganizationID?: string | null;
    NewOrganizationID?: string | null;
    NewTitle?: string | null;
    EffectiveDate: Date;
}): string {
    const datePart = params.EffectiveDate.toISOString().slice(0, 10);
    const canonical = [
        params.EventTypeCode,
        NormalizeUUID(params.PersonID),
        params.PreviousOrganizationID ? NormalizeUUID(params.PreviousOrganizationID) : 'none',
        params.NewOrganizationID ? NormalizeUUID(params.NewOrganizationID) : 'none',
        (params.NewTitle ?? '').trim().toLowerCase().replace(/\s+/g, ' '),
        datePart,
    ].join('|');
    const digest = createHash('sha256').update(canonical).digest('hex').slice(0, 40);
    return `${params.EventTypeCode}:${datePart}:${digest}`;
}

/**
 * Pure warmth aggregation over a list of `Activity.MeaningfulnessScore` readings.
 */
export function EvaluateActivityWarmth(
    scores: ReadonlyArray<number | null | undefined>,
    threshold: number = DEFAULT_WARMTH_MEANINGFULNESS_THRESHOLD,
    minMeaningfulCount: number = DEFAULT_MIN_MEANINGFUL_ACTIVITIES,
): PersonActivityWarmthSummary {
    let maxScore: number | null = null;
    let meaningfulCount = 0;
    let totalScored = 0;

    for (const raw of scores) {
        if (typeof raw !== 'number' || !Number.isFinite(raw)) {
            continue;
        }
        const bounded = Math.round(Math.min(5, Math.max(0, raw)) * 100) / 100;
        totalScored += 1;
        if (maxScore === null || bounded > maxScore) {
            maxScore = bounded;
        }
        if (bounded >= threshold) {
            meaningfulCount += 1;
        }
    }

    const passes =
        maxScore !== null && maxScore >= threshold && meaningfulCount >= Math.max(1, minMeaningfulCount);

    return {
        MaxMeaningfulnessScore: maxScore,
        MeaningfulActivityCount: meaningfulCount,
        TotalScoredActivities: totalScored,
        PassesWarmthGate: passes,
    };
}

/**
 * Computes the final alert priority from event type default priority, `IsNewTopExecutive`,
 * and activity warmth score.
 */
export function ComputePositionChangePriority(params: {
    DefaultPriority: PositionChangePriority;
    IsNewTopExecutive: boolean;
    Warmth: PersonActivityWarmthSummary;
    HighWarmthEscalationScore?: number;
}): PositionChangePriority {
    if (params.IsNewTopExecutive) {
        return 'Critical';
    }
    let idx = PRIORITY_ORDER.indexOf(params.DefaultPriority);
    if (idx < 0) {
        idx = 1; // Medium
    }
    const escalationScore = params.HighWarmthEscalationScore ?? 4.0;
    if (
        params.Warmth.PassesWarmthGate &&
        params.Warmth.MaxMeaningfulnessScore !== null &&
        params.Warmth.MaxMeaningfulnessScore >= escalationScore
    ) {
        idx = Math.min(PRIORITY_ORDER.length - 1, idx + 1);
    }
    return PRIORITY_ORDER[idx];
}

function chunk<T>(items: ReadonlyArray<T>, size: number): T[][] {
    const out: T[][] = [];
    for (let i = 0; i < items.length; i += size) {
        out.push(items.slice(i, i + size));
    }
    return out;
}

/**
 * Evaluates person position changes against `Activity.MeaningfulnessScore` warmth gates and
 * persists idempotent `PersonPositionChangeEvent` rows.
 */
export class PositionChangeEvaluator {
    private readonly provider: PositionChangeEvaluatorProvider;
    private readonly contextUser: UserInfo;
    private readonly warmthThreshold: number;
    private readonly minMeaningfulActivities: number;
    private readonly lookbackDays: number;
    private readonly bypassWarmthForTopExec: boolean;
    private readonly highWarmthEscalationScore: number;
    private readonly alertDispatcher?: PositionChangeAlertDispatcher;
    private readonly nowFn: () => Date;
    private readonly identityStore: CommonExternalIdentityEntityStore;

    public constructor(config: PositionChangeEvaluatorConfig) {
        this.provider = config.Provider;
        this.contextUser = config.ContextUser;
        this.warmthThreshold = config.WarmthMeaningfulnessThreshold ?? DEFAULT_WARMTH_MEANINGFULNESS_THRESHOLD;
        this.minMeaningfulActivities = config.MinMeaningfulActivityCount ?? DEFAULT_MIN_MEANINGFUL_ACTIVITIES;
        this.lookbackDays = config.WarmthLookbackDays ?? DEFAULT_WARMTH_LOOKBACK_DAYS;
        this.bypassWarmthForTopExec = config.BypassWarmthGateForNewTopExecutive ?? false;
        this.highWarmthEscalationScore = config.HighWarmthEscalationScore ?? 4.0;
        this.alertDispatcher = config.AlertDispatcher;
        this.nowFn = config.Now ?? (() => new Date());
        this.identityStore = new CommonExternalIdentityEntityStore(config.Provider, config.ContextUser);
    }

    /**
     * Evaluates a single position-change candidate, computes activity warmth from
     * `Activity.MeaningfulnessScore`, enforces idempotency, persists `PersonPositionChangeEvent`,
     * and optionally dispatches a downstream alert when the warmth gate passes.
     */
    public async Evaluate(candidate: PositionChangeCandidateInput): Promise<PositionChangeEvaluationResult> {
        if (!IsValidUUID(candidate.PersonID)) {
            throw new Error(`Invalid PersonID '${candidate.PersonID}'.`);
        }

        const now = this.nowFn();
        const eventTypeCode = ResolvePositionChangeEventTypeCode(candidate);
        const { MatchMethodCode: matchMethodCode, InferredProviderCode: inferredProvider } =
            NormalizePositionChangeMatchMethod(candidate.MatchMethod);

        const idempotencyKey =
            candidate.IdempotencyKey?.trim().slice(0, 150) ||
            ComputePositionChangeIdempotencyKey({
                EventTypeCode: eventTypeCode,
                PersonID: candidate.PersonID,
                PreviousOrganizationID: candidate.PreviousOrganizationID,
                NewOrganizationID: candidate.NewOrganizationID,
                NewTitle: candidate.NewTitle,
                EffectiveDate: candidate.EffectiveDate,
            });

        // Batch lookup: EventType, MatchMethod, and Idempotency check in a single RunViews round-trip.
        const rv = RunView.FromMetadataProvider(this.provider);
        const [eventTypeRes, matchMethodRes, existingRes] = await rv.RunViews(
            [
                {
                    EntityName: POSITION_CHANGE_ENTITIES.PositionChangeEventType,
                    Fields: ['ID', 'Code', 'DefaultPriority', 'IsActive'],
                    ExtraFilter: `Code = '${EscapeSQLString(eventTypeCode)}' AND IsActive = 1`,
                    MaxRows: 1,
                    CacheLocal: false,
                    ResultType: 'simple',
                },
                {
                    EntityName: POSITION_CHANGE_ENTITIES.PositionChangeMatchMethod,
                    Fields: ['ID', 'Code', 'IsActive'],
                    ExtraFilter: `Code = '${EscapeSQLString(matchMethodCode)}' AND IsActive = 1`,
                    MaxRows: 1,
                    CacheLocal: false,
                    ResultType: 'simple',
                },
                {
                    EntityName: POSITION_CHANGE_ENTITIES.PersonPositionChangeEvent,
                    Fields: [
                        'ID',
                        'IdempotencyKey',
                        'ExternalIdentityID',
                        'Priority',
                        'AlertStatus',
                        'MaxMeaningfulnessScore',
                        'MeaningfulActivityCount',
                        'TaskID',
                        'StandingOrderSignalID',
                    ],
                    ExtraFilter: `IdempotencyKey = '${EscapeSQLString(idempotencyKey)}'`,
                    MaxRows: 1,
                    CacheLocal: false,
                    ResultType: 'simple',
                },
            ],
            this.contextUser,
        );

        const existing = existingRes.Success ? (existingRes.Results as ExistingEventRow[])[0] : undefined;
        if (existing) {
            return await this.handleExistingEvent(existing, eventTypeCode, matchMethodCode);
        }

        const eventType = eventTypeRes.Success ? (eventTypeRes.Results as EventTypeLookupRow[])[0] : undefined;
        if (!eventType) {
            throw new Error(`Active PositionChangeEventType '${eventTypeCode}' not found.`);
        }
        const matchMethod = matchMethodRes.Success ? (matchMethodRes.Results as MatchMethodLookupRow[])[0] : undefined;
        if (!matchMethod) {
            throw new Error(`Active PositionChangeMatchMethod '${matchMethodCode}' not found.`);
        }

        // Resolve and verify ExternalIdentityID ownership against candidate.PersonID
        let externalIdentityID: string | null = null;
        if (candidate.ExternalIdentityID && IsValidUUID(candidate.ExternalIdentityID)) {
            await this.verifyExternalIdentityOwnership(candidate.ExternalIdentityID, candidate.PersonID);
            externalIdentityID = candidate.ExternalIdentityID;
        } else if (matchMethodCode === 'ExternalIdentity') {
            externalIdentityID = await this.identityStore.FindMatchedIdentityIDForPerson(
                candidate.PersonID,
                candidate.ExternalProviderCode ?? inferredProvider,
            );
        }

        // Compute Activity.MeaningfulnessScore warmth gate (RLS-safe two-step entity read)
        const warmth = await this.ComputePersonActivityWarmth(candidate.PersonID, now);
        const isNewTopExec = Boolean(candidate.IsNewTopExecutive || eventTypeCode === 'NewTopExecutive');
        const priority = ComputePositionChangePriority({
            DefaultPriority: eventType.DefaultPriority,
            IsNewTopExecutive: isNewTopExec,
            Warmth: warmth,
            HighWarmthEscalationScore: this.highWarmthEscalationScore,
        });

        const shouldAlert = warmth.PassesWarmthGate || (this.bypassWarmthForTopExec && isNewTopExec);
        const initialStatus: PositionChangeAlertStatus = shouldAlert ? 'Pending' : 'Suppressed';

        const entity = await this.provider.GetEntityObject<mjBizAppsCommonPersonPositionChangeEventEntity>(
            POSITION_CHANGE_ENTITIES.PersonPositionChangeEvent,
            this.contextUser,
        );
        entity.NewRecord();
        entity.IdempotencyKey = idempotencyKey;
        entity.PositionChangeEventTypeID = eventType.ID;
        entity.PositionChangeMatchMethodID = matchMethod.ID;
        entity.ExternalIdentityID = externalIdentityID;
        entity.PersonID = candidate.PersonID;
        entity.PreviousOrganizationID =
            candidate.PreviousOrganizationID && IsValidUUID(candidate.PreviousOrganizationID)
                ? candidate.PreviousOrganizationID
                : null;
        entity.NewOrganizationID =
            candidate.NewOrganizationID && IsValidUUID(candidate.NewOrganizationID)
                ? candidate.NewOrganizationID
                : null;
        entity.PreviousTitle = candidate.PreviousTitle?.trim().slice(0, 255) || null;
        entity.NewTitle = candidate.NewTitle?.trim().slice(0, 255) || null;
        entity.IsNewTopExecutive = isNewTopExec;
        entity.EffectiveDate = candidate.EffectiveDate;
        entity.MaxMeaningfulnessScore = warmth.MaxMeaningfulnessScore;
        entity.MeaningfulActivityCount = warmth.MeaningfulActivityCount;
        entity.Priority = priority;
        entity.AlertStatus = initialStatus;
        entity.DetectedAt = now;

        const saved = await entity.Save();
        if (!saved) {
            // Re-check idempotency key to handle concurrent worker insert race cleanly.
            const raced = await this.findExistingByIdempotencyKey(idempotencyKey);
            if (raced) {
                return await this.handleExistingEvent(raced, eventTypeCode, matchMethodCode);
            }
            throw new Error(
                `Failed to save PersonPositionChangeEvent: ${entity.LatestResult?.CompleteMessage ?? 'unknown error'}`,
            );
        }

        if (shouldAlert && this.alertDispatcher) {
            await this.dispatchAndStamp(entity, warmth);
        }

        return {
            Created: true,
            DuplicateSkipped: false,
            EventID: entity.ID,
            IdempotencyKey: entity.IdempotencyKey,
            EventTypeCode: eventTypeCode,
            MatchMethodCode: matchMethodCode,
            ExternalIdentityID: entity.ExternalIdentityID,
            Priority: entity.Priority,
            AlertStatus: entity.AlertStatus,
            Warmth: warmth,
            TaskID: entity.TaskID,
            StandingOrderSignalID: entity.StandingOrderSignalID,
        };
    }

    private async handleExistingEvent(
        existing: ExistingEventRow,
        eventTypeCode: PositionChangeEventTypeCode,
        matchMethodCode: PositionChangeMatchMethodCode,
    ): Promise<PositionChangeEvaluationResult> {
        const existingWarmth: PersonActivityWarmthSummary = {
            MaxMeaningfulnessScore: parseNumericScore(existing.MaxMeaningfulnessScore),
            MeaningfulActivityCount: existing.MeaningfulActivityCount,
            TotalScoredActivities: existing.MeaningfulActivityCount,
            PassesWarmthGate: existing.AlertStatus !== 'Suppressed',
        };

        // Retry-safe dispatch: if a previous attempt saved Pending without either TaskID or
        // StandingOrderSignalID (e.g., dispatcher threw before completing), re-run the dispatcher now.
        if (
            existing.AlertStatus === 'Pending' &&
            !existing.TaskID &&
            !existing.StandingOrderSignalID &&
            this.alertDispatcher
        ) {
            const entity = await this.provider.GetEntityObject<mjBizAppsCommonPersonPositionChangeEventEntity>(
                POSITION_CHANGE_ENTITIES.PersonPositionChangeEvent,
                this.contextUser,
            );
            if (await entity.Load(existing.ID)) {
                await this.dispatchAndStamp(entity, existingWarmth);
                return {
                    Created: false,
                    DuplicateSkipped: true,
                    EventID: entity.ID,
                    IdempotencyKey: entity.IdempotencyKey,
                    EventTypeCode: eventTypeCode,
                    MatchMethodCode: matchMethodCode,
                    ExternalIdentityID: entity.ExternalIdentityID,
                    Priority: entity.Priority,
                    AlertStatus: entity.AlertStatus,
                    Warmth: existingWarmth,
                    TaskID: entity.TaskID,
                    StandingOrderSignalID: entity.StandingOrderSignalID,
                };
            }
        }

        return {
            Created: false,
            DuplicateSkipped: true,
            EventID: existing.ID,
            IdempotencyKey: existing.IdempotencyKey,
            EventTypeCode: eventTypeCode,
            MatchMethodCode: matchMethodCode,
            ExternalIdentityID: existing.ExternalIdentityID,
            Priority: existing.Priority,
            AlertStatus: existing.AlertStatus,
            Warmth: existingWarmth,
            TaskID: existing.TaskID,
            StandingOrderSignalID: existing.StandingOrderSignalID,
        };
    }

    private async dispatchAndStamp(
        entity: mjBizAppsCommonPersonPositionChangeEventEntity,
        warmth: PersonActivityWarmthSummary,
    ): Promise<void> {
        if (!this.alertDispatcher) {
            return;
        }
        const dispatched = await this.alertDispatcher(entity, warmth);
        if (!dispatched || (!dispatched.TaskID && !dispatched.StandingOrderSignalID)) {
            return;
        }
        if (dispatched.TaskID && IsValidUUID(dispatched.TaskID)) {
            entity.TaskID = dispatched.TaskID;
            entity.AlertStatus = 'TaskCreated';
        }
        if (dispatched.StandingOrderSignalID) {
            entity.StandingOrderSignalID = dispatched.StandingOrderSignalID.slice(0, 150);
        }
        const updated = await entity.Save();
        if (!updated) {
            throw new Error(
                `PositionChangeEvaluator failed to stamp dispatch IDs on PersonPositionChangeEvent '${entity.ID}': ${entity.LatestResult?.CompleteMessage ?? 'unknown error'}`,
            );
        }
    }

    private async findExistingByIdempotencyKey(idempotencyKey: string): Promise<ExistingEventRow | null> {
        const rv = RunView.FromMetadataProvider(this.provider);
        const res = await rv.RunView<ExistingEventRow>(
            {
                EntityName: POSITION_CHANGE_ENTITIES.PersonPositionChangeEvent,
                Fields: [
                    'ID',
                    'IdempotencyKey',
                    'ExternalIdentityID',
                    'Priority',
                    'AlertStatus',
                    'MaxMeaningfulnessScore',
                    'MeaningfulActivityCount',
                    'TaskID',
                    'StandingOrderSignalID',
                ],
                ExtraFilter: `IdempotencyKey = '${EscapeSQLString(idempotencyKey)}'`,
                MaxRows: 1,
                CacheLocal: false,
                ResultType: 'simple',
            },
            this.contextUser,
        );
        return res.Success ? (res.Results[0] ?? null) : null;
    }

    private async verifyExternalIdentityOwnership(externalIdentityID: string, personID: string): Promise<void> {
        const rv = RunView.FromMetadataProvider(this.provider);
        const res = await rv.RunView<{ ID: string; PersonID: string | null }>(
            {
                EntityName: 'MJ_BizApps_Common: External Identities',
                Fields: ['ID', 'PersonID'],
                ExtraFilter: `ID = '${EscapeSQLString(externalIdentityID)}'`,
                MaxRows: 1,
                CacheLocal: false,
                ResultType: 'simple',
            },
            this.contextUser,
        );
        const row = res.Success ? res.Results[0] : undefined;
        if (!row || !row.PersonID || !UUIDsEqual(row.PersonID, personID)) {
            throw new Error(
                `ExternalIdentity '${externalIdentityID}' does not belong to Person '${personID}'.`,
            );
        }
    }

    /**
     * RLS-safe two-step read computing a person's `Activity.MeaningfulnessScore` warmth profile
     * within the configured lookback window.
     */
    public async ComputePersonActivityWarmth(
        personID: string,
        referenceDate: Date = this.nowFn(),
    ): Promise<PersonActivityWarmthSummary> {
        if (!IsValidUUID(personID)) {
            return EvaluateActivityWarmth([], this.warmthThreshold, this.minMeaningfulActivities);
        }

        const personEntity = this.provider.EntityByName(POSITION_CHANGE_ENTITIES.Person);
        const linkEntity = this.provider.EntityByName(POSITION_CHANGE_ENTITIES.ActivityLink);
        const actEntity = this.provider.EntityByName(POSITION_CHANGE_ENTITIES.Activity);
        if (!personEntity || !linkEntity || !actEntity) {
            return EvaluateActivityWarmth([], this.warmthThreshold, this.minMeaningfulActivities);
        }

        const canReadLinks = linkEntity.GetUserPermisions?.(this.contextUser)?.CanRead !== false;
        const canReadActivities = actEntity.GetUserPermisions?.(this.contextUser)?.CanRead !== false;
        if (!canReadLinks || !canReadActivities) {
            return EvaluateActivityWarmth([], this.warmthThreshold, this.minMeaningfulActivities);
        }

        const rv = RunView.FromMetadataProvider(this.provider);
        const safeEntityId = EscapeSQLString(personEntity.ID);
        const safePersonId = EscapeSQLString(personID);

        // Step 1: Read ActivityLink rows for this Person (RLS-safe, never raw SQL subqueries)
        const linkRes = await rv.RunView<ActivityLinkRow>(
            {
                EntityName: POSITION_CHANGE_ENTITIES.ActivityLink,
                Fields: ['ID', 'ActivityID'],
                ExtraFilter: `EntityID = '${safeEntityId}' AND (RecordUUID = '${safePersonId}' OR RecordID = '${safePersonId}')`,
                CacheLocal: false,
                ResultType: 'simple',
            },
            this.contextUser,
        );
        if (!linkRes.Success || linkRes.Results.length === 0) {
            return EvaluateActivityWarmth([], this.warmthThreshold, this.minMeaningfulActivities);
        }

        const seenActIds = new Set<string>();
        const activityIDs: string[] = [];
        for (const row of linkRes.Results) {
            if (row.ActivityID && IsValidUUID(row.ActivityID)) {
                const norm = NormalizeUUID(row.ActivityID);
                if (!seenActIds.has(norm)) {
                    seenActIds.add(norm);
                    activityIDs.push(row.ActivityID);
                }
            }
        }
        if (activityIDs.length === 0) {
            return EvaluateActivityWarmth([], this.warmthThreshold, this.minMeaningfulActivities);
        }

        // Step 2: Batched read of Activity.MeaningfulnessScore within lookback window
        const lookbackStart = new Date(referenceDate.getTime() - this.lookbackDays * 24 * 60 * 60 * 1000);
        const safeStartIso = EscapeSQLString(lookbackStart.toISOString());

        const queries: RunViewParams[] = chunk(activityIDs, ACTIVITY_IN_CHUNK_SIZE).map((batch) => {
            const idList = batch.map((id) => `'${EscapeSQLString(id)}'`).join(', ');
            return {
                EntityName: POSITION_CHANGE_ENTITIES.Activity,
                Fields: ['ID', 'MeaningfulnessScore', 'StartedAt'],
                ExtraFilter:
                    `ID IN (${idList}) AND MeaningfulnessScore IS NOT NULL ` +
                    `AND StartedAt >= '${safeStartIso}'`,
                CacheLocal: false,
                ResultType: 'simple',
            };
        });

        const scoreResults = await rv.RunViews<ActivityScoreRow>(queries, this.contextUser);
        const scores: number[] = [];
        for (const res of scoreResults) {
            if (!res.Success) {
                continue;
            }
            for (const row of res.Results) {
                const parsed = parseNumericScore(row.MeaningfulnessScore);
                if (parsed !== null) {
                    scores.push(parsed);
                }
            }
        }

        return EvaluateActivityWarmth(scores, this.warmthThreshold, this.minMeaningfulActivities);
    }

    /**
     * Creates a `PersonEmployerMovedListener` ready to wire directly into
     * `CommonApolloMoverSyncAdapterConfig.OnPersonEmployerMoved`.
     */
    public CreateEmployerMoveListener(): PersonEmployerMovedListener {
        return async (event: PersonEmployerMovedEvent): Promise<void> => {
            await this.Evaluate({
                PersonID: event.personId,
                PreviousOrganizationID: event.originOrganizationId,
                NewOrganizationID: event.destinationOrganizationId,
                PreviousTitle: event.previousTitle,
                NewTitle: event.newTitle,
                IsNewTopExecutive: event.isTopExecutive === true,
                EffectiveDate: event.effectiveDate,
                MatchMethod: event.matchedBy,
            });
        };
    }
}
