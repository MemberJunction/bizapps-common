/**
 * Copyright (c) MemberJunction.com
 * SPDX-License-Identifier: BUSL-1.1
 *
 * Deterministic integration registration, dual-dialect SQL Server <-> PostgreSQL parity,
 * DDL governance (zero hand-written __mj_CreatedAt/__mj_UpdatedAt), and metadata contract
 * tests for External Identities, Association Job Posting Crawler, and Position Change Alerts.
 */
import { readFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { describe, expect, it } from 'vitest';
import { IntegrationCheckRegistry } from '@memberjunction/testing-integration/registry';
import '../index.js';

const HERE = dirname(fileURLToPath(import.meta.url));
const REPO_ROOT = resolve(HERE, '..', '..', '..', '..');

const TS_MIGRATION = 'migrations/V202701010930__v7.2.x__External_Identities_Hiring_Signals_And_Position_Changes.sql';
const PG_MIGRATION = 'migrations-pg/V202701010930__v7.2.x__External_Identities_Hiring_Signals_And_Position_Changes.pg.sql';

function readRepoText(relPath: string): string {
    return readFileSync(join(REPO_ROOT, relPath), 'utf8');
}

describe('External Identities, Hiring Signals & Position Changes — Dual-Dialect Parity Suite', () => {
    it('registers hiring-signals integration checks (HS1–HS4) on IntegrationCheckRegistry', () => {
        const checks = IntegrationCheckRegistry.Instance.GetBundle('hiring-signals');
        expect(checks.map((c) => c.Id)).toEqual([
            'hiring-signals.HS1',
            'hiring-signals.HS2',
            'hiring-signals.HS3',
            'hiring-signals.HS4',
        ]);
    });

    it('contains zero hand-written __mj_CreatedAt or __mj_UpdatedAt columns in hand-written DDL', () => {
        const tsSql = readRepoText(TS_MIGRATION);
        const codegenMarker = '-- CODEGEN OUTPUT';
        const markerIdx = tsSql.indexOf(codegenMarker);
        expect(markerIdx).toBeGreaterThan(0);

        const handWritten = tsSql.slice(0, markerIdx);
        expect(handWritten).not.toMatch(/\[__mj_CreatedAt\]|\[__mj_UpdatedAt\]/i);
        expect(handWritten).not.toMatch(/WelcomeBoxOrderHeaderID/i);
        expect(handWritten).not.toMatch(/SeniorityBand/i);
        expect(handWritten).not.toMatch(/ApolloPersonID/i);
    });

    it('verifies full SQL Server <-> PostgreSQL schema parity for all 8 tables, views, and constraints', () => {
        const tsSql = readRepoText(TS_MIGRATION);
        const pgSql = readRepoText(PG_MIGRATION);

        const expectedTables = [
            'ExternalIdentityType',
            'ExternalIdentity',
            'OrganizationJobsPage',
            'OrganizationJobPosting',
            'OrganizationJobCrawlRun',
            'PositionChangeEventType',
            'PositionChangeMatchMethod',
            'PersonPositionChangeEvent',
        ];

        const expectedViews = [
            'vwExternalIdentityTypes',
            'vwExternalIdentities',
            'vwOrganizationJobsPages',
            'vwOrganizationJobPostings',
            'vwOrganizationJobCrawlRuns',
            'vwPositionChangeEventTypes',
            'vwPositionChangeMatchMethods',
            'vwPersonPositionChangeEvents',
        ];

        const expectedConstraints = [
            'CK_ExternalIdentity_SingleParty',
            'CK_ExternalIdentity_RawMetadataJSON',
            'UQ_ExternalIdentity_Matched_Person',
            'UQ_ExternalIdentity_Matched_Organization',
            'CK_OrganizationJobPosting_ClosedInvariants',
            'CK_OrganizationJobPosting_NoSelfRepost',
            'CK_OrganizationJobPosting_Salary',
            'CK_OrganizationJobPosting_RawMetadataJSON',
            'UQ_PersonPositionChangeEvent_IdempotencyKey',
            'FK_PersonPositionChangeEvent_ExternalIdentity',
            'FK_OrganizationJobPosting_JobFunction',
            'FK_OrganizationJobPosting_SeniorityLevel',
        ];

        for (const table of expectedTables) {
            expect(tsSql).toContain(`CREATE TABLE [\${flyway:defaultSchema}].[${table}]`);
            expect(pgSql).toContain(`CREATE TABLE __mj_bizappscommon."${table}"`);
        }

        for (const view of expectedViews) {
            expect(tsSql).toContain(`[${view}]`);
            expect(pgSql).toContain(`"${view}"`);
        }

        for (const constraint of expectedConstraints) {
            expect(tsSql).toContain(constraint);
            expect(pgSql).toContain(constraint);
        }

        expect(tsSql).toContain('[Priority] INT NOT NULL CONSTRAINT [DF_OrganizationJobsPage_Priority] DEFAULT (100)');
        expect(pgSql).toMatch(/"Priority"\s+INT(?:EGER)?\s+NOT\s+NULL\s+DEFAULT\s*\(\s*100\s*\)/i);
        expect(pgSql).not.toContain('WelcomeBoxOrderHeaderID');
    });

    it('verifies declarative metadata seed contracts and directoryOrder', () => {
        const syncConfig = JSON.parse(readRepoText('metadata/.mj-sync.json')) as { directoryOrder: string[] };
        expect(syncConfig.directoryOrder).toContain('external-identity-types');
        expect(syncConfig.directoryOrder).toContain('position-change-event-types');
        expect(syncConfig.directoryOrder).toContain('position-change-match-methods');

        const extTypes = JSON.parse(
            readRepoText('metadata/external-identity-types/.external-identity-types.json'),
        ) as Array<{ fields: { Code: string; DriverClass: string }; sync?: unknown }>;
        expect(extTypes.map((r) => r.fields.Code)).toEqual(['Apollo', 'LinkedIn']);
        expect(extTypes.map((r) => r.fields.DriverClass)).toEqual([
            'ApolloExternalIdentityDriver',
            'LinkedInExternalIdentityDriver',
        ]);
        expect(extTypes.every((r) => r.sync === undefined)).toBe(true);

        const eventTypes = JSON.parse(
            readRepoText('metadata/position-change-event-types/.position-change-event-types.json'),
        ) as Array<{ fields: { Code: string; DefaultPriority: string }; sync?: unknown }>;
        expect(eventTypes.map((r) => r.fields.Code)).toEqual([
            'MovedOrganization',
            'ChangedTitle',
            'NewTopExecutive',
        ]);
        expect(eventTypes.every((r) => r.sync === undefined)).toBe(true);

        const matchMethods = JSON.parse(
            readRepoText('metadata/position-change-match-methods/.position-change-match-methods.json'),
        ) as Array<{ fields: { Code: string }; sync?: unknown }>;
        expect(matchMethods.map((r) => r.fields.Code)).toEqual([
            'ExternalIdentity',
            'Email',
            'HistoricalEmail',
            'Manual',
        ]);
        expect(matchMethods.some((r) => r.fields.Code === 'ApolloPersonID')).toBe(false);
        expect(matchMethods.every((r) => r.sync === undefined)).toBe(true);

        const [pipeline] = JSON.parse(
            readRepoText('metadata/record-processes/.organization-job-posting-classification-pipeline.json'),
        ) as Array<{
            fields: {
                EntityID: string;
                Configuration: { ProcessorExtensionKey: string };
            };
        }>;
        expect(pipeline.fields.EntityID).toContain('MJ_BizApps_Common: Organization Job Postings');
        expect(pipeline.fields.Configuration.ProcessorExtensionKey).toBe('JobFunctionSeniorityInferProcessor');
    });
});
