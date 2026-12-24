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
import { SwamiConvolutionOutput } from './output.js';
import { SwamiConvolutionParams, defaultParams } from './params.js';
import { SwamiConvolution, SwamiConvolutionResult } from './swami-convolution.js';
import * as data from './testdata.js';

const cases: [string, SwamiConvolutionParams, number[][], number[], number[], number[][], number[][], number[][]][] = [
    [ 'P03_P148_LP40_HP80', { minPeriod: 3, maxPeriod: 48, shortestCyclePeriod: 40, longestCyclePeriod: 80 },
        data.expectedP03_P148_LP40_HP80_HEATMAP, data.expectedP03_P148_LP40_HP80_MIN, data.expectedP03_P148_LP40_HP80_MAX,
        data.expectedP03_P148_LP40_HP80_CORRELATION, data.expectedP03_P148_LP40_HP80_STRENGTH, data.expectedP03_P148_LP40_HP80_DIRECTION ],
    [ 'P03_P148_LP10_HP48', { minPeriod: 3, maxPeriod: 48, shortestCyclePeriod: 10, longestCyclePeriod: 48 },
        data.expectedP03_P148_LP10_HP48_HEATMAP, data.expectedP03_P148_LP10_HP48_MIN, data.expectedP03_P148_LP10_HP48_MAX,
        data.expectedP03_P148_LP10_HP48_CORRELATION, data.expectedP03_P148_LP10_HP48_STRENGTH, data.expectedP03_P148_LP10_HP48_DIRECTION ],
    [ 'P03_P148_LP20_HP80', { minPeriod: 3, maxPeriod: 48, shortestCyclePeriod: 20, longestCyclePeriod: 80 },
        data.expectedP03_P148_LP20_HP80_HEATMAP, data.expectedP03_P148_LP20_HP80_MIN, data.expectedP03_P148_LP20_HP80_MAX,
        data.expectedP03_P148_LP20_HP80_CORRELATION, data.expectedP03_P148_LP20_HP80_STRENGTH, data.expectedP03_P148_LP20_HP80_DIRECTION ],
    [ 'P03_P148_LP40_5_HP80', { minPeriod: 3, maxPeriod: 48, shortestCyclePeriod: 40.5, longestCyclePeriod: 80 },
        data.expectedP03_P148_LP40_5_HP80_HEATMAP, data.expectedP03_P148_LP40_5_HP80_MIN, data.expectedP03_P148_LP40_5_HP80_MAX,
        data.expectedP03_P148_LP40_5_HP80_CORRELATION, data.expectedP03_P148_LP40_5_HP80_STRENGTH, data.expectedP03_P148_LP40_5_HP80_DIRECTION ],
    [ 'P03_P124_LP40_HP80', { minPeriod: 3, maxPeriod: 24, shortestCyclePeriod: 40, longestCyclePeriod: 80 },
        data.expectedP03_P124_LP40_HP80_HEATMAP, data.expectedP03_P124_LP40_HP80_MIN, data.expectedP03_P124_LP40_HP80_MAX,
        data.expectedP03_P124_LP40_HP80_CORRELATION, data.expectedP03_P124_LP40_HP80_STRENGTH, data.expectedP03_P124_LP40_HP80_DIRECTION ],
    [ 'P03_P13_LP10_HP48', { minPeriod: 3, maxPeriod: 3, shortestCyclePeriod: 10, longestCyclePeriod: 48 },
        data.expectedP03_P13_LP10_HP48_HEATMAP, data.expectedP03_P13_LP10_HP48_MIN, data.expectedP03_P13_LP10_HP48_MAX,
        data.expectedP03_P13_LP10_HP48_CORRELATION, data.expectedP03_P13_LP10_HP48_STRENGTH, data.expectedP03_P13_LP10_HP48_DIRECTION ],
    [ 'P024_P148_LP40_HP80', { minPeriod: 24, maxPeriod: 48, shortestCyclePeriod: 40, longestCyclePeriod: 80 },
        data.expectedP024_P148_LP40_HP80_HEATMAP, data.expectedP024_P148_LP40_HP80_MIN, data.expectedP024_P148_LP40_HP80_MAX,
        data.expectedP024_P148_LP40_HP80_CORRELATION, data.expectedP024_P148_LP40_HP80_STRENGTH, data.expectedP024_P148_LP40_HP80_DIRECTION ],
    [ 'P03_P148_LP40_HP160', { minPeriod: 3, maxPeriod: 48, shortestCyclePeriod: 40, longestCyclePeriod: 160 },
        data.expectedP03_P148_LP40_HP160_HEATMAP, data.expectedP03_P148_LP40_HP160_MIN, data.expectedP03_P148_LP40_HP160_MAX,
        data.expectedP03_P148_LP40_HP160_CORRELATION, data.expectedP03_P148_LP40_HP160_STRENGTH, data.expectedP03_P148_LP40_HP160_DIRECTION ],
];

function resultValues(result: SwamiConvolutionResult): number[][] {
    return [result.heatmap.values, result.correlation, result.strength, result.direction];
}

describe('SwamiConvolution', () => {
    const time = new Date(1234);

    for (const [name, params, heatmaps, minima, maxima, correlations, strengths, directions] of cases) {
        it(`matches every reference column and its diagnostics in ${name}`, () => {
            const indicator = new SwamiConvolution(params);
            const { minPeriod, maxPeriod } = indicator.parameters;
            const warmup = maxPeriod + 1;
            const width = maxPeriod - minPeriod + 1;
            expect(indicator.warmupBars).toBe(warmup);
            expect(data.testInput.length).toBe(252);
            for (const series of [heatmaps, minima, maxima, correlations, strengths, directions]) {
                expect(series.length).toBe(data.testInput.length);
            }
            for (const [i, price] of data.testInput.entries()) {
                const stamp = new Date(time.getTime() + i);
                const result = indicator.update(price, stamp);
                const column = result.heatmap;
                expect(column.time).toBe(stamp);
                expect([column.parameterFirst, column.parameterLast, column.parameterResolution])
                    .toEqual([minPeriod, maxPeriod, 1]);
                expect(indicator.isPrimed()).toBe(i >= warmup);
                const expected = [heatmaps[i], correlations[i], strengths[i], directions[i]];
                const actual = resultValues(result);
                for (const row of expected) {
                    expect(row.length).toBe(width);
                }
                if (i < warmup) {
                    expect([column.valueMin, column.valueMax, minima[i], maxima[i]].every(Number.isNaN)).toBeTrue();
                    expect(expected.every(row => row.every(Number.isNaN))).toBeTrue();
                    expect(actual).toEqual([[], [], [], []]);
                    continue;
                }
                expect(column.valueMin).withContext(`bar ${i} minimum`).toBeCloseTo(minima[i], 13);
                expect(column.valueMax).withContext(`bar ${i} maximum`).toBeCloseTo(maxima[i], 13);
                expect(result.direction).toEqual(directions[i]);
                for (const [field, row] of actual.entries()) {
                    expect(row.length).toBe(width);
                    for (const [j, value] of row.entries()) {
                        expect(value).withContext(`bar ${i}, output ${field}, period ${minPeriod + j}`)
                            .toBeCloseTo(expected[field][j], 13);
                    }
                }
            }
            expect(indicator.samplesSeen).toBe(252);
        });
    }

    it('handles missing input, resets and preserves output ownership', () => {
        const indicator = new SwamiConvolution({ maxPeriod: 3 });
        expect(indicator.update(NaN, time).heatmap.isEmpty()).toBeTrue();
        expect(indicator.samplesSeen).toBe(0);
        for (const price of data.testInput.slice(0, 4)) {
            expect(indicator.update(price).heatmap.isEmpty()).toBeTrue();
        }
        const first = indicator.update(data.testInput[4]);
        const saved = resultValues(first).map(row => row.slice());
        const missing = indicator.update(NaN, time);
        expect(missing.heatmap.time).toBe(time);
        expect(missing.heatmap.valueMin).toBeNaN();
        expect(missing.heatmap.valueMax).toBeNaN();
        expect(resultValues(missing)).toEqual([[], [], [], []]);
        expect(() => indicator.update(Infinity)).toThrowError();
        expect(() => indicator.update(-Infinity)).toThrowError();
        expect(indicator.isPrimed()).toBeTrue();
        expect(indicator.samplesSeen).toBe(5);
        const second = indicator.update(data.testInput[5]);
        expect(resultValues(first)).toEqual(saved);
        for (const row of resultValues(second)) {
            row[0] = NaN;
        }
        const following = indicator.update(data.testInput[6]);
        indicator.reset();
        expect(indicator.isPrimed()).toBeFalse();
        expect(indicator.samplesSeen).toBe(0);
        const replay = data.testInput.slice(0, 7).map(price => indicator.update(price));
        expect(resultValues(replay[4])).toEqual(saved);
        expect(resultValues(replay[6])).toEqual(resultValues(following));
        expect(SwamiConvolution.displayOffsetBars).toBe(-4);
    });

    it('uses the degenerate-window seed and the falling direction for ties', () => {
        const indicator = new SwamiConvolution({ maxPeriod: 4 });
        for (let i = 0; i < 7; i++) {
            indicator.update(-10);
        }
        const result = indicator.update(-10);
        expect(resultValues(result)).toEqual([[-0.5, -0.5], [0, 0], [0.5, 0.5], [-1, -1]]);
        expect(result.heatmap.valueMin).toBe(-0.5);
        expect(result.heatmap.valueMax).toBe(-0.5);
    });

    it('routes each entity component to the registered heatmap', () => {
        const params = {
            maxPeriod: 3, barComponent: BarComponent.High,
            quoteComponent: QuoteComponent.Bid, tradeComponent: TradeComponent.Volume,
        };
        for (const update of [
            (indicator: SwamiConvolution) => indicator.updateScalar(new Scalar({ time, value: 8 })),
            (indicator: SwamiConvolution) => indicator.updateBar(new Bar({ time, high: 8, close: 4 })),
            (indicator: SwamiConvolution) => indicator.updateQuote(new Quote({ time, bidPrice: 8, askPrice: 10 })),
            (indicator: SwamiConvolution) => indicator.updateTrade(new Trade({ time, price: 4, volume: 8 })),
        ]) {
            const indicator = new SwamiConvolution(params);
            const control = new SwamiConvolution(params);
            for (const price of [1, 2, 1, 4]) {
                indicator.update(price);
                control.update(price);
            }
            const output = update(indicator);
            expect(output.length).toBe(1);
            expect(output[0]).toBeInstanceOf(Heatmap);
            const column = output[0] as Heatmap;
            expect(column.time).toBe(time);
            expect(column.values).toEqual(control.update(8, time).heatmap.values);
        }
    });

    it('describes the heatmap and its optional input component mnemonics', () => {
        for (const [params, suffix] of [
            [{}, ''],
            [{ barComponent: BarComponent.High }, ', h'],
            [{ quoteComponent: QuoteComponent.Bid }, ', b'],
            [{ tradeComponent: TradeComponent.Volume }, ', v'],
            [{ barComponent: BarComponent.High, quoteComponent: QuoteComponent.Bid }, ', h, b'],
            [{ barComponent: BarComponent.High, tradeComponent: TradeComponent.Volume }, ', h, v'],
            [{ quoteComponent: QuoteComponent.Bid, tradeComponent: TradeComponent.Volume }, ', b, v'],
        ] as const) {
            const metadata = new SwamiConvolution({ ...params, shortestCyclePeriod: 40.5 }).metadata();
            const name = `swacon(3, 48, 40.5, 80${suffix})`;
            expect(metadata.identifier).toBe(IndicatorIdentifier.SwamiConvolution);
            expect(metadata.mnemonic).toBe(name);
            expect(metadata.description).toContain('SWACON');
            expect(metadata.outputs.length).toBe(1);
            expect(metadata.outputs[0].kind).toBe(SwamiConvolutionOutput.VALUE);
            expect(metadata.outputs[0].shape).toBe(Shape.Heatmap);
            expect(metadata.outputs[0].mnemonic).toBe(name);
        }
    });

    it('applies defaults and validated overrides through the factory', () => {
        const identifier = IndicatorIdentifier.SwamiConvolution;
        expect((createIndicator(identifier) as SwamiConvolution).parameters).toEqual(defaultParams());
        expect(createIndicator(identifier).metadata().mnemonic).toBe('swacon(3, 48, 40, 80)');
        expect(createIndicator(identifier, { maxPeriod: 3, shortestCyclePeriod: 10.5 }).metadata().mnemonic)
            .toBe('swacon(3, 3, 10.5, 80)');
        for (const params of [
            { minPeriod: 2 }, { minPeriod: true }, { maxPeriod: 3.5 }, { maxPeriod: null },
            { minPeriod: 5, maxPeriod: 3 }, { shortestCyclePeriod: 1 }, { shortestCyclePeriod: Infinity },
            { longestCyclePeriod: 40 }, { shortestCyclePeriod: 2, longestCyclePeriod: 2.5 },
            { longestCyclePeriod: 1e300 }, { barComponent: 255 }, { unknown: 0 },
        ]) {
            expect(() => createIndicator(identifier, params)).withContext(JSON.stringify(params)).toThrowError();
        }
    });
});
