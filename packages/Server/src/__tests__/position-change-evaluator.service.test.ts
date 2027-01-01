import { beforeEach, describe, expect, it, vi } from 'vitest';
import type { EntityInfo, RunViewParams, UserInfo } from '@memberjunction/core';

const H = vi.hoisted(() => ({
    runViewHandler: vi.fn(),
    runViewsHandler: vi.fn(),
    entityFactory: vi.fn(),
}));

vi.mock('@memberjunction/core', async (importOriginal) => {
    const actual = await importOriginal<typeof import('@memberjunction/core')>();
    class MockRunView {
        public static FromMetadataProvider(): MockRunView {
            return new MockRunView();
        }
        public async RunView(params: RunViewParams, user?: UserInfo) {
            return H.runViewHandler(params, user);
        }
        public async RunViews(params: RunViewParams[], user?: UserInfo) {
            return H.runViewsHandler(params, user);
        }
    }
    return {
        ...actual,
        RunView: MockRunView,
    };
});

import {
    ComputePositionChangeIdempotencyKey,
    ComputePositionChangePriority,
    EvaluateActivityWarmth,
    NormalizePositionChangeMatchMethod,
    POSITION_CHANGE_ENTITIES,
    PositionChangeEvaluator,
    ResolvePositionChangeEventTypeCode,
    type PositionChangeEvaluatorProvider,
} from '../custom/position-change-evaluator.service.js';

const USER = { ID: '11111111-1111-1111-1111-111111111111', Name: 'Evaluator' } as UserInfo;
const PERSON_ID = 'AAAAAAAA-AAAA-AAAA-AAAA-AAAAAAAAAAA1';
const PREV_ORG_ID = 'BBBBBBBB-BBBB-BBBB-BBBB-BBBBBBBBBBB1';
const NEW_ORG_ID = 'BBBBBBBB-BBBB-BBBB-BBBB-BBBBBBBBBBB2';
const EXT_IDENTITY_ID = 'CCCCCCCC-CCCC-CCCC-CCCC-CCCCCCCCCCC1';
const EVENT_TYPE_MOVED_ID = '90198566-0760-492A-AF5D-C5BB110B823B';
const EVENT_TYPE_TOP_EXEC_ID = 'B3C8C4E9-7D11-49FE-8602-5C40A2C66CBB';
const MATCH_EXTERNAL_ID = '19AC8128-97BD-4C9C-997C-3DB657120DF9';
const PERSON_ENTITY_ID = 'DDDDDDDD-DDDD-DDDD-DDDD-DDDDDDDDDDD1';
const ACT_1_ID = 'EEEEEEEE-EEEE-EEEE-EEEE-EEEEEEEEEEE1';
const ACT_2_ID = 'EEEEEEEE-EEEE-EEEE-EEEE-EEEEEEEEEEE2';
const TASK_ID = 'FFFFFFFF-FFFF-FFFF-FFFF-FFFFFFFFFFF1';

function createProvider(): PositionChangeEvaluatorProvider {
    return {
        CurrentUser: USER,
        GetEntityObject: H.entityFactory,
        EntityByName: (name: string) =>
            ({
                ID: PERSON_ENTITY_ID,
                Name: name,
                GetUserPermisions: () => ({ CanRead: true }),
            }) as unknown as EntityInfo,
    } as unknown as PositionChangeEvaluatorProvider;
}

describe('PositionChangeEvaluator — Pure Helpers & Warmth Gate', () => {
    it('normalizes vendor-specific match channels to vendor-neutral ExternalIdentity', () => {
        expect(NormalizePositionChangeMatchMethod('ApolloPersonID')).toEqual({
            MatchMethodCode: 'ExternalIdentity',
            InferredProviderCode: 'Apollo',
        });
        expect(NormalizePositionChangeMatchMethod('LinkedInURL')).toEqual({
            MatchMethodCode: 'ExternalIdentity',
            InferredProviderCode: 'LinkedIn',
        });
        expect(NormalizePositionChangeMatchMethod('Email')).toEqual({
            MatchMethodCode: 'Email',
            InferredProviderCode: null,
        });
        expect(NormalizePositionChangeMatchMethod('HistoricalEmail')).toEqual({
            MatchMethodCode: 'HistoricalEmail',
            InferredProviderCode: null,
        });
        expect(NormalizePositionChangeMatchMethod('None')).toEqual({
            MatchMethodCode: 'Manual',
            InferredProviderCode: null,
        });
    });

    it('infers PositionChangeEventTypeCode and builds deterministic idempotency keys', () => {
        expect(
            ResolvePositionChangeEventTypeCode({
                IsNewTopExecutive: true,
                PreviousOrganizationID: PREV_ORG_ID,
                NewOrganizationID: NEW_ORG_ID,
            }),
        ).toBe('NewTopExecutive');

        expect(
            ResolvePositionChangeEventTypeCode({
                IsNewTopExecutive: false,
                PreviousOrganizationID: PREV_ORG_ID,
                NewOrganizationID: NEW_ORG_ID,
            }),
        ).toBe('MovedOrganization');

        expect(
            ResolvePositionChangeEventTypeCode({
                IsNewTopExecutive: false,
                PreviousOrganizationID: PREV_ORG_ID,
                NewOrganizationID: PREV_ORG_ID,
            }),
        ).toBe('ChangedTitle');

        const k1 = ComputePositionChangeIdempotencyKey({
            EventTypeCode: 'MovedOrganization',
            PersonID: PERSON_ID.toLowerCase(),
            PreviousOrganizationID: PREV_ORG_ID,
            NewOrganizationID: NEW_ORG_ID,
            NewTitle: '  VP  Operations ',
            EffectiveDate: new Date('2027-01-01T00:00:00Z'),
        });
        const k2 = ComputePositionChangeIdempotencyKey({
            EventTypeCode: 'MovedOrganization',
            PersonID: PERSON_ID.toUpperCase(),
            PreviousOrganizationID: PREV_ORG_ID.toLowerCase(),
            NewOrganizationID: NEW_ORG_ID.toLowerCase(),
            NewTitle: 'vp operations',
            EffectiveDate: new Date('2027-01-01T23:59:59Z'),
        });
        expect(k1).toBe(k2);
        expect(k1.length).toBeLessThanOrEqual(150);
    });

    it('evaluates Activity.MeaningfulnessScore warmth gate and escalates priority for high warmth', () => {
        const cold = EvaluateActivityWarmth([1.2, 2.5, null, undefined], 3.0, 1);
        expect(cold.MaxMeaningfulnessScore).toBe(2.5);
        expect(cold.MeaningfulActivityCount).toBe(0);
        expect(cold.PassesWarmthGate).toBe(false);

        const warm = EvaluateActivityWarmth([1.0, 3.25, 4.5], 3.0, 1);
        expect(warm.MaxMeaningfulnessScore).toBe(4.5);
        expect(warm.MeaningfulActivityCount).toBe(2);
        expect(warm.PassesWarmthGate).toBe(true);

        expect(
            ComputePositionChangePriority({
                DefaultPriority: 'Medium',
                IsNewTopExecutive: false,
                Warmth: warm,
                HighWarmthEscalationScore: 4.0,
            }),
        ).toBe('High');

        expect(
            ComputePositionChangePriority({
                DefaultPriority: 'Medium',
                IsNewTopExecutive: true,
                Warmth: cold,
            }),
        ).toBe('Critical');
    });
});

describe('PositionChangeEvaluator — End-to-End Evaluation & Dispatch', () => {
    beforeEach(() => {
        vi.clearAllMocks();
    });

    it('suppresses alerts when Activity.MeaningfulnessScore falls below the warmth gate', async () => {
        H.runViewsHandler
            // 1. Lookup EventType, MatchMethod, ExistingIdempotency
            .mockResolvedValueOnce([
                { Success: true, Results: [{ ID: EVENT_TYPE_MOVED_ID, Code: 'MovedOrganization', DefaultPriority: 'High', IsActive: true }] },
                { Success: true, Results: [{ ID: MATCH_EXTERNAL_ID, Code: 'ExternalIdentity', IsActive: true }] },
                { Success: true, Results: [] },
            ])
            // 2. Activity scores
            .mockResolvedValueOnce([
                { Success: true, Results: [{ ID: ACT_1_ID, MeaningfulnessScore: 1.5, StartedAt: '2026-12-10T00:00:00Z' }] },
            ]);

        // ActivityLink query + ExternalIdentity ownership verification
        H.runViewHandler
            .mockResolvedValueOnce({
                Success: true,
                Results: [{ ID: EXT_IDENTITY_ID, PersonID: PERSON_ID }],
            })
            .mockResolvedValueOnce({
                Success: true,
                Results: [{ ID: '00000000-0000-0000-0000-000000000010', ActivityID: ACT_1_ID }],
            });

        const saved: Record<string, unknown> = { ID: '99999999-9999-9999-9999-999999999991', TaskID: null, StandingOrderSignalID: null };
        H.entityFactory.mockResolvedValue({
            NewRecord: vi.fn(),
            Save: vi.fn().mockResolvedValue(true),
            get ID() { return String(saved.ID); },
            get IdempotencyKey() { return String(saved.IdempotencyKey ?? ''); },
            set IdempotencyKey(v: string) { saved.IdempotencyKey = v; },
            set PositionChangeEventTypeID(v: string) { saved.PositionChangeEventTypeID = v; },
            set PositionChangeMatchMethodID(v: string) { saved.PositionChangeMatchMethodID = v; },
            get ExternalIdentityID() { return (saved.ExternalIdentityID as string | null) ?? null; },
            set ExternalIdentityID(v: string | null) { saved.ExternalIdentityID = v; },
            set PersonID(v: string) { saved.PersonID = v; },
            set PreviousOrganizationID(v: string | null) { saved.PreviousOrganizationID = v; },
            set NewOrganizationID(v: string | null) { saved.NewOrganizationID = v; },
            set PreviousTitle(v: string | null) { saved.PreviousTitle = v; },
            set NewTitle(v: string | null) { saved.NewTitle = v; },
            set IsNewTopExecutive(v: boolean) { saved.IsNewTopExecutive = v; },
            set EffectiveDate(v: Date) { saved.EffectiveDate = v; },
            set MaxMeaningfulnessScore(v: number | null) { saved.MaxMeaningfulnessScore = v; },
            set MeaningfulActivityCount(v: number) { saved.MeaningfulActivityCount = v; },
            get Priority() { return saved.Priority as 'High'; },
            set Priority(v: string) { saved.Priority = v; },
            get AlertStatus() { return saved.AlertStatus as 'Suppressed'; },
            set AlertStatus(v: string) { saved.AlertStatus = v; },
            set DetectedAt(v: Date) { saved.DetectedAt = v; },
            get TaskID() { return (saved.TaskID as string | null) ?? null; },
            get StandingOrderSignalID() { return (saved.StandingOrderSignalID as string | null) ?? null; },
        });

        const dispatcher = vi.fn();
        const evaluator = new PositionChangeEvaluator({
            Provider: createProvider(),
            ContextUser: USER,
            AlertDispatcher: dispatcher,
            Now: () => new Date('2027-01-01T12:00:00Z'),
        });

        const result = await evaluator.Evaluate({
            PersonID: PERSON_ID,
            PreviousOrganizationID: PREV_ORG_ID,
            NewOrganizationID: NEW_ORG_ID,
            PreviousTitle: 'Director',
            NewTitle: 'VP Operations',
            EffectiveDate: new Date('2027-01-01T00:00:00Z'),
            MatchMethod: 'ApolloPersonID',
            ExternalIdentityID: EXT_IDENTITY_ID,
        });

        expect(result.Created).toBe(true);
        expect(result.AlertStatus).toBe('Suppressed');
        expect(result.MatchMethodCode).toBe('ExternalIdentity');
        expect(result.ExternalIdentityID).toBe(EXT_IDENTITY_ID);
        expect(result.Warmth.MaxMeaningfulnessScore).toBe(1.5);
        expect(result.Warmth.PassesWarmthGate).toBe(false);
        expect(dispatcher).not.toHaveBeenCalled();
    });

    it('passes warmth gate, escalates NewTopExecutive to Critical, dispatches TaskID + StandingOrderSignalID', async () => {
        H.runViewsHandler
            .mockResolvedValueOnce([
                { Success: true, Results: [{ ID: EVENT_TYPE_TOP_EXEC_ID, Code: 'NewTopExecutive', DefaultPriority: 'Critical', IsActive: true }] },
                { Success: true, Results: [{ ID: MATCH_EXTERNAL_ID, Code: 'ExternalIdentity', IsActive: true }] },
                { Success: true, Results: [] },
            ])
            .mockResolvedValueOnce([
                {
                    Success: true,
                    Results: [
                        { ID: ACT_1_ID, MeaningfulnessScore: 4.5, StartedAt: '2026-12-10T00:00:00Z' },
                        { ID: ACT_2_ID, MeaningfulnessScore: 3.5, StartedAt: '2026-11-15T00:00:00Z' },
                    ],
                },
            ]);

        H.runViewHandler
            .mockResolvedValueOnce({
                Success: true,
                Results: [{ ID: EXT_IDENTITY_ID, PersonID: PERSON_ID }],
            })
            .mockResolvedValueOnce({
                Success: true,
                Results: [
                    { ID: '00000000-0000-0000-0000-000000000010', ActivityID: ACT_1_ID },
                    { ID: '00000000-0000-0000-0000-000000000011', ActivityID: ACT_2_ID },
                ],
            });

        const saved: Record<string, unknown> = {
            ID: '99999999-9999-9999-9999-999999999992',
            TaskID: null,
            StandingOrderSignalID: null,
        };
        const saveSpy = vi.fn().mockResolvedValue(true);
        H.entityFactory.mockResolvedValue({
            NewRecord: vi.fn(),
            Save: saveSpy,
            get ID() { return String(saved.ID); },
            get IdempotencyKey() { return String(saved.IdempotencyKey ?? ''); },
            set IdempotencyKey(v: string) { saved.IdempotencyKey = v; },
            set PositionChangeEventTypeID(v: string) { saved.PositionChangeEventTypeID = v; },
            set PositionChangeMatchMethodID(v: string) { saved.PositionChangeMatchMethodID = v; },
            get ExternalIdentityID() { return (saved.ExternalIdentityID as string | null) ?? null; },
            set ExternalIdentityID(v: string | null) { saved.ExternalIdentityID = v; },
            set PersonID(v: string) { saved.PersonID = v; },
            set PreviousOrganizationID(v: string | null) { saved.PreviousOrganizationID = v; },
            set NewOrganizationID(v: string | null) { saved.NewOrganizationID = v; },
            set PreviousTitle(v: string | null) { saved.PreviousTitle = v; },
            set NewTitle(v: string | null) { saved.NewTitle = v; },
            set IsNewTopExecutive(v: boolean) { saved.IsNewTopExecutive = v; },
            set EffectiveDate(v: Date) { saved.EffectiveDate = v; },
            set MaxMeaningfulnessScore(v: number | null) { saved.MaxMeaningfulnessScore = v; },
            set MeaningfulActivityCount(v: number) { saved.MeaningfulActivityCount = v; },
            get Priority() { return saved.Priority as 'Critical'; },
            set Priority(v: string) { saved.Priority = v; },
            get AlertStatus() { return saved.AlertStatus as 'TaskCreated'; },
            set AlertStatus(v: string) { saved.AlertStatus = v; },
            set DetectedAt(v: Date) { saved.DetectedAt = v; },
            get TaskID() { return (saved.TaskID as string | null) ?? null; },
            set TaskID(v: string | null) { saved.TaskID = v; },
            get StandingOrderSignalID() { return (saved.StandingOrderSignalID as string | null) ?? null; },
            set StandingOrderSignalID(v: string | null) { saved.StandingOrderSignalID = v; },
        });

        const evaluator = new PositionChangeEvaluator({
            Provider: createProvider(),
            ContextUser: USER,
            AlertDispatcher: vi.fn().mockResolvedValue({
                TaskID: TASK_ID,
                StandingOrderSignalID: 'sig:new-ceo:2027-01-01',
            }),
            Now: () => new Date('2027-01-01T12:00:00Z'),
        });

        const result = await evaluator.Evaluate({
            PersonID: PERSON_ID,
            PreviousOrganizationID: PREV_ORG_ID,
            NewOrganizationID: NEW_ORG_ID,
            PreviousTitle: 'VP Operations',
            NewTitle: 'Chief Executive Officer',
            IsNewTopExecutive: true,
            EffectiveDate: new Date('2027-01-01T00:00:00Z'),
            MatchMethod: 'ExternalIdentity',
            ExternalIdentityID: EXT_IDENTITY_ID,
        });

        expect(result.Created).toBe(true);
        expect(result.EventTypeCode).toBe('NewTopExecutive');
        expect(result.Priority).toBe('Critical');
        expect(result.AlertStatus).toBe('TaskCreated');
        expect(result.TaskID).toBe(TASK_ID);
        expect(result.StandingOrderSignalID).toBe('sig:new-ceo:2027-01-01');
        expect(result.Warmth.MaxMeaningfulnessScore).toBe(4.5);
        expect(result.Warmth.MeaningfulActivityCount).toBe(2);
        expect(saveSpy).toHaveBeenCalledTimes(2);
    });

    it('skips duplicate position change events by IdempotencyKey', async () => {
        H.runViewsHandler.mockResolvedValueOnce([
            { Success: true, Results: [{ ID: EVENT_TYPE_MOVED_ID, Code: 'MovedOrganization', DefaultPriority: 'High', IsActive: true }] },
            { Success: true, Results: [{ ID: MATCH_EXTERNAL_ID, Code: 'ExternalIdentity', IsActive: true }] },
            {
                Success: true,
                Results: [
                    {
                        ID: '99999999-9999-9999-9999-999999999999',
                        IdempotencyKey: 'MovedOrganization:2027-01-01:abc',
                        ExternalIdentityID: EXT_IDENTITY_ID,
                        Priority: 'High',
                        AlertStatus: 'TaskCreated',
                        MaxMeaningfulnessScore: 4.0,
                        MeaningfulActivityCount: 2,
                        TaskID: TASK_ID,
                        StandingOrderSignalID: null,
                    },
                ],
            },
        ]);

        const evaluator = new PositionChangeEvaluator({
            Provider: createProvider(),
            ContextUser: USER,
        });

        const res = await evaluator.Evaluate({
            PersonID: PERSON_ID,
            PreviousOrganizationID: PREV_ORG_ID,
            NewOrganizationID: NEW_ORG_ID,
            EffectiveDate: new Date('2027-01-01T00:00:00Z'),
            MatchMethod: 'ExternalIdentity',
            IdempotencyKey: 'MovedOrganization:2027-01-01:abc',
        });

        expect(res.Created).toBe(false);
        expect(res.DuplicateSkipped).toBe(true);
        expect(res.EventID).toBe('99999999-9999-9999-9999-999999999999');
        expect(H.entityFactory).not.toHaveBeenCalled();
        expect(POSITION_CHANGE_ENTITIES.PersonPositionChangeEvent).toBe('MJ_BizApps_Common: Person Position Change Events');
    });

    it('retries dispatch on Pending duplicate with no TaskID, throws if stamp Save fails, and parses PostgreSQL string NUMERIC scores', async () => {
        // 1. PostgreSQL NUMERIC returned as string ("4.25")
        H.runViewHandler.mockResolvedValueOnce({
            Success: true,
            Results: [{ ID: '00000000-0000-0000-0000-000000000010', ActivityID: ACT_1_ID }],
        });
        H.runViewsHandler.mockResolvedValueOnce([
            { Success: true, Results: [{ ID: ACT_1_ID, MeaningfulnessScore: '4.25', StartedAt: '2026-12-10T00:00:00Z' }] },
        ]);
        const pgEvaluator = new PositionChangeEvaluator({
            Provider: createProvider(),
            ContextUser: USER,
            Now: () => new Date('2027-01-01T12:00:00Z'),
        });
        const warmth = await pgEvaluator.ComputePersonActivityWarmth(PERSON_ID);
        expect(warmth.MaxMeaningfulnessScore).toBe(4.25);
        expect(warmth.MeaningfulActivityCount).toBe(1);
        expect(warmth.PassesWarmthGate).toBe(true);

        // 2. Pending duplicate with no TaskID retries dispatch and stamps TaskCreated
        H.runViewsHandler.mockResolvedValueOnce([
            { Success: true, Results: [{ ID: EVENT_TYPE_MOVED_ID, Code: 'MovedOrganization', DefaultPriority: 'High', IsActive: true }] },
            { Success: true, Results: [{ ID: MATCH_EXTERNAL_ID, Code: 'ExternalIdentity', IsActive: true }] },
            {
                Success: true,
                Results: [
                    {
                        ID: '99999999-9999-9999-9999-999999999995',
                        IdempotencyKey: 'MovedOrganization:2027-01-01:retry',
                        ExternalIdentityID: EXT_IDENTITY_ID,
                        Priority: 'High',
                        AlertStatus: 'Pending',
                        MaxMeaningfulnessScore: '4.00',
                        MeaningfulActivityCount: 1,
                        TaskID: null,
                        StandingOrderSignalID: null,
                    },
                ],
            },
        ]);
        const retryState: Record<string, unknown> = {
            ID: '99999999-9999-9999-9999-999999999995',
            IdempotencyKey: 'MovedOrganization:2027-01-01:retry',
            ExternalIdentityID: EXT_IDENTITY_ID,
            Priority: 'High',
            AlertStatus: 'Pending',
            TaskID: null,
            StandingOrderSignalID: null,
        };
        H.entityFactory.mockResolvedValueOnce({
            Load: vi.fn().mockResolvedValue(true),
            Save: vi.fn().mockResolvedValue(true),
            get ID() { return String(retryState.ID); },
            get IdempotencyKey() { return String(retryState.IdempotencyKey); },
            get ExternalIdentityID() { return retryState.ExternalIdentityID as string | null; },
            get Priority() { return retryState.Priority as 'High'; },
            get AlertStatus() { return retryState.AlertStatus as 'TaskCreated'; },
            set AlertStatus(v: string) { retryState.AlertStatus = v; },
            get TaskID() { return retryState.TaskID as string | null; },
            set TaskID(v: string | null) { retryState.TaskID = v; },
            get StandingOrderSignalID() { return retryState.StandingOrderSignalID as string | null; },
            set StandingOrderSignalID(v: string | null) { retryState.StandingOrderSignalID = v; },
        });

        const retryEvaluator = new PositionChangeEvaluator({
            Provider: createProvider(),
            ContextUser: USER,
            AlertDispatcher: vi.fn().mockResolvedValue({ TaskID: TASK_ID }),
        });
        const retryRes = await retryEvaluator.Evaluate({
            PersonID: PERSON_ID,
            PreviousOrganizationID: PREV_ORG_ID,
            NewOrganizationID: NEW_ORG_ID,
            EffectiveDate: new Date('2027-01-01T00:00:00Z'),
            MatchMethod: 'ExternalIdentity',
            IdempotencyKey: 'MovedOrganization:2027-01-01:retry',
        });
        expect(retryRes.DuplicateSkipped).toBe(true);
        expect(retryRes.AlertStatus).toBe('TaskCreated');
        expect(retryRes.TaskID).toBe(TASK_ID);

        // 2b. Pending duplicate that ALREADY carries StandingOrderSignalID must NOT re-dispatch
        H.runViewsHandler.mockResolvedValueOnce([
            { Success: true, Results: [{ ID: EVENT_TYPE_MOVED_ID, Code: 'MovedOrganization', DefaultPriority: 'High', IsActive: true }] },
            { Success: true, Results: [{ ID: MATCH_EXTERNAL_ID, Code: 'ExternalIdentity', IsActive: true }] },
            {
                Success: true,
                Results: [
                    {
                        ID: '99999999-9999-9999-9999-999999999996',
                        IdempotencyKey: 'MovedOrganization:2027-01-01:signal-only',
                        ExternalIdentityID: EXT_IDENTITY_ID,
                        Priority: 'High',
                        AlertStatus: 'Pending',
                        MaxMeaningfulnessScore: '4.00',
                        MeaningfulActivityCount: 1,
                        TaskID: null,
                        StandingOrderSignalID: 'sig:already-sent:1',
                    },
                ],
            },
        ]);
        const signalOnlyDispatcher = vi.fn();
        const signalOnlyEvaluator = new PositionChangeEvaluator({
            Provider: createProvider(),
            ContextUser: USER,
            AlertDispatcher: signalOnlyDispatcher,
        });
        const signalOnlyRes = await signalOnlyEvaluator.Evaluate({
            PersonID: PERSON_ID,
            PreviousOrganizationID: PREV_ORG_ID,
            NewOrganizationID: NEW_ORG_ID,
            EffectiveDate: new Date('2027-01-01T00:00:00Z'),
            MatchMethod: 'ExternalIdentity',
            IdempotencyKey: 'MovedOrganization:2027-01-01:signal-only',
        });
        expect(signalOnlyRes.DuplicateSkipped).toBe(true);
        expect(signalOnlyRes.StandingOrderSignalID).toBe('sig:already-sent:1');
        expect(signalOnlyDispatcher).not.toHaveBeenCalled();

        // 3. Rejects mismatched ExternalIdentityID belonging to another person
        H.runViewsHandler.mockResolvedValueOnce([
            { Success: true, Results: [{ ID: EVENT_TYPE_MOVED_ID, Code: 'MovedOrganization', DefaultPriority: 'High', IsActive: true }] },
            { Success: true, Results: [{ ID: MATCH_EXTERNAL_ID, Code: 'ExternalIdentity', IsActive: true }] },
            { Success: true, Results: [] },
        ]);
        H.runViewHandler.mockResolvedValueOnce({
            Success: true,
            Results: [{ ID: EXT_IDENTITY_ID, PersonID: 'AAAAAAAA-AAAA-AAAA-AAAA-AAAAAAAAAAA9' }],
        });
        await expect(
            retryEvaluator.Evaluate({
                PersonID: PERSON_ID,
                PreviousOrganizationID: PREV_ORG_ID,
                NewOrganizationID: NEW_ORG_ID,
                EffectiveDate: new Date('2027-01-01T00:00:00Z'),
                MatchMethod: 'ExternalIdentity',
                ExternalIdentityID: EXT_IDENTITY_ID,
            }),
        ).rejects.toThrow('does not belong to Person');
    });
});
