import '@angular/compiler';
import { describe, expect, it, vi } from 'vitest';
import {
    EntityInfo,
    ProviderType,
    type IEntityDataProvider,
    type IMetadataProvider,
    type UserInfo,
} from '@memberjunction/core';
import {
    mjBizAppsCommonActivityEntity,
    mjBizAppsCommonActivitySchema,
} from '@mj-biz-apps/common-entities';
import { SaveQuickActivity } from '../lib/data/activity-artifact';

const USER_ID = '77777777-6666-5555-4444-333333333333';
const ACTIVITY_TYPE_NOTE_ID = '3569BFCA-CF4D-4F3A-ADE8-FE29F2F30A65';
const SAVED_ACTIVITY_ID = '99999999-8888-7777-6666-555555555551';

interface ZodFieldLike {
    description?: string;
    isNullable: () => boolean;
}

/**
 * Builds a real MJ `EntityInfo` for `MJ_BizApps_Common: Activities` directly from the
 * CodeGen-generated `mjBizAppsCommonActivitySchema` (`@mj-biz-apps/common-entities`).
 *
 * Every field's `AllowsNull`, `DisplayName`, SQL type, default value, and value-list
 * entries come from the generated schema — nothing is hand-coded for `LoggedByUserID`.
 */
function buildActivityEntityInfoFromGeneratedSchema(): EntityInfo {
    const shape = mjBizAppsCommonActivitySchema.shape as Record<string, ZodFieldLike>;
    const fields = Object.entries(shape).map(([name, fieldSchema], idx) => {
        const desc = fieldSchema.description ?? '';
        const displayName = /\*\s*\*\s*Display Name:\s*([^\r\n]+)/.exec(desc)?.[1]?.trim() ?? name;
        const sqlFullType = /\*\s*\*\s*SQL Data Type:\s*([^\r\n]+)/.exec(desc)?.[1]?.trim() ?? 'nvarchar(MAX)';
        const defaultValue = /\*\s*\*\s*Default Value:\s*([^\r\n]+)/.exec(desc)?.[1]?.trim() ?? null;
        const valueListType = /\*\s*\*\s*Value List Type:\s*([^\r\n]+)/.exec(desc)?.[1]?.trim() ?? 'None';
        const baseType = sqlFullType.replace(/\(.*\)$/, '').trim();
        const lenMatch = /\((\d+)\)/.exec(sqlFullType);
        const maxLength = lenMatch ? Number(lenMatch[1]) : 0;

        const possibleValues: Array<{ Value: string; Code: string; Sequence: number }> = [];
        const pvBlock = /\*\s*\*\s*Possible Values([\s\S]*?)(?:\*\s*\*\s*Description:|$)/.exec(desc)?.[1];
        if (pvBlock) {
            let seq = 1;
            for (const m of pvBlock.matchAll(/^\s*\*\s+\*\s+([^\r\n]+)$/gm)) {
                const v = m[1].trim();
                possibleValues.push({ Value: v, Code: v, Sequence: seq++ });
            }
        }

        const isSystemTimestamp = name === '__mj_CreatedAt' || name === '__mj_UpdatedAt';

        return {
            ID: `F0000000-0000-4000-8000-${String(idx + 1).padStart(12, '0')}`,
            EntityID: 'E0000000-0000-4000-8000-000000000100',
            Name: name,
            DisplayName: displayName,
            Type: baseType,
            SQLFullType: sqlFullType,
            Length: maxLength,
            AllowsNull: fieldSchema.isNullable(),
            DefaultValue: defaultValue,
            IsPrimaryKey: name === 'ID',
            IsUnique: name === 'ID',
            ReadOnly: isSystemTimestamp,
            AllowUpdateAPI: !isSystemTimestamp,
            AutoIncrement: false,
            IsVirtual: false,
            ValueListType: valueListType,
            EntityFieldValues: possibleValues,
        };
    });

    const info = new EntityInfo({
        ID: 'E0000000-0000-4000-8000-000000000100',
        Name: 'MJ_BizApps_Common: Activities',
        BaseTable: 'Activity',
        BaseView: 'vwActivities',
        AllowCreateAPI: true,
        AllowUpdateAPI: true,
        AllowDeleteAPI: true,
        Fields: fields,
    });

    info.GetUserPermisions = () =>
        ({
            CanRead: true,
            CanCreate: true,
            CanUpdate: true,
            CanDelete: true,
        }) as ReturnType<EntityInfo['GetUserPermisions']>;

    return info;
}

function createRealValidationProvider(currentUser: UserInfo | undefined) {
    const entityInfo = buildActivityEntityInfoFromGeneratedSchema();
    const saveSpy = vi.fn(async (entity: mjBizAppsCommonActivityEntity) => {
        const saved = { ...entity.GetAll(), ID: SAVED_ACTIVITY_ID };
        return saved;
    });
    const getEntityObjectSpy = vi.fn(async (entityName: string, contextUser?: UserInfo) => {
        expect(entityName).toBe('MJ_BizApps_Common: Activities');
        const entity = new mjBizAppsCommonActivityEntity(entityInfo, dataProvider);
        entity.ContextCurrentUser = contextUser ?? currentUser;
        return entity;
    });

    const dataProvider = {
        ProviderType: ProviderType.Network,
        CurrentUser: currentUser,
        Save: saveSpy,
        Load: vi.fn(),
        Delete: vi.fn(),
        GetRecordChanges: vi.fn(async () => []),
        EntityByName: () => entityInfo,
        GetEntityObject: getEntityObjectSpy,
    } as unknown as IEntityDataProvider & IMetadataProvider;

    return { provider: dataProvider, entityInfo, saveSpy, getEntityObjectSpy };
}

describe('SaveQuickActivity — real BaseEntity.Validate() against generated Activity schema', () => {
    it('stamps LoggedByUserID from the active user and passes real BaseEntity.Validate() on Save()', async () => {
        const user = { ID: USER_ID, Name: 'Alex Rivera', Email: 'alex@example.com' } as UserInfo;
        const { provider, saveSpy } = createRealValidationProvider(user);

        const result = await SaveQuickActivity(
            {
                ActivityTypeID: ACTIVITY_TYPE_NOTE_ID,
                Title: 'Quick discovery note',
                Description: 'Verified real client-side BaseEntity validation.',
                Direction: 'Internal',
            },
            provider,
        );

        expect(result.ErrorMessage).toBeUndefined();
        expect(result.Success).toBe(true);
        expect(result.Activity?.LoggedByUserID).toBe(USER_ID);
        expect(result.Activity?.Validate().Success).toBe(true);
        expect(saveSpy).toHaveBeenCalledTimes(1);
    });

    it('fails closed when no user is signed in without calling GetEntityObject or Save', async () => {
        const { provider, saveSpy, getEntityObjectSpy } = createRealValidationProvider(undefined);

        const result = await SaveQuickActivity(
            {
                ActivityTypeID: ACTIVITY_TYPE_NOTE_ID,
                Title: 'Unsigned quick note',
                Description: 'Should be refused before constructing the entity.',
                Direction: 'Internal',
            },
            provider,
        );

        expect(result.Success).toBe(false);
        expect(result.ErrorMessage).toBe('Sign in to log an activity.');
        expect(getEntityObjectSpy).not.toHaveBeenCalled();
        expect(saveSpy).not.toHaveBeenCalled();
    });

    it('fails closed when CurrentUser.ID is empty without calling GetEntityObject or Save', async () => {
        const blankUser = { ID: '', Name: 'Unknown', Email: '' } as UserInfo;
        const { provider, saveSpy, getEntityObjectSpy } = createRealValidationProvider(blankUser);

        const result = await SaveQuickActivity(
            {
                ActivityTypeID: ACTIVITY_TYPE_NOTE_ID,
                Title: 'Blank-ID quick note',
                Description: null,
                Direction: 'Internal',
            },
            provider,
        );

        expect(result.Success).toBe(false);
        expect(result.ErrorMessage).toBe('Sign in to log an activity.');
        expect(getEntityObjectSpy).not.toHaveBeenCalled();
        expect(saveSpy).not.toHaveBeenCalled();
    });
});
