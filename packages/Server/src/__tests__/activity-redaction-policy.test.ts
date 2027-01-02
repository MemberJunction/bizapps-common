import { afterEach, describe, expect, it, vi } from 'vitest';
import * as sync from '@mj-biz-apps/common-activity-sync';
import { LoadActivityRedactionRulesFromEnv } from '../custom/activity-redaction-policy.js';

describe('Activity Sync server redaction configuration', () => {
    afterEach(() => {
        vi.restoreAllMocks();
        sync.RegisterActivityRedactionRules(null);
    });

    it('respects programmatic registrations when the environment variable is absent', () => {
        const register = vi.spyOn(sync, 'RegisterActivityRedactionRules');
        LoadActivityRedactionRulesFromEnv({});
        expect(register).not.toHaveBeenCalled();
    });

    it('registers the complete policy at startup', () => {
        const register = vi.spyOn(sync, 'RegisterActivityRedactionRules');
        const rules = [{ Phrase: 'health' }, { Phrase: 'hr', ActivitySyncRuleSetID: 'd2b58a7d-4ac2-4082-a4e3-3241037fa5bd' }];
        LoadActivityRedactionRulesFromEnv({ ACTIVITY_SYNC_REDACTION_RULES: JSON.stringify(rules) });
        expect(register).toHaveBeenCalledWith(rules);
    });

    it.each(['', 'null', '[]', '{}', '[null]', '[{"Phrase":1}]', '[{"Phrase":"topic","Set":"id"}]',
        '[{"Phrase":"topic","ActivitySyncRuleSetID":"bad"}]', 'secret invalid JSON'])(
        'rejects malformed configuration without logging its contents (case %#)', value => {
            const load = () => LoadActivityRedactionRulesFromEnv({ ACTIVITY_SYNC_REDACTION_RULES: value });
            expect(load).toThrow(/Invalid ACTIVITY_SYNC_REDACTION_RULES/);
            expect(load).not.toThrow(/topic|secret/);
        },
    );
});
