import '@angular/compiler';
import {
    ChangeDetectorRef,
    Injector,
    runInInjectionContext,
    ɵresolveComponentResources,
} from '@angular/core';
import { readFileSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import type { IMetadataProvider, RunViewParams, UserInfo } from '@memberjunction/core';
import { MJGlobal } from '@memberjunction/global';
import { BaseDashboardPart, DiscoverCompiledWidgets } from '@memberjunction/ng-dashboard-viewer';
import {
    MJBadgeComponent,
    MJCardBodyDirective,
    MJCardComponent,
    MJCardFooterDirective,
    MJCardHeaderDirective,
    MJIconComponent,
    MJMetricComponent,
    MJRowComponent,
    MJRowContentDirective,
    MJRowLeadingDirective,
    MJRowTrailingDirective,
    MJStatTileComponent,
    MJSurfaceComponent,
} from '@memberjunction/ui-primitives-core/angular';

const H = vi.hoisted(() => ({
    runViews: vi.fn(),
}));

vi.mock('@memberjunction/core', async (importOriginal) => {
    const actual = await importOriginal<object>();
    return {
        ...actual,
        RunView: {
            FromMetadataProvider: () => ({
                RunViews: H.runViews,
            }),
        },
    };
});

import { COMMON_ENTITIES } from '../../data/entity-names';
import {
    ACTIVITY_SYNC_HEALTH_QUERY_FIELDS,
    BuildActivitySyncHealthSummary,
    COMMON_ACTIVITY_SYNC_HEALTH_SUPPORTED_SURFACES,
    COMMON_ACTIVITY_SYNC_HEALTH_WIDGET_CLASS,
    COMMON_ACTIVITY_SYNC_HEALTH_WIDGET_METADATA,
    CommonActivitySyncHealthWidgetComponent,
    DEFAULT_ACTIVITY_SYNC_HEALTH_MAX_ITEMS,
    MAX_ACTIVITY_SYNC_RUNS_CAP,
} from './common-activity-sync-health-widget.component';

const HERE = dirname(fileURLToPath(import.meta.url));
const TEMPLATE_PATH = resolve(HERE, 'common-activity-sync-health-widget.component.html');
const CSS_PATH = resolve(HERE, 'common-activity-sync-health-widget.component.css');

interface AngularComponentMetadata {
    selectors?: string[][];
    standalone?: boolean;
    dependencies?: Array<object> | (() => Array<object>);
}

interface ComponentWithAngularDef {
    ɵcmp?: AngularComponentMetadata;
}

function resolveDependencies(cmp: AngularComponentMetadata | undefined): Array<object> {
    if (!cmp?.dependencies) return [];
    return typeof cmp.dependencies === 'function' ? cmp.dependencies() : cmp.dependencies;
}

function createProvider(readableEntities: readonly string[] = [
    COMMON_ENTITIES.ActivitySyncConnection,
    COMMON_ENTITIES.ActivitySyncRun,
]): IMetadataProvider {
    const readable = new Set(readableEntities);
    const partial: Partial<IMetadataProvider> = {
        CurrentUser: { ID: 'user-1', Name: 'Test User' } as UserInfo,
        EntityByName: (name: string) =>
            readable.has(name)
                ? ({
                      Name: name,
                      GetUserPermisions: () => ({ CanRead: true }),
                  } as ReturnType<IMetadataProvider['EntityByName']>)
                : undefined,
    };
    return partial as IMetadataProvider;
}

function createWidget(): CommonActivitySyncHealthWidgetComponent {
    const injector = Injector.create({
        providers: [
            {
                provide: ChangeDetectorRef,
                useValue: {
                    detectChanges: vi.fn(),
                    markForCheck: vi.fn(),
                    detach: vi.fn(),
                    reattach: vi.fn(),
                    checkNoChanges: vi.fn(),
                },
            },
        ],
    });
    return runInInjectionContext(
        injector,
        () => new CommonActivitySyncHealthWidgetComponent(injector.get(ChangeDetectorRef)),
    );
}

describe('CommonActivitySyncHealthWidgetComponent', () => {
    beforeEach(() => {
        H.runViews.mockReset();
    });

    afterEach(() => {
        vi.restoreAllMocks();
    });

    it('registers under BaseDashboardPart and exposes exact WidgetDiscoveryMetadata contract', () => {
        const reg = MJGlobal.Instance.ClassFactory.GetRegistration(
            BaseDashboardPart,
            COMMON_ACTIVITY_SYNC_HEALTH_WIDGET_CLASS,
        );
        expect(reg?.SubClass).toBe(CommonActivitySyncHealthWidgetComponent);

        const meta = CommonActivitySyncHealthWidgetComponent.WidgetDiscoveryMetadata;
        expect(meta).toBe(COMMON_ACTIVITY_SYNC_HEALTH_WIDGET_METADATA);
        expect(meta.id).toBe('CommonActivitySyncHealthWidget');
        expect(meta.icon).toBe('fa-solid fa-arrows-rotate');
        expect(meta.SupportedSurfaces).toEqual(COMMON_ACTIVITY_SYNC_HEALTH_SUPPORTED_SURFACES);
        expect(meta.sourceApp).toBe('Common');

        const discovered = DiscoverCompiledWidgets(BaseDashboardPart);
        expect(
            discovered.some(
                (d) => d.CompiledWidgetClassName === 'CommonActivitySyncHealthWidget',
            ),
        ).toBe(true);
    });

    it('batches connection and run queries and pairs latest runs case-insensitively by UUID', async () => {
        H.runViews.mockResolvedValueOnce([
            {
                Success: true,
                Results: [
                    {
                        ID: 'AAAAAAAA-AAAA-AAAA-AAAA-AAAAAAAAAAAA',
                        Name: 'Sales Inbox',
                        Status: 'Active',
                        Direction: 'Inbound',
                        Mailbox: 'sales@example.org',
                        ActivitySyncProviderType: 'Microsoft365',
                        Provider: null,
                        LastSyncAt: '2026-12-18T12:00:00Z',
                        LastError: null,
                        LockedAt: '2026-12-18T12:01:00Z',
                        LockExpiresAt: '2026-12-18T12:11:00Z',
                    },
                    {
                        ID: 'BBBBBBBB-BBBB-BBBB-BBBB-BBBBBBBBBBBB',
                        Name: 'Support Inbox',
                        Status: 'Error',
                        Direction: 'Inbound',
                        Mailbox: 'support@example.org',
                        ActivitySyncProviderType: 'Gmail',
                        Provider: null,
                        LastSyncAt: '2026-12-17T10:00:00Z',
                        LastError: 'OAuth token expired',
                        LockedAt: null,
                        LockExpiresAt: null,
                    },
                ],
            },
            {
                Success: true,
                Results: [
                    {
                        ID: 'run-new',
                        ActivitySyncConnectionID: 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa',
                        ActivitySyncConnection: 'Sales Inbox',
                        Status: 'Completed',
                        TriggerType: 'Scheduled',
                        IsDryRun: false,
                        StartedAt: '2026-12-18T12:00:00Z',
                        EndedAt: '2026-12-18T12:00:30Z',
                        Fetched: 12,
                        Included: 9,
                        Failed: 0,
                        ErrorMessage: null,
                    },
                    {
                        ID: 'run-old',
                        ActivitySyncConnectionID: 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa',
                        ActivitySyncConnection: 'Sales Inbox',
                        Status: 'Failed',
                        TriggerType: 'Scheduled',
                        IsDryRun: false,
                        StartedAt: '2026-12-18T11:00:00Z',
                        EndedAt: '2026-12-18T11:00:15Z',
                        Fetched: 2,
                        Included: 0,
                        Failed: 2,
                        ErrorMessage: 'Old error',
                    },
                ],
            },
        ]);

        const widget = createWidget();
        widget.Provider = createProvider();
        await widget.loadContent();

        expect(H.runViews).toHaveBeenCalledTimes(1);
        const [batch] = H.runViews.mock.calls[0] as [RunViewParams[]];
        expect(batch).toHaveLength(2);
        expect(batch[0]?.EntityName).toBe(COMMON_ENTITIES.ActivitySyncConnection);
        expect(batch[0]?.Fields).toEqual([...ACTIVITY_SYNC_HEALTH_QUERY_FIELDS.Connection]);
        expect(batch[0]?.MaxRows).toBe(DEFAULT_ACTIVITY_SYNC_HEALTH_MAX_ITEMS);
        expect(batch[1]?.EntityName).toBe(COMMON_ENTITIES.ActivitySyncRun);
        expect(batch[1]?.Fields).toEqual([...ACTIVITY_SYNC_HEALTH_QUERY_FIELDS.Run]);
        expect(batch[1]?.MaxRows).toBeLessThanOrEqual(MAX_ACTIVITY_SYNC_RUNS_CAP);

        expect(widget.Summary.TotalCount).toBe(2);
        expect(widget.Summary.ActiveCount).toBe(1);
        expect(widget.Summary.ErrorCount).toBe(1);
        expect(widget.HeaderStatusText).toBe('1 error');
        expect(widget.HeaderStatusTone).toBe('error');
        expect(widget.Summary.VisibleConnections[0]?.LatestRunStatus).toBe('Completed');
        expect(widget.Summary.VisibleConnections[0]?.HasError).toBe(false);
        expect(widget.Summary.VisibleConnections[1]?.Subtitle).toContain('OAuth token expired');
    });

    it('reports healthy, paused, empty, permission-denied, and error states cleanly', async () => {
        const healthy = BuildActivitySyncHealthSummary({
            connections: [
                {
                    ID: 'c-1',
                    Name: 'Primary',
                    Status: 'Active',
                    Direction: 'Inbound',
                    Mailbox: 'team@example.org',
                    ActivitySyncProviderType: 'Microsoft365',
                    Provider: null,
                    LastError: null,
                },
            ],
            runs: [],
            hasLoadedOnce: true,
        });
        expect(healthy.HeaderBadgeText).toBe('Healthy');
        expect(healthy.HeaderTone).toBe('success');

        const paused = BuildActivitySyncHealthSummary({
            connections: [
                {
                    ID: 'c-2',
                    Name: 'Archive',
                    Status: 'Paused',
                    Direction: 'Inbound',
                    Mailbox: null,
                    ActivitySyncProviderType: 'Gmail',
                    Provider: null,
                    LastError: null,
                },
            ],
            runs: [],
            hasLoadedOnce: true,
        });
        expect(paused.HeaderBadgeText).toBe('1 paused');
        expect(paused.HeaderTone).toBe('warning');

        const denied = createWidget();
        denied.Provider = createProvider([]);
        await denied.loadContent();
        expect(denied.ErrorMessage).toContain('permission');
        expect(H.runViews).not.toHaveBeenCalled();

        H.runViews.mockResolvedValueOnce([
            { Success: false, ErrorMessage: 'Sync connections unavailable' },
        ]);
        const failed = createWidget();
        failed.Provider = createProvider([COMMON_ENTITIES.ActivitySyncConnection]);
        await failed.loadContent();
        expect(failed.ErrorMessage).toBe('Sync connections unavailable');
        expect(failed.TotalCountDisplay).toBe('—');
    });

    it('composes exclusively ui-primitives-core primitives under a bare mj-surface with --mj-* tokens only', async () => {
        await ɵresolveComponentResources((url) =>
            Promise.resolve(new Response(readFileSync(resolve(HERE, url), 'utf8'))),
        );
        const cmp = (CommonActivitySyncHealthWidgetComponent as ComponentWithAngularDef).ɵcmp;
        expect(cmp?.standalone).toBe(true);
        const deps = resolveDependencies(cmp);
        for (const expected of [
            MJSurfaceComponent,
            MJCardComponent,
            MJCardHeaderDirective,
            MJCardBodyDirective,
            MJCardFooterDirective,
            MJStatTileComponent,
            MJMetricComponent,
            MJRowComponent,
            MJRowLeadingDirective,
            MJRowContentDirective,
            MJRowTrailingDirective,
            MJBadgeComponent,
            MJIconComponent,
        ]) {
            expect(deps).toContain(expected);
        }

        const html = readFileSync(TEMPLATE_PATH, 'utf8');
        expect(html.trimStart().startsWith('<mj-surface')).toBe(true);
        expect(html).toContain('Level="bare"');
        expect(html).toContain('[Frameless]="true"');
        expect(html).toContain('Padding="none"');
        expect(html).not.toMatch(/<i\s|<button\s|<table\s|<input\s/);

        const css = readFileSync(CSS_PATH, 'utf8');
        expect(css).not.toMatch(/#[0-9a-fA-F]{3,8}\b|\brgba?\s*\(|\bhsla?\s*\(/);
    });
});
