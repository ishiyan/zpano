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
    DecompositionOutput,
    EmpiricalModeDecomposition,
    EmpiricalModeDecompositionOutput,
    EmpiricalModeDecompositionParams,
    defaultParams,
    empiricalModeDecompositionAveragePeakMnemonic,
    empiricalModeDecompositionAverageValleyMnemonic,
    empiricalModeDecompositionFractionAveragePeakMnemonic,
    empiricalModeDecompositionFractionAverageValleyMnemonic,
    empiricalModeDecompositionMnemonic,
    formatNumber,
} from './empirical-mode-decomposition';
import * as testdata from './testdata';

const FIXTURE_TOLERANCE = 5e-13;

interface ReferenceCase {
    readonly name: string;
    readonly params: EmpiricalModeDecompositionParams;
    readonly expectedTrend: readonly number[];
    readonly expectedAveragePeak: readonly number[];
    readonly expectedFractionPeak: readonly number[];
    readonly expectedAverageValley: readonly number[];
    readonly expectedFractionValley: readonly number[];
}

const REFERENCE_CASES: readonly ReferenceCase[] = [
    {
        name: 'P20_D0_5_F0_1',
        params: { period: 20, delta: 0.5, fraction: 0.1 },
        expectedTrend: testdata.expectedP20_D0_5_F0_1_TREND,
        expectedAveragePeak: testdata.expectedP20_D0_5_F0_1_AVGPEAK,
        expectedFractionPeak: testdata.expectedP20_D0_5_F0_1_FRACTALABGPEAK,
        expectedAverageValley: testdata.expectedP20_D0_5_F0_1_AVGVALLEY,
        expectedFractionValley: testdata.expectedP20_D0_5_F0_1_FRACTALAVHVALLEY,
    },
    {
        name: 'P20_D0_5_F0_25',
        params: { period: 20, delta: 0.5, fraction: 0.25 },
        expectedTrend: testdata.expectedP20_D0_5_F0_25_TREND,
        expectedAveragePeak: testdata.expectedP20_D0_5_F0_25_AVGPEAK,
        expectedFractionPeak: testdata.expectedP20_D0_5_F0_25_FRACTALABGPEAK,
        expectedAverageValley: testdata.expectedP20_D0_5_F0_25_AVGVALLEY,
        expectedFractionValley: testdata.expectedP20_D0_5_F0_25_FRACTALAVHVALLEY,
    },
    {
        name: 'P20_D0_1_F0_1',
        params: { period: 20, delta: 0.1, fraction: 0.1 },
        expectedTrend: testdata.expectedP20_D0_1_F0_1_TREND,
        expectedAveragePeak: testdata.expectedP20_D0_1_F0_1_AVGPEAK,
        expectedFractionPeak: testdata.expectedP20_D0_1_F0_1_FRACTALABGPEAK,
        expectedAverageValley: testdata.expectedP20_D0_1_F0_1_AVGVALLEY,
        expectedFractionValley: testdata.expectedP20_D0_1_F0_1_FRACTALAVHVALLEY,
    },
    {
        name: 'P20_D0_25_F0_1',
        params: { period: 20, delta: 0.25, fraction: 0.1 },
        expectedTrend: testdata.expectedP20_D0_25_F0_1_TREND,
        expectedAveragePeak: testdata.expectedP20_D0_25_F0_1_AVGPEAK,
        expectedFractionPeak: testdata.expectedP20_D0_25_F0_1_FRACTALABGPEAK,
        expectedAverageValley: testdata.expectedP20_D0_25_F0_1_AVGVALLEY,
        expectedFractionValley: testdata.expectedP20_D0_25_F0_1_FRACTALAVHVALLEY,
    },
    {
        name: 'P20_D1_F0_1',
        params: { period: 20, delta: 1.0, fraction: 0.1 },
        expectedTrend: testdata.expectedP20_D1_F0_1_TREND,
        expectedAveragePeak: testdata.expectedP20_D1_F0_1_AVGPEAK,
        expectedFractionPeak: testdata.expectedP20_D1_F0_1_FRACTALABGPEAK,
        expectedAverageValley: testdata.expectedP20_D1_F0_1_AVGVALLEY,
        expectedFractionValley: testdata.expectedP20_D1_F0_1_FRACTALAVHVALLEY,
    },
    {
        name: 'P3_D0_25_F0_1',
        params: { period: 3, delta: 0.25, fraction: 0.1 },
        expectedTrend: testdata.expectedP3_D0_25_F0_1_TREND,
        expectedAveragePeak: testdata.expectedP3_D0_25_F0_1_AVGPEAK,
        expectedFractionPeak: testdata.expectedP3_D0_25_F0_1_FRACTALABGPEAK,
        expectedAverageValley: testdata.expectedP3_D0_25_F0_1_AVGVALLEY,
        expectedFractionValley: testdata.expectedP3_D0_25_F0_1_FRACTALAVHVALLEY,
    },
    {
        name: 'P10_D0_5_F0_1',
        params: { period: 10, delta: 0.5, fraction: 0.1 },
        expectedTrend: testdata.expectedP10_D0_5_F0_1_TREND,
        expectedAveragePeak: testdata.expectedP10_D0_5_F0_1_AVGPEAK,
        expectedFractionPeak: testdata.expectedP10_D0_5_F0_1_FRACTALABGPEAK,
        expectedAverageValley: testdata.expectedP10_D0_5_F0_1_AVGVALLEY,
        expectedFractionValley: testdata.expectedP10_D0_5_F0_1_FRACTALAVHVALLEY,
    },
    {
        name: 'P21_D0_5_F0_1',
        params: { period: 21, delta: 0.5, fraction: 0.1 },
        expectedTrend: testdata.expectedP21_D0_5_F0_1_TREND,
        expectedAveragePeak: testdata.expectedP21_D0_5_F0_1_AVGPEAK,
        expectedFractionPeak: testdata.expectedP21_D0_5_F0_1_FRACTALABGPEAK,
        expectedAverageValley: testdata.expectedP21_D0_5_F0_1_AVGVALLEY,
        expectedFractionValley: testdata.expectedP21_D0_5_F0_1_FRACTALAVHVALLEY,
    },
    {
        name: 'P25_D0_5_F0_1',
        params: { period: 25, delta: 0.5, fraction: 0.1 },
        expectedTrend: testdata.expectedP25_D0_5_F0_1_TREND,
        expectedAveragePeak: testdata.expectedP25_D0_5_F0_1_AVGPEAK,
        expectedFractionPeak: testdata.expectedP25_D0_5_F0_1_FRACTALABGPEAK,
        expectedAverageValley: testdata.expectedP25_D0_5_F0_1_AVGVALLEY,
        expectedFractionValley: testdata.expectedP25_D0_5_F0_1_FRACTALAVHVALLEY,
    },
    {
        name: 'P40_D0_5_F0_1',
        params: { period: 40, delta: 0.5, fraction: 0.1 },
        expectedTrend: testdata.expectedP40_D0_5_F0_1_TREND,
        expectedAveragePeak: testdata.expectedP40_D0_5_F0_1_AVGPEAK,
        expectedFractionPeak: testdata.expectedP40_D0_5_F0_1_FRACTALABGPEAK,
        expectedAverageValley: testdata.expectedP40_D0_5_F0_1_AVGVALLEY,
        expectedFractionValley: testdata.expectedP40_D0_5_F0_1_FRACTALAVHVALLEY,
    },
    {
        name: 'P126_D0_5_F0_1',
        params: { period: 126, delta: 0.5, fraction: 0.1 },
        expectedTrend: testdata.expectedP126_D0_5_F0_1_TREND,
        expectedAveragePeak: testdata.expectedP126_D0_5_F0_1_AVGPEAK,
        expectedFractionPeak: testdata.expectedP126_D0_5_F0_1_FRACTALABGPEAK,
        expectedAverageValley: testdata.expectedP126_D0_5_F0_1_AVGVALLEY,
        expectedFractionValley: testdata.expectedP126_D0_5_F0_1_FRACTALAVHVALLEY,
    },
    {
        name: 'P127_D0_5_F0_1',
        params: { period: 127, delta: 0.5, fraction: 0.1 },
        expectedTrend: testdata.expectedP127_D0_5_F0_1_TREND,
        expectedAveragePeak: testdata.expectedP127_D0_5_F0_1_AVGPEAK,
        expectedFractionPeak: testdata.expectedP127_D0_5_F0_1_FRACTALABGPEAK,
        expectedAverageValley: testdata.expectedP127_D0_5_F0_1_AVGVALLEY,
        expectedFractionValley: testdata.expectedP127_D0_5_F0_1_FRACTALAVHVALLEY,
    },
    {
        name: 'P20_D0_5_F0',
        params: { period: 20, delta: 0.5, fraction: 0.0 },
        expectedTrend: testdata.expectedP20_D0_5_F0_TREND,
        expectedAveragePeak: testdata.expectedP20_D0_5_F0_AVGPEAK,
        expectedFractionPeak: testdata.expectedP20_D0_5_F0_FRACTALABGPEAK,
        expectedAverageValley: testdata.expectedP20_D0_5_F0_AVGVALLEY,
        expectedFractionValley: testdata.expectedP20_D0_5_F0_FRACTALAVHVALLEY,
    },
    {
        name: 'P20_D0_5_F1',
        params: { period: 20, delta: 0.5, fraction: 1.0 },
        expectedTrend: testdata.expectedP20_D0_5_F1_TREND,
        expectedAveragePeak: testdata.expectedP20_D0_5_F1_AVGPEAK,
        expectedFractionPeak: testdata.expectedP20_D0_5_F1_FRACTALABGPEAK,
        expectedAverageValley: testdata.expectedP20_D0_5_F1_AVGVALLEY,
        expectedFractionValley: testdata.expectedP20_D0_5_F1_FRACTALAVHVALLEY,
    },
    {
        name: 'P20_D0_01_F0_1',
        params: { period: 20, delta: 0.01, fraction: 0.1 },
        expectedTrend: testdata.expectedP20_D0_01_F0_1_TREND,
        expectedAveragePeak: testdata.expectedP20_D0_01_F0_1_AVGPEAK,
        expectedFractionPeak: testdata.expectedP20_D0_01_F0_1_FRACTALABGPEAK,
        expectedAverageValley: testdata.expectedP20_D0_01_F0_1_AVGVALLEY,
        expectedFractionValley: testdata.expectedP20_D0_01_F0_1_FRACTALAVHVALLEY,
    },
    {
        name: 'P4_D0_49_F0_1',
        params: { period: 4, delta: 0.49, fraction: 0.1 },
        expectedTrend: testdata.expectedP4_D0_49_F0_1_TREND,
        expectedAveragePeak: testdata.expectedP4_D0_49_F0_1_AVGPEAK,
        expectedFractionPeak: testdata.expectedP4_D0_49_F0_1_FRACTALABGPEAK,
        expectedAverageValley: testdata.expectedP4_D0_49_F0_1_AVGVALLEY,
        expectedFractionValley: testdata.expectedP4_D0_49_F0_1_FRACTALAVHVALLEY,
    },
];

function expectCloseOrNaN(
    actual: number,
    expected: number,
    tolerance: number,
    context: string,
): void {
    if (Number.isNaN(expected)) {
        expect(Number.isNaN(actual)).withContext(context).toBeTrue();
    } else {
        expect(Number.isNaN(actual)).withContext(context).toBeFalse();
        expect(Math.abs(actual - expected)).withContext(context).toBeLessThanOrEqual(tolerance);
    }
}

function expectOutputEqual(actual: DecompositionOutput, expected: DecompositionOutput): void {
    expectCloseOrNaN(actual.trend, expected.trend, 0, 'trend');
    expectCloseOrNaN(actual.averagePeak, expected.averagePeak, 0, 'averagePeak');
    expectCloseOrNaN(actual.fractionAveragePeak, expected.fractionAveragePeak, 0, 'fractionAveragePeak');
    expectCloseOrNaN(actual.averageValley, expected.averageValley, 0, 'averageValley');
    expectCloseOrNaN(actual.fractionAverageValley, expected.fractionAverageValley, 0, 'fractionAverageValley');
}

describe('EmpiricalModeDecomposition', () => {
    for (const tc of REFERENCE_CASES) {
        it(`matches reference fixture ${tc.name}`, () => {
            const indicator = new EmpiricalModeDecomposition(tc.params);
            const expectedWarmup = Math.max(2 * (tc.params.period ?? 20), 50) - 1;
            expect(indicator.warmupBars).toBe(expectedWarmup);
            for (let index = 0; index < testdata.testInput.length; index += 1) {
                const computed = indicator.update(testdata.testInput[index]);
                expectCloseOrNaN(computed.trend, tc.expectedTrend[index], FIXTURE_TOLERANCE, `${tc.name} trend[${index}]`);
                expectCloseOrNaN(computed.averagePeak, tc.expectedAveragePeak[index], FIXTURE_TOLERANCE, `${tc.name} averagePeak[${index}]`);
                expectCloseOrNaN(computed.fractionAveragePeak, tc.expectedFractionPeak[index], FIXTURE_TOLERANCE, `${tc.name} fractionPeak[${index}]`);
                expectCloseOrNaN(computed.averageValley, tc.expectedAverageValley[index], FIXTURE_TOLERANCE, `${tc.name} averageValley[${index}]`);
                expectCloseOrNaN(computed.fractionAverageValley, tc.expectedFractionValley[index], FIXTURE_TOLERANCE, `${tc.name} fractionValley[${index}]`);
                expect(indicator.isPrimed()).toBe(index >= expectedWarmup);
            }
        });
    }

    it('validates parameters strictly', () => {
        const invalidCases: unknown[] = [
            { period: 2 },
            { period: 0 },
            { period: -5 },
            { period: 20.5 },
            { period: true },
            { period: 20, delta: 0 },
            { period: 20, delta: -0.1 },
            { period: 20, delta: 2.5 },
            { period: 20, delta: 1e-30 },
            { period: 20, delta: Number.NaN },
            { period: 20, delta: Number.POSITIVE_INFINITY },
            { period: 20, fraction: -0.01 },
            { period: 20, fraction: 1.01 },
            { period: 20, fraction: Number.NaN },
            { period: null },
            { unknownKey: 1 },
        ];
        for (const invalid of invalidCases) {
            expect(() => new EmpiricalModeDecomposition(invalid as EmpiricalModeDecompositionParams)).toThrow();
        }
    });

    it('skips NaN samples without mutating state and resets cleanly', () => {
        const baseline = EmpiricalModeDecomposition.default();
        const tested = EmpiricalModeDecomposition.fromParams();
        for (let index = 0; index < 60; index += 1) {
            const want = baseline.update(testdata.testInput[index]);
            const got = tested.update(testdata.testInput[index]);
            expectOutputEqual(got, want);
            if (index === 0 || index === 1 || index === 15 || index === 49) {
                const previousOutput = tested.output;
                const previousState = tested.state;
                const skipped = tested.update(Number.NaN);
                expect(Number.isNaN(skipped.trend)).toBeTrue();
                expect(Number.isNaN(skipped.averagePeak)).toBeTrue();
                expectOutputEqual(tested.output, previousOutput);
                expect(tested.state).toEqual(previousState);
                expect(() => tested.update(Number.POSITIVE_INFINITY)).toThrow();
                expectOutputEqual(tested.output, previousOutput);
                expect(tested.state).toEqual(previousState);
            }
        }
        tested.reset();
        expect(tested.isPrimed()).toBeFalse();
        expect(tested.samplesSeen).toBe(0);
        for (let index = 0; index < 60; index += 1) {
            tested.update(testdata.testInput[index]);
        }
        expectOutputEqual(tested.output, baseline.output);
    });

    it('builds mnemonics, metadata, descriptors, and routes entities and factory', () => {
        expect(formatNumber(-0)).toBe('0');
        expect(empiricalModeDecompositionMnemonic()).toBe('emd(20, 0.5, 0.1)');
        expect(empiricalModeDecompositionAveragePeakMnemonic()).toBe('emd-avgpeak(20, 0.5, 0.1)');
        expect(empiricalModeDecompositionFractionAveragePeakMnemonic()).toBe('emd-fpeak(20, 0.5, 0.1)');
        expect(empiricalModeDecompositionAverageValleyMnemonic()).toBe('emd-avgvalley(20, 0.5, 0.1)');
        expect(empiricalModeDecompositionFractionAverageValleyMnemonic()).toBe('emd-fvalley(20, 0.5, 0.1)');
        expect(
            empiricalModeDecompositionMnemonic({
                barComponent: DefaultBarComponent,
                quoteComponent: DefaultQuoteComponent,
                tradeComponent: DefaultTradeComponent,
            }),
        ).toBe('emd(20, 0.5, 0.1)');
        expect(empiricalModeDecompositionMnemonic({ barComponent: BarComponent.Median })).toBe('emd(20, 0.5, 0.1, hl/2)');
        expect(empiricalModeDecompositionMnemonic({ quoteComponent: QuoteComponent.Bid })).toBe('emd(20, 0.5, 0.1, b)');
        expect(empiricalModeDecompositionMnemonic({ tradeComponent: TradeComponent.Volume })).toBe('emd(20, 0.5, 0.1, v)');
        expect(
            empiricalModeDecompositionMnemonic({
                barComponent: BarComponent.Open,
                quoteComponent: QuoteComponent.Ask,
            }),
        ).toBe('emd(20, 0.5, 0.1, o, a)');
        expect(
            empiricalModeDecompositionMnemonic({
                barComponent: BarComponent.High,
                quoteComponent: QuoteComponent.Weighted,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('emd(20, 0.5, 0.1, h, (bbs+aas)/(bs+as), v)');

        const indicator = createIndicator(IndicatorIdentifier.EmpiricalModeDecomposition, defaultParams());
        const meta = indicator.metadata();
        expect(meta.identifier).toBe(IndicatorIdentifier.EmpiricalModeDecomposition);
        expect(meta.mnemonic).toBe('emd(20, 0.5, 0.1)');
        expect(meta.outputs.length).toBe(5);
        expect(meta.outputs[EmpiricalModeDecompositionOutput.Trend].shape).toBe(Shape.Scalar);
        expect(meta.outputs[EmpiricalModeDecompositionOutput.Trend].mnemonic).toBe('emd(20, 0.5, 0.1)');
        expect(meta.outputs[EmpiricalModeDecompositionOutput.AveragePeak].mnemonic).toBe('emd-avgpeak(20, 0.5, 0.1)');
        expect(meta.outputs[EmpiricalModeDecompositionOutput.FractionAveragePeak].mnemonic).toBe('emd-fpeak(20, 0.5, 0.1)');
        expect(meta.outputs[EmpiricalModeDecompositionOutput.AverageValley].mnemonic).toBe('emd-avgvalley(20, 0.5, 0.1)');
        expect(meta.outputs[EmpiricalModeDecompositionOutput.FractionAverageValley].mnemonic).toBe('emd-fvalley(20, 0.5, 0.1)');

        const descriptor = descriptorOf(IndicatorIdentifier.EmpiricalModeDecomposition);
        expect(descriptor).toBeDefined();
        expect(descriptor!.family).toBe('John Ehlers');
        expect(descriptor!.adaptivity).toBe(Adaptivity.Static);
        expect(descriptor!.inputRequirement).toBe(InputRequirement.ScalarInput);
        expect(descriptor!.volumeUsage).toBe(VolumeUsage.NoVolume);
        expect(descriptor!.outputs[0].role).toBe(Role.Oscillator);
        expect(descriptor!.outputs[1].role).toBe(Role.Envelope);
        expect(descriptor!.outputs[1].pane).toBe(Pane.Own);

        const now = new Date('2026-01-01T00:00:00Z');
        const bar = new Bar({ time: now, open: 100, high: 110, low: 90, close: 105, volume: 100 });
        expect(indicator.updateBar(bar).length).toBe(5);
        const quote = new Quote({ time: now, bidPrice: 99, askPrice: 101, bidSize: 10, askSize: 10 });
        expect(indicator.updateQuote(quote).length).toBe(5);
        const trade = new Trade({ time: now, price: 102, volume: 5 });
        expect(indicator.updateTrade(trade).length).toBe(5);
        const scalar = new Scalar({ time: now, value: 103 });
        expect(indicator.updateScalar(scalar).length).toBe(5);
           const barIndicator = new EmpiricalModeDecomposition({ barComponent: BarComponent.Median });
        const scalarIndicator = EmpiricalModeDecomposition.default();
        for (let index = 0; index < testdata.testInput.length; index += 1) {
            const ohlcBar = new Bar({
                time: now,
                open: testdata.testOpen[index],
                high: testdata.testHigh[index],
                low: testdata.testLow[index],
                close: testdata.testInput[index],
                volume: 1000,
            });
            const barOutputs = barIndicator.updateBar(ohlcBar);
            const medianOutputs = scalarIndicator.update(0.5 * (testdata.testHigh[index] + testdata.testLow[index]));
            expectCloseOrNaN((barOutputs[0] as Scalar).value, medianOutputs.trend, 1e-14, `median_bar[${index}]`);
        }
    });
});
