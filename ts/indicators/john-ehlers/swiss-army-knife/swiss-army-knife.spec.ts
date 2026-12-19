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
import { SwissArmyKnifeOutput } from './output.js';
import { defaultParams, SwissArmyKnifeParams, swissArmyKnifeMnemonic } from './params.js';
import { SwissArmyKnife } from './swiss-army-knife.js';
import * as data from './testdata.js';

const referenceCases = [
    ['EMA', 0, 20, 0.1, data.expectedTEMA_N0_P20_D0_1],
    ['SMA', 20, 20, 0.1, data.expectedTSMA_N20_P20_D0_1],
    ['Gauss', 0, 20, 0.1, data.expectedTGAUSS_N0_P20_D0_1],
    ['Butter', 0, 20, 0.1, data.expectedTBUTTER_N0_P20_D0_1],
    ['Smooth', 0, 20, 0.1, data.expectedTSMOOTH_N0_P20_D0_1],
    ['HP', 0, 20, 0.1, data.expectedTHP_N0_P20_D0_1],
    ['2PHP', 0, 20, 0.1, data.expectedT2PHP_N0_P20_D0_1],
    ['BP', 0, 20, 0.1, data.expectedTBP_N0_P20_D0_1],
    ['BS', 0, 20, 0.1, data.expectedTBS_N0_P20_D0_1],
    ['EMA', 0, 5, 0.1, data.expectedTEMA_N0_P5_D0_1],
    ['Gauss', 0, 5, 0.1, data.expectedTGAUSS_N0_P5_D0_1],
    ['Butter', 0, 5, 0.1, data.expectedTBUTTER_N0_P5_D0_1],
    ['HP', 0, 5, 0.1, data.expectedTHP_N0_P5_D0_1],
    ['2PHP', 0, 5, 0.1, data.expectedT2PHP_N0_P5_D0_1],
    ['BP', 0, 5, 0.1, data.expectedTBP_N0_P5_D0_1],
    ['BS', 0, 5, 0.1, data.expectedTBS_N0_P5_D0_1],
    ['EMA', 0, 50, 0.1, data.expectedTEMA_N0_P50_D0_1],
    ['Gauss', 0, 50, 0.1, data.expectedTGAUSS_N0_P50_D0_1],
    ['Butter', 0, 50, 0.1, data.expectedTBUTTER_N0_P50_D0_1],
    ['HP', 0, 50, 0.1, data.expectedTHP_N0_P50_D0_1],
    ['2PHP', 0, 50, 0.1, data.expectedT2PHP_N0_P50_D0_1],
    ['BP', 0, 50, 0.1, data.expectedTBP_N0_P50_D0_1],
    ['BS', 0, 50, 0.1, data.expectedTBS_N0_P50_D0_1],
    ['BP', 0, 20, 0.05, data.expectedTBP_N0_P20_D0_05],
    ['BS', 0, 20, 0.05, data.expectedTBS_N0_P20_D0_05],
    ['BP', 0, 20, 0.5, data.expectedTBP_N0_P20_D0_5],
    ['BS', 0, 20, 0.5, data.expectedTBS_N0_P20_D0_5],
    ['SMA', 1, 20, 0.1, data.expectedTSMA_N1_P20_D0_1],
    ['SMA', 5, 20, 0.1, data.expectedTSMA_N5_P20_D0_1],
    ['SMA', 251, 20, 0.1, data.expectedTSMA_N251_P20_D0_1],
    ['SMA', 252, 20, 0.1, data.expectedTSMA_N252_P20_D0_1],
    ['Gauss', 5, 20, 0.1, data.expectedTGAUSS_N5_P20_D0_1],
    ['HP', 5, 20, 0.1, data.expectedTHP_N5_P20_D0_1],
    ['BP', 5, 20, 0.1, data.expectedTBP_N5_P20_D0_1],
    ['Smooth', 5, 20, 0.1, data.expectedTSMOOTH_N5_P20_D0_1],
    ['BP', 0, 20.5, 0.1, data.expectedTBP_N0_P20_5_D0_1],
] as const;

function expectValue(actual: number, expected: number): void {
    if (Number.isNaN(expected)) {
        expect(actual).toBeNaN();
    } else {
        expect(Math.abs(actual - expected)).toBeLessThanOrEqual(3e-11 * Math.max(1, Math.abs(expected)));
    }
}

describe('SwissArmyKnife', () => {
    for (const [filterType, n, period, delta, expected] of referenceCases) {
        it(`matches the 252-bar fixture for ${filterType}, n=${n}, period=${period}, delta=${delta}`, () => {
            expect(data.testInput.length).toBe(252);
            expect(expected.length).toBe(252);
            const indicator = new SwissArmyKnife({ filterType, n, period, delta });
            expect(indicator.warmupBars()).toBe(n);
            expect(indicator.isPrimed()).toBeFalse();
            expect(indicator.value()).toBeNaN();
            for (const [i, sample] of data.testInput.entries()) {
                const actual = indicator.update(sample);
                expectValue(actual, expected[i]);
                expectValue(indicator.value(), actual);
                expect(indicator.isPrimed()).withContext(`sample ${i}`).toBe(i >= n);
            }
        });
    }

    it('skips missing samples, rejects invalid arithmetic atomically, and resets', () => {
        const indicator = new SwissArmyKnife({ filterType: 'SMA', n: 5 });
        for (let replay = 0; replay < 2; replay++) {
            expect(indicator.value()).toBeNaN();
            expect(indicator.isPrimed()).toBeFalse();
            for (const [i, sample] of data.testInput.entries()) {
                const last = indicator.value();
                const primed = indicator.isPrimed();
                expect(indicator.update(Number.NaN)).toBeNaN();
                expect(() => indicator.update(Infinity)).toThrow();
                expect(() => indicator.update(-Infinity)).toThrow();
                expectValue(indicator.value(), last);
                expect(indicator.isPrimed()).toBe(primed);
                expectValue(indicator.update(sample), data.expectedTSMA_N5_P20_D0_1[i]);
            }
            indicator.reset();
        }
        const smooth = new SwissArmyKnife({ filterType: 'Smooth' });
        const last = smooth.update(1e308);
        for (let i = 0; i < 2; i++) {
            expect(() => smooth.update(0)).toThrowError('non-finite filter arithmetic');
            expect(smooth.value()).toBe(last);
        }
    });

    it('builds the descriptor-backed metadata and component mnemonics', () => {
        const bar = { barComponent: BarComponent.Open };
        const quote = { quoteComponent: QuoteComponent.Bid };
        const trade = { tradeComponent: TradeComponent.Volume };
        const cases: [SwissArmyKnifeParams, string][] = [
            [{}, ''], [bar, ', o'], [quote, ', b'], [trade, ', v'],
            [{ ...bar, ...quote }, ', o, b'], [{ ...bar, ...trade }, ', o, v'], [{ ...quote, ...trade }, ', b, v'],
        ];
        for (const [components, suffix] of cases) {
            const params: SwissArmyKnifeParams = { filterType: '2PHP', n: 5, period: 20.5, ...components };
            const expected = `sakn(2PHP, 5, 20.5, 0.1${suffix})`;
            const metadata = new SwissArmyKnife(params).metadata();
            expect(swissArmyKnifeMnemonic(params)).toBe(expected);
            expect(metadata.identifier).toBe(IndicatorIdentifier.SwissArmyKnife);
            expect(metadata.mnemonic).toBe(expected);
            expect(metadata.description).toBe(`Swiss Army Knife (SAKN) ${expected}`);
            expect(metadata.outputs.length).toBe(1);
            expect(metadata.outputs[0].kind).toBe(SwissArmyKnifeOutput.VALUE);
            expect(metadata.outputs[0].shape).toBe(Shape.Scalar);
            expect(metadata.outputs[0].mnemonic).toBe(expected);
        }
    });

    it('validates factory parameters and routes components and timestamps', () => {
        const id = IndicatorIdentifier.SwissArmyKnife;
        expect(defaultParams()).toEqual({ filterType: 'BP', n: 0, period: 20, delta: 0.1 });
        expect(createIndicator(id).metadata().mnemonic).toBe('sakn(BP, 0, 20, 0.1)');
        for (const invalid of [
            { filterType: 'DFT' }, { filterType: 'bp' }, { filterType: 'SMA' }, { n: -1 }, { n: true },
            { n: 1.5 }, { period: 4 }, { period: Infinity }, { period: null }, { delta: 0.049 },
            { delta: 0.501 }, { barComponent: 100 },
        ]) {
            expect(() => createIndicator(id, invalid)).toThrow();
        }

        const params = { filterType: 'Gauss', n: 5, period: 20.5, delta: 0.05 };
        const configured = { ...params, barComponent: BarComponent.Open, quoteComponent: QuoteComponent.Bid, tradeComponent: TradeComponent.Volume };
        const reference = createIndicator(id, params);
        const [barIndicator, quoteIndicator, tradeIndicator] = Array.from({ length: 3 }, () => createIndicator(id, configured));
        expect(barIndicator.metadata().mnemonic).toBe('sakn(Gauss, 5, 20.5, 0.05, o, b, v)');
        const time = new Date(Date.UTC(2024, 0, 2));
        for (const [i, close] of data.testInput.entries()) {
            const open = data.testOpen[i];
            const high = data.testHigh[i];
            const low = data.testLow[i];
            const scalar = Object.assign(new Scalar(), { time, value: open });
            const bar = Object.assign(new Bar(), { time, open, high, low, close, volume: 1000 });
            const quote = Object.assign(new Quote(), { time, bidPrice: open, askPrice: high, bidSize: 1, askSize: 1 });
            const trade = Object.assign(new Trade(), { time, price: close, volume: open });
            const expected = reference.updateScalar(scalar)[0] as Scalar;
            for (const output of [barIndicator.updateBar(bar), quoteIndicator.updateQuote(quote), tradeIndicator.updateTrade(trade)]) {
                expect(output.length).toBe(1);
                const actual = output[0] as Scalar;
                expect(actual.time).toBe(time);
                expectValue(actual.value, expected.value);
            }
        }
    });
});
