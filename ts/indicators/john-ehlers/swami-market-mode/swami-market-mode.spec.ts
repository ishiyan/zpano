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
import { SwamiMarketModeOutput } from './output.js';
import { SwamiMarketModeParams, defaultParams, swamiMarketModeMnemonic } from './params.js';
import { SwamiMarketMode, SwamiMarketModeResult } from './swami-market-mode.js';
import * as fixtures from './testdata.js';

const cases: [Required<Pick<SwamiMarketModeParams, 'minPeriod' | 'maxPeriod' | 'delta' | 'fraction' | 'peakAverageLength'>>,
    number[][], number[], number[], number[][], number[][], number[][]][] = [
    [{ minPeriod: 4, maxPeriod: 48, delta: 0.25, fraction: 0.25, peakAverageLength: 50 },
        fixtures.expectedP04_P148_D0_25_F0_25_PA50_HEATMAP, fixtures.expectedP04_P148_D0_25_F0_25_PA50_MIN, fixtures.expectedP04_P148_D0_25_F0_25_PA50_MAX,
        fixtures.expectedP04_P148_D0_25_F0_25_PA50_MEAN, fixtures.expectedP04_P148_D0_25_F0_25_PA50_UPPER, fixtures.expectedP04_P148_D0_25_F0_25_PA50_LOWER],
    [{ minPeriod: 12, maxPeriod: 48, delta: 0.5, fraction: 0.1, peakAverageLength: 50 },
        fixtures.expectedP012_P148_D0_5_F0_1_PA50_HEATMAP, fixtures.expectedP012_P148_D0_5_F0_1_PA50_MIN, fixtures.expectedP012_P148_D0_5_F0_1_PA50_MAX,
        fixtures.expectedP012_P148_D0_5_F0_1_PA50_MEAN, fixtures.expectedP012_P148_D0_5_F0_1_PA50_UPPER, fixtures.expectedP012_P148_D0_5_F0_1_PA50_LOWER],
    [{ minPeriod: 4, maxPeriod: 24, delta: 0.25, fraction: 0.25, peakAverageLength: 50 },
        fixtures.expectedP04_P124_D0_25_F0_25_PA50_HEATMAP, fixtures.expectedP04_P124_D0_25_F0_25_PA50_MIN, fixtures.expectedP04_P124_D0_25_F0_25_PA50_MAX,
        fixtures.expectedP04_P124_D0_25_F0_25_PA50_MEAN, fixtures.expectedP04_P124_D0_25_F0_25_PA50_UPPER, fixtures.expectedP04_P124_D0_25_F0_25_PA50_LOWER],
    [{ minPeriod: 4, maxPeriod: 48, delta: 0.1, fraction: 0.25, peakAverageLength: 50 },
        fixtures.expectedP04_P148_D0_1_F0_25_PA50_HEATMAP, fixtures.expectedP04_P148_D0_1_F0_25_PA50_MIN, fixtures.expectedP04_P148_D0_1_F0_25_PA50_MAX,
        fixtures.expectedP04_P148_D0_1_F0_25_PA50_MEAN, fixtures.expectedP04_P148_D0_1_F0_25_PA50_UPPER, fixtures.expectedP04_P148_D0_1_F0_25_PA50_LOWER],
    [{ minPeriod: 4, maxPeriod: 48, delta: 0.25, fraction: 0.1, peakAverageLength: 50 },
        fixtures.expectedP04_P148_D0_25_F0_1_PA50_HEATMAP, fixtures.expectedP04_P148_D0_25_F0_1_PA50_MIN, fixtures.expectedP04_P148_D0_25_F0_1_PA50_MAX,
        fixtures.expectedP04_P148_D0_25_F0_1_PA50_MEAN, fixtures.expectedP04_P148_D0_25_F0_1_PA50_UPPER, fixtures.expectedP04_P148_D0_25_F0_1_PA50_LOWER],
    [{ minPeriod: 4, maxPeriod: 48, delta: 0.25, fraction: 0.5, peakAverageLength: 50 },
        fixtures.expectedP04_P148_D0_25_F0_5_PA50_HEATMAP, fixtures.expectedP04_P148_D0_25_F0_5_PA50_MIN, fixtures.expectedP04_P148_D0_25_F0_5_PA50_MAX,
        fixtures.expectedP04_P148_D0_25_F0_5_PA50_MEAN, fixtures.expectedP04_P148_D0_25_F0_5_PA50_UPPER, fixtures.expectedP04_P148_D0_25_F0_5_PA50_LOWER],
    [{ minPeriod: 4, maxPeriod: 48, delta: 0.25, fraction: 0.25, peakAverageLength: 20 },
        fixtures.expectedP04_P148_D0_25_F0_25_PA20_HEATMAP, fixtures.expectedP04_P148_D0_25_F0_25_PA20_MIN, fixtures.expectedP04_P148_D0_25_F0_25_PA20_MAX,
        fixtures.expectedP04_P148_D0_25_F0_25_PA20_MEAN, fixtures.expectedP04_P148_D0_25_F0_25_PA20_UPPER, fixtures.expectedP04_P148_D0_25_F0_25_PA20_LOWER],
    [{ minPeriod: 4, maxPeriod: 48, delta: 0.25, fraction: 0.25, peakAverageLength: 251 },
        fixtures.expectedP04_P148_D0_25_F0_25_PA251_HEATMAP, fixtures.expectedP04_P148_D0_25_F0_25_PA251_MIN, fixtures.expectedP04_P148_D0_25_F0_25_PA251_MAX,
        fixtures.expectedP04_P148_D0_25_F0_25_PA251_MEAN, fixtures.expectedP04_P148_D0_25_F0_25_PA251_UPPER, fixtures.expectedP04_P148_D0_25_F0_25_PA251_LOWER],
];

function resultValues(result: SwamiMarketModeResult): number[][] {
    return [result.heatmap.values, result.mean, result.upper, result.lower];
}

describe('SwamiMarketMode', () => {
    const stamp = new Date(1234);

    for (const [params, heatmaps, minima, maxima, means, uppers, lowers] of cases) {
        it(`matches all reference bars for ${swamiMarketModeMnemonic(params)}`, () => {
            const indicator = new SwamiMarketMode(params);
            const warmup = Math.max(2 * params.maxPeriod, params.peakAverageLength) + 1;
            const width = params.maxPeriod - params.minPeriod + 1;
            expect(indicator.warmupBars).toBe(warmup);
            for (const series of [fixtures.testHigh, fixtures.testLow, heatmaps, minima, maxima, means, uppers, lowers]) {
                expect(series.length).toBe(252);
            }
            for (const [i, high] of fixtures.testHigh.entries()) {
                const time = new Date(stamp.getTime() + i);
                const result = indicator.update((high + fixtures.testLow[i]) / 2, time);
                const column = result.heatmap;
                expect(column.time).toBe(time);
                expect([column.parameterFirst, column.parameterLast, column.parameterResolution])
                    .toEqual([params.minPeriod, params.maxPeriod, 1]);
                expect(indicator.isPrimed()).toBe(i >= warmup);
                const expected = [heatmaps[i], means[i], uppers[i], lowers[i]];
                const actual = resultValues(result);
                expect(expected.every(row => row.length === width)).toBeTrue();
                if (i < warmup) {
                    expect([column.valueMin, column.valueMax, minima[i], maxima[i]].every(Number.isNaN)).toBeTrue();
                    expect(expected.every(row => row.every(Number.isNaN))).toBeTrue();
                    expect(actual).toEqual([[], [], [], []]);
                    continue;
                }
                expect([column.valueMin, column.valueMax]).toEqual([minima[i], maxima[i]]);
                expect(column.values).toEqual(heatmaps[i]);
                for (let j = 1; j < actual.length; j++) {
                    expect(actual[j].length).toBe(width);
                    for (let k = 0; k < width; k++) {
                        expect(actual[j][k]).withContext(`bar ${i}, diagnostic ${j}, bin ${k}`)
                            .toBeCloseTo(expected[j][k], 13);
                    }
                }
            }
            expect(indicator.samplesSeen).toBe(252);
        });
    }

    it('skips NaNs, rejects infinities, and restores independently owned outputs on replay', () => {
        const indicator = new SwamiMarketMode({ minPeriod: 3, maxPeriod: 3, peakAverageLength: 1 });
        const samples = fixtures.testHigh.slice(0, 10);
        expect(indicator.update(NaN, stamp).heatmap.isEmpty()).toBeTrue();
        expect(indicator.samplesSeen).toBe(0);
        for (const price of samples.slice(0, 7)) {
            expect(indicator.update(price, stamp).heatmap.isEmpty()).toBeTrue();
        }
        const first = indicator.update(samples[7], stamp);
        const saved = resultValues(first).map(row => row.slice());
        const missing = indicator.update(NaN, stamp);
        expect(missing.heatmap.time).toBe(stamp);
        expect(missing.heatmap.valueMin).toBeNaN();
        expect(missing.heatmap.valueMax).toBeNaN();
        expect(resultValues(missing)).toEqual([[], [], [], []]);
        expect(() => indicator.update(Infinity)).toThrowError();
        expect(() => indicator.update(-Infinity)).toThrowError();
        expect(indicator.isPrimed()).toBeTrue();
        expect(indicator.samplesSeen).toBe(8);
        for (const row of resultValues(indicator.update(samples[8], stamp))) {
            row[0] = NaN;
        }
        const following = indicator.update(samples[9], stamp);
        expect(resultValues(first)).toEqual(saved);
        indicator.reset();
        expect(indicator.isPrimed()).toBeFalse();
        expect(indicator.samplesSeen).toBe(0);
        const replay = samples.map(price => indicator.update(price, stamp));
        expect(resultValues(replay[7])).toEqual(saved);
        expect(replay[9]).toEqual(following);
    });

    it('publishes cycle mode with zero diagnostics for flat prices across 257 periods', () => {
        const indicator = new SwamiMarketMode({ minPeriod: 3, maxPeriod: 259, peakAverageLength: 1 });
        for (let i = 0; i < indicator.warmupBars; i++) {
            indicator.update(-10, stamp);
        }
        const result = indicator.update(-10, stamp);
        const zeroes = new Array<number>(257).fill(0);
        expect(resultValues(result)).toEqual([new Array<number>(257).fill(0.5), zeroes, zeroes, zeroes]);
        expect([result.heatmap.valueMin, result.heatmap.valueMax]).toEqual([0.5, 0.5]);
    });

    it('routes configured entity components to a single timestamped heatmap', () => {
        const params: SwamiMarketModeParams = {
            minPeriod: 3, maxPeriod: 5, peakAverageLength: 5,
            barComponent: BarComponent.High, quoteComponent: QuoteComponent.Bid, tradeComponent: TradeComponent.Volume,
        };
        for (const update of [
            (indicator: SwamiMarketMode, price: number) => indicator.updateScalar(new Scalar({ time: stamp, value: price })),
            (indicator: SwamiMarketMode, price: number, i: number) => indicator.updateBar(
                new Bar({ time: stamp, open: 10, high: price, low: 0, close: 10 + i % 3, volume: 0 })),
            (indicator: SwamiMarketMode, price: number, i: number) => indicator.updateQuote(
                new Quote({ time: stamp, bidPrice: price, askPrice: 200 + 10 * (i % 4) })),
            (indicator: SwamiMarketMode, price: number, i: number) => indicator.updateTrade(
                new Trade({ time: stamp, price: 100 + 20 * (i % 3), volume: price })),
        ]) {
            const indicator = new SwamiMarketMode(params);
            const control = new SwamiMarketMode(params);
            for (const [i, price] of fixtures.testHigh.entries()) {
                const output = update(indicator, price, i);
                expect(output.length).toBe(1);
                expect(output[0]).toBeInstanceOf(Heatmap);
                const column = output[0] as Heatmap;
                expect(column.time).toBe(stamp);
                expect(column.values).toEqual(control.update(price, stamp).heatmap.values);
            }
        }
    });

    it('describes the heatmap and component mnemonics', () => {
        for (const [params, suffix] of [
            [{}, ', hl/2'],
            [{ barComponent: BarComponent.High }, ', h'],
            [{ quoteComponent: QuoteComponent.Bid }, ', hl/2, b'],
            [{ tradeComponent: TradeComponent.Volume }, ', hl/2, v'],
            [{ barComponent: BarComponent.High, quoteComponent: QuoteComponent.Bid }, ', h, b'],
            [{ barComponent: BarComponent.High, tradeComponent: TradeComponent.Volume }, ', h, v'],
            [{ quoteComponent: QuoteComponent.Bid, tradeComponent: TradeComponent.Volume }, ', hl/2, b, v'],
        ] as const) {
            const metadata = new SwamiMarketMode(params).metadata();
            const expected = `swamam(4, 48, 0.25, 0.25, 50${suffix})`;
            expect(metadata.identifier).toBe(IndicatorIdentifier.SwamiMarketMode);
            expect(metadata.description).toContain('SWAMAM');
            expect(metadata.mnemonic).toBe(expected);
            expect(metadata.outputs.length).toBe(1);
            expect(metadata.outputs[0].kind).toBe(SwamiMarketModeOutput.VALUE);
            expect(metadata.outputs[0].shape).toBe(Shape.Heatmap);
            expect(metadata.outputs[0].mnemonic).toBe(expected);
        }
    });

    it('applies defaults and validates overrides through the factory', () => {
        const id = IndicatorIdentifier.SwamiMarketMode;
        expect((createIndicator(id) as SwamiMarketMode).parameters).toEqual(defaultParams());
        expect(createIndicator(id, { maxPeriod: 5, peakAverageLength: 2, delta: 0.1, fraction: 0.5 }).metadata().mnemonic)
            .toBe('swamam(4, 5, 0.1, 0.5, 2, hl/2)');
        for (const params of [
            { minPeriod: 2 }, { minPeriod: true }, { maxPeriod: 3 }, { maxPeriod: 5.5 },
            { peakAverageLength: 0 }, { peakAverageLength: 1.5 }, { delta: 0 }, { delta: 0.5 },
            { delta: 1e-20 }, { delta: Infinity }, { fraction: 0 }, { fraction: -1 },
            { fraction: NaN }, { fraction: null }, { barComponent: 255 }, { unknown: 0 },
        ]) {
            expect(() => createIndicator(id, params)).withContext(JSON.stringify(params)).toThrowError();
        }
    });
});
