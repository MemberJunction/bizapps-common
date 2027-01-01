import '@angular/compiler';
import { getTestBed, TestBed } from '@angular/core/testing';
import { BrowserTestingModule, platformBrowserTesting } from '@angular/platform-browser/testing';
import { afterEach } from 'vitest';

type DecoratorMetadataKey = string | symbol;
type DecoratorMetadataValue = object | readonly (object | undefined)[] | undefined;
type ClassDecoratorFn = (target: object) => void;

interface ReflectWithMetadata {
    metadata?: (key: DecoratorMetadataKey, value: DecoratorMetadataValue) => ClassDecoratorFn;
    getOwnMetadata?: (key: DecoratorMetadataKey, target: object) => DecoratorMetadataValue;
}

/**
 * Installs minimal Reflect metadata hooks when absent so Angular's JIT
 * ReflectionCapabilities can read TypeScript's `design:paramtypes` metadata
 * for components that use constructor dependency injection.
 */
function ensureReflectMetadata(): void {
    const reflectObj = Reflect as ReflectWithMetadata;
    if (typeof reflectObj.metadata === 'function' && typeof reflectObj.getOwnMetadata === 'function') {
        return;
    }

    const store = new WeakMap<object, Map<DecoratorMetadataKey, DecoratorMetadataValue>>();

    reflectObj.metadata = (key: DecoratorMetadataKey, value: DecoratorMetadataValue): ClassDecoratorFn => {
        return (target: object): void => {
            let entries = store.get(target);
            if (!entries) {
                entries = new Map<DecoratorMetadataKey, DecoratorMetadataValue>();
                store.set(target, entries);
            }
            entries.set(key, value);
        };
    };

    reflectObj.getOwnMetadata = (key: DecoratorMetadataKey, target: object): DecoratorMetadataValue => {
        return store.get(target)?.get(key);
    };
}

ensureReflectMetadata();

const testBed = getTestBed();
if (!testBed.platform) {
    testBed.initTestEnvironment(
        BrowserTestingModule,
        platformBrowserTesting(),
    );
}

afterEach(() => {
    TestBed.resetTestingModule();
});
