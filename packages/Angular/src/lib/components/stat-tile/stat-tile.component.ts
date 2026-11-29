import { ChangeDetectionStrategy, Component, EventEmitter, Input, Output, ViewEncapsulation } from '@angular/core';
import { MJStatTileComponent, MJStatTileFooterDirective } from '@memberjunction/ui-primitives-core/angular';
import type { MetricTrend, PrimitiveTone, StatTileSize } from '@memberjunction/ui-primitives-core/core';

/**
 * How a tile's number should read. `none` is the ordinary case; `warn` and `error` colour the value
 * only, never the whole tile — a wall of coloured boxes stops meaning anything.
 */
export type StatTileTone = 'none' | 'warn' | 'error';

const FA_ICON_TO_PRIMITIVE_ICON: Readonly<Record<string, string>> = {
    'fa-user': 'user',
    'fa-check': 'check',
    'fa-clipboard-check': 'check',
    'fa-chart-line': 'chart-line',
    'fa-info': 'info',
    'fa-circle-info': 'info',
    'fa-triangle-exclamation': 'alert-triangle',
    'fa-exclamation-triangle': 'alert-triangle',
    'fa-arrow-up': 'arrow-up',
    'fa-arrow-down': 'arrow-down',
    'fa-minus': 'minus',
};

const STAT_TILE_TONE_MAP: Readonly<Record<StatTileTone, PrimitiveTone>> = {
    none: 'neutral',
    warn: 'warning',
    error: 'error',
};

/**
 * Maps a `bizapps-stat-tile` tone onto the semantic MJ UI Primitives tone axis.
 */
export function MapStatTileTone(tone: StatTileTone): PrimitiveTone {
    return STAT_TILE_TONE_MAP[tone] ?? 'neutral';
}

/**
 * Resolves an optional Font Awesome class string or primitive icon slug into a built-in
 * `mj-icon` slug when an exact vector mapping exists, or `null` when Font Awesome rendering
 * should be preserved.
 */
export function ResolveStatTilePrimitiveIcon(icon: string | null | undefined): string | null {
    const trimmed = icon?.trim() ?? '';
    if (!trimmed) {
        return null;
    }
    const tokens = trimmed.split(/\s+/);
    const hasFaToken = tokens.some((token) => token.startsWith('fa-'));
    if (!hasFaToken) {
        return trimmed;
    }
    for (const token of tokens) {
        if (Object.prototype.hasOwnProperty.call(FA_ICON_TO_PRIMITIVE_ICON, token)) {
            return FA_ICON_TO_PRIMITIVE_ICON[token] ?? null;
        }
    }
    return null;
}

/**
 * `bizapps-stat-tile` — one headline count, and optionally where clicking it goes.
 *
 * THE SHARED BIZAPPS DASHBOARD TILE. Composes `@memberjunction/ui-primitives-core/angular`'s
 * `<mj-stat-tile>` (and its internal `<mj-metric>`, `<mj-badge>`, and `<mj-icon>` primitives)
 * while preserving 100% backward compatibility with all existing BizApps inputs, outputs, and
 * behavioural guarantees.
 *
 * ## Two rules that are behaviour, not styling
 *
 * **A NULL VALUE RENDERS AN EM DASH, NEVER A ZERO.** A dashboard count comes from a query that can
 * fail, and "0" is a specific, reassuring claim — "nothing to do here". Rendering an unknown as zero
 * tells a finance user their queue is empty when it is actually unreadable, which is the one failure
 * mode a work-queue dashboard must not have. Pass `null` for "we could not read this" and the tile
 * says so.
 *
 * **A TILE THAT DOES NOTHING MUST NOT LOOK CLICKABLE.** One flag — {@link IsClickable} — drives the
 * cursor, the `role`, the `tabindex` and the keyboard handlers together, so they cannot drift apart.
 * It defaults to "is anything listening to `Clicked`", which is right for a row where every tile
 * navigates; a row with a mix of live and inert tiles must pass {@link Clickable} explicitly, because
 * a template binding counts as listening whatever its handler decides to do. See that input.
 *
 * ## Projected content
 *
 * Anything placed between the tags renders inside the tile footer slot under the detail line. It is
 * for the rare tile that needs more than label/value/detail — a sparkline, a second smaller count —
 * without growing the input list for every tile that does not. Most tiles project nothing.
 *
 * ## Example
 *
 * ```html
 * <bizapps-stat-tile
 *   Label="Awaiting executed document"
 *   Icon="fa-solid fa-file-circle-question"
 *   [Value]="AwaitingCount"
 *   Detail="3 already in force"
 *   Tone="error"
 *   (Clicked)="GoToAwaiting()" />
 * ```
 */
@Component({
    selector: 'bizapps-stat-tile',
    standalone: true,
    imports: [MJStatTileComponent, MJStatTileFooterDirective],
    encapsulation: ViewEncapsulation.None,
    changeDetection: ChangeDetectionStrategy.OnPush,
    template: `
        <mj-stat-tile
            [class.bizapps-stat]="true"
            [class.bizapps-stat--warn]="Tone === 'warn'"
            [class.bizapps-stat--error]="Tone === 'error'"
            [class.bizapps-stat--clickable]="IsClickable"
            Level="base"
            Elevation="none"
            [Size]="Size"
            [Label]="Label"
            [Value]="DisplayValue"
            [FormattedDelta]="FormattedDelta"
            [Trend]="Trend"
            [Unit]="Unit"
            [Tone]="PrimitiveTone"
            [IconName]="PrimitiveIconName"
            [BadgeText]="BadgeText"
            [BadgeTone]="BadgeTone ?? PrimitiveTone"
            [Interactive]="IsClickable"
            (AfterActivate)="OnPrimitiveActivate()"
            (keydown.space)="OnSpaceKeydown($event)">
            @if (HasFallbackFaIcon) {
                <span mjStatTileFooter class="bizapps-stat__fa-icon" aria-hidden="true">
                    <i [class]="Icon"></i>
                </span>
            }
            @if (Detail) {
                <span mjStatTileFooter class="bizapps-stat__detail">{{ Detail }}</span>
            }
            <div mjStatTileFooter class="bizapps-stat__projected">
                <ng-content />
            </div>
        </mj-stat-tile>
    `,
    styles: [
        `
            /* The grid item in a bizapps-stat-row is this host, which stretches to the row height
               and passes that stretch down to <mj-stat-tile>. */
            bizapps-stat-tile {
                display: flex;
            }
            .bizapps-stat.mj-stat-tile {
                display: flex;
                flex: 1;
                flex-direction: column;
                gap: var(--mj-space-1);
                min-width: 0;
                padding: var(--mj-space-4);
                background: var(--mj-bg-surface);
                border: 1px solid var(--mj-border-default);
                border-radius: var(--mj-radius-md);
                box-shadow: var(--mj-shadow-none);
                color: var(--mj-text-primary);
            }
            .bizapps-stat.mj-stat-tile .mj-stat-tile-header {
                justify-content: flex-start;
                gap: var(--mj-space-2);
            }
            .bizapps-stat.mj-stat-tile .mj-stat-tile-icon {
                color: var(--mj-text-muted);
            }
            .bizapps-stat.mj-stat-tile .mj-metric-label {
                font-size: var(--mj-text-xs);
                font-weight: var(--mj-font-semibold);
                letter-spacing: 0.04em;
                text-transform: uppercase;
                color: var(--mj-text-muted);
            }
            .bizapps-stat.mj-stat-tile .mj-metric-value {
                font-size: var(--mj-text-2xl);
                font-weight: var(--mj-font-bold);
                font-variant-numeric: tabular-nums;
                letter-spacing: -0.02em;
                line-height: 1.15;
                color: var(--mj-text-primary);
            }
            .bizapps-stat__fa-icon {
                order: -1;
                display: inline-flex;
                align-items: center;
                color: var(--mj-text-muted);
                font-size: var(--mj-text-sm);
            }
            .bizapps-stat__detail {
                font-size: var(--mj-text-xs);
                color: var(--mj-text-muted);
            }
            .bizapps-stat__projected:empty {
                display: none;
            }

            /* Tone colours the NUMBER, not the tile. */
            .bizapps-stat--warn.mj-stat-tile .mj-metric-value {
                color: var(--mj-status-warning-text);
            }
            .bizapps-stat--error.mj-stat-tile .mj-metric-value {
                color: var(--mj-status-error-text);
            }

            .bizapps-stat--clickable.mj-stat-tile {
                cursor: pointer;
            }
            .bizapps-stat--clickable.mj-stat-tile:hover {
                background: var(--mj-bg-surface);
                border-color: var(--mj-brand-primary);
            }
            .bizapps-stat--clickable.mj-stat-tile:focus-visible {
                outline: 2px solid var(--mj-border-focus, var(--mj-brand-primary));
                outline-offset: 2px;
                box-shadow: var(--mj-shadow-none);
            }
        `,
    ],
})
export class StatTileComponent {
    /**
     * What the number is. Part of the accessible name, which a clickable tile takes from its
     * visible content — label, value and detail — rather than an `aria-label` that would hide
     * the count from a screen reader.
     */
    @Input() Label = '';

    /** Font Awesome class or primitive icon slug for the small icon beside the label. Optional. */
    @Input() Icon: string | null = null;

    /**
     * The number, or `null`/`undefined` for "could not be read".
     *
     * `undefined` is accepted because that is the shape a missing property arrives as, and this
     * package sets `strictTemplates` — without it, `[Value]="counts.awaiting"` on an optional
     * property does not compile.
     *
     * A string is accepted so a caller can pass an already-formatted value (`'1,204'`); the tile
     * never formats, because formatting rules belong to the app that owns the number.
     */
    @Input() Value: number | string | null | undefined = null;

    /** One line under the number — the footnote that qualifies it. Optional. */
    @Input() Detail: string | null = null;

    /** Colours the value when the number is one somebody has to act on. */
    @Input() Tone: StatTileTone = 'none';

    /** Optional formatted delta string passed through to `<mj-stat-tile>`. */
    @Input() FormattedDelta: string | null = null;

    /** Optional directional trend passed through to `<mj-stat-tile>`. */
    @Input() Trend: MetricTrend = 'flat';

    /** Optional unit suffix passed through to `<mj-stat-tile>`. */
    @Input() Unit: string | null = null;

    /** Optional badge label rendered in the `<mj-stat-tile>` header. */
    @Input() BadgeText: string | null = null;

    /** Optional semantic tone override for the `<mj-stat-tile>` badge. */
    @Input() BadgeTone: PrimitiveTone | null = null;

    /** Optional size step passed through to `<mj-stat-tile>`. */
    @Input() Size: StatTileSize = 'md';

    /** Emitted on click, Enter or Space. */
    @Output() Clicked = new EventEmitter<void>();

    /**
     * Force interactivity on or off. Leave unset to infer it from whether anything is listening.
     *
     * Pass `false` for a tile that is deliberately inert, and keep binding `(Clicked)` normally.
     */
    @Input() Clickable: boolean | null = null;

    /** `null` becomes an em dash. See the class comment — this is the rule, not a formatting choice. */
    public get DisplayValue(): string {
        return this.Value === null || this.Value === undefined ? '—' : String(this.Value);
    }

    /** Semantic MJ UI Primitives tone mapped from {@link Tone}. */
    public get PrimitiveTone(): PrimitiveTone {
        return MapStatTileTone(this.Tone);
    }

    /** Primitive icon slug passed to `<mj-stat-tile>` when {@link Icon} maps to an MJ icon. */
    public get PrimitiveIconName(): string | null {
        return ResolveStatTilePrimitiveIcon(this.Icon);
    }

    /** True when {@link Icon} is a Font Awesome class without a mapped built-in MJ icon slug. */
    public get HasFallbackFaIcon(): boolean {
        return Boolean(this.Icon && this.Icon.trim().length > 0 && this.PrimitiveIconName === null);
    }

    /**
     * One flag drives cursor, role, tabindex and the keyboard handlers, so they cannot disagree.
     *
     * An explicit {@link Clickable} always wins; otherwise fall back to whether anything is
     * listening, which is right for the common case of a row where every tile navigates.
     */
    public get IsClickable(): boolean {
        return this.Clickable ?? this.Clicked.observed;
    }

    /**
     * Prevents default page scroll on Space keydown before `<mj-stat-tile>` activates on keyup.
     */
    public OnSpaceKeydown(event: Event): void {
        if (!this.IsClickable) {
            return;
        }
        event.preventDefault();
    }

    /**
     * Relays activation from `<mj-stat-tile>`'s `AfterActivate` event while honoring {@link IsClickable}.
     */
    public OnPrimitiveActivate(): void {
        if (!this.IsClickable) {
            return;
        }
        this.Clicked.emit();
    }

    /**
     * @param event present for the Space binding — Space scrolls the page by default, and a tile that
     *              scrolls the dashboard instead of opening the list is a keyboard-only bug nobody
     *              reports.
     */
    public OnActivate(event?: Event): void {
        if (!this.IsClickable) return;
        event?.preventDefault();
        this.Clicked.emit();
    }
}
