import { Bar } from '../../../entities/bar.js';
import { BarComponent } from '../../../entities/bar-component.js';
import { Quote } from '../../../entities/quote.js';
import { QuoteComponent } from '../../../entities/quote-component.js';
import { Scalar } from '../../../entities/scalar.js';
import { Trade } from '../../../entities/trade.js';
import { TradeComponent } from '../../../entities/trade-component.js';
import { IndicatorIdentifier } from '../../core/indicator-identifier.js';
import { Shape } from '../../core/outputs/shape/shape.js';
import { Heatmap } from '../../core/outputs/heatmap.js';
import { createIndicator } from '../../factory/factory.js';
import { SwamiStochasticOutput } from './output.js';
import { SwamiStochasticParams, swamiStochasticMnemonic } from './params.js';
import { SwamiStochastic } from './swami-stochastic.js';
import * as data from './testdata.js';

const cases: [string, SwamiStochasticParams, number[][], number[], number[]][] = [
    ['V2012_P06_P148', { variant: 'classic_2012', minPeriod: 6 },
        data.expectedV2012_P06_P148_HEATMAP, data.expectedV2012_P06_P148_MIN, data.expectedV2012_P06_P148_MAX],
    ['V2012_P06_P148_RA1_OA0_5', { variant: 'classic_2012', rangeAlpha: 1, outputAlpha: 0.5 },
        data.expectedV2012_P06_P148_RA1_OA0_5_HEATMAP, data.expectedV2012_P06_P148_RA1_OA0_5_MIN, data.expectedV2012_P06_P148_RA1_OA0_5_MAX],
    ['V2012_P06_P124', { variant: 'classic_2012', maxPeriod: 24 },
        data.expectedV2012_P06_P124_HEATMAP, data.expectedV2012_P06_P124_MIN, data.expectedV2012_P06_P124_MAX],
    ['V2012_P02_P12', { variant: 'classic_2012', minPeriod: 2, maxPeriod: 2 },
        data.expectedV2012_P02_P12_HEATMAP, data.expectedV2012_P02_P12_MIN, data.expectedV2012_P02_P12_MAX],
    ['V2013_P05_P148', {},
        data.expectedV2013_P05_P148_HEATMAP, data.expectedV2013_P05_P148_MIN, data.expectedV2013_P05_P148_MAX],
    ['V2013_P05_P124', { maxPeriod: 24 },
        data.expectedV2013_P05_P124_HEATMAP, data.expectedV2013_P05_P124_MIN, data.expectedV2013_P05_P124_MAX],
    ['V2013_P05_P148_LP10_5', { shortestCyclePeriod: 10.5 },
        data.expectedV2013_P05_P148_LP10_5_HEATMAP, data.expectedV2013_P05_P148_LP10_5_MIN, data.expectedV2013_P05_P148_LP10_5_MAX],
    ['V2013_P05_P148_LP20_HP80', { shortestCyclePeriod: 20, longestCyclePeriod: 80 },
        data.expectedV2013_P05_P148_LP20_HP80_HEATMAP, data.expectedV2013_P05_P148_LP20_HP80_MIN, data.expectedV2013_P05_P148_LP20_HP80_MAX],
];

describe('SwamiStochastic', () => {
    const time = new Date(1234);

    for (const [name, options, rows, lower, upper] of cases) {
        it(`matches every reference column in ${name}`, () => {
            const indicator = new SwamiStochastic(options);
            const { minPeriod, maxPeriod } = indicator.parameters;
            const warmup = maxPeriod + (name.startsWith('V2012') ? -1 : 3);
            const width = maxPeriod - minPeriod + 1;
            expect(indicator.warmupBars).toBe(warmup);
            expect(data.testInput.length).toBe(252);
            for (let i = 0; i < data.testInput.length; i++) {
                const [column] = indicator.updateBar(new Bar({
                    time, open: data.testOpen[i], high: data.testHigh[i], low: data.testLow[i], close: data.testInput[i],
                })) as [Heatmap];
                expect(column.time).toBe(time);
                expect([column.parameterFirst, column.parameterLast, column.parameterResolution])
                    .toEqual([minPeriod, maxPeriod, 1]);
                expect(rows[i].length).toBe(width);
                expect(indicator.isPrimed()).toBe(i >= warmup);
                if (i < warmup) {
                    expect(column.isEmpty()).toBeTrue();
                    expect([column.valueMin, column.valueMax, lower[i], upper[i], ...rows[i]].every(Number.isNaN))
                        .toBeTrue();
                    continue;
                }
                expect(column.values.length).toBe(width);
                expect(column.valueMin).toBe(Math.min(...column.values));
                expect(column.valueMax).toBe(Math.max(...column.values));
                expect(Math.abs(column.valueMin - lower[i])).withContext(`bar ${i + 1}, min`).toBeLessThanOrEqual(1e-13);
                expect(Math.abs(column.valueMax - upper[i])).withContext(`bar ${i + 1}, max`).toBeLessThanOrEqual(1e-13);
                for (let j = 0; j < width; j++) {
                    expect(Math.abs(column.values[j] - rows[i][j]))
                        .withContext(`bar ${i + 1}, period ${minPeriod + j}`).toBeLessThanOrEqual(1e-13);
                }
            }
            expect(indicator.samplesSeen).toBe(252);
        });
    }

    for (const variant of ['classic_2012', 'roofed_2013'] as const) {
        it(`preserves state and output ownership in ${variant}`, () => {
            const options = { variant, minPeriod: 2, maxPeriod: 3 };
            const indicator = new SwamiStochastic(options);
            const control = new SwamiStochastic(options);
            const prices = [9, 8, 7, 11, 5, 12, 13, 9];
            const outputs = prices.map(price => indicator.update(price));
            prices.forEach((price, i) => expect(control.update(price).values).toEqual(outputs[i].values));
            const previousColumn = outputs[outputs.length - 1];
            const saved = previousColumn.values.slice();
            expect(indicator.update(NaN).isEmpty()).toBeTrue();
            expect(() => indicator.update(Infinity)).toThrowError();
            expect(indicator.samplesSeen).toBe(prices.length);
            expect(indicator.isPrimed()).toBeTrue();
            expect(indicator.update(5).values).toEqual(control.update(5).values);
            expect(previousColumn.values).toEqual(saved);
            previousColumn.values[0] = -1;
            indicator.reset();
            expect(indicator.samplesSeen).toBe(0);
            const replay = prices.map(price => indicator.update(price));
            expect(replay[replay.length - 1].values).toEqual(saved);

            indicator.reset();
            let column = indicator.update(-10);
            for (let i = 1; i < 160; i++) {
                column = indicator.update(-10);
            }
            const neutral = variant === 'roofed_2013' ? 0.5 : 0;
            for (const value of column.values) {
                expect(Math.abs(value - neutral)).toBeLessThanOrEqual(1e-13);
            }

            const roofed = variant === 'roofed_2013';
            const overflowOptions = roofed
                ? { ...options, shortestCyclePeriod: 2, longestCyclePeriod: 2.5 }
                : options;
            const subject = new SwamiStochastic(overflowOptions);
            const comparison = new SwamiStochastic(overflowOptions);
            const prefix = roofed ? [8e307, 1] : [8e307];
            for (const price of prefix) {
                subject.update(price);
                comparison.update(price);
            }
            expect(() => subject.update(roofed ? 1e308 : -1.1e308)).toThrowError(/overflowed/);
            expect(subject.samplesSeen).toBe(prefix.length);
            for (let price = 2; price < 9; price++) {
                expect(subject.update(price).values).toEqual(comparison.update(price).values);
            }
        });
    }

    it('builds metadata and routes selected entity components', () => {
        for (let flags = 0; flags < 8; flags++) {
            const options: SwamiStochasticParams = {
                variant: 'classic_2012', minPeriod: 2, maxPeriod: 2,
                barComponent: flags & 1 ? BarComponent.High : undefined,
                quoteComponent: flags & 2 ? QuoteComponent.Bid : undefined,
                tradeComponent: flags & 4 ? TradeComponent.Volume : undefined,
            };
            const indicator = new SwamiStochastic(options);
            const control = new SwamiStochastic(options);
            const suffix = (flags & 1 ? ', h' : '') + (flags & 2 ? ', b' : '') + (flags & 4 ? ', v' : '');
            const mnemonic = `swasto(2012, 2, 2, 0.5, 0.2${suffix})`;
            expect(swamiStochasticMnemonic(options)).toBe(mnemonic);
            const metadata = indicator.metadata();
            expect(metadata.identifier).toBe(IndicatorIdentifier.SwamiStochastic);
            expect(metadata.mnemonic).toBe(mnemonic);
            expect(metadata.outputs.length).toBe(1);
            expect(metadata.outputs[0].mnemonic).toBe(mnemonic);
            expect(metadata.outputs[0].kind).toBe(SwamiStochasticOutput.VALUE);
            expect(metadata.outputs[0].shape).toBe(Shape.Heatmap);

            const columns = [
                indicator.updateBar(new Bar({ time, close: 5, high: 11 }))[0],
                indicator.updateQuote(new Quote({ time, bidPrice: 9, askPrice: 13 }))[0],
                indicator.updateTrade(new Trade({ time, price: 8, volume: 15 }))[0],
                indicator.updateScalar(new Scalar({ time, value: 4 }))[0],
            ] as Heatmap[];
            const prices = [flags & 1 ? 11 : 5, flags & 2 ? 9 : 11, flags & 4 ? 15 : 8, 4];
            columns.forEach((column, i) => {
                expect(column.time).toBe(time);
                expect(column.values).toEqual(control.update(prices[i], time).values);
            });
        }
    });

    it('constructs both variants through the factory and rejects invalid options', () => {
        const identifier = IndicatorIdentifier.SwamiStochastic;
        expect(createIndicator(identifier).metadata().mnemonic).toBe('swasto(2013, 5, 48, 10, 48)');
        expect(createIndicator(identifier, { variant: 'classic_2012' }).metadata().mnemonic)
            .toBe('swasto(2012, 6, 48, 0.5, 0.2)');
        for (const options of [
            { variant: 'unknown' }, { minPeriod: 1 }, { maxPeriod: 4.5 }, { maxPeriod: null },
            { rangeAlpha: '0.5' }, { outputAlpha: 0.7 }, { variant: 'classic_2012', shortestCyclePeriod: 9 }, { unknown: 1 },
        ]) {
            expect(() => createIndicator(identifier, options)).toThrowError();
        }
    });
});
