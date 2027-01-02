import { readFileSync } from 'node:fs';
import { describe, expect, it } from 'vitest';
import { WITHDRAWN_PREFIX, WITHDRAWN_TITLE } from '../consent.js';

// The trigger and its historical cleanup must recognize the exact marker the worker writes.
const stem = 'V202701020913__v7.2.x__Withdraw_Activity_History';
describe.each([
    ['PostgreSQL', `migrations-pg/${stem}.pg.sql`],
    ['SQL Server', `migrations/${stem}.sql`],
])('%s withdrawal history', (_, path) => {
    const sql = readFileSync(new URL(`../../../../${path}`, import.meta.url), 'utf8')
        .replace(/\bN'/g, "'").replace(/["\[\]]/g, '').replace(/\s+/g, ' ');
    const [trigger, cleanup] = sql.split(/UPDATE [^ ]+\.Activity SET /);

    it('uses the same marker and empty content checks for new and prior withdrawals', () => {
        for (const block of [trigger, cleanup]) {
            expect(block).toContain(`'${WITHDRAWN_PREFIX}'`);
            expect(block).toContain(`Title = '${WITHDRAWN_TITLE}'`);
            expect(block).toMatch(/Description IS NULL AND (?:NEW\.|a\.)?Details IS NULL/);
            expect(block).toContain("Visibility = 'Private'");
            for (const field of ['Location', 'ExternalThreadID', 'ICalUID']) {
                expect(block).toContain(`${field} IS NULL`);
            }
        }
        for (const field of ['SentimentScore', 'MeaningfulnessScore', 'MeaningfulnessScoredAt', 'MeaningfulnessReason']) {
            expect(trigger).toContain(`${field} IS NULL`);
            expect(cleanup).toContain(`${field} = NULL`);
        }
        expect(cleanup).toContain("FullRecordJSON = '{}', ChangesJSON = '{}'");
    });

    it('clears payloads on matching Activity events and preserves audit references', () => {
        expect(trigger).toMatch(/EntityID = '72e55425-8822-4e70-a075-116219ca5a5d'/i);
        expect(trigger).toMatch(/RecordID\)? IN \(/);
        expect(trigger).toMatch(/'ID\|'/i);
        expect(trigger).toMatch(/FullRecordJSON = N?'\{\}', ChangesJSON = N?'\{\}'/);
        expect(trigger).toContain(`ChangesDescription = '${WITHDRAWN_TITLE}'`);
        expect(trigger).not.toMatch(/DELETE FROM|RecordID LIKE|UserID =/i);
    });
});
