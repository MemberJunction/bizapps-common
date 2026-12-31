/**
 * Shared dialect-neutral SQL Server (2601, 2627) and PostgreSQL (23505) unique-constraint
 * error detector used across BizApps Common write paths.
 */

const UNIQUE_SQL_SERVER_NUMBERS = new Set([2601, 2627]);
const UNIQUE_POSTGRES_CODES = new Set(['23505']);
const SQL_UNIQUE_CODE_PATTERN = /(?:(?:msg|error|code|number|sqlstate)[\s:=#]+|\()(?:2601|2627|23505)(?:\)|\b)/i;

function hasUniqueErrorField(error: unknown, seen = new Set<unknown>()): boolean {
    if (!error || typeof error !== 'object' || seen.has(error)) {
        return false;
    }
    seen.add(error);
    const obj = error as Record<string, unknown>;
    const num = obj['number'];
    if (typeof num === 'number' && UNIQUE_SQL_SERVER_NUMBERS.has(num)) {
        return true;
    }
    if (typeof num === 'string' && UNIQUE_SQL_SERVER_NUMBERS.has(Number(num))) {
        return true;
    }
    const code = obj['code'];
    if (typeof code === 'string' && UNIQUE_POSTGRES_CODES.has(code.trim())) {
        return true;
    }
    if (typeof code === 'number' && UNIQUE_SQL_SERVER_NUMBERS.has(code)) {
        return true;
    }
    if (obj['originalError'] && hasUniqueErrorField(obj['originalError'], seen)) {
        return true;
    }
    if (obj['cause'] && hasUniqueErrorField(obj['cause'], seen)) {
        return true;
    }
    if (Array.isArray(obj['precedingErrors'])) {
        for (const inner of obj['precedingErrors']) {
            if (hasUniqueErrorField(inner, seen)) {
                return true;
            }
        }
    }
    return false;
}

export function IsUniqueConstraintError(
    errorOrMessage: unknown,
    constraintNames: readonly string[] = [],
): boolean {
    if (hasUniqueErrorField(errorOrMessage)) {
        return true;
    }
    const message =
        typeof errorOrMessage === 'string'
            ? errorOrMessage
            : errorOrMessage instanceof Error
              ? errorOrMessage.message
              : typeof errorOrMessage === 'object' && errorOrMessage !== null && typeof (errorOrMessage as Record<string, unknown>)['message'] === 'string'
                ? String((errorOrMessage as Record<string, unknown>)['message'])
                : '';
    if (!message) {
        return false;
    }
    const lower = message.toLowerCase();
    for (const name of constraintNames) {
        if (name && lower.includes(name.toLowerCase())) {
            return true;
        }
    }
    return (
        lower.includes('duplicate key') ||
        lower.includes('unique constraint') ||
        lower.includes('violation of unique key') ||
        SQL_UNIQUE_CODE_PATTERN.test(message)
    );
}
