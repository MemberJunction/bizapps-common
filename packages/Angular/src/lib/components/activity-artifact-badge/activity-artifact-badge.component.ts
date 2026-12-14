import { ChangeDetectionStrategy, Component, EventEmitter, Input, Output } from '@angular/core';
import { CommonModule } from '@angular/common';
import {
    MJBadgeComponent,
    MJBadgeIconDirective,
    MJIconComponent,
    MJSurfaceComponent,
} from '@memberjunction/ui-primitives-core/angular';
import type { ActivityArtifactBadgeState } from '../../data/activity-artifact';

/**
 * Compact linked MJ Doc (`MJ: Artifacts`) badge rendered on Activity timeline cards,
 * detail drawers, and form panels when `Activity.ArtifactID` is non-null.
 * Composes `@memberjunction/ui-primitives-core/angular` (`<mj-surface>`, `<mj-badge>`,
 * `<mj-icon>`) while preserving all existing inputs, outputs, and semantic `--mj-*` tokens.
 *
 * - Resolved state: displays the hydrated Artifact name + optional type label and opens via click.
 * - Unavailable state: degrades gracefully when the Artifact is restricted or deleted (zero console errors).
 * - Uses semantic `--mj-*` CSS custom properties exclusively.
 */
@Component({
    selector: 'bizapps-activity-artifact-badge',
    standalone: true,
    imports: [
        CommonModule,
        MJSurfaceComponent,
        MJBadgeComponent,
        MJBadgeIconDirective,
        MJIconComponent,
    ],
    changeDetection: ChangeDetectionStrategy.OnPush,
    template: `
        @if (Badge.Status === 'resolved') {
            <mj-surface [class.mja-doc-badge-wrap]="true" Level="sunken" Padding="none" Radius="none">
                <button
                    type="button"
                    class="mja-doc-badge-trigger"
                    [title]="'Open linked MJ Doc: ' + Badge.Name"
                    (click)="OnOpen($event)">
                    <mj-badge
                        [class.mja-doc-badge]="true"
                        [class.mja-doc-badge--resolved]="true"
                        Tone="info"
                        Variant="subtle"
                        Size="xs"
                        [Pill]="true">
                        <i mjBadgeIcon class="fa-solid fa-file-lines" aria-hidden="true"></i>
                        <span class="mja-doc-badge__label">{{ Badge.Name }}</span>
                        @if (Badge.TypeLabel) {
                            <span class="mja-doc-badge__type">{{ Badge.TypeLabel }}</span>
                        }
                        <i class="fa-solid fa-arrow-up-right-from-square mja-doc-badge__ext" aria-hidden="true"></i>
                    </mj-badge>
                </button>
                @if (AllowUnlink) {
                    <button
                        type="button"
                        class="mja-doc-badge__unlink"
                        title="Unlink MJ Doc (keeps activity notes)"
                        aria-label="Unlink MJ Doc"
                        (click)="OnUnlink($event)">
                        <i class="fa-solid fa-link-slash" aria-hidden="true"></i>
                    </button>
                }
            </mj-surface>
        } @else if (Badge.Status === 'unavailable') {
            <mj-surface [class.mja-doc-badge-wrap]="true" Level="sunken" Padding="none" Radius="none">
                <mj-badge
                    [class.mja-doc-badge]="true"
                    [class.mja-doc-badge--unavailable]="true"
                    Tone="warning"
                    Variant="subtle"
                    Size="xs"
                    [Pill]="true"
                    title="Linked MJ Doc is unavailable or you lack permission to view it">
                    <mj-icon mjBadgeIcon Name="alert-triangle" Size="xs" Tone="warning" [Decorative]="true" />
                    <span class="mja-doc-badge__label">{{ Badge.FallbackLabel }}</span>
                </mj-badge>
                @if (AllowUnlink) {
                    <button
                        type="button"
                        class="mja-doc-badge__unlink"
                        title="Unlink unavailable MJ Doc"
                        aria-label="Unlink MJ Doc"
                        (click)="OnUnlink($event)">
                        <i class="fa-solid fa-link-slash" aria-hidden="true"></i>
                    </button>
                }
            </mj-surface>
        }
    `,
    styles: [`
        :host {
            display: inline-flex;
            align-items: center;
            max-width: 100%;
            min-width: 0;
        }

        .mja-doc-badge-wrap.mj-surface {
            display: inline-flex;
            flex-direction: row;
            align-items: center;
            gap: var(--mj-space-1);
            max-width: 100%;
            min-width: 0;
            padding: 0;
            border: none;
            background: transparent;
            box-shadow: var(--mj-shadow-none);
        }

        .mja-doc-badge-trigger {
            display: inline-flex;
            align-items: center;
            max-width: 100%;
            min-width: 0;
            padding: 0;
            margin: 0;
            border: none;
            background: transparent;
            font: inherit;
            cursor: pointer;
        }

        .mja-doc-badge.mj-badge {
            display: inline-flex;
            align-items: center;
            gap: var(--mj-space-1-5);
            padding: var(--mj-space-0-5) var(--mj-space-2);
            border-radius: var(--mj-radius-full);
            font-size: var(--mj-text-xs);
            font-weight: var(--mj-font-semibold);
            line-height: 1.3;
            max-width: min(280px, 100%);
            min-width: 0;
            border: 1px solid var(--mj-border-default);
            transition: var(--mj-transition-colors);
        }

        .mja-doc-badge--resolved.mj-badge {
            background: var(--mj-status-info-bg);
            color: var(--mj-status-info-text);
            border-color: var(--mj-status-info-border, var(--mj-border-default));
            cursor: pointer;
        }

        .mja-doc-badge-trigger:hover .mja-doc-badge--resolved.mj-badge {
            background: color-mix(in srgb, var(--mj-brand-primary) 16%, var(--mj-bg-surface));
            border-color: var(--mj-brand-primary);
            color: var(--mj-brand-primary);
        }

        .mja-doc-badge-trigger:focus-visible {
            outline: none;
        }

        .mja-doc-badge-trigger:focus-visible .mja-doc-badge--resolved.mj-badge {
            outline: 2px solid var(--mj-border-focus, var(--mj-brand-primary));
            outline-offset: 2px;
        }

        .mja-doc-badge--unavailable.mj-badge {
            background: var(--mj-status-warning-bg);
            color: var(--mj-status-warning-text);
            border-color: var(--mj-status-warning-border, var(--mj-border-default));
            cursor: default;
        }

        .mja-doc-badge__label {
            overflow: hidden;
            text-overflow: ellipsis;
            white-space: nowrap;
        }

        .mja-doc-badge__type {
            padding: 1px var(--mj-space-1);
            border-radius: var(--mj-radius-sm);
            background: var(--mj-bg-surface);
            color: var(--mj-text-secondary);
            font-size: var(--mj-text-xs);
            font-weight: var(--mj-font-medium);
            flex-shrink: 0;
        }

        .mja-doc-badge__ext {
            font-size: var(--mj-text-xs);
            opacity: 0.75;
            flex-shrink: 0;
        }

        .mja-doc-badge__unlink {
            display: inline-flex;
            align-items: center;
            justify-content: center;
            width: 22px;
            height: 22px;
            border-radius: var(--mj-radius-full);
            border: 1px solid var(--mj-border-default);
            background: var(--mj-bg-surface);
            color: var(--mj-text-muted);
            font-size: var(--mj-text-xs);
            cursor: pointer;
            padding: 0;
            transition: var(--mj-transition-colors);
        }

        .mja-doc-badge__unlink:hover {
            color: var(--mj-status-error);
            border-color: var(--mj-status-error);
            background: var(--mj-status-error-bg);
        }
    `],
})
export class ActivityArtifactBadgeComponent {
    private _badge: ActivityArtifactBadgeState = { Status: 'none' };

    @Input()
    public get Badge(): ActivityArtifactBadgeState {
        return this._badge;
    }
    public set Badge(value: ActivityArtifactBadgeState | null | undefined) {
        this._badge = value ?? { Status: 'none' };
    }

    @Input() public AllowUnlink = false;

    @Output() public readonly OpenDoc = new EventEmitter<{ ArtifactID: string; Name: string }>();
    @Output() public readonly UnlinkDoc = new EventEmitter<string>();

    public OnOpen(event: MouseEvent): void {
        event.stopPropagation();
        if (this._badge.Status === 'resolved') {
            this.OpenDoc.emit({ ArtifactID: this._badge.ArtifactID, Name: this._badge.Name });
        }
    }

    public OnUnlink(event: MouseEvent): void {
        event.stopPropagation();
        if (this._badge.Status !== 'none') {
            this.UnlinkDoc.emit(this._badge.ArtifactID);
        }
    }
}
