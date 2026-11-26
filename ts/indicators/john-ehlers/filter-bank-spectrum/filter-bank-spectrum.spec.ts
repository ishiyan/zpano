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
import { Heatmap } from '../../core/outputs/heatmap';
import { Shape } from '../../core/outputs/shape/shape';
import { Pane } from '../../core/pane';
import { Role } from '../../core/role';
import { VolumeUsage } from '../../core/volume-usage';
import { createIndicator } from '../../factory/factory';
import {
    FilterBankSpectrum,
    FilterBankSpectrumOutput,
    FilterBankSpectrumParams,
    SpectrumOutput,
    defaultParams,
    filterBankSpectrumCosineMnemonic,
    filterBankSpectrumDominantCycleMnemonic,
    filterBankSpectrumMnemonic,
    filterBankSpectrumSineMnemonic,
} from './filter-bank-spectrum';
import * as testdata from './testdata';

const HEATMAP_TOLERANCE = 3e-10;
const EXTENDED_BANK_HEATMAP_TOLERANCE = 1e-9;
const SCALAR_TOLERANCE = 3e-11;
const EXACT_TOLERANCE = 1e-13;

interface ReferenceCase {
    readonly name: string;
    readonly params: FilterBankSpectrumParams;
    readonly expectedHeatmap: readonly (readonly number[])[];
    readonly expectedMin: readonly number[];
    readonly expectedMax: readonly number[];
    readonly expectedDC: readonly number[];
    readonly expectedSine: readonly number[];
    readonly expectedCosine: readonly number[];
}

const REFERENCE_CASES: readonly ReferenceCase[] = [
    {
        name: 'P8_Q50_C10_HP40_M10_B0_15',
        params: { minPeriod: 8, maxPeriod: 50, centroidMinPeriod: 10, highpassPeriod: 40, medianLength: 10, bandwidth: 0.15 },
        expectedHeatmap: testdata.expectedP8_Q50_C10_HP40_M10_B0_15_HEATMAP,
        expectedMin: testdata.expectedP8_Q50_C10_HP40_M10_B0_15_MIN,
        expectedMax: testdata.expectedP8_Q50_C10_HP40_M10_B0_15_MAX,
        expectedDC: testdata.expectedP8_Q50_C10_HP40_M10_B0_15_DOMINANT_CYCLE,
        expectedSine: testdata.expectedP8_Q50_C10_HP40_M10_B0_15_SINE,
        expectedCosine: testdata.expectedP8_Q50_C10_HP40_M10_B0_15_COSINE,
    },
    {
        name: 'P8_Q50_C8_HP40_M10_B0_15',
        params: { minPeriod: 8, maxPeriod: 50, centroidMinPeriod: 8, highpassPeriod: 40, medianLength: 10, bandwidth: 0.15 },
        expectedHeatmap: testdata.expectedP8_Q50_C8_HP40_M10_B0_15_HEATMAP,
        expectedMin: testdata.expectedP8_Q50_C8_HP40_M10_B0_15_MIN,
        expectedMax: testdata.expectedP8_Q50_C8_HP40_M10_B0_15_MAX,
        expectedDC: testdata.expectedP8_Q50_C8_HP40_M10_B0_15_DOMINANT_CYCLE,
        expectedSine: testdata.expectedP8_Q50_C8_HP40_M10_B0_15_SINE,
        expectedCosine: testdata.expectedP8_Q50_C8_HP40_M10_B0_15_COSINE,
    },
    {
        name: 'P8_Q50_C10_HP40_M1_B0_15',
        params: { minPeriod: 8, maxPeriod: 50, centroidMinPeriod: 10, highpassPeriod: 40, medianLength: 1, bandwidth: 0.15 },
        expectedHeatmap: testdata.expectedP8_Q50_C10_HP40_M1_B0_15_HEATMAP,
        expectedMin: testdata.expectedP8_Q50_C10_HP40_M1_B0_15_MIN,
        expectedMax: testdata.expectedP8_Q50_C10_HP40_M1_B0_15_MAX,
        expectedDC: testdata.expectedP8_Q50_C10_HP40_M1_B0_15_DOMINANT_CYCLE,
        expectedSine: testdata.expectedP8_Q50_C10_HP40_M1_B0_15_SINE,
        expectedCosine: testdata.expectedP8_Q50_C10_HP40_M1_B0_15_COSINE,
    },
    {
        name: 'P8_Q50_C10_HP40_M5_B0_15',
        params: { minPeriod: 8, maxPeriod: 50, centroidMinPeriod: 10, highpassPeriod: 40, medianLength: 5, bandwidth: 0.15 },
        expectedHeatmap: testdata.expectedP8_Q50_C10_HP40_M5_B0_15_HEATMAP,
        expectedMin: testdata.expectedP8_Q50_C10_HP40_M5_B0_15_MIN,
        expectedMax: testdata.expectedP8_Q50_C10_HP40_M5_B0_15_MAX,
        expectedDC: testdata.expectedP8_Q50_C10_HP40_M5_B0_15_DOMINANT_CYCLE,
        expectedSine: testdata.expectedP8_Q50_C10_HP40_M5_B0_15_SINE,
        expectedCosine: testdata.expectedP8_Q50_C10_HP40_M5_B0_15_COSINE,
    },
    {
        name: 'P8_Q50_C10_HP40_M20_B0_15',
        params: { minPeriod: 8, maxPeriod: 50, centroidMinPeriod: 10, highpassPeriod: 40, medianLength: 20, bandwidth: 0.15 },
        expectedHeatmap: testdata.expectedP8_Q50_C10_HP40_M20_B0_15_HEATMAP,
        expectedMin: testdata.expectedP8_Q50_C10_HP40_M20_B0_15_MIN,
        expectedMax: testdata.expectedP8_Q50_C10_HP40_M20_B0_15_MAX,
        expectedDC: testdata.expectedP8_Q50_C10_HP40_M20_B0_15_DOMINANT_CYCLE,
        expectedSine: testdata.expectedP8_Q50_C10_HP40_M20_B0_15_SINE,
        expectedCosine: testdata.expectedP8_Q50_C10_HP40_M20_B0_15_COSINE,
    },
    {
        name: 'P8_Q50_C10_HP40_M10_B0_1',
        params: { minPeriod: 8, maxPeriod: 50, centroidMinPeriod: 10, highpassPeriod: 40, medianLength: 10, bandwidth: 0.1 },
        expectedHeatmap: testdata.expectedP8_Q50_C10_HP40_M10_B0_1_HEATMAP,
        expectedMin: testdata.expectedP8_Q50_C10_HP40_M10_B0_1_MIN,
        expectedMax: testdata.expectedP8_Q50_C10_HP40_M10_B0_1_MAX,
        expectedDC: testdata.expectedP8_Q50_C10_HP40_M10_B0_1_DOMINANT_CYCLE,
        expectedSine: testdata.expectedP8_Q50_C10_HP40_M10_B0_1_SINE,
        expectedCosine: testdata.expectedP8_Q50_C10_HP40_M10_B0_1_COSINE,
    },
    {
        name: 'P8_Q50_C10_HP40_M10_B0_25',
        params: { minPeriod: 8, maxPeriod: 50, centroidMinPeriod: 10, highpassPeriod: 40, medianLength: 10, bandwidth: 0.25 },
        expectedHeatmap: testdata.expectedP8_Q50_C10_HP40_M10_B0_25_HEATMAP,
        expectedMin: testdata.expectedP8_Q50_C10_HP40_M10_B0_25_MIN,
        expectedMax: testdata.expectedP8_Q50_C10_HP40_M10_B0_25_MAX,
        expectedDC: testdata.expectedP8_Q50_C10_HP40_M10_B0_25_DOMINANT_CYCLE,
        expectedSine: testdata.expectedP8_Q50_C10_HP40_M10_B0_25_SINE,
        expectedCosine: testdata.expectedP8_Q50_C10_HP40_M10_B0_25_COSINE,
    },
    {
        name: 'P8_Q50_C10_HP20_M10_B0_15',
        params: { minPeriod: 8, maxPeriod: 50, centroidMinPeriod: 10, highpassPeriod: 20, medianLength: 10, bandwidth: 0.15 },
        expectedHeatmap: testdata.expectedP8_Q50_C10_HP20_M10_B0_15_HEATMAP,
        expectedMin: testdata.expectedP8_Q50_C10_HP20_M10_B0_15_MIN,
        expectedMax: testdata.expectedP8_Q50_C10_HP20_M10_B0_15_MAX,
        expectedDC: testdata.expectedP8_Q50_C10_HP20_M10_B0_15_DOMINANT_CYCLE,
        expectedSine: testdata.expectedP8_Q50_C10_HP20_M10_B0_15_SINE,
        expectedCosine: testdata.expectedP8_Q50_C10_HP20_M10_B0_15_COSINE,
    },
    {
        name: 'P8_Q50_C10_HP80_M10_B0_15',
        params: { minPeriod: 8, maxPeriod: 50, centroidMinPeriod: 10, highpassPeriod: 80, medianLength: 10, bandwidth: 0.15 },
        expectedHeatmap: testdata.expectedP8_Q50_C10_HP80_M10_B0_15_HEATMAP,
        expectedMin: testdata.expectedP8_Q50_C10_HP80_M10_B0_15_MIN,
        expectedMax: testdata.expectedP8_Q50_C10_HP80_M10_B0_15_MAX,
        expectedDC: testdata.expectedP8_Q50_C10_HP80_M10_B0_15_DOMINANT_CYCLE,
        expectedSine: testdata.expectedP8_Q50_C10_HP80_M10_B0_15_SINE,
        expectedCosine: testdata.expectedP8_Q50_C10_HP80_M10_B0_15_COSINE,
    },
    {
        name: 'P10_Q30_C10_HP40_M10_B0_15',
        params: { minPeriod: 10, maxPeriod: 30, centroidMinPeriod: 10, highpassPeriod: 40, medianLength: 10, bandwidth: 0.15 },
        expectedHeatmap: testdata.expectedP10_Q30_C10_HP40_M10_B0_15_HEATMAP,
        expectedMin: testdata.expectedP10_Q30_C10_HP40_M10_B0_15_MIN,
        expectedMax: testdata.expectedP10_Q30_C10_HP40_M10_B0_15_MAX,
        expectedDC: testdata.expectedP10_Q30_C10_HP40_M10_B0_15_DOMINANT_CYCLE,
        expectedSine: testdata.expectedP10_Q30_C10_HP40_M10_B0_15_SINE,
        expectedCosine: testdata.expectedP10_Q30_C10_HP40_M10_B0_15_COSINE,
    },
    {
        name: 'P8_Q80_C10_HP40_M10_B0_15',
        params: { minPeriod: 8, maxPeriod: 80, centroidMinPeriod: 10, highpassPeriod: 40, medianLength: 10, bandwidth: 0.15 },
        expectedHeatmap: testdata.expectedP8_Q80_C10_HP40_M10_B0_15_HEATMAP,
        expectedMin: testdata.expectedP8_Q80_C10_HP40_M10_B0_15_MIN,
        expectedMax: testdata.expectedP8_Q80_C10_HP40_M10_B0_15_MAX,
        expectedDC: testdata.expectedP8_Q80_C10_HP40_M10_B0_15_DOMINANT_CYCLE,
        expectedSine: testdata.expectedP8_Q80_C10_HP40_M10_B0_15_SINE,
        expectedCosine: testdata.expectedP8_Q80_C10_HP40_M10_B0_15_COSINE,
    },
    {
        name: 'P20_Q20_C20_HP40_M10_B0_15',
        params: { minPeriod: 20, maxPeriod: 20, centroidMinPeriod: 20, highpassPeriod: 40, medianLength: 10, bandwidth: 0.15 },
        expectedHeatmap: testdata.expectedP20_Q20_C20_HP40_M10_B0_15_HEATMAP,
        expectedMin: testdata.expectedP20_Q20_C20_HP40_M10_B0_15_MIN,
        expectedMax: testdata.expectedP20_Q20_C20_HP40_M10_B0_15_MAX,
        expectedDC: testdata.expectedP20_Q20_C20_HP40_M10_B0_15_DOMINANT_CYCLE,
        expectedSine: testdata.expectedP20_Q20_C20_HP40_M10_B0_15_SINE,
        expectedCosine: testdata.expectedP20_Q20_C20_HP40_M10_B0_15_COSINE,
    },
];

function assertClose(
    actual: number,
    expected: number,
    context: string,
    tolerance: number,
): void {
    if (Number.isNaN(expected)) {
        expect(Number.isNaN(actual)).withContext(`${context}: expected NaN, got ${actual}`).toBeTrue();
        return;
    }
    expect(Number.isNaN(actual)).withContext(`${context}: expected ${expected}, got NaN`).toBeFalse();
    const bound = Math.max(tolerance, Math.abs(expected) * tolerance);
    const difference = Math.abs(actual - expected);
    expect(difference <= bound)
        .withContext(`${context}: expected ${expected}, got ${actual} (diff ${difference} > ${bound})`)
        .toBeTrue();
}

function assertSameSpectrumOutput(actual: SpectrumOutput, expected: SpectrumOutput): void {
    expect(actual.heatmap.time.getTime()).toBe(expected.heatmap.time.getTime());
    expect(actual.heatmap.parameterFirst).toBe(expected.heatmap.parameterFirst);
    expect(actual.heatmap.parameterLast).toBe(expected.heatmap.parameterLast);
    expect(actual.heatmap.parameterResolution).toBe(expected.heatmap.parameterResolution);
    expect(actual.heatmap.isEmpty()).toBe(expected.heatmap.isEmpty());
    assertClose(actual.heatmap.valueMin, expected.heatmap.valueMin, 'valueMin', EXACT_TOLERANCE);
    assertClose(actual.heatmap.valueMax, expected.heatmap.valueMax, 'valueMax', EXACT_TOLERANCE);
    assertClose(actual.dominantCycle, expected.dominantCycle, 'dominantCycle', EXACT_TOLERANCE);
    assertClose(actual.sine, expected.sine, 'sine', EXACT_TOLERANCE);
    assertClose(actual.cosine, expected.cosine, 'cosine', EXACT_TOLERANCE);
    expect(actual.heatmap.values.length).toBe(expected.heatmap.values.length);
    for (let channelIndex = 0; channelIndex < actual.heatmap.values.length; channelIndex++) {
        assertClose(
            actual.heatmap.values[channelIndex],
            expected.heatmap.values[channelIndex],
            `heatmap[${channelIndex}]`,
            EXACT_TOLERANCE,
        );
    }
}

describe('FilterBankSpectrum', () => {
    for (const referenceCase of REFERENCE_CASES) {
        it(`matches reference fixture ${referenceCase.name}`, () => {
            const indicator = new FilterBankSpectrum(referenceCase.params);
            const minPeriod = referenceCase.params.minPeriod ?? 8;
            const maxPeriod = referenceCase.params.maxPeriod ?? 50;
            const channelCount = maxPeriod - minPeriod + 1;
            const caseHeatmapTolerance =
                maxPeriod > 50 ? EXTENDED_BANK_HEATMAP_TOLERANCE : HEATMAP_TOLERANCE;
            const baseTime = new Date(Date.UTC(2026, 0, 1));

            for (let sampleIndex = 0; sampleIndex < testdata.testInput.length; sampleIndex++) {
                const sampleTime = new Date(baseTime.getTime() + sampleIndex * 86400000);
                const currentOutput = indicator.update(testdata.testInput[sampleIndex], sampleTime);
                expect(currentOutput.heatmap.time.getTime()).toBe(sampleTime.getTime());
                expect(currentOutput.heatmap.parameterFirst).toBe(minPeriod);
                expect(currentOutput.heatmap.parameterLast).toBe(maxPeriod);
                expect(currentOutput.heatmap.parameterResolution).toBe(1.0);

                const expectedRow = referenceCase.expectedHeatmap[sampleIndex];
                if (sampleIndex < indicator.warmupBars) {
                    expect(indicator.isPrimed()).toBeFalse();
                    expect(currentOutput.heatmap.isEmpty()).toBeTrue();
                    assertClose(currentOutput.heatmap.valueMin, Number.NaN, 'warmup valueMin', EXACT_TOLERANCE);
                    assertClose(currentOutput.heatmap.valueMax, Number.NaN, 'warmup valueMax', EXACT_TOLERANCE);
                    assertClose(currentOutput.dominantCycle, referenceCase.expectedDC[sampleIndex], 'warmup dc', EXACT_TOLERANCE);
                    assertClose(currentOutput.sine, referenceCase.expectedSine[sampleIndex], 'warmup sine', EXACT_TOLERANCE);
                    assertClose(currentOutput.cosine, referenceCase.expectedCosine[sampleIndex], 'warmup cosine', EXACT_TOLERANCE);
                    for (let channelIndex = 0; channelIndex < expectedRow.length; channelIndex++) {
                        expect(Number.isNaN(expectedRow[channelIndex])).toBeTrue();
                    }
                } else {
                    expect(indicator.isPrimed()).toBeTrue();
                    expect(currentOutput.heatmap.isEmpty()).toBeFalse();
                    expect(currentOutput.heatmap.values.length).toBe(channelCount);
                    assertClose(
                        currentOutput.heatmap.valueMin,
                        referenceCase.expectedMin[sampleIndex],
                        `${referenceCase.name}[${sampleIndex}].min`,
                        caseHeatmapTolerance,
                    );
                    assertClose(
                        currentOutput.heatmap.valueMax,
                        referenceCase.expectedMax[sampleIndex],
                        `${referenceCase.name}[${sampleIndex}].max`,
                        caseHeatmapTolerance,
                    );
                    assertClose(
                        currentOutput.dominantCycle,
                        referenceCase.expectedDC[sampleIndex],
                        `${referenceCase.name}[${sampleIndex}].dc`,
                        SCALAR_TOLERANCE,
                    );
                    assertClose(
                        currentOutput.sine,
                        referenceCase.expectedSine[sampleIndex],
                        `${referenceCase.name}[${sampleIndex}].sine`,
                        SCALAR_TOLERANCE,
                    );
                    assertClose(
                        currentOutput.cosine,
                        referenceCase.expectedCosine[sampleIndex],
                        `${referenceCase.name}[${sampleIndex}].cosine`,
                        SCALAR_TOLERANCE,
                    );
                    for (let channelIndex = 0; channelIndex < channelCount; channelIndex++) {
                        assertClose(
                            currentOutput.heatmap.values[channelIndex],
                            expectedRow[channelIndex],
                            `${referenceCase.name}[${sampleIndex}][${channelIndex}]`,
                            caseHeatmapTolerance,
                        );
                    }
                }
            }
        });
    }

    it('verifies mnemonics, metadata, descriptor, entities, atomicity, reset, and factory', () => {
        const mnemonicCases: Array<[
            FilterBankSpectrumParams | undefined,
            string,
            string,
            string,
            string,
        ]> = [
            [
                undefined,
                'fbs(8, 50, 10, 40, 10, 0.15)',
                'fbs-dc(8, 50, 10, 40, 10, 0.15)',
                'fbs-sine(8, 50, 10, 40, 10, 0.15)',
                'fbs-cosine(8, 50, 10, 40, 10, 0.15)',
            ],
            [
                defaultParams(),
                'fbs(8, 50, 10, 40, 10, 0.15)',
                'fbs-dc(8, 50, 10, 40, 10, 0.15)',
                'fbs-sine(8, 50, 10, 40, 10, 0.15)',
                'fbs-cosine(8, 50, 10, 40, 10, 0.15)',
            ],
            [
                { barComponent: BarComponent.Median },
                'fbs(8, 50, 10, 40, 10, 0.15, hl/2)',
                'fbs-dc(8, 50, 10, 40, 10, 0.15, hl/2)',
                'fbs-sine(8, 50, 10, 40, 10, 0.15, hl/2)',
                'fbs-cosine(8, 50, 10, 40, 10, 0.15, hl/2)',
            ],
            [
                { quoteComponent: QuoteComponent.Bid },
                'fbs(8, 50, 10, 40, 10, 0.15, b)',
                'fbs-dc(8, 50, 10, 40, 10, 0.15, b)',
                'fbs-sine(8, 50, 10, 40, 10, 0.15, b)',
                'fbs-cosine(8, 50, 10, 40, 10, 0.15, b)',
            ],
            [
                { tradeComponent: TradeComponent.Volume },
                'fbs(8, 50, 10, 40, 10, 0.15, v)',
                'fbs-dc(8, 50, 10, 40, 10, 0.15, v)',
                'fbs-sine(8, 50, 10, 40, 10, 0.15, v)',
                'fbs-cosine(8, 50, 10, 40, 10, 0.15, v)',
            ],
            [
                { barComponent: BarComponent.Open, quoteComponent: QuoteComponent.Ask },
                'fbs(8, 50, 10, 40, 10, 0.15, o, a)',
                'fbs-dc(8, 50, 10, 40, 10, 0.15, o, a)',
                'fbs-sine(8, 50, 10, 40, 10, 0.15, o, a)',
                'fbs-cosine(8, 50, 10, 40, 10, 0.15, o, a)',
            ],
            [
                { barComponent: BarComponent.Open, tradeComponent: TradeComponent.Volume },
                'fbs(8, 50, 10, 40, 10, 0.15, o, v)',
                'fbs-dc(8, 50, 10, 40, 10, 0.15, o, v)',
                'fbs-sine(8, 50, 10, 40, 10, 0.15, o, v)',
                'fbs-cosine(8, 50, 10, 40, 10, 0.15, o, v)',
            ],
            [
                { quoteComponent: QuoteComponent.Bid, tradeComponent: TradeComponent.Volume },
                'fbs(8, 50, 10, 40, 10, 0.15, b, v)',
                'fbs-dc(8, 50, 10, 40, 10, 0.15, b, v)',
                'fbs-sine(8, 50, 10, 40, 10, 0.15, b, v)',
                'fbs-cosine(8, 50, 10, 40, 10, 0.15, b, v)',
            ],
            [
                {
                    minPeriod: 10,
                    maxPeriod: 30,
                    centroidMinPeriod: 12,
                    highpassPeriod: 40.5,
                    medianLength: 5,
                    bandwidth: 0.1,
                    barComponent: BarComponent.Typical,
                    quoteComponent: QuoteComponent.Ask,
                    tradeComponent: TradeComponent.Volume,
                },
                'fbs(10, 30, 12, 40.5, 5, 0.1, hlc/3, a, v)',
                'fbs-dc(10, 30, 12, 40.5, 5, 0.1, hlc/3, a, v)',
                'fbs-sine(10, 30, 12, 40.5, 5, 0.1, hlc/3, a, v)',
                'fbs-cosine(10, 30, 12, 40.5, 5, 0.1, hlc/3, a, v)',
            ],
        ];

        for (const [caseParams, wantMain, wantDC, wantSine, wantCosine] of mnemonicCases) {
            expect(filterBankSpectrumMnemonic(caseParams)).toBe(wantMain);
            expect(filterBankSpectrumDominantCycleMnemonic(caseParams)).toBe(wantDC);
            expect(filterBankSpectrumSineMnemonic(caseParams)).toBe(wantSine);
            expect(filterBankSpectrumCosineMnemonic(caseParams)).toBe(wantCosine);
            const instance = new FilterBankSpectrum(caseParams);
            const meta = instance.metadata();
            expect(meta.identifier).toBe(IndicatorIdentifier.FilterBankSpectrum);
            expect(meta.mnemonic).toBe(wantMain);
            expect(meta.outputs.length).toBe(4);
            expect(meta.outputs[FilterBankSpectrumOutput.Value].shape).toBe(Shape.Heatmap);
            expect(meta.outputs[FilterBankSpectrumOutput.Value].mnemonic).toBe(wantMain);
            expect(meta.outputs[FilterBankSpectrumOutput.DominantCycle].shape).toBe(Shape.Scalar);
            expect(meta.outputs[FilterBankSpectrumOutput.DominantCycle].mnemonic).toBe(wantDC);
            expect(meta.outputs[FilterBankSpectrumOutput.Sine].shape).toBe(Shape.Scalar);
            expect(meta.outputs[FilterBankSpectrumOutput.Sine].mnemonic).toBe(wantSine);
            expect(meta.outputs[FilterBankSpectrumOutput.Cosine].shape).toBe(Shape.Scalar);
            expect(meta.outputs[FilterBankSpectrumOutput.Cosine].mnemonic).toBe(wantCosine);
        }

        const desc = descriptorOf(IndicatorIdentifier.FilterBankSpectrum);
        expect(desc).toBeDefined();
        expect(desc!.family).toBe('John Ehlers');
        expect(desc!.adaptivity).toBe(Adaptivity.Adaptive);
        expect(desc!.inputRequirement).toBe(InputRequirement.ScalarInput);
        expect(desc!.volumeUsage).toBe(VolumeUsage.NoVolume);
        expect(desc!.outputs.length).toBe(4);
        expect(desc!.outputs[0].role).toBe(Role.Spectrum);
        expect(desc!.outputs[0].pane).toBe(Pane.Own);
        expect(desc!.outputs[1].role).toBe(Role.CyclePeriod);
        expect(desc!.outputs[1].pane).toBe(Pane.Own);
        expect(desc!.outputs[2].role).toBe(Role.Oscillator);
        expect(desc!.outputs[2].pane).toBe(Pane.Own);
        expect(desc!.outputs[3].role).toBe(Role.Signal);
        expect(desc!.outputs[3].pane).toBe(Pane.Own);

        const baseTime = new Date(Date.UTC(2026, 0, 1));
        const barInd = FilterBankSpectrum.default();
        const scalarInd = FilterBankSpectrum.default();
        const quoteInd = FilterBankSpectrum.default();
        const tradeInd = FilterBankSpectrum.default();
        const openInd = new FilterBankSpectrum({ barComponent: BarComponent.Open });
        const openRef = FilterBankSpectrum.default();

        for (let sampleIndex = 0; sampleIndex < testdata.testInput.length; sampleIndex++) {
            const sampleTime = new Date(baseTime.getTime() + sampleIndex * 86400000);
            const closePrice = testdata.testInput[sampleIndex];
            const openPrice = testdata.testOpen[sampleIndex];
            const bar = new Bar();
            bar.time = sampleTime;
            bar.open = openPrice;
            bar.high = testdata.testHigh[sampleIndex];
            bar.low = testdata.testLow[sampleIndex];
            bar.close = closePrice;
            bar.volume = 1000;
            const scalar = new Scalar();
            scalar.time = sampleTime;
            scalar.value = closePrice;
            const quote = new Quote();
            quote.time = sampleTime;
            quote.bidPrice = closePrice;
            quote.askPrice = closePrice;
            quote.bidSize = 10;
            quote.askSize = 10;
            const trade = new Trade();
            trade.time = sampleTime;
            trade.price = closePrice;
            trade.volume = 10;

            const outBar = barInd.updateBar(bar);
            const outScalar = scalarInd.updateScalar(scalar);
            const outQuote = quoteInd.updateQuote(quote);
            const outTrade = tradeInd.updateTrade(trade);

            const wantWrapped: SpectrumOutput = {
                heatmap: outScalar[0] as Heatmap,
                dominantCycle: (outScalar[1] as Scalar).value,
                sine: (outScalar[2] as Scalar).value,
                cosine: (outScalar[3] as Scalar).value,
            };
            for (const candidate of [outBar, outQuote, outTrade]) {
                assertSameSpectrumOutput(
                    {
                        heatmap: candidate[0] as Heatmap,
                        dominantCycle: (candidate[1] as Scalar).value,
                        sine: (candidate[2] as Scalar).value,
                        cosine: (candidate[3] as Scalar).value,
                    },
                    wantWrapped,
                );
            }

            const openScalar = new Scalar();
            openScalar.time = sampleTime;
            openScalar.value = openPrice;
            const outOpenBar = openInd.updateBar(bar);
            const outOpenRef = openRef.updateScalar(openScalar);
            assertSameSpectrumOutput(
                {
                    heatmap: outOpenBar[0] as Heatmap,
                    dominantCycle: (outOpenBar[1] as Scalar).value,
                    sine: (outOpenBar[2] as Scalar).value,
                    cosine: (outOpenBar[3] as Scalar).value,
                },
                {
                    heatmap: outOpenRef[0] as Heatmap,
                    dominantCycle: (outOpenRef[1] as Scalar).value,
                    sine: (outOpenRef[2] as Scalar).value,
                    cosine: (outOpenRef[3] as Scalar).value,
                },
            );
        }

        const atomicInd = FilterBankSpectrum.default();
        const controlInd = FilterBankSpectrum.default();
        for (let sampleIndex = 0; sampleIndex < 80; sampleIndex++) {
            const sampleTime = new Date(baseTime.getTime() + sampleIndex * 86400000);
            atomicInd.update(testdata.testInput[sampleIndex], sampleTime);
            controlInd.update(testdata.testInput[sampleIndex], sampleTime);
        }
        const beforeCount = atomicInd.samplesSeen;
        const beforeState = atomicInd.state;
        const nanTime = new Date(baseTime.getTime() + 999 * 86400000);
        const nanOutput = atomicInd.update(Number.NaN, nanTime);
        expect(nanOutput.heatmap.isEmpty()).toBeTrue();
        expect(nanOutput.heatmap.time.getTime()).toBe(nanTime.getTime());
        for (const badSample of [Number.POSITIVE_INFINITY, Number.NEGATIVE_INFINITY, 1e308]) {
            expect(() => atomicInd.update(badSample, nanTime)).toThrow();
        }
        expect(atomicInd.samplesSeen).toBe(beforeCount);
        expect(atomicInd.state.decibels).toEqual(beforeState.decibels);

        const time80 = new Date(baseTime.getTime() + 80 * 86400000);
        assertSameSpectrumOutput(
            atomicInd.update(testdata.testInput[80], time80),
            controlInd.update(testdata.testInput[80], time80),
        );
        atomicInd.output.heatmap.values[0] = -999;
        const time81 = new Date(baseTime.getTime() + 81 * 86400000);
        assertSameSpectrumOutput(
            atomicInd.update(testdata.testInput[81], time81),
            controlInd.update(testdata.testInput[81], time81),
        );

        atomicInd.reset();
        const freshInd = FilterBankSpectrum.default();
        for (let sampleIndex = 0; sampleIndex < testdata.testInput.length; sampleIndex++) {
            const sampleTime = new Date(baseTime.getTime() + sampleIndex * 86400000);
            assertSameSpectrumOutput(
                atomicInd.update(testdata.testInput[sampleIndex], sampleTime),
                freshInd.update(testdata.testInput[sampleIndex], sampleTime),
            );
        }

        const factoryDefault = createIndicator(IndicatorIdentifier.FilterBankSpectrum);
        expect(factoryDefault.metadata().mnemonic).toBe('fbs(8, 50, 10, 40, 10, 0.15)');
        const factoryCustom = createIndicator(IndicatorIdentifier.FilterBankSpectrum, {
            minPeriod: 10,
            maxPeriod: 30,
            centroidMinPeriod: 12,
            highpassPeriod: 40.5,
            medianLength: 5,
            bandwidth: 0.2,
            barComponent: BarComponent.Median,
        });
        expect(factoryCustom.metadata().mnemonic).toBe('fbs(10, 30, 12, 40.5, 5, 0.2, hl/2)');

        for (const badParams of [
            { minPeriod: 7 },
            { minPeriod: 8.5 },
            { minPeriod: null },
            { minPeriod: 20, maxPeriod: 19 },
            { minPeriod: 10, maxPeriod: 30, centroidMinPeriod: 9 },
            { minPeriod: 10, maxPeriod: 30, centroidMinPeriod: 31 },
            { medianLength: 0 },
            { medianLength: 3.5 },
            { highpassPeriod: 4.0 },
            { highpassPeriod: Number.NaN },
            { highpassPeriod: Number.POSITIVE_INFINITY },
            { bandwidth: 0.0 },
            { bandwidth: 0.51 },
            { bandwidth: Number.NaN },
            { unknownKey: 1 },
        ]) {
            expect(() => new FilterBankSpectrum(badParams as never)).toThrow();
            expect(() =>
                createIndicator(IndicatorIdentifier.FilterBankSpectrum, badParams as never),
            ).toThrow();
        }
    });
});
