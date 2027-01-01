import { createInMemoryLockProvider } from './lock-mock.js';
/**
 * END TO END on MJ 6.2: an untagged email on an owned-account domain, read through the real Graph
 * provider and transport from an MJ whose GetMessages drops $expand, decided by the real consent stages.
 *
 * Before the Private-mark probe, every such email was refused ("its Private mark could not be read"),
 * so automatic capture worked for meetings only. The emulated GetMessages is MJ 6.2.x's as the
 * transport sees it: Expand ignored, Filter ANDed into $filter, date bounds applied.
 *
 * The harness is adapted from engine.standing-consent.test.ts: the real engine, provider and transport,
 * with sources, identities, the writer and the consent store stubbed.
 */
import { beforeEach, describe, expect, it, vi } from 'vitest';
import type { IMetadataProvider, UserInfo } from '@memberjunction/core';
import { MJGlobal } from '@memberjunction/global';

const CONN = '3f2504e0-4f89-41d3-9a0c-0305e82c3301';
const TYPE = '9a1f8c22-51de-4f0a-9e77-2b6d0a4c1f31';
const OWNER = '7c9e6679-7425-40de-944b-e07fc1f90ae7';

const saved: Array<Record<string, unknown>> = [];
let connectionRow: Record<string, unknown> = {};
let typeRow: Record<string, unknown> = {};

vi.mock('@memberjunction/core', () => ({
    RunView: class {
        public async RunView(params: { EntityName?: string }) {
            const name = params.EntityName ?? '';
            if (name === 'MJ_BizApps_Common: Activity Sync Connections') return { Success: true, Results: [connectionRow] };
            if (name === 'MJ_BizApps_Common: Activity Sync Provider Types') return { Success: true, Results: [typeRow] };
            return { Success: true, Results: [] };
        }
    },
    LogError: () => undefined,
}));

import { ActivitySyncEngine } from '../ActivitySyncEngine.js';
import { BaseActivityConsentSource, type StandingConsent, type StandingConsentRequest } from '../BaseActivityConsentSource.js';
import {
    EXTENDED_PROPERTY_CONTROL_FILTER,
    ORDINARY_MAIL_FILTER,
    PROBED_ORDINARY,
    PROBED_SENSITIVITY,
    SENSITIVE_MAIL_FILTER,
    type StandingDomains,
} from '../consent.js';
import type { ConsentIntake, GatherResult, WithdrawResult } from '../consent-intake.js';
import type { IdentityResolver, IdentityResolution } from '../identity.js';
import { GraphCommunicationTransport, type GraphMessageReader } from '../providers/GraphCommunicationTransport.js';
import { MSGraphActivitySyncProvider } from '../providers/MSGraphActivitySyncProvider.js';
import type { NormalizedItem } from '../types.js';
import type { ActivityWriter } from '../writer.js';

const requests: StandingConsentRequest[] = [];
let answer: () => Promise<StandingConsent> = async () => ({ Domains: [], Issues: [] });

class TestSource extends BaseActivityConsentSource {
    public async StandingConsent(request: StandingConsentRequest): Promise<StandingConsent> {
        requests.push(request);
        return answer();
    }
}
MJGlobal.Instance.ClassFactory.Register(BaseActivityConsentSource, TestSource, 'Test.Owned');

function recordingEntity(sink: Array<Record<string, unknown>>) {
    const row: Record<string, unknown> = {};
    return new Proxy(row, {
        get(target, prop: string) {
            if (prop === 'NewRecord') return () => undefined;
            if (prop === 'Load') return async () => true;
            if (prop === 'Save') return async () => { sink.push({ ...target }); return true; };
            if (prop === 'LatestResult') return {};
            if (prop === 'ID') return 'row-1';
            return target[prop];
        },
        set(target, prop: string, value) { target[prop] = value; return true; },
    });
}

async function run(consent: Record<string, unknown>, reader: GraphMessageReader, connection: Record<string, unknown> = {}) {
    saved.length = 0;
    connectionRow = {
        ID: CONN, Status: 'Active', Provider: 'Microsoft365', Mailbox: 'rep@tenant.test', OwnerUserID: OWNER,
        StartAt: null, EndAt: null, LastSyncAt: null, ActivitySyncProviderTypeID: TYPE,
        SkippedContentPolicy: null, EncryptionKeyID: null, Settings: JSON.stringify({ Consent: consent }),
        ...connection,
    };
    typeRow = {
        ID: TYPE, Code: 'Microsoft365', DriverClass: 'Microsoft365', DefaultQualificationPolicy: 'Exclude',
        CalendarDriverClass: null, IsActive: true, DefaultSkippedContentPolicy: null, DefaultEncryptionKeyID: null,
    };
    const resolution: IdentityResolution = { LookupFailed: false, Resolved: [], Unresolved: [], Known: new Map() };
    const resolver = { Resolve: async () => resolution } as unknown as IdentityResolver;
    const written: string[] = [];
    const writtenRaw = new Map<string, Record<string, unknown>>();
    const writer = {
        Write: async (input: { Item: NormalizedItem }) => { written.push(input.Item.ExternalID); writtenRaw.set(input.Item.ExternalID, input.Item.Raw); return { Success: true, AlreadyPresent: false, ActivityID: 'act-1', Issues: [] }; },
    } as unknown as ActivityWriter;
    const withdrawStanding: StandingDomains[] = [];
    const intake = {
        Gather: async (_p: unknown, _q: unknown, batch: readonly NormalizedItem[]): Promise<GatherResult> =>
            ({ Items: [...batch], Prior: new Map(), Issues: [], SweptThrough: null }),
        Withdraw: async (...args: unknown[]): Promise<WithdrawResult> => {
            withdrawStanding.push(args[7] as StandingDomains);
            return { Withdrawn: 0, Unknown: 0, Issues: [], Revoked: [] };
        },
    } as unknown as ConsentIntake;
    const provider = { Entities: [], ...createInMemoryLockProvider().sql, GetEntityObject: async () => recordingEntity(saved) } as unknown as IMetadataProvider;
    // THE REAL GRAPH PATH: the provider the engine builds for Microsoft365, over the live transport.
    // Only MJ's GetMessages below it is emulated.
    const transport = new GraphCommunicationTransport(
        { ResolveCredential: async () => ({ tenantId: 't', clientId: 'c', clientSecret: 's' }), ResolveProvider: async () => reader },
        undefined,
        () => NOW,
    );
    const plugin = new MSGraphActivitySyncProvider(true, transport);
    const engine = new ActivitySyncEngine(resolver, writer, undefined, null, null, intake);
    const result = await engine.Run(CONN, { DryRun: false, TriggerType: 'Manual', Limit: 10 }, provider, { ID: 'user-1' } as UserInfo, plugin);
    const details = saved.filter((r) => 'Decision' in r);
    const runRow = saved.find((r) => 'Fetched' in r);
    return { result, written, writtenRaw, details, runRow, plugin, withdrawStanding };
}


const NOW = new Date('2026-11-30T12:00:00Z');
const SOURCES = { Mode: 'Tagged', Tag: 'AIDP', SkipTag: 'No AIDP', Sources: ['Test.Owned'] };

/** Graph's message JSON as MJ 6.2 returns it: no singleValueExtendedProperties. */
function graphMail(id: string, from: string, opts: { sensitivity?: number; categories?: string[]; messageClass?: string; conversation?: string } = {}) {
    const when = '2026-11-20T10:00:00Z';
    return {
        graph: {
            id, // the harness's intake passes items through un-rekeyed, so Graph's id is the Message-ID here
            internetMessageId: id,
            conversationId: opts.conversation ?? `conv-${id}`,
            subject: 'Quote',
            bodyPreview: 'Numbers attached',
            receivedDateTime: when,
            sentDateTime: when,
            isDraft: false,
            categories: opts.categories ?? [],
            from: { emailAddress: { address: from } },
            toRecipients: [{ emailAddress: { address: 'rep@tenant.test' } }],
        },
        sensitivity: opts.sensitivity ?? 0,
        messageClass: opts.messageClass ?? 'IPM.Note',
    };
}

function mj62(messages: ReturnType<typeof graphMail>[], probe: 'ok' | 'fails' = 'ok') {
    const filters: Array<string | undefined> = [];
    const GetMessages = async (params: { NumMessages: number; ReceivedAfter?: Date; ReceivedBefore?: Date; ContextData?: { Filter?: string } }) => {
        const filter = params.ContextData?.Filter;
        filters.push(filter);
        const probing = filter === SENSITIVE_MAIL_FILTER;
        const classifying = filter === ORDINARY_MAIL_FILTER;
        if (filter && !probing && !classifying && filter !== EXTENDED_PROPERTY_CONTROL_FILTER) throw new Error(`emulator: unexpected filter ${filter}`);
        if (probing && probe === 'fails') return { Success: false, ErrorMessage: 'Graph 400: BadRequest' };
        const after = params.ReceivedAfter?.getTime();
        const before = params.ReceivedBefore?.getTime();
        const page = messages
            .filter((m) => after === undefined || Date.parse(m.graph.receivedDateTime) >= after)
            .filter((m) => before === undefined || Date.parse(m.graph.receivedDateTime) <= before)
            .filter((m) => !probing || m.sensitivity !== 0)
            .filter((m) => !classifying || m.messageClass === 'IPM.Note')
            .slice(0, params.NumMessages)
            .map((m) => structuredClone(m.graph));
        return { Success: true, SourceData: page, AppliedFilters: { ReceivedAfter: !!params.ReceivedAfter, ReceivedBefore: !!params.ReceivedBefore } };
    };
    return { reader: { GetMessages } as unknown as GraphMessageReader, filters };
}

describe('ActivitySyncEngine on MJ 6.2: automatic email capture through the Private-mark probe', () => {
    beforeEach(() => {
        requests.length = 0;
        answer = async () => ({ Domains: [{ Domain: 'acme.test', Label: 'Acme Corp' }], Issues: [] });
    });

    it('captures plain owned-account email, refuses Private and Confidential, and still honours the tag', async () => {
        const { reader, filters } = mj62([
            graphMail('<plain@x>', 'buyer@acme.test'),
            graphMail('<private@x>', 'buyer@acme.test', { sensitivity: 2 }),
            graphMail('<confidential@x>', 'cfo@acme.test', { sensitivity: 3 }),
            graphMail('<tagged-private@x>', 'buyer@acme.test', { sensitivity: 2, categories: ['AIDP'] }),
            graphMail('<stranger@x>', 'pat@other.test'),
        ]);
        const { result, written, details } = await run(SOURCES, reader);

        expect(result.Success, result.Issues.join(' | ')).toBe(true);
        expect(filters).toContain(SENSITIVE_MAIL_FILTER);
        // Plain owned-account mail: captured with no tag. This is what was impossible on 6.2.
        // The tagged Private message: captured, because the tag is the owner's explicit choice.
        expect(written.sort()).toEqual(['<plain@x>', '<tagged-private@x>']);
        const detail = (id: string) => details.find((d) => d.ExternalID === id);
        expect(detail('<plain@x>')).toMatchObject({ Decision: 'Included', DecidedByStage: 'Consent', Reason: 'Standing consent: acme.test (Acme Corp)' });
        expect(detail('<private@x>')).toMatchObject({ Decision: 'Excluded', Reason: expect.stringMatching(/marked Personal\/Private\/Confidential/) });
        expect(detail('<confidential@x>')).toMatchObject({ Decision: 'Excluded', Reason: expect.stringMatching(/marked Personal\/Private\/Confidential/) });
        expect(detail('<stranger@x>')).toMatchObject({ Decision: 'Excluded' });
    });

    it('the payload handed to the writer (stored as Activity.Details) records how the mark was read', async () => {
        const { reader } = mj62([graphMail('<plain@x>', 'buyer@acme.test')]);
        const { written, writtenRaw } = await run(SOURCES, reader);
        expect(written).toEqual(['<plain@x>']);
        expect(writtenRaw.get('<plain@x>')?.[PROBED_SENSITIVITY]).toBe('Normal');
        expect(writtenRaw.get('<plain@x>')?.[PROBED_ORDINARY]).toBe('Ordinary');
    });

    // Found live, 2026-12-01: a Private email to an owned-account address bounced, and the bounce (its
    // own Message-ID, normal sensitivity, quoting the original) was captured by standing consent.
    it('standing consent never captures a bounce or an automatic reply; a tag still does', async () => {
        const { reader, filters } = mj62([
            graphMail('<private@x>', 'rep@tenant.test', { sensitivity: 2, conversation: 'conv-1' }),
            graphMail('<bounce@x>', 'postmaster@acme.test', { messageClass: 'REPORT.IPM.Note.NDR', conversation: 'conv-1' }),
            graphMail('<ooo@x>', 'buyer@acme.test', { messageClass: 'IPM.Note.Rules.OofTemplate.Microsoft' }),
            graphMail('<tagged-receipt@x>', 'buyer@acme.test', { messageClass: 'REPORT.IPM.Note.IPNRN', categories: ['AIDP'] }),
            graphMail('<plain@x>', 'buyer@acme.test'),
        ]);
        const { result, written, details } = await run(SOURCES, reader);

        expect(result.Success, result.Issues.join(' | ')).toBe(true);
        expect(filters).toContain(ORDINARY_MAIL_FILTER);
        // The tagged receipt is captured: on 6.2 its class cannot be read to block it, and the tag is
        // the owner's explicit choice. Everything else automatic is refused by standing consent.
        expect(written.sort()).toEqual(['<plain@x>', '<tagged-receipt@x>']);
        for (const id of ['<bounce@x>', '<ooo@x>']) {
            expect(details.find((d) => d.ExternalID === id)).toMatchObject({ Decision: 'Excluded', DecidedByStage: 'Consent', Reason: expect.stringMatching(/not an ordinary email/) });
        }
    });

    /**
     * A probe that failed once (throttled, a message moved mid-probe) leaves owned-account mail
     * UNDECIDED, not excluded. Counting it excluded let the watermark pass it, so the next run never read
     * it again: one transient Graph error lost that mail for good. Found in review of #506.
     */
    it('when Graph refuses the probe, no untagged email is captured, the tag still works, and the watermark holds so the next run retries', async () => {
        const { reader } = mj62([
            graphMail('<plain@x>', 'buyer@acme.test'),
            graphMail('<tagged@x>', 'buyer@acme.test', { categories: ['AIDP'] }),
            graphMail('<stranger@x>', 'pat@other.test'),
        ], 'fails');
        const { result, written, details } = await run(SOURCES, reader);

        expect(written).toEqual(['<tagged@x>']);
        expect(details.find((d) => d.ExternalID === '<plain@x>')).toMatchObject({ Decision: 'Failed', Reason: expect.stringMatching(/could not be read/) });
        // Mail standing consent does not cover is decided as before: no mark is needed to exclude it.
        expect(details.find((d) => d.ExternalID === '<stranger@x>')).toMatchObject({ Decision: 'Excluded' });
        expect(result.Failed).toBe(1);
        expect(result.WatermarkAdvancedTo ?? null).toBeNull();
        expect(result.Issues.join(' ')).toMatch(/Could not read the Private mark.*BadRequest/);
    });
});
