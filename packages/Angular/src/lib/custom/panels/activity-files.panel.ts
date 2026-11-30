import { Component, ChangeDetectionStrategy, ChangeDetectorRef, inject, OnInit, OnChanges, SimpleChanges } from '@angular/core';
import { CommonModule } from '@angular/common';
import { CompositeKey, LogError, Metadata, RunView } from '@memberjunction/core';
import { RegisterClassEx } from '@memberjunction/global';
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

interface ActivityFileRow {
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
                SectionKey="activityFiles"
                SectionName="Files"
                Icon="fa-solid fa-paperclip"
                [Form]="FormComponent"
                [FormContext]="FormContext"
                [BadgeCount]="Files.length"
                [DefaultExpanded]="true">
                @if (!Record || !HasCurrentUser) {
                    <mj-row Density="sm" Tone="neutral">
                        <span mjRowLeading aria-hidden="true">
                            <mj-icon Name="info" Size="sm" Tone="neutral" [Decorative]="true" />
                        </span>
                        <span mjRowContent class="mja-files-empty">Attached files unavailable.</span>
                    </mj-row>
                } @else if (!Record.IsSaved) {
                    <mj-row Density="sm" Tone="neutral">
                        <span mjRowLeading aria-hidden="true">
                            <mj-icon Name="info" Size="sm" Tone="neutral" [Decorative]="true" />
                        </span>
                        <span mjRowContent class="mja-files-empty">Save the activity to link or attach files.</span>
                    </mj-row>
                } @else if (IsLoading) {
                    <mj-row Density="sm" Tone="neutral">
                        <span mjRowLeading aria-hidden="true">
                            <mj-icon Name="activity" Size="sm" Tone="info" [Decorative]="true" />
                        </span>
                        <span mjRowContent class="mja-files-loading">Loading attachments...</span>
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
                            <mj-card class="mja-file-card"
                                     Level="base"
                                     Elevation="none"
                                     Padding="sm"
                                     Gap="none"
                                     [Interactive]="true"
                                     (click)="OpenFile(file)">
                                <mj-row class="mja-file-row" Density="sm" Tone="neutral">
                                    <span mjRowLeading class="mja-file-card__icon" [attr.data-kind]="file.Kind.toLowerCase()">
                                        <i [class]="getFileIcon(file)" aria-hidden="true"></i>
                                    </span>
                                    <div mjRowContent class="mja-file-card__meta">
                                        <div class="mja-file-card__name">
                                            {{ file.File || 'Unnamed File' }}
                                        </div>
                                        <div class="mja-file-card__sub">
                                            <mj-badge [Tone]="KindTone(file.Kind)" Variant="subtle" Size="xs">
                                                {{ file.Kind }}
                                            </mj-badge>
                                            @if (file.__mj_CreatedAt) {
                                                <span class="mja-file-date">{{ file.__mj_CreatedAt | date:'shortDate' }}</span>
                                            }
                                        </div>
                                    </div>
                                    <span mjRowTrailing>
                                        <i class="fa-solid fa-arrow-up-right-from-square mja-file-card__open" aria-hidden="true"></i>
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

        .mja-files-empty {
            color: var(--mj-text-muted);
            font-size: 13px;
            margin: 0;
        }

        .mja-files-loading {
            color: var(--mj-text-muted);
            font-size: 13px;
        }

        .mja-files-grid {
            display: grid;
            grid-template-columns: repeat(auto-fill, minmax(280px, 1fr));
            gap: 10px;
            padding: 4px 0;
        }

        .mja-file-card.mj-card {
            padding: 10px 14px;
            gap: 0;
        }

        .mja-file-row.mj-row {
            padding: 0;
            min-height: auto;
            border: none;
            background: transparent;
            width: 100%;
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

        .mja-file-date {
            color: var(--mj-text-muted);
        }

        .mja-file-card__open {
            font-size: 12px;
            color: var(--mj-text-muted);
            opacity: 0.6;
        }

        .mja-file-card.mj-card:hover .mja-file-card__open {
            opacity: 1;
            color: var(--mj-brand-primary);
        }
    `]
})
export class ActivityFilesPanel extends BaseFormPanel<mjBizAppsCommonActivityEntity> implements OnInit, OnChanges {
    private cdr = inject(ChangeDetectorRef);
    public Files: ActivityFileRow[] = [];
    public IsLoading = false;

    public get HasCurrentUser(): boolean {
        return Boolean(Metadata.Provider?.CurrentUser);
    }

    ngOnInit(): void {
        void this.loadFiles();
    }

    ngOnChanges(changes: SimpleChanges): void {
        if (changes['Record'] && this.Record?.IsSaved) {
            void this.loadFiles();
        }
    }

    public async loadFiles(): Promise<void> {
        if (!this.Record?.ID || !this.Record.IsSaved || !this.HasCurrentUser) {
            this.Files = [];
            this.cdr.markForCheck();
            return;
        }
        this.IsLoading = true;
        this.cdr.markForCheck();

        try {
            const rv = RunView.FromMetadataProvider(Metadata.Provider);
            const res = await rv.RunView<ActivityFileRow>({
                EntityName: 'MJ_BizApps_Common: Activity Files',
                ExtraFilter: `ActivityID = '${EscapeFilterValue(this.Record.ID)}'`,
                Fields: ['ID', 'ActivityID', 'FileID', 'Kind', 'File', '__mj_CreatedAt'],
                OrderBy: '__mj_CreatedAt DESC',
                ResultType: 'simple',
            });
            if (res.Success && res.Results) {
                this.Files = res.Results;
            } else if (!res.Success) {
                LogError(`ActivityFilesPanel.loadFiles failed: ${res.ErrorMessage ?? 'unknown error'}`);
            }
        } catch (err) {
            LogError('ActivityFilesPanel.loadFiles failed', undefined, err);
        } finally {
            this.IsLoading = false;
            this.cdr.markForCheck();
        }
    }

    public KindTone(kind: ActivityFileRow['Kind']): PrimitiveTone {
        switch (kind) {
            case 'Attachment':
                return 'warning';
            case 'Body':
            case 'Ics':
                return 'info';
            default:
                return 'neutral';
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

    public getFileIcon(file: ActivityFileRow): string {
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
