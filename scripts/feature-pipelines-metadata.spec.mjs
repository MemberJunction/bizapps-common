/**
 * Validates the Job Function & Seniority Feature Pipelines metadata contract:
 *  - Both People (`7E030001-...-0001`) and Relationships (`818BCBB4-...-C537`) pipelines
 *    conform to MJ DataFeatureSpec conventions (`WorkType: 'Infer'`, `RecordAsUserMessage`,
 *    dynamic lookup constraints, confidence floors, title-keyed dedup caching, golden-set
 *    activation gates, and `Source: 'static:Derived'` child-row reconciliation).
 *  - Both prompt templates render `{{ ConstraintBlock }}` and keep deterministic settings
 *    (`Temperature: 0`, `Seed: 42`).
 *  - Existing JobFunction and SeniorityLevel UUIDs are preserved unchanged for backwards
 *    compatibility alongside `Education & Training` and `Unknown`.
 *  - Every expected label in both golden-set test fixtures matches an Active taxonomy row,
 *    every `specification` case is `Required: true`, and `job-title-golden-set.json` matches
 *    its stored `LabelQuality` SHA-256 and Wilson lower-bound thresholds.
 *  - `metadata/.mj-sync.json` orders `tests` after `record-processes` and taxonomies before
 *    `prompts` / `record-processes`.
 */
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { existsSync, readFileSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const REPO_ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');

function readJson(relPath) {
    return JSON.parse(readFileSync(path.join(REPO_ROOT, relPath), 'utf8'));
}

function readText(relPath) {
    return readFileSync(path.join(REPO_ROOT, relPath), 'utf8');
}

function parseJsonOrObject(val) {
    return typeof val === 'string' ? JSON.parse(val) : val;
}

/** Canonicalizes a JSON value with sorted object keys (matches @memberjunction/global Canonicalize). */
function canonicalize(value) {
    if (value === null || typeof value !== 'object') {
        return JSON.stringify(value);
    }
    if (Array.isArray(value)) {
        return `[${value.map((v) => canonicalize(v)).join(',')}]`;
    }
    const keys = Object.keys(value).sort();
    return `{${keys.map((k) => `${JSON.stringify(k)}:${canonicalize(value[k])}`).join(',')}}`;
}

function wilsonLower95(k, n) {
    if (n === 0) return 0;
    const z = 1.959963984540054;
    const p = k / n;
    const denom = 1 + (z * z) / n;
    const centre = (p + (z * z) / (2 * n)) / denom;
    const half = (z * Math.sqrt((p * (1 - p)) / n + (z * z) / (4 * n * n))) / denom;
    return centre - half;
}

const LEGACY_JOB_FUNCTION_IDS = [
    ['Engineering', '7E010001-A101-4B01-8C01-000000000001'],
    ['Product', '7E010001-A101-4B01-8C01-000000000002'],
    ['Design', '7E010001-A101-4B01-8C01-000000000003'],
    ['Marketing', '7E010001-A101-4B01-8C01-000000000004'],
    ['Sales', '7E010001-A101-4B01-8C01-000000000005'],
    ['Customer Success', '7E010001-A101-4B01-8C01-000000000006'],
    ['Operations', '7E010001-A101-4B01-8C01-000000000007'],
    ['Finance', '7E010001-A101-4B01-8C01-000000000008'],
    ['Human Resources', '7E010001-A101-4B01-8C01-000000000009'],
    ['Legal', '7E010001-A101-4B01-8C01-000000000010'],
    ['Information Technology', '7E010001-A101-4B01-8C01-000000000011'],
    ['Executive', '7E010001-A101-4B01-8C01-000000000012'],
];

const LEGACY_SENIORITY_LEVEL_IDS = [
    ['Individual Contributor', '7E020001-A101-4B01-8C01-000000000001'],
    ['Team Lead', '7E020001-A101-4B01-8C01-000000000002'],
    ['Manager', '7E020001-A101-4B01-8C01-000000000003'],
    ['Director', '7E020001-A101-4B01-8C01-000000000004'],
    ['Vice President', '7E020001-A101-4B01-8C01-000000000005'],
    ['Senior Vice President', '7E020001-A101-4B01-8C01-000000000006'],
    ['C-Level', '7E020001-A101-4B01-8C01-000000000007'],
    ['Board Member', '7E020001-A101-4B01-8C01-000000000008'],
];

test('taxonomies preserve all legacy UUIDs and include Education & Training and Unknown', () => {
    const jobFunctions = readJson('metadata/job-functions/.job-functions.json');
    const jfByName = new Map(jobFunctions.map((r) => [r.fields.Name, r]));

    for (const [name, expectedId] of LEGACY_JOB_FUNCTION_IDS) {
        const row = jfByName.get(name);
        assert.ok(row, `Missing legacy JobFunction '${name}'`);
        assert.equal(row.primaryKey.ID.toUpperCase(), expectedId);
        assert.equal(row.fields.Status, 'Active');
    }

    const edu = jfByName.get('Education & Training');
    assert.ok(edu, 'Missing Education & Training JobFunction');
    assert.equal(edu.primaryKey.ID.toUpperCase(), 'E8942FE3-8A0E-458C-83CF-36B6F3862F16');
    assert.equal(edu.fields.Status, 'Active');

    const seniorityLevels = readJson('metadata/seniority-levels/.seniority-levels.json');
    const slByName = new Map(seniorityLevels.map((r) => [r.fields.Name, r]));

    for (const [name, expectedId] of LEGACY_SENIORITY_LEVEL_IDS) {
        const row = slByName.get(name);
        assert.ok(row, `Missing legacy SeniorityLevel '${name}'`);
        assert.equal(row.primaryKey.ID.toUpperCase(), expectedId);
        assert.equal(row.fields.Status, 'Active');
    }

    const unknown = slByName.get('Unknown');
    assert.ok(unknown, 'Missing Unknown SeniorityLevel');
    assert.equal(unknown.primaryKey.ID.toUpperCase(), '778A8B47-C76B-4D71-9EB3-8EB045CBB739');
    assert.equal(unknown.fields.Sequence, 0);
    assert.equal(unknown.fields.Status, 'Active');
});

test('People Feature Pipeline is configured with dynamic lookup constraints, reconciliation, confidence floor, and golden-set activation', () => {
    const [rp] = readJson('metadata/record-processes/.job-function-seniority-pipeline.json');
    const [prompt] = readJson('metadata/prompts/.job-function-seniority-prompt.json');
    const template = readText('metadata/prompts/templates/job-function-seniority.template.md');
    const goldenTest = readJson('metadata/tests/.job-title-golden-set-test.json');

    assert.equal(rp.primaryKey.ID.toUpperCase(), '7E030001-A101-4B01-8C01-000000000001');
    assert.equal(rp.fields.WorkType, 'Infer');
    assert.equal(rp.fields.Status, 'Active');
    assert.equal(rp.fields.PromptID.toUpperCase(), prompt.primaryKey.ID.toUpperCase());
    assert.equal(prompt.primaryKey.ID.toUpperCase(), '19736B1D-923B-4BB7-AAE8-9A98D9B25C1E');
    assert.equal(prompt.fields.Temperature, 0);
    assert.equal(prompt.fields.Seed, 42);
    assert.equal(rp.fields.SkipUnchanged, true);
    assert.equal(rp.fields.WatermarkStrategy, 'Checksum');
    assert.equal(rp.fields.ScopeFilter, "CurrentJobTitle IS NOT NULL AND LTRIM(RTRIM(CurrentJobTitle)) <> ''");
    assert.match(template, /\{\{\s*ConstraintBlock\s*\}\}/);
    assert.match(template, /"SeniorityLevel":\s*"Unknown"/);

    const spec = parseJsonOrObject(rp.fields.Configuration);
    const outputMapping = parseJsonOrObject(rp.fields.OutputMapping);

    assert.equal(spec.PromptID.toUpperCase(), prompt.primaryKey.ID.toUpperCase());
    assert.equal(spec.ProcessorExtensionKey, 'JobFunctionSeniorityInferProcessor');
    assert.deepEqual(spec.Context, { Fields: ['CurrentJobTitle'], RecordAsUserMessage: true });
    assert.deepEqual(spec.Caching, { Cacheable: true, KeyFields: ['CurrentJobTitle'], TTLSeconds: 2592000, Scope: 'pipeline' });
    assert.deepEqual(spec.Watermark, { Enabled: true, Strategy: 'Checksum' });
    assert.equal(spec.CaptureReasoning, true);
    assert.deepEqual(spec.Activation, {
        GoldenSetTestID: goldenTest.primaryKey.ID,
        Metric: 'accuracy',
        Threshold: 0.9,
    });

    const jfOut = spec.Outputs.find((o) => o.Name === 'JobFunctions');
    assert.ok(jfOut, 'JobFunctions output missing');
    assert.equal(jfOut.Ref, '$.Functions');
    assert.equal(jfOut.MinConfidence, 0.5);
    assert.equal(jfOut.OnLowConfidence, 'null');
    assert.equal(jfOut.Constraint.Type, 'lookup');
    assert.equal(jfOut.Constraint.Entity, 'MJ_BizApps_Common: Job Functions');
    assert.equal(jfOut.Constraint.ItemRef, '$.JobFunctionID');
    assert.equal(jfOut.Constraint.OnViolation, 'fail');
    assert.equal(jfOut.Target.Mode, 'child');
    assert.equal(jfOut.Target.EntityName, 'MJ_BizApps_Common: Person Job Functions');

    const slOut = spec.Outputs.find((o) => o.Name === 'SeniorityLevel');
    assert.ok(slOut, 'SeniorityLevel output missing');
    assert.equal(slOut.MinConfidence, 0.5);
    assert.equal(slOut.OnLowConfidence, 'null');
    assert.equal(slOut.ConfidenceRef, '$.SeniorityConfidence');
    assert.equal(slOut.Constraint.Type, 'lookup');
    assert.equal(slOut.Constraint.Entity, 'MJ_BizApps_Common: Seniority Levels');
    assert.equal(slOut.Constraint.OnViolation, 'fail');
    assert.equal(slOut.Target.OnLookupMiss, 'fail');

    assert.equal(outputMapping.fieldLookups.SeniorityLevelID.onLookupMiss, 'fail');
    const childMapping = outputMapping.childRecords[0];
    assert.equal(childMapping.entity, 'MJ_BizApps_Common: Person Job Functions');
    assert.equal(childMapping.map.Source, 'static:Derived');
    assert.deepEqual(childMapping.reconcile, {
        keyFields: ['JobFunctionID'],
        sourceField: 'Source',
        derivedSourceValue: 'Derived',
        deleteStale: true,
    });
});

test('Relationship Feature Pipeline classifies per-employer Title into JobFunctionID and SeniorityLevelID with caching and golden-set gate', () => {
    const [rp] = readJson('metadata/record-processes/.relationship-job-function-seniority-pipeline.json');
    const [prompt] = readJson('metadata/prompts/.relationship-job-function-seniority-prompt.json');
    const template = readText('metadata/prompts/templates/relationship-job-function-seniority.template.md');
    const goldenTest = readJson('metadata/tests/.relationship-job-title-golden-set-test.json');

    assert.equal(rp.fields.WorkType, 'Infer');
    assert.equal(rp.fields.Status, 'Active');
    assert.equal(rp.fields.EntityID, '@lookup:MJ: Entities.Name=MJ_BizApps_Common: Relationships');
    assert.equal(rp.fields.PromptID.toUpperCase(), prompt.primaryKey.ID.toUpperCase());
    assert.equal(prompt.fields.Temperature, 0);
    assert.equal(prompt.fields.Seed, 42);
    assert.equal(rp.fields.SkipUnchanged, true);
    assert.equal(rp.fields.WatermarkStrategy, 'Checksum');
    assert.match(rp.fields.ScopeFilter, /FromPersonID IS NOT NULL AND ToOrganizationID IS NOT NULL/);
    assert.match(rp.fields.ScopeFilter, /LTRIM\(RTRIM\(Title\)\)\s*<>\s*''/);
    assert.match(rp.fields.ScopeFilter, /RelationshipTypeID IN \(/);
    assert.match(template, /\{\{\s*ConstraintBlock\s*\}\}/);
    assert.match(template, /"JobFunction":\s*null/);

    const spec = parseJsonOrObject(rp.fields.Configuration);
    const outputMapping = parseJsonOrObject(rp.fields.OutputMapping);

    assert.equal(spec.PromptID.toUpperCase(), prompt.primaryKey.ID.toUpperCase());
    assert.equal(spec.ProcessorExtensionKey, 'JobFunctionSeniorityInferProcessor');
    assert.deepEqual(spec.Context, { Fields: ['Title', 'RelationshipType'], RecordAsUserMessage: true });
    assert.deepEqual(spec.Caching, { Cacheable: true, KeyFields: ['Title', 'RelationshipType'], TTLSeconds: 2592000, Scope: 'pipeline' });
    assert.deepEqual(spec.Watermark, { Enabled: true, Strategy: 'Checksum' });
    assert.equal(spec.CaptureReasoning, true);
    assert.deepEqual(spec.Activation, {
        GoldenSetTestID: goldenTest.primaryKey.ID,
        Metric: 'accuracy',
        Threshold: 0.9,
    });

    const jfOut = spec.Outputs.find((o) => o.Name === 'JobFunction');
    assert.ok(jfOut, 'JobFunction output missing');
    assert.equal(jfOut.MinConfidence, 0.5);
    assert.equal(jfOut.OnLowConfidence, 'null');
    assert.equal(jfOut.Constraint.Type, 'lookup');
    assert.equal(jfOut.Constraint.Entity, 'MJ_BizApps_Common: Job Functions');
    assert.equal(jfOut.Constraint.MatchField, 'Name');
    assert.equal(jfOut.Target.Mode, 'field');
    assert.equal(jfOut.Target.EntityFieldName, 'JobFunctionID');
    assert.equal(jfOut.Target.OnLookupMiss, 'fail');

    const slOut = spec.Outputs.find((o) => o.Name === 'SeniorityLevel');
    assert.ok(slOut, 'SeniorityLevel output missing');
    assert.equal(slOut.MinConfidence, 0.5);
    assert.equal(slOut.OnLowConfidence, 'null');
    assert.equal(slOut.Constraint.Type, 'lookup');
    assert.equal(slOut.Constraint.Entity, 'MJ_BizApps_Common: Seniority Levels');
    assert.equal(slOut.Target.Mode, 'field');
    assert.equal(slOut.Target.EntityFieldName, 'SeniorityLevelID');
    assert.equal(slOut.Target.OnLookupMiss, 'fail');

    const topExecOut = spec.Outputs.find((o) => o.Name === 'IsTopExecutive');
    assert.ok(topExecOut, 'IsTopExecutive output missing');
    assert.equal(topExecOut.Ref, '$.IsTopExecutive');
    assert.equal(topExecOut.FeatureKind, 'categorical');
    assert.equal(topExecOut.ConfidenceRef, '$.IsTopExecutiveConfidence');
    assert.equal(topExecOut.MinConfidence, 0.5);
    assert.equal(topExecOut.OnLowConfidence, 'null');
    assert.equal(topExecOut.Target.Mode, 'field');
    assert.equal(topExecOut.Target.EntityFieldName, 'IsTopExecutive');

    assert.deepEqual(outputMapping.fields, {
        JobFunctionID: '$.JobFunction',
        SeniorityLevelID: '$.SeniorityLevel',
        IsTopExecutive: '$.IsTopExecutive',
    });
    assert.equal(outputMapping.fieldLookups.JobFunctionID.onLookupMiss, 'fail');
    assert.equal(outputMapping.fieldLookups.SeniorityLevelID.onLookupMiss, 'fail');
    assert.match(template, /"IsTopExecutive":\s*true/);
    assert.match(template, /"IsTopExecutive":\s*false/);
});

test('golden-set fixtures reference valid Active taxonomy values, valid LabelQuality hashes, and Required specification cases', () => {
    const activeJobFunctions = new Set(
        readJson('metadata/job-functions/.job-functions.json')
            .filter((r) => r.fields.Status === 'Active')
            .map((r) => r.fields.Name)
    );
    const activeSeniorityLevels = new Set(
        readJson('metadata/seniority-levels/.seniority-levels.json')
            .filter((r) => r.fields.Status === 'Active')
            .map((r) => r.fields.Name)
    );

    // 1. People golden set (EVAL-COMMON-0001)
    const peopleGolden = readJson('metadata/tests/golden/job-title-golden-set.json');
    assert.equal(peopleGolden.Cases.length, 58);
    const peopleLabelled = peopleGolden.Cases.filter((c) => c.LabelSource !== 'specification');
    const peopleSpec = peopleGolden.Cases.filter((c) => c.LabelSource === 'specification');
    assert.equal(peopleLabelled.length, 52);
    assert.equal(peopleSpec.length, 6);
    for (const c of peopleSpec) {
        assert.equal(c.Required, true, `People spec case ${c.ID} must be Required`);
    }
    for (const c of peopleGolden.Cases) {
        for (const fn of c.Expected.JobFunctions || []) {
            assert.ok(activeJobFunctions.has(fn), `Unknown JobFunction '${fn}' in people case ${c.ID}`);
        }
        for (const sl of c.Expected.SeniorityLevel || []) {
            assert.ok(activeSeniorityLevels.has(sl), `Unknown SeniorityLevel '${sl}' in people case ${c.ID}`);
        }
    }
    const computedSha = createHash('sha256')
        .update(canonicalize({ Cases: peopleLabelled.map((c) => [c.ID, c.Input, c.Expected, c.LabelSource]) }))
        .digest('hex');
    assert.equal(peopleGolden.LabelQuality.CasesSha256, computedSha, 'People golden set CasesSha256 mismatch');
    for (const [output, pair] of Object.entries(peopleGolden.LabelQuality.PerOutput)) {
        assert.ok(
            wilsonLower95(pair.AB.Agree, pair.AB.N) >= peopleGolden.LabelQuality.Policy.MinAgreementLower,
            `${output} AB Wilson lower bound below policy`
        );
        assert.ok(
            wilsonLower95(pair.AC.Agree, pair.AC.N) >= peopleGolden.LabelQuality.Policy.MinAgreementLower,
            `${output} AC Wilson lower bound below policy`
        );
    }

    // 2. Relationship golden set (EVAL-COMMON-0002)
    const relGolden = readJson('metadata/tests/golden/relationship-job-title-golden-set.json');
    assert.equal(relGolden.Cases.length, 68);
    const relHuman = relGolden.Cases.filter((c) => c.LabelSource === 'human');
    const relSpec = relGolden.Cases.filter((c) => c.LabelSource === 'specification');
    assert.equal(relHuman.length, 61);
    assert.equal(relSpec.length, 7);
    for (const c of relSpec) {
        assert.equal(c.Required, true, `Relationship spec case ${c.ID} must be Required`);
    }
    const coveredFunctions = new Set();
    let topExecPositives = 0;
    let topExecNegatives = 0;
    for (const c of relGolden.Cases) {
        assert.equal(typeof c.Input.Title, 'string', `Relationship case ${c.ID} missing Input.Title`);
        assert.ok(
            Array.isArray(c.Expected.IsTopExecutive) &&
                c.Expected.IsTopExecutive.length === 1 &&
                (c.Expected.IsTopExecutive[0] === 'true' || c.Expected.IsTopExecutive[0] === 'false'),
            `Relationship case ${c.ID} must specify Expected.IsTopExecutive as ['true'] or ['false'] (GoldenSetScorer expects string labels)`
        );
        if (c.Expected.IsTopExecutive[0] === 'true') {
            topExecPositives++;
        } else {
            topExecNegatives++;
        }
        for (const fn of c.Expected.JobFunction || []) {
            assert.ok(activeJobFunctions.has(fn), `Unknown JobFunction '${fn}' in relationship case ${c.ID}`);
            coveredFunctions.add(fn);
        }
        for (const sl of c.Expected.SeniorityLevel || []) {
            assert.ok(activeSeniorityLevels.has(sl), `Unknown SeniorityLevel '${sl}' in relationship case ${c.ID}`);
        }
    }
    assert.ok(topExecPositives >= 16, `Expected >=16 IsTopExecutive positive cases, got ${topExecPositives}`);
    assert.ok(topExecNegatives >= 45, `Expected >=45 IsTopExecutive negative cases, got ${topExecNegatives}`);
    const presidentEmployee = relGolden.Cases.find(
        (c) => c.Input.Title === 'President' && c.Input.RelationshipType === 'Employee'
    );
    const presidentBoard = relGolden.Cases.find(
        (c) => c.Input.Title === 'President' && c.Input.RelationshipType === 'Board Member'
    );
    assert.ok(presidentEmployee, 'Expected paired President + Employee case');
    assert.ok(presidentBoard, 'Expected paired President + Board Member case');
    assert.deepEqual(presidentEmployee.Expected.IsTopExecutive, ['true']);
    assert.deepEqual(presidentBoard.Expected.IsTopExecutive, ['false']);
    for (const requiredDomain of ['Executive', 'Information Technology', 'Marketing', 'Finance', 'Operations', 'Education & Training']) {
        assert.ok(coveredFunctions.has(requiredDomain), `Relationship golden set should cover '${requiredDomain}'`);
    }
});

test('metadata/.mj-sync.json orders taxonomies before prompts/record-processes and includes tests after record-processes', () => {
    const syncConfig = readJson('metadata/.mj-sync.json');
    const order = syncConfig.directoryOrder;
    const idx = (name) => order.indexOf(name);

    assert.ok(idx('job-functions') >= 0, 'job-functions missing from directoryOrder');
    assert.ok(idx('seniority-levels') >= 0, 'seniority-levels missing from directoryOrder');
    assert.ok(idx('prompts') > idx('job-functions'), 'prompts must follow job-functions');
    assert.ok(idx('prompts') > idx('seniority-levels'), 'prompts must follow seniority-levels');
    assert.ok(idx('record-processes') > idx('prompts'), 'record-processes must follow prompts');
    assert.ok(idx('tests') > idx('record-processes'), 'tests must follow record-processes');
});

test('Restamp_Pipeline_Job_Functions migration has paired SQL Server and PostgreSQL counterparts gated on exact non-dry-run child-row creation provenance', () => {
    const tsqlPath = 'migrations/V202612300940__v7.2.x__Restamp_Pipeline_Job_Functions.sql';
    const pgPath = 'migrations-pg/V202612300940__v7.2.x__Restamp_Pipeline_Job_Functions.pg.sql';
    assert.ok(existsSync(path.join(REPO_ROOT, tsqlPath)), `Missing ${tsqlPath}`);
    assert.ok(existsSync(path.join(REPO_ROOT, pgPath)), `Missing ${pgPath}`);
    const tsql = readText(tsqlPath);
    const pg = readText(pgPath);

    // T-SQL: CROSS APPLY SafePayload + SafeElem (no AND-ordering hazard), guarded OPENJSON(CASE ... LIKE '[[]%'), untruncated JSON_VALUE, TRY_CONVERT
    assert.match(tsql, /FROM\s+\[\$\{flyway:defaultSchema\}\]\.\[PersonJobFunction\]/i);
    assert.match(tsql, /pjf\.\[__mj_UpdatedAt\]\s*=\s*pjf\.\[__mj_CreatedAt\]/i);
    assert.match(tsql, /AND\s+NOT\s+EXISTS\s*\(\s*SELECT\s+1\s+FROM\s+\[\$\{mjSchema\}\]\.\[RecordChange\]/i);
    assert.match(tsql, /FROM\s+\[\$\{mjSchema\}\]\.\[ProcessRunDetail\]/i);
    assert.match(tsql, /pr\.\[DryRun\]\s*=\s*0/i);
    assert.match(tsql, /CASE\s+WHEN\s+ISJSON\(prd\.\[ResultPayload\]\)\s*=\s*1\s+THEN\s+prd\.\[ResultPayload\]\s+ELSE\s+N'\{\}'\s+END\s+AS\s+\[SafePayload\]/i);
    assert.match(tsql, /OPENJSON\(\s*CASE\s+WHEN\s+jq\.\[CreatedChildIDs\]\s+LIKE\s+N'\[\[\]%'\s+THEN\s+jq\.\[CreatedChildIDs\]\s+ELSE\s+N'\[\]'\s+END\s*\)/i);
    assert.match(tsql, /OPENJSON\(\s*CASE\s+WHEN\s+jq\.\[FunctionsJson\]\s+LIKE\s+N'\[\[\]%'\s+THEN\s+jq\.\[FunctionsJson\]\s+ELSE\s+N'\[\]'\s+END\s*\)/i);
    assert.match(tsql, /CASE\s+WHEN\s+ISJSON\(fn\.\[value\]\)\s*=\s*1\s+THEN\s+fn\.\[value\]\s+ELSE\s+N'\{\}'\s+END\s+AS\s+\[SafeElem\]/i);
    assert.match(tsql, /LOWER\(ISNULL\(JSON_VALUE\(fe\.\[SafeElem\],\s*N'\$\.JobFunctionID'\),\s*N''\)\)\s*=\s*LOWER\(CAST\(pjf\.\[JobFunctionID\]\s+AS\s+NVARCHAR\(36\)\)\)/i);
    assert.match(tsql, /TRY_CONVERT\(INT,\s*JSON_VALUE\(fe\.\[SafeElem\],\s*N'\$\.Sequence'\)\)\s*=\s*pjf\.\[Sequence\]/i);
    assert.match(tsql, /TRY_CONVERT\(DECIMAL\(5,\s*4\),\s*JSON_VALUE\(fe\.\[SafeElem\],\s*N'\$\.Confidence'\)\)\s*=\s*pjf\.\[Confidence\]/i);
    assert.match(tsql, /JSON_QUERY\(sp\.\[SafePayload\],\s*N'\$\.writeBack\.createdChildIDs'\)/i);
    assert.match(tsql, /JSON_VALUE\(sp\.\[SafePayload\],\s*N'\$\.writeBack\.createdChildID'\)/i);
    assert.match(tsql, /JSON_QUERY\(sp\.\[SafePayload\],\s*N'\$\.output\.Functions'\)/i);
    assert.doesNotMatch(tsql, /JSON_(?:QUERY|VALUE)\(\s*(?:prd\.\[ResultPayload\]|fn\.\[value\])/i, 'must never pass unsanitized payload/element to JSON_QUERY/JSON_VALUE');
    assert.doesNotMatch(tsql, /OPENJSON[\s\S]*?\bWITH\s*\(/i, 'must not use typed OPENJSON WITH (avoids NVARCHAR(36) truncation and cast errors)');
    assert.doesNotMatch(tsql, /ISJSON\([^)]+\)\s*=\s*1\s+AND\s+JSON_(QUERY|VALUE)/i, 'must sanitize via CASE before JSON_QUERY/JSON_VALUE');
    assert.match(tsql, /7E030001-A101-4B01-8C01-000000000001/i);
    assert.doesNotMatch(tsql, /FeatureValue/i);

    // PostgreSQL: imperative DO $$ block with EXCEPTION WHEN data_exception THEN CONTINUE around ::jsonb and ::numeric, explicit jsonb_typeof checks, zero ::int
    assert.match(pg, /FROM\s+\$\{flyway:defaultSchema\}\."PersonJobFunction"\s+pjf/i);
    assert.match(pg, /pjf\."__mj_UpdatedAt"\s*=\s*pjf\."__mj_CreatedAt"/i);
    assert.match(pg, /AND\s+NOT\s+EXISTS\s*\(\s*SELECT\s+1\s+FROM\s+\$\{mjSchema\}\."RecordChange"/i);
    assert.match(pg, /FROM\s+\$\{mjSchema\}\."ProcessRunDetail"/i);
    assert.match(pg, /pr\."DryRun"\s*=\s*FALSE/i);
    assert.match(pg, /v_payload\s*:=\s*v_prd\."ResultPayload"::jsonb;\s*EXCEPTION\s+WHEN\s+data_exception\s+THEN\s+CONTINUE;/i);
    assert.match(pg, /IF\s+jsonb_typeof\(v_payload\)\s*<>\s*'object'\s+THEN\s+CONTINUE;\s*END\s+IF;/i);
    assert.match(pg, /IF\s+jsonb_typeof\(v_writeback\)\s*<>\s*'object'\s+THEN\s+CONTINUE;\s*END\s+IF;/i);
    assert.match(pg, /IF\s+jsonb_typeof\(v_child_ids\)\s*=\s*'array'\s+THEN/i);
    assert.match(pg, /IF\s+jsonb_typeof\(v_functions\)\s*<>\s*'array'\s+THEN\s+CONTINUE;\s*END\s+IF;/i);
    assert.match(pg, /IF\s+jsonb_typeof\(v_elem\)\s*<>\s*'object'\s+THEN\s+CONTINUE;\s*END\s+IF;/i);
    assert.match(pg, /LOWER\(COALESCE\(v_elem\s*->>\s*'JobFunctionID',\s*''\)\)\s*<>\s*LOWER\(v_pjf\."JobFunctionID"::text\)/i);
    assert.match(pg, /v_seq_text::numeric\s*=\s*v_pjf\."Sequence"::numeric/i);
    assert.match(pg, /ROUND\(v_conf_text::numeric,\s*4\)\s*=\s*v_pjf\."Confidence"/i);
    assert.match(pg, /v_seq_text::numeric[\s\S]*?EXCEPTION\s+WHEN\s+data_exception\s+THEN\s+CONTINUE;/i);
    assert.equal((pg.match(/EXCEPTION\s+WHEN\s+data_exception\s+THEN\s+CONTINUE;/gi) || []).length, 2);
    assert.doesNotMatch(pg, /::int\b/i, 'must not cast untrusted JSON Sequence to 32-bit ::int (use ::numeric)');
    assert.match(pg, /7E030001-A101-4B01-8C01-000000000001/i);
    assert.doesNotMatch(pg, /FeatureValue/i);
});

test('Restamp_Pipeline_Job_Functions ownership rule preserves manual rows, in-place manual corrections, dry runs, and challengers while restamping unmodified pipeline-created rows', () => {
    const TARGET_RP = '7E030001-A101-4B01-8C01-000000000001';
    const PERSON_A = '11111111-1111-4111-8111-111111111111';
    const JF_SALES = '7E010001-A101-4B01-8C01-000000000005';
    const JF_OPS = '7E010001-A101-4B01-8C01-000000000007';
    const CREATED_ROW_ID = 'AAAAAAAA-AAAA-4AAA-8AAA-AAAAAAAAAAAA';
    const IN_PLACE_EDITED_FN_ID = 'DDDDDDDD-DDDD-4DDD-8DDD-DDDDDDDDDDDD';
    const IN_PLACE_RC_EDITED_ID = 'EEEEEEEE-EEEE-4EEE-8EEE-EEEEEEEEEEEE';
    const MANUAL_SAME_FN_ID = 'BBBBBBBB-BBBB-4BBB-8BBB-BBBBBBBBBBBB';
    const DRY_RUN_ROW_ID = 'CCCCCCCC-CCCC-4CCC-8CCC-CCCCCCCCCCCC';

    const T0 = '2026-10-01T00:00:00.000Z';
    const T1 = '2026-10-02T00:00:00.000Z';

    const runs = [
        { ID: 'run-real', RecordProcessID: TARGET_RP, DryRun: false },
        { ID: 'run-dry', RecordProcessID: TARGET_RP, DryRun: true },
    ];
    const recordChanges = [
        { RecordID: `ID|${IN_PLACE_RC_EDITED_ID.toLowerCase()}`, Type: 'Update' },
    ];
    const details = [
        {
            ProcessRunID: 'run-real',
            RecordID: `ID|${PERSON_A.toLowerCase()}`,
            Status: 'Succeeded',
            ResultPayload: JSON.stringify({
                output: { Functions: [{ JobFunctionID: JF_SALES, Confidence: 0.9, Sequence: 1 }] },
                writeBack: {
                    createdChildIDs: [
                        CREATED_ROW_ID.toLowerCase(),
                        IN_PLACE_EDITED_FN_ID.toLowerCase(),
                        IN_PLACE_RC_EDITED_ID.toLowerCase(),
                    ],
                },
            }),
        },
        {
            ProcessRunID: 'run-dry',
            RecordID: PERSON_A,
            Status: 'Succeeded',
            ResultPayload: JSON.stringify({
                output: { Functions: [{ JobFunctionID: JF_SALES, Confidence: 0.9, Sequence: 1 }] },
                writeBack: { createdChildIDs: [DRY_RUN_ROW_ID] },
            }),
        },
    ];
    const rows = [
        { ID: CREATED_ROW_ID, PersonID: PERSON_A, JobFunctionID: JF_SALES, Sequence: 1, Source: 'Manual', Confidence: 0.9, CreatedAt: T0, UpdatedAt: T0 },
        { ID: IN_PLACE_EDITED_FN_ID, PersonID: PERSON_A, JobFunctionID: JF_OPS, Sequence: 1, Source: 'Manual', Confidence: 0.9, CreatedAt: T0, UpdatedAt: T1 },
        { ID: IN_PLACE_RC_EDITED_ID, PersonID: PERSON_A, JobFunctionID: JF_SALES, Sequence: 1, Source: 'Manual', Confidence: 0.9, CreatedAt: T0, UpdatedAt: T0 },
        { ID: MANUAL_SAME_FN_ID, PersonID: PERSON_A, JobFunctionID: JF_SALES, Sequence: 1, Source: 'Manual', Confidence: 0.8, CreatedAt: T0, UpdatedAt: T0 },
        { ID: DRY_RUN_ROW_ID, PersonID: PERSON_A, JobFunctionID: JF_SALES, Sequence: 1, Source: 'Manual', Confidence: 0.9, CreatedAt: T0, UpdatedAt: T0 },
    ];

    const runMap = new Map(runs.map((r) => [r.ID, r]));
    const applyRestamp = (list) => {
        let updated = 0;
        for (const pjf of list) {
            if (pjf.Source !== 'Manual' || pjf.Confidence == null) continue;
            if (pjf.UpdatedAt !== pjf.CreatedAt) continue;
            const hasUpdateRc = recordChanges.some((rc) => {
                if (rc.Type !== 'Update') return false;
                const rec = rc.RecordID.toLowerCase();
                const id = pjf.ID.toLowerCase();
                return rec === id || rec === `id|${id}`;
            });
            if (hasUpdateRc) continue;
            const matched = details.some((prd) => {
                const pr = runMap.get(prd.ProcessRunID);
                if (!pr || pr.RecordProcessID.toLowerCase() !== TARGET_RP.toLowerCase() || pr.DryRun) return false;
                if (prd.Status !== 'Succeeded') return false;
                const rec = prd.RecordID.toLowerCase();
                const pid = pjf.PersonID.toLowerCase();
                if (rec !== pid && rec !== `id|${pid}`) return false;
                const payload = JSON.parse(prd.ResultPayload);
                const ids = Array.isArray(payload?.writeBack?.createdChildIDs) ? payload.writeBack.createdChildIDs : [];
                const single = typeof payload?.writeBack?.createdChildID === 'string' ? [payload.writeBack.createdChildID] : [];
                const idMatch = [...ids, ...single].some((id) => String(id).toLowerCase() === pjf.ID.toLowerCase());
                if (!idMatch) return false;
                const fns = Array.isArray(payload?.output?.Functions) ? payload.output.Functions : [];
                return fns.some(
                    (fn) =>
                        String(fn.JobFunctionID || '').toLowerCase() === pjf.JobFunctionID.toLowerCase() &&
                        fn.Sequence === pjf.Sequence &&
                        Number(fn.Confidence.toFixed(4)) === Number(pjf.Confidence.toFixed(4))
                );
            });
            if (matched) {
                pjf.Source = 'Derived';
                updated++;
            }
        }
        return updated;
    };

    assert.equal(applyRestamp(rows), 1);
    assert.equal(rows[0].Source, 'Derived', 'unmodified pipeline-created row restamped');
    assert.equal(rows[1].Source, 'Manual', 'in-place human correction (JobFunctionID changed + UpdatedAt bumped) preserved');
    assert.equal(rows[2].Source, 'Manual', 'same-tick human update recorded in RecordChange preserved');
    assert.equal(rows[3].Source, 'Manual', 'manual row for same person/function with Confidence preserved');
    assert.equal(rows[4].Source, 'Manual', 'dry-run row preserved');
    assert.equal(applyRestamp(rows), 0, 'second run is idempotent');
});
