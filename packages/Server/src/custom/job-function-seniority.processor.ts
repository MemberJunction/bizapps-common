/**
 * @fileoverview Pre-cache structural validator and canonicalizer for the BizApps Common
 * Job Function and Seniority Feature Pipelines (People and Relationships).
 *
 * Registered via `ProcessorExtensionKey: "JobFunctionSeniorityInferProcessor"`, this
 * `InferProcessor` subclass runs inside `validateOutputs` — after MJ's database lookup
 * constraint checks and BEFORE confidence-floor evaluation, Dedup Cache storage, golden-set
 * scoring, and write-back reconciliation:
 *  1. Rejects malformed `Functions` arrays (non-arrays, non-object items, missing/empty
 *     `JobFunctionID`, duplicate normalized `JobFunctionID`s, non-positive/non-integer
 *     `Sequence`, or out-of-range/non-finite `Confidence`).
 *  2. Sorts `Functions` deterministically by `Sequence ASC` (tie-broken by normalized
 *     `JobFunctionID`) so `$.Functions[0].Confidence` always refers to the primary item,
 *     then prunes secondary items below `MIN_CLASSIFICATION_CONFIDENCE` when the primary
 *     item meets the floor (re-indexing `Sequence` 1..N).
 *  3. Enforces the abstention invariant: `"Unknown"` seniority requires
 *     `SeniorityConfidence < MIN_CLASSIFICATION_CONFIDENCE` and empty `Functions` (People)
 *     or `JobFunction: null` (Relationships), preventing high-confidence `"Unknown"` from
 *     persisting or earning unearned golden-set abstention credit.
 *  4. Enforces finite `[0, 1]` confidences and null-abstention consistency on Relationships.
 */

import { NormalizeUUID, RegisterClass, UUIDSet } from '@memberjunction/global';
import type { DataFeatureOutput } from '@memberjunction/feature-pipelines';
import { InferProcessor } from '@memberjunction/feature-pipelines-engine';
import type { RecordProcessorContext, RecordRef } from '@memberjunction/record-set-processor-base';

/** Registered ClassFactory key referenced by `DataFeatureSpec.ProcessorExtensionKey`. */
export const JOB_FUNCTION_SENIORITY_PROCESSOR_KEY = 'JobFunctionSeniorityInferProcessor';

/** Confidence threshold aligned with `MinConfidence: 0.5` on both Feature Pipelines. */
export const MIN_CLASSIFICATION_CONFIDENCE = 0.5;

/** Canonical seniority label reserved exclusively for abstentions. */
const UNKNOWN_SENIORITY_NORMALIZED = 'unknown';

/** Canonical job function required for a confident `IsTopExecutive: true` staff leadership classification. */
const TOP_EXECUTIVE_JOB_FUNCTION_NORMALIZED = 'executive';

/** Seniority levels incompatible with a confident `IsTopExecutive: true` staff leadership classification. */
const NON_TOP_EXECUTIVE_SENIORITY_LEVELS = new Set([
    'unknown',
    'board member',
    'individual contributor',
    'team lead',
    'manager',
]);

/** One validated child entry in a People pipeline `Functions` output array. */
export interface ValidatedJobFunctionItem {
    JobFunctionID: string;
    Confidence: number;
    Sequence: number;
}

/** Validation outcome returned by {@link ValidateJobFunctionSeniorityPayload}. */
export interface JobFunctionSeniorityValidationOutcome {
    valid: boolean;
    payload?: Record<string, unknown>;
    errorMessage?: string;
}

function isPlainObject(value: unknown): value is Record<string, unknown> {
    return typeof value === 'object' && value !== null && !Array.isArray(value);
}

function isValidConfidence(value: unknown): value is number {
    return typeof value === 'number' && Number.isFinite(value) && value >= 0 && value <= 1;
}

function isUnknownSeniority(value: unknown): boolean {
    return typeof value === 'string' && value.trim().toLowerCase() === UNKNOWN_SENIORITY_NORMALIZED;
}

function validateAndNormalizeFunctions(
    rawFunctions: unknown
): { valid: true; items: ValidatedJobFunctionItem[] } | { valid: false; errorMessage: string } {
    if (!Array.isArray(rawFunctions)) {
        return { valid: false, errorMessage: 'JobFunctions output must be an array.' };
    }

    const seenIds = new UUIDSet();
    const parsed: ValidatedJobFunctionItem[] = [];

    for (let i = 0; i < rawFunctions.length; i++) {
        const entry: unknown = rawFunctions[i];
        if (!isPlainObject(entry)) {
            return { valid: false, errorMessage: `Functions[${i}] must be an object with JobFunctionID, Confidence, and Sequence.` };
        }

        const rawId = entry['JobFunctionID'];
        if (typeof rawId !== 'string' || rawId.trim().length === 0) {
            return { valid: false, errorMessage: `Functions[${i}] is missing a non-empty JobFunctionID.` };
        }
        const jobFunctionId = rawId.trim();
        if (seenIds.Has(jobFunctionId)) {
            return { valid: false, errorMessage: `Duplicate JobFunctionID '${jobFunctionId}' in Functions output.` };
        }
        seenIds.Add(jobFunctionId);

        const rawConfidence = entry['Confidence'];
        if (!isValidConfidence(rawConfidence)) {
            return { valid: false, errorMessage: `Functions[${i}].Confidence must be a finite number between 0 and 1.` };
        }

        const rawSequence = entry['Sequence'];
        if (typeof rawSequence !== 'number' || !Number.isInteger(rawSequence) || rawSequence < 1) {
            return { valid: false, errorMessage: `Functions[${i}].Sequence must be a positive integer starting at 1.` };
        }

        parsed.push({
            JobFunctionID: jobFunctionId,
            Confidence: rawConfidence,
            Sequence: rawSequence,
        });
    }

    // Order deterministically by Sequence ASC (tie-broken by normalized ID) so Functions[0] is always primary.
    parsed.sort((a, b) => {
        if (a.Sequence !== b.Sequence) {
            return a.Sequence - b.Sequence;
        }
        return NormalizeUUID(a.JobFunctionID).localeCompare(NormalizeUUID(b.JobFunctionID));
    });

    // If the primary item meets the confidence floor, filter out sub-floor secondary items and re-index 1..N.
    // If the primary item itself is below the floor, keep it at index 0 so MJ's ConfidenceFloor withholds JobFunctions.
    if (parsed.length > 0 && parsed[0].Confidence >= MIN_CLASSIFICATION_CONFIDENCE) {
        const kept = parsed
            .filter((item) => item.Confidence >= MIN_CLASSIFICATION_CONFIDENCE)
            .map((item, idx) => ({ ...item, Sequence: idx + 1 }));
        return { valid: true, items: kept };
    }

    return { valid: true, items: parsed };
}

/**
 * Pure structural validator and canonicalizer shared by both People (`JobFunctions` + `SeniorityLevel`)
 * and Relationships (`JobFunction` + `SeniorityLevel`) pipelines.
 */
export function ValidateJobFunctionSeniorityPayload(
    outputs: ReadonlyArray<DataFeatureOutput>,
    payload: unknown
): JobFunctionSeniorityValidationOutcome {
    if (!isPlainObject(payload)) {
        return { valid: false, errorMessage: 'Classifier payload must be a JSON object.' };
    }

    const outputNames = new Set(outputs.map((o) => o.Name));
    const hasPeopleFunctions = outputNames.has('JobFunctions');
    const hasRelationshipFunction = outputNames.has('JobFunction');
    const hasSeniority = outputNames.has('SeniorityLevel');
    const hasIsTopExecutive = outputNames.has('IsTopExecutive');
    const hasIsTopExecutiveRole = outputNames.has('IsTopExecutiveRole');
    const hasIsExecutiveRole = outputNames.has('IsExecutiveRole');

    const normalized: Record<string, unknown> = { ...payload };

    if (hasSeniority) {
        const rawSeniority = normalized['SeniorityLevel'];
        if (typeof rawSeniority !== 'string' || rawSeniority.trim().length === 0) {
            return {
                valid: false,
                errorMessage: 'SeniorityLevel must be a non-empty string.',
            };
        }
        const seniority = rawSeniority.trim();
        normalized['SeniorityLevel'] = seniority;

        const seniorityConfidence = normalized['SeniorityConfidence'];
        if (!isValidConfidence(seniorityConfidence)) {
            return {
                valid: false,
                errorMessage: 'SeniorityConfidence must be a finite number between 0 and 1.',
            };
        }
        if (isUnknownSeniority(seniority) && seniorityConfidence >= MIN_CLASSIFICATION_CONFIDENCE) {
            return {
                valid: false,
                errorMessage: `SeniorityLevel 'Unknown' is reserved for abstentions and requires SeniorityConfidence < ${MIN_CLASSIFICATION_CONFIDENCE}.`,
            };
        }
    }

    if (hasPeopleFunctions) {
        const fnCheck = validateAndNormalizeFunctions(normalized['Functions']);
        if (!fnCheck.valid) {
            return fnCheck;
        }
        if (hasSeniority && isUnknownSeniority(normalized['SeniorityLevel']) && fnCheck.items.length > 0) {
            return {
                valid: false,
                errorMessage: "Abstention with SeniorityLevel 'Unknown' must return an empty Functions array.",
            };
        }
        normalized['Functions'] = fnCheck.items;
    }

    if (hasRelationshipFunction) {
        const jobFunction = normalized['JobFunction'];
        const jobFunctionConfidence = normalized['JobFunctionConfidence'];
        if (!isValidConfidence(jobFunctionConfidence)) {
            return {
                valid: false,
                errorMessage: 'JobFunctionConfidence must be a finite number between 0 and 1.',
            };
        }
        const isNullFunction = jobFunction === null || jobFunction === undefined;
        if (isNullFunction && jobFunctionConfidence >= MIN_CLASSIFICATION_CONFIDENCE) {
            return {
                valid: false,
                errorMessage: `Null JobFunction abstention requires JobFunctionConfidence < ${MIN_CLASSIFICATION_CONFIDENCE}.`,
            };
        }
        if (hasSeniority && isUnknownSeniority(normalized['SeniorityLevel']) && !isNullFunction) {
            return {
                valid: false,
                errorMessage: "Abstention with SeniorityLevel 'Unknown' must return JobFunction as null.",
            };
        }
    }

    const topExecFieldNames: string[] = [];
    if (hasIsTopExecutive) {
        topExecFieldNames.push('IsTopExecutive');
    }
    if (hasIsTopExecutiveRole) {
        topExecFieldNames.push('IsTopExecutiveRole');
    }

    if (hasIsExecutiveRole) {
        const isExecRole = normalized['IsExecutiveRole'];
        if (typeof isExecRole !== 'boolean') {
            return {
                valid: false,
                errorMessage: 'IsExecutiveRole must be a strict boolean (true or false).',
            };
        }
        const isExecRoleConfidence = normalized['IsExecutiveRoleConfidence'];
        if (!isValidConfidence(isExecRoleConfidence)) {
            return {
                valid: false,
                errorMessage: 'IsExecutiveRoleConfidence must be a finite number between 0 and 1.',
            };
        }
        if (hasSeniority && isUnknownSeniority(normalized['SeniorityLevel'])) {
            if (isExecRole) {
                return {
                    valid: false,
                    errorMessage: "Abstention with SeniorityLevel 'Unknown' must return IsExecutiveRole as false.",
                };
            }
            if (isExecRoleConfidence >= MIN_CLASSIFICATION_CONFIDENCE) {
                return {
                    valid: false,
                    errorMessage: `Abstention with SeniorityLevel 'Unknown' requires IsExecutiveRoleConfidence < ${MIN_CLASSIFICATION_CONFIDENCE}.`,
                };
            }
        }
    }

    for (const topExecFieldName of topExecFieldNames) {
        const topExecConfFieldName = `${topExecFieldName}Confidence`;
        const isTopExecutive = normalized[topExecFieldName];
        if (typeof isTopExecutive !== 'boolean') {
            return {
                valid: false,
                errorMessage: `${topExecFieldName} must be a strict boolean (true or false).`,
            };
        }
        const isTopExecutiveConfidence = normalized[topExecConfFieldName];
        if (!isValidConfidence(isTopExecutiveConfidence)) {
            return {
                valid: false,
                errorMessage: `${topExecConfFieldName} must be a finite number between 0 and 1.`,
            };
        }
        if (hasSeniority && isUnknownSeniority(normalized['SeniorityLevel'])) {
            if (isTopExecutive) {
                return {
                    valid: false,
                    errorMessage: `Abstention with SeniorityLevel 'Unknown' must return ${topExecFieldName} as false.`,
                };
            }
            if (isTopExecutiveConfidence >= MIN_CLASSIFICATION_CONFIDENCE) {
                return {
                    valid: false,
                    errorMessage: `Abstention with SeniorityLevel 'Unknown' requires ${topExecConfFieldName} < ${MIN_CLASSIFICATION_CONFIDENCE}.`,
                };
            }
        }
        if (isTopExecutive && isTopExecutiveConfidence >= MIN_CLASSIFICATION_CONFIDENCE) {
            if (hasSeniority) {
                const seniorityStr =
                    typeof normalized['SeniorityLevel'] === 'string' ? normalized['SeniorityLevel'] : '';
                const seniorityConf = normalized['SeniorityConfidence'];
                if (
                    NON_TOP_EXECUTIVE_SENIORITY_LEVELS.has(seniorityStr.trim().toLowerCase()) ||
                    typeof seniorityConf !== 'number' ||
                    seniorityConf < MIN_CLASSIFICATION_CONFIDENCE
                ) {
                    return {
                        valid: false,
                        errorMessage: `Confident ${topExecFieldName}=true requires a compatible SeniorityLevel with SeniorityConfidence >= ${MIN_CLASSIFICATION_CONFIDENCE} (got '${seniorityStr}', confidence ${String(seniorityConf)}).`,
                    };
                }
            }
            if (hasRelationshipFunction) {
                const jobFn = normalized['JobFunction'];
                const jobFnConf = normalized['JobFunctionConfidence'];
                if (
                    typeof jobFn !== 'string' ||
                    jobFn.trim().toLowerCase() !== TOP_EXECUTIVE_JOB_FUNCTION_NORMALIZED ||
                    typeof jobFnConf !== 'number' ||
                    jobFnConf < MIN_CLASSIFICATION_CONFIDENCE
                ) {
                    return {
                        valid: false,
                        errorMessage: `Confident ${topExecFieldName}=true requires JobFunction 'Executive' with JobFunctionConfidence >= ${MIN_CLASSIFICATION_CONFIDENCE} (got '${String(jobFn)}', confidence ${String(jobFnConf)}).`,
                    };
                }
            }
            if (hasIsExecutiveRole && normalized['IsExecutiveRole'] !== true) {
                return {
                    valid: false,
                    errorMessage: `Confident ${topExecFieldName}=true requires IsExecutiveRole=true.`,
                };
            }
        }
    }

    return { valid: true, payload: normalized };
}

/**
 * Registered `InferProcessor` extension enforcing pre-cache structural invariants for the
 * People and Relationships Job Function & Seniority Feature Pipelines.
 */
@RegisterClass(InferProcessor, JOB_FUNCTION_SENIORITY_PROCESSOR_KEY)
export class JobFunctionSeniorityInferProcessor extends InferProcessor {
    protected override async validateOutputs(
        outputs: DataFeatureOutput[],
        rawResult: unknown,
        record: RecordRef,
        ctx: RecordProcessorContext
    ): Promise<{ valid: boolean; payload?: unknown; errorMessage?: string; replacedOutputs?: string[] }> {
        // Fail closed when any required lookup constraint resolved zero active taxonomy rows:
        // MJ's ValidateOutputValue only checks membership when AllowedValues is non-empty.
        const lookupOutputs = outputs.filter((o) => o.Constraint?.Type === 'lookup');
        if (lookupOutputs.length > 0) {
            const resolved = await this.ResolveConstraints(ctx);
            for (const output of lookupOutputs) {
                const allowed = resolved.get(output.Name)?.AllowedValues;
                if (!allowed || allowed.length === 0) {
                    return {
                        valid: false,
                        errorMessage: `Lookup constraint for '${output.Name}' resolved no active allowed values; refusing unvalidated output.`,
                    };
                }
            }
        }

        const base = await super.validateOutputs(outputs, rawResult, record, ctx);
        if (!base.valid) {
            return base;
        }

        const structural = ValidateJobFunctionSeniorityPayload(outputs, base.payload);
        if (!structural.valid) {
            return {
                valid: false,
                errorMessage: structural.errorMessage,
            };
        }

        return {
            ...base,
            payload: structural.payload,
        };
    }
}

/** Ensures the module is evaluated and `@RegisterClass` runs during server startup. */
export function LoadJobFunctionSeniorityInferProcessor(): void {
    void JobFunctionSeniorityInferProcessor;
}
