/**
 * Copyright (c) MemberJunction.com
 * SPDX-License-Identifier: BUSL-1.1
 *
 * Opt-in, strictly one-way synchronization service that links and provisions
 * `MJ_BizApps_Common: People` records from active `MJ: Users` (and optionally
 * `MJ: Employees` when present and readable).
 *
 * Safety invariants:
 * - Never creates, modifies, or deactivates `MJ: Users` or `MJ: Employees`.
 * - Never duplicates existing `People` records: matches by `LinkedUserID` first,
 *   then by `User.LinkedEntityID`/`LinkedEntityRecordID` (People or IS-A subtype),
 *   then by normalized email (`Person.Email` / `Person.PrimaryEmail`).
 * - Conflict-safe: when multiple `People` share an email, when multiple active
 *   unlinked users/employees share an email, or when a matched `Person` is already
 *   linked to a different user, the record is skipped and reported clearly instead
 *   of guessing.
 * - Idempotent: running twice over unchanged inputs performs zero writes on the
 *   second run.
 * - Supports `DryRun: true` to preview every planned action and conflict with zero
 *   database mutations.
 */
import {
    RunView,
    type IMetadataProvider,
    type RunViewParams,
    type UserInfo,
} from '@memberjunction/core';
import {
    IsValidUUID,
    NormalizeUUID,
    UUIDsEqual,
} from '@memberjunction/global';
import {
    LinkedPersonRecordID,
    PEOPLE_ENTITY,
    type mjBizAppsCommonPersonEntity,
} from '@mj-biz-apps/common-entities';
import { SYSTEM_USER_ID } from '@mj-biz-apps/common-core-entities-server';

const USERS_ENTITY = 'MJ: Users';
const EMPLOYEES_ENTITY = 'MJ: Employees';

/** MemberJunction built-in anonymous service principal; never synced to People. */
export const ANONYMOUS_USER_ID = '273910DF-28F1-45C1-A8F8-6E9AD8E5F008';

/** Default page size for batched RunViews snapshot loading. */
const DEFAULT_PAGE_SIZE = 5000;

/** Status union derived directly from the generated Person entity. */
export type SyncPersonStatus = mjBizAppsCommonPersonEntity['Status'];

/** Lightweight `RunView` (`ResultType: 'simple'`) projection of `MJ: Users`. */
export interface SyncUserRow {
    ID: string;
    Name: string | null;
    FirstName: string | null;
    LastName: string | null;
    Title: string | null;
    Email: string | null;
    IsActive: boolean;
    IsTemplate: boolean;
    EmployeeID: string | null;
    LinkedEntityID: string | null;
    LinkedEntityRecordID: string | null;
}

/** Lightweight `RunView` (`ResultType: 'simple'`) projection of `MJ: Employees`. */
export interface SyncEmployeeRow {
    ID: string;
    FirstName: string | null;
    LastName: string | null;
    Title: string | null;
    Email: string | null;
    Phone: string | null;
    Active: boolean;
}

/** Lightweight `RunView` (`ResultType: 'simple'`) projection of `MJ_BizApps_Common: People`. */
export interface SyncPersonRow {
    ID: string;
    FirstName: string | null;
    LastName: string | null;
    Title: string | null;
    Email: string | null;
    PrimaryEmail: string | null;
    Phone: string | null;
    LinkedUserID: string | null;
    Status: SyncPersonStatus;
}

/** Options controlling one execution of {@link UserEmployeePersonSyncService}. */
export interface UserEmployeePersonSyncOptions {
    /** Preview planned creates/links/updates/conflicts without writing any Person rows. Default `false`. */
    DryRun?: boolean;
    /** Also scan active `MJ: Employees` (when entity exists and caller has CanRead). Default `true`. */
    IncludeEmployees?: boolean;
    /** Keep linked `People.Status` (`Active`/`Inactive`) aligned with User active status (never overwriting `Deceased`). Default `true`. */
    SyncInactiveStatus?: boolean;
    /** Optional upper bound on rows fetched per entity page (defaults to 5000, paginated automatically). */
    PageSize?: number;
    /** Optional explicit system user ID override (defaults to MJ's `SYSTEM_USER_ID`). */
    SystemUserID?: string;
}

/** Machine-readable conflict codes emitted when ambiguity or conflicting links prevent a safe write. */
export type SyncConflictCode =
    | 'AMBIGUOUS_EMAIL_MATCH'
    | 'DUPLICATE_USER_EMAIL'
    | 'DUPLICATE_EMPLOYEE_EMAIL'
    | 'PERSON_ALREADY_LINKED_TO_OTHER_USER'
    | 'MULTIPLE_PEOPLE_FOR_USER'
    | 'MISSING_IDENTITY';

/** Structured record describing why a user or employee was skipped due to conflict or missing identity. */
export interface SyncConflictEntry {
    Code: SyncConflictCode;
    SourceKind: 'User' | 'Employee';
    SourceID: string;
    Email: string | null;
    CandidatePersonIDs?: string[];
    Message: string;
}

/** Minimal patch payload applied to an existing or new `MJ_BizApps_Common: People` record. */
export interface SyncPersonPatch {
    FirstName?: string;
    LastName?: string;
    Email?: string;
    Title?: string;
    Phone?: string;
    LinkedUserID?: string | null;
    Status?: SyncPersonStatus;
}

/** One deterministic planned write produced by {@link PlanUserEmployeePersonSync}. */
export interface SyncPlannedAction {
    Operation: 'create' | 'link' | 'update';
    SourceKind: 'User' | 'Employee';
    SourceID: string;
    PersonID: string | null;
    MatchStrategy: 'linked_user_id' | 'user_linked_entity' | 'normalized_email' | 'created';
    Patch: SyncPersonPatch;
}

/** Failure captured when saving a single planned Person write. */
export interface SyncFailureEntry {
    Operation: SyncPlannedAction['Operation'];
    SourceKind: SyncPlannedAction['SourceKind'];
    SourceID: string;
    PersonID: string | null;
    Message: string;
}

/** Full output of the pure sync planner before any writes are executed. */
export interface UserEmployeePersonSyncPlan {
    UsersScanned: number;
    EmployeesScanned: number;
    PlannedActions: SyncPlannedAction[];
    UnchangedCount: number;
    SkippedCount: number;
    Conflicts: SyncConflictEntry[];
}

/** Final execution report returned by {@link UserEmployeePersonSyncService.Run}. */
export interface UserEmployeePersonSyncReport {
    DryRun: boolean;
    EmployeesEntityAvailable: boolean;
    UsersScanned: number;
    EmployeesScanned: number;
    Created: number;
    Linked: number;
    Updated: number;
    Unchanged: number;
    Skipped: number;
    ConflictCount: number;
    Failed: number;
    Conflicts: SyncConflictEntry[];
    Errors: SyncFailureEntry[];
    PlannedActions: SyncPlannedAction[];
    Notes: string[];
}

/** Pure planner inputs (decoupled from RunView for deterministic unit testing). */
export interface PlanUserEmployeePersonSyncInput {
    Users: readonly SyncUserRow[];
    Employees: readonly SyncEmployeeRow[];
    People: readonly SyncPersonRow[];
    Provider: IMetadataProvider;
    Options?: UserEmployeePersonSyncOptions;
}

/** Normalizes an email address for deterministic case-insensitive matching; returns null when unusable. */
export function NormalizeSyncEmail(raw: string | null | undefined): string | null {
    if (typeof raw !== 'string') return null;
    const trimmed = raw.trim().toLowerCase();
    if (trimmed.length === 0) return null;
    const at = trimmed.indexOf('@');
    if (at <= 0 || at === trimmed.length - 1 || trimmed.indexOf('@', at + 1) !== -1) {
        return null;
    }
    return trimmed;
}

function cleanText(raw: string | null | undefined, maxLen: number): string | null {
    if (typeof raw !== 'string') return null;
    const trimmed = raw.trim();
    if (trimmed.length === 0) return null;
    return trimmed.length > maxLen ? trimmed.slice(0, maxLen) : trimmed;
}

function capitalizeToken(token: string): string {
    if (token.length === 0) return token;
    return token.charAt(0).toUpperCase() + token.slice(1);
}

/**
 * Derives non-empty `FirstName` and `LastName` values for creating a `People` record.
 * `Person.FirstName` and `Person.LastName` are both `NOT NULL` columns (`nvarchar(100)`).
 */
export function DerivePersonNameParts(
    user: Pick<SyncUserRow, 'FirstName' | 'LastName' | 'Name' | 'Email'> | null,
    employee: Pick<SyncEmployeeRow, 'FirstName' | 'LastName' | 'Email'> | null,
): { FirstName: string; LastName: string } | null {
    let first = cleanText(user?.FirstName, 100) ?? cleanText(employee?.FirstName, 100);
    let last = cleanText(user?.LastName, 100) ?? cleanText(employee?.LastName, 100);

    if (!first || !last) {
        const display = cleanText(user?.Name, 200);
        if (display) {
            const parts = display.split(/\s+/).filter((p) => p.length > 0);
            if (!first && parts.length > 0) {
                first = parts[0].slice(0, 100);
            }
            if (!last && parts.length > 1) {
                last = parts.slice(1).join(' ').slice(0, 100);
            }
        }
    }

    if (!first) {
        const email = NormalizeSyncEmail(user?.Email) ?? NormalizeSyncEmail(employee?.Email);
        if (email) {
            const local = email.slice(0, email.indexOf('@'));
            const tokens = local.split(/[._+-]+/).filter((t) => t.length > 0);
            if (tokens.length > 0) {
                first = capitalizeToken(tokens[0]).slice(0, 100);
                if (!last && tokens.length > 1) {
                    last = capitalizeToken(tokens.slice(1).join(' ')).slice(0, 100);
                }
            }
        }
    }

    if (!first) return null;
    return { FirstName: first, LastName: last ?? '' };
}

function isExcludedSystemOrTemplateUser(user: SyncUserRow, systemUserId: string): boolean {
    if (user.IsTemplate) return true;
    if (IsValidUUID(systemUserId) && UUIDsEqual(user.ID, systemUserId)) return true;
    if (UUIDsEqual(user.ID, ANONYMOUS_USER_ID)) return true;
    return false;
}

interface PeopleIndex {
    byId: Map<string, SyncPersonRow>;
    byLinkedUserId: Map<string, SyncPersonRow[]>;
    byEmail: Map<string, SyncPersonRow[]>;
}

function buildPeopleIndex(people: readonly SyncPersonRow[]): PeopleIndex {
    const byId = new Map<string, SyncPersonRow>();
    const byLinkedUserId = new Map<string, SyncPersonRow[]>();
    const byEmail = new Map<string, SyncPersonRow[]>();

    for (const person of people) {
        if (!IsValidUUID(person.ID)) continue;
        const pid = NormalizeUUID(person.ID);
        byId.set(pid, person);

        if (person.LinkedUserID && IsValidUUID(person.LinkedUserID)) {
            const uid = NormalizeUUID(person.LinkedUserID);
            const list = byLinkedUserId.get(uid) ?? [];
            list.push(person);
            byLinkedUserId.set(uid, list);
        }

        const emails = new Set<string>();
        const directEmail = NormalizeSyncEmail(person.Email);
        const primaryEmail = NormalizeSyncEmail(person.PrimaryEmail);
        if (directEmail) emails.add(directEmail);
        if (primaryEmail) emails.add(primaryEmail);

        for (const email of emails) {
            const list = byEmail.get(email) ?? [];
            list.push(person);
            byEmail.set(email, list);
        }
    }

    return { byId, byLinkedUserId, byEmail };
}

interface EmployeesIndex {
    byId: Map<string, SyncEmployeeRow>;
    activeByEmail: Map<string, SyncEmployeeRow[]>;
}

function buildEmployeesIndex(employees: readonly SyncEmployeeRow[]): EmployeesIndex {
    const byId = new Map<string, SyncEmployeeRow>();
    const activeByEmail = new Map<string, SyncEmployeeRow[]>();

    for (const emp of employees) {
        if (!IsValidUUID(emp.ID)) continue;
        byId.set(NormalizeUUID(emp.ID), emp);
        if (emp.Active) {
            const email = NormalizeSyncEmail(emp.Email);
            if (email) {
                const list = activeByEmail.get(email) ?? [];
                list.push(emp);
                activeByEmail.set(email, list);
            }
        }
    }

    return { byId, activeByEmail };
}

function findEmployeeForUser(user: SyncUserRow, empIndex: EmployeesIndex): SyncEmployeeRow | null {
    if (user.EmployeeID && IsValidUUID(user.EmployeeID)) {
        const direct = empIndex.byId.get(NormalizeUUID(user.EmployeeID));
        if (direct) return direct;
    }
    const email = NormalizeSyncEmail(user.Email);
    if (email) {
        const matches = empIndex.activeByEmail.get(email);
        if (matches && matches.length === 1) {
            return matches[0];
        }
    }
    return null;
}

function buildPersonUpdatePatch(
    person: SyncPersonRow,
    desired: {
        FirstName: string | null;
        LastName: string | null;
        Email: string | null;
        Title: string | null;
        Phone: string | null;
        LinkedUserID?: string;
        TargetStatus?: SyncPersonStatus;
    },
    syncInactiveStatus: boolean,
): SyncPersonPatch {
    const patch: SyncPersonPatch = {};

    if (desired.LinkedUserID && !UUIDsEqual(person.LinkedUserID, desired.LinkedUserID)) {
        patch.LinkedUserID = desired.LinkedUserID;
    }

    if (desired.Email) {
        const currentNorm = NormalizeSyncEmail(person.Email);
        const desiredNorm = NormalizeSyncEmail(desired.Email);
        if (desiredNorm && currentNorm !== desiredNorm) {
            patch.Email = desired.Email;
        }
    }

    if (syncInactiveStatus && desired.TargetStatus) {
        // Never overwrite Deceased status automatically.
        if (person.Status !== 'Deceased' && person.Status !== desired.TargetStatus) {
            patch.Status = desired.TargetStatus;
        }
    }

    // Preserve curated names/titles/phones on existing People; only backfill blank values.
    if (!cleanText(person.FirstName, 100) && desired.FirstName) {
        patch.FirstName = desired.FirstName;
    }
    if (!cleanText(person.LastName, 100) && desired.LastName) {
        patch.LastName = desired.LastName;
    }
    if (!cleanText(person.Title, 200) && desired.Title) {
        patch.Title = desired.Title;
    }
    if (!cleanText(person.Phone, 50) && desired.Phone) {
        patch.Phone = desired.Phone;
    }

    return patch;
}

function hasPatchKeys(patch: SyncPersonPatch): boolean {
    return Object.keys(patch).length > 0;
}

interface PlannerState {
    peopleIndex: PeopleIndex;
    empIndex: EmployeesIndex;
    provider: IMetadataProvider;
    syncInactiveStatus: boolean;
    claimedPersonIds: Set<string>;
    coveredEmployeeIds: Set<string>;
    plannedActions: SyncPlannedAction[];
    conflicts: SyncConflictEntry[];
    unchangedCount: number;
    skippedCount: number;
}

function countActiveUnlinkedUserEmails(
    activeUsers: readonly SyncUserRow[],
    peopleIndex: PeopleIndex,
    empIndex: EmployeesIndex,
    provider: IMetadataProvider,
): Map<string, number> {
    const counts = new Map<string, number>();
    for (const user of activeUsers) {
        const linkedPeople = peopleIndex.byLinkedUserId.get(NormalizeUUID(user.ID));
        if (linkedPeople && linkedPeople.length > 0) continue;
        const explicitPersonId = LinkedPersonRecordID(user, provider);
        if (explicitPersonId && peopleIndex.byId.has(NormalizeUUID(explicitPersonId))) continue;

        const emp = findEmployeeForUser(user, empIndex);
        const normEmail = NormalizeSyncEmail(user.Email) ?? NormalizeSyncEmail(emp?.Email);
        if (normEmail) {
            counts.set(normEmail, (counts.get(normEmail) ?? 0) + 1);
        }
    }
    return counts;
}

function resolvePersonForActiveUser(
    user: SyncUserRow,
    normEmail: string | null,
    duplicateUserEmailCounts: ReadonlyMap<string, number>,
    state: PlannerState,
): { person: SyncPersonRow | null; strategy: SyncPlannedAction['MatchStrategy']; conflict?: SyncConflictEntry } {
    const uidKey = NormalizeUUID(user.ID);
    const byLinked = state.peopleIndex.byLinkedUserId.get(uidKey) ?? [];
    if (byLinked.length > 1) {
        return {
            person: null,
            strategy: 'linked_user_id',
            conflict: {
                Code: 'MULTIPLE_PEOPLE_FOR_USER',
                SourceKind: 'User',
                SourceID: user.ID,
                Email: normEmail,
                CandidatePersonIDs: byLinked.map((p) => p.ID),
                Message: `User '${user.ID}' is already linked to ${byLinked.length} People records; skipping to avoid ambiguous updates.`,
            },
        };
    }
    if (byLinked.length === 1) {
        return { person: byLinked[0], strategy: 'linked_user_id' };
    }

    const explicitPersonId = LinkedPersonRecordID(user, state.provider);
    if (explicitPersonId) {
        const explicitPerson = state.peopleIndex.byId.get(NormalizeUUID(explicitPersonId));
        if (explicitPerson) {
            if (explicitPerson.LinkedUserID && !UUIDsEqual(explicitPerson.LinkedUserID, user.ID)) {
                return {
                    person: null,
                    strategy: 'user_linked_entity',
                    conflict: {
                        Code: 'PERSON_ALREADY_LINKED_TO_OTHER_USER',
                        SourceKind: 'User',
                        SourceID: user.ID,
                        Email: normEmail,
                        CandidatePersonIDs: [explicitPerson.ID],
                        Message: `User '${user.ID}' references Person '${explicitPerson.ID}', which is already linked to user '${explicitPerson.LinkedUserID}'.`,
                    },
                };
            }
            return { person: explicitPerson, strategy: 'user_linked_entity' };
        }
    }

    if (normEmail) {
        if ((duplicateUserEmailCounts.get(normEmail) ?? 0) > 1) {
            return {
                person: null,
                strategy: 'normalized_email',
                conflict: {
                    Code: 'DUPLICATE_USER_EMAIL',
                    SourceKind: 'User',
                    SourceID: user.ID,
                    Email: normEmail,
                    Message: `Multiple active unlinked MJ: Users share email '${normEmail}'; skipping user '${user.ID}' instead of guessing.`,
                },
            };
        }

        const emailMatches = state.peopleIndex.byEmail.get(normEmail) ?? [];
        if (emailMatches.length > 1) {
            return {
                person: null,
                strategy: 'normalized_email',
                conflict: {
                    Code: 'AMBIGUOUS_EMAIL_MATCH',
                    SourceKind: 'User',
                    SourceID: user.ID,
                    Email: normEmail,
                    CandidatePersonIDs: emailMatches.map((p) => p.ID),
                    Message: `${emailMatches.length} People records share email '${normEmail}'; skipping user '${user.ID}' instead of guessing.`,
                },
            };
        }
        if (emailMatches.length === 1) {
            const candidate = emailMatches[0];
            if (candidate.LinkedUserID && !UUIDsEqual(candidate.LinkedUserID, user.ID)) {
                return {
                    person: null,
                    strategy: 'normalized_email',
                    conflict: {
                        Code: 'PERSON_ALREADY_LINKED_TO_OTHER_USER',
                        SourceKind: 'User',
                        SourceID: user.ID,
                        Email: normEmail,
                        CandidatePersonIDs: [candidate.ID],
                        Message: `Person '${candidate.ID}' matched by email '${normEmail}' is already linked to user '${candidate.LinkedUserID}'.`,
                    },
                };
            }
            return { person: candidate, strategy: 'normalized_email' };
        }
    }

    return { person: null, strategy: 'created' };
}

function planActiveUser(
    user: SyncUserRow,
    duplicateUserEmailCounts: ReadonlyMap<string, number>,
    state: PlannerState,
): void {
    const emp = findEmployeeForUser(user, state.empIndex);
    if (emp) {
        state.coveredEmployeeIds.add(NormalizeUUID(emp.ID));
    }

    const rawEmail = cleanText(user.Email, 255) ?? cleanText(emp?.Email, 255);
    const normEmail = NormalizeSyncEmail(rawEmail);
    const resolution = resolvePersonForActiveUser(user, normEmail, duplicateUserEmailCounts, state);

    if (resolution.conflict) {
        state.conflicts.push(resolution.conflict);
        state.skippedCount++;
        return;
    }

    const nameParts = DerivePersonNameParts(user, emp);
    const desiredTitle = cleanText(user.Title, 200) ?? cleanText(emp?.Title, 200);
    const desiredPhone = cleanText(emp?.Phone, 50);

    if (resolution.person) {
        const pidKey = NormalizeUUID(resolution.person.ID);
        if (state.claimedPersonIds.has(pidKey)) {
            state.conflicts.push({
                Code: 'PERSON_ALREADY_LINKED_TO_OTHER_USER',
                SourceKind: 'User',
                SourceID: user.ID,
                Email: normEmail,
                CandidatePersonIDs: [resolution.person.ID],
                Message: `Person '${resolution.person.ID}' was already matched by another user in this sync run.`,
            });
            state.skippedCount++;
            return;
        }
        state.claimedPersonIds.add(pidKey);

        const patch = buildPersonUpdatePatch(
            resolution.person,
            {
                FirstName: nameParts?.FirstName ?? null,
                LastName: nameParts?.LastName ?? null,
                Email: normEmail ? (rawEmail ?? normEmail) : null,
                Title: desiredTitle,
                Phone: desiredPhone,
                LinkedUserID: user.ID,
                TargetStatus: 'Active',
            },
            state.syncInactiveStatus,
        );

        if (!hasPatchKeys(patch)) {
            state.unchangedCount++;
            return;
        }

        const isNewLink = patch.LinkedUserID !== undefined;
        state.plannedActions.push({
            Operation: isNewLink ? 'link' : 'update',
            SourceKind: 'User',
            SourceID: user.ID,
            PersonID: resolution.person.ID,
            MatchStrategy: resolution.strategy,
            Patch: patch,
        });
        return;
    }

    // No existing Person — create one only if we have usable identity data.
    if (!normEmail || !nameParts) {
        state.conflicts.push({
            Code: 'MISSING_IDENTITY',
            SourceKind: 'User',
            SourceID: user.ID,
            Email: normEmail,
            Message: `Active user '${user.ID}' has no valid email or derivable name; skipping Person creation.`,
        });
        state.skippedCount++;
        return;
    }

    const createPatch: SyncPersonPatch = {
        FirstName: nameParts.FirstName,
        LastName: nameParts.LastName,
        Email: rawEmail ?? normEmail,
        LinkedUserID: user.ID,
        Status: 'Active',
    };
    if (desiredTitle) createPatch.Title = desiredTitle;
    if (desiredPhone) createPatch.Phone = desiredPhone;

    state.plannedActions.push({
        Operation: 'create',
        SourceKind: 'User',
        SourceID: user.ID,
        PersonID: null,
        MatchStrategy: 'created',
        Patch: createPatch,
    });
}

function planInactiveUser(user: SyncUserRow, state: PlannerState): void {
    if (!state.syncInactiveStatus) return;
    const linked = state.peopleIndex.byLinkedUserId.get(NormalizeUUID(user.ID)) ?? [];
    if (linked.length === 0) return;
    if (linked.length > 1) {
        state.conflicts.push({
            Code: 'MULTIPLE_PEOPLE_FOR_USER',
            SourceKind: 'User',
            SourceID: user.ID,
            Email: NormalizeSyncEmail(user.Email),
            CandidatePersonIDs: linked.map((p) => p.ID),
            Message: `Inactive user '${user.ID}' is linked to ${linked.length} People records; skipping status sync.`,
        });
        state.skippedCount++;
        return;
    }
    const person = linked[0];
    const pidKey = NormalizeUUID(person.ID);
    if (state.claimedPersonIds.has(pidKey)) return;
    state.claimedPersonIds.add(pidKey);

    if (person.Status === 'Active') {
        state.plannedActions.push({
            Operation: 'update',
            SourceKind: 'User',
            SourceID: user.ID,
            PersonID: person.ID,
            MatchStrategy: 'linked_user_id',
            Patch: { Status: 'Inactive' },
        });
    } else {
        state.unchangedCount++;
    }
}

function planUnlinkedActiveEmployees(
    employees: readonly SyncEmployeeRow[],
    activeUserEmails: ReadonlySet<string>,
    state: PlannerState,
): void {
    const candidates: SyncEmployeeRow[] = [];
    const emailCounts = new Map<string, number>();

    for (const emp of employees) {
        if (!emp.Active || !IsValidUUID(emp.ID)) continue;
        if (state.coveredEmployeeIds.has(NormalizeUUID(emp.ID))) continue;
        const normEmail = NormalizeSyncEmail(emp.Email);
        if (normEmail && activeUserEmails.has(normEmail)) continue;

        candidates.push(emp);
        if (normEmail) {
            emailCounts.set(normEmail, (emailCounts.get(normEmail) ?? 0) + 1);
        }
    }

    for (const emp of candidates) {
        const rawEmail = cleanText(emp.Email, 255);
        const normEmail = NormalizeSyncEmail(rawEmail);

        if (!normEmail) {
            state.conflicts.push({
                Code: 'MISSING_IDENTITY',
                SourceKind: 'Employee',
                SourceID: emp.ID,
                Email: null,
                Message: `Active employee '${emp.ID}' has no valid email address; skipping Person sync.`,
            });
            state.skippedCount++;
            continue;
        }

        if ((emailCounts.get(normEmail) ?? 0) > 1) {
            state.conflicts.push({
                Code: 'DUPLICATE_EMPLOYEE_EMAIL',
                SourceKind: 'Employee',
                SourceID: emp.ID,
                Email: normEmail,
                Message: `Multiple active unlinked MJ: Employees share email '${normEmail}'; skipping employee '${emp.ID}'.`,
            });
            state.skippedCount++;
            continue;
        }

        const matches = state.peopleIndex.byEmail.get(normEmail) ?? [];
        if (matches.length > 1) {
            state.conflicts.push({
                Code: 'AMBIGUOUS_EMAIL_MATCH',
                SourceKind: 'Employee',
                SourceID: emp.ID,
                Email: normEmail,
                CandidatePersonIDs: matches.map((p) => p.ID),
                Message: `${matches.length} People records share email '${normEmail}'; skipping employee '${emp.ID}' instead of guessing.`,
            });
            state.skippedCount++;
            continue;
        }

        const nameParts = DerivePersonNameParts(null, emp);
        const desiredTitle = cleanText(emp.Title, 200);
        const desiredPhone = cleanText(emp.Phone, 50);

        if (matches.length === 1) {
            const person = matches[0];
            const pidKey = NormalizeUUID(person.ID);
            if (state.claimedPersonIds.has(pidKey)) {
                state.unchangedCount++;
                continue;
            }
            state.claimedPersonIds.add(pidKey);

            const patch = buildPersonUpdatePatch(
                person,
                {
                    FirstName: nameParts?.FirstName ?? null,
                    LastName: nameParts?.LastName ?? null,
                    Email: rawEmail ?? normEmail,
                    Title: desiredTitle,
                    Phone: desiredPhone,
                    TargetStatus: 'Active',
                },
                state.syncInactiveStatus,
            );
            if (!hasPatchKeys(patch)) {
                state.unchangedCount++;
            } else {
                state.plannedActions.push({
                    Operation: 'update',
                    SourceKind: 'Employee',
                    SourceID: emp.ID,
                    PersonID: person.ID,
                    MatchStrategy: 'normalized_email',
                    Patch: patch,
                });
            }
            continue;
        }

        if (!nameParts) {
            state.conflicts.push({
                Code: 'MISSING_IDENTITY',
                SourceKind: 'Employee',
                SourceID: emp.ID,
                Email: normEmail,
                Message: `Active employee '${emp.ID}' has no derivable name; skipping Person creation.`,
            });
            state.skippedCount++;
            continue;
        }

        const createPatch: SyncPersonPatch = {
            FirstName: nameParts.FirstName,
            LastName: nameParts.LastName,
            Email: rawEmail ?? normEmail,
            LinkedUserID: null,
            Status: 'Active',
        };
        if (desiredTitle) createPatch.Title = desiredTitle;
        if (desiredPhone) createPatch.Phone = desiredPhone;

        state.plannedActions.push({
            Operation: 'create',
            SourceKind: 'Employee',
            SourceID: emp.ID,
            PersonID: null,
            MatchStrategy: 'created',
            Patch: createPatch,
        });
    }
}

/**
 * Pure, deterministic sync planner. Given snapshots of Users, Employees, and People,
 * computes the exact set of creates, links, updates, unchanged counts, and conflicts
 * without performing any I/O.
 */
export function PlanUserEmployeePersonSync(input: PlanUserEmployeePersonSyncInput): UserEmployeePersonSyncPlan {
    const options = input.Options ?? {};
    const includeEmployees = options.IncludeEmployees !== false;
    const syncInactiveStatus = options.SyncInactiveStatus !== false;
    const systemUserId = options.SystemUserID ?? SYSTEM_USER_ID;

    const peopleIndex = buildPeopleIndex(input.People);
    const employeesToScan = includeEmployees ? input.Employees : [];
    const empIndex = buildEmployeesIndex(employeesToScan);

    const eligibleUsers = input.Users.filter(
        (u) => IsValidUUID(u.ID) && !isExcludedSystemOrTemplateUser(u, systemUserId),
    );
    const activeUsers = eligibleUsers.filter((u) => u.IsActive);
    const inactiveUsers = eligibleUsers.filter((u) => !u.IsActive);

    const duplicateUserEmailCounts = countActiveUnlinkedUserEmails(
        activeUsers,
        peopleIndex,
        empIndex,
        input.Provider,
    );

    const activeUserEmails = new Set<string>();
    for (const u of activeUsers) {
        const email = NormalizeSyncEmail(u.Email);
        if (email) activeUserEmails.add(email);
    }

    const state: PlannerState = {
        peopleIndex,
        empIndex,
        provider: input.Provider,
        syncInactiveStatus,
        claimedPersonIds: new Set<string>(),
        coveredEmployeeIds: new Set<string>(),
        plannedActions: [],
        conflicts: [],
        unchangedCount: 0,
        skippedCount: 0,
    };

    for (const user of activeUsers) {
        planActiveUser(user, duplicateUserEmailCounts, state);
    }
    for (const user of inactiveUsers) {
        planInactiveUser(user, state);
    }
    if (includeEmployees) {
        planUnlinkedActiveEmployees(employeesToScan, activeUserEmails, state);
    }

    const activeEmployeesScanned = includeEmployees
        ? employeesToScan.filter((e) => e.Active && IsValidUUID(e.ID)).length
        : 0;

    return {
        UsersScanned: activeUsers.length,
        EmployeesScanned: activeEmployeesScanned,
        PlannedActions: state.plannedActions,
        UnchangedCount: state.unchangedCount,
        SkippedCount: state.skippedCount,
        Conflicts: state.conflicts,
    };
}

/**
 * Executes opt-in User / Employee -> Person synchronization using batched `RunViews`
 * reads and individual strongly-typed `mjBizAppsCommonPersonEntity` writes.
 */
export class UserEmployeePersonSyncService {
    public async Run(
        options: UserEmployeePersonSyncOptions,
        provider: IMetadataProvider,
        contextUser: UserInfo,
    ): Promise<UserEmployeePersonSyncReport> {
        const dryRun = options.DryRun === true;
        const includeEmployees = options.IncludeEmployees !== false;
        const pageSize =
            typeof options.PageSize === 'number' && Number.isFinite(options.PageSize) && options.PageSize > 0
                ? Math.floor(options.PageSize)
                : DEFAULT_PAGE_SIZE;

        const notes: string[] = [];
        const canReadEmployees = includeEmployees && this.canReadOptionalEntity(provider, EMPLOYEES_ENTITY, contextUser);
        if (includeEmployees && !canReadEmployees) {
            notes.push(`Optional entity '${EMPLOYEES_ENTITY}' is unavailable or not readable for this user; syncing from '${USERS_ENTITY}' only.`);
        }

        const { users, people, employees } = await this.loadSnapshots(
            provider,
            contextUser,
            canReadEmployees,
            pageSize,
        );

        const plan = PlanUserEmployeePersonSync({
            Users: users,
            Employees: employees,
            People: people,
            Provider: provider,
            Options: {
                ...options,
                IncludeEmployees: canReadEmployees,
            },
        });

        if (dryRun) {
            return this.buildDryRunReport(plan, canReadEmployees, notes);
        }

        return await this.executePlan(plan, canReadEmployees, notes, provider, contextUser);
    }

    private canReadOptionalEntity(
        provider: IMetadataProvider,
        entityName: string,
        contextUser: UserInfo,
    ): boolean {
        const entity = provider.EntityByName(entityName);
        if (!entity) return false;
        return entity.GetUserPermisions(contextUser)?.CanRead === true;
    }

    private async loadSnapshots(
        provider: IMetadataProvider,
        contextUser: UserInfo,
        includeEmployees: boolean,
        pageSize: number,
    ): Promise<{
        users: SyncUserRow[];
        people: SyncPersonRow[];
        employees: SyncEmployeeRow[];
    }> {
        const rv = RunView.FromMetadataProvider(provider);
        const batchParams: RunViewParams[] = [
            {
                EntityName: USERS_ENTITY,
                Fields: [
                    'ID',
                    'Name',
                    'FirstName',
                    'LastName',
                    'Title',
                    'Email',
                    'IsActive',
                    'IsTemplate',
                    'EmployeeID',
                    'LinkedEntityID',
                    'LinkedEntityRecordID',
                ],
                OrderBy: '__mj_CreatedAt ASC, ID ASC',
                MaxRows: pageSize,
                StartRow: 0,
                ResultType: 'simple',
                CacheLocal: false,
            },
            {
                EntityName: PEOPLE_ENTITY,
                Fields: [
                    'ID',
                    'FirstName',
                    'LastName',
                    'Title',
                    'Email',
                    'PrimaryEmail',
                    'Phone',
                    'LinkedUserID',
                    'Status',
                ],
                OrderBy: '__mj_CreatedAt ASC, ID ASC',
                MaxRows: pageSize,
                StartRow: 0,
                ResultType: 'simple',
                CacheLocal: false,
            },
        ];

        if (includeEmployees) {
            batchParams.push({
                EntityName: EMPLOYEES_ENTITY,
                Fields: ['ID', 'FirstName', 'LastName', 'Title', 'Email', 'Phone', 'Active'],
                OrderBy: '__mj_CreatedAt ASC, ID ASC',
                MaxRows: pageSize,
                StartRow: 0,
                ResultType: 'simple',
                CacheLocal: false,
            });
        }

        const results = await rv.RunViews(batchParams, contextUser);
        const usersRes = results[0];
        const peopleRes = results[1];
        const empRes = includeEmployees ? results[2] : null;

        if (!usersRes?.Success) {
            throw new Error(`Failed to load ${USERS_ENTITY}: ${usersRes?.ErrorMessage ?? 'unknown error'}`);
        }
        if (!peopleRes?.Success) {
            throw new Error(`Failed to load ${PEOPLE_ENTITY}: ${peopleRes?.ErrorMessage ?? 'unknown error'}`);
        }
        if (includeEmployees && !empRes?.Success) {
            throw new Error(`Failed to load ${EMPLOYEES_ENTITY}: ${empRes?.ErrorMessage ?? 'unknown error'}`);
        }

        const users = [...((usersRes.Results ?? []) as SyncUserRow[])];
        const people = [...((peopleRes.Results ?? []) as SyncPersonRow[])];
        const employees = includeEmployees ? [...((empRes?.Results ?? []) as SyncEmployeeRow[])] : [];

        // Fetch any remaining pages only when an entity exceeds a single page.
        await this.loadRemainingPages(rv, batchParams[0], users, usersRes.TotalRowCount ?? users.length, pageSize, contextUser);
        await this.loadRemainingPages(rv, batchParams[1], people, peopleRes.TotalRowCount ?? people.length, pageSize, contextUser);
        if (includeEmployees && empRes) {
            await this.loadRemainingPages(rv, batchParams[2], employees, empRes.TotalRowCount ?? employees.length, pageSize, contextUser);
        }

        return { users, people, employees };
    }

    private async loadRemainingPages<T>(
        rv: RunView,
        baseParams: RunViewParams,
        rows: T[],
        totalRowCount: number,
        pageSize: number,
        contextUser: UserInfo,
    ): Promise<void> {
        let startRow = rows.length;
        while (startRow < totalRowCount && startRow > 0) {
            const page = await rv.RunView<T>({
                ...baseParams,
                StartRow: startRow,
                MaxRows: pageSize,
            }, contextUser);
            if (!page?.Success) {
                throw new Error(`Failed to load page of ${baseParams.EntityName}: ${page?.ErrorMessage ?? 'unknown error'}`);
            }
            const nextRows = page.Results ?? [];
            if (nextRows.length === 0) break;
            rows.push(...nextRows);
            startRow += nextRows.length;
        }
    }

    private buildDryRunReport(
        plan: UserEmployeePersonSyncPlan,
        employeesAvailable: boolean,
        notes: string[],
    ): UserEmployeePersonSyncReport {
        let created = 0;
        let linked = 0;
        let updated = 0;
        for (const action of plan.PlannedActions) {
            if (action.Operation === 'create') created++;
            else if (action.Operation === 'link') linked++;
            else updated++;
        }
        return {
            DryRun: true,
            EmployeesEntityAvailable: employeesAvailable,
            UsersScanned: plan.UsersScanned,
            EmployeesScanned: plan.EmployeesScanned,
            Created: created,
            Linked: linked,
            Updated: updated,
            Unchanged: plan.UnchangedCount,
            Skipped: plan.SkippedCount,
            ConflictCount: plan.Conflicts.length,
            Failed: 0,
            Conflicts: plan.Conflicts,
            Errors: [],
            PlannedActions: plan.PlannedActions,
            Notes: notes,
        };
    }

    private async executePlan(
        plan: UserEmployeePersonSyncPlan,
        employeesAvailable: boolean,
        notes: string[],
        provider: IMetadataProvider,
        contextUser: UserInfo,
    ): Promise<UserEmployeePersonSyncReport> {
        let created = 0;
        let linked = 0;
        let updated = 0;
        const errors: SyncFailureEntry[] = [];

        for (const action of plan.PlannedActions) {
            const outcome = await this.applyAction(action, provider, contextUser);
            if (!outcome.success) {
                errors.push({
                    Operation: action.Operation,
                    SourceKind: action.SourceKind,
                    SourceID: action.SourceID,
                    PersonID: action.PersonID,
                    Message: outcome.errorMessage ?? 'Save returned false.',
                });
                continue;
            }
            if (action.Operation === 'create') created++;
            else if (action.Operation === 'link') linked++;
            else updated++;
        }

        return {
            DryRun: false,
            EmployeesEntityAvailable: employeesAvailable,
            UsersScanned: plan.UsersScanned,
            EmployeesScanned: plan.EmployeesScanned,
            Created: created,
            Linked: linked,
            Updated: updated,
            Unchanged: plan.UnchangedCount,
            Skipped: plan.SkippedCount,
            ConflictCount: plan.Conflicts.length,
            Failed: errors.length,
            Conflicts: plan.Conflicts,
            Errors: errors,
            PlannedActions: plan.PlannedActions,
            Notes: notes,
        };
    }

    private async applyAction(
        action: SyncPlannedAction,
        provider: IMetadataProvider,
        contextUser: UserInfo,
    ): Promise<{ success: boolean; errorMessage?: string }> {
        try {
            const person = await provider.GetEntityObject<mjBizAppsCommonPersonEntity>(
                PEOPLE_ENTITY,
                contextUser,
            );

            if (action.Operation === 'create') {
                person.NewRecord();
            } else {
                if (!action.PersonID || !IsValidUUID(action.PersonID)) {
                    return { success: false, errorMessage: 'Missing valid target PersonID.' };
                }
                const loaded = await person.Load(action.PersonID);
                if (!loaded) {
                    return {
                        success: false,
                        errorMessage: `Failed to load Person '${action.PersonID}': ${person.LatestResult?.CompleteMessage ?? 'not found'}`,
                    };
                }
            }

            this.applyPatchToEntity(person, action.Patch);
            const saved = await person.Save();
            if (!saved) {
                return {
                    success: false,
                    errorMessage: person.LatestResult?.CompleteMessage ?? 'Person.Save() returned false.',
                };
            }
            return { success: true };
        } catch (err) {
            return {
                success: false,
                errorMessage: err instanceof Error ? err.message : String(err),
            };
        }
    }

    private applyPatchToEntity(person: mjBizAppsCommonPersonEntity, patch: SyncPersonPatch): void {
        if (patch.FirstName !== undefined) person.FirstName = patch.FirstName;
        if (patch.LastName !== undefined) person.LastName = patch.LastName;
        if (patch.Email !== undefined) person.Email = patch.Email;
        if (patch.Title !== undefined) person.Title = patch.Title;
        if (patch.Phone !== undefined) person.Phone = patch.Phone;
        if (patch.LinkedUserID !== undefined) person.LinkedUserID = patch.LinkedUserID;
        if (patch.Status !== undefined) person.Status = patch.Status;
    }
}
