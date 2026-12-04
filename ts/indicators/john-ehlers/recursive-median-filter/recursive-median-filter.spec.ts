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
    RecursiveMedianFilter,
    RecursiveMedianFilterOutput,
    RecursiveMedianFilterParams,
    defaultParams,
    formatNumber,
    recursiveMedianFilterMnemonic,
} from './recursive-median-filter';
import * as testdata from './testdata';

const FIXTURE_TOLERANCE = 5e-12;
const EXACT_TOLERANCE = 1e-13;

interface ReferenceCase {
    readonly name: string;
    readonly params: RecursiveMedianFilterParams;
    readonly expected: readonly number[];
}

const REFERENCE_CASES: readonly ReferenceCase[] = [
    { name: 'LP4_5', params: { lowpassPeriod: 4.5 }, expected: testdata.expectedLP4_5 },
    { name: 'LP5', params: { lowpassPeriod: 5 }, expected: testdata.expectedLP5 },
    { name: 'LP6', params: { lowpassPeriod: 6 }, expected: testdata.expectedLP6 },
    { name: 'LP8', params: { lowpassPeriod: 8 }, expected: testdata.expectedLP8 },
    { name: 'LP12', params: { lowpassPeriod: 12 }, expected: testdata.expectedLP12 },
    { name: 'LP16', params: { lowpassPeriod: 16 }, expected: testdata.expectedLP16 },
    { name: 'LP24', params: { lowpassPeriod: 24 }, expected: testdata.expectedLP24 },
    { name: 'LP30', params: { lowpassPeriod: 30 }, expected: testdata.expectedLP30 },
    { name: 'LP40', params: { lowpassPeriod: 40 }, expected: testdata.expectedLP40 },
    { name: 'LP100', params: { lowpassPeriod: 100 }, expected: testdata.expectedLP100 },
    { name: 'LP252', params: { lowpassPeriod: 252 }, expected: testdata.expectedLP252 },
    { name: 'LP500', params: { lowpassPeriod: 500 }, expected: testdata.expectedLP500 },
];

function articleReference(prices: readonly number[], lowpassPeriod: number): number[] {
    const angle = (2.0 * Math.PI) / lowpassPeriod;
    const cosine = Math.cos(angle);
    const alpha = (cosine + Math.sin(angle) - 1.0) / cosine;
    const outputs: number[] = [];
    for (let step = 0; step < Math.min(4, prices.length); step++) {
        outputs.push(Number.NaN);
    }
    let recursiveMedian = 0.0;
    for (let step = 4; step < prices.length; step++) {
        const window = prices.slice(step - 4, step + 1).sort((left, right) => left - right);
        recursiveMedian = alpha * window[2] + (1.0 - alpha) * recursiveMedian;
        outputs.push(recursiveMedian);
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
    expect(Math.abs(actual - expected)).withContext(context).toBeLessThanOrEqual(tolerance);
}

describe('RecursiveMedianFilter', () => {
    it('matches all 12 reference fixtures across 252 bars', () => {
        expect(testdata.testInput.length).toBe(252);
        for (const rc of REFERENCE_CASES) {
            expect(rc.expected.length).withContext(rc.name).toBe(252);
            const indicator = new RecursiveMedianFilter(rc.params);
            expect(indicator.warmupBars).toBe(4);
            expect(indicator.isPrimed()).toBeFalse();
            expect(Number.isNaN(indicator.value)).toBeTrue();

            const exactExpected = articleReference(testdata.testInput, rc.params.lowpassPeriod ?? 12);
            for (let barIndex = 0; barIndex < testdata.testInput.length; barIndex++) {
                const price = testdata.testInput[barIndex];
                const actual = indicator.update(price);
                if (barIndex < 4) {
                    expect(indicator.isPrimed()).withContext(`${rc.name}[${barIndex}] warmup`).toBeFalse();
                    expect(Number.isNaN(actual)).withContext(`${rc.name}[${barIndex}] warmup NaN`).toBeTrue();
                    expect(indicator.state.recursiveMedian).toBe(0.0);
                } else {
                    expect(indicator.isPrimed()).withContext(`${rc.name}[${barIndex}] primed`).toBeTrue();
                }
                expectCloseOrNaN(actual, rc.expected[barIndex], FIXTURE_TOLERANCE, `${rc.name}[${barIndex}]`);
                expectCloseOrNaN(actual, exactExpected[barIndex], EXACT_TOLERANCE, `${rc.name} exact[${barIndex}]`);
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

    it('builds mnemonics, metadata, and descriptor properly', () => {
        expect(formatNumber(-0)).toBe('0');
        expect(recursiveMedianFilterMnemonic(defaultParams())).toBe('rmf(12)');
        expect(
            recursiveMedianFilterMnemonic({
                lowpassPeriod: 12,
                barComponent: DefaultBarComponent,
                quoteComponent: DefaultQuoteComponent,
                tradeComponent: DefaultTradeComponent,
            }),
        ).toBe('rmf(12)');
        expect(recursiveMedianFilterMnemonic({ lowpassPeriod: 4.5 })).toBe('rmf(4.5)');
        expect(recursiveMedianFilterMnemonic({ lowpassPeriod: 16, barComponent: BarComponent.Median })).toBe(
            'rmf(16, hl/2)',
        );
        expect(recursiveMedianFilterMnemonic({ lowpassPeriod: 16, quoteComponent: QuoteComponent.Bid })).toBe(
            'rmf(16, b)',
        );
        expect(recursiveMedianFilterMnemonic({ lowpassPeriod: 16, tradeComponent: TradeComponent.Volume })).toBe(
            'rmf(16, v)',
        );
        expect(
            recursiveMedianFilterMnemonic({
                lowpassPeriod: 16,
                barComponent: BarComponent.Typical,
                quoteComponent: QuoteComponent.Ask,
            }),
        ).toBe('rmf(16, hlc/3, a)');
        expect(
            recursiveMedianFilterMnemonic({
                lowpassPeriod: 16,
                barComponent: BarComponent.Open,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('rmf(16, o, v)');
        expect(
            recursiveMedianFilterMnemonic({
                lowpassPeriod: 16,
                quoteComponent: QuoteComponent.Weighted,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('rmf(16, (bbs+aas)/(bs+as), v)');
        expect(
            recursiveMedianFilterMnemonic({
                lowpassPeriod: 16,
                barComponent: BarComponent.Average,
                quoteComponent: QuoteComponent.Ask,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('rmf(16, ohlc/4, a, v)');

        const indicator = RecursiveMedianFilter.default();
        expect(indicator.lowpassPeriod).toBe(12);
        const meta = indicator.metadata();
        expect(meta.identifier).toBe(IndicatorIdentifier.RecursiveMedianFilter);
        expect(meta.mnemonic).toBe('rmf(12)');
        expect(meta.description).toBe('Recursive median filter rmf(12)');
        expect(meta.outputs.length).toBe(1);
        expect(meta.outputs[0].kind).toBe(RecursiveMedianFilterOutput.Value);
        expect(meta.outputs[0].shape).toBe(Shape.Scalar);
        expect(meta.outputs[0].mnemonic).toBe('rmf(12)');
        expect(meta.outputs[0].description).toBe('Recursive median filter rmf(12)');

        const descriptor = descriptorOf(IndicatorIdentifier.RecursiveMedianFilter);
        expect(descriptor).toBeDefined();
        expect(descriptor!.family).toBe('John Ehlers');
        expect(descriptor!.adaptivity).toBe(Adaptivity.Static);
        expect(descriptor!.inputRequirement).toBe(InputRequirement.ScalarInput);
        expect(descriptor!.volumeUsage).toBe(VolumeUsage.NoVolume);
        expect(descriptor!.outputs.length).toBe(1);
        expect(descriptor!.outputs[0].role).toBe(Role.Smoother);
        expect(descriptor!.outputs[0].pane).toBe(Pane.Price);
        expect(descriptor!.outputs[0].shape).toBe(Shape.Scalar);
    });

    it('routes Bar, Scalar, Quote, and Trade entities consistently', () => {
        const barClose = RecursiveMedianFilter.default();
        const barMedian = new RecursiveMedianFilter({ lowpassPeriod: 12, barComponent: BarComponent.Median });
        const barMedianRef = RecursiveMedianFilter.default();
        const scalarDirect = RecursiveMedianFilter.default();
        const quoteMid = RecursiveMedianFilter.default();
        const tradePrice = RecursiveMedianFilter.default();

        for (let barIndex = 0; barIndex < testdata.testInput.length; barIndex++) {
            const stamp = new Date(Date.UTC(2026, 4, 1 + barIndex));
            const closePrice = testdata.testInput[barIndex];
            const highPrice = testdata.testHigh[barIndex];
            const lowPrice = testdata.testLow[barIndex];
            const openPrice = testdata.testOpen[barIndex];

            const bar = new Bar();
            bar.time = stamp;
            bar.open = openPrice;
            bar.high = highPrice;
            bar.low = lowPrice;
            bar.close = closePrice;
            bar.volume = 1000.0;

            const scalar = new Scalar();
            scalar.time = stamp;
            scalar.value = closePrice;

            const quote = new Quote();
            quote.time = stamp;
            quote.bidPrice = closePrice;
            quote.askPrice = closePrice;
            quote.bidSize = 10.0;
            quote.askSize = 10.0;

            const trade = new Trade();
            trade.time = stamp;
            trade.price = closePrice;
            trade.volume = 50.0;

            const barOut = barClose.updateBar(bar)[0] as Scalar;
            const scalarOut = scalarDirect.updateScalar(scalar)[0] as Scalar;
            const quoteOut = quoteMid.updateQuote(quote)[0] as Scalar;
            const tradeOut = tradePrice.updateTrade(trade)[0] as Scalar;

            expectCloseOrNaN(barOut.value, testdata.expectedLP12[barIndex], FIXTURE_TOLERANCE, 'bar close');
            expectCloseOrNaN(barOut.value, scalarOut.value, EXACT_TOLERANCE, 'bar vs scalar');
            expectCloseOrNaN(quoteOut.value, scalarOut.value, EXACT_TOLERANCE, 'quote vs scalar');
            expectCloseOrNaN(tradeOut.value, scalarOut.value, EXACT_TOLERANCE, 'trade vs scalar');

            const barMedOut = barMedian.updateBar(bar)[0] as Scalar;
            const expectedMed = barMedianRef.update(0.5 * (highPrice + lowPrice));
            expectCloseOrNaN(barMedOut.value, expectedMed, EXACT_TOLERANCE, 'bar median');
        }
    });

    it('handles NaN skip, Inf/type rejection, reset, parameter validation, and strict factory', () => {
        for (const badPeriod of [
            -1,
            0,
            1,
            2,
            3,
            4,
            Number.NaN,
            Number.POSITIVE_INFINITY,
            Number.NEGATIVE_INFINITY,
            1e300,
        ]) {
            expect(() => new RecursiveMedianFilter({ lowpassPeriod: badPeriod })).toThrow();
        }
        expect(() => new RecursiveMedianFilter(null as unknown as RecursiveMedianFilterParams)).toThrow();

        const subject = new RecursiveMedianFilter({ lowpassPeriod: 16 });
        for (let barIndex = 0; barIndex < testdata.testInput.length; barIndex++) {
            if (barIndex === 0 || barIndex === 3 || barIndex === 4 || barIndex === 25) {
                const beforeState = subject.state;
                const nanOut = subject.update(Number.NaN);
                expect(Number.isNaN(nanOut)).toBeTrue();
                expect(subject.state).toEqual(beforeState);
            }
            const snapshot = subject.state;
            for (const invalidSample of [Number.POSITIVE_INFINITY, Number.NEGATIVE_INFINITY, true, '100']) {
                expect(() => subject.update(invalidSample as unknown as number)).toThrow();
                expect(subject.state).toEqual(snapshot);
            }
            expectCloseOrNaN(
                subject.update(testdata.testInput[barIndex]),
                testdata.expectedLP16[barIndex],
                FIXTURE_TOLERANCE,
                `nan skip[${barIndex}]`,
            );
        }

        subject.reset();
        const fresh = new RecursiveMedianFilter({ lowpassPeriod: 16 });
        expect(subject.state).toEqual(fresh.state);
        expect(subject.isPrimed()).toBeFalse();
        expect(Number.isNaN(subject.value)).toBeTrue();
        for (let barIndex = 0; barIndex < testdata.testInput.length; barIndex++) {
            expectCloseOrNaN(
                subject.update(testdata.testInput[barIndex]),
                testdata.expectedLP16[barIndex],
                FIXTURE_TOLERANCE,
                `reset[${barIndex}]`,
            );
        }

        const defaultFactory = createIndicator(IndicatorIdentifier.RecursiveMedianFilter, {});
        expect(defaultFactory.metadata().mnemonic).toBe('rmf(12)');
        const customFactory = createIndicator(IndicatorIdentifier.RecursiveMedianFilter, {
            lowpassPeriod: 4.5,
            barComponent: BarComponent.Median,
        });
        expect(customFactory.metadata().mnemonic).toBe('rmf(4.5, hl/2)');
        for (const badPayload of [
            { unknownKey: 1 },
            { lowpassPeriod: null },
            { lowpassPeriod: true },
            { lowpassPeriod: 4 },
            { lowpassPeriod: -2 },
            { lowpassPeriod: '12' },
            { lowpass_period: 16 },
        ]) {
            expect(() =>
                createIndicator(
                    IndicatorIdentifier.RecursiveMedianFilter,
                    badPayload as Record<string, unknown>,
                ),
            ).toThrow();
        }
    });
});
