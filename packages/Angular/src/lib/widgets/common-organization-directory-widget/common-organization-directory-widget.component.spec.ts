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
    BuildOrganizationDirectoryExtraFilter,
    BuildOrganizationDirectorySummary,
    COMMON_ORGANIZATION_DIRECTORY_SUPPORTED_SURFACES,
    COMMON_ORGANIZATION_DIRECTORY_WIDGET_CLASS,
    COMMON_ORGANIZATION_DIRECTORY_WIDGET_METADATA,
    CommonOrganizationDirectoryWidgetComponent,
    DEFAULT_ORGANIZATION_DIRECTORY_MAX_ITEMS,
    MAX_ORGANIZATION_DIRECTORY_ITEMS_CAP,
    ORGANIZATION_DIRECTORY_ORDER_BY,
    ORGANIZATION_DIRECTORY_QUERY_FIELDS,
} from './common-organization-directory-widget.component';

const HERE = dirname(fileURLToPath(import.meta.url));
const TEMPLATE_PATH = resolve(HERE, 'common-organization-directory-widget.component.html');
const CSS_PATH = resolve(HERE, 'common-organization-directory-widget.component.css');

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
            name === COMMON_ENTITIES.Organization && canRead
                ? ({
                      Name: name,
                      GetUserPermisions: () => ({ CanRead: true }),
                  } as ReturnType<IMetadataProvider['EntityByName']>)
                : undefined,
    };
    return partial as IMetadataProvider;
}

function createWidget(): CommonOrganizationDirectoryWidgetComponent {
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
        () => new CommonOrganizationDirectoryWidgetComponent(injector.get(ChangeDetectorRef)),
    );
}

describe('CommonOrganizationDirectoryWidgetComponent', () => {
    beforeEach(() => {
        H.runView.mockReset();
    });

    afterEach(() => {
        vi.restoreAllMocks();
    });

    it('registers under BaseDashboardPart and exposes exact WidgetDiscoveryMetadata contract', () => {
        const reg = MJGlobal.Instance.ClassFactory.GetRegistration(
            BaseDashboardPart,
            COMMON_ORGANIZATION_DIRECTORY_WIDGET_CLASS,
        );
        expect(reg?.SubClass).toBe(CommonOrganizationDirectoryWidgetComponent);

        const meta = CommonOrganizationDirectoryWidgetComponent.WidgetDiscoveryMetadata;
        expect(meta).toBe(COMMON_ORGANIZATION_DIRECTORY_WIDGET_METADATA);
        expect(meta.id).toBe('CommonOrganizationDirectoryWidget');
        expect(meta.icon).toBe('fa-solid fa-building');
        expect(meta.SupportedSurfaces).toEqual(COMMON_ORGANIZATION_DIRECTORY_SUPPORTED_SURFACES);
        expect(meta.sourceApp).toBe('Common');

        const discovered = DiscoverCompiledWidgets(BaseDashboardPart);
        expect(
            discovered.some(
                (d) => d.CompiledWidgetClassName === 'CommonOrganizationDirectoryWidget',
            ),
        ).toBe(true);
    });

    it('issues one bounded simple RunView with Fields, OrderBy, and optional ExtraFilter', async () => {
        H.runView.mockResolvedValueOnce({
            Success: true,
            Results: [
                {
                    ID: 'org-1',
                    Name: 'Northwind Systems',
                    OrganizationType: 'Enterprise',
                    Status: 'Active',
                    Website: 'https://northwind.example',
                    Email: null,
                    PrimaryEmail: 'hello@northwind.example',
                    Phone: null,
                    PrimaryPhone: null,
                    PrimaryAddressCity: 'Chicago',
                    PrimaryAddressState: 'IL',
                    ActivePersonCount: 14,
                },
                {
                    ID: 'org-2',
                    Name: 'Contoso Advisory',
                    OrganizationType: 'Partner',
                    Status: 'Inactive',
                    Website: null,
                    Email: 'info@contoso.example',
                    PrimaryEmail: null,
                    Phone: null,
                    PrimaryPhone: null,
                    PrimaryAddressCity: 'Boston',
                    PrimaryAddressState: null,
                    ActivePersonCount: 0,
                },
            ],
        });

        const widget = createWidget();
        widget.Provider = createProvider();
        await widget.loadContent();

        expect(H.runView).toHaveBeenCalledTimes(1);
        const [params] = H.runView.mock.calls[0] as [RunViewParams];
        expect(params.EntityName).toBe(COMMON_ENTITIES.Organization);
        expect(params.Fields).toEqual([...ORGANIZATION_DIRECTORY_QUERY_FIELDS]);
        expect(params.OrderBy).toBe(ORGANIZATION_DIRECTORY_ORDER_BY);
        expect(params.MaxRows).toBe(DEFAULT_ORGANIZATION_DIRECTORY_MAX_ITEMS);
        expect(params.ResultType).toBe('simple');
        expect(params.CacheLocal).toBe(false);
        expect(params.ExtraFilter).toBe("Status = 'Active'");

        expect(widget.Summary.TotalShownCount).toBe(2);
        expect(widget.Summary.ActiveCount).toBe(1);
        expect(widget.Summary.WithWebsiteCount).toBe(1);
        expect(widget.Summary.VisibleOrganizations[0]?.Subtitle).toBe(
            'Enterprise · Chicago, IL · 14 staff',
        );
        expect(widget.Summary.VisibleOrganizations[1]?.Subtitle).toBe('Partner · Boston');

        H.runView.mockResolvedValueOnce({ Success: true, Results: [] });
        widget.StatusFilter = 'All';
        widget.MaxItems = 100;
        await widget.loadContent();
        const [allParams] = H.runView.mock.calls[1] as [RunViewParams];
        expect(allParams.ExtraFilter).toBeUndefined();
        expect(allParams.MaxRows).toBe(MAX_ORGANIZATION_DIRECTORY_ITEMS_CAP);

        expect(BuildOrganizationDirectoryExtraFilter('Active', "Name LIKE 'A%'")).toBe(
            "Status = 'Active' AND (Name LIKE 'A%')",
        );
        expect(BuildOrganizationDirectoryExtraFilter('All', '')).toBeUndefined();
    });

    it('handles empty, failed RunView, and permission-denied error states', async () => {
        const widget = createWidget();
        widget.Provider = createProvider(true);

        H.runView.mockResolvedValueOnce({ Success: true, Results: [] });
        await widget.loadContent();
        expect(widget.ErrorMessage).toBeNull();
        expect(widget.HeaderStatusText).toBe('0 listed');
        expect(widget.HeaderStatusTone).toBe('neutral');

        H.runView.mockResolvedValueOnce({ Success: false, ErrorMessage: 'Organizations failed' });
        await widget.loadContent();
        expect(widget.ErrorMessage).toBe('Organizations failed');
        expect(widget.ListedCountDisplay).toBe('—');

        const denied = createWidget();
        denied.Provider = createProvider(false);
        await denied.loadContent();
        expect(denied.ErrorMessage).toContain('permission');

        const emptySummary = BuildOrganizationDirectorySummary({
            organizations: [],
            maxItems: 0,
            hasLoadedOnce: true,
        });
        expect(emptySummary.HeaderBadgeText).toBe('0 listed');
    });

    it('composes exclusively ui-primitives-core primitives under a bare mj-surface with --mj-* tokens only', async () => {
        await ɵresolveComponentResources((url) =>
            Promise.resolve(new Response(readFileSync(resolve(HERE, url), 'utf8'))),
        );
        const cmp = (CommonOrganizationDirectoryWidgetComponent as ComponentWithAngularDef).ɵcmp;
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
