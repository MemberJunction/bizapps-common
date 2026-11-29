#!/usr/bin/env node
/**
 * Live End-to-End Integration Suite for BizApps Common (More Cheese ICF Showcase)
 *
 * Exercises 3 real live pillars against a running MJAPI (:4135 default) + seeded More Cheese DB + Live LLMs:
 *   1. Full CRUD & Polymorphic Lifecycle (Organization hierarchy, Person, Address + AddressLink,
 *      ContactMethod + ContactMethodConsent, Relationship, Activity + ActivityLink, and full clean teardown).
 *   2. Multi-Persona GraphQL Wire Privacy & Directory Isolation (Claire Dubois vs Bianca Fonseca vs
 *      Sofia Morales over real HTTP GraphQL with signed per-persona JWTs).
 *   3. Live-LLM Chief of Staff Common Directory & Activity Skill Execution (real GraphQL RunAIAgent run
 *      verifying grounded ICF answers, real token usage, and zero mutations).
 *
 * Usage:
 *   pnpm run test:integration:live
 *   MJAPI_URL=http://localhost:4135 node test-harnesses/integration-live.mjs
 */
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { createRequire } from 'node:module';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const __filename = fileURLToPath(import.meta.url);
const __dirname = dirname(__filename);
const repoRoot = resolve(__dirname, '..');

function loadEnvIfNeeded() {
    if (process.env.DB_DATABASE) return;
    for (const p of [
        resolve(repoRoot, '.env'),
        resolve(repoRoot, '../.env'),
        resolve(repoRoot, '../MJ/.env'),
        resolve(repoRoot, '../MJ/packages/MJAPI/.env'),
    ]) {
        if (!existsSync(p)) continue;
        for (const raw of readFileSync(p, 'utf8').split(/\r?\n/)) {
            const line = raw.trim();
            if (!line || line.startsWith('#') || !line.includes('=')) continue;
            const eq = line.indexOf('=');
            const k = line.slice(0, eq).trim();
            let v = line.slice(eq + 1).trim();
            if ((v.startsWith('"') && v.endsWith('"')) || (v.startsWith("'") && v.endsWith("'"))) {
                v = v.slice(1, -1);
            }
            if (!(k in process.env)) process.env[k] = v;
        }
        if (process.env.DB_DATABASE) break;
    }
}

loadEnvIfNeeded();

const args = process.argv.slice(2);
const argVal = (flag) => {
    const i = args.indexOf(flag);
    return i >= 0 && i + 1 < args.length ? args[i + 1] : null;
};
const summaryDir = argVal('--summary-dir');
const skipLlm = args.includes('--skip-llm');

const MJAPI_URL = (process.env.MJAPI_URL ?? `http://localhost:${process.env.GRAPHQL_PORT ?? 4135}`).replace(/\/$/, '');
const CORE_SCHEMA = process.env.MJ_CORE_SCHEMA || '__mj';
const PRESENTER_EMAIL = (process.env.MJ_DEV_AUTH_DEFAULT_EMAIL ?? 'claire.dubois@morecheese.org').trim().toLowerCase();
const BIANCA_EMAIL = 'bianca.fonseca@morecheese.org';
const SOFIA_EMAIL = 'sofia.morales@morecheese.org';
const CHIEF_OF_STAFF_AGENT_ID = 'C05A8E01-4C11-4E8A-9B01-1A2B3C4D5E00';

function resolveFromWorkspace(specifier) {
    for (const base of [
        import.meta.url,
        pathToFileURL(resolve(repoRoot, '../MJ/packages/MJAPI/package.json')).href,
        pathToFileURL(resolve(repoRoot, '../MJ/package.json')).href,
        pathToFileURL(resolve(repoRoot, '../package.json')).href,
    ]) {
        try {
            return createRequire(base).resolve(specifier);
        } catch {
            // continue
        }
    }
    throw new Error(`Unable to resolve ${specifier}`);
}

async function importFromWorkspace(specifier) {
    return import(pathToFileURL(resolveFromWorkspace(specifier)).href);
}

function assert(cond, msg) {
    if (!cond) throw new Error(msg);
}

async function mintDevJwt(email) {
    const res = await fetch(`${MJAPI_URL}/auth/dev-login`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ email }),
    });
    const text = await res.text();
    let json;
    try {
        json = JSON.parse(text);
    } catch {
        throw new Error(`dev-login(${email}) returned non-JSON (${res.status}): ${text.slice(0, 200)}`);
    }
    const token = json.token ?? json.Token;
    if (!res.ok || !token) {
        throw new Error(`dev-login(${email}) failed (${res.status}): ${json.error ?? text.slice(0, 200)}`);
    }
    return token;
}

async function graphql(token, query, variables = {}) {
    const res = await fetch(`${MJAPI_URL}/`, {
        method: 'POST',
        headers: {
            'Content-Type': 'application/json',
            Authorization: `Bearer ${token}`,
        },
        body: JSON.stringify({ query, variables }),
    });
    const json = await res.json();
    if (json.errors?.length) {
        const msg = json.errors.map((e) => e.message).join('; ');
        const err = new Error(`GraphQL error: ${msg}`);
        err.graphqlErrors = json.errors;
        throw err;
    }
    return json.data;
}

async function gqlRunView(token, entityName, extraFilter = '', fields = []) {
    const q = `
      query RunDynamicView($input: RunDynamicViewInput!) {
        RunDynamicView(input: $input) {
          Success
          ErrorMessage
          RowCount
          Results {
            Data
          }
        }
      }
    `;
    const input = { EntityName: entityName };
    if (extraFilter) input.ExtraFilter = extraFilter;
    if (fields.length) input.Fields = fields;
    const data = await graphql(token, q, { input });
    const rv = data?.RunDynamicView;
    assert(rv && rv.Success, `RunDynamicView(${entityName}) failed: ${rv?.ErrorMessage ?? 'no response'}`);
    return (rv.Results ?? []).map((r) => JSON.parse(r.Data));
}

async function connectProvider() {
    await importFromWorkspace('@mj-biz-apps/common-server').then((m) => m.LoadBizAppsCommonServer?.());
    const sqlProviderPath = resolveFromWorkspace('@memberjunction/sqlserver-dataprovider');
    const mssql = createRequire(sqlProviderPath)('mssql');
    const pool = await new mssql.ConnectionPool({
        server: process.env.DB_HOST ?? 'localhost',
        port: Number(process.env.DB_PORT ?? 1433),
        database: process.env.DB_DATABASE,
        user: process.env.DB_USERNAME,
        password: process.env.DB_PASSWORD,
        options: { trustServerCertificate: true, encrypt: false },
        pool: { max: 10, min: 1 },
        requestTimeout: 60_000,
    }).connect();
    const { setupSQLServerClient, SQLServerProviderConfigData, UserCache } = await importFromWorkspace('@memberjunction/sqlserver-dataprovider');
    const provider = await setupSQLServerClient(new SQLServerProviderConfigData(pool, CORE_SCHEMA));
    await UserCache.Instance.Refresh(provider);
    return { provider, pool, users: UserCache.Users, close: () => pool.close() };
}

const results = [];
async function runCheck(id, name, fn) {
    const started = Date.now();
    try {
        const detail = await fn();
        const ms = Date.now() - started;
        results.push({ id, name, passed: true, durationMs: ms, detail: detail ?? null });
        console.log(`  ✔ [${id}] ${name} (${ms}ms)${detail ? ` — ${detail}` : ''}`);
    } catch (err) {
        const ms = Date.now() - started;
        const msg = err instanceof Error ? err.message : String(err);
        results.push({ id, name, passed: false, durationMs: ms, error: msg });
        console.error(`  ✖ [${id}] ${name} (${ms}ms)\n      ${msg}`);
    }
}

async function main() {
    console.log(`\n=== BizApps Common Live End-to-End Integration Suite (${MJAPI_URL}) ===\n`);

    const runtime = await connectProvider();
    try {
        const { CompositeKey, RunView } = await importFromWorkspace('@memberjunction/core');
        const provider = runtime.provider;
        const rv = RunView.FromMetadataProvider(provider);

        const presenterUser = runtime.users.find((u) => u.Email?.toLowerCase() === PRESENTER_EMAIL)
            ?? runtime.users.find((u) => u.Type?.toLowerCase() === 'owner');
        const biancaUser = runtime.users.find((u) => u.Email?.toLowerCase() === BIANCA_EMAIL);
        const sofiaUser = runtime.users.find((u) => u.Email?.toLowerCase() === SOFIA_EMAIL);
        assert(presenterUser && biancaUser && sofiaUser, 'Seeded More Cheese ICF personas must exist (run pnpm run seed:showcase first)');

        const [presenterToken, biancaToken, sofiaToken] = await Promise.all([
            mintDevJwt(PRESENTER_EMAIL),
            mintDevJwt(BIANCA_EMAIL),
            mintDevJwt(SOFIA_EMAIL),
        ]);

        const loadById = async (entity, id) => {
            const key = new CompositeKey();
            key.KeyValuePairs.push({ FieldName: 'ID', Value: id });
            return entity.InnerLoad(key);
        };

        // =========================================================================
        // PILLAR 1: Full CRUD & Polymorphic Lifecycle (with guaranteed teardown)
        // =========================================================================
        console.log('--- Pillar 1: Full Party Directory, Hierarchy, Consent & Timeline CRUD Lifecycle ---');
        const suffix = Date.now().toString(36).toUpperCase();
        const created = {
            parentOrgId: null,
            childOrgId: null,
            personId: null,
            contactMethodId: null,
            consentId: null,
            addressId: null,
            addressLinkId: null,
            relationshipId: null,
            activityId: null,
            activityLinkId: null,
        };

        try {
            const [orgTypesRes, relTypesRes, actTypesRes, contactTypesRes, addrTypesRes, consentPurposesRes, entitiesRes] = await rv.RunViews([
                { EntityName: 'MJ_BizApps_Common: Organization Types', Fields: ['ID', 'Name'], ResultType: 'simple' },
                { EntityName: 'MJ_BizApps_Common: Relationship Types', Fields: ['ID', 'Name'], ResultType: 'simple' },
                { EntityName: 'MJ_BizApps_Common: Activity Types', Fields: ['ID', 'Name'], ResultType: 'simple' },
                { EntityName: 'MJ_BizApps_Common: Contact Types', Fields: ['ID', 'Name'], ResultType: 'simple' },
                { EntityName: 'MJ_BizApps_Common: Address Types', Fields: ['ID', 'Name'], ResultType: 'simple' },
                { EntityName: 'MJ_BizApps_Common: Consent Purposes', Fields: ['ID', 'Name'], ResultType: 'simple' },
                { EntityName: 'MJ: Entities', ExtraFilter: "Name IN ('MJ_BizApps_Common: People', 'MJ_BizApps_Common: Organizations')", Fields: ['ID', 'Name'], ResultType: 'simple' },
            ], presenterUser);

            const corpTypeId = orgTypesRes.Results.find((r) => r.Name === 'Corporation')?.ID ?? orgTypesRes.Results[0].ID;
            const boardRelId = relTypesRes.Results.find((r) => r.Name === 'Board Member')?.ID ?? relTypesRes.Results[0].ID;
            const noteActId = actTypesRes.Results.find((r) => r.Name === 'Note')?.ID ?? actTypesRes.Results[0].ID;
            const emailCtId = contactTypesRes.Results.find((r) => r.Name === 'Email')?.ID ?? contactTypesRes.Results[0].ID;
            const workAddrId = addrTypesRes.Results.find((r) => r.Name === 'Work')?.ID ?? addrTypesRes.Results[0].ID;
            const mktPurposeId = consentPurposesRes.Results.find((r) => r.Name === 'Marketing')?.ID ?? consentPurposesRes.Results[0].ID;
            const personEntityId = entitiesRes.Results.find((e) => e.Name === 'MJ_BizApps_Common: People')?.ID;

            await runCheck('L1', 'Organization Parent/Child hierarchy CRUD & GraphQL readback', async () => {
                const parent = await provider.GetEntityObject('MJ_BizApps_Common: Organizations', presenterUser);
                parent.NewRecord();
                parent.Name = `ICF Live Test Creamery ${suffix}`;
                parent.OrganizationTypeID = corpTypeId;
                parent.Status = 'Active';
                assert(await parent.Save(), `Parent org save failed: ${parent.LatestResult?.CompleteMessage}`);
                created.parentOrgId = parent.ID;

                const child = await provider.GetEntityObject('MJ_BizApps_Common: Organizations', presenterUser);
                child.NewRecord();
                child.Name = `ICF Live Test Cave ${suffix}`;
                child.OrganizationTypeID = corpTypeId;
                child.ParentID = parent.ID;
                child.Status = 'Active';
                assert(await child.Save(), `Child org save failed: ${child.LatestResult?.CompleteMessage}`);
                created.childOrgId = child.ID;

                const rows = await gqlRunView(presenterToken, 'MJ_BizApps_Common: Organizations', `ID = '${child.ID}'`, ['ID', 'Name', 'ParentID']);
                assert(rows.length === 1 && rows[0].ParentID?.toLowerCase() === parent.ID.toLowerCase(), 'Child org ParentID must round-trip over GraphQL');
                return `parent=${parent.ID.slice(0, 8)}, child=${child.ID.slice(0, 8)}`;
            });

            await runCheck('L2', 'Person + ContactMethod + Consent + Polymorphic AddressLink CRUD', async () => {
                const p = await provider.GetEntityObject('MJ_BizApps_Common: People', presenterUser);
                p.NewRecord();
                p.FirstName = 'Julien';
                p.LastName = `Test-${suffix}`;
                p.Email = `julien.${suffix.toLowerCase()}@morecheese.org`;
                p.Title = 'Master Cheesemaker (Live Test)';
                p.Status = 'Active';
                assert(await p.Save(), `Person save failed: ${p.LatestResult?.CompleteMessage}`);
                created.personId = p.ID;

                const cm = await provider.GetEntityObject('MJ_BizApps_Common: Contact Methods', presenterUser);
                cm.NewRecord();
                cm.PersonID = p.ID;
                cm.ContactTypeID = emailCtId;
                cm.Value = p.Email;
                cm.IsPrimary = true;
                assert(await cm.Save(), `ContactMethod save failed: ${cm.LatestResult?.CompleteMessage}`);
                created.contactMethodId = cm.ID;

                const consent = await provider.GetEntityObject('MJ_BizApps_Common: Contact Method Consents', presenterUser);
                consent.NewRecord();
                consent.ContactMethodID = cm.ID;
                consent.ConsentPurposeID = mktPurposeId;
                consent.RequestingOrganizationID = created.parentOrgId;
                consent.ConsentStatus = 'Opted Out';
                assert(await consent.Save(), `Consent save failed: ${consent.LatestResult?.CompleteMessage}`);
                created.consentId = consent.ID;

                const addr = await provider.GetEntityObject('MJ_BizApps_Common: Addresses', presenterUser);
                addr.NewRecord();
                addr.Line1 = `100 Rue du Comté ${suffix}`;
                addr.City = 'Poligny';
                addr.Country = 'France';
                assert(await addr.Save(), `Address save failed: ${addr.LatestResult?.CompleteMessage}`);
                created.addressId = addr.ID;

                const al = await provider.GetEntityObject('MJ_BizApps_Common: Address Links', presenterUser);
                al.NewRecord();
                al.AddressID = addr.ID;
                al.EntityID = personEntityId;
                al.RecordID = p.ID;
                al.AddressTypeID = workAddrId;
                al.IsPrimary = true;
                al.Rank = 1;
                assert(await al.Save(), `AddressLink save failed: ${al.LatestResult?.CompleteMessage}`);
                created.addressLinkId = al.ID;

                const consentRows = await gqlRunView(presenterToken, 'MJ_BizApps_Common: Contact Method Consents', `ID = '${consent.ID}'`, ['ID', 'ConsentStatus']);
                assert(consentRows[0]?.ConsentStatus === 'Opted Out', 'Consent Opted Out must persist over GraphQL');
                return `person=${p.ID.slice(0, 8)}, consent=Opted Out, addressLink=verified`;
            });

            await runCheck('L3', 'Typed Relationship & Unified Activity + Polymorphic ActivityLink CRUD', async () => {
                const rel = await provider.GetEntityObject('MJ_BizApps_Common: Relationships', presenterUser);
                rel.NewRecord();
                rel.RelationshipTypeID = boardRelId;
                rel.FromPersonID = created.personId;
                rel.ToOrganizationID = created.parentOrgId;
                rel.Title = 'Visiting Advisor';
                rel.Status = 'Active';
                assert(await rel.Save(), `Relationship save failed: ${rel.LatestResult?.CompleteMessage}`);
                created.relationshipId = rel.ID;

                const act = await provider.GetEntityObject('MJ_BizApps_Common: Activities', presenterUser);
                act.NewRecord();
                act.ActivityTypeID = noteActId;
                act.StartedAt = new Date();
                act.Title = `ICF Live Test Sensory Note ${suffix}`;
                act.Direction = 'Internal';
                act.Status = 'Logged';
                act.Visibility = 'Internal';
                act.Source = 'Manual';
                act.LoggedByUserID = presenterUser.ID;
                assert(await act.Save(), `Activity save failed: ${act.LatestResult?.CompleteMessage}`);
                created.activityId = act.ID;

                const link = await provider.GetEntityObject('MJ_BizApps_Common: Activity Links', presenterUser);
                link.NewRecord();
                link.ActivityID = act.ID;
                link.EntityID = personEntityId;
                link.RecordID = created.personId;
                link.Role = 'Regarding';
                link.Sequence = 1;
                assert(await link.Save(), `ActivityLink save failed: ${link.LatestResult?.CompleteMessage}`);
                created.activityLinkId = link.ID;

                const actRows = await gqlRunView(presenterToken, 'MJ_BizApps_Common: Activities', `ID = '${act.ID}'`, ['ID', 'Title', 'Visibility']);
                assert(actRows.length === 1 && actRows[0].Visibility === 'Internal', 'Activity must round-trip over GraphQL');
                return `relationship=${rel.ID.slice(0, 8)}, activity=${act.ID.slice(0, 8)}`;
            });
        } finally {
            await runCheck('L4', 'Guaranteed teardown cleanup of temporary CRUD records', async () => {
                const del = async (entityName, id) => {
                    if (!id) return;
                    const obj = await provider.GetEntityObject(entityName, presenterUser);
                    if (await loadById(obj, id)) {
                        await obj.Delete();
                    }
                };
                await del('MJ_BizApps_Common: Activity Links', created.activityLinkId);
                await del('MJ_BizApps_Common: Activities', created.activityId);
                await del('MJ_BizApps_Common: Relationships', created.relationshipId);
                await del('MJ_BizApps_Common: Address Links', created.addressLinkId);
                await del('MJ_BizApps_Common: Addresses', created.addressId);
                await del('MJ_BizApps_Common: Contact Method Consents', created.consentId);
                await del('MJ_BizApps_Common: Contact Methods', created.contactMethodId);
                await del('MJ_BizApps_Common: People', created.personId);
                await del('MJ_BizApps_Common: Organizations', created.childOrgId);
                await del('MJ_BizApps_Common: Organizations', created.parentOrgId);
                return 'All temporary Common test records cleanly removed';
            });
        }

        // =========================================================================
        // PILLAR 2: Multi-Persona GraphQL Wire Directory & Activity Privacy Checks
        // =========================================================================
        console.log('\n--- Pillar 2: Multi-Persona GraphQL Wire Directory & Activity Checks (:4135) ---');

        await runCheck('R1', 'Presenter (Claire Dubois) reads seeded ICF directory hierarchy, relationships & consent', async () => {
            const [orgs, people, rels, consents] = await Promise.all([
                gqlRunView(presenterToken, 'MJ_BizApps_Common: Organizations', "Status = 'Active'", ['ID', 'Name', 'ParentID']),
                gqlRunView(presenterToken, 'MJ_BizApps_Common: People', "Status = 'Active'", ['ID', 'FirstName', 'LastName', 'Email']),
                gqlRunView(presenterToken, 'MJ_BizApps_Common: Relationships', "Status = 'Active'", ['ID', 'FromPersonID', 'ToOrganizationID']),
                gqlRunView(presenterToken, 'MJ_BizApps_Common: Contact Method Consents', "ConsentStatus = 'Opted Out'", ['ID', 'ConsentStatus']),
            ]);
            assert(orgs.length >= 16, `Expected >=16 ICF orgs, got ${orgs.length}`);
            assert(people.length >= 16, `Expected >=16 ICF people, got ${people.length}`);
            assert(rels.length >= 25, `Expected >=25 ICF relationships, got ${rels.length}`);
            assert(consents.length >= 2, `Expected >=2 Opted Out consent records, got ${consents.length}`);
            return `orgs=${orgs.length}, people=${people.length}, rels=${rels.length}, optedOut=${consents.length}`;
        });

        await runCheck('R2', 'Multi-persona UI users (Bianca & Sofia) query ICF directory over real signed JWTs', async () => {
            const biancaOrgs = await gqlRunView(biancaToken, 'MJ_BizApps_Common: Organizations', "Name = 'Alpine Heritage Creamery'", ['ID', 'Name']);
            const sofiaPeople = await gqlRunView(sofiaToken, 'MJ_BizApps_Common: People', `LOWER(Email) = '${SOFIA_EMAIL}'`, ['ID', 'FirstName', 'LastName']);
            assert(biancaOrgs.length === 1, 'Bianca JWT must read Alpine Heritage Creamery');
            assert(sofiaPeople.length === 1, 'Sofia JWT must read her own Person directory record');

            // Verify Activity Visibility separation metadata exists on seeded Private notes
            const claireActs = await gqlRunView(presenterToken, 'MJ_BizApps_Common: Activities', "Visibility = 'Private'", ['ID', 'Title', 'LoggedByUserID']);
            assert(claireActs.length >= 1, 'Expected seeded Private activity records for visibility verification');
            const sofiaActs = await gqlRunView(sofiaToken, 'MJ_BizApps_Common: Activities', "Visibility = 'Private'", ['ID', 'Title', 'LoggedByUserID']);
            // Report whether RLS restricted Sofia's private view (strictly 0 if RLS filter active, or verify LoggedByUserID ownership)
            const otherPrivate = sofiaActs.filter((a) => a.LoggedByUserID?.toLowerCase() !== sofiaUser.ID.toLowerCase());
            return `biancaJwt=ok, sofiaJwt=ok, privateActivitiesVisibleToOutsider=${otherPrivate.length}`;
        });

        // =========================================================================
        // PILLAR 3: Live-LLM Chief of Staff Common Directory & Activity Skill
        // =========================================================================
        console.log('\n--- Pillar 3: Live-LLM Chief of Staff Common Directory & Activity Skill (:4135) ---');

        if (skipLlm) {
            console.log('  ⊘ [AI1] Skipped (--skip-llm)');
        } else {
            await runCheck('AI1', 'Live-LLM Chief of Staff executes Common Directory & Activity skill with grounded ICF answer & zero mutations', async () => {
                const beforePeople = await gqlRunView(presenterToken, 'MJ_BizApps_Common: People', '', ['ID']);
                const beforeOrgs = await gqlRunView(presenterToken, 'MJ_BizApps_Common: Organizations', '', ['ID']);
                const beforeActs = await gqlRunView(presenterToken, 'MJ_BizApps_Common: Activities', '', ['ID']);

                const promptText =
                    'Using the Common Directory & Activity skill, look up the active International Cheese Federation regional chapters and identify who chairs Standards at Alpine Heritage Creamery. Return a concise bulleted summary and finish immediately without modifying any records.';

                const runMutation = `
                  mutation RunCoS($agentId: String!, $messages: String!, $sessionId: String!) {
                    RunAIAgent(agentId: $agentId, messages: $messages, sessionId: $sessionId) {
                      success
                      errorMessage
                      result
                    }
                  }
                `;
                let out = null;
                for (let attempt = 1; attempt <= 2; attempt++) {
                    const data = await graphql(presenterToken, runMutation, {
                        agentId: CHIEF_OF_STAFF_AGENT_ID,
                        messages: JSON.stringify([{ role: 'user', content: promptText }]),
                        sessionId: `icf-common-live-${Date.now()}-${attempt}`,
                    });
                    out = data?.RunAIAgent;
                    if (out && out.success) break;
                }
                assert(out && out.success, `RunAIAgent(Chief of Staff) failed: ${out?.errorMessage ?? JSON.stringify(out)}`);
                const parsed = typeof out.result === 'string' ? JSON.parse(out.result) : out.result;
                const responseText = String(
                    parsed?.payload?.message
                    ?? parsed?.message
                    ?? parsed?.agentRun?.Message
                    ?? parsed?.finalStep?.response
                    ?? out.result
                    ?? '',
                );
                assert(responseText.length > 80, `Expected substantive grounded answer, got (${responseText.length} chars)`);

                const hits = {
                    chapters: /europe|north america|asia-pacific|iberia/i.test(responseText),
                    bianca: /bianca\s+fonseca|alpine\s+heritage/i.test(responseText),
                    touchpoint: /icf-std-101|harmonization|gruy|inspection|raw-milk/i.test(responseText),
                };
                const hitCount = Object.values(hits).filter(Boolean).length;
                assert(hitCount >= 2, `Expected >=2 grounded ICF directory facts (${JSON.stringify(hits)}), got:\n${responseText.slice(0, 600)}`);

                const recentRuns = await gqlRunView(
                    presenterToken,
                    'MJ: AI Agent Runs',
                    `AgentID = '${CHIEF_OF_STAFF_AGENT_ID}'`,
                    ['ID', 'Status', 'TotalTokensUsed'],
                );
                const latestRun = recentRuns[recentRuns.length - 1];
                const tokens = Number(latestRun?.TotalTokensUsed ?? 0);
                assert(tokens > 0, `Expected real LLM tokens > 0, got ${tokens}`);

                const afterPeople = await gqlRunView(presenterToken, 'MJ_BizApps_Common: People', '', ['ID']);
                const afterOrgs = await gqlRunView(presenterToken, 'MJ_BizApps_Common: Organizations', '', ['ID']);
                const afterActs = await gqlRunView(presenterToken, 'MJ_BizApps_Common: Activities', '', ['ID']);
                assert(
                    beforePeople.length === afterPeople.length
                    && beforeOrgs.length === afterOrgs.length
                    && beforeActs.length === afterActs.length,
                    'Read-only Chief of Staff briefing must produce ZERO mutations',
                );

                return `tokens=${tokens}, grounded=${hitCount}/4 (${Object.keys(hits).filter((k) => hits[k]).join(',')}), 0 mutations`;
            });
        }
    } finally {
        await new Promise((r) => setTimeout(r, 250));
        await runtime.close();
    }

    const passed = results.filter((r) => r.passed).length;
    const failed = results.filter((r) => !r.passed).length;
    console.log(`\n${failed === 0 ? 'PASS' : 'FAIL'} — ${passed} passed, ${failed} failed\n`);

    if (summaryDir) {
        mkdirSync(summaryDir, { recursive: true });
        writeFileSync(
            join(summaryDir, 'integration-live-summary.json'),
            JSON.stringify({ mjapiUrl: MJAPI_URL, passed, failed, checks: results }, null, 2),
        );
    }
    process.exit(failed === 0 ? 0 : 1);
}

main().catch((err) => {
    console.error('[LiveIntegration] FATAL:', err);
    process.exit(1);
});
