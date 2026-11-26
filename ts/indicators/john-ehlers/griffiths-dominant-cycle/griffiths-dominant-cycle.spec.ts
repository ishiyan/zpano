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
    GriffithsDominantCycle,
    GriffithsDominantCycleOutput,
    GriffithsDominantCycleParams,
    defaultParams,
    griffithsDominantCycleMnemonic,
} from './griffiths-dominant-cycle';
import * as testdata from './testdata';

const FIXTURE_TOLERANCE = 2e-13;

interface ReferenceCase {
    readonly name: string;
    readonly params: GriffithsDominantCycleParams;
    readonly expectedDC: readonly number[];
}

const REFERENCE_CASES: readonly ReferenceCase[] = [
    {
        name: 'LB10_UB40_L40',
        params: { lowerBound: 10, upperBound: 40, length: 40 },
        expectedDC: testdata.expectedLB10_UB40_L40_DC,
    },
    {
        name: 'LB10_UB40_L54',
        params: { lowerBound: 10, upperBound: 40, length: 54 },
        expectedDC: testdata.expectedLB10_UB40_L54_DC,
    },
    {
        name: 'LB18_UB40_L40',
        params: { lowerBound: 18, upperBound: 40, length: 40 },
        expectedDC: testdata.expectedLB18_UB40_L40_DC,
    },
    {
        name: 'LB18_UB40_L80',
        params: { lowerBound: 18, upperBound: 40, length: 80 },
        expectedDC: testdata.expectedLB18_UB40_L80_DC,
    },
    {
        name: 'LB12_UB24_L24',
        params: { lowerBound: 12, upperBound: 24, length: 24 },
        expectedDC: testdata.expectedLB12_UB24_L24_DC,
    },
    {
        name: 'LB9_UB18_L18',
        params: { lowerBound: 9, upperBound: 18, length: 18 },
        expectedDC: testdata.expectedLB9_UB18_L18_DC,
    },
    {
        name: 'LB9_UB99_L99',
        params: { lowerBound: 9, upperBound: 99, length: 99 },
        expectedDC: testdata.expectedLB9_UB99_L99_DC,
    },
    {
        name: 'LB24_UB60_L60',
        params: { lowerBound: 24, upperBound: 60, length: 60 },
        expectedDC: testdata.expectedLB24_UB60_L60_DC,
    },
];

function expectCloseOrNaN(actual: number, expected: number, label = ''): void {
    if (Number.isNaN(expected)) {
        expect(Number.isNaN(actual)).withContext(label).toBeTrue();
        return;
    }
    expect(Math.abs(actual - expected)).withContext(label).toBeLessThanOrEqual(FIXTURE_TOLERANCE);
}

describe('GriffithsDominantCycle', () => {
    it('matches all 8 reference fixtures across 252 bars', () => {
        expect(testdata.testInput.length).toBe(252);
        for (const referenceCase of REFERENCE_CASES) {
            const indicator = new GriffithsDominantCycle(referenceCase.params);
            const length = referenceCase.params.length ?? 40;
            const primeCount = Math.max(4, length);
            let previousCycle = 0.0;

            for (let barIndex = 0; barIndex < testdata.testInput.length; barIndex++) {
                const actual = indicator.update(testdata.testInput[barIndex]);
                expect(indicator.isPrimed())
                    .withContext(`${referenceCase.name}[${barIndex}] primed`)
                    .toBe(barIndex + 1 >= primeCount);
                expectCloseOrNaN(
                    actual,
                    referenceCase.expectedDC[barIndex],
                    `${referenceCase.name}[${barIndex}]`,
                );
                expectCloseOrNaN(
                    indicator.value,
                    referenceCase.expectedDC[barIndex],
                    `${referenceCase.name}[${barIndex}] stored`,
                );
                const currentCycle = indicator.state.cycle;
                expect(Math.abs(currentCycle - previousCycle)).toBeLessThanOrEqual(2.0 + 1e-15);
                previousCycle = currentCycle;
                expect(indicator.state.coefficients[0]).toBe(0.0);
                expect(indicator.state.coefficients[length]).toBe(0.0);
            }
        }
    });

    it('exposes correct mnemonics, metadata, and descriptor', () => {
        expect(defaultParams()).toEqual({ lowerBound: 18, upperBound: 40, length: 40 });
        expect(griffithsDominantCycleMnemonic()).toBe('gdc(18, 40, 40)');
        expect(
            griffithsDominantCycleMnemonic({
                lowerBound: 12,
                upperBound: 24,
                length: 24,
                barComponent: BarComponent.Median,
            }),
        ).toBe('gdc(12, 24, 24, hl/2)');
        expect(
            griffithsDominantCycleMnemonic({
                lowerBound: 18,
                upperBound: 40,
                length: 40,
                barComponent: BarComponent.Typical,
                quoteComponent: QuoteComponent.WeightedMid,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('gdc(18, 40, 40, hlc/3, (bas+abs)/(bs+as), v)');

        const indicator = GriffithsDominantCycle.default();
        const metadata = indicator.metadata();
        expect(metadata.identifier).toBe(IndicatorIdentifier.GriffithsDominantCycle);
        expect(metadata.mnemonic).toBe('gdc(18, 40, 40)');
        expect(metadata.description).toBe('Griffiths dominant cycle gdc(18, 40, 40)');
        expect(metadata.outputs.length).toBe(1);
        expect(metadata.outputs[0].kind).toBe(GriffithsDominantCycleOutput.Value);
        expect(metadata.outputs[0].shape).toBe(Shape.Scalar);

        const descriptor = descriptorOf(IndicatorIdentifier.GriffithsDominantCycle);
        expect(descriptor).toBeDefined();
        expect(descriptor!.family).toBe('John Ehlers');
        expect(descriptor!.adaptivity).toBe(Adaptivity.Adaptive);
        expect(descriptor!.inputRequirement).toBe(InputRequirement.ScalarInput);
        expect(descriptor!.volumeUsage).toBe(VolumeUsage.NoVolume);
        expect(descriptor!.outputs.length).toBe(1);
        expect(descriptor!.outputs[0].role).toBe(Role.CyclePeriod);
        expect(descriptor!.outputs[0].pane).toBe(Pane.Own);
    });

    it('routes scalar, bar, quote, and trade entities consistently', () => {
        const scalarInd = GriffithsDominantCycle.default();
        const barInd = GriffithsDominantCycle.default();
        const quoteInd = GriffithsDominantCycle.default();
        const tradeInd = GriffithsDominantCycle.default();
        const barMedianInd = new GriffithsDominantCycle({
            lowerBound: 18,
            upperBound: 40,
            length: 40,
            barComponent: BarComponent.Median,
        });
        const medianDirect = GriffithsDominantCycle.default();

        for (let barIndex = 0; barIndex < 60; barIndex++) {
            const stamp = new Date(Date.UTC(2025, 0, 1 + barIndex));
            const closePrice = testdata.testInput[barIndex];
            const openPrice = testdata.testOpen[barIndex];
            const highPrice = testdata.testHigh[barIndex];
            const lowPrice = testdata.testLow[barIndex];

            const scalarSample = new Scalar();
            scalarSample.time = stamp;
            scalarSample.value = closePrice;

            const barSample = new Bar();
            barSample.time = stamp;
            barSample.open = openPrice;
            barSample.high = highPrice;
            barSample.low = lowPrice;
            barSample.close = closePrice;
            barSample.volume = 100.0;

            const quoteSample = new Quote();
            quoteSample.time = stamp;
            quoteSample.bidPrice = closePrice - 0.5;
            quoteSample.askPrice = closePrice + 0.5;
            quoteSample.bidSize = 10.0;
            quoteSample.askSize = 10.0;

            const tradeSample = new Trade();
            tradeSample.time = stamp;
            tradeSample.price = closePrice;
            tradeSample.volume = 50.0;

            const scalarOut = scalarInd.updateScalar(scalarSample)[0] as Scalar;
            const barOut = barInd.updateBar(barSample)[0] as Scalar;
            const quoteOut = quoteInd.updateQuote(quoteSample)[0] as Scalar;
            const tradeOut = tradeInd.updateTrade(tradeSample)[0] as Scalar;
            expect(scalarOut.time.getTime()).toBe(stamp.getTime());
            expectCloseOrNaN(scalarOut.value, barOut.value);
            expectCloseOrNaN(scalarOut.value, quoteOut.value);
            expectCloseOrNaN(scalarOut.value, tradeOut.value);

            const medianOut = barMedianInd.updateBar(barSample)[0] as Scalar;
            const expectedMedian = medianDirect.update((highPrice + lowPrice) / 2.0);
            expectCloseOrNaN(medianOut.value, expectedMedian);
        }
    });

    it('handles short priming, max bounds, NaN invariance, Inf/overflow atomicity, reset, and factory', () => {
        const shortInd = new GriffithsDominantCycle({ lowerBound: 18, upperBound: 40, length: 2 });
        expect(shortInd.warmupBars).toBe(3);
        for (let step = 1; step <= 14; step++) {
            const outputValue = shortInd.update(100.0);
            const expectedInternal = Math.min(2 * step, 18);
            expect(shortInd.state.signal).toBe(0.0);
            expect(shortInd.state.cycle).toBe(expectedInternal);
            if (step < 4) {
                expect(Number.isNaN(outputValue)).toBeTrue();
            } else {
                expect(outputValue).toBe(expectedInternal);
            }
        }

        const boundaryInd = new GriffithsDominantCycle({
            lowerBound: 9,
            upperBound: 200,
            length: 200,
        });
        for (let step = 0; step < 210; step++) {
            const synthetic = 100.0 + Math.sin((2.0 * Math.PI * step) / 30.0);
            const outputValue = boundaryInd.update(synthetic);
            if (step + 1 < 200) {
                expect(Number.isNaN(outputValue)).toBeTrue();
            } else {
                expect(Number.isFinite(outputValue)).toBeTrue();
            }
        }

        const subject = GriffithsDominantCycle.default();
        const clean = GriffithsDominantCycle.default();
        for (const closePrice of testdata.testInput.slice(0, 60)) {
            const before = subject.state;
            expect(Number.isNaN(subject.update(Number.NaN))).toBeTrue();
            expect(subject.state).toEqual(before);
            expectCloseOrNaN(subject.update(closePrice), clean.update(closePrice));
        }

        const savedState = subject.state;
        for (const badSample of [Number.POSITIVE_INFINITY, Number.NEGATIVE_INFINITY]) {
            expect(() => subject.update(badSample)).toThrow();
            expect(subject.state).toEqual(savedState);
        }

        const overflowInd = GriffithsDominantCycle.default();
        for (const sample of [0.0, 0.0, -1e308]) {
            overflowInd.update(sample);
        }
        const overflowBefore = overflowInd.state;
        expect(() => overflowInd.update(1e308)).toThrow();
        expect(overflowInd.state).toEqual(overflowBefore);

        subject.reset();
        const fresh = GriffithsDominantCycle.default();
        expect(subject.state).toEqual(fresh.state);
        for (const closePrice of testdata.testInput.slice(0, 50)) {
            expectCloseOrNaN(subject.update(closePrice), fresh.update(closePrice));
        }

        const defaultFactoryInd = createIndicator(IndicatorIdentifier.GriffithsDominantCycle);
        expect(defaultFactoryInd.metadata().mnemonic).toBe('gdc(18, 40, 40)');
        const customFactoryInd = createIndicator(IndicatorIdentifier.GriffithsDominantCycle, {
            lowerBound: 12,
            upperBound: 24,
            length: 24,
            barComponent: BarComponent.Median,
        });
        expect(customFactoryInd.metadata().mnemonic).toBe('gdc(12, 24, 24, hl/2)');

        for (const badPayload of [
            { unknownKey: 1 },
            { lowerBound: null },
            { lowerBound: 2 },
            { lowerBound: 40, upperBound: 40 },
            { upperBound: 201 },
            { length: 1 },
            { length: 201 },
            { length: 10.5 },
        ]) {
            expect(() =>
                createIndicator(
                    IndicatorIdentifier.GriffithsDominantCycle,
                    badPayload as Record<string, unknown>,
                ),
            ).toThrow();
        }
    });
});
