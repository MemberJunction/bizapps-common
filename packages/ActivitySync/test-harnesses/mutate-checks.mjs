/**
 * Mutation driver for @mj-biz-apps/common-activity-sync.
 *
 * Sales' in-place mutate-checks.mjs dropped M-AC3–M-AC11 when ingest moved here; those
 * checks can no longer be felled from bizapps-sales. This is the explicit answer:
 * mutants for engine-owned behaviour live in this package and run this package's vitest.
 *
 * Restores from a copy, not git, so a dirty tree is safe.
 *
 *   node test-harnesses/mutate-checks.mjs
 *   node test-harnesses/mutate-checks.mjs M-AC11
 *   node test-harnesses/mutate-checks.mjs --check-anchors
 *
 * `--check-anchors` only asserts every anchor matches exactly once, without mutating or running
 * vitest. It takes well under a second, so build.yml runs it on every PR: a stale anchor is how
 * this harness has rotted before, and a SKIP should fail the change that caused it. The full run
 * is in mutants.yml.
 */
import { copyFileSync, readFileSync, writeFileSync, rmSync, mkdtempSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { createSuiteRunner, requireKnownMutants } from '../../../test-harnesses/mutation-suite.mjs';

const PKG = join(dirname(fileURLToPath(import.meta.url)), '..');

const STAGES = 'src/stages.ts';
const GRAPH = 'src/providers/MSGraphActivitySyncProvider.ts';
const WRITER = 'src/writer.ts';
const WATER = 'src/watermark.ts';
const LOAD = 'src/load.ts';
const ACTION = 'src/action-result.ts';
const TRANSPORT = 'src/providers/GraphCommunicationTransport.ts';
const ENGINE = 'src/ActivitySyncEngine.ts';
// Added with the attestation and calendar work. The harness covered neither file, so every
// mutation aimed at the gate or the calendar window reported all-clear by never opening them.
const MSGTRANSPORT = 'src/providers/MessageTransport.ts';
const CALENDAR = 'src/providers/GraphCalendarTransport.ts';
const RECORDED = 'src/providers/RecordedMessageTransport.ts';
// Both of these had changesets enumerating mutations that were "all caught" and NO registered
// mutants at all. The mutations were run by hand at the time and nothing kept them, which is the
// defect this package keeps being written against, applied to its own evidence.
const PARTS = 'src/participants.ts';
const ATTACH = 'src/attachments.ts';
const CALPROVIDER = 'src/providers/MSGraphCalendarSyncProvider.ts';
const MAPPER = 'src/providers/GraphMessageMapper.ts';
const CAPTURE = 'src/content-capture.ts';
const BASE = 'src/BaseActivitySyncProvider.ts';
// The Private-mark probe on MJ 6.2 (#506): its fail-closed guards are the feature, so each one is pinned.
const CONSENT = 'src/consent.ts';
const CSTAGES = 'src/consent-stages.ts';
const INTAKE = 'src/consent-intake.ts';
// An id longer than the ExternalID column (PR #551). Its hand-run mutations are registered here, so they
// keep proving their tests instead of living only in the PR body.
const KEY = 'src/external-key.ts';
// One item that cannot stop a mailbox: provider text fitted to its column, a stuck item set aside, refused
// saves logged, and a person's pause kept (engine.stuck-items.test.ts).
const COLUMN = 'src/column-width.ts';

const PRODUCT = [
    /**
     * THE ATTESTATION. Three mutants, because the gate guards reading an organisation's mail and its
     * description promised more than it enforced: `Confirmed` and `ConfirmedAt` were compile-time
     * shapes only, so any untyped caller opened tenant-wide Mail.Read AND Calendars.Read with neither.
     */
    {
        id: 'M-LM1',
        file: MSGTRANSPORT,
        expect: ['requires a person on either decision'],
        from: '    if (attestation.Confirmed !== true) {',
        to: '    if (false) {',
    },
    {
        id: 'M-LM2',
        file: MSGTRANSPORT,
        expect: ['requires a person on either decision'],
        from: '    if (!(confirmedAt instanceof Date) || Number.isNaN(confirmedAt.getTime())) {',
        to: '    if (false) {',
    },
    {
        id: 'M-LM3',
        file: MSGTRANSPORT,
        expect: ['rejects an attestation with nobody answerable for it'],
        from: "    if (!attestation.ConfirmedBy?.trim()) {",
        to: '    if (false) {',
    },
    /**
     * DEFECT #2, both halves. Reverting the engine to a hard-coded `[]` -- the literal original defect
     * -- passed 330 of 330 before `engine.internal-domains.test.ts` existed, because the only test
     * driving `Run` stubbed every lookup to empty.
     */
    {
        id: 'M-ID1',
        file: ENGINE,
        expect: ['passes the rule set'],
        from: '            InternalDomains: internalDomains.Rows,',
        to: '            InternalDomains: [],',
    },
    {
        id: 'M-ID2',
        file: ENGINE,
        expect: ['fails the run when the column cannot be parsed, rather than degrading to empty'],
        from: '        if (internalDomains.Failed)',
        to: '        if (false)',
    },
    /**
     * THE REPORTING PATH. A run that succeeds still has to record what it reported.
     *
     * RE-AIMED. The anchor carried `.slice(0, 4000)`, which was removed when that truncation came out
     * of the run's issue list -- so it matched nothing and reported SKIP, which reads as covered while
     * testing nothing. It had been skipping on `next` since, not only here.
     */
    {
        id: 'M-RP1',
        file: ENGINE,
        expect: ['writes its issues to the run row, not just to memory'],
        from: "            run.ErrorMessage = result.Issues.length > 0 ? result.Issues.join(' | ') : null;",
        to: '            run.ErrorMessage = null;',
    },
    {
        id: 'M-RP2',
        file: ENGINE,
        expect: ['defaults to the registered sink when none is passed'],
        from: '        private readonly fileSink: ActivityFileSink | null = HostActivityFileSink(),',
        to: '        private readonly fileSink: ActivityFileSink | null = null,',
    },
    /**
     * SKIPPED-CONTENT RETENTION. The whole feature was migrated, documented, CHECK-constrained and
     * unreachable: ResolveCapturePlan had zero callers, so a policy of SubjectEncrypted retained
     * nothing and the misconfiguration it refuses never fired. M-CAP1 is the literal revert.
     */
    {
        id: 'M-CAP1',
        file: ENGINE,
        expect: ['writes ciphertext and the key that opens it, together'],
        from: '                    const plaintext = ContentToCapture(capture.Capture, detail.Item);',
        to: '                    const plaintext = null;',
    },
    {
        id: 'M-CAP2',
        file: ENGINE,
        expect: ['refuses a policy above None with no key anywhere'],
        from: '            capture = ResolveCapturePlan(',
        to: "            capture = ((a, b) => ({ Capture: 'None', EncryptionKeyID: b }))(",
    },
    {
        id: 'M-CAP3',
        file: ENGINE,
        expect: ['refuses when the host registered no cipher, naming the way out'],
        from: "        if (capture.Capture !== 'None' && !this.cipher) {",
        to: '        if (false) {',
    },
    /**
     * `Duplicate` back in the captured set — the state this PR shipped with until review. A duplicate is
     * filed and its Activity holds the content, so capturing it is an encrypted second copy of ordinary
     * mail; on the calendar surface, about sixty of them per meeting.
     */
    {
        id: 'M-CAP11',
        file: ENGINE,
        expect: ['writes nothing for a DUPLICATE, which is already filed'],
        from: "                const skipped = detail.Decision === 'Excluded' || detail.Decision === 'Failed';",
        to: "                const skipped = detail.Decision === 'Excluded' || detail.Decision === 'Duplicate' || detail.Decision === 'Failed';",
    },
    /**
     * `Failed` OUT of it — the direction a tidy-up would take while dropping `Duplicate`, and the one
     * case where nothing else holds the message at all.
     */
    {
        id: 'M-CAP12',
        file: ENGINE,
        expect: ['DOES write for a Failed message, which is the one nothing else holds'],
        from: "                const skipped = detail.Decision === 'Excluded' || detail.Decision === 'Failed';",
        to: "                const skipped = detail.Decision === 'Excluded';",
    },
    {
        id: 'M-CAP4',
        file: ENGINE,
        expect: ['writes nothing for a message it DID file'],
        from: "                const skipped = detail.Decision === 'Excluded' || detail.Decision === 'Failed';",
        to: '                const skipped = true;',
    },
    {
        id: 'M-CAP5',
        file: ENGINE,
        expect: ['takes the provider type default when the connection says nothing'],
        from: "                    (typeRow?.DefaultSkippedContentPolicy as SkippedContentPolicy | null) ?? 'None',",
        to: "                    'None',",
    },
    {
        id: 'M-CAP6',
        file: ENGINE,
        expect: ['lets the connection override the key'],
        from: '                connection.EncryptionKeyID ?? typeRow?.DefaultEncryptionKeyID ?? null,',
        to: '                typeRow?.DefaultEncryptionKeyID ?? null,',
    },
    {
        id: 'M-CAP7',
        file: ENGINE,
        expect: ['is what the engine defaults to'],
        from: '        private readonly cipher: ActivityContentCipher | null = HostActivityContentCipher(),',
        to: '        private readonly cipher: ActivityContentCipher | null = null,',
    },
    /**
     * A key recorded without ciphertext violates CK_ActivitySyncRunDetail_ContentKey, so the
     * ciphertext is assigned FIRST and a throw from Encrypt leaves neither. This mutant swaps the
     * two.
     *
     * RE-ANCHORED when Encrypt grew a `contextUser` argument and the call went multi-line. The old
     * anchor was the single-line form, so it matched zero times and reported SKIP -- covered-looking
     * while testing nothing, on the mutant this PR's description singles out, for the second time.
     * The FULL run is what caught it; running only the mutant added alongside would not have.
     *
     * Anchors are matched against LF by the driver, so what appears below is the two-character
     * escape, never an actual line break.
     */
    {
        id: 'M-CAP8',
        file: ENGINE,
        expect: ['the key must not be recorded without the ciphertext'],
        from: [
            '                            row.CapturedContent = await this.cipher.Encrypt(',
            '                                plaintext,',
            '                                capture.EncryptionKeyID,',
            '                                user,',
            '                            );',
            '                            row.EncryptionKeyID = capture.EncryptionKeyID;',
        ].join('\n'),
        to: [
            '                            row.EncryptionKeyID = capture.EncryptionKeyID;',
            '                            row.CapturedContent = await this.cipher.Encrypt(',
            '                                plaintext,',
            '                                capture.EncryptionKeyID,',
            '                                user,',
            '                            );',
        ].join('\n'),
    },
    {
        id: 'M-CAP9',
        file: CAPTURE,
        expect: ['keeps subject and body for FullEncrypted'],
        // Backslash-n twice over: the source holds the two-character escape inside a template
        // literal, not an actual line break.
        from: '    return body ? `${subject}\\n\\n${body}` : subject;',
        to: '    return subject;',
    },
    {
        id: 'M-CAP10',
        file: CAPTURE,
        expect: ['still reports a subject-less message rather than returning nothing'],
        from: "    const subject = item.Subject?.trim() || '(no subject)';",
        to: "    const subject = item.Subject ?? '';",
    },
    /**
     * THE REFUSAL'S ACTIONABLE HALF. Every other assertion in the suite compares against the
     * `LIVE_GRAPH_REFUSAL` constant, so the message could be trimmed back to "Live Graph fetch is
     * disabled." with the suite still green -- which is how it came to name only the scoped decision,
     * and a function rather than the environment variables a deployment actually sets.
     */
    {
        id: 'M-REF1',
        file: GRAPH,
        expect: ['names the configuration a deployment actually sets'],
        from: "    'sets its ACTIVITY_SYNC_MAILBOX_POLICY_* variables (see @mj-biz-apps/common-server); anything ' +",
        to: "    'is configured by whoever deploys it; anything ' +",
    },
    {
        id: 'M-REF2',
        file: GRAPH,
        expect: ['offers BOTH decisions, not only the scoped one'],
        from: "    'not and the tenant-wide grant is accepted deliberately, in writing, by a named person on a ' +",
        to: "    'not, in which case scope it first. Also ' +",
    },
    /**
     * THE MAPPER'S READ of Graph's own flag. If it stopped reading `hasAttachments`, every rule that
     * asks for attachments would quietly find none on every real message -- the attachment feature
     * doing nothing, on a run that reports success.
     */
    {
        id: 'M-MAP1',
        file: MAPPER,
        expect: ['marks exactly the one message that carries attachments'],
        from: '        HasAttachments: message.hasAttachments === true,',
        to: '        HasAttachments: false,',
    },
    /**
     * INTERNAL DOMAINS, the parsing half. An empty list is not a disabled filter, it is an INVERTED
     * one -- every participant counts as External -- so each way of quietly producing an empty or
     * wrong list is its own mutant.
     */
    {
        id: 'M-PA1',
        file: PARTS,
        expect: ['refuses text that is not JSON'],
        from: "            Issue: `Rule set \"${ruleSetName}\" has InternalDomains that is not valid JSON. Expected an array like [\"bluecypress.io\"].`,",
        to: '            Issue: undefined,',
    },
    {
        id: 'M-PA2',
        file: PARTS,
        expect: ['refuses valid JSON that is not an array'],
        from: '    if (!Array.isArray(parsed)) {',
        to: '    if (false) {',
    },
    {
        id: 'M-PA3',
        file: PARTS,
        expect: ['normalises case and a leading @', 'de-duplicates rather than counting a domain twice'],
        from: "        const d = String(entry ?? '').trim().toLowerCase().replace(/^@/, '');",
        to: "        const d = String(entry ?? '').trim();",
    },
    {
        id: 'M-PA4',
        file: PARTS,
        expect: ['de-duplicates rather than counting a domain twice'],
        from: '        if (d && !domains.includes(d)) domains.push(d);',
        to: '        if (d) domains.push(d);',
    },
    {
        id: 'M-PA5',
        file: PARTS,
        expect: ['drops empty entries instead of matching an empty domain'],
        from: '        if (d && !domains.includes(d)) domains.push(d);',
        to: '        if (!domains.includes(d)) domains.push(d);',
    },
    /** The warning is how the ORIGINAL defect would have been visible. Silencing it is the regression. */
    {
        id: 'M-PA6',
        file: PARTS,
        expect: ['warns when a scoped rule has no domains to work with'],
        from: '    if (internalDomains.length > 0) return null;',
        to: '    if (true) return null;',
    },
    {
        id: 'M-PA7',
        file: PARTS,
        expect: ['does not treat Any as a participant test'],
        from: "    const scoped = rules.filter((r) => r.ParticipantScope && r.ParticipantScope !== 'Any');",
        to: '    const scoped = rules.filter((r) => r.ParticipantScope);',
    },
    /**
     * ATTACHMENTS. Same situation: an enumerated "all caught" list with nothing registered behind it.
     * Every one of these is a file silently not stored on a run that reports success.
     */
    {
        id: 'M-AT1',
        file: ATTACH,
        expect: ['does not look when the rule did not ask'],
        from: '    const wanted = rule?.IncludeAttachments === true;',
        to: '    const wanted = rule?.IncludeAttachments !== false;',
    },
    {
        id: 'M-AT2',
        file: ATTACH,
        expect: ['does not look when the source says there are none'],
        from: '    const fetch = wanted && item?.HasAttachments === true;',
        to: '    const fetch = wanted;',
    },
    {
        id: 'M-AT3',
        file: ATTACH,
        expect: ['treats zero and negative as no cap rather than "keep nothing"'],
        from: "        MaxBytes: typeof cap === 'number' && cap > 0 ? cap : null,",
        to: "        MaxBytes: typeof cap === 'number' ? cap : null,",
    },
    {
        id: 'M-AT4',
        file: ATTACH,
        expect: ['keeps nothing at all when the policy says not to fetch'],
        from: '    if (!policy.Fetch) return selection;',
        to: '    if (false) return selection;',
    },
    {
        id: 'M-AT5',
        file: ATTACH,
        expect: ['drops inline images but records that it did'],
        from: '        if (candidate.IsInline === true) {',
        to: '        if (false) {',
    },
    {
        id: 'M-AT6',
        file: ATTACH,
        expect: ['skips an unmeasurable file while a cap is in force'],
        from: "        if (policy.MaxBytes !== null && !(typeof candidate.Size === 'number' && candidate.Size >= 0)) {",
        to: '        if (false) {',
    },
    /** Off-by-one at the cap boundary: `>` keeps a file exactly at the cap, `>=` discards it. */
    {
        id: 'M-AT7',
        file: ATTACH,
        expect: ['keeps a file exactly at the cap'],
        from: '        if (policy.MaxBytes !== null && candidate.Size > policy.MaxBytes) {',
        to: '        if (policy.MaxBytes !== null && candidate.Size >= policy.MaxBytes) {',
    },
    {
        id: 'M-AT8',
        file: ATTACH,
        expect: ['says nothing when nothing was dropped'],
        from: '    if (selection.Skipped.length === 0) return null;',
        to: '    if (false) return null;',
    },
    /**
     * THE REPLAY CAP, on a FIRST run. `capped && !!query.Since` left the first run of a truncated
     * replay uncapped, so a newest-first recording wrote a watermark NEWER than the payloads it had
     * withheld -- the live defect, reached without a prior watermark, in durable state a later live
     * transport inherits.
     */
    {
        id: 'M-RC1',
        file: RECORDED,
        expect: ['a truncated first replay yields no watermark'],
        from: '        return { Payloads: payloads, Issues: issues, Capped: capped };',
        to: '        return { Payloads: payloads, Issues: issues, Capped: capped && !!query.Since };',
    },
    /**
     * THE REST OF THE CALENDAR READ. Its changeset enumerated these as "all caught" while the harness
     * carried exactly one mutant for the file. Each is a way for a calendar sync to report Success
     * over data it did not read, or read wrongly.
     */
    {
        id: 'M-CAL1',
        file: CALENDAR,
        expect: ['sends BOTH bounds, which is what makes Graph expand recurring series', 'reaches forward as well as back'],
        from: '                EndDateTime: end,',
        to: '                EndDateTime: undefined,',
    },
    {
        id: 'M-CAL2',
        file: CALENDAR,
        expect: ['falls back to a lookback and says so'],
        from: '        if (!query.Since) {',
        to: '        if (false) {',
    },
    {
        id: 'M-CAL3',
        file: CALENDAR,
        expect: ['asks for cancelled events, because the mapper models them'],
        from: '                IncludeCancelled: true,',
        to: '                IncludeCancelled: false,',
    },
    {
        id: 'M-CAL4',
        file: CALENDAR,
        expect: ['reads SourceData, not the normalized Events'],
        from: '            Events: (result.SourceData ?? []) as Record<string, unknown>[],',
        to: '            Events: (result.Events ?? []) as Record<string, unknown>[],',
    },
    {
        id: 'M-CAL5',
        file: CALENDAR,
        expect: ['warns when recurrence was not expanded despite a bounded window'],
        from: '            if (read.RecurrenceExpanded === false && !issues.includes(RECURRENCE_NOT_EXPANDED)) {',
        to: '            if (false) {',
    },
    {
        id: 'M-CAL6',
        file: CALENDAR,
        expect: ['throws when Graph refuses, instead of reporting an empty calendar'],
        from: '        if (!result?.Success) {',
        to: '        if (false) {',
    },
    {
        id: 'M-CAL7',
        file: CALENDAR,
        expect: ['flags a read that cannot page past an instant, which may have left events behind'],
        from: "                return { Payloads: payloads, Stop: 'Stuck', Cursor: cursor, Pages: page + 1 };",
        to: "                return { Payloads: payloads, Stop: 'Done', Cursor: cursor, Pages: page + 1 };",
    },
    {
        id: 'M-CAL9',
        file: CALENDAR,
        expect: ['stops at the page budget and says the window holds more'],
        from: "        const capped = rolling.Stop !== 'Done';",
        to: "        const capped = rolling.Stop === 'Stuck';",
    },
    /** A replayed calendar run that claims to be live writes rows indistinguishable from real ones. */
    {
        id: 'M-CAL8',
        file: CALPROVIDER,
        expect: ['reports IsLive from the transport rather than claiming true'],
        from: '        return this.Transport?.IsLive ?? true;',
        to: '        return true;',
    },
    /**
     * SURFACE DISPATCH. One connection drives two surfaces from the same type row; handing the mail
     * driver to the calendar pass built a MAIL transport, fed message payloads to the event mapper,
     * and dropped every one for having no start time -- reported as a successful, empty calendar.
     */
    {
        id: 'M-SD1',
        file: ENGINE,
        expect: ['tells the calendar surface the CALENDAR driver'],
        from: "    const declared = kind === 'Calendar' ? typeRow?.CalendarDriverClass : typeRow?.DriverClass;",
        to: '    const declared = typeRow?.DriverClass;',
    },
    {
        id: 'M-SD2',
        file: ENGINE,
        expect: ['treats a blank column as absent'],
        from: '    return declared?.trim() ? declared.trim() : fallback;',
        to: '    return declared ?? fallback;',
    },
    /**
     * THE CALENDAR WINDOW. `WatermarkBasisForKind('Calendar')` is ObservationTime -- when we last
     * LOOKED -- and StartDateTime filters on the EVENT'S own time. Using one as the other means a
     * back-dated meeting is never read, on any run, with no issue and Success = true.
     */
    {
        id: 'M-CW1',
        file: CALENDAR,
        expect: ['does NOT start the window at the watermark'],
        from: '        const start = new Date(now.getTime() - this.LookbackDays * 86_400_000);',
        to: '        const start = query.Since ?? new Date(now.getTime() - this.LookbackDays * 86_400_000);',
    },
    {
        id: 'M-AC6',
        file: STAGES,
        expect: ['exclusions run first and an Include rule cannot outrank them'],
        from: '    return [new ExclusionStage(), new RulesStage(), new KnownParticipantStage()];',
        to: '    return [new RulesStage(), new ExclusionStage(), new KnownParticipantStage()];',
    },
    {
        id: 'M-AC11',
        file: GRAPH,
        expect: ['Graph provider refuses live fetch until an Application Access Policy exists'],
        from: '        if ((this.Transport?.IsLive ?? true) && !this.AllowLiveFetch) {',
        to: '        if (false && (this.Transport?.IsLive ?? true) && !this.AllowLiveFetch) {',
    },
    {
        // The exemption that lets a REPLAY run without the live opt-in. Widening it to every
        // transport would re-open the tenant-wide read behind a flag that still reads as off.
        id: 'M-AC23',
        file: GRAPH,
        expect: ['refuses with the tenant-wide warning when live fetch is not opted in'],
        from: '        if ((this.Transport?.IsLive ?? true) && !this.AllowLiveFetch) {',
        to: '        if (false && !this.AllowLiveFetch) {',
    },
    {
        // An absent transport must be the STRICTER case. Defaulting it to non-live would let the
        // default construction slip past the refusal entirely.
        id: 'M-AC24',
        file: GRAPH,
        expect: ['prefers the tenant-wide warning in the DEFAULT construction'],
        from: '        if ((this.Transport?.IsLive ?? true) && !this.AllowLiveFetch) {',
        to: '        if ((this.Transport?.IsLive ?? false) && !this.AllowLiveFetch) {',
    },
    {
        // The one-message bug, restored. This shape reported a clean empty sync for a mailbox that
        // had exactly one new message.
        id: 'M-AC25',
        file: GRAPH,
        expect: ['maps exactly ONE payload rather than silently dropping it'],
        from: '        const mapped = MapGraphMessages(isEnvelope ? only : raw.Payloads, query.Mailbox);',
        to: '        const mapped = MapGraphMessages(raw.Payloads.length === 1 ? raw.Payloads[0] : raw.Payloads, query.Mailbox);',
    },
    {
        // IsLive must follow the TRANSPORT. Hard-coding it true again would make a replayed run
        // indistinguishable from a real one in the database.
        id: 'M-AC26',
        file: GRAPH,
        expect: ['reports IsLive from the transport, not from the class'],
        from: '        return this.Transport?.IsLive ?? true;',
        to: '        return true;',
    },
    {
        // The CredentialsRef read itself. Ignoring the column again puts us back where we started:
        // a connection naming its credential and being silently disregarded.
        id: 'M-AC29',
        file: GRAPH,
        expect: ['refuses with a CredentialsRef-specific message when the connection names none'],
        from: "        const ref = (context.CredentialsRef ?? '').trim();",
        to: "        const ref = 'always-set';",
    },
    {
        // A constructor-supplied transport must win. Dropping this guard lets a database row swap
        // out what a caller handed in.
        id: 'M-AC30',
        file: GRAPH,
        expect: ['NEVER replaces a transport given to the constructor'],
        // Single-line anchor ON PURPOSE. A multi-line one embedded LF and silently stopped
        // matching the moment the file was checked out with CRLF — the mutant then SKIPPED,
        // which reads as 'not proven' rather than 'broken', and is exactly the quiet failure
        // this harness exists to catch.
        from: '        if (this.Transport) {',
        to: '        if (false && this.Transport) {',
    },
    {
        // A swallowed transport failure becomes a successful empty sync, which clears LastError and
        // advances the watermark past mail nobody read.
        id: 'M-AC27',
        file: TRANSPORT,
        expect: ['THROWS when Graph reports failure, rather than returning an empty batch'],
        // Anchored with its throw: the lookup path repeats the guard line (its mutant would be a different check).
        from: '        if (!result?.Success) {\n            throw new Error(result?.ErrorMessage?.trim() || `Graph returned no result for mailbox ',
        to: '        if (false && !result?.Success) {\n            throw new Error(result?.ErrorMessage?.trim() || `Graph returned no result for mailbox ',
    },
    {
        // Dropping the credential guard lets an empty secret reach MJ, which then silently falls
        // back to environment variables and reads whatever mailbox those point at.
        id: 'M-AC28',
        file: TRANSPORT,
        expect: ['refuses an incomplete credential and NAMES the missing fields'],
        from: '        if (missing.length > 0) {',
        to: '        if (false && missing.length > 0) {',
    },
    {
        id: 'M-AC18',
        file: WRITER,
        expect: ['stores a cancelled meeting as Cancelled, not Logged'],
        from: "        activity.Status = input.Item.Cancelled ? 'Cancelled' : 'Logged';",
        to: "        activity.Status = 'Logged';",
    },
    {
        id: 'M-AC19',
        file: WATER,
        expect: ['uses OBSERVATION time for a calendar surface, never the item time'],
        from: '        return items.length > 0 ? observedAt : null;',
        to: '        return newestStartedAt(items);',
    },
    {
        id: 'M-AC20',
        file: WATER,
        expect: ['withholds the advance on ANY failure — one is enough'],
        from: '    return outcome.Failed === 0;',
        to: '    return true;',
    },
    {
        id: 'M-AC21',
        file: WATER,
        expect: ['calendar Graph reports observation time, not the event start'],
        from: '        return items.length > 0 ? observedAt : null;',
        to: '        return newestStartedAt(items);',
    },
    {
        id: 'M-AC22',
        file: LOAD,
        expect: ['does not convert a failed read into an empty list'],
        from: '    if (!success) return { Failed: true, Issue: `${what} lookup failed.` };',
        to: '    if (!success) return { Failed: false, Rows: [] };',
    },
    {
        id: 'M-B2',
        file: ACTION,
        expect: ['does not report NO_CONNECTIONS when the connection load failed'],
        from: '    if (!fleet.Success && fleet.ConnectionsAttempted === 0) {',
        to: '    if (false && !fleet.Success && fleet.ConnectionsAttempted === 0) {',
    },
    // --- Exclusions: switched off, and the window of items they cover. Three columns that existed
    // --- with no reader, so every one of these mutants was the shipping behaviour until now.
    {
        id: 'M-AC31',
        file: STAGES,
        expect: ['does not apply when disabled', 'lets the item through when the exclusion is switched off'],
        from: '    if (exclusion.IsEnabled === false) return false;',
        to: '',
    },
    {
        // Absence must not read as "off": a row loaded without the column would stop excluding, which
        // is the direction that lets mail through.
        id: 'M-AC32',
        file: STAGES,
        expect: ['applies when the flag is absent, rather than assuming off'],
        from: '    if (exclusion.IsEnabled === false) return false;',
        to: '    if (!exclusion.IsEnabled) return false;',
    },
    {
        id: 'M-AC33',
        file: STAGES,
        expect: ['does not apply to an item before EffectiveFrom'],
        from: '    if (from && occurredAt.getTime() < from.getTime()) return false;',
        to: '',
    },
    {
        id: 'M-AC34',
        file: STAGES,
        expect: ['does not apply to an item after EffectiveTo'],
        from: '    if (to && occurredAt.getTime() > to.getTime()) return false;',
        to: '',
    },
    {
        // Both bounds are inclusive, matching RuleRow.DateFrom/DateTo one stage later.
        id: 'M-AC35',
        file: STAGES,
        expect: ['is inclusive at each boundary'],
        from: '    if (from && occurredAt.getTime() < from.getTime()) return false;',
        to: '    if (from && occurredAt.getTime() <= from.getTime()) return false;',
    },
    {
        id: 'M-AC36',
        file: STAGES,
        expect: ['is inclusive at each boundary'],
        from: '    if (to && occurredAt.getTime() > to.getTime()) return false;',
        to: '    if (to && occurredAt.getTime() >= to.getTime()) return false;',
    },
    {
        // One lapsed exclusion must not disarm the rest of the list.
        id: 'M-AC37',
        file: STAGES,
        expect: ['keeps evaluating later exclusions after skipping one'],
        from: '            if (!ExclusionAppliesTo(exclusion, item.StartedAt)) continue;',
        to: '            if (!ExclusionAppliesTo(exclusion, item.StartedAt)) break;',
    },
    {
        // Item time, not run time — what keeps a re-run's verdict reproducible.
        id: 'M-AC38',
        file: STAGES,
        expect: ['judges by when the item occurred, not when the sync runs'],
        from: 'if (!ExclusionAppliesTo(exclusion, item.StartedAt)) continue;',
        to: 'if (!ExclusionAppliesTo(exclusion, new Date())) continue;',
    },
    // --- ActivitySyncProviderType.IsActive: the administrator's off switch, previously unread.
    {
        id: 'M-AC39',
        file: ENGINE,
        expect: [
            'refuses the run, naming the type, when the type is switched off',
            'refuses before fetching anything and writes nothing',
        ],
        from: '        if (typeRow?.IsActive === false) {',
        to: '        if (false && typeRow?.IsActive === false) {',
    },
    {
        id: 'M-AC40',
        file: ENGINE,
        expect: ['keeps running when the row carries no IsActive at all'],
        from: '        if (typeRow?.IsActive === false) {',
        to: '        if (!typeRow?.IsActive) {',
    },
    {
        // The trap this whole fix walked into: declaring the field without requesting it leaves it
        // undefined at runtime, so the check above silently never fires.
        id: 'M-AC41',
        file: ENGINE,
        expect: ['asks for every ProviderTypeRow field by name, and no others'],
        // Re-anchored when the Fields list went multi-line. Same mutation: drop one field the
        // interface declares, so the two lists disagree and the runtime reads `undefined`.
        from: "                    'IsActive',\n",
        to: '',
    },
    /**
     * The cap back on the WRITE SITE only, which is the state this PR was in until the second pass.
     * `healthErrorFromResults` was uncapped and unit-tested, and `stampConnectionHealth` sliced the
     * same string to 4000 on its way to the column — so nothing an operator reads had changed.
     *
     * The unit test on the pure function CANNOT catch this, which is the whole reason the check that
     * does drives a run all the way to what lands on the row. If this mutant ever starts felling the
     * pure-function check too, the two have been collapsed into one and the gap is back.
     */
    {
        id: 'M-ERR1',
        file: ENGINE,
        expect: ['writes the WHOLE diagnosis to LastError on a broadly failing run'],
        from: "                row.LastError = error ?? 'Activity sync run failed.';",
        to: "                row.LastError = (error ?? 'Activity sync run failed.').slice(0, 4000);",
    },
    /**
     * And the other half, for completeness: the cap back on the pure function, where it started.
     * Both checks fall, because the capped string is what reaches the row either way.
     */
    {
        id: 'M-ERR2',
        file: ENGINE,
        expect: ['keeps the whole diagnosis when many surfaces fail, past the old 4000 cap', 'writes the WHOLE diagnosis to LastError on a broadly failing run'],
        from: "    return issues.join(' | ') || 'Activity sync run failed.';",
        to: "    return (issues.join(' | ') || 'Activity sync run failed.').slice(0, 4000);",
    },
    /**
     * The third cap, on the run detail's `Reason`. It is the explanation sitting beside
     * `CapturedContent` on exactly the decisions this feature captures content for, so a truncated one
     * leaves an audit row holding the message and no usable account of why it was not filed.
     */
    {
        id: 'M-ERR3',
        file: ENGINE,
        expect: ['writes the WHOLE reason on a failed run detail, beside any captured content'],
        from: '                row.Reason = detail.Reason;',
        to: '                row.Reason = detail.Reason.slice(0, 500);',
    },
    /**
     * The user dropped on its way to the cipher. TypeScript would object, which is exactly why this
     * exists: the seam's failure mode is a caught throw reported as a run issue and a decision row
     * saved WITHOUT content, so a host whose cipher cannot reach its key produces successful-looking
     * runs that retain nothing — the defect this whole feature removes, reappearing inside it.
     */
    {
        id: 'M-CAP13',
        file: ENGINE,
        expect: ['hands the cipher the run user, because the key lookup runs as somebody'],
        from: '                                capture.EncryptionKeyID,\n                                user,\n',
        to: '                                capture.EncryptionKeyID,\n                                undefined as unknown as UserInfo,\n',
    },
    /**
     * The #308 pair. The transport bounds its windows by received time, so the post-filter must use
     * the same unit: filtering on sent time drops a delayed message sent before the watermark but
     * received after it. And a partial pass may only advance to the older of ReadThrough and the
     * newest ingested item, or a future-dated sentDateTime carries the watermark past unread mail.
     */
    {
        id: 'M-AC42',
        file: GRAPH,
        expect: ['keeps a delayed message sent before the watermark but received after it'],
        from: '        return since === null ? mapped.Items : mapped.Items.filter((i) => receivedTime(i) > since);',
        to: '        return since === null ? mapped.Items : mapped.Items.filter((i) => i.StartedAt.getTime() > since);',
    },
    {
        id: 'M-AC43',
        file: BASE,
        expect: ['clamps a partial watermark to ReadThrough when a message carries a future sentDateTime'],
        from: '                  ? raw.ReadThrough.getTime() <= computedWatermark.getTime()',
        to: '                  ? raw.ReadThrough.getTime() >= computedWatermark.getTime()',
    },
    /**
     * THE PRIVATE-MARK PROBE (#506). Both answers are read by absence or presence of a Graph id, so
     * each guard below is what stops a probe that went wrong from reading as "not Private" or "a
     * person's mail". Without the control check, a Private message that moved folder mid-probe is Normal.
     */
    {
        id: 'M-PM1',
        file: TRANSPORT,
        expect: ['a Private message that moves folder between the two follow-up queries is never marked Normal'],
        from: '        if (missed > 0) {',
        to: '        if (missed > 0 && false) {',
    },
    /** A sensitivity page cut at $top proves nothing by absence. */
    {
        id: 'M-PM2',
        file: TRANSPORT,
        expect: ['a full sensitivity page is not a complete answer, even when every other answer is whole'],
        from: '            if (answer.Full) return refused(',
        to: '            if (false) return refused(',
    },
    /** The bounce leak found live: standing consent must refuse mail Graph did not name ordinary. */
    {
        id: 'M-PM3',
        file: CONSENT,
        expect: ['StandingRefusal refuses mail the probe did not name ordinary email'],
        from: "    if (kind === 'Message' && !Array.isArray(raw['singleValueExtendedProperties']) && probedOrdinary(raw) === 'Other') {",
        to: "    if (kind === 'Message' && !Array.isArray(raw['singleValueExtendedProperties']) && probedOrdinary(raw) === 'Never') {",
    },
    /** Both answers or neither: a payload carrying only the sensitivity answer has an unknown class. */
    {
        id: 'M-PM4',
        file: CONSENT,
        expect: ['StandingRefusal accepts a probed mark as a readable Private mark'],
        from: '        if (!ignoresSensitivity && (probedSensitivity(raw) === null || probedOrdinary(raw) === null)) {',
        to: '        if (!ignoresSensitivity && probedSensitivity(raw) === null) {',
    },
    /** With the class expanded, every REPORT.* class is blocked whoever consented. */
    {
        id: 'M-PM5',
        file: CONSENT,
        expect: ['BlockReason blocks a non-delivery report (bounce)'],
        from: "    if (c.startsWith('report.')) return 'an automatic delivery or read report';",
        to: "    if (c.startsWith('report.ndr')) return 'an automatic delivery or read report';",
    },
    /** An unreadable mark is undecided: excluding it let the watermark pass owned-account mail for good. */
    {
        id: 'M-PM6',
        file: CSTAGES,
        expect: ['the watermark holds so the next run retries'],
        from: '            if (unreadable) throw new MarkUnreadableError(',
        to: '            if (unreadable && false) throw new MarkUnreadableError(',
    },
    /** Withdrawal must keep a capture whose standing consent could not be judged, not purge it. */
    {
        id: 'M-PM7',
        file: INTAKE,
        expect: ['a tag removed from an owned-account item whose Private mark could not be read is kept, and counted unknown'],
        from: "        if (MarkUnreadable(item.Raw, kind, ignoresSensitivity) !== null) return 'Unknown';",
        to: "        if (MarkUnreadable(item.Raw, kind, ignoresSensitivity) !== null && false) return 'Unknown';",
    },
    /**
     * #518 item 1, StandingIgnoresSensitivity. The opt-in drops the sensitivity answer, never the class:
     * on MJ 6.2 the ORDINARY answer is the only bounce/receipt guard, so mail without it stays undecided.
     */
    {
        id: 'M-SI1',
        file: CONSENT,
        expect: ['MJ 6.2: mail whose ORDINARY answer is missing stays undecided (the watermark holds)'],
        from: '        if (ignoresSensitivity && probedOrdinary(raw) === null) {',
        to: '        if (ignoresSensitivity && probedOrdinary(raw) === undefined) {',
    },
    /** The opt-in is what lets a Private mark through; without it the old rule must still apply. */
    {
        id: 'M-SI2',
        file: CONSENT,
        expect: ["does not capture a mail marked Private; only the owner's tag overrides that"],
        from: '    if (ignoresSensitivity) return null;',
        to: '    return null;',
    },
    /** With the opt-in the transport asks only for the class: one request, not three. */
    {
        id: 'M-SI3',
        file: TRANSPORT,
        expect: ['sends the read, the ORDINARY query and the control, and writes only the ordinary answer'],
        from: '        const classOnly = query.StandingIgnoresSensitivity === true;',
        to: '        const classOnly = query.StandingIgnoresSensitivity === false;',
    },
    /** #518 item 3: a withdrawn meeting keeps no address or meeting link. */
    {
        id: 'M-WD1',
        file: 'src/consent-store.ts',
        expect: ['clears Location with the other content, and keeps the row Private'],
        from: '            activity.Location = null;',
        to: '            activity.Location = activity.Location;',
    },
    /** #518 item 4: a Visibility nobody can read is refused, never defaulted. */
    {
        id: 'M-VIS1',
        file: WRITER,
        expect: ['refuses a value the column does not allow, naming the setting'],
        from: "    if (value === 'Private' || value === 'Internal') return { Visibility: value };",
        to: "    if (value === 'Private' || value === 'Internal' || true) return { Visibility: 'Private' };",
    },
    /**
     * #518 item 2, the calendar backfill. Progress moves only after the slice was written in full, it
     * never moves backwards, it belongs to the start it was recorded for, and the backfill ends where
     * the rolling window begins.
     */
    {
        id: 'M-BF1',
        file: ENGINE,
        expect: ['does not record progress when an item of the slice failed to write: the next run reads it again'],
        from: '        if (!options.DryRun && backfill && batch.BackfillThrough && holding === 0) {',
        to: '        if (!options.DryRun && backfill && batch.BackfillThrough) {',
    },
    {
        id: 'M-BF2',
        file: WATER,
        expect: ['never moves progress backwards: two overlapping runs can finish out of order'],
        from: '    if (stored && stored !== \'Unreadable\' && stored.From.getTime() === from.getTime() && stored.Through.getTime() >= through.getTime()) {',
        to: '    if (false) {',
    },
    {
        id: 'M-BF3',
        file: WATER,
        expect: ['ignores progress recorded for another start: moving the start earlier must not skip the years between'],
        from: '    const through = progress && progress.From.getTime() === from.getTime() ? progress.Through : null;',
        to: '    const through = progress ? progress.Through : null;',
    },
    {
        id: 'M-BF4',
        file: CALENDAR,
        expect: ['stops, reports it, and names how far it read so the next run resumes there'],
        from: '                    return { Payloads: payloads, Through: read.Cursor };',
        to: '                    return { Payloads: payloads, Through: rollingStart };',
    },
    {
        id: 'M-BF5',
        file: ENGINE,
        expect: ['resumes from the recorded progress'],
        from: '            CalendarBackfillFrom: backfill ? CalendarBackfillStart(backfill) : undefined,',
        to: '            CalendarBackfillFrom: backfill ? backfill.From : undefined,',
    },
    {
        id: 'M-BF6',
        file: INTAKE,
        expect: ['the calendar checks only the meetings this run read, so a backfill cannot crowd them out'],
        from: '            ExternalIDs: readOnly ? [...new Set(present.map((i) => StableExternalId(i, plugin.Kind)))] : undefined,',
        to: '            ExternalIDs: undefined,',
    },
    {
        id: 'M-BF7',
        file: WATER,
        expect: ['writes nothing when the backfill was removed while the run was reading'],
        from: "    if (raw === null || typeof raw !== 'object' || Array.isArray(raw)) return JSON.stringify(bag);",
        to: '',
    },
    {
        id: 'M-BF8',
        file: CALENDAR,
        expect: ['when it cannot page past one instant, says the backfill will not move until the limit is raised'],
        from: "        return stop === 'Budget'",
        to: '        return true',
    },
    /** PR #519 review #2: backfill requests are bounded slices, and a failed one keeps the rolling window. */
    {
        id: 'M-BF9',
        file: CALENDAR,
        expect: ['never asks Graph for more than 180 days at once, and still reads the whole range'],
        from: '                const sliceEnd = new Date(Math.min(sliceStart.getTime() + BACKFILL_SLICE_DAYS * 86_400_000, rollingStart.getTime()));',
        to: '                const sliceEnd = rollingStart;',
    },
    {
        id: 'M-BF10',
        file: CALENDAR,
        expect: ['a failed backfill request keeps the rolling window, reports it, and records progress only up to it'],
        from: '            if (!(err instanceof Error)) throw err;',
        to: '            throw err;',
    },
    /** PR #519 review #3: a merge never replaces Settings it cannot read as an object. */
    {
        id: 'M-SM1',
        file: WATER,
        expect: ['writes nothing over Settings that are not a JSON object'],
        from: "    return parsed !== null && typeof parsed === 'object' && !Array.isArray(parsed) ? (parsed as Record<string, unknown>) : null;",
        to: '    return (parsed ?? {}) as Record<string, unknown>;',
    },
    {
        id: 'M-SM2',
        file: ENGINE,
        expect: ['leaves Settings an operator broke during the run exactly as they are'],
        from: '        if (merged === null) {\n            LogError(',
        to: '        if (merged === null && false) {\n            LogError(',
    },
    /** PR #519 review #6: the control guards the ORDINARY answer with the opt-in too. */
    {
        id: 'M-SI4',
        file: TRANSPORT,
        expect: ['a message that moved folder after the read stays undecided, not excluded as automatic mail'],
        from: '        if (missed > 0) {',
        to: '        if (missed > 0 && !classOnly) {',
    },
    /** PR #519 review #7: a backfill start is read strictly. */
    {
        id: 'M-BF11',
        file: WATER,
        expect: ['refuses a local time with no zone as From'],
        from: '(?::(\\d{2})(?:\\.\\d{1,3})?)?(Z|[+-]\\d{2}:\\d{2}))?$/',
        to: '(?::(\\d{2})(?:\\.\\d{1,3})?)?(Z|[+-]\\d{2}:\\d{2})?)?$/',
    },
    {
        id: 'M-BF12',
        file: WATER,
        expect: ['refuses a From in the future: a typo would otherwise do nothing, silently'],
        from: '    if (from.getTime() > now.getTime()) {',
        to: '    if (false) {',
    },
    /** PR #519 review (rkihm-BC): no backfill on a connection that never reads the Private mark. */
    {
        id: 'M-BF13',
        file: WATER,
        expect: ['a KnownContact connection is refused a backfill before the calendar is read', 'refuses a backfill on a connection that is not Tagged'],
        from: "    if (mode !== 'Tagged') {",
        to: '    if (false) {',
    },
    {
        id: 'M-SV1',
        file: WRITER,
        expect: ['refuses Settings that are JSON but not an object (PR #519 review #7)'],
        from: "    if (parsed === null || typeof parsed !== 'object' || Array.isArray(parsed)) {\n        return { Error: `ActivitySyncConnection.Settings must be a JSON object, so its",
        to: "    if (false) {\n        return { Error: `ActivitySyncConnection.Settings must be a JSON object, so its",
    },
    /**
     * #551: an id longer than ExternalID's 400 characters is stored under ExternalKey(id). Every place that
     * compares a stored key with an id read from Graph or from headers must map it the same way.
     */
    {
        id: 'M-LX1',
        file: INTAKE,
        expect: ['prior consent is found for a reply to it, by the Message-ID the reply names'],
        from: '    const res = await store.ConsentedActivities({ ConnectionID: connectionID, TypeCode: typeCode, ExternalIDs: [...byKey.keys()] });',
        to: '    const res = await store.ConsentedActivities({ ConnectionID: connectionID, TypeCode: typeCode, ExternalIDs: named });',
    },
    {
        id: 'M-LX2',
        file: INTAKE,
        expect: ['a tagged one whose tag was removed is re-read by its real Message-ID and withdrawn'],
        from: '        const ids = candidates.map(RereadMessageId);',
        to: '        const ids = candidates.map((c) => c.ExternalID);',
    },
    {
        id: 'M-LX3',
        file: INTAKE,
        expect: ['the replies it proved are withdrawn with it'],
        from: "consentedNow(r) === false && gone.has(ExternalKey(ViaOf(r.Reason) ?? '')));",
        to: "consentedNow(r) === false && gone.has(ViaOf(r.Reason) ?? ''));",
    },
    {
        id: 'M-LX4',
        // The cut moved to column-width.ts (FitToWidth), which ExternalKey and Location share.
        file: COLUMN,
        expect: ['never cuts a character in half', 'the cut never splits a character made of two UTF-16 units'],
        from: '    return last >= 0xd800 && last <= 0xdbff ? cut.slice(0, -1) : cut;',
        to: '    return cut;',
    },
    {
        id: 'M-LX5',
        file: INTAKE,
        expect: ['the re-read asks for the full Message-ID only when the stored payload is that message'],
        from: '    return full !== null && ExternalKey(full) === record.ExternalID ? full : record.ExternalID;',
        to: '    return full !== null ? full : record.ExternalID;',
    },
    {
        id: 'M-LX6',
        file: CONSENT,
        expect: ['a meeting is keyed by its iCalUId, cut to the column when it is longer'],
        from: "    return ExternalKey(typeof stable === 'string' && stable.trim() ? stable.trim() : item.ExternalID);",
        to: "    return (typeof stable === 'string' && stable.trim() ? stable.trim() : item.ExternalID);",
    },
    {
        id: 'M-LX7',
        file: KEY,
        expect: ['a long Message-ID keeps its angle brackets'],
        from: "    const bracketed = id.startsWith('<') && id.endsWith('>');",
        to: '    const bracketed = false;',
    },
    {
        id: 'M-LX8',
        file: KEY,
        expect: ['only the shape ExternalKey writes counts as hashed'],
        from: "    const balanced = key.startsWith('<') === key.endsWith('>');",
        to: '    const balanced = true;',
    },
    {
        id: 'M-LX9',
        file: ENGINE,
        expect: [
            'KnownContact mode (no consent intake) keys an over-long provider id',
            'a thread id over 400 characters is keyed like the id: written on the Activity and the run detail, the same key for the same thread',
        ],
        from: '        batch.Items = batch.Items.map(KeyedItem);',
        to: '',
    },
    {
        id: 'M-LX10',
        file: TRANSPORT,
        expect: ['a MessageIds lookup is also split by filter length'],
        from: '        if (batch.length > 0 && (batch.length >= batchSize || grown.length > maxChars)) {',
        to: '        if (batch.length > 0 && batch.length >= batchSize) {',
    },
    {
        id: 'M-LX11',
        file: TRANSPORT,
        expect: ['one Message-ID longer than the budget is still asked for, alone'],
        from: '        if (batch.length > 0 && (batch.length >= batchSize || grown.length > maxChars)) {',
        to: '        if (batch.length >= batchSize || grown.length > maxChars) {',
    },    {
        id: 'M-ST1',
        file: WRITER,
        expect: ["a meeting Location over 500 characters is cut to the column, and the backfill moves on"],
        from: "        activity.Location = input.Item.Location === null ? null : FitToWidth(input.Item.Location, ACTIVITY_LOCATION_MAX_LENGTH);",
        to: "        activity.Location = input.Item.Location;",
    },
    {
        id: 'M-ST2',
        file: WRITER,
        expect: ["cuts a Location longer than the 500-character column instead of failing the write"],
        from: "        activity.Location = input.Location ? FitToWidth(input.Location, ACTIVITY_LOCATION_MAX_LENGTH) : null;",
        to: "        activity.Location = input.Location ?? null;",
    },
    {
        id: 'M-ST4',
        file: KEY,
        expect: ["a thread id over 400 characters is keyed like the id: written on the Activity and the run detail, the same key for the same thread"],
        from: "    const thread = item.ExternalThreadID === null ? null : ExternalKey(item.ExternalThreadID);",
        to: "    const thread = item.ExternalThreadID;",
    },
    {
        id: 'M-ST6',
        file: WRITER,
        expect: ["a participant address over 320 characters gets no link; the meeting and its other links are written, and the run says so"],
        from: "            if (party.Value.length > IDENTITY_VALUE_MAX_LENGTH) {",
        to: "            if (party.Value.length < 0) {",
    },
    {
        id: 'M-ST7',
        file: WRITER,
        expect: ["an address of exactly 320 characters keeps its link"],
        from: "            if (party.Value.length > IDENTITY_VALUE_MAX_LENGTH) {",
        to: "            if (party.Value.length >= IDENTITY_VALUE_MAX_LENGTH) {",
    },
    {
        id: 'M-ST8',
        file: ENGINE,
        expect: ["a participant address over 320 characters gets no link; the meeting and its other links are written, and the run says so"],
        from: "            result.Issues.push(...written.Issues.map((issue) => `Item ${item.ExternalID}: ${issue}`));",
        to: "            void written.Issues;",
    },
    {
        id: 'M-ST9',
        file: ENGINE,
        expect: ["is not set aside when nothing else in the run was written: no proof the database itself works"],
        from: "        if (failed.length === 0 || result.Included === 0) return 0;",
        to: "        if (failed.length === 0) return 0;",
    },
    {
        id: 'M-ST23',
        file: ENGINE,
        expect: ["a duplicate is no proof: when inserts fail and reads work, nothing is set aside and the mail watermark stays"],
        from: "        if (failed.length === 0 || result.Included === 0) return 0;",
        to: "        if (failed.length === 0 || result.Included + result.Duplicates === 0) return 0;",
    },
    {
        id: 'M-ST24',
        file: ENGINE,
        expect: ['the late-tag sweep position moves past a set-aside item too'],
        from: "            if (!options.DryRun && sweptThrough && holding === 0) {",
        to: "            if (!options.DryRun && sweptThrough && result.Failed === 0) {",
    },
    {
        id: 'M-ST25',
        file: ENGINE,
        expect: ['a qualification stage that throws is not counted: an outside service it calls can be down for every item'],
        from: "const ITEM_FAILURE_STAGES = ['Write'] as const;",
        to: "const ITEM_FAILURE_STAGES = ['Qualification', 'Write'] as const;",
    },
    {
        id: 'M-ST10',
        file: ENGINE,
        expect: ["after failing in 3 runs it is set aside: the backfill moves on and the failure stays on record"],
        from: "            if (runs < maxRuns) continue;",
        to: "            if (runs <= maxRuns) continue;",
    },
    {
        id: 'M-ST11',
        file: ENGINE,
        expect: ["after failing in 3 runs it is set aside: the backfill moves on and the failure stays on record"],
        from: "        if (!options.DryRun && backfill && batch.BackfillThrough && holding === 0) {",
        to: "        if (!options.DryRun && backfill && batch.BackfillThrough && result.Failed === 0) {",
    },
    {
        id: 'M-ST12',
        file: ENGINE,
        expect: ["the mail watermark moves past a set-aside message too"],
        from: "            Failed: holding,",
        to: "            Failed: result.Failed,",
    },
    {
        id: 'M-ST13',
        file: ENGINE,
        expect: ["counts only its failures on this connection"],
        from: "            if (!mine.has(run)) continue;",
        to: "            void mine;",
    },
    {
        id: 'M-ST14',
        file: ENGINE,
        expect: ["does not count a failure to look up contacts, which says nothing about the item"],
        from: "                    `Decision = 'Failed' AND DecidedByStage IN (${InList(ITEM_FAILURE_STAGES)}) ` +",
        to: "                    `Decision = 'Failed' AND DecidedByStage IN (${InList([...ITEM_FAILURE_STAGES, 'Resolve'])}) ` +",
    },
    {
        id: 'M-ST15',
        file: ENGINE,
        expect: ["counts a run once, however many rows it left for the item"],
        from: "            seen.add(run);",
        to: "            seen.add(`${run}#${seen.size}`);",
    },
    {
        id: 'M-ST16',
        file: ENGINE,
        expect: ["is not set aside when the earlier failures cannot be read; the run says why"],
        from: "        if (!rows.Success) return { Failed: true, Issue: `run detail lookup failed: ${rows.ErrorMessage}` };",
        to: "        if (!rows.Success) return { Failed: false, Value: new Map() };",
    },
    {
        id: 'M-ST17',
        file: ENGINE,
        expect: ["a failed run keeps the pause and records the error", "a failed run keeps Disabled too"],
        from: "                if (row.Status === 'Active') row.Status = 'Error';",
        to: "                row.Status = 'Error';",
    },
    {
        id: 'M-ST18',
        file: ENGINE,
        expect: ["a refused health save is logged, not dropped"],
        from: "                    `ActivitySyncEngine: the health of connection ${connectionID} was not saved: ` +",
        to: "                    `ActivitySyncEngine: a save was not made: ` +",
    },
    {
        id: 'M-ST19',
        file: ENGINE,
        expect: ["a failed run keeps the pause and records the error"],
        from: "                result.Issues.push(`Item ${item.ExternalID} was not written: ${reason}`);",
        to: "                void reason;",
    },
    {
        id: 'M-ST20',
        file: WRITER,
        expect: ["a refused Activity save is logged with the connection, the item and the database message", "logs a refused Activity save with the database message, and reports it"],
        from: "                LogError(`ActivityWriter: the Activity for ${what} was refused: ${why}`);",
        to: "                void what;",
    },
    {
        id: 'M-ST22',
        file: WRITER,
        expect: ['a save that throws (a trigger aborting the transaction) is logged with the connection and the item too'],
        from: "            LogError(`ActivityWriter.Write failed for ${what}: ${err}`);",
        to: "            LogError(`ActivityWriter.Write failed: ${err}`);",
    },
    {
        id: 'M-ST21',
        file: ENGINE,
        expect: ["a refused run detail is logged with its decision and reason, since the run detail was where they were going"],
        from: "                        `ActivitySyncEngine: the ${detail.Decision} run detail of item ${detail.Item.ExternalID} ` +",
        to: "                        `ActivitySyncEngine: an item ` +",
    },
];

// Suite running, signal-safe restore and argument validation live in the shared module, which the
// other package's harness uses too: test-harnesses/mutation-suite.mjs.
const suite = createSuiteRunner(PKG);
const wanted = requireKnownMutants(process.argv.slice(2), PRODUCT);

if (process.argv.includes('--list')) {
    for (const m of PRODUCT) console.log(`${m.id}  ${m.file}  expect: ${m.expect.join(', ')}`);
    process.exit(0);
}
if (process.argv.includes('--check-anchors')) {
    let stale = 0;
    for (const m of PRODUCT) {
        // Normalised exactly as the mutation loop below does, so the two cannot disagree.
        const text = readFileSync(join(PKG, m.file), 'utf8').split('\r\n').join('\n');
        const count = text.split(m.from).length - 1;
        if (count !== 1) {
            console.error(`SKIP ${m.id}: anchor matched ${count} times in ${m.file}`);
            stale++;
        }
    }
    if (stale > 0) {
        console.error(`\n${stale} of ${PRODUCT.length} anchor(s) do not match exactly once.`);
        process.exit(1);
    }
    console.log(`${PRODUCT.length} anchor(s) match exactly once.`);
    process.exit(0);
}

const selected = wanted.length ? PRODUCT.filter((m) => wanted.includes(m.id)) : PRODUCT;
let failed = 0;

for (const m of selected) {
    const dir = mkdtempSync(join(tmpdir(), `mut-${m.id}-`));
    const backup = join(dir, 'backup');
    const full = join(PKG, m.file);
    copyFileSync(full, backup);
    const onDisk = readFileSync(full, 'utf8');

    /**
     * ── ANCHORS ARE MATCHED AGAINST LF, WHATEVER IS ON DISK ────────────────────────
     *
     * This repo commits LF and carries no `.gitattributes`, so a checkout with `core.autocrlf=true`
     * has CRLF in the working tree and LF in the blob. An anchor written with the platform's endings
     * matches on the machine that wrote it and nowhere else — and it fails as `SKIP`, which reads as
     * covered while testing nothing. That is the exact failure this driver exists to catch, so it
     * must not be able to produce it.
     *
     * Every anchor below is therefore written with `\n`, and the file is normalised here before
     * matching. The original bytes are kept for the write-back, so a CRLF working tree stays CRLF and
     * the restore still compares byte-for-byte.
     */
    const original = onDisk.split('\r\n').join('\n');
    const eol = onDisk.includes('\r\n') ? '\r\n' : '\n';
    const count = original.split(m.from).length - 1;
    if (count !== 1) {
        copyFileSync(backup, full);
        rmSync(dir, { recursive: true, force: true });
        console.error(`SKIP ${m.id}: anchor matched ${count} times in ${m.file}`);
        failed++;
        continue;
    }
    const mutated = original.replace(m.from, m.to);
    writeFileSync(full, eol === '\r\n' ? mutated.split('\n').join('\r\n') : mutated);
    // Bundles both cleanups the signal handlers must also be able to run: restoring the source
    // AND removing this mutant's mkdtemp backup dir -- previously only the restore happened on
    // the signal path, leaking the temp dir every time a run was interrupted.
    const result = await suite.runAgainstMutant(() => {
        copyFileSync(backup, full);
        rmSync(dir, { recursive: true, force: true });
    });

    // `original` is normalised, so the comparison normalises too -- otherwise a CRLF working
    // tree reports a false restore failure on every mutant.
    const restored = readFileSync(full, 'utf8').split('\r\n').join('\n');
    if (restored !== original) {
        writeFileSync(full, original);
        console.error(`FAIL ${m.id}: restore did not match the copy`);
        failed++;
        continue;
    }

    if (!result.threw) {
        console.error(`FAIL ${m.id}: suite stayed green`);
        failed++;
        continue;
    }
    const missing = m.expect.filter((name) => !result.output.includes(name));
    if (missing.length) {
        console.error(`FAIL ${m.id}: failed but did not name ${missing.join(', ')}`);
        // Previously discarded: `result.output` is compared against `expect` above but was never
        // itself printed, so a broken command (or a suite failing for an unrelated reason) read
        // as an unhelpful "did not name X" with no clue why.
        if (result.output.trim()) console.error(result.output.trim());
        failed++;
        continue;
    }
    console.log(`OK   ${m.id}: felled ${m.expect.join(', ')}`);
}

if (failed > 0) {
    console.error(`\n${failed} mutant(s) did not prove their check.`);
    process.exit(1);
}
console.log(`\n${selected.length} mutant(s) proved their checks can fail.`);
