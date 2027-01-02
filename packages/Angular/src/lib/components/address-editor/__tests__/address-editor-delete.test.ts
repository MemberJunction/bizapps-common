import '@angular/compiler';
import { ChangeDetectorRef, Injector, runInInjectionContext } from '@angular/core';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import type { mjBizAppsCommonAddressEntity, mjBizAppsCommonAddressLinkEntity } from '@mj-biz-apps/common-entities';

const H = vi.hoisted(() => ({
    getRecordDependencies: vi.fn(),
    createTransactionGroup: vi.fn(),
    runView: vi.fn(),
}));

vi.mock('@memberjunction/core', async (importOriginal) => {
    const actual = await importOriginal<object>();
    class MockMetadata {
        public EntityByName(): undefined {
            return undefined;
        }
        public GetRecordDependencies = H.getRecordDependencies;
        public CreateTransactionGroup = H.createTransactionGroup;
    }
    class MockRunView {
        public RunView = H.runView;
    }
    return {
        ...actual,
        Metadata: MockMetadata,
        RunView: MockRunView,
    };
});

vi.mock('@memberjunction/graphql-dataprovider', () => ({
    GraphQLDataProvider: { Instance: {} },
    GraphQLActionClient: class {},
}));

vi.mock('@memberjunction/actions-base', () => ({
    ActionParam: class {},
    ActionEngineBase: { Instance: { Actions: [], Config: vi.fn().mockResolvedValue(undefined) } },
}));

vi.mock('@mj-biz-apps/common-entities', () => ({
    CommonEngine: { Instance: { Config: vi.fn(), AddressTypes: [] } },
}));

import { AddressEditorComponent } from '../address-editor.component';

interface StubEntity {
    ID: string;
    PrimaryKey?: { KeyValuePairs: Array<{ FieldName: string; Value: string }> };
    TransactionGroup?: object;
    LatestResult?: { Success: boolean; CompleteMessage?: string };
    Delete: ReturnType<typeof vi.fn>;
}

function createComponent(): {
    component: AddressEditorComponent;
    detectChanges: ReturnType<typeof vi.fn>;
    dataChanged: ReturnType<typeof vi.fn>;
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
    const component = runInInjectionContext(injector, () => new AddressEditorComponent());
    const dataChanged = vi.fn();
    component.DataChanged.subscribe(dataChanged);
    return { component, detectChanges, dataChanged };
}

function makeItem(opts?: {
    linkDeleteResult?: boolean;
    linkMessage?: string;
    addressDeleteResult?: boolean;
    addressMessage?: string;
}): { Link: StubEntity; Address: StubEntity } {
    const Link: StubEntity = {
        ID: '11111111-1111-1111-1111-111111111111',
        LatestResult: {
            Success: opts?.linkDeleteResult ?? true,
            CompleteMessage: opts?.linkMessage,
        },
        Delete: vi.fn().mockResolvedValue(opts?.linkDeleteResult ?? true),
    };
    const Address: StubEntity = {
        ID: '22222222-2222-2222-2222-222222222222',
        PrimaryKey: { KeyValuePairs: [{ FieldName: 'ID', Value: '22222222-2222-2222-2222-222222222222' }] },
        LatestResult: {
            Success: opts?.addressDeleteResult ?? true,
            CompleteMessage: opts?.addressMessage,
        },
        Delete: vi.fn().mockResolvedValue(opts?.addressDeleteResult ?? true),
    };
    return { Link, Address };
}

describe('AddressEditorComponent.onDelete (#305)', () => {
    beforeEach(() => {
        H.getRecordDependencies.mockReset();
        H.createTransactionGroup.mockReset();
        H.runView.mockReset();
        H.runView.mockResolvedValue({ Success: true, Results: [] });
    });

    it('keeps the Address row when GetRecordDependencies throws and deletes only the link', async () => {
        const warnSpy = vi.spyOn(console, 'warn').mockImplementation(() => undefined);
        try {
            H.getRecordDependencies.mockRejectedValueOnce(new Error('no read-only connection'));
            const { component, dataChanged } = createComponent();
            const item = makeItem();
            component.AddressItems = [
                {
                    Link: item.Link as Partial<mjBizAppsCommonAddressLinkEntity> as mjBizAppsCommonAddressLinkEntity,
                    Address: item.Address as Partial<mjBizAppsCommonAddressEntity> as mjBizAppsCommonAddressEntity,
                },
            ];

            await component.onDelete(0);

            expect(item.Link.Delete).toHaveBeenCalledTimes(1);
            expect(item.Address.Delete).not.toHaveBeenCalled();
            expect(H.createTransactionGroup).not.toHaveBeenCalled();
            expect(component.ActionError).toBeNull();
            expect(component.Saving).toBe(false);
            expect(dataChanged).toHaveBeenCalledTimes(1);
        } finally {
            warnSpy.mockRestore();
        }
    });

    it('surfaces the refused-delete message and does not emit DataChanged when Link.Delete fails', async () => {
        H.getRecordDependencies.mockResolvedValueOnce([
            { EntityName: 'MJ_BizApps_Common: Address Links', PrimaryKey: { KeyValuePairs: [{ FieldName: 'ID', Value: '99999999-9999-9999-9999-999999999999' }] } },
        ]);
        const { component, dataChanged } = createComponent();
        const item = makeItem({ linkDeleteResult: false, linkMessage: 'Permission denied' });
        component.AddressItems = [
            {
                Link: item.Link as Partial<mjBizAppsCommonAddressLinkEntity> as mjBizAppsCommonAddressLinkEntity,
                Address: item.Address as Partial<mjBizAppsCommonAddressEntity> as mjBizAppsCommonAddressEntity,
            },
        ];

        await component.onDelete(0);

        expect(item.Link.Delete).toHaveBeenCalledTimes(1);
        expect(item.Address.Delete).not.toHaveBeenCalled();
        expect(component.ActionError).toBe('Could not remove the address: Permission denied');
        expect(component.Saving).toBe(false);
        expect(dataChanged).not.toHaveBeenCalled();
    });

    it('surfaces the transaction refusal reason and does not emit DataChanged when TransactionGroup.Submit fails', async () => {
        H.getRecordDependencies.mockResolvedValueOnce([]);
        const submit = vi.fn().mockResolvedValue(false);
        H.createTransactionGroup.mockResolvedValueOnce({ Submit: submit });

        const { component, dataChanged } = createComponent();
        const item = makeItem({
            linkDeleteResult: true,
            addressDeleteResult: true,
            addressMessage: 'FK_Order_ShippingAddress blocked delete',
        });
        item.Address.LatestResult = { Success: false, CompleteMessage: 'FK_Order_ShippingAddress blocked delete' };
        component.AddressItems = [
            {
                Link: item.Link as Partial<mjBizAppsCommonAddressLinkEntity> as mjBizAppsCommonAddressLinkEntity,
                Address: item.Address as Partial<mjBizAppsCommonAddressEntity> as mjBizAppsCommonAddressEntity,
            },
        ];

        await component.onDelete(0);

        expect(submit).toHaveBeenCalledTimes(1);
        expect(component.ActionError).toBe('Could not remove the address: FK_Order_ShippingAddress blocked delete');
        expect(component.Saving).toBe(false);
        expect(dataChanged).not.toHaveBeenCalled();
    });
});
