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
import * as testdata from './testdata';
import {
    UltimateSmoother,
    UltimateSmootherOutput,
    UltimateSmootherParams,
    defaultParams,
    formatNumber,
    ultimateSmootherMnemonic,
} from './ultimate-smoother';

const FIXTURE_TOLERANCE = 5e-12;
const EXACT_TOLERANCE = 1e-13;

interface ReferenceCase {
    readonly name: string;
    readonly params: UltimateSmootherParams;
    readonly expected: readonly number[];
}

const REFERENCE_CASES: readonly ReferenceCase[] = [
    { name: 'P1', params: { period: 1 }, expected: testdata.expectedP1 },
    { name: 'P2', params: { period: 2 }, expected: testdata.expectedP2 },
    { name: 'P3', params: { period: 3 }, expected: testdata.expectedP3 },
    { name: 'P5', params: { period: 5 }, expected: testdata.expectedP5 },
    { name: 'P8', params: { period: 8 }, expected: testdata.expectedP8 },
    { name: 'P10_5', params: { period: 10.5 }, expected: testdata.expectedP10_5 },
    { name: 'P15', params: { period: 15 }, expected: testdata.expectedP15 },
    { name: 'P20', params: { period: 20 }, expected: testdata.expectedP20 },
    { name: 'P30', params: { period: 30 }, expected: testdata.expectedP30 },
    { name: 'P40', params: { period: 40 }, expected: testdata.expectedP40 },
    { name: 'P60', params: { period: 60 }, expected: testdata.expectedP60 },
    { name: 'P252', params: { period: 252 }, expected: testdata.expectedP252 },
];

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

describe('UltimateSmoother', () => {
    it('matches all 12 reference fixtures across 252 bars', () => {
        expect(testdata.testInput.length).toBe(252);
        for (const rc of REFERENCE_CASES) {
            expect(rc.expected.length).withContext(rc.name).toBe(252);
            const indicator = new UltimateSmoother(rc.params);
            expect(indicator.warmupBars).toBe(0);
            expect(indicator.isPrimed()).toBeFalse();
            expect(Number.isNaN(indicator.value)).toBeTrue();

            for (let barIndex = 0; barIndex < testdata.testInput.length; barIndex++) {
                const price = testdata.testInput[barIndex];
                const actual = indicator.update(price);
                expect(indicator.isPrimed()).withContext(`${rc.name}[${barIndex}] primed`).toBeTrue();
                if (barIndex < 3) {
                    expect(actual).withContext(`${rc.name}[${barIndex}] passthrough`).toBe(price);
                }
                expectCloseOrNaN(actual, rc.expected[barIndex], FIXTURE_TOLERANCE, `${rc.name}[${barIndex}]`);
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
        expect(ultimateSmootherMnemonic(defaultParams())).toBe('ulsm(20)');
        expect(
            ultimateSmootherMnemonic({
                period: 20,
                barComponent: DefaultBarComponent,
                quoteComponent: DefaultQuoteComponent,
                tradeComponent: DefaultTradeComponent,
            }),
        ).toBe('ulsm(20)');
        expect(ultimateSmootherMnemonic({ period: 10.5 })).toBe('ulsm(10.5)');
        expect(ultimateSmootherMnemonic({ period: 15, barComponent: BarComponent.Median })).toBe(
            'ulsm(15, hl/2)',
        );
        expect(ultimateSmootherMnemonic({ period: 15, quoteComponent: QuoteComponent.Bid })).toBe(
            'ulsm(15, b)',
        );
        expect(ultimateSmootherMnemonic({ period: 15, tradeComponent: TradeComponent.Volume })).toBe(
            'ulsm(15, v)',
        );
        expect(
            ultimateSmootherMnemonic({
                period: 15,
                barComponent: BarComponent.Typical,
                quoteComponent: QuoteComponent.Ask,
            }),
        ).toBe('ulsm(15, hlc/3, a)');
        expect(
            ultimateSmootherMnemonic({
                period: 15,
                barComponent: BarComponent.Open,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('ulsm(15, o, v)');
        expect(
            ultimateSmootherMnemonic({
                period: 15,
                quoteComponent: QuoteComponent.Weighted,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('ulsm(15, (bbs+aas)/(bs+as), v)');
        expect(
            ultimateSmootherMnemonic({
                period: 15,
                barComponent: BarComponent.Average,
                quoteComponent: QuoteComponent.Ask,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('ulsm(15, ohlc/4, a, v)');

        const indicator = UltimateSmoother.default();
        expect(indicator.period).toBe(20);
        const meta = indicator.metadata();
        expect(meta.identifier).toBe(IndicatorIdentifier.UltimateSmoother);
        expect(meta.mnemonic).toBe('ulsm(20)');
        expect(meta.description).toBe('Ultimate Smoother ulsm(20)');
        expect(meta.outputs.length).toBe(1);
        expect(meta.outputs[0].kind).toBe(UltimateSmootherOutput.Value);
        expect(meta.outputs[0].shape).toBe(Shape.Scalar);
        expect(meta.outputs[0].mnemonic).toBe('ulsm(20)');
        expect(meta.outputs[0].description).toBe('Ultimate Smoother ulsm(20)');

        const descriptor = descriptorOf(IndicatorIdentifier.UltimateSmoother);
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
        const barOpen = new UltimateSmoother({ barComponent: BarComponent.Open });
        const scalarDirect = UltimateSmoother.default();
        const quoteMid = UltimateSmoother.default();
        const tradePrice = UltimateSmoother.default();

        for (let barIndex = 0; barIndex < 30; barIndex++) {
            const stamp = new Date(Date.UTC(2026, 0, barIndex + 1));
            const openPrice = testdata.testOpen[barIndex];
            const bar = new Bar();
            bar.time = stamp;
            bar.open = openPrice;
            bar.high = testdata.testHigh[barIndex];
            bar.low = testdata.testLow[barIndex];
            bar.close = testdata.testInput[barIndex];
            bar.volume = 1000;

            const scalar = new Scalar();
            scalar.time = stamp;
            scalar.value = openPrice;

            const quote = new Quote();
            quote.time = stamp;
            quote.bidPrice = openPrice - 0.5;
            quote.askPrice = openPrice + 0.5;
            quote.bidSize = 10;
            quote.askSize = 10;

            const trade = new Trade();
            trade.time = stamp;
            trade.price = openPrice;
            trade.volume = 25;

            const barOut = barOpen.updateBar(bar)[0] as Scalar;
            const scalarOut = scalarDirect.updateScalar(scalar)[0] as Scalar;
            const quoteOut = quoteMid.updateQuote(quote)[0] as Scalar;
            const tradeOut = tradePrice.updateTrade(trade)[0] as Scalar;

            expectCloseOrNaN(barOut.value, scalarOut.value, EXACT_TOLERANCE, 'bar vs scalar');
            expectCloseOrNaN(quoteOut.value, scalarOut.value, EXACT_TOLERANCE, 'quote vs scalar');
            expectCloseOrNaN(tradeOut.value, scalarOut.value, EXACT_TOLERANCE, 'trade vs scalar');
        }
    });

    it('preserves constants and ramps, handles NaN/Inf/overflow/reset, and validates factory', () => {
        const zeroInd = UltimateSmoother.default();
        expect(zeroInd.update(0.0)).toBe(0.0);
        expect(zeroInd.isPrimed()).toBeTrue();
        expect(zeroInd.update(-1.0)).toBe(-1.0);

        for (const rc of REFERENCE_CASES) {
            const constInd = new UltimateSmoother(rc.params);
            const rampInd = new UltimateSmoother(rc.params);
            for (let step = 0; step < 252; step++) {
                expectCloseOrNaN(constInd.update(25.0), 25.0, 1e-9, 'constant');
                const rampPrice = 10.0 + 0.75 * step;
                expectCloseOrNaN(rampInd.update(rampPrice), rampPrice, 1e-8, 'ramp');
            }
        }

        const subject = UltimateSmoother.default();
        const clean = UltimateSmoother.default();
        for (let barIndex = 0; barIndex < 40; barIndex++) {
            if (barIndex === 0 || barIndex === 2 || barIndex === 12) {
                const beforeState = subject.state;
                const nanOut = subject.update(Number.NaN);
                expect(Number.isNaN(nanOut)).toBeTrue();
                expect(subject.state).toEqual(beforeState);
            }
            expectCloseOrNaN(
                subject.update(testdata.testInput[barIndex]),
                clean.update(testdata.testInput[barIndex]),
                EXACT_TOLERANCE,
                `nan skip[${barIndex}]`,
            );
        }

        const snapshot = subject.state;
        for (const invalidSample of [Number.POSITIVE_INFINITY, Number.NEGATIVE_INFINITY, true, '100']) {
            expect(() => subject.update(invalidSample as unknown as number)).toThrow();
            expect(subject.state).toEqual(snapshot);
        }

        const overflowInd = UltimateSmoother.default();
        overflowInd.update(1e308);
        overflowInd.update(-1e308);
        overflowInd.update(1e308);
        const overflowBefore = overflowInd.state;
        expect(() => overflowInd.update(1e308)).toThrow();
        expect(overflowInd.state).toEqual(overflowBefore);

        subject.reset();
        const fresh = UltimateSmoother.default();
        expect(subject.state).toEqual(fresh.state);
        expect(subject.isPrimed()).toBeFalse();
        expect(Number.isNaN(subject.value)).toBeTrue();
        for (let barIndex = 0; barIndex < 25; barIndex++) {
            expectCloseOrNaN(
                subject.update(testdata.testInput[barIndex]),
                fresh.update(testdata.testInput[barIndex]),
                EXACT_TOLERANCE,
                `reset[${barIndex}]`,
            );
        }

        for (const badPeriod of [0, 0.5, 0.999999, -1, Number.NaN, Number.POSITIVE_INFINITY, Number.NEGATIVE_INFINITY]) {
            expect(() => new UltimateSmoother({ period: badPeriod })).toThrow();
        }
        expect(() => new UltimateSmoother(null as unknown as UltimateSmootherParams)).toThrow();

        const defaultFactory = createIndicator(IndicatorIdentifier.UltimateSmoother, {});
        expect(defaultFactory.metadata().mnemonic).toBe('ulsm(20)');
        const customFactory = createIndicator(IndicatorIdentifier.UltimateSmoother, {
            period: 10.5,
            barComponent: BarComponent.Median,
        });
        expect(customFactory.metadata().mnemonic).toBe('ulsm(10.5, hl/2)');
        for (const badPayload of [
            { unknownKey: 1 },
            { period: null },
            { period: true },
            { period: 0.5 },
            { period: '20' },
        ]) {
            expect(() =>
                createIndicator(
                    IndicatorIdentifier.UltimateSmoother,
                    badPayload as Record<string, unknown>,
                ),
            ).toThrow();
        }
    });
});
