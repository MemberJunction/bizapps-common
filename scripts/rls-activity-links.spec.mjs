import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';

const REPO_ROOT = join(dirname(fileURLToPath(import.meta.url)), '..');
const RLS_PATH = join(REPO_ROOT, 'metadata/row-level-security-filters/.row-level-security-filters.json');

function assertBalancedParens(sql, label) {
    let depth = 0;
    for (const ch of sql) {
        if (ch === '(') depth++;
        else if (ch === ')') depth--;
        assert.ok(depth >= 0, `${label}: unexpected closing parenthesis`);
    }
    assert.equal(depth, 0, `${label}: unbalanced parentheses (depth=${depth})`);
}

describe('Common: Accessible Activity Links RLS filter (#543)', () => {
    const filters = JSON.parse(readFileSync(RLS_PATH, 'utf8'));
    const linkFilter = filters.find((f) => f.fields?.Name === 'Common: Accessible Activity Links');

    it('exists with both SQL Server and PostgreSQL variants', () => {
        assert.ok(linkFilter, 'Common: Accessible Activity Links filter must exist');
        const pv = JSON.parse(linkFilter.fields.PlatformVariants);
        assert.equal(typeof linkFilter.fields.FilterText, 'string');
        assert.equal(typeof pv.FilterText?.postgresql, 'string');
        assertBalancedParens(linkFilter.fields.FilterText, 'T-SQL FilterText');
        assertBalancedParens(pv.FilterText.postgresql, 'PostgreSQL FilterText');
    });

    it('does not hide unresolved (EntityID IS NULL) links on readable Internal activities', () => {
        const tsql = linkFilter.fields.FilterText;
        const pg = JSON.parse(linkFilter.fields.PlatformVariants).FilterText.postgresql;

        // The old bug gated the Internal branch on the outer ActivityLink row having EntityID IS NOT NULL,
        // which hid every unresolved external From/To/Cc participant for non-owners.
        assert.doesNotMatch(tsql, /OR\s*\(\s*\[EntityID\]\s+IS\s+NOT\s+NULL/i);
        assert.doesNotMatch(pg, /OR\s*\(\s*"EntityID"\s+IS\s+NOT\s+NULL/i);

        // Instead, the Internal branch follows the parent Activity's accessibility via its links.
        assert.match(tsql, /\[act_i\]\.\[Visibility\]\s*=\s*N'Internal'\s+AND\s+\[act_i\]\.\[ID\]\s+IN\s*\(SELECT\s+\[al\]\.\[ActivityID\]/i);
        assert.match(pg, /act_i\."Visibility"\s*=\s*'Internal'\s+AND\s+act_i\."ID"\s+IN\s*\(SELECT\s+al\."ActivityID"/i);
    });
});
