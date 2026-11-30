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
    BuildRecentActivitySummary,
    COMMON_RECENT_ACTIVITY_SUPPORTED_SURFACES,
    COMMON_RECENT_ACTIVITY_WIDGET_CLASS,
    COMMON_RECENT_ACTIVITY_WIDGET_METADATA,
    CommonRecentActivityWidgetComponent,
    DEFAULT_RECENT_ACTIVITY_MAX_ITEMS,
    MAX_RECENT_ACTIVITY_ITEMS_CAP,
    RECENT_ACTIVITY_QUERY_FIELDS,
} from './common-recent-activity-widget.component';
import type { CommonWidgetHostProps } from '../common-widget-base';

const HERE = dirname(fileURLToPath(import.meta.url));
const TEMPLATE_PATH = resolve(HERE, 'common-recent-activity-widget.component.html');
const CSS_PATH = resolve(HERE, 'common-recent-activity-widget.component.css');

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
    COMMON_ENTITIES.Activity,
    COMMON_ENTITIES.Person,
    COMMON_ENTITIES.Organization,
    COMMON_ENTITIES.Relationship,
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

function createWidget(): {
    widget: CommonRecentActivityWidgetComponent;
    markForCheck: ReturnType<typeof vi.fn>;
} {
    const markForCheck = vi.fn();
    const injector = Injector.create({
        providers: [
            {
                provide: ChangeDetectorRef,
                useValue: {
                    detectChanges: vi.fn(),
                    markForCheck,
                    detach: vi.fn(),
                    reattach: vi.fn(),
                    checkNoChanges: vi.fn(),
                },
            },
        ],
    });
    const widget = runInInjectionContext(
        injector,
        () => new CommonRecentActivityWidgetComponent(injector.get(ChangeDetectorRef)),
    );
    return { widget, markForCheck };
}

describe('CommonRecentActivityWidgetComponent', () => {
    beforeEach(() => {
        H.runViews.mockReset();
    });

    afterEach(() => {
        vi.restoreAllMocks();
    });

    it('registers under BaseDashboardPart and exposes exact WidgetDiscoveryMetadata contract', () => {
        const reg = MJGlobal.Instance.ClassFactory.GetRegistration(
            BaseDashboardPart,
            COMMON_RECENT_ACTIVITY_WIDGET_CLASS,
        );
        expect(reg?.SubClass).toBe(CommonRecentActivityWidgetComponent);

        const meta = CommonRecentActivityWidgetComponent.WidgetDiscoveryMetadata;
        expect(meta).toBe(COMMON_RECENT_ACTIVITY_WIDGET_METADATA);
        expect(meta.id).toBe('CommonRecentActivityWidget');
        expect(meta.WidgetId).toBe('CommonRecentActivityWidget');
        expect(meta.classRegistrationKey).toBe('CommonRecentActivityWidget');
        expect(meta.CompiledWidgetClassName).toBe('CommonRecentActivityWidget');
        expect(meta.icon).toBe('fa-solid fa-clock-rotate-left');
        expect(meta.Icon).toBe('fa-solid fa-clock-rotate-left');
        expect(meta.supportedSurfaces).toEqual(['home', 'dashboard', 'mobile', 'tray']);
        expect(meta.SupportedSurfaces).toEqual(COMMON_RECENT_ACTIVITY_SUPPORTED_SURFACES);
        expect(meta.kind).toBe('compiled-angular');
        expect(meta.Kind).toBe('compiled-angular');
        expect(meta.sourceApp).toBe('Common');
        expect(meta.defaultSpan).toEqual({ colSpan: 6, rowSpan: 2 });

        const discovered = DiscoverCompiledWidgets(BaseDashboardPart);
        expect(discovered.some((d) => d.CompiledWidgetClassName === 'CommonRecentActivityWidget')).toBe(
            true,
        );
    });

    it('issues a single batched RunViews call with ResultType simple, CacheLocal false, OrderBy __mj_UpdatedAt DESC, and bounded MaxRows', async () => {
        H.runViews.mockResolvedValueOnce([
            {
                Success: true,
                Results: [
                    {
                        ID: 'act-1',
                        Title: '### Quarterly **Review** Call',
                        ActivityType: 'Call',
                        Direction: 'Outbound',
                        Status: 'Completed',
                        StartedAt: '2026-11-29T10:00:00Z',
                        __mj_UpdatedAt: '2026-11-29T12:00:00Z',
                        __mj_CreatedAt: '2026-11-29T10:00:00Z',
                    },
                ],
            },
            {
                Success: true,
                Results: [
                    {
                        ID: 'per-1',
                        DisplayName: 'Ada Lovelace',
                        FirstName: 'Ada',
                        LastName: 'Lovelace',
                        Title: 'Principal Engineer',
                        Status: 'Active',
                        CurrentOrganizationName: 'Analytical Engines',
                        __mj_UpdatedAt: '2026-11-29T14:00:00Z',
                        __mj_CreatedAt: '2026-11-28T09:00:00Z',
                    },
                ],
            },
            {
                Success: true,
                Results: [
                    {
                        ID: 'org-1',
                        Name: 'Northwind Holdings',
                        OrganizationType: 'Enterprise',
                        Status: 'Active',
                        PrimaryAddressCity: 'Chicago',
                        __mj_UpdatedAt: '2026-11-29T11:00:00Z',
                        __mj_CreatedAt: '2026-11-27T08:00:00Z',
                    },
                ],
            },
            {
                Success: true,
                Results: [
                    {
                        ID: 'rel-1',
                        RelationshipType: 'Employment',
                        Title: 'Board Advisor',
                        Status: 'Active',
                        FromPerson: 'Ada Lovelace',
                        FromOrganization: null,
                        ToPerson: null,
                        ToOrganization: 'Northwind Holdings',
                        __mj_UpdatedAt: '2026-11-29T13:00:00Z',
                        __mj_CreatedAt: '2026-11-27T08:00:00Z',
                    },
                ],
            },
        ]);

        const { widget } = createWidget();
        widget.Provider = createProvider();
        widget.MaxItems = 8;

        await widget.loadContent();

        expect(H.runViews).toHaveBeenCalledTimes(1);
        const [batchParams] = H.runViews.mock.calls[0] as [RunViewParams[]];
        expect(batchParams).toHaveLength(4);

        for (const p of batchParams) {
            expect(p.ResultType).toBe('simple');
            expect(p.CacheLocal).toBe(false);
            expect(p.OrderBy).toBe('__mj_UpdatedAt DESC');
            expect(p.MaxRows).toBe(8);
            expect(Array.isArray(p.Fields)).toBe(true);
        }

        expect(batchParams[0]?.Fields).toEqual([...RECENT_ACTIVITY_QUERY_FIELDS.Activity]);
        expect(batchParams[1]?.Fields).toEqual([...RECENT_ACTIVITY_QUERY_FIELDS.Person]);
        expect(batchParams[2]?.Fields).toEqual([...RECENT_ACTIVITY_QUERY_FIELDS.Organization]);
        expect(batchParams[3]?.Fields).toEqual([...RECENT_ACTIVITY_QUERY_FIELDS.Relationship]);

        expect(widget.ErrorMessage).toBeNull();
        expect(widget.IsLoading).toBe(false);
        expect(widget.Summary.HasLoadedOnce).toBe(true);
        expect(widget.Summary.TotalMergedCount).toBe(4);
        // Sorted descending by __mj_UpdatedAt: per-1 (14:00) -> rel-1 (13:00) -> act-1 (12:00) -> org-1 (11:00)
        expect(widget.Summary.VisibleItems.map((i) => i.RecordID)).toEqual([
            'per-1',
            'rel-1',
            'act-1',
            'org-1',
        ]);
        // Markdown syntax stripped from title
        expect(widget.Summary.VisibleItems[2]?.Title).toBe('Quarterly Review Call');
    });

    it('clamps MaxRows boundary values into [1, MAX_RECENT_ACTIVITY_ITEMS_CAP]', async () => {
        H.runViews.mockResolvedValue([{ Success: true, Results: [] }]);

        const { widget } = createWidget();
        widget.Provider = createProvider([COMMON_ENTITIES.Activity]);
        widget.EntityScope = 'activities';
        widget.MaxItems = 999;
        await widget.loadContent();

        const [highCall] = H.runViews.mock.calls[0] as [RunViewParams[]];
        expect(highCall[0]?.MaxRows).toBe(MAX_RECENT_ACTIVITY_ITEMS_CAP);

        H.runViews.mockResolvedValue([{ Success: true, Results: [] }]);
        widget.MaxItems = 0;
        await widget.loadContent();

        const [lowCall] = H.runViews.mock.calls[1] as [RunViewParams[]];
        expect(lowCall[0]?.MaxRows).toBe(1);

        const defaultSummary = BuildRecentActivitySummary({
            activities: [],
            people: [],
            organizations: [],
            relationships: [],
            hasLoadedOnce: true,
        });
        expect(DEFAULT_RECENT_ACTIVITY_MAX_ITEMS).toBe(6);
        expect(defaultSummary.HeaderBadgeText).toBe('0 recent');
    });

    it('renders empty and error badge states cleanly when RunViews returns empty or fails', async () => {
        H.runViews.mockResolvedValueOnce([
            { Success: true, Results: [] },
            { Success: true, Results: [] },
            { Success: true, Results: [] },
            { Success: true, Results: [] },
        ]);

        const { widget } = createWidget();
        widget.Provider = createProvider();

        await widget.loadContent();
        expect(widget.ErrorMessage).toBeNull();
        expect(widget.Summary.VisibleItems).toHaveLength(0);
        expect(widget.HeaderStatusText).toBe('0 recent');
        expect(widget.HeaderStatusTone).toBe('neutral');

        H.runViews.mockResolvedValueOnce([
            { Success: false, ErrorMessage: 'Database timeout' },
            { Success: false, ErrorMessage: 'Database timeout' },
            { Success: false, ErrorMessage: 'Database timeout' },
            { Success: false, ErrorMessage: 'Database timeout' },
        ]);

        await widget.loadContent();
        expect(widget.ErrorMessage).toBe('Database timeout');
        expect(widget.HeaderStatusText).toBe('Error');
        expect(widget.HeaderStatusTone).toBe('error');
        expect(widget.TotalCountDisplay).toBe('—');
    });

    it('forwards record-open intents through WidgetHostProps.onOpenRecord', () => {
        const onOpenRecord = vi.fn();
        const { widget } = createWidget();
        const hostProps: CommonWidgetHostProps = {
            componentRole: 'widget',
            surface: 'tray',
            placementId: 'pl-1',
            sizeClass: 'sm',
            hostContext: { isCompact: true },
            userSettings: {},
            onOpenRecord,
            onInvokeAction: vi.fn(async () => ({ success: true })),
            onNotify: vi.fn(),
            onSaveUserSettings: vi.fn(),
        };
        widget.WidgetHostProps = hostProps;

        expect(widget.ActiveSurface).toBe('tray');
        expect(widget.IsCompactSurface).toBe(true);

        widget.OnOpenItem({
            TrackKey: 'Activity:act-1',
            RecordID: 'act-1',
            EntityName: COMMON_ENTITIES.Activity,
            Kind: 'Activity',
            Title: 'Call',
            Subtitle: 'Call · Outbound',
            BadgeLabel: 'Completed',
            Tone: 'success',
            IconName: 'check',
            TimestampMs: 1000,
            RelativeTimeLabel: 'Just now',
        });

        expect(onOpenRecord).toHaveBeenCalledWith({
            entityName: COMMON_ENTITIES.Activity,
            primaryKey: { ID: 'act-1' },
        });
    });

    it('composes exclusively ui-primitives-core primitives under a bare, frameless, padding-none mj-surface with --mj-* tokens only', async () => {
        await ɵresolveComponentResources((url) =>
            Promise.resolve(new Response(readFileSync(resolve(HERE, url), 'utf8'))),
        );
        const cmp = (CommonRecentActivityWidgetComponent as ComponentWithAngularDef).ɵcmp;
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
