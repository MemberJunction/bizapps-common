/**
 * COM-WORLD — committed party directory over the GraphQL wire.
 *
 * Types (Organization Type, Address Type, Contact Type, Relationship Type) are
 * LOOKED UP from shipped metadata. Missing types fail loudly.
 *
 * People, organizations, addresses, contact methods and relationships are
 * upserted through typed entity subclasses via ctx.Provider.
 */
import { NormalizeUUID, UUIDsEqual } from '@memberjunction/global';
import type { IntegrationCheckContext } from '@memberjunction/testing-integration/registry';
import { Assert, AssertEqual } from '@memberjunction/testing-integration/registry';
import { existsSync } from 'node:fs';
import {
    mjBizAppsCommonAddressEntity,
    mjBizAppsCommonAddressLinkEntity,
    mjBizAppsCommonContactMethodEntity,
    mjBizAppsCommonOrganizationEntity,
    mjBizAppsCommonPersonEntity,
    mjBizAppsCommonRelationshipEntity,
} from '@mj-biz-apps/common-entities';
import { COMMON_ENTITIES, WORLD_EMAIL_DOMAIN, WorldAvatarURL } from '../entity-names.js';
import { FindId, FindRows, Quote, RequireSave, View } from '../wire.js';
import {
    CANONICAL_ADDRESSES,
    CANONICAL_ORGANIZATIONS,
    CANONICAL_PEOPLE,
    CANONICAL_RELATIONSHIPS,
    COMMON_WORLD_APP_SLUG,
} from './canonical-ids.js';
import {
    BuildCommonWorldManifest,
    LoadUpstreamManifest,
    ResolveGitSha,
    WriteCommonWorldManifest,
    type CommonWorldManifest,
} from './export-world-manifest.js';
import { SetWorld, type WorldPerson, type WorldState } from './world.js';

export const EXPECTED_CANONICAL_RECORD_COUNT =
    CANONICAL_ORGANIZATIONS.length +
    CANONICAL_PEOPLE.length * 2 +
    CANONICAL_ADDRESSES.length * 2 +
    CANONICAL_RELATIONSHIPS.length;

function assertCanonicalId(entityLabel: string, naturalKey: string, existingId: string, expectedId: string): void {
    Assert(
        UUIDsEqual(existingId, expectedId),
        `${entityLabel} '${naturalKey}' exists with ID '${existingId}', expected canonical ID '${expectedId}'. Reseed from a clean database so COM-WORLD matches world-manifest.common.json.`,
    );
}

/**
 * GraphQLDataProvider.Save() omits ReadOnly primary keys on Create mutations, even though
 * MJ's generated Create*Input types and ResolverBase.CreateRecord accept an explicit UUID `ID`.
 * When saving a newly created COM-WORLD record with a canonical ID, temporarily expose `ID`
 * as writable on the client EntityField instance so the canonical UUID travels over GraphQL.
 */
async function saveCanonicalRecord(
    entity: {
        Save: () => Promise<boolean>;
        LatestResult?: { CompleteMessage?: string };
        IsSaved?: boolean;
        Fields?: ReadonlyArray<{ Name: string; IsPrimaryKey: boolean; Value: unknown }>;
    },
    what: string,
): Promise<void> {
    const idField = !entity.IsSaved
        ? entity.Fields?.find((f) => f.IsPrimaryKey && f.Name === 'ID' && f.Value != null)
        : undefined;
    if (idField) {
        Object.defineProperty(idField, 'ReadOnly', { value: false, configurable: true });
    }
    try {
        await RequireSave(entity, what);
    } finally {
        if (idField) {
            delete (idField as unknown as Record<string, unknown>)['ReadOnly'];
        }
    }
}

function readConfigString(config: IntegrationCheckContext['Config'], key: string): string | null {
    if (!config) return null;
    const value = config[key];
    if (typeof value !== 'string') return null;
    const trimmed = value.trim();
    return trimmed.length > 0 ? trimmed : null;
}

function readConfigBoolean(config: IntegrationCheckContext['Config'], key: string): boolean | null {
    if (!config) return null;
    const value = config[key];
    return typeof value === 'boolean' ? value : null;
}

function readEnvString(key: string): string | null {
    const value = process.env[key];
    if (typeof value !== 'string') return null;
    const trimmed = value.trim();
    return trimmed.length > 0 ? trimmed : null;
}

export async function LoadWorld(ctx: IntegrationCheckContext): Promise<WorldState> {
    const world: WorldState = {
        OrganizationTypeIDs: await nameMap(ctx, COMMON_ENTITIES.OrganizationType),
        AddressTypeIDs: await nameMap(ctx, COMMON_ENTITIES.AddressType),
        ContactTypeIDs: await nameMap(ctx, COMMON_ENTITIES.ContactType),
        RelationshipTypeIDs: await nameMap(ctx, COMMON_ENTITIES.RelationshipType),
        Organizations: {},
        People: {},
        Addresses: {},
    };

    for (const needed of ['Corporation', 'LLC', 'Non-Profit', 'Educational Institution']) {
        Assert(!!world.OrganizationTypeIDs[needed], `Organization Type '${needed}' missing — push metadata/organization-types`);
    }
    Assert(!!world.AddressTypeIDs['Work'] || !!world.AddressTypeIDs['Business'] || Object.keys(world.AddressTypeIDs).length > 0, 'no address types');
    Assert(Object.keys(world.ContactTypeIDs).length > 0, 'no contact types — push metadata/contact-types');
    Assert(Object.keys(world.RelationshipTypeIDs).length > 0, 'no relationship types — push metadata/relationship-types');

    await loadOrganizations(ctx, world);
    await loadPeople(ctx, world);
    await loadAddresses(ctx, world);
    await loadContacts(ctx, world);
    await loadRelationships(ctx, world);

    SetWorld(world);
    return world;
}

export async function GetOrLoadWorld(ctx: IntegrationCheckContext): Promise<WorldState> {
    const { GetWorld } = await import('./world.js');
    return GetWorld() ?? LoadWorld(ctx);
}

/**
 * Verifies all 99 canonical COM-WORLD records exist in the database with their
 * exact hardcoded RFC-4122 UUIDs (in one batched RunViews call), optionally
 * composes on top of an upstream `world-manifest.core-mj.json`, and writes
 * `world-manifest.common.json`.
 */
export async function VerifyAndEmitCommonWorldManifest(
    ctx: IntegrationCheckContext,
): Promise<CommonWorldManifest> {
    const upstreamPath =
        readConfigString(ctx.Config, 'worldManifestInput') ??
        readEnvString('WORLD_MANIFEST_INPUT');
    const outputPath =
        readConfigString(ctx.Config, 'worldManifestOutput') ??
        readEnvString('WORLD_MANIFEST_OUTPUT') ??
        'world-manifest.common.json';
    const version =
        readConfigString(ctx.Config, 'worldManifestVersion') ??
        readEnvString('APP_VERSION') ??
        '7.1.0';
    const gitSha = ResolveGitSha({
        ExplicitSha: readConfigString(ctx.Config, 'gitSha'),
    });
    const hasNewCommits =
        readConfigBoolean(ctx.Config, 'hasNewCommitsSincePriorEdge') ??
        process.env.HAS_NEW_COMMITS_SINCE_PRIOR_EDGE !== 'false';
    const generatedAt = readConfigString(ctx.Config, 'generatedAt') ?? undefined;

    let upstream: CommonWorldManifest | undefined;
    if (upstreamPath) {
        if (existsSync(upstreamPath)) {
            upstream = LoadUpstreamManifest(upstreamPath);
        } else if (readConfigBoolean(ctx.Config, 'requireUpstreamManifest') === true) {
            Assert(false, `Required upstream manifest '${upstreamPath}' was not found.`);
        }
    }

    const manifest = BuildCommonWorldManifest({
        Version: version,
        GitSha: gitSha,
        HasNewCommitsSincePriorEdge: hasNewCommits,
        GeneratedAt: generatedAt,
        UpstreamManifest: upstream,
    });

    const ownRecords = Object.entries(manifest.Records).filter(
        ([, rec]) => rec.AppSlug === COMMON_WORLD_APP_SLUG && rec.Scratch !== true,
    );
    AssertEqual(
        ownRecords.length,
        EXPECTED_CANONICAL_RECORD_COUNT,
        'canonical COM-WORLD record count',
    );

    const recordsByEntity = new Map<string, Array<{ Key: string; Id: string }>>();
    for (const [key, rec] of ownRecords) {
        const list = recordsByEntity.get(rec.Entity) ?? [];
        list.push({ Key: key, Id: rec.Id });
        recordsByEntity.set(rec.Entity, list);
    }

    const entityNames = Array.from(recordsByEntity.keys());
    const batchResults = await View(ctx).RunViews<{ ID: string }>(
        entityNames.map((entityName) => {
            const ids = recordsByEntity
                .get(entityName)!
                .map((entry) => `'${Quote(entry.Id)}'`)
                .join(',');
            return {
                EntityName: entityName,
                ExtraFilter: `ID IN (${ids})`,
                Fields: ['ID'],
                ResultType: 'simple' as const,
            };
        }),
        ctx.User,
    );

    AssertEqual(batchResults.length, entityNames.length, 'RunViews batch result count');

    for (let i = 0; i < entityNames.length; i += 1) {
        const entityName = entityNames[i];
        const res = batchResults[i];
        Assert(res.Success, `RunView ${entityName} failed: ${res.ErrorMessage ?? 'unknown'}`);
        const foundIds = new Set<string>();
        for (const row of res.Results ?? []) {
            foundIds.add(NormalizeUUID(row.ID));
        }
        for (const entry of recordsByEntity.get(entityName)!) {
            Assert(
                foundIds.has(NormalizeUUID(entry.Id)),
                `Canonical record '${entry.Key}' (${entityName} ID '${entry.Id}') is missing from the database. Reseed COM-WORLD from a clean database.`,
            );
        }
    }

    WriteCommonWorldManifest(outputPath, manifest);
    return manifest;
}

async function nameMap(ctx: IntegrationCheckContext, entityName: string): Promise<Record<string, string>> {
    const rows = await FindRows<{ ID: string; Name: string }>(ctx, entityName, '', ['ID', 'Name']);
    const map: Record<string, string> = {};
    for (const row of rows) {
        map[row.Name] = row.ID;
    }
    return map;
}

async function loadOrganizations(ctx: IntegrationCheckContext, world: WorldState): Promise<void> {
    for (const def of CANONICAL_ORGANIZATIONS) {
        const typeID = world.OrganizationTypeIDs[def.Type];
        Assert(!!typeID, `org type ${def.Type} missing`);
        const existing = await FindId(ctx, COMMON_ENTITIES.Organization, `Email = '${Quote(def.Email)}'`);
        const org = await ctx.Provider.GetEntityObject<mjBizAppsCommonOrganizationEntity>(COMMON_ENTITIES.Organization, ctx.User);
        if (existing) {
            assertCanonicalId(COMMON_ENTITIES.Organization, `${def.Code} (${def.Email})`, existing, def.ID);
            const key = org.PrimaryKey;
            key.KeyValuePairs = [{ FieldName: 'ID', Value: existing }];
            await org.InnerLoad(key);
        } else {
            org.NewRecord();
            org.ID = def.ID;
        }
        org.Name = def.Name;
        org.Email = def.Email;
        org.OrganizationTypeID = typeID;
        org.Status = 'Active';
        org.Website = `https://${def.Code.toLowerCase()}.${WORLD_EMAIL_DOMAIN}`;
        if (def.Parent && world.Organizations[def.Parent]) {
            org.ParentID = world.Organizations[def.Parent].ID;
        }
        await saveCanonicalRecord(org, `Organization ${def.Code}`);
        world.Organizations[def.Code] = { ID: org.ID, Code: def.Code, Name: def.Name };
    }
}

async function loadPeople(ctx: IntegrationCheckContext, world: WorldState): Promise<void> {
    for (const def of CANONICAL_PEOPLE) {
        const existing = await FindId(ctx, COMMON_ENTITIES.Person, `Email = '${Quote(def.Email)}'`);
        const person = await ctx.Provider.GetEntityObject<mjBizAppsCommonPersonEntity>(COMMON_ENTITIES.Person, ctx.User);
        if (existing) {
            assertCanonicalId(COMMON_ENTITIES.Person, def.Email, existing, def.ID);
            const key = person.PrimaryKey;
            key.KeyValuePairs = [{ FieldName: 'ID', Value: existing }];
            await person.InnerLoad(key);
        } else {
            person.NewRecord();
            person.ID = def.ID;
        }
        person.FirstName = def.First;
        person.LastName = def.Last;
        person.Email = def.Email;
        person.Title = def.Title;
        person.Status = 'Active';
        person.PhotoURL = WorldAvatarURL(def.Email);
        await saveCanonicalRecord(person, `Person ${def.Email}`);
        const row: WorldPerson = { ID: person.ID, Email: def.Email, FirstName: def.First, LastName: def.Last };
        world.People[def.Email] = row;
    }
}

async function loadAddresses(ctx: IntegrationCheckContext, world: WorldState): Promise<void> {
    const typeID = world.AddressTypeIDs['Work'] ?? world.AddressTypeIDs['Business'] ?? Object.values(world.AddressTypeIDs)[0];
    const md = ctx.Provider;
    const orgEntity = md.EntityByName(COMMON_ENTITIES.Organization);
    Assert(!!orgEntity, 'Organizations entity missing');

    for (const def of CANONICAL_ADDRESSES) {
        const org = world.Organizations[def.Org];
        const existing = await FindId(ctx, COMMON_ENTITIES.Address, `Line1 = '${Quote(def.Line1)}' AND City = '${Quote(def.City)}'`);
        const address = await ctx.Provider.GetEntityObject<mjBizAppsCommonAddressEntity>(COMMON_ENTITIES.Address, ctx.User);
        if (existing) {
            assertCanonicalId(COMMON_ENTITIES.Address, `${def.Key} (${def.Line1}, ${def.City})`, existing, def.ID);
            const key = address.PrimaryKey;
            key.KeyValuePairs = [{ FieldName: 'ID', Value: existing }];
            await address.InnerLoad(key);
        } else {
            address.NewRecord();
            address.ID = def.ID;
        }
        address.Line1 = def.Line1;
        address.City = def.City;
        address.StateProvince = def.State;
        address.PostalCode = def.Postal;
        address.Country = 'US';
        await saveCanonicalRecord(address, `Address ${def.Key}`);
        world.Addresses[def.Key] = address.ID;

        const linkFilter = `AddressID = '${address.ID}' AND RecordID = '${org.ID}'`;
        const existingLink = await FindId(ctx, COMMON_ENTITIES.AddressLink, linkFilter);
        if (existingLink) {
            assertCanonicalId(COMMON_ENTITIES.AddressLink, `${def.Key} -> ${def.Org}`, existingLink, def.LinkID);
            continue;
        }
        const link = await ctx.Provider.GetEntityObject<mjBizAppsCommonAddressLinkEntity>(COMMON_ENTITIES.AddressLink, ctx.User);
        link.NewRecord();
        link.ID = def.LinkID;
        link.AddressID = address.ID;
        link.EntityID = orgEntity!.ID;
        link.RecordID = org.ID;
        link.AddressTypeID = typeID;
        link.IsPrimary = true;
        await saveCanonicalRecord(link, `AddressLink ${def.Key}`);
    }
}

async function loadContacts(ctx: IntegrationCheckContext, world: WorldState): Promise<void> {
    const emailType = world.ContactTypeIDs['Email'] ?? world.ContactTypeIDs['Work Email'] ?? Object.values(world.ContactTypeIDs)[0];
    for (const def of CANONICAL_PEOPLE) {
        const person = world.People[def.Email];
        const existing = await FindId(
            ctx,
            COMMON_ENTITIES.ContactMethod,
            `PersonID = '${person.ID}' AND Value = '${Quote(person.Email)}'`,
        );
        if (existing) {
            assertCanonicalId(COMMON_ENTITIES.ContactMethod, person.Email, existing, def.ContactMethodID);
            continue;
        }
        const method = await ctx.Provider.GetEntityObject<mjBizAppsCommonContactMethodEntity>(COMMON_ENTITIES.ContactMethod, ctx.User);
        method.NewRecord();
        method.ID = def.ContactMethodID;
        method.PersonID = person.ID;
        method.ContactTypeID = emailType;
        method.Value = person.Email;
        method.IsPrimary = true;
        await saveCanonicalRecord(method, `ContactMethod ${person.Email}`);
    }
}

async function loadRelationships(ctx: IntegrationCheckContext, world: WorldState): Promise<void> {
    const employeeType =
        world.RelationshipTypeIDs['Employee'] ??
        world.RelationshipTypeIDs['Employment'] ??
        Object.values(world.RelationshipTypeIDs)[0];

    for (const job of CANONICAL_RELATIONSHIPS) {
        const person = world.People[job.Email];
        const org = world.Organizations[job.Org];
        const existing = await FindId(
            ctx,
            COMMON_ENTITIES.Relationship,
            `FromPersonID = '${person.ID}' AND ToOrganizationID = '${org.ID}'`,
        );
        if (existing) {
            assertCanonicalId(COMMON_ENTITIES.Relationship, `${job.Email} -> ${job.Org}`, existing, job.ID);
            continue;
        }
        const rel = await ctx.Provider.GetEntityObject<mjBizAppsCommonRelationshipEntity>(COMMON_ENTITIES.Relationship, ctx.User);
        rel.NewRecord();
        rel.ID = job.ID;
        rel.RelationshipTypeID = employeeType;
        rel.FromPersonID = person.ID;
        rel.ToOrganizationID = org.ID;
        rel.Title = job.Title;
        rel.Status = 'Active';
        await saveCanonicalRecord(rel, `Relationship ${job.Email} → ${job.Org}`);
    }
}


