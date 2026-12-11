/**
 * Copyright (c) MemberJunction.com
 * SPDX-License-Identifier: BUSL-1.1
 */

/**
 * The marker a withdrawn activity carries in `ExternalID`, followed by the activity's own ID.
 *
 * When a mailbox owner withdraws a synced item, ActivitySync keeps the Activity row (deal links,
 * notes and holds still point at it) but gives up its dedupe key, blanks its content and makes it
 * Private. The marker is the only durable sign of that, so every surface that lists activities
 * reads it from here rather than restating the string: the writer (ActivitySync) and the readers
 * (the Angular feed) must agree on it exactly.
 */
export const ACTIVITY_WITHDRAWN_EXTERNAL_ID_PREFIX = 'withdrawn:';

/** The title a withdrawn activity is given in place of its original subject. */
export const ACTIVITY_WITHDRAWN_TITLE = '(withdrawn by the mailbox owner)';

/** True when an activity's `ExternalID` marks it as withdrawn by the mailbox owner. */
export function IsWithdrawnActivity(externalID: string | null | undefined): boolean {
    return typeof externalID === 'string' && externalID.startsWith(ACTIVITY_WITHDRAWN_EXTERNAL_ID_PREFIX);
}

/**
 * An `ExtraFilter` clause that keeps withdrawn activities out of a list. `ExternalID` is nullable
 * (manual activities have none), so the NULL case is kept explicitly: `NOT LIKE` alone drops it.
 */
export function NotWithdrawnActivityFilter(): string {
    return `(ExternalID IS NULL OR ExternalID NOT LIKE '${ACTIVITY_WITHDRAWN_EXTERNAL_ID_PREFIX}%')`;
}
