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
    LaguerreOscillator,
    LaguerreOscillatorOutput,
    LaguerreOscillatorParams,
    defaultParams,
    formatNumber,
    laguerreOscillatorMnemonic,
} from './laguerre-oscillator';

const FIXTURE_TOLERANCE = 5e-13;
const EXACT_TOLERANCE = 1e-13;

interface ReferenceCase {
    readonly name: string;
    readonly params: LaguerreOscillatorParams;
    readonly expected: readonly number[];
}

const REFERENCE_CASES: readonly ReferenceCase[] = [
    { name: 'L40_G0_8', params: { length: 40, gamma: 0.8 }, expected: testdata.expectedL40_G0_8 },
    { name: 'L30_G0_5', params: { length: 30, gamma: 0.5 }, expected: testdata.expectedL30_G0_5 },
    { name: 'L30_G0_8', params: { length: 30, gamma: 0.8 }, expected: testdata.expectedL30_G0_8 },
    { name: 'L60_G0_2', params: { length: 60, gamma: 0.2 }, expected: testdata.expectedL60_G0_2 },
    { name: 'L20_G0_8', params: { length: 20, gamma: 0.8 }, expected: testdata.expectedL20_G0_8 },
    { name: 'L1_G0', params: { length: 1, gamma: 0 }, expected: testdata.expectedL1_G0 },
    { name: 'L2_G0_2', params: { length: 2, gamma: 0.2 }, expected: testdata.expectedL2_G0_2 },
    { name: 'L5_G0_5', params: { length: 5, gamma: 0.5 }, expected: testdata.expectedL5_G0_5 },
    { name: 'L10_G0_8', params: { length: 10, gamma: 0.8 }, expected: testdata.expectedL10_G0_8 },
    { name: 'L20_G0', params: { length: 20, gamma: 0 }, expected: testdata.expectedL20_G0 },
    { name: 'L20_G0_2', params: { length: 20, gamma: 0.2 }, expected: testdata.expectedL20_G0_2 },
    { name: 'L20_G0_5', params: { length: 20, gamma: 0.5 }, expected: testdata.expectedL20_G0_5 },
    { name: 'L20_G0_95', params: { length: 20, gamma: 0.95 }, expected: testdata.expectedL20_G0_95 },
    { name: 'L20_G0_99', params: { length: 20, gamma: 0.99 }, expected: testdata.expectedL20_G0_99 },
    { name: 'L20_5_G0_8', params: { length: 20.5, gamma: 0.8 }, expected: testdata.expectedL20_5_G0_8 },
    { name: 'L252_G0_8', params: { length: 252, gamma: 0.8 }, expected: testdata.expectedL252_G0_8 },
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

describe('LaguerreOscillator', () => {
    it('matches all 16 reference fixtures across 252 bars', () => {
        expect(testdata.testInput.length).toBe(252);
        expect(testdata.testHigh.length).toBe(252);
        expect(testdata.testLow.length).toBe(252);
        expect(testdata.testOpen.length).toBe(252);

        for (const reference of REFERENCE_CASES) {
            expect(reference.expected.length).withContext(reference.name).toBe(252);
            const indicator = new LaguerreOscillator(reference.params);
            expect(indicator.warmupBars).toBe(99);
            expect(indicator.isPrimed()).toBeFalse();
            expect(Number.isNaN(indicator.value)).toBeTrue();
            expect(Number.isNaN(indicator.rms)).toBeTrue();

            for (let barIndex = 0; barIndex < testdata.testInput.length; barIndex++) {
                const price = testdata.testInput[barIndex];
                const actual = indicator.update(price);
                expect(indicator.samplesSeen).toBe(barIndex + 1);
                if (barIndex < 3) {
                    expect(indicator.l0).toBe(price);
                }
                if (barIndex < 99) {
                    expect(indicator.isPrimed())
                        .withContext(`${reference.name}[${barIndex}] unprimed`)
                        .toBeFalse();
                    expect(Number.isNaN(actual))
                        .withContext(`${reference.name}[${barIndex}] startup NaN`)
                        .toBeTrue();
                    expect(Number.isNaN(indicator.rms)).toBeTrue();
                } else {
                    expect(indicator.isPrimed())
                        .withContext(`${reference.name}[${barIndex}] primed`)
                        .toBeTrue();
                    expect(Number.isFinite(actual)).toBeTrue();
                    expect(Number.isFinite(indicator.rms)).toBeTrue();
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
                    `${reference.name}.value[${barIndex}]`,
                );
            }
        }

        const defaultIndicator = LaguerreOscillator.default();
        for (let barIndex = 0; barIndex < testdata.testInput.length; barIndex++) {
            expectCloseOrNaN(
                defaultIndicator.update(testdata.testInput[barIndex]),
                testdata.expectedL30_G0_5[barIndex],
                FIXTURE_TOLERANCE,
                `default[${barIndex}]`,
            );
        }
    });

    it('builds mnemonics, metadata, and descriptor accurately', () => {
        expect(formatNumber(-0)).toBe('0');
        expect(laguerreOscillatorMnemonic()).toBe('lgosc(30, 0.5)');
        expect(laguerreOscillatorMnemonic(defaultParams())).toBe('lgosc(30, 0.5)');
        expect(
            laguerreOscillatorMnemonic({
                length: 30,
                gamma: 0.5,
                barComponent: DefaultBarComponent,
                quoteComponent: DefaultQuoteComponent,
                tradeComponent: DefaultTradeComponent,
            }),
        ).toBe('lgosc(30, 0.5)');
        expect(
            laguerreOscillatorMnemonic({ length: 20.5, gamma: 0 }),
        ).toBe('lgosc(20.5, 0)');
        expect(
            laguerreOscillatorMnemonic({ barComponent: BarComponent.Median }),
        ).toBe('lgosc(30, 0.5, hl/2)');
        expect(
            laguerreOscillatorMnemonic({ quoteComponent: QuoteComponent.Bid }),
        ).toBe('lgosc(30, 0.5, b)');
        expect(
            laguerreOscillatorMnemonic({ tradeComponent: TradeComponent.Volume }),
        ).toBe('lgosc(30, 0.5, v)');
        expect(
            laguerreOscillatorMnemonic({
                length: 40,
                gamma: 0.8,
                barComponent: BarComponent.Typical,
                quoteComponent: QuoteComponent.Ask,
            }),
        ).toBe('lgosc(40, 0.8, hlc/3, a)');
        expect(
            laguerreOscillatorMnemonic({
                length: 40,
                gamma: 0.8,
                barComponent: BarComponent.Open,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('lgosc(40, 0.8, o, v)');
        expect(
            laguerreOscillatorMnemonic({
                length: 40,
                gamma: 0.8,
                quoteComponent: QuoteComponent.Ask,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('lgosc(40, 0.8, a, v)');
        expect(
            laguerreOscillatorMnemonic({
                length: 40,
                gamma: 0.8,
                barComponent: BarComponent.Weighted,
                quoteComponent: QuoteComponent.SpreadBp,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('lgosc(40, 0.8, hlcc/4, spread bp, v)');

        const indicator = LaguerreOscillator.default();
        const meta = indicator.metadata();
        expect(meta.identifier).toBe(IndicatorIdentifier.LaguerreOscillator);
        expect(meta.mnemonic).toBe('lgosc(30, 0.5)');
        expect(meta.description).toBe('Laguerre Oscillator lgosc(30, 0.5)');
        expect(meta.outputs.length).toBe(1);
        expect(meta.outputs[LaguerreOscillatorOutput.Value].kind).toBe(0);
        expect(meta.outputs[LaguerreOscillatorOutput.Value].shape).toBe(Shape.Scalar);
        expect(meta.outputs[LaguerreOscillatorOutput.Value].mnemonic).toBe('lgosc(30, 0.5)');
        expect(meta.outputs[LaguerreOscillatorOutput.Value].description).toBe('Laguerre Oscillator lgosc(30, 0.5)');

        const descriptor = descriptorOf(IndicatorIdentifier.LaguerreOscillator);
        expect(descriptor).toBeDefined();
        expect(descriptor!.family).toBe('John Ehlers');
        expect(descriptor!.adaptivity).toBe(Adaptivity.Static);
        expect(descriptor!.inputRequirement).toBe(InputRequirement.ScalarInput);
        expect(descriptor!.volumeUsage).toBe(VolumeUsage.NoVolume);
        expect(descriptor!.outputs[0].role).toBe(Role.Oscillator);
        expect(descriptor!.outputs[0].pane).toBe(Pane.Own);
    });

    it('routes Bar, Quote, Trade, and Scalar entities identically', () => {
        const closeInd = LaguerreOscillator.default();
        const medianInd = new LaguerreOscillator({ barComponent: BarComponent.Median });
        const medianScalarInd = LaguerreOscillator.default();
        const quoteInd = new LaguerreOscillator({ quoteComponent: QuoteComponent.Ask });
        const tradeInd = new LaguerreOscillator({ tradeComponent: TradeComponent.Price });
        const scalarInd = LaguerreOscillator.default();

        for (let barIndex = 0; barIndex < testdata.testInput.length; barIndex++) {
            const stamp = new Date(Date.UTC(2025, 0, 1 + barIndex));
            const barSample = new Bar();
            barSample.time = stamp;
            barSample.open = testdata.testOpen[barIndex];
            barSample.high = testdata.testHigh[barIndex];
            barSample.low = testdata.testLow[barIndex];
            barSample.close = testdata.testInput[barIndex];
            barSample.volume = 1000 + barIndex;

            const barOut = closeInd.updateBar(barSample)[LaguerreOscillatorOutput.Value] as Scalar;
            expect(barOut.time.getTime()).toBe(stamp.getTime());
            expectCloseOrNaN(
                barOut.value,
                testdata.expectedL30_G0_5[barIndex],
                FIXTURE_TOLERANCE,
                `bar[${barIndex}]`,
            );

            const medianOut = medianInd.updateBar(barSample)[0] as Scalar;
            expectCloseOrNaN(
                medianOut.value,
                medianScalarInd.update(barSample.median()),
                EXACT_TOLERANCE,
                `median[${barIndex}]`,
            );

            const quoteSample = new Quote();
            quoteSample.time = stamp;
            quoteSample.bidPrice = testdata.testLow[barIndex];
            quoteSample.askPrice = testdata.testInput[barIndex];
            quoteSample.bidSize = 10;
            quoteSample.askSize = 20;
            const quoteOut = quoteInd.updateQuote(quoteSample)[0] as Scalar;
            expectCloseOrNaN(
                quoteOut.value,
                testdata.expectedL30_G0_5[barIndex],
                FIXTURE_TOLERANCE,
                `quote[${barIndex}]`,
            );

            const tradeSample = new Trade();
            tradeSample.time = stamp;
            tradeSample.price = testdata.testInput[barIndex];
            tradeSample.volume = 25;
            const tradeOut = tradeInd.updateTrade(tradeSample)[0] as Scalar;
            expectCloseOrNaN(
                tradeOut.value,
                testdata.expectedL30_G0_5[barIndex],
                FIXTURE_TOLERANCE,
                `trade[${barIndex}]`,
            );

            const scalarSample = new Scalar();
            scalarSample.time = stamp;
            scalarSample.value = testdata.testInput[barIndex];
            const scalarOut = scalarInd.updateScalar(scalarSample)[0] as Scalar;
            expectCloseOrNaN(
                scalarOut.value,
                testdata.expectedL30_G0_5[barIndex],
                FIXTURE_TOLERANCE,
                `scalar[${barIndex}]`,
            );
        }
    });

    it('preserves algebraic invariants, zero-RMS retention, NaN skip, rollback on overflow, reset, and factory validation', () => {
        const zeroGamma = new LaguerreOscillator({ length: 20, gamma: 0 });
        let priorL0 = 0.0;
        for (let barIndex = 0; barIndex < 30; barIndex++) {
            zeroGamma.update(testdata.testInput[barIndex]);
            expectCloseOrNaN(zeroGamma.l1, priorL0, EXACT_TOLERANCE, `zeroGamma.l1[${barIndex}]`);
            expectCloseOrNaN(
                zeroGamma.signal,
                zeroGamma.l0 - priorL0,
                EXACT_TOLERANCE,
                `zeroGamma.signal[${barIndex}]`,
            );
            priorL0 = zeroGamma.l0;
        }

        const zeroStream = LaguerreOscillator.default();
        for (let step = 0; step < 105; step++) {
            const zeroOut = zeroStream.update(0.0);
            if (step < 99) {
                expect(Number.isNaN(zeroOut)).toBeTrue();
            } else {
                expect(zeroOut).toBe(0);
                expect(zeroStream.rms).toBe(0);
            }
        }

        const retainedRms = new LaguerreOscillator({ length: 10, gamma: 0 });
        for (let step = 0; step < 100; step++) {
            retainedRms.update(50.0);
        }
        const priorNonzeroRms = retainedRms.rms;
        expectCloseOrNaN(priorNonzeroRms, 5.0, EXACT_TOLERANCE, 'retainedRms initial');
        for (let step = 0; step < 25; step++) {
            retainedRms.update(50.0);
        }
        expect(retainedRms.rms).toBe(priorNonzeroRms);
        expect(retainedRms.value).toBe(0);

        const baseInd = LaguerreOscillator.default();
        const scaledInd = LaguerreOscillator.default();
        const negatedInd = LaguerreOscillator.default();
        for (let barIndex = 0; barIndex < testdata.testInput.length; barIndex++) {
            const price = testdata.testInput[barIndex];
            const baseOut = baseInd.update(price);
            const scaledOut = scaledInd.update(8 * price);
            const negatedOut = negatedInd.update(-price);
            expectCloseOrNaN(scaledOut, baseOut, 1e-12, `scale[${barIndex}]`);
            expectCloseOrNaN(negatedOut, -baseOut, EXACT_TOLERANCE, `neg[${barIndex}]`);
        }

        const subject = LaguerreOscillator.default();
        const clean = LaguerreOscillator.default();
        for (let barIndex = 0; barIndex < 120; barIndex++) {
            if (barIndex === 0 || barIndex === 2 || barIndex === 50 || barIndex === 99 || barIndex === 105) {
                const beforeState = subject.state;
                const nanOut = subject.update(Number.NaN);
                expect(Number.isNaN(nanOut)).toBeTrue();
                expect(subject.state).toEqual(beforeState);
            }
            expectCloseOrNaN(
                subject.update(testdata.testInput[barIndex]),
                clean.update(testdata.testInput[barIndex]),
                EXACT_TOLERANCE,
                `nanSkip[${barIndex}]`,
            );
        }

        const snapshot = subject.state;
        for (const badSample of [Number.POSITIVE_INFINITY, Number.NEGATIVE_INFINITY, '100' as unknown as number]) {
            expect(() => subject.update(badSample)).toThrow();
            expect(subject.state).toEqual(snapshot);
        }

        const squareOverflow = LaguerreOscillator.default();
        const squareBefore = squareOverflow.state;
        expect(() => squareOverflow.update(1e200)).toThrow();
        expect(squareOverflow.state).toEqual(squareBefore);

        subject.reset();
        const fresh = LaguerreOscillator.default();
        expect(subject.state).toEqual(fresh.state);
        expect(subject.isPrimed()).toBeFalse();
        expect(Number.isNaN(subject.value)).toBeTrue();

        for (const badParams of [
            { length: 0 },
            { length: 0.999999 },
            { length: -5 },
            { length: Number.NaN },
            { length: Number.POSITIVE_INFINITY },
            { gamma: -0.001 },
            { gamma: 1.0 },
            { gamma: 1.5 },
            { gamma: Number.NaN },
            { gamma: Number.NEGATIVE_INFINITY },
        ]) {
            expect(() => new LaguerreOscillator(badParams)).toThrow();
        }

        const defaultFactory = createIndicator(IndicatorIdentifier.LaguerreOscillator, {});
        expect(defaultFactory.metadata().mnemonic).toBe('lgosc(30, 0.5)');

        const customFactory = createIndicator(IndicatorIdentifier.LaguerreOscillator, {
            length: 20.5,
            gamma: 0,
            barComponent: BarComponent.Median,
        });
        expect(customFactory.metadata().mnemonic).toBe('lgosc(20.5, 0, hl/2)');

        for (const badPayload of [
            { unknownKey: 1 },
            { length: null },
            { gamma: null },
            { length: 0.5 },
            { gamma: 1.0 },
            { gamma: -0.1 },
            { length: '30' },
        ]) {
            expect(() =>
                createIndicator(
                    IndicatorIdentifier.LaguerreOscillator,
                    badPayload as unknown as Record<string, unknown>,
                ),
            ).toThrow();
        }
    });
});
