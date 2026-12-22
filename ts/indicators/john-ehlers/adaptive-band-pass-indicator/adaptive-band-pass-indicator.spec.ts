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
import { AdaptiveBandPassIndicator } from './adaptive-band-pass-indicator.js';
import { AdaptiveBandPassIndicatorOutput, BandPassOutput } from './output.js';
import { AdaptiveBandPassIndicatorParams, adaptiveBandPassIndicatorMnemonic } from './params.js';
import * as data from './testdata.js';

const referenceCases: [AdaptiveBandPassIndicatorParams, ...[number[], number[], number[], number[]]][] = [
    [{ minPeriod: 10, maxPeriod: 48, averagingLength: 3, highpassPeriod: 48, smoothingPeriod: 10, bandwidth: 0.3 },
        data.expectedP010_P148_A3_HP48_LP10_B0_3_SIGNAL,
        data.expectedP010_P148_A3_HP48_LP10_B0_3_TRIGGER,
        data.expectedP010_P148_A3_HP48_LP10_B0_3_DOMINANT_CYCLE,
        data.expectedP010_P148_A3_HP48_LP10_B0_3_TUNED_PERIOD,
    ],
    [{ minPeriod: 10, maxPeriod: 48, averagingLength: 0, highpassPeriod: 48, smoothingPeriod: 10, bandwidth: 0.3 },
        data.expectedP010_P148_A0_HP48_LP10_B0_3_SIGNAL,
        data.expectedP010_P148_A0_HP48_LP10_B0_3_TRIGGER,
        data.expectedP010_P148_A0_HP48_LP10_B0_3_DOMINANT_CYCLE,
        data.expectedP010_P148_A0_HP48_LP10_B0_3_TUNED_PERIOD,
    ],
    [{ minPeriod: 10, maxPeriod: 48, averagingLength: 2, highpassPeriod: 48, smoothingPeriod: 10, bandwidth: 0.3 },
        data.expectedP010_P148_A2_HP48_LP10_B0_3_SIGNAL,
        data.expectedP010_P148_A2_HP48_LP10_B0_3_TRIGGER,
        data.expectedP010_P148_A2_HP48_LP10_B0_3_DOMINANT_CYCLE,
        data.expectedP010_P148_A2_HP48_LP10_B0_3_TUNED_PERIOD,
    ],
    [{ minPeriod: 10, maxPeriod: 48, averagingLength: 5, highpassPeriod: 48, smoothingPeriod: 10, bandwidth: 0.3 },
        data.expectedP010_P148_A5_HP48_LP10_B0_3_SIGNAL,
        data.expectedP010_P148_A5_HP48_LP10_B0_3_TRIGGER,
        data.expectedP010_P148_A5_HP48_LP10_B0_3_DOMINANT_CYCLE,
        data.expectedP010_P148_A5_HP48_LP10_B0_3_TUNED_PERIOD,
    ],
    [{ minPeriod: 10, maxPeriod: 48, averagingLength: 3, highpassPeriod: 48, smoothingPeriod: 10, bandwidth: 0.1 },
        data.expectedP010_P148_A3_HP48_LP10_B0_1_SIGNAL,
        data.expectedP010_P148_A3_HP48_LP10_B0_1_TRIGGER,
        data.expectedP010_P148_A3_HP48_LP10_B0_1_DOMINANT_CYCLE,
        data.expectedP010_P148_A3_HP48_LP10_B0_1_TUNED_PERIOD,
    ],
    [{ minPeriod: 10, maxPeriod: 48, averagingLength: 3, highpassPeriod: 48, smoothingPeriod: 10, bandwidth: 0.7 },
        data.expectedP010_P148_A3_HP48_LP10_B0_7_SIGNAL,
        data.expectedP010_P148_A3_HP48_LP10_B0_7_TRIGGER,
        data.expectedP010_P148_A3_HP48_LP10_B0_7_DOMINANT_CYCLE,
        data.expectedP010_P148_A3_HP48_LP10_B0_7_TUNED_PERIOD,
    ],
    [{ minPeriod: 10, maxPeriod: 48, averagingLength: 3, highpassPeriod: 48, smoothingPeriod: 10.5, bandwidth: 0.3 },
        data.expectedP010_P148_A3_HP48_LP10_5_B0_3_SIGNAL,
        data.expectedP010_P148_A3_HP48_LP10_5_B0_3_TRIGGER,
        data.expectedP010_P148_A3_HP48_LP10_5_B0_3_DOMINANT_CYCLE,
        data.expectedP010_P148_A3_HP48_LP10_5_B0_3_TUNED_PERIOD,
    ],
    [{ minPeriod: 10, maxPeriod: 48, averagingLength: 3, highpassPeriod: 80, smoothingPeriod: 20, bandwidth: 0.3 },
        data.expectedP010_P148_A3_HP80_LP20_B0_3_SIGNAL,
        data.expectedP010_P148_A3_HP80_LP20_B0_3_TRIGGER,
        data.expectedP010_P148_A3_HP80_LP20_B0_3_DOMINANT_CYCLE,
        data.expectedP010_P148_A3_HP80_LP20_B0_3_TUNED_PERIOD,
    ],
    [{ minPeriod: 6, maxPeriod: 24, averagingLength: 3, highpassPeriod: 24, smoothingPeriod: 6, bandwidth: 0.3 },
        data.expectedP06_P124_A3_HP24_LP6_B0_3_SIGNAL,
        data.expectedP06_P124_A3_HP24_LP6_B0_3_TRIGGER,
        data.expectedP06_P124_A3_HP24_LP6_B0_3_DOMINANT_CYCLE,
        data.expectedP06_P124_A3_HP24_LP6_B0_3_TUNED_PERIOD,
    ],
    [{ minPeriod: 20, maxPeriod: 20, averagingLength: 3, highpassPeriod: 48, smoothingPeriod: 10, bandwidth: 0.3 },
        data.expectedP020_P120_A3_HP48_LP10_B0_3_SIGNAL,
        data.expectedP020_P120_A3_HP48_LP10_B0_3_TRIGGER,
        data.expectedP020_P120_A3_HP48_LP10_B0_3_DOMINANT_CYCLE,
        data.expectedP020_P120_A3_HP48_LP10_B0_3_TUNED_PERIOD,
    ],
    [{ minPeriod: 10, maxPeriod: 48, averagingLength: 204, highpassPeriod: 48, smoothingPeriod: 10, bandwidth: 0.3 },
        data.expectedP010_P148_A204_HP48_LP10_B0_3_SIGNAL,
        data.expectedP010_P148_A204_HP48_LP10_B0_3_TRIGGER,
        data.expectedP010_P148_A204_HP48_LP10_B0_3_DOMINANT_CYCLE,
        data.expectedP010_P148_A204_HP48_LP10_B0_3_TUNED_PERIOD,
    ],
    [{ minPeriod: 24, maxPeriod: 60, averagingLength: 3, highpassPeriod: 60, smoothingPeriod: 12, bandwidth: 0.3 },
        data.expectedP024_P160_A3_HP60_LP12_B0_3_SIGNAL,
        data.expectedP024_P160_A3_HP60_LP12_B0_3_TRIGGER,
        data.expectedP024_P160_A3_HP60_LP12_B0_3_DOMINANT_CYCLE,
        data.expectedP024_P160_A3_HP60_LP12_B0_3_TUNED_PERIOD,
    ],
];

function outputValues(result: BandPassOutput): number[] {
    return [result.signal, result.trigger, result.dominantCycle, result.tunedPeriod];
}

function expectOutput(actual: number[], expected: number[], i: number): void {
    expect(actual.length).toBe(expected.length);
    expected.forEach((target, j) => {
        const context = `bar ${i}, output ${j}`;
        if (Number.isNaN(target)) {
            expect(actual[j]).withContext(context).toBeNaN();
        } else {
            expect(Math.abs(actual[j] - target)).withContext(context)
                .toBeLessThanOrEqual(1e-13 * Math.max(1, Math.abs(target)));
        }
    });
}

describe('AdaptiveBandPassIndicator', () => {
    for (const [params, ...series] of referenceCases) {
        it(`matches the fixture for ${adaptiveBandPassIndicatorMnemonic(params)}`, () => {
            const indicator = new AdaptiveBandPassIndicator(params);
            data.testInput.forEach((sample, i) => {
                const expected = series.map(values => values[i]);
                const result = indicator.update(sample);
                expectOutput(outputValues(result), expected, i);
                expect(indicator.isPrimed()).withContext(`bar ${i}`).toBe(!Number.isNaN(expected[0]));
                if (indicator.isPrimed()) {
                    expect(result.tunedPeriod).toBe(0.9 * result.dominantCycle);
                }
            });
        });
    }

    it('advances roofing from the start and computes trigger and lead during warmup', () => {
        const indicator = new AdaptiveBandPassIndicator();
        expect(indicator.warmupBars()).toBe(50);
        let signals = [0, 0, 0];
        let previousFiltered = 0;
        let leadPeak = 0;
        data.testInput.forEach((sample, i) => {
            indicator.update(sample);
            const state = indicator.state();
            if (i < 2) {
                expect(state.bandPass).toBe(0);
                expect(state.signal).toBe(0);
                expect(state.cycle.filtered).not.toBe(previousFiltered);
            }
            expect(state.trigger).toBe(0.9 * signals[0]);
            const lead = 1.3 * (state.signal + signals[0] - signals[1] - signals[2]) / 4;
            leadPeak = Math.max(0.93 * leadPeak, Math.abs(lead));
            expect(state.lead).toBe(lead);
            expect(state.leadPeak).toBe(leadPeak);
            expect(state.leadSignal).toBe(leadPeak === 0 ? 0 : 0.7 * lead / leadPeak);
            previousFiltered = state.cycle.filtered;
            signals = [state.signal, signals[0], signals[1]];
        });
        expect(indicator.state().cycle.hasCycle).toBeTrue();
    });

    it('skips NaN, rolls back rejected samples, and resets', () => {
        const indicator = new AdaptiveBandPassIndicator();
        const initial = indicator.state();
        const [, ...series] = referenceCases[0];
        data.testInput.forEach((sample, i) => {
            if (i === 2 || i === 51) {
                const published = indicator.output();
                const state = indicator.state();
                expectOutput(outputValues(indicator.update(NaN)), [NaN, NaN, NaN, NaN], i);
                for (const bad of [Infinity, -1e308]) {
                    expect(() => indicator.update(bad)).toThrowError();
                }
                expect(indicator.output()).toBe(published);
                expect(indicator.state()).toEqual(state);
                expect(indicator.samplesSeen()).toBe(i);
            }
            expectOutput(outputValues(indicator.update(sample)), series.map(values => values[i]), i);
        });
        indicator.reset();
        expect(indicator.state()).toEqual(initial);
        expect(indicator.isPrimed()).toBeFalse();
        expect(indicator.samplesSeen()).toBe(0);
        for (let i = 0; i < 51; i++) {
            indicator.update(0);
        }
        expectOutput(outputValues(indicator.output()), [0, 0, 10, 9], 50);
    });

    it('describes all four series and applies component mnemonics', () => {
        const cases: [AdaptiveBandPassIndicatorParams, string][] = [
            [{}, ''],
            [{ barComponent: BarComponent.Open }, ', o'],
            [{ quoteComponent: QuoteComponent.Bid }, ', b'],
            [{ tradeComponent: TradeComponent.Volume }, ', v'],
            [{ barComponent: BarComponent.Open, quoteComponent: QuoteComponent.Bid }, ', o, b'],
            [{ barComponent: BarComponent.Open, tradeComponent: TradeComponent.Volume }, ', o, v'],
            [{ quoteComponent: QuoteComponent.Bid, tradeComponent: TradeComponent.Volume }, ', b, v'],
        ];
        for (const [components, suffix] of cases) {
            const indicator = new AdaptiveBandPassIndicator({ ...components, smoothingPeriod: 10.5 });
            const metadata = indicator.metadata();
            const argumentsText = `(10, 48, 3, 48, 10.5, 0.3${suffix})`;
            expect(metadata.identifier).toBe(IndicatorIdentifier.AdaptiveBandPassIndicator);
            expect(metadata.mnemonic).toBe('adabpi' + argumentsText);
            expect(metadata.outputs.map(entry => entry.mnemonic)).toEqual(['adabpi', 'adabpi-trig', 'adabpi-dc', 'adabpi-tp'].map(prefix => prefix + argumentsText));
            expect(metadata.outputs.map(entry => entry.shape)).toEqual([Shape.Scalar, Shape.Scalar, Shape.Scalar, Shape.Scalar]);
            expect(metadata.outputs.map(entry => entry.kind)).toEqual([
                AdaptiveBandPassIndicatorOutput.SIGNAL, AdaptiveBandPassIndicatorOutput.TRIGGER,
                AdaptiveBandPassIndicatorOutput.DOMINANT_CYCLE, AdaptiveBandPassIndicatorOutput.TUNED_PERIOD,
            ]);
        }
    });

    it('routes all entities to one update and preserves timestamps', () => {
        const indicator = new AdaptiveBandPassIndicator({
            barComponent: BarComponent.Open, quoteComponent: QuoteComponent.Bid, tradeComponent: TradeComponent.Volume,
        });
        const control = new AdaptiveBandPassIndicator();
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
            expect(result.every(item => item instanceof Scalar && item.time === time)).toBeTrue();
            const target = control.update(i % updates.length === 0 ? data.testOpen[i] : sample);
            expectOutput(result.map(item => item.value), outputValues(target), i);
        });
    });

    it('accepts factory defaults and overrides and rejects invalid configuration', () => {
        const id = IndicatorIdentifier.AdaptiveBandPassIndicator;
        expect(createIndicator(id).metadata().mnemonic).toBe('adabpi(10, 48, 3, 48, 10, 0.3)');
        const custom = createIndicator(id, { averagingLength: 0, smoothingPeriod: 10.5, bandwidth: 0.1 }) as AdaptiveBandPassIndicator;
        expect(custom.warmupBars()).toBe(95);
        expect(custom.metadata().mnemonic).toBe('adabpi(10, 48, 0, 48, 10.5, 0.1)');
        for (const invalid of [
            { minPeriod: 5 }, { maxPeriod: 9 }, { averagingLength: 1 }, { averagingLength: true },
            { highpassPeriod: 4 }, { highpassPeriod: 1e308 }, { smoothingPeriod: 1 },
            { smoothingPeriod: NaN }, { smoothingPeriod: null }, { bandwidth: 0 }, { bandwidth: 2.25 }, { bandwidth: 1e-10 }, { bandwidth: Infinity },
            { bandwidth: null }, { barComponent: 99 }, { unknown: 1 },
        ]) {
            expect(() => createIndicator(id, invalid)).toThrowError();
        }
    });
});
