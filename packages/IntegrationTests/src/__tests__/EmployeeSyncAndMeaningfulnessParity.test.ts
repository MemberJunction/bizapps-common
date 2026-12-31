/**
 * Copyright (c) MemberJunction.com
 * SPDX-License-Identifier: BUSL-1.1
 *
 * Deterministic integration registration, dual-dialect SQL Server <-> PostgreSQL parity,
 * metadata contract, and offline rehearsal suite for:
 *   Feature 1 — Opt-in User/Employee -> Person Auto-Sync (`user-employee-person-sync` bundle)
 *   Feature 2 — `Activity.MeaningfulnessScore` 0–5 & Scoring Pipeline (`activities.A8`)
 */
import { execFileSync } from 'node:child_process';
import { readFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { describe, expect, it } from 'vitest';
import { IntegrationCheckRegistry } from '@memberjunction/testing-integration/registry';
import {
    VerifyMeaningfulnessMigrationParity,
} from '../../checks/employee-sync-and-meaningfulness.check.mjs';
import '../index.js';

const HERE = dirname(fileURLToPath(import.meta.url));
const REPO_ROOT = resolve(HERE, '..', '..', '..', '..');

function readRepoText(relPath: string): string {
    return readFileSync(join(REPO_ROOT, relPath), 'utf8');
}

describe('Employee->Person Sync & Activity Meaningfulness Integration Parity Suite', () => {
    it('registers user-employee-person-sync (UES1–UES4) and activities.A8 on IntegrationCheckRegistry', () => {
        const syncChecks = IntegrationCheckRegistry.Instance.GetBundle('user-employee-person-sync');
        expect(syncChecks.map((c) => c.Id)).toEqual([
            'user-employee-person-sync.UES1',
            'user-employee-person-sync.UES2',
            'user-employee-person-sync.UES3',
            'user-employee-person-sync.UES4',
        ]);
        expect(syncChecks.every((c) => c.RequiresMutation)).toBe(true);

        const activityChecks = IntegrationCheckRegistry.Instance.GetBundle('activities');
        const a8 = activityChecks.find((c) => c.Id === 'activities.A8');
        expect(a8).toBeDefined();
        expect(a8?.RequiresMutation).toBe(true);
    });

    it('verifies SQL Server <-> PostgreSQL schema parity for Activity.MeaningfulnessScore migration', () => {
        const parity = VerifyMeaningfulnessMigrationParity();
        const tsSql = readRepoText(`migrations/${parity.tsFile}`);
        const pgSql = readRepoText(`migrations-pg/${parity.pgFile}`);

        expect(tsSql).toContain('[MeaningfulnessScore] DECIMAL(3, 2) NULL');
        expect(tsSql).toContain('[MeaningfulnessScoredAt] DATETIMEOFFSET NULL');
        expect(tsSql).toContain('[MeaningfulnessReason] NVARCHAR(250) NULL');
        expect(tsSql).toContain('CK_Activity_MeaningfulnessScore');
        expect(tsSql).toContain('vwActivities');
        expect(tsSql).toContain('spCreateActivity');
        expect(tsSql).toContain('spUpdateActivity');

        expect(pgSql).toContain('"MeaningfulnessScore" NUMERIC(3, 2) NULL');
        expect(pgSql).toContain('"MeaningfulnessScoredAt" TIMESTAMPTZ NULL');
        expect(pgSql).toContain('"MeaningfulnessReason" VARCHAR(250) NULL');
        expect(pgSql).toContain('CK_Activity_MeaningfulnessScore');
        expect(pgSql).toContain('vwActivities');
        expect(pgSql).toContain('spCreateActivity');
        expect(pgSql).toContain('spUpdateActivity');
    });

    it('verifies opt-in Disabled defaults across Feature 1 Scheduled Job and Feature 2 Scoring Pipeline', () => {
        const jobs = JSON.parse(readRepoText('metadata/scheduled-jobs/.common-scheduled-jobs.json')) as Array<{
            primaryKey: { ID: string };
            fields: { Name: string; Status: string; Configuration: { ActionID: string } };
        }>;
        const syncJob = jobs.find((j) => j.primaryKey.ID === '4140E3D8-5691-4C20-86A0-8EDF29685F40');
        expect(syncJob).toBeDefined();
        expect(syncJob?.fields.Status).toBe('Disabled');
        expect(syncJob?.fields.Configuration.ActionID).toContain('Common.SyncUsersAndEmployeesToPeople');

        const [pipeline] = JSON.parse(
            readRepoText('metadata/record-processes/.activity-meaningfulness-scoring-pipeline.json'),
        ) as Array<{
            primaryKey: { ID: string };
            fields: { Name: string; WorkType: string; Status: string; ScopeFilter: string };
        }>;
        expect(pipeline.fields.Name).toBe('Activity Meaningfulness Scoring');
        expect(pipeline.fields.WorkType).toBe('Infer');
        expect(pipeline.fields.Status).toBe('Disabled');
        expect(pipeline.fields.ScopeFilter).toContain("Visibility = 'Internal'");
    });

    it('passes the offline dual-feature integration rehearsal (CHECK bounds, PII redaction, planner link/create/conflict)', () => {
        const scriptPath = resolve(REPO_ROOT, 'packages/IntegrationTests/checks/employee-sync-and-meaningfulness.check.mjs');
        const stdout = execFileSync(process.execPath, [scriptPath, '--offline-self-test'], {
            cwd: REPO_ROOT,
            encoding: 'utf8',
            timeout: 45_000,
        });
        const result = JSON.parse(stdout) as { passed: boolean; checksFailed: number; checksPassed: number };
        expect(result.passed).toBe(true);
        expect(result.checksFailed).toBe(0);
        expect(result.checksPassed).toBeGreaterThanOrEqual(6);
    }, 60_000);
});
