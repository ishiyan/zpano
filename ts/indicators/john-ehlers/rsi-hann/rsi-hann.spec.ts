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
import { RsiHannOutput } from './output.js';
import { RsiHannParams, defaultParams, rsiHannMnemonic } from './params.js';
import { RsiHann } from './rsi-hann.js';
import {
    expectedL1, expectedL2, expectedL3, expectedL5, expectedL8, expectedL10, expectedL14,
    expectedL20, expectedL30, expectedL126, expectedL251, expectedL252, testHigh, testInput, testLow, testOpen,
} from './testdata.js';

function compare(actual: number, expected: number, i: number): void {
    if (Number.isNaN(expected)) {
        expect(actual).withContext(`sample ${i}`).toBeNaN();
    } else {
        expect(actual).withContext(`sample ${i}`).toBeCloseTo(expected, 13);
        expect(Math.abs(actual)).toBeLessThanOrEqual(1);
    }
}

describe('RsiHann', () => {
    const cases = [
        [1, expectedL1], [2, expectedL2], [3, expectedL3], [5, expectedL5], [8, expectedL8], [10, expectedL10],
        [14, expectedL14], [20, expectedL20], [30, expectedL30], [126, expectedL126], [251, expectedL251], [252, expectedL252],
    ] as const;
    for (const [length, expected] of cases) {
        it(`matches the reference for length ${length}`, () => {
            const indicator = new RsiHann({ length });
            expect(indicator.warmupBars()).toBe(length);
            expect(expected.length).toBe(testInput.length);
            for (const [i, sample] of testInput.entries()) {
                compare(indicator.update(sample), expected[i], i);
                compare(indicator.value, expected[i], i);
                expect(indicator.isPrimed()).toBe(i >= length);
            }
        });
    }

    it('retains the ratio on flat windows and resets to zero', () => {
        const indicator = new RsiHann({ length: 3 });
        for (const sample of [-2, -1, 0]) expect(indicator.update(sample)).toBeNaN();
        for (let i = 0; i < 4; i++) expect(indicator.update(1)).toBe(1);
        indicator.reset();
        expect(indicator.isPrimed()).toBeFalse();
        expect(indicator.value).toBeNaN();
        for (let i = 0; i < 3; i++) expect(indicator.update(1)).toBeNaN();
        expect(indicator.update(1)).toBe(0);

        const replay = new RsiHann();
        const first = testInput.map(sample => replay.update(sample));
        replay.reset();
        for (const [i, sample] of testInput.entries()) compare(replay.update(sample), first[i], i);
    });

    it('preserves warmup and primed state when rejecting an update', () => {
        const warmup = new RsiHann({ length: 2 });
        expect(warmup.update(-1e308)).toBeNaN();
        for (const sample of [NaN, Infinity, -Infinity, 1e308]) {
            expect(() => warmup.update(sample)).toThrowError();
        }
        expect(warmup.update(-1e308)).toBeNaN();
        expect(warmup.update(-1e308)).toBe(0);

        const primed = new RsiHann({ length: 1 });
        primed.update(0);
        expect(primed.update(1)).toBe(1);
        expect(() => primed.update(1e308)).toThrowError();
        expect(primed.isPrimed()).toBeTrue();
        expect(primed.value).toBe(1);
        expect(primed.update(1)).toBe(1);
    });

    it('matches the reference when fed bars', () => {
        const indicator = new RsiHann();
        for (const [i, close] of testInput.entries()) {
            const time = new Date(i * 1000);
            const [output] = indicator.updateBar(new Bar({ time, open: testOpen[i], high: testHigh[i], low: testLow[i], close })) as Scalar[];
            expect(output.time).toBe(time);
            compare(output.value, expectedL14[i], i);
        }
    });

    it('routes scalar and configured entity inputs with their timestamps', () => {
        const indicator = new RsiHann({ length: 1, barComponent: BarComponent.Open,
            quoteComponent: QuoteComponent.Bid, tradeComponent: TradeComponent.Volume });
        const time = new Date(1000);
        for (const update of [
            (sample: number, alternate: number) => indicator.updateBar(new Bar({ time, open: sample, close: alternate })),
            (sample: number, alternate: number) => indicator.updateQuote(new Quote({ time, bidPrice: sample, askPrice: alternate })),
            (sample: number, alternate: number) => indicator.updateTrade(new Trade({ time, price: alternate, volume: sample })),
            (sample: number) => indicator.updateScalar(new Scalar({ time, value: sample })),
        ]) {
            indicator.reset();
            expect((update(1, 9)[0] as Scalar).value).toBeNaN();
            const [output] = update(2, 5) as Scalar[];
            expect(output.time).toBe(time);
            expect(output.value).toBe(1);
        }
    });

    it('describes a scalar output with the configured mnemonic', () => {
        const bar = BarComponent.Open;
        const quote = QuoteComponent.Bid;
        const trade = TradeComponent.Volume;
        const mnemonics: [RsiHannParams, string][] = [
            [{}, ''], [{ barComponent: bar }, ', o'], [{ quoteComponent: quote }, ', b'], [{ tradeComponent: trade }, ', v'],
            [{ barComponent: bar, quoteComponent: quote }, ', o, b'],
            [{ barComponent: bar, tradeComponent: trade }, ', o, v'],
            [{ quoteComponent: quote, tradeComponent: trade }, ', b, v'],
        ];
        expect(rsiHannMnemonic(defaultParams())).toBe('rsih(14)');
        for (const [params, suffix] of mnemonics) {
            const metadata = new RsiHann(params).metadata();
            expect(metadata.identifier).toBe(IndicatorIdentifier.RsiHann);
            expect(metadata.mnemonic).toBe(`rsih(14${suffix})`);
            expect(metadata.description).toContain('RSIH');
            expect(metadata.outputs.length).toBe(1);
            expect(metadata.outputs[0]).toEqual(jasmine.objectContaining({
                mnemonic: metadata.mnemonic, shape: Shape.Scalar, kind: RsiHannOutput.VALUE,
            }));
        }
    });

    it('applies factory defaults and validates overrides', () => {
        const id = IndicatorIdentifier.RsiHann;
        expect(createIndicator(id, {}).metadata().mnemonic).toBe('rsih(14)');
        expect(createIndicator(id, { length: 1, barComponent: BarComponent.Open }).metadata().mnemonic).toBe('rsih(1, o)');
        for (const length of [0, -1, 1.5, true, null, '14']) {
            expect(() => createIndicator(id, { length })).toThrowError();
        }
    });
});
