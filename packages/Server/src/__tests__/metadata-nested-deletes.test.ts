/**
 * A `deleteRecord` marker on a NESTED metadata record (one under `relatedEntities`) is not applied by
 * `mj sync push`: its deletion pre-scan looks only at each file's top-level records, so the push reports
 * "No deletion operations found" and the row stays in the database — and in the Metadata_Sync migration
 * a release generates from that push. Until MJ applies nested deletes, every such marker needs a
 * migration here that removes the row by its id; this guards that pairing.
 */
import { readdirSync, readFileSync, statSync } from 'node:fs';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { describe, expect, it } from 'vitest';

interface MetadataRecord {
    primaryKey?: { ID?: string };
    deleteRecord?: { delete?: boolean };
    relatedEntities?: Record<string, MetadataRecord[]>;
}

const REPO = fileURLToPath(new URL('../../../../', import.meta.url));

function jsonFiles(dir: string): string[] {
    return readdirSync(dir).flatMap((name) => {
        const path = join(dir, name);
        if (statSync(path).isDirectory()) return jsonFiles(path);
        return name.endsWith('.json') && !name.startsWith('.mj-') ? [path] : [];
    });
}

function nestedDeletes(records: MetadataRecord[], nested: boolean): string[] {
    return records.flatMap((r) => [
        ...(nested && r.deleteRecord?.delete === true && r.primaryKey?.ID ? [r.primaryKey.ID] : []),
        ...Object.values(r.relatedEntities ?? {}).flatMap((children) => nestedDeletes(children, true)),
    ]);
}

const markedIDs = jsonFiles(join(REPO, 'metadata')).flatMap((file) => {
    const data = JSON.parse(readFileSync(file, 'utf8')) as MetadataRecord | MetadataRecord[];
    return nestedDeletes(Array.isArray(data) ? data : [data], false);
});

function stripSqlComments(sql: string): string {
    return sql.replace(/\/\*[\s\S]*?\*\//g, ' ').replace(/--[^\r\n]*/g, ' ');
}

/**
 * True when `sql` (with comments already stripped) deletes the row with `id`:
 * either `id` appears inside a `DELETE ...` statement directly, or `id` is assigned to a
 * T-SQL `@Variable` that a `DELETE ...` statement in the same migration references (#328).
 */
function migrationDeletesId(sql: string, id: string): boolean {
    const upperId = id.toUpperCase();
    const statements = sql.split(/;|\bGO\b/i);
    const deleteStatements = statements.filter((stmt) => /\bDELETE\b/.test(stmt));
    if (deleteStatements.some((stmt) => stmt.includes(upperId))) {
        return true;
    }
    const varsWithId = new Set<string>();
    // Scalar variable assignment: DECLARE @X ... = 'ID' or SET @X = 'ID'
    const varAssign = new RegExp(`(@[A-Z0-9_]+)\\s*(?:NVARCHAR|VARCHAR|UNIQUEIDENTIFIER|CHAR)?[^;=]*=\\s*N?'${upperId}'`, 'g');
    for (const match of sql.matchAll(varAssign)) {
        varsWithId.add(match[1]);
    }
    // Table variable population: INSERT INTO @Target (...) VALUES (..., 'ID', ...)
    for (const stmt of statements) {
        if (stmt.includes(upperId)) {
            const insertMatch = /\bINSERT\s+(?:INTO\s+)?(@[A-Z0-9_]+)\b/.exec(stmt);
            if (insertMatch) {
                varsWithId.add(insertMatch[1]);
            }
        }
    }
    if (varsWithId.size === 0) {
        return false;
    }
    return deleteStatements.some((stmt) => [...varsWithId].some((v) => stmt.includes(v)));
}

const deletingMigrations = readdirSync(join(REPO, 'migrations'))
    .filter((name) => name.endsWith('.sql'))
    .map((name) => stripSqlComments(readFileSync(join(REPO, 'migrations', name), 'utf8')).toUpperCase())
    .filter((sql) => /\bDELETE\b/.test(sql)); // any form: DELETE FROM t, DELETE alias FROM t JOIN ...

describe('nested metadata deletes are carried by a migration', () => {
    it('finds the nested deletes it guards (never passes on nothing)', () => {
        expect(markedIDs.length).toBeGreaterThan(0);
    });

    it('rejects an id that appears only in a comment of a migration deleting something else (#328)', () => {
        const fakeId = '12345678-1234-1234-1234-1234567890AB';
        const commentOnly = stripSqlComments(
            `-- removes ${fakeId} later\nDELETE FROM [__mj].[AIPromptModel] WHERE ID = 'AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE';`,
        ).toUpperCase();
        expect(migrationDeletesId(commentOnly, fakeId)).toBe(false);
    });

    for (const id of markedIDs) {
        it(`${id} is removed by a migration`, () => {
            expect(deletingMigrations.some((sql) => migrationDeletesId(sql, id))).toBe(true);
        });
    }
});
