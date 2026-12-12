---
"@mj-biz-apps/common-activity-sync": patch
---

A meeting or email whose id is longer than 400 characters no longer stops Activity Sync for that
mailbox. Such an id, for example the iCalUId Outlook gives a Google Calendar invite, could not be
saved, so the item failed on every run and the calendar backfill or mail watermark never moved past
it. An id that fits is stored as before; a longer one is stored under its start plus a SHA-256 of the
whole id (`ExternalKey`), in both consent modes, and reply chains and withdrawals match it the same
way. Message-ID lookups are now split by filter length as well as by count, so long Message-IDs never
build one very long Graph `$filter`.
