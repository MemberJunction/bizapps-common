import { ChangeDetectionStrategy, ChangeDetectorRef, Component, EventEmitter, Input, OnInit, Optional, Output } from '@angular/core';
import { CommonModule } from '@angular/common';
import { CompositeKey, IMetadataProvider, LogError, Metadata, RunView, UserInfo } from '@memberjunction/core';
import { IsValidUUID } from '@memberjunction/global';
import { UserInfoEngine } from '@memberjunction/core-entities';
import { BaseFormsModule, FormContext, FormNavigationEvent } from '@memberjunction/ng-base-forms';
import { LinkDirectivesModule } from '@memberjunction/ng-link-directives';
import {
    MJBadgeComponent,
    MJBadgeIconDirective,
    MJCardComponent,
    MJRowComponent,
    MJRowContentDirective,
} from '@memberjunction/ui-primitives-core/angular';
import type { PrimitiveTone } from '@memberjunction/ui-primitives-core/core';
import { mjBizAppsCommonPersonEntity } from '@mj-biz-apps/common-entities';
import { EscapeFilterValue } from '../../data/directory-stats';

/**
 * Presentational Person identity strip. Used by Common's header contribution
 * and composed by verticals (Orders) that last-win the same `header` key.
 */
@Component({
    standalone: true,
    changeDetection: ChangeDetectionStrategy.OnPush,
    selector: 'bizapps-person-identity',
    imports: [
        CommonModule,
        BaseFormsModule,
        LinkDirectivesModule,
        MJCardComponent,
        MJBadgeComponent,
        MJBadgeIconDirective,
        MJRowComponent,
        MJRowContentDirective,
    ],
    templateUrl: './person-identity.component.html',
    styleUrls: ['./identity-header.css'],
})
export class PersonIdentityComponent implements OnInit {
    @Input({ required: true }) Record!: mjBizAppsCommonPersonEntity;
    @Input() EditMode = false;
    @Input() FormContext?: FormContext;
    @Input() Provider?: IMetadataProvider;
    @Output() Navigate = new EventEmitter<FormNavigationEvent>();

    public Collapsed = false;
    public AllJobFunctions: string[] = [];
    public ShowAllFunctions = false;
    public LoadingFunctions = false;

    constructor(@Optional() private readonly cdr?: ChangeDetectorRef) {}

    public async ToggleAllFunctions(): Promise<void> {
        this.ShowAllFunctions = !this.ShowAllFunctions;
        const personId = this.Record?.ID?.trim() ?? '';
        if (!this.ShowAllFunctions || this.AllJobFunctions.length > 0 || !personId || !IsValidUUID(personId)) {
            this.cdr?.markForCheck();
            return;
        }
        const provider = this.Provider ?? Metadata.Provider;
        const currentUser = (provider as { CurrentUser?: UserInfo | null } | undefined)?.CurrentUser;
        if (!provider || !currentUser) {
            this.cdr?.markForCheck();
            return;
        }
        this.LoadingFunctions = true;
        this.cdr?.markForCheck();
        try {
            const rv = RunView.FromMetadataProvider(provider);
            const result = await rv.RunView<{ JobFunction: string }>({
                EntityName: 'MJ_BizApps_Common: Person Job Functions',
                Fields: ['JobFunction'],
                ExtraFilter: `PersonID = '${EscapeFilterValue(personId)}'`,
                OrderBy: 'Sequence ASC, JobFunction ASC',
                ResultType: 'simple',
                CacheLocal: false,
            });
            if (result.Success && result.Results) {
                this.AllJobFunctions = result.Results.map(r => r.JobFunction).filter(Boolean);
            } else if (!result.Success) {
                LogError(`PersonIdentity.ToggleAllFunctions: failed to load job functions for person '${personId}': ${result.ErrorMessage ?? 'unknown error'}`);
            }
        } catch (err) {
            LogError('PersonIdentity.ToggleAllFunctions: error loading job functions', undefined, err);
        } finally {
            this.LoadingFunctions = false;
            this.cdr?.markForCheck();
        }
    }

    public ngOnInit(): void {
        const raw = UserInfoEngine.Instance.GetSetting('mj.identityHeader.collapsed.person');
        if (raw) {
            try {
                this.Collapsed = JSON.parse(raw) === true;
            } catch {
                this.Collapsed = false;
            }
        }
    }

    public ToggleCollapsed(): void {
        this.Collapsed = !this.Collapsed;
        UserInfoEngine.Instance.SetSettingDebounced(
            'mj.identityHeader.collapsed.person',
            JSON.stringify(this.Collapsed),
        );
    }

    public get DisplayTitle(): string {
        return this.Record.CurrentJobTitle || this.Record.Title || '';
    }

    public get Initials(): string {
        const first = (this.Record.FirstName || '').trim();
        const last = (this.Record.LastName || '').trim();
        if (first && last) {
            return (first.charAt(0) + last.charAt(0)).toUpperCase();
        }
        const name = (this.Record.DisplayName || `${first} ${last}`).trim();
        const parts = name.split(/\s+/).filter(Boolean);
        if (parts.length === 0) {
            return '?';
        }
        if (parts.length === 1) {
            return parts[0].slice(0, 2).toUpperCase();
        }
        return (parts[0].charAt(0) + parts[parts.length - 1].charAt(0)).toUpperCase();
    }

    public get StatusTone(): 'success' | 'warning' | 'muted' {
        switch (this.Record.Status) {
            case 'Active':
                return 'success';
            case 'Deceased':
                return 'warning';
            default:
                return 'muted';
        }
    }

    public get PrimitiveStatusTone(): PrimitiveTone {
        switch (this.StatusTone) {
            case 'success':
                return 'success';
            case 'warning':
                return 'warning';
            default:
                return 'neutral';
        }
    }

    public get LocationLine(): string {
        const bits = [
            this.Record.PrimaryAddressCity,
            this.Record.PrimaryAddressState,
            this.Record.PrimaryAddressCountry,
        ].filter((v): v is string => !!v && v.trim().length > 0);
        return bits.join(', ');
    }

    public get PreferredDiffers(): boolean {
        const preferred = (this.Record.PreferredName || '').trim();
        if (!preferred) {
            return false;
        }
        return preferred.toLowerCase() !== (this.Record.FirstName || '').trim().toLowerCase();
    }

    public OnOrgClick(event: MouseEvent): void {
        const id = this.Record.CurrentOrganizationID;
        if (!id) {
            return;
        }
        event.preventDefault();
        this.Navigate.emit({
            Kind: 'record',
            EntityName: 'MJ_BizApps_Common: Organizations',
            PrimaryKey: CompositeKey.FromKeyValuePair('ID', id),
            OpenInNewTab: event.ctrlKey || event.metaKey,
        });
    }

    public OnPhotoError(event: Event): void {
        const img = event.target;
        if (img instanceof HTMLImageElement) {
            img.style.display = 'none';
        }
    }
}
