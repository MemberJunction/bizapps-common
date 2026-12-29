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
import type { IMetadataProvider, UserInfo } from '@memberjunction/core';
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
    runQuery: vi.fn(),
}));

vi.mock('@memberjunction/core', async (importOriginal) => {
    const actual = await importOriginal<object>();
    return {
        ...actual,
        RunQuery: class {
            public RunQuery = H.runQuery;
        },
    };
});

import { COMMON_ENTITIES } from '../../data/entity-names';
import {
    BuildDirectorySummaryModel,
    COMMON_DIRECTORY_SUMMARY_SUPPORTED_SURFACES,
    COMMON_DIRECTORY_SUMMARY_WIDGET_CLASS,
    COMMON_DIRECTORY_SUMMARY_WIDGET_METADATA,
    CommonDirectorySummaryWidgetComponent,
    DIRECTORY_SUMMARY_QUERY_CATEGORY,
    DIRECTORY_SUMMARY_QUERY_NAME,
} from './common-directory-summary-widget.component';
import type { CommonWidgetHostProps } from '../common-widget-base';

const HERE = dirname(fileURLToPath(import.meta.url));
const TEMPLATE_PATH = resolve(HERE, 'common-directory-summary-widget.component.html');
const CSS_PATH = resolve(HERE, 'common-directory-summary-widget.component.css');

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

function createWidget(): CommonDirectorySummaryWidgetComponent {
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
        () => new CommonDirectorySummaryWidgetComponent(injector.get(ChangeDetectorRef)),
    );
}

describe('CommonDirectorySummaryWidgetComponent', () => {
    beforeEach(() => {
        H.runQuery.mockReset();
    });

    afterEach(() => {
        vi.restoreAllMocks();
    });

    it('registers under BaseDashboardPart and exposes exact WidgetDiscoveryMetadata contract', () => {
        const reg = MJGlobal.Instance.ClassFactory.GetRegistration(
            BaseDashboardPart,
            COMMON_DIRECTORY_SUMMARY_WIDGET_CLASS,
        );
        expect(reg?.SubClass).toBe(CommonDirectorySummaryWidgetComponent);

        const meta = CommonDirectorySummaryWidgetComponent.WidgetDiscoveryMetadata;
        expect(meta).toBe(COMMON_DIRECTORY_SUMMARY_WIDGET_METADATA);
        expect(meta.id).toBe('CommonDirectorySummaryWidget');
        expect(meta.classRegistrationKey).toBe('CommonDirectorySummaryWidget');
        expect(meta.icon).toBe('fa-solid fa-gauge-high');
        expect(meta.SupportedSurfaces).toEqual(COMMON_DIRECTORY_SUMMARY_SUPPORTED_SURFACES);
        expect(meta.sourceApp).toBe('Common');

        const discovered = DiscoverCompiledWidgets(BaseDashboardPart);
        expect(
            discovered.some((d) => d.CompiledWidgetClassName === 'CommonDirectorySummaryWidget'),
        ).toBe(true);
    });

    it('loads summary counts from the Common saved query and formats gaps and attention rows', async () => {
        H.runQuery.mockResolvedValueOnce({
            Success: true,
            Results: [
                {
                    TotalPeople: 120,
                    ActivePeople: 100,
                    PeopleMissingEmail: 5,
                    PeopleMissingOrganization: 3,
                    AttentionEmailPersonID: 'person-42',
                    AttentionEmailName: 'Ada Lovelace',
                    AttentionEmailOrg: 'Analytical Corp',
                    TotalOrganizations: 40,
                    ActiveOrganizations: 35,
                    OrganizationsMissingType: 2,
                    OrganizationsMissingWebsite: 4,
                    AttentionTypeOrgID: 'org-9',
                    AttentionTypeOrgName: 'Northwind Labs',
                    AttentionTypeWebsite: 'https://northwind.example',
                    OrgTypeMixJson: JSON.stringify([
                        { Label: 'Partner', Value: 12 },
                        { Label: 'Customer', Value: 23 },
                    ]),
                    RelationshipCount: 75,
                },
            ],
        });

        const widget = createWidget();
        widget.Provider = createProvider();
        await widget.loadContent();

        expect(H.runQuery).toHaveBeenCalledTimes(1);
        expect(H.runQuery).toHaveBeenCalledWith(
            {
                QueryName: DIRECTORY_SUMMARY_QUERY_NAME,
                CategoryPath: DIRECTORY_SUMMARY_QUERY_CATEGORY,
            },
            widget.Provider.CurrentUser,
        );

        expect(widget.ErrorMessage).toBeNull();
        expect(widget.Summary.ActivePeopleCount).toBe(100);
        expect(widget.Summary.ActiveOrganizationCount).toBe(35);
        expect(widget.Summary.RelationshipCount).toBe(75);
        expect(widget.Summary.TotalGapCount).toBe(14);
        expect(widget.Summary.TopOrgTypeLabel).toBe('Customer (23)');
        expect(widget.HeaderStatusText).toBe('14 gaps');
        expect(widget.HeaderStatusTone).toBe('warning');

        const onOpenRecord = vi.fn();
        widget.WidgetHostProps = {
            componentRole: 'widget',
            surface: 'home',
            placementId: 'pl-dir',
            sizeClass: 'md',
            hostContext: { isCompact: false },
            userSettings: {},
            onOpenRecord,
            onInvokeAction: vi.fn(async () => ({ success: true })),
            onNotify: vi.fn(),
            onSaveUserSettings: vi.fn(),
        } as CommonWidgetHostProps;

        widget.OnSelectRow(widget.Summary.Rows[0]);
        expect(onOpenRecord).toHaveBeenCalledWith({
            entityName: COMMON_ENTITIES.Person,
            primaryKey: { ID: 'person-42' },
        });
    });

    it('handles complete directory, invalid OrgTypeMixJson, permission errors, and query failures', async () => {
        const complete = BuildDirectorySummaryModel(
            {
                TotalPeople: 10,
                ActivePeople: 10,
                PeopleMissingEmail: 0,
                PeopleMissingOrganization: 0,
                TotalOrganizations: 4,
                ActiveOrganizations: 4,
                OrganizationsMissingType: 0,
                OrganizationsMissingWebsite: 0,
                OrgTypeMixJson: '{not-json',
                RelationshipCount: 6,
            },
            true,
        );
        expect(complete.TotalGapCount).toBe(0);
        expect(complete.TopOrgTypeLabel).toBeNull();
        expect(complete.HeaderBadgeText).toBe('Complete');
        expect(complete.HeaderTone).toBe('success');

        const denied = createWidget();
        denied.Provider = createProvider([COMMON_ENTITIES.Person]);
        await denied.loadContent();
        expect(denied.ErrorMessage).toContain('permission');
        expect(H.runQuery).not.toHaveBeenCalled();

        H.runQuery.mockResolvedValueOnce({ Success: false, ErrorMessage: 'Query failed' });
        const failed = createWidget();
        failed.Provider = createProvider();
        await failed.loadContent();
        expect(failed.ErrorMessage).toBe('Query failed');
        expect(failed.HeaderStatusText).toBe('Error');
        expect(failed.ActivePeopleDisplay).toBe('—');
    });

    it('composes exclusively ui-primitives-core primitives under a bare mj-surface with --mj-* tokens only', async () => {
        await ɵresolveComponentResources((url) =>
            Promise.resolve(new Response(readFileSync(resolve(HERE, url), 'utf8'))),
        );
        const cmp = (CommonDirectorySummaryWidgetComponent as ComponentWithAngularDef).ɵcmp;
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
