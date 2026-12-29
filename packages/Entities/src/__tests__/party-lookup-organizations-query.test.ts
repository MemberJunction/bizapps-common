import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { describe, expect, it } from 'vitest';

const SQL_DIR = fileURLToPath(new URL('../../../../metadata/queries/SQL', import.meta.url));

describe('party-lookup-organizations query Detail formatting (#389)', () => {
    it('wraps Acronym and WebsiteDomain in NULLIF in SQL Server query so empty strings do not emit a stray separator', () => {
        const sql = readFileSync(`${SQL_DIR}/party-lookup-organizations.sql`, 'utf8');
        expect(sql).toContain("NULLIF(CONCAT_WS(N' · ', NULLIF(o.Acronym, N''), NULLIF(o.WebsiteDomain, N'')), N'') AS Detail");
    });

    it('wraps Acronym and WebsiteDomain in NULLIF in PostgreSQL query so empty strings do not emit a stray separator', () => {
        const sql = readFileSync(`${SQL_DIR}/party-lookup-organizations.pg.sql`, 'utf8');
        expect(sql).toContain(`NULLIF(CONCAT_WS(' · ', NULLIF(o."Acronym", ''), NULLIF(o."WebsiteDomain", '')), '') AS "Detail"`);
    });
});
