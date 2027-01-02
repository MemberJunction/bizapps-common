/**
 * Copyright (c) MemberJunction.com
 * SPDX-License-Identifier: BUSL-1.1
 */
import {
    BaseEntity,
    BaseEntityResult,
    type EntityInfo,
    type IMetadataProvider,
    type RecordDependency,
    type UserInfo,
} from '@memberjunction/core';
import { UUIDsEqual } from '@memberjunction/global';
import { MetadataOf } from './entity-guards.js';

/**
 * Records a refused delete on the entity's result history, so `LatestResult.CompleteMessage` (what
 * the GraphQL resolver hands the client) carries the reason, and returns false.
 */
export function RefuseDelete(entity: BaseEntity, message: string): boolean {
    const result = new BaseEntityResult();
    result.Success = false;
    result.Type = 'delete';
    result.Message = message;
    result.StartedAt = new Date();
    result.EndedAt = new Date();
    entity.RegisterResultHistoryEntry(result);
    return false;
}

/**
 * Application-level delete guard for soft-delete party entities (`People`, `Organizations`).
 *
 * Converting a party entity from hard delete to soft delete (`DeleteType = 'Soft'`) turns SQL
 * `DELETE` into `UPDATE ... SET __mj_DeletedAt = GETUTCDATE()`, so database FK constraints no
 * longer block deleting a party that still has active Orders, Deals, Relationships, ContactMethods,
 * or polymorphic links. This guard restores that protection generically through MJ metadata without
 * naming any consuming app:
 * - Standalone delete with remaining non-IS-A dependents is refused with a clear summary.
 * - `MergeRecords` re-points all non-IS-A dependents to the surviving record before deleting the
 *   loser, so merge-driven soft deletes see zero remaining dependents and succeed cleanly.
 * - IS-A child→parent shared-PK edges are excluded because `BaseEntity.Delete()` already enforces
 *   IS-A child deletion protection.
 */
export async function CheckPartyDeleteDependencies(
    entity: BaseEntity,
    contextUser?: UserInfo | null,
): Promise<string | null> {
    const metadata = MetadataOf(entity);
    if (!metadata || typeof metadata.GetRecordDependencies !== 'function') {
        return null;
    }

    let dependencies: RecordDependency[];
    try {
        dependencies = await metadata.GetRecordDependencies(
            entity.EntityInfo.Name,
            entity.PrimaryKey,
            contextUser ?? undefined,
        );
    } catch (err) {
        const reason = err instanceof Error ? err.message : String(err);
        return `Cannot delete ${entity.EntityInfo.Name} record: dependency check failed (${reason}).`;
    }

    const blocking = filterBlockingPartyDependencies(entity, metadata, dependencies);
    if (blocking.length === 0) {
        return null;
    }

    return formatBlockingDependenciesMessage(entity.EntityInfo.Name, blocking);
}

function filterBlockingPartyDependencies(
    entity: BaseEntity,
    metadata: IMetadataProvider,
    dependencies: readonly RecordDependency[],
): RecordDependency[] {
    const targetInfo = entity.EntityInfo;
    const targetKey = entity.PrimaryKey;

    return dependencies.filter((dep) => {
        const depEntity = metadata.EntityByName(dep.RelatedEntityName);
        if (depEntity && isISAChildSharedPKEdge(depEntity, targetInfo.ID, dep.FieldName)) {
            return false;
        }
        if (depEntity && UUIDsEqual(depEntity.ID, targetInfo.ID) && dep.PrimaryKey.Equals(targetKey)) {
            return false;
        }
        return true;
    });
}

function isISAChildSharedPKEdge(depEntity: EntityInfo, parentEntityID: string, fieldName: string): boolean {
    if (!depEntity.ParentID || !UUIDsEqual(depEntity.ParentID, parentEntityID)) {
        return false;
    }
    const lowerField = fieldName.toLowerCase();
    return depEntity.PrimaryKeys.some((pk) => pk.Name.toLowerCase() === lowerField);
}

function formatBlockingDependenciesMessage(entityName: string, blocking: readonly RecordDependency[]): string {
    const countsByEntity = new Map<string, number>();
    for (const dep of blocking) {
        countsByEntity.set(dep.RelatedEntityName, (countsByEntity.get(dep.RelatedEntityName) ?? 0) + 1);
    }
    const summary = Array.from(countsByEntity.entries())
        .sort(([a], [b]) => a.localeCompare(b))
        .map(([name, count]) => `${name} (${count})`)
        .join(', ');
    return `Cannot delete ${entityName} record because it is still referenced by ${blocking.length} dependent record(s): ${summary}. Reassign, remove, or merge dependent records first.`;
}
