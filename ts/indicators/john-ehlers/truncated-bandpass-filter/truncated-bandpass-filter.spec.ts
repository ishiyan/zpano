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
import * as testdata from './testdata';
import {
    TruncatedBandpassFilter,
    TruncatedBandpassFilterOutput,
    TruncatedBandpassFilterParams,
    defaultParams,
    truncatedBandpassFilterBandpassMnemonic,
    truncatedBandpassFilterMnemonic,
} from './truncated-bandpass-filter';

const FIXTURE_TOLERANCE = 1e-13;

interface ReferenceCase {
    readonly name: string;
    readonly params: TruncatedBandpassFilterParams;
    readonly expectedBPT: readonly number[];
    readonly expectedBP: readonly number[];
}

const REFERENCE_CASES: readonly ReferenceCase[] = [
    {
        name: 'P20_B0_1_L10',
        params: { period: 20, bandwidth: 0.1, length: 10 },
        expectedBPT: testdata.expectedP20_B0_1_L10_BPT,
        expectedBP: testdata.expectedP20_B0_1_L10_BP,
    },
    {
        name: 'P20_B0_1_L1',
        params: { period: 20, bandwidth: 0.1, length: 1 },
        expectedBPT: testdata.expectedP20_B0_1_L1_BPT,
        expectedBP: testdata.expectedP20_B0_1_L1_BP,
    },
    {
        name: 'P20_B0_1_L2',
        params: { period: 20, bandwidth: 0.1, length: 2 },
        expectedBPT: testdata.expectedP20_B0_1_L2_BPT,
        expectedBP: testdata.expectedP20_B0_1_L2_BP,
    },
    {
        name: 'P20_B0_1_L5',
        params: { period: 20, bandwidth: 0.1, length: 5 },
        expectedBPT: testdata.expectedP20_B0_1_L5_BPT,
        expectedBP: testdata.expectedP20_B0_1_L5_BP,
    },
    {
        name: 'P20_B0_1_L20',
        params: { period: 20, bandwidth: 0.1, length: 20 },
        expectedBPT: testdata.expectedP20_B0_1_L20_BPT,
        expectedBP: testdata.expectedP20_B0_1_L20_BP,
    },
    {
        name: 'P20_B0_1_L40',
        params: { period: 20, bandwidth: 0.1, length: 40 },
        expectedBPT: testdata.expectedP20_B0_1_L40_BPT,
        expectedBP: testdata.expectedP20_B0_1_L40_BP,
    },
    {
        name: 'P20_B0_1_L97',
        params: { period: 20, bandwidth: 0.1, length: 97 },
        expectedBPT: testdata.expectedP20_B0_1_L97_BPT,
        expectedBP: testdata.expectedP20_B0_1_L97_BP,
    },
    {
        name: 'P3_B0_1_L10',
        params: { period: 3, bandwidth: 0.1, length: 10 },
        expectedBPT: testdata.expectedP3_B0_1_L10_BPT,
        expectedBP: testdata.expectedP3_B0_1_L10_BP,
    },
    {
        name: 'P5_B0_1_L10',
        params: { period: 5, bandwidth: 0.1, length: 10 },
        expectedBPT: testdata.expectedP5_B0_1_L10_BPT,
        expectedBP: testdata.expectedP5_B0_1_L10_BP,
    },
    {
        name: 'P10_B0_1_L10',
        params: { period: 10, bandwidth: 0.1, length: 10 },
        expectedBPT: testdata.expectedP10_B0_1_L10_BPT,
        expectedBP: testdata.expectedP10_B0_1_L10_BP,
    },
    {
        name: 'P14_B0_1_L10',
        params: { period: 14, bandwidth: 0.1, length: 10 },
        expectedBPT: testdata.expectedP14_B0_1_L10_BPT,
        expectedBP: testdata.expectedP14_B0_1_L10_BP,
    },
    {
        name: 'P30_B0_1_L10',
        params: { period: 30, bandwidth: 0.1, length: 10 },
        expectedBPT: testdata.expectedP30_B0_1_L10_BPT,
        expectedBP: testdata.expectedP30_B0_1_L10_BP,
    },
    {
        name: 'P48_B0_1_L10',
        params: { period: 48, bandwidth: 0.1, length: 10 },
        expectedBPT: testdata.expectedP48_B0_1_L10_BPT,
        expectedBP: testdata.expectedP48_B0_1_L10_BP,
    },
    {
        name: 'P252_B0_1_L10',
        params: { period: 252, bandwidth: 0.1, length: 10 },
        expectedBPT: testdata.expectedP252_B0_1_L10_BPT,
        expectedBP: testdata.expectedP252_B0_1_L10_BP,
    },
    {
        name: 'P20_B0_01_L10',
        params: { period: 20, bandwidth: 0.01, length: 10 },
        expectedBPT: testdata.expectedP20_B0_01_L10_BPT,
        expectedBP: testdata.expectedP20_B0_01_L10_BP,
    },
    {
        name: 'P20_B0_25_L10',
        params: { period: 20, bandwidth: 0.25, length: 10 },
        expectedBPT: testdata.expectedP20_B0_25_L10_BPT,
        expectedBP: testdata.expectedP20_B0_25_L10_BP,
    },
    {
        name: 'P20_B0_5_L10',
        params: { period: 20, bandwidth: 0.5, length: 10 },
        expectedBPT: testdata.expectedP20_B0_5_L10_BPT,
        expectedBP: testdata.expectedP20_B0_5_L10_BP,
    },
    {
        name: 'P20_B1_L10',
        params: { period: 20, bandwidth: 1.0, length: 10 },
        expectedBPT: testdata.expectedP20_B1_L10_BPT,
        expectedBP: testdata.expectedP20_B1_L10_BP,
    },
    {
        name: 'P10_B0_25_L5',
        params: { period: 10, bandwidth: 0.25, length: 5 },
        expectedBPT: testdata.expectedP10_B0_25_L5_BPT,
        expectedBP: testdata.expectedP10_B0_25_L5_BP,
    },
    {
        name: 'P48_B0_25_L24',
        params: { period: 48, bandwidth: 0.25, length: 24 },
        expectedBPT: testdata.expectedP48_B0_25_L24_BPT,
        expectedBP: testdata.expectedP48_B0_25_L24_BP,
    },
];

function assertCloseOrNaN(actual: number, expected: number, label: string): void {
    if (Number.isNaN(expected)) {
        expect(Number.isNaN(actual)).withContext(`${label}: expected NaN, got ${actual}`).toBeTrue();
        return;
    }
    expect(Number.isNaN(actual)).withContext(`${label}: expected ${expected}, got NaN`).toBeFalse();
    const allowed = Math.max(FIXTURE_TOLERANCE, FIXTURE_TOLERANCE * Math.abs(expected));
    expect(Math.abs(actual - expected))
        .withContext(`${label}: expected ${expected}, got ${actual}`)
        .toBeLessThanOrEqual(allowed);
}

describe('TruncatedBandpassFilter', () => {
    for (const referenceCase of REFERENCE_CASES) {
        it(`matches reference fixture ${referenceCase.name}`, () => {
            const indicator = new TruncatedBandpassFilter(referenceCase.params);
            for (let barIndex = 0; barIndex < testdata.testInput.length; barIndex += 1) {
                const computed = indicator.update(testdata.testInput[barIndex]);
                assertCloseOrNaN(
                    computed.truncatedBandpass,
                    referenceCase.expectedBPT[barIndex],
                    `${referenceCase.name}[${barIndex}].bpt`,
                );
                assertCloseOrNaN(
                    computed.bandpass,
                    referenceCase.expectedBP[barIndex],
                    `${referenceCase.name}[${barIndex}].bp`,
                );
            }
            expect(indicator.isPrimed()).toBeTrue();
        });
    }

    it('handles staged warmups, impulse finite support, reset, NaN, and overflow transactionally', () => {
        for (const length of [1, 2, 10, 97]) {
            const indicator = new TruncatedBandpassFilter({ period: 20, bandwidth: 0.1, length });
            expect(indicator.warmupBars).toBe(Math.max(3, length + 1));
            for (let barIndex = 0; barIndex < 101; barIndex += 1) {
                const computed = indicator.update(testdata.testInput[barIndex]);
                expect(Number.isNaN(computed.bandpass)).toBe(barIndex < 3);
                expect(Number.isNaN(computed.truncatedBandpass)).toBe(barIndex < length + 1);
                expect(indicator.isBandpassPrimed()).toBe(barIndex >= 3);
                expect(indicator.isTruncatedPrimed()).toBe(barIndex >= length + 1);
                expect(indicator.isPrimed()).toBe(barIndex >= Math.max(3, length + 1));
            }
        }

        const impulseFilter = TruncatedBandpassFilter.default();
        const spikeBar = 30;
        const impulseOutputs = Array.from({ length: 100 }, (_, barIndex) =>
            impulseFilter.update(barIndex === spikeBar ? 1.0 : 0.0),
        );
        expect(impulseOutputs[spikeBar + 11].truncatedBandpass).not.toBe(0.0);
        for (let barIndex = spikeBar + 12; barIndex < 100; barIndex += 1) {
            expect(impulseOutputs[barIndex].truncatedBandpass).toBe(0.0);
        }

        const subject = TruncatedBandpassFilter.default();
        for (let barIndex = 0; barIndex < 25; barIndex += 1) {
            subject.update(testdata.testInput[barIndex]);
        }
        const snapshot = subject.state();
        const missing = subject.update(Number.NaN);
        expect(Number.isNaN(missing.truncatedBandpass)).toBeTrue();
        expect(Number.isNaN(missing.bandpass)).toBeTrue();
        expect(subject.state()).toEqual(snapshot);

        expect(() => subject.update(Number.POSITIVE_INFINITY)).toThrow();
        expect(subject.state()).toEqual(snapshot);
        expect(() => subject.update(Number.NEGATIVE_INFINITY)).toThrow();
        expect(subject.state()).toEqual(snapshot);

        const extreme = new TruncatedBandpassFilter({ period: 20, bandwidth: 0.1, length: 1 });
        extreme.update(0.0);
        extreme.update(-1e308);
        extreme.update(0.0);
        const extremeSnapshot = extreme.state();
        expect(() => extreme.update(1e308)).toThrow();
        expect(extreme.state()).toEqual(extremeSnapshot);

        subject.reset();
        expect(subject.isPrimed()).toBeFalse();
        expect(subject.samplesSeen).toBe(0);
        expect(Number.isNaN(subject.truncatedBandpass)).toBeTrue();
        expect(Number.isNaN(subject.bandpass)).toBeTrue();
    });

    it('verifies mnemonics, metadata, descriptor, entities, and factory', () => {
        expect(truncatedBandpassFilterMnemonic(defaultParams())).toBe('tbpf(20, 0.1, 10)');
        expect(truncatedBandpassFilterBandpassMnemonic(defaultParams())).toBe('tbpf-bp(20, 0.1, 10)');
        expect(
            truncatedBandpassFilterMnemonic({
                period: 14,
                bandwidth: 0.25,
                length: 7,
                barComponent: BarComponent.Median,
            }),
        ).toBe('tbpf(14, 0.25, 7, hl/2)');
        expect(
            truncatedBandpassFilterMnemonic({
                period: 14,
                bandwidth: 0.25,
                length: 7,
                quoteComponent: QuoteComponent.Bid,
            }),
        ).toBe('tbpf(14, 0.25, 7, b)');
        expect(
            truncatedBandpassFilterMnemonic({
                period: 14,
                bandwidth: 0.25,
                length: 7,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('tbpf(14, 0.25, 7, v)');
        expect(
            truncatedBandpassFilterMnemonic({
                period: 14,
                bandwidth: 0.25,
                length: 7,
                barComponent: BarComponent.Typical,
                quoteComponent: QuoteComponent.Ask,
            }),
        ).toBe('tbpf(14, 0.25, 7, hlc/3, a)');
        expect(
            truncatedBandpassFilterMnemonic({
                period: 14,
                bandwidth: 0.25,
                length: 7,
                barComponent: BarComponent.Typical,
                quoteComponent: QuoteComponent.Ask,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('tbpf(14, 0.25, 7, hlc/3, a, v)');

        const descriptor = descriptorOf(IndicatorIdentifier.TruncatedBandpassFilter);
        expect(descriptor).toBeDefined();
        expect(descriptor?.family).toBe('John Ehlers');
        expect(descriptor?.adaptivity).toBe(Adaptivity.Static);
        expect(descriptor?.inputRequirement).toBe(InputRequirement.ScalarInput);
        expect(descriptor?.volumeUsage).toBe(VolumeUsage.NoVolume);
        expect(descriptor?.outputs.length).toBe(2);
        expect(descriptor?.outputs[0].role).toBe(Role.Oscillator);
        expect(descriptor?.outputs[0].pane).toBe(Pane.Own);
        expect(descriptor?.outputs[1].role).toBe(Role.Oscillator);
        expect(descriptor?.outputs[1].pane).toBe(Pane.Own);

        const indicator = TruncatedBandpassFilter.default();
        const meta = indicator.metadata();
        expect(meta.identifier).toBe(IndicatorIdentifier.TruncatedBandpassFilter);
        expect(meta.mnemonic).toBe('tbpf(20, 0.1, 10)');
        expect(meta.description).toBe('Truncated bandpass filter tbpf(20, 0.1, 10)');
        expect(meta.outputs.length).toBe(2);
        expect(meta.outputs[TruncatedBandpassFilterOutput.TruncatedBandpass].shape).toBe(Shape.Scalar);
        expect(meta.outputs[TruncatedBandpassFilterOutput.TruncatedBandpass].mnemonic).toBe('tbpf(20, 0.1, 10)');
        expect(meta.outputs[TruncatedBandpassFilterOutput.Bandpass].shape).toBe(Shape.Scalar);
        expect(meta.outputs[TruncatedBandpassFilterOutput.Bandpass].mnemonic).toBe('tbpf-bp(20, 0.1, 10)');

        const entityIndicator = TruncatedBandpassFilter.default();
        const timestamp = new Date('2020-07-01T00:00:00Z');
        for (let barIndex = 0; barIndex < 20; barIndex += 1) {
            const bar = new Bar();
            bar.time = timestamp;
            bar.open = testdata.testOpen[barIndex];
            bar.high = testdata.testHigh[barIndex];
            bar.low = testdata.testLow[barIndex];
            bar.close = testdata.testInput[barIndex];
            bar.volume = 1000;
            const outputs = entityIndicator.updateBar(bar);
            if (barIndex === 19) {
                assertCloseOrNaN(
                    (outputs[0] as Scalar).value,
                    testdata.expectedP20_B0_1_L10_BPT[19],
                    'updateBar[19].bpt',
                );
                assertCloseOrNaN(
                    (outputs[1] as Scalar).value,
                    testdata.expectedP20_B0_1_L10_BP[19],
                    'updateBar[19].bp',
                );
            }
        }
        const scalarSample = new Scalar();
        scalarSample.time = timestamp;
        scalarSample.value = testdata.testInput[20];
        assertCloseOrNaN(
            (entityIndicator.updateScalar(scalarSample)[0] as Scalar).value,
            testdata.expectedP20_B0_1_L10_BPT[20],
            'updateScalar[20].bpt',
        );

        const quoteSample = new Quote();
        quoteSample.time = timestamp;
        quoteSample.bidPrice = testdata.testInput[21] - 0.5;
        quoteSample.askPrice = testdata.testInput[21] + 0.5;
        quoteSample.bidSize = 1;
        quoteSample.askSize = 1;
        assertCloseOrNaN(
            (entityIndicator.updateQuote(quoteSample)[0] as Scalar).value,
            testdata.expectedP20_B0_1_L10_BPT[21],
            'updateQuote[21].bpt',
        );

        const tradeSample = new Trade();
        tradeSample.time = timestamp;
        tradeSample.price = testdata.testInput[22];
        tradeSample.volume = 10;
        assertCloseOrNaN(
            (entityIndicator.updateTrade(tradeSample)[0] as Scalar).value,
            testdata.expectedP20_B0_1_L10_BPT[22],
            'updateTrade[22].bpt',
        );

        const factoryDefault = createIndicator(IndicatorIdentifier.TruncatedBandpassFilter, {});
        expect(factoryDefault.metadata().mnemonic).toBe('tbpf(20, 0.1, 10)');
        const factoryCustom = createIndicator(IndicatorIdentifier.TruncatedBandpassFilter, {
            period: 14,
            bandwidth: 0.25,
            length: 7,
            barComponent: BarComponent.Median,
        });
        expect(factoryCustom.metadata().mnemonic).toBe('tbpf(14, 0.25, 7, hl/2)');

        for (const badParams of [
            { unknown: 1 },
            { period: null },
            { period: 2 },
            { period: 20.5 },
            { length: 0 },
            { length: 98 },
            { bandwidth: 0 },
            { bandwidth: 5 },
            { bandwidth: 1e-100 },
        ]) {
            expect(() =>
                createIndicator(
                    IndicatorIdentifier.TruncatedBandpassFilter,
                    badParams as Record<string, unknown>,
                ),
            ).toThrow();
        }
    });
});
