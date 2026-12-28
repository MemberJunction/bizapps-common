/**
 * DOM template-rendering tests for CommonDashboardPage failed-read bindings (#304).
 *
 * Verifies that when the directory summary query fails (returns null), the template binds
 * `[Error]="Headline.Error"` on `<bizapps-stat-row>` and renders all four "Could not be read"
 * warning states driven by `Headline.ReadFailed`.
 */
import '@angular/compiler';
import { Component, Input, NO_ERRORS_SCHEMA } from '@angular/core';
import { TestBed } from '@angular/core/testing';
import { BrowserTestingModule, platformBrowserTesting } from '@angular/platform-browser/testing';
import { afterEach, beforeAll, describe, expect, it, vi } from 'vitest';

vi.mock('@memberjunction/core', async (importOriginal) => {
    const actual = await importOriginal<object>();
    return {
        ...actual,
        Metadata: class {
            public Entities: unknown[] = [];
        },
        RunView: {
            FromMetadataProvider: () => ({
                RunView: async () => ({ Success: false, Results: [] }),
                RunViews: async () => [],
            }),
        },
    };
});

vi.mock('@memberjunction/ng-shared', () => ({
    BaseResourceComponent: class {
        public NotifyLoadComplete(): void {}
        public NavigationService = {
            OpenEntityRecord: vi.fn(),
            OpenNewEntityRecord: vi.fn(),
            OpenNavItemByName: vi.fn(),
        };
    },
    NavigationService: class {
        public OpenEntityRecord = vi.fn();
        public OpenNewEntityRecord = vi.fn();
        public OpenNavItemByName = vi.fn();
    },
}));

vi.mock('@memberjunction/ng-entity-viewer', () => ({
    EntityViewerModule: class {},
}));

vi.mock('@memberjunction/ng-ui-components', () => ({
    MJButtonDirective: class {},
    MJAlertComponent: class {},
    MJEmptyStateComponent: class {},
}));

vi.mock('@mj-biz-apps/common-entities', () => ({
    CommonEngine: {
        Instance: {
            Config: async () => undefined,
        },
    },
}));

vi.mock('../../components/stat-row/stat-row.component', () => ({
    StatRowComponent: class {},
}));

vi.mock('../../components/stat-tile/stat-tile.component', () => ({
    StatTileComponent: class {},
}));

import { CommonDashboardPageComponent } from '../common-dashboard.page';
import { BuildDirectoryHeadline } from '../../data/directory-stats';

@Component({
    selector: 'bizapps-stat-row',
    standalone: true,
    template: '<div class="stub-stat-row" [attr.data-error]="Error ?? \'\'"><ng-content></ng-content></div>',
})
class StubStatRowComponent {
    @Input() Error: string | null = null;
}

@Component({
    selector: 'mj-empty-state',
    standalone: true,
    template: '<div class="stub-empty-state" [attr.data-variant]="Variant">{{ Title }}</div>',
})
class StubEmptyStateComponent {
    @Input() Variant = '';
    @Input() Title = '';
    @Input() Icon = '';
    @Input() Size = '';
}

function initTestEnv(): void {
    try {
        TestBed.initTestEnvironment(BrowserTestingModule, platformBrowserTesting());
    } catch {
        // Already initialized in this worker.
    }
}

describe('CommonDashboardPage failed-read template bindings (#304)', () => {
    beforeAll(() => {
        initTestEnv();
    });

    afterEach(() => {
        TestBed.resetTestingModule();
    });

    async function createFixture() {
        TestBed.overrideComponent(CommonDashboardPageComponent, {
            set: {
                imports: [StubStatRowComponent, StubEmptyStateComponent],
                schemas: [NO_ERRORS_SCHEMA],
            },
        });
        TestBed.configureTestingModule({
            imports: [CommonDashboardPageComponent, StubStatRowComponent, StubEmptyStateComponent],
            schemas: [NO_ERRORS_SCHEMA],
        });
        await TestBed.compileComponents();
        const fixture = TestBed.createComponent(CommonDashboardPageComponent);
        // Prevent ngOnInit's live load from overwriting our test state.
        vi.spyOn(fixture.componentInstance, 'ngOnInit').mockImplementation(() => undefined);
        return fixture;
    }

    it('binds Headline.Error to bizapps-stat-row and renders all four "Could not be read" states when summary is null', async () => {
        const fixture = await createFixture();
        const comp = fixture.componentInstance;
        comp.IsLoading = false;
        comp.SummaryLoading = false;
        comp.Headline = BuildDirectoryHeadline(null);
        comp.Queues = [];
        comp.OrganizationTypeMix = [];
        comp.WorthALook = [];

        fixture.detectChanges();

        const el: HTMLElement = fixture.nativeElement;
        const statRow = el.querySelector('.stub-stat-row');
        expect(statRow).not.toBeNull();
        expect(statRow?.getAttribute('data-error')).toBeTruthy();

        const emptyStates = Array.from(el.querySelectorAll('.stub-empty-state'));
        const couldNotRead = emptyStates.filter((node) => node.textContent?.trim() === 'Could not be read');
        expect(couldNotRead).toHaveLength(4);
        for (const node of couldNotRead) {
            expect(node.getAttribute('data-variant')).toBe('warning');
        }
        expect(el.textContent).not.toContain('Nothing is waiting');
        expect(el.textContent).not.toContain('No organizations yet.');
    });

    it('clears the stat-row error and shows normal empty states when summary succeeds with zeroes', async () => {
        const fixture = await createFixture();
        const comp = fixture.componentInstance;
        comp.IsLoading = false;
        comp.SummaryLoading = false;
        comp.PeoplePerDayReadFailed = false;
        comp.Headline = BuildDirectoryHeadline({
            TotalPeopleCount: 0,
            ActivePeopleCount: 0,
            TotalOrganizationCount: 0,
            ActiveOrganizationCount: 0,
            RelationshipCount: 0,
            PeopleWithoutEmail: 0,
            PeopleWithoutOrganization: 0,
            OrganizationsWithoutType: 0,
            OrganizationsWithoutWebsite: 0,
            OrganizationsWithoutRelationships: 0,
            ParentOrganizations: 0,
            SubOrganizations: 0,
            Queues: [],
            OrganizationTypeMix: [],
            WorthALook: [],
        });
        comp.Queues = [];
        comp.OrganizationTypeMix = [];
        comp.WorthALook = [];

        fixture.detectChanges();

        const el: HTMLElement = fixture.nativeElement;
        const statRow = el.querySelector('.stub-stat-row');
        expect(statRow?.getAttribute('data-error')).toBe('');
        expect(el.textContent).not.toContain('Could not be read');
        expect(el.textContent).toContain('Nothing is waiting');
        expect(el.textContent).toContain('No organizations yet.');
    });
});
