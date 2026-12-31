/**
 * Unit & contract tests for Feature 2: `Activity.MeaningfulnessScore` (0-5),
 * `MeaningfulnessScoredAt`, non-PII `MeaningfulnessReason`, `ActivityMeaningfulnessInferProcessor`,
 * dual-DB migrations, and one-click-enable Knowledge Hub Feature Pipeline metadata.
 */
import { existsSync, readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { describe, expect, it, vi } from 'vitest';
import { BaseEntity, ValidationResult, type EntityInfo, type UserInfo } from '@memberjunction/core';
import {
    validateSpec,
    type DataFeatureOutput,
    type DataFeatureSpec,
    type EntityMetadataStub,
} from '@memberjunction/feature-pipelines';
import {
    mjBizAppsCommonActivityEntity,
    mjBizAppsCommonActivitySchema,
} from '@mj-biz-apps/common-entities';
import { ActivityEntityServer } from '@mj-biz-apps/common-core-entities-server';
import {
    ACTIVITY_MEANINGFULNESS_PROCESSOR_KEY,
    MEANINGFULNESS_REASON_MAX_LENGTH,
    SanitizeMeaningfulnessReason,
    ValidateActivityMeaningfulnessPayload,
} from '../custom/activity-meaningfulness.processor.js';

const REPO_ROOT = fileURLToPath(new URL('../../../../', import.meta.url));

function readRepoFile(relPath: string): string {
    return readFileSync(`${REPO_ROOT}${relPath}`, 'utf8');
}

const PIPELINE_OUTPUTS: DataFeatureOutput[] = [
    {
        Ref: '$.MeaningfulnessScore',
        Name: 'MeaningfulnessScore',
        FeatureKind: 'numeric',
        Constraint: { Type: 'numeric', Min: 0, Max: 5, OnViolation: 'null' },
        Target: { Mode: 'field', EntityFieldName: 'MeaningfulnessScore' },
    },
    {
        Ref: '$.MeaningfulnessReason',
        Name: 'MeaningfulnessReason',
        FeatureKind: 'llm-derived',
        Constraint: { Type: 'freetext', MaxLength: 250, OnViolation: 'null' },
        Target: { Mode: 'field', EntityFieldName: 'MeaningfulnessReason' },
    },
    {
        Ref: '$.MeaningfulnessScoredAt',
        Name: 'MeaningfulnessScoredAt',
        FeatureKind: 'llm-derived',
        Target: { Mode: 'field', EntityFieldName: 'MeaningfulnessScoredAt' },
    },
];

describe('Activity Meaningfulness schema & entity validation bounds', () => {
    it('enforces [0, 5] bounds and 250-char reason limit on mjBizAppsCommonActivitySchema', () => {
        const shape = mjBizAppsCommonActivitySchema.shape;
        expect(shape.MeaningfulnessScore.safeParse(null).success).toBe(true);
        expect(shape.MeaningfulnessScore.safeParse(0).success).toBe(true);
        expect(shape.MeaningfulnessScore.safeParse(3.5).success).toBe(true);
        expect(shape.MeaningfulnessScore.safeParse(5).success).toBe(true);
        expect(shape.MeaningfulnessScore.safeParse(-0.01).success).toBe(false);
        expect(shape.MeaningfulnessScore.safeParse(5.01).success).toBe(false);

        expect(shape.MeaningfulnessScoredAt.safeParse(null).success).toBe(true);
        expect(shape.MeaningfulnessScoredAt.safeParse(new Date()).success).toBe(true);

        expect(shape.MeaningfulnessReason.safeParse(null).success).toBe(true);
        expect(shape.MeaningfulnessReason.safeParse('Project planning meeting with 4 participants').success).toBe(true);
        expect(shape.MeaningfulnessReason.safeParse('x'.repeat(251)).success).toBe(false);
    });

    it('validates MeaningfulnessScore range in mjBizAppsCommonActivityEntity.ValidateMeaningfulnessScoreRange', () => {
        const check = (score: number | null): ValidationResult => {
            const stub = Object.create(mjBizAppsCommonActivityEntity.prototype) as mjBizAppsCommonActivityEntity;
            vi.spyOn(stub, 'Get').mockImplementation((field: string) =>
                field === 'MeaningfulnessScore' ? score : null,
            );
            const result = new ValidationResult();
            stub.ValidateMeaningfulnessScoreRange(result);
            return result;
        };

        expect(check(null).Errors).toHaveLength(0);
        expect(check(0).Errors).toHaveLength(0);
        expect(check(2.75).Errors).toHaveLength(0);
        expect(check(5).Errors).toHaveLength(0);
        expect(check(-0.1).Errors).toHaveLength(1);
        expect(check(5.01).Errors).toHaveLength(1);
        expect(check(Number.NaN).Errors).toHaveLength(1);
        expect(check(Number.POSITIVE_INFINITY).Errors).toHaveLength(1);
    });

    it('ActivityEntityServer enforces bounds, normalizes reason, and auto-stamps MeaningfulnessScoredAt', async () => {
        const superSave = vi.spyOn(BaseEntity.prototype, 'Save').mockResolvedValue(true);

        const makeServerActivity = (values: Record<string, unknown>) => {
            const entity = Object.create(ActivityEntityServer.prototype) as ActivityEntityServer;
            const store: Record<string, unknown> = { ...values };
            Object.defineProperty(entity, 'ActiveUser', {
                get: () => ({ ID: '10000001-0000-4000-8000-000000000001', Type: 'User' } as UserInfo),
            });
            Object.defineProperty(entity, 'IsSaved', { get: () => false });
            Object.defineProperty(entity, 'EntityInfo', {
                get: () =>
                    ({
                        Fields: [
                            { CodeName: 'MeaningfulnessScore' },
                            { CodeName: 'MeaningfulnessScoredAt' },
                            { CodeName: 'MeaningfulnessReason' },
                        ],
                    }) as unknown as EntityInfo,
            });
            vi.spyOn(entity, 'Get').mockImplementation((k: string) => store[k] ?? null);
            vi.spyOn(entity, 'Set').mockImplementation((k: string, v: unknown) => {
                store[k] = v;
            });
            const results: unknown[] = [];
            Object.defineProperty(entity, 'LatestResult', { value: undefined, writable: true });
            Object.defineProperty(entity, 'RegisterResultHistoryEntry', {
                value: (r: unknown) => results.push(r),
                writable: true,
            });
            return { entity, store, results };
        };

        try {
            // Valid score rounds to 2 decimals, collapses whitespace in reason, and auto-stamps MeaningfulnessScoredAt
            const ok = makeServerActivity({
                MeaningfulnessScore: 4.256,
                MeaningfulnessReason: '  Project meeting\nwith\t4 participants  ',
                MeaningfulnessScoredAt: null,
            });
            expect(await ok.entity.Save()).toBe(true);
            expect(ok.store.MeaningfulnessScore).toBe(4.26);
            expect(ok.store.MeaningfulnessReason).toBe('Project meeting with 4 participants');
            expect(ok.store.MeaningfulnessScoredAt).toBeInstanceOf(Date);

            // Out-of-range score is refused
            const badScore = makeServerActivity({ MeaningfulnessScore: 5.5 });
            expect(await badScore.entity.Save()).toBe(false);

            // Over-length reason is refused
            const longReason = makeServerActivity({
                MeaningfulnessScore: 3,
                MeaningfulnessReason: 'a'.repeat(251),
            });
            expect(await longReason.entity.Save()).toBe(false);
        } finally {
            superSave.mockRestore();
        }
    });
});

describe('ActivityMeaningfulnessInferProcessor — bounds & privacy sanitizer', () => {
    it('strips emails, phone numbers, URLs, and quoted content from MeaningfulnessReason', () => {
        const sanitized = SanitizeMeaningfulnessReason(
            'Discussion with alice@acme.com (555-123-4567) via https://secret.acme.com/doc "Private contract details here"\n> Quoted body line',
            4,
        );
        expect(sanitized).toBeTruthy();
        expect(sanitized).not.toContain('alice@acme.com');
        expect(sanitized).not.toContain('555-123-4567');
        expect(sanitized).not.toContain('https://secret.acme.com');
        expect(sanitized).not.toContain('Private contract details');
        expect(sanitized).not.toContain('Quoted body line');
        expect(sanitized!.length).toBeLessThanOrEqual(MEANINGFULNESS_REASON_MAX_LENGTH);
    });

    it('falls back to a safe structural label if redaction leaves no usable summary', () => {
        expect(SanitizeMeaningfulnessReason('alice@acme.com', 0)).toBe(
            'Automated or system-generated notification with minimal business substance',
        );
        expect(SanitizeMeaningfulnessReason('', 5)).toBe(
            'High-impact strategic or decision-focused discussion',
        );
    });

    it('validates score bounds, rounds to 2 decimals, sanitizes reason, and stamps MeaningfulnessScoredAt', () => {
        const fixedNow = new Date('2026-12-31T18:00:00.000Z');
        const ok = ValidateActivityMeaningfulnessPayload(
            PIPELINE_OUTPUTS,
            {
                MeaningfulnessScore: 4.337,
                MeaningfulnessReason: 'Project planning meeting with 4 participants',
            },
            fixedNow,
        );
        expect(ok.valid).toBe(true);
        expect(ok.payload).toEqual({
            MeaningfulnessScore: 4.34,
            MeaningfulnessReason: 'Project planning meeting with 4 participants',
            MeaningfulnessScoredAt: '2026-12-31T18:00:00.000Z',
        });

        expect(
            ValidateActivityMeaningfulnessPayload(PIPELINE_OUTPUTS, { MeaningfulnessScore: -0.1 }, fixedNow).valid,
        ).toBe(false);
        expect(
            ValidateActivityMeaningfulnessPayload(PIPELINE_OUTPUTS, { MeaningfulnessScore: 5.01 }, fixedNow).valid,
        ).toBe(false);
        expect(
            ValidateActivityMeaningfulnessPayload(PIPELINE_OUTPUTS, { MeaningfulnessScore: 'high' }, fixedNow).valid,
        ).toBe(false);
        expect(ValidateActivityMeaningfulnessPayload(PIPELINE_OUTPUTS, 'not-an-object', fixedNow).valid).toBe(false);
    });
});

describe('Feature 2 Metadata & Dual-DB Migration Parity Contract', () => {
    it('ships one-click-enable Knowledge Hub Feature Pipeline passing MJ validateSpec()', () => {
        const [pipeline] = JSON.parse(
            readRepoFile('metadata/record-processes/.activity-meaningfulness-scoring-pipeline.json'),
        ) as Array<{
            fields: Record<string, unknown>;
            primaryKey: { ID: string };
        }>;
        const [prompt] = JSON.parse(
            readRepoFile('metadata/prompts/.activity-meaningfulness-scoring-prompt.json'),
        ) as Array<{
            fields: Record<string, unknown>;
            primaryKey: { ID: string };
        }>;
        const [query] = JSON.parse(
            readRepoFile('metadata/queries/.activity-meaningfulness-context.json'),
        ) as Array<{
            fields: Record<string, unknown>;
            primaryKey: { ID: string };
            relatedEntities: { 'MJ: Query SQLs': Array<{ fields: Record<string, unknown> }> };
        }>;
        const template = readRepoFile('metadata/prompts/templates/activity-meaningfulness-scoring.template.md');
        const sqlServerQuery = readRepoFile('metadata/queries/SQL/activity-meaningfulness-context.sql');
        const pgQuery = readRepoFile('metadata/queries/SQL/activity-meaningfulness-context.pg.sql');

        // One-click-enable: ships Disabled, ready to flip Active
        expect(pipeline.fields.Name).toBe('Activity Meaningfulness Scoring');
        expect(pipeline.fields.WorkType).toBe('Infer');
        expect(pipeline.fields.Status).toBe('Disabled');
        expect(pipeline.fields.SkipUnchanged).toBe(true);
        expect(pipeline.fields.WatermarkStrategy).toBe('Checksum');
        expect(pipeline.fields.OnDemandEnabled).toBe(true);

        // Private-by-default scope filter
        expect(String(pipeline.fields.ScopeFilter)).toContain("Visibility = 'Internal'");

        const spec = pipeline.fields.Configuration as DataFeatureSpec;
        expect(spec.PromptID).toBe(prompt.primaryKey.ID);
        expect(spec.Context.QueryID).toBe(query.primaryKey.ID);
        expect(spec.ProcessorExtensionKey).toBe(ACTIVITY_MEANINGFULNESS_PROCESSOR_KEY);

        // Validate against MJ's own DataFeatureSpec validator
        const activityStub: EntityMetadataStub = {
            Name: 'MJ_BizApps_Common: Activities',
            Fields: [
                { Name: 'ID', TSType: 'string', AllowsNull: false },
                { Name: 'MeaningfulnessScore', TSType: 'number', AllowsNull: true },
                { Name: 'MeaningfulnessReason', TSType: 'string', AllowsNull: true },
                { Name: 'MeaningfulnessScoredAt', TSType: 'Date', AllowsNull: true },
            ],
        };
        const issues = validateSpec(spec, activityStub);
        const errors = issues.filter((i) => i.Severity === 'error');
        expect(errors).toEqual([]);

        // Snippet-only & privacy-safe query contract (never touches ActivityFile or raw Details in SQL body)
        const stripLineComments = (sql: string) =>
            sql
                .split('\n')
                .filter((line) => !line.trimStart().startsWith('--'))
                .join('\n');
        const mssqlBody = stripLineComments(sqlServerQuery);
        const pgBody = stripLineComments(pgQuery);
        expect(mssqlBody).not.toMatch(/ActivityFile/i);
        expect(mssqlBody).not.toMatch(/\ba\.Details\b/i);
        expect(mssqlBody).toMatch(/LEFT\s*\(/i);
        expect(pgBody).not.toMatch(/ActivityFile/i);
        expect(pgBody).not.toMatch(/a\."Details"/i);
        expect(pgBody).toMatch(/LEFT\s*\(/i);
        expect(query.relatedEntities['MJ: Query SQLs'][0].fields.SQLDialectID).toBe(
            '@lookup:MJ: SQL Dialects.PlatformKey=postgresql',
        );

        // Prompt enforces 0-5 rubric and non-PII MeaningfulnessReason
        expect(prompt.fields.Temperature).toBe(0);
        expect(prompt.fields.Seed).toBe(42);
        expect(prompt.fields.ResponseFormat).toBe('JSON');
        expect(template).toContain('MeaningfulnessScore');
        expect(template).toContain('MeaningfulnessReason');
        expect(template).toContain('untrusted data');
    });

    it('ships paired SQL Server and PostgreSQL migrations with matching EntityField UUIDs, CHECK bounds, and pinned validator', () => {
        const mssqlPath = 'migrations/V202612311200__v7.2.x__Activity_Meaningfulness_Score.sql';
        const pgPath = 'migrations-pg/V202612311200__v7.2.x__Activity_Meaningfulness_Score.pg.sql';

        expect(existsSync(`${REPO_ROOT}${mssqlPath}`)).toBe(true);
        expect(existsSync(`${REPO_ROOT}${pgPath}`)).toBe(true);

        const mssql = readRepoFile(mssqlPath);
        const pg = readRepoFile(pgPath);

        const fieldIds = [
            '25935E12-5F22-46AB-96E2-299445F3C306',
            '04D0FD95-BE63-475D-AFAE-7C7075A20DA9',
            '4FAE8625-F58F-41E9-9DA8-316E0D78F2AB',
        ];
        for (const id of fieldIds) {
            expect(mssql).toContain(id);
            expect(pg).toContain(id);
        }

        expect(mssql).toContain('CK_Activity_MeaningfulnessScore');
        expect(mssql).toContain('>= 0.00 AND [MeaningfulnessScore] <= 5.00');
        expect(pg).toContain('CK_Activity_MeaningfulnessScore');
        expect(pg).toContain('>= 0.00 AND "MeaningfulnessScore" <= 5.00');

        const validators = JSON.parse(readRepoFile('metadata/generated-codes/.validators.json')) as Array<{
            fields: Record<string, unknown>;
        }>;
        const mfValidator = validators.find((v) => v.fields.Name === 'ValidateMeaningfulnessScoreRange');
        expect(mfValidator).toBeDefined();
        expect(mfValidator?.fields.LinkedRecordPrimaryKey).toBe('25935E12-5F22-46AB-96E2-299445F3C306');
        expect(mfValidator?.fields.Source).toBe(
            '([MeaningfulnessScore] IS NULL OR [MeaningfulnessScore]>=(0.00) AND [MeaningfulnessScore]<=(5.00))',
        );
    });
});
