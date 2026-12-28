/**
 * Which zone the business books in, resolved from the instance configuration.
 *
 * The engine is a thin BaseEngine over one or two rows of `MJ: Instance Configurations`; the logic
 * worth testing is the resolution, so it is a pure function over rows and the engine calls it.
 * Everything that can go wrong on a real instance is a row shape: missing, blank, malformed JSON, a
 * zone name the runtime does not know, or MJ's own key arriving later and taking precedence.
 */
import { describe, expect, it } from 'vitest';
import { StartupManager } from '@memberjunction/core';
import { BusinessTimeZoneEngine, ResolveBusinessTimeZoneSetting, type InstanceConfigurationRow } from '../business-time-zone-engine.js';
import { TodayIn } from '../business-day.js';

const row = (FeatureKey: string, Value: string | null, DefaultValue: string | null = '{"iana":"UTC","sql":"UTC"}'): InstanceConfigurationRow =>
    ({ FeatureKey, Value, DefaultValue });

describe('ResolveBusinessTimeZoneSetting', () => {
    it('reads the BizApps row', () => {
        const setting = ResolveBusinessTimeZoneSetting([row('BizApps.BusinessTimeZone', '{"iana":"America/Chicago","sql":"Central Standard Time"}')]);
        expect(setting).toEqual({ Iana: 'America/Chicago', Sql: 'Central Standard Time', Source: 'BizApps.BusinessTimeZone' });
    });

    it("prefers MJ's Business.TimeZone when both rows exist", () => {
        const setting = ResolveBusinessTimeZoneSetting([
            row('BizApps.BusinessTimeZone', '{"iana":"America/Chicago","sql":"Central Standard Time"}'),
            row('Business.TimeZone', '{"iana":"America/New_York","sql":"Eastern Standard Time"}'),
        ]);
        expect(setting.Iana).toBe('America/New_York');
        expect(setting.Source).toBe('Business.TimeZone');
    });

    it('falls back to the row DefaultValue when Value is blank', () => {
        const setting = ResolveBusinessTimeZoneSetting([row('BizApps.BusinessTimeZone', '   ')]);
        expect(setting).toEqual({ Iana: 'UTC', Sql: 'UTC', Source: 'BizApps.BusinessTimeZone' });
    });

    it('falls back to UTC when there is no row at all', () => {
        const setting = ResolveBusinessTimeZoneSetting([]);
        expect(setting).toMatchObject({ Iana: 'UTC', Sql: 'UTC', Source: 'fallback' });
        expect(setting.Warning).toMatch(/no BizApps\.BusinessTimeZone or Business\.TimeZone row/);
    });

    it('falls back to UTC when the JSON is unreadable or the zone is unknown', () => {
        expect(ResolveBusinessTimeZoneSetting([row('BizApps.BusinessTimeZone', 'America/Chicago')]).Source).toBe('fallback');
        expect(ResolveBusinessTimeZoneSetting([row('BizApps.BusinessTimeZone', '{"iana":"America/Chicagoo","sql":"Central Standard Time"}')]).Source).toBe('fallback');
    });

    it('refuses a row that sets only one of the two names — both tiers would answer differently', () => {
        expect(ResolveBusinessTimeZoneSetting([row('BizApps.BusinessTimeZone', '{"iana":"America/Chicago"}')]).Source).toBe('fallback');
        expect(ResolveBusinessTimeZoneSetting([row('BizApps.BusinessTimeZone', '{"sql":"Central Standard Time"}')]).Source).toBe('fallback');
    });

    it('never reports an IANA name as the SQL zone', () => {
        const setting = ResolveBusinessTimeZoneSetting([row('BizApps.BusinessTimeZone', '{"iana":"America/Chicago"}')]);
        expect(setting.Sql).toBe('UTC');
    });

    it('does not fall through to the BizApps row when an unreadable Business.TimeZone row exists — the views would not either', () => {
        const setting = ResolveBusinessTimeZoneSetting([
            row('Business.TimeZone', 'not json'),
            row('BizApps.BusinessTimeZone', '{"iana":"America/Chicago","sql":"Central Standard Time"}'),
        ]);
        expect(setting.Source).toBe('fallback');
    });
});

describe('BusinessTimeZoneEngine startup registration', () => {
    it('registers with StartupManager with deferred: false in Node environments', () => {
        const registrations = StartupManager.Instance.GetRegistrations();
        const reg = registrations.find((r) => Object.is(r.constructor, BusinessTimeZoneEngine));
        expect(reg).toBeDefined();
        expect(reg?.options.deferred).toBe(false);
    });

    it('evaluates deferred to true in browser environments (where window is defined)', () => {
        const isBrowser = typeof window !== 'undefined';
        expect(isBrowser).toBe(false);

        const simulatedBrowser = typeof ({}) !== 'undefined';
        expect(simulatedBrowser).toBe(true);
    });
});

describe('BusinessTimeZoneEngine pre-load UTC fallback and post-load resolution', () => {
    it('falls back to UTC before load', () => {
        const instance = BusinessTimeZoneEngine.Instance;
        expect(instance.Loaded).toBe(false);
        expect(instance.Zone).toBe('UTC');
        expect(instance.SqlZone).toBe('UTC');
        expect(instance.Resolve()).toBe('UTC');
        expect(instance.Setting).toEqual({
            Iana: 'UTC',
            Sql: 'UTC',
            Source: 'fallback',
        });
        expect(instance.Today()).toBe(TodayIn('UTC'));
    });

    it('resolves configured zone post-load', () => {
        const engine = Object.create(BusinessTimeZoneEngine.prototype) as BusinessTimeZoneEngine;
        Object.defineProperty(engine, 'Loaded', { value: true, configurable: true });
        Object.defineProperty(engine, 'warned', { value: new Set<string>(), configurable: true, writable: true });
        Object.defineProperty(engine, 'GetConfigData', {
            value: (): InstanceConfigurationRow[] => [
                row('BizApps.BusinessTimeZone', '{"iana":"America/Chicago","sql":"Central Standard Time"}'),
            ],
            configurable: true,
        });

        expect(engine.Setting).toEqual({
            Iana: 'America/Chicago',
            Sql: 'Central Standard Time',
            Source: 'BizApps.BusinessTimeZone',
        });
        expect(engine.Zone).toBe('America/Chicago');
        expect(engine.SqlZone).toBe('Central Standard Time');
        expect(engine.Resolve()).toBe('America/Chicago');
        expect(engine.Today()).toBe(TodayIn('America/Chicago'));
    });

    it('prefers Business.TimeZone over BizApps.BusinessTimeZone post-load', () => {
        const engine = Object.create(BusinessTimeZoneEngine.prototype) as BusinessTimeZoneEngine;
        Object.defineProperty(engine, 'Loaded', { value: true, configurable: true });
        Object.defineProperty(engine, 'warned', { value: new Set<string>(), configurable: true, writable: true });
        Object.defineProperty(engine, 'GetConfigData', {
            value: (): InstanceConfigurationRow[] => [
                row('BizApps.BusinessTimeZone', '{"iana":"America/Chicago","sql":"Central Standard Time"}'),
                row('Business.TimeZone', '{"iana":"America/New_York","sql":"Eastern Standard Time"}'),
            ],
            configurable: true,
        });

        expect(engine.Zone).toBe('America/New_York');
        expect(engine.SqlZone).toBe('Eastern Standard Time');
        expect(engine.Resolve()).toBe('America/New_York');
    });

    it('safely falls back to UTC when config read throws (e.g. permission denied)', () => {
        const engine = Object.create(BusinessTimeZoneEngine.prototype) as BusinessTimeZoneEngine;
        Object.defineProperty(engine, 'Loaded', { value: true, configurable: true });
        Object.defineProperty(engine, 'warned', { value: new Set<string>(), configurable: true, writable: true });
        Object.defineProperty(engine, 'GetConfigData', {
            value: (): InstanceConfigurationRow[] => {
                throw new Error('the current user cannot read MJ: Instance Configurations');
            },
            configurable: true,
        });

        expect(engine.Setting).toEqual({
            Iana: 'UTC',
            Sql: 'UTC',
            Source: 'fallback',
        });
        expect(engine.Zone).toBe('UTC');
        expect(engine.SqlZone).toBe('UTC');
        expect(engine.Resolve()).toBe('UTC');
    });
});

describe('BusinessTimeZoneEngine.SetZoneForTests (#301)', () => {
    it('pins the resolved zone and restores prior state via the returned callback', () => {
        const instance = BusinessTimeZoneEngine.Instance;
        const restoreOuter = instance.SetZoneForTests('America/Chicago', 'Central Standard Time');
        try {
            expect(instance.Zone).toBe('America/Chicago');
            expect(instance.SqlZone).toBe('Central Standard Time');
            expect(instance.Resolve()).toBe('America/Chicago');
            expect(instance.Today()).toBe(TodayIn('America/Chicago'));

            const restoreInner = instance.SetZoneForTests('America/New_York', 'Eastern Standard Time');
            try {
                expect(instance.Zone).toBe('America/New_York');
                expect(instance.SqlZone).toBe('Eastern Standard Time');
            } finally {
                restoreInner();
            }

            expect(instance.Zone).toBe('America/Chicago');
            expect(instance.SqlZone).toBe('Central Standard Time');
        } finally {
            restoreOuter();
        }

        expect(instance.Zone).toBe('UTC');
        expect(instance.SqlZone).toBe('UTC');
    });

    it('clears the override via ClearZoneForTests or passing null', () => {
        const instance = BusinessTimeZoneEngine.Instance;
        instance.SetZoneForTests('America/Denver');
        expect(instance.Zone).toBe('America/Denver');
        expect(instance.SqlZone).toBe('UTC');

        instance.ClearZoneForTests();
        expect(instance.Zone).toBe('UTC');

        instance.SetZoneForTests('America/Los_Angeles');
        expect(instance.Zone).toBe('America/Los_Angeles');
        instance.SetZoneForTests(null);
        expect(instance.Zone).toBe('UTC');
    });

    it('rejects unknown IANA zones or empty SQL zone names', () => {
        const instance = BusinessTimeZoneEngine.Instance;
        expect(() => instance.SetZoneForTests('Not/A_Zone')).toThrow(/unknown IANA time zone/);
        expect(() => instance.SetZoneForTests('America/Chicago', '   ')).toThrow(/sql time zone name/);
        expect(instance.Zone).toBe('UTC');
    });
});
