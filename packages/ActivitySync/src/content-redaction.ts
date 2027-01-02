import { NormalizeUUID } from '@memberjunction/global';
import { InternetMessageId } from './consent.js';
import { HostSlot } from './host-slot.js';
import { RequireUUID } from './sql.js';
import type { QualificationVerdict } from './qualification.js';
import type { NormalizedItem } from './types.js';

/** A literal topic or phrase. Omit ActivitySyncRuleSetID to cover every connection. */
export interface ActivityRedactionRule {
    readonly Phrase: string;
    readonly ActivitySyncRuleSetID?: string;
}

const rules = HostSlot<readonly ActivityRedactionRule[]>('__mj_BizApps_ActivitySync_RedactionRules__');

function normalize(text: string): string {
    return text.normalize('NFKC').toLowerCase().trim().replace(/\s+/gu, ' ');
}

/** Register once at server bootstrap. Reject malformed policy without logging its contents. */
export function RegisterActivityRedactionRules(policy: readonly ActivityRedactionRule[] | null): void {
    if (policy === null) {
        rules.Set(null);
        return;
    }
    if (!Array.isArray(policy) || !policy.length) throw new Error('Expected non-empty Activity Sync redaction rules.');
    rules.Set(policy.map((rule: ActivityRedactionRule) => {
        if (typeof rule?.Phrase !== 'string' || !normalize(rule.Phrase)) {
            throw new Error('Activity Sync redaction requires a non-empty phrase.');
        }
        if (Object.keys(rule).some(key => key !== 'Phrase' && key !== 'ActivitySyncRuleSetID')) {
            throw new Error('Unrecognized Activity Sync redaction rule property.');
        }
        const id = rule.ActivitySyncRuleSetID;
        return {
            Phrase: normalize(rule.Phrase),
            ActivitySyncRuleSetID: id === undefined ? undefined : RequireUUID(id, 'ActivitySyncRuleSetID'),
        };
    }));
}

/** Bind once per run. All bound sets contribute, including when consent or a known address decided. */
export function RedactionPhrases(setIDs: readonly string[]): readonly string[] {
    const bound = new Set(setIDs.map(id => NormalizeUUID(id)));
    return (rules.Get() ?? [])
        .filter(rule => !rule.ActivitySyncRuleSetID || bound.has(NormalizeUUID(rule.ActivitySyncRuleSetID)))
        .map(rule => rule.Phrase);
}

// A provider may carry a second copy in HTML, previews, headers or nested attachments.
// Reconstruct only what reply consent and calendar deduplication read from stored Details.
function consentDetails(item: NormalizedItem): NormalizedItem['Raw'] {
    const addresses = (role: 'From' | 'To' | 'Cc') => item.Participants
        .filter(p => p.Role === role)
        .map(p => ({ emailAddress: { address: p.Address } }));
    const uid = item.ICalUID ?? item.Raw['iCalUId'] ?? item.Raw['ICalUID'];
    return {
        internetMessageId: InternetMessageId(item.Raw),
        iCalUId: typeof uid === 'string' ? uid : null,
        from: addresses('From')[0],
        toRecipients: addresses('To'),
        ccRecipients: addresses('Cc'),
    };
}

/** Replace the entire matching field so surrounding context cannot disclose the sensitive fact. */
export function RedactIncludedItem(
    item: NormalizedItem, phrases: readonly string[], verdict: QualificationVerdict, dryRun: boolean,
): { Item: NormalizedItem; Reason: string } {
    const reason = verdict.Reason;
    if (!phrases.length) return { Item: item, Reason: reason };
    const matches = (text: string) => {
        const normalized = normalize(text);
        return phrases.some(phrase => normalized.includes(phrase));
    };
    const safe = { ...item, Raw: consentDetails(item) };
    const fields: string[] = [];
    for (const field of ['Subject', 'Body', 'Location'] as const) {
        const text = item[field];
        if (text && matches(text)) {
            safe[field] = '[redacted]';
            fields.push(field);
        }
    }
    // Consent reasons are structured evidence. Withdrawal reads their prefix and parent Message-ID.
    const safeReason = verdict.StageName !== 'Consent' && matches(reason) ? '[redacted]' : reason;
    const decision = dryRun ? 'Would redact' : 'Redacted';
    return {
        Item: safe,
        Reason: fields.length ? `${safeReason}. ${decision} ${fields.join(', ')}.` : safeReason,
    };
}
