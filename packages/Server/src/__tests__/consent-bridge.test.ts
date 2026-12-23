import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import {
    Metadata,
    WellKnownUserSource,
    type IMetadataProvider,
    type IRunViewProvider,
    type RunViewParams,
    type RunViewResult,
    type UserInfo,
} from '@memberjunction/core';
import {
    BaseCommunicationConsentBridge,
    type ConsentChangeEvent,
    type ExternalConsentEvalContext,
} from '@memberjunction/communication-types';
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

function makeMockProvider(data: MockTableData): IMetadataProvider & IRunViewProvider {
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

    const runOne = (params: RunViewParams): RunViewResult<Record<string, unknown>> => {
        if (data.failEntity && params.EntityName === data.failEntity) {
            return { Success: false, Results: [], ErrorMessage: `simulated failure on ${data.failEntity}` } as unknown as RunViewResult<Record<string, unknown>>;
        }
        const filter = typeof params.ExtraFilter === 'string' ? params.ExtraFilter.toLowerCase() : '';
        switch (params.EntityName) {
            case 'MJ_BizApps_Common: Contact Types':
                return { Success: true, Results: defaultTypes } as unknown as RunViewResult<Record<string, unknown>>;
            case 'MJ_BizApps_Common: Consent Purposes':
                return { Success: true, Results: defaultPurposes } as unknown as RunViewResult<Record<string, unknown>>;
            case 'MJ_BizApps_Common: Contact Methods':
                return { Success: true, Results: data.methods ?? [] } as unknown as RunViewResult<Record<string, unknown>>;
            case 'MJ_BizApps_Common: Contact Method Consents':
                return { Success: true, Results: data.consents ?? [] } as unknown as RunViewResult<Record<string, unknown>>;
            case 'MJ_BizApps_Common: Contact Method Consent Histories':
                return { Success: true, Results: data.histories ?? [] } as unknown as RunViewResult<Record<string, unknown>>;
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
        RunView: vi.fn(async (params: RunViewParams) => runOne(params)),
        RunViews: vi.fn(async (list: RunViewParams[]) => list.map((p) => runOne(p))),
    };

    return provider as unknown as IMetadataProvider & IRunViewProvider;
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

    it('rolls up multiple methods fail-closed (Option R1): any Opted Out blocks with max(At); all Opted In returns min(At); mix returns Unknown', async () => {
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
});
