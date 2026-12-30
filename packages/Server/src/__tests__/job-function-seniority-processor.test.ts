import { describe, it, expect, vi, beforeEach } from 'vitest';
import { Metadata, UserInfo } from '@memberjunction/core';
import { MJGlobal } from '@memberjunction/global';
import { ConfidenceFloor, type DataFeatureOutput, type DataFeatureSpec, type ResolvedConstraint } from '@memberjunction/feature-pipelines';
import { InferProcessor } from '@memberjunction/feature-pipelines-engine';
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
});
