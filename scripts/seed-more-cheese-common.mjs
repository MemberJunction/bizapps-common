#!/usr/bin/env node
/**
 * International Cheese Federation (ICF) — "More Cheese" BizApps Common Showcase Seeder
 *
 * Self-contained, 100% public-safe, idempotent seeder that populates a rich ICF party
 * directory across MJ_BizApps_Common:
 *   - 7 ICF MJ Users (Claire Dubois auto-login presenter + 6 supporting/RLS personas)
 *   - 16 Organizations with multi-level ParentID hierarchy (ICF HQ, 4 Regional Chapters,
 *     member creameries, cooperatives, research institutes, and subsidiaries)
 *   - 16 People with SVG avatars, bios, seniority levels, and supervisor chains
 *   - 14 Physical Addresses & polymorphic Address Links (Work, Billing, Mailing, Legal)
 *   - 32 Contact Methods & Consent Preferences (Marketing + Transactional Opt-In/Opt-Out)
 *   - 26 Typed Relationships (Employee, Board Member, Member, Partner, Vendor, Reports To)
 *   - 14 Unified Timeline Activities & polymorphic Activity Links (Internal + Private RLS)
 *
 * Usage:
 *   pnpm run seed:showcase
 *   node scripts/seed-more-cheese-common.mjs
 *   node scripts/seed-more-cheese-common.mjs --presenter claire.dubois@morecheese.org
 */
import { existsSync, readFileSync } from 'node:fs';
import { createRequire } from 'node:module';
import { dirname, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const __filename = fileURLToPath(import.meta.url);
const __dirname = dirname(__filename);
const repoRoot = resolve(__dirname, '..');

function loadEnvIfNeeded() {
    if (process.env.DB_DATABASE) return;
    const candidates = [
        resolve(repoRoot, '.env'),
        resolve(repoRoot, '../.env'),
        resolve(repoRoot, '../MJ/.env'),
        resolve(repoRoot, '../MJ/packages/MJAPI/.env'),
    ];
    for (const p of candidates) {
        if (!existsSync(p)) continue;
        const lines = readFileSync(p, 'utf8').split(/\r?\n/);
        for (const raw of lines) {
            const line = raw.trim();
            if (!line || line.startsWith('#') || !line.includes('=')) continue;
            const eq = line.indexOf('=');
            const k = line.slice(0, eq).trim();
            let v = line.slice(eq + 1).trim();
            if ((v.startsWith('"') && v.endsWith('"')) || (v.startsWith("'") && v.endsWith("'"))) {
                v = v.slice(1, -1);
            }
            if (!(k in process.env)) process.env[k] = v;
        }
        if (process.env.DB_DATABASE) break;
    }
}

loadEnvIfNeeded();

const args = process.argv.slice(2);
const argVal = (flag, fallback = null) => {
    const idx = args.indexOf(flag);
    return idx >= 0 && idx + 1 < args.length ? args[idx + 1] : fallback;
};

const PRESENTER_EMAIL = (argVal('--presenter') ?? process.env.MJ_DEV_AUTH_DEFAULT_EMAIL ?? 'claire.dubois@morecheese.org')
    .trim()
    .toLowerCase();
const CORE_SCHEMA = process.env.MJ_CORE_SCHEMA || '__mj';

function resolveFromWorkspace(specifier) {
    const bases = [
        import.meta.url,
        pathToFileURL(resolve(repoRoot, '../MJ/packages/MJAPI/package.json')).href,
        pathToFileURL(resolve(repoRoot, '../MJ/package.json')).href,
        pathToFileURL(resolve(repoRoot, '../package.json')).href,
    ];
    for (const base of bases) {
        try {
            const req = createRequire(base);
            return req.resolve(specifier);
        } catch {
            // continue
        }
    }
    throw new Error(`Unable to resolve module '${specifier}' from workspace.`);
}

async function importFromWorkspace(specifier) {
    return import(pathToFileURL(resolveFromWorkspace(specifier)).href);
}

function q(val) {
    return String(val ?? '').replace(/'/g, "''");
}

function svgAvatar(initials, bgHex) {
    const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96" viewBox="0 0 96 96">`
        + `<rect width="96" height="96" rx="48" fill="${bgHex}"/>`
        + `<text x="48" y="57" text-anchor="middle" fill="#ffffff" font-family="Inter,system-ui,sans-serif" font-size="34" font-weight="700">${initials}</text>`
        + `</svg>`;
    return `data:image/svg+xml;base64,${Buffer.from(svg).toString('base64')}`;
}

function svgLogo(abbr, bgHex) {
    const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96" viewBox="0 0 96 96">`
        + `<rect width="96" height="96" rx="18" fill="${bgHex}"/>`
        + `<text x="48" y="57" text-anchor="middle" fill="#ffffff" font-family="Inter,system-ui,sans-serif" font-size="28" font-weight="800">${abbr}</text>`
        + `</svg>`;
    return `data:image/svg+xml;base64,${Buffer.from(svg).toString('base64')}`;
}

function daysAgo(days, hourUtc = 15) {
    const d = new Date();
    d.setUTCDate(d.getUTCDate() - days);
    d.setUTCHours(hourUtc, 0, 0, 0);
    return d;
}

function hoursFromNow(hours) {
    return new Date(Date.now() + hours * 60 * 60 * 1000);
}

const ICF_USERS = [
    { email: PRESENTER_EMAIL, first: 'Claire', last: 'Dubois', name: 'Claire Dubois', type: 'Owner', roles: ['Developer', 'UI', 'Integration'] },
    { email: 'bianca.fonseca@morecheese.org', first: 'Bianca', last: 'Fonseca', name: 'Bianca Fonseca', type: 'User', roles: ['UI'] },
    { email: 'marco.bellini@morecheese.org', first: 'Marco', last: 'Bellini', name: 'Marco Bellini', type: 'User', roles: ['UI'] },
    { email: 'haruto.yamamoto@morecheese.org', first: 'Haruto', last: 'Yamamoto', name: 'Haruto Yamamoto', type: 'User', roles: ['UI'] },
    { email: 'astrid.lindqvist@morecheese.org', first: 'Astrid', last: 'Lindqvist', name: 'Astrid Lindqvist', type: 'User', roles: ['UI'] },
    { email: 'lucas.moreau@morecheese.org', first: 'Lucas', last: 'Moreau', name: 'Lucas Moreau', type: 'User', roles: ['UI'] },
    { email: 'sofia.morales@morecheese.org', first: 'Sofia', last: 'Morales', name: 'Sofia Morales', type: 'User', roles: ['UI'] },
];

const ICF_ORGS = [
    {
        key: 'icf',
        name: 'International Cheese Federation',
        legalName: 'International Cheese Federation (ICF) Association',
        acronym: 'ICF',
        type: 'Association',
        website: 'https://morecheese.org',
        email: 'secretariat@morecheese.org',
        phone: '+41 22 555 0100',
        founded: '1984-05-14',
        logo: svgLogo('ICF', '#1E3A8A'),
        description: 'Global trade and professional federation uniting artisan cheesemakers, master affineurs, farmstead creameries, and dairy food-safety institutes across 42 countries.',
        address: { line1: 'Rue des Fromagers 18', city: 'Geneva', state: 'GE', postal: '1204', country: 'Switzerland', lat: 46.2044, lng: 6.1432, type: 'Work' },
    },
    {
        key: 'icf-eu',
        name: 'ICF Europe & Alpine Chapter',
        legalName: 'ICF Europe & Alpine Regional Chapter',
        acronym: 'ICF-EU',
        parentKey: 'icf',
        type: 'Association',
        website: 'https://europe.morecheese.org',
        email: 'europe@morecheese.org',
        phone: '+41 44 555 0112',
        founded: '1988-09-01',
        logo: svgLogo('EU', '#2563EB'),
        description: 'European regional chapter coordinating PDO/PGI raw-milk aging standards, cave accreditation, and alpine pasture certification.',
        address: { line1: 'Bahnhofstrasse 42', city: 'Zurich', state: 'ZH', postal: '8001', country: 'Switzerland', lat: 47.3769, lng: 8.5417, type: 'Work' },
    },
    {
        key: 'icf-na',
        name: 'ICF North America Chapter',
        legalName: 'ICF North America Chapter Inc.',
        acronym: 'ICF-NA',
        parentKey: 'icf',
        type: 'Association',
        website: 'https://northamerica.morecheese.org',
        email: 'northamerica@morecheese.org',
        phone: '+1 608 555 0140',
        founded: '1993-03-18',
        logo: svgLogo('NA', '#0284C7'),
        description: 'North American chapter overseeing farmstead guild mentorship, World Cheese Championship logistics, and cold-chain export guidance.',
        address: { line1: '410 Capitol Square', city: 'Madison', state: 'WI', postal: '53703', country: 'United States', lat: 43.0731, lng: -89.4012, type: 'Work' },
    },
    {
        key: 'icf-apac',
        name: 'ICF Asia-Pacific Chapter',
        legalName: 'ICF Asia-Pacific Artisanal Dairy Chapter',
        acronym: 'ICF-AP',
        parentKey: 'icf',
        type: 'Association',
        website: 'https://apac.morecheese.org',
        email: 'apac@morecheese.org',
        phone: '+81 11 555 0180',
        founded: '2009-11-05',
        logo: svgLogo('AP', '#D97706'),
        description: 'Fast-growing Asia-Pacific chapter championing pasture-raised Hokkaido, Australian, and New Zealand artisan creameries.',
        address: { line1: 'Kita 3-jo Nishi 4-chome', city: 'Sapporo', state: 'Hokkaido', postal: '060-0003', country: 'Japan', lat: 43.0618, lng: 141.3545, type: 'Work' },
    },
    {
        key: 'icf-iberia',
        name: 'ICF Iberia & Latin America Chapter',
        legalName: 'ICF Iberia & Latin America Chapter',
        acronym: 'ICF-IB',
        parentKey: 'icf',
        type: 'Association',
        website: 'https://iberia.morecheese.org',
        email: 'iberia@morecheese.org',
        phone: '+34 925 555 0190',
        founded: '2012-06-22',
        logo: svgLogo('IB', '#B45309'),
        description: 'Regional chapter serving traditional sheep-milk, goat-milk, and highland raw-milk cooperatives across Iberia and the Andes.',
        address: { line1: 'Calle de la Sillería 14', city: 'Toledo', state: 'CM', postal: '45001', country: 'Spain', lat: 39.8628, lng: -4.0273, type: 'Work' },
    },
    {
        key: 'alpine',
        name: 'Alpine Heritage Creamery',
        legalName: 'Alpine Heritage Creamery AG',
        acronym: 'AHC',
        type: 'Corporation',
        website: 'https://alpineheritage.morecheese.org',
        email: 'cellars@alpineheritage.morecheese.org',
        phone: '+41 26 555 0121',
        founded: '1926-04-10',
        logo: svgLogo('AHC', '#7C3AED'),
        description: 'High-altitude copper-vat creamery producing 18-month cave-aged alpine raw-milk wheels with full pasture traceability.',
        address: { line1: 'Route du Château 7', city: 'Gruyères', state: 'FR', postal: '1663', country: 'Switzerland', lat: 46.5836, lng: 7.0819, type: 'Work' },
    },
    {
        key: 'alpine-caves',
        name: 'Gruyères Affinage Cellars',
        legalName: 'Gruyères Affinage Cellars GmbH',
        acronym: 'GAC',
        parentKey: 'alpine',
        type: 'LLC',
        website: 'https://cellars.alpineheritage.morecheese.org',
        email: 'affinage@alpineheritage.morecheese.org',
        phone: '+41 26 555 0129',
        founded: '2004-08-12',
        logo: svgLogo('GAC', '#6D28D9'),
        description: 'Natural limestone aging caves operated as a wholly owned subsidiary of Alpine Heritage Creamery with IoT humidity logging.',
    },
    {
        key: 'valdaosta',
        name: "Val d'Aosta Caseificio Cooperativo",
        legalName: "Val d'Aosta Caseificio Cooperativo S.r.l.",
        acronym: 'VCC',
        type: 'Partnership',
        website: 'https://valdaosta.morecheese.org',
        email: 'coop@valdaosta.morecheese.org',
        phone: '+39 0165 555 0134',
        founded: '1957-10-03',
        logo: svgLogo('VCC', '#059669'),
        description: 'Collective of 28 mountain dairy herds specializing in DOP washed-rind Fontina and seasonal alpine Toma.',
        address: { line1: 'Via Conseil des Commis 9', city: 'Aosta', state: 'AO', postal: '11100', country: 'Italy', lat: 45.7349, lng: 7.3131, type: 'Work' },
    },
    {
        key: 'hokkaido',
        name: 'Hokkaido Meadow Dairy Guild',
        legalName: 'Hokkaido Meadow Dairy Guild',
        acronym: 'HMDG',
        type: 'Association',
        website: 'https://hokkaido-guild.morecheese.org',
        email: 'guild@hokkaido-guild.morecheese.org',
        phone: '+81 155 555 0148',
        founded: '2001-04-20',
        logo: svgLogo('HMD', '#EA580C'),
        description: 'Artisan consortium of Tokachi family farms producing sakura-leaf wrapped soft cheeses and washed-rind mountain rounds.',
        address: { line1: '2-14 Nishi 2-jo Minami', city: 'Obihiro', state: 'Hokkaido', postal: '080-0012', country: 'Japan', lat: 42.9239, lng: 143.1961, type: 'Work' },
    },
    {
        key: 'nordic',
        name: 'Nordic Farmstead Collective',
        legalName: 'Nordic Farmstead Collective AB',
        acronym: 'NFC',
        type: 'LLC',
        website: 'https://nordicfarmstead.morecheese.org',
        email: 'hello@nordicfarmstead.morecheese.org',
        phone: '+46 31 555 0162',
        founded: '1998-07-01',
        logo: svgLogo('NFC', '#DC2626'),
        description: 'Scandinavian heritage dairy collective dedicated to regenerative coastal grazing and long-aged brown and crystalline cheeses.',
        address: { line1: 'Kungsportsavenyen 21', city: 'Gothenburg', state: 'VG', postal: '411 36', country: 'Sweden', lat: 57.7019, lng: 11.9746, type: 'Work' },
    },
    {
        key: 'nordic-export',
        name: 'Nordic Cold-Chain Trading',
        legalName: 'Nordic Cold-Chain Trading AB',
        acronym: 'NCT',
        parentKey: 'nordic',
        type: 'LLC',
        website: 'https://export.nordicfarmstead.morecheese.org',
        email: 'logistics@nordicfarmstead.morecheese.org',
        phone: '+46 31 555 0169',
        founded: '2016-02-15',
        logo: svgLogo('NCT', '#991B1B'),
        description: 'Export distribution subsidiary managing temperature-validated EU and North American specialty cheese shipments.',
    },
    {
        key: 'manchego',
        name: 'Manchego Artisans Cooperative',
        legalName: 'Cooperativa de Artesanos del Manchego S.C.',
        acronym: 'MAC',
        type: 'Corporation',
        website: 'https://manchego-coop.morecheese.org',
        email: 'calidad@manchego-coop.morecheese.org',
        phone: '+34 926 555 0175',
        founded: '1971-09-12',
        logo: svgLogo('MAC', '#0891B2'),
        description: 'La Mancha cooperative of Manchega sheep-milk producers aging raw-milk wheels up to 24 months with native rind flora.',
        address: { line1: 'Plaza Mayor 6', city: 'Ciudad Real', state: 'CM', postal: '13001', country: 'Spain', lat: 38.9848, lng: -3.9274, type: 'Work' },
    },
    {
        key: 'aegean',
        name: "Aegean Ewe's Milk Guild",
        legalName: "Aegean Ewe's Milk Producers Guild",
        acronym: 'AEMG',
        type: 'Association',
        website: 'https://aegean-guild.morecheese.org',
        email: 'guild@aegean-guild.morecheese.org',
        phone: '+30 2251 555 0183',
        founded: '1982-05-04',
        logo: svgLogo('AEG', '#BE185D'),
        description: 'Island producers preserving barrel-aged brined cheeses, olive-oil cured Ladotyri, and indigenous lactic starter cultures.',
        address: { line1: 'Ermou 52', city: 'Mytilene', state: 'North Aegean', postal: '81100', country: 'Greece', lat: 39.1071, lng: 26.5546, type: 'Work' },
    },
    {
        key: 'highland',
        name: 'Highland Raw-Milk Creamery',
        legalName: 'Highland Raw-Milk Creamery Ltd',
        acronym: 'HRC',
        type: 'LLC',
        website: 'https://highlandcreamery.morecheese.org',
        email: 'dairy@highlandcreamery.morecheese.org',
        phone: '+44 1738 555 0191',
        founded: '1995-11-28',
        logo: svgLogo('HRC', '#15803D'),
        description: 'Single-herd Ayrshire raw-milk creamery crafting clothbound farmhouse cheddars and blue-veined grazing rounds.',
        address: { line1: '19 Atholl Street', city: 'Perth', state: 'Scotland', postal: 'PH1 5NH', country: 'United Kingdom', lat: 56.3987, lng: -3.4342, type: 'Work' },
    },
    {
        key: 'loire',
        name: 'Loire Valley Chèvre Collective',
        legalName: 'Collectif Chèvre Val de Loire',
        acronym: 'LVCC',
        type: 'Partnership',
        website: 'https://loire-chevre.morecheese.org',
        email: 'bonjour@loire-chevre.morecheese.org',
        phone: '+33 2 47 55 01 55',
        founded: '1979-03-09',
        logo: svgLogo('LVC', '#4F46E5'),
        description: 'Collective of 19 farmhouse goat dairies producing ash-coated pyramids, straw-pierced logs, and bloomy-rind chèvre.',
        address: { line1: '12 Rue Colbert', city: 'Tours', state: 'CVL', postal: '37000', country: 'France', lat: 47.3941, lng: 0.6848, type: 'Work' },
    },
    {
        key: 'vermont',
        name: 'Vermont Pasture & Cave Affineurs',
        legalName: 'Vermont Pasture & Cave Affineurs LLC',
        acronym: 'VPCA',
        type: 'LLC',
        website: 'https://vermontcaves.morecheese.org',
        email: 'caves@vermontcaves.morecheese.org',
        phone: '+1 802 555 0159',
        founded: '2006-06-15',
        logo: svgLogo('VPC', '#0F766E'),
        description: 'Seven-vault underground affinage facility ripening washed-rind, bloomy, and alpine wheels for New England farmsteads.',
        address: { line1: '88 Church Street', city: 'Burlington', state: 'VT', postal: '05401', country: 'United States', lat: 44.4759, lng: -73.2121, type: 'Work' },
    },
    {
        key: 'dmri',
        name: 'Dairy Microbiology Reference Institute',
        legalName: 'Dairy Microbiology Reference Institute Foundation',
        acronym: 'DMRI',
        type: 'Educational Institution',
        website: 'https://dmri.morecheese.org',
        email: 'lab@dmri.morecheese.org',
        phone: '+41 31 555 0199',
        founded: '1964-02-01',
        logo: svgLogo('DMR', '#334155'),
        description: 'ISO-17025 accredited food-safety laboratory validating raw-milk aging protocols, environmental swabbing, and starter biodiversity.',
        address: { line1: 'Schwarzenburgstrasse 161', city: 'Bern', state: 'BE', postal: '3003', country: 'Switzerland', lat: 46.9293, lng: 7.4202, type: 'Legal' },
    },
];

const ICF_PEOPLE = [
    {
        key: 'claire',
        first: 'Claire', last: 'Dubois',
        title: 'Managing Director, International Cheese Federation',
        email: PRESENTER_EMAIL,
        phone: '+41 22 555 0101',
        linkedin: 'https://linkedin.com/in/claire-dubois-icf',
        seniority: 'C-Level',
        jobFunction: 'Executive',
        orgKey: 'icf',
        relType: 'Employee',
        avatar: svgAvatar('CD', '#2563EB'),
        bio: 'Managing Director of the International Cheese Federation leading global standards governance, chapter growth, and open-data initiatives across 42 member countries.',
        consentMarketing: 'Opted In',
        consentTx: 'Opted In',
        address: { line1: 'Quai du Mont-Blanc 29', city: 'Geneva', state: 'GE', postal: '1201', country: 'Switzerland', lat: 46.2089, lng: 6.1481, type: 'Work' },
    },
    {
        key: 'bianca',
        first: 'Bianca', last: 'Fonseca',
        title: 'Chair, Standards & Appellation Committee · Head Affineur',
        email: 'bianca.fonseca@morecheese.org',
        phone: '+41 26 555 0122',
        linkedin: 'https://linkedin.com/in/bianca-fonseca-icf',
        seniority: 'Board Member',
        jobFunction: 'Operations',
        orgKey: 'alpine',
        relType: 'Employee',
        avatar: svgAvatar('BF', '#7C3AED'),
        bio: 'Master affineur at Alpine Heritage Creamery and Chair of the ICF Standards Committee spearheading ICF-STD-202 net-weight and raw-milk aging revisions.',
        consentMarketing: 'Opted In',
        consentTx: 'Opted In',
    },
    {
        key: 'marco',
        first: 'Marco', last: 'Bellini',
        title: 'VP, Global Quality & Dairy Science',
        email: 'marco.bellini@morecheese.org',
        phone: '+39 0165 555 0135',
        linkedin: 'https://linkedin.com/in/marco-bellini-icf',
        seniority: 'Vice President',
        jobFunction: 'Product',
        orgKey: 'valdaosta',
        relType: 'Employee',
        avatar: svgAvatar('MB', '#059669'),
        bio: 'Technical director overseeing mountain cooperative sensory panels, PDO raw-milk compliance, and ICF cross-chapter quality audits.',
        consentMarketing: 'Opted In',
        consentTx: 'Opted In',
    },
    {
        key: 'haruto',
        first: 'Haruto', last: 'Yamamoto',
        title: 'Director, Asia-Pacific Chapters',
        email: 'haruto.yamamoto@morecheese.org',
        phone: '+81 11 555 0181',
        linkedin: 'https://linkedin.com/in/haruto-yamamoto-icf',
        seniority: 'Director',
        jobFunction: 'Customer Success',
        orgKey: 'hokkaido',
        relType: 'Employee',
        supervisorKey: 'claire',
        avatar: svgAvatar('HY', '#D97706'),
        bio: 'Leads membership expansion and artisan creamery accreditation across Hokkaido, Australia, and New Zealand.',
        consentMarketing: 'Opted In',
        consentTx: 'Opted In',
    },
    {
        key: 'astrid',
        first: 'Astrid', last: 'Lindqvist',
        title: 'Treasurer & Endowment Chair',
        email: 'astrid.lindqvist@morecheese.org',
        phone: '+46 31 555 0163',
        linkedin: 'https://linkedin.com/in/astrid-lindqvist-icf',
        seniority: 'Board Member',
        jobFunction: 'Finance',
        orgKey: 'nordic',
        relType: 'Employee',
        avatar: svgAvatar('AL', '#DC2626'),
        bio: 'Chief Financial Officer at Nordic Farmstead Collective and Treasurer of the ICF Endowment & Audit Committee.',
        consentMarketing: 'Opted Out',
        consentTx: 'Opted In',
    },
    {
        key: 'mateo',
        first: 'Mateo', last: 'Delgado',
        title: 'Lead Food Safety Microbiologist',
        email: 'mateo.delgado@morecheese.org',
        phone: '+34 926 555 0176',
        seniority: 'Director',
        jobFunction: 'Engineering',
        orgKey: 'manchego',
        relType: 'Employee',
        avatar: svgAvatar('MD', '#0891B2'),
        bio: 'Food safety researcher specializing in raw sheep-milk pathogen reduction curves and environmental monitoring protocols.',
        consentMarketing: 'Opted In',
        consentTx: 'Opted In',
    },
    {
        key: 'nadia',
        first: 'Nadia', last: 'Al-Mansoor',
        title: 'Director, World Cheese Championship & Events',
        email: 'nadia.al-mansoor@morecheese.org',
        phone: '+41 22 555 0104',
        seniority: 'Director',
        jobFunction: 'Marketing',
        orgKey: 'icf',
        relType: 'Employee',
        supervisorKey: 'claire',
        avatar: svgAvatar('NA', '#9333EA'),
        bio: 'Directs the biennial World Cheese Championship, 240-judge blind tasting logistics, and annual ICF Congress programming.',
        consentMarketing: 'Opted In',
        consentTx: 'Opted In',
    },
    {
        key: 'soren',
        first: 'Soren', last: 'Vestergaard',
        title: 'Chief Technology & Open Standards Architect',
        email: 'soren.vestergaard@morecheese.org',
        phone: '+41 22 555 0108',
        seniority: 'C-Level',
        jobFunction: 'Information Technology',
        orgKey: 'icf',
        relType: 'Employee',
        supervisorKey: 'claire',
        avatar: svgAvatar('SV', '#0284C7'),
        bio: 'Architects ICF open-standards repositories, digital batch passports, and MemberJunction member-portal infrastructure.',
        consentMarketing: 'Opted Out',
        consentTx: 'Opted In',
    },
    {
        key: 'elena',
        first: 'Elena', last: 'Papadopoulos',
        title: 'Secretary & Governance Counsel',
        email: 'elena.papadopoulos@morecheese.org',
        phone: '+30 2251 555 0184',
        seniority: 'Vice President',
        jobFunction: 'Legal',
        orgKey: 'aegean',
        relType: 'Employee',
        avatar: svgAvatar('EP', '#BE185D'),
        bio: 'Trade association counsel advising on geographical indication treaties, bylaws modernization, and transparent e-voting rules.',
        consentMarketing: 'Not Specified',
        consentTx: 'Opted In',
    },
    {
        key: 'callum',
        first: 'Callum', last: 'MacLeod',
        title: 'Master Cheesemaker & Guild Certifier',
        email: 'callum.macleod@morecheese.org',
        phone: '+44 1738 555 0192',
        seniority: 'Manager',
        jobFunction: 'Operations',
        orgKey: 'highland',
        relType: 'Employee',
        avatar: svgAvatar('CM', '#15803D'),
        bio: 'Third-generation farmhouse cheesemaker leading practical cave-grading examinations for Master Affineur candidates.',
        consentMarketing: 'Opted In',
        consentTx: 'Opted In',
    },
    {
        key: 'priya',
        first: 'Priya', last: 'Nair',
        title: 'Director, Member Education & Apprenticeships',
        email: 'priya.nair@morecheese.org',
        phone: '+1 608 555 0144',
        seniority: 'Director',
        jobFunction: 'Human Resources',
        orgKey: 'icf-na',
        relType: 'Employee',
        supervisorKey: 'claire',
        avatar: svgAvatar('PN', '#EA580C'),
        bio: 'Runs the ICF Early-Career Cheesemaker Fellowship, continuing education tracks, and regional sensory workshops.',
        consentMarketing: 'Opted In',
        consentTx: 'Opted In',
    },
    {
        key: 'lucas',
        first: 'Lucas', last: 'Moreau',
        title: 'External Standards Reviewer · Co-Founder',
        email: 'lucas.moreau@morecheese.org',
        phone: '+33 2 47 55 01 56',
        seniority: 'Manager',
        jobFunction: 'Product',
        orgKey: 'loire',
        relType: 'Employee',
        avatar: svgAvatar('LM', '#4F46E5'),
        bio: 'Farmhouse chèvre producer participating as an outside expert reviewer on goat-milk aging and ash-rind labeling drafts.',
        consentMarketing: 'Opted In',
        consentTx: 'Opted In',
    },
    {
        key: 'hannah',
        first: 'Hannah', last: 'Whitaker',
        title: 'Head Cave Manager & North America Liaison',
        email: 'hannah.whitaker@morecheese.org',
        phone: '+1 802 555 0160',
        seniority: 'Manager',
        jobFunction: 'Operations',
        orgKey: 'vermont',
        relType: 'Employee',
        avatar: svgAvatar('HW', '#0F766E'),
        bio: 'Manages 7 underground aging vaults in Vermont and coordinates North American member onboarding.',
        consentMarketing: 'Opted In',
        consentTx: 'Opted In',
    },
    {
        key: 'dr-keller',
        first: 'Lukas', last: 'Keller',
        title: 'Principal Investigator, Raw-Milk Safety',
        email: 'lukas.keller@morecheese.org',
        phone: '+41 31 555 0198',
        seniority: 'Senior Vice President',
        jobFunction: 'Engineering',
        orgKey: 'dmri',
        relType: 'Employee',
        avatar: svgAvatar('LK', '#334155'),
        bio: 'Principal dairy microbiologist publishing peer-reviewed validation studies for ICF-STD-101 and ICF-STD-302.',
        consentMarketing: 'Opted Out',
        consentTx: 'Opted In',
    },
    {
        key: 'amara',
        first: 'Amara', last: 'Osei',
        title: 'Senior Member Relations Manager',
        email: 'amara.osei@morecheese.org',
        phone: '+41 22 555 0106',
        seniority: 'Manager',
        jobFunction: 'Customer Success',
        orgKey: 'icf-eu',
        relType: 'Employee',
        supervisorKey: 'claire',
        avatar: svgAvatar('AO', '#0D9488'),
        bio: 'Supports European creamery renewals, chapter onboarding, and bilateral trade-delegation visits.',
        consentMarketing: 'Opted In',
        consentTx: 'Opted In',
    },
    {
        key: 'sofia',
        first: 'Sofia', last: 'Morales',
        title: 'External Observer · Highland Quesería Director',
        email: 'sofia.morales@morecheese.org',
        phone: '+34 925 555 0195',
        seniority: 'Director',
        jobFunction: 'Sales',
        orgKey: 'icf-iberia',
        relType: 'Member',
        avatar: svgAvatar('SM', '#64748B'),
        bio: 'Independent highland creamery observer evaluating ICF membership and accreditation tracks.',
        consentMarketing: 'Not Specified',
        consentTx: 'Opted In',
    },
];

async function connect() {
    const sqlProviderPath = resolveFromWorkspace('@memberjunction/sqlserver-dataprovider');
    const mssql = createRequire(sqlProviderPath)('mssql');
    const pool = await new mssql.ConnectionPool({
        server: process.env.DB_HOST ?? 'localhost',
        port: Number(process.env.DB_PORT ?? 1433),
        database: process.env.DB_DATABASE,
        user: process.env.DB_USERNAME,
        password: process.env.DB_PASSWORD,
        options: { trustServerCertificate: true, encrypt: false },
        pool: { max: 10, min: 1 },
        requestTimeout: 60_000,
    }).connect();

    const { setupSQLServerClient, SQLServerProviderConfigData, UserCache } = await importFromWorkspace('@memberjunction/sqlserver-dataprovider');
    const provider = await setupSQLServerClient(new SQLServerProviderConfigData(pool, CORE_SCHEMA));
    await UserCache.Instance.Refresh(provider);
    return { provider, pool, users: UserCache.Users, close: () => pool.close() };
}

async function main() {
    console.log('\n=== More Cheese (ICF) — BizApps Common Showcase Seeder ===');
    // Register common server/entity subclasses before opening provider
    await importFromWorkspace('@mj-biz-apps/common-server').then((m) => m.LoadBizAppsCommonServer?.());

    const runtime = await connect();
    try {
        const { CompositeKey, RunView } = await importFromWorkspace('@memberjunction/core');
        const { UserCache } = await importFromWorkspace('@memberjunction/sqlserver-dataprovider');
        const provider = runtime.provider;
        const systemUser =
            runtime.users.find((u) => u?.Type?.trim().toLowerCase() === 'owner')
            ?? runtime.users.find((u) => u?.Name?.toLowerCase() === 'system')
            ?? runtime.users[0];
        if (!systemUser) throw new Error('No Owner/System user found in UserCache');

        const rv = RunView.FromMetadataProvider(provider);

        async function findRows(entityName, extraFilter, fields) {
            const r = await rv.RunView(
                { EntityName: entityName, ExtraFilter: extraFilter || undefined, Fields: fields, ResultType: 'simple' },
                systemUser,
            );
            if (!r.Success) throw new Error(`RunView(${entityName}) failed: ${r.ErrorMessage}`);
            return r.Results ?? [];
        }

        async function loadById(entity, id) {
            const key = new CompositeKey();
            key.KeyValuePairs.push({ FieldName: 'ID', Value: id });
            return entity.InnerLoad(key);
        }

        async function upsert(entityName, filter, setFields) {
            const existing = await findRows(entityName, filter, ['ID']);
            const obj = await provider.GetEntityObject(entityName, systemUser);
            if (existing.length > 0) {
                await loadById(obj, existing[0].ID);
            } else {
                obj.NewRecord();
            }
            setFields(obj, existing.length > 0);
            const ok = await obj.Save();
            if (!ok) {
                const msg = obj.LatestResult?.CompleteMessage ?? obj.LatestResult?.Message ?? 'Unknown save error';
                throw new Error(`Save(${entityName}) failed: ${msg}`);
            }
            return obj;
        }

        // 1. Lookup reference tables
        const [
            rolesRows,
            appsRows,
            entityRows,
            orgTypeRows,
            relTypeRows,
            actTypeRows,
            contactTypeRows,
            addrTypeRows,
            consentPurposeRows,
            jobFuncRows,
            seniorityRows,
        ] = await Promise.all([
            findRows('MJ: Roles', '', ['ID', 'Name']),
            findRows('MJ: Applications', '', ['ID', 'Name']),
            findRows('MJ: Entities', "Name IN ('MJ_BizApps_Common: People', 'MJ_BizApps_Common: Organizations')", ['ID', 'Name']),
            findRows('MJ_BizApps_Common: Organization Types', '', ['ID', 'Name']),
            findRows('MJ_BizApps_Common: Relationship Types', '', ['ID', 'Name']),
            findRows('MJ_BizApps_Common: Activity Types', '', ['ID', 'Code', 'Name']),
            findRows('MJ_BizApps_Common: Contact Types', '', ['ID', 'Name']),
            findRows('MJ_BizApps_Common: Address Types', '', ['ID', 'Name']),
            findRows('MJ_BizApps_Common: Consent Purposes', '', ['ID', 'Name']),
            findRows('MJ_BizApps_Common: Job Functions', '', ['ID', 'Name']),
            findRows('MJ_BizApps_Common: Seniority Levels', '', ['ID', 'Name']),
        ]);

        const byName = (rows) => new Map(rows.map((r) => [String(r.Name).toLowerCase(), r.ID]));
        const roleId = byName(rolesRows);
        const orgTypeId = byName(orgTypeRows);
        const relTypeId = byName(relTypeRows);
        const actTypeId = byName(actTypeRows);
        const contactTypeId = byName(contactTypeRows);
        const addrTypeId = byName(addrTypeRows);
        const consentPurposeId = byName(consentPurposeRows);
        const jobFuncId = byName(jobFuncRows);
        const seniorityId = byName(seniorityRows);
        const personEntityId = entityRows.find((e) => e.Name === 'MJ_BizApps_Common: People')?.ID;
        const orgEntityId = entityRows.find((e) => e.Name === 'MJ_BizApps_Common: Organizations')?.ID;

        // 2. Upsert MJ Users & Roles
        const userIdByEmail = new Map();
        for (const u of ICF_USERS) {
            const userObj = await upsert('MJ: Users', `LOWER(Email) = '${q(u.email)}'`, (e, exists) => {
                e.Name = u.name;
                e.FirstName = u.first;
                e.LastName = u.last;
                e.Email = u.email;
                e.Type = u.type;
                e.IsActive = true;
                if (!exists) e.LinkedRecordType = 'None';
            });
            userIdByEmail.set(u.email, userObj.ID);

            for (const rName of u.roles) {
                const rid = roleId.get(rName.toLowerCase());
                if (!rid) continue;
                await upsert('MJ: User Roles', `UserID = '${userObj.ID}' AND RoleID = '${rid}'`, (e) => {
                    e.UserID = userObj.ID;
                    e.RoleID = rid;
                });
            }
        }
        await UserCache.Instance.Refresh(provider);

        // Ensure presenter Claire Dubois has Common + Explorer apps pinned/active
        const claireUserId = userIdByEmail.get(PRESENTER_EMAIL);
        let appSeq = 1;
        for (const app of appsRows) {
            if (['Common', 'Collaboration', 'BizApps Voting', 'Tasks', 'Meetings', 'Planning', 'Chat'].includes(app.Name)) {
                await upsert('MJ: User Applications', `UserID = '${claireUserId}' AND ApplicationID = '${app.ID}'`, (e) => {
                    e.UserID = claireUserId;
                    e.ApplicationID = app.ID;
                    e.IsActive = true;
                    e.Sequence = appSeq++;
                });
            }
        }
        console.log(`  ✔ Users & Roles: ${ICF_USERS.length} ICF accounts (presenter: ${PRESENTER_EMAIL})`);

        // 3. Upsert Organizations (parent-first order)
        const orgIdByKey = new Map();
        for (const o of ICF_ORGS) {
            const orgObj = await upsert('MJ_BizApps_Common: Organizations', `Name = '${q(o.name)}'`, (e) => {
                e.Name = o.name;
                e.LegalName = o.legalName;
                e.Acronym = o.acronym;
                e.OrganizationTypeID = orgTypeId.get(o.type.toLowerCase()) ?? null;
                e.ParentID = o.parentKey ? (orgIdByKey.get(o.parentKey) ?? null) : null;
                e.Website = o.website;
                e.Email = o.email;
                e.Phone = o.phone;
                e.LogoURL = o.logo;
                e.Description = o.description;
                e.FoundedDate = o.founded ? new Date(`${o.founded}T00:00:00Z`) : null;
                e.Status = 'Active';
            });
            orgIdByKey.set(o.key, orgObj.ID);

            // Org Address + Address Link
            if (o.address && orgEntityId) {
                const a = o.address;
                const addrObj = await upsert(
                    'MJ_BizApps_Common: Addresses',
                    `Line1 = '${q(a.line1)}' AND City = '${q(a.city)}'`,
                    (e) => {
                        e.Line1 = a.line1;
                        e.City = a.city;
                        e.StateProvince = a.state;
                        e.PostalCode = a.postal;
                        e.Country = a.country;
                        e.Latitude = a.lat;
                        e.Longitude = a.lng;
                    },
                );
                const aType = addrTypeId.get((a.type || 'Work').toLowerCase()) ?? addrTypeRows[0]?.ID;
                await upsert(
                    'MJ_BizApps_Common: Address Links',
                    `AddressID = '${addrObj.ID}' AND EntityID = '${orgEntityId}' AND RecordID = '${orgObj.ID}'`,
                    (e) => {
                        e.AddressID = addrObj.ID;
                        e.EntityID = orgEntityId;
                        e.RecordID = orgObj.ID;
                        e.AddressTypeID = aType;
                        e.IsPrimary = true;
                        e.Rank = 1;
                    },
                );
            }

            // Org primary Email & Website Contact Methods
            const emailCt = contactTypeId.get('email');
            const webCt = contactTypeId.get('website');
            if (emailCt && o.email) {
                await upsert(
                    'MJ_BizApps_Common: Contact Methods',
                    `OrganizationID = '${orgObj.ID}' AND ContactTypeID = '${emailCt}' AND Value = '${q(o.email)}'`,
                    (e) => {
                        e.OrganizationID = orgObj.ID;
                        e.ContactTypeID = emailCt;
                        e.Value = o.email;
                        e.Label = 'Secretariat';
                        e.IsPrimary = true;
                    },
                );
            }
            if (webCt && o.website) {
                await upsert(
                    'MJ_BizApps_Common: Contact Methods',
                    `OrganizationID = '${orgObj.ID}' AND ContactTypeID = '${webCt}' AND Value = '${q(o.website)}'`,
                    (e) => {
                        e.OrganizationID = orgObj.ID;
                        e.ContactTypeID = webCt;
                        e.Value = o.website;
                        e.Label = 'Official Portal';
                        e.IsPrimary = true;
                    },
                );
            }
        }
        console.log(`  ✔ Organizations & Hierarchy: ${ICF_ORGS.length} ICF orgs, chapters & creameries`);

        // 4. Upsert People (first pass without SupervisorPersonID, second pass links supervisors)
        const personIdByKey = new Map();
        const emailContactIdByKey = new Map();
        const icfOrgId = orgIdByKey.get('icf');

        for (const p of ICF_PEOPLE) {
            const linkedUserId = userIdByEmail.get(p.email.toLowerCase()) ?? null;
            const personObj = await upsert('MJ_BizApps_Common: People', `LOWER(Email) = '${q(p.email.toLowerCase())}'`, (e) => {
                e.FirstName = p.first;
                e.LastName = p.last;
                e.Title = p.title;
                e.Email = p.email;
                e.Phone = p.phone;
                e.PhotoURL = p.avatar;
                e.Bio = p.bio;
                e.Status = 'Active';
                e.LinkedUserID = linkedUserId;
                e.SeniorityLevelID = seniorityId.get(p.seniority.toLowerCase()) ?? null;
            });
            personIdByKey.set(p.key, personObj.ID);

            // Person Job Function
            const jfId = jobFuncId.get((p.jobFunction || '').toLowerCase());
            if (jfId) {
                await upsert(
                    'MJ_BizApps_Common: Person Job Functions',
                    `PersonID = '${personObj.ID}' AND JobFunctionID = '${jfId}'`,
                    (e) => {
                        e.PersonID = personObj.ID;
                        e.JobFunctionID = jfId;
                        e.Sequence = 1;
                        e.Source = 'Manual';
                        e.Confidence = 1.0;
                    },
                );
            }

            // Person Contact Methods (Email, Work Phone, LinkedIn)
            const emailCt = contactTypeId.get('email');
            const phoneCt = contactTypeId.get('work phone') ?? contactTypeId.get('mobile phone');
            const liCt = contactTypeId.get('linkedin');

            if (emailCt) {
                const cm = await upsert(
                    'MJ_BizApps_Common: Contact Methods',
                    `PersonID = '${personObj.ID}' AND ContactTypeID = '${emailCt}' AND Value = '${q(p.email)}'`,
                    (e) => {
                        e.PersonID = personObj.ID;
                        e.ContactTypeID = emailCt;
                        e.Value = p.email;
                        e.Label = 'Work Email';
                        e.IsPrimary = true;
                    },
                );
                emailContactIdByKey.set(p.key, cm.ID);

                // Consent preferences for Marketing & Transactional
                const mktId = consentPurposeId.get('marketing');
                const txId = consentPurposeId.get('transactional');
                if (mktId && p.consentMarketing) {
                    await upsert(
                        'MJ_BizApps_Common: Contact Method Consents',
                        `ContactMethodID = '${cm.ID}' AND ConsentPurposeID = '${mktId}'`,
                        (e) => {
                            e.ContactMethodID = cm.ID;
                            e.ConsentPurposeID = mktId;
                            e.RequestingOrganizationID = icfOrgId;
                            e.ConsentStatus = p.consentMarketing;
                        },
                    );
                }
                if (txId && p.consentTx) {
                    await upsert(
                        'MJ_BizApps_Common: Contact Method Consents',
                        `ContactMethodID = '${cm.ID}' AND ConsentPurposeID = '${txId}'`,
                        (e) => {
                            e.ContactMethodID = cm.ID;
                            e.ConsentPurposeID = txId;
                            e.RequestingOrganizationID = icfOrgId;
                            e.ConsentStatus = p.consentTx;
                        },
                    );
                }
            }

            if (phoneCt && p.phone) {
                await upsert(
                    'MJ_BizApps_Common: Contact Methods',
                    `PersonID = '${personObj.ID}' AND ContactTypeID = '${phoneCt}' AND Value = '${q(p.phone)}'`,
                    (e) => {
                        e.PersonID = personObj.ID;
                        e.ContactTypeID = phoneCt;
                        e.Value = p.phone;
                        e.Label = 'Direct Office';
                        e.IsPrimary = true;
                    },
                );
            }
            if (liCt && p.linkedin) {
                await upsert(
                    'MJ_BizApps_Common: Contact Methods',
                    `PersonID = '${personObj.ID}' AND ContactTypeID = '${liCt}' AND Value = '${q(p.linkedin)}'`,
                    (e) => {
                        e.PersonID = personObj.ID;
                        e.ContactTypeID = liCt;
                        e.Value = p.linkedin;
                        e.Label = 'LinkedIn';
                        e.IsPrimary = true;
                    },
                );
            }

            // Optional personal work address
            if (p.address && personEntityId) {
                const a = p.address;
                const addrObj = await upsert(
                    'MJ_BizApps_Common: Addresses',
                    `Line1 = '${q(a.line1)}' AND City = '${q(a.city)}'`,
                    (e) => {
                        e.Line1 = a.line1;
                        e.City = a.city;
                        e.StateProvince = a.state;
                        e.PostalCode = a.postal;
                        e.Country = a.country;
                        e.Latitude = a.lat;
                        e.Longitude = a.lng;
                    },
                );
                const aType = addrTypeId.get((a.type || 'Work').toLowerCase()) ?? addrTypeRows[0]?.ID;
                await upsert(
                    'MJ_BizApps_Common: Address Links',
                    `AddressID = '${addrObj.ID}' AND EntityID = '${personEntityId}' AND RecordID = '${personObj.ID}'`,
                    (e) => {
                        e.AddressID = addrObj.ID;
                        e.EntityID = personEntityId;
                        e.RecordID = personObj.ID;
                        e.AddressTypeID = aType;
                        e.IsPrimary = true;
                        e.Rank = 1;
                    },
                );
            }
        }

        // Second pass: link SupervisorPersonID
        for (const p of ICF_PEOPLE) {
            if (!p.supervisorKey) continue;
            const pid = personIdByKey.get(p.key);
            const supId = personIdByKey.get(p.supervisorKey);
            if (pid && supId) {
                await upsert('MJ_BizApps_Common: People', `ID = '${pid}'`, (e) => {
                    e.SupervisorPersonID = supId;
                });
            }
        }
        console.log(`  ✔ People, Contacts & Consents: ${ICF_PEOPLE.length} ICF leaders & members`);

        // 5. Upsert Relationships (Primary employment + cross-cutting board, membership, partner & advisor ties)
        let relCount = 0;
        const ensureRel = async ({ type, fromPerson, fromOrg, toPerson, toOrg, title, jobFunc, seniority, notes }) => {
            const rtId = relTypeId.get(type.toLowerCase());
            if (!rtId) return;
            const clauses = [`RelationshipTypeID = '${rtId}'`];
            clauses.push(fromPerson ? `FromPersonID = '${fromPerson}'` : 'FromPersonID IS NULL');
            clauses.push(fromOrg ? `FromOrganizationID = '${fromOrg}'` : 'FromOrganizationID IS NULL');
            clauses.push(toPerson ? `ToPersonID = '${toPerson}'` : 'ToPersonID IS NULL');
            clauses.push(toOrg ? `ToOrganizationID = '${toOrg}'` : 'ToOrganizationID IS NULL');
            await upsert('MJ_BizApps_Common: Relationships', clauses.join(' AND '), (e) => {
                e.RelationshipTypeID = rtId;
                e.FromPersonID = fromPerson ?? null;
                e.FromOrganizationID = fromOrg ?? null;
                e.ToPersonID = toPerson ?? null;
                e.ToOrganizationID = toOrg ?? null;
                e.Title = title ?? null;
                e.JobFunctionID = jobFunc ? (jobFuncId.get(jobFunc.toLowerCase()) ?? null) : null;
                e.SeniorityLevelID = seniority ? (seniorityId.get(seniority.toLowerCase()) ?? null) : null;
                e.StartDate = new Date('2023-01-15T00:00:00Z');
                e.Status = 'Active';
                e.Notes = notes ?? null;
            });
            relCount++;
        };

        // Primary employment / affiliation for each person
        for (const p of ICF_PEOPLE) {
            await ensureRel({
                type: p.relType,
                fromPerson: personIdByKey.get(p.key),
                toOrg: orgIdByKey.get(p.orgKey),
                title: p.title,
                jobFunc: p.jobFunction,
                seniority: p.seniority,
                notes: `Primary affiliation in the ICF More Cheese showcase directory.`,
            });
        }

        // Cross-org Board, Federation Member, Partner, Research Consultant & Reporting ties
        const extraRels = [
            { type: 'Board Member', fromPerson: personIdByKey.get('bianca'), toOrg: icfOrgId, title: 'Chair, Standards & Appellation Committee', seniority: 'Board Member' },
            { type: 'Board Member', fromPerson: personIdByKey.get('astrid'), toOrg: icfOrgId, title: 'Treasurer & Endowment Chair', seniority: 'Board Member' },
            { type: 'Board Member', fromPerson: personIdByKey.get('marco'), toOrg: icfOrgId, title: 'Vice Chair, Global Quality', seniority: 'Board Member' },
            { type: 'Board Member', fromPerson: personIdByKey.get('elena'), toOrg: icfOrgId, title: 'Secretary & Governance Counsel', seniority: 'Board Member' },
            { type: 'Volunteer', fromPerson: personIdByKey.get('lucas'), toOrg: icfOrgId, title: 'External Standards Reviewer', notes: 'Goat-milk aging review panel' },
            { type: 'Consultant', fromPerson: personIdByKey.get('dr-keller'), toOrg: icfOrgId, title: 'Chief Raw-Milk Microbiology Advisor' },
            { type: 'Member', fromOrg: orgIdByKey.get('alpine'), toOrg: orgIdByKey.get('icf-eu'), title: 'Accredited Member Creamery' },
            { type: 'Member', fromOrg: orgIdByKey.get('valdaosta'), toOrg: orgIdByKey.get('icf-eu'), title: 'Accredited Member Cooperative' },
            { type: 'Member', fromOrg: orgIdByKey.get('nordic'), toOrg: orgIdByKey.get('icf-eu'), title: 'Accredited Member Collective' },
            { type: 'Member', fromOrg: orgIdByKey.get('hokkaido'), toOrg: orgIdByKey.get('icf-apac'), title: 'Founding Regional Guild' },
            { type: 'Member', fromOrg: orgIdByKey.get('manchego'), toOrg: orgIdByKey.get('icf-iberia'), title: 'DOP Founding Cooperative' },
            { type: 'Member', fromOrg: orgIdByKey.get('vermont'), toOrg: orgIdByKey.get('icf-na'), title: 'Accredited Affinage Member' },
            { type: 'Partner', fromOrg: orgIdByKey.get('dmri'), toOrg: icfOrgId, title: 'Accredited ISO-17025 Reference Laboratory' },
            { type: 'Vendor', fromOrg: orgIdByKey.get('nordic-export'), toOrg: orgIdByKey.get('icf-na'), title: 'Validated Cold-Chain Export Carrier' },
        ];
        for (const r of extraRels) await ensureRel(r);
        console.log(`  ✔ Relationships: ${relCount} typed edges powering the interactive Relationship Graph`);

        // 6. Unified Timeline Activities (Internal + Private for RLS verification)
        const biancaUserId = userIdByEmail.get('bianca.fonseca@morecheese.org');
        const activities = [
            {
                key: 'act-1',
                type: 'Meeting',
                title: 'Q2 Raw-Milk Aging Standard (ICF-STD-101) Harmonization Call',
                description: 'Reviewed 60-day vs validated custom aging protocol findings with Dairy Microbiology Reference Institute and Alpine Heritage Creamery.',
                direction: 'Internal',
                status: 'Completed',
                outcome: 'Connected',
                visibility: 'Internal',
                loggedBy: claireUserId,
                hoursOffset: 18,
                location: 'Geneva Secretariat + Video',
                people: ['claire', 'bianca', 'dr-keller'],
                orgs: ['icf', 'alpine', 'dmri'],
            },
            {
                key: 'act-2',
                type: 'Call',
                title: 'Asia-Pacific Chapter Annual Renewal & Sapporo Symposium Debrief',
                description: 'Confirmed 14 new Hokkaido and Tasmanian creamery enrollments for Q3 and finalized bilingual tasting-guide sponsorship.',
                direction: 'Outbound',
                status: 'Completed',
                outcome: 'Interested',
                visibility: 'Internal',
                loggedBy: claireUserId,
                hoursOffset: 12,
                people: ['claire', 'haruto'],
                orgs: ['icf-apac', 'hokkaido'],
            },
            {
                key: 'act-3',
                type: 'Email',
                title: '2026 World Cheese Championship Cold-Chain Customs Pre-Clearance',
                description: 'Circulated temperature-logger compliance checklist to Nordic Cold-Chain Trading and Vermont Pasture & Cave Affineurs.',
                direction: 'Outbound',
                status: 'Completed',
                outcome: 'Connected',
                visibility: 'Internal',
                loggedBy: claireUserId,
                hoursOffset: 6,
                people: ['nadia', 'hannah', 'astrid'],
                orgs: ['icf-na', 'vermont', 'nordic-export'],
            },
            {
                key: 'act-4',
                type: 'Note',
                title: 'Cave Accreditation Site Inspection — Gruyères Affinage Cellars',
                description: 'All 12 spruce-plank racks passed environmental Listeria swab audits with zero deviations; sensor export feeds validated.',
                direction: 'Internal',
                status: 'Logged',
                outcome: null,
                visibility: 'Internal',
                loggedBy: claireUserId,
                hoursOffset: 3,
                people: ['bianca', 'marco'],
                orgs: ['alpine', 'alpine-caves'],
            },
            {
                key: 'act-5',
                type: 'Meeting',
                title: 'Iberia & Mediterranean Sheep-Milk Starter Culture Preservation Workshop',
                description: 'Aligned Manchego Artisans Cooperative and Aegean Ewe Milk Guild on shared cryogenic starter culture banking.',
                direction: 'Internal',
                status: 'Completed',
                outcome: 'Connected',
                visibility: 'Internal',
                loggedBy: claireUserId,
                daysAgo: 11,
                people: ['mateo', 'elena', 'amara'],
                orgs: ['manchego', 'aegean', 'icf-iberia'],
            },
            {
                key: 'act-6',
                type: 'Email',
                title: 'Early-Career Master Affineur Fellowship Cohort Announcement',
                description: 'Sent fellowship application syllabus to 180 member creameries; 26 nominations already received.',
                direction: 'Outbound',
                status: 'Completed',
                outcome: 'Connected',
                visibility: 'Internal',
                loggedBy: claireUserId,
                daysAgo: 14,
                people: ['priya', 'callum'],
                orgs: ['icf', 'highland'],
            },
            {
                key: 'act-7',
                type: 'Call',
                title: 'Loire Valley Chèvre External Reviewer Onboarding',
                description: 'Walked Lucas Moreau through external review band permissions and ICF-STD-202 net-weight commentary workflow.',
                direction: 'Outbound',
                status: 'Completed',
                outcome: 'Connected',
                visibility: 'Internal',
                loggedBy: claireUserId,
                daysAgo: 16,
                people: ['claire', 'lucas'],
                orgs: ['loire'],
            },
            {
                key: 'act-8',
                type: 'Meeting',
                title: 'Upcoming: ICF Q3 Executive Board & Endowment Readiness Sync',
                description: 'Agenda covers 2026–2028 Strategic Plan KPIs, open governance ballots, and member directory consent audit.',
                direction: 'Internal',
                status: 'Scheduled',
                outcome: null,
                visibility: 'Internal',
                loggedBy: claireUserId,
                daysAgo: -5,
                location: 'Geneva HQ / Zoom',
                people: ['claire', 'astrid', 'bianca', 'elena'],
                orgs: ['icf'],
            },
            {
                key: 'act-9',
                type: 'Note',
                title: 'Private Executive Succession Note (Claire Personal Draft)',
                description: 'Confidential Managing Director prep notes for upcoming annual compensation review — private to Claire Dubois.',
                direction: 'Internal',
                status: 'Logged',
                outcome: null,
                visibility: 'Private',
                loggedBy: claireUserId,
                daysAgo: 3,
                people: ['claire'],
                orgs: ['icf'],
            },
            {
                key: 'act-10',
                type: 'Note',
                title: 'Private Standards Chair Working Memo (Bianca Personal Draft)',
                description: 'Confidential personal notes from Bianca Fonseca on raw-milk committee subcommittee nominations — private to Bianca.',
                direction: 'Internal',
                status: 'Logged',
                outcome: null,
                visibility: 'Private',
                loggedBy: biancaUserId,
                daysAgo: 1,
                people: ['bianca'],
                orgs: ['alpine'],
            },
        ];

        for (const a of activities) {
            const atId = actTypeId.get(a.type.toLowerCase()) ?? actTypeRows[0]?.ID;
            const started = typeof a.hoursOffset === 'number' ? hoursFromNow(a.hoursOffset) : daysAgo(a.daysAgo, 14);
            const ended = new Date(started.getTime() + 45 * 60 * 1000);
            const actObj = await upsert(
                'MJ_BizApps_Common: Activities',
                `Title = '${q(a.title)}'`,
                (e, exists) => {
                    e.ActivityTypeID = atId;
                    e.StartedAt = started;
                    e.EndedAt = ended;
                    e.Title = a.title;
                    e.Description = a.description;
                    e.Direction = a.direction;
                    e.Status = a.status;
                    e.Outcome = a.outcome;
                    e.Visibility = a.visibility;
                    e.Source = 'Manual';
                    if (!exists) e.LoggedByUserID = a.loggedBy;
                    e.Location = a.location ?? null;
                },
            );

            let seq = 1;
            for (const pk of a.people) {
                const pid = personIdByKey.get(pk);
                if (!pid || !personEntityId) continue;
                await upsert(
                    'MJ_BizApps_Common: Activity Links',
                    `ActivityID = '${actObj.ID}' AND EntityID = '${personEntityId}' AND RecordID = '${pid}'`,
                    (e) => {
                        e.ActivityID = actObj.ID;
                        e.EntityID = personEntityId;
                        e.RecordID = pid;
                        e.Role = seq === 1 ? 'Organizer' : 'Participant';
                        e.Sequence = seq++;
                    },
                );
            }
            for (const ok of a.orgs) {
                const oid = orgIdByKey.get(ok);
                if (!oid || !orgEntityId) continue;
                await upsert(
                    'MJ_BizApps_Common: Activity Links',
                    `ActivityID = '${actObj.ID}' AND EntityID = '${orgEntityId}' AND RecordID = '${oid}'`,
                    (e) => {
                        e.ActivityID = actObj.ID;
                        e.EntityID = orgEntityId;
                        e.RecordID = oid;
                        e.Role = 'Regarding';
                        e.Sequence = seq++;
                    },
                );
            }
        }
        console.log(`  ✔ Unified Activities: ${activities.length} timeline records (8 Internal + 2 Private for RLS verification)`);
        console.log('\nPASS — More Cheese (ICF) BizApps Common dataset seeded idempotently.\n');
    } finally {
        await runtime.close();
    }
}

main().catch((err) => {
    console.error('[seed:showcase] FAILED:', err);
    process.exit(1);
});
