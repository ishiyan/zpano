import {} from 'jasmine';

import { Bar } from '../../../entities/bar';
import { BarComponent } from '../../../entities/bar-component';
import { Quote } from '../../../entities/quote';
import { QuoteComponent } from '../../../entities/quote-component';
import { Scalar } from '../../../entities/scalar';
import { Trade } from '../../../entities/trade';
import { TradeComponent } from '../../../entities/trade-component';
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
    MovingAverageDifferenceHann,
    MovingAverageDifferenceHannOutput,
    MovingAverageDifferenceHannParams,
    buildHannKernel,
    defaultParams,
    movingAverageDifferenceHannMnemonic,
} from './moving-average-difference-hann';
import * as testdata from './testdata';

const FIXTURE_TOLERANCE = 5e-13;
const EXACT_TOLERANCE = 1e-14;

interface ReferenceCase {
    readonly name: string;
    readonly shortLength: number;
    readonly dominantCycle: number;
    readonly longLength: number;
    readonly expected: readonly number[];
}

const REFERENCE_CASES: readonly ReferenceCase[] = [
    { name: 'SL8_DC27', shortLength: 8, dominantCycle: 27, longLength: 21, expected: testdata.expectedSL8_DC27 },
    { name: 'SL8_DC26', shortLength: 8, dominantCycle: 26, longLength: 21, expected: testdata.expectedSL8_DC26 },
    { name: 'SL8_DC28', shortLength: 8, dominantCycle: 28, longLength: 22, expected: testdata.expectedSL8_DC28 },
    { name: 'SL8_DC27_5', shortLength: 8, dominantCycle: 27.5, longLength: 21, expected: testdata.expectedSL8_DC27_5 },
    { name: 'SL1_DC1', shortLength: 1, dominantCycle: 1, longLength: 1, expected: testdata.expectedSL1_DC1 },
    { name: 'SL1_DC2', shortLength: 1, dominantCycle: 2, longLength: 2, expected: testdata.expectedSL1_DC2 },
    { name: 'SL2_DC4', shortLength: 2, dominantCycle: 4, longLength: 4, expected: testdata.expectedSL2_DC4 },
    { name: 'SL5_DC30', shortLength: 5, dominantCycle: 30, longLength: 20, expected: testdata.expectedSL5_DC30 },
    { name: 'SL8_DC16', shortLength: 8, dominantCycle: 16, longLength: 16, expected: testdata.expectedSL8_DC16 },
    { name: 'SL10_DC30', shortLength: 10, dominantCycle: 30, longLength: 25, expected: testdata.expectedSL10_DC30 },
    { name: 'SL15_DC30', shortLength: 15, dominantCycle: 30, longLength: 30, expected: testdata.expectedSL15_DC30 },
    { name: 'SL20_DC40', shortLength: 20, dominantCycle: 40, longLength: 40, expected: testdata.expectedSL20_DC40 },
    { name: 'SL30_DC60', shortLength: 30, dominantCycle: 60, longLength: 60, expected: testdata.expectedSL30_DC60 },
    { name: 'SL60_DC120', shortLength: 60, dominantCycle: 120, longLength: 120, expected: testdata.expectedSL60_DC120 },
    { name: 'SL126_DC252', shortLength: 126, dominantCycle: 252, longLength: 252, expected: testdata.expectedSL126_DC252 },
    { name: 'SL8_DC1', shortLength: 8, dominantCycle: 1, longLength: 8, expected: testdata.expectedSL8_DC1 },
];

function expectCloseOrNaN(
    actual: number,
    expected: number,
    tolerance: number = FIXTURE_TOLERANCE,
): void {
    if (Number.isNaN(expected)) {
        expect(Number.isNaN(actual)).toBeTrue();
        return;
    }
    expect(Number.isNaN(actual)).toBeFalse();
    const scale = Math.max(Math.abs(actual), Math.abs(expected));
    const allowed = Math.max(tolerance, tolerance * scale);
    expect(Math.abs(actual - expected)).toBeLessThanOrEqual(allowed);
}

describe('MovingAverageDifferenceHann', () => {
    it('matches all 16 reference fixtures and partial state availability', () => {
        expect(testdata.testInput.length).toBe(252);
        for (const referenceCase of REFERENCE_CASES) {
            const indicator = new MovingAverageDifferenceHann({
                shortLength: referenceCase.shortLength,
                dominantCycle: referenceCase.dominantCycle,
            });
            expect(indicator.longLength).toBe(referenceCase.longLength);
            const warmup = referenceCase.longLength - 1;
            expect(indicator.warmupBars).toBe(warmup);

            for (let index = 0; index < testdata.testInput.length; index++) {
                const computed = indicator.update(testdata.testInput[index]!);
                expect(indicator.isPrimed()).toBe(index >= warmup);
                expect(Number.isNaN(computed)).toBe(index < warmup);
                expect(Number.isNaN(indicator.shortFilter)).toBe(
                    index < referenceCase.shortLength - 1,
                );
                expect(Number.isNaN(indicator.longFilter)).toBe(
                    index < referenceCase.longLength - 1,
                );
                if (index < warmup) {
                    expect(indicator.state.madh).toBe(0.0);
                }
                expectCloseOrNaN(computed, referenceCase.expected[index]!);
            }
        }
    });

    it('provides valid metadata, descriptor, defaults, and component mnemonics', () => {
        expect(defaultParams()).toEqual({ shortLength: 8, dominantCycle: 27 });

        const indicator = MovingAverageDifferenceHann.default();
        expect(indicator.shortLength).toBe(8);
        expect(indicator.dominantCycle).toBe(27);
        expect(indicator.longLength).toBe(21);
        expect(indicator.warmupBars).toBe(20);

        const meta = indicator.metadata();
        expect(meta.identifier).toBe(IndicatorIdentifier.MovingAverageDifferenceHann);
        expect(meta.mnemonic).toBe('madh(8, 27)');
        expect(meta.description).toBe('Moving Average Difference Hann madh(8, 27)');
        expect(meta.outputs.length).toBe(1);
        expect(meta.outputs[0]!.kind).toBe(MovingAverageDifferenceHannOutput.Value);
        expect(meta.outputs[0]!.shape).toBe(Shape.Scalar);
        expect(meta.outputs[0]!.mnemonic).toBe('madh(8, 27)');
        expect(meta.outputs[0]!.description).toBe('Moving Average Difference Hann madh(8, 27)');

        const descriptor = descriptorOf(IndicatorIdentifier.MovingAverageDifferenceHann);
        expect(descriptor).toBeDefined();
        expect(descriptor!.family).toBe('John Ehlers');
        expect(descriptor!.adaptivity).toBe(Adaptivity.Static);
        expect(descriptor!.inputRequirement).toBe(InputRequirement.ScalarInput);
        expect(descriptor!.volumeUsage).toBe(VolumeUsage.NoVolume);
        expect(descriptor!.outputs.length).toBe(1);
        expect(descriptor!.outputs[0]!.role).toBe(Role.Oscillator);
        expect(descriptor!.outputs[0]!.pane).toBe(Pane.Own);

        const mnemonicCases: Array<[MovingAverageDifferenceHannParams, string]> = [
            [{ shortLength: 8, dominantCycle: 27 }, 'madh(8, 27)'],
            [{ shortLength: 8, dominantCycle: 27.5 }, 'madh(8, 27.5)'],
            [{ shortLength: 5, dominantCycle: 30, barComponent: BarComponent.Median }, 'madh(5, 30, hl/2)'],
            [{ shortLength: 5, dominantCycle: 30, quoteComponent: QuoteComponent.Bid }, 'madh(5, 30, b)'],
            [{ shortLength: 5, dominantCycle: 30, tradeComponent: TradeComponent.Volume }, 'madh(5, 30, v)'],
            [
                {
                    shortLength: 5,
                    dominantCycle: 30,
                    barComponent: BarComponent.Open,
                    quoteComponent: QuoteComponent.Bid,
                },
                'madh(5, 30, o, b)',
            ],
            [
                {
                    shortLength: 5,
                    dominantCycle: 30,
                    barComponent: BarComponent.High,
                    tradeComponent: TradeComponent.Volume,
                },
                'madh(5, 30, h, v)',
            ],
            [
                {
                    shortLength: 5,
                    dominantCycle: 30,
                    quoteComponent: QuoteComponent.Ask,
                    tradeComponent: TradeComponent.Volume,
                },
                'madh(5, 30, a, v)',
            ],
        ];
        for (const [caseParams, expectedMnemonic] of mnemonicCases) {
            expect(movingAverageDifferenceHannMnemonic(caseParams)).toBe(expectedMnemonic);
            const instance = new MovingAverageDifferenceHann(caseParams);
            expect(instance.metadata().mnemonic).toBe(expectedMnemonic);
            expect(instance.metadata().description).toBe(
                `Moving Average Difference Hann ${expectedMnemonic}`,
            );
        }
    });

    it('routes Scalar, Bar, Quote, and Trade updates identically', () => {
        const directIndicator = MovingAverageDifferenceHann.default();
        const scalarIndicator = MovingAverageDifferenceHann.default();
        const defaultBarIndicator = MovingAverageDifferenceHann.default();
        const quoteIndicator = MovingAverageDifferenceHann.default();
        const tradeIndicator = MovingAverageDifferenceHann.default();
        const medianBarIndicator = new MovingAverageDifferenceHann({
            barComponent: BarComponent.Median,
        });
        const medianScalarIndicator = MovingAverageDifferenceHann.default();

        const timestamp = new Date('2026-01-01T00:00:00Z');
        for (let index = 0; index < testdata.testInput.length; index++) {
            const openPrice = testdata.testOpen[index]!;
            const highPrice = testdata.testHigh[index]!;
            const lowPrice = testdata.testLow[index]!;
            const closePrice = testdata.testInput[index]!;

            const direct = directIndicator.update(closePrice);

            const scalarEntity = new Scalar();
            scalarEntity.time = timestamp;
            scalarEntity.value = closePrice;
            const scalarOut = scalarIndicator.updateScalar(scalarEntity)[0] as Scalar;

            const barEntity = new Bar();
            barEntity.time = timestamp;
            barEntity.open = openPrice;
            barEntity.high = highPrice;
            barEntity.low = lowPrice;
            barEntity.close = closePrice;
            barEntity.volume = 1000.0;
            const defaultBarOut = defaultBarIndicator.updateBar(barEntity)[0] as Scalar;

            const quoteEntity = new Quote();
            quoteEntity.time = timestamp;
            quoteEntity.bidPrice = closePrice;
            quoteEntity.askPrice = closePrice;
            quoteEntity.bidSize = 10.0;
            quoteEntity.askSize = 10.0;
            const quoteOut = quoteIndicator.updateQuote(quoteEntity)[0] as Scalar;

            const tradeEntity = new Trade();
            tradeEntity.time = timestamp;
            tradeEntity.price = closePrice;
            tradeEntity.volume = 10.0;
            const tradeOut = tradeIndicator.updateTrade(tradeEntity)[0] as Scalar;

            expectCloseOrNaN(scalarOut.value, direct, EXACT_TOLERANCE);
            expectCloseOrNaN(defaultBarOut.value, direct, EXACT_TOLERANCE);
            expectCloseOrNaN(quoteOut.value, direct, EXACT_TOLERANCE);
            expectCloseOrNaN(tradeOut.value, direct, EXACT_TOLERANCE);

            const medianBarOut = medianBarIndicator.updateBar(barEntity)[0] as Scalar;
            const medianDirect = medianScalarIndicator.update(0.5 * (highPrice + lowPrice));
            expectCloseOrNaN(medianBarOut.value, medianDirect, EXACT_TOLERANCE);
        }
    });

    it('verifies Hann kernel properties, zero-denominator hold, linear trend, and scale invariance', () => {
        for (const windowLength of [1, 2, 3, 8, 21, 252]) {
            const kernel = buildHannKernel(windowLength);
            expect(kernel.weights[0]!).toBeGreaterThan(0.0);
            expect(kernel.weights[windowLength - 1]!).toBeGreaterThan(0.0);
            expect(Math.abs(kernel.coefficient - (windowLength + 1))).toBeLessThan(1e-11);
            let weightedLagSum = 0.0;
            for (let lag = 0; lag < windowLength; lag++) {
                expect(
                    Math.abs(kernel.weights[lag]! - kernel.weights[windowLength - 1 - lag]!),
                ).toBeLessThan(1e-13);
                weightedLagSum += lag * kernel.weights[lag]!;
            }
            expectCloseOrNaN(
                weightedLagSum / kernel.coefficient,
                (windowLength - 1) / 2.0,
                1e-12,
            );
        }

        const holdProbe = new MovingAverageDifferenceHann({ shortLength: 1, dominantCycle: 2 });
        expect(Number.isNaN(holdProbe.update(1.0))).toBeTrue();
        const priorValue = holdProbe.update(3.0);
        expect(priorValue).not.toBe(0.0);
        const activeBeforeZero = holdProbe.update(0.0);
        expectCloseOrNaN(activeBeforeZero, -100.0, EXACT_TOLERANCE);
        const heldMadh = holdProbe.update(0.0);
        expect(holdProbe.isPrimed()).toBeTrue();
        expect(holdProbe.longFilter).toBe(0.0);
        expect(holdProbe.difference).toBe(0.0);
        expect(heldMadh).toBe(activeBeforeZero);
        expect(holdProbe.update(2.0)).not.toBe(heldMadh);

        const flatZero = MovingAverageDifferenceHann.default();
        for (let index = 0; index < 60; index++) {
            const computed = flatZero.update(0.0);
            if (index < 20) {
                expect(Number.isNaN(computed)).toBeTrue();
            } else {
                expect(computed).toBe(0.0);
            }
        }

        const step = 0.5;
        const trend = MovingAverageDifferenceHann.default();
        for (let index = 0; index < 100; index++) {
            const price = 100.0 + step * index;
            const madhValue = trend.update(price);
            if (trend.isPrimed()) {
                const shortExpected = price - (step * (8 - 1)) / 2.0;
                const longExpected = price - (step * (21 - 1)) / 2.0;
                expectCloseOrNaN(trend.shortFilter, shortExpected, 1e-12);
                expectCloseOrNaN(trend.longFilter, longExpected, 1e-12);
                expectCloseOrNaN(trend.difference, (step * (21 - 8)) / 2.0, 1e-12);
                expectCloseOrNaN(
                    madhValue,
                    (100.0 * (shortExpected - longExpected)) / longExpected,
                    1e-12,
                );
            }
        }

        for (const factor of [8.0, -1.0]) {
            const scaled = MovingAverageDifferenceHann.default();
            for (let index = 0; index < testdata.testInput.length; index++) {
                expectCloseOrNaN(
                    scaled.update(factor * testdata.testInput[index]!),
                    testdata.expectedSL8_DC27[index]!,
                    1e-12,
                );
            }
        }
    });

    it('skips NaN, rejects overflow transactionally, resets cleanly, and validates factory params', () => {
        const subject = new MovingAverageDifferenceHann({ shortLength: 5, dominantCycle: 30 });
        for (let index = 0; index < testdata.testInput.length; index++) {
            if (index === 0 || index === 3 || index === 9 || index === 50) {
                const beforeSeen = subject.samplesSeen;
                expect(Number.isNaN(subject.update(Number.NaN))).toBeTrue();
                expect(subject.samplesSeen).toBe(beforeSeen);
            }
            expectCloseOrNaN(
                subject.update(testdata.testInput[index]!),
                testdata.expectedSL5_DC30[index]!,
            );
        }

        expect(() => subject.update(Number.POSITIVE_INFINITY)).toThrow();
        expect(() => subject.update(Number.NEGATIVE_INFINITY)).toThrow();

        const overflowProbe = new MovingAverageDifferenceHann({
            shortLength: 1,
            dominantCycle: 2,
        });
        overflowProbe.update(8e307);
        expect(() => overflowProbe.update(8e307)).toThrow();
        expect(overflowProbe.samplesSeen).toBe(1);

        subject.reset();
        expect(subject.isPrimed()).toBeFalse();
        expect(subject.samplesSeen).toBe(0);
        expect(subject.state.madh).toBe(0.0);
        for (let index = 0; index < testdata.testInput.length; index++) {
            expectCloseOrNaN(
                subject.update(testdata.testInput[index]!),
                testdata.expectedSL5_DC30[index]!,
            );
        }

        for (const badShort of [0, -1, 1.5, Number.NaN, Number.POSITIVE_INFINITY]) {
            expect(
                () => new MovingAverageDifferenceHann({ shortLength: badShort, dominantCycle: 27 }),
            ).toThrow();
        }
        for (const badCycle of [0, 0.999999, -1, Number.NaN, Number.POSITIVE_INFINITY]) {
            expect(
                () => new MovingAverageDifferenceHann({ shortLength: 8, dominantCycle: badCycle }),
            ).toThrow();
        }

        const defaultFactory = createIndicator(IndicatorIdentifier.MovingAverageDifferenceHann, {});
        expect(defaultFactory.metadata().mnemonic).toBe('madh(8, 27)');
        const customFactory = createIndicator(IndicatorIdentifier.MovingAverageDifferenceHann, {
            shortLength: 5,
            dominantCycle: 30,
            barComponent: BarComponent.Median,
        });
        expect(customFactory.metadata().mnemonic).toBe('madh(5, 30, hl/2)');

        for (const badPayload of [
            { unknown: 1 },
            { shortLength: null },
            { dominantCycle: null },
            { shortLength: 0 },
            { dominantCycle: 0.5 },
            { shortLength: 8.5 },
            { shortLength: true },
            { dominantCycle: true },
        ]) {
            expect(() =>
                createIndicator(
                    IndicatorIdentifier.MovingAverageDifferenceHann,
                    badPayload as unknown as Record<string, unknown>,
                ),
            ).toThrow();
        }
    });
});
