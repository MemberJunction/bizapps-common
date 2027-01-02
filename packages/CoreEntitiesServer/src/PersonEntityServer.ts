/**
 * Copyright (c) MemberJunction.com
 * SPDX-License-Identifier: BUSL-1.1
 */
import { BaseEntity, type EntityDeleteOptions, UserInfo } from '@memberjunction/core';
import { RegisterClass, UUIDsEqual } from '@memberjunction/global';
import { PersonEntity } from '@mj-biz-apps/common-entities';
import { UserCache } from '@memberjunction/generic-database-provider';
import { CheckPartyDeleteDependencies, RefuseDelete } from './party-delete-guard.js';

/**
 * Server-side subclass of the BAC Person entity.
 *
 * ## v5.33.0 — MJ User decoupling
 *
 * Prior to v5.33.0 this class auto-provisioned MJ User accounts: saving a
 * Person with an email created (or linked) an active `MJ: Users` record,
 * granted it the default `'UI'` role, synced name/email changes to the User,
 * wrote the User→Person back-pointer, and deactivated the User on delete.
 *
 * That behavior was wrong for a generic CRM layer — people recorded here
 * (job applicants, CRM contacts, message senders) must not implicitly gain
 * platform access. See https://github.com/MemberJunction/bizapps-common/issues/36.
 *
 * As of v5.33.0, saving or deleting a Person has **no automatic MJ User provisioning
 * or lifecycle side effects**. However, `Person.LinkedUserID` remains an **active,
 * supported optional 1:1 foreign key** (`UQ_Person_LinkedUserID` where not null)
 * linking a `Person` record to an authenticated `MJ: Users` security principal.
 * Downstream applications (Tasks, Issues) and user-scoped agents (such as Chief of Staff)
 * use `LinkedUserID` to resolve a platform user's organizational `Person` identity,
 * while platform layers that need custom user-provisioning rules (e.g., a downstream host module's custom People subtype)
 * can implement them in an IS-A subtype or explicit administrative workflow.
 */
@RegisterClass(BaseEntity, 'MJ_BizApps_Common: People')
export class PersonEntityServer extends PersonEntity {
    /**
     * Guards soft-deletes against orphaning active dependent records across any consuming app.
     * During `MergeRecords`, non-IS-A dependencies are re-pointed to the survivor before `Delete()`
     * runs, so merge-driven soft deletes pass cleanly while standalone deletes of in-use people are refused.
     */
    public override async Delete(options?: EntityDeleteOptions): Promise<boolean> {
        const refusal = await CheckPartyDeleteDependencies(this, this.ActiveUser);
        if (refusal) return RefuseDelete(this, refusal);
        return super.Delete(options);
    }

    /**
     * Find an existing MJ User by email using the cached UserCache.
     * Retained as a helper for downstream subclasses; not called by this class.
     */
    protected findCachedUserByEmail(email: string): UserInfo | undefined {
        const normalizedEmail = email.toLowerCase();
        return UserCache.Users.find(
            u => u.Email.toLowerCase() === normalizedEmail
        );
    }

    /**
     * Build a display-friendly full name from Person fields.
     * Retained as a helper for downstream subclasses; not called by this class.
     */
    protected buildFullName(): string {
        const parts: string[] = [];
        if (this.FirstName) parts.push(this.FirstName);
        if (this.LastName) parts.push(this.LastName);
        return parts.length > 0 ? parts.join(' ') : (this.Email ?? 'Unknown');
    }

    /**
     * Check if the given user ID is the MJ system user.
     * The system user is a special internal record that must never be modified
     * by person-related lifecycle code — doing so corrupts the MJ environment.
     */
    protected isSystemUser(userID: string): boolean {
        const systemUserID = UserCache.Instance.SYSTEM_USER_ID;
        return UUIDsEqual(userID, systemUserID);
    }
}
