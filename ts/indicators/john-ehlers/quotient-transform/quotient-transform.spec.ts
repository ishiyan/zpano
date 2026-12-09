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
    DEFAULT_K,
    DEFAULT_LOWPASS_PERIOD,
    QuotientTransform,
    QuotientTransformOutput,
    QuotientTransformParams,
    defaultParams,
    formatNumber,
    quotientTransform,
    quotientTransformMnemonic,
} from './quotient-transform';
import * as testdata from './testdata';

const FIXTURE_TOLERANCE = 5e-14;
const EXACT_TOLERANCE = 1e-14;

interface ReferenceCase {
    readonly name: string;
    readonly params: QuotientTransformParams;
    readonly expected: readonly number[];
}

const REFERENCE_CASES: readonly ReferenceCase[] = [
    { name: 'LP30_Km0_999', params: { lowpassPeriod: 30.0, k: -0.999 }, expected: testdata.expectedLP30_Km0_999 },
    { name: 'LP30_Km0_85', params: { lowpassPeriod: 30.0, k: -0.85 }, expected: testdata.expectedLP30_Km0_85 },
    { name: 'LP30_Km0_4', params: { lowpassPeriod: 30.0, k: -0.4 }, expected: testdata.expectedLP30_Km0_4 },
    { name: 'LP30_K0', params: { lowpassPeriod: 30.0, k: 0.0 }, expected: testdata.expectedLP30_K0 },
    { name: 'LP30_K0_4', params: { lowpassPeriod: 30.0, k: 0.4 }, expected: testdata.expectedLP30_K0_4 },
    { name: 'LP30_K0_8', params: { lowpassPeriod: 30.0, k: 0.8 }, expected: testdata.expectedLP30_K0_8 },
    { name: 'LP30_K0_85', params: { lowpassPeriod: 30.0, k: 0.85 }, expected: testdata.expectedLP30_K0_85 },
    { name: 'LP30_K0_9', params: { lowpassPeriod: 30.0, k: 0.9 }, expected: testdata.expectedLP30_K0_9 },
    { name: 'LP30_K0_999', params: { lowpassPeriod: 30.0, k: 0.999 }, expected: testdata.expectedLP30_K0_999 },
    { name: 'LP2_K0_85', params: { lowpassPeriod: 2.0, k: 0.85 }, expected: testdata.expectedLP2_K0_85 },
    { name: 'LP2_K0_4', params: { lowpassPeriod: 2.0, k: 0.4 }, expected: testdata.expectedLP2_K0_4 },
    { name: 'LP5_K0_85', params: { lowpassPeriod: 5.0, k: 0.85 }, expected: testdata.expectedLP5_K0_85 },
    { name: 'LP5_K0_4', params: { lowpassPeriod: 5.0, k: 0.4 }, expected: testdata.expectedLP5_K0_4 },
    { name: 'LP10_K0_85', params: { lowpassPeriod: 10.0, k: 0.85 }, expected: testdata.expectedLP10_K0_85 },
    { name: 'LP10_K0_4', params: { lowpassPeriod: 10.0, k: 0.4 }, expected: testdata.expectedLP10_K0_4 },
    { name: 'LP20_K0_85', params: { lowpassPeriod: 20.0, k: 0.85 }, expected: testdata.expectedLP20_K0_85 },
    { name: 'LP20_K0_4', params: { lowpassPeriod: 20.0, k: 0.4 }, expected: testdata.expectedLP20_K0_4 },
    { name: 'LP30_5_K0_85', params: { lowpassPeriod: 30.5, k: 0.85 }, expected: testdata.expectedLP30_5_K0_85 },
    { name: 'LP30_5_K0_4', params: { lowpassPeriod: 30.5, k: 0.4 }, expected: testdata.expectedLP30_5_K0_4 },
    { name: 'LP60_K0_85', params: { lowpassPeriod: 60.0, k: 0.85 }, expected: testdata.expectedLP60_K0_85 },
    { name: 'LP60_K0_4', params: { lowpassPeriod: 60.0, k: 0.4 }, expected: testdata.expectedLP60_K0_4 },
    { name: 'LP100_K0_85', params: { lowpassPeriod: 100.0, k: 0.85 }, expected: testdata.expectedLP100_K0_85 },
    { name: 'LP100_K0_4', params: { lowpassPeriod: 100.0, k: 0.4 }, expected: testdata.expectedLP100_K0_4 },
    { name: 'LP252_K0_85', params: { lowpassPeriod: 252.0, k: 0.85 }, expected: testdata.expectedLP252_K0_85 },
];

function chronologicalOracle(prices: readonly number[], lowpassPeriod: number, kValue: number): number[] {
    const hpAngle = (Math.sqrt(2.0) * Math.PI) / 100.0;
    const alpha1 = (Math.cos(hpAngle) + Math.sin(hpAngle) - 1.0) / Math.cos(hpAngle);
    const hpGain = 1.0 - alpha1 / 2.0;
    const hpDecay = 1.0 - alpha1;

    const ssAngle = (Math.sqrt(2.0) * Math.PI) / lowpassPeriod;
    const a1 = Math.exp(-ssAngle);
    const c2 = 2.0 * a1 * Math.cos(ssAngle);
    const c3 = -a1 * a1;
    const c1 = 1.0 - c2 - c3;

    const hpSeries = new Array<number>(prices.length).fill(0.0);
    const filtSeries = new Array<number>(prices.length).fill(0.0);
    const peakSeries = new Array<number>(prices.length).fill(0.0);
    const normSeries = new Array<number>(prices.length).fill(0.0);
    const outputs = new Array<number>(prices.length).fill(Number.NaN);

    for (let barIndex = 0; barIndex < prices.length; barIndex++) {
        if (barIndex >= 2) {
            const secondDifference = prices[barIndex] - 2.0 * prices[barIndex - 1] + prices[barIndex - 2];
            hpSeries[barIndex] =
                hpGain * hpGain * secondDifference +
                2.0 * hpDecay * hpSeries[barIndex - 1] -
                hpDecay * hpDecay * hpSeries[barIndex - 2];
            filtSeries[barIndex] =
                (c1 * (hpSeries[barIndex] + hpSeries[barIndex - 1])) / 2.0 +
                c2 * filtSeries[barIndex - 1] +
                c3 * filtSeries[barIndex - 2];
            peakSeries[barIndex] = Math.max(0.991 * peakSeries[barIndex - 1], Math.abs(filtSeries[barIndex]));
            normSeries[barIndex] =
                peakSeries[barIndex] !== 0.0
                    ? filtSeries[barIndex] / peakSeries[barIndex]
                    : normSeries[barIndex - 1];
        }
        if (barIndex >= 4) {
            const xValue = normSeries[barIndex];
            outputs[barIndex] = (xValue + kValue) / (kValue * xValue + 1.0);
        }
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

describe('QuotientTransform', () => {
    it('matches all 24 reference fixtures and chronological oracle', () => {
        expect(testdata.testInput.length).toBe(252);
        expect(testdata.testHigh.length).toBe(252);
        expect(testdata.testLow.length).toBe(252);
        expect(testdata.testOpen.length).toBe(252);
        expect(QuotientTransformOutput.Value).toBe(0);

        for (const referenceCase of REFERENCE_CASES) {
            expect(referenceCase.expected.length).toBe(252);
            const indicator = new QuotientTransform(referenceCase.params);
            expect(indicator.warmupBars).toBe(4);
            expect(indicator.isPrimed()).toBeFalse();
            expect(Number.isNaN(indicator.value)).toBeTrue();

            const lowpassPeriod = referenceCase.params.lowpassPeriod ?? DEFAULT_LOWPASS_PERIOD;
            const kValue = referenceCase.params.k ?? DEFAULT_K;
            const oracle = chronologicalOracle(testdata.testInput, lowpassPeriod, kValue);

            for (let barIndex = 0; barIndex < testdata.testInput.length; barIndex++) {
                const actual = indicator.update(testdata.testInput[barIndex]);
                expect(indicator.isPrimed()).toBe(barIndex >= 4);
                if (barIndex >= 4) {
                    expect(actual >= -1.0 && actual <= 1.0).toBeTrue();
                }
                expectCloseOrNaN(
                    actual,
                    referenceCase.expected[barIndex],
                    FIXTURE_TOLERANCE,
                    `${referenceCase.name}[${barIndex}] fixture`,
                );
                expectCloseOrNaN(
                    actual,
                    oracle[barIndex],
                    1e-11,
                    `${referenceCase.name}[${barIndex}] oracle`,
                );
            }
        }
    });

    it('builds mnemonics, metadata, and descriptor correctly', () => {
        expect(defaultParams()).toEqual({ lowpassPeriod: 30.0, k: 0.85 });
        expect(formatNumber(-0)).toBe('0');
        expect(quotientTransformMnemonic()).toBe('quotr(30, 0.85)');
        expect(
            quotientTransformMnemonic({
                barComponent: DefaultBarComponent,
                quoteComponent: DefaultQuoteComponent,
                tradeComponent: DefaultTradeComponent,
            }),
        ).toBe('quotr(30, 0.85)');
        expect(quotientTransformMnemonic({ lowpassPeriod: 30, k: -0 })).toBe('quotr(30, 0)');
        expect(quotientTransformMnemonic({ lowpassPeriod: 30.5, k: -0.4 })).toBe('quotr(30.5, -0.4)');
        expect(quotientTransformMnemonic({ barComponent: BarComponent.Median })).toBe('quotr(30, 0.85, hl/2)');
        expect(quotientTransformMnemonic({ quoteComponent: QuoteComponent.Bid })).toBe('quotr(30, 0.85, b)');
        expect(quotientTransformMnemonic({ tradeComponent: TradeComponent.Volume })).toBe('quotr(30, 0.85, v)');
        expect(
            quotientTransformMnemonic({
                barComponent: BarComponent.Open,
                quoteComponent: QuoteComponent.Ask,
            }),
        ).toBe('quotr(30, 0.85, o, a)');
        expect(
            quotientTransformMnemonic({
                barComponent: BarComponent.Typical,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('quotr(30, 0.85, hlc/3, v)');
        expect(
            quotientTransformMnemonic({
                quoteComponent: QuoteComponent.Ask,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('quotr(30, 0.85, a, v)');
        expect(
            quotientTransformMnemonic({
                lowpassPeriod: 10,
                k: -0.85,
                barComponent: BarComponent.Average,
                quoteComponent: QuoteComponent.Ask,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('quotr(10, -0.85, ohlc/4, a, v)');

        const indicator = QuotientTransform.default();
        const metadata = indicator.metadata();
        expect(metadata.identifier).toBe(IndicatorIdentifier.QuotientTransform);
        expect(metadata.mnemonic).toBe('quotr(30, 0.85)');
        expect(metadata.description).toBe('Quotient Transform quotr(30, 0.85)');
        expect(metadata.outputs.length).toBe(1);
        expect(metadata.outputs[0].kind).toBe(QuotientTransformOutput.Value);
        expect(metadata.outputs[0].shape).toBe(Shape.Scalar);
        expect(metadata.outputs[0].mnemonic).toBe('quotr(30, 0.85)');
        expect(metadata.outputs[0].description).toBe('Quotient Transform quotr(30, 0.85)');

        const descriptor = descriptorOf(IndicatorIdentifier.QuotientTransform);
        expect(descriptor).toBeDefined();
        expect(descriptor!.family).toBe('John Ehlers');
        expect(descriptor!.adaptivity).toBe(Adaptivity.Static);
        expect(descriptor!.inputRequirement).toBe(InputRequirement.ScalarInput);
        expect(descriptor!.volumeUsage).toBe(VolumeUsage.NoVolume);
        expect(descriptor!.outputs.length).toBe(1);
        expect(descriptor!.outputs[0].role).toBe(Role.BoundedOscillator);
        expect(descriptor!.outputs[0].pane).toBe(Pane.Own);
    });

    it('validates parameters, factory JSON, and stateless quotientTransform helper', () => {
        const zeroK = new QuotientTransform({ k: 0 });
        expect(zeroK.k).toBe(0);
        expect(zeroK.lowpassPeriod).toBe(30);

        for (const badParams of [
            null as unknown as QuotientTransformParams,
            { lowpassPeriod: 1.999999 },
            { lowpassPeriod: 0 },
            { lowpassPeriod: -5 },
            { lowpassPeriod: Number.NaN },
            { lowpassPeriod: Number.POSITIVE_INFINITY },
            { k: -1.0 },
            { k: 1.0 },
            { k: -1.5 },
            { k: Number.NaN },
            { k: Number.NEGATIVE_INFINITY },
            { unknownKey: 1 } as unknown as QuotientTransformParams,
            { lowpassPeriod: null as unknown as number },
            { barComponent: 99 as BarComponent },
            { quoteComponent: 99 as QuoteComponent },
            { tradeComponent: 99 as TradeComponent },
        ]) {
            expect(() => new QuotientTransform(badParams)).toThrow();
        }

        const fromFactoryDefault = createIndicator(IndicatorIdentifier.QuotientTransform, {});
        expect(fromFactoryDefault.metadata().mnemonic).toBe('quotr(30, 0.85)');

        const fromFactoryZeroK = createIndicator(IndicatorIdentifier.QuotientTransform, { k: 0 });
        expect(fromFactoryZeroK.metadata().mnemonic).toBe('quotr(30, 0)');

        const fromFactoryCustom = createIndicator(IndicatorIdentifier.QuotientTransform, {
            lowpassPeriod: 30.5,
            k: -0.4,
            barComponent: BarComponent.Median,
        });
        expect(fromFactoryCustom.metadata().mnemonic).toBe('quotr(30.5, -0.4, hl/2)');

        for (const badFactoryParams of [
            { unknown: 1 },
            { lowpassPeriod: null },
            { k: null },
            { lowpassPeriod: 1.9 },
            { lowpass_period: 30 },
            { k: 1.0 },
            { k: -1.0 },
            { bar_component: 5 },
        ]) {
            expect(() =>
                createIndicator(
                    IndicatorIdentifier.QuotientTransform,
                    badFactoryParams as Record<string, unknown>,
                ),
            ).toThrow();
        }

        for (const kValue of [-0.999, -0.85, -0.4, 0.0, 0.4, 0.85, 0.999]) {
            expect(quotientTransform(-1.0, kValue)).toBeCloseTo(-1.0, 14);
            expect(quotientTransform(0.0, kValue)).toBeCloseTo(kValue, 14);
            expect(quotientTransform(1.0, kValue)).toBeCloseTo(1.0, 14);
        }
        expect(Number.isNaN(quotientTransform(Number.NaN))).toBeTrue();
        expect(quotientTransform(-0.5, -0.85)).toBeCloseTo(-quotientTransform(0.5, 0.85), 14);
        expect(() => quotientTransform(-1.001, 0.85)).toThrow();
        expect(() => quotientTransform(1.001, 0.85)).toThrow();
        expect(() => quotientTransform(0.5, 1.0)).toThrow();
        expect(() => quotientTransform(0.5, -1.0)).toThrow();
    });

    it('routes entities, skips NaN without mutating state, rejects Inf, resets, and preserves scale', () => {
        const scalarInd = QuotientTransform.default();
        const barCloseInd = QuotientTransform.default();
        const barMedianInd = new QuotientTransform({ barComponent: BarComponent.Median });
        const medianDirectInd = QuotientTransform.default();
        const quoteMidInd = QuotientTransform.default();
        const tradePriceInd = QuotientTransform.default();

        for (let barIndex = 0; barIndex < 60; barIndex++) {
            const stamp = new Date(Date.UTC(2026, 0, 1 + barIndex));
            const closePrice = testdata.testInput[barIndex];

            const scalar = new Scalar();
            scalar.time = stamp;
            scalar.value = closePrice;

            const bar = new Bar();
            bar.time = stamp;
            bar.open = testdata.testOpen[barIndex];
            bar.high = testdata.testHigh[barIndex];
            bar.low = testdata.testLow[barIndex];
            bar.close = closePrice;
            bar.volume = 1000 + barIndex;

            const quote = new Quote();
            quote.time = stamp;
            quote.bidPrice = closePrice - 0.5;
            quote.askPrice = closePrice + 0.5;
            quote.bidSize = 10;
            quote.askSize = 10;

            const trade = new Trade();
            trade.time = stamp;
            trade.price = closePrice;
            trade.volume = 25;

            const scalarOut = (scalarInd.updateScalar(scalar)[0] as Scalar).value;
            const barOut = (barCloseInd.updateBar(bar)[0] as Scalar).value;
            const quoteOut = (quoteMidInd.updateQuote(quote)[0] as Scalar).value;
            const tradeOut = (tradePriceInd.updateTrade(trade)[0] as Scalar).value;

            expectCloseOrNaN(scalarOut, testdata.expectedLP30_K0_85[barIndex], FIXTURE_TOLERANCE, `scalar[${barIndex}]`);
            expectCloseOrNaN(barOut, scalarOut, EXACT_TOLERANCE, `bar[${barIndex}]`);
            expectCloseOrNaN(quoteOut, scalarOut, EXACT_TOLERANCE, `quote[${barIndex}]`);
            expectCloseOrNaN(tradeOut, scalarOut, EXACT_TOLERANCE, `trade[${barIndex}]`);

            const barMedianOut = (barMedianInd.updateBar(bar)[0] as Scalar).value;
            const directMedianOut = medianDirectInd.update((testdata.testHigh[barIndex] + testdata.testLow[barIndex]) / 2.0);
            expectCloseOrNaN(barMedianOut, directMedianOut, EXACT_TOLERANCE, `barMedian[${barIndex}]`);
        }

        const cleanInd = QuotientTransform.default();
        const noisyInd = QuotientTransform.default();
        const scaledInd = QuotientTransform.default();

        for (let barIndex = 0; barIndex < 80; barIndex++) {
            if (barIndex === 2 || barIndex === 4 || barIndex === 19 || barIndex === 50) {
                const stateBefore = noisyInd.state;
                expect(Number.isNaN(noisyInd.update(Number.NaN))).toBeTrue();
                expect(noisyInd.state).toEqual(stateBefore);
            }
            const price = testdata.testInput[barIndex];
            const cleanValue = cleanInd.update(price);
            const noisyValue = noisyInd.update(price);
            const scaledValue = scaledInd.update(price * 73.25);
            expectCloseOrNaN(noisyValue, cleanValue, EXACT_TOLERANCE, `nanSkip[${barIndex}]`);
            expectCloseOrNaN(scaledValue, cleanValue, 1e-12, `scale[${barIndex}]`);
        }

        const beforeInf = cleanInd.state;
        expect(() => cleanInd.update(Number.POSITIVE_INFINITY)).toThrow();
        expect(cleanInd.state).toEqual(beforeInf);

        cleanInd.reset();
        expect(cleanInd.isPrimed()).toBeFalse();
        expect(cleanInd.samplesSeen).toBe(0);
        expect(Number.isNaN(cleanInd.value)).toBeTrue();
        for (let barIndex = 0; barIndex < 30; barIndex++) {
            expectCloseOrNaN(
                cleanInd.update(testdata.testInput[barIndex]),
                testdata.expectedLP30_K0_85[barIndex],
                FIXTURE_TOLERANCE,
                `reset[${barIndex}]`,
            );
        }
    });
});
