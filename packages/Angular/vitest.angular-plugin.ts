import { existsSync, readFileSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import ts from 'typescript';
import type { Plugin } from 'vitest/config';

interface TextReplacement {
    start: number;
    end: number;
    text: string;
}

const ANGULAR_DECORATOR_PATTERN = /@(Component|Directive|Injectable|Pipe|NgModule)\s*\(/;

function readExternalAsset(baseDir: string, relativePath: string, ownerFile: string, watchFile: (file: string) => void): string {
    const resolvedPath = resolve(baseDir, relativePath);
    if (!existsSync(resolvedPath)) {
        throw new Error(`Angular DOM test plugin: missing asset "${relativePath}" referenced by ${ownerFile} (resolved to ${resolvedPath})`);
    }
    watchFile(resolvedPath);
    return readFileSync(resolvedPath, 'utf8');
}

function getPropertyNameText(name: ts.PropertyName): string | null {
    if (ts.isIdentifier(name) || ts.isStringLiteral(name)) {
        return name.text;
    }
    return null;
}

function isComponentDecorator(decorator: ts.Decorator): ts.ObjectLiteralExpression | null {
    const expr = decorator.expression;
    if (!ts.isCallExpression(expr)) return null;

    const callee = expr.expression;
    const isComponentCall =
        (ts.isIdentifier(callee) && callee.text === 'Component') ||
        (ts.isPropertyAccessExpression(callee) && callee.name.text === 'Component');
    if (!isComponentCall || expr.arguments.length === 0) return null;

    const metadataArg = expr.arguments[0];
    return ts.isObjectLiteralExpression(metadataArg) ? metadataArg : null;
}

function buildStyleArrayReplacement(
    prop: ts.PropertyAssignment,
    baseDir: string,
    filePath: string,
    watchFile: (file: string) => void,
): TextReplacement | null {
    if (!ts.isArrayLiteralExpression(prop.initializer)) return null;

    const cssEntries: string[] = [];
    for (const element of prop.initializer.elements) {
        if (!ts.isStringLiteralLike(element)) {
            return null;
        }
        cssEntries.push(JSON.stringify(readExternalAsset(baseDir, element.text, filePath, watchFile)));
    }
    return {
        start: prop.getStart(),
        end: prop.getEnd(),
        text: `styles: [${cssEntries.join(', ')}]`,
    };
}

function collectMetadataReplacements(
    metadataObj: ts.ObjectLiteralExpression,
    baseDir: string,
    filePath: string,
    watchFile: (file: string) => void,
): TextReplacement[] {
    const replacements: TextReplacement[] = [];

    for (const prop of metadataObj.properties) {
        if (!ts.isPropertyAssignment(prop)) continue;
        const propName = getPropertyNameText(prop.name);

        if (propName === 'templateUrl' && ts.isStringLiteralLike(prop.initializer)) {
            const html = readExternalAsset(baseDir, prop.initializer.text, filePath, watchFile);
            replacements.push({
                start: prop.getStart(),
                end: prop.getEnd(),
                text: `template: ${JSON.stringify(html)}`,
            });
        } else if (propName === 'styleUrl' && ts.isStringLiteralLike(prop.initializer)) {
            const css = readExternalAsset(baseDir, prop.initializer.text, filePath, watchFile);
            replacements.push({
                start: prop.getStart(),
                end: prop.getEnd(),
                text: `styles: [${JSON.stringify(css)}]`,
            });
        } else if (propName === 'styleUrls') {
            const styleReplacement = buildStyleArrayReplacement(prop, baseDir, filePath, watchFile);
            if (styleReplacement) {
                replacements.push(styleReplacement);
            }
        }
    }

    return replacements;
}

/**
 * Inlines `@Component` `templateUrl`, `styleUrl`, and `styleUrls` into inline
 * `template` and `styles` strings using the TypeScript AST so Angular's JIT
 * compiler can render real external templates under Vitest + jsdom.
 */
export function InlineAngularComponentResources(
    source: string,
    filePath: string,
    watchFile: (file: string) => void,
): string {
    const sourceFile = ts.createSourceFile(filePath, source, ts.ScriptTarget.ES2022, true, ts.ScriptKind.TS);
    const baseDir = dirname(filePath);
    const replacements: TextReplacement[] = [];

    const visit = (node: ts.Node): void => {
        if (ts.isDecorator(node)) {
            const metadataObj = isComponentDecorator(node);
            if (metadataObj) {
                replacements.push(...collectMetadataReplacements(metadataObj, baseDir, filePath, watchFile));
            }
        }
        ts.forEachChild(node, visit);
    };
    visit(sourceFile);

    if (replacements.length === 0) return source;

    replacements.sort((a, b) => b.start - a.start);
    let output = source;
    for (const replacement of replacements) {
        output = output.slice(0, replacement.start) + replacement.text + output.slice(replacement.end);
    }
    return output;
}

/**
 * Vite plugin for the `dom` Vitest project that:
 * 1. Inlines external `@Component` `templateUrl` / `styleUrl` / `styleUrls` assets.
 * 2. Emits TypeScript decorator metadata (`experimentalDecorators` + `emitDecoratorMetadata`)
 *    for Angular-decorated `.ts` files so both `inject()` and constructor DI work in TestBed.
 */
export function AngularDomVitestPlugin(): Plugin {
    return {
        name: 'bizapps-common-angular-dom-vitest',
        enforce: 'pre',
        transform(code: string, id: string): { code: string; map: string | undefined } | null {
            const filePath = id.split('?')[0];
            if (!filePath.endsWith('.ts') || filePath.endsWith('.d.ts') || filePath.includes('/node_modules/')) {
                return null;
            }
            if (!ANGULAR_DECORATOR_PATTERN.test(code)) {
                return null;
            }

            const inlined = InlineAngularComponentResources(code, filePath, (assetPath) => {
                this.addWatchFile(assetPath);
            });

            const transpiled = ts.transpileModule(inlined, {
                fileName: filePath,
                compilerOptions: {
                    target: ts.ScriptTarget.ES2022,
                    module: ts.ModuleKind.ESNext,
                    experimentalDecorators: true,
                    emitDecoratorMetadata: true,
                    sourceMap: true,
                    inlineSources: true,
                },
            });

            return {
                code: transpiled.outputText,
                map: transpiled.sourceMapText,
            };
        },
    };
}
