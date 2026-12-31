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
} from '@memberjunction/communication-engine';
import { MJGlobal } from '@memberjunction/global';
import { ContactPreferenceEngine } from '@mj-biz-apps/common-entities';
import {
    BIZAPPS_COMMON_BRIDGE_KEY,
    BizAppsCommonConsentBridge,
    LoadBizAppsCommonConsentBridge,
    MapCoreConsentSource,
} from '../custom/consent-bridge.js';

const PEOPLE_ENTITY_ID = '11111111-1111-4111-8111-111111111111';
const ORGS_ENTITY_ID = '22222222-2222-4222-8222-222222222222';
const COMPANIES_ENTITY_ID = '33333333-3333-4333-8333-333333333333';
const OTHER_ENTITY_ID = '44444444-4444-4444-8444-444444444444';

const EMAIL_CHANNEL_ID = 'aaaa1111-1111-4111-8111-111111111111';
const SMS_CHANNEL_ID = 'aaaa2222-2222-4222-8222-222222222222';
const UNMAPPED_CHANNEL_ID = 'aaaa9999-9999-4999-8999-999999999999';

const EMAIL_WORK_TYPE_ID = 'bbbb1111-1111-4111-8111-111111111111';
const EMAIL_PERSONAL_TYPE_ID = 'bbbb2222-2222-4222-8222-222222222222';
const SMS_TYPE_ID = 'bbbb3333-3333-4333-8333-333333333333';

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
            case 'MJ_BizApps_Common: Organizations':
                return {
                    Success: true,
                    Results: defaultMirroredOrgs.filter((o) => filter.includes(String(o.LinkedCompanyID).toLowerCase())),
                } as unknown as RunViewResult<Record<string, unknown>>;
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

        // Case A: Method 1 Opted In + Method 2 Opted Out -> Opted Out with max(At)
        const pMixedOptOut = makeMockProvider({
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
        expect(d1.ConsentAt).toEqual(older);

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
        const optOutSpy = vi.spyOn(ContactPreferenceEngine.Instance, 'OptOutByValue').mockResolvedValue({ Matched: 1, Changed: 1, Errors: [] });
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

    it('OnConsentChanged Opted Out uses OptOutByValue with System user and records ActingUserID in ConsentDetails', async () => {
        const provider = makeMockProvider({
            commLogs: [{ ID: COMM_LOG_ID, RecipientAddress: 'alice@example.test' }],
        });
        Metadata.Provider = provider;
        vi.spyOn(WellKnownUserSource.Instance, 'GetSystemUser').mockResolvedValue(SYSTEM_USER);
        vi.spyOn(ContactPreferenceEngine.Instance, 'Config').mockResolvedValue(undefined);
        const optOutSpy = vi.spyOn(ContactPreferenceEngine.Instance, 'OptOutByValue').mockResolvedValue({ Matched: 1, Changed: 1, Errors: [] });
        const setConsentSpy = vi.spyOn(ContactPreferenceEngine.Instance, 'SetConsent').mockResolvedValue({ Success: true, StatusChanged: true });

        const at = new Date('2026-12-22T05:00:00Z');
        const bridge = new BizAppsCommonConsentBridge();
        await bridge.OnConsentChanged(
            {
                Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                EntityName: 'MJ_BizApps_Common: People',
                PreferenceID: PREF_MARKETING_ID,
                SenderID: SENDER_ORG_A_ID,
                ChannelID: EMAIL_CHANNEL_ID,
                CommunicationLogID: COMM_LOG_ID,
                State: 'Opted Out',
                ConsentAt: at,
                Source: 'One-Click Header',
            },
            ACTING_USER,
        );

        expect(optOutSpy).toHaveBeenCalledTimes(1);
        const [addr, scope, src, passedAt, details, writeUser] = optOutSpy.mock.calls[0];
        expect(addr).toBe('alice@example.test');
        expect(scope).toEqual({ Purpose: 'Marketing', RequestingOrganizationID: ORG_A_ID });
        expect(src).toBe('Unsubscribe Link');
        expect(passedAt).toEqual(at);
        expect(writeUser).toBe(SYSTEM_USER);
        expect(JSON.parse(details as string)).toMatchObject({
            CoreSource: 'One-Click Header',
            ActingUserID: ACTING_USER.ID,
            CommunicationLogID: COMM_LOG_ID,
        });
        expect(setConsentSpy).not.toHaveBeenCalled();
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

        // With matching RecipientAddress -> updates ONLY METHOD_1_ID
        await bridge.OnConsentChanged(
            {
                Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                EntityName: 'MJ_BizApps_Common: People',
                PreferenceID: PREF_MARKETING_ID,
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
            Purpose: 'Marketing',
            RequestingOrganizationID: ORG_A_ID,
            Status: 'Opted In',
            Source: 'Web Form',
            At: at,
        });
        expect(setConsentSpy.mock.calls[0][1]).toBe(SYSTEM_USER);
    });

    it('handles Transactional missing purpose (fail-closed if PreferenceID set, Unknown if unset) and Operational fallback to general row', async () => {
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
        expect(txWithPref.State).toBe('Opted Out');
        expect(txWithPref.ConsentAt).toEqual(now);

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

    it('OnConsentChanged Opted Out falls back to principal channel methods when OptOutByValue matches 0 rows, and writes general scope for unmapped sender', async () => {
        const provider = makeMockProvider({
            methods: [
                { ID: METHOD_1_ID, Value: 'work@example.test', ContactTypeID: EMAIL_WORK_TYPE_ID },
                { ID: METHOD_2_ID, Value: 'home@example.test', ContactTypeID: EMAIL_PERSONAL_TYPE_ID },
            ],
            commLogs: [{ ID: COMM_LOG_ID, RecipientAddress: 'old-alias@example.test' }],
        });
        Metadata.Provider = provider;
        vi.spyOn(WellKnownUserSource.Instance, 'GetSystemUser').mockResolvedValue(SYSTEM_USER);
        vi.spyOn(ContactPreferenceEngine.Instance, 'Config').mockResolvedValue(undefined);
        const optOutSpy = vi.spyOn(ContactPreferenceEngine.Instance, 'OptOutByValue').mockResolvedValue({ Matched: 0, Changed: 0, Errors: [] });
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
        expect(setConsentSpy).toHaveBeenCalledTimes(2);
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
            Changed: 0,
            Errors: [`${METHOD_1_ID}: db write error`],
        });
        const setConsentSpy = vi.spyOn(ContactPreferenceEngine.Instance, 'SetConsent').mockResolvedValue({
            Success: true,
            StatusChanged: true,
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
        // Fallback ran because Matched - Errors.length === 0
        expect(setConsentSpy).toHaveBeenCalledTimes(1);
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
        expect(optOutSpy.mock.calls[0][6]).toBe(ACTING_USER.ID);
    });

    it('skips Opted In without widening to general scope when PreferenceID maps to an unconfigured purpose or returns no row', async () => {
        const provider = makeMockProvider({
            methods: [{ ID: METHOD_1_ID, PersonID: PERSON_ID, Value: 'work@example.test', ContactTypeID: EMAIL_WORK_TYPE_ID }],
            commLogs: [{ ID: COMM_LOG_ID, RecipientAddress: 'work@example.test' }],
            preferences: [{ ID: 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', MessageClass: 'Operational' }],
        });
        Metadata.Provider = provider;
        vi.spyOn(WellKnownUserSource.Instance, 'GetSystemUser').mockResolvedValue(SYSTEM_USER);
        vi.spyOn(ContactPreferenceEngine.Instance, 'Config').mockResolvedValue(undefined);
        const setConsentSpy = vi.spyOn(ContactPreferenceEngine.Instance, 'SetConsent').mockResolvedValue({ Success: true, StatusChanged: true });

        const bridge = new BizAppsCommonConsentBridge();
        // 1. Operational preference not seeded in Common purposes -> write nothing
        await bridge.OnConsentChanged(
            {
                Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                EntityName: 'MJ_BizApps_Common: People',
                PreferenceID: 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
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

        // 2. Deleted or reader-hidden PreferenceID (0 rows returned) -> write nothing
        await bridge.OnConsentChanged(
            {
                Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                EntityName: 'MJ_BizApps_Common: People',
                PreferenceID: 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',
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
    });

    it('reads catalogs, preference, and sender as contextUser while reading CommunicationLog as System user and passing RecordedByUserID', async () => {
        const recordedCalls: Array<{ entity: string; userID?: string }> = [];
        const baseProvider = makeMockProvider({
            methods: [{ ID: METHOD_1_ID, PersonID: PERSON_ID, Value: 'work@example.test', ContactTypeID: EMAIL_WORK_TYPE_ID }],
            commLogs: [{ ID: COMM_LOG_ID, RecipientAddress: 'work@example.test' }],
            preferences: [{ ID: 'cccccccc-cccc-4ccc-8ccc-cccccccccccc', MessageClass: 'Marketing' }],
        });
        const origRunView = baseProvider.RunView.bind(baseProvider);
        const origRunViews = baseProvider.RunViews.bind(baseProvider);
        baseProvider.RunView = (async (params: { EntityName?: string }, user?: UserInfo) => {
            recordedCalls.push({ entity: params.EntityName ?? '', userID: user?.ID });
            return origRunView(params as never, user);
        }) as typeof baseProvider.RunView;
        baseProvider.RunViews = (async (paramsList: Array<{ EntityName?: string }>, user?: UserInfo) => {
            for (const p of paramsList) {
                recordedCalls.push({ entity: p.EntityName ?? '', userID: user?.ID });
            }
            return origRunViews(paramsList as never, user);
        }) as typeof baseProvider.RunViews;

        Metadata.Provider = baseProvider;
        vi.spyOn(WellKnownUserSource.Instance, 'GetSystemUser').mockResolvedValue(SYSTEM_USER);
        vi.spyOn(ContactPreferenceEngine.Instance, 'Config').mockResolvedValue(undefined);
        const setConsentSpy = vi.spyOn(ContactPreferenceEngine.Instance, 'SetConsent').mockResolvedValue({ Success: true, StatusChanged: true });

        const bridge = new BizAppsCommonConsentBridge();
        await bridge.OnConsentChanged(
            {
                Principal: { EntityID: PEOPLE_ENTITY_ID, RecordID: PERSON_ID },
                EntityName: 'MJ_BizApps_Common: People',
                PreferenceID: 'cccccccc-cccc-4ccc-8ccc-cccccccccccc',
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
        expect(byEntity.get('MJ: Communication Preferences')).toBe(ACTING_USER.ID);
        expect(byEntity.get('MJ: Communication Senders')).toBe(ACTING_USER.ID);
        expect(byEntity.get('MJ: Communication Logs')).toBe(SYSTEM_USER.ID);
        expect(setConsentSpy).toHaveBeenCalledTimes(1);
        expect(setConsentSpy.mock.calls[0][0].RecordedByUserID).toBe(ACTING_USER.ID);
        expect(setConsentSpy.mock.calls[0][1]).toBe(SYSTEM_USER);
    });
});
