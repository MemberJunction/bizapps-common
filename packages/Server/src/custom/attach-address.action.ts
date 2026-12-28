/**
 * `Common.AttachAddress` — server-side entry point for attaching a physical address
 * (`Address` + `AddressLink`) to any entity record in a single transaction (#374).
 *
 * Centralizes Address deduplication, AddressType resolution, and `IsPrimary` demotion
 * so consuming apps (e.g. Forms entity bindings) do not duplicate the two-row write logic.
 */
import { BaseAction } from '@memberjunction/actions';
import type { ActionParam, ActionResultSimple, RunActionParams } from '@memberjunction/actions-base';
import {
    LogError,
    Metadata,
    RunView,
    type DatabaseProviderBase,
    type UserInfo,
} from '@memberjunction/core';
import { RegisterClass, UUIDsEqual } from '@memberjunction/global';
import { IsDatabaseProvider } from '@mj-biz-apps/common-activity-sync';
import type {
    mjBizAppsCommonAddressEntity,
    mjBizAppsCommonAddressLinkEntity,
} from '@mj-biz-apps/common-entities';

export interface AttachAddressInput {
    EntityName: string;
    RecordID: string;
    Line1: string | null;
    Line2: string | null;
    Line3: string | null;
    City: string | null;
    StateProvince: string | null;
    PostalCode: string | null;
    Country: string;
    Latitude: number | null;
    Longitude: number | null;
    AddressTypeID: string | null;
    AddressType: string | null;
    IsPrimary: boolean;
    Rank: number | null;
}

export interface AttachAddressResult {
    AddressID: string;
    AddressLinkID: string;
    ReusedAddress: boolean;
}

interface AddressTypeRow {
    ID: string;
    Name: string;
    DefaultRank: number | null;
}

interface AddressIDRow {
    ID: string;
}

interface ExistingLinkRow {
    ID: string;
    AddressID: string;
    AddressTypeID: string;
    IsPrimary: boolean;
}

function setOutput(params: RunActionParams, name: string, value: unknown): void {
    const existing = params.Params?.find((p) => p.Name?.toLowerCase() === name.toLowerCase());
    if (existing) {
        existing.Value = value;
        return;
    }
    params.Params = params.Params ?? [];
    params.Params.push({ Name: name, Value: value, Type: 'Output' } as ActionParam);
}

function paramValues(params: RunActionParams): Record<string, unknown> {
    const values: Record<string, unknown> = {};
    for (const param of params.Params ?? []) {
        if (param.Name) values[param.Name] = param.Value;
    }
    return values;
}

function trimOrNull(value: unknown): string | null {
    if (typeof value !== 'string') return null;
    const trimmed = value.trim();
    return trimmed.length > 0 ? trimmed : null;
}

function parseOptionalNumber(value: unknown, fieldName: string, errors: string[]): number | null {
    if (value === undefined || value === null || value === '') return null;
    const num = typeof value === 'number' ? value : Number(value);
    if (!Number.isFinite(num)) {
        errors.push(`${fieldName} must be a valid number.`);
        return null;
    }
    return num;
}

function parseBoolean(value: unknown): boolean {
    if (typeof value === 'boolean') return value;
    if (typeof value === 'string') return value.trim().toLowerCase() === 'true' || value.trim() === '1';
    if (typeof value === 'number') return value === 1;
    return false;
}

export function ParseAttachAddressParams(
    raw: Record<string, unknown>,
): { Input: AttachAddressInput | null; Errors: string[] } {
    const errors: string[] = [];
    const entityName = trimOrNull(raw.EntityName);
    const recordID = trimOrNull(raw.RecordID);
    if (!entityName) errors.push('EntityName is required.');
    if (!recordID) errors.push('RecordID is required.');

    const line1 = trimOrNull(raw.Line1);
    const line2 = trimOrNull(raw.Line2);
    const line3 = trimOrNull(raw.Line3);
    const city = trimOrNull(raw.City);
    const stateProvince = trimOrNull(raw.StateProvince);
    const postalCode = trimOrNull(raw.PostalCode);
    const country = trimOrNull(raw.Country) ?? 'US';

    if (!line1 && !city && !stateProvince && !postalCode) {
        errors.push('At least one address field (Line1, City, StateProvince, or PostalCode) is required.');
    }

    const latitude = parseOptionalNumber(raw.Latitude, 'Latitude', errors);
    const longitude = parseOptionalNumber(raw.Longitude, 'Longitude', errors);
    const rank = parseOptionalNumber(raw.Rank, 'Rank', errors);

    if (errors.length > 0) {
        return { Input: null, Errors: errors };
    }

    return {
        Input: {
            EntityName: entityName!,
            RecordID: recordID!,
            Line1: line1,
            Line2: line2,
            Line3: line3,
            City: city,
            StateProvince: stateProvince,
            PostalCode: postalCode,
            Country: country,
            Latitude: latitude,
            Longitude: longitude,
            AddressTypeID: trimOrNull(raw.AddressTypeID),
            AddressType: trimOrNull(raw.AddressType),
            IsPrimary: parseBoolean(raw.IsPrimary),
            Rank: rank !== null ? Math.trunc(rank) : null,
        },
        Errors: [],
    };
}

function escapeSqlLiteral(value: string): string {
    return value.replace(/'/g, "''");
}

function sqlNullableEquals(column: string, value: string | null): string {
    return value === null ? `${column} IS NULL` : `${column} = '${escapeSqlLiteral(value)}'`;
}

async function resolveAddressTypeID(
    input: AttachAddressInput,
    provider: DatabaseProviderBase,
    contextUser: UserInfo,
): Promise<string> {
    if (input.AddressTypeID) {
        return input.AddressTypeID;
    }
    const rv = RunView.FromMetadataProvider(provider);
    const filter = input.AddressType
        ? `Name = '${escapeSqlLiteral(input.AddressType)}'`
        : 'IsActive = 1';
    const result = await rv.RunView<AddressTypeRow>(
        {
            EntityName: 'MJ_BizApps_Common: Address Types',
            ExtraFilter: filter,
            OrderBy: 'DefaultRank ASC, Name ASC',
            MaxRows: 1,
            ResultType: 'simple',
            Fields: ['ID', 'Name', 'DefaultRank'],
        },
        contextUser,
    );
    if (!result.Success || result.Results.length === 0) {
        const detail = input.AddressType
            ? `Address type '${input.AddressType}' was not found.`
            : 'No active Address Types are configured.';
        throw new Error(detail);
    }
    return result.Results[0].ID;
}

async function findOrCreateAddress(
    input: AttachAddressInput,
    provider: DatabaseProviderBase,
    contextUser: UserInfo,
): Promise<{ AddressID: string; ReusedAddress: boolean }> {
    const rv = RunView.FromMetadataProvider(provider);
    const dedupeFilter = [
        sqlNullableEquals('Line1', input.Line1),
        sqlNullableEquals('Line2', input.Line2),
        sqlNullableEquals('Line3', input.Line3),
        sqlNullableEquals('City', input.City),
        sqlNullableEquals('StateProvince', input.StateProvince),
        sqlNullableEquals('PostalCode', input.PostalCode),
        `Country = '${escapeSqlLiteral(input.Country)}'`,
    ].join(' AND ');

    const existing = await rv.RunView<AddressIDRow>(
        {
            EntityName: 'MJ_BizApps_Common: Addresses',
            ExtraFilter: dedupeFilter,
            MaxRows: 1,
            ResultType: 'simple',
            Fields: ['ID'],
        },
        contextUser,
    );
    if (existing.Success && existing.Results.length > 0) {
        return { AddressID: existing.Results[0].ID, ReusedAddress: true };
    }

    const address = await provider.GetEntityObject<mjBizAppsCommonAddressEntity>(
        'MJ_BizApps_Common: Addresses',
        contextUser,
    );
    address.NewRecord();
    address.Line1 = input.Line1;
    address.Line2 = input.Line2;
    address.Line3 = input.Line3;
    address.City = input.City;
    address.StateProvince = input.StateProvince;
    address.PostalCode = input.PostalCode;
    address.Country = input.Country;
    address.Latitude = input.Latitude;
    address.Longitude = input.Longitude;

    const saved = await address.Save();
    if (!saved) {
        throw new Error(`Failed to save Address: ${address.LatestResult?.CompleteMessage ?? 'unknown error'}`);
    }
    return { AddressID: address.ID, ReusedAddress: false };
}

async function demoteOtherPrimaryLinks(
    entityID: string,
    recordID: string,
    keepLinkID: string,
    provider: DatabaseProviderBase,
    contextUser: UserInfo,
): Promise<void> {
    const rv = RunView.FromMetadataProvider(provider);
    const existing = await rv.RunView<ExistingLinkRow>(
        {
            EntityName: 'MJ_BizApps_Common: Address Links',
            ExtraFilter: `EntityID = '${escapeSqlLiteral(entityID)}' AND RecordID = '${escapeSqlLiteral(recordID)}' AND IsPrimary = 1`,
            ResultType: 'simple',
            Fields: ['ID', 'AddressID', 'AddressTypeID', 'IsPrimary'],
        },
        contextUser,
    );
    if (!existing.Success) {
        throw new Error(`Failed to load existing primary Address Links: ${existing.ErrorMessage}`);
    }
    for (const row of existing.Results) {
        if (UUIDsEqual(row.ID, keepLinkID)) continue;
        const link = await provider.GetEntityObject<mjBizAppsCommonAddressLinkEntity>(
            'MJ_BizApps_Common: Address Links',
            contextUser,
        );
        const loaded = await link.Load(row.ID);
        if (!loaded) {
            throw new Error(`Failed to load Address Link ${row.ID} for primary demotion.`);
        }
        link.IsPrimary = false;
        const saved = await link.Save();
        if (!saved) {
            throw new Error(
                `Failed to demote primary Address Link ${row.ID}: ${link.LatestResult?.CompleteMessage ?? 'unknown error'}`,
            );
        }
    }
}

@RegisterClass(BaseAction, 'Common.AttachAddress')
export class AttachAddressAction extends BaseAction {
    protected async InternalRunAction(params: RunActionParams): Promise<ActionResultSimple> {
        try {
            return await this.attach(params);
        } catch (error) {
            const message = `AttachAddress failed: ${error instanceof Error ? error.message : String(error)}`;
            LogError(`[Common.AttachAddress] ${message}`);
            return { Success: false, ResultCode: 'ERROR', Message: message };
        }
    }

    private async attach(params: RunActionParams): Promise<ActionResultSimple> {
        if (!params.ContextUser) {
            return { Success: false, ResultCode: 'VALIDATION_ERROR', Message: 'ContextUser is required.' };
        }

        const parsed = ParseAttachAddressParams(paramValues(params));
        if (!parsed.Input) {
            return {
                Success: false,
                ResultCode: 'VALIDATION_ERROR',
                Message: `AttachAddress input is invalid: ${parsed.Errors.join(' | ')}`,
            };
        }

        const shared = Metadata.Provider;
        const entityInfo = shared.Entities.find(
            (e) => e.Name.toLowerCase() === parsed.Input!.EntityName.toLowerCase(),
        );
        if (!entityInfo) {
            return {
                Success: false,
                ResultCode: 'VALIDATION_ERROR',
                Message: `Entity '${parsed.Input.EntityName}' was not found.`,
            };
        }

        const result = await this.writeOnOwnProvider(parsed.Input, entityInfo.ID, params.ContextUser);
        setOutput(params, 'AddressID', result.AddressID);
        setOutput(params, 'AddressLinkID', result.AddressLinkID);
        setOutput(params, 'ReusedAddress', result.ReusedAddress);

        return {
            Success: true,
            ResultCode: 'SUCCESS',
            Message: result.ReusedAddress
                ? `Reused Address ${result.AddressID} and linked as ${result.AddressLinkID}.`
                : `Created Address ${result.AddressID} and linked as ${result.AddressLinkID}.`,
        };
    }

    private async writeOnOwnProvider(
        input: AttachAddressInput,
        entityID: string,
        contextUser: UserInfo,
    ): Promise<AttachAddressResult> {
        const shared = Metadata.Provider;
        if (!IsDatabaseProvider(shared)) {
            throw new Error('Common.AttachAddress is server-only: Metadata.Provider cannot open transactions.');
        }
        const own = await shared.CreateIndependentInstance();
        try {
            const addressTypeID = await resolveAddressTypeID(input, own, contextUser);
            await own.BeginTransaction();
            try {
                const { AddressID, ReusedAddress } = await findOrCreateAddress(input, own, contextUser);
                const link = await own.GetEntityObject<mjBizAppsCommonAddressLinkEntity>(
                    'MJ_BizApps_Common: Address Links',
                    contextUser,
                );
                link.NewRecord();
                link.AddressID = AddressID;
                link.EntityID = entityID;
                link.RecordID = input.RecordID;
                link.AddressTypeID = addressTypeID;
                link.IsPrimary = input.IsPrimary;
                link.Rank = input.Rank;

                const linkSaved = await link.Save();
                if (!linkSaved) {
                    throw new Error(
                        `Failed to save Address Link: ${link.LatestResult?.CompleteMessage ?? 'unknown error'}`,
                    );
                }

                if (input.IsPrimary) {
                    await demoteOtherPrimaryLinks(entityID, input.RecordID, link.ID, own, contextUser);
                }

                await own.CommitTransaction();
                return { AddressID, AddressLinkID: link.ID, ReusedAddress };
            } catch (error) {
                await own.RollbackTransaction();
                throw error;
            }
        } finally {
            await own.ReleaseIndependentInstance();
        }
    }
}

export function LoadAttachAddressAction(): void {
    void AttachAddressAction;
}
