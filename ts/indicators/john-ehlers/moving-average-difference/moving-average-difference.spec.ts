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
    MovingAverageDifference,
    MovingAverageDifferenceOutput,
    MovingAverageDifferenceParams,
    defaultParams,
    movingAverageDifferenceMnemonic,
} from './moving-average-difference';
import * as testdata from './testdata';

const FIXTURE_TOLERANCE = 5e-13;
const EXACT_TOLERANCE = 1e-14;

interface ReferenceCase {
    readonly name: string;
    readonly shortLength: number;
    readonly longLength: number;
    readonly expected: readonly number[];
}

const REFERENCE_CASES: readonly ReferenceCase[] = [
    { name: 'SL8_LL23', shortLength: 8, longLength: 23, expected: testdata.expectedSL8_LL23 },
    { name: 'SL5_LL20', shortLength: 5, longLength: 20, expected: testdata.expectedSL5_LL20 },
    { name: 'SL5_LL30', shortLength: 5, longLength: 30, expected: testdata.expectedSL5_LL30 },
    { name: 'SL8_LL16', shortLength: 8, longLength: 16, expected: testdata.expectedSL8_LL16 },
    { name: 'SL1_LL2', shortLength: 1, longLength: 2, expected: testdata.expectedSL1_LL2 },
    { name: 'SL1_LL23', shortLength: 1, longLength: 23, expected: testdata.expectedSL1_LL23 },
    { name: 'SL2_LL3', shortLength: 2, longLength: 3, expected: testdata.expectedSL2_LL3 },
    { name: 'SL23_LL8', shortLength: 23, longLength: 8, expected: testdata.expectedSL23_LL8 },
    { name: 'SL5_LL10', shortLength: 5, longLength: 10, expected: testdata.expectedSL5_LL10 },
    { name: 'SL10_LL25', shortLength: 10, longLength: 25, expected: testdata.expectedSL10_LL25 },
    { name: 'SL15_LL30', shortLength: 15, longLength: 30, expected: testdata.expectedSL15_LL30 },
    { name: 'SL20_LL40', shortLength: 20, longLength: 40, expected: testdata.expectedSL20_LL40 },
    { name: 'SL30_LL60', shortLength: 30, longLength: 60, expected: testdata.expectedSL30_LL60 },
    { name: 'SL60_LL120', shortLength: 60, longLength: 120, expected: testdata.expectedSL60_LL120 },
    { name: 'SL126_LL252', shortLength: 126, longLength: 252, expected: testdata.expectedSL126_LL252 },
    { name: 'SL8_LL8', shortLength: 8, longLength: 8, expected: testdata.expectedSL8_LL8 },
];

function expectCloseOrNaN(actual: number, expected: number, tolerance: number = FIXTURE_TOLERANCE): void {
    if (Number.isNaN(expected)) {
        expect(Number.isNaN(actual)).toBeTrue();
        return;
    }
    expect(Number.isNaN(actual)).toBeFalse();
    const scale = Math.max(Math.abs(actual), Math.abs(expected));
    const allowed = Math.max(tolerance, tolerance * scale);
    expect(Math.abs(actual - expected)).toBeLessThanOrEqual(allowed);
}

describe('MovingAverageDifference', () => {
    it('matches all 16 reference fixtures and partial state availability', () => {
        expect(testdata.testInput.length).toBe(252);
        for (const referenceCase of REFERENCE_CASES) {
            const indicator = new MovingAverageDifference({
                shortLength: referenceCase.shortLength,
                longLength: referenceCase.longLength,
            });
            const warmup = Math.max(referenceCase.shortLength, referenceCase.longLength) - 1;
            expect(indicator.warmupBars).toBe(warmup);

            for (let index = 0; index < testdata.testInput.length; index++) {
                const computed = indicator.update(testdata.testInput[index]!);
                expect(indicator.isPrimed()).toBe(index >= warmup);
                expect(Number.isNaN(computed)).toBe(index < warmup);
                expect(Number.isNaN(indicator.shortAverage)).toBe(index < referenceCase.shortLength - 1);
                expect(Number.isNaN(indicator.longAverage)).toBe(index < referenceCase.longLength - 1);
                expectCloseOrNaN(computed, referenceCase.expected[index]!);
            }
        }
    });

    it('provides valid metadata, descriptor, and component mnemonics', () => {
        const indicator = MovingAverageDifference.default();
        const meta = indicator.metadata();
        expect(meta.identifier).toBe(IndicatorIdentifier.MovingAverageDifference);
        expect(meta.mnemonic).toBe('mad(8, 23)');
        expect(meta.description).toBe('Moving Average Difference mad(8, 23)');
        expect(meta.outputs.length).toBe(1);
        expect(meta.outputs[0]!.kind).toBe(MovingAverageDifferenceOutput.Value);
        expect(meta.outputs[0]!.shape).toBe(Shape.Scalar);
        expect(meta.outputs[0]!.mnemonic).toBe('mad(8, 23)');
        expect(meta.outputs[0]!.description).toBe('Moving Average Difference mad(8, 23)');

        const descriptor = descriptorOf(IndicatorIdentifier.MovingAverageDifference);
        expect(descriptor).toBeDefined();
        expect(descriptor!.family).toBe('John Ehlers');
        expect(descriptor!.adaptivity).toBe(Adaptivity.Static);
        expect(descriptor!.inputRequirement).toBe(InputRequirement.ScalarInput);
        expect(descriptor!.volumeUsage).toBe(VolumeUsage.NoVolume);
        expect(descriptor!.outputs.length).toBe(1);
        expect(descriptor!.outputs[0]!.role).toBe(Role.Oscillator);
        expect(descriptor!.outputs[0]!.pane).toBe(Pane.Own);

        const mnemonicCases: Array<[MovingAverageDifferenceParams, string]> = [
            [{ shortLength: 5, longLength: 20 }, 'mad(5, 20)'],
            [{ shortLength: 5, longLength: 20, barComponent: BarComponent.Median }, 'mad(5, 20, hl/2)'],
            [{ shortLength: 5, longLength: 20, quoteComponent: QuoteComponent.Bid }, 'mad(5, 20, b)'],
            [{ shortLength: 5, longLength: 20, tradeComponent: TradeComponent.Volume }, 'mad(5, 20, v)'],
            [
                { shortLength: 5, longLength: 20, barComponent: BarComponent.Open, quoteComponent: QuoteComponent.Bid },
                'mad(5, 20, o, b)',
            ],
            [
                { shortLength: 5, longLength: 20, barComponent: BarComponent.High, tradeComponent: TradeComponent.Volume },
                'mad(5, 20, h, v)',
            ],
            [
                { shortLength: 5, longLength: 20, quoteComponent: QuoteComponent.Ask, tradeComponent: TradeComponent.Volume },
                'mad(5, 20, a, v)',
            ],
        ];
        for (const [caseParams, expectedMnemonic] of mnemonicCases) {
            expect(movingAverageDifferenceMnemonic(caseParams)).toBe(expectedMnemonic);
            const instance = new MovingAverageDifference(caseParams);
            expect(instance.metadata().mnemonic).toBe(expectedMnemonic);
            expect(instance.metadata().description).toBe(`Moving Average Difference ${expectedMnemonic}`);
        }
    });

    it('routes Scalar, Bar, Quote, and Trade updates identically', () => {
        const directIndicator = MovingAverageDifference.default();
        const scalarIndicator = MovingAverageDifference.default();
        const quoteIndicator = MovingAverageDifference.default();
        const tradeIndicator = MovingAverageDifference.default();
        const medianBarIndicator = new MovingAverageDifference({ barComponent: BarComponent.Median });
        const medianScalarIndicator = MovingAverageDifference.default();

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
            expectCloseOrNaN(quoteOut.value, direct, EXACT_TOLERANCE);
            expectCloseOrNaN(tradeOut.value, direct, EXACT_TOLERANCE);

            const barEntity = new Bar();
            barEntity.time = timestamp;
            barEntity.open = openPrice;
            barEntity.high = highPrice;
            barEntity.low = lowPrice;
            barEntity.close = closePrice;
            barEntity.volume = 1000.0;
            const medianBarOut = medianBarIndicator.updateBar(barEntity)[0] as Scalar;
            const medianDirect = medianScalarIndicator.update(0.5 * (highPrice + lowPrice));
            expectCloseOrNaN(medianBarOut.value, medianDirect, EXACT_TOLERANCE);
        }
    });

    it('handles zero denominator recovery, reversed windows, linear trend, and scale invariance', () => {
        const zeroDenom = new MovingAverageDifference({ shortLength: 1, longLength: 2 });
        expect(Number.isNaN(zeroDenom.update(1.0))).toBeTrue();
        expect(Number.isNaN(zeroDenom.update(-1.0))).toBeTrue();
        expect(zeroDenom.isPrimed()).toBeTrue();
        expect(zeroDenom.longAverage).toBe(0.0);
        expect(zeroDenom.difference).toBe(-1.0);
        expectCloseOrNaN(zeroDenom.update(3.0), 200.0, EXACT_TOLERANCE);

        const flatZero = new MovingAverageDifference({ shortLength: 2, longLength: 3 });
        for (let step = 0; step < 10; step++) {
            expect(Number.isNaN(flatZero.update(0.0))).toBeTrue();
        }
        expect(flatZero.isPrimed()).toBeTrue();
        expect(flatZero.difference).toBe(0.0);
        expectCloseOrNaN(flatZero.update(3.0), 50.0, EXACT_TOLERANCE);

        const forward = new MovingAverageDifference({ shortLength: 8, longLength: 23 });
        const reverse = new MovingAverageDifference({ shortLength: 23, longLength: 8 });
        for (const closePrice of testdata.testInput) {
            const forwardVal = forward.update(closePrice);
            const reverseVal = reverse.update(closePrice);
            if (forward.isPrimed()) {
                expect(forward.shortAverage).toBe(reverse.longAverage);
                expectCloseOrNaN(reverseVal, (-100.0 * forwardVal) / (100.0 + forwardVal), 1e-12);
            }
        }

        const step = 0.5;
        const trend = MovingAverageDifference.default();
        for (let index = 0; index < 100; index++) {
            const price = 100.0 + step * index;
            const madVal = trend.update(price);
            if (trend.isPrimed()) {
                const shortExpected = price - (step * (8 - 1)) / 2.0;
                const longExpected = price - (step * (23 - 1)) / 2.0;
                expectCloseOrNaN(trend.shortAverage, shortExpected, EXACT_TOLERANCE);
                expectCloseOrNaN(trend.longAverage, longExpected, EXACT_TOLERANCE);
                expectCloseOrNaN(trend.difference, (step * (23 - 8)) / 2.0, EXACT_TOLERANCE);
                expectCloseOrNaN(madVal, (100.0 * (shortExpected - longExpected)) / longExpected, EXACT_TOLERANCE);
            }
        }

        for (const factor of [8.0, -1.0]) {
            const scaled = MovingAverageDifference.default();
            for (let index = 0; index < testdata.testInput.length; index++) {
                expectCloseOrNaN(
                    scaled.update(factor * testdata.testInput[index]!),
                    testdata.expectedSL8_LL23[index]!,
                    EXACT_TOLERANCE,
                );
            }
        }
    });

    it('skips NaN, rejects overflow transactionally, resets cleanly, and validates factory params', () => {
        const subject = new MovingAverageDifference({ shortLength: 5, longLength: 10 });
        for (let index = 0; index < testdata.testInput.length; index++) {
            if (index === 0 || index === 3 || index === 9 || index === 50) {
                const beforeSeen = subject.samplesSeen;
                expect(Number.isNaN(subject.update(Number.NaN))).toBeTrue();
                expect(subject.samplesSeen).toBe(beforeSeen);
            }
            expectCloseOrNaN(subject.update(testdata.testInput[index]!), testdata.expectedSL5_LL10[index]!);
        }

        expect(() => subject.update(Number.POSITIVE_INFINITY)).toThrow();
        expect(() => subject.update(Number.NEGATIVE_INFINITY)).toThrow();

        const overflowProbe = new MovingAverageDifference({ shortLength: 1, longLength: 2 });
        overflowProbe.update(1e308);
        expect(() => overflowProbe.update(1e308)).toThrow();
        expect(overflowProbe.samplesSeen).toBe(1);

        subject.reset();
        expect(subject.isPrimed()).toBeFalse();
        expect(subject.samplesSeen).toBe(0);
        for (let index = 0; index < testdata.testInput.length; index++) {
            expectCloseOrNaN(subject.update(testdata.testInput[index]!), testdata.expectedSL5_LL10[index]!);
        }

        for (const badLength of [0, -1, 1.5, Number.NaN, Number.POSITIVE_INFINITY]) {
            expect(() => new MovingAverageDifference({ shortLength: badLength, longLength: 23 })).toThrow();
            expect(() => new MovingAverageDifference({ shortLength: 8, longLength: badLength })).toThrow();
        }

        const defaultFactory = createIndicator(IndicatorIdentifier.MovingAverageDifference, {});
        expect(defaultFactory.metadata().mnemonic).toBe('mad(8, 23)');
        const customFactory = createIndicator(IndicatorIdentifier.MovingAverageDifference, {
            shortLength: 5,
            longLength: 20,
            barComponent: BarComponent.Median,
        });
        expect(customFactory.metadata().mnemonic).toBe('mad(5, 20, hl/2)');

        for (const badPayload of [
            { unknown: 1 },
            { shortLength: null },
            { longLength: null },
            { shortLength: 0 },
            { longLength: -1 },
            { shortLength: 8.5 },
            { shortLength: true },
        ]) {
            expect(() =>
                createIndicator(
                    IndicatorIdentifier.MovingAverageDifference,
                    badPayload as unknown as Record<string, unknown>,
                ),
            ).toThrow();
        }
    });
});
