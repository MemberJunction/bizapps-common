import { ChangeDetectionStrategy, ChangeDetectorRef, Component, OnInit, inject } from '@angular/core';
import { CommonModule } from '@angular/common';
import { FormsModule } from '@angular/forms';
import type { EntityInfo } from '@memberjunction/core';
import type { MJUserViewEntityExtended } from '@memberjunction/core-entities';
import { EntityViewerModule, type EntityViewerConfig, type RecordOpenedEvent } from '@memberjunction/ng-entity-viewer';
import { MJButtonDirective } from '@memberjunction/ng-ui-components';
import { COMMON_ENTITIES } from '../data/entity-names';
import type { DirectoryOrganizationRow } from '../data/directory-types';
import { LoadOrganizationsDirectoryView } from '../data/directory-views';
import { OpenCommonRecord, OpenNewCommonRecord } from '../open-record';

@Component({
    selector: 'bizapps-common-organizations-page',
    standalone: true,
    imports: [CommonModule, FormsModule, MJButtonDirective, EntityViewerModule],
    changeDetection: ChangeDetectionStrategy.OnPush,
    template: `
        <div class="mjc-list">
            <header class="mjc-list__head">
                <div>
                    <h1>Organizations</h1>
                    <p>Companies, chapters, vendors, and every other party the rest of Biz Apps hang off.</p>
                </div>
                <button mjButton variant="primary" size="sm" type="button" (click)="NewOrganization()">
                    <i class="fa-solid fa-building" aria-hidden="true"></i> New organization
                </button>
            </header>
            <div class="mjc-list__toolbar">
                <input
                    class="mj-input"
                    type="search"
                    placeholder="Search by name, legal name, website domain, or exact email"
                    aria-label="Search"
                    [ngModel]="Search"
                    (ngModelChange)="Search = $event" />
            </div>
            <div class="mjc-viewer-host">
                @if (EntityInfo && View) {
                    <mj-entity-viewer
                        [Entity]="EntityInfo"
                        [ViewEntity]="View"
                        [FilterText]="Search"
                        [Config]="ViewerConfig"
                        [ShowRecycleBin]="false"
                        (RecordOpened)="OnOpened($event)">
                    </mj-entity-viewer>
                } @else {
                    <p class="mjc-list__muted">{{ EmptyText }}</p>
                }
            </div>
        </div>
    `,
    styles: [
        `
            :host { display: block; height: 100%; overflow: hidden; }
            .mjc-list { padding: var(--mj-space-6); display: flex; flex-direction: column; gap: var(--mj-space-4); height: 100%; box-sizing: border-box; }
            .mjc-list__head { display: flex; justify-content: space-between; gap: var(--mj-space-3); align-items: flex-start; flex-wrap: wrap; flex: none; }
            .mjc-list__head h1 { margin: 0; font-size: 1.25rem; }
            .mjc-list__head p { margin: 4px 0 0; color: var(--mj-text-muted); font-size: 0.8125rem; }
            .mjc-list__toolbar { display: flex; gap: var(--mj-space-3); align-items: center; flex: none; }
            .mjc-list__toolbar input { flex: 1; min-width: 0; }
            .mjc-list__muted { color: var(--mj-text-muted); font-size: 0.75rem; }
            .mjc-viewer-host { flex: 1; min-height: 0; }
        `,
    ],
})
export class CommonOrganizationsPageComponent implements OnInit {
    private readonly cdr = inject(ChangeDetectorRef);

    public Search = '';
    /**
     * The page has its own search box, so the viewer's built-in filter box is hidden: two boxes
     * that both filter the same grid read as two different searches (#542 item 11).
     */
    public readonly ViewerConfig: Partial<EntityViewerConfig> = { showFilter: false };
    public EntityInfo: EntityInfo | null = null;
    public View: MJUserViewEntityExtended | null = null;
    public EmptyText = 'Loading organizations…';

    public async ngOnInit(): Promise<void> {
        const loaded = await LoadOrganizationsDirectoryView();
        this.EntityInfo = loaded.entity;
        this.View = loaded.view;
        this.EmptyText = loaded.entity ? 'No organizations yet.' : 'Organization entity metadata is not loaded.';
        this.cdr.detectChanges();
    }

    public OnOpened(event: RecordOpenedEvent): void {
        const id = (event.compositeKey?.GetValueByFieldName('ID') ?? event.record?.['ID']) as string | undefined;
        OpenCommonRecord(COMMON_ENTITIES.Organization, id);
    }

    public NewOrganization(): void {
        OpenNewCommonRecord(COMMON_ENTITIES.Organization);
    }
}
