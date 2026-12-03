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
    CorrelationTrend,
    CorrelationTrendOutput,
    CorrelationTrendParams,
    CorrelationTrendState,
    correlationTrendMnemonic,
    defaultParams,
} from './correlation-trend';
import * as testdata from './testdata';

const FIXTURE_TOLERANCE = 5e-13;
const EXACT_TOLERANCE = 1e-14;

interface ReferenceCase {
    readonly name: string;
    readonly length: number;
    readonly expected: readonly number[];
}

const REFERENCE_CASES: readonly ReferenceCase[] = [
    { name: 'L20', length: 20, expected: testdata.expectedL20 },
    { name: 'L1', length: 1, expected: testdata.expectedL1 },
    { name: 'L2', length: 2, expected: testdata.expectedL2 },
    { name: 'L3', length: 3, expected: testdata.expectedL3 },
    { name: 'L5', length: 5, expected: testdata.expectedL5 },
    { name: 'L10', length: 10, expected: testdata.expectedL10 },
    { name: 'L40', length: 40, expected: testdata.expectedL40 },
    { name: 'L60', length: 60, expected: testdata.expectedL60 },
    { name: 'L126', length: 126, expected: testdata.expectedL126 },
    { name: 'L251', length: 251, expected: testdata.expectedL251 },
    { name: 'L252', length: 252, expected: testdata.expectedL252 },
    { name: 'L253', length: 253, expected: testdata.expectedL253 },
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

function statesEqual(left: CorrelationTrendState, right: CorrelationTrendState): boolean {
    const eq = (first: number, second: number): boolean =>
        (Number.isNaN(first) && Number.isNaN(second)) || Object.is(first, second);
    return (
        eq(left.sumX, right.sumX) &&
        eq(left.sumY, right.sumY) &&
        eq(left.sumXX, right.sumXX) &&
        eq(left.sumXY, right.sumXY) &&
        eq(left.sumYY, right.sumYY) &&
        eq(left.numerator, right.numerator) &&
        eq(left.priceVarianceTerm, right.priceVarianceTerm) &&
        eq(left.timeVarianceTerm, right.timeVarianceTerm) &&
        eq(left.correlation, right.correlation) &&
        left.varianceValid === right.varianceValid
    );
}

describe('CorrelationTrend', () => {
    it('matches all 12 reference fixtures and warmup/priming semantics', () => {
        expect(testdata.testInput.length).toBe(252);
        for (const referenceCase of REFERENCE_CASES) {
            const indicator = new CorrelationTrend({ length: referenceCase.length });
            const warmup = referenceCase.length - 1;
            expect(indicator.length).toBe(referenceCase.length);
            expect(indicator.warmupBars).toBe(warmup);

            for (let index = 0; index < testdata.testInput.length; index++) {
                const computed = indicator.update(testdata.testInput[index]!);
                expect(indicator.isPrimed()).toBe(index >= warmup);
                expect(Number.isNaN(computed)).toBe(index < warmup);
                expectCloseOrNaN(indicator.value, computed, EXACT_TOLERANCE);
                expectCloseOrNaN(computed, referenceCase.expected[index]!);
            }
        }
    });

    it('provides valid metadata, descriptor, and component mnemonics', () => {
        expect(defaultParams()).toEqual({ length: 20 });
        const indicator = CorrelationTrend.default();
        const meta = indicator.metadata();
        expect(meta.identifier).toBe(IndicatorIdentifier.CorrelationTrend);
        expect(meta.mnemonic).toBe('cort(20)');
        expect(meta.description).toBe('Correlation trend cort(20)');
        expect(meta.outputs.length).toBe(1);
        expect(meta.outputs[0]!.kind).toBe(CorrelationTrendOutput.Value);
        expect(meta.outputs[0]!.shape).toBe(Shape.Scalar);
        expect(meta.outputs[0]!.mnemonic).toBe('cort(20)');
        expect(meta.outputs[0]!.description).toBe('Correlation trend cort(20)');

        const descriptor = descriptorOf(IndicatorIdentifier.CorrelationTrend);
        expect(descriptor).toBeDefined();
        expect(descriptor!.family).toBe('John Ehlers');
        expect(descriptor!.adaptivity).toBe(Adaptivity.Static);
        expect(descriptor!.inputRequirement).toBe(InputRequirement.ScalarInput);
        expect(descriptor!.volumeUsage).toBe(VolumeUsage.NoVolume);
        expect(descriptor!.outputs.length).toBe(1);
        expect(descriptor!.outputs[0]!.role).toBe(Role.Correlation);
        expect(descriptor!.outputs[0]!.pane).toBe(Pane.Own);

        const mnemonicCases: Array<[CorrelationTrendParams, string]> = [
            [{ length: 20 }, 'cort(20)'],
            [{ length: 14, barComponent: BarComponent.Median }, 'cort(14, hl/2)'],
            [{ length: 14, quoteComponent: QuoteComponent.Bid }, 'cort(14, b)'],
            [{ length: 14, tradeComponent: TradeComponent.Volume }, 'cort(14, v)'],
            [
                { length: 14, barComponent: BarComponent.Open, quoteComponent: QuoteComponent.Bid },
                'cort(14, o, b)',
            ],
            [
                { length: 14, barComponent: BarComponent.High, tradeComponent: TradeComponent.Volume },
                'cort(14, h, v)',
            ],
            [
                { length: 14, quoteComponent: QuoteComponent.Ask, tradeComponent: TradeComponent.Volume },
                'cort(14, a, v)',
            ],
            [
                {
                    length: 14,
                    barComponent: BarComponent.Typical,
                    quoteComponent: QuoteComponent.Weighted,
                    tradeComponent: TradeComponent.Volume,
                },
                'cort(14, hlc/3, (bbs+aas)/(bs+as), v)',
            ],
        ];
        for (const [caseParams, expectedMnemonic] of mnemonicCases) {
            expect(correlationTrendMnemonic(caseParams)).toBe(expectedMnemonic);
            const instance = new CorrelationTrend(caseParams);
            expect(instance.metadata().mnemonic).toBe(expectedMnemonic);
            expect(instance.metadata().description).toBe(`Correlation trend ${expectedMnemonic}`);
        }
    });

    it('routes Scalar, Bar, Quote, and Trade updates identically', () => {
        const directIndicator = CorrelationTrend.default();
        const scalarIndicator = CorrelationTrend.default();
        const closeBarIndicator = CorrelationTrend.default();
        const quoteIndicator = CorrelationTrend.default();
        const tradeIndicator = CorrelationTrend.default();
        const medianBarIndicator = new CorrelationTrend({ barComponent: BarComponent.Median });
        const medianScalarIndicator = CorrelationTrend.default();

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
            const closeBarOut = closeBarIndicator.updateBar(barEntity)[0] as Scalar;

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
            expectCloseOrNaN(closeBarOut.value, direct, EXACT_TOLERANCE);
            expectCloseOrNaN(quoteOut.value, direct, EXACT_TOLERANCE);
            expectCloseOrNaN(tradeOut.value, direct, EXACT_TOLERANCE);

            const medianBarOut = medianBarIndicator.updateBar(barEntity)[0] as Scalar;
            const medianDirect = medianScalarIndicator.update(0.5 * (highPrice + lowPrice));
            expectCloseOrNaN(medianBarOut.value, medianDirect, EXACT_TOLERANCE);
        }
    });

    it('satisfies Pearson formula, variance hold, linear ramps, and affine invariances', () => {
        const pearsonProbe = new CorrelationTrend({ length: 3 });
        expect(Number.isNaN(pearsonProbe.update(1.0))).toBeTrue();
        expect(Number.isNaN(pearsonProbe.update(2.0))).toBeTrue();
        expectCloseOrNaN(pearsonProbe.update(10.0), 27.0 / Math.sqrt(876.0), EXACT_TOLERANCE);

        const tieHold = new CorrelationTrend({ length: 2 });
        expect(Number.isNaN(tieHold.update(1.0))).toBeTrue();
        expectCloseOrNaN(tieHold.update(2.0), 1.0, EXACT_TOLERANCE);
        expectCloseOrNaN(tieHold.update(2.0), 1.0, EXACT_TOLERANCE);
        expect(tieHold.state.varianceValid).toBeFalse();

        const rising = new CorrelationTrend({ length: 10 });
        const falling = new CorrelationTrend({ length: 10 });
        for (let step = 0; step < 30; step++) {
            const upValue = rising.update(100.0 + 2.5 * step);
            const downValue = falling.update(100.0 - 2.5 * step);
            if (rising.isPrimed()) {
                expectCloseOrNaN(upValue, 1.0, EXACT_TOLERANCE);
                expectCloseOrNaN(downValue, -1.0, EXACT_TOLERANCE);
            }
        }

        const shifted = CorrelationTrend.default();
        const scaledPositive = CorrelationTrend.default();
        const scaledNegative = CorrelationTrend.default();
        for (let index = 0; index < testdata.testInput.length; index++) {
            const price = testdata.testInput[index]!;
            const expected = testdata.expectedL20[index]!;
            expectCloseOrNaN(shifted.update(price + 50.0), expected, 1e-12);
            expectCloseOrNaN(scaledPositive.update(price * 4.0), expected, EXACT_TOLERANCE);
            expectCloseOrNaN(
                scaledNegative.update(-price),
                Number.isNaN(expected) ? Number.NaN : -expected,
                EXACT_TOLERANCE,
            );
        }
    });

    it('skips NaN, rejects overflow transactionally, resets cleanly, and validates factory params', () => {
        const subject = new CorrelationTrend({ length: 10 });
        for (let index = 0; index < testdata.testInput.length; index++) {
            if (index === 0 || index === 4 || index === 9 || index === 50) {
                const beforeState = subject.state;
                const beforeSeen = subject.samplesSeen;
                expect(Number.isNaN(subject.update(Number.NaN))).toBeTrue();
                expect(subject.samplesSeen).toBe(beforeSeen);
                expect(statesEqual(subject.state, beforeState)).toBeTrue();
            }
            expectCloseOrNaN(subject.update(testdata.testInput[index]!), testdata.expectedL10[index]!);
        }

        const snapshot = subject.state;
        const seenBefore = subject.samplesSeen;
        for (const badSample of [Number.POSITIVE_INFINITY, Number.NEGATIVE_INFINITY, '1' as unknown as number]) {
            expect(() => subject.update(badSample)).toThrow();
            expect(subject.samplesSeen).toBe(seenBefore);
            expect(statesEqual(subject.state, snapshot)).toBeTrue();
        }

        const overflowProbe = new CorrelationTrend({ length: 3 });
        overflowProbe.update(3e153);
        overflowProbe.update(-3e153);
        expect(() => overflowProbe.update(3e153)).toThrow();
        expect(overflowProbe.samplesSeen).toBe(2);
        expect(overflowProbe.isPrimed()).toBeFalse();

        subject.reset();
        expect(subject.isPrimed()).toBeFalse();
        expect(subject.samplesSeen).toBe(0);
        expect(Number.isNaN(subject.value)).toBeTrue();
        for (let index = 0; index < testdata.testInput.length; index++) {
            expectCloseOrNaN(subject.update(testdata.testInput[index]!), testdata.expectedL10[index]!);
        }

        for (const badLength of [0, -1, 1.5, Number.NaN, Number.POSITIVE_INFINITY]) {
            expect(() => new CorrelationTrend({ length: badLength })).toThrow();
        }

        const defaultFactory = createIndicator(IndicatorIdentifier.CorrelationTrend, {});
        expect(defaultFactory.metadata().mnemonic).toBe('cort(20)');
        const customFactory = createIndicator(IndicatorIdentifier.CorrelationTrend, {
            length: 14,
            barComponent: BarComponent.Median,
        });
        expect(customFactory.metadata().mnemonic).toBe('cort(14, hl/2)');

        for (const badPayload of [
            { unknown: 1 },
            { length: null },
            { length: 0 },
            { length: -5 },
            { length: 2.5 },
            { length: true },
        ]) {
            expect(() =>
                createIndicator(
                    IndicatorIdentifier.CorrelationTrend,
                    badPayload as unknown as Record<string, unknown>,
                ),
            ).toThrow();
        }
    });
});
