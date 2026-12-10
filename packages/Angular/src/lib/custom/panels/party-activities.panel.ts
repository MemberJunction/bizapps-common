import {
    ChangeDetectionStrategy,
    ChangeDetectorRef,
    Component,
    EventEmitter,
    Input,
    OnChanges,
    Optional,
    Output,
    SimpleChanges,
} from '@angular/core';
import { CommonModule } from '@angular/common';
import { CompositeKey, LogError, Metadata, type IMetadataProvider } from '@memberjunction/core';
import { IsValidUUID, RegisterClassEx } from '@memberjunction/global';
import { BaseFormPanel, BaseFormsModule, type FormNavigationEvent } from '@memberjunction/ng-base-forms';
import { SharedGenericModule } from '@memberjunction/ng-shared-generic';
import type { mjBizAppsCommonOrganizationEntity, mjBizAppsCommonPersonEntity } from '@mj-biz-apps/common-entities';
import { COMMON_ENTITIES } from '../../data/entity-names';
import { LoadPartyActivityIDs, LoadPartyActivityPage, type PartyActivityRow } from '../../data/party-activities';

// ResourceGuard: most linked activities listed for one record; the newest links win. Bounds the `ID IN (...)` read.
export const PARTY_ACTIVITY_LINK_CAP = 500;
// UX: activities per page in a record's Activities section.
const PAGE_SIZE = 25;

/**
 * The activities a person or organization is linked to (#542 item 12): synced mail, calls and
 * meetings where the record is a participant or what the activity is about. Rendered inside the
 * Organization and Person form panels below.
 */
@Component({
    selector: 'bizapps-party-activities',
    standalone: true,
    imports: [CommonModule, SharedGenericModule],
    changeDetection: ChangeDetectionStrategy.OnPush,
    template: `
        @if (IsLoading) {
            <mj-loading text="Loading activities…" size="small"></mj-loading>
        } @else if (LoadError) {
            <div class="mjc-pa__error" role="alert">
                <span>Couldn't load activities. {{ LoadError }}</span>
                <button type="button" class="mjc-pa__btn" (click)="Reload()">Retry</button>
            </div>
        } @else if (Rows.length === 0) {
            <p class="mjc-pa__muted">No activities are linked to this record yet.</p>
        } @else {
            <ul class="mjc-pa__list">
                @for (row of Rows; track row.ID) {
                    <li>
                        <button type="button" class="mjc-pa__row" (click)="Open(row)">
                            <i [class]="IconFor(row.ActivityType)" aria-hidden="true"></i>
                            <span class="mjc-pa__title">{{ row.Title || 'Untitled activity' }}</span>
                            @if (row.Visibility === 'Private') {
                                <span class="mjc-pa__tag">Private</span>
                            }
                            <span class="mjc-pa__meta">{{ row.ActivityType }} · {{ row.Direction }}</span>
                            <span class="mjc-pa__date">{{ row.StartedAt | date: 'mediumDate' }}</span>
                        </button>
                    </li>
                }
            </ul>
            <div class="mjc-pa__foot">
                <span class="mjc-pa__muted">
                    Showing {{ Rows.length | number }} of {{ Total | number }}@if (Capped) {, from the {{ Cap | number }} most recently linked}
                </span>
                @if (LoadMoreError) {
                    <span class="mjc-pa__more-error" role="alert">Couldn't load more: {{ LoadMoreError }}</span>
                }
                @if (Rows.length < Total) {
                    <button type="button" class="mjc-pa__btn" [disabled]="IsLoadingMore" (click)="LoadMore()">
                        {{ IsLoadingMore ? 'Loading…' : (LoadMoreError ? 'Try again' : 'Load more') }}
                    </button>
                }
            </div>
        }
    `,
    styles: [`
        :host { display: block; }
        .mjc-pa__list { list-style: none; margin: 0; padding: 0; display: flex; flex-direction: column; }
        .mjc-pa__row {
            display: grid;
            grid-template-columns: 20px minmax(0, 1fr) auto auto auto;
            align-items: center;
            gap: 10px;
            width: 100%;
            padding: 8px 6px;
            border: none;
            border-bottom: 1px solid var(--mj-border-subtle);
            background: none;
            color: var(--mj-text-primary);
            font: inherit;
            font-size: 13px;
            text-align: left;
            cursor: pointer;
        }
        .mjc-pa__row:hover { background: var(--mj-bg-surface-hover); }
        .mjc-pa__row i { color: var(--mj-text-muted); }
        .mjc-pa__title { overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
        .mjc-pa__tag {
            font-size: 11px;
            padding: 1px 6px;
            border-radius: 999px;
            background: var(--mj-bg-surface-sunken);
            color: var(--mj-text-secondary);
        }
        .mjc-pa__meta, .mjc-pa__date, .mjc-pa__muted { color: var(--mj-text-muted); font-size: 12px; white-space: nowrap; }
        .mjc-pa__more-error { color: var(--mj-status-error-text); font-size: 12px; }
        .mjc-pa__foot { display: flex; align-items: center; justify-content: space-between; gap: 12px; padding-top: 10px; }
        .mjc-pa__error { display: flex; align-items: center; gap: 12px; color: var(--mj-status-error-text); font-size: 13px; }
        .mjc-pa__btn {
            border: 1px solid var(--mj-border-default);
            background: var(--mj-bg-surface);
            color: var(--mj-text-primary);
            border-radius: 6px;
            padding: 3px 12px;
            font-size: 12px;
            cursor: pointer;
        }
        @media (max-width: 640px) {
            .mjc-pa__row { grid-template-columns: 20px minmax(0, 1fr) auto; }
            .mjc-pa__meta, .mjc-pa__tag { display: none; }
        }
    `],
})
export class PartyActivitiesComponent implements OnChanges {
    @Input() public EntityName = '';
    @Input() public RecordID: string | null = null;
    @Input() public Provider?: IMetadataProvider;
    /** The total the user can see, for the section's badge; -1 while unknown or on error. */
    @Output() public TotalChange = new EventEmitter<number>();
    /** A row click, for the host form's `OnFormNavigate`, as every other form panel opens records. */
    @Output() public Navigate = new EventEmitter<FormNavigationEvent>();

    public readonly Cap = PARTY_ACTIVITY_LINK_CAP;
    public Rows: PartyActivityRow[] = [];
    public Total = 0;
    public Capped = false;
    public IsLoading = false;
    public IsLoadingMore = false;
    /** A failed Load more keeps the rows already shown; only the next page is reported as failed. */
    public LoadMoreError: string | null = null;
    public LoadError: string | null = null;
    private ids: string[] = [];
    private loadSequence = 0;

    constructor(@Optional() private readonly cdr?: ChangeDetectorRef) {}

    ngOnChanges(changes: SimpleChanges): void {
        if (changes['EntityName'] || changes['RecordID']) {
            void this.Reload();
        }
    }

    public async Reload(): Promise<void> {
        const sequence = ++this.loadSequence;
        this.Rows = [];
        this.Total = 0;
        this.LoadError = null;
        this.LoadMoreError = null;
        // A Load more of the previous record may still be in flight; its result is dropped.
        this.IsLoadingMore = false;
        if (!this.EntityName || !this.RecordID || !IsValidUUID(this.RecordID)) {
            this.cdr?.markForCheck();
            return;
        }
        this.IsLoading = true;
        this.cdr?.markForCheck();
        try {
            const linked = await LoadPartyActivityIDs(this.EntityName, this.RecordID, PARTY_ACTIVITY_LINK_CAP, this.provider);
            const page = await LoadPartyActivityPage(linked.IDs, 0, PAGE_SIZE, this.provider);
            if (sequence !== this.loadSequence) return;
            this.ids = linked.IDs;
            this.Capped = linked.Capped;
            this.Rows = page.Rows;
            this.Total = page.Total;
            this.TotalChange.emit(this.Total);
        } catch (err) {
            if (sequence !== this.loadSequence) return;
            this.LoadError = err instanceof Error ? err.message : String(err);
            this.TotalChange.emit(-1);
            LogError(`PartyActivities: failed for ${this.EntityName} '${this.RecordID}'`, undefined, err);
        } finally {
            if (sequence === this.loadSequence) {
                this.IsLoading = false;
                this.cdr?.markForCheck();
            }
        }
    }

    public async LoadMore(): Promise<void> {
        if (this.IsLoadingMore) return;
        const sequence = this.loadSequence;
        this.IsLoadingMore = true;
        this.LoadMoreError = null;
        this.cdr?.markForCheck();
        try {
            const page = await LoadPartyActivityPage(this.ids, this.Rows.length, PAGE_SIZE, this.provider);
            if (sequence !== this.loadSequence) return;
            this.Rows = [...this.Rows, ...page.Rows];
            // Activities can be withdrawn or deleted between pages: an empty page ends the list,
            // and the newest total replaces the first one, so Load more never sticks.
            this.Total = page.Rows.length === 0 ? this.Rows.length : Math.max(page.Total, this.Rows.length);
            this.TotalChange.emit(this.Total);
        } catch (err) {
            if (sequence !== this.loadSequence) return;
            this.LoadMoreError = err instanceof Error ? err.message : String(err);
            LogError(`PartyActivities.LoadMore: failed for ${this.EntityName} '${this.RecordID}'`, undefined, err);
        } finally {
            if (sequence === this.loadSequence) {
                this.IsLoadingMore = false;
                this.cdr?.markForCheck();
            }
        }
    }

    public Open(row: PartyActivityRow): void {
        this.Navigate.emit({ Kind: 'record', EntityName: COMMON_ENTITIES.Activity, PrimaryKey: CompositeKey.FromID(row.ID) });
    }

    public IconFor(type: string | null): string {
        const lower = (type ?? '').toLowerCase();
        if (lower.includes('call') || lower.includes('phone')) return 'fa-solid fa-phone';
        if (lower.includes('meet')) return 'fa-solid fa-calendar-check';
        if (lower.includes('mail')) return 'fa-solid fa-envelope';
        if (lower.includes('note')) return 'fa-solid fa-note-sticky';
        return 'fa-solid fa-bolt';
    }

    private get provider(): IMetadataProvider {
        return this.Provider ?? Metadata.Provider;
    }
}

const PANEL_TEMPLATE = `
    <mj-collapsible-panel
        SectionKey="activities"
        SectionName="Activities"
        Icon="fa-solid fa-bolt"
        [Form]="FormComponent"
        [FormContext]="FormContext"
        [BadgeCount]="BadgeCount"
        [DefaultExpanded]="true">
        @if (!Record.IsSaved) {
            <p class="mjc-pa-note">Save the record to see its activities.</p>
        } @else {
            <bizapps-party-activities
                [EntityName]="EntityName"
                [RecordID]="Record.ID"
                [Provider]="FormComponent.ProviderToUse"
                (TotalChange)="OnTotal($event)"
                (Navigate)="FormComponent.OnFormNavigate($event)" />
        }
    </mj-collapsible-panel>
`;
const PANEL_STYLES = [`
    :host { display: block; width: 100%; margin-bottom: var(--mj-space-4, 16px); }
    .mjc-pa-note { color: var(--mj-text-muted); font-size: 13px; margin: 0; }
`];

/** Organization form **Activities** section. */
@RegisterClassEx(BaseFormPanel, {
    key: 'form-panel:Organizations:activities',
    metadata: { entity: COMMON_ENTITIES.Organization, slot: 'after-fields', sortKey: 85, contributionKey: 'activities' },
})
@Component({
    selector: 'bizapps-organization-activities-panel',
    standalone: true,
    imports: [CommonModule, BaseFormsModule, PartyActivitiesComponent],
    changeDetection: ChangeDetectionStrategy.OnPush,
    template: PANEL_TEMPLATE,
    styles: PANEL_STYLES,
})
export class OrganizationActivitiesPanel extends BaseFormPanel<mjBizAppsCommonOrganizationEntity> {
    public readonly EntityName = COMMON_ENTITIES.Organization;
    public BadgeCount: number | undefined = undefined;

    constructor(@Optional() private readonly cdr?: ChangeDetectorRef) {
        super();
    }

    public OnTotal(total: number): void {
        this.BadgeCount = total >= 0 ? total : undefined;
        this.cdr?.markForCheck();
    }
}

/** Person form **Activities** section. */
@RegisterClassEx(BaseFormPanel, {
    key: 'form-panel:People:activities',
    metadata: { entity: COMMON_ENTITIES.Person, slot: 'after-fields', sortKey: 85, contributionKey: 'activities' },
})
@Component({
    selector: 'bizapps-person-activities-panel',
    standalone: true,
    imports: [CommonModule, BaseFormsModule, PartyActivitiesComponent],
    changeDetection: ChangeDetectionStrategy.OnPush,
    template: PANEL_TEMPLATE,
    styles: PANEL_STYLES,
})
export class PersonActivitiesPanel extends BaseFormPanel<mjBizAppsCommonPersonEntity> {
    public readonly EntityName = COMMON_ENTITIES.Person;
    public BadgeCount: number | undefined = undefined;

    constructor(@Optional() private readonly cdr?: ChangeDetectorRef) {
        super();
    }

    public OnTotal(total: number): void {
        this.BadgeCount = total >= 0 ? total : undefined;
        this.cdr?.markForCheck();
    }
}
