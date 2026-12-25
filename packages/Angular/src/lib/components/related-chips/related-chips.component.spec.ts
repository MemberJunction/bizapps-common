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
            FromMetadataProvider: () => ({
                RunViews: H.runViews,
            }),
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
    await Promise.resolve();
    await Promise.resolve();
    await Promise.resolve();
}

describe('RelatedChipsComponent (MJ UI Primitives migration)', () => {
    beforeEach(() => {
        H.runViews.mockReset();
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
