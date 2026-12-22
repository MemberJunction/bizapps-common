import { ChangeDetectionStrategy, Component, Input, ViewEncapsulation } from '@angular/core';
import {
    MJBadgeComponent,
    MJBadgeIconDirective,
    MJIconComponent,
    MJSurfaceComponent,
} from '@memberjunction/ui-primitives-core/angular';

/**
 * `bizapps-stat-row` — the row a set of {@link StatTileComponent}s sits in, plus the one place their
 * failures are reported. Composes `@memberjunction/ui-primitives-core/angular` (`<mj-surface>`,
 * `<mj-badge>`, `<mj-icon>`) while preserving the responsive stat-tile grid and muted partial-data
 * error line.
 *
 * WHY THE ERROR LINE LIVES HERE RATHER THAN ON EACH TILE. Dashboard tiles are counted concurrently
 * and fail independently, so the honest report is per-row, not per-tile: each failed tile already
 * says "—" in place of its number, and the row says once, underneath, how many numbers are unknown.
 * Putting the sentence on every tile would repeat it four times and crowd out the numbers; putting
 * it nowhere leaves an em dash the reader has to interpret alone.
 *
 * The caller composes the sentence, because only the caller knows what failed. Pass `null` when
 * everything read.
 *
 * ```html
 * <bizapps-stat-row [Error]="CountError">
 *   <bizapps-stat-tile ... />
 *   <bizapps-stat-tile ... />
 * </bizapps-stat-row>
 * ```
 */
@Component({
    selector: 'bizapps-stat-row',
    standalone: true,
    imports: [MJSurfaceComponent, MJBadgeComponent, MJBadgeIconDirective, MJIconComponent],
    encapsulation: ViewEncapsulation.None,
    changeDetection: ChangeDetectionStrategy.OnPush,
    template: `
        <mj-surface
            [class.bizapps-stat-row-surface]="true"
            Level="sunken"
            Padding="none"
            Radius="none">
            <div class="bizapps-stat-row">
                <ng-content />
            </div>
            @if (Error) {
                <div class="bizapps-stat-row__error" role="status">
                    <mj-badge Tone="warning" Variant="subtle" Size="xs" [Pill]="true">
                        <mj-icon mjBadgeIcon Name="alert-triangle" Size="xs" Tone="warning" [Decorative]="true" />
                        <span>Partial data</span>
                    </mj-badge>
                    <span class="bizapps-stat-row__error-text">{{ Error }}</span>
                </div>
            }
        </mj-surface>
    `,
    styles: [
        `
            .bizapps-stat-row-surface.mj-surface {
                display: flex;
                flex-direction: column;
                gap: var(--mj-space-2);
                padding: 0;
                background: transparent;
                border: none;
                box-shadow: var(--mj-shadow-none);
            }
            .bizapps-stat-row {
                display: grid;
                grid-template-columns: repeat(auto-fit, minmax(min(190px, 100%), 1fr));
                gap: var(--mj-space-4);
            }
            .bizapps-stat-row__error {
                display: flex;
                align-items: center;
                flex-wrap: wrap;
                gap: var(--mj-space-2);
                margin: 0;
                font-size: var(--mj-text-xs);
                color: var(--mj-text-muted);
            }
            .bizapps-stat-row__error-text {
                color: var(--mj-text-muted);
            }
        `,
    ],
})
export class StatRowComponent {
    /**
     * One sentence describing what could not be read, or `null`.
     *
     * Rendered muted rather than in error red on purpose: the tiles are still usable and the ones
     * that read are still true. A red banner over a working dashboard reads as "this page is broken".
     */
    @Input() Error: string | null = null;
}
