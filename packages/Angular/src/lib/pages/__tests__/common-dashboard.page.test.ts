// @vitest-environment jsdom
import '@angular/compiler';
import {
    ApplicationModule,
    Component,
    ErrorHandler,
    EventEmitter,
    Inject,
    Injectable,
    Input,
    NgModule,
    Output,
    PLATFORM_ID,
    Renderer2,
    RendererFactory2,
    RendererStyleFlags2,
    platformCore,
    provideZonelessChangeDetection,
    ɵINJECTOR_SCOPE,
    ɵsetDocument,
    type ListenerOptions,
} from '@angular/core';
import { TestBed, TestComponentRenderer, type ComponentFixture } from '@angular/core/testing';
import { CommonModule, DOCUMENT } from '@angular/common';
import { afterAll, afterEach, beforeAll, beforeEach, describe, expect, it, vi } from 'vitest';

const H = vi.hoisted(() => ({
    loadSummary: vi.fn(),
    loadLatestViews: vi.fn(),
    logError: vi.fn(),
    openNavItemByName: vi.fn(),
    openEntityRecord: vi.fn(),
    openNewEntityRecord: vi.fn(),
}));

vi.mock('@memberjunction/core', async (importOriginal) => {
    const actual = await importOriginal<object>();
    return {
        ...actual,
        LogError: H.logError,
    };
});

vi.mock('@memberjunction/ng-shared', () => {
    class MockNavigationService {
        public OpenNavItemByName = H.openNavItemByName;
    }
    return {
        NavigationService: MockNavigationService,
        SharedService: {
            Instance: {
                OpenEntityRecord: H.openEntityRecord,
                OpenNewEntityRecord: H.openNewEntityRecord,
            },
        },
    };
});

vi.mock('@memberjunction/ng-entity-viewer', () => ({
    EntityViewerModule: class StubEntityViewerModule {},
}));

vi.mock('../../data/directory-queries', () => ({
    LoadDirectoryDashboardSummary: H.loadSummary,
}));

vi.mock('../../data/directory-views', () => ({
    LoadLatestDirectoryViews: H.loadLatestViews,
}));

import { EntityViewerModule } from '@memberjunction/ng-entity-viewer';
import { CommonDashboardPageComponent } from '../common-dashboard.page';
import { DIRECTORY_HEADLINE_UNREADABLE } from '../../data/directory-stats';
import type { DirectoryDashboardSummary } from '../../data/directory-queries';

@Component({
    selector: 'mj-entity-viewer',
    standalone: true,
    template: '<div class="stub-entity-viewer"></div>',
})
class StubEntityViewerComponent {
    @Input() Entity: object | null = null;
    @Input() ViewEntity: object | null = null;
    @Input() ShowRecycleBin = false;
    @Input() Config: object | null = null;
    @Output() RecordOpened = new EventEmitter<object>();
}

const NAMESPACE_URIS: Readonly<Record<string, string>> = {
    svg: 'http://www.w3.org/2000/svg',
    xhtml: 'http://www.w3.org/1999/xhtml',
    xlink: 'http://www.w3.org/1999/xlink',
    xml: 'http://www.w3.org/XML/1998/namespace',
    xmlns: 'http://www.w3.org/2000/xmlns/',
};

class JsdomRenderer implements Renderer2 {
    public readonly data: Record<string, string> = Object.create(null);
    public destroyNode: ((node: Node) => void) | null = null;

    public constructor(private readonly doc: Document) {}

    public destroy(): void {
        // Root element cleanup is owned by JsdomTestComponentRenderer.
    }

    public createElement(name: string, namespace?: string | null): Element {
        if (namespace) {
            return this.doc.createElementNS(NAMESPACE_URIS[namespace] ?? namespace, name);
        }
        return this.doc.createElement(name);
    }

    public createComment(value: string): Comment {
        return this.doc.createComment(value);
    }

    public createText(value: string): Text {
        return this.doc.createTextNode(value);
    }

    public appendChild(parent: Node, newChild: Node): void {
        parent.appendChild(newChild);
    }

    public insertBefore(parent: Node | null, newChild: Node, refChild: Node | null): void {
        parent?.insertBefore(newChild, refChild);
    }

    public removeChild(parent: Node | null, oldChild: Node): void {
        if (parent && oldChild.parentNode === parent) {
            parent.removeChild(oldChild);
            return;
        }
        oldChild.parentNode?.removeChild(oldChild);
    }

    public selectRootElement(selectorOrNode: string | Element, preserveContent = false): Element {
        const el = typeof selectorOrNode === 'string' ? this.doc.querySelector(selectorOrNode) : selectorOrNode;
        if (!el) {
            throw new Error(`JsdomRenderer: root element not found (${String(selectorOrNode)})`);
        }
        if (!preserveContent) {
            el.textContent = '';
        }
        return el;
    }

    public parentNode(node: Node): Node | null {
        return node.parentNode;
    }

    public nextSibling(node: Node): Node | null {
        return node.nextSibling;
    }

    public setAttribute(el: Element, name: string, value: string, namespace?: string | null): void {
        if (namespace) {
            el.setAttributeNS(NAMESPACE_URIS[namespace] ?? namespace, `${namespace}:${name}`, value);
            return;
        }
        el.setAttribute(name, value);
    }

    public removeAttribute(el: Element, name: string, namespace?: string | null): void {
        if (namespace) {
            el.removeAttributeNS(NAMESPACE_URIS[namespace] ?? namespace, name);
            return;
        }
        el.removeAttribute(name);
    }

    public addClass(el: Element, name: string): void {
        el.classList.add(name);
    }

    public removeClass(el: Element, name: string): void {
        el.classList.remove(name);
    }

    public setStyle(
        el: HTMLElement,
        style: string,
        value: string | number,
        flags?: RendererStyleFlags2,
    ): void {
        const priority = flags && (flags & RendererStyleFlags2.Important) ? 'important' : '';
        if (flags && (flags & RendererStyleFlags2.DashCase)) {
            el.style.setProperty(style, String(value), priority);
            return;
        }
        const cssName = style.replace(/[A-Z]/g, (ch) => `-${ch.toLowerCase()}`);
        el.style.setProperty(cssName, String(value), priority);
    }

    public removeStyle(el: HTMLElement, style: string, flags?: RendererStyleFlags2): void {
        const cssName =
            flags && (flags & RendererStyleFlags2.DashCase)
                ? style
                : style.replace(/[A-Z]/g, (ch) => `-${ch.toLowerCase()}`);
        el.style.removeProperty(cssName);
    }

    public setProperty(
        el: Element,
        name: string,
        value: string | number | boolean | object | null | undefined,
    ): void {
        Reflect.set(el, name, value);
    }

    public setValue(node: Node, value: string): void {
        node.nodeValue = value;
    }

    public listen(
        target: 'window' | 'document' | 'body' | EventTarget,
        eventName: string,
        callback: (event: Event) => boolean | void,
        options?: ListenerOptions,
    ): () => void {
        const resolvedTarget = this.resolveEventTarget(target);
        const [domEventName, keyFilter] = eventName.split('.');
        const handler = (event: Event): void => {
            if (keyFilter && 'key' in event) {
                const keyEvent = event as KeyboardEvent;
                const normalized = keyEvent.key === ' ' ? 'space' : keyEvent.key.toLowerCase();
                if (normalized !== keyFilter.toLowerCase()) {
                    return;
                }
            }
            if (callback(event) === false) {
                event.preventDefault();
            }
        };
        resolvedTarget.addEventListener(domEventName, handler, options);
        return () => resolvedTarget.removeEventListener(domEventName, handler, options);
    }

    private resolveEventTarget(target: 'window' | 'document' | 'body' | EventTarget): EventTarget {
        if (target === 'window') return window;
        if (target === 'document') return this.doc;
        if (target === 'body') return this.doc.body;
        return target;
    }
}

@Injectable()
class JsdomRendererFactory implements RendererFactory2 {
    private readonly shared: JsdomRenderer;

    public constructor(@Inject(DOCUMENT) doc: Document) {
        this.shared = new JsdomRenderer(doc);
    }

    public createRenderer(): Renderer2 {
        return this.shared;
    }
}

@Injectable()
class JsdomTestComponentRenderer extends TestComponentRenderer {
    public constructor(@Inject(DOCUMENT) private readonly doc: Document) {
        super();
    }

    public override insertRootElement(rootElId: string, tagName = 'div'): void {
        this.removeAllRootElements();
        const root = this.doc.createElement(tagName);
        root.setAttribute('id', rootElId);
        this.doc.body.appendChild(root);
    }

    public override removeAllRootElements(): void {
        for (const el of Array.from(this.doc.querySelectorAll('[id^="root"]'))) {
            el.remove();
        }
    }
}

@NgModule({
    imports: [ApplicationModule, CommonModule],
    exports: [ApplicationModule, CommonModule],
    providers: [
        { provide: ɵINJECTOR_SCOPE, useValue: 'root' },
        { provide: PLATFORM_ID, useValue: 'browser' },
        {
            provide: DOCUMENT,
            useFactory: () => {
                ɵsetDocument(document);
                return document;
            },
        },
        { provide: ErrorHandler, useClass: ErrorHandler },
        { provide: RendererFactory2, useClass: JsdomRendererFactory },
        { provide: TestComponentRenderer, useClass: JsdomTestComponentRenderer },
    ],
})
class JsdomTestingModule {}

const READ_FAILED_SECTIONS = [
    'Needs someone',
    'People added',
    'Organization types',
    'Worth a look',
] as const;

const HEADLINE_TILE_LABELS = ['People', 'Organizations', 'Relationships', 'Gaps'] as const;

async function flushAsync(): Promise<void> {
    for (let i = 0; i < 6; i++) {
        await Promise.resolve();
    }
}

function emptySummary(overrides: Partial<DirectoryDashboardSummary> = {}): DirectoryDashboardSummary {
    return {
        ActivePeopleCount: 0,
        TotalPeopleCount: 0,
        ActiveOrganizationCount: 0,
        TotalOrganizationCount: 0,
        RelationshipCount: 0,
        PeopleMissingEmail: 0,
        PeopleMissingOrganization: 0,
        OrganizationsMissingType: 0,
        OrganizationsMissingWebsite: 0,
        PeoplePerDay: [
            { Label: 'Mon', Value: 0, Current: false },
            { Label: 'Tue', Value: 0, Current: false },
            { Label: 'Wed', Value: 0, Current: false },
            { Label: 'Thu', Value: 0, Current: false },
            { Label: 'Fri', Value: 0, Current: false },
            { Label: 'Sat', Value: 0, Current: false },
            { Label: 'Sun', Value: 0, Current: true },
        ],
        PeoplePerDayReadFailed: false,
        OrganizationTypeMix: [],
        WorthALook: [],
        Queues: [],
        ...overrides,
    };
}

function sectionByHeading(root: HTMLElement, heading: string): HTMLElement {
    const sections = Array.from(root.querySelectorAll('section.mjc-card'));
    const match = sections.find((section) => section.querySelector('h2')?.textContent?.trim() === heading);
    if (!match) {
        throw new Error(`Expected section.mjc-card with heading "${heading}"`);
    }
    return match as HTMLElement;
}

function statTileByLabel(root: HTMLElement, label: string): HTMLElement {
    const tiles = Array.from(root.querySelectorAll('bizapps-stat-tile'));
    const match = tiles.find((tile) => tile.querySelector('.mj-metric-label')?.textContent?.trim() === label);
    if (!match) {
        throw new Error(`Expected bizapps-stat-tile with label "${label}"`);
    }
    return match as HTMLElement;
}

function expectFailedReadDom(root: HTMLElement): void {
    // 1. Stat row binds [Error]="Headline.Error" and surfaces the readable error message.
    const rowError = root.querySelector('bizapps-stat-row .bizapps-stat-row__error');
    expect(rowError).not.toBeNull();
    expect(rowError?.getAttribute('role')).toBe('status');
    expect(rowError?.querySelector('.bizapps-stat-row__error-text')?.textContent?.trim()).toBe(
        DIRECTORY_HEADLINE_UNREADABLE,
    );

    // 2. Every headline stat tile renders an em dash, never a false zero, and drops footnotes/warn tone.
    for (const label of HEADLINE_TILE_LABELS) {
        const tile = statTileByLabel(root, label);
        expect(tile.querySelector('.mj-metric-value')?.textContent?.trim()).toBe('—');
    }
    expect(statTileByLabel(root, 'People').querySelector('.bizapps-stat__detail')).toBeNull();
    expect(statTileByLabel(root, 'Organizations').querySelector('.bizapps-stat__detail')).toBeNull();
    expect(statTileByLabel(root, 'Gaps').querySelector('.bizapps-stat--warn')).toBeNull();

    // 3. All four summary-fed sections honor @if (Headline.ReadFailed) and show warning "Could not be read".
    for (const heading of READ_FAILED_SECTIONS) {
        const section = sectionByHeading(root, heading);
        const emptyState = section.querySelector('mj-empty-state');
        expect(emptyState, `Section "${heading}" should render <mj-empty-state>`).not.toBeNull();
        expect(
            emptyState?.classList.contains('mj-empty-state--warning'),
            `Section "${heading}" should render warning empty state`,
        ).toBe(true);
        expect(emptyState?.querySelector('.mj-empty-state__title')?.textContent?.trim()).toBe(
            'Could not be read',
        );
        expect(section.querySelector('.fa-circle-check')).toBeNull();
    }

    // 4. No misleading empty/green-check copy leaked into any of the four sections.
    expect(root.textContent).not.toContain('Nothing is waiting');
    expect(root.textContent).not.toContain('Nothing is asking for attention');
    expect(sectionByHeading(root, 'People added').querySelector('.mjc-bars')).toBeNull();
    expect(sectionByHeading(root, 'Organization types').textContent).not.toContain('No organizations yet.');

    const couldNotBeReadStates = Array.from(root.querySelectorAll('mj-empty-state .mj-empty-state__title')).filter(
        (el) => el.textContent?.trim() === 'Could not be read',
    );
    expect(couldNotBeReadStates).toHaveLength(4);
}

describe('CommonDashboardPageComponent failed-read template bindings (#304)', () => {
    let activeFixture: ComponentFixture<CommonDashboardPageComponent> | null = null;

    beforeAll(() => {
        TestBed.resetTestEnvironment();
        TestBed.initTestEnvironment(JsdomTestingModule, platformCore());
    });

    afterAll(() => {
        TestBed.resetTestEnvironment();
    });

    beforeEach(() => {
        H.loadSummary.mockReset();
        H.loadLatestViews.mockReset();
        H.logError.mockReset();
        H.openNavItemByName.mockReset();
        H.openEntityRecord.mockReset();
        H.openNewEntityRecord.mockReset();

        H.loadLatestViews.mockResolvedValue({
            people: { entity: null, view: null },
            relationships: { entity: null, view: null },
        });
    });

    afterEach(() => {
        activeFixture?.destroy();
        activeFixture = null;
        TestBed.resetTestingModule();
    });

    async function renderDashboard(): Promise<{
        root: HTMLElement;
        component: CommonDashboardPageComponent;
    }> {
        TestBed.configureTestingModule({
            imports: [CommonDashboardPageComponent],
            providers: [provideZonelessChangeDetection()],
        }).overrideComponent(CommonDashboardPageComponent, {
            remove: { imports: [EntityViewerModule] },
            add: { imports: [StubEntityViewerComponent] },
        });

        const fixture = TestBed.createComponent(CommonDashboardPageComponent);
        activeFixture = fixture;
        // Triggers ngOnInit; subsequent updates must come from the component's own OnPush render().
        fixture.detectChanges();
        await flushAsync();

        return {
            root: fixture.nativeElement as HTMLElement,
            component: fixture.componentInstance,
        };
    }

    it('renders the stat-row error, four em dashes, and four "Could not be read" states when LoadDirectoryDashboardSummary returns null', async () => {
        H.loadSummary.mockResolvedValue(null);

        const { root } = await renderDashboard();

        expectFailedReadDom(root);
    });

    it('renders the same failed-read stat-row error and four "Could not be read" states when LoadDirectoryDashboardSummary rejects', async () => {
        H.loadSummary.mockRejectedValue(new Error('gateway timeout'));

        const { root } = await renderDashboard();

        expect(H.logError).toHaveBeenCalledWith(expect.stringContaining('gateway timeout'));
        expectFailedReadDom(root);
    });

    it('renders real zeros and normal empty states (no row error, no "Could not be read") for a genuinely empty directory', async () => {
        H.loadSummary.mockResolvedValue(emptySummary());

        const { root } = await renderDashboard();

        expect(root.querySelector('bizapps-stat-row .bizapps-stat-row__error')).toBeNull();

        for (const label of HEADLINE_TILE_LABELS) {
            expect(statTileByLabel(root, label).querySelector('.mj-metric-value')?.textContent?.trim()).toBe('0');
        }
        expect(root.textContent).not.toContain('Could not be read');

        const needsSomeone = sectionByHeading(root, 'Needs someone');
        expect(needsSomeone.querySelector('mj-empty-state .mj-empty-state__title')?.textContent?.trim()).toBe(
            'Nothing is waiting',
        );
        expect(needsSomeone.querySelector('.fa-circle-check')).not.toBeNull();

        const peopleAdded = sectionByHeading(root, 'People added');
        expect(peopleAdded.querySelector('mj-empty-state')).toBeNull();
        expect(peopleAdded.querySelectorAll('.mjc-bars__col')).toHaveLength(7);

        const orgTypes = sectionByHeading(root, 'Organization types');
        expect(orgTypes.querySelector('mj-empty-state')).toBeNull();
        expect(orgTypes.textContent).toContain('No organizations yet.');

        const worthALook = sectionByHeading(root, 'Worth a look');
        expect(worthALook.querySelector('mj-empty-state .mj-empty-state__title')?.textContent?.trim()).toBe(
            'Nothing is asking for attention',
        );
        expect(worthALook.querySelector('.fa-circle-check')).not.toBeNull();
    });

    it('shows "Could not be read" only in People added when only the per-day query fails', async () => {
        H.loadSummary.mockResolvedValue(
            emptySummary({
                ActivePeopleCount: 42,
                TotalPeopleCount: 45,
                ActiveOrganizationCount: 12,
                TotalOrganizationCount: 12,
                RelationshipCount: 19,
                PeoplePerDay: [],
                PeoplePerDayReadFailed: true,
                OrganizationTypeMix: [{ Label: 'Customer', Value: 12 }],
            }),
        );

        const { root } = await renderDashboard();

        expect(root.querySelector('bizapps-stat-row .bizapps-stat-row__error')).toBeNull();
        expect(statTileByLabel(root, 'People').querySelector('.mj-metric-value')?.textContent?.trim()).toBe('42');
        expect(statTileByLabel(root, 'People').querySelector('.bizapps-stat__detail')?.textContent?.trim()).toBe(
            '45 total, including inactive',
        );

        const peopleAdded = sectionByHeading(root, 'People added');
        expect(peopleAdded.querySelector('mj-empty-state .mj-empty-state__title')?.textContent?.trim()).toBe(
            'Could not be read',
        );
        expect(peopleAdded.querySelector('.mjc-bars')).toBeNull();

        // The other three sections stay healthy.
        expect(sectionByHeading(root, 'Needs someone').querySelector('.mj-empty-state__title')?.textContent?.trim()).toBe(
            'Nothing is waiting',
        );
        expect(sectionByHeading(root, 'Organization types').querySelectorAll('.mjc-mix')).toHaveLength(1);
        expect(sectionByHeading(root, 'Worth a look').querySelector('.mj-empty-state__title')?.textContent?.trim()).toBe(
            'Nothing is asking for attention',
        );
    });

    it('renders populated directory counts, queues, bars, org mix, and alerts without any failed-read banner', async () => {
        H.loadSummary.mockResolvedValue(
            emptySummary({
                ActivePeopleCount: 120,
                TotalPeopleCount: 145,
                ActiveOrganizationCount: 30,
                TotalOrganizationCount: 41,
                RelationshipCount: 88,
                Queues: [
                    {
                        Label: 'People without email',
                        Note: 'Hard to reach',
                        Count: 5,
                        Icon: 'fa-solid fa-envelope',
                        Tone: 'warning',
                        PageId: 'people',
                    },
                    {
                        Label: 'Organizations without a type',
                        Count: 2,
                        Icon: 'fa-solid fa-tags',
                        Tone: 'warning',
                        PageId: 'organizations',
                    },
                ],
                OrganizationTypeMix: [
                    { Label: 'Customer', Value: 18 },
                    { Label: 'Partner', Value: 12 },
                ],
                WorthALook: [
                    {
                        Kind: 'person',
                        RecordID: '00000000-0000-0000-0000-000000000001',
                        Tone: 'warning',
                        Icon: 'fa-solid fa-envelope',
                        Headline: 'Ada Lovelace has no email.',
                        Detail: 'Active at Analytical Corp.',
                    },
                ],
            }),
        );

        const { root } = await renderDashboard();

        expect(root.querySelector('bizapps-stat-row .bizapps-stat-row__error')).toBeNull();
        expect(root.textContent).not.toContain('Could not be read');

        expect(statTileByLabel(root, 'People').querySelector('.mj-metric-value')?.textContent?.trim()).toBe('120');
        expect(statTileByLabel(root, 'People').querySelector('.bizapps-stat__detail')?.textContent?.trim()).toBe(
            '145 total, including inactive',
        );
        expect(statTileByLabel(root, 'Organizations').querySelector('.mj-metric-value')?.textContent?.trim()).toBe('30');
        expect(statTileByLabel(root, 'Organizations').querySelector('.bizapps-stat__detail')?.textContent?.trim()).toBe(
            '41 total, including inactive',
        );
        expect(statTileByLabel(root, 'Relationships').querySelector('.mj-metric-value')?.textContent?.trim()).toBe('88');
        expect(statTileByLabel(root, 'Gaps').querySelector('.mj-metric-value')?.textContent?.trim()).toBe('7');
        expect(statTileByLabel(root, 'Gaps').querySelector('.bizapps-stat--warn')).not.toBeNull();

        expect(sectionByHeading(root, 'Needs someone').querySelectorAll('button.mjc-queue')).toHaveLength(2);
        expect(sectionByHeading(root, 'People added').querySelectorAll('.mjc-bars__col')).toHaveLength(7);
        expect(sectionByHeading(root, 'Organization types').querySelectorAll('.mjc-mix')).toHaveLength(2);
        expect(sectionByHeading(root, 'Worth a look').querySelectorAll('mj-alert')).toHaveLength(1);
    });

    it('shows counting placeholders while the summary is in flight, then switches to failed-read UI when it resolves null', async () => {
        const deferred: { resolve?: (value: DirectoryDashboardSummary | null) => void } = {};
        H.loadSummary.mockImplementation(
            () =>
                new Promise<DirectoryDashboardSummary | null>((resolve) => {
                    deferred.resolve = resolve;
                }),
        );

        const { root } = await renderDashboard();

        // Views resolved, summary still pending.
        expect(root.textContent).toContain('Counting the directory…');
        expect(sectionByHeading(root, 'Worth a look').textContent).toContain('Counting…');
        expect(root.querySelector('bizapps-stat-row')).toBeNull();

        deferred.resolve?.(null);
        await flushAsync();

        expect(root.textContent).not.toContain('Counting the directory…');
        expectFailedReadDom(root);
    });
});
