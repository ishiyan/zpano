import {} from 'jasmine';

import { Bar } from '../../../entities/bar';
import { BarComponent } from '../../../entities/bar-component';
import { Quote } from '../../../entities/quote';
import { QuoteComponent } from '../../../entities/quote-component';
import { Scalar } from '../../../entities/scalar';
import { Trade } from '../../../entities/trade';
import { TradeComponent } from '../../../entities/trade-component';
import { descriptorOf } from '../../core/descriptors';
import { IndicatorIdentifier } from '../../core/indicator-identifier';
import { Shape } from '../../core/outputs/shape/shape';
import { Pane } from '../../core/pane';
import { Role } from '../../core/role';
import { createIndicator } from '../../factory/factory';
import {
    ProjectedMovingAverage,
    ProjectedMovingAverageOutput,
    ProjectedMovingAverageParams,
    defaultParams,
    projectedMovingAverageMnemonic,
    projectedMovingAveragePredictionMnemonic,
    projectedMovingAverageSlopeMnemonic,
    projectedMovingAverageSlopePredictionMnemonic,
    projectedMovingAverageSmaMnemonic,
} from './projected-moving-average';
import * as testdata from './testdata';

const FIXTURE_TOLERANCE = 5e-13;

interface ReferenceCase {
    readonly length: number;
    readonly expectedPma: readonly number[];
    readonly expectedSlope: readonly number[];
    readonly expectedPrediction: readonly number[];
    readonly expectedSlopePrediction: readonly number[];
    readonly expectedSma: readonly number[];
}

const REFERENCE_CASES: readonly ReferenceCase[] = [
    {
        length: 2,
        expectedPma: testdata.expectedL2_PMA,
        expectedSlope: testdata.expectedL2_SLOPE,
        expectedPrediction: testdata.expectedL2_PREDICTION,
        expectedSlopePrediction: testdata.expectedL2_SLOPE_PREDICTION,
        expectedSma: testdata.expectedL2_SMA,
    },
    {
        length: 3,
        expectedPma: testdata.expectedL3_PMA,
        expectedSlope: testdata.expectedL3_SLOPE,
        expectedPrediction: testdata.expectedL3_PREDICTION,
        expectedSlopePrediction: testdata.expectedL3_SLOPE_PREDICTION,
        expectedSma: testdata.expectedL3_SMA,
    },
    {
        length: 4,
        expectedPma: testdata.expectedL4_PMA,
        expectedSlope: testdata.expectedL4_SLOPE,
        expectedPrediction: testdata.expectedL4_PREDICTION,
        expectedSlopePrediction: testdata.expectedL4_SLOPE_PREDICTION,
        expectedSma: testdata.expectedL4_SMA,
    },
    {
        length: 5,
        expectedPma: testdata.expectedL5_PMA,
        expectedSlope: testdata.expectedL5_SLOPE,
        expectedPrediction: testdata.expectedL5_PREDICTION,
        expectedSlopePrediction: testdata.expectedL5_SLOPE_PREDICTION,
        expectedSma: testdata.expectedL5_SMA,
    },
    {
        length: 8,
        expectedPma: testdata.expectedL8_PMA,
        expectedSlope: testdata.expectedL8_SLOPE,
        expectedPrediction: testdata.expectedL8_PREDICTION,
        expectedSlopePrediction: testdata.expectedL8_SLOPE_PREDICTION,
        expectedSma: testdata.expectedL8_SMA,
    },
    {
        length: 14,
        expectedPma: testdata.expectedL14_PMA,
        expectedSlope: testdata.expectedL14_SLOPE,
        expectedPrediction: testdata.expectedL14_PREDICTION,
        expectedSlopePrediction: testdata.expectedL14_SLOPE_PREDICTION,
        expectedSma: testdata.expectedL14_SMA,
    },
    {
        length: 20,
        expectedPma: testdata.expectedL20_PMA,
        expectedSlope: testdata.expectedL20_SLOPE,
        expectedPrediction: testdata.expectedL20_PREDICTION,
        expectedSlopePrediction: testdata.expectedL20_SLOPE_PREDICTION,
        expectedSma: testdata.expectedL20_SMA,
    },
    {
        length: 30,
        expectedPma: testdata.expectedL30_PMA,
        expectedSlope: testdata.expectedL30_SLOPE,
        expectedPrediction: testdata.expectedL30_PREDICTION,
        expectedSlopePrediction: testdata.expectedL30_SLOPE_PREDICTION,
        expectedSma: testdata.expectedL30_SMA,
    },
    {
        length: 60,
        expectedPma: testdata.expectedL60_PMA,
        expectedSlope: testdata.expectedL60_SLOPE,
        expectedPrediction: testdata.expectedL60_PREDICTION,
        expectedSlopePrediction: testdata.expectedL60_SLOPE_PREDICTION,
        expectedSma: testdata.expectedL60_SMA,
    },
    {
        length: 100,
        expectedPma: testdata.expectedL100_PMA,
        expectedSlope: testdata.expectedL100_SLOPE,
        expectedPrediction: testdata.expectedL100_PREDICTION,
        expectedSlopePrediction: testdata.expectedL100_SLOPE_PREDICTION,
        expectedSma: testdata.expectedL100_SMA,
    },
    {
        length: 200,
        expectedPma: testdata.expectedL200_PMA,
        expectedSlope: testdata.expectedL200_SLOPE,
        expectedPrediction: testdata.expectedL200_PREDICTION,
        expectedSlopePrediction: testdata.expectedL200_SLOPE_PREDICTION,
        expectedSma: testdata.expectedL200_SMA,
    },
    {
        length: 252,
        expectedPma: testdata.expectedL252_PMA,
        expectedSlope: testdata.expectedL252_SLOPE,
        expectedPrediction: testdata.expectedL252_PREDICTION,
        expectedSlopePrediction: testdata.expectedL252_SLOPE_PREDICTION,
        expectedSma: testdata.expectedL252_SMA,
    },
];

function assertSeriesMatch(
    actual: readonly number[],
    expected: readonly number[],
    label: string,
): void {
    expect(actual.length).withContext(label).toBe(expected.length);
    for (let barIndex = 0; barIndex < expected.length; barIndex++) {
        const expectedValue = expected[barIndex];
        const actualValue = actual[barIndex];
        if (Number.isNaN(expectedValue)) {
            expect(Number.isNaN(actualValue))
                .withContext(`${label}[${barIndex}] expected NaN, got ${actualValue}`)
                .toBeTrue();
        } else {
            const scale = Math.max(1.0, Math.abs(expectedValue));
            expect(Math.abs(actualValue - expectedValue))
                .withContext(`${label}[${barIndex}] actual=${actualValue} expected=${expectedValue}`)
                .toBeLessThanOrEqual(FIXTURE_TOLERANCE * scale);
        }
    }
}

describe('ProjectedMovingAverage', () => {
    for (const tc of REFERENCE_CASES) {
        it(`matches all five reference vectors and staged warmups for L${tc.length}`, () => {
            const indicator = new ProjectedMovingAverage({ length: tc.length });
            expect(indicator.length).toBe(tc.length);
            expect(indicator.warmupBars).toBe(tc.length - 1);
            expect(indicator.predictionWarmupBars).toBe(tc.length + 1);
            expect(indicator.slopePredictionWarmupBars).toBe(tc.length + 3);

            const actualPma: number[] = [];
            const actualSlope: number[] = [];
            const actualPrediction: number[] = [];
            const actualSlopePrediction: number[] = [];
            const actualSma: number[] = [];

            for (let barIndex = 0; barIndex < testdata.testInput.length; barIndex++) {
                const computed = indicator.update(testdata.testInput[barIndex]);
                actualPma.push(computed.pma);
                actualSlope.push(computed.slope);
                actualPrediction.push(computed.prediction);
                actualSlopePrediction.push(computed.slopePrediction);
                actualSma.push(computed.sma);

                expect(indicator.isPrimed()).toBe(barIndex >= tc.length - 1);
                expect(indicator.isPredictionPrimed()).toBe(barIndex >= tc.length + 1);
                expect(indicator.isSlopePredictionPrimed()).toBe(barIndex >= tc.length + 3);
            }

            assertSeriesMatch(actualPma, tc.expectedPma, `L${tc.length}_PMA`);
            assertSeriesMatch(actualSlope, tc.expectedSlope, `L${tc.length}_SLOPE`);
            assertSeriesMatch(actualPrediction, tc.expectedPrediction, `L${tc.length}_PREDICTION`);
            assertSeriesMatch(
                actualSlopePrediction,
                tc.expectedSlopePrediction,
                `L${tc.length}_SLOPE_PREDICTION`,
            );
            assertSeriesMatch(actualSma, tc.expectedSma, `L${tc.length}_SMA`);
        });
    }

    it('builds mnemonics, metadata, and descriptor correctly', () => {
        const defaults = defaultParams();
        expect(defaults.length).toBe(20);
        expect(projectedMovingAverageMnemonic(defaults)).toBe('pma(20)');
        expect(projectedMovingAverageSlopeMnemonic(defaults)).toBe('pma-slope(20)');
        expect(projectedMovingAveragePredictionMnemonic(defaults)).toBe('pma-pred(20)');
        expect(projectedMovingAverageSlopePredictionMnemonic(defaults)).toBe('pma-slope-pred(20)');
        expect(projectedMovingAverageSmaMnemonic(defaults)).toBe('pma-sma(20)');

        const mnemonicCases: Array<[ProjectedMovingAverageParams, string]> = [
            [{ length: 14 }, 'pma(14)'],
            [{ length: 14, barComponent: BarComponent.Median }, 'pma(14, hl/2)'],
            [{ length: 14, quoteComponent: QuoteComponent.Weighted }, 'pma(14, (bbs+aas)/(bs+as))'],
            [{ length: 14, tradeComponent: TradeComponent.Volume }, 'pma(14, v)'],
            [
                { length: 14, barComponent: BarComponent.Typical, quoteComponent: QuoteComponent.Ask },
                'pma(14, hlc/3, a)',
            ],
            [
                {
                    length: 14,
                    barComponent: BarComponent.Open,
                    quoteComponent: QuoteComponent.Bid,
                    tradeComponent: TradeComponent.Volume,
                },
                'pma(14, o, b, v)',
            ],
        ];
        for (const [caseParams, expectedMnemonic] of mnemonicCases) {
            expect(projectedMovingAverageMnemonic(caseParams)).toBe(expectedMnemonic);
        }

        const indicator = ProjectedMovingAverage.default();
        const meta = indicator.metadata();
        expect(meta.identifier).toBe(IndicatorIdentifier.ProjectedMovingAverage);
        expect(meta.mnemonic).toBe('pma(20)');
        expect(meta.description).toBe('Projected moving average pma(20)');
        expect(meta.outputs.length).toBe(5);
        expect(meta.outputs[ProjectedMovingAverageOutput.Value]).toEqual({
            kind: ProjectedMovingAverageOutput.Value,
            shape: Shape.Scalar,
            mnemonic: 'pma(20)',
            description: 'Projected moving average pma(20)',
        });
        expect(meta.outputs[ProjectedMovingAverageOutput.Slope].mnemonic).toBe('pma-slope(20)');
        expect(meta.outputs[ProjectedMovingAverageOutput.Prediction].mnemonic).toBe('pma-pred(20)');
        expect(meta.outputs[ProjectedMovingAverageOutput.SlopePrediction].mnemonic).toBe(
            'pma-slope-pred(20)',
        );
        expect(meta.outputs[ProjectedMovingAverageOutput.Sma].mnemonic).toBe('pma-sma(20)');

        const desc = descriptorOf(IndicatorIdentifier.ProjectedMovingAverage);
        expect(desc).toBeDefined();
        expect(desc!.family).toBe('John Ehlers');
        expect(desc!.outputs.length).toBe(5);
        expect(desc!.outputs[0].role).toBe(Role.Smoother);
        expect(desc!.outputs[0].pane).toBe(Pane.Price);
        expect(desc!.outputs[1].role).toBe(Role.Oscillator);
        expect(desc!.outputs[1].pane).toBe(Pane.Own);
        expect(desc!.outputs[2].role).toBe(Role.Forecast);
        expect(desc!.outputs[2].pane).toBe(Pane.Price);
        expect(desc!.outputs[3].role).toBe(Role.Signal);
        expect(desc!.outputs[3].pane).toBe(Pane.Own);
        expect(desc!.outputs[4].role).toBe(Role.Smoother);
        expect(desc!.outputs[4].pane).toBe(Pane.Price);
    });

    it('handles entity updates, reset, NaN missing bars, invalid inputs, and factory creation', () => {
        for (const badLength of [0, 1, -2, 2.5, NaN, Infinity]) {
            expect(() => new ProjectedMovingAverage({ length: badLength })).toThrow();
        }

        const reference = ProjectedMovingAverage.default();
        const candidate = ProjectedMovingAverage.default();
        for (const price of testdata.testInput.slice(0, 80)) {
            reference.update(price);
            candidate.update(price);
        }

        const missing = candidate.update(NaN);
        expect(Number.isNaN(missing.pma)).toBeTrue();
        expect(Number.isNaN(missing.slope)).toBeTrue();
        expect(Number.isNaN(missing.prediction)).toBeTrue();
        expect(Number.isNaN(missing.slopePrediction)).toBeTrue();
        expect(Number.isNaN(missing.sma)).toBeTrue();

        expect(() => candidate.update(Infinity)).toThrow();
        expect(() => candidate.update(-Infinity)).toThrow();

        for (const price of testdata.testInput.slice(80)) {
            const want = reference.update(price);
            const got = candidate.update(price);
            expect(got.pma).toBeCloseTo(want.pma, 13);
        }

        candidate.reset();
        expect(candidate.isPrimed()).toBeFalse();
        expect(candidate.isPredictionPrimed()).toBeFalse();
        expect(candidate.isSlopePredictionPrimed()).toBeFalse();
        const replayed = testdata.testInput.map((price) => candidate.update(price).pma);
        assertSeriesMatch(replayed, testdata.expectedL20_PMA, 'reset_replay');

        const timestamp = new Date('2025-03-01T00:00:00Z');
        const barIndicator = new ProjectedMovingAverage({
            length: 5,
            barComponent: BarComponent.Median,
        });
        const directIndicator = new ProjectedMovingAverage({ length: 5 });
        for (let barIndex = 0; barIndex < 12; barIndex++) {
            const bar = new Bar();
            bar.time = timestamp;
            bar.open = testdata.testOpen[barIndex];
            bar.high = testdata.testHigh[barIndex];
            bar.low = testdata.testLow[barIndex];
            bar.close = testdata.testInput[barIndex];
            bar.volume = 1000.0;
            const barOutputs = barIndicator.updateBar(bar);
            const directOutputs = directIndicator.update(bar.median());
            expect(barOutputs.length).toBe(5);
            const gotScalar = barOutputs[0] as Scalar;
            if (Number.isNaN(directOutputs.pma)) {
                expect(Number.isNaN(gotScalar.value)).toBeTrue();
            } else {
                expect(gotScalar.value).toBeCloseTo(directOutputs.pma, 13);
            }
        }

        const entityIndicator = new ProjectedMovingAverage({ length: 2 });
        const scalarSample = new Scalar();
        scalarSample.time = timestamp;
        scalarSample.value = 100.0;
        expect(entityIndicator.updateScalar(scalarSample).length).toBe(5);

        const quoteSample = new Quote();
        quoteSample.time = timestamp;
        quoteSample.bidPrice = 101.0;
        quoteSample.askPrice = 103.0;
        quoteSample.bidSize = 10.0;
        quoteSample.askSize = 10.0;
        expect(entityIndicator.updateQuote(quoteSample).length).toBe(5);

        const tradeSample = new Trade();
        tradeSample.time = timestamp;
        tradeSample.price = 104.0;
        tradeSample.volume = 5.0;
        expect(entityIndicator.updateTrade(tradeSample).length).toBe(5);

        const fromFactory = createIndicator(IndicatorIdentifier.ProjectedMovingAverage, {});
        expect(fromFactory.metadata().mnemonic).toBe('pma(20)');
        expect(fromFactory.metadata().outputs.length).toBe(5);

        const customFactory = createIndicator(IndicatorIdentifier.ProjectedMovingAverage, {
            length: 14,
            barComponent: BarComponent.Median,
        });
        expect(customFactory.metadata().mnemonic).toBe('pma(14, hl/2)');

        for (const badPayload of [
            { length: 1 },
            { length: 20.5 },
            { length: null },
            { unknown: 1 },
        ]) {
            expect(() =>
                createIndicator(IndicatorIdentifier.ProjectedMovingAverage, badPayload),
            ).toThrow();
        }
    });
});
