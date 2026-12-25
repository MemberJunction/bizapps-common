import { ChangeDetectorRef, Directive, EventEmitter, Input, Output, inject } from '@angular/core';
import { CompositeKey, Metadata, type IMetadataProvider, type UserInfo } from '@memberjunction/core';
import { UserInfoEngine } from '@memberjunction/core-entities';
import {
    BaseDashboardPart,
    type CompiledWidgetComponentInstance,
    type WidgetDiscoveryMetadata,
} from '@memberjunction/ng-dashboard-viewer';
import { NavigationService } from '@memberjunction/ng-shared';
import type { PrimitiveTone } from '@memberjunction/ui-primitives-core/core';

/**
 * Host contract types derived directly from {@link CompiledWidgetComponentInstance.WidgetHostProps}
 * exported by `@memberjunction/ng-dashboard-viewer`.
 */
export type CommonWidgetHostProps = NonNullable<CompiledWidgetComponentInstance['WidgetHostProps']>;
export type CommonWidgetStandardSurface = CommonWidgetHostProps['surface'];
export type CommonWidgetSurface = CommonWidgetStandardSurface | 'mobile';
export type CommonWidgetSizeClass = CommonWidgetHostProps['sizeClass'];
export type CommonWidgetStandardSizeClass = Extract<
    CommonWidgetSizeClass,
    'sm' | 'md' | 'lg' | 'wide' | 'tall'
>;
export type CommonWidgetHostContext = CommonWidgetHostProps['hostContext'];
export type CommonWidgetJsonObject = Parameters<CommonWidgetHostProps['onSaveUserSettings']>[0];
export type CommonWidgetJsonValue = CommonWidgetJsonObject[string];
export type CommonWidgetSettingsSchema = NonNullable<CommonWidgetHostProps['settingsSchema']>;
export type CommonWidgetOpenRecordRequest = Parameters<CommonWidgetHostProps['onOpenRecord']>[0];
export type CommonWidgetInvokeActionRequest = Parameters<CommonWidgetHostProps['onInvokeAction']>[0];
export type CommonWidgetInvokeActionResult = Awaited<
    ReturnType<CommonWidgetHostProps['onInvokeAction']>
>;
export type CommonWidgetNotifyRequest = Parameters<CommonWidgetHostProps['onNotify']>[0];
export type CommonPrimitiveTone = PrimitiveTone;

/** Canonical source application identifier for BizApps Common discovery metadata. */
export const COMMON_WIDGET_SOURCE_APP = 'Common' as const;

/** Default category label for BizApps Common pluggable widgets. */
export const COMMON_WIDGET_CATEGORY = 'Directory & Activity' as const;

/** Built-in vector icon names supported by `@memberjunction/ui-primitives-core/angular` `<mj-icon>`. */
export type CommonPrimitiveIconName =
    | 'circle'
    | 'check'
    | 'info'
    | 'alert-triangle'
    | 'arrow-up'
    | 'arrow-down'
    | 'minus'
    | 'chart-line'
    | 'activity'
    | 'user';

/**
 * Extended discovery metadata exposed on compiled BizApps Common dashboard widgets.
 * Satisfies MJ's canonical {@link WidgetDiscoveryMetadata} for `DiscoverCompiledWidgets`
 * while providing catalog fields (`id`, `title`, `description`, `category`, `icon`,
 * `kind`, `classRegistrationKey`, `supportedSurfaces`, `defaultSpan`, and `sourceApp`).
 */
export interface CommonWidgetDiscoveryMetadata  // case-violation-ok-legacy-back-compat: Legacy exported type contract (>14d) — renaming breaks consumers
    extends Omit<WidgetDiscoveryMetadata, 'SupportedSurfaces'> {
    readonly SupportedSurfaces: readonly CommonWidgetSurface[];
    readonly id: string;
    readonly title: string;
    readonly description: string;
    readonly category: string;
    readonly icon: string;
    readonly kind: 'compiled-angular';
    readonly classRegistrationKey: string;
    readonly supportedSurfaces: readonly CommonWidgetSurface[];
    readonly defaultSizeClass: CommonWidgetStandardSizeClass;
    readonly defaultSpan: {
        readonly colSpan: number;
        readonly rowSpan: number;
    };
    readonly sourceApp: typeof COMMON_WIDGET_SOURCE_APP;
}

/** Clamps a numeric setting into an integer within `[min, max]`. */
export function clampBoundedInteger(  // case-violation-ok-legacy-back-compat: Legacy public API (>14d) — preserved for backwards compatibility
    value: number | undefined,
    fallback: number,
    min: number,
    max: number,
): number {
    if (typeof value !== 'number' || !Number.isFinite(value)) {
        return fallback;
    }
    const floored = Math.floor(value);
    return Math.max(min, Math.min(floored, max));
}

/** Strips Markdown syntax so card and row excerpts always render clean plain text. */
export function stripMarkdownPreview(raw: string | null | undefined): string {  // case-violation-ok-legacy-back-compat: Legacy public API (>14d) — preserved for backwards compatibility
    if (!raw) return '';
    return raw
        .replace(/```[\s\S]*?```/g, ' ')
        .replace(/`([^`]+)`/g, '$1')
        .replace(/!\[([^\]]*)\]\([^)]*\)/g, '$1')
        .replace(/\[([^\]]+)\]\([^)]*\)/g, '$1')
        .replace(/^#{1,6}\s+/gm, '')
        .replace(/[*_~>-]{1,3}/g, ' ')
        .replace(/\s+/g, ' ')
        .trim();
}

/** Parses a `Date` or ISO timestamp string to epoch milliseconds, returning `0` when absent or invalid. */
export function parseTimestampMs(raw: Date | string | null | undefined): number {  // case-violation-ok-legacy-back-compat: Legacy public API (>14d) — preserved for backwards compatibility
    if (raw instanceof Date) {
        const ms = raw.getTime();
        return Number.isFinite(ms) ? ms : 0;
    }
    if (typeof raw === 'string' && raw.trim().length > 0) {
        const ms = new Date(raw).getTime();
        return Number.isFinite(ms) ? ms : 0;
    }
    return 0;
}

/** Formats an epoch timestamp (ms) into a concise relative label (e.g., `Just now`, `5m ago`, `2h ago`, `Nov 29`). */
export function formatRelativeTime(timestampMs: number, nowMs: number = Date.now()): string {  // case-violation-ok-legacy-back-compat: Legacy public API (>14d) — preserved for backwards compatibility
    if (timestampMs <= 0) {
        return 'Recently';
    }
    const diffMs = Math.max(0, nowMs - timestampMs);
    const diffMinutes = Math.floor(diffMs / 60_000);
    if (diffMinutes < 1) {
        return 'Just now';
    }
    if (diffMinutes < 60) {
        return `${diffMinutes}m ago`;
    }
    const diffHours = Math.floor(diffMinutes / 60);
    if (diffHours < 24) {
        return `${diffHours}h ago`;
    }
    const diffDays = Math.floor(diffHours / 24);
    if (diffDays < 30) {
        return `${diffDays}d ago`;
    }
    return new Date(timestampMs).toLocaleDateString('en-US', {
        month: 'short',
        day: 'numeric',
        timeZone: 'UTC',
    });
}

function readJsonObjectProp(
    source: CommonWidgetJsonObject | Readonly<CommonWidgetJsonObject> | null | undefined,
    key: string,
): CommonWidgetJsonValue | undefined {
    if (!source || typeof source !== 'object' || Array.isArray(source)) {
        return undefined;
    }
    return Object.prototype.hasOwnProperty.call(source, key) ? source[key] : undefined;
}

/**
 * Shared abstract base class for compiled BizApps Common `BaseDashboardPart` widgets.
 * Encapsulates `WidgetHostProps` surface/size adaptation, `UserInfoEngine` preference persistence,
 * metadata provider & RLS entity permission checks, and upward record-open intents.
 */
@Directive()
export abstract class BaseCommonWidgetComponent
    extends BaseDashboardPart
    implements CompiledWidgetComponentInstance
{
    @Input() public WidgetHostProps: CommonWidgetHostProps | null = null;
    @Input() public UserStateScope: string | null = null;
    @Output() public UserSettingsChanged: EventEmitter<CommonWidgetJsonObject> = new EventEmitter<CommonWidgetJsonObject>();

    protected readonly navigationService = inject(NavigationService, { optional: true });
    protected isDestroyed = false;
    private hasInitialized = false;

    constructor(cdr: ChangeDetectorRef) {
        super(cdr);
    }

    /** Active host surface (`home`, `dashboard`, `mobile`, `tray`, `desktop-widget`, `companion`). */
    public get ActiveSurface(): CommonWidgetSurface {
        const hostSurface = this.WidgetHostProps?.surface;
        if (hostSurface) {
            return hostSurface;
        }
        const rawConfig = this.Panel?.config?.['surface'];
        if (
            rawConfig === 'home' ||
            rawConfig === 'dashboard' ||
            rawConfig === 'tray' ||
            rawConfig === 'desktop-widget' ||
            rawConfig === 'companion' ||
            rawConfig === 'mobile'
        ) {
            return rawConfig;
        }
        return 'dashboard';
    }

    /** Active layout size class supplied by the host or panel config. */
    public get ActiveSizeClass(): CommonWidgetSizeClass {
        return this.WidgetHostProps?.sizeClass ?? 'md';
    }

    /** True when hosted in a compact rail (`tray`, `mobile`, `companion`, `sm`, or host `isCompact`). */
    public get IsCompactSurface(): boolean {
        const surface = this.ActiveSurface;
        return (
            Boolean(this.WidgetHostProps?.hostContext?.isCompact) ||
            surface === 'tray' ||
            surface === 'mobile' ||
            surface === 'companion' ||
            this.ActiveSizeClass === 'sm'
        );
    }

    protected override initialize(): void {
        this.hasInitialized = true;
        queueMicrotask(() => {
            if (!this.isDestroyed) {
                void this.loadContent();
            }
        });
    }

    protected override onPanelChanged(): void {
        if (this.hasInitialized && !this.isDestroyed && this.Panel) {
            void this.loadContent();
        }
    }

    protected override cleanup(): void {
        this.isDestroyed = true;
    }

    protected resolveProvider(): IMetadataProvider | null {
        return this.ProviderToUse ?? Metadata.Provider ?? null;
    }

    protected canReadEntity(
        provider: IMetadataProvider,
        entityName: string,
        user: UserInfo | undefined,
    ): boolean {
        const entityInfo = provider.EntityByName(entityName);
        if (!entityInfo) {
            return false;
        }
        if (!user) {
            return true;
        }
        return entityInfo.GetUserPermisions(user)?.CanRead === true;
    }

    protected readPanelConfigProps(): CommonWidgetJsonObject | null {
        const raw = this.Panel?.config?.['props'];
        if (raw && typeof raw === 'object' && !Array.isArray(raw)) {
            return raw as CommonWidgetJsonObject;
        }
        return null;
    }

    protected readPersistedUserSettings(): CommonWidgetJsonObject | null {
        if (!this.UserStateScope) {
            return null;
        }
        try {
            const raw = UserInfoEngine.Instance?.GetSetting(this.UserStateScope);
            if (!raw || typeof raw !== 'string') {
                return null;
            }
            const parsed: CommonWidgetJsonValue = JSON.parse(raw);
            if (parsed && typeof parsed === 'object' && !Array.isArray(parsed)) {
                return parsed as CommonWidgetJsonObject;
            }
            return null;
        } catch {
            return null;
        }
    }

    protected readSettingInt(
        key: string,
        defaultValue: number,
        inputFallback: number,
        min: number,
        max: number,
    ): number {
        const hostVal = readJsonObjectProp(this.WidgetHostProps?.userSettings, key);
        if (typeof hostVal === 'number' && Number.isFinite(hostVal)) {
            return clampBoundedInteger(hostVal, defaultValue, min, max);
        }
        const persistedVal = readJsonObjectProp(this.readPersistedUserSettings(), key);
        if (typeof persistedVal === 'number' && Number.isFinite(persistedVal)) {
            return clampBoundedInteger(persistedVal, defaultValue, min, max);
        }
        const propVal = readJsonObjectProp(this.readPanelConfigProps(), key);
        if (typeof propVal === 'number' && Number.isFinite(propVal)) {
            return clampBoundedInteger(propVal, defaultValue, min, max);
        }
        return clampBoundedInteger(inputFallback, defaultValue, min, max);
    }

    protected readSettingString(
        key: string,
        inputFallback: string | null | undefined,
        defaultValue: string,
    ): string {
        const hostVal = readJsonObjectProp(this.WidgetHostProps?.userSettings, key);
        if (typeof hostVal === 'string' && hostVal.trim().length > 0) {
            return hostVal.trim();
        }
        const persistedVal = readJsonObjectProp(this.readPersistedUserSettings(), key);
        if (typeof persistedVal === 'string' && persistedVal.trim().length > 0) {
            return persistedVal.trim();
        }
        const propVal = readJsonObjectProp(this.readPanelConfigProps(), key);
        if (typeof propVal === 'string' && propVal.trim().length > 0) {
            return propVal.trim();
        }
        if (typeof inputFallback === 'string' && inputFallback.trim().length > 0) {
            return inputFallback.trim();
        }
        return defaultValue;
    }

    protected saveWidgetUserSetting(key: string, value: CommonWidgetJsonValue): void {
        const current: CommonWidgetJsonObject = {
            ...(this.WidgetHostProps?.userSettings ?? this.readPersistedUserSettings() ?? {}),
            [key]: value,
        };
        if (this.WidgetHostProps?.onSaveUserSettings) {
            void this.WidgetHostProps.onSaveUserSettings(current);
        } else if (this.UserStateScope) {
            try {
                UserInfoEngine.Instance?.SetSettingDebounced(
                    this.UserStateScope,
                    JSON.stringify(current),
                );
            } catch {
                // Ignore if UserInfoEngine is uninitialized in test or standalone host contexts.
            }
        }
        this.UserSettingsChanged.emit(current);
    }

    protected openEntityRecord(entityName: string, recordId: string): void {
        const cleanId = recordId.trim();
        if (!cleanId) {
            return;
        }
        if (this.WidgetHostProps?.onOpenRecord) {
            void this.WidgetHostProps.onOpenRecord({
                entityName,
                primaryKey: { ID: cleanId },
            });
            return;
        }
        this.navigationService?.OpenEntityRecord(entityName, CompositeKey.FromID(cleanId));
    }

    protected setLoading(loading: boolean): void {
        this.IsLoading = loading;
        this.cdr.markForCheck();
    }

    protected setError(message: string | null): void {
        this.ErrorMessage = message;
        this.IsLoading = false;
        this.cdr.markForCheck();
    }

    protected emitDataChanged(data: CommonWidgetJsonObject | object): void {
        if (this.Panel) {
            this.DataChanged.emit({
                Panel: this.Panel,
                Data: data,
            });
        }
        this.cdr.markForCheck();
    }
}
