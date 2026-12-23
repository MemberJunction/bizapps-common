import { test } from 'node:test';
import assert from 'node:assert/strict';
import { execFileSync, spawnSync } from 'node:child_process';
import {
    existsSync,
    mkdtempSync,
    mkdirSync,
    readFileSync,
    realpathSync,
    rmSync,
    symlinkSync,
    writeFileSync,
} from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import {
    DEFAULT_WORLD_MANIFEST_FILENAME,
    GIT_SHA_RE,
    assertNonEmptyManifest,
    resolveSeedCommonWorldEnv,
} from './seed-common-world.mjs';

const HERE = dirname(fileURLToPath(import.meta.url));
const REAL_REPO_ROOT = resolve(HERE, '..');
const REAL_SEED_SCRIPT = join(HERE, 'seed-common-world.mjs');
const SAMPLE_SHA = 'a1b2c3d4e5f60718293a4b5c6d7e8f9012345678';
const ZERO_SHA = '0'.repeat(40);

function makeTempFixture({ initGit = true, stubCode }) {
    const base = mkdtempSync(join(tmpdir(), 'bac-seed-common-world-'));
    const repoDir = join(base, 'repo');
    const harnessDir = join(repoDir, 'test-harnesses');
    mkdirSync(harnessDir, { recursive: true });
    writeFileSync(join(harnessDir, 'seed-common-world.mjs'), readFileSync(REAL_SEED_SCRIPT, 'utf8'));
    writeFileSync(join(harnessDir, 'integration.mjs'), stubCode);

    let headSha = null;
    if (initGit) {
        execFileSync('git', ['init'], { cwd: repoDir, stdio: 'ignore' });
        execFileSync('git', ['config', 'user.email', 'test@example.com'], { cwd: repoDir, stdio: 'ignore' });
        execFileSync('git', ['config', 'user.name', 'Test User'], { cwd: repoDir, stdio: 'ignore' });
        writeFileSync(join(repoDir, 'README.md'), 'fixture\n');
        execFileSync('git', ['add', 'README.md'], { cwd: repoDir, stdio: 'ignore' });
        execFileSync('git', ['commit', '-m', 'init'], { cwd: repoDir, stdio: 'ignore' });
        headSha = execFileSync('git', ['rev-parse', 'HEAD'], { cwd: repoDir, encoding: 'utf8' }).trim();
    }

    const cleanup = () => rmSync(base, { recursive: true, force: true });
    return { base, repoDir, headSha, cleanup };
}

test('resolveSeedCommonWorldEnv sets WORLD_MANIFEST_OUTPUT and preserves upstream manifest env vars', () => {
    const env = resolveSeedCommonWorldEnv(
        {
            WORLD_MANIFEST_OUTPUT: '/tmp/wrong-output.json',
            WORLD_MANIFEST_PATH: '/tmp/upstream-composed.json',
            MJ_WORLD_MANIFEST_PATH: '/tmp/mj-upstream-composed.json',
        },
        {
            repoRoot: '/tmp/sample-repo',
            resolveGitSha: () => SAMPLE_SHA,
        },
    );

    assert.equal(env.WORLD_MANIFEST_OUTPUT, resolve('/tmp/sample-repo', DEFAULT_WORLD_MANIFEST_FILENAME));
    assert.equal(env.WORLD_MANIFEST_PATH, '/tmp/upstream-composed.json');
    assert.equal(env.MJ_WORLD_MANIFEST_PATH, '/tmp/mj-upstream-composed.json');
    assert.equal(env.GIT_SHA, SAMPLE_SHA);
});

test('resolveSeedCommonWorldEnv accepts explicit 40-hex GIT_SHA and rejects invalid or zero SHAs', () => {
    const env = resolveSeedCommonWorldEnv(
        { GIT_SHA: SAMPLE_SHA },
        {
            repoRoot: '/tmp/sample-repo',
            resolveGitSha: () => {
                throw new Error('should not call resolveGitSha when GIT_SHA is already valid');
            },
        },
    );
    assert.equal(env.GIT_SHA, SAMPLE_SHA);

    assert.throws(
        () => resolveSeedCommonWorldEnv({ GIT_SHA: 'not-a-sha' }, { repoRoot: '/tmp/sample-repo' }),
        /Invalid GIT_SHA/,
    );
    assert.throws(
        () => resolveSeedCommonWorldEnv({ GIT_SHA: ZERO_SHA }, { repoRoot: '/tmp/sample-repo' }),
        /Invalid GIT_SHA/,
    );
});

test('seed-common-world.mjs runs only common-world via symlinked RepoDir and writes manifest', () => {
    const stubCode = `
import { writeFileSync } from 'node:fs';
const payload = {
  args: process.argv.slice(2),
  out: process.env.WORLD_MANIFEST_OUTPUT,
  gitSha: process.env.GIT_SHA,
  upstreamPath: process.env.WORLD_MANIFEST_PATH,
  mjUpstreamPath: process.env.MJ_WORLD_MANIFEST_PATH,
};
writeFileSync(process.env.WORLD_MANIFEST_OUTPUT, JSON.stringify(payload, null, 2));
process.exit(0);
`;
    const fixture = makeTempFixture({ stubCode });
    try {
        const linkedRepo = join(fixture.base, 'repo-symlink');
        symlinkSync(fixture.repoDir, linkedRepo);

        const upstreamPath = join(fixture.base, 'upstream.json');
        const mjUpstreamPath = join(fixture.base, 'mj-upstream.json');
        const childEnv = { ...process.env };
        delete childEnv.GIT_SHA;
        childEnv.WORLD_MANIFEST_OUTPUT = join(fixture.base, 'override-should-be-ignored.json');
        childEnv.WORLD_MANIFEST_PATH = upstreamPath;
        childEnv.MJ_WORLD_MANIFEST_PATH = mjUpstreamPath;

        const result = spawnSync(
            process.execPath,
            [join(linkedRepo, 'test-harnesses', 'seed-common-world.mjs')],
            {
                cwd: linkedRepo,
                env: childEnv,
                encoding: 'utf8',
            },
        );

        assert.equal(result.status, 0, `expected exit 0, got ${result.status}\nstderr:\n${result.stderr}`);
        assert.equal(existsSync(upstreamPath), false, 'must not write to WORLD_MANIFEST_PATH');
        assert.equal(existsSync(mjUpstreamPath), false, 'must not write to MJ_WORLD_MANIFEST_PATH');

        const manifestPath = join(fixture.repoDir, DEFAULT_WORLD_MANIFEST_FILENAME);
        assert.equal(existsSync(manifestPath), true, 'expected world-manifest.common.json at repo root');
        const payload = JSON.parse(readFileSync(manifestPath, 'utf8'));
        assert.deepEqual(payload.args, ['common-world']);
        assert.equal(realpathSync(payload.out), realpathSync(manifestPath));
        assert.match(payload.gitSha, GIT_SHA_RE);
        assert.equal(payload.gitSha, fixture.headSha);
        assert.equal(payload.upstreamPath, upstreamPath);
        assert.equal(payload.mjUpstreamPath, mjUpstreamPath);
    } finally {
        fixture.cleanup();
    }
});

test('seed-common-world.mjs exits non-zero when child harness fails', () => {
    const stubCode = `
import { writeFileSync } from 'node:fs';
writeFileSync(process.env.WORLD_MANIFEST_OUTPUT, '{"ok":false}');
process.exit(3);
`;
    const fixture = makeTempFixture({ stubCode });
    try {
        const result = spawnSync(
            process.execPath,
            [join(fixture.repoDir, 'test-harnesses', 'seed-common-world.mjs')],
            { cwd: fixture.repoDir, encoding: 'utf8' },
        );
        assert.equal(result.status, 3, `expected exit 3, got ${result.status}\nstderr:\n${result.stderr}`);
    } finally {
        fixture.cleanup();
    }
});

test('seed-common-world.mjs fails closed when manifest is missing, empty, or stale', () => {
    const missingStub = 'process.exit(0);\n';
    const missingFixture = makeTempFixture({ stubCode: missingStub });
    try {
        // Pre-create a stale manifest to confirm it cannot mask a no-op child.
        writeFileSync(join(missingFixture.repoDir, DEFAULT_WORLD_MANIFEST_FILENAME), '{"stale":true}');
        const result = spawnSync(
            process.execPath,
            [join(missingFixture.repoDir, 'test-harnesses', 'seed-common-world.mjs')],
            { cwd: missingFixture.repoDir, encoding: 'utf8' },
        );
        assert.equal(result.status, 1, `expected exit 1, got ${result.status}\nstderr:\n${result.stderr}`);
        assert.match(result.stderr, /not written|missing/i);
    } finally {
        missingFixture.cleanup();
    }

    const emptyStub = `
import { writeFileSync } from 'node:fs';
writeFileSync(process.env.WORLD_MANIFEST_OUTPUT, '');
process.exit(0);
`;
    const emptyFixture = makeTempFixture({ stubCode: emptyStub });
    try {
        const result = spawnSync(
            process.execPath,
            [join(emptyFixture.repoDir, 'test-harnesses', 'seed-common-world.mjs')],
            { cwd: emptyFixture.repoDir, encoding: 'utf8' },
        );
        assert.equal(result.status, 1, `expected exit 1, got ${result.status}\nstderr:\n${result.stderr}`);
        assert.match(result.stderr, /empty/i);
    } finally {
        emptyFixture.cleanup();
    }

    assert.throws(() => assertNonEmptyManifest(join(missingFixture.repoDir, 'does-not-exist.json')));
});

test('seed-common-world.mjs fails closed when git HEAD cannot be resolved and GIT_SHA is unset', () => {
    const fixture = makeTempFixture({ initGit: false, stubCode: 'process.exit(0);\n' });
    try {
        const childEnv = { ...process.env };
        delete childEnv.GIT_SHA;
        const result = spawnSync(
            process.execPath,
            [join(fixture.repoDir, 'test-harnesses', 'seed-common-world.mjs')],
            { cwd: fixture.repoDir, env: childEnv, encoding: 'utf8' },
        );
        assert.equal(result.status, 1, `expected exit 1, got ${result.status}\nstderr:\n${result.stderr}`);
        assert.match(result.stderr, /GIT_SHA/);
    } finally {
        fixture.cleanup();
    }
});

test('mj-app.json declares certification.worldSeedScript and worldManifestPath', () => {
    const appManifest = JSON.parse(readFileSync(join(REAL_REPO_ROOT, 'mj-app.json'), 'utf8'));
    assert.equal(appManifest.certification?.worldSeedScript, 'test-harnesses/seed-common-world.mjs');
    assert.equal(appManifest.certification?.worldManifestPath, DEFAULT_WORLD_MANIFEST_FILENAME);
    assert.equal(existsSync(join(REAL_REPO_ROOT, appManifest.certification.worldSeedScript)), true);
});

test('.gitignore ignores root world-manifest.*.json without ignoring integration test fixtures', () => {
    const rootCheck = spawnSync('git', ['check-ignore', '-q', DEFAULT_WORLD_MANIFEST_FILENAME], {
        cwd: REAL_REPO_ROOT,
        encoding: 'utf8',
    });
    assert.equal(
        rootCheck.status,
        0,
        `expected git check-ignore -q ${DEFAULT_WORLD_MANIFEST_FILENAME} to exit 0, got ${rootCheck.status}\nstderr:\n${rootCheck.stderr}`,
    );

    const fixturePath = 'packages/IntegrationTests/src/__tests__/__fixtures__/world-manifest.common.json';
    const fixtureCheck = spawnSync('git', ['check-ignore', '--no-index', '-q', fixturePath], {
        cwd: REAL_REPO_ROOT,
        encoding: 'utf8',
    });
    assert.equal(
        fixtureCheck.status,
        1,
        `expected git check-ignore --no-index -q ${fixturePath} to exit 1 (not ignored), got ${fixtureCheck.status}\nstderr:\n${fixtureCheck.stderr}`,
    );
});
