import { Bar } from '../../../entities/bar.js';
import { BarComponent } from '../../../entities/bar-component.js';
import { Quote } from '../../../entities/quote.js';
import { QuoteComponent } from '../../../entities/quote-component.js';
import { Scalar } from '../../../entities/scalar.js';
import { Trade } from '../../../entities/trade.js';
import { TradeComponent } from '../../../entities/trade-component.js';
import { IndicatorIdentifier } from '../../core/indicator-identifier.js';
import { Shape } from '../../core/outputs/shape/shape.js';
import { createIndicator } from '../../factory/factory.js';
import {
    AdaptiveSuperSmoother, AdaptiveSuperSmootherOutput, type AdaptiveSuperSmootherResult,
    adaptiveSuperSmootherMnemonic, defaultParams,
} from './adaptive-super-smoother.js';
import * as fixtures from './testdata.js';

const cases: [number, number, number[][]][] = [
    [20, 81, [fixtures.expectedP20_R81_SS, fixtures.expectedP20_R81_FIXED, fixtures.expectedP20_R81_OSC, fixtures.expectedP20_R81_PERIOD]],
    [10, 81, [fixtures.expectedP10_R81_SS, fixtures.expectedP10_R81_FIXED, fixtures.expectedP10_R81_OSC, fixtures.expectedP10_R81_PERIOD]],
    [12, 81, [fixtures.expectedP12_R81_SS, fixtures.expectedP12_R81_FIXED, fixtures.expectedP12_R81_OSC, fixtures.expectedP12_R81_PERIOD]],
    [4, 81, [fixtures.expectedP4_R81_SS, fixtures.expectedP4_R81_FIXED, fixtures.expectedP4_R81_OSC, fixtures.expectedP4_R81_PERIOD]],
    [2, 81, [fixtures.expectedP2_R81_SS, fixtures.expectedP2_R81_FIXED, fixtures.expectedP2_R81_OSC, fixtures.expectedP2_R81_PERIOD]],
    [30, 81, [fixtures.expectedP30_R81_SS, fixtures.expectedP30_R81_FIXED, fixtures.expectedP30_R81_OSC, fixtures.expectedP30_R81_PERIOD]],
    [40, 81, [fixtures.expectedP40_R81_SS, fixtures.expectedP40_R81_FIXED, fixtures.expectedP40_R81_OSC, fixtures.expectedP40_R81_PERIOD]],
    [60, 81, [fixtures.expectedP60_R81_SS, fixtures.expectedP60_R81_FIXED, fixtures.expectedP60_R81_OSC, fixtures.expectedP60_R81_PERIOD]],
    [20, 2, [fixtures.expectedP20_R2_SS, fixtures.expectedP20_R2_FIXED, fixtures.expectedP20_R2_OSC, fixtures.expectedP20_R2_PERIOD]],
    [20, 10, [fixtures.expectedP20_R10_SS, fixtures.expectedP20_R10_FIXED, fixtures.expectedP20_R10_OSC, fixtures.expectedP20_R10_PERIOD]],
    [20, 20, [fixtures.expectedP20_R20_SS, fixtures.expectedP20_R20_FIXED, fixtures.expectedP20_R20_OSC, fixtures.expectedP20_R20_PERIOD]],
    [20, 50, [fixtures.expectedP20_R50_SS, fixtures.expectedP20_R50_FIXED, fixtures.expectedP20_R50_OSC, fixtures.expectedP20_R50_PERIOD]],
    [20, 120, [fixtures.expectedP20_R120_SS, fixtures.expectedP20_R120_FIXED, fixtures.expectedP20_R120_OSC, fixtures.expectedP20_R120_PERIOD]],
    [14, 20, [fixtures.expectedP14_R20_SS, fixtures.expectedP14_R20_FIXED, fixtures.expectedP14_R20_OSC, fixtures.expectedP14_R20_PERIOD]],
    [12.5, 81, [fixtures.expectedP12_5_R81_SS, fixtures.expectedP12_5_R81_FIXED, fixtures.expectedP12_5_R81_OSC, fixtures.expectedP12_5_R81_PERIOD]],
    [20, 251, [fixtures.expectedP20_R251_SS, fixtures.expectedP20_R251_FIXED, fixtures.expectedP20_R251_OSC, fixtures.expectedP20_R251_PERIOD]],
];
const fixtureTolerances = [1e-9, 1e-12, 1e-9, 2e-8];

function values(output: AdaptiveSuperSmootherResult): number[] {
    return [output.ss, output.fixedSs, output.osc, output.period];
}

function expectValues(actual: number[], expected: number[], tolerances: number[], context: string): void {
    expect(actual.length).toBe(expected.length);
    actual.forEach((value, i) => {
        if (Number.isNaN(expected[i])) {
            expect(value).withContext(context).toBeNaN();
        } else {
            expect(Math.abs(value - expected[i])).withContext(context).toBeLessThanOrEqual(tolerances[i]);
        }
    });
}

describe('AdaptiveSuperSmoother', () => {
    for (const [period0, rmsLength, expected] of cases) {
        it(`matches the four reference series at period ${period0} and RMS length ${rmsLength}`, () => {
            const indicator = new AdaptiveSuperSmoother({ period0, rmsLength });
            expect(indicator.warmupBars).toBe(rmsLength);
            expected.forEach(series => expect(series.length).toBe(fixtures.testInput.length));
            fixtures.testInput.forEach((sample, i) => {
                const output = indicator.update(sample);
                expectValues(values(output), expected.map(series => series[i]), fixtureTolerances, `sample ${i}`);
                expect(indicator.isPrimed()).toBe(i >= rmsLength);
                if (i === rmsLength || (period0 === 2 && i > rmsLength)) {
                    expect(output.ss).toBe(output.fixedSs);
                    expect(output.osc).toBe(0);
                }
                if (period0 === 2 && i >= rmsLength) {
                    expect(output.period).toBe(2);
                }
            });
        });
    }

    it('matches a chronological native-math calculation', () => {
        const period0 = 60;
        const rmsLength = 81;
        const indicator = new AdaptiveSuperSmoother({ period0, rmsLength });
        const adaptive: number[] = [];
        const fixed: number[] = [];
        const differences: number[] = [];
        let period = period0;
        let normalizedRoc = 0.0;
        const smoother = (history: number[], i: number, cutoff: number): number => {
            const sample = fixtures.testInput[i];
            if (i < 3) return sample;
            const radius = Math.exp(-1.414 * 3.14159 / cutoff);
            const c1 = 2.0 * radius * Math.cos((1.414 * 180.0 / cutoff) * (Math.PI / 180.0));
            const c2 = radius * radius;
            const a0 = ((1.0 - c1) + c2) / 2.0;
            return (a0 * (sample + fixtures.testInput[i - 1]) + c1 * history[i - 1]) - c2 * history[i - 2];
        };
        fixtures.testInput.forEach((sample, i) => {
            adaptive.push(smoother(adaptive, i, period));
            fixed.push(smoother(fixed, i, period0));
            if (i > 0) differences.push(adaptive[i] - adaptive[i - 1]);
            const result = indicator.update(sample);
            if (i < rmsLength) return;
            let sumSquared = 0.0;
            for (let j = i - 1; j >= i - rmsLength; j--) {
                const value = differences[j];
                sumSquared += value * value;
            }
            const rms = Math.sqrt(sumSquared / rmsLength);
            if (rms !== 0.0) normalizedRoc = Math.min(Math.abs(differences[i - 1] / rms), 2.0);
            const factor = 1.0 - 0.5 * normalizedRoc;
            period = Math.max((period0 * factor) * factor, 2.0);
            expectValues(values(result), [adaptive[i], fixed[i], adaptive[i] - fixed[i], period], Array(4).fill(1e-13), `sample ${i}`);
        });
    });

    it('skips missing samples, rolls back on overflow, retains ROC, and resets', () => {
        const indicator = new AdaptiveSuperSmoother({ rmsLength: 1 });
        expect(values(indicator.update(100)).every(Number.isNaN)).toBeTrue();
        expect(values(indicator.update(NaN)).every(Number.isNaN)).toBeTrue();
        for (const sample of [Infinity, -Infinity, 1e200]) {
            expect(() => indicator.update(sample)).toThrow();
            expect(indicator.isPrimed()).toBeFalse();
        }
        expect(values(indicator.update(110))).toEqual([110, 110, 0, 5]);
        expect(values(indicator.update(110))).toEqual([110, 110, 0, 5]);
        const result = indicator.update(120);
        expect(result.ss).not.toBe(result.fixedSs);
        expect(indicator.lastOutput).toEqual(result);
        expect([indicator.ssValue, indicator.fixedSsValue, indicator.oscValue, indicator.periodValue]).toEqual(values(result));
        indicator.update(NaN);
        expect(indicator.lastOutput).toEqual(result);
        indicator.reset();
        expect(indicator.isPrimed()).toBeFalse();
        expect(values(indicator.lastOutput).every(Number.isNaN)).toBeTrue();
        expect(values(indicator.update(100)).every(Number.isNaN)).toBeTrue();
        expect(values(indicator.update(110))).toEqual([110, 110, 0, 5]);

        const warmingUp = new AdaptiveSuperSmoother({ rmsLength: 3 });
        warmingUp.update(0);
        warmingUp.update(1e154);
        expect(() => warmingUp.update(0)).toThrow();
        expect(warmingUp.isPrimed()).toBeFalse();
        warmingUp.update(1e154);
        expect(values(warmingUp.update(1e154)).every(Number.isFinite)).toBeTrue();
        expect(warmingUp.isPrimed()).toBeTrue();
    });

    it('accepts a subnormal base period and a window longer than the inputs', () => {
        const indicator = new AdaptiveSuperSmoother({ period0: Number.MIN_VALUE, rmsLength: 1 });
        [10, 12, 14].forEach(sample => indicator.update(sample));
        const result = indicator.update(16);
        expect(result.fixedSs).toBe(15);
        expect(result.period).toBe(2);
        expect(Number.isFinite(result.ss)).toBeTrue();

        const longWindow = new AdaptiveSuperSmoother({ rmsLength: 252 });
        fixtures.testInput.forEach(sample => expect(values(longWindow.update(sample)).every(Number.isNaN)).toBeTrue());
        expect(longWindow.isPrimed()).toBeFalse();
    });

    it('formats mnemonics and publishes timestamped scalar outputs in descriptor order', () => {
        const identifier = IndicatorIdentifier.AdaptiveSuperSmoother;
        expect(defaultParams()).toEqual({ period0: 20, rmsLength: 81 });
        expect(createIndicator(identifier, {}).metadata().mnemonic).toBe('adasus(20, 81)');
        const componentCases: [BarComponent | undefined, QuoteComponent | undefined, TradeComponent | undefined, string][] = [
            [undefined, undefined, undefined, ''],
            [BarComponent.Close, QuoteComponent.Mid, TradeComponent.Price, ''],
            [BarComponent.Open, undefined, undefined, ', o'],
            [undefined, QuoteComponent.Bid, undefined, ', b'],
            [undefined, undefined, TradeComponent.Volume, ', v'],
            [BarComponent.Open, QuoteComponent.Bid, undefined, ', o, b'],
            [BarComponent.Open, undefined, TradeComponent.Volume, ', o, v'],
            [undefined, QuoteComponent.Bid, TradeComponent.Volume, ', b, v'],
        ];
        for (const [barComponent, quoteComponent, tradeComponent, suffix] of componentCases) {
            expect(adaptiveSuperSmootherMnemonic({
                period0: 12.5, rmsLength: 2, barComponent, quoteComponent, tradeComponent,
            })).toBe(`adasus(12.5, 2${suffix})`);
        }

        const entityIndicator = createIndicator(identifier, {
            period0: 12.5, rmsLength: 1,
            barComponent: BarComponent.Open, quoteComponent: QuoteComponent.Bid, tradeComponent: TradeComponent.Volume,
        });
        const metadata = entityIndicator.metadata();
        expect(metadata.identifier).toBe(identifier);
        expect(metadata.mnemonic).toBe('adasus(12.5, 1, o, b, v)');
        expect(metadata.outputs.map(output => output.kind)).toEqual([
            AdaptiveSuperSmootherOutput.SS, AdaptiveSuperSmootherOutput.FIXED_SS,
            AdaptiveSuperSmootherOutput.OSC, AdaptiveSuperSmootherOutput.PERIOD,
        ]);
        expect(metadata.outputs.map(output => output.shape)).toEqual(Array(4).fill(Shape.Scalar));
        expect(metadata.outputs.map(output => output.mnemonic)).toEqual(
            ['adasus', 'adasus-fixed', 'adasus-osc', 'adasus-period'].map(prefix => `${prefix}(12.5, 1, o, b, v)`),
        );

        const time = new Date('2026-09-01T00:00:00Z');
        const numeric = new AdaptiveSuperSmoother({ period0: 12.5, rmsLength: 1 });
        const bar = new Bar({
            time, open: fixtures.testOpen[1], high: fixtures.testHigh[1],
            low: fixtures.testLow[1], close: fixtures.testInput[1],
        });
        const outputs = [
            entityIndicator.updateScalar(new Scalar({ time, value: 10 })),
            entityIndicator.updateBar(bar),
            entityIndicator.updateQuote(new Quote({ time, bidPrice: 14, askPrice: 24 })),
            entityIndicator.updateTrade(new Trade({ time, price: 35, volume: 23 })),
        ];
        [10, bar.open, 14, 23].forEach((sample, i) => {
            const result = outputs[i] as Scalar[];
            expect(result.every(item => item instanceof Scalar && item.time === time)).toBeTrue();
            expectValues(result.map(item => item.value), values(numeric.update(sample)), Array(4).fill(0), `sample ${i}`);
        });

        for (const params of [{ period0: 0 }, { period0: Infinity }, { period0: true },
            { rmsLength: 0 }, { rmsLength: 1.5 }, { rmsLength: false }, { rmsLength: null }, { unknown: 2 }]) {
            expect(() => createIndicator(identifier, params)).toThrow();
        }
    });
});
