/**
 * A provider id longer than the ExternalID columns (`Activity` and `ActivitySyncRunDetail`, NVARCHAR(400)).
 *
 * Found in production: a Google Calendar invite in an Outlook calendar carries an iCalUId of 448
 * characters (Outlook's vCal-Uid header plus the sender's 171-character UID in hex). Every hourly
 * calendar run refused to save it, so the run failed, the backfill position never moved, and the next
 * run read the same slice and failed again. Mail is exposed the same way through a long Message-ID.
 */
import { describe, expect, it } from 'vitest';

import { ExternalKey, EXTERNAL_ID_MAX_LENGTH, IsHashedExternalKey, KeyedItem } from '../external-key.js';
import { StableExternalId, StableItem } from '../consent.js';
import type { NormalizedItem } from '../types.js';

/** Outlook's iCalUId for an invite another system sent: a fixed header, "vCal-Uid", then the sender's UID in hex. */
const VCAL_HEADER = '040000008200E00074C5B7101A82E0080000000000000000000000000000000000000000B80000007643616C2D55696401000000';
function OutlookICalUId(senderUid: string): string {
    return `${VCAL_HEADER}${Buffer.from(senderUid).toString('hex').toUpperCase()}00`; // the UID is NUL-terminated
}
const GOOGLE_UID = `${'a1b2c3d4e5'.repeat(15)}abcdefghij@google.com`; // 160 + 11 = 171 characters, as in production
const LONG_ICAL = OutlookICalUId(GOOGLE_UID);

function item(raw: Record<string, unknown>, externalID = 'graph-id'): NormalizedItem {
    return {
        ExternalID: externalID, ExternalThreadID: null, TypeCode: 'Meeting', Subject: 's', Body: null,
        StartedAt: new Date('2024-07-08T18:00:00Z'), EndedAt: null, Location: null, HasAttachments: false,
        Direction: 'Inbound', Participants: [], Cancelled: false, Raw: raw,
    };
}

describe('ExternalKey', () => {
    it('the production case is 448 characters', () => {
        expect(GOOGLE_UID.length).toBe(171);
        expect(LONG_ICAL.length).toBe(448);
    });

    it('leaves every id that fits the column exactly as it is, so nothing stored before changes', () => {
        for (const id of ['', 'x', '<a@b>', '0'.repeat(112), 'z'.repeat(EXTERNAL_ID_MAX_LENGTH)]) {
            expect(ExternalKey(id)).toBe(id);
        }
    });

    it('turns a longer id into exactly the column width', () => {
        expect(ExternalKey(LONG_ICAL)).toHaveLength(EXTERNAL_ID_MAX_LENGTH);
        expect(ExternalKey('q'.repeat(EXTERNAL_ID_MAX_LENGTH + 1))).toHaveLength(EXTERNAL_ID_MAX_LENGTH);
        expect(ExternalKey('q'.repeat(5000))).toHaveLength(EXTERNAL_ID_MAX_LENGTH);
    });

    it('is the same for the same id, so two mailboxes holding one meeting still make one Activity', () => {
        expect(ExternalKey(LONG_ICAL)).toBe(ExternalKey(`${LONG_ICAL}`));
    });

    it('differs for two long ids that share everything the prefix keeps', () => {
        const a = `${'p'.repeat(EXTERNAL_ID_MAX_LENGTH)}-one`;
        const b = `${'p'.repeat(EXTERNAL_ID_MAX_LENGTH)}-two`;
        expect(ExternalKey(a)).not.toBe(ExternalKey(b));
    });

    it('keeps a readable start of the id, so an operator can still find the item', () => {
        expect(ExternalKey(LONG_ICAL).startsWith(LONG_ICAL.slice(0, 200))).toBe(true);
    });

    it('a long Message-ID keeps its angle brackets: Reason text and ViaOf find ids by <...>', () => {
        const id = `<${'m'.repeat(450)}@mail.example>`;
        const key = ExternalKey(id);
        expect(key).toHaveLength(EXTERNAL_ID_MAX_LENGTH);
        expect(key.startsWith('<')).toBe(true);
        expect(key.endsWith('>')).toBe(true);
        expect(key.slice(1, -1)).not.toMatch(/[<>\s]/);
    });

    it('never cuts a character in half (a UTF-16 surrogate pair at the cut)', () => {
        const id = `${'a'.repeat(327)}${'😀'.repeat(100)}`;
        const key = ExternalKey(id);
        expect(key.length).toBeLessThanOrEqual(EXTERNAL_ID_MAX_LENGTH);
        expect(key).not.toMatch(/[\uD800-\uDBFF](?![\uDC00-\uDFFF])|(?<![\uD800-\uDBFF])[\uDC00-\uDFFF]/);
    });

    it('a hashed key is recognisable; an ordinary id is not', () => {
        expect(IsHashedExternalKey(ExternalKey(LONG_ICAL))).toBe(true);
        expect(IsHashedExternalKey(ExternalKey(`<${'m'.repeat(450)}@x>`))).toBe(true);
        expect(IsHashedExternalKey('<short@x>')).toBe(false);
        expect(IsHashedExternalKey(VCAL_HEADER)).toBe(false);
    });

    it('only the shape ExternalKey writes counts as hashed: full width, brackets balanced', () => {
        const hex = '0'.repeat(64);
        expect(IsHashedExternalKey(`~sha256:${hex}`)).toBe(false); // 72 characters: never written
        expect(IsHashedExternalKey(`${'f'.repeat(327)}~sha256:${hex}>`)).toBe(false); // a '>' with no '<'
        expect(IsHashedExternalKey(`<${'f'.repeat(327)}~sha256:${hex}`)).toBe(false); // a '<' with no '>'
        expect(IsHashedExternalKey(`${'f'.repeat(328)}~sha256:${hex}`)).toBe(true);
        expect(IsHashedExternalKey(`<${'f'.repeat(326)}~sha256:${hex}>`)).toBe(true);
    });

    it('a bracketed Message-ID whose cut falls inside a surrogate pair loses that character, not half of it', () => {
        // room inside the brackets is 400 - 8 - 64 - 2 = 326; index 325 is the first emoji's high surrogate
        const id = `<${'a'.repeat(325)}${'😀'.repeat(100)}@x>`;
        const key = ExternalKey(id);
        expect(key).toHaveLength(EXTERNAL_ID_MAX_LENGTH - 1);
        expect(key.startsWith(`<${'a'.repeat(325)}~sha256:`)).toBe(true);
        expect(key.endsWith('>')).toBe(true);
        expect(IsHashedExternalKey(key)).toBe(true);
    });
});

describe('StableExternalId / StableItem', () => {
    it('a meeting is keyed by its iCalUId, cut to the column when it is longer', () => {
        const meeting = item({ iCalUId: LONG_ICAL });
        expect(StableExternalId(meeting, 'Calendar')).toBe(ExternalKey(LONG_ICAL));
        expect(StableItem(meeting, 'Calendar').ExternalID).toHaveLength(EXTERNAL_ID_MAX_LENGTH);
    });

    it('an email is keyed by its Message-ID, cut the same way', () => {
        const id = `<${'m'.repeat(450)}@mail.example>`;
        expect(StableExternalId(item({ internetMessageId: id }), 'Message')).toBe(ExternalKey(id));
    });

    it('ordinary ids are untouched, and the raw payload still carries the full id', () => {
        const meeting = item({ iCalUId: `  ${VCAL_HEADER}  ` });
        expect(StableItem(meeting, 'Calendar').ExternalID).toBe(VCAL_HEADER);
        expect(StableItem(item({ iCalUId: LONG_ICAL }), 'Calendar').Raw['iCalUId']).toBe(LONG_ICAL);
    });

    it('without a stable id the provider id is used, and cut the same way', () => {
        expect(StableExternalId(item({}, 'g'.repeat(500)), 'Calendar')).toBe(ExternalKey('g'.repeat(500)));
    });
});

describe('KeyedItem', () => {
    const base = {
        ExternalID: 'id-1', ExternalThreadID: 'thread-1', TypeCode: 'Email', Subject: 's', Body: null,
        StartedAt: new Date(0), EndedAt: null, Location: null, HasAttachments: false, Direction: 'Internal',
        Participants: [], Cancelled: false, Raw: {},
    } as unknown as NormalizedItem;

    it('returns the same item when both ids fit', () => {
        expect(KeyedItem(base)).toBe(base);
    });

    it('keeps a null thread id null', () => {
        expect(KeyedItem({ ...base, ExternalThreadID: null }).ExternalThreadID).toBeNull();
    });

    it('keys an over-long thread id and an over-long id, each on its own', () => {
        const id = 'i'.repeat(401);
        const thread = 't'.repeat(900);
        const keyed = KeyedItem({ ...base, ExternalID: id, ExternalThreadID: thread });
        expect(keyed.ExternalID).toBe(ExternalKey(id));
        expect(keyed.ExternalThreadID).toBe(ExternalKey(thread));
        expect(KeyedItem({ ...base, ExternalThreadID: thread }).ExternalID).toBe('id-1');
        expect(KeyedItem({ ...base, ExternalID: id }).ExternalThreadID).toBe('thread-1');
    });

    it('keeps an id of exactly 400 characters as it is', () => {
        const id = 'x'.repeat(EXTERNAL_ID_MAX_LENGTH);
        expect(KeyedItem({ ...base, ExternalID: id, ExternalThreadID: id })).toMatchObject({ ExternalID: id, ExternalThreadID: id });
    });
});
