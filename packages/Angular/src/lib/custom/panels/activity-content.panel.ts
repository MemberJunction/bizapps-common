import { Component, ChangeDetectionStrategy, ChangeDetectorRef, Inject, Input, OnInit, Optional } from '@angular/core';
import { CommonModule } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { IMetadataProvider, LogError, Metadata } from '@memberjunction/core';
import { NormalizeUUID, RegisterClassEx } from '@memberjunction/global';
import { BaseFormPanel, BaseFormsModule } from '@memberjunction/ng-base-forms';
import { NavigationService } from '@memberjunction/ng-shared';
import {
    MJBadgeComponent,
    MJBadgeIconDirective,
    MJCardBodyDirective,
    MJCardComponent,
    MJCardFooterDirective,
    MJCardHeaderDirective,
    MJIconComponent,
    MJRowComponent,
    MJRowContentDirective,
    MJRowLeadingDirective,
    MJRowTrailingDirective,
    MJSurfaceComponent,
} from '@memberjunction/ui-primitives-core/angular';
import type { mjBizAppsCommonActivityEntity } from '@mj-biz-apps/common-entities';
import { ActivityArtifactSectionComponent } from '../../components/activity-artifact-section/activity-artifact-section.component';
import { ExpandActivityToArtifact, LinkExistingArtifactToActivity, LoadActivityArtifactsByIDs, OpenLinkedArtifact, ResolveActivityArtifactBadge, UnlinkArtifactFromActivity, type ActivityArtifactBadgeState, type ActivityArtifactSummary } from '../../data/activity-artifact';

/**
 * Rich Activity Notes & Full Text Panel with optional linked MJ Doc (`MJ: Artifacts`) strip.
 */
@RegisterClassEx(BaseFormPanel, {
    key: 'form-panel:Activities:content',
    metadata: {
        entity: 'MJ_BizApps_Common: Activities',
        slot: 'after-fields',
        sortKey: 150,
        contributionKey: 'content',
        inclusion: 'Primary',
    },
})
@Component({
    selector: 'bizapps-activity-content-panel',
    standalone: true,
    imports: [
        CommonModule,
        FormsModule,
        BaseFormsModule,
        MJSurfaceComponent,
        MJCardComponent,
        MJCardHeaderDirective,
        MJCardBodyDirective,
        MJCardFooterDirective,
        MJBadgeComponent,
        MJBadgeIconDirective,
        MJRowComponent,
        MJRowLeadingDirective,
        MJRowContentDirective,
        MJRowTrailingDirective,
        MJIconComponent,
        ActivityArtifactSectionComponent,
    ],
    changeDetection: ChangeDetectionStrategy.OnPush,
    template: `
        <mj-surface Level="bare" [Frameless]="true" Padding="none">
            <mj-collapsible-panel
                SectionKey="activityContent"
                SectionName="Notes"
                Icon="fa-solid fa-note-sticky"
                [Form]="FormComponent"
                [FormContext]="FormContext"
                [DefaultExpanded]="true">
                @if (!Record) {
                    <mj-row Density="sm" Tone="neutral">
                        <span mjRowLeading aria-hidden="true">
                            <mj-icon Name="info" Size="sm" Tone="neutral" [Decorative]="true" />
                        </span>
                        <span mjRowContent class="mja-content__empty-text">No activity record available.</span>
                    </mj-row>
                } @else {
                    <div class="mja-content">
                        <bizapps-activity-artifact-section [Record]="Record" [EditMode]="EditMode" [FormComponent]="FormComponent" [Provider]="Provider"></bizapps-activity-artifact-section>
                        @if (EditMode) {
                            <!-- EDIT MODE: Rich textarea -->
                            <div class="mja-content__edit">
                                <label class="mja-content__label" for="activity-notes-input">
                                    <span>Activity Notes &amp; Text</span>
                                    <mj-badge Tone="neutral" Variant="subtle" Size="xs" [Pill]="true">
                                        {{ WordCount }} words &bull; {{ CharacterCount }} chars
                                    </mj-badge>
                                </label>
                                <textarea
                                    id="activity-notes-input"
                                    class="mja-content__textarea"
                                    rows="10"
                                    placeholder="Add call notes, meeting takeaways, email excerpts, or action items..."
                                    [ngModel]="Record.Description"
                                    (ngModelChange)="OnTextChange($event)">
                                </textarea>
                            </div>
                        } @else {
                            <!-- READ MODE: Formatted reader pane -->
                            @if (HasContent) {
                                <mj-card class="mja-content__reader" Level="base" Elevation="sm" Padding="none" Gap="none">
                                    <div mjCardHeader class="mja-content__toolbar">
                                        <div class="mja-content__stats">
                                            <mj-badge Tone="neutral" Variant="subtle" Size="xs" [Pill]="true">
                                                <i mjBadgeIcon class="fa-solid fa-file-lines" aria-hidden="true"></i>
                                                {{ WordCount }} words
                                            </mj-badge>
                                            <mj-badge Tone="neutral" Variant="outline" Size="xs" [Pill]="true">
                                                {{ CharacterCount }} characters
                                            </mj-badge>
                                        </div>
                                        <div class="mja-content__actions">
                                            <button
                                                type="button"
                                                class="mja-btn-subtle"
                                                (click)="CopyToClipboard()"
                                                [title]="Copied ? 'Copied to clipboard!' : 'Copy notes text'">
                                                <i [class]="Copied ? 'fa-solid fa-check text-success' : 'fa-solid fa-copy'" aria-hidden="true"></i>
                                                <span>{{ Copied ? 'Copied!' : 'Copy' }}</span>
                                            </button>
                                        </div>
                                    </div>

                                    <div
                                        mjCardBody
                                        class="mja-content__body"
                                        [class.is-collapsed]="!IsExpanded && IsLongContent"
                                        [class.is-expanded]="IsExpanded">
                                        {{ Record.Description }}
                                    </div>

                                    @if (IsLongContent) {
                                        <div mjCardFooter class="mja-content__expand-footer">
                                            <button
                                                type="button"
                                                class="mja-btn-expand"
                                                (click)="ToggleExpanded()">
                                                <i [class]="IsExpanded ? 'fa-solid fa-chevron-up' : 'fa-solid fa-chevron-down'" aria-hidden="true"></i>
                                                <span>{{ IsExpanded ? 'Show less' : 'Read full text' }}</span>
                                            </button>
                                        </div>
                                    }
                                </mj-card>
                            } @else {
                                <mj-card class="mja-content__empty" Level="sunken" Elevation="none" Padding="md" Gap="sm">
                                    <mj-row class="mja-content__empty-row" Density="md" Tone="neutral">
                                        <span mjRowLeading class="mja-content__empty-icon" aria-hidden="true">
                                            <i class="fa-solid fa-note-sticky"></i>
                                        </span>
                                        <div mjRowContent class="mja-content__empty-copy">
                                            <h4>No Notes Recorded</h4>
                                            <p>There is no full text or notes saved for this activity yet.</p>
                                        </div>
                                        @if (FormComponent) {
                                            <span mjRowTrailing>
                                                <button
                                                    type="button"
                                                    class="mja-btn-add"
                                                    (click)="EnableEdit()">
                                                    <i class="fa-solid fa-plus" aria-hidden="true"></i> Add Notes
                                                </button>
                                            </span>
                                        }
                                    </mj-row>
                                </mj-card>
                            }
                        }
                    </div>
                }
            </mj-collapsible-panel>
        </mj-surface>
    `,
    styles: [`
        :host {
            display: block;
            width: 100%;
            margin-bottom: var(--mj-space-4, 16px);
        }

        :host > mj-surface,
        :host > mj-surface > mj-collapsible-panel {
            width: 100%;
        }

        .mja-content {
            padding: 4px 0;
        }

        .mja-content__empty-text {
            font-size: 13px;
            color: var(--mj-text-muted);
        }

        /* EDIT MODE STYLES */
        .mja-content__edit {
            display: flex;
            flex-direction: column;
            gap: 8px;
        }

        .mja-content__label {
            display: flex;
            align-items: center;
            justify-content: space-between;
            font-size: 12px;
            font-weight: 600;
            color: var(--mj-text-secondary);
            text-transform: uppercase;
            letter-spacing: 0.04em;
        }

        .mja-content__textarea {
            width: 100%;
            min-height: 180px;
            padding: 12px 14px;
            border-radius: var(--mj-radius-md);
            border: 1px solid var(--mj-border-default);
            background: var(--mj-bg-surface);
            color: var(--mj-text-primary);
            font-family: inherit;
            font-size: 14px;
            line-height: 1.6;
            resize: vertical;
            transition: border-color 0.15s ease, box-shadow 0.15s ease;
            box-sizing: border-box;
        }

        .mja-content__textarea:focus {
            outline: none;
            border-color: var(--mj-brand-primary);
            box-shadow: 0 0 0 3px color-mix(in srgb, var(--mj-brand-primary) 15%, transparent);
        }

        /* READ MODE STYLES */
        .mja-content__reader.mj-card {
            overflow: hidden;
        }

        .mja-content__toolbar {
            display: flex;
            align-items: center;
            justify-content: space-between;
            padding: 10px 14px;
            background: var(--mj-bg-surface-card);
            border-bottom: 1px solid var(--mj-border-default);
        }

        .mja-content__stats {
            display: flex;
            align-items: center;
            gap: 8px;
        }

        .mja-btn-subtle {
            display: inline-flex;
            align-items: center;
            gap: 6px;
            padding: 4px 10px;
            font-size: 12px;
            font-weight: 500;
            color: var(--mj-text-secondary);
            background: transparent;
            border: 1px solid var(--mj-border-default);
            border-radius: 6px;
            cursor: pointer;
            transition: all 0.15s ease;
        }

        .mja-btn-subtle:hover {
            background: var(--mj-bg-surface-hover);
            color: var(--mj-text-primary);
            border-color: var(--mj-brand-primary);
        }

        .text-success {
            color: var(--mj-status-success) !important;
        }

        .mja-content__body {
            padding: 16px 18px;
            font-size: 14px;
            line-height: 1.65;
            color: var(--mj-text-primary);
            white-space: pre-wrap;
            word-break: break-word;
            font-family: inherit;
        }

        .mja-content__body.is-collapsed {
            max-height: 240px;
            overflow: hidden;
            position: relative;
            mask-image: linear-gradient(to bottom, var(--mj-text-primary) 65%, transparent 100%);
            -webkit-mask-image: linear-gradient(to bottom, var(--mj-text-primary) 65%, transparent 100%);
        }

        .mja-content__expand-footer {
            display: flex;
            justify-content: center;
            padding: 8px 14px 12px;
            border-top: 1px dashed var(--mj-border-default);
            background: var(--mj-bg-surface-card);
        }

        .mja-btn-expand {
            display: inline-flex;
            align-items: center;
            gap: 6px;
            font-size: 12px;
            font-weight: 600;
            color: var(--mj-brand-primary);
            background: transparent;
            border: none;
            cursor: pointer;
            padding: 4px 8px;
            border-radius: 4px;
            transition: background 0.15s ease;
        }

        .mja-btn-expand:hover {
            background: color-mix(in srgb, var(--mj-brand-primary) 8%, transparent);
        }

        /* EMPTY STATE STYLES */
        .mja-content__empty.mj-card {
            border-style: dashed;
        }

        .mja-content__empty-row.mj-row {
            padding: 0;
            border: none;
            background: transparent;
        }

        .mja-content__empty-icon {
            font-size: 24px;
            color: var(--mj-text-muted);
        }

        .mja-content__empty-copy h4 {
            margin: 0 0 4px;
            font-size: 14px;
            font-weight: 600;
            color: var(--mj-text-secondary);
        }

        .mja-content__empty-copy p {
            margin: 0;
            font-size: 12px;
            color: var(--mj-text-muted);
        }

        .mja-btn-add {
            display: inline-flex;
            align-items: center;
            gap: 6px;
            font-size: 12px;
            font-weight: 600;
            padding: 6px 14px;
            border-radius: 6px;
            color: var(--mj-brand-on-primary);
            background: var(--mj-brand-primary);
            border: none;
            cursor: pointer;
            transition: opacity 0.15s ease;
        }

        .mja-btn-add:hover {
            opacity: 0.9;
        }
    `]
})
export class ActivityContentPanel extends BaseFormPanel<mjBizAppsCommonActivityEntity> implements OnInit {
    @Input() public Provider?: IMetadataProvider;

    constructor(
        @Optional() @Inject(ChangeDetectorRef) private cdr?: ChangeDetectorRef,
        @Optional() @Inject(NavigationService) private navService?: NavigationService,
    ) {
        super();
    }

    public IsExpanded = false;
    public Copied = false;

    public ngOnInit(): void {
        this.IsExpanded = false;
        void this.HydrateArtifactBadge();
    }

    public get HasContent(): boolean {
        return !!(this.Record?.Description && this.Record.Description.trim().length > 0);
    }

    public get IsLongContent(): boolean {
        const text = this.Record?.Description || '';
        // UX: Collapse activity description preview when over 350 characters or 7 lines.
        return text.length > 350 || text.split('\n').length > 7;
    }

    public get CharacterCount(): number {
        return this.Record?.Description ? this.Record.Description.length : 0;
    }

    public get WordCount(): number {
        const text = (this.Record?.Description || '').trim();
        if (!text) return 0;
        return text.split(/\s+/).filter(Boolean).length;
    }

    public ToggleExpanded(): void {
        this.IsExpanded = !this.IsExpanded;
        this.cdr?.markForCheck();
    }

    public OnTextChange(val: string): void {
        if (!this.Record) return;
        this.Record.Description = val;
        this.cdr?.markForCheck();
    }

    public async CopyToClipboard(): Promise<void> {
        const text = this.Record?.Description || '';
        if (!text) return;

        try {
            if (navigator?.clipboard) {
                await navigator.clipboard.writeText(text);
            }
            this.Copied = true;
            this.cdr?.markForCheck();
            setTimeout(() => {
                this.Copied = false;
                this.cdr?.markForCheck();
            // UX: Display clipboard copy confirmation badge for 2000 ms.
            }, 2000);
        } catch (err) {
            LogError('ActivityContentPanel.CopyToClipboard failed', undefined, err);
        }
    }

    public EnableEdit(): void {
        if (this.FormComponent) {
            this.FormComponent.EditMode = true;
        }
    }

    public HydratedArtifacts = new Map<string, ActivityArtifactSummary>();
    public ArtifactHydrated = false;
    public ArtifactActionError: string | null = null;

    public async HydrateArtifactBadge(): Promise<void> {
        const artifactID = this.Record?.ArtifactID ?? null;
        const provider = this.Provider ?? Metadata.Provider;
        if (!artifactID || !provider?.CurrentUser) {
            this.HydratedArtifacts.clear();
            this.ArtifactHydrated = true;
            this.cdr?.markForCheck();
            return;
        }
        try {
            this.HydratedArtifacts = await LoadActivityArtifactsByIDs([artifactID], provider);
        } catch (err) {
            LogError('ActivityContentPanel.HydrateArtifactBadge failed', undefined, err);
            this.HydratedArtifacts.clear();
        } finally {
            this.ArtifactHydrated = true;
            this.cdr?.markForCheck();
        }
    }

    public get ArtifactBadge(): ActivityArtifactBadgeState {
        return ResolveActivityArtifactBadge(this.Record?.ArtifactID, this.HydratedArtifacts, {
            hydrationComplete: this.ArtifactHydrated,
            virtualName: this.Record?.Artifact ?? null,
        });
    }

    public OnOpenLinkedDoc(event: { ArtifactID: string; Name: string }): void {
        OpenLinkedArtifact(
            event.ArtifactID,
            event.Name,
            this.navService ?? null,
            this.FormComponent?.OnFormNavigate ? (nav) => this.FormComponent.OnFormNavigate(nav) : undefined,
        );
    }

    public async LinkExistingArtifact(doc: ActivityArtifactSummary): Promise<boolean> {
        if (!this.Record) return false;
        const res = await LinkExistingArtifactToActivity(this.Record, doc.ID, {
            saveNow: Boolean(this.Record.IsSaved && !this.EditMode),
            artifactName: doc.Name,
        });
        if (!res.Success) {
            this.ArtifactActionError = res.ErrorMessage ?? 'Failed to link MJ Doc.';
            return false;
        }
        this.HydratedArtifacts.set(NormalizeUUID(doc.ID), doc);
        this.ArtifactHydrated = true;
        this.cdr?.markForCheck();
        return true;
    }

    public async ExpandToArtifact(): Promise<boolean> {
        if (!this.Record) return false;
        const res = await ExpandActivityToArtifact(this.Record, { Provider: this.Provider ?? Metadata.Provider });
        if (!res.Success || !res.ArtifactID) {
            this.ArtifactActionError = res.ErrorMessage ?? 'Failed to expand activity into an MJ Doc.';
            return false;
        }
        this.HydratedArtifacts.set(NormalizeUUID(res.ArtifactID), {
            ID: res.ArtifactID,
            Name: res.ArtifactName ?? this.Record.Title,
            Type: 'Markdown Document',
        });
        this.ArtifactHydrated = true;
        this.cdr?.markForCheck();
        return true;
    }

    public async UnlinkArtifact(): Promise<boolean> {
        if (!this.Record) return false;
        const res = await UnlinkArtifactFromActivity(this.Record, {
            saveNow: Boolean(this.Record.IsSaved && !this.EditMode),
        });
        if (!res.Success) {
            this.ArtifactActionError = res.ErrorMessage ?? 'Failed to unlink MJ Doc.';
            return false;
        }
        this.HydratedArtifacts.clear();
        this.ArtifactHydrated = true;
        this.cdr?.markForCheck();
        return true;
    }
}
