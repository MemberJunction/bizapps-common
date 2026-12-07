# Activity Sync: tag-to-log consent (design, as built)

## Problem
A connection captures an email or meeting when any participant matches a stored ContactMethod
(`KnownParticipantStage`). A dry run of 18 edge cases logged a personal note to a contact who is also a
friend, a personal legal matter, mail the owner had tagged "Personal", a Private calendar event, an unsent
draft and an out-of-office reply. A mailbox cannot tell a quote from a dinner invitation to the same person.

## Decision
A per-connection consent mode, in `ActivitySyncConnection.Settings` (no migration):

```json
{ "Consent": { "Mode": "Tagged", "Tag": "AIDP", "WithdrawWindowDays": 30 } }
```

- `KnownContact` (the default when there is no `Consent` block) keeps today's behaviour.
- `Tagged`: an item is captured only when the mailbox owner applied the Outlook category, or it is a
  proven reply to, or an earlier message named by, a tagged message in the same mailbox. This is the
  Dynamics 365 "Tracked to Dynamics 365" model.
- A block that is present but unreadable (an unknown mode, a blank tag, Settings that are not JSON) fails
  the run before the mailbox is read. It never falls back to the broadest mode.

## Prior art
- Dynamics 365: applying the category tracks the item, and removing it untracks it. Replies are correlated
  by InReplyTo, then a tracking token, then ConversationIndex.
- Gong: excludes Personal/Private sensitivity, personal webmail and internal-only threads, and applies
  exclusions retroactively.
- Salesforce EAC: header-only capture. HubSpot: never-log lists. Weflow: an exclusion applies to the whole thread.

## Cascade on a Tagged connection (`consent-stages.ts`)
1. `ConsentBlock`: blocks drafts, meeting invitations sent as mail (`eventMessage`), and automatic replies
   (`PidTagMessageClass` `IPM.Note.Rules.*Template*`).
2. `Exclusions`: the never-log list. A tag does not outrank it.
3. `Rules`, exclude-only: internal-only threads, date windows. An Include rule is read as undecided,
   because a broad match is not consent.
4. `Consent`: the tag, or a proven reply or ancestor. A proven reply marked Personal/Private/Confidential
   is excluded; a tagged one is the owner's call. Everything else is excluded with the reason "Not
   tagged", or "Not tagged; a known contact is on it". That reason alone gives the count of missed
   mail, with no content stored.

## Proof of continuation (`consent.ts`)
Proof is the RFC reply headers (`In-Reply-To` 0x1042, `References` 0x1039), read as
`singleValueExtendedProperties`, naming a consented Message-ID. `conversationId` is never proof.
- An outbound forward is never a continuation.
- An outbound reply that adds a To/Cc recipient is not a continuation either.
- An inbound reply may come from a new address (a customer writing from a phone).
- Replies settle in rounds, so a reply to a reply is proven by the first one.

## Identity
On a Tagged connection, the ExternalID is the RFC Message-ID (mail) or the iCalUId (meetings). Both are
stable across mailboxes and folder moves, so two ADs on one thread produce one Activity. Immutable Graph
ids are not needed. BCC participants are never written.

### Switching a connection from KnownContact to Tagged (rollout note)
A KnownContact connection files mail under Graph's per-mailbox `id`. The writer de-duplicates on
SourceSystem + ExternalID only. So an email the connection filed BEFORE the switch gets a second
Activity if it is tagged afterwards, or brought in as a proven reply or an ancestor of a tagged message.
The first row keeps its links and notes and is not withdrawn by a later untag (withdrawal follows the
Tagged row). New mail is not affected, and a connection created as Tagged never has this.

This is documented and not fixed here. A fix must find the old row by Message-ID inside the stored
payload and then decide whether an unconsented capture may be adopted as a consented one; that is a
consent decision and a data change to shipped rows, not a de-duplication detail. Before switching a
connection that already has history, expect duplicates for re-tagged old threads, or start a new
connection for the mailbox. Pinned by `consent.test.ts` ("one email, two keys").

## Late tags and withdrawal (`consent-intake.ts`)
- **Sweep.** Each mail pass also reads `categories/any(c:c eq '<tag>') and lastModifiedDateTime ge
  <SweptThrough>`. `SweptThrough` is kept in Settings and moves to the newest `lastModifiedDateTime` seen.
- **Ancestors.** Earlier messages that a tagged reply names, and that are not in hand, are read by Message-ID.
- **Withdraw.** Tagged captures in the window are re-read: mail by Message-ID, meetings from the calendar
  window the run already read. A capture is withdrawn only when the item was read and its tag is gone.
  An item that is missing is kept and reported. The proven replies in that thread are withdrawn with it,
  unless another tagged item in the thread remains.
- **What withdrawal does.** The Activity row is kept for deal links, notes and holds. Its title becomes
  "(withdrawn by the mailbox owner)". Its description, details and location (a meeting's address or
  online-meeting link, cleared since #518) are cleared, it becomes Private whatever the connection's
  `Settings.Visibility`, its participant links are deleted (consumer links such as `Regarding`, which an
  extension or a user may add, are kept), and its ExternalID becomes `withdrawn:<activity id>`, so a later re-tag
  files the item afresh. The re-check is capped at 500 items per run, and the run reports when the cap binds.

## Consent is per connection (after review)
`consent-store.ts` holds the reads and the one write.

- **Where consent lives.** A mailbox's consent to a message is its **latest Consent-stage run detail** for
  that message's ExternalID, on its own connection's runs: `Included` or `Duplicate` grant, and `Excluded`
  ends it. The link is the ExternalID, because `CK_ActivitySyncRunDetail_ActivityOnlyWhenIncluded` keeps
  ActivityID off duplicates. So two ADs on one email are one Activity with two independent consents.
- **When a mailbox's consent ends**, the run records an `Excluded` Consent detail. The shared Activity is
  withdrawn only when no other mailbox still consents.
- **Every read is for one surface** (activity type `Email` or `Meeting`).
- **Withdrawal** windows on consent time, not message time. It re-reads every candidate in batches of 10
  and refuses a cut-off re-read. A proven capture follows its own `Via` chain and is kept if it is tagged now.
- **Proof.** Only items no block, exclusion or Exclude rule stops (`ConsentEligible`) can prove a reply or
  name an ancestor. A Private reply proves nothing further. `References` is read oldest first, so the
  direct parent survives the 20-reference cap.
- **The late-tag sweep** reads `[from, to)` windows. A window whose page came back full is read again
  with Graph's largest page (`$top` 1000), and halved if that is full too. It moves its position only
  past windows read completely, starts 10 minutes before the recorded position (our clock against
  Exchange's), and on a first run records the newest change it read. A late tag also reads its
  conversation, so replies already behind the watermark can be proven.
- **One exception: a crowded instant** (second review). A window already one second wide that still
  fills the largest page cannot be narrowed. The first version stopped there, the position never moved,
  and every later late tag on the connection was lost. The sweep now keeps what that page returned,
  reports the instant and that the rest may have been missed, and continues. Those items are not
  captured, which fails closed; tagging one again lets a later run read it. A sweep makes at most 48
  requests, and says so when it stops short and whether its position moved.
- **Retention.** A Tagged connection never retains the content of items it excluded, whatever
  `SkippedContentPolicy` says.

## Standing consent from a named source (2026-11-19)

Sales leadership rejected tag-only capture: logging that depends on a person remembering a click gives
incomplete data. Their rule: log an item when an in-scope salesperson is on it AND an external
participant's domain belongs to an account that same salesperson owns. The tag stays, as the path for
everything that rule cannot know (a person who owns no account, another person's account, a customer
on a personal address). A school or a doctor's office is never an owned account, so it never matches.

Account ownership lives in a consuming app, and Common must not name one. So Common asks a question
and the app answers it (`BaseActivityConsentSource.ts`):

```ts
abstract class BaseActivityConsentSource {
    abstract StandingConsent(request: StandingConsentRequest): Promise<StandingConsent>; // { Domains: [{ Domain, Label }], Issues }
}
```

A source is registered by key and named per connection. Only a Tagged connection may name one:

```json
{ "Consent": { "Mode": "Tagged", "Tag": "AIDP", "SkipTag": "No AIDP", "Sources": ["Sales.OwnedAccounts"] } }
```

A connection without `Sources` behaves exactly as before.

**A source returns data and never sees an item.** Every rule about what the list may capture is
Common's. This is the same refusal `BaseActivitySyncExtension` makes ("enrich, never veto"): a source
that could look at an item would make capture depend on which apps a host installed.

**The grant.** `ResolveConsent` gives a `Standing` grant to an item with a non-BCC participant on a
listed domain. The tag is checked first, because it is the owner's explicit choice and the only thing
that overrides a Private mark. A standing grant goes through the existing Consent stage and store, so
a reply to a standing-captured message is proven the same way as a reply to a tagged one.

**What Common removes from a source's list** (`StandingGrantDomains`), each with a reported issue:
free-mail domains, the deployment's internal domains, the mailbox's own domain (even when no rule set
lists it), and anything that is not a bare domain. Matching is exact: `mail.acme.com` is not `acme.com`.

**Standing consent is an inference, so it yields to the owner's mark.** A Personal, Private or
Confidential item is not captured by a standing grant. On mail the mark is an extended property, and a
Graph provider that does not forward `$expand` returns none. "No properties" is not "not Private", so
a standing grant on a message without the property list is refused (`StandingRefusal`). Calendar items
carry `sensitivity` directly and are not affected. The effect on a host whose MJ lacks the `$expand`
fix (MJ #6728) was that standing consent captured meetings and mail only by tag.

**Reading the mark without `$expand` (added 2026-11-30).** MJ 6.2's `GetMessages` drops `Expand` but
ANDs `ContextData.Filter` into `$filter`. When mail comes back with no property list, the transport
sends three more requests with the same scope (date bounds, or the lookup's filter): `SENSITIVE_MAIL_FILTER`
(PidTagSensitivity present and not 0), then a positive control (`EXTENDED_PROPERTY_CONTROL_FILTER`, every
message with a message class) that must return every message the read did. The control runs last
because answers match on Graph's `id`, which changes when a message moves folder: a message moved or
deleted before the control is missed by it and refused. It writes
`@mj.probedSensitivity` (`Sensitive` / `Normal`) onto each payload; `IsSensitive` and `StandingRefusal`
read it when the list is absent. The sensitivity answer is read by absence, so the control is what stops
an answer emptied by a filter Graph did not evaluate as written from marking Private mail Normal. A
failed or thrown request, a control that misses a message, or a FULL sensitivity page (cut at `$top`)
leaves the mail unmarked, so it still fails closed, and the run reports why. A full READ page is not probed: the drain discards it, and
in the capped fallback its mail stays unmarked. An MJ that forwards `$expand` returns the list and no
probe is sent.

**Bounces, receipts and automatic replies (added 2026-12-01).** Found in the live smoke test: a Private
email to an owned-account address bounced, and the bounce (its own Message-ID, normal sensitivity,
usually quoting the original) was captured by standing consent. `BlockReason` now blocks every
`REPORT.*` class (bounce, delivery and read receipts, delay notices) when the class is expanded. On
MJ 6.2 the class never arrives, so the probe asks a second question before the control:
`ORDINARY_MAIL_FILTER` (class exactly `IPM.Note`), written as `@mj.probedOrdinaryMail`
(`Ordinary` / `Other`). Standing consent takes only `Ordinary`. The question is asked positively
because Exchange Online refuses `startswith` and `or` inside an extended-property filter (live: its
error says only `and` and `eq` are allowed, although `ne` and `cast` were accepted in the same run), and an exact list of automatic classes would let an unlisted
one through; read by presence, the answer fails closed by itself. Both answers are written together or
not at all. Trade-offs, on 6.2 only: a TAGGED bounce is still captured (its class cannot be read to
block it, and the tag is the owner's choice), and signed or encrypted mail (`IPM.Note.SMIME*`) is not
captured by standing consent, only by tag.

**Unreadable is undecided (added 2026-12-02, review of #506).** A standing-consent message whose mark
could not be read is not excluded: the Consent stage throws `MarkUnreadableError`, the engine counts it
Failed, and the mail watermark holds so the next run decides it. An exclusion would let the watermark
pass it, and one throttled request would lose that mail for good. Meetings keep the plain refusal: the
calendar re-reads its whole window every run. Withdrawal treats the same case as unknown and keeps the
capture; of two reads of one message, the one with a readable mark wins a tie on tags. The probe runs
only when the engine asks (`ReadPrivateMarks`, set when standing consent is configured), never for the
late-tag sweep (a tag does not depend on the mark), and an open window is closed at the newest message
read, so mail arriving between requests cannot fill a probe page.

**Opt-in: standing consent may ignore the mark (added 2026-12-07, #518).** A deployment whose leadership
decided "log all of an account director's email with their owned accounts" sets
`"StandingIgnoresSensitivity": true` in the Tagged block (default false; refused on KnownContact). A
standing grant is then not refused for a Personal/Private/Confidential mark, and a missing sensitivity
(mail or meeting) is not "unreadable". Unchanged: `BlockReason`, the skip tag, exclusions, Exclude rules
and tag grants. Reply and ancestor continuation still yields to a Private mark: the decision was about
the accounts' domains, not about every message that answers one. On MJ 6.2 the probe keeps the ORDINARY
query (the only bounce/receipt guard there, still required: mail without that answer stays undecided)
and the control, and skips only the sensitivity query, so two requests per window instead of three.
#518 asked for ORDINARY alone; the PR #519 review showed that ORDINARY is read by presence, so without
the control a message that moved folder after the read is marked `Other` and excluded for good. With
the opt-in, a Private item whose tag is removed stays captured while a source still covers it (marking
a captured item Private never withdrew it, opt-in or not); the skip tag is how the owner takes one back.
`StandingRefusal` and `MarkUnreadable` take the rule as a required argument, so no caller applies the
sensitivity rule without choosing which one.

**The skip tag.** `SkipTag` is the owner's "never log this". It blocks an item in the `ConsentBlock`
stage whatever else would capture it, so a skip-tagged item can neither be captured nor prove a reply.
Withdrawal treats it as positive evidence: a captured item later found with the skip tag is withdrawn.
It is per message.

**Failure is closed, and "nothing owned" is not a failure.**

| Condition | What happens |
|---|---|
| `Sources` names a key nobody registered | The run stops before the mailbox is read, with an issue |
| A source throws | That connection's run fails, nothing is decided, the watermark stays |
| The connection has no `OwnerUserID` | Nothing is granted, an issue says so, tags still work |
| The source returns an empty list | Nothing is granted, tags still work |
| `SkipTag`, `Sources` or `StandingIgnoresSensitivity` on a KnownContact connection | The settings are refused |
| `StandingIgnoresSensitivity` is not `true` or `false` | The settings are refused |

A source that failed must throw, never return an empty list: the two would otherwise look the same,
and only one of them is true.

**A change in ownership never withdraws.** Only the skip tag, or a removed tag on an item with no
other grant, withdraws a capture. An account that changes owner keeps the history it already has.

**Alternatives rejected.** (a) The consuming app copies domain lists into Common data or connection
settings: stale after an ownership change, which is the wrong failure for a privacy rule, and it adds
a second writer to a JSON column the engine already writes. (b) Widening `BaseActivitySyncExtension`
so an extension can include items: it breaks "never veto" and shows the extension mail that has not
qualified.

**Not built here.** Back-fill
when an account gains an owner later; a timeout on a source. A source is asked once per surface, so
twice per connection per run.

## Transport
`ActivitySourceQuery.Lookup` (`Tagged` | `MessageIds`) carries both reads through the existing fetch
path. `GraphCommunicationTransport` sends them as `ContextData.Filter`, which MJ already forwards, and
asks for the extended properties with `ContextData.Expand`. **MJ change:** `MSGraphProvider.GetMessages`
must send `ContextData.Expand` as `$expand`. Without it, no reply can be proven and the run says so: only
tagged items are captured, which fails closed.

## Verification
- ActivitySync unit tests: 449.
- Server unit tests: 116.
- IntegrationTests unit tests: 16.
- MJ MSGraph unit tests: 119, including 3 new for `$expand`.
- Live sandbox: `activity-sync` 17/17 (AS-C1–C5 new) and the default suite 29/29, each run twice.
- Two planted engine bugs were caught by AS-C1–C3, and a planted MJ bug by the `$expand` tests.

## Checked on a real Exchange Online mailbox (2026-11-17, delegated Graph Explorer)
- **Adding and removing a category moves `lastModifiedDateTime` and the etag** (20:28:43 tagged, 20:31:59
  untagged, 20:32:53 re-tagged). `changeKey` came back as the same placeholder on every message, so
  it is not used.
- **`categories/any(c:c eq 'AIDP') and lastModifiedDateTime ge ...`** ran on a full mailbox with no
  restriction error and returned exactly the tagged items.
- **The Inbox and Sent Items copies of one email** have different Graph `id`s, carry their tags
  separately, and share one `internetMessageId`.
- **A reply's `In-Reply-To` and `References`** hold the original's Message-ID. Sensitivity is `0` and the
  message class is `IPM.Note`.
- **Graph returns `Integer 0x36` and `String 0x1a` when asked for `0x0036` and `0x001A`.** The first
  version compared ids as text and would never have read sensitivity or message class on live mail.
  Ids are now compared as type plus number, and the fixtures carry the returned form.

## Still to check
- App-only access (needs IT's app registration). The data is the same; only the permission differs.
- Tagging from Outlook mobile.
- Categories on calendarView occurrences of a tagged series.

## Access
Use Exchange RBAC for Applications with a management scope (it replaces Application Access Policies).
Do not consent the tenant-wide Entra Mail.Read grant, which would override the scope.
