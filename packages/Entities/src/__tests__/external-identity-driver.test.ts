import { beforeEach, describe, expect, it, vi } from 'vitest';
import {
    ApolloExternalIdentityDriver,
    BaseExternalIdentity,
    EXTERNAL_IDENTITY_DRIVER_KEYS,
    EXTERNAL_IDENTITY_TYPE_CODES,
    LinkedInExternalIdentityDriver,
    LoadExternalIdentityDrivers,
    ResolveExternalIdentityDriver,
    SanitizeExternalHttpURL,
    type ExternalIdentityOpenTarget,
} from '../external-identity-driver.js';

describe('External Identity Drivers', () => {
    beforeEach(() => {
        LoadExternalIdentityDrivers();
    });

    it('resolves ApolloExternalIdentityDriver and LinkedInExternalIdentityDriver via MJGlobal ClassFactory', () => {
        const apolloByKey = ResolveExternalIdentityDriver(EXTERNAL_IDENTITY_DRIVER_KEYS.Apollo);
        const linkedInByKey = ResolveExternalIdentityDriver(EXTERNAL_IDENTITY_DRIVER_KEYS.LinkedIn);
        const apolloByDesc = ResolveExternalIdentityDriver({
            Code: EXTERNAL_IDENTITY_TYPE_CODES.Apollo,
            DriverClass: EXTERNAL_IDENTITY_DRIVER_KEYS.Apollo,
        });
        const linkedInByCode = ResolveExternalIdentityDriver({
            Code: EXTERNAL_IDENTITY_TYPE_CODES.LinkedIn,
            DriverClass: null,
        });

        expect(apolloByKey).toBeInstanceOf(BaseExternalIdentity);
        expect(apolloByKey).toBeInstanceOf(ApolloExternalIdentityDriver);
        expect(linkedInByKey).toBeInstanceOf(BaseExternalIdentity);
        expect(linkedInByKey).toBeInstanceOf(LinkedInExternalIdentityDriver);
        expect(apolloByDesc).toBeInstanceOf(ApolloExternalIdentityDriver);
        expect(linkedInByCode).toBeInstanceOf(LinkedInExternalIdentityDriver);
        expect(ResolveExternalIdentityDriver('NonExistentDriver')).toBeNull();
        expect(ResolveExternalIdentityDriver(null)).toBeNull();
    });

    it('normalizes Apollo IDs and constructs person and organization profile URLs', () => {
        const driver = new ApolloExternalIdentityDriver();

        expect(driver.NormalizeExternalID('  65a1b2c3d4e5f67890123456  ', 'Person')).toBe(
            '65a1b2c3d4e5f67890123456',
        );
        expect(
            driver.NormalizeExternalID('https://app.apollo.io/#/people/65a1b2c3d4e5f67890123456?tab=overview', 'Person'),
        ).toBe('65a1b2c3d4e5f67890123456');
        expect(
            driver.NormalizeExternalID('https://app.apollo.io/#/organizations/org_987654', 'Organization'),
        ).toBe('org_987654');
        expect(driver.NormalizeExternalID('https://evil.example.com/#/people/abc123', 'Person')).toBeNull();
        expect(driver.NormalizeExternalID('   ', 'Person')).toBeNull();

        expect(
            driver.BuildProfileURL({
                ExternalID: '65a1b2c3d4e5f67890123456',
                PartyKind: 'Person',
            }),
        ).toBe('https://app.apollo.io/#/people/65a1b2c3d4e5f67890123456');

        expect(
            driver.BuildProfileURL({
                ExternalID: 'org_987654',
                PartyKind: 'Organization',
                BaseURL: 'https://custom.apollo.io/',
            }),
        ).toBe('https://custom.apollo.io/#/organizations/org_987654');
    });

    it('normalizes LinkedIn person & organization slugs with hostname validation and percent-decoding', () => {
        const driver = new LinkedInExternalIdentityDriver();

        expect(
            driver.NormalizeExternalID('https://www.linkedin.com/in/Jane-Doe-123/?utm_source=test', 'Person'),
        ).toBe('/in/jane-doe-123');
        expect(
            driver.NormalizeExternalID('https://fr.linkedin.com/in/jos%C3%A9-garc%C3%ADa/details/experience', 'Person'),
        ).toBe('/in/josé-garcía');
        expect(driver.NormalizeExternalID('jane-doe-123', 'Person')).toBe('/in/jane-doe-123');
        expect(driver.NormalizeExternalID('https://notlinkedin.com/in/jane-doe-123', 'Person')).toBeNull();
        expect(driver.NormalizeExternalID('https://www.linkedin.com/company/acme-assoc/', 'Person')).toBeNull();

        expect(
            driver.NormalizeExternalID('https://www.linkedin.com/company/acme-association/about/', 'Organization'),
        ).toBe('/company/acme-association');
        expect(
            driver.NormalizeExternalID('https://www.linkedin.com/school/state-university/', 'Organization'),
        ).toBe('/school/state-university');
        expect(driver.NormalizeExternalID('acme-association', 'Organization')).toBe('/company/acme-association');

        expect(
            driver.BuildProfileURL({
                ExternalID: '/in/jane-doe-123',
                PartyKind: 'Person',
            }),
        ).toBe('https://www.linkedin.com/in/jane-doe-123');

        expect(
            driver.BuildProfileURL({
                ExternalID: '/company/acme-association',
                PartyKind: 'Organization',
            }),
        ).toBe('https://www.linkedin.com/company/acme-association');
    });

    it('rejects unsafe ExternalURL schemes and falls back to safe canonical profile URL', () => {
        const driver = new LinkedInExternalIdentityDriver();
        expect(SanitizeExternalHttpURL('javascript:alert(1)')).toBeNull();
        expect(SanitizeExternalHttpURL('data:text/html,hi')).toBeNull();

        const url = driver.BuildProfileURL({
            ExternalID: '/in/safe-user',
            PartyKind: 'Person',
            ExternalURL: 'javascript:alert(1)',
        });
        expect(url).toBe('https://www.linkedin.com/in/safe-user');
    });

    it('builds record-opening targets and invokes custom URL opener callback', async () => {
        const driver = new ApolloExternalIdentityDriver();
        const opened: ExternalIdentityOpenTarget[] = [];

        const target = await driver.OpenRecord(
            {
                ExternalID: 'apollo_person_42',
                PartyKind: 'Person',
                DisplayName: 'Alex Rivera',
            },
            (t) => {
                opened.push(t);
            },
        );

        expect(target).toEqual({
            URL: 'https://app.apollo.io/#/people/apollo_person_42',
            ProviderCode: 'Apollo',
            PartyKind: 'Person',
            ExternalID: 'apollo_person_42',
            OpenInNewTab: true,
            Label: 'Alex Rivera (Apollo)',
        });
        expect(opened).toHaveLength(1);
    });

    it('handles Refresh with and without a host RefreshHandler and validates JSON/confidence', async () => {
        const driver = new ApolloExternalIdentityDriver();

        const skipped = await driver.Refresh({
            ExternalID: 'apollo_person_42',
            PartyKind: 'Person',
        });
        expect(skipped.Success).toBe(false);
        expect(skipped.SkippedReason).toContain('No refresh handler configured');

        const enrichedAt = new Date('2027-01-01T12:00:00.000Z');
        const handler = vi.fn().mockResolvedValue({
            Success: true,
            ExternalID: 'apollo_person_42',
            MatchConfidence: 1.25,
            RawMetadata: { title: 'Chief Executive Officer', verified: true },
            EnrichedAt: enrichedAt,
        });

        const refreshed = await driver.Refresh({
            ExternalID: 'apollo_person_42',
            PartyKind: 'Person',
            RefreshHandler: handler,
        });

        expect(handler).toHaveBeenCalledTimes(1);
        expect(refreshed.Success).toBe(true);
        expect(refreshed.MatchConfidence).toBe(1);
        expect(refreshed.LastEnrichedAt).toEqual(enrichedAt);
        expect(refreshed.RawMetadataJSON).toBe('{"title":"Chief Executive Officer","verified":true}');

        const badJson = await driver.Refresh({
            ExternalID: 'apollo_person_42',
            PartyKind: 'Person',
            RefreshHandler: vi.fn().mockResolvedValue({
                Success: true,
                RawMetadataJSON: '{invalid-json',
            }),
        });
        expect(badJson.Success).toBe(false);
        expect(badJson.ErrorMessage).toContain('malformed RawMetadataJSON');
    });
});
