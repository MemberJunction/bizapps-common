import {
    Assert,
    AssertEqual,
    IntegrationCheckRegistry,
    type NamedCheck,
} from '@memberjunction/testing-integration/registry';
import { BaseEntity, LogError } from '@memberjunction/core';
import {
    ContactPreferenceEngine,
    mjBizAppsCommonContactMethodConsentEntity,
    mjBizAppsCommonContactMethodEntity,
    mjBizAppsCommonOrganizationEntity,
    mjBizAppsCommonPersonEntity,
} from '@mj-biz-apps/common-entities';
import { COMMON_ENTITIES } from '../entity-names.js';
import { FindRows, LoadById, RequireSave } from '../wire.js';

const CONSENT_ENTITY = 'MJ_BizApps_Common: Contact Method Consents';

async function loadActiveEmailContactTypeID(
    ctx: Parameters<NamedCheck['Fn']>[0],
): Promise<string> {
    const types = await FindRows<{ ID: string; Name: string; CommunicationBaseMessageTypeID: string | null }>(
        ctx,
        COMMON_ENTITIES.ContactType,
        `IsActive = 1 AND CommunicationBaseMessageTypeID IS NOT NULL`,
        ['ID', 'Name', 'CommunicationBaseMessageTypeID'],
    );
    const emailType =
        types.find((t) => t.Name.toLowerCase().includes('email')) ?? types[0];
    Assert(Boolean(emailType), 'at least one active email ContactType is seeded');
    return emailType!.ID;
}

async function deleteChecked(entity: BaseEntity | null, label: string): Promise<void> {
    if (!entity || !entity.IsSaved) {
        return;
    }
    const ok = await entity.Delete();
    if (!ok) {
        LogError(`consent-bridge check teardown failed deleting ${label}: ${entity.LatestResult?.CompleteMessage ?? 'unknown error'}`);
    }
}

async function deleteConsentRowsForMethod(
    ctx: Parameters<NamedCheck['Fn']>[0],
    contactMethodID: string,
): Promise<void> {
    const consents = await FindRows<{ ID: string }>(
        ctx,
        CONSENT_ENTITY,
        `ContactMethodID = '${contactMethodID}'`,
        ['ID'],
    );
    for (const row of consents) {
        const entity = await ctx.Provider.GetEntityObject<mjBizAppsCommonContactMethodConsentEntity>(
            CONSENT_ENTITY,
            ctx.User,
        );
        await LoadById(entity, row.ID);
        await deleteChecked(entity, `ContactMethodConsent ${row.ID}`);
    }
}

/**
 * GraphQL-wire integration checks for `ContactPreferenceEngine` consent invariants used by
 * `BizAppsCommonConsentBridge` (runs over `GraphQLDataProvider`; covers preference CRUD, cascade,
 * and `OptOutByValue` attribution, not direct server-side bridge invocation or server transactions):
 * - CB1: wide opt-out `(null, OrgA)` unconditionally cascades to older narrower `(Marketing, OrgA)`
 *   `'Opted In'` rows on the same contact method while leaving `(Marketing, OrgB)` intact, and a
 *   strictly newer narrower `(Marketing, OrgA)` `'Opted In'` still wins afterwards.
 * - CB2: `OptOutByValue` returns `MatchedIDs` alongside `Matched` and preserves explicit
 *   `RecordedByUserID` attribution (`null` for unauthenticated public routes vs actor UUID).
 */
const checks: NamedCheck[] = [
    {
        Id: 'consent-bridge.CB1',
        Name: 'CB1 — wide Opted Out closes older narrower Opted In while preserving other orgs and newer narrower Opted In',
        RequiresMutation: true,
        Fn: async (ctx) => {
            const stamp = Date.now();
            let orgA: mjBizAppsCommonOrganizationEntity | null = null;
            let orgB: mjBizAppsCommonOrganizationEntity | null = null;
            let person: mjBizAppsCommonPersonEntity | null = null;
            let method: mjBizAppsCommonContactMethodEntity | null = null;

            try {
                const emailTypeID = await loadActiveEmailContactTypeID(ctx);

                orgA = await ctx.Provider.GetEntityObject<mjBizAppsCommonOrganizationEntity>(
                    COMMON_ENTITIES.Organization,
                    ctx.User,
                );
                orgA.NewRecord();
                orgA.Name = `IT Consent Org A ${stamp}`;
                await RequireSave(orgA, 'create Org A');

                orgB = await ctx.Provider.GetEntityObject<mjBizAppsCommonOrganizationEntity>(
                    COMMON_ENTITIES.Organization,
                    ctx.User,
                );
                orgB.NewRecord();
                orgB.Name = `IT Consent Org B ${stamp}`;
                await RequireSave(orgB, 'create Org B');

                person = await ctx.Provider.GetEntityObject<mjBizAppsCommonPersonEntity>(
                    COMMON_ENTITIES.Person,
                    ctx.User,
                );
                person.NewRecord();
                person.FirstName = 'Consent';
                person.LastName = `Bridge ${stamp}`;
                person.Email = `consent-cb1-${stamp}@example.test`;
                await RequireSave(person, 'create Person');

                method = await ctx.Provider.GetEntityObject<mjBizAppsCommonContactMethodEntity>(
                    COMMON_ENTITIES.ContactMethod,
                    ctx.User,
                );
                method.NewRecord();
                method.PersonID = person.ID;
                method.ContactTypeID = emailTypeID;
                method.Value = `consent-cb1-${stamp}@example.test`;
                method.IsPrimary = true;
                await RequireSave(method, 'create ContactMethod');

                const engine = ContactPreferenceEngine.Instance;
                await engine.Config(false, ctx.User, ctx.Provider);

                const t1 = new Date(Date.now() - 120_000);
                const t2 = new Date(Date.now() - 60_000);
                const t3 = new Date();

                const optInA = await engine.SetConsent(
                    {
                        ContactMethodID: method.ID,
                        Purpose: 'Marketing',
                        RequestingOrganizationID: orgA.ID,
                        Status: 'Opted In',
                        Source: 'Web Form',
                        At: t1,
                    },
                    ctx.User,
                );
                Assert(optInA.Success, `initial Opted In for Org A succeeds: ${optInA.ErrorMessage ?? ''}`);

                const optInB = await engine.SetConsent(
                    {
                        ContactMethodID: method.ID,
                        Purpose: 'Marketing',
                        RequestingOrganizationID: orgB.ID,
                        Status: 'Opted In',
                        Source: 'Web Form',
                        At: t1,
                    },
                    ctx.User,
                );
                Assert(optInB.Success, `initial Opted In for Org B succeeds: ${optInB.ErrorMessage ?? ''}`);

                // Wide opt-out at (null, Org A) must cascade to older (Marketing, Org A)
                const wideOutA = await engine.SetConsent(
                    {
                        ContactMethodID: method.ID,
                        Purpose: null,
                        RequestingOrganizationID: orgA.ID,
                        Status: 'Opted Out',
                        Source: 'Unsubscribe Link',
                        At: t2,
                        RecordedByUserID: null,
                    },
                    ctx.User,
                );
                Assert(wideOutA.Success, `wide Opted Out for Org A succeeds: ${wideOutA.ErrorMessage ?? ''}`);

                const decAfterWideA = await engine.CanContact(
                    { PersonID: person.ID },
                    'Email',
                    { Purpose: 'Marketing', RequestingOrganizationID: orgA.ID },
                    {},
                    ctx.User,
                );
                AssertEqual(decAfterWideA.Status, 'Opted Out', 'Org A Marketing is Opted Out after wide opt-out');
                AssertEqual(decAfterWideA.Allowed, false, 'Org A Marketing is blocked');

                const decAfterWideB = await engine.CanContact(
                    { PersonID: person.ID },
                    'Email',
                    { Purpose: 'Marketing', RequestingOrganizationID: orgB.ID },
                    {},
                    ctx.User,
                );
                AssertEqual(decAfterWideB.Status, 'Opted In', 'Org B Marketing remains Opted In');

                // Later narrower Opted In at t3 > t2 wins again
                const reOptInA = await engine.SetConsent(
                    {
                        ContactMethodID: method.ID,
                        Purpose: 'Marketing',
                        RequestingOrganizationID: orgA.ID,
                        Status: 'Opted In',
                        Source: 'Web Form',
                        At: t3,
                    },
                    ctx.User,
                );
                Assert(reOptInA.Success, `newer narrower Opted In succeeds: ${reOptInA.ErrorMessage ?? ''}`);

                const decAfterReOptIn = await engine.CanContact(
                    { PersonID: person.ID },
                    'Email',
                    { Purpose: 'Marketing', RequestingOrganizationID: orgA.ID },
                    {},
                    ctx.User,
                );
                AssertEqual(decAfterReOptIn.Status, 'Opted In', 'newer narrower Opted In wins after wide opt-out');
            } finally {
                if (method?.IsSaved) {
                    await deleteConsentRowsForMethod(ctx, method.ID);
                }
                await deleteChecked(method, 'ContactMethod');
                await deleteChecked(person, 'Person');
                await deleteChecked(orgB, 'Org B');
                await deleteChecked(orgA, 'Org A');
            }
        },
    },
    {
        Id: 'consent-bridge.CB2',
        Name: 'CB2 — OptOutByValue returns MatchedIDs and records explicit null RecordedByUserID for public unsubscribes',
        RequiresMutation: true,
        Fn: async (ctx) => {
            const stamp = Date.now();
            const addr = `consent-cb2-${stamp}@example.test`;
            let person: mjBizAppsCommonPersonEntity | null = null;
            let method: mjBizAppsCommonContactMethodEntity | null = null;

            try {
                const emailTypeID = await loadActiveEmailContactTypeID(ctx);

                person = await ctx.Provider.GetEntityObject<mjBizAppsCommonPersonEntity>(
                    COMMON_ENTITIES.Person,
                    ctx.User,
                );
                person.NewRecord();
                person.FirstName = 'OptOut';
                person.LastName = `Value ${stamp}`;
                person.Email = addr;
                await RequireSave(person, 'create Person for CB2');

                method = await ctx.Provider.GetEntityObject<mjBizAppsCommonContactMethodEntity>(
                    COMMON_ENTITIES.ContactMethod,
                    ctx.User,
                );
                method.NewRecord();
                method.PersonID = person.ID;
                method.ContactTypeID = emailTypeID;
                method.Value = addr;
                method.IsPrimary = true;
                await RequireSave(method, 'create ContactMethod for CB2');

                const engine = ContactPreferenceEngine.Instance;
                await engine.Config(false, ctx.User, ctx.Provider);

                const res = await engine.OptOutByValue(
                    addr,
                    { Purpose: 'Marketing' },
                    'Unsubscribe Link',
                    new Date(),
                    JSON.stringify({ TestCase: 'CB2' }),
                    ctx.User,
                    null,
                );
                AssertEqual(res.Errors.length, 0, 'OptOutByValue returned zero errors');
                AssertEqual(res.Matched, 1, 'OptOutByValue matched exactly 1 ContactMethod');
                AssertEqual(res.MatchedIDs.length, 1, 'OptOutByValue returned 1 MatchedID');
                AssertEqual(
                    res.MatchedIDs[0].toLowerCase(),
                    method.ID.toLowerCase(),
                    'MatchedIDs contains the created ContactMethod ID',
                );

                const consentRows = await FindRows<{ ID: string }>(
                    ctx,
                    CONSENT_ENTITY,
                    `ContactMethodID = '${method.ID}'`,
                    ['ID'],
                );
                Assert(consentRows.length >= 1, 'at least one consent row created');
                const consentIdList = consentRows.map((c) => `'${c.ID}'`).join(',');
                const historyRows = await FindRows<{ RecordedByUserID: string | null; NewConsentStatus: string }>(
                    ctx,
                    'MJ_BizApps_Common: Contact Method Consent Histories',
                    `ContactMethodConsentID IN (${consentIdList})`,
                    ['RecordedByUserID', 'NewConsentStatus'],
                );
                Assert(historyRows.length >= 1, 'at least one history row recorded');
                AssertEqual(historyRows[0].NewConsentStatus, 'Opted Out', 'history records Opted Out');
                AssertEqual(historyRows[0].RecordedByUserID, null, 'public unsubscribe recorded null RecordedByUserID');
            } finally {
                if (method?.IsSaved) {
                    await deleteConsentRowsForMethod(ctx, method.ID);
                }
                await deleteChecked(method, 'ContactMethod');
                await deleteChecked(person, 'Person');
            }
        },
    },
];

for (const check of checks) {
    IntegrationCheckRegistry.Instance.Register(check);
}

IntegrationCheckRegistry.Instance.RegisterLifecycle('consent-bridge', {
    Setup: async () => {},
    Teardown: async () => {},
});
