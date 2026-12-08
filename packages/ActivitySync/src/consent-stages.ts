/**
 * @fileoverview The qualification cascade for a `Tagged` connection.
 *
 * ORDER, AND WHY:
 * 1. `ConsentBlock` — drafts, meeting invitations sent as mail, automatic replies. Nothing makes
 *    these business correspondence, so no consent reaches them. Also the owner's skip tag ("never log
 *    this"), which is why a skip-tagged item can neither be captured nor prove a reply.
 * 2. `Exclusions` — the never-log list. A tag does not outrank it: the list exists for addresses
 *    that must never be filed, however a rep labels the mail.
 * 3. `Rules`, EXCLUDE-ONLY — internal-only threads, date windows. An Include rule is read as
 *    "undecided" here, because an Include rule is a broad match and the point of this mode is that
 *    a broad match is not consent.
 * 4. `Consent` — the owner's tag, standing consent for a participant's domain, or a proven reply to /
 *    ancestor of a consented message. Anything else
 *    is EXCLUDED here, explicitly, with a reason that says whether a known contact was on it, so the
 *    weekly "untagged mail with your contacts" count needs no content stored.
 *
 * @module @mj-biz-apps/common-activity-sync
 */
import { BlockReason, HasTag, IsSensitive, MarkUnreadable, StandingRefusal, type ConsentGrant } from './consent.js';
import type { IQualificationStage, QualificationContext, QualificationVerdict } from './qualification.js';
import { ExclusionStage, RulesStage, type EngineQualificationContext } from './stages.js';
import type { ActivitySourceKind, NormalizedItem } from './types.js';

export interface ConsentQualificationContext extends EngineQualificationContext {
    /** Keyed by the item's (stable) ExternalID. */
    Consent: ReadonlyMap<string, ConsentGrant>;
    Kind: ActivitySourceKind;
    Tag: string;
    /** The "never log this" category. Absent or null: the connection has none. */
    SkipTag?: string | null;
    /** `ConsentPolicy.StandingIgnoresSensitivity`. Absent: false, the stricter rule. */
    StandingIgnoresSensitivity?: boolean;
}

/** The reason prefixes the withdrawal pass reads back from ActivitySyncRunDetail. */
export const REASON_TAGGED = 'Tagged';
export const REASON_PROVEN = 'Proven';
export const REASON_STANDING = 'Standing consent';
export const REASON_UNTAGGED_KNOWN = 'Not tagged; a known contact is on it';
export const REASON_UNTAGGED = 'Not tagged';

/** A standing-consent item whose Private mark could not be read: undecided, so the run counts it Failed. */
export class MarkUnreadableError extends Error {
    public constructor(message: string) {
        super(message);
        this.name = 'MarkUnreadableError';
    }
}

export class ConsentBlockStage implements IQualificationStage {
    public readonly Name = 'ConsentBlock';
    public readonly RequiresInference = false;

    public async Evaluate(item: NormalizedItem, context: QualificationContext): Promise<QualificationVerdict> {
        const ctx = context as ConsentQualificationContext;
        const reason = ctx.SkipTag && HasTag(item.Raw, ctx.SkipTag) ? `the owner tagged it "${ctx.SkipTag}"` : BlockReason(item.Raw, ctx.Kind);
        return reason
            ? { Decision: 'Exclude', Reason: `Never captured: ${reason}`, StageName: this.Name }
            : { Decision: 'Undecided', Reason: 'Not blocked', StageName: this.Name };
    }
}

/** RulesStage, with Include read as Undecided. See the module comment. */
export class ExcludeOnlyRulesStage implements IQualificationStage {
    public readonly Name = 'Rules';
    public readonly RequiresInference = false;
    private readonly inner = new RulesStage();

    public async Evaluate(item: NormalizedItem, context: QualificationContext): Promise<QualificationVerdict> {
        const verdict = await this.inner.Evaluate(item, context);
        if (verdict.Decision !== 'Include') return verdict;
        return {
            Decision: 'Undecided',
            Reason: `Rule ${verdict.ActivitySyncRuleID} would include, but a Tagged connection needs the owner's tag`,
            StageName: this.Name,
        };
    }
}

export class ConsentStage implements IQualificationStage {
    public readonly Name = 'Consent';
    public readonly RequiresInference = false;

    public async Evaluate(item: NormalizedItem, context: QualificationContext): Promise<QualificationVerdict> {
        const ctx = context as ConsentQualificationContext;
        const grant = ctx.Consent.get(item.ExternalID); // uuid-compare-ok: an RFC Message-ID / iCalUId / conversation id, not a UUID
        if (grant?.Kind === 'Tag') {
            return { Decision: 'Include', Reason: `${REASON_TAGGED} "${ctx.Tag}" by the mailbox owner`, StageName: this.Name };
        }
        if (grant?.Kind === 'Standing') {
            const where = `${grant.Domain} (${grant.Label})`;
            // NOT A DECISION, FOR MAIL. An exclusion lets the mail watermark pass the item, and the next run
            // never reads it again, so a probe that failed once would lose owned-account mail for good.
            // Throwing makes the engine record it Failed: the watermark holds and the next run decides it.
            // The calendar re-reads its rolling window every run, so an excluded meeting there is judged
            // again anyway; it keeps the plain refusal below. A meeting a calendar backfill (#518) read is
            // not read again once its progress passes it, so there the refusal is final: it fails closed
            // (nothing captured), Graph sends `sensitivity` on every event, and changing the backfill's
            // From re-reads the range.
            const ignoresSensitivity = ctx.StandingIgnoresSensitivity === true;
            const unreadable = ctx.Kind === 'Message' ? MarkUnreadable(item.Raw, ctx.Kind, ignoresSensitivity) : null;
            if (unreadable) throw new MarkUnreadableError(`Standing consent covers ${where}, but ${unreadable}; left for the next run.`);
            const refusal = StandingRefusal(item.Raw, ctx.Kind, ignoresSensitivity);
            return refusal
                ? { Decision: 'Exclude', Reason: `Standing consent covers ${where}, but ${refusal}`, StageName: this.Name }
                : { Decision: 'Include', Reason: `${REASON_STANDING}: ${where}`, StageName: this.Name };
        }
        if (grant) {
            // Only continuation is checked for sensitivity. A tag is the owner's explicit choice about
            // this item; a continuation is an inference about it, and a Private mark overrides that.
            // `StandingIgnoresSensitivity` does not reach here on purpose: it covers the standing grant only.
            if (IsSensitive(item.Raw, ctx.Kind)) {
                return { Decision: 'Exclude', Reason: 'In a tagged thread, but marked Personal/Private/Confidential', StageName: this.Name };
            }
            const relation = grant.Kind === 'Reply' ? 'reply to' : 'earlier message in the chain of';
            return { Decision: 'Include', Reason: `${REASON_PROVEN} ${relation} ${grant.Via}`, StageName: this.Name };
        }
        const known = item.Participants.some((p) => ctx.KnownAddresses?.has(p.Address.trim().toLowerCase()));
        return { Decision: 'Exclude', Reason: known ? REASON_UNTAGGED_KNOWN : REASON_UNTAGGED, StageName: this.Name };
    }
}

/**
 * The ids of the items no block, exclusion or Exclude rule will stop. Run before `ResolveConsent`, so an
 * item the cascade is going to exclude can never prove a reply or name an ancestor.
 */
export async function ConsentEligible(items: readonly NormalizedItem[], context: ConsentQualificationContext): Promise<Set<string>> {
    const prefilter = [new ConsentBlockStage(), new ExclusionStage(), new ExcludeOnlyRulesStage()];
    const eligible = new Set<string>();
    for (const item of items) {
        let excluded = false;
        for (const stage of prefilter) {
            if ((await stage.Evaluate(item, context)).Decision === 'Exclude') {
                excluded = true;
                break;
            }
        }
        if (!excluded) eligible.add(item.ExternalID);
    }
    return eligible;
}

export function ConsentStages(): IQualificationStage[] {
    return [new ConsentBlockStage(), new ExclusionStage(), new ExcludeOnlyRulesStage(), new ConsentStage()];
}
