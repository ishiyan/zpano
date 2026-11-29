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
    UltimateOscillator,
    UltimateOscillatorOutput,
    UltimateOscillatorParams,
    defaultParams,
    formatNumber,
    ultimateOscillatorMnemonic,
} from './ultimate-oscillator';

const FIXTURE_TOLERANCE = 5e-13;
const EXACT_TOLERANCE = 1e-13;

interface ReferenceCase {
    readonly name: string;
    readonly params: UltimateOscillatorParams;
    readonly expected: readonly number[];
}

const REFERENCE_CASES: readonly ReferenceCase[] = [
    { name: 'BE20_BW2', params: { bandEdge: 20, bandwidth: 2 }, expected: testdata.expectedBE20_BW2 },
    { name: 'BE1_BW2', params: { bandEdge: 1, bandwidth: 2 }, expected: testdata.expectedBE1_BW2 },
    { name: 'BE2_BW2', params: { bandEdge: 2, bandwidth: 2 }, expected: testdata.expectedBE2_BW2 },
    { name: 'BE3_BW2', params: { bandEdge: 3, bandwidth: 2 }, expected: testdata.expectedBE3_BW2 },
    { name: 'BE5_BW2', params: { bandEdge: 5, bandwidth: 2 }, expected: testdata.expectedBE5_BW2 },
    { name: 'BE10_BW2', params: { bandEdge: 10, bandwidth: 2 }, expected: testdata.expectedBE10_BW2 },
    { name: 'BE20_5_BW2', params: { bandEdge: 20.5, bandwidth: 2 }, expected: testdata.expectedBE20_5_BW2 },
    { name: 'BE30_BW2', params: { bandEdge: 30, bandwidth: 2 }, expected: testdata.expectedBE30_BW2 },
    { name: 'BE60_BW2', params: { bandEdge: 60, bandwidth: 2 }, expected: testdata.expectedBE60_BW2 },
    { name: 'BE100_BW2', params: { bandEdge: 100, bandwidth: 2 }, expected: testdata.expectedBE100_BW2 },
    { name: 'BE252_BW2', params: { bandEdge: 252, bandwidth: 2 }, expected: testdata.expectedBE252_BW2 },
    { name: 'BE20_BW1_4', params: { bandEdge: 20, bandwidth: 1.4 }, expected: testdata.expectedBE20_BW1_4 },
    { name: 'BE20_BW1_5', params: { bandEdge: 20, bandwidth: 1.5 }, expected: testdata.expectedBE20_BW1_5 },
    { name: 'BE20_BW3', params: { bandEdge: 20, bandwidth: 3 }, expected: testdata.expectedBE20_BW3 },
    { name: 'BE20_BW4', params: { bandEdge: 20, bandwidth: 4 }, expected: testdata.expectedBE20_BW4 },
    { name: 'BE20_BW8', params: { bandEdge: 20, bandwidth: 8 }, expected: testdata.expectedBE20_BW8 },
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

describe('EhlersUltimateOscillator', () => {
    it('matches all 16 reference fixtures across 252 bars', () => {
        expect(testdata.testInput.length).toBe(252);
        for (const rc of REFERENCE_CASES) {
            expect(rc.expected.length).withContext(rc.name).toBe(252);
            const indicator = new UltimateOscillator(rc.params);
            expect(indicator.warmupBars).toBe(99);
            expect(indicator.isPrimed()).toBeFalse();
            expect(Number.isNaN(indicator.value)).toBeTrue();

            for (let barIndex = 0; barIndex < testdata.testInput.length; barIndex++) {
                const price = testdata.testInput[barIndex];
                const actual = indicator.update(price);
                expect(indicator.samplesSeen).toBe(barIndex + 1);
                if (barIndex < 99) {
                    expect(indicator.isPrimed()).withContext(`${rc.name}[${barIndex}] warmup`).toBeFalse();
                    expect(Number.isNaN(actual)).withContext(`${rc.name}[${barIndex}] nan`).toBeTrue();
                } else {
                    expect(indicator.isPrimed()).withContext(`${rc.name}[${barIndex}] primed`).toBeTrue();
                    expect(Number.isFinite(actual)).withContext(`${rc.name}[${barIndex}] finite`).toBeTrue();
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
        expect(ultimateOscillatorMnemonic(defaultParams())).toBe('ulosc(20, 2)');
        expect(
            ultimateOscillatorMnemonic({
                bandEdge: 20,
                bandwidth: 2,
                barComponent: DefaultBarComponent,
                quoteComponent: DefaultQuoteComponent,
                tradeComponent: DefaultTradeComponent,
            }),
        ).toBe('ulosc(20, 2)');
        expect(ultimateOscillatorMnemonic({ bandEdge: 20.5, bandwidth: 1.5 })).toBe('ulosc(20.5, 1.5)');
        expect(
            ultimateOscillatorMnemonic({
                bandEdge: 30,
                bandwidth: 2,
                barComponent: BarComponent.Median,
            }),
        ).toBe('ulosc(30, 2, hl/2)');
        expect(
            ultimateOscillatorMnemonic({
                bandEdge: 30,
                bandwidth: 2,
                quoteComponent: QuoteComponent.Bid,
            }),
        ).toBe('ulosc(30, 2, b)');
        expect(
            ultimateOscillatorMnemonic({
                bandEdge: 30,
                bandwidth: 2,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('ulosc(30, 2, v)');
        expect(
            ultimateOscillatorMnemonic({
                bandEdge: 30,
                bandwidth: 2,
                barComponent: BarComponent.Typical,
                quoteComponent: QuoteComponent.Ask,
            }),
        ).toBe('ulosc(30, 2, hlc/3, a)');
        expect(
            ultimateOscillatorMnemonic({
                bandEdge: 30,
                bandwidth: 2,
                barComponent: BarComponent.Open,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('ulosc(30, 2, o, v)');
        expect(
            ultimateOscillatorMnemonic({
                bandEdge: 30,
                bandwidth: 2,
                quoteComponent: QuoteComponent.Weighted,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('ulosc(30, 2, (bbs+aas)/(bs+as), v)');
        expect(
            ultimateOscillatorMnemonic({
                bandEdge: 30,
                bandwidth: 2,
                barComponent: BarComponent.Average,
                quoteComponent: QuoteComponent.Ask,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('ulosc(30, 2, ohlc/4, a, v)');

        const indicator = UltimateOscillator.default();
        expect(indicator.bandEdge).toBe(20);
        expect(indicator.bandwidth).toBe(2);
        expect(indicator.longPeriod).toBe(40);
        const meta = indicator.metadata();
        expect(meta.identifier).toBe(IndicatorIdentifier.UltimateOscillatorEhlers);
        expect(meta.mnemonic).toBe('ulosc(20, 2)');
        expect(meta.description).toBe('Ultimate Oscillator ulosc(20, 2)');
        expect(meta.outputs.length).toBe(1);
        expect(meta.outputs[0].kind).toBe(UltimateOscillatorOutput.Value);
        expect(meta.outputs[0].shape).toBe(Shape.Scalar);
        expect(meta.outputs[0].mnemonic).toBe('ulosc(20, 2)');
        expect(meta.outputs[0].description).toBe('Ultimate Oscillator ulosc(20, 2)');

        const descriptor = descriptorOf(IndicatorIdentifier.UltimateOscillatorEhlers);
        expect(descriptor).toBeDefined();
        expect(descriptor!.family).toBe('John Ehlers');
        expect(descriptor!.adaptivity).toBe(Adaptivity.Static);
        expect(descriptor!.inputRequirement).toBe(InputRequirement.ScalarInput);
        expect(descriptor!.volumeUsage).toBe(VolumeUsage.NoVolume);
        expect(descriptor!.outputs.length).toBe(1);
        expect(descriptor!.outputs[0].role).toBe(Role.Oscillator);
        expect(descriptor!.outputs[0].pane).toBe(Pane.Own);
        expect(descriptor!.outputs[0].shape).toBe(Shape.Scalar);
    });

    it('routes Bar, Scalar, Quote, and Trade entities consistently', () => {
        const barOpen = new UltimateOscillator({ barComponent: BarComponent.Open });
        const scalarDirect = UltimateOscillator.default();
        const quoteMid = UltimateOscillator.default();
        const tradePrice = UltimateOscillator.default();

        for (let barIndex = 0; barIndex < 130; barIndex++) {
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

    it('annihilates constants and ramps, handles NaN/Inf/overflow/reset, and validates factory', () => {
        for (const rc of REFERENCE_CASES) {
            const constInd = new UltimateOscillator(rc.params);
            const rampInd = new UltimateOscillator(rc.params);
            for (let step = 0; step < 252; step++) {
                const constOut = constInd.update(25.0);
                const rampOut = rampInd.update(10.0 + 0.75 * step);
                if (step < 99) {
                    expect(Number.isNaN(constOut)).toBeTrue();
                    expect(Number.isNaN(rampOut)).toBeTrue();
                } else {
                    expectCloseOrNaN(constOut, 0.0, 1e-12, 'constant');
                    expectCloseOrNaN(rampOut, 0.0, 1e-10, 'ramp');
                }
            }
        }

        const impulse = new UltimateOscillator({ bandEdge: 4, bandwidth: 2 });
        for (let step = 0; step < 3; step++) {
            impulse.update(0.0);
        }
        impulse.update(10.0);
        for (let step = 0; step < 96; step++) {
            impulse.update(0.0);
        }
        expect(impulse.isPrimed()).toBeTrue();
        expect(impulse.state.lastRms).toBeGreaterThan(0.0);

        const subject = UltimateOscillator.default();
        const clean = UltimateOscillator.default();
        for (let barIndex = 0; barIndex < 130; barIndex++) {
            if (barIndex === 0 || barIndex === 2 || barIndex === 50 || barIndex === 99 || barIndex === 105) {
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

        const overflowInd = UltimateOscillator.default();
        overflowInd.update(1e300);
        overflowInd.update(-1e300);
        overflowInd.update(1e300);
        const overflowBefore = overflowInd.state;
        expect(() => overflowInd.update(-1e300)).toThrow();
        expect(overflowInd.state).toEqual(overflowBefore);

        subject.reset();
        const fresh = UltimateOscillator.default();
        expect(subject.state).toEqual(fresh.state);
        expect(subject.isPrimed()).toBeFalse();
        expect(Number.isNaN(subject.value)).toBeTrue();
        for (let barIndex = 0; barIndex < 120; barIndex++) {
            expectCloseOrNaN(
                subject.update(testdata.testInput[barIndex]),
                fresh.update(testdata.testInput[barIndex]),
                EXACT_TOLERANCE,
                `reset[${barIndex}]`,
            );
        }

        for (const badEdge of [0, 0.5, 0.999999, -1, Number.NaN, Number.POSITIVE_INFINITY, Number.NEGATIVE_INFINITY]) {
            expect(() => new UltimateOscillator({ bandEdge: badEdge })).toThrow();
        }
        for (const badWidth of [0, 1.0, 1.399999, -2, Number.NaN, Number.POSITIVE_INFINITY, Number.NEGATIVE_INFINITY]) {
            expect(() => new UltimateOscillator({ bandwidth: badWidth })).toThrow();
        }
        expect(() => new UltimateOscillator({ bandEdge: 1e308, bandwidth: 2.0 })).toThrow();
        expect(() => new UltimateOscillator(null as unknown as UltimateOscillatorParams)).toThrow();

        const defaultFactory = createIndicator(IndicatorIdentifier.UltimateOscillatorEhlers, {});
        expect(defaultFactory.metadata().mnemonic).toBe('ulosc(20, 2)');
        const customFactory = createIndicator(IndicatorIdentifier.UltimateOscillatorEhlers, {
            bandEdge: 20.5,
            bandwidth: 1.5,
            barComponent: BarComponent.Median,
        });
        expect(customFactory.metadata().mnemonic).toBe('ulosc(20.5, 1.5, hl/2)');
        for (const badPayload of [
            { unknownKey: 1 },
            { bandEdge: null },
            { bandEdge: true },
            { bandEdge: 0.5 },
            { bandwidth: 1.2 },
            { bandEdge: '20' },
        ]) {
            expect(() =>
                createIndicator(
                    IndicatorIdentifier.UltimateOscillatorEhlers,
                    badPayload as Record<string, unknown>,
                ),
            ).toThrow();
        }
    });
});
