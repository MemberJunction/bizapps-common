/**
 * @fileoverview Pre-cache structural validator and privacy sanitizer for the
 * BizApps Common `Activity Meaningfulness Scoring` Feature Pipeline.
 *
 * Registered via `ProcessorExtensionKey: "ActivityMeaningfulnessInferProcessor"`,
 * this `InferProcessor` subclass runs inside `validateOutputs` — after MJ's numeric
 * constraint check and BEFORE write-back:
 *  1. Rejects null, missing, non-numeric, or out-of-range `MeaningfulnessScore`
 *     (`valid: false`) so an invalid LLM response NEVER overwrites a prior valid
 *     score, reason, or timestamp.
 *  2. Rounds `MeaningfulnessScore` to two decimal places (`DECIMAL(3, 2)`).
 *  3. Sanitizes `MeaningfulnessReason` to enforce the strict non-PII, non-content
 *     structural summary invariant: strips line-leading reply quotes (`> ...`) BEFORE
 *     collapsing newlines (preserving expressions like `>5 participants`), removes
 *     long quoted excerpts without breaking possessives (`Customer's ... vendor's`),
 *     redacts email addresses, URLs, and both domestic & international phone numbers
 *     (without clobbering bare numeric IDs or ISO dates), and caps length at 250 chars.
 *  4. Stamps `MeaningfulnessScoredAt` with a UTC ISO-8601 timestamp whenever a valid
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
const DOUBLE_QUOTED_EXCERPT_PATTERN = /"[^"\r\n]{12,}"/g;
// Only treat single-quoted spans as excerpts when delimited by non-word boundaries (preserves possessives like Customer's ... vendor's).
const SINGLE_QUOTED_EXCERPT_PATTERN = /(^|[\s([{:;,])'[^'\r\n]{12,}'(?=$|[\s)\]}:;,!?])/g;
// Matches formatted domestic & international phone numbers (leading +, area-code parens, or dot/hyphen groups with 7..15 digits).
// Deliberately avoids bare space-separated numbers (e.g. "2023 2024 2025" or "2024-12-31 10") and ISO dates.
const PHONE_CANDIDATE_PATTERN = /(?:\+\d[\d\s().-]{6,20}\d|\(\d{2,4}\)[\s.-]?\d{2,4}[\s.-]?\d{3,4}|(?<![\d-])\b\d{2,4}(?:[.-]\d{2,4}){2,3}\b(?![-\d]))/g;
const ISO_DATE_PATTERN = /^\d{4}-\d{2}-\d{2}$/;

/** Validation outcome returned by {@link ValidateActivityMeaningfulnessPayload}. */
export interface ActivityMeaningfulnessValidationOutcome {
    valid: boolean;
    payload?: Record<string, unknown>;
    errorMessage?: string;
}

function isPlainRecord(value: unknown): value is Record<string, unknown> {
    return typeof value === 'object' && value !== null && !Array.isArray(value);
}

function stripReplyQuoteLines(raw: string): string {
    return raw
        .split(/\r?\n/)
        .filter((line) => !/^\s*>+/.test(line))
        .join(' ');
}

function redactPhoneNumbers(text: string): string {
    return text.replace(PHONE_CANDIDATE_PATTERN, (match) => {
        if (ISO_DATE_PATTERN.test(match)) {
            return match;
        }
        const digitCount = match.replace(/\D/g, '').length;
        return digitCount >= 7 && digitCount <= 15 ? '[redacted-phone]' : match;
    });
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

    let cleaned = stripReplyQuoteLines(raw)
        .replace(/\t+/g, ' ')
        .replace(DOUBLE_QUOTED_EXCERPT_PATTERN, ' ')
        .replace(SINGLE_QUOTED_EXCERPT_PATTERN, '$1 ')
        .replace(EMAIL_PATTERN, '[redacted-email]')
        .replace(URL_PATTERN, '[redacted-link]');

    cleaned = redactPhoneNumbers(cleaned).replace(/\s{2,}/g, ' ').trim();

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
 * Feature Pipeline payload. Rejects null/invalid scores so prior valid scores are never erased.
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

    if (outputNames.has('MeaningfulnessScore')) {
        const rawScore = normalized['MeaningfulnessScore'];
        if (
            typeof rawScore !== 'number' ||
            !Number.isFinite(rawScore) ||
            rawScore < MEANINGFULNESS_SCORE_MIN ||
            rawScore > MEANINGFULNESS_SCORE_MAX
        ) {
            return {
                valid: false,
                errorMessage: `MeaningfulnessScore must be a finite number between ${MEANINGFULNESS_SCORE_MIN} and ${MEANINGFULNESS_SCORE_MAX}.`,
            };
        }

        const validatedScore = Math.round(rawScore * 100) / 100;
        normalized['MeaningfulnessScore'] = validatedScore;

        if (outputNames.has('MeaningfulnessReason')) {
            normalized['MeaningfulnessReason'] = SanitizeMeaningfulnessReason(
                normalized['MeaningfulnessReason'],
                validatedScore,
            );
        }
        // Always stamp UTC scoring timestamp on the validated payload for OutputMapping write-back.
        normalized['MeaningfulnessScoredAt'] = now.toISOString();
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
