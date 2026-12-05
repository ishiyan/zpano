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
    MedianAverageAdaptiveFilter,
    MedianAverageAdaptiveFilterOutput,
    MedianAverageAdaptiveFilterParams,
    defaultParams,
    formatNumber,
    medianAverageAdaptiveFilterMnemonic,
} from './median-average-adaptive-filter';
import * as testdata from './testdata';

const FIXTURE_TOLERANCE = 3e-12;
const EXACT_TOLERANCE = 1e-13;

interface ReferenceCase {
    readonly name: string;
    readonly params: MedianAverageAdaptiveFilterParams;
    readonly expected: readonly number[];
}

const REFERENCE_CASES: readonly ReferenceCase[] = [
    { name: 'T0', params: { threshold: 0.0 }, expected: testdata.expectedT0 },
    { name: 'T0_0001', params: { threshold: 0.0001 }, expected: testdata.expectedT0_0001 },
    { name: 'T0_0005', params: { threshold: 0.0005 }, expected: testdata.expectedT0_0005 },
    { name: 'T0_001', params: { threshold: 0.001 }, expected: testdata.expectedT0_001 },
    { name: 'T0_002', params: { threshold: 0.002 }, expected: testdata.expectedT0_002 },
    { name: 'T0_003', params: { threshold: 0.003 }, expected: testdata.expectedT0_003 },
    { name: 'T0_005', params: { threshold: 0.005 }, expected: testdata.expectedT0_005 },
    { name: 'T0_01', params: { threshold: 0.01 }, expected: testdata.expectedT0_01 },
    { name: 'T0_02', params: { threshold: 0.02 }, expected: testdata.expectedT0_02 },
    { name: 'T0_05', params: { threshold: 0.05 }, expected: testdata.expectedT0_05 },
    { name: 'T0_1', params: { threshold: 0.1 }, expected: testdata.expectedT0_1 },
    { name: 'T0_199', params: { threshold: 0.199 }, expected: testdata.expectedT0_199 },
    { name: 'T0_2', params: { threshold: 0.2 }, expected: testdata.expectedT0_2 },
    { name: 'T0_25', params: { threshold: 0.25 }, expected: testdata.expectedT0_25 },
];

function chronologicalOracle(prices: readonly number[], threshold: number): number[] {
    const smooth = new Array<number>(prices.length).fill(0.0);
    const trialHistory = new Array<number>(prices.length).fill(0.0);
    const filterHistory = new Array<number>(prices.length).fill(0.0);
    const outputs: number[] = [];

    for (let barIndex = 0; barIndex < prices.length; barIndex++) {
        if (barIndex >= 3) {
            smooth[barIndex] =
                (prices[barIndex] +
                    2.0 * prices[barIndex - 1] +
                    2.0 * prices[barIndex - 2] +
                    prices[barIndex - 3]) /
                6.0;
        }
        if (barIndex < 38) {
            outputs.push(Number.NaN);
            continue;
        }
        const previousTrial = trialHistory[barIndex - 1];
        let length = 39;
        let difference = 0.2;
        let trial = previousTrial;
        while (difference > threshold) {
            const ordered = smooth
                .slice(barIndex - length + 1, barIndex + 1)
                .sort((left, right) => left - right);
            const middle = ordered[Math.floor((length - 1) / 2)];
            trial =
                (2.0 / (length + 1.0)) * smooth[barIndex] +
                (1.0 - 2.0 / (length + 1.0)) * previousTrial;
            if (middle !== 0.0) {
                difference = Math.abs(middle - trial) / middle;
            }
            length -= 2;
            if (length <= 0) {
                break;
            }
        }
        const selected = Math.max(3, length);
        filterHistory[barIndex] =
            (2.0 / (selected + 1.0)) * smooth[barIndex] +
            (1.0 - 2.0 / (selected + 1.0)) * filterHistory[barIndex - 1];
        trialHistory[barIndex] = trial;
        outputs.push(filterHistory[barIndex]);
    }
    return outputs;
}

function expectCloseOrNaN(
    actual: number,
    expected: number,
    tolerance: number,
    context: string,
): void {
    if (Number.isNaN(expected)) {
        expect(Number.isNaN(actual)).withContext(context).toBeTrue();
        return;
    }
    expect(Number.isFinite(actual)).withContext(context).toBeTrue();
    const scale = Math.max(1.0, Math.abs(expected));
    expect(Math.abs(actual - expected)).withContext(context).toBeLessThanOrEqual(tolerance * scale);
}

describe('MedianAverageAdaptiveFilter', () => {
    it('matches all 14 reference fixtures across 252 bars', () => {
        expect(testdata.testInput.length).toBe(252);
        for (const rc of REFERENCE_CASES) {
            expect(rc.expected.length).withContext(rc.name).toBe(252);
            const indicator = new MedianAverageAdaptiveFilter(rc.params);
            expect(indicator.warmupBars).toBe(38);
            expect(indicator.isPrimed()).toBeFalse();
            expect(Number.isNaN(indicator.value)).toBeTrue();

            const exactExpected = chronologicalOracle(testdata.testInput, rc.params.threshold ?? 0.002);
            for (let barIndex = 0; barIndex < testdata.testInput.length; barIndex++) {
                const actual = indicator.update(testdata.testInput[barIndex]);
                expect(indicator.samplesSeen).toBe(barIndex + 1);
                expect(indicator.isPrimed()).toBe(barIndex >= 38);
                expectCloseOrNaN(actual, rc.expected[barIndex], FIXTURE_TOLERANCE, `${rc.name}[${barIndex}]`);
                expectCloseOrNaN(actual, exactExpected[barIndex], EXACT_TOLERANCE, `${rc.name} exact[${barIndex}]`);
                expectCloseOrNaN(indicator.value, rc.expected[barIndex], FIXTURE_TOLERANCE, `${rc.name} value[${barIndex}]`);
            }
            expect(indicator.isPrimed()).toBeTrue();
        }
    });

    it('formats mnemonics, metadata, and descriptor accurately', () => {
        expect(formatNumber(-0)).toBe('0');
        expect(medianAverageAdaptiveFilterMnemonic()).toBe('maaf(0.002)');
        expect(medianAverageAdaptiveFilterMnemonic({ threshold: 0 })).toBe('maaf(0)');
        expect(
            medianAverageAdaptiveFilterMnemonic({
                threshold: 0.002,
                barComponent: DefaultBarComponent,
                quoteComponent: DefaultQuoteComponent,
                tradeComponent: DefaultTradeComponent,
            }),
        ).toBe('maaf(0.002)');
        expect(
            medianAverageAdaptiveFilterMnemonic({
                threshold: 0.002,
                barComponent: BarComponent.Median,
            }),
        ).toBe('maaf(0.002, hl/2)');
        expect(
            medianAverageAdaptiveFilterMnemonic({
                threshold: 0.002,
                quoteComponent: QuoteComponent.Bid,
            }),
        ).toBe('maaf(0.002, b)');
        expect(
            medianAverageAdaptiveFilterMnemonic({
                threshold: 0.002,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('maaf(0.002, v)');
        expect(
            medianAverageAdaptiveFilterMnemonic({
                threshold: 0.01,
                barComponent: BarComponent.Open,
                quoteComponent: QuoteComponent.Bid,
            }),
        ).toBe('maaf(0.01, o, b)');
        expect(
            medianAverageAdaptiveFilterMnemonic({
                threshold: 0.01,
                barComponent: BarComponent.High,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('maaf(0.01, h, v)');
        expect(
            medianAverageAdaptiveFilterMnemonic({
                threshold: 0.01,
                quoteComponent: QuoteComponent.Ask,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('maaf(0.01, a, v)');
        expect(
            medianAverageAdaptiveFilterMnemonic({
                threshold: 0.01,
                barComponent: BarComponent.Average,
                quoteComponent: QuoteComponent.Ask,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('maaf(0.01, ohlc/4, a, v)');

        expect(MedianAverageAdaptiveFilterOutput.Value).toBe(0);

        const indicator = new MedianAverageAdaptiveFilter(defaultParams());
        const meta = indicator.metadata();
        expect(meta.identifier).toBe(IndicatorIdentifier.MedianAverageAdaptiveFilter);
        expect(meta.mnemonic).toBe('maaf(0.002)');
        expect(meta.description).toBe('Median-average adaptive filter maaf(0.002)');
        expect(meta.outputs.length).toBe(1);
        expect(meta.outputs[0].kind).toBe(0);
        expect(meta.outputs[0].shape).toBe(Shape.Scalar);
        expect(meta.outputs[0].mnemonic).toBe('maaf(0.002)');
        expect(meta.outputs[0].description).toBe('Median-average adaptive filter maaf(0.002)');

        const descriptor = descriptorOf(IndicatorIdentifier.MedianAverageAdaptiveFilter);
        expect(descriptor).toBeDefined();
        expect(descriptor!.family).toBe('John Ehlers');
        expect(descriptor!.adaptivity).toBe(Adaptivity.Adaptive);
        expect(descriptor!.inputRequirement).toBe(InputRequirement.ScalarInput);
        expect(descriptor!.volumeUsage).toBe(VolumeUsage.NoVolume);
        expect(descriptor!.outputs.length).toBe(1);
        expect(descriptor!.outputs[0].kind).toBe(0);
        expect(descriptor!.outputs[0].shape).toBe(Shape.Scalar);
        expect(descriptor!.outputs[0].role).toBe(Role.Smoother);
        expect(descriptor!.outputs[0].pane).toBe(Pane.Price);
    });

    it('routes Bar, Quote, Trade, and Scalar entities identically', () => {
        const viaBarClose = MedianAverageAdaptiveFilter.default();
        const viaBarMedian = new MedianAverageAdaptiveFilter({
            threshold: 0.002,
            barComponent: BarComponent.Median,
        });
        const viaBarMedianRef = MedianAverageAdaptiveFilter.default();
        const viaScalar = MedianAverageAdaptiveFilter.default();
        const viaQuote = MedianAverageAdaptiveFilter.default();
        const viaTrade = MedianAverageAdaptiveFilter.default();

        for (let barIndex = 0; barIndex < testdata.testInput.length; barIndex++) {
            const stamp = new Date(Date.UTC(2026, 4, 1 + barIndex));
            const closePrice = testdata.testInput[barIndex];
            const highPrice = testdata.testHigh[barIndex];
            const lowPrice = testdata.testLow[barIndex];
            const openPrice = testdata.testOpen[barIndex];

            const bar = new Bar({
                time: stamp,
                open: openPrice,
                high: highPrice,
                low: lowPrice,
                close: closePrice,
                volume: 1000,
            });
            const scalar = new Scalar({ time: stamp, value: closePrice });
            const quote = new Quote({
                time: stamp,
                bidPrice: closePrice,
                askPrice: closePrice,
                bidSize: 10,
                askSize: 10,
            });
            const trade = new Trade({ time: stamp, price: closePrice, volume: 50 });

            const barOut = (viaBarClose.updateBar(bar)[0] as Scalar).value;
            const scalarOut = (viaScalar.updateScalar(scalar)[0] as Scalar).value;
            const quoteOut = (viaQuote.updateQuote(quote)[0] as Scalar).value;
            const tradeOut = (viaTrade.updateTrade(trade)[0] as Scalar).value;

            expectCloseOrNaN(barOut, testdata.expectedT0_002[barIndex], FIXTURE_TOLERANCE, 'bar close');
            expectCloseOrNaN(barOut, scalarOut, EXACT_TOLERANCE, 'bar vs scalar');
            expectCloseOrNaN(quoteOut, scalarOut, EXACT_TOLERANCE, 'quote vs scalar');
            expectCloseOrNaN(tradeOut, scalarOut, EXACT_TOLERANCE, 'trade vs scalar');

            const barMedOut = (viaBarMedian.updateBar(bar)[0] as Scalar).value;
            const expectedMed = viaBarMedianRef.update(0.5 * (highPrice + lowPrice));
            expectCloseOrNaN(barMedOut, expectedMed, EXACT_TOLERANCE, 'bar median');
        }
    });

    it('enforces edge branches, NaN/Inf atomicity, reset, and strict factory validation', () => {
        for (const badThreshold of [-0.01, Number.NaN, Number.POSITIVE_INFINITY, Number.NEGATIVE_INFINITY]) {
            expect(() => new MedianAverageAdaptiveFilter({ threshold: badThreshold })).toThrow();
        }

        const zeroStream = new MedianAverageAdaptiveFilter({ threshold: 0 });
        for (let step = 0; step < 45; step++) {
            const computed = zeroStream.update(0.0);
            if (zeroStream.isPrimed()) {
                expect(computed).toBe(0.0);
                expect(zeroStream.trialCount).toBe(20);
                expect(zeroStream.selectedLength).toBe(3);
            }
        }

        const sentinelStream = new MedianAverageAdaptiveFilter({ threshold: 0.2 });
        for (const closePrice of testdata.testInput.slice(0, 50)) {
            sentinelStream.update(closePrice);
        }
        expect(sentinelStream.evaluatedLength).toBeNull();
        expect(sentinelStream.trialCount).toBe(0);
        expect(sentinelStream.selectedLength).toBe(39);

        const subject = new MedianAverageAdaptiveFilter({ threshold: 0.005 });
        for (let barIndex = 0; barIndex < testdata.testInput.length; barIndex++) {
            if (barIndex === 0 || barIndex === 3 || barIndex === 38 || barIndex === 80) {
                const beforeState = subject.state;
                expect(Number.isNaN(subject.update(Number.NaN))).toBeTrue();
                expect(subject.state).toEqual(beforeState);
            }
            const snapshot = subject.state;
            expect(() => subject.update(Number.POSITIVE_INFINITY)).toThrow();
            expect(() => subject.update(Number.NEGATIVE_INFINITY)).toThrow();
            expect(subject.state).toEqual(snapshot);

            expectCloseOrNaN(
                subject.update(testdata.testInput[barIndex]),
                testdata.expectedT0_005[barIndex],
                FIXTURE_TOLERANCE,
                `nan skip[${barIndex}]`,
            );
        }

        const overflowing = MedianAverageAdaptiveFilter.default();
        for (let step = 0; step < 3; step++) {
            overflowing.update(1e308);
        }
        const overflowSnapshot = overflowing.state;
        expect(() => overflowing.update(1e308)).toThrow();
        expect(overflowing.state).toEqual(overflowSnapshot);

        subject.reset();
        expect(subject.isPrimed()).toBeFalse();
        expect(subject.samplesSeen).toBe(0);
        expect(Number.isNaN(subject.value)).toBeTrue();
        for (let barIndex = 0; barIndex < testdata.testInput.length; barIndex++) {
            expectCloseOrNaN(
                subject.update(testdata.testInput[barIndex]),
                testdata.expectedT0_005[barIndex],
                FIXTURE_TOLERANCE,
                `reset[${barIndex}]`,
            );
        }

        const defaultInd = createIndicator(IndicatorIdentifier.MedianAverageAdaptiveFilter, {});
        expect(defaultInd.metadata().mnemonic).toBe('maaf(0.002)');

        const zeroInd = createIndicator(IndicatorIdentifier.MedianAverageAdaptiveFilter, { threshold: 0 });
        expect(zeroInd.metadata().mnemonic).toBe('maaf(0)');

        const customInd = createIndicator(IndicatorIdentifier.MedianAverageAdaptiveFilter, {
            threshold: 0.005,
            barComponent: BarComponent.Median,
        });
        expect(customInd.metadata().mnemonic).toBe('maaf(0.005, hl/2)');

        for (const badParams of [
            { unknown: 1 },
            { threshold: null },
            { threshold: -0.001 },
            { threshold: true },
            { threshold: '0.002' },
        ]) {
            expect(() =>
                createIndicator(
                    IndicatorIdentifier.MedianAverageAdaptiveFilter,
                    badParams as Record<string, unknown>,
                ),
            ).toThrow();
        }
    });
});
