---
"@mj-biz-apps/common-entities": minor
"@mj-biz-apps/common-actions": minor
"@mj-biz-apps/common-server": minor
"@mj-biz-apps/common-ng": minor
---

Add dual-dialect (SQL Server + PostgreSQL) schema, declarative metadata, CodeGen entities/resolvers/forms, and server engines for External Identities (`ExternalIdentityType`, `ExternalIdentity`, `BaseExternalIdentity` driver hierarchy with `ApolloExternalIdentityDriver` and `LinkedInExternalIdentityDriver`, and `CommonExternalIdentityEntityStore`), Association / Organization Job Posting Crawler (`OrganizationJobsPage` with `Priority`, `OrganizationJobPosting` wired to `JobFunctionID`/`SeniorityLevelID` and shared Feature Pipeline classification, `OrganizationJobCrawlRun`, and `OrganizationJobCrawlerService` with 3-layer member job board filter, 2-miss close guard, and 180-day repost linking), and Position Change Alerts (`PositionChangeEventType`, `PositionChangeMatchMethod`, `PersonPositionChangeEvent`, and `PositionChangeEvaluator` wired to the `Activity.MeaningfulnessScore` warmth gate).
