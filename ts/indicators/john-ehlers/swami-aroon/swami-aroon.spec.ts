import { Bar } from '../../../entities/bar.js';
import { Quote } from '../../../entities/quote.js';
import { Scalar } from '../../../entities/scalar.js';
import { Trade } from '../../../entities/trade.js';
import { IndicatorIdentifier } from '../../core/indicator-identifier.js';
import { Heatmap } from '../../core/outputs/heatmap.js';
import { Shape } from '../../core/outputs/shape/shape.js';
import { createIndicator } from '../../factory/factory.js';
import { SwamiAroonOutput } from './output.js';
import { defaultParams } from './params.js';
import { SwamiAroon } from './swami-aroon.js';
import * as fixtures from './testdata.js';

const cases: [number, number, number[][], number[], number[]][] = [
    [8, 48, fixtures.expectedP08_P148_HEATMAP,
        fixtures.expectedP08_P148_MIN, fixtures.expectedP08_P148_MAX],
    [12, 48, fixtures.expectedP012_P148_HEATMAP,
        fixtures.expectedP012_P148_MIN, fixtures.expectedP012_P148_MAX],
    [4, 60, fixtures.expectedP04_P160_HEATMAP,
        fixtures.expectedP04_P160_MIN, fixtures.expectedP04_P160_MAX],
    [8, 24, fixtures.expectedP08_P124_HEATMAP,
        fixtures.expectedP08_P124_MIN, fixtures.expectedP08_P124_MAX],
    [24, 48, fixtures.expectedP024_P148_HEATMAP,
        fixtures.expectedP024_P148_MIN, fixtures.expectedP024_P148_MAX],
    [4, 4, fixtures.expectedP04_P14_HEATMAP,
        fixtures.expectedP04_P14_MIN, fixtures.expectedP04_P14_MAX],
    [60, 60, fixtures.expectedP060_P160_HEATMAP,
        fixtures.expectedP060_P160_MIN, fixtures.expectedP060_P160_MAX],
    [12, 32, fixtures.expectedP012_P132_HEATMAP,
        fixtures.expectedP012_P132_MIN, fixtures.expectedP012_P132_MAX],
];

describe('SwamiAroon', () => {
    for (const [minimum, maximum, rows, minimums, maximums] of cases) {
        it(`matches every fixture column for ${minimum}–${maximum}`, () => {
            const indicator = new SwamiAroon({ minPeriod: minimum, maxPeriod: maximum });
            expect(indicator.warmupBars).toBe(60);
            for (let index = 0; index < fixtures.testInput.length; index++) {
                const time = new Date(index * 86400000);
                const output = indicator.updateBar(new Bar({
                    time, open: fixtures.testOpen[index], high: fixtures.testHigh[index],
                    low: fixtures.testLow[index], close: fixtures.testInput[index],
                }));
                expect(output.length).toBe(1);
                const column = output[0] as Heatmap;
                expect(column.time).toBe(time);
                expect([column.parameterFirst, column.parameterLast, column.parameterResolution])
                    .toEqual([minimum, maximum, 1]);
                expect(rows[index].length).toBe(maximum - minimum + 1);
                expect(indicator.isPrimed()).toBe(index >= 60);
                if (index < 60) {
                    expect(column.isEmpty()).toBeTrue();
                    expect([column.valueMin, column.valueMax, minimums[index], maximums[index], ...rows[index]]
                        .every(Number.isNaN)).toBeTrue();
                } else {
                    expect(column.values).withContext(`bar ${index}`).toEqual(rows[index]);
                    expect(column.valueMin).toBe(minimums[index]);
                    expect(column.valueMax).toBe(maximums[index]);
                }
            }
            expect(indicator.samplesSeen).toBe(252);
        });
    }

    it('retains extrema ages, skips NaN, rejects invalid input, and replays after reset', () => {
        const indicator = new SwamiAroon({ minPeriod: 4, maxPeriod: 4 });
        const time = new Date(1234);
        for (let replay = 0; replay < 2; replay++) {
            expect(indicator.isPrimed()).toBeFalse();
            expect(indicator.samplesSeen).toBe(0);
            expect(indicator.update(NaN).isEmpty()).toBeTrue();
            const warmup = [...Array.from({ length: 56 }, (_, index) => index), 100, 70, 90, 60];
            for (const value of warmup) {
                expect(indicator.update(value).isEmpty()).toBeTrue();
            }
            const first = indicator.update(65);
            expect(first.values).toEqual([0]);

            const missing = indicator.updateHlc(0, NaN, -1, time);
            expect(missing.isEmpty()).toBeTrue();
            expect(missing.time).toBe(time);
            expect(() => indicator.update(Infinity)).toThrowError();
            expect(() => indicator.updateHlc(NaN, Infinity, 0)).toThrowError();
            expect(() => indicator.updateHlc(2, 1, 0)).toThrowError();
            expect(indicator.isPrimed()).toBeTrue();
            expect(indicator.samplesSeen).toBe(61);

            const second = indicator.update(-1);
            expect(second.values).toEqual([1]);
            expect(first.values).toEqual([0]);
            second.values[0] = -1;
            expect(first.values).toEqual([0]);
            indicator.reset();
        }
    });

    it('routes bar, scalar, quote and trade prices with their timestamps', () => {
        const params = { minPeriod: 4, maxPeriod: 60 };
        const indicator = new SwamiAroon(params);
        const control = new SwamiAroon(params);
        const time = new Date(1234);
        for (let index = 0; index < 60; index++) {
            indicator.update(3);
            control.update(3);
        }
        const updates = [
            [() => indicator.updateScalar(new Scalar({ time, value: 3 })), [3, 3, 3]],
            [() => indicator.updateBar(new Bar({ time, open: NaN, high: 8, low: -1, close: 0, volume: NaN })),
                [0, 8, -1]],
            [() => indicator.updateQuote(new Quote({ time, bidPrice: 2, askPrice: 6 })), [4, 4, 4]],
            [() => indicator.updateTrade(new Trade({ time, price: 3, volume: 100 })), [3, 3, 3]],
        ] as const;
        for (const [update, [close, high, low]] of updates) {
            const column = update()[0] as Heatmap;
            expect(column.time).toBe(time);
            expect(column.values).toEqual(control.updateHlc(close, high, low).values);
        }
    });

    it('builds factory metadata and validates range overrides', () => {
        const identifier = IndicatorIdentifier.SwamiAroon;
        const indicator = createIndicator(identifier) as SwamiAroon;
        const metadata = indicator.metadata();
        expect(indicator.parameters).toEqual(defaultParams());
        expect(metadata.identifier).toBe(identifier);
        expect(metadata.mnemonic).toBe('swaaro(8, 48)');
        expect(metadata.description).toBe('Swami Aroon (SWAARO) swaaro(8, 48)');
        expect(metadata.outputs.length).toBe(1);
        expect(metadata.outputs[0].mnemonic).toBe(metadata.mnemonic);
        expect(metadata.outputs[0].shape).toBe(Shape.Heatmap);
        expect(metadata.outputs[0].kind).toBe(SwamiAroonOutput.VALUE);
        expect(createIndicator(identifier, { minPeriod: 4, maxPeriod: 4 }).metadata().mnemonic).toBe('swaaro(4, 4)');
        expect(createIndicator(identifier, { maxPeriod: 60 }).metadata().mnemonic).toBe('swaaro(8, 60)');
        for (const params of [
            { minPeriod: 3 }, { maxPeriod: 61 }, { maxPeriod: 7 },
            { minPeriod: true }, { minPeriod: 4.5 }, { maxPeriod: null }, { unknown: 1 },
        ]) {
            expect(() => createIndicator(identifier, params)).toThrowError();
        }
    });
});
