import { readFileSync } from 'node:fs';
import { describe, expect, it } from 'vitest';

function read(file: string): string {
    return readFileSync(new URL(`../../../../${file}`, import.meta.url), 'utf8');
}

const app: { schema: { name: string }; mjVersionRange: string } = JSON.parse(read('mj-app.json'));
const root: { scripts: Record<string, string>; devDependencies: Record<string, string> } = JSON.parse(read('package.json'));

describe('PostgreSQL installation', () => {
    it('keeps history in the physical schema so refresh cannot register another case variant (#561)', () => {
        const command = root.scripts['mj:migrate:pg'];
        expect(command.match(/--schema (\S+)/)?.[1]).toBe(app.schema.name.toLowerCase());
        expect(command).toContain('--dir ./migrations-pg');
        expect(root.scripts['mj:migrate']).toContain(`--schema ${app.schema.name}`);
    });

    it('requires a CLI and host with temporary schema grants for role transfers (#575)', () => {
        expect(root.devDependencies['@memberjunction/cli']).toBe(app.mjVersionRange);
        // MJ#8390 first shipped in edge.8. Later stable releases inherit the fix.
        expect(app.mjVersionRange).not.toMatch(/^>=6\.3\.0-edge\.[0-7]\b/);
    });
});
