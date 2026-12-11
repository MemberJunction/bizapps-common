/**
 * The sync engine writes the withdrawal marker; the Activities feed (common-ng) filters on the copy
 * in common-entities (#542 item 5). The two must stay equal, or withdrawn rows reappear in the feed.
 */
import { describe, expect, it } from 'vitest';
import { ACTIVITY_WITHDRAWN_EXTERNAL_ID_PREFIX, ACTIVITY_WITHDRAWN_TITLE, IsWithdrawnActivity } from '@mj-biz-apps/common-entities';
import { WITHDRAWN_PREFIX, WITHDRAWN_TITLE } from '../consent.js';

describe('the withdrawal marker', () => {
    it('is the same value the readers filter on', () => {
        expect(WITHDRAWN_PREFIX).toBe(ACTIVITY_WITHDRAWN_EXTERNAL_ID_PREFIX);
        expect(WITHDRAWN_TITLE).toBe(ACTIVITY_WITHDRAWN_TITLE);
        expect(IsWithdrawnActivity(`${WITHDRAWN_PREFIX}abc`)).toBe(true);
        expect(IsWithdrawnActivity('abc')).toBe(false);
        expect(IsWithdrawnActivity(null)).toBe(false);
    });
});
