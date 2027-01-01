import { Component, ChangeDetectionStrategy, ChangeDetectorRef, Input, OnChanges, OnInit, Optional, SimpleChanges } from '@angular/core';
import { CommonModule } from '@angular/common';
import { CompositeKey, IMetadataProvider, LogError, Metadata, RunView, UserInfo } from '@memberjunction/core';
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
import { EscapeFilterValue } from '../../data/directory-stats';

export interface ActivityFileRow {
    ID: string;
    ActivityID: string;
    FileID: string;
    Kind: 'Attachment' | 'Body' | 'Ics';
    File: string | null;
    ContentType?: string | null;
    __mj_CreatedAt?: Date | null;
}

/**
 * Activity Files & Attachments Panel.
 *
 * Displays attached documents, email body previews, and ICS calendar files
 * linked to the activity record.
 */
@RegisterClassEx(BaseFormPanel, {
    key: 'form-panel:Activities:files',
    metadata: {
        entity: 'MJ_BizApps_Common: Activities',
        slot: 'after-fields',
        sortKey: 70,
        contributionKey: 'files',
        sectionKey: 'activityFiles',
        whenEmpty: 'more',
        relatedEntity: 'MJ_BizApps_Common: Activity Files',
        relatedJoinField: 'ActivityID',
    },
})
@Component({
    selector: 'bizapps-activity-files-panel',
    standalone: true,
    imports: [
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
            SectionKey="activityFiles"
            SectionName="Files"
            Icon="fa-solid fa-paperclip"
            [Form]="FormComponent"
            [FormContext]="FormContext"
            [BadgeCount]="Files.length"
            [DefaultExpanded]="true">
            <mj-surface Level="bare" [Frameless]="true" Padding="none">
                @if (!Record || !Record.IsSaved) {
                    <mj-row Density="sm" Tone="neutral">
                        <span mjRowLeading aria-hidden="true">
                            <mj-icon Name="info" Size="sm" Tone="neutral" [Decorative]="true" />
                        </span>
                        <span mjRowContent class="mja-files-empty">Save the activity to link or attach files.</span>
                    </mj-row>
                } @else if (IsLoading) {
                    <mj-row Density="sm" Tone="neutral">
                        <span mjRowLeading aria-hidden="true">
                            <mj-icon Name="activity" Size="sm" Tone="neutral" [Decorative]="true" />
                        </span>
                        <span mjRowContent class="mja-files-loading">Loading attachments...</span>
                    </mj-row>
                } @else if (LoadError) {
                    <mj-row Density="sm" Tone="error">
                        <span mjRowLeading aria-hidden="true">
                            <mj-icon Name="alert-triangle" Size="sm" Tone="error" [Decorative]="true" />
                        </span>
                        <span mjRowContent class="mja-files-error" role="alert">Couldn't load attachments. {{ LoadError }}</span>
                    </mj-row>
                } @else if (Files.length === 0) {
                    <mj-row Density="sm" Tone="neutral">
                        <span mjRowLeading aria-hidden="true">
                            <mj-icon Name="info" Size="sm" Tone="neutral" [Decorative]="true" />
                        </span>
                        <span mjRowContent class="mja-files-empty">No attachments or file records linked yet.</span>
                    </mj-row>
                } @else {
                    <div class="mja-files-grid">
                        @for (file of Files; track file.ID) {
                            <mj-card
                                class="mja-file-card"
                                Level="base"
                                Elevation="none"
                                Padding="sm"
                                Gap="none"
                                [Interactive]="true"
                                (AfterActivate)="OpenFile(file)">
                                <mj-row Density="sm" Tone="neutral">
                                    <span mjRowLeading class="mja-file-card__icon" [attr.data-kind]="file.Kind.toLowerCase()" aria-hidden="true">
                                        <i [class]="getFileIcon(file)"></i>
                                    </span>
                                    <div mjRowContent class="mja-file-card__meta">
                                        <div class="mja-file-card__name">
                                            {{ file.File || 'Unnamed File' }}
                                        </div>
                                        <div class="mja-file-card__sub">
                                            <mj-badge
                                                class="mja-file-badge"
                                                [Tone]="getKindTone(file.Kind)"
                                                Variant="subtle"
                                                Size="xs"
                                                [attr.data-kind]="file.Kind.toLowerCase()">
                                                {{ file.Kind }}
                                            </mj-badge>
                                            @if (file.__mj_CreatedAt) {
                                                <span class="mja-file-date">{{ file.__mj_CreatedAt | date:'shortDate' }}</span>
                                            }
                                        </div>
                                    </div>
                                    <span mjRowTrailing aria-hidden="true">
                                        <i class="fa-solid fa-arrow-up-right-from-square mja-file-card__open"></i>
                                    </span>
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

        .mja-files-error { color: var(--mj-status-error-text); font-size: 13px; }

        .mja-files-empty,
        .mja-files-loading {
            color: var(--mj-text-muted);
            font-size: 13px;
            margin: 0;
        }

        .mja-files-grid {
            display: grid;
            grid-template-columns: repeat(auto-fill, minmax(min(280px, 100%), 1fr));
            gap: 10px;
            padding: 4px 0;
        }

        .mja-file-card.mj-card {
            min-width: 0;
        }

        .mja-file-card.mj-card .mj-row {
            --mj-row-padding-block: 0px;
            --mj-row-padding-inline: 0px;
            --mj-row-min-height: 0px;
            border: none;
            background: transparent;
        }

        .mja-file-card__icon {
            width: 36px;
            height: 36px;
            border-radius: var(--mj-radius-sm, 6px);
            display: flex;
            align-items: center;
            justify-content: center;
            font-size: 16px;
            flex-shrink: 0;
            background: var(--mj-bg-surface-sunken);
            color: var(--mj-text-secondary);
        }

        .mja-file-card__icon[data-kind="body"] { background: var(--mj-status-info-bg); color: var(--mj-status-info-text); }
        .mja-file-card__icon[data-kind="attachment"] { background: var(--mj-status-warning-bg); color: var(--mj-status-warning-text); }
        .mja-file-card__icon[data-kind="ics"] { background: var(--mj-color-violet-100); color: var(--mj-color-violet-700); }

        .mja-file-card__meta {
            display: flex;
            flex-direction: column;
            gap: 2px;
            flex: 1;
            min-width: 0;
        }

        .mja-file-card__name {
            font-size: 13px;
            font-weight: 600;
            color: var(--mj-text-primary);
            overflow: hidden;
            text-overflow: ellipsis;
            white-space: nowrap;
        }

        .mja-file-card__sub {
            display: flex;
            align-items: center;
            gap: 8px;
            font-size: 11px;
            color: var(--mj-text-muted);
        }

        .mja-file-badge.mj-badge {
            font-size: 10px;
            font-weight: 700;
            text-transform: uppercase;
            letter-spacing: 0.04em;
        }

        .mja-file-date {
            color: var(--mj-text-muted);
        }

        .mja-file-card__open {
            font-size: 12px;
            color: var(--mj-text-muted);
            opacity: 0.6;
        }

        .mja-file-card:hover .mja-file-card__open {
            opacity: 1;
            color: var(--mj-brand-primary);
        }
    `]
})
export class ActivityFilesPanel extends BaseFormPanel<mjBizAppsCommonActivityEntity> implements OnInit, OnChanges {
    @Input() public Provider?: IMetadataProvider;
    public Files: ActivityFileRow[] = [];
    public IsLoading = false;
    /** Why the last load failed, or null. A failed load is never shown as "no attachments". */
    public LoadError: string | null = null;
    /** Bumped per load, so a slow answer for the previous record cannot overwrite this one's. */
    private loadSequence = 0;

    constructor(@Optional() private readonly cdr?: ChangeDetectorRef) {
        super();
    }

    ngOnInit(): void {
        void this.loadFiles();
    }

    ngOnChanges(changes: SimpleChanges): void {
        if (changes['Record']) {
            void this.loadFiles();
        }
    }

    public async loadFiles(): Promise<void> {  // case-violation-ok-legacy-back-compat: Legacy public API (>14d) — preserved for backwards compatibility
        const sequence = ++this.loadSequence;
        const recordId = this.Record?.ID?.trim() ?? '';
        if (!recordId || !this.Record?.IsSaved || !IsValidUUID(recordId)) {
            this.Files = [];
            this.IsLoading = false;
            this.cdr?.markForCheck();
            return;
        }

        const provider = this.Provider ?? this.FormComponent?.ProviderToUse ?? Metadata.Provider;
        const currentUser = (provider as { CurrentUser?: UserInfo | null } | undefined)?.CurrentUser;
        if (!provider || !currentUser) {
            this.Files = [];
            this.IsLoading = false;
            this.cdr?.markForCheck();
            return;
        }

        this.IsLoading = true;
        this.LoadError = null;
        this.cdr?.markForCheck();

        try {
            const rv = RunView.FromMetadataProvider(provider);
            const res = await rv.RunView<ActivityFileRow>({
                EntityName: 'MJ_BizApps_Common: Activity Files',
                ExtraFilter: `ActivityID = '${EscapeFilterValue(recordId)}'`,
                Fields: ['ID', 'ActivityID', 'FileID', 'Kind', 'File', '__mj_CreatedAt'],
                OrderBy: '__mj_CreatedAt DESC',
                ResultType: 'simple',
                CacheLocal: false,
            });
            if (sequence !== this.loadSequence) return;
            if (res.Success && res.Results) {
                this.Files = res.Results;
            } else {
                this.Files = [];
                this.LoadError = res.ErrorMessage ?? 'unknown error';
                LogError(`ActivityFilesPanel.loadFiles: failed to load files for activity '${recordId}': ${this.LoadError}`);
            }
        } catch (err) {
            if (sequence !== this.loadSequence) return;
            this.Files = [];
            this.LoadError = err instanceof Error ? err.message : String(err);
            LogError(`ActivityFilesPanel.loadFiles failed for activity '${recordId}'`, undefined, err);
        } finally {
            if (sequence === this.loadSequence) {
                this.IsLoading = false;
                this.cdr?.markForCheck();
            }
        }
    }

    public OpenFile(file: ActivityFileRow): void {
        if (file.FileID && this.FormComponent?.OnFormNavigate) {
            this.FormComponent.OnFormNavigate({
                Kind: 'record',
                EntityName: 'MJ: Files',
                PrimaryKey: CompositeKey.FromKeyValuePair('ID', file.FileID),
            });
        }
    }

    public getKindTone(kind: ActivityFileRow['Kind']): PrimitiveTone {  // case-violation-ok-legacy-back-compat: Legacy public API (>14d) — preserved for backwards compatibility
        if (kind === 'Body') return 'info';
        if (kind === 'Attachment') return 'warning';
        return 'neutral';
    }

    public getFileIcon(file: ActivityFileRow): string {  // case-violation-ok-legacy-back-compat: Legacy public API (>14d) — preserved for backwards compatibility
        if (file.Kind === 'Body') return 'fa-solid fa-file-lines';
        if (file.Kind === 'Ics') return 'fa-solid fa-calendar-check';
        const name = (file.File || '').toLowerCase();
        if (name.endsWith('.pdf')) return 'fa-solid fa-file-pdf';
        if (name.endsWith('.doc') || name.endsWith('.docx')) return 'fa-solid fa-file-word';
        if (name.endsWith('.xls') || name.endsWith('.xlsx') || name.endsWith('.csv')) return 'fa-solid fa-file-excel';
        if (name.endsWith('.png') || name.endsWith('.jpg') || name.endsWith('.jpeg') || name.endsWith('.svg')) return 'fa-solid fa-file-image';
        return 'fa-solid fa-file';
    }
}
