import { readFileSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import type { IMetadataProvider, IRunViewProvider, UserInfo } from '@memberjunction/core';
import { CommunicationEngineBase } from '@memberjunction/communication-types';
import { MJGlobal } from '@memberjunction/global';

const { runViewMock, getEntityObjectMock } = vi.hoisted(() => ({
    runViewMock: vi.fn(),
    getEntityObjectMock: vi.fn(),
}));

vi.mock('@memberjunction/core', async (importOriginal) => {
    const actual = await importOriginal<typeof import('@memberjunction/core')>();
    const providerStub = {
        RunView: (opts: unknown, user?: unknown) => runViewMock(opts, user),
        RunViews: vi.fn(),
    };
    class RunViewStub {
        public static Provider = providerStub;
        public static FromMetadataProvider() {
            return new RunViewStub();
        }
        public RunView(opts: unknown, user?: unknown) {
            return runViewMock(opts, user);
        }
    }
    return {
        ...actual,
        RunView: RunViewStub,
        LogError: vi.fn(),
        LogStatus: vi.fn(),
    };
});

import {
    COMMON_PERSON_PRINCIPAL_DRIVER_CLASS,
    CommonPersonCommunicationPrincipal,
    LoadCommonPersonCommunicationPrincipal,
    computePersonEndpointHash,
    normalizePersonEndpointAddress,
} from '../custom/person-communication-principal.js';

const __dirname = dirname(fileURLToPath(import.meta.url));
const REPO_ROOT = resolve(__dirname, '../../../..');

const ENTITY_ID = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F';
const EMAIL_CHANNEL_ID = 'E1000000-0000-4000-8000-000000000001';
const PHONE_CHANNEL_ID = 'E2000000-0000-4000-8000-000000000002';
const EMAIL_CT_ID = 'FB4D3737-8479-44E5-AF91-2DB63311D293';
const INACTIVE_EMAIL_CT_ID = 'FB4D3737-8479-44E5-AF91-2DB63311D299';
const PHONE_CT_ID = '96421246-0F8F-4CDB-A5C5-BA6B190C1AFE';
const PERSON_A = '11111111-1111-4111-8111-111111111111';
const PERSON_B = '22222222-2222-4222-8222-222222222222';
const PERSON_C = '33333333-3333-4333-8333-333333333333';
const CONTEXT_USER = { ID: 'U-1', Email: 'system@example.com' } as UserInfo;

interface FakeEndpointRecord {
    ID: string;
    BaseMessageTypeID: string;
    NormalizedValue: string;
    ValueHash: string;
    Domain: string | null;
    Status: string;
    SoftBounceCount: number;
    Save: ReturnType<typeof vi.fn>;
    LatestResult?: { CompleteMessage?: string };
}

interface FakeLinkRecord {
    ID: string;
    CommunicationEndpointID: string;
    EntityID: string;
    RecordID: string;
    FirstSeenAt: Date;
    LastSeenAt: Date;
    Save: ReturnType<typeof vi.fn>;
    LatestResult?: { CompleteMessage?: string };
}

function makeHarness() {
    let epSeq = 0;
    let linkSeq = 0;
    const savedEndpoints: FakeEndpointRecord[] = [];
    const savedLinks: FakeLinkRecord[] = [];

    getEntityObjectMock.mockImplementation(async (entityName: string) => {
        if (entityName === 'MJ: Communication Endpoints') {
            const id = `EP-0000-0000-0000-${String(++epSeq).padStart(12, '0')}`;
            const rec: FakeEndpointRecord = {
                ID: id,
                BaseMessageTypeID: '',
                NormalizedValue: '',
                ValueHash: '',
                Domain: null,
                Status: '',
                SoftBounceCount: 0,
                Save: vi.fn(async () => {
                    savedEndpoints.push(rec);
                    return true;
                }),
            };
            return rec;
        }
        if (entityName === 'MJ: Communication Endpoint Principals') {
            const id = `LK-0000-0000-0000-${String(++linkSeq).padStart(12, '0')}`;
            const rec: FakeLinkRecord = {
                ID: id,
                CommunicationEndpointID: '',
                EntityID: '',
                RecordID: '',
                FirstSeenAt: new Date(0),
                LastSeenAt: new Date(0),
                Save: vi.fn(async () => {
                    savedLinks.push(rec);
                    return true;
                }),
            };
            return rec;
        }
        throw new Error(`Unexpected GetEntityObject: ${entityName}`);
    });

    const mdProvider = {
        GetEntityObject: (name: string, user?: UserInfo) => getEntityObjectMock(name, user),
        Entities: [{ ID: ENTITY_ID, Name: 'MJ_BizApps_Common: People' }],
    } as unknown as IMetadataProvider;

    const rvProvider = {
        RunView: (opts: unknown, user?: UserInfo) => runViewMock(opts, user),
    } as unknown as IRunViewProvider;

    return { mdProvider, rvProvider, savedEndpoints, savedLinks };
}

beforeEach(() => {
    vi.clearAllMocks();
    vi.spyOn(CommunicationEngineBase, 'Instance', 'get').mockReturnValue({
        BaseMessageTypes: [
            { ID: EMAIL_CHANNEL_ID, Type: 'Email' },
            { ID: PHONE_CHANNEL_ID, Type: 'Phone' },
        ],
        ProviderToUse: undefined,
        ContextUser: CONTEXT_USER,
    } as unknown as CommunicationEngineBase);
});

describe('CommonPersonCommunicationPrincipal', () => {
    it('registers under BaseCommunicationPrincipal with CommonPersonCommunicationPrincipal key', () => {
        LoadCommonPersonCommunicationPrincipal();
        expect(COMMON_PERSON_PRINCIPAL_DRIVER_CLASS).toBe('CommonPersonCommunicationPrincipal');
        const created = MJGlobal.Instance.ClassFactory.CreateInstance(
            Object.getPrototypeOf(CommonPersonCommunicationPrincipal),
            COMMON_PERSON_PRINCIPAL_DRIVER_CLASS,
        );
        expect(created).toBeInstanceOf(CommonPersonCommunicationPrincipal);
    });

    it('resolves Person.Email at priority 1 ahead of active Email ContactMethods (IsPrimary DESC, __mj_CreatedAt ASC) and deduplicates case-insensitively', async () => {
        const { mdProvider, rvProvider, savedEndpoints, savedLinks } = makeHarness();

        runViewMock.mockImplementation(async (opts: { EntityName: string }) => {
            switch (opts.EntityName) {
                case 'MJ_BizApps_Common: People':
                    return {
                        Success: true,
                        Results: [
                            { ID: PERSON_A.toUpperCase(), Email: 'Alice@Example.com', Phone: null, Status: 'Active' },
                            { ID: PERSON_B.toLowerCase(), Email: null, Phone: null, Status: 'Active' },
                            { ID: PERSON_C, Email: null, Phone: '+1-555-0100', Status: 'Active' },
                        ],
                    };
                case 'MJ_BizApps_Common: Contact Types':
                    return {
                        Success: true,
                        Results: [
                            { ID: EMAIL_CT_ID, Name: 'Email', IsActive: true, CommunicationBaseMessageTypeID: EMAIL_CHANNEL_ID },
                            { ID: INACTIVE_EMAIL_CT_ID, Name: 'Legacy Email', IsActive: false, CommunicationBaseMessageTypeID: EMAIL_CHANNEL_ID },
                            { ID: PHONE_CT_ID, Name: 'Mobile Phone', IsActive: true, CommunicationBaseMessageTypeID: PHONE_CHANNEL_ID },
                        ],
                    };
                case 'MJ_BizApps_Common: Contact Methods':
                    return {
                        Success: true,
                        Results: [
                            // Duplicate of Person A's direct Email in different casing — must be deduped!
                            { ID: 'CM-1', PersonID: PERSON_A.toLowerCase(), ContactTypeID: EMAIL_CT_ID, Value: 'alice@example.com', IsPrimary: true, __mj_CreatedAt: '2026-01-01T00:00:00Z' },
                            // Secondary email for Person A
                            { ID: 'CM-2', PersonID: PERSON_A.toUpperCase(), ContactTypeID: EMAIL_CT_ID, Value: 'alice.alt@example.com', IsPrimary: false, __mj_CreatedAt: '2026-01-02T00:00:00Z' },
                            // ContactMethod-only Person B (Person.Email is NULL) — primary then secondary
                            { ID: 'CM-3', PersonID: PERSON_B.toUpperCase(), ContactTypeID: EMAIL_CT_ID, Value: 'Bob.Primary@Example.com', IsPrimary: true, __mj_CreatedAt: '2026-01-05T00:00:00Z' },
                            { ID: 'CM-4', PersonID: PERSON_B.toLowerCase(), ContactTypeID: EMAIL_CT_ID, Value: 'bob.backup@example.com', IsPrimary: false, __mj_CreatedAt: '2026-01-03T00:00:00Z' },
                        ],
                    };
                case 'MJ: Communication Endpoints':
                case 'MJ: Communication Endpoint Principals':
                    return { Success: true, Results: [] };
                default:
                    throw new Error(`Unexpected RunView: ${opts.EntityName}`);
            }
        });

        const driver = new CommonPersonCommunicationPrincipal(mdProvider, rvProvider);
        const resolved = await driver.ResolveEndpoints(
            [
                { EntityID: ENTITY_ID, RecordID: PERSON_A },
                { EntityID: ENTITY_ID.toLowerCase(), RecordID: PERSON_B.toUpperCase() },
                { EntityID: ENTITY_ID, RecordID: PERSON_C },
            ],
            EMAIL_CHANNEL_ID,
            CONTEXT_USER,
        );

        const keyA = `${ENTITY_ID.toLowerCase()}:${PERSON_A.toLowerCase()}`;
        const keyB = `${ENTITY_ID.toLowerCase()}:${PERSON_B.toLowerCase()}`;
        const keyC = `${ENTITY_ID.toLowerCase()}:${PERSON_C.toLowerCase()}`;

        expect(resolved.get(keyA)?.map(e => e.NormalizedValue)).toEqual([
            'alice@example.com',
            'alice.alt@example.com',
        ]);
        expect(resolved.get(keyB)?.map(e => e.NormalizedValue)).toEqual([
            'bob.primary@example.com',
            'bob.backup@example.com',
        ]);
        // Also reachable under exact uppercase RecordID key (MJ 6.3.0-edge.4 SQL Server PrincipalRecordKey).
        expect(resolved.get(`${ENTITY_ID.toLowerCase()}:${PERSON_B.toUpperCase()}`)?.map(e => e.NormalizedValue)).toEqual([
            'bob.primary@example.com',
            'bob.backup@example.com',
        ]);
        // Person C has no email on Person.Email or ContactMethod — omitted from map per contract.
        expect(resolved.has(keyC)).toBe(false);

        // Exactly 4 unique endpoints upserted and 4 principal links created (deduped Alice).
        expect(savedEndpoints).toHaveLength(4);
        expect(savedLinks).toHaveLength(4);
        // Never includes an unowned address.
        expect(savedEndpoints.some(e => e.NormalizedValue === 'stranger@other.example')).toBe(false);
        expect(savedEndpoints[0].ValueHash).toBe(computePersonEndpointHash('alice@example.com'));
        expect(savedEndpoints[0].Domain).toBe('example.com');
    });

    it('reuses existing Communication Endpoints and refreshes stale Endpoint Principal links (>= 24h) without creating duplicates', async () => {
        const { mdProvider, rvProvider, savedEndpoints, savedLinks } = makeHarness();
        const existingHash = computePersonEndpointHash('alice@example.com');
        const staleSave = vi.fn(async () => true);

        runViewMock.mockImplementation(async (opts: { EntityName: string }) => {
            switch (opts.EntityName) {
                case 'MJ_BizApps_Common: People':
                    return { Success: true, Results: [{ ID: PERSON_A, Email: 'alice@example.com', Phone: null, Status: 'Active' }] };
                case 'MJ_BizApps_Common: Contact Types':
                    return { Success: true, Results: [] };
                case 'MJ: Communication Endpoints':
                    return {
                        Success: true,
                        Results: [{
                            ID: 'EP-EXISTING-1',
                            BaseMessageTypeID: EMAIL_CHANNEL_ID,
                            NormalizedValue: 'alice@example.com',
                            ValueHash: existingHash,
                            Domain: 'example.com',
                            Status: 'Active',
                        }],
                    };
                case 'MJ: Communication Endpoint Principals':
                    return {
                        Success: true,
                        Results: [{
                            ID: 'LK-EXISTING-1',
                            CommunicationEndpointID: 'EP-EXISTING-1',
                            EntityID: ENTITY_ID.toUpperCase(),
                            RecordID: PERSON_A.toUpperCase(),
                            FirstSeenAt: new Date('2026-01-01T00:00:00Z'),
                            LastSeenAt: new Date('2026-01-01T00:00:00Z'),
                            Save: staleSave,
                        }],
                    };
                default:
                    throw new Error(`Unexpected RunView: ${opts.EntityName}`);
            }
        });

        const driver = new CommonPersonCommunicationPrincipal(mdProvider, rvProvider);
        const resolved = await driver.ResolveEndpoints(
            [{ EntityID: ENTITY_ID, RecordID: PERSON_A }],
            EMAIL_CHANNEL_ID,
            CONTEXT_USER,
        );

        expect(resolved.get(`${ENTITY_ID.toLowerCase()}:${PERSON_A.toLowerCase()}`)?.[0].CommunicationEndpointID).toBe('EP-EXISTING-1');
        expect(savedEndpoints).toHaveLength(0);
        expect(savedLinks).toHaveLength(0);
        expect(staleSave).toHaveBeenCalledTimes(1);
    });

    it('excludes Deceased and Inactive people (only Active people resolve endpoints) and loads Status when RecordData omits it', async () => {
        const { mdProvider, rvProvider, savedEndpoints, savedLinks } = makeHarness();

        runViewMock.mockImplementation(async (opts: { EntityName: string; ExtraFilter?: string }) => {
            switch (opts.EntityName) {
                case 'MJ_BizApps_Common: People':
                    return {
                        Success: true,
                        Results: [
                            { ID: PERSON_A, Email: 'active@example.com', Phone: null, Status: 'Active' },
                            { ID: PERSON_B, Email: 'inactive@example.com', Phone: null, Status: 'Inactive' },
                            { ID: PERSON_C, Email: 'deceased@example.com', Phone: null, Status: 'Deceased' },
                        ],
                    };
                case 'MJ_BizApps_Common: Contact Types':
                    return {
                        Success: true,
                        Results: [
                            { ID: EMAIL_CT_ID, Name: 'Email', IsActive: true, CommunicationBaseMessageTypeID: EMAIL_CHANNEL_ID },
                        ],
                    };
                case 'MJ_BizApps_Common: Contact Methods':
                    // Must only query Contact Methods for the Active person, never Inactive/Deceased
                    expect(opts.ExtraFilter).toContain(PERSON_A.toLowerCase());
                    expect(opts.ExtraFilter).not.toContain(PERSON_B.toLowerCase());
                    expect(opts.ExtraFilter).not.toContain(PERSON_C.toLowerCase());
                    return { Success: true, Results: [] };
                case 'MJ: Communication Endpoints':
                case 'MJ: Communication Endpoint Principals':
                    return { Success: true, Results: [] };
                default:
                    throw new Error(`Unexpected RunView: ${opts.EntityName}`);
            }
        });

        const driver = new CommonPersonCommunicationPrincipal(mdProvider, rvProvider);
        const resolved = await driver.ResolveEndpoints(
            [
                // Partial RecordData without Status must still load Status from People table
                { EntityID: ENTITY_ID, RecordID: PERSON_A, RecordData: { Email: 'active@example.com' } },
                { EntityID: ENTITY_ID, RecordID: PERSON_B, RecordData: { Email: 'inactive@example.com' } },
                { EntityID: ENTITY_ID, RecordID: PERSON_C, RecordData: { Email: 'deceased@example.com' } },
            ],
            EMAIL_CHANNEL_ID,
            CONTEXT_USER,
        );

        expect(resolved.get(`${ENTITY_ID.toLowerCase()}:${PERSON_A.toLowerCase()}`)?.map((e) => e.NormalizedValue)).toEqual(['active@example.com']);
        expect(resolved.has(`${ENTITY_ID.toLowerCase()}:${PERSON_B.toLowerCase()}`)).toBe(false);
        expect(resolved.has(`${ENTITY_ID.toLowerCase()}:${PERSON_C.toLowerCase()}`)).toBe(false);
        expect(savedEndpoints).toHaveLength(1);
        expect(savedLinks).toHaveLength(1);
    });

    it('throws with context when People, Contact Types, or Contact Methods RunView fails', async () => {
        const { mdProvider, rvProvider } = makeHarness();
        runViewMock.mockResolvedValue({ Success: false, ErrorMessage: 'simulated DB error', Results: [] });

        const driver = new CommonPersonCommunicationPrincipal(mdProvider, rvProvider);
        await expect(
            driver.ResolveEndpoints([{ EntityID: ENTITY_ID, RecordID: PERSON_A }], EMAIL_CHANNEL_ID, CONTEXT_USER),
        ).rejects.toThrow(/MJ_BizApps_Common: People.*simulated DB error/);
    });

    it('ResolveAttributes returns DisplayName with FirstName + LastName fallback', async () => {
        const { mdProvider, rvProvider } = makeHarness();
        runViewMock.mockResolvedValue({
            Success: true,
            Results: [
                { ID: PERSON_A, DisplayName: 'Dr. Alice Smith', FirstName: 'Alice', LastName: 'Smith' },
                { ID: PERSON_B, DisplayName: '', FirstName: 'Bob', LastName: 'Jones' },
            ],
        });

        const driver = new CommonPersonCommunicationPrincipal(mdProvider, rvProvider);
        const attrs = await driver.ResolveAttributes(
            [
                { EntityID: ENTITY_ID, RecordID: PERSON_A },
                { EntityID: ENTITY_ID, RecordID: PERSON_B },
            ],
            CONTEXT_USER,
        );

        expect(attrs.get(`${ENTITY_ID.toLowerCase()}:${PERSON_A.toLowerCase()}`)?.FullName).toBe('Dr. Alice Smith');
        expect(attrs.get(`${ENTITY_ID.toLowerCase()}:${PERSON_B.toLowerCase()}`)?.FullName).toBe('Bob Jones');
    });

    it('ResolveJurisdiction returns null for every record', async () => {
        const { mdProvider, rvProvider } = makeHarness();
        const driver = new CommonPersonCommunicationPrincipal(mdProvider, rvProvider);
        const res = await driver.ResolveJurisdiction(
            [{ EntityID: ENTITY_ID, RecordID: PERSON_A }],
            CONTEXT_USER,
        );
        expect(res.get(`${ENTITY_ID.toLowerCase()}:${PERSON_A.toLowerCase()}`)).toBeNull();
    });

    it('normalizes email and phone addresses consistently with MJ endpoint hashing', () => {
        const email = normalizePersonEndpointAddress('  Alice+Tag@Example.COM  ', 'Email');
        expect(email).not.toBeNull();
        expect(email!.NormalizedValue).toBe('alice+tag@example.com');
        expect(email!.Domain).toBe('example.com');
        expect(email!.ValueHash).toBe(computePersonEndpointHash('alice+tag@example.com'));

        const phone = normalizePersonEndpointAddress(' +1 (555) 123-4567 ', 'Phone');
        expect(phone?.NormalizedValue).toBe('+15551234567');
        expect(normalizePersonEndpointAddress('   ', 'Email')).toBeNull();
    });
});

describe('Common People communication principal metadata', () => {
    it('declares MJ: Communication Principals, MJ: Entity Communication Message Types (Email), and directoryOrder with explicit UUID primaryKeys and no sync blocks', () => {
        const syncConfig = JSON.parse(readFileSync(resolve(REPO_ROOT, 'metadata/.mj-sync.json'), 'utf8')) as {
            directoryOrder: string[];
        };
        const pIdx = syncConfig.directoryOrder.indexOf('communication-principals');
        const mtIdx = syncConfig.directoryOrder.indexOf('entity-communication-message-types');
        expect(pIdx).toBeGreaterThan(-1);
        expect(mtIdx).toBeGreaterThan(pIdx);

        const principals = JSON.parse(
            readFileSync(resolve(REPO_ROOT, 'metadata/communication-principals/.communication-principals.json'), 'utf8'),
        ) as Array<{ fields: Record<string, unknown>; primaryKey?: { ID?: string }; sync?: unknown }>;
        expect(principals).toHaveLength(1);
        expect(principals[0].fields.EntityID).toBe('@lookup:MJ: Entities.Name=MJ_BizApps_Common: People');
        expect(principals[0].fields.DriverClass).toBe('CommonPersonCommunicationPrincipal');
        expect(principals[0].fields.Status).toBe('Active');
        expect(principals[0].primaryKey?.ID).toMatch(/^[0-9A-F-]{36}$/i);
        expect(principals[0].sync).toBeUndefined();

        const msgTypes = JSON.parse(
            readFileSync(resolve(REPO_ROOT, 'metadata/entity-communication-message-types/.entity-communication-message-types.json'), 'utf8'),
        ) as Array<{
            fields: Record<string, unknown>;
            primaryKey?: { ID?: string };
            sync?: unknown;
            relatedEntities?: Record<string, Array<{ fields: Record<string, unknown>; primaryKey?: { ID?: string }; sync?: unknown }>>;
        }>;
        expect(msgTypes).toHaveLength(1);
        expect(msgTypes[0].fields.EntityID).toBe('@lookup:MJ: Entities.Name=MJ_BizApps_Common: People');
        expect(msgTypes[0].fields.BaseMessageTypeID).toBe('@lookup:MJ: Communication Base Message Types.Type=Email');
        expect(msgTypes[0].fields.IsActive).toBe(true);
        expect(msgTypes[0].primaryKey?.ID).toMatch(/^[0-9A-F-]{36}$/i);
        expect(msgTypes[0].sync).toBeUndefined();

        const fields = msgTypes[0].relatedEntities?.['MJ: Entity Communication Fields'] ?? [];
        expect(fields).toHaveLength(1);
        expect(fields[0].fields.FieldName).toBe('Email');
        expect(fields[0].fields.Priority).toBe(1);
        expect(fields[0].primaryKey?.ID).toMatch(/^[0-9A-F-]{36}$/i);
        expect(fields[0].sync).toBeUndefined();
    });
});
