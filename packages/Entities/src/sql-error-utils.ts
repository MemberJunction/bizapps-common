/**
 * Shared dialect-neutral SQL Server (2601, 2627) and PostgreSQL (23505) unique-constraint
 * error detector used across BizApps Common write paths.
 */
export function IsUniqueConstraintError(
    message: string,
    constraintNames: readonly string[] = [],
): boolean {
    const lower = message.toLowerCase();
    for (const name of constraintNames) {
        if (name && lower.includes(name.toLowerCase())) {
            return true;
        }
    }
    return (
        lower.includes('duplicate key') ||
        lower.includes('unique constraint') ||
        lower.includes('23505') ||
        lower.includes('2601') ||
        lower.includes('2627')
    );
}
