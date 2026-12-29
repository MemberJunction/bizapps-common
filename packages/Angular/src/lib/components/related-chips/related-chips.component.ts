import {
    ChangeDetectionStrategy,
    ChangeDetectorRef,
    Component,
    EventEmitter,
    Input,
    type OnDestroy,
    Output,
    ViewEncapsulation,
    inject,
} from '@angular/core';
import { Metadata, RunView, type IMetadataProvider } from '@memberjunction/core';
import { BaseFormsModule, type FormNavigationEvent } from '@memberjunction/ng-base-forms';
import {
    MJBadgeComponent,
    MJBadgeIconDirective,
    MJIconComponent,
    MJSurfaceComponent,
} from '@memberjunction/ui-primitives-core/angular';
import {
    RelatedChipNavigation,
    ResolveRelatedChips,
    type BizAppsRelatedLink,
    type ResolvedRelatedChip,
} from './related-links';

/**
 * `bizapps-related-chips` — the row of links from a record to the records linked to it.
 * Composes `@memberjunction/ui-primitives-core/angular` (`<mj-surface>`, `<mj-badge>`,
 * `<mj-icon>`) while preserving `[mjRecordLink]` preview/navigation integration and the
 * `Navigate` output contract.
 *
 * ## What a caller supplies, and what this owns
 *
 * The caller passes {@link Links} — descriptors naming an entity and either the id it holds or a
 * filter that finds the record holding the id. Which links belong on which form is the caller's
 * decision, because only the form knows its own record.
 *
 * Everything after that is this component's: resolving the entity, reading the record's NAME, and —
 * the part worth having in one place — deciding when a chip must not be drawn at all. Those rules
 * and their reasoning live in `related-links.ts`, deliberately outside this class so they can be
 * tested without DI. In short: no chip for an entity this host does not have or this user cannot
 * read, no chip for a record that is not there, and never a raw id in place of a name.
 *
 * ## Navigation goes up, not out
 *
 * The component emits {@link Navigate} and never touches `NavigationService`. A host form wires it
 * to `FormComponent.OnFormNavigate($event)` — the same path every field link in these apps takes —
 * which keeps this usable from a `BaseFormPanel` hero and from a form component override alike, and
 * keeps the routing decision with the app that owns the surface.
 *
 * ## Example
 *
 * ```html
 * <bizapps-related-chips
 *     [Links]="RelatedLinks"
 *     [Provider]="FormComponent?.ProviderToUse ?? null"
 *     (Navigate)="FormComponent.OnFormNavigate($event)" />
 * ```
 */
@Component({
    selector: 'bizapps-related-chips',
    standalone: true,
    imports: [
        BaseFormsModule,
        MJSurfaceComponent,
        MJBadgeComponent,
        MJBadgeIconDirective,
        MJIconComponent,
    ],
    encapsulation: ViewEncapsulation.None,
    changeDetection: ChangeDetectionStrategy.OnPush,
    template: `
        @if (Chips.length > 0 && CanNavigate) {
            <mj-surface
                [class.bizapps-related]="true"
                Level="sunken"
                Padding="none"
                Radius="none"
                role="group"
                aria-label="Related records">
                @for (chip of Chips; track chip.Key) {
                    <button
                        type="button"
                        class="bizapps-related__chip"
                        mjRecordLink
                        [EntityName]="chip.EntityName"
                        [RecordID]="chip.RecordID"
                        [DisplayName]="chip.Name || chip.Label"
                        [Provider]="Provider"
                        [HandleClick]="false"
                        (Navigate)="Navigate.emit($event)"
                        [attr.aria-label]="chip.AriaLabel"
                        (click)="Open(chip, $event)">
                        <mj-badge
                            [class.bizapps-related__badge]="true"
                            Tone="neutral"
                            Variant="outline"
                            Size="sm"
                            [Pill]="true">
                            @if (chip.Icon) {
                                @if (IsFaIcon(chip.Icon)) {
                                    <i mjBadgeIcon [class]="chip.Icon" aria-hidden="true"></i>
                                } @else {
                                    <mj-icon mjBadgeIcon [Name]="chip.Icon" Size="xs" [Decorative]="true" />
                                }
                            }
                            <span class="bizapps-related__label">{{ chip.Label }}</span>
                            <span class="bizapps-related__name">{{ chip.Name || 'Open' }}</span>
                        </mj-badge>
                    </button>
                }
            </mj-surface>
        }
    `,
    styles: [
        `
            .bizapps-related.mj-surface {
                display: flex;
                flex-direction: row;
                flex-wrap: wrap;
                align-items: center;
                gap: var(--mj-space-2);
                padding: 0;
                background: transparent;
                border: none;
                box-shadow: var(--mj-shadow-none);
            }
            .bizapps-related__chip {
                display: inline-flex;
                align-items: center;
                max-width: 100%;
                margin: 0;
                padding: 0;
                font-family: inherit;
                background: transparent;
                border: none;
                cursor: pointer;
            }
            .bizapps-related__badge.mj-badge {
                display: inline-flex;
                align-items: center;
                gap: var(--mj-space-1-5);
                max-width: 100%;
                padding: var(--mj-space-1) var(--mj-space-3);
                font-family: inherit;
                font-size: var(--mj-text-xs);
                font-weight: var(--mj-font-semibold);
                line-height: 1.5;
                background: var(--mj-bg-surface-card);
                border: 1px solid var(--mj-border-default);
                border-radius: var(--mj-radius-full);
                transition: var(--mj-transition-colors);
            }
            .bizapps-related__chip:hover .bizapps-related__badge.mj-badge {
                background: var(--mj-bg-surface-hover);
                border-color: var(--mj-brand-primary);
            }
            .bizapps-related__chip:focus-visible {
                outline: none;
            }
            .bizapps-related__chip:focus-visible .bizapps-related__badge.mj-badge {
                outline: var(--mj-ring-width) solid var(--mj-focus-ring-color);
                outline-offset: var(--mj-ring-offset);
            }
            /* The relationship is the quiet half; the record's NAME is what the reader is looking
               for, so it carries the link colour and the underline on hover. */
            .bizapps-related__label {
                color: var(--mj-text-secondary);
                white-space: nowrap;
            }
            .bizapps-related__name {
                overflow: hidden;
                color: var(--mj-text-link);
                text-overflow: ellipsis;
                white-space: nowrap;
            }
            .bizapps-related__chip:hover .bizapps-related__name {
                color: var(--mj-text-link-hover);
                text-decoration: underline;
            }
        `,
    ],
})
export class RelatedChipsComponent implements OnDestroy {
    private readonly cdr = inject(ChangeDetectorRef);

    /** Chips that resolved. A link that resolved to nothing is absent here, never a blank chip. */
    public Chips: ResolvedRelatedChip[] = [];

    private links: BizAppsRelatedLink[] = [];

    private provider: IMetadataProvider | null = null;

    /**
     * Guards against a slower read for a PREVIOUS set of links landing after the caller moved on —
     * a form navigating between records is the ordinary way that happens. Every resolve captures the
     * generation it started in and discards itself if it no longer matches.
     */
    private generation = 0;

    /**
     * The OTHER way a resolve becomes irrelevant, and the one the generation cannot see: the view it
     * would publish into is gone. `detectChanges()` has no destroyed-view guard of its own, so a read
     * still in flight when the user closes the tab would run change detection over a torn-down
     * `LView`.
     */
    private destroyed = false;

    /**
     * The relationships to offer, in the order they should read.
     */
    @Input()
    public set Links(value: BizAppsRelatedLink[] | null | undefined) {
        this.links = value ?? [];
        this.scheduleResolve();
    }
    public get Links(): BizAppsRelatedLink[] {
        return this.links;
    }

    /**
     * Metadata provider to read through. Falls back to the ambient one when not supplied.
     */
    @Input()
    public set Provider(value: IMetadataProvider | null | undefined) {
        this.provider = value ?? null;
        this.scheduleResolve();
    }
    public get Provider(): IMetadataProvider | null {
        return this.provider;
    }

    /**
     * Emitted when a chip is clicked, with `OpenInNewTab` set for ctrl/cmd-click.
     */
    @Output() public Navigate = new EventEmitter<FormNavigationEvent>();

    /**
     * True when a host has bound `(Navigate)`. When unbound, chips are not rendered as buttons
     * that do nothing on click (#318).
     */
    public get CanNavigate(): boolean {
        return this.Navigate.observed;
    }

    /** The provider actually used — the one passed in, or the ambient one. */
    public get ProviderToUse(): IMetadataProvider {
        return this.provider ?? Metadata.Provider;
    }

    /** True when the chip icon string specifies Font Awesome classes rather than an `<mj-icon>` slug. */
    public IsFaIcon(icon: string | null | undefined): boolean {
        const trimmed = icon?.trim() ?? '';
        if (!trimmed) {
            return false;
        }
        return trimmed.split(/\s+/).some((token) => token.startsWith('fa-'));
    }

    public Open(chip: ResolvedRelatedChip, event: MouseEvent): void {
        if (!this.CanNavigate) {
            return;
        }
        event.preventDefault();
        this.Navigate.emit(RelatedChipNavigation(chip, event));
    }

    public ngOnDestroy(): void {
        this.destroyed = true;
    }

    private scheduleResolve(): void {
        const generation = ++this.generation;
        this.Chips = [];
        void Promise.resolve().then(() => {
            if (this.generation !== generation || this.destroyed) {
                return;
            }
            return this.resolve(generation);
        });
    }

    private async resolve(generation: number): Promise<void> {
        const links = this.links;
        if (links.length === 0) {
            return;
        }

        const provider = this.ProviderToUse;
        const entities = provider?.Entities ?? [];
        const runView = RunView.FromMetadataProvider(provider);

        const resolved = await ResolveRelatedChips(links, entities, (paramsList) =>
            runView.RunViews(paramsList.map((params) => ({ ...params, ResultType: 'simple' as const }))),
        );

        if (this.generation !== generation || this.destroyed) {
            return;
        }

        this.Chips = resolved;
        this.cdr.detectChanges();
    }
}
