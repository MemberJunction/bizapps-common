#!/usr/bin/env node
/**
 * Deterministic Marketing Screenshot Capture for BizApps Common (`README.md` & `docs/SHOWCASE_GUIDE.md`)
 *
 * Drives `playwright-cli` at 1440x900 HiDPI (@2x) against a live seeded More Cheese (ICF)
 * MJExplorer instance, asserts 0 console errors on every shot, optimizes PNGs (< 500KB),
 * and writes curated screenshots to `docs/images/readme/` (plus an optional `--mirror` dir).
 *
 * Usage:
 *   pnpm run screenshots:refresh
 *   node scripts/capture-readme-screenshots.mjs --url http://localhost:4205 --out docs/images/readme
 */
import { execFileSync, spawnSync } from 'node:child_process';
import { copyFileSync, existsSync, mkdirSync, readdirSync, statSync, writeFileSync } from 'node:fs';
import { createRequire } from 'node:module';
import { homedir, tmpdir } from 'node:os';
import { join, resolve } from 'node:path';

const args = process.argv.slice(2);
const argVal = (flag, fallback = null) => {
    const idx = args.indexOf(flag);
    return idx >= 0 && idx + 1 < args.length ? args[idx + 1] : fallback;
};

const BASE_URL = argVal('--url', 'http://localhost:4205').replace(/\/$/, '');
const OUT_DIR = resolve(argVal('--out', 'docs/images/readme'));
const MIRROR_DIR = argVal('--mirror') ? resolve(argVal('--mirror')) : null;
const SESSION = argVal('--session', 'pod1-pw');
const SKIP_CHAT_LLM = args.includes('--skip-chat') || args.includes('--skip-chat-llm');
const ONLY_SHOTS = argVal('--only')
    ? new Set(argVal('--only').split(',').map((s) => Number(s.trim())).filter(Boolean))
    : null;
const shouldRun = (n) => !ONLY_SHOTS || ONLY_SHOTS.has(n);
const WORK_DIR = join(tmpdir(), `pw-common-work-${process.pid}`);

mkdirSync(OUT_DIR, { recursive: true });
mkdirSync(WORK_DIR, { recursive: true });
if (MIRROR_DIR) mkdirSync(MIRROR_DIR, { recursive: true });

function resolvePlaywrightCli() {
    const which = spawnSync('which', ['playwright-cli'], { encoding: 'utf8' });
    if (which.status === 0 && which.stdout.trim()) return which.stdout.trim();
    const nvmDir = join(homedir(), '.nvm', 'versions', 'node');
    if (existsSync(nvmDir)) {
        for (const ver of readdirSync(nvmDir).sort().reverse()) {
            const candidate = join(nvmDir, ver, 'bin', 'playwright-cli');
            if (existsSync(candidate)) return candidate;
        }
    }
    throw new Error('playwright-cli not found in PATH or ~/.nvm. Install via: npm i -g @playwright/cli');
}

const PW = resolvePlaywrightCli();

function pw(...cmdArgs) {
    return execFileSync(PW, [`-s=${SESSION}`, ...cmdArgs], {
        cwd: WORK_DIR,
        encoding: 'utf8',
        stdio: ['ignore', 'pipe', 'pipe'],
        timeout: 120_000,
    });
}

function assertZeroConsoleErrors(label) {
    const out = pw('console', 'error');
    const m = out.match(/Returning (\d+) messages for level "error"/);
    const count = m ? Number(m[1]) : 0;
    if (count > 0) {
        throw new Error(`[${label}] Expected 0 console errors, found ${count}:\n${out}`);
    }
}

async function optimizePng(filePath) {
    const maxBytes = 490 * 1024;
    let size = statSync(filePath).size;
    if (size <= maxBytes) return size;
    try {
        const req = createRequire(import.meta.url);
        let sharp;
        try {
            sharp = req('sharp');
        } catch {
            sharp = req(resolve(process.cwd(), '../node_modules/sharp'));
        }
        const buf = await sharp(filePath)
            .resize({ width: 2160, withoutEnlargement: true })
            .png({ compressionLevel: 9, palette: true, quality: 90, effort: 8 })
            .toBuffer();
        if (buf.length < size) {
            writeFileSync(filePath, buf);
            size = buf.length;
        }
        if (size > maxBytes) {
            const buf2 = await sharp(filePath)
                .resize({ width: 1440, withoutEnlargement: true })
                .png({ compressionLevel: 9, palette: true, quality: 88, effort: 8 })
                .toBuffer();
            writeFileSync(filePath, buf2);
            size = buf2.length;
        }
    } catch {
        if (process.platform === 'darwin') {
            spawnSync('sips', ['--resampleWidth', '1440', filePath], { stdio: 'ignore' });
            size = statSync(filePath).size;
        }
    }
    return size;
}

const configPath = join(WORK_DIR, 'pw-config.json');
writeFileSync(
    configPath,
    JSON.stringify({
        browser: {
            contextOptions: {
                viewport: { width: 1440, height: 900 },
                deviceScaleFactor: 2,
            },
        },
    }),
);

const shots = [];
async function recordShot(filename, description) {
    const outPath = join(OUT_DIR, filename);
    const bytes = await optimizePng(outPath);
    if (MIRROR_DIR) copyFileSync(outPath, join(MIRROR_DIR, filename));
    const kb = Math.round(bytes / 1024);
    shots.push({ filename, description, kb });
    console.log(`  ✔ ${filename} (${kb} KB) — ${description}`);
}

async function main() {
    console.log(`\n=== BizApps Common README Screenshot Capture (${BASE_URL}) ===`);
    console.log(`Output: ${OUT_DIR}${MIRROR_DIR ? `  (mirror: ${MIRROR_DIR})` : ''}\n`);

    try {
        try { pw('close'); } catch { /* ignore */ }

        // Open Common app (/app/common)
        pw('open', `${BASE_URL}/app/common`, `--config=${configPath}`);

        // 1. Directory Operational Dashboard
        if (shouldRun(1)) {
            pw('run-code', `async page => {
                await page.waitForFunction(() => {
                    const txt = document.body.innerText || '';
                    return !txt.includes('Loading workspace') && (txt.includes('Directory') || txt.includes('People'));
                }, undefined, { timeout: 35000 }).catch(() => {});
                await page.waitForTimeout(4500);
                await page.screenshot({ path: '${join(OUT_DIR, '01-directory-command-center.png')}', scale: 'device', type: 'png' });
            }`);
            assertZeroConsoleErrors('01-directory-command-center');
            await recordShot('01-directory-command-center.png', 'Common Directory Command Center — ICF Party KPIs, Coverage & Activity Overview');
        } else {
            pw('run-code', `async page => {
                await page.waitForFunction(() => !(document.body.innerText || '').includes('Loading workspace'), undefined, { timeout: 35000 }).catch(() => {});
                await page.waitForTimeout(2500);
            }`);
        }

        // 2. People Directory
        if (shouldRun(2) || shouldRun(3)) {
            pw('run-code', `async page => {
                const navTab = page.locator('header, nav, .nav-items, .mj-nav-item, a, button').getByText(/^People$/i).first();
                if (await navTab.isVisible().catch(() => false)) {
                    await navTab.click();
                } else {
                    await page.goto('${BASE_URL}/app/common/people', { waitUntil: 'domcontentloaded' });
                }
                await page.waitForSelector('text=Bianca Fonseca', { timeout: 20000 }).catch(() => {});
                await page.waitForTimeout(2500);
                ${shouldRun(2) ? `await page.screenshot({ path: '${join(OUT_DIR, '02-people-directory.png')}', scale: 'device', type: 'png' });` : ''}
            }`);
            if (shouldRun(2)) {
                assertZeroConsoleErrors('02-people-directory');
                await recordShot('02-people-directory.png', 'People Directory — ICF Master Cheesemakers, Leaders & Linked Users');
            }
        }

        // 3. Person Profile (Bianca Fonseca — Contacts, Consents, Relationships)
        if (shouldRun(3)) {
            pw('run-code', `async page => {
                const row = page.getByText('Bianca Fonseca', { exact: false }).first();
                if (await row.isVisible().catch(() => false)) {
                    await row.dblclick();
                    await page.waitForTimeout(4500);
                }
                await page.screenshot({ path: '${join(OUT_DIR, '03-person-profile-contacts-consent.png')}', scale: 'device', type: 'png' });
            }`);
            assertZeroConsoleErrors('03-person-profile-contacts-consent');
            await recordShot('03-person-profile-contacts-consent.png', 'Person Detail Form — Identity Header, Contact Methods, Consent & Relationships');
        }

        // 4. Organizations Directory
        if (shouldRun(4) || shouldRun(5)) {
            pw('run-code', `async page => {
                const navTab = page.locator('header, nav, .nav-items, .mj-nav-item, a, button').getByText(/^Organizations$/i).first();
                if (await navTab.isVisible().catch(() => false)) {
                    await navTab.click();
                } else {
                    await page.goto('${BASE_URL}/app/common/organizations', { waitUntil: 'domcontentloaded' });
                }
                await page.waitForSelector('text=International Cheese Federation', { timeout: 20000 }).catch(() => {});
                await page.waitForTimeout(2500);
                ${shouldRun(4) ? `await page.screenshot({ path: '${join(OUT_DIR, '04-organizations-directory.png')}', scale: 'device', type: 'png' });` : ''}
            }`);
            if (shouldRun(4)) {
                assertZeroConsoleErrors('04-organizations-directory');
                await recordShot('04-organizations-directory.png', 'Organizations Directory — ICF Chapters, Member Creameries & Accredited Labs');
            }
        }

        // 5. Organization Detail & Hierarchy Tree (International Cheese Federation)
        if (shouldRun(5)) {
            pw('run-code', `async page => {
                const row = page.getByText('International Cheese Federation', { exact: false }).first();
                if (await row.isVisible().catch(() => false)) {
                    await row.dblclick();
                    await page.waitForTimeout(4000);
                    const hierTab = page.getByText('Organization Hi', { exact: false }).first();
                    if (await hierTab.isVisible().catch(() => false)) {
                        await hierTab.click();
                        await page.waitForTimeout(3000);
                        const outlineBtn = page.getByRole('button', { name: /Outline/i }).first();
                        if (await outlineBtn.isVisible().catch(() => false)) {
                            await outlineBtn.click();
                            await page.waitForTimeout(1500);
                        }
                        await page.evaluate(() => {
                            document.querySelectorAll('.form-body, .mj-form-content, [class*="scroll"], main').forEach((el) => {
                                if (el.scrollHeight > el.clientHeight + 40) el.scrollTop = 220;
                            });
                        });
                        await page.waitForTimeout(800);
                    }
                }
                await page.screenshot({ path: '${join(OUT_DIR, '05-organization-hierarchy-tree.png')}', scale: 'device', type: 'png' });
            }`);
            assertZeroConsoleErrors('05-organization-hierarchy-tree');
            await recordShot('05-organization-hierarchy-tree.png', 'Organization Detail — ICF HQ Parent/Child Regional Chapter Hierarchy Tree');
        }

        // 6. Interactive Relationship Network Graph
        if (shouldRun(6)) {
            pw('run-code', `async page => {
                const navTab = page.locator('header, nav, .nav-items, .mj-nav-item, a, button').getByText(/^Relationships$/i).first();
                if (await navTab.isVisible().catch(() => false)) {
                    await navTab.click();
                } else {
                    await page.goto('${BASE_URL}/app/common/relationships', { waitUntil: 'domcontentloaded' });
                }
                await page.waitForTimeout(4500);
                // Zoom in slightly for fuller node framing
                const zoomIn = page.locator('button[title*="Zoom in"], button:has(i.fa-magnifying-glass-plus), button:has(i.fa-search-plus)').first();
                if (await zoomIn.isVisible().catch(() => false)) {
                    await zoomIn.click();
                    await page.waitForTimeout(300);
                    await zoomIn.click();
                    await page.waitForTimeout(600);
                }
                await page.screenshot({ path: '${join(OUT_DIR, '06-relationship-network-graph.png')}', scale: 'device', type: 'png' });
            }`);
            assertZeroConsoleErrors('06-relationship-network-graph');
            await recordShot('06-relationship-network-graph.png', 'Interactive Relationship Network Graph — People, Chapters, Creameries & Partners');
        }

        // 7. Unified Activity Timeline
        if (shouldRun(7)) {
            pw('run-code', `async page => {
                const navTab = page.locator('header, nav, .nav-items, .mj-nav-item, a, button').getByText(/^Activities$/i).first();
                if (await navTab.isVisible().catch(() => false)) {
                    await navTab.click();
                } else {
                    await page.goto('${BASE_URL}/app/common/activities', { waitUntil: 'domcontentloaded' });
                }
                await page.waitForTimeout(4500);
                await page.screenshot({ path: '${join(OUT_DIR, '07-unified-activity-timeline.png')}', scale: 'device', type: 'png' });
            }`);
            assertZeroConsoleErrors('07-unified-activity-timeline');
            await recordShot('07-unified-activity-timeline.png', 'Unified Activity Timeline — Cross-Party Meetings, Calls, Emails & Inspection Notes');
        }

        // 8. Live Chief of Staff AI Directory Copilot (/app/chat)
        if (!SKIP_CHAT_LLM && shouldRun(8)) {
            pw('goto', `${BASE_URL}/app/chat`);
            pw('run-code', `async page => {
                await page.waitForFunction(() => !(document.body.innerText || '').includes('Loading workspace'), undefined, { timeout: 30000 }).catch(() => {});
                await page.waitForTimeout(4500);
                const hasGrounded = () => {
                    const txt = document.body.innerText || '';
                    const working = txt.includes('The agent is working') || txt.includes('thinking through');
                    const facts = (txt.includes('Alpine Heritage') || txt.includes('Bianca Fonseca'))
                        && (txt.includes('Europe') || txt.includes('Asia-Pacific') || txt.includes('North America'));
                    return !working && facts && txt.length > 400;
                };
                const textarea = page.locator('textarea, [contenteditable="true"]').first();
                if (await textarea.isVisible().catch(() => false)) {
                    await textarea.click();
                    await textarea.fill('Using the Common Directory & Activity skill, list the International Cheese Federation regional chapters, identify who chairs Standards at Alpine Heritage Creamery, and summarize our most recent touchpoint there. Be concise and do not modify any records.');
                    await page.waitForTimeout(400);
                    await textarea.press('Control+Enter').catch(() => {});
                    await page.waitForTimeout(300);
                    const val = await textarea.inputValue().catch(() => '');
                    if (val.length > 10) await textarea.press('Enter');
                    await page.waitForTimeout(4000);
                    await page.waitForFunction(hasGrounded, undefined, { timeout: 110000 }).catch(() => {});
                    await page.waitForTimeout(2500);
                }
                await page.evaluate(() => {
                    document.querySelectorAll('.messages-container, .chat-messages, [class*="message-list"], main').forEach((el) => {
                        if (el.scrollHeight > el.clientHeight) el.scrollTop = 0;
                    });
                });
                await page.waitForTimeout(800);
                await page.screenshot({ path: '${join(OUT_DIR, '08-chief-of-staff-directory-copilot.png')}', scale: 'device', type: 'png' });
            }`);
            assertZeroConsoleErrors('08-chief-of-staff-directory-copilot');
            await recordShot('08-chief-of-staff-directory-copilot.png', 'Chief of Staff AI Directory Copilot — Live Grounded ICF Briefing');
        }

        console.log(`\nPASS — Captured ${shots.length} marketing screenshots (0 console errors).\n`);
    } finally {
        try { pw('close'); } catch { /* ignore */ }
    }
}

main().catch((err) => {
    console.error('\n[screenshots:refresh] FAILED:', err);
    process.exit(1);
});
