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
    GriffithsSpectrum,
    GriffithsSpectrumOutput,
    GriffithsSpectrumParams,
    SpectrumOutput,
    defaultParams,
    griffithsSpectrumInstantaneousPeriodMnemonic,
    griffithsSpectrumMnemonic,
} from './griffiths-spectrum';
import * as testdata from './testdata';

const FIXTURE_TOLERANCE = 2e-13;

interface ReferenceCase {
    readonly name: string;
    readonly params: GriffithsSpectrumParams;
    readonly expectedHeatmap: readonly (readonly number[])[];
    readonly expectedMin: readonly number[];
    readonly expectedMax: readonly number[];
    readonly expectedIP: readonly number[];
}

const REFERENCE_CASES: readonly ReferenceCase[] = [
    {
        name: 'LB10_UB40_L40',
        params: { lowerBound: 10, upperBound: 40, length: 40 },
        expectedHeatmap: testdata.expectedLB10_UB40_L40_HEATMAP,
        expectedMin: testdata.expectedLB10_UB40_L40_MIN,
        expectedMax: testdata.expectedLB10_UB40_L40_MAX,
        expectedIP: testdata.expectedLB10_UB40_L40_IP,
    },
    {
        name: 'LB10_UB40_L54',
        params: { lowerBound: 10, upperBound: 40, length: 54 },
        expectedHeatmap: testdata.expectedLB10_UB40_L54_HEATMAP,
        expectedMin: testdata.expectedLB10_UB40_L54_MIN,
        expectedMax: testdata.expectedLB10_UB40_L54_MAX,
        expectedIP: testdata.expectedLB10_UB40_L54_IP,
    },
    {
        name: 'LB18_UB40_L40',
        params: { lowerBound: 18, upperBound: 40, length: 40 },
        expectedHeatmap: testdata.expectedLB18_UB40_L40_HEATMAP,
        expectedMin: testdata.expectedLB18_UB40_L40_MIN,
        expectedMax: testdata.expectedLB18_UB40_L40_MAX,
        expectedIP: testdata.expectedLB18_UB40_L40_IP,
    },
    {
        name: 'LB18_UB40_L80',
        params: { lowerBound: 18, upperBound: 40, length: 80 },
        expectedHeatmap: testdata.expectedLB18_UB40_L80_HEATMAP,
        expectedMin: testdata.expectedLB18_UB40_L80_MIN,
        expectedMax: testdata.expectedLB18_UB40_L80_MAX,
        expectedIP: testdata.expectedLB18_UB40_L80_IP,
    },
    {
        name: 'LB12_UB24_L24',
        params: { lowerBound: 12, upperBound: 24, length: 24 },
        expectedHeatmap: testdata.expectedLB12_UB24_L24_HEATMAP,
        expectedMin: testdata.expectedLB12_UB24_L24_MIN,
        expectedMax: testdata.expectedLB12_UB24_L24_MAX,
        expectedIP: testdata.expectedLB12_UB24_L24_IP,
    },
    {
        name: 'LB9_UB18_L18',
        params: { lowerBound: 9, upperBound: 18, length: 18 },
        expectedHeatmap: testdata.expectedLB9_UB18_L18_HEATMAP,
        expectedMin: testdata.expectedLB9_UB18_L18_MIN,
        expectedMax: testdata.expectedLB9_UB18_L18_MAX,
        expectedIP: testdata.expectedLB9_UB18_L18_IP,
    },
    {
        name: 'LB9_UB99_L99',
        params: { lowerBound: 9, upperBound: 99, length: 99 },
        expectedHeatmap: testdata.expectedLB9_UB99_L99_HEATMAP,
        expectedMin: testdata.expectedLB9_UB99_L99_MIN,
        expectedMax: testdata.expectedLB9_UB99_L99_MAX,
        expectedIP: testdata.expectedLB9_UB99_L99_IP,
    },
    {
        name: 'LB24_UB60_L60',
        params: { lowerBound: 24, upperBound: 60, length: 60 },
        expectedHeatmap: testdata.expectedLB24_UB60_L60_HEATMAP,
        expectedMin: testdata.expectedLB24_UB60_L60_MIN,
        expectedMax: testdata.expectedLB24_UB60_L60_MAX,
        expectedIP: testdata.expectedLB24_UB60_L60_IP,
    },
];

function assertCloseOrNaN(actual: number, expected: number, label: string): void {
    if (Number.isNaN(expected)) {
        expect(Number.isNaN(actual)).withContext(label).toBeTrue();
        return;
    }
    expect(Number.isNaN(actual)).withContext(label).toBeFalse();
    expect(Math.abs(actual - expected))
        .withContext(`${label}: actual=${actual} expected=${expected}`)
        .toBeLessThanOrEqual(FIXTURE_TOLERANCE);
}

function assertSameSpectrumOutput(actual: SpectrumOutput, expected: SpectrumOutput): void {
    expect(actual.heatmap.isEmpty()).toBe(expected.heatmap.isEmpty());
    assertCloseOrNaN(actual.instantaneousPeriod, expected.instantaneousPeriod, 'instantaneousPeriod');
    assertCloseOrNaN(actual.heatmap.valueMin, expected.heatmap.valueMin, 'valueMin');
    assertCloseOrNaN(actual.heatmap.valueMax, expected.heatmap.valueMax, 'valueMax');
    expect(actual.heatmap.values.length).toBe(expected.heatmap.values.length);
    for (let binIndex = 0; binIndex < actual.heatmap.values.length; binIndex++) {
        assertCloseOrNaN(
            actual.heatmap.values[binIndex],
            expected.heatmap.values[binIndex],
            `values[${binIndex}]`,
        );
    }
}

describe('GriffithsSpectrum', () => {
    for (const referenceCase of REFERENCE_CASES) {
        it(`matches reference fixture ${referenceCase.name}`, () => {
            const indicator = new GriffithsSpectrum(referenceCase.params);
            const lowerBound = referenceCase.params.lowerBound!;
            const upperBound = referenceCase.params.upperBound!;
            const length = referenceCase.params.length!;
            const binsCount = upperBound - lowerBound + 1;
            const primeCount = Math.max(4, length);
            const baseTime = new Date(Date.UTC(2025, 0, 1));

            for (let sampleIndex = 0; sampleIndex < testdata.testInput.length; sampleIndex++) {
                const sampleTime = new Date(baseTime.getTime() + sampleIndex * 86400000);
                const currentOutput = indicator.update(testdata.testInput[sampleIndex], sampleTime);
                const shouldBePrimed = sampleIndex + 1 >= primeCount;
                expect(indicator.isPrimed()).withContext(`bar ${sampleIndex}`).toBe(shouldBePrimed);

                assertCloseOrNaN(
                    currentOutput.heatmap.valueMin,
                    referenceCase.expectedMin[sampleIndex],
                    `${referenceCase.name}[${sampleIndex}].min`,
                );
                assertCloseOrNaN(
                    currentOutput.heatmap.valueMax,
                    referenceCase.expectedMax[sampleIndex],
                    `${referenceCase.name}[${sampleIndex}].max`,
                );
                assertCloseOrNaN(
                    currentOutput.instantaneousPeriod,
                    referenceCase.expectedIP[sampleIndex],
                    `${referenceCase.name}[${sampleIndex}].ip`,
                );
                if (!shouldBePrimed) {
                    expect(currentOutput.heatmap.isEmpty()).toBeTrue();
                } else {
                    expect(currentOutput.heatmap.values.length).toBe(binsCount);
                    const expectedRow = referenceCase.expectedHeatmap[sampleIndex];
                    for (let binIndex = 0; binIndex < binsCount; binIndex++) {
                        assertCloseOrNaN(
                            currentOutput.heatmap.values[binIndex],
                            expectedRow[binIndex],
                            `${referenceCase.name}[${sampleIndex}][${binIndex}]`,
                        );
                    }
                }
            }

            const snapshot = indicator.state;
            expect(snapshot.coefficients[0]).toBe(0.0);
            expect(snapshot.coefficients[snapshot.coefficients.length - 1]).toBe(0.0);
        });
    }

    it('verifies mnemonics, metadata, descriptor, entities, atomicity, reset, and factory', () => {
        const mnemonicCases: Array<[GriffithsSpectrumParams | undefined, string, string]> = [
            [undefined, 'gs(10, 40, 40)', 'gs-ip(10, 40, 40)'],
            [defaultParams(), 'gs(10, 40, 40)', 'gs-ip(10, 40, 40)'],
            [{ barComponent: BarComponent.Median }, 'gs(10, 40, 40, hl/2)', 'gs-ip(10, 40, 40, hl/2)'],
            [{ quoteComponent: QuoteComponent.Bid }, 'gs(10, 40, 40, b)', 'gs-ip(10, 40, 40, b)'],
            [{ tradeComponent: TradeComponent.Volume }, 'gs(10, 40, 40, v)', 'gs-ip(10, 40, 40, v)'],
            [
                { barComponent: BarComponent.Open, quoteComponent: QuoteComponent.Ask },
                'gs(10, 40, 40, o, a)',
                'gs-ip(10, 40, 40, o, a)',
            ],
            [
                { barComponent: BarComponent.Open, tradeComponent: TradeComponent.Volume },
                'gs(10, 40, 40, o, v)',
                'gs-ip(10, 40, 40, o, v)',
            ],
            [
                { quoteComponent: QuoteComponent.Bid, tradeComponent: TradeComponent.Volume },
                'gs(10, 40, 40, b, v)',
                'gs-ip(10, 40, 40, b, v)',
            ],
            [
                {
                    lowerBound: 12,
                    upperBound: 24,
                    length: 24,
                    barComponent: BarComponent.Typical,
                    quoteComponent: QuoteComponent.Ask,
                    tradeComponent: TradeComponent.Volume,
                },
                'gs(12, 24, 24, hlc/3, a, v)',
                'gs-ip(12, 24, 24, hlc/3, a, v)',
            ],
        ];

        for (const [caseParams, wantMain, wantIP] of mnemonicCases) {
            expect(griffithsSpectrumMnemonic(caseParams)).toBe(wantMain);
            expect(griffithsSpectrumInstantaneousPeriodMnemonic(caseParams)).toBe(wantIP);
            const instance = new GriffithsSpectrum(caseParams);
            const meta = instance.metadata();
            expect(meta.identifier).toBe(IndicatorIdentifier.GriffithsSpectrum);
            expect(meta.mnemonic).toBe(wantMain);
            expect(meta.outputs.length).toBe(2);
            expect(meta.outputs[GriffithsSpectrumOutput.Value].shape).toBe(Shape.Heatmap);
            expect(meta.outputs[GriffithsSpectrumOutput.Value].mnemonic).toBe(wantMain);
            expect(meta.outputs[GriffithsSpectrumOutput.InstantaneousPeriod].shape).toBe(
                Shape.Scalar,
            );
            expect(meta.outputs[GriffithsSpectrumOutput.InstantaneousPeriod].mnemonic).toBe(wantIP);
        }

        const desc = descriptorOf(IndicatorIdentifier.GriffithsSpectrum);
        expect(desc).toBeDefined();
        expect(desc!.family).toBe('John Ehlers');
        expect(desc!.adaptivity).toBe(Adaptivity.Adaptive);
        expect(desc!.inputRequirement).toBe(InputRequirement.ScalarInput);
        expect(desc!.volumeUsage).toBe(VolumeUsage.NoVolume);
        expect(desc!.outputs.length).toBe(2);
        expect(desc!.outputs[0].role).toBe(Role.Spectrum);
        expect(desc!.outputs[0].pane).toBe(Pane.Own);
        expect(desc!.outputs[1].role).toBe(Role.CyclePeriod);
        expect(desc!.outputs[1].pane).toBe(Pane.Own);

        const baseTime = new Date(Date.UTC(2025, 0, 1));
        const barInd = GriffithsSpectrum.default();
        const scalarInd = GriffithsSpectrum.default();
        const quoteInd = GriffithsSpectrum.default();
        const tradeInd = GriffithsSpectrum.default();
        const openInd = new GriffithsSpectrum({ barComponent: BarComponent.Open });
        const openRef = GriffithsSpectrum.default();

        for (let sampleIndex = 0; sampleIndex < 60; sampleIndex++) {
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
            quote.bidPrice = closePrice - 0.5;
            quote.askPrice = closePrice + 0.5;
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
                instantaneousPeriod: (outScalar[1] as Scalar).value,
            };
            for (const candidate of [outBar, outQuote, outTrade]) {
                assertSameSpectrumOutput(
                    {
                        heatmap: candidate[0] as Heatmap,
                        instantaneousPeriod: (candidate[1] as Scalar).value,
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
                    instantaneousPeriod: (outOpenBar[1] as Scalar).value,
                },
                {
                    heatmap: outOpenRef[0] as Heatmap,
                    instantaneousPeriod: (outOpenRef[1] as Scalar).value,
                },
            );
        }

        const shortInd = new GriffithsSpectrum({ lowerBound: 18, upperBound: 40, length: 2 });
        for (let step = 1; step <= 10; step++) {
            const out = shortInd.update(100.0, baseTime);
            if (step < 4) {
                expect(out.heatmap.isEmpty()).toBeTrue();
                expect(Number.isNaN(out.instantaneousPeriod)).toBeTrue();
            } else {
                expect(out.instantaneousPeriod).toBe(18.0);
            }
        }

        const atomicInd = GriffithsSpectrum.default();
        const controlInd = GriffithsSpectrum.default();
        for (let sampleIndex = 0; sampleIndex < 60; sampleIndex++) {
            const sampleTime = new Date(baseTime.getTime() + sampleIndex * 86400000);
            const returned = atomicInd.update(testdata.testInput[sampleIndex], sampleTime);
            controlInd.update(testdata.testInput[sampleIndex], sampleTime);
            if (!returned.heatmap.isEmpty()) {
                returned.heatmap.values[0] = -999;
            }
        }
        assertSameSpectrumOutput(atomicInd.output, controlInd.output);

        const beforeCount = atomicInd.samplesSeen;
        const beforeState = atomicInd.state;
        const nanTime = new Date(baseTime.getTime() + 999 * 86400000);
        const nanOutput = atomicInd.update(Number.NaN, nanTime);
        expect(nanOutput.heatmap.isEmpty()).toBeTrue();
        expect(Number.isNaN(nanOutput.instantaneousPeriod)).toBeTrue();
        for (const badSample of [
            Number.POSITIVE_INFINITY,
            Number.NEGATIVE_INFINITY,
            'invalid' as unknown as number,
        ]) {
            expect(() => atomicInd.update(badSample, nanTime)).toThrow();
        }
        expect(atomicInd.samplesSeen).toBe(beforeCount);
        expect(atomicInd.state.power).toEqual(beforeState.power);

        atomicInd.output.heatmap.values[0] = -999;
        const time60 = new Date(baseTime.getTime() + 60 * 86400000);
        assertSameSpectrumOutput(
            atomicInd.update(testdata.testInput[60], time60),
            controlInd.update(testdata.testInput[60], time60),
        );

        atomicInd.reset();
        const freshInd = GriffithsSpectrum.default();
        for (let sampleIndex = 0; sampleIndex < 50; sampleIndex++) {
            const sampleTime = new Date(baseTime.getTime() + sampleIndex * 86400000);
            assertSameSpectrumOutput(
                atomicInd.update(testdata.testInput[sampleIndex], sampleTime),
                freshInd.update(testdata.testInput[sampleIndex], sampleTime),
            );
        }

        const factoryDefault = createIndicator(IndicatorIdentifier.GriffithsSpectrum);
        expect(factoryDefault.metadata().mnemonic).toBe('gs(10, 40, 40)');
        const factoryCustom = createIndicator(IndicatorIdentifier.GriffithsSpectrum, {
            lowerBound: 12,
            upperBound: 24,
            length: 24,
            barComponent: BarComponent.Median,
        });
        expect(factoryCustom.metadata().mnemonic).toBe('gs(12, 24, 24, hl/2)');

        for (const badParams of [
            { lowerBound: 2 },
            { lowerBound: 100 },
            { lowerBound: 10.5 },
            { lowerBound: null },
            { lowerBound: 40, upperBound: 40 },
            { lowerBound: 41, upperBound: 40 },
            { upperBound: 3 },
            { upperBound: 100 },
            { length: 1 },
            { length: 100 },
            { length: 4.5 },
            { unknownKey: 1 },
        ]) {
            expect(() => new GriffithsSpectrum(badParams as never)).toThrow();
            expect(() =>
                createIndicator(IndicatorIdentifier.GriffithsSpectrum, badParams as never),
            ).toThrow();
        }
    });
});
