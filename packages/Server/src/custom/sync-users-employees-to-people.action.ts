/**
 * Copyright (c) MemberJunction.com
 * SPDX-License-Identifier: BUSL-1.1
 *
 * `Common.SyncUsersAndEmployeesToPeople` — on-demand & scheduled MJ Action that
 * links and provisions `MJ_BizApps_Common: People` records for active `MJ: Users`
 * (and `MJ: Employees` when present and readable).
 *
 * Ships with its Scheduled Job `Status = 'Disabled'` (opt-in). Admins can run this
 * action immediately with `DryRun = true` to preview changes and conflicts, run with
 * `DryRun = false` on demand, or flip the scheduled job to `Active` for recurring sync.
 */
import { BaseAction } from '@memberjunction/actions';
import type { ActionParam, ActionResultSimple, RunActionParams } from '@memberjunction/actions-base';
import { Metadata, type IMetadataProvider, type UserInfo } from '@memberjunction/core';
import { RegisterClass } from '@memberjunction/global';
import { IsDatabaseProvider } from '@mj-biz-apps/common-entities/provider-utils';
import {
    UserEmployeePersonSyncService,
    type UserEmployeePersonSyncOptions,
    type UserEmployeePersonSyncReport,
} from './user-employee-person-sync.service.js';

const P_DRY_RUN = 'DryRun';
const P_INCLUDE_EMPLOYEES = 'IncludeEmployees';
const P_SYNC_INACTIVE_STATUS = 'SyncInactiveStatus';

/** Registered ClassFactory DriverClass key for this Action. */
export const SYNC_USERS_EMPLOYEES_TO_PEOPLE_DRIVER_CLASS = 'Common.SyncUsersAndEmployeesToPeople';

type ScalarParamValue = string | number | boolean | null | undefined;

function readScalarParam(params: RunActionParams, name: string): ScalarParamValue {
    const val = params.Params?.find((p) => p.Name?.toLowerCase() === name.toLowerCase())?.Value;
    if (
        val === null ||
        val === undefined ||
        typeof val === 'string' ||
        typeof val === 'number' ||
        typeof val === 'boolean'
    ) {
        return val;
    }
    return String(val);
}

/** Parses boolean action parameter with explicit default when absent or blank. */
export function ParseBooleanActionParam(raw: ScalarParamValue, defaultValue: boolean): boolean {
    if (typeof raw === 'boolean') return raw;
    if (typeof raw === 'number') return raw !== 0;
    if (typeof raw === 'string') {
        const text = raw.trim().toLowerCase();
        if (text === 'true' || text === '1' || text === 'yes') return true;
        if (text === 'false' || text === '0' || text === 'no') return false;
    }
    return defaultValue;
}

function setOutput(params: RunActionParams, name: string, value: string | number | boolean): void {
    const existing = params.Params?.find((p) => p.Name?.toLowerCase() === name.toLowerCase());
    if (existing) {
        existing.Value = value;
        return;
    }
    params.Params = params.Params ?? [];
    params.Params.push({ Name: name, Value: value, Type: 'Output' } as ActionParam);
}

/** Summarizes a {@link UserEmployeePersonSyncReport} into an {@link ActionResultSimple}. */
export function BuildUserEmployeePersonSyncActionResult(
    report: UserEmployeePersonSyncReport,
): ActionResultSimple {
    const mode = report.DryRun ? 'Dry run preview' : 'Sync';
    const summary =
        `${mode} complete: scanned ${report.UsersScanned} active user(s) and ${report.EmployeesScanned} active employee(s); ` +
        `created=${report.Created}, linked=${report.Linked}, updated=${report.Updated}, ` +
        `unchanged=${report.Unchanged}, skipped=${report.Skipped}, conflicts=${report.ConflictCount}, failed=${report.Failed}.`;

    if (report.Failed > 0) {
        return {
            Success: false,
            ResultCode: 'PARTIAL',
            Message: summary,
        };
    }
    if (report.ConflictCount > 0) {
        return {
            Success: true,
            ResultCode: 'COMPLETED_WITH_CONFLICTS',
            Message: summary,
        };
    }
    return {
        Success: true,
        ResultCode: 'SUCCESS',
        Message: summary,
    };
}

@RegisterClass(BaseAction, SYNC_USERS_EMPLOYEES_TO_PEOPLE_DRIVER_CLASS)
export class SyncUsersAndEmployeesToPeopleAction extends BaseAction {
    protected async InternalRunAction(params: RunActionParams): Promise<ActionResultSimple> {
        try {
            return await this.execute(params);
        } catch (error) {
            return {
                Success: false,
                ResultCode: 'ERROR',
                Message: `User/Employee to Person sync failed: ${error instanceof Error ? error.message : String(error)}`,
            };
        }
    }

    private async execute(params: RunActionParams): Promise<ActionResultSimple> {
        if (!params.ContextUser) {
            return {
                Success: false,
                ResultCode: 'VALIDATION_ERROR',
                Message: 'ContextUser is required.',
            };
        }

        const options: UserEmployeePersonSyncOptions = {
            DryRun: ParseBooleanActionParam(readScalarParam(params, P_DRY_RUN), false),
            IncludeEmployees: ParseBooleanActionParam(readScalarParam(params, P_INCLUDE_EMPLOYEES), true),
            SyncInactiveStatus: ParseBooleanActionParam(readScalarParam(params, P_SYNC_INACTIVE_STATUS), true),
        };

        const report = await this.runWithIsolatedProvider(options, params.ContextUser);
        this.writeOutputs(params, report);
        return BuildUserEmployeePersonSyncActionResult(report);
    }

    private async runWithIsolatedProvider(
        options: UserEmployeePersonSyncOptions,
        contextUser: UserInfo,
    ): Promise<UserEmployeePersonSyncReport> {
        const shared: IMetadataProvider = Metadata.Provider;
        const service = new UserEmployeePersonSyncService();

        if (IsDatabaseProvider(shared)) {
            const own = await shared.CreateIndependentInstance();
            try {
                return await service.Run(options, own, contextUser);
            } finally {
                await own.ReleaseIndependentInstance();
            }
        }
        return await service.Run(options, shared, contextUser);
    }

    private writeOutputs(params: RunActionParams, report: UserEmployeePersonSyncReport): void {
        setOutput(params, 'UsersScanned', report.UsersScanned);
        setOutput(params, 'EmployeesScanned', report.EmployeesScanned);
        setOutput(params, 'Created', report.Created);
        setOutput(params, 'Linked', report.Linked);
        setOutput(params, 'Updated', report.Updated);
        setOutput(params, 'Unchanged', report.Unchanged);
        setOutput(params, 'Skipped', report.Skipped);
        setOutput(params, 'Conflicts', report.ConflictCount);
        setOutput(params, 'Failed', report.Failed);
        setOutput(
            params,
            'Report',
            JSON.stringify({
                DryRun: report.DryRun,
                EmployeesEntityAvailable: report.EmployeesEntityAvailable,
                Conflicts: report.Conflicts,
                Skipped: report.SkippedEntries,
                Errors: report.Errors,
                PlannedActions: report.PlannedActions,
                Notes: report.Notes,
            }),
        );
    }
}

export function LoadSyncUsersAndEmployeesToPeopleAction(): void {
    void SyncUsersAndEmployeesToPeopleAction;
}
