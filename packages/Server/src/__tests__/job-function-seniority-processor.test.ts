import { readFileSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { describe, it, expect, vi, beforeEach } from 'vitest';
import { Metadata, UserInfo } from '@memberjunction/core';
import { MJGlobal } from '@memberjunction/global';
import { ConfidenceFloor, type DataFeatureOutput, type DataFeatureSpec, type ResolvedConstraint } from '@memberjunction/feature-pipelines';
import { GoldenSetScorer, InferProcessor, type GoldenAnswer, type GoldenCase } from '@memberjunction/feature-pipelines-engine';
import type { RecordProcessorContext, RecordRef } from '@memberjunction/record-set-processor-base';
import {
    JobFunctionSeniorityInferProcessor,
    LoadJobFunctionSeniorityInferProcessor,
    ValidateJobFunctionSeniorityPayload,
    JOB_FUNCTION_SENIORITY_PROCESSOR_KEY,
    MIN_CLASSIFICATION_CONFIDENCE,
} from '../custom/job-function-seniority.processor.js';

const SALES_ID = '7E010001-A101-4B01-8C01-000000000005';
const OPS_ID = '7E010001-A101-4B01-8C01-000000000007';
const EXEC_ID = '7E010001-A101-4B01-8C01-000000000012';

const PEOPLE_OUTPUTS: DataFeatureOutput[] = [
    {
        Ref: '$.Functions',
        Name: 'JobFunctions',
        FeatureKind: 'categorical',
        ConfidenceRef: '$.Functions[0].Confidence',
        MinConfidence: 0.5,
        OnLowConfidence: 'null',
        Target: {
            Mode: 'child',
            EntityName: 'MJ_BizApps_Common: Person Job Functions',
            ParentField: 'PersonID',
            Map: { JobFunctionID: '$.JobFunctionID', Confidence: '$.Confidence', Sequence: '$.Sequence' },
            FanOutRef: 'Functions',
        },
    },
    {
        Ref: '$.SeniorityLevel',
        Name: 'SeniorityLevel',
        FeatureKind: 'categorical',
        ConfidenceRef: '$.SeniorityConfidence',
        MinConfidence: 0.5,
        OnLowConfidence: 'null',
        Target: {
            Mode: 'field',
            EntityFieldName: 'SeniorityLevelID',
            LookupMatchField: 'Name',
            OnLookupMiss: 'fail',
        },
    },
];

const RELATIONSHIP_OUTPUTS: DataFeatureOutput[] = [
    {
        Ref: '$.JobFunction',
        Name: 'JobFunction',
        FeatureKind: 'categorical',
        ConfidenceRef: '$.JobFunctionConfidence',
        MinConfidence: 0.5,
        OnLowConfidence: 'null',
        Target: {
            Mode: 'field',
            EntityFieldName: 'JobFunctionID',
            LookupMatchField: 'Name',
            OnLookupMiss: 'fail',
        },
    },
    {
        Ref: '$.SeniorityLevel',
        Name: 'SeniorityLevel',
        FeatureKind: 'categorical',
        ConfidenceRef: '$.SeniorityConfidence',
        MinConfidence: 0.5,
        OnLowConfidence: 'null',
        Target: {
            Mode: 'field',
            EntityFieldName: 'SeniorityLevelID',
            LookupMatchField: 'Name',
            OnLookupMiss: 'fail',
        },
    },
];

class ExposedProcessor extends JobFunctionSeniorityInferProcessor {
    public StubbedConstraints?: Map<string, ResolvedConstraint | null>;

    protected override async ResolveConstraints(
        ctx: RecordProcessorContext
    ): Promise<Map<string, ResolvedConstraint | null>> {
        if (this.StubbedConstraints) {
            return this.StubbedConstraints;
        }
        return super.ResolveConstraints(ctx);
    }

    public runValidateOutputs(
        outputs: DataFeatureOutput[],
        rawResult: unknown,
        record: RecordRef,
        ctx: RecordProcessorContext
    ): Promise<{ valid: boolean; payload?: unknown; errorMessage?: string; replacedOutputs?: string[] }> {
        return this.validateOutputs(outputs, rawResult, record, ctx);
    }
}

describe('JobFunctionSeniorityInferProcessor', () => {
    beforeEach(() => {
        vi.restoreAllMocks();
        LoadJobFunctionSeniorityInferProcessor();
    });

    it('registers with MJGlobal ClassFactory under JobFunctionSeniorityInferProcessor', () => {
        const spec: DataFeatureSpec = {
            Name: 'Job Function and Seniority Derivation',
            Description: 'test',
            PromptID: '19736B1D-923B-4BB7-AAE8-9A98D9B25C1E',
            ProcessorExtensionKey: JOB_FUNCTION_SENIORITY_PROCESSOR_KEY,
            Context: { Fields: ['CurrentJobTitle'], RecordAsUserMessage: true },
            Outputs: PEOPLE_OUTPUTS,
            Caching: { Cacheable: true, KeyFields: ['CurrentJobTitle'], Scope: 'pipeline' },
        };
        const instance = MJGlobal.Instance.ClassFactory.CreateInstance<InferProcessor>(
            InferProcessor,
            JOB_FUNCTION_SENIORITY_PROCESSOR_KEY,
            spec.PromptID,
            undefined,
            spec,
            null
        );
        expect(instance).toBeInstanceOf(JobFunctionSeniorityInferProcessor);
    });

    it('rejects duplicate JobFunctionID entries (case-insensitive) pre-cache (H2)', () => {
        const res = ValidateJobFunctionSeniorityPayload(PEOPLE_OUTPUTS, {
            SeniorityLevel: 'Vice President',
            SeniorityConfidence: 0.95,
            Functions: [
                { JobFunctionID: SALES_ID, Confidence: 0.9, Sequence: 1 },
                { JobFunctionID: SALES_ID.toLowerCase(), Confidence: 0.8, Sequence: 2 },
            ],
            Reasoning: 'duplicate function',
        });
        expect(res.valid).toBe(false);
        expect(res.errorMessage).toContain('Duplicate JobFunctionID');
    });

    it('rejects missing JobFunctionID, invalid Sequence, or out-of-range Confidence (H2)', () => {
        const missingId = ValidateJobFunctionSeniorityPayload(PEOPLE_OUTPUTS, {
            SeniorityLevel: 'Manager',
            SeniorityConfidence: 0.9,
            Functions: [{ Confidence: 0.9, Sequence: 1 }],
        });
        expect(missingId.valid).toBe(false);
        expect(missingId.errorMessage).toContain('missing a non-empty JobFunctionID');

        const badSeq = ValidateJobFunctionSeniorityPayload(PEOPLE_OUTPUTS, {
            SeniorityLevel: 'Manager',
            SeniorityConfidence: 0.9,
            Functions: [{ JobFunctionID: OPS_ID, Confidence: 0.9, Sequence: 0 }],
        });
        expect(badSeq.valid).toBe(false);
        expect(badSeq.errorMessage).toContain('Sequence');

        const badConf = ValidateJobFunctionSeniorityPayload(PEOPLE_OUTPUTS, {
            SeniorityLevel: 'Manager',
            SeniorityConfidence: 0.9,
            Functions: [{ JobFunctionID: OPS_ID, Confidence: 1.5, Sequence: 1 }],
        });
        expect(badConf.valid).toBe(false);
        expect(badConf.errorMessage).toContain('Confidence');
    });

    it('orders Functions by Sequence ASC so Functions[0] matches primary and prunes sub-floor secondaries (M4)', () => {
        const res = ValidateJobFunctionSeniorityPayload(PEOPLE_OUTPUTS, {
            SeniorityLevel: 'C-Level',
            SeniorityConfidence: 0.95,
            Functions: [
                { JobFunctionID: OPS_ID, Confidence: 0.72, Sequence: 2 },
                { JobFunctionID: SALES_ID, Confidence: 0.25, Sequence: 3 },
                { JobFunctionID: EXEC_ID, Confidence: 0.94, Sequence: 1 },
            ],
            Reasoning: 'ordered',
        });
        expect(res.valid).toBe(true);
        expect(res.payload?.['Functions']).toEqual([
            { JobFunctionID: EXEC_ID, Confidence: 0.94, Sequence: 1 },
            { JobFunctionID: OPS_ID, Confidence: 0.72, Sequence: 2 },
        ]);
    });

    it('withholds low-confidence primary JobFunctions via MinConfidence and skips child reconciliation so derived rows are not deleted (M4)', () => {
        const res = ValidateJobFunctionSeniorityPayload(PEOPLE_OUTPUTS, {
            SeniorityLevel: 'Vice President',
            SeniorityConfidence: 0.92,
            Functions: [{ JobFunctionID: SALES_ID, Confidence: 0.01, Sequence: 1 }],
            Reasoning: 'uncertain function',
        });
        expect(res.valid).toBe(true);

        const below = ConfidenceFloor.FindBelow(PEOPLE_OUTPUTS, {
            JobFunctions: 0.01,
            SeniorityLevel: 0.92,
        });
        expect(below.map((b) => b.OutputName)).toEqual(['JobFunctions']);

        const spec: DataFeatureSpec = {
            Name: 'People',
            Description: 'test',
            PromptID: '19736B1D-923B-4BB7-AAE8-9A98D9B25C1E',
            ProcessorExtensionKey: JOB_FUNCTION_SENIORITY_PROCESSOR_KEY,
            Context: { Fields: ['CurrentJobTitle'], RecordAsUserMessage: true },
            Outputs: PEOPLE_OUTPUTS,
            Caching: { Cacheable: true, KeyFields: ['CurrentJobTitle'], Scope: 'pipeline' },
        };
        const proc = new ExposedProcessor(spec.PromptID, undefined, spec, null);
        const withheld = proc.WithheldWriteBackTargets({
            Status: 'Succeeded',
            BelowConfidenceOutputs: ['JobFunctions'],
            ResultPayload: { _belowConfidence: ['JobFunctions'] },
        });
        expect(withheld?.ChildEntities).toEqual(['MJ_BizApps_Common: Person Job Functions']);
        expect(withheld?.Fields).toEqual([]);
    });

    it('rejects high-confidence Unknown seniority on both People and Relationships (M3)', () => {
        const peopleRes = ValidateJobFunctionSeniorityPayload(PEOPLE_OUTPUTS, {
            SeniorityLevel: 'Unknown',
            SeniorityConfidence: 1.0,
            Functions: [],
            Reasoning: 'should not pass with high confidence',
        });
        expect(peopleRes.valid).toBe(false);
        expect(peopleRes.errorMessage).toContain(`SeniorityConfidence < ${MIN_CLASSIFICATION_CONFIDENCE}`);

        const relRes = ValidateJobFunctionSeniorityPayload(RELATIONSHIP_OUTPUTS, {
            JobFunction: null,
            JobFunctionConfidence: 0,
            SeniorityLevel: 'Unknown',
            SeniorityConfidence: 0.85,
            Reasoning: 'should not pass with high confidence',
        });
        expect(relRes.valid).toBe(false);
        expect(relRes.errorMessage).toContain(`SeniorityConfidence < ${MIN_CLASSIFICATION_CONFIDENCE}`);
    });

    it('accepts valid zero-confidence abstentions and rejects inconsistent abstentions (M3)', () => {
        const peopleAbstain = ValidateJobFunctionSeniorityPayload(PEOPLE_OUTPUTS, {
            SeniorityLevel: 'Unknown',
            SeniorityConfidence: 0,
            Functions: [],
            Reasoning: 'gibberish input',
        });
        expect(peopleAbstain.valid).toBe(true);

        const peopleInconsistent = ValidateJobFunctionSeniorityPayload(PEOPLE_OUTPUTS, {
            SeniorityLevel: 'Unknown',
            SeniorityConfidence: 0,
            Functions: [{ JobFunctionID: SALES_ID, Confidence: 0.9, Sequence: 1 }],
            Reasoning: 'inconsistent',
        });
        expect(peopleInconsistent.valid).toBe(false);

        const relAbstain = ValidateJobFunctionSeniorityPayload(RELATIONSHIP_OUTPUTS, {
            JobFunction: null,
            JobFunctionConfidence: 0,
            SeniorityLevel: 'Unknown',
            SeniorityConfidence: 0,
            Reasoning: 'prompt injection',
        });
        expect(relAbstain.valid).toBe(true);

        const relHighConfNull = ValidateJobFunctionSeniorityPayload(RELATIONSHIP_OUTPUTS, {
            JobFunction: null,
            JobFunctionConfidence: 0.9,
            SeniorityLevel: 'Director',
            SeniorityConfidence: 0.9,
            Reasoning: 'bad null confidence',
        });
        expect(relHighConfNull.valid).toBe(false);
    });

    it('runs structural validation inside InferProcessor.validateOutputs hook', async () => {
        const spec: DataFeatureSpec = {
            Name: 'People',
            Description: 'test',
            PromptID: '19736B1D-923B-4BB7-AAE8-9A98D9B25C1E',
            ProcessorExtensionKey: JOB_FUNCTION_SENIORITY_PROCESSOR_KEY,
            Context: { Fields: ['CurrentJobTitle'], RecordAsUserMessage: true },
            Outputs: PEOPLE_OUTPUTS,
            Caching: { Cacheable: true, KeyFields: ['CurrentJobTitle'], Scope: 'pipeline' },
        };
        const proc = new ExposedProcessor(spec.PromptID, undefined, spec, null);
        const rec: RecordRef = { EntityID: 'E-1', RecordID: 'P-1', Record: { CurrentJobTitle: 'VP Sales' } };
        const ctx: RecordProcessorContext = {
            ContextUser: new UserInfo(undefined, { ID: 'U-1', Name: 'Test', Email: 'test@example.com' }),
            Provider: Metadata.Provider,
            RecordProcessID: 'RP-1',
            EntityID: 'E-1',
        };

        const duplicateOutcome = await proc.runValidateOutputs(
            PEOPLE_OUTPUTS,
            {
                SeniorityLevel: 'Vice President',
                SeniorityConfidence: 0.95,
                Functions: [
                    { JobFunctionID: SALES_ID, Confidence: 0.9, Sequence: 1 },
                    { JobFunctionID: SALES_ID, Confidence: 0.85, Sequence: 2 },
                ],
            },
            rec,
            ctx
        );
        expect(duplicateOutcome.valid).toBe(false);
        expect(duplicateOutcome.errorMessage).toContain('Duplicate JobFunctionID');
    });

    it('rejects null, undefined, or empty SeniorityLevel on both People and Relationships (M1)', () => {
        for (const badSeniority of [null, undefined, '', '   ']) {
            const peopleRes = ValidateJobFunctionSeniorityPayload(PEOPLE_OUTPUTS, {
                SeniorityLevel: badSeniority,
                SeniorityConfidence: 0.99,
                Functions: [],
                Reasoning: 'missing seniority',
            });
            expect(peopleRes.valid).toBe(false);
            expect(peopleRes.errorMessage).toContain('SeniorityLevel must be a non-empty string');

            const relRes = ValidateJobFunctionSeniorityPayload(RELATIONSHIP_OUTPUTS, {
                JobFunction: null,
                JobFunctionConfidence: 0,
                SeniorityLevel: badSeniority,
                SeniorityConfidence: 0.99,
                Reasoning: 'missing seniority',
            });
            expect(relRes.valid).toBe(false);
            expect(relRes.errorMessage).toContain('SeniorityLevel must be a non-empty string');
        }
    });

    it('fails closed when a lookup constraint resolves zero active allowed values (M2)', async () => {
        const constrainedOutputs: DataFeatureOutput[] = [
            {
                ...PEOPLE_OUTPUTS[0],
                Constraint: {
                    Type: 'lookup',
                    Entity: 'MJ_BizApps_Common: Job Functions',
                    MatchField: 'ID',
                    Filter: "Status='Active'",
                    ItemRef: '$.JobFunctionID',
                    OnViolation: 'fail',
                },
            },
            {
                ...PEOPLE_OUTPUTS[1],
                Constraint: {
                    Type: 'lookup',
                    Entity: 'MJ_BizApps_Common: Seniority Levels',
                    MatchField: 'Name',
                    Filter: "Status='Active'",
                    OnViolation: 'fail',
                },
            },
        ];
        const spec: DataFeatureSpec = {
            Name: 'People',
            Description: 'test',
            PromptID: '19736B1D-923B-4BB7-AAE8-9A98D9B25C1E',
            ProcessorExtensionKey: JOB_FUNCTION_SENIORITY_PROCESSOR_KEY,
            Context: { Fields: ['CurrentJobTitle'], RecordAsUserMessage: true },
            Outputs: constrainedOutputs,
            Caching: { Cacheable: true, KeyFields: ['CurrentJobTitle'], Scope: 'pipeline' },
        };
        const proc = new ExposedProcessor(spec.PromptID, undefined, spec, null);
        proc.StubbedConstraints = new Map<string, ResolvedConstraint | null>([
            ['JobFunctions', { Type: 'lookup', OnViolation: 'fail', AllowedValues: [] }],
            ['SeniorityLevel', { Type: 'lookup', OnViolation: 'fail', AllowedValues: ['Director'] }],
        ]);
        const rec: RecordRef = { EntityID: 'E-1', RecordID: 'P-1', Record: { CurrentJobTitle: 'Director of Ops' } };
        const ctx: RecordProcessorContext = {
            ContextUser: new UserInfo(undefined, { ID: 'U-1', Name: 'Test', Email: 'test@example.com' }),
            Provider: Metadata.Provider,
            RecordProcessID: 'RP-1',
            EntityID: 'E-1',
        };

        const outcome = await proc.runValidateOutputs(
            constrainedOutputs,
            {
                SeniorityLevel: 'Director',
                SeniorityConfidence: 0.9,
                Functions: [{ JobFunctionID: 'not-an-id', Confidence: 0.9, Sequence: 1 }],
            },
            rec,
            ctx
        );
        expect(outcome.valid).toBe(false);
        expect(outcome.errorMessage).toContain("Lookup constraint for 'JobFunctions' resolved no active allowed values");
    });

    it('validates IsTopExecutive strict boolean, confidence bounds, abstention invariant, and seniority compatibility', () => {
        const relationshipWithTopExec: DataFeatureOutput[] = [
            ...RELATIONSHIP_OUTPUTS,
            {
                Ref: '$.IsTopExecutive',
                Name: 'IsTopExecutive',
                FeatureKind: 'categorical',
                ConfidenceRef: '$.IsTopExecutiveConfidence',
                MinConfidence: 0.5,
                OnLowConfidence: 'null',
                Target: {
                    Mode: 'field',
                    EntityFieldName: 'IsTopExecutive',
                },
            },
        ];

        // Valid top executive (CEO / Executive Director)
        const validCeo = ValidateJobFunctionSeniorityPayload(relationshipWithTopExec, {
            JobFunction: 'Executive',
            JobFunctionConfidence: 0.98,
            SeniorityLevel: 'C-Level',
            SeniorityConfidence: 0.98,
            IsTopExecutive: true,
            IsTopExecutiveConfidence: 0.97,
            Reasoning: 'Organization chief executive.',
        });
        expect(validCeo.valid).toBe(true);
        expect(validCeo.payload?.['IsTopExecutive']).toBe(true);

        // Valid non-top-executive C-suite direct report (CFO)
        const validCfo = ValidateJobFunctionSeniorityPayload(relationshipWithTopExec, {
            JobFunction: 'Finance',
            JobFunctionConfidence: 0.95,
            SeniorityLevel: 'C-Level',
            SeniorityConfidence: 0.96,
            IsTopExecutive: false,
            IsTopExecutiveConfidence: 0.95,
            Reasoning: 'C-suite direct report, not top staff executive.',
        });
        expect(validCfo.valid).toBe(true);
        expect(validCfo.payload?.['IsTopExecutive']).toBe(false);

        // Rejects stringified boolean "true"
        const stringBool = ValidateJobFunctionSeniorityPayload(relationshipWithTopExec, {
            JobFunction: 'Executive',
            JobFunctionConfidence: 0.95,
            SeniorityLevel: 'C-Level',
            SeniorityConfidence: 0.95,
            IsTopExecutive: 'true',
            IsTopExecutiveConfidence: 0.95,
        });
        expect(stringBool.valid).toBe(false);
        expect(stringBool.errorMessage).toContain('strict boolean');

        // Rejects missing / out-of-range IsTopExecutiveConfidence
        const badConf = ValidateJobFunctionSeniorityPayload(relationshipWithTopExec, {
            JobFunction: 'Executive',
            JobFunctionConfidence: 0.95,
            SeniorityLevel: 'C-Level',
            SeniorityConfidence: 0.95,
            IsTopExecutive: true,
            IsTopExecutiveConfidence: 1.5,
        });
        expect(badConf.valid).toBe(false);
        expect(badConf.errorMessage).toContain('IsTopExecutiveConfidence');

        // Rejects IsTopExecutive=true on Unknown abstention
        const badAbstainTrue = ValidateJobFunctionSeniorityPayload(relationshipWithTopExec, {
            JobFunction: null,
            JobFunctionConfidence: 0,
            SeniorityLevel: 'Unknown',
            SeniorityConfidence: 0,
            IsTopExecutive: true,
            IsTopExecutiveConfidence: 0,
        });
        expect(badAbstainTrue.valid).toBe(false);
        expect(badAbstainTrue.errorMessage).toContain('IsTopExecutive as false');

        // Rejects high-confidence IsTopExecutive on Unknown abstention
        const badAbstainConf = ValidateJobFunctionSeniorityPayload(relationshipWithTopExec, {
            JobFunction: null,
            JobFunctionConfidence: 0,
            SeniorityLevel: 'Unknown',
            SeniorityConfidence: 0,
            IsTopExecutive: false,
            IsTopExecutiveConfidence: 0.9,
        });
        expect(badAbstainConf.valid).toBe(false);
        expect(badAbstainConf.errorMessage).toContain(`IsTopExecutiveConfidence < ${MIN_CLASSIFICATION_CONFIDENCE}`);

        // Accepts valid abstention with IsTopExecutive: false, confidence: 0
        const validAbstain = ValidateJobFunctionSeniorityPayload(relationshipWithTopExec, {
            JobFunction: null,
            JobFunctionConfidence: 0,
            SeniorityLevel: 'Unknown',
            SeniorityConfidence: 0,
            IsTopExecutive: false,
            IsTopExecutiveConfidence: 0,
        });
        expect(validAbstain.valid).toBe(true);

        // Rejects IsTopExecutive=true for Board Member or Individual Contributor
        const boardTopExec = ValidateJobFunctionSeniorityPayload(relationshipWithTopExec, {
            JobFunction: 'Executive',
            JobFunctionConfidence: 0.9,
            SeniorityLevel: 'Board Member',
            SeniorityConfidence: 0.95,
            IsTopExecutive: true,
            IsTopExecutiveConfidence: 0.85,
        });
        expect(boardTopExec.valid).toBe(false);
        expect(boardTopExec.errorMessage).toContain('compatible SeniorityLevel');

        // Rejects IsTopExecutive=true when JobFunction is null or low-confidence SeniorityLevel (M12)
        const nullFnTopExec = ValidateJobFunctionSeniorityPayload(relationshipWithTopExec, {
            JobFunction: null,
            JobFunctionConfidence: 0,
            SeniorityLevel: 'C-Level',
            SeniorityConfidence: 0.2,
            IsTopExecutive: true,
            IsTopExecutiveConfidence: 0.9,
        });
        expect(nullFnTopExec.valid).toBe(false);
        expect(nullFnTopExec.errorMessage).toContain('compatible SeniorityLevel');

        const nullFnHighSeniority = ValidateJobFunctionSeniorityPayload(relationshipWithTopExec, {
            JobFunction: null,
            JobFunctionConfidence: 0,
            SeniorityLevel: 'C-Level',
            SeniorityConfidence: 0.9,
            IsTopExecutive: true,
            IsTopExecutiveConfidence: 0.9,
        });
        expect(nullFnHighSeniority.valid).toBe(false);
        expect(nullFnHighSeniority.errorMessage).toContain("JobFunction 'Executive'");

        // Rejects functional non-Executive VP with IsTopExecutive=true (M12)
        const financeVpTopExec = ValidateJobFunctionSeniorityPayload(relationshipWithTopExec, {
            JobFunction: 'Finance',
            JobFunctionConfidence: 0.92,
            SeniorityLevel: 'Vice President',
            SeniorityConfidence: 0.92,
            IsTopExecutive: true,
            IsTopExecutiveConfidence: 0.9,
        });
        expect(financeVpTopExec.valid).toBe(false);
        expect(financeVpTopExec.errorMessage).toContain("JobFunction 'Executive'");

        // Accepts Executive Director (Director seniority) and designated Chief Staff EVP (Vice President seniority)
        const execDirValid = ValidateJobFunctionSeniorityPayload(relationshipWithTopExec, {
            JobFunction: 'Executive',
            JobFunctionConfidence: 0.95,
            SeniorityLevel: 'Director',
            SeniorityConfidence: 0.85,
            IsTopExecutive: true,
            IsTopExecutiveConfidence: 0.96,
        });
        expect(execDirValid.valid).toBe(true);

        const chiefStaffEvpValid = ValidateJobFunctionSeniorityPayload(relationshipWithTopExec, {
            JobFunction: 'Executive',
            JobFunctionConfidence: 0.95,
            SeniorityLevel: 'Vice President',
            SeniorityConfidence: 0.88,
            IsTopExecutive: true,
            IsTopExecutiveConfidence: 0.94,
        });
        expect(chiefStaffEvpValid.valid).toBe(true);
    });

    it('scores the real Relationship golden-set fixture with MJ GoldenSetScorer without runtime errors (H1)', () => {
        const fixturePath = path.resolve(
            path.dirname(fileURLToPath(import.meta.url)),
            '../../../../metadata/tests/golden/relationship-job-title-golden-set.json',
        );
        const parsed = JSON.parse(readFileSync(fixturePath, 'utf8')) as { Cases: GoldenCase[] };
        expect(parsed.Cases.length).toBe(68);

        const idealAnswers: GoldenAnswer[] = parsed.Cases.map((c) => {
            const abstains = new Set(c.ExpectAbstain ?? []);
            const values: Record<string, string | null> = {};
            const withheld: string[] = [];
            for (const [outName, expectedLabels] of Object.entries(c.Expected)) {
                if (abstains.has(outName)) {
                    values[outName] = null;
                    withheld.push(outName);
                } else {
                    values[outName] = expectedLabels[0] ?? null;
                }
            }
            return withheld.length > 0
                ? { CaseID: c.ID, Values: values, Withheld: withheld }
                : { CaseID: c.ID, Values: values };
        });

        const score = GoldenSetScorer.Score(parsed.Cases, idealAnswers, 'accuracy');
        expect(score.Value).toBe(1);
        expect(score.MeasuredValue).toBe(1);
        expect(score.RequiredFailures).toEqual([]);
        expect(score.PerOutput['IsTopExecutive']?.Value).toBe(1);
        expect(score.PerOutput['IsTopExecutive']?.N).toBe(68);
    });

    it('validates OrganizationJobPosting IsExecutiveRole and IsTopExecutiveRole invariants', () => {
        const jobPostingOutputs: DataFeatureOutput[] = [
            ...RELATIONSHIP_OUTPUTS,
            {
                Ref: '$.IsExecutiveRole',
                Name: 'IsExecutiveRole',
                FeatureKind: 'categorical',
                ConfidenceRef: '$.IsExecutiveRoleConfidence',
                MinConfidence: 0.5,
                OnLowConfidence: 'null',
                Target: { Mode: 'field', EntityFieldName: 'IsExecutiveRole' },
            },
            {
                Ref: '$.IsTopExecutiveRole',
                Name: 'IsTopExecutiveRole',
                FeatureKind: 'categorical',
                ConfidenceRef: '$.IsTopExecutiveRoleConfidence',
                MinConfidence: 0.5,
                OnLowConfidence: 'null',
                Target: { Mode: 'field', EntityFieldName: 'IsTopExecutiveRole' },
            },
        ];

        expect(
            ValidateJobFunctionSeniorityPayload(jobPostingOutputs, {
                JobFunction: 'Executive',
                JobFunctionConfidence: 0.96,
                SeniorityLevel: 'C-Level',
                SeniorityConfidence: 0.97,
                IsExecutiveRole: true,
                IsExecutiveRoleConfidence: 0.98,
                IsTopExecutiveRole: true,
                IsTopExecutiveRoleConfidence: 0.95,
            }).valid,
        ).toBe(true);

        // Confident IsTopExecutiveRole=true with IsExecutiveRole=false must be rejected
        const inconsistent = ValidateJobFunctionSeniorityPayload(jobPostingOutputs, {
            JobFunction: 'Executive',
            JobFunctionConfidence: 0.96,
            SeniorityLevel: 'C-Level',
            SeniorityConfidence: 0.97,
            IsExecutiveRole: false,
            IsExecutiveRoleConfidence: 0.9,
            IsTopExecutiveRole: true,
            IsTopExecutiveRoleConfidence: 0.95,
        });
        expect(inconsistent.valid).toBe(false);
        expect(inconsistent.errorMessage).toContain('IsExecutiveRole=true');

        // Unknown abstention must have IsExecutiveRole=false and low confidence
        const badAbstain = ValidateJobFunctionSeniorityPayload(jobPostingOutputs, {
            JobFunction: null,
            JobFunctionConfidence: 0,
            SeniorityLevel: 'Unknown',
            SeniorityConfidence: 0,
            IsExecutiveRole: true,
            IsExecutiveRoleConfidence: 0.2,
            IsTopExecutiveRole: false,
            IsTopExecutiveRoleConfidence: 0,
        });
        expect(badAbstain.valid).toBe(false);
    });
});
