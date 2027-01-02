import { RegisterActivityRedactionRules, type ActivityRedactionRule } from '@mj-biz-apps/common-activity-sync';

/** Validate the full policy before enabling live transports. Never echo configuration in startup logs. */
export function LoadActivityRedactionRulesFromEnv(env: NodeJS.ProcessEnv = process.env): void {
    const value = env.ACTIVITY_SYNC_REDACTION_RULES;
    if (value === undefined) return;
    try {
        const policy: ActivityRedactionRule[] | null = JSON.parse(value);
        if (!Array.isArray(policy)) throw new Error();
        RegisterActivityRedactionRules(policy);
    } catch {
        throw new Error('Invalid ACTIVITY_SYNC_REDACTION_RULES. Expected a non-empty JSON array of Phrase and optional ActivitySyncRuleSetID rules.');
    }
}
