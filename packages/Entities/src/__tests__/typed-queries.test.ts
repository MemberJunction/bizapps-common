import { describe, expect, it } from 'vitest';
import { Queries } from '../index.js';

describe('generated typed query exports', () => {
    it('exports all three approved reusable Common query descriptors from the package entry', () => {
        expect(Queries.Common.CommonActivityWithContactHistory).toMatchObject({
            QueryID: '6C0A1000-0001-4000-A000-00000000000F',
            Path: 'Common/Common: Activity With Contact History',
        });
        expect(Queries.Common.CommonPartyLookupOrganizations).toMatchObject({
            QueryID: '90E212A2-5E1B-46DC-B468-38B6AF5E2352',
            Path: 'Common/Common: Party Lookup Organizations',
        });
        expect(Queries.Common.CommonPartyLookupPeople).toMatchObject({
            QueryID: '42438426-39E0-41A9-A40C-12BAE6487BFC',
            Path: 'Common/Common: Party Lookup People',
        });

        for (const descriptor of Object.values(Queries.Common)) {
            expect(descriptor.Signature).toMatch(/^sha256:[0-9a-f]{64}$/);
            expect(descriptor.RowSchema).toBeDefined();
        }
    });
});
