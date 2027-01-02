# Activity Sync privacy

## Enable redaction

Set `ACTIVITY_SYNC_REDACTION_RULES` on every server and scheduled worker that runs Activity Sync, then restart them. The example applies “medical leave” to every connection and “legal review” only to connections bound to the specified rule set. Replace the example UUID with the ID of your Activity Sync Rule Set.

```sh
export ACTIVITY_SYNC_REDACTION_RULES='[{"Phrase":"medical leave"},{"Phrase":"legal review","ActivitySyncRuleSetID":"b7803a29-652a-42af-ae4f-e760986e5d15"}]'
```

The Common server rejects an empty or malformed policy at startup. Custom hosts can call `RegisterActivityRedactionRules` from `@mj-biz-apps/common-activity-sync` with the same array at bootstrap. With no policy, sync keeps its existing behavior. All applicable rules combine, regardless of which stage approved the item.

1. Run a dry sync. A matching included item still shows `WouldInclude`. The reason lists affected fields, for example `Would redact Subject, Body.`
2. On a live sync, each matching subject, body or meeting location becomes `[redacted]` in full before the writer applies `StoreBody`. With `None`, the stored body remains empty. Visibility and exclusion decisions stay unchanged.
3. Whenever rules apply, the raw provider data passed to the writer is limited to message and calendar IDs and sender, To and Cc addresses used for consent and deduplication. This prevents previews, HTML and attachments from retaining a second copy.

Phrases match literal substrings after Unicode NFKC normalization, lowercasing and collapsing whitespace. Choose phrases carefully. Short phrases can match inside unrelated words, and paraphrases can escape detection. Identifiers and participant addresses remain available. Excluded items keep their separate skipped-content policy. Enabling redaction affects new writes and leaves existing records and duplicates unchanged.

## Deploy withdrawal cleanup

Pause sync workers and Activity writes. Deploy the updated Common server and workers together with the migrations before resuming writes. The migration clears scores and scrubs Record Changes for previously withdrawn activities. It preserves audit event identities, users and timestamps. The original content in those snapshots can no longer be restored from Record Changes.

For new withdrawals the worker clears the activity content and derived scores, makes the row private and suppresses the withdrawal diff. A database trigger scrubs earlier snapshots in the same transaction. If the scrub fails the withdrawal rolls back. Ordinary activity edits retain normal change tracking.

`ActivityEntityServer` reserves the `withdrawn:` ExternalID prefix for a single save inside `DatabaseConsentStore.Withdraw`. Custom API hosts must load `@mj-biz-apps/common-core-entities-server` to register this guard. The trigger checks the transition and cleared fields. Restrict direct SQL writes to trusted principals because they bypass the server guard.
