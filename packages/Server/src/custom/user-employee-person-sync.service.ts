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
 * - Resolves a user's Person in the exact same precedence order as `person-user-link.ts`:
 *   1. `User.LinkedEntityID` / `LinkedEntityRecordID` (People or IS-A subtype) — without
 *      overwriting `Person.LinkedUserID` when already bound via `LinkedEntityRecordID`.
 *   2. `Person.LinkedUserID` fallback.
 *   3. Unique normalized email (`Person.Email` / `Person.PrimaryEmail`).
 * - Never bulk-scans the unbounded `People` table: uses a two-step batched `RunViews`
 *   query filtered strictly to the IDs, LinkedUserIDs, and emails of loaded Users/Employees.
 * - Conflict-safe: skips ambiguous matches, duplicate emails, cross-user link collisions,
 *   and email-update collisions instead of guessing.
 * - Concurrency-safe: single-flight guard + pre-insert targeted re-check before creating
 *   any new Person record.
 * - Strictly idempotent and supports zero-write `DryRun: true` previews.
 */
import {
    RunView,
    type IMetadataProvider,
    type RunViewParams,
    type UserInfo,
} from '@memberjunction/core';
import {
    EscapeSQLString,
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

const DEFAULT_PAGE_SIZE = 2000;
const LOOKUP_CHUNK_SIZE = 150;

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
    /**
     * Keep `Active`/`Inactive` status aligned on User-linked `People` records (never overwriting `Deceased`).
     * Unlinked employee email matches are only reactivated when active, never auto-deactivated. Default `true`.
     */
    SyncInactiveStatus?: boolean;
    /** Optional keyset page size for bounded Users/Employees loading (defaults to 2000). */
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
    | 'EMAIL_COLLISION_ON_UPDATE'
    | 'CONCURRENT_MATCH_DETECTED';

/** Non-conflict skip reasons (e.g., missing email or name on an otherwise clean record). */
export type SyncSkipCode = 'MISSING_IDENTITY';

/** Structured record describing why a user or employee was skipped due to a conflict. */
export interface SyncConflictEntry {
    Code: SyncConflictCode;
    SourceKind: 'User' | 'Employee';
    SourceID: string;
    Email: string | null;
    CandidatePersonIDs?: string[];
    Message: string;
}

/** Structured record describing a non-conflict skip (e.g., missing email/name). */
export interface SyncSkipEntry {
    Code: SyncSkipCode;
    SourceKind: 'User' | 'Employee';
    SourceID: string;
    Email: string | null;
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
    SkippedEntries: SyncSkipEntry[];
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
    SkippedEntries: SyncSkipEntry[];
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

interface PeopleIndex {
    byId: Map<string, SyncPersonRow>;
    byLinkedUserId: Map<string, SyncPersonRow[]>;
    byEmail: Map<string, SyncPersonRow[]>;
}

interface EmployeesIndex {
    byId: Map<string, SyncEmployeeRow>;
    activeByEmail: Map<string, SyncEmployeeRow[]>;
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
    skippedEntries: SyncSkipEntry[];
    unchangedCount: number;
}

interface DesiredPersonValues {
    FirstName: string | null;
    LastName: string | null;
    Email: string | null;
    Title: string | null;
    Phone: string | null;
    LinkedUserID?: string;
    TargetStatus?: SyncPersonStatus;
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
    return token.length === 0 ? token : token.charAt(0).toUpperCase() + token.slice(1);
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
            if (!first && parts.length > 0) first = parts[0].slice(0, 100);
            if (!last && parts.length > 1) last = parts.slice(1).join(' ').slice(0, 100);
        }
    }

    if (!first) {
        const email = NormalizeSyncEmail(user?.Email) ?? NormalizeSyncEmail(employee?.Email);
        if (email) {
            const tokens = email.slice(0, email.indexOf('@')).split(/[._+-]+/).filter((t) => t.length > 0);
            if (tokens.length > 0) {
                first = capitalizeToken(tokens[0]).slice(0, 100);
                if (!last && tokens.length > 1) last = capitalizeToken(tokens.slice(1).join(' ')).slice(0, 100);
            }
        }
    }

    return first ? { FirstName: first, LastName: last ?? '' } : null;
}

function isExcludedUser(user: SyncUserRow, systemUserId: string): boolean {
    if (user.IsTemplate) return true;
    if (IsValidUUID(systemUserId) && UUIDsEqual(user.ID, systemUserId)) return true;
    return UUIDsEqual(user.ID, ANONYMOUS_USER_ID);
}

function buildPeopleIndex(people: readonly SyncPersonRow[]): PeopleIndex {
    const byId = new Map<string, SyncPersonRow>();
    const byLinkedUserId = new Map<string, SyncPersonRow[]>();
    const byEmail = new Map<string, SyncPersonRow[]>();

    for (const person of people) {
        if (!IsValidUUID(person.ID)) continue;
        byId.set(NormalizeUUID(person.ID), person);

        if (person.LinkedUserID && IsValidUUID(person.LinkedUserID)) {
            const uid = NormalizeUUID(person.LinkedUserID);
            const list = byLinkedUserId.get(uid) ?? [];
            list.push(person);
            byLinkedUserId.set(uid, list);
        }

        const emails = new Set<string>();
        const direct = NormalizeSyncEmail(person.Email);
        const primary = NormalizeSyncEmail(person.PrimaryEmail);
        if (direct) emails.add(direct);
        if (primary) emails.add(primary);
        for (const email of emails) {
            const list = byEmail.get(email) ?? [];
            list.push(person);
            byEmail.set(email, list);
        }
    }
    return { byId, byLinkedUserId, byEmail };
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
        if (matches && matches.length === 1) return matches[0];
    }
    return null;
}

function hasOtherPersonWithEmail(
    peopleIndex: PeopleIndex,
    normEmail: string,
    targetPersonId: string,
): SyncPersonRow[] {
    const owners = peopleIndex.byEmail.get(normEmail) ?? [];
    return owners.filter((p) => !UUIDsEqual(p.ID, targetPersonId));
}

function buildPersonUpdatePatch(
    person: SyncPersonRow,
    desired: DesiredPersonValues,
    state: PlannerState,
    sourceKind: 'User' | 'Employee',
    sourceId: string,
): { patch: SyncPersonPatch; emailCollision?: SyncConflictEntry } {
    const patch: SyncPersonPatch = {};
    let emailCollision: SyncConflictEntry | undefined;

    if (desired.LinkedUserID && !UUIDsEqual(person.LinkedUserID, desired.LinkedUserID)) {
        patch.LinkedUserID = desired.LinkedUserID;
    }

    if (desired.Email) {
        const currentNorm = NormalizeSyncEmail(person.Email);
        const desiredNorm = NormalizeSyncEmail(desired.Email);
        if (desiredNorm && currentNorm !== desiredNorm) {
            const others = hasOtherPersonWithEmail(state.peopleIndex, desiredNorm, person.ID);
            if (others.length > 0) {
                emailCollision = {
                    Code: 'EMAIL_COLLISION_ON_UPDATE',
                    SourceKind: sourceKind,
                    SourceID: sourceId,
                    Email: desiredNorm,
                    CandidatePersonIDs: [person.ID, ...others.map((o) => o.ID)],
                    Message: `Skipped updating email on Person '${person.ID}' to '${desiredNorm}' because another Person record already uses that email.`,
                };
            } else {
                patch.Email = desired.Email;
            }
        }
    }

    if (state.syncInactiveStatus && desired.TargetStatus) {
        if (person.Status !== 'Deceased' && person.Status !== desired.TargetStatus) {
            patch.Status = desired.TargetStatus;
        }
    }

    if (!cleanText(person.FirstName, 100) && desired.FirstName) patch.FirstName = desired.FirstName;
    if (!cleanText(person.LastName, 100) && desired.LastName) patch.LastName = desired.LastName;
    if (!cleanText(person.Title, 200) && desired.Title) patch.Title = desired.Title;
    if (!cleanText(person.Phone, 50) && desired.Phone) patch.Phone = desired.Phone;

    return { patch, emailCollision };
}

function countActiveUnlinkedUserEmails(
    activeUsers: readonly SyncUserRow[],
    peopleIndex: PeopleIndex,
    empIndex: EmployeesIndex,
    provider: IMetadataProvider,
): Map<string, number> {
    const counts = new Map<string, number>();
    for (const user of activeUsers) {
        const explicitPersonId = LinkedPersonRecordID(user, provider);
        if (explicitPersonId && peopleIndex.byId.has(NormalizeUUID(explicitPersonId))) continue;
        const linkedPeople = peopleIndex.byLinkedUserId.get(NormalizeUUID(user.ID));
        if (linkedPeople && linkedPeople.length > 0) continue;

        const emp = findEmployeeForUser(user, empIndex);
        const normEmail = NormalizeSyncEmail(user.Email) ?? NormalizeSyncEmail(emp?.Email);
        if (normEmail) counts.set(normEmail, (counts.get(normEmail) ?? 0) + 1);
    }
    return counts;
}

interface UserResolution {
    person: SyncPersonRow | null;
    strategy: SyncPlannedAction['MatchStrategy'];
    /** True when the user is already bound via `LinkedEntityRecordID`, so `LinkedUserID` must not be backfilled. */
    boundViaUserEntityLink: boolean;
    conflict?: SyncConflictEntry;
}

/**
 * Resolves a User's Person in exact parity with `person-user-link.ts`:
 * 1. User's own `LinkedEntityID` / `LinkedEntityRecordID` (People or IS-A subtype)
 * 2. Fallback `Person.LinkedUserID`
 * 3. Unique normalized email match
 */
function resolvePersonForActiveUser(
    user: SyncUserRow,
    normEmail: string | null,
    duplicateUserEmailCounts: ReadonlyMap<string, number>,
    state: PlannerState,
): UserResolution {
    const explicitPersonId = LinkedPersonRecordID(user, state.provider);
    if (explicitPersonId) {
        const explicitPerson = state.peopleIndex.byId.get(NormalizeUUID(explicitPersonId));
        if (explicitPerson) {
            if (explicitPerson.LinkedUserID && !UUIDsEqual(explicitPerson.LinkedUserID, user.ID)) {
                return {
                    person: null,
                    strategy: 'user_linked_entity',
                    boundViaUserEntityLink: true,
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
            return { person: explicitPerson, strategy: 'user_linked_entity', boundViaUserEntityLink: true };
        }
    }

    const byLinked = state.peopleIndex.byLinkedUserId.get(NormalizeUUID(user.ID)) ?? [];
    if (byLinked.length > 1) {
        return {
            person: null,
            strategy: 'linked_user_id',
            boundViaUserEntityLink: false,
            conflict: {
                Code: 'MULTIPLE_PEOPLE_FOR_USER',
                SourceKind: 'User',
                SourceID: user.ID,
                Email: normEmail,
                CandidatePersonIDs: byLinked.map((p) => p.ID),
                Message: `User '${user.ID}' is linked to ${byLinked.length} People records; skipping to avoid ambiguous updates.`,
            },
        };
    }
    if (byLinked.length === 1) {
        return { person: byLinked[0], strategy: 'linked_user_id', boundViaUserEntityLink: false };
    }

    return resolveActiveUserByEmail(user, normEmail, duplicateUserEmailCounts, state);
}

function resolveActiveUserByEmail(
    user: SyncUserRow,
    normEmail: string | null,
    duplicateUserEmailCounts: ReadonlyMap<string, number>,
    state: PlannerState,
): UserResolution {
    if (!normEmail) {
        return { person: null, strategy: 'created', boundViaUserEntityLink: false };
    }
    if ((duplicateUserEmailCounts.get(normEmail) ?? 0) > 1) {
        return {
            person: null,
            strategy: 'normalized_email',
            boundViaUserEntityLink: false,
            conflict: {
                Code: 'DUPLICATE_USER_EMAIL',
                SourceKind: 'User',
                SourceID: user.ID,
                Email: normEmail,
                Message: `Multiple active unlinked MJ: Users share email '${normEmail}'; skipping user '${user.ID}'.`,
            },
        };
    }
    const matches = state.peopleIndex.byEmail.get(normEmail) ?? [];
    if (matches.length > 1) {
        return {
            person: null,
            strategy: 'normalized_email',
            boundViaUserEntityLink: false,
            conflict: {
                Code: 'AMBIGUOUS_EMAIL_MATCH',
                SourceKind: 'User',
                SourceID: user.ID,
                Email: normEmail,
                CandidatePersonIDs: matches.map((p) => p.ID),
                Message: `${matches.length} People records share email '${normEmail}'; skipping user '${user.ID}'.`,
            },
        };
    }
    if (matches.length === 1) {
        const candidate = matches[0];
        if (candidate.LinkedUserID && !UUIDsEqual(candidate.LinkedUserID, user.ID)) {
            return {
                person: null,
                strategy: 'normalized_email',
                boundViaUserEntityLink: false,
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
        return { person: candidate, strategy: 'normalized_email', boundViaUserEntityLink: false };
    }
    return { person: null, strategy: 'created', boundViaUserEntityLink: false };
}

function claimOrConflict(
    person: SyncPersonRow,
    sourceKind: 'User' | 'Employee',
    sourceId: string,
    email: string | null,
    state: PlannerState,
): boolean {
    const pidKey = NormalizeUUID(person.ID);
    if (state.claimedPersonIds.has(pidKey)) {
        state.conflicts.push({
            Code: 'PERSON_ALREADY_LINKED_TO_OTHER_USER',
            SourceKind: sourceKind,
            SourceID: sourceId,
            Email: email,
            CandidatePersonIDs: [person.ID],
            Message: `Person '${person.ID}' was already matched by another record in this sync run.`,
        });
        return false;
    }
    state.claimedPersonIds.add(pidKey);
    return true;
}

function planActiveUser(
    user: SyncUserRow,
    duplicateUserEmailCounts: ReadonlyMap<string, number>,
    state: PlannerState,
): void {
    const emp = findEmployeeForUser(user, state.empIndex);
    if (emp) state.coveredEmployeeIds.add(NormalizeUUID(emp.ID));

    const rawEmail = cleanText(user.Email, 255) ?? cleanText(emp?.Email, 255);
    const normEmail = NormalizeSyncEmail(rawEmail);
    const resolution = resolvePersonForActiveUser(user, normEmail, duplicateUserEmailCounts, state);

    if (resolution.conflict) {
        state.conflicts.push(resolution.conflict);
        return;
    }

    const nameParts = DerivePersonNameParts(user, emp);
    const desiredTitle = cleanText(user.Title, 200) ?? cleanText(emp?.Title, 200);
    const desiredPhone = cleanText(emp?.Phone, 50);

    if (resolution.person) {
        if (!claimOrConflict(resolution.person, 'User', user.ID, normEmail, state)) return;

        const { patch, emailCollision } = buildPersonUpdatePatch(
            resolution.person,
            {
                FirstName: nameParts?.FirstName ?? null,
                LastName: nameParts?.LastName ?? null,
                Email: normEmail ? (rawEmail ?? normEmail) : null,
                Title: desiredTitle,
                Phone: desiredPhone,
                // Preserve intentional NULL LinkedUserID when the user already binds via LinkedEntityRecordID.
                LinkedUserID: resolution.boundViaUserEntityLink ? undefined : user.ID,
                TargetStatus: 'Active',
            },
            state,
            'User',
            user.ID,
        );
        if (emailCollision) state.conflicts.push(emailCollision);

        if (Object.keys(patch).length === 0) {
            if (!emailCollision) state.unchangedCount++;
            return;
        }
        state.plannedActions.push({
            Operation: patch.LinkedUserID !== undefined ? 'link' : 'update',
            SourceKind: 'User',
            SourceID: user.ID,
            PersonID: resolution.person.ID,
            MatchStrategy: resolution.strategy,
            Patch: patch,
        });
        return;
    }

    if (!normEmail || !nameParts) {
        state.skippedEntries.push({
            Code: 'MISSING_IDENTITY',
            SourceKind: 'User',
            SourceID: user.ID,
            Email: normEmail,
            Message: `Active user '${user.ID}' has no valid email or derivable name; skipping Person creation.`,
        });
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

    // Match person-user-link.ts precedence: LinkedEntityRecordID first, then LinkedUserID.
    const explicitId = LinkedPersonRecordID(user, state.provider);
    let person: SyncPersonRow | null = null;
    let strategy: SyncPlannedAction['MatchStrategy'] = 'linked_user_id';

    if (explicitId) {
        const candidate = state.peopleIndex.byId.get(NormalizeUUID(explicitId)) ?? null;
        if (candidate && (!candidate.LinkedUserID || UUIDsEqual(candidate.LinkedUserID, user.ID))) {
            person = candidate;
            strategy = 'user_linked_entity';
        }
    }

    if (!person) {
        const linked = state.peopleIndex.byLinkedUserId.get(NormalizeUUID(user.ID)) ?? [];
        if (linked.length > 1) {
            state.conflicts.push({
                Code: 'MULTIPLE_PEOPLE_FOR_USER',
                SourceKind: 'User',
                SourceID: user.ID,
                Email: NormalizeSyncEmail(user.Email),
                CandidatePersonIDs: linked.map((p) => p.ID),
                Message: `Inactive user '${user.ID}' is linked to ${linked.length} People records; skipping status sync.`,
            });
            return;
        }
        person = linked[0] ?? null;
    }

    if (!person) return;
    const pidKey = NormalizeUUID(person.ID);
    if (state.claimedPersonIds.has(pidKey)) return;
    state.claimedPersonIds.add(pidKey);

    if (person.Status === 'Active') {
        state.plannedActions.push({
            Operation: 'update',
            SourceKind: 'User',
            SourceID: user.ID,
            PersonID: person.ID,
            MatchStrategy: strategy,
            Patch: { Status: 'Inactive' },
        });
    } else {
        state.unchangedCount++;
    }
}

function planSingleUnlinkedEmployee(
    emp: SyncEmployeeRow,
    emailCounts: ReadonlyMap<string, number>,
    state: PlannerState,
): void {
    const rawEmail = cleanText(emp.Email, 255);
    const normEmail = NormalizeSyncEmail(rawEmail);
    if (!normEmail) {
        state.skippedEntries.push({
            Code: 'MISSING_IDENTITY',
            SourceKind: 'Employee',
            SourceID: emp.ID,
            Email: null,
            Message: `Active employee '${emp.ID}' has no valid email address; skipping Person sync.`,
        });
        return;
    }
    if ((emailCounts.get(normEmail) ?? 0) > 1) {
        state.conflicts.push({
            Code: 'DUPLICATE_EMPLOYEE_EMAIL',
            SourceKind: 'Employee',
            SourceID: emp.ID,
            Email: normEmail,
            Message: `Multiple active unlinked MJ: Employees share email '${normEmail}'; skipping employee '${emp.ID}'.`,
        });
        return;
    }

    const matches = state.peopleIndex.byEmail.get(normEmail) ?? [];
    if (matches.length > 1) {
        state.conflicts.push({
            Code: 'AMBIGUOUS_EMAIL_MATCH',
            SourceKind: 'Employee',
            SourceID: emp.ID,
            Email: normEmail,
            CandidatePersonIDs: matches.map((p) => p.ID),
            Message: `${matches.length} People records share email '${normEmail}'; skipping employee '${emp.ID}'.`,
        });
        return;
    }

    const nameParts = DerivePersonNameParts(null, emp);
    const desiredTitle = cleanText(emp.Title, 200);
    const desiredPhone = cleanText(emp.Phone, 50);

    if (matches.length === 1) {
        const person = matches[0];
        const pidKey = NormalizeUUID(person.ID);
        if (state.claimedPersonIds.has(pidKey)) {
            state.unchangedCount++;
            return;
        }
        state.claimedPersonIds.add(pidKey);

        const { patch, emailCollision } = buildPersonUpdatePatch(
            person,
            {
                FirstName: nameParts?.FirstName ?? null,
                LastName: nameParts?.LastName ?? null,
                Email: rawEmail ?? normEmail,
                Title: desiredTitle,
                Phone: desiredPhone,
                TargetStatus: 'Active',
            },
            state,
            'Employee',
            emp.ID,
        );
        if (emailCollision) state.conflicts.push(emailCollision);
        if (Object.keys(patch).length === 0) {
            if (!emailCollision) state.unchangedCount++;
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
        return;
    }

    if (!nameParts) {
        state.skippedEntries.push({
            Code: 'MISSING_IDENTITY',
            SourceKind: 'Employee',
            SourceID: emp.ID,
            Email: normEmail,
            Message: `Active employee '${emp.ID}' has no derivable name; skipping Person creation.`,
        });
        return;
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
        if (normEmail) emailCounts.set(normEmail, (emailCounts.get(normEmail) ?? 0) + 1);
    }

    for (const emp of candidates) {
        planSingleUnlinkedEmployee(emp, emailCounts, state);
    }
}

/**
 * Pure, deterministic sync planner. Given snapshots of Users, Employees, and targeted People,
 * computes creates, links, updates, unchanged counts, skips, and conflicts with zero I/O.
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
        (u) => IsValidUUID(u.ID) && !isExcludedUser(u, systemUserId),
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
        skippedEntries: [],
        unchangedCount: 0,
    };

    for (const user of activeUsers) planActiveUser(user, duplicateUserEmailCounts, state);
    for (const user of inactiveUsers) planInactiveUser(user, state);
    if (includeEmployees) planUnlinkedActiveEmployees(employeesToScan, activeUserEmails, state);

    const activeEmployeesScanned = includeEmployees
        ? employeesToScan.filter((e) => e.Active && IsValidUUID(e.ID)).length
        : 0;

    return {
        UsersScanned: activeUsers.length,
        EmployeesScanned: activeEmployeesScanned,
        PlannedActions: state.plannedActions,
        UnchangedCount: state.unchangedCount,
        SkippedCount: state.skippedEntries.length + state.conflicts.length,
        SkippedEntries: state.skippedEntries,
        Conflicts: state.conflicts,
    };
}

function chunkArray<T>(items: readonly T[], size: number): T[][] {
    const chunks: T[][] = [];
    for (let i = 0; i < items.length; i += size) {
        chunks.push(items.slice(i, i + size));
    }
    return chunks;
}

function quoteStrings(values: readonly string[]): string {
    return values.map((v) => `'${EscapeSQLString(v)}'`).join(', ');
}

function collectPeopleLookupKeys(
    users: readonly SyncUserRow[],
    employees: readonly SyncEmployeeRow[],
    provider: IMetadataProvider,
    systemUserId: string,
): { personIds: string[]; linkedUserIds: string[]; emails: string[] } {
    const personIds = new Set<string>();
    const linkedUserIds = new Set<string>();
    const emails = new Set<string>();

    for (const u of users) {
        if (!IsValidUUID(u.ID) || isExcludedUser(u, systemUserId)) continue;
        linkedUserIds.add(NormalizeUUID(u.ID));
        const explicitId = LinkedPersonRecordID(u, provider);
        if (explicitId && IsValidUUID(explicitId)) personIds.add(NormalizeUUID(explicitId));
        const email = NormalizeSyncEmail(u.Email);
        if (email) emails.add(email);
    }
    for (const e of employees) {
        if (!e.Active || !IsValidUUID(e.ID)) continue;
        const email = NormalizeSyncEmail(e.Email);
        if (email) emails.add(email);
    }
    return {
        personIds: [...personIds],
        linkedUserIds: [...linkedUserIds],
        emails: [...emails],
    };
}

const PEOPLE_QUERY_FIELDS = [
    'ID',
    'FirstName',
    'LastName',
    'Title',
    'Email',
    'PrimaryEmail',
    'Phone',
    'LinkedUserID',
    'Status',
];

function buildTargetedPeopleViewParams(keys: {
    personIds: string[];
    linkedUserIds: string[];
    emails: string[];
}): RunViewParams[] {
    const views: RunViewParams[] = [];
    for (const chunk of chunkArray(keys.personIds, LOOKUP_CHUNK_SIZE)) {
        views.push({
            EntityName: PEOPLE_ENTITY,
            ExtraFilter: `ID IN (${quoteStrings(chunk)})`,
            Fields: PEOPLE_QUERY_FIELDS,
            OrderBy: 'ID ASC',
            ResultType: 'simple',
            CacheLocal: false,
        });
    }
    for (const chunk of chunkArray(keys.linkedUserIds, LOOKUP_CHUNK_SIZE)) {
        views.push({
            EntityName: PEOPLE_ENTITY,
            ExtraFilter: `LinkedUserID IN (${quoteStrings(chunk)})`,
            Fields: PEOPLE_QUERY_FIELDS,
            OrderBy: 'ID ASC',
            ResultType: 'simple',
            CacheLocal: false,
        });
    }
    for (const chunk of chunkArray(keys.emails, LOOKUP_CHUNK_SIZE)) {
        const list = quoteStrings(chunk);
        views.push({
            EntityName: PEOPLE_ENTITY,
            ExtraFilter: `LOWER(Email) IN (${list}) OR LOWER(PrimaryEmail) IN (${list})`,
            Fields: PEOPLE_QUERY_FIELDS,
            OrderBy: 'ID ASC',
            ResultType: 'simple',
            CacheLocal: false,
        });
    }
    return views;
}

/** In-process single-flight lock preventing overlapping live runs within the same MJAPI instance. */
let activeLiveSyncInFlight = false;

/**
 * Executes opt-in User / Employee -> Person synchronization using two-step targeted
 * batched `RunViews` reads (zero full-table People scans) and concurrency-safe writes.
 */
export class UserEmployeePersonSyncService {
    public async Run(
        options: UserEmployeePersonSyncOptions,
        provider: IMetadataProvider,
        contextUser: UserInfo,
    ): Promise<UserEmployeePersonSyncReport> {
        const dryRun = options.DryRun === true;
        if (!dryRun) {
            if (activeLiveSyncInFlight) {
                throw new Error('A live User/Employee to Person sync is already in progress on this server.');
            }
            activeLiveSyncInFlight = true;
        }

        try {
            return await this.runInternal(options, dryRun, provider, contextUser);
        } finally {
            if (!dryRun) {
                activeLiveSyncInFlight = false;
            }
        }
    }

    private async runInternal(
        options: UserEmployeePersonSyncOptions,
        dryRun: boolean,
        provider: IMetadataProvider,
        contextUser: UserInfo,
    ): Promise<UserEmployeePersonSyncReport> {
        const includeEmployees = options.IncludeEmployees !== false;
        const pageSize =
            typeof options.PageSize === 'number' && Number.isFinite(options.PageSize) && options.PageSize > 0
                ? Math.floor(options.PageSize)
                : DEFAULT_PAGE_SIZE;
        const systemUserId = options.SystemUserID ?? SYSTEM_USER_ID;

        const notes: string[] = [];
        const canReadEmployees = includeEmployees && this.canReadOptionalEntity(provider, EMPLOYEES_ENTITY, contextUser);
        if (includeEmployees && !canReadEmployees) {
            notes.push(
                `Optional entity '${EMPLOYEES_ENTITY}' is unavailable or not readable for this user; syncing from '${USERS_ENTITY}' only.`,
            );
        }

        const { users, employees } = await this.loadUsersAndEmployees(
            provider,
            contextUser,
            canReadEmployees,
            pageSize,
        );
        const people = await this.loadTargetedPeople(provider, contextUser, users, employees, systemUserId);

        const plan = PlanUserEmployeePersonSync({
            Users: users,
            Employees: employees,
            People: people,
            Provider: provider,
            Options: { ...options, IncludeEmployees: canReadEmployees },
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
        return entity ? entity.GetUserPermisions(contextUser)?.CanRead === true : false;
    }

    /** Step 1: Load bounded Users (and Employees if readable) in one RunViews batch with keyset paging. */
    private async loadUsersAndEmployees(
        provider: IMetadataProvider,
        contextUser: UserInfo,
        includeEmployees: boolean,
        pageSize: number,
    ): Promise<{ users: SyncUserRow[]; employees: SyncEmployeeRow[] }> {
        const rv = RunView.FromMetadataProvider(provider);
        const userParams: RunViewParams = {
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
            OrderBy: 'ID ASC',
            MaxRows: pageSize,
            ResultType: 'simple',
            CacheLocal: false,
        };
        const empParams: RunViewParams = {
            EntityName: EMPLOYEES_ENTITY,
            Fields: ['ID', 'FirstName', 'LastName', 'Title', 'Email', 'Phone', 'Active'],
            OrderBy: 'ID ASC',
            MaxRows: pageSize,
            ResultType: 'simple',
            CacheLocal: false,
        };

        const batch: RunViewParams[] = includeEmployees ? [userParams, empParams] : [userParams];
        const results = await rv.RunViews(batch, contextUser);
        if (!results[0]?.Success) {
            throw new Error(`Failed to load ${USERS_ENTITY}: ${results[0]?.ErrorMessage ?? 'unknown error'}`);
        }
        if (includeEmployees && !results[1]?.Success) {
            throw new Error(`Failed to load ${EMPLOYEES_ENTITY}: ${results[1]?.ErrorMessage ?? 'unknown error'}`);
        }

        const users = [...(results[0].Results as SyncUserRow[])];
        const employees = includeEmployees ? [...(results[1].Results as SyncEmployeeRow[])] : [];

        await this.loadRemainingKeysetPages(rv, userParams, users, pageSize, contextUser);
        if (includeEmployees) {
            await this.loadRemainingKeysetPages(rv, empParams, employees, pageSize, contextUser);
        }
        return { users, employees };
    }

    /** Keyset pagination (`ID > lastId`) that never relies on `TotalRowCount` or offset scans. */
    private async loadRemainingKeysetPages<T extends { ID: string }>(
        rv: RunView,
        baseParams: RunViewParams,
        rows: T[],
        pageSize: number,
        contextUser: UserInfo,
    ): Promise<void> {
        let lastBatchCount = rows.length;
        while (lastBatchCount >= pageSize) {
            const lastId = rows[rows.length - 1]?.ID;
            if (!lastId || !IsValidUUID(lastId)) {
                throw new Error(`Keyset pagination aborted on ${baseParams.EntityName}: invalid cursor ID.`);
            }
            const page = await rv.RunView<T>(
                {
                    ...baseParams,
                    ExtraFilter: `ID > '${EscapeSQLString(lastId)}'`,
                    MaxRows: pageSize,
                },
                contextUser,
            );
            if (!page?.Success) {
                throw new Error(`Failed to load keyset page of ${baseParams.EntityName}: ${page?.ErrorMessage ?? 'unknown error'}`);
            }
            const nextRows = page.Results ?? [];
            lastBatchCount = nextRows.length;
            if (lastBatchCount === 0) break;
            rows.push(...nextRows);
        }
    }

    /** Step 2: Query only candidate People rows in a single batched RunViews call (zero full-table scans). */
    private async loadTargetedPeople(
        provider: IMetadataProvider,
        contextUser: UserInfo,
        users: readonly SyncUserRow[],
        employees: readonly SyncEmployeeRow[],
        systemUserId: string,
    ): Promise<SyncPersonRow[]> {
        const keys = collectPeopleLookupKeys(users, employees, provider, systemUserId);
        const batchParams = buildTargetedPeopleViewParams(keys);
        if (batchParams.length === 0) return [];

        const rv = RunView.FromMetadataProvider(provider);
        const results = await rv.RunViews(batchParams, contextUser);
        const byId = new Map<string, SyncPersonRow>();

        for (const res of results) {
            if (!res?.Success) {
                throw new Error(`Failed to load candidate ${PEOPLE_ENTITY}: ${res?.ErrorMessage ?? 'unknown error'}`);
            }
            for (const row of (res.Results ?? []) as SyncPersonRow[]) {
                if (IsValidUUID(row.ID)) {
                    byId.set(NormalizeUUID(row.ID), row);
                }
            }
        }
        return [...byId.values()];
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
            SkippedEntries: plan.SkippedEntries,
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
        const runtimeConflicts: SyncConflictEntry[] = [...plan.Conflicts];
        const errors: SyncFailureEntry[] = [];

        for (const action of plan.PlannedActions) {
            const outcome = await this.applyAction(action, provider, contextUser);
            if (outcome.conflict) {
                runtimeConflicts.push(outcome.conflict);
                continue;
            }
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
            Skipped: plan.SkippedEntries.length + runtimeConflicts.length,
            ConflictCount: runtimeConflicts.length,
            Failed: errors.length,
            Conflicts: runtimeConflicts,
            SkippedEntries: plan.SkippedEntries,
            Errors: errors,
            PlannedActions: plan.PlannedActions,
            Notes: notes,
        };
    }

    /** Re-checks for a concurrently created matching Person right before inserting a new record. */
    private async checkConcurrentCreateCollision(
        action: SyncPlannedAction,
        provider: IMetadataProvider,
        contextUser: UserInfo,
    ): Promise<SyncConflictEntry | null> {
        const clauses: string[] = [];
        if (action.Patch.LinkedUserID && IsValidUUID(action.Patch.LinkedUserID)) {
            clauses.push(`LinkedUserID = '${EscapeSQLString(action.Patch.LinkedUserID)}'`);
        }
        const normEmail = NormalizeSyncEmail(action.Patch.Email);
        if (normEmail) {
            const escaped = EscapeSQLString(normEmail);
            clauses.push(`LOWER(Email) = '${escaped}' OR LOWER(PrimaryEmail) = '${escaped}'`);
        }
        if (clauses.length === 0) return null;

        const rv = RunView.FromMetadataProvider(provider);
        const check = await rv.RunView<{ ID: string }>({
            EntityName: PEOPLE_ENTITY,
            ExtraFilter: clauses.join(' OR '),
            Fields: ['ID'],
            MaxRows: 2,
            ResultType: 'simple',
            CacheLocal: false,
        }, contextUser);
        if (!check?.Success) {
            throw new Error(`Pre-create duplicate check failed: ${check?.ErrorMessage ?? 'unknown error'}`);
        }
        const existing = check.Results ?? [];
        if (existing.length === 0) return null;

        return {
            Code: 'CONCURRENT_MATCH_DETECTED',
            SourceKind: action.SourceKind,
            SourceID: action.SourceID,
            Email: normEmail,
            CandidatePersonIDs: existing.map((r) => r.ID),
            Message: `Skipped creating Person for ${action.SourceKind} '${action.SourceID}': matching Person record already exists (concurrent write detected); re-run sync to reconcile.`,
        };
    }

    private async applyAction(
        action: SyncPlannedAction,
        provider: IMetadataProvider,
        contextUser: UserInfo,
    ): Promise<{ success: boolean; errorMessage?: string; conflict?: SyncConflictEntry }> {
        try {
            if (action.Operation === 'create') {
                const collision = await this.checkConcurrentCreateCollision(action, provider, contextUser);
                if (collision) return { success: false, conflict: collision };
            }

            const person = await provider.GetEntityObject<mjBizAppsCommonPersonEntity>(PEOPLE_ENTITY, contextUser);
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
