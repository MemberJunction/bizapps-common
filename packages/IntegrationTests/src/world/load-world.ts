/**
 * COM-WORLD — committed party directory over the GraphQL wire.
 *
 * Types (Organization Type, Address Type, Contact Type, Relationship Type) are
 * LOOKED UP from shipped metadata. Missing types fail loudly.
 *
 * People, organizations, addresses, contact methods and relationships are
 * upserted through typed entity subclasses via ctx.Provider.
 */
import type { IntegrationCheckContext } from '@memberjunction/testing-integration/registry';
import { Assert } from '@memberjunction/testing-integration/registry';
import {
    mjBizAppsCommonAddressEntity,
    mjBizAppsCommonAddressLinkEntity,
    mjBizAppsCommonContactMethodEntity,
    mjBizAppsCommonOrganizationEntity,
    mjBizAppsCommonPersonEntity,
    mjBizAppsCommonRelationshipEntity,
} from '@mj-biz-apps/common-entities';
import { COMMON_ENTITIES, WORLD_EMAIL_DOMAIN, WorldAvatarURL } from '../entity-names.js';
import { FindId, FindRows, Quote, RequireSave } from '../wire.js';
import {
    CANONICAL_ADDRESSES,
    CANONICAL_ORGANIZATIONS,
    CANONICAL_PEOPLE,
    CANONICAL_RELATIONSHIPS,
} from './canonical-ids.js';
import { SetWorld, type WorldPerson, type WorldState } from './world.js';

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
        await RequireSave(org, `Organization ${def.Code}`);
        world.Organizations[def.Code] = { ID: org.ID, Code: def.Code, Name: def.Name };
    }
}

async function loadPeople(ctx: IntegrationCheckContext, world: WorldState): Promise<void> {
    for (const def of CANONICAL_PEOPLE) {
        const existing = await FindId(ctx, COMMON_ENTITIES.Person, `Email = '${Quote(def.Email)}'`);
        const person = await ctx.Provider.GetEntityObject<mjBizAppsCommonPersonEntity>(COMMON_ENTITIES.Person, ctx.User);
        if (existing) {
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
        await RequireSave(person, `Person ${def.Email}`);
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
        await RequireSave(address, `Address ${def.Key}`);
        world.Addresses[def.Key] = address.ID;

        const linkFilter = `AddressID = '${address.ID}' AND RecordID = '${org.ID}'`;
        const existingLink = await FindId(ctx, COMMON_ENTITIES.AddressLink, linkFilter);
        if (!existingLink) {
            const link = await ctx.Provider.GetEntityObject<mjBizAppsCommonAddressLinkEntity>(COMMON_ENTITIES.AddressLink, ctx.User);
            link.NewRecord();
            link.ID = def.LinkID;
            link.AddressID = address.ID;
            link.EntityID = orgEntity!.ID;
            link.RecordID = org.ID;
            link.AddressTypeID = typeID;
            link.IsPrimary = true;
            await RequireSave(link, `AddressLink ${def.Key}`);
        }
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
        if (existing) continue;
        const method = await ctx.Provider.GetEntityObject<mjBizAppsCommonContactMethodEntity>(COMMON_ENTITIES.ContactMethod, ctx.User);
        method.NewRecord();
        method.ID = def.ContactMethodID;
        method.PersonID = person.ID;
        method.ContactTypeID = emailType;
        method.Value = person.Email;
        method.IsPrimary = true;
        await RequireSave(method, `ContactMethod ${person.Email}`);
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
        if (existing) continue;
        const rel = await ctx.Provider.GetEntityObject<mjBizAppsCommonRelationshipEntity>(COMMON_ENTITIES.Relationship, ctx.User);
        rel.NewRecord();
        rel.ID = job.ID;
        rel.RelationshipTypeID = employeeType;
        rel.FromPersonID = person.ID;
        rel.ToOrganizationID = org.ID;
        rel.Title = job.Title;
        rel.Status = 'Active';
        await RequireSave(rel, `Relationship ${job.Email} → ${job.Org}`);
    }
}


