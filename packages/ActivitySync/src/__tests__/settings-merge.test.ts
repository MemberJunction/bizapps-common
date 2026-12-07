/**
 * The three functions that write a position back into `ActivitySyncConnection.Settings`.
 *
 * PR #519 review #3: each re-reads Settings just before saving. They parsed it leniently, so Settings an
 * operator had saved with a JSON typo in the meantime came back as `{}`, and the save replaced the whole
 * column with `{}` plus one key: the consent block, the visibility and the backfill were gone, and the
 * next run fell back to KnownContact consent. Text that is not a JSON object is now left as it is.
 */
import { describe, expect, it } from 'vitest';

import { MergeConsentSweptThrough } from '../consent.js';
import { MergeCalendarBackfillProgress, MergeCalendarWatermark } from '../watermark.js';

const AT = new Date('2026-12-01T00:00:00Z');
const FROM = new Date('2022-01-01T00:00:00Z');
const NOT_AN_OBJECT = ['{"Consent":{"Mode":"Tagged",', '[]', '"Tagged"', '42', 'null'];

const merges: Array<[string, (settings: string | null) => string | null]> = [
    ['MergeCalendarWatermark', (s) => MergeCalendarWatermark(s, AT)],
    ['MergeConsentSweptThrough', (s) => MergeConsentSweptThrough(s, AT)],
    ['MergeCalendarBackfillProgress', (s) => MergeCalendarBackfillProgress(s, FROM, AT)],
];

describe.each(merges)('%s', (_name, merge) => {
    it.each(NOT_AN_OBJECT)('writes nothing over Settings that are not a JSON object: %s', (settings) => {
        expect(merge(settings)).toBeNull();
    });

    it('still writes into empty Settings, where there is nothing to lose', () => {
        expect(merge(null)).not.toBeNull();
        expect(merge('')).not.toBeNull();
    });
});

describe('the merges keep every other key', () => {
    const settings = JSON.stringify({ Visibility: 'Internal', Consent: { Mode: 'Tagged', Tag: 'AIDP' }, CalendarBackfill: { From: '2022-01-01' } });

    it('MergeCalendarWatermark', () => {
        expect(JSON.parse(MergeCalendarWatermark(settings, AT)!)).toMatchObject({ Visibility: 'Internal', Consent: { Mode: 'Tagged', Tag: 'AIDP' } });
    });

    it('MergeConsentSweptThrough', () => {
        expect(JSON.parse(MergeConsentSweptThrough(settings, AT)!)).toMatchObject({ Visibility: 'Internal', Consent: { Mode: 'Tagged', Tag: 'AIDP' } });
    });
});
