/**
 * No-argument Layer 1 world seed wrapper for `mj test estate-certify`.
 *
 * `estate-certify` resolves `mj-app.json`'s `certification.worldSeedScript` as a
 * file path and spawns `process.execPath [thatPath]` with no shell and no args.
 * This wrapper:
 *   1. Uses `realpathSync` in its entrypoint guard so symlinked `RepoDir`s work.
 *   2. Sets `WORLD_MANIFEST_OUTPUT` to `<repoRoot>/world-manifest.common.json`
 *      and preserves `WORLD_MANIFEST_PATH` / `MJ_WORLD_MANIFEST_PATH` untouched
 *      (the runner may point those at an upstream composed manifest).
 *   3. Resolves a strict non-zero 40-hex `GIT_SHA` from repo `HEAD` (when not
 *      already provided via env) and fails closed if resolution fails.
 *   4. Runs ONLY the `common-world` bundle via `test-harnesses/integration.mjs`.
 *   5. Exits non-zero if the child fails OR if no non-empty manifest exists at
 *      `<repoRoot>/world-manifest.common.json`.
 */
import { execFileSync, spawn } from 'node:child_process';
import { existsSync, readFileSync, realpathSync, rmSync, statSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const HERE = path.dirname(fileURLToPath(import.meta.url));
export const REPO_ROOT = path.resolve(HERE, '..');
export const DEFAULT_WORLD_MANIFEST_FILENAME = 'world-manifest.common.json';
export const GIT_SHA_RE = /^[0-9a-fA-F]{40}$/;
const ZERO_GIT_SHA = '0'.repeat(40);

function readNonEmpty(value) {
    if (typeof value !== 'string') return undefined;
    const trimmed = value.trim();
    return trimmed.length > 0 ? trimmed : undefined;
}

function isStrictNonZeroGitSha(value) {
    return typeof value === 'string' && GIT_SHA_RE.test(value) && value !== ZERO_GIT_SHA;
}

export function resolveManifestPath(repoRoot = REPO_ROOT) {
    return path.resolve(repoRoot, DEFAULT_WORLD_MANIFEST_FILENAME);
}

/**
 * Resolves the repository HEAD commit SHA as a strict non-zero 40-char hex string.
 * Throws if `git rev-parse HEAD` fails or returns an invalid/all-zero value.
 */
export function resolveHeadGitSha(repoRoot = REPO_ROOT) {
    let raw;
    try {
        raw = execFileSync('git', ['rev-parse', 'HEAD'], {
            cwd: repoRoot,
            encoding: 'utf8',
            stdio: ['ignore', 'pipe', 'pipe'],
        });
    } catch (err) {
        const detail = err instanceof Error ? err.message : String(err);
        throw new Error(`Failed to resolve GIT_SHA via 'git rev-parse HEAD' in '${repoRoot}': ${detail}`);
    }
    const sha = raw.trim();
    if (!isStrictNonZeroGitSha(sha)) {
        throw new Error(
            `Expected non-zero 40-character hexadecimal Git SHA from 'git rev-parse HEAD' in '${repoRoot}', received '${sha}'.`,
        );
    }
    return sha;
}

/**
 * Resolves the child environment passed to `test-harnesses/integration.mjs common-world`.
 * Preserves `WORLD_MANIFEST_PATH` / `MJ_WORLD_MANIFEST_PATH` untouched so we never
 * overwrite an upstream composed manifest that `estate-certify` may point them at.
 */
export function resolveSeedCommonWorldEnv(baseEnv = process.env, options = {}) {
    const repoRoot = options.repoRoot ?? REPO_ROOT;
    const getHeadSha = options.resolveGitSha ?? (() => resolveHeadGitSha(repoRoot));
    const env = { ...baseEnv };

    env.WORLD_MANIFEST_OUTPUT = resolveManifestPath(repoRoot);

    const explicitSha = readNonEmpty(env.GIT_SHA);
    if (explicitSha) {
        if (!isStrictNonZeroGitSha(explicitSha)) {
            throw new Error(
                `Invalid GIT_SHA '${explicitSha}': expected a non-zero 40-character hexadecimal Git SHA.`,
            );
        }
        env.GIT_SHA = explicitSha;
    } else {
        const resolvedSha = readNonEmpty(getHeadSha());
        if (!resolvedSha || !isStrictNonZeroGitSha(resolvedSha)) {
            throw new Error(
                `Failed to resolve a valid non-zero 40-character hexadecimal GIT_SHA in '${repoRoot}'.`,
            );
        }
        env.GIT_SHA = resolvedSha;
    }

    return env;
}

/**
 * Throws if the expected world manifest file is missing, not a regular file, or empty.
 */
export function assertNonEmptyManifest(manifestPath) {
    if (!existsSync(manifestPath)) {
        throw new Error(`Expected world manifest was not written at '${manifestPath}'.`);
    }
    const stat = statSync(manifestPath);
    if (!stat.isFile() || stat.size === 0) {
        throw new Error(`World manifest at '${manifestPath}' is empty or not a regular file.`);
    }
    const contents = readFileSync(manifestPath, 'utf8');
    if (contents.trim().length === 0) {
        throw new Error(`World manifest at '${manifestPath}' contains only whitespace.`);
    }
}

export function isEntrypoint(argv1 = process.argv[1], moduleUrl = import.meta.url) {
    if (!argv1) return false;
    try {
        return realpathSync(argv1) === realpathSync(fileURLToPath(moduleUrl));
    } catch {
        return false;
    }
}

async function main() {
    const repoRoot = REPO_ROOT;
    const manifestPath = resolveManifestPath(repoRoot);
    const env = resolveSeedCommonWorldEnv(process.env, { repoRoot });
    const integrationScript = path.resolve(HERE, 'integration.mjs');

    // Clear any stale manifest so a silent child exit 0 cannot mask missing output.
    rmSync(manifestPath, { force: true });

    const child = spawn(process.execPath, [integrationScript, 'common-world'], {
        cwd: repoRoot,
        env,
        stdio: 'inherit',
    });

    const onSignal = (signal) => {
        if (!child.killed) {
            child.kill(signal);
        }
    };
    process.on('SIGINT', onSignal);
    process.on('SIGTERM', onSignal);

    const exitCode = await new Promise((resolveExit, rejectExit) => {
        child.once('error', rejectExit);
        child.once('exit', (code, signal) => {
            if (typeof code === 'number') {
                resolveExit(code);
            } else {
                resolveExit(signal ? 1 : 0);
            }
        });
    });

    process.off('SIGINT', onSignal);
    process.off('SIGTERM', onSignal);

    if (exitCode !== 0) {
        process.exit(exitCode);
    }

    assertNonEmptyManifest(manifestPath);
    process.exit(0);
}

if (isEntrypoint()) {
    main().catch((err) => {
        const message = err instanceof Error ? err.message : String(err);
        console.error(`[seed-common-world] ${message}`);
        process.exit(1);
    });
}
