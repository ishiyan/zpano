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
    UltimateBands,
    UltimateBandsOutput,
    UltimateBandsParams,
    defaultParams,
    formatNumber,
    ultimateBandsBandMnemonic,
    ultimateBandsLowerMnemonic,
    ultimateBandsMnemonic,
    ultimateBandsStandardDeviationMnemonic,
    ultimateBandsUpperMnemonic,
} from './ultimate-bands';

const FIXTURE_TOLERANCE = 5e-12;

interface ReferenceCase {
    readonly name: string;
    readonly params: UltimateBandsParams;
    readonly expectedCenter: readonly number[];
    readonly expectedSd: readonly number[];
    readonly expectedUpper: readonly number[];
    readonly expectedLower: readonly number[];
}

const REFERENCE_CASES: readonly ReferenceCase[] = [
    {
        name: 'L20_M1',
        params: { length: 20, numStandardDeviations: 1.0 },
        expectedCenter: data.expectedL20_M1_CENTER,
        expectedSd: data.expectedL20_M1_SD,
        expectedUpper: data.expectedL20_M1_UPPER,
        expectedLower: data.expectedL20_M1_LOWER,
    },
    {
        name: 'L1_M1',
        params: { length: 1, numStandardDeviations: 1.0 },
        expectedCenter: data.expectedL1_M1_CENTER,
        expectedSd: data.expectedL1_M1_SD,
        expectedUpper: data.expectedL1_M1_UPPER,
        expectedLower: data.expectedL1_M1_LOWER,
    },
    {
        name: 'L2_M1',
        params: { length: 2, numStandardDeviations: 1.0 },
        expectedCenter: data.expectedL2_M1_CENTER,
        expectedSd: data.expectedL2_M1_SD,
        expectedUpper: data.expectedL2_M1_UPPER,
        expectedLower: data.expectedL2_M1_LOWER,
    },
    {
        name: 'L3_M1',
        params: { length: 3, numStandardDeviations: 1.0 },
        expectedCenter: data.expectedL3_M1_CENTER,
        expectedSd: data.expectedL3_M1_SD,
        expectedUpper: data.expectedL3_M1_UPPER,
        expectedLower: data.expectedL3_M1_LOWER,
    },
    {
        name: 'L5_M1',
        params: { length: 5, numStandardDeviations: 1.0 },
        expectedCenter: data.expectedL5_M1_CENTER,
        expectedSd: data.expectedL5_M1_SD,
        expectedUpper: data.expectedL5_M1_UPPER,
        expectedLower: data.expectedL5_M1_LOWER,
    },
    {
        name: 'L8_M1',
        params: { length: 8, numStandardDeviations: 1.0 },
        expectedCenter: data.expectedL8_M1_CENTER,
        expectedSd: data.expectedL8_M1_SD,
        expectedUpper: data.expectedL8_M1_UPPER,
        expectedLower: data.expectedL8_M1_LOWER,
    },
    {
        name: 'L40_M1',
        params: { length: 40, numStandardDeviations: 1.0 },
        expectedCenter: data.expectedL40_M1_CENTER,
        expectedSd: data.expectedL40_M1_SD,
        expectedUpper: data.expectedL40_M1_UPPER,
        expectedLower: data.expectedL40_M1_LOWER,
    },
    {
        name: 'L60_M1',
        params: { length: 60, numStandardDeviations: 1.0 },
        expectedCenter: data.expectedL60_M1_CENTER,
        expectedSd: data.expectedL60_M1_SD,
        expectedUpper: data.expectedL60_M1_UPPER,
        expectedLower: data.expectedL60_M1_LOWER,
    },
    {
        name: 'L252_M1',
        params: { length: 252, numStandardDeviations: 1.0 },
        expectedCenter: data.expectedL252_M1_CENTER,
        expectedSd: data.expectedL252_M1_SD,
        expectedUpper: data.expectedL252_M1_UPPER,
        expectedLower: data.expectedL252_M1_LOWER,
    },
    {
        name: 'L20_M0',
        params: { length: 20, numStandardDeviations: 0.0 },
        expectedCenter: data.expectedL20_M0_CENTER,
        expectedSd: data.expectedL20_M0_SD,
        expectedUpper: data.expectedL20_M0_UPPER,
        expectedLower: data.expectedL20_M0_LOWER,
    },
    {
        name: 'L20_M0_5',
        params: { length: 20, numStandardDeviations: 0.5 },
        expectedCenter: data.expectedL20_M0_5_CENTER,
        expectedSd: data.expectedL20_M0_5_SD,
        expectedUpper: data.expectedL20_M0_5_UPPER,
        expectedLower: data.expectedL20_M0_5_LOWER,
    },
    {
        name: 'L20_M2',
        params: { length: 20, numStandardDeviations: 2.0 },
        expectedCenter: data.expectedL20_M2_CENTER,
        expectedSd: data.expectedL20_M2_SD,
        expectedUpper: data.expectedL20_M2_UPPER,
        expectedLower: data.expectedL20_M2_LOWER,
    },
];

function expectScalar(actual: number, expected: number, context: string): void {
    if (Number.isNaN(expected)) {
        expect(Number.isNaN(actual)).withContext(context).toBeTrue();
    } else {
        expect(Math.abs(actual - expected)).withContext(context).toBeLessThanOrEqual(FIXTURE_TOLERANCE);
    }
}

describe('UltimateBands', () => {
    for (const refCase of REFERENCE_CASES) {
        it(`matches reference fixture ${refCase.name}`, () => {
            const indicator = new UltimateBands(refCase.params);
            const expectedLength = refCase.params.length ?? 20;
            expect(indicator.warmupBars).toBe(expectedLength - 1);

            for (let barIndex = 0; barIndex < data.testInput.length; barIndex += 1) {
                const computed = indicator.update(data.testInput[barIndex]);
                expect(indicator.isPrimed()).toBe(barIndex >= expectedLength - 1);
                expectScalar(computed.center, refCase.expectedCenter[barIndex], `${refCase.name} center[${barIndex}]`);
                expectScalar(computed.standardDeviation, refCase.expectedSd[barIndex], `${refCase.name} sd[${barIndex}]`);
                expectScalar(computed.upper, refCase.expectedUpper[barIndex], `${refCase.name} upper[${barIndex}]`);
                expectScalar(computed.lower, refCase.expectedLower[barIndex], `${refCase.name} lower[${barIndex}]`);
            }
        });
    }

    it('formats primary and secondary mnemonics and component suffixes', () => {
        expect(formatNumber(-0)).toBe('0');
        expect(ultimateBandsMnemonic()).toBe('ulb(20, 1)');
        expect(ultimateBandsStandardDeviationMnemonic()).toBe('ulb-sd(20, 1)');
        expect(ultimateBandsUpperMnemonic()).toBe('ulb-upper(20, 1)');
        expect(ultimateBandsLowerMnemonic()).toBe('ulb-lower(20, 1)');
        expect(ultimateBandsBandMnemonic()).toBe('ulb-band(20, 1)');

        expect(ultimateBandsMnemonic({ length: 20, numStandardDeviations: 0.5 })).toBe('ulb(20, 0.5)');
        expect(ultimateBandsMnemonic({ length: 20, numStandardDeviations: -0 })).toBe('ulb(20, 0)');
        expect(ultimateBandsMnemonic({ barComponent: BarComponent.Median })).toBe('ulb(20, 1, hl/2)');
        expect(ultimateBandsMnemonic({ quoteComponent: QuoteComponent.Bid })).toBe('ulb(20, 1, b)');
        expect(ultimateBandsMnemonic({ tradeComponent: TradeComponent.Volume })).toBe('ulb(20, 1, v)');
        expect(ultimateBandsMnemonic({ barComponent: BarComponent.High, quoteComponent: QuoteComponent.Ask })).toBe('ulb(20, 1, h, a)');
        expect(ultimateBandsMnemonic({ barComponent: BarComponent.Low, tradeComponent: TradeComponent.Volume })).toBe('ulb(20, 1, l, v)');
        expect(ultimateBandsMnemonic({ quoteComponent: QuoteComponent.WeightedMid, tradeComponent: TradeComponent.Volume })).toBe('ulb(20, 1, (bas+abs)/(bs+as), v)');
    });

    it('exposes accurate metadata and descriptor entries', () => {
        const indicator = UltimateBands.default();
        const meta = indicator.metadata();
        expect(meta.identifier).toBe(IndicatorIdentifier.UltimateBands);
        expect(meta.mnemonic).toBe('ulb(20, 1)');
        expect(meta.outputs.length).toBe(5);
        expect(meta.outputs[UltimateBandsOutput.Center].shape).toBe(Shape.Scalar);
        expect(meta.outputs[UltimateBandsOutput.Band].shape).toBe(Shape.Band);
        expect(meta.outputs[UltimateBandsOutput.Band].mnemonic).toBe('ulb-band(20, 1)');

        const descriptor = descriptorOf(IndicatorIdentifier.UltimateBands);
        expect(descriptor).toBeDefined();
        expect(descriptor!.family).toBe('John Ehlers');
        expect(descriptor!.adaptivity).toBe(Adaptivity.Static);
        expect(descriptor!.inputRequirement).toBe(InputRequirement.ScalarInput);
        expect(descriptor!.volumeUsage).toBe(VolumeUsage.NoVolume);
        expect(descriptor!.outputs[0].role).toBe(Role.Smoother);
        expect(descriptor!.outputs[1].pane).toBe(Pane.Own);
        expect(descriptor!.outputs[4].shape).toBe(Shape.Band);
    });

    it('validates parameters, missing NaN samples, reset, entity updates, and factory', () => {
        for (const badLength of [0, -1, 1.5, Number.NaN, Number.POSITIVE_INFINITY]) {
            expect(() => new UltimateBands({ length: badLength })).toThrow();
        }
        for (const badScale of [-0.1, Number.NaN, Number.POSITIVE_INFINITY]) {
            expect(() => new UltimateBands({ numStandardDeviations: badScale })).toThrow();
        }

        const first = new UltimateBands(defaultParams());
        const second = new UltimateBands(defaultParams());
        for (let barIndex = 0; barIndex < 25; barIndex += 1) {
            first.update(data.testInput[barIndex]);
            second.update(data.testInput[barIndex]);
        }

        const missing = first.update(Number.NaN);
        expect(Number.isNaN(missing.center)).toBeTrue();
        expect(Number.isNaN(missing.standardDeviation)).toBeTrue();
        expect(() => first.update(Number.POSITIVE_INFINITY)).toThrow();
        expect(first.update(data.testInput[25])).toEqual(second.update(data.testInput[25]));

        first.reset();
        expect(first.isPrimed()).toBeFalse();
        expect(first.samplesSeen).toBe(0);
        const fresh = new UltimateBands(defaultParams());
        for (let barIndex = 0; barIndex < data.testInput.length; barIndex += 1) {
            const actual = first.update(data.testInput[barIndex]);
            const expected = fresh.update(data.testInput[barIndex]);
            expectScalar(actual.center, expected.center, `reset center[${barIndex}]`);
            expectScalar(actual.standardDeviation, expected.standardDeviation, `reset sd[${barIndex}]`);
            expectScalar(actual.upper, expected.upper, `reset upper[${barIndex}]`);
            expectScalar(actual.lower, expected.lower, `reset lower[${barIndex}]`);
        }

        const entityIndicator = new UltimateBands({ length: 3, numStandardDeviations: 1, barComponent: BarComponent.Median });
        const timestamp = new Date('2024-05-01T00:00:00Z');
        const bar = new Bar();
        bar.time = timestamp;
        bar.open = data.testOpen[0];
        bar.high = data.testHigh[0];
        bar.low = data.testLow[0];
        bar.close = data.testInput[0];
        bar.volume = 100;
        const out0 = entityIndicator.updateBar(bar);
        expect(out0.length).toBe(5);
        expect(Number.isNaN((out0[4] as Band).lower)).toBeTrue();

        const quote = new Quote();
        quote.time = timestamp;
        quote.bidPrice = 99;
        quote.askPrice = 101;
        quote.bidSize = 10;
        quote.askSize = 10;
        entityIndicator.updateQuote(quote);

        const trade = new Trade();
        trade.time = timestamp;
        trade.price = 102;
        trade.volume = 25;
        const out2 = entityIndicator.updateTrade(trade);
        expect((out2[4] as Band).lower).toBeCloseTo((out2[3] as Scalar).value, 13);
        expect((out2[4] as Band).upper).toBeCloseTo((out2[2] as Scalar).value, 13);

        const scalar = new Scalar();
        scalar.time = timestamp;
        scalar.value = 105;
        const out3 = entityIndicator.updateScalar(scalar);
        expect((out3[4] as Band).lower).toBeLessThanOrEqual((out3[4] as Band).upper);

        const createdDefault = createIndicator(IndicatorIdentifier.UltimateBands, {});
        expect(createdDefault.metadata().mnemonic).toBe('ulb(20, 1)');

        const createdZeroWidth = createIndicator(IndicatorIdentifier.UltimateBands, {
            length: 10,
            numStandardDeviations: 0,
            barComponent: BarComponent.Median,
        });
        expect(createdZeroWidth.metadata().mnemonic).toBe('ulb(10, 0, hl/2)');

        expect(() => createIndicator(IndicatorIdentifier.UltimateBands, { unknownKey: 1 })).toThrow();
    });
});
