/**
 * Text a provider hands over, fitted to the column it is stored in.
 *
 * MJ refuses a row whose text is longer than its column, and a refused sync row is not a one-off: the
 * same item comes back on the next run and is refused again, and a failed item holds the backfill
 * position and the watermark where they are. So every provider text with a column narrower than what a
 * provider can send is fitted before it is saved. Ids are keyed (`ExternalKey`), because they must stay
 * unique and comparable; free text is cut, because nothing matches on it.
 */

// ProtocolLimit: Activity.Location is NVARCHAR(500); Graph sets no length for a location's display name.
export const ACTIVITY_LOCATION_MAX_LENGTH = 500;
// ProtocolLimit: ActivityLink.IdentityValue is NVARCHAR(320); an address is at most 254 characters (RFC 5321).
export const IDENTITY_VALUE_MAX_LENGTH = 320;

/** `text` cut to `width` UTF-16 units, one fewer when the cut would split a surrogate pair. */
export function FitToWidth(text: string, width: number): string {
    if (text.length <= width) return text;
    const cut = text.slice(0, width);
    const last = cut.charCodeAt(cut.length - 1);
    return last >= 0xd800 && last <= 0xdbff ? cut.slice(0, -1) : cut;
}
