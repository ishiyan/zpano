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
import * as data from './testdata';
import {
    UltimateChannel,
    UltimateChannelOutput,
    UltimateChannelParams,
    defaultParams,
    ultimateChannelBandMnemonic,
    ultimateChannelLowerMnemonic,
    ultimateChannelMnemonic,
    ultimateChannelSmoothedTrueRangeMnemonic,
    ultimateChannelUpperMnemonic,
} from './ultimate-channel';

const FIXTURE_TOLERANCE = 5e-12;

interface ReferenceCase {
    readonly name: string;
    readonly params: UltimateChannelParams;
    readonly expectedCenter: readonly number[];
    readonly expectedStr: readonly number[];
    readonly expectedUpper: readonly number[];
    readonly expectedLower: readonly number[];
}

const REFERENCE_CASES: readonly ReferenceCase[] = [
    {
        name: 'L20_S20_M1',
        params: { length: 20, strLength: 20, numStrs: 1 },
        expectedCenter: data.expectedL20_S20_M1_CENTER,
        expectedStr: data.expectedL20_S20_M1_STR,
        expectedUpper: data.expectedL20_S20_M1_UPPER,
        expectedLower: data.expectedL20_S20_M1_LOWER,
    },
    {
        name: 'L1_S1_M1',
        params: { length: 1, strLength: 1, numStrs: 1 },
        expectedCenter: data.expectedL1_S1_M1_CENTER,
        expectedStr: data.expectedL1_S1_M1_STR,
        expectedUpper: data.expectedL1_S1_M1_UPPER,
        expectedLower: data.expectedL1_S1_M1_LOWER,
    },
    {
        name: 'L2_S2_M1',
        params: { length: 2, strLength: 2, numStrs: 1 },
        expectedCenter: data.expectedL2_S2_M1_CENTER,
        expectedStr: data.expectedL2_S2_M1_STR,
        expectedUpper: data.expectedL2_S2_M1_UPPER,
        expectedLower: data.expectedL2_S2_M1_LOWER,
    },
    {
        name: 'L3_S3_M1',
        params: { length: 3, strLength: 3, numStrs: 1 },
        expectedCenter: data.expectedL3_S3_M1_CENTER,
        expectedStr: data.expectedL3_S3_M1_STR,
        expectedUpper: data.expectedL3_S3_M1_UPPER,
        expectedLower: data.expectedL3_S3_M1_LOWER,
    },
    {
        name: 'L5_S5_M1',
        params: { length: 5, strLength: 5, numStrs: 1 },
        expectedCenter: data.expectedL5_S5_M1_CENTER,
        expectedStr: data.expectedL5_S5_M1_STR,
        expectedUpper: data.expectedL5_S5_M1_UPPER,
        expectedLower: data.expectedL5_S5_M1_LOWER,
    },
    {
        name: 'L10_5_S10_5_M1',
        params: { length: 10.5, strLength: 10.5, numStrs: 1 },
        expectedCenter: data.expectedL10_5_S10_5_M1_CENTER,
        expectedStr: data.expectedL10_5_S10_5_M1_STR,
        expectedUpper: data.expectedL10_5_S10_5_M1_UPPER,
        expectedLower: data.expectedL10_5_S10_5_M1_LOWER,
    },
    {
        name: 'L40_S40_M1',
        params: { length: 40, strLength: 40, numStrs: 1 },
        expectedCenter: data.expectedL40_S40_M1_CENTER,
        expectedStr: data.expectedL40_S40_M1_STR,
        expectedUpper: data.expectedL40_S40_M1_UPPER,
        expectedLower: data.expectedL40_S40_M1_LOWER,
    },
    {
        name: 'L252_S252_M1',
        params: { length: 252, strLength: 252, numStrs: 1 },
        expectedCenter: data.expectedL252_S252_M1_CENTER,
        expectedStr: data.expectedL252_S252_M1_STR,
        expectedUpper: data.expectedL252_S252_M1_UPPER,
        expectedLower: data.expectedL252_S252_M1_LOWER,
    },
    {
        name: 'L20_S5_M1',
        params: { length: 20, strLength: 5, numStrs: 1 },
        expectedCenter: data.expectedL20_S5_M1_CENTER,
        expectedStr: data.expectedL20_S5_M1_STR,
        expectedUpper: data.expectedL20_S5_M1_UPPER,
        expectedLower: data.expectedL20_S5_M1_LOWER,
    },
    {
        name: 'L5_S20_M1',
        params: { length: 5, strLength: 20, numStrs: 1 },
        expectedCenter: data.expectedL5_S20_M1_CENTER,
        expectedStr: data.expectedL5_S20_M1_STR,
        expectedUpper: data.expectedL5_S20_M1_UPPER,
        expectedLower: data.expectedL5_S20_M1_LOWER,
    },
    {
        name: 'L20_S60_M1',
        params: { length: 20, strLength: 60, numStrs: 1 },
        expectedCenter: data.expectedL20_S60_M1_CENTER,
        expectedStr: data.expectedL20_S60_M1_STR,
        expectedUpper: data.expectedL20_S60_M1_UPPER,
        expectedLower: data.expectedL20_S60_M1_LOWER,
    },
    {
        name: 'L60_S20_M1',
        params: { length: 60, strLength: 20, numStrs: 1 },
        expectedCenter: data.expectedL60_S20_M1_CENTER,
        expectedStr: data.expectedL60_S20_M1_STR,
        expectedUpper: data.expectedL60_S20_M1_UPPER,
        expectedLower: data.expectedL60_S20_M1_LOWER,
    },
    {
        name: 'L20_S10_5_M1',
        params: { length: 20, strLength: 10.5, numStrs: 1 },
        expectedCenter: data.expectedL20_S10_5_M1_CENTER,
        expectedStr: data.expectedL20_S10_5_M1_STR,
        expectedUpper: data.expectedL20_S10_5_M1_UPPER,
        expectedLower: data.expectedL20_S10_5_M1_LOWER,
    },
    {
        name: 'L20_S20_M0',
        params: { length: 20, strLength: 20, numStrs: 0 },
        expectedCenter: data.expectedL20_S20_M0_CENTER,
        expectedStr: data.expectedL20_S20_M0_STR,
        expectedUpper: data.expectedL20_S20_M0_UPPER,
        expectedLower: data.expectedL20_S20_M0_LOWER,
    },
    {
        name: 'L20_S20_M0_5',
        params: { length: 20, strLength: 20, numStrs: 0.5 },
        expectedCenter: data.expectedL20_S20_M0_5_CENTER,
        expectedStr: data.expectedL20_S20_M0_5_STR,
        expectedUpper: data.expectedL20_S20_M0_5_UPPER,
        expectedLower: data.expectedL20_S20_M0_5_LOWER,
    },
    {
        name: 'L20_S20_M2',
        params: { length: 20, strLength: 20, numStrs: 2 },
        expectedCenter: data.expectedL20_S20_M2_CENTER,
        expectedStr: data.expectedL20_S20_M2_STR,
        expectedUpper: data.expectedL20_S20_M2_UPPER,
        expectedLower: data.expectedL20_S20_M2_LOWER,
    },
];

function expectScalar(actual: number, expected: number, label: string): void {
    if (Number.isNaN(expected)) {
        expect(Number.isNaN(actual)).withContext(`${label}: expected NaN, got ${actual}`).toBeTrue();
        return;
    }
    expect(Number.isFinite(actual)).withContext(`${label}: expected finite, got ${actual}`).toBeTrue();
    expect(Math.abs(actual - expected)).withContext(`${label}: expected ${expected}, got ${actual}`).toBeLessThanOrEqual(FIXTURE_TOLERANCE);
}

describe('UltimateChannel', () => {
    for (const referenceCase of REFERENCE_CASES) {
        it(`matches reference fixture ${referenceCase.name}`, () => {
            const indicator = new UltimateChannel(referenceCase.params);
            expect(indicator.warmupBars).toBe(0);
            expect(indicator.isPrimed()).toBeFalse();

            for (let barIndex = 0; barIndex < data.testInput.length; barIndex += 1) {
                const computed = indicator.update(
                    data.testInput[barIndex],
                    data.testHigh[barIndex],
                    data.testLow[barIndex],
                );
                expect(indicator.isPrimed()).toBeTrue();
                expectScalar(computed.center, referenceCase.expectedCenter[barIndex], `${referenceCase.name}.center[${barIndex}]`);
                expectScalar(computed.smoothedTrueRange, referenceCase.expectedStr[barIndex], `${referenceCase.name}.str[${barIndex}]`);
                expectScalar(computed.upper, referenceCase.expectedUpper[barIndex], `${referenceCase.name}.upper[${barIndex}]`);
                expectScalar(computed.lower, referenceCase.expectedLower[barIndex], `${referenceCase.name}.lower[${barIndex}]`);
            }
        });
    }

    it('formats mnemonics, metadata, and descriptor properties accurately', () => {
        expect(ultimateChannelMnemonic()).toBe('ulch(20, 20, 1)');
        expect(ultimateChannelSmoothedTrueRangeMnemonic()).toBe('ulch-str(20, 20, 1)');
        expect(ultimateChannelUpperMnemonic()).toBe('ulch-upper(20, 20, 1)');
        expect(ultimateChannelLowerMnemonic()).toBe('ulch-lower(20, 20, 1)');
        expect(ultimateChannelBandMnemonic()).toBe('ulch-band(20, 20, 1)');
        expect(
            ultimateChannelMnemonic({
                length: 10.5,
                strLength: 20,
                numStrs: -0,
                barComponent: BarComponent.Median,
            }),
        ).toBe('ulch(10.5, 20, 0, hl/2)');
        expect(ultimateChannelMnemonic({ barComponent: BarComponent.Median })).toBe('ulch(20, 20, 1, hl/2)');
        expect(ultimateChannelMnemonic({ quoteComponent: QuoteComponent.Bid })).toBe('ulch(20, 20, 1, b)');
        expect(ultimateChannelMnemonic({ tradeComponent: TradeComponent.Volume })).toBe('ulch(20, 20, 1, v)');
        expect(
            ultimateChannelMnemonic({
                barComponent: BarComponent.High,
                quoteComponent: QuoteComponent.Ask,
            }),
        ).toBe('ulch(20, 20, 1, h, a)');
        expect(
            ultimateChannelMnemonic({
                barComponent: BarComponent.Low,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('ulch(20, 20, 1, l, v)');
        expect(
            ultimateChannelMnemonic({
                quoteComponent: QuoteComponent.WeightedMid,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('ulch(20, 20, 1, (bas+abs)/(bs+as), v)');

        const indicator = UltimateChannel.default();
        const meta = indicator.metadata();
        expect(meta.identifier).toBe(IndicatorIdentifier.UltimateChannel);
        expect(meta.mnemonic).toBe('ulch(20, 20, 1)');
        expect(meta.description).toBe('Ultimate Channel ulch(20, 20, 1)');
        expect(meta.outputs.length).toBe(5);
        expect(meta.outputs[UltimateChannelOutput.Center].shape).toBe(Shape.Scalar);
        expect(meta.outputs[UltimateChannelOutput.SmoothedTrueRange].mnemonic).toBe('ulch-str(20, 20, 1)');
        expect(meta.outputs[UltimateChannelOutput.Band].shape).toBe(Shape.Band);

        const descriptor = descriptorOf(IndicatorIdentifier.UltimateChannel);
        expect(descriptor).toBeDefined();
        expect(descriptor?.family).toBe('John Ehlers');
        expect(descriptor?.adaptivity).toBe(Adaptivity.Static);
        expect(descriptor?.inputRequirement).toBe(InputRequirement.BarInput);
        expect(descriptor?.volumeUsage).toBe(VolumeUsage.NoVolume);
        expect(descriptor?.outputs[0].role).toBe(Role.Smoother);
        expect(descriptor?.outputs[0].pane).toBe(Pane.Price);
        expect(descriptor?.outputs[1].role).toBe(Role.Volatility);
        expect(descriptor?.outputs[1].pane).toBe(Pane.Own);
    });

    it('handles gaps, negative STR overshoot, NaN passthrough, validation, reset, entities, and factory', () => {
        const gaps = UltimateChannel.default();
        expect(gaps.update(100, 101, 99)).toEqual({ center: 100, smoothedTrueRange: 2, upper: 102, lower: 98 });
        expect(gaps.update(111, 112, 110)).toEqual({ center: 111, smoothedTrueRange: 12, upper: 123, lower: 99 });
        expect(gaps.update(90, 91, 89)).toEqual({ center: 90, smoothedTrueRange: 22, upper: 112, lower: 68 });

        const overshoot = UltimateChannel.default();
        const timestamp = new Date('2024-05-01T00:00:00Z');
        for (let step = 0; step < 50; step += 1) {
            const bar = new Bar();
            bar.time = timestamp;
            bar.open = 100;
            bar.high = 150;
            bar.low = 50;
            bar.close = 100;
            bar.volume = 100;
            overshoot.updateBar(bar);
        }
        let sawNegativeStr = false;
        for (let step = 0; step < 80; step += 1) {
            const bar = new Bar();
            bar.time = timestamp;
            bar.open = 100;
            bar.high = 100;
            bar.low = 100;
            bar.close = 100;
            bar.volume = 100;
            const out = overshoot.updateBar(bar);
            const strVal = (out[1] as Scalar).value;
            const upperVal = (out[2] as Scalar).value;
            const lowerVal = (out[3] as Scalar).value;
            const bandOut = out[4] as Band;
            if (strVal < 0) {
                sawNegativeStr = true;
                expect(upperVal).toBeLessThan(lowerVal);
                expect(bandOut.lower).toBeLessThanOrEqual(bandOut.upper);
            }
        }
        expect(sawNegativeStr).toBeTrue();

        expect(() => new UltimateChannel({ length: 0.5 })).toThrow();
        expect(() => new UltimateChannel({ strLength: 0 })).toThrow();
        expect(() => new UltimateChannel({ numStrs: -0.1 })).toThrow();

        const first = new UltimateChannel(defaultParams());
        const second = new UltimateChannel(defaultParams());
        for (let barIndex = 0; barIndex < 25; barIndex += 1) {
            first.update(data.testInput[barIndex], data.testHigh[barIndex], data.testLow[barIndex]);
            second.update(data.testInput[barIndex], data.testHigh[barIndex], data.testLow[barIndex]);
        }

        const missing = first.update(Number.NaN, data.testHigh[25], data.testLow[25]);
        expect(Number.isNaN(missing.center)).toBeTrue();
        expect(Number.isNaN(missing.smoothedTrueRange)).toBeTrue();
        expect(() => first.update(Number.POSITIVE_INFINITY, 105, 95)).toThrow();
        expect(() => first.update(100, 99, 98)).toThrow();
        expect(() => first.update(1e308, 1e308, -1e308)).toThrow();
        expect(
            first.update(data.testInput[25], data.testHigh[25], data.testLow[25]),
        ).toEqual(second.update(data.testInput[25], data.testHigh[25], data.testLow[25]));

        first.reset();
        expect(first.isPrimed()).toBeFalse();
        expect(first.samplesSeen).toBe(0);
        const fresh = new UltimateChannel(defaultParams());
        for (let barIndex = 0; barIndex < data.testInput.length; barIndex += 1) {
            expect(
                first.update(data.testInput[barIndex], data.testHigh[barIndex], data.testLow[barIndex]),
            ).toEqual(
                fresh.update(data.testInput[barIndex], data.testHigh[barIndex], data.testLow[barIndex]),
            );
        }

        const entityIndicator = new UltimateChannel({
            length: 5,
            strLength: 5,
            numStrs: 1,
            barComponent: BarComponent.Median,
        });
        const bar = new Bar();
        bar.time = timestamp;
        bar.open = 100;
        bar.high = 110;
        bar.low = 90;
        bar.close = 105;
        bar.volume = 100;
        const out0 = entityIndicator.updateBar(bar);
        expect((out0[0] as Scalar).value).toBe(100);
        expect((out0[1] as Scalar).value).toBe(20);

        const quote = new Quote();
        quote.time = timestamp;
        quote.bidPrice = 108;
        quote.askPrice = 112;
        quote.bidSize = 10;
        quote.askSize = 10;
        entityIndicator.updateQuote(quote);

        const trade = new Trade();
        trade.time = timestamp;
        trade.price = 104;
        trade.volume = 25;
        entityIndicator.updateTrade(trade);

        const scalar = new Scalar();
        scalar.time = timestamp;
        scalar.value = 106;
        const out3 = entityIndicator.updateScalar(scalar);
        expect((out3[4] as Band).lower).toBeLessThanOrEqual((out3[4] as Band).upper);

        const createdDefault = createIndicator(IndicatorIdentifier.UltimateChannel, {});
        expect(createdDefault.metadata().mnemonic).toBe('ulch(20, 20, 1)');

        const createdCustom = createIndicator(IndicatorIdentifier.UltimateChannel, {
            length: 10.5,
            strLength: 15.5,
            numStrs: 0,
            barComponent: BarComponent.Median,
        });
        expect(createdCustom.metadata().mnemonic).toBe('ulch(10.5, 15.5, 0, hl/2)');

        expect(() => createIndicator(IndicatorIdentifier.UltimateChannel, { unknownKey: 1 })).toThrow();
    });
});
