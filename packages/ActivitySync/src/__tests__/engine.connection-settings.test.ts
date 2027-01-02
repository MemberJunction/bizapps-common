import { createInMemoryLockProvider } from './lock-mock.js';
/**
 * The engine's half of two connection settings from #518: `Settings.Visibility` (who may see synced rows)
 * and `Settings.Consent.StandingIgnoresSensitivity` (standing consent ignores the Private mark).
 *
 * The failures worth pinning are wiring failures: a setting parsed correctly and then not handed to the
 * writer, the transport, the cascade or withdrawal, so one of them quietly applies the old rule. And a
 * Visibility nobody can read must stop the run before the mailbox is read, so no row is written under it.
 */
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import type { IMetadataProvider, UserInfo } from '@memberjunction/core';
import { MJGlobal } from '@memberjunction/global';

const CONN = '3f2504e0-4f89-41d3-9a0c-0305e82c3301';
const TYPE = '9a1f8c22-51de-4f0a-9e77-2b6d0a4c1f31';
const SET = '420c4a2f-a307-468b-aaf4-af85d98ff02e';
let boundSets: string[] | null = [];
const OWNER = '7c9e6679-7425-40de-944b-e07fc1f90ae7';

let connectionRow: Record<string, unknown> = {};
let typeRow: Record<string, unknown> = {};

vi.mock('@memberjunction/core', () => ({
    RunView: class {
        public async RunView(params: { EntityName?: string }) {
            const name = params.EntityName ?? '';
            if (name === 'MJ_BizApps_Common: Activity Sync Connections') return { Success: true, Results: [connectionRow] };
            if (name === 'MJ_BizApps_Common: Activity Sync Provider Types') return { Success: true, Results: [typeRow] };
            if (name === 'MJ_BizApps_Common: Activity Sync Connection Rule Sets') {
                return { Success: boundSets !== null, Results: (boundSets ?? []).map(ActivitySyncRuleSetID => ({ ActivitySyncRuleSetID })) };
            }
            return { Success: true, Results: [] };
        }
    },
    LogError: () => undefined,
}));

import { RegisterActivityRedactionRules } from '../content-redaction.js';
import { ActivitySyncEngine } from '../ActivitySyncEngine.js';
import { BaseActivityConsentSource, type StandingConsent } from '../BaseActivityConsentSource.js';
import { PROP_MESSAGE_CLASS, PROP_SENSITIVITY, type ConsentPolicy } from '../consent.js';
import type { ConsentIntake, GatherResult, WithdrawResult } from '../consent-intake.js';
import type { IdentityResolver, IdentityResolution } from '../identity.js';
import { FixtureActivitySyncProvider } from '../providers/FixtureActivitySyncProvider.js';
import type { NormalizedItem } from '../types.js';
import type { ActivityWriter, WriteActivityInput } from '../writer.js';

class OwnedAccounts extends BaseActivityConsentSource {
    public async StandingConsent(): Promise<StandingConsent> {
        return { Domains: [{ Domain: 'acme.test', Label: 'Acme Corp' }], Issues: [] };
    }
}
MJGlobal.Instance.ClassFactory.Register(BaseActivityConsentSource, OwnedAccounts, 'Test.Settings518');

function mail(id: string, sensitivity: string | null = null): NormalizedItem {
    const props = [{ id: PROP_MESSAGE_CLASS, value: 'IPM.Note' }, ...(sensitivity ? [{ id: PROP_SENSITIVITY, value: sensitivity }] : [])];
    return {
        ExternalID: id,
        ExternalThreadID: null,
        TypeCode: 'Email',
        Subject: 'Quote',
        Body: null,
        StartedAt: new Date('2026-11-05T10:00:00Z'),
        EndedAt: null,
        Participants: [
            { Address: 'buyer@acme.test', Name: null, Role: 'From', IdentityKind: 'Email' },
            { Address: 'rep@tenant.test', Name: null, Role: 'To', IdentityKind: 'Email' },
        ],
        HasAttachments: false,
        Location: null,
        Direction: 'Inbound',
        Cancelled: false,
        Raw: { internetMessageId: id, categories: [], singleValueExtendedProperties: props },
    };
}

function recordingEntity() {
    const row: Record<string, unknown> = {};
    return new Proxy(row, {
        get(target, prop: string) {
            if (prop === 'NewRecord') return () => undefined;
            if (prop === 'Load') return async () => true;
            if (prop === 'Save') return async () => true;
            if (prop === 'LatestResult') return {};
            if (prop === 'ID') return 'row-1';
            return target[prop];
        },
        set(target, prop: string, value) {
            target[prop] = value;
            return true;
        },
    });
}

async function run(settings: object, items: NormalizedItem[], dryRun = false) {
    connectionRow = {
        ID: CONN, Status: 'Active', Provider: 'Microsoft365', Mailbox: 'rep@tenant.test', OwnerUserID: OWNER,
        StartAt: null, EndAt: null, LastSyncAt: null, ActivitySyncProviderTypeID: TYPE,
        SkippedContentPolicy: null, EncryptionKeyID: null, Settings: JSON.stringify(settings),
    };
    typeRow = {
        ID: TYPE, Code: 'Microsoft365', DriverClass: 'Microsoft365', DefaultQualificationPolicy: 'Exclude',
        CalendarDriverClass: null, IsActive: true, DefaultSkippedContentPolicy: null, DefaultEncryptionKeyID: null,
    };
    const resolution: IdentityResolution = { LookupFailed: false, Resolved: [], Unresolved: [], Known: new Map() };
    const resolver = { Resolve: async () => resolution } as unknown as IdentityResolver;
    const writes: WriteActivityInput[] = [];
    const writer = {
        Write: async (input: WriteActivityInput) => {
            writes.push(input);
            return { Success: true, AlreadyPresent: false, ActivityID: 'act-1', Issues: [] };
        },
    } as unknown as ActivityWriter;
    const withdrawPolicies: ConsentPolicy[] = [];
    const intake = {
        Gather: async (_p: unknown, _q: unknown, batch: readonly NormalizedItem[]): Promise<GatherResult> =>
            ({ Items: [...batch], Prior: new Map(), Issues: [], SweptThrough: null }),
        Withdraw: async (...args: unknown[]): Promise<WithdrawResult> => {
            withdrawPolicies.push(args[3] as ConsentPolicy);
            return { Withdrawn: 0, Unknown: 0, Issues: [], Revoked: [] };
        },
    } as unknown as ConsentIntake;
    const details: ReturnType<typeof recordingEntity>[] = [];
    const provider = Object.assign({} as IMetadataProvider, {
        Entities: [], ...createInMemoryLockProvider().sql,
        GetEntityObject: async (name: string) => {
            const row = recordingEntity();
            if (name === 'MJ_BizApps_Common: Activity Sync Run Details') details.push(row);
            return row;
        },
    });
    const plugin = new FixtureActivitySyncProvider(items, 'Message');
    const engine = new ActivitySyncEngine(resolver, writer, undefined, null, null, intake);
    const result = await engine.Run(CONN, { DryRun: dryRun, TriggerType: 'Manual', Limit: 10 }, provider, { ID: 'user-1' } as UserInfo, plugin);
    return { result, writes, plugin, withdrawPolicies, details };
}

const STANDING = { Mode: 'Tagged', Tag: 'CRM', SkipTag: 'No CRM', Sources: ['Test.Settings518'] };

describe('ActivitySyncEngine: Settings.Visibility', () => {
    it('writes Private when the setting is absent', async () => {
        const { writes } = await run({ Consent: STANDING }, [mail('<m1@x>')]);
        expect(writes.map((w) => w.Visibility)).toEqual(['Private']);
    });

    it('writes Internal when the connection asks for it', async () => {
        const { result, writes } = await run({ Consent: STANDING, Visibility: 'Internal' }, [mail('<m1@x>')]);
        expect(result.Success, result.Issues.join(' | ')).toBe(true);
        expect(writes.map((w) => w.Visibility)).toEqual(['Internal']);
    });

    it('an unknown value stops the run before the mailbox is read: nothing is fetched or written', async () => {
        const { result, writes, plugin } = await run({ Consent: STANDING, Visibility: 'Everyone' }, [mail('<m1@x>')]);
        expect(result.Success).toBe(false);
        expect(result.Issues.join(' ')).toMatch(/Settings\.Visibility.*"Everyone"/);
        expect(plugin.Calls).toHaveLength(0);
        expect(writes).toEqual([]);
    });
});

describe('ActivitySyncEngine: Settings.Consent.StandingIgnoresSensitivity', () => {
    beforeEach(() => undefined);

    it('captures Private mail on an owned-account domain, and tells the transport and withdrawal', async () => {
        const { result, writes, plugin, withdrawPolicies } = await run({ Consent: { ...STANDING, StandingIgnoresSensitivity: true } }, [mail('<m1@x>', '2')]);
        expect(result.Success, result.Issues.join(' | ')).toBe(true);
        expect(writes.map((w) => w.Item.ExternalID)).toEqual(['<m1@x>']);
        expect(plugin.Calls[0]).toMatchObject({ ReadPrivateMarks: true, StandingIgnoresSensitivity: true });
        expect(withdrawPolicies[0]?.StandingIgnoresSensitivity).toBe(true);
    });

    it('without it, the same mail is refused and the transport is asked for the mark', async () => {
        const { writes, plugin } = await run({ Consent: STANDING }, [mail('<m1@x>', '2')]);
        expect(writes).toEqual([]);
        expect(plugin.Calls[0]).toMatchObject({ ReadPrivateMarks: true, StandingIgnoresSensitivity: false });
    });
});

describe('included content redaction', () => {
    afterEach(() => {
        RegisterActivityRedactionRules(null);
        boundSets = [];
    });

    it('refreshes rule set bindings for each run, including consent-based inclusion', async () => {
        RegisterActivityRedactionRules([{ Phrase: 'Quote', ActivitySyncRuleSetID: SET }]);
        const unbound = await run({ Consent: STANDING }, [mail('<first@x>')]);
        expect(unbound.writes[0].Item.Subject).toBe('Quote');
        boundSets = [SET.toUpperCase()];
        const bound = await run({ Consent: STANDING }, [mail('<second@x>')]);
        expect(bound.writes[0].Item.Subject).toBe('[redacted]');
    });

    it('fails without persisting the fetched content or advancing the cursor if bindings cannot be read', async () => {
        RegisterActivityRedactionRules([{ Phrase: 'Quote', ActivitySyncRuleSetID: SET }]);
        boundSets = null;
        const { result, writes, details } = await run({ Consent: STANDING }, [mail('<m1@x>')]);
        expect(result.Success).toBe(false);
        expect(result.Issues.join(' ')).toMatch(/ConnectionRuleSet lookup failed/);
        expect(writes).toEqual([]);
        expect(details).toEqual([]);
        expect(result.WatermarkAdvancedTo).toBeNull();
    });

    it.each(['None', 'Snippet', 'Full'])('applies before the writer and preserves StoreBody %s', async (policy) => {
        RegisterActivityRedactionRules([{ Phrase: 'medical' }]);
        const item = mail('<m1@x>');
        item.Subject = 'Medical appointment';
        item.Body = 'Confidential medical report';
        item.Raw['nested'] = [{ preview: item.Body }];
        const { result, writes, details } = await run({ Consent: STANDING, StoreBody: policy }, [item]);
        expect(result.Success, result.Issues.join(' | ')).toBe(true);
        expect(writes[0]).toMatchObject({
            StoreBody: policy, Visibility: 'Private',
            Item: { Subject: '[redacted]', Body: '[redacted]', Raw: { internetMessageId: item.ExternalID } },
        });
        expect(details[0]).toMatchObject({ Decision: 'Included', DecidedByStage: 'Consent' });
        expect(details[0].Reason).toContain('Redacted Subject, Body');
        expect(JSON.stringify({ writes, details, result })).not.toMatch(/medical|Confidential/i);
        expect(item.Subject).toBe('Medical appointment');
    });

    it('reports only field names on a dry run and leaves exclusions alone', async () => {
        RegisterActivityRedactionRules([{ Phrase: 'Quote' }]);
        const { writes, details, result } = await run({ Consent: STANDING }, [mail('<m1@x>'), mail('<m2@x>', '2')], true);
        expect(writes).toEqual([]);
        expect(details[0]).toMatchObject({ Decision: 'WouldInclude', Reason: expect.stringContaining('Would redact Subject') });
        expect(details[1]).toMatchObject({ Decision: 'WouldExclude', Reason: expect.not.stringContaining('Would redact') });
        expect(JSON.stringify(details)).not.toContain('Quote');
        expect(result.WatermarkAdvancedTo).toBeNull();
    });
});
