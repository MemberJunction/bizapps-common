import { Component, ChangeDetectionStrategy, ChangeDetectorRef, inject, OnInit, OnChanges, SimpleChanges } from '@angular/core';
import { CommonModule } from '@angular/common';
import { CompositeKey, LogError, Metadata, RunView } from '@memberjunction/core';
import { RegisterClassEx } from '@memberjunction/global';
import { BaseFormPanel, BaseFormsModule } from '@memberjunction/ng-base-forms';
import { LinkDirectivesModule } from '@memberjunction/ng-link-directives';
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
import { EscapeFilterValue } from '../../data/directory-stats';

interface ActivityLinkRow {
    ID: string;
    Role: string;
    EntityID: string | null;
    RecordID: string | null;
    Entity: string | null;
    IdentityKind: string | null;
    IdentityValue: string | null;
}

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
        CommonModule,
        BaseFormsModule,
        LinkDirectivesModule,
        MJSurfaceComponent,
        MJCardComponent,
        MJBadgeComponent,
        MJRowComponent,
        MJRowLeadingDirective,
        MJRowContentDirective,
        MJRowTrailingDirective,
        MJIconComponent,
    ],
    changeDetection: ChangeDetectionStrategy.OnPush,
    template: `
        <mj-surface Level="bare" [Frameless]="true" Padding="none">
            <mj-collapsible-panel
                SectionKey="activityParticipants"
                SectionName="Participants"
                Icon="fa-solid fa-users"
                [Form]="FormComponent"
                [FormContext]="FormContext"
                [DefaultExpanded]="true">
                @if (!Record || !HasCurrentUser) {
                    <mj-row Density="sm" Tone="neutral">
                        <span mjRowLeading aria-hidden="true">
                            <mj-icon Name="info" Size="sm" Tone="neutral" [Decorative]="true" />
                        </span>
                        <span mjRowContent class="mja-empty-sub">Participants unavailable.</span>
                    </mj-row>
                } @else if (!Record.IsSaved) {
                    <mj-row Density="sm" Tone="neutral">
                        <span mjRowLeading aria-hidden="true">
                            <mj-icon Name="info" Size="sm" Tone="neutral" [Decorative]="true" />
                        </span>
                        <span mjRowContent class="mja-empty-sub">Save the activity to link people, organizations, or deals.</span>
                    </mj-row>
                } @else if (IsLoading) {
                    <mj-row Density="sm" Tone="neutral">
                        <span mjRowLeading aria-hidden="true">
                            <mj-icon Name="activity" Size="sm" Tone="info" [Decorative]="true" />
                        </span>
                        <span mjRowContent class="mja-loading-strip">Loading participants...</span>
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
                            <mj-card class="mja-link-card"
                                     Level="base"
                                     Elevation="none"
                                     Padding="sm"
                                     Gap="none"
                                     [Interactive]="true"
                                     mjRecordLink
                                     [EntityName]="link.Entity"
                                     [RecordID]="link.RecordID"
                                     [DisplayName]="link.IdentityValue || link.Entity || 'Linked Record'"
                                     [HandleClick]="false"
                                     (click)="OpenLink(link)">
                                <mj-row class="mja-link-row" Density="sm" Tone="neutral">
                                    <span mjRowLeading>
                                        <mj-badge [Tone]="RoleTone(link.Role)" Variant="subtle" Size="xs">
                                            {{ link.Role }}
                                        </mj-badge>
                                    </span>
                                    <div mjRowContent class="mja-link-card__body">
                                        <div class="mja-link-card__name">
                                            <i [class]="getIconForEntity(link.Entity)" aria-hidden="true"></i>
                                            <span>{{ link.IdentityValue || link.Entity || 'Linked Record' }}</span>
                                        </div>
                                        @if (link.Entity) {
                                            <span class="mja-link-card__entity">{{ link.Entity }}</span>
                                        }
                                    </div>
                                    <span mjRowTrailing>
                                        <i class="fa-solid fa-arrow-up-right-from-square mja-link-card__open" aria-hidden="true"></i>
                                    </span>
                                </mj-row>
                            </mj-card>
                        }
                    </div>
                }
            </mj-collapsible-panel>
        </mj-surface>
    `,
    styles: [`
        :host { display: block; width: 100%; margin-bottom: var(--mj-space-4, 16px); }

        :host > mj-surface,
        :host > mj-surface > mj-collapsible-panel {
            width: 100%;
        }

        .mja-empty-sub {
            color: var(--mj-text-muted);
            font-size: 13px;
            margin: 0;
        }

        .mja-loading-strip {
            color: var(--mj-text-muted);
            font-size: 13px;
        }

        .mja-links-grid {
            display: grid;
            grid-template-columns: repeat(auto-fill, minmax(260px, 1fr));
            gap: 10px;
            padding: 4px 0;
        }

        .mja-link-card.mj-card {
            padding: 10px 12px;
            gap: 0;
        }

        .mja-link-row.mj-row {
            padding: 0;
            min-height: auto;
            border: none;
            background: transparent;
            width: 100%;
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
            overflow: hidden;
            text-overflow: ellipsis;
            white-space: nowrap;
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

        .mja-link-card.mj-card:hover .mja-link-card__open {
            opacity: 1;
            color: var(--mj-brand-primary);
        }
    `]
})
export class ActivityLinksPanel extends BaseFormPanel<mjBizAppsCommonActivityEntity> implements OnInit, OnChanges {
    private cdr = inject(ChangeDetectorRef);
    public Links: ActivityLinkRow[] = [];
    public IsLoading = false;

    public get HasCurrentUser(): boolean {
        return Boolean(Metadata.Provider?.CurrentUser);
    }

    ngOnInit(): void {
        void this.loadLinks();
    }

    ngOnChanges(changes: SimpleChanges): void {
        if (changes['Record'] && this.Record?.IsSaved) {
            void this.loadLinks();
        }
    }

    public async loadLinks(): Promise<void> {
        if (!this.Record?.ID || !this.Record.IsSaved || !this.HasCurrentUser) {
            this.Links = [];
            this.cdr.markForCheck();
            return;
        }
        this.IsLoading = true;
        this.cdr.markForCheck();

        try {
            const rv = RunView.FromMetadataProvider(Metadata.Provider);
            const res = await rv.RunView<ActivityLinkRow>({
                EntityName: 'MJ_BizApps_Common: Activity Links',
                ExtraFilter: `ActivityID = '${EscapeFilterValue(this.Record.ID)}'`,
                Fields: ['ID', 'Role', 'EntityID', 'RecordID', 'Entity', 'IdentityKind', 'IdentityValue'],
                OrderBy: 'Sequence ASC, __mj_CreatedAt ASC',
                ResultType: 'simple',
            });
            if (res.Success && res.Results) {
                this.Links = res.Results;
            } else if (!res.Success) {
                LogError(`ActivityLinksPanel.loadLinks failed: ${res.ErrorMessage ?? 'unknown error'}`);
            }
        } catch (err) {
            LogError('ActivityLinksPanel.loadLinks failed', undefined, err);
        } finally {
            this.IsLoading = false;
            this.cdr.markForCheck();
        }
    }

    public RoleTone(role: string): PrimitiveTone {
        switch (role.toLowerCase()) {
            case 'regarding':
                return 'info';
            case 'organizer':
                return 'warning';
            case 'attendee':
                return 'success';
            default:
                return 'neutral';
        }
    }

    public OpenLink(link: ActivityLinkRow): void {
        if (link.Entity && link.RecordID && this.FormComponent?.OnFormNavigate) {
            this.FormComponent.OnFormNavigate({
                Kind: 'record',
                EntityName: link.Entity,
                PrimaryKey: CompositeKey.FromKeyValuePair('ID', link.RecordID),
            });
        }
    }

    public getIconForEntity(entity: string | null): string {
        if (!entity) return 'fa-solid fa-link';
        const lower = entity.toLowerCase();
        if (lower.includes('person') || lower.includes('people')) return 'fa-solid fa-user';
        if (lower.includes('organization') || lower.includes('company')) return 'fa-solid fa-building';
        if (lower.includes('deal') || lower.includes('opportunity')) return 'fa-solid fa-handshake';
        if (lower.includes('order')) return 'fa-solid fa-bag-shopping';
        return 'fa-solid fa-link';
    }
}
