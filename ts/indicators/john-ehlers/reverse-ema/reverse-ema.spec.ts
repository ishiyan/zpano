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
import { ReverseEma, ReverseEmaOutput, type ReverseEmaParams, reverseEmaMnemonic } from './reverse-ema.js';
import * as data from './testdata.js';

describe('ReverseEma', () => {
    const cases: [number, number[]][] = [
        [0.001, data.expectedA0_001], [0.005, data.expectedA0_005], [0.01, data.expectedA0_01],
        [0.02, data.expectedA0_02], [0.05, data.expectedA0_05], [0.075, data.expectedA0_075],
        [0.1, data.expectedA0_1], [0.15, data.expectedA0_15], [0.2, data.expectedA0_2],
        [0.3, data.expectedA0_3], [0.5, data.expectedA0_5], [0.8, data.expectedA0_8],
        [0.99, data.expectedA0_99], [1, data.expectedA1],
    ];

    for (const [alpha, expected] of cases) {
        it(`matches the reference for alpha ${alpha}`, () => {
            const subject = new ReverseEma({ alpha });
            expect(data.testInput.length).toBe(252);
            expect(expected.length).toBe(data.testInput.length);
            for (const [i, sample] of data.testInput.entries()) {
                const actual = subject.update(sample);
                expect(subject.isPrimed()).withContext(`bar ${i + 1}`).toBe(i >= 8);
                if (Number.isNaN(expected[i])) {
                    expect(actual).withContext(`bar ${i + 1}`).toBeNaN();
                } else {
                    expect(Math.abs(actual - expected[i])).withContext(`bar ${i + 1}`).toBeLessThanOrEqual(1e-13);
                }
            }
        });
    }

    it('skips missing and invalid samples and replays after reset', () => {
        const subject = new ReverseEma();
        const control = new ReverseEma();
        expect(subject.alpha).toBe(0.1);
        expect(subject.warmupBars()).toBe(8);
        expect(subject.isPrimed()).toBeFalse();
        expect(subject.value()).toBeNaN();
        for (const [i, sample] of data.testInput.entries()) {
            const latest = subject.value();
            expect(subject.update(NaN)).toBeNaN();
            for (const invalid of [Infinity, -Infinity]) {
                expect(() => subject.update(invalid)).toThrowError('sample must be finite or NaN');
            }
            expect(Object.is(subject.value(), latest)).toBeTrue();
            const actual = subject.update(sample);
            const expected = control.update(sample);
            if (i < 8) {
                expect(actual).toBeNaN();
            } else {
                expect(actual).toBe(expected);
            }
        }
        expect(subject.value()).toBe(control.value());
        subject.reset();
        expect(subject.isPrimed()).toBeFalse();
        expect(subject.value()).toBeNaN();
        for (const sample of data.testInput.slice(0, 8)) {
            expect(subject.update(sample)).toBeNaN();
        }
        expect(Math.abs(subject.update(data.testInput[8]) - data.expectedA0_1[8])).toBeLessThanOrEqual(1e-13);
    });

    it('validates alpha and computes the exact eight-bar difference at alpha one', () => {
        for (const alpha of [0, -0.1, 1.001, NaN, Infinity, -Infinity]) {
            expect(() => new ReverseEma({ alpha })).toThrowError('alpha must be finite and in (0, 1]');
        }
        expect(new ReverseEma({ alpha: 1e-300 }).metadata().mnemonic).toBe('reema(1e-300)');
        const subject = new ReverseEma({ alpha: 1 });
        for (const [i, sample] of data.testInput.entries()) {
            const actual = subject.update(sample);
            if (i >= 8) {
                expect(actual).toBe(sample - data.testInput[i - 8]);
            }
        }
    });

    it('builds scalar metadata and component mnemonics', () => {
        const components: [ReverseEmaParams, string][] = [
            [{}, 'reema(0.1)'],
            [{ barComponent: BarComponent.Open }, 'reema(0.1, o)'],
            [{ quoteComponent: QuoteComponent.Bid }, 'reema(0.1, b)'],
            [{ tradeComponent: TradeComponent.Volume }, 'reema(0.1, v)'],
            [{ barComponent: BarComponent.Open, quoteComponent: QuoteComponent.Bid }, 'reema(0.1, o, b)'],
            [{ barComponent: BarComponent.Open, tradeComponent: TradeComponent.Volume }, 'reema(0.1, o, v)'],
            [{ quoteComponent: QuoteComponent.Bid, tradeComponent: TradeComponent.Volume }, 'reema(0.1, b, v)'],
            [{ alpha: 1, barComponent: BarComponent.Close, quoteComponent: QuoteComponent.Mid, tradeComponent: TradeComponent.Price }, 'reema(1)'],
        ];
        for (const [params, mnemonic] of components) {
            expect(reverseEmaMnemonic(params)).toBe(mnemonic);
            const metadata = new ReverseEma(params).metadata();
            expect(metadata.identifier).toBe(IndicatorIdentifier.ReverseEma);
            expect(metadata.mnemonic).toBe(mnemonic);
            expect(metadata.description).toBe(`Reverse EMA (REEMA) ${mnemonic}`);
            expect(metadata.outputs.length).toBe(1);
            expect(metadata.outputs[0].kind).toBe(ReverseEmaOutput.VALUE);
            expect(metadata.outputs[0].shape).toBe(Shape.Scalar);
            expect(metadata.outputs[0].mnemonic).toBe(mnemonic);
        }
    });

    it('routes timestamped entities through the configured components', () => {
        const time = new Date(2024, 0, 2);
        const scalar = new Scalar({ time, value: 2 });
        const bar = new Bar({ time, open: data.testOpen[0], high: data.testHigh[0],
            low: data.testLow[0], close: data.testInput[0], volume: 10 });
        const quote = new Quote({ time, bidPrice: 1, askPrice: 3, bidSize: 4, askSize: 5 });
        const trade = new Trade({ time, price: 2, volume: 3 });
        const cases: [ReverseEmaParams, number[]][] = [
            [{}, [2, bar.close, 2, 2]],
            [{ barComponent: BarComponent.Open, quoteComponent: QuoteComponent.Bid, tradeComponent: TradeComponent.Volume }, [2, bar.open, 1, 3]],
        ];
        for (const [params, samples] of cases) {
            const subject = new ReverseEma(params);
            const control = new ReverseEma(params);
            for (const sample of data.testInput.slice(0, 8)) {
                subject.update(sample);
                control.update(sample);
            }
            const outputs = [subject.updateScalar(scalar), subject.updateBar(bar), subject.updateQuote(quote), subject.updateTrade(trade)];
            for (const [i, output] of outputs.entries()) {
                expect(output.length).toBe(1);
                expect(output[0]).toBeInstanceOf(Scalar);
                expect((output[0] as Scalar).time).toBe(time);
                expect((output[0] as Scalar).value).toBe(control.update(samples[i]));
            }
        }
    });

    it('supports default and overridden factory parameters', () => {
        expect(createIndicator(IndicatorIdentifier.ReverseEma).metadata().mnemonic).toBe('reema(0.1)');
        expect(createIndicator(IndicatorIdentifier.ReverseEma, { alpha: 0.5, barComponent: BarComponent.Open })
            .metadata().mnemonic).toBe('reema(0.5, o)');
        for (const alpha of [0, null, '0.1']) {
            expect(() => createIndicator(IndicatorIdentifier.ReverseEma, { alpha })).toThrowError();
        }
    });
});
