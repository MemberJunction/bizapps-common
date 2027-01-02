import { BaseEntity, RunView, type EntitySaveOptions } from '@memberjunction/core';
import { EscapeSQLString, RegisterClass, UUIDsEqual } from '@memberjunction/global';
import { ConsumeActivityWithdrawal } from '@mj-biz-apps/common-entities/dist/activity-withdrawal-save.js';
import { CommonEngine, IsWithdrawnActivity, mjBizAppsCommonActivityEntity } from '@mj-biz-apps/common-entities';
import { MetadataOf, NormalizeStored, ReadOwnStoredRow, RefuseSave } from './entity-guards.js';

/** M2: Uniform ASCII-only whitespace trim + ASCII A-Z lowercase matching SQL Server, PG, and ICalUIDKey. */
function normalizeAsciiICalUID(value: string): string {
    return value
        .replace(/^[ \t\r\n]+|[ \t\r\n]+$/g, '')
        .replace(/[A-Z]/g, (c) => c.toLowerCase());
}

/**
 * Server-side Activity (#395).
 *
 * `LoggedByUserID` says who logged an activity, and the row-level security on Private activities
 * shows them to that user. So it is never taken from the caller: a create stamps the saving user,
 * whatever value was sent, and an update may not change it. Both writers in Activity Sync already
 * stamp the saving user, so they behave the same as before; a direct API save now does too.
 *
 * The update check compares with the stored row, read as the saving user, so a client that
 * hydrates the update from its own old values cannot hide a change.
 */
@RegisterClass(BaseEntity, 'MJ_BizApps_Common: Activities')
export class ActivityEntityServer extends mjBizAppsCommonActivityEntity {
    public override async Save(options?: EntitySaveOptions): Promise<boolean> {
        // Reserve the entire namespace on creates and updates, regardless of
        // client-supplied old values, dirty flags, user role or save options.
        if (IsWithdrawnActivity(this.ExternalID?.trimStart().toLowerCase()) && !ConsumeActivityWithdrawal(this, options)) {
            return RefuseSave(this, 'The withdrawn: ExternalID prefix is reserved for Activity Sync withdrawal.');
        }
        const refusal = await this.stampLogger();
        if (refusal) return RefuseSave(this, refusal);
        // Canonicalize ICalUID via ASCII-only trim/lowercase and enforce Meeting-only ICalUID invariant
        // at the entity persistence boundary so direct ORM/GraphQL writes cannot place ICalUID on non-Meeting rows (M2).
        const hasICalField = this.EntityInfo?.Fields?.some((f) => f.CodeName === 'ICalUID');
        if (hasICalField && typeof this.ICalUID === 'string') {
            const normalized = normalizeAsciiICalUID(this.ICalUID);
            this.ICalUID = normalized.length > 0 ? normalized : null;
        }
        if (hasICalField && this.ICalUID) {
            const typeCheck = await this.verifyMeetingActivityTypeForICalUID();
            if (typeCheck) return RefuseSave(this, typeCheck);
        }
        const meaningfulnessError = this.normalizeAndValidateMeaningfulnessFields();
        if (meaningfulnessError) return RefuseSave(this, meaningfulnessError);
        return super.Save(options);
    }

    /**
     * Enforces [0.00, 5.00] bounds on `MeaningfulnessScore`, normalizes `MeaningfulnessReason`
     * to a single trimmed line <= 250 characters, and stamps `MeaningfulnessScoredAt` when
     * a score is written or updated without an explicit timestamp.
     */
    private normalizeAndValidateMeaningfulnessFields(): string | null {
        // Guard for hosts/test stubs whose EntityInfo metadata does not yet include the new columns (rolling upgrades).
        const fields = this.EntityInfo?.Fields;
        if (!fields || !fields.some((f) => f.CodeName === 'MeaningfulnessScore')) {
            return null;
        }

        if (this.MeaningfulnessScore != null) {
            const score = this.MeaningfulnessScore;
            if (typeof score !== 'number' || !Number.isFinite(score) || score < 0 || score > 5) {
                return 'MeaningfulnessScore must be a finite number between 0.00 and 5.00.';
            }
            this.MeaningfulnessScore = Math.round(score * 100) / 100;

            const scoreDirty = this.GetFieldByName?.('MeaningfulnessScore')?.Dirty === true;
            const scoredAtDirty = this.GetFieldByName?.('MeaningfulnessScoredAt')?.Dirty === true;
            if (
                fields.some((f) => f.CodeName === 'MeaningfulnessScoredAt') &&
                (this.MeaningfulnessScoredAt == null || (scoreDirty && !scoredAtDirty))
            ) {
                this.MeaningfulnessScoredAt = new Date();
            }
        }

        if (fields.some((f) => f.CodeName === 'MeaningfulnessReason') && typeof this.MeaningfulnessReason === 'string') {
            const collapsed = this.MeaningfulnessReason.replace(/[\r\n\t]+/g, ' ').replace(/\s{2,}/g, ' ').trim();
            if (collapsed.length === 0) {
                this.MeaningfulnessReason = null;
            } else if (collapsed.length > 250) {
                return 'MeaningfulnessReason must be at most 250 characters.';
            } else {
                this.MeaningfulnessReason = collapsed;
            }
        }

        return null;
    }

    private async verifyMeetingActivityTypeForICalUID(): Promise<string | null> {
        const provider = MetadataOf(this);
        const user = this.ActiveUser;
        if (!provider || !user || !this.ActivityTypeID) {
            return 'ICalUID requires a verified Meeting ActivityType and active user context.';
        }
        // M3 + L2: Prefer provider-certified CommonEngine O(1) taxonomy lookup before issuing a per-save RunView!
        const engine = CommonEngine.Instance;
        if (engine?.IsConfiguredFor(provider, user)) {
            const cached = engine.GetActivityTypeByID(this.ActivityTypeID);
            if (cached) {
                return cached.Code?.trim().toLowerCase() === 'meeting'
                    ? null
                    : 'ICalUID may only be set on Meeting activities.';
            }
        }
        const res = await RunView.FromMetadataProvider(provider).RunView<{ Code: string }>(
            {
                EntityName: 'MJ_BizApps_Common: Activity Types',
                ExtraFilter: `ID = '${EscapeSQLString(this.ActivityTypeID)}'`,
                Fields: ['Code'],
                MaxRows: 1,
                ResultType: 'simple',
                CacheLocal: false,
            },
            user,
        );
        if (!res?.Success || !res.Results || res.Results.length !== 1) {
            return 'Could not verify ActivityType for ICalUID; save refused.';
        }
        const code = res.Results[0]?.Code?.trim().toLowerCase();
        if (code !== 'meeting') {
            return 'ICalUID may only be set on Meeting activities.';
        }
        return null;
    }

    /** Stamps the logger on a create; on an update, returns why the save is refused, if it is. */
    private async stampLogger(): Promise<string | null> {
        const user = this.ActiveUser;
        if (!user) return 'An Activity can only be saved with a known user, who is recorded as its logger.';
        if (!this.IsSaved) {
            this.LoggedByUserID = user.ID;
            return null;
        }
        const stored = await ReadOwnStoredRow(this, ['LoggedByUserID'], user);
        const storedLogger = stored ? NormalizeStored(stored.LoggedByUserID) : null;
        if (storedLogger === null) {
            return 'The stored Activity could not be read, so the save was refused.';
        }
        if (!UUIDsEqual(storedLogger, this.LoggedByUserID)) {
            return 'LoggedByUserID cannot be changed: it records the user who logged the activity.';
        }
        return null;
    }
}
