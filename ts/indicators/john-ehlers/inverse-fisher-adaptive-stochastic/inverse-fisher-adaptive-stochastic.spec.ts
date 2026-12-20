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
import { InverseFisherAdaptiveStochastic } from './inverse-fisher-adaptive-stochastic.js';
import { InverseFisherAdaptiveStochasticOutput, InverseFisherOutput } from './output.js';
import { InverseFisherAdaptiveStochasticParams, inverseFisherAdaptiveStochasticMnemonic } from './params.js';
import * as data from './testdata.js';

const referenceCases: [InverseFisherAdaptiveStochasticParams, number[], number[], number[], number[]][] = [
    [{ minPeriod: 10, maxPeriod: 48, averagingLength: 3, highpassPeriod: 48, smoothingPeriod: 10 },
        data.expectedP010_P148_A3_HP48_LP10_VALUE,
        data.expectedP010_P148_A3_HP48_LP10_TRIGGER,
        data.expectedP010_P148_A3_HP48_LP10_DOMINANT_CYCLE,
        data.expectedP010_P148_A3_HP48_LP10_LOOKBACK_LENGTH],
    [{ minPeriod: 10, maxPeriod: 48, averagingLength: 0, highpassPeriod: 48, smoothingPeriod: 10 },
        data.expectedP010_P148_A0_HP48_LP10_VALUE,
        data.expectedP010_P148_A0_HP48_LP10_TRIGGER,
        data.expectedP010_P148_A0_HP48_LP10_DOMINANT_CYCLE,
        data.expectedP010_P148_A0_HP48_LP10_LOOKBACK_LENGTH],
    [{ minPeriod: 10, maxPeriod: 48, averagingLength: 2, highpassPeriod: 48, smoothingPeriod: 10 },
        data.expectedP010_P148_A2_HP48_LP10_VALUE,
        data.expectedP010_P148_A2_HP48_LP10_TRIGGER,
        data.expectedP010_P148_A2_HP48_LP10_DOMINANT_CYCLE,
        data.expectedP010_P148_A2_HP48_LP10_LOOKBACK_LENGTH],
    [{ minPeriod: 10, maxPeriod: 48, averagingLength: 5, highpassPeriod: 48, smoothingPeriod: 10 },
        data.expectedP010_P148_A5_HP48_LP10_VALUE,
        data.expectedP010_P148_A5_HP48_LP10_TRIGGER,
        data.expectedP010_P148_A5_HP48_LP10_DOMINANT_CYCLE,
        data.expectedP010_P148_A5_HP48_LP10_LOOKBACK_LENGTH],
    [{ minPeriod: 10, maxPeriod: 48, averagingLength: 20, highpassPeriod: 48, smoothingPeriod: 10 },
        data.expectedP010_P148_A20_HP48_LP10_VALUE,
        data.expectedP010_P148_A20_HP48_LP10_TRIGGER,
        data.expectedP010_P148_A20_HP48_LP10_DOMINANT_CYCLE,
        data.expectedP010_P148_A20_HP48_LP10_LOOKBACK_LENGTH],
    [{ minPeriod: 10, maxPeriod: 48, averagingLength: 100, highpassPeriod: 48, smoothingPeriod: 10 },
        data.expectedP010_P148_A100_HP48_LP10_VALUE,
        data.expectedP010_P148_A100_HP48_LP10_TRIGGER,
        data.expectedP010_P148_A100_HP48_LP10_DOMINANT_CYCLE,
        data.expectedP010_P148_A100_HP48_LP10_LOOKBACK_LENGTH],
    [{ minPeriod: 10, maxPeriod: 48, averagingLength: 3, highpassPeriod: 48, smoothingPeriod: 10.5 },
        data.expectedP010_P148_A3_HP48_LP10_5_VALUE,
        data.expectedP010_P148_A3_HP48_LP10_5_TRIGGER,
        data.expectedP010_P148_A3_HP48_LP10_5_DOMINANT_CYCLE,
        data.expectedP010_P148_A3_HP48_LP10_5_LOOKBACK_LENGTH],
    [{ minPeriod: 10, maxPeriod: 48, averagingLength: 3, highpassPeriod: 80, smoothingPeriod: 20 },
        data.expectedP010_P148_A3_HP80_LP20_VALUE,
        data.expectedP010_P148_A3_HP80_LP20_TRIGGER,
        data.expectedP010_P148_A3_HP80_LP20_DOMINANT_CYCLE,
        data.expectedP010_P148_A3_HP80_LP20_LOOKBACK_LENGTH],
    [{ minPeriod: 6, maxPeriod: 24, averagingLength: 3, highpassPeriod: 24, smoothingPeriod: 6 },
        data.expectedP06_P124_A3_HP24_LP6_VALUE,
        data.expectedP06_P124_A3_HP24_LP6_TRIGGER,
        data.expectedP06_P124_A3_HP24_LP6_DOMINANT_CYCLE,
        data.expectedP06_P124_A3_HP24_LP6_LOOKBACK_LENGTH],
    [{ minPeriod: 20, maxPeriod: 20, averagingLength: 3, highpassPeriod: 48, smoothingPeriod: 10 },
        data.expectedP020_P120_A3_HP48_LP10_VALUE,
        data.expectedP020_P120_A3_HP48_LP10_TRIGGER,
        data.expectedP020_P120_A3_HP48_LP10_DOMINANT_CYCLE,
        data.expectedP020_P120_A3_HP48_LP10_LOOKBACK_LENGTH],
    [{ minPeriod: 10, maxPeriod: 48, averagingLength: 204, highpassPeriod: 48, smoothingPeriod: 10 },
        data.expectedP010_P148_A204_HP48_LP10_VALUE,
        data.expectedP010_P148_A204_HP48_LP10_TRIGGER,
        data.expectedP010_P148_A204_HP48_LP10_DOMINANT_CYCLE,
        data.expectedP010_P148_A204_HP48_LP10_LOOKBACK_LENGTH],
    [{ minPeriod: 24, maxPeriod: 60, averagingLength: 3, highpassPeriod: 60, smoothingPeriod: 12 },
        data.expectedP024_P160_A3_HP60_LP12_VALUE,
        data.expectedP024_P160_A3_HP60_LP12_TRIGGER,
        data.expectedP024_P160_A3_HP60_LP12_DOMINANT_CYCLE,
        data.expectedP024_P160_A3_HP60_LP12_LOOKBACK_LENGTH],
];

function expectOutput({ value, trigger, dominantCycle, lookbackLength }: InverseFisherOutput, expected: number[], index: number): void {
    [value, trigger, dominantCycle, lookbackLength].forEach((actual, i) => {
        const target = expected[i];
        const context = `bar ${index}, output ${i}, expected ${target}, got ${actual}`;
        if (Number.isNaN(target)) {
            expect(actual).withContext(context).toBeNaN();
        } else if (i === 3) {
            expect(actual).withContext(context).toBe(target);
        } else {
            expect(Math.abs(actual - target)).withContext(context).toBeLessThanOrEqual(1e-13 * Math.max(1, Math.abs(target)));
        }
    });
}

describe('InverseFisherAdaptiveStochastic', () => {
    for (const [params, values, triggers, cycles, lookbacks] of referenceCases) {
        it(`matches ${inverseFisherAdaptiveStochasticMnemonic(params)}`, () => {
            const indicator = new InverseFisherAdaptiveStochastic(params);
            expect(indicator.isPrimed()).toBeFalse();
            for (let i = 0; i < data.testInput.length; i++) {
                expectOutput(indicator.update(data.testInput[i]), [values[i], triggers[i], cycles[i], lookbacks[i]], i);
                expect(indicator.isPrimed()).toBe(!Number.isNaN(values[i]));
            }
            expect(indicator.samplesSeen()).toBe(252);
            expect(indicator.warmupBars()).toBe(values.findIndex(value => !Number.isNaN(value)));
        });
    }

    it('skips missing samples, rejects overflow atomically, and replays after reset', () => {
        const indicator = new InverseFisherAdaptiveStochastic();
        expect(indicator.warmupBars()).toBe(50);
        const [, values, triggers, cycles, lookbacks] = referenceCases[0];
        for (let replay = 0; replay < 2; replay++) {
            for (let i = 0; i < data.testInput.length; i++) {
                const before = indicator.output();
                expectOutput(indicator.update(NaN), [NaN, NaN, NaN, NaN], i);
                expect(() => indicator.update(Infinity)).toThrowError();
                expect(() => indicator.update(-1e308)).toThrowError();
                expect(indicator.output()).toBe(before);
                expect(indicator.samplesSeen()).toBe(i);
                expectOutput(indicator.update(data.testInput[i]), [values[i], triggers[i], cycles[i], lookbacks[i]], i);
            }
            indicator.reset();
            expect(indicator.isPrimed()).toBeFalse();
        }
        for (let i = 0; i < 51; i++) {
            indicator.update(0);
        }
        expectOutput(indicator.output(), [-Math.tanh(3), -0.9 * Math.tanh(3), 10, 10], 50);
    });

    it('describes all four series and applies component mnemonics', () => {
        const cases: [InverseFisherAdaptiveStochasticParams, string][] = [
            [{}, ''],
            [{ barComponent: BarComponent.Open }, ', o'],
            [{ quoteComponent: QuoteComponent.Bid }, ', b'],
            [{ tradeComponent: TradeComponent.Volume }, ', v'],
            [{ barComponent: BarComponent.Open, quoteComponent: QuoteComponent.Bid }, ', o, b'],
            [{ barComponent: BarComponent.Open, tradeComponent: TradeComponent.Volume }, ', o, v'],
            [{ quoteComponent: QuoteComponent.Bid, tradeComponent: TradeComponent.Volume }, ', b, v'],
        ];
        for (const [components, suffix] of cases) {
            const indicator = new InverseFisherAdaptiveStochastic({ ...components, smoothingPeriod: 10.5 });
            const metadata = indicator.metadata();
            const argumentsText = `(10, 48, 3, 48, 10.5${suffix})`;
            expect(metadata.identifier).toBe(IndicatorIdentifier.InverseFisherAdaptiveStochastic);
            expect(metadata.mnemonic).toBe('ifast' + argumentsText);
            expect(metadata.outputs.map(entry => entry.mnemonic)).toEqual(['ifast', 'ifast-trig', 'ifast-dc', 'ifast-lb'].map(prefix => prefix + argumentsText));
            expect(metadata.outputs.map(entry => entry.shape)).toEqual([Shape.Scalar, Shape.Scalar, Shape.Scalar, Shape.Scalar]);
            expect(metadata.outputs.map(entry => entry.kind)).toEqual([
                InverseFisherAdaptiveStochasticOutput.VALUE, InverseFisherAdaptiveStochasticOutput.TRIGGER,
                InverseFisherAdaptiveStochasticOutput.DOMINANT_CYCLE,
                InverseFisherAdaptiveStochasticOutput.LOOKBACK_LENGTH,
            ]);
        }
    });

    it('routes all entities to one update and preserves timestamps', () => {
        const indicator = new InverseFisherAdaptiveStochastic({
            barComponent: BarComponent.Open, quoteComponent: QuoteComponent.Bid, tradeComponent: TradeComponent.Volume,
        });
        const control = new InverseFisherAdaptiveStochastic();
        const time = new Date(123);
        data.testInput.forEach((sample, i) => {
            const updates = [
                () => indicator.updateBar(new Bar({ time, open: sample, close: -sample })),
                () => indicator.updateQuote(new Quote({ time, bidPrice: sample, askPrice: sample + 2 })),
                () => indicator.updateTrade(new Trade({ time, price: -sample, volume: sample })),
                () => indicator.updateScalar(new Scalar({ time, value: sample })),
            ];
            const result = updates[i % updates.length]() as Scalar[];
            expect(result.length).toBe(4);
            expect(result.every(item => item instanceof Scalar && item.time === time)).toBeTrue();
            const target = control.update(sample);
            expectOutput({ value: result[0].value, trigger: result[1].value,
                dominantCycle: result[2].value, lookbackLength: result[3].value },
                [target.value, target.trigger, target.dominantCycle, target.lookbackLength], i);
        });
    });

    it('matches the default fixture through OHLC bars', () => {
        const indicator = new InverseFisherAdaptiveStochastic();
        const time = new Date(123);
        const [, values, triggers, cycles, lookbacks] = referenceCases[0];
        data.testInput.forEach((close, i) => {
            const [value, trigger, dominantCycle, lookbackLength] = indicator.updateBar(new Bar({
                time, open: data.testOpen[i], high: data.testHigh[i], low: data.testLow[i], close,
            })) as Scalar[];
            expectOutput({ value: value.value, trigger: trigger.value, dominantCycle: dominantCycle.value,
                lookbackLength: lookbackLength.value }, [values[i], triggers[i], cycles[i], lookbacks[i]], i);
        });
    });

    it('accepts factory defaults and overrides and rejects invalid configuration', () => {
        const id = IndicatorIdentifier.InverseFisherAdaptiveStochastic;
        expect(createIndicator(id).metadata().mnemonic).toBe('ifast(10, 48, 3, 48, 10)');
        const custom = createIndicator(id, { averagingLength: 0, smoothingPeriod: 10.5 }) as InverseFisherAdaptiveStochastic;
        expect(custom.warmupBars()).toBe(95);
        expect(custom.metadata().mnemonic).toBe('ifast(10, 48, 0, 48, 10.5)');
        for (const invalid of [
            { minPeriod: 5 }, { maxPeriod: 9 }, { averagingLength: 1 }, { averagingLength: true },
            { highpassPeriod: 4 }, { highpassPeriod: 1e308 }, { smoothingPeriod: 1 },
            { smoothingPeriod: NaN }, { smoothingPeriod: null }, { barComponent: 99 }, { unknown: 1 },
        ]) {
            expect(() => createIndicator(id, invalid)).toThrowError();
        }
    });
});
