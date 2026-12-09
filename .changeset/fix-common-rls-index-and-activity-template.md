---
"@mj-biz-apps/common-server": minor
---

Fix SQL Server `Msg 10609` in `V202612080900` by filtering `IDX_ActivityLink_EntityID_RecordUUID` on `[EntityID] IS NOT NULL` (and matching PostgreSQL parity on `"EntityID" IS NOT NULL`) instead of the persisted computed `RecordUUID` column, and regenerate `Common: Accessible Activities` RLS filter metadata against MJ's updated `GeneratePolymorphicAttachmentFilter` (`UserEffectivePrincipal` materialization, canonical template hash `92611a7badadd90c26af6dcb205bc5ae0b8914ba5841a761fb96d35c45e73a5a`).
