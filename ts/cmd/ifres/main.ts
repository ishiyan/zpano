import { mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import { resolveOutputPaths } from '../istudy/main.js';
import { allocateUniqueKey, slugifyIdentifier } from '../istudy/study.js';
import { type Indicator } from '../../indicators/core/indicator.js';
import { Shape } from '../../indicators/core/outputs/shape/shape.js';
import { descriptorOf } from '../../indicators/core/descriptors.js';
import { InputRequirement } from '../../indicators/core/input-requirement.js';
import { IndicatorIdentifier } from '../../indicators/core/indicator-identifier.js';
import {
    FrequencyResponse,
    type FrequencyResponseComponent,
    type FrequencyResponseFilter,
    type FrequencyResponseResult,
} from '../../indicators/core/frequency-response/frequency-response.js';
import { createIndicator } from '../../indicators/factory/factory.js';

// ---------------------------------------------------------------------------
// Constants
// ---------------------------------------------------------------------------

const defaultSignalLength = 1024;
const maxWarmup = 10_000;
const phaseDegreesUnwrappingLimit = 179;

// ---------------------------------------------------------------------------
// Settings
// ---------------------------------------------------------------------------

interface SettingsEntry {
    identifier: string;
    params?: Record<string, unknown>;
    key?: string;
}

/** Map camelCase JSON identifier string to IndicatorIdentifier enum value. */
function resolveIdentifier(name: string): IndicatorIdentifier {
    const pascal = name.charAt(0).toUpperCase() + name.slice(1);

    const value = (IndicatorIdentifier as unknown as Record<string, number>)[pascal];
    if (value === undefined) {
        throw new Error(`Unknown indicator identifier: "${name}" (tried "${pascal}")`);
    }

    return value as IndicatorIdentifier;
}

// ---------------------------------------------------------------------------
// Warmup detection
// ---------------------------------------------------------------------------

/** Feed zeros into the indicator until it is primed, returning the count. */
function detectWarmup(filter: FrequencyResponseFilter, ind: Indicator): number {
    for (let i = 0; i < maxWarmup; i++) {
        if (ind.isPrimed()) {
            return i;
        }

        filter.update(0);
    }

    return maxWarmup;
}

// ---------------------------------------------------------------------------
// Output formatting
// ---------------------------------------------------------------------------

function printFrequencyResponse(fr: FrequencyResponseResult, warmup: number): void {
    console.log(`=== ${fr.label} (warmup=${warmup}) ===`);
    console.log(`  Spectrum length: ${fr.frequencies.length}`);

    printComponent('PowerPercent', fr.powerPercent);
    printComponent('PowerDecibel', fr.powerDecibel);
    printComponent('AmplitudePercent', fr.amplitudePercent);
    printComponent('AmplitudeDecibel', fr.amplitudeDecibel);
    printComponent('PhaseDegrees', fr.phaseDegrees);
    printComponent('PhaseDegreesUnwrapped', fr.phaseDegreesUnwrapped);

    console.log();
}

function printComponent(name: string, c: FrequencyResponseComponent): void {
    const label = name.padEnd(25);
    const min = c.min.toFixed(4).padStart(10);
    const max = c.max.toFixed(4).padStart(10);

    const n = c.data.length;
    let preview = '';
    if (n === 0) {
        preview = '';
    } else if (n <= 6) {
        preview = `  data=[${c.data.map(v => v.toFixed(4)).join(', ')}]`;
    } else {
        preview = `  data=[${c.data[0].toFixed(4)} ${c.data[1].toFixed(4)} ${c.data[2].toFixed(4)} ... ${c.data[n - 3].toFixed(4)} ${c.data[n - 2].toFixed(4)} ${c.data[n - 1].toFixed(4)}]`;
    }

    console.log(`  ${label} min=${min}  max=${max}${preview}`);
}

// ---------------------------------------------------------------------------
// Main
// ---------------------------------------------------------------------------

function isObject(value: unknown): value is Record<string, unknown> {
    return !!value && typeof value === 'object' && !Array.isArray(value);
}

export function run(args: string[]): void {
    const summary = args[0] === '--summary';
    if (summary) args = args.slice(1);
    if (!args.length || args.length > 2 || (summary && args.length !== 1)) {
        throw new Error('usage: ifres <settings.json> [output-prefix-or-dir] | ifres --summary <settings.json>');
    }
    const raw = JSON.parse(readFileSync(args[0], 'utf8'));
    const config = Array.isArray(raw) ? { indicators: raw } : raw;
    if (!isObject(config)) throw new Error('Expected settings object or array');
    const { indicators, signalLength = defaultSignalLength, description = '', layout = {} } = config;
    if (!Array.isArray(indicators) || !indicators.length || !isObject(layout) || typeof description !== 'string') {
        throw new Error('Expected nonempty indicators, optional layout object and description string');
    }
    if (typeof signalLength !== 'number' || signalLength < 4 || !Number.isInteger(Math.log2(signalLength))) {
        throw new Error('signalLength must be a power of two >= 4');
    }
    const used = new Set<string>();
    const series: string[] = [];
    let frequencies: number[] = [];
    for (const [index, entry] of (indicators as SettingsEntry[]).entries()) {
        if (!entry || typeof entry.identifier !== 'string' ||
            (entry.params !== undefined && !isObject(entry.params)) ||
            (entry.key !== undefined && typeof entry.key !== 'string')) {
            throw new Error(`indicators[${index}] requires a string identifier, optional string key and object params`);
        }
        const id = resolveIdentifier(entry.identifier);
        if (descriptorOf(id)?.inputRequirement !== InputRequirement.ScalarInput) {
            throw new Error(`${entry.identifier} requires non-scalar input`);
        }
        const params = entry.params && Object.keys(entry.params).length ? entry.params : undefined;
        const probe = createIndicator(id, params);
        const probeFilter = probe as unknown as FrequencyResponseFilter;
        if (typeof probeFilter.update !== 'function' || probe.metadata().outputs[0]?.shape !== Shape.Scalar) {
            throw new Error(`${entry.identifier} requires a scalar update method`);
        }
        const warmup = detectWarmup(probeFilter, probe);
        const filter = createIndicator(id, params) as unknown as FrequencyResponseFilter;
        const result = FrequencyResponse.calculate(signalLength, filter, warmup, phaseDegreesUnwrappingLimit);
        if (summary) {
            printFrequencyResponse(result, warmup);
            continue;
        }
        const { label, frequencies: grid, ...components } = result;
        frequencies = grid;
        const key = entry.key?.trim() || slugifyIdentifier(label) || `series-${index + 1}`;
        const value = JSON.stringify({ mnemonic: label, warmup, ...components });
        series.push(`${JSON.stringify(allocateUniqueKey(key, used))}:${value}`);
    }
    if (summary) return;
    const [dataPath, layoutPath] = resolveOutputPaths(args[1] ?? '', 'fres');
    mkdirSync(dirname(dataPath), { recursive: true });
    const header = JSON.stringify({ description, signalLength, frequencies });
    writeFileSync(dataPath, `${header.slice(0, -1)},"series":{${series.join(',')}}}`);
    writeFileSync(layoutPath, JSON.stringify(layout));
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
    try {
        run(process.argv.slice(2));
    } catch (error) {
        process.stderr.write(`ifres: ${error instanceof Error ? error.message : error}\n`);
        process.exitCode = 1;
    }
}
