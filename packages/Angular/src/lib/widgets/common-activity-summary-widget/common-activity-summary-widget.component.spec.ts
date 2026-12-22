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
    ACTIVITY_SUMMARY_QUERY_FIELDS,
    BuildActivitySummaryModel,
    BuildActivitySummaryWindowFilter,
    COMMON_ACTIVITY_SUMMARY_SUPPORTED_SURFACES,
    COMMON_ACTIVITY_SUMMARY_WIDGET_CLASS,
    COMMON_ACTIVITY_SUMMARY_WIDGET_METADATA,
    CommonActivitySummaryWidgetComponent,
    DEFAULT_ACTIVITY_SUMMARY_MAX_ITEMS,
    DEFAULT_ACTIVITY_SUMMARY_WINDOW_DAYS,
    MAX_ACTIVITY_SUMMARY_ITEMS_CAP,
    MAX_ACTIVITY_SUMMARY_WINDOW_DAYS,
} from './common-activity-summary-widget.component';

const HERE = dirname(fileURLToPath(import.meta.url));
const TEMPLATE_PATH = resolve(HERE, 'common-activity-summary-widget.component.html');
const CSS_PATH = resolve(HERE, 'common-activity-summary-widget.component.css');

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

function createProvider(canRead = true): IMetadataProvider {
    const partial: Partial<IMetadataProvider> = {
        CurrentUser: { ID: 'user-1', Name: 'Test User' } as UserInfo,
        EntityByName: (name: string) =>
            name === COMMON_ENTITIES.Activity && canRead
                ? ({
                      Name: name,
                      GetUserPermisions: () => ({ CanRead: true }),
                  } as ReturnType<IMetadataProvider['EntityByName']>)
                : undefined,
    };
    return partial as IMetadataProvider;
}

function createWidget(): CommonActivitySummaryWidgetComponent {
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
        () => new CommonActivitySummaryWidgetComponent(injector.get(ChangeDetectorRef)),
    );
}

describe('CommonActivitySummaryWidgetComponent', () => {
    beforeEach(() => {
        H.runViews.mockReset();
    });

    afterEach(() => {
        vi.restoreAllMocks();
    });

    it('registers under BaseDashboardPart and exposes exact WidgetDiscoveryMetadata contract', () => {
        const reg = MJGlobal.Instance.ClassFactory.GetRegistration(
            BaseDashboardPart,
            COMMON_ACTIVITY_SUMMARY_WIDGET_CLASS,
        );
        expect(reg?.SubClass).toBe(CommonActivitySummaryWidgetComponent);

        const meta = CommonActivitySummaryWidgetComponent.WidgetDiscoveryMetadata;
        expect(meta).toBe(COMMON_ACTIVITY_SUMMARY_WIDGET_METADATA);
        expect(meta.id).toBe('CommonActivitySummaryWidget');
        expect(meta.icon).toBe('fa-solid fa-bolt');
        expect(meta.SupportedSurfaces).toEqual(COMMON_ACTIVITY_SUMMARY_SUPPORTED_SURFACES);
        expect(meta.sourceApp).toBe('Common');

        const discovered = DiscoverCompiledWidgets(BaseDashboardPart);
        expect(
            discovered.some((d) => d.CompiledWidgetClassName === 'CommonActivitySummaryWidget'),
        ).toBe(true);
    });

    it('batches 4 count_only legs and 1 bounded preview leg scoped to the lookback window', async () => {
        H.runViews.mockResolvedValueOnce([
            { Success: true, TotalRowCount: 42 },
            { Success: true, TotalRowCount: 18 },
            { Success: true, TotalRowCount: 20 },
            { Success: true, TotalRowCount: 4 },
            {
                Success: true,
                Results: [
                    {
                        ID: 'act-1',
                        Title: 'Renewal call',
                        ActivityType: 'Call',
                        Direction: 'Outbound',
                        Status: 'Completed',
                        StartedAt: '2026-12-10T15:00:00Z',
                    },
                ],
            },
        ]);

        const widget = createWidget();
        widget.Provider = createProvider();
        await widget.loadContent();

        expect(H.runViews).toHaveBeenCalledTimes(1);
        const [batch] = H.runViews.mock.calls[0] as [RunViewParams[]];
        expect(batch).toHaveLength(5);
        for (let i = 0; i < 4; i++) {
            expect(batch[i]?.ResultType).toBe('count_only');
            expect(batch[i]?.CacheLocal).toBe(false);
            expect(batch[i]?.EntityName).toBe(COMMON_ENTITIES.Activity);
        }
        expect(batch[4]?.ResultType).toBe('simple');
        expect(batch[4]?.Fields).toEqual([...ACTIVITY_SUMMARY_QUERY_FIELDS]);
        expect(batch[4]?.OrderBy).toBe('StartedAt DESC, ID ASC');
        expect(batch[4]?.MaxRows).toBe(DEFAULT_ACTIVITY_SUMMARY_MAX_ITEMS);
        expect(batch[4]?.SkipTotalRowCount).toBe(true);
        expect(batch[4]?.CacheLocal).toBe(false);

        expect(widget.Summary.TotalCount).toBe(42);
        expect(widget.Summary.InboundCount).toBe(18);
        expect(widget.Summary.OutboundCount).toBe(20);
        expect(widget.Summary.ScheduledCount).toBe(4);
        expect(widget.Summary.PreviewItems).toHaveLength(1);
        expect(widget.HeaderStatusText).toBe(`42 in ${DEFAULT_ACTIVITY_SUMMARY_WINDOW_DAYS}d`);

        const filter = BuildActivitySummaryWindowFilter(
            7,
            Date.UTC(2026, 11, 18, 12, 0, 0),
        );
        expect(filter).toContain("StartedAt >= '2026-12-11'");
    });

    it('clamps windowDays and maxItems and handles permission/failure states', async () => {
        const clamped = BuildActivitySummaryModel({
            totalCount: -5,
            inboundCount: 0,
            outboundCount: 0,
            scheduledCount: 0,
            previewRows: [],
            windowDays: 9999,
            maxItems: 50,
            hasLoadedOnce: true,
        });
        expect(clamped.TotalCount).toBe(0);
        expect(clamped.WindowDays).toBe(MAX_ACTIVITY_SUMMARY_WINDOW_DAYS);
        expect(clamped.HeaderBadgeText).toBe(`0 in ${MAX_ACTIVITY_SUMMARY_WINDOW_DAYS}d`);

        const denied = createWidget();
        denied.Provider = createProvider(false);
        await denied.loadContent();
        expect(denied.ErrorMessage).toContain('permission');
        expect(H.runViews).not.toHaveBeenCalled();

        H.runViews.mockResolvedValueOnce(
            Array.from({ length: 5 }, () => ({ Success: false, ErrorMessage: 'Timeout' })),
        );
        const failed = createWidget();
        failed.Provider = createProvider(true);
        failed.MaxItems = 99;
        await failed.loadContent();
        const [batch] = H.runViews.mock.calls[0] as [RunViewParams[]];
        expect(batch[4]?.MaxRows).toBe(MAX_ACTIVITY_SUMMARY_ITEMS_CAP);
        expect(failed.ErrorMessage).toBe('Timeout');
        expect(failed.TotalCountDisplay).toBe('—');
    });

    it('composes exclusively ui-primitives-core primitives under a bare mj-surface with --mj-* tokens only', async () => {
        await ɵresolveComponentResources((url) =>
            Promise.resolve(new Response(readFileSync(resolve(HERE, url), 'utf8'))),
        );
        const cmp = (CommonActivitySummaryWidgetComponent as ComponentWithAngularDef).ɵcmp;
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
