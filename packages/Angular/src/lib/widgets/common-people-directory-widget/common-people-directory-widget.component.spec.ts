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
import { UserInfoEngine } from '@memberjunction/core-entities';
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
    runView: vi.fn(),
}));

vi.mock('@memberjunction/core', async (importOriginal) => {
    const actual = await importOriginal<object>();
    return {
        ...actual,
        RunView: {
            FromMetadataProvider: () => ({
                RunView: H.runView,
            }),
        },
    };
});

import { COMMON_ENTITIES } from '../../data/entity-names';
import {
    BuildPeopleDirectoryExtraFilter,
    BuildPeopleDirectorySummary,
    COMMON_PEOPLE_DIRECTORY_SUPPORTED_SURFACES,
    COMMON_PEOPLE_DIRECTORY_WIDGET_CLASS,
    COMMON_PEOPLE_DIRECTORY_WIDGET_METADATA,
    CommonPeopleDirectoryWidgetComponent,
    DEFAULT_PEOPLE_DIRECTORY_MAX_ITEMS,
    MAX_PEOPLE_DIRECTORY_ITEMS_CAP,
    PEOPLE_DIRECTORY_ORDER_BY,
    PEOPLE_DIRECTORY_QUERY_FIELDS,
} from './common-people-directory-widget.component';

const HERE = dirname(fileURLToPath(import.meta.url));
const TEMPLATE_PATH = resolve(HERE, 'common-people-directory-widget.component.html');
const CSS_PATH = resolve(HERE, 'common-people-directory-widget.component.css');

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
            name === COMMON_ENTITIES.Person && canRead
                ? ({
                      Name: name,
                      GetUserPermisions: () => ({ CanRead: true }),
                  } as ReturnType<IMetadataProvider['EntityByName']>)
                : undefined,
    };
    return partial as IMetadataProvider;
}

function createWidget(): {
    widget: CommonPeopleDirectoryWidgetComponent;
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
        () => new CommonPeopleDirectoryWidgetComponent(injector.get(ChangeDetectorRef)),
    );
    return { widget, markForCheck };
}

describe('CommonPeopleDirectoryWidgetComponent', () => {
    beforeEach(() => {
        H.runView.mockReset();
    });

    afterEach(() => {
        vi.restoreAllMocks();
    });

    it('registers under BaseDashboardPart and exposes exact WidgetDiscoveryMetadata contract', () => {
        const reg = MJGlobal.Instance.ClassFactory.GetRegistration(
            BaseDashboardPart,
            COMMON_PEOPLE_DIRECTORY_WIDGET_CLASS,
        );
        expect(reg?.SubClass).toBe(CommonPeopleDirectoryWidgetComponent);

        const meta = CommonPeopleDirectoryWidgetComponent.WidgetDiscoveryMetadata;
        expect(meta).toBe(COMMON_PEOPLE_DIRECTORY_WIDGET_METADATA);
        expect(meta.id).toBe('CommonPeopleDirectoryWidget');
        expect(meta.WidgetId).toBe('CommonPeopleDirectoryWidget');
        expect(meta.classRegistrationKey).toBe('CommonPeopleDirectoryWidget');
        expect(meta.CompiledWidgetClassName).toBe('CommonPeopleDirectoryWidget');
        expect(meta.icon).toBe('fa-solid fa-address-book');
        expect(meta.Icon).toBe('fa-solid fa-address-book');
        expect(meta.supportedSurfaces).toEqual(['home', 'dashboard', 'desktop-widget']);
        expect(meta.SupportedSurfaces).toEqual(COMMON_PEOPLE_DIRECTORY_SUPPORTED_SURFACES);
        expect(meta.kind).toBe('compiled-angular');
        expect(meta.Kind).toBe('compiled-angular');
        expect(meta.sourceApp).toBe('Common');
        expect(meta.defaultSpan).toEqual({ colSpan: 6, rowSpan: 2 });

        const discovered = DiscoverCompiledWidgets(BaseDashboardPart);
        expect(
            discovered.some((d) => d.CompiledWidgetClassName === 'CommonPeopleDirectoryWidget'),
        ).toBe(true);
    });

    it('issues one bounded simple RunView with Fields, OrderBy, and optional ExtraFilter', async () => {
        H.runView.mockResolvedValueOnce({
            Success: true,
            Results: [
                {
                    ID: 'p-1',
                    DisplayName: 'Grace Hopper',
                    FirstName: 'Grace',
                    LastName: 'Hopper',
                    Title: 'Rear Admiral',
                    Status: 'Active',
                    Email: null,
                    PrimaryEmail: 'grace@example.org',
                    Phone: null,
                    PrimaryPhone: '+1-555-0100',
                    CurrentOrganizationName: 'Navy Systems',
                    CurrentOrganizationID: 'org-1',
                },
                {
                    ID: 'p-2',
                    DisplayName: 'Alan Turing',
                    FirstName: 'Alan',
                    LastName: 'Turing',
                    Title: 'Research Fellow',
                    Status: 'Active',
                    Email: 'alan@example.org',
                    PrimaryEmail: null,
                    Phone: null,
                    PrimaryPhone: null,
                    CurrentOrganizationName: 'Bletchley Research',
                    CurrentOrganizationID: 'org-2',
                },
            ],
        });

        const { widget } = createWidget();
        widget.Provider = createProvider();

        await widget.loadContent();

        expect(H.runView).toHaveBeenCalledTimes(1);
        const [params] = H.runView.mock.calls[0] as [RunViewParams];
        expect(params.EntityName).toBe(COMMON_ENTITIES.Person);
        expect(params.Fields).toEqual([...PEOPLE_DIRECTORY_QUERY_FIELDS]);
        expect(params.OrderBy).toBe(PEOPLE_DIRECTORY_ORDER_BY);
        expect(params.MaxRows).toBe(DEFAULT_PEOPLE_DIRECTORY_MAX_ITEMS);
        expect(params.ResultType).toBe('simple');
        expect(params.CacheLocal).toBe(false);
        expect(params.ExtraFilter).toBe("Status = 'Active'");

        expect(widget.ErrorMessage).toBeNull();
        expect(widget.Summary.TotalShownCount).toBe(2);
        expect(widget.Summary.ActiveCount).toBe(2);
        expect(widget.Summary.ReachableCount).toBe(2);

        // StatusFilter='All' without ExtraFilter omits ExtraFilter
        H.runView.mockResolvedValueOnce({ Success: true, Results: [] });
        widget.StatusFilter = 'All';
        widget.ExtraFilter = null;
        widget.MaxItems = 100;
        await widget.loadContent();

        const [allParams] = H.runView.mock.calls[1] as [RunViewParams];
        expect(allParams.ExtraFilter).toBeUndefined();
        expect(allParams.MaxRows).toBe(MAX_PEOPLE_DIRECTORY_ITEMS_CAP);

        expect(BuildPeopleDirectoryExtraFilter('Active', "Title LIKE '%VP%'")).toBe(
            "Status = 'Active' AND (Title LIKE '%VP%')",
        );
        expect(BuildPeopleDirectoryExtraFilter('All', '')).toBeUndefined();
    });

    it('handles empty, failed RunView, and permission-denied error states', async () => {
        const { widget } = createWidget();
        widget.Provider = createProvider(true);

        H.runView.mockResolvedValueOnce({ Success: true, Results: [] });
        await widget.loadContent();
        expect(widget.ErrorMessage).toBeNull();
        expect(widget.Summary.VisiblePeople).toHaveLength(0);
        expect(widget.HeaderStatusText).toBe('0 listed');
        expect(widget.HeaderStatusTone).toBe('neutral');

        H.runView.mockResolvedValueOnce({
            Success: false,
            ErrorMessage: 'People view failed',
        });
        await widget.loadContent();
        expect(widget.ErrorMessage).toBe('People view failed');
        expect(widget.HeaderStatusText).toBe('Error');
        expect(widget.HeaderStatusTone).toBe('error');
        expect(widget.ListedCountDisplay).toBe('—');

        const deniedWidget = createWidget().widget;
        deniedWidget.Provider = createProvider(false);
        await deniedWidget.loadContent();
        expect(deniedWidget.ErrorMessage).toContain('permission');
        expect(H.runView).toHaveBeenCalledTimes(2);
    });

    it('reads UserInfoEngine settings via GetSetting when UserStateScope is set', () => {
        const engine = UserInfoEngine.Instance;
        vi.spyOn(engine, 'GetSetting').mockReturnValue(
            JSON.stringify({ maxItems: 12, statusFilter: 'All' }),
        );

        const { widget } = createWidget();
        widget.UserStateScope = 'widget:people-1';

        expect(widget.EffectiveMaxItems).toBe(12);
        expect(widget.EffectiveStatusFilter).toBe('All');

        const summary = BuildPeopleDirectorySummary({
            people: [],
            maxItems: 0,
            hasLoadedOnce: true,
        });
        expect(summary.HeaderBadgeText).toBe('0 listed');
    });

    it('composes exclusively ui-primitives-core primitives under a bare, frameless, padding-none mj-surface with --mj-* tokens only', async () => {
        await ɵresolveComponentResources((url) =>
            Promise.resolve(new Response(readFileSync(resolve(HERE, url), 'utf8'))),
        );
        const cmp = (CommonPeopleDirectoryWidgetComponent as ComponentWithAngularDef).ɵcmp;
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
