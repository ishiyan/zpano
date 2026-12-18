import { Bar } from '../../../entities/bar.js';
import { BarComponent } from '../../../entities/bar-component.js';
import { Quote } from '../../../entities/quote.js';
import { QuoteComponent } from '../../../entities/quote-component.js';
import { Scalar } from '../../../entities/scalar.js';
import { Trade } from '../../../entities/trade.js';
import { TradeComponent } from '../../../entities/trade-component.js';
import { descriptorOf } from '../../core/descriptors.js';
import { IndicatorIdentifier } from '../../core/indicator-identifier.js';
import { Pane } from '../../core/pane.js';
import { Role } from '../../core/role.js';
import { Shape } from '../../core/outputs/shape/shape.js';
import { createIndicator } from '../../factory/factory.js';
import {
    HilbertTransformerIndicator, HilbertTransformerIndicatorOutput, HilbertTransformerIndicatorResult,
    hilbertTransformerIndicatorMnemonic,
} from './hilbert-transformer-indicator.js';
import * as data from './testdata.js';

const referenceCases: [number, number, number, boolean, number[], number[]][] = [
    [48, 20, 10, true, data.expectedHP48_LP20_QP10_SI1_REAL, data.expectedHP48_LP20_QP10_SI1_IMAGINARY],
    [48, 20, 10, false, data.expectedHP48_LP20_QP10_SI0_REAL, data.expectedHP48_LP20_QP10_SI0_IMAGINARY],
    [48, 10, 10, true, data.expectedHP48_LP10_QP10_SI1_REAL, data.expectedHP48_LP10_QP10_SI1_IMAGINARY],
    [48, 40, 10, true, data.expectedHP48_LP40_QP10_SI1_REAL, data.expectedHP48_LP40_QP10_SI1_IMAGINARY],
    [48, 20.5, 10, true, data.expectedHP48_LP20_5_QP10_SI1_REAL, data.expectedHP48_LP20_5_QP10_SI1_IMAGINARY],
    [48, 20, 10.5, true, data.expectedHP48_LP20_QP10_5_SI1_REAL, data.expectedHP48_LP20_QP10_5_SI1_IMAGINARY],
    [48, 20, 2, true, data.expectedHP48_LP20_QP2_SI1_REAL, data.expectedHP48_LP20_QP2_SI1_IMAGINARY],
    [48, 20, 20, true, data.expectedHP48_LP20_QP20_SI1_REAL, data.expectedHP48_LP20_QP20_SI1_IMAGINARY],
    [24, 6, 6, true, data.expectedHP24_LP6_QP6_SI1_REAL, data.expectedHP24_LP6_QP6_SI1_IMAGINARY],
    [80, 20, 10, true, data.expectedHP80_LP20_QP10_SI1_REAL, data.expectedHP80_LP20_QP10_SI1_IMAGINARY],
    [48, 2, 10, false, data.expectedHP48_LP2_QP10_SI0_REAL, data.expectedHP48_LP2_QP10_SI0_IMAGINARY],
    [48, 252, 10, true, data.expectedHP48_LP252_QP10_SI1_REAL, data.expectedHP48_LP252_QP10_SI1_IMAGINARY],
];

function expectValue(actual: number, expected: number, context = ''): void {
    if (Number.isNaN(expected)) {
        expect(actual).withContext(context).toBeNaN();
    } else {
        expect(Math.abs(actual - expected)).withContext(context).toBeLessThanOrEqual(1e-13);
    }
}

function expectPair(actual: HilbertTransformerIndicatorResult, real: number, imaginary: number, context = ''): void {
    expectValue(actual.real, real, `${context} real`);
    expectValue(actual.imaginary, imaginary, `${context} imaginary`);
}

describe('HilbertTransformerIndicator', () => {
    for (const [highpassPeriod, smoothingPeriod, quadraturePeriod, smoothImaginary, real, imaginary] of referenceCases) {
        const params = { highpassPeriod, smoothingPeriod, quadraturePeriod, smoothImaginary };
        it(`matches both fixture series for ${hilbertTransformerIndicatorMnemonic(params)}`, () => {
            const subject = new HilbertTransformerIndicator(params);
            const warmup = smoothImaginary ? 4 : 3;
            expect(subject.warmupBars).toBe(warmup);
            expect(data.testInput.length).toBe(252);
            expect(real.length).toBe(252);
            expect(imaginary.length).toBe(252);
            data.testInput.forEach((sample, i) => {
                expect(Number.isNaN(real[i])).toBe(i < warmup);
                expect(Number.isNaN(imaginary[i])).toBe(i < warmup);
                expectPair(subject.update(sample), real[i], imaginary[i], `bar ${i}`);
                expectPair(subject, real[i], imaginary[i]);
                expect(subject.isPrimed()).toBe(i >= warmup);
                expect(subject.samplesSeen).toBe(i + 1);
            });
        });
    }

    it('rejects observations atomically and replays from zero after reset', () => {
        const subject = new HilbertTransformerIndicator();
        const control = new HilbertTransformerIndicator();
        for (let i = 0; i < 2; i++) {
            expect(subject.state).toEqual(control.state);
            expect(subject.samplesSeen).toBe(0);
            expect(subject.isPrimed()).toBeFalse();
            expectPair(subject.output, Number.NaN, Number.NaN);
            expectPair(subject.update(Number.NaN), Number.NaN, Number.NaN);
            for (const sample of [...data.testInput.slice(0, 10), 7e307]) {
                const expected = control.update(sample);
                expectPair(subject.update(sample), expected.real, expected.imaginary);
            }
            const { output, samplesSeen, state } = subject;
            expectPair(subject.update(Number.NaN), Number.NaN, Number.NaN);
            for (const sample of [Infinity, -Infinity, -7e307, true, 'invalid']) {
                expect(() => subject.update(sample as number)).toThrowError();
                expect(subject.output).toEqual(output);
                expect(subject.samplesSeen).toEqual(samplesSeen);
                expect(subject.state).toEqual(state);
            }
            expect(subject.update(0)).toEqual(control.update(0));
            subject.reset();
            control.reset();
        }
    });

    it('defines both outputs for a zero stream', () => {
        for (const smoothImaginary of [true, false]) {
            const subject = new HilbertTransformerIndicator({ smoothImaginary });
            for (let i = 0; i < subject.warmupBars; i++) {
                expectPair(subject.update(0), Number.NaN, Number.NaN);
            }
            expectPair(subject.update(0), 0, 0);
        }
    });

    it('rejects invalid or unresolved periods and invalid modes', () => {
        for (const [name, minimum] of [['highpassPeriod', 5], ['smoothingPeriod', 2], ['quadraturePeriod', 2]] as const) {
            for (const value of [minimum - 0.1, Number.NaN, Infinity, 1e300, true]) {
                expect(() => new HilbertTransformerIndicator({ [name]: value })).toThrowError();
            }
        }
        expect(() => new HilbertTransformerIndicator({ smoothImaginary: 1 as unknown as boolean })).toThrowError();
        expect(() => new HilbertTransformerIndicator({ quadraturePeriod: 1, smoothImaginary: false })).toThrowError();
    });

    it('routes default and custom entity components and timestamps both outputs', () => {
        const time = new Date('2020-01-02T00:00:00Z');
        const [, , , , real, imaginary] = referenceCases[0];
        for (const custom of [false, true]) {
            const params = custom ? {
                barComponent: BarComponent.High, quoteComponent: QuoteComponent.Bid, tradeComponent: TradeComponent.Volume,
            } : {};
            const scalar = new HilbertTransformerIndicator(params);
            const bar = new HilbertTransformerIndicator(params);
            const quote = new HilbertTransformerIndicator(params);
            const trade = new HilbertTransformerIndicator(params);
            data.testInput.slice(0, 10).forEach((sample, i) => {
                const outputs = [
                    scalar.updateScalar(new Scalar({ time, value: sample })),
                    bar.updateBar(new Bar({
                        time, open: data.testOpen[i], high: custom ? sample : data.testHigh[i],
                        low: data.testLow[i], close: custom ? sample - 1 : sample,
                    })),
                    quote.updateQuote(new Quote({ time, bidPrice: custom ? sample : sample - 1, askPrice: custom ? sample + 2 : sample + 1 })),
                    trade.updateTrade(new Trade({ time, price: custom ? sample + 1 : sample, volume: custom ? sample : sample + 1 })),
                ];
                for (const output of outputs) {
                    expect(output.length).toBe(2);
                    const realOutput = output[0] as Scalar;
                    const imaginaryOutput = output[1] as Scalar;
                    expect(realOutput).toBeInstanceOf(Scalar);
                    expect(imaginaryOutput).toBeInstanceOf(Scalar);
                    expect(realOutput.time).toBe(time);
                    expect(imaginaryOutput.time).toBe(time);
                    expectValue(realOutput.value, real[i]);
                    expectValue(imaginaryOutput.value, imaginary[i]);
                }
                for (const subject of [scalar, bar, quote, trade]) {
                    expect(subject.samplesSeen).toBe(i + 1);
                }
            });
        }
    });

    it('uses the component suffix on both metadata outputs and supports factory overrides', () => {
        for (let mask = 0; mask < 8; mask++) {
            const labels = [', h', ', b', ', v'].filter((_, i) => mask & (1 << i));
            const argumentsText = `(48, 20, 10, true${labels.join('')})`;
            const subject = new HilbertTransformerIndicator({
                barComponent: mask & 1 ? BarComponent.High : undefined,
                quoteComponent: mask & 2 ? QuoteComponent.Bid : undefined,
                tradeComponent: mask & 4 ? TradeComponent.Volume : undefined,
            });
            const metadata = subject.metadata();
            expect(metadata.identifier).toBe(IndicatorIdentifier.HilbertTransformerIndicator);
            expect(metadata.mnemonic).toBe(`hti${argumentsText}`);
            expect(metadata.description).toContain('(HTI)');
            expect(metadata.outputs.map(output => output.kind)).toEqual([
                HilbertTransformerIndicatorOutput.REAL, HilbertTransformerIndicatorOutput.IMAGINARY,
            ]);
            expect(metadata.outputs.map(output => output.shape)).toEqual([Shape.Scalar, Shape.Scalar]);
            expect(metadata.outputs.map(output => output.mnemonic)).toEqual([
                `hti-real${argumentsText}`, `hti-imaginary${argumentsText}`,
            ]);
        }

        const identifier = IndicatorIdentifier.HilbertTransformerIndicator;
        const descriptor = descriptorOf(identifier)!;
        expect(descriptor.outputs.map(output => output.role)).toEqual([Role.BoundedOscillator, Role.Oscillator]);
        expect(descriptor.outputs.map(output => output.pane)).toEqual([Pane.Own, Pane.Own]);
        expect(createIndicator(identifier).metadata().mnemonic).toBe('hti(48, 20, 10, true)');
        const raw = createIndicator(identifier, { smoothingPeriod: 20.5, smoothImaginary: false, barComponent: BarComponent.High });
        expect(raw.metadata().mnemonic).toBe('hti(48, 20.5, 10, false, h)');
        expect((raw as HilbertTransformerIndicator).warmupBars).toBe(3);
        for (const params of [{ smoothImaginary: 0 }, { smoothImaginary: 'false' }, { highpassPeriod: null }, { extra: 5 }]) {
            expect(() => createIndicator(identifier, params)).toThrowError();
        }
    });
});
