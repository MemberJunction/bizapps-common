#!/usr/bin/env node
/**
 * Live database proof for `CommonPersonCommunicationPrincipal` on SQL Server and PostgreSQL.
 *
 * Exercises the real `CommonPersonCommunicationPrincipal` driver and real
 * `CommunicationEngine.Instance.EvaluateEligibility(...)` against a real `SQLServerDataProvider`
 * or `PostgreSQLDataProvider`:
 *   1. Seeded `MJ: Communication Principals` (`CommonPersonCommunicationPrincipal`),
 *      `MJ: Entity Communication Message Types` (Email), and `MJ: Entity Communication Fields`
 *      (`Email`, priority 1) load into `CommunicationEngineBase.Instance`.
 *   2. Person A (`Person.Email` + secondary Email `ContactMethod` + duplicate case-variant
 *      `ContactMethod`) resolves `[Person.Email, secondary]` in exact priority order, deduplicated,
 *      upserting `MJ: Communication Endpoints` + `MJ: Communication Endpoint Principals`, and
 *      passes `EvaluateEligibility` as `Sendable` (for both primary and secondary addresses).
 *   3. Person B (`Person.Email = NULL`, primary + secondary Email `ContactMethod`) resolves both
 *      in `IsPrimary DESC, __mj_CreatedAt ASC` order and passes `EvaluateEligibility` as `Sendable`
 *      (never `NoEndpoint`).
 *   4. Person C (`Person.Email = NULL`, zero Email `ContactMethod`) is omitted by `ResolveEndpoints`
 *      and returns `Blocked` (`NoEndpoint`) from `EvaluateEligibility`.
 *   5. Not-my-address check: an unowned address (`stranger@...`) is NEVER created as an endpoint or
 *      linked to Person A, and `EvaluateEligibility` NEVER returns it as `Sendable` for Person A.
 *   6. `ResolveAttributes` returns real `FullName` (`DisplayName` from `vwPeople`) and
 *      `ResolveJurisdiction` returns `null`.
 *
 * Cleans up every created row in `finally`.
 *
 * Usage:
 *   node test-harnesses/person-communication-principal.live.mjs --dialect mssql
 *   node test-harnesses/person-communication-principal.live.mjs --dialect pg
 */
import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import { existsSync, readFileSync } from 'node:fs';
import { createRequire } from 'node:module';
import { dirname, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const __dirname = dirname(fileURLToPath(import.meta.url));
const repoRoot = resolve(__dirname, '..');

function loadEnv() {
    for (const p of [resolve(repoRoot, '.env'), resolve(repoRoot, '../.env')]) {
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
    }
}

function parseDialect() {
    const idx = process.argv.indexOf('--dialect');
    const val = idx >= 0 ? process.argv[idx + 1] : undefined;
    if (val !== 'mssql' && val !== 'pg') {
        console.error('Usage: node test-harnesses/person-communication-principal.live.mjs --dialect <mssql|pg>');
        process.exit(2);
    }
    return val;
}

function resolveFromCli(pkgName) {
    const rootReq = createRequire(resolve(repoRoot, 'package.json'));
    try {
        return rootReq.resolve(pkgName);
    } catch {
        const cliPkg = rootReq.resolve('@memberjunction/cli/package.json');
        const cliReq = createRequire(cliPkg);
        return cliReq.resolve(pkgName);
    }
}

async function runPrincipalChecks({ dialect, provider, contextUser, cleanupRaw }) {
    const core = await import(pathToFileURL(resolveFromCli('@memberjunction/core')).href);
    const globalMod = await import(pathToFileURL(resolveFromCli('@memberjunction/global')).href);
    const commTypes = await import(pathToFileURL(resolveFromCli('@memberjunction/communication-types')).href);
    const commEngine = await import(pathToFileURL(resolveFromCli('@memberjunction/communication-engine')).href);
    // Load Common's generated entity classes + server principal driver
    await import(pathToFileURL(resolve(repoRoot, 'packages/Entities/dist/index.js')).href);
    const commonServer = await import(pathToFileURL(resolve(repoRoot, 'packages/Server/dist/index.js')).href);

    commonServer.LoadCommonPersonCommunicationPrincipal();

    const { Metadata, RunView, CompositeKey } = core;
    const { UUIDsEqual, NormalizeUUID } = globalMod;
    const { CommunicationEngineBase, BaseCommunicationPrincipal } = commTypes;
    const { CommunicationEngine } = commEngine;

    Metadata.Provider = provider;
    RunView.Provider = provider;

    await CommunicationEngineBase.Instance.Config(true, contextUser, provider);
    await CommunicationEngine.Instance.Config(true, contextUser, provider);

    const peopleEntity = provider.Entities.find((e) => e.Name === 'MJ_BizApps_Common: People');
    assert.ok(peopleEntity, 'Expected MJ_BizApps_Common: People in provider.Entities');

    const emailBaseType = CommunicationEngineBase.Instance.BaseMessageTypes.find(
        (t) => t.Type.toLowerCase() === 'email',
    );
    assert.ok(emailBaseType, 'Expected Email in CommunicationEngineBase.BaseMessageTypes');

    // 1. Verify seeded metadata loaded cleanly into CommunicationEngineBase
    const principalMeta = CommunicationEngineBase.Instance.Principals.find(
        (p) => p.Status === 'Active' && UUIDsEqual(p.EntityID, peopleEntity.ID),
    );
    assert.ok(principalMeta, 'Expected Active MJ: Communication Principals row for MJ_BizApps_Common: People');
    assert.equal(
        principalMeta.DriverClass,
        'CommonPersonCommunicationPrincipal',
        `Expected DriverClass=CommonPersonCommunicationPrincipal, got ${principalMeta.DriverClass}`,
    );

    const ecmt = CommunicationEngineBase.Instance.Metadata.EntityCommunicationMessageTypes.find(
        (m) => m.IsActive && UUIDsEqual(m.EntityID, peopleEntity.ID) && UUIDsEqual(m.BaseMessageTypeID, emailBaseType.ID),
    );
    assert.ok(ecmt, 'Expected Active MJ: Entity Communication Message Types row for People + Email');

    const ecf = CommunicationEngineBase.Instance.Metadata.EntityCommunicationFields.find(
        (f) => UUIDsEqual(f.EntityCommunicationMessageTypeID, ecmt.ID) && f.FieldName === 'Email',
    );
    assert.ok(ecf, 'Expected MJ: Entity Communication Fields row for Email');
    assert.equal(ecf.Priority, 1, 'Expected Email field Priority=1');
    console.log(`  PASS [${dialect}] metadata loaded: Principal=${principalMeta.Name} DriverClass=${principalMeta.DriverClass}`);

    // Verify ClassFactory instantiation resolves our driver
    const driver = globalMod.MJGlobal.Instance.ClassFactory.CreateInstance(
        BaseCommunicationPrincipal,
        principalMeta.DriverClass,
    );
    assert.ok(driver instanceof commonServer.CommonPersonCommunicationPrincipal, 'ClassFactory must instantiate CommonPersonCommunicationPrincipal');

    // Find Email ContactType
    const rv = new RunView(provider);
    const ctRes = await rv.RunView(
        { EntityName: 'MJ_BizApps_Common: Contact Types', Fields: ['ID', 'Name', 'CommunicationBaseMessageTypeID'], ResultType: 'simple' },
        contextUser,
    );
    assert.equal(ctRes.Success, true, `Contact Types RunView failed: ${ctRes.ErrorMessage}`);
    const emailCt = ctRes.Results.find(
        (ct) => ct.CommunicationBaseMessageTypeID && UUIDsEqual(ct.CommunicationBaseMessageTypeID, emailBaseType.ID),
    );
    assert.ok(emailCt, 'Expected Email ContactType linked to Email BaseMessageType');

    const runTag = randomUUID().slice(0, 8).toLowerCase();
    const aliceDirect = `alice.direct.${runTag}@example.test`;
    const aliceAlt = `alice.alt.${runTag}@example.test`;
    const bobPrimary = `bob.primary.${runTag}@example.test`;
    const bobBackup = `bob.backup.${runTag}@example.test`;
    const strangerAddr = `stranger.${runTag}@unowned.test`;

    const createdPersonIds = [];
    const createdContactMethodIds = [];
    const createdEndpointIds = [];
    let tempSenderId = null;
    let tempPrefId = null;

    try {
        // Look up a seeded CommunicationSenderTypeID for our temporary test sender
        const stRes = await rv.RunView(
            { EntityName: 'MJ: Communication Sender Types', Fields: ['ID', 'Name'], MaxRows: 1, ResultType: 'simple' },
            contextUser,
        );
        assert.equal(stRes.Success, true, `Communication Sender Types RunView failed: ${stRes.ErrorMessage}`);
        assert.ok(stRes.Results.length > 0, 'Expected at least one seeded MJ: Communication Sender Types row');

        // Create temporary Sender + Marketing Preference for EvaluateEligibility
        const sender = await provider.GetEntityObject('MJ: Communication Senders', contextUser);
        sender.NewRecord();
        sender.CommunicationSenderTypeID = stRes.Results[0].ID;
        sender.Name = `P1A Live Proof Sender ${runTag}`;
        sender.FromAddress = `sender.${runTag}@example.test`;
        sender.FromName = 'P1A Live Proof';
        sender.PostalAddress = '123 Test Way, Austin, TX 78701';
        sender.Status = 'Active';
        sender.IsDefault = false;
        assert.equal(await sender.Save(), true, `Failed to create test sender: ${sender.LatestResult?.CompleteMessage}`);
        tempSenderId = sender.ID;

        const pref = await provider.GetEntityObject('MJ: Communication Preferences', contextUser);
        pref.NewRecord();
        pref.CommunicationSenderID = tempSenderId;
        pref.Name = `P1A Marketing Outreach ${runTag}`;
        pref.MessageClass = 'Marketing';
        pref.Status = 'Active';
        assert.equal(await pref.Save(), true, `Failed to create test preference: ${pref.LatestResult?.CompleteMessage}`);
        tempPrefId = pref.ID;

        // Create 5 People: 3 Active + 1 Deceased + 1 Inactive (both with Email & ContactMethod to prove exclusion)
        const makePerson = async (first, last, email, status = 'Active') => {
            const p = await provider.GetEntityObject('MJ_BizApps_Common: People', contextUser);
            p.NewRecord();
            p.FirstName = first;
            p.LastName = last;
            p.Email = email;
            p.Status = status;
            assert.equal(await p.Save(), true, `Failed to create person ${first}: ${p.LatestResult?.CompleteMessage}`);
            createdPersonIds.push(p.ID);
            return p;
        };

        const deceasedAddr = `dana.deceased.${runTag}@example.test`;
        const inactiveAddr = `evan.inactive.${runTag}@example.test`;
        const personA = await makePerson('Alice', `Direct${runTag}`, `Alice.Direct.${runTag}@Example.Test`, 'Active');
        const personB = await makePerson('Bob', `ContactOnly${runTag}`, null, 'Active');
        const personC = await makePerson('Charlie', `NoEmail${runTag}`, null, 'Active');
        const personD = await makePerson('Dana', `Deceased${runTag}`, deceasedAddr, 'Deceased');
        const personE = await makePerson('Evan', `Inactive${runTag}`, inactiveAddr, 'Inactive');

        const makeContactMethod = async (personId, value, isPrimary) => {
            const cm = await provider.GetEntityObject('MJ_BizApps_Common: Contact Methods', contextUser);
            cm.NewRecord();
            cm.PersonID = personId;
            cm.ContactTypeID = emailCt.ID;
            cm.Value = value;
            cm.IsPrimary = isPrimary;
            assert.equal(await cm.Save(), true, `Failed to create ContactMethod ${value}: ${cm.LatestResult?.CompleteMessage}`);
            createdContactMethodIds.push(cm.ID);
            return cm;
        };

        // Person A: duplicate of direct email (different case) + secondary email
        await makeContactMethod(personA.ID, aliceDirect.toLowerCase(), true);
        await makeContactMethod(personA.ID, aliceAlt, false);

        // Person B: ContactMethod-only (primary + backup; create backup first so IsPrimary DESC beats __mj_CreatedAt ASC)
        await makeContactMethod(personB.ID, bobBackup, false);
        await makeContactMethod(personB.ID, `Bob.Primary.${runTag}@Example.Test`, true);

        // Person D (Deceased) and Person E (Inactive) also have active Email ContactMethods — must STILL be excluded
        await makeContactMethod(personD.ID, deceasedAddr, true);
        await makeContactMethod(personE.ID, inactiveAddr, true);

        const refA = { EntityID: peopleEntity.ID, RecordID: personA.ID };
        const refB = { EntityID: peopleEntity.ID, RecordID: personB.ID };
        const refC = { EntityID: peopleEntity.ID, RecordID: personC.ID };
        const refD = { EntityID: peopleEntity.ID, RecordID: personD.ID };
        const refE = { EntityID: peopleEntity.ID, RecordID: personE.ID };
        const keyA = `${NormalizeUUID(peopleEntity.ID)}:${NormalizeUUID(personA.ID)}`;
        const keyB = `${NormalizeUUID(peopleEntity.ID)}:${NormalizeUUID(personB.ID)}`;
        const keyC = `${NormalizeUUID(peopleEntity.ID)}:${NormalizeUUID(personC.ID)}`;
        const keyD = `${NormalizeUUID(peopleEntity.ID)}:${NormalizeUUID(personD.ID)}`;
        const keyE = `${NormalizeUUID(peopleEntity.ID)}:${NormalizeUUID(personE.ID)}`;

        // 2. Direct driver ResolveEndpoints check
        const resolved = await driver.ResolveEndpoints([refA, refB, refC, refD, refE], emailBaseType.ID, contextUser);
        for (const list of resolved.values()) {
            for (const ep of list) createdEndpointIds.push(ep.CommunicationEndpointID);
        }

        assert.deepEqual(
            resolved.get(keyA)?.map((e) => e.NormalizedValue),
            [aliceDirect, aliceAlt],
            'Person A must resolve [Person.Email, secondary ContactMethod] deduped in priority order',
        );
        assert.deepEqual(
            resolved.get(keyB)?.map((e) => e.NormalizedValue),
            [bobPrimary, bobBackup],
            'Person B (ContactMethod-only) must resolve [primary, backup] in IsPrimary DESC order',
        );
        assert.equal(resolved.has(keyC), false, 'Person C with no email must be omitted from ResolveEndpoints');
        assert.equal(resolved.has(keyD), false, 'Person D (Deceased) must be omitted from ResolveEndpoints');
        assert.equal(resolved.has(keyE), false, 'Person E (Inactive) must be omitted from ResolveEndpoints');
        console.log(`  PASS [${dialect}] ResolveEndpoints: Person A=[direct,alt], Person B=[primary,backup], Person C/D(Deceased)/E(Inactive) omitted`);

        // 3. Real CommunicationEngine.Instance.EvaluateEligibility across A (primary), A (secondary), B (ContactMethod-only), C (NoEndpoint), D (Deceased), E (Inactive)
        const envelope = {
            SenderID: tempSenderId,
            ChannelID: emailBaseType.ID,
            MessageClass: 'Marketing',
            PreferenceID: tempPrefId,
        };

        const elig = await CommunicationEngine.Instance.EvaluateEligibility(
            {
                Envelope: envelope,
                Recipients: [
                    { Principal: refA },
                    { Principal: refA, Endpoint: { Address: aliceAlt } },
                    { Principal: refB },
                    { Principal: refC },
                    { Principal: refD },
                    { Principal: refE },
                ],
            },
            contextUser,
        );

        const sendableAddrs = elig.Sendable.map((s) => s.Endpoint.NormalizedValue);
        assert.ok(sendableAddrs.includes(aliceDirect), `Person A primary must be Sendable; got sendable=${JSON.stringify(sendableAddrs)} blocked=${JSON.stringify(elig.Blocked)}`);
        assert.ok(sendableAddrs.includes(aliceAlt), `Person A secondary ContactMethod must be Sendable; got sendable=${JSON.stringify(sendableAddrs)}`);
        assert.ok(sendableAddrs.includes(bobPrimary), `Person B ContactMethod-only must be Sendable (zero NoEndpoint); got sendable=${JSON.stringify(sendableAddrs)} blocked=${JSON.stringify(elig.Blocked)}`);
        assert.equal(sendableAddrs.includes(deceasedAddr), false, 'Deceased person must NEVER be Sendable');
        assert.equal(sendableAddrs.includes(inactiveAddr), false, 'Inactive person must NEVER be Sendable');

        const blockedC = elig.Blocked.find((b) => b.Principal && UUIDsEqual(b.Principal.RecordID, personC.ID));
        assert.ok(blockedC, 'Person C with no email must be Blocked');
        assert.equal(blockedC.Reason, 'NoEndpoint', `Expected Person C Blocked Reason=NoEndpoint, got ${blockedC.Reason}`);
        const blockedD = elig.Blocked.find((b) => b.Principal && UUIDsEqual(b.Principal.RecordID, personD.ID));
        assert.ok(blockedD, 'Person D (Deceased) must be Blocked');
        assert.equal(blockedD.Reason, 'NoEndpoint', `Expected Person D Blocked Reason=NoEndpoint, got ${blockedD.Reason}`);
        const blockedE = elig.Blocked.find((b) => b.Principal && UUIDsEqual(b.Principal.RecordID, personE.ID));
        assert.ok(blockedE, 'Person E (Inactive) must be Blocked');
        assert.equal(blockedE.Reason, 'NoEndpoint', `Expected Person E Blocked Reason=NoEndpoint, got ${blockedE.Reason}`);

        // Confirm zero Communication Endpoints rows were created for Deceased or Inactive people
        const excludedHashes = [commonServer.computePersonEndpointHash(deceasedAddr), commonServer.computePersonEndpointHash(inactiveAddr)];
        const excludedEpCheck = await rv.RunView(
            {
                EntityName: 'MJ: Communication Endpoints',
                ExtraFilter: `ValueHash IN ('${excludedHashes[0]}','${excludedHashes[1]}')`,
                Fields: ['ID'],
                ResultType: 'simple',
            },
            contextUser,
        );
        assert.equal(excludedEpCheck.Success, true);
        assert.equal(excludedEpCheck.Results.length, 0, 'Deceased and Inactive addresses must not be created in MJ: Communication Endpoints');
        console.log(`  PASS [${dialect}] EvaluateEligibility: A(primary), A(alt), B(ContactMethod-only) Sendable; C/D(Deceased)/E(Inactive) Blocked(NoEndpoint) with 0 endpoints created`);

        // 4. Not-my-address refusal check (0616 §1): unowned stranger address is NEVER created or resolved for Person A
        const strangerElig = await CommunicationEngine.Instance.EvaluateEligibility(
            {
                Envelope: envelope,
                Recipients: [{ Principal: refA, Endpoint: { Address: strangerAddr } }],
            },
            contextUser,
        );
        const strangerSendable = strangerElig.Sendable.find(
            (s) => s.Endpoint.NormalizedValue.toLowerCase() === strangerAddr.toLowerCase(),
        );
        assert.equal(
            strangerSendable,
            undefined,
            `Unowned address ${strangerAddr} must NEVER be Sendable for Person A`,
        );

        // Also confirm zero Communication Endpoints row was created for strangerAddr
        const strangerHash = commonServer.computePersonEndpointHash(strangerAddr);
        const epCheck = await rv.RunView(
            {
                EntityName: 'MJ: Communication Endpoints',
                ExtraFilter: `ValueHash='${strangerHash}'`,
                Fields: ['ID'],
                ResultType: 'simple',
            },
            contextUser,
        );
        assert.equal(epCheck.Success, true);
        assert.equal(epCheck.Results.length, 0, 'Unowned stranger address must not exist in MJ: Communication Endpoints');
        console.log(`  PASS [${dialect}] Not-my-address check: unowned address never resolved or created as endpoint`);

        // 5. ResolveAttributes & ResolveJurisdiction
        const attrs = await driver.ResolveAttributes([refA, refB], contextUser);
        assert.equal(attrs.get(keyA)?.FullName, `Alice Direct${runTag}`, `Unexpected FullName for Person A: ${attrs.get(keyA)?.FullName}`);
        assert.equal(attrs.get(keyB)?.FullName, `Bob ContactOnly${runTag}`, `Unexpected FullName for Person B: ${attrs.get(keyB)?.FullName}`);

        const juris = await driver.ResolveJurisdiction([refA, refB], contextUser);
        assert.equal(juris.get(keyA), null);
        assert.equal(juris.get(keyB), null);
        console.log(`  PASS [${dialect}] ResolveAttributes (DisplayName) & ResolveJurisdiction (null)`);
    } finally {
        await cleanupRaw({
            endpointIds: [...new Set(createdEndpointIds)],
            contactMethodIds: createdContactMethodIds,
            personIds: createdPersonIds,
            prefId: tempPrefId,
            senderId: tempSenderId,
            provider,
            contextUser,
            CompositeKey,
        });
    }
}

async function runMssql() {
    const sqlProvPath = resolveFromCli('@memberjunction/sqlserver-dataprovider');
    const sqlProvReq = createRequire(sqlProvPath);
    const mssql = sqlProvReq('mssql');
    const { SQLServerDataProvider, SQLServerProviderConfigData } = await import(pathToFileURL(sqlProvPath).href);

    const database = process.env.PRINCIPAL_TEST_DB || process.env.DB_DATABASE;
    assert.ok(database, 'Set PRINCIPAL_TEST_DB or DB_DATABASE');
    const pool = new mssql.ConnectionPool({
        server: process.env.DB_HOST || 'localhost',
        port: Number(process.env.DB_PORT || 1433),
        user: process.env.CODEGEN_DB_USERNAME || process.env.DB_USERNAME,
        password: process.env.CODEGEN_DB_PASSWORD || process.env.DB_PASSWORD,
        database,
        options: { encrypt: false, trustServerCertificate: true },
    });
    await pool.connect();

    const provider = new SQLServerDataProvider();
    const cfg = new SQLServerProviderConfigData(pool, '__mj', 0, undefined, undefined, false);
    cfg.RLSEnforcementRolloutConfig = { mode: 'sensitive' };
    await provider.Config(cfg);

    const userRow = (await pool.request().query('SELECT TOP 1 ID, Email, Name FROM __mj.[User] WHERE IsActive = 1 ORDER BY __mj_CreatedAt ASC')).recordset[0];
    assert.ok(userRow, 'No active user found in __mj.[User]');
    const roleRows = (await pool.request().input('uid', mssql.UniqueIdentifier, userRow.ID).query(
        'SELECT r.ID, r.Name FROM __mj.UserRole ur JOIN __mj.Role r ON r.ID = ur.RoleID WHERE ur.UserID = @uid',
    )).recordset;
    const contextUser = {
        ID: userRow.ID,
        Email: userRow.Email,
        Name: userRow.Name,
        UserRoles: roleRows.map((r) => ({ UserID: userRow.ID, RoleID: r.ID, Role: r.Name })),
    };

    console.log(`[mssql] DB=${database} user=${contextUser.Email}`);
    try {
        await runPrincipalChecks({
            dialect: 'mssql',
            provider,
            contextUser,
            cleanupRaw: async ({ endpointIds, contactMethodIds, personIds, prefId, senderId }) => {
                for (const id of endpointIds) {
                    await pool.request().input('id', mssql.UniqueIdentifier, id).query(
                        'DELETE FROM __mj.CommunicationEndpointPrincipal WHERE CommunicationEndpointID = @id; DELETE FROM __mj.CommunicationEndpoint WHERE ID = @id;',
                    );
                }
                for (const id of contactMethodIds) {
                    await pool.request().input('id', mssql.UniqueIdentifier, id).query(
                        'DELETE FROM __mj_BizAppsCommon.ContactMethod WHERE ID = @id;',
                    );
                }
                for (const id of personIds) {
                    await pool.request().input('id', mssql.UniqueIdentifier, id).query(
                        'DELETE FROM __mj_BizAppsCommon.Person WHERE ID = @id;',
                    );
                }
                if (prefId) {
                    await pool.request().input('id', mssql.UniqueIdentifier, prefId).query(
                        'DELETE FROM __mj.CommunicationPreference WHERE ID = @id;',
                    );
                }
                if (senderId) {
                    await pool.request().input('id', mssql.UniqueIdentifier, senderId).query(
                        'DELETE FROM __mj.CommunicationSender WHERE ID = @id;',
                    );
                }
            },
        });
    } finally {
        await pool.close();
    }
}

async function runPg() {
    const pgMod = await import(pathToFileURL(resolveFromCli('pg')).href);
    const Pool = pgMod.Pool ?? pgMod.default.Pool;
    const pgProvPath = resolveFromCli('@memberjunction/postgresql-dataprovider');
    const { PostgreSQLDataProvider, PostgreSQLProviderConfigData } = await import(pathToFileURL(pgProvPath).href);

    const database = process.env.PGDATABASE;
    assert.ok(database, 'Set PGDATABASE');
    const connConfig = {
        host: process.env.PGHOST || 'localhost',
        port: Number(process.env.PGPORT || 5432),
        user: process.env.PGUSER || 'postgres',
        password: process.env.PGPASSWORD,
        database,
    };
    const pool = new Pool(connConfig);

    const provider = new PostgreSQLDataProvider();
    const ok = await provider.Config(
        new PostgreSQLProviderConfigData(
            {
                Host: connConfig.host,
                Port: connConfig.port,
                User: connConfig.user,
                Password: connConfig.password,
                Database: connConfig.database,
            },
            '__mj',
            60,
            undefined,
            undefined,
            false,
        ),
    );
    assert.equal(ok, true, 'PostgreSQLDataProvider.Config returned false');

    const userRow = (await pool.query('SELECT "ID", "Email", "Name" FROM __mj."User" WHERE "IsActive" = true ORDER BY "__mj_CreatedAt" ASC LIMIT 1')).rows[0];
    assert.ok(userRow, 'No active user found in __mj."User"');
    const roleRows = (await pool.query(
        'SELECT r."ID", r."Name" FROM __mj."UserRole" ur JOIN __mj."Role" r ON r."ID" = ur."RoleID" WHERE ur."UserID" = $1',
        [userRow.ID],
    )).rows;
    const contextUser = {
        ID: userRow.ID,
        Email: userRow.Email,
        Name: userRow.Name,
        UserRoles: roleRows.map((r) => ({ UserID: userRow.ID, RoleID: r.ID, Role: r.Name })),
    };

    console.log(`[pg] DB=${database} user=${contextUser.Email}`);
    try {
        await runPrincipalChecks({
            dialect: 'pg',
            provider,
            contextUser,
            cleanupRaw: async ({ endpointIds, contactMethodIds, personIds, prefId, senderId }) => {
                for (const id of endpointIds) {
                    await pool.query('DELETE FROM __mj."CommunicationEndpointPrincipal" WHERE "CommunicationEndpointID" = $1', [id]);
                    await pool.query('DELETE FROM __mj."CommunicationEndpoint" WHERE "ID" = $1', [id]);
                }
                for (const id of contactMethodIds) {
                    await pool.query('DELETE FROM __mj_bizappscommon."ContactMethod" WHERE "ID" = $1', [id]);
                }
                for (const id of personIds) {
                    await pool.query('DELETE FROM __mj_bizappscommon."Person" WHERE "ID" = $1', [id]);
                }
                if (prefId) {
                    await pool.query('DELETE FROM __mj."CommunicationPreference" WHERE "ID" = $1', [prefId]);
                }
                if (senderId) {
                    await pool.query('DELETE FROM __mj."CommunicationSender" WHERE "ID" = $1', [senderId]);
                }
            },
        });
    } finally {
        await pool.end();
    }
}

loadEnv();
const dialect = parseDialect();
if (dialect === 'mssql') {
    await runMssql();
} else {
    await runPg();
}
console.log(`ALL CHECKS PASSED (${dialect})`);
process.exit(0);
