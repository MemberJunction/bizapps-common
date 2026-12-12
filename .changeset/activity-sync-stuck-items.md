---
"@mj-biz-apps/common-activity-sync": patch
---

One item can no longer stop Activity Sync for a mailbox, and a run no longer undoes a pause. A meeting
location over 500 characters is cut to the column, a thread id over 400 characters is keyed like the
id (`KeyedItem`), and a participant address over 320 characters gets no link while the Activity and
its other links are written; before, MJ refused each of these rows on every run. An item whose write
still fails in `MaxItemFailedRuns` runs (default 3) of a connection is set aside, when the same run
wrote another item (a duplicate is not enough, as it needs only a read): it stays `Failed` with its reason, and the backfill, the sweep and the watermark move
past it. A refused save is logged with the row it was for, and a write failure's reason now reaches
the connection's `LastError`. A failed run changes only `Active` to `Error`, so a connection paused or
disabled while the run was going stays as the person set it.
