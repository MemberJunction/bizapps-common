/**
 * @fileoverview The provider-neutral shapes every activity source speaks.
 *
 * Nothing downstream of a provider knows what produced an item, which is what makes a fixture
 * provider a genuine substitute rather than a mock: the fixture and a live mailbox hand over the
 * same type, so a test exercises the real code path instead of a parallel one.
 *
 * @module @mj-biz-apps/common-activity-sync
 */

/** Mirrors `CK_Activity_Direction`. */
export type ActivityDirection = 'Inbound' | 'Outbound' | 'Internal';

/** Mirrors `CK_ActivityLink_Role`. */
export type ActivityLinkRole =
    | 'Regarding'
    | 'Participant'
    | 'From'
    | 'To'
    | 'Cc'
    | 'Bcc'
    | 'Organizer'
    | 'Attendee'
    | 'LoggedFor';

/** Mirrors `CK_ActivityLink_IdentityKind`. */
export type ActivityIdentityKind = 'Email' | 'Phone' | 'ExternalUser';

/**
 * Runtime value lists for the two unions above, for validating link specs that arrive as data
 * (JSON params on `Common.LogActivity`) rather than as typed code. The compiler checks every
 * member is a legal union value; keep them in lockstep with the CHECK constraints.
 */
export const ACTIVITY_LINK_ROLES: readonly ActivityLinkRole[] = [
    'Regarding',
    'Participant',
    'From',
    'To',
    'Cc',
    'Bcc',
    'Organizer',
    'Attendee',
    'LoggedFor',
];

export const ACTIVITY_IDENTITY_KINDS: readonly ActivityIdentityKind[] = ['Email', 'Phone', 'ExternalUser'];

/**
 * The surface a provider reads.
 *
 * This is not decoration — it selects the watermark basis. See {@link WatermarkBasisForKind}.
 */
export type ActivitySourceKind = 'Message' | 'Calendar' | 'Social' | 'Chat';

/**
 * How a surface's watermark advances.
 *
 * `ItemTime` — the newest item's own timestamp. Valid only where a timestamp is always in the past.
 * `ObservationTime` — when the source looked. Required wherever an item can be dated in the FUTURE.
 */
export type WatermarkBasis = 'ItemTime' | 'ObservationTime';

/** One party on an item, as the source reports them — an address, not yet a person. */
export interface ItemParticipant {
    /** Lower-cased by the provider. Matching is case-insensitive and normalization belongs at the edge. */
    Address: string;
    Name: string | null;
    Role: ActivityLinkRole;
    /** Which identity column an unresolved link would use. */
    IdentityKind: ActivityIdentityKind;
}

/** A provider-neutral item, ready for qualification. */
export interface NormalizedItem {
    /**
     * The provider's own stable id — half of the dedupe key, paired with `SourceSystem`.
     *
     * For Graph this is the message id, NOT the RFC-822 `Message-ID` header. The distinction
     * matters: the RFC header is stable across mailboxes and the Graph id is not, so keying on the
     * Graph id means a message ingested from two mailboxes yields two rows.
     */
    ExternalID: string;
    /** Groups replies. Becomes `Activity.ExternalThreadID`. */
    ExternalThreadID: string | null;
    /**
     * RFC 5545 iCalendar UID for calendar events (null/undefined for non-calendar items).
     * Persisted to `Activity.ICalUID` (hash-keyed when longer than 255 chars) so the same meeting
     * synced across multiple internal mailboxes or projected from a meeting workspace deduplicates
     * cleanly onto a single CRM Activity.
     */
    ICalUID?: string | null;
    /** `ActivityType.Code` — resolved by CODE so renaming a type never breaks ingestion. */
    TypeCode: string;
    /** Becomes `Activity.Title`. */
    Subject: string;
    /** Body or preview. Becomes `Activity.Description`. */
    Body: string | null;
    StartedAt: Date;
    /** Set for calendar items; null for messages. */
    EndedAt: Date | null;
    /** Set for calendar items. */
    Location: string | null;
    /**
     * Whether the source says this item carries attachments.
     *
     * A FLAG, NOT THE ATTACHMENTS. Graph does not include attachment content in a message payload,
     * and listing them costs a call PER MESSAGE — which would be paid for every item fetched, including
     * the ones the rules go on to exclude. Rules are evaluated after fetch, so the cheap boolean rides
     * along here and the expensive fetch happens later, only for items that were actually included and
     * only when the deciding rule asked for attachments.
     *
     * False when the source does not say. Absent information is not the same as "no attachments", but
     * a provider that cannot tell us has given us nothing to act on, and guessing would mean a call per
     * message on the chance there is something there.
     */
    HasAttachments: boolean;
    Direction: ActivityDirection;
    Participants: ItemParticipant[];
    /**
     * The item was called off and did not happen.
     *
     * First-class rather than something to dig out of `Raw`, because the write branches on it:
     * `CK_Activity_Status` allows `'Cancelled'`, so a cancelled meeting is recorded as cancelled
     * rather than as completed. Always false for messages — a sent mail cannot be un-sent.
     */
    Cancelled: boolean;
    /** The provider payload, verbatim. Stringified into `Activity.Details`. */
    Raw: Record<string, unknown>;
}

/** What the engine asks a provider for. */
export interface ActivitySourceQuery {
    /** The account/mailbox/handle to read, from `ActivitySyncConnection.Mailbox`. */
    Mailbox: string;
    /**
     * The watermark — `ActivitySyncConnection.LastSyncAt`. Null on a first run.
     *
     * ADVISORY TO THE PROVIDER, NOT A GUARANTEE. Several transports expose no date filter at all
     * (MJ's `GetMessagesParams` is `{ Identifier, NumMessages, UnreadOnly, IncludeHeaders }`), so a
     * provider may have to fetch the most recent `Limit` and let the engine discard what it has
     * already seen.
     */
    Since: Date | null;
    /**
     * Hard cap on items returned. The calendar surface, which re-reads a fixed window every run,
     * uses it as the size of one page and pages through the window (bounded by
     * `DEFAULT_MAX_CALENDAR_PAGES`), so a window holding more than `Limit` events is still read.
     */
    Limit: number;
    /**
     * Read specific items instead of the next window. When set, `Since` does not filter the result:
     * a lookup asks for items by what they ARE, not by when they arrived.
     *
     * `Tagged` is the late-tag sweep: an owner who tags a six-week-old email today changes its
     * `lastModifiedDateTime`, not its `receivedDateTime`, so the window read never sees it again.
     * `MessageIds` re-reads known messages by RFC Message-ID, to find a tag that was removed and an
     * ancestor that a tagged reply names.
     */
    Lookup?: ActivityLookup;
    /**
     * The caller will judge STANDING CONSENT on what comes back, so it needs each message's Private
     * mark and class. A transport whose mail arrives without them (MJ 6.2 drops `$expand`) may spend
     * extra requests to learn them; without this flag it must not, because no other decision reads
     * them. Absent means false: mail then arrives unmarked, and standing consent treats an unmarked
     * message as undecided, never as consented.
     */
    ReadPrivateMarks?: boolean;
    /**
     * With `ReadPrivateMarks`: standing consent ignores the Personal/Private/Confidential mark
     * (`Settings.Consent.StandingIgnoresSensitivity`), so the caller needs only each message's CLASS,
     * to tell a bounce, a receipt or an automatic reply from a person's mail. A transport that learns
     * the mark and the class with separate requests skips the ones that serve only the mark. Absent
     * means false: both are learned.
     */
    StandingIgnoresSensitivity?: boolean;
    /**
     * CALENDAR ONLY: also read past meetings from this instant up to where the rolling window begins,
     * a bounded slice per pass (`Settings.CalendarBackfill`, see `CalendarBackfillFromSettings`). The
     * engine passes the recorded progress, or the configured start before any. Absent: no backfill.
     */
    CalendarBackfillFrom?: Date;
}

export type ActivityLookup =
    /** Tagged items with `ModifiedSince <= lastModifiedDateTime < ModifiedBefore` (either bound optional). */
    | { Kind: 'Tagged'; Tag: string; ModifiedSince: Date | null; ModifiedBefore?: Date | null }
    | { Kind: 'MessageIds'; MessageIds: string[] }
    /** Every message in these conversations, so a late tag can find the replies already behind the watermark. */
    | { Kind: 'Conversations'; ConversationIds: string[] };

/** Whatever a provider's transport handed back, before normalization. */
export interface RawBatch {
    Payloads: Record<string, unknown>[];
    /** Reported, never thrown — a partial batch is still worth filing. */
    Issues: string[];
    /**
     * The read hit its limit while a watermark was in play, so items OLDER than the ones returned
     * may still be unread. The watermark must NOT advance past a capped batch: Graph returns
     * newest-first, so the newest item in a capped batch is the newest in the mailbox, and
     * advancing to it steps over everything between the old watermark and the oldest item
     * returned — losing that mail permanently and silently.
     *
     * Withholding the watermark instead costs a re-read that de-duplication absorbs. Those two
     * costs are not comparable, which is the rule `watermark.ts` already states.
     */
    Capped?: boolean;
    /**
     * The read covered everything received up to this instant and stopped short of the present.
     *
     * Set by a transport that reads oldest-window-first and ran out of requests before catching up.
     * When the window was empty, the watermark moves to this point so the next pass continues where
     * this one stopped; when items were ingested, the watermark is clamped to the smaller of
     * `ReadThrough` and the newest item timestamp so a received-time window cannot step past the
     * sent-time filter of a delayed message. Ignored when `Capped`.
     */
    ReadThrough?: Date;
    /**
     * How far a calendar BACKFILL read (`ActivitySourceQuery.CalendarBackfillFrom`): every meeting
     * starting before this instant and after the start it was given has been returned. Equal to the
     * rolling window's start when the backfill caught up. Independent of `Capped` and `ReadThrough`,
     * which describe the rolling read.
     */
    BackfillThrough?: Date;
}

/** One provider pass. */
export interface ActivitySourceBatch {
    Items: NormalizedItem[];
    /**
     * Advanced from the ITEMS (or the observation), never from a bare clock read at the end of the
     * run: a wall-clock watermark skips anything that arrives while the run is in flight, whereas
     * an item-derived one cannot, because it never claims to have seen past the newest thing it
     * actually saw.
     */
    HighWatermark: Date | null;
    Issues: string[];
    /**
     * The read hit its limit, so there may be more than `Items` holds. A lookup's caller must not treat a
     * capped answer as complete (a missing copy is not a removed tag; an unread window is not swept).
     */
    Capped?: boolean;
    /** `RawBatch.BackfillThrough`, passed through: how far a calendar backfill read. */
    BackfillThrough?: Date;
    /**
     * True when the provider did not complete a look — a throw from FetchRaw / transport / auth —
     * not an empty mailbox and not a deliberate live-fetch refusal. The engine must not treat
     * this as Success or clear LastError.
     */
    Failed?: boolean;
}

/**
 * The watermark basis a surface requires.
 *
 * A CALENDAR source must never advance on `max(StartedAt)`. A meeting's start is routinely in the
 * FUTURE, so one December event sets the watermark to December and every meeting created afterwards
 * for an earlier date is filtered out as already-seen — permanently, and with no error. The
 * calendar simply stops ingesting.
 */
export function WatermarkBasisForKind(kind: ActivitySourceKind): WatermarkBasis {
    return kind === 'Calendar' ? 'ObservationTime' : 'ItemTime';
}
