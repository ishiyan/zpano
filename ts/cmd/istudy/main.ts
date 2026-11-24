import { existsSync, mkdirSync, readFileSync, realpathSync, statSync, writeFileSync } from 'node:fs';
import { dirname, isAbsolute, join, sep } from 'node:path';
import { fileURLToPath } from 'node:url';
import { loadCsvFile, parseDataKind } from './csv.js';
import {
    buildStudy,
    parseStudyConfig,
    resolveDelimiter,
    serializeStudyData,
    serializeStudyLayout,
} from './study.js';

const STRIP_SUFFIXES = [
    '-data.json',
    '-layout.json',
    '.data.json',
    '.layout.json',
    '.json',
];

export function resolveInputFile(settingsPath: string, configuredPath: string): string {
    if (isAbsolute(configuredPath)) {
        return configuredPath;
    }
    const settingsDir = dirname(settingsPath);
    const fromSettingsDir = join(settingsDir, configuredPath);
    if (existsSync(fromSettingsDir)) {
        return fromSettingsDir;
    }
    if (existsSync(configuredPath)) {
        return configuredPath;
    }
    return fromSettingsDir;
}

export function resolveOutputPaths(outputArg: string): [string, string] {
    let trimmed = outputArg.trim();
    if (trimmed === '') {
        return ['study-data.json', 'study-layout.json'];
    }

    if (trimmed.endsWith('/') || trimmed.endsWith(sep)) {
        return [join(trimmed, 'study-data.json'), join(trimmed, 'study-layout.json')];
    }
    if (existsSync(trimmed) && statSync(trimmed).isDirectory()) {
        return [join(trimmed, 'study-data.json'), join(trimmed, 'study-layout.json')];
    }

    for (const suffix of STRIP_SUFFIXES) {
        if (trimmed.endsWith(suffix)) {
            const base = trimmed.slice(0, -suffix.length);
            if (base !== '') {
                trimmed = base;
                break;
            }
        }
    }

    return [`${trimmed}-data.json`, `${trimmed}-layout.json`];
}

export function run(args: string[], quiet = false): void {
    if (args.length < 1 || args.length > 2) {
        throw new Error('usage: istudy <settings.json> [output-prefix-or-dir]');
    }

    const settingsPath = args[0];
    let rawSettings: string;
    try {
        rawSettings = readFileSync(settingsPath, 'utf8');
    } catch (err) {
        const msg = err instanceof Error ? err.message : String(err);
        throw new Error(`read settings "${settingsPath}": ${msg}`);
    }

    let cfg;
    try {
        cfg = parseStudyConfig(rawSettings);
    } catch (err) {
        const msg = err instanceof Error ? err.message : String(err);
        throw new Error(`${settingsPath}: ${msg}`);
    }

    const delimiter = resolveDelimiter(cfg.data.delimiter);
    const kind = parseDataKind(cfg.data.type);
    const csvPath = resolveInputFile(settingsPath, cfg.data.file);
    const records = loadCsvFile(csvPath, kind, delimiter, cfg.data.hasHeader);
    const { dataFile, layoutFile } = buildStudy(cfg, records);

    const outArg = args.length === 2 ? args[1] : '';
    const [dataOutPath, layoutOutPath] = resolveOutputPaths(outArg);

    const parentDir = dirname(dataOutPath);
    if (parentDir !== '' && parentDir !== '.') {
        mkdirSync(parentDir, { recursive: true });
    }

    writeFileSync(dataOutPath, serializeStudyData(dataFile), 'utf8');
    writeFileSync(layoutOutPath, serializeStudyLayout(layoutFile), 'utf8');

    if (!quiet) {
        process.stdout.write(`wrote ${dataOutPath} and ${layoutOutPath}\n`);
    }
}

function isDirectExecution(): boolean {
    const entryArg = process.argv[1];
    if (!entryArg) {
        return false;
    }
    try {
        return realpathSync(entryArg) === realpathSync(fileURLToPath(import.meta.url));
    } catch {
        return false;
    }
}

if (isDirectExecution()) {
    try {
        run(process.argv.slice(2));
    } catch (err) {
        const msg = err instanceof Error ? err.message : String(err);
        process.stderr.write(`istudy: ${msg}\n`);
        process.exit(1);
    }
}
