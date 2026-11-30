import { existsSync, mkdirSync, readFileSync, statSync } from 'node:fs';
import { createServer } from 'node:http';
import { createRequire } from 'node:module';
import { dirname, extname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const HERE = dirname(fileURLToPath(import.meta.url));
const ANGULAR_ROOT = resolve(HERE, '..');
const REPO_ROOT = resolve(ANGULAR_ROOT, '..', '..');
const require = createRequire(import.meta.url);

function resolveFromWorkspace(specifier) {
    const candidates = [
        ANGULAR_ROOT,
        REPO_ROOT,
        resolve(REPO_ROOT, '..'),
        resolve(REPO_ROOT, '..', '..'),
        resolve(REPO_ROOT, '..', '..', 'node_modules', '.pnpm', 'node_modules'),
    ];
    return require.resolve(specifier, { paths: candidates });
}

function resolveFontAwesomeRoot() {
    const pnpmDir = resolve(REPO_ROOT, '..', '..', 'node_modules', '.pnpm');
    if (existsSync(pnpmDir)) {
        const match = require('node:fs')
            .readdirSync(pnpmDir)
            .find((name) => name.startsWith('@fortawesome+fontawesome-free@'));
        if (match) {
            return resolve(pnpmDir, match, 'node_modules', '@fortawesome', 'fontawesome-free');
        }
    }
    return dirname(dirname(resolveFromWorkspace('@fortawesome/fontawesome-free/package.json')));
}

function extractInlineStyles(tsPath) {
    const src = readFileSync(tsPath, 'utf8');
    const match = src.match(/styles:\s*\[\s*`([\s\S]*?)`\s*\]/);
    return match ? match[1] : '';
}

function getArg(flag, fallback) {
    const idx = process.argv.indexOf(flag);
    return idx !== -1 && process.argv[idx + 1] ? process.argv[idx + 1] : fallback;
}

const MIME_TYPES = {
    '.html': 'text/html; charset=utf-8',
    '.css': 'text/css; charset=utf-8',
    '.woff2': 'font/woff2',
    '.ttf': 'font/ttf',
};

function buildBeforeHtml() {
    return `
        <section class="panel-section">
            <div class="panel-label">OrganizationHeaderPanel (before)</div>
            <div class="biz-hero">
                <div class="biz-hero__identity">
                    <div class="biz-hero__avatar"><span class="biz-hero__initials">NW</span><span class="biz-hero__presence"></span></div>
                    <div class="biz-hero__copy">
                        <div class="biz-hero__title-row"><h1 class="biz-hero__name">Northwind Dairy Holdings</h1></div>
                        <div class="biz-hero__aka">Legal name: Northwind Dairy Holdings LLC</div>
                        <div class="biz-hero__badges">
                            <span class="biz-hero__entity-chip"><i class="fa-solid fa-building"></i> Organizations</span>
                            <span class="biz-hero__chip" data-tone="success">Active</span>
                        </div>
                    </div>
                </div>
                <div class="biz-hero__summary">
                    <div class="biz-hero__stat"><span class="biz-hero__stat-label">Parent Org</span><button type="button" class="biz-hero__stat-val">International Cheese Federation</button></div>
                    <div class="biz-hero__stat"><span class="biz-hero__stat-label">Website</span><a class="biz-hero__stat-val is-link" href="#website">https://northwind.example</a></div>
                    <div class="biz-hero__stat"><span class="biz-hero__stat-label">Email</span><a class="biz-hero__stat-val is-link" href="#email">ops@northwind.example</a></div>
                    <div class="biz-hero__stat"><span class="biz-hero__stat-label">Location</span><span class="biz-hero__stat-val">Madison, WI, US</span></div>
                </div>
            </div>
        </section>
        <section class="panel-section">
            <div class="panel-label">PersonHeaderPanel (before)</div>
            <div class="biz-hero">
                <div class="biz-hero__identity">
                    <div class="biz-hero__avatar"><span class="biz-hero__initials">AL</span><span class="biz-hero__presence"></span></div>
                    <div class="biz-hero__copy">
                        <div class="biz-hero__title-row"><h1 class="biz-hero__name">Ada Lovelace</h1></div>
                        <div class="biz-hero__badges">
                            <span class="biz-hero__entity-chip"><i class="fa-solid fa-database"></i> People</span>
                            <span class="biz-hero__chip" data-tone="success">Active</span>
                            <span class="biz-hero__chip" data-tone="muted"><i class="fa-solid fa-layer-group"></i> Executive</span>
                            <span class="biz-hero__chip biz-hero__chip--interactive"><i class="fa-solid fa-briefcase"></i> Governance</span>
                        </div>
                    </div>
                </div>
                <div class="biz-hero__summary">
                    <div class="biz-hero__stat"><span class="biz-hero__stat-label">Title</span><span class="biz-hero__stat-val">VP Operations</span></div>
                    <div class="biz-hero__stat"><span class="biz-hero__stat-label">Organization</span><button type="button" class="biz-hero__stat-val">Northwind Dairy Holdings</button></div>
                    <div class="biz-hero__stat"><span class="biz-hero__stat-label">Email</span><a class="biz-hero__stat-val is-link" href="#ada">ada@northwind.example</a></div>
                    <div class="biz-hero__stat"><span class="biz-hero__stat-label">Location</span><span class="biz-hero__stat-val">Chicago, IL, US</span></div>
                </div>
            </div>
        </section>
        <section class="panel-section">
            <div class="panel-label">ActivityHeaderPanel (before)</div>
            <div class="biz-hero">
                <div class="biz-hero__identity">
                    <div class="biz-hero__avatar" style="background: var(--mj-brand-primary);"><i class="fa-solid fa-phone" style="font-size: 1.5rem; color: var(--mj-brand-on-primary);"></i></div>
                    <div class="biz-hero__copy">
                        <div class="biz-hero__title-row"><h1 class="biz-hero__name">Q4 Renewal Review Call</h1></div>
                        <div class="biz-hero__badges">
                            <span class="biz-hero__entity-chip"><i class="fa-solid fa-phone"></i> Call</span>
                            <span class="biz-hero__chip" data-tone="info"><i class="fa-solid fa-arrow-up-right"></i> Outbound</span>
                            <span class="biz-hero__chip" data-tone="success">Completed</span>
                            <span class="biz-hero__chip" data-tone="purple"><i class="fa-solid fa-flag"></i> Connected</span>
                        </div>
                    </div>
                </div>
                <div class="biz-hero__summary">
                    <div class="biz-hero__stat"><span class="biz-hero__stat-label">When</span><span class="biz-hero__stat-val">Nov 29, 2026, 2:00 PM (45m)</span></div>
                    <div class="biz-hero__stat"><span class="biz-hero__stat-label">Logged By</span><span class="biz-hero__stat-val">Alex Rivera</span></div>
                    <div class="biz-hero__stat"><span class="biz-hero__stat-label">Source</span><span class="biz-hero__stat-val"><i class="fa-solid fa-cloud"></i> Manual</span></div>
                </div>
            </div>
        </section>
        <section class="panel-section">
            <div class="panel-label">ActivityContentPanel, ActivityLinksPanel, ActivityFilesPanel (before)</div>
            <div class="mja-content">
                <div class="mja-content__reader">
                    <div class="mja-content__toolbar">
                        <div class="mja-content__stats">
                            <span class="mja-pill"><i class="fa-solid fa-file-lines"></i> 12 words</span>
                            <span class="mja-pill mja-pill--muted">78 characters</span>
                        </div>
                    </div>
                    <div class="mja-content__body">Reviewed membership renewal schedule and confirmed quarterly audit checkpoints.</div>
                </div>
            </div>
            <div class="mja-links-grid">
                <div class="mja-link-card">
                    <div class="mja-link-card__role" data-role="regarding">Regarding</div>
                    <div class="mja-link-card__body"><div class="mja-link-card__name"><i class="fa-solid fa-building"></i> <span>Northwind Dairy Holdings</span></div><span class="mja-link-card__entity">MJ_BizApps_Common: Organizations</span></div>
                </div>
            </div>
            <div class="mja-files-grid">
                <div class="mja-file-card">
                    <div class="mja-file-card__icon" data-kind="attachment"><i class="fa-solid fa-file-pdf"></i></div>
                    <div class="mja-file-card__meta"><div class="mja-file-card__name">Renewal_Brief.pdf</div><div class="mja-file-card__sub"><span class="mja-file-badge" data-kind="attachment">Attachment</span></div></div>
                </div>
            </div>
        </section>
    `;
}

function styleAttr(vars) {
    const entries = Object.entries(vars || {}).map(([k, v]) => `${k}: ${v}`);
    return entries.length > 0 ? ` style="${entries.join('; ')}"` : '';
}

function buildAfterHtml(core) {
    const surface = core.ComputeSurfaceProps({ Level: 'bare', Frameless: true, Padding: 'none' });
    const heroCard = core.ComputeCardProps({ Level: 'base', Elevation: 'md', Padding: 'md', Gap: 'sm' });
    const entityBadge = core.ComputeBadgeProps({ Tone: 'info', Variant: 'subtle', Size: 'sm' });
    const successBadge = core.ComputeBadgeProps({ Tone: 'success', Variant: 'subtle', Size: 'sm', Dot: true, Pill: true });
    const neutralBadge = core.ComputeBadgeProps({ Tone: 'neutral', Variant: 'subtle', Size: 'sm', Pill: true });
    const infoBadge = core.ComputeBadgeProps({ Tone: 'info', Variant: 'subtle', Size: 'sm', Pill: true });
    const warnBadge = core.ComputeBadgeProps({ Tone: 'warning', Variant: 'subtle', Size: 'xs' });
    const rowProps = core.ComputeRowProps({ Density: 'sm', Tone: 'neutral' });
    const itemCard = core.ComputeCardProps({ Level: 'base', Elevation: 'none', Padding: 'sm', Gap: 'none', Interactive: true });
    const readerCard = core.ComputeCardProps({ Level: 'base', Elevation: 'sm', Padding: 'none', Gap: 'none' });
    const pillBadge = core.ComputeBadgeProps({ Tone: 'neutral', Variant: 'subtle', Size: 'xs', Pill: true });
    const iconSvg = (name) => {
        const paths = core.ResolveIconSvgPaths(name);
        return `<svg viewBox="0 0 24 24" width="16" height="16" fill="none" stroke="currentColor" stroke-width="2" aria-hidden="true">${paths.map((d) => `<path d="${d}"/>`).join('')}</svg>`;
    };
    const sAttr = styleAttr(surface.CssVars);

    return `
        <section class="panel-section">
            <div class="panel-label">OrganizationHeaderPanel (after — ui-primitives-core)</div>
            <div class="${surface.ClassName}"${sAttr}>
                <div class="${heroCard.ClassName} biz-hero"${styleAttr(heroCard.CssVars)}>
                    <div class="biz-hero__identity">
                        <div class="biz-hero__avatar"><span class="biz-hero__initials">NW</span><span class="biz-hero__presence"></span></div>
                        <div class="biz-hero__copy">
                            <div class="biz-hero__title-row"><h1 class="biz-hero__name">Northwind Dairy Holdings</h1></div>
                            <div class="biz-hero__aka">Legal name: Northwind Dairy Holdings LLC</div>
                            <div class="biz-hero__badges">
                                <span class="${entityBadge.ClassName} biz-hero__entity-chip"><span class="mj-badge-icon"><i class="fa-solid fa-building"></i></span><span class="mj-badge-label">Organizations</span></span>
                                <span class="${successBadge.ClassName} biz-hero__chip" data-tone="success"><span class="mj-badge-indicator"></span><span class="mj-badge-label">Active</span></span>
                            </div>
                        </div>
                    </div>
                    <div class="biz-hero__summary">
                        <div class="${rowProps.ClassName} biz-hero__stat"><div class="mj-row-content biz-hero__stat-content"><span class="biz-hero__stat-label">Parent Org</span><button type="button" class="biz-hero__stat-val">International Cheese Federation</button></div></div>
                        <div class="${rowProps.ClassName} biz-hero__stat"><div class="mj-row-content biz-hero__stat-content"><span class="biz-hero__stat-label">Website</span><a class="biz-hero__stat-val is-link" href="#website">https://northwind.example</a></div></div>
                        <div class="${rowProps.ClassName} biz-hero__stat"><div class="mj-row-content biz-hero__stat-content"><span class="biz-hero__stat-label">Email</span><a class="biz-hero__stat-val is-link" href="#email">ops@northwind.example</a></div></div>
                        <div class="${rowProps.ClassName} biz-hero__stat"><div class="mj-row-content biz-hero__stat-content"><span class="biz-hero__stat-label">Location</span><span class="biz-hero__stat-val">Madison, WI, US</span></div></div>
                    </div>
                </div>
            </div>
        </section>
        <section class="panel-section">
            <div class="panel-label">PersonHeaderPanel (after — ui-primitives-core)</div>
            <div class="${surface.ClassName}"${sAttr}>
                <div class="${heroCard.ClassName} biz-hero"${styleAttr(heroCard.CssVars)}>
                    <div class="biz-hero__identity">
                        <div class="biz-hero__avatar"><span class="biz-hero__initials">AL</span><span class="biz-hero__presence"></span></div>
                        <div class="biz-hero__copy">
                            <div class="biz-hero__title-row"><h1 class="biz-hero__name">Ada Lovelace</h1></div>
                            <div class="biz-hero__badges">
                                <span class="${entityBadge.ClassName} biz-hero__entity-chip"><span class="mj-badge-icon"><i class="fa-solid fa-database"></i></span><span class="mj-badge-label">People</span></span>
                                <span class="${successBadge.ClassName} biz-hero__chip" data-tone="success"><span class="mj-badge-indicator"></span><span class="mj-badge-label">Active</span></span>
                                <span class="${neutralBadge.ClassName} biz-hero__chip" data-tone="muted"><span class="mj-badge-icon"><i class="fa-solid fa-layer-group"></i></span><span class="mj-badge-label">Executive</span></span>
                                <span class="${neutralBadge.ClassName} biz-hero__chip biz-hero__chip--interactive"><span class="mj-badge-icon"><i class="fa-solid fa-briefcase"></i></span><span class="mj-badge-label">Governance</span></span>
                            </div>
                        </div>
                    </div>
                    <div class="biz-hero__summary">
                        <div class="${rowProps.ClassName} biz-hero__stat"><div class="mj-row-content biz-hero__stat-content"><span class="biz-hero__stat-label">Title</span><span class="biz-hero__stat-val">VP Operations</span></div></div>
                        <div class="${rowProps.ClassName} biz-hero__stat"><div class="mj-row-content biz-hero__stat-content"><span class="biz-hero__stat-label">Organization</span><button type="button" class="biz-hero__stat-val">Northwind Dairy Holdings</button></div></div>
                        <div class="${rowProps.ClassName} biz-hero__stat"><div class="mj-row-content biz-hero__stat-content"><span class="biz-hero__stat-label">Email</span><a class="biz-hero__stat-val is-link" href="#ada">ada@northwind.example</a></div></div>
                        <div class="${rowProps.ClassName} biz-hero__stat"><div class="mj-row-content biz-hero__stat-content"><span class="biz-hero__stat-label">Location</span><span class="biz-hero__stat-val">Chicago, IL, US</span></div></div>
                    </div>
                </div>
            </div>
        </section>
        <section class="panel-section">
            <div class="panel-label">ActivityHeaderPanel (after — ui-primitives-core)</div>
            <div class="${surface.ClassName}"${sAttr}>
                <div class="${heroCard.ClassName} biz-hero"${styleAttr(heroCard.CssVars)}>
                    <div class="biz-hero__identity">
                        <div class="biz-hero__avatar" style="background: var(--mj-brand-primary);"><i class="fa-solid fa-phone" style="font-size: 1.5rem; color: var(--mj-brand-on-primary);"></i></div>
                        <div class="biz-hero__copy">
                            <div class="biz-hero__title-row"><h1 class="biz-hero__name">Q4 Renewal Review Call</h1></div>
                            <div class="biz-hero__badges">
                                <span class="${entityBadge.ClassName} biz-hero__entity-chip"><span class="mj-badge-icon"><i class="fa-solid fa-phone"></i></span><span class="mj-badge-label">Call</span></span>
                                <span class="${infoBadge.ClassName} biz-hero__chip" data-tone="info"><span class="mj-badge-icon"><i class="fa-solid fa-arrow-up-right"></i></span><span class="mj-badge-label">Outbound</span></span>
                                <span class="${successBadge.ClassName} biz-hero__chip" data-tone="success"><span class="mj-badge-indicator"></span><span class="mj-badge-label">Completed</span></span>
                                <span class="${infoBadge.ClassName} biz-hero__chip" data-tone="purple"><span class="mj-badge-icon"><i class="fa-solid fa-flag"></i></span><span class="mj-badge-label">Connected</span></span>
                            </div>
                        </div>
                    </div>
                    <div class="biz-hero__summary">
                        <div class="${rowProps.ClassName} biz-hero__stat"><div class="mj-row-content biz-hero__stat-content"><span class="biz-hero__stat-label">When</span><span class="biz-hero__stat-val">Nov 29, 2026, 2:00 PM (45m)</span></div></div>
                        <div class="${rowProps.ClassName} biz-hero__stat"><div class="mj-row-content biz-hero__stat-content"><span class="biz-hero__stat-label">Logged By</span><span class="biz-hero__stat-val">Alex Rivera</span></div></div>
                        <div class="${rowProps.ClassName} biz-hero__stat"><div class="mj-row-content biz-hero__stat-content"><span class="biz-hero__stat-label">Source</span><span class="biz-hero__stat-val"><i class="fa-solid fa-cloud"></i> Manual</span></div></div>
                    </div>
                </div>
            </div>
        </section>
        <section class="panel-section">
            <div class="panel-label">ActivityContentPanel, ActivityLinksPanel, ActivityFilesPanel (after — ui-primitives-core)</div>
            <div class="${surface.ClassName} mja-content"${sAttr}>
                <div class="${readerCard.ClassName} mja-content__reader"${styleAttr(readerCard.CssVars)}>
                    <div class="mj-card-header mja-content__toolbar">
                        <div class="mja-content__stats">
                            <span class="${pillBadge.ClassName} mja-pill"><span class="mj-badge-icon"><i class="fa-solid fa-file-lines"></i></span><span class="mj-badge-label">12 words</span></span>
                            <span class="${pillBadge.ClassName} mja-pill mja-pill--muted"><span class="mj-badge-label">78 characters</span></span>
                        </div>
                    </div>
                    <div class="mj-card-body mja-content__body">Reviewed membership renewal schedule and confirmed quarterly audit checkpoints.</div>
                </div>
            </div>
            <div class="${surface.ClassName} mja-links-grid"${sAttr}>
                <div class="${itemCard.ClassName} mja-link-card"${styleAttr(itemCard.CssVars)}>
                    <div class="${rowProps.ClassName}">
                        <span class="mj-row-leading"><span class="${infoBadge.ClassName} mja-link-card__role" data-role="regarding">Regarding</span></span>
                        <div class="mj-row-content mja-link-card__body"><div class="mja-link-card__name"><i class="fa-solid fa-building"></i> <span>Northwind Dairy Holdings</span></div><span class="mja-link-card__entity">MJ_BizApps_Common: Organizations</span></div>
                    </div>
                </div>
            </div>
            <div class="${surface.ClassName} mja-files-grid"${sAttr}>
                <div class="${itemCard.ClassName} mja-file-card"${styleAttr(itemCard.CssVars)}>
                    <div class="${rowProps.ClassName}">
                        <span class="mj-row-leading mja-file-card__icon" data-kind="attachment"><i class="fa-solid fa-file-pdf"></i></span>
                        <div class="mj-row-content mja-file-card__meta"><div class="mja-file-card__name">Renewal_Brief.pdf</div><div class="mja-file-card__sub"><span class="${warnBadge.ClassName} mja-file-badge" data-kind="attachment">Attachment</span></div></div>
                        <span class="mj-row-trailing">${iconSvg('check')}</span>
                    </div>
                </div>
            </div>
        </section>
    `;
}

async function main() {
    const mode = getArg('--mode', 'after');
    const outPath = resolve(
        ANGULAR_ROOT,
        getArg('--out', `playwright/screenshots/${mode}-overview-panels.png`),
    );
    mkdirSync(dirname(outPath), { recursive: true });

    const coreEntry = resolveFromWorkspace('@memberjunction/ui-primitives-core/core');
    const primitivesRoot = resolve(dirname(coreEntry), '..', '..');
    const faRoot = resolveFontAwesomeRoot();
    const core = require(coreEntry);

    const tokensCss = readFileSync(resolve(primitivesRoot, 'styles/tokens.css'), 'utf8');
    const primitivesCss = readFileSync(resolve(primitivesRoot, 'styles/primitives.css'), 'utf8');
    const identityCss = readFileSync(resolve(ANGULAR_ROOT, 'src/lib/components/identity-header/identity-header.css'), 'utf8');
    const contentCss = extractInlineStyles(resolve(ANGULAR_ROOT, 'src/lib/custom/panels/activity-content.panel.ts'));
    const linksCss = extractInlineStyles(resolve(ANGULAR_ROOT, 'src/lib/custom/panels/activity-links.panel.ts'));
    const filesCss = extractInlineStyles(resolve(ANGULAR_ROOT, 'src/lib/custom/panels/activity-files.panel.ts'));

    const bodyMarkup = mode === 'before' ? buildBeforeHtml() : buildAfterHtml(core);

    const html = `<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8" />
<meta name="viewport" content="width=device-width, initial-scale=1" />
<title>BizApps Common Panels — ${mode.toUpperCase()}</title>
<link rel="stylesheet" href="/fa/css/all.min.css" />
<style>
${tokensCss}
${primitivesCss}
:root {
  color-scheme: light;
  --mj-bg-page: #f8fafc;
  --mj-bg-surface: #ffffff;
  --mj-bg-surface-card: #ffffff;
  --mj-bg-surface-sunken: #f1f5f9;
  --mj-bg-surface-hover: #f8fafc;
  --mj-border-default: #e2e8f0;
  --mj-border-subtle: #e2e8f0;
  --mj-text-primary: #0f172a;
  --mj-text-secondary: #475569;
  --mj-text-muted: #64748b;
  --mj-text-inverse: #ffffff;
  --mj-text-link: #2563eb;
  --mj-brand-primary: #2563eb;
  --mj-brand-primary-hover: #1d4ed8;
  --mj-brand-accent: #7c3aed;
  --mj-brand-on-primary: #ffffff;
  --mj-status-success: #16a34a;
  --mj-status-success-bg: #dcfce7;
  --mj-status-success-text: #166534;
  --mj-status-success-border: #86efac;
  --mj-status-warning: #d97706;
  --mj-status-warning-bg: #fef3c7;
  --mj-status-warning-text: #92400e;
  --mj-status-warning-border: #fcd34d;
  --mj-status-info: #0284c7;
  --mj-status-info-bg: #e0f2fe;
  --mj-status-info-text: #075985;
  --mj-color-indigo-600: #4f46e5;
  --mj-color-violet-100: #ede9fe;
  --mj-color-violet-700: #6d28d9;
  --mj-space-1: 4px;
  --mj-space-2: 8px;
  --mj-space-3: 12px;
  --mj-space-4: 16px;
  --mj-text-xs: 12px;
  --mj-text-sm: 13px;
  --mj-text-lg: 18px;
  --mj-font-medium: 500;
  --mj-font-semibold: 600;
  --mj-font-bold: 700;
  --mj-radius-sm: 6px;
  --mj-radius-md: 8px;
  --mj-radius-lg: 14px;
  --mj-radius-xl: 16px;
  --mj-radius-full: 9999px;
  --mj-shadow-sm: 0 1px 2px rgba(15, 23, 42, 0.06);
  --mj-shadow-md: 0 4px 12px rgba(15, 23, 42, 0.08);
}
body {
  margin: 0;
  padding: 24px;
  background: var(--mj-bg-page);
  color: var(--mj-text-primary);
  font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif;
}
.canvas {
  max-width: 1080px;
  margin: 0 auto;
  display: flex;
  flex-direction: column;
  gap: 16px;
}
.panel-section {
  display: flex;
  flex-direction: column;
  gap: 8px;
}
.panel-label {
  font-size: 11px;
  font-weight: 700;
  text-transform: uppercase;
  letter-spacing: 0.06em;
  color: var(--mj-text-muted);
}
${identityCss}
${contentCss}
${linksCss}
${filesCss}
</style>
</head>
<body>
  <main class="canvas" data-testid="overview-panels-${mode}">
    ${bodyMarkup}
  </main>
</body>
</html>`;

    const server = createServer((req, res) => {
        const urlPath = (req.url || '/').split('?')[0];
        if (urlPath === '/') {
            res.writeHead(200, { 'Content-Type': 'text/html; charset=utf-8' });
            res.end(html);
            return;
        }
        if (urlPath.startsWith('/fa/')) {
            const rel = urlPath.slice('/fa/'.length);
            const target = resolve(faRoot, rel);
            if (!target.startsWith(faRoot) || !existsSync(target)) {
                res.writeHead(404);
                res.end('Not found');
                return;
            }
            const ext = extname(target).toLowerCase();
            res.writeHead(200, { 'Content-Type': MIME_TYPES[ext] || 'application/octet-stream' });
            res.end(readFileSync(target));
            return;
        }
        res.writeHead(404);
        res.end('Not found');
    });

    await new Promise((resolveListen) => server.listen(0, '127.0.0.1', resolveListen));
    const address = server.address();
    const port = typeof address === 'object' && address ? address.port : 0;

    const playwrightPath = resolveFromWorkspace('playwright');
    const pw = require(playwrightPath);
    const browser = await pw.chromium.launch({ headless: true });
    const pageErrors = [];
    const consoleErrors = [];

    try {
        const page = await browser.newPage({ viewport: { width: 1200, height: 1100 } });
        page.on('pageerror', (err) => pageErrors.push(err.message));
        page.on('console', (msg) => {
            if (msg.type() === 'error') {
                consoleErrors.push(msg.text());
            }
        });

        await page.goto(`http://127.0.0.1:${port}/`, { waitUntil: 'networkidle' });
        await page.waitForSelector(`[data-testid="overview-panels-${mode}"]`);

        const brokenImages = await page.evaluate(() =>
            Array.from(document.querySelectorAll('img')).filter((img) => !img.complete || img.naturalWidth === 0).length,
        );

        await page.screenshot({ path: outPath, fullPage: true });
        const stat = statSync(outPath);
        if (pageErrors.length > 0 || consoleErrors.length > 0 || brokenImages > 0 || stat.size <= 0) {
            throw new Error(JSON.stringify({ mode, pageErrors, consoleErrors, brokenImages, size: stat.size }));
        }

        console.log(JSON.stringify({
            passed: true,
            mode,
            pageErrors: pageErrors.length,
            consoleErrors: consoleErrors.length,
            brokenImages,
            screenshotBytes: stat.size,
            outPath: outPath.slice(REPO_ROOT.length + 1),
        }));
    } finally {
        await browser.close();
        server.close();
    }
}

main().catch((err) => {
    console.error(err);
    process.exit(1);
});
