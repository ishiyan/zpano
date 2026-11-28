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
import {
    DeviationScaledOscillator,
    DeviationScaledOscillatorOutput,
    DeviationScaledOscillatorParams,
    defaultParams,
    deviationScaledOscillatorMnemonic,
} from './deviation-scaled-oscillator';
import * as testdata from './testdata';

const FIXTURE_TOLERANCE = 5e-13;
const EXACT_TOLERANCE = 1e-14;

interface ReferenceCase {
    readonly name: string;
    readonly period: number;
    readonly expected: readonly number[];
}

const REFERENCE_CASES: readonly ReferenceCase[] = [
    { name: 'P40', period: 40, expected: testdata.expectedP40 },
    { name: 'P1', period: 1, expected: testdata.expectedP1 },
    { name: 'P2', period: 2, expected: testdata.expectedP2 },
    { name: 'P3', period: 3, expected: testdata.expectedP3 },
    { name: 'P4', period: 4, expected: testdata.expectedP4 },
    { name: 'P5', period: 5, expected: testdata.expectedP5 },
    { name: 'P8', period: 8, expected: testdata.expectedP8 },
    { name: 'P9', period: 9, expected: testdata.expectedP9 },
    { name: 'P10', period: 10, expected: testdata.expectedP10 },
    { name: 'P14', period: 14, expected: testdata.expectedP14 },
    { name: 'P20', period: 20, expected: testdata.expectedP20 },
    { name: 'P30', period: 30, expected: testdata.expectedP30 },
    { name: 'P41', period: 41, expected: testdata.expectedP41 },
    { name: 'P60', period: 60, expected: testdata.expectedP60 },
    { name: 'P80', period: 80, expected: testdata.expectedP80 },
    { name: 'P100', period: 100, expected: testdata.expectedP100 },
    { name: 'P200', period: 200, expected: testdata.expectedP200 },
    { name: 'P249', period: 249, expected: testdata.expectedP249 },
    { name: 'P250', period: 250, expected: testdata.expectedP250 },
    { name: 'P251', period: 251, expected: testdata.expectedP251 },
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
    const scale = Math.max(Math.abs(actual), Math.abs(expected));
    const allowed = Math.max(tolerance, tolerance * scale);
    expect(Math.abs(actual - expected)).withContext(context).toBeLessThanOrEqual(allowed);
}

describe('DeviationScaledOscillator', () => {
    it('matches all 20 reference fixtures across 252 bars', () => {
        for (const refCase of REFERENCE_CASES) {
            expect(refCase.expected.length).toBe(252);
            const indicator = new DeviationScaledOscillator({ period: refCase.period });
            const expectedWarmup = refCase.period + 1;
            expect(indicator.period).toBe(refCase.period);
            expect(indicator.smoothPeriod).toBe(0.5 * refCase.period);
            expect(indicator.warmupBars).toBe(expectedWarmup);
            expect(indicator.isPrimed()).toBeFalse();

            for (let barIndex = 0; barIndex < testdata.testInput.length; barIndex += 1) {
                const actual = indicator.update(testdata.testInput[barIndex]);
                expect(indicator.isPrimed())
                    .withContext(`${refCase.name}[${barIndex}] primed`)
                    .toBe(barIndex >= expectedWarmup);
                expectCloseOrNaN(
                    actual,
                    refCase.expected[barIndex],
                    FIXTURE_TOLERANCE,
                    `${refCase.name}[${barIndex}]`,
                );
                expectCloseOrNaN(
                    indicator.value,
                    refCase.expected[barIndex],
                    FIXTURE_TOLERANCE,
                    `${refCase.name} value[${barIndex}]`,
                );
                expectCloseOrNaN(
                    indicator.output,
                    refCase.expected[barIndex],
                    FIXTURE_TOLERANCE,
                    `${refCase.name} output[${barIndex}]`,
                );
            }
            expect(indicator.samplesSeen).toBe(252);
        }
    });

    it('formats mnemonics, metadata, and descriptor properly', () => {
        const defaultInstance = DeviationScaledOscillator.default();
        for (let barIndex = 0; barIndex < testdata.testInput.length; barIndex += 1) {
            expectCloseOrNaN(
                defaultInstance.update(testdata.testInput[barIndex]),
                testdata.expectedP40[barIndex],
                FIXTURE_TOLERANCE,
                `default[${barIndex}]`,
            );
        }

        const mnemonicCases: Array<{
            params?: DeviationScaledOscillatorParams;
            want: string;
        }> = [
            { params: undefined, want: 'dsosc(40)' },
            { params: defaultParams(), want: 'dsosc(40)' },
            {
                params: {
                    period: 40,
                    barComponent: DefaultBarComponent,
                    quoteComponent: DefaultQuoteComponent,
                    tradeComponent: DefaultTradeComponent,
                },
                want: 'dsosc(40)',
            },
            {
                params: { period: 14, barComponent: BarComponent.Median },
                want: 'dsosc(14, hl/2)',
            },
            {
                params: { period: 14, quoteComponent: QuoteComponent.Bid },
                want: 'dsosc(14, b)',
            },
            {
                params: { period: 14, tradeComponent: TradeComponent.Volume },
                want: 'dsosc(14, v)',
            },
            {
                params: {
                    period: 14,
                    barComponent: BarComponent.Open,
                    quoteComponent: QuoteComponent.Ask,
                },
                want: 'dsosc(14, o, a)',
            },
            {
                params: {
                    period: 14,
                    barComponent: BarComponent.Typical,
                    tradeComponent: TradeComponent.Volume,
                },
                want: 'dsosc(14, hlc/3, v)',
            },
            {
                params: {
                    period: 14,
                    quoteComponent: QuoteComponent.WeightedMid,
                    tradeComponent: TradeComponent.Volume,
                },
                want: 'dsosc(14, (bas+abs)/(bs+as), v)',
            },
            {
                params: {
                    period: 14,
                    barComponent: BarComponent.Weighted,
                    quoteComponent: QuoteComponent.SpreadBp,
                    tradeComponent: TradeComponent.Volume,
                },
                want: 'dsosc(14, hlcc/4, spread bp, v)',
            },
        ];

        for (const item of mnemonicCases) {
            expect(deviationScaledOscillatorMnemonic(item.params)).toBe(item.want);
            const instance = new DeviationScaledOscillator(item.params);
            const meta = instance.metadata();
            expect(meta.identifier).toBe(IndicatorIdentifier.DeviationScaledOscillator);
            expect(meta.mnemonic).toBe(item.want);
            expect(meta.description).toBe(`Deviation-Scaled Oscillator ${item.want}`);
            expect(meta.outputs.length).toBe(1);
            expect(meta.outputs[0].kind).toBe(DeviationScaledOscillatorOutput.Value);
            expect(meta.outputs[0].shape).toBe(Shape.Scalar);
            expect(meta.outputs[0].mnemonic).toBe(item.want);
            expect(meta.outputs[0].description).toBe(`Deviation-Scaled Oscillator ${item.want}`);
        }

        const descriptor = descriptorOf(IndicatorIdentifier.DeviationScaledOscillator);
        expect(descriptor).toBeDefined();
        expect(descriptor!.family).toBe('John Ehlers');
        expect(descriptor!.adaptivity).toBe(Adaptivity.Adaptive);
        expect(descriptor!.inputRequirement).toBe(InputRequirement.ScalarInput);
        expect(descriptor!.volumeUsage).toBe(VolumeUsage.NoVolume);
        expect(descriptor!.outputs.length).toBe(1);
        expect(descriptor!.outputs[0].kind).toBe(DeviationScaledOscillatorOutput.Value);
        expect(descriptor!.outputs[0].shape).toBe(Shape.Scalar);
        expect(descriptor!.outputs[0].role).toBe(Role.Oscillator);
        expect(descriptor!.outputs[0].pane).toBe(Pane.Own);
    });

    it('routes Bar, Quote, Trade, and Scalar entities consistently', () => {
        const barMedian = new DeviationScaledOscillator({
            period: 10,
            barComponent: BarComponent.Median,
        });
        const directMedian = new DeviationScaledOscillator({ period: 10 });
        const quoteAsk = new DeviationScaledOscillator({
            period: 5,
            quoteComponent: QuoteComponent.Ask,
        });
        const tradeVolume = new DeviationScaledOscillator({
            period: 5,
            tradeComponent: TradeComponent.Volume,
        });
        const scalarClose = new DeviationScaledOscillator({ period: 5 });

        for (let barIndex = 0; barIndex < 30; barIndex += 1) {
            const stamp = new Date(Date.UTC(2026, 0, 1 + barIndex));
            const barEntity = new Bar();
            barEntity.time = stamp;
            barEntity.open = testdata.testOpen[barIndex];
            barEntity.high = testdata.testHigh[barIndex];
            barEntity.low = testdata.testLow[barIndex];
            barEntity.close = testdata.testInput[barIndex];
            barEntity.volume = 1000 + barIndex;

            const barOut = barMedian.updateBar(barEntity)[0] as Scalar;
            const directOut = directMedian.update(barEntity.median());
            expectCloseOrNaN(barOut.value, directOut, EXACT_TOLERANCE, `bar[${barIndex}]`);

            const closePrice = testdata.testInput[barIndex];
            const quoteEntity = new Quote();
            quoteEntity.time = stamp;
            quoteEntity.bidPrice = closePrice - 0.5;
            quoteEntity.askPrice = closePrice;
            quoteEntity.bidSize = 10;
            quoteEntity.askSize = 10;

            const tradeEntity = new Trade();
            tradeEntity.time = stamp;
            tradeEntity.price = 100.0;
            tradeEntity.volume = closePrice;

            const scalarEntity = new Scalar();
            scalarEntity.time = stamp;
            scalarEntity.value = closePrice;

            const quoteOut = quoteAsk.updateQuote(quoteEntity)[0] as Scalar;
            const tradeOut = tradeVolume.updateTrade(tradeEntity)[0] as Scalar;
            const scalarOut = scalarClose.updateScalar(scalarEntity)[0] as Scalar;
            expectCloseOrNaN(quoteOut.value, testdata.expectedP5[barIndex], FIXTURE_TOLERANCE, `quote[${barIndex}]`);
            expectCloseOrNaN(tradeOut.value, testdata.expectedP5[barIndex], FIXTURE_TOLERANCE, `trade[${barIndex}]`);
            expectCloseOrNaN(scalarOut.value, testdata.expectedP5[barIndex], FIXTURE_TOLERANCE, `scalar[${barIndex}]`);
        }
    });

    it('preserves NaN skip, overflow transactionality, reset replay, affine invariance, and zero-RMS guard', () => {
        const subject = new DeviationScaledOscillator({ period: 10 });
        for (let barIndex = 0; barIndex < testdata.testInput.length; barIndex += 1) {
            if (barIndex === 0 || barIndex === 2 || barIndex === 11 || barIndex === 50) {
                const before = subject.state;
                const countBefore = subject.samplesSeen;
                expect(Number.isNaN(subject.update(Number.NaN))).toBeTrue();
                expect(subject.state).toEqual(before);
                expect(subject.samplesSeen).toBe(countBefore);
            }
            expectCloseOrNaN(
                subject.update(testdata.testInput[barIndex]),
                testdata.expectedP10[barIndex],
                FIXTURE_TOLERANCE,
                `nanSkip[${barIndex}]`,
            );
        }

        const snapshot = subject.state;
        for (const bad of [Number.POSITIVE_INFINITY, Number.NEGATIVE_INFINITY, true, 'bad']) {
            expect(() => subject.update(bad as unknown as number)).toThrow();
            expect(subject.state).toEqual(snapshot);
        }

        const overflowProbe = DeviationScaledOscillator.default();
        overflowProbe.update(-1e308);
        overflowProbe.update(0.0);
        const overflowSnapshot = overflowProbe.state;
        expect(() => overflowProbe.update(1e308)).toThrow();
        expect(overflowProbe.samplesSeen).toBe(2);
        expect(overflowProbe.state).toEqual(overflowSnapshot);

        subject.reset();
        expect(subject.isPrimed()).toBeFalse();
        expect(subject.samplesSeen).toBe(0);
        expect(Number.isNaN(subject.value)).toBeTrue();
        for (let barIndex = 0; barIndex < testdata.testInput.length; barIndex += 1) {
            expectCloseOrNaN(
                subject.update(testdata.testInput[barIndex]),
                testdata.expectedP10[barIndex],
                FIXTURE_TOLERANCE,
                `reset[${barIndex}]`,
            );
        }

        // Constant series from reset yields primed 0.0 (source zero seed + zero-RMS guard)
        const constantSeries = new DeviationScaledOscillator({ period: 2 });
        expect(Number.isNaN(constantSeries.update(10.0))).toBeTrue();
        expect(Number.isNaN(constantSeries.update(10.0))).toBeTrue();
        expect(Number.isNaN(constantSeries.update(10.0))).toBeTrue();
        expect(constantSeries.update(10.0)).toBe(0.0);
        expect(constantSeries.state.rms).toBe(0.0);
        expect(constantSeries.state.scaledFiltered).toBe(0.0);
        expect(constantSeries.state.oscillator).toBe(0.0);

        // Scale/offset invariance and negation
        const baseInd = new DeviationScaledOscillator({ period: 14 });
        const scaledOffsetInd = new DeviationScaledOscillator({ period: 14 });
        const negatedInd = new DeviationScaledOscillator({ period: 14 });
        for (let barIndex = 0; barIndex < testdata.testInput.length; barIndex += 1) {
            const rawPrice = testdata.testInput[barIndex];
            const baseVal = baseInd.update(rawPrice);
            const scaledVal = scaledOffsetInd.update(3.0 * rawPrice + 100.0);
            const negatedVal = negatedInd.update(-rawPrice);
            expectCloseOrNaN(scaledVal, baseVal, FIXTURE_TOLERANCE, `affine[${barIndex}]`);
            expectCloseOrNaN(
                negatedVal,
                Number.isNaN(baseVal) ? Number.NaN : -baseVal,
                FIXTURE_TOLERANCE,
                `negated[${barIndex}]`,
            );
        }
    });

    it('validates parameters and factory creation strictly', () => {
        const invalidParams: unknown[] = [
            null,
            [],
            { period: 0 },
            { period: -1 },
            { period: 1.5 },
            { period: Number.NaN },
            { period: Number.POSITIVE_INFINITY },
            { period: Number.MAX_SAFE_INTEGER },
            { period: 1e300 },
            { period: true },
            { period: null },
            { unknownField: 1 },
            { barComponent: 999 },
            { quoteComponent: 999 },
            { tradeComponent: 999 },
        ];
        for (const bad of invalidParams) {
            expect(() =>
                new DeviationScaledOscillator(bad as DeviationScaledOscillatorParams),
            ).toThrow();
        }

        const defaultInst = createIndicator(
            IndicatorIdentifier.DeviationScaledOscillator,
            {},
        );
        expect(defaultInst.metadata().mnemonic).toBe('dsosc(40)');

        const customInst = createIndicator(IndicatorIdentifier.DeviationScaledOscillator, {
            period: 14,
            barComponent: BarComponent.Median,
        });
        expect(customInst.metadata().mnemonic).toBe('dsosc(14, hl/2)');

        for (const badFactoryParams of [
            { unknownKey: 1 },
            { period: null },
            { period: 0 },
            { period: -5 },
            { period: 20.5 },
            { period: true },
            { period: Number.MAX_SAFE_INTEGER },
        ]) {
            expect(() =>
                createIndicator(
                    IndicatorIdentifier.DeviationScaledOscillator,
                    badFactoryParams as Record<string, unknown>,
                ),
            ).toThrow();
        }
    });
});
