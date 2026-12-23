import { Bar } from '../../../entities/bar.js';
import { BarComponent } from '../../../entities/bar-component.js';
import { Quote } from '../../../entities/quote.js';
import { QuoteComponent } from '../../../entities/quote-component.js';
import { Scalar } from '../../../entities/scalar.js';
import { Trade } from '../../../entities/trade.js';
import { TradeComponent } from '../../../entities/trade-component.js';
import { descriptorOf } from '../../core/descriptors.js';
import { IndicatorIdentifier } from '../../core/indicator-identifier.js';
import { Shape } from '../../core/outputs/shape/shape.js';
import { Pane } from '../../core/pane.js';
import { Role } from '../../core/role.js';
import { createIndicator } from '../../factory/factory.js';
import {
    ContinuationIndex, ContinuationIndexOutput, ContinuationIndexParams, continuationIndexMnemonic,
} from './continuation-index.js';
import * as data from './testdata.js';

const REFERENCE_CASES: readonly [number, number, number, readonly number[]][] = [
    [0.8, 8, 40, data.expectedG0_8_O8_L40],
    [0.8, 8, 20, data.expectedG0_8_O8_L20],
    [0.8, 8, 60, data.expectedG0_8_O8_L60],
    [0.8, 8, 21, data.expectedG0_8_O8_L21],
    [0.8, 8, 2, data.expectedG0_8_O8_L2],
    [0.8, 8, 252, data.expectedG0_8_O8_L252],
    [0, 8, 40, data.expectedG0_O8_L40],
    [0.4, 8, 40, data.expectedG0_4_O8_L40],
    [0.95, 8, 40, data.expectedG0_95_O8_L40],
    [0.999, 8, 40, data.expectedG0_999_O8_L40],
    [0.8, 1, 40, data.expectedG0_8_O1_L40],
    [0.8, 2, 40, data.expectedG0_8_O2_L40],
    [0.8, 4, 40, data.expectedG0_8_O4_L40],
    [0.8, 10, 40, data.expectedG0_8_O10_L40],
    [0, 1, 40, data.expectedG0_O1_L40],
    [0.4, 4, 20, data.expectedG0_4_O4_L20],
];

function expectValue(actual: number, expected: number, index: number): void {
    if (Number.isNaN(expected)) {
        expect(actual).withContext(`bar ${index}`).toBeNaN();
    } else {
        expect(Math.abs(actual - expected)).withContext(`bar ${index}: got ${actual}, want ${expected}`)
            .toBeLessThanOrEqual(Math.max(1e-13, 5e-13 * Math.abs(expected)));
    }
}

describe('ContinuationIndex', () => {
    for (const [gamma, order, length, expected] of REFERENCE_CASES) {
        it(`matches the fixture for ${gamma}, ${order}, ${length}`, () => {
            const indicator = new ContinuationIndex({ gamma, order, length });
            expect(indicator.isPrimed()).toBeFalse();
            expect(indicator.value).toBeNaN();
            expect(indicator.warmupBars).toBe(length - 1);
            expect(expected.length).toBe(data.testInput.length);
            data.testInput.forEach((sample, i) => {
                const primed = i >= length - 1;
                const actual = indicator.update(sample);
                expect(indicator.isPrimed()).withContext(`bar ${i}`).toBe(primed);
                expect(Number.isNaN(expected[i])).withContext(`bar ${i}`).toBe(!primed);
                expectValue(actual, expected[i], i);
                expectValue(indicator.value, actual, i);
            });
        });
    }

    it('skips NaN, rejects infinities, and replays after reset', () => {
        const indicator = new ContinuationIndex();
        for (let replay = 0; replay < 2; replay++) {
            data.testInput.forEach((sample, i) => {
                const before = indicator.value;
                const primed = indicator.isPrimed();
                expect(indicator.update(NaN)).toBeNaN();
                expect(() => indicator.update(Infinity)).toThrowError();
                expect(() => indicator.update(-Infinity)).toThrowError();
                expectValue(indicator.value, before, i);
                expect(indicator.isPrimed()).toBe(primed);
                expectValue(indicator.update(sample), data.expectedG0_8_O8_L40[i], i);
            });
            indicator.reset();
            expect(indicator.isPrimed()).toBeFalse();
            expect(indicator.value).toBeNaN();
        }
    });

    it('primes at length one and retains the reference on a zero denominator', () => {
        const indicator = new ContinuationIndex({ gamma: 0, order: 2, length: 1 });
        const first = indicator.update(1);
        expect(indicator.isPrimed()).toBeTrue();
        expect(first).toBeGreaterThan(0);
        expect(indicator.update(1)).toBe(first);
    });

    it('saturates at both bounds and preserves state on arithmetic overflow', () => {
        const params = { gamma: 0, order: 2, length: 1 };
        const indicator = new ContinuationIndex(params);
        const control = new ContinuationIndex(params);
        const first = indicator.update(1e308);
        control.update(1e308);
        expect(() => indicator.update(1e308)).toThrowError();
        expect(indicator.value).toBe(first);
        expect(indicator.update(0)).toBe(control.update(0));

        for (const expected of [1, -1]) {
            const saturation = new ContinuationIndex({ length: 252 });
            for (let i = 0; i < 251; i++) {
                expect(saturation.update(0)).toBeNaN();
            }
            expect(saturation.update(expected * 100)).toBe(expected);
        }
    });

    it('routes the selected entity components and preserves timestamps', () => {
        const barOpen = new ContinuationIndex({ barComponent: BarComponent.Open });
        const scalar = new ContinuationIndex();
        const quoteMid = new ContinuationIndex();
        const tradePrice = new ContinuationIndex();
        const barClose = new ContinuationIndex();
        data.testOpen.forEach((sample, i) => {
            const time = new Date(i * 1000);
            const bar = new Bar({ time, open: sample, high: data.testHigh[i], low: data.testLow[i], close: data.testInput[i] });
            const [scalarOut] = scalar.updateScalar(new Scalar({ time, value: sample })) as Scalar[];
            expect(scalarOut.time).toBe(time);
            for (const output of [
                barOpen.updateBar(bar),
                quoteMid.updateQuote(new Quote({ time, bidPrice: sample - 1, askPrice: sample + 1 })),
                tradePrice.updateTrade(new Trade({ time, price: sample })),
            ]) {
                expect(output.length).toBe(1);
                const value = output[0] as Scalar;
                expect(value.time).toBe(time);
                expectValue(value.value, scalarOut.value, i);
            }
            expectValue((barClose.updateBar(bar)[0] as Scalar).value, data.expectedG0_8_O8_L40[i], i);
        });
    });

    it('publishes scalar metadata and uses the component suffixes in the mnemonic', () => {
        const barComponent = BarComponent.Open;
        const quoteComponent = QuoteComponent.Bid;
        const tradeComponent = TradeComponent.Volume;
        const cases: [ContinuationIndexParams, string][] = [
            [{}, ''],
            [{ barComponent }, ', o'],
            [{ quoteComponent }, ', b'],
            [{ tradeComponent }, ', v'],
            [{ barComponent, quoteComponent }, ', o, b'],
            [{ barComponent, tradeComponent }, ', o, v'],
            [{ quoteComponent, tradeComponent }, ', b, v'],
        ];
        const identifier = IndicatorIdentifier.ContinuationIndex;
        for (const [params, suffix] of cases) {
            const mnemonic = `coni(0.8, 8, 40${suffix})`;
            expect(continuationIndexMnemonic(params)).toBe(mnemonic);
            const metadata = new ContinuationIndex(params).metadata();
            expect(metadata.identifier).toBe(identifier);
            expect(metadata.mnemonic).toBe(mnemonic);
            expect(metadata.description).toBe(`Continuation Index (CONI) ${mnemonic}`);
            expect(metadata.outputs.length).toBe(1);
            expect(metadata.outputs[0]).toEqual({
                kind: ContinuationIndexOutput.VALUE, shape: Shape.Scalar, mnemonic, description: metadata.description,
            });
        }
        const descriptor = descriptorOf(identifier)!;
        expect(descriptor.outputs[0].role).toBe(Role.BoundedOscillator);
        expect(descriptor.outputs[0].pane).toBe(Pane.Own);
    });

    it('creates defaults and overrides through the factory and validates parameter domains', () => {
        const identifier = IndicatorIdentifier.ContinuationIndex;
        expect(createIndicator(identifier).metadata().mnemonic).toBe('coni(0.8, 8, 40)');
        const override = createIndicator(identifier, { gamma: 0, length: 1, barComponent: BarComponent.Open });
        expect(override.metadata().mnemonic).toBe('coni(0, 8, 1, o)');
        for (const invalid of [
            { gamma: -0.1 }, { gamma: 1 }, { gamma: NaN }, { gamma: Infinity }, { gamma: false }, { gamma: null },
            { order: 0 }, { order: 11 }, { order: 1.5 }, { order: true },
            { length: 0 }, { length: -1 }, { length: 1.5 }, { length: true }, { barComponent: 99 },
        ]) {
            expect(() => createIndicator(identifier, invalid)).toThrowError();
        }
    });
});
