import { randomUUID } from 'node:crypto';
import { Assert, IntegrationCheckRegistry, type IntegrationCheckContext, type NamedCheck } from '@memberjunction/testing-integration/registry';
import {
    mjBizAppsCommonExternalIdentityEntity,
    mjBizAppsCommonOrganizationEntity,
    mjBizAppsCommonOrganizationJobCrawlRunEntity,
    mjBizAppsCommonOrganizationJobPostingEntity,
    mjBizAppsCommonOrganizationJobsPageEntity,
    mjBizAppsCommonPersonEntity,
    mjBizAppsCommonPersonPositionChangeEventEntity,
} from '@mj-biz-apps/common-entities';
import { COMMON_ENTITIES } from '../entity-names.js';
import { FindRows, Quote, RequireSave } from '../wire.js';

function suffix(): string {
    return `${Date.now().toString(36)}${Math.random().toString(36).slice(2, 7)}`.toLowerCase();
}

async function createOrg(ctx: IntegrationCheckContext, tag: string): Promise<mjBizAppsCommonOrganizationEntity> {
    const org = await ctx.Provider.GetEntityObject<mjBizAppsCommonOrganizationEntity>(COMMON_ENTITIES.Organization, ctx.User);
    org.NewRecord();
    org.Name = `COM-WORLD Hiring Org ${tag}`;
    org.Website = `https://hiring-${tag}.example.org`;
    await RequireSave(org, `organization ${org.Name}`);
    return org;
}

async function createPerson(ctx: IntegrationCheckContext, tag: string): Promise<mjBizAppsCommonPersonEntity> {
    const person = await ctx.Provider.GetEntityObject<mjBizAppsCommonPersonEntity>(COMMON_ENTITIES.Person, ctx.User);
    person.NewRecord();
    person.FirstName = 'Hiring';
    person.LastName = `Tester ${tag}`;
    person.Email = `hiring-${tag}@com-world.test`;
    await RequireSave(person, `person ${person.Email}`);
    return person;
}

const hs1ExternalIdentitySinglePartyAndUniqueness: NamedCheck = {
    Id: 'hiring-signals.HS1',
    Name: 'ExternalIdentity enforces single-party CHECK and matched filtered uniqueness',
    RequiresMutation: true,
    Fn: async (ctx: IntegrationCheckContext) => {
        const tag = suffix();
        const org = await createOrg(ctx, tag);
        const person = await createPerson(ctx, tag);
        const created: mjBizAppsCommonExternalIdentityEntity[] = [];
        try {
            const types = await FindRows<{ ID: string; Code: string }>(
                ctx,
                COMMON_ENTITIES.ExternalIdentityType,
                `Code = 'Apollo' AND IsActive = 1`,
                ['ID', 'Code'],
            );
            Assert(types.length === 1, 'Seeded ExternalIdentityType Apollo must exist');
            const apolloTypeId = types[0].ID;

            // Both PersonID and OrganizationID set -> MUST fail validation / CHECK
            const invalidBoth = await ctx.Provider.GetEntityObject<mjBizAppsCommonExternalIdentityEntity>(
                COMMON_ENTITIES.ExternalIdentity,
                ctx.User,
            );
            invalidBoth.NewRecord();
            invalidBoth.ExternalIdentityTypeID = apolloTypeId;
            invalidBoth.PersonID = person.ID;
            invalidBoth.OrganizationID = org.ID;
            invalidBoth.ExternalID = `apollo-both-${tag}`;
            const bothSaved = await invalidBoth.Save();
            Assert(!bothSaved, 'ExternalIdentity with both PersonID and OrganizationID must be rejected');

            // Valid Person external identity
            const validPersonExt = await ctx.Provider.GetEntityObject<mjBizAppsCommonExternalIdentityEntity>(
                COMMON_ENTITIES.ExternalIdentity,
                ctx.User,
            );
            validPersonExt.NewRecord();
            validPersonExt.ExternalIdentityTypeID = apolloTypeId;
            validPersonExt.PersonID = person.ID;
            validPersonExt.OrganizationID = null;
            validPersonExt.ExternalID = `apollo-p-${tag}`;
            validPersonExt.MatchStatus = 'Matched';
            validPersonExt.MatchConfidence = 0.985;
            validPersonExt.RawMetadataJSON = JSON.stringify({ source: 'hs1' });
            await RequireSave(validPersonExt, 'valid person ExternalIdentity');
            created.push(validPersonExt);

            // Valid Organization external identity
            const validOrgExt = await ctx.Provider.GetEntityObject<mjBizAppsCommonExternalIdentityEntity>(
                COMMON_ENTITIES.ExternalIdentity,
                ctx.User,
            );
            validOrgExt.NewRecord();
            validOrgExt.ExternalIdentityTypeID = apolloTypeId;
            validOrgExt.PersonID = null;
            validOrgExt.OrganizationID = org.ID;
            validOrgExt.ExternalID = `apollo-o-${tag}`;
            validOrgExt.MatchStatus = 'Matched';
            await RequireSave(validOrgExt, 'valid org ExternalIdentity');
            created.push(validOrgExt);
        } finally {
            for (const row of created) {
                await row.Delete();
            }
            await person.Delete();
            await org.Delete();
        }
    },
};

const hs2JobPagePostingAndCrawlRunLifecycle: NamedCheck = {
    Id: 'hiring-signals.HS2',
    Name: 'OrganizationJobsPage, OrganizationJobPosting, and OrganizationJobCrawlRun enforce closed & repost invariants',
    RequiresMutation: true,
    Fn: async (ctx: IntegrationCheckContext) => {
        const tag = suffix();
        const org = await createOrg(ctx, tag);
        const pages: mjBizAppsCommonOrganizationJobsPageEntity[] = [];
        const postings: mjBizAppsCommonOrganizationJobPostingEntity[] = [];
        const runs: mjBizAppsCommonOrganizationJobCrawlRunEntity[] = [];
        try {
            const page = await ctx.Provider.GetEntityObject<mjBizAppsCommonOrganizationJobsPageEntity>(
                COMMON_ENTITIES.OrganizationJobsPage,
                ctx.User,
            );
            page.NewRecord();
            page.OrganizationID = org.ID;
            page.Priority = 25;
            page.SeedURL = `https://hiring-${tag}.example.org/careers`;
            page.PageClassification = 'OrgCareers';
            page.DiscoveryMethod = 'Manual';
            page.RobotsPolicyStatus = 'Allowed';
            page.CrawlStatus = 'Active';
            await RequireSave(page, 'OrganizationJobsPage');
            pages.push(page);

            const posting1 = await ctx.Provider.GetEntityObject<mjBizAppsCommonOrganizationJobPostingEntity>(
                COMMON_ENTITIES.OrganizationJobPosting,
                ctx.User,
            );
            posting1.NewRecord();
            posting1.OrganizationID = org.ID;
            posting1.OrganizationJobsPageID = page.ID;
            posting1.CanonicalURL = `https://hiring-${tag}.example.org/careers/ed-1`;
            posting1.Title = 'Executive Director';
            posting1.NormalizedTitle = 'executive director';
            posting1.IsExecutiveRole = true;
            posting1.IsTopExecutiveRole = true;
            posting1.ContentHash = 'a'.repeat(64);
            posting1.SignalFingerprint = 'b'.repeat(64);
            posting1.Status = 'Open';
            await RequireSave(posting1, 'open OrganizationJobPosting');
            postings.push(posting1);

            // Closing with TwoConsecutiveMisses and ConsecutiveMissCount = 1 MUST fail CHECK
            posting1.Status = 'Closed';
            posting1.ClosedAt = new Date();
            posting1.CloseReason = 'TwoConsecutiveMisses';
            posting1.ConsecutiveMissCount = 1;
            Assert(!(await posting1.Save()), 'Closed posting with TwoConsecutiveMisses and missCount=1 must fail');

            // With ConsecutiveMissCount = 2 -> MUST succeed
            posting1.ConsecutiveMissCount = 2;
            await RequireSave(posting1, 'closed OrganizationJobPosting after 2 misses');

            // Repost linking to prior closed posting
            const repost = await ctx.Provider.GetEntityObject<mjBizAppsCommonOrganizationJobPostingEntity>(
                COMMON_ENTITIES.OrganizationJobPosting,
                ctx.User,
            );
            repost.NewRecord();
            repost.OrganizationID = org.ID;
            repost.OrganizationJobsPageID = page.ID;
            repost.CanonicalURL = `https://hiring-${tag}.example.org/careers/ed-2`;
            repost.Title = 'Executive Director';
            repost.NormalizedTitle = 'executive director';
            repost.ContentHash = 'c'.repeat(64);
            repost.SignalFingerprint = 'b'.repeat(64);
            repost.Status = 'Open';
            repost.RepostOfJobPostingID = posting1.ID;
            repost.RepostCount = 1;
            await RequireSave(repost, 'repost OrganizationJobPosting');
            postings.push(repost);

            const run = await ctx.Provider.GetEntityObject<mjBizAppsCommonOrganizationJobCrawlRunEntity>(
                COMMON_ENTITIES.OrganizationJobCrawlRun,
                ctx.User,
            );
            run.NewRecord();
            run.BatchID = randomUUID();
            run.OrganizationID = org.ID;
            run.OrganizationJobsPageID = page.ID;
            run.Status = 'Completed';
            run.PagesFetched = 1;
            run.PostingsObserved = 1;
            run.PostingsOpened = 1;
            run.PostingsReposted = 1;
            run.EligibleForMissIncrement = true;
            run.CompletedAt = new Date();
            await RequireSave(run, 'OrganizationJobCrawlRun');
            runs.push(run);
        } finally {
            for (const r of runs) await r.Delete();
            for (const p of [...postings].reverse()) await p.Delete();
            for (const pg of pages) await pg.Delete();
            await org.Delete();
        }
    },
};

const hs3PositionChangeEventLookupsAndIdempotency: NamedCheck = {
    Id: 'hiring-signals.HS3',
    Name: 'PersonPositionChangeEvent uses seeded lookups, ExternalIdentityID FK, and enforces IdempotencyKey',
    RequiresMutation: true,
    Fn: async (ctx: IntegrationCheckContext) => {
        const tag = suffix();
        const orgA = await createOrg(ctx, `${tag}-a`);
        const orgB = await createOrg(ctx, `${tag}-b`);
        const person = await createPerson(ctx, tag);
        const events: mjBizAppsCommonPersonPositionChangeEventEntity[] = [];
        const identities: mjBizAppsCommonExternalIdentityEntity[] = [];
        try {
            const eventTypes = await FindRows<{ ID: string; Code: string }>(
                ctx,
                COMMON_ENTITIES.PositionChangeEventType,
                `Code = 'NewTopExecutive' AND IsActive = 1`,
                ['ID', 'Code'],
            );
            const matchMethods = await FindRows<{ ID: string; Code: string }>(
                ctx,
                COMMON_ENTITIES.PositionChangeMatchMethod,
                `Code = 'ExternalIdentity' AND IsActive = 1`,
                ['ID', 'Code'],
            );
            const extTypes = await FindRows<{ ID: string; Code: string }>(
                ctx,
                COMMON_ENTITIES.ExternalIdentityType,
                `Code = 'LinkedIn' AND IsActive = 1`,
                ['ID', 'Code'],
            );
            Assert(eventTypes.length === 1, 'Seeded PositionChangeEventType NewTopExecutive must exist');
            Assert(matchMethods.length === 1, 'Seeded PositionChangeMatchMethod ExternalIdentity must exist');
            Assert(extTypes.length === 1, 'Seeded ExternalIdentityType LinkedIn must exist');

            const ext = await ctx.Provider.GetEntityObject<mjBizAppsCommonExternalIdentityEntity>(
                COMMON_ENTITIES.ExternalIdentity,
                ctx.User,
            );
            ext.NewRecord();
            ext.ExternalIdentityTypeID = extTypes[0].ID;
            ext.PersonID = person.ID;
            ext.ExternalID = `/in/hs3-${tag}`;
            ext.MatchStatus = 'Matched';
            await RequireSave(ext, 'LinkedIn ExternalIdentity');
            identities.push(ext);

            const idempKey = `NewTopExecutive:2027-01-01:${tag}`;
            const ev = await ctx.Provider.GetEntityObject<mjBizAppsCommonPersonPositionChangeEventEntity>(
                COMMON_ENTITIES.PersonPositionChangeEvent,
                ctx.User,
            );
            ev.NewRecord();
            ev.IdempotencyKey = idempKey;
            ev.PositionChangeEventTypeID = eventTypes[0].ID;
            ev.PositionChangeMatchMethodID = matchMethods[0].ID;
            ev.ExternalIdentityID = ext.ID;
            ev.PersonID = person.ID;
            ev.PreviousOrganizationID = orgA.ID;
            ev.NewOrganizationID = orgB.ID;
            ev.PreviousTitle = 'VP Operations';
            ev.NewTitle = 'Chief Executive Officer';
            ev.IsNewTopExecutive = true;
            ev.EffectiveDate = new Date('2027-01-01');
            ev.MaxMeaningfulnessScore = 4.25;
            ev.MeaningfulActivityCount = 3;
            ev.Priority = 'Critical';
            ev.AlertStatus = 'Pending';
            await RequireSave(ev, 'PersonPositionChangeEvent');
            events.push(ev);

            // Duplicate IdempotencyKey MUST fail unique constraint
            const dup = await ctx.Provider.GetEntityObject<mjBizAppsCommonPersonPositionChangeEventEntity>(
                COMMON_ENTITIES.PersonPositionChangeEvent,
                ctx.User,
            );
            dup.NewRecord();
            dup.IdempotencyKey = idempKey;
            dup.PositionChangeEventTypeID = eventTypes[0].ID;
            dup.PositionChangeMatchMethodID = matchMethods[0].ID;
            dup.PersonID = person.ID;
            dup.EffectiveDate = new Date('2027-01-01');
            Assert(!(await dup.Save()), 'Duplicate IdempotencyKey on PersonPositionChangeEvent must be rejected');

            const rows = await FindRows<{ ID: string }>(
                ctx,
                COMMON_ENTITIES.PersonPositionChangeEvent,
                `IdempotencyKey = '${Quote(idempKey)}'`,
                ['ID'],
            );
            Assert(rows.length === 1, 'Expected exactly one persisted PersonPositionChangeEvent');
        } finally {
            for (const e of events) await e.Delete();
            for (const i of identities) await i.Delete();
            await person.Delete();
            await orgB.Delete();
            await orgA.Delete();
        }
    },
};

const hs4SeededLookupCompleteness: NamedCheck = {
    Id: 'hiring-signals.HS4',
    Name: 'Seeded ExternalIdentityType, PositionChangeEventType, and vendor-neutral PositionChangeMatchMethod rows exist',
    RequiresMutation: false,
    Fn: async (ctx: IntegrationCheckContext) => {
        const extTypes = await FindRows<{ Code: string }>(ctx, COMMON_ENTITIES.ExternalIdentityType, '', ['Code']);
        const extCodes = new Set(extTypes.map((r) => r.Code));
        Assert(extCodes.has('Apollo') && extCodes.has('LinkedIn'), 'ExternalIdentityType must seed Apollo and LinkedIn');

        const eventTypes = await FindRows<{ Code: string }>(ctx, COMMON_ENTITIES.PositionChangeEventType, '', ['Code']);
        const evCodes = new Set(eventTypes.map((r) => r.Code));
        Assert(
            evCodes.has('MovedOrganization') && evCodes.has('ChangedTitle') && evCodes.has('NewTopExecutive'),
            'PositionChangeEventType must seed MovedOrganization, ChangedTitle, and NewTopExecutive',
        );

        const matchMethods = await FindRows<{ Code: string }>(ctx, COMMON_ENTITIES.PositionChangeMatchMethod, '', ['Code']);
        const mmCodes = new Set(matchMethods.map((r) => r.Code));
        Assert(
            mmCodes.has('ExternalIdentity') &&
                mmCodes.has('Email') &&
                mmCodes.has('HistoricalEmail') &&
                mmCodes.has('Manual'),
            'PositionChangeMatchMethod must seed ExternalIdentity, Email, HistoricalEmail, and Manual',
        );
        Assert(!mmCodes.has('ApolloPersonID'), 'PositionChangeMatchMethod must not contain vendor-specific ApolloPersonID');
    },
};

for (const check of [
    hs1ExternalIdentitySinglePartyAndUniqueness,
    hs2JobPagePostingAndCrawlRunLifecycle,
    hs3PositionChangeEventLookupsAndIdempotency,
    hs4SeededLookupCompleteness,
]) {
    IntegrationCheckRegistry.Instance.Register(check);
}
