/**
 * The Graph transport seam — what reaches the network, and what happens when it cannot.
 *
 * WHY THIS FILE MATTERS MORE THAN ITS SIZE SUGGESTS. `MSGraphActivitySyncProvider` used to return
 * `Payloads: []` from both of its branches. Every test passed, and the fact that no credential was
 * configured anywhere went unnoticed for weeks, because nothing exercised the path that needs one.
 * These tests are written so that a return to that state FAILS: several of them assert that the
 * provider throws or refuses, which an implementation returning a cheerful empty batch cannot do.
 *
 * The distinction being defended throughout is between "looked, found nothing" — an empty batch,
 * a successful sync — and "could not look", which must surface as a failure and preserve the
 * watermark. Collapsing those two is the recurring defect this package keeps designing against.
 */
import { afterEach, describe, expect, it, vi } from 'vitest';

import {
    GraphCommunicationTransport,
    GRAPH_COMMUNICATION_PROVIDER,
    GRAPH_CREDENTIAL_TYPE,
    MJGraphTransportDeps,
    type GraphMessageReader,
    type GraphServicePrincipal,
} from '../providers/GraphCommunicationTransport.js';
import {
    HostActivityTransportFactory,
    RegisterActivityTransportFactory,
} from '../providers/MessageTransport.js';
import { RecordedMessageTransport } from '../providers/RecordedMessageTransport.js';
import {
    LIVE_GRAPH_REFUSAL,
    MSGraphActivitySyncProvider,
    NO_CREDENTIAL_REF_REFUSAL,
    NO_TRANSPORT_REFUSAL,
} from '../providers/MSGraphActivitySyncProvider.js';
import type { UserInfo } from '@memberjunction/core';

import {
    EXTENDED_PROPERTY_CONTROL_FILTER,
    MarkUnreadable,
    ORDINARY_MAIL_FILTER,
    PROBED_ORDINARY,
    PROBED_SENSITIVITY,
    SENSITIVE_MAIL_FILTER,
    StandingRefusal,
} from '../consent.js';
import type { ActivitySourceQuery } from '../types.js';

const CREDENTIAL: GraphServicePrincipal = {
    tenantId: 'tenant-1',
    clientId: 'client-1',
    clientSecret: 'secret-1',
};

const QUERY: ActivitySourceQuery = { Mailbox: 'rep@example.com', Since: null, Limit: 50 };

/** One real-shaped Graph message. Fields are the ones GraphMessageMapper actually reads. */
const GRAPH_MESSAGE = {
    id: 'AAMkAG',
    conversationId: 'conv-1',
    subject: 'Renewal terms',
    bodyPreview: 'As discussed',
    receivedDateTime: '2026-08-30T09:00:00Z',
    sentDateTime: '2026-08-30T09:00:00Z',
    from: { emailAddress: { name: 'Customer', address: 'buyer@customer.com' } },
    toRecipients: [{ emailAddress: { address: 'rep@example.com' } }],
};

function readerReturning(result: Record<string, unknown>): GraphMessageReader {
    return { GetMessages: vi.fn().mockResolvedValue(result) } as unknown as GraphMessageReader;
}

function liveTransport(reader: GraphMessageReader, credential: GraphServicePrincipal = CREDENTIAL) {
    return new GraphCommunicationTransport({
        ResolveCredential: async () => credential,
        ResolveProvider: async () => reader,
    });
}

describe('GraphCommunicationTransport — the live path', () => {
    it('asks MJ for the mailbox named in the query, bounded by the query limit', async () => {
        const reader = readerReturning({ Success: true, SourceData: [GRAPH_MESSAGE] });
        await liveTransport(reader).Fetch(QUERY);

        const [params, credentials] = (reader.GetMessages as ReturnType<typeof vi.fn>).mock.calls[0];
        expect(params.Identifier).toBe('rep@example.com');
        expect(params.NumMessages).toBe(50);
        // The credential is PASSED, never held. If this ever stops being forwarded, MJ silently
        // falls back to environment variables and reads whatever mailbox those point at.
        expect(credentials).toEqual({
            ...CREDENTIAL,
            accountEmail: 'rep@example.com',
            disableEnvironmentFallback: true,
        });
        // MJ's MSGraphProvider validates accountEmail alongside the three service-principal
        // fields before it makes any request. It must be the mailbox from the QUERY: dropping it
        // fails every live call on a host without AZURE_ACCOUNT_EMAIL, and any fixed value would
        // be wrong for every connection but one.
        expect(credentials.accountEmail).toBe(QUERY.Mailbox);
        // And the host's AZURE_* variables must never be able to fill a gap in the credential —
        // that is the difference between "fails on the missing field" and "reads someone else's
        // mailbox".
        expect(credentials.disableEnvironmentFallback).toBe(true);
    });

    it('returns Graph’s own payloads, not MJ’s normalized Messages', async () => {
        // GetMessages sets `To` from replyTo[0], which is right for replying and wrong for recording
        // who a message was addressed to. Taking Messages here would quietly corrupt participants.
        const reader = readerReturning({
            Success: true,
            SourceData: [GRAPH_MESSAGE],
            Messages: [{ From: 'x', To: 'wrong@example.com', Body: 'lossy' }],
        });
        const batch = await liveTransport(reader).Fetch(QUERY);
        // Graph's fields verbatim. (A caller that needs the Private mark asks for it; see 'the Private
        // mark on MJ 6.2' below.)
        expect(batch.Payloads).toEqual([GRAPH_MESSAGE]);
    });

    it('treats a missing SourceData as an empty batch rather than throwing', async () => {
        const batch = await liveTransport(readerReturning({ Success: true })).Fetch(QUERY);
        expect(batch.Payloads).toEqual([]);
        expect(batch.Issues).toEqual([]);
    });

    describe('failures surface as failures', () => {
        it('THROWS when Graph reports failure, rather than returning an empty batch', async () => {
            // The distinction this package exists to preserve: an empty batch means "the mailbox had
            // nothing", which would clear LastError and advance the watermark past mail we never saw.
            const reader = readerReturning({ Success: false, ErrorMessage: 'Forbidden' });
            await expect(liveTransport(reader).Fetch(QUERY)).rejects.toThrow(/Forbidden/);
        });

        it('throws with the mailbox named when Graph gives no reason at all', async () => {
            const reader = readerReturning({ Success: false });
            await expect(liveTransport(reader).Fetch(QUERY)).rejects.toThrow(/rep@example\.com/);
        });

        it('refuses an incomplete credential and NAMES the missing fields', async () => {
            const reader = readerReturning({ Success: true, SourceData: [] });
            const partial = { tenantId: 'tenant-1', clientId: '', clientSecret: '   ' } as GraphServicePrincipal;
            await expect(liveTransport(reader, partial).Fetch(QUERY)).rejects.toThrow(/clientId, clientSecret/);
        });

        it('never puts a credential VALUE in the error it throws', async () => {
            const reader = readerReturning({ Success: true, SourceData: [] });
            const partial = { tenantId: 'tenant-1', clientId: '', clientSecret: '' } as GraphServicePrincipal;
            const error = await liveTransport(reader, partial)
                .Fetch(QUERY)
                .catch((e: Error) => e);
            expect((error as Error).message).toContain(GRAPH_CREDENTIAL_TYPE);
            expect((error as Error).message).not.toContain('tenant-1');
        });

        it('does not call Graph at all when the credential is incomplete', async () => {
            const reader = readerReturning({ Success: true, SourceData: [] });
            const partial = { tenantId: '', clientId: '', clientSecret: '' } as GraphServicePrincipal;
            await liveTransport(reader, partial).Fetch(QUERY).catch(() => undefined);
            expect(reader.GetMessages).not.toHaveBeenCalled();
        });
    });

    it('warns when a capped read may have left mail behind', async () => {
        // A provider that reports no applied date bound leaves Limit as the only bound. Hitting it
        // while a watermark is set means the pass is incomplete, and saying so is the whole point.
        const payloads = Array.from({ length: 5 }, (_, i) => ({ ...GRAPH_MESSAGE, id: `m-${i}` }));
        const reader = readerReturning({ Success: true, SourceData: payloads });
        const batch = await liveTransport(reader).Fetch({ ...QUERY, Since: new Date('2026-08-01'), Limit: 5 });
        expect(batch.Issues.join(' ')).toMatch(/may remain unread/i);
    });

    it('stays quiet when the read was not capped', async () => {
        const reader = readerReturning({ Success: true, SourceData: [GRAPH_MESSAGE] });
        const batch = await liveTransport(reader).Fetch({ ...QUERY, Since: new Date('2026-08-01'), Limit: 50 });
        expect(batch.Issues).toEqual([]);
    });
});

describe('MJGraphTransportDeps — resolving the two collaborators', () => {
    it('names the REGISTRATION as the problem when the provider is absent', async () => {
        // Not a credential problem. Saying which keeps an operator from hunting for a secret that is
        // present and correct.
        const deps = MJGraphTransportDeps({
            CredentialName: 'Graph',
            GetCredentialEngine: () => ({ getCredential: async <T>() => ({ values: CREDENTIAL as unknown as T }) }),
            GetCommunicationProvider: () => null,
        });
        await expect(deps.ResolveProvider()).rejects.toThrow(new RegExp(GRAPH_COMMUNICATION_PROVIDER));
        await expect(deps.ResolveProvider()).rejects.toThrow(/not registered/i);
    });

    it('asks for the provider by the name MJ registers it under', async () => {
        const get = vi.fn().mockReturnValue(readerReturning({ Success: true }));
        const deps = MJGraphTransportDeps({
            CredentialName: 'Graph',
            GetCredentialEngine: () => ({ getCredential: async <T>() => ({ values: CREDENTIAL as unknown as T }) }),
            GetCommunicationProvider: get,
        });
        await deps.ResolveProvider();
        expect(get).toHaveBeenCalledWith('Microsoft Graph');
    });

    it('passes the credential NAME through to the engine', async () => {
        const getCredential = vi.fn().mockResolvedValue({ values: CREDENTIAL });
        const deps = MJGraphTransportDeps({
            CredentialName: 'BizApps Graph Reader',
            GetCredentialEngine: () => ({ getCredential }),
            GetCommunicationProvider: () => readerReturning({ Success: true }),
        });
        await deps.ResolveCredential();
        expect(getCredential).toHaveBeenCalledWith('BizApps Graph Reader', expect.anything());
    });

    it('throws rather than returning undefined values', async () => {
        const deps = MJGraphTransportDeps({
            CredentialName: 'Graph',
            GetCredentialEngine: () => ({ getCredential: async () => ({ values: undefined }) }) as never,
            GetCommunicationProvider: () => readerReturning({ Success: true }),
        });
        await expect(deps.ResolveCredential()).rejects.toThrow(/no values/i);
    });
});

describe('RecordedMessageTransport — the replay path', () => {
    const recorded = new RecordedMessageTransport([
        { Mailbox: 'Rep@Example.com', Payloads: [GRAPH_MESSAGE], Provenance: 'captured 2026-08-30' },
    ]);

    it('is NEVER live, so a replayed run cannot be written as Integration-sourced', () => {
        // The engine's guard rests on this. If a recording could claim to be live, a demo run would
        // be indistinguishable from a real sync in the database afterwards.
        expect(recorded.IsLive).toBe(false);
    });

    it('matches the mailbox case-insensitively', async () => {
        const batch = await recorded.Fetch(QUERY);
        expect(batch.Payloads).toEqual([GRAPH_MESSAGE]);
    });

    it('always says, in the issues, that nothing was read from Microsoft 365', async () => {
        const batch = await recorded.Fetch(QUERY);
        expect(batch.Issues.join(' ')).toMatch(/REPLAYED, NOT LIVE/);
        expect(batch.Issues.join(' ')).toContain('captured 2026-08-30');
    });

    it('THROWS for an unrecorded mailbox instead of reporting an empty success', async () => {
        // An empty batch would report a successful sync of a mailbox that was never recorded.
        await expect(recorded.Fetch({ ...QUERY, Mailbox: 'nobody@example.com' })).rejects.toThrow(
            /No recorded payloads/i,
        );
    });

    it('names the mailboxes it does have, so the error is actionable', async () => {
        await expect(recorded.Fetch({ ...QUERY, Mailbox: 'nobody@example.com' })).rejects.toThrow(
            /rep@example\.com/,
        );
    });

    it('honours Limit and says how many it withheld', async () => {
        const many = new RecordedMessageTransport([
            {
                Mailbox: 'rep@example.com',
                Payloads: Array.from({ length: 4 }, (_, i) => ({ ...GRAPH_MESSAGE, id: `m-${i}` })),
                Provenance: 'captured',
            },
        ]);
        const batch = await many.Fetch({ ...QUERY, Limit: 2 });
        expect(batch.Payloads).toHaveLength(2);
        expect(batch.Issues.join(' ')).toMatch(/2 were not returned/);
    });
});

describe('MSGraphActivitySyncProvider — the gate around the transport', () => {
    /** FetchRaw and Normalize are protected; the public entry point is Fetch. */
    const fetchVia = (provider: MSGraphActivitySyncProvider, query: ActivitySourceQuery = QUERY) => provider.Fetch(query);

    it('refuses with the tenant-wide warning when live fetch is not opted in', async () => {
        const provider = new MSGraphActivitySyncProvider(false, liveTransport(readerReturning({ Success: true, SourceData: [GRAPH_MESSAGE] })));
        const batch = await fetchVia(provider);
        expect(batch.Items).toEqual([]);
        expect(batch.Issues.join(' ')).toBe(LIVE_GRAPH_REFUSAL);
    });

    it('does not call the transport at all while refused', async () => {
        const reader = readerReturning({ Success: true, SourceData: [GRAPH_MESSAGE] });
        await fetchVia(new MSGraphActivitySyncProvider(false, liveTransport(reader)));
        expect(reader.GetMessages).not.toHaveBeenCalled();
    });

    it('refuses distinctly when live fetch IS opted in but no transport was supplied', async () => {
        const batch = await fetchVia(new MSGraphActivitySyncProvider(true));
        expect(batch.Issues.join(' ')).toBe(NO_TRANSPORT_REFUSAL);
    });

    it('prefers the tenant-wide warning in the DEFAULT construction', async () => {
        // No transport and no opt-in is what someone gets by writing `new MSGraphActivitySyncProvider()`.
        // The useful thing to say there is why live fetch is off, not that a transport is absent.
        const batch = await fetchVia(new MSGraphActivitySyncProvider());
        expect(batch.Issues.join(' ')).toBe(LIVE_GRAPH_REFUSAL);
    });

    describe('a single message must not vanish', () => {
        /**
         * THE REGRESSION. Normalize used to unwrap a one-element Payloads array and hand
         * MapGraphMessages a bare message object, which matches neither shape it accepts — so a
         * mailbox with exactly one new message normalized to nothing and reported a clean, empty,
         * successful sync. One message is the single most likely size of a real incremental pass.
         */
        it('maps exactly ONE payload rather than silently dropping it', async () => {
            const batch = await fetchVia(new MSGraphActivitySyncProvider(false, recordedTransport()));
            expect(batch.Items).toHaveLength(1);
        });

        it('maps two payloads as well, so the fix did not just move the boundary', async () => {
            const two = new RecordedMessageTransport([
                {
                    Mailbox: 'rep@example.com',
                    Payloads: [GRAPH_MESSAGE, { ...GRAPH_MESSAGE, id: 'AAMkAG2', conversationId: 'conv-2' }],
                    Provenance: 'captured',
                },
            ]);
            const batch = await fetchVia(new MSGraphActivitySyncProvider(false, two));
            expect(batch.Items.map((i) => i.ExternalID)).toEqual(['AAMkAG', 'AAMkAG2']);
        });

        it('still accepts a raw Graph response envelope, detected by shape not by length', async () => {
            const enveloped = new RecordedMessageTransport([
                { Mailbox: 'rep@example.com', Payloads: [{ value: [GRAPH_MESSAGE] }], Provenance: 'captured' },
            ]);
            const batch = await fetchVia(new MSGraphActivitySyncProvider(false, enveloped));
            expect(batch.Items).toHaveLength(1);
            expect(batch.Items[0].ExternalID).toBe('AAMkAG');
        });
    });

    it('LETS A RECORDING THROUGH without the live opt-in, because it reaches no mailbox', async () => {
        // The refusal guards against reading mailboxes we are not scoped to. Gating the replay too
        // would make the safe path as awkward as the dangerous one.
        const provider = new MSGraphActivitySyncProvider(false, recordedTransport());
        const batch = await fetchVia(provider);
        expect(batch.Items).toHaveLength(1);
        expect(batch.Items[0].Subject).toBe('Renewal terms');
    });

    it('reports IsLive from the transport, not from the class', () => {
        expect(new MSGraphActivitySyncProvider(true, recordedTransport()).IsLive).toBe(false);
        expect(new MSGraphActivitySyncProvider(true, liveTransport(readerReturning({ Success: true }))).IsLive).toBe(true);
    });

    it('maps a replayed payload through the REAL Graph mapper', async () => {
        // The whole claim of the recorded path: everything but the network hop is the live code.
        const batch = await fetchVia(new MSGraphActivitySyncProvider(false, recordedTransport()));
        const item = batch.Items[0];
        expect(item.ExternalID).toBe('AAMkAG');
        expect(item.ExternalThreadID).toBe('conv-1');
        // Inbound: the mailbox is a recipient, not the sender.
        expect(item.Direction).toBe('Inbound');
        expect(item.Participants.map((p) => p.Address)).toContain('buyer@customer.com');
    });

    it('surfaces a transport throw as a FAILED batch, not an empty one', async () => {
        const reader = readerReturning({ Success: false, ErrorMessage: 'Forbidden' });
        const provider = new MSGraphActivitySyncProvider(true, liveTransport(reader));
        const batch = await fetchVia(provider);
        expect(batch.Failed).toBe(true);
        expect(batch.HighWatermark).toBeNull();
        expect(batch.Issues.join(' ')).toMatch(/Forbidden/);
    });

    function recordedTransport() {
        return new RecordedMessageTransport([
            { Mailbox: 'rep@example.com', Payloads: [GRAPH_MESSAGE], Provenance: 'captured 2026-08-30' },
        ]);
    }
});

describe('Configure — reading CredentialsRef off the connection', () => {
    /**
     * THE COLUMN THAT NOTHING READ. `ActivitySyncConnection.CredentialsRef` describes itself as an
     * MJ Credentials engine key, and no code consumed it — so a connection could name the credential
     * it wanted and be ignored. These assert that it is now read, and that each way of failing to
     * resolve it says something DIFFERENT, because they have different fixes.
     */
    const ctx = (over = {}) => ({
        CredentialsRef: 'BizApps Graph Reader',
        Mailbox: 'rep@example.com',
        DriverClass: 'Microsoft365',
        ...over,
    });

    /**
     * These opt IN to live fetch deliberately. The tenant-wide refusal is checked FIRST and is the
     * right answer when it applies, so a configuration refusal is only reachable once that gate is
     * past. Testing them with the gate shut would assert the gate, not the configuration.
     */
    const fetchIssue = async (p: MSGraphActivitySyncProvider) =>
        (await p.Fetch({ ...QUERY, Since: null })).Issues.join(' ');

    it('builds a transport from the factory, passing it the connection context', async () => {
        const factory = vi.fn().mockReturnValue(recorded());
        const provider = new MSGraphActivitySyncProvider(false, undefined, factory);
        provider.Configure(ctx());

        expect(factory).toHaveBeenCalledWith(
            expect.objectContaining({ CredentialsRef: 'BizApps Graph Reader', Mailbox: 'rep@example.com' }),
        );
        const batch = await provider.Fetch({ ...QUERY, Since: null });
        expect(batch.Items).toHaveLength(1);
    });

    it('refuses with a CredentialsRef-specific message when the connection names none', async () => {
        // The real state of our own connection row today: Status Active, CredentialsRef NULL.
        const provider = new MSGraphActivitySyncProvider(true, undefined, () => recorded());
        provider.Configure(ctx({ CredentialsRef: null }));
        expect(await fetchIssue(provider)).toBe(NO_CREDENTIAL_REF_REFUSAL);
    });

    it('treats a whitespace-only CredentialsRef as absent', async () => {
        const provider = new MSGraphActivitySyncProvider(true, undefined, () => recorded());
        provider.Configure(ctx({ CredentialsRef: '   ' }));
        expect(await fetchIssue(provider)).toBe(NO_CREDENTIAL_REF_REFUSAL);
    });

    it('does not call the factory when there is no CredentialsRef to resolve', async () => {
        const factory = vi.fn().mockReturnValue(recorded());
        new MSGraphActivitySyncProvider(false, undefined, factory).Configure(ctx({ CredentialsRef: null }));
        expect(factory).not.toHaveBeenCalled();
    });

    it('names the MISSING FACTORY distinctly — a different fix from a missing CredentialsRef', async () => {
        const provider = new MSGraphActivitySyncProvider(true);
        provider.Configure(ctx());
        const issue = await fetchIssue(provider);
        expect(issue).toMatch(/no transport factory is registered/i);
        expect(issue).toContain('BizApps Graph Reader');
        expect(issue).not.toBe(NO_CREDENTIAL_REF_REFUSAL);
    });

    it('names a factory that served nothing, rather than reporting a missing transport', async () => {
        const provider = new MSGraphActivitySyncProvider(true, undefined, () => null);
        provider.Configure(ctx());
        expect(await fetchIssue(provider)).toMatch(/served no transport/i);
    });

    it('NEVER replaces a transport given to the constructor', async () => {
        // A database row must not be able to reach in and swap what a caller supplied.
        const factory = vi.fn().mockReturnValue(recorded());
        const provider = new MSGraphActivitySyncProvider(false, recorded(), factory);
        provider.Configure(ctx());
        expect(factory).not.toHaveBeenCalled();
    });

    it('lets a provider that was never configured keep its old refusal', async () => {
        expect(await fetchIssue(new MSGraphActivitySyncProvider(true))).toBe(NO_TRANSPORT_REFUSAL);
    });

    it('is a NO-OP on the base class, so existing providers are untouched', () => {
        const fixture = new RecordedMessageTransport([]);
        expect(() => new MSGraphActivitySyncProvider(false, fixture).Configure(ctx())).not.toThrow();
    });

    function recorded() {
        return new RecordedMessageTransport([
            { Mailbox: 'rep@example.com', Payloads: [GRAPH_MESSAGE], Provenance: 'captured' },
        ]);
    }
});

describe('Configure — reachable in the configuration the ENGINE actually uses', () => {
    /**
     * THE TESTS ABOVE OPT IN TO LIVE FETCH. That is a legitimate way to isolate the configuration
     * refusals, but it leaves the production path unasserted: `ActivitySyncEngine` resolves this
     * provider through `ClassFactory`, which constructs it with NO ARGUMENTS, so `AllowLiveFetch`
     * is false and no factory is ever injected. With the tenant gate returning early, every
     * Configure-time message was unreachable there — the operator was told the Exchange policy was
     * the problem when the real problem was a missing CredentialsRef or a missing factory.
     *
     * These construct the provider the way the engine does and assert BOTH messages surface. They
     * fail against an implementation that returns only the tenant refusal.
     */
    const engineBuilt = () => new MSGraphActivitySyncProvider();
    const ctx = (over = {}) => ({
        CredentialsRef: 'BizApps Graph Reader',
        Mailbox: 'rep@example.com',
        DriverClass: 'Microsoft365',
        ...over,
    });

    it('still reports the tenant-wide refusal FIRST — the security message keeps precedence', async () => {
        const p = engineBuilt();
        p.Configure(ctx({ CredentialsRef: null }));
        const batch = await p.Fetch({ ...QUERY, Since: null });
        expect(batch.Issues[0]).toBe(LIVE_GRAPH_REFUSAL);
    });

    it('ALSO names the missing CredentialsRef, which the tenant refusal does not mention', async () => {
        const p = engineBuilt();
        p.Configure(ctx({ CredentialsRef: null }));
        const batch = await p.Fetch({ ...QUERY, Since: null });
        expect(batch.Issues).toHaveLength(2);
        expect(batch.Issues[1]).toBe(NO_CREDENTIAL_REF_REFUSAL);
    });

    it('ALSO names the missing factory when the connection DOES name a credential', async () => {
        // Setting CredentialsRef in the database and changing nothing else lands here. Without the
        // second issue an operator sees only 'confirm the Application Access Policy', which is the
        // wrong hunt: the policy could be perfect and this would still refuse.
        const p = engineBuilt();
        p.Configure(ctx());
        const batch = await p.Fetch({ ...QUERY, Since: null });
        expect(batch.Issues).toHaveLength(2);
        expect(batch.Issues[1]).toContain('no transport factory is registered');
        expect(batch.Issues[1]).toContain('BizApps Graph Reader');
    });

    it('adds NOTHING for a recorded transport — the demo path stays a single provenance note', async () => {
        const p = new MSGraphActivitySyncProvider(false, new RecordedMessageTransport([
            { Mailbox: 'rep@example.com', Payloads: [GRAPH_MESSAGE], Provenance: 'captured' },
        ]));
        p.Configure(ctx({ CredentialsRef: null }));
        const batch = await p.Fetch({ ...QUERY, Since: null });
        expect(batch.Issues).toHaveLength(1);
        expect(batch.Issues[0]).not.toBe(LIVE_GRAPH_REFUSAL);
        expect(batch.Items).toHaveLength(1);
    });
});

describe('a capped read must not advance the watermark past mail it never fetched', () => {
    /**
     * THE SILENT LOSS THIS PREVENTS. Graph returns newest-first, so when a read hits NumMessages
     * the batch holds the NEWEST N — and its newest item is the newest in the mailbox. Advancing
     * the watermark to it steps over everything between the previous watermark and the OLDEST item
     * returned. That mail is then permanently below the watermark and is never read again, and the
     * run reports success. Re-reading a window costs a de-duplicated pass; losing mail costs the
     * mail. `watermark.ts` already states those are not comparable — this enforces it.
     */
    const SINCE = new Date('2026-08-01T00:00:00Z');
    const msg = (id: string, when: string) => ({ ...GRAPH_MESSAGE, id, receivedDateTime: when, sentDateTime: when });
    const TWO = [msg('m-old', '2026-08-20T09:00:00Z'), msg('m-new', '2026-08-30T09:00:00Z')];

    it('flags the batch as capped when the limit binds and a watermark was in play', async () => {
        const t = liveTransport(readerReturning({ Success: true, SourceData: TWO }));
        const batch = await t.Fetch({ ...QUERY, Since: SINCE, Limit: 2 });
        expect(batch.Capped).toBe(true);
    });

    /**
     * REVERSED, DELIBERATELY. This previously asserted the opposite — that a first sync is not capped,
     * "which has no watermark to strand mail behind". That rationale does not survive contact with a
     * real mailbox, and a live run against one is what exposed it.
     *
     * There is no watermark BEFORE a first run. The run CREATES one: no date bound is sent, so Graph
     * returns the newest `Limit` messages, `ResolveHighWatermark` takes the newest of those for a
     * Message surface, and the next run asks for everything after it. Every message older than that
     * first page is then permanently below the watermark, unread, with the run reporting Success and
     * no issue at all.
     *
     * So the first run is not the safe case — it is the case most likely to overflow a page, and the
     * one where overflowing costs the most.
     */
    it('DOES flag a first sync, which is the run most likely to overflow a page', async () => {
        const t = liveTransport(readerReturning({ Success: true, SourceData: TWO }));
        const batch = await t.Fetch({ ...QUERY, Since: null, Limit: 2 });
        expect(batch.Capped).toBe(true);
        expect(batch.Issues.join(' ')).toMatch(/FIRST run/);
    });

    it('withholds the watermark on a capped FIRST run too, so nothing older is stranded', async () => {
        const t = liveTransport(readerReturning({ Success: true, SourceData: TWO }));
        const provider = new MSGraphActivitySyncProvider(true, t);
        const batch = await provider.Fetch({ ...QUERY, Since: null, Limit: 2 });
        // Without this the watermark becomes 2026-08-30 and the entire history before it is skipped.
        expect(batch.HighWatermark).toBeNull();
    });

    it('does not flag a partial page, which means the mailbox is drained', async () => {
        const t = liveTransport(readerReturning({ Success: true, SourceData: TWO }));
        const batch = await t.Fetch({ ...QUERY, Since: null, Limit: 50 });
        expect(batch.Capped).toBeFalsy();
    });

    it('WITHHOLDS the watermark on a capped batch, so the next pass re-reads the window', async () => {
        const t = liveTransport(readerReturning({ Success: true, SourceData: TWO }));
        const provider = new MSGraphActivitySyncProvider(true, t);
        const batch = await provider.Fetch({ ...QUERY, Since: SINCE, Limit: 2 });
        // Without this the watermark becomes 2026-08-30 and anything between 08-01 and 08-20 that
        // did not fit in the batch is stranded below it forever.
        expect(batch.HighWatermark).toBeNull();
    });

    it('still RETURNS the items it did fetch — only the claim is withheld, not the data', async () => {
        const t = liveTransport(readerReturning({ Success: true, SourceData: TWO }));
        const provider = new MSGraphActivitySyncProvider(true, t);
        const batch = await provider.Fetch({ ...QUERY, Since: SINCE, Limit: 2 });
        expect(batch.Items).toHaveLength(2);
        expect(batch.Failed).toBeFalsy();
    });

    it('advances normally when the read was NOT capped', async () => {
        const t = liveTransport(readerReturning({ Success: true, SourceData: TWO }));
        const provider = new MSGraphActivitySyncProvider(true, t);
        const batch = await provider.Fetch({ ...QUERY, Since: SINCE, Limit: 50 });
        expect(batch.HighWatermark).toEqual(new Date('2026-08-30T09:00:00Z'));
    });
});

describe('the host transport registry — making the seam reachable at all', () => {
    /**
     * WHAT THIS COVERS THAT NOTHING DID. `ActivityTransportFactory` was reachable only as the THIRD
     * constructor argument, and `MJGlobal.ClassFactory` builds plugins with NO arguments. So through
     * `ActivitySyncEngine` — the only path production uses — a factory could never arrive, and every
     * test that exercised one passed it directly to the constructor, which production never does.
     * A seam that is exported, documented and unreachable is the same defect this package keeps
     * being written against, one layer up.
     */
    afterEach(() => {
        RegisterActivityTransportFactory(null); // process-wide state — never leak it between tests
    });

    const ctx = (over = {}) => ({
        CredentialsRef: 'BizApps Graph Reader',
        Mailbox: 'rep@example.com',
        DriverClass: 'Microsoft365',
        ...over,
    });
    const recorded = () =>
        new RecordedMessageTransport([
            { Mailbox: 'rep@example.com', Payloads: [GRAPH_MESSAGE], Provenance: 'captured' },
        ]);

    it('serves no factory until a host registers one', () => {
        expect(HostActivityTransportFactory()).toBeNull();
    });

    it('a provider built the way ClassFactory builds it USES the registered factory', async () => {
        const factory = vi.fn().mockReturnValue(recorded());
        RegisterActivityTransportFactory(factory);

        const provider = new MSGraphActivitySyncProvider(); // no arguments, exactly like the engine
        provider.Configure(ctx());

        expect(factory).toHaveBeenCalledWith(
            expect.objectContaining({ CredentialsRef: 'BizApps Graph Reader', DriverClass: 'Microsoft365' }),
        );
        const batch = await provider.Fetch({ ...QUERY, Since: null });
        expect(batch.Items).toHaveLength(1);
    });

    it('a CONSTRUCTOR factory still wins over a registered one', async () => {
        const registered = vi.fn().mockReturnValue(recorded());
        const explicit = vi.fn().mockReturnValue(recorded());
        RegisterActivityTransportFactory(registered);

        new MSGraphActivitySyncProvider(false, undefined, explicit).Configure(ctx());

        expect(explicit).toHaveBeenCalled();
        expect(registered).not.toHaveBeenCalled();
    });

    it('a CONSTRUCTOR transport is never replaced by a registered factory', async () => {
        const registered = vi.fn().mockReturnValue(recorded());
        RegisterActivityTransportFactory(registered);

        const fixture = recorded();
        new MSGraphActivitySyncProvider(false, fixture).Configure(ctx());

        expect(registered).not.toHaveBeenCalled();
    });

    it('clearing the registry restores the no-factory refusal rather than leaving a stale one', async () => {
        RegisterActivityTransportFactory(vi.fn().mockReturnValue(recorded()));
        RegisterActivityTransportFactory(null);

        const provider = new MSGraphActivitySyncProvider(true);
        provider.Configure(ctx());
        const batch = await provider.Fetch({ ...QUERY, Since: null });
        expect(batch.Issues.join(' ')).toContain('no transport factory is registered');
    });

    it('passes the ContextUser through, which the Credentials engine requires server-side', () => {
        const factory = vi.fn().mockReturnValue(recorded());
        RegisterActivityTransportFactory(factory);
        const user = { ID: 'u-1', Name: 'Rep' } as unknown as UserInfo;

        new MSGraphActivitySyncProvider().Configure(ctx({ ContextUser: user }));

        expect(factory).toHaveBeenCalledWith(expect.objectContaining({ ContextUser: user }));
    });
});

describe('a capped REPLAY withholds the watermark too', () => {
    /**
     * The live path was fixed first, and fixing only it left the seam inconsistent — and the
     * inconsistency was worse than "an accident of file order", which is what an earlier version of
     * this comment and the test below both claimed.
     *
     * `slice(0, Limit)` is POSITIONAL and the window is applied downstream in Normalize, so a
     * truncated replay re-takes the SAME first N payloads on every run and then filters them against
     * `Since`. Once a first run advances the watermark past the newest item in that page, no later
     * run can reach the payloads after index Limit-1: they are filtered out of the same slice
     * forever. Ascending order does not save it; ascending order is the case measured below.
     */
    const SINCE = new Date('2026-08-01T00:00:00Z');
    const msg = (id: string, when: string) => ({ ...GRAPH_MESSAGE, id, receivedDateTime: when, sentDateTime: when });
    const THREE = [
        msg('r-1', '2026-08-20T09:00:00Z'),
        msg('r-2', '2026-08-25T09:00:00Z'),
        msg('r-3', '2026-08-30T09:00:00Z'),
    ];
    const recorded = (payloads: Record<string, unknown>[]) =>
        new RecordedMessageTransport([{ Mailbox: 'rep@example.com', Payloads: payloads, Provenance: 'captured' }]);

    it('flags a truncated replay as capped when a watermark is in play', async () => {
        const batch = await recorded(THREE).Fetch({ ...QUERY, Since: SINCE, Limit: 2 });
        expect(batch.Capped).toBe(true);
    });

    it('flags a truncated FIRST sync too — the watermark it would create is the problem', async () => {
        const batch = await recorded(THREE).Fetch({ ...QUERY, Since: null, Limit: 2 });
        expect(batch.Capped).toBe(true);
    });

    /**
     * WHAT THE CAP IS ACTUALLY FOR, on a first run, reproduced rather than described.
     *
     * A recording ordered NEWEST-FIRST is the dangerous one, and nothing enforces file order. With
     * Limit 2 the first run returns the two newest and never returns r-1. Uncapped, the provider
     * computes a watermark from what it DID return — r-3's time — and writes it to the connection.
     * r-1 is then permanently behind the watermark: it is older than a mark that claims to cover it.
     *
     * That mark is durable state, and the transport behind it is swappable. A host that replays a
     * truncated recording and later points the same connection at the live transport inherits the
     * lie, and the live run skips real mail it was never told about.
     */
    const NEWEST_FIRST = [...THREE].reverse();

    it('a truncated first replay yields no watermark, so nothing lands behind one', async () => {
        const provider = new MSGraphActivitySyncProvider(false, recorded(NEWEST_FIRST));
        const batch = await provider.Fetch({ ...QUERY, Since: null, Limit: 2 });

        expect(batch.Items.map((i) => i.ExternalID), 'the oldest message is not in this page').toEqual([
            'r-3',
            'r-2',
        ]);
        expect(
            batch.HighWatermark,
            'r-1 is older than every item here; a watermark computed from this page would bury it',
        ).toBeNull();
    });

    /**
     * And the limitation this does NOT fix, stated rather than left to be rediscovered.
     *
     * `slice(0, Limit)` is positional and the window is applied downstream, so a truncated replay
     * re-takes the same first N payloads on every run. Withholding the watermark stops the loss from
     * becoming permanent in the DATABASE; it does not give the fixture transport paging it has never
     * had. A recording longer than Limit still cannot be replayed in full, and the Issues say so.
     */
    it('says out loud that the rest of the recording was not returned', async () => {
        const batch = await recorded(THREE).Fetch({ ...QUERY, Since: null, Limit: 2 });
        expect(batch.Issues.join(' | ')).toContain('Recording holds 3 message(s); Limit is 2');
    });

    it('does NOT flag a replay that fitted', async () => {
        const batch = await recorded(THREE).Fetch({ ...QUERY, Since: SINCE, Limit: 50 });
        expect(batch.Capped).toBeFalsy();
    });

    it('withholds the watermark through the provider, exactly as the live path does', async () => {
        const provider = new MSGraphActivitySyncProvider(false, recorded(THREE));
        const batch = await provider.Fetch({ ...QUERY, Since: SINCE, Limit: 2 });
        expect(batch.HighWatermark, 'a capped replay must not claim to have seen past its newest item').toBeNull();
        expect(batch.Items.length, 'the items it DID read are still returned').toBeGreaterThan(0);
    });
});

describe('a backlog larger than one page drains over runs (#308)', () => {
    /**
     * THE DEFECT. `GetMessages` sends `$top` with no ordering, so one request returns the newest
     * `Limit` messages. A capped run withheld the watermark and the next run sent the same request,
     * got the same page, and the older mail was never read on any run.
     */
    const NOW = new Date('2026-09-04T12:00:00Z');
    const SINCE = new Date('2026-08-01T00:00:00Z');
    const at = (day: number, second = 0) => new Date(Date.UTC(2026, 7, day, 9, 0, second)).toISOString();
    const msg = (id: string, when: string) => ({ ...GRAPH_MESSAGE, id, receivedDateTime: when, sentDateTime: when });
    const BACKLOG = Array.from({ length: 12 }, (_, i) => msg(`m-${i}`, at(2 + i)));

    /** Behaves like MJ's Graph provider: inclusive date bounds, newest first, `$top` honoured. */
    function mailbox(messages: ReturnType<typeof msg>[], appliesBounds = true): GraphMessageReader {
        const GetMessages = vi.fn(
            async (params: { NumMessages: number; ReceivedAfter?: Date; ReceivedBefore?: Date }) => {
                const after = appliesBounds ? params.ReceivedAfter?.getTime() : undefined;
                const before = appliesBounds ? params.ReceivedBefore?.getTime() : undefined;
                const page = messages
                    .filter((m) => after === undefined || Date.parse(m.receivedDateTime) >= after)
                    .filter((m) => before === undefined || Date.parse(m.receivedDateTime) <= before)
                    .sort((a, b) => Date.parse(b.receivedDateTime) - Date.parse(a.receivedDateTime))
                    .slice(0, params.NumMessages);
                return {
                    Success: true,
                    SourceData: page,
                    AppliedFilters: {
                        ReceivedAfter: appliesBounds && !!params.ReceivedAfter,
                        ReceivedBefore: appliesBounds && !!params.ReceivedBefore,
                    },
                };
            },
        );
        return { GetMessages } as unknown as GraphMessageReader;
    }

    function drainingTransport(reader: GraphMessageReader) {
        return new GraphCommunicationTransport(
            { ResolveCredential: async () => CREDENTIAL, ResolveProvider: async () => reader },
            undefined,
            () => NOW,
        );
    }

    /** Runs the provider the way the engine does: each run starts at the last run's watermark. */
    async function runUntilQuiet(reader: GraphMessageReader, since: Date | null, limit: number, maxRuns = 10) {
        const provider = new MSGraphActivitySyncProvider(true, drainingTransport(reader));
        const read = new Set<string>();
        let watermark = since;
        for (let run = 1; run <= maxRuns; run++) {
            const batch = await provider.Fetch({ ...QUERY, Since: watermark, Limit: limit });
            batch.Items.forEach((i) => read.add(i.ExternalID));
            expect(batch.Items.length).toBeLessThanOrEqual(limit);
            if (batch.HighWatermark && (!watermark || batch.HighWatermark > watermark)) {
                watermark = batch.HighWatermark;
            }
            if (batch.Issues.length === 0) return { read, runs: run, watermark };
        }
        return { read, runs: maxRuns + 1, watermark };
    }

    it('reads every message in a backlog of more than one page, over a few runs', async () => {
        const result = await runUntilQuiet(mailbox(BACKLOG), SINCE, 5);
        expect([...result.read].sort()).toEqual(BACKLOG.map((m) => m.id).sort());
        expect(result.runs).toBeLessThanOrEqual(4);
        expect(result.watermark).toEqual(new Date(at(13)));
    });

    it('drains a FIRST run with more history than one page as well', async () => {
        const result = await runUntilQuiet(mailbox(BACKLOG), null, 5);
        expect([...result.read].sort()).toEqual(BACKLOG.map((m) => m.id).sort());
    });

    it('moves the watermark to where a partial run stopped, so the next run starts there', async () => {
        const provider = new MSGraphActivitySyncProvider(true, drainingTransport(mailbox(BACKLOG)));
        const batch = await provider.Fetch({ ...QUERY, Since: SINCE, Limit: 5 });

        expect(batch.HighWatermark).not.toBeNull();
        expect(batch.HighWatermark!.getTime()).toBeGreaterThan(SINCE.getTime());
        // Never past mail it has not read: every backlog message up to the watermark was returned.
        const upTo = BACKLOG.filter((m) => Date.parse(m.receivedDateTime) <= batch.HighWatermark!.getTime());
        expect(batch.Items.map((i) => i.ExternalID).sort()).toEqual(upTo.map((m) => m.id).sort());
        expect(batch.Issues.join(' ')).toMatch(/next run continues from there/);
    });

    it('sends the watermark as the lower bound', async () => {
        const reader = mailbox(BACKLOG);
        await drainingTransport(reader).Fetch({ ...QUERY, Since: SINCE, Limit: 50 });
        const params = (reader.GetMessages as ReturnType<typeof vi.fn>).mock.calls[0][0];
        expect(params.ReceivedAfter).toEqual(SINCE);
        expect(params.ReceivedBefore).toBeUndefined();
    });

    it('makes one request and raises nothing when the backlog fits a page', async () => {
        const reader = mailbox(BACKLOG);
        const batch = await drainingTransport(reader).Fetch({ ...QUERY, Since: SINCE, Limit: 50 });
        // One READ. The other call is the Private-mark probe for that window, which carries a Filter.
        const reads = (reader.GetMessages as ReturnType<typeof vi.fn>).mock.calls.filter(([p]) => !p.ContextData?.Filter);
        expect(reads).toHaveLength(1);
        expect(batch.Payloads).toHaveLength(12);
        expect(batch.Capped).toBeFalsy();
        expect(batch.ReadThrough).toBeUndefined();
        expect(batch.Issues).toEqual([]);
    });

    it('withholds the watermark and says why when Graph ignores the date bound', async () => {
        const batch = await drainingTransport(mailbox(BACKLOG, false)).Fetch({ ...QUERY, Since: SINCE, Limit: 5 });
        expect(batch.Capped).toBe(true);
        expect(batch.Issues.join(' ')).toMatch(/did not apply the received-date bound/);
    });

    it('reports more than a page of mail inside one second rather than narrowing forever', async () => {
        const burst = Array.from({ length: 6 }, (_, i) => msg(`b-${i}`, at(10)));
        const reader = mailbox(burst);
        const batch = await drainingTransport(reader).Fetch({ ...QUERY, Since: new Date(at(10)), Limit: 5 });
        expect(batch.Capped).toBe(true);
        expect(batch.Issues.join(' ')).toMatch(/within one second/);
        expect((reader.GetMessages as ReturnType<typeof vi.fn>).mock.calls.length).toBeLessThan(16);
    });

    it('does not advance a partial watermark past a delayed message whose sent time predates ReadThrough', async () => {
        // Window bounds filter by `receivedDateTime` while the watermark comes from `StartedAt`
        // (`sentDateTime ?? receivedDateTime`). When a partial run drains `[Aug 1, ReadThrough]`
        // containing only an early message (`m-early`, sent Aug 2), `ReadThrough` sits days ahead of
        // `m-early.sentDateTime`. A delayed message (`m-delayed`, sent Aug 5 <= ReadThrough, received
        // Aug 20 > ReadThrough) is outside run 1's received-date window; if run 1 advanced the
        // watermark to `ReadThrough` instead of clamping to `m-early.StartedAt`, run 2 would filter
        // `m-delayed` out as already-seen and lose it permanently.
        const delayedMailbox = [
            msg('m-early', '2026-08-02T09:00:00Z'),
            {
                ...GRAPH_MESSAGE,
                id: 'm-delayed',
                sentDateTime: '2026-08-05T09:00:00Z',
                receivedDateTime: '2026-08-20T09:00:00Z',
            },
            msg('m-late-1', '2026-08-25T09:00:00Z'),
            msg('m-late-2', '2026-08-26T09:00:00Z'),
        ];
        const reader = mailbox(delayedMailbox);
        // Budget of 2 requests: request 1 (`[Aug 1, Sep 4]`) overflows `Limit: 2`; request 2 drains
        // the first half (`[Aug 1, Aug 18 06:00]`) with `m-early` and sets `ReadThrough = Aug 18 06:00`.
        const run1Provider = new MSGraphActivitySyncProvider(
            true,
            new GraphCommunicationTransport(
                { ResolveCredential: async () => CREDENTIAL, ResolveProvider: async () => reader },
                2,
                () => NOW,
            ),
        );
        const run1 = await run1Provider.Fetch({ ...QUERY, Since: SINCE, Limit: 2 });
        expect(run1.Items.map((i) => i.ExternalID)).toEqual(['m-early']);
        expect(run1.HighWatermark).toEqual(new Date('2026-08-02T09:00:00Z'));

        // Run 2 starts at run 1's watermark and must read `m-delayed` rather than dropping it.
        const run2Provider = new MSGraphActivitySyncProvider(true, drainingTransport(reader));
        const run2 = await run2Provider.Fetch({ ...QUERY, Since: run1.HighWatermark, Limit: 10 });
        expect(run2.Items.map((i) => i.ExternalID)).toContain('m-delayed');
    });

    it('keeps a delayed message sent before the watermark but received after it', async () => {
        // A pass that drained only empty windows moves the watermark to `ReadThrough` (a received
        // time). A message sent before that point but received after it was outside the drained
        // windows; the next run fetches it and must not discard it as already seen.
        const readThrough = new Date('2026-08-18T06:00:00Z');
        const reader = mailbox([
            {
                ...GRAPH_MESSAGE,
                id: 'm-delayed',
                sentDateTime: '2026-08-05T09:00:00Z',
                receivedDateTime: '2026-08-20T09:00:00Z',
            },
        ]);
        const provider = new MSGraphActivitySyncProvider(true, drainingTransport(reader));
        const batch = await provider.Fetch({ ...QUERY, Since: readThrough, Limit: 10 });
        expect(batch.Items.map((i) => i.ExternalID)).toEqual(['m-delayed']);
    });

    it('still drops a message received at or before the watermark', async () => {
        const reader = mailbox([msg('m-old', '2026-08-02T09:00:00Z')], false);
        const provider = new MSGraphActivitySyncProvider(true, drainingTransport(reader));
        const batch = await provider.Fetch({ ...QUERY, Since: new Date('2026-08-10T00:00:00Z'), Limit: 10 });
        expect(batch.Items).toEqual([]);
    });

    it('clamps a partial watermark to ReadThrough when a message carries a future sentDateTime', async () => {
        const skewedMailbox = [
            {
                ...GRAPH_MESSAGE,
                id: 'm-skewed',
                sentDateTime: '2026-08-28T09:00:00Z',
                receivedDateTime: '2026-08-02T09:00:00Z',
            },
            msg('m-unread-1', '2026-08-20T09:00:00Z'),
            msg('m-unread-2', '2026-08-21T09:00:00Z'),
        ];
        const reader = mailbox(skewedMailbox);
        const provider = new MSGraphActivitySyncProvider(
            true,
            new GraphCommunicationTransport(
                { ResolveCredential: async () => CREDENTIAL, ResolveProvider: async () => reader },
                2,
                () => NOW,
            ),
        );
        const batch = await provider.Fetch({ ...QUERY, Since: SINCE, Limit: 2 });
        expect(batch.Items.map((i) => i.ExternalID)).toEqual(['m-skewed']);
        // Must not jump to `m-skewed.sentDateTime` (Aug 28), which would step over `m-unread-1` (Aug 20).
        expect(batch.HighWatermark!.getTime()).toBeLessThan(Date.parse('2026-08-20T09:00:00Z'));
    });
});

describe('the Private mark on MJ 6.2, where GetMessages drops $expand', () => {
    /**
     * THE GAP. MJ 6.2's `GetMessages` ignores `ContextData.Expand` (MJ#6728 is on `next` only), so mail
     * arrives with no `singleValueExtendedProperties` and PidTagSensitivity cannot be read. Standing
     * consent then refuses every email ("could not be read"), and automatic capture works for meetings
     * only. The same `GetMessages` DOES compose `ContextData.Filter` into `$filter`, so the transport
     * can ask Graph which messages of the same window are sensitive.
     */
    const NOW = new Date('2026-11-30T12:00:00Z');
    /** The engine asks for the mark only when standing consent is in play (`ReadPrivateMarks`). */
    const MARKS: ActivitySourceQuery = { ...QUERY, ReadPrivateMarks: true };
    const SINCE = new Date('2026-11-01T00:00:00Z');
    const at = (day: number) => new Date(Date.UTC(2026, 10, day, 9, 0, 0)).toISOString();
    const msg = (id: string, day: number, sensitivity = 0, messageClass = 'IPM.Note') => ({
        ...GRAPH_MESSAGE,
        id,
        internetMessageId: `<${id}@x>`,
        receivedDateTime: at(day),
        sentDateTime: at(day),
        // Not Graph fields: the emulator's private note of what Exchange holds for 0x0036 and 0x001A.
        __sensitivity: sensitivity,
        __class: messageClass,
        // ...and of the received instant Exchange COMPARES against. Graph shows whole seconds
        // (`receivedDateTime`) but filters on the stored instant, which can be later within that second.
        __exact: Date.parse(at(day)),
    });
    const exactly = (m: ReturnType<typeof msg>, plusMs: number) => ({ ...m, __exact: m.__exact + plusMs });

    /**
     * MJ 6.2.x's `GetMessages`, as far as this transport can observe it: inclusive date bounds,
     * `ContextData.Filter` ANDed in, `Expand` ignored, newest first, `$top` honoured. The only filters it
     * understands besides the date are the probe's three; anything else is a test bug.
     */
    function mj62Mailbox(
        messages: ReturnType<typeof msg>[],
        opts: {
            probe?: 'ok' | 'fails' | 'throws';
            ordinary?: 'ok' | 'fails' | 'throws';
            control?: 'ok' | 'silent-empty' | 'partial';
            arrivesBeforeProbe?: ReturnType<typeof msg>[];
            /** Graph's order is undefined: the sensitivity query returns the late arrivals ahead of the mail read. */
            arrivalsFirstInSensitivity?: boolean;
            /** Right after the Nth follow-up request (control, sensitivity or ordinary), every message moves folder (new Graph id) or is deleted. N = 0: right after the mail read itself. */
            afterFollowUp?: { N: number; Then: 'moves' | 'deleted' };
        } = {},
    ) {
        const calls: Array<{ Filter?: string; After?: Date; Before?: Date }> = [];
        let followUps = 0;
        const GetMessages = vi.fn(
            async (params: { NumMessages: number; ReceivedAfter?: Date; ReceivedBefore?: Date; ContextData?: { Filter?: string } }) => {
                const filter = params.ContextData?.Filter;
                calls.push({ Filter: filter, After: params.ReceivedAfter, Before: params.ReceivedBefore });
                const probing = !!filter && filter.includes(SENSITIVE_MAIL_FILTER);
                const controlling = !!filter && filter.includes(EXTENDED_PROPERTY_CONTROL_FILTER);
                const classifying = !!filter && filter.includes(ORDINARY_MAIL_FILTER);
                // Exchange Online, live 2026-12-01: `startswith` and `or` inside an extended-property lambda are refused.
                if (filter && /any\(ep:[^)]*(startswith|\sor\s)/.test(filter)) {
                    return { Success: false, ErrorMessage: 'The filter expression for $filter on property ExtendedProperty only allows [and] and [eq] operators.' };
                }
                if (probing && opts.probe === 'fails') return { Success: false, ErrorMessage: 'Graph 400: InefficientFilter' };
                if (probing && opts.probe === 'throws') throw new Error('socket hang up');
                if (classifying && opts.ordinary === 'fails') return { Success: false, ErrorMessage: 'Graph 429: TooManyRequests' };
                if (classifying && opts.ordinary === 'throws') throw new Error('ECONNRESET');
                // The lookup part of a filter, evaluated: a Message-ID list, or a tag. Alone or ANDed with a probe.
                const wanted = [...(filter ?? '').matchAll(/internetMessageId eq '([^']+)'/g)].map((m) => m[1]);
                const lookingUp = wanted.length > 0 || !!filter?.includes('categories/any');
                if (filter && !probing && !controlling && !classifying && !lookingUp) {
                    throw new Error(`emulator: unexpected filter ${filter}`);
                }
                if (probing && opts.arrivesBeforeProbe) messages = [...messages, ...opts.arrivesBeforeProbe];
                const after = params.ReceivedAfter?.getTime();
                const before = params.ReceivedBefore?.getTime();
                const page = messages
                    .filter((m) => after === undefined || m.__exact >= after)
                    .filter((m) => before === undefined || m.__exact <= before)
                    .filter((m) => wanted.length === 0 || wanted.includes(m.internetMessageId))
                    .filter((m) => !filter?.includes('categories/any') || ((m as { categories?: string[] }).categories ?? []).length > 0)
                    .filter((m) => !probing || m.__sensitivity !== 0)
                    .filter((m) => !classifying || m.__class === 'IPM.Note')
                    // The control matches every message (message class is on all of them), unless the
                    // test makes Graph silently match nothing, or only some.
                    .filter((_m, i) => !controlling || opts.control === undefined || opts.control === 'ok' || (opts.control === 'partial' && i === 0))
                    .sort((a, b) => {
                        const byTime = Date.parse(b.receivedDateTime) - Date.parse(a.receivedDateTime);
                        if (byTime !== 0 || !probing || !opts.arrivalsFirstInSensitivity) return byTime;
                        const late = new Set((opts.arrivesBeforeProbe ?? []).map((m) => m.id));
                        return Number(late.has(b.id)) - Number(late.has(a.id));
                    })
                    .slice(0, params.NumMessages)
                    .map(({ __sensitivity: _s, __class: _c, __exact: _e, ...graph }) => graph);
                if (!probing && !controlling && !classifying && opts.afterFollowUp?.N === 0) {
                    messages = opts.afterFollowUp.Then === 'deleted' ? [] : messages.map((m) => ({ ...m, id: `${m.id}-moved` }));
                }
                if ((probing || controlling || classifying) && ++followUps === opts.afterFollowUp?.N) {
                    messages = opts.afterFollowUp.Then === 'deleted' ? [] : messages.map((m) => ({ ...m, id: `${m.id}-moved` }));
                }
                return {
                    Success: true,
                    SourceData: page,
                    AppliedFilters: { ReceivedAfter: !!params.ReceivedAfter, ReceivedBefore: !!params.ReceivedBefore },
                };
            },
        );
        return { reader: { GetMessages } as unknown as GraphMessageReader, calls };
    }

    function transport(reader: GraphMessageReader) {
        return new GraphCommunicationTransport(
            { ResolveCredential: async () => CREDENTIAL, ResolveProvider: async () => reader },
            undefined,
            () => NOW,
        );
    }

    const marks = (payloads: Record<string, unknown>[]) =>
        Object.fromEntries(payloads.map((p) => [p.id as string, p[PROBED_SENSITIVITY]]));
    const kinds = (payloads: Record<string, unknown>[]) =>
        Object.fromEntries(payloads.map((p) => [p.id as string, p[PROBED_ORDINARY]]));

    it('asks Graph which messages of the same window are sensitive, and marks every message with the answer', async () => {
        const { reader, calls } = mj62Mailbox([msg('plain', 3), msg('private', 4, 2), msg('confidential', 5, 3)]);
        const batch = await transport(reader).Fetch({ ...MARKS, Since: SINCE, Limit: 50 });

        expect(marks(batch.Payloads)).toEqual({ plain: 'Normal', private: 'Sensitive', confidential: 'Sensitive' });
        expect(calls).toHaveLength(4);
        // The same bounds as the read they answer for, so "not in the answer" means "not sensitive".
        // The two answers FIRST, the control LAST: see 'moves folder' below.
        // The read's window was open-ended (it reached now), so the probes are closed at the newest message
        // it returned: mail arriving between the requests cannot fill a probe page.
        expect(calls[0].Before).toBeUndefined();
        // The end of the second Graph shows for the newest message (it compares the stored, finer instant).
        const newest = new Date(Date.parse(at(5)) + 999);
        expect(calls[1]).toEqual({ Filter: SENSITIVE_MAIL_FILTER, After: calls[0].After, Before: newest });
        expect(calls[2]).toEqual({ Filter: ORDINARY_MAIL_FILTER, After: calls[0].After, Before: newest });
        expect(calls[3]).toEqual({ Filter: EXTENDED_PROPERTY_CONTROL_FILTER, After: calls[0].After, Before: newest });
        expect(batch.Issues).toEqual([]);
    });

    it('the marks reach standing consent: plain mail is readable, Private mail is refused as Private', async () => {
        const { reader } = mj62Mailbox([msg('plain', 3), msg('private', 4, 2)]);
        const batch = await transport(reader).Fetch({ ...MARKS, Since: SINCE, Limit: 50 });
        const byId = new Map(batch.Payloads.map((p) => [p.id as string, p]));

        expect(StandingRefusal(byId.get('plain')!, 'Message', false)).toBeNull();
        expect(StandingRefusal(byId.get('private')!, 'Message', false)).toBe('it is marked Personal/Private/Confidential');
    });

    it('does not probe when the extended properties came back (an MJ that forwards $expand)', async () => {
        const expanded = { ...GRAPH_MESSAGE, singleValueExtendedProperties: [{ id: 'String 0x1a', value: 'IPM.Note' }] };
        const reader = readerReturning({ Success: true, SourceData: [expanded], AppliedFilters: {} });
        const batch = await liveTransport(reader).Fetch(QUERY);

        expect(reader.GetMessages).toHaveBeenCalledTimes(1);
        expect(batch.Payloads[0][PROBED_SENSITIVITY]).toBeUndefined();
    });

    it('does not probe an empty window', async () => {
        const { reader, calls } = mj62Mailbox([]);
        await transport(reader).Fetch({ ...MARKS, Since: SINCE, Limit: 50 });
        expect(calls).toHaveLength(1);
    });

    it.each([
        ['Graph refuses the filter', 'fails' as const, /InefficientFilter/],
        ['the request throws', 'throws' as const, /socket hang up/],
    ])('when %s, nothing is marked (standing consent keeps failing closed) and the run says why', async (_l, probe, cause) => {
        const { reader } = mj62Mailbox([msg('plain', 3), msg('private', 4, 2)], { probe });
        const batch = await transport(reader).Fetch({ ...MARKS, Since: SINCE, Limit: 50 });

        // The mail itself is still read: tagged items do not depend on the Private mark.
        expect(batch.Payloads.map((p) => p.id).sort()).toEqual(['plain', 'private']);
        expect(marks(batch.Payloads)).toEqual({ plain: undefined, private: undefined });
        expect(kinds(batch.Payloads)).toEqual({ plain: undefined, private: undefined });
        for (const p of batch.Payloads) expect(StandingRefusal(p, 'Message', false)).toMatch(/could not be read/);
        expect(batch.Issues.join(' ')).toMatch(/Private mark/);
        expect(batch.Issues.join(' ')).toMatch(cause);
        expect(batch.Issues.join(' ')).toContain('rep@example.com');
    });

    /**
     * FAIL-OPEN GUARD. "Not in the sensitive answer" reads as Normal, so an answer that is EMPTY
     * because Graph did not evaluate the filter as written (an id form it does not match, a lambda it
     * ignores) would mark Private mail Normal. The control asks for every message carrying a message
     * class (`String 0x001A`, on every message, same padded id form) and must return every message
     * the read did before the sensitivity answer is trusted.
     */
    it.each([
        ['matches nothing (the filter is silently not evaluated)', 'silent-empty' as const],
        ['matches only some of the messages read', 'partial' as const],
    ])('when the extended-property control %s, nothing is marked and the run says why', async (_l, control) => {
        const { reader } = mj62Mailbox([msg('plain', 3), msg('private', 4, 2)], { control });
        const batch = await transport(reader).Fetch({ ...MARKS, Since: SINCE, Limit: 50 });

        expect(marks(batch.Payloads)).toEqual({ plain: undefined, private: undefined });
        for (const p of batch.Payloads) expect(StandingRefusal(p, 'Message', false)).toMatch(/could not be read/);
        expect(batch.Issues.join(' ')).toMatch(/control/);
    });

    /**
     * RACE GUARD. Graph's `id` changes when a message moves folder (MJ 6.2 sends no ImmutableId
     * preference), and the sensitivity answer is matched on it. A Private message that moves or is
     * deleted after the read but before the sensitivity query is absent from that answer under its old
     * id. The control runs LAST, so the same move makes the control miss the old id and nothing is
     * marked. A move after both follow-ups is harmless: both answered for the id the read saw.
     */
    it.each([
        ['moves folder', 'moves' as const],
        ['is deleted', 'deleted' as const],
    ])('a Private message that %s between the two follow-up queries is never marked Normal', async (_l, Then) => {
        const { reader } = mj62Mailbox([msg('private', 4, 2)], { afterFollowUp: { N: 1, Then } });
        const batch = await transport(reader).Fetch({ ...MARKS, Since: SINCE, Limit: 50 });

        expect(marks(batch.Payloads)).toEqual({ private: undefined });
        expect(StandingRefusal(batch.Payloads[0], 'Message', false)).toMatch(/could not be read/);
        expect(batch.Issues.join(' ')).toMatch(/control/);
    });

    it('a message that moves between the ordinary-email query and the control is never marked', async () => {
        const { reader } = mj62Mailbox([msg('bounce', 4, 0, 'REPORT.IPM.Note.NDR')], { afterFollowUp: { N: 2, Then: 'moves' } });
        const batch = await transport(reader).Fetch({ ...MARKS, Since: SINCE, Limit: 50 });
        expect(kinds(batch.Payloads)).toEqual({ bounce: undefined });
        expect(batch.Issues.join(' ')).toMatch(/control/);
    });

    it('a message that moves after all three follow-ups keeps the marks they answered for', async () => {
        const { reader } = mj62Mailbox([msg('private', 4, 2)], { afterFollowUp: { N: 3, Then: 'moves' } });
        const batch = await transport(reader).Fetch({ ...MARKS, Since: SINCE, Limit: 50 });
        expect(marks(batch.Payloads)).toEqual({ private: 'Sensitive' });
    });

    it('a full probe page is not a complete answer: nothing is marked and the run says why', async () => {
        // The read returned two messages, short of Limit 3. Before the probe, two sensitive messages
        // stamped the SAME instant as the newest one read arrived (the probe's upper bound is inclusive),
        // so the probe page is FULL: it may have been cut at $top, and "absent" proves nothing.
        const { reader } = mj62Mailbox([msg('a', 3, 2), msg('b', 4, 0)], { arrivesBeforeProbe: [msg('late-1', 4, 2), msg('late-2', 4, 2)] });
        const batch = await transport(reader).Fetch({ ...MARKS, Since: SINCE, Limit: 3 });

        expect(marks(batch.Payloads)).toEqual({ a: undefined, b: undefined });
        expect(batch.Issues.join(' ')).toMatch(/Private mark/);
    });

    /**
     * Live, 2026-12-02: closing the probes at the newest `receivedDateTime` read (09:00:00) left out a
     * bounce received at 09:00:00.6, because Graph shows whole seconds but compares the stored instant.
     * The control missed it and the mail went undecided. The bound covers the whole shown second.
     */
    it('the probe bound covers the whole second Graph shows, so mail received late in it is still answered for', async () => {
        const { reader } = mj62Mailbox([msg('plain', 4), exactly(msg('bounce', 4, 0, 'REPORT.IPM.Note.NDR'), 600)]);
        const batch = await transport(reader).Fetch({ ...MARKS, Since: SINCE, Limit: 50 });

        expect(kinds(batch.Payloads)).toEqual({ plain: 'Ordinary', bounce: 'Other' });
        expect(batch.Issues).toEqual([]);
    });

    it('a full sensitivity page is not a complete answer, even when every other answer is whole', async () => {
        // Read: a (Private) and b, short of Limit 4. Four Private bounces stamped the same instant arrive
        // before the probe. The sensitivity page is cut at 4 with the bounces first, so `a` is absent from
        // it; the ordinary-email page (a, b) and the control (a, b first) are whole. Absence from a cut
        // page must not read as Normal.
        const late = [1, 2, 3, 4].map((i) => msg(`late-${i}`, 4, 2, 'REPORT.IPM.Note.NDR'));
        const { reader } = mj62Mailbox([msg('a', 4, 2), msg('b', 4, 0)], { arrivesBeforeProbe: late, arrivalsFirstInSensitivity: true });
        const batch = await transport(reader).Fetch({ ...MARKS, Since: SINCE, Limit: 4 });

        expect(marks(batch.Payloads)).toEqual({ a: undefined, b: undefined });
        expect(batch.Issues.join(' ')).toMatch(/sensitivity query returned a full page/);
    });

    it('a lookup is probed with its own filter ANDed in, so the answer covers exactly the messages it read', async () => {
        const { reader, calls } = mj62Mailbox([msg('reread-private', 4, 2), msg('not-asked-for', 5, 0)]);
        const batch = await transport(reader).Fetch({ ...MARKS, Limit: 50, Lookup: { Kind: 'MessageIds', MessageIds: ['<reread-private@x>'] } });

        expect(calls).toHaveLength(4);
        expect(calls[1].Filter).toBe(`(${calls[0].Filter}) and (${SENSITIVE_MAIL_FILTER})`);
        expect(calls[2].Filter).toBe(`(${calls[0].Filter}) and (${ORDINARY_MAIL_FILTER})`);
        expect(calls[3].Filter).toBe(`(${calls[0].Filter}) and (${EXTENDED_PROPERTY_CONTROL_FILTER})`);
        expect(marks(batch.Payloads)).toEqual({ 'reread-private': 'Sensitive' });
    });

    // A tagged item is captured for its tag, whatever its mark: probing the late-tag sweep (pages of up
    // to 1000) cost three requests per page for answers nothing reads. Found in review of #506.
    it('the late-tag sweep (a Tagged lookup) is not probed: a tag does not depend on the mark', async () => {
        const tagged = { ...msg('tagged-private', 4, 2), categories: ['AIDP'], lastModifiedDateTime: at(4) };
        const { reader, calls } = mj62Mailbox([tagged]);
        await transport(reader).Fetch({ ...MARKS, Limit: 50, Lookup: { Kind: 'Tagged', Tag: 'AIDP', ModifiedSince: SINCE } });
        expect(calls).toHaveLength(1);
    });

    // KnownContact and tag-only connections never judge standing consent, so on MJ 6.2 they paid four
    // requests per window for nothing, and got "standing consent did not capture them" issues.
    it('a caller that does not ask for the mark gets one request per window and no probe keys', async () => {
        const { reader, calls } = mj62Mailbox([msg('plain', 3), msg('private', 4, 2)]);
        const batch = await transport(reader).Fetch({ ...QUERY, Since: SINCE, Limit: 50 });
        expect(calls).toHaveLength(1);
        expect(marks(batch.Payloads)).toEqual({ plain: undefined, private: undefined });
        expect(batch.Issues).toEqual([]);
    });

    /**
     * BOUNCES. Found live, 2026-12-01: mail to an owned-account address bounced, and the bounce (its own
     * Message-ID, normal sensitivity, usually quoting the original) was captured by standing consent,
     * including the bounce of a Private email. The block reads the message class, which MJ 6.2 never
     * returns, so the transport asks Graph which messages of the same scope are ordinary email, and
     * standing consent takes only those.
     */
    it('asks Graph which messages are ordinary email; a bounce, a receipt, an automatic reply or an unforeseen class is not', async () => {
        const { reader } = mj62Mailbox([
            msg('plain', 3),
            msg('bounce-of-private', 4, 0, 'REPORT.IPM.Note.NDR'),
            msg('read-receipt', 5, 0, 'REPORT.IPM.Note.IPNRN'),
            msg('out-of-office', 6, 0, 'IPM.Note.Rules.OofTemplate.Microsoft'),
            msg('unforeseen', 7, 0, 'IPM.Note.Contoso.Custom'),
        ]);
        const batch = await transport(reader).Fetch({ ...MARKS, Since: SINCE, Limit: 50 });
        const byId = new Map(batch.Payloads.map((p) => [p.id as string, p]));

        expect(kinds(batch.Payloads)).toEqual({ plain: 'Ordinary', 'bounce-of-private': 'Other', 'read-receipt': 'Other', 'out-of-office': 'Other', unforeseen: 'Other' });
        expect(StandingRefusal(byId.get('plain')!, 'Message', false)).toBeNull();
        for (const id of ['bounce-of-private', 'read-receipt', 'out-of-office', 'unforeseen']) {
            expect(StandingRefusal(byId.get(id)!, 'Message', false)).toMatch(/not an ordinary email/);
        }
        expect(batch.Issues).toEqual([]);
    });

    it('no probe filter uses what Graph refused inside an extended-property lambda (startswith, or; live 2026-12-01)', () => {
        for (const filter of [SENSITIVE_MAIL_FILTER, ORDINARY_MAIL_FILTER, EXTENDED_PROPERTY_CONTROL_FILTER]) {
            expect(filter).not.toMatch(/startswith|\sor\s/);
        }
    });

    it.each([
        ['Graph refuses the ordinary-email query', 'fails' as const, /TooManyRequests/],
        ['the ordinary-email request throws', 'throws' as const, /ECONNRESET/],
    ])('when %s, neither answer is written (standing consent fails closed) and the run says why', async (_l, ordinary, cause) => {
        const { reader } = mj62Mailbox([msg('plain', 3), msg('bounce', 4, 0, 'REPORT.IPM.Note.NDR')], { ordinary });
        const batch = await transport(reader).Fetch({ ...MARKS, Since: SINCE, Limit: 50 });

        expect(batch.Payloads.map((p) => p.id).sort()).toEqual(['bounce', 'plain']);
        expect(marks(batch.Payloads)).toEqual({ plain: undefined, bounce: undefined });
        expect(kinds(batch.Payloads)).toEqual({ plain: undefined, bounce: undefined });
        for (const p of batch.Payloads) expect(StandingRefusal(p, 'Message', false)).toMatch(/could not be read/);
        expect(batch.Issues.join(' ')).toMatch(/ordinary-email query/);
        expect(batch.Issues.join(' ')).toMatch(cause);
    });

    /**
     * #518: `Settings.Consent.StandingIgnoresSensitivity`. Standing consent no longer reads the Private
     * mark, so the SENSITIVITY query has nothing to answer, and the CONTROL exists only to make that
     * absence-read answer trustworthy. The ORDINARY query stays: on MJ 6.2 it is the only thing that
     * tells a bounce or an automatic reply from a person's mail, and it fails closed by itself.
     */
    describe('when standing consent ignores the Private mark', () => {
        const ORDINARY_ONLY: ActivitySourceQuery = { ...MARKS, StandingIgnoresSensitivity: true };

        it('sends the read, the ORDINARY query and the control, and writes only the ordinary answer', async () => {
            const { reader, calls } = mj62Mailbox([msg('plain', 3), msg('private', 4, 2), msg('bounce', 5, 0, 'REPORT.IPM.Note.NDR')]);
            const batch = await transport(reader).Fetch({ ...ORDINARY_ONLY, Since: SINCE, Limit: 50 });

            // No sensitivity query: the mark is not needed. The control still runs, last (PR #519 review #6).
            expect(calls.map((c) => c.Filter)).toEqual([undefined, ORDINARY_MAIL_FILTER, EXTENDED_PROPERTY_CONTROL_FILTER]);
            expect(kinds(batch.Payloads)).toEqual({ plain: 'Ordinary', private: 'Ordinary', bounce: 'Other' });
            expect(marks(batch.Payloads)).toEqual({ plain: undefined, private: undefined, bounce: undefined });
            expect(batch.Issues).toEqual([]);
        });

        it('Private mail is captured, a bounce is still refused', async () => {
            const { reader } = mj62Mailbox([msg('private', 4, 2), msg('bounce', 5, 0, 'REPORT.IPM.Note.NDR')]);
            const batch = await transport(reader).Fetch({ ...ORDINARY_ONLY, Since: SINCE, Limit: 50 });
            const byId = new Map(batch.Payloads.map((p) => [p.id as string, p]));

            expect(StandingRefusal(byId.get('private')!, 'Message', true)).toBeNull();
            expect(StandingRefusal(byId.get('bounce')!, 'Message', true)).toMatch(/not an ordinary email/);
            // The same payload judged WITHOUT the opt-in is unreadable: no sensitivity answer was asked for.
            expect(MarkUnreadable(byId.get('private')!, 'Message', false)).toMatch(/could not be read/);
        });

        // PR #519 review #6: ORDINARY is read by presence, so a message missing from its answer reads as
        // "not ordinary" and is excluded for good, the watermark passing it. A customer email that moved
        // folder after the read (its Graph id changed) is missing for that reason only. The control misses
        // it too, so it stays undecided and the next run reads it again.
        it('a message that moved folder after the read stays undecided, not excluded as automatic mail', async () => {
            const { reader } = mj62Mailbox([msg('customer', 4)], { afterFollowUp: { N: 0, Then: 'moves' } });
            const batch = await transport(reader).Fetch({ ...ORDINARY_ONLY, Since: SINCE, Limit: 50 });

            expect(kinds(batch.Payloads)).toEqual({ customer: undefined });
            expect(MarkUnreadable(batch.Payloads[0], 'Message', true)).toMatch(/could not be read/);
            expect(batch.Issues.join(' ')).toMatch(/control query did not return 1/);
        });

        it('extended-property filters that Graph silently matched to nothing leave the mail undecided', async () => {
            const { reader } = mj62Mailbox([msg('customer', 4)], { control: 'silent-empty' });
            const batch = await transport(reader).Fetch({ ...ORDINARY_ONLY, Since: SINCE, Limit: 50 });

            expect(kinds(batch.Payloads)).toEqual({ customer: undefined });
            expect(batch.Issues.join(' ')).toMatch(/Could not read the message class of 1 message/);
        });

        it('when the ORDINARY query fails, nothing is marked and the mail stays undecided', async () => {
            const { reader } = mj62Mailbox([msg('private', 4, 2)], { ordinary: 'fails' });
            const batch = await transport(reader).Fetch({ ...ORDINARY_ONLY, Since: SINCE, Limit: 50 });

            expect(kinds(batch.Payloads)).toEqual({ private: undefined });
            expect(MarkUnreadable(batch.Payloads[0], 'Message', true)).toMatch(/could not be read/);
            expect(batch.Issues.join(' ')).toMatch(/TooManyRequests/);
        });
    });
});
