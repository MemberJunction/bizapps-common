/**
 * Copyright (c) MemberJunction.com
 * SPDX-License-Identifier: BUSL-1.1
 */
import type { EntitySaveOptions } from '@memberjunction/core';
import type { mjBizAppsCommonActivityEntity } from './generated/entity_subclasses.js';

// Only the exact options object and Activity instance paired by the worker can
// authorize one save. No serialized option (including SkipRecordChanges) can do so.
const pendingWithdrawals = new WeakMap<EntitySaveOptions, mjBizAppsCommonActivityEntity>();

/** @internal Called inside DatabaseConsentStore.Withdraw's locked transaction. */
export async function SaveActivityWithdrawal(activity: mjBizAppsCommonActivityEntity): Promise<boolean> {
    const options: EntitySaveOptions = { SkipRecordChanges: true };
    pendingWithdrawals.set(options, activity);
    try {
        return await activity.Save(options);
    } finally {
        pendingWithdrawals.delete(options);
    }
}

/** @internal Consumed at the server Save boundary, before calling the base save. */
export function ConsumeActivityWithdrawal(activity: mjBizAppsCommonActivityEntity, options?: EntitySaveOptions): boolean {
    if (!options || pendingWithdrawals.get(options) !== activity) return false;
    return pendingWithdrawals.delete(options);
}
