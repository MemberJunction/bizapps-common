import { execFileSync } from 'node:child_process';
import { existsSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { describe, expect, it } from 'vitest';
import type { RunViewParams, RunViewResult, UserInfo } from '@memberjunction/core';
import { NormalizeUUID, UUIDsEqual } from '@memberjunction/global';
import type { IntegrationCheckContext } from '@memberjunction/testing-integration/registry';
import { COMMON_ENTITIES } from '../entity-names.js';
import {
    CANONICAL_ADDRESSES,
    CANONICAL_ORGANIZATIONS,
    CANONICAL_PEOPLE,
    CANONICAL_RELATIONSHIPS,
} from '../world/canonical-ids.js';
import { ZERO_GIT_SHA, type CommonWorldManifest } from '../world/export-world-manifest.js';
import {
    EXPECTED_CANONICAL_RECORD_COUNT,
    LoadWorld,
    VerifyAndEmitCommonWorldManifest,
} from '../world/load-world.js';

interface FakeRow {
    ID: string;
    Name?: string;
    Code?: string;
    Email?: string;
    OrganizationTypeID?: string;
    ParentID?: string;
    Status?: string;
    Website?: string;
    FirstName?: string;
    LastName?: string;
    Title?: string;
    PhotoURL?: string;
    Line1?: string;
    City?: string;
    StateProvince?: string;
    PostalCode?: string;
    Country?: string;
    AddressID?: string;
    EntityID?: string;
    RecordID?: string;
    AddressTypeID?: string;
    IsPrimary?: boolean;
    PersonID?: string;
    ContactTypeID?: string;
    Value?: string;
    RelationshipTypeID?: string;
    FromPersonID?: string;
    ToOrganizationID?: string;
}

class FakeEntityObject implements FakeRow {
    public ID = '';
    public Name?: string;
    public Code?: string;
    public Email?: string;
    public OrganizationTypeID?: string;
    public ParentID?: string;
    public Status?: string;
    public Website?: string;
    public FirstName?: string;
    public LastName?: string;
    public Title?: string;
    public PhotoURL?: string;
    public Line1?: string;
    public City?: string;
    public StateProvince?: string;
    public PostalCode?: string;
    public Country?: string;
    public AddressID?: string;
    public EntityID?: string;
    public RecordID?: string;
    public AddressTypeID?: string;
    public IsPrimary?: boolean;
    public PersonID?: string;
    public ContactTypeID?: string;
    public Value?: string;
    public RelationshipTypeID?: string;
    public FromPersonID?: string;
    public ToOrganizationID?: string;
    public LatestResult: { CompleteMessage?: string } = {};
    public PrimaryKey: { KeyValuePairs: Array<{ FieldName: string; Value: string }> } = {
        KeyValuePairs: [],
    };

    private isNew = false;

    constructor(
        private readonly entityName: string,
        private readonly db: FakeWorldDatabase,
    ) {}

    public NewRecord(): boolean {
        this.isNew = true;
        this.ID = '';
        return true;
    }

    public async InnerLoad(key: { KeyValuePairs: Array<{ FieldName: string; Value: string }> }): Promise<boolean> {
        const idPair = key.KeyValuePairs.find((p) => p.FieldName === 'ID');
        if (!idPair) return false;
        const found = this.db.getRowById(this.entityName, idPair.Value);
        if (!found) return false;
        Object.assign(this, found);
        this.isNew = false;
        return true;
    }

    public async Save(): Promise<boolean> {
        if (!this.ID) {
            this.LatestResult = { CompleteMessage: 'ID is required in fake DB' };
            return false;
        }
        const snapshot: FakeRow = {
            ID: this.ID,
            Name: this.Name,
            Code: this.Code,
            Email: this.Email,
            OrganizationTypeID: this.OrganizationTypeID,
            ParentID: this.ParentID,
            Status: this.Status,
            Website: this.Website,
            FirstName: this.FirstName,
            LastName: this.LastName,
            Title: this.Title,
            PhotoURL: this.PhotoURL,
            Line1: this.Line1,
            City: this.City,
            StateProvince: this.StateProvince,
            PostalCode: this.PostalCode,
            Country: this.Country,
            AddressID: this.AddressID,
            EntityID: this.EntityID,
            RecordID: this.RecordID,
            AddressTypeID: this.AddressTypeID,
            IsPrimary: this.IsPrimary,
            PersonID: this.PersonID,
            ContactTypeID: this.ContactTypeID,
            Value: this.Value,
            RelationshipTypeID: this.RelationshipTypeID,
            FromPersonID: this.FromPersonID,
            ToOrganizationID: this.ToOrganizationID,
        };
        this.db.upsert(this.entityName, snapshot, this.isNew);
        this.isNew = false;
        return true;
    }
}

class FakeWorldDatabase {
    public readonly tables = new Map<string, FakeRow[]>();
    public runViewsCalls = 0;
    public lastBatchEntities: string[] = [];

    constructor() {
        this.tables.set(COMMON_ENTITIES.OrganizationType, [
            { ID: '10000000-0000-4000-8000-000000000001', Name: 'Corporation' },
            { ID: '10000000-0000-4000-8000-000000000002', Name: 'LLC' },
            { ID: '10000000-0000-4000-8000-000000000003', Name: 'Non-Profit' },
            { ID: '10000000-0000-4000-8000-000000000004', Name: 'Educational Institution' },
        ]);
        this.tables.set(COMMON_ENTITIES.AddressType, [
            { ID: '20000000-0000-4000-8000-000000000001', Name: 'Work' },
        ]);
        this.tables.set(COMMON_ENTITIES.ContactType, [
            { ID: '30000000-0000-4000-8000-000000000001', Name: 'Email' },
        ]);
        this.tables.set(COMMON_ENTITIES.RelationshipType, [
            { ID: '40000000-0000-4000-8000-000000000001', Name: 'Employee' },
        ]);
        this.tables.set(COMMON_ENTITIES.Organization, []);
        this.tables.set(COMMON_ENTITIES.Person, []);
        this.tables.set(COMMON_ENTITIES.Address, []);
        this.tables.set(COMMON_ENTITIES.AddressLink, []);
        this.tables.set(COMMON_ENTITIES.ContactMethod, []);
        this.tables.set(COMMON_ENTITIES.Relationship, []);
    }

    public getRows(entityName: string): FakeRow[] {
        return this.tables.get(entityName) ?? [];
    }

    public getRowById(entityName: string, id: string): FakeRow | undefined {
        return this.getRows(entityName).find((row) => UUIDsEqual(row.ID, id));
    }

    public upsert(entityName: string, row: FakeRow, isNew: boolean): void {
        const list = this.getRows(entityName);
        if (!this.tables.has(entityName)) {
            this.tables.set(entityName, list);
        }
        const existingIdx = list.findIndex((r) => UUIDsEqual(r.ID, row.ID));
        if (existingIdx >= 0) {
            list[existingIdx] = row;
            return;
        }
        if (isNew || existingIdx < 0) {
            list.push(row);
        }
    }

    public filterRows(entityName: string, extraFilter: string): FakeRow[] {
        const rows = this.getRows(entityName);
        const filter = (extraFilter ?? '').trim();
        if (!filter) return [...rows];

        const idInMatch = filter.match(/^ID IN \((.+)\)$/);
        if (idInMatch) {
            const targetIds = new Set(
                idInMatch[1]
                    .split(',')
                    .map((s) => s.trim().replace(/^'|'$/g, '').replace(/''/g, "'"))
                    .map((id) => NormalizeUUID(id)),
            );
            return rows.filter((row) => targetIds.has(NormalizeUUID(row.ID)));
        }

        const emailMatch = filter.match(/^Email = '((?:''|[^'])*)'$/);
        if (emailMatch) {
            const email = emailMatch[1].replace(/''/g, "'");
            return rows.filter((row) => row.Email === email);
        }

        const addrMatch = filter.match(/^Line1 = '((?:''|[^'])*)' AND City = '((?:''|[^'])*)'$/);
        if (addrMatch) {
            const line1 = addrMatch[1].replace(/''/g, "'");
            const city = addrMatch[2].replace(/''/g, "'");
            return rows.filter((row) => row.Line1 === line1 && row.City === city);
        }

        const linkMatch = filter.match(/^AddressID = '([^']+)' AND RecordID = '([^']+)'$/);
        if (linkMatch) {
            return rows.filter(
                (row) => UUIDsEqual(row.AddressID, linkMatch[1]) && UUIDsEqual(row.RecordID, linkMatch[2]),
            );
        }

        const contactMatch = filter.match(/^PersonID = '([^']+)' AND Value = '((?:''|[^'])*)'$/);
        if (contactMatch) {
            const value = contactMatch[2].replace(/''/g, "'");
            return rows.filter((row) => UUIDsEqual(row.PersonID, contactMatch[1]) && row.Value === value);
        }

        const relMatch = filter.match(/^FromPersonID = '([^']+)' AND ToOrganizationID = '([^']+)'$/);
        if (relMatch) {
            return rows.filter(
                (row) => UUIDsEqual(row.FromPersonID, relMatch[1]) && UUIDsEqual(row.ToOrganizationID, relMatch[2]),
            );
        }

        throw new Error(`Unsupported fake filter on ${entityName}: ${filter}`);
    }

    public createContext(config?: Record<string, string | boolean>): IntegrationCheckContext {
        const db = this;
        const provider = {
            EntityByName(name: string) {
                if (name === COMMON_ENTITIES.Organization) {
                    return { ID: '50000000-0000-4000-8000-000000000001', Name: name };
                }
                return undefined;
            },
            async GetEntityObject(name: string) {
                return new FakeEntityObject(name, db);
            },
            async RunView(params: RunViewParams): Promise<RunViewResult<FakeRow>> {
                return {
                    Success: true,
                    Results: db.filterRows(params.EntityName ?? '', params.ExtraFilter ?? ''),
                    RowCount: 0,
                    TotalRowCount: 0,
                    ExecutionTime: 0,
                    ErrorMessage: '',
                    UserViewRunID: '',
                };
            },
            async RunViews(paramsList: RunViewParams[]): Promise<Array<RunViewResult<FakeRow>>> {
                db.runViewsCalls += 1;
                db.lastBatchEntities = paramsList.map((p) => p.EntityName ?? '');
                return paramsList.map((params) => {
                    const results = db.filterRows(params.EntityName ?? '', params.ExtraFilter ?? '');
                    return {
                        Success: true,
                        Results: results,
                        RowCount: results.length,
                        TotalRowCount: results.length,
                        ExecutionTime: 0,
                        ErrorMessage: '',
                        UserViewRunID: '',
                    };
                });
            },
        };

        const ctx: Partial<IntegrationCheckContext> = {
            User: { ID: '90000000-0000-4000-8000-000000000001', Email: 'test@example.com' } as UserInfo,
            Provider: provider as IntegrationCheckContext['Provider'],
            Config: config,
        };
        return ctx as IntegrationCheckContext;
    }
}

const FIXED_TIMESTAMP = '2026-12-22T00:00:00.000Z';
const FIXED_SHA = '7ffe30e000000000000000000000000000000000';
const STALE_RANDOM_ID = 'DEADBEEF-DEAD-4BEE-8EEF-DEADBEEF0001';

describe('LoadWorld & CW3 VerifyAndEmitCommonWorldManifest', () => {
    it('creates all 99 canonical records with hardcoded RFC-4122 UUIDs on a clean database', async () => {
        const db = new FakeWorldDatabase();
        const world = await LoadWorld(db.createContext());

        expect(Object.keys(world.Organizations)).toHaveLength(CANONICAL_ORGANIZATIONS.length);
        expect(Object.keys(world.People)).toHaveLength(CANONICAL_PEOPLE.length);
        expect(Object.keys(world.Addresses)).toHaveLength(CANONICAL_ADDRESSES.length);
        expect(db.getRows(COMMON_ENTITIES.Organization)).toHaveLength(CANONICAL_ORGANIZATIONS.length);
        expect(db.getRows(COMMON_ENTITIES.Person)).toHaveLength(CANONICAL_PEOPLE.length);
        expect(db.getRows(COMMON_ENTITIES.Address)).toHaveLength(CANONICAL_ADDRESSES.length);
        expect(db.getRows(COMMON_ENTITIES.AddressLink)).toHaveLength(CANONICAL_ADDRESSES.length);
        expect(db.getRows(COMMON_ENTITIES.ContactMethod)).toHaveLength(CANONICAL_PEOPLE.length);
        expect(db.getRows(COMMON_ENTITIES.Relationship)).toHaveLength(CANONICAL_RELATIONSHIPS.length);

        const total =
            db.getRows(COMMON_ENTITIES.Organization).length +
            db.getRows(COMMON_ENTITIES.Person).length +
            db.getRows(COMMON_ENTITIES.Address).length +
            db.getRows(COMMON_ENTITIES.AddressLink).length +
            db.getRows(COMMON_ENTITIES.ContactMethod).length +
            db.getRows(COMMON_ENTITIES.Relationship).length;
        expect(total).toBe(EXPECTED_CANONICAL_RECORD_COUNT);

        for (const org of CANONICAL_ORGANIZATIONS) {
            expect(UUIDsEqual(db.getRowById(COMMON_ENTITIES.Organization, org.ID)?.ID, org.ID)).toBe(true);
        }
        for (const person of CANONICAL_PEOPLE) {
            expect(UUIDsEqual(db.getRowById(COMMON_ENTITIES.Person, person.ID)?.ID, person.ID)).toBe(true);
            expect(UUIDsEqual(db.getRowById(COMMON_ENTITIES.ContactMethod, person.ContactMethodID)?.ID, person.ContactMethodID)).toBe(true);
        }
        for (const addr of CANONICAL_ADDRESSES) {
            expect(UUIDsEqual(db.getRowById(COMMON_ENTITIES.Address, addr.ID)?.ID, addr.ID)).toBe(true);
            expect(UUIDsEqual(db.getRowById(COMMON_ENTITIES.AddressLink, addr.LinkID)?.ID, addr.LinkID)).toBe(true);
        }
        for (const rel of CANONICAL_RELATIONSHIPS) {
            expect(UUIDsEqual(db.getRowById(COMMON_ENTITIES.Relationship, rel.ID)?.ID, rel.ID)).toBe(true);
        }
    });

    it('accepts existing canonical records regardless of UUID casing (PG lowercase vs SQL Server uppercase)', async () => {
        const db = new FakeWorldDatabase();
        const ctx = db.createContext();
        await LoadWorld(ctx);

        for (const table of db.tables.values()) {
            for (const row of table) {
                row.ID = row.ID.toLowerCase();
            }
        }

        await expect(LoadWorld(ctx)).resolves.toBeDefined();
    });

    it.each([
        {
            name: 'Organization',
            entity: COMMON_ENTITIES.Organization,
            seed: (db: FakeWorldDatabase) => {
                db.getRows(COMMON_ENTITIES.Organization).push({
                    ID: STALE_RANDOM_ID,
                    Email: CANONICAL_ORGANIZATIONS[0].Email,
                });
            },
            expectedId: CANONICAL_ORGANIZATIONS[0].ID,
        },
        {
            name: 'Person',
            entity: COMMON_ENTITIES.Person,
            seed: (db: FakeWorldDatabase) => {
                db.getRows(COMMON_ENTITIES.Person).push({
                    ID: STALE_RANDOM_ID,
                    Email: CANONICAL_PEOPLE[0].Email,
                });
            },
            expectedId: CANONICAL_PEOPLE[0].ID,
        },
        {
            name: 'Address',
            entity: COMMON_ENTITIES.Address,
            seed: (db: FakeWorldDatabase) => {
                db.getRows(COMMON_ENTITIES.Address).push({
                    ID: STALE_RANDOM_ID,
                    Line1: CANONICAL_ADDRESSES[0].Line1,
                    City: CANONICAL_ADDRESSES[0].City,
                });
            },
            expectedId: CANONICAL_ADDRESSES[0].ID,
        },
        {
            name: 'AddressLink',
            entity: COMMON_ENTITIES.AddressLink,
            seed: (db: FakeWorldDatabase) => {
                db.getRows(COMMON_ENTITIES.AddressLink).push({
                    ID: STALE_RANDOM_ID,
                    AddressID: CANONICAL_ADDRESSES[0].ID,
                    RecordID: CANONICAL_ORGANIZATIONS[0].ID,
                });
            },
            expectedId: CANONICAL_ADDRESSES[0].LinkID,
        },
        {
            name: 'ContactMethod',
            entity: COMMON_ENTITIES.ContactMethod,
            seed: (db: FakeWorldDatabase) => {
                db.getRows(COMMON_ENTITIES.ContactMethod).push({
                    ID: STALE_RANDOM_ID,
                    PersonID: CANONICAL_PEOPLE[0].ID,
                    Value: CANONICAL_PEOPLE[0].Email,
                });
            },
            expectedId: CANONICAL_PEOPLE[0].ContactMethodID,
        },
        {
            name: 'Relationship',
            entity: COMMON_ENTITIES.Relationship,
            seed: (db: FakeWorldDatabase) => {
                db.getRows(COMMON_ENTITIES.Relationship).push({
                    ID: STALE_RANDOM_ID,
                    FromPersonID: CANONICAL_PEOPLE[0].ID,
                    ToOrganizationID: CANONICAL_ORGANIZATIONS[0].ID,
                });
            },
            expectedId: CANONICAL_RELATIONSHIPS[0].ID,
        },
    ])('fails loudly when an existing $name matches natural key with a non-canonical ID', async ({ seed, expectedId }) => {
        const db = new FakeWorldDatabase();
        seed(db);

        await expect(LoadWorld(db.createContext())).rejects.toThrow(
            new RegExp(`${STALE_RANDOM_ID}.*${expectedId}.*Reseed from a clean database`, 'i'),
        );
    });

    it('CW3 verifies all 99 canonical IDs in one batched RunViews call and writes world-manifest.common.json', async () => {
        const dir = mkdtempSync(join(tmpdir(), 'common-world-cw3-'));
        try {
            const upstreamPath = join(dir, 'world-manifest.core-mj.json');
            const outPath = join(dir, 'world-manifest.common.json');
            const upstream: CommonWorldManifest = {
                SchemaVersion: 1,
                Layer: {
                    AppSlug: 'core-mj',
                    Version: '6.3.0-edge.4',
                    GitSha: '5ab55d5be5000000000000000000000000000000',
                    HasNewCommitsSincePriorEdge: true,
                    DependsOn: [],
                },
                Identities: {
                    noGrant: {
                        UserId: 'A137189D-8744-476C-838C-DA9ACA3C1E56',
                        Email: 'nogrant@core-mj.test',
                        AppSlug: 'core-mj',
                        RoleNames: [],
                    },
                },
                Records: {
                    'core-mj.queries.smoke': {
                        Entity: 'MJ: Queries',
                        Id: '8BF43477-CBA7-42CB-BE10-7E5906AE010D',
                        AppSlug: 'core-mj',
                    },
                },
                SecurityExpectations: [],
                UiCoverageMap: [],
                GeneratedAt: FIXED_TIMESTAMP,
            };
            writeFileSync(upstreamPath, JSON.stringify(upstream, null, 2), 'utf8');

            const db = new FakeWorldDatabase();
            const ctx = db.createContext({
                worldManifestInput: upstreamPath,
                worldManifestOutput: outPath,
                worldManifestVersion: '7.1.0',
                gitSha: FIXED_SHA,
                generatedAt: FIXED_TIMESTAMP,
            });
            await LoadWorld(ctx);

            const manifest = await VerifyAndEmitCommonWorldManifest(ctx);
            expect(db.runViewsCalls).toBe(1);
            expect(db.lastBatchEntities).toHaveLength(6);
            expect(Object.keys(manifest.Records)).toHaveLength(EXPECTED_CANONICAL_RECORD_COUNT + 1);
            expect(manifest.Records['core-mj.queries.smoke']?.Entity).toBe('MJ: Queries');

            const written = JSON.parse(readFileSync(outPath, 'utf8')) as CommonWorldManifest;
            expect(written.Layers?.map((l) => l.AppSlug)).toEqual(['core-mj', 'mj-bizapps-common']);
            expect(written.Identities.noGrant?.Email).toBe('nogrant@core-mj.test');
            expect(written.GeneratedAt).toBe(FIXED_TIMESTAMP);

            // Non-40-hex gitSha must fail closed without writing the manifest.
            const badShaOut = join(dir, 'bad-sha.json');
            await expect(
                VerifyAndEmitCommonWorldManifest(
                    db.createContext({
                        worldManifestOutput: badShaOut,
                        worldManifestVersion: '7.1.0',
                        gitSha: 'HEAD',
                        generatedAt: FIXED_TIMESTAMP,
                    }),
                ),
            ).rejects.toThrow(/40-character hexadecimal git commit SHA/);
            expect(existsSync(badShaOut)).toBe(false);

            // Removing one canonical row must fail closed.
            db.getRows(COMMON_ENTITIES.Relationship).pop();
            const missingOut = join(dir, 'should-not-exist.json');
            await expect(
                VerifyAndEmitCommonWorldManifest(
                    db.createContext({
                        worldManifestOutput: missingOut,
                        worldManifestVersion: '7.1.0',
                        gitSha: FIXED_SHA,
                        generatedAt: FIXED_TIMESTAMP,
                    }),
                ),
            ).rejects.toThrow(/missing from the database/i);
            expect(existsSync(missingOut)).toBe(false);
        } finally {
            rmSync(dir, { recursive: true, force: true });
        }
    });

    it('CW3 resolves repo HEAD when neither config.gitSha nor GIT_SHA is set and rejects all-zero SHA', async () => {
        const dir = mkdtempSync(join(tmpdir(), 'common-world-gitsha-'));
        const repoRoot = resolve(dirname(fileURLToPath(import.meta.url)), '..', '..', '..', '..');
        const expectedHead = execFileSync('git', ['rev-parse', '--verify', 'HEAD'], {
            cwd: repoRoot,
            encoding: 'utf8',
        }).trim();
        const prevGitSha = process.env.GIT_SHA;

        try {
            delete process.env.GIT_SHA;
            const db = new FakeWorldDatabase();
            await LoadWorld(db.createContext());

            const outPath = join(dir, 'world-manifest.common.json');
            const manifest = await VerifyAndEmitCommonWorldManifest(
                db.createContext({
                    worldManifestOutput: outPath,
                    worldManifestVersion: '7.1.0',
                    generatedAt: FIXED_TIMESTAMP,
                }),
            );
            expect(manifest.Layer.GitSha).toBe(expectedHead);
            expect(manifest.Layer.GitSha).not.toBe(ZERO_GIT_SHA);

            const written = JSON.parse(readFileSync(outPath, 'utf8')) as CommonWorldManifest;
            expect(written.Layer.GitSha).toBe(expectedHead);

            const zeroShaOut = join(dir, 'zero-sha.json');
            await expect(
                VerifyAndEmitCommonWorldManifest(
                    db.createContext({
                        worldManifestOutput: zeroShaOut,
                        worldManifestVersion: '7.1.0',
                        gitSha: ZERO_GIT_SHA,
                        generatedAt: FIXED_TIMESTAMP,
                    }),
                ),
            ).rejects.toThrow(/non-zero 40-character/);
            expect(existsSync(zeroShaOut)).toBe(false);
        } finally {
            if (prevGitSha === undefined) {
                delete process.env.GIT_SHA;
            } else {
                process.env.GIT_SHA = prevGitSha;
            }
            rmSync(dir, { recursive: true, force: true });
        }
    });
});
