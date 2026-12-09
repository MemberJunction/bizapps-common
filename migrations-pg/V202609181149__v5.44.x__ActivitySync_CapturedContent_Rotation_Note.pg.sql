-- =============================================================================
-- Migration: V202609181149__v5.44.x__ActivitySync_CapturedContent_Rotation_Note.pg.sql
-- Description: Document key-rotation caveat on ActivitySyncRunDetail.CapturedContent
--              and mirror to EntityField.Description.
-- =============================================================================

SET search_path TO ${flyway:defaultSchema}, public;
SET standard_conforming_strings = on;

COMMENT ON COLUMN ${flyway:defaultSchema}."ActivitySyncRunDetail"."CapturedContent" IS
    'Ciphertext, always — never plaintext, whatever the policy. Present only when the effective SkippedContentPolicy allows retention, and always paired with the EncryptionKeyID that opens it (CK_ActivitySyncRunDetail_ContentKey). Encrypted through MJ''s EncryptionEngine against an MJ: Encryption Keys row; this app never implements its own crypto. ROTATING THAT KEY MAKES EXISTING ROWS UNREADABLE: rotation re-encrypts only fields declared with Encrypt = 1, this column is encrypted by calling the engine directly, and the stored value records which key opened it but not which version — so a rotation skips these rows silently and the next read of them fails. Retain content here only for as long as the key behind it will not be rotated, or rotate with a plan for this column. Tracked upstream as MemberJunction/MJ#4580.';

UPDATE ${mjSchema}."EntityField" AS ef
SET "Description" = col_description(c.oid, a.attnum),
    "__mj_UpdatedAt" = NOW()
FROM pg_namespace AS n
JOIN pg_class AS c ON c.relnamespace = n.oid AND c.relname = 'ActivitySyncRunDetail'
JOIN pg_attribute AS a ON a.attrelid = c.oid AND a.attname = 'CapturedContent' AND a.attnum > 0 AND NOT a.attisdropped
WHERE LOWER(n.nspname) = LOWER('${flyway:defaultSchema}')
  AND ef."ID" = '7905d4d1-557e-4693-92a9-8cd497d793cd'
  AND col_description(c.oid, a.attnum) IS NOT NULL;
