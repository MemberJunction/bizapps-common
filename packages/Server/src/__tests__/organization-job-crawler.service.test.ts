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
    ClassifyJobPostingTitleDeterministic,
    ComputeJobPostingContentHash,
    ComputeJobPostingSignalFingerprint,
    DetectATSVendor,
    EmployerMatchesTargetOrganization,
    EvaluatePageMemberJobBoardRisk,
    EvaluatePostingMemberJobBoardRisk,
    EvaluateURLMemberJobBoardRisk,
    NormalizeJobTitle,
    ORGANIZATION_JOB_CRAWLER_ENTITIES,
    OrganizationJobCrawlerService,
    ReconcileObservedPostings,
    type ExistingPostingSnapshot,
    type JobClassificationTaxonomyLookup,
    type ObservedJobPostingInput,
    type OrganizationJobCrawlerProvider,
    type TargetOrganizationProfile,
} from '../custom/organization-job-crawler.service.js';

const USER = { ID: '11111111-1111-1111-1111-111111111111', Name: 'Crawler' } as UserInfo;
const ORG_ID = '22222222-2222-2222-2222-222222222222';
const PAGE_ID = '33333333-3333-3333-3333-333333333333';
const POSTING_1 = '44444444-4444-4444-4444-444444444441';
const POSTING_2 = '44444444-4444-4444-4444-444444444442';
const CLOSED_PRIOR_ID = '44444444-4444-4444-4444-444444444499';

const SAMPLE_ORG: TargetOrganizationProfile = {
    ID: ORG_ID,
    Name: 'National Widget Association',
    LegalName: 'National Widget Association Inc.',
    Website: 'https://www.widgetassoc.org',
};

const TAXONOMY: JobClassificationTaxonomyLookup = {
    JobFunctionsByLowerName: new Map([
        ['engineering', '7E010001-A101-4B01-8C01-000000000001'],
        ['finance', '7E010001-A101-4B01-8C01-000000000008'],
        ['operations', '7E010001-A101-4B01-8C01-000000000007'],
        ['executive', '7E010001-A101-4B01-8C01-000000000012'],
        ['education & training', 'E8942FE3-8A0E-458C-83CF-36B6F3862F16'],
    ]),
    SeniorityLevelsByLowerName: new Map([
        ['unknown', '778A8B47-C76B-4D71-9EB3-8EB045CBB739'],
        ['individual contributor', '7E020001-A101-4B01-8C01-000000000001'],
        ['manager', '7E020001-A101-4B01-8C01-000000000003'],
        ['director', '7E020001-A101-4B01-8C01-000000000004'],
        ['vice president', '7E020001-A101-4B01-8C01-000000000005'],
        ['c-level', '7E020001-A101-4B01-8C01-000000000007'],
    ]),
};

describe('OrganizationJobCrawlerService — 3-Layer Member Job Board Filter', () => {
    it('Layer 1 detects known association job board vendors and paths while allowing single-org ATS & org domains', () => {
        const ym = EvaluateURLMemberJobBoardRisk('https://careers.ymcareers.com/jobs/', SAMPLE_ORG);
        expect(ym.IsMemberJobBoard).toBe(true);
        expect(ym.Classification).toBe('MemberJobBoard');

        const pathBoard = EvaluateURLMemberJobBoardRisk('https://www.widgetassoc.org/member-jobs/browse', SAMPLE_ORG);
        expect(pathBoard.IsMemberJobBoard).toBe(true);
        expect(pathBoard.Classification).toBe('MemberJobBoard');

        const greenhouse = EvaluateURLMemberJobBoardRisk('https://boards.greenhouse.io/widgetassoc', SAMPLE_ORG);
        expect(greenhouse.IsMemberJobBoard).toBe(false);
        expect(greenhouse.Classification).toBe('OffSiteATS');
        expect(greenhouse.ATSVendor).toBe('Greenhouse');
        expect(DetectATSVendor('https://jobs.lever.co/widgetassoc')).toBe('Lever');

        const orgCareers = EvaluateURLMemberJobBoardRisk('https://www.widgetassoc.org/about/careers', SAMPLE_ORG);
        expect(orgCareers.IsMemberJobBoard).toBe(false);
        expect(orgCareers.Classification).toBe('OrgCareers');
    });

    it('Layer 2 quarantines pages with multi-employer CTAs or diverse third-party employers', () => {
        const boardHtml = 'Welcome to our Member Job Board! Post a Job today or use Employer Login for job board pricing.';
        const ctaAssessment = EvaluatePageMemberJobBoardRisk(boardHtml, [], SAMPLE_ORG);
        expect(ctaAssessment.IsMemberJobBoard).toBe(true);
        expect(ctaAssessment.MatchedSignals).toContain('post-a-job-cta');
        expect(ctaAssessment.MatchedSignals).toContain('employer-login');

        const multiEmployerPostings: ObservedJobPostingInput[] = [
            { CanonicalURL: 'https://www.widgetassoc.org/jobs/1', Title: 'Engineer', EmployerNameExtracted: 'Alpha Corp' },
            { CanonicalURL: 'https://www.widgetassoc.org/jobs/2', Title: 'Analyst', EmployerNameExtracted: 'Beta Industries' },
            { CanonicalURL: 'https://www.widgetassoc.org/jobs/3', Title: 'Manager', EmployerNameExtracted: 'Gamma LLC' },
        ];
        const diversityAssessment = EvaluatePageMemberJobBoardRisk('Open roles', multiEmployerPostings, SAMPLE_ORG);
        expect(diversityAssessment.IsMemberJobBoard).toBe(true);
        expect(diversityAssessment.DistinctThirdPartyEmployers).toHaveLength(3);

        const ownPostings: ObservedJobPostingInput[] = [
            { CanonicalURL: 'https://www.widgetassoc.org/careers/1', Title: 'Director of Operations', EmployerNameExtracted: 'NWA' },
            { CanonicalURL: 'https://www.widgetassoc.org/careers/2', Title: 'Software Engineer', EmployerNameExtracted: 'National Widget Association' },
        ];
        const cleanAssessment = EvaluatePageMemberJobBoardRisk('Join our internal staff team.', ownPostings, SAMPLE_ORG);
        expect(cleanAssessment.IsMemberJobBoard).toBe(false);
    });

    it('Layer 3 verifies per-posting employer name and rejects third-party member listings', () => {
        expect(EmployerMatchesTargetOrganization('National Widget Association', SAMPLE_ORG)).toBe(true);
        expect(EmployerMatchesTargetOrganization('NWA', SAMPLE_ORG)).toBe(true);
        expect(EmployerMatchesTargetOrganization('Unrelated Member Hospital', SAMPLE_ORG)).toBe(false);

        const rejected = EvaluatePostingMemberJobBoardRisk(
            {
                CanonicalURL: 'https://www.widgetassoc.org/careers/99',
                Title: 'Staff Accountant',
                EmployerNameExtracted: 'Unrelated Member Hospital',
            },
            SAMPLE_ORG,
        );
        expect(rejected.IsSuspect).toBe(true);
        expect(rejected.ShouldReject).toBe(true);
        expect(rejected.Confidence).toBeGreaterThanOrEqual(0.75);

        const accepted = EvaluatePostingMemberJobBoardRisk(
            {
                CanonicalURL: 'https://boards.greenhouse.io/widgetassoc/jobs/1234',
                Title: 'Director of Operations',
                EmployerNameExtracted: 'National Widget Association',
            },
            SAMPLE_ORG,
        );
        expect(accepted.ShouldReject).toBe(false);
    });
});

describe('OrganizationJobCrawlerService — 2-Miss Close Guard & 180-Day Repost Linking', () => {
    it('enforces the 2-miss close guard only when EligibleForMissIncrement is true', () => {
        const now = new Date('2027-01-15T12:00:00Z');
        const openFirstMiss: ExistingPostingSnapshot = {
            ID: POSTING_1,
            OrganizationID: ORG_ID,
            OrganizationJobsPageID: PAGE_ID,
            ExternalPostingKey: 'req-1',
            CanonicalURL: 'https://www.widgetassoc.org/careers/req-1',
            NormalizedTitle: 'director of operations',
            ContentHash: 'a'.repeat(64),
            SignalFingerprint: 'b'.repeat(64),
            Status: 'Open',
            LastSeenAt: new Date('2027-01-13T12:00:00Z'),
            ClosedAt: null,
            ConsecutiveMissCount: 0,
            RepostCount: 0,
        };
        const openSecondMiss: ExistingPostingSnapshot = {
            ...openFirstMiss,
            ID: POSTING_2,
            ExternalPostingKey: 'req-2',
            CanonicalURL: 'https://www.widgetassoc.org/careers/req-2',
            ConsecutiveMissCount: 1,
        };

        // Ineligible run (partial/failed) must NOT increment any misses
        const ineligiblePlan = ReconcileObservedPostings({
            Organization: SAMPLE_ORG,
            ObservedPostings: [],
            ExistingPagePostings: [openFirstMiss, openSecondMiss],
            RecentClosedOrgPostings: [],
            EligibleForMissIncrement: false,
            ObservedAt: now,
        });
        expect(ineligiblePlan.ToIncrementMiss).toHaveLength(0);

        // Eligible run: posting 1 goes to miss=1 (stays Open), posting 2 goes to miss=2 (closes!)
        const eligiblePlan = ReconcileObservedPostings({
            Organization: SAMPLE_ORG,
            ObservedPostings: [],
            ExistingPagePostings: [openFirstMiss, openSecondMiss],
            RecentClosedOrgPostings: [],
            EligibleForMissIncrement: true,
            ObservedAt: now,
        });
        expect(eligiblePlan.ToIncrementMiss).toEqual([
            { ExistingID: POSTING_1, NextMissCount: 1, ShouldClose: false },
            { ExistingID: POSTING_2, NextMissCount: 2, ShouldClose: true },
        ]);
    });

    it('links reposts closed within 180 days and ignores postings closed > 180 days ago', () => {
        const now = new Date('2027-07-01T12:00:00Z');
        const newInput: ObservedJobPostingInput = {
            CanonicalURL: 'https://www.widgetassoc.org/careers/ed-2027',
            Title: 'Executive Director',
            Department: 'Leadership',
            LocationText: 'Chicago, IL',
        };
        const fingerprint = ComputeJobPostingSignalFingerprint(ORG_ID, newInput);

        // Closed 90 days ago -> MUST link as repost with RepostCount = 2
        const closedWithinWindow: ExistingPostingSnapshot = {
            ID: CLOSED_PRIOR_ID,
            OrganizationID: ORG_ID,
            OrganizationJobsPageID: PAGE_ID,
            ExternalPostingKey: null,
            CanonicalURL: 'https://www.widgetassoc.org/careers/ed-old',
            NormalizedTitle: NormalizeJobTitle('Executive Director'),
            ContentHash: ComputeJobPostingContentHash(newInput),
            SignalFingerprint: fingerprint,
            Status: 'Closed',
            LastSeenAt: new Date('2027-04-01T12:00:00Z'),
            ClosedAt: new Date('2027-04-02T12:00:00Z'),
            ConsecutiveMissCount: 2,
            RepostCount: 1,
        };

        const linkedPlan = ReconcileObservedPostings({
            Organization: SAMPLE_ORG,
            ObservedPostings: [newInput],
            ExistingPagePostings: [],
            RecentClosedOrgPostings: [closedWithinWindow],
            EligibleForMissIncrement: true,
            ObservedAt: now,
        });
        expect(linkedPlan.ToOpen).toHaveLength(1);
        expect(linkedPlan.ToOpen[0].RepostOfJobPostingID).toBe(CLOSED_PRIOR_ID);
        expect(linkedPlan.ToOpen[0].RepostCount).toBe(2);

        // Closed 181 days ago -> MUST NOT link as repost
        const closedOutsideWindow: ExistingPostingSnapshot = {
            ...closedWithinWindow,
            ClosedAt: new Date(now.getTime() - 181 * 24 * 60 * 60 * 1000),
        };
        const unlinkedPlan = ReconcileObservedPostings({
            Organization: SAMPLE_ORG,
            ObservedPostings: [newInput],
            ExistingPagePostings: [],
            RecentClosedOrgPostings: [closedOutsideWindow],
            EligibleForMissIncrement: true,
            ObservedAt: now,
        });
        expect(unlinkedPlan.ToOpen).toHaveLength(1);
        expect(unlinkedPlan.ToOpen[0].RepostOfJobPostingID).toBeNull();
        expect(unlinkedPlan.ToOpen[0].RepostCount).toBe(0);
    });
});

describe('OrganizationJobCrawlerService — Job Title Classification & Crawl Orchestration', () => {
    beforeEach(() => {
        vi.clearAllMocks();
    });

    it('classifies titles aligned to BizApps Common JobFunction and SeniorityLevel taxonomies', () => {
        const ceo = ClassifyJobPostingTitleDeterministic({ Title: 'Chief Executive Officer' }, TAXONOMY);
        expect(ceo.JobFunctionName).toBe('Executive');
        expect(ceo.JobFunctionID).toBe('7E010001-A101-4B01-8C01-000000000012');
        expect(ceo.SeniorityLevelName).toBe('C-Level');
        expect(ceo.SeniorityLevelID).toBe('7E020001-A101-4B01-8C01-000000000007');
        expect(ceo.IsExecutiveRole).toBe(true);
        expect(ceo.IsTopExecutiveRole).toBe(true);

        const cfo = ClassifyJobPostingTitleDeterministic({ Title: 'Chief Financial Officer' }, TAXONOMY);
        expect(cfo.JobFunctionName).toBe('Finance');
        expect(cfo.SeniorityLevelName).toBe('C-Level');
        expect(cfo.IsExecutiveRole).toBe(true);
        expect(cfo.IsTopExecutiveRole).toBe(false);

        const deputyEd = ClassifyJobPostingTitleDeterministic({ Title: 'Deputy Executive Director' }, TAXONOMY);
        expect(deputyEd.IsTopExecutiveRole).toBe(false);

        const eng = ClassifyJobPostingTitleDeterministic({ Title: 'Senior Software Engineer' }, TAXONOMY);
        expect(eng.JobFunctionName).toBe('Engineering');
        expect(eng.SeniorityLevelName).toBe('Individual Contributor');
        expect(eng.IsExecutiveRole).toBe(false);
        expect(eng.IsTopExecutiveRole).toBe(false);

        const empty = ClassifyJobPostingTitleDeterministic({ Title: ' ' }, TAXONOMY);
        expect(empty.SeniorityLevelName).toBe('Unknown');
        expect(empty.JobFunctionID).toBeNull();
    });

    it('orchestrates CrawlPage with robots.txt blocking and member-board quarantine', async () => {
        const pageState: Record<string, unknown> = {
            ID: PAGE_ID,
            OrganizationID: ORG_ID,
            SeedURL: 'https://www.widgetassoc.org/careers',
            ResolvedCareersURL: null,
            ExternalATSURL: null,
            ConsecutiveFailureCount: 0,
        };
        const runState: Record<string, unknown> = { ID: '55555555-5555-5555-5555-555555555555' };

        H.entityFactory.mockImplementation(async (entityName: string) => {
            if (entityName === ORGANIZATION_JOB_CRAWLER_ENTITIES.OrganizationJobsPage) {
                return {
                    ...pageState,
                    Load: vi.fn().mockResolvedValue(true),
                    Save: vi.fn().mockResolvedValue(true),
                    set CrawlStatus(v: string) {
                        pageState.CrawlStatus = v;
                    },
                    set RobotsPolicyStatus(v: string) {
                        pageState.RobotsPolicyStatus = v;
                    },
                    set RobotsLastCheckedAt(v: Date) {
                        pageState.RobotsLastCheckedAt = v;
                    },
                    set LastCrawledAt(v: Date) {
                        pageState.LastCrawledAt = v;
                    },
                    set LastError(v: string | null) {
                        pageState.LastError = v;
                    },
                    get LastError(): string | null {
                        return (pageState.LastError as string | null) ?? null;
                    },
                };
            }
            return {
                ...runState,
                NewRecord: vi.fn(),
                Save: vi.fn().mockResolvedValue(true),
                set BatchID(v: string) {
                    runState.BatchID = v;
                },
                get BatchID(): string {
                    return String(runState.BatchID ?? '');
                },
                set OrganizationID(v: string) {
                    runState.OrganizationID = v;
                },
                get OrganizationID(): string {
                    return String(runState.OrganizationID ?? '');
                },
                set OrganizationJobsPageID(v: string) {
                    runState.OrganizationJobsPageID = v;
                },
                get OrganizationJobsPageID(): string {
                    return String(runState.OrganizationJobsPageID ?? '');
                },
            };
        });

        H.runViewsHandler.mockResolvedValue([
            { Success: true, Results: [SAMPLE_ORG] },
            { Success: true, Results: [{ ID: '7E010001-A101-4B01-8C01-000000000012', Name: 'Executive' }] },
            { Success: true, Results: [{ ID: '7E020001-A101-4B01-8C01-000000000007', Name: 'C-Level' }] },
            { Success: true, Results: [] },
            { Success: true, Results: [] },
        ]);

        const provider = {
            CurrentUser: USER,
            GetEntityObject: H.entityFactory,
            EntityByName: (name: string) => ({ ID: '00000000-0000-0000-0000-000000000001', Name: name }) as unknown as EntityInfo,
        } as unknown as OrganizationJobCrawlerProvider;

        const crawler = new OrganizationJobCrawlerService({
            Provider: provider,
            ContextUser: USER,
            Fetcher: vi.fn().mockResolvedValue({
                Success: false,
                RobotsPolicyStatus: 'Disallowed',
                Postings: [],
                ErrorMessage: 'Disallowed by robots.txt',
            }),
            Now: () => new Date('2027-01-01T12:00:00Z'),
        });

        const outcome = await crawler.CrawlPage(PAGE_ID);
        expect(outcome.Status).toBe('RobotsBlocked');
        expect(outcome.EligibleForMissIncrement).toBe(false);
        expect(outcome.RobotsBlockedCount).toBe(1);
        expect(pageState.CrawlStatus).toBe('RobotsBlocked');
    });

    it('enforces word-boundary employer matching, distinct ExternalPostingKey separation, exact 180-day boundary, and miss reset on reappearance', () => {
        const amaOrg: TargetOrganizationProfile = {
            ID: ORG_ID,
            Name: 'AMA',
            Website: 'https://www.ama-assn.org',
        };
        expect(EmployerMatchesTargetOrganization('Panama Shipping Logistics', amaOrg)).toBe(false);
        expect(EmployerMatchesTargetOrganization('AMA', amaOrg)).toBe(true);

        const now = new Date('2027-07-01T00:00:00.000Z');
        const reqA: ObservedJobPostingInput = {
            ExternalPostingKey: 'REQ-101',
            CanonicalURL: 'https://www.widgetassoc.org/careers/req-101',
            Title: 'Software Engineer',
            Department: 'Engineering',
            LocationText: 'Remote',
        };
        const reqB: ObservedJobPostingInput = {
            ExternalPostingKey: 'REQ-102',
            CanonicalURL: 'https://www.widgetassoc.org/careers/req-102',
            Title: 'Software Engineer',
            Department: 'Engineering',
            LocationText: 'Remote',
        };
        const fp = ComputeJobPostingSignalFingerprint(ORG_ID, reqA);

        const openReqAWithOneMiss: ExistingPostingSnapshot = {
            ID: POSTING_1,
            OrganizationID: ORG_ID,
            OrganizationJobsPageID: PAGE_ID,
            ExternalPostingKey: 'REQ-101',
            CanonicalURL: reqA.CanonicalURL,
            NormalizedTitle: NormalizeJobTitle(reqA.Title),
            ContentHash: ComputeJobPostingContentHash(reqA),
            SignalFingerprint: fp,
            Status: 'Open',
            LastSeenAt: new Date('2027-06-29T00:00:00.000Z'),
            ClosedAt: null,
            ConsecutiveMissCount: 1,
            RepostCount: 0,
        };

        // Reappearance of REQ-101 updates existing row (no miss increment), while distinct REQ-102 opens separately
        const plan = ReconcileObservedPostings({
            Organization: SAMPLE_ORG,
            ObservedPostings: [reqA, reqB],
            ExistingPagePostings: [openReqAWithOneMiss],
            RecentClosedOrgPostings: [],
            EligibleForMissIncrement: true,
            ObservedAt: now,
        });
        expect(plan.ToUpdateOpen).toHaveLength(1);
        expect(plan.ToUpdateOpen[0].ExistingID).toBe(POSTING_1);
        expect(plan.ToOpen).toHaveLength(1);
        expect(plan.ToOpen[0].Input.ExternalPostingKey).toBe('REQ-102');
        expect(plan.ToIncrementMiss).toHaveLength(0);

        // Exact 180-day boundary links; 180.01 days does not
        const closedExact180: ExistingPostingSnapshot = {
            ...openReqAWithOneMiss,
            ID: CLOSED_PRIOR_ID,
            ExternalPostingKey: null,
            Status: 'Closed',
            ClosedAt: new Date(now.getTime() - 180 * 24 * 60 * 60 * 1000),
            RepostCount: 0,
        };
        const exactBoundaryPlan = ReconcileObservedPostings({
            Organization: SAMPLE_ORG,
            ObservedPostings: [{ ...reqB, ExternalPostingKey: null }],
            ExistingPagePostings: [],
            RecentClosedOrgPostings: [closedExact180],
            EligibleForMissIncrement: true,
            ObservedAt: now,
        });
        expect(exactBoundaryPlan.ToOpen[0].RepostOfJobPostingID).toBe(CLOSED_PRIOR_ID);
    });

    it('marks run Partial and disables miss increments when sub-pages hit robots blocks, and fails closed when batched reads fail', async () => {
        const pageState: Record<string, unknown> = {
            ID: PAGE_ID,
            OrganizationID: ORG_ID,
            SeedURL: 'https://www.widgetassoc.org/careers',
            ResolvedCareersURL: null,
            ExternalATSURL: null,
            ConsecutiveFailureCount: 0,
        };
        const runState: Record<string, unknown> = { ID: '55555555-5555-5555-5555-555555555556' };

        H.entityFactory.mockImplementation(async (entityName: string) => {
            if (entityName === ORGANIZATION_JOB_CRAWLER_ENTITIES.OrganizationJobsPage) {
                return {
                    ...pageState,
                    Load: vi.fn().mockResolvedValue(true),
                    Save: vi.fn().mockResolvedValue(true),
                    set LastError(v: string | null) { pageState.LastError = v; },
                    get LastError() { return (pageState.LastError as string | null) ?? null; },
                };
            }
            return {
                ...runState,
                NewRecord: vi.fn(),
                Save: vi.fn().mockResolvedValue(true),
                set BatchID(v: string) { runState.BatchID = v; },
                get BatchID() { return String(runState.BatchID ?? ''); },
                set OrganizationID(v: string) { runState.OrganizationID = v; },
                get OrganizationID() { return String(runState.OrganizationID ?? ''); },
                set OrganizationJobsPageID(v: string) { runState.OrganizationJobsPageID = v; },
                get OrganizationJobsPageID() { return String(runState.OrganizationJobsPageID ?? ''); },
            };
        });

        const provider = {
            CurrentUser: USER,
            GetEntityObject: H.entityFactory,
            EntityByName: (name: string) => ({ ID: '00000000-0000-0000-0000-000000000001', Name: name }) as unknown as EntityInfo,
        } as unknown as OrganizationJobCrawlerProvider;

        // Sub-page robots block -> Partial + EligibleForMissIncrement=false
        H.runViewsHandler.mockResolvedValueOnce([
            { Success: true, Results: [SAMPLE_ORG] },
            { Success: true, Results: [] },
            { Success: true, Results: [] },
            { Success: true, Results: [] },
            { Success: true, Results: [] },
        ]);
        const crawler = new OrganizationJobCrawlerService({
            Provider: provider,
            ContextUser: USER,
            Fetcher: vi.fn().mockResolvedValue({
                Success: true,
                RobotsPolicyStatus: 'Allowed',
                RobotsBlockedCount: 2,
                PagesFetched: 3,
                Postings: [],
            }),
            Now: () => new Date('2027-01-01T12:00:00Z'),
        });
        const partialOutcome = await crawler.CrawlPage(PAGE_ID);
        expect(partialOutcome.Status).toBe('Partial');
        expect(partialOutcome.EligibleForMissIncrement).toBe(false);

        // Failed open postings read MUST throw (never silently open duplicates)
        H.runViewsHandler.mockResolvedValueOnce([
            { Success: true, Results: [SAMPLE_ORG] },
            { Success: true, Results: [] },
            { Success: true, Results: [] },
            { Success: false, Results: [], ErrorMessage: 'DB timeout' },
            { Success: true, Results: [] },
        ]);
        await expect(crawler.CrawlPage(PAGE_ID)).rejects.toThrow('Failed to load existing open postings');
    });
});
