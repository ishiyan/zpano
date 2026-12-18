import { Bar } from '../../../entities/bar.js';
import { BarComponent } from '../../../entities/bar-component.js';
import { Quote } from '../../../entities/quote.js';
import { QuoteComponent } from '../../../entities/quote-component.js';
import { Scalar } from '../../../entities/scalar.js';
import { Trade } from '../../../entities/trade.js';
import { TradeComponent } from '../../../entities/trade-component.js';
import { descriptorOf } from '../../core/descriptors.js';
import { IndicatorIdentifier } from '../../core/indicator-identifier.js';
import { IndicatorOutput } from '../../core/indicator-output.js';
import { Shape } from '../../core/outputs/shape/shape.js';
import { Pane } from '../../core/pane.js';
import { Role } from '../../core/role.js';
import { createIndicator } from '../../factory/factory.js';
import {
    EvenBetterSinewave, EvenBetterSinewaveOutput, EvenBetterSinewaveParams, evenBetterSinewaveMnemonic,
} from './even-better-sinewave.js';
import * as data from './testdata.js';

const REFERENCE_CASES: readonly [number, number, readonly number[]][] = [
    [40, 10, data.expectedD40_LP10_VALUE],
    [20, 10, data.expectedD20_LP10_VALUE],
    [5, 10, data.expectedD5_LP10_VALUE],
    [10, 10, data.expectedD10_LP10_VALUE],
    [60, 10, data.expectedD60_LP10_VALUE],
    [80, 10, data.expectedD80_LP10_VALUE],
    [40.5, 10, data.expectedD40_5_LP10_VALUE],
    [40, 10.5, data.expectedD40_LP10_5_VALUE],
    [40, 6, data.expectedD40_LP6_VALUE],
    [40, 20, data.expectedD40_LP20_VALUE],
    [252, 10, data.expectedD252_LP10_VALUE],
    [500, 10, data.expectedD500_LP10_VALUE],
];

function expectValue(actual: number, expected: number, index: number): void {
    if (Number.isNaN(expected)) {
        expect(actual).withContext(`bar ${index}`).toBeNaN();
    } else {
        expect(Math.abs(actual - expected)).withContext(`bar ${index}: got ${actual}, want ${expected}`)
            .toBeLessThanOrEqual(1e-13);
    }
}

describe('EvenBetterSinewave', () => {
    for (const [duration, smoothingPeriod, expected] of REFERENCE_CASES) {
        it(`matches the fixture for ${duration}, ${smoothingPeriod}`, () => {
            const indicator = new EvenBetterSinewave({ duration, smoothingPeriod });
            expect(indicator.isPrimed()).toBeFalse();
            expect(indicator.value).toBeNaN();
            expect(expected.length).toBe(data.testInput.length);
            data.testInput.forEach((sample, i) => {
                expect(Number.isNaN(expected[i])).withContext(`bar ${i}`).toBe(i < 4);
                expectValue(indicator.update(sample), expected[i], i);
                expect(indicator.isPrimed()).withContext(`bar ${i}`).toBe(i >= 4);
                expectValue(indicator.value, expected[i], i);
            });
        });
    }

    it('skips NaN, rejects invalid samples without advancing, and replays after reset', () => {
        const indicator = new EvenBetterSinewave();
        for (let replay = 0; replay < 2; replay++) {
            expect(indicator.isPrimed()).toBeFalse();
            expect(indicator.value).toBeNaN();
            data.testInput.forEach((sample, i) => {
                const previous = indicator.value;
                const primed = indicator.isPrimed();
                expect(indicator.update(Number.NaN)).toBeNaN();
                for (const invalid of [Infinity, -Infinity, 1e308]) {
                    expect(() => indicator.update(invalid)).toThrowError();
                }
                expectValue(indicator.value, previous, i);
                expect(indicator.isPrimed()).toBe(primed);
                expectValue(indicator.update(sample), data.expectedD40_LP10_VALUE[i], i);
            });
            indicator.reset();
        }
    });

    it('retains the normalized waveform when power is zero', () => {
        const zero = new EvenBetterSinewave();
        for (let i = 0; i < 4; i++) {
            expect(zero.update(0)).toBeNaN();
        }
        expect(zero.update(0)).toBe(0);

        // After the impulse decays, its squared amplitudes underflow to zero.
        const tiny = new EvenBetterSinewave({ duration: 5, smoothingPeriod: 2 });
        tiny.update(1e-159);
        for (let i = 0; i < 6; i++) {
            tiny.update(0);
        }
        const previous = tiny.value;
        expect(Number.isFinite(previous)).toBeTrue();
        expect(previous).not.toBe(0);
        expect(tiny.update(0)).toBe(previous);
    });

    it('rejects invalid periods', () => {
        for (const value of [Number.NaN, Infinity, -Infinity, 1e300]) {
            expect(() => new EvenBetterSinewave({ duration: value })).toThrowError();
            expect(() => new EvenBetterSinewave({ smoothingPeriod: value })).toThrowError();
        }
        expect(() => new EvenBetterSinewave({ duration: 4.9 })).toThrowError();
        expect(() => new EvenBetterSinewave({ smoothingPeriod: 1.9 })).toThrowError();
    });

    it('routes the selected entity components and preserves timestamps', () => {
        const scalar = new EvenBetterSinewave();
        const barClose = new EvenBetterSinewave();
        const barOpen = new EvenBetterSinewave({ barComponent: BarComponent.Open });
        const quoteMid = new EvenBetterSinewave();
        const quoteBid = new EvenBetterSinewave({ quoteComponent: QuoteComponent.Bid });
        const tradePrice = new EvenBetterSinewave();
        const tradeVolume = new EvenBetterSinewave({ tradeComponent: TradeComponent.Volume });
        const openControl = new EvenBetterSinewave();
        data.testInput.forEach((sample, i) => {
            const time = new Date(i * 1000);
            const bar = new Bar({ time, open: data.testOpen[i], high: data.testHigh[i], low: data.testLow[i], close: sample });
            const check = (output: IndicatorOutput, expected: number): void => {
                expect(output.length).toBe(1);
                expect(output[0]).toBeInstanceOf(Scalar);
                const value = output[0] as Scalar;
                expect(value.time).toBe(time);
                expectValue(value.value, expected, i);
            };
            const expected = data.expectedD40_LP10_VALUE[i];
            check(scalar.updateScalar(new Scalar({ time, value: sample })), expected);
            check(barClose.updateBar(bar), expected);
            check(quoteMid.updateQuote(new Quote({ time, bidPrice: sample - 1, askPrice: sample + 1 })), expected);
            check(quoteBid.updateQuote(new Quote({ time, bidPrice: sample, askPrice: sample + 2 })), expected);
            check(tradePrice.updateTrade(new Trade({ time, price: sample, volume: 10 })), expected);
            check(tradeVolume.updateTrade(new Trade({ time, price: 10, volume: sample })), expected);
            check(barOpen.updateBar(bar), openControl.update(data.testOpen[i]));
        });
    });

    it('publishes scalar metadata and uses component suffixes in the mnemonic', () => {
        const barComponent = BarComponent.Open;
        const quoteComponent = QuoteComponent.Bid;
        const tradeComponent = TradeComponent.Volume;
        const cases: [EvenBetterSinewaveParams, string][] = [
            [{}, ''],
            [{ barComponent: BarComponent.Close, quoteComponent: QuoteComponent.Mid, tradeComponent: TradeComponent.Price }, ''],
            [{ barComponent }, ', o'],
            [{ quoteComponent }, ', b'],
            [{ tradeComponent }, ', v'],
            [{ barComponent, quoteComponent }, ', o, b'],
            [{ barComponent, tradeComponent }, ', o, v'],
            [{ quoteComponent, tradeComponent }, ', b, v'],
        ];
        const identifier = IndicatorIdentifier.EvenBetterSinewave;
        for (const [params, suffix] of cases) {
            const mnemonic = `ebs(40, 10${suffix})`;
            expect(evenBetterSinewaveMnemonic(params)).toBe(mnemonic);
            const metadata = new EvenBetterSinewave(params).metadata();
            expect(metadata.identifier).toBe(identifier);
            expect(metadata.mnemonic).toBe(mnemonic);
            expect(metadata.description).toBe(`Even Better Sinewave (EBS) ${mnemonic}`);
            expect(metadata.outputs.length).toBe(1);
            expect(metadata.outputs[0].kind).toBe(EvenBetterSinewaveOutput.VALUE);
            expect(metadata.outputs[0].shape).toBe(Shape.Scalar);
            expect(metadata.outputs[0].mnemonic).toBe(mnemonic);
        }
        const descriptor = descriptorOf(identifier);
        expect(descriptor?.outputs[0].role).toBe(Role.BoundedOscillator);
        expect(descriptor?.outputs[0].pane).toBe(Pane.Own);
    });

    it('loads defaults and fractional periods through the factory', () => {
        const identifier = IndicatorIdentifier.EvenBetterSinewave;
        expect(createIndicator(identifier).metadata().mnemonic).toBe('ebs(40, 10)');
        expect(createIndicator(identifier, { duration: 40.5, smoothingPeriod: 10.5, barComponent: BarComponent.Open })
            .metadata().mnemonic).toBe('ebs(40.5, 10.5, o)');
        expect(createIndicator(identifier, { smoothingPeriod: 10.5 }).metadata().mnemonic).toBe('ebs(40, 10.5)');
        expect(() => createIndicator(identifier, { smoothingPeriod: false })).toThrowError();
        expect(() => createIndicator(identifier, { duration: null })).toThrowError();
    });
});
