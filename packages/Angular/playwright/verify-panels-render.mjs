import { existsSync, mkdirSync, readFileSync, statSync } from 'node:fs';
import { createServer } from 'node:http';
import { createRequire } from 'node:module';
import { dirname, extname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const HERE = dirname(fileURLToPath(import.meta.url));
const ANGULAR_ROOT = resolve(HERE, '..');
const REPO_ROOT = resolve(ANGULAR_ROOT, '..', '..');
const SCREENSHOT_DIR = resolve(HERE, 'screenshots');
const require = createRequire(import.meta.url);

function resolvePlaywrightPath() {
    const candidates = [
        REPO_ROOT,
        resolve(REPO_ROOT, '..'),
        resolve(REPO_ROOT, '..', 'node_modules', '.pnpm', 'node_modules'),
    ];
    return require.resolve('playwright', { paths: candidates });
}

function resolveFontAwesomeRoot() {
    const candidates = [
        resolve(REPO_ROOT, '..', 'node_modules', '.pnpm', 'node_modules', '@fortawesome', 'fontawesome-free'),
        resolve(REPO_ROOT, 'node_modules', '@fortawesome', 'fontawesome-free'),
    ];
    for (const candidate of candidates) {
        if (existsSync(resolve(candidate, 'css', 'all.min.css'))) {
            return candidate;
        }
    }
    return null;
}

const MIME_TYPES = {
    '.html': 'text/html; charset=utf-8',
    '.css': 'text/css; charset=utf-8',
    '.woff2': 'font/woff2',
    '.woff': 'font/woff',
    '.ttf': 'font/ttf',
    '.svg': 'image/svg+xml',
};

function startHarnessServer(html, faRoot) {
    return new Promise((resolveServer, rejectServer) => {
        const server = createServer((req, res) => {
            const urlPath = (req.url || '/').split('?')[0];
            if (urlPath === '/' || urlPath === '/index.html') {
                res.writeHead(200, { 'Content-Type': MIME_TYPES['.html'] });
                res.end(html);
                return;
            }
            if (faRoot && urlPath.startsWith('/fa/')) {
                const rel = urlPath.slice('/fa/'.length);
                const full = resolve(faRoot, rel);
                if (full.startsWith(faRoot) && existsSync(full)) {
                    const mime = MIME_TYPES[extname(full)] || 'application/octet-stream';
                    res.writeHead(200, { 'Content-Type': mime });
                    res.end(readFileSync(full));
                    return;
                }
            }
            res.writeHead(404);
            res.end('Not found');
        });
        server.on('error', rejectServer);
        server.listen(0, '127.0.0.1', () => {
            const addr = server.address();
            resolveServer({
                server,
                baseUrl: `http://127.0.0.1:${addr.port}`,
            });
        });
    });
}

function resolvePrimitivesCss(fileName) {
    const cssPath = require.resolve(`@memberjunction/ui-primitives-core/${fileName}`, {
        paths: [ANGULAR_ROOT, REPO_ROOT, resolve(REPO_ROOT, '..')],
    });
    return readFileSync(cssPath, 'utf8');
}

function resolvePrimitivesCorePath() {
    return require.resolve('@memberjunction/ui-primitives-core/core', {
        paths: [ANGULAR_ROOT, REPO_ROOT, resolve(REPO_ROOT, '..')],
    });
}

function buildPageHtml(title, bodyHtml, extraCss, tokensCss, primitivesCss, faCssUrl, applyPrimitiveClassesJs) {
    return `<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8" />
<meta name="viewport" content="width=device-width, initial-scale=1" />
<title>${title}</title>
${faCssUrl ? `<link rel="stylesheet" href="${faCssUrl}" />` : ''}
<style>
${tokensCss}
${primitivesCss}
:root {
  --mj-status-info: #2563eb;
  --mj-status-info-bg: rgba(37, 99, 235, 0.1);
  --mj-status-info-text: #1d4ed8;
  --mj-status-info-border: rgba(37, 99, 235, 0.28);
  --mj-status-success: #16a34a;
  --mj-status-success-bg: rgba(22, 163, 74, 0.1);
  --mj-status-success-text: #15803d;
  --mj-status-success-border: rgba(22, 163, 74, 0.28);
  --mj-status-warning: #d97706;
  --mj-status-warning-bg: rgba(217, 119, 6, 0.1);
  --mj-status-warning-text: #b45309;
  --mj-status-warning-border: rgba(217, 119, 6, 0.28);
  --mj-status-error: #dc2626;
  --mj-status-error-bg: rgba(220, 38, 38, 0.1);
  --mj-status-error-text: #b91c1c;
  --mj-color-indigo-600: #4f46e5;
  --mj-color-violet-100: #ede9fe;
  --mj-color-violet-700: #6d28d9;
  --mj-text-link: var(--mj-brand-primary);
  --mj-brand-on-primary: #ffffff;
}
* { box-sizing: border-box; }
body {
  margin: 0;
  padding: 24px;
  font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif;
  background: var(--mj-bg-page, #f8fafc);
  color: var(--mj-text-primary, #0f172a);
}
.panel-harness {
  max-width: 1080px;
  margin: 0 auto;
  display: flex;
  flex-direction: column;
  gap: 20px;
}
.collapsible-mock {
  border: 1px solid var(--mj-border-default);
  border-radius: var(--mj-radius-lg, 12px);
  background: var(--mj-bg-surface);
  overflow: hidden;
}
.collapsible-mock__hdr {
  display: flex;
  align-items: center;
  gap: 10px;
  padding: 12px 16px;
  border-bottom: 1px solid var(--mj-border-default);
  background: var(--mj-bg-surface-card);
  font-size: 14px;
  font-weight: 600;
}
.collapsible-mock__body {
  padding: 16px;
}
${extraCss}
</style>
</head>
<body>
<main class="panel-harness" data-testid="panel-harness">
${bodyHtml}
</main>
<script>
${applyPrimitiveClassesJs}
</script>
</body>
</html>`;
}

function buildBeforeBodies(identityCss) {
    const activityHero = `
      <div class="biz-hero" data-panel="activity-header">
        <div class="biz-hero__identity">
          <div class="biz-hero__avatar" style="background: linear-gradient(135deg, var(--mj-brand-primary) 0%, var(--mj-brand-primary-hover) 100%);">
            <i class="fa-solid fa-envelope" style="font-size: 1.5rem; color: var(--mj-brand-on-primary);"></i>
          </div>
          <div class="biz-hero__copy">
            <div class="biz-hero__title-row"><h1 class="biz-hero__name">Q4 Governance &amp; Member Renewal Outreach</h1></div>
            <div class="biz-hero__badges">
              <span class="biz-hero__entity-chip"><i class="fa-solid fa-envelope"></i> Email</span>
              <span class="biz-hero__chip" data-tone="info"><i class="fa-solid fa-arrow-up-right"></i> Outbound</span>
              <span class="biz-hero__chip" data-tone="success">Completed</span>
              <span class="biz-hero__chip" data-tone="purple"><i class="fa-solid fa-flag"></i> Meeting Booked</span>
              <span class="biz-hero__chip" data-tone="success"><i class="fa-solid fa-face-smile"></i> Sentiment +0.84</span>
            </div>
          </div>
          <button type="button" class="biz-hero__toggle"><i class="fa-solid fa-chevron-up"></i></button>
        </div>
        <div class="biz-hero__summary">
          <div class="biz-hero__stat"><span class="biz-hero__stat-label">When</span><span class="biz-hero__stat-val">Nov 30, 2026, 9:30 AM (45m)</span></div>
          <div class="biz-hero__stat"><span class="biz-hero__stat-label">Logged By</span><span class="biz-hero__stat-val">Claire Moreau</span></div>
          <div class="biz-hero__stat"><span class="biz-hero__stat-label">Location</span><span class="biz-hero__stat-val"><i class="fa-solid fa-location-dot" style="font-size:0.85em;opacity:0.7;margin-right:4px;"></i>Geneva HQ / Hybrid</span></div>
          <div class="biz-hero__stat"><span class="biz-hero__stat-label">Source</span><span class="biz-hero__stat-val"><i class="fa-solid fa-cloud" style="font-size:0.85em;opacity:0.7;margin-right:4px;"></i>Synced from Microsoft365</span></div>
        </div>
      </div>`;

    const orgHero = `
      <div class="biz-hero" data-panel="organization-header">
        <div class="biz-hero__identity">
          <div class="biz-hero__avatar"><span class="biz-hero__initials">IC</span><span class="biz-hero__presence"></span></div>
          <div class="biz-hero__copy">
            <div class="biz-hero__title-row"><h1 class="biz-hero__name">International Cheese Federation</h1></div>
            <div class="biz-hero__aka">Legal name: Fédération Internationale du Fromage SARL</div>
            <div class="biz-hero__badges">
              <span class="biz-hero__entity-chip"><i class="fa-solid fa-building"></i> Organizations</span>
              <span class="biz-hero__chip" data-tone="success">Active</span>
            </div>
          </div>
          <button type="button" class="biz-hero__toggle"><i class="fa-solid fa-chevron-up"></i></button>
        </div>
        <div class="biz-hero__summary">
          <div class="biz-hero__stat"><span class="biz-hero__stat-label">Parent Org</span><button type="button" class="biz-hero__stat-val">Global Dairy Alliance</button></div>
          <div class="biz-hero__stat"><span class="biz-hero__stat-label">Website</span><a class="biz-hero__stat-val is-link" href="#website">https://cheesefed.example.org</a></div>
          <div class="biz-hero__stat"><span class="biz-hero__stat-label">Email</span><a class="biz-hero__stat-val is-link" href="#email">secretariat@cheesefed.example.org</a></div>
          <div class="biz-hero__stat"><span class="biz-hero__stat-label">Location</span><span class="biz-hero__stat-val">Geneva, GE, CH</span></div>
        </div>
      </div>`;

    const personHero = `
      <div class="biz-hero" data-panel="person-header">
        <div class="biz-hero__identity">
          <div class="biz-hero__avatar"><span class="biz-hero__initials">CM</span><span class="biz-hero__presence"></span></div>
          <div class="biz-hero__copy">
            <div class="biz-hero__title-row"><h1 class="biz-hero__name">Claire Moreau</h1></div>
            <div class="biz-hero__badges">
              <span class="biz-hero__entity-chip"><i class="fa-solid fa-database"></i> People</span>
              <span class="biz-hero__chip" data-tone="success">Active</span>
              <span class="biz-hero__chip" data-tone="muted"><i class="fa-solid fa-layer-group"></i> Executive</span>
              <span class="biz-hero__chip biz-hero__chip--interactive"><i class="fa-solid fa-briefcase"></i> Operations <span class="biz-hero__chip-count">+2</span></span>
            </div>
          </div>
          <button type="button" class="biz-hero__toggle"><i class="fa-solid fa-chevron-up"></i></button>
        </div>
        <div class="biz-hero__summary">
          <div class="biz-hero__stat"><span class="biz-hero__stat-label">Title</span><span class="biz-hero__stat-val">VP of Member Standards</span></div>
          <div class="biz-hero__stat"><span class="biz-hero__stat-label">Organization</span><button type="button" class="biz-hero__stat-val">International Cheese Federation</button></div>
          <div class="biz-hero__stat"><span class="biz-hero__stat-label">Email</span><a class="biz-hero__stat-val is-link" href="#email">claire.moreau@cheesefed.example.org</a></div>
          <div class="biz-hero__stat"><span class="biz-hero__stat-label">Location</span><span class="biz-hero__stat-val">Lyon, France</span></div>
        </div>
      </div>`;

    const activityContent = `
      <section class="collapsible-mock" data-panel="activity-content">
        <div class="collapsible-mock__hdr"><i class="fa-solid fa-note-sticky"></i> Notes</div>
        <div class="collapsible-mock__body">
          <div class="mja-content__reader">
            <div class="mja-content__toolbar">
              <div class="mja-content__stats">
                <span class="mja-pill"><i class="fa-solid fa-file-lines"></i> 18 words</span>
                <span class="mja-pill mja-pill--muted">124 characters</span>
              </div>
              <button type="button" class="mja-btn-subtle"><i class="fa-solid fa-copy"></i> <span>Copy</span></button>
            </div>
            <div class="mja-content__body">Confirmed Q4 accreditation audit schedule and updated delegate list for all 14 regional chapters ahead of the Geneva summit.</div>
          </div>
        </div>
      </section>`;

    const activityLinks = `
      <section class="collapsible-mock" data-panel="activity-links">
        <div class="collapsible-mock__hdr"><i class="fa-solid fa-users"></i> Participants</div>
        <div class="collapsible-mock__body">
          <div class="mja-links-grid">
            <div class="mja-link-card">
              <div class="mja-link-card__role" data-role="organizer">Organizer</div>
              <div class="mja-link-card__body"><div class="mja-link-card__name"><i class="fa-solid fa-user"></i><span>Claire Moreau</span></div><span class="mja-link-card__entity">MJ_BizApps_Common: People</span></div>
              <i class="fa-solid fa-arrow-up-right-from-square mja-link-card__open"></i>
            </div>
            <div class="mja-link-card">
              <div class="mja-link-card__role" data-role="regarding">Regarding</div>
              <div class="mja-link-card__body"><div class="mja-link-card__name"><i class="fa-solid fa-building"></i><span>International Cheese Federation</span></div><span class="mja-link-card__entity">MJ_BizApps_Common: Organizations</span></div>
              <i class="fa-solid fa-arrow-up-right-from-square mja-link-card__open"></i>
            </div>
          </div>
        </div>
      </section>`;

    const extraCss = `
      ${identityCss}
      .biz-hero {
        display: flex;
        flex-direction: column;
        gap: var(--mj-space-4);
        padding: 20px 24px;
        margin-bottom: var(--mj-space-4);
        background: var(--mj-bg-surface-card);
        border: 1px solid var(--mj-border-default);
        border-radius: var(--mj-radius-xl, 16px);
        box-shadow: var(--mj-shadow-md);
        position: relative;
        overflow: hidden;
      }
      .biz-hero::before {
        content: '';
        position: absolute;
        top: 0;
        left: 0;
        right: 0;
        height: 3.5px;
        background: linear-gradient(90deg, var(--mj-brand-primary) 0%, var(--mj-brand-accent) 50%, var(--mj-status-success) 100%);
      }
      .biz-hero__entity-chip {
        display: inline-flex;
        align-items: center;
        gap: 4px;
        padding: 2px 8px;
        border-radius: var(--mj-radius-sm);
        background: var(--mj-status-info-bg);
        color: var(--mj-brand-primary);
        font-size: var(--mj-text-xs);
        font-weight: var(--mj-font-semibold);
      }
      .biz-hero__chip {
        display: inline-flex;
        align-items: center;
        gap: 5px;
        padding: 2px 9px;
        border-radius: var(--mj-radius-full);
        font-size: var(--mj-text-xs);
        font-weight: var(--mj-font-semibold);
        letter-spacing: 0.02em;
        background: var(--mj-bg-surface-sunken);
        color: var(--mj-text-secondary);
        border: 1px solid var(--mj-border-default);
      }
      .biz-hero__chip[data-tone='info'] {
        background: var(--mj-status-info-bg);
        color: var(--mj-status-info-text);
        border-color: var(--mj-status-info-border);
      }
      .biz-hero__chip[data-tone='purple'] {
        background: var(--mj-color-violet-100);
        color: var(--mj-color-violet-700);
        border-color: var(--mj-border-default);
      }
      .biz-hero__chip[data-tone='success'] {
        background: var(--mj-status-success-bg);
        color: var(--mj-status-success-text);
        border-color: var(--mj-status-success-border);
      }
      .biz-hero__chip[data-tone='success']::before {
        content: '';
        width: 6px;
        height: 6px;
        border-radius: 50%;
        background: var(--mj-status-success);
      }
      .biz-hero__chip[data-tone='warning'] {
        background: var(--mj-status-warning-bg);
        color: var(--mj-status-warning-text);
        border-color: var(--mj-status-warning-border);
      }
      .biz-hero__stat {
        display: flex;
        flex-direction: column;
        gap: 3px;
        min-width: 0;
      }
      .mja-content__reader { border: 1px solid var(--mj-border-default); border-radius: var(--mj-radius-md); background: var(--mj-bg-surface); overflow: hidden; box-shadow: var(--mj-shadow-sm); }
      .mja-content__toolbar { display: flex; align-items: center; justify-content: space-between; padding: 10px 14px; background: var(--mj-bg-surface-card); border-bottom: 1px solid var(--mj-border-default); }
      .mja-content__stats { display: flex; align-items: center; gap: 8px; }
      .mja-pill { display: inline-flex; align-items: center; gap: 5px; font-size: 11px; font-weight: 600; color: var(--mj-text-secondary); background: var(--mj-bg-surface-sunken); padding: 2px 8px; border-radius: 9999px; }
      .mja-pill--muted { background: transparent; color: var(--mj-text-muted); font-weight: 500; }
      .mja-btn-subtle { display: inline-flex; align-items: center; gap: 6px; padding: 4px 10px; font-size: 12px; font-weight: 500; color: var(--mj-text-secondary); background: transparent; border: 1px solid var(--mj-border-default); border-radius: 6px; }
      .mja-content__body { padding: 16px 18px; font-size: 14px; line-height: 1.65; color: var(--mj-text-primary); }
      .mja-links-grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(260px, 1fr)); gap: 10px; padding: 4px 0; }
      .mja-link-card { display: flex; align-items: center; gap: 10px; padding: 10px 12px; border-radius: var(--mj-radius-md, 8px); border: 1px solid var(--mj-border-default); background: var(--mj-bg-surface); }
      .mja-link-card__role { font-size: 10px; font-weight: 700; text-transform: uppercase; letter-spacing: 0.05em; padding: 2px 6px; border-radius: 4px; background: var(--mj-bg-surface-sunken); color: var(--mj-text-secondary); }
      .mja-link-card__role[data-role="regarding"] { background: var(--mj-status-info-bg); color: var(--mj-status-info-text); }
      .mja-link-card__role[data-role="organizer"] { background: var(--mj-status-warning-bg); color: var(--mj-status-warning-text); }
      .mja-link-card__body { display: flex; flex-direction: column; gap: 2px; flex: 1; min-width: 0; }
      .mja-link-card__name { display: flex; align-items: center; gap: 6px; font-size: 13px; font-weight: 600; color: var(--mj-text-primary); }
      .mja-link-card__entity { font-size: 11px; color: var(--mj-text-muted); }
      .mja-link-card__open { font-size: 12px; color: var(--mj-text-muted); opacity: 0.6; }
    `;

    return {
        bodyHtml: [activityHero, orgHero, personHero, activityContent, activityLinks].join('\n'),
        extraCss,
        panels: [
            { id: 'activity-header', selector: '[data-panel="activity-header"]' },
            { id: 'organization-header', selector: '[data-panel="organization-header"]' },
            { id: 'person-header', selector: '[data-panel="person-header"]' },
            { id: 'activity-content', selector: '[data-panel="activity-content"]' },
            { id: 'activity-links', selector: '[data-panel="activity-links"]' },
        ],
    };
}

function buildAfterBodies(coreMod, identityCss) {
    const {
        ComputeSurfaceProps,
        ComputeCardProps,
        ComputeBadgeProps,
        ComputeRowProps,
    } = coreMod;

    const surfaceBare = ComputeSurfaceProps({ Level: 'bare', Frameless: true, Padding: 'none' }).ClassName;
    const cardHero = ComputeCardProps({ Level: 'base', Elevation: 'md', Padding: 'none', Gap: 'none' }).ClassName;
    const cardBase = ComputeCardProps({ Level: 'base', Elevation: 'sm', Padding: 'none', Gap: 'none' }).ClassName;
    const cardInteractive = ComputeCardProps({ Level: 'base', Elevation: 'none', Padding: 'sm', Gap: 'sm', Interactive: true }).ClassName;
    const rowStat = ComputeRowProps({ Density: 'sm', Tone: 'neutral' }).ClassName;

    function badgeTag(label, tone, variant, pill, iconClass = null, dot = false, extraClass = '') {
        const props = ComputeBadgeProps({ Tone: tone, Variant: variant, Size: 'sm', Pill: pill, Dot: dot });
        const vars = Object.entries(props.CssVars).map(([k, v]) => `${k}: ${v}`).join('; ');
        return `<mj-badge class="${props.ClassName} ${extraClass}" style="${vars}">
          ${dot ? '<span mjBadgeIndicator class="mj-badge-indicator"></span>' : ''}
          ${iconClass ? `<i mjBadgeIcon class="mj-badge-icon ${iconClass}" aria-hidden="true"></i>` : ''}
          <span mjBadgeLabel class="mj-badge-label">${label}</span>
        </mj-badge>`;
    }

    const activityHero = `
      <mj-surface class="${surfaceBare}" data-panel="activity-header">
        <mj-card class="${cardHero} biz-hero">
          <div class="biz-hero__identity">
            <div class="biz-hero__avatar" style="background: linear-gradient(135deg, var(--mj-brand-primary) 0%, var(--mj-brand-primary-hover) 100%);">
              <i class="fa-solid fa-envelope" style="font-size: 1.5rem; color: var(--mj-brand-on-primary);"></i>
            </div>
            <div class="biz-hero__copy">
              <div class="biz-hero__title-row"><h1 class="biz-hero__name">Q4 Governance &amp; Member Renewal Outreach</h1></div>
              <div class="biz-hero__badges">
                ${badgeTag('Email', 'info', 'subtle', false, 'fa-solid fa-envelope', false, 'biz-hero__entity-chip')}
                ${badgeTag('Outbound', 'info', 'subtle', true, 'fa-solid fa-arrow-up-right', false, 'biz-hero__chip')}
                ${badgeTag('Completed', 'success', 'subtle', true, null, true, 'biz-hero__chip')}
                ${badgeTag('Meeting Booked', 'info', 'outline', true, 'fa-solid fa-flag', false, 'biz-hero__chip')}
                ${badgeTag('Sentiment +0.84', 'success', 'subtle', true, 'fa-solid fa-face-smile', false, 'biz-hero__chip')}
              </div>
            </div>
            <button type="button" class="biz-hero__toggle"><i class="fa-solid fa-chevron-up"></i></button>
          </div>
          <div class="biz-hero__summary">
            <mj-row class="${rowStat} biz-hero__stat"><div mjRowContent class="mj-row-content biz-hero__stat-content"><span class="biz-hero__stat-label">When</span><span class="biz-hero__stat-val">Nov 30, 2026, 9:30 AM (45m)</span></div></mj-row>
            <mj-row class="${rowStat} biz-hero__stat"><div mjRowContent class="mj-row-content biz-hero__stat-content"><span class="biz-hero__stat-label">Logged By</span><span class="biz-hero__stat-val">Claire Moreau</span></div></mj-row>
            <mj-row class="${rowStat} biz-hero__stat"><div mjRowContent class="mj-row-content biz-hero__stat-content"><span class="biz-hero__stat-label">Location</span><span class="biz-hero__stat-val"><i class="fa-solid fa-location-dot" style="font-size:0.85em;opacity:0.7;margin-right:4px;"></i>Geneva HQ / Hybrid</span></div></mj-row>
            <mj-row class="${rowStat} biz-hero__stat"><div mjRowContent class="mj-row-content biz-hero__stat-content"><span class="biz-hero__stat-label">Source</span><span class="biz-hero__stat-val"><i class="fa-solid fa-cloud" style="font-size:0.85em;opacity:0.7;margin-right:4px;"></i>Synced from Microsoft365</span></div></mj-row>
          </div>
        </mj-card>
      </mj-surface>`;

    const orgHero = `
      <mj-surface class="${surfaceBare}" data-panel="organization-header">
        <mj-card class="${cardHero} biz-hero">
          <div class="biz-hero__identity">
            <div class="biz-hero__avatar"><span class="biz-hero__initials">IC</span><span class="biz-hero__presence"></span></div>
            <div class="biz-hero__copy">
              <div class="biz-hero__title-row"><h1 class="biz-hero__name">International Cheese Federation</h1></div>
              <div class="biz-hero__aka">Legal name: Fédération Internationale du Fromage SARL</div>
              <div class="biz-hero__badges">
                ${badgeTag('Organizations', 'info', 'subtle', false, 'fa-solid fa-building', false, 'biz-hero__entity-chip')}
                ${badgeTag('Active', 'success', 'subtle', true, null, true, 'biz-hero__chip')}
              </div>
            </div>
            <button type="button" class="biz-hero__toggle"><i class="fa-solid fa-chevron-up"></i></button>
          </div>
          <div class="biz-hero__summary">
            <mj-row class="${rowStat} biz-hero__stat"><div mjRowContent class="mj-row-content biz-hero__stat-content"><span class="biz-hero__stat-label">Parent Org</span><button type="button" class="biz-hero__stat-val">Global Dairy Alliance</button></div></mj-row>
            <mj-row class="${rowStat} biz-hero__stat"><div mjRowContent class="mj-row-content biz-hero__stat-content"><span class="biz-hero__stat-label">Website</span><a class="biz-hero__stat-val is-link" href="#website">https://cheesefed.example.org</a></div></mj-row>
            <mj-row class="${rowStat} biz-hero__stat"><div mjRowContent class="mj-row-content biz-hero__stat-content"><span class="biz-hero__stat-label">Email</span><a class="biz-hero__stat-val is-link" href="#email">secretariat@cheesefed.example.org</a></div></mj-row>
            <mj-row class="${rowStat} biz-hero__stat"><div mjRowContent class="mj-row-content biz-hero__stat-content"><span class="biz-hero__stat-label">Location</span><span class="biz-hero__stat-val">Geneva, GE, CH</span></div></mj-row>
          </div>
        </mj-card>
      </mj-surface>`;

    const personHero = `
      <mj-surface class="${surfaceBare}" data-panel="person-header">
        <mj-card class="${cardHero} biz-hero">
          <div class="biz-hero__identity">
            <div class="biz-hero__avatar"><span class="biz-hero__initials">CM</span><span class="biz-hero__presence"></span></div>
            <div class="biz-hero__copy">
              <div class="biz-hero__title-row"><h1 class="biz-hero__name">Claire Moreau</h1></div>
              <div class="biz-hero__badges">
                ${badgeTag('People', 'info', 'subtle', false, 'fa-solid fa-database', false, 'biz-hero__entity-chip')}
                ${badgeTag('Active', 'success', 'subtle', true, null, true, 'biz-hero__chip')}
                ${badgeTag('Executive', 'neutral', 'subtle', true, 'fa-solid fa-layer-group', false, 'biz-hero__chip')}
                ${badgeTag('Operations <span class="biz-hero__chip-count">+2</span>', 'neutral', 'subtle', true, 'fa-solid fa-briefcase', false, 'biz-hero__chip biz-hero__chip--interactive')}
              </div>
            </div>
            <button type="button" class="biz-hero__toggle"><i class="fa-solid fa-chevron-up"></i></button>
          </div>
          <div class="biz-hero__summary">
            <mj-row class="${rowStat} biz-hero__stat"><div mjRowContent class="mj-row-content biz-hero__stat-content"><span class="biz-hero__stat-label">Title</span><span class="biz-hero__stat-val">VP of Member Standards</span></div></mj-row>
            <mj-row class="${rowStat} biz-hero__stat"><div mjRowContent class="mj-row-content biz-hero__stat-content"><span class="biz-hero__stat-label">Organization</span><button type="button" class="biz-hero__stat-val">International Cheese Federation</button></div></mj-row>
            <mj-row class="${rowStat} biz-hero__stat"><div mjRowContent class="mj-row-content biz-hero__stat-content"><span class="biz-hero__stat-label">Email</span><a class="biz-hero__stat-val is-link" href="#email">claire.moreau@cheesefed.example.org</a></div></mj-row>
            <mj-row class="${rowStat} biz-hero__stat"><div mjRowContent class="mj-row-content biz-hero__stat-content"><span class="biz-hero__stat-label">Location</span><span class="biz-hero__stat-val">Lyon, France</span></div></mj-row>
          </div>
        </mj-card>
      </mj-surface>`;

    const activityContent = `
      <mj-surface class="${surfaceBare}" data-panel="activity-content">
        <section class="collapsible-mock">
          <div class="collapsible-mock__hdr"><i class="fa-solid fa-note-sticky"></i> Notes</div>
          <div class="collapsible-mock__body">
            <mj-card class="${cardBase} mja-content__reader">
              <div mjCardHeader class="mj-card-header mja-content__toolbar">
                <div class="mja-content__stats">
                  ${badgeTag('18 words', 'neutral', 'subtle', true, 'fa-solid fa-file-lines')}
                  ${badgeTag('124 characters', 'neutral', 'outline', true)}
                </div>
                <button type="button" class="mja-btn-subtle"><i class="fa-solid fa-copy"></i> <span>Copy</span></button>
              </div>
              <div mjCardBody class="mj-card-body mja-content__body">Confirmed Q4 accreditation audit schedule and updated delegate list for all 14 regional chapters ahead of the Geneva summit.</div>
            </mj-card>
          </div>
        </section>
      </mj-surface>`;

    const activityLinks = `
      <mj-surface class="${surfaceBare}" data-panel="activity-links">
        <section class="collapsible-mock">
          <div class="collapsible-mock__hdr"><i class="fa-solid fa-users"></i> Participants</div>
          <div class="collapsible-mock__body">
            <div class="mja-links-grid">
              <mj-card class="${cardInteractive} mja-link-card">
                <mj-row class="${rowStat} mja-link-row">
                  <span mjRowLeading class="mj-row-leading">${badgeTag('Organizer', 'warning', 'subtle', false)}</span>
                  <div mjRowContent class="mj-row-content mja-link-card__body"><div class="mja-link-card__name"><i class="fa-solid fa-user"></i><span>Claire Moreau</span></div><span class="mja-link-card__entity">MJ_BizApps_Common: People</span></div>
                  <span mjRowTrailing class="mj-row-trailing"><i class="fa-solid fa-arrow-up-right-from-square mja-link-card__open"></i></span>
                </mj-row>
              </mj-card>
              <mj-card class="${cardInteractive} mja-link-card">
                <mj-row class="${rowStat} mja-link-row">
                  <span mjRowLeading class="mj-row-leading">${badgeTag('Regarding', 'info', 'subtle', false)}</span>
                  <div mjRowContent class="mj-row-content mja-link-card__body"><div class="mja-link-card__name"><i class="fa-solid fa-building"></i><span>International Cheese Federation</span></div><span class="mja-link-card__entity">MJ_BizApps_Common: Organizations</span></div>
                  <span mjRowTrailing class="mj-row-trailing"><i class="fa-solid fa-arrow-up-right-from-square mja-link-card__open"></i></span>
                </mj-row>
              </mj-card>
            </div>
          </div>
        </section>
      </mj-surface>`;

    const extraCss = `
      ${identityCss}
      .biz-hero.mj-card { padding: 20px 24px; border-radius: var(--mj-radius-xl, 16px); gap: var(--mj-space-4); background: var(--mj-bg-surface-card); }
      .biz-hero__stat.mj-row { padding: 0; min-height: auto; border: none; background: transparent; align-items: stretch; }
      .biz-hero__stat-content.mj-row-content { gap: 3px; }
      .mja-content__reader.mj-card { padding: 0; gap: 0; overflow: hidden; }
      .mja-content__toolbar { display: flex; align-items: center; justify-content: space-between; padding: 10px 14px; background: var(--mj-bg-surface-card); border-bottom: 1px solid var(--mj-border-default); }
      .mja-content__stats { display: flex; align-items: center; gap: 8px; }
      .mja-btn-subtle { display: inline-flex; align-items: center; gap: 6px; padding: 4px 10px; font-size: 12px; font-weight: 500; color: var(--mj-text-secondary); background: transparent; border: 1px solid var(--mj-border-default); border-radius: 6px; }
      .mja-content__body { padding: 16px 18px; font-size: 14px; line-height: 1.65; color: var(--mj-text-primary); }
      .mja-links-grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(260px, 1fr)); gap: 10px; padding: 4px 0; }
      .mja-link-card.mj-card { padding: 10px 12px; gap: 0; }
      .mja-link-row.mj-row { padding: 0; min-height: auto; border: none; background: transparent; width: 100%; }
      .mja-link-card__name { display: flex; align-items: center; gap: 6px; font-size: 13px; font-weight: 600; color: var(--mj-text-primary); }
      .mja-link-card__entity { font-size: 11px; color: var(--mj-text-muted); }
      .mja-link-card__open { font-size: 12px; color: var(--mj-text-muted); opacity: 0.6; }
    `;

    return {
        bodyHtml: [activityHero, orgHero, personHero, activityContent, activityLinks].join('\n'),
        extraCss,
        panels: [
            { id: 'activity-header', selector: '[data-panel="activity-header"]' },
            { id: 'organization-header', selector: '[data-panel="organization-header"]' },
            { id: 'person-header', selector: '[data-panel="person-header"]' },
            { id: 'activity-content', selector: '[data-panel="activity-content"]' },
            { id: 'activity-links', selector: '[data-panel="activity-links"]' },
        ],
    };
}

async function runPhase(phase) {
    mkdirSync(SCREENSHOT_DIR, { recursive: true });
    const tokensCss = resolvePrimitivesCss('tokens.css');
    const primitivesCss = resolvePrimitivesCss('primitives.css');
    const identityCss = readFileSync(resolve(ANGULAR_ROOT, 'src/lib/components/identity-header/identity-header.css'), 'utf8');
    const faRoot = resolveFontAwesomeRoot();
    const faCssUrl = faRoot ? '/fa/css/all.min.css' : null;

    const coreMod = await import(resolvePrimitivesCorePath());
    const data = phase === 'before' ? buildBeforeBodies(identityCss) : buildAfterBodies(coreMod, identityCss);
    const html = buildPageHtml(`BizApps Common Read-Only Panels (${phase})`, data.bodyHtml, data.extraCss, tokensCss, primitivesCss, faCssUrl, '');

    const { server, baseUrl } = await startHarnessServer(html, faRoot);
    const pw = require(resolvePlaywrightPath());
    const browser = await pw.chromium.launch({ headless: true });
    const pageErrors = [];
    const consoleErrors = [];
    const captured = [];

    try {
        const page = await browser.newPage({ viewport: { width: 1280, height: 960 } });
        page.on('pageerror', (err) => pageErrors.push(err.message));
        page.on('console', (msg) => {
            if (msg.type() === 'error') {
                consoleErrors.push(msg.text());
            }
        });

        await page.goto(baseUrl, { waitUntil: 'networkidle' });
        await page.waitForSelector('[data-testid="panel-harness"]');

        const fullRel = `packages/Angular/playwright/screenshots/${phase}-all-panels.png`;
        const fullAbs = resolve(REPO_ROOT, fullRel);
        await page.screenshot({ path: fullAbs, fullPage: true });
        captured.push({ panel: 'all', path: fullRel, bytes: statSync(fullAbs).size });

        for (const panel of data.panels) {
            const loc = page.locator(panel.selector);
            const box = await loc.boundingBox();
            const rel = `packages/Angular/playwright/screenshots/${phase}-${panel.id}.png`;
            const abs = resolve(REPO_ROOT, rel);
            await loc.screenshot({ path: abs });
            captured.push({
                panel: panel.id,
                path: rel,
                bytes: statSync(abs).size,
                width: box ? Math.round(box.width) : 0,
                height: box ? Math.round(box.height) : 0,
            });
        }

        const brokenImages = await page.evaluate(() =>
            Array.from(document.querySelectorAll('img')).filter((img) => !img.complete || img.naturalWidth === 0).length,
        );

        if (pageErrors.length > 0 || consoleErrors.length > 0 || brokenImages > 0) {
            throw new Error(JSON.stringify({ phase, pageErrors, consoleErrors, brokenImages }));
        }

        console.log(JSON.stringify({ phase, passed: true, pageErrors: 0, consoleErrors: 0, brokenImages: 0, captured }, null, 2));
    } finally {
        await browser.close();
        server.close();
    }
}

const phaseArg = process.argv.find((a) => a.startsWith('--phase='));
const phase = phaseArg ? phaseArg.split('=')[1] : 'after';
if (phase !== 'before' && phase !== 'after') {
    console.error(`Invalid --phase=${phase}`);
    process.exit(1);
}
runPhase(phase).catch((err) => {
    console.error(err);
    process.exit(1);
});
