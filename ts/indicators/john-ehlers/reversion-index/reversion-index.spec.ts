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
import { Band } from '../../core/outputs/band';
import { Shape } from '../../core/outputs/shape/shape';
import { Pane } from '../../core/pane';
import { Role } from '../../core/role';
import { VolumeUsage } from '../../core/volume-usage';
import { createIndicator } from '../../factory/factory';
import {
    DEFAULT_LENGTH,
    DEFAULT_SMOOTH_PERIOD,
    DEFAULT_TRIGGER_PERIOD,
    ReversionIndex,
    ReversionIndexOutput,
    reversionIndexBandMnemonic,
    reversionIndexMnemonic,
    reversionIndexSmoothMnemonic,
    reversionIndexTriggerMnemonic,
} from './reversion-index';
import {
    expectedL10_S12_T6_RATIO,
    expectedL10_S12_T6_SMOOTH,
    expectedL10_S12_T6_TRIGGER,
    expectedL10_S16_T8_RATIO,
    expectedL10_S16_T8_SMOOTH,
    expectedL10_S16_T8_TRIGGER,
    expectedL10_S4_T2_RATIO,
    expectedL10_S4_T2_SMOOTH,
    expectedL10_S4_T2_TRIGGER,
    expectedL10_S4_T8_RATIO,
    expectedL10_S4_T8_SMOOTH,
    expectedL10_S4_T8_TRIGGER,
    expectedL10_S8_5_T4_5_RATIO,
    expectedL10_S8_5_T4_5_SMOOTH,
    expectedL10_S8_5_T4_5_TRIGGER,
    expectedL10_S8_T4_RATIO,
    expectedL10_S8_T4_SMOOTH,
    expectedL10_S8_T4_TRIGGER,
    expectedL10_S8_T8_RATIO,
    expectedL10_S8_T8_SMOOTH,
    expectedL10_S8_T8_TRIGGER,
    expectedL14_S8_T4_RATIO,
    expectedL14_S8_T4_SMOOTH,
    expectedL14_S8_T4_TRIGGER,
    expectedL1_S8_T4_RATIO,
    expectedL1_S8_T4_SMOOTH,
    expectedL1_S8_T4_TRIGGER,
    expectedL20_S16_T8_RATIO,
    expectedL20_S16_T8_SMOOTH,
    expectedL20_S16_T8_TRIGGER,
    expectedL20_S8_T4_RATIO,
    expectedL20_S8_T4_SMOOTH,
    expectedL20_S8_T4_TRIGGER,
    expectedL251_S8_T4_RATIO,
    expectedL251_S8_T4_SMOOTH,
    expectedL251_S8_T4_TRIGGER,
    expectedL252_S8_T4_RATIO,
    expectedL252_S8_T4_SMOOTH,
    expectedL252_S8_T4_TRIGGER,
    expectedL2_S8_T4_RATIO,
    expectedL2_S8_T4_SMOOTH,
    expectedL2_S8_T4_TRIGGER,
    expectedL40_S8_T4_RATIO,
    expectedL40_S8_T4_SMOOTH,
    expectedL40_S8_T4_TRIGGER,
    expectedL5_S8_T4_RATIO,
    expectedL5_S8_T4_SMOOTH,
    expectedL5_S8_T4_TRIGGER,
    testHigh,
    testInput,
    testLow,
    testOpen,
} from './testdata';

const EPSILON = 1e-13;

function expectCloseOrNaN(actual: number, expected: number, label: string, index: number): void {
    if (Number.isNaN(expected)) {
        expect(Number.isNaN(actual)).withContext(`${label}[${index}] expected NaN`).toBeTrue();
    } else {
        expect(Number.isNaN(actual)).withContext(`${label}[${index}] unexpected NaN`).toBeFalse();
        expect(Math.abs(actual - expected))
            .withContext(`${label}[${index}] got ${actual}, want ${expected}`)
            .toBeLessThanOrEqual(EPSILON);
    }
}

describe('ReversionIndex', () => {
    const referenceCases: ReadonlyArray<{
        name: string;
        length: number;
        smoothPeriod: number;
        triggerPeriod: number;
        ratio: number[];
        smooth: number[];
        trigger: number[];
    }> = [
        { name: 'L20_S8_T4', length: 20, smoothPeriod: 8, triggerPeriod: 4, ratio: expectedL20_S8_T4_RATIO, smooth: expectedL20_S8_T4_SMOOTH, trigger: expectedL20_S8_T4_TRIGGER },
        { name: 'L10_S8_T4', length: 10, smoothPeriod: 8, triggerPeriod: 4, ratio: expectedL10_S8_T4_RATIO, smooth: expectedL10_S8_T4_SMOOTH, trigger: expectedL10_S8_T4_TRIGGER },
        { name: 'L1_S8_T4', length: 1, smoothPeriod: 8, triggerPeriod: 4, ratio: expectedL1_S8_T4_RATIO, smooth: expectedL1_S8_T4_SMOOTH, trigger: expectedL1_S8_T4_TRIGGER },
        { name: 'L2_S8_T4', length: 2, smoothPeriod: 8, triggerPeriod: 4, ratio: expectedL2_S8_T4_RATIO, smooth: expectedL2_S8_T4_SMOOTH, trigger: expectedL2_S8_T4_TRIGGER },
        { name: 'L5_S8_T4', length: 5, smoothPeriod: 8, triggerPeriod: 4, ratio: expectedL5_S8_T4_RATIO, smooth: expectedL5_S8_T4_SMOOTH, trigger: expectedL5_S8_T4_TRIGGER },
        { name: 'L14_S8_T4', length: 14, smoothPeriod: 8, triggerPeriod: 4, ratio: expectedL14_S8_T4_RATIO, smooth: expectedL14_S8_T4_SMOOTH, trigger: expectedL14_S8_T4_TRIGGER },
        { name: 'L40_S8_T4', length: 40, smoothPeriod: 8, triggerPeriod: 4, ratio: expectedL40_S8_T4_RATIO, smooth: expectedL40_S8_T4_SMOOTH, trigger: expectedL40_S8_T4_TRIGGER },
        { name: 'L251_S8_T4', length: 251, smoothPeriod: 8, triggerPeriod: 4, ratio: expectedL251_S8_T4_RATIO, smooth: expectedL251_S8_T4_SMOOTH, trigger: expectedL251_S8_T4_TRIGGER },
        { name: 'L252_S8_T4', length: 252, smoothPeriod: 8, triggerPeriod: 4, ratio: expectedL252_S8_T4_RATIO, smooth: expectedL252_S8_T4_SMOOTH, trigger: expectedL252_S8_T4_TRIGGER },
        { name: 'L10_S4_T2', length: 10, smoothPeriod: 4, triggerPeriod: 2, ratio: expectedL10_S4_T2_RATIO, smooth: expectedL10_S4_T2_SMOOTH, trigger: expectedL10_S4_T2_TRIGGER },
        { name: 'L10_S12_T6', length: 10, smoothPeriod: 12, triggerPeriod: 6, ratio: expectedL10_S12_T6_RATIO, smooth: expectedL10_S12_T6_SMOOTH, trigger: expectedL10_S12_T6_TRIGGER },
        { name: 'L10_S16_T8', length: 10, smoothPeriod: 16, triggerPeriod: 8, ratio: expectedL10_S16_T8_RATIO, smooth: expectedL10_S16_T8_SMOOTH, trigger: expectedL10_S16_T8_TRIGGER },
        { name: 'L20_S16_T8', length: 20, smoothPeriod: 16, triggerPeriod: 8, ratio: expectedL20_S16_T8_RATIO, smooth: expectedL20_S16_T8_SMOOTH, trigger: expectedL20_S16_T8_TRIGGER },
        { name: 'L10_S8_T8', length: 10, smoothPeriod: 8, triggerPeriod: 8, ratio: expectedL10_S8_T8_RATIO, smooth: expectedL10_S8_T8_SMOOTH, trigger: expectedL10_S8_T8_TRIGGER },
        { name: 'L10_S4_T8', length: 10, smoothPeriod: 4, triggerPeriod: 8, ratio: expectedL10_S4_T8_RATIO, smooth: expectedL10_S4_T8_SMOOTH, trigger: expectedL10_S4_T8_TRIGGER },
        { name: 'L10_S8_5_T4_5', length: 10, smoothPeriod: 8.5, triggerPeriod: 4.5, ratio: expectedL10_S8_5_T4_5_RATIO, smooth: expectedL10_S8_5_T4_5_SMOOTH, trigger: expectedL10_S8_5_T4_5_TRIGGER },
    ];

    for (const tc of referenceCases) {
        it(`matches reference fixtures for ${tc.name}`, () => {
            expect(testInput.length).toBe(252);
            const ind = new ReversionIndex({
                length: tc.length,
                smoothPeriod: tc.smoothPeriod,
                triggerPeriod: tc.triggerPeriod,
            });
            expect(ind.warmupBars).toBe(tc.length);
            for (let index = 0; index < testInput.length; index += 1) {
                const got = ind.update(testInput[index]);
                expectCloseOrNaN(got.ratio, tc.ratio[index], `${tc.name}.ratio`, index);
                expectCloseOrNaN(got.smooth, tc.smooth[index], `${tc.name}.smooth`, index);
                expectCloseOrNaN(got.trigger, tc.trigger[index], `${tc.name}.trigger`, index);
                expect(ind.isPrimed()).toBe(index >= tc.length);
            }
        });
    }

    it('exposes accurate metadata, descriptor, and mnemonics', () => {
        const ind = ReversionIndex.default();
        expect(ind.length).toBe(DEFAULT_LENGTH);
        expect(ind.smoothPeriod).toBe(DEFAULT_SMOOTH_PERIOD);
        expect(ind.triggerPeriod).toBe(DEFAULT_TRIGGER_PERIOD);
        expect(ind.mnemonic).toBe('revi(20, 8, 4)');
        expect(ind.description).toBe('Reversion Index revi(20, 8, 4)');

        const meta = ind.metadata();
        expect(meta.identifier).toBe(IndicatorIdentifier.ReversionIndex);
        expect(meta.outputs.length).toBe(4);
        expect(meta.outputs[ReversionIndexOutput.Ratio].mnemonic).toBe('revi(20, 8, 4)');
        expect(meta.outputs[ReversionIndexOutput.Ratio].shape).toBe(Shape.Scalar);
        expect(meta.outputs[ReversionIndexOutput.Smooth].mnemonic).toBe('revi-smooth(20, 8, 4)');
        expect(meta.outputs[ReversionIndexOutput.Smooth].shape).toBe(Shape.Scalar);
        expect(meta.outputs[ReversionIndexOutput.Trigger].mnemonic).toBe('revi-trigger(20, 8, 4)');
        expect(meta.outputs[ReversionIndexOutput.Trigger].shape).toBe(Shape.Scalar);
        expect(meta.outputs[ReversionIndexOutput.Band].mnemonic).toBe('revi-band(20, 8, 4)');
        expect(meta.outputs[ReversionIndexOutput.Band].shape).toBe(Shape.Band);

        const desc = descriptorOf(IndicatorIdentifier.ReversionIndex);
        expect(desc).toBeDefined();
        expect(desc!.family).toBe('John Ehlers');
        expect(desc!.adaptivity).toBe(Adaptivity.Static);
        expect(desc!.inputRequirement).toBe(InputRequirement.ScalarInput);
        expect(desc!.volumeUsage).toBe(VolumeUsage.NoVolume);
        expect(desc!.outputs[0].role).toBe(Role.BoundedOscillator);
        expect(desc!.outputs[0].pane).toBe(Pane.Own);
        expect(desc!.outputs[1].role).toBe(Role.Oscillator);
        expect(desc!.outputs[2].role).toBe(Role.Signal);
        expect(desc!.outputs[3].role).toBe(Role.Envelope);

        const customParams = {
            length: 10,
            smoothPeriod: 8.5,
            triggerPeriod: 4.5,
            barComponent: BarComponent.Median,
        };
        expect(reversionIndexMnemonic(customParams)).toBe('revi(10, 8.5, 4.5, hl/2)');
        expect(reversionIndexSmoothMnemonic(customParams)).toBe('revi-smooth(10, 8.5, 4.5, hl/2)');
        expect(reversionIndexTriggerMnemonic(customParams)).toBe('revi-trigger(10, 8.5, 4.5, hl/2)');
        expect(reversionIndexBandMnemonic(customParams)).toBe('revi-band(10, 8.5, 4.5, hl/2)');

        expect(reversionIndexMnemonic({})).toBe('revi(20, 8, 4)');
        expect(reversionIndexMnemonic({
            barComponent: BarComponent.Close,
            quoteComponent: QuoteComponent.Mid,
            tradeComponent: TradeComponent.Price,
        })).toBe('revi(20, 8, 4)');
        expect(reversionIndexMnemonic({ barComponent: BarComponent.Median })).toBe('revi(20, 8, 4, hl/2)');
        expect(reversionIndexMnemonic({ quoteComponent: QuoteComponent.Bid })).toBe('revi(20, 8, 4, b)');
        expect(reversionIndexMnemonic({ tradeComponent: TradeComponent.Volume })).toBe('revi(20, 8, 4, v)');
        expect(reversionIndexMnemonic({
            barComponent: BarComponent.Median,
            quoteComponent: QuoteComponent.Bid,
        })).toBe('revi(20, 8, 4, hl/2, b)');
        expect(reversionIndexMnemonic({
            barComponent: BarComponent.Median,
            tradeComponent: TradeComponent.Volume,
        })).toBe('revi(20, 8, 4, hl/2, v)');
        expect(reversionIndexMnemonic({
            quoteComponent: QuoteComponent.Bid,
            tradeComponent: TradeComponent.Volume,
        })).toBe('revi(20, 8, 4, b, v)');
        expect(reversionIndexMnemonic({
            barComponent: BarComponent.Median,
            quoteComponent: QuoteComponent.Bid,
            tradeComponent: TradeComponent.Volume,
        })).toBe('revi(20, 8, 4, hl/2, b, v)');
    });

    it('preserves literal numerator expression order, retained ratio, and subnormal periods', () => {
        const ind = new ReversionIndex({ length: 2 });
        ind.update(1e16);
        ind.update(1.0);
        const out = ind.update(2.0);
        expect(out.ratio).toBe(-0.9999999999999998);

        for (const dir of [-1, 1]) {
            const retainer = new ReversionIndex({ length: 1 });
            retainer.update(10.0);
            expect(retainer.update(10.0 + dir).ratio).toBe(dir);
            for (let k = 0; k < 8; k += 1) {
                expect(retainer.update(10.0 + dir).ratio).toBe(dir);
            }
        }

        const tiny = new ReversionIndex({ length: 1, smoothPeriod: 5e-324, triggerPeriod: 5e-324 });
        for (const p of [1.0, 2.0, 3.0, 1.0]) {
            tiny.update(p);
        }
        const last = tiny.update(4.0);
        expect(last).toEqual({ ratio: 1.0, smooth: 0.0, trigger: 0.0 });
    });

    it('handles NaN passthrough, validation, overflow rollback, reset, entity updates, and factory', () => {
        const a = ReversionIndex.default();
        const b = ReversionIndex.default();
        for (let index = 0; index < 40; index += 1) {
            if (index === 0 || index === 6 || index === 20 || index === 25) {
                const nanRes = a.update(Number.NaN);
                expect(Number.isNaN(nanRes.ratio)).toBeTrue();
            }
            expect(() => a.update(Number.POSITIVE_INFINITY)).toThrow();
            const ra = a.update(testInput[index]);
            const rb = b.update(testInput[index]);
            expectCloseOrNaN(ra.smooth, rb.smooth, 'smooth', index);
        }

        const overflowInd = new ReversionIndex({ length: 1 });
        overflowInd.update(1e308);
        const before = overflowInd.state;
        expect(() => overflowInd.update(-1e308)).toThrow();
        expect(overflowInd.state).toEqual(before);

        a.reset();
        expect(a.isPrimed()).toBeFalse();
        expect(a.samplesSeen).toBe(0);

        const entityInd = new ReversionIndex({
            length: 5,
            barComponent: BarComponent.Median,
            quoteComponent: QuoteComponent.Mid,
            tradeComponent: TradeComponent.Price,
        });
        for (let index = 0; index < 15; index += 1) {
            const bar = new Bar();
            bar.time = new Date(Date.UTC(2026, 0, index + 1));
            bar.open = testOpen[index];
            bar.high = testHigh[index];
            bar.low = testLow[index];
            bar.close = testInput[index];
            bar.volume = 1000;
            const out = entityInd.updateBar(bar);
            expect(out.length).toBe(4);
            const sSmooth = out[1] as Scalar;
            const sTrigger = out[2] as Scalar;
            const band = out[3] as Band;
            if (index < 5) {
                expect(Number.isNaN(band.lower)).toBeTrue();
                expect(Number.isNaN(band.upper)).toBeTrue();
            } else {
                expect(band.lower).toBe(Math.min(sSmooth.value, sTrigger.value));
                expect(band.upper).toBe(Math.max(sSmooth.value, sTrigger.value));
            }
        }

        const quote = new Quote();
        quote.time = new Date(Date.UTC(2026, 0, 1));
        quote.bidPrice = 99;
        quote.askPrice = 101;
        quote.bidSize = 10;
        quote.askSize = 10;
        expect(entityInd.updateQuote(quote).length).toBe(4);

        const trade = new Trade();
        trade.time = new Date(Date.UTC(2026, 0, 1));
        trade.price = 100;
        trade.volume = 5;
        expect(entityInd.updateTrade(trade).length).toBe(4);

        const scalar = new Scalar();
        scalar.time = new Date(Date.UTC(2026, 0, 1));
        scalar.value = 100;
        expect(entityInd.updateScalar(scalar).length).toBe(4);

        const facDefault = createIndicator(IndicatorIdentifier.ReversionIndex, {});
        expect(facDefault.metadata().mnemonic).toBe('revi(20, 8, 4)');
        const facCustom = createIndicator(IndicatorIdentifier.ReversionIndex, {
            length: 10,
            smoothPeriod: 8.5,
            triggerPeriod: 4.5,
            barComponent: BarComponent.Median,
        });
        expect(facCustom.metadata().mnemonic).toBe('revi(10, 8.5, 4.5, hl/2)');

        for (const bad of [
            { unknown: 1 },
            { smooth_period: 8 },
            { length: 0 },
            { length: 1.5 },
            { smoothPeriod: 0 },
            { triggerPeriod: -1 },
        ]) {
            expect(() => createIndicator(IndicatorIdentifier.ReversionIndex, bad as any)).toThrow();
        }
    });
});
