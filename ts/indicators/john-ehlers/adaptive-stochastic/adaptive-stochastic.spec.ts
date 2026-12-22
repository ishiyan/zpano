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
import { AdaptiveStochastic } from './adaptive-stochastic.js';
import { AdaptiveStochasticOutput, AdaptiveOutput } from './output.js';
import { AdaptiveStochasticParams, adaptiveStochasticMnemonic } from './params.js';
import * as data from './testdata.js';

const referenceCases: [AdaptiveStochasticParams, number[], number[], number[]][] = [
    [{ minPeriod: 10, maxPeriod: 48, averagingLength: 3, highpassPeriod: 48, smoothingPeriod: 10 },
        data.expectedP010_P148_A3_HP48_LP10_VALUE, data.expectedP010_P148_A3_HP48_LP10_DOMINANT_CYCLE, data.expectedP010_P148_A3_HP48_LP10_LOOKBACK_LENGTH],
    [{ minPeriod: 10, maxPeriod: 48, averagingLength: 0, highpassPeriod: 48, smoothingPeriod: 10 },
        data.expectedP010_P148_A0_HP48_LP10_VALUE, data.expectedP010_P148_A0_HP48_LP10_DOMINANT_CYCLE, data.expectedP010_P148_A0_HP48_LP10_LOOKBACK_LENGTH],
    [{ minPeriod: 10, maxPeriod: 48, averagingLength: 2, highpassPeriod: 48, smoothingPeriod: 10 },
        data.expectedP010_P148_A2_HP48_LP10_VALUE, data.expectedP010_P148_A2_HP48_LP10_DOMINANT_CYCLE, data.expectedP010_P148_A2_HP48_LP10_LOOKBACK_LENGTH],
    [{ minPeriod: 10, maxPeriod: 48, averagingLength: 5, highpassPeriod: 48, smoothingPeriod: 10 },
        data.expectedP010_P148_A5_HP48_LP10_VALUE, data.expectedP010_P148_A5_HP48_LP10_DOMINANT_CYCLE, data.expectedP010_P148_A5_HP48_LP10_LOOKBACK_LENGTH],
    [{ minPeriod: 10, maxPeriod: 48, averagingLength: 20, highpassPeriod: 48, smoothingPeriod: 10 },
        data.expectedP010_P148_A20_HP48_LP10_VALUE, data.expectedP010_P148_A20_HP48_LP10_DOMINANT_CYCLE, data.expectedP010_P148_A20_HP48_LP10_LOOKBACK_LENGTH],
    [{ minPeriod: 10, maxPeriod: 48, averagingLength: 100, highpassPeriod: 48, smoothingPeriod: 10 },
        data.expectedP010_P148_A100_HP48_LP10_VALUE, data.expectedP010_P148_A100_HP48_LP10_DOMINANT_CYCLE, data.expectedP010_P148_A100_HP48_LP10_LOOKBACK_LENGTH],
    [{ minPeriod: 10, maxPeriod: 48, averagingLength: 3, highpassPeriod: 48, smoothingPeriod: 10.5 },
        data.expectedP010_P148_A3_HP48_LP10_5_VALUE, data.expectedP010_P148_A3_HP48_LP10_5_DOMINANT_CYCLE, data.expectedP010_P148_A3_HP48_LP10_5_LOOKBACK_LENGTH],
    [{ minPeriod: 10, maxPeriod: 48, averagingLength: 3, highpassPeriod: 80, smoothingPeriod: 20 },
        data.expectedP010_P148_A3_HP80_LP20_VALUE, data.expectedP010_P148_A3_HP80_LP20_DOMINANT_CYCLE, data.expectedP010_P148_A3_HP80_LP20_LOOKBACK_LENGTH],
    [{ minPeriod: 6, maxPeriod: 24, averagingLength: 3, highpassPeriod: 24, smoothingPeriod: 6 },
        data.expectedP06_P124_A3_HP24_LP6_VALUE, data.expectedP06_P124_A3_HP24_LP6_DOMINANT_CYCLE, data.expectedP06_P124_A3_HP24_LP6_LOOKBACK_LENGTH],
    [{ minPeriod: 20, maxPeriod: 20, averagingLength: 3, highpassPeriod: 48, smoothingPeriod: 10 },
        data.expectedP020_P120_A3_HP48_LP10_VALUE, data.expectedP020_P120_A3_HP48_LP10_DOMINANT_CYCLE, data.expectedP020_P120_A3_HP48_LP10_LOOKBACK_LENGTH],
    [{ minPeriod: 10, maxPeriod: 48, averagingLength: 204, highpassPeriod: 48, smoothingPeriod: 10 },
        data.expectedP010_P148_A204_HP48_LP10_VALUE, data.expectedP010_P148_A204_HP48_LP10_DOMINANT_CYCLE, data.expectedP010_P148_A204_HP48_LP10_LOOKBACK_LENGTH],
    [{ minPeriod: 24, maxPeriod: 60, averagingLength: 3, highpassPeriod: 60, smoothingPeriod: 12 },
        data.expectedP024_P160_A3_HP60_LP12_VALUE, data.expectedP024_P160_A3_HP60_LP12_DOMINANT_CYCLE, data.expectedP024_P160_A3_HP60_LP12_LOOKBACK_LENGTH],
];

function expectOutput({ value, dominantCycle, lookbackLength }: AdaptiveOutput, expected: number[], index: number): void {
    [value, dominantCycle, lookbackLength].forEach((actual, i) => {
        const target = expected[i];
        const context = `bar ${index}, output ${i}, expected ${target}, got ${actual}`;
        if (Number.isNaN(target)) {
            expect(actual).withContext(context).toBeNaN();
        } else if (i === 2) {
            expect(actual).withContext(context).toBe(target);
        } else {
            expect(Math.abs(actual - target)).withContext(context).toBeLessThanOrEqual(1e-13 * Math.max(1, Math.abs(target)));
        }
    });
}

describe('AdaptiveStochastic', () => {
    for (const [params, values, cycles, lookbacks] of referenceCases) {
        it(`matches ${adaptiveStochasticMnemonic(params)}`, () => {
            const indicator = new AdaptiveStochastic(params);
            expect(indicator.isPrimed()).toBeFalse();
            for (let i = 0; i < data.testInput.length; i++) {
                expectOutput(indicator.update(data.testInput[i]), [values[i], cycles[i], lookbacks[i]], i);
                expect(indicator.isPrimed()).toBe(!Number.isNaN(values[i]));
            }
            expect(indicator.samplesSeen()).toBe(252);
        });
    }

    it('skips missing samples, rejects overflow atomically, and replays after reset', () => {
        const indicator = new AdaptiveStochastic();
        expect(indicator.warmupBars()).toBe(50);
        const [, values, cycles, lookbacks] = referenceCases[0];
        const initialState = indicator.state();
        for (let replay = 0; replay < 2; replay++) {
            for (let i = 0; i < data.testInput.length; i++) {
                const before = indicator.output();
                const state = indicator.state();
                expectOutput(indicator.update(NaN), [NaN, NaN, NaN], i);
                expect(() => indicator.update(Infinity)).toThrowError();
                expect(() => indicator.update(-1e308)).toThrowError();
                expect(indicator.output()).toBe(before);
                expect(indicator.state()).toEqual(state);
                expect(indicator.samplesSeen()).toBe(i);
                expectOutput(indicator.update(data.testInput[i]), [values[i], cycles[i], lookbacks[i]], i);
            }
            indicator.reset();
            expect(indicator.state()).toEqual(initialState);
            expect(indicator.isPrimed()).toBeFalse();
        }
        for (let i = 0; i < 51; i++) {
            indicator.update(0);
        }
        expectOutput(indicator.output(), [0, 10, 10], 50);
    });

    it('smooths the first nonflat bar from zero and returns independent diagnostics', () => {
        const indicator = new AdaptiveStochastic();
        indicator.update(0);
        expect(indicator.state().cycle.hasCycle).toBeFalse();
        indicator.update(1);
        const first = indicator.state();
        expect(first.denominator).toBeGreaterThan(0);
        expect(first.rawRatio).toBe(1);
        expect(first.value).toBe(indicator['cycle'].smooth(1, 0, 0, 0));
        indicator.update(2);
        expect(indicator.state().value).toBeGreaterThan(0);
        for (const sample of data.testInput) {
            indicator.update(sample);
        }
        const state = indicator.state();
        expect(state.cycle.hasCycle).toBeTrue();
        expect(state.lookbackLength).toBe(indicator.output().lookbackLength);
        const { correlations, smoothedPower, normalizedPower } = state.cycle;
        correlations[0] = 10;
        smoothedPower[0] = normalizedPower[0] = -1;
        const current = indicator.state().cycle;
        expect(current.correlations[0]).not.toBe(10);
        expect(current.smoothedPower[0]).toBeGreaterThanOrEqual(0);
        expect(current.normalizedPower[0]).toBeGreaterThanOrEqual(0);
        expect(first.cycle.smoothedPower[0]).toBe(0);
    });

    it('keeps the previous ratio on a flat filtered window', () => {
        const indicator = new AdaptiveStochastic();
        indicator.update(1);
        expect(indicator.state().rawRatio).toBe(1);
        expect(indicator['stochasticRatio'](Float64Array.of(7, 7, 7, 2), 3)).toEqual([1, 0]);
        expect(indicator['stochasticRatio'](Float64Array.of(5, 7, 3, 1), 3)).toEqual([0.5, 4]);
    });

    it('describes all three series and applies component mnemonics', () => {
        const cases: [AdaptiveStochasticParams, string][] = [
            [{}, ''],
            [{ barComponent: BarComponent.Open }, ', o'],
            [{ quoteComponent: QuoteComponent.Bid }, ', b'],
            [{ tradeComponent: TradeComponent.Volume }, ', v'],
            [{ barComponent: BarComponent.Open, quoteComponent: QuoteComponent.Bid }, ', o, b'],
            [{ barComponent: BarComponent.Open, tradeComponent: TradeComponent.Volume }, ', o, v'],
            [{ quoteComponent: QuoteComponent.Bid, tradeComponent: TradeComponent.Volume }, ', b, v'],
        ];
        for (const [components, suffix] of cases) {
            const indicator = new AdaptiveStochastic({ ...components, smoothingPeriod: 10.5 });
            const metadata = indicator.metadata();
            const argumentsText = `(10, 48, 3, 48, 10.5${suffix})`;
            expect(metadata.identifier).toBe(IndicatorIdentifier.AdaptiveStochastic);
            expect(metadata.mnemonic).toBe('adasto' + argumentsText);
            expect(metadata.outputs.map(entry => entry.mnemonic)).toEqual(['adasto', 'adasto-dc', 'adasto-lb'].map(prefix => prefix + argumentsText));
            expect(metadata.outputs.map(entry => entry.shape)).toEqual([Shape.Scalar, Shape.Scalar, Shape.Scalar]);
            expect(metadata.outputs.map(entry => entry.kind)).toEqual([
                AdaptiveStochasticOutput.VALUE, AdaptiveStochasticOutput.DOMINANT_CYCLE,
                AdaptiveStochasticOutput.LOOKBACK_LENGTH,
            ]);
        }
    });

    it('routes all entities to one update and preserves timestamps', () => {
        const indicator = new AdaptiveStochastic({
            barComponent: BarComponent.Open, quoteComponent: QuoteComponent.Bid, tradeComponent: TradeComponent.Volume,
        });
        const control = new AdaptiveStochastic();
        const time = new Date(123);
        data.testInput.forEach((sample, i) => {
            const updates = [
                () => indicator.updateBar(new Bar({
                    time, open: data.testOpen[i], high: data.testHigh[i], low: data.testLow[i], close: sample,
                })),
                () => indicator.updateQuote(new Quote({ time, bidPrice: sample, askPrice: sample + 2 })),
                () => indicator.updateTrade(new Trade({ time, price: -sample, volume: sample })),
                () => indicator.updateScalar(new Scalar({ time, value: sample })),
            ];
            const result = updates[i % updates.length]() as Scalar[];
            expect(result.length).toBe(3);
            expect(result.every(item => item instanceof Scalar && item.time === time)).toBeTrue();
            const target = control.update(i % updates.length === 0 ? data.testOpen[i] : sample);
            expectOutput({ value: result[0].value, dominantCycle: result[1].value, lookbackLength: result[2].value },
                [target.value, target.dominantCycle, target.lookbackLength], i);
        });
    });

    it('accepts factory defaults and overrides and rejects invalid configuration', () => {
        const id = IndicatorIdentifier.AdaptiveStochastic;
        expect(createIndicator(id).metadata().mnemonic).toBe('adasto(10, 48, 3, 48, 10)');
        const custom = createIndicator(id, { averagingLength: 0, smoothingPeriod: 10.5 }) as AdaptiveStochastic;
        expect(custom.warmupBars()).toBe(95);
        expect(custom.metadata().mnemonic).toBe('adasto(10, 48, 0, 48, 10.5)');
        for (const invalid of [
            { minPeriod: 5 }, { maxPeriod: 9 }, { averagingLength: 1 }, { averagingLength: true },
            { highpassPeriod: 4 }, { highpassPeriod: 1e308 }, { smoothingPeriod: 1 },
            { smoothingPeriod: NaN }, { smoothingPeriod: null }, { barComponent: 99 }, { unknown: 1 },
        ]) {
            expect(() => createIndicator(id, invalid)).toThrowError();
        }
    });
});
