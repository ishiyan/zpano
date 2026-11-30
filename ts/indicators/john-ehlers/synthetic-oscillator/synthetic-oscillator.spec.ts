import {} from 'jasmine';

import { Bar } from '../../../entities/bar';
import { BarComponent, DefaultBarComponent } from '../../../entities/bar-component';
import { Quote } from '../../../entities/quote';
import { DefaultQuoteComponent, QuoteComponent } from '../../../entities/quote-component';
import { Scalar } from '../../../entities/scalar';
import { Trade } from '../../../entities/trade';
import { DefaultTradeComponent, TradeComponent } from '../../../entities/trade-component';
import { Adaptivity } from '../../core/adaptivity';
import { descriptorOf } from '../../core/descriptors';
import { IndicatorIdentifier } from '../../core/indicator-identifier';
import { InputRequirement } from '../../core/input-requirement';
import { Shape } from '../../core/outputs/shape/shape';
import { Pane } from '../../core/pane';
import { Role } from '../../core/role';
import { VolumeUsage } from '../../core/volume-usage';
import { createIndicator } from '../../factory/factory';
import * as testdata from './testdata';
import {
    SyntheticOscillator,
    SyntheticOscillatorOutput,
    SyntheticOscillatorParams,
    SyntheticOscillatorState,
    defaultParams,
    formatNumber,
    syntheticOscillatorMnemonic,
} from './synthetic-oscillator';

const FIXTURE_TOLERANCE = 5e-13;
const EXACT_TOLERANCE = 1e-13;

interface ReferenceCase {
    readonly name: string;
    readonly params: SyntheticOscillatorParams;
    readonly expected: readonly number[];
}

const REFERENCE_CASES: readonly ReferenceCase[] = [
    { name: 'LB15_UB25_L4', params: { lowerBound: 15, upperBound: 25, length: 4 }, expected: testdata.expectedLB15_UB25_L4 },
    { name: 'LB15_UB25_L8', params: { lowerBound: 15, upperBound: 25, length: 8 }, expected: testdata.expectedLB15_UB25_L8 },
    { name: 'LB17_UB23_L8', params: { lowerBound: 17, upperBound: 23, length: 8 }, expected: testdata.expectedLB17_UB23_L8 },
    { name: 'LB1_UB2_L4', params: { lowerBound: 1, upperBound: 2, length: 4 }, expected: testdata.expectedLB1_UB2_L4 },
    { name: 'LB8_UB16_L4', params: { lowerBound: 8, upperBound: 16, length: 4 }, expected: testdata.expectedLB8_UB16_L4 },
    { name: 'LB10_UB20_L4', params: { lowerBound: 10, upperBound: 20, length: 4 }, expected: testdata.expectedLB10_UB20_L4 },
    { name: 'LB12_UB24_L4', params: { lowerBound: 12, upperBound: 24, length: 4 }, expected: testdata.expectedLB12_UB24_L4 },
    { name: 'LB20_UB20_L4', params: { lowerBound: 20, upperBound: 20, length: 4 }, expected: testdata.expectedLB20_UB20_L4 },
    { name: 'LB20_UB40_L4', params: { lowerBound: 20, upperBound: 40, length: 4 }, expected: testdata.expectedLB20_UB40_L4 },
    { name: 'LB30_UB60_L4', params: { lowerBound: 30, upperBound: 60, length: 4 }, expected: testdata.expectedLB30_UB60_L4 },
    { name: 'LB60_UB120_L4', params: { lowerBound: 60, upperBound: 120, length: 4 }, expected: testdata.expectedLB60_UB120_L4 },
    { name: 'LB100_UB200_L4', params: { lowerBound: 100, upperBound: 200, length: 4 }, expected: testdata.expectedLB100_UB200_L4 },
    { name: 'LB126_UB252_L4', params: { lowerBound: 126, upperBound: 252, length: 4 }, expected: testdata.expectedLB126_UB252_L4 },
    { name: 'LB15_5_UB25_5_L4', params: { lowerBound: 15.5, upperBound: 25.5, length: 4 }, expected: testdata.expectedLB15_5_UB25_5_L4 },
    { name: 'LB15_UB25_L1', params: { lowerBound: 15, upperBound: 25, length: 1 }, expected: testdata.expectedLB15_UB25_L1 },
    { name: 'LB15_UB25_L12', params: { lowerBound: 15, upperBound: 25, length: 12 }, expected: testdata.expectedLB15_UB25_L12 },
];

function expectCloseOrNaN(
    actual: number,
    expected: number,
    tolerance: number,
    label: string,
): void {
    if (Number.isNaN(expected)) {
        expect(Number.isNaN(actual)).withContext(label).toBeTrue();
        return;
    }
    expect(Number.isNaN(actual)).withContext(label).toBeFalse();
    expect(Math.abs(actual - expected)).withContext(label).toBeLessThanOrEqual(tolerance);
}

function sameFloatOrNaN(first: number, second: number): boolean {
    if (Number.isNaN(first) && Number.isNaN(second)) {
        return true;
    }
    return Object.is(first, second);
}

function sameState(first: SyntheticOscillatorState, second: SyntheticOscillatorState): boolean {
    return (
        sameFloatOrNaN(first.hann, second.hann) &&
        sameFloatOrNaN(first.highpass, second.highpass) &&
        sameFloatOrNaN(first.lowpass, second.lowpass) &&
        sameFloatOrNaN(first.real, second.real) &&
        sameFloatOrNaN(first.roc, second.roc) &&
        sameFloatOrNaN(first.imag, second.imag) &&
        sameFloatOrNaN(first.denominator, second.denominator) &&
        sameFloatOrNaN(first.dominantCycle, second.dominantCycle) &&
        sameFloatOrNaN(first.bandpass, second.bandpass) &&
        sameFloatOrNaN(first.phaseDegrees, second.phaseDegrees) &&
        sameFloatOrNaN(first.synth, second.synth)
    );
}

describe('SyntheticOscillator', () => {
    it('matches all 16 reference cases across 252 bars', () => {
        expect(testdata.testInput.length).toBe(252);

        for (const reference of REFERENCE_CASES) {
            expect(reference.expected.length).toBe(252);
            const indicator = new SyntheticOscillator(reference.params);
            expect(indicator.warmupBars).toBe(110);
            expect(indicator.isPrimed()).toBeFalse();
            expect(Number.isNaN(indicator.value)).toBeTrue();

            for (let barIndex = 0; barIndex < testdata.testInput.length; barIndex++) {
                const actual = indicator.update(testdata.testInput[barIndex]);
                if (barIndex < 110) {
                    expect(indicator.isPrimed()).toBeFalse();
                    expect(Number.isNaN(actual)).toBeTrue();
                } else {
                    expect(indicator.isPrimed()).toBeTrue();
                    expect(actual).toBeGreaterThanOrEqual(-1.0);
                    expect(actual).toBeLessThanOrEqual(1.0);
                }
                expectCloseOrNaN(
                    actual,
                    reference.expected[barIndex],
                    FIXTURE_TOLERANCE,
                    `${reference.name}[${barIndex}]`,
                );
                expectCloseOrNaN(
                    indicator.value,
                    reference.expected[barIndex],
                    FIXTURE_TOLERANCE,
                    `${reference.name} value[${barIndex}]`,
                );
            }
            expect(indicator.samplesSeen).toBe(252);
        }
    });

    it('builds mnemonics, metadata, and descriptor properly', () => {
        expect(formatNumber(-0)).toBe('0');
        expect(syntheticOscillatorMnemonic()).toBe('syosc(15, 25, 4)');
        expect(syntheticOscillatorMnemonic(defaultParams())).toBe('syosc(15, 25, 4)');
        expect(
            syntheticOscillatorMnemonic({
                lowerBound: 15,
                upperBound: 25,
                length: 4,
                barComponent: DefaultBarComponent,
                quoteComponent: DefaultQuoteComponent,
                tradeComponent: DefaultTradeComponent,
            }),
        ).toBe('syosc(15, 25, 4)');
        expect(
            syntheticOscillatorMnemonic({ lowerBound: 15.5, upperBound: 25.5, length: 8 }),
        ).toBe('syosc(15.5, 25.5, 8)');
        expect(
            syntheticOscillatorMnemonic({
                lowerBound: 15,
                upperBound: 25,
                length: 4,
                barComponent: BarComponent.Median,
            }),
        ).toBe('syosc(15, 25, 4, hl/2)');
        expect(
            syntheticOscillatorMnemonic({
                lowerBound: 15,
                upperBound: 25,
                length: 4,
                quoteComponent: QuoteComponent.Bid,
            }),
        ).toBe('syosc(15, 25, 4, b)');
        expect(
            syntheticOscillatorMnemonic({
                lowerBound: 15,
                upperBound: 25,
                length: 4,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('syosc(15, 25, 4, v)');
        expect(
            syntheticOscillatorMnemonic({
                lowerBound: 15,
                upperBound: 25,
                length: 4,
                barComponent: BarComponent.Typical,
                quoteComponent: QuoteComponent.Ask,
            }),
        ).toBe('syosc(15, 25, 4, hlc/3, a)');
        expect(
            syntheticOscillatorMnemonic({
                lowerBound: 15,
                upperBound: 25,
                length: 4,
                barComponent: BarComponent.Open,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('syosc(15, 25, 4, o, v)');
        expect(
            syntheticOscillatorMnemonic({
                lowerBound: 15,
                upperBound: 25,
                length: 4,
                quoteComponent: QuoteComponent.Ask,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('syosc(15, 25, 4, a, v)');
        expect(
            syntheticOscillatorMnemonic({
                lowerBound: 15,
                upperBound: 25,
                length: 4,
                barComponent: BarComponent.Average,
                quoteComponent: QuoteComponent.Ask,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('syosc(15, 25, 4, ohlc/4, a, v)');

        const indicator = SyntheticOscillator.default();
        expect(indicator.lowerBound).toBe(15);
        expect(indicator.upperBound).toBe(25);
        expect(indicator.length).toBe(4);
        expectCloseOrNaN(indicator.midpoint, Math.sqrt(375.0), EXACT_TOLERANCE, 'midpoint');
        const meta = indicator.metadata();
        expect(meta.identifier).toBe(IndicatorIdentifier.SyntheticOscillator);
        expect(meta.mnemonic).toBe('syosc(15, 25, 4)');
        expect(meta.description).toBe('Synthetic Oscillator syosc(15, 25, 4)');
        expect(meta.outputs.length).toBe(1);
        expect(meta.outputs[0].kind).toBe(SyntheticOscillatorOutput.Value);
        expect(meta.outputs[0].shape).toBe(Shape.Scalar);
        expect(meta.outputs[0].mnemonic).toBe('syosc(15, 25, 4)');
        expect(meta.outputs[0].description).toBe('Synthetic Oscillator syosc(15, 25, 4)');

        const descriptor = descriptorOf(IndicatorIdentifier.SyntheticOscillator);
        expect(descriptor).toBeDefined();
        expect(descriptor!.family).toBe('John Ehlers');
        expect(descriptor!.adaptivity).toBe(Adaptivity.Adaptive);
        expect(descriptor!.inputRequirement).toBe(InputRequirement.ScalarInput);
        expect(descriptor!.volumeUsage).toBe(VolumeUsage.NoVolume);
        expect(descriptor!.outputs.length).toBe(1);
        expect(descriptor!.outputs[0].role).toBe(Role.BoundedOscillator);
        expect(descriptor!.outputs[0].pane).toBe(Pane.Own);
        expect(descriptor!.outputs[0].shape).toBe(Shape.Scalar);
    });

    it('routes Bar, Scalar, Quote, and Trade entities identically', () => {
        const barOpen = new SyntheticOscillator({
            lowerBound: 15,
            upperBound: 25,
            length: 4,
            barComponent: BarComponent.Open,
        });
        const scalarDirect = SyntheticOscillator.default();
        const quoteMid = SyntheticOscillator.default();
        const tradePrice = SyntheticOscillator.default();

        for (let barIndex = 0; barIndex < 150; barIndex++) {
            const stamp = new Date(Date.UTC(2026, 0, 1 + barIndex));
            const openPrice = testdata.testOpen[barIndex];

            const bar = new Bar();
            bar.time = stamp;
            bar.open = openPrice;
            bar.high = testdata.testHigh[barIndex];
            bar.low = testdata.testLow[barIndex];
            bar.close = testdata.testInput[barIndex];
            bar.volume = 1000;

            const scalar = new Scalar();
            scalar.time = stamp;
            scalar.value = openPrice;

            const quote = new Quote();
            quote.time = stamp;
            quote.bidPrice = openPrice - 0.25;
            quote.askPrice = openPrice + 0.25;
            quote.bidSize = 10;
            quote.askSize = 10;

            const trade = new Trade();
            trade.time = stamp;
            trade.price = openPrice;
            trade.volume = 25;

            const barOut = barOpen.updateBar(bar)[0] as Scalar;
            const scalarOut = scalarDirect.updateScalar(scalar)[0] as Scalar;
            const quoteOut = quoteMid.updateQuote(quote)[0] as Scalar;
            const tradeOut = tradePrice.updateTrade(trade)[0] as Scalar;

            expectCloseOrNaN(barOut.value, scalarOut.value, EXACT_TOLERANCE, 'bar vs scalar');
            expectCloseOrNaN(quoteOut.value, scalarOut.value, EXACT_TOLERANCE, 'quote vs scalar');
            expectCloseOrNaN(tradeOut.value, scalarOut.value, EXACT_TOLERANCE, 'trade vs scalar');
        }
    });

    it('enforces scale invariance, NaN/Inf/overflow handling, reset, and factory validation', () => {
        const baseInd = SyntheticOscillator.default();
        const scaledInd = SyntheticOscillator.default();
        for (let barIndex = 0; barIndex < testdata.testInput.length; barIndex++) {
            const price = testdata.testInput[barIndex];
            const baseOut = baseInd.update(price);
            const scaledOut = scaledInd.update(8.0 * price);
            expectCloseOrNaN(scaledOut, baseOut, 1e-11, `scale[${barIndex}]`);
        }

        const subject = SyntheticOscillator.default();
        const clean = SyntheticOscillator.default();
        for (let barIndex = 0; barIndex < 140; barIndex++) {
            if ([0, 5, 11, 50, 109, 115].includes(barIndex)) {
                const beforeState = subject.state;
                const beforeSeen = subject.samplesSeen;
                const nanOut = subject.update(Number.NaN);
                expect(Number.isNaN(nanOut)).toBeTrue();
                expect(sameState(subject.state, beforeState)).toBeTrue();
                expect(subject.samplesSeen).toBe(beforeSeen);
            }
            expectCloseOrNaN(
                subject.update(testdata.testInput[barIndex]),
                clean.update(testdata.testInput[barIndex]),
                EXACT_TOLERANCE,
                `nan skip[${barIndex}]`,
            );
        }

        const snapshot = subject.state;
        const snapshotSeen = subject.samplesSeen;
        for (const invalidSample of [
            Number.POSITIVE_INFINITY,
            Number.NEGATIVE_INFINITY,
            true,
            '100',
        ]) {
            expect(() => subject.update(invalidSample as unknown as number)).toThrow();
            expect(sameState(subject.state, snapshot)).toBeTrue();
            expect(subject.samplesSeen).toBe(snapshotSeen);
        }

        const overflowInd = SyntheticOscillator.default();
        overflowInd.update(1e308);
        overflowInd.update(-1e308);
        overflowInd.update(1e308);
        const beforeOverflow = overflowInd.state;
        expect(() => overflowInd.update(-1e308)).toThrow();
        expect(sameState(overflowInd.state, beforeOverflow)).toBeTrue();

        subject.reset();
        const fresh = SyntheticOscillator.default();
        expect(sameState(subject.state, fresh.state)).toBeTrue();
        expect(subject.isPrimed()).toBeFalse();
        expect(Number.isNaN(subject.value)).toBeTrue();
        for (let barIndex = 0; barIndex < 130; barIndex++) {
            expectCloseOrNaN(
                subject.update(testdata.testInput[barIndex]),
                fresh.update(testdata.testInput[barIndex]),
                EXACT_TOLERANCE,
                `reset[${barIndex}]`,
            );
        }

        for (const badParams of [
            { lowerBound: 0, upperBound: 25, length: 4 },
            { lowerBound: 15, upperBound: 0, length: 4 },
            { lowerBound: 25, upperBound: 15, length: 4 },
            { lowerBound: -5, upperBound: 25, length: 4 },
            { lowerBound: Number.NaN, upperBound: 25, length: 4 },
            { lowerBound: 15, upperBound: Number.POSITIVE_INFINITY, length: 4 },
            { lowerBound: 1e308, upperBound: 1e308, length: 4 },
            { lowerBound: 15, upperBound: 25, length: 0 },
            { lowerBound: 15, upperBound: 25, length: 4.5 },
        ]) {
            expect(() => new SyntheticOscillator(badParams)).toThrow();
        }
        expect(() => new SyntheticOscillator(null as unknown as SyntheticOscillatorParams)).toThrow();

        const defaultFactory = createIndicator(IndicatorIdentifier.SyntheticOscillator, {});
        expect(defaultFactory.metadata().mnemonic).toBe('syosc(15, 25, 4)');
        const customFactory = createIndicator(IndicatorIdentifier.SyntheticOscillator, {
            lowerBound: 15.5,
            upperBound: 25.5,
            length: 8,
            barComponent: BarComponent.Median,
        });
        expect(customFactory.metadata().mnemonic).toBe('syosc(15.5, 25.5, 8, hl/2)');
        for (const badPayload of [
            { unknownKey: 1 },
            { lowerBound: null },
            { lowerBound: true },
            { lowerBound: 25, upperBound: 15 },
            { length: 0 },
            { length: 4.5 },
            { length: '4' },
        ]) {
            expect(() =>
                createIndicator(
                    IndicatorIdentifier.SyntheticOscillator,
                    badPayload as Record<string, unknown>,
                ),
            ).toThrow();
        }
    });
});
