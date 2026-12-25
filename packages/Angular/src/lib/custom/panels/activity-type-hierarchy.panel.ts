import { Component, ChangeDetectionStrategy } from '@angular/core';
import { CommonModule } from '@angular/common';
import { RegisterClassEx, UUIDsEqual } from '@memberjunction/global';
import { BaseFormPanel, BaseFormsModule, FormNavigationEvent } from '@memberjunction/ng-base-forms';
import { HierarchyTreeComponent, HierarchyTreeConfig } from '@memberjunction/ng-hierarchy-tree';
import { UserInfoEngine } from '@memberjunction/core-entities';
import { mjBizAppsCommonActivityTypeEntity } from '@mj-biz-apps/common-entities';

/**
 * Visual Activity Type Hierarchy Tree Panel.
 *
 * Attaches to `MJ_BizApps_Common: Activity Types` and renders an interactive
 * taxonomy hierarchy tree powered by `@memberjunction/ng-hierarchy-tree`.
 */
@RegisterClassEx(BaseFormPanel, {
    key: 'form-panel:ActivityTypes:hierarchy',
    metadata: {
        entity: 'MJ_BizApps_Common: Activity Types',
        slot: 'after-related',
        sortKey: 40,
        relatedEntity: 'MJ_BizApps_Common: Activity Types',
        relatedJoinField: 'ParentID',
        // The tree shows the whole lineage (ancestors + siblings), not just children,
        // so a child-row count would mislead: no badge, never hidden.
        count: false,
    }
})
@Component({
    selector: 'bizapps-activity-type-hierarchy-panel',
    standalone: true,
    imports: [CommonModule, BaseFormsModule, HierarchyTreeComponent],
    changeDetection: ChangeDetectionStrategy.OnPush,
    template: `
        <mj-collapsible-panel
            SectionKey="activityTypeHierarchy"
            SectionName="Hierarchy"
            Icon="fa-solid fa-chart-line"
            Variant="related-entity"
            [Form]="FormComponent"
            [FormContext]="FormContext"
            [DefaultExpanded]="true">
            @if (Record.IsSaved) {
                <mj-hierarchy-tree
                    [Config]="treeConfig"
                    [ZoomLevel]="persistedZoomLevel"
                    (ZoomChange)="onZoomChange($event)"
                    (Navigate)="onNavigate($event)">
                </mj-hierarchy-tree>
            }
        </mj-collapsible-panel>
    `,
    styles: [`
        :host {
            display: flex;
            flex-direction: column;
            width: 100%;
            height: 100%;
            min-height: 640px;
            min-height: calc(100vh - 280px);
            flex: 1;
            margin-bottom: 20px;
        }
    `]
})
export class ActivityTypeHierarchyPanel extends BaseFormPanel<mjBizAppsCommonActivityTypeEntity> {
    private readonly SETTING_KEY = 'mj.hierarchyTree.zoom.activity_types';
    private _treeConfig: HierarchyTreeConfig | null = null;
    private _cachedRecordId: string | null = null;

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

    public get treeConfig(): HierarchyTreeConfig {  // case-violation-ok-legacy-back-compat: Legacy public API (>14d) — preserved for backwards compatibility
        const recId = this.Record?.ID || null;
        if (!this._treeConfig || !UUIDsEqual(this._cachedRecordId, recId)) {
            this._cachedRecordId = recId;
            this._treeConfig = {
                EntityName: 'MJ_BizApps_Common: Activity Types',
                ParentField: 'ParentID',
                SubtitleField: 'Description',
                DefaultIcon: 'fa-solid fa-chart-line',
                DefaultColor: 'var(--mj-brand-accent)',
                ActiveRecordID: recId || undefined,
                Height: '100%',
                MinHeight: '640px',
                ShowSearch: true,
                ShowToolbar: true,
                Orientation: 'top-to-bottom'
            };
        }
        return this._treeConfig;
    }
}
