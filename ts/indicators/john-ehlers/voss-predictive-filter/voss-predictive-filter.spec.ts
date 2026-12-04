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
    VossPredictiveFilter,
    VossPredictiveFilterOutput,
    VossPredictiveFilterParams,
    defaultParams,
    formatNumber,
    vossPredictiveFilterBandpassMnemonic,
    vossPredictiveFilterMnemonic,
} from './voss-predictive-filter';
import * as testdata from './testdata';

const FIXTURE_TOLERANCE = 1e-13;

interface ReferenceCase {
    readonly name: string;
    readonly params: VossPredictiveFilterParams;
    readonly expectedVoss: readonly number[];
    readonly expectedBandpass: readonly number[];
}

const REFERENCE_CASES: readonly ReferenceCase[] = [
    {
        name: 'P20_PR3_B0_25',
        params: { period: 20, predict: 3, bandwidth: 0.25 },
        expectedVoss: testdata.expectedP20_PR3_B0_25_VOSS,
        expectedBandpass: testdata.expectedP20_PR3_B0_25_BPF,
    },
    {
        name: 'P20_PR1_B0_25',
        params: { period: 20, predict: 1, bandwidth: 0.25 },
        expectedVoss: testdata.expectedP20_PR1_B0_25_VOSS,
        expectedBandpass: testdata.expectedP20_PR1_B0_25_BPF,
    },
    {
        name: 'P20_PR2_B0_25',
        params: { period: 20, predict: 2, bandwidth: 0.25 },
        expectedVoss: testdata.expectedP20_PR2_B0_25_VOSS,
        expectedBandpass: testdata.expectedP20_PR2_B0_25_BPF,
    },
    {
        name: 'P10_PR1_B0_25',
        params: { period: 10, predict: 1, bandwidth: 0.25 },
        expectedVoss: testdata.expectedP10_PR1_B0_25_VOSS,
        expectedBandpass: testdata.expectedP10_PR1_B0_25_BPF,
    },
    {
        name: 'P10_PR3_B0_25',
        params: { period: 10, predict: 3, bandwidth: 0.25 },
        expectedVoss: testdata.expectedP10_PR3_B0_25_VOSS,
        expectedBandpass: testdata.expectedP10_PR3_B0_25_BPF,
    },
    {
        name: 'P14_PR1_B0_25',
        params: { period: 14, predict: 1, bandwidth: 0.25 },
        expectedVoss: testdata.expectedP14_PR1_B0_25_VOSS,
        expectedBandpass: testdata.expectedP14_PR1_B0_25_BPF,
    },
    {
        name: 'P14_PR3_B0_25',
        params: { period: 14, predict: 3, bandwidth: 0.25 },
        expectedVoss: testdata.expectedP14_PR3_B0_25_VOSS,
        expectedBandpass: testdata.expectedP14_PR3_B0_25_BPF,
    },
    {
        name: 'P30_PR1_B0_25',
        params: { period: 30, predict: 1, bandwidth: 0.25 },
        expectedVoss: testdata.expectedP30_PR1_B0_25_VOSS,
        expectedBandpass: testdata.expectedP30_PR1_B0_25_BPF,
    },
    {
        name: 'P30_PR3_B0_25',
        params: { period: 30, predict: 3, bandwidth: 0.25 },
        expectedVoss: testdata.expectedP30_PR3_B0_25_VOSS,
        expectedBandpass: testdata.expectedP30_PR3_B0_25_BPF,
    },
    {
        name: 'P48_PR1_B0_25',
        params: { period: 48, predict: 1, bandwidth: 0.25 },
        expectedVoss: testdata.expectedP48_PR1_B0_25_VOSS,
        expectedBandpass: testdata.expectedP48_PR1_B0_25_BPF,
    },
    {
        name: 'P48_PR3_B0_25',
        params: { period: 48, predict: 3, bandwidth: 0.25 },
        expectedVoss: testdata.expectedP48_PR3_B0_25_VOSS,
        expectedBandpass: testdata.expectedP48_PR3_B0_25_BPF,
    },
    {
        name: 'P3_PR1_B0_25',
        params: { period: 3, predict: 1, bandwidth: 0.25 },
        expectedVoss: testdata.expectedP3_PR1_B0_25_VOSS,
        expectedBandpass: testdata.expectedP3_PR1_B0_25_BPF,
    },
    {
        name: 'P20_PR3_B0_1',
        params: { period: 20, predict: 3, bandwidth: 0.1 },
        expectedVoss: testdata.expectedP20_PR3_B0_1_VOSS,
        expectedBandpass: testdata.expectedP20_PR3_B0_1_BPF,
    },
    {
        name: 'P20_PR3_B0_5',
        params: { period: 20, predict: 3, bandwidth: 0.5 },
        expectedVoss: testdata.expectedP20_PR3_B0_5_VOSS,
        expectedBandpass: testdata.expectedP20_PR3_B0_5_BPF,
    },
    {
        name: 'P20_PR3_B0_7',
        params: { period: 20, predict: 3, bandwidth: 0.7 },
        expectedVoss: testdata.expectedP20_PR3_B0_7_VOSS,
        expectedBandpass: testdata.expectedP20_PR3_B0_7_BPF,
    },
    {
        name: 'P20_PR0_B0_25',
        params: { period: 20, predict: 0, bandwidth: 0.25 },
        expectedVoss: testdata.expectedP20_PR0_B0_25_VOSS,
        expectedBandpass: testdata.expectedP20_PR0_B0_25_BPF,
    },
    {
        name: 'P20_PR4_B0_25',
        params: { period: 20, predict: 4, bandwidth: 0.25 },
        expectedVoss: testdata.expectedP20_PR4_B0_25_VOSS,
        expectedBandpass: testdata.expectedP20_PR4_B0_25_BPF,
    },
    {
        name: 'P20_PR8_B0_25',
        params: { period: 20, predict: 8, bandwidth: 0.25 },
        expectedVoss: testdata.expectedP20_PR8_B0_25_VOSS,
        expectedBandpass: testdata.expectedP20_PR8_B0_25_BPF,
    },
    {
        name: 'P126_PR3_B0_25',
        params: { period: 126, predict: 3, bandwidth: 0.25 },
        expectedVoss: testdata.expectedP126_PR3_B0_25_VOSS,
        expectedBandpass: testdata.expectedP126_PR3_B0_25_BPF,
    },
    {
        name: 'P252_PR3_B0_25',
        params: { period: 252, predict: 3, bandwidth: 0.25 },
        expectedVoss: testdata.expectedP252_PR3_B0_25_VOSS,
        expectedBandpass: testdata.expectedP252_PR3_B0_25_BPF,
    },
];

function assertCloseOrNaN(
    actual: number,
    expected: number,
    barIndex: number,
    label: string,
): void {
    if (Number.isNaN(expected)) {
        expect(Number.isNaN(actual)).withContext(`${label} bar ${barIndex}`).toBeTrue();
        return;
    }
    expect(Number.isNaN(actual)).withContext(`${label} bar ${barIndex}`).toBeFalse();
    const allowed = Math.max(FIXTURE_TOLERANCE, FIXTURE_TOLERANCE * Math.abs(expected));
    expect(Math.abs(actual - expected))
        .withContext(`${label} bar ${barIndex}: expected ${expected}, got ${actual}`)
        .toBeLessThanOrEqual(allowed);
}

describe('VossPredictiveFilter', () => {
    it('matches all 20 reference cases across 252 bars', () => {
        expect(REFERENCE_CASES.length).toBe(20);
        expect(testdata.testInput.length).toBe(252);

        for (const testCase of REFERENCE_CASES) {
            const indicator = new VossPredictiveFilter(testCase.params);
            const expectedPredict = testCase.params.predict ?? 3;
            expect(indicator.warmupBars).toBe(5);
            expect(indicator.order).toBe(3 * expectedPredict);

            for (let barIndex = 0; barIndex < testdata.testInput.length; barIndex += 1) {
                const computed = indicator.update(testdata.testInput[barIndex]);
                expect(indicator.isPrimed()).toBe(barIndex >= 5);
                assertCloseOrNaN(
                    computed.voss,
                    testCase.expectedVoss[barIndex],
                    barIndex,
                    `${testCase.name}.voss`,
                );
                assertCloseOrNaN(
                    computed.bandpass,
                    testCase.expectedBandpass[barIndex],
                    barIndex,
                    `${testCase.name}.bandpass`,
                );
                assertCloseOrNaN(
                    indicator.voss,
                    testCase.expectedVoss[barIndex],
                    barIndex,
                    `${testCase.name}.getter.voss`,
                );
                assertCloseOrNaN(
                    indicator.bandpass,
                    testCase.expectedBandpass[barIndex],
                    barIndex,
                    `${testCase.name}.getter.bandpass`,
                );
            }
        }
    });

    it('formats mnemonics, metadata, and descriptor accurately', () => {
        expect(formatNumber(-0)).toBe('0');
        expect(vossPredictiveFilterMnemonic(defaultParams())).toBe('voss(20, 3, 0.25)');
        expect(vossPredictiveFilterBandpassMnemonic(defaultParams())).toBe('voss-bpf(20, 3, 0.25)');

        expect(
            vossPredictiveFilterMnemonic({
                period: 20,
                predict: 3,
                bandwidth: 0.25,
                barComponent: BarComponent.Median,
            }),
        ).toBe('voss(20, 3, 0.25, hl/2)');
        expect(
            vossPredictiveFilterMnemonic({
                period: 20,
                predict: 3,
                bandwidth: 0.25,
                quoteComponent: QuoteComponent.Bid,
            }),
        ).toBe('voss(20, 3, 0.25, b)');
        expect(
            vossPredictiveFilterMnemonic({
                period: 20,
                predict: 3,
                bandwidth: 0.25,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('voss(20, 3, 0.25, v)');
        expect(
            vossPredictiveFilterMnemonic({
                period: 20,
                predict: 3,
                bandwidth: 0.25,
                barComponent: BarComponent.Median,
                quoteComponent: QuoteComponent.Bid,
            }),
        ).toBe('voss(20, 3, 0.25, hl/2, b)');
        expect(
            vossPredictiveFilterMnemonic({
                period: 20,
                predict: 3,
                bandwidth: 0.25,
                barComponent: BarComponent.Median,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('voss(20, 3, 0.25, hl/2, v)');
        expect(
            vossPredictiveFilterMnemonic({
                period: 14,
                predict: 1,
                bandwidth: 0.5,
                quoteComponent: QuoteComponent.Bid,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('voss(14, 1, 0.5, b, v)');
        expect(
            vossPredictiveFilterBandpassMnemonic({
                period: 14,
                predict: 1,
                bandwidth: 0.5,
                barComponent: BarComponent.Typical,
                quoteComponent: QuoteComponent.Ask,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('voss-bpf(14, 1, 0.5, hlc/3, a, v)');

        const indicator = VossPredictiveFilter.default();
        const meta = indicator.metadata();
        expect(meta.identifier).toBe(IndicatorIdentifier.VossPredictiveFilter);
        expect(meta.mnemonic).toBe('voss(20, 3, 0.25)');
        expect(meta.description).toBe('Voss predictive filter voss(20, 3, 0.25)');
        expect(meta.outputs.length).toBe(2);
        expect(meta.outputs[VossPredictiveFilterOutput.Voss]).toEqual({
            kind: VossPredictiveFilterOutput.Voss,
            shape: Shape.Scalar,
            mnemonic: 'voss(20, 3, 0.25)',
            description: 'Voss predictive filter voss(20, 3, 0.25)',
        });
        expect(meta.outputs[VossPredictiveFilterOutput.Bandpass]).toEqual({
            kind: VossPredictiveFilterOutput.Bandpass,
            shape: Shape.Scalar,
            mnemonic: 'voss-bpf(20, 3, 0.25)',
            description: 'Voss predictive filter bandpass voss-bpf(20, 3, 0.25)',
        });

        const descriptor = descriptorOf(IndicatorIdentifier.VossPredictiveFilter);
        expect(descriptor).toBeDefined();
        expect(descriptor?.family).toBe('John Ehlers');
        expect(descriptor?.adaptivity).toBe(Adaptivity.Static);
        expect(descriptor?.inputRequirement).toBe(InputRequirement.ScalarInput);
        expect(descriptor?.volumeUsage).toBe(VolumeUsage.NoVolume);
        expect(descriptor?.outputs).toEqual([
            { kind: VossPredictiveFilterOutput.Voss, shape: Shape.Scalar, role: Role.Oscillator, pane: Pane.Own },
            { kind: VossPredictiveFilterOutput.Bandpass, shape: Shape.Scalar, role: Role.Signal, pane: Pane.Own },
        ]);
    });

    it('validates parameters, NaN skip, overflow atomicity, reset, entities, and factory', () => {
        for (const bad of [
            null as unknown as VossPredictiveFilterParams,
            [] as unknown as VossPredictiveFilterParams,
            { period: 0 },
            { period: 2 },
            { period: -4 },
            { period: 20.5 },
            { predict: -1 },
            { predict: 1.5 },
            { predict: 1_000_001 },
            { bandwidth: 0.0 },
            { bandwidth: -0.25 },
            { period: 20, bandwidth: 5.0 },
            { bandwidth: Number.NaN },
            { bandwidth: Number.POSITIVE_INFINITY },
            { bandwidth: 1e-20 },
            { unknown: 1 } as unknown as VossPredictiveFilterParams,
            { period: null as unknown as number },
        ]) {
            expect(() => new VossPredictiveFilter(bad)).toThrow();
        }

        const reference = VossPredictiveFilter.default();
        const candidate = VossPredictiveFilter.default();
        for (let barIndex = 0; barIndex < 25; barIndex += 1) {
            reference.update(testdata.testInput[barIndex]);
            candidate.update(testdata.testInput[barIndex]);
        }

        const stateBefore = candidate.state;
        const missing = candidate.update(Number.NaN);
        expect(Number.isNaN(missing.voss)).toBeTrue();
        expect(Number.isNaN(missing.bandpass)).toBeTrue();
        expect(candidate.state).toEqual(stateBefore);

        for (const invalid of [
            Number.POSITIVE_INFINITY,
            Number.NEGATIVE_INFINITY,
            true as unknown as number,
        ]) {
            expect(() => candidate.update(invalid)).toThrow();
            expect(candidate.state).toEqual(stateBefore);
        }

        for (let barIndex = 25; barIndex < testdata.testInput.length; barIndex += 1) {
            expect(candidate.update(testdata.testInput[barIndex])).toEqual(
                reference.update(testdata.testInput[barIndex]),
            );
        }

        const overflow = VossPredictiveFilter.default();
        for (let barIndex = 0; barIndex < 5; barIndex += 1) {
            overflow.update(-1e308);
        }
        expect(() => overflow.update(1e308)).toThrow();
        expect(overflow.samplesSeen).toBe(5);
        expect(overflow.isPrimed()).toBeFalse();

        candidate.reset();
        expect(candidate.isPrimed()).toBeFalse();
        expect(candidate.samplesSeen).toBe(0);
        for (let barIndex = 0; barIndex < testdata.testInput.length; barIndex += 1) {
            const replayed = candidate.update(testdata.testInput[barIndex]);
            assertCloseOrNaN(
                replayed.voss,
                testdata.expectedP20_PR3_B0_25_VOSS[barIndex],
                barIndex,
                'reset.voss',
            );
            assertCloseOrNaN(
                replayed.bandpass,
                testdata.expectedP20_PR3_B0_25_BPF[barIndex],
                barIndex,
                'reset.bandpass',
            );
        }

        const barIndicator = new VossPredictiveFilter({
            period: 20,
            predict: 3,
            bandwidth: 0.25,
            barComponent: BarComponent.Median,
        });
        const directIndicator = VossPredictiveFilter.default();
        for (let barIndex = 0; barIndex < 20; barIndex += 1) {
            const barSample = new Bar();
            barSample.time = new Date(Date.UTC(2026, 0, 1, 0, barIndex));
            barSample.open = testdata.testOpen[barIndex];
            barSample.high = testdata.testHigh[barIndex];
            barSample.low = testdata.testLow[barIndex];
            barSample.close = testdata.testInput[barIndex];
            barSample.volume = 1000.0;

            const barOutputs = barIndicator.updateBar(barSample);
            const directOutputs = directIndicator.update(barSample.median());
            expect(barOutputs.length).toBe(2);
            assertCloseOrNaN(
                (barOutputs[0] as Scalar).value,
                directOutputs.voss,
                barIndex,
                'bar.voss',
            );
            assertCloseOrNaN(
                (barOutputs[1] as Scalar).value,
                directOutputs.bandpass,
                barIndex,
                'bar.bandpass',
            );
        }

        const entityIndicator = VossPredictiveFilter.default();
        const scalarSample = new Scalar();
        scalarSample.time = new Date(Date.UTC(2026, 0, 1));
        scalarSample.value = 100.0;
        expect(entityIndicator.updateScalar(scalarSample).length).toBe(2);

        const quoteSample = new Quote();
        quoteSample.time = new Date(Date.UTC(2026, 0, 1));
        quoteSample.bidPrice = 99.0;
        quoteSample.askPrice = 101.0;
        quoteSample.bidSize = 10.0;
        quoteSample.askSize = 10.0;
        expect(entityIndicator.updateQuote(quoteSample).length).toBe(2);

        const tradeSample = new Trade();
        tradeSample.time = new Date(Date.UTC(2026, 0, 1));
        tradeSample.price = 102.0;
        tradeSample.volume = 5.0;
        expect(entityIndicator.updateTrade(tradeSample).length).toBe(2);

        const factoryDefault = createIndicator(IndicatorIdentifier.VossPredictiveFilter, {});
        expect(factoryDefault.metadata().mnemonic).toBe('voss(20, 3, 0.25)');

        const factoryCustom = createIndicator(IndicatorIdentifier.VossPredictiveFilter, {
            period: 14,
            predict: 1,
            bandwidth: 0.5,
            barComponent: BarComponent.Median,
        });
        expect(factoryCustom.metadata().mnemonic).toBe('voss(14, 1, 0.5, hl/2)');

        expect(() =>
            createIndicator(IndicatorIdentifier.VossPredictiveFilter, { unknown: 1 }),
        ).toThrow();
    });
});
