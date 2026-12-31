/**
 * The key a provider id is stored under, in `Activity.ExternalID` and `ActivitySyncRunDetail.ExternalID`.
 *
 * Both columns are NVARCHAR(400), and they cannot simply be widened: `UQ_Activity_External` indexes
 * (SourceSystem, ExternalID), which at NVARCHAR(400) already takes 960 of SQL Server's 1,700 index-key
 * bytes, and no width bounds a Message-ID or an iCalendar UID anyway. Outlook gives a meeting from another
 * calendar system an iCalUId of its own header plus the sender's UID in hex, and a Google Calendar invite
 * came out at 448 characters. MJ refused to save it, the item failed every run, and because a failed item
 * keeps the backfill position where it is, the calendar never moved past it.
 *
 * So an id that fits is stored unchanged (every key written before this is still valid), and a longer one
 * becomes its own start plus a SHA-256 of the whole id, exactly the column's width. The same id always
 * gives the same key, which is what lets one meeting in two mailboxes stay one Activity. The full id is
 * not lost: the raw payload in `Activity.Details` keeps it.
 *
 * Every place that matches a stored id against an id read from Graph or from mail headers maps it with
 * this function (or, going the other way, reads the full id from `Details`).
 */
import { createHash } from 'node:crypto';

import { FitToWidth } from './column-width.js';
import type { NormalizedItem } from './types.js';

/** The width of `ExternalID` and `ExternalThreadID` on `Activity` and `ActivitySyncRunDetail` (NVARCHAR(400)). */
export const EXTERNAL_ID_MAX_LENGTH = 400;

/** The width of `Activity.ICalUID` (NVARCHAR(255)). */
// ProtocolLimit: Activity.ICalUID schema column width is NVARCHAR(255).
export const ICAL_UID_MAX_LENGTH = 255;

const HASH_MARK = '~sha256:';
const HASH_HEX_LENGTH = 64;
const HASHED_KEY = /~sha256:[0-9a-f]{64}>?$/;

/**
 * `id` when it fits the column; otherwise `<start>~sha256:<hex>`, at most 400 characters. A Message-ID
 * keeps its angle brackets, so a key still reads as a Message-ID; code that holds the full id from a
 * header or a reason (`ViaOf`) maps it with this function before comparing it with a stored key.
 */
export function ExternalKey(id: string): string {
    if (id.length <= EXTERNAL_ID_MAX_LENGTH) return id;
    const digest = createHash('sha256').update(id, 'utf8').digest('hex');
    const bracketed = id.startsWith('<') && id.endsWith('>');
    const inner = bracketed ? id.slice(1, -1) : id;
    const room = EXTERNAL_ID_MAX_LENGTH - HASH_MARK.length - HASH_HEX_LENGTH - (bracketed ? 2 : 0);
    const head = FitToWidth(inner, room);
    return bracketed ? `<${head}${HASH_MARK}${digest}>` : `${head}${HASH_MARK}${digest}`;
}

/**
 * Whether a stored key was cut by {@link ExternalKey}, so the full id has to come from the payload. Only
 * the shape it writes counts: the full width (one less when the cut dropped half a surrogate pair), a
 * hash at the end, and `<...>` either around the whole key or not at all. A long id with only an opening
 * `<` (not a valid Message-ID) is keyed without brackets, so its key starts with `<` and is not recognised
 * here: the re-read then asks by the key, finds nothing, and the capture counts as not read (`RereadMessageId`).
 */
export function IsHashedExternalKey(key: string): boolean {
    const fullWidth = key.length === EXTERNAL_ID_MAX_LENGTH || key.length === EXTERNAL_ID_MAX_LENGTH - 1;
    const balanced = key.startsWith('<') === key.endsWith('>');
    return fullWidth && balanced && HASHED_KEY.test(key);
}

/**
 * Deterministic, ASCII-lowercased key for `Activity.ICalUID` (`NVARCHAR(255)` / `VARCHAR(255)`).
 *
 * Trims ASCII whitespace (` `, `\t`, `\r`, `\n`) and folds ASCII `A-Z` to `a-z` so Node, SQL Server
 * (`TRANSLATE(TRIM(...))`), and PostgreSQL (`translate(btrim(...))`) produce 100% identical keys and
 * SHA-256 digests across every Unicode input (avoiding locale-specific Greek/Turkish case-folding
 * divergence). Values at or below 255 UTF-16 code units are stored verbatim; longer RFC 5545 /
 * Exchange wrapped UIDs become `<head>~sha256:<hex>` fitted to 255 UTF-16 code units.
 */
export function ICalUIDKey(iCalUID: string | null | undefined): string | null {
    if (typeof iCalUID !== 'string') return null;
    const normalized = iCalUID
        .replace(/^[ \t\r\n]+|[ \t\r\n]+$/g, '')
        .replace(/[A-Z]/g, (c) => c.toLowerCase());
    if (!normalized) return null;
    if (normalized.length <= ICAL_UID_MAX_LENGTH) return normalized;
    const digest = createHash('sha256').update(normalized, 'utf8').digest('hex');
    const room = ICAL_UID_MAX_LENGTH - HASH_MARK.length - HASH_HEX_LENGTH;
    const head = FitToWidth(normalized, room);
    return `${head}${HASH_MARK}${digest}`;
}

/**
 * The item with provider ids keyed to their columns: `ExternalID`, `ExternalThreadID`, and `ICalUID`. Applied
 * where items enter the engine, in every consent mode, so the Activity and its run detail store the same
 * key. Code that compares ids inside one batch (the consent intake) sees the full ids, before this.
 */
export function KeyedItem(item: NormalizedItem): NormalizedItem {
    const id = ExternalKey(item.ExternalID);
    const thread = item.ExternalThreadID === null ? null : ExternalKey(item.ExternalThreadID);
    const rawICalUID =
        item.ICalUID !== undefined
            ? item.ICalUID
            : typeof item.Raw?.['iCalUId'] === 'string'
              ? item.Raw['iCalUId']
              : null;
    const keyedICalUID = ICalUIDKey(rawICalUID);
    const sameICal = item.ICalUID === keyedICalUID || (item.ICalUID === undefined && keyedICalUID === null); // uuid-compare-ok: iCalendar UID, not a UUID
    return id === item.ExternalID && thread === item.ExternalThreadID && sameICal
        ? item
        : { ...item, ExternalID: id, ExternalThreadID: thread, ICalUID: keyedICalUID }; // uuid-compare-ok: an RFC Message-ID / iCalUId / conversation id, not a UUID
}
