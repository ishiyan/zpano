import { existsSync, mkdtempSync, readFileSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';
import { DataKind, parseCsv, parseTimestamp } from './csv.js';
import { resolveOutputPaths, run } from './main.js';
import { buildStudy, parseStudyConfig, serializeStudyData } from './study.js';

describe('istudy CLI utility', () => {
    for (const [identifier, heatmapCount] of [['goertzelCycleSpectrum', 3], ['completeCycleScanner', 2]] as const) {
        it(`serializes populated ${identifier} heatmaps after warmup`, () => {
            const lines: string[] = [];
            for (let i = 0; i < 140; i++) {
                const hour = String(Math.floor(i / 60)).padStart(2, '0');
                const minute = String(i % 60).padStart(2, '0');
                const price = 100 + i * 0.15 + 10 * Math.sin(2 * Math.PI * i / 18);
                lines.push(`2024-01-01T${hour}:${minute}:00Z;${price.toFixed(4)};1000`);
            }
            const records = parseCsv(lines.join('\n'), DataKind.TRADE, ';', false);
            const cfg = parseStudyConfig(JSON.stringify({
                data: { file: 'synthetic.csv', type: 'trade', dataTimeZone: 'UTC' },
                indicators: [{ identifier, params: {
                    window: 128, minPeriod: 5, maxPeriod: 48, smoothing: 1600,
                    ...(identifier === 'goertzelCycleSpectrum' ? { step: 1 } : {}),
                } }],
            }));
            const built = buildStudy(cfg, records);
            const data = JSON.parse(serializeStudyData(built.dataFile));
            const series = Object.values(data.series) as Array<{ type: string; data: Array<{
                parameterFirst: number; parameterLast: number; parameterResolution: number;
                valueMin: number | null; valueMax: number | null; values: Array<number | null>;
            }> }>;
            const heatmaps = series.filter(item => item.type === 'heatmap');
            expect(heatmaps.length).toBe(heatmapCount);
            const panes = built.layoutFile.indicatorPanes as Array<{ heatmap?: unknown }>;
            expect(panes.filter(pane => pane.heatmap).length).toBe(heatmapCount);
            for (const heatmap of heatmaps) {
                expect(heatmap.data.length).toBe(140);
                for (const [i, point] of heatmap.data.entries()) {
                    expect(point.parameterFirst).toBe(5);
                    expect(point.parameterLast).toBe(48);
                    expect(point.parameterResolution).toBe(1);
                    if (i < 127) {
                        expect(point.valueMin).toBeNull();
                        expect(point.valueMax).toBeNull();
                        expect(point.values.every(value => value === null)).toBeTrue();
                        continue;
                    }
                    expect(point.values.length).toBe(44);
                    expect(point.values.every(value => value !== null && Number.isFinite(value))).toBeTrue();
                    const values = point.values as number[];
                    expect(point.valueMin).toBeCloseTo(Math.min(...values), 13);
                    expect(point.valueMax).toBeCloseTo(Math.max(...values), 13);
                }
            }
        });
    }

    it('parses valid ISO and extended timestamps with sub-millisecond precision', () => {
        const cases: Array<[string, string]> = [
            ['1999/01/04', '1999-01-04T00:00:00Z'],
            ['1999/01/04 00:00', '1999-01-04T00:00:00Z'],
            ['1999/01/04 00:00:00', '1999-01-04T00:00:00Z'],
            ['1999/01/04 00:00:00.0000000', '1999-01-04T00:00:00Z'],
            ['1999-01-04', '1999-01-04T00:00:00Z'],
            ['1999-01-04 00:00', '1999-01-04T00:00:00Z'],
            ['1999-01-04 00:00:00', '1999-01-04T00:00:00Z'],
            ['1999-01-04 00:00:00.0000000', '1999-01-04T00:00:00Z'],
            ['19990104', '1999-01-04T00:00:00Z'],
            ['19990104 00:00', '1999-01-04T00:00:00Z'],
            ['19990104 00:00:00', '1999-01-04T00:00:00Z'],
            ['19990104 00:00:00.0000000', '1999-01-04T00:00:00Z'],
            ['2020-02-29T14:35:09.5Z', '2020-02-29T14:35:09.5Z'],
            ['2020-06-15 09:30:01.03125', '2020-06-15T09:30:01.03125Z'],
            ['2020-06-15T09:30:01.1234567Z', '2020-06-15T09:30:01.1234567Z'],
            ['1999-01-04T0430', '1999-01-04T04:30:00Z'],
            ['19990104T043030.25Z', '1999-01-04T04:30:30.25Z'],
            ['1999-01-04T10:00+02', '1999-01-04T08:00:00Z'],
            ['1999-01-04 10:00:00-05:30', '1999-01-04T15:30:00Z'],
            ['1999-01-04T10:00:00.100+0130', '1999-01-04T08:30:00.1Z'],
        ];
        for (const [raw, expected] of cases) {
            expect(parseTimestamp(raw).formatUtc()).toBe(expected);
        }
    });

    it('rejects invalid timestamps and invalid configs', () => {
        const invalidTimestamps = [
            '',
            '1999010',
            '1999/01-04',
            '1999-01/04',
            '1999-02-29',
            '2021-04-31',
            '2021-13-01',
            '2021-00-10',
            '1999-01-04_00:00',
            '1999-01-04 04:30.5',
            '1999-01-04 0430.5',
            '1999-01-04 0430:00',
            '1999-01-04 04:3000',
            '1999-01-04 00:00:00.',
            '1999-01-04 00:00:00.12345678',
            '1999-01-04 24:00:00',
            '1999-01-04 12:60:00',
            '1999-01-04 12:00:60',
            '1999-01-04 12:00:00+2',
            '1999-01-04 12:00:00+24:00',
            '1999-01-04 12:00:00+02:60',
            '1999-01-04 12:00:00UTC',
        ];
        for (const input of invalidTimestamps) {
            expect(() => parseTimestamp(input)).toThrow();
        }

        expect(() =>
            parseStudyConfig('{"data":{"file":"a.csv","type":"ohlcv"},"indicators":[],"extra":1}'),
        ).toThrow();
        expect(() =>
            parseStudyConfig('{"data":{"file":"a.csv","type":"ohlcv"},"indicators":[]} {}'),
        ).toThrow();
        expect(() =>
            parseStudyConfig('{"data":{"file":"a.csv","type":"ohlcv","last":0},"indicators":[]}'),
        ).toThrow();
    });

    it('handles warmup windowing, quote entities, and layout overrides', () => {
        const lines: string[] = [];
        for (let day = 1; day <= 20; day++) {
            const dd = String(day).padStart(2, '0');
            lines.push(`2020-01-${dd};${100 + day};${102 + day};${99 + day};${101 + day};${1000 + day}`);
        }
        const records = parseCsv(lines.join('\n'), DataKind.OHLCV, ';', false);

        const cfgWarm = parseStudyConfig(
            JSON.stringify({
                data: { file: 'bars.csv', type: 'ohlcv', last: 5, warmup: true },
                indicators: [{ identifier: 'simpleMovingAverage', params: { length: 10 } }],
            }),
        );
        const warmRes = buildStudy(cfgWarm, records);
        const warmData = JSON.parse(serializeStudyData(warmRes.dataFile));
        expect(warmData.series['sma-10'].data.length).toBe(5);
        expect(warmData.series['sma-10'].data[0].value).not.toBeNull();

        const quoteCsv =
            '2024-01-01T10:00:00Z;101.0;100.0;200;300\n' +
            '2024-01-01T10:01:00Z;102.0;101.0;250;350\n' +
            '2024-01-01T10:02:00Z;103.0;102.0;260;360\n' +
            '2024-01-01T10:03:00Z;104.0;103.0;270;370\n';
        const quoteRecords = parseCsv(quoteCsv, DataKind.QUOTE, ';', false);
        expect(quoteRecords[0].quote!.askPrice).toBeCloseTo(101.0, 13);
        expect(quoteRecords[0].quote!.bidPrice).toBeCloseTo(100.0, 13);

        expect(resolveOutputPaths('out/my-study.json')).toEqual([
            'out/my-study-data.json',
            'out/my-study-layout.json',
        ]);
    });

    it('runs against RDSA settings when input CSV is available', () => {
        const settingsPath = resolve('cmd/istudy/settings.json');
        const rdsaCsv = resolve('../to-convert/indicator-study/input/xams_rdsa_gb00b03mlx29.csv');
        if (!existsSync(rdsaCsv) || !existsSync(settingsPath)) {
            return;
        }
        const tempDir = mkdtempSync(join(tmpdir(), 'istudy-ts-'));
        try {
            const outPrefix = join(tempDir, 'rdsa');
            run([settingsPath, outPrefix], true);
            const parsed = JSON.parse(readFileSync(`${outPrefix}-data.json`, 'utf8'));
            expect(parsed.series.rdsa.type).toBe('bar');
            expect(parsed.series.rdsa.data.length).toBe(5550);
        } finally {
            rmSync(tempDir, { recursive: true, force: true });
        }
    });
});

// These cases are shared with every other implementation and the CLI parity check.
describe('istudy dataTimeZone', () => {
    it('matches the shared timezone fixtures', () => {
        const fixtures = JSON.parse(readFileSync(resolve('../testdata/istudy/timezones.json'), 'utf8'));
        for (const test of [...fixtures.valid, ...fixtures.invalid]) {
            const evaluate = (): string => {
                const cfg = parseStudyConfig(JSON.stringify({
                    data: { file: 'input.csv', type: 'scalar', dataTimeZone: test.zone }, indicators: [],
                }));
                const records = parseCsv(`${test.input};1`, DataKind.SCALAR, ';', false);
                return JSON.parse(serializeStudyData(buildStudy(cfg, records).dataFile)).series.input.data[0].time;
            };
            if (test.expected) expect(evaluate()).withContext(`${test.zone}: ${test.input}`).toBe(test.expected);
            else expect(evaluate).withContext(`${test.zone}: ${test.input}`).toThrow();
        }
    });
});

describe('istudy layout viewer settings', () => {
    it('preserves annotations and merges the shared layout fixtures without mutating settings', () => {
        const fixtures = JSON.parse(readFileSync(resolve('../testdata/istudy/layouts.json'), 'utf8'));
        const atPath = (value: any, path: Array<string | number>): any => path.reduce((node, key) => node[key], value);
        for (const test of fixtures.cases) {
            const cfg = parseStudyConfig(JSON.stringify(test.settings));
            const kind = cfg.data.type === 'trade' ? DataKind.TRADE : DataKind.SCALAR;
            const records = parseCsv(test.csv, kind, ';', false);
            const first = buildStudy(cfg, records).layoutFile;
            expect(buildStudy(cfg, records).layoutFile).withContext(test.name).toEqual(first);
            if (test.expected) expect(first).withContext(test.name).toEqual(test.expected);
            if (test.expectedSubset) expect(first).withContext(test.name).toEqual(jasmine.objectContaining({ pricePane: jasmine.objectContaining(test.expectedSubset.pricePane) }));
            for (const check of test.expectedCounts ?? []) expect(atPath(first, check.path).length).toBe(check.value);
            for (const check of test.arraySuffixes ?? []) expect(atPath(first, check.path).slice(-check.value.length)).toEqual(check.value);
        }
        for (const invalid of fixtures.invalidSettings) expect(() => parseStudyConfig(JSON.stringify(invalid))).toThrow();
    });
});
