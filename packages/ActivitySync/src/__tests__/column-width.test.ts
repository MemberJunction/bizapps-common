import { describe, expect, it } from 'vitest';

import { ACTIVITY_LOCATION_MAX_LENGTH, FitToWidth, IDENTITY_VALUE_MAX_LENGTH } from '../column-width.js';

describe('FitToWidth', () => {
    it('keeps text that fits, up to and including the width', () => {
        expect(FitToWidth('', 5)).toBe('');
        expect(FitToWidth('abcde', 5)).toBe('abcde');
    });

    it('cuts longer text to the width', () => {
        expect(FitToWidth('abcdef', 5)).toBe('abcde');
    });

    it('drops the first half of a surrogate pair the cut would split', () => {
        expect(FitToWidth('abcd😀', 5)).toBe('abcd');
        expect(FitToWidth('abc😀d', 5)).toBe('abc😀');
    });

    it('carries the production column widths', () => {
        expect(ACTIVITY_LOCATION_MAX_LENGTH).toBe(500);
        expect(IDENTITY_VALUE_MAX_LENGTH).toBe(320);
    });
});
