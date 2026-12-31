import { createHash } from 'node:crypto';
import {
    BaseCommunicationPrincipal,
    CommunicationEngineBase,
    type PrincipalAttributes,
    type PrincipalRecordRef,
    type ResolvedEndpoint,
} from '@memberjunction/communication-types';
import {
    LogError,
    Metadata,
    RunView,
    type IMetadataProvider,
    type IRunViewProvider,
    type UserInfo,
} from '@memberjunction/core';
import type {
    MJCommunicationEndpointEntity,
    MJCommunicationEndpointPrincipalEntity,
} from '@memberjunction/core-entities';
import {
    EscapeSQLString,
    IsValidUUID,
    NormalizeUUID,
    RegisterClass,
    UUIDsEqual,
} from '@memberjunction/global';

export const COMMON_PERSON_PRINCIPAL_DRIVER_CLASS = 'CommonPersonCommunicationPrincipal';

const LAST_SEEN_REFRESH_INTERVAL_MS = 86_400_000; // 24 hours
const URL_CHANNEL_TYPES = new Set(['webhook', 'mcp', 'a2a', 'url']);

const PEOPLE_ENTITY_NAME = 'MJ_BizApps_Common: People';
const CONTACT_TYPES_ENTITY_NAME = 'MJ_BizApps_Common: Contact Types';
const CONTACT_METHODS_ENTITY_NAME = 'MJ_BizApps_Common: Contact Methods';
const ENDPOINTS_ENTITY_NAME = 'MJ: Communication Endpoints';
const ENDPOINT_PRINCIPALS_ENTITY_NAME = 'MJ: Communication Endpoint Principals';

export interface NormalizedPersonEndpointAddress {
    RawValue: string;
    NormalizedValue: string;
    ValueHash: string;
    Domain?: string;
}

interface PersonAddressRow {
    ID: string;
    Email: string | null;
    Phone: string | null;
    Status: string | null;
}

interface PersonAttributeRow {
    ID: string;
    DisplayName: string | null;
    FirstName: string | null;
    LastName: string | null;
}

interface ContactTypeRow {
    ID: string;
    Name: string;
    IsActive: boolean;
    CommunicationBaseMessageTypeID: string | null;
}

interface ContactMethodRow {
    ID: string;
    PersonID: string | null;
    ContactTypeID: string;
    Value: string;
    IsPrimary: boolean;
    __mj_CreatedAt: Date | string;
}

/** SHA-256 hex digest of a normalized endpoint address (matches MJ's `ComputeEndpointHash`). */
export function computePersonEndpointHash(normalizedValue: string): string {
    return createHash('sha256').update(normalizedValue, 'utf8').digest('hex');
}

/**
 * Normalizes a raw address using the same rules as MJ Core's `NormalizeEndpointAddress`:
 * - Emails (`channelType === 'Email'` or containing `@`): trimmed + lower-cased, extracting domain after last `@`.
 * - HTTP(S) URLs / URL channels: `new URL(...)` lower-casing scheme and host, omitting bare root `/`.
 * - Phone / SMS: digits only, preserving a leading `+`.
 */
export function normalizePersonEndpointAddress(
    raw: string,
    channelType?: string,
): NormalizedPersonEndpointAddress | null {
    const trimmed = raw.trim();
    if (!trimmed) return null;

    const normalizedChannelType = channelType?.trim().toLowerCase();
    if (
        /^https?:\/\//i.test(trimmed) ||
        (normalizedChannelType != null && URL_CHANNEL_TYPES.has(normalizedChannelType))
    ) {
        let parsed: URL;
        try {
            parsed = new URL(trimmed);
        } catch {
            return null;
        }
        if ((parsed.protocol !== 'http:' && parsed.protocol !== 'https:') || !parsed.hostname) {
            return null;
        }
        const pathname = parsed.pathname === '/' ? '' : parsed.pathname;
        const normalized = `${parsed.protocol}//${parsed.host}${pathname}${parsed.search}${parsed.hash}`;
        return {
            RawValue: trimmed,
            NormalizedValue: normalized,
            ValueHash: computePersonEndpointHash(normalized),
            Domain: parsed.hostname.toLowerCase(),
        };
    }

    const isEmail = normalizedChannelType === 'email' || trimmed.includes('@');
    if (isEmail) {
        const normalized = trimmed.toLowerCase();
        const atIndex = normalized.lastIndexOf('@');
        const domain = atIndex > 0 ? normalized.slice(atIndex + 1) : undefined;
        return {
            RawValue: trimmed,
            NormalizedValue: normalized,
            ValueHash: computePersonEndpointHash(normalized),
            Domain: domain,
        };
    }

    const hasPlus = trimmed.startsWith('+');
    const digits = trimmed.replace(/\D/g, '');
    if (!digits) return null;
    const normalized = hasPlus ? `+${digits}` : digits;
    return {
        RawValue: trimmed,
        NormalizedValue: normalized,
        ValueHash: computePersonEndpointHash(normalized),
    };
}

function canonicalUuidKey(id: string): string {
    return IsValidUUID(id) ? NormalizeUUID(id) : id;
}

function principalKey(ref: Pick<PrincipalRecordRef, 'EntityID' | 'RecordID'>): string {
    return `${NormalizeUUID(ref.EntityID)}:${canonicalUuidKey(ref.RecordID)}`;
}

/**
 * Populates a principal-keyed map under both the canonical lowercase UUID key (MJ >= 6.3.0-edge.7
 * `PrincipalRecordKey`) and, when the caller passed an uppercase UUID (SQL Server on MJ
 * `6.3.0-edge.4`, where `PrincipalRecordKey` preserves `ref.RecordID` casing), the exact caller
 * key as well. Both keys reference the same value; callers on PG (already lowercase) get one key.
 */
function setForPrincipalRef<T>(
    map: Map<string, T>,
    ref: Pick<PrincipalRecordRef, 'EntityID' | 'RecordID'>,
    value: T,
): void {
    const canonical = principalKey(ref);
    map.set(canonical, value);
    const exact = `${NormalizeUUID(ref.EntityID)}:${ref.RecordID}`;
    if (exact !== canonical) {
        map.set(exact, value);
    }
}

/**
 * Expands valid UUIDs to both lowercase and uppercase SQL-escaped literals so `IN (...)`
 * matches cleanly across SQL Server (`uniqueidentifier`) and PostgreSQL (case-sensitive `VARCHAR`).
 */
function buildUuidSqlInList(ids: ReadonlyArray<string>): string {
    const literals = new Set<string>();
    for (const id of ids) {
        if (IsValidUUID(id)) {
            const lower = NormalizeUUID(id);
            literals.add(lower);
            literals.add(lower.toUpperCase());
        } else {
            literals.add(id);
        }
    }
    return Array.from(literals)
        .map((v) => `'${EscapeSQLString(v)}'`)
        .join(',');
}

/**
 * Communication Principal driver for `MJ_BizApps_Common: People`.
 *
 * Filters recipients strictly to `Person.Status === 'Active'`, excluding both `'Deceased'` and
 * `'Inactive'` people (as well as deleted/missing rows) before loading `Contact Methods` or
 * upserting `MJ: Communication Endpoints`. Matches MJ Core's inbox recipient picker active-user
 * filter (`inbox-recipient-search.ts`).
 *
 * For active people, resolves endpoints in strict priority order:
 *   1. Direct `Person` column (`Person.Email` for Email, `Person.Phone` for Phone/SMS), matching
 *      BizApps Common's schema contract (`Person.Email` is the primary email address).
 *   2. Active `MJ_BizApps_Common: Contact Methods` rows whose `ContactType` is active and maps
 *      to the requested `channelID` (`CommunicationBaseMessageTypeID`), ordered by
 *      `IsPrimary DESC, __mj_CreatedAt ASC`, deduplicated case-insensitively by `ValueHash`.
 *
 * Upserts missing `MJ: Communication Endpoints` and `MJ: Communication Endpoint Principals` rows
 * so MJ Core's compliance gate and send log can reference every returned endpoint by ID.
 */
@RegisterClass(BaseCommunicationPrincipal, COMMON_PERSON_PRINCIPAL_DRIVER_CLASS)
export class CommonPersonCommunicationPrincipal extends BaseCommunicationPrincipal {
    private readonly provider?: IMetadataProvider;
    private readonly runViewProvider?: IRunViewProvider;

    constructor(provider?: IMetadataProvider, runViewProvider?: IRunViewProvider) {
        super();
        this.provider = provider;
        this.runViewProvider = runViewProvider;
    }

    public async ResolveEndpoints(
        records: PrincipalRecordRef[],
        channelID: string,
        contextUser: UserInfo,
    ): Promise<Map<string, ResolvedEndpoint[]>> {
        const result = new Map<string, ResolvedEndpoint[]>();
        if (records.length === 0) return result;

        const base = CommunicationEngineBase.Instance;
        const channelType = base.BaseMessageTypes.find((t) => UUIDsEqual(t.ID, channelID))?.Type;
        const normalizedChannelType = channelType?.trim().toLowerCase();

        const peopleById = await this.loadPeopleAddresses(records, contextUser);

        // Enforce Person.Status === 'Active' (excluding 'Deceased', 'Inactive', and missing rows)
        // before querying Contact Methods or upserting communication endpoints.
        const activeRecords: PrincipalRecordRef[] = [];
        const resolvedRows = new Map<string, Record<string, unknown>>();
        for (const ref of records) {
            const personKey = canonicalUuidKey(ref.RecordID);
            const dbRow = peopleById.get(personKey);
            const mergedRow: Record<string, unknown> = {
                ...(dbRow ?? {}),
                ...(ref.RecordData ?? {}),
            };
            const rawStatus = mergedRow['Status'];
            const isActive = typeof rawStatus === 'string' && rawStatus.trim().toLowerCase() === 'active';
            if (!isActive) {
                continue;
            }
            activeRecords.push(ref);
            resolvedRows.set(personKey, mergedRow);
        }

        if (activeRecords.length === 0) return result;

        const contactMethodsByPerson = await this.loadChannelContactMethods(activeRecords, channelID, contextUser);

        const extracted = new Map<string, NormalizedPersonEndpointAddress[]>();
        const allHashes = new Set<string>();

        for (const ref of activeRecords) {
            const key = principalKey(ref);
            const personKey = canonicalUuidKey(ref.RecordID);
            const row = resolvedRows.get(personKey) ?? {};

            const ordered: NormalizedPersonEndpointAddress[] = [];
            const seenHashes = new Set<string>();

            const pushAddress = (rawValue: unknown): void => {
                if (typeof rawValue !== 'string' || !rawValue.trim()) return;
                const norm = normalizePersonEndpointAddress(rawValue, channelType);
                if (!norm || seenHashes.has(norm.ValueHash)) return;
                seenHashes.add(norm.ValueHash);
                ordered.push(norm);
                allHashes.add(norm.ValueHash);
            };

            // Priority 1: direct column on Person matching the channel.
            if (normalizedChannelType === 'email') {
                pushAddress(row['Email']);
            } else if (normalizedChannelType === 'phone' || normalizedChannelType === 'sms') {
                pushAddress(row['Phone']);
            }

            // Priority 2+: active ContactMethods matching the channel's ContactType(s).
            const methods = contactMethodsByPerson.get(personKey) ?? [];
            for (const cm of methods) {
                pushAddress(cm.Value);
            }

            if (ordered.length > 0) {
                extracted.set(key, ordered);
            }
        }

        if (allHashes.size === 0) return result;

        const endpointsByHash = await this.upsertEndpoints(
            channelID,
            extracted,
            Array.from(allHashes),
            contextUser,
        );
        await this.upsertEndpointPrincipals(activeRecords, extracted, endpointsByHash, contextUser);

        for (const ref of activeRecords) {
            const key = principalKey(ref);
            const addrs = extracted.get(key) ?? [];
            const resolved: ResolvedEndpoint[] = [];
            for (const addr of addrs) {
                const ep = endpointsByHash.get(addr.ValueHash);
                if (ep) {
                    resolved.push({
                        CommunicationEndpointID: ep.ID,
                        ChannelID: channelID,
                        NormalizedValue: addr.NormalizedValue,
                        ValueHash: addr.ValueHash,
                        RawValue: addr.RawValue,
                        Domain: addr.Domain,
                        EndpointEntity: ep,
                    });
                }
            }
            if (resolved.length > 0) {
                setForPrincipalRef(result, ref, resolved);
            }
        }

        return result;
    }

    public async ResolveJurisdiction(
        records: PrincipalRecordRef[],
        _contextUser: UserInfo,
    ): Promise<Map<string, string | null>> {
        const result = new Map<string, string | null>();
        for (const ref of records) {
            setForPrincipalRef(result, ref, null);
        }
        return result;
    }

    public async ResolveAttributes(
        records: PrincipalRecordRef[],
        contextUser: UserInfo,
    ): Promise<Map<string, PrincipalAttributes>> {
        const result = new Map<string, PrincipalAttributes>();
        if (records.length === 0) return result;

        const peopleById = await this.loadPeopleAttributes(records, contextUser);
        for (const ref of records) {
            const personKey = canonicalUuidKey(ref.RecordID);
            const data = (ref.RecordData ?? peopleById.get(personKey) ?? {}) as Record<string, unknown>;

            const displayName = typeof data['DisplayName'] === 'string' ? data['DisplayName'].trim() : '';
            const firstName = typeof data['FirstName'] === 'string' ? data['FirstName'].trim() : '';
            const lastName = typeof data['LastName'] === 'string' ? data['LastName'].trim() : '';
            const joinedName = [firstName, lastName].filter(Boolean).join(' ').trim();
            const fullName = displayName || joinedName || undefined;

            setForPrincipalRef(result, ref, {
                FullName: fullName,
                Timezone: undefined,
                PreferredLanguage: undefined,
                IsExistingCustomer: undefined,
            });
        }

        return result;
    }

    private getMetadataProvider(): IMetadataProvider | undefined {
        return this.provider ?? CommunicationEngineBase.Instance.ProviderToUse ?? Metadata.Provider;
    }

    private getRunView(): RunView {
        if (this.runViewProvider) {
            return new RunView(this.runViewProvider);
        }
        const md = this.provider ?? CommunicationEngineBase.Instance.ProviderToUse;
        return md ? RunView.FromMetadataProvider(md) : new RunView();
    }

    private async loadPeopleAddresses(
        records: PrincipalRecordRef[],
        contextUser: UserInfo,
    ): Promise<Map<string, PersonAddressRow>> {
        const out = new Map<string, PersonAddressRow>();
        // Load from DB whenever RecordData is absent OR lacks Status (so partial RecordData can never bypass the Active check).
        const needsLoad = records.filter(
            (r) => !r.RecordData || typeof (r.RecordData as Record<string, unknown>)['Status'] !== 'string',
        );
        if (needsLoad.length === 0) return out;

        const idList = buildUuidSqlInList(needsLoad.map((r) => r.RecordID));
        const rv = this.getRunView();
        const res = await rv.RunView<PersonAddressRow>(
            {
                EntityName: PEOPLE_ENTITY_NAME,
                Fields: ['ID', 'Email', 'Phone', 'Status'],
                ExtraFilter: `ID IN (${idList})`,
                ResultType: 'simple',
            },
            contextUser,
        );
        if (!res.Success) {
            throw new Error(
                `CommonPersonCommunicationPrincipal: failed reading ${PEOPLE_ENTITY_NAME}: ${res.ErrorMessage ?? 'RunView failed'}`,
            );
        }
        for (const row of res.Results ?? []) {
            if (typeof row.ID === 'string') {
                out.set(canonicalUuidKey(row.ID), row);
            }
        }
        return out;
    }

    private async loadPeopleAttributes(
        records: PrincipalRecordRef[],
        contextUser: UserInfo,
    ): Promise<Map<string, PersonAttributeRow>> {
        const out = new Map<string, PersonAttributeRow>();
        const missing = records.filter((r) => !r.RecordData);
        if (missing.length === 0) return out;

        const idList = buildUuidSqlInList(missing.map((r) => r.RecordID));
        const rv = this.getRunView();
        const res = await rv.RunView<PersonAttributeRow>(
            {
                EntityName: PEOPLE_ENTITY_NAME,
                Fields: ['ID', 'DisplayName', 'FirstName', 'LastName'],
                ExtraFilter: `ID IN (${idList})`,
                ResultType: 'simple',
            },
            contextUser,
        );
        if (!res.Success) {
            throw new Error(
                `CommonPersonCommunicationPrincipal: failed reading ${PEOPLE_ENTITY_NAME} attributes: ${res.ErrorMessage ?? 'RunView failed'}`,
            );
        }
        for (const row of res.Results ?? []) {
            if (typeof row.ID === 'string') {
                out.set(canonicalUuidKey(row.ID), row);
            }
        }
        return out;
    }

    private async loadChannelContactMethods(
        records: PrincipalRecordRef[],
        channelID: string,
        contextUser: UserInfo,
    ): Promise<Map<string, ContactMethodRow[]>> {
        const byPerson = new Map<string, ContactMethodRow[]>();
        const rv = this.getRunView();

        // Filter IsActive in memory so the query stays 100% SQL Server + PostgreSQL dialect-neutral.
        const ctRes = await rv.RunView<ContactTypeRow>(
            {
                EntityName: CONTACT_TYPES_ENTITY_NAME,
                Fields: ['ID', 'Name', 'IsActive', 'CommunicationBaseMessageTypeID'],
                ResultType: 'simple',
            },
            contextUser,
        );
        if (!ctRes.Success) {
            throw new Error(
                `CommonPersonCommunicationPrincipal: failed reading ${CONTACT_TYPES_ENTITY_NAME}: ${ctRes.ErrorMessage ?? 'RunView failed'}`,
            );
        }

        const matchingTypeIds = (ctRes.Results ?? [])
            .filter(
                (ct) =>
                    Boolean(ct.IsActive) &&
                    typeof ct.CommunicationBaseMessageTypeID === 'string' &&
                    UUIDsEqual(ct.CommunicationBaseMessageTypeID, channelID),
            )
            .map((ct) => ct.ID);

        if (matchingTypeIds.length === 0) return byPerson;

        const personInList = buildUuidSqlInList(records.map((r) => r.RecordID));
        const typeInList = buildUuidSqlInList(matchingTypeIds);

        const cmRes = await rv.RunView<ContactMethodRow>(
            {
                EntityName: CONTACT_METHODS_ENTITY_NAME,
                Fields: ['ID', 'PersonID', 'ContactTypeID', 'Value', 'IsPrimary', '__mj_CreatedAt'],
                ExtraFilter: `PersonID IN (${personInList}) AND ContactTypeID IN (${typeInList})`,
                OrderBy: 'IsPrimary DESC, __mj_CreatedAt ASC',
                ResultType: 'simple',
            },
            contextUser,
        );
        if (!cmRes.Success) {
            throw new Error(
                `CommonPersonCommunicationPrincipal: failed reading ${CONTACT_METHODS_ENTITY_NAME}: ${cmRes.ErrorMessage ?? 'RunView failed'}`,
            );
        }

        for (const cm of cmRes.Results ?? []) {
            if (typeof cm.PersonID !== 'string') continue;
            const personKey = canonicalUuidKey(cm.PersonID);
            const list = byPerson.get(personKey) ?? [];
            list.push(cm);
            byPerson.set(personKey, list);
        }
        return byPerson;
    }

    private async upsertEndpoints(
        channelID: string,
        extracted: Map<string, NormalizedPersonEndpointAddress[]>,
        hashes: string[],
        contextUser: UserInfo,
    ): Promise<Map<string, MJCommunicationEndpointEntity>> {
        const byHash = new Map<string, MJCommunicationEndpointEntity>();
        const quotedHashes = hashes.map((h) => `'${EscapeSQLString(h)}'`).join(',');
        const rv = this.getRunView();
        const res = await rv.RunView<MJCommunicationEndpointEntity>(
            {
                EntityName: ENDPOINTS_ENTITY_NAME,
                ExtraFilter: `BaseMessageTypeID='${EscapeSQLString(channelID)}' AND ValueHash IN (${quotedHashes})`,
                ResultType: 'entity_object',
            },
            contextUser,
        );
        if (!res.Success) {
            throw new Error(
                `CommonPersonCommunicationPrincipal: failed reading ${ENDPOINTS_ENTITY_NAME}: ${res.ErrorMessage ?? 'RunView failed'}`,
            );
        }
        for (const ep of res.Results ?? []) {
            byHash.set(ep.ValueHash, ep);
        }

        const md = this.getMetadataProvider();
        if (!md) return byHash;
        const writeUser = CommunicationEngineBase.Instance.ContextUser ?? contextUser;

        for (const addrs of extracted.values()) {
            for (const addr of addrs) {
                if (byHash.has(addr.ValueHash)) continue;
                const entity = await md.GetEntityObject<MJCommunicationEndpointEntity>(
                    ENDPOINTS_ENTITY_NAME,
                    writeUser,
                );
                entity.BaseMessageTypeID = channelID;
                entity.NormalizedValue = addr.NormalizedValue;
                entity.ValueHash = addr.ValueHash;
                entity.Domain = addr.Domain ?? null;
                entity.Status = 'Active';
                entity.SoftBounceCount = 0;
                if (await entity.Save()) {
                    byHash.set(addr.ValueHash, entity);
                } else {
                    LogError(
                        `CommonPersonCommunicationPrincipal: failed to save ${ENDPOINTS_ENTITY_NAME}: ${entity.LatestResult?.CompleteMessage ?? 'unknown error'}`,
                    );
                }
            }
        }

        return byHash;
    }

    private async upsertEndpointPrincipals(
        records: PrincipalRecordRef[],
        extracted: Map<string, NormalizedPersonEndpointAddress[]>,
        endpointsByHash: Map<string, MJCommunicationEndpointEntity>,
        contextUser: UserInfo,
    ): Promise<void> {
        const endpointIds = Array.from(endpointsByHash.values()).map((e) => e.ID);
        if (endpointIds.length === 0) return;

        const quotedEpIds = buildUuidSqlInList(endpointIds);
        const rv = this.getRunView();
        const res = await rv.RunView<MJCommunicationEndpointPrincipalEntity>(
            {
                EntityName: ENDPOINT_PRINCIPALS_ENTITY_NAME,
                ExtraFilter: `CommunicationEndpointID IN (${quotedEpIds})`,
                ResultType: 'entity_object',
            },
            contextUser,
        );
        if (!res.Success) {
            throw new Error(
                `CommonPersonCommunicationPrincipal: failed reading ${ENDPOINT_PRINCIPALS_ENTITY_NAME}: ${res.ErrorMessage ?? 'RunView failed'}`,
            );
        }

        const existingLinks = new Map<string, MJCommunicationEndpointPrincipalEntity>();
        for (const link of res.Results ?? []) {
            existingLinks.set(
                `${canonicalUuidKey(link.CommunicationEndpointID)}:${principalKey({ EntityID: link.EntityID, RecordID: link.RecordID })}`,
                link,
            );
        }

        const md = this.getMetadataProvider();
        if (!md) return;
        const writeUser = CommunicationEngineBase.Instance.ContextUser ?? contextUser;
        const now = new Date();

        for (const ref of records) {
            const pKey = principalKey(ref);
            const canonicalRecordId = canonicalUuidKey(ref.RecordID);
            const addrs = extracted.get(pKey) ?? [];
            for (const addr of addrs) {
                const ep = endpointsByHash.get(addr.ValueHash);
                if (!ep) continue;
                const linkKey = `${canonicalUuidKey(ep.ID)}:${pKey}`;
                const existing = existingLinks.get(linkKey);

                if (existing) {
                    if (now.getTime() - existing.LastSeenAt.getTime() >= LAST_SEEN_REFRESH_INTERVAL_MS) {
                        existing.LastSeenAt = now;
                        if (!(await existing.Save())) {
                            LogError(
                                `CommonPersonCommunicationPrincipal: failed to update LastSeenAt on link ${existing.ID}: ${existing.LatestResult?.CompleteMessage ?? 'unknown error'}`,
                            );
                        }
                    }
                } else {
                    const link = await md.GetEntityObject<MJCommunicationEndpointPrincipalEntity>(
                        ENDPOINT_PRINCIPALS_ENTITY_NAME,
                        writeUser,
                    );
                    link.CommunicationEndpointID = ep.ID;
                    link.EntityID = ref.EntityID;
                    link.RecordID = canonicalRecordId;
                    link.FirstSeenAt = now;
                    link.LastSeenAt = now;
                    if (await link.Save()) {
                        existingLinks.set(linkKey, link);
                    } else {
                        LogError(
                            `CommonPersonCommunicationPrincipal: failed to save ${ENDPOINT_PRINCIPALS_ENTITY_NAME}: ${link.LatestResult?.CompleteMessage ?? 'unknown error'}`,
                        );
                    }
                }
            }
        }
    }
}

/** Ensures the `@RegisterClass` decorator on `CommonPersonCommunicationPrincipal` is evaluated and retained. */
export function LoadCommonPersonCommunicationPrincipal(): void {
    void CommonPersonCommunicationPrincipal;
}
