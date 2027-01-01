import { Component, ChangeDetectionStrategy, ChangeDetectorRef, Input, OnChanges, OnInit, Optional, SimpleChanges } from '@angular/core';
import { CommonModule } from '@angular/common';
import { CompositeKey, IMetadataProvider, LogError, Metadata, UserInfo } from '@memberjunction/core';
import { IsValidUUID, RegisterClassEx } from '@memberjunction/global';
import { BaseFormPanel, BaseFormsModule } from '@memberjunction/ng-base-forms';
import {
    MJBadgeComponent,
    MJCardComponent,
    MJIconComponent,
    MJRowComponent,
    MJRowContentDirective,
    MJRowLeadingDirective,
    MJRowTrailingDirective,
    MJSurfaceComponent,
} from '@memberjunction/ui-primitives-core/angular';
import type { PrimitiveTone } from '@memberjunction/ui-primitives-core/core';
import type { mjBizAppsCommonActivityEntity } from '@mj-biz-apps/common-entities';
import { DisplayEntityName, LoadActivityContext, type ActivityParticipant } from '../../data/activity-participants';
import { MJButtonDirective } from '@memberjunction/ng-ui-components';

/**
 * Activity Links & Participants Panel.
 *
 * Renders structured participant and regarding entity cards with
 * role badges and clickable deep links to associated records.
 */
@RegisterClassEx(BaseFormPanel, {
    key: 'form-panel:Activities:links',
    metadata: {
        entity: 'MJ_BizApps_Common: Activities',
        slot: 'after-fields',
        sortKey: 80,
        contributionKey: 'links',
        sectionKey: 'activityParticipants',
        relatedEntity: 'MJ_BizApps_Common: Activity Links',
        relatedJoinField: 'ActivityID',
    },
})
@Component({
    selector: 'bizapps-activity-links-panel',
    standalone: true,
    imports: [
        MJButtonDirective,
        CommonModule,
        BaseFormsModule,
        MJSurfaceComponent,
        MJCardComponent,
        MJRowComponent,
        MJRowLeadingDirective,
        MJRowContentDirective,
        MJRowTrailingDirective,
        MJBadgeComponent,
        MJIconComponent,
    ],
    changeDetection: ChangeDetectionStrategy.OnPush,
    template: `
        <mj-collapsible-panel
            SectionKey="activityParticipants"
            SectionName="Participants"
            Icon="fa-solid fa-users"
            [Form]="FormComponent"
            [FormContext]="FormContext"
            [DefaultExpanded]="true">
            <mj-surface Level="bare" [Frameless]="true" Padding="none">
                @if (!Record || !Record.IsSaved) {
                    <mj-row Density="sm" Tone="neutral">
                        <span mjRowLeading aria-hidden="true">
                            <mj-icon Name="info" Size="sm" Tone="neutral" [Decorative]="true" />
                        </span>
                        <span mjRowContent class="mja-empty-sub">Save the activity to link people, organizations, or deals.</span>
                    </mj-row>
                } @else if (IsLoading) {
                    <mj-row Density="sm" Tone="neutral">
                        <span mjRowLeading aria-hidden="true">
                            <mj-icon Name="activity" Size="sm" Tone="neutral" [Decorative]="true" />
                        </span>
                        <span mjRowContent class="mja-loading-strip">Loading participants...</span>
                    </mj-row>
                } @else if (LoadError) {
                    <mj-row Density="sm" Tone="error">
                        <span mjRowLeading aria-hidden="true">
                            <mj-icon Name="alert-triangle" Size="sm" Tone="error" [Decorative]="true" />
                        </span>
                        <span mjRowContent class="mja-error" role="alert">Couldn't load participants. {{ LoadError }}</span>
                        <button mjRowTrailing mjButton variant="outline" size="sm" type="button" (click)="loadLinks()">Retry</button>
                    </mj-row>
                } @else if (Links.length === 0) {
                    <mj-row Density="sm" Tone="neutral">
                        <span mjRowLeading aria-hidden="true">
                            <mj-icon Name="info" Size="sm" Tone="neutral" [Decorative]="true" />
                        </span>
                        <span mjRowContent class="mja-empty-sub">No linked participants or records yet.</span>
                    </mj-row>
                } @else {
                    <div class="mja-links-grid">
                        @for (link of Links; track link.ID) {
                            <mj-card
                                class="mja-link-card"
                                Level="base"
                                Elevation="none"
                                Padding="sm"
                                Gap="none"
                                [Interactive]="link.IsResolved"
                                mjRecordLink
                                [EntityName]="link.Entity"
                                [RecordID]="link.RecordID"
                                [DisplayName]="link.DisplayName"
                                [HandleClick]="false"
                                (AfterActivate)="OpenLink(link)">
                                <mj-row Density="sm" Tone="neutral">
                                    <span mjRowLeading>
                                        <mj-badge
                                            class="mja-link-card__role"
                                            [Tone]="getRoleTone(link.Role)"
                                            Variant="subtle"
                                            Size="xs"
                                            [attr.data-role]="link.Role.toLowerCase()">
                                            {{ link.Role }}
                                        </mj-badge>
                                    </span>
                                    <div mjRowContent class="mja-link-card__body">
                                        <div class="mja-link-card__name">
                                            <i [class]="getIconForEntity(link.Entity)" aria-hidden="true"></i>
                                            <span [title]="link.DisplayName">{{ link.DisplayName }}</span>
                                        </div>
                                        <span class="mja-link-card__entity">{{ DescribeLink(link) }}</span>
                                    </div>
                                    @if (link.IsResolved) {
                                        <span mjRowTrailing aria-hidden="true">
                                            <i class="fa-solid fa-arrow-up-right-from-square mja-link-card__open"></i>
                                        </span>
                                    }
                                </mj-row>
                            </mj-card>
                        }
                    </div>
                }
            </mj-surface>
        </mj-collapsible-panel>
    `,
    styles: [`
        :host { display: block; width: 100%; margin-bottom: var(--mj-space-4, 16px); }

        .mja-error { color: var(--mj-status-error-text); font-size: 13px; }

        .mja-empty-sub,
        .mja-loading-strip {
            color: var(--mj-text-muted);
            font-size: 13px;
            margin: 0;
        }

        .mja-links-grid {
            display: grid;
            grid-template-columns: repeat(auto-fill, minmax(min(260px, 100%), 1fr));
            gap: 10px;
            padding: 4px 0;
        }

        .mja-link-card.mj-card {
            min-width: 0;
        }

        .mja-link-card.mj-card .mj-row {
            --mj-row-padding-block: 0px;
            --mj-row-padding-inline: 0px;
            --mj-row-min-height: 0px;
            border: none;
            background: transparent;
        }

        .mja-link-card__role.mj-badge {
            font-size: 10px;
            font-weight: 700;
            text-transform: uppercase;
            letter-spacing: 0.05em;
            flex-shrink: 0;
        }

        .mja-link-card__body {
            display: flex;
            flex-direction: column;
            gap: 2px;
            flex: 1;
            min-width: 0;
        }

        .mja-link-card__name {
            display: flex;
            align-items: center;
            gap: 6px;
            font-size: 13px;
            font-weight: 600;
            color: var(--mj-text-primary);
            min-width: 0;
        }

        /* Ellipsis on a flex container does nothing; the clamp has to sit on the text itself. */
        .mja-link-card__name > span {
            min-width: 0;
            overflow: hidden;
            display: -webkit-box;
            -webkit-box-orient: vertical;
            -webkit-line-clamp: 2;
            overflow-wrap: anywhere;
        }

        .mja-link-card__entity {
            font-size: 11px;
            color: var(--mj-text-muted);
        }

        .mja-link-card__open {
            font-size: 12px;
            color: var(--mj-text-muted);
            opacity: 0.6;
        }

        .mja-link-card:hover .mja-link-card__open {
            opacity: 1;
            color: var(--mj-brand-primary);
        }
    `]
})
export class ActivityLinksPanel extends BaseFormPanel<mjBizAppsCommonActivityEntity> implements OnInit, OnChanges {
    @Input() public Provider?: IMetadataProvider;
    public Links: ActivityParticipant[] = [];
    public IsLoading = false;
    /** Why the last load failed, or null. A failed load is never shown as "no participants". */
    public LoadError: string | null = null;
    /** Bumped per load, so a slow answer for the previous record cannot overwrite this one's. */
    private loadSequence = 0;

    constructor(@Optional() private readonly cdr?: ChangeDetectorRef) {
        super();
    }

    ngOnInit(): void {
        void this.loadLinks();
    }

    ngOnChanges(changes: SimpleChanges): void {
        if (changes['Record']) {
            void this.loadLinks();
        }
    }

    public async loadLinks(): Promise<void> {  // case-violation-ok-legacy-back-compat: Legacy public API (>14d) — preserved for backwards compatibility
        const sequence = ++this.loadSequence;
        const recordId = this.Record?.ID?.trim() ?? '';
        const provider = this.Provider ?? this.FormComponent?.ProviderToUse ?? Metadata.Provider;
        const currentUser = (provider as { CurrentUser?: UserInfo | null } | undefined)?.CurrentUser;
        this.Links = [];
        this.LoadError = null;
        if (!recordId || !this.Record?.IsSaved || !IsValidUUID(recordId) || !provider || !currentUser) {
            this.IsLoading = false;
            this.cdr?.markForCheck();
            return;
        }

        this.IsLoading = true;
        this.cdr?.markForCheck();
        try {
            const links = (await LoadActivityContext(recordId, null, provider)).Participants;
            if (sequence !== this.loadSequence) return;
            this.Links = links;
        } catch (err) {
            if (sequence !== this.loadSequence) return;
            this.LoadError = err instanceof Error ? err.message : String(err);
            LogError(`ActivityLinksPanel.loadLinks: failed for activity '${recordId}'`, undefined, err);
        } finally {
            if (sequence === this.loadSequence) {
                this.IsLoading = false;
                this.cdr?.markForCheck();
            }
        }
    }

    /** The card's second line: the entity for a record, the identity kind for a bare address. */
    public DescribeLink(link: ActivityParticipant): string {
        if (link.IsResolved) return DisplayEntityName(link.Entity) ?? '';
        return link.IdentityKind ? `${link.IdentityKind} (not matched to a record)` : 'Not matched to a record';
    }

    public OpenLink(link: ActivityParticipant): void {
        const provider = this.Provider ?? this.FormComponent?.ProviderToUse ?? Metadata.Provider;
        const entity = link.Entity ? provider?.EntityByName(link.Entity) : undefined;
        if (entity && link.RecordID && this.FormComponent?.OnFormNavigate) {
            this.FormComponent.OnFormNavigate({
                Kind: 'record',
                EntityName: entity.Name,
                PrimaryKey: CompositeKey.FromURLSegment(entity, link.RecordID),
            });
        }
    }

    public getRoleTone(role: string): PrimitiveTone {  // case-violation-ok-legacy-back-compat: Legacy public API (>14d) — preserved for backwards compatibility
        const lower = role.toLowerCase();
        if (lower === 'regarding') return 'info';
        if (lower === 'organizer') return 'warning';
        if (lower === 'attendee') return 'success';
        return 'neutral';
    }

    public getIconForEntity(entity: string | null): string {  // case-violation-ok-legacy-back-compat: Legacy public API (>14d) — preserved for backwards compatibility
        if (!entity) return 'fa-solid fa-link';
        const lower = entity.toLowerCase();
        if (lower.includes('person') || lower.includes('people')) return 'fa-solid fa-user';
        if (lower.includes('organization') || lower.includes('company')) return 'fa-solid fa-building';
        if (lower.includes('deal') || lower.includes('opportunity')) return 'fa-solid fa-handshake';
        if (lower.includes('order')) return 'fa-solid fa-bag-shopping';
        return 'fa-solid fa-link';
    }
}
