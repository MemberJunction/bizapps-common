-- =============================================================================
-- Migration: V202612171200__v7.1.x__MJ_6_3_Edge4_CodeGen_Regen.sql
-- Description: Regeneration-only CodeGen catch-up for @memberjunction/cli
--              6.3.0-edge.4 against BizApps Common origin/next (ef28151d) on a
--              virgin MJ 6.3.0-edge.4 database (no schema DDL changes).
-- Precedent:   V202608252150__v5.36.x__CodeGen_Scoped_SQL_Objects.sql
-- =============================================================================

-- =============================================================================
-- CODEGEN OUTPUT — GENERATED CODE BELOW THIS LINE. DO NOT EDIT BY HAND.
-- =============================================================================
-- Source: CodeGen_Run_2026-12-17_17-17-04.sql (captured with mj codegen --skipfiles --no-ai)
-- =============================================================================

/* SQL text to sync entity unique keys (26 added, 0 updated, 0 removed) */
INSERT INTO [${mjSchema}].[EntityUniqueKey] ([ID], [EntityID], [Name], [FieldNames], [FilterDefinition]) VALUES ('5af4f5d3-2bcc-456b-828f-1124b71cc881', '09D27A10-6C32-4EB5-A5DA-0317A8168C53', 'UQ_PersonJobFunction_Person_JobFunction', 'PersonID,JobFunctionID', NULL);
INSERT INTO [${mjSchema}].[EntityUniqueKey] ([ID], [EntityID], [Name], [FieldNames], [FilterDefinition]) VALUES ('acc24ef6-6d77-4314-b09f-3b5dedcc647c', '232C27E0-0AAC-450B-B902-251EF20A2802', 'UQ_ActivityFile_ActivityFile', 'ActivityID,FileID', NULL);
INSERT INTO [${mjSchema}].[EntityUniqueKey] ([ID], [EntityID], [Name], [FieldNames], [FilterDefinition]) VALUES ('e81d6d90-1947-4bab-89f2-a130b6012294', '232C27E0-0AAC-450B-B902-251EF20A2802', 'UQ_ActivityFile_Body', 'ActivityID', '([Kind]=N''Body'')');
INSERT INTO [${mjSchema}].[EntityUniqueKey] ([ID], [EntityID], [Name], [FieldNames], [FilterDefinition]) VALUES ('4f1b6c21-3826-4ab3-af0c-738f1a0b25a0', '2FB1367B-6F20-45BE-AF8D-AB205DDB6452', 'UQ_ConsentPurpose_Name', 'Name', NULL);
INSERT INTO [${mjSchema}].[EntityUniqueKey] ([ID], [EntityID], [Name], [FieldNames], [FilterDefinition]) VALUES ('a40f82e2-0184-4775-972e-f7d4fbf133a2', '3C3827E7-D90C-4C0F-8E41-2C2A17DAFD31', 'UQ_ContactMethodConsent_Method_Purpose_Organization', 'ContactMethodID,ConsentPurposeID,RequestingOrganizationID', NULL);
INSERT INTO [${mjSchema}].[EntityUniqueKey] ([ID], [EntityID], [Name], [FieldNames], [FilterDefinition]) VALUES ('c1e4b801-55a3-4a12-b261-f581e743a63f', '556381BF-9ACE-4A69-85BB-22EAE1856C88', 'UQ_ActivitySyncExclusion', 'ActivitySyncRuleSetID,IdentityKind,IdentityValue', NULL);
INSERT INTO [${mjSchema}].[EntityUniqueKey] ([ID], [EntityID], [Name], [FieldNames], [FilterDefinition]) VALUES ('37531cc7-d295-4bea-890e-9aeff00e8140', '5F214F43-109C-407D-B505-7B0B3B72ACB5', 'UQ_RelationshipType_Name', 'Name', NULL);
INSERT INTO [${mjSchema}].[EntityUniqueKey] ([ID], [EntityID], [Name], [FieldNames], [FilterDefinition]) VALUES ('8c8ea827-924f-44de-ad78-77e09769cc6d', '64C02581-1AE6-4E8D-A4F2-0D9BED1A9B13', 'UQ_CompanySenderIdentity_CompanyAddress', 'CompanyID,Address', NULL);
INSERT INTO [${mjSchema}].[EntityUniqueKey] ([ID], [EntityID], [Name], [FieldNames], [FilterDefinition]) VALUES ('81c36cd5-6200-4989-a013-e0f9f5346bd5', '64C02581-1AE6-4E8D-A4F2-0D9BED1A9B13', 'UQ_CompanySenderIdentity_Default', 'CompanyID', '([IsDefault]=(1))');
INSERT INTO [${mjSchema}].[EntityUniqueKey] ([ID], [EntityID], [Name], [FieldNames], [FilterDefinition]) VALUES ('4ad255f5-6383-4b4a-8f65-494028741766', '72E55425-8822-4E70-A075-116219CA5A5D', 'UQ_Activity_External', 'SourceSystem,ExternalID', '([ExternalID] IS NOT NULL)');
INSERT INTO [${mjSchema}].[EntityUniqueKey] ([ID], [EntityID], [Name], [FieldNames], [FilterDefinition]) VALUES ('55553ebc-fca4-4c58-b3ad-5565a67b0c01', '7355A5EF-B3BE-4D6D-B48B-5F8FD76F97B5', 'UQ_ContactType_Name', 'Name', NULL);
INSERT INTO [${mjSchema}].[EntityUniqueKey] ([ID], [EntityID], [Name], [FieldNames], [FilterDefinition]) VALUES ('0940ae20-d33f-4a95-b823-0cd3fbefb8f7', '7A7245D1-2316-44A4-B147-A50FF19F5942', 'UQ_AddressType_Name', 'Name', NULL);
INSERT INTO [${mjSchema}].[EntityUniqueKey] ([ID], [EntityID], [Name], [FieldNames], [FilterDefinition]) VALUES ('58fdb671-9d6b-42ab-a25d-acb4782af6ab', '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F', 'UQ_Person_LinkedUserID', 'LinkedUserID', '([LinkedUserID] IS NOT NULL)');
INSERT INTO [${mjSchema}].[EntityUniqueKey] ([ID], [EntityID], [Name], [FieldNames], [FilterDefinition]) VALUES ('855494fe-8540-446f-b05d-87afe50adb50', '7ED9F26E-B01D-472A-87C9-B163287F80B4', 'UQ_ActivitySyncRuleSet_Name', 'Name', NULL);
INSERT INTO [${mjSchema}].[EntityUniqueKey] ([ID], [EntityID], [Name], [FieldNames], [FilterDefinition]) VALUES ('0c170b65-f3f1-4db4-82ee-c2ead8e958be', '8B748643-85FF-4B07-B3B6-B12EC7A399E6', 'UQ_ActivityType_Code', 'Code', NULL);
INSERT INTO [${mjSchema}].[EntityUniqueKey] ([ID], [EntityID], [Name], [FieldNames], [FilterDefinition]) VALUES ('d0b3bba2-5fa4-4df0-8313-421f5efeb59e', '8B748643-85FF-4B07-B3B6-B12EC7A399E6', 'UQ_ActivityType_Name', 'Name', NULL);
INSERT INTO [${mjSchema}].[EntityUniqueKey] ([ID], [EntityID], [Name], [FieldNames], [FilterDefinition]) VALUES ('a29c00f4-3f16-413f-8d8b-8683606b2ae3', '9C48DF77-E4A1-4ADB-AABF-916F5798B894', 'UQ_ActivityLink_Resolved', 'ActivityID,Role,EntityID,RecordID', '([EntityID] IS NOT NULL)');
INSERT INTO [${mjSchema}].[EntityUniqueKey] ([ID], [EntityID], [Name], [FieldNames], [FilterDefinition]) VALUES ('2d660ea7-5ab8-494e-a231-eedaaa2ddcb8', '9C48DF77-E4A1-4ADB-AABF-916F5798B894', 'UQ_ActivityLink_Unresolved', 'ActivityID,Role,IdentityKind,IdentityValue', '([IdentityKind] IS NOT NULL)');
INSERT INTO [${mjSchema}].[EntityUniqueKey] ([ID], [EntityID], [Name], [FieldNames], [FilterDefinition]) VALUES ('59668c47-8020-4bf1-a860-5bfdb952f585', 'A77D9725-4871-484B-99F0-F65461D7ABEE', 'UQ_OrganizationType_Name', 'Name', NULL);
INSERT INTO [${mjSchema}].[EntityUniqueKey] ([ID], [EntityID], [Name], [FieldNames], [FilterDefinition]) VALUES ('a8f6d4b9-5ea3-4ff2-8cd2-af8ab1c7c1e2', 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75', 'UQ_ActivitySyncProviderType_Code', 'Code', NULL);
INSERT INTO [${mjSchema}].[EntityUniqueKey] ([ID], [EntityID], [Name], [FieldNames], [FilterDefinition]) VALUES ('205805a9-7912-4591-80fd-c2bb5ec2b6cd', 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75', 'UQ_ActivitySyncProviderType_Name', 'Name', NULL);
INSERT INTO [${mjSchema}].[EntityUniqueKey] ([ID], [EntityID], [Name], [FieldNames], [FilterDefinition]) VALUES ('65b692fd-8017-4122-9ff0-21d531178eb4', 'ADCD72CB-B817-4FBC-97A4-80EE770376D1', 'UQ_SeniorityLevel_Name', 'Name', NULL);
INSERT INTO [${mjSchema}].[EntityUniqueKey] ([ID], [EntityID], [Name], [FieldNames], [FilterDefinition]) VALUES ('9763e7e0-4774-433d-bc8f-b2145320315d', 'B453313C-D2FE-4BB9-9E6F-1D048495299D', 'UQ_JobFunction_Name', 'Name', NULL);
INSERT INTO [${mjSchema}].[EntityUniqueKey] ([ID], [EntityID], [Name], [FieldNames], [FilterDefinition]) VALUES ('52455648-f8f5-44b5-a75e-6802d806886b', 'C22591BB-B33A-439C-9567-5494A7B71D8A', 'UQ_ActivitySyncConnection_Name', 'Name', NULL);
INSERT INTO [${mjSchema}].[EntityUniqueKey] ([ID], [EntityID], [Name], [FieldNames], [FilterDefinition]) VALUES ('ba4f0022-2a51-404d-a96d-a459ffed39c3', 'C7E5ECE1-F347-4BC9-AC53-E2F33577B449', 'UQ_ActivitySyncExtension_Name', 'Name', NULL);
INSERT INTO [${mjSchema}].[EntityUniqueKey] ([ID], [EntityID], [Name], [FieldNames], [FilterDefinition]) VALUES ('de09c0fc-623a-4007-89a9-959ca3ba028a', 'D2A4DA75-FCCD-4196-B6EB-0C15B28C95B0', 'UQ_ActivitySyncConnectionRuleSet', 'ActivitySyncConnectionID,ActivitySyncRuleSetID', NULL);

/* SQL text to sync entity indexes (147 added, 0 updated, 0 removed) */
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'f1bb3643-cb6b-4c78-a289-11b1b0f39ba4', '09D27A10-6C32-4EB5-A5DA-0317A8168C53', 'IDX_AUTO_MJ_FKEY_PersonJobFunction_JobFunctionID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '09D27A10-6C32-4EB5-A5DA-0317A8168C53' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_PersonJobFunction_JobFunctionID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '5fbbc80a-749c-4b40-a1d2-25b2314279c3', ei.[ID], '439BDB57-0951-443D-A70A-B35ECF982A21', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '09D27A10-6C32-4EB5-A5DA-0317A8168C53' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_PersonJobFunction_JobFunctionID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '339a2ce0-c8cf-4b06-bcce-f18fc3294d8f', '09D27A10-6C32-4EB5-A5DA-0317A8168C53', 'IDX_AUTO_MJ_FKEY_PersonJobFunction_PersonID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '09D27A10-6C32-4EB5-A5DA-0317A8168C53' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_PersonJobFunction_PersonID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'b695ba37-3783-4361-adb6-a402c0d85c78', ei.[ID], '4389D414-26D3-463E-A90D-38AFA3836E5C', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '09D27A10-6C32-4EB5-A5DA-0317A8168C53' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_PersonJobFunction_PersonID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'f54e56a1-e593-4572-b0e6-393314679748', '09D27A10-6C32-4EB5-A5DA-0317A8168C53', 'IX_PersonJobFunction_Person_Sequence', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '09D27A10-6C32-4EB5-A5DA-0317A8168C53' AND existing.[Name] = 'IX_PersonJobFunction_Person_Sequence');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '8aa339ef-bf71-4d1b-b3a3-2fa424555797', ei.[ID], '4389D414-26D3-463E-A90D-38AFA3836E5C', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '09D27A10-6C32-4EB5-A5DA-0317A8168C53' AND ei.[Name] = 'IX_PersonJobFunction_Person_Sequence' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'aea169fc-9d24-47c4-ba7e-e75446dd729c', ei.[ID], 'C9D0DDE8-E92C-4AFF-BF6E-38BD66C73B6D', NULL, 2, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '09D27A10-6C32-4EB5-A5DA-0317A8168C53' AND ei.[Name] = 'IX_PersonJobFunction_Person_Sequence' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 2);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '2c6f5c36-62d9-4e7d-bf36-72740f252267', '09D27A10-6C32-4EB5-A5DA-0317A8168C53', 'PK_PersonJobFunction', 'BTree', 'CLUSTERED', 1, 1, 1, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '09D27A10-6C32-4EB5-A5DA-0317A8168C53' AND existing.[Name] = 'PK_PersonJobFunction');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '76ca15da-e181-4aa2-91b0-9e927caba6c4', ei.[ID], 'F6CD5478-E440-4FFB-A97D-2279FCA7E7FB', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '09D27A10-6C32-4EB5-A5DA-0317A8168C53' AND ei.[Name] = 'PK_PersonJobFunction' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'c280789f-93d6-40b7-8ecc-51be5825fa43', '09D27A10-6C32-4EB5-A5DA-0317A8168C53', 'UQ_PersonJobFunction_Person_JobFunction', 'BTree', 'NONCLUSTERED', 1, 0, 0, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '09D27A10-6C32-4EB5-A5DA-0317A8168C53' AND existing.[Name] = 'UQ_PersonJobFunction_Person_JobFunction');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'afe14b2c-d794-4301-8ee4-f0863e71a4ba', ei.[ID], '4389D414-26D3-463E-A90D-38AFA3836E5C', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '09D27A10-6C32-4EB5-A5DA-0317A8168C53' AND ei.[Name] = 'UQ_PersonJobFunction_Person_JobFunction' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '716d7d9d-a908-48eb-8cc0-409fd972b31d', ei.[ID], '439BDB57-0951-443D-A70A-B35ECF982A21', NULL, 2, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '09D27A10-6C32-4EB5-A5DA-0317A8168C53' AND ei.[Name] = 'UQ_PersonJobFunction_Person_JobFunction' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 2);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '6d2a1b77-9be0-44e7-9452-455d04db71bd', '21B78371-132C-4507-AED8-D44E366468F2', 'IDX_AUTO_MJ_FKEY_ActivitySyncRule_ActivitySyncConnectionID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '21B78371-132C-4507-AED8-D44E366468F2' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_ActivitySyncRule_ActivitySyncConnectionID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '27716d93-a292-4d7b-8a9e-4c4c7ea47f28', ei.[ID], '59023ECB-98AD-4950-B328-C1384AA89E32', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '21B78371-132C-4507-AED8-D44E366468F2' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_ActivitySyncRule_ActivitySyncConnectionID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '66734d8c-1622-40ac-a194-a07a86d48d43', '21B78371-132C-4507-AED8-D44E366468F2', 'IDX_AUTO_MJ_FKEY_ActivitySyncRule_ActivitySyncRuleSetID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '21B78371-132C-4507-AED8-D44E366468F2' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_ActivitySyncRule_ActivitySyncRuleSetID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'fa938ca8-6f22-475e-a11f-b36420c73761', ei.[ID], '3B472ADE-9440-46FC-AB87-9CB4B27FE729', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '21B78371-132C-4507-AED8-D44E366468F2' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_ActivitySyncRule_ActivitySyncRuleSetID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '1c78e871-cb5e-414f-aa79-46f6e7d8abf1', '21B78371-132C-4507-AED8-D44E366468F2', 'IDX_AUTO_MJ_FKEY_ActivitySyncRule_ActivityTypeID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '21B78371-132C-4507-AED8-D44E366468F2' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_ActivitySyncRule_ActivityTypeID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'bc5410d3-007d-4f52-9468-7317729200e3', ei.[ID], '551E82A3-0C8C-42A1-82FE-C0194883E318', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '21B78371-132C-4507-AED8-D44E366468F2' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_ActivitySyncRule_ActivityTypeID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '0ac3cf45-c368-478f-af9f-bc6190875acc', '21B78371-132C-4507-AED8-D44E366468F2', 'IX_ActivitySyncRule_ConnectionSequence', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '21B78371-132C-4507-AED8-D44E366468F2' AND existing.[Name] = 'IX_ActivitySyncRule_ConnectionSequence');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'bd28199f-58d6-4492-a77e-18c20a8fde2b', ei.[ID], '59023ECB-98AD-4950-B328-C1384AA89E32', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '21B78371-132C-4507-AED8-D44E366468F2' AND ei.[Name] = 'IX_ActivitySyncRule_ConnectionSequence' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'cd6d3d0d-48d1-4d11-8eef-9f5900758fbe', ei.[ID], 'AF9411C8-092E-4CE2-9154-5233819CA56D', NULL, 2, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '21B78371-132C-4507-AED8-D44E366468F2' AND ei.[Name] = 'IX_ActivitySyncRule_ConnectionSequence' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 2);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'f39214d2-a903-4b44-b545-30a69f86f460', '21B78371-132C-4507-AED8-D44E366468F2', 'PK_ActivitySyncRule', 'BTree', 'CLUSTERED', 1, 1, 1, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '21B78371-132C-4507-AED8-D44E366468F2' AND existing.[Name] = 'PK_ActivitySyncRule');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'eb9819be-c2a5-48bd-885e-09696e417f99', ei.[ID], 'E1B36B74-715B-4E9D-9258-614FF7101FFE', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '21B78371-132C-4507-AED8-D44E366468F2' AND ei.[Name] = 'PK_ActivitySyncRule' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'a6fa4fe3-6132-4157-b075-97d2634fe4ab', '232C27E0-0AAC-450B-B902-251EF20A2802', 'IDX_AUTO_MJ_FKEY_ActivityFile_ActivityID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '232C27E0-0AAC-450B-B902-251EF20A2802' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_ActivityFile_ActivityID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'ad65649f-4e5f-426e-b299-8c44736ffb27', ei.[ID], '7937A593-4D16-4E5B-AA61-DDF7EC7D6093', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '232C27E0-0AAC-450B-B902-251EF20A2802' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_ActivityFile_ActivityID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '91808190-c1eb-47be-b279-d31edd3617ff', '232C27E0-0AAC-450B-B902-251EF20A2802', 'IDX_AUTO_MJ_FKEY_ActivityFile_FileID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '232C27E0-0AAC-450B-B902-251EF20A2802' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_ActivityFile_FileID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '81ad0696-14f2-4c33-8c75-7ec94af0d4f7', ei.[ID], '509A0C21-FCB7-4D1F-BCB1-DBEF43BE23F3', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '232C27E0-0AAC-450B-B902-251EF20A2802' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_ActivityFile_FileID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'ae6548d1-a7b3-4e08-9533-245843fc4d81', '232C27E0-0AAC-450B-B902-251EF20A2802', 'PK_ActivityFile', 'BTree', 'CLUSTERED', 1, 1, 1, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '232C27E0-0AAC-450B-B902-251EF20A2802' AND existing.[Name] = 'PK_ActivityFile');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '8a6862e9-02f6-46fa-a388-0549ac1cf6f1', ei.[ID], '3D63CD58-38B5-4FEB-A9AA-3CDCF2CBF175', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '232C27E0-0AAC-450B-B902-251EF20A2802' AND ei.[Name] = 'PK_ActivityFile' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '87d9d65b-ae18-4c72-bfc0-8bf30b2f79a5', '232C27E0-0AAC-450B-B902-251EF20A2802', 'UQ_ActivityFile_ActivityFile', 'BTree', 'NONCLUSTERED', 1, 0, 0, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '232C27E0-0AAC-450B-B902-251EF20A2802' AND existing.[Name] = 'UQ_ActivityFile_ActivityFile');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'e25d474a-dba9-4e45-90fe-14c87b512f4b', ei.[ID], '7937A593-4D16-4E5B-AA61-DDF7EC7D6093', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '232C27E0-0AAC-450B-B902-251EF20A2802' AND ei.[Name] = 'UQ_ActivityFile_ActivityFile' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'edef5f11-b6ba-4001-b063-0e88e4ab0978', ei.[ID], '509A0C21-FCB7-4D1F-BCB1-DBEF43BE23F3', NULL, 2, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '232C27E0-0AAC-450B-B902-251EF20A2802' AND ei.[Name] = 'UQ_ActivityFile_ActivityFile' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 2);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '8478aeac-da1c-4a74-aec5-a435f6e83d0a', '232C27E0-0AAC-450B-B902-251EF20A2802', 'UQ_ActivityFile_Body', 'BTree', 'NONCLUSTERED', 1, 0, 0, '([Kind]=N''Body'')', 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '232C27E0-0AAC-450B-B902-251EF20A2802' AND existing.[Name] = 'UQ_ActivityFile_Body');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '38820a63-61da-4ef5-bbde-7e2f2fe00590', ei.[ID], '7937A593-4D16-4E5B-AA61-DDF7EC7D6093', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '232C27E0-0AAC-450B-B902-251EF20A2802' AND ei.[Name] = 'UQ_ActivityFile_Body' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '3dfbb387-20bd-449a-a2e5-e7293a112a21', '2FB1367B-6F20-45BE-AF8D-AB205DDB6452', 'PK_ConsentPurpose', 'BTree', 'CLUSTERED', 1, 1, 1, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '2FB1367B-6F20-45BE-AF8D-AB205DDB6452' AND existing.[Name] = 'PK_ConsentPurpose');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'c35ce0aa-235e-463b-9223-e045595c974d', ei.[ID], '7071F4CE-E586-4B98-AA23-FECF40B4EB85', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '2FB1367B-6F20-45BE-AF8D-AB205DDB6452' AND ei.[Name] = 'PK_ConsentPurpose' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '24f1b294-b51c-4af9-9894-63eaaa9ae0e0', '2FB1367B-6F20-45BE-AF8D-AB205DDB6452', 'UQ_ConsentPurpose_Name', 'BTree', 'NONCLUSTERED', 1, 0, 0, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '2FB1367B-6F20-45BE-AF8D-AB205DDB6452' AND existing.[Name] = 'UQ_ConsentPurpose_Name');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '3e51c639-1e4b-463a-974b-93aecbf72122', ei.[ID], '0EFC615D-26A6-4583-97D0-E92D643B4DED', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '2FB1367B-6F20-45BE-AF8D-AB205DDB6452' AND ei.[Name] = 'UQ_ConsentPurpose_Name' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '093e8f9d-d73f-469a-9abe-34fe75212d26', '32C45078-D33B-4760-9BE5-0DF7F483F591', 'IDX_AUTO_MJ_FKEY_ContactMethod_ContactTypeID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '32C45078-D33B-4760-9BE5-0DF7F483F591' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_ContactMethod_ContactTypeID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'a3f2055e-9556-4948-896e-8f429b61569b', ei.[ID], '5C42F4D1-4ABD-4CC6-B5DA-A164D5CBA7A1', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '32C45078-D33B-4760-9BE5-0DF7F483F591' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_ContactMethod_ContactTypeID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '0f7f5f8c-82ad-41c2-a7e6-a62af4e89c53', '32C45078-D33B-4760-9BE5-0DF7F483F591', 'IDX_AUTO_MJ_FKEY_ContactMethod_OrganizationID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '32C45078-D33B-4760-9BE5-0DF7F483F591' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_ContactMethod_OrganizationID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'ea7218bc-a11c-47e5-a057-457e11e4b03e', ei.[ID], '0EC64524-99CD-484D-BF82-0E422D0C9903', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '32C45078-D33B-4760-9BE5-0DF7F483F591' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_ContactMethod_OrganizationID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '57a6db3a-1c4f-438e-9225-0818a5cb9de0', '32C45078-D33B-4760-9BE5-0DF7F483F591', 'IDX_AUTO_MJ_FKEY_ContactMethod_PersonID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '32C45078-D33B-4760-9BE5-0DF7F483F591' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_ContactMethod_PersonID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '28da7055-a9e1-40cd-8aec-3d0ede78f8b5', ei.[ID], 'B6B5A623-F308-496E-8845-0CF1E92E9D00', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '32C45078-D33B-4760-9BE5-0DF7F483F591' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_ContactMethod_PersonID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '11614ccb-69f3-4048-952e-3f347209353e', '32C45078-D33B-4760-9BE5-0DF7F483F591', 'IX_ContactMethod_Organization_Type_Primary', 'BTree', 'NONCLUSTERED', 0, 0, 0, '([OrganizationID] IS NOT NULL)', 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '32C45078-D33B-4760-9BE5-0DF7F483F591' AND existing.[Name] = 'IX_ContactMethod_Organization_Type_Primary');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'e282e0c7-5bc0-4eb8-927f-3c9d4cff3918', ei.[ID], '0EC64524-99CD-484D-BF82-0E422D0C9903', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '32C45078-D33B-4760-9BE5-0DF7F483F591' AND ei.[Name] = 'IX_ContactMethod_Organization_Type_Primary' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'ac6b64b7-3b38-4c2e-bf16-fa55a93792d1', ei.[ID], '5C42F4D1-4ABD-4CC6-B5DA-A164D5CBA7A1', NULL, 2, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '32C45078-D33B-4760-9BE5-0DF7F483F591' AND ei.[Name] = 'IX_ContactMethod_Organization_Type_Primary' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 2);
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '6cf1ecf4-9b8c-4ede-af67-973f6b49ee42', ei.[ID], '9AAA02E5-C378-43BE-A1B3-6EF7355CDF22', NULL, 3, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '32C45078-D33B-4760-9BE5-0DF7F483F591' AND ei.[Name] = 'IX_ContactMethod_Organization_Type_Primary' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 3);
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '3d09b082-1216-4c8d-9562-a978d07ed423', ei.[ID], '77C20975-15E3-4A89-9414-3A829A5EA249', NULL, 4, 'Include', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '32C45078-D33B-4760-9BE5-0DF7F483F591' AND ei.[Name] = 'IX_ContactMethod_Organization_Type_Primary' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 4);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '711b904d-dd10-4c57-b818-93cf62f8e619', '32C45078-D33B-4760-9BE5-0DF7F483F591', 'IX_ContactMethod_Person_Type_Primary', 'BTree', 'NONCLUSTERED', 0, 0, 0, '([PersonID] IS NOT NULL)', 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '32C45078-D33B-4760-9BE5-0DF7F483F591' AND existing.[Name] = 'IX_ContactMethod_Person_Type_Primary');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '8fa98c3b-ba77-4dca-8938-5adc871b8551', ei.[ID], 'B6B5A623-F308-496E-8845-0CF1E92E9D00', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '32C45078-D33B-4760-9BE5-0DF7F483F591' AND ei.[Name] = 'IX_ContactMethod_Person_Type_Primary' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '15a1b413-fea0-42f3-825f-cef44f25b89a', ei.[ID], '5C42F4D1-4ABD-4CC6-B5DA-A164D5CBA7A1', NULL, 2, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '32C45078-D33B-4760-9BE5-0DF7F483F591' AND ei.[Name] = 'IX_ContactMethod_Person_Type_Primary' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 2);
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'd7a3b675-5b95-496d-ae65-b970c28b98d2', ei.[ID], '9AAA02E5-C378-43BE-A1B3-6EF7355CDF22', NULL, 3, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '32C45078-D33B-4760-9BE5-0DF7F483F591' AND ei.[Name] = 'IX_ContactMethod_Person_Type_Primary' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 3);
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'bccb0b72-481c-49af-951d-1e971e305d5e', ei.[ID], '77C20975-15E3-4A89-9414-3A829A5EA249', NULL, 4, 'Include', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '32C45078-D33B-4760-9BE5-0DF7F483F591' AND ei.[Name] = 'IX_ContactMethod_Person_Type_Primary' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 4);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '3f74cd44-b545-4928-bceb-d4df2b391b68', '32C45078-D33B-4760-9BE5-0DF7F483F591', 'IX_ContactMethod_Value', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '32C45078-D33B-4760-9BE5-0DF7F483F591' AND existing.[Name] = 'IX_ContactMethod_Value');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '444720d8-b951-4477-9f3c-b37b735b6ef4', ei.[ID], '77C20975-15E3-4A89-9414-3A829A5EA249', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '32C45078-D33B-4760-9BE5-0DF7F483F591' AND ei.[Name] = 'IX_ContactMethod_Value' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '5f6c009e-c96d-4b8b-b8a8-74a3b9864708', '32C45078-D33B-4760-9BE5-0DF7F483F591', 'PK_ContactMethod', 'BTree', 'CLUSTERED', 1, 1, 1, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '32C45078-D33B-4760-9BE5-0DF7F483F591' AND existing.[Name] = 'PK_ContactMethod');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'd8933be7-1a43-470f-b895-0f4ca8298abd', ei.[ID], 'C66B3740-B4B9-4BA4-B53D-9CDC6A64DAFB', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '32C45078-D33B-4760-9BE5-0DF7F483F591' AND ei.[Name] = 'PK_ContactMethod' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '1148582a-9b0b-425b-a9cf-8ea1f87b33ec', '3C3827E7-D90C-4C0F-8E41-2C2A17DAFD31', 'IDX_AUTO_MJ_FKEY_ContactMethodConsent_ConsentPurposeID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '3C3827E7-D90C-4C0F-8E41-2C2A17DAFD31' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_ContactMethodConsent_ConsentPurposeID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'dc1de63e-eb98-42a0-ba03-550bd85aae90', ei.[ID], '428C56B9-02B4-4042-B3EC-6D94FB052FC7', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '3C3827E7-D90C-4C0F-8E41-2C2A17DAFD31' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_ContactMethodConsent_ConsentPurposeID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'fbaef1a2-af4a-4593-9f01-f18810c0239a', '3C3827E7-D90C-4C0F-8E41-2C2A17DAFD31', 'IDX_AUTO_MJ_FKEY_ContactMethodConsent_ContactMethodID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '3C3827E7-D90C-4C0F-8E41-2C2A17DAFD31' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_ContactMethodConsent_ContactMethodID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '56e79010-7103-4c71-b984-78d9d44940b3', ei.[ID], 'DB56EA60-777B-4A0E-ABDB-C32089F26EBB', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '3C3827E7-D90C-4C0F-8E41-2C2A17DAFD31' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_ContactMethodConsent_ContactMethodID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '5fc0fff5-84e6-4790-be26-30c23efa690b', '3C3827E7-D90C-4C0F-8E41-2C2A17DAFD31', 'IDX_AUTO_MJ_FKEY_ContactMethodConsent_RequestingOrganizationID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '3C3827E7-D90C-4C0F-8E41-2C2A17DAFD31' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_ContactMethodConsent_RequestingOrganizationID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'c4bff6e1-1adb-4253-a211-2803c6636727', ei.[ID], 'CC1DFBB8-63BC-42CE-A127-36081C6C1F88', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '3C3827E7-D90C-4C0F-8E41-2C2A17DAFD31' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_ContactMethodConsent_RequestingOrganizationID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'cee8cda2-26ea-4982-a48d-1da51a4380a5', '3C3827E7-D90C-4C0F-8E41-2C2A17DAFD31', 'PK_ContactMethodConsent', 'BTree', 'CLUSTERED', 1, 1, 1, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '3C3827E7-D90C-4C0F-8E41-2C2A17DAFD31' AND existing.[Name] = 'PK_ContactMethodConsent');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '8072d1fb-cbdd-4383-a310-480ac303170e', ei.[ID], '63580DC7-71EB-464A-9D9B-69CA81E53E18', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '3C3827E7-D90C-4C0F-8E41-2C2A17DAFD31' AND ei.[Name] = 'PK_ContactMethodConsent' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'e296a3bc-bb71-4a3c-9ccc-876bf1c7d54c', '3C3827E7-D90C-4C0F-8E41-2C2A17DAFD31', 'UQ_ContactMethodConsent_Method_Purpose_Organization', 'BTree', 'NONCLUSTERED', 1, 0, 0, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '3C3827E7-D90C-4C0F-8E41-2C2A17DAFD31' AND existing.[Name] = 'UQ_ContactMethodConsent_Method_Purpose_Organization');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '437b9069-65d8-42c8-94dc-e04a46102c3f', ei.[ID], 'DB56EA60-777B-4A0E-ABDB-C32089F26EBB', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '3C3827E7-D90C-4C0F-8E41-2C2A17DAFD31' AND ei.[Name] = 'UQ_ContactMethodConsent_Method_Purpose_Organization' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '772c7ed1-311e-44cd-95aa-d6e1971ab4ba', ei.[ID], '428C56B9-02B4-4042-B3EC-6D94FB052FC7', NULL, 2, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '3C3827E7-D90C-4C0F-8E41-2C2A17DAFD31' AND ei.[Name] = 'UQ_ContactMethodConsent_Method_Purpose_Organization' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 2);
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '75890f30-e78d-4f08-a00e-07072ab91fcd', ei.[ID], 'CC1DFBB8-63BC-42CE-A127-36081C6C1F88', NULL, 3, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '3C3827E7-D90C-4C0F-8E41-2C2A17DAFD31' AND ei.[Name] = 'UQ_ContactMethodConsent_Method_Purpose_Organization' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 3);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '2511a0a6-e8f7-4e9a-a261-ba859cf369e0', '556381BF-9ACE-4A69-85BB-22EAE1856C88', 'IDX_AUTO_MJ_FKEY_ActivitySyncExclusion_ActivitySyncRuleSetID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '556381BF-9ACE-4A69-85BB-22EAE1856C88' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_ActivitySyncExclusion_ActivitySyncRuleSetID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '9ec9804a-cbff-49bd-821d-b32a3b8a0a0e', ei.[ID], '84D4E65C-C18B-4A52-BD56-1FC459420563', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '556381BF-9ACE-4A69-85BB-22EAE1856C88' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_ActivitySyncExclusion_ActivitySyncRuleSetID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'eeb82537-dcac-4213-a055-ed93485fb3a9', '556381BF-9ACE-4A69-85BB-22EAE1856C88', 'IDX_AUTO_MJ_FKEY_ActivitySyncExclusion_PersonID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '556381BF-9ACE-4A69-85BB-22EAE1856C88' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_ActivitySyncExclusion_PersonID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '5b803f39-ffd9-49f2-b716-9e18193ee937', ei.[ID], '568087EE-B48D-43B3-9411-28302A37B0C5', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '556381BF-9ACE-4A69-85BB-22EAE1856C88' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_ActivitySyncExclusion_PersonID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '0ef54515-d9af-4656-a413-742c00ec5658', '556381BF-9ACE-4A69-85BB-22EAE1856C88', 'PK_ActivitySyncExclusion', 'BTree', 'CLUSTERED', 1, 1, 1, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '556381BF-9ACE-4A69-85BB-22EAE1856C88' AND existing.[Name] = 'PK_ActivitySyncExclusion');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '1d8f2e94-83ad-4658-89a8-9d0a0e4e6eb8', ei.[ID], '1FB477C2-553D-479C-907F-AF425F214ADC', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '556381BF-9ACE-4A69-85BB-22EAE1856C88' AND ei.[Name] = 'PK_ActivitySyncExclusion' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '41ce8164-e581-4e12-944f-97d8df3fc87b', '556381BF-9ACE-4A69-85BB-22EAE1856C88', 'UQ_ActivitySyncExclusion', 'BTree', 'NONCLUSTERED', 1, 0, 0, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '556381BF-9ACE-4A69-85BB-22EAE1856C88' AND existing.[Name] = 'UQ_ActivitySyncExclusion');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'df13de89-08bc-4742-9d73-11eebe79f382', ei.[ID], '84D4E65C-C18B-4A52-BD56-1FC459420563', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '556381BF-9ACE-4A69-85BB-22EAE1856C88' AND ei.[Name] = 'UQ_ActivitySyncExclusion' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '4f53a0a7-e685-4662-86b1-83e969c84180', ei.[ID], 'AD5A0FB1-1144-408A-A0E8-3F300BC786AC', NULL, 2, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '556381BF-9ACE-4A69-85BB-22EAE1856C88' AND ei.[Name] = 'UQ_ActivitySyncExclusion' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 2);
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '21911386-ba06-45fd-bded-cd3f0317a15b', ei.[ID], '7A54676F-41BD-466B-9BB6-26425B32F8B0', NULL, 3, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '556381BF-9ACE-4A69-85BB-22EAE1856C88' AND ei.[Name] = 'UQ_ActivitySyncExclusion' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 3);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'aca4756a-64df-46aa-a1bd-5f3aa4b76172', '5F214F43-109C-407D-B505-7B0B3B72ACB5', 'PK_RelationshipType', 'BTree', 'CLUSTERED', 1, 1, 1, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '5F214F43-109C-407D-B505-7B0B3B72ACB5' AND existing.[Name] = 'PK_RelationshipType');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '0f2a5626-2d5f-4341-884a-8e6c35c7cb75', ei.[ID], '2B7F56C2-C197-45E1-9C79-AF1BFDE094D4', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '5F214F43-109C-407D-B505-7B0B3B72ACB5' AND ei.[Name] = 'PK_RelationshipType' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'b2d8fabc-ffbb-41c5-91c2-37d9dbad400a', '5F214F43-109C-407D-B505-7B0B3B72ACB5', 'UQ_RelationshipType_Name', 'BTree', 'NONCLUSTERED', 1, 0, 0, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '5F214F43-109C-407D-B505-7B0B3B72ACB5' AND existing.[Name] = 'UQ_RelationshipType_Name');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'f1315dc5-edb1-4462-b7fb-3aacf5a54e24', ei.[ID], 'B0C9F62F-CD73-4EEB-87A8-1F55ADE79539', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '5F214F43-109C-407D-B505-7B0B3B72ACB5' AND ei.[Name] = 'UQ_RelationshipType_Name' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '5c71fff3-72e6-4593-aa3e-26d0d6430ad9', '61B5C6FB-7317-46D1-8E05-F669B7BC6F3E', 'IX_Address_DisplayName', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '61B5C6FB-7317-46D1-8E05-F669B7BC6F3E' AND existing.[Name] = 'IX_Address_DisplayName');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'ccf1b7d3-2f1a-4f07-8445-21fdb0197d72', ei.[ID], '7B954EEF-A93E-4780-8692-8C1A25D33984', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '61B5C6FB-7317-46D1-8E05-F669B7BC6F3E' AND ei.[Name] = 'IX_Address_DisplayName' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '28cb765e-2309-4808-88b5-b90b8fc7e479', '61B5C6FB-7317-46D1-8E05-F669B7BC6F3E', 'PK_Address', 'BTree', 'CLUSTERED', 1, 1, 1, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '61B5C6FB-7317-46D1-8E05-F669B7BC6F3E' AND existing.[Name] = 'PK_Address');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'ede6ca08-e65f-4110-b0e7-d63a944fbb73', ei.[ID], 'BA3E4FAE-198F-48E4-BD9F-774D8584E259', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '61B5C6FB-7317-46D1-8E05-F669B7BC6F3E' AND ei.[Name] = 'PK_Address' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'c3871689-ac4b-4f89-b7fc-b4e6a2eef08d', '64C02581-1AE6-4E8D-A4F2-0D9BED1A9B13', 'IDX_AUTO_MJ_FKEY_CompanySenderIdentity_CompanyID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '64C02581-1AE6-4E8D-A4F2-0D9BED1A9B13' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_CompanySenderIdentity_CompanyID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '0497360d-f506-4293-bed6-f496fc3529d3', ei.[ID], '0362CDA4-D1DC-4529-9E78-1A43AAF40FD1', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '64C02581-1AE6-4E8D-A4F2-0D9BED1A9B13' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_CompanySenderIdentity_CompanyID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '1f46b487-ca72-4409-998a-2117061ce8e7', '64C02581-1AE6-4E8D-A4F2-0D9BED1A9B13', 'PK_CompanySenderIdentity', 'BTree', 'CLUSTERED', 1, 1, 1, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '64C02581-1AE6-4E8D-A4F2-0D9BED1A9B13' AND existing.[Name] = 'PK_CompanySenderIdentity');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '77e8f340-76d9-47f0-82bb-4f409c7b5ac6', ei.[ID], 'A770A82F-0E97-4147-9CDA-9F7491CF0B2F', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '64C02581-1AE6-4E8D-A4F2-0D9BED1A9B13' AND ei.[Name] = 'PK_CompanySenderIdentity' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'c1fd4244-cb10-46d6-a1ea-7bb71d3be019', '64C02581-1AE6-4E8D-A4F2-0D9BED1A9B13', 'UQ_CompanySenderIdentity_CompanyAddress', 'BTree', 'NONCLUSTERED', 1, 0, 0, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '64C02581-1AE6-4E8D-A4F2-0D9BED1A9B13' AND existing.[Name] = 'UQ_CompanySenderIdentity_CompanyAddress');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '77462362-ffcd-4ee6-b6b9-f0ac01f05722', ei.[ID], '0362CDA4-D1DC-4529-9E78-1A43AAF40FD1', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '64C02581-1AE6-4E8D-A4F2-0D9BED1A9B13' AND ei.[Name] = 'UQ_CompanySenderIdentity_CompanyAddress' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '93563cc9-4c6e-432d-8584-0323fbd5e142', ei.[ID], '0550CD70-A5CB-4F0F-AED3-7E7ABADCC691', NULL, 2, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '64C02581-1AE6-4E8D-A4F2-0D9BED1A9B13' AND ei.[Name] = 'UQ_CompanySenderIdentity_CompanyAddress' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 2);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '62054d48-1468-4b1c-bef1-6c4c51f1c14e', '64C02581-1AE6-4E8D-A4F2-0D9BED1A9B13', 'UQ_CompanySenderIdentity_Default', 'BTree', 'NONCLUSTERED', 1, 0, 0, '([IsDefault]=(1))', 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '64C02581-1AE6-4E8D-A4F2-0D9BED1A9B13' AND existing.[Name] = 'UQ_CompanySenderIdentity_Default');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'cf7863ac-8fcb-44a5-85dd-ca46a8849aa6', ei.[ID], '0362CDA4-D1DC-4529-9E78-1A43AAF40FD1', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '64C02581-1AE6-4E8D-A4F2-0D9BED1A9B13' AND ei.[Name] = 'UQ_CompanySenderIdentity_Default' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '58dde53c-2fd9-45f3-9405-c0c8ad71ee2b', '709CA9DA-B124-4155-BE39-E857EF672D82', 'IDX_AUTO_MJ_FKEY_Relationship_FromOrganizationID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '709CA9DA-B124-4155-BE39-E857EF672D82' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_Relationship_FromOrganizationID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'b65396bc-e8e5-43ba-bc62-6bb2b3277641', ei.[ID], '6D46F59F-FF3F-4351-A697-E7DB414A1E3E', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '709CA9DA-B124-4155-BE39-E857EF672D82' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_Relationship_FromOrganizationID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '6d5d972f-42ef-4ca6-89aa-e012c5d58dfa', '709CA9DA-B124-4155-BE39-E857EF672D82', 'IDX_AUTO_MJ_FKEY_Relationship_FromPersonID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '709CA9DA-B124-4155-BE39-E857EF672D82' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_Relationship_FromPersonID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '1278faa1-5fdc-486f-a216-e7d13222e675', ei.[ID], '8974264B-DC82-4276-B89E-C65E14F078F8', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '709CA9DA-B124-4155-BE39-E857EF672D82' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_Relationship_FromPersonID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '11e7cd27-fd31-40ce-bb25-f68945fb66ba', '709CA9DA-B124-4155-BE39-E857EF672D82', 'IDX_AUTO_MJ_FKEY_Relationship_JobFunctionID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '709CA9DA-B124-4155-BE39-E857EF672D82' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_Relationship_JobFunctionID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '0880ae21-b64c-4df0-a940-0bfabe67085e', ei.[ID], '0E353B64-06BA-4582-8532-5DB427B539EE', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '709CA9DA-B124-4155-BE39-E857EF672D82' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_Relationship_JobFunctionID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '2ed8f878-df44-4ff3-a7d1-6b863c6e10cc', '709CA9DA-B124-4155-BE39-E857EF672D82', 'IDX_AUTO_MJ_FKEY_Relationship_RelationshipTypeID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '709CA9DA-B124-4155-BE39-E857EF672D82' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_Relationship_RelationshipTypeID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '0c059309-159b-40dc-ad95-8db57eff303d', ei.[ID], '4BFFAFBD-BF4E-4907-963B-95733C670B7E', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '709CA9DA-B124-4155-BE39-E857EF672D82' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_Relationship_RelationshipTypeID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '372025e0-4d1b-410e-b062-9de39a14fe20', '709CA9DA-B124-4155-BE39-E857EF672D82', 'IDX_AUTO_MJ_FKEY_Relationship_SeniorityLevelID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '709CA9DA-B124-4155-BE39-E857EF672D82' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_Relationship_SeniorityLevelID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '1aa0b3ac-6f2a-45ee-9938-f082790d3b55', ei.[ID], '438BD1D0-764F-4D90-A51F-24C150CB8313', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '709CA9DA-B124-4155-BE39-E857EF672D82' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_Relationship_SeniorityLevelID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'e713e690-9dac-4060-b5ff-cb53118f74f2', '709CA9DA-B124-4155-BE39-E857EF672D82', 'IDX_AUTO_MJ_FKEY_Relationship_ToOrganizationID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '709CA9DA-B124-4155-BE39-E857EF672D82' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_Relationship_ToOrganizationID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '5f83ca0a-765d-4477-8751-f42fd2536489', ei.[ID], '42EBA3CE-7DDB-4149-BE93-E245F351B963', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '709CA9DA-B124-4155-BE39-E857EF672D82' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_Relationship_ToOrganizationID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '4b3af59b-e6ff-49e9-8d96-62355803b735', '709CA9DA-B124-4155-BE39-E857EF672D82', 'IDX_AUTO_MJ_FKEY_Relationship_ToPersonID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '709CA9DA-B124-4155-BE39-E857EF672D82' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_Relationship_ToPersonID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '3e078737-53b8-449d-ad6e-bd327f2f2234', ei.[ID], 'AD3ECDAA-E2BE-40D9-B83E-1868AB68C778', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '709CA9DA-B124-4155-BE39-E857EF672D82' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_Relationship_ToPersonID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '5ee6b75b-0ffa-4f25-9df8-cbabc871823c', '709CA9DA-B124-4155-BE39-E857EF672D82', 'IX_Relationship_FromPerson_Type_Status', 'BTree', 'NONCLUSTERED', 0, 0, 0, '([FromPersonID] IS NOT NULL)', 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '709CA9DA-B124-4155-BE39-E857EF672D82' AND existing.[Name] = 'IX_Relationship_FromPerson_Type_Status');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '7b316469-abed-4698-a33d-156ad445b941', ei.[ID], '8974264B-DC82-4276-B89E-C65E14F078F8', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '709CA9DA-B124-4155-BE39-E857EF672D82' AND ei.[Name] = 'IX_Relationship_FromPerson_Type_Status' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '3ae69c24-6c7c-4416-96ed-e8f95d214c12', ei.[ID], '4BFFAFBD-BF4E-4907-963B-95733C670B7E', NULL, 2, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '709CA9DA-B124-4155-BE39-E857EF672D82' AND ei.[Name] = 'IX_Relationship_FromPerson_Type_Status' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 2);
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'fa762a24-96c1-4382-bb6d-49c3ce5b9cf2', ei.[ID], '80B0C5C4-915A-4E72-9978-74CB33902F08', NULL, 3, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '709CA9DA-B124-4155-BE39-E857EF672D82' AND ei.[Name] = 'IX_Relationship_FromPerson_Type_Status' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 3);
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '623e819a-92fa-4695-8772-a2ee397bb89f', ei.[ID], '2ACBD16A-2A78-4807-8B8D-D0920382EAE6', NULL, 4, 'Include', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '709CA9DA-B124-4155-BE39-E857EF672D82' AND ei.[Name] = 'IX_Relationship_FromPerson_Type_Status' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 4);
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'dd3a26e6-e6f3-46f3-92b3-cd7b3c86629d', ei.[ID], '42EBA3CE-7DDB-4149-BE93-E245F351B963', NULL, 5, 'Include', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '709CA9DA-B124-4155-BE39-E857EF672D82' AND ei.[Name] = 'IX_Relationship_FromPerson_Type_Status' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 5);
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '8a49a11a-fc2f-4c0c-9ff3-1aee87a6d855', ei.[ID], '62D8A345-E8AC-4EE6-88A9-1959F6258657', NULL, 6, 'Include', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '709CA9DA-B124-4155-BE39-E857EF672D82' AND ei.[Name] = 'IX_Relationship_FromPerson_Type_Status' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 6);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'b7b1c673-539a-49c7-9cea-e6dc8e70d27f', '709CA9DA-B124-4155-BE39-E857EF672D82', 'IX_Relationship_ToOrganization_Status', 'BTree', 'NONCLUSTERED', 0, 0, 0, '([ToOrganizationID] IS NOT NULL)', 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '709CA9DA-B124-4155-BE39-E857EF672D82' AND existing.[Name] = 'IX_Relationship_ToOrganization_Status');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '39fe3f43-0de2-4eef-9a0c-f69077c8caa8', ei.[ID], '42EBA3CE-7DDB-4149-BE93-E245F351B963', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '709CA9DA-B124-4155-BE39-E857EF672D82' AND ei.[Name] = 'IX_Relationship_ToOrganization_Status' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '276ebc87-e857-43ac-8301-5ad186f88603', ei.[ID], '80B0C5C4-915A-4E72-9978-74CB33902F08', NULL, 2, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '709CA9DA-B124-4155-BE39-E857EF672D82' AND ei.[Name] = 'IX_Relationship_ToOrganization_Status' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 2);
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '9bcf57d3-cc93-4417-8f7d-2b9e9c7ab3f9', ei.[ID], '4BFFAFBD-BF4E-4907-963B-95733C670B7E', NULL, 3, 'Include', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '709CA9DA-B124-4155-BE39-E857EF672D82' AND ei.[Name] = 'IX_Relationship_ToOrganization_Status' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 3);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '0abd831d-980c-400e-a74a-c0f477d36097', '709CA9DA-B124-4155-BE39-E857EF672D82', 'PK_Relationship', 'BTree', 'CLUSTERED', 1, 1, 1, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '709CA9DA-B124-4155-BE39-E857EF672D82' AND existing.[Name] = 'PK_Relationship');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '691fb0d3-f01e-460b-a9e3-688676d5351d', ei.[ID], 'FEFDAD15-7BA5-470A-A689-147D9303AB34', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '709CA9DA-B124-4155-BE39-E857EF672D82' AND ei.[Name] = 'PK_Relationship' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'f728ed0b-d039-4512-8fd2-e7a426238aff', '72E55425-8822-4E70-A075-116219CA5A5D', 'IDX_AUTO_MJ_FKEY_Activity_ActivitySyncConnectionID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '72E55425-8822-4E70-A075-116219CA5A5D' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_Activity_ActivitySyncConnectionID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '531ba5da-a2d9-4528-8c0d-cf656a6adc66', ei.[ID], '5D5AA28B-8CBC-4A15-A10B-F4B7E9DFEF86', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '72E55425-8822-4E70-A075-116219CA5A5D' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_Activity_ActivitySyncConnectionID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '65d9bafc-d305-40cb-9e42-b5c269dba2f0', '72E55425-8822-4E70-A075-116219CA5A5D', 'IDX_AUTO_MJ_FKEY_Activity_ActivityTypeID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '72E55425-8822-4E70-A075-116219CA5A5D' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_Activity_ActivityTypeID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '6b8bc47e-d827-4f91-9a4b-a55b18a20e74', ei.[ID], '79A0584E-E51E-44ED-86C0-E10087BE3D70', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '72E55425-8822-4E70-A075-116219CA5A5D' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_Activity_ActivityTypeID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '407a6bde-2125-4c30-adf2-521023151957', '72E55425-8822-4E70-A075-116219CA5A5D', 'IDX_AUTO_MJ_FKEY_Activity_AddressID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '72E55425-8822-4E70-A075-116219CA5A5D' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_Activity_AddressID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'e27610ba-cfa7-4fb5-b00c-7981d75c62fc', ei.[ID], '4D848BC2-B12B-4ECC-A5AC-11519B3962C3', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '72E55425-8822-4E70-A075-116219CA5A5D' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_Activity_AddressID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '234a9ecb-efb4-49ab-b84c-16593fc920ac', '72E55425-8822-4E70-A075-116219CA5A5D', 'IDX_AUTO_MJ_FKEY_Activity_ArtifactID', 'BTree', 'NONCLUSTERED', 0, 0, 0, '([ArtifactID] IS NOT NULL)', 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '72E55425-8822-4E70-A075-116219CA5A5D' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_Activity_ArtifactID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '62bb7bdc-ee78-41f5-825d-5c299a9be277', ei.[ID], 'C5FC4267-5216-4260-9252-7A3469109CFF', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '72E55425-8822-4E70-A075-116219CA5A5D' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_Activity_ArtifactID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '3df69a9f-64e5-40e4-b5d0-c2e51a7d516a', '72E55425-8822-4E70-A075-116219CA5A5D', 'IDX_AUTO_MJ_FKEY_Activity_LoggedByUserID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '72E55425-8822-4E70-A075-116219CA5A5D' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_Activity_LoggedByUserID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'd1f84785-1377-4260-9fa3-c0ffa0178a23', ei.[ID], 'E9908FFA-72F7-4F3C-99B1-18697CFA92A2', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '72E55425-8822-4E70-A075-116219CA5A5D' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_Activity_LoggedByUserID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'ef8ed97f-74d3-44e3-8600-77a569efc890', '72E55425-8822-4E70-A075-116219CA5A5D', 'IDX_AUTO_MJ_FKEY_Activity_ParentActivityID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '72E55425-8822-4E70-A075-116219CA5A5D' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_Activity_ParentActivityID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '68829925-718d-4494-875f-1fdbbc697669', ei.[ID], 'A26E5B16-23BF-4081-990F-B72C6CF59DB9', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '72E55425-8822-4E70-A075-116219CA5A5D' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_Activity_ParentActivityID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'cd14000f-d0b0-418b-9d4d-cb0a614fdf02', '72E55425-8822-4E70-A075-116219CA5A5D', 'IX_Activity_ExternalThread', 'BTree', 'NONCLUSTERED', 0, 0, 0, '([ExternalThreadID] IS NOT NULL)', 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '72E55425-8822-4E70-A075-116219CA5A5D' AND existing.[Name] = 'IX_Activity_ExternalThread');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '74211bb4-be99-4fc2-adf0-4b561b58ba6b', ei.[ID], '5387BCAE-7CF0-417A-9A90-00A724980CD8', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '72E55425-8822-4E70-A075-116219CA5A5D' AND ei.[Name] = 'IX_Activity_ExternalThread' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '1901cf9b-93a2-40b6-94cb-f445ac8e3488', '72E55425-8822-4E70-A075-116219CA5A5D', 'IX_Activity_LoggedByStarted', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '72E55425-8822-4E70-A075-116219CA5A5D' AND existing.[Name] = 'IX_Activity_LoggedByStarted');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '5243c7bb-332a-48d3-88e8-d9685f9b0ed2', ei.[ID], 'E9908FFA-72F7-4F3C-99B1-18697CFA92A2', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '72E55425-8822-4E70-A075-116219CA5A5D' AND ei.[Name] = 'IX_Activity_LoggedByStarted' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'f0e7c755-a2bb-4899-b30c-8918a3d3c704', ei.[ID], '7D436256-F1BA-4C03-8F90-F368E1CCAF0E', NULL, 2, 'Key', 'DESC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '72E55425-8822-4E70-A075-116219CA5A5D' AND ei.[Name] = 'IX_Activity_LoggedByStarted' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 2);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'aaee4bbe-c02b-4fc2-916d-d7ec48ad5ddb', '72E55425-8822-4E70-A075-116219CA5A5D', 'IX_Activity_Parent', 'BTree', 'NONCLUSTERED', 0, 0, 0, '([ParentActivityID] IS NOT NULL)', 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '72E55425-8822-4E70-A075-116219CA5A5D' AND existing.[Name] = 'IX_Activity_Parent');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '7e8de4c6-1508-45ac-8ad2-230dcb9db987', ei.[ID], 'A26E5B16-23BF-4081-990F-B72C6CF59DB9', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '72E55425-8822-4E70-A075-116219CA5A5D' AND ei.[Name] = 'IX_Activity_Parent' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '82d9fcad-e188-4295-a13f-7bdbb14edf32', '72E55425-8822-4E70-A075-116219CA5A5D', 'IX_Activity_StartedAt', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '72E55425-8822-4E70-A075-116219CA5A5D' AND existing.[Name] = 'IX_Activity_StartedAt');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '0f407c00-e0f1-4522-9933-ff9e87feda80', ei.[ID], '7D436256-F1BA-4C03-8F90-F368E1CCAF0E', NULL, 1, 'Key', 'DESC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '72E55425-8822-4E70-A075-116219CA5A5D' AND ei.[Name] = 'IX_Activity_StartedAt' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '9876eaaa-2b04-4a44-87c5-982754d641ce', '72E55425-8822-4E70-A075-116219CA5A5D', 'IX_Activity_TypeStarted', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '72E55425-8822-4E70-A075-116219CA5A5D' AND existing.[Name] = 'IX_Activity_TypeStarted');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'fb475db5-6155-4214-b1d5-2ae9208eeb3d', ei.[ID], '79A0584E-E51E-44ED-86C0-E10087BE3D70', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '72E55425-8822-4E70-A075-116219CA5A5D' AND ei.[Name] = 'IX_Activity_TypeStarted' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '8aabeba9-939b-4d85-992a-c32f0f19f181', ei.[ID], '7D436256-F1BA-4C03-8F90-F368E1CCAF0E', NULL, 2, 'Key', 'DESC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '72E55425-8822-4E70-A075-116219CA5A5D' AND ei.[Name] = 'IX_Activity_TypeStarted' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 2);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '9c244656-456d-492c-8dcb-80b9ff7faf48', '72E55425-8822-4E70-A075-116219CA5A5D', 'PK_Activity', 'BTree', 'CLUSTERED', 1, 1, 1, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '72E55425-8822-4E70-A075-116219CA5A5D' AND existing.[Name] = 'PK_Activity');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '286df2af-5a3f-450a-a7ba-500f9e143b1b', ei.[ID], 'A77E31C4-88DF-4A47-8D5E-66D9D772027A', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '72E55425-8822-4E70-A075-116219CA5A5D' AND ei.[Name] = 'PK_Activity' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '8948f2ac-ed3a-4432-bc48-5846b249d647', '72E55425-8822-4E70-A075-116219CA5A5D', 'UQ_Activity_External', 'BTree', 'NONCLUSTERED', 1, 0, 0, '([ExternalID] IS NOT NULL)', 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '72E55425-8822-4E70-A075-116219CA5A5D' AND existing.[Name] = 'UQ_Activity_External');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '8536fa41-a21c-446c-ad66-bc11faf000db', ei.[ID], 'D52954AD-1668-4D93-8EB5-0A9430E9DD46', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '72E55425-8822-4E70-A075-116219CA5A5D' AND ei.[Name] = 'UQ_Activity_External' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'a97ecea0-ef66-4717-9423-c46f3cf368b6', ei.[ID], '1DD06BDA-9A1A-499E-921A-75F7421E8886', NULL, 2, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '72E55425-8822-4E70-A075-116219CA5A5D' AND ei.[Name] = 'UQ_Activity_External' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 2);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '02042bbc-acaa-4246-a5be-01c7564f30c3', '7355A5EF-B3BE-4D6D-B48B-5F8FD76F97B5', 'IDX_AUTO_MJ_FKEY_ContactType_CommunicationBaseMessageTypeID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '7355A5EF-B3BE-4D6D-B48B-5F8FD76F97B5' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_ContactType_CommunicationBaseMessageTypeID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '5ba0f154-9a85-47b4-9356-fc2f83a065d0', ei.[ID], '438B7DBE-F13B-42EF-97A3-5D952B58E2E3', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '7355A5EF-B3BE-4D6D-B48B-5F8FD76F97B5' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_ContactType_CommunicationBaseMessageTypeID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'd629c53c-63b7-43ac-801c-a959e79ec45e', '7355A5EF-B3BE-4D6D-B48B-5F8FD76F97B5', 'PK_ContactType', 'BTree', 'CLUSTERED', 1, 1, 1, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '7355A5EF-B3BE-4D6D-B48B-5F8FD76F97B5' AND existing.[Name] = 'PK_ContactType');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '103d4416-83e0-4f74-a245-1ce69a2e271e', ei.[ID], 'C40C2682-A2FA-4676-833B-75030293220C', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '7355A5EF-B3BE-4D6D-B48B-5F8FD76F97B5' AND ei.[Name] = 'PK_ContactType' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '394b6f2a-3577-4496-8bf2-c0d4cec142d6', '7355A5EF-B3BE-4D6D-B48B-5F8FD76F97B5', 'UQ_ContactType_Name', 'BTree', 'NONCLUSTERED', 1, 0, 0, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '7355A5EF-B3BE-4D6D-B48B-5F8FD76F97B5' AND existing.[Name] = 'UQ_ContactType_Name');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '2957bdbe-935a-4476-b6ef-a1655bbf4bc8', ei.[ID], '1D142A23-E13C-4852-9DD9-A896774C3BDA', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '7355A5EF-B3BE-4D6D-B48B-5F8FD76F97B5' AND ei.[Name] = 'UQ_ContactType_Name' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '2ca144b6-122c-4da1-9ea6-b34820f2a64d', '7A7245D1-2316-44A4-B147-A50FF19F5942', 'PK_AddressType', 'BTree', 'CLUSTERED', 1, 1, 1, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '7A7245D1-2316-44A4-B147-A50FF19F5942' AND existing.[Name] = 'PK_AddressType');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '44012f9f-7a8f-4ebc-9cb6-66ad5c1f0e42', ei.[ID], '85492901-7593-46E0-8D3D-D50ED60346D5', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '7A7245D1-2316-44A4-B147-A50FF19F5942' AND ei.[Name] = 'PK_AddressType' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '96776c1b-a560-4f46-a6fa-1157caf95739', '7A7245D1-2316-44A4-B147-A50FF19F5942', 'UQ_AddressType_Name', 'BTree', 'NONCLUSTERED', 1, 0, 0, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '7A7245D1-2316-44A4-B147-A50FF19F5942' AND existing.[Name] = 'UQ_AddressType_Name');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'ee0cb40c-8c0c-4689-8c1b-17ed3c48dfe4', ei.[ID], 'B93AA266-FAA5-461D-B32B-A0F26C698B2C', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '7A7245D1-2316-44A4-B147-A50FF19F5942' AND ei.[Name] = 'UQ_AddressType_Name' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'd6fce8cb-6a7e-4890-bac5-7b1e78d931e1', '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F', 'IDX_AUTO_MJ_FKEY_Person_LinkedUserID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_Person_LinkedUserID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'cbb22806-5821-4950-b30a-d215070567ac', ei.[ID], '79F1EEAB-367E-4B45-A9B8-75639F6410CB', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_Person_LinkedUserID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'ea37181f-cc89-437f-95ea-a692a1a9a362', '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F', 'IDX_AUTO_MJ_FKEY_Person_SeniorityLevelID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_Person_SeniorityLevelID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '402faed2-2ad4-4e7c-88c4-6fa03c049c91', ei.[ID], 'EB506B92-343C-434D-B21F-12CFECDA3D3B', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_Person_SeniorityLevelID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '848217dd-6dcc-49e2-88a0-c4a5ea0d1161', '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F', 'IDX_AUTO_MJ_FKEY_Person_SupervisorPersonID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_Person_SupervisorPersonID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'ff2374cc-0594-4095-bc51-6e7542b81ef2', ei.[ID], 'D327403D-481D-4C07-9D8D-0C6628578B61', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_Person_SupervisorPersonID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '2eb9f5c0-d370-40c4-ba71-ecca6ca73442', '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F', 'IX_Person_DisplayName', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' AND existing.[Name] = 'IX_Person_DisplayName');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'a7fb68f5-d511-4665-9299-c10d99105543', ei.[ID], '76D49448-C586-4701-9FFF-63F390EC78C0', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' AND ei.[Name] = 'IX_Person_DisplayName' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '1f2d70f1-4981-47b2-a9cd-596cf1cc1dfa', '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F', 'IX_Person_Email', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' AND existing.[Name] = 'IX_Person_Email');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '9bba40b4-8655-48ee-a97d-7c9dbb918758', ei.[ID], 'F6B2A29B-CFE9-410D-9732-3AE2ACF44DC0', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' AND ei.[Name] = 'IX_Person_Email' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '0b265850-f653-4153-93b4-bfcd1a9a0c8a', '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F', 'IX_Person_EmailDomain', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' AND existing.[Name] = 'IX_Person_EmailDomain');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'c1251ccb-15af-4622-af97-21acb8fd4d53', ei.[ID], '5F79A492-3538-46D5-8047-FF545F674B58', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' AND ei.[Name] = 'IX_Person_EmailDomain' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'd87f63eb-5bfd-4aeb-94a9-51b6e65ac200', '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F', 'IX_Person_LastName', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' AND existing.[Name] = 'IX_Person_LastName');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '985d4950-a540-478d-a5c6-105dba0de194', ei.[ID], '09AD91DA-42C7-44F4-AE71-5AC6E50D7657', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' AND ei.[Name] = 'IX_Person_LastName' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'a80846ea-79fa-4b25-b63a-9734d5307207', '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F', 'IX_Person_Title', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' AND existing.[Name] = 'IX_Person_Title');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '7baaf446-cf4e-40b1-9e4c-a01632595b95', ei.[ID], '0B992115-7C59-4D6E-A49E-DDAE2D7E9056', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' AND ei.[Name] = 'IX_Person_Title' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '47bbd9ba-ae4c-4c43-8e3d-c7655f5becbd', '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F', 'PK_Person', 'BTree', 'CLUSTERED', 1, 1, 1, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' AND existing.[Name] = 'PK_Person');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '5820add9-8bdf-48f5-b947-a735e17de6b3', ei.[ID], '2A0B54F1-94F8-466C-86C2-931E200258C1', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' AND ei.[Name] = 'PK_Person' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'a0b0d324-cec8-435e-8bc8-ef2cccc78cc3', '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F', 'UQ_Person_LinkedUserID', 'BTree', 'NONCLUSTERED', 1, 0, 0, '([LinkedUserID] IS NOT NULL)', 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' AND existing.[Name] = 'UQ_Person_LinkedUserID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'e0af0a70-37de-4042-9696-d8ae2d14238c', ei.[ID], '79F1EEAB-367E-4B45-A9B8-75639F6410CB', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' AND ei.[Name] = 'UQ_Person_LinkedUserID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '036edd4d-3d69-49ac-872d-f4f8832a49c9', '7ED9F26E-B01D-472A-87C9-B163287F80B4', 'IDX_AUTO_MJ_FKEY_ActivitySyncRuleSet_ActivitySyncProviderTypeID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '7ED9F26E-B01D-472A-87C9-B163287F80B4' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_ActivitySyncRuleSet_ActivitySyncProviderTypeID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '7676e2a7-4bc7-48ef-bd04-d03563eeb0ac', ei.[ID], '1CB40317-E514-4BB1-86BF-C8B2B18AE84C', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '7ED9F26E-B01D-472A-87C9-B163287F80B4' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_ActivitySyncRuleSet_ActivitySyncProviderTypeID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'c3ffe101-c55f-4fb0-ac03-bd190c4f46b1', '7ED9F26E-B01D-472A-87C9-B163287F80B4', 'PK_ActivitySyncRuleSet', 'BTree', 'CLUSTERED', 1, 1, 1, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '7ED9F26E-B01D-472A-87C9-B163287F80B4' AND existing.[Name] = 'PK_ActivitySyncRuleSet');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '07daccf0-fedd-4fd2-a739-341dda36230a', ei.[ID], '5F781A56-A58E-4F5E-9FB6-9E602BC31892', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '7ED9F26E-B01D-472A-87C9-B163287F80B4' AND ei.[Name] = 'PK_ActivitySyncRuleSet' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '039dc742-3477-4344-85b0-d79b85dbe8e4', '7ED9F26E-B01D-472A-87C9-B163287F80B4', 'UQ_ActivitySyncRuleSet_Name', 'BTree', 'NONCLUSTERED', 1, 0, 0, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '7ED9F26E-B01D-472A-87C9-B163287F80B4' AND existing.[Name] = 'UQ_ActivitySyncRuleSet_Name');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '46b2b15e-a193-4ad8-a818-137e43bfa69a', ei.[ID], '7B94C459-6D4F-45F6-85A8-C6F436D83B1C', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '7ED9F26E-B01D-472A-87C9-B163287F80B4' AND ei.[Name] = 'UQ_ActivitySyncRuleSet_Name' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'a9bab34c-7741-49ab-9010-0c35652b5df8', '8B748643-85FF-4B07-B3B6-B12EC7A399E6', 'IDX_AUTO_MJ_FKEY_ActivityType_ParentID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '8B748643-85FF-4B07-B3B6-B12EC7A399E6' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_ActivityType_ParentID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '85efb27c-9a32-4b1a-ae2f-22832c2677f4', ei.[ID], 'E5C6BFB4-2982-484E-A283-AFC12FDF6D70', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '8B748643-85FF-4B07-B3B6-B12EC7A399E6' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_ActivityType_ParentID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '7394d8db-a90c-4621-8fda-a0c549fa086e', '8B748643-85FF-4B07-B3B6-B12EC7A399E6', 'PK_ActivityType', 'BTree', 'CLUSTERED', 1, 1, 1, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '8B748643-85FF-4B07-B3B6-B12EC7A399E6' AND existing.[Name] = 'PK_ActivityType');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'e3fc6070-9186-471a-997b-1ca587b48cfa', ei.[ID], '949600DE-A026-42B7-AF7C-606E9264A457', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '8B748643-85FF-4B07-B3B6-B12EC7A399E6' AND ei.[Name] = 'PK_ActivityType' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '802b631a-755f-4218-940a-2fc280a2bba5', '8B748643-85FF-4B07-B3B6-B12EC7A399E6', 'UQ_ActivityType_Code', 'BTree', 'NONCLUSTERED', 1, 0, 0, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '8B748643-85FF-4B07-B3B6-B12EC7A399E6' AND existing.[Name] = 'UQ_ActivityType_Code');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'b7837f97-2757-4b5f-9952-36ac31edc02c', ei.[ID], 'AD452F63-2C28-483E-8116-179F12FCB127', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '8B748643-85FF-4B07-B3B6-B12EC7A399E6' AND ei.[Name] = 'UQ_ActivityType_Code' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'b6ff03e7-9fcd-4920-a703-35df35fbb6c2', '8B748643-85FF-4B07-B3B6-B12EC7A399E6', 'UQ_ActivityType_Name', 'BTree', 'NONCLUSTERED', 1, 0, 0, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '8B748643-85FF-4B07-B3B6-B12EC7A399E6' AND existing.[Name] = 'UQ_ActivityType_Name');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '53116fc2-aea2-4684-98f3-7107774d998f', ei.[ID], '94794ECA-D49C-49BE-9B15-6964F56D102C', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '8B748643-85FF-4B07-B3B6-B12EC7A399E6' AND ei.[Name] = 'UQ_ActivityType_Name' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'fa2e2bcf-bebd-4be4-bb28-810c072ae802', '9C48DF77-E4A1-4ADB-AABF-916F5798B894', 'IDX_ActivityLink_EntityID_RecordUUID', 'BTree', 'NONCLUSTERED', 0, 0, 0, '([EntityID] IS NOT NULL)', 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '9C48DF77-E4A1-4ADB-AABF-916F5798B894' AND existing.[Name] = 'IDX_ActivityLink_EntityID_RecordUUID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'bcf247db-c476-4996-b168-08c53c846ee3', ei.[ID], '771D21DD-7AAB-42E3-BC00-F147B7767D99', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '9C48DF77-E4A1-4ADB-AABF-916F5798B894' AND ei.[Name] = 'IDX_ActivityLink_EntityID_RecordUUID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'efd13b65-c85c-49f2-b497-255e62eba3d0', ei.[ID], '4ED775E0-CC02-4BFF-B76C-0D1CAAE2EE53', NULL, 2, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '9C48DF77-E4A1-4ADB-AABF-916F5798B894' AND ei.[Name] = 'IDX_ActivityLink_EntityID_RecordUUID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 2);
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '545b797a-c5c8-4342-a6c6-6719dfc5b31f', ei.[ID], '2263EC18-32FF-4E2C-A277-78FBECA31EA0', NULL, 3, 'Include', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '9C48DF77-E4A1-4ADB-AABF-916F5798B894' AND ei.[Name] = 'IDX_ActivityLink_EntityID_RecordUUID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 3);
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'c471b8dc-4a8d-4d20-9c7c-2f63d9190082', ei.[ID], 'FF3B032B-00DF-4B00-98C2-E83C4E634DF5', NULL, 4, 'Include', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '9C48DF77-E4A1-4ADB-AABF-916F5798B894' AND ei.[Name] = 'IDX_ActivityLink_EntityID_RecordUUID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 4);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '63850d1d-2a54-4067-a2d4-f9160ec16fbe', '9C48DF77-E4A1-4ADB-AABF-916F5798B894', 'IDX_AUTO_MJ_FKEY_ActivityLink_ActivityID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '9C48DF77-E4A1-4ADB-AABF-916F5798B894' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_ActivityLink_ActivityID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'dd3c67f1-d190-4b77-8151-11021b669cf9', ei.[ID], '2263EC18-32FF-4E2C-A277-78FBECA31EA0', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '9C48DF77-E4A1-4ADB-AABF-916F5798B894' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_ActivityLink_ActivityID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'e637d065-6247-4c3b-b698-64fef6a3abcf', '9C48DF77-E4A1-4ADB-AABF-916F5798B894', 'IDX_AUTO_MJ_FKEY_ActivityLink_EntityID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '9C48DF77-E4A1-4ADB-AABF-916F5798B894' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_ActivityLink_EntityID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '74cbfbb3-0354-4452-bfcc-9879b10fb687', ei.[ID], '771D21DD-7AAB-42E3-BC00-F147B7767D99', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '9C48DF77-E4A1-4ADB-AABF-916F5798B894' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_ActivityLink_EntityID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '41108fa1-a5e7-47fb-b53b-6eeec4969e50', '9C48DF77-E4A1-4ADB-AABF-916F5798B894', 'IX_ActivityLink_EntityRecord', 'BTree', 'NONCLUSTERED', 0, 0, 0, '([EntityID] IS NOT NULL)', 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '9C48DF77-E4A1-4ADB-AABF-916F5798B894' AND existing.[Name] = 'IX_ActivityLink_EntityRecord');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '9e5e714e-2bc4-4387-a2eb-e6c377c08b04', ei.[ID], '771D21DD-7AAB-42E3-BC00-F147B7767D99', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '9C48DF77-E4A1-4ADB-AABF-916F5798B894' AND ei.[Name] = 'IX_ActivityLink_EntityRecord' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '4bb5e784-0fd1-40e7-8dc3-d78a21fed4d5', ei.[ID], '5A697780-0A1A-4335-840E-90F6E8B1F432', NULL, 2, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '9C48DF77-E4A1-4ADB-AABF-916F5798B894' AND ei.[Name] = 'IX_ActivityLink_EntityRecord' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 2);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '9b5e1e82-58a3-47d1-97ac-4ee39b2802a4', '9C48DF77-E4A1-4ADB-AABF-916F5798B894', 'IX_ActivityLink_Identity', 'BTree', 'NONCLUSTERED', 0, 0, 0, '([IdentityKind] IS NOT NULL)', 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '9C48DF77-E4A1-4ADB-AABF-916F5798B894' AND existing.[Name] = 'IX_ActivityLink_Identity');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'd07683da-aaa1-4491-95cb-bb5488da936a', ei.[ID], '4C13D5F6-4517-474B-B7EB-4455553B741D', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '9C48DF77-E4A1-4ADB-AABF-916F5798B894' AND ei.[Name] = 'IX_ActivityLink_Identity' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'b2ff3dfc-bcb4-4a81-aa23-d064fc4aee89', ei.[ID], 'D578E3D7-D0A9-49FD-A85E-B15C56BB9C2B', NULL, 2, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '9C48DF77-E4A1-4ADB-AABF-916F5798B894' AND ei.[Name] = 'IX_ActivityLink_Identity' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 2);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '37e6921c-4a55-4b4e-8657-fda51a7d117f', '9C48DF77-E4A1-4ADB-AABF-916F5798B894', 'PK_ActivityLink', 'BTree', 'CLUSTERED', 1, 1, 1, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '9C48DF77-E4A1-4ADB-AABF-916F5798B894' AND existing.[Name] = 'PK_ActivityLink');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '58c640ff-caa2-4289-9cd2-837910f582a0', ei.[ID], 'E257EA9A-B9C9-4294-A189-0B84575FBD9E', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '9C48DF77-E4A1-4ADB-AABF-916F5798B894' AND ei.[Name] = 'PK_ActivityLink' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'c5d66fc1-5d93-4a25-a902-61ccb0edf512', '9C48DF77-E4A1-4ADB-AABF-916F5798B894', 'UQ_ActivityLink_Resolved', 'BTree', 'NONCLUSTERED', 1, 0, 0, '([EntityID] IS NOT NULL)', 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '9C48DF77-E4A1-4ADB-AABF-916F5798B894' AND existing.[Name] = 'UQ_ActivityLink_Resolved');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '373c7417-bca6-42ae-95af-901e913dc947', ei.[ID], '2263EC18-32FF-4E2C-A277-78FBECA31EA0', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '9C48DF77-E4A1-4ADB-AABF-916F5798B894' AND ei.[Name] = 'UQ_ActivityLink_Resolved' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '6f1ea56c-b0f4-4f95-8b2a-c16511a2976a', ei.[ID], 'FF3B032B-00DF-4B00-98C2-E83C4E634DF5', NULL, 2, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '9C48DF77-E4A1-4ADB-AABF-916F5798B894' AND ei.[Name] = 'UQ_ActivityLink_Resolved' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 2);
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'b577b8c4-2af2-4b88-8c9c-8b8ce8b53422', ei.[ID], '771D21DD-7AAB-42E3-BC00-F147B7767D99', NULL, 3, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '9C48DF77-E4A1-4ADB-AABF-916F5798B894' AND ei.[Name] = 'UQ_ActivityLink_Resolved' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 3);
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'aff53b42-b378-4467-b04a-c56d4b6b99c1', ei.[ID], '5A697780-0A1A-4335-840E-90F6E8B1F432', NULL, 4, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '9C48DF77-E4A1-4ADB-AABF-916F5798B894' AND ei.[Name] = 'UQ_ActivityLink_Resolved' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 4);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '46b123d2-ae1a-40b1-8f98-d8772120a9e3', '9C48DF77-E4A1-4ADB-AABF-916F5798B894', 'UQ_ActivityLink_Unresolved', 'BTree', 'NONCLUSTERED', 1, 0, 0, '([IdentityKind] IS NOT NULL)', 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '9C48DF77-E4A1-4ADB-AABF-916F5798B894' AND existing.[Name] = 'UQ_ActivityLink_Unresolved');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '4d093b7f-db29-419a-9519-84cfdea76954', ei.[ID], '2263EC18-32FF-4E2C-A277-78FBECA31EA0', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '9C48DF77-E4A1-4ADB-AABF-916F5798B894' AND ei.[Name] = 'UQ_ActivityLink_Unresolved' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'a5baa36e-265e-4c83-a7a2-e6c0340e87ff', ei.[ID], 'FF3B032B-00DF-4B00-98C2-E83C4E634DF5', NULL, 2, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '9C48DF77-E4A1-4ADB-AABF-916F5798B894' AND ei.[Name] = 'UQ_ActivityLink_Unresolved' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 2);
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '4da1a237-c62b-439c-af93-f3e6d897111c', ei.[ID], '4C13D5F6-4517-474B-B7EB-4455553B741D', NULL, 3, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '9C48DF77-E4A1-4ADB-AABF-916F5798B894' AND ei.[Name] = 'UQ_ActivityLink_Unresolved' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 3);
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'eae5b26a-92ef-496f-9d47-11d899a0cd04', ei.[ID], 'D578E3D7-D0A9-49FD-A85E-B15C56BB9C2B', NULL, 4, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '9C48DF77-E4A1-4ADB-AABF-916F5798B894' AND ei.[Name] = 'UQ_ActivityLink_Unresolved' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 4);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'e592e7cf-8ec4-4884-8350-c6ac02b16085', 'A77D9725-4871-484B-99F0-F65461D7ABEE', 'PK_OrganizationType', 'BTree', 'CLUSTERED', 1, 1, 1, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'A77D9725-4871-484B-99F0-F65461D7ABEE' AND existing.[Name] = 'PK_OrganizationType');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'd6cb469f-7b3e-40eb-b349-e738005bf7c8', ei.[ID], '665481AD-FC97-49BE-A98C-AB58AA509F59', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'A77D9725-4871-484B-99F0-F65461D7ABEE' AND ei.[Name] = 'PK_OrganizationType' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '485bb9c5-ec03-4244-8569-16ef3966f710', 'A77D9725-4871-484B-99F0-F65461D7ABEE', 'UQ_OrganizationType_Name', 'BTree', 'NONCLUSTERED', 1, 0, 0, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'A77D9725-4871-484B-99F0-F65461D7ABEE' AND existing.[Name] = 'UQ_OrganizationType_Name');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '8bcaa224-cf71-4d57-b7fd-060285035663', ei.[ID], '82F2CDBC-8793-4FE4-BFCA-380A8A22F41F', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'A77D9725-4871-484B-99F0-F65461D7ABEE' AND ei.[Name] = 'UQ_OrganizationType_Name' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '5fa4a2e0-929e-4685-a643-afe8a7626d15', 'AC16B066-9460-44F5-B027-3FD397E61F34', 'IDX_AUTO_MJ_FKEY_ActivitySyncRunDetail_ActivityID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'AC16B066-9460-44F5-B027-3FD397E61F34' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_ActivitySyncRunDetail_ActivityID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '85e95379-aabc-4e41-b416-0d99bba4f71a', ei.[ID], '4087A170-CD32-4B2A-A59E-E2747F272AA8', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'AC16B066-9460-44F5-B027-3FD397E61F34' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_ActivitySyncRunDetail_ActivityID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '06b2ecb4-de61-4932-9e64-cd079db5d650', 'AC16B066-9460-44F5-B027-3FD397E61F34', 'IDX_AUTO_MJ_FKEY_ActivitySyncRunDetail_ActivitySyncExclusionID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'AC16B066-9460-44F5-B027-3FD397E61F34' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_ActivitySyncRunDetail_ActivitySyncExclusionID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'a62d7d7a-2aae-4a4a-abd4-671213cd55a2', ei.[ID], 'B7BE5C0E-E4D5-42FC-9B82-C0FD25DE4B2A', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'AC16B066-9460-44F5-B027-3FD397E61F34' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_ActivitySyncRunDetail_ActivitySyncExclusionID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'fd2c085c-a70f-4642-beb5-9b61f94667e2', 'AC16B066-9460-44F5-B027-3FD397E61F34', 'IDX_AUTO_MJ_FKEY_ActivitySyncRunDetail_ActivitySyncRuleID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'AC16B066-9460-44F5-B027-3FD397E61F34' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_ActivitySyncRunDetail_ActivitySyncRuleID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '4d9a52a7-da41-488a-9c0a-e415b9c4603b', ei.[ID], 'F9D3B360-0DA7-4FB7-AC4F-8CA065AA9BF3', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'AC16B066-9460-44F5-B027-3FD397E61F34' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_ActivitySyncRunDetail_ActivitySyncRuleID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '439db838-445e-4da5-9211-3ace8f1fdb95', 'AC16B066-9460-44F5-B027-3FD397E61F34', 'IDX_AUTO_MJ_FKEY_ActivitySyncRunDetail_ActivitySyncRunID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'AC16B066-9460-44F5-B027-3FD397E61F34' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_ActivitySyncRunDetail_ActivitySyncRunID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '6d7587d0-7633-46cc-a6ea-05beb4643578', ei.[ID], '92DD62BB-D66F-401B-8830-33B3246B0E26', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'AC16B066-9460-44F5-B027-3FD397E61F34' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_ActivitySyncRunDetail_ActivitySyncRunID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '5e0038b8-5258-44dc-9cea-6aef3178cad0', 'AC16B066-9460-44F5-B027-3FD397E61F34', 'IDX_AUTO_MJ_FKEY_ActivitySyncRunDetail_EncryptionKeyID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'AC16B066-9460-44F5-B027-3FD397E61F34' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_ActivitySyncRunDetail_EncryptionKeyID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'b9ff8c2f-caa2-4d42-9ca0-84086697d180', ei.[ID], '1E55257F-D2BE-4817-82C9-723AEE6F8E42', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'AC16B066-9460-44F5-B027-3FD397E61F34' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_ActivitySyncRunDetail_EncryptionKeyID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '310d3b16-599a-4660-b3da-f33a2751f02b', 'AC16B066-9460-44F5-B027-3FD397E61F34', 'PK_ActivitySyncRunDetail', 'BTree', 'CLUSTERED', 1, 1, 1, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'AC16B066-9460-44F5-B027-3FD397E61F34' AND existing.[Name] = 'PK_ActivitySyncRunDetail');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'c5f09666-48f9-46c6-8a9b-7194dd138456', ei.[ID], '87194352-7D59-4BB2-AF24-C815D3D43892', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'AC16B066-9460-44F5-B027-3FD397E61F34' AND ei.[Name] = 'PK_ActivitySyncRunDetail' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '9f36a5e5-2a8e-4abd-acc7-871ee7b06769', 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75', 'IDX_AUTO_MJ_FKEY_ActivitySyncProviderType_DefaultEncryptionKeyID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_ActivitySyncProviderType_DefaultEncryptionKeyID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '620e08ce-7595-4695-bd29-91e56fdb45e6', ei.[ID], '5E2EFFE9-2376-454D-8F8C-7E967E27E485', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_ActivitySyncProviderType_DefaultEncryptionKeyID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '28f453f0-7cd8-41b4-9c74-1f47dba61ddb', 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75', 'IDX_AUTO_MJ_FKEY_ActivitySyncProviderType_DefaultStorageProviderID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_ActivitySyncProviderType_DefaultStorageProviderID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '374190e7-c662-4e7a-9147-5c9246de2ffc', ei.[ID], 'D1C50585-1359-49B7-A011-6D590570B9E1', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_ActivitySyncProviderType_DefaultStorageProviderID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'd173c0b8-a36a-4220-970c-52a314bba10e', 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75', 'PK_ActivitySyncProviderType', 'BTree', 'CLUSTERED', 1, 1, 1, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75' AND existing.[Name] = 'PK_ActivitySyncProviderType');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'fa2bd34a-258d-4cc5-961e-3990c1c155e5', ei.[ID], '57A720BD-8CB1-4429-95DD-150C529FF1DD', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75' AND ei.[Name] = 'PK_ActivitySyncProviderType' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'c11c5359-ae52-418c-acd5-778a2a6c4125', 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75', 'UQ_ActivitySyncProviderType_Code', 'BTree', 'NONCLUSTERED', 1, 0, 0, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75' AND existing.[Name] = 'UQ_ActivitySyncProviderType_Code');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'd441fac4-6ba0-4dc2-b45b-842348deedb5', ei.[ID], '52553D7E-79DA-4DFD-9CC3-5F551E411DE5', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75' AND ei.[Name] = 'UQ_ActivitySyncProviderType_Code' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '1d4b5dd9-35f8-4cbb-b53c-9509ac521b18', 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75', 'UQ_ActivitySyncProviderType_Name', 'BTree', 'NONCLUSTERED', 1, 0, 0, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75' AND existing.[Name] = 'UQ_ActivitySyncProviderType_Name');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '1d62150b-590e-42c7-a5a2-45b35f118cd7', ei.[ID], 'E3A328E8-5B81-48D7-9021-21EF3E67E3C2', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75' AND ei.[Name] = 'UQ_ActivitySyncProviderType_Name' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '3422c0a5-f679-4aa7-8c37-1ecee4a3147b', 'ADCD72CB-B817-4FBC-97A4-80EE770376D1', 'PK_SeniorityLevel', 'BTree', 'CLUSTERED', 1, 1, 1, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'ADCD72CB-B817-4FBC-97A4-80EE770376D1' AND existing.[Name] = 'PK_SeniorityLevel');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '74c12e7a-60ab-4146-9240-743a979f2c18', ei.[ID], '715DAFB6-F807-4006-B232-1F683108E7CA', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'ADCD72CB-B817-4FBC-97A4-80EE770376D1' AND ei.[Name] = 'PK_SeniorityLevel' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '258130ad-ff8a-4803-802f-7043683656da', 'ADCD72CB-B817-4FBC-97A4-80EE770376D1', 'UQ_SeniorityLevel_Name', 'BTree', 'NONCLUSTERED', 1, 0, 0, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'ADCD72CB-B817-4FBC-97A4-80EE770376D1' AND existing.[Name] = 'UQ_SeniorityLevel_Name');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'ce796cdb-eb7a-4241-ab0c-04175ccffc23', ei.[ID], 'A395C9B8-2C44-46AC-BB4C-ACD807C29722', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'ADCD72CB-B817-4FBC-97A4-80EE770376D1' AND ei.[Name] = 'UQ_SeniorityLevel_Name' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '3283e3e5-3f64-4256-b077-eeacc7cc5257', 'B453313C-D2FE-4BB9-9E6F-1D048495299D', 'PK_JobFunction', 'BTree', 'CLUSTERED', 1, 1, 1, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'B453313C-D2FE-4BB9-9E6F-1D048495299D' AND existing.[Name] = 'PK_JobFunction');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'f82dcebf-44e8-4906-b656-1b3e6705de90', ei.[ID], 'A6F8C6FC-E516-419F-BC16-3EECB07A0EA0', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'B453313C-D2FE-4BB9-9E6F-1D048495299D' AND ei.[Name] = 'PK_JobFunction' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '898b0022-f473-4a9f-a244-f2ef71da52b6', 'B453313C-D2FE-4BB9-9E6F-1D048495299D', 'UQ_JobFunction_Name', 'BTree', 'NONCLUSTERED', 1, 0, 0, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'B453313C-D2FE-4BB9-9E6F-1D048495299D' AND existing.[Name] = 'UQ_JobFunction_Name');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '05f495c8-43d6-4353-9dfb-999d15ea9f02', ei.[ID], '6E943F80-E01F-4B7E-8FE8-ECF10A20C56D', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'B453313C-D2FE-4BB9-9E6F-1D048495299D' AND ei.[Name] = 'UQ_JobFunction_Name' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '25c7e16e-1ed4-48a8-af16-37631eb2ece6', 'C22591BB-B33A-439C-9567-5494A7B71D8A', 'IDX_AUTO_MJ_FKEY_ActivitySyncConnection_ActivitySyncProviderTypeID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'C22591BB-B33A-439C-9567-5494A7B71D8A' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_ActivitySyncConnection_ActivitySyncProviderTypeID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'f1d5a507-30f3-4d9f-8310-ce7e1428a395', ei.[ID], '0EEEFD0A-3809-4BE9-B54E-C7C7EFC8DBD0', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'C22591BB-B33A-439C-9567-5494A7B71D8A' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_ActivitySyncConnection_ActivitySyncProviderTypeID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '1b45992c-a49a-49fa-89f6-96149359a337', 'C22591BB-B33A-439C-9567-5494A7B71D8A', 'IDX_AUTO_MJ_FKEY_ActivitySyncConnection_EncryptionKeyID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'C22591BB-B33A-439C-9567-5494A7B71D8A' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_ActivitySyncConnection_EncryptionKeyID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '011b16c1-dbad-48f7-bbc5-72982993b8fe', ei.[ID], '2A5381DD-A180-4E03-9C04-9815703DDEE3', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'C22591BB-B33A-439C-9567-5494A7B71D8A' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_ActivitySyncConnection_EncryptionKeyID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'b88b0a85-d02f-415e-ac7a-667bb64760bd', 'C22591BB-B33A-439C-9567-5494A7B71D8A', 'IDX_AUTO_MJ_FKEY_ActivitySyncConnection_OwnerUserID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'C22591BB-B33A-439C-9567-5494A7B71D8A' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_ActivitySyncConnection_OwnerUserID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '6961efca-fb1a-48cd-95b0-9d4ad11c7354', ei.[ID], 'C875E212-006C-44F9-9A31-D19F78D5146B', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'C22591BB-B33A-439C-9567-5494A7B71D8A' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_ActivitySyncConnection_OwnerUserID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'df580c4d-7305-4f03-96fd-f3b8abb4a779', 'C22591BB-B33A-439C-9567-5494A7B71D8A', 'IDX_AUTO_MJ_FKEY_ActivitySyncConnection_StorageProviderID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'C22591BB-B33A-439C-9567-5494A7B71D8A' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_ActivitySyncConnection_StorageProviderID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'bdc8fd13-f2f7-4db5-adab-bb221a0ec829', ei.[ID], '136FF7B4-BC67-4C96-98B2-9FD82C21363B', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'C22591BB-B33A-439C-9567-5494A7B71D8A' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_ActivitySyncConnection_StorageProviderID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'cc92d230-c5f6-4aa1-9aef-d47d0838faa5', 'C22591BB-B33A-439C-9567-5494A7B71D8A', 'PK_ActivitySyncConnection', 'BTree', 'CLUSTERED', 1, 1, 1, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'C22591BB-B33A-439C-9567-5494A7B71D8A' AND existing.[Name] = 'PK_ActivitySyncConnection');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'ad16ffbc-8b34-43c3-9cd5-ccc741fc63c8', ei.[ID], '7652BFF2-EDE4-4E6D-9789-C3DF01D6D909', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'C22591BB-B33A-439C-9567-5494A7B71D8A' AND ei.[Name] = 'PK_ActivitySyncConnection' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '5d175c53-7f27-4f27-a381-3e0c882d7842', 'C22591BB-B33A-439C-9567-5494A7B71D8A', 'UQ_ActivitySyncConnection_Name', 'BTree', 'NONCLUSTERED', 1, 0, 0, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'C22591BB-B33A-439C-9567-5494A7B71D8A' AND existing.[Name] = 'UQ_ActivitySyncConnection_Name');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '9258927c-89b7-414f-87a7-ea73a1e65634', ei.[ID], 'D06C399C-6939-4BC0-950C-93E4899405AC', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'C22591BB-B33A-439C-9567-5494A7B71D8A' AND ei.[Name] = 'UQ_ActivitySyncConnection_Name' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'cf21b399-8b5c-4b77-81fc-a584f4d7b09e', 'C70448F9-9792-41D7-A82C-784B66429D54', 'IDX_AUTO_MJ_FKEY_Organization_LinkedCompanyID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'C70448F9-9792-41D7-A82C-784B66429D54' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_Organization_LinkedCompanyID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '5efdb019-6b03-4520-b3bb-a6f3e79173ea', ei.[ID], '04B281B0-5773-482C-A550-5BDDFA23011E', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'C70448F9-9792-41D7-A82C-784B66429D54' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_Organization_LinkedCompanyID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'e255d8d5-a781-490e-a61d-0237fc83e027', 'C70448F9-9792-41D7-A82C-784B66429D54', 'IDX_AUTO_MJ_FKEY_Organization_OrganizationTypeID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'C70448F9-9792-41D7-A82C-784B66429D54' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_Organization_OrganizationTypeID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '11e82771-6541-4131-9fc4-f94a0a3490f6', ei.[ID], '9E6FCD82-BCDF-443A-A87D-E16EEF761068', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'C70448F9-9792-41D7-A82C-784B66429D54' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_Organization_OrganizationTypeID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '7f38a7aa-f651-4691-aebd-38aa9d999873', 'C70448F9-9792-41D7-A82C-784B66429D54', 'IDX_AUTO_MJ_FKEY_Organization_ParentID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'C70448F9-9792-41D7-A82C-784B66429D54' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_Organization_ParentID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '5cf3cbe5-26d1-4fbc-9158-f315e1097349', ei.[ID], 'D78A9DB0-2ED9-4D73-A408-24B0E03981C9', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'C70448F9-9792-41D7-A82C-784B66429D54' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_Organization_ParentID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'a641f561-771f-4a9f-9a1d-02de4bc401ad', 'C70448F9-9792-41D7-A82C-784B66429D54', 'IX_Organization_Acronym', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'C70448F9-9792-41D7-A82C-784B66429D54' AND existing.[Name] = 'IX_Organization_Acronym');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'eeb9cc0a-d9db-4898-b208-e3d101131ef7', ei.[ID], '72FB8C84-F602-4D27-AB5D-7820998C97F7', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'C70448F9-9792-41D7-A82C-784B66429D54' AND ei.[Name] = 'IX_Organization_Acronym' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '03a54ea9-49e1-4706-a5f4-dd01fc050317', 'C70448F9-9792-41D7-A82C-784B66429D54', 'IX_Organization_Email', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'C70448F9-9792-41D7-A82C-784B66429D54' AND existing.[Name] = 'IX_Organization_Email');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'f140fce0-1776-420c-b50a-1b30935b8be3', ei.[ID], '46B9D67F-3365-47B4-BFE1-6BB932392AE3', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'C70448F9-9792-41D7-A82C-784B66429D54' AND ei.[Name] = 'IX_Organization_Email' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '958c0bb7-0284-4eb9-9b95-f986e079df7f', 'C70448F9-9792-41D7-A82C-784B66429D54', 'IX_Organization_LegalName', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'C70448F9-9792-41D7-A82C-784B66429D54' AND existing.[Name] = 'IX_Organization_LegalName');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'b8b5f45b-1f67-4cc2-9ce9-712386f8c5e0', ei.[ID], '28DAA78C-FABD-438D-8F24-055987B58B60', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'C70448F9-9792-41D7-A82C-784B66429D54' AND ei.[Name] = 'IX_Organization_LegalName' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '96c46b23-cc89-403c-8c01-704ecbe2b8e2', 'C70448F9-9792-41D7-A82C-784B66429D54', 'IX_Organization_Name', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'C70448F9-9792-41D7-A82C-784B66429D54' AND existing.[Name] = 'IX_Organization_Name');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '62fbff01-b099-4593-b948-1a38ce984ab9', ei.[ID], '9F465E98-0614-4987-BED8-90B8A1450685', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'C70448F9-9792-41D7-A82C-784B66429D54' AND ei.[Name] = 'IX_Organization_Name' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '8d94aca5-aa06-4352-83d5-5c1e7da432b8', 'C70448F9-9792-41D7-A82C-784B66429D54', 'IX_Organization_TaxID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'C70448F9-9792-41D7-A82C-784B66429D54' AND existing.[Name] = 'IX_Organization_TaxID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'cbf4ae96-8575-48e1-8b58-b53e2388552a', ei.[ID], '3A676695-4DEE-4A2E-95E5-00A96DE43DAD', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'C70448F9-9792-41D7-A82C-784B66429D54' AND ei.[Name] = 'IX_Organization_TaxID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'a8a1aa40-a99d-426d-8979-0c329a6474b8', 'C70448F9-9792-41D7-A82C-784B66429D54', 'IX_Organization_WebsiteDomain', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'C70448F9-9792-41D7-A82C-784B66429D54' AND existing.[Name] = 'IX_Organization_WebsiteDomain');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '2e0fdffa-af4a-4c29-9a7e-f82f816a99e7', ei.[ID], 'B132DCAC-4F9F-4E98-9116-BE13AFD0E71A', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'C70448F9-9792-41D7-A82C-784B66429D54' AND ei.[Name] = 'IX_Organization_WebsiteDomain' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '2461e0ac-037e-4c5e-9ce3-316cc3e975cd', 'C70448F9-9792-41D7-A82C-784B66429D54', 'PK_Organization', 'BTree', 'CLUSTERED', 1, 1, 1, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'C70448F9-9792-41D7-A82C-784B66429D54' AND existing.[Name] = 'PK_Organization');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '063a8a3f-7693-44fa-a02a-c837f2a8e4d8', ei.[ID], 'B194EE44-85DB-4D2A-A76F-9FEB0B5F1AEB', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'C70448F9-9792-41D7-A82C-784B66429D54' AND ei.[Name] = 'PK_Organization' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '7126987f-19e9-47c4-865f-2d63f4570844', 'C70448F9-9792-41D7-A82C-784B66429D54', 'UQ_Organization_LinkedCompanyID', 'BTree', 'NONCLUSTERED', 1, 0, 0, '([LinkedCompanyID] IS NOT NULL)', 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'C70448F9-9792-41D7-A82C-784B66429D54' AND existing.[Name] = 'UQ_Organization_LinkedCompanyID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '872c8e64-9b86-4362-a5ec-2dcea1f391c6', ei.[ID], '04B281B0-5773-482C-A550-5BDDFA23011E', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'C70448F9-9792-41D7-A82C-784B66429D54' AND ei.[Name] = 'UQ_Organization_LinkedCompanyID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '4f12eae3-7376-4dd1-a05f-5064ef9517f7', 'C7E5ECE1-F347-4BC9-AC53-E2F33577B449', 'IDX_AUTO_MJ_FKEY_ActivitySyncExtension_ActivitySyncConnectionID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'C7E5ECE1-F347-4BC9-AC53-E2F33577B449' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_ActivitySyncExtension_ActivitySyncConnectionID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '890a45d5-ca36-4daa-931a-b8e44f3eb700', ei.[ID], 'CEFE0EC3-92E4-4890-B36A-3E9CE5F60EE6', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'C7E5ECE1-F347-4BC9-AC53-E2F33577B449' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_ActivitySyncExtension_ActivitySyncConnectionID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'cc41e80f-338d-45a6-92cb-87973ee68c8d', 'C7E5ECE1-F347-4BC9-AC53-E2F33577B449', 'IDX_AUTO_MJ_FKEY_ActivitySyncExtension_ActivitySyncProviderTypeID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'C7E5ECE1-F347-4BC9-AC53-E2F33577B449' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_ActivitySyncExtension_ActivitySyncProviderTypeID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'd803c6df-49e4-42ef-b84e-5c10b5e04858', ei.[ID], '6C142921-FEEE-4D50-A601-ADB0B370EE47', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'C7E5ECE1-F347-4BC9-AC53-E2F33577B449' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_ActivitySyncExtension_ActivitySyncProviderTypeID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'f11c62b6-e1be-4222-8134-b68dedf86987', 'C7E5ECE1-F347-4BC9-AC53-E2F33577B449', 'PK_ActivitySyncExtension', 'BTree', 'CLUSTERED', 1, 1, 1, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'C7E5ECE1-F347-4BC9-AC53-E2F33577B449' AND existing.[Name] = 'PK_ActivitySyncExtension');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '513938e7-7b4e-4d89-a31b-491f821a9301', ei.[ID], '8FF6284E-9816-42DA-939C-B353B11DAFEB', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'C7E5ECE1-F347-4BC9-AC53-E2F33577B449' AND ei.[Name] = 'PK_ActivitySyncExtension' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'd1b86358-3cd2-43e8-880e-0a01803d3cca', 'C7E5ECE1-F347-4BC9-AC53-E2F33577B449', 'UQ_ActivitySyncExtension_Name', 'BTree', 'NONCLUSTERED', 1, 0, 0, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'C7E5ECE1-F347-4BC9-AC53-E2F33577B449' AND existing.[Name] = 'UQ_ActivitySyncExtension_Name');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '1b61d889-6e81-46b8-a25c-b53e39e27076', ei.[ID], 'E6722A67-7051-46F8-8C6F-B3475B4F6B69', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'C7E5ECE1-F347-4BC9-AC53-E2F33577B449' AND ei.[Name] = 'UQ_ActivitySyncExtension_Name' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '7990bf3e-7dec-4ef3-b6ee-4753f2f3d030', 'CA348384-97E9-4A6F-A28B-56DC169C0051', 'IDX_AUTO_MJ_FKEY_ContactMethodConsentHistory_ContactMethodConsentID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'CA348384-97E9-4A6F-A28B-56DC169C0051' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_ContactMethodConsentHistory_ContactMethodConsentID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '8360cc55-4f74-4107-afac-37c6d8ea826a', ei.[ID], 'D7390A2A-889B-4E17-8ACD-6E84473159DB', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'CA348384-97E9-4A6F-A28B-56DC169C0051' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_ContactMethodConsentHistory_ContactMethodConsentID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '97f3ac45-25c4-4a30-97ac-6f46081e1262', 'CA348384-97E9-4A6F-A28B-56DC169C0051', 'IDX_AUTO_MJ_FKEY_ContactMethodConsentHistory_RecordedByUserID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'CA348384-97E9-4A6F-A28B-56DC169C0051' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_ContactMethodConsentHistory_RecordedByUserID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '8f39cc6a-72be-4952-9f4b-4e306817ee43', ei.[ID], '49A2005B-27B9-4C8A-84C9-50148F4B9284', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'CA348384-97E9-4A6F-A28B-56DC169C0051' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_ContactMethodConsentHistory_RecordedByUserID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '162c337e-93c7-4e07-8a80-d98b474a30f8', 'CA348384-97E9-4A6F-A28B-56DC169C0051', 'IX_ContactMethodConsentHistory_ContactMethodConsent_ConsentStatusAt', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'CA348384-97E9-4A6F-A28B-56DC169C0051' AND existing.[Name] = 'IX_ContactMethodConsentHistory_ContactMethodConsent_ConsentStatusAt');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '7ddcdd7c-1ab2-4ab2-95b1-1451205d069c', ei.[ID], 'D7390A2A-889B-4E17-8ACD-6E84473159DB', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'CA348384-97E9-4A6F-A28B-56DC169C0051' AND ei.[Name] = 'IX_ContactMethodConsentHistory_ContactMethodConsent_ConsentStatusAt' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'd6c6c4e6-fbda-4a24-90ea-8405207ad336', ei.[ID], '4F09CF64-7AB8-4C54-AB0B-76ABB393FCE8', NULL, 2, 'Key', 'DESC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'CA348384-97E9-4A6F-A28B-56DC169C0051' AND ei.[Name] = 'IX_ContactMethodConsentHistory_ContactMethodConsent_ConsentStatusAt' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 2);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'a43505fc-71dc-46e1-bcaa-2cdca4beb290', 'CA348384-97E9-4A6F-A28B-56DC169C0051', 'PK_ContactMethodConsentHistory', 'BTree', 'CLUSTERED', 1, 1, 1, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'CA348384-97E9-4A6F-A28B-56DC169C0051' AND existing.[Name] = 'PK_ContactMethodConsentHistory');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '07a2482b-c5ab-4e32-ad52-8e9eefab7558', ei.[ID], 'F0DE470D-3CA4-4984-868C-D2E40E70DA6D', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'CA348384-97E9-4A6F-A28B-56DC169C0051' AND ei.[Name] = 'PK_ContactMethodConsentHistory' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '51313748-2ba3-4c6d-9337-42a09985dd02', 'D2A4DA75-FCCD-4196-B6EB-0C15B28C95B0', 'IDX_AUTO_MJ_FKEY_ActivitySyncConnectionRuleSet_ActivitySyncConnectionID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'D2A4DA75-FCCD-4196-B6EB-0C15B28C95B0' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_ActivitySyncConnectionRuleSet_ActivitySyncConnectionID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'f23c6ae3-ca81-4136-b064-acc10e921a50', ei.[ID], '25052037-85A8-4F55-A64F-A17DE48AE3FB', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'D2A4DA75-FCCD-4196-B6EB-0C15B28C95B0' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_ActivitySyncConnectionRuleSet_ActivitySyncConnectionID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '975069d6-6e86-4586-a789-951bad7e1225', 'D2A4DA75-FCCD-4196-B6EB-0C15B28C95B0', 'IDX_AUTO_MJ_FKEY_ActivitySyncConnectionRuleSet_ActivitySyncRuleSetID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'D2A4DA75-FCCD-4196-B6EB-0C15B28C95B0' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_ActivitySyncConnectionRuleSet_ActivitySyncRuleSetID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'baa65443-a6cf-4d77-bd91-d30b1d6b4ce1', ei.[ID], '7BB4C198-CF87-4258-AEB5-99BF1F035BAA', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'D2A4DA75-FCCD-4196-B6EB-0C15B28C95B0' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_ActivitySyncConnectionRuleSet_ActivitySyncRuleSetID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '0cb1194b-ed3b-4f84-b711-7d663de9311d', 'D2A4DA75-FCCD-4196-B6EB-0C15B28C95B0', 'PK_ActivitySyncConnectionRuleSet', 'BTree', 'CLUSTERED', 1, 1, 1, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'D2A4DA75-FCCD-4196-B6EB-0C15B28C95B0' AND existing.[Name] = 'PK_ActivitySyncConnectionRuleSet');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '8e1a427a-b76f-46cb-b4f8-119f115837a3', ei.[ID], '210D070A-BC54-43E3-83AA-999B27982E16', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'D2A4DA75-FCCD-4196-B6EB-0C15B28C95B0' AND ei.[Name] = 'PK_ActivitySyncConnectionRuleSet' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '44495171-0c53-482c-bc13-cc3bc0f27375', 'D2A4DA75-FCCD-4196-B6EB-0C15B28C95B0', 'UQ_ActivitySyncConnectionRuleSet', 'BTree', 'NONCLUSTERED', 1, 0, 0, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'D2A4DA75-FCCD-4196-B6EB-0C15B28C95B0' AND existing.[Name] = 'UQ_ActivitySyncConnectionRuleSet');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'bab52a3d-93b2-4866-b503-720c5c0716cb', ei.[ID], '25052037-85A8-4F55-A64F-A17DE48AE3FB', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'D2A4DA75-FCCD-4196-B6EB-0C15B28C95B0' AND ei.[Name] = 'UQ_ActivitySyncConnectionRuleSet' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '99fcd9d7-b0c5-4820-a6ca-814b257e7503', ei.[ID], '7BB4C198-CF87-4258-AEB5-99BF1F035BAA', NULL, 2, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'D2A4DA75-FCCD-4196-B6EB-0C15B28C95B0' AND ei.[Name] = 'UQ_ActivitySyncConnectionRuleSet' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 2);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '496d5905-6eae-44cf-9f69-355b8561cbe3', 'ECF19741-CBA6-4DB7-95A3-85FA37BEC2F1', 'IDX_AUTO_MJ_FKEY_ActivitySyncRun_ActivitySyncConnectionID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'ECF19741-CBA6-4DB7-95A3-85FA37BEC2F1' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_ActivitySyncRun_ActivitySyncConnectionID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'c6b383b3-bd78-492f-a574-40aa12d90312', ei.[ID], '721EDD40-B7F9-4227-BDE7-F276389364F0', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'ECF19741-CBA6-4DB7-95A3-85FA37BEC2F1' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_ActivitySyncRun_ActivitySyncConnectionID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '12d10790-ece5-460a-a351-86ba602947b8', 'ECF19741-CBA6-4DB7-95A3-85FA37BEC2F1', 'PK_ActivitySyncRun', 'BTree', 'CLUSTERED', 1, 1, 1, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'ECF19741-CBA6-4DB7-95A3-85FA37BEC2F1' AND existing.[Name] = 'PK_ActivitySyncRun');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'bb96c809-6378-47bb-97cc-2c3a38c6c470', ei.[ID], 'AB8BB2DC-FDE4-400D-BC2F-A2E77BD22D57', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'ECF19741-CBA6-4DB7-95A3-85FA37BEC2F1' AND ei.[Name] = 'PK_ActivitySyncRun' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'e8c2aab8-2a4c-4517-9333-137a4acbd85d', 'F2FC2E85-B210-43A9-8565-290AD9D0C6E7', 'IDX_AUTO_MJ_FKEY_AddressLink_AddressID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'F2FC2E85-B210-43A9-8565-290AD9D0C6E7' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_AddressLink_AddressID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '4be7f689-0387-478c-9fe4-b0c38a57d474', ei.[ID], 'EFFA8DD0-9FCE-4504-83A8-A1415C912621', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'F2FC2E85-B210-43A9-8565-290AD9D0C6E7' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_AddressLink_AddressID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'f2f51793-1556-43b5-ba77-2f7cf4499f87', 'F2FC2E85-B210-43A9-8565-290AD9D0C6E7', 'IDX_AUTO_MJ_FKEY_AddressLink_AddressTypeID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'F2FC2E85-B210-43A9-8565-290AD9D0C6E7' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_AddressLink_AddressTypeID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'cd9bf848-135a-4b7f-8170-32983e1b2fff', ei.[ID], '633EAB3F-8828-4DB0-9B19-6AD04A75CB83', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'F2FC2E85-B210-43A9-8565-290AD9D0C6E7' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_AddressLink_AddressTypeID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '56f38436-96f6-4f31-b257-d47799044ae5', 'F2FC2E85-B210-43A9-8565-290AD9D0C6E7', 'IDX_AUTO_MJ_FKEY_AddressLink_EntityID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'F2FC2E85-B210-43A9-8565-290AD9D0C6E7' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_AddressLink_EntityID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'a1ae7eec-3aee-49d0-b50a-8f8b15ccb1ef', ei.[ID], '63D14E61-C4BE-4369-A775-7A93A14A6432', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'F2FC2E85-B210-43A9-8565-290AD9D0C6E7' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_AddressLink_EntityID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '0150e86b-343d-4462-98b9-f668d16ed371', 'F2FC2E85-B210-43A9-8565-290AD9D0C6E7', 'IX_AddressLink_EntityRecord_Primary', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'F2FC2E85-B210-43A9-8565-290AD9D0C6E7' AND existing.[Name] = 'IX_AddressLink_EntityRecord_Primary');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'c490bbc4-bc3a-494e-8854-19c533eaed09', ei.[ID], '63D14E61-C4BE-4369-A775-7A93A14A6432', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'F2FC2E85-B210-43A9-8565-290AD9D0C6E7' AND ei.[Name] = 'IX_AddressLink_EntityRecord_Primary' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '8c1c1896-fa9f-4cb6-8512-51e543c7600b', ei.[ID], '8E6C198E-773E-4582-B020-7C7A9716B2C8', NULL, 2, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'F2FC2E85-B210-43A9-8565-290AD9D0C6E7' AND ei.[Name] = 'IX_AddressLink_EntityRecord_Primary' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 2);
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'e43e60cf-832b-45cf-934d-42fa8997acdb', ei.[ID], '80D85088-71D2-42F1-A9A3-086EE3F96B3D', NULL, 3, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'F2FC2E85-B210-43A9-8565-290AD9D0C6E7' AND ei.[Name] = 'IX_AddressLink_EntityRecord_Primary' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 3);
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '96b7b34a-9527-4b7a-97f0-7d1c6a61e52e', ei.[ID], 'EFFA8DD0-9FCE-4504-83A8-A1415C912621', NULL, 4, 'Include', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'F2FC2E85-B210-43A9-8565-290AD9D0C6E7' AND ei.[Name] = 'IX_AddressLink_EntityRecord_Primary' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 4);
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '81ca780b-6d3d-45fb-b96a-1f68704b8e3e', ei.[ID], '633EAB3F-8828-4DB0-9B19-6AD04A75CB83', NULL, 5, 'Include', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'F2FC2E85-B210-43A9-8565-290AD9D0C6E7' AND ei.[Name] = 'IX_AddressLink_EntityRecord_Primary' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 5);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '2e7bfbda-8c3a-4cda-8c25-0a88f82b175f', 'F2FC2E85-B210-43A9-8565-290AD9D0C6E7', 'PK_AddressLink', 'BTree', 'CLUSTERED', 1, 1, 1, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'F2FC2E85-B210-43A9-8565-290AD9D0C6E7' AND existing.[Name] = 'PK_AddressLink');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '087bcdf4-a4a3-4756-95d2-0cb52012605a', ei.[ID], 'C7EF895A-84E9-4388-8F9D-4E60A73CE67D', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'F2FC2E85-B210-43A9-8565-290AD9D0C6E7' AND ei.[Name] = 'PK_AddressLink' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);

/* SQL text to sync 4 entity field value row(s) for entity field ID BA933D11-CE9F-4F78-863F-8C73443DF808 */
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='FCB5F25D-FF42-4974-BDBF-51D2B11E72CB';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='1C5136D1-112C-4651-A167-942583EBD13E';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='90A1362F-D2A9-44E0-A6DA-AED6CDE885F8';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='4FCD310A-BD97-48B4-8D97-8D01AC772037';

/* SQL text to sync 4 entity field value row(s) for entity field ID 1B3E1546-1CE5-417F-BF91-E64D591079ED */
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='890B8EBB-6C06-46A1-A107-DB0ACF6E8D18';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='92E464E1-440D-45F1-8E6C-5186A2CA3441';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='42560280-9D99-46B7-8900-754DF07D9112';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='9B6315CB-4E56-4C2D-93BF-1FC09AE49AD2';

/* SQL text to sync 3 entity field value row(s) for entity field ID 80B0C5C4-915A-4E72-9978-74CB33902F08 */
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='6DCD32D9-9534-4295-9DE1-204F961127E8';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='58FF360B-46F2-458D-B66C-95768C6E95E7';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='71E4F1EA-0F72-4B43-BEFE-7A1DE14EED47';

/* SQL text to sync 6 entity field value row(s) for entity field ID 0078772B-133B-45CD-B584-0D96CBF51A88 */
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='CE1DC7C4-A826-4449-97C8-47EDCD0B504D';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='A39C03F5-C710-4932-AFFE-7B5EE5B530FD';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='A25CEEA6-43D8-47C2-9FB1-E12B230F9FEC';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='A7D50B65-25FB-47CF-8AC6-64AA1057F8C0';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='DD50C232-862E-49D3-84B6-2926039D9AD3';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='D72FBCAC-6439-4277-AA15-2CF7DB8DF547';

/* SQL text to sync 2 entity field value row(s) for entity field ID D2F1BDAB-7FB3-4897-98FB-49116CFCC7D8 */
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='5CE01875-892F-49CA-AA8E-354E14DA2644';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='50A24EA4-B456-404A-A55D-41216C7A956A';

/* SQL text to sync 2 entity field value row(s) for entity field ID BF5CC452-2914-46DA-B5A2-195E3F27104F */
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='B2AACF3A-6D63-4897-AEDD-ADA2C75AE275';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='84A48182-56DE-4972-9E38-0FACA6289B64';

/* SQL text to sync 2 entity field value row(s) for entity field ID FD76A168-2AF9-462D-B284-549AB7CCED6F */
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='0BC3676C-D8E2-4FC7-8897-AD9B288A0F6D';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='EF9ADA9C-BAD3-46DC-948E-2A2CB5575477';

/* SQL text to sync 3 entity field value row(s) for entity field ID 1E88DA7C-C64B-4D7A-B218-804A9AEEA2FA */
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='A6D8C080-28CF-49E7-8419-1DF6CFDB571A';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='ACA33BB4-76E5-4054-AA9D-23393C36EFE5';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='1F650D73-BE6B-4379-9A3C-D9A7DC496182';

/* SQL text to sync 2 entity field value row(s) for entity field ID 43D9293D-CFDA-409E-9E1F-617F547E783B */
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='646783FE-B4F2-4B0F-9F66-8669CFEE245E';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='D63D0687-CC76-41F0-9812-015DFE9CB9BF';

/* SQL text to sync 6 entity field value row(s) for entity field ID AE0A8EB2-3130-4CBF-98FA-CA3C3676795B */
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='B30788BF-F564-42D7-A9F5-8355F79F9A3A';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='F064DFD9-BF58-4A37-87AA-36C7E74BA0ED';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='844D7163-57BA-4F54-AAAA-14F0B7D7D3FC';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='7E50F5E5-B5F6-44F9-A071-FF55564D0032';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='C5C5D108-3BCE-4841-A467-BD0C03AA418E';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='F19C30EF-9E98-4F4A-8E54-2210AB9984AB';

/* SQL text to sync 2 entity field value row(s) for entity field ID 179BDB81-1E4C-4CE0-940F-FB10641E08F1 */
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='BAD4DBE8-4231-4EB8-BC75-8AE1D41817F2';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='CE2FB109-C53C-4516-B0A4-20BDF4EB1D6A';

/* SQL text to sync 4 entity field value row(s) for entity field ID C66A81AA-25FF-461B-8C8D-F8E99382F5A0 */
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='39A427C3-E0A2-490F-B847-A777172250BD';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='ACC3DF3F-8CA1-4644-9253-3D9AE2843318';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='EE12DDF0-07BC-4362-AB54-286DDFC7A58A';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='53CBBE3D-233A-49AC-98C3-31334C93A57A';

/* SQL text to sync 3 entity field value row(s) for entity field ID 1F569493-170C-42FB-BD80-821BEB6C75ED */
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='45818C5C-358B-41B3-9B8D-1F1A3540A783';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='09DFE203-C804-4937-AB89-97F8A142FE4E';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='C3EB3B62-2B90-4C9A-9BF7-5180D9D9CED5';

/* SQL text to sync 3 entity field value row(s) for entity field ID 9BE6252D-83C6-4635-956C-9098DF0E3267 */
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='074B1447-88B9-427E-AD98-9F963A13DC0D';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='62392435-049D-4C73-AE34-BDC63C76BD50';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='EDF117D1-F532-4862-B995-37D39459CE6F';

/* SQL text to sync 3 entity field value row(s) for entity field ID 55B36A7F-5704-4F3E-8271-FF127FF080E0 */
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='A0381323-D458-4E44-A0CD-928A67972B78';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='AC00A083-2BFC-49A6-901B-73A345EDA5BD';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='531E25CC-681A-4E28-AE3E-E43D574495A6';

/* SQL text to sync 5 entity field value row(s) for entity field ID 64DD388E-5094-417D-8F4B-EA5DE773D736 */
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='91815DD6-869A-4F6E-A24B-7D404AF16690';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='5B1A9497-1FA3-4EAF-8FFF-B00E763F9598';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='5A4B218B-9BE7-4716-94C4-5CBC4BF75B12';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='000F5AE1-F9FE-4A59-80DD-7134C829A023';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='268B9DB8-D20E-4FFD-81E7-52DCFC91A462';

/* SQL text to sync 2 entity field value row(s) for entity field ID 36846E42-D608-46B0-B914-63B113BDDB48 */
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='D531FA66-EA94-4946-B4E8-10C7ED4BBEB2';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='D4E764B6-F4E4-4892-B213-9E6ECDA82599';

/* SQL text to sync 3 entity field value row(s) for entity field ID 59ED2435-0A40-48DF-B907-8ED46BDE7594 */
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='94C238BD-DCC1-40B9-8170-52E121BEAACA';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='FE036B1B-71AF-4359-B2F9-F4013C6359D9';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='38C77831-E0FA-4CA9-824C-B35853E04A83';

/* SQL text to sync 7 entity field value row(s) for entity field ID F143D296-772A-4E87-81EE-7D542C5AE6D0 */
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='B40C6D83-F62D-4446-8FF5-7AF1B490BEF6';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='BD3E47B2-533C-4593-9B96-D28DC1E14063';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='457DE93E-F051-4908-9143-CB9AE534542B';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='B3C367ED-0F5C-4AEC-90C7-932AE9AA33C8';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='D136B35B-FCE2-497D-B835-66A35A91C76A';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='D411E5FE-E61F-486F-8F82-04CD0D825085';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='19F1302B-2B67-4F4D-A359-AB9C3598E01C';

/* SQL text to sync 3 entity field value row(s) for entity field ID F3731712-44B4-49E6-AE78-6427358ACA2F */
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='B5B7FECE-5E09-441A-A045-3F21C0EACB51';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='C98DC43C-D2E4-4BCF-AC60-A5B286554F9E';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='D9FE48FA-2EA7-4274-A1E0-73AD047091A4';

/* SQL text to sync 5 entity field value row(s) for entity field ID 3C7EC1D1-F253-4860-9D9B-3BE7263BF939 */
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='43AF6502-CD4E-435F-BA1F-A3A88F54B5E2';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='846B4635-1D55-4AF9-9806-417516527A1E';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='1400345B-1B40-4CF2-A19B-377E2919E5CE';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='49A5D87D-3428-45C9-83BE-CA6A499D9FCB';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='0D69F41E-5398-4978-832A-AACF47BFB2B5';

/* SQL text to sync 2 entity field value row(s) for entity field ID 2B27DE14-383F-4D07-9DCF-050237CEC7C7 */
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='25B1B24B-41AB-49A1-8C75-6A199530DB14';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='05D3C571-B899-4096-8070-B9C0CA79CBC8';

/* SQL text to sync 9 entity field value row(s) for entity field ID FF3B032B-00DF-4B00-98C2-E83C4E634DF5 */
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='0A26469F-2AF2-4020-ABEB-C39FEEF30B21';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='09AA9B42-3DC8-44DE-A6ED-02A4F7822B0A';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='3CB151D6-8125-43F5-A640-EC48B2A06747';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='C9416130-7C84-4FF0-8EFC-ABF49FC5AA6A';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='D4F740DB-D800-42BE-9C27-C6467791E574';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='CF5E65AF-2173-4C61-9861-009C25EE70BB';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='8D833DF8-1ED4-40DD-AA9F-7218DCF0A084';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='B3E7AAF3-57E7-4AB8-BBD8-5E01AA11EAA6';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='B269BD90-B785-4E41-9A9A-914D312642A8';

/* SQL text to sync 3 entity field value row(s) for entity field ID 10FDAF3A-2042-41F1-B148-BEFFC8FCB001 */
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='01A9FE4E-E4BC-4633-B7F5-AD601BAC07C3';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='03618C22-8A98-4271-B82F-CFAF956A789C';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='AB6EF7C0-C416-4BBD-BE89-43CC412B3915';

/* SQL text to sync 3 entity field value row(s) for entity field ID 4C13D5F6-4517-474B-B7EB-4455553B741D */
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='6864A7C8-6296-497F-8665-829F8695D869';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='D424AEF5-E5F5-41B3-A7EF-09ADA9AC959B';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='48E34D25-800C-44F9-9734-FFDC12009A6F';

/* SQL text to sync 3 entity field value row(s) for entity field ID ACAEC8F6-49F4-47C0-983D-33BB4FB29E7B */
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='43CCC1F7-A27A-4BD1-8424-E29EDEFE48B0';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='42CBE5A8-AC27-42AA-B0AF-0218573D30DD';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='1F80325C-A9F1-4EAC-AFF5-2D071EFE77B7';

/* SQL text to sync 3 entity field value row(s) for entity field ID 201F0A1C-B553-4C4F-AF83-A3BFB4979143 */
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='2A6459CA-B896-4585-8395-5C6D4C27CC35';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='E747BD15-B295-4494-9392-76DA19BE3150';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='FCF1B873-15B0-4597-B11A-06B337BAA53A';

/* SQL text to sync 3 entity field value row(s) for entity field ID 57F78065-E9DB-4D2C-A2F8-524D4F15D902 */
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='FACAA0A3-9463-47CE-975C-E3D00717335C';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='51F1886C-560E-4321-A9BD-F7CB311A22EA';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='5D5C5C1C-8314-493A-A647-13EDA26E4120';

/* SQL text to sync 2 entity field value row(s) for entity field ID D4794101-7846-413E-8858-6EB0C756206F */
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='803445A0-9720-4777-8DBA-79D0909C8A37';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='1110A66A-8B08-48C0-BD63-74F5E19DDFE7';

/* SQL text to sync 3 entity field value row(s) for entity field ID 082DF2CA-E47E-4FF3-969A-A6B8D090A39A */
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='A98F6343-BCEF-4EED-BAA8-DB66EDE4ED59';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='D99F5CA7-A42D-472B-B250-614C2D415CC8';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='A5EB38CF-8F7B-4517-B4A0-981D4C448532';

/* SQL text to sync 3 entity field value row(s) for entity field ID 8620F795-6511-4715-A823-D3C905AF3ECC */
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='615F2381-74ED-428F-91D5-F0D1272F5AD2';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='EBDCD22F-FB23-48FB-8905-7F66811F3532';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='23179677-9FBD-4AD5-8374-895734B795B7';

/* SQL text to sync 4 entity field value row(s) for entity field ID AD5A0FB1-1144-408A-A0E8-3F300BC786AC */
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='2731345F-DE5D-4412-95A5-5A0A0B6E9A12';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='CBF21B53-1347-4CEC-9712-D913B9EC339A';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='9042E972-CDB1-41F6-BDB6-0B4E1249536A';
UPDATE [${mjSchema}].[EntityFieldValue] SET [Source]='Check' WHERE ID='3F07EC49-12B2-4875-AAF3-4FA8434D4E9D';

/* Index for Foreign Keys for Activity */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activities
-- Item: Index for Foreign Keys
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------
-- Index for foreign key ActivityTypeID in table Activity
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_Activity_ActivityTypeID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[Activity]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[Activity]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'ActivityTypeID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_Activity_ActivityTypeID ON [${flyway:defaultSchema}].[Activity] ([ActivityTypeID]);

-- Index for foreign key ParentActivityID in table Activity
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_Activity_ParentActivityID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[Activity]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[Activity]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'ParentActivityID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_Activity_ParentActivityID ON [${flyway:defaultSchema}].[Activity] ([ParentActivityID]);

-- Index for foreign key LoggedByUserID in table Activity
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_Activity_LoggedByUserID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[Activity]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[Activity]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'LoggedByUserID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_Activity_LoggedByUserID ON [${flyway:defaultSchema}].[Activity] ([LoggedByUserID]);

-- Index for foreign key AddressID in table Activity
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_Activity_AddressID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[Activity]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[Activity]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'AddressID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_Activity_AddressID ON [${flyway:defaultSchema}].[Activity] ([AddressID]);

-- Index for foreign key ActivitySyncConnectionID in table Activity
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_Activity_ActivitySyncConnectionID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[Activity]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[Activity]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'ActivitySyncConnectionID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_Activity_ActivitySyncConnectionID ON [${flyway:defaultSchema}].[Activity] ([ActivitySyncConnectionID]);

-- Index for foreign key ArtifactID in table Activity
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_Activity_ArtifactID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[Activity]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[Activity]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'ArtifactID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_Activity_ArtifactID ON [${flyway:defaultSchema}].[Activity] ([ArtifactID]);

/* Hierarchy Metadata Function SQL for MJ_BizApps_Common: Activities.ParentActivityID */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activities
-- Item: fnActivityParentActivityID_GetHierarchyMeta
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------
------------------------------------------------------------
----- HIERARCHY METADATA FUNCTION FOR: [Activity].[ParentActivityID]
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[fnActivityParentActivityID_GetHierarchyMeta]', 'IF') IS NOT NULL
    DROP FUNCTION [${flyway:defaultSchema}].[fnActivityParentActivityID_GetHierarchyMeta];
GO

CREATE FUNCTION [${flyway:defaultSchema}].[fnActivityParentActivityID_GetHierarchyMeta]
(
    @RecordID uniqueidentifier,
    @ParentID uniqueidentifier
)
RETURNS TABLE
AS
RETURN
(
    WITH CTE_Ancestors AS (
        SELECT
            [ID],
            [ParentActivityID],
            0 AS [Depth],
            CAST('/' + CAST([ID] AS NVARCHAR(36)) + '/' AS NVARCHAR(MAX)) AS [Path]
        FROM
            [${flyway:defaultSchema}].[Activity]
        WHERE
            [ID] = @RecordID

        UNION ALL

        SELECT
            p.[ID],
            p.[ParentActivityID],
            c.[Depth] + 1 AS [Depth],
            CAST('/' + CAST(p.[ID] AS NVARCHAR(36)) + c.[Path] AS NVARCHAR(MAX)) AS [Path]
        FROM
            [${flyway:defaultSchema}].[Activity] p
        INNER JOIN
            CTE_Ancestors c ON p.[ID] = c.[ParentActivityID]
        WHERE
            c.[Depth] < 100
    )
    SELECT TOP 1
        a.[ID] AS [RootID],
        a.[Depth] AS [Depth],
        a.[Path] AS [Path],
        CAST(CASE WHEN ch.[ChildCount] > 0 THEN 0 ELSE 1 END AS BIT) AS [IsLeaf],
        ch.[ChildCount] AS [ChildCount]
    FROM
        CTE_Ancestors a
    OUTER APPLY (
        SELECT COUNT(1) AS [ChildCount]
        FROM [${flyway:defaultSchema}].[Activity]
        WHERE [ParentActivityID] = @RecordID
    ) ch
    WHERE
        a.[ParentActivityID] IS NULL OR @ParentID IS NULL
    ORDER BY
        a.[Depth] DESC
);
GO

/* Descendants Traversal Function SQL for MJ_BizApps_Common: Activities.ParentActivityID */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activities
-- Item: fnActivityParentActivityID_GetDescendants
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------
------------------------------------------------------------
----- DESCENDANTS FUNCTION FOR: [Activity].[ParentActivityID]
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[fnActivityParentActivityID_GetDescendants]', 'IF') IS NOT NULL
    DROP FUNCTION [${flyway:defaultSchema}].[fnActivityParentActivityID_GetDescendants];
GO

CREATE FUNCTION [${flyway:defaultSchema}].[fnActivityParentActivityID_GetDescendants]
(
    @RootID uniqueidentifier,
    @MaxDepth INT = NULL
)
RETURNS TABLE
AS
RETURN
(
    WITH CTE_Descendants AS (
        SELECT
            [ID],
            [ParentActivityID],
            0 AS [RelativeDepth],
            CAST('/' + CAST([ID] AS NVARCHAR(36)) + '/' AS NVARCHAR(MAX)) AS [Path]
        FROM
            [${flyway:defaultSchema}].[Activity]
        WHERE
            [ID] = @RootID

        UNION ALL

        SELECT
            c.[ID],
            c.[ParentActivityID],
            p.[RelativeDepth] + 1 AS [RelativeDepth],
            CAST(p.[Path] + CAST(c.[ID] AS NVARCHAR(36)) + '/' AS NVARCHAR(MAX)) AS [Path]
        FROM
            [${flyway:defaultSchema}].[Activity] c
        INNER JOIN
            CTE_Descendants p ON c.[ParentActivityID] = p.[ID]
        WHERE
            (@MaxDepth IS NULL OR p.[RelativeDepth] < @MaxDepth)
            AND p.[RelativeDepth] < 100
    )
    SELECT
        d.[ID] AS [ID],
        d.[RelativeDepth] AS [Depth],
        d.[Path],
        CAST(CASE WHEN EXISTS (SELECT 1 FROM [${flyway:defaultSchema}].[Activity] WHERE [ParentActivityID] = d.[ID]) THEN 0 ELSE 1 END AS BIT) AS [IsLeaf],
        (SELECT COUNT(1) FROM [${flyway:defaultSchema}].[Activity] WHERE [ParentActivityID] = d.[ID]) AS [ChildCount]
    FROM
        CTE_Descendants d
);
GO

/* Ancestors Traversal Function SQL for MJ_BizApps_Common: Activities.ParentActivityID */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activities
-- Item: fnActivityParentActivityID_GetAncestors
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------
------------------------------------------------------------
----- ANCESTORS FUNCTION FOR: [Activity].[ParentActivityID]
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[fnActivityParentActivityID_GetAncestors]', 'IF') IS NOT NULL
    DROP FUNCTION [${flyway:defaultSchema}].[fnActivityParentActivityID_GetAncestors];
GO

CREATE FUNCTION [${flyway:defaultSchema}].[fnActivityParentActivityID_GetAncestors]
(
    @RecordID uniqueidentifier
)
RETURNS TABLE
AS
RETURN
(
    WITH CTE_Ancestors AS (
        SELECT
            [ID],
            [ParentActivityID],
            0 AS [LevelUp],
            CAST('/' + CAST([ID] AS NVARCHAR(36)) + '/' AS NVARCHAR(MAX)) AS [Path]
        FROM
            [${flyway:defaultSchema}].[Activity]
        WHERE
            [ID] = @RecordID

        UNION ALL

        SELECT
            p.[ID],
            p.[ParentActivityID],
            c.[LevelUp] + 1 AS [LevelUp],
            CAST('/' + CAST(p.[ID] AS NVARCHAR(36)) + c.[Path] AS NVARCHAR(MAX)) AS [Path]
        FROM
            [${flyway:defaultSchema}].[Activity] p
        INNER JOIN
            CTE_Ancestors c ON p.[ID] = c.[ParentActivityID]
        WHERE
            c.[LevelUp] < 100
    )
    SELECT
        a.[ID] AS [ID],
        a.[LevelUp],
        a.[Path]
    FROM
        CTE_Ancestors a
);
GO

/* Root ID Function SQL for MJ_BizApps_Common: Activities.ParentActivityID */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activities
-- Item: fnActivityParentActivityID_GetRootID
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------
------------------------------------------------------------
----- ROOT ID FUNCTION FOR: [Activity].[ParentActivityID]
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[fnActivityParentActivityID_GetRootID]', 'IF') IS NOT NULL
    DROP FUNCTION [${flyway:defaultSchema}].[fnActivityParentActivityID_GetRootID];
GO

CREATE FUNCTION [${flyway:defaultSchema}].[fnActivityParentActivityID_GetRootID]
(
    @RecordID uniqueidentifier,
    @ParentID uniqueidentifier
)
RETURNS TABLE
AS
RETURN
(
    WITH CTE_RootParent AS (
        SELECT
            [ID],
            [ParentActivityID],
            [ID] AS [RootParentID],
            0 AS [Depth]
        FROM
            [${flyway:defaultSchema}].[Activity]
        WHERE
            [ID] = COALESCE(@ParentID, @RecordID)

        UNION ALL

        SELECT
            c.[ID],
            c.[ParentActivityID],
            c.[ID] AS [RootParentID],
            p.[Depth] + 1 AS [Depth]
        FROM
            [${flyway:defaultSchema}].[Activity] c
        INNER JOIN
            CTE_RootParent p ON c.[ID] = p.[ParentActivityID]
        WHERE
            p.[Depth] < 100
    )
    SELECT TOP 1
        [RootParentID] AS RootID
    FROM
        CTE_RootParent
    WHERE
        [ParentActivityID] IS NULL
    ORDER BY
        [RootParentID]
);
GO

/* Base View SQL for MJ_BizApps_Common: Activities */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activities
-- Item: vwActivities
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: Activities
-----               SCHEMA:      ${flyway:defaultSchema}
-----               BASE TABLE:  Activity
-----               PRIMARY KEY: ID
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[vwActivities]', 'V') IS NOT NULL
    DROP VIEW [${flyway:defaultSchema}].[vwActivities];
GO

CREATE VIEW [${flyway:defaultSchema}].[vwActivities]
AS
SELECT
    a.*,
    mjBizAppsCommonActivityType_ActivityTypeID.[Name] AS [ActivityType],
    mjBizAppsCommonActivity_ParentActivityID.[Title] AS [ParentActivity],
    MJUser_LoggedByUserID.[Name] AS [LoggedByUser],
    mjBizAppsCommonAddress_AddressID.[DisplayName] AS [Address],
    mjBizAppsCommonActivitySyncConnection_ActivitySyncConnectionID.[Name] AS [ActivitySyncConnection],
    MJArtifact_ArtifactID.[Name] AS [Artifact],
    hier_ParentActivityID.RootID AS [RootParentActivityID],
    hier_ParentActivityID.Depth AS [ParentActivityIDDepth],
    hier_ParentActivityID.Path AS [ParentActivityIDPath],
    hier_ParentActivityID.IsLeaf AS [ParentActivityIDIsLeaf],
    hier_ParentActivityID.ChildCount AS [ParentActivityIDChildCount]
FROM
    [${flyway:defaultSchema}].[Activity] AS a
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[ActivityType] AS mjBizAppsCommonActivityType_ActivityTypeID
  ON
    [a].[ActivityTypeID] = mjBizAppsCommonActivityType_ActivityTypeID.[ID]
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[Activity] AS mjBizAppsCommonActivity_ParentActivityID
  ON
    [a].[ParentActivityID] = mjBizAppsCommonActivity_ParentActivityID.[ID]
LEFT OUTER JOIN
    [${mjSchema}].[User] AS MJUser_LoggedByUserID
  ON
    [a].[LoggedByUserID] = MJUser_LoggedByUserID.[ID]
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[Address] AS mjBizAppsCommonAddress_AddressID
  ON
    [a].[AddressID] = mjBizAppsCommonAddress_AddressID.[ID]
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[ActivitySyncConnection] AS mjBizAppsCommonActivitySyncConnection_ActivitySyncConnectionID
  ON
    [a].[ActivitySyncConnectionID] = mjBizAppsCommonActivitySyncConnection_ActivitySyncConnectionID.[ID]
LEFT OUTER JOIN
    [${mjSchema}].[Artifact] AS MJArtifact_ArtifactID
  ON
    [a].[ArtifactID] = MJArtifact_ArtifactID.[ID]
OUTER APPLY
    [${flyway:defaultSchema}].[fnActivityParentActivityID_GetHierarchyMeta]([a].[ID], [a].[ParentActivityID]) AS hier_ParentActivityID
GO
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivities] FROM [cdp_Developer]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivities] FROM [cdp_Integration]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivities] FROM [cdp_UI]
GRANT SELECT ON [${flyway:defaultSchema}].[vwActivities] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* Base View Permissions SQL for MJ_BizApps_Common: Activities */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activities
-- Item: Permissions for vwActivities
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivities] FROM [cdp_Developer]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivities] FROM [cdp_Integration]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivities] FROM [cdp_UI]
GRANT SELECT ON [${flyway:defaultSchema}].[vwActivities] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* spCreate SQL for MJ_BizApps_Common: Activities */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activities
-- Item: spCreateActivity
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- CREATE PROCEDURE FOR Activity
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spCreateActivity]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spCreateActivity];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spCreateActivity]
    @ID uniqueidentifier = NULL,
    @ActivityTypeID uniqueidentifier,
    @StartedAt datetimeoffset,
    @EndedAt_Clear bit = 0,
    @EndedAt datetimeoffset = NULL,
    @Title nvarchar(500),
    @Description_Clear bit = 0,
    @Description nvarchar(MAX) = NULL,
    @Direction nvarchar(20),
    @Status nvarchar(20) = NULL,
    @Outcome_Clear bit = 0,
    @Outcome nvarchar(40) = NULL,
    @Visibility nvarchar(20) = NULL,
    @Source nvarchar(20) = NULL,
    @SourceSystem_Clear bit = 0,
    @SourceSystem nvarchar(80) = NULL,
    @ExternalID_Clear bit = 0,
    @ExternalID nvarchar(400) = NULL,
    @ExternalThreadID_Clear bit = 0,
    @ExternalThreadID nvarchar(400) = NULL,
    @ParentActivityID_Clear bit = 0,
    @ParentActivityID uniqueidentifier = NULL,
    @LoggedByUserID uniqueidentifier,
    @Location_Clear bit = 0,
    @Location nvarchar(500) = NULL,
    @AddressID_Clear bit = 0,
    @AddressID uniqueidentifier = NULL,
    @ActivitySyncConnectionID_Clear bit = 0,
    @ActivitySyncConnectionID uniqueidentifier = NULL,
    @Details_Clear bit = 0,
    @Details nvarchar(MAX) = NULL,
    @SentimentScore_Clear bit = 0,
    @SentimentScore decimal(4, 3) = NULL,
    @ArtifactID_Clear bit = 0,
    @ArtifactID uniqueidentifier = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @InsertedRow TABLE ([ID] UNIQUEIDENTIFIER)

    IF @ID IS NOT NULL
    BEGIN
        -- User provided a value, use it
        INSERT INTO [${flyway:defaultSchema}].[Activity]
            (
                [ID],
                [ActivityTypeID],
                [StartedAt],
                [EndedAt],
                [Title],
                [Description],
                [Direction],
                [Status],
                [Outcome],
                [Visibility],
                [Source],
                [SourceSystem],
                [ExternalID],
                [ExternalThreadID],
                [ParentActivityID],
                [LoggedByUserID],
                [Location],
                [AddressID],
                [ActivitySyncConnectionID],
                [Details],
                [SentimentScore],
                [ArtifactID]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @ID,
                @ActivityTypeID,
                @StartedAt,
                CASE WHEN @EndedAt_Clear = 1 THEN NULL ELSE ISNULL(@EndedAt, NULL) END,
                @Title,
                CASE WHEN @Description_Clear = 1 THEN NULL ELSE ISNULL(@Description, NULL) END,
                @Direction,
                ISNULL(@Status, 'Logged'),
                CASE WHEN @Outcome_Clear = 1 THEN NULL ELSE ISNULL(@Outcome, NULL) END,
                ISNULL(@Visibility, 'Internal'),
                ISNULL(@Source, 'Manual'),
                CASE WHEN @SourceSystem_Clear = 1 THEN NULL ELSE ISNULL(@SourceSystem, NULL) END,
                CASE WHEN @ExternalID_Clear = 1 THEN NULL ELSE ISNULL(@ExternalID, NULL) END,
                CASE WHEN @ExternalThreadID_Clear = 1 THEN NULL ELSE ISNULL(@ExternalThreadID, NULL) END,
                CASE WHEN @ParentActivityID_Clear = 1 THEN NULL ELSE ISNULL(@ParentActivityID, NULL) END,
                @LoggedByUserID,
                CASE WHEN @Location_Clear = 1 THEN NULL ELSE ISNULL(@Location, NULL) END,
                CASE WHEN @AddressID_Clear = 1 THEN NULL ELSE ISNULL(@AddressID, NULL) END,
                CASE WHEN @ActivitySyncConnectionID_Clear = 1 THEN NULL ELSE ISNULL(@ActivitySyncConnectionID, NULL) END,
                CASE WHEN @Details_Clear = 1 THEN NULL ELSE ISNULL(@Details, NULL) END,
                CASE WHEN @SentimentScore_Clear = 1 THEN NULL ELSE ISNULL(@SentimentScore, NULL) END,
                CASE WHEN @ArtifactID_Clear = 1 THEN NULL ELSE ISNULL(@ArtifactID, NULL) END
            )
    END
    ELSE
    BEGIN
        -- No value provided, let database use its default (e.g., NEWSEQUENTIALID())
        INSERT INTO [${flyway:defaultSchema}].[Activity]
            (
                [ActivityTypeID],
                [StartedAt],
                [EndedAt],
                [Title],
                [Description],
                [Direction],
                [Status],
                [Outcome],
                [Visibility],
                [Source],
                [SourceSystem],
                [ExternalID],
                [ExternalThreadID],
                [ParentActivityID],
                [LoggedByUserID],
                [Location],
                [AddressID],
                [ActivitySyncConnectionID],
                [Details],
                [SentimentScore],
                [ArtifactID]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @ActivityTypeID,
                @StartedAt,
                CASE WHEN @EndedAt_Clear = 1 THEN NULL ELSE ISNULL(@EndedAt, NULL) END,
                @Title,
                CASE WHEN @Description_Clear = 1 THEN NULL ELSE ISNULL(@Description, NULL) END,
                @Direction,
                ISNULL(@Status, 'Logged'),
                CASE WHEN @Outcome_Clear = 1 THEN NULL ELSE ISNULL(@Outcome, NULL) END,
                ISNULL(@Visibility, 'Internal'),
                ISNULL(@Source, 'Manual'),
                CASE WHEN @SourceSystem_Clear = 1 THEN NULL ELSE ISNULL(@SourceSystem, NULL) END,
                CASE WHEN @ExternalID_Clear = 1 THEN NULL ELSE ISNULL(@ExternalID, NULL) END,
                CASE WHEN @ExternalThreadID_Clear = 1 THEN NULL ELSE ISNULL(@ExternalThreadID, NULL) END,
                CASE WHEN @ParentActivityID_Clear = 1 THEN NULL ELSE ISNULL(@ParentActivityID, NULL) END,
                @LoggedByUserID,
                CASE WHEN @Location_Clear = 1 THEN NULL ELSE ISNULL(@Location, NULL) END,
                CASE WHEN @AddressID_Clear = 1 THEN NULL ELSE ISNULL(@AddressID, NULL) END,
                CASE WHEN @ActivitySyncConnectionID_Clear = 1 THEN NULL ELSE ISNULL(@ActivitySyncConnectionID, NULL) END,
                CASE WHEN @Details_Clear = 1 THEN NULL ELSE ISNULL(@Details, NULL) END,
                CASE WHEN @SentimentScore_Clear = 1 THEN NULL ELSE ISNULL(@SentimentScore, NULL) END,
                CASE WHEN @ArtifactID_Clear = 1 THEN NULL ELSE ISNULL(@ArtifactID, NULL) END
            )
    END
    -- return the new record from the base view, which might have some calculated fields
    DECLARE @__mj_InsertedID UNIQUEIDENTIFIER = (SELECT TOP (1) [ID] FROM @InsertedRow);
    SELECT * FROM [${flyway:defaultSchema}].[vwActivities] WHERE [ID] = @__mj_InsertedID
END
GO
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivity] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivity] FROM [cdp_Integration]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivity] FROM [cdp_UI]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateActivity] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* spCreate Permissions for MJ_BizApps_Common: Activities */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivity] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivity] FROM [cdp_Integration]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivity] FROM [cdp_UI]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateActivity] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* spUpdate SQL for MJ_BizApps_Common: Activities */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activities
-- Item: spUpdateActivity
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- UPDATE PROCEDURE FOR Activity
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spUpdateActivity]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spUpdateActivity];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spUpdateActivity]
    @ID uniqueidentifier,
    @ActivityTypeID uniqueidentifier = NULL,
    @StartedAt datetimeoffset = NULL,
    @EndedAt_Clear bit = 0,
    @EndedAt datetimeoffset = NULL,
    @Title nvarchar(500) = NULL,
    @Description_Clear bit = 0,
    @Description nvarchar(MAX) = NULL,
    @Direction nvarchar(20) = NULL,
    @Status nvarchar(20) = NULL,
    @Outcome_Clear bit = 0,
    @Outcome nvarchar(40) = NULL,
    @Visibility nvarchar(20) = NULL,
    @Source nvarchar(20) = NULL,
    @SourceSystem_Clear bit = 0,
    @SourceSystem nvarchar(80) = NULL,
    @ExternalID_Clear bit = 0,
    @ExternalID nvarchar(400) = NULL,
    @ExternalThreadID_Clear bit = 0,
    @ExternalThreadID nvarchar(400) = NULL,
    @ParentActivityID_Clear bit = 0,
    @ParentActivityID uniqueidentifier = NULL,
    @LoggedByUserID uniqueidentifier = NULL,
    @Location_Clear bit = 0,
    @Location nvarchar(500) = NULL,
    @AddressID_Clear bit = 0,
    @AddressID uniqueidentifier = NULL,
    @ActivitySyncConnectionID_Clear bit = 0,
    @ActivitySyncConnectionID uniqueidentifier = NULL,
    @Details_Clear bit = 0,
    @Details nvarchar(MAX) = NULL,
    @SentimentScore_Clear bit = 0,
    @SentimentScore decimal(4, 3) = NULL,
    @ArtifactID_Clear bit = 0,
    @ArtifactID uniqueidentifier = NULL
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE
        [${flyway:defaultSchema}].[Activity]
    SET
        [ActivityTypeID] = ISNULL(@ActivityTypeID, [ActivityTypeID]),
        [StartedAt] = ISNULL(@StartedAt, [StartedAt]),
        [EndedAt] = CASE WHEN @EndedAt_Clear = 1 THEN NULL ELSE ISNULL(@EndedAt, [EndedAt]) END,
        [Title] = ISNULL(@Title, [Title]),
        [Description] = CASE WHEN @Description_Clear = 1 THEN NULL ELSE ISNULL(@Description, [Description]) END,
        [Direction] = ISNULL(@Direction, [Direction]),
        [Status] = ISNULL(@Status, [Status]),
        [Outcome] = CASE WHEN @Outcome_Clear = 1 THEN NULL ELSE ISNULL(@Outcome, [Outcome]) END,
        [Visibility] = ISNULL(@Visibility, [Visibility]),
        [Source] = ISNULL(@Source, [Source]),
        [SourceSystem] = CASE WHEN @SourceSystem_Clear = 1 THEN NULL ELSE ISNULL(@SourceSystem, [SourceSystem]) END,
        [ExternalID] = CASE WHEN @ExternalID_Clear = 1 THEN NULL ELSE ISNULL(@ExternalID, [ExternalID]) END,
        [ExternalThreadID] = CASE WHEN @ExternalThreadID_Clear = 1 THEN NULL ELSE ISNULL(@ExternalThreadID, [ExternalThreadID]) END,
        [ParentActivityID] = CASE WHEN @ParentActivityID_Clear = 1 THEN NULL ELSE ISNULL(@ParentActivityID, [ParentActivityID]) END,
        [LoggedByUserID] = ISNULL(@LoggedByUserID, [LoggedByUserID]),
        [Location] = CASE WHEN @Location_Clear = 1 THEN NULL ELSE ISNULL(@Location, [Location]) END,
        [AddressID] = CASE WHEN @AddressID_Clear = 1 THEN NULL ELSE ISNULL(@AddressID, [AddressID]) END,
        [ActivitySyncConnectionID] = CASE WHEN @ActivitySyncConnectionID_Clear = 1 THEN NULL ELSE ISNULL(@ActivitySyncConnectionID, [ActivitySyncConnectionID]) END,
        [Details] = CASE WHEN @Details_Clear = 1 THEN NULL ELSE ISNULL(@Details, [Details]) END,
        [SentimentScore] = CASE WHEN @SentimentScore_Clear = 1 THEN NULL ELSE ISNULL(@SentimentScore, [SentimentScore]) END,
        [ArtifactID] = CASE WHEN @ArtifactID_Clear = 1 THEN NULL ELSE ISNULL(@ArtifactID, [ArtifactID]) END,
        [__mj_UpdatedAt] = GETUTCDATE()
    WHERE
        [ID] = @ID

    -- Check if the update was successful
    IF @@ROWCOUNT = 0
        -- Nothing was updated, return no rows, but column structure from base view intact, semantically correct this way.
        SELECT TOP 0 * FROM [${flyway:defaultSchema}].[vwActivities] WHERE 1=0
    ELSE
        -- Return the updated record so the caller can see the updated values and any calculated fields
        SELECT
                                        *
                                    FROM
                                        [${flyway:defaultSchema}].[vwActivities]
                                    WHERE
                                        [ID] = @ID
                                    
END
GO

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivity] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivity] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivity] TO [cdp_Developer], [cdp_Integration]
GO

------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the Activity table
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[trgUpdateActivity]', 'TR') IS NOT NULL
    DROP TRIGGER [${flyway:defaultSchema}].[trgUpdateActivity];
GO
CREATE TRIGGER [${flyway:defaultSchema}].trgUpdateActivity
ON [${flyway:defaultSchema}].[Activity]
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE([__mj_UpdatedAt])
    BEGIN
        UPDATE
            [${flyway:defaultSchema}].[Activity]
        SET
            __mj_UpdatedAt = GETUTCDATE()
        FROM
            [${flyway:defaultSchema}].[Activity] AS _organicTable
        INNER JOIN
            INSERTED AS I ON
            _organicTable.[ID] = I.[ID];
    END
END;
GO

/* spUpdate Permissions for MJ_BizApps_Common: Activities */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivity] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivity] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivity] TO [cdp_Developer], [cdp_Integration];

/* spDelete SQL for MJ_BizApps_Common: Activities */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activities
-- Item: spDeleteActivity
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- DELETE PROCEDURE FOR Activity
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spDeleteActivity]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spDeleteActivity];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spDeleteActivity]
    @ID uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;

    DELETE FROM
        [${flyway:defaultSchema}].[Activity]
    WHERE
        [ID] = @ID


    -- Check if the delete was successful
    IF @@ROWCOUNT = 0
        SELECT NULL AS [ID] -- Return NULL for all primary key fields to indicate no record was deleted
    ELSE
        SELECT @ID AS [ID] -- Return the primary key values to indicate we successfully deleted the record
END
GO
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivity] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivity] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivity] TO [cdp_Developer], [cdp_Integration];

/* spDelete Permissions for MJ_BizApps_Common: Activities */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivity] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivity] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivity] TO [cdp_Developer], [cdp_Integration];

/* Index for Foreign Keys for ActivityFile */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Files
-- Item: Index for Foreign Keys
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------
-- Index for foreign key ActivityID in table ActivityFile
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_ActivityFile_ActivityID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[ActivityFile]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[ActivityFile]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'ActivityID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_ActivityFile_ActivityID ON [${flyway:defaultSchema}].[ActivityFile] ([ActivityID]);

-- Index for foreign key FileID in table ActivityFile
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_ActivityFile_FileID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[ActivityFile]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[ActivityFile]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'FileID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_ActivityFile_FileID ON [${flyway:defaultSchema}].[ActivityFile] ([FileID]);

/* Base View SQL for MJ_BizApps_Common: Activity Files */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Files
-- Item: vwActivityFiles
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: Activity Files
-----               SCHEMA:      ${flyway:defaultSchema}
-----               BASE TABLE:  ActivityFile
-----               PRIMARY KEY: ID
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[vwActivityFiles]', 'V') IS NOT NULL
    DROP VIEW [${flyway:defaultSchema}].[vwActivityFiles];
GO

CREATE VIEW [${flyway:defaultSchema}].[vwActivityFiles]
AS
SELECT
    a.*,
    mjBizAppsCommonActivity_ActivityID.[Title] AS [Activity],
    MJFile_FileID.[Name] AS [File]
FROM
    [${flyway:defaultSchema}].[ActivityFile] AS a
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[Activity] AS mjBizAppsCommonActivity_ActivityID
  ON
    [a].[ActivityID] = mjBizAppsCommonActivity_ActivityID.[ID]
LEFT OUTER JOIN
    [${mjSchema}].[File] AS MJFile_FileID
  ON
    [a].[FileID] = MJFile_FileID.[ID]
GO
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivityFiles] FROM [cdp_Developer]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivityFiles] FROM [cdp_Integration]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivityFiles] FROM [cdp_UI]
GRANT SELECT ON [${flyway:defaultSchema}].[vwActivityFiles] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* Base View Permissions SQL for MJ_BizApps_Common: Activity Files */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Files
-- Item: Permissions for vwActivityFiles
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivityFiles] FROM [cdp_Developer]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivityFiles] FROM [cdp_Integration]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivityFiles] FROM [cdp_UI]
GRANT SELECT ON [${flyway:defaultSchema}].[vwActivityFiles] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* spCreate SQL for MJ_BizApps_Common: Activity Files */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Files
-- Item: spCreateActivityFile
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- CREATE PROCEDURE FOR ActivityFile
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spCreateActivityFile]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spCreateActivityFile];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spCreateActivityFile]
    @ID uniqueidentifier = NULL,
    @ActivityID uniqueidentifier,
    @FileID uniqueidentifier,
    @Kind nvarchar(20),
    @Sequence int = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @InsertedRow TABLE ([ID] UNIQUEIDENTIFIER)

    IF @ID IS NOT NULL
    BEGIN
        -- User provided a value, use it
        INSERT INTO [${flyway:defaultSchema}].[ActivityFile]
            (
                [ID],
                [ActivityID],
                [FileID],
                [Kind],
                [Sequence]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @ID,
                @ActivityID,
                @FileID,
                @Kind,
                ISNULL(@Sequence, 0)
            )
    END
    ELSE
    BEGIN
        -- No value provided, let database use its default (e.g., NEWSEQUENTIALID())
        INSERT INTO [${flyway:defaultSchema}].[ActivityFile]
            (
                [ActivityID],
                [FileID],
                [Kind],
                [Sequence]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @ActivityID,
                @FileID,
                @Kind,
                ISNULL(@Sequence, 0)
            )
    END
    -- return the new record from the base view, which might have some calculated fields
    DECLARE @__mj_InsertedID UNIQUEIDENTIFIER = (SELECT TOP (1) [ID] FROM @InsertedRow);
    SELECT * FROM [${flyway:defaultSchema}].[vwActivityFiles] WHERE [ID] = @__mj_InsertedID
END
GO
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivityFile] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivityFile] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateActivityFile] TO [cdp_Developer], [cdp_Integration];

/* spCreate Permissions for MJ_BizApps_Common: Activity Files */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivityFile] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivityFile] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateActivityFile] TO [cdp_Developer], [cdp_Integration];

/* spUpdate SQL for MJ_BizApps_Common: Activity Files */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Files
-- Item: spUpdateActivityFile
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- UPDATE PROCEDURE FOR ActivityFile
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spUpdateActivityFile]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spUpdateActivityFile];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spUpdateActivityFile]
    @ID uniqueidentifier,
    @ActivityID uniqueidentifier = NULL,
    @FileID uniqueidentifier = NULL,
    @Kind nvarchar(20) = NULL,
    @Sequence int = NULL
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE
        [${flyway:defaultSchema}].[ActivityFile]
    SET
        [ActivityID] = ISNULL(@ActivityID, [ActivityID]),
        [FileID] = ISNULL(@FileID, [FileID]),
        [Kind] = ISNULL(@Kind, [Kind]),
        [Sequence] = ISNULL(@Sequence, [Sequence]),
        [__mj_UpdatedAt] = GETUTCDATE()
    WHERE
        [ID] = @ID

    -- Check if the update was successful
    IF @@ROWCOUNT = 0
        -- Nothing was updated, return no rows, but column structure from base view intact, semantically correct this way.
        SELECT TOP 0 * FROM [${flyway:defaultSchema}].[vwActivityFiles] WHERE 1=0
    ELSE
        -- Return the updated record so the caller can see the updated values and any calculated fields
        SELECT
                                        *
                                    FROM
                                        [${flyway:defaultSchema}].[vwActivityFiles]
                                    WHERE
                                        [ID] = @ID
                                    
END
GO

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivityFile] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivityFile] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivityFile] TO [cdp_Developer], [cdp_Integration]
GO

------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the ActivityFile table
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[trgUpdateActivityFile]', 'TR') IS NOT NULL
    DROP TRIGGER [${flyway:defaultSchema}].[trgUpdateActivityFile];
GO
CREATE TRIGGER [${flyway:defaultSchema}].trgUpdateActivityFile
ON [${flyway:defaultSchema}].[ActivityFile]
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE([__mj_UpdatedAt])
    BEGIN
        UPDATE
            [${flyway:defaultSchema}].[ActivityFile]
        SET
            __mj_UpdatedAt = GETUTCDATE()
        FROM
            [${flyway:defaultSchema}].[ActivityFile] AS _organicTable
        INNER JOIN
            INSERTED AS I ON
            _organicTable.[ID] = I.[ID];
    END
END;
GO

/* spUpdate Permissions for MJ_BizApps_Common: Activity Files */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivityFile] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivityFile] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivityFile] TO [cdp_Developer], [cdp_Integration];

/* spDelete SQL for MJ_BizApps_Common: Activity Files */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Files
-- Item: spDeleteActivityFile
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- DELETE PROCEDURE FOR ActivityFile
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spDeleteActivityFile]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spDeleteActivityFile];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spDeleteActivityFile]
    @ID uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;

    DELETE FROM
        [${flyway:defaultSchema}].[ActivityFile]
    WHERE
        [ID] = @ID


    -- Check if the delete was successful
    IF @@ROWCOUNT = 0
        SELECT NULL AS [ID] -- Return NULL for all primary key fields to indicate no record was deleted
    ELSE
        SELECT @ID AS [ID] -- Return the primary key values to indicate we successfully deleted the record
END
GO
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivityFile] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivityFile] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivityFile] TO [cdp_Developer], [cdp_Integration];

/* spDelete Permissions for MJ_BizApps_Common: Activity Files */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivityFile] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivityFile] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivityFile] TO [cdp_Developer], [cdp_Integration];

/* Index for Foreign Keys for ActivityLink */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Links
-- Item: Index for Foreign Keys
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------
-- Index for foreign key ActivityID in table ActivityLink
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_ActivityLink_ActivityID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[ActivityLink]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[ActivityLink]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'ActivityID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_ActivityLink_ActivityID ON [${flyway:defaultSchema}].[ActivityLink] ([ActivityID]);

-- Index for foreign key EntityID in table ActivityLink
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_ActivityLink_EntityID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[ActivityLink]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[ActivityLink]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'EntityID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_ActivityLink_EntityID ON [${flyway:defaultSchema}].[ActivityLink] ([EntityID]);

-- Index for foreign key RecordID in table ActivityLink
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_ActivityLink_RecordID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[ActivityLink]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[ActivityLink]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'RecordID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_ActivityLink_RecordID ON [${flyway:defaultSchema}].[ActivityLink] ([RecordID]);

/* Base View SQL for MJ_BizApps_Common: Activity Links */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Links
-- Item: vwActivityLinks
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: Activity Links
-----               SCHEMA:      ${flyway:defaultSchema}
-----               BASE TABLE:  ActivityLink
-----               PRIMARY KEY: ID
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[vwActivityLinks]', 'V') IS NOT NULL
    DROP VIEW [${flyway:defaultSchema}].[vwActivityLinks];
GO

CREATE VIEW [${flyway:defaultSchema}].[vwActivityLinks]
AS
SELECT
    a.*,
    mjBizAppsCommonActivity_ActivityID.[Title] AS [Activity],
    MJEntity_EntityID.[Name] AS [Entity]
FROM
    [${flyway:defaultSchema}].[ActivityLink] AS a
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[Activity] AS mjBizAppsCommonActivity_ActivityID
  ON
    [a].[ActivityID] = mjBizAppsCommonActivity_ActivityID.[ID]
LEFT OUTER JOIN
    [${mjSchema}].[Entity] AS MJEntity_EntityID
  ON
    [a].[EntityID] = MJEntity_EntityID.[ID]
GO
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivityLinks] FROM [cdp_Developer]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivityLinks] FROM [cdp_Integration]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivityLinks] FROM [cdp_UI]
GRANT SELECT ON [${flyway:defaultSchema}].[vwActivityLinks] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* Base View Permissions SQL for MJ_BizApps_Common: Activity Links */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Links
-- Item: Permissions for vwActivityLinks
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivityLinks] FROM [cdp_Developer]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivityLinks] FROM [cdp_Integration]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivityLinks] FROM [cdp_UI]
GRANT SELECT ON [${flyway:defaultSchema}].[vwActivityLinks] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* spCreate SQL for MJ_BizApps_Common: Activity Links */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Links
-- Item: spCreateActivityLink
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- CREATE PROCEDURE FOR ActivityLink
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spCreateActivityLink]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spCreateActivityLink];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spCreateActivityLink]
    @ID uniqueidentifier = NULL,
    @ActivityID uniqueidentifier,
    @Role nvarchar(30),
    @EntityID_Clear bit = 0,
    @EntityID uniqueidentifier = NULL,
    @RecordID_Clear bit = 0,
    @RecordID nvarchar(450) = NULL,
    @IdentityKind_Clear bit = 0,
    @IdentityKind nvarchar(20) = NULL,
    @IdentityValue_Clear bit = 0,
    @IdentityValue nvarchar(320) = NULL,
    @Sequence int = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @InsertedRow TABLE ([ID] UNIQUEIDENTIFIER)

    IF @ID IS NOT NULL
    BEGIN
        -- User provided a value, use it
        INSERT INTO [${flyway:defaultSchema}].[ActivityLink]
            (
                [ID],
                [ActivityID],
                [Role],
                [EntityID],
                [RecordID],
                [IdentityKind],
                [IdentityValue],
                [Sequence]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @ID,
                @ActivityID,
                @Role,
                CASE WHEN @EntityID_Clear = 1 THEN NULL ELSE ISNULL(@EntityID, NULL) END,
                CASE WHEN @RecordID_Clear = 1 THEN NULL ELSE ISNULL(@RecordID, NULL) END,
                CASE WHEN @IdentityKind_Clear = 1 THEN NULL ELSE ISNULL(@IdentityKind, NULL) END,
                CASE WHEN @IdentityValue_Clear = 1 THEN NULL ELSE ISNULL(@IdentityValue, NULL) END,
                ISNULL(@Sequence, 0)
            )
    END
    ELSE
    BEGIN
        -- No value provided, let database use its default (e.g., NEWSEQUENTIALID())
        INSERT INTO [${flyway:defaultSchema}].[ActivityLink]
            (
                [ActivityID],
                [Role],
                [EntityID],
                [RecordID],
                [IdentityKind],
                [IdentityValue],
                [Sequence]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @ActivityID,
                @Role,
                CASE WHEN @EntityID_Clear = 1 THEN NULL ELSE ISNULL(@EntityID, NULL) END,
                CASE WHEN @RecordID_Clear = 1 THEN NULL ELSE ISNULL(@RecordID, NULL) END,
                CASE WHEN @IdentityKind_Clear = 1 THEN NULL ELSE ISNULL(@IdentityKind, NULL) END,
                CASE WHEN @IdentityValue_Clear = 1 THEN NULL ELSE ISNULL(@IdentityValue, NULL) END,
                ISNULL(@Sequence, 0)
            )
    END
    -- return the new record from the base view, which might have some calculated fields
    DECLARE @__mj_InsertedID UNIQUEIDENTIFIER = (SELECT TOP (1) [ID] FROM @InsertedRow);
    SELECT * FROM [${flyway:defaultSchema}].[vwActivityLinks] WHERE [ID] = @__mj_InsertedID
END
GO
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivityLink] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivityLink] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateActivityLink] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* spCreate Permissions for MJ_BizApps_Common: Activity Links */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivityLink] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivityLink] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateActivityLink] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* spUpdate SQL for MJ_BizApps_Common: Activity Links */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Links
-- Item: spUpdateActivityLink
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- UPDATE PROCEDURE FOR ActivityLink
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spUpdateActivityLink]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spUpdateActivityLink];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spUpdateActivityLink]
    @ID uniqueidentifier,
    @ActivityID uniqueidentifier = NULL,
    @Role nvarchar(30) = NULL,
    @EntityID_Clear bit = 0,
    @EntityID uniqueidentifier = NULL,
    @RecordID_Clear bit = 0,
    @RecordID nvarchar(450) = NULL,
    @IdentityKind_Clear bit = 0,
    @IdentityKind nvarchar(20) = NULL,
    @IdentityValue_Clear bit = 0,
    @IdentityValue nvarchar(320) = NULL,
    @Sequence int = NULL
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE
        [${flyway:defaultSchema}].[ActivityLink]
    SET
        [ActivityID] = ISNULL(@ActivityID, [ActivityID]),
        [Role] = ISNULL(@Role, [Role]),
        [EntityID] = CASE WHEN @EntityID_Clear = 1 THEN NULL ELSE ISNULL(@EntityID, [EntityID]) END,
        [RecordID] = CASE WHEN @RecordID_Clear = 1 THEN NULL ELSE ISNULL(@RecordID, [RecordID]) END,
        [IdentityKind] = CASE WHEN @IdentityKind_Clear = 1 THEN NULL ELSE ISNULL(@IdentityKind, [IdentityKind]) END,
        [IdentityValue] = CASE WHEN @IdentityValue_Clear = 1 THEN NULL ELSE ISNULL(@IdentityValue, [IdentityValue]) END,
        [Sequence] = ISNULL(@Sequence, [Sequence]),
        [__mj_UpdatedAt] = GETUTCDATE()
    WHERE
        [ID] = @ID

    -- Check if the update was successful
    IF @@ROWCOUNT = 0
        -- Nothing was updated, return no rows, but column structure from base view intact, semantically correct this way.
        SELECT TOP 0 * FROM [${flyway:defaultSchema}].[vwActivityLinks] WHERE 1=0
    ELSE
        -- Return the updated record so the caller can see the updated values and any calculated fields
        SELECT
                                        *
                                    FROM
                                        [${flyway:defaultSchema}].[vwActivityLinks]
                                    WHERE
                                        [ID] = @ID
                                    
END
GO

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivityLink] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivityLink] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivityLink] TO [cdp_Developer], [cdp_Integration]
GO

------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the ActivityLink table
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[trgUpdateActivityLink]', 'TR') IS NOT NULL
    DROP TRIGGER [${flyway:defaultSchema}].[trgUpdateActivityLink];
GO
CREATE TRIGGER [${flyway:defaultSchema}].trgUpdateActivityLink
ON [${flyway:defaultSchema}].[ActivityLink]
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE([__mj_UpdatedAt])
    BEGIN
        UPDATE
            [${flyway:defaultSchema}].[ActivityLink]
        SET
            __mj_UpdatedAt = GETUTCDATE()
        FROM
            [${flyway:defaultSchema}].[ActivityLink] AS _organicTable
        INNER JOIN
            INSERTED AS I ON
            _organicTable.[ID] = I.[ID];
    END
END;
GO

/* spUpdate Permissions for MJ_BizApps_Common: Activity Links */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivityLink] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivityLink] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivityLink] TO [cdp_Developer], [cdp_Integration];

/* spDelete SQL for MJ_BizApps_Common: Activity Links */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Links
-- Item: spDeleteActivityLink
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- DELETE PROCEDURE FOR ActivityLink
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spDeleteActivityLink]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spDeleteActivityLink];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spDeleteActivityLink]
    @ID uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;

    DELETE FROM
        [${flyway:defaultSchema}].[ActivityLink]
    WHERE
        [ID] = @ID


    -- Check if the delete was successful
    IF @@ROWCOUNT = 0
        SELECT NULL AS [ID] -- Return NULL for all primary key fields to indicate no record was deleted
    ELSE
        SELECT @ID AS [ID] -- Return the primary key values to indicate we successfully deleted the record
END
GO
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivityLink] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivityLink] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivityLink] TO [cdp_Developer], [cdp_Integration];

/* spDelete Permissions for MJ_BizApps_Common: Activity Links */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivityLink] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivityLink] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivityLink] TO [cdp_Developer], [cdp_Integration];

/* Base View SQL for MJ_BizApps_Common: Activity Sync Connection Rule Sets */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Sync Connection Rule Sets
-- Item: vwActivitySyncConnectionRuleSets
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: Activity Sync Connection Rule Sets
-----               SCHEMA:      ${flyway:defaultSchema}
-----               BASE TABLE:  ActivitySyncConnectionRuleSet
-----               PRIMARY KEY: ID
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[vwActivitySyncConnectionRuleSets]', 'V') IS NOT NULL
    DROP VIEW [${flyway:defaultSchema}].[vwActivitySyncConnectionRuleSets];
GO

CREATE VIEW [${flyway:defaultSchema}].[vwActivitySyncConnectionRuleSets]
AS
SELECT
    a.*,
    mjBizAppsCommonActivitySyncConnection_ActivitySyncConnectionID.[Name] AS [ActivitySyncConnection],
    mjBizAppsCommonActivitySyncRuleSet_ActivitySyncRuleSetID.[Name] AS [ActivitySyncRuleSet]
FROM
    [${flyway:defaultSchema}].[ActivitySyncConnectionRuleSet] AS a
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[ActivitySyncConnection] AS mjBizAppsCommonActivitySyncConnection_ActivitySyncConnectionID
  ON
    [a].[ActivitySyncConnectionID] = mjBizAppsCommonActivitySyncConnection_ActivitySyncConnectionID.[ID]
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[ActivitySyncRuleSet] AS mjBizAppsCommonActivitySyncRuleSet_ActivitySyncRuleSetID
  ON
    [a].[ActivitySyncRuleSetID] = mjBizAppsCommonActivitySyncRuleSet_ActivitySyncRuleSetID.[ID]
GO
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivitySyncConnectionRuleSets] FROM [cdp_Developer]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivitySyncConnectionRuleSets] FROM [cdp_Integration]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivitySyncConnectionRuleSets] FROM [cdp_UI]
GRANT SELECT ON [${flyway:defaultSchema}].[vwActivitySyncConnectionRuleSets] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* Base View Permissions SQL for MJ_BizApps_Common: Activity Sync Connection Rule Sets */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Sync Connection Rule Sets
-- Item: Permissions for vwActivitySyncConnectionRuleSets
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivitySyncConnectionRuleSets] FROM [cdp_Developer]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivitySyncConnectionRuleSets] FROM [cdp_Integration]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivitySyncConnectionRuleSets] FROM [cdp_UI]
GRANT SELECT ON [${flyway:defaultSchema}].[vwActivitySyncConnectionRuleSets] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* spCreate SQL for MJ_BizApps_Common: Activity Sync Connection Rule Sets */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Sync Connection Rule Sets
-- Item: spCreateActivitySyncConnectionRuleSet
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- CREATE PROCEDURE FOR ActivitySyncConnectionRuleSet
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spCreateActivitySyncConnectionRuleSet]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spCreateActivitySyncConnectionRuleSet];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spCreateActivitySyncConnectionRuleSet]
    @ID uniqueidentifier = NULL,
    @ActivitySyncConnectionID uniqueidentifier,
    @ActivitySyncRuleSetID uniqueidentifier,
    @Sequence int = NULL,
    @IsEnabled bit = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @InsertedRow TABLE ([ID] UNIQUEIDENTIFIER)

    IF @ID IS NOT NULL
    BEGIN
        -- User provided a value, use it
        INSERT INTO [${flyway:defaultSchema}].[ActivitySyncConnectionRuleSet]
            (
                [ID],
                [ActivitySyncConnectionID],
                [ActivitySyncRuleSetID],
                [Sequence],
                [IsEnabled]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @ID,
                @ActivitySyncConnectionID,
                @ActivitySyncRuleSetID,
                ISNULL(@Sequence, 0),
                ISNULL(@IsEnabled, 1)
            )
    END
    ELSE
    BEGIN
        -- No value provided, let database use its default (e.g., NEWSEQUENTIALID())
        INSERT INTO [${flyway:defaultSchema}].[ActivitySyncConnectionRuleSet]
            (
                [ActivitySyncConnectionID],
                [ActivitySyncRuleSetID],
                [Sequence],
                [IsEnabled]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @ActivitySyncConnectionID,
                @ActivitySyncRuleSetID,
                ISNULL(@Sequence, 0),
                ISNULL(@IsEnabled, 1)
            )
    END
    -- return the new record from the base view, which might have some calculated fields
    DECLARE @__mj_InsertedID UNIQUEIDENTIFIER = (SELECT TOP (1) [ID] FROM @InsertedRow);
    SELECT * FROM [${flyway:defaultSchema}].[vwActivitySyncConnectionRuleSets] WHERE [ID] = @__mj_InsertedID
END
GO
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncConnectionRuleSet] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncConnectionRuleSet] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncConnectionRuleSet] TO [cdp_Developer], [cdp_Integration];

/* spCreate Permissions for MJ_BizApps_Common: Activity Sync Connection Rule Sets */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncConnectionRuleSet] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncConnectionRuleSet] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncConnectionRuleSet] TO [cdp_Developer], [cdp_Integration];

/* spUpdate SQL for MJ_BizApps_Common: Activity Sync Connection Rule Sets */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Sync Connection Rule Sets
-- Item: spUpdateActivitySyncConnectionRuleSet
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- UPDATE PROCEDURE FOR ActivitySyncConnectionRuleSet
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spUpdateActivitySyncConnectionRuleSet]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spUpdateActivitySyncConnectionRuleSet];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spUpdateActivitySyncConnectionRuleSet]
    @ID uniqueidentifier,
    @ActivitySyncConnectionID uniqueidentifier = NULL,
    @ActivitySyncRuleSetID uniqueidentifier = NULL,
    @Sequence int = NULL,
    @IsEnabled bit = NULL
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE
        [${flyway:defaultSchema}].[ActivitySyncConnectionRuleSet]
    SET
        [ActivitySyncConnectionID] = ISNULL(@ActivitySyncConnectionID, [ActivitySyncConnectionID]),
        [ActivitySyncRuleSetID] = ISNULL(@ActivitySyncRuleSetID, [ActivitySyncRuleSetID]),
        [Sequence] = ISNULL(@Sequence, [Sequence]),
        [IsEnabled] = ISNULL(@IsEnabled, [IsEnabled]),
        [__mj_UpdatedAt] = GETUTCDATE()
    WHERE
        [ID] = @ID

    -- Check if the update was successful
    IF @@ROWCOUNT = 0
        -- Nothing was updated, return no rows, but column structure from base view intact, semantically correct this way.
        SELECT TOP 0 * FROM [${flyway:defaultSchema}].[vwActivitySyncConnectionRuleSets] WHERE 1=0
    ELSE
        -- Return the updated record so the caller can see the updated values and any calculated fields
        SELECT
                                        *
                                    FROM
                                        [${flyway:defaultSchema}].[vwActivitySyncConnectionRuleSets]
                                    WHERE
                                        [ID] = @ID
                                    
END
GO

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivitySyncConnectionRuleSet] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivitySyncConnectionRuleSet] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivitySyncConnectionRuleSet] TO [cdp_Developer], [cdp_Integration]
GO

------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the ActivitySyncConnectionRuleSet table
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[trgUpdateActivitySyncConnectionRuleSet]', 'TR') IS NOT NULL
    DROP TRIGGER [${flyway:defaultSchema}].[trgUpdateActivitySyncConnectionRuleSet];
GO
CREATE TRIGGER [${flyway:defaultSchema}].trgUpdateActivitySyncConnectionRuleSet
ON [${flyway:defaultSchema}].[ActivitySyncConnectionRuleSet]
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE([__mj_UpdatedAt])
    BEGIN
        UPDATE
            [${flyway:defaultSchema}].[ActivitySyncConnectionRuleSet]
        SET
            __mj_UpdatedAt = GETUTCDATE()
        FROM
            [${flyway:defaultSchema}].[ActivitySyncConnectionRuleSet] AS _organicTable
        INNER JOIN
            INSERTED AS I ON
            _organicTable.[ID] = I.[ID];
    END
END;
GO

/* spUpdate Permissions for MJ_BizApps_Common: Activity Sync Connection Rule Sets */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivitySyncConnectionRuleSet] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivitySyncConnectionRuleSet] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivitySyncConnectionRuleSet] TO [cdp_Developer], [cdp_Integration];

/* spDelete SQL for MJ_BizApps_Common: Activity Sync Connection Rule Sets */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Sync Connection Rule Sets
-- Item: spDeleteActivitySyncConnectionRuleSet
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- DELETE PROCEDURE FOR ActivitySyncConnectionRuleSet
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spDeleteActivitySyncConnectionRuleSet]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spDeleteActivitySyncConnectionRuleSet];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spDeleteActivitySyncConnectionRuleSet]
    @ID uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;

    DELETE FROM
        [${flyway:defaultSchema}].[ActivitySyncConnectionRuleSet]
    WHERE
        [ID] = @ID


    -- Check if the delete was successful
    IF @@ROWCOUNT = 0
        SELECT NULL AS [ID] -- Return NULL for all primary key fields to indicate no record was deleted
    ELSE
        SELECT @ID AS [ID] -- Return the primary key values to indicate we successfully deleted the record
END
GO
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivitySyncConnectionRuleSet] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivitySyncConnectionRuleSet] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivitySyncConnectionRuleSet] TO [cdp_Developer], [cdp_Integration];

/* spDelete Permissions for MJ_BizApps_Common: Activity Sync Connection Rule Sets */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivitySyncConnectionRuleSet] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivitySyncConnectionRuleSet] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivitySyncConnectionRuleSet] TO [cdp_Developer], [cdp_Integration];

/* Index for Foreign Keys for ActivitySyncConnection */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Sync Connections
-- Item: Index for Foreign Keys
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------
-- Index for foreign key OwnerUserID in table ActivitySyncConnection
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_ActivitySyncConnection_OwnerUserID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[ActivitySyncConnection]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[ActivitySyncConnection]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'OwnerUserID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_ActivitySyncConnection_OwnerUserID ON [${flyway:defaultSchema}].[ActivitySyncConnection] ([OwnerUserID]);

-- Index for foreign key ActivitySyncProviderTypeID in table ActivitySyncConnection
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_ActivitySyncConnection_ActivitySyncProviderTypeID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[ActivitySyncConnection]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[ActivitySyncConnection]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'ActivitySyncProviderTypeID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_ActivitySyncConnection_ActivitySyncProviderTypeID ON [${flyway:defaultSchema}].[ActivitySyncConnection] ([ActivitySyncProviderTypeID]);

-- Index for foreign key EncryptionKeyID in table ActivitySyncConnection
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_ActivitySyncConnection_EncryptionKeyID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[ActivitySyncConnection]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[ActivitySyncConnection]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'EncryptionKeyID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_ActivitySyncConnection_EncryptionKeyID ON [${flyway:defaultSchema}].[ActivitySyncConnection] ([EncryptionKeyID]);

-- Index for foreign key StorageProviderID in table ActivitySyncConnection
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_ActivitySyncConnection_StorageProviderID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[ActivitySyncConnection]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[ActivitySyncConnection]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'StorageProviderID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_ActivitySyncConnection_StorageProviderID ON [${flyway:defaultSchema}].[ActivitySyncConnection] ([StorageProviderID]);

/* Base View SQL for MJ_BizApps_Common: Activity Sync Connections */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Sync Connections
-- Item: vwActivitySyncConnections
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: Activity Sync Connections
-----               SCHEMA:      ${flyway:defaultSchema}
-----               BASE TABLE:  ActivitySyncConnection
-----               PRIMARY KEY: ID
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[vwActivitySyncConnections]', 'V') IS NOT NULL
    DROP VIEW [${flyway:defaultSchema}].[vwActivitySyncConnections];
GO

CREATE VIEW [${flyway:defaultSchema}].[vwActivitySyncConnections]
AS
SELECT
    a.*,
    MJUser_OwnerUserID.[Name] AS [OwnerUser],
    mjBizAppsCommonActivitySyncProviderType_ActivitySyncProviderTypeID.[Name] AS [ActivitySyncProviderType],
    MJEncryptionKey_EncryptionKeyID.[Name] AS [EncryptionKey],
    MJFileStorageProvider_StorageProviderID.[Name] AS [StorageProvider]
FROM
    [${flyway:defaultSchema}].[ActivitySyncConnection] AS a
LEFT OUTER JOIN
    [${mjSchema}].[User] AS MJUser_OwnerUserID
  ON
    [a].[OwnerUserID] = MJUser_OwnerUserID.[ID]
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[ActivitySyncProviderType] AS mjBizAppsCommonActivitySyncProviderType_ActivitySyncProviderTypeID
  ON
    [a].[ActivitySyncProviderTypeID] = mjBizAppsCommonActivitySyncProviderType_ActivitySyncProviderTypeID.[ID]
LEFT OUTER JOIN
    [${mjSchema}].[EncryptionKey] AS MJEncryptionKey_EncryptionKeyID
  ON
    [a].[EncryptionKeyID] = MJEncryptionKey_EncryptionKeyID.[ID]
LEFT OUTER JOIN
    [${mjSchema}].[FileStorageProvider] AS MJFileStorageProvider_StorageProviderID
  ON
    [a].[StorageProviderID] = MJFileStorageProvider_StorageProviderID.[ID]
GO
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivitySyncConnections] FROM [cdp_Developer]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivitySyncConnections] FROM [cdp_Integration]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivitySyncConnections] FROM [cdp_UI]
GRANT SELECT ON [${flyway:defaultSchema}].[vwActivitySyncConnections] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* Base View Permissions SQL for MJ_BizApps_Common: Activity Sync Connections */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Sync Connections
-- Item: Permissions for vwActivitySyncConnections
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivitySyncConnections] FROM [cdp_Developer]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivitySyncConnections] FROM [cdp_Integration]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivitySyncConnections] FROM [cdp_UI]
GRANT SELECT ON [${flyway:defaultSchema}].[vwActivitySyncConnections] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* spCreate SQL for MJ_BizApps_Common: Activity Sync Connections */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Sync Connections
-- Item: spCreateActivitySyncConnection
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- CREATE PROCEDURE FOR ActivitySyncConnection
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spCreateActivitySyncConnection]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spCreateActivitySyncConnection];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spCreateActivitySyncConnection]
    @ID uniqueidentifier = NULL,
    @Name nvarchar(200),
    @Provider_Clear bit = 0,
    @Provider nvarchar(40) = NULL,
    @Status nvarchar(20) = NULL,
    @Direction nvarchar(20) = NULL,
    @OwnerUserID uniqueidentifier,
    @CredentialsRef_Clear bit = 0,
    @CredentialsRef nvarchar(200) = NULL,
    @Mailbox_Clear bit = 0,
    @Mailbox nvarchar(320) = NULL,
    @LastSyncAt_Clear bit = 0,
    @LastSyncAt datetimeoffset = NULL,
    @LastError_Clear bit = 0,
    @LastError nvarchar(MAX) = NULL,
    @Settings_Clear bit = 0,
    @Settings nvarchar(MAX) = NULL,
    @ActivitySyncProviderTypeID_Clear bit = 0,
    @ActivitySyncProviderTypeID uniqueidentifier = NULL,
    @StartAt_Clear bit = 0,
    @StartAt datetimeoffset = NULL,
    @EndAt_Clear bit = 0,
    @EndAt datetimeoffset = NULL,
    @SkippedContentPolicy_Clear bit = 0,
    @SkippedContentPolicy nvarchar(20) = NULL,
    @EncryptionKeyID_Clear bit = 0,
    @EncryptionKeyID uniqueidentifier = NULL,
    @StorageProviderID_Clear bit = 0,
    @StorageProviderID uniqueidentifier = NULL,
    @MaxAttachmentBytes_Clear bit = 0,
    @MaxAttachmentBytes bigint = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @InsertedRow TABLE ([ID] UNIQUEIDENTIFIER)

    IF @ID IS NOT NULL
    BEGIN
        -- User provided a value, use it
        INSERT INTO [${flyway:defaultSchema}].[ActivitySyncConnection]
            (
                [ID],
                [Name],
                [Provider],
                [Status],
                [Direction],
                [OwnerUserID],
                [CredentialsRef],
                [Mailbox],
                [LastSyncAt],
                [LastError],
                [Settings],
                [ActivitySyncProviderTypeID],
                [StartAt],
                [EndAt],
                [SkippedContentPolicy],
                [EncryptionKeyID],
                [StorageProviderID],
                [MaxAttachmentBytes]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @ID,
                @Name,
                CASE WHEN @Provider_Clear = 1 THEN NULL ELSE ISNULL(@Provider, NULL) END,
                ISNULL(@Status, 'Active'),
                ISNULL(@Direction, 'Inbound'),
                @OwnerUserID,
                CASE WHEN @CredentialsRef_Clear = 1 THEN NULL ELSE ISNULL(@CredentialsRef, NULL) END,
                CASE WHEN @Mailbox_Clear = 1 THEN NULL ELSE ISNULL(@Mailbox, NULL) END,
                CASE WHEN @LastSyncAt_Clear = 1 THEN NULL ELSE ISNULL(@LastSyncAt, NULL) END,
                CASE WHEN @LastError_Clear = 1 THEN NULL ELSE ISNULL(@LastError, NULL) END,
                CASE WHEN @Settings_Clear = 1 THEN NULL ELSE ISNULL(@Settings, NULL) END,
                CASE WHEN @ActivitySyncProviderTypeID_Clear = 1 THEN NULL ELSE ISNULL(@ActivitySyncProviderTypeID, NULL) END,
                CASE WHEN @StartAt_Clear = 1 THEN NULL ELSE ISNULL(@StartAt, NULL) END,
                CASE WHEN @EndAt_Clear = 1 THEN NULL ELSE ISNULL(@EndAt, NULL) END,
                CASE WHEN @SkippedContentPolicy_Clear = 1 THEN NULL ELSE ISNULL(@SkippedContentPolicy, NULL) END,
                CASE WHEN @EncryptionKeyID_Clear = 1 THEN NULL ELSE ISNULL(@EncryptionKeyID, NULL) END,
                CASE WHEN @StorageProviderID_Clear = 1 THEN NULL ELSE ISNULL(@StorageProviderID, NULL) END,
                CASE WHEN @MaxAttachmentBytes_Clear = 1 THEN NULL ELSE ISNULL(@MaxAttachmentBytes, NULL) END
            )
    END
    ELSE
    BEGIN
        -- No value provided, let database use its default (e.g., NEWSEQUENTIALID())
        INSERT INTO [${flyway:defaultSchema}].[ActivitySyncConnection]
            (
                [Name],
                [Provider],
                [Status],
                [Direction],
                [OwnerUserID],
                [CredentialsRef],
                [Mailbox],
                [LastSyncAt],
                [LastError],
                [Settings],
                [ActivitySyncProviderTypeID],
                [StartAt],
                [EndAt],
                [SkippedContentPolicy],
                [EncryptionKeyID],
                [StorageProviderID],
                [MaxAttachmentBytes]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @Name,
                CASE WHEN @Provider_Clear = 1 THEN NULL ELSE ISNULL(@Provider, NULL) END,
                ISNULL(@Status, 'Active'),
                ISNULL(@Direction, 'Inbound'),
                @OwnerUserID,
                CASE WHEN @CredentialsRef_Clear = 1 THEN NULL ELSE ISNULL(@CredentialsRef, NULL) END,
                CASE WHEN @Mailbox_Clear = 1 THEN NULL ELSE ISNULL(@Mailbox, NULL) END,
                CASE WHEN @LastSyncAt_Clear = 1 THEN NULL ELSE ISNULL(@LastSyncAt, NULL) END,
                CASE WHEN @LastError_Clear = 1 THEN NULL ELSE ISNULL(@LastError, NULL) END,
                CASE WHEN @Settings_Clear = 1 THEN NULL ELSE ISNULL(@Settings, NULL) END,
                CASE WHEN @ActivitySyncProviderTypeID_Clear = 1 THEN NULL ELSE ISNULL(@ActivitySyncProviderTypeID, NULL) END,
                CASE WHEN @StartAt_Clear = 1 THEN NULL ELSE ISNULL(@StartAt, NULL) END,
                CASE WHEN @EndAt_Clear = 1 THEN NULL ELSE ISNULL(@EndAt, NULL) END,
                CASE WHEN @SkippedContentPolicy_Clear = 1 THEN NULL ELSE ISNULL(@SkippedContentPolicy, NULL) END,
                CASE WHEN @EncryptionKeyID_Clear = 1 THEN NULL ELSE ISNULL(@EncryptionKeyID, NULL) END,
                CASE WHEN @StorageProviderID_Clear = 1 THEN NULL ELSE ISNULL(@StorageProviderID, NULL) END,
                CASE WHEN @MaxAttachmentBytes_Clear = 1 THEN NULL ELSE ISNULL(@MaxAttachmentBytes, NULL) END
            )
    END
    -- return the new record from the base view, which might have some calculated fields
    DECLARE @__mj_InsertedID UNIQUEIDENTIFIER = (SELECT TOP (1) [ID] FROM @InsertedRow);
    SELECT * FROM [${flyway:defaultSchema}].[vwActivitySyncConnections] WHERE [ID] = @__mj_InsertedID
END
GO
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncConnection] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncConnection] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncConnection] TO [cdp_Developer], [cdp_Integration];

/* spCreate Permissions for MJ_BizApps_Common: Activity Sync Connections */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncConnection] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncConnection] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncConnection] TO [cdp_Developer], [cdp_Integration];

/* spUpdate SQL for MJ_BizApps_Common: Activity Sync Connections */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Sync Connections
-- Item: spUpdateActivitySyncConnection
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- UPDATE PROCEDURE FOR ActivitySyncConnection
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spUpdateActivitySyncConnection]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spUpdateActivitySyncConnection];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spUpdateActivitySyncConnection]
    @ID uniqueidentifier,
    @Name nvarchar(200) = NULL,
    @Provider_Clear bit = 0,
    @Provider nvarchar(40) = NULL,
    @Status nvarchar(20) = NULL,
    @Direction nvarchar(20) = NULL,
    @OwnerUserID uniqueidentifier = NULL,
    @CredentialsRef_Clear bit = 0,
    @CredentialsRef nvarchar(200) = NULL,
    @Mailbox_Clear bit = 0,
    @Mailbox nvarchar(320) = NULL,
    @LastSyncAt_Clear bit = 0,
    @LastSyncAt datetimeoffset = NULL,
    @LastError_Clear bit = 0,
    @LastError nvarchar(MAX) = NULL,
    @Settings_Clear bit = 0,
    @Settings nvarchar(MAX) = NULL,
    @ActivitySyncProviderTypeID_Clear bit = 0,
    @ActivitySyncProviderTypeID uniqueidentifier = NULL,
    @StartAt_Clear bit = 0,
    @StartAt datetimeoffset = NULL,
    @EndAt_Clear bit = 0,
    @EndAt datetimeoffset = NULL,
    @SkippedContentPolicy_Clear bit = 0,
    @SkippedContentPolicy nvarchar(20) = NULL,
    @EncryptionKeyID_Clear bit = 0,
    @EncryptionKeyID uniqueidentifier = NULL,
    @StorageProviderID_Clear bit = 0,
    @StorageProviderID uniqueidentifier = NULL,
    @MaxAttachmentBytes_Clear bit = 0,
    @MaxAttachmentBytes bigint = NULL
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE
        [${flyway:defaultSchema}].[ActivitySyncConnection]
    SET
        [Name] = ISNULL(@Name, [Name]),
        [Provider] = CASE WHEN @Provider_Clear = 1 THEN NULL ELSE ISNULL(@Provider, [Provider]) END,
        [Status] = ISNULL(@Status, [Status]),
        [Direction] = ISNULL(@Direction, [Direction]),
        [OwnerUserID] = ISNULL(@OwnerUserID, [OwnerUserID]),
        [CredentialsRef] = CASE WHEN @CredentialsRef_Clear = 1 THEN NULL ELSE ISNULL(@CredentialsRef, [CredentialsRef]) END,
        [Mailbox] = CASE WHEN @Mailbox_Clear = 1 THEN NULL ELSE ISNULL(@Mailbox, [Mailbox]) END,
        [LastSyncAt] = CASE WHEN @LastSyncAt_Clear = 1 THEN NULL ELSE ISNULL(@LastSyncAt, [LastSyncAt]) END,
        [LastError] = CASE WHEN @LastError_Clear = 1 THEN NULL ELSE ISNULL(@LastError, [LastError]) END,
        [Settings] = CASE WHEN @Settings_Clear = 1 THEN NULL ELSE ISNULL(@Settings, [Settings]) END,
        [ActivitySyncProviderTypeID] = CASE WHEN @ActivitySyncProviderTypeID_Clear = 1 THEN NULL ELSE ISNULL(@ActivitySyncProviderTypeID, [ActivitySyncProviderTypeID]) END,
        [StartAt] = CASE WHEN @StartAt_Clear = 1 THEN NULL ELSE ISNULL(@StartAt, [StartAt]) END,
        [EndAt] = CASE WHEN @EndAt_Clear = 1 THEN NULL ELSE ISNULL(@EndAt, [EndAt]) END,
        [SkippedContentPolicy] = CASE WHEN @SkippedContentPolicy_Clear = 1 THEN NULL ELSE ISNULL(@SkippedContentPolicy, [SkippedContentPolicy]) END,
        [EncryptionKeyID] = CASE WHEN @EncryptionKeyID_Clear = 1 THEN NULL ELSE ISNULL(@EncryptionKeyID, [EncryptionKeyID]) END,
        [StorageProviderID] = CASE WHEN @StorageProviderID_Clear = 1 THEN NULL ELSE ISNULL(@StorageProviderID, [StorageProviderID]) END,
        [MaxAttachmentBytes] = CASE WHEN @MaxAttachmentBytes_Clear = 1 THEN NULL ELSE ISNULL(@MaxAttachmentBytes, [MaxAttachmentBytes]) END,
        [__mj_UpdatedAt] = GETUTCDATE()
    WHERE
        [ID] = @ID

    -- Check if the update was successful
    IF @@ROWCOUNT = 0
        -- Nothing was updated, return no rows, but column structure from base view intact, semantically correct this way.
        SELECT TOP 0 * FROM [${flyway:defaultSchema}].[vwActivitySyncConnections] WHERE 1=0
    ELSE
        -- Return the updated record so the caller can see the updated values and any calculated fields
        SELECT
                                        *
                                    FROM
                                        [${flyway:defaultSchema}].[vwActivitySyncConnections]
                                    WHERE
                                        [ID] = @ID
                                    
END
GO

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivitySyncConnection] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivitySyncConnection] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivitySyncConnection] TO [cdp_Developer], [cdp_Integration]
GO

------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the ActivitySyncConnection table
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[trgUpdateActivitySyncConnection]', 'TR') IS NOT NULL
    DROP TRIGGER [${flyway:defaultSchema}].[trgUpdateActivitySyncConnection];
GO
CREATE TRIGGER [${flyway:defaultSchema}].trgUpdateActivitySyncConnection
ON [${flyway:defaultSchema}].[ActivitySyncConnection]
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE([__mj_UpdatedAt])
    BEGIN
        UPDATE
            [${flyway:defaultSchema}].[ActivitySyncConnection]
        SET
            __mj_UpdatedAt = GETUTCDATE()
        FROM
            [${flyway:defaultSchema}].[ActivitySyncConnection] AS _organicTable
        INNER JOIN
            INSERTED AS I ON
            _organicTable.[ID] = I.[ID];
    END
END;
GO

/* spUpdate Permissions for MJ_BizApps_Common: Activity Sync Connections */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivitySyncConnection] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivitySyncConnection] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivitySyncConnection] TO [cdp_Developer], [cdp_Integration];

/* spDelete SQL for MJ_BizApps_Common: Activity Sync Connections */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Sync Connections
-- Item: spDeleteActivitySyncConnection
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- DELETE PROCEDURE FOR ActivitySyncConnection
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spDeleteActivitySyncConnection]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spDeleteActivitySyncConnection];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spDeleteActivitySyncConnection]
    @ID uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;

    DELETE FROM
        [${flyway:defaultSchema}].[ActivitySyncConnection]
    WHERE
        [ID] = @ID


    -- Check if the delete was successful
    IF @@ROWCOUNT = 0
        SELECT NULL AS [ID] -- Return NULL for all primary key fields to indicate no record was deleted
    ELSE
        SELECT @ID AS [ID] -- Return the primary key values to indicate we successfully deleted the record
END
GO
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivitySyncConnection] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivitySyncConnection] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivitySyncConnection] TO [cdp_Developer], [cdp_Integration];

/* spDelete Permissions for MJ_BizApps_Common: Activity Sync Connections */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivitySyncConnection] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivitySyncConnection] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivitySyncConnection] TO [cdp_Developer], [cdp_Integration];

/* Index for Foreign Keys for ActivitySyncExclusion */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Sync Exclusions
-- Item: Index for Foreign Keys
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------
-- Index for foreign key ActivitySyncRuleSetID in table ActivitySyncExclusion
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_ActivitySyncExclusion_ActivitySyncRuleSetID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[ActivitySyncExclusion]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[ActivitySyncExclusion]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'ActivitySyncRuleSetID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_ActivitySyncExclusion_ActivitySyncRuleSetID ON [${flyway:defaultSchema}].[ActivitySyncExclusion] ([ActivitySyncRuleSetID]);

-- Index for foreign key PersonID in table ActivitySyncExclusion
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_ActivitySyncExclusion_PersonID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[ActivitySyncExclusion]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[ActivitySyncExclusion]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'PersonID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_ActivitySyncExclusion_PersonID ON [${flyway:defaultSchema}].[ActivitySyncExclusion] ([PersonID]);

/* Base View SQL for MJ_BizApps_Common: Activity Sync Exclusions */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Sync Exclusions
-- Item: vwActivitySyncExclusions
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: Activity Sync Exclusions
-----               SCHEMA:      ${flyway:defaultSchema}
-----               BASE TABLE:  ActivitySyncExclusion
-----               PRIMARY KEY: ID
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[vwActivitySyncExclusions]', 'V') IS NOT NULL
    DROP VIEW [${flyway:defaultSchema}].[vwActivitySyncExclusions];
GO

CREATE VIEW [${flyway:defaultSchema}].[vwActivitySyncExclusions]
AS
SELECT
    a.*,
    mjBizAppsCommonActivitySyncRuleSet_ActivitySyncRuleSetID.[Name] AS [ActivitySyncRuleSet],
    mjBizAppsCommonPerson_PersonID.[DisplayName] AS [Person]
FROM
    [${flyway:defaultSchema}].[ActivitySyncExclusion] AS a
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[ActivitySyncRuleSet] AS mjBizAppsCommonActivitySyncRuleSet_ActivitySyncRuleSetID
  ON
    [a].[ActivitySyncRuleSetID] = mjBizAppsCommonActivitySyncRuleSet_ActivitySyncRuleSetID.[ID]
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[Person] AS mjBizAppsCommonPerson_PersonID
  ON
    [a].[PersonID] = mjBizAppsCommonPerson_PersonID.[ID]
GO
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivitySyncExclusions] FROM [cdp_Developer]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivitySyncExclusions] FROM [cdp_Integration]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivitySyncExclusions] FROM [cdp_UI]
GRANT SELECT ON [${flyway:defaultSchema}].[vwActivitySyncExclusions] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* Base View Permissions SQL for MJ_BizApps_Common: Activity Sync Exclusions */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Sync Exclusions
-- Item: Permissions for vwActivitySyncExclusions
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivitySyncExclusions] FROM [cdp_Developer]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivitySyncExclusions] FROM [cdp_Integration]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivitySyncExclusions] FROM [cdp_UI]
GRANT SELECT ON [${flyway:defaultSchema}].[vwActivitySyncExclusions] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* spCreate SQL for MJ_BizApps_Common: Activity Sync Exclusions */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Sync Exclusions
-- Item: spCreateActivitySyncExclusion
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- CREATE PROCEDURE FOR ActivitySyncExclusion
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spCreateActivitySyncExclusion]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spCreateActivitySyncExclusion];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spCreateActivitySyncExclusion]
    @ID uniqueidentifier = NULL,
    @ActivitySyncRuleSetID_Clear bit = 0,
    @ActivitySyncRuleSetID uniqueidentifier = NULL,
    @IdentityKind nvarchar(20),
    @IdentityValue nvarchar(320),
    @PersonID_Clear bit = 0,
    @PersonID uniqueidentifier = NULL,
    @Reason_Clear bit = 0,
    @Reason nvarchar(MAX) = NULL,
    @EffectiveFrom_Clear bit = 0,
    @EffectiveFrom datetimeoffset = NULL,
    @EffectiveTo_Clear bit = 0,
    @EffectiveTo datetimeoffset = NULL,
    @IsEnabled bit = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @InsertedRow TABLE ([ID] UNIQUEIDENTIFIER)

    IF @ID IS NOT NULL
    BEGIN
        -- User provided a value, use it
        INSERT INTO [${flyway:defaultSchema}].[ActivitySyncExclusion]
            (
                [ID],
                [ActivitySyncRuleSetID],
                [IdentityKind],
                [IdentityValue],
                [PersonID],
                [Reason],
                [EffectiveFrom],
                [EffectiveTo],
                [IsEnabled]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @ID,
                CASE WHEN @ActivitySyncRuleSetID_Clear = 1 THEN NULL ELSE ISNULL(@ActivitySyncRuleSetID, NULL) END,
                @IdentityKind,
                @IdentityValue,
                CASE WHEN @PersonID_Clear = 1 THEN NULL ELSE ISNULL(@PersonID, NULL) END,
                CASE WHEN @Reason_Clear = 1 THEN NULL ELSE ISNULL(@Reason, NULL) END,
                CASE WHEN @EffectiveFrom_Clear = 1 THEN NULL ELSE ISNULL(@EffectiveFrom, NULL) END,
                CASE WHEN @EffectiveTo_Clear = 1 THEN NULL ELSE ISNULL(@EffectiveTo, NULL) END,
                ISNULL(@IsEnabled, 1)
            )
    END
    ELSE
    BEGIN
        -- No value provided, let database use its default (e.g., NEWSEQUENTIALID())
        INSERT INTO [${flyway:defaultSchema}].[ActivitySyncExclusion]
            (
                [ActivitySyncRuleSetID],
                [IdentityKind],
                [IdentityValue],
                [PersonID],
                [Reason],
                [EffectiveFrom],
                [EffectiveTo],
                [IsEnabled]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                CASE WHEN @ActivitySyncRuleSetID_Clear = 1 THEN NULL ELSE ISNULL(@ActivitySyncRuleSetID, NULL) END,
                @IdentityKind,
                @IdentityValue,
                CASE WHEN @PersonID_Clear = 1 THEN NULL ELSE ISNULL(@PersonID, NULL) END,
                CASE WHEN @Reason_Clear = 1 THEN NULL ELSE ISNULL(@Reason, NULL) END,
                CASE WHEN @EffectiveFrom_Clear = 1 THEN NULL ELSE ISNULL(@EffectiveFrom, NULL) END,
                CASE WHEN @EffectiveTo_Clear = 1 THEN NULL ELSE ISNULL(@EffectiveTo, NULL) END,
                ISNULL(@IsEnabled, 1)
            )
    END
    -- return the new record from the base view, which might have some calculated fields
    DECLARE @__mj_InsertedID UNIQUEIDENTIFIER = (SELECT TOP (1) [ID] FROM @InsertedRow);
    SELECT * FROM [${flyway:defaultSchema}].[vwActivitySyncExclusions] WHERE [ID] = @__mj_InsertedID
END
GO
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncExclusion] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncExclusion] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncExclusion] TO [cdp_Developer], [cdp_Integration];

/* spCreate Permissions for MJ_BizApps_Common: Activity Sync Exclusions */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncExclusion] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncExclusion] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncExclusion] TO [cdp_Developer], [cdp_Integration];

/* spUpdate SQL for MJ_BizApps_Common: Activity Sync Exclusions */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Sync Exclusions
-- Item: spUpdateActivitySyncExclusion
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- UPDATE PROCEDURE FOR ActivitySyncExclusion
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spUpdateActivitySyncExclusion]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spUpdateActivitySyncExclusion];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spUpdateActivitySyncExclusion]
    @ID uniqueidentifier,
    @ActivitySyncRuleSetID_Clear bit = 0,
    @ActivitySyncRuleSetID uniqueidentifier = NULL,
    @IdentityKind nvarchar(20) = NULL,
    @IdentityValue nvarchar(320) = NULL,
    @PersonID_Clear bit = 0,
    @PersonID uniqueidentifier = NULL,
    @Reason_Clear bit = 0,
    @Reason nvarchar(MAX) = NULL,
    @EffectiveFrom_Clear bit = 0,
    @EffectiveFrom datetimeoffset = NULL,
    @EffectiveTo_Clear bit = 0,
    @EffectiveTo datetimeoffset = NULL,
    @IsEnabled bit = NULL
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE
        [${flyway:defaultSchema}].[ActivitySyncExclusion]
    SET
        [ActivitySyncRuleSetID] = CASE WHEN @ActivitySyncRuleSetID_Clear = 1 THEN NULL ELSE ISNULL(@ActivitySyncRuleSetID, [ActivitySyncRuleSetID]) END,
        [IdentityKind] = ISNULL(@IdentityKind, [IdentityKind]),
        [IdentityValue] = ISNULL(@IdentityValue, [IdentityValue]),
        [PersonID] = CASE WHEN @PersonID_Clear = 1 THEN NULL ELSE ISNULL(@PersonID, [PersonID]) END,
        [Reason] = CASE WHEN @Reason_Clear = 1 THEN NULL ELSE ISNULL(@Reason, [Reason]) END,
        [EffectiveFrom] = CASE WHEN @EffectiveFrom_Clear = 1 THEN NULL ELSE ISNULL(@EffectiveFrom, [EffectiveFrom]) END,
        [EffectiveTo] = CASE WHEN @EffectiveTo_Clear = 1 THEN NULL ELSE ISNULL(@EffectiveTo, [EffectiveTo]) END,
        [IsEnabled] = ISNULL(@IsEnabled, [IsEnabled]),
        [__mj_UpdatedAt] = GETUTCDATE()
    WHERE
        [ID] = @ID

    -- Check if the update was successful
    IF @@ROWCOUNT = 0
        -- Nothing was updated, return no rows, but column structure from base view intact, semantically correct this way.
        SELECT TOP 0 * FROM [${flyway:defaultSchema}].[vwActivitySyncExclusions] WHERE 1=0
    ELSE
        -- Return the updated record so the caller can see the updated values and any calculated fields
        SELECT
                                        *
                                    FROM
                                        [${flyway:defaultSchema}].[vwActivitySyncExclusions]
                                    WHERE
                                        [ID] = @ID
                                    
END
GO

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivitySyncExclusion] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivitySyncExclusion] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivitySyncExclusion] TO [cdp_Developer], [cdp_Integration]
GO

------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the ActivitySyncExclusion table
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[trgUpdateActivitySyncExclusion]', 'TR') IS NOT NULL
    DROP TRIGGER [${flyway:defaultSchema}].[trgUpdateActivitySyncExclusion];
GO
CREATE TRIGGER [${flyway:defaultSchema}].trgUpdateActivitySyncExclusion
ON [${flyway:defaultSchema}].[ActivitySyncExclusion]
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE([__mj_UpdatedAt])
    BEGIN
        UPDATE
            [${flyway:defaultSchema}].[ActivitySyncExclusion]
        SET
            __mj_UpdatedAt = GETUTCDATE()
        FROM
            [${flyway:defaultSchema}].[ActivitySyncExclusion] AS _organicTable
        INNER JOIN
            INSERTED AS I ON
            _organicTable.[ID] = I.[ID];
    END
END;
GO

/* spUpdate Permissions for MJ_BizApps_Common: Activity Sync Exclusions */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivitySyncExclusion] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivitySyncExclusion] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivitySyncExclusion] TO [cdp_Developer], [cdp_Integration];

/* spDelete SQL for MJ_BizApps_Common: Activity Sync Exclusions */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Sync Exclusions
-- Item: spDeleteActivitySyncExclusion
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- DELETE PROCEDURE FOR ActivitySyncExclusion
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spDeleteActivitySyncExclusion]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spDeleteActivitySyncExclusion];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spDeleteActivitySyncExclusion]
    @ID uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;

    DELETE FROM
        [${flyway:defaultSchema}].[ActivitySyncExclusion]
    WHERE
        [ID] = @ID


    -- Check if the delete was successful
    IF @@ROWCOUNT = 0
        SELECT NULL AS [ID] -- Return NULL for all primary key fields to indicate no record was deleted
    ELSE
        SELECT @ID AS [ID] -- Return the primary key values to indicate we successfully deleted the record
END
GO
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivitySyncExclusion] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivitySyncExclusion] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivitySyncExclusion] TO [cdp_Developer], [cdp_Integration];

/* spDelete Permissions for MJ_BizApps_Common: Activity Sync Exclusions */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivitySyncExclusion] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivitySyncExclusion] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivitySyncExclusion] TO [cdp_Developer], [cdp_Integration];

/* Index for Foreign Keys for ActivitySyncExtension */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Sync Extensions
-- Item: Index for Foreign Keys
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------
-- Index for foreign key ActivitySyncConnectionID in table ActivitySyncExtension
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_ActivitySyncExtension_ActivitySyncConnectionID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[ActivitySyncExtension]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[ActivitySyncExtension]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'ActivitySyncConnectionID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_ActivitySyncExtension_ActivitySyncConnectionID ON [${flyway:defaultSchema}].[ActivitySyncExtension] ([ActivitySyncConnectionID]);

-- Index for foreign key ActivitySyncProviderTypeID in table ActivitySyncExtension
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_ActivitySyncExtension_ActivitySyncProviderTypeID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[ActivitySyncExtension]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[ActivitySyncExtension]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'ActivitySyncProviderTypeID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_ActivitySyncExtension_ActivitySyncProviderTypeID ON [${flyway:defaultSchema}].[ActivitySyncExtension] ([ActivitySyncProviderTypeID]);

/* Base View SQL for MJ_BizApps_Common: Activity Sync Extensions */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Sync Extensions
-- Item: vwActivitySyncExtensions
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: Activity Sync Extensions
-----               SCHEMA:      ${flyway:defaultSchema}
-----               BASE TABLE:  ActivitySyncExtension
-----               PRIMARY KEY: ID
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[vwActivitySyncExtensions]', 'V') IS NOT NULL
    DROP VIEW [${flyway:defaultSchema}].[vwActivitySyncExtensions];
GO

CREATE VIEW [${flyway:defaultSchema}].[vwActivitySyncExtensions]
AS
SELECT
    a.*,
    mjBizAppsCommonActivitySyncConnection_ActivitySyncConnectionID.[Name] AS [ActivitySyncConnection],
    mjBizAppsCommonActivitySyncProviderType_ActivitySyncProviderTypeID.[Name] AS [ActivitySyncProviderType]
FROM
    [${flyway:defaultSchema}].[ActivitySyncExtension] AS a
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[ActivitySyncConnection] AS mjBizAppsCommonActivitySyncConnection_ActivitySyncConnectionID
  ON
    [a].[ActivitySyncConnectionID] = mjBizAppsCommonActivitySyncConnection_ActivitySyncConnectionID.[ID]
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[ActivitySyncProviderType] AS mjBizAppsCommonActivitySyncProviderType_ActivitySyncProviderTypeID
  ON
    [a].[ActivitySyncProviderTypeID] = mjBizAppsCommonActivitySyncProviderType_ActivitySyncProviderTypeID.[ID]
GO
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivitySyncExtensions] FROM [cdp_Developer]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivitySyncExtensions] FROM [cdp_Integration]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivitySyncExtensions] FROM [cdp_UI]
GRANT SELECT ON [${flyway:defaultSchema}].[vwActivitySyncExtensions] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* Base View Permissions SQL for MJ_BizApps_Common: Activity Sync Extensions */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Sync Extensions
-- Item: Permissions for vwActivitySyncExtensions
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivitySyncExtensions] FROM [cdp_Developer]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivitySyncExtensions] FROM [cdp_Integration]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivitySyncExtensions] FROM [cdp_UI]
GRANT SELECT ON [${flyway:defaultSchema}].[vwActivitySyncExtensions] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* spCreate SQL for MJ_BizApps_Common: Activity Sync Extensions */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Sync Extensions
-- Item: spCreateActivitySyncExtension
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- CREATE PROCEDURE FOR ActivitySyncExtension
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spCreateActivitySyncExtension]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spCreateActivitySyncExtension];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spCreateActivitySyncExtension]
    @ID uniqueidentifier = NULL,
    @Name nvarchar(200),
    @Description_Clear bit = 0,
    @Description nvarchar(MAX) = NULL,
    @DriverClass nvarchar(200),
    @ActivitySyncConnectionID_Clear bit = 0,
    @ActivitySyncConnectionID uniqueidentifier = NULL,
    @ActivitySyncProviderTypeID_Clear bit = 0,
    @ActivitySyncProviderTypeID uniqueidentifier = NULL,
    @Sequence int = NULL,
    @FailurePolicy nvarchar(20) = NULL,
    @TimeoutMS int = NULL,
    @IsEnabled bit = NULL,
    @LastRunAt_Clear bit = 0,
    @LastRunAt datetimeoffset = NULL,
    @LastError_Clear bit = 0,
    @LastError nvarchar(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @InsertedRow TABLE ([ID] UNIQUEIDENTIFIER)

    IF @ID IS NOT NULL
    BEGIN
        -- User provided a value, use it
        INSERT INTO [${flyway:defaultSchema}].[ActivitySyncExtension]
            (
                [ID],
                [Name],
                [Description],
                [DriverClass],
                [ActivitySyncConnectionID],
                [ActivitySyncProviderTypeID],
                [Sequence],
                [FailurePolicy],
                [TimeoutMS],
                [IsEnabled],
                [LastRunAt],
                [LastError]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @ID,
                @Name,
                CASE WHEN @Description_Clear = 1 THEN NULL ELSE ISNULL(@Description, NULL) END,
                @DriverClass,
                CASE WHEN @ActivitySyncConnectionID_Clear = 1 THEN NULL ELSE ISNULL(@ActivitySyncConnectionID, NULL) END,
                CASE WHEN @ActivitySyncProviderTypeID_Clear = 1 THEN NULL ELSE ISNULL(@ActivitySyncProviderTypeID, NULL) END,
                ISNULL(@Sequence, 0),
                ISNULL(@FailurePolicy, 'Skip'),
                ISNULL(@TimeoutMS, 5000),
                ISNULL(@IsEnabled, 1),
                CASE WHEN @LastRunAt_Clear = 1 THEN NULL ELSE ISNULL(@LastRunAt, NULL) END,
                CASE WHEN @LastError_Clear = 1 THEN NULL ELSE ISNULL(@LastError, NULL) END
            )
    END
    ELSE
    BEGIN
        -- No value provided, let database use its default (e.g., NEWSEQUENTIALID())
        INSERT INTO [${flyway:defaultSchema}].[ActivitySyncExtension]
            (
                [Name],
                [Description],
                [DriverClass],
                [ActivitySyncConnectionID],
                [ActivitySyncProviderTypeID],
                [Sequence],
                [FailurePolicy],
                [TimeoutMS],
                [IsEnabled],
                [LastRunAt],
                [LastError]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @Name,
                CASE WHEN @Description_Clear = 1 THEN NULL ELSE ISNULL(@Description, NULL) END,
                @DriverClass,
                CASE WHEN @ActivitySyncConnectionID_Clear = 1 THEN NULL ELSE ISNULL(@ActivitySyncConnectionID, NULL) END,
                CASE WHEN @ActivitySyncProviderTypeID_Clear = 1 THEN NULL ELSE ISNULL(@ActivitySyncProviderTypeID, NULL) END,
                ISNULL(@Sequence, 0),
                ISNULL(@FailurePolicy, 'Skip'),
                ISNULL(@TimeoutMS, 5000),
                ISNULL(@IsEnabled, 1),
                CASE WHEN @LastRunAt_Clear = 1 THEN NULL ELSE ISNULL(@LastRunAt, NULL) END,
                CASE WHEN @LastError_Clear = 1 THEN NULL ELSE ISNULL(@LastError, NULL) END
            )
    END
    -- return the new record from the base view, which might have some calculated fields
    DECLARE @__mj_InsertedID UNIQUEIDENTIFIER = (SELECT TOP (1) [ID] FROM @InsertedRow);
    SELECT * FROM [${flyway:defaultSchema}].[vwActivitySyncExtensions] WHERE [ID] = @__mj_InsertedID
END
GO
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncExtension] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncExtension] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncExtension] TO [cdp_Developer], [cdp_Integration];

/* spCreate Permissions for MJ_BizApps_Common: Activity Sync Extensions */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncExtension] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncExtension] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncExtension] TO [cdp_Developer], [cdp_Integration];

/* spUpdate SQL for MJ_BizApps_Common: Activity Sync Extensions */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Sync Extensions
-- Item: spUpdateActivitySyncExtension
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- UPDATE PROCEDURE FOR ActivitySyncExtension
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spUpdateActivitySyncExtension]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spUpdateActivitySyncExtension];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spUpdateActivitySyncExtension]
    @ID uniqueidentifier,
    @Name nvarchar(200) = NULL,
    @Description_Clear bit = 0,
    @Description nvarchar(MAX) = NULL,
    @DriverClass nvarchar(200) = NULL,
    @ActivitySyncConnectionID_Clear bit = 0,
    @ActivitySyncConnectionID uniqueidentifier = NULL,
    @ActivitySyncProviderTypeID_Clear bit = 0,
    @ActivitySyncProviderTypeID uniqueidentifier = NULL,
    @Sequence int = NULL,
    @FailurePolicy nvarchar(20) = NULL,
    @TimeoutMS int = NULL,
    @IsEnabled bit = NULL,
    @LastRunAt_Clear bit = 0,
    @LastRunAt datetimeoffset = NULL,
    @LastError_Clear bit = 0,
    @LastError nvarchar(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE
        [${flyway:defaultSchema}].[ActivitySyncExtension]
    SET
        [Name] = ISNULL(@Name, [Name]),
        [Description] = CASE WHEN @Description_Clear = 1 THEN NULL ELSE ISNULL(@Description, [Description]) END,
        [DriverClass] = ISNULL(@DriverClass, [DriverClass]),
        [ActivitySyncConnectionID] = CASE WHEN @ActivitySyncConnectionID_Clear = 1 THEN NULL ELSE ISNULL(@ActivitySyncConnectionID, [ActivitySyncConnectionID]) END,
        [ActivitySyncProviderTypeID] = CASE WHEN @ActivitySyncProviderTypeID_Clear = 1 THEN NULL ELSE ISNULL(@ActivitySyncProviderTypeID, [ActivitySyncProviderTypeID]) END,
        [Sequence] = ISNULL(@Sequence, [Sequence]),
        [FailurePolicy] = ISNULL(@FailurePolicy, [FailurePolicy]),
        [TimeoutMS] = ISNULL(@TimeoutMS, [TimeoutMS]),
        [IsEnabled] = ISNULL(@IsEnabled, [IsEnabled]),
        [LastRunAt] = CASE WHEN @LastRunAt_Clear = 1 THEN NULL ELSE ISNULL(@LastRunAt, [LastRunAt]) END,
        [LastError] = CASE WHEN @LastError_Clear = 1 THEN NULL ELSE ISNULL(@LastError, [LastError]) END,
        [__mj_UpdatedAt] = GETUTCDATE()
    WHERE
        [ID] = @ID

    -- Check if the update was successful
    IF @@ROWCOUNT = 0
        -- Nothing was updated, return no rows, but column structure from base view intact, semantically correct this way.
        SELECT TOP 0 * FROM [${flyway:defaultSchema}].[vwActivitySyncExtensions] WHERE 1=0
    ELSE
        -- Return the updated record so the caller can see the updated values and any calculated fields
        SELECT
                                        *
                                    FROM
                                        [${flyway:defaultSchema}].[vwActivitySyncExtensions]
                                    WHERE
                                        [ID] = @ID
                                    
END
GO

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivitySyncExtension] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivitySyncExtension] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivitySyncExtension] TO [cdp_Developer], [cdp_Integration]
GO

------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the ActivitySyncExtension table
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[trgUpdateActivitySyncExtension]', 'TR') IS NOT NULL
    DROP TRIGGER [${flyway:defaultSchema}].[trgUpdateActivitySyncExtension];
GO
CREATE TRIGGER [${flyway:defaultSchema}].trgUpdateActivitySyncExtension
ON [${flyway:defaultSchema}].[ActivitySyncExtension]
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE([__mj_UpdatedAt])
    BEGIN
        UPDATE
            [${flyway:defaultSchema}].[ActivitySyncExtension]
        SET
            __mj_UpdatedAt = GETUTCDATE()
        FROM
            [${flyway:defaultSchema}].[ActivitySyncExtension] AS _organicTable
        INNER JOIN
            INSERTED AS I ON
            _organicTable.[ID] = I.[ID];
    END
END;
GO

/* spUpdate Permissions for MJ_BizApps_Common: Activity Sync Extensions */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivitySyncExtension] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivitySyncExtension] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivitySyncExtension] TO [cdp_Developer], [cdp_Integration];

/* spDelete SQL for MJ_BizApps_Common: Activity Sync Extensions */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Sync Extensions
-- Item: spDeleteActivitySyncExtension
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- DELETE PROCEDURE FOR ActivitySyncExtension
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spDeleteActivitySyncExtension]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spDeleteActivitySyncExtension];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spDeleteActivitySyncExtension]
    @ID uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;

    DELETE FROM
        [${flyway:defaultSchema}].[ActivitySyncExtension]
    WHERE
        [ID] = @ID


    -- Check if the delete was successful
    IF @@ROWCOUNT = 0
        SELECT NULL AS [ID] -- Return NULL for all primary key fields to indicate no record was deleted
    ELSE
        SELECT @ID AS [ID] -- Return the primary key values to indicate we successfully deleted the record
END
GO
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivitySyncExtension] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivitySyncExtension] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivitySyncExtension] TO [cdp_Developer], [cdp_Integration];

/* spDelete Permissions for MJ_BizApps_Common: Activity Sync Extensions */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivitySyncExtension] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivitySyncExtension] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivitySyncExtension] TO [cdp_Developer], [cdp_Integration];

/* Index for Foreign Keys for ActivitySyncProviderType */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Sync Provider Types
-- Item: Index for Foreign Keys
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------
-- Index for foreign key DefaultEncryptionKeyID in table ActivitySyncProviderType
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_ActivitySyncProviderType_DefaultEncryptionKeyID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[ActivitySyncProviderType]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[ActivitySyncProviderType]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'DefaultEncryptionKeyID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_ActivitySyncProviderType_DefaultEncryptionKeyID ON [${flyway:defaultSchema}].[ActivitySyncProviderType] ([DefaultEncryptionKeyID]);

-- Index for foreign key DefaultStorageProviderID in table ActivitySyncProviderType
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_ActivitySyncProviderType_DefaultStorageProviderID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[ActivitySyncProviderType]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[ActivitySyncProviderType]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'DefaultStorageProviderID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_ActivitySyncProviderType_DefaultStorageProviderID ON [${flyway:defaultSchema}].[ActivitySyncProviderType] ([DefaultStorageProviderID]);

/* Base View SQL for MJ_BizApps_Common: Activity Sync Provider Types */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Sync Provider Types
-- Item: vwActivitySyncProviderTypes
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: Activity Sync Provider Types
-----               SCHEMA:      ${flyway:defaultSchema}
-----               BASE TABLE:  ActivitySyncProviderType
-----               PRIMARY KEY: ID
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[vwActivitySyncProviderTypes]', 'V') IS NOT NULL
    DROP VIEW [${flyway:defaultSchema}].[vwActivitySyncProviderTypes];
GO

CREATE VIEW [${flyway:defaultSchema}].[vwActivitySyncProviderTypes]
AS
SELECT
    a.*,
    MJEncryptionKey_DefaultEncryptionKeyID.[Name] AS [DefaultEncryptionKey],
    MJFileStorageProvider_DefaultStorageProviderID.[Name] AS [DefaultStorageProvider]
FROM
    [${flyway:defaultSchema}].[ActivitySyncProviderType] AS a
LEFT OUTER JOIN
    [${mjSchema}].[EncryptionKey] AS MJEncryptionKey_DefaultEncryptionKeyID
  ON
    [a].[DefaultEncryptionKeyID] = MJEncryptionKey_DefaultEncryptionKeyID.[ID]
LEFT OUTER JOIN
    [${mjSchema}].[FileStorageProvider] AS MJFileStorageProvider_DefaultStorageProviderID
  ON
    [a].[DefaultStorageProviderID] = MJFileStorageProvider_DefaultStorageProviderID.[ID]
GO
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivitySyncProviderTypes] FROM [cdp_Developer]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivitySyncProviderTypes] FROM [cdp_Integration]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivitySyncProviderTypes] FROM [cdp_UI]
GRANT SELECT ON [${flyway:defaultSchema}].[vwActivitySyncProviderTypes] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* Base View Permissions SQL for MJ_BizApps_Common: Activity Sync Provider Types */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Sync Provider Types
-- Item: Permissions for vwActivitySyncProviderTypes
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivitySyncProviderTypes] FROM [cdp_Developer]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivitySyncProviderTypes] FROM [cdp_Integration]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivitySyncProviderTypes] FROM [cdp_UI]
GRANT SELECT ON [${flyway:defaultSchema}].[vwActivitySyncProviderTypes] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* spCreate SQL for MJ_BizApps_Common: Activity Sync Provider Types */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Sync Provider Types
-- Item: spCreateActivitySyncProviderType
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- CREATE PROCEDURE FOR ActivitySyncProviderType
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spCreateActivitySyncProviderType]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spCreateActivitySyncProviderType];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spCreateActivitySyncProviderType]
    @ID uniqueidentifier = NULL,
    @Code nvarchar(60),
    @Name nvarchar(100),
    @Description_Clear bit = 0,
    @Description nvarchar(MAX) = NULL,
    @DriverClass_Clear bit = 0,
    @DriverClass nvarchar(200) = NULL,
    @IconClass_Clear bit = 0,
    @IconClass nvarchar(100) = NULL,
    @SupportedKinds_Clear bit = 0,
    @SupportedKinds nvarchar(MAX) = NULL,
    @DefaultQualificationPolicy nvarchar(20) = NULL,
    @DefaultSkippedContentPolicy nvarchar(20) = NULL,
    @DefaultEncryptionKeyID_Clear bit = 0,
    @DefaultEncryptionKeyID uniqueidentifier = NULL,
    @DefaultStorageProviderID_Clear bit = 0,
    @DefaultStorageProviderID uniqueidentifier = NULL,
    @DefaultMaxAttachmentBytes_Clear bit = 0,
    @DefaultMaxAttachmentBytes bigint = NULL,
    @Sequence int = NULL,
    @IsSystem bit = NULL,
    @IsActive bit = NULL,
    @CalendarDriverClass_Clear bit = 0,
    @CalendarDriverClass nvarchar(200) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @InsertedRow TABLE ([ID] UNIQUEIDENTIFIER)

    IF @ID IS NOT NULL
    BEGIN
        -- User provided a value, use it
        INSERT INTO [${flyway:defaultSchema}].[ActivitySyncProviderType]
            (
                [ID],
                [Code],
                [Name],
                [Description],
                [DriverClass],
                [IconClass],
                [SupportedKinds],
                [DefaultQualificationPolicy],
                [DefaultSkippedContentPolicy],
                [DefaultEncryptionKeyID],
                [DefaultStorageProviderID],
                [DefaultMaxAttachmentBytes],
                [Sequence],
                [IsSystem],
                [IsActive],
                [CalendarDriverClass]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @ID,
                @Code,
                @Name,
                CASE WHEN @Description_Clear = 1 THEN NULL ELSE ISNULL(@Description, NULL) END,
                CASE WHEN @DriverClass_Clear = 1 THEN NULL ELSE ISNULL(@DriverClass, NULL) END,
                CASE WHEN @IconClass_Clear = 1 THEN NULL ELSE ISNULL(@IconClass, NULL) END,
                CASE WHEN @SupportedKinds_Clear = 1 THEN NULL ELSE ISNULL(@SupportedKinds, NULL) END,
                ISNULL(@DefaultQualificationPolicy, 'Exclude'),
                ISNULL(@DefaultSkippedContentPolicy, 'None'),
                CASE WHEN @DefaultEncryptionKeyID_Clear = 1 THEN NULL ELSE ISNULL(@DefaultEncryptionKeyID, NULL) END,
                CASE WHEN @DefaultStorageProviderID_Clear = 1 THEN NULL ELSE ISNULL(@DefaultStorageProviderID, NULL) END,
                CASE WHEN @DefaultMaxAttachmentBytes_Clear = 1 THEN NULL ELSE ISNULL(@DefaultMaxAttachmentBytes, NULL) END,
                ISNULL(@Sequence, 0),
                ISNULL(@IsSystem, 0),
                ISNULL(@IsActive, 1),
                CASE WHEN @CalendarDriverClass_Clear = 1 THEN NULL ELSE ISNULL(@CalendarDriverClass, NULL) END
            )
    END
    ELSE
    BEGIN
        -- No value provided, let database use its default (e.g., NEWSEQUENTIALID())
        INSERT INTO [${flyway:defaultSchema}].[ActivitySyncProviderType]
            (
                [Code],
                [Name],
                [Description],
                [DriverClass],
                [IconClass],
                [SupportedKinds],
                [DefaultQualificationPolicy],
                [DefaultSkippedContentPolicy],
                [DefaultEncryptionKeyID],
                [DefaultStorageProviderID],
                [DefaultMaxAttachmentBytes],
                [Sequence],
                [IsSystem],
                [IsActive],
                [CalendarDriverClass]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @Code,
                @Name,
                CASE WHEN @Description_Clear = 1 THEN NULL ELSE ISNULL(@Description, NULL) END,
                CASE WHEN @DriverClass_Clear = 1 THEN NULL ELSE ISNULL(@DriverClass, NULL) END,
                CASE WHEN @IconClass_Clear = 1 THEN NULL ELSE ISNULL(@IconClass, NULL) END,
                CASE WHEN @SupportedKinds_Clear = 1 THEN NULL ELSE ISNULL(@SupportedKinds, NULL) END,
                ISNULL(@DefaultQualificationPolicy, 'Exclude'),
                ISNULL(@DefaultSkippedContentPolicy, 'None'),
                CASE WHEN @DefaultEncryptionKeyID_Clear = 1 THEN NULL ELSE ISNULL(@DefaultEncryptionKeyID, NULL) END,
                CASE WHEN @DefaultStorageProviderID_Clear = 1 THEN NULL ELSE ISNULL(@DefaultStorageProviderID, NULL) END,
                CASE WHEN @DefaultMaxAttachmentBytes_Clear = 1 THEN NULL ELSE ISNULL(@DefaultMaxAttachmentBytes, NULL) END,
                ISNULL(@Sequence, 0),
                ISNULL(@IsSystem, 0),
                ISNULL(@IsActive, 1),
                CASE WHEN @CalendarDriverClass_Clear = 1 THEN NULL ELSE ISNULL(@CalendarDriverClass, NULL) END
            )
    END
    -- return the new record from the base view, which might have some calculated fields
    DECLARE @__mj_InsertedID UNIQUEIDENTIFIER = (SELECT TOP (1) [ID] FROM @InsertedRow);
    SELECT * FROM [${flyway:defaultSchema}].[vwActivitySyncProviderTypes] WHERE [ID] = @__mj_InsertedID
END
GO
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncProviderType] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncProviderType] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncProviderType] TO [cdp_Developer], [cdp_Integration];

/* spCreate Permissions for MJ_BizApps_Common: Activity Sync Provider Types */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncProviderType] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncProviderType] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncProviderType] TO [cdp_Developer], [cdp_Integration];

/* spUpdate SQL for MJ_BizApps_Common: Activity Sync Provider Types */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Sync Provider Types
-- Item: spUpdateActivitySyncProviderType
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- UPDATE PROCEDURE FOR ActivitySyncProviderType
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spUpdateActivitySyncProviderType]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spUpdateActivitySyncProviderType];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spUpdateActivitySyncProviderType]
    @ID uniqueidentifier,
    @Code nvarchar(60) = NULL,
    @Name nvarchar(100) = NULL,
    @Description_Clear bit = 0,
    @Description nvarchar(MAX) = NULL,
    @DriverClass_Clear bit = 0,
    @DriverClass nvarchar(200) = NULL,
    @IconClass_Clear bit = 0,
    @IconClass nvarchar(100) = NULL,
    @SupportedKinds_Clear bit = 0,
    @SupportedKinds nvarchar(MAX) = NULL,
    @DefaultQualificationPolicy nvarchar(20) = NULL,
    @DefaultSkippedContentPolicy nvarchar(20) = NULL,
    @DefaultEncryptionKeyID_Clear bit = 0,
    @DefaultEncryptionKeyID uniqueidentifier = NULL,
    @DefaultStorageProviderID_Clear bit = 0,
    @DefaultStorageProviderID uniqueidentifier = NULL,
    @DefaultMaxAttachmentBytes_Clear bit = 0,
    @DefaultMaxAttachmentBytes bigint = NULL,
    @Sequence int = NULL,
    @IsSystem bit = NULL,
    @IsActive bit = NULL,
    @CalendarDriverClass_Clear bit = 0,
    @CalendarDriverClass nvarchar(200) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE
        [${flyway:defaultSchema}].[ActivitySyncProviderType]
    SET
        [Code] = ISNULL(@Code, [Code]),
        [Name] = ISNULL(@Name, [Name]),
        [Description] = CASE WHEN @Description_Clear = 1 THEN NULL ELSE ISNULL(@Description, [Description]) END,
        [DriverClass] = CASE WHEN @DriverClass_Clear = 1 THEN NULL ELSE ISNULL(@DriverClass, [DriverClass]) END,
        [IconClass] = CASE WHEN @IconClass_Clear = 1 THEN NULL ELSE ISNULL(@IconClass, [IconClass]) END,
        [SupportedKinds] = CASE WHEN @SupportedKinds_Clear = 1 THEN NULL ELSE ISNULL(@SupportedKinds, [SupportedKinds]) END,
        [DefaultQualificationPolicy] = ISNULL(@DefaultQualificationPolicy, [DefaultQualificationPolicy]),
        [DefaultSkippedContentPolicy] = ISNULL(@DefaultSkippedContentPolicy, [DefaultSkippedContentPolicy]),
        [DefaultEncryptionKeyID] = CASE WHEN @DefaultEncryptionKeyID_Clear = 1 THEN NULL ELSE ISNULL(@DefaultEncryptionKeyID, [DefaultEncryptionKeyID]) END,
        [DefaultStorageProviderID] = CASE WHEN @DefaultStorageProviderID_Clear = 1 THEN NULL ELSE ISNULL(@DefaultStorageProviderID, [DefaultStorageProviderID]) END,
        [DefaultMaxAttachmentBytes] = CASE WHEN @DefaultMaxAttachmentBytes_Clear = 1 THEN NULL ELSE ISNULL(@DefaultMaxAttachmentBytes, [DefaultMaxAttachmentBytes]) END,
        [Sequence] = ISNULL(@Sequence, [Sequence]),
        [IsSystem] = ISNULL(@IsSystem, [IsSystem]),
        [IsActive] = ISNULL(@IsActive, [IsActive]),
        [CalendarDriverClass] = CASE WHEN @CalendarDriverClass_Clear = 1 THEN NULL ELSE ISNULL(@CalendarDriverClass, [CalendarDriverClass]) END,
        [__mj_UpdatedAt] = GETUTCDATE()
    WHERE
        [ID] = @ID

    -- Check if the update was successful
    IF @@ROWCOUNT = 0
        -- Nothing was updated, return no rows, but column structure from base view intact, semantically correct this way.
        SELECT TOP 0 * FROM [${flyway:defaultSchema}].[vwActivitySyncProviderTypes] WHERE 1=0
    ELSE
        -- Return the updated record so the caller can see the updated values and any calculated fields
        SELECT
                                        *
                                    FROM
                                        [${flyway:defaultSchema}].[vwActivitySyncProviderTypes]
                                    WHERE
                                        [ID] = @ID
                                    
END
GO

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivitySyncProviderType] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivitySyncProviderType] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivitySyncProviderType] TO [cdp_Developer], [cdp_Integration]
GO

------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the ActivitySyncProviderType table
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[trgUpdateActivitySyncProviderType]', 'TR') IS NOT NULL
    DROP TRIGGER [${flyway:defaultSchema}].[trgUpdateActivitySyncProviderType];
GO
CREATE TRIGGER [${flyway:defaultSchema}].trgUpdateActivitySyncProviderType
ON [${flyway:defaultSchema}].[ActivitySyncProviderType]
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE([__mj_UpdatedAt])
    BEGIN
        UPDATE
            [${flyway:defaultSchema}].[ActivitySyncProviderType]
        SET
            __mj_UpdatedAt = GETUTCDATE()
        FROM
            [${flyway:defaultSchema}].[ActivitySyncProviderType] AS _organicTable
        INNER JOIN
            INSERTED AS I ON
            _organicTable.[ID] = I.[ID];
    END
END;
GO

/* spUpdate Permissions for MJ_BizApps_Common: Activity Sync Provider Types */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivitySyncProviderType] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivitySyncProviderType] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivitySyncProviderType] TO [cdp_Developer], [cdp_Integration];

/* spDelete SQL for MJ_BizApps_Common: Activity Sync Provider Types */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Sync Provider Types
-- Item: spDeleteActivitySyncProviderType
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- DELETE PROCEDURE FOR ActivitySyncProviderType
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spDeleteActivitySyncProviderType]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spDeleteActivitySyncProviderType];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spDeleteActivitySyncProviderType]
    @ID uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;

    DELETE FROM
        [${flyway:defaultSchema}].[ActivitySyncProviderType]
    WHERE
        [ID] = @ID


    -- Check if the delete was successful
    IF @@ROWCOUNT = 0
        SELECT NULL AS [ID] -- Return NULL for all primary key fields to indicate no record was deleted
    ELSE
        SELECT @ID AS [ID] -- Return the primary key values to indicate we successfully deleted the record
END
GO
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivitySyncProviderType] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivitySyncProviderType] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivitySyncProviderType] TO [cdp_Developer], [cdp_Integration];

/* spDelete Permissions for MJ_BizApps_Common: Activity Sync Provider Types */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivitySyncProviderType] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivitySyncProviderType] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivitySyncProviderType] TO [cdp_Developer], [cdp_Integration];

/* spCreate SQL for MJ_BizApps_Common: Activity Sync Rule Sets */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Sync Rule Sets
-- Item: spCreateActivitySyncRuleSet
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- CREATE PROCEDURE FOR ActivitySyncRuleSet
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spCreateActivitySyncRuleSet]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spCreateActivitySyncRuleSet];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spCreateActivitySyncRuleSet]
    @ID uniqueidentifier = NULL,
    @Name nvarchar(200),
    @Description_Clear bit = 0,
    @Description nvarchar(MAX) = NULL,
    @ActivitySyncProviderTypeID_Clear bit = 0,
    @ActivitySyncProviderTypeID uniqueidentifier = NULL,
    @InternalDomains_Clear bit = 0,
    @InternalDomains nvarchar(MAX) = NULL,
    @Sequence int = NULL,
    @IsEnabled bit = NULL,
    @IsSystem bit = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @InsertedRow TABLE ([ID] UNIQUEIDENTIFIER)

    IF @ID IS NOT NULL
    BEGIN
        -- User provided a value, use it
        INSERT INTO [${flyway:defaultSchema}].[ActivitySyncRuleSet]
            (
                [ID],
                [Name],
                [Description],
                [ActivitySyncProviderTypeID],
                [InternalDomains],
                [Sequence],
                [IsEnabled],
                [IsSystem]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @ID,
                @Name,
                CASE WHEN @Description_Clear = 1 THEN NULL ELSE ISNULL(@Description, NULL) END,
                CASE WHEN @ActivitySyncProviderTypeID_Clear = 1 THEN NULL ELSE ISNULL(@ActivitySyncProviderTypeID, NULL) END,
                CASE WHEN @InternalDomains_Clear = 1 THEN NULL ELSE ISNULL(@InternalDomains, NULL) END,
                ISNULL(@Sequence, 0),
                ISNULL(@IsEnabled, 1),
                ISNULL(@IsSystem, 0)
            )
    END
    ELSE
    BEGIN
        -- No value provided, let database use its default (e.g., NEWSEQUENTIALID())
        INSERT INTO [${flyway:defaultSchema}].[ActivitySyncRuleSet]
            (
                [Name],
                [Description],
                [ActivitySyncProviderTypeID],
                [InternalDomains],
                [Sequence],
                [IsEnabled],
                [IsSystem]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @Name,
                CASE WHEN @Description_Clear = 1 THEN NULL ELSE ISNULL(@Description, NULL) END,
                CASE WHEN @ActivitySyncProviderTypeID_Clear = 1 THEN NULL ELSE ISNULL(@ActivitySyncProviderTypeID, NULL) END,
                CASE WHEN @InternalDomains_Clear = 1 THEN NULL ELSE ISNULL(@InternalDomains, NULL) END,
                ISNULL(@Sequence, 0),
                ISNULL(@IsEnabled, 1),
                ISNULL(@IsSystem, 0)
            )
    END
    -- return the new record from the base view, which might have some calculated fields
    DECLARE @__mj_InsertedID UNIQUEIDENTIFIER = (SELECT TOP (1) [ID] FROM @InsertedRow);
    SELECT * FROM [${flyway:defaultSchema}].[vwActivitySyncRuleSets] WHERE [ID] = @__mj_InsertedID
END
GO
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncRuleSet] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncRuleSet] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncRuleSet] TO [cdp_Developer], [cdp_Integration];

/* spCreate Permissions for MJ_BizApps_Common: Activity Sync Rule Sets */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncRuleSet] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncRuleSet] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncRuleSet] TO [cdp_Developer], [cdp_Integration];

/* Index for Foreign Keys for ActivitySyncRule */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Sync Rules
-- Item: Index for Foreign Keys
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------
-- Index for foreign key ActivitySyncConnectionID in table ActivitySyncRule
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_ActivitySyncRule_ActivitySyncConnectionID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[ActivitySyncRule]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[ActivitySyncRule]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'ActivitySyncConnectionID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_ActivitySyncRule_ActivitySyncConnectionID ON [${flyway:defaultSchema}].[ActivitySyncRule] ([ActivitySyncConnectionID]);

-- Index for foreign key ActivityTypeID in table ActivitySyncRule
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_ActivitySyncRule_ActivityTypeID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[ActivitySyncRule]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[ActivitySyncRule]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'ActivityTypeID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_ActivitySyncRule_ActivityTypeID ON [${flyway:defaultSchema}].[ActivitySyncRule] ([ActivityTypeID]);

-- Index for foreign key ActivitySyncRuleSetID in table ActivitySyncRule
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_ActivitySyncRule_ActivitySyncRuleSetID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[ActivitySyncRule]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[ActivitySyncRule]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'ActivitySyncRuleSetID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_ActivitySyncRule_ActivitySyncRuleSetID ON [${flyway:defaultSchema}].[ActivitySyncRule] ([ActivitySyncRuleSetID]);

/* Base View SQL for MJ_BizApps_Common: Activity Sync Rules */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Sync Rules
-- Item: vwActivitySyncRules
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: Activity Sync Rules
-----               SCHEMA:      ${flyway:defaultSchema}
-----               BASE TABLE:  ActivitySyncRule
-----               PRIMARY KEY: ID
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[vwActivitySyncRules]', 'V') IS NOT NULL
    DROP VIEW [${flyway:defaultSchema}].[vwActivitySyncRules];
GO

CREATE VIEW [${flyway:defaultSchema}].[vwActivitySyncRules]
AS
SELECT
    a.*,
    mjBizAppsCommonActivitySyncConnection_ActivitySyncConnectionID.[Name] AS [ActivitySyncConnection],
    mjBizAppsCommonActivityType_ActivityTypeID.[Name] AS [ActivityType],
    mjBizAppsCommonActivitySyncRuleSet_ActivitySyncRuleSetID.[Name] AS [ActivitySyncRuleSet]
FROM
    [${flyway:defaultSchema}].[ActivitySyncRule] AS a
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[ActivitySyncConnection] AS mjBizAppsCommonActivitySyncConnection_ActivitySyncConnectionID
  ON
    [a].[ActivitySyncConnectionID] = mjBizAppsCommonActivitySyncConnection_ActivitySyncConnectionID.[ID]
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[ActivityType] AS mjBizAppsCommonActivityType_ActivityTypeID
  ON
    [a].[ActivityTypeID] = mjBizAppsCommonActivityType_ActivityTypeID.[ID]
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[ActivitySyncRuleSet] AS mjBizAppsCommonActivitySyncRuleSet_ActivitySyncRuleSetID
  ON
    [a].[ActivitySyncRuleSetID] = mjBizAppsCommonActivitySyncRuleSet_ActivitySyncRuleSetID.[ID]
GO
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivitySyncRules] FROM [cdp_Developer]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivitySyncRules] FROM [cdp_Integration]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivitySyncRules] FROM [cdp_UI]
GRANT SELECT ON [${flyway:defaultSchema}].[vwActivitySyncRules] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* Base View Permissions SQL for MJ_BizApps_Common: Activity Sync Rules */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Sync Rules
-- Item: Permissions for vwActivitySyncRules
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivitySyncRules] FROM [cdp_Developer]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivitySyncRules] FROM [cdp_Integration]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivitySyncRules] FROM [cdp_UI]
GRANT SELECT ON [${flyway:defaultSchema}].[vwActivitySyncRules] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* spCreate SQL for MJ_BizApps_Common: Activity Sync Rules */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Sync Rules
-- Item: spCreateActivitySyncRule
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- CREATE PROCEDURE FOR ActivitySyncRule
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spCreateActivitySyncRule]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spCreateActivitySyncRule];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spCreateActivitySyncRule]
    @ID uniqueidentifier = NULL,
    @ActivitySyncConnectionID_Clear bit = 0,
    @ActivitySyncConnectionID uniqueidentifier = NULL,
    @Name nvarchar(200),
    @IsEnabled bit = NULL,
    @Sequence int = NULL,
    @Action nvarchar(20) = NULL,
    @ActivityTypeID_Clear bit = 0,
    @ActivityTypeID uniqueidentifier = NULL,
    @Direction_Clear bit = 0,
    @Direction nvarchar(20) = NULL,
    @DateFrom_Clear bit = 0,
    @DateFrom datetimeoffset = NULL,
    @DateTo_Clear bit = 0,
    @DateTo datetimeoffset = NULL,
    @IncludeAttachments bit = NULL,
    @Filter_Clear bit = 0,
    @Filter nvarchar(MAX) = NULL,
    @ActivitySyncRuleSetID_Clear bit = 0,
    @ActivitySyncRuleSetID uniqueidentifier = NULL,
    @ParticipantScope_Clear bit = 0,
    @ParticipantScope nvarchar(30) = NULL,
    @MaxAttachmentBytes_Clear bit = 0,
    @MaxAttachmentBytes bigint = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @InsertedRow TABLE ([ID] UNIQUEIDENTIFIER)

    IF @ID IS NOT NULL
    BEGIN
        -- User provided a value, use it
        INSERT INTO [${flyway:defaultSchema}].[ActivitySyncRule]
            (
                [ID],
                [ActivitySyncConnectionID],
                [Name],
                [IsEnabled],
                [Sequence],
                [Action],
                [ActivityTypeID],
                [Direction],
                [DateFrom],
                [DateTo],
                [IncludeAttachments],
                [Filter],
                [ActivitySyncRuleSetID],
                [ParticipantScope],
                [MaxAttachmentBytes]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @ID,
                CASE WHEN @ActivitySyncConnectionID_Clear = 1 THEN NULL ELSE ISNULL(@ActivitySyncConnectionID, NULL) END,
                @Name,
                ISNULL(@IsEnabled, 1),
                ISNULL(@Sequence, 0),
                ISNULL(@Action, 'Include'),
                CASE WHEN @ActivityTypeID_Clear = 1 THEN NULL ELSE ISNULL(@ActivityTypeID, NULL) END,
                CASE WHEN @Direction_Clear = 1 THEN NULL ELSE ISNULL(@Direction, NULL) END,
                CASE WHEN @DateFrom_Clear = 1 THEN NULL ELSE ISNULL(@DateFrom, NULL) END,
                CASE WHEN @DateTo_Clear = 1 THEN NULL ELSE ISNULL(@DateTo, NULL) END,
                ISNULL(@IncludeAttachments, 0),
                CASE WHEN @Filter_Clear = 1 THEN NULL ELSE ISNULL(@Filter, NULL) END,
                CASE WHEN @ActivitySyncRuleSetID_Clear = 1 THEN NULL ELSE ISNULL(@ActivitySyncRuleSetID, NULL) END,
                CASE WHEN @ParticipantScope_Clear = 1 THEN NULL ELSE ISNULL(@ParticipantScope, NULL) END,
                CASE WHEN @MaxAttachmentBytes_Clear = 1 THEN NULL ELSE ISNULL(@MaxAttachmentBytes, NULL) END
            )
    END
    ELSE
    BEGIN
        -- No value provided, let database use its default (e.g., NEWSEQUENTIALID())
        INSERT INTO [${flyway:defaultSchema}].[ActivitySyncRule]
            (
                [ActivitySyncConnectionID],
                [Name],
                [IsEnabled],
                [Sequence],
                [Action],
                [ActivityTypeID],
                [Direction],
                [DateFrom],
                [DateTo],
                [IncludeAttachments],
                [Filter],
                [ActivitySyncRuleSetID],
                [ParticipantScope],
                [MaxAttachmentBytes]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                CASE WHEN @ActivitySyncConnectionID_Clear = 1 THEN NULL ELSE ISNULL(@ActivitySyncConnectionID, NULL) END,
                @Name,
                ISNULL(@IsEnabled, 1),
                ISNULL(@Sequence, 0),
                ISNULL(@Action, 'Include'),
                CASE WHEN @ActivityTypeID_Clear = 1 THEN NULL ELSE ISNULL(@ActivityTypeID, NULL) END,
                CASE WHEN @Direction_Clear = 1 THEN NULL ELSE ISNULL(@Direction, NULL) END,
                CASE WHEN @DateFrom_Clear = 1 THEN NULL ELSE ISNULL(@DateFrom, NULL) END,
                CASE WHEN @DateTo_Clear = 1 THEN NULL ELSE ISNULL(@DateTo, NULL) END,
                ISNULL(@IncludeAttachments, 0),
                CASE WHEN @Filter_Clear = 1 THEN NULL ELSE ISNULL(@Filter, NULL) END,
                CASE WHEN @ActivitySyncRuleSetID_Clear = 1 THEN NULL ELSE ISNULL(@ActivitySyncRuleSetID, NULL) END,
                CASE WHEN @ParticipantScope_Clear = 1 THEN NULL ELSE ISNULL(@ParticipantScope, NULL) END,
                CASE WHEN @MaxAttachmentBytes_Clear = 1 THEN NULL ELSE ISNULL(@MaxAttachmentBytes, NULL) END
            )
    END
    -- return the new record from the base view, which might have some calculated fields
    DECLARE @__mj_InsertedID UNIQUEIDENTIFIER = (SELECT TOP (1) [ID] FROM @InsertedRow);
    SELECT * FROM [${flyway:defaultSchema}].[vwActivitySyncRules] WHERE [ID] = @__mj_InsertedID
END
GO
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncRule] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncRule] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncRule] TO [cdp_Developer], [cdp_Integration];

/* spCreate Permissions for MJ_BizApps_Common: Activity Sync Rules */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncRule] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncRule] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncRule] TO [cdp_Developer], [cdp_Integration];

/* spUpdate SQL for MJ_BizApps_Common: Activity Sync Rules */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Sync Rules
-- Item: spUpdateActivitySyncRule
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- UPDATE PROCEDURE FOR ActivitySyncRule
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spUpdateActivitySyncRule]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spUpdateActivitySyncRule];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spUpdateActivitySyncRule]
    @ID uniqueidentifier,
    @ActivitySyncConnectionID_Clear bit = 0,
    @ActivitySyncConnectionID uniqueidentifier = NULL,
    @Name nvarchar(200) = NULL,
    @IsEnabled bit = NULL,
    @Sequence int = NULL,
    @Action nvarchar(20) = NULL,
    @ActivityTypeID_Clear bit = 0,
    @ActivityTypeID uniqueidentifier = NULL,
    @Direction_Clear bit = 0,
    @Direction nvarchar(20) = NULL,
    @DateFrom_Clear bit = 0,
    @DateFrom datetimeoffset = NULL,
    @DateTo_Clear bit = 0,
    @DateTo datetimeoffset = NULL,
    @IncludeAttachments bit = NULL,
    @Filter_Clear bit = 0,
    @Filter nvarchar(MAX) = NULL,
    @ActivitySyncRuleSetID_Clear bit = 0,
    @ActivitySyncRuleSetID uniqueidentifier = NULL,
    @ParticipantScope_Clear bit = 0,
    @ParticipantScope nvarchar(30) = NULL,
    @MaxAttachmentBytes_Clear bit = 0,
    @MaxAttachmentBytes bigint = NULL
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE
        [${flyway:defaultSchema}].[ActivitySyncRule]
    SET
        [ActivitySyncConnectionID] = CASE WHEN @ActivitySyncConnectionID_Clear = 1 THEN NULL ELSE ISNULL(@ActivitySyncConnectionID, [ActivitySyncConnectionID]) END,
        [Name] = ISNULL(@Name, [Name]),
        [IsEnabled] = ISNULL(@IsEnabled, [IsEnabled]),
        [Sequence] = ISNULL(@Sequence, [Sequence]),
        [Action] = ISNULL(@Action, [Action]),
        [ActivityTypeID] = CASE WHEN @ActivityTypeID_Clear = 1 THEN NULL ELSE ISNULL(@ActivityTypeID, [ActivityTypeID]) END,
        [Direction] = CASE WHEN @Direction_Clear = 1 THEN NULL ELSE ISNULL(@Direction, [Direction]) END,
        [DateFrom] = CASE WHEN @DateFrom_Clear = 1 THEN NULL ELSE ISNULL(@DateFrom, [DateFrom]) END,
        [DateTo] = CASE WHEN @DateTo_Clear = 1 THEN NULL ELSE ISNULL(@DateTo, [DateTo]) END,
        [IncludeAttachments] = ISNULL(@IncludeAttachments, [IncludeAttachments]),
        [Filter] = CASE WHEN @Filter_Clear = 1 THEN NULL ELSE ISNULL(@Filter, [Filter]) END,
        [ActivitySyncRuleSetID] = CASE WHEN @ActivitySyncRuleSetID_Clear = 1 THEN NULL ELSE ISNULL(@ActivitySyncRuleSetID, [ActivitySyncRuleSetID]) END,
        [ParticipantScope] = CASE WHEN @ParticipantScope_Clear = 1 THEN NULL ELSE ISNULL(@ParticipantScope, [ParticipantScope]) END,
        [MaxAttachmentBytes] = CASE WHEN @MaxAttachmentBytes_Clear = 1 THEN NULL ELSE ISNULL(@MaxAttachmentBytes, [MaxAttachmentBytes]) END,
        [__mj_UpdatedAt] = GETUTCDATE()
    WHERE
        [ID] = @ID

    -- Check if the update was successful
    IF @@ROWCOUNT = 0
        -- Nothing was updated, return no rows, but column structure from base view intact, semantically correct this way.
        SELECT TOP 0 * FROM [${flyway:defaultSchema}].[vwActivitySyncRules] WHERE 1=0
    ELSE
        -- Return the updated record so the caller can see the updated values and any calculated fields
        SELECT
                                        *
                                    FROM
                                        [${flyway:defaultSchema}].[vwActivitySyncRules]
                                    WHERE
                                        [ID] = @ID
                                    
END
GO

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivitySyncRule] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivitySyncRule] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivitySyncRule] TO [cdp_Developer], [cdp_Integration]
GO

------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the ActivitySyncRule table
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[trgUpdateActivitySyncRule]', 'TR') IS NOT NULL
    DROP TRIGGER [${flyway:defaultSchema}].[trgUpdateActivitySyncRule];
GO
CREATE TRIGGER [${flyway:defaultSchema}].trgUpdateActivitySyncRule
ON [${flyway:defaultSchema}].[ActivitySyncRule]
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE([__mj_UpdatedAt])
    BEGIN
        UPDATE
            [${flyway:defaultSchema}].[ActivitySyncRule]
        SET
            __mj_UpdatedAt = GETUTCDATE()
        FROM
            [${flyway:defaultSchema}].[ActivitySyncRule] AS _organicTable
        INNER JOIN
            INSERTED AS I ON
            _organicTable.[ID] = I.[ID];
    END
END;
GO

/* spUpdate Permissions for MJ_BizApps_Common: Activity Sync Rules */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivitySyncRule] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivitySyncRule] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivitySyncRule] TO [cdp_Developer], [cdp_Integration];

/* spDelete SQL for MJ_BizApps_Common: Activity Sync Rules */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Sync Rules
-- Item: spDeleteActivitySyncRule
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- DELETE PROCEDURE FOR ActivitySyncRule
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spDeleteActivitySyncRule]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spDeleteActivitySyncRule];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spDeleteActivitySyncRule]
    @ID uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;

    DELETE FROM
        [${flyway:defaultSchema}].[ActivitySyncRule]
    WHERE
        [ID] = @ID


    -- Check if the delete was successful
    IF @@ROWCOUNT = 0
        SELECT NULL AS [ID] -- Return NULL for all primary key fields to indicate no record was deleted
    ELSE
        SELECT @ID AS [ID] -- Return the primary key values to indicate we successfully deleted the record
END
GO
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivitySyncRule] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivitySyncRule] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivitySyncRule] TO [cdp_Developer], [cdp_Integration];

/* spDelete Permissions for MJ_BizApps_Common: Activity Sync Rules */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivitySyncRule] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivitySyncRule] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivitySyncRule] TO [cdp_Developer], [cdp_Integration];

/* Index for Foreign Keys for ActivitySyncRunDetail */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Sync Run Details
-- Item: Index for Foreign Keys
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------
-- Index for foreign key ActivitySyncRunID in table ActivitySyncRunDetail
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_ActivitySyncRunDetail_ActivitySyncRunID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[ActivitySyncRunDetail]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[ActivitySyncRunDetail]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'ActivitySyncRunID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_ActivitySyncRunDetail_ActivitySyncRunID ON [${flyway:defaultSchema}].[ActivitySyncRunDetail] ([ActivitySyncRunID]);

-- Index for foreign key ActivitySyncRuleID in table ActivitySyncRunDetail
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_ActivitySyncRunDetail_ActivitySyncRuleID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[ActivitySyncRunDetail]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[ActivitySyncRunDetail]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'ActivitySyncRuleID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_ActivitySyncRunDetail_ActivitySyncRuleID ON [${flyway:defaultSchema}].[ActivitySyncRunDetail] ([ActivitySyncRuleID]);

-- Index for foreign key ActivitySyncExclusionID in table ActivitySyncRunDetail
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_ActivitySyncRunDetail_ActivitySyncExclusionID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[ActivitySyncRunDetail]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[ActivitySyncRunDetail]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'ActivitySyncExclusionID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_ActivitySyncRunDetail_ActivitySyncExclusionID ON [${flyway:defaultSchema}].[ActivitySyncRunDetail] ([ActivitySyncExclusionID]);

-- Index for foreign key ActivityID in table ActivitySyncRunDetail
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_ActivitySyncRunDetail_ActivityID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[ActivitySyncRunDetail]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[ActivitySyncRunDetail]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'ActivityID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_ActivitySyncRunDetail_ActivityID ON [${flyway:defaultSchema}].[ActivitySyncRunDetail] ([ActivityID]);

-- Index for foreign key EncryptionKeyID in table ActivitySyncRunDetail
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_ActivitySyncRunDetail_EncryptionKeyID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[ActivitySyncRunDetail]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[ActivitySyncRunDetail]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'EncryptionKeyID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_ActivitySyncRunDetail_EncryptionKeyID ON [${flyway:defaultSchema}].[ActivitySyncRunDetail] ([EncryptionKeyID]);

/* Base View SQL for MJ_BizApps_Common: Activity Sync Run Details */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Sync Run Details
-- Item: vwActivitySyncRunDetails
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: Activity Sync Run Details
-----               SCHEMA:      ${flyway:defaultSchema}
-----               BASE TABLE:  ActivitySyncRunDetail
-----               PRIMARY KEY: ID
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[vwActivitySyncRunDetails]', 'V') IS NOT NULL
    DROP VIEW [${flyway:defaultSchema}].[vwActivitySyncRunDetails];
GO

CREATE VIEW [${flyway:defaultSchema}].[vwActivitySyncRunDetails]
AS
SELECT
    a.*,
    mjBizAppsCommonActivitySyncRule_ActivitySyncRuleID.[Name] AS [ActivitySyncRule],
    mjBizAppsCommonActivitySyncExclusion_ActivitySyncExclusionID.[IdentityValue] AS [ActivitySyncExclusion],
    mjBizAppsCommonActivity_ActivityID.[Title] AS [Activity],
    MJEncryptionKey_EncryptionKeyID.[Name] AS [EncryptionKey]
FROM
    [${flyway:defaultSchema}].[ActivitySyncRunDetail] AS a
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[ActivitySyncRule] AS mjBizAppsCommonActivitySyncRule_ActivitySyncRuleID
  ON
    [a].[ActivitySyncRuleID] = mjBizAppsCommonActivitySyncRule_ActivitySyncRuleID.[ID]
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[ActivitySyncExclusion] AS mjBizAppsCommonActivitySyncExclusion_ActivitySyncExclusionID
  ON
    [a].[ActivitySyncExclusionID] = mjBizAppsCommonActivitySyncExclusion_ActivitySyncExclusionID.[ID]
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[Activity] AS mjBizAppsCommonActivity_ActivityID
  ON
    [a].[ActivityID] = mjBizAppsCommonActivity_ActivityID.[ID]
LEFT OUTER JOIN
    [${mjSchema}].[EncryptionKey] AS MJEncryptionKey_EncryptionKeyID
  ON
    [a].[EncryptionKeyID] = MJEncryptionKey_EncryptionKeyID.[ID]
GO
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivitySyncRunDetails] FROM [cdp_Developer]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivitySyncRunDetails] FROM [cdp_Integration]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivitySyncRunDetails] FROM [cdp_UI]
GRANT SELECT ON [${flyway:defaultSchema}].[vwActivitySyncRunDetails] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* Base View Permissions SQL for MJ_BizApps_Common: Activity Sync Run Details */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Sync Run Details
-- Item: Permissions for vwActivitySyncRunDetails
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivitySyncRunDetails] FROM [cdp_Developer]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivitySyncRunDetails] FROM [cdp_Integration]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivitySyncRunDetails] FROM [cdp_UI]
GRANT SELECT ON [${flyway:defaultSchema}].[vwActivitySyncRunDetails] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* spCreate SQL for MJ_BizApps_Common: Activity Sync Run Details */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Sync Run Details
-- Item: spCreateActivitySyncRunDetail
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- CREATE PROCEDURE FOR ActivitySyncRunDetail
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spCreateActivitySyncRunDetail]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spCreateActivitySyncRunDetail];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spCreateActivitySyncRunDetail]
    @ID uniqueidentifier = NULL,
    @ActivitySyncRunID uniqueidentifier,
    @ExternalID nvarchar(400),
    @ExternalThreadID_Clear bit = 0,
    @ExternalThreadID nvarchar(400) = NULL,
    @OccurredAt_Clear bit = 0,
    @OccurredAt datetimeoffset = NULL,
    @Decision nvarchar(20),
    @DecidedByStage_Clear bit = 0,
    @DecidedByStage nvarchar(100) = NULL,
    @ActivitySyncRuleID_Clear bit = 0,
    @ActivitySyncRuleID uniqueidentifier = NULL,
    @ActivitySyncExclusionID_Clear bit = 0,
    @ActivitySyncExclusionID uniqueidentifier = NULL,
    @Reason_Clear bit = 0,
    @Reason nvarchar(MAX) = NULL,
    @Confidence_Clear bit = 0,
    @Confidence decimal(5, 4) = NULL,
    @AIPromptRunID_Clear bit = 0,
    @AIPromptRunID uniqueidentifier = NULL,
    @ActivityID_Clear bit = 0,
    @ActivityID uniqueidentifier = NULL,
    @CapturedContent_Clear bit = 0,
    @CapturedContent nvarchar(MAX) = NULL,
    @EncryptionKeyID_Clear bit = 0,
    @EncryptionKeyID uniqueidentifier = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @InsertedRow TABLE ([ID] UNIQUEIDENTIFIER)

    IF @ID IS NOT NULL
    BEGIN
        -- User provided a value, use it
        INSERT INTO [${flyway:defaultSchema}].[ActivitySyncRunDetail]
            (
                [ID],
                [ActivitySyncRunID],
                [ExternalID],
                [ExternalThreadID],
                [OccurredAt],
                [Decision],
                [DecidedByStage],
                [ActivitySyncRuleID],
                [ActivitySyncExclusionID],
                [Reason],
                [Confidence],
                [AIPromptRunID],
                [ActivityID],
                [CapturedContent],
                [EncryptionKeyID]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @ID,
                @ActivitySyncRunID,
                @ExternalID,
                CASE WHEN @ExternalThreadID_Clear = 1 THEN NULL ELSE ISNULL(@ExternalThreadID, NULL) END,
                CASE WHEN @OccurredAt_Clear = 1 THEN NULL ELSE ISNULL(@OccurredAt, NULL) END,
                @Decision,
                CASE WHEN @DecidedByStage_Clear = 1 THEN NULL ELSE ISNULL(@DecidedByStage, NULL) END,
                CASE WHEN @ActivitySyncRuleID_Clear = 1 THEN NULL ELSE ISNULL(@ActivitySyncRuleID, NULL) END,
                CASE WHEN @ActivitySyncExclusionID_Clear = 1 THEN NULL ELSE ISNULL(@ActivitySyncExclusionID, NULL) END,
                CASE WHEN @Reason_Clear = 1 THEN NULL ELSE ISNULL(@Reason, NULL) END,
                CASE WHEN @Confidence_Clear = 1 THEN NULL ELSE ISNULL(@Confidence, NULL) END,
                CASE WHEN @AIPromptRunID_Clear = 1 THEN NULL ELSE ISNULL(@AIPromptRunID, NULL) END,
                CASE WHEN @ActivityID_Clear = 1 THEN NULL ELSE ISNULL(@ActivityID, NULL) END,
                CASE WHEN @CapturedContent_Clear = 1 THEN NULL ELSE ISNULL(@CapturedContent, NULL) END,
                CASE WHEN @EncryptionKeyID_Clear = 1 THEN NULL ELSE ISNULL(@EncryptionKeyID, NULL) END
            )
    END
    ELSE
    BEGIN
        -- No value provided, let database use its default (e.g., NEWSEQUENTIALID())
        INSERT INTO [${flyway:defaultSchema}].[ActivitySyncRunDetail]
            (
                [ActivitySyncRunID],
                [ExternalID],
                [ExternalThreadID],
                [OccurredAt],
                [Decision],
                [DecidedByStage],
                [ActivitySyncRuleID],
                [ActivitySyncExclusionID],
                [Reason],
                [Confidence],
                [AIPromptRunID],
                [ActivityID],
                [CapturedContent],
                [EncryptionKeyID]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @ActivitySyncRunID,
                @ExternalID,
                CASE WHEN @ExternalThreadID_Clear = 1 THEN NULL ELSE ISNULL(@ExternalThreadID, NULL) END,
                CASE WHEN @OccurredAt_Clear = 1 THEN NULL ELSE ISNULL(@OccurredAt, NULL) END,
                @Decision,
                CASE WHEN @DecidedByStage_Clear = 1 THEN NULL ELSE ISNULL(@DecidedByStage, NULL) END,
                CASE WHEN @ActivitySyncRuleID_Clear = 1 THEN NULL ELSE ISNULL(@ActivitySyncRuleID, NULL) END,
                CASE WHEN @ActivitySyncExclusionID_Clear = 1 THEN NULL ELSE ISNULL(@ActivitySyncExclusionID, NULL) END,
                CASE WHEN @Reason_Clear = 1 THEN NULL ELSE ISNULL(@Reason, NULL) END,
                CASE WHEN @Confidence_Clear = 1 THEN NULL ELSE ISNULL(@Confidence, NULL) END,
                CASE WHEN @AIPromptRunID_Clear = 1 THEN NULL ELSE ISNULL(@AIPromptRunID, NULL) END,
                CASE WHEN @ActivityID_Clear = 1 THEN NULL ELSE ISNULL(@ActivityID, NULL) END,
                CASE WHEN @CapturedContent_Clear = 1 THEN NULL ELSE ISNULL(@CapturedContent, NULL) END,
                CASE WHEN @EncryptionKeyID_Clear = 1 THEN NULL ELSE ISNULL(@EncryptionKeyID, NULL) END
            )
    END
    -- return the new record from the base view, which might have some calculated fields
    DECLARE @__mj_InsertedID UNIQUEIDENTIFIER = (SELECT TOP (1) [ID] FROM @InsertedRow);
    SELECT [ID], [__mj_CreatedAt], [__mj_UpdatedAt] FROM [${flyway:defaultSchema}].[ActivitySyncRunDetail] WHERE [ID] = @__mj_InsertedID
END
GO
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncRunDetail] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncRunDetail] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncRunDetail] TO [cdp_Developer], [cdp_Integration];

/* spCreate Permissions for MJ_BizApps_Common: Activity Sync Run Details */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncRunDetail] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncRunDetail] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncRunDetail] TO [cdp_Developer], [cdp_Integration];

/* spUpdate SQL for MJ_BizApps_Common: Activity Sync Run Details */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Sync Run Details
-- Item: spUpdateActivitySyncRunDetail
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- UPDATE PROCEDURE FOR ActivitySyncRunDetail
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spUpdateActivitySyncRunDetail]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spUpdateActivitySyncRunDetail];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spUpdateActivitySyncRunDetail]
    @ID uniqueidentifier,
    @ActivitySyncRunID uniqueidentifier = NULL,
    @ExternalID nvarchar(400) = NULL,
    @ExternalThreadID_Clear bit = 0,
    @ExternalThreadID nvarchar(400) = NULL,
    @OccurredAt_Clear bit = 0,
    @OccurredAt datetimeoffset = NULL,
    @Decision nvarchar(20) = NULL,
    @DecidedByStage_Clear bit = 0,
    @DecidedByStage nvarchar(100) = NULL,
    @ActivitySyncRuleID_Clear bit = 0,
    @ActivitySyncRuleID uniqueidentifier = NULL,
    @ActivitySyncExclusionID_Clear bit = 0,
    @ActivitySyncExclusionID uniqueidentifier = NULL,
    @Reason_Clear bit = 0,
    @Reason nvarchar(MAX) = NULL,
    @Confidence_Clear bit = 0,
    @Confidence decimal(5, 4) = NULL,
    @AIPromptRunID_Clear bit = 0,
    @AIPromptRunID uniqueidentifier = NULL,
    @ActivityID_Clear bit = 0,
    @ActivityID uniqueidentifier = NULL,
    @CapturedContent_Clear bit = 0,
    @CapturedContent nvarchar(MAX) = NULL,
    @EncryptionKeyID_Clear bit = 0,
    @EncryptionKeyID uniqueidentifier = NULL
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE
        [${flyway:defaultSchema}].[ActivitySyncRunDetail]
    SET
        [ActivitySyncRunID] = ISNULL(@ActivitySyncRunID, [ActivitySyncRunID]),
        [ExternalID] = ISNULL(@ExternalID, [ExternalID]),
        [ExternalThreadID] = CASE WHEN @ExternalThreadID_Clear = 1 THEN NULL ELSE ISNULL(@ExternalThreadID, [ExternalThreadID]) END,
        [OccurredAt] = CASE WHEN @OccurredAt_Clear = 1 THEN NULL ELSE ISNULL(@OccurredAt, [OccurredAt]) END,
        [Decision] = ISNULL(@Decision, [Decision]),
        [DecidedByStage] = CASE WHEN @DecidedByStage_Clear = 1 THEN NULL ELSE ISNULL(@DecidedByStage, [DecidedByStage]) END,
        [ActivitySyncRuleID] = CASE WHEN @ActivitySyncRuleID_Clear = 1 THEN NULL ELSE ISNULL(@ActivitySyncRuleID, [ActivitySyncRuleID]) END,
        [ActivitySyncExclusionID] = CASE WHEN @ActivitySyncExclusionID_Clear = 1 THEN NULL ELSE ISNULL(@ActivitySyncExclusionID, [ActivitySyncExclusionID]) END,
        [Reason] = CASE WHEN @Reason_Clear = 1 THEN NULL ELSE ISNULL(@Reason, [Reason]) END,
        [Confidence] = CASE WHEN @Confidence_Clear = 1 THEN NULL ELSE ISNULL(@Confidence, [Confidence]) END,
        [AIPromptRunID] = CASE WHEN @AIPromptRunID_Clear = 1 THEN NULL ELSE ISNULL(@AIPromptRunID, [AIPromptRunID]) END,
        [ActivityID] = CASE WHEN @ActivityID_Clear = 1 THEN NULL ELSE ISNULL(@ActivityID, [ActivityID]) END,
        [CapturedContent] = CASE WHEN @CapturedContent_Clear = 1 THEN NULL ELSE ISNULL(@CapturedContent, [CapturedContent]) END,
        [EncryptionKeyID] = CASE WHEN @EncryptionKeyID_Clear = 1 THEN NULL ELSE ISNULL(@EncryptionKeyID, [EncryptionKeyID]) END,
        [__mj_UpdatedAt] = GETUTCDATE()
    WHERE
        [ID] = @ID

    -- Check if the update was successful
    IF @@ROWCOUNT = 0
        -- Nothing was updated, return no rows, but column structure from base view intact, semantically correct this way.
        SELECT TOP 0 [ID], [__mj_CreatedAt], [__mj_UpdatedAt] FROM [${flyway:defaultSchema}].[ActivitySyncRunDetail] WHERE 1=0
    ELSE
        -- Return the updated record so the caller can see the updated values and any calculated fields
        SELECT [ID], [__mj_CreatedAt], [__mj_UpdatedAt] FROM [${flyway:defaultSchema}].[ActivitySyncRunDetail] WHERE [ID] = @ID
END
GO

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivitySyncRunDetail] FROM [cdp_Developer]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivitySyncRunDetail] TO [cdp_Developer]
GO

------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the ActivitySyncRunDetail table
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[trgUpdateActivitySyncRunDetail]', 'TR') IS NOT NULL
    DROP TRIGGER [${flyway:defaultSchema}].[trgUpdateActivitySyncRunDetail];
GO
CREATE TRIGGER [${flyway:defaultSchema}].trgUpdateActivitySyncRunDetail
ON [${flyway:defaultSchema}].[ActivitySyncRunDetail]
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE([__mj_UpdatedAt])
    BEGIN
        UPDATE
            [${flyway:defaultSchema}].[ActivitySyncRunDetail]
        SET
            __mj_UpdatedAt = GETUTCDATE()
        FROM
            [${flyway:defaultSchema}].[ActivitySyncRunDetail] AS _organicTable
        INNER JOIN
            INSERTED AS I ON
            _organicTable.[ID] = I.[ID];
    END
END;
GO

/* spUpdate Permissions for MJ_BizApps_Common: Activity Sync Run Details */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivitySyncRunDetail] FROM [cdp_Developer]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivitySyncRunDetail] TO [cdp_Developer];

/* spDelete SQL for MJ_BizApps_Common: Activity Sync Run Details */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Sync Run Details
-- Item: spDeleteActivitySyncRunDetail
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- DELETE PROCEDURE FOR ActivitySyncRunDetail
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spDeleteActivitySyncRunDetail]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spDeleteActivitySyncRunDetail];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spDeleteActivitySyncRunDetail]
    @ID uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;

    DELETE FROM
        [${flyway:defaultSchema}].[ActivitySyncRunDetail]
    WHERE
        [ID] = @ID


    -- Check if the delete was successful
    IF @@ROWCOUNT = 0
        SELECT NULL AS [ID] -- Return NULL for all primary key fields to indicate no record was deleted
    ELSE
        SELECT @ID AS [ID] -- Return the primary key values to indicate we successfully deleted the record
END
GO
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivitySyncRunDetail] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivitySyncRunDetail] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivitySyncRunDetail] TO [cdp_Developer];

/* spDelete Permissions for MJ_BizApps_Common: Activity Sync Run Details */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivitySyncRunDetail] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivitySyncRunDetail] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivitySyncRunDetail] TO [cdp_Developer];

/* Index for Foreign Keys for ActivitySyncRun */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Sync Runs
-- Item: Index for Foreign Keys
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------
-- Index for foreign key ActivitySyncConnectionID in table ActivitySyncRun
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_ActivitySyncRun_ActivitySyncConnectionID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[ActivitySyncRun]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[ActivitySyncRun]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'ActivitySyncConnectionID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_ActivitySyncRun_ActivitySyncConnectionID ON [${flyway:defaultSchema}].[ActivitySyncRun] ([ActivitySyncConnectionID]);

/* Base View SQL for MJ_BizApps_Common: Activity Sync Runs */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Sync Runs
-- Item: vwActivitySyncRuns
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: Activity Sync Runs
-----               SCHEMA:      ${flyway:defaultSchema}
-----               BASE TABLE:  ActivitySyncRun
-----               PRIMARY KEY: ID
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[vwActivitySyncRuns]', 'V') IS NOT NULL
    DROP VIEW [${flyway:defaultSchema}].[vwActivitySyncRuns];
GO

CREATE VIEW [${flyway:defaultSchema}].[vwActivitySyncRuns]
AS
SELECT
    a.*,
    mjBizAppsCommonActivitySyncConnection_ActivitySyncConnectionID.[Name] AS [ActivitySyncConnection]
FROM
    [${flyway:defaultSchema}].[ActivitySyncRun] AS a
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[ActivitySyncConnection] AS mjBizAppsCommonActivitySyncConnection_ActivitySyncConnectionID
  ON
    [a].[ActivitySyncConnectionID] = mjBizAppsCommonActivitySyncConnection_ActivitySyncConnectionID.[ID]
GO
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivitySyncRuns] FROM [cdp_Developer]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivitySyncRuns] FROM [cdp_Integration]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivitySyncRuns] FROM [cdp_UI]
GRANT SELECT ON [${flyway:defaultSchema}].[vwActivitySyncRuns] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* Base View Permissions SQL for MJ_BizApps_Common: Activity Sync Runs */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Sync Runs
-- Item: Permissions for vwActivitySyncRuns
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivitySyncRuns] FROM [cdp_Developer]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivitySyncRuns] FROM [cdp_Integration]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivitySyncRuns] FROM [cdp_UI]
GRANT SELECT ON [${flyway:defaultSchema}].[vwActivitySyncRuns] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* spCreate SQL for MJ_BizApps_Common: Activity Sync Runs */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Sync Runs
-- Item: spCreateActivitySyncRun
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- CREATE PROCEDURE FOR ActivitySyncRun
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spCreateActivitySyncRun]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spCreateActivitySyncRun];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spCreateActivitySyncRun]
    @ID uniqueidentifier = NULL,
    @ActivitySyncConnectionID uniqueidentifier,
    @StartedAt datetimeoffset = NULL,
    @EndedAt_Clear bit = 0,
    @EndedAt datetimeoffset = NULL,
    @Status nvarchar(20) = NULL,
    @TriggerType nvarchar(20) = NULL,
    @IsDryRun bit = NULL,
    @Fetched int = NULL,
    @Included int = NULL,
    @Excluded int = NULL,
    @Duplicates int = NULL,
    @Failed int = NULL,
    @ExtensionErrors int = NULL,
    @WatermarkBefore_Clear bit = 0,
    @WatermarkBefore datetimeoffset = NULL,
    @WatermarkAfter_Clear bit = 0,
    @WatermarkAfter datetimeoffset = NULL,
    @ErrorMessage_Clear bit = 0,
    @ErrorMessage nvarchar(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @InsertedRow TABLE ([ID] UNIQUEIDENTIFIER)

    IF @ID IS NOT NULL
    BEGIN
        -- User provided a value, use it
        INSERT INTO [${flyway:defaultSchema}].[ActivitySyncRun]
            (
                [ID],
                [ActivitySyncConnectionID],
                [StartedAt],
                [EndedAt],
                [Status],
                [TriggerType],
                [IsDryRun],
                [Fetched],
                [Included],
                [Excluded],
                [Duplicates],
                [Failed],
                [ExtensionErrors],
                [WatermarkBefore],
                [WatermarkAfter],
                [ErrorMessage]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @ID,
                @ActivitySyncConnectionID,
                ISNULL(@StartedAt, sysdatetimeoffset()),
                CASE WHEN @EndedAt_Clear = 1 THEN NULL ELSE ISNULL(@EndedAt, NULL) END,
                ISNULL(@Status, 'Running'),
                ISNULL(@TriggerType, 'Scheduled'),
                ISNULL(@IsDryRun, 0),
                ISNULL(@Fetched, 0),
                ISNULL(@Included, 0),
                ISNULL(@Excluded, 0),
                ISNULL(@Duplicates, 0),
                ISNULL(@Failed, 0),
                ISNULL(@ExtensionErrors, 0),
                CASE WHEN @WatermarkBefore_Clear = 1 THEN NULL ELSE ISNULL(@WatermarkBefore, NULL) END,
                CASE WHEN @WatermarkAfter_Clear = 1 THEN NULL ELSE ISNULL(@WatermarkAfter, NULL) END,
                CASE WHEN @ErrorMessage_Clear = 1 THEN NULL ELSE ISNULL(@ErrorMessage, NULL) END
            )
    END
    ELSE
    BEGIN
        -- No value provided, let database use its default (e.g., NEWSEQUENTIALID())
        INSERT INTO [${flyway:defaultSchema}].[ActivitySyncRun]
            (
                [ActivitySyncConnectionID],
                [StartedAt],
                [EndedAt],
                [Status],
                [TriggerType],
                [IsDryRun],
                [Fetched],
                [Included],
                [Excluded],
                [Duplicates],
                [Failed],
                [ExtensionErrors],
                [WatermarkBefore],
                [WatermarkAfter],
                [ErrorMessage]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @ActivitySyncConnectionID,
                ISNULL(@StartedAt, sysdatetimeoffset()),
                CASE WHEN @EndedAt_Clear = 1 THEN NULL ELSE ISNULL(@EndedAt, NULL) END,
                ISNULL(@Status, 'Running'),
                ISNULL(@TriggerType, 'Scheduled'),
                ISNULL(@IsDryRun, 0),
                ISNULL(@Fetched, 0),
                ISNULL(@Included, 0),
                ISNULL(@Excluded, 0),
                ISNULL(@Duplicates, 0),
                ISNULL(@Failed, 0),
                ISNULL(@ExtensionErrors, 0),
                CASE WHEN @WatermarkBefore_Clear = 1 THEN NULL ELSE ISNULL(@WatermarkBefore, NULL) END,
                CASE WHEN @WatermarkAfter_Clear = 1 THEN NULL ELSE ISNULL(@WatermarkAfter, NULL) END,
                CASE WHEN @ErrorMessage_Clear = 1 THEN NULL ELSE ISNULL(@ErrorMessage, NULL) END
            )
    END
    -- return the new record from the base view, which might have some calculated fields
    DECLARE @__mj_InsertedID UNIQUEIDENTIFIER = (SELECT TOP (1) [ID] FROM @InsertedRow);
    SELECT [ID], [__mj_CreatedAt], [__mj_UpdatedAt] FROM [${flyway:defaultSchema}].[ActivitySyncRun] WHERE [ID] = @__mj_InsertedID
END
GO
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncRun] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncRun] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncRun] TO [cdp_Developer], [cdp_Integration];

/* spCreate Permissions for MJ_BizApps_Common: Activity Sync Runs */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncRun] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncRun] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncRun] TO [cdp_Developer], [cdp_Integration];

/* spUpdate SQL for MJ_BizApps_Common: Activity Sync Runs */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Sync Runs
-- Item: spUpdateActivitySyncRun
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- UPDATE PROCEDURE FOR ActivitySyncRun
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spUpdateActivitySyncRun]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spUpdateActivitySyncRun];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spUpdateActivitySyncRun]
    @ID uniqueidentifier,
    @ActivitySyncConnectionID uniqueidentifier = NULL,
    @StartedAt datetimeoffset = NULL,
    @EndedAt_Clear bit = 0,
    @EndedAt datetimeoffset = NULL,
    @Status nvarchar(20) = NULL,
    @TriggerType nvarchar(20) = NULL,
    @IsDryRun bit = NULL,
    @Fetched int = NULL,
    @Included int = NULL,
    @Excluded int = NULL,
    @Duplicates int = NULL,
    @Failed int = NULL,
    @ExtensionErrors int = NULL,
    @WatermarkBefore_Clear bit = 0,
    @WatermarkBefore datetimeoffset = NULL,
    @WatermarkAfter_Clear bit = 0,
    @WatermarkAfter datetimeoffset = NULL,
    @ErrorMessage_Clear bit = 0,
    @ErrorMessage nvarchar(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE
        [${flyway:defaultSchema}].[ActivitySyncRun]
    SET
        [ActivitySyncConnectionID] = ISNULL(@ActivitySyncConnectionID, [ActivitySyncConnectionID]),
        [StartedAt] = ISNULL(@StartedAt, [StartedAt]),
        [EndedAt] = CASE WHEN @EndedAt_Clear = 1 THEN NULL ELSE ISNULL(@EndedAt, [EndedAt]) END,
        [Status] = ISNULL(@Status, [Status]),
        [TriggerType] = ISNULL(@TriggerType, [TriggerType]),
        [IsDryRun] = ISNULL(@IsDryRun, [IsDryRun]),
        [Fetched] = ISNULL(@Fetched, [Fetched]),
        [Included] = ISNULL(@Included, [Included]),
        [Excluded] = ISNULL(@Excluded, [Excluded]),
        [Duplicates] = ISNULL(@Duplicates, [Duplicates]),
        [Failed] = ISNULL(@Failed, [Failed]),
        [ExtensionErrors] = ISNULL(@ExtensionErrors, [ExtensionErrors]),
        [WatermarkBefore] = CASE WHEN @WatermarkBefore_Clear = 1 THEN NULL ELSE ISNULL(@WatermarkBefore, [WatermarkBefore]) END,
        [WatermarkAfter] = CASE WHEN @WatermarkAfter_Clear = 1 THEN NULL ELSE ISNULL(@WatermarkAfter, [WatermarkAfter]) END,
        [ErrorMessage] = CASE WHEN @ErrorMessage_Clear = 1 THEN NULL ELSE ISNULL(@ErrorMessage, [ErrorMessage]) END,
        [__mj_UpdatedAt] = GETUTCDATE()
    WHERE
        [ID] = @ID

    -- Check if the update was successful
    IF @@ROWCOUNT = 0
        -- Nothing was updated, return no rows, but column structure from base view intact, semantically correct this way.
        SELECT TOP 0 [ID], [__mj_CreatedAt], [__mj_UpdatedAt] FROM [${flyway:defaultSchema}].[ActivitySyncRun] WHERE 1=0
    ELSE
        -- Return the updated record so the caller can see the updated values and any calculated fields
        SELECT [ID], [__mj_CreatedAt], [__mj_UpdatedAt] FROM [${flyway:defaultSchema}].[ActivitySyncRun] WHERE [ID] = @ID
END
GO

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivitySyncRun] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivitySyncRun] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivitySyncRun] TO [cdp_Developer], [cdp_Integration]
GO

------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the ActivitySyncRun table
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[trgUpdateActivitySyncRun]', 'TR') IS NOT NULL
    DROP TRIGGER [${flyway:defaultSchema}].[trgUpdateActivitySyncRun];
GO
CREATE TRIGGER [${flyway:defaultSchema}].trgUpdateActivitySyncRun
ON [${flyway:defaultSchema}].[ActivitySyncRun]
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE([__mj_UpdatedAt])
    BEGIN
        UPDATE
            [${flyway:defaultSchema}].[ActivitySyncRun]
        SET
            __mj_UpdatedAt = GETUTCDATE()
        FROM
            [${flyway:defaultSchema}].[ActivitySyncRun] AS _organicTable
        INNER JOIN
            INSERTED AS I ON
            _organicTable.[ID] = I.[ID];
    END
END;
GO

/* spUpdate Permissions for MJ_BizApps_Common: Activity Sync Runs */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivitySyncRun] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivitySyncRun] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivitySyncRun] TO [cdp_Developer], [cdp_Integration];

/* spDelete SQL for MJ_BizApps_Common: Activity Sync Runs */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Sync Runs
-- Item: spDeleteActivitySyncRun
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- DELETE PROCEDURE FOR ActivitySyncRun
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spDeleteActivitySyncRun]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spDeleteActivitySyncRun];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spDeleteActivitySyncRun]
    @ID uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;

    DELETE FROM
        [${flyway:defaultSchema}].[ActivitySyncRun]
    WHERE
        [ID] = @ID


    -- Check if the delete was successful
    IF @@ROWCOUNT = 0
        SELECT NULL AS [ID] -- Return NULL for all primary key fields to indicate no record was deleted
    ELSE
        SELECT @ID AS [ID] -- Return the primary key values to indicate we successfully deleted the record
END
GO
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivitySyncRun] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivitySyncRun] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivitySyncRun] TO [cdp_Developer], [cdp_Integration];

/* spDelete Permissions for MJ_BizApps_Common: Activity Sync Runs */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivitySyncRun] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivitySyncRun] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivitySyncRun] TO [cdp_Developer], [cdp_Integration];

/* spCreate SQL for MJ_BizApps_Common: Activity Types */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Types
-- Item: spCreateActivityType
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- CREATE PROCEDURE FOR ActivityType
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spCreateActivityType]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spCreateActivityType];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spCreateActivityType]
    @ID uniqueidentifier = NULL,
    @Code nvarchar(50),
    @Name nvarchar(100),
    @Description_Clear bit = 0,
    @Description nvarchar(MAX) = NULL,
    @ParentID_Clear bit = 0,
    @ParentID uniqueidentifier = NULL,
    @IconClass_Clear bit = 0,
    @IconClass nvarchar(100) = NULL,
    @Color_Clear bit = 0,
    @Color nvarchar(30) = NULL,
    @Sequence int = NULL,
    @IsSystem bit = NULL,
    @IsActive bit = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @InsertedRow TABLE ([ID] UNIQUEIDENTIFIER)

    IF @ID IS NOT NULL
    BEGIN
        -- User provided a value, use it
        INSERT INTO [${flyway:defaultSchema}].[ActivityType]
            (
                [ID],
                [Code],
                [Name],
                [Description],
                [ParentID],
                [IconClass],
                [Color],
                [Sequence],
                [IsSystem],
                [IsActive]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @ID,
                @Code,
                @Name,
                CASE WHEN @Description_Clear = 1 THEN NULL ELSE ISNULL(@Description, NULL) END,
                CASE WHEN @ParentID_Clear = 1 THEN NULL ELSE ISNULL(@ParentID, NULL) END,
                CASE WHEN @IconClass_Clear = 1 THEN NULL ELSE ISNULL(@IconClass, NULL) END,
                CASE WHEN @Color_Clear = 1 THEN NULL ELSE ISNULL(@Color, NULL) END,
                ISNULL(@Sequence, 0),
                ISNULL(@IsSystem, 0),
                ISNULL(@IsActive, 1)
            )
    END
    ELSE
    BEGIN
        -- No value provided, let database use its default (e.g., NEWSEQUENTIALID())
        INSERT INTO [${flyway:defaultSchema}].[ActivityType]
            (
                [Code],
                [Name],
                [Description],
                [ParentID],
                [IconClass],
                [Color],
                [Sequence],
                [IsSystem],
                [IsActive]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @Code,
                @Name,
                CASE WHEN @Description_Clear = 1 THEN NULL ELSE ISNULL(@Description, NULL) END,
                CASE WHEN @ParentID_Clear = 1 THEN NULL ELSE ISNULL(@ParentID, NULL) END,
                CASE WHEN @IconClass_Clear = 1 THEN NULL ELSE ISNULL(@IconClass, NULL) END,
                CASE WHEN @Color_Clear = 1 THEN NULL ELSE ISNULL(@Color, NULL) END,
                ISNULL(@Sequence, 0),
                ISNULL(@IsSystem, 0),
                ISNULL(@IsActive, 1)
            )
    END
    -- return the new record from the base view, which might have some calculated fields
    DECLARE @__mj_InsertedID UNIQUEIDENTIFIER = (SELECT TOP (1) [ID] FROM @InsertedRow);
    SELECT * FROM [${flyway:defaultSchema}].[vwActivityTypes] WHERE [ID] = @__mj_InsertedID
END
GO
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivityType] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivityType] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateActivityType] TO [cdp_Developer], [cdp_Integration];

/* spCreate Permissions for MJ_BizApps_Common: Activity Types */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivityType] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivityType] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateActivityType] TO [cdp_Developer], [cdp_Integration];

/* Index for Foreign Keys for AddressLink */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Address Links
-- Item: Index for Foreign Keys
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------
-- Index for foreign key AddressID in table AddressLink
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_AddressLink_AddressID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[AddressLink]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[AddressLink]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'AddressID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_AddressLink_AddressID ON [${flyway:defaultSchema}].[AddressLink] ([AddressID]);

-- Index for foreign key EntityID in table AddressLink
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_AddressLink_EntityID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[AddressLink]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[AddressLink]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'EntityID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_AddressLink_EntityID ON [${flyway:defaultSchema}].[AddressLink] ([EntityID]);

-- Index for foreign key RecordID in table AddressLink
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_AddressLink_RecordID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[AddressLink]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[AddressLink]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'RecordID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_AddressLink_RecordID ON [${flyway:defaultSchema}].[AddressLink] ([RecordID]);

-- Index for foreign key AddressTypeID in table AddressLink
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_AddressLink_AddressTypeID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[AddressLink]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[AddressLink]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'AddressTypeID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_AddressLink_AddressTypeID ON [${flyway:defaultSchema}].[AddressLink] ([AddressTypeID]);

/* Base View SQL for MJ_BizApps_Common: Address Links */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Address Links
-- Item: vwAddressLinks
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: Address Links
-----               SCHEMA:      ${flyway:defaultSchema}
-----               BASE TABLE:  AddressLink
-----               PRIMARY KEY: ID
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[vwAddressLinks]', 'V') IS NOT NULL
    DROP VIEW [${flyway:defaultSchema}].[vwAddressLinks];
GO

CREATE VIEW [${flyway:defaultSchema}].[vwAddressLinks]
AS
SELECT
    a.*,
    mjBizAppsCommonAddress_AddressID.[DisplayName] AS [Address],
    MJEntity_EntityID.[Name] AS [Entity],
    mjBizAppsCommonAddressType_AddressTypeID.[Name] AS [AddressType]
FROM
    [${flyway:defaultSchema}].[AddressLink] AS a
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[Address] AS mjBizAppsCommonAddress_AddressID
  ON
    [a].[AddressID] = mjBizAppsCommonAddress_AddressID.[ID]
LEFT OUTER JOIN
    [${mjSchema}].[Entity] AS MJEntity_EntityID
  ON
    [a].[EntityID] = MJEntity_EntityID.[ID]
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[AddressType] AS mjBizAppsCommonAddressType_AddressTypeID
  ON
    [a].[AddressTypeID] = mjBizAppsCommonAddressType_AddressTypeID.[ID]
GO
REVOKE SELECT ON [${flyway:defaultSchema}].[vwAddressLinks] FROM [cdp_Developer]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwAddressLinks] FROM [cdp_Integration]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwAddressLinks] FROM [cdp_UI]
GRANT SELECT ON [${flyway:defaultSchema}].[vwAddressLinks] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* Base View Permissions SQL for MJ_BizApps_Common: Address Links */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Address Links
-- Item: Permissions for vwAddressLinks
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

REVOKE SELECT ON [${flyway:defaultSchema}].[vwAddressLinks] FROM [cdp_Developer]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwAddressLinks] FROM [cdp_Integration]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwAddressLinks] FROM [cdp_UI]
GRANT SELECT ON [${flyway:defaultSchema}].[vwAddressLinks] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* spCreate SQL for MJ_BizApps_Common: Address Links */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Address Links
-- Item: spCreateAddressLink
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- CREATE PROCEDURE FOR AddressLink
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spCreateAddressLink]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spCreateAddressLink];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spCreateAddressLink]
    @ID uniqueidentifier = NULL,
    @AddressID uniqueidentifier,
    @EntityID uniqueidentifier,
    @RecordID nvarchar(700),
    @AddressTypeID uniqueidentifier,
    @IsPrimary bit = NULL,
    @Rank_Clear bit = 0,
    @Rank int = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @InsertedRow TABLE ([ID] UNIQUEIDENTIFIER)

    IF @ID IS NOT NULL
    BEGIN
        -- User provided a value, use it
        INSERT INTO [${flyway:defaultSchema}].[AddressLink]
            (
                [ID],
                [AddressID],
                [EntityID],
                [RecordID],
                [AddressTypeID],
                [IsPrimary],
                [Rank]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @ID,
                @AddressID,
                @EntityID,
                @RecordID,
                @AddressTypeID,
                ISNULL(@IsPrimary, 0),
                CASE WHEN @Rank_Clear = 1 THEN NULL ELSE ISNULL(@Rank, NULL) END
            )
    END
    ELSE
    BEGIN
        -- No value provided, let database use its default (e.g., NEWSEQUENTIALID())
        INSERT INTO [${flyway:defaultSchema}].[AddressLink]
            (
                [AddressID],
                [EntityID],
                [RecordID],
                [AddressTypeID],
                [IsPrimary],
                [Rank]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @AddressID,
                @EntityID,
                @RecordID,
                @AddressTypeID,
                ISNULL(@IsPrimary, 0),
                CASE WHEN @Rank_Clear = 1 THEN NULL ELSE ISNULL(@Rank, NULL) END
            )
    END
    -- return the new record from the base view, which might have some calculated fields
    DECLARE @__mj_InsertedID UNIQUEIDENTIFIER = (SELECT TOP (1) [ID] FROM @InsertedRow);
    SELECT * FROM [${flyway:defaultSchema}].[vwAddressLinks] WHERE [ID] = @__mj_InsertedID
END
GO
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateAddressLink] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateAddressLink] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateAddressLink] TO [cdp_Developer], [cdp_Integration];

/* spCreate Permissions for MJ_BizApps_Common: Address Links */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateAddressLink] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateAddressLink] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateAddressLink] TO [cdp_Developer], [cdp_Integration];

/* spUpdate SQL for MJ_BizApps_Common: Address Links */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Address Links
-- Item: spUpdateAddressLink
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- UPDATE PROCEDURE FOR AddressLink
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spUpdateAddressLink]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spUpdateAddressLink];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spUpdateAddressLink]
    @ID uniqueidentifier,
    @AddressID uniqueidentifier = NULL,
    @EntityID uniqueidentifier = NULL,
    @RecordID nvarchar(700) = NULL,
    @AddressTypeID uniqueidentifier = NULL,
    @IsPrimary bit = NULL,
    @Rank_Clear bit = 0,
    @Rank int = NULL
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE
        [${flyway:defaultSchema}].[AddressLink]
    SET
        [AddressID] = ISNULL(@AddressID, [AddressID]),
        [EntityID] = ISNULL(@EntityID, [EntityID]),
        [RecordID] = ISNULL(@RecordID, [RecordID]),
        [AddressTypeID] = ISNULL(@AddressTypeID, [AddressTypeID]),
        [IsPrimary] = ISNULL(@IsPrimary, [IsPrimary]),
        [Rank] = CASE WHEN @Rank_Clear = 1 THEN NULL ELSE ISNULL(@Rank, [Rank]) END,
        [__mj_UpdatedAt] = GETUTCDATE()
    WHERE
        [ID] = @ID

    -- Check if the update was successful
    IF @@ROWCOUNT = 0
        -- Nothing was updated, return no rows, but column structure from base view intact, semantically correct this way.
        SELECT TOP 0 * FROM [${flyway:defaultSchema}].[vwAddressLinks] WHERE 1=0
    ELSE
        -- Return the updated record so the caller can see the updated values and any calculated fields
        SELECT
                                        *
                                    FROM
                                        [${flyway:defaultSchema}].[vwAddressLinks]
                                    WHERE
                                        [ID] = @ID
                                    
END
GO

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateAddressLink] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateAddressLink] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateAddressLink] TO [cdp_Developer], [cdp_Integration]
GO

------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the AddressLink table
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[trgUpdateAddressLink]', 'TR') IS NOT NULL
    DROP TRIGGER [${flyway:defaultSchema}].[trgUpdateAddressLink];
GO
CREATE TRIGGER [${flyway:defaultSchema}].trgUpdateAddressLink
ON [${flyway:defaultSchema}].[AddressLink]
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE([__mj_UpdatedAt])
    BEGIN
        UPDATE
            [${flyway:defaultSchema}].[AddressLink]
        SET
            __mj_UpdatedAt = GETUTCDATE()
        FROM
            [${flyway:defaultSchema}].[AddressLink] AS _organicTable
        INNER JOIN
            INSERTED AS I ON
            _organicTable.[ID] = I.[ID];
    END
END;
GO

/* spUpdate Permissions for MJ_BizApps_Common: Address Links */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateAddressLink] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateAddressLink] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateAddressLink] TO [cdp_Developer], [cdp_Integration];

/* spDelete SQL for MJ_BizApps_Common: Address Links */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Address Links
-- Item: spDeleteAddressLink
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- DELETE PROCEDURE FOR AddressLink
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spDeleteAddressLink]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spDeleteAddressLink];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spDeleteAddressLink]
    @ID uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;

    DELETE FROM
        [${flyway:defaultSchema}].[AddressLink]
    WHERE
        [ID] = @ID


    -- Check if the delete was successful
    IF @@ROWCOUNT = 0
        SELECT NULL AS [ID] -- Return NULL for all primary key fields to indicate no record was deleted
    ELSE
        SELECT @ID AS [ID] -- Return the primary key values to indicate we successfully deleted the record
END
GO
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteAddressLink] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeleteAddressLink] TO [cdp_Integration];

/* spDelete Permissions for MJ_BizApps_Common: Address Links */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteAddressLink] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeleteAddressLink] TO [cdp_Integration];

/* spCreate SQL for MJ_BizApps_Common: Address Types */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Address Types
-- Item: spCreateAddressType
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- CREATE PROCEDURE FOR AddressType
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spCreateAddressType]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spCreateAddressType];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spCreateAddressType]
    @ID uniqueidentifier = NULL,
    @Name nvarchar(100),
    @Description_Clear bit = 0,
    @Description nvarchar(MAX) = NULL,
    @IconClass_Clear bit = 0,
    @IconClass nvarchar(100) = NULL,
    @DefaultRank int = NULL,
    @IsActive bit = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @InsertedRow TABLE ([ID] UNIQUEIDENTIFIER)

    IF @ID IS NOT NULL
    BEGIN
        -- User provided a value, use it
        INSERT INTO [${flyway:defaultSchema}].[AddressType]
            (
                [ID],
                [Name],
                [Description],
                [IconClass],
                [DefaultRank],
                [IsActive]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @ID,
                @Name,
                CASE WHEN @Description_Clear = 1 THEN NULL ELSE ISNULL(@Description, NULL) END,
                CASE WHEN @IconClass_Clear = 1 THEN NULL ELSE ISNULL(@IconClass, NULL) END,
                ISNULL(@DefaultRank, 100),
                ISNULL(@IsActive, 1)
            )
    END
    ELSE
    BEGIN
        -- No value provided, let database use its default (e.g., NEWSEQUENTIALID())
        INSERT INTO [${flyway:defaultSchema}].[AddressType]
            (
                [Name],
                [Description],
                [IconClass],
                [DefaultRank],
                [IsActive]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @Name,
                CASE WHEN @Description_Clear = 1 THEN NULL ELSE ISNULL(@Description, NULL) END,
                CASE WHEN @IconClass_Clear = 1 THEN NULL ELSE ISNULL(@IconClass, NULL) END,
                ISNULL(@DefaultRank, 100),
                ISNULL(@IsActive, 1)
            )
    END
    -- return the new record from the base view, which might have some calculated fields
    DECLARE @__mj_InsertedID UNIQUEIDENTIFIER = (SELECT TOP (1) [ID] FROM @InsertedRow);
    SELECT * FROM [${flyway:defaultSchema}].[vwAddressTypes] WHERE [ID] = @__mj_InsertedID
END
GO
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateAddressType] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateAddressType] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateAddressType] TO [cdp_Developer], [cdp_Integration];

/* spCreate Permissions for MJ_BizApps_Common: Address Types */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateAddressType] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateAddressType] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateAddressType] TO [cdp_Developer], [cdp_Integration];

/* spCreate SQL for MJ_BizApps_Common: Addresses */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Addresses
-- Item: spCreateAddress
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- CREATE PROCEDURE FOR Address
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spCreateAddress]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spCreateAddress];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spCreateAddress]
    @ID uniqueidentifier = NULL,
    @Line1_Clear bit = 0,
    @Line1 nvarchar(255) = NULL,
    @Line2_Clear bit = 0,
    @Line2 nvarchar(255) = NULL,
    @Line3_Clear bit = 0,
    @Line3 nvarchar(255) = NULL,
    @City_Clear bit = 0,
    @City nvarchar(100) = NULL,
    @StateProvince_Clear bit = 0,
    @StateProvince nvarchar(100) = NULL,
    @PostalCode_Clear bit = 0,
    @PostalCode nvarchar(20) = NULL,
    @Country nvarchar(100) = NULL,
    @Latitude_Clear bit = 0,
    @Latitude decimal(9, 6) = NULL,
    @Longitude_Clear bit = 0,
    @Longitude decimal(9, 6) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @InsertedRow TABLE ([ID] UNIQUEIDENTIFIER)

    IF @ID IS NOT NULL
    BEGIN
        -- User provided a value, use it
        INSERT INTO [${flyway:defaultSchema}].[Address]
            (
                [ID],
                [Line1],
                [Line2],
                [Line3],
                [City],
                [StateProvince],
                [PostalCode],
                [Country],
                [Latitude],
                [Longitude]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @ID,
                CASE WHEN @Line1_Clear = 1 THEN NULL ELSE ISNULL(@Line1, NULL) END,
                CASE WHEN @Line2_Clear = 1 THEN NULL ELSE ISNULL(@Line2, NULL) END,
                CASE WHEN @Line3_Clear = 1 THEN NULL ELSE ISNULL(@Line3, NULL) END,
                CASE WHEN @City_Clear = 1 THEN NULL ELSE ISNULL(@City, NULL) END,
                CASE WHEN @StateProvince_Clear = 1 THEN NULL ELSE ISNULL(@StateProvince, NULL) END,
                CASE WHEN @PostalCode_Clear = 1 THEN NULL ELSE ISNULL(@PostalCode, NULL) END,
                ISNULL(@Country, 'US'),
                CASE WHEN @Latitude_Clear = 1 THEN NULL ELSE ISNULL(@Latitude, NULL) END,
                CASE WHEN @Longitude_Clear = 1 THEN NULL ELSE ISNULL(@Longitude, NULL) END
            )
    END
    ELSE
    BEGIN
        -- No value provided, let database use its default (e.g., NEWSEQUENTIALID())
        INSERT INTO [${flyway:defaultSchema}].[Address]
            (
                [Line1],
                [Line2],
                [Line3],
                [City],
                [StateProvince],
                [PostalCode],
                [Country],
                [Latitude],
                [Longitude]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                CASE WHEN @Line1_Clear = 1 THEN NULL ELSE ISNULL(@Line1, NULL) END,
                CASE WHEN @Line2_Clear = 1 THEN NULL ELSE ISNULL(@Line2, NULL) END,
                CASE WHEN @Line3_Clear = 1 THEN NULL ELSE ISNULL(@Line3, NULL) END,
                CASE WHEN @City_Clear = 1 THEN NULL ELSE ISNULL(@City, NULL) END,
                CASE WHEN @StateProvince_Clear = 1 THEN NULL ELSE ISNULL(@StateProvince, NULL) END,
                CASE WHEN @PostalCode_Clear = 1 THEN NULL ELSE ISNULL(@PostalCode, NULL) END,
                ISNULL(@Country, 'US'),
                CASE WHEN @Latitude_Clear = 1 THEN NULL ELSE ISNULL(@Latitude, NULL) END,
                CASE WHEN @Longitude_Clear = 1 THEN NULL ELSE ISNULL(@Longitude, NULL) END
            )
    END
    -- return the new record from the base view, which might have some calculated fields
    DECLARE @__mj_InsertedID UNIQUEIDENTIFIER = (SELECT TOP (1) [ID] FROM @InsertedRow);
    SELECT * FROM [${flyway:defaultSchema}].[vwAddresses] WHERE [ID] = @__mj_InsertedID
END
GO
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateAddress] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateAddress] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateAddress] TO [cdp_Developer], [cdp_Integration];

/* spCreate Permissions for MJ_BizApps_Common: Addresses */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateAddress] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateAddress] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateAddress] TO [cdp_Developer], [cdp_Integration];

/* Index for Foreign Keys for CompanySenderIdentity */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Company Sender Identities
-- Item: Index for Foreign Keys
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------
-- Index for foreign key CompanyID in table CompanySenderIdentity
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_CompanySenderIdentity_CompanyID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[CompanySenderIdentity]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[CompanySenderIdentity]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'CompanyID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_CompanySenderIdentity_CompanyID ON [${flyway:defaultSchema}].[CompanySenderIdentity] ([CompanyID]);

/* Base View SQL for MJ_BizApps_Common: Company Sender Identities */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Company Sender Identities
-- Item: vwCompanySenderIdentities
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: Company Sender Identities
-----               SCHEMA:      ${flyway:defaultSchema}
-----               BASE TABLE:  CompanySenderIdentity
-----               PRIMARY KEY: ID
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[vwCompanySenderIdentities]', 'V') IS NOT NULL
    DROP VIEW [${flyway:defaultSchema}].[vwCompanySenderIdentities];
GO

CREATE VIEW [${flyway:defaultSchema}].[vwCompanySenderIdentities]
AS
SELECT
    c.*,
    MJCompany_CompanyID.[Name] AS [Company]
FROM
    [${flyway:defaultSchema}].[CompanySenderIdentity] AS c
LEFT OUTER JOIN
    [${mjSchema}].[Company] AS MJCompany_CompanyID
  ON
    [c].[CompanyID] = MJCompany_CompanyID.[ID]
GO
REVOKE SELECT ON [${flyway:defaultSchema}].[vwCompanySenderIdentities] FROM [cdp_Developer]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwCompanySenderIdentities] FROM [cdp_Integration]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwCompanySenderIdentities] FROM [cdp_UI]
GRANT SELECT ON [${flyway:defaultSchema}].[vwCompanySenderIdentities] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* Base View Permissions SQL for MJ_BizApps_Common: Company Sender Identities */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Company Sender Identities
-- Item: Permissions for vwCompanySenderIdentities
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

REVOKE SELECT ON [${flyway:defaultSchema}].[vwCompanySenderIdentities] FROM [cdp_Developer]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwCompanySenderIdentities] FROM [cdp_Integration]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwCompanySenderIdentities] FROM [cdp_UI]
GRANT SELECT ON [${flyway:defaultSchema}].[vwCompanySenderIdentities] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* spCreate SQL for MJ_BizApps_Common: Company Sender Identities */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Company Sender Identities
-- Item: spCreateCompanySenderIdentity
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- CREATE PROCEDURE FOR CompanySenderIdentity
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spCreateCompanySenderIdentity]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spCreateCompanySenderIdentity];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spCreateCompanySenderIdentity]
    @ID uniqueidentifier = NULL,
    @CompanyID uniqueidentifier,
    @Kind nvarchar(20),
    @Address nvarchar(320),
    @DisplayName_Clear bit = 0,
    @DisplayName nvarchar(200) = NULL,
    @IsDefault bit = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @InsertedRow TABLE ([ID] UNIQUEIDENTIFIER)

    IF @ID IS NOT NULL
    BEGIN
        -- User provided a value, use it
        INSERT INTO [${flyway:defaultSchema}].[CompanySenderIdentity]
            (
                [ID],
                [CompanyID],
                [Kind],
                [Address],
                [DisplayName],
                [IsDefault]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @ID,
                @CompanyID,
                @Kind,
                @Address,
                CASE WHEN @DisplayName_Clear = 1 THEN NULL ELSE ISNULL(@DisplayName, NULL) END,
                ISNULL(@IsDefault, 0)
            )
    END
    ELSE
    BEGIN
        -- No value provided, let database use its default (e.g., NEWSEQUENTIALID())
        INSERT INTO [${flyway:defaultSchema}].[CompanySenderIdentity]
            (
                [CompanyID],
                [Kind],
                [Address],
                [DisplayName],
                [IsDefault]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @CompanyID,
                @Kind,
                @Address,
                CASE WHEN @DisplayName_Clear = 1 THEN NULL ELSE ISNULL(@DisplayName, NULL) END,
                ISNULL(@IsDefault, 0)
            )
    END
    -- return the new record from the base view, which might have some calculated fields
    DECLARE @__mj_InsertedID UNIQUEIDENTIFIER = (SELECT TOP (1) [ID] FROM @InsertedRow);
    SELECT * FROM [${flyway:defaultSchema}].[vwCompanySenderIdentities] WHERE [ID] = @__mj_InsertedID
END
GO
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateCompanySenderIdentity] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateCompanySenderIdentity] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateCompanySenderIdentity] TO [cdp_Developer], [cdp_Integration];

/* spCreate Permissions for MJ_BizApps_Common: Company Sender Identities */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateCompanySenderIdentity] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateCompanySenderIdentity] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateCompanySenderIdentity] TO [cdp_Developer], [cdp_Integration];

/* spUpdate SQL for MJ_BizApps_Common: Company Sender Identities */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Company Sender Identities
-- Item: spUpdateCompanySenderIdentity
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- UPDATE PROCEDURE FOR CompanySenderIdentity
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spUpdateCompanySenderIdentity]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spUpdateCompanySenderIdentity];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spUpdateCompanySenderIdentity]
    @ID uniqueidentifier,
    @CompanyID uniqueidentifier = NULL,
    @Kind nvarchar(20) = NULL,
    @Address nvarchar(320) = NULL,
    @DisplayName_Clear bit = 0,
    @DisplayName nvarchar(200) = NULL,
    @IsDefault bit = NULL
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE
        [${flyway:defaultSchema}].[CompanySenderIdentity]
    SET
        [CompanyID] = ISNULL(@CompanyID, [CompanyID]),
        [Kind] = ISNULL(@Kind, [Kind]),
        [Address] = ISNULL(@Address, [Address]),
        [DisplayName] = CASE WHEN @DisplayName_Clear = 1 THEN NULL ELSE ISNULL(@DisplayName, [DisplayName]) END,
        [IsDefault] = ISNULL(@IsDefault, [IsDefault]),
        [__mj_UpdatedAt] = GETUTCDATE()
    WHERE
        [ID] = @ID

    -- Check if the update was successful
    IF @@ROWCOUNT = 0
        -- Nothing was updated, return no rows, but column structure from base view intact, semantically correct this way.
        SELECT TOP 0 * FROM [${flyway:defaultSchema}].[vwCompanySenderIdentities] WHERE 1=0
    ELSE
        -- Return the updated record so the caller can see the updated values and any calculated fields
        SELECT
                                        *
                                    FROM
                                        [${flyway:defaultSchema}].[vwCompanySenderIdentities]
                                    WHERE
                                        [ID] = @ID
                                    
END
GO

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateCompanySenderIdentity] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateCompanySenderIdentity] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateCompanySenderIdentity] TO [cdp_Developer], [cdp_Integration]
GO

------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the CompanySenderIdentity table
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[trgUpdateCompanySenderIdentity]', 'TR') IS NOT NULL
    DROP TRIGGER [${flyway:defaultSchema}].[trgUpdateCompanySenderIdentity];
GO
CREATE TRIGGER [${flyway:defaultSchema}].trgUpdateCompanySenderIdentity
ON [${flyway:defaultSchema}].[CompanySenderIdentity]
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE([__mj_UpdatedAt])
    BEGIN
        UPDATE
            [${flyway:defaultSchema}].[CompanySenderIdentity]
        SET
            __mj_UpdatedAt = GETUTCDATE()
        FROM
            [${flyway:defaultSchema}].[CompanySenderIdentity] AS _organicTable
        INNER JOIN
            INSERTED AS I ON
            _organicTable.[ID] = I.[ID];
    END
END;
GO

/* spUpdate Permissions for MJ_BizApps_Common: Company Sender Identities */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateCompanySenderIdentity] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateCompanySenderIdentity] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateCompanySenderIdentity] TO [cdp_Developer], [cdp_Integration];

/* spDelete SQL for MJ_BizApps_Common: Company Sender Identities */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Company Sender Identities
-- Item: spDeleteCompanySenderIdentity
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- DELETE PROCEDURE FOR CompanySenderIdentity
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spDeleteCompanySenderIdentity]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spDeleteCompanySenderIdentity];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spDeleteCompanySenderIdentity]
    @ID uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;

    DELETE FROM
        [${flyway:defaultSchema}].[CompanySenderIdentity]
    WHERE
        [ID] = @ID


    -- Check if the delete was successful
    IF @@ROWCOUNT = 0
        SELECT NULL AS [ID] -- Return NULL for all primary key fields to indicate no record was deleted
    ELSE
        SELECT @ID AS [ID] -- Return the primary key values to indicate we successfully deleted the record
END
GO
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteCompanySenderIdentity] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteCompanySenderIdentity] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeleteCompanySenderIdentity] TO [cdp_Developer], [cdp_Integration];

/* spDelete Permissions for MJ_BizApps_Common: Company Sender Identities */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteCompanySenderIdentity] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteCompanySenderIdentity] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeleteCompanySenderIdentity] TO [cdp_Developer], [cdp_Integration];

/* spCreate SQL for MJ_BizApps_Common: Consent Purposes */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Consent Purposes
-- Item: spCreateConsentPurpose
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- CREATE PROCEDURE FOR ConsentPurpose
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spCreateConsentPurpose]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spCreateConsentPurpose];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spCreateConsentPurpose]
    @ID uniqueidentifier = NULL,
    @Name nvarchar(100),
    @Description_Clear bit = 0,
    @Description nvarchar(MAX) = NULL,
    @Sequence int = NULL,
    @IsActive bit = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @InsertedRow TABLE ([ID] UNIQUEIDENTIFIER)

    IF @ID IS NOT NULL
    BEGIN
        -- User provided a value, use it
        INSERT INTO [${flyway:defaultSchema}].[ConsentPurpose]
            (
                [ID],
                [Name],
                [Description],
                [Sequence],
                [IsActive]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @ID,
                @Name,
                CASE WHEN @Description_Clear = 1 THEN NULL ELSE ISNULL(@Description, NULL) END,
                ISNULL(@Sequence, 0),
                ISNULL(@IsActive, 1)
            )
    END
    ELSE
    BEGIN
        -- No value provided, let database use its default (e.g., NEWSEQUENTIALID())
        INSERT INTO [${flyway:defaultSchema}].[ConsentPurpose]
            (
                [Name],
                [Description],
                [Sequence],
                [IsActive]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @Name,
                CASE WHEN @Description_Clear = 1 THEN NULL ELSE ISNULL(@Description, NULL) END,
                ISNULL(@Sequence, 0),
                ISNULL(@IsActive, 1)
            )
    END
    -- return the new record from the base view, which might have some calculated fields
    DECLARE @__mj_InsertedID UNIQUEIDENTIFIER = (SELECT TOP (1) [ID] FROM @InsertedRow);
    SELECT * FROM [${flyway:defaultSchema}].[vwConsentPurposes] WHERE [ID] = @__mj_InsertedID
END
GO
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateConsentPurpose] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateConsentPurpose] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateConsentPurpose] TO [cdp_Developer], [cdp_Integration];

/* spCreate Permissions for MJ_BizApps_Common: Consent Purposes */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateConsentPurpose] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateConsentPurpose] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateConsentPurpose] TO [cdp_Developer], [cdp_Integration];

/* Index for Foreign Keys for ContactMethodConsentHistory */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Contact Method Consent Histories
-- Item: Index for Foreign Keys
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------
-- Index for foreign key ContactMethodConsentID in table ContactMethodConsentHistory
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_ContactMethodConsentHistory_ContactMethodConsentID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[ContactMethodConsentHistory]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[ContactMethodConsentHistory]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'ContactMethodConsentID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_ContactMethodConsentHistory_ContactMethodConsentID ON [${flyway:defaultSchema}].[ContactMethodConsentHistory] ([ContactMethodConsentID]);

-- Index for foreign key RecordedByUserID in table ContactMethodConsentHistory
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_ContactMethodConsentHistory_RecordedByUserID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[ContactMethodConsentHistory]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[ContactMethodConsentHistory]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'RecordedByUserID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_ContactMethodConsentHistory_RecordedByUserID ON [${flyway:defaultSchema}].[ContactMethodConsentHistory] ([RecordedByUserID]);

/* Base View SQL for MJ_BizApps_Common: Contact Method Consent Histories */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Contact Method Consent Histories
-- Item: vwContactMethodConsentHistories
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: Contact Method Consent Histories
-----               SCHEMA:      ${flyway:defaultSchema}
-----               BASE TABLE:  ContactMethodConsentHistory
-----               PRIMARY KEY: ID
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[vwContactMethodConsentHistories]', 'V') IS NOT NULL
    DROP VIEW [${flyway:defaultSchema}].[vwContactMethodConsentHistories];
GO

CREATE VIEW [${flyway:defaultSchema}].[vwContactMethodConsentHistories]
AS
SELECT
    c.*,
    MJUser_RecordedByUserID.[Name] AS [RecordedByUser]
FROM
    [${flyway:defaultSchema}].[ContactMethodConsentHistory] AS c
LEFT OUTER JOIN
    [${mjSchema}].[User] AS MJUser_RecordedByUserID
  ON
    [c].[RecordedByUserID] = MJUser_RecordedByUserID.[ID]
GO
REVOKE SELECT ON [${flyway:defaultSchema}].[vwContactMethodConsentHistories] FROM [cdp_Developer]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwContactMethodConsentHistories] FROM [cdp_Integration]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwContactMethodConsentHistories] FROM [cdp_UI]
GRANT SELECT ON [${flyway:defaultSchema}].[vwContactMethodConsentHistories] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* Base View Permissions SQL for MJ_BizApps_Common: Contact Method Consent Histories */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Contact Method Consent Histories
-- Item: Permissions for vwContactMethodConsentHistories
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

REVOKE SELECT ON [${flyway:defaultSchema}].[vwContactMethodConsentHistories] FROM [cdp_Developer]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwContactMethodConsentHistories] FROM [cdp_Integration]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwContactMethodConsentHistories] FROM [cdp_UI]
GRANT SELECT ON [${flyway:defaultSchema}].[vwContactMethodConsentHistories] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* spCreate SQL for MJ_BizApps_Common: Contact Method Consent Histories */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Contact Method Consent Histories
-- Item: spCreateContactMethodConsentHistory
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- CREATE PROCEDURE FOR ContactMethodConsentHistory
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spCreateContactMethodConsentHistory]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spCreateContactMethodConsentHistory];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spCreateContactMethodConsentHistory]
    @ID uniqueidentifier = NULL,
    @ContactMethodConsentID uniqueidentifier,
    @NewConsentStatus nvarchar(20),
    @ConsentStatusAt datetimeoffset,
    @ConsentSource nvarchar(50) = NULL,
    @RecordedByUserID_Clear bit = 0,
    @RecordedByUserID uniqueidentifier = NULL,
    @ConsentDetails_Clear bit = 0,
    @ConsentDetails nvarchar(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @InsertedRow TABLE ([ID] UNIQUEIDENTIFIER)

    IF @ID IS NOT NULL
    BEGIN
        -- User provided a value, use it
        INSERT INTO [${flyway:defaultSchema}].[ContactMethodConsentHistory]
            (
                [ID],
                [ContactMethodConsentID],
                [NewConsentStatus],
                [ConsentStatusAt],
                [ConsentSource],
                [RecordedByUserID],
                [ConsentDetails]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @ID,
                @ContactMethodConsentID,
                @NewConsentStatus,
                @ConsentStatusAt,
                ISNULL(@ConsentSource, 'Staff'),
                CASE WHEN @RecordedByUserID_Clear = 1 THEN NULL ELSE ISNULL(@RecordedByUserID, NULL) END,
                CASE WHEN @ConsentDetails_Clear = 1 THEN NULL ELSE ISNULL(@ConsentDetails, NULL) END
            )
    END
    ELSE
    BEGIN
        -- No value provided, let database use its default (e.g., NEWSEQUENTIALID())
        INSERT INTO [${flyway:defaultSchema}].[ContactMethodConsentHistory]
            (
                [ContactMethodConsentID],
                [NewConsentStatus],
                [ConsentStatusAt],
                [ConsentSource],
                [RecordedByUserID],
                [ConsentDetails]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @ContactMethodConsentID,
                @NewConsentStatus,
                @ConsentStatusAt,
                ISNULL(@ConsentSource, 'Staff'),
                CASE WHEN @RecordedByUserID_Clear = 1 THEN NULL ELSE ISNULL(@RecordedByUserID, NULL) END,
                CASE WHEN @ConsentDetails_Clear = 1 THEN NULL ELSE ISNULL(@ConsentDetails, NULL) END
            )
    END
    -- return the new record from the base view, which might have some calculated fields
    DECLARE @__mj_InsertedID UNIQUEIDENTIFIER = (SELECT TOP (1) [ID] FROM @InsertedRow);
    SELECT * FROM [${flyway:defaultSchema}].[vwContactMethodConsentHistories] WHERE [ID] = @__mj_InsertedID
END
GO
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateContactMethodConsentHistory] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateContactMethodConsentHistory] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateContactMethodConsentHistory] TO [cdp_Developer], [cdp_Integration];

/* spCreate Permissions for MJ_BizApps_Common: Contact Method Consent Histories */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateContactMethodConsentHistory] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateContactMethodConsentHistory] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateContactMethodConsentHistory] TO [cdp_Developer], [cdp_Integration];

/* spUpdate SQL for MJ_BizApps_Common: Contact Method Consent Histories */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Contact Method Consent Histories
-- Item: spUpdateContactMethodConsentHistory
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- UPDATE PROCEDURE FOR ContactMethodConsentHistory
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spUpdateContactMethodConsentHistory]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spUpdateContactMethodConsentHistory];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spUpdateContactMethodConsentHistory]
    @ID uniqueidentifier,
    @ContactMethodConsentID uniqueidentifier = NULL,
    @NewConsentStatus nvarchar(20) = NULL,
    @ConsentStatusAt datetimeoffset = NULL,
    @ConsentSource nvarchar(50) = NULL,
    @RecordedByUserID_Clear bit = 0,
    @RecordedByUserID uniqueidentifier = NULL,
    @ConsentDetails_Clear bit = 0,
    @ConsentDetails nvarchar(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE
        [${flyway:defaultSchema}].[ContactMethodConsentHistory]
    SET
        [ContactMethodConsentID] = ISNULL(@ContactMethodConsentID, [ContactMethodConsentID]),
        [NewConsentStatus] = ISNULL(@NewConsentStatus, [NewConsentStatus]),
        [ConsentStatusAt] = ISNULL(@ConsentStatusAt, [ConsentStatusAt]),
        [ConsentSource] = ISNULL(@ConsentSource, [ConsentSource]),
        [RecordedByUserID] = CASE WHEN @RecordedByUserID_Clear = 1 THEN NULL ELSE ISNULL(@RecordedByUserID, [RecordedByUserID]) END,
        [ConsentDetails] = CASE WHEN @ConsentDetails_Clear = 1 THEN NULL ELSE ISNULL(@ConsentDetails, [ConsentDetails]) END,
        [__mj_UpdatedAt] = GETUTCDATE()
    WHERE
        [ID] = @ID

    -- Check if the update was successful
    IF @@ROWCOUNT = 0
        -- Nothing was updated, return no rows, but column structure from base view intact, semantically correct this way.
        SELECT TOP 0 * FROM [${flyway:defaultSchema}].[vwContactMethodConsentHistories] WHERE 1=0
    ELSE
        -- Return the updated record so the caller can see the updated values and any calculated fields
        SELECT
                                        *
                                    FROM
                                        [${flyway:defaultSchema}].[vwContactMethodConsentHistories]
                                    WHERE
                                        [ID] = @ID
                                    
END
GO

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateContactMethodConsentHistory] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateContactMethodConsentHistory] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateContactMethodConsentHistory] TO [cdp_Developer], [cdp_Integration]
GO

------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the ContactMethodConsentHistory table
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[trgUpdateContactMethodConsentHistory]', 'TR') IS NOT NULL
    DROP TRIGGER [${flyway:defaultSchema}].[trgUpdateContactMethodConsentHistory];
GO
CREATE TRIGGER [${flyway:defaultSchema}].trgUpdateContactMethodConsentHistory
ON [${flyway:defaultSchema}].[ContactMethodConsentHistory]
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE([__mj_UpdatedAt])
    BEGIN
        UPDATE
            [${flyway:defaultSchema}].[ContactMethodConsentHistory]
        SET
            __mj_UpdatedAt = GETUTCDATE()
        FROM
            [${flyway:defaultSchema}].[ContactMethodConsentHistory] AS _organicTable
        INNER JOIN
            INSERTED AS I ON
            _organicTable.[ID] = I.[ID];
    END
END;
GO

/* spUpdate Permissions for MJ_BizApps_Common: Contact Method Consent Histories */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateContactMethodConsentHistory] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateContactMethodConsentHistory] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateContactMethodConsentHistory] TO [cdp_Developer], [cdp_Integration];

/* spDelete SQL for MJ_BizApps_Common: Contact Method Consent Histories */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Contact Method Consent Histories
-- Item: spDeleteContactMethodConsentHistory
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- DELETE PROCEDURE FOR ContactMethodConsentHistory
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spDeleteContactMethodConsentHistory]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spDeleteContactMethodConsentHistory];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spDeleteContactMethodConsentHistory]
    @ID uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;

    DELETE FROM
        [${flyway:defaultSchema}].[ContactMethodConsentHistory]
    WHERE
        [ID] = @ID


    -- Check if the delete was successful
    IF @@ROWCOUNT = 0
        SELECT NULL AS [ID] -- Return NULL for all primary key fields to indicate no record was deleted
    ELSE
        SELECT @ID AS [ID] -- Return the primary key values to indicate we successfully deleted the record
END
GO
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteContactMethodConsentHistory] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteContactMethodConsentHistory] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeleteContactMethodConsentHistory] TO [cdp_Developer], [cdp_Integration];

/* spDelete Permissions for MJ_BizApps_Common: Contact Method Consent Histories */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteContactMethodConsentHistory] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteContactMethodConsentHistory] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeleteContactMethodConsentHistory] TO [cdp_Developer], [cdp_Integration];

/* Index for Foreign Keys for ContactMethodConsent */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Contact Method Consents
-- Item: Index for Foreign Keys
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------
-- Index for foreign key ContactMethodID in table ContactMethodConsent
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_ContactMethodConsent_ContactMethodID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[ContactMethodConsent]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[ContactMethodConsent]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'ContactMethodID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_ContactMethodConsent_ContactMethodID ON [${flyway:defaultSchema}].[ContactMethodConsent] ([ContactMethodID]);

-- Index for foreign key ConsentPurposeID in table ContactMethodConsent
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_ContactMethodConsent_ConsentPurposeID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[ContactMethodConsent]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[ContactMethodConsent]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'ConsentPurposeID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_ContactMethodConsent_ConsentPurposeID ON [${flyway:defaultSchema}].[ContactMethodConsent] ([ConsentPurposeID]);

-- Index for foreign key RequestingOrganizationID in table ContactMethodConsent
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_ContactMethodConsent_RequestingOrganizationID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[ContactMethodConsent]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[ContactMethodConsent]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'RequestingOrganizationID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_ContactMethodConsent_RequestingOrganizationID ON [${flyway:defaultSchema}].[ContactMethodConsent] ([RequestingOrganizationID]);

/* Base View SQL for MJ_BizApps_Common: Contact Method Consents */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Contact Method Consents
-- Item: vwContactMethodConsents
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: Contact Method Consents
-----               SCHEMA:      ${flyway:defaultSchema}
-----               BASE TABLE:  ContactMethodConsent
-----               PRIMARY KEY: ID
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[vwContactMethodConsents]', 'V') IS NOT NULL
    DROP VIEW [${flyway:defaultSchema}].[vwContactMethodConsents];
GO

CREATE VIEW [${flyway:defaultSchema}].[vwContactMethodConsents]
AS
SELECT
    c.*,
    mjBizAppsCommonContactMethod_ContactMethodID.[Value] AS [ContactMethod],
    mjBizAppsCommonConsentPurpose_ConsentPurposeID.[Name] AS [ConsentPurpose],
    mjBizAppsCommonOrganization_RequestingOrganizationID.[Name] AS [RequestingOrganization]
FROM
    [${flyway:defaultSchema}].[ContactMethodConsent] AS c
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[ContactMethod] AS mjBizAppsCommonContactMethod_ContactMethodID
  ON
    [c].[ContactMethodID] = mjBizAppsCommonContactMethod_ContactMethodID.[ID]
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[ConsentPurpose] AS mjBizAppsCommonConsentPurpose_ConsentPurposeID
  ON
    [c].[ConsentPurposeID] = mjBizAppsCommonConsentPurpose_ConsentPurposeID.[ID]
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[Organization] AS mjBizAppsCommonOrganization_RequestingOrganizationID
  ON
    [c].[RequestingOrganizationID] = mjBizAppsCommonOrganization_RequestingOrganizationID.[ID]
GO
REVOKE SELECT ON [${flyway:defaultSchema}].[vwContactMethodConsents] FROM [cdp_Developer]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwContactMethodConsents] FROM [cdp_Integration]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwContactMethodConsents] FROM [cdp_UI]
GRANT SELECT ON [${flyway:defaultSchema}].[vwContactMethodConsents] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* Base View Permissions SQL for MJ_BizApps_Common: Contact Method Consents */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Contact Method Consents
-- Item: Permissions for vwContactMethodConsents
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

REVOKE SELECT ON [${flyway:defaultSchema}].[vwContactMethodConsents] FROM [cdp_Developer]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwContactMethodConsents] FROM [cdp_Integration]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwContactMethodConsents] FROM [cdp_UI]
GRANT SELECT ON [${flyway:defaultSchema}].[vwContactMethodConsents] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* spCreate SQL for MJ_BizApps_Common: Contact Method Consents */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Contact Method Consents
-- Item: spCreateContactMethodConsent
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- CREATE PROCEDURE FOR ContactMethodConsent
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spCreateContactMethodConsent]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spCreateContactMethodConsent];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spCreateContactMethodConsent]
    @ID uniqueidentifier = NULL,
    @ContactMethodID uniqueidentifier,
    @ConsentPurposeID_Clear bit = 0,
    @ConsentPurposeID uniqueidentifier = NULL,
    @RequestingOrganizationID_Clear bit = 0,
    @RequestingOrganizationID uniqueidentifier = NULL,
    @ConsentStatus nvarchar(20) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @InsertedRow TABLE ([ID] UNIQUEIDENTIFIER)

    IF @ID IS NOT NULL
    BEGIN
        -- User provided a value, use it
        INSERT INTO [${flyway:defaultSchema}].[ContactMethodConsent]
            (
                [ID],
                [ContactMethodID],
                [ConsentPurposeID],
                [RequestingOrganizationID],
                [ConsentStatus]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @ID,
                @ContactMethodID,
                CASE WHEN @ConsentPurposeID_Clear = 1 THEN NULL ELSE ISNULL(@ConsentPurposeID, NULL) END,
                CASE WHEN @RequestingOrganizationID_Clear = 1 THEN NULL ELSE ISNULL(@RequestingOrganizationID, NULL) END,
                ISNULL(@ConsentStatus, 'Not Specified')
            )
    END
    ELSE
    BEGIN
        -- No value provided, let database use its default (e.g., NEWSEQUENTIALID())
        INSERT INTO [${flyway:defaultSchema}].[ContactMethodConsent]
            (
                [ContactMethodID],
                [ConsentPurposeID],
                [RequestingOrganizationID],
                [ConsentStatus]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @ContactMethodID,
                CASE WHEN @ConsentPurposeID_Clear = 1 THEN NULL ELSE ISNULL(@ConsentPurposeID, NULL) END,
                CASE WHEN @RequestingOrganizationID_Clear = 1 THEN NULL ELSE ISNULL(@RequestingOrganizationID, NULL) END,
                ISNULL(@ConsentStatus, 'Not Specified')
            )
    END
    -- return the new record from the base view, which might have some calculated fields
    DECLARE @__mj_InsertedID UNIQUEIDENTIFIER = (SELECT TOP (1) [ID] FROM @InsertedRow);
    SELECT * FROM [${flyway:defaultSchema}].[vwContactMethodConsents] WHERE [ID] = @__mj_InsertedID
END
GO
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateContactMethodConsent] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateContactMethodConsent] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateContactMethodConsent] TO [cdp_Developer], [cdp_Integration];

/* spCreate Permissions for MJ_BizApps_Common: Contact Method Consents */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateContactMethodConsent] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateContactMethodConsent] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateContactMethodConsent] TO [cdp_Developer], [cdp_Integration];

/* spUpdate SQL for MJ_BizApps_Common: Contact Method Consents */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Contact Method Consents
-- Item: spUpdateContactMethodConsent
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- UPDATE PROCEDURE FOR ContactMethodConsent
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spUpdateContactMethodConsent]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spUpdateContactMethodConsent];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spUpdateContactMethodConsent]
    @ID uniqueidentifier,
    @ContactMethodID uniqueidentifier = NULL,
    @ConsentPurposeID_Clear bit = 0,
    @ConsentPurposeID uniqueidentifier = NULL,
    @RequestingOrganizationID_Clear bit = 0,
    @RequestingOrganizationID uniqueidentifier = NULL,
    @ConsentStatus nvarchar(20) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE
        [${flyway:defaultSchema}].[ContactMethodConsent]
    SET
        [ContactMethodID] = ISNULL(@ContactMethodID, [ContactMethodID]),
        [ConsentPurposeID] = CASE WHEN @ConsentPurposeID_Clear = 1 THEN NULL ELSE ISNULL(@ConsentPurposeID, [ConsentPurposeID]) END,
        [RequestingOrganizationID] = CASE WHEN @RequestingOrganizationID_Clear = 1 THEN NULL ELSE ISNULL(@RequestingOrganizationID, [RequestingOrganizationID]) END,
        [ConsentStatus] = ISNULL(@ConsentStatus, [ConsentStatus]),
        [__mj_UpdatedAt] = GETUTCDATE()
    WHERE
        [ID] = @ID

    -- Check if the update was successful
    IF @@ROWCOUNT = 0
        -- Nothing was updated, return no rows, but column structure from base view intact, semantically correct this way.
        SELECT TOP 0 * FROM [${flyway:defaultSchema}].[vwContactMethodConsents] WHERE 1=0
    ELSE
        -- Return the updated record so the caller can see the updated values and any calculated fields
        SELECT
                                        *
                                    FROM
                                        [${flyway:defaultSchema}].[vwContactMethodConsents]
                                    WHERE
                                        [ID] = @ID
                                    
END
GO

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateContactMethodConsent] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateContactMethodConsent] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateContactMethodConsent] TO [cdp_Developer], [cdp_Integration]
GO

------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the ContactMethodConsent table
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[trgUpdateContactMethodConsent]', 'TR') IS NOT NULL
    DROP TRIGGER [${flyway:defaultSchema}].[trgUpdateContactMethodConsent];
GO
CREATE TRIGGER [${flyway:defaultSchema}].trgUpdateContactMethodConsent
ON [${flyway:defaultSchema}].[ContactMethodConsent]
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE([__mj_UpdatedAt])
    BEGIN
        UPDATE
            [${flyway:defaultSchema}].[ContactMethodConsent]
        SET
            __mj_UpdatedAt = GETUTCDATE()
        FROM
            [${flyway:defaultSchema}].[ContactMethodConsent] AS _organicTable
        INNER JOIN
            INSERTED AS I ON
            _organicTable.[ID] = I.[ID];
    END
END;
GO

/* spUpdate Permissions for MJ_BizApps_Common: Contact Method Consents */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateContactMethodConsent] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateContactMethodConsent] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateContactMethodConsent] TO [cdp_Developer], [cdp_Integration];

/* spDelete SQL for MJ_BizApps_Common: Contact Method Consents */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Contact Method Consents
-- Item: spDeleteContactMethodConsent
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- DELETE PROCEDURE FOR ContactMethodConsent
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spDeleteContactMethodConsent]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spDeleteContactMethodConsent];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spDeleteContactMethodConsent]
    @ID uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;

    DELETE FROM
        [${flyway:defaultSchema}].[ContactMethodConsent]
    WHERE
        [ID] = @ID


    -- Check if the delete was successful
    IF @@ROWCOUNT = 0
        SELECT NULL AS [ID] -- Return NULL for all primary key fields to indicate no record was deleted
    ELSE
        SELECT @ID AS [ID] -- Return the primary key values to indicate we successfully deleted the record
END
GO
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteContactMethodConsent] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteContactMethodConsent] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeleteContactMethodConsent] TO [cdp_Developer], [cdp_Integration];

/* spDelete Permissions for MJ_BizApps_Common: Contact Method Consents */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteContactMethodConsent] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteContactMethodConsent] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeleteContactMethodConsent] TO [cdp_Developer], [cdp_Integration];

/* Base View SQL for MJ_BizApps_Common: Contact Methods */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Contact Methods
-- Item: vwContactMethods
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: Contact Methods
-----               SCHEMA:      ${flyway:defaultSchema}
-----               BASE TABLE:  ContactMethod
-----               PRIMARY KEY: ID
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[vwContactMethods]', 'V') IS NOT NULL
    DROP VIEW [${flyway:defaultSchema}].[vwContactMethods];
GO

CREATE VIEW [${flyway:defaultSchema}].[vwContactMethods]
AS
SELECT
    c.*,
    mjBizAppsCommonPerson_PersonID.[DisplayName] AS [Person],
    mjBizAppsCommonOrganization_OrganizationID.[Name] AS [Organization],
    mjBizAppsCommonContactType_ContactTypeID.[Name] AS [ContactType]
FROM
    [${flyway:defaultSchema}].[ContactMethod] AS c
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[Person] AS mjBizAppsCommonPerson_PersonID
  ON
    [c].[PersonID] = mjBizAppsCommonPerson_PersonID.[ID]
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[Organization] AS mjBizAppsCommonOrganization_OrganizationID
  ON
    [c].[OrganizationID] = mjBizAppsCommonOrganization_OrganizationID.[ID]
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[ContactType] AS mjBizAppsCommonContactType_ContactTypeID
  ON
    [c].[ContactTypeID] = mjBizAppsCommonContactType_ContactTypeID.[ID]
GO
REVOKE SELECT ON [${flyway:defaultSchema}].[vwContactMethods] FROM [cdp_Developer]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwContactMethods] FROM [cdp_Integration]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwContactMethods] FROM [cdp_UI]
GRANT SELECT ON [${flyway:defaultSchema}].[vwContactMethods] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* Base View Permissions SQL for MJ_BizApps_Common: Contact Methods */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Contact Methods
-- Item: Permissions for vwContactMethods
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

REVOKE SELECT ON [${flyway:defaultSchema}].[vwContactMethods] FROM [cdp_Developer]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwContactMethods] FROM [cdp_Integration]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwContactMethods] FROM [cdp_UI]
GRANT SELECT ON [${flyway:defaultSchema}].[vwContactMethods] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* spCreate SQL for MJ_BizApps_Common: Contact Methods */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Contact Methods
-- Item: spCreateContactMethod
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- CREATE PROCEDURE FOR ContactMethod
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spCreateContactMethod]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spCreateContactMethod];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spCreateContactMethod]
    @ID uniqueidentifier = NULL,
    @PersonID_Clear bit = 0,
    @PersonID uniqueidentifier = NULL,
    @OrganizationID_Clear bit = 0,
    @OrganizationID uniqueidentifier = NULL,
    @ContactTypeID uniqueidentifier,
    @Value nvarchar(500),
    @Label_Clear bit = 0,
    @Label nvarchar(100) = NULL,
    @IsPrimary bit = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @InsertedRow TABLE ([ID] UNIQUEIDENTIFIER)

    IF @ID IS NOT NULL
    BEGIN
        -- User provided a value, use it
        INSERT INTO [${flyway:defaultSchema}].[ContactMethod]
            (
                [ID],
                [PersonID],
                [OrganizationID],
                [ContactTypeID],
                [Value],
                [Label],
                [IsPrimary]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @ID,
                CASE WHEN @PersonID_Clear = 1 THEN NULL ELSE ISNULL(@PersonID, NULL) END,
                CASE WHEN @OrganizationID_Clear = 1 THEN NULL ELSE ISNULL(@OrganizationID, NULL) END,
                @ContactTypeID,
                @Value,
                CASE WHEN @Label_Clear = 1 THEN NULL ELSE ISNULL(@Label, NULL) END,
                ISNULL(@IsPrimary, 0)
            )
    END
    ELSE
    BEGIN
        -- No value provided, let database use its default (e.g., NEWSEQUENTIALID())
        INSERT INTO [${flyway:defaultSchema}].[ContactMethod]
            (
                [PersonID],
                [OrganizationID],
                [ContactTypeID],
                [Value],
                [Label],
                [IsPrimary]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                CASE WHEN @PersonID_Clear = 1 THEN NULL ELSE ISNULL(@PersonID, NULL) END,
                CASE WHEN @OrganizationID_Clear = 1 THEN NULL ELSE ISNULL(@OrganizationID, NULL) END,
                @ContactTypeID,
                @Value,
                CASE WHEN @Label_Clear = 1 THEN NULL ELSE ISNULL(@Label, NULL) END,
                ISNULL(@IsPrimary, 0)
            )
    END
    -- return the new record from the base view, which might have some calculated fields
    DECLARE @__mj_InsertedID UNIQUEIDENTIFIER = (SELECT TOP (1) [ID] FROM @InsertedRow);
    SELECT * FROM [${flyway:defaultSchema}].[vwContactMethods] WHERE [ID] = @__mj_InsertedID
END
GO
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateContactMethod] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateContactMethod] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateContactMethod] TO [cdp_Developer], [cdp_Integration];

/* spCreate Permissions for MJ_BizApps_Common: Contact Methods */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateContactMethod] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateContactMethod] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateContactMethod] TO [cdp_Developer], [cdp_Integration];

/* spUpdate SQL for MJ_BizApps_Common: Contact Methods */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Contact Methods
-- Item: spUpdateContactMethod
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- UPDATE PROCEDURE FOR ContactMethod
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spUpdateContactMethod]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spUpdateContactMethod];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spUpdateContactMethod]
    @ID uniqueidentifier,
    @PersonID_Clear bit = 0,
    @PersonID uniqueidentifier = NULL,
    @OrganizationID_Clear bit = 0,
    @OrganizationID uniqueidentifier = NULL,
    @ContactTypeID uniqueidentifier = NULL,
    @Value nvarchar(500) = NULL,
    @Label_Clear bit = 0,
    @Label nvarchar(100) = NULL,
    @IsPrimary bit = NULL
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE
        [${flyway:defaultSchema}].[ContactMethod]
    SET
        [PersonID] = CASE WHEN @PersonID_Clear = 1 THEN NULL ELSE ISNULL(@PersonID, [PersonID]) END,
        [OrganizationID] = CASE WHEN @OrganizationID_Clear = 1 THEN NULL ELSE ISNULL(@OrganizationID, [OrganizationID]) END,
        [ContactTypeID] = ISNULL(@ContactTypeID, [ContactTypeID]),
        [Value] = ISNULL(@Value, [Value]),
        [Label] = CASE WHEN @Label_Clear = 1 THEN NULL ELSE ISNULL(@Label, [Label]) END,
        [IsPrimary] = ISNULL(@IsPrimary, [IsPrimary]),
        [__mj_UpdatedAt] = GETUTCDATE()
    WHERE
        [ID] = @ID

    -- Check if the update was successful
    IF @@ROWCOUNT = 0
        -- Nothing was updated, return no rows, but column structure from base view intact, semantically correct this way.
        SELECT TOP 0 * FROM [${flyway:defaultSchema}].[vwContactMethods] WHERE 1=0
    ELSE
        -- Return the updated record so the caller can see the updated values and any calculated fields
        SELECT
                                        *
                                    FROM
                                        [${flyway:defaultSchema}].[vwContactMethods]
                                    WHERE
                                        [ID] = @ID
                                    
END
GO

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateContactMethod] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateContactMethod] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateContactMethod] TO [cdp_Developer], [cdp_Integration]
GO

------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the ContactMethod table
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[trgUpdateContactMethod]', 'TR') IS NOT NULL
    DROP TRIGGER [${flyway:defaultSchema}].[trgUpdateContactMethod];
GO
CREATE TRIGGER [${flyway:defaultSchema}].trgUpdateContactMethod
ON [${flyway:defaultSchema}].[ContactMethod]
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE([__mj_UpdatedAt])
    BEGIN
        UPDATE
            [${flyway:defaultSchema}].[ContactMethod]
        SET
            __mj_UpdatedAt = GETUTCDATE()
        FROM
            [${flyway:defaultSchema}].[ContactMethod] AS _organicTable
        INNER JOIN
            INSERTED AS I ON
            _organicTable.[ID] = I.[ID];
    END
END;
GO

/* spUpdate Permissions for MJ_BizApps_Common: Contact Methods */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateContactMethod] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateContactMethod] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateContactMethod] TO [cdp_Developer], [cdp_Integration];

/* spDelete SQL for MJ_BizApps_Common: Contact Methods */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Contact Methods
-- Item: spDeleteContactMethod
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- DELETE PROCEDURE FOR ContactMethod
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spDeleteContactMethod]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spDeleteContactMethod];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spDeleteContactMethod]
    @ID uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;

    DELETE FROM
        [${flyway:defaultSchema}].[ContactMethod]
    WHERE
        [ID] = @ID


    -- Check if the delete was successful
    IF @@ROWCOUNT = 0
        SELECT NULL AS [ID] -- Return NULL for all primary key fields to indicate no record was deleted
    ELSE
        SELECT @ID AS [ID] -- Return the primary key values to indicate we successfully deleted the record
END
GO
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteContactMethod] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeleteContactMethod] TO [cdp_Integration];

/* spDelete Permissions for MJ_BizApps_Common: Contact Methods */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteContactMethod] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeleteContactMethod] TO [cdp_Integration];

/* spCreate SQL for MJ_BizApps_Common: Contact Types */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Contact Types
-- Item: spCreateContactType
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- CREATE PROCEDURE FOR ContactType
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spCreateContactType]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spCreateContactType];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spCreateContactType]
    @ID uniqueidentifier = NULL,
    @Name nvarchar(100),
    @Description_Clear bit = 0,
    @Description nvarchar(MAX) = NULL,
    @IconClass_Clear bit = 0,
    @IconClass nvarchar(100) = NULL,
    @DisplayRank int = NULL,
    @IsActive bit = NULL,
    @CommunicationBaseMessageTypeID_Clear bit = 0,
    @CommunicationBaseMessageTypeID uniqueidentifier = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @InsertedRow TABLE ([ID] UNIQUEIDENTIFIER)

    IF @ID IS NOT NULL
    BEGIN
        -- User provided a value, use it
        INSERT INTO [${flyway:defaultSchema}].[ContactType]
            (
                [ID],
                [Name],
                [Description],
                [IconClass],
                [DisplayRank],
                [IsActive],
                [CommunicationBaseMessageTypeID]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @ID,
                @Name,
                CASE WHEN @Description_Clear = 1 THEN NULL ELSE ISNULL(@Description, NULL) END,
                CASE WHEN @IconClass_Clear = 1 THEN NULL ELSE ISNULL(@IconClass, NULL) END,
                ISNULL(@DisplayRank, 100),
                ISNULL(@IsActive, 1),
                CASE WHEN @CommunicationBaseMessageTypeID_Clear = 1 THEN NULL ELSE ISNULL(@CommunicationBaseMessageTypeID, NULL) END
            )
    END
    ELSE
    BEGIN
        -- No value provided, let database use its default (e.g., NEWSEQUENTIALID())
        INSERT INTO [${flyway:defaultSchema}].[ContactType]
            (
                [Name],
                [Description],
                [IconClass],
                [DisplayRank],
                [IsActive],
                [CommunicationBaseMessageTypeID]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @Name,
                CASE WHEN @Description_Clear = 1 THEN NULL ELSE ISNULL(@Description, NULL) END,
                CASE WHEN @IconClass_Clear = 1 THEN NULL ELSE ISNULL(@IconClass, NULL) END,
                ISNULL(@DisplayRank, 100),
                ISNULL(@IsActive, 1),
                CASE WHEN @CommunicationBaseMessageTypeID_Clear = 1 THEN NULL ELSE ISNULL(@CommunicationBaseMessageTypeID, NULL) END
            )
    END
    -- return the new record from the base view, which might have some calculated fields
    DECLARE @__mj_InsertedID UNIQUEIDENTIFIER = (SELECT TOP (1) [ID] FROM @InsertedRow);
    SELECT * FROM [${flyway:defaultSchema}].[vwContactTypes] WHERE [ID] = @__mj_InsertedID
END
GO
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateContactType] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateContactType] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateContactType] TO [cdp_Developer], [cdp_Integration];

/* spCreate Permissions for MJ_BizApps_Common: Contact Types */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateContactType] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateContactType] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateContactType] TO [cdp_Developer], [cdp_Integration];

/* Index for Foreign Keys for JobFunction */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Job Functions
-- Item: Index for Foreign Keys
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------;

/* Base View SQL for MJ_BizApps_Common: Job Functions */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Job Functions
-- Item: vwJobFunctions
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: Job Functions
-----               SCHEMA:      ${flyway:defaultSchema}
-----               BASE TABLE:  JobFunction
-----               PRIMARY KEY: ID
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[vwJobFunctions]', 'V') IS NOT NULL
    DROP VIEW [${flyway:defaultSchema}].[vwJobFunctions];
GO

CREATE VIEW [${flyway:defaultSchema}].[vwJobFunctions]
AS
SELECT
    j.*
FROM
    [${flyway:defaultSchema}].[JobFunction] AS j
GO
REVOKE SELECT ON [${flyway:defaultSchema}].[vwJobFunctions] FROM [cdp_Developer]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwJobFunctions] FROM [cdp_Integration]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwJobFunctions] FROM [cdp_UI]
GRANT SELECT ON [${flyway:defaultSchema}].[vwJobFunctions] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* Base View Permissions SQL for MJ_BizApps_Common: Job Functions */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Job Functions
-- Item: Permissions for vwJobFunctions
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

REVOKE SELECT ON [${flyway:defaultSchema}].[vwJobFunctions] FROM [cdp_Developer]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwJobFunctions] FROM [cdp_Integration]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwJobFunctions] FROM [cdp_UI]
GRANT SELECT ON [${flyway:defaultSchema}].[vwJobFunctions] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* spCreate SQL for MJ_BizApps_Common: Job Functions */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Job Functions
-- Item: spCreateJobFunction
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- CREATE PROCEDURE FOR JobFunction
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spCreateJobFunction]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spCreateJobFunction];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spCreateJobFunction]
    @ID uniqueidentifier = NULL,
    @Name nvarchar(100),
    @Description_Clear bit = 0,
    @Description nvarchar(MAX) = NULL,
    @Sequence int = NULL,
    @Status nvarchar(20) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @InsertedRow TABLE ([ID] UNIQUEIDENTIFIER)

    IF @ID IS NOT NULL
    BEGIN
        -- User provided a value, use it
        INSERT INTO [${flyway:defaultSchema}].[JobFunction]
            (
                [ID],
                [Name],
                [Description],
                [Sequence],
                [Status]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @ID,
                @Name,
                CASE WHEN @Description_Clear = 1 THEN NULL ELSE ISNULL(@Description, NULL) END,
                ISNULL(@Sequence, 0),
                ISNULL(@Status, 'Active')
            )
    END
    ELSE
    BEGIN
        -- No value provided, let database use its default (e.g., NEWSEQUENTIALID())
        INSERT INTO [${flyway:defaultSchema}].[JobFunction]
            (
                [Name],
                [Description],
                [Sequence],
                [Status]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @Name,
                CASE WHEN @Description_Clear = 1 THEN NULL ELSE ISNULL(@Description, NULL) END,
                ISNULL(@Sequence, 0),
                ISNULL(@Status, 'Active')
            )
    END
    -- return the new record from the base view, which might have some calculated fields
    DECLARE @__mj_InsertedID UNIQUEIDENTIFIER = (SELECT TOP (1) [ID] FROM @InsertedRow);
    SELECT * FROM [${flyway:defaultSchema}].[vwJobFunctions] WHERE [ID] = @__mj_InsertedID
END
GO
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateJobFunction] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateJobFunction] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateJobFunction] TO [cdp_Developer], [cdp_Integration];

/* spCreate Permissions for MJ_BizApps_Common: Job Functions */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateJobFunction] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateJobFunction] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateJobFunction] TO [cdp_Developer], [cdp_Integration];

/* spUpdate SQL for MJ_BizApps_Common: Job Functions */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Job Functions
-- Item: spUpdateJobFunction
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- UPDATE PROCEDURE FOR JobFunction
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spUpdateJobFunction]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spUpdateJobFunction];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spUpdateJobFunction]
    @ID uniqueidentifier,
    @Name nvarchar(100) = NULL,
    @Description_Clear bit = 0,
    @Description nvarchar(MAX) = NULL,
    @Sequence int = NULL,
    @Status nvarchar(20) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE
        [${flyway:defaultSchema}].[JobFunction]
    SET
        [Name] = ISNULL(@Name, [Name]),
        [Description] = CASE WHEN @Description_Clear = 1 THEN NULL ELSE ISNULL(@Description, [Description]) END,
        [Sequence] = ISNULL(@Sequence, [Sequence]),
        [Status] = ISNULL(@Status, [Status]),
        [__mj_UpdatedAt] = GETUTCDATE()
    WHERE
        [ID] = @ID

    -- Check if the update was successful
    IF @@ROWCOUNT = 0
        -- Nothing was updated, return no rows, but column structure from base view intact, semantically correct this way.
        SELECT TOP 0 * FROM [${flyway:defaultSchema}].[vwJobFunctions] WHERE 1=0
    ELSE
        -- Return the updated record so the caller can see the updated values and any calculated fields
        SELECT
                                        *
                                    FROM
                                        [${flyway:defaultSchema}].[vwJobFunctions]
                                    WHERE
                                        [ID] = @ID
                                    
END
GO

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateJobFunction] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateJobFunction] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateJobFunction] TO [cdp_Developer], [cdp_Integration]
GO

------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the JobFunction table
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[trgUpdateJobFunction]', 'TR') IS NOT NULL
    DROP TRIGGER [${flyway:defaultSchema}].[trgUpdateJobFunction];
GO
CREATE TRIGGER [${flyway:defaultSchema}].trgUpdateJobFunction
ON [${flyway:defaultSchema}].[JobFunction]
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE([__mj_UpdatedAt])
    BEGIN
        UPDATE
            [${flyway:defaultSchema}].[JobFunction]
        SET
            __mj_UpdatedAt = GETUTCDATE()
        FROM
            [${flyway:defaultSchema}].[JobFunction] AS _organicTable
        INNER JOIN
            INSERTED AS I ON
            _organicTable.[ID] = I.[ID];
    END
END;
GO

/* spUpdate Permissions for MJ_BizApps_Common: Job Functions */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateJobFunction] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateJobFunction] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateJobFunction] TO [cdp_Developer], [cdp_Integration];

/* spDelete SQL for MJ_BizApps_Common: Job Functions */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Job Functions
-- Item: spDeleteJobFunction
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- DELETE PROCEDURE FOR JobFunction
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spDeleteJobFunction]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spDeleteJobFunction];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spDeleteJobFunction]
    @ID uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;

    DELETE FROM
        [${flyway:defaultSchema}].[JobFunction]
    WHERE
        [ID] = @ID


    -- Check if the delete was successful
    IF @@ROWCOUNT = 0
        SELECT NULL AS [ID] -- Return NULL for all primary key fields to indicate no record was deleted
    ELSE
        SELECT @ID AS [ID] -- Return the primary key values to indicate we successfully deleted the record
END
GO
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteJobFunction] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteJobFunction] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeleteJobFunction] TO [cdp_Developer], [cdp_Integration];

/* spDelete Permissions for MJ_BizApps_Common: Job Functions */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteJobFunction] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteJobFunction] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeleteJobFunction] TO [cdp_Developer], [cdp_Integration];

/* spCreate SQL for MJ_BizApps_Common: Organization Types */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Organization Types
-- Item: spCreateOrganizationType
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- CREATE PROCEDURE FOR OrganizationType
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spCreateOrganizationType]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spCreateOrganizationType];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spCreateOrganizationType]
    @ID uniqueidentifier = NULL,
    @Name nvarchar(100),
    @Description_Clear bit = 0,
    @Description nvarchar(MAX) = NULL,
    @IconClass_Clear bit = 0,
    @IconClass nvarchar(100) = NULL,
    @DisplayRank int = NULL,
    @IsActive bit = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @InsertedRow TABLE ([ID] UNIQUEIDENTIFIER)

    IF @ID IS NOT NULL
    BEGIN
        -- User provided a value, use it
        INSERT INTO [${flyway:defaultSchema}].[OrganizationType]
            (
                [ID],
                [Name],
                [Description],
                [IconClass],
                [DisplayRank],
                [IsActive]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @ID,
                @Name,
                CASE WHEN @Description_Clear = 1 THEN NULL ELSE ISNULL(@Description, NULL) END,
                CASE WHEN @IconClass_Clear = 1 THEN NULL ELSE ISNULL(@IconClass, NULL) END,
                ISNULL(@DisplayRank, 100),
                ISNULL(@IsActive, 1)
            )
    END
    ELSE
    BEGIN
        -- No value provided, let database use its default (e.g., NEWSEQUENTIALID())
        INSERT INTO [${flyway:defaultSchema}].[OrganizationType]
            (
                [Name],
                [Description],
                [IconClass],
                [DisplayRank],
                [IsActive]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @Name,
                CASE WHEN @Description_Clear = 1 THEN NULL ELSE ISNULL(@Description, NULL) END,
                CASE WHEN @IconClass_Clear = 1 THEN NULL ELSE ISNULL(@IconClass, NULL) END,
                ISNULL(@DisplayRank, 100),
                ISNULL(@IsActive, 1)
            )
    END
    -- return the new record from the base view, which might have some calculated fields
    DECLARE @__mj_InsertedID UNIQUEIDENTIFIER = (SELECT TOP (1) [ID] FROM @InsertedRow);
    SELECT * FROM [${flyway:defaultSchema}].[vwOrganizationTypes] WHERE [ID] = @__mj_InsertedID
END
GO
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateOrganizationType] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateOrganizationType] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateOrganizationType] TO [cdp_Developer], [cdp_Integration];

/* spCreate Permissions for MJ_BizApps_Common: Organization Types */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateOrganizationType] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateOrganizationType] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateOrganizationType] TO [cdp_Developer], [cdp_Integration];

/* Index for Foreign Keys for Organization */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Organizations
-- Item: Index for Foreign Keys
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------
-- Index for foreign key OrganizationTypeID in table Organization
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_Organization_OrganizationTypeID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[Organization]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[Organization]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'OrganizationTypeID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_Organization_OrganizationTypeID ON [${flyway:defaultSchema}].[Organization] ([OrganizationTypeID]);

-- Index for foreign key ParentID in table Organization
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_Organization_ParentID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[Organization]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[Organization]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'ParentID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_Organization_ParentID ON [${flyway:defaultSchema}].[Organization] ([ParentID]);

-- Index for foreign key LinkedCompanyID in table Organization
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_Organization_LinkedCompanyID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[Organization]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[Organization]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'LinkedCompanyID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_Organization_LinkedCompanyID ON [${flyway:defaultSchema}].[Organization] ([LinkedCompanyID]);

/* Hierarchy Metadata Function SQL for MJ_BizApps_Common: Organizations.ParentID */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Organizations
-- Item: fnOrganizationParentID_GetHierarchyMeta
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------
------------------------------------------------------------
----- HIERARCHY METADATA FUNCTION FOR: [Organization].[ParentID]
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[fnOrganizationParentID_GetHierarchyMeta]', 'IF') IS NOT NULL
    DROP FUNCTION [${flyway:defaultSchema}].[fnOrganizationParentID_GetHierarchyMeta];
GO

CREATE FUNCTION [${flyway:defaultSchema}].[fnOrganizationParentID_GetHierarchyMeta]
(
    @RecordID uniqueidentifier,
    @ParentID uniqueidentifier
)
RETURNS TABLE
AS
RETURN
(
    WITH CTE_Ancestors AS (
        SELECT
            [ID],
            [ParentID],
            0 AS [Depth],
            CAST('/' + CAST([ID] AS NVARCHAR(36)) + '/' AS NVARCHAR(MAX)) AS [Path]
        FROM
            [${flyway:defaultSchema}].[Organization]
        WHERE
            [ID] = @RecordID

        UNION ALL

        SELECT
            p.[ID],
            p.[ParentID],
            c.[Depth] + 1 AS [Depth],
            CAST('/' + CAST(p.[ID] AS NVARCHAR(36)) + c.[Path] AS NVARCHAR(MAX)) AS [Path]
        FROM
            [${flyway:defaultSchema}].[Organization] p
        INNER JOIN
            CTE_Ancestors c ON p.[ID] = c.[ParentID]
        WHERE
            c.[Depth] < 100
    )
    SELECT TOP 1
        a.[ID] AS [RootID],
        a.[Depth] AS [Depth],
        a.[Path] AS [Path],
        CAST(CASE WHEN ch.[ChildCount] > 0 THEN 0 ELSE 1 END AS BIT) AS [IsLeaf],
        ch.[ChildCount] AS [ChildCount]
    FROM
        CTE_Ancestors a
    OUTER APPLY (
        SELECT COUNT(1) AS [ChildCount]
        FROM [${flyway:defaultSchema}].[Organization]
        WHERE [ParentID] = @RecordID
    ) ch
    WHERE
        a.[ParentID] IS NULL OR @ParentID IS NULL
    ORDER BY
        a.[Depth] DESC
);
GO

/* Descendants Traversal Function SQL for MJ_BizApps_Common: Organizations.ParentID */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Organizations
-- Item: fnOrganizationParentID_GetDescendants
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------
------------------------------------------------------------
----- DESCENDANTS FUNCTION FOR: [Organization].[ParentID]
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[fnOrganizationParentID_GetDescendants]', 'IF') IS NOT NULL
    DROP FUNCTION [${flyway:defaultSchema}].[fnOrganizationParentID_GetDescendants];
GO

CREATE FUNCTION [${flyway:defaultSchema}].[fnOrganizationParentID_GetDescendants]
(
    @RootID uniqueidentifier,
    @MaxDepth INT = NULL
)
RETURNS TABLE
AS
RETURN
(
    WITH CTE_Descendants AS (
        SELECT
            [ID],
            [ParentID],
            0 AS [RelativeDepth],
            CAST('/' + CAST([ID] AS NVARCHAR(36)) + '/' AS NVARCHAR(MAX)) AS [Path]
        FROM
            [${flyway:defaultSchema}].[Organization]
        WHERE
            [ID] = @RootID

        UNION ALL

        SELECT
            c.[ID],
            c.[ParentID],
            p.[RelativeDepth] + 1 AS [RelativeDepth],
            CAST(p.[Path] + CAST(c.[ID] AS NVARCHAR(36)) + '/' AS NVARCHAR(MAX)) AS [Path]
        FROM
            [${flyway:defaultSchema}].[Organization] c
        INNER JOIN
            CTE_Descendants p ON c.[ParentID] = p.[ID]
        WHERE
            (@MaxDepth IS NULL OR p.[RelativeDepth] < @MaxDepth)
            AND p.[RelativeDepth] < 100
    )
    SELECT
        d.[ID] AS [ID],
        d.[RelativeDepth] AS [Depth],
        d.[Path],
        CAST(CASE WHEN EXISTS (SELECT 1 FROM [${flyway:defaultSchema}].[Organization] WHERE [ParentID] = d.[ID]) THEN 0 ELSE 1 END AS BIT) AS [IsLeaf],
        (SELECT COUNT(1) FROM [${flyway:defaultSchema}].[Organization] WHERE [ParentID] = d.[ID]) AS [ChildCount]
    FROM
        CTE_Descendants d
);
GO

/* Ancestors Traversal Function SQL for MJ_BizApps_Common: Organizations.ParentID */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Organizations
-- Item: fnOrganizationParentID_GetAncestors
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------
------------------------------------------------------------
----- ANCESTORS FUNCTION FOR: [Organization].[ParentID]
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[fnOrganizationParentID_GetAncestors]', 'IF') IS NOT NULL
    DROP FUNCTION [${flyway:defaultSchema}].[fnOrganizationParentID_GetAncestors];
GO

CREATE FUNCTION [${flyway:defaultSchema}].[fnOrganizationParentID_GetAncestors]
(
    @RecordID uniqueidentifier
)
RETURNS TABLE
AS
RETURN
(
    WITH CTE_Ancestors AS (
        SELECT
            [ID],
            [ParentID],
            0 AS [LevelUp],
            CAST('/' + CAST([ID] AS NVARCHAR(36)) + '/' AS NVARCHAR(MAX)) AS [Path]
        FROM
            [${flyway:defaultSchema}].[Organization]
        WHERE
            [ID] = @RecordID

        UNION ALL

        SELECT
            p.[ID],
            p.[ParentID],
            c.[LevelUp] + 1 AS [LevelUp],
            CAST('/' + CAST(p.[ID] AS NVARCHAR(36)) + c.[Path] AS NVARCHAR(MAX)) AS [Path]
        FROM
            [${flyway:defaultSchema}].[Organization] p
        INNER JOIN
            CTE_Ancestors c ON p.[ID] = c.[ParentID]
        WHERE
            c.[LevelUp] < 100
    )
    SELECT
        a.[ID] AS [ID],
        a.[LevelUp],
        a.[Path]
    FROM
        CTE_Ancestors a
);
GO

/* Root ID Function SQL for MJ_BizApps_Common: Organizations.ParentID */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Organizations
-- Item: fnOrganizationParentID_GetRootID
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------
------------------------------------------------------------
----- ROOT ID FUNCTION FOR: [Organization].[ParentID]
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[fnOrganizationParentID_GetRootID]', 'IF') IS NOT NULL
    DROP FUNCTION [${flyway:defaultSchema}].[fnOrganizationParentID_GetRootID];
GO

CREATE FUNCTION [${flyway:defaultSchema}].[fnOrganizationParentID_GetRootID]
(
    @RecordID uniqueidentifier,
    @ParentID uniqueidentifier
)
RETURNS TABLE
AS
RETURN
(
    WITH CTE_RootParent AS (
        SELECT
            [ID],
            [ParentID],
            [ID] AS [RootParentID],
            0 AS [Depth]
        FROM
            [${flyway:defaultSchema}].[Organization]
        WHERE
            [ID] = COALESCE(@ParentID, @RecordID)

        UNION ALL

        SELECT
            c.[ID],
            c.[ParentID],
            c.[ID] AS [RootParentID],
            p.[Depth] + 1 AS [Depth]
        FROM
            [${flyway:defaultSchema}].[Organization] c
        INNER JOIN
            CTE_RootParent p ON c.[ID] = p.[ParentID]
        WHERE
            p.[Depth] < 100
    )
    SELECT TOP 1
        [RootParentID] AS RootID
    FROM
        CTE_RootParent
    WHERE
        [ParentID] IS NULL
    ORDER BY
        [RootParentID]
);
GO

/* Base View SQL for MJ_BizApps_Common: Organizations */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Organizations
-- Item: vwOrganizationsGenerated
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: Organizations
-----               SCHEMA:      ${flyway:defaultSchema}
-----               BASE TABLE:  Organization
-----               PRIMARY KEY: ID
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[vwOrganizationsGenerated]', 'V') IS NOT NULL
    DROP VIEW [${flyway:defaultSchema}].[vwOrganizationsGenerated];
GO

CREATE VIEW [${flyway:defaultSchema}].[vwOrganizationsGenerated]
AS
SELECT
    o.*,
    mjBizAppsCommonOrganizationType_OrganizationTypeID.[Name] AS [OrganizationType],
    mjBizAppsCommonOrganization_ParentID.[Name] AS [Parent],
    MJCompany_LinkedCompanyID.[Name] AS [LinkedCompany],
    hier_ParentID.RootID AS [RootParentID],
    hier_ParentID.Depth AS [ParentIDDepth],
    hier_ParentID.Path AS [ParentIDPath],
    hier_ParentID.IsLeaf AS [ParentIDIsLeaf],
    hier_ParentID.ChildCount AS [ParentIDChildCount]
FROM
    [${flyway:defaultSchema}].[Organization] AS o
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[OrganizationType] AS mjBizAppsCommonOrganizationType_OrganizationTypeID
  ON
    [o].[OrganizationTypeID] = mjBizAppsCommonOrganizationType_OrganizationTypeID.[ID]
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[Organization] AS mjBizAppsCommonOrganization_ParentID
  ON
    [o].[ParentID] = mjBizAppsCommonOrganization_ParentID.[ID]
LEFT OUTER JOIN
    [${mjSchema}].[Company] AS MJCompany_LinkedCompanyID
  ON
    [o].[LinkedCompanyID] = MJCompany_LinkedCompanyID.[ID]
OUTER APPLY
    [${flyway:defaultSchema}].[fnOrganizationParentID_GetHierarchyMeta]([o].[ID], [o].[ParentID]) AS hier_ParentID
GO
IF OBJECT_ID('[${flyway:defaultSchema}].[vwOrganizations]', 'V') IS NOT NULL
BEGIN
    EXEC sp_executesql N'REVOKE SELECT ON [${flyway:defaultSchema}].[vwOrganizations] FROM [cdp_Developer]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwOrganizations] FROM [cdp_Integration]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwOrganizations] FROM [cdp_UI]
GRANT SELECT ON [${flyway:defaultSchema}].[vwOrganizations] TO [cdp_UI], [cdp_Developer], [cdp_Integration]';
END;

/* Refresh layered base view for MJ_BizApps_Common: Organizations after its inner view changed */
EXEC sp_refreshview '${flyway:defaultSchema}.vwOrganizationsGenerated';
IF OBJECT_ID('[${flyway:defaultSchema}].[vwOrganizations]', 'V') IS NOT NULL
BEGIN
    EXEC sp_executesql N'EXEC sp_refreshview ''${flyway:defaultSchema}.vwOrganizations'';';
END

GO

/* Base View Permissions SQL for MJ_BizApps_Common: Organizations */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Organizations
-- Item: Permissions for vwOrganizations
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

IF OBJECT_ID('[${flyway:defaultSchema}].[vwOrganizations]', 'V') IS NOT NULL
BEGIN
    EXEC sp_executesql N'REVOKE SELECT ON [${flyway:defaultSchema}].[vwOrganizations] FROM [cdp_Developer]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwOrganizations] FROM [cdp_Integration]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwOrganizations] FROM [cdp_UI]
GRANT SELECT ON [${flyway:defaultSchema}].[vwOrganizations] TO [cdp_UI], [cdp_Developer], [cdp_Integration]';
END;

/* spCreate SQL for MJ_BizApps_Common: Organizations */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Organizations
-- Item: spCreateOrganization
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- CREATE PROCEDURE FOR Organization
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spCreateOrganization]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spCreateOrganization];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spCreateOrganization]
    @ID uniqueidentifier = NULL,
    @Name nvarchar(255),
    @LegalName_Clear bit = 0,
    @LegalName nvarchar(255) = NULL,
    @OrganizationTypeID_Clear bit = 0,
    @OrganizationTypeID uniqueidentifier = NULL,
    @ParentID_Clear bit = 0,
    @ParentID uniqueidentifier = NULL,
    @Website_Clear bit = 0,
    @Website nvarchar(1000) = NULL,
    @LogoURL_Clear bit = 0,
    @LogoURL nvarchar(MAX) = NULL,
    @Description_Clear bit = 0,
    @Description nvarchar(MAX) = NULL,
    @Email_Clear bit = 0,
    @Email nvarchar(255) = NULL,
    @Phone_Clear bit = 0,
    @Phone nvarchar(50) = NULL,
    @FoundedDate_Clear bit = 0,
    @FoundedDate date = NULL,
    @TaxID_Clear bit = 0,
    @TaxID nvarchar(50) = NULL,
    @Status nvarchar(50) = NULL,
    @Acronym_Clear bit = 0,
    @Acronym nvarchar(20) = NULL,
    @LinkedCompanyID_Clear bit = 0,
    @LinkedCompanyID uniqueidentifier = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @InsertedRow TABLE ([ID] UNIQUEIDENTIFIER)

    IF @ID IS NOT NULL
    BEGIN
        -- User provided a value, use it
        INSERT INTO [${flyway:defaultSchema}].[Organization]
            (
                [ID],
                [Name],
                [LegalName],
                [OrganizationTypeID],
                [ParentID],
                [Website],
                [LogoURL],
                [Description],
                [Email],
                [Phone],
                [FoundedDate],
                [TaxID],
                [Status],
                [Acronym],
                [LinkedCompanyID]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @ID,
                @Name,
                CASE WHEN @LegalName_Clear = 1 THEN NULL ELSE ISNULL(@LegalName, NULL) END,
                CASE WHEN @OrganizationTypeID_Clear = 1 THEN NULL ELSE ISNULL(@OrganizationTypeID, NULL) END,
                CASE WHEN @ParentID_Clear = 1 THEN NULL ELSE ISNULL(@ParentID, NULL) END,
                CASE WHEN @Website_Clear = 1 THEN NULL ELSE ISNULL(@Website, NULL) END,
                CASE WHEN @LogoURL_Clear = 1 THEN NULL ELSE ISNULL(@LogoURL, NULL) END,
                CASE WHEN @Description_Clear = 1 THEN NULL ELSE ISNULL(@Description, NULL) END,
                CASE WHEN @Email_Clear = 1 THEN NULL ELSE ISNULL(@Email, NULL) END,
                CASE WHEN @Phone_Clear = 1 THEN NULL ELSE ISNULL(@Phone, NULL) END,
                CASE WHEN @FoundedDate_Clear = 1 THEN NULL ELSE ISNULL(@FoundedDate, NULL) END,
                CASE WHEN @TaxID_Clear = 1 THEN NULL ELSE ISNULL(@TaxID, NULL) END,
                ISNULL(@Status, 'Active'),
                CASE WHEN @Acronym_Clear = 1 THEN NULL ELSE ISNULL(@Acronym, NULL) END,
                CASE WHEN @LinkedCompanyID_Clear = 1 THEN NULL ELSE ISNULL(@LinkedCompanyID, NULL) END
            )
    END
    ELSE
    BEGIN
        -- No value provided, let database use its default (e.g., NEWSEQUENTIALID())
        INSERT INTO [${flyway:defaultSchema}].[Organization]
            (
                [Name],
                [LegalName],
                [OrganizationTypeID],
                [ParentID],
                [Website],
                [LogoURL],
                [Description],
                [Email],
                [Phone],
                [FoundedDate],
                [TaxID],
                [Status],
                [Acronym],
                [LinkedCompanyID]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @Name,
                CASE WHEN @LegalName_Clear = 1 THEN NULL ELSE ISNULL(@LegalName, NULL) END,
                CASE WHEN @OrganizationTypeID_Clear = 1 THEN NULL ELSE ISNULL(@OrganizationTypeID, NULL) END,
                CASE WHEN @ParentID_Clear = 1 THEN NULL ELSE ISNULL(@ParentID, NULL) END,
                CASE WHEN @Website_Clear = 1 THEN NULL ELSE ISNULL(@Website, NULL) END,
                CASE WHEN @LogoURL_Clear = 1 THEN NULL ELSE ISNULL(@LogoURL, NULL) END,
                CASE WHEN @Description_Clear = 1 THEN NULL ELSE ISNULL(@Description, NULL) END,
                CASE WHEN @Email_Clear = 1 THEN NULL ELSE ISNULL(@Email, NULL) END,
                CASE WHEN @Phone_Clear = 1 THEN NULL ELSE ISNULL(@Phone, NULL) END,
                CASE WHEN @FoundedDate_Clear = 1 THEN NULL ELSE ISNULL(@FoundedDate, NULL) END,
                CASE WHEN @TaxID_Clear = 1 THEN NULL ELSE ISNULL(@TaxID, NULL) END,
                ISNULL(@Status, 'Active'),
                CASE WHEN @Acronym_Clear = 1 THEN NULL ELSE ISNULL(@Acronym, NULL) END,
                CASE WHEN @LinkedCompanyID_Clear = 1 THEN NULL ELSE ISNULL(@LinkedCompanyID, NULL) END
            )
    END
    -- return the new record from the base view, which might have some calculated fields
    DECLARE @__mj_InsertedID UNIQUEIDENTIFIER = (SELECT TOP (1) [ID] FROM @InsertedRow);
    SELECT * FROM [${flyway:defaultSchema}].[vwOrganizations] WHERE [ID] = @__mj_InsertedID
END
GO
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateOrganization] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateOrganization] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateOrganization] TO [cdp_Developer], [cdp_Integration];

/* spCreate Permissions for MJ_BizApps_Common: Organizations */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateOrganization] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateOrganization] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateOrganization] TO [cdp_Developer], [cdp_Integration];

/* spUpdate SQL for MJ_BizApps_Common: Organizations */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Organizations
-- Item: spUpdateOrganization
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- UPDATE PROCEDURE FOR Organization
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spUpdateOrganization]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spUpdateOrganization];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spUpdateOrganization]
    @ID uniqueidentifier,
    @Name nvarchar(255) = NULL,
    @LegalName_Clear bit = 0,
    @LegalName nvarchar(255) = NULL,
    @OrganizationTypeID_Clear bit = 0,
    @OrganizationTypeID uniqueidentifier = NULL,
    @ParentID_Clear bit = 0,
    @ParentID uniqueidentifier = NULL,
    @Website_Clear bit = 0,
    @Website nvarchar(1000) = NULL,
    @LogoURL_Clear bit = 0,
    @LogoURL nvarchar(MAX) = NULL,
    @Description_Clear bit = 0,
    @Description nvarchar(MAX) = NULL,
    @Email_Clear bit = 0,
    @Email nvarchar(255) = NULL,
    @Phone_Clear bit = 0,
    @Phone nvarchar(50) = NULL,
    @FoundedDate_Clear bit = 0,
    @FoundedDate date = NULL,
    @TaxID_Clear bit = 0,
    @TaxID nvarchar(50) = NULL,
    @Status nvarchar(50) = NULL,
    @Acronym_Clear bit = 0,
    @Acronym nvarchar(20) = NULL,
    @LinkedCompanyID_Clear bit = 0,
    @LinkedCompanyID uniqueidentifier = NULL
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE
        [${flyway:defaultSchema}].[Organization]
    SET
        [Name] = ISNULL(@Name, [Name]),
        [LegalName] = CASE WHEN @LegalName_Clear = 1 THEN NULL ELSE ISNULL(@LegalName, [LegalName]) END,
        [OrganizationTypeID] = CASE WHEN @OrganizationTypeID_Clear = 1 THEN NULL ELSE ISNULL(@OrganizationTypeID, [OrganizationTypeID]) END,
        [ParentID] = CASE WHEN @ParentID_Clear = 1 THEN NULL ELSE ISNULL(@ParentID, [ParentID]) END,
        [Website] = CASE WHEN @Website_Clear = 1 THEN NULL ELSE ISNULL(@Website, [Website]) END,
        [LogoURL] = CASE WHEN @LogoURL_Clear = 1 THEN NULL ELSE ISNULL(@LogoURL, [LogoURL]) END,
        [Description] = CASE WHEN @Description_Clear = 1 THEN NULL ELSE ISNULL(@Description, [Description]) END,
        [Email] = CASE WHEN @Email_Clear = 1 THEN NULL ELSE ISNULL(@Email, [Email]) END,
        [Phone] = CASE WHEN @Phone_Clear = 1 THEN NULL ELSE ISNULL(@Phone, [Phone]) END,
        [FoundedDate] = CASE WHEN @FoundedDate_Clear = 1 THEN NULL ELSE ISNULL(@FoundedDate, [FoundedDate]) END,
        [TaxID] = CASE WHEN @TaxID_Clear = 1 THEN NULL ELSE ISNULL(@TaxID, [TaxID]) END,
        [Status] = ISNULL(@Status, [Status]),
        [Acronym] = CASE WHEN @Acronym_Clear = 1 THEN NULL ELSE ISNULL(@Acronym, [Acronym]) END,
        [LinkedCompanyID] = CASE WHEN @LinkedCompanyID_Clear = 1 THEN NULL ELSE ISNULL(@LinkedCompanyID, [LinkedCompanyID]) END,
        [__mj_UpdatedAt] = GETUTCDATE()
    WHERE
        [ID] = @ID

    -- Check if the update was successful
    IF @@ROWCOUNT = 0
        -- Nothing was updated, return no rows, but column structure from base view intact, semantically correct this way.
        SELECT TOP 0 * FROM [${flyway:defaultSchema}].[vwOrganizations] WHERE 1=0
    ELSE
        -- Return the updated record so the caller can see the updated values and any calculated fields
        SELECT
                                        *
                                    FROM
                                        [${flyway:defaultSchema}].[vwOrganizations]
                                    WHERE
                                        [ID] = @ID
                                    
END
GO

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateOrganization] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateOrganization] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateOrganization] TO [cdp_Developer], [cdp_Integration]
GO

------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the Organization table
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[trgUpdateOrganization]', 'TR') IS NOT NULL
    DROP TRIGGER [${flyway:defaultSchema}].[trgUpdateOrganization];
GO
CREATE TRIGGER [${flyway:defaultSchema}].trgUpdateOrganization
ON [${flyway:defaultSchema}].[Organization]
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE([__mj_UpdatedAt])
    BEGIN
        UPDATE
            [${flyway:defaultSchema}].[Organization]
        SET
            __mj_UpdatedAt = GETUTCDATE()
        FROM
            [${flyway:defaultSchema}].[Organization] AS _organicTable
        INNER JOIN
            INSERTED AS I ON
            _organicTable.[ID] = I.[ID];
    END
END;
GO

/* spUpdate Permissions for MJ_BizApps_Common: Organizations */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateOrganization] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateOrganization] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateOrganization] TO [cdp_Developer], [cdp_Integration];

/* spDelete SQL for MJ_BizApps_Common: Organizations */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Organizations
-- Item: spDeleteOrganization
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- DELETE PROCEDURE FOR Organization
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spDeleteOrganization]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spDeleteOrganization];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spDeleteOrganization]
    @ID uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;

    DELETE FROM
        [${flyway:defaultSchema}].[Organization]
    WHERE
        [ID] = @ID


    -- Check if the delete was successful
    IF @@ROWCOUNT = 0
        SELECT NULL AS [ID] -- Return NULL for all primary key fields to indicate no record was deleted
    ELSE
        SELECT @ID AS [ID] -- Return the primary key values to indicate we successfully deleted the record
END
GO
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteOrganization] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteOrganization] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeleteOrganization] TO [cdp_Integration];

/* spDelete Permissions for MJ_BizApps_Common: Organizations */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteOrganization] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteOrganization] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeleteOrganization] TO [cdp_Integration];

/* Index for Foreign Keys for Person */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: People
-- Item: Index for Foreign Keys
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------
-- Index for foreign key LinkedUserID in table Person
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_Person_LinkedUserID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[Person]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[Person]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'LinkedUserID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_Person_LinkedUserID ON [${flyway:defaultSchema}].[Person] ([LinkedUserID]);

-- Index for foreign key SeniorityLevelID in table Person
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_Person_SeniorityLevelID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[Person]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[Person]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'SeniorityLevelID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_Person_SeniorityLevelID ON [${flyway:defaultSchema}].[Person] ([SeniorityLevelID]);

-- Index for foreign key SupervisorPersonID in table Person
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_Person_SupervisorPersonID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[Person]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[Person]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'SupervisorPersonID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_Person_SupervisorPersonID ON [${flyway:defaultSchema}].[Person] ([SupervisorPersonID]);

/* Hierarchy Metadata Function SQL for MJ_BizApps_Common: People.SupervisorPersonID */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: People
-- Item: fnPersonSupervisorPersonID_GetHierarchyMeta
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------
------------------------------------------------------------
----- HIERARCHY METADATA FUNCTION FOR: [Person].[SupervisorPersonID]
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[fnPersonSupervisorPersonID_GetHierarchyMeta]', 'IF') IS NOT NULL
    DROP FUNCTION [${flyway:defaultSchema}].[fnPersonSupervisorPersonID_GetHierarchyMeta];
GO

CREATE FUNCTION [${flyway:defaultSchema}].[fnPersonSupervisorPersonID_GetHierarchyMeta]
(
    @RecordID uniqueidentifier,
    @ParentID uniqueidentifier
)
RETURNS TABLE
AS
RETURN
(
    WITH CTE_Ancestors AS (
        SELECT
            [ID],
            [SupervisorPersonID],
            0 AS [Depth],
            CAST('/' + CAST([ID] AS NVARCHAR(36)) + '/' AS NVARCHAR(MAX)) AS [Path]
        FROM
            [${flyway:defaultSchema}].[Person]
        WHERE
            [ID] = @RecordID

        UNION ALL

        SELECT
            p.[ID],
            p.[SupervisorPersonID],
            c.[Depth] + 1 AS [Depth],
            CAST('/' + CAST(p.[ID] AS NVARCHAR(36)) + c.[Path] AS NVARCHAR(MAX)) AS [Path]
        FROM
            [${flyway:defaultSchema}].[Person] p
        INNER JOIN
            CTE_Ancestors c ON p.[ID] = c.[SupervisorPersonID]
        WHERE
            c.[Depth] < 100
    )
    SELECT TOP 1
        a.[ID] AS [RootID],
        a.[Depth] AS [Depth],
        a.[Path] AS [Path],
        CAST(CASE WHEN ch.[ChildCount] > 0 THEN 0 ELSE 1 END AS BIT) AS [IsLeaf],
        ch.[ChildCount] AS [ChildCount]
    FROM
        CTE_Ancestors a
    OUTER APPLY (
        SELECT COUNT(1) AS [ChildCount]
        FROM [${flyway:defaultSchema}].[Person]
        WHERE [SupervisorPersonID] = @RecordID
    ) ch
    WHERE
        a.[SupervisorPersonID] IS NULL OR @ParentID IS NULL
    ORDER BY
        a.[Depth] DESC
);
GO

/* Descendants Traversal Function SQL for MJ_BizApps_Common: People.SupervisorPersonID */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: People
-- Item: fnPersonSupervisorPersonID_GetDescendants
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------
------------------------------------------------------------
----- DESCENDANTS FUNCTION FOR: [Person].[SupervisorPersonID]
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[fnPersonSupervisorPersonID_GetDescendants]', 'IF') IS NOT NULL
    DROP FUNCTION [${flyway:defaultSchema}].[fnPersonSupervisorPersonID_GetDescendants];
GO

CREATE FUNCTION [${flyway:defaultSchema}].[fnPersonSupervisorPersonID_GetDescendants]
(
    @RootID uniqueidentifier,
    @MaxDepth INT = NULL
)
RETURNS TABLE
AS
RETURN
(
    WITH CTE_Descendants AS (
        SELECT
            [ID],
            [SupervisorPersonID],
            0 AS [RelativeDepth],
            CAST('/' + CAST([ID] AS NVARCHAR(36)) + '/' AS NVARCHAR(MAX)) AS [Path]
        FROM
            [${flyway:defaultSchema}].[Person]
        WHERE
            [ID] = @RootID

        UNION ALL

        SELECT
            c.[ID],
            c.[SupervisorPersonID],
            p.[RelativeDepth] + 1 AS [RelativeDepth],
            CAST(p.[Path] + CAST(c.[ID] AS NVARCHAR(36)) + '/' AS NVARCHAR(MAX)) AS [Path]
        FROM
            [${flyway:defaultSchema}].[Person] c
        INNER JOIN
            CTE_Descendants p ON c.[SupervisorPersonID] = p.[ID]
        WHERE
            (@MaxDepth IS NULL OR p.[RelativeDepth] < @MaxDepth)
            AND p.[RelativeDepth] < 100
    )
    SELECT
        d.[ID] AS [ID],
        d.[RelativeDepth] AS [Depth],
        d.[Path],
        CAST(CASE WHEN EXISTS (SELECT 1 FROM [${flyway:defaultSchema}].[Person] WHERE [SupervisorPersonID] = d.[ID]) THEN 0 ELSE 1 END AS BIT) AS [IsLeaf],
        (SELECT COUNT(1) FROM [${flyway:defaultSchema}].[Person] WHERE [SupervisorPersonID] = d.[ID]) AS [ChildCount]
    FROM
        CTE_Descendants d
);
GO

/* Ancestors Traversal Function SQL for MJ_BizApps_Common: People.SupervisorPersonID */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: People
-- Item: fnPersonSupervisorPersonID_GetAncestors
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------
------------------------------------------------------------
----- ANCESTORS FUNCTION FOR: [Person].[SupervisorPersonID]
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[fnPersonSupervisorPersonID_GetAncestors]', 'IF') IS NOT NULL
    DROP FUNCTION [${flyway:defaultSchema}].[fnPersonSupervisorPersonID_GetAncestors];
GO

CREATE FUNCTION [${flyway:defaultSchema}].[fnPersonSupervisorPersonID_GetAncestors]
(
    @RecordID uniqueidentifier
)
RETURNS TABLE
AS
RETURN
(
    WITH CTE_Ancestors AS (
        SELECT
            [ID],
            [SupervisorPersonID],
            0 AS [LevelUp],
            CAST('/' + CAST([ID] AS NVARCHAR(36)) + '/' AS NVARCHAR(MAX)) AS [Path]
        FROM
            [${flyway:defaultSchema}].[Person]
        WHERE
            [ID] = @RecordID

        UNION ALL

        SELECT
            p.[ID],
            p.[SupervisorPersonID],
            c.[LevelUp] + 1 AS [LevelUp],
            CAST('/' + CAST(p.[ID] AS NVARCHAR(36)) + c.[Path] AS NVARCHAR(MAX)) AS [Path]
        FROM
            [${flyway:defaultSchema}].[Person] p
        INNER JOIN
            CTE_Ancestors c ON p.[ID] = c.[SupervisorPersonID]
        WHERE
            c.[LevelUp] < 100
    )
    SELECT
        a.[ID] AS [ID],
        a.[LevelUp],
        a.[Path]
    FROM
        CTE_Ancestors a
);
GO

/* Root ID Function SQL for MJ_BizApps_Common: People.SupervisorPersonID */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: People
-- Item: fnPersonSupervisorPersonID_GetRootID
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------
------------------------------------------------------------
----- ROOT ID FUNCTION FOR: [Person].[SupervisorPersonID]
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[fnPersonSupervisorPersonID_GetRootID]', 'IF') IS NOT NULL
    DROP FUNCTION [${flyway:defaultSchema}].[fnPersonSupervisorPersonID_GetRootID];
GO

CREATE FUNCTION [${flyway:defaultSchema}].[fnPersonSupervisorPersonID_GetRootID]
(
    @RecordID uniqueidentifier,
    @ParentID uniqueidentifier
)
RETURNS TABLE
AS
RETURN
(
    WITH CTE_RootParent AS (
        SELECT
            [ID],
            [SupervisorPersonID],
            [ID] AS [RootParentID],
            0 AS [Depth]
        FROM
            [${flyway:defaultSchema}].[Person]
        WHERE
            [ID] = COALESCE(@ParentID, @RecordID)

        UNION ALL

        SELECT
            c.[ID],
            c.[SupervisorPersonID],
            c.[ID] AS [RootParentID],
            p.[Depth] + 1 AS [Depth]
        FROM
            [${flyway:defaultSchema}].[Person] c
        INNER JOIN
            CTE_RootParent p ON c.[ID] = p.[SupervisorPersonID]
        WHERE
            p.[Depth] < 100
    )
    SELECT TOP 1
        [RootParentID] AS RootID
    FROM
        CTE_RootParent
    WHERE
        [SupervisorPersonID] IS NULL
    ORDER BY
        [RootParentID]
);
GO

/* Base View SQL for MJ_BizApps_Common: People */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: People
-- Item: vwPeopleGenerated
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: People
-----               SCHEMA:      ${flyway:defaultSchema}
-----               BASE TABLE:  Person
-----               PRIMARY KEY: ID
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[vwPeopleGenerated]', 'V') IS NOT NULL
    DROP VIEW [${flyway:defaultSchema}].[vwPeopleGenerated];
GO

CREATE VIEW [${flyway:defaultSchema}].[vwPeopleGenerated]
AS
SELECT
    p.*,
    MJUser_LinkedUserID.[Name] AS [LinkedUser],
    mjBizAppsCommonSeniorityLevel_SeniorityLevelID.[Name] AS [SeniorityLevel],
    mjBizAppsCommonPerson_SupervisorPersonID.[DisplayName] AS [SupervisorPerson],
    hier_SupervisorPersonID.RootID AS [RootSupervisorPersonID],
    hier_SupervisorPersonID.Depth AS [SupervisorPersonIDDepth],
    hier_SupervisorPersonID.Path AS [SupervisorPersonIDPath],
    hier_SupervisorPersonID.IsLeaf AS [SupervisorPersonIDIsLeaf],
    hier_SupervisorPersonID.ChildCount AS [SupervisorPersonIDChildCount]
FROM
    [${flyway:defaultSchema}].[Person] AS p
LEFT OUTER JOIN
    [${mjSchema}].[User] AS MJUser_LinkedUserID
  ON
    [p].[LinkedUserID] = MJUser_LinkedUserID.[ID]
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[SeniorityLevel] AS mjBizAppsCommonSeniorityLevel_SeniorityLevelID
  ON
    [p].[SeniorityLevelID] = mjBizAppsCommonSeniorityLevel_SeniorityLevelID.[ID]
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[Person] AS mjBizAppsCommonPerson_SupervisorPersonID
  ON
    [p].[SupervisorPersonID] = mjBizAppsCommonPerson_SupervisorPersonID.[ID]
OUTER APPLY
    [${flyway:defaultSchema}].[fnPersonSupervisorPersonID_GetHierarchyMeta]([p].[ID], [p].[SupervisorPersonID]) AS hier_SupervisorPersonID
GO
IF OBJECT_ID('[${flyway:defaultSchema}].[vwPeople]', 'V') IS NOT NULL
BEGIN
    EXEC sp_executesql N'REVOKE SELECT ON [${flyway:defaultSchema}].[vwPeople] FROM [cdp_Developer]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwPeople] FROM [cdp_Integration]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwPeople] FROM [cdp_UI]
GRANT SELECT ON [${flyway:defaultSchema}].[vwPeople] TO [cdp_UI], [cdp_Developer], [cdp_Integration]';
END;

/* Refresh layered base view for MJ_BizApps_Common: People after its inner view changed */
EXEC sp_refreshview '${flyway:defaultSchema}.vwPeopleGenerated';
IF OBJECT_ID('[${flyway:defaultSchema}].[vwPeople]', 'V') IS NOT NULL
BEGIN
    EXEC sp_executesql N'EXEC sp_refreshview ''${flyway:defaultSchema}.vwPeople'';';
END

GO

/* Base View Permissions SQL for MJ_BizApps_Common: People */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: People
-- Item: Permissions for vwPeople
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

IF OBJECT_ID('[${flyway:defaultSchema}].[vwPeople]', 'V') IS NOT NULL
BEGIN
    EXEC sp_executesql N'REVOKE SELECT ON [${flyway:defaultSchema}].[vwPeople] FROM [cdp_Developer]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwPeople] FROM [cdp_Integration]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwPeople] FROM [cdp_UI]
GRANT SELECT ON [${flyway:defaultSchema}].[vwPeople] TO [cdp_UI], [cdp_Developer], [cdp_Integration]';
END;

/* spCreate SQL for MJ_BizApps_Common: People */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: People
-- Item: spCreatePerson
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- CREATE PROCEDURE FOR Person
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spCreatePerson]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spCreatePerson];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spCreatePerson]
    @ID uniqueidentifier = NULL,
    @FirstName nvarchar(100),
    @LastName nvarchar(100),
    @MiddleName_Clear bit = 0,
    @MiddleName nvarchar(100) = NULL,
    @Prefix_Clear bit = 0,
    @Prefix nvarchar(20) = NULL,
    @Suffix_Clear bit = 0,
    @Suffix nvarchar(20) = NULL,
    @PreferredName_Clear bit = 0,
    @PreferredName nvarchar(100) = NULL,
    @Title_Clear bit = 0,
    @Title nvarchar(200) = NULL,
    @Email_Clear bit = 0,
    @Email nvarchar(255) = NULL,
    @Phone_Clear bit = 0,
    @Phone nvarchar(50) = NULL,
    @DateOfBirth_Clear bit = 0,
    @DateOfBirth date = NULL,
    @Gender_Clear bit = 0,
    @Gender nvarchar(50) = NULL,
    @PhotoURL_Clear bit = 0,
    @PhotoURL nvarchar(MAX) = NULL,
    @Bio_Clear bit = 0,
    @Bio nvarchar(MAX) = NULL,
    @LinkedUserID_Clear bit = 0,
    @LinkedUserID uniqueidentifier = NULL,
    @Status nvarchar(50) = NULL,
    @SeniorityLevelID_Clear bit = 0,
    @SeniorityLevelID uniqueidentifier = NULL,
    @SupervisorPersonID_Clear bit = 0,
    @SupervisorPersonID uniqueidentifier = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @InsertedRow TABLE ([ID] UNIQUEIDENTIFIER)

    IF @ID IS NOT NULL
    BEGIN
        -- User provided a value, use it
        INSERT INTO [${flyway:defaultSchema}].[Person]
            (
                [ID],
                [FirstName],
                [LastName],
                [MiddleName],
                [Prefix],
                [Suffix],
                [PreferredName],
                [Title],
                [Email],
                [Phone],
                [DateOfBirth],
                [Gender],
                [PhotoURL],
                [Bio],
                [LinkedUserID],
                [Status],
                [SeniorityLevelID],
                [SupervisorPersonID]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @ID,
                @FirstName,
                @LastName,
                CASE WHEN @MiddleName_Clear = 1 THEN NULL ELSE ISNULL(@MiddleName, NULL) END,
                CASE WHEN @Prefix_Clear = 1 THEN NULL ELSE ISNULL(@Prefix, NULL) END,
                CASE WHEN @Suffix_Clear = 1 THEN NULL ELSE ISNULL(@Suffix, NULL) END,
                CASE WHEN @PreferredName_Clear = 1 THEN NULL ELSE ISNULL(@PreferredName, NULL) END,
                CASE WHEN @Title_Clear = 1 THEN NULL ELSE ISNULL(@Title, NULL) END,
                CASE WHEN @Email_Clear = 1 THEN NULL ELSE ISNULL(@Email, NULL) END,
                CASE WHEN @Phone_Clear = 1 THEN NULL ELSE ISNULL(@Phone, NULL) END,
                CASE WHEN @DateOfBirth_Clear = 1 THEN NULL ELSE ISNULL(@DateOfBirth, NULL) END,
                CASE WHEN @Gender_Clear = 1 THEN NULL ELSE ISNULL(@Gender, NULL) END,
                CASE WHEN @PhotoURL_Clear = 1 THEN NULL ELSE ISNULL(@PhotoURL, NULL) END,
                CASE WHEN @Bio_Clear = 1 THEN NULL ELSE ISNULL(@Bio, NULL) END,
                CASE WHEN @LinkedUserID_Clear = 1 THEN NULL ELSE ISNULL(@LinkedUserID, NULL) END,
                ISNULL(@Status, 'Active'),
                CASE WHEN @SeniorityLevelID_Clear = 1 THEN NULL ELSE ISNULL(@SeniorityLevelID, NULL) END,
                CASE WHEN @SupervisorPersonID_Clear = 1 THEN NULL ELSE ISNULL(@SupervisorPersonID, NULL) END
            )
    END
    ELSE
    BEGIN
        -- No value provided, let database use its default (e.g., NEWSEQUENTIALID())
        INSERT INTO [${flyway:defaultSchema}].[Person]
            (
                [FirstName],
                [LastName],
                [MiddleName],
                [Prefix],
                [Suffix],
                [PreferredName],
                [Title],
                [Email],
                [Phone],
                [DateOfBirth],
                [Gender],
                [PhotoURL],
                [Bio],
                [LinkedUserID],
                [Status],
                [SeniorityLevelID],
                [SupervisorPersonID]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @FirstName,
                @LastName,
                CASE WHEN @MiddleName_Clear = 1 THEN NULL ELSE ISNULL(@MiddleName, NULL) END,
                CASE WHEN @Prefix_Clear = 1 THEN NULL ELSE ISNULL(@Prefix, NULL) END,
                CASE WHEN @Suffix_Clear = 1 THEN NULL ELSE ISNULL(@Suffix, NULL) END,
                CASE WHEN @PreferredName_Clear = 1 THEN NULL ELSE ISNULL(@PreferredName, NULL) END,
                CASE WHEN @Title_Clear = 1 THEN NULL ELSE ISNULL(@Title, NULL) END,
                CASE WHEN @Email_Clear = 1 THEN NULL ELSE ISNULL(@Email, NULL) END,
                CASE WHEN @Phone_Clear = 1 THEN NULL ELSE ISNULL(@Phone, NULL) END,
                CASE WHEN @DateOfBirth_Clear = 1 THEN NULL ELSE ISNULL(@DateOfBirth, NULL) END,
                CASE WHEN @Gender_Clear = 1 THEN NULL ELSE ISNULL(@Gender, NULL) END,
                CASE WHEN @PhotoURL_Clear = 1 THEN NULL ELSE ISNULL(@PhotoURL, NULL) END,
                CASE WHEN @Bio_Clear = 1 THEN NULL ELSE ISNULL(@Bio, NULL) END,
                CASE WHEN @LinkedUserID_Clear = 1 THEN NULL ELSE ISNULL(@LinkedUserID, NULL) END,
                ISNULL(@Status, 'Active'),
                CASE WHEN @SeniorityLevelID_Clear = 1 THEN NULL ELSE ISNULL(@SeniorityLevelID, NULL) END,
                CASE WHEN @SupervisorPersonID_Clear = 1 THEN NULL ELSE ISNULL(@SupervisorPersonID, NULL) END
            )
    END
    -- return the new record from the base view, which might have some calculated fields
    DECLARE @__mj_InsertedID UNIQUEIDENTIFIER = (SELECT TOP (1) [ID] FROM @InsertedRow);
    SELECT * FROM [${flyway:defaultSchema}].[vwPeople] WHERE [ID] = @__mj_InsertedID
END
GO
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreatePerson] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreatePerson] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreatePerson] TO [cdp_Developer], [cdp_Integration];

/* spCreate Permissions for MJ_BizApps_Common: People */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreatePerson] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreatePerson] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreatePerson] TO [cdp_Developer], [cdp_Integration];

/* spUpdate SQL for MJ_BizApps_Common: People */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: People
-- Item: spUpdatePerson
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- UPDATE PROCEDURE FOR Person
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spUpdatePerson]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spUpdatePerson];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spUpdatePerson]
    @ID uniqueidentifier,
    @FirstName nvarchar(100) = NULL,
    @LastName nvarchar(100) = NULL,
    @MiddleName_Clear bit = 0,
    @MiddleName nvarchar(100) = NULL,
    @Prefix_Clear bit = 0,
    @Prefix nvarchar(20) = NULL,
    @Suffix_Clear bit = 0,
    @Suffix nvarchar(20) = NULL,
    @PreferredName_Clear bit = 0,
    @PreferredName nvarchar(100) = NULL,
    @Title_Clear bit = 0,
    @Title nvarchar(200) = NULL,
    @Email_Clear bit = 0,
    @Email nvarchar(255) = NULL,
    @Phone_Clear bit = 0,
    @Phone nvarchar(50) = NULL,
    @DateOfBirth_Clear bit = 0,
    @DateOfBirth date = NULL,
    @Gender_Clear bit = 0,
    @Gender nvarchar(50) = NULL,
    @PhotoURL_Clear bit = 0,
    @PhotoURL nvarchar(MAX) = NULL,
    @Bio_Clear bit = 0,
    @Bio nvarchar(MAX) = NULL,
    @LinkedUserID_Clear bit = 0,
    @LinkedUserID uniqueidentifier = NULL,
    @Status nvarchar(50) = NULL,
    @SeniorityLevelID_Clear bit = 0,
    @SeniorityLevelID uniqueidentifier = NULL,
    @SupervisorPersonID_Clear bit = 0,
    @SupervisorPersonID uniqueidentifier = NULL
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE
        [${flyway:defaultSchema}].[Person]
    SET
        [FirstName] = ISNULL(@FirstName, [FirstName]),
        [LastName] = ISNULL(@LastName, [LastName]),
        [MiddleName] = CASE WHEN @MiddleName_Clear = 1 THEN NULL ELSE ISNULL(@MiddleName, [MiddleName]) END,
        [Prefix] = CASE WHEN @Prefix_Clear = 1 THEN NULL ELSE ISNULL(@Prefix, [Prefix]) END,
        [Suffix] = CASE WHEN @Suffix_Clear = 1 THEN NULL ELSE ISNULL(@Suffix, [Suffix]) END,
        [PreferredName] = CASE WHEN @PreferredName_Clear = 1 THEN NULL ELSE ISNULL(@PreferredName, [PreferredName]) END,
        [Title] = CASE WHEN @Title_Clear = 1 THEN NULL ELSE ISNULL(@Title, [Title]) END,
        [Email] = CASE WHEN @Email_Clear = 1 THEN NULL ELSE ISNULL(@Email, [Email]) END,
        [Phone] = CASE WHEN @Phone_Clear = 1 THEN NULL ELSE ISNULL(@Phone, [Phone]) END,
        [DateOfBirth] = CASE WHEN @DateOfBirth_Clear = 1 THEN NULL ELSE ISNULL(@DateOfBirth, [DateOfBirth]) END,
        [Gender] = CASE WHEN @Gender_Clear = 1 THEN NULL ELSE ISNULL(@Gender, [Gender]) END,
        [PhotoURL] = CASE WHEN @PhotoURL_Clear = 1 THEN NULL ELSE ISNULL(@PhotoURL, [PhotoURL]) END,
        [Bio] = CASE WHEN @Bio_Clear = 1 THEN NULL ELSE ISNULL(@Bio, [Bio]) END,
        [LinkedUserID] = CASE WHEN @LinkedUserID_Clear = 1 THEN NULL ELSE ISNULL(@LinkedUserID, [LinkedUserID]) END,
        [Status] = ISNULL(@Status, [Status]),
        [SeniorityLevelID] = CASE WHEN @SeniorityLevelID_Clear = 1 THEN NULL ELSE ISNULL(@SeniorityLevelID, [SeniorityLevelID]) END,
        [SupervisorPersonID] = CASE WHEN @SupervisorPersonID_Clear = 1 THEN NULL ELSE ISNULL(@SupervisorPersonID, [SupervisorPersonID]) END,
        [__mj_UpdatedAt] = GETUTCDATE()
    WHERE
        [ID] = @ID

    -- Check if the update was successful
    IF @@ROWCOUNT = 0
        -- Nothing was updated, return no rows, but column structure from base view intact, semantically correct this way.
        SELECT TOP 0 * FROM [${flyway:defaultSchema}].[vwPeople] WHERE 1=0
    ELSE
        -- Return the updated record so the caller can see the updated values and any calculated fields
        SELECT
                                        *
                                    FROM
                                        [${flyway:defaultSchema}].[vwPeople]
                                    WHERE
                                        [ID] = @ID
                                    
END
GO

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdatePerson] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdatePerson] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdatePerson] TO [cdp_Developer], [cdp_Integration]
GO

------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the Person table
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[trgUpdatePerson]', 'TR') IS NOT NULL
    DROP TRIGGER [${flyway:defaultSchema}].[trgUpdatePerson];
GO
CREATE TRIGGER [${flyway:defaultSchema}].trgUpdatePerson
ON [${flyway:defaultSchema}].[Person]
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE([__mj_UpdatedAt])
    BEGIN
        UPDATE
            [${flyway:defaultSchema}].[Person]
        SET
            __mj_UpdatedAt = GETUTCDATE()
        FROM
            [${flyway:defaultSchema}].[Person] AS _organicTable
        INNER JOIN
            INSERTED AS I ON
            _organicTable.[ID] = I.[ID];
    END
END;
GO

/* spUpdate Permissions for MJ_BizApps_Common: People */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdatePerson] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdatePerson] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdatePerson] TO [cdp_Developer], [cdp_Integration];

/* spDelete SQL for MJ_BizApps_Common: People */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: People
-- Item: spDeletePerson
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- DELETE PROCEDURE FOR Person
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spDeletePerson]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spDeletePerson];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spDeletePerson]
    @ID uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;

    DELETE FROM
        [${flyway:defaultSchema}].[Person]
    WHERE
        [ID] = @ID


    -- Check if the delete was successful
    IF @@ROWCOUNT = 0
        SELECT NULL AS [ID] -- Return NULL for all primary key fields to indicate no record was deleted
    ELSE
        SELECT @ID AS [ID] -- Return the primary key values to indicate we successfully deleted the record
END
GO
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeletePerson] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeletePerson] TO [cdp_Integration];

/* spDelete Permissions for MJ_BizApps_Common: People */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeletePerson] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeletePerson] TO [cdp_Integration];

/* Index for Foreign Keys for PersonJobFunction */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Person Job Functions
-- Item: Index for Foreign Keys
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------
-- Index for foreign key PersonID in table PersonJobFunction
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_PersonJobFunction_PersonID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[PersonJobFunction]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[PersonJobFunction]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'PersonID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_PersonJobFunction_PersonID ON [${flyway:defaultSchema}].[PersonJobFunction] ([PersonID]);

-- Index for foreign key JobFunctionID in table PersonJobFunction
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_PersonJobFunction_JobFunctionID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[PersonJobFunction]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[PersonJobFunction]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'JobFunctionID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_PersonJobFunction_JobFunctionID ON [${flyway:defaultSchema}].[PersonJobFunction] ([JobFunctionID]);

/* Base View SQL for MJ_BizApps_Common: Person Job Functions */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Person Job Functions
-- Item: vwPersonJobFunctions
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: Person Job Functions
-----               SCHEMA:      ${flyway:defaultSchema}
-----               BASE TABLE:  PersonJobFunction
-----               PRIMARY KEY: ID
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[vwPersonJobFunctions]', 'V') IS NOT NULL
    DROP VIEW [${flyway:defaultSchema}].[vwPersonJobFunctions];
GO

CREATE VIEW [${flyway:defaultSchema}].[vwPersonJobFunctions]
AS
SELECT
    p.*,
    mjBizAppsCommonPerson_PersonID.[DisplayName] AS [Person],
    mjBizAppsCommonJobFunction_JobFunctionID.[Name] AS [JobFunction]
FROM
    [${flyway:defaultSchema}].[PersonJobFunction] AS p
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[Person] AS mjBizAppsCommonPerson_PersonID
  ON
    [p].[PersonID] = mjBizAppsCommonPerson_PersonID.[ID]
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[JobFunction] AS mjBizAppsCommonJobFunction_JobFunctionID
  ON
    [p].[JobFunctionID] = mjBizAppsCommonJobFunction_JobFunctionID.[ID]
GO
REVOKE SELECT ON [${flyway:defaultSchema}].[vwPersonJobFunctions] FROM [cdp_Developer]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwPersonJobFunctions] FROM [cdp_Integration]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwPersonJobFunctions] FROM [cdp_UI]
GRANT SELECT ON [${flyway:defaultSchema}].[vwPersonJobFunctions] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* Base View Permissions SQL for MJ_BizApps_Common: Person Job Functions */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Person Job Functions
-- Item: Permissions for vwPersonJobFunctions
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

REVOKE SELECT ON [${flyway:defaultSchema}].[vwPersonJobFunctions] FROM [cdp_Developer]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwPersonJobFunctions] FROM [cdp_Integration]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwPersonJobFunctions] FROM [cdp_UI]
GRANT SELECT ON [${flyway:defaultSchema}].[vwPersonJobFunctions] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* spCreate SQL for MJ_BizApps_Common: Person Job Functions */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Person Job Functions
-- Item: spCreatePersonJobFunction
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- CREATE PROCEDURE FOR PersonJobFunction
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spCreatePersonJobFunction]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spCreatePersonJobFunction];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spCreatePersonJobFunction]
    @ID uniqueidentifier = NULL,
    @PersonID uniqueidentifier,
    @JobFunctionID uniqueidentifier,
    @Sequence int = NULL,
    @Source nvarchar(20) = NULL,
    @Confidence_Clear bit = 0,
    @Confidence decimal(5, 4) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @InsertedRow TABLE ([ID] UNIQUEIDENTIFIER)

    IF @ID IS NOT NULL
    BEGIN
        -- User provided a value, use it
        INSERT INTO [${flyway:defaultSchema}].[PersonJobFunction]
            (
                [ID],
                [PersonID],
                [JobFunctionID],
                [Sequence],
                [Source],
                [Confidence]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @ID,
                @PersonID,
                @JobFunctionID,
                ISNULL(@Sequence, 0),
                ISNULL(@Source, 'Manual'),
                CASE WHEN @Confidence_Clear = 1 THEN NULL ELSE ISNULL(@Confidence, NULL) END
            )
    END
    ELSE
    BEGIN
        -- No value provided, let database use its default (e.g., NEWSEQUENTIALID())
        INSERT INTO [${flyway:defaultSchema}].[PersonJobFunction]
            (
                [PersonID],
                [JobFunctionID],
                [Sequence],
                [Source],
                [Confidence]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @PersonID,
                @JobFunctionID,
                ISNULL(@Sequence, 0),
                ISNULL(@Source, 'Manual'),
                CASE WHEN @Confidence_Clear = 1 THEN NULL ELSE ISNULL(@Confidence, NULL) END
            )
    END
    -- return the new record from the base view, which might have some calculated fields
    DECLARE @__mj_InsertedID UNIQUEIDENTIFIER = (SELECT TOP (1) [ID] FROM @InsertedRow);
    SELECT * FROM [${flyway:defaultSchema}].[vwPersonJobFunctions] WHERE [ID] = @__mj_InsertedID
END
GO
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreatePersonJobFunction] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreatePersonJobFunction] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreatePersonJobFunction] TO [cdp_Developer], [cdp_Integration];

/* spCreate Permissions for MJ_BizApps_Common: Person Job Functions */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreatePersonJobFunction] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreatePersonJobFunction] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreatePersonJobFunction] TO [cdp_Developer], [cdp_Integration];

/* spUpdate SQL for MJ_BizApps_Common: Person Job Functions */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Person Job Functions
-- Item: spUpdatePersonJobFunction
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- UPDATE PROCEDURE FOR PersonJobFunction
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spUpdatePersonJobFunction]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spUpdatePersonJobFunction];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spUpdatePersonJobFunction]
    @ID uniqueidentifier,
    @PersonID uniqueidentifier = NULL,
    @JobFunctionID uniqueidentifier = NULL,
    @Sequence int = NULL,
    @Source nvarchar(20) = NULL,
    @Confidence_Clear bit = 0,
    @Confidence decimal(5, 4) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE
        [${flyway:defaultSchema}].[PersonJobFunction]
    SET
        [PersonID] = ISNULL(@PersonID, [PersonID]),
        [JobFunctionID] = ISNULL(@JobFunctionID, [JobFunctionID]),
        [Sequence] = ISNULL(@Sequence, [Sequence]),
        [Source] = ISNULL(@Source, [Source]),
        [Confidence] = CASE WHEN @Confidence_Clear = 1 THEN NULL ELSE ISNULL(@Confidence, [Confidence]) END,
        [__mj_UpdatedAt] = GETUTCDATE()
    WHERE
        [ID] = @ID

    -- Check if the update was successful
    IF @@ROWCOUNT = 0
        -- Nothing was updated, return no rows, but column structure from base view intact, semantically correct this way.
        SELECT TOP 0 * FROM [${flyway:defaultSchema}].[vwPersonJobFunctions] WHERE 1=0
    ELSE
        -- Return the updated record so the caller can see the updated values and any calculated fields
        SELECT
                                        *
                                    FROM
                                        [${flyway:defaultSchema}].[vwPersonJobFunctions]
                                    WHERE
                                        [ID] = @ID
                                    
END
GO

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdatePersonJobFunction] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdatePersonJobFunction] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdatePersonJobFunction] TO [cdp_Developer], [cdp_Integration]
GO

------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the PersonJobFunction table
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[trgUpdatePersonJobFunction]', 'TR') IS NOT NULL
    DROP TRIGGER [${flyway:defaultSchema}].[trgUpdatePersonJobFunction];
GO
CREATE TRIGGER [${flyway:defaultSchema}].trgUpdatePersonJobFunction
ON [${flyway:defaultSchema}].[PersonJobFunction]
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE([__mj_UpdatedAt])
    BEGIN
        UPDATE
            [${flyway:defaultSchema}].[PersonJobFunction]
        SET
            __mj_UpdatedAt = GETUTCDATE()
        FROM
            [${flyway:defaultSchema}].[PersonJobFunction] AS _organicTable
        INNER JOIN
            INSERTED AS I ON
            _organicTable.[ID] = I.[ID];
    END
END;
GO

/* spUpdate Permissions for MJ_BizApps_Common: Person Job Functions */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdatePersonJobFunction] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdatePersonJobFunction] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdatePersonJobFunction] TO [cdp_Developer], [cdp_Integration];

/* spDelete SQL for MJ_BizApps_Common: Person Job Functions */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Person Job Functions
-- Item: spDeletePersonJobFunction
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- DELETE PROCEDURE FOR PersonJobFunction
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spDeletePersonJobFunction]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spDeletePersonJobFunction];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spDeletePersonJobFunction]
    @ID uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;

    DELETE FROM
        [${flyway:defaultSchema}].[PersonJobFunction]
    WHERE
        [ID] = @ID


    -- Check if the delete was successful
    IF @@ROWCOUNT = 0
        SELECT NULL AS [ID] -- Return NULL for all primary key fields to indicate no record was deleted
    ELSE
        SELECT @ID AS [ID] -- Return the primary key values to indicate we successfully deleted the record
END
GO
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeletePersonJobFunction] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeletePersonJobFunction] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeletePersonJobFunction] TO [cdp_Developer], [cdp_Integration];

/* spDelete Permissions for MJ_BizApps_Common: Person Job Functions */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeletePersonJobFunction] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeletePersonJobFunction] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeletePersonJobFunction] TO [cdp_Developer], [cdp_Integration];

/* Index for Foreign Keys for RelationshipType */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Relationship Types
-- Item: Index for Foreign Keys
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------;

/* Base View SQL for MJ_BizApps_Common: Relationship Types */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Relationship Types
-- Item: vwRelationshipTypes
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: Relationship Types
-----               SCHEMA:      ${flyway:defaultSchema}
-----               BASE TABLE:  RelationshipType
-----               PRIMARY KEY: ID
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[vwRelationshipTypes]', 'V') IS NOT NULL
    DROP VIEW [${flyway:defaultSchema}].[vwRelationshipTypes];
GO

CREATE VIEW [${flyway:defaultSchema}].[vwRelationshipTypes]
AS
SELECT
    r.*
FROM
    [${flyway:defaultSchema}].[RelationshipType] AS r
GO
REVOKE SELECT ON [${flyway:defaultSchema}].[vwRelationshipTypes] FROM [cdp_Developer]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwRelationshipTypes] FROM [cdp_Integration]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwRelationshipTypes] FROM [cdp_UI]
GRANT SELECT ON [${flyway:defaultSchema}].[vwRelationshipTypes] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* Base View Permissions SQL for MJ_BizApps_Common: Relationship Types */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Relationship Types
-- Item: Permissions for vwRelationshipTypes
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

REVOKE SELECT ON [${flyway:defaultSchema}].[vwRelationshipTypes] FROM [cdp_Developer]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwRelationshipTypes] FROM [cdp_Integration]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwRelationshipTypes] FROM [cdp_UI]
GRANT SELECT ON [${flyway:defaultSchema}].[vwRelationshipTypes] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* spCreate SQL for MJ_BizApps_Common: Relationship Types */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Relationship Types
-- Item: spCreateRelationshipType
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- CREATE PROCEDURE FOR RelationshipType
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spCreateRelationshipType]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spCreateRelationshipType];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spCreateRelationshipType]
    @ID uniqueidentifier = NULL,
    @Name nvarchar(100),
    @Description_Clear bit = 0,
    @Description nvarchar(MAX) = NULL,
    @Category nvarchar(50),
    @IsDirectional bit = NULL,
    @ForwardLabel_Clear bit = 0,
    @ForwardLabel nvarchar(100) = NULL,
    @ReverseLabel_Clear bit = 0,
    @ReverseLabel nvarchar(100) = NULL,
    @IsActive bit = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @InsertedRow TABLE ([ID] UNIQUEIDENTIFIER)

    IF @ID IS NOT NULL
    BEGIN
        -- User provided a value, use it
        INSERT INTO [${flyway:defaultSchema}].[RelationshipType]
            (
                [ID],
                [Name],
                [Description],
                [Category],
                [IsDirectional],
                [ForwardLabel],
                [ReverseLabel],
                [IsActive]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @ID,
                @Name,
                CASE WHEN @Description_Clear = 1 THEN NULL ELSE ISNULL(@Description, NULL) END,
                @Category,
                ISNULL(@IsDirectional, 1),
                CASE WHEN @ForwardLabel_Clear = 1 THEN NULL ELSE ISNULL(@ForwardLabel, NULL) END,
                CASE WHEN @ReverseLabel_Clear = 1 THEN NULL ELSE ISNULL(@ReverseLabel, NULL) END,
                ISNULL(@IsActive, 1)
            )
    END
    ELSE
    BEGIN
        -- No value provided, let database use its default (e.g., NEWSEQUENTIALID())
        INSERT INTO [${flyway:defaultSchema}].[RelationshipType]
            (
                [Name],
                [Description],
                [Category],
                [IsDirectional],
                [ForwardLabel],
                [ReverseLabel],
                [IsActive]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @Name,
                CASE WHEN @Description_Clear = 1 THEN NULL ELSE ISNULL(@Description, NULL) END,
                @Category,
                ISNULL(@IsDirectional, 1),
                CASE WHEN @ForwardLabel_Clear = 1 THEN NULL ELSE ISNULL(@ForwardLabel, NULL) END,
                CASE WHEN @ReverseLabel_Clear = 1 THEN NULL ELSE ISNULL(@ReverseLabel, NULL) END,
                ISNULL(@IsActive, 1)
            )
    END
    -- return the new record from the base view, which might have some calculated fields
    DECLARE @__mj_InsertedID UNIQUEIDENTIFIER = (SELECT TOP (1) [ID] FROM @InsertedRow);
    SELECT * FROM [${flyway:defaultSchema}].[vwRelationshipTypes] WHERE [ID] = @__mj_InsertedID
END
GO
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateRelationshipType] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateRelationshipType] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateRelationshipType] TO [cdp_Developer], [cdp_Integration];

/* spCreate Permissions for MJ_BizApps_Common: Relationship Types */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateRelationshipType] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateRelationshipType] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateRelationshipType] TO [cdp_Developer], [cdp_Integration];

/* spUpdate SQL for MJ_BizApps_Common: Relationship Types */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Relationship Types
-- Item: spUpdateRelationshipType
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- UPDATE PROCEDURE FOR RelationshipType
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spUpdateRelationshipType]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spUpdateRelationshipType];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spUpdateRelationshipType]
    @ID uniqueidentifier,
    @Name nvarchar(100) = NULL,
    @Description_Clear bit = 0,
    @Description nvarchar(MAX) = NULL,
    @Category nvarchar(50) = NULL,
    @IsDirectional bit = NULL,
    @ForwardLabel_Clear bit = 0,
    @ForwardLabel nvarchar(100) = NULL,
    @ReverseLabel_Clear bit = 0,
    @ReverseLabel nvarchar(100) = NULL,
    @IsActive bit = NULL
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE
        [${flyway:defaultSchema}].[RelationshipType]
    SET
        [Name] = ISNULL(@Name, [Name]),
        [Description] = CASE WHEN @Description_Clear = 1 THEN NULL ELSE ISNULL(@Description, [Description]) END,
        [Category] = ISNULL(@Category, [Category]),
        [IsDirectional] = ISNULL(@IsDirectional, [IsDirectional]),
        [ForwardLabel] = CASE WHEN @ForwardLabel_Clear = 1 THEN NULL ELSE ISNULL(@ForwardLabel, [ForwardLabel]) END,
        [ReverseLabel] = CASE WHEN @ReverseLabel_Clear = 1 THEN NULL ELSE ISNULL(@ReverseLabel, [ReverseLabel]) END,
        [IsActive] = ISNULL(@IsActive, [IsActive]),
        [__mj_UpdatedAt] = GETUTCDATE()
    WHERE
        [ID] = @ID

    -- Check if the update was successful
    IF @@ROWCOUNT = 0
        -- Nothing was updated, return no rows, but column structure from base view intact, semantically correct this way.
        SELECT TOP 0 * FROM [${flyway:defaultSchema}].[vwRelationshipTypes] WHERE 1=0
    ELSE
        -- Return the updated record so the caller can see the updated values and any calculated fields
        SELECT
                                        *
                                    FROM
                                        [${flyway:defaultSchema}].[vwRelationshipTypes]
                                    WHERE
                                        [ID] = @ID
                                    
END
GO

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateRelationshipType] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateRelationshipType] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateRelationshipType] TO [cdp_Developer], [cdp_Integration]
GO

------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the RelationshipType table
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[trgUpdateRelationshipType]', 'TR') IS NOT NULL
    DROP TRIGGER [${flyway:defaultSchema}].[trgUpdateRelationshipType];
GO
CREATE TRIGGER [${flyway:defaultSchema}].trgUpdateRelationshipType
ON [${flyway:defaultSchema}].[RelationshipType]
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE([__mj_UpdatedAt])
    BEGIN
        UPDATE
            [${flyway:defaultSchema}].[RelationshipType]
        SET
            __mj_UpdatedAt = GETUTCDATE()
        FROM
            [${flyway:defaultSchema}].[RelationshipType] AS _organicTable
        INNER JOIN
            INSERTED AS I ON
            _organicTable.[ID] = I.[ID];
    END
END;
GO

/* spUpdate Permissions for MJ_BizApps_Common: Relationship Types */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateRelationshipType] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateRelationshipType] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateRelationshipType] TO [cdp_Developer], [cdp_Integration];

/* spDelete SQL for MJ_BizApps_Common: Relationship Types */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Relationship Types
-- Item: spDeleteRelationshipType
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- DELETE PROCEDURE FOR RelationshipType
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spDeleteRelationshipType]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spDeleteRelationshipType];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spDeleteRelationshipType]
    @ID uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;

    DELETE FROM
        [${flyway:defaultSchema}].[RelationshipType]
    WHERE
        [ID] = @ID


    -- Check if the delete was successful
    IF @@ROWCOUNT = 0
        SELECT NULL AS [ID] -- Return NULL for all primary key fields to indicate no record was deleted
    ELSE
        SELECT @ID AS [ID] -- Return the primary key values to indicate we successfully deleted the record
END
GO
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteRelationshipType] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeleteRelationshipType] TO [cdp_Integration];

/* spDelete Permissions for MJ_BizApps_Common: Relationship Types */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteRelationshipType] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeleteRelationshipType] TO [cdp_Integration];

/* Index for Foreign Keys for Relationship */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Relationships
-- Item: Index for Foreign Keys
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------
-- Index for foreign key RelationshipTypeID in table Relationship
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_Relationship_RelationshipTypeID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[Relationship]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[Relationship]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'RelationshipTypeID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_Relationship_RelationshipTypeID ON [${flyway:defaultSchema}].[Relationship] ([RelationshipTypeID]);

-- Index for foreign key FromPersonID in table Relationship
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_Relationship_FromPersonID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[Relationship]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[Relationship]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'FromPersonID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_Relationship_FromPersonID ON [${flyway:defaultSchema}].[Relationship] ([FromPersonID]);

-- Index for foreign key FromOrganizationID in table Relationship
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_Relationship_FromOrganizationID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[Relationship]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[Relationship]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'FromOrganizationID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_Relationship_FromOrganizationID ON [${flyway:defaultSchema}].[Relationship] ([FromOrganizationID]);

-- Index for foreign key ToPersonID in table Relationship
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_Relationship_ToPersonID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[Relationship]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[Relationship]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'ToPersonID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_Relationship_ToPersonID ON [${flyway:defaultSchema}].[Relationship] ([ToPersonID]);

-- Index for foreign key ToOrganizationID in table Relationship
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_Relationship_ToOrganizationID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[Relationship]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[Relationship]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'ToOrganizationID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_Relationship_ToOrganizationID ON [${flyway:defaultSchema}].[Relationship] ([ToOrganizationID]);

-- Index for foreign key JobFunctionID in table Relationship
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_Relationship_JobFunctionID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[Relationship]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[Relationship]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'JobFunctionID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_Relationship_JobFunctionID ON [${flyway:defaultSchema}].[Relationship] ([JobFunctionID]);

-- Index for foreign key SeniorityLevelID in table Relationship
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_Relationship_SeniorityLevelID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[Relationship]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[Relationship]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'SeniorityLevelID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_Relationship_SeniorityLevelID ON [${flyway:defaultSchema}].[Relationship] ([SeniorityLevelID]);

/* Base View SQL for MJ_BizApps_Common: Relationships */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Relationships
-- Item: vwRelationshipsGenerated
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: Relationships
-----               SCHEMA:      ${flyway:defaultSchema}
-----               BASE TABLE:  Relationship
-----               PRIMARY KEY: ID
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[vwRelationshipsGenerated]', 'V') IS NOT NULL
    DROP VIEW [${flyway:defaultSchema}].[vwRelationshipsGenerated];
GO

CREATE VIEW [${flyway:defaultSchema}].[vwRelationshipsGenerated]
AS
SELECT
    r.*,
    mjBizAppsCommonRelationshipType_RelationshipTypeID.[Name] AS [RelationshipType],
    mjBizAppsCommonPerson_FromPersonID.[DisplayName] AS [FromPerson],
    mjBizAppsCommonOrganization_FromOrganizationID.[Name] AS [FromOrganization],
    mjBizAppsCommonPerson_ToPersonID.[DisplayName] AS [ToPerson],
    mjBizAppsCommonOrganization_ToOrganizationID.[Name] AS [ToOrganization],
    mjBizAppsCommonJobFunction_JobFunctionID.[Name] AS [JobFunction],
    mjBizAppsCommonSeniorityLevel_SeniorityLevelID.[Name] AS [SeniorityLevel]
FROM
    [${flyway:defaultSchema}].[Relationship] AS r
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[RelationshipType] AS mjBizAppsCommonRelationshipType_RelationshipTypeID
  ON
    [r].[RelationshipTypeID] = mjBizAppsCommonRelationshipType_RelationshipTypeID.[ID]
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[Person] AS mjBizAppsCommonPerson_FromPersonID
  ON
    [r].[FromPersonID] = mjBizAppsCommonPerson_FromPersonID.[ID]
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[Organization] AS mjBizAppsCommonOrganization_FromOrganizationID
  ON
    [r].[FromOrganizationID] = mjBizAppsCommonOrganization_FromOrganizationID.[ID]
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[Person] AS mjBizAppsCommonPerson_ToPersonID
  ON
    [r].[ToPersonID] = mjBizAppsCommonPerson_ToPersonID.[ID]
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[Organization] AS mjBizAppsCommonOrganization_ToOrganizationID
  ON
    [r].[ToOrganizationID] = mjBizAppsCommonOrganization_ToOrganizationID.[ID]
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[JobFunction] AS mjBizAppsCommonJobFunction_JobFunctionID
  ON
    [r].[JobFunctionID] = mjBizAppsCommonJobFunction_JobFunctionID.[ID]
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[SeniorityLevel] AS mjBizAppsCommonSeniorityLevel_SeniorityLevelID
  ON
    [r].[SeniorityLevelID] = mjBizAppsCommonSeniorityLevel_SeniorityLevelID.[ID]
GO
IF OBJECT_ID('[${flyway:defaultSchema}].[vwRelationships]', 'V') IS NOT NULL
BEGIN
    EXEC sp_executesql N'REVOKE SELECT ON [${flyway:defaultSchema}].[vwRelationships] FROM [cdp_Developer]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwRelationships] FROM [cdp_Integration]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwRelationships] FROM [cdp_UI]
GRANT SELECT ON [${flyway:defaultSchema}].[vwRelationships] TO [cdp_UI], [cdp_Developer], [cdp_Integration]';
END;

/* Refresh layered base view for MJ_BizApps_Common: Relationships after its inner view changed */
EXEC sp_refreshview '${flyway:defaultSchema}.vwRelationshipsGenerated';
IF OBJECT_ID('[${flyway:defaultSchema}].[vwRelationships]', 'V') IS NOT NULL
BEGIN
    EXEC sp_executesql N'EXEC sp_refreshview ''${flyway:defaultSchema}.vwRelationships'';';
END

GO

/* Base View Permissions SQL for MJ_BizApps_Common: Relationships */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Relationships
-- Item: Permissions for vwRelationships
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

IF OBJECT_ID('[${flyway:defaultSchema}].[vwRelationships]', 'V') IS NOT NULL
BEGIN
    EXEC sp_executesql N'REVOKE SELECT ON [${flyway:defaultSchema}].[vwRelationships] FROM [cdp_Developer]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwRelationships] FROM [cdp_Integration]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwRelationships] FROM [cdp_UI]
GRANT SELECT ON [${flyway:defaultSchema}].[vwRelationships] TO [cdp_UI], [cdp_Developer], [cdp_Integration]';
END;

/* spCreate SQL for MJ_BizApps_Common: Relationships */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Relationships
-- Item: spCreateRelationship
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- CREATE PROCEDURE FOR Relationship
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spCreateRelationship]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spCreateRelationship];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spCreateRelationship]
    @ID uniqueidentifier = NULL,
    @RelationshipTypeID uniqueidentifier,
    @FromPersonID_Clear bit = 0,
    @FromPersonID uniqueidentifier = NULL,
    @FromOrganizationID_Clear bit = 0,
    @FromOrganizationID uniqueidentifier = NULL,
    @ToPersonID_Clear bit = 0,
    @ToPersonID uniqueidentifier = NULL,
    @ToOrganizationID_Clear bit = 0,
    @ToOrganizationID uniqueidentifier = NULL,
    @Title_Clear bit = 0,
    @Title nvarchar(255) = NULL,
    @StartDate_Clear bit = 0,
    @StartDate date = NULL,
    @EndDate_Clear bit = 0,
    @EndDate date = NULL,
    @Status nvarchar(50) = NULL,
    @Notes_Clear bit = 0,
    @Notes nvarchar(MAX) = NULL,
    @JobFunctionID_Clear bit = 0,
    @JobFunctionID uniqueidentifier = NULL,
    @SeniorityLevelID_Clear bit = 0,
    @SeniorityLevelID uniqueidentifier = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @InsertedRow TABLE ([ID] UNIQUEIDENTIFIER)

    IF @ID IS NOT NULL
    BEGIN
        -- User provided a value, use it
        INSERT INTO [${flyway:defaultSchema}].[Relationship]
            (
                [ID],
                [RelationshipTypeID],
                [FromPersonID],
                [FromOrganizationID],
                [ToPersonID],
                [ToOrganizationID],
                [Title],
                [StartDate],
                [EndDate],
                [Status],
                [Notes],
                [JobFunctionID],
                [SeniorityLevelID]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @ID,
                @RelationshipTypeID,
                CASE WHEN @FromPersonID_Clear = 1 THEN NULL ELSE ISNULL(@FromPersonID, NULL) END,
                CASE WHEN @FromOrganizationID_Clear = 1 THEN NULL ELSE ISNULL(@FromOrganizationID, NULL) END,
                CASE WHEN @ToPersonID_Clear = 1 THEN NULL ELSE ISNULL(@ToPersonID, NULL) END,
                CASE WHEN @ToOrganizationID_Clear = 1 THEN NULL ELSE ISNULL(@ToOrganizationID, NULL) END,
                CASE WHEN @Title_Clear = 1 THEN NULL ELSE ISNULL(@Title, NULL) END,
                CASE WHEN @StartDate_Clear = 1 THEN NULL ELSE ISNULL(@StartDate, NULL) END,
                CASE WHEN @EndDate_Clear = 1 THEN NULL ELSE ISNULL(@EndDate, NULL) END,
                ISNULL(@Status, 'Active'),
                CASE WHEN @Notes_Clear = 1 THEN NULL ELSE ISNULL(@Notes, NULL) END,
                CASE WHEN @JobFunctionID_Clear = 1 THEN NULL ELSE ISNULL(@JobFunctionID, NULL) END,
                CASE WHEN @SeniorityLevelID_Clear = 1 THEN NULL ELSE ISNULL(@SeniorityLevelID, NULL) END
            )
    END
    ELSE
    BEGIN
        -- No value provided, let database use its default (e.g., NEWSEQUENTIALID())
        INSERT INTO [${flyway:defaultSchema}].[Relationship]
            (
                [RelationshipTypeID],
                [FromPersonID],
                [FromOrganizationID],
                [ToPersonID],
                [ToOrganizationID],
                [Title],
                [StartDate],
                [EndDate],
                [Status],
                [Notes],
                [JobFunctionID],
                [SeniorityLevelID]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @RelationshipTypeID,
                CASE WHEN @FromPersonID_Clear = 1 THEN NULL ELSE ISNULL(@FromPersonID, NULL) END,
                CASE WHEN @FromOrganizationID_Clear = 1 THEN NULL ELSE ISNULL(@FromOrganizationID, NULL) END,
                CASE WHEN @ToPersonID_Clear = 1 THEN NULL ELSE ISNULL(@ToPersonID, NULL) END,
                CASE WHEN @ToOrganizationID_Clear = 1 THEN NULL ELSE ISNULL(@ToOrganizationID, NULL) END,
                CASE WHEN @Title_Clear = 1 THEN NULL ELSE ISNULL(@Title, NULL) END,
                CASE WHEN @StartDate_Clear = 1 THEN NULL ELSE ISNULL(@StartDate, NULL) END,
                CASE WHEN @EndDate_Clear = 1 THEN NULL ELSE ISNULL(@EndDate, NULL) END,
                ISNULL(@Status, 'Active'),
                CASE WHEN @Notes_Clear = 1 THEN NULL ELSE ISNULL(@Notes, NULL) END,
                CASE WHEN @JobFunctionID_Clear = 1 THEN NULL ELSE ISNULL(@JobFunctionID, NULL) END,
                CASE WHEN @SeniorityLevelID_Clear = 1 THEN NULL ELSE ISNULL(@SeniorityLevelID, NULL) END
            )
    END
    -- return the new record from the base view, which might have some calculated fields
    DECLARE @__mj_InsertedID UNIQUEIDENTIFIER = (SELECT TOP (1) [ID] FROM @InsertedRow);
    SELECT * FROM [${flyway:defaultSchema}].[vwRelationships] WHERE [ID] = @__mj_InsertedID
END
GO
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateRelationship] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateRelationship] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateRelationship] TO [cdp_Developer], [cdp_Integration];

/* spCreate Permissions for MJ_BizApps_Common: Relationships */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateRelationship] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateRelationship] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateRelationship] TO [cdp_Developer], [cdp_Integration];

/* spUpdate SQL for MJ_BizApps_Common: Relationships */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Relationships
-- Item: spUpdateRelationship
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- UPDATE PROCEDURE FOR Relationship
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spUpdateRelationship]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spUpdateRelationship];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spUpdateRelationship]
    @ID uniqueidentifier,
    @RelationshipTypeID uniqueidentifier = NULL,
    @FromPersonID_Clear bit = 0,
    @FromPersonID uniqueidentifier = NULL,
    @FromOrganizationID_Clear bit = 0,
    @FromOrganizationID uniqueidentifier = NULL,
    @ToPersonID_Clear bit = 0,
    @ToPersonID uniqueidentifier = NULL,
    @ToOrganizationID_Clear bit = 0,
    @ToOrganizationID uniqueidentifier = NULL,
    @Title_Clear bit = 0,
    @Title nvarchar(255) = NULL,
    @StartDate_Clear bit = 0,
    @StartDate date = NULL,
    @EndDate_Clear bit = 0,
    @EndDate date = NULL,
    @Status nvarchar(50) = NULL,
    @Notes_Clear bit = 0,
    @Notes nvarchar(MAX) = NULL,
    @JobFunctionID_Clear bit = 0,
    @JobFunctionID uniqueidentifier = NULL,
    @SeniorityLevelID_Clear bit = 0,
    @SeniorityLevelID uniqueidentifier = NULL
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE
        [${flyway:defaultSchema}].[Relationship]
    SET
        [RelationshipTypeID] = ISNULL(@RelationshipTypeID, [RelationshipTypeID]),
        [FromPersonID] = CASE WHEN @FromPersonID_Clear = 1 THEN NULL ELSE ISNULL(@FromPersonID, [FromPersonID]) END,
        [FromOrganizationID] = CASE WHEN @FromOrganizationID_Clear = 1 THEN NULL ELSE ISNULL(@FromOrganizationID, [FromOrganizationID]) END,
        [ToPersonID] = CASE WHEN @ToPersonID_Clear = 1 THEN NULL ELSE ISNULL(@ToPersonID, [ToPersonID]) END,
        [ToOrganizationID] = CASE WHEN @ToOrganizationID_Clear = 1 THEN NULL ELSE ISNULL(@ToOrganizationID, [ToOrganizationID]) END,
        [Title] = CASE WHEN @Title_Clear = 1 THEN NULL ELSE ISNULL(@Title, [Title]) END,
        [StartDate] = CASE WHEN @StartDate_Clear = 1 THEN NULL ELSE ISNULL(@StartDate, [StartDate]) END,
        [EndDate] = CASE WHEN @EndDate_Clear = 1 THEN NULL ELSE ISNULL(@EndDate, [EndDate]) END,
        [Status] = ISNULL(@Status, [Status]),
        [Notes] = CASE WHEN @Notes_Clear = 1 THEN NULL ELSE ISNULL(@Notes, [Notes]) END,
        [JobFunctionID] = CASE WHEN @JobFunctionID_Clear = 1 THEN NULL ELSE ISNULL(@JobFunctionID, [JobFunctionID]) END,
        [SeniorityLevelID] = CASE WHEN @SeniorityLevelID_Clear = 1 THEN NULL ELSE ISNULL(@SeniorityLevelID, [SeniorityLevelID]) END,
        [__mj_UpdatedAt] = GETUTCDATE()
    WHERE
        [ID] = @ID

    -- Check if the update was successful
    IF @@ROWCOUNT = 0
        -- Nothing was updated, return no rows, but column structure from base view intact, semantically correct this way.
        SELECT TOP 0 * FROM [${flyway:defaultSchema}].[vwRelationships] WHERE 1=0
    ELSE
        -- Return the updated record so the caller can see the updated values and any calculated fields
        SELECT
                                        *
                                    FROM
                                        [${flyway:defaultSchema}].[vwRelationships]
                                    WHERE
                                        [ID] = @ID
                                    
END
GO

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateRelationship] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateRelationship] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateRelationship] TO [cdp_Developer], [cdp_Integration]
GO

------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the Relationship table
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[trgUpdateRelationship]', 'TR') IS NOT NULL
    DROP TRIGGER [${flyway:defaultSchema}].[trgUpdateRelationship];
GO
CREATE TRIGGER [${flyway:defaultSchema}].trgUpdateRelationship
ON [${flyway:defaultSchema}].[Relationship]
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE([__mj_UpdatedAt])
    BEGIN
        UPDATE
            [${flyway:defaultSchema}].[Relationship]
        SET
            __mj_UpdatedAt = GETUTCDATE()
        FROM
            [${flyway:defaultSchema}].[Relationship] AS _organicTable
        INNER JOIN
            INSERTED AS I ON
            _organicTable.[ID] = I.[ID];
    END
END;
GO

/* spUpdate Permissions for MJ_BizApps_Common: Relationships */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateRelationship] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateRelationship] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateRelationship] TO [cdp_Developer], [cdp_Integration];

/* spDelete SQL for MJ_BizApps_Common: Relationships */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Relationships
-- Item: spDeleteRelationship
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- DELETE PROCEDURE FOR Relationship
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spDeleteRelationship]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spDeleteRelationship];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spDeleteRelationship]
    @ID uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;

    DELETE FROM
        [${flyway:defaultSchema}].[Relationship]
    WHERE
        [ID] = @ID


    -- Check if the delete was successful
    IF @@ROWCOUNT = 0
        SELECT NULL AS [ID] -- Return NULL for all primary key fields to indicate no record was deleted
    ELSE
        SELECT @ID AS [ID] -- Return the primary key values to indicate we successfully deleted the record
END
GO
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteRelationship] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeleteRelationship] TO [cdp_Integration];

/* spDelete Permissions for MJ_BizApps_Common: Relationships */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteRelationship] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeleteRelationship] TO [cdp_Integration];

/* Index for Foreign Keys for SeniorityLevel */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Seniority Levels
-- Item: Index for Foreign Keys
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------;

/* Base View SQL for MJ_BizApps_Common: Seniority Levels */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Seniority Levels
-- Item: vwSeniorityLevels
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: Seniority Levels
-----               SCHEMA:      ${flyway:defaultSchema}
-----               BASE TABLE:  SeniorityLevel
-----               PRIMARY KEY: ID
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[vwSeniorityLevels]', 'V') IS NOT NULL
    DROP VIEW [${flyway:defaultSchema}].[vwSeniorityLevels];
GO

CREATE VIEW [${flyway:defaultSchema}].[vwSeniorityLevels]
AS
SELECT
    s.*
FROM
    [${flyway:defaultSchema}].[SeniorityLevel] AS s
GO
REVOKE SELECT ON [${flyway:defaultSchema}].[vwSeniorityLevels] FROM [cdp_Developer]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwSeniorityLevels] FROM [cdp_Integration]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwSeniorityLevels] FROM [cdp_UI]
GRANT SELECT ON [${flyway:defaultSchema}].[vwSeniorityLevels] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* Base View Permissions SQL for MJ_BizApps_Common: Seniority Levels */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Seniority Levels
-- Item: Permissions for vwSeniorityLevels
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

REVOKE SELECT ON [${flyway:defaultSchema}].[vwSeniorityLevels] FROM [cdp_Developer]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwSeniorityLevels] FROM [cdp_Integration]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwSeniorityLevels] FROM [cdp_UI]
GRANT SELECT ON [${flyway:defaultSchema}].[vwSeniorityLevels] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* spCreate SQL for MJ_BizApps_Common: Seniority Levels */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Seniority Levels
-- Item: spCreateSeniorityLevel
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- CREATE PROCEDURE FOR SeniorityLevel
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spCreateSeniorityLevel]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spCreateSeniorityLevel];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spCreateSeniorityLevel]
    @ID uniqueidentifier = NULL,
    @Name nvarchar(100),
    @Description_Clear bit = 0,
    @Description nvarchar(MAX) = NULL,
    @Sequence int = NULL,
    @Status nvarchar(20) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @InsertedRow TABLE ([ID] UNIQUEIDENTIFIER)

    IF @ID IS NOT NULL
    BEGIN
        -- User provided a value, use it
        INSERT INTO [${flyway:defaultSchema}].[SeniorityLevel]
            (
                [ID],
                [Name],
                [Description],
                [Sequence],
                [Status]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @ID,
                @Name,
                CASE WHEN @Description_Clear = 1 THEN NULL ELSE ISNULL(@Description, NULL) END,
                ISNULL(@Sequence, 0),
                ISNULL(@Status, 'Active')
            )
    END
    ELSE
    BEGIN
        -- No value provided, let database use its default (e.g., NEWSEQUENTIALID())
        INSERT INTO [${flyway:defaultSchema}].[SeniorityLevel]
            (
                [Name],
                [Description],
                [Sequence],
                [Status]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @Name,
                CASE WHEN @Description_Clear = 1 THEN NULL ELSE ISNULL(@Description, NULL) END,
                ISNULL(@Sequence, 0),
                ISNULL(@Status, 'Active')
            )
    END
    -- return the new record from the base view, which might have some calculated fields
    DECLARE @__mj_InsertedID UNIQUEIDENTIFIER = (SELECT TOP (1) [ID] FROM @InsertedRow);
    SELECT * FROM [${flyway:defaultSchema}].[vwSeniorityLevels] WHERE [ID] = @__mj_InsertedID
END
GO
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateSeniorityLevel] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateSeniorityLevel] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateSeniorityLevel] TO [cdp_Developer], [cdp_Integration];

/* spCreate Permissions for MJ_BizApps_Common: Seniority Levels */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateSeniorityLevel] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateSeniorityLevel] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateSeniorityLevel] TO [cdp_Developer], [cdp_Integration];

/* spUpdate SQL for MJ_BizApps_Common: Seniority Levels */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Seniority Levels
-- Item: spUpdateSeniorityLevel
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- UPDATE PROCEDURE FOR SeniorityLevel
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spUpdateSeniorityLevel]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spUpdateSeniorityLevel];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spUpdateSeniorityLevel]
    @ID uniqueidentifier,
    @Name nvarchar(100) = NULL,
    @Description_Clear bit = 0,
    @Description nvarchar(MAX) = NULL,
    @Sequence int = NULL,
    @Status nvarchar(20) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE
        [${flyway:defaultSchema}].[SeniorityLevel]
    SET
        [Name] = ISNULL(@Name, [Name]),
        [Description] = CASE WHEN @Description_Clear = 1 THEN NULL ELSE ISNULL(@Description, [Description]) END,
        [Sequence] = ISNULL(@Sequence, [Sequence]),
        [Status] = ISNULL(@Status, [Status]),
        [__mj_UpdatedAt] = GETUTCDATE()
    WHERE
        [ID] = @ID

    -- Check if the update was successful
    IF @@ROWCOUNT = 0
        -- Nothing was updated, return no rows, but column structure from base view intact, semantically correct this way.
        SELECT TOP 0 * FROM [${flyway:defaultSchema}].[vwSeniorityLevels] WHERE 1=0
    ELSE
        -- Return the updated record so the caller can see the updated values and any calculated fields
        SELECT
                                        *
                                    FROM
                                        [${flyway:defaultSchema}].[vwSeniorityLevels]
                                    WHERE
                                        [ID] = @ID
                                    
END
GO

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateSeniorityLevel] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateSeniorityLevel] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateSeniorityLevel] TO [cdp_Developer], [cdp_Integration]
GO

------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the SeniorityLevel table
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[trgUpdateSeniorityLevel]', 'TR') IS NOT NULL
    DROP TRIGGER [${flyway:defaultSchema}].[trgUpdateSeniorityLevel];
GO
CREATE TRIGGER [${flyway:defaultSchema}].trgUpdateSeniorityLevel
ON [${flyway:defaultSchema}].[SeniorityLevel]
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE([__mj_UpdatedAt])
    BEGIN
        UPDATE
            [${flyway:defaultSchema}].[SeniorityLevel]
        SET
            __mj_UpdatedAt = GETUTCDATE()
        FROM
            [${flyway:defaultSchema}].[SeniorityLevel] AS _organicTable
        INNER JOIN
            INSERTED AS I ON
            _organicTable.[ID] = I.[ID];
    END
END;
GO

/* spUpdate Permissions for MJ_BizApps_Common: Seniority Levels */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateSeniorityLevel] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateSeniorityLevel] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateSeniorityLevel] TO [cdp_Developer], [cdp_Integration];

/* spDelete SQL for MJ_BizApps_Common: Seniority Levels */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Seniority Levels
-- Item: spDeleteSeniorityLevel
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- DELETE PROCEDURE FOR SeniorityLevel
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spDeleteSeniorityLevel]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spDeleteSeniorityLevel];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spDeleteSeniorityLevel]
    @ID uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;

    DELETE FROM
        [${flyway:defaultSchema}].[SeniorityLevel]
    WHERE
        [ID] = @ID


    -- Check if the delete was successful
    IF @@ROWCOUNT = 0
        SELECT NULL AS [ID] -- Return NULL for all primary key fields to indicate no record was deleted
    ELSE
        SELECT @ID AS [ID] -- Return the primary key values to indicate we successfully deleted the record
END
GO
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteSeniorityLevel] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteSeniorityLevel] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeleteSeniorityLevel] TO [cdp_Developer], [cdp_Integration];

/* spDelete Permissions for MJ_BizApps_Common: Seniority Levels */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteSeniorityLevel] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteSeniorityLevel] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeleteSeniorityLevel] TO [cdp_Developer], [cdp_Integration];

/* SQL text to insert 5 new entity field(s) */

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '42088924-b32f-46fb-800f-8b4e41c2058a' OR (EntityID = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' AND Name = 'RootSupervisorPersonID')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '42088924-b32f-46fb-800f-8b4e41c2058a',
            '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F', -- Entity: MJ_BizApps_Common: People
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F'),
            'RootSupervisorPersonID',
            'Root Supervisor Person ID',
            NULL,
            'uniqueidentifier',
            16,
            0,
            0,
            1,
            NULL,
            0,
            0,
            1,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '463d7ea8-e781-41a5-9ddd-6704be7d0a68' OR (EntityID = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' AND Name = 'SupervisorPersonIDDepth')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '463d7ea8-e781-41a5-9ddd-6704be7d0a68',
            '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F', -- Entity: MJ_BizApps_Common: People
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F'),
            'SupervisorPersonIDDepth',
            'Supervisor Person ID Depth',
            NULL,
            'int',
            4,
            10,
            0,
            1,
            NULL,
            0,
            0,
            1,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'fa3c6579-a7ce-4d26-9240-4879c03ca017' OR (EntityID = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' AND Name = 'SupervisorPersonIDPath')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'fa3c6579-a7ce-4d26-9240-4879c03ca017',
            '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F', -- Entity: MJ_BizApps_Common: People
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F'),
            'SupervisorPersonIDPath',
            'Supervisor Person ID Path',
            NULL,
            'nvarchar',
            -1,
            0,
            0,
            1,
            NULL,
            0,
            0,
            1,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'c38e53c8-edaf-4edb-a987-568f87f7b9fd' OR (EntityID = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' AND Name = 'SupervisorPersonIDIsLeaf')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'c38e53c8-edaf-4edb-a987-568f87f7b9fd',
            '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F', -- Entity: MJ_BizApps_Common: People
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F'),
            'SupervisorPersonIDIsLeaf',
            'Supervisor Person ID Is Leaf',
            NULL,
            'bit',
            1,
            1,
            0,
            1,
            NULL,
            0,
            0,
            1,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '1f1f4ca6-6b82-4ad0-b4d5-71c78d3515d0' OR (EntityID = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' AND Name = 'SupervisorPersonIDChildCount')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '1f1f4ca6-6b82-4ad0-b4d5-71c78d3515d0',
            '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F', -- Entity: MJ_BizApps_Common: People
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F'),
            'SupervisorPersonIDChildCount',
            'Supervisor Person ID Child Count',
            NULL,
            'int',
            4,
            10,
            0,
            1,
            NULL,
            0,
            0,
            1,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

/* SQL text to sync entity indexes (2 added, 0 updated, 0 removed) */
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '3ee810b6-28e0-46cb-9c30-3960bc32cde2', '9C48DF77-E4A1-4ADB-AABF-916F5798B894', 'IDX_AUTO_MJ_FKEY_ActivityLink_RecordID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '9C48DF77-E4A1-4ADB-AABF-916F5798B894' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_ActivityLink_RecordID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '2c67206b-fde1-4561-8003-3f255d5a6935', ei.[ID], '5A697780-0A1A-4335-840E-90F6E8B1F432', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '9C48DF77-E4A1-4ADB-AABF-916F5798B894' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_ActivityLink_RecordID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '891ab6cb-636c-4ca4-8bac-594767a8540c', 'F2FC2E85-B210-43A9-8565-290AD9D0C6E7', 'IDX_AUTO_MJ_FKEY_AddressLink_RecordID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'F2FC2E85-B210-43A9-8565-290AD9D0C6E7' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_AddressLink_RecordID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'ba86c03f-23e2-4415-9d81-0abf4433a1f8', ei.[ID], '8E6C198E-773E-4582-B020-7C7A9716B2C8', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'F2FC2E85-B210-43A9-8565-290AD9D0C6E7' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_AddressLink_RecordID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);

/* Refresh custom base views for modified entities so schema changes are picked up */
EXEC sp_refreshview '${flyway:defaultSchema}.vwOrganizationsGenerated';
IF OBJECT_ID('[${flyway:defaultSchema}].[vwOrganizations]', 'V') IS NOT NULL
BEGIN
    EXEC sp_executesql N'EXEC sp_refreshview ''${flyway:defaultSchema}.vwOrganizations'';';
END

EXEC sp_refreshview '${flyway:defaultSchema}.vwPeopleGenerated';
IF OBJECT_ID('[${flyway:defaultSchema}].[vwPeople]', 'V') IS NOT NULL
BEGIN
    EXEC sp_executesql N'EXEC sp_refreshview ''${flyway:defaultSchema}.vwPeople'';';
END

EXEC sp_refreshview '${flyway:defaultSchema}.vwRelationshipsGenerated';
IF OBJECT_ID('[${flyway:defaultSchema}].[vwRelationships]', 'V') IS NOT NULL
BEGIN
    EXEC sp_executesql N'EXEC sp_refreshview ''${flyway:defaultSchema}.vwRelationships'';';
END;


-- =============================================================================
-- END OF CODEGEN OUTPUT. Hand-written from here.
-- =============================================================================

-- `omitRecurringScriptsFromLog: true` omits `spUpdateExistingEntityFieldsFromSchema`
-- from the CodeGen run log. After 6.3.0-edge.4 regenerates base views, re-sync the
-- 3 entities whose `IsVirtual = 1` view-joined columns changed nullability
-- (`AllowsNull` 0 -> 1) so a host built from migrations matches a second CodeGen pass:
--   - Activity Sync Connection Rule Sets: ActivitySyncConnection, ActivitySyncRuleSet
--   - Address Links: AddressType, Entity
--   - Contact Methods: ContactType
-- Entity-scoped, never schema-wide, so untouched entities are not reconciled here.
EXEC [${mjSchema}].[spUpdateExistingEntityFieldsFromSchema] @ExcludedSchemaNames='', @EntityIDs='D2A4DA75-FCCD-4196-B6EB-0C15B28C95B0,F2FC2E85-B210-43A9-8565-290AD9D0C6E7,32C45078-D33B-4760-9BE5-0DF7F483F591', @IncludedSchemaNames='${flyway:defaultSchema}';
GO
