import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import {
    BaseEntity,
    EntityFieldInfo,
    EntityInfo,
    Metadata,
    WellKnownUserSource,
    type IMetadataProvider,
    type IRunViewProvider,
    type RunViewParams,
    type RunViewResult,
    type UserInfo,
} from '@memberjunction/core';
import {
    MJCommunicationEndpointEntity,
    MJCommunicationPreferenceEntity,
    MJCommunicationPrincipalPreferenceEntity,
    MJCommunicationSenderEntity,
} from '@memberjunction/core-entities';
import {
    BaseCommunicationConsentBridge,
    type ConsentChangeEvent,
    type ExternalConsentEvalContext,
} from '@memberjunction/communication-types';
import {
    ComplianceGate,
    ConsentBridgeDiscoveryCache,
    EvaluateConsentBridgesBatch,
    NormalizeEndpointAddress,
} from '@memberjunction/communication-engine';
import { MJGlobal } from '@memberjunction/global';
import { ContactPreferenceEngine } from '@mj-biz-apps/common-entities';
import {
    BIZAPPS_COMMON_BRIDGE_KEY,
    BizAppsCommonConsentBridge,
    IsPublicConsentSource,
    LoadBizAppsCommonConsentBridge,
    MapCoreConsentSource,
} from '../custom/consent-bridge.js';

const PEOPLE_ENTITY_ID = '11111111-1111-4111-8111-111111111111';
const ORGS_ENTITY_ID = '22222222-2222-4222-8222-222222222222';
const COMPANIES_ENTITY_ID = '33333333-3333-4333-8333-333333333333';
const OTHER_ENTITY_ID = '44444444-4444-4444-8444-444444444444';

const EMAIL_CHANNEL_ID = 'aaaa1111-1111-4111-8111-111111111111';
const SMS_CHANNEL_ID = 'aaaa2222-2222-4222-8222-222222222222';
const PHONE_CHANNEL_ID = 'aaaa3333-3333-4333-8333-333333333333';
const UNMAPPED_CHANNEL_ID = 'aaaa9999-9999-4999-8999-999999999999';

const EMAIL_WORK_TYPE_ID = 'bbbb1111-1111-4111-8111-111111111111';
const EMAIL_PERSONAL_TYPE_ID = 'bbbb2222-2222-4222-8222-222222222222';
const SMS_TYPE_ID = 'bbbb3333-3333-4333-8333-333333333333';
const PHONE_TYPE_ID = 'bbbb4444-4444-4444-8444-444444444444';

const MARKETING_PURPOSE_ID = 'cccc1111-1111-4111-8111-111111111111';
const TRANSACTIONAL_PURPOSE_ID = 'cccc2222-2222-4222-8222-222222222222';

const PERSON_ID = 'dddd1111-1111-4111-8111-111111111111';
const ORG_A_ID = 'eeee1111-1111-4111-8111-111111111111';
const ORG_B_ID = 'eeee2222-2222-4222-8222-222222222222';
const COMPANY_A_ID = 'eeee3333-3333-4333-8333-333333333333';

const SENDER_ORG_A_ID = 'ffff1111-1111-4111-8111-111111111111';
const SENDER_ORG_B_ID = 'ffff2222-2222-4222-8222-222222222222';
const SENDER_COMPANY_A_ID = 'ffff3333-3333-4333-8333-333333333333';
const SENDER_UNMAPPED_ID = 'ffff4444-4444-4444-8444-444444444444';

const SENDER_TYPE_ORG_ID = '99991111-1111-4111-8111-111111111111';
const SENDER_TYPE_COMPANY_ID = '99992222-2222-4222-8222-222222222222';
const SENDER_TYPE_OTHER_ID = '99993333-3333-4333-8333-333333333333';

const METHOD_1_ID = '10000001-1111-4111-8111-111111111111';
const METHOD_2_ID = '10000002-1111-4111-8111-111111111111';

const CONSENT_1_ID = '20000001-1111-4111-8111-111111111111';
const CONSENT_2_ID = '20000002-1111-4111-8111-111111111111';

const PREF_MARKETING_ID = '30000001-1111-4111-8111-111111111111';
const COMM_LOG_ID = '40000001-1111-4111-8111-111111111111';

const ACTING_USER = { ID: '50000001-1111-4111-8111-111111111111', Name: 'Acting User' } as UserInfo;
const SYSTEM_USER = { ID: '50000002-1111-4111-8111-111111111111', Name: 'System' } as UserInfo;

interface MockTableData {
    contactTypes?: Array<Record<string, unknown>>;
    purposes?: Array<Record<string, unknown>>;
    methods?: Array<Record<string, unknown>>;
    consents?: Array<Record<string, unknown>>;
    histories?: Array<Record<string, unknown>>;
    senders?: Array<Record<string, unknown>>;
    senderTypes?: Array<Record<string, unknown>>;
    mirroredOrgs?: Array<Record<string, unknown>>;
    preferences?: Array<Record<string, unknown>>;
    commLogs?: Array<Record<string, unknown>>;
    providerMessageTypes?: Array<Record<string, unknown>>;
    endpoints?: Array<Record<string, unknown>>;
    failEntity?: string;
}

interface RecordedRunViewCall {
    entityName: string;
    extraFilter: string;
    contextUser: UserInfo | undefined;
}

type MockConsentProvider = IMetadataProvider & IRunViewProvider & { recordedCalls: RecordedRunViewCall[] };

function makeMockProvider(data: MockTableData): MockConsentProvider {
    const defaultTypes = data.contactTypes ?? [
        { ID: EMAIL_WORK_TYPE_ID, Name: 'Work Email', IsActive: true, CommunicationBaseMessageTypeID: EMAIL_CHANNEL_ID },
        { ID: EMAIL_PERSONAL_TYPE_ID, Name: 'Personal Email', IsActive: true, CommunicationBaseMessageTypeID: EMAIL_CHANNEL_ID },
        { ID: SMS_TYPE_ID, Name: 'Mobile', IsActive: true, CommunicationBaseMessageTypeID: SMS_CHANNEL_ID },
        { ID: PHONE_TYPE_ID, Name: 'Phone', IsActive: true, CommunicationBaseMessageTypeID: PHONE_CHANNEL_ID },
    ];
    const defaultPurposes = data.purposes ?? [
        { ID: MARKETING_PURPOSE_ID, Name: 'Marketing', IsActive: true, Sequence: 1 },
        { ID: TRANSACTIONAL_PURPOSE_ID, Name: 'Transactional', IsActive: true, Sequence: 2 },
    ];
    const defaultSenders = data.senders ?? [
        { ID: SENDER_ORG_A_ID, CommunicationSenderTypeID: SENDER_TYPE_ORG_ID, RecordID: ORG_A_ID },
        { ID: SENDER_ORG_B_ID, CommunicationSenderTypeID: SENDER_TYPE_ORG_ID, RecordID: ORG_B_ID },
        { ID: SENDER_COMPANY_A_ID, CommunicationSenderTypeID: SENDER_TYPE_COMPANY_ID, RecordID: COMPANY_A_ID },
        { ID: SENDER_UNMAPPED_ID, CommunicationSenderTypeID: SENDER_TYPE_OTHER_ID, RecordID: '77777777-7777-4777-8777-777777777777' },
    ];
    const defaultSenderTypes = data.senderTypes ?? [
        { ID: SENDER_TYPE_ORG_ID, EntityID: ORGS_ENTITY_ID },
        { ID: SENDER_TYPE_COMPANY_ID, EntityID: COMPANIES_ENTITY_ID },
        { ID: SENDER_TYPE_OTHER_ID, EntityID: OTHER_ENTITY_ID },
    ];
    const defaultMirroredOrgs = data.mirroredOrgs ?? [
        { ID: ORG_A_ID, LinkedCompanyID: COMPANY_A_ID },
        { ID: ORG_B_ID, LinkedCompanyID: null },
    ];

    const recordedCalls: RecordedRunViewCall[] = [];

    const extractQuotedValues = (clause: string): string[] => {
        const vals: string[] = [];
        const re = /'([^']*)'/g;
        let m: RegExpExecArray | null;
        while ((m = re.exec(clause)) !== null) {
            vals.push(m[1].toLowerCase());
        }
        return vals;
    };

    const filterContactMethods = (rows: Array<Record<string, unknown>>, filter: string) => {
        let out = rows;
        const personMatch = filter.match(/personid\s*=\s*'([^']+)'/i);
        if (personMatch) {
            const want = personMatch[1].toLowerCase();
            out = out.filter((r) => !('PersonID' in r) || String(r.PersonID ?? '').toLowerCase() === want);
        }
        const orgMatch = filter.match(/organizationid\s*=\s*'([^']+)'/i);
        if (orgMatch) {
            const want = orgMatch[1].toLowerCase();
            out = out.filter((r) => !('OrganizationID' in r) || String(r.OrganizationID ?? '').toLowerCase() === want);
        }
        const typeInMatch = filter.match(/contacttypeid\s+in\s*\(([^)]+)\)/i);
        if (typeInMatch) {
            const allowed = new Set(extractQuotedValues(typeInMatch[1]));
            out = out.filter((r) => allowed.has(String(r.ContactTypeID ?? '').toLowerCase()));
        }
        return out;
    };

    const filterConsents = (rows: Array<Record<string, unknown>>, filter: string) => {
        let out = rows;
        const cmInMatch = filter.match(/contactmethodid\s+in\s*\(([^)]+)\)/i);
        if (cmInMatch) {
            const allowed = new Set(extractQuotedValues(cmInMatch[1]));
            out = out.filter((r) => allowed.has(String(r.ContactMethodID ?? '').toLowerCase()));
        }
        const purpOrNull = filter.match(/consentpurposeid\s*=\s*'([^']+)'\s+or\s+consentpurposeid\s+is\s+null/i);
        if (purpOrNull) {
            const want = purpOrNull[1].toLowerCase();
            out = out.filter((r) => r.ConsentPurposeID == null || String(r.ConsentPurposeID).toLowerCase() === want);
        } else if (/consentpurposeid\s+is\s+null/i.test(filter)) {
            out = out.filter((r) => r.ConsentPurposeID == null);
        }
        return out;
    };

    const filterHistories = (rows: Array<Record<string, unknown>>, filter: string) => {
        const inMatch = filter.match(/contactmethodconsentid\s+in\s*\(([^)]+)\)/i);
        if (!inMatch) return rows;
        const allowed = new Set(extractQuotedValues(inMatch[1]));
        return rows.filter((r) => allowed.has(String(r.ContactMethodConsentID ?? '').toLowerCase()));
    };

    const runOne = (params: RunViewParams, contextUser?: UserInfo): RunViewResult<Record<string, unknown>> => {
        const filterStr = typeof params.ExtraFilter === 'string' ? params.ExtraFilter : '';
        recordedCalls.push({ entityName: params.EntityName ?? '', extraFilter: filterStr, contextUser });
        if (data.failEntity && params.EntityName === data.failEntity) {
            return { Success: false, Results: [], ErrorMessage: `simulated failure on ${data.failEntity}` } as unknown as RunViewResult<Record<string, unknown>>;
        }
        const filter = filterStr.toLowerCase();
        switch (params.EntityName) {
            case 'MJ_BizApps_Common: Contact Types':
                return { Success: true, Results: defaultTypes } as unknown as RunViewResult<Record<string, unknown>>;
            case 'MJ_BizApps_Common: Consent Purposes':
                return { Success: true, Results: defaultPurposes } as unknown as RunViewResult<Record<string, unknown>>;
            case 'MJ_BizApps_Common: Contact Methods':
                return { Success: true, Results: filterContactMethods(data.methods ?? [], filterStr) } as unknown as RunViewResult<Record<string, unknown>>;
            case 'MJ_BizApps_Common: Contact Method Consents':
                return { Success: true, Results: filterConsents(data.consents ?? [], filterStr) } as unknown as RunViewResult<Record<string, unknown>>;
            case 'MJ_BizApps_Common: Contact Method Consent Histories':
                return { Success: true, Results: filterHistories(data.histories ?? [], filterStr) } as unknown as RunViewResult<Record<string, unknown>>;
            case 'MJ: Communication Senders':
                return {
                    Success: true,
                    Results: defaultSenders.filter((s) => filter.includes(String(s.ID).toLowerCase())),
                } as unknown as RunViewResult<Record<string, unknown>>;
            case 'MJ: Communication Sender Types':
                return {
                    Success: true,
                    Results: defaultSenderTypes.filter((st) => filter.includes(String(st.ID).toLowerCase())),
                } as unknown as RunViewResult<Record<string, unknown>>;
            case 'MJ_BizApps_Common: Organizations': {
                if (filter.includes('linkedcompanyid')) {
                    return {
                        Success: true,
                        Results: defaultMirroredOrgs.filter(
                            (o) => o.LinkedCompanyID != null && filter.includes(String(o.LinkedCompanyID).toLowerCase()),
                        ),
                    } as unknown as RunViewResult<Record<string, unknown>>;
                }
                return {
                    Success: true,
                    Results: defaultMirroredOrgs.filter((o) => filter.includes(String(o.ID).toLowerCase())),
                } as unknown as RunViewResult<Record<string, unknown>>;
            }
            case 'MJ: Communication Preferences':
                return {
                    Success: true,
                    Results: (data.preferences ?? [{ ID: PREF_MARKETING_ID, MessageClass: 'Marketing' }]).filter((p) =>
                        filter.includes(String(p.ID).toLowerCase()),
                    ),
                } as unknown as RunViewResult<Record<string, unknown>>;
            case 'MJ: Communication Logs':
                return {
                    Success: true,
                    Results: (data.commLogs ?? []).filter((l) => filter.includes(String(l.ID).toLowerCase())),
                } as unknown as RunViewResult<Record<string, unknown>>;
            case 'MJ: Communication Provider Message Types':
                return {
                    Success: true,
                    Results: (data.providerMessageTypes ?? []).filter((t) => filter.includes(String(t.ID).toLowerCase())),
                } as unknown as RunViewResult<Record<string, unknown>>;
            case 'MJ: Communication Endpoints':
                return {
                    Success: true,
                    Results: (data.endpoints ?? []).filter((e) => filter.includes(String(e.ID).toLowerCase())),
                } as unknown as RunViewResult<Record<string, unknown>>;
            default:
                return { Success: true, Results: [] } as unknown as RunViewResult<Record<string, unknown>>;
        }
    };

    const provider = {
        Entities: [
            { ID: PEOPLE_ENTITY_ID, Name: 'MJ_BizApps_Common: People' },
            { ID: ORGS_ENTITY_ID, Name: 'MJ_BizApps_Common: Organizations' },
            { ID: COMPANIES_ENTITY_ID, Name: 'MJ: Companies' },
            { ID: OTHER_ENTITY_ID, Name: 'MJ: Users' },
        ],
        recordedCalls,
        RunView: vi.fn(async (params: RunViewParams, contextUser?: UserInfo) => runOne(params, contextUser)),
        RunViews: vi.fn(async (list: RunViewParams[], contextUser?: UserInfo) => list.map((p) => runOne(p, contextUser))),
    };

    return provider as unknown as MockConsentProvider;
}

describe('BizAppsCommonConsentBridge', () => {
    let originalProvider: IMetadataProvider;

    beforeEach(() => {
        originalProvider = Metadata.Provider;
        LoadBizAppsCommonConsentBridge();
    });

    afterEach(() => {
        Metadata.Provider = originalProvider;
        vi.restoreAllMocks();
    });

    it('registers with ClassFactory under kebab-case key bizapps-common', () => {
        const instance = MJGlobal.Instance.ClassFactory.CreateInstance<BaseCommunicationConsentBridge>(
            BaseCommunicationConsentBridge,
            BIZAPPS_COMMON_BRIDGE_KEY,
        );
        expect(instance).toBeInstanceOf(BizAppsCommonConsentBridge);
        expect(instance?.BridgeKey).toBe('bizapps-common');
    });

    it('AppliesToEntity matches People and Organizations by name or by EntityID (case-insensitive UUID)', () => {
        const provider = makeMockProvider({});
        Metadata.Provider = provider;
        const bridge = new BizAppsCommonConsentBridge();

        expect(bridge.AppliesToEntity(PEOPLE_ENTITY_ID, 'MJ_BizApps_Common: People')).toBe(true);
        expect(bridge.AppliesToEntity(ORGS_ENTITY_ID, 'MJ_BizApps_Common: Organizations')).toBe(true);
        expect(bridge.AppliesToEntity(PEOPLE_ENTITY_ID.toUpperCase())).toBe(true);
        expect(bridge.AppliesToEntity(ORGS_ENTITY_ID.toUpperCase())).toBe(true);
        expect(bridge.AppliesToEntity(OTHER_ENTITY_ID, 'MJ: Users')).toBe(false);
        expect(bridge.AppliesToEntity(OTHER_ENTITY_ID)).toBe(false);
    });

    it('returns Unknown for unmapped channels or principals with zero contact methods', async () => {
        const provider = makeMockProvider({ methods: [] });
        const bridge = new BizAppsCommonConsentBridge();

        const unmapped = await bridge.EvaluateExternalConsent(
            {
                Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                EntityName: 'MJ_BizApps_Common: People',
                ChannelID: UNMAPPED_CHANNEL_ID,
                MessageClass: 'Marketing',
                Now: new Date('2026-12-22T12:00:00Z'),
                Provider: provider,
            },
            ACTING_USER,
        );
        expect(unmapped).toEqual({ State: 'Unknown' });

        const noMethods = await bridge.EvaluateExternalConsent(
            {
                Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                EntityName: 'MJ_BizApps_Common: People',
                ChannelID: EMAIL_CHANNEL_ID,
                MessageClass: 'Marketing',
                Now: new Date('2026-12-22T12:00:00Z'),
                Provider: provider,
            },
            ACTING_USER,
        );
        expect(noMethods).toEqual({ State: 'Unknown' });
    });

    it('fails closed when Marketing purpose is missing on the host', async () => {
        const now = new Date('2026-12-22T12:00:00Z');
        const provider = makeMockProvider({
            purposes: [{ ID: TRANSACTIONAL_PURPOSE_ID, Name: 'Transactional', IsActive: true, Sequence: 2 }],
            methods: [{ ID: METHOD_1_ID, Value: 'a@example.test', ContactTypeID: EMAIL_WORK_TYPE_ID }],
        });
        const bridge = new BizAppsCommonConsentBridge();

        const decision = await bridge.EvaluateExternalConsent(
            {
                Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                EntityName: 'MJ_BizApps_Common: People',
                ChannelID: EMAIL_CHANNEL_ID,
                MessageClass: 'Marketing',
                Now: now,
                Provider: provider,
            },
            ACTING_USER,
        );
        expect(decision.State).toBe('Opted Out');
        expect(decision.ConsentAt).toEqual(now);
        expect(decision.Reason).toContain('Marketing');
    });

    it('enforces the 3-case sender-to-organization matrix (mapped Org A blocked, unmapped sender fail-closed, mapped Org B allowed)', async () => {
        const optOutTime = new Date('2026-12-20T15:30:00Z');
        const provider = makeMockProvider({
            methods: [{ ID: METHOD_1_ID, Value: 'a@example.test', ContactTypeID: EMAIL_WORK_TYPE_ID }],
            consents: [
                {
                    ID: CONSENT_1_ID,
                    ContactMethodID: METHOD_1_ID,
                    ConsentPurposeID: MARKETING_PURPOSE_ID,
                    RequestingOrganizationID: ORG_A_ID,
                    ConsentStatus: 'Opted Out',
                },
            ],
            histories: [{ ContactMethodConsentID: CONSENT_1_ID, ConsentStatusAt: optOutTime }],
        });
        const bridge = new BizAppsCommonConsentBridge();
        const baseCtx: Omit<ExternalConsentEvalContext, 'SenderID'> = {
            Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
            EntityName: 'MJ_BizApps_Common: People',
            ChannelID: EMAIL_CHANNEL_ID,
            MessageClass: 'Marketing',
            Now: new Date('2026-12-22T12:00:00Z'),
            Provider: provider,
        };

        // 1. Mapped Org A sender -> blocked with exact history ConsentAt
        const orgADecision = await bridge.EvaluateExternalConsent({ ...baseCtx, SenderID: SENDER_ORG_A_ID }, ACTING_USER);
        expect(orgADecision.State).toBe('Opted Out');
        expect(orgADecision.ConsentAt).toEqual(optOutTime);

        // 1b. Mirrored Company A sender -> also resolves to Org A and blocks
        const companyADecision = await bridge.EvaluateExternalConsent({ ...baseCtx, SenderID: SENDER_COMPANY_A_ID }, ACTING_USER);
        expect(companyADecision.State).toBe('Opted Out');
        expect(companyADecision.ConsentAt).toEqual(optOutTime);

        // 2. Unmapped sender (and null sender) -> fail closed across organizations
        const unmappedDecision = await bridge.EvaluateExternalConsent({ ...baseCtx, SenderID: SENDER_UNMAPPED_ID }, ACTING_USER);
        expect(unmappedDecision.State).toBe('Opted Out');
        expect(unmappedDecision.ConsentAt).toEqual(optOutTime);

        const nullSenderDecision = await bridge.EvaluateExternalConsent({ ...baseCtx, SenderID: undefined }, ACTING_USER);
        expect(nullSenderDecision.State).toBe('Opted Out');

        // 3. Mapped Org B sender -> NOT blocked by Org A's opt-out
        const orgBDecision = await bridge.EvaluateExternalConsent({ ...baseCtx, SenderID: SENDER_ORG_B_ID }, ACTING_USER);
        expect(orgBDecision).toEqual({ State: 'Unknown' });
    });

    it('rolls up multiple channel methods fail-closed: any Opted Out blocks with max(At); all Opted In returns min(At); mix returns Unknown', async () => {
        const older = new Date('2026-12-10T00:00:00Z');
        const newer = new Date('2026-12-20T00:00:00Z');
        const bridge = new BizAppsCommonConsentBridge();

        // Case A: Two Opted Out methods (older + newer) -> Opted Out with max(At) === newer
        const pMixedOptOut = makeMockProvider({
            methods: [
                { ID: METHOD_1_ID, Value: 'work@example.test', ContactTypeID: EMAIL_WORK_TYPE_ID },
                { ID: METHOD_2_ID, Value: 'home@example.test', ContactTypeID: EMAIL_PERSONAL_TYPE_ID },
            ],
            consents: [
                { ID: CONSENT_1_ID, ContactMethodID: METHOD_1_ID, ConsentPurposeID: MARKETING_PURPOSE_ID, RequestingOrganizationID: null, ConsentStatus: 'Opted Out' },
                { ID: CONSENT_2_ID, ContactMethodID: METHOD_2_ID, ConsentPurposeID: MARKETING_PURPOSE_ID, RequestingOrganizationID: null, ConsentStatus: 'Opted Out' },
            ],
            histories: [
                { ContactMethodConsentID: CONSENT_1_ID, ConsentStatusAt: newer },
                { ContactMethodConsentID: CONSENT_2_ID, ConsentStatusAt: older },
            ],
        });
        const d1 = await bridge.EvaluateExternalConsent(
            {
                Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                EntityName: 'MJ_BizApps_Common: People',
                ChannelID: EMAIL_CHANNEL_ID,
                SenderID: SENDER_ORG_A_ID,
                MessageClass: 'Marketing',
                Now: new Date('2026-12-22T00:00:00Z'),
                Provider: pMixedOptOut,
            },
            ACTING_USER,
        );
        expect(d1.State).toBe('Opted Out');
        expect(d1.ConsentAt).toEqual(newer);

        // Case A2: One Opted In (newer) + one Opted Out (older) -> fail-closed Opted Out with opted-out timestamp
        const pOneOptOutOneOptIn = makeMockProvider({
            methods: [
                { ID: METHOD_1_ID, Value: 'work@example.test', ContactTypeID: EMAIL_WORK_TYPE_ID },
                { ID: METHOD_2_ID, Value: 'home@example.test', ContactTypeID: EMAIL_PERSONAL_TYPE_ID },
            ],
            consents: [
                { ID: CONSENT_1_ID, ContactMethodID: METHOD_1_ID, ConsentPurposeID: MARKETING_PURPOSE_ID, RequestingOrganizationID: null, ConsentStatus: 'Opted In' },
                { ID: CONSENT_2_ID, ContactMethodID: METHOD_2_ID, ConsentPurposeID: MARKETING_PURPOSE_ID, RequestingOrganizationID: null, ConsentStatus: 'Opted Out' },
            ],
            histories: [
                { ContactMethodConsentID: CONSENT_1_ID, ConsentStatusAt: newer },
                { ContactMethodConsentID: CONSENT_2_ID, ConsentStatusAt: older },
            ],
        });
        const d1b = await bridge.EvaluateExternalConsent(
            {
                Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                EntityName: 'MJ_BizApps_Common: People',
                ChannelID: EMAIL_CHANNEL_ID,
                SenderID: SENDER_ORG_A_ID,
                MessageClass: 'Marketing',
                Now: new Date('2026-12-22T00:00:00Z'),
                Provider: pOneOptOutOneOptIn,
            },
            ACTING_USER,
        );
        expect(d1b.State).toBe('Opted Out');
        expect(d1b.ConsentAt).toEqual(older);

        // Case B: Both Opted In -> Opted In with min(At)
        const pAllOptIn = makeMockProvider({
            methods: [
                { ID: METHOD_1_ID, Value: 'work@example.test', ContactTypeID: EMAIL_WORK_TYPE_ID },
                { ID: METHOD_2_ID, Value: 'home@example.test', ContactTypeID: EMAIL_PERSONAL_TYPE_ID },
            ],
            consents: [
                { ID: CONSENT_1_ID, ContactMethodID: METHOD_1_ID, ConsentPurposeID: MARKETING_PURPOSE_ID, RequestingOrganizationID: null, ConsentStatus: 'Opted In' },
                { ID: CONSENT_2_ID, ContactMethodID: METHOD_2_ID, ConsentPurposeID: MARKETING_PURPOSE_ID, RequestingOrganizationID: null, ConsentStatus: 'Opted In' },
            ],
            histories: [
                { ContactMethodConsentID: CONSENT_1_ID, ConsentStatusAt: newer },
                { ContactMethodConsentID: CONSENT_2_ID, ConsentStatusAt: older },
            ],
        });
        const d2 = await bridge.EvaluateExternalConsent(
            {
                Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                EntityName: 'MJ_BizApps_Common: People',
                ChannelID: EMAIL_CHANNEL_ID,
                SenderID: SENDER_ORG_A_ID,
                MessageClass: 'Marketing',
                Now: new Date('2026-12-22T00:00:00Z'),
                Provider: pAllOptIn,
            },
            ACTING_USER,
        );
        expect(d2.State).toBe('Opted In');
        expect(d2.ConsentAt).toEqual(older);

        // Case C: One Opted In + one Not Specified -> Unknown
        const pPartialOptIn = makeMockProvider({
            methods: [
                { ID: METHOD_1_ID, Value: 'work@example.test', ContactTypeID: EMAIL_WORK_TYPE_ID },
                { ID: METHOD_2_ID, Value: 'home@example.test', ContactTypeID: EMAIL_PERSONAL_TYPE_ID },
            ],
            consents: [
                { ID: CONSENT_1_ID, ContactMethodID: METHOD_1_ID, ConsentPurposeID: MARKETING_PURPOSE_ID, RequestingOrganizationID: null, ConsentStatus: 'Opted In' },
            ],
            histories: [{ ContactMethodConsentID: CONSENT_1_ID, ConsentStatusAt: newer }],
        });
        const d3 = await bridge.EvaluateExternalConsent(
            {
                Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                EntityName: 'MJ_BizApps_Common: People',
                ChannelID: EMAIL_CHANNEL_ID,
                SenderID: SENDER_ORG_A_ID,
                MessageClass: 'Marketing',
                Now: new Date('2026-12-22T00:00:00Z'),
                Provider: pPartialOptIn,
            },
            ACTING_USER,
        );
        expect(d3).toEqual({ State: 'Unknown' });
    });

    it('omits ConsentAt when an Opted In row has no history entry so ComplianceGate fails closed on expiry/recency', async () => {
        const provider = makeMockProvider({
            methods: [{ ID: METHOD_1_ID, Value: 'work@example.test', ContactTypeID: EMAIL_WORK_TYPE_ID }],
            consents: [
                { ID: CONSENT_1_ID, ContactMethodID: METHOD_1_ID, ConsentPurposeID: MARKETING_PURPOSE_ID, RequestingOrganizationID: null, ConsentStatus: 'Opted In' },
            ],
            histories: [],
        });
        const bridge = new BizAppsCommonConsentBridge();
        const decision = await bridge.EvaluateExternalConsent(
            {
                Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                EntityName: 'MJ_BizApps_Common: People',
                ChannelID: EMAIL_CHANNEL_ID,
                SenderID: SENDER_ORG_A_ID,
                MessageClass: 'Marketing',
                Now: new Date('2026-12-22T00:00:00Z'),
                Provider: provider,
            },
            ACTING_USER,
        );
        expect(decision).toEqual({ State: 'Opted In', Source: 'BizApps Common' });
        expect(decision.ConsentAt).toBeUndefined();
    });

    it('maps Core consent sources to Common CHECK vocabulary', () => {
        expect(MapCoreConsentSource('One-Click Header', 'Opted Out')).toBe('Unsubscribe Link');
        expect(MapCoreConsentSource('Provider Webhook', 'Opted Out')).toBe('Unsubscribe Link');
        expect(MapCoreConsentSource('Provider Webhook', 'Opted In')).toBe('Other');
        expect(MapCoreConsentSource('Preference Center', 'Opted Out')).toBe('Web Form');
        expect(MapCoreConsentSource('Signup Form', 'Opted In')).toBe('Web Form');
        expect(MapCoreConsentSource('Import', 'Opted In')).toBe('Import');
        expect(MapCoreConsentSource('Admin', 'Opted Out')).toBe('Staff');
    });

    it('OnConsentChanged skips Pending and self-originated OriginBridgeKey events', async () => {
        const provider = makeMockProvider({});
        Metadata.Provider = provider;
        const setConsentSpy = vi.spyOn(ContactPreferenceEngine.Instance, 'SetConsent').mockResolvedValue({ Success: true, StatusChanged: true });
        const optOutSpy = vi.spyOn(ContactPreferenceEngine.Instance, 'OptOutByValue').mockResolvedValue({ Matched: 1, MatchedIDs: [METHOD_1_ID], Changed: 1, Errors: [] });
        const bridge = new BizAppsCommonConsentBridge();

        await bridge.OnConsentChanged(
            {
                Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                EntityName: 'MJ_BizApps_Common: People',
                State: 'Pending',
                ConsentAt: new Date('2026-12-22T00:00:00Z'),
                Source: 'Preference Center',
            },
            ACTING_USER,
        );
        await bridge.OnConsentChanged(
            {
                Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                EntityName: 'MJ_BizApps_Common: People',
                State: 'Opted Out',
                ConsentAt: new Date('2026-12-22T00:00:00Z'),
                Source: 'One-Click Header',
                OriginBridgeKey: BIZAPPS_COMMON_BRIDGE_KEY,
            },
            ACTING_USER,
        );

        expect(setConsentSpy).not.toHaveBeenCalled();
        expect(optOutSpy).not.toHaveBeenCalled();
    });

    it('OnConsentChanged Opted Out uses OptOutByValue with System user, configures engine as caller, and passes RecordedByUserID explicitly', async () => {
        const provider = makeMockProvider({
            methods: [{ ID: METHOD_1_ID, PersonID: PERSON_ID, Value: 'alice@example.test', ContactTypeID: EMAIL_WORK_TYPE_ID }],
            commLogs: [{ ID: COMM_LOG_ID, RecipientAddress: 'alice@example.test' }],
        });
        Metadata.Provider = provider;
        vi.spyOn(WellKnownUserSource.Instance, 'GetSystemUser').mockResolvedValue(SYSTEM_USER);
        const configSpy = vi.spyOn(ContactPreferenceEngine.Instance, 'Config').mockResolvedValue(undefined);
        const optOutSpy = vi.spyOn(ContactPreferenceEngine.Instance, 'OptOutByValue').mockResolvedValue({
            Matched: 1,
            MatchedIDs: [METHOD_1_ID],
            Changed: 1,
            Errors: [],
        });
        const setConsentSpy = vi.spyOn(ContactPreferenceEngine.Instance, 'SetConsent').mockResolvedValue({ Success: true, StatusChanged: true });

        const at = new Date('2026-12-22T05:00:00Z');
        const bridge = new BizAppsCommonConsentBridge();
        // Authenticated caller (ACTING_USER != SYSTEM_USER) -> RecordedByUserID = ACTING_USER.ID
        // Unsubscribe-all / global events (PreferenceID omitted) write Purpose = null.
        await bridge.OnConsentChanged(
            {
                Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                EntityName: 'MJ_BizApps_Common: People',
                SenderID: SENDER_ORG_A_ID,
                ChannelID: EMAIL_CHANNEL_ID,
                CommunicationLogID: COMM_LOG_ID,
                State: 'Opted Out',
                ConsentAt: at,
                Source: 'Admin',
            },
            ACTING_USER,
        );

        expect(configSpy).toHaveBeenCalledWith(false, ACTING_USER, provider);
        expect(optOutSpy).toHaveBeenCalledTimes(1);
        const [addr, scope, src, passedAt, details, writeUser, recordedByUserID] = optOutSpy.mock.calls[0];
        expect(addr).toBe('alice@example.test');
        expect(scope).toEqual({ Purpose: null, RequestingOrganizationID: ORG_A_ID });
        expect(src).toBe('Staff');
        expect(passedAt).toEqual(at);
        expect(writeUser).toBe(SYSTEM_USER);
        expect(recordedByUserID).toBe(ACTING_USER.ID);
        expect(JSON.parse(details as string)).toMatchObject({
            CoreSource: 'Admin',
            ActingUserID: ACTING_USER.ID,
            CommunicationLogID: COMM_LOG_ID,
            OptInMethod: null,
            ExpiresAt: null,
        });
        expect(setConsentSpy).not.toHaveBeenCalled();

        // Public One-Click Header under SYSTEM_USER -> RecordedByUserID = null
        optOutSpy.mockClear();
        await bridge.OnConsentChanged(
            {
                Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                EntityName: 'MJ_BizApps_Common: People',
                SenderID: SENDER_ORG_A_ID,
                ChannelID: EMAIL_CHANNEL_ID,
                CommunicationLogID: COMM_LOG_ID,
                State: 'Opted Out',
                ConsentAt: at,
                Source: 'One-Click Header',
            },
            SYSTEM_USER,
        );
        expect(optOutSpy).toHaveBeenCalledTimes(1);
        expect(optOutSpy.mock.calls[0][5]).toBe(SYSTEM_USER);
        expect(optOutSpy.mock.calls[0][6]).toBeNull();
    });

    it('OnConsentChanged Opted In updates ONLY matched contact method and never spreads when no address resolves', async () => {
        const provider = makeMockProvider({
            methods: [
                { ID: METHOD_1_ID, Value: 'work@example.test', ContactTypeID: EMAIL_WORK_TYPE_ID },
                { ID: METHOD_2_ID, Value: 'home@example.test', ContactTypeID: EMAIL_PERSONAL_TYPE_ID },
            ],
            commLogs: [{ ID: COMM_LOG_ID, RecipientAddress: 'WORK@example.test' }],
        });
        Metadata.Provider = provider;
        vi.spyOn(WellKnownUserSource.Instance, 'GetSystemUser').mockResolvedValue(SYSTEM_USER);
        vi.spyOn(ContactPreferenceEngine.Instance, 'Config').mockResolvedValue(undefined);
        const setConsentSpy = vi.spyOn(ContactPreferenceEngine.Instance, 'SetConsent').mockResolvedValue({ Success: true, StatusChanged: true });

        const bridge = new BizAppsCommonConsentBridge();
        const at = new Date('2026-12-22T06:00:00Z');

        // Without CommunicationLogID -> writes nothing
        await bridge.OnConsentChanged(
            {
                Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                EntityName: 'MJ_BizApps_Common: People',
                ChannelID: EMAIL_CHANNEL_ID,
                State: 'Opted In',
                ConsentAt: at,
                Source: 'Preference Center',
            },
            ACTING_USER,
        );
        expect(setConsentSpy).not.toHaveBeenCalled();

        // With matching RecipientAddress (global / PreferenceID omitted) -> updates ONLY METHOD_1_ID
        await bridge.OnConsentChanged(
            {
                Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                EntityName: 'MJ_BizApps_Common: People',
                SenderID: SENDER_ORG_A_ID,
                ChannelID: EMAIL_CHANNEL_ID,
                CommunicationLogID: COMM_LOG_ID,
                State: 'Opted In',
                ConsentAt: at,
                Source: 'Preference Center',
            },
            ACTING_USER,
        );
        expect(setConsentSpy).toHaveBeenCalledTimes(1);
        expect(setConsentSpy.mock.calls[0][0]).toMatchObject({
            ContactMethodID: METHOD_1_ID,
            Purpose: null,
            RequestingOrganizationID: ORG_A_ID,
            Status: 'Opted In',
            Source: 'Web Form',
            At: at,
        });
        expect(setConsentSpy.mock.calls[0][1]).toBe(SYSTEM_USER);
    });

    it('handles Transactional missing purpose (Unknown), topic PreferenceID (Unknown), and Operational fallback to general row', async () => {
        const now = new Date('2026-12-22T12:00:00Z');
        const optOutAt = new Date('2026-12-21T00:00:00Z');
        const providerNoTx = makeMockProvider({
            purposes: [{ ID: MARKETING_PURPOSE_ID, Name: 'Marketing', IsActive: true, Sequence: 1 }],
            methods: [{ ID: METHOD_1_ID, Value: 'a@example.test', ContactTypeID: EMAIL_WORK_TYPE_ID }],
            consents: [
                { ID: CONSENT_1_ID, ContactMethodID: METHOD_1_ID, ConsentPurposeID: null, RequestingOrganizationID: null, ConsentStatus: 'Opted Out' },
            ],
            histories: [{ ContactMethodConsentID: CONSENT_1_ID, ConsentStatusAt: optOutAt }],
        });
        const bridge = new BizAppsCommonConsentBridge();

        const txNoPref = await bridge.EvaluateExternalConsent(
            {
                Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                EntityName: 'MJ_BizApps_Common: People',
                ChannelID: EMAIL_CHANNEL_ID,
                MessageClass: 'Transactional',
                Now: now,
                Provider: providerNoTx,
            },
            ACTING_USER,
        );
        expect(txNoPref).toEqual({ State: 'Unknown' });

        // Topic-scoped check on Transactional with missing Transactional purpose still answers Unknown
        const txWithPref = await bridge.EvaluateExternalConsent(
            {
                Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                EntityName: 'MJ_BizApps_Common: People',
                ChannelID: EMAIL_CHANNEL_ID,
                PreferenceID: PREF_MARKETING_ID,
                MessageClass: 'Transactional',
                Now: now,
                Provider: providerNoTx,
            },
            ACTING_USER,
        );
        expect(txWithPref).toEqual({ State: 'Unknown' });

        // Operational is not seeded -> falls back to general row (ConsentPurposeID IS NULL) which is Opted Out
        const operational = await bridge.EvaluateExternalConsent(
            {
                Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                EntityName: 'MJ_BizApps_Common: People',
                ChannelID: EMAIL_CHANNEL_ID,
                SenderID: SENDER_ORG_A_ID,
                MessageClass: 'Operational',
                Now: now,
                Provider: providerNoTx,
            },
            ACTING_USER,
        );
        expect(operational.State).toBe('Opted Out');
        expect(operational.ConsentAt).toEqual(optOutAt);
    });

    it('OnConsentChanged Opted Out falls back to principal channel methods when OptOutByValue matches 0 rows, filters by OrganizationID, and writes general scope for unmapped sender', async () => {
        const OTHER_ORG_METHOD_ID = '10000088-8888-4888-8888-888888888888';
        const provider = makeMockProvider({
            methods: [
                { ID: METHOD_1_ID, OrganizationID: ORG_A_ID, Value: 'work@example.test', ContactTypeID: EMAIL_WORK_TYPE_ID },
                { ID: METHOD_2_ID, OrganizationID: ORG_A_ID, Value: 'home@example.test', ContactTypeID: EMAIL_PERSONAL_TYPE_ID },
                { ID: OTHER_ORG_METHOD_ID, OrganizationID: ORG_B_ID, Value: 'other-org@example.test', ContactTypeID: EMAIL_WORK_TYPE_ID },
            ],
            commLogs: [{ ID: COMM_LOG_ID, RecipientAddress: 'old-alias@example.test' }],
        });
        Metadata.Provider = provider;
        vi.spyOn(WellKnownUserSource.Instance, 'GetSystemUser').mockResolvedValue(SYSTEM_USER);
        vi.spyOn(ContactPreferenceEngine.Instance, 'Config').mockResolvedValue(undefined);
        const optOutSpy = vi.spyOn(ContactPreferenceEngine.Instance, 'OptOutByValue').mockResolvedValue({
            Matched: 0,
            MatchedIDs: [],
            Changed: 0,
            Errors: [],
        });
        const setConsentSpy = vi.spyOn(ContactPreferenceEngine.Instance, 'SetConsent').mockResolvedValue({ Success: true, StatusChanged: true });

        const at = new Date('2026-12-22T07:00:00Z');
        const bridge = new BizAppsCommonConsentBridge();
        await bridge.OnConsentChanged(
            {
                Principal: { EntityID: ORGS_ENTITY_ID, RecordID: ORG_A_ID },
                EntityName: 'MJ_BizApps_Common: Organizations',
                SenderID: SENDER_UNMAPPED_ID,
                ChannelID: EMAIL_CHANNEL_ID,
                CommunicationLogID: COMM_LOG_ID,
                State: 'Opted Out',
                ConsentAt: at,
                Source: 'Provider Webhook',
            },
            ACTING_USER,
        );

        expect(optOutSpy).toHaveBeenCalledTimes(1);
        const methodCall = provider.recordedCalls.find((c) => c.entityName === 'MJ_BizApps_Common: Contact Methods');
        expect(methodCall?.extraFilter).toContain(`OrganizationID = '${ORG_A_ID}'`);
        expect(setConsentSpy).toHaveBeenCalledTimes(2);
        expect(setConsentSpy.mock.calls.map((c) => c[0].ContactMethodID)).toEqual([METHOD_1_ID, METHOD_2_ID]);
        expect(setConsentSpy.mock.calls[0][0]).toMatchObject({
            ContactMethodID: METHOD_1_ID,
            Purpose: null,
            RequestingOrganizationID: null,
            Status: 'Opted Out',
            Source: 'Unsubscribe Link',
            At: at,
        });
        expect(setConsentSpy.mock.calls[1][0]).toMatchObject({
            ContactMethodID: METHOD_2_ID,
            RequestingOrganizationID: null,
            Status: 'Opted Out',
        });
    });

    it('throws (never swallows into Unknown) when a RunView query fails during EvaluateExternalConsent', async () => {
        const provider = makeMockProvider({ failEntity: 'MJ_BizApps_Common: Contact Methods' });
        const bridge = new BizAppsCommonConsentBridge();
        await expect(
            bridge.EvaluateExternalConsent(
                {
                    Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                    EntityName: 'MJ_BizApps_Common: People',
                    ChannelID: EMAIL_CHANNEL_ID,
                    MessageClass: 'Marketing',
                    Now: new Date('2026-12-22T12:00:00Z'),
                    Provider: provider,
                },
                ACTING_USER,
            ),
        ).rejects.toThrow(/failed reading contact methods/);
    });

    it('EvaluateExternalConsent executes every RunView as contextUser and honors PersonID / ContactTypeID / Purpose filters', async () => {
        const OTHER_PERSON_ID = 'dddd9999-9999-4999-8999-999999999999';
        const OTHER_METHOD_ID = '10000099-9999-4999-8999-999999999999';
        const provider = makeMockProvider({
            methods: [
                { ID: METHOD_1_ID, PersonID: PERSON_ID, Value: 'a@example.test', ContactTypeID: EMAIL_WORK_TYPE_ID },
                // Different person opted out — must be filtered out by PersonID ExtraFilter!
                { ID: OTHER_METHOD_ID, PersonID: OTHER_PERSON_ID, Value: 'other@example.test', ContactTypeID: EMAIL_WORK_TYPE_ID },
                // SMS method on same person — must be filtered out by ContactTypeID IN (...)!
                { ID: METHOD_2_ID, PersonID: PERSON_ID, Value: '+15551234567', ContactTypeID: SMS_TYPE_ID },
            ],
            consents: [
                { ID: CONSENT_1_ID, ContactMethodID: OTHER_METHOD_ID, ConsentPurposeID: MARKETING_PURPOSE_ID, RequestingOrganizationID: ORG_A_ID, ConsentStatus: 'Opted Out' },
                // Different purpose (Transactional) opt-out must be filtered out for Marketing sends!
                { ID: CONSENT_2_ID, ContactMethodID: METHOD_1_ID, ConsentPurposeID: TRANSACTIONAL_PURPOSE_ID, RequestingOrganizationID: ORG_A_ID, ConsentStatus: 'Opted Out' },
            ],
        });

        const bridge = new BizAppsCommonConsentBridge();
        const res = await bridge.EvaluateExternalConsent(
            {
                Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                EntityName: 'MJ_BizApps_Common: People',
                SenderID: SENDER_ORG_A_ID,
                ChannelID: EMAIL_CHANNEL_ID,
                MessageClass: 'Marketing',
                Now: new Date('2026-12-22T12:00:00Z'),
                Provider: provider,
            },
            ACTING_USER,
        );

        expect(res).toEqual({ State: 'Unknown' });
        expect(provider.recordedCalls.length).toBeGreaterThan(0);
        for (const call of provider.recordedCalls) {
            expect(call.contextUser).toBe(ACTING_USER);
        }
    });

    it('EvaluateExternalConsent returns Unknown when all methods are Not Specified and ignores org-specific Opted In for unmapped sender', async () => {
        const providerNotSpec = makeMockProvider({
            methods: [{ ID: METHOD_1_ID, PersonID: PERSON_ID, Value: 'a@example.test', ContactTypeID: EMAIL_WORK_TYPE_ID }],
            consents: [{ ID: CONSENT_1_ID, ContactMethodID: METHOD_1_ID, ConsentPurposeID: MARKETING_PURPOSE_ID, RequestingOrganizationID: ORG_A_ID, ConsentStatus: 'Not Specified' }],
        });
        const bridge1 = new BizAppsCommonConsentBridge();
        const r1 = await bridge1.EvaluateExternalConsent(
            {
                Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                EntityName: 'MJ_BizApps_Common: People',
                SenderID: SENDER_ORG_A_ID,
                ChannelID: EMAIL_CHANNEL_ID,
                MessageClass: 'Marketing',
                Now: new Date('2026-12-22T12:00:00Z'),
                Provider: providerNotSpec,
            },
            ACTING_USER,
        );
        expect(r1).toEqual({ State: 'Unknown' });

        // Unmapped sender must NOT treat an Org A-specific Opted In as a general Opted In
        const providerOrgIn = makeMockProvider({
            methods: [{ ID: METHOD_1_ID, PersonID: PERSON_ID, Value: 'a@example.test', ContactTypeID: EMAIL_WORK_TYPE_ID }],
            consents: [{ ID: CONSENT_1_ID, ContactMethodID: METHOD_1_ID, ConsentPurposeID: MARKETING_PURPOSE_ID, RequestingOrganizationID: ORG_A_ID, ConsentStatus: 'Opted In' }],
            histories: [{ ContactMethodConsentID: CONSENT_1_ID, ConsentStatusAt: '2026-12-22T10:00:00Z' }],
        });
        const bridge2 = new BizAppsCommonConsentBridge();
        const r2 = await bridge2.EvaluateExternalConsent(
            {
                Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                EntityName: 'MJ_BizApps_Common: People',
                SenderID: SENDER_UNMAPPED_ID,
                ChannelID: EMAIL_CHANNEL_ID,
                MessageClass: 'Marketing',
                Now: new Date('2026-12-22T12:00:00Z'),
                Provider: providerOrgIn,
            },
            ACTING_USER,
        );
        expect(r2).toEqual({ State: 'Unknown' });
    });

    it('EvaluateExternalConsent matches uppercase SQL Server UUIDs on consent and history rows', async () => {
        const provider = makeMockProvider({
            methods: [{ ID: METHOD_1_ID.toUpperCase(), PersonID: PERSON_ID.toUpperCase(), Value: 'a@example.test', ContactTypeID: EMAIL_WORK_TYPE_ID.toUpperCase() }],
            consents: [{
                ID: CONSENT_1_ID.toUpperCase(),
                ContactMethodID: METHOD_1_ID.toUpperCase(),
                ConsentPurposeID: MARKETING_PURPOSE_ID.toUpperCase(),
                RequestingOrganizationID: ORG_A_ID.toUpperCase(),
                ConsentStatus: 'Opted Out',
            }],
            histories: [{ ContactMethodConsentID: CONSENT_1_ID.toUpperCase(), ConsentStatusAt: '2026-12-22T10:30:00.000Z' }],
        });
        const bridge = new BizAppsCommonConsentBridge();
        const res = await bridge.EvaluateExternalConsent(
            {
                Principal: { EntityID: PEOPLE_ENTITY_ID.toLowerCase(), RecordID: PERSON_ID.toLowerCase() },
                EntityName: 'MJ_BizApps_Common: People',
                SenderID: SENDER_ORG_A_ID.toLowerCase(),
                ChannelID: EMAIL_CHANNEL_ID.toLowerCase(),
                MessageClass: 'Marketing',
                Now: new Date('2026-12-22T12:00:00Z'),
                Provider: provider,
            },
            ACTING_USER,
        );
        expect(res.State).toBe('Opted Out');
        expect(res.ConsentAt?.toISOString()).toBe('2026-12-22T10:30:00.000Z');
    });

    it('omits ConsentAt on Opted Out when ANY opted-out row lacks history (fail-closed authoritative block)', async () => {
        const provider = makeMockProvider({
            methods: [
                { ID: METHOD_1_ID, PersonID: PERSON_ID, Value: 'a@example.test', ContactTypeID: EMAIL_WORK_TYPE_ID },
                { ID: METHOD_2_ID, PersonID: PERSON_ID, Value: 'b@example.test', ContactTypeID: EMAIL_PERSONAL_TYPE_ID },
            ],
            consents: [
                { ID: CONSENT_1_ID, ContactMethodID: METHOD_1_ID, ConsentPurposeID: MARKETING_PURPOSE_ID, RequestingOrganizationID: ORG_A_ID, ConsentStatus: 'Opted Out' },
                { ID: CONSENT_2_ID, ContactMethodID: METHOD_2_ID, ConsentPurposeID: MARKETING_PURPOSE_ID, RequestingOrganizationID: ORG_A_ID, ConsentStatus: 'Opted Out' },
            ],
            // Only CONSENT_1_ID has history; CONSENT_2_ID lacks history -> must omit ConsentAt
            histories: [{ ContactMethodConsentID: CONSENT_1_ID, ConsentStatusAt: '2026-12-20T00:00:00Z' }],
        });
        const bridge = new BizAppsCommonConsentBridge();
        const res = await bridge.EvaluateExternalConsent(
            {
                Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                EntityName: 'MJ_BizApps_Common: People',
                SenderID: SENDER_ORG_A_ID,
                ChannelID: EMAIL_CHANNEL_ID,
                MessageClass: 'Marketing',
                Now: new Date('2026-12-22T12:00:00Z'),
                Provider: provider,
            },
            ACTING_USER,
        );
        expect(res.State).toBe('Opted Out');
        expect(res.ConsentAt).toBeUndefined();
    });

    it('OnConsentChanged passes trimmed original RecipientAddress to OptOutByValue, falls back when every matched row fails, and throws IDs only (never email)', async () => {
        const secretEmail = 'Mixed.Case.User@PrivateDomain.Example';
        const provider = makeMockProvider({
            methods: [{ ID: METHOD_1_ID, PersonID: PERSON_ID, Value: secretEmail, ContactTypeID: EMAIL_WORK_TYPE_ID }],
            commLogs: [{ ID: COMM_LOG_ID, RecipientAddress: `  ${secretEmail}  ` }],
        });
        Metadata.Provider = provider;
        vi.spyOn(WellKnownUserSource.Instance, 'GetSystemUser').mockResolvedValue(SYSTEM_USER);
        vi.spyOn(ContactPreferenceEngine.Instance, 'Config').mockResolvedValue(undefined);
        const optOutSpy = vi.spyOn(ContactPreferenceEngine.Instance, 'OptOutByValue').mockResolvedValue({
            Matched: 1,
            MatchedIDs: [METHOD_1_ID],
            Changed: 0,
            Errors: [`${METHOD_1_ID}: db write error`],
        });
        const setConsentSpy = vi.spyOn(ContactPreferenceEngine.Instance, 'SetConsent').mockResolvedValue({
            Success: false,
            StatusChanged: false,
            ErrorMessage: 'persistent db write error',
        });

        const bridge = new BizAppsCommonConsentBridge();
        let caught: Error | undefined;
        try {
            await bridge.OnConsentChanged(
                {
                    Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                    EntityName: 'MJ_BizApps_Common: People',
                    SenderID: SENDER_ORG_A_ID,
                    ChannelID: EMAIL_CHANNEL_ID,
                    CommunicationLogID: COMM_LOG_ID,
                    State: 'Opted Out',
                    ConsentAt: new Date('2026-12-22T12:00:00Z'),
                    Source: 'One-Click Header',
                },
                ACTING_USER,
            );
        } catch (err) {
            caught = err as Error;
        }
        // Trimmed original casing preserved for OptOutByValue (never lowercased)
        expect(optOutSpy.mock.calls[0][0]).toBe(secretEmail);
        // Matched method retried once (2 attempts) without duplicating a 3rd write on the same exhausted method
        expect(setConsentSpy).toHaveBeenCalledTimes(2);
        // Aggregated error thrown with IDs only — never email address
        expect(caught).toBeDefined();
        expect(caught!.message).toContain(METHOD_1_ID);
        expect(caught!.message.toLowerCase()).not.toContain('mixed.case.user');
    });

    it('OnConsentChanged skips fallback on partial OptOutByValue failure and still throws aggregated errors', async () => {
        const provider = makeMockProvider({
            methods: [{ ID: METHOD_1_ID, PersonID: PERSON_ID, Value: 'a@example.test', ContactTypeID: EMAIL_WORK_TYPE_ID }],
            commLogs: [{ ID: COMM_LOG_ID, RecipientAddress: 'a@example.test' }],
        });
        Metadata.Provider = provider;
        vi.spyOn(WellKnownUserSource.Instance, 'GetSystemUser').mockResolvedValue(SYSTEM_USER);
        vi.spyOn(ContactPreferenceEngine.Instance, 'Config').mockResolvedValue(undefined);
        vi.spyOn(ContactPreferenceEngine.Instance, 'OptOutByValue').mockResolvedValue({
            Matched: 2,
            MatchedIDs: [METHOD_1_ID, METHOD_2_ID],
            Changed: 1,
            Errors: [`${METHOD_2_ID}: lock timeout`],
        });
        const setConsentSpy = vi.spyOn(ContactPreferenceEngine.Instance, 'SetConsent');

        const bridge = new BizAppsCommonConsentBridge();
        await expect(
            bridge.OnConsentChanged(
                {
                    Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                    EntityName: 'MJ_BizApps_Common: People',
                    SenderID: SENDER_ORG_A_ID,
                    ChannelID: EMAIL_CHANNEL_ID,
                    CommunicationLogID: COMM_LOG_ID,
                    State: 'Opted Out',
                    ConsentAt: new Date('2026-12-22T12:00:00Z'),
                    Source: 'One-Click Header',
                },
                ACTING_USER,
            ),
        ).rejects.toThrow(METHOD_2_ID);
        expect(setConsentSpy).not.toHaveBeenCalled();
    });

    it('OnConsentChanged throws on SetConsent failure, logs when fallback finds 0 methods, and skips Opted In when address matches 0 methods', async () => {
        const logSpy = vi.spyOn(console, 'log').mockImplementation(() => {});
        const providerEmpty = makeMockProvider({ methods: [] });
        Metadata.Provider = providerEmpty;
        vi.spyOn(WellKnownUserSource.Instance, 'GetSystemUser').mockResolvedValue(SYSTEM_USER);
        vi.spyOn(ContactPreferenceEngine.Instance, 'Config').mockResolvedValue(undefined);

        const bridge = new BizAppsCommonConsentBridge();
        await bridge.OnConsentChanged(
            {
                Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                EntityName: 'MJ_BizApps_Common: People',
                SenderID: SENDER_ORG_A_ID,
                ChannelID: EMAIL_CHANNEL_ID,
                State: 'Opted Out',
                ConsentAt: new Date('2026-12-22T12:00:00Z'),
                Source: 'Admin',
            },
            ACTING_USER,
        );
        expect(logSpy).toHaveBeenCalledWith(expect.stringContaining('no contact methods found'));

        // Opted In with address matching 0 methods writes nothing
        const providerNoMatch = makeMockProvider({
            methods: [{ ID: METHOD_1_ID, PersonID: PERSON_ID, Value: 'work@example.test', ContactTypeID: EMAIL_WORK_TYPE_ID }],
            commLogs: [{ ID: COMM_LOG_ID, RecipientAddress: 'different@example.test' }],
        });
        Metadata.Provider = providerNoMatch;
        const setConsentSpy = vi.spyOn(ContactPreferenceEngine.Instance, 'SetConsent').mockResolvedValue({ Success: false, StatusChanged: false, ErrorMessage: 'write failed' });
        await bridge.OnConsentChanged(
            {
                Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                EntityName: 'MJ_BizApps_Common: People',
                SenderID: SENDER_ORG_A_ID,
                ChannelID: EMAIL_CHANNEL_ID,
                CommunicationLogID: COMM_LOG_ID,
                State: 'Opted In',
                ConsentAt: new Date('2026-12-22T12:00:00Z'),
                Source: 'Preference Center',
            },
            ACTING_USER,
        );
        expect(setConsentSpy).not.toHaveBeenCalled();

        // SetConsent failure throws aggregated error with method ID
        const providerFail = makeMockProvider({
            methods: [{ ID: METHOD_1_ID, PersonID: PERSON_ID, Value: 'work@example.test', ContactTypeID: EMAIL_WORK_TYPE_ID }],
            commLogs: [{ ID: COMM_LOG_ID, RecipientAddress: 'work@example.test' }],
        });
        Metadata.Provider = providerFail;
        await expect(
            bridge.OnConsentChanged(
                {
                    Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                    EntityName: 'MJ_BizApps_Common: People',
                    SenderID: SENDER_ORG_A_ID,
                    ChannelID: EMAIL_CHANNEL_ID,
                    CommunicationLogID: COMM_LOG_ID,
                    State: 'Opted In',
                    ConsentAt: new Date('2026-12-22T12:00:00Z'),
                    Source: 'Preference Center',
                },
                ACTING_USER,
            ),
        ).rejects.toThrow(METHOD_1_ID);
    });

    it('integrates with real @memberjunction/communication-engine EvaluateConsentBridgesBatch and ComplianceGate to enforce ExternalOptOut including missing-history blocks', async () => {
        const makeEntityFixture = <T extends BaseEntity>(
            Ctor: new (entityInfo: EntityInfo) => T,
            entityName: string,
            values: Record<string, unknown>,
        ): T => {
            const fieldInfos = Object.keys(values).map(
                (name) =>
                    new EntityFieldInfo({
                        Name: name,
                        Type: 'nvarchar',
                        AllowsNull: true,
                        ReadOnly: false,
                        IsVirtual: false,
                        AllowUpdateAPI: true,
                    }),
            );
            const info = new EntityInfo({ Name: entityName, AllowCreateAPI: true, AllowUpdateAPI: true });
            const rawInfo = info as unknown as { _fields: EntityFieldInfo[]; _fieldsLoaded: boolean };
            rawInfo._fields = fieldInfos;
            rawInfo._fieldsLoaded = true;
            for (const fi of fieldInfos) {
                fi.SetOwningEntity(info);
            }
            const inst = new Ctor(info);
            for (const [k, v] of Object.entries(values)) {
                const f = inst.GetFieldByName(k);
                if (f) f.Value = v;
            }
            return inst;
        };

        const provider = makeMockProvider({
            methods: [{ ID: METHOD_1_ID, PersonID: PERSON_ID, Value: 'a@example.test', ContactTypeID: EMAIL_WORK_TYPE_ID }],
            consents: [{
                ID: CONSENT_1_ID,
                ContactMethodID: METHOD_1_ID,
                ConsentPurposeID: MARKETING_PURPOSE_ID,
                RequestingOrganizationID: ORG_A_ID,
                ConsentStatus: 'Opted Out',
            }],
            // No history row -> bridge omits ConsentAt -> ComplianceGate must block EVEN against a newer local Opted In!
            histories: [],
        });
        Metadata.Provider = provider;

        const now = new Date('2026-12-22T12:00:00Z');
        const discovery = new ConsentBridgeDiscoveryCache();
        const batch = await EvaluateConsentBridgesBatch(
            [{
                Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                EntityName: 'MJ_BizApps_Common: People',
                SenderID: SENDER_ORG_A_ID,
                ChannelID: EMAIL_CHANNEL_ID,
                PreferenceID: PREF_MARKETING_ID,
                MessageClass: 'Marketing',
                Now: now,
                Provider: provider,
            }],
            ACTING_USER,
            { DiscoveryCache: discovery },
        );
        const decisions = batch.values().next().value ?? [];
        expect(decisions.some((d) => d.BridgeKey === BIZAPPS_COMMON_BRIDGE_KEY && d.Decision.State === 'Opted Out' && d.Decision.ConsentAt === undefined)).toBe(true);

        const senderFixture = makeEntityFixture(MJCommunicationSenderEntity, 'MJ: Communication Senders', {
            ID: SENDER_ORG_A_ID,
            EnforcementMode: 'Enforce',
            JurisdictionID: null,
        });
        const endpointFixture = makeEntityFixture(MJCommunicationEndpointEntity, 'MJ: Communication Endpoints', {
            ID: '60000001-1111-4111-8111-111111111111',
            Status: 'Active',
            EndpointKind: 'Human',
        });
        const preferenceFixture = makeEntityFixture(MJCommunicationPreferenceEntity, 'MJ: Communication Preferences', {
            ID: PREF_MARKETING_ID,
            MessageClass: 'Marketing',
            DefaultState: 'Opted Out',
            Status: 'Active',
        });
        const principalPrefFixture = makeEntityFixture(
            MJCommunicationPrincipalPreferenceEntity,
            'MJ: Communication Principal Preferences',
            {
                State: 'Opted In',
                ConsentAt: new Date('2026-12-22T11:59:00Z'),
            },
        );

        const gate = new ComplianceGate().Evaluate(
            {
                Sender: senderFixture,
                SenderAncestors: [],
                Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                Endpoint: endpointFixture,
                Preference: preferenceFixture,
                MessageClass: 'Marketing',
                ChannelID: EMAIL_CHANNEL_ID,
                PrincipalPreference: principalPrefFixture,
                Now: now,
            },
            {
                Suppressions: [],
                InstanceEnforcementMode: 'Enforce',
                ExternalBridgeDecisions: decisions,
            },
        );
        expect(gate.Decision).toBe('Blocked');
        expect(gate.Reason).toBe('ExternalOptOut');
    });

    it('falls back to contextUser when WellKnownUserSource.GetSystemUser returns null', async () => {
        const provider = makeMockProvider({
            methods: [{ ID: METHOD_1_ID, PersonID: PERSON_ID, Value: 'work@example.test', ContactTypeID: EMAIL_WORK_TYPE_ID }],
            commLogs: [{ ID: COMM_LOG_ID, RecipientAddress: 'work@example.test' }],
        });
        Metadata.Provider = provider;
        vi.spyOn(WellKnownUserSource.Instance, 'GetSystemUser').mockResolvedValue(null);
        vi.spyOn(ContactPreferenceEngine.Instance, 'Config').mockResolvedValue(undefined);
        const optOutSpy = vi.spyOn(ContactPreferenceEngine.Instance, 'OptOutByValue').mockResolvedValue({
            Matched: 1,
            MatchedIDs: [METHOD_1_ID],
            Changed: 1,
            Errors: [],
        });

        const bridge = new BizAppsCommonConsentBridge();
        await bridge.OnConsentChanged(
            {
                Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                EntityName: 'MJ_BizApps_Common: People',
                SenderID: SENDER_ORG_A_ID,
                ChannelID: EMAIL_CHANNEL_ID,
                CommunicationLogID: COMM_LOG_ID,
                State: 'Opted Out',
                ConsentAt: new Date('2026-12-22T12:00:00Z'),
                Source: 'One-Click Header',
            },
            ACTING_USER,
        );

        expect(optOutSpy).toHaveBeenCalledTimes(1);
        expect(optOutSpy.mock.calls[0][5]).toBe(ACTING_USER);
        // When GetSystemUser returns null and falls back to contextUser, a signed-in caller must NOT be erased to null
        expect(optOutSpy.mock.calls[0][6]).toBe(ACTING_USER.ID);
    });

    it('IsPublicConsentSource throws on unknown runtime values instead of returning truthy', () => {
        expect(() => IsPublicConsentSource('FutureUnknownSource' as never)).toThrow(/unknown ConsentChangeEvent source/i);
    });

    it('treats a deleted direct Organization sender as unmapped (Opted In skips; Opted Out goes wide instead of failing FK)', async () => {
        const provider = makeMockProvider({
            mirroredOrgs: [], // ORG_A_ID does not exist (deleted)
            methods: [{ ID: METHOD_1_ID, PersonID: PERSON_ID, Value: 'work@example.test', ContactTypeID: EMAIL_WORK_TYPE_ID }],
            commLogs: [{ ID: COMM_LOG_ID, RecipientAddress: 'work@example.test' }],
        });
        Metadata.Provider = provider;
        vi.spyOn(WellKnownUserSource.Instance, 'GetSystemUser').mockResolvedValue(SYSTEM_USER);
        vi.spyOn(ContactPreferenceEngine.Instance, 'Config').mockResolvedValue(undefined);
        const setConsentSpy = vi.spyOn(ContactPreferenceEngine.Instance, 'SetConsent').mockResolvedValue({
            Success: true,
            StatusChanged: true,
        });
        const optOutSpy = vi.spyOn(ContactPreferenceEngine.Instance, 'OptOutByValue').mockResolvedValue({
            Matched: 1,
            MatchedIDs: [METHOD_1_ID],
            Changed: 1,
            Errors: [],
        });

        const bridge = new BizAppsCommonConsentBridge();
        await bridge.OnConsentChanged(
            {
                Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                EntityName: 'MJ_BizApps_Common: People',
                SenderID: SENDER_ORG_A_ID,
                ChannelID: EMAIL_CHANNEL_ID,
                CommunicationLogID: COMM_LOG_ID,
                State: 'Opted In',
                ConsentAt: new Date('2026-12-22T12:00:00Z'),
                Source: 'Preference Center',
            },
            ACTING_USER,
        );
        expect(setConsentSpy).not.toHaveBeenCalled();

        await bridge.OnConsentChanged(
            {
                Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                EntityName: 'MJ_BizApps_Common: People',
                SenderID: SENDER_ORG_A_ID,
                ChannelID: EMAIL_CHANNEL_ID,
                CommunicationLogID: COMM_LOG_ID,
                State: 'Opted Out',
                ConsentAt: new Date('2026-12-22T12:05:00Z'),
                Source: 'One-Click Header',
            },
            SYSTEM_USER,
        );
        expect(optOutSpy).toHaveBeenCalledTimes(1);
        expect(optOutSpy.mock.calls[0][1]).toEqual({ Purpose: null, RequestingOrganizationID: null });
    });

    it('deduplicates concurrent getReferenceData and resolveSenderOrganizationID calls via promise caching', async () => {
        const provider = makeMockProvider({
            methods: [{ ID: METHOD_1_ID, PersonID: PERSON_ID, Value: 'work@example.test', ContactTypeID: EMAIL_WORK_TYPE_ID }],
            consents: [],
        });
        Metadata.Provider = provider;
        const bridge = new BizAppsCommonConsentBridge();

        await Promise.all(
            Array.from({ length: 10 }, () =>
                bridge.EvaluateExternalConsent(
                    {
                        Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                        EntityName: 'MJ_BizApps_Common: People',
                        ChannelID: EMAIL_CHANNEL_ID,
                        SenderID: SENDER_ORG_A_ID,
                        MessageClass: 'Marketing',
                        Now: new Date('2026-12-22T12:00:00Z'),
                        Provider: provider,
                    },
                    ACTING_USER,
                ),
            ),
        );

        const contactTypeCalls = provider.recordedCalls.filter((c) => c.entityName === 'MJ_BizApps_Common: Contact Types');
        const senderCalls = provider.recordedCalls.filter((c) => c.entityName === 'MJ: Communication Senders');
        expect(contactTypeCalls).toHaveLength(1);
        expect(senderCalls).toHaveLength(1);
    });

    it('retries a transiently failed matched-method opt-out once before widening and does not throw or widen on retry success', async () => {
        const provider = makeMockProvider({
            methods: [
                { ID: METHOD_1_ID, PersonID: PERSON_ID, Value: 'work@example.test', ContactTypeID: EMAIL_WORK_TYPE_ID },
                { ID: METHOD_2_ID, PersonID: PERSON_ID, Value: 'personal@example.test', ContactTypeID: EMAIL_PERSONAL_TYPE_ID },
            ],
            commLogs: [{ ID: COMM_LOG_ID, RecipientAddress: 'work@example.test' }],
        });
        Metadata.Provider = provider;
        vi.spyOn(WellKnownUserSource.Instance, 'GetSystemUser').mockResolvedValue(SYSTEM_USER);
        vi.spyOn(ContactPreferenceEngine.Instance, 'Config').mockResolvedValue(undefined);
        vi.spyOn(ContactPreferenceEngine.Instance, 'OptOutByValue').mockResolvedValue({
            Matched: 1,
            MatchedIDs: [METHOD_1_ID],
            Changed: 0,
            Errors: [`${METHOD_1_ID}: transient deadlock`],
        });
        const setConsentSpy = vi
            .spyOn(ContactPreferenceEngine.Instance, 'SetConsent')
            .mockResolvedValueOnce({ Success: false, StatusChanged: false, ErrorMessage: 'transient deadlock 2' })
            .mockResolvedValueOnce({ Success: true, StatusChanged: true });

        const bridge = new BizAppsCommonConsentBridge();
        await expect(
            bridge.OnConsentChanged(
                {
                    Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                    EntityName: 'MJ_BizApps_Common: People',
                    SenderID: SENDER_ORG_A_ID,
                    ChannelID: EMAIL_CHANNEL_ID,
                    CommunicationLogID: COMM_LOG_ID,
                    State: 'Opted Out',
                    ConsentAt: new Date('2026-12-22T12:00:00Z'),
                    Source: 'One-Click Header',
                },
                SYSTEM_USER,
            ),
        ).resolves.toBeUndefined();

        // Retried METHOD_1_ID twice (fail -> succeed), NEVER widened to METHOD_2_ID
        expect(setConsentSpy).toHaveBeenCalledTimes(2);
        expect(setConsentSpy.mock.calls.every((c) => c[0].ContactMethodID === METHOD_1_ID)).toBe(true);
    });

    it('topic-named reads (PreferenceID != null) block on Common Opted Out, never return Opted In, and topic events write nothing to Common', async () => {
        const optOutAt = new Date('2026-12-20T00:00:00Z');
        const providerOptOut = makeMockProvider({
            methods: [{ ID: METHOD_1_ID, PersonID: PERSON_ID, Value: 'work@example.test', ContactTypeID: EMAIL_WORK_TYPE_ID }],
            consents: [
                { ID: CONSENT_1_ID, ContactMethodID: METHOD_1_ID, ConsentPurposeID: MARKETING_PURPOSE_ID, RequestingOrganizationID: null, ConsentStatus: 'Opted Out' },
            ],
            histories: [{ ContactMethodConsentID: CONSENT_1_ID, ConsentStatusAt: optOutAt }],
            commLogs: [{ ID: COMM_LOG_ID, RecipientAddress: 'work@example.test' }],
        });
        Metadata.Provider = providerOptOut;
        vi.spyOn(WellKnownUserSource.Instance, 'GetSystemUser').mockResolvedValue(SYSTEM_USER);
        vi.spyOn(ContactPreferenceEngine.Instance, 'Config').mockResolvedValue(undefined);
        const setConsentSpy = vi.spyOn(ContactPreferenceEngine.Instance, 'SetConsent').mockResolvedValue({ Success: true, StatusChanged: true });
        const optOutSpy = vi.spyOn(ContactPreferenceEngine.Instance, 'OptOutByValue').mockResolvedValue({ Matched: 0, MatchedIDs: [], Changed: 0, Errors: [] });

        const bridge = new BizAppsCommonConsentBridge();

        // 1a. EvaluateExternalConsent with PreferenceID set -> Opted Out when Common has Opted Out
        const evalTopicOptOut = await bridge.EvaluateExternalConsent(
            {
                Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                EntityName: 'MJ_BizApps_Common: People',
                ChannelID: EMAIL_CHANNEL_ID,
                SenderID: SENDER_ORG_A_ID,
                PreferenceID: PREF_MARKETING_ID,
                MessageClass: 'Marketing',
                Now: new Date('2026-12-22T12:00:00Z'),
                Provider: providerOptOut,
            },
            ACTING_USER,
        );
        expect(evalTopicOptOut.State).toBe('Opted Out');
        expect(evalTopicOptOut.ConsentAt).toEqual(optOutAt);

        // 1b. EvaluateExternalConsent with PreferenceID set -> Unknown (NEVER Opted In) even when every method is Opted In
        const providerOptIn = makeMockProvider({
            methods: [{ ID: METHOD_1_ID, PersonID: PERSON_ID, Value: 'work@example.test', ContactTypeID: EMAIL_WORK_TYPE_ID }],
            consents: [
                { ID: CONSENT_1_ID, ContactMethodID: METHOD_1_ID, ConsentPurposeID: MARKETING_PURPOSE_ID, RequestingOrganizationID: ORG_A_ID, ConsentStatus: 'Opted In' },
            ],
            histories: [{ ContactMethodConsentID: CONSENT_1_ID, ConsentStatusAt: new Date('2026-12-21T00:00:00Z') }],
        });
        const evalTopicOptIn = await bridge.EvaluateExternalConsent(
            {
                Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                EntityName: 'MJ_BizApps_Common: People',
                ChannelID: EMAIL_CHANNEL_ID,
                SenderID: SENDER_ORG_A_ID,
                PreferenceID: PREF_MARKETING_ID,
                MessageClass: 'Marketing',
                Now: new Date('2026-12-22T12:00:00Z'),
                Provider: providerOptIn,
            },
            ACTING_USER,
        );
        expect(evalTopicOptIn).toEqual({ State: 'Unknown' });

        // 1c. Narrow Not Specified row at (Marketing, Org A) does not hide wider Opted Out rows; takes max(ConsentStatusAt) across both intermediate Opted Out rungs
        const tEarlier = new Date('2026-12-19T00:00:00Z');
        const tLater = new Date('2026-12-21T12:00:00Z');
        const CONSENT_3_ID = '50000003-3333-4333-8333-333333333333';
        const providerNarrowUnspecified = makeMockProvider({
            methods: [{ ID: METHOD_1_ID, PersonID: PERSON_ID, Value: 'work@example.test', ContactTypeID: EMAIL_WORK_TYPE_ID }],
            consents: [
                { ID: CONSENT_1_ID, ContactMethodID: METHOD_1_ID, ConsentPurposeID: MARKETING_PURPOSE_ID, RequestingOrganizationID: ORG_A_ID, ConsentStatus: 'Not Specified' },
                { ID: CONSENT_2_ID, ContactMethodID: METHOD_1_ID, ConsentPurposeID: MARKETING_PURPOSE_ID, RequestingOrganizationID: null, ConsentStatus: 'Opted Out' },
                { ID: CONSENT_3_ID, ContactMethodID: METHOD_1_ID, ConsentPurposeID: null, RequestingOrganizationID: ORG_A_ID, ConsentStatus: 'Opted Out' },
            ],
            histories: [
                { ContactMethodConsentID: CONSENT_1_ID, ConsentStatusAt: new Date('2026-12-22T00:00:00Z') },
                { ContactMethodConsentID: CONSENT_2_ID, ConsentStatusAt: tEarlier },
                { ContactMethodConsentID: CONSENT_3_ID, ConsentStatusAt: tLater },
            ],
        });
        const evalLookPast = await bridge.EvaluateExternalConsent(
            {
                Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                EntityName: 'MJ_BizApps_Common: People',
                ChannelID: EMAIL_CHANNEL_ID,
                SenderID: SENDER_ORG_A_ID,
                PreferenceID: PREF_MARKETING_ID,
                MessageClass: 'Marketing',
                Now: new Date('2026-12-22T12:00:00Z'),
                Provider: providerNarrowUnspecified,
            },
            ACTING_USER,
        );
        expect(evalLookPast.State).toBe('Opted Out');
        expect(evalLookPast.ConsentAt).toEqual(tLater);

        // 2. OnConsentChanged Opted In with PreferenceID set -> writes nothing
        await bridge.OnConsentChanged(
            {
                Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                EntityName: 'MJ_BizApps_Common: People',
                PreferenceID: PREF_MARKETING_ID,
                SenderID: SENDER_ORG_A_ID,
                ChannelID: EMAIL_CHANNEL_ID,
                CommunicationLogID: COMM_LOG_ID,
                State: 'Opted In',
                ConsentAt: new Date('2026-12-22T12:00:00Z'),
                Source: 'Preference Center',
            },
            ACTING_USER,
        );

        // 3. OnConsentChanged Opted Out with PreferenceID set -> writes nothing (does not widen topic opt-out to global/class)
        await bridge.OnConsentChanged(
            {
                Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                EntityName: 'MJ_BizApps_Common: People',
                PreferenceID: 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
                SenderID: SENDER_ORG_A_ID,
                ChannelID: EMAIL_CHANNEL_ID,
                CommunicationLogID: COMM_LOG_ID,
                State: 'Opted Out',
                ConsentAt: new Date('2026-12-22T12:00:00Z'),
                Source: 'One-Click Header',
            },
            SYSTEM_USER,
        );

        expect(setConsentSpy).not.toHaveBeenCalled();
        expect(optOutSpy).not.toHaveBeenCalled();
        expect(providerOptOut.recordedCalls.some((c) => c.entityName === 'MJ: Communication Preferences')).toBe(false);
    });

    it('reads catalogs and sender as contextUser while reading CommunicationLog as System user and passing RecordedByUserID', async () => {
        const recordedCalls: Array<{ entity: string; userID?: string }> = [];
        const baseProvider = makeMockProvider({
            methods: [{ ID: METHOD_1_ID, PersonID: PERSON_ID, Value: 'work@example.test', ContactTypeID: EMAIL_WORK_TYPE_ID }],
            commLogs: [{ ID: COMM_LOG_ID, RecipientAddress: 'work@example.test' }],
        });
        const origRunView = baseProvider.RunView.bind(baseProvider);
        const origRunViews = baseProvider.RunViews.bind(baseProvider);
        baseProvider.RunView = (async <T = Record<string, unknown>>(params: RunViewParams, user?: UserInfo): Promise<RunViewResult<T>> => {
            recordedCalls.push({ entity: params.EntityName ?? '', userID: user?.ID });
            return (await origRunView(params, user)) as RunViewResult<T>;
        }) as IRunViewProvider['RunView'];
        baseProvider.RunViews = (async <T = Record<string, unknown>>(paramsList: RunViewParams[], user?: UserInfo): Promise<RunViewResult<T>[]> => {
            for (const p of paramsList) {
                recordedCalls.push({ entity: p.EntityName ?? '', userID: user?.ID });
            }
            return (await origRunViews(paramsList, user)) as RunViewResult<T>[];
        }) as IRunViewProvider['RunViews'];

        Metadata.Provider = baseProvider;
        vi.spyOn(WellKnownUserSource.Instance, 'GetSystemUser').mockResolvedValue(SYSTEM_USER);
        vi.spyOn(ContactPreferenceEngine.Instance, 'Config').mockResolvedValue(undefined);
        const setConsentSpy = vi.spyOn(ContactPreferenceEngine.Instance, 'SetConsent').mockResolvedValue({ Success: true, StatusChanged: true });

        const bridge = new BizAppsCommonConsentBridge();
        await bridge.OnConsentChanged(
            {
                Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                EntityName: 'MJ_BizApps_Common: People',
                SenderID: SENDER_ORG_A_ID,
                ChannelID: EMAIL_CHANNEL_ID,
                CommunicationLogID: COMM_LOG_ID,
                State: 'Opted In',
                ConsentAt: new Date('2026-12-22T12:00:00Z'),
                Source: 'Preference Center',
            },
            ACTING_USER,
        );

        const byEntity = new Map(recordedCalls.map((c) => [c.entity, c.userID]));
        expect(byEntity.get('MJ_BizApps_Common: Contact Types')).toBe(ACTING_USER.ID);
        expect(byEntity.get('MJ_BizApps_Common: Consent Purposes')).toBe(ACTING_USER.ID);
        expect(byEntity.get('MJ: Communication Senders')).toBe(ACTING_USER.ID);
        expect(byEntity.get('MJ: Communication Logs')).toBe(SYSTEM_USER.ID);
        expect(setConsentSpy).toHaveBeenCalledTimes(1);
        expect(setConsentSpy.mock.calls[0][0].RecordedByUserID).toBe(ACTING_USER.ID);
        expect(setConsentSpy.mock.calls[0][1]).toBe(SYSTEM_USER);
    });

    it('skips Opted In without widening when SenderID is unmapped, deleted, or unreadable', async () => {
        const provider = makeMockProvider({
            methods: [{ ID: METHOD_1_ID, PersonID: PERSON_ID, Value: 'work@example.test', ContactTypeID: EMAIL_WORK_TYPE_ID }],
            commLogs: [{ ID: COMM_LOG_ID, RecipientAddress: 'work@example.test' }],
        });
        Metadata.Provider = provider;
        vi.spyOn(WellKnownUserSource.Instance, 'GetSystemUser').mockResolvedValue(SYSTEM_USER);
        vi.spyOn(ContactPreferenceEngine.Instance, 'Config').mockResolvedValue(undefined);
        const setConsentSpy = vi.spyOn(ContactPreferenceEngine.Instance, 'SetConsent').mockResolvedValue({ Success: true, StatusChanged: true });
        const bridge = new BizAppsCommonConsentBridge();

        // 1. Unmapped sender type (e.g., MJ: Users)
        await bridge.OnConsentChanged(
            {
                Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                EntityName: 'MJ_BizApps_Common: People',
                SenderID: SENDER_UNMAPPED_ID,
                ChannelID: EMAIL_CHANNEL_ID,
                CommunicationLogID: COMM_LOG_ID,
                State: 'Opted In',
                ConsentAt: new Date('2026-12-22T12:00:00Z'),
                Source: 'Preference Center',
            },
            ACTING_USER,
        );

        // 2. Deleted / caller-unreadable SenderID (returns 0 sender rows)
        await bridge.OnConsentChanged(
            {
                Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                EntityName: 'MJ_BizApps_Common: People',
                SenderID: 'ffff9999-9999-4999-8999-999999999999',
                ChannelID: EMAIL_CHANNEL_ID,
                CommunicationLogID: COMM_LOG_ID,
                State: 'Opted In',
                ConsentAt: new Date('2026-12-22T12:00:00Z'),
                Source: 'Preference Center',
            },
            ACTING_USER,
        );

        expect(setConsentSpy).not.toHaveBeenCalled();
    });

    it('skips writing time-limited Opted In (ExpiresAt != null) and records OptInMethod + ExpiresAt in ConsentDetails when permanent', async () => {
        const provider = makeMockProvider({
            methods: [{ ID: METHOD_1_ID, PersonID: PERSON_ID, Value: 'work@example.test', ContactTypeID: EMAIL_WORK_TYPE_ID }],
            commLogs: [{ ID: COMM_LOG_ID, RecipientAddress: 'work@example.test' }],
        });
        Metadata.Provider = provider;
        vi.spyOn(WellKnownUserSource.Instance, 'GetSystemUser').mockResolvedValue(SYSTEM_USER);
        vi.spyOn(ContactPreferenceEngine.Instance, 'Config').mockResolvedValue(undefined);
        const setConsentSpy = vi.spyOn(ContactPreferenceEngine.Instance, 'SetConsent').mockResolvedValue({ Success: true, StatusChanged: true });
        const bridge = new BizAppsCommonConsentBridge();

        await bridge.OnConsentChanged(
            {
                Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                EntityName: 'MJ_BizApps_Common: People',
                SenderID: SENDER_ORG_A_ID,
                ChannelID: EMAIL_CHANNEL_ID,
                CommunicationLogID: COMM_LOG_ID,
                State: 'Opted In',
                ConsentAt: new Date('2026-12-22T12:00:00Z'),
                ExpiresAt: new Date('2027-06-22T12:00:00Z'),
                OptInMethod: 'Single',
                Source: 'Signup Form',
            },
            SYSTEM_USER,
        );
        expect(setConsentSpy).not.toHaveBeenCalled();

        await bridge.OnConsentChanged(
            {
                Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                EntityName: 'MJ_BizApps_Common: People',
                SenderID: SENDER_ORG_A_ID,
                ChannelID: EMAIL_CHANNEL_ID,
                CommunicationLogID: COMM_LOG_ID,
                State: 'Opted In',
                ConsentAt: new Date('2026-12-22T12:00:00Z'),
                OptInMethod: 'Double',
                Source: 'Preference Center',
            },
            SYSTEM_USER,
        );
        expect(setConsentSpy).toHaveBeenCalledTimes(1);
        expect(setConsentSpy.mock.calls[0][0].RecordedByUserID).toBeNull();
        expect(JSON.parse(setConsentSpy.mock.calls[0][0].Details as string)).toMatchObject({
            OptInMethod: 'Double',
            ExpiresAt: null,
            CoreSource: 'Preference Center',
        });
    });

    it('classifies every MJ ConsentSource exhaustively and throws on missing or non-UUID RecordID', async () => {
        expect(IsPublicConsentSource('One-Click Header')).toBe(true);
        expect(IsPublicConsentSource('Provider Webhook')).toBe(true);
        expect(IsPublicConsentSource('Preference Center')).toBe(true);
        expect(IsPublicConsentSource('Signup Form')).toBe(true);
        expect(IsPublicConsentSource('Policy')).toBe(true);
        expect(IsPublicConsentSource('System')).toBe(true);
        expect(IsPublicConsentSource('Admin')).toBe(false);
        expect(IsPublicConsentSource('API')).toBe(false);
        expect(IsPublicConsentSource('Import')).toBe(false);

        const provider = makeMockProvider({});
        Metadata.Provider = provider;
        const bridge = new BizAppsCommonConsentBridge();
        await expect(
            bridge.OnConsentChanged(
                {
                    Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: 'not-a-uuid' },
                    EntityName: 'MJ_BizApps_Common: People',
                    State: 'Opted Out',
                    ConsentAt: new Date('2026-12-22T12:00:00Z'),
                    Source: 'One-Click Header',
                },
                SYSTEM_USER,
            ),
        ).rejects.toThrow(/invalid or missing RecordID/);
    });

    describe('Unmocked OnConsentChanged end-to-end against real ContactPreferenceEngine', () => {
        beforeEach(() => {
            // BaseEngine.SetProvider is first-wins on the process singleton; reset between isolated in-memory providers.
            Reflect.set(ContactPreferenceEngine.Instance, '_provider', null);
            Reflect.set(ContactPreferenceEngine.Instance, '_loaded', false);
        });

        interface StoredConsent {
            ID: string;
            ContactMethodID: string;
            ConsentPurposeID: string | null;
            RequestingOrganizationID: string | null;
            ConsentStatus: 'Opted In' | 'Opted Out' | 'Not Specified';
            history: Array<{
                ContactMethodConsentID: string;
                NewConsentStatus: string;
                ConsentStatusAt: Date;
                RecordedByUserID: string | null;
                ConsentDetails: string | null;
            }>;
        }

        function makeFullInMemoryProvider(opts: {
            methods: Array<{ ID: string; PersonID?: string; OrganizationID?: string; Value: string; ContactTypeID: string }>;
            commLogs: Array<{ ID: string; RecipientAddress: string }>;
            initialConsents?: StoredConsent[];
            caseSensitiveValueEquals?: boolean;
            failFirstConsentSaveWith?: string;
            injectRaceConsentOnFirstSave?: StoredConsent;
        }) {
            const consents: StoredConsent[] = (opts.initialConsents ?? []).map((c) => ({
                ...c,
                history: [...c.history],
            }));
            let seq = 1;
            let consentSaveAttempts = 0;
            let txBegins = 0;
            let txCommits = 0;

            const contactTypes = [
                { ID: EMAIL_WORK_TYPE_ID, Name: 'Work Email', IsActive: true, CommunicationBaseMessageTypeID: EMAIL_CHANNEL_ID },
                { ID: EMAIL_PERSONAL_TYPE_ID, Name: 'Personal Email', IsActive: true, CommunicationBaseMessageTypeID: EMAIL_CHANNEL_ID },
                { ID: SMS_TYPE_ID, Name: 'Mobile', IsActive: true, CommunicationBaseMessageTypeID: SMS_CHANNEL_ID },
            ];
            const messageTypes = [
                { ID: EMAIL_CHANNEL_ID, Type: 'Email' },
                { ID: SMS_CHANNEL_ID, Type: 'SMS' },
            ];
            const purposes = [
                { ID: MARKETING_PURPOSE_ID, Name: 'Marketing', IsActive: true, Sequence: 1 },
                { ID: TRANSACTIONAL_PURPOSE_ID, Name: 'Transactional', IsActive: true, Sequence: 2 },
            ];
            const senders = [
                { ID: SENDER_ORG_A_ID, CommunicationSenderTypeID: SENDER_TYPE_ORG_ID, RecordID: ORG_A_ID },
                { ID: SENDER_ORG_B_ID, CommunicationSenderTypeID: SENDER_TYPE_ORG_ID, RecordID: ORG_B_ID },
                { ID: SENDER_UNMAPPED_ID, CommunicationSenderTypeID: SENDER_TYPE_OTHER_ID, RecordID: '77777777-7777-4777-8777-777777777777' },
            ];
            const senderTypes = [
                { ID: SENDER_TYPE_ORG_ID, EntityID: ORGS_ENTITY_ID },
                { ID: SENDER_TYPE_OTHER_ID, EntityID: OTHER_ENTITY_ID },
            ];
            const preferences = [{ ID: PREF_MARKETING_ID, MessageClass: 'Marketing' }];

            const wrapConsent = (rec: StoredConsent, isNew: boolean) => {
                const pendingHistory: StoredConsent['history'] = [];
                const entity = {
                    get ID() { return rec.ID; },
                    get ContactMethodID() { return rec.ContactMethodID; },
                    set ContactMethodID(v: string) { rec.ContactMethodID = v; },
                    get ConsentPurposeID() { return rec.ConsentPurposeID; },
                    set ConsentPurposeID(v: string | null) { rec.ConsentPurposeID = v; },
                    get RequestingOrganizationID() { return rec.RequestingOrganizationID; },
                    set RequestingOrganizationID(v: string | null) { rec.RequestingOrganizationID = v; },
                    get ConsentStatus() { return rec.ConsentStatus; },
                    set ConsentStatus(v: 'Opted In' | 'Opted Out' | 'Not Specified') { rec.ConsentStatus = v; },
                    History: { Load: vi.fn(async () => true) },
                    NewRecord: vi.fn(() => undefined),
                    IsLatestChange: vi.fn((at: Date) => {
                        if (rec.history.length === 0) return true;
                        const maxMs = Math.max(...rec.history.map((h) => h.ConsentStatusAt.getTime()));
                        return at.getTime() >= maxMs;
                    }),
                    RecordConsentChange: vi.fn(async (_source: string | null, at: Date, details: string | null) => {
                        const row = {
                            ContactMethodConsentID: rec.ID,
                            NewConsentStatus: rec.ConsentStatus,
                            ConsentStatusAt: at,
                            RecordedByUserID: SYSTEM_USER.ID as string | null,
                            ConsentDetails: details,
                        };
                        pendingHistory.push(row);
                        return row;
                    }),
                    LatestResult: undefined as { CompleteMessage?: string } | undefined,
                    Save: vi.fn(async () => {
                        consentSaveAttempts++;
                        if (consentSaveAttempts === 1 && opts.failFirstConsentSaveWith) {
                            if (opts.injectRaceConsentOnFirstSave) {
                                consents.push({
                                    ...opts.injectRaceConsentOnFirstSave,
                                    history: [...opts.injectRaceConsentOnFirstSave.history],
                                });
                            }
                            entity.LatestResult = { CompleteMessage: opts.failFirstConsentSaveWith };
                            return false;
                        }
                        if (isNew) {
                            consents.push(rec);
                            isNew = false;
                        }
                        rec.history.push(...pendingHistory);
                        pendingHistory.length = 0;
                        return true;
                    }),
                };
                return entity;
            };

            const extractQuoted = (clause: string): string[] => {
                const vals: string[] = [];
                const re = /'([^']*)'/g;
                let m: RegExpExecArray | null;
                while ((m = re.exec(clause)) !== null) {
                    vals.push(m[1].toLowerCase());
                }
                return vals;
            };

            const runOne = (params: RunViewParams): RunViewResult<Record<string, unknown>> => {
                const filter = typeof params.ExtraFilter === 'string' ? params.ExtraFilter : '';
                const lower = filter.toLowerCase();
                switch (params.EntityName) {
                    case 'MJ: Communication Base Message Types':
                        return { Success: true, Results: messageTypes } as unknown as RunViewResult<Record<string, unknown>>;
                    case 'MJ_BizApps_Common: Contact Types':
                        return { Success: true, Results: contactTypes } as unknown as RunViewResult<Record<string, unknown>>;
                    case 'MJ_BizApps_Common: Consent Purposes':
                        return { Success: true, Results: purposes } as unknown as RunViewResult<Record<string, unknown>>;
                    case 'MJ: Communication Senders':
                        return {
                            Success: true,
                            Results: senders.filter((s) => lower.includes(s.ID.toLowerCase())),
                        } as unknown as RunViewResult<Record<string, unknown>>;
                    case 'MJ: Communication Sender Types':
                        return {
                            Success: true,
                            Results: senderTypes.filter((st) => lower.includes(st.ID.toLowerCase())),
                        } as unknown as RunViewResult<Record<string, unknown>>;
                    case 'MJ: Communication Preferences':
                        return {
                            Success: true,
                            Results: preferences.filter((p) => lower.includes(p.ID.toLowerCase())),
                        } as unknown as RunViewResult<Record<string, unknown>>;
                    case 'MJ: Communication Logs':
                        return {
                            Success: true,
                            Results: opts.commLogs.filter((l) => lower.includes(l.ID.toLowerCase())),
                        } as unknown as RunViewResult<Record<string, unknown>>;
                    case 'MJ_BizApps_Common: Contact Methods': {
                        let out = [...opts.methods];
                        const valueEq = filter.match(/Value\s*=\s*'([^']*)'/i);
                        if (valueEq) {
                            const want = valueEq[1];
                            out = out.filter((m) =>
                                opts.caseSensitiveValueEquals
                                    ? m.Value === want
                                    : m.Value.toLowerCase() === want.toLowerCase(),
                            );
                        }
                        const personEq = filter.match(/PersonID\s*=\s*'([^']+)'/i);
                        if (personEq) {
                            out = out.filter((m) => (m.PersonID ?? '').toLowerCase() === personEq[1].toLowerCase());
                        }
                        const orgEq = filter.match(/OrganizationID\s*=\s*'([^']+)'/i);
                        if (orgEq) {
                            out = out.filter((m) => (m.OrganizationID ?? '').toLowerCase() === orgEq[1].toLowerCase());
                        }
                        const typeIn = filter.match(/ContactTypeID\s+IN\s*\(([^)]+)\)/i);
                        if (typeIn) {
                            const allowed = new Set(extractQuoted(typeIn[1]));
                            out = out.filter((m) => allowed.has(m.ContactTypeID.toLowerCase()));
                        }
                        return { Success: true, Results: out } as unknown as RunViewResult<Record<string, unknown>>;
                    }
                    case 'MJ_BizApps_Common: Contact Method Consents': {
                        let out = consents.filter((rec) => {
                            const cmIn = filter.match(/ContactMethodID\s+IN\s*\(([^)]+)\)/i);
                            if (cmIn && !new Set(extractQuoted(cmIn[1])).has(rec.ContactMethodID.toLowerCase())) {
                                return false;
                            }
                            const cmEq = filter.match(/ContactMethodID\s*=\s*'([^']+)'/i);
                            if (cmEq && rec.ContactMethodID.toLowerCase() !== cmEq[1].toLowerCase()) {
                                return false;
                            }
                            if (/ConsentStatus\s*=\s*'Opted In'/i.test(filter) && rec.ConsentStatus !== 'Opted In') {
                                return false;
                            }
                            if (/\(ConsentPurposeID IS NOT NULL OR RequestingOrganizationID IS NOT NULL\)/i.test(filter)) {
                                if (rec.ConsentPurposeID === null && rec.RequestingOrganizationID === null) return false;
                            } else {
                                const purpOrNull = filter.match(/ConsentPurposeID\s*=\s*'([^']+)'\s+OR\s+ConsentPurposeID IS NULL/i);
                                if (purpOrNull) {
                                    if (rec.ConsentPurposeID !== null && rec.ConsentPurposeID.toLowerCase() !== purpOrNull[1].toLowerCase()) {
                                        return false;
                                    }
                                } else {
                                    if (/ConsentPurposeID IS NOT NULL/i.test(filter) && rec.ConsentPurposeID === null) return false;
                                    if (/ConsentPurposeID IS NULL/i.test(filter) && rec.ConsentPurposeID !== null) return false;
                                    const purpEq = filter.match(/ConsentPurposeID\s*=\s*'([^']+)'/i);
                                    if (purpEq && (rec.ConsentPurposeID ?? '').toLowerCase() !== purpEq[1].toLowerCase()) return false;
                                }
                                if (/RequestingOrganizationID IS NOT NULL/i.test(filter) && rec.RequestingOrganizationID === null) return false;
                                if (/RequestingOrganizationID IS NULL/i.test(filter) && rec.RequestingOrganizationID !== null) return false;
                                const orgEq = filter.match(/RequestingOrganizationID\s*=\s*'([^']+)'/i);
                                if (orgEq && (rec.RequestingOrganizationID ?? '').toLowerCase() !== orgEq[1].toLowerCase()) return false;
                            }
                            return true;
                        });
                        if (params.ResultType === 'entity_object') {
                            return {
                                Success: true,
                                Results: out.map((c) => wrapConsent(c, false)),
                            } as unknown as RunViewResult<Record<string, unknown>>;
                        }
                        return {
                            Success: true,
                            Results: out.map((c) => ({
                                ID: c.ID,
                                ContactMethodID: c.ContactMethodID,
                                ConsentPurposeID: c.ConsentPurposeID,
                                RequestingOrganizationID: c.RequestingOrganizationID,
                                ConsentStatus: c.ConsentStatus,
                            })),
                        } as unknown as RunViewResult<Record<string, unknown>>;
                    }
                    case 'MJ_BizApps_Common: Organizations':
                        return {
                            Success: true,
                            Results: [{ ID: ORG_A_ID }, { ID: ORG_B_ID }].filter((o) =>
                                filter.toLowerCase().includes(o.ID.toLowerCase()),
                            ),
                        } as unknown as RunViewResult<Record<string, unknown>>;
                    case 'MJ_BizApps_Common: Contact Method Consent Histories': {
                        const allHist = consents.flatMap((c) => c.history);
                        const inMatch = filter.match(/ContactMethodConsentID\s+IN\s*\(([^)]+)\)/i);
                        const onlyOptOut = /NewConsentStatus='Opted Out'/i.test(filter);
                        const byId = inMatch
                            ? allHist.filter((h) => new Set(extractQuoted(inMatch[1])).has(h.ContactMethodConsentID.toLowerCase()))
                            : allHist;
                        const filtered = onlyOptOut ? byId.filter((h) => h.NewConsentStatus === 'Opted Out') : byId;
                        return { Success: true, Results: filtered } as unknown as RunViewResult<Record<string, unknown>>;
                    }
                    default:
                        return { Success: true, Results: [] } as unknown as RunViewResult<Record<string, unknown>>;
                }
            };

            const allowAllPerms = () => ({ CanRead: true, CanCreate: true, CanUpdate: true, CanDelete: true });
            const entities = [
                { ID: PEOPLE_ENTITY_ID, Name: 'MJ_BizApps_Common: People', GetUserPermisions: allowAllPerms },
                { ID: ORGS_ENTITY_ID, Name: 'MJ_BizApps_Common: Organizations', GetUserPermisions: allowAllPerms },
                { ID: COMPANIES_ENTITY_ID, Name: 'MJ: Companies', GetUserPermisions: allowAllPerms },
                { ID: OTHER_ENTITY_ID, Name: 'MJ: Users', GetUserPermisions: allowAllPerms },
                { ID: '88881111-1111-4111-8111-111111111111', Name: 'MJ: Communication Base Message Types', GetUserPermisions: allowAllPerms },
                { ID: '88882222-2222-4222-8222-222222222222', Name: 'MJ_BizApps_Common: Contact Types', GetUserPermisions: allowAllPerms },
                { ID: '88883333-3333-4333-8333-333333333333', Name: 'MJ_BizApps_Common: Consent Purposes', GetUserPermisions: allowAllPerms },
            ];
            const makeProviderInstance = () => ({
                Entities: entities,
                EntityByName: (name: string) => entities.find((e) => e.Name.toLowerCase() === name.toLowerCase()) ?? null,
                RunView: vi.fn(async (params: RunViewParams) => runOne(params)),
                RunViews: vi.fn(async (list: RunViewParams[]) => list.map((p) => runOne(p))),
                GetEntityObject: vi.fn(async () => {
                    const fresh: StoredConsent = {
                        ID: `20000000-0000-4000-8000-${String(seq++).padStart(12, '0')}`,
                        ContactMethodID: '',
                        ConsentPurposeID: null,
                        RequestingOrganizationID: null,
                        ConsentStatus: 'Not Specified',
                        history: [],
                    };
                    return wrapConsent(fresh, true);
                }),
                SupportsEntityTransactions: true,
                PlatformKey: 'sqlserver',
                ExecuteSQL: vi.fn(async (_query: string, params: unknown[] = []) => [{ ID: params[0] ?? 'locked' }]),
                BeginEntityTransaction: vi.fn(async () => {
                    txBegins++;
                    return {
                        Commit: vi.fn(async () => { txCommits++; }),
                        Rollback: vi.fn(async () => undefined),
                    };
                }),
                CreateIndependentInstance: vi.fn(async () => makeProviderInstance()),
                ReleaseIndependentInstance: vi.fn(async () => undefined),
            });
            const provider = makeProviderInstance();

            return {
                provider: provider as unknown as IMetadataProvider & IRunViewProvider,
                consents,
                txStats: () => ({ txBegins, txCommits }),
            };
        }

        it('unmocked: wide (null, Org A) opt-out closes older narrower (Marketing, Org A) Opted In and later narrower Opted In wins again', async () => {
            const t1 = new Date('2026-12-10T00:00:00Z');
            const t2 = new Date('2026-12-20T00:00:00Z');
            const t3 = new Date('2026-12-25T00:00:00Z');
            const { provider, consents, txStats } = makeFullInMemoryProvider({
                methods: [{ ID: METHOD_1_ID, PersonID: PERSON_ID, Value: 'alice@example.test', ContactTypeID: EMAIL_WORK_TYPE_ID }],
                commLogs: [{ ID: COMM_LOG_ID, RecipientAddress: NormalizeEndpointAddress('alice@example.test', 'Email')!.NormalizedValue }],
                initialConsents: [
                    {
                        ID: CONSENT_1_ID,
                        ContactMethodID: METHOD_1_ID,
                        ConsentPurposeID: MARKETING_PURPOSE_ID,
                        RequestingOrganizationID: ORG_A_ID,
                        ConsentStatus: 'Opted In',
                        history: [
                            {
                                ContactMethodConsentID: CONSENT_1_ID,
                                NewConsentStatus: 'Opted In',
                                ConsentStatusAt: t1,
                                RecordedByUserID: null,
                                ConsentDetails: null,
                            },
                        ],
                    },
                ],
            });
            Metadata.Provider = provider;
            vi.spyOn(WellKnownUserSource.Instance, 'GetSystemUser').mockResolvedValue(SYSTEM_USER);
            await ContactPreferenceEngine.Instance.Config(true, ACTING_USER, provider);

            const bridge = new BizAppsCommonConsentBridge();
            // Wide unsubscribe-all for Org A (PreferenceID omitted -> Purpose = null)
            await bridge.OnConsentChanged(
                {
                    Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                    EntityName: 'MJ_BizApps_Common: People',
                    SenderID: SENDER_ORG_A_ID,
                    ChannelID: EMAIL_CHANNEL_ID,
                    CommunicationLogID: COMM_LOG_ID,
                    State: 'Opted Out',
                    ConsentAt: t2,
                    Source: 'One-Click Header',
                },
                SYSTEM_USER,
            );

            expect(txStats()).toEqual({ txBegins: 1, txCommits: 1 });
            expect(consents.find((c) => c.ID === CONSENT_1_ID)?.ConsentStatus).toBe('Opted Out');

            const evalAfterWide = await bridge.EvaluateExternalConsent(
                {
                    Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                    EntityName: 'MJ_BizApps_Common: People',
                    SenderID: SENDER_ORG_A_ID,
                    ChannelID: EMAIL_CHANNEL_ID,
                    MessageClass: 'Marketing',
                    Now: t2,
                    Provider: provider,
                },
                ACTING_USER,
            );
            expect(evalAfterWide.State).toBe('Opted Out');

            // Later Opted In at t3 > t2 for Org A (PreferenceID omitted -> general for Org A) wins again
            await bridge.OnConsentChanged(
                {
                    Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                    EntityName: 'MJ_BizApps_Common: People',
                    SenderID: SENDER_ORG_A_ID,
                    ChannelID: EMAIL_CHANNEL_ID,
                    CommunicationLogID: COMM_LOG_ID,
                    State: 'Opted In',
                    ConsentAt: t3,
                    Source: 'Preference Center',
                },
                SYSTEM_USER,
            );
            // Re-opt-in on Org A general + explicit Marketing Org A opt-in via ContactPreferenceEngine
            await ContactPreferenceEngine.Instance.SetConsent(
                {
                    ContactMethodID: METHOD_1_ID,
                    Purpose: 'Marketing',
                    RequestingOrganizationID: ORG_A_ID,
                    Status: 'Opted In',
                    Source: 'Web Form',
                    At: t3,
                    Provider: provider,
                },
                SYSTEM_USER,
            );
            const evalAfterReOptIn = await bridge.EvaluateExternalConsent(
                {
                    Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                    EntityName: 'MJ_BizApps_Common: People',
                    SenderID: SENDER_ORG_A_ID,
                    ChannelID: EMAIL_CHANNEL_ID,
                    MessageClass: 'Marketing',
                    Now: t3,
                    Provider: provider,
                },
                ACTING_USER,
            );
            expect(evalAfterReOptIn.State).toBe('Opted In');
        });

        it('unmocked (PostgreSQL case-sensitive): Person A (John@X.org) + Person B (john@x.org) BOTH end up Opted Out via MJ NormalizeEndpointAddress', async () => {
            const PERSON_B_ID = 'dddd2222-2222-4222-8222-222222222222';
            const normalizedEmail = NormalizeEndpointAddress('John@X.org', 'Email')!.NormalizedValue;
            expect(normalizedEmail).toBe('john@x.org');

            const { provider, consents } = makeFullInMemoryProvider({
                caseSensitiveValueEquals: true,
                methods: [
                    { ID: METHOD_1_ID, PersonID: PERSON_ID, Value: 'John@X.org', ContactTypeID: EMAIL_WORK_TYPE_ID },
                    { ID: METHOD_2_ID, PersonID: PERSON_B_ID, Value: 'john@x.org', ContactTypeID: EMAIL_WORK_TYPE_ID },
                ],
                commLogs: [{ ID: COMM_LOG_ID, RecipientAddress: normalizedEmail }],
            });
            Metadata.Provider = provider;
            vi.spyOn(WellKnownUserSource.Instance, 'GetSystemUser').mockResolvedValue(SYSTEM_USER);
            await ContactPreferenceEngine.Instance.Config(true, ACTING_USER, provider);

            const bridge = new BizAppsCommonConsentBridge();
            await bridge.OnConsentChanged(
                {
                    Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                    EntityName: 'MJ_BizApps_Common: People',
                    SenderID: SENDER_ORG_A_ID,
                    ChannelID: EMAIL_CHANNEL_ID,
                    CommunicationLogID: COMM_LOG_ID,
                    State: 'Opted Out',
                    ConsentAt: new Date('2026-12-22T12:00:00Z'),
                    Source: 'One-Click Header',
                },
                SYSTEM_USER,
            );

            // Both Person A (mixed case) and Person B (lowercase) are Opted Out
            expect(consents.find((c) => c.ContactMethodID === METHOD_1_ID)?.ConsentStatus).toBe('Opted Out');
            expect(consents.find((c) => c.ContactMethodID === METHOD_2_ID)?.ConsentStatus).toBe('Opted Out');
            // Public One-Click Header under SYSTEM_USER -> RecordedByUserID = null
            expect(consents.find((c) => c.ContactMethodID === METHOD_1_ID)?.history[0]?.RecordedByUserID).toBeNull();
        });

        it('unmocked (Phone punctuation): (555) 123-4567 matches MJ NormalizeEndpointAddress digits on both Opted Out and Opted In', async () => {
            const normalizedPhone = NormalizeEndpointAddress('(555) 123-4567', 'SMS')!.NormalizedValue;
            expect(normalizedPhone).toBe('5551234567');

            const { provider, consents } = makeFullInMemoryProvider({
                caseSensitiveValueEquals: true,
                methods: [
                    { ID: METHOD_1_ID, PersonID: PERSON_ID, Value: '(555) 123-4567', ContactTypeID: SMS_TYPE_ID },
                    { ID: METHOD_2_ID, PersonID: PERSON_ID, Value: '(555) 999-8888', ContactTypeID: SMS_TYPE_ID },
                ],
                commLogs: [{ ID: COMM_LOG_ID, RecipientAddress: normalizedPhone }],
            });
            Metadata.Provider = provider;
            vi.spyOn(WellKnownUserSource.Instance, 'GetSystemUser').mockResolvedValue(SYSTEM_USER);
            await ContactPreferenceEngine.Instance.Config(true, ACTING_USER, provider);

            const bridge = new BizAppsCommonConsentBridge();
            const t1 = new Date('2026-12-22T12:00:00Z');
            const t2 = new Date('2026-12-22T13:00:00Z');

            await bridge.OnConsentChanged(
                {
                    Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                    EntityName: 'MJ_BizApps_Common: People',
                    SenderID: SENDER_ORG_A_ID,
                    ChannelID: SMS_CHANNEL_ID,
                    CommunicationLogID: COMM_LOG_ID,
                    State: 'Opted Out',
                    ConsentAt: t1,
                    Source: 'Provider Webhook',
                },
                SYSTEM_USER,
            );
            expect(consents.find((c) => c.ContactMethodID === METHOD_1_ID)?.ConsentStatus).toBe('Opted Out');
            // Unrelated phone METHOD_2_ID was NOT opted out because METHOD_1_ID matched
            expect(consents.find((c) => c.ContactMethodID === METHOD_2_ID)).toBeUndefined();

            // Opted In also matches ONLY formatted (555) 123-4567
            await bridge.OnConsentChanged(
                {
                    Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                    EntityName: 'MJ_BizApps_Common: People',
                    SenderID: SENDER_ORG_A_ID,
                    ChannelID: SMS_CHANNEL_ID,
                    CommunicationLogID: COMM_LOG_ID,
                    State: 'Opted In',
                    ConsentAt: t2,
                    Source: 'Preference Center',
                },
                SYSTEM_USER,
            );
            expect(consents.find((c) => c.ContactMethodID === METHOD_1_ID)?.ConsentStatus).toBe('Opted In');
            expect(consents.find((c) => c.ContactMethodID === METHOD_2_ID)).toBeUndefined();
        });

        it('Concurrency unmocked: Opted Out losing a unique-constraint insert race to Opted In retries and persists Opted Out', async () => {
            const t1 = new Date('2026-12-22T12:00:00Z');
            const t2 = new Date('2026-12-22T12:00:01Z');
            const { provider, consents } = makeFullInMemoryProvider({
                methods: [{ ID: METHOD_1_ID, PersonID: PERSON_ID, Value: 'race@example.test', ContactTypeID: EMAIL_WORK_TYPE_ID }],
                commLogs: [{ ID: COMM_LOG_ID, RecipientAddress: 'race@example.test' }],
                failFirstConsentSaveWith: 'error: duplicate key value violates unique constraint uq_contactmethodconsent_method_purpose_organization (23505)',
                injectRaceConsentOnFirstSave: {
                    ID: CONSENT_1_ID,
                    ContactMethodID: METHOD_1_ID,
                    ConsentPurposeID: null,
                    RequestingOrganizationID: ORG_A_ID,
                    ConsentStatus: 'Opted In',
                    history: [
                        {
                            ContactMethodConsentID: CONSENT_1_ID,
                            NewConsentStatus: 'Opted In',
                            ConsentStatusAt: t1,
                            RecordedByUserID: null,
                            ConsentDetails: null,
                        },
                    ],
                },
            });
            Metadata.Provider = provider;
            vi.spyOn(WellKnownUserSource.Instance, 'GetSystemUser').mockResolvedValue(SYSTEM_USER);
            await ContactPreferenceEngine.Instance.Config(true, ACTING_USER, provider);

            const bridge = new BizAppsCommonConsentBridge();
            await bridge.OnConsentChanged(
                {
                    Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                    EntityName: 'MJ_BizApps_Common: People',
                    SenderID: SENDER_ORG_A_ID,
                    ChannelID: EMAIL_CHANNEL_ID,
                    CommunicationLogID: COMM_LOG_ID,
                    State: 'Opted Out',
                    ConsentAt: t2,
                    Source: 'Admin',
                },
                ACTING_USER,
            );

            expect(consents).toHaveLength(1);
            expect(consents[0].ConsentStatus).toBe('Opted Out');
            expect(consents[0].history).toHaveLength(2);
            expect(consents[0].history[1].RecordedByUserID).toBe(ACTING_USER.ID);
        });

        it('EvaluateExternalConsent returns Opted Out when (Marketing, null) is Opted In and (null, Org A) is Opted Out, and uses the later timestamp when both are Opted Out', async () => {
            const tOlder = new Date('2026-12-10T00:00:00Z');
            const tNewer = new Date('2026-12-20T00:00:00Z');

            // 1. (Marketing, null) Opted In + (null, Org A) Opted Out -> Opted Out
            const p1 = makeMockProvider({
                methods: [{ ID: METHOD_1_ID, PersonID: PERSON_ID, Value: 'a@example.test', ContactTypeID: EMAIL_WORK_TYPE_ID }],
                consents: [
                    { ID: CONSENT_1_ID, ContactMethodID: METHOD_1_ID, ConsentPurposeID: MARKETING_PURPOSE_ID, RequestingOrganizationID: null, ConsentStatus: 'Opted In' },
                    { ID: CONSENT_2_ID, ContactMethodID: METHOD_1_ID, ConsentPurposeID: null, RequestingOrganizationID: ORG_A_ID, ConsentStatus: 'Opted Out' },
                ],
                histories: [
                    { ContactMethodConsentID: CONSENT_1_ID, ConsentStatusAt: tOlder },
                    { ContactMethodConsentID: CONSENT_2_ID, ConsentStatusAt: tNewer },
                ],
            });
            const bridge1 = new BizAppsCommonConsentBridge();
            const res1 = await bridge1.EvaluateExternalConsent(
                {
                    Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                    EntityName: 'MJ_BizApps_Common: People',
                    SenderID: SENDER_ORG_A_ID,
                    ChannelID: EMAIL_CHANNEL_ID,
                    MessageClass: 'Marketing',
                    Now: tNewer,
                    Provider: p1,
                },
                ACTING_USER,
            );
            expect(res1.State).toBe('Opted Out');
            expect(res1.ConsentAt).toEqual(tNewer);

            // 2. Both rung 2 (Marketing, null) and rung 3 (null, Org A) are Opted Out -> takes later timestamp (tNewer)
            const p2 = makeMockProvider({
                methods: [{ ID: METHOD_1_ID, PersonID: PERSON_ID, Value: 'a@example.test', ContactTypeID: EMAIL_WORK_TYPE_ID }],
                consents: [
                    { ID: CONSENT_1_ID, ContactMethodID: METHOD_1_ID, ConsentPurposeID: MARKETING_PURPOSE_ID, RequestingOrganizationID: null, ConsentStatus: 'Opted Out' },
                    { ID: CONSENT_2_ID, ContactMethodID: METHOD_1_ID, ConsentPurposeID: null, RequestingOrganizationID: ORG_A_ID, ConsentStatus: 'Opted Out' },
                ],
                histories: [
                    { ContactMethodConsentID: CONSENT_1_ID, ConsentStatusAt: tOlder },
                    { ContactMethodConsentID: CONSENT_2_ID, ConsentStatusAt: tNewer },
                ],
            });
            const bridge2 = new BizAppsCommonConsentBridge();
            const res2 = await bridge2.EvaluateExternalConsent(
                {
                    Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                    EntityName: 'MJ_BizApps_Common: People',
                    SenderID: SENDER_ORG_A_ID,
                    ChannelID: EMAIL_CHANNEL_ID,
                    MessageClass: 'Marketing',
                    Now: tNewer,
                    Provider: p2,
                },
                ACTING_USER,
            );
            expect(res2.State).toBe('Opted Out');
            expect(res2.ConsentAt).toEqual(tNewer);
        });

        it('when event.ChannelID is omitted on Opted In, resolves channel from CommunicationLog (ProviderMessageType or Endpoint) and skips if unresolved', async () => {
            const PMT_SMS_ID = '70000001-1111-4111-8111-111111111111';
            const ENDPOINT_SMS_ID = '70000002-1111-4111-8111-111111111111';
            const LOG_PMT_ID = '40000002-1111-4111-8111-111111111111';
            const LOG_EP_ID = '40000003-1111-4111-8111-111111111111';
            const LOG_NO_CHAN_ID = '40000004-1111-4111-8111-111111111111';

            const provider = makeMockProvider({
                methods: [
                    { ID: METHOD_1_ID, PersonID: PERSON_ID, Value: '(555) 123-4567', ContactTypeID: SMS_TYPE_ID },
                    { ID: METHOD_2_ID, PersonID: PERSON_ID, Value: '(555) 123-4567', ContactTypeID: PHONE_TYPE_ID },
                ],
                commLogs: [
                    { ID: LOG_PMT_ID, RecipientAddress: '5551234567', CommunicationProviderMessageTypeID: PMT_SMS_ID, CommunicationEndpointID: null },
                    { ID: LOG_EP_ID, RecipientAddress: '5551234567', CommunicationProviderMessageTypeID: null, CommunicationEndpointID: ENDPOINT_SMS_ID },
                    { ID: LOG_NO_CHAN_ID, RecipientAddress: '5551234567', CommunicationProviderMessageTypeID: null, CommunicationEndpointID: null },
                ],
                providerMessageTypes: [{ ID: PMT_SMS_ID, CommunicationBaseMessageTypeID: SMS_CHANNEL_ID }],
                endpoints: [{ ID: ENDPOINT_SMS_ID, BaseMessageTypeID: SMS_CHANNEL_ID }],
            });
            Metadata.Provider = provider;
            vi.spyOn(WellKnownUserSource.Instance, 'GetSystemUser').mockResolvedValue(SYSTEM_USER);
            vi.spyOn(ContactPreferenceEngine.Instance, 'Config').mockResolvedValue(undefined);
            vi.spyOn(ContactPreferenceEngine.Instance, 'MessageTypes', 'get').mockReturnValue([
                { ID: EMAIL_CHANNEL_ID, Type: 'Email' },
                { ID: SMS_CHANNEL_ID, Type: 'SMS' },
                { ID: PHONE_CHANNEL_ID, Type: 'Phone' },
            ]);
            const setConsentSpy = vi.spyOn(ContactPreferenceEngine.Instance, 'SetConsent').mockResolvedValue({ Success: true, StatusChanged: true });

            const bridge = new BizAppsCommonConsentBridge();
            const at = new Date('2026-12-22T14:00:00Z');

            // 1. Resolved via CommunicationProviderMessageTypeID -> opts in ONLY SMS (METHOD_1_ID), NOT Phone (METHOD_2_ID)
            await bridge.OnConsentChanged(
                {
                    Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                    EntityName: 'MJ_BizApps_Common: People',
                    SenderID: SENDER_ORG_A_ID,
                    CommunicationLogID: LOG_PMT_ID,
                    State: 'Opted In',
                    ConsentAt: at,
                    Source: 'Preference Center',
                },
                SYSTEM_USER,
            );
            expect(setConsentSpy).toHaveBeenCalledTimes(1);
            expect(setConsentSpy.mock.calls[0][0].ContactMethodID).toBe(METHOD_1_ID);

            // 2. Resolved via CommunicationEndpointID fallback -> opts in ONLY SMS (METHOD_1_ID)
            setConsentSpy.mockClear();
            await bridge.OnConsentChanged(
                {
                    Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                    EntityName: 'MJ_BizApps_Common: People',
                    SenderID: SENDER_ORG_A_ID,
                    CommunicationLogID: LOG_EP_ID,
                    State: 'Opted In',
                    ConsentAt: at,
                    Source: 'Preference Center',
                },
                SYSTEM_USER,
            );
            expect(setConsentSpy).toHaveBeenCalledTimes(1);
            expect(setConsentSpy.mock.calls[0][0].ContactMethodID).toBe(METHOD_1_ID);

            // 3. Unresolved channel -> skips Opted In completely (writes zero rows)
            setConsentSpy.mockClear();
            await bridge.OnConsentChanged(
                {
                    Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                    EntityName: 'MJ_BizApps_Common: People',
                    SenderID: SENDER_ORG_A_ID,
                    CommunicationLogID: LOG_NO_CHAN_ID,
                    State: 'Opted In',
                    ConsentAt: at,
                    Source: 'Preference Center',
                },
                SYSTEM_USER,
            );
            expect(setConsentSpy).not.toHaveBeenCalled();
        });

        it('OnConsentChanged acquires CreateIndependentInstance on transactional Metadata.Provider and releases it in finally', async () => {
            const isolatedProvider = makeMockProvider({
                methods: [{ ID: METHOD_1_ID, PersonID: PERSON_ID, Value: 'iso@example.test', ContactTypeID: EMAIL_WORK_TYPE_ID }],
            });
            const releaseSpy = vi.fn(async () => undefined);
            (isolatedProvider as unknown as Record<string, unknown>).ReleaseIndependentInstance = releaseSpy;

            const sharedProvider = makeMockProvider({
                methods: [{ ID: METHOD_1_ID, PersonID: PERSON_ID, Value: 'iso@example.test', ContactTypeID: EMAIL_WORK_TYPE_ID }],
                commLogs: [{ ID: COMM_LOG_ID, RecipientAddress: 'iso@example.test' }],
            });
            const createSpy = vi.fn(async () => isolatedProvider);
            const sharedBeginSpy = vi.fn(async () => {
                throw new Error('MUST NOT OPEN TX ON SHARED Metadata.Provider');
            });
            (sharedProvider as unknown as Record<string, unknown>).BeginEntityTransaction = sharedBeginSpy;
            (sharedProvider as unknown as Record<string, unknown>).CreateIndependentInstance = createSpy;

            Metadata.Provider = sharedProvider;
            vi.spyOn(WellKnownUserSource.Instance, 'GetSystemUser').mockResolvedValue(SYSTEM_USER);
            vi.spyOn(ContactPreferenceEngine.Instance, 'Config').mockResolvedValue(undefined);
            const optOutSpy = vi.spyOn(ContactPreferenceEngine.Instance, 'OptOutByValue').mockResolvedValue({
                Matched: 1,
                MatchedIDs: [METHOD_1_ID],
                Changed: 1,
                Errors: [],
            });

            const bridge = new BizAppsCommonConsentBridge();
            await bridge.OnConsentChanged(
                {
                    Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                    EntityName: 'MJ_BizApps_Common: People',
                    SenderID: SENDER_ORG_A_ID,
                    ChannelID: EMAIL_CHANNEL_ID,
                    CommunicationLogID: COMM_LOG_ID,
                    State: 'Opted Out',
                    ConsentAt: new Date('2026-12-22T15:00:00Z'),
                    Source: 'One-Click Header',
                },
                SYSTEM_USER,
            );

            expect(createSpy).toHaveBeenCalledTimes(1);
            expect(optOutSpy).toHaveBeenCalledTimes(1);
            expect(optOutSpy.mock.calls[0][7]).toBe(isolatedProvider);
            expect(sharedBeginSpy).not.toHaveBeenCalled();
            expect(releaseSpy).toHaveBeenCalledTimes(1);
        });

        it('on Opted Out, a failed CommunicationLog or channel lookup logs and continues without a channel filter instead of losing the opt-out', async () => {
            const provider = makeMockProvider({
                methods: [{ ID: METHOD_1_ID, PersonID: PERSON_ID, Value: 'resilient@example.test', ContactTypeID: EMAIL_WORK_TYPE_ID }],
            });
            const origRunView = provider.RunView.bind(provider);
            provider.RunView = vi.fn(async (params: { EntityName: string }, user?: UserInfo) => {
                if (params.EntityName === 'MJ: Communication Logs') {
                    return { Success: false, Results: [], ErrorMessage: 'simulated log view outage' };
                }
                return origRunView(params as never, user);
            });
            Metadata.Provider = provider;
            vi.spyOn(WellKnownUserSource.Instance, 'GetSystemUser').mockResolvedValue(SYSTEM_USER);
            vi.spyOn(ContactPreferenceEngine.Instance, 'Config').mockResolvedValue(undefined);
            const setConsentSpy = vi.spyOn(ContactPreferenceEngine.Instance, 'SetConsent').mockResolvedValue({
                Success: true,
                StatusChanged: true,
            });

            const bridge = new BizAppsCommonConsentBridge();
            await bridge.OnConsentChanged(
                {
                    Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                    EntityName: 'MJ_BizApps_Common: People',
                    SenderID: SENDER_ORG_A_ID,
                    CommunicationLogID: COMM_LOG_ID,
                    State: 'Opted Out',
                    ConsentAt: new Date('2026-12-22T15:00:00Z'),
                    Source: 'One-Click Header',
                },
                SYSTEM_USER,
            );

            // Opt-out was still recorded on the principal's method with the resolved organization
            expect(setConsentSpy).toHaveBeenCalledTimes(1);
            expect(setConsentSpy.mock.calls[0][0]).toMatchObject({
                ContactMethodID: METHOD_1_ID,
                RequestingOrganizationID: ORG_A_ID,
                Status: 'Opted Out',
            });
        });

        it('retries transient sender/catalog lookup once on OnConsentChanged and throws if the retry still fails (never widening to null organization)', async () => {
            // 1. Fails once, succeeds on retry
            let senderAttempts = 0;
            const retryOkProvider = makeMockProvider({
                methods: [{ ID: METHOD_1_ID, PersonID: PERSON_ID, Value: 'retry-ok@example.test', ContactTypeID: EMAIL_WORK_TYPE_ID }],
            });
            const origRvOk = retryOkProvider.RunView.bind(retryOkProvider);
            retryOkProvider.RunView = vi.fn(async (params: { EntityName: string }, user?: UserInfo) => {
                if (params.EntityName === 'MJ: Communication Senders') {
                    senderAttempts++;
                    if (senderAttempts === 1) {
                        return { Success: false, Results: [], ErrorMessage: 'transient sender deadlock' };
                    }
                }
                return origRvOk(params as never, user);
            });
            Metadata.Provider = retryOkProvider;
            vi.spyOn(WellKnownUserSource.Instance, 'GetSystemUser').mockResolvedValue(SYSTEM_USER);
            vi.spyOn(ContactPreferenceEngine.Instance, 'Config').mockResolvedValue(undefined);
            const setConsentSpy = vi.spyOn(ContactPreferenceEngine.Instance, 'SetConsent').mockResolvedValue({
                Success: true,
                StatusChanged: true,
            });

            const bridge1 = new BizAppsCommonConsentBridge();
            await bridge1.OnConsentChanged(
                {
                    Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                    EntityName: 'MJ_BizApps_Common: People',
                    SenderID: SENDER_ORG_A_ID,
                    ChannelID: EMAIL_CHANNEL_ID,
                    State: 'Opted Out',
                    ConsentAt: new Date('2026-12-22T15:00:00Z'),
                    Source: 'One-Click Header',
                },
                SYSTEM_USER,
            );
            expect(senderAttempts).toBe(2);
            expect(setConsentSpy).toHaveBeenCalledTimes(1);
            expect(setConsentSpy.mock.calls[0][0].RequestingOrganizationID).toBe(ORG_A_ID);

            // 2. Fails twice -> throws and writes ZERO rows (never opts out across all organizations)
            setConsentSpy.mockClear();
            let failAttempts = 0;
            const retryFailProvider = makeMockProvider({
                methods: [{ ID: METHOD_1_ID, PersonID: PERSON_ID, Value: 'retry-fail@example.test', ContactTypeID: EMAIL_WORK_TYPE_ID }],
            });
            const origRvFail = retryFailProvider.RunView.bind(retryFailProvider);
            retryFailProvider.RunView = vi.fn(async (params: { EntityName: string }, user?: UserInfo) => {
                if (params.EntityName === 'MJ: Communication Senders') {
                    failAttempts++;
                    return { Success: false, Results: [], ErrorMessage: 'persistent sender outage' };
                }
                return origRvFail(params as never, user);
            });
            Metadata.Provider = retryFailProvider;

            const bridge2 = new BizAppsCommonConsentBridge();
            await expect(
                bridge2.OnConsentChanged(
                    {
                        Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                        EntityName: 'MJ_BizApps_Common: People',
                        SenderID: SENDER_ORG_A_ID,
                        ChannelID: EMAIL_CHANNEL_ID,
                        State: 'Opted Out',
                        ConsentAt: new Date('2026-12-22T15:00:00Z'),
                        Source: 'One-Click Header',
                    },
                    SYSTEM_USER,
                ),
            ).rejects.toThrow(/persistent sender outage/);
            expect(failAttempts).toBe(2);
            expect(setConsentSpy).not.toHaveBeenCalled();
        });

        it('retries transient ContactPreferenceEngine.Config catalog load once and throws if the retry still fails', async () => {
            let configAttempts = 0;
            const provider = makeMockProvider({
                methods: [{ ID: METHOD_1_ID, PersonID: PERSON_ID, Value: 'cfg-retry@example.test', ContactTypeID: EMAIL_WORK_TYPE_ID }],
            });
            Metadata.Provider = provider;
            vi.spyOn(WellKnownUserSource.Instance, 'GetSystemUser').mockResolvedValue(SYSTEM_USER);
            const configSpy = vi.spyOn(ContactPreferenceEngine.Instance, 'Config').mockImplementation(async () => {
                configAttempts++;
                if (configAttempts === 1) {
                    throw new Error('transient catalog config timeout');
                }
            });
            const setConsentSpy = vi.spyOn(ContactPreferenceEngine.Instance, 'SetConsent').mockResolvedValue({
                Success: true,
                StatusChanged: true,
            });

            const bridge = new BizAppsCommonConsentBridge();
            await bridge.OnConsentChanged(
                {
                    Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                    EntityName: 'MJ_BizApps_Common: People',
                    SenderID: SENDER_ORG_A_ID,
                    ChannelID: EMAIL_CHANNEL_ID,
                    State: 'Opted Out',
                    ConsentAt: new Date('2026-12-22T15:00:00Z'),
                    Source: 'One-Click Header',
                },
                SYSTEM_USER,
            );
            expect(configAttempts).toBe(2);
            expect(setConsentSpy).toHaveBeenCalledTimes(1);

            // Second scenario: persistent Config failure throws after 2 attempts and writes nothing.
            setConsentSpy.mockClear();
            configAttempts = 0;
            configSpy.mockImplementation(async () => {
                configAttempts++;
                throw new Error('persistent catalog config failure');
            });
            await expect(
                bridge.OnConsentChanged(
                    {
                        Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                        EntityName: 'MJ_BizApps_Common: People',
                        SenderID: SENDER_ORG_A_ID,
                        ChannelID: EMAIL_CHANNEL_ID,
                        State: 'Opted Out',
                        ConsentAt: new Date('2026-12-22T15:00:00Z'),
                        Source: 'One-Click Header',
                    },
                    SYSTEM_USER,
                ),
            ).rejects.toThrow(/persistent catalog config failure/);
            expect(configAttempts).toBe(2);
            expect(setConsentSpy).not.toHaveBeenCalled();
        });

        it('on Opted Out with omitted ChannelID, a failed channel metadata lookup logs and continues without a channel filter instead of losing the opt-out', async () => {
            const provider = makeMockProvider({
                methods: [{ ID: METHOD_1_ID, PersonID: PERSON_ID, Value: 'chan-fail@example.test', ContactTypeID: EMAIL_WORK_TYPE_ID }],
                commLogs: [
                    {
                        ID: COMM_LOG_ID,
                        RecipientAddress: 'chan-fail@example.test',
                        CommunicationProviderMessageTypeID: 'aaaa1111-1111-4111-8111-111111111111',
                    },
                ],
            });
            const origRv = provider.RunView.bind(provider);
            provider.RunView = vi.fn(async (params: { EntityName: string }, user?: UserInfo) => {
                if (params.EntityName === 'MJ: Communication Provider Message Types') {
                    throw new Error('transient provider message type outage');
                }
                return origRv(params as never, user);
            });
            Metadata.Provider = provider;
            vi.spyOn(WellKnownUserSource.Instance, 'GetSystemUser').mockResolvedValue(SYSTEM_USER);
            vi.spyOn(ContactPreferenceEngine.Instance, 'Config').mockResolvedValue(undefined);
            const optOutSpy = vi.spyOn(ContactPreferenceEngine.Instance, 'OptOutByValue').mockResolvedValue({
                Matched: 1,
                MatchedIDs: [METHOD_1_ID],
                Changed: 1,
                Errors: [],
            });

            const bridge = new BizAppsCommonConsentBridge();
            await bridge.OnConsentChanged(
                {
                    Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                    EntityName: 'MJ_BizApps_Common: People',
                    SenderID: SENDER_ORG_A_ID,
                    CommunicationLogID: COMM_LOG_ID,
                    State: 'Opted Out',
                    ConsentAt: new Date('2026-12-22T15:00:00Z'),
                    Source: 'One-Click Header',
                },
                SYSTEM_USER,
            );
            expect(optOutSpy).toHaveBeenCalledTimes(1);
            // Channel filter fell back to null (undefined/null contact type IDs) rather than throwing and losing the opt-out
            expect(optOutSpy.mock.calls[0][0]).toBe('chan-fail@example.test');
            expect(optOutSpy.mock.calls[0][1]).toMatchObject({ Purpose: null, RequestingOrganizationID: ORG_A_ID });
        });
    });
});
