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
    BandPassIndicator,
    BandPassIndicatorOutput,
    BandPassIndicatorParams,
    bandPassIndicatorMnemonic,
    bandPassIndicatorTriggerMnemonic,
    defaultParams,
    formatNumber,
} from './band-pass-indicator';
import * as testdata from './testdata';

const FIXTURE_TOLERANCE = 5e-13;
const EXACT_TOLERANCE = 1e-14;

interface ReferenceCase {
    readonly name: string;
    readonly params: BandPassIndicatorParams;
    readonly expectedSignal: readonly number[];
    readonly expectedTrigger: readonly number[];
}

const REFERENCE_CASES: readonly ReferenceCase[] = [
    { name: 'P20_B0_3', params: { period: 20, bandwidth: 0.3 }, expectedSignal: testdata.expectedP20_B0_3_SIGNAL, expectedTrigger: testdata.expectedP20_B0_3_TRIGGER },
    { name: 'P10_B0_3', params: { period: 10, bandwidth: 0.3 }, expectedSignal: testdata.expectedP10_B0_3_SIGNAL, expectedTrigger: testdata.expectedP10_B0_3_TRIGGER },
    { name: 'P40_B0_3', params: { period: 40, bandwidth: 0.3 }, expectedSignal: testdata.expectedP40_B0_3_SIGNAL, expectedTrigger: testdata.expectedP40_B0_3_TRIGGER },
    { name: 'P60_B0_3', params: { period: 60, bandwidth: 0.3 }, expectedSignal: testdata.expectedP60_B0_3_SIGNAL, expectedTrigger: testdata.expectedP60_B0_3_TRIGGER },
    { name: 'P20_B0_1', params: { period: 20, bandwidth: 0.1 }, expectedSignal: testdata.expectedP20_B0_1_SIGNAL, expectedTrigger: testdata.expectedP20_B0_1_TRIGGER },
    { name: 'P20_B0_7', params: { period: 20, bandwidth: 0.7 }, expectedSignal: testdata.expectedP20_B0_7_SIGNAL, expectedTrigger: testdata.expectedP20_B0_7_TRIGGER },
    { name: 'P20_5_B0_3', params: { period: 20.5, bandwidth: 0.3 }, expectedSignal: testdata.expectedP20_5_B0_3_SIGNAL, expectedTrigger: testdata.expectedP20_5_B0_3_TRIGGER },
    { name: 'P10_B0_7', params: { period: 10, bandwidth: 0.7 }, expectedSignal: testdata.expectedP10_B0_7_SIGNAL, expectedTrigger: testdata.expectedP10_B0_7_TRIGGER },
    { name: 'P6_B0_3', params: { period: 6, bandwidth: 0.3 }, expectedSignal: testdata.expectedP6_B0_3_SIGNAL, expectedTrigger: testdata.expectedP6_B0_3_TRIGGER },
    { name: 'P6_B0_7', params: { period: 6, bandwidth: 0.7 }, expectedSignal: testdata.expectedP6_B0_7_SIGNAL, expectedTrigger: testdata.expectedP6_B0_7_TRIGGER },
    { name: 'P100_B0_3', params: { period: 100, bandwidth: 0.3 }, expectedSignal: testdata.expectedP100_B0_3_SIGNAL, expectedTrigger: testdata.expectedP100_B0_3_TRIGGER },
    { name: 'P252_B0_3', params: { period: 252, bandwidth: 0.3 }, expectedSignal: testdata.expectedP252_B0_3_SIGNAL, expectedTrigger: testdata.expectedP252_B0_3_TRIGGER },
];

function expectCloseOrNaN(
    actual: number,
    expected: number,
    tolerance: number,
    context: string,
): void {
    if (Number.isNaN(expected)) {
        expect(Number.isNaN(actual)).withContext(`${context}: expected NaN, got ${actual}`).toBeTrue();
        return;
    }
    expect(Number.isNaN(actual)).withContext(`${context}: unexpected NaN`).toBeFalse();
    expect(Math.abs(actual - expected))
        .withContext(`${context}: expected ${expected}, got ${actual}`)
        .toBeLessThanOrEqual(tolerance);
}

describe('BandPassIndicator', () => {
    it('matches all 12 reference fixtures', () => {
        expect(testdata.testInput.length).toBe(252);
        for (const refCase of REFERENCE_CASES) {
            const indicator = new BandPassIndicator(refCase.params);
            expect(indicator.warmupBars).toBe(3);
            for (let barIndex = 0; barIndex < testdata.testInput.length; barIndex++) {
                const computed = indicator.update(testdata.testInput[barIndex]);
                expectCloseOrNaN(
                    computed.signal,
                    refCase.expectedSignal[barIndex],
                    FIXTURE_TOLERANCE,
                    `${refCase.name} signal[${barIndex}]`,
                );
                expectCloseOrNaN(
                    computed.trigger,
                    refCase.expectedTrigger[barIndex],
                    FIXTURE_TOLERANCE,
                    `${refCase.name} trigger[${barIndex}]`,
                );
                expectCloseOrNaN(
                    indicator.signal,
                    refCase.expectedSignal[barIndex],
                    FIXTURE_TOLERANCE,
                    `${refCase.name} getter signal[${barIndex}]`,
                );
                expectCloseOrNaN(
                    indicator.trigger,
                    refCase.expectedTrigger[barIndex],
                    FIXTURE_TOLERANCE,
                    `${refCase.name} getter trigger[${barIndex}]`,
                );
            }
        }
    });

    it('formats mnemonics, metadata, and descriptor accurately', () => {
        expect(formatNumber(-0)).toBe('0');
        expect(bandPassIndicatorMnemonic()).toBe('bpi(20, 0.3)');
        expect(bandPassIndicatorTriggerMnemonic()).toBe('bpi-trig(20, 0.3)');
        expect(bandPassIndicatorMnemonic(defaultParams())).toBe('bpi(20, 0.3)');
        expect(
            bandPassIndicatorMnemonic({
                barComponent: DefaultBarComponent,
                quoteComponent: DefaultQuoteComponent,
                tradeComponent: DefaultTradeComponent,
            }),
        ).toBe('bpi(20, 0.3)');
        expect(bandPassIndicatorMnemonic({ period: 20.5, bandwidth: 0.7 })).toBe('bpi(20.5, 0.7)');
        expect(bandPassIndicatorTriggerMnemonic({ period: 20.5, bandwidth: 0.7 })).toBe('bpi-trig(20.5, 0.7)');
        expect(bandPassIndicatorMnemonic({ period: 10, bandwidth: 0.3, barComponent: BarComponent.Median })).toBe('bpi(10, 0.3, hl/2)');
        expect(bandPassIndicatorMnemonic({ period: 10, bandwidth: 0.3, quoteComponent: QuoteComponent.Bid })).toBe('bpi(10, 0.3, b)');
        expect(bandPassIndicatorMnemonic({ period: 10, bandwidth: 0.3, tradeComponent: TradeComponent.Volume })).toBe('bpi(10, 0.3, v)');
        expect(
            bandPassIndicatorMnemonic({
                period: 10,
                bandwidth: 0.3,
                barComponent: BarComponent.Typical,
                quoteComponent: QuoteComponent.Ask,
            }),
        ).toBe('bpi(10, 0.3, hlc/3, a)');
        expect(
            bandPassIndicatorMnemonic({
                period: 10,
                bandwidth: 0.3,
                barComponent: BarComponent.Open,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('bpi(10, 0.3, o, v)');
        expect(
            bandPassIndicatorMnemonic({
                period: 10,
                bandwidth: 0.3,
                quoteComponent: QuoteComponent.SpreadBp,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('bpi(10, 0.3, spread bp, v)');
        expect(
            bandPassIndicatorTriggerMnemonic({
                period: 20.5,
                bandwidth: 0.3,
                barComponent: BarComponent.Weighted,
                quoteComponent: QuoteComponent.WeightedMid,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('bpi-trig(20.5, 0.3, hlcc/4, (bas+abs)/(bs+as), v)');

        const indicator = BandPassIndicator.default();
        const meta = indicator.metadata();
        expect(meta.identifier).toBe(IndicatorIdentifier.BandPassIndicator);
        expect(meta.mnemonic).toBe('bpi(20, 0.3)');
        expect(meta.description).toBe('Band-pass indicator bpi(20, 0.3)');
        expect(meta.outputs.length).toBe(2);
        expect(meta.outputs[0].kind).toBe(BandPassIndicatorOutput.Signal);
        expect(meta.outputs[0].shape).toBe(Shape.Scalar);
        expect(meta.outputs[0].mnemonic).toBe('bpi(20, 0.3)');
        expect(meta.outputs[1].kind).toBe(BandPassIndicatorOutput.Trigger);
        expect(meta.outputs[1].shape).toBe(Shape.Scalar);
        expect(meta.outputs[1].mnemonic).toBe('bpi-trig(20, 0.3)');
        expect(meta.outputs[1].description).toBe('Band-pass indicator trigger bpi-trig(20, 0.3)');

        const descriptor = descriptorOf(IndicatorIdentifier.BandPassIndicator);
        expect(descriptor).toBeDefined();
        expect(descriptor!.family).toBe('John Ehlers');
        expect(descriptor!.adaptivity).toBe(Adaptivity.Static);
        expect(descriptor!.inputRequirement).toBe(InputRequirement.ScalarInput);
        expect(descriptor!.volumeUsage).toBe(VolumeUsage.NoVolume);
        expect(descriptor!.outputs.length).toBe(2);
        expect(descriptor!.outputs[0].role).toBe(Role.Oscillator);
        expect(descriptor!.outputs[0].pane).toBe(Pane.Own);
        expect(descriptor!.outputs[1].role).toBe(Role.Signal);
        expect(descriptor!.outputs[1].pane).toBe(Pane.Own);
    });

    it('routes entities and satisfies scale and recurrence properties', () => {
        const barIndicator = new BandPassIndicator({ barComponent: BarComponent.Open });
        const quoteIndicator = new BandPassIndicator({ quoteComponent: QuoteComponent.Weighted });
        const tradeIndicator = new BandPassIndicator({ tradeComponent: TradeComponent.Volume });
        const scalarIndicator = BandPassIndicator.default();
        const directOpen = BandPassIndicator.default();
        const directQuote = BandPassIndicator.default();
        const directTrade = BandPassIndicator.default();
        const directScalar = BandPassIndicator.default();

        for (let barIndex = 0; barIndex < 30; barIndex++) {
            const stamp = new Date(Date.UTC(2026, 0, 1 + barIndex));
            const bar = new Bar({
                time: stamp,
                open: testdata.testOpen[barIndex],
                high: testdata.testHigh[barIndex],
                low: testdata.testLow[barIndex],
                close: testdata.testInput[barIndex],
                volume: 1000.0,
            });
            const barWrapped = barIndicator.updateBar(bar);
            const barRef = directOpen.update(testdata.testOpen[barIndex]);
            expectCloseOrNaN((barWrapped[0] as Scalar).value, barRef.signal, EXACT_TOLERANCE, 'bar signal');
            expectCloseOrNaN((barWrapped[1] as Scalar).value, barRef.trigger, EXACT_TOLERANCE, 'bar trigger');

            const scalarSample = new Scalar();
            scalarSample.time = stamp;
            scalarSample.value = testdata.testInput[barIndex];
            const scalarWrapped = scalarIndicator.updateScalar(scalarSample);
            const scalarRef = directScalar.update(testdata.testInput[barIndex]);
            expectCloseOrNaN((scalarWrapped[0] as Scalar).value, scalarRef.signal, EXACT_TOLERANCE, 'scalar signal');
            expectCloseOrNaN((scalarWrapped[1] as Scalar).value, scalarRef.trigger, EXACT_TOLERANCE, 'scalar trigger');

            const quote = new Quote({
                time: stamp,
                bidPrice: testdata.testInput[barIndex] - 0.5,
                askPrice: testdata.testInput[barIndex] + 0.5,
                bidSize: 100.0,
                askSize: 300.0,
            });
            const quoteWrapped = quoteIndicator.updateQuote(quote);
            const quoteRef = directQuote.update(quote.weighted());
            expectCloseOrNaN((quoteWrapped[0] as Scalar).value, quoteRef.signal, EXACT_TOLERANCE, 'quote signal');
            expectCloseOrNaN((quoteWrapped[1] as Scalar).value, quoteRef.trigger, EXACT_TOLERANCE, 'quote trigger');

            const trade = new Trade({
                time: stamp,
                price: testdata.testInput[barIndex],
                volume: testdata.testInput[barIndex] * 10.0,
            });
            const tradeWrapped = tradeIndicator.updateTrade(trade);
            const tradeRef = directTrade.update(trade.volume);
            expectCloseOrNaN((tradeWrapped[0] as Scalar).value, tradeRef.signal, EXACT_TOLERANCE, 'trade signal');
            expectCloseOrNaN((tradeWrapped[1] as Scalar).value, tradeRef.trigger, EXACT_TOLERANCE, 'trade trigger');
        }

        const baseInd = BandPassIndicator.default();
        const scaledInd = BandPassIndicator.default();
        const angle = (1.5 * 0.3 * 2.0 * Math.PI) / 20.0;
        const alpha = (Math.cos(angle) + Math.sin(angle) - 1.0) / Math.cos(angle);
        let previousSignal = 0.0;
        let previousTrigger = 0.0;
        let maxDifference = 0.0;

        for (let barIndex = 0; barIndex < testdata.testInput.length; barIndex++) {
            const price = testdata.testInput[barIndex];
            baseInd.update(price);
            scaledInd.update(price * 8.0);
            const state = baseInd.state;
            const scaledState = scaledInd.state;
            if (barIndex < 2) {
                expect(state.bandPass).toBe(0.0);
            }
            expect(Math.abs(state.signal)).toBeLessThanOrEqual(1.0);
            const expectedTrigger =
                (1.0 + alpha / 2.0) * (state.signal - previousSignal) +
                (1.0 - alpha) * previousTrigger;
            expectCloseOrNaN(state.trigger, expectedTrigger, EXACT_TOLERANCE, 'analytic trigger');
            expectCloseOrNaN(state.signal, scaledState.signal, EXACT_TOLERANCE, 'scale signal');
            expectCloseOrNaN(state.trigger, scaledState.trigger, EXACT_TOLERANCE, 'scale trigger');
            maxDifference = Math.max(maxDifference, Math.abs(state.trigger - 0.9 * previousSignal));
            previousSignal = state.signal;
            previousTrigger = state.trigger;
        }
        expect(maxDifference).toBeGreaterThan(0.2);
    });

    it('handles NaN, overflow atomicity, reset, validation, and factory creation', () => {
        const zeroInd = BandPassIndicator.default();
        for (let step = 1; step <= 8; step++) {
            const out = zeroInd.update(0.0);
            expect(zeroInd.isPrimed()).toBe(step >= 4);
            expect(zeroInd.samplesSeen).toBe(step);
            if (step < 4) {
                expect(Number.isNaN(out.signal)).toBeTrue();
                expect(Number.isNaN(out.trigger)).toBeTrue();
            } else {
                expect(out.signal).toBe(0.0);
                expect(out.trigger).toBe(0.0);
            }
        }

        const subject = BandPassIndicator.default();
        const clean = BandPassIndicator.default();
        for (let barIndex = 0; barIndex < 50; barIndex++) {
            if (barIndex === 0 || barIndex === 2 || barIndex === 17 || barIndex === 25) {
                const beforeState = subject.state;
                const nanOut = subject.update(Number.NaN);
                expect(Number.isNaN(nanOut.signal)).toBeTrue();
                expect(Number.isNaN(nanOut.trigger)).toBeTrue();
                expect(subject.state).toEqual(beforeState);
            }
            const subOut = subject.update(testdata.testInput[barIndex]);
            const cleanOut = clean.update(testdata.testInput[barIndex]);
            expectCloseOrNaN(subOut.signal, cleanOut.signal, EXACT_TOLERANCE, 'nan skip signal');
            expectCloseOrNaN(subOut.trigger, cleanOut.trigger, EXACT_TOLERANCE, 'nan skip trigger');
        }

        const snapshot = subject.state;
        expect(() => subject.update(Number.POSITIVE_INFINITY)).toThrow();
        expect(() => subject.update('100' as unknown as number)).toThrow();
        expect(subject.state).toEqual(snapshot);

        const overflowInd = BandPassIndicator.default();
        overflowInd.update(-1e308);
        const overflowBefore = overflowInd.state;
        expect(() => overflowInd.update(1e308)).toThrow();
        expect(overflowInd.state).toEqual(overflowBefore);

        subject.reset();
        const fresh = BandPassIndicator.default();
        expect(subject.state).toEqual(fresh.state);
        for (const price of testdata.testInput.slice(0, 30)) {
            expectCloseOrNaN(subject.update(price).trigger, fresh.update(price).trigger, EXACT_TOLERANCE, 'post-reset');
        }

        const defaultFactory = createIndicator(IndicatorIdentifier.BandPassIndicator);
        expect(defaultFactory.metadata().mnemonic).toBe('bpi(20, 0.3)');

        const customFactory = createIndicator(IndicatorIdentifier.BandPassIndicator, {
            period: 20.5,
            bandwidth: 0.7,
            barComponent: BarComponent.Median,
        });
        expect(customFactory.metadata().mnemonic).toBe('bpi(20.5, 0.7, hl/2)');

        const invalidParams: unknown[] = [
            { period: 5 },
            { period: 0 },
            { period: Number.NaN },
            { period: Number.POSITIVE_INFINITY },
            { bandwidth: 0 },
            { bandwidth: -0.1 },
            { period: 6, bandwidth: 1 },
            { bandwidth: 1e-300 },
            { period: 1e300 },
            { period: null },
            { bandwidth: null },
            { period: true },
            { bandwidth: false },
            { unknownField: 1 },
        ];
        for (const bad of invalidParams) {
            expect(() => createIndicator(IndicatorIdentifier.BandPassIndicator, bad as Record<string, unknown>)).toThrow();
        }
    });
});
