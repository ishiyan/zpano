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
    InverseFisherCyberCycle, InverseFisherCyberCycleOutput, type InverseFisherCyberCycleParams,
    defaultParams, inverseFisherCyberCycleMnemonic,
} from './inverse-fisher-cyber-cycle.js';
import * as data from './testdata.js';

describe('InverseFisherCyberCycle', () => {
    const cases = [
        [0.001, data.expectedA0_001], [0.005, data.expectedA0_005], [0.01, data.expectedA0_01],
        [0.03, data.expectedA0_03], [0.05, data.expectedA0_05], [0.07, data.expectedA0_07],
        [0.1, data.expectedA0_1], [0.15, data.expectedA0_15], [0.25, data.expectedA0_25],
        [0.5, data.expectedA0_5], [0.9, data.expectedA0_9], [1, data.expectedA1],
    ] as const;

    for (const [alpha, expected] of cases) {
        it(`matches all reference samples for alpha ${alpha}`, () => {
            const subject = new InverseFisherCyberCycle({ alpha });
            expect(subject.warmupBars()).toBe(0);
            expect(subject.isPrimed()).toBeFalse();
            expect(subject.value()).toBeNaN();
            expect(data.testInput.length).toBe(252);
            expect(expected.length).toBe(252);
            data.testInput.forEach((sample, i) => {
                const actual = subject.update(sample);
                expect(Number.isFinite(actual)).withContext(`bar ${i + 1}`).toBeTrue();
                expect(Math.abs(actual - expected[i])).withContext(`bar ${i + 1}`).toBeLessThanOrEqual(1e-13);
                expect(subject.isPrimed()).toBeTrue();
                expect(subject.value()).toBe(actual);
            });
        });
    }

    it('omits NaNs, switches after six accepted samples, and replays after reset', () => {
        const subject = new InverseFisherCyberCycle();
        const other = new InverseFisherCyberCycle({ alpha: 1 });
        expect(subject.update(NaN)).toBeNaN();
        expect(subject.isPrimed()).toBeFalse();
        const seeds = data.testInput.slice(0, 6).map(sample => subject.update(sample));
        expect(seeds).toEqual(data.testInput.slice(0, 6).map(sample => other.update(sample)));
        expect(subject.update(NaN)).toBeNaN();
        expect(subject.value()).toBe(seeds[5]);
        const seventh = subject.update(data.testInput[6]);
        expect(Math.abs(seventh - data.expectedA0_07[6])).toBeLessThanOrEqual(1e-13);
        expect(seventh).not.toBe(other.update(data.testInput[6]));
        subject.reset();
        expect(subject.isPrimed()).toBeFalse();
        expect(subject.value()).toBeNaN();
        expect(data.testInput.slice(0, 7).map(sample => subject.update(sample))).toEqual([...seeds, seventh]);
    });

    it('rejects non-finite input and overflowing arithmetic atomically', () => {
        for (const [first, overflow] of [[7e307, /smoother overflowed/], [-7e307, /Cycle arithmetic overflowed/]] as const) {
            const subject = new InverseFisherCyberCycle();
            const control = new InverseFisherCyberCycle();
            expect(subject.update(first)).toBe(Math.sign(first));
            control.update(first);
            expect(() => subject.update(7e307)).toThrowError(overflow);
            for (const invalid of [Infinity, -Infinity, '10', true, null]) {
                expect(() => subject.update(invalid as number)).toThrowError();
            }
            expect(subject.value()).toBe(Math.sign(first));
            expect(subject.update(0)).toBe(control.update(0));
            subject.reset();
            expect(subject.update(4e-20)).toBe(0);
        }
    });

    it('creates default and customized indicators through the factory', () => {
        const id = IndicatorIdentifier.InverseFisherCyberCycle;
        expect(createIndicator(id).metadata().mnemonic).toBe('ifcc(0.07)');
        expect(createIndicator(id, { alpha: 0.5, barComponent: BarComponent.Median }).metadata().mnemonic)
            .toBe('ifcc(0.5, hl/2)');
        for (const alpha of [0, -0.01, 1.01, Infinity, NaN, 1e-300, true, '0.07', null]) {
            expect(() => createIndicator(id, { alpha })).toThrowError();
        }
    });

    const mnemonicCases: [InverseFisherCyberCycleParams, string][] = [
        [defaultParams(), 'ifcc(0.07)'],
        [{ barComponent: BarComponent.Open }, 'ifcc(0.07, o)'],
        [{ quoteComponent: QuoteComponent.Bid }, 'ifcc(0.07, b)'],
        [{ tradeComponent: TradeComponent.Volume }, 'ifcc(0.07, v)'],
        [{ barComponent: BarComponent.Open, quoteComponent: QuoteComponent.Bid }, 'ifcc(0.07, o, b)'],
        [{ barComponent: BarComponent.Open, tradeComponent: TradeComponent.Volume }, 'ifcc(0.07, o, v)'],
        [{ quoteComponent: QuoteComponent.Bid, tradeComponent: TradeComponent.Volume }, 'ifcc(0.07, b, v)'],
        [{ alpha: 1, barComponent: BarComponent.Close, quoteComponent: QuoteComponent.Mid, tradeComponent: TradeComponent.Price }, 'ifcc(1)'],
        [{ alpha: 1e-16, barComponent: BarComponent.Average, quoteComponent: QuoteComponent.Weighted, tradeComponent: TradeComponent.Volume },
            'ifcc(1e-16, ohlc/4, (bbs+aas)/(bs+as), v)'],
    ];
    for (const [params, mnemonic] of mnemonicCases) {
        it(`describes ${mnemonic} as one scalar`, () => {
            expect(inverseFisherCyberCycleMnemonic(params)).toBe(mnemonic);
            const metadata = new InverseFisherCyberCycle(params).metadata();
            expect(metadata.identifier).toBe(IndicatorIdentifier.InverseFisherCyberCycle);
            expect(metadata.mnemonic).toBe(mnemonic);
            expect(metadata.description).toBe(`Inverse Fisher Cyber Cycle (IFCC) ${mnemonic}`);
            expect(metadata.outputs.length).toBe(1);
            expect(metadata.outputs[0].kind).toBe(InverseFisherCyberCycleOutput.VALUE);
            expect(metadata.outputs[0].shape).toBe(Shape.Scalar);
            expect(metadata.outputs[0].mnemonic).toBe(mnemonic);
        });
    }

    it('routes default and overridden components and preserves timestamps', () => {
        const time = new Date(Date.UTC(2024, 0, 2));
        const scalar = new Scalar({ time, value: 2 });
        const bar = new Bar({ time, open: data.testOpen[0] / 100, high: data.testHigh[0] / 100,
            low: data.testLow[0] / 100, close: data.testInput[0] / 100, volume: 10 });
        const quote = new Quote({ time, bidPrice: 1, askPrice: 3, bidSize: 4, askSize: 5 });
        const trade = new Trade({ time, price: 2, volume: 3 });
        const inputs: [InverseFisherCyberCycleParams, number[]][] = [
            [{}, [2, bar.close, 2, 2]],
            [{ barComponent: BarComponent.Open, quoteComponent: QuoteComponent.Bid, tradeComponent: TradeComponent.Volume }, [2, bar.open, 1, 3]],
        ];
        for (const [params, prices] of inputs) {
            const subject = new InverseFisherCyberCycle(params);
            const control = new InverseFisherCyberCycle(params);
            const outputs = [subject.updateScalar(scalar), subject.updateBar(bar), subject.updateQuote(quote), subject.updateTrade(trade)];
            outputs.forEach((output, i) => {
                expect(output.length).toBe(1);
                expect(output[0]).toBeInstanceOf(Scalar);
                expect((output[0] as Scalar).time).toBe(time);
                expect((output[0] as Scalar).value).toBe(control.update(prices[i]));
            });
        }
    });
});
