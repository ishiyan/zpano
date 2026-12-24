import { Bar } from '../../../entities/bar.js';
import { BarComponent } from '../../../entities/bar-component.js';
import { Quote } from '../../../entities/quote.js';
import { QuoteComponent } from '../../../entities/quote-component.js';
import { Scalar } from '../../../entities/scalar.js';
import { Trade } from '../../../entities/trade.js';
import { TradeComponent } from '../../../entities/trade-component.js';
import { IndicatorIdentifier } from '../../core/indicator-identifier.js';
import { Heatmap } from '../../core/outputs/heatmap.js';
import { Shape } from '../../core/outputs/shape/shape.js';
import { createIndicator } from '../../factory/factory.js';
import { SwamiSwingWaveOutput } from './output.js';
import { SwamiSwingWaveParams, defaultParams } from './params.js';
import { SwamiSwingWave } from './swami-swing-wave.js';
import * as fixtures from './testdata.js';

const cases: [ReturnType<typeof defaultParams>, number[][], number[], number[]][] = [
    [{ minPeriod: 8, maxPeriod: 40, delta: 0.1 }, fixtures.expectedP08_P140_D0_1_HEATMAP,
        fixtures.expectedP08_P140_D0_1_MIN, fixtures.expectedP08_P140_D0_1_MAX],
    [{ minPeriod: 16, maxPeriod: 48, delta: 0.1 }, fixtures.expectedP016_P148_D0_1_HEATMAP,
        fixtures.expectedP016_P148_D0_1_MIN, fixtures.expectedP016_P148_D0_1_MAX],
    [{ minPeriod: 3, maxPeriod: 12, delta: 0.1 }, fixtures.expectedP03_P112_D0_1_HEATMAP,
        fixtures.expectedP03_P112_D0_1_MIN, fixtures.expectedP03_P112_D0_1_MAX],
    [{ minPeriod: 8, maxPeriod: 24, delta: 0.1 }, fixtures.expectedP08_P124_D0_1_HEATMAP,
        fixtures.expectedP08_P124_D0_1_MIN, fixtures.expectedP08_P124_D0_1_MAX],
    [{ minPeriod: 8, maxPeriod: 40, delta: 0.25 }, fixtures.expectedP08_P140_D0_25_HEATMAP,
        fixtures.expectedP08_P140_D0_25_MIN, fixtures.expectedP08_P140_D0_25_MAX],
    [{ minPeriod: 8, maxPeriod: 40, delta: 0.5 }, fixtures.expectedP08_P140_D0_5_HEATMAP,
        fixtures.expectedP08_P140_D0_5_MIN, fixtures.expectedP08_P140_D0_5_MAX],
    [{ minPeriod: 40, maxPeriod: 40, delta: 0.1 }, fixtures.expectedP040_P140_D0_1_HEATMAP,
        fixtures.expectedP040_P140_D0_1_MIN, fixtures.expectedP040_P140_D0_1_MAX],
    [{ minPeriod: 8, maxPeriod: 250, delta: 0.1 }, fixtures.expectedP08_P1250_D0_1_HEATMAP,
        fixtures.expectedP08_P1250_D0_1_MIN, fixtures.expectedP08_P1250_D0_1_MAX],
];

const stamp = new Date('2020-01-02T00:00:00Z');

describe('SwamiSwingWave', () => {
    for (const [params, heatmaps, minima, maxima] of cases) {
        it(`matches the reference for ${params.minPeriod}–${params.maxPeriod} at delta ${params.delta}`, () => {
            const indicator = new SwamiSwingWave(params);
            const warmup = params.maxPeriod + 1;
            const width = params.maxPeriod - params.minPeriod + 1;
            expect(indicator.warmupBars).toBe(warmup);
            expect([fixtures.testInput.length, heatmaps.length, minima.length, maxima.length])
                .toEqual([252, 252, 252, 252]);
            for (const [i, price] of fixtures.testInput.entries()) {
                const time = new Date(stamp.getTime() + i * 86400000);
                const column = indicator.update(price, time);
                expect(column.time).toBe(time);
                expect([column.parameterFirst, column.parameterLast, column.parameterResolution])
                    .toEqual([params.minPeriod, params.maxPeriod, 1]);
                expect(indicator.isPrimed()).toBe(i >= warmup);
                expect(heatmaps[i].length).toBe(width);
                if (i < warmup) {
                    expect(column.isEmpty()).toBeTrue();
                    expect([column.valueMin, column.valueMax, minima[i], maxima[i]].every(Number.isNaN)).toBeTrue();
                    expect(heatmaps[i].every(Number.isNaN)).toBeTrue();
                    continue;
                }
                expect(column.values.length).toBe(width);
                expect([column.valueMin, column.valueMax])
                    .toEqual([Math.min(...column.values), Math.max(...column.values)]);
                expect(Math.abs(column.valueMin - minima[i])).toBeLessThanOrEqual(1e-13);
                expect(Math.abs(column.valueMax - maxima[i])).toBeLessThanOrEqual(1e-13);
                for (const [j, value] of column.values.entries()) {
                    expect(Math.abs(value - heatmaps[i][j])).withContext(`bar ${i}, bin ${j}`).toBeLessThanOrEqual(1e-13);
                }
            }
            expect(indicator.samplesSeen).toBe(252);
        });
    }

    it('preserves state across skipped or invalid samples and owns each column', () => {
        const indicator = new SwamiSwingWave({ minPeriod: 3, maxPeriod: 5 });
        const samples = fixtures.testInput.slice(0, 12);
        expect(indicator.update(NaN).isEmpty()).toBeTrue();
        expect(indicator.update(samples[0]).isEmpty()).toBeTrue();
        expect(indicator.update(NaN).isEmpty()).toBeTrue();
        const columns = samples.slice(1, 7).map(price => indicator.update(price, stamp));
        expect(columns.slice(0, -1).every(column => column.isEmpty())).toBeTrue();
        const first = columns[columns.length - 1];
        const saved = [...first.values];
        const missing = indicator.update(NaN, stamp);
        expect(missing.time).toBe(stamp);
        expect(missing.isEmpty()).toBeTrue();
        expect([missing.valueMin, missing.valueMax].every(Number.isNaN)).toBeTrue();
        expect(() => indicator.update(Infinity)).toThrowError();
        expect(() => indicator.update(-Infinity)).toThrowError();
        expect(indicator.isPrimed()).toBeTrue();
        expect(indicator.samplesSeen).toBe(7);
        indicator.update(samples[7], stamp).values[0] = NaN;
        const following = samples.slice(8).map(price => indicator.update(price, stamp));
        expect(first.values).toEqual(saved);

        indicator.reset();
        expect(indicator.isPrimed()).toBeFalse();
        expect(indicator.samplesSeen).toBe(0);
        const replay = samples.map(price => indicator.update(price, stamp));
        expect(replay.slice(0, 6).every(column => column.isEmpty())).toBeTrue();
        expect(replay[6].values).toEqual(saved);
        expect(replay.slice(8)).toEqual(following);
    });

    it('uses the previous raw filter value when the normalization range is nearly flat', () => {
        const indicator = new SwamiSwingWave({ minPeriod: 8, maxPeriod: 8, delta: 0.5 });
        for (let i = 0; i < 9; i++) {
            indicator.update(-10);
        }
        expect(indicator.update(-10).values).toEqual([0]);
        indicator.reset();
        for (let i = 0; i < 499; i++) {
            indicator.update(20 * i);
        }
        const column = indicator.update(20 * 499);
        expect(column.values.length).toBe(1);
        expect(Math.abs(column.values[0] - 20 * Math.SQRT2)).toBeLessThanOrEqual(1e-10);
        expect([column.valueMin, column.valueMax]).toEqual([column.values[0], column.values[0]]);
    });

    it('routes entity components to a single timestamped heatmap', () => {
        const params: SwamiSwingWaveParams = {
            minPeriod: 3, maxPeriod: 5,
            barComponent: BarComponent.High, quoteComponent: QuoteComponent.Bid, tradeComponent: TradeComponent.Volume,
        };
        for (const [parameters, update] of [
            [params, (s: SwamiSwingWave, price: number) => s.updateScalar(new Scalar({ time: stamp, value: price }))],
            [params, (s: SwamiSwingWave, price: number) => s.updateBar(
                new Bar({ time: stamp, open: 10, high: price, low: 0, close: 10, volume: 0 }))],
            [params, (s: SwamiSwingWave, price: number) => s.updateQuote(new Quote({ time: stamp, bidPrice: price, askPrice: 200 }))],
            [params, (s: SwamiSwingWave, price: number) => s.updateTrade(new Trade({ time: stamp, price: 100, volume: price }))],
            [{}, (s: SwamiSwingWave, price: number) => s.updateBar(
                new Bar({ time: stamp, open: 10, high: 120, low: 0, close: price, volume: 0 }))],
        ] as const) {
            const indicator = new SwamiSwingWave(parameters);
            const control = new SwamiSwingWave(parameters);
            for (const price of fixtures.testInput.slice(0, 50)) {
                const output = update(indicator, price);
                expect(output.length).toBe(1);
                expect(output[0]).toBeInstanceOf(Heatmap);
                const column = output[0] as Heatmap;
                expect(column.time).toBe(stamp);
                expect(column.values).toEqual(control.update(price, stamp).values);
            }
        }
    });

    it('describes the heatmap and component mnemonics', () => {
        for (const [params, suffix] of [
            [{}, ''],
            [{ barComponent: BarComponent.Close, quoteComponent: QuoteComponent.Mid, tradeComponent: TradeComponent.Price }, ''],
            [{ barComponent: BarComponent.High }, ', h'],
            [{ quoteComponent: QuoteComponent.Bid }, ', b'],
            [{ tradeComponent: TradeComponent.Volume }, ', v'],
            [{ barComponent: BarComponent.High, quoteComponent: QuoteComponent.Bid }, ', h, b'],
            [{ barComponent: BarComponent.High, tradeComponent: TradeComponent.Volume }, ', h, v'],
            [{ quoteComponent: QuoteComponent.Bid, tradeComponent: TradeComponent.Volume }, ', b, v'],
        ] as const) {
            const metadata = new SwamiSwingWave(params).metadata();
            const mnemonic = `swasw(8, 40, 0.1${suffix})`;
            expect(metadata.identifier).toBe(IndicatorIdentifier.SwamiSwingWave);
            expect(metadata.mnemonic).toBe(mnemonic);
            expect(metadata.description).toContain('SWASW');
            expect(metadata.outputs.length).toBe(1);
            const [output] = metadata.outputs;
            expect([output.kind, output.shape, output.mnemonic]).toEqual([SwamiSwingWaveOutput.VALUE, Shape.Heatmap, mnemonic]);
        }
    });

    it('applies defaults and validates overrides through the factory', () => {
        const id = IndicatorIdentifier.SwamiSwingWave;
        expect((createIndicator(id) as SwamiSwingWave).parameters).toEqual(defaultParams());
        expect(createIndicator(id, { maxPeriod: 12, delta: 0.25, barComponent: BarComponent.High }).metadata().mnemonic)
            .toBe('swasw(8, 12, 0.25, h)');
        for (const params of [
            { minPeriod: 2 }, { minPeriod: true }, { maxPeriod: 7 }, { maxPeriod: 9.5 }, { maxPeriod: null },
            { delta: 0 }, { delta: 1 }, { delta: 1e-20 }, { delta: Infinity }, { delta: NaN },
            { barComponent: 255 }, { unknown: 0 },
        ]) {
            expect(() => createIndicator(id, params)).withContext(JSON.stringify(params)).toThrowError();
        }
    });
});
