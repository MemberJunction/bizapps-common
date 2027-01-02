import { afterEach, describe, expect, it } from 'vitest';
import { RedactIncludedItem, RedactionPhrases, RegisterActivityRedactionRules } from '../content-redaction.js';
import { ParticipantsFromDetails, ViaOf } from '../consent-intake.js';
import type { QualificationVerdict } from '../qualification.js';
import type { NormalizedItem } from '../types.js';
import { BodyForStorage } from '../writer.js';

const SET = 'b7803a29-652a-42af-ae4f-e760986e5d15';
const verdict: QualificationVerdict = { Decision: 'Include', StageName: 'Rules', Reason: 'Rule included' };
const original: NormalizedItem = {
    Subject: 'Re: ＨＲ [private]', Body: 'Details of a HEALTH\n  claim', Location: 'Legal+ office',
    StartedAt: new Date('2026-10-01'), EndedAt: null, Cancelled: false, Direction: 'Inbound',
    TypeCode: 'Email', ExternalID: 'msg', ExternalThreadID: 'thread', HasAttachments: true,
    Participants: [
        { Role: 'From', IdentityKind: 'Email', Name: 'Alice', Address: 'a@example.test' },
        { Role: 'Cc', IdentityKind: 'Email', Name: 'Bob', Address: 'b@example.test' },
        { Role: 'Bcc', IdentityKind: 'Email', Name: 'Carol', Address: 'c@example.test' },
    ],
    Raw: { internetMessageId: '<msg@example.test>', bodyPreview: 'secret', body: { content: 'secret HTML' },
        headers: [{ value: 'secret' }], attachments: [{ contentBytes: 'secret' }] },
};

describe('Activity Sync content policy', () => {
    afterEach(() => RegisterActivityRedactionRules(null));

    it('combines global and bound policies without crossing rule set boundaries', () => {
        RegisterActivityRedactionRules([
            { Phrase: 'HR [private]' }, { Phrase: 'Health claim', ActivitySyncRuleSetID: SET.toUpperCase() },
            { Phrase: 'Legal+', ActivitySyncRuleSetID: SET },
        ]);
        const global = RedactIncludedItem(original, RedactionPhrases([]), verdict, false);
        expect(global.Item).toMatchObject({ Subject: '[redacted]', Body: original.Body, Location: original.Location });
        expect(global.Reason).toBe('Rule included. Redacted Subject.');
        const scoped = RedactIncludedItem(original, RedactionPhrases([SET]), verdict, false);
        expect(scoped.Item).toMatchObject({ Subject: '[redacted]', Body: '[redacted]', Location: '[redacted]' });
        expect(scoped.Reason).toBe('Rule included. Redacted Subject, Body, Location.');
        expect(original.Body).toContain('HEALTH');
    });

    it('retains only consent identifiers and addresses even when the normalized text has no hit', () => {
        const { Item, Reason } = RedactIncludedItem(original, ['secret'], verdict, true);
        expect(Reason).toBe(verdict.Reason);
        expect(Item.Raw.internetMessageId).toBe('<msg@example.test>');
        expect(ParticipantsFromDetails(JSON.stringify(Item.Raw))).toEqual(['a@example.test', 'b@example.test']);
        expect(JSON.stringify(Item.Raw)).not.toMatch(/secret|c@example|Alice|attachments/);
    });

    it('keeps a calendar UID and proven-reply evidence available for withdrawal', () => {
        const item = { ...original, TypeCode: 'Meeting', Raw: { iCalUId: 'LongCalendarKey', subject: original.Subject } };
        const consent = { ...verdict, StageName: 'Consent', Reason: 'Proven reply to <prior@example.test>' };
        const { Item, Reason } = RedactIncludedItem(item, ['proven', 'hr'], consent, false);
        expect(Item.Raw.iCalUId).toBe('LongCalendarKey');
        expect(Reason.startsWith('Proven')).toBe(true);
        expect(ViaOf(Reason)).toBe('<prior@example.test>');
    });

    it('masks before snippet truncation and respects the None policy', () => {
        const item = { ...original, Body: 'x'.repeat(497) + 'sensitive' };
        const { Item, Reason } = RedactIncludedItem(item, ['sensitive'], { ...verdict, Reason: 'sensitive' }, false);
        expect(BodyForStorage(Item.Body, 'Snippet')).toBe('[redacted]');
        expect(BodyForStorage(Item.Body, 'None')).toBeNull();
        expect(Reason).not.toContain('sensitive');
    });

    it('leaves a connection without applicable policy unchanged', () => {
        RegisterActivityRedactionRules([{ Phrase: 'legal', ActivitySyncRuleSetID: SET }]);
        expect(RedactIncludedItem(original, RedactionPhrases([]), verdict, true).Item).toBe(original);
    });

    it('refuses invalid policies at registration without leaking phrases or replacing the last valid rules', () => {
        RegisterActivityRedactionRules([{ Phrase: 'private' }]);
        expect(() => RegisterActivityRedactionRules([])).toThrow(/non-empty/);
        expect(() => RegisterActivityRedactionRules([{ Phrase: '  ' }])).toThrow(/phrase/);
        expect(() => RegisterActivityRedactionRules([{ Phrase: 'secret', ActivitySyncRuleSetID: '' }])).toThrow(/UUID/);
        expect(RedactionPhrases([])).toEqual(['private']);
    });
});
