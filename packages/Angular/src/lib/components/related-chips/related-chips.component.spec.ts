import '@angular/compiler';
import { ChangeDetectorRef, Injector, runInInjectionContext } from '@angular/core';
import { readFileSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import type { IMetadataProvider } from '@memberjunction/core';
import type { FormNavigationEvent } from '@memberjunction/ng-base-forms';
import { ComputeBadgeProps, ComputeSurfaceProps } from '@memberjunction/ui-primitives-core/core';
import {
    MJBadgeComponent,
    MJBadgeIconDirective,
    MJIconComponent,
    MJSurfaceComponent,
} from '@memberjunction/ui-primitives-core/angular';

const H = vi.hoisted(() => ({
    runViews: vi.fn(),
    fromMetadataProvider: vi.fn(),
    entities: [
        {
            Name: 'MJ_BizApps_Sales: Deals',
            BaseTableDisplayName: 'Deal',
            NameField: { Name: 'DealName' },
            PrimaryKeys: [{ Name: 'ID' }],
        },
        {
            Name: 'MJ_BizApps_Orders: Order Headers',
            BaseTableDisplayName: 'Order Header',
            NameField: { Name: 'OrderNumber' },
            PrimaryKeys: [{ Name: 'OrderKey' }],
        },
    ],
}));

vi.mock('@memberjunction/core', async (importOriginal) => {
    const actual = await importOriginal<object>();
    class MockMetadata {
        public static Provider = {
            Entities: H.entities,
        };
    }
    return {
        ...actual,
        Metadata: MockMetadata,
        RunView: {
            FromMetadataProvider: (provider: IMetadataProvider) => {
                H.fromMetadataProvider(provider);
                return {
                    RunViews: H.runViews,
                };
            },
        },
    };
});

vi.mock('@memberjunction/ng-base-forms', () => ({ BaseFormsModule: class {} }));

import { RelatedChipsComponent } from './related-chips.component';
import type { ResolvedRelatedChip } from './related-links';

const HERE = dirname(fileURLToPath(import.meta.url));
const COMPONENT_PATH = resolve(HERE, 'related-chips.component.ts');

interface AngularComponentMetadata {
    selectors?: string[][];
    standalone?: boolean;
    dependencies?: Array<object> | (() => Array<object>);
}

interface ComponentWithAngularDef {
    ɵcmp?: AngularComponentMetadata;
}

function resolveComponentDependencies(cmp: AngularComponentMetadata | undefined): Array<object> {
    if (!cmp?.dependencies) {
        return [];
    }
    return typeof cmp.dependencies === 'function' ? cmp.dependencies() : cmp.dependencies;
}

function createComponent(): {
    component: RelatedChipsComponent;
    detectChanges: ReturnType<typeof vi.fn>;
} {
    const detectChanges = vi.fn();
    const injector = Injector.create({
        providers: [
            {
                provide: ChangeDetectorRef,
                useValue: {
                    detectChanges,
                    markForCheck: vi.fn(),
                    detach: vi.fn(),
                    reattach: vi.fn(),
                    checkNoChanges: vi.fn(),
                },
            },
        ],
    });
    const component = runInInjectionContext(injector, () => new RelatedChipsComponent());
    return { component, detectChanges };
}

async function flushMicrotasks(): Promise<void> {
    await new Promise<void>((resolve) => setTimeout(resolve, 0));
}

type MockRunViewsBatchResult = Array<{
    Success: boolean;
    Results?: Array<Record<string, string>>;
}>;

interface DeferredBatch {
    promise: Promise<MockRunViewsBatchResult>;
    resolve: (value: MockRunViewsBatchResult) => void;
    reject: (reason: Error) => void;
}

function createDeferredBatch(): DeferredBatch {
    let resolve!: (value: MockRunViewsBatchResult) => void;
    let reject!: (reason: Error) => void;
    const promise = new Promise<MockRunViewsBatchResult>((res, rej) => {
        resolve = res;
        reject = rej;
    });
    return { promise, resolve, reject };
}

function createMockProvider(): IMetadataProvider {
    return { Entities: H.entities } as Partial<IMetadataProvider> as IMetadataProvider;
}

describe('RelatedChipsComponent (MJ UI Primitives migration)', () => {
    beforeEach(() => {
        H.runViews.mockReset();
        H.fromMetadataProvider.mockReset();
    });

    it('clears previous Chips immediately and resolves Links in batched RunViews with ResultType simple', async () => {
        H.runViews.mockResolvedValueOnce([
            { Success: true, Results: [{ ID: 'D1', DealName: 'Acme Renewal' }] },
            { Success: true, Results: [{ OrderKey: 'O1', OrderNumber: 'ORD-100' }] },
        ]);

        const { component, detectChanges } = createComponent();
        component.Chips = [
            {
                Key: 'stale',
                Label: 'Old',
                Name: 'Old Deal',
                Icon: null,
                EntityName: 'MJ_BizApps_Sales: Deals',
                PrimaryKeyField: 'ID',
                RecordID: 'OLD',
                AriaLabel: 'Open Old Deal',
            },
        ];

        component.Links = [
            {
                Key: 'deal',
                EntityName: 'MJ_BizApps_Sales: Deals',
                RecordID: 'D1',
                Label: 'Deal',
                Icon: 'fa-solid fa-handshake',
            },
            {
                Key: 'order',
                EntityName: 'MJ_BizApps_Orders: Order Headers',
                RecordID: 'O1',
                Label: 'Order',
                Icon: 'activity',
            },
        ];

        expect(component.Chips).toEqual([]);

        await flushMicrotasks();

        expect(H.runViews).toHaveBeenCalledTimes(1);
        expect(component.Chips).toHaveLength(2);
        expect(component.Chips[0].Name).toBe('Acme Renewal');
        expect(component.Chips[1].Name).toBe('ORD-100');
        expect(detectChanges).toHaveBeenCalledTimes(1);
    });

    it('discards stale in-flight resolution when Links changes or component is destroyed', async () => {
        let resolveFirst: ((val: Array<{ Success: boolean; Results: Array<Record<string, string>> }>) => void) | null = null;
        H.runViews.mockImplementationOnce(
            () =>
                new Promise((res) => {
                    resolveFirst = res;
                }),
        );
        H.runViews.mockResolvedValueOnce([
            { Success: true, Results: [{ OrderKey: 'O2', OrderNumber: 'ORD-200' }] },
        ]);

        const { component, detectChanges } = createComponent();
        component.Links = [
            { Key: 'deal', EntityName: 'MJ_BizApps_Sales: Deals', RecordID: 'D1', Label: 'Deal' },
        ];
        await Promise.resolve();

        component.Links = [
            { Key: 'order', EntityName: 'MJ_BizApps_Orders: Order Headers', RecordID: 'O2', Label: 'Order' },
        ];
        await flushMicrotasks();

        resolveFirst?.([{ Success: true, Results: [{ ID: 'D1', DealName: 'Stale Deal' }] }]);
        await flushMicrotasks();

        expect(component.Chips).toHaveLength(1);
        expect(component.Chips[0].Key).toBe('order');
        expect(detectChanges).toHaveBeenCalledTimes(1);

        component.ngOnDestroy();
        H.runViews.mockResolvedValueOnce([
            { Success: true, Results: [{ ID: 'D9', DealName: 'After Destroy' }] },
        ]);
        component.Links = [
            { Key: 'deal', EntityName: 'MJ_BizApps_Sales: Deals', RecordID: 'D9', Label: 'Deal' },
        ];
        await flushMicrotasks();
        expect(detectChanges).toHaveBeenCalledTimes(1);
    });

    it('uses explicit Provider when supplied and falls back to ambient Metadata.Provider when null', () => {
        const { component } = createComponent();
        const customProvider = { Entities: [] } as Partial<IMetadataProvider> as IMetadataProvider;
        expect(component.Provider).toBeNull();
        expect(component.ProviderToUse).toBeDefined();

        component.Provider = customProvider;
        expect(component.ProviderToUse).toBe(customProvider);

        component.Provider = undefined;
        expect(component.Provider).toBeNull();
    });

    it('classifies Font Awesome vs MJ primitive icons and emits FormNavigationEvent on Open', () => {
        const { component } = createComponent();
        expect(component.IsFaIcon('fa-solid fa-handshake')).toBe(true);
        expect(component.IsFaIcon('user')).toBe(false);
        expect(component.IsFaIcon('')).toBe(false);
        expect(component.IsFaIcon(null)).toBe(false);

        const emitted: FormNavigationEvent[] = [];
        component.Navigate.subscribe((ev) => emitted.push(ev));

        const chip: ResolvedRelatedChip = {
            Key: 'order',
            Label: 'Order',
            Name: 'ORD-100',
            Icon: 'activity',
            EntityName: 'MJ_BizApps_Orders: Order Headers',
            PrimaryKeyField: 'OrderKey',
            RecordID: 'O1',
            AriaLabel: 'Open Order ORD-100',
        };

        let prevented = false;
        const mouseEvent = {
            ctrlKey: true,
            metaKey: false,
            preventDefault: () => {
                prevented = true;
            },
        } as MouseEvent;

        component.Open(chip, mouseEvent);
        expect(prevented).toBe(true);
        expect(emitted).toHaveLength(1);
        expect(emitted[0].OpenInNewTab).toBe(true);
        expect(emitted[0].EntityName).toBe('MJ_BizApps_Orders: Order Headers');
    });

    it('reports CanNavigate false and gates rendering when Navigate is unbound (#318)', () => {
        const { component } = createComponent();
        expect(component.CanNavigate).toBe(false);

        const chip: ResolvedRelatedChip = {
            Key: 'order',
            Label: 'Order',
            Name: 'ORD-100',
            Icon: 'activity',
            EntityName: 'MJ_BizApps_Orders: Order Headers',
            PrimaryKeyField: 'OrderKey',
            RecordID: 'O1',
            AriaLabel: 'Open Order ORD-100',
        };
        let prevented = false;
        const mouseEvent = {
            ctrlKey: false,
            metaKey: false,
            preventDefault: () => {
                prevented = true;
            },
        } as MouseEvent;

        component.Open(chip, mouseEvent);
        expect(prevented).toBe(false);

        const sub = component.Navigate.subscribe(() => undefined);
        expect(component.CanNavigate).toBe(true);
        sub.unsubscribe();
        expect(component.CanNavigate).toBe(false);

        const source = readFileSync(COMPONENT_PATH, 'utf8');
        expect(source).toContain('@if (Chips.length > 0 && CanNavigate)');
    });

    it('composes MJSurfaceComponent, MJBadgeComponent, MJBadgeIconDirective, and MJIconComponent', () => {
        const cmp = (RelatedChipsComponent as ComponentWithAngularDef).ɵcmp;
        expect(cmp).toBeDefined();
        expect(cmp?.standalone).toBe(true);
        expect(cmp?.selectors).toEqual([['bizapps-related-chips']]);
        const deps = resolveComponentDependencies(cmp);
        expect(deps).toContain(MJSurfaceComponent);
        expect(deps).toContain(MJBadgeComponent);
        expect(deps).toContain(MJBadgeIconDirective);
        expect(deps).toContain(MJIconComponent);

        const surfaceProps = ComputeSurfaceProps({ Level: 'sunken', Padding: 'none', Radius: 'none' });
        expect(surfaceProps.IsSunken).toBe(true);
        const badgeProps = ComputeBadgeProps({ Tone: 'neutral', Variant: 'outline', Size: 'sm', Pill: true });
        expect(badgeProps.IsPill).toBe(true);
        expect(badgeProps.SafeVariant).toBe('outline');
    });

    it('enforces strict zero-any, zero-unknown, semantic tokens, and no forbidden patterns', () => {
        const source = readFileSync(COMPONENT_PATH, 'utf8');
        const stripped = source.replace(/\/\*[\s\S]*?\*\//g, '').replace(/\/\/.*$/gm, '');
        expect(stripped).toContain('<mj-surface');
        expect(stripped).toContain('<mj-badge');
        expect(stripped).toContain('<mj-icon');
        expect(stripped).toContain('mjRecordLink');
        expect(stripped).toContain('ChangeDetectionStrategy.OnPush');
        expect(stripped).not.toMatch(/:\s*any\b|\bas\s+any\b|<any>/);
        expect(stripped).not.toMatch(/:\s*unknown\b|\bas\s+unknown\b|<unknown>/);
        expect(stripped).not.toMatch(/\.(Get|Set)\s*\(/);
        expect(stripped).not.toContain(['local', 'Storage'].join(''));
        expect(stripped).not.toContain(['session', 'Storage'].join(''));
        expect(stripped).not.toMatch(/#[0-9a-fA-F]{3,8}\b|\brgba?\s*\(|\bhsla?\s*\(/);
    });
});

describe('RelatedChipsComponent stale-read guard and clear-before-reread (#303)', () => {
    const dealLinkA = {
        Key: 'deal',
        EntityName: 'MJ_BizApps_Sales: Deals',
        RecordID: 'D1',
        Label: 'Deal',
    };
    const orderLinkB = {
        Key: 'order',
        EntityName: 'MJ_BizApps_Orders: Order Headers',
        RecordID: 'O2',
        Label: 'Order',
    };

    beforeEach(() => {
        H.runViews.mockReset();
        H.fromMetadataProvider.mockReset();
    });

    it('clears record A chips immediately on a reused form while record B is still reading', async () => {
        H.runViews.mockResolvedValueOnce([
            { Success: true, Results: [{ ID: 'D1', DealName: 'Record A Deal' }] },
        ]);
        const recordBRead = createDeferredBatch();
        H.runViews.mockImplementationOnce(() => recordBRead.promise);

        const { component, detectChanges } = createComponent();
        component.Links = [dealLinkA];
        await flushMicrotasks();

        expect(component.Chips).toHaveLength(1);
        expect(component.Chips[0].Name).toBe('Record A Deal');
        expect(detectChanges).toHaveBeenCalledTimes(1);

        component.Links = [orderLinkB];
        expect(component.Chips).toEqual([]);

        await Promise.resolve();
        expect(H.runViews).toHaveBeenCalledTimes(2);
        expect(component.Chips).toEqual([]);

        recordBRead.resolve([{ Success: true, Results: [{ OrderKey: 'O2', OrderNumber: 'ORD-200' }] }]);
        await flushMicrotasks();

        expect(component.Chips).toHaveLength(1);
        expect(component.Chips[0].Key).toBe('order');
        expect(component.Chips[0].Name).toBe('ORD-200');
        expect(detectChanges).toHaveBeenCalledTimes(2);
    });

    it('clears resolved chips when Links becomes empty or null without issuing another read', async () => {
        H.runViews.mockResolvedValueOnce([
            { Success: true, Results: [{ ID: 'D1', DealName: 'Record A Deal' }] },
        ]);
        H.runViews.mockResolvedValueOnce([
            { Success: true, Results: [{ ID: 'D1', DealName: 'Record A Deal Again' }] },
        ]);

        const { component } = createComponent();
        component.Links = [dealLinkA];
        await flushMicrotasks();
        expect(component.Chips).toHaveLength(1);
        expect(H.runViews).toHaveBeenCalledTimes(1);

        component.Links = [];
        expect(component.Chips).toEqual([]);
        await flushMicrotasks();
        expect(component.Chips).toEqual([]);
        expect(H.runViews).toHaveBeenCalledTimes(1);

        component.Links = [dealLinkA];
        await flushMicrotasks();
        expect(component.Chips).toHaveLength(1);
        expect(H.runViews).toHaveBeenCalledTimes(2);

        component.Links = null;
        expect(component.Chips).toEqual([]);
        await flushMicrotasks();
        expect(component.Chips).toEqual([]);
        expect(H.runViews).toHaveBeenCalledTimes(2);
    });

    it('clears resolved chips immediately when Provider changes before the new provider read finishes', async () => {
        H.runViews.mockResolvedValueOnce([
            { Success: true, Results: [{ ID: 'D1', DealName: 'Ambient Deal' }] },
        ]);
        const secondProviderRead = createDeferredBatch();
        H.runViews.mockImplementationOnce(() => secondProviderRead.promise);

        const { component, detectChanges } = createComponent();
        component.Links = [dealLinkA];
        await flushMicrotasks();
        expect(component.Chips[0].Name).toBe('Ambient Deal');

        const customProvider = createMockProvider();
        component.Provider = customProvider;
        expect(component.Chips).toEqual([]);

        await Promise.resolve();
        expect(H.fromMetadataProvider).toHaveBeenLastCalledWith(customProvider);
        expect(component.Chips).toEqual([]);

        secondProviderRead.resolve([
            { Success: true, Results: [{ ID: 'D1', DealName: 'Custom Provider Deal' }] },
        ]);
        await flushMicrotasks();

        expect(component.Chips).toHaveLength(1);
        expect(component.Chips[0].Name).toBe('Custom Provider Deal');
        expect(detectChanges).toHaveBeenCalledTimes(2);
    });

    it('coalesces rapid same-turn Links updates into a single RunViews call for the latest links', async () => {
        H.runViews.mockResolvedValueOnce([
            { Success: true, Results: [{ OrderKey: 'O2', OrderNumber: 'ORD-200' }] },
        ]);

        const { component, detectChanges } = createComponent();
        component.Links = [dealLinkA];
        component.Links = [orderLinkB];

        await flushMicrotasks();

        expect(H.runViews).toHaveBeenCalledTimes(1);
        expect(H.runViews).toHaveBeenCalledWith([
            expect.objectContaining({
                EntityName: 'MJ_BizApps_Orders: Order Headers',
                ResultType: 'simple',
            }),
        ]);
        expect(component.Chips).toHaveLength(1);
        expect(component.Chips[0].Key).toBe('order');
        expect(component.Chips[0].Name).toBe('ORD-200');
        expect(detectChanges).toHaveBeenCalledTimes(1);
    });

    it('coalesces same-turn Links and Provider bindings into one read against the bound Provider', async () => {
        H.runViews.mockResolvedValueOnce([
            { Success: true, Results: [{ ID: 'D1', DealName: 'Bound Provider Deal' }] },
        ]);

        const { component, detectChanges } = createComponent();
        const customProvider = createMockProvider();
        component.Links = [dealLinkA];
        component.Provider = customProvider;

        await flushMicrotasks();

        expect(H.fromMetadataProvider).toHaveBeenCalledTimes(1);
        expect(H.fromMetadataProvider).toHaveBeenCalledWith(customProvider);
        expect(H.runViews).toHaveBeenCalledTimes(1);
        expect(component.Chips).toHaveLength(1);
        expect(component.Chips[0].Name).toBe('Bound Provider Deal');
        expect(detectChanges).toHaveBeenCalledTimes(1);
    });

    it('skips RunViews when destroyed before a scheduled resolve runs or when Links is set after destroy', async () => {
        H.runViews.mockResolvedValue([
            { Success: true, Results: [{ ID: 'D1', DealName: 'Should Never Load' }] },
        ]);

        const { component, detectChanges } = createComponent();
        component.Links = [dealLinkA];
        component.ngOnDestroy();
        await flushMicrotasks();

        expect(H.runViews).not.toHaveBeenCalled();
        expect(component.Chips).toEqual([]);
        expect(detectChanges).not.toHaveBeenCalled();

        component.Links = [orderLinkB];
        await flushMicrotasks();

        expect(H.runViews).not.toHaveBeenCalled();
        expect(component.Chips).toEqual([]);
        expect(detectChanges).not.toHaveBeenCalled();
    });

    it('discards a superseded in-flight read when Links switches to another record and finishes out of order', async () => {
        const readA = createDeferredBatch();
        const readB = createDeferredBatch();
        H.runViews.mockImplementationOnce(() => readA.promise);
        H.runViews.mockImplementationOnce(() => readB.promise);

        const { component, detectChanges } = createComponent();
        component.Links = [dealLinkA];
        await Promise.resolve();
        expect(H.runViews).toHaveBeenCalledTimes(1);

        component.Links = [orderLinkB];
        await Promise.resolve();
        expect(H.runViews).toHaveBeenCalledTimes(2);

        readB.resolve([{ Success: true, Results: [{ OrderKey: 'O2', OrderNumber: 'ORD-200' }] }]);
        await flushMicrotasks();
        expect(component.Chips.map((c) => c.Name)).toEqual(['ORD-200']);
        expect(detectChanges).toHaveBeenCalledTimes(1);

        readA.resolve([{ Success: true, Results: [{ ID: 'D1', DealName: 'Stale Record A Deal' }] }]);
        await flushMicrotasks();
        expect(component.Chips.map((c) => c.Name)).toEqual(['ORD-200']);
        expect(detectChanges).toHaveBeenCalledTimes(1);
    });

    it('discards a late in-flight read after Links is cleared to empty so stale chips never resurrect', async () => {
        const readA = createDeferredBatch();
        H.runViews.mockImplementationOnce(() => readA.promise);

        const { component, detectChanges } = createComponent();
        component.Links = [dealLinkA];
        await Promise.resolve();
        expect(H.runViews).toHaveBeenCalledTimes(1);

        component.Links = [];
        await flushMicrotasks();

        readA.resolve([{ Success: true, Results: [{ ID: 'D1', DealName: 'Stale Record A Deal' }] }]);
        await flushMicrotasks();

        expect(component.Chips).toEqual([]);
        expect(detectChanges).not.toHaveBeenCalled();
    });

    it('discards a superseded in-flight read when Provider changes mid-read', async () => {
        const provider1Read = createDeferredBatch();
        const provider2Read = createDeferredBatch();
        H.runViews.mockImplementationOnce(() => provider1Read.promise);
        H.runViews.mockImplementationOnce(() => provider2Read.promise);

        const { component, detectChanges } = createComponent();
        const provider1 = createMockProvider();
        const provider2 = createMockProvider();

        component.Links = [dealLinkA];
        component.Provider = provider1;
        await Promise.resolve();
        expect(H.runViews).toHaveBeenCalledTimes(1);

        component.Provider = provider2;
        await Promise.resolve();
        expect(H.runViews).toHaveBeenCalledTimes(2);

        provider2Read.resolve([{ Success: true, Results: [{ ID: 'D1', DealName: 'Provider 2 Deal' }] }]);
        await flushMicrotasks();
        expect(component.Chips.map((c) => c.Name)).toEqual(['Provider 2 Deal']);
        expect(detectChanges).toHaveBeenCalledTimes(1);

        provider1Read.resolve([{ Success: true, Results: [{ ID: 'D1', DealName: 'Provider 1 Stale Deal' }] }]);
        await flushMicrotasks();
        expect(component.Chips.map((c) => c.Name)).toEqual(['Provider 2 Deal']);
        expect(detectChanges).toHaveBeenCalledTimes(1);
    });

    it('discards an in-flight read that resolves after ngOnDestroy without calling detectChanges', async () => {
        const inFlight = createDeferredBatch();
        H.runViews.mockImplementationOnce(() => inFlight.promise);

        const { component, detectChanges } = createComponent();
        component.Links = [dealLinkA];
        await Promise.resolve();
        expect(H.runViews).toHaveBeenCalledTimes(1);

        component.ngOnDestroy();
        inFlight.resolve([{ Success: true, Results: [{ ID: 'D1', DealName: 'Resolved After Destroy' }] }]);
        await flushMicrotasks();

        expect(component.Chips).toEqual([]);
        expect(detectChanges).not.toHaveBeenCalled();
    });

    it('discards a rejected in-flight read after Links is cleared or ngOnDestroy so fallback chips are not published', async () => {
        const supersededRead = createDeferredBatch();
        H.runViews.mockImplementationOnce(() => supersededRead.promise);

        const { component: reused, detectChanges: reusedDetect } = createComponent();
        reused.Links = [dealLinkA];
        await Promise.resolve();
        expect(H.runViews).toHaveBeenCalledTimes(1);

        reused.Links = [];
        supersededRead.reject(new Error('network reset'));
        await flushMicrotasks();

        expect(reused.Chips).toEqual([]);
        expect(reusedDetect).not.toHaveBeenCalled();

        const destroyedRead = createDeferredBatch();
        H.runViews.mockImplementationOnce(() => destroyedRead.promise);

        const { component: closing, detectChanges: closingDetect } = createComponent();
        closing.Links = [dealLinkA];
        await Promise.resolve();
        expect(H.runViews).toHaveBeenCalledTimes(2);

        closing.ngOnDestroy();
        destroyedRead.reject(new Error('network reset'));
        await flushMicrotasks();

        expect(closing.Chips).toEqual([]);
        expect(closingDetect).not.toHaveBeenCalled();
    });
});
