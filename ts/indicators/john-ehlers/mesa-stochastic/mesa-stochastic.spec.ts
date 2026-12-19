import {} from 'jasmine';

import { Bar } from '../../../entities/bar';
import { BarComponent } from '../../../entities/bar-component';
import { Quote } from '../../../entities/quote';
import { QuoteComponent } from '../../../entities/quote-component';
import { Scalar } from '../../../entities/scalar';
import { Trade } from '../../../entities/trade';
import { TradeComponent } from '../../../entities/trade-component';
import { IndicatorIdentifier } from '../../core/indicator-identifier';
import { Shape } from '../../core/outputs/shape/shape';
import { createIndicator } from '../../factory/factory';
import { MesaStochastic, MesaStochasticOutput, MesaStochasticParams, mesaStochasticMnemonic } from './mesa-stochastic';
import * as testdata from './testdata';

const referenceCases = [
    [2, 10, 48, testdata.expectedN2_LP10_HP48],
    [5, 10, 48, testdata.expectedN5_LP10_HP48],
    [10, 10, 48, testdata.expectedN10_LP10_HP48],
    [14, 10, 48, testdata.expectedN14_LP10_HP48],
    [20, 10, 48, testdata.expectedN20_LP10_HP48],
    [30, 10, 48, testdata.expectedN30_LP10_HP48],
    [48, 10, 48, testdata.expectedN48_LP10_HP48],
    [100, 10, 48, testdata.expectedN100_LP10_HP48],
    [20, 5, 24, testdata.expectedN20_LP5_HP24],
    [20, 10.5, 48, testdata.expectedN20_LP10_5_HP48],
    [20, 20, 80, testdata.expectedN20_LP20_HP80],
    [40, 40, 80, testdata.expectedN40_LP40_HP80],
] as const;

function expectValue(expected: number, actual: number, context = ''): void {
    if (Number.isNaN(expected)) {
        expect(actual).withContext(context).toBeNaN();
    } else {
        expect(Math.abs(expected - actual)).withContext(context).toBeLessThanOrEqual(1e-13);
    }
}

describe('MesaStochastic', () => {
    it('matches all twelve 252-bar series including warmup and unclipped overshoot', () => {
        expect(testdata.testInput.length).toBe(252);
        let minimum = 1;
        let maximum = 0;
        for (const [length, shortestCyclePeriod, longestCyclePeriod, expected] of referenceCases) {
            const indicator = new MesaStochastic({ length, shortestCyclePeriod, longestCyclePeriod });
            const warmup = length + 5;
            expect(expected.length).toBe(252);
            expect(indicator.warmupBars()).toBe(warmup);
            expect(indicator.isPrimed()).toBeFalse();
            expect(indicator.value()).toBeNaN();
            for (const [index, sample] of testdata.testInput.entries()) {
                const actual = indicator.update(sample);
                expectValue(expected[index], actual, `(${length}, ${shortestCyclePeriod}, ${longestCyclePeriod}), bar ${index + 1}`);
                expectValue(actual, indicator.value());
                expect(indicator.isPrimed()).toBe(index >= warmup);
                if (!Number.isNaN(actual)) {
                    minimum = Math.min(minimum, actual);
                    maximum = Math.max(maximum, actual);
                }
            }
        }
        expect(minimum).toBeLessThan(0);
        expect(maximum).toBeGreaterThan(1);
    });

    it('ignores NaNs, rejects infinities, and reproduces the stream after reset', () => {
        const indicator = MesaStochastic.default();
        for (let replay = 0; replay < 2; replay++) {
            expect(indicator.isPrimed()).toBeFalse();
            expect(indicator.value()).toBeNaN();
            for (const [index, sample] of testdata.testInput.entries()) {
                const latest = indicator.value();
                const primed = indicator.isPrimed();
                expect(indicator.update(NaN)).toBeNaN();
                expect(() => indicator.update(Infinity)).toThrowError(/sample/);
                expect(() => indicator.update(-Infinity)).toThrowError(/sample/);
                expectValue(latest, indicator.value());
                expect(indicator.isPrimed()).toBe(primed);
                expectValue(testdata.expectedN20_LP10_HP48[index], indicator.update(sample));
            }
            indicator.reset();
        }
    });

    it('validates parameters and converges to 0.5 for a flat window', () => {
        for (const params of [
            { length: 1 }, { length: 2.5 }, { length: NaN },
            { shortestCyclePeriod: 1.5 }, { shortestCyclePeriod: NaN }, { shortestCyclePeriod: Infinity },
            { longestCyclePeriod: 10 }, { longestCyclePeriod: NaN }, { longestCyclePeriod: Infinity },
        ]) {
            expect(() => new MesaStochastic(params)).toThrow();
        }
        const indicator = new MesaStochastic();
        for (let index = 0; index < 252; index++) {
            indicator.update(-7);
        }
        expectValue(0.5, indicator.value());
    });

    it('includes the configured mnemonic and scalar metadata', () => {
        const bar = { barComponent: BarComponent.Open };
        const quote = { quoteComponent: QuoteComponent.Bid };
        const trade = { tradeComponent: TradeComponent.Volume };
        const cases: Array<[MesaStochasticParams, string]> = [
            [{}, ''], [bar, ', o'], [quote, ', b'], [trade, ', v'],
            [{ ...bar, ...quote }, ', o, b'], [{ ...bar, ...trade }, ', o, v'],
            [{ ...quote, ...trade }, ', b, v'],
        ];
        for (const [components, suffix] of cases) {
            const params = { shortestCyclePeriod: 10.5, ...components };
            const expected = `mesto(20, 10.5, 48${suffix})`;
            const metadata = new MesaStochastic(params).metadata();
            expect(mesaStochasticMnemonic(params)).toBe(expected);
            expect(metadata.identifier).toBe(IndicatorIdentifier.MesaStochastic);
            expect(metadata.mnemonic).toBe(expected);
            expect(metadata.description).toBe(`MESA Stochastic (MESTO) ${expected}`);
            expect(metadata.outputs.length).toBe(1);
            expect(metadata.outputs[0].kind).toBe(MesaStochasticOutput.VALUE);
            expect(metadata.outputs[0].shape).toBe(Shape.Scalar);
            expect(metadata.outputs[0].mnemonic).toBe(expected);
        }
    });

    it('routes entity components and timestamps through the factory indicator', () => {
        const id = IndicatorIdentifier.MesaStochastic;
        expect(createIndicator(id).metadata().mnemonic).toBe('mesto(20, 10, 48)');
        for (const params of [{ length: true }, { shortestCyclePeriod: null }, { tradeComponent: 100 }, { extra: 5 }]) {
            expect(() => createIndicator(id, params)).toThrow();
        }

        const params = { length: 5, shortestCyclePeriod: 10.5, longestCyclePeriod: 60 };
        const configured = { ...params, barComponent: BarComponent.Open, quoteComponent: QuoteComponent.Bid, tradeComponent: TradeComponent.Volume };
        const reference = createIndicator(id, params);
        const barIndicator = createIndicator(id, configured);
        const quoteIndicator = createIndicator(id, configured);
        const tradeIndicator = createIndicator(id, configured);
        expect(barIndicator.metadata().mnemonic).toBe('mesto(5, 10.5, 60, o, b, v)');
        const time = new Date(Date.UTC(2024, 0, 2));
        for (const [index, close] of testdata.testInput.entries()) {
            const open = testdata.testOpen[index];
            const high = testdata.testHigh[index];
            const low = testdata.testLow[index];
            const scalar = Object.assign(new Scalar(), { time, value: open });
            const bar = Object.assign(new Bar(), { time, open, high, low, close, volume: 1000 });
            const quote = Object.assign(new Quote(), { time, bidPrice: open, askPrice: high, bidSize: 1, askSize: 1 });
            const trade = Object.assign(new Trade(), { time, price: close, volume: open });
            const expected = reference.updateScalar(scalar)[0] as Scalar;
            for (const output of [barIndicator.updateBar(bar), quoteIndicator.updateQuote(quote), tradeIndicator.updateTrade(trade)]) {
                expect(output.length).toBe(1);
                const actual = output[0] as Scalar;
                expect(actual.time).toBe(time);
                expectValue(expected.value, actual.value);
            }
        }
    });
});
