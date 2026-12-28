/**
 * Copyright (c) MemberJunction.com
 * SPDX-License-Identifier: BUSL-1.1
 */
import { BaseEntity, type EntityDeleteOptions } from '@memberjunction/core';
import { RegisterClass } from '@memberjunction/global';
import { mjBizAppsCommonOrganizationEntity } from '@mj-biz-apps/common-entities';
import { CheckPartyDeleteDependencies, RefuseDelete } from './party-delete-guard.js';

/**
 * Server-side subclass of the BizApps Common Organization entity.
 *
 * Restores the referential-integrity guard lost when `Organizations` moved from hard delete to
 * MJ Core soft delete (`DeleteType = 'Soft'`, #185, bc-aidp-next-golive#249): refuses standalone
 * deletes while active dependent records (hard FK or polymorphic links) still reference the
 * organization, while allowing `MergeRecords` loser deletions to succeed once dependents have
 * been re-pointed to the surviving record.
 */
@RegisterClass(BaseEntity, 'MJ_BizApps_Common: Organizations')
export class OrganizationEntityServer extends mjBizAppsCommonOrganizationEntity {
    public override async Delete(options?: EntityDeleteOptions): Promise<boolean> {
        const refusal = await CheckPartyDeleteDependencies(this, this.ActiveUser);
        if (refusal) return RefuseDelete(this, refusal);
        return super.Delete(options);
    }
}
