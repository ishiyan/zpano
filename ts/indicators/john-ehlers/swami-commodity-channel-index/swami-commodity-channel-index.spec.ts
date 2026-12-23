import { Bar } from '../../../entities/bar.js';
import { Quote } from '../../../entities/quote.js';
import { Scalar } from '../../../entities/scalar.js';
import { Trade } from '../../../entities/trade.js';
import { IndicatorIdentifier } from '../../core/indicator-identifier.js';
import { Heatmap } from '../../core/outputs/heatmap.js';
import { Shape } from '../../core/outputs/shape/shape.js';
import { createIndicator } from '../../factory/factory.js';
import { SwamiCommodityChannelIndexOutput } from './output.js';
import { SwamiCommodityChannelIndexParams, defaultParams, swamiCommodityChannelIndexMnemonic } from './params.js';
import { SwamiCommodityChannelIndex } from './swami-commodity-channel-index.js';
import * as fixture from './testdata.js';

const referenceCases: [Required<SwamiCommodityChannelIndexParams>, number[][], number[], number[]][] = [
    [{ minPeriod: 12, maxPeriod: 48, alpha: 0.33 },
        fixture.expectedP012_P148_A0_33_HEATMAP, fixture.expectedP012_P148_A0_33_MIN, fixture.expectedP012_P148_A0_33_MAX],
    [{ minPeriod: 2, maxPeriod: 48, alpha: 0.33 },
        fixture.expectedP02_P148_A0_33_HEATMAP, fixture.expectedP02_P148_A0_33_MIN, fixture.expectedP02_P148_A0_33_MAX],
    [{ minPeriod: 12, maxPeriod: 24, alpha: 0.33 },
        fixture.expectedP012_P124_A0_33_HEATMAP, fixture.expectedP012_P124_A0_33_MIN, fixture.expectedP012_P124_A0_33_MAX],
    [{ minPeriod: 48, maxPeriod: 48, alpha: 0.33 },
        fixture.expectedP048_P148_A0_33_HEATMAP, fixture.expectedP048_P148_A0_33_MIN, fixture.expectedP048_P148_A0_33_MAX],
    [{ minPeriod: 12, maxPeriod: 48, alpha: 0.1 },
        fixture.expectedP012_P148_A0_1_HEATMAP, fixture.expectedP012_P148_A0_1_MIN, fixture.expectedP012_P148_A0_1_MAX],
    [{ minPeriod: 12, maxPeriod: 48, alpha: 0.5 },
        fixture.expectedP012_P148_A0_5_HEATMAP, fixture.expectedP012_P148_A0_5_MIN, fixture.expectedP012_P148_A0_5_MAX],
    [{ minPeriod: 12, maxPeriod: 48, alpha: 1 },
        fixture.expectedP012_P148_A1_HEATMAP, fixture.expectedP012_P148_A1_MIN, fixture.expectedP012_P148_A1_MAX],
    [{ minPeriod: 12, maxPeriod: 252, alpha: 0.33 },
        fixture.expectedP012_P1252_A0_33_HEATMAP, fixture.expectedP012_P1252_A0_33_MIN, fixture.expectedP012_P1252_A0_33_MAX],
];

describe('SwamiCommodityChannelIndex', () => {
    for (const [params, heatmap, minima, maxima] of referenceCases) {
        it(`matches ${swamiCommodityChannelIndexMnemonic(params)}`, () => {
            const indicator = new SwamiCommodityChannelIndex(params);
            const time = new Date(123);
            const { minPeriod, maxPeriod } = params;
            expect(indicator.warmupBars).toBe(maxPeriod - 1);
            for (let index = 0; index < fixture.testInput.length; index++) {
                const output = indicator.updateBar(new Bar({
                    time, open: fixture.testOpen[index], high: fixture.testHigh[index],
                    low: fixture.testLow[index], close: fixture.testInput[index], volume: 0,
                }));
                expect(output.length).toBe(1);
                expect(output[0]).toBeInstanceOf(Heatmap);
                const column = output[0] as Heatmap;
                expect(column.time).toBe(time);
                expect([column.parameterFirst, column.parameterLast, column.parameterResolution])
                    .toEqual([minPeriod, maxPeriod, 1]);
                const expected = heatmap[index];
                expect(expected.length).toBe(maxPeriod - minPeriod + 1);
                expect(indicator.isPrimed()).toBe(index >= maxPeriod - 1);

                if (index < maxPeriod - 1) {
                    expect(column.isEmpty()).toBeTrue();
                    expect(expected.every(Number.isNaN)).toBeTrue();
                    for (const value of [column.valueMin, column.valueMax, minima[index], maxima[index]]) {
                        expect(value).toBeNaN();
                    }
                } else {
                    expect(column.values.length).toBe(expected.length);
                    for (let bin = 0; bin < expected.length; bin++) {
                        expect(Math.abs(column.values[bin] - expected[bin])).withContext(`bar ${index}, bin ${bin}`)
                            .toBeLessThanOrEqual(1e-13);
                    }
                    expect(Math.abs(column.valueMin - minima[index])).toBeLessThanOrEqual(1e-13);
                    expect(Math.abs(column.valueMax - maxima[index])).toBeLessThanOrEqual(1e-13);
                    expect(column.valueMin).toBe(Math.min(...column.values));
                    expect(column.valueMax).toBe(Math.max(...column.values));
                }
            }
            expect(indicator.samplesSeen).toBe(252);
        });
    }

    it('primes each bin independently, skips or rejects input, and resets', () => {
        const indicator = new SwamiCommodityChannelIndex({ minPeriod: 2, maxPeriod: 4, alpha: 0.5 });
        for (let replay = 0; replay < 2; replay++) {
            for (let index = 0; index < 3; index++) {
                expect(indicator.update(-10).isEmpty()).toBeTrue();
            }
            const first = indicator.update(-10);
            expect(first.values).toEqual([0.4375, 0.375, 0.25]);

            expect(indicator.updateHlc(0, NaN, -1).isEmpty()).toBeTrue();
            expect(() => indicator.updateHlc(2, 1, -1)).toThrowError();
            expect(() => indicator.update(Infinity)).toThrowError();
            expect(() => indicator.updateHlc(1e308, 1e308, 1e308)).toThrowError();
            expect(indicator.samplesSeen).toBe(4);
            expect(indicator.isPrimed()).toBeTrue();
            expect(indicator.update(-10).values).toEqual([0.46875, 0.4375, 0.375]);
            expect(first.values).toEqual([0.4375, 0.375, 0.25]);

            first.values[0] = -1;
            expect(indicator.update(-10).values).toEqual([0.484375, 0.46875, 0.4375]);
            indicator.reset();
            expect(indicator.isPrimed()).toBeFalse();
            expect(indicator.samplesSeen).toBe(0);
        }
    });

    it('rejects overflow without advancing the price window', () => {
        const params = { minPeriod: 2, maxPeriod: 2 };
        const indicator = new SwamiCommodityChannelIndex(params);
        const control = new SwamiCommodityChannelIndex(params);
        indicator.update(1e308);
        control.update(1e308);
        expect(() => indicator.update(1e308)).toThrowError();
        expect(indicator.samplesSeen).toBe(1);
        expect(indicator.update(0).values).toEqual(control.update(0).values);
    });

    it('clips the smoothed color after the EMA', () => {
        const indicator = new SwamiCommodityChannelIndex({ minPeriod: 12, maxPeriod: 12 });
        for (let index = 0; index < 30; index++) {
            indicator.update(10);
        }
        expect(indicator.update(100).values).toEqual([1]);
    });

    it('routes entity updates with their timestamps', () => {
        const time = new Date(123);
        const params = { minPeriod: 2, maxPeriod: 2 };
        const indicator = new SwamiCommodityChannelIndex(params);
        const control = new SwamiCommodityChannelIndex(params);
        const updates = [
            [() => indicator.updateScalar(new Scalar({ time, value: 2 })), 2],
            [() => indicator.updateBar(new Bar({ time, open: NaN, high: 5, low: -1, close: 0, volume: NaN })), 4 / 3],
            [() => indicator.updateQuote(new Quote({ time, bidPrice: 2, askPrice: 6 })), 4],
            [() => indicator.updateTrade(new Trade({ time, price: 3, volume: 100 })), 3],
        ] as const;
        for (const [update, price] of updates) {
            const column = update()[0] as Heatmap;
            expect(column.time).toBe(time);
            expect(column.values).toEqual(control.update(price).values);
        }
    });

    it('builds factory metadata and validates period and alpha overrides', () => {
        const id = IndicatorIdentifier.SwamiCommodityChannelIndex;
        const indicator = createIndicator(id) as SwamiCommodityChannelIndex;
        const meta = indicator.metadata();
        expect(indicator.parameters).toEqual(defaultParams());
        expect(indicator.warmupBars).toBe(47);
        expect(meta.identifier).toBe(id);
        expect(meta.mnemonic).toBe('swacci(12, 48, 0.33)');
        expect(meta.outputs.length).toBe(1);
        expect(meta.outputs[0].mnemonic).toBe(meta.mnemonic);
        expect(meta.outputs[0].shape).toBe(Shape.Heatmap);
        expect(meta.outputs[0].kind).toBe(SwamiCommodityChannelIndexOutput.VALUE);

        const wide = createIndicator(id, { minPeriod: 2, maxPeriod: 258, alpha: 1 }) as SwamiCommodityChannelIndex;
        expect(wide.metadata().mnemonic).toBe('swacci(2, 258, 1)');
        expect(wide.warmupBars).toBe(257);
        for (const invalid of [
            { minPeriod: 1 }, { maxPeriod: 2 }, { minPeriod: 2.5 }, { minPeriod: true },
            { alpha: 0 }, { alpha: 1.1 }, { alpha: NaN }, { alpha: Infinity },
            { alpha: true }, { alpha: null }, { unknown: 1 },
        ]) {
            expect(() => createIndicator(id, invalid)).toThrowError();
        }
    });
});
