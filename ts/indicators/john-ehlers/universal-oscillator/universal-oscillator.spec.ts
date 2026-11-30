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
    UniversalOscillator,
    UniversalOscillatorOutput,
    UniversalOscillatorParams,
    defaultParams,
    formatNumber,
    universalOscillatorMnemonic,
} from './universal-oscillator';

const FIXTURE_TOLERANCE = 5e-13;
const EXACT_TOLERANCE = 1e-13;

interface ReferenceCase {
    readonly name: string;
    readonly params: UniversalOscillatorParams;
    readonly expected: readonly number[];
}

const REFERENCE_CASES: readonly ReferenceCase[] = [
    { name: 'BE2', params: { bandEdge: 2 }, expected: testdata.expectedBE2 },
    { name: 'BE4', params: { bandEdge: 4 }, expected: testdata.expectedBE4 },
    { name: 'BE5', params: { bandEdge: 5 }, expected: testdata.expectedBE5 },
    { name: 'BE10', params: { bandEdge: 10 }, expected: testdata.expectedBE10 },
    { name: 'BE20', params: { bandEdge: 20 }, expected: testdata.expectedBE20 },
    { name: 'BE20_5', params: { bandEdge: 20.5 }, expected: testdata.expectedBE20_5 },
    { name: 'BE30', params: { bandEdge: 30 }, expected: testdata.expectedBE30 },
    { name: 'BE50', params: { bandEdge: 50 }, expected: testdata.expectedBE50 },
    { name: 'BE100', params: { bandEdge: 100 }, expected: testdata.expectedBE100 },
    { name: 'BE150', params: { bandEdge: 150 }, expected: testdata.expectedBE150 },
    { name: 'BE200', params: { bandEdge: 200 }, expected: testdata.expectedBE200 },
    { name: 'BE252', params: { bandEdge: 252 }, expected: testdata.expectedBE252 },
];

function expectCloseOrNaN(
    actual: number,
    expected: number,
    tolerance: number,
    context: string,
): void {
    if (Number.isNaN(expected)) {
        expect(Number.isNaN(actual)).withContext(context).toBeTrue();
        return;
    }
    expect(Number.isFinite(actual)).withContext(context).toBeTrue();
    expect(Math.abs(actual - expected)).withContext(context).toBeLessThanOrEqual(tolerance);
}

describe('UniversalOscillator', () => {
    it('matches all 12 reference fixtures across 252 bars', () => {
        expect(testdata.testInput.length).toBe(252);
        for (const reference of REFERENCE_CASES) {
            expect(reference.expected.length).withContext(reference.name).toBe(252);
            const indicator = new UniversalOscillator(reference.params);
            expect(indicator.warmupBars).toBe(3);
            expect(indicator.isPrimed()).toBeFalse();
            expect(Number.isNaN(indicator.value)).toBeTrue();

            for (let barIndex = 0; barIndex < testdata.testInput.length; barIndex++) {
                const price = testdata.testInput[barIndex];
                const actual = indicator.update(price);
                if (barIndex < 3) {
                    expect(indicator.isPrimed())
                        .withContext(`${reference.name}[${barIndex}] unprimed`)
                        .toBeFalse();
                    expect(Number.isNaN(actual))
                        .withContext(`${reference.name}[${barIndex}] startup NaN`)
                        .toBeTrue();
                } else {
                    expect(indicator.isPrimed())
                        .withContext(`${reference.name}[${barIndex}] primed`)
                        .toBeTrue();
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
        expect(universalOscillatorMnemonic()).toBe('unosc(20)');
        expect(universalOscillatorMnemonic(defaultParams())).toBe('unosc(20)');
        expect(
            universalOscillatorMnemonic({
                bandEdge: 20,
                barComponent: DefaultBarComponent,
                quoteComponent: DefaultQuoteComponent,
                tradeComponent: DefaultTradeComponent,
            }),
        ).toBe('unosc(20)');
        expect(universalOscillatorMnemonic({ bandEdge: 20.5 })).toBe('unosc(20.5)');
        expect(
            universalOscillatorMnemonic({ bandEdge: 30, barComponent: BarComponent.Median }),
        ).toBe('unosc(30, hl/2)');
        expect(
            universalOscillatorMnemonic({ bandEdge: 30, quoteComponent: QuoteComponent.Bid }),
        ).toBe('unosc(30, b)');
        expect(
            universalOscillatorMnemonic({ bandEdge: 30, tradeComponent: TradeComponent.Volume }),
        ).toBe('unosc(30, v)');
        expect(
            universalOscillatorMnemonic({
                bandEdge: 30,
                barComponent: BarComponent.Typical,
                quoteComponent: QuoteComponent.Ask,
            }),
        ).toBe('unosc(30, hlc/3, a)');
        expect(
            universalOscillatorMnemonic({
                bandEdge: 30,
                barComponent: BarComponent.Open,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('unosc(30, o, v)');
        expect(
            universalOscillatorMnemonic({
                bandEdge: 30,
                quoteComponent: QuoteComponent.Ask,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('unosc(30, a, v)');
        expect(
            universalOscillatorMnemonic({
                bandEdge: 30,
                barComponent: BarComponent.Average,
                quoteComponent: QuoteComponent.Ask,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('unosc(30, ohlc/4, a, v)');

        const indicator = UniversalOscillator.default();
        expect(indicator.bandEdge).toBe(20);
        const meta = indicator.metadata();
        expect(meta.identifier).toBe(IndicatorIdentifier.UniversalOscillator);
        expect(meta.mnemonic).toBe('unosc(20)');
        expect(meta.description).toBe('Universal Oscillator unosc(20)');
        expect(meta.outputs.length).toBe(1);
        expect(meta.outputs[0].kind).toBe(UniversalOscillatorOutput.Value);
        expect(meta.outputs[0].shape).toBe(Shape.Scalar);
        expect(meta.outputs[0].mnemonic).toBe('unosc(20)');
        expect(meta.outputs[0].description).toBe('Universal Oscillator unosc(20)');

        const descriptor = descriptorOf(IndicatorIdentifier.UniversalOscillator);
        expect(descriptor).toBeDefined();
        expect(descriptor!.family).toBe('John Ehlers');
        expect(descriptor!.adaptivity).toBe(Adaptivity.Static);
        expect(descriptor!.inputRequirement).toBe(InputRequirement.ScalarInput);
        expect(descriptor!.volumeUsage).toBe(VolumeUsage.NoVolume);
        expect(descriptor!.outputs.length).toBe(1);
        expect(descriptor!.outputs[0].role).toBe(Role.BoundedOscillator);
        expect(descriptor!.outputs[0].pane).toBe(Pane.Own);
        expect(descriptor!.outputs[0].shape).toBe(Shape.Scalar);
    });

    it('routes Bar, Scalar, Quote, and Trade entities identically', () => {
        const barOpen = new UniversalOscillator({ bandEdge: 20, barComponent: BarComponent.Open });
        const scalarDirect = UniversalOscillator.default();
        const quoteMid = UniversalOscillator.default();
        const tradePrice = UniversalOscillator.default();

        for (let barIndex = 0; barIndex < 30; barIndex++) {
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

    it('enforces startup overrides, peak seed/decay, invariants, NaN/Inf/overflow/reset, and factory', () => {
        const startupInd = UniversalOscillator.default();
        for (let barIndex = 0; barIndex < 3; barIndex++) {
            const out = startupInd.update(testdata.testInput[barIndex]);
            expect(Number.isNaN(out)).toBeTrue();
            expect(startupInd.state.filt1).toBe(0.0);
            const expectedPeak = 1e-7 * Math.pow(0.991, barIndex);
            expect(Math.abs(startupInd.state.peak - expectedPeak)).toBeLessThanOrEqual(1e-22);
        }
        const expectedWhiteBarThree = (testdata.testInput[2] - testdata.testInput[0]) / 2.0;
        expectCloseOrNaN(startupInd.state.white1, expectedWhiteBarThree, EXACT_TOLERANCE, 'bar 3 white');
        expect(Number.isFinite(startupInd.update(testdata.testInput[3]))).toBeTrue();
        expect(startupInd.isPrimed()).toBeTrue();

        for (const reference of REFERENCE_CASES) {
            const constInd = new UniversalOscillator(reference.params);
            for (let step = 0; step < 60; step++) {
                const out = constInd.update(100.0);
                if (step < 3) {
                    expect(Number.isNaN(out)).toBeTrue();
                } else {
                    expect(out).toBe(0.0);
                }
            }
        }

        const underflowGuardInd = UniversalOscillator.default();
        for (let step = 0; step < 82000; step++) {
            const out = underflowGuardInd.update(100.0);
            if (step >= 3) {
                expect(out).toBe(0.0);
            }
        }

        const baseInd = UniversalOscillator.default();
        const shiftedInd = UniversalOscillator.default();
        const negatedInd = UniversalOscillator.default();
        for (let barIndex = 0; barIndex < testdata.testInput.length; barIndex++) {
            const price = testdata.testInput[barIndex];
            const baseOut = baseInd.update(price);
            const shiftedOut = shiftedInd.update(price + 500.0);
            const negatedOut = negatedInd.update(-price);
            expectCloseOrNaN(shiftedOut, baseOut, 1e-11, `shift[${barIndex}]`);
            expectCloseOrNaN(negatedOut, -baseOut, EXACT_TOLERANCE, `negated[${barIndex}]`);
        }

        const subject = UniversalOscillator.default();
        const clean = UniversalOscillator.default();
        for (let barIndex = 0; barIndex < 40; barIndex++) {
            if (barIndex === 0 || barIndex === 2 || barIndex === 12) {
                const beforeState = subject.state;
                const nanOut = subject.update(Number.NaN);
                expect(Number.isNaN(nanOut)).toBeTrue();
                expect(subject.state).toEqual(beforeState);
            }
            expectCloseOrNaN(
                subject.update(testdata.testInput[barIndex]),
                clean.update(testdata.testInput[barIndex]),
                EXACT_TOLERANCE,
                `nan skip[${barIndex}]`,
            );
        }

        const snapshot = subject.state;
        for (const invalidSample of [
            Number.POSITIVE_INFINITY,
            Number.NEGATIVE_INFINITY,
            true,
            '100',
        ]) {
            expect(() => subject.update(invalidSample as unknown as number)).toThrow();
            expect(subject.state).toEqual(snapshot);
        }

        const diffOverflow = UniversalOscillator.default();
        diffOverflow.update(1e308);
        diffOverflow.update(0.0);
        const diffBefore = diffOverflow.state;
        expect(() => diffOverflow.update(-1e308)).toThrow();
        expect(diffOverflow.state).toEqual(diffBefore);

        subject.reset();
        const fresh = UniversalOscillator.default();
        expect(subject.state).toEqual(fresh.state);
        expect(subject.isPrimed()).toBeFalse();
        expect(Number.isNaN(subject.value)).toBeTrue();
        for (let barIndex = 0; barIndex < 25; barIndex++) {
            expectCloseOrNaN(
                subject.update(testdata.testInput[barIndex]),
                fresh.update(testdata.testInput[barIndex]),
                EXACT_TOLERANCE,
                `reset[${barIndex}]`,
            );
        }

        for (const badBandEdge of [
            0,
            1,
            1.999999,
            -10,
            Number.NaN,
            Number.POSITIVE_INFINITY,
            Number.NEGATIVE_INFINITY,
        ]) {
            expect(() => new UniversalOscillator({ bandEdge: badBandEdge })).toThrow();
        }
        expect(() => new UniversalOscillator(null as unknown as UniversalOscillatorParams)).toThrow();

        const defaultFactory = createIndicator(IndicatorIdentifier.UniversalOscillator, {});
        expect(defaultFactory.metadata().mnemonic).toBe('unosc(20)');
        const customFactory = createIndicator(IndicatorIdentifier.UniversalOscillator, {
            bandEdge: 20.5,
            barComponent: BarComponent.Median,
        });
        expect(customFactory.metadata().mnemonic).toBe('unosc(20.5, hl/2)');
        for (const badPayload of [
            { unknownKey: 1 },
            { bandEdge: null },
            { bandEdge: true },
            { bandEdge: 1.5 },
            { bandEdge: '20' },
        ]) {
            expect(() =>
                createIndicator(
                    IndicatorIdentifier.UniversalOscillator,
                    badPayload as Record<string, unknown>,
                ),
            ).toThrow();
        }
    });
});
