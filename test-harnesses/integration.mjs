/**
 * Client-transport dispatcher for BizApps Common.
 *
 * Bootstraps GraphQLDataProvider against a running MJAPI (GRAPHQL_PORT / MJ_API_KEY),
 * then runs registered IntegrationCheckRegistry bundles. Nothing talks to SQL
 * directly — every Save / RunView / Delete goes across the wire.
 *
 * Dependency-ordered execution & sharding:
 *   - `WORLD_BUNDLES` (`common-world`) initializes shared world fixtures and MUST run first.
 *   - `DOMAIN_BUNDLES` are independent domain suites that can be partitioned across `--shard=K/N`.
 *
 * Usage:
 *   node test-harnesses/integration.mjs                  # world + all domain bundles
 *   node test-harnesses/integration.mjs --world-only     # prerequisite world bundle only
 *   node test-harnesses/integration.mjs --shard=1/2      # domain shard 1 of 2 (after --world-only)
 *   node test-harnesses/integration.mjs --list           # print JSON plan (no DB/MJAPI required)
 *   node test-harnesses/integration.mjs people           # single bundle
 *   node test-harnesses/integration.mjs people.P1        # single check
 */
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import dotenv from 'dotenv';

const here = path.dirname(fileURLToPath(import.meta.url));
dotenv.config({ path: path.resolve(here, '..', '.env'), quiet: true });
dotenv.config({ path: path.resolve(here, '../../MJ/.env'), quiet: true });

process.env.MJ_INTEGRATION_TEST = '1';
process.env.RUN_MUTATION_TESTS = process.env.RUN_MUTATION_TESTS ?? '1';

export const WORLD_BUNDLES = ['common-world'];

export const DOMAIN_BUNDLES = [
    'people',
    'organizations',
    'contacts-addresses',
    'relationships',
    'activities',
    'party-lookup',
    'sender-identities',
];

export const ALL_BUNDLES = [...WORLD_BUNDLES, ...DOMAIN_BUNDLES];

/**
 * Bundles that pass only on a specially started host, so a run with no arguments skips them with
 * the reason instead of failing every check. Name one to run it.
 */
const OPT_IN_BUNDLES = {
    'activity-sync': 'needs an MJAPI started with ACTIVITY_SYNC_SANDBOX_DIR (packages/IntegrationTests/README.md)',
};

export function ParseShardSpec(spec) {
    if (typeof spec !== 'string' || !/^\d+\/\d+$/.test(spec.trim())) {
        return { error: `Invalid --shard spec '${String(spec)}'. Expected K/N (1-indexed), e.g. 1/2.` };
    }
    const [idxStr, totalStr] = spec.trim().split('/');
    const index = Number(idxStr);
    const total = Number(totalStr);
    if (!Number.isInteger(index) || !Number.isInteger(total) || total < 1 || index < 1 || index > total) {
        return { error: `Invalid --shard bounds '${spec}': index must satisfy 1 <= index <= total.` };
    }
    return { index, total };
}

export function PartitionBundles(bundles, shard) {
    if (!shard) return [...bundles];
    return bundles.filter((_, idx) => idx % shard.total === shard.index - 1);
}

function parseCliArgs(argv) {
    const only = [];
    let listOnly = false;
    let worldOnly = false;
    let shard = null;

    for (let i = 0; i < argv.length; i++) {
        const arg = argv[i];
        if (arg === '--list') {
            listOnly = true;
        } else if (arg === '--world-only') {
            worldOnly = true;
        } else if (arg === '--shard') {
            const val = argv[i + 1];
            if (!val || val.startsWith('-')) {
                console.error('--shard requires a K/N value (e.g. --shard 1/2).');
                process.exit(2);
            }
            const parsed = ParseShardSpec(val);
            if (parsed.error) {
                console.error(parsed.error);
                process.exit(2);
            }
            shard = parsed;
            i++;
        } else if (arg.startsWith('--shard=')) {
            const parsed = ParseShardSpec(arg.slice('--shard='.length));
            if (parsed.error) {
                console.error(parsed.error);
                process.exit(2);
            }
            shard = parsed;
        } else if (arg.startsWith('-')) {
            console.error(`Unknown option: ${arg}`);
            process.exit(2);
        } else {
            only.push(arg);
        }
    }

    if (worldOnly && shard) {
        console.error('--world-only cannot be combined with --shard.');
        process.exit(2);
    }

    return { only, listOnly, worldOnly, shard };
}

const { only, listOnly, worldOnly, shard } = parseCliArgs(process.argv.slice(2));
const requested = only.length
    ? only
    : worldOnly
        ? WORLD_BUNDLES
        : shard
            ? PartitionBundles(DOMAIN_BUNDLES, shard)
            : ALL_BUNDLES;

if (listOnly) {
    console.log(JSON.stringify({
        worldBundles: WORLD_BUNDLES,
        domainBundles: DOMAIN_BUNDLES,
        shard: shard ? `${shard.index}/${shard.total}` : null,
        worldOnly,
        selected: requested,
    }, null, 2));
    process.exit(0);
}

const { bootstrapIntegrationClient } = await import('@memberjunction/testing-integration/client');
const { Metadata } = await import('@memberjunction/core');
const { IntegrationCheckRegistry } = await import('@memberjunction/testing-integration/registry');

await bootstrapIntegrationClient();
await import('../packages/IntegrationTests/dist/index.js');

const provider = Metadata.Provider;
const user = provider.CurrentUser;
if (!user) {
    console.error('GraphQL provider has no CurrentUser — check MJ_API_KEY and that MJAPI is running.');
    process.exit(1);
}

const ctx = {
    User: user,
    Provider: provider,
    Schema: process.env.MJ_CORE_SCHEMA || '__mj',
    Storage: undefined,
};

const registry = IntegrationCheckRegistry.Instance;
let pass = 0;
let fail = 0;
const failures = [];

const shardBanner = shard ? ` [shard ${shard.index}/${shard.total}]` : worldOnly ? ' [world-only]' : '';
console.log(`\n  Common integration${shardBanner} (GraphQL → ${process.env.MJAPI_URL ?? `http://localhost:${process.env.GRAPHQL_PORT ?? 4000}`})`);
console.log(`  user: ${user.Email ?? user.Name ?? user.ID}\n`);
if (!only.length && !worldOnly && !shard) {
    for (const [bundle, reason] of Object.entries(OPT_IN_BUNDLES)) {
        console.log(`  skip ${bundle.padEnd(32)} not in the default run: ${reason}; run it by name`);
    }
}

for (const request of requested) {
    const [bundle, localId] = request.includes('.') ? request.split('.') : [request, null];
    const checks = registry.GetBundle(bundle).filter((c) => !localId || c.Id === request);
    if (checks.length === 0) {
        console.error(`  unknown bundle/check: ${request}`);
        fail += 1;
        failures.push(request);
        continue;
    }
    const life = registry.GetLifecycle(bundle);
    if (life?.Setup) await life.Setup(ctx);
    try {
        for (const check of checks) {
            const started = Date.now();
            try {
                await check.Fn(ctx);
                const ms = Date.now() - started;
                console.log(`  ok   ${check.Id.padEnd(32)} ${ms}ms  ${check.Name}`);
                pass += 1;
            } catch (err) {
                const ms = Date.now() - started;
                const message = err instanceof Error ? err.message : String(err);
                console.error(`  FAIL ${check.Id.padEnd(32)} ${ms}ms  ${message}`);
                if (process.env.IT_VERBOSE === '1' && err instanceof Error && err.stack) {
                    console.error(err.stack);
                }
                fail += 1;
                failures.push(check.Id);
            }
        }
    } finally {
        if (life?.Teardown) await life.Teardown(ctx);
    }
}

console.log(`\n  ${pass} passed / ${fail} failed\n`);
if (pass === 0 && fail === 0) {
    console.error('  ERROR: 0 integration checks executed (vacuous pass prevented).');
    process.exit(1);
}
process.exit(fail === 0 ? 0 : 1);
