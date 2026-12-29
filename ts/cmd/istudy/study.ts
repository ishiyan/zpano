import { mergeLayout, viewerOptions } from './layout.js';
import { DataTimeZone } from './timezone.js';
import { basename, extname } from 'node:path';
import { Bar } from '../../entities/bar.js';
import { Quote } from '../../entities/quote.js';
import { Scalar } from '../../entities/scalar.js';
import { Trade } from '../../entities/trade.js';
import { descriptorOf } from '../../indicators/core/descriptors.js';
import { type Indicator } from '../../indicators/core/indicator.js';
import { IndicatorIdentifier } from '../../indicators/core/indicator-identifier.js';
import { type IndicatorOutput } from '../../indicators/core/indicator-output.js';
import { Band } from '../../indicators/core/outputs/band.js';
import { Heatmap } from '../../indicators/core/outputs/heatmap.js';
import { Levels } from '../../indicators/core/outputs/levels.js';
import { Polyline } from '../../indicators/core/outputs/polyline.js';
import { Shape } from '../../indicators/core/outputs/shape/shape.js';
import { Pane } from '../../indicators/core/pane.js';
import { Role } from '../../indicators/core/role.js';
import { createIndicator } from '../../indicators/factory/factory.js';
import {
    resolveFilter,
    resolveRecords,
    type CsvRecord,
    DataKind,
    type UtcTimestamp,
    dataKindSeriesType,
    parseDataKind,
} from './csv.js';

const DEFAULT_LINE_PALETTE = [
    '#2196F3',
    '#FF9800',
    '#4CAF50',
    '#ef5350',
    '#9C27B0',
    '#00BCD4',
    '#795548',
    '#607D8B',
];

const DEFAULT_BAND_PALETTE = [
    'rgba(33,150,243,0.12)',
    'rgba(255,152,0,0.12)',
    'rgba(76,175,80,0.12)',
    'rgba(156,39,176,0.12)',
    'rgba(0,188,212,0.12)',
];

const DEFAULT_AREA_PALETTE = [
    'rgba(38,166,154,0.35)',
    'rgba(33,150,243,0.30)',
    'rgba(255,152,0,0.30)',
    'rgba(156,39,176,0.30)',
];

const TOP_KEYS = new Set(['description', 'data', 'layout', 'indicators']);
const DATA_KEYS = new Set([
    'dataTimeZone',
    'file',
    'type',
    'delimiter',
    'hasHeader',
    'key',
    'mnemonic',
    'description',
    'from',
    'to',
    'last',
    'warmup',
]);
const INDICATOR_KEYS = new Set([
    'identifier',
    'params',
    'key',
    'pane',
    'horizontals',
    'outputs',
]);
const HORIZONTAL_KEYS = new Set(['value', 'color', 'width', 'dash']);
const OUTPUT_OVERRIDE_KEYS = new Set([
    'enabled',
    'key',
    'mnemonic',
    'pane',
    'group',
    'renderAs',
    'baseline',
    'color',
    'width',
    'dash',
    'interpolation',
    'gradient',
    'invertGradient',
    'horizontals',
]);

enum PaneDestination {
    Price = 1,
    Own = 2,
    None = 3,
}

export interface HorizontalSpec {
    value: number;
    color: string;
    width: number;
    dash: string;
}

export interface OutputOverride {
    enabled: boolean | null;
    key: string;
    mnemonic: string;
    pane: string;
    group: string;
    renderAs: string;
    baseline: number | null;
    color: string;
    width: number | null;
    dash: string;
    interpolation: string;
    gradient: unknown;
    invertGradient: boolean | null;
    horizontals: HorizontalSpec[];
}

export interface IndicatorConfig {
    identifier: string;
    params: Record<string, unknown> | null;
    key: string;
    pane: string;
    horizontals: HorizontalSpec[];
    outputs: Record<string, OutputOverride>;
}

export interface DataConfig {
    dataTimeZone: string;
    file: string;
    type: string;
    delimiter: string;
    hasHeader: boolean;
    key: string;
    mnemonic: string;
    description: string;
    from: string | null;
    to: string | null;
    last: number | null;
    warmup: boolean | null;
}

export interface LayoutOptions {
    viewerOptions?: Record<string, unknown>;
    width: unknown;
    widthMin: number | null;
    widthMax: number | null;
    axisLeft: boolean | null;
    axisRight: boolean | null;
    crosshair: boolean | null;
    volumeInPricePane: boolean | null;
    linearView: string;
    nav: boolean | null;
    timeTicksFormat: string;
    timeAnnotationFormat: string;
    timeTicks: number | null;
    pricePaneHeight: unknown;
    indicatorPaneHeight: unknown;
    heatmapPaneHeight: unknown;
    interpolation: string;
}

export interface StudyConfig {
    description: string;
    data: DataConfig;
    layout: LayoutOptions;
    indicators: IndicatorConfig[];
}

export interface SeriesEntry {
    type: string;
    mnemonic?: string;
    description?: string;
    color?: string;
    annotationType?: string;
    data: unknown[];
}

export interface StudyDataFile {
    description?: string;
    seriesEntries: Array<[string, SeriesEntry]>;
}

export type StudyLayoutFile = Record<string, unknown>;

interface PreliminaryOutput {
    outputIdx: number;
    mnemonic: string;
    description: string;
    outShape: Shape;
    role: Role | null;
    dest: PaneDestination;
    override: OutputOverride;
    hasOverride: boolean;
}

interface ResolvedOutputSpec {
    indicatorIdx: number;
    outputIdx: number;
    seriesKey: string;
    mnemonic: string;
    description: string;
    outputShape: Shape;
    role: Role | null;
    targetPane: PaneDestination;
    groupKey: string;
    override: OutputOverride;
    hasOverride: boolean;
}

interface PaneState {
    series: string[];
    height: unknown;
    valueFormat: string;
    valueMarginPercentageFactor: number;
    heatmap: Record<string, unknown> | null;
    bands: Array<Record<string, unknown>>;
    lineAreas: Array<Record<string, unknown>>;
    horizontals: Array<Record<string, unknown>>;
    lines: Array<Record<string, unknown>>;
    annotations: Array<Record<string, unknown>>;
}

export function isPlainObject(val: unknown): val is Record<string, unknown> {
    return typeof val === 'object' && val !== null && !Array.isArray(val);
}

function checkAllowedKeys(
    obj: Record<string, unknown>,
    allowed: Set<string>,
    context: string,
): void {
    for (const key of Object.keys(obj)) {
        if (!allowed.has(key)) {
            throw new Error(`decode config: unknown field "${key}" in ${context}`);
        }
    }
}

function expectStr(obj: Record<string, unknown>, key: string, fallback = ''): string {
    const val = obj[key];
    if (val === undefined || val === null) {
        return fallback;
    }
    if (typeof val !== 'string') {
        throw new Error(`decode config: ${key} must be a string`);
    }
    return val;
}

function expectOptStr(obj: Record<string, unknown>, key: string): string | null {
    const val = obj[key];
    if (val === undefined || val === null) {
        return null;
    }
    if (typeof val !== 'string') {
        throw new Error(`decode config: ${key} must be a string or null`);
    }
    return val;
}

function expectBool(obj: Record<string, unknown>, key: string, fallback = false): boolean {
    const val = obj[key];
    if (val === undefined || val === null) {
        return fallback;
    }
    if (typeof val !== 'boolean') {
        throw new Error(`decode config: ${key} must be a boolean`);
    }
    return val;
}

function expectOptBool(obj: Record<string, unknown>, key: string): boolean | null {
    const val = obj[key];
    if (val === undefined || val === null) {
        return null;
    }
    if (typeof val !== 'boolean') {
        throw new Error(`decode config: ${key} must be a boolean or null`);
    }
    return val;
}

function expectOptInt(obj: Record<string, unknown>, key: string): number | null {
    const val = obj[key];
    if (val === undefined || val === null) {
        return null;
    }
    if (typeof val !== 'number' || !Number.isInteger(val)) {
        throw new Error(`decode config: ${key} must be an integer or null`);
    }
    return val;
}

function expectNum(obj: Record<string, unknown>, key: string, fallback = 0): number {
    const val = obj[key];
    if (val === undefined || val === null) {
        return fallback;
    }
    if (typeof val !== 'number' || !Number.isFinite(val)) {
        throw new Error(`decode config: ${key} must be a finite number`);
    }
    return val;
}

function expectOptNum(obj: Record<string, unknown>, key: string): number | null {
    const val = obj[key];
    if (val === undefined || val === null) {
        return null;
    }
    if (typeof val !== 'number' || !Number.isFinite(val)) {
        throw new Error(`decode config: ${key} must be a finite number or null`);
    }
    return val;
}

function defaultOutputOverride(): OutputOverride {
    return {
        enabled: null,
        key: '',
        mnemonic: '',
        pane: '',
        group: '',
        renderAs: '',
        baseline: null,
        color: '',
        width: null,
        dash: '',
        interpolation: '',
        gradient: undefined,
        invertGradient: null,
        horizontals: [],
    };
}

function parseHorizontals(rawList: unknown, context: string): HorizontalSpec[] {
    if (rawList === undefined || rawList === null) {
        return [];
    }
    if (!Array.isArray(rawList)) {
        throw new Error(`decode config: ${context}.horizontals must be an array`);
    }
    return rawList.map((item, idx) => {
        if (!isPlainObject(item)) {
            throw new Error(`decode config: ${context}.horizontals[${idx}] must be an object`);
        }
        checkAllowedKeys(item, HORIZONTAL_KEYS, `${context}.horizontals[${idx}]`);
        return {
            value: expectNum(item, 'value', 0),
            color: expectStr(item, 'color', ''),
            width: expectNum(item, 'width', 0),
            dash: expectStr(item, 'dash', ''),
        };
    });
}

function parseOutputOverride(rawObj: unknown, context: string): OutputOverride {
    if (!isPlainObject(rawObj)) {
        throw new Error(`decode config: ${context} must be an object`);
    }
    checkAllowedKeys(rawObj, OUTPUT_OVERRIDE_KEYS, context);
    return {
        enabled: expectOptBool(rawObj, 'enabled'),
        key: expectStr(rawObj, 'key', ''),
        mnemonic: expectStr(rawObj, 'mnemonic', ''),
        pane: expectStr(rawObj, 'pane', ''),
        group: expectStr(rawObj, 'group', ''),
        renderAs: expectStr(rawObj, 'renderAs', ''),
        baseline: expectOptNum(rawObj, 'baseline'),
        color: expectStr(rawObj, 'color', ''),
        width: expectOptNum(rawObj, 'width'),
        dash: expectStr(rawObj, 'dash', ''),
        interpolation: expectStr(rawObj, 'interpolation', ''),
        gradient: rawObj.gradient,
        invertGradient: expectOptBool(rawObj, 'invertGradient'),
        horizontals: parseHorizontals(rawObj.horizontals, context),
    };
}

export function parseStudyConfig(rawJson: string): StudyConfig {
    return parseStudySettings(decodeStudySettings(rawJson));
}

export function decodeStudySettings(rawJson: string): Record<string, unknown> {
    let root: unknown;
    try {
        root = JSON.parse(rawJson);
    } catch (err) {
        const msg = err instanceof Error ? err.message : String(err);
        throw new Error(`decode config: ${msg}`);
    }
    if (!isPlainObject(root)) {
        throw new Error('decode config: top-level JSON value must be an object');
    }
    return root;
}

export function parseStudySettings(root: Record<string, unknown>): StudyConfig {
    checkAllowedKeys(root, TOP_KEYS, 'root');

    const description = expectStr(root, 'description', '');

    let dataObj: Record<string, unknown> = {};
    if (root.data !== undefined && root.data !== null) {
        if (!isPlainObject(root.data)) {
            throw new Error('decode config: data must be an object');
        }
        dataObj = root.data;
    }
    checkAllowedKeys(dataObj, DATA_KEYS, 'data');

    const dataCfg: DataConfig = {
        dataTimeZone: expectStr(dataObj, 'dataTimeZone', 'local'),
        file: expectStr(dataObj, 'file', ''),
        type: expectStr(dataObj, 'type', ''),
        delimiter: expectStr(dataObj, 'delimiter', ''),
        hasHeader: expectBool(dataObj, 'hasHeader', false),
        key: expectStr(dataObj, 'key', ''),
        mnemonic: expectStr(dataObj, 'mnemonic', ''),
        description: expectStr(dataObj, 'description', ''),
        from: expectOptStr(dataObj, 'from'),
        to: expectOptStr(dataObj, 'to'),
        last: expectOptInt(dataObj, 'last'),
        warmup: expectOptBool(dataObj, 'warmup'),
    };

    if (dataCfg.file.trim() === '') {
        throw new Error('data.file is required');
    }
    if (dataCfg.type.trim() === '') {
        throw new Error('data.type is required');
    }
    if (dataCfg.last !== null && dataCfg.last <= 0) {
        throw new Error('data.last must be greater than 0');
    }

    let layoutObj: Record<string, unknown> = {};
    if (root.layout !== undefined && root.layout !== null) {
        if (!isPlainObject(root.layout)) {
            throw new Error('decode config: layout must be an object');
        }
        layoutObj = root.layout;
    }

    const layoutOpts: LayoutOptions = {
        viewerOptions: viewerOptions(layoutObj),
        width: layoutObj.width,
        widthMin: expectOptInt(layoutObj, 'widthMin'),
        widthMax: expectOptInt(layoutObj, 'widthMax'),
        axisLeft: expectOptBool(layoutObj, 'axisLeft'),
        axisRight: expectOptBool(layoutObj, 'axisRight'),
        crosshair: expectOptBool(layoutObj, 'crosshair'),
        volumeInPricePane: expectOptBool(layoutObj, 'volumeInPricePane'),
        linearView: expectStr(layoutObj, 'linearView', ''),
        nav: expectOptBool(layoutObj, 'nav'),
        timeTicksFormat: expectStr(layoutObj, 'timeTicksFormat', ''),
        timeAnnotationFormat: expectStr(layoutObj, 'timeAnnotationFormat', ''),
        timeTicks: expectOptInt(layoutObj, 'timeTicks'),
        pricePaneHeight: layoutObj.pricePaneHeight,
        indicatorPaneHeight: layoutObj.indicatorPaneHeight,
        heatmapPaneHeight: layoutObj.heatmapPaneHeight,
        interpolation: expectStr(layoutObj, 'interpolation', ''),
    };

    if (root.indicators === undefined || root.indicators === null) {
        throw new Error('indicators is required');
    }
    if (!Array.isArray(root.indicators)) {
        throw new Error('decode config: indicators must be an array');
    }

    const indicators: IndicatorConfig[] = root.indicators.map((rawInd, indIdx) => {
        if (!isPlainObject(rawInd)) {
            throw new Error(`decode config: indicators[${indIdx}] must be an object`);
        }
        checkAllowedKeys(rawInd, INDICATOR_KEYS, `indicators[${indIdx}]`);
        let paramsObj: Record<string, unknown> | null = null;
        if (rawInd.params !== undefined && rawInd.params !== null) {
            if (!isPlainObject(rawInd.params)) {
                throw new Error(`decode config: indicators[${indIdx}].params must be an object`);
            }
            paramsObj = rawInd.params;
        }

        const outputsMap: Record<string, OutputOverride> = {};
        if (rawInd.outputs !== undefined && rawInd.outputs !== null) {
            if (!isPlainObject(rawInd.outputs)) {
                throw new Error(`decode config: indicators[${indIdx}].outputs must be an object`);
            }
            for (const [outKey, outVal] of Object.entries(rawInd.outputs)) {
                outputsMap[outKey] = parseOutputOverride(
                    outVal,
                    `indicators[${indIdx}].outputs[${outKey}]`,
                );
            }
        }

        return {
            identifier: expectStr(rawInd, 'identifier', ''),
            params: paramsObj,
            key: expectStr(rawInd, 'key', ''),
            pane: expectStr(rawInd, 'pane', ''),
            horizontals: parseHorizontals(rawInd.horizontals, `indicators[${indIdx}]`),
            outputs: outputsMap,
        };
    });

    return {
        description,
        data: dataCfg,
        layout: layoutOpts,
        indicators,
    };
}

export function resolveDelimiter(raw: string): string {
    if (raw === '') {
        return ';';
    }
    const codePoints = Array.from(raw);
    if (codePoints.length !== 1) {
        throw new Error(`data.delimiter must be a single character, got "${raw}"`);
    }
    return raw;
}

function resolveIdentifier(name: string): IndicatorIdentifier {
    if (name === '') {
        throw new Error('empty indicator identifier');
    }
    let pascal = name.charAt(0).toUpperCase() + name.slice(1);
    if (pascal === 'KaufmanAdaptiveMovingAverageMovingAverage') {
        pascal = 'KaufmanAdaptiveMovingAverage';
    }
    if (!Object.prototype.hasOwnProperty.call(IndicatorIdentifier, pascal)) {
        throw new Error(`unknown indicator identifier "${name}"`);
    }
    const value = (IndicatorIdentifier as unknown as Record<string, unknown>)[pascal];
    if (typeof value !== 'number') {
        throw new Error(`unknown indicator identifier "${name}"`);
    }
    return value as IndicatorIdentifier;
}

function parsePaneDestination(raw: string, fallback: Pane): PaneDestination {
    const lowered = raw.trim().toLowerCase();
    if (lowered === '') {
        return fallback === Pane.Price ? PaneDestination.Price : PaneDestination.Own;
    }
    if (lowered === 'price') {
        return PaneDestination.Price;
    }
    if (lowered === 'own') {
        return PaneDestination.Own;
    }
    if (lowered === 'none') {
        return PaneDestination.None;
    }
    throw new Error(`invalid pane "${raw}" (expected price, own, or none)`);
}

function selectWindowIndices(
    records: CsvRecord[],
    cfg: DataConfig,
    zone: DataTimeZone,
): { windowIndices: number[]; feedIndices: number[] } {
    let fromTime: UtcTimestamp | null = null;
    if (cfg.from !== null && cfg.from.trim() !== '') {
        try {
            fromTime = resolveFilter(cfg.from, zone);
        } catch (err) {
            const msg = err instanceof Error ? err.message : String(err);
            throw new Error(`invalid data.from "${cfg.from}": ${msg}`);
        }
    }

    let toTime: UtcTimestamp | null = null;
    if (cfg.to !== null && cfg.to.trim() !== '') {
        try {
            toTime = resolveFilter(cfg.to, zone, true);
        } catch (err) {
            const msg = err instanceof Error ? err.message : String(err);
            throw new Error(`invalid data.to "${cfg.to}": ${msg}`);
        }
    }

    if (fromTime !== null && toTime !== null && fromTime.compare(toTime) > 0) {
        throw new Error('data.from must not be after data.to');
    }

    let windowIndices: number[] = [];
    for (let idx = 0; idx < records.length; idx++) {
        const ts = records[idx].timestamp;
        if (fromTime !== null && ts.compare(fromTime) < 0) {
            continue;
        }
        if (toTime !== null && ts.compare(toTime) > 0) {
            continue;
        }
        windowIndices.push(idx);
    }

    if (cfg.last !== null && windowIndices.length > cfg.last) {
        windowIndices = windowIndices.slice(windowIndices.length - cfg.last);
    }

    const warmup = cfg.warmup === null ? true : cfg.warmup;
    if (!warmup || windowIndices.length === 0) {
        return { windowIndices, feedIndices: windowIndices };
    }

    const lastWindowIdx = windowIndices[windowIndices.length - 1];
    const feedIndices: number[] = [];
    for (let idx = 0; idx <= lastWindowIdx; idx++) {
        if (toTime !== null && records[idx].timestamp.compare(toTime) > 0) {
            continue;
        }
        feedIndices.push(idx);
    }

    return { windowIndices, feedIndices };
}

function updateIndicatorWithRecord(
    indicator: Indicator,
    kind: DataKind,
    rec: CsvRecord,
): IndicatorOutput {
    switch (kind) {
        case DataKind.OHLCV:
            return indicator.updateBar(new Bar(rec.bar));
        case DataKind.TRADE:
            return indicator.updateTrade(new Trade(rec.trade));
        case DataKind.QUOTE:
            return indicator.updateQuote(new Quote(rec.quote));
        case DataKind.SCALAR:
        default:
            return indicator.updateScalar(new Scalar(rec.scalar));
    }
}

export function slugifyIdentifier(raw: string): string {
    const parts: string[] = [];
    let prevDash = false;
    for (const char of raw.trim().toLowerCase()) {
        if ((char >= 'a' && char <= 'z') || (char >= '0' && char <= '9') || char === '_') {
            parts.push(char);
            prevDash = false;
        } else if (char === '%') {
            if (parts.length > 0 && !prevDash) {
                parts.push('-');
            }
            parts.push('pct');
            prevDash = false;
        } else if (parts.length > 0 && !prevDash) {
            parts.push('-');
            prevDash = true;
        }
    }
    return parts.join('').replace(/^-+|-+$/g, '');
}

function derivePrimaryKey(cfg: DataConfig): string {
    const trimmed = cfg.key.trim();
    if (trimmed !== '') {
        return trimmed;
    }
    const base = basename(cfg.file);
    const ext = extname(base);
    const stem = ext !== '' ? base.slice(0, -ext.length) : base;
    const slug = slugifyIdentifier(stem);
    return slug !== '' ? slug : 'price';
}

function deriveOutputKey(
    indicatorKey: string,
    indicatorMnemonic: string,
    outputMnemonic: string,
    outputIdx: number,
    outputCount: number,
    override: OutputOverride,
): string {
    const trimmedOvKey = override.key.trim();
    if (trimmedOvKey !== '') {
        return trimmedOvKey;
    }
    const trimmedIndKey = indicatorKey.trim();
    if (trimmedIndKey !== '') {
        if (outputCount <= 1) {
            return trimmedIndKey;
        }
        if (outputMnemonic.startsWith(indicatorMnemonic)) {
            const rawSuffix = outputMnemonic.slice(indicatorMnemonic.length);
            const suffix = slugifyIdentifier(rawSuffix);
            if (suffix !== '') {
                return `${trimmedIndKey}-${suffix}`;
            }
        }
        return `${trimmedIndKey}-${outputIdx}`;
    }
    const slug = slugifyIdentifier(outputMnemonic);
    return slug !== '' ? slug : `series-${outputIdx}`;
}

export function allocateUniqueKey(candidate: string, used: Set<string>): string {
    if (!used.has(candidate)) {
        used.add(candidate);
        return candidate;
    }
    let counter = 2;
    for (;;) {
        const suffixed = `${candidate}-${counter}`;
        if (!used.has(suffixed)) {
            used.add(suffixed);
            return suffixed;
        }
        counter++;
    }
}

function resolveOwnPaneGroupKey(
    indIdx: number,
    outIdx: number,
    outShape: Shape,
    role: Role | null,
    explicitGroup: string,
    overlayHeatmapAndLines: boolean,
    hasOwnOscillator: boolean,
    hasOwnBoundedOscillator: boolean,
): string {
    const trimmedGroup = explicitGroup.trim();
    if (trimmedGroup !== '') {
        return `custom:${trimmedGroup}`;
    }
    if (overlayHeatmapAndLines && (outShape === Shape.Heatmap || outShape === Shape.Scalar)) {
        return `ind:${indIdx}:heatmap_overlay`;
    }
    if (outShape === Shape.Heatmap) {
        return `ind:${indIdx}:heatmap:${outIdx}`;
    }

    let bucket = 'other';
    switch (role) {
        case Role.Oscillator:
        case Role.Histogram:
            bucket = 'oscillator';
            break;
        case Role.BoundedOscillator:
            bucket = 'bounded_oscillator';
            break;
        case Role.Signal:
        case Role.Envelope:
            if (hasOwnBoundedOscillator && !hasOwnOscillator) {
                bucket = 'bounded_oscillator';
            } else if (hasOwnOscillator) {
                bucket = 'oscillator';
            } else if (hasOwnBoundedOscillator) {
                bucket = 'bounded_oscillator';
            } else {
                bucket = 'signal_envelope';
            }
            break;
        case Role.Directional:
            bucket = 'directional';
            break;
        case Role.Volatility:
            bucket = 'volatility';
            break;
        case Role.CyclePeriod:
            bucket = 'cycle_period';
            break;
        case Role.CyclePhase:
            bucket = 'cycle_phase';
            break;
        case Role.RegimeFlag:
            bucket = 'regime_flag';
            break;
        case Role.Reversal:
            bucket = 'reversal';
            break;
        case Role.Correlation:
            bucket = 'correlation';
            break;
        case Role.VolumeFlow:
            bucket = 'volume_flow';
            break;
        case Role.FractalDimension:
            bucket = 'fractal_dimension';
            break;
        case Role.Distribution:
        case Role.Polyline:
        case Role.SupportResistance:
            bucket = 'distribution';
            break;
        default:
            bucket = 'other';
            break;
    }

    return `ind:${indIdx}:${bucket}`;
}

function resolveOutputSpecs(
    configs: IndicatorConfig[],
    indicators: Indicator[],
    usedKeys: Set<string>,
): ResolvedOutputSpec[] {
    const allSpecs: ResolvedOutputSpec[] = [];

    for (let indIdx = 0; indIdx < indicators.length; indIdx++) {
        const ind = indicators[indIdx];
        const cfg = configs[indIdx];
        const meta = ind.metadata();
        const desc = descriptorOf(meta.identifier);

        let outputCount = meta.outputs.length;
        if (desc !== undefined && desc.outputs.length > outputCount) {
            outputCount = desc.outputs.length;
        }

        for (const rawKey of Object.keys(cfg.outputs)) {
            const parsedIdx = Number(rawKey);
            if (
                !Number.isInteger(parsedIdx) ||
                String(parsedIdx) !== rawKey ||
                parsedIdx < 0 ||
                parsedIdx >= outputCount
            ) {
                throw new Error(
                    `indicator[${indIdx}] (${cfg.identifier}): invalid output index "${rawKey}" (valid 0..${Math.max(outputCount - 1, 0)})`,
                );
            }
        }

        const prelim: PreliminaryOutput[] = [];
        let ownHeatmapCount = 0;
        let ownScalarCount = 0;
        let hasOwnOscillator = false;
        let hasOwnBoundedOscillator = false;

        for (let outIdx = 0; outIdx < outputCount; outIdx++) {
            let outShape = Shape.Scalar;
            let outRole: Role | null = null;
            let outPane = Pane.Own;
            let mnemonic = `${meta.mnemonic}[${outIdx}]`;
            let description = meta.description;

            if (outIdx < meta.outputs.length) {
                const outMeta = meta.outputs[outIdx];
                if (outMeta.mnemonic !== '') {
                    mnemonic = outMeta.mnemonic;
                }
                if (outMeta.description !== '') {
                    description = outMeta.description;
                }
                outShape = outMeta.shape;
            }
            if (desc !== undefined && outIdx < desc.outputs.length) {
                const outDesc = desc.outputs[outIdx];
                outShape = outDesc.shape;
                outRole = outDesc.role;
                outPane = outDesc.pane;
            }

            const keyStr = String(outIdx);
            const hasOv = Object.prototype.hasOwnProperty.call(cfg.outputs, keyStr);
            const ov = hasOv ? cfg.outputs[keyStr] : defaultOutputOverride();
            if (hasOv && ov.enabled !== null && !ov.enabled) {
                continue;
            }

            const paneChoice = hasOv && ov.pane !== '' ? ov.pane : cfg.pane;
            let dest: PaneDestination;
            try {
                dest = parsePaneDestination(paneChoice, outPane);
            } catch (err) {
                const msg = err instanceof Error ? err.message : String(err);
                throw new Error(`indicator[${indIdx}] (${cfg.identifier}) output ${outIdx}: ${msg}`);
            }

            if (hasOv && ov.renderAs !== '' && ov.renderAs !== 'line' && ov.renderAs !== 'lineArea') {
                throw new Error(
                    `indicator[${indIdx}] (${cfg.identifier}) output ${outIdx}: invalid renderAs "${ov.renderAs}" (expected line or lineArea)`,
                );
            }

            if (dest === PaneDestination.Own && (!hasOv || ov.group === '')) {
                if (outShape === Shape.Heatmap) {
                    ownHeatmapCount++;
                }
                if (outShape === Shape.Scalar) {
                    ownScalarCount++;
                }
                if (outRole === Role.Oscillator) {
                    hasOwnOscillator = true;
                }
                if (outRole === Role.BoundedOscillator) {
                    hasOwnBoundedOscillator = true;
                }
            }

            prelim.push({
                outputIdx: outIdx,
                mnemonic,
                description,
                outShape,
                role: outRole,
                dest,
                override: ov,
                hasOverride: hasOv,
            });
        }

        const overlayHeatmapAndLines = ownHeatmapCount === 1 && ownScalarCount > 0;

        for (const item of prelim) {
            const displayMnemonic =
                item.hasOverride && item.override.mnemonic.trim() !== ''
                    ? item.override.mnemonic.trim()
                    : item.mnemonic;

            const baseKey = deriveOutputKey(
                cfg.key,
                meta.mnemonic,
                item.mnemonic,
                item.outputIdx,
                outputCount,
                item.override,
            );
            const seriesKey = allocateUniqueKey(baseKey, usedKeys);
            const groupKey =
                item.dest === PaneDestination.Own
                    ? resolveOwnPaneGroupKey(
                          indIdx,
                          item.outputIdx,
                          item.outShape,
                          item.role,
                          item.override.group,
                          overlayHeatmapAndLines,
                          hasOwnOscillator,
                          hasOwnBoundedOscillator,
                      )
                    : '';

            allSpecs.push({
                indicatorIdx: indIdx,
                outputIdx: item.outputIdx,
                seriesKey,
                mnemonic: displayMnemonic,
                description: item.description,
                outputShape: item.outShape,
                role: item.role,
                targetPane: item.dest,
                groupKey,
                override: item.override,
                hasOverride: item.hasOverride,
            });
        }
    }

    return allSpecs;
}

function normalizeZero(val: number): number {
    return Object.is(val, -0) ? 0 : val;
}

function nullableNum(val: number): number | null {
    if (!Number.isFinite(val)) {
        return null;
    }
    return normalizeZero(val);
}

function buildSeriesEntry(
    seriesType: string,
    mnemonic: string,
    description: string,
    data: unknown[],
    annotationType = '',
): SeriesEntry {
    const entry: SeriesEntry = { type: seriesType, data: [] };
    const ordered: Record<string, unknown> = { type: seriesType };
    if (mnemonic !== '') {
        ordered.mnemonic = mnemonic;
    }
    if (description !== '') {
        ordered.description = description;
    }
    if (annotationType !== '') {
        ordered.annotationType = annotationType;
    }
    ordered.data = data;
    return ordered as unknown as SeriesEntry;
}

function buildPrimarySeriesData(
    kind: DataKind,
    records: CsvRecord[],
    windowIndices: number[],
    windowTimes: string[],
): unknown[] {
    const points: unknown[] = [];
    switch (kind) {
        case DataKind.OHLCV:
            for (let pos = 0; pos < windowIndices.length; pos++) {
                const rec = records[windowIndices[pos]];
                const bar = rec.bar!;
                const pt: Record<string, unknown> = {
                    time: windowTimes[pos],
                    open: normalizeZero(bar.open),
                    high: normalizeZero(bar.high),
                    low: normalizeZero(bar.low),
                    close: normalizeZero(bar.close),
                };
                if (rec.hasBarVolume) {
                    pt.volume = normalizeZero(bar.volume);
                }
                points.push(pt);
            }
            return points;

        case DataKind.TRADE:
            for (let pos = 0; pos < windowIndices.length; pos++) {
                const rec = records[windowIndices[pos]];
                const trade = rec.trade!;
                const pt: Record<string, unknown> = {
                    time: windowTimes[pos],
                    price: normalizeZero(trade.price),
                };
                if (rec.hasTradeVolume) {
                    pt.volume = normalizeZero(trade.volume);
                }
                points.push(pt);
            }
            return points;

        case DataKind.QUOTE:
            for (let pos = 0; pos < windowIndices.length; pos++) {
                const rec = records[windowIndices[pos]];
                const quote = rec.quote!;
                const pt: Record<string, unknown> = {
                    time: windowTimes[pos],
                    askPrice: normalizeZero(quote.askPrice),
                    bidPrice: normalizeZero(quote.bidPrice),
                };
                if (rec.hasQuoteSizes) {
                    pt.askSize = normalizeZero(quote.askSize);
                    pt.bidSize = normalizeZero(quote.bidSize);
                }
                points.push(pt);
            }
            return points;

        case DataKind.SCALAR:
            for (let pos = 0; pos < windowIndices.length; pos++) {
                const rec = records[windowIndices[pos]];
                const scalar = rec.scalar!;
                points.push({
                    time: windowTimes[pos],
                    value: normalizeZero(scalar.value),
                });
            }
            return points;
    }
}

function buildIndicatorSeriesEntry(
    spec: ResolvedOutputSpec,
    emittedOutputs: IndicatorOutput[][],
    windowIndices: number[],
    windowTimes: string[],
): SeriesEntry {
    if (spec.outputShape === Shape.Band) {
        const points: unknown[] = [];
        for (let pos = 0; pos < windowIndices.length; pos++) {
            const rowOut = emittedOutputs[pos][spec.indicatorIdx];
            let upperVal: number | null = null;
            let lowerVal: number | null = null;
            if (spec.outputIdx < rowOut.length) {
                const candidate = rowOut[spec.outputIdx];
                if (
                    candidate instanceof Band &&
                    !Number.isNaN(candidate.lower) &&
                    !Number.isNaN(candidate.upper)
                ) {
                    upperVal = nullableNum(candidate.upper);
                    lowerVal = nullableNum(candidate.lower);
                }
            }
            points.push({
                time: windowTimes[pos],
                upper: upperVal,
                lower: lowerVal,
            });
        }
        return buildSeriesEntry('band', spec.mnemonic, spec.description, points);
    }

    if (spec.outputShape === Shape.Heatmap) {
        const points: unknown[] = [];
        let fallbackFirst = 0;
        let fallbackLast = 0;
        let fallbackRes = 0;
        let hasFallback = false;

        for (let pos = 0; pos < windowIndices.length; pos++) {
            const rowOut = emittedOutputs[pos][spec.indicatorIdx];
            if (spec.outputIdx < rowOut.length) {
                const candidate = rowOut[spec.outputIdx];
                if (
                    candidate instanceof Heatmap &&
                    Number.isFinite(candidate.parameterFirst) &&
                    Number.isFinite(candidate.parameterLast)
                ) {
                    fallbackFirst = candidate.parameterFirst;
                    fallbackLast = candidate.parameterLast;
                    if (
                        Number.isFinite(candidate.parameterResolution) &&
                        candidate.parameterResolution > 0
                    ) {
                        fallbackRes = candidate.parameterResolution;
                    }
                    hasFallback = true;
                    break;
                }
            }
        }

        for (let pos = 0; pos < windowIndices.length; pos++) {
            const rowOut = emittedOutputs[pos][spec.indicatorIdx];
            let paramFirst = fallbackFirst;
            let paramLast = fallbackLast;
            let paramRes = fallbackRes;
            let minVal: number | null = null;
            let maxVal: number | null = null;
            let valuesList: Array<number | null> = [];

            if (spec.outputIdx < rowOut.length) {
                const candidate = rowOut[spec.outputIdx];
                if (candidate instanceof Heatmap) {
                    if (Number.isFinite(candidate.parameterFirst)) {
                        paramFirst = candidate.parameterFirst;
                    } else if (!hasFallback) {
                        paramFirst = 0;
                    }
                    if (Number.isFinite(candidate.parameterLast)) {
                        paramLast = candidate.parameterLast;
                    } else if (!hasFallback) {
                        paramLast = 0;
                    }
                    if (
                        Number.isFinite(candidate.parameterResolution) &&
                        candidate.parameterResolution > 0
                    ) {
                        paramRes = candidate.parameterResolution;
                    }
                    if (!candidate.isEmpty()) {
                        minVal = nullableNum(candidate.valueMin);
                        maxVal = nullableNum(candidate.valueMax);
                        valuesList = candidate.values.map((rawVal) => nullableNum(rawVal));
                    }
                }
            }

            const pt: Record<string, unknown> = {
                time: windowTimes[pos],
                parameterFirst: normalizeZero(paramFirst),
                parameterLast: normalizeZero(paramLast),
            };
            if (paramRes !== 0) {
                pt.parameterResolution = normalizeZero(paramRes);
            }
            pt.valueMin = minVal;
            pt.valueMax = maxVal;
            pt.values = valuesList;
            points.push(pt);
        }
        return buildSeriesEntry('heatmap', spec.mnemonic, spec.description, points);
    }

    if (spec.outputShape === Shape.Levels) {
        const levelPoints: unknown[] = [];
        for (let pos = windowIndices.length - 1; pos >= 0; pos--) {
            const rowOut = emittedOutputs[pos][spec.indicatorIdx];
            if (spec.outputIdx >= rowOut.length) {
                continue;
            }
            const candidate = rowOut[spec.outputIdx];
            if (!(candidate instanceof Levels) || candidate.isEmpty()) {
                continue;
            }
            for (const lv of candidate.levels) {
                if (Number.isFinite(lv.value)) {
                    levelPoints.push({ value: normalizeZero(lv.value) });
                }
            }
            break;
        }
        return buildSeriesEntry(
            'annotation',
            spec.mnemonic,
            spec.description,
            levelPoints,
            'hline-multi',
        );
    }

    if (spec.outputShape === Shape.Polyline) {
        const segments: unknown[] = [];
        for (let pos = windowIndices.length - 1; pos >= 0; pos--) {
            const rowOut = emittedOutputs[pos][spec.indicatorIdx];
            if (spec.outputIdx >= rowOut.length) {
                continue;
            }
            const candidate = rowOut[spec.outputIdx];
            if (!(candidate instanceof Polyline) || candidate.points.length < 2) {
                continue;
            }
            for (let ptIdx = 0; ptIdx < candidate.points.length - 1; ptIdx++) {
                const pt1 = candidate.points[ptIdx];
                const pt2 = candidate.points[ptIdx + 1];
                const winIdx1 = pos - pt1.offset;
                const winIdx2 = pos - pt2.offset;
                if (
                    winIdx1 < 0 ||
                    winIdx1 >= windowTimes.length ||
                    winIdx2 < 0 ||
                    winIdx2 >= windowTimes.length
                ) {
                    continue;
                }
                if (!Number.isFinite(pt1.value) || !Number.isFinite(pt2.value)) {
                    continue;
                }
                segments.push({
                    time1: windowTimes[winIdx1],
                    value1: normalizeZero(pt1.value),
                    time2: windowTimes[winIdx2],
                    value2: normalizeZero(pt2.value),
                });
            }
            break;
        }
        return buildSeriesEntry('annotation', spec.mnemonic, spec.description, segments, 'line');
    }

    const scalarPoints: unknown[] = [];
    for (let pos = 0; pos < windowIndices.length; pos++) {
        const rowOut = emittedOutputs[pos][spec.indicatorIdx];
        let valNum: number | null = null;
        if (spec.outputIdx < rowOut.length) {
            const candidate = rowOut[spec.outputIdx];
            if (candidate instanceof Scalar) {
                valNum = nullableNum(candidate.value);
            }
        }
        scalarPoints.push({
            time: windowTimes[pos],
            value: valNum,
        });
    }
    return buildSeriesEntry('scalar', spec.mnemonic, spec.description, scalarPoints);
}

function serializeHorizontal(spec: HorizontalSpec): Record<string, unknown> {
    const out: Record<string, unknown> = { value: normalizeZero(spec.value) };
    if (spec.color !== '') {
        out.color = spec.color;
    }
    if (spec.width !== 0) {
        out.width = normalizeZero(spec.width);
    }
    if (spec.dash !== '') {
        out.dash = spec.dash;
    }
    return out;
}

function newPaneState(height: unknown, series: string[] = []): PaneState {
    return {
        series,
        height,
        valueFormat: ',.2f',
        valueMarginPercentageFactor: 0.05,
        heatmap: null,
        bands: [],
        lineAreas: [],
        horizontals: [],
        lines: [],
        annotations: [],
    };
}

function finalizePaneState(state: PaneState): Record<string, unknown> {
    const pane: Record<string, unknown> = {};
    if (state.series.length > 0) {
        pane.series = state.series;
    }
    if (state.height !== undefined && state.height !== null) {
        pane.height = state.height;
    }
    if (state.valueFormat !== '') {
        pane.valueFormat = state.valueFormat;
    }
    pane.valueMarginPercentageFactor = state.valueMarginPercentageFactor;
    if (state.heatmap !== null) {
        pane.heatmap = state.heatmap;
    }
    if (state.bands.length > 0) {
        pane.bands = state.bands;
    }
    if (state.lineAreas.length > 0) {
        pane.lineAreas = state.lineAreas;
    }
    if (state.horizontals.length > 0) {
        pane.horizontals = state.horizontals;
    }
    if (state.lines.length > 0) {
        pane.lines = state.lines;
    }
    if (state.annotations.length > 0) {
        pane.annotations = state.annotations;
    }
    return pane;
}

function buildStudyLayout(
    cfg: StudyConfig,
    primaryKey: string,
    specs: ResolvedOutputSpec[],
): StudyLayoutFile {
    const opts = cfg.layout;
    const defaultInterp = opts.interpolation.trim() || 'linear';
    const priceHeight =
        opts.pricePaneHeight === undefined || opts.pricePaneHeight === null
            ? 300
            : opts.pricePaneHeight;
    const indHeight =
        opts.indicatorPaneHeight === undefined || opts.indicatorPaneHeight === null
            ? 80
            : opts.indicatorPaneHeight;
    const hmHeight =
        opts.heatmapPaneHeight === undefined || opts.heatmapPaneHeight === null
            ? 120
            : opts.heatmapPaneHeight;

    const pricePane = newPaneState(priceHeight, [primaryKey]);
    const indicatorPanes: PaneState[] = [];
    const paneIndexByGroup = new Map<string, number>();
    const firstOwnPaneByIndicator = new Map<number, number>();

    let lineColorIdx = 0;
    let bandColorIdx = 0;
    let areaColorIdx = 0;

    const nextLineColor = (custom: string): string => {
        const trimmed = custom.trim();
        if (trimmed !== '') {
            return trimmed;
        }
        const chosen = DEFAULT_LINE_PALETTE[lineColorIdx % DEFAULT_LINE_PALETTE.length];
        lineColorIdx++;
        return chosen;
    };
    const nextBandColor = (custom: string): string => {
        const trimmed = custom.trim();
        if (trimmed !== '') {
            return trimmed;
        }
        const chosen = DEFAULT_BAND_PALETTE[bandColorIdx % DEFAULT_BAND_PALETTE.length];
        bandColorIdx++;
        return chosen;
    };
    const nextAreaColor = (custom: string): string => {
        const trimmed = custom.trim();
        if (trimmed !== '') {
            return trimmed;
        }
        const chosen = DEFAULT_AREA_PALETTE[areaColorIdx % DEFAULT_AREA_PALETTE.length];
        areaColorIdx++;
        return chosen;
    };

    const appendSpecToPane = (paneState: PaneState, spec: ResolvedOutputSpec): void => {
        const interp = spec.override.interpolation.trim() || defaultInterp;
        const lineWidth =
            spec.override.width !== null && spec.override.width > 0 ? spec.override.width : 1.5;

        if (spec.outputShape === Shape.Heatmap) {
            const gradient =
                spec.override.gradient === undefined || spec.override.gradient === null
                    ? 'viridis'
                    : spec.override.gradient;
            const invert =
                spec.override.invertGradient === null ? false : spec.override.invertGradient;
            const hmOverlay: Record<string, unknown> = { series: spec.seriesKey };
            if (gradient !== '') {
                hmOverlay.gradient = gradient;
            }
            hmOverlay.invertGradient = invert;
            paneState.heatmap = hmOverlay;
            paneState.height = hmHeight;
            paneState.valueFormat = ',.0f';
        } else if (spec.outputShape === Shape.Band) {
            const bandOverlay: Record<string, unknown> = {
                series: spec.seriesKey,
                color: nextBandColor(spec.override.color),
            };
            if (interp !== '') {
                bandOverlay.interpolation = interp;
            }
            paneState.bands.push(bandOverlay);
        } else if (spec.outputShape === Shape.Levels || spec.outputShape === Shape.Polyline) {
            const annType = spec.outputShape === Shape.Levels ? 'hline-multi' : 'line';
            const annOverlay: Record<string, unknown> = {
                type: annType,
                series: spec.seriesKey,
            };
            const chosenColor = nextLineColor(spec.override.color);
            if (chosenColor !== '') {
                annOverlay.color = chosenColor;
            }
            if (lineWidth !== 0) {
                annOverlay.width = normalizeZero(lineWidth);
            }
            if (spec.override.dash !== '') {
                annOverlay.dash = spec.override.dash;
            }
            paneState.annotations.push(annOverlay);
        } else {
            const renderAsArea =
                spec.override.renderAs === 'lineArea' ||
                (spec.override.renderAs === '' && spec.role === Role.Histogram);
            if (renderAsArea) {
                const baseline = spec.override.baseline === null ? 0 : spec.override.baseline;
                const areaOverlay: Record<string, unknown> = {
                    series: spec.seriesKey,
                    value: normalizeZero(baseline),
                    color: nextAreaColor(spec.override.color),
                };
                if (interp !== '') {
                    areaOverlay.interpolation = interp;
                }
                paneState.lineAreas.push(areaOverlay);
            } else {
                const lineOverlay: Record<string, unknown> = { series: spec.seriesKey };
                const chosenColor = nextLineColor(spec.override.color);
                if (chosenColor !== '') {
                    lineOverlay.color = chosenColor;
                }
                if (lineWidth !== 0) {
                    lineOverlay.width = normalizeZero(lineWidth);
                }
                if (spec.override.dash !== '') {
                    lineOverlay.dash = spec.override.dash;
                }
                if (interp !== '') {
                    lineOverlay.interpolation = interp;
                }
                paneState.lines.push(lineOverlay);
            }
        }

        for (const horiz of spec.override.horizontals) {
            paneState.horizontals.push(serializeHorizontal(horiz));
        }
    };

    for (const spec of specs) {
        if (spec.targetPane === PaneDestination.None) {
            continue;
        }
        if (spec.targetPane === PaneDestination.Price) {
            appendSpecToPane(pricePane, spec);
        } else if (spec.targetPane === PaneDestination.Own) {
            let paneIdx = paneIndexByGroup.get(spec.groupKey);
            if (paneIdx === undefined) {
                paneIdx = indicatorPanes.length;
                paneIndexByGroup.set(spec.groupKey, paneIdx);
                indicatorPanes.push(newPaneState(indHeight));
            }
            if (
                !firstOwnPaneByIndicator.has(spec.indicatorIdx) &&
                spec.outputShape !== Shape.Heatmap
            ) {
                firstOwnPaneByIndicator.set(spec.indicatorIdx, paneIdx);
            }
            appendSpecToPane(indicatorPanes[paneIdx], spec);
            if (!firstOwnPaneByIndicator.has(spec.indicatorIdx)) {
                firstOwnPaneByIndicator.set(spec.indicatorIdx, paneIdx);
            }
        }
    }

    for (let indIdx = 0; indIdx < cfg.indicators.length; indIdx++) {
        const indCfg = cfg.indicators[indIdx];
        if (indCfg.horizontals.length === 0) {
            continue;
        }
        const serialized = indCfg.horizontals.map((horiz) => serializeHorizontal(horiz));
        const ownPaneIdx = firstOwnPaneByIndicator.get(indIdx);
        if (ownPaneIdx !== undefined) {
            indicatorPanes[ownPaneIdx].horizontals.push(...serialized);
        } else if (indCfg.pane.trim().toLowerCase() === 'price') {
            pricePane.horizontals.push(...serialized);
        }
    }

    const width = opts.width === undefined || opts.width === null ? '100%' : opts.width;
    let widthMin = opts.widthMin;
    if (widthMin === null && opts.widthMax === null) {
        widthMin = 600;
    }

    const axisLeft = opts.axisLeft === null ? true : opts.axisLeft;
    const axisRight = opts.axisRight === null ? false : opts.axisRight;
    const crosshair = opts.crosshair === null ? true : opts.crosshair;
    const volumeInPrice = opts.volumeInPricePane === null ? true : opts.volumeInPricePane;
    const showNav = opts.nav === null ? true : opts.nav;
    const timeAnnFmt = opts.timeAnnotationFormat.trim() || '%Y-%m-%d';
    const timeTicksFmt = opts.timeTicksFormat.trim() || '%Y-%m-%d';

    const layoutDoc: StudyLayoutFile = {};
    if (cfg.description !== '') {
        layoutDoc.description = cfg.description;
    }
    layoutDoc.width = width;
    if (widthMin !== null) {
        layoutDoc.widthMin = widthMin;
    }
    if (opts.widthMax !== null) {
        layoutDoc.widthMax = opts.widthMax;
    }
    layoutDoc.margin = { left: 0, top: 5, right: 0, bottom: 5 };
    layoutDoc.axisLeft = axisLeft;
    layoutDoc.axisRight = axisRight;
    layoutDoc.crosshair = crosshair;
    layoutDoc.volumeInPricePane = volumeInPrice;
    if (opts.linearView !== '') {
        layoutDoc.linearView = opts.linearView;
    }
    layoutDoc.timeAnnotationFormat = timeAnnFmt;
    layoutDoc.timeTicksFormat = timeTicksFmt;
    if (opts.timeTicks !== null) {
        layoutDoc.timeTicks = opts.timeTicks;
    }
    if (!showNav) {
        layoutDoc.nav = false;
    }
    layoutDoc.pricePane = finalizePaneState(pricePane);
    layoutDoc.indicatorPanes = indicatorPanes.map((paneState) => finalizePaneState(paneState));
    if (showNav) {
        layoutDoc.navigationPane = {
            height: 30,
            hasLine: false,
            hasArea: true,
            hasTimeAxis: true,
        };
    }

    return mergeLayout(layoutDoc, opts.viewerOptions ?? {}) as StudyLayoutFile;
}

export function buildStudy(
    cfg: StudyConfig,
    records: CsvRecord[],
): { dataFile: StudyDataFile; layoutFile: StudyLayoutFile } {
    const kind = parseDataKind(cfg.data.type);
    const zone = new DataTimeZone(cfg.data.dataTimeZone);
    records = resolveRecords(records, zone);
    const { windowIndices, feedIndices } = selectWindowIndices(records, cfg.data, zone);

    const indicators: Indicator[] = cfg.indicators.map((entry, indIdx) => {
        try {
            const ident = resolveIdentifier(entry.identifier);
            return createIndicator(ident, entry.params ?? undefined);
        } catch (err) {
            const msg = err instanceof Error ? err.message : String(err);
            throw new Error(`indicator[${indIdx}] (${entry.identifier}): ${msg}`);
        }
    });

    const usedKeys = new Set<string>();
    const primaryKey = allocateUniqueKey(derivePrimaryKey(cfg.data), usedKeys);
    const primaryMnemonic = cfg.data.mnemonic.trim() || primaryKey;

    const specs = resolveOutputSpecs(cfg.indicators, indicators, usedKeys);

    const emitPositionByRecord = new Map<number, number>();
    for (let winPos = 0; winPos < windowIndices.length; winPos++) {
        emitPositionByRecord.set(windowIndices[winPos], winPos);
    }

    const emittedOutputs: IndicatorOutput[][] = Array.from({ length: windowIndices.length }, () =>
        Array.from({ length: indicators.length }, () => []),
    );

    for (const recIdx of feedIndices) {
        const rec = records[recIdx];
        const winPos = emitPositionByRecord.get(recIdx);
        for (let indIdx = 0; indIdx < indicators.length; indIdx++) {
            const out = updateIndicatorWithRecord(indicators[indIdx], kind, rec);
            if (winPos !== undefined) {
                emittedOutputs[winPos][indIdx] = out;
            }
        }
    }

    const windowTimes = windowIndices.map((recIdx) => records[recIdx].timeText!);

    const seriesEntries: Array<[string, SeriesEntry]> = [
        [
            primaryKey,
            buildSeriesEntry(
                dataKindSeriesType(kind),
                primaryMnemonic,
                cfg.data.description,
                buildPrimarySeriesData(kind, records, windowIndices, windowTimes),
            ),
        ],
    ];

    for (const spec of specs) {
        if (spec.targetPane === PaneDestination.None) {
            continue;
        }
        seriesEntries.push([
            spec.seriesKey,
            buildIndicatorSeriesEntry(spec, emittedOutputs, windowIndices, windowTimes),
        ]);
    }

    const dataFile: StudyDataFile = {
        description: cfg.description !== '' ? cfg.description : undefined,
        seriesEntries,
    };
    const layoutFile = buildStudyLayout(cfg, primaryKey, specs);
    return { dataFile, layoutFile };
}

function indentMultiline(block: string, prefix: string): string {
    return block
        .split('\n')
        .map((line, idx) => (idx === 0 ? line : prefix + line))
        .join('\n');
}

export function serializeStudyData(dataFile: StudyDataFile): string {
    const lines: string[] = ['{'];
    if (dataFile.description !== undefined && dataFile.description !== '') {
        lines.push(`  "description": ${JSON.stringify(dataFile.description)},`);
    }
    if (dataFile.seriesEntries.length === 0) {
        lines.push('  "series": {}');
    } else {
        lines.push('  "series": {');
        for (let idx = 0; idx < dataFile.seriesEntries.length; idx++) {
            const [key, entry] = dataFile.seriesEntries[idx];
            const formattedEntry = indentMultiline(JSON.stringify(entry, null, 2), '    ');
            const comma = idx < dataFile.seriesEntries.length - 1 ? ',' : '';
            lines.push(`    ${JSON.stringify(key)}: ${formattedEntry}${comma}`);
        }
        lines.push('  }');
    }
    lines.push('}');
    return lines.join('\n') + '\n';
}

export function serializeStudyLayout(layoutFile: StudyLayoutFile): string {
    return JSON.stringify(layoutFile, null, 2) + '\n';
}
