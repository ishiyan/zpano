import { readFileSync, realpathSync } from 'node:fs';
import { basename, dirname, isAbsolute, join, sep } from 'node:path';
import { decodeStudySettings, isPlainObject, parseStudySettings, type StudyConfig } from './study.js';

export function loadStudySettings(settingsPath: string): { cfg: StudyConfig; dataSettingsPath: string } {
    const layers: Record<string, unknown>[] = [];
    const seen = new Map<string, string>();
    let dataSettingsPath: string | undefined;
    let path = settingsPath;
    let merged: Record<string, unknown>;
    for (;;) {
        let raw: string;
        try {
            raw = readFileSync(path, 'utf8');
        } catch (err) {
            throw new Error(`read settings "${path}": ${err instanceof Error ? err.message : String(err)}`);
        }
        let layer: Record<string, unknown>;
        try {
            layer = decodeStudySettings(raw);
        } catch (err) {
            throw new Error(`${path}: ${err instanceof Error ? err.message : String(err)}`);
        }

        const hasInclude = Object.hasOwn(layer, 'include');
        const hasIncludes = layers.length > 0 || hasInclude;
        if (hasIncludes) {
            const canonical = canonicalSettingsPath(path);
            const earlier = seen.get(canonical);
            if (earlier !== undefined) {
                throw new Error(`${settingsPath}: include cycle: "${path}" refers to settings already loaded as "${earlier}"`);
            }
            seen.set(canonical, path);
        }

        if (dataSettingsPath === undefined && isPlainObject(layer.data) && Object.hasOwn(layer.data, 'file')) {
            // Resolve the parent before join can collapse a .. after a symlink.
            dataSettingsPath = hasIncludes ? join(canonicalSettingsPath(dirname(path)), basename(path)) : path;
        }
        if (!hasInclude) {
            merged = layer;
            break;
        }
        const include = layer.include;
        if (typeof include !== 'string' || !/[^ \t\r\n]/.test(include)) {
            throw new Error(`${path}: include must be a nonblank path string`);
        }
        delete layer.include;
        layers.push(layer);
        const dir = dirname(path);
        path = isAbsolute(include) ? include : `${dir}${dir.endsWith(sep) ? '' : sep}${include}`;
    }

    for (const layer of layers.reverse()) {
        mergeSettings(merged, layer);
    }
    try {
        return { cfg: parseStudySettings(merged), dataSettingsPath: dataSettingsPath ?? settingsPath };
    } catch (err) {
        throw new Error(`${settingsPath}: ${err instanceof Error ? err.message : String(err)}`);
    }
}

function canonicalSettingsPath(path: string): string {
    try {
        return realpathSync.native(path);
    } catch (err) {
        throw new Error(`resolve settings path "${path}": ${err instanceof Error ? err.message : String(err)}`);
    }
}

function mergeSettings(base: Record<string, unknown>, patch: Record<string, unknown>): void {
    for (const [key, value] of Object.entries(patch)) {
        const before = Object.hasOwn(base, key) ? base[key] : undefined;
        if (isPlainObject(before) && isPlainObject(value)) {
            mergeSettings(before, value);
        } else {
            Object.defineProperty(base, key, { value, writable: true, enumerable: true, configurable: true });
        }
    }
}
