import { CompositeKey, type IMetadataProvider } from '@memberjunction/core';
import { SharedService } from '@memberjunction/ng-shared';

/** Explorer path sentinel for a blank new record (`/record/:entity/new`). */
const NEW_RECORD_URL_ID = 'new';

/** Open a Common entity record in the host (Explorer tab). */
export function OpenCommonRecord(entityName: string, recordID: string | null | undefined): void {
    if (!recordID) return;
    SharedService.Instance.OpenEntityRecord(entityName, CompositeKey.FromID(recordID));
}

/**
 * Open a record an Activity Link points at. The entity is a variable (any app can link its own
 * records), so the key is read through the entity's metadata, never assumed to be `ID`.
 */
export function OpenLinkedRecord(entityName: string, recordID: string, provider: IMetadataProvider): void {
    const entity = provider.EntityByName(entityName);
    if (!entity) throw new Error(`OpenLinkedRecord: entity '${entityName}' is not in metadata`);
    SharedService.Instance.OpenEntityRecord(entity.Name, CompositeKey.FromURLSegment(entity, recordID));
}

/** Open a blank new record for the entity. */
export function OpenNewCommonRecord(entityName: string): void {
    SharedService.Instance.OpenNewEntityRecord(entityName);
}
