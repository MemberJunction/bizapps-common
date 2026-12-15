import { ChangeDetectionStrategy, ChangeDetectorRef, Component, OnChanges, OnInit, Optional, SimpleChanges } from '@angular/core';
import { CommonModule } from '@angular/common';
import { LogError, Metadata } from '@memberjunction/core';
import { RegisterClassEx } from '@memberjunction/global';
import { BaseFormPanel, BaseFormsModule, FormNavigationEvent } from '@memberjunction/ng-base-forms';
import { HierarchyTreeComponent, HierarchyTreeConfig } from '@memberjunction/ng-hierarchy-tree';
import { UserInfoEngine } from '@memberjunction/core-entities';
import { SharedGenericModule } from '@memberjunction/ng-shared-generic';
import type { mjBizAppsCommonActivityEntity } from '@mj-biz-apps/common-entities';
import { IsActivityInThread, LoadActivityThread, MAX_THREAD_NODES, ToThreadChartRows } from '../../data/activity-thread';
import { MJButtonDirective } from '@memberjunction/ng-ui-components';

const THREAD_DATE_FORMAT = new Intl.DateTimeFormat(undefined, { dateStyle: 'medium', timeStyle: 'short' });

function formatThreadDate(when: Date): string {
    return THREAD_DATE_FORMAT.format(when);
}

/**
 * Visual Activity Hierarchy & Sub-activity Tree Panel.
 *
 * Attaches to `MJ_BizApps_Common: Activities` and renders an interactive
 * nested activity lineage tree powered by `@memberjunction/ng-hierarchy-tree`.
 */
@RegisterClassEx(BaseFormPanel, {
    key: 'form-panel:Activities:hierarchy',
    metadata: {
        entity: 'MJ_BizApps_Common: Activities',
        slot: 'after-related',
        sortKey: 40,
        relatedEntity: 'MJ_BizApps_Common: Activities',
        relatedJoinField: 'ParentActivityID',
        // The tree shows the whole thread (ancestors + siblings), not just children, so a
        // child-row count would mislead: no badge. The panel renders nothing outside a thread.
        count: false,
    }
})
@Component({
    selector: 'bizapps-activity-hierarchy-panel',
    standalone: true,
    imports: [CommonModule, BaseFormsModule, HierarchyTreeComponent, SharedGenericModule, MJButtonDirective],
    changeDetection: ChangeDetectionStrategy.OnPush,
    // Only an activity that is part of a thread gets the section. Most activities (every synced
    // mail without replies) have none, and an empty one-node tree there was noise (#542 item D).
    template: `
        @if (InThread) {
            <mj-collapsible-panel
                SectionKey="activityHierarchy"
                SectionName="Thread"
                Icon="fa-solid fa-sitemap"
                Variant="related-entity"
                [Form]="FormComponent"
                [FormContext]="FormContext"
                [DefaultExpanded]="true">
                @if (IsLoading) {
                    <mj-loading text="Loading thread…" size="small"></mj-loading>
                } @else if (LoadError) {
                    <div class="mja-thread-error" role="alert">
                        <span>Couldn't load this thread. {{ LoadError }}</span>
                        <button mjButton variant="outline" size="sm" type="button" (click)="LoadThread()">Retry</button>
                    </div>
                } @else if (Nodes) {
                    @if (Truncated) {
                        <p class="mja-thread-note">Showing the first {{ MaxNodes }} activities of this thread.</p>
                    }
                    <mj-hierarchy-tree
                        [Config]="treeConfig"
                        [Data]="Nodes"
                        [ZoomLevel]="persistedZoomLevel"
                        (ZoomChange)="onZoomChange($event)"
                        (Navigate)="onNavigate($event)">
                    </mj-hierarchy-tree>
                }
            </mj-collapsible-panel>
        }
    `,
    styles: [`
        :host { display: block; width: 100%; margin-bottom: 20px; }
        mj-hierarchy-tree { display: block; height: 480px; }
        .mja-thread-error { display: flex; align-items: center; gap: 12px; color: var(--mj-status-error-text); font-size: 13px; }
        .mja-thread-note { margin: 0 0 8px; color: var(--mj-text-muted); font-size: 12px; }
    `]
})
export class ActivityHierarchyPanel extends BaseFormPanel<mjBizAppsCommonActivityEntity> implements OnInit, OnChanges {
    private readonly SETTING_KEY = 'mj.hierarchyTree.zoom.activities';
    private _treeConfig: HierarchyTreeConfig | null = null;
    private loadSequence = 0;

    public readonly MaxNodes = MAX_THREAD_NODES;
    public Nodes: Record<string, unknown>[] | null = null;
    public Truncated = false;
    public IsLoading = false;
    public LoadError: string | null = null;

    constructor(@Optional() private readonly cdr?: ChangeDetectorRef) {
        super();
    }

    /** Whether the open record has a parent or replies. Read from the record; costs no query. */
    public get InThread(): boolean {
        return !!this.Record?.IsSaved && IsActivityInThread(this.Record);
    }

    ngOnInit(): void {
        void this.LoadThread();
    }

    ngOnChanges(changes: SimpleChanges): void {
        if (changes['Record'] && !changes['Record'].isFirstChange()) {
            void this.LoadThread();
        }
    }

    public async LoadThread(): Promise<void> {
        const sequence = ++this.loadSequence;
        this.Nodes = null;
        this.LoadError = null;
        this._treeConfig = null;
        if (!this.InThread) {
            this.cdr?.markForCheck();
            return;
        }
        this.IsLoading = true;
        this.cdr?.markForCheck();
        try {
            const provider = this.FormComponent?.ProviderToUse ?? Metadata.Provider;
            const thread = await LoadActivityThread(this.Record, provider);
            if (sequence !== this.loadSequence) return;
            this.Nodes = ToThreadChartRows(thread.Nodes, formatThreadDate).map((row) => ({ ...row }));
            this.Truncated = thread.Truncated;
        } catch (err) {
            if (sequence !== this.loadSequence) return;
            this.LoadError = err instanceof Error ? err.message : String(err);
            LogError(`ActivityHierarchyPanel.LoadThread: failed for activity '${this.Record?.ID}'`, undefined, err);
        } finally {
            if (sequence === this.loadSequence) {
                this.IsLoading = false;
                this.cdr?.markForCheck();
            }
        }
    }

    public get persistedZoomLevel(): number | undefined {  // case-violation-ok-legacy-back-compat: Legacy public API (>14d) — preserved for backwards compatibility
        const raw = UserInfoEngine.Instance.GetSetting(this.SETTING_KEY);
        return raw ? parseFloat(raw) : undefined;
    }

    public onZoomChange(zoom: number): void {  // case-violation-ok-legacy-back-compat: Legacy public API (>14d) — preserved for backwards compatibility
        UserInfoEngine.Instance.SetSettingDebounced(this.SETTING_KEY, zoom.toFixed(2));
    }

    public onNavigate(event: FormNavigationEvent): void {  // case-violation-ok-legacy-back-compat: Legacy public API (>14d) — preserved for backwards compatibility
        if (this.FormComponent?.OnFormNavigate) {
            this.FormComponent.OnFormNavigate(event);
        }
    }

    /** Tree layout only: the rows come in through `Data`, so the tree runs no query of its own. */
    public get treeConfig(): HierarchyTreeConfig {  // case-violation-ok-legacy-back-compat: Legacy public API (>14d) — preserved for backwards compatibility
        if (!this._treeConfig) {
            this._treeConfig = {
                EntityName: 'MJ_BizApps_Common: Activities',
                ParentField: 'ParentID',
                NameField: 'Name',
                SubtitleField: 'ActivityType',
                DefaultIcon: 'fa-solid fa-calendar-days',
                DefaultColor: 'var(--mj-brand-primary)',
                ActiveRecordID: this.Record?.ID || undefined,
                Height: '100%',
                MinHeight: '400px',
                ShowSearch: true,
                ShowToolbar: true,
                Orientation: 'top-to-bottom'
            };
        }
        return this._treeConfig;
    }
}
