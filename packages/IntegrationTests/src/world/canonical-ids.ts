/**
 * Deterministic RFC-4122 UUID registry for every canonical (non-scratch)
 * COM-WORLD record seeded by `common-world`.
 *
 * Never use NEWID() or random UUIDs for canonical world records: Layer 2/3
 * apps and regression tests reference these records through
 * `world-manifest.common.json`.
 */
import { WORLD_EMAIL_DOMAIN } from '../entity-names.js';

export const COMMON_WORLD_APP_SLUG = 'mj-bizapps-common';
export const COMMON_WORLD_SEED_TEST_ID = 'IT-COMMON-0001';

export interface CanonicalOrganizationDef {
    ID: string;
    Code: string;
    Name: string;
    Type: string;
    Email: string;
    Parent?: string;
}

export interface CanonicalPersonDef {
    ID: string;
    Slug: string;
    Email: string;
    First: string;
    Last: string;
    Title: string;
    Org?: string;
    ContactMethodID: string;
}

export interface CanonicalAddressDef {
    ID: string;
    LinkID: string;
    Key: string;
    Line1: string;
    City: string;
    State: string;
    Postal: string;
    Org: string;
}

export interface CanonicalRelationshipDef {
    ID: string;
    Key: string;
    Email: string;
    Org: string;
    Title: string;
}

export const CANONICAL_ORGANIZATIONS: ReadonlyArray<CanonicalOrganizationDef> = [
    { ID: 'EBC342DF-150D-4E6F-863E-3B0A5655D085', Code: 'RIV', Name: 'Riverside Library', Type: 'Non-Profit', Email: `hello@riverside.${WORLD_EMAIL_DOMAIN}` },
    { ID: '3D41DB88-EDE8-4251-AF34-83D26BCC0FE1', Code: 'BCP', Name: 'Blue Cypress Press', Type: 'Corporation', Email: `hello@bcp.${WORLD_EMAIL_DOMAIN}` },
    { ID: 'D4FED8A5-72B4-4819-9DFA-F434BFB0148C', Code: 'HH', Name: 'Harbor House', Type: 'LLC', Email: `desk@harbor.${WORLD_EMAIL_DOMAIN}` },
    { ID: '7B9CFD7A-CAA8-497C-9864-74FB12471F05', Code: 'NGS', Name: 'Northgate Schools', Type: 'Educational Institution', Email: `office@ngs.${WORLD_EMAIL_DOMAIN}` },
    { ID: '1DD4D7E6-A607-43D5-832E-CE91742896A6', Code: 'SUM', Name: 'Summit University', Type: 'Educational Institution', Email: `hello@summit.${WORLD_EMAIL_DOMAIN}` },
    { ID: 'CC7C5321-59EA-450A-8107-21A1DB10C9AF', Code: 'ATL', Name: 'Atlas Athletics', Type: 'LLC', Email: `desk@atlas.${WORLD_EMAIL_DOMAIN}` },
    { ID: 'FD073498-0D2E-4B9B-A75A-181F36CA8D69', Code: 'IMP', Name: 'Blue Cypress Imprint', Type: 'Corporation', Email: `imprint@bcp.${WORLD_EMAIL_DOMAIN}`, Parent: 'BCP' },
];

export const CANONICAL_PEOPLE: ReadonlyArray<CanonicalPersonDef> = [
    { ID: '2D4C8FEE-C545-4A4F-A184-D69FA8B631DD', Slug: 'nora-calhoun', Email: `nora.calhoun@${WORLD_EMAIL_DOMAIN}`, First: 'Nora', Last: 'Calhoun', Title: 'Director', Org: 'RIV', ContactMethodID: 'C05323B1-6BA2-4B14-8B5A-1D10D256C0D1' },
    { ID: '88433FA0-1D2F-47AB-A444-448392AA3D80', Slug: 'james-whitaker', Email: `james.whitaker@${WORLD_EMAIL_DOMAIN}`, First: 'James', Last: 'Whitaker', Title: 'Acquisitions Librarian', Org: 'RIV', ContactMethodID: '0A8333B7-D7A5-4B4B-BE30-186695096C24' },
    { ID: 'CDA71A74-A365-45B5-9CD1-FBC3E294AA7F', Slug: 'elena-voss', Email: `elena.voss@${WORLD_EMAIL_DOMAIN}`, First: 'Elena', Last: 'Voss', Title: "Children's Librarian", Org: 'RIV', ContactMethodID: 'D57F3ABC-7B55-43FD-9E52-2A29B552A627' },
    { ID: '76EEAE74-EFDA-4242-A98E-437E54C46DCB', Slug: 'ada-lovelace', Email: `ada.lovelace@${WORLD_EMAIL_DOMAIN}`, First: 'Ada', Last: 'Lovelace', Title: 'Editor in Chief', Org: 'BCP', ContactMethodID: 'D6D1017C-F75C-4975-A64B-3E5F8CC983C6' },
    { ID: 'F3A57E94-06F0-41F0-B362-712E52B267BD', Slug: 'charles-babbage', Email: `charles.babbage@${WORLD_EMAIL_DOMAIN}`, First: 'Charles', Last: 'Babbage', Title: 'Publisher', Org: 'BCP', ContactMethodID: 'B72C7D3B-7B3C-4959-B4B6-8D446B735A22' },
    { ID: '75CD8D93-BC35-46F3-8E5C-4E52A055E87E', Slug: 'grace-hopper', Email: `grace.hopper@${WORLD_EMAIL_DOMAIN}`, First: 'Grace', Last: 'Hopper', Title: 'Counsel', Org: 'HH', ContactMethodID: 'B6A5ED15-7DB1-4C5C-BE34-07B33AE69BDA' },
    { ID: 'D0DE21C5-93AD-42D3-9BD8-A29CFD2250F5', Slug: 'alan-turing', Email: `alan.turing@${WORLD_EMAIL_DOMAIN}`, First: 'Alan', Last: 'Turing', Title: 'Faculty', Org: 'SUM', ContactMethodID: 'F18F9E7F-8C8B-40D8-915C-F701F546C84B' },
    { ID: 'DA7BD5DF-9601-4F05-A6B8-0968EF0ADC6E', Slug: 'jordan-blake', Email: `jordan.blake@${WORLD_EMAIL_DOMAIN}`, First: 'Jordan', Last: 'Blake', Title: 'Independent', ContactMethodID: '39FB07F1-3ED4-4789-BEB6-87C79FD8F742' },
    { ID: 'E7719B23-86AE-4E52-BFE5-29B93708E18A', Slug: 'marcus-webb', Email: `marcus.webb@${WORLD_EMAIL_DOMAIN}`, First: 'Marcus', Last: 'Webb', Title: 'Coach', Org: 'ATL', ContactMethodID: '8B62A777-38C6-44E2-AA23-1530919EE1E1' },
    { ID: '68AB171C-0199-41BD-8DCA-11A665827918', Slug: 'priya-shah', Email: `priya.shah@${WORLD_EMAIL_DOMAIN}`, First: 'Priya', Last: 'Shah', Title: 'CFO', Org: 'BCP', ContactMethodID: 'C7CEEF78-201E-4213-906D-CCC7C11A007A' },
    { ID: 'F23CB909-4798-4B92-B3F3-01A3757350ED', Slug: 'alex-chen', Email: `alex.chen@${WORLD_EMAIL_DOMAIN}`, First: 'Alex', Last: 'Chen', Title: 'Controller', Org: 'BCP', ContactMethodID: '06CF610B-8856-4CFE-AC52-A69253C22116' },
    { ID: '9CC156AE-DA7F-45AD-82DA-0C6BED3C6BBE', Slug: 'marcus-lee', Email: `marcus.lee@${WORLD_EMAIL_DOMAIN}`, First: 'Marcus', Last: 'Lee', Title: 'General Counsel', Org: 'BCP', ContactMethodID: '26C4812D-DB30-48E5-A431-E111F1209F80' },
    { ID: 'B8CF42FB-5B1A-4852-B7A0-7B61F6794B78', Slug: 'dana-ortiz', Email: `dana.ortiz@${WORLD_EMAIL_DOMAIN}`, First: 'Dana', Last: 'Ortiz', Title: 'Internal Audit Director', Org: 'BCP', ContactMethodID: 'D42B65C4-6DA3-4508-B2CB-4D536024F85E' },
    { ID: '83E276D3-86AA-4EFB-BCAC-38B44BE3B4C2', Slug: 'jordan-hale', Email: `jordan.hale@${WORLD_EMAIL_DOMAIN}`, First: 'Jordan', Last: 'Hale', Title: 'VP Membership', Org: 'BCP', ContactMethodID: 'CD5D0C83-2E2E-42BE-967C-E0C713778A1D' },
    { ID: 'BCFD9431-A588-4C6D-8112-85803D52EE8E', Slug: 'sam-rivera', Email: `sam.rivera@${WORLD_EMAIL_DOMAIN}`, First: 'Sam', Last: 'Rivera', Title: 'Board Member', Org: 'BCP', ContactMethodID: 'B844F043-1385-4754-8866-B5BFEBD36347' },
    { ID: 'F0B32CFD-9EB5-4B14-AE9D-229E26009DAC', Slug: 'casey-ng', Email: `casey.ng@${WORLD_EMAIL_DOMAIN}`, First: 'Casey', Last: 'Ng', Title: 'Board Member', Org: 'BCP', ContactMethodID: 'DB87E846-A2BE-4777-BA5F-75CA3FC09FE8' },
    { ID: 'E9EC01B4-FCDB-4E15-A830-06D0E1DF972A', Slug: 'riley-brooks', Email: `riley.brooks@${WORLD_EMAIL_DOMAIN}`, First: 'Riley', Last: 'Brooks', Title: 'Board Member', Org: 'BCP', ContactMethodID: '888D56C5-2EB8-4F20-A962-ED8C26F9E345' },
    { ID: '1746EBEB-2E96-4333-ACF5-D3353A54FB89', Slug: 'morgan-ellis', Email: `morgan.ellis@${WORLD_EMAIL_DOMAIN}`, First: 'Morgan', Last: 'Ellis', Title: 'Board Member', Org: 'BCP', ContactMethodID: '34664831-6E96-4BB4-AC8C-9D60A1054974' },
    { ID: 'C00AA958-C187-4C65-9C94-42CF15A4486F', Slug: 'taylor-kim', Email: `taylor.kim@${WORLD_EMAIL_DOMAIN}`, First: 'Taylor', Last: 'Kim', Title: 'Board Member', Org: 'BCP', ContactMethodID: '120E6EF0-196F-4C03-A5EC-371CC30A103B' },
    { ID: '8E16AF45-6F8B-405C-8C35-6E02DF7BA0E3', Slug: 'jamie-walsh', Email: `jamie.walsh@${WORLD_EMAIL_DOMAIN}`, First: 'Jamie', Last: 'Walsh', Title: 'Board Member', Org: 'BCP', ContactMethodID: 'E7A248E9-AD15-4B54-B025-9E3DDB3933FD' },
    { ID: 'A6C03E8B-1D19-423E-9F05-5BEA7052B727', Slug: 'devon-patel', Email: `devon.patel@${WORLD_EMAIL_DOMAIN}`, First: 'Devon', Last: 'Patel', Title: 'Program Director', Org: 'BCP', ContactMethodID: 'ED59B750-0AAD-4A5F-B8D4-1879BAD081E9' },
    { ID: 'ACD6E391-512E-4E90-8FA8-F42ED3154542', Slug: 'owen-park', Email: `owen.park@${WORLD_EMAIL_DOMAIN}`, First: 'Owen', Last: 'Park', Title: 'Trustee', Org: 'BCP', ContactMethodID: 'E23C3F9A-D04A-4011-B6A1-E3DAEDEC0B32' },
    { ID: '7F24CDA4-5B40-4415-8B26-F643C8A175E0', Slug: 'lea-okonkwo', Email: `lea.okonkwo@${WORLD_EMAIL_DOMAIN}`, First: 'Lea', Last: 'Okonkwo', Title: 'Trustee', Org: 'BCP', ContactMethodID: 'AE302C11-7E82-414E-87E8-CF95CC187442' },
    { ID: 'F763FE8F-751D-4915-B4BF-E62980413D14', Slug: 'frank-ibarra', Email: `frank.ibarra@${WORLD_EMAIL_DOMAIN}`, First: 'Frank', Last: 'Ibarra', Title: 'Trustee', Org: 'BCP', ContactMethodID: '03FD83F7-C100-48CF-8F1B-812333C9E7A4' },
    { ID: '2FEC60A7-4B86-4D1A-9B13-681D5ACE4D38', Slug: 'gita-raman', Email: `gita.raman@${WORLD_EMAIL_DOMAIN}`, First: 'Gita', Last: 'Raman', Title: 'Trustee', Org: 'BCP', ContactMethodID: '4FD856C7-4135-4856-B818-6CFC7945379C' },
    { ID: '1D90571D-A674-44E0-8ED7-957F3AD21884', Slug: 'henry-cho', Email: `henry.cho@${WORLD_EMAIL_DOMAIN}`, First: 'Henry', Last: 'Cho', Title: 'Trustee', Org: 'BCP', ContactMethodID: '27E0159A-02BA-4D54-ACE1-16F324E9D965' },
    { ID: '7357033F-03A2-4EBB-B80C-0323744127FA', Slug: 'iris-bennett', Email: `iris.bennett@${WORLD_EMAIL_DOMAIN}`, First: 'Iris', Last: 'Bennett', Title: 'Trustee', Org: 'BCP', ContactMethodID: '0503B4BD-A006-42F6-8E1B-2339A7BF62F7' },
    { ID: 'AC026DB4-76CD-4289-9D07-7F767E660A17', Slug: 'nico-alvarez', Email: `nico.alvarez@${WORLD_EMAIL_DOMAIN}`, First: 'Nico', Last: 'Alvarez', Title: 'Trustee', Org: 'BCP', ContactMethodID: 'DEFCF81A-DE87-48D4-ACF5-06FDA0BEA203' },
    { ID: '5BAF18EF-477D-4341-B1F1-D869ABB5C1F7', Slug: 'sasha-petrov', Email: `sasha.petrov@${WORLD_EMAIL_DOMAIN}`, First: 'Sasha', Last: 'Petrov', Title: 'Trustee', Org: 'BCP', ContactMethodID: '2620F694-2F4A-4210-A121-8A3523202F24' },
    { ID: '07892FAD-A52D-4372-8711-14F4438916DC', Slug: 'quinn-delgado', Email: `quinn.delgado@${WORLD_EMAIL_DOMAIN}`, First: 'Quinn', Last: 'Delgado', Title: 'Trustee', Org: 'BCP', ContactMethodID: '52D59F82-31A8-40C4-BEE0-DCC5E4BF1D67' },
    { ID: '3ED58A45-A328-4823-A0F3-B448A5DAF805', Slug: 'blake-nguyen', Email: `blake.nguyen@${WORLD_EMAIL_DOMAIN}`, First: 'Blake', Last: 'Nguyen', Title: 'Trustee', Org: 'BCP', ContactMethodID: '40C03BDD-A181-4804-A2B8-AED93D372636' },
    { ID: '7D531C2B-DE52-4F5F-ABC0-AAC8E0FE468B', Slug: 'robin-shaw', Email: `robin.shaw@${WORLD_EMAIL_DOMAIN}`, First: 'Robin', Last: 'Shaw', Title: 'Public Health Advisor', Org: 'RIV', ContactMethodID: '57BD6845-F881-4D2C-A443-E3C66E5D9017' },
    { ID: 'E1D8A006-4DE6-43DC-AA3A-784C59E19B3D', Slug: 'pat-iyer', Email: `pat.iyer@${WORLD_EMAIL_DOMAIN}`, First: 'Pat', Last: 'Iyer', Title: 'Operations Lead', Org: 'BCP', ContactMethodID: 'B748CC74-BBCC-4A62-BE7F-22B2DE463BD3' },
    { ID: '51A1679F-0793-4EA7-9019-01A36A35B620', Slug: 'ruth-adeleke', Email: `ruth.adeleke@${WORLD_EMAIL_DOMAIN}`, First: 'Ruth', Last: 'Adeleke', Title: 'Abstract Chair', Org: 'SUM', ContactMethodID: '1EE81D42-8732-4AF6-B19A-1904C3107AC7' },
    { ID: '9C6EC032-4B53-4845-ACB1-BFDDCF41BA32', Slug: 'mina-choi', Email: `mina.choi@${WORLD_EMAIL_DOMAIN}`, First: 'Mina', Last: 'Choi', Title: 'Reviewer', Org: 'SUM', ContactMethodID: 'E5F0DBD6-DE45-4840-9301-EF148094FF6C' },
    { ID: '7B39439B-DC43-4B8E-BC71-DDC7F86B6828', Slug: 'paul-okeke', Email: `paul.okeke@${WORLD_EMAIL_DOMAIN}`, First: 'Paul', Last: 'Okeke', Title: 'Reviewer', Org: 'SUM', ContactMethodID: '5663F95D-BF35-4306-96FF-B453A21DFBDC' },
    { ID: '8CB1E240-EE80-426C-BC1F-4D3645123D3A', Slug: 'yara-said', Email: `yara.said@${WORLD_EMAIL_DOMAIN}`, First: 'Yara', Last: 'Said', Title: 'Reviewer', Org: 'NGS', ContactMethodID: '2E82EBF8-ACDE-47CA-830B-46B39F25960D' },
    { ID: '6D6C1696-5536-4CA4-B917-18F580161A6F', Slug: 'theo-brandt', Email: `theo.brandt@${WORLD_EMAIL_DOMAIN}`, First: 'Theo', Last: 'Brandt', Title: 'Reviewer', Org: 'HH', ContactMethodID: 'AB388C3B-A153-4070-ABC0-642B9A47B945' },
    { ID: 'B6427C02-EB5C-485E-A020-1A867B01B13F', Slug: 'lin-zhao', Email: `lin.zhao@${WORLD_EMAIL_DOMAIN}`, First: 'Lin', Last: 'Zhao', Title: 'Reviewer', Org: 'SUM', ContactMethodID: 'FDCFAD40-175A-4180-BD1D-1A25DB5888AD' },
    { ID: '017925D2-6AEA-4212-A268-C11101044805', Slug: 'cole-mendez', Email: `cole.mendez@${WORLD_EMAIL_DOMAIN}`, First: 'Cole', Last: 'Mendez', Title: 'Reviewer', Org: 'ATL', ContactMethodID: 'EE4B429B-D32E-4C91-883E-E57868D87BDF' },
];

export const CANONICAL_ADDRESSES: ReadonlyArray<CanonicalAddressDef> = [
    { ID: '8FFC299A-0C80-4AF7-B3A8-AF491BA8A1EC', LinkID: 'EC2B9CE5-A94C-4DE5-89B0-7C2D26828895', Key: 'RIV-HQ', Line1: '100 River Walk', City: 'Riverside', State: 'CA', Postal: '92501', Org: 'RIV' },
    { ID: 'F6FFD540-316C-40F3-B05D-616CFC151130', LinkID: 'F597E0D6-C85C-4EA1-9381-84E999D63C03', Key: 'BCP-HQ', Line1: '44 Cypress Lane', City: 'Santa Clara', State: 'CA', Postal: '95050', Org: 'BCP' },
    { ID: '38C6ECCB-57D2-4644-A7B8-6D09A9B29962', LinkID: '11A1378D-3969-46E8-8038-31ED549EC029', Key: 'HH-HQ', Line1: '12 Harbor Way', City: 'Oakland', State: 'CA', Postal: '94607', Org: 'HH' },
];

export const CANONICAL_RELATIONSHIPS: ReadonlyArray<CanonicalRelationshipDef> = [
    { ID: '929E1582-A78E-4F9E-A050-40DD6BFB1468', Key: 'nora-calhoun-riv', Email: `nora.calhoun@${WORLD_EMAIL_DOMAIN}`, Org: 'RIV', Title: 'Director' },
    { ID: '08328234-1152-43C5-9205-A3B3BC722A0D', Key: 'ada-lovelace-bcp', Email: `ada.lovelace@${WORLD_EMAIL_DOMAIN}`, Org: 'BCP', Title: 'Staff' },
    { ID: '5739C912-BDF4-4C04-B096-B40FAA7FDB78', Key: 'grace-hopper-hh', Email: `grace.hopper@${WORLD_EMAIL_DOMAIN}`, Org: 'HH', Title: 'Staff' },
    { ID: 'B87FC5DE-6803-48C2-BEE9-B6DE0C293D23', Key: 'alan-turing-sum', Email: `alan.turing@${WORLD_EMAIL_DOMAIN}`, Org: 'SUM', Title: 'Staff' },
    { ID: '7F1B71E8-77A4-49A1-A2F9-3A9C7ED44780', Key: 'priya-shah-ngs', Email: `priya.shah@${WORLD_EMAIL_DOMAIN}`, Org: 'NGS', Title: 'Staff' },
    { ID: 'EA36168E-F68E-4268-B135-F81AD6F84C6E', Key: 'marcus-webb-atl', Email: `marcus.webb@${WORLD_EMAIL_DOMAIN}`, Org: 'ATL', Title: 'Staff' },
];
