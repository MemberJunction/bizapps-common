import { createInMemoryLockProvider } from './lock-mock.js';
/**
 * Attachment transfer (#310) and storage/size-cap policy inheritance (#313).
 *
 *   no sink registered  -> reports the item and both fixes (register a sink or disable IncludeAttachments)
 *   sink registered     -> lists attachments, filters via SelectAttachments (using provider-type ->
 *                          connection -> rule MaxAttachmentBytes inheritance), calls sink.Store with
 *                          resolved StorageProviderID, links ActivityFile rows, and reports skips/errors
 */
import { describe, expect, it, vi } from 'vitest';
import type { IMetadataProvider, UserInfo } from '@memberjunction/core';

const CONN = '3f2504e0-4f89-41d3-9a0c-0305e82c3301';
const PROVIDER_TYPE_ID = '2b2504e0-4f89-41d3-9a0c-0305e82c3302';
const RULE_ID = '7c9e6679-7425-40de-944b-e07fc1f90ae7';

const MOCK_STATE = vi.hoisted(() => ({
    connectionOverrides: {} as Record<string, unknown>,
    providerTypeOverrides: {} as Record<string, unknown>,
    ruleOverrides: {} as Record<string, unknown>,
}));

vi.mock('@memberjunction/core', () => ({
    RunView: class {
        public async RunView(params: { EntityName?: string }) {
            const name = params.EntityName ?? '';
            if (name === 'MJ_BizApps_Common: Activity Sync Connections') {
                return {
                    Success: true,
                    Results: [
                        {
                            ID: CONN,
                            Status: 'Active',
                            Provider: 'Microsoft365',
                            Mailbox: 'box@tenant.test',
                            StartAt: null,
                            EndAt: null,
                            LastSyncAt: null,
                            ActivitySyncProviderTypeID: PROVIDER_TYPE_ID,
                            SkippedContentPolicy: null,
                            EncryptionKeyID: null,
                            StorageProviderID: null,
                            MaxAttachmentBytes: null,
                            Settings: null,
                            ...MOCK_STATE.connectionOverrides,
                        },
                    ],
                };
            }
            if (name === 'MJ_BizApps_Common: Activity Sync Provider Types') {
                return {
                    Success: true,
                    Results: [
                        {
                            ID: PROVIDER_TYPE_ID,
                            Code: 'Microsoft365',
                            DriverClass: 'Microsoft365',
                            DefaultQualificationPolicy: 'Exclude',
                            CalendarDriverClass: null,
                            IsActive: true,
                            DefaultSkippedContentPolicy: null,
                            DefaultEncryptionKeyID: null,
                            DefaultStorageProviderID: 'storage-type-default',
                            DefaultMaxAttachmentBytes: 5_000,
                            ...MOCK_STATE.providerTypeOverrides,
                        },
                    ],
                };
            }
            if (name === 'MJ_BizApps_Common: Activity Sync Rules') {
                return {
                    Success: true,
                    Results: [
                        {
                            ID: RULE_ID,
                            Sequence: 1,
                            IsEnabled: true,
                            Action: 'Include',
                            Direction: null,
                            DateFrom: null,
                            DateTo: null,
                            ParticipantScope: null,
                            ActivitySyncRuleSetID: null,
                            IncludeAttachments: true,
                            MaxAttachmentBytes: null,
                            ...MOCK_STATE.ruleOverrides,
                        },
                    ],
                };
            }
            return { Success: true, Results: [] };
        }
    },
    LogError: () => undefined,
}));

import { ActivitySyncEngine } from '../ActivitySyncEngine.js';
import { FixtureActivitySyncProvider } from '../providers/FixtureActivitySyncProvider.js';
import type { ActivityFileSink } from '../attachments.js';
import type { IdentityResolver, IdentityResolution } from '../identity.js';
import type { ActivityWriter, WriteActivityInput } from '../writer.js';
import type { NormalizedItem } from '../types.js';

const ITEM_WITH_ATTACHMENTS: NormalizedItem = {
    ExternalID: 'msg-with-files',
    ExternalThreadID: null,
    TypeCode: 'Email',
    Subject: 'Signed contract',
    Body: 'attached',
    StartedAt: new Date('2026-08-05T10:00:00Z'),
    EndedAt: null,
    Location: null,
    HasAttachments: true,
    Attachments: [
        { ID: 'att-1', Filename: 'contract.pdf', ContentType: 'application/pdf', Size: 2_000, IsInline: false },
        { ID: 'att-2', Filename: 'logo.png', ContentType: 'image/png', Size: 500, IsInline: true },
        { ID: 'att-3', Filename: 'huge.zip', ContentType: 'application/zip', Size: 10_000, IsInline: false },
    ],
    Direction: 'Inbound',
    Participants: [{ Address: 'alice@customer.com', Name: 'Alice', Role: 'From', IdentityKind: 'Email' }],
    Cancelled: false,
    Raw: {},
};

function harness() {
    const savedActivityFiles: Array<Record<string, unknown>> = [];
    const known: IdentityResolution = {
        LookupFailed: false,
        Resolved: [{ Kind: 'Person', RecordID: 'person-1', Role: 'From' }],
        Unresolved: [],
        Known: new Map([
            ['alice@customer.com', { Address: 'alice@customer.com', PersonID: 'person-1', OrganizationID: null }],
        ]),
    };
    const resolver = { Resolve: async () => known } as unknown as IdentityResolver;
    const writer = {
        Write: async (_input: WriteActivityInput) => ({
            Success: true,
            ActivityID: 'act-1',
            AlreadyPresent: false,
            Links: [],
            Activity: { ID: 'act-1' },
            Issues: [],
        }),
    } as unknown as ActivityWriter;
    const provider = {
        Entities: [],
        ...createInMemoryLockProvider().sql,
        GetEntityObject: async (entityName: string) => {
            const record: Record<string, unknown> = {
                NewRecord: () => undefined,
                Load: async () => true,
                Save: async () => {
                    if (entityName === 'MJ_BizApps_Common: Activity Files') {
                        savedActivityFiles.push({ ...record });
                    }
                    return true;
                },
                LatestResult: {},
            };
            return record;
        },
    } as unknown as IMetadataProvider;
    return { resolver, writer, provider, savedActivityFiles };
}

async function runWith(sink?: ActivityFileSink) {
    const h = harness();
    const engine = new ActivitySyncEngine(h.resolver, h.writer, undefined, sink);
    const result = await engine.Run(
        CONN,
        { DryRun: false, TriggerType: 'Manual', Limit: 10 },
        h.provider,
        { ID: 'user-1' } as UserInfo,
        new FixtureActivitySyncProvider([ITEM_WITH_ATTACHMENTS], 'Message'),
    );
    return { result, savedActivityFiles: h.savedActivityFiles };
}

describe('attachment storage (#310) and policy inheritance (#313)', () => {
    it('names the item and the fix when no sink is registered', async () => {
        MOCK_STATE.connectionOverrides = {};
        MOCK_STATE.providerTypeOverrides = {};
        MOCK_STATE.ruleOverrides = {};

        const { result } = await runWith(undefined);

        const issue = result.Issues.find((i) => i.includes('msg-with-files'));
        expect(issue, `expected an attachment issue, got: ${JSON.stringify(result.Issues)}`).toBeDefined();
        expect(issue).toMatch(/no ActivityFile sink is registered/);
        expect(issue).toMatch(/Register one at bootstrap/);
        expect(issue).toMatch(/IncludeAttachments off/);
    });

    it('stores selected attachments via sink, links ActivityFile rows, and inherits provider-type defaults', async () => {
        MOCK_STATE.connectionOverrides = { StorageProviderID: null, MaxAttachmentBytes: null };
        MOCK_STATE.providerTypeOverrides = {
            DefaultStorageProviderID: 'storage-type-default',
            DefaultMaxAttachmentBytes: 5_000,
        };
        MOCK_STATE.ruleOverrides = { MaxAttachmentBytes: null };

        const store = vi.fn(async () => ({ FileID: 'file-123' }));
        const sink: ActivityFileSink = { Store: store };

        const { result, savedActivityFiles } = await runWith(sink);

        // Provider type DefaultMaxAttachmentBytes (5,000) keeps contract.pdf (2,000) and skips huge.zip (10,000) + logo.png (inline).
        expect(store).toHaveBeenCalledTimes(1);
        expect(store).toHaveBeenCalledWith({
            Attachment: ITEM_WITH_ATTACHMENTS.Attachments![0],
            ActivityID: 'act-1',
            ExternalID: 'msg-with-files',
            StorageProviderID: 'storage-type-default',
        });

        expect(savedActivityFiles).toHaveLength(1);
        expect(savedActivityFiles[0]).toMatchObject({
            ActivityID: 'act-1',
            FileID: 'file-123',
            Kind: 'Attachment',
            Sequence: 0,
        });

        // Skipped attachments are reported via AttachmentSkipReport.
        const skipIssue = result.Issues.find((i) => i.includes('huge.zip'));
        expect(skipIssue).toBeDefined();
        expect(skipIssue).toMatch(/1 inline/);
        expect(skipIssue).toMatch(/1 over the size cap: huge\.zip/);
    });

    it('lets connection overrides beat provider-type defaults for StorageProviderID and MaxAttachmentBytes', async () => {
        MOCK_STATE.connectionOverrides = {
            StorageProviderID: 'storage-conn-override',
            MaxAttachmentBytes: 20_000,
        };
        MOCK_STATE.providerTypeOverrides = {
            DefaultStorageProviderID: 'storage-type-default',
            DefaultMaxAttachmentBytes: 5_000,
        };
        MOCK_STATE.ruleOverrides = { MaxAttachmentBytes: null };

        const store = vi.fn(async ({ Attachment }) => ({ FileID: `file-${Attachment.ID}` }));
        const sink: ActivityFileSink = { Store: store };

        const { savedActivityFiles } = await runWith(sink);

        // Connection MaxAttachmentBytes (20,000) overrides provider type (5,000), so both contract.pdf and huge.zip are stored.
        expect(store).toHaveBeenCalledTimes(2);
        expect(store).toHaveBeenNthCalledWith(
            1,
            expect.objectContaining({ StorageProviderID: 'storage-conn-override' }),
        );
        expect(savedActivityFiles.map((f) => ({ FileID: f.FileID, Sequence: f.Sequence }))).toEqual([
            { FileID: 'file-att-1', Sequence: 0 },
            { FileID: 'file-att-3', Sequence: 1 },
        ]);
    });

    it('stays quiet when the rule does not ask for attachments', async () => {
        MOCK_STATE.connectionOverrides = {};
        MOCK_STATE.providerTypeOverrides = {};
        MOCK_STATE.ruleOverrides = {};

        const { resolver, writer, provider } = harness();
        const engine = new ActivitySyncEngine(resolver, writer);
        const result = await engine.Run(
            CONN,
            { DryRun: false, TriggerType: 'Manual', Limit: 10 },
            provider,
            { ID: 'user-1' } as UserInfo,
            new FixtureActivitySyncProvider([{ ...ITEM_WITH_ATTACHMENTS, HasAttachments: false }], 'Message'),
        );

        expect(result.Issues.filter((i) => /attachment/i.test(i))).toEqual([]);
    });

    it('reports an issue when a sink is registered and HasAttachments=true but provider returns no candidates (#310)', async () => {
        MOCK_STATE.connectionOverrides = {};
        MOCK_STATE.providerTypeOverrides = {};
        MOCK_STATE.ruleOverrides = {};

        const store = vi.fn();
        const { resolver, writer, provider } = harness();
        const engine = new ActivitySyncEngine(resolver, writer, undefined, { Store: store });
        const itemWithoutCandidates = { ...ITEM_WITH_ATTACHMENTS, Attachments: undefined };
        const result = await engine.Run(
            CONN,
            { DryRun: false, TriggerType: 'Manual', Limit: 10 },
            provider,
            { ID: 'user-1' } as UserInfo,
            new FixtureActivitySyncProvider([itemWithoutCandidates], 'Message'),
        );

        expect(store).not.toHaveBeenCalled();
        expect(result.Issues).toEqual(
            expect.arrayContaining([expect.stringMatching(/returned no attachment candidates/i)]),
        );
    });
});
