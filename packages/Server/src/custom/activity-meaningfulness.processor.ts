/**
 * @fileoverview Pre-cache structural validator and privacy sanitizer for the
 * BizApps Common `Activity Meaningfulness Scoring` Feature Pipeline.
 *
 * Registered via `ProcessorExtensionKey: "ActivityMeaningfulnessInferProcessor"`,
 * this `InferProcessor` subclass runs inside `validateOutputs` — after MJ's numeric
 * constraint check and BEFORE write-back:
 *  1. Validates `MeaningfulnessScore` is a finite number in `[0, 5]` and rounds it
 *     to two decimal places (`DECIMAL(3, 2)`).
 *  2. Sanitizes `MeaningfulnessReason` to enforce the strict non-PII, non-content
 *     structural summary invariant (strips email addresses, phone numbers, URLs,
 *     quoted message excerpts, and control characters; caps length at 250 chars).
 *  3. Stamps `MeaningfulnessScoredAt` with a UTC ISO-8601 timestamp when a valid
 *     score is produced so all three columns persist atomically via `OutputMapping`.
 */

import { RegisterClass } from '@memberjunction/global';
import type { DataFeatureOutput } from '@memberjunction/feature-pipelines';
import { InferProcessor } from '@memberjunction/feature-pipelines-engine';
import type { RecordProcessorContext, RecordRef } from '@memberjunction/record-set-processor-base';

/** Registered ClassFactory key referenced by `DataFeatureSpec.ProcessorExtensionKey`. */
export const ACTIVITY_MEANINGFULNESS_PROCESSOR_KEY = 'ActivityMeaningfulnessInferProcessor';

/** Inclusive bounds of `Activity.MeaningfulnessScore` (`CK_Activity_MeaningfulnessScore`). */
export const MEANINGFULNESS_SCORE_MIN = 0;
export const MEANINGFULNESS_SCORE_MAX = 5;

/** Maximum length of `Activity.MeaningfulnessReason` (`NVARCHAR(250)` / `VARCHAR(250)`). */
export const MEANINGFULNESS_REASON_MAX_LENGTH = 250;

/** Safe structural fallback used if a model's reason becomes empty after privacy redaction. */
const FALLBACK_STRUCTURAL_REASONS: Readonly<Record<number, string>> = {
    0: 'Automated or system-generated notification with minimal business substance',
    1: 'Brief transactional touchpoint with minimal context',
    2: 'Routine operational update or lightweight coordination',
    3: 'Substantive working interaction with concrete context',
    4: 'Detailed collaborative discussion across participants',
    5: 'High-impact strategic or decision-focused discussion',
};

const EMAIL_PATTERN = /\b[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}\b/g;
const URL_PATTERN = /\b(?:https?:\/\/|www\.)\S+/gi;
const PHONE_PATTERN = /(?:\+?\d{1,3}[\s.-]?)?(?:\(\d{3}\)|\d{3})[\s.-]?\d{3}[\s.-]?\d{4}\b/g;
const QUOTED_EXCERPT_PATTERN = /"[^"\r\n]{12,}"|'[^'\r\n]{12,}'/g;
const REPLY_QUOTE_PREFIX_PATTERN = /(?:^|\s)>+\s*[^\r\n]*/g;

/** Validation outcome returned by {@link ValidateActivityMeaningfulnessPayload}. */
export interface ActivityMeaningfulnessValidationOutcome {
    valid: boolean;
    payload?: Record<string, unknown>;
    errorMessage?: string;
}

function isPlainRecord(value: unknown): value is Record<string, unknown> {
    return typeof value === 'object' && value !== null && !Array.isArray(value);
}

/**
 * Normalizes and privacy-sanitizes a candidate `MeaningfulnessReason` string so it
 * never persists raw email addresses, phone numbers, URLs, quoted message bodies, or
 * multi-line text, and never exceeds 250 characters.
 */
export function SanitizeMeaningfulnessReason(
    raw: unknown,
    scoreForFallback?: number,
): string | null {
    if (typeof raw !== 'string') {
        return fallbackReasonForScore(scoreForFallback);
    }

    let cleaned = raw
        .replace(/[\r\n\t]+/g, ' ')
        .replace(REPLY_QUOTE_PREFIX_PATTERN, ' ')
        .replace(QUOTED_EXCERPT_PATTERN, ' ')
        .replace(EMAIL_PATTERN, '[redacted-email]')
        .replace(URL_PATTERN, '[redacted-link]')
        .replace(PHONE_PATTERN, '[redacted-phone]')
        .replace(/\s{2,}/g, ' ')
        .trim();

    // If redaction left only placeholders/punctuation or nothing meaningful, replace with a clean structural label.
    const alphaOnly = cleaned.replace(/\[redacted-[a-z]+\]/g, '').replace(/[^a-zA-Z]/g, '');
    if (alphaOnly.length < 4) {
        return fallbackReasonForScore(scoreForFallback);
    }

    if (cleaned.length > MEANINGFULNESS_REASON_MAX_LENGTH) {
        cleaned = `${cleaned.slice(0, MEANINGFULNESS_REASON_MAX_LENGTH - 3).trimEnd()}...`;
    }

    return cleaned;
}

function fallbackReasonForScore(score: number | undefined): string | null {
    if (typeof score !== 'number' || !Number.isFinite(score)) return null;
    const bucket = Math.min(MEANINGFULNESS_SCORE_MAX, Math.max(MEANINGFULNESS_SCORE_MIN, Math.round(score)));
    return FALLBACK_STRUCTURAL_REASONS[bucket] ?? null;
}

/**
 * Pure structural validator and privacy sanitizer for the `Activity Meaningfulness Scoring`
 * Feature Pipeline payload.
 */
export function ValidateActivityMeaningfulnessPayload(
    outputs: ReadonlyArray<DataFeatureOutput>,
    payload: unknown,
    now: Date = new Date(),
): ActivityMeaningfulnessValidationOutcome {
    if (!isPlainRecord(payload)) {
        return { valid: false, errorMessage: 'Activity meaningfulness payload must be a JSON object.' };
    }

    const outputNames = new Set(outputs.map((o) => o.Name));
    const normalized: Record<string, unknown> = { ...payload };

    let validatedScore: number | undefined;
    if (outputNames.has('MeaningfulnessScore')) {
        const rawScore = normalized['MeaningfulnessScore'];
        if (rawScore === null || rawScore === undefined) {
            normalized['MeaningfulnessScore'] = null;
        } else if (
            typeof rawScore !== 'number' ||
            !Number.isFinite(rawScore) ||
            rawScore < MEANINGFULNESS_SCORE_MIN ||
            rawScore > MEANINGFULNESS_SCORE_MAX
        ) {
            return {
                valid: false,
                errorMessage: `MeaningfulnessScore must be a finite number between ${MEANINGFULNESS_SCORE_MIN} and ${MEANINGFULNESS_SCORE_MAX}.`,
            };
        } else {
            validatedScore = Math.round(rawScore * 100) / 100;
            normalized['MeaningfulnessScore'] = validatedScore;
        }
    }

    if (outputNames.has('MeaningfulnessReason')) {
        normalized['MeaningfulnessReason'] =
            validatedScore !== undefined
                ? SanitizeMeaningfulnessReason(normalized['MeaningfulnessReason'], validatedScore)
                : null;
    }

    if (outputNames.has('MeaningfulnessScoredAt')) {
        normalized['MeaningfulnessScoredAt'] = validatedScore !== undefined ? now.toISOString() : null;
    }

    return { valid: true, payload: normalized };
}

@RegisterClass(InferProcessor, ACTIVITY_MEANINGFULNESS_PROCESSOR_KEY)
export class ActivityMeaningfulnessInferProcessor extends InferProcessor {
    protected override async validateOutputs(
        outputs: DataFeatureOutput[],
        rawResult: unknown,
        record: RecordRef,
        ctx: RecordProcessorContext,
    ): Promise<{ valid: boolean; payload?: unknown; errorMessage?: string; replacedOutputs?: string[] }> {
        const baseOutcome = await super.validateOutputs(outputs, rawResult, record, ctx);
        if (!baseOutcome.valid) {
            return baseOutcome;
        }

        const structural = ValidateActivityMeaningfulnessPayload(outputs, baseOutcome.payload);
        if (!structural.valid) {
            return {
                valid: false,
                errorMessage: structural.errorMessage,
                replacedOutputs: baseOutcome.replacedOutputs,
            };
        }

        return {
            valid: true,
            payload: structural.payload,
            replacedOutputs: baseOutcome.replacedOutputs,
        };
    }
}

/** Ensures the `@RegisterClass` decorator side effect is retained by bundlers. */
export function LoadActivityMeaningfulnessInferProcessor(): void {
    void ActivityMeaningfulnessInferProcessor;
}
