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
    SuperPassbandFilter,
    SuperPassbandFilterOutput,
    SuperPassbandFilterParams,
    defaultParams,
    formatNumber,
    superPassbandFilterBandMnemonic,
    superPassbandFilterMnemonic,
    superPassbandFilterNegativeRmsMnemonic,
    superPassbandFilterRmsMnemonic,
} from './super-passband-filter';

const FIXTURE_TOLERANCE = 1e-13;

interface ReferenceCase {
    readonly name: string;
    readonly params: SuperPassbandFilterParams;
    readonly expectedPb: readonly number[];
    readonly expectedRms: readonly number[];
    readonly expectedNegRms: readonly number[];
}

const REFERENCE_CASES: readonly ReferenceCase[] = [
    {
        name: 'P12_6_P210_W50',
        params: { period1: 2.6, period2: 10, rmsWindow: 50 },
        expectedPb: data.expectedP12_6_P210_W50_PB,
        expectedRms: data.expectedP12_6_P210_W50_RMS,
        expectedNegRms: data.expectedP12_6_P210_W50_NEG_RMS,
    },
    {
        name: 'P13_P24_W50',
        params: { period1: 3, period2: 4, rmsWindow: 50 },
        expectedPb: data.expectedP13_P24_W50_PB,
        expectedRms: data.expectedP13_P24_W50_RMS,
        expectedNegRms: data.expectedP13_P24_W50_NEG_RMS,
    },
    {
        name: 'P14_P23_W50',
        params: { period1: 4, period2: 3, rmsWindow: 50 },
        expectedPb: data.expectedP14_P23_W50_PB,
        expectedRms: data.expectedP14_P23_W50_RMS,
        expectedNegRms: data.expectedP14_P23_W50_NEG_RMS,
    },
    {
        name: 'P15_P210_W50',
        params: { period1: 5, period2: 10, rmsWindow: 50 },
        expectedPb: data.expectedP15_P210_W50_PB,
        expectedRms: data.expectedP15_P210_W50_RMS,
        expectedNegRms: data.expectedP15_P210_W50_NEG_RMS,
    },
    {
        name: 'P110_P220_W50',
        params: { period1: 10, period2: 20, rmsWindow: 50 },
        expectedPb: data.expectedP110_P220_W50_PB,
        expectedRms: data.expectedP110_P220_W50_RMS,
        expectedNegRms: data.expectedP110_P220_W50_NEG_RMS,
    },
    {
        name: 'P120_P240_W50',
        params: { period1: 20, period2: 40, rmsWindow: 50 },
        expectedPb: data.expectedP120_P240_W50_PB,
        expectedRms: data.expectedP120_P240_W50_RMS,
        expectedNegRms: data.expectedP120_P240_W50_NEG_RMS,
    },
    {
        name: 'P140_P260_W50',
        params: { period1: 40, period2: 60, rmsWindow: 50 },
        expectedPb: data.expectedP140_P260_W50_PB,
        expectedRms: data.expectedP140_P260_W50_RMS,
        expectedNegRms: data.expectedP140_P260_W50_NEG_RMS,
    },
    {
        name: 'P160_P240_W50',
        params: { period1: 60, period2: 40, rmsWindow: 50 },
        expectedPb: data.expectedP160_P240_W50_PB,
        expectedRms: data.expectedP160_P240_W50_RMS,
        expectedNegRms: data.expectedP160_P240_W50_NEG_RMS,
    },
    {
        name: 'P140_P240_W50',
        params: { period1: 40, period2: 40, rmsWindow: 50 },
        expectedPb: data.expectedP140_P240_W50_PB,
        expectedRms: data.expectedP140_P240_W50_RMS,
        expectedNegRms: data.expectedP140_P240_W50_NEG_RMS,
    },
    {
        name: 'P140_P241_W50',
        params: { period1: 40, period2: 41, rmsWindow: 50 },
        expectedPb: data.expectedP140_P241_W50_PB,
        expectedRms: data.expectedP140_P241_W50_RMS,
        expectedNegRms: data.expectedP140_P241_W50_NEG_RMS,
    },
    {
        name: 'P140_5_P260_5_W50',
        params: { period1: 40.5, period2: 60.5, rmsWindow: 50 },
        expectedPb: data.expectedP140_5_P260_5_W50_PB,
        expectedRms: data.expectedP140_5_P260_5_W50_RMS,
        expectedNegRms: data.expectedP140_5_P260_5_W50_NEG_RMS,
    },
    {
        name: 'P180_P2120_W50',
        params: { period1: 80, period2: 120, rmsWindow: 50 },
        expectedPb: data.expectedP180_P2120_W50_PB,
        expectedRms: data.expectedP180_P2120_W50_RMS,
        expectedNegRms: data.expectedP180_P2120_W50_NEG_RMS,
    },
    {
        name: 'P1150_P2200_W50',
        params: { period1: 150, period2: 200, rmsWindow: 50 },
        expectedPb: data.expectedP1150_P2200_W50_PB,
        expectedRms: data.expectedP1150_P2200_W50_RMS,
        expectedNegRms: data.expectedP1150_P2200_W50_NEG_RMS,
    },
    {
        name: 'P1200_P2252_W50',
        params: { period1: 200, period2: 252, rmsWindow: 50 },
        expectedPb: data.expectedP1200_P2252_W50_PB,
        expectedRms: data.expectedP1200_P2252_W50_RMS,
        expectedNegRms: data.expectedP1200_P2252_W50_NEG_RMS,
    },
    {
        name: 'P140_P260_W1',
        params: { period1: 40, period2: 60, rmsWindow: 1 },
        expectedPb: data.expectedP140_P260_W1_PB,
        expectedRms: data.expectedP140_P260_W1_RMS,
        expectedNegRms: data.expectedP140_P260_W1_NEG_RMS,
    },
    {
        name: 'P140_P260_W2',
        params: { period1: 40, period2: 60, rmsWindow: 2 },
        expectedPb: data.expectedP140_P260_W2_PB,
        expectedRms: data.expectedP140_P260_W2_RMS,
        expectedNegRms: data.expectedP140_P260_W2_NEG_RMS,
    },
    {
        name: 'P140_P260_W10',
        params: { period1: 40, period2: 60, rmsWindow: 10 },
        expectedPb: data.expectedP140_P260_W10_PB,
        expectedRms: data.expectedP140_P260_W10_RMS,
        expectedNegRms: data.expectedP140_P260_W10_NEG_RMS,
    },
    {
        name: 'P140_P260_W100',
        params: { period1: 40, period2: 60, rmsWindow: 100 },
        expectedPb: data.expectedP140_P260_W100_PB,
        expectedRms: data.expectedP140_P260_W100_RMS,
        expectedNegRms: data.expectedP140_P260_W100_NEG_RMS,
    },
    {
        name: 'P140_P260_W252',
        params: { period1: 40, period2: 60, rmsWindow: 252 },
        expectedPb: data.expectedP140_P260_W252_PB,
        expectedRms: data.expectedP140_P260_W252_RMS,
        expectedNegRms: data.expectedP140_P260_W252_NEG_RMS,
    },
    {
        name: 'P140_P260_W300',
        params: { period1: 40, period2: 60, rmsWindow: 300 },
        expectedPb: data.expectedP140_P260_W300_PB,
        expectedRms: data.expectedP140_P260_W300_RMS,
        expectedNegRms: data.expectedP140_P260_W300_NEG_RMS,
    },
];

function expectCloseOrNaN(actual: number, expected: number, label: string): void {
    if (Number.isNaN(expected)) {
        expect(Number.isNaN(actual)).withContext(`${label}: expected NaN, got ${actual}`).toBeTrue();
        return;
    }
    expect(Number.isNaN(actual)).withContext(`${label}: expected ${expected}, got NaN`).toBeFalse();
    expect(Math.abs(actual - expected)).withContext(`${label}: diff`).toBeLessThanOrEqual(FIXTURE_TOLERANCE);
    if (expected === 0) {
        expect(Object.is(actual, expected)).withContext(`${label}: signed zero mismatch`).toBeTrue();
    }
}

describe('SuperPassbandFilter', () => {
    it('matches all twenty reference cases to 13+ decimal places', () => {
        expect(data.testInput.length).toBe(252);
        expect(REFERENCE_CASES.length).toBe(20);

        for (const rc of REFERENCE_CASES) {
            const indicator = new SuperPassbandFilter(rc.params);
            const expectedWarmup = Math.max(1, (rc.params.rmsWindow ?? 50) - 1);
            expect(indicator.passbandWarmupBars).toBe(1);
            expect(indicator.rmsWarmupBars).toBe(expectedWarmup);
            expect(indicator.warmupBars).toBe(expectedWarmup);

            for (let barIndex = 0; barIndex < data.testInput.length; barIndex++) {
                const computed = indicator.update(data.testInput[barIndex]);
                expect(indicator.isPassbandPrimed()).toBe(barIndex >= 1);
                expect(indicator.isPrimed()).toBe(barIndex >= expectedWarmup);
                expectCloseOrNaN(computed.passband, rc.expectedPb[barIndex], `${rc.name} pb[${barIndex}]`);
                expectCloseOrNaN(computed.rms, rc.expectedRms[barIndex], `${rc.name} rms[${barIndex}]`);
                expectCloseOrNaN(computed.negativeRms, rc.expectedNegRms[barIndex], `${rc.name} negRms[${barIndex}]`);
            }

            const lastIndex = data.testInput.length - 1;
            expectCloseOrNaN(indicator.passband, rc.expectedPb[lastIndex], `${rc.name} getter pb`);
            expectCloseOrNaN(indicator.rms, rc.expectedRms[lastIndex], `${rc.name} getter rms`);
            expectCloseOrNaN(indicator.negativeRms, rc.expectedNegRms[lastIndex], `${rc.name} getter negRms`);
        }
    });

    it('formats mnemonics across all four outputs and component combinations', () => {
        expect(formatNumber(-0)).toBe('0');
        expect(superPassbandFilterMnemonic()).toBe('spbf(40, 60, 50)');
        expect(superPassbandFilterRmsMnemonic()).toBe('spbf-rms(40, 60, 50)');
        expect(superPassbandFilterNegativeRmsMnemonic()).toBe('spbf-neg-rms(40, 60, 50)');
        expect(superPassbandFilterBandMnemonic()).toBe('spbf-band(40, 60, 50)');

        expect(superPassbandFilterMnemonic({ period1: 40.5, period2: 60.5, rmsWindow: 50 })).toBe('spbf(40.5, 60.5, 50)');
        expect(superPassbandFilterMnemonic({ barComponent: BarComponent.Median })).toBe('spbf(40, 60, 50, hl/2)');
        expect(superPassbandFilterRmsMnemonic({ quoteComponent: QuoteComponent.Bid })).toBe('spbf-rms(40, 60, 50, b)');
        expect(superPassbandFilterNegativeRmsMnemonic({ tradeComponent: TradeComponent.Volume })).toBe('spbf-neg-rms(40, 60, 50, v)');
        expect(
            superPassbandFilterBandMnemonic({
                barComponent: BarComponent.Typical,
                quoteComponent: QuoteComponent.Ask,
            }),
        ).toBe('spbf-band(40, 60, 50, hlc/3, a)');
        expect(
            superPassbandFilterMnemonic({
                barComponent: BarComponent.Open,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('spbf(40, 60, 50, o, v)');
        expect(
            superPassbandFilterMnemonic({
                quoteComponent: QuoteComponent.Weighted,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('spbf(40, 60, 50, (bbs+aas)/(bs+as), v)');
        expect(
            superPassbandFilterMnemonic({
                barComponent: BarComponent.Average,
                quoteComponent: QuoteComponent.Ask,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('spbf(40, 60, 50, ohlc/4, a, v)');
    });

    it('builds metadata and matches descriptor registry', () => {
        expect(SuperPassbandFilterOutput.Passband).toBe(0);
        expect(SuperPassbandFilterOutput.Rms).toBe(1);
        expect(SuperPassbandFilterOutput.NegativeRms).toBe(2);
        expect(SuperPassbandFilterOutput.Band).toBe(3);

        const descriptor = descriptorOf(IndicatorIdentifier.SuperPassbandFilter);
        expect(descriptor).toBeDefined();
        expect(descriptor!.family).toBe('John Ehlers');
        expect(descriptor!.adaptivity).toBe(Adaptivity.Static);
        expect(descriptor!.inputRequirement).toBe(InputRequirement.ScalarInput);
        expect(descriptor!.volumeUsage).toBe(VolumeUsage.NoVolume);
        expect(descriptor!.outputs.length).toBe(4);

        const indicator = SuperPassbandFilter.default();
        const meta = indicator.metadata();
        expect(meta.identifier).toBe(IndicatorIdentifier.SuperPassbandFilter);
        expect(meta.mnemonic).toBe('spbf(40, 60, 50)');
        expect(meta.description).toBe('Super Passband Filter spbf(40, 60, 50)');
        expect(meta.outputs.length).toBe(4);
        expect(meta.outputs[0].shape).toBe(Shape.Scalar);
        expect(meta.outputs[1].shape).toBe(Shape.Scalar);
        expect(meta.outputs[2].shape).toBe(Shape.Scalar);
        expect(meta.outputs[3].shape).toBe(Shape.Band);
        expect(descriptor!.outputs[0].role).toBe(Role.Oscillator);
        expect(descriptor!.outputs[1].role).toBe(Role.Envelope);
        expect(descriptor!.outputs[2].role).toBe(Role.Envelope);
        expect(descriptor!.outputs[3].role).toBe(Role.Envelope);
        for (const outDesc of descriptor!.outputs) {
            expect(outDesc.pane).toBe(Pane.Own);
        }
    });

    it('handles validation, NaN omission, infinities, reset, entities, and factory', () => {
        for (const badPeriod of [2.5, 2, 0, -5, Number.NaN, Number.POSITIVE_INFINITY, Number.NEGATIVE_INFINITY, true, '40']) {
            expect(() => new SuperPassbandFilter({ period1: badPeriod as number })).toThrow();
            expect(() => new SuperPassbandFilter({ period2: badPeriod as number })).toThrow();
        }
        for (const badWindow of [0, -1, 1.5, Number.NaN, Number.POSITIVE_INFINITY, true, '50']) {
            expect(() => new SuperPassbandFilter({ rmsWindow: badWindow as number })).toThrow();
        }

        const first = SuperPassbandFilter.default();
        const second = new SuperPassbandFilter(defaultParams());
        for (let barIndex = 0; barIndex < 55; barIndex++) {
            first.update(data.testInput[barIndex]);
            second.update(data.testInput[barIndex]);
        }

        const beforeState = first.state;
        const missing = first.update(Number.NaN);
        expect(Number.isNaN(missing.passband)).toBeTrue();
        expect(Number.isNaN(missing.rms)).toBeTrue();
        expect(Number.isNaN(missing.negativeRms)).toBeTrue();
        expect(first.state).toEqual(beforeState);

        expect(() => first.update(Number.POSITIVE_INFINITY)).toThrow();
        expect(() => first.update(Number.NEGATIVE_INFINITY)).toThrow();
        expect(first.state).toEqual(beforeState);

        expect(first.update(data.testInput[55])).toEqual(second.update(data.testInput[55]));

        first.reset();
        expect(first.isPrimed()).toBeFalse();
        expect(first.isPassbandPrimed()).toBeFalse();
        expect(first.samplesSeen).toBe(0);
        const fresh = SuperPassbandFilter.default();
        for (let barIndex = 0; barIndex < data.testInput.length; barIndex++) {
            const replayed = first.update(data.testInput[barIndex]);
            const expected = fresh.update(data.testInput[barIndex]);
            expectCloseOrNaN(replayed.passband, expected.passband, `reset pb[${barIndex}]`);
            expectCloseOrNaN(replayed.rms, expected.rms, `reset rms[${barIndex}]`);
            expectCloseOrNaN(replayed.negativeRms, expected.negativeRms, `reset negRms[${barIndex}]`);
        }

        const timestamp = new Date('2024-07-01T00:00:00Z');
        const entityIndicator = new SuperPassbandFilter({
            period1: 10,
            period2: 20,
            rmsWindow: 3,
            barComponent: BarComponent.Median,
        });

        const bar0 = new Bar();
        bar0.time = timestamp;
        bar0.open = data.testOpen[0];
        bar0.high = data.testHigh[0];
        bar0.low = data.testLow[0];
        bar0.close = data.testInput[0];
        bar0.volume = 1000;
        const out0 = entityIndicator.updateBar(bar0);
        expect(out0.length).toBe(4);
        expect(Number.isNaN((out0[3] as Band).lower) && Number.isNaN((out0[3] as Band).upper)).toBeTrue();

        const quote1 = new Quote();
        quote1.time = timestamp;
        quote1.bidPrice = 99;
        quote1.askPrice = 101;
        quote1.bidSize = 10;
        quote1.askSize = 10;
        const out1 = entityIndicator.updateQuote(quote1);
        expect(Number.isNaN((out1[3] as Band).lower) && Number.isNaN((out1[3] as Band).upper)).toBeTrue();

        const trade2 = new Trade();
        trade2.time = timestamp;
        trade2.price = 104;
        trade2.volume = 50;
        const out2 = entityIndicator.updateTrade(trade2);
        const band2 = out2[3] as Band;
        expect(Number.isNaN(band2.lower) || Number.isNaN(band2.upper)).toBeFalse();
        expect(band2.lower).toBe((out2[2] as Scalar).value);
        expect(band2.upper).toBe((out2[1] as Scalar).value);

        const scalar3 = new Scalar();
        scalar3.time = timestamp;
        scalar3.value = 106;
        const out3 = entityIndicator.updateScalar(scalar3);
        expect(Number.isNaN((out3[3] as Band).lower) || Number.isNaN((out3[3] as Band).upper)).toBeFalse();

        const createdDefault = createIndicator(IndicatorIdentifier.SuperPassbandFilter, {});
        expect(createdDefault.metadata().mnemonic).toBe('spbf(40, 60, 50)');

        const createdCustom = createIndicator(IndicatorIdentifier.SuperPassbandFilter, {
            period1: 20.5,
            period2: 40.5,
            rmsWindow: 30,
            barComponent: BarComponent.Median,
        });
        expect(createdCustom.metadata().mnemonic).toBe('spbf(20.5, 40.5, 30, hl/2)');

        for (const badParams of [
            { unknown: 1 },
            { period1: null },
            { rmsWindow: null },
            { period1: 2.5 },
            { rmsWindow: 0 },
            { rmsWindow: 1.5 },
            { rms_window: 50 },
        ]) {
            expect(() =>
                createIndicator(
                    IndicatorIdentifier.SuperPassbandFilter,
                    badParams as Record<string, unknown>,
                ),
            ).toThrow();
        }
    });
});
