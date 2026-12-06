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
    OneEuroFilter,
    OneEuroFilterOutput,
    OneEuroFilterParams,
    defaultParams,
    formatNumber,
    oneEuroFilterMnemonic,
} from './one-euro-filter';
import * as testdata from './testdata';

const FIXTURE_TOLERANCE = 1e-13;
const EXACT_TOLERANCE = 1e-14;

interface ReferenceCase {
    readonly name: string;
    readonly params: OneEuroFilterParams;
    readonly expected: readonly number[];
}

const REFERENCE_CASES: readonly ReferenceCase[] = [
    { name: 'PM2_B0', params: { periodMin: 2.0, beta: 0.0 }, expected: testdata.expectedPM2_B0 },
    { name: 'PM2_B0_2', params: { periodMin: 2.0, beta: 0.2 }, expected: testdata.expectedPM2_B0_2 },
    { name: 'PM2_B2', params: { periodMin: 2.0, beta: 2.0 }, expected: testdata.expectedPM2_B2 },
    { name: 'PM2_Bm0_2', params: { periodMin: 2.0, beta: -0.2 }, expected: testdata.expectedPM2_Bm0_2 },
    { name: 'PM10_B0', params: { periodMin: 10.0, beta: 0.0 }, expected: testdata.expectedPM10_B0 },
    { name: 'PM10_B0_2', params: { periodMin: 10.0, beta: 0.2 }, expected: testdata.expectedPM10_B0_2 },
    { name: 'PM10_B2', params: { periodMin: 10.0, beta: 2.0 }, expected: testdata.expectedPM10_B2 },
    { name: 'PM10_Bm0_2', params: { periodMin: 10.0, beta: -0.2 }, expected: testdata.expectedPM10_Bm0_2 },
    { name: 'PM30_B0', params: { periodMin: 30.0, beta: 0.0 }, expected: testdata.expectedPM30_B0 },
    { name: 'PM30_B0_2', params: { periodMin: 30.0, beta: 0.2 }, expected: testdata.expectedPM30_B0_2 },
    { name: 'PM30_B2', params: { periodMin: 30.0, beta: 2.0 }, expected: testdata.expectedPM30_B2 },
    { name: 'PM30_Bm0_2', params: { periodMin: 30.0, beta: -0.2 }, expected: testdata.expectedPM30_Bm0_2 },
];

function chronologicalOracle(prices: readonly number[], periodMin: number, beta: number): number[] {
    if (prices.length === 0) {
        return [];
    }
    const alphaDx = (2.0 * Math.PI) / (4.0 * Math.PI + 10.0);
    let smoothedDx = 0.0;
    const outputs = new Array<number>(prices.length);
    outputs[0] = prices[0];

    for (let barIndex = 1; barIndex < prices.length; barIndex++) {
        const diff = prices[barIndex] - prices[barIndex - 1];
        smoothedDx = alphaDx * diff + (1.0 - alphaDx) * smoothedDx;
        const cutoff = periodMin + beta * Math.abs(smoothedDx);
        const alpha = (2.0 * Math.PI) / (4.0 * Math.PI + cutoff);
        outputs[barIndex] = alpha * prices[barIndex] + (1.0 - alpha) * outputs[barIndex - 1];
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
    expect(Math.abs(actual - expected) <= tolerance * scale)
        .withContext(`${context}: expected ${expected}, got ${actual}`)
        .toBeTrue();
}

describe('OneEuroFilter', () => {
    it('matches all 12 reference fixtures and chronological oracle', () => {
        expect(testdata.testInput.length).toBe(252);
        expect(OneEuroFilterOutput.Value).toBe(0);

        for (const rc of REFERENCE_CASES) {
            expect(rc.expected.length).toBe(252);
            const indicator = new OneEuroFilter(rc.params);
            expect(indicator.warmupBars).toBe(0);
            expect(indicator.isPrimed()).toBeFalse();
            expect(Number.isNaN(indicator.value)).toBeTrue();

            const exactExpected = chronologicalOracle(
                testdata.testInput,
                indicator.periodMin,
                indicator.beta,
            );

            for (let barIndex = 0; barIndex < testdata.testInput.length; barIndex++) {
                const price = testdata.testInput[barIndex];
                const actual = indicator.update(price);
                expect(indicator.isPrimed()).toBeTrue();
                if (barIndex === 0) {
                    expect(actual).toBe(price);
                }
                expectCloseOrNaN(
                    actual,
                    rc.expected[barIndex],
                    FIXTURE_TOLERANCE,
                    `${rc.name}[${barIndex}]`,
                );
                expectCloseOrNaN(
                    actual,
                    exactExpected[barIndex],
                    EXACT_TOLERANCE,
                    `${rc.name} exact[${barIndex}]`,
                );
                expectCloseOrNaN(
                    indicator.value,
                    rc.expected[barIndex],
                    FIXTURE_TOLERANCE,
                    `${rc.name} value[${barIndex}]`,
                );
            }
            expect(indicator.samplesSeen).toBe(252);
        }
    });

    it('builds mnemonics, metadata, and descriptor accurately', () => {
        expect(formatNumber(-0)).toBe('0');

        const mnemonicCases: Array<[OneEuroFilterParams | undefined, string]> = [
            [undefined, 'oef(10, 0.2)'],
            [defaultParams(), 'oef(10, 0.2)'],
            [{ periodMin: 2, beta: 0 }, 'oef(2, 0)'],
            [{ periodMin: 10, beta: -0 }, 'oef(10, 0)'],
            [{ periodMin: 10, beta: -0.2 }, 'oef(10, -0.2)'],
            [{ periodMin: 2.5, beta: 0.2 }, 'oef(2.5, 0.2)'],
            [
                {
                    periodMin: 10,
                    beta: 0.2,
                    barComponent: DefaultBarComponent,
                    quoteComponent: DefaultQuoteComponent,
                    tradeComponent: DefaultTradeComponent,
                },
                'oef(10, 0.2)',
            ],
            [{ periodMin: 10, beta: 0.2, barComponent: BarComponent.Median }, 'oef(10, 0.2, hl/2)'],
            [{ periodMin: 10, beta: 0.2, quoteComponent: QuoteComponent.Bid }, 'oef(10, 0.2, b)'],
            [{ periodMin: 10, beta: 0.2, tradeComponent: TradeComponent.Volume }, 'oef(10, 0.2, v)'],
            [
                { periodMin: 10, beta: 0.2, barComponent: BarComponent.Open, quoteComponent: QuoteComponent.Bid },
                'oef(10, 0.2, o, b)',
            ],
            [
                { periodMin: 10, beta: 0.2, barComponent: BarComponent.High, tradeComponent: TradeComponent.Volume },
                'oef(10, 0.2, h, v)',
            ],
            [
                { periodMin: 10, beta: 0.2, quoteComponent: QuoteComponent.Ask, tradeComponent: TradeComponent.Volume },
                'oef(10, 0.2, a, v)',
            ],
            [
                {
                    periodMin: 30,
                    beta: -0.2,
                    barComponent: BarComponent.Average,
                    quoteComponent: QuoteComponent.Ask,
                    tradeComponent: TradeComponent.Volume,
                },
                'oef(30, -0.2, ohlc/4, a, v)',
            ],
        ];

        for (const [params, want] of mnemonicCases) {
            expect(oneEuroFilterMnemonic(params)).toBe(want);
            const ind = new OneEuroFilter(params);
            expect(ind.metadata().mnemonic).toBe(want);
        }

        const defaultInd = OneEuroFilter.default();
        const meta = defaultInd.metadata();
        expect(meta.identifier).toBe(IndicatorIdentifier.OneEuroFilter);
        expect(meta.mnemonic).toBe('oef(10, 0.2)');
        expect(meta.description).toBe('One Euro filter oef(10, 0.2)');
        expect(meta.outputs.length).toBe(1);
        expect(meta.outputs[0].kind).toBe(0);
        expect(meta.outputs[0].shape).toBe(Shape.Scalar);
        expect(meta.outputs[0].mnemonic).toBe('oef(10, 0.2)');
        expect(meta.outputs[0].description).toBe('One Euro filter oef(10, 0.2)');

        const descriptor = descriptorOf(IndicatorIdentifier.OneEuroFilter);
        expect(descriptor).toBeDefined();
        expect(descriptor!.family).toBe('John Ehlers');
        expect(descriptor!.adaptivity).toBe(Adaptivity.Adaptive);
        expect(descriptor!.inputRequirement).toBe(InputRequirement.ScalarInput);
        expect(descriptor!.volumeUsage).toBe(VolumeUsage.NoVolume);
        expect(descriptor!.outputs.length).toBe(1);
        expect(descriptor!.outputs[0].role).toBe(Role.Smoother);
        expect(descriptor!.outputs[0].pane).toBe(Pane.Price);
    });

    it('routes bar, scalar, quote, and trade entities identically', () => {
        const viaBarClose = OneEuroFilter.default();
        const viaBarMedian = new OneEuroFilter({ barComponent: BarComponent.Median });
        const viaBarMedianRef = OneEuroFilter.default();
        const viaScalar = OneEuroFilter.default();
        const viaQuote = OneEuroFilter.default();
        const viaTrade = OneEuroFilter.default();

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

            expectCloseOrNaN(barOut, testdata.expectedPM10_B0_2[barIndex], FIXTURE_TOLERANCE, 'bar close');
            expectCloseOrNaN(barOut, scalarOut, EXACT_TOLERANCE, 'bar vs scalar');
            expectCloseOrNaN(quoteOut, scalarOut, EXACT_TOLERANCE, 'quote vs scalar');
            expectCloseOrNaN(tradeOut, scalarOut, EXACT_TOLERANCE, 'trade vs scalar');

            const barMedOut = (viaBarMedian.updateBar(bar)[0] as Scalar).value;
            const expectedMed = viaBarMedianRef.update(0.5 * (highPrice + lowPrice));
            expectCloseOrNaN(barMedOut, expectedMed, EXACT_TOLERANCE, 'bar median');
        }
    });

    it('enforces edge branches, NaN/Inf atomicity, reset, and strict factory validation', () => {
        for (const badPeriod of [0, -0.01, -10, Number.NaN, Number.POSITIVE_INFINITY, Number.NEGATIVE_INFINITY]) {
            expect(() => new OneEuroFilter({ periodMin: badPeriod })).toThrow();
        }
        for (const badBeta of [Number.NaN, Number.POSITIVE_INFINITY, Number.NEGATIVE_INFINITY]) {
            expect(() => new OneEuroFilter({ beta: badBeta })).toThrow();
        }

        const zeroStream = OneEuroFilter.default();
        expect(zeroStream.update(0.0)).toBe(0.0);
        expect(zeroStream.isPrimed()).toBeTrue();
        const stepResponse = zeroStream.update(10.0);
        expect(stepResponse > 0.0 && stepResponse < 10.0).toBeTrue();

        const constantStream = OneEuroFilter.default();
        for (let step = 0; step < 30; step++) {
            expect(constantStream.update(42.5)).toBe(42.5);
        }

        const sharpening = new OneEuroFilter({ periodMin: 1.0, beta: -2.0 });
        sharpening.update(100.0);
        const cutoffFailSnapshot = sharpening.state;
        expect(() => sharpening.update(110.0)).toThrow();
        expect(sharpening.state).toEqual(cutoffFailSnapshot);
        const recovered = sharpening.update(100.5);
        expect(recovered > 100.0 && recovered < 100.5).toBeTrue();

        const subject = OneEuroFilter.default();
        for (let barIndex = 0; barIndex < testdata.testInput.length; barIndex++) {
            if (barIndex === 0 || barIndex === 1 || barIndex === 50 || barIndex === 150) {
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
                testdata.expectedPM10_B0_2[barIndex],
                FIXTURE_TOLERANCE,
                `nan skip[${barIndex}]`,
            );
        }

        subject.reset();
        expect(subject.isPrimed()).toBeFalse();
        expect(subject.samplesSeen).toBe(0);
        expect(Number.isNaN(subject.value)).toBeTrue();
        for (let barIndex = 0; barIndex < testdata.testInput.length; barIndex++) {
            expectCloseOrNaN(
                subject.update(testdata.testInput[barIndex]),
                testdata.expectedPM10_B0_2[barIndex],
                FIXTURE_TOLERANCE,
                `reset[${barIndex}]`,
            );
        }

        const defaultInd = createIndicator(IndicatorIdentifier.OneEuroFilter, {});
        expect(defaultInd.metadata().mnemonic).toBe('oef(10, 0.2)');

        const zeroBetaInd = createIndicator(IndicatorIdentifier.OneEuroFilter, { beta: 0 });
        expect(zeroBetaInd.metadata().mnemonic).toBe('oef(10, 0)');

        const customInd = createIndicator(IndicatorIdentifier.OneEuroFilter, {
            periodMin: 2.5,
            beta: -0.2,
            barComponent: BarComponent.Median,
        });
        expect(customInd.metadata().mnemonic).toBe('oef(2.5, -0.2, hl/2)');

        for (const badParams of [
            { unknown: 1 },
            { periodMin: null },
            { beta: null },
            { periodMin: 0 },
            { periodMin: -5 },
            { periodMin: true },
            { periodMin: '10' },
            { beta: true },
            { beta: '0.2' },
            { period_min: 10 },
        ]) {
            expect(() =>
                createIndicator(
                    IndicatorIdentifier.OneEuroFilter,
                    badParams as Record<string, unknown>,
                ),
            ).toThrow();
        }
    });
});
