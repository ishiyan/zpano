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
    JackAndJill,
    JackAndJillOutput,
    JackAndJillParams,
    defaultParams,
    formatNumber,
    jackAndJillBandMnemonic,
    jackAndJillJillMnemonic,
    jackAndJillMnemonic,
    jackAndJillOscMnemonic,
} from './jack-and-jill';

// V8 uses fdlibm for Math.exp/Math.cos (1-ulp difference vs C libm), which Ehlers'
// closed-loop positive-feedback period adaptation can amplify during fast collapses.
const FIXTURE_TOLERANCE = 1e-9;
const ORACLE_TOLERANCE = 1e-14;

function chronologicalOracle(
    closes: readonly number[],
    period0: number,
    rmsLength: number,
): { jack: number; jill: number; osc: number }[] {
    const jackHistory: number[] = [];
    const jillHistory: number[] = [];
    const jackDiffs: number[] = [];
    const jillDiffs: number[] = [];

    let jackPeriod = period0;
    let jillPeriod = period0;
    let jackRms = 0.0;
    let jillRms = 0.0;
    let jackRoc = 0.0;
    let jillRoc = 0.0;

    const results: { jack: number; jill: number; osc: number }[] = [];
    for (let barIndex = 0; barIndex < closes.length; barIndex += 1) {
        const price = closes[barIndex];
        let jackVal: number;
        let jillVal: number;
        if (barIndex + 1 < 4) {
            jackVal = price;
            jillVal = price;
        } else {
            const previousPrice = closes[barIndex - 1];
            const omegaJack = (Math.sqrt(2.0) * Math.PI) / jackPeriod;
            const qJack = Math.exp(-omegaJack);
            const c1Jack = 2.0 * qJack * Math.cos(omegaJack);
            const c2Jack = qJack * qJack;
            const a0Jack = ((1.0 - c1Jack) + c2Jack) / 2.0;
            jackVal =
                (a0Jack * (price + previousPrice) + c1Jack * jackHistory[barIndex - 1]) -
                c2Jack * jackHistory[barIndex - 2];

            const omegaJill = (Math.sqrt(2.0) * Math.PI) / jillPeriod;
            const qJill = Math.exp(-omegaJill);
            const c1Jill = 2.0 * qJill * Math.cos(omegaJill);
            const c2Jill = qJill * qJill;
            const a0Jill = ((1.0 - c1Jill) + c2Jill) / 2.0;
            jillVal =
                (a0Jill * (price + previousPrice) + c1Jill * jillHistory[barIndex - 1]) -
                c2Jill * jillHistory[barIndex - 2];
        }
        jackHistory.push(jackVal);
        jillHistory.push(jillVal);

        if (barIndex === 0) {
            results.push({ jack: Number.NaN, jill: Number.NaN, osc: Number.NaN });
            continue;
        }

        const jackDiff = jackVal - jackHistory[barIndex - 1];
        const jillDiff = jillVal - jillHistory[barIndex - 1];
        jackDiffs.push(jackDiff);
        jillDiffs.push(jillDiff);

        if (jackDiffs.length < rmsLength) {
            results.push({ jack: Number.NaN, jill: Number.NaN, osc: Number.NaN });
            continue;
        }

        let jackSumSq = 0.0;
        let jillSumSq = 0.0;
        for (let offset = 0; offset < rmsLength; offset += 1) {
            const jd = jackDiffs[jackDiffs.length - 1 - offset];
            const ld = jillDiffs[jillDiffs.length - 1 - offset];
            jackSumSq = jackSumSq + jd * jd;
            jillSumSq = jillSumSq + ld * ld;
        }
        if (jackSumSq !== 0.0) {
            jackRms = Math.sqrt(jackSumSq / rmsLength);
        }
        if (jillSumSq !== 0.0) {
            jillRms = Math.sqrt(jillSumSq / rmsLength);
        }
        if (jackRms !== 0.0) {
            jackRoc = Math.abs(jackDiff / jackRms);
        }
        if (jackRoc > 2.0) {
            jackRoc = 2.0;
        }
        if (jillRms !== 0.0) {
            jillRoc = Math.abs(jillDiff / jillRms);
        }
        if (jillRoc > 2.0) {
            jillRoc = 2.0;
        }
        const jackFactor = 1.0 - 0.5 * jackRoc;
        jackPeriod = Math.max(2.0, (period0 * jackFactor) * jackFactor);
        const jillFactor = 1.0 + 0.5 * jillRoc;
        jillPeriod = (period0 * jillFactor) * jillFactor;

        results.push({ jack: jackVal, jill: jillVal, osc: jackVal - jillVal });
    }
    return results;
}

interface ReferenceCase {
    readonly name: string;
    readonly params: JackAndJillParams;
    readonly expectedJack: readonly number[];
    readonly expectedJill: readonly number[];
    readonly expectedOsc: readonly number[];
}

const REFERENCE_CASES: readonly ReferenceCase[] = [
    { name: 'P20_R81', params: { period0: 20, rmsLength: 81 }, expectedJack: data.expectedP20_R81_JACK, expectedJill: data.expectedP20_R81_JILL, expectedOsc: data.expectedP20_R81_OSC },
    { name: 'P2_R81', params: { period0: 2, rmsLength: 81 }, expectedJack: data.expectedP2_R81_JACK, expectedJill: data.expectedP2_R81_JILL, expectedOsc: data.expectedP2_R81_OSC },
    { name: 'P4_R81', params: { period0: 4, rmsLength: 81 }, expectedJack: data.expectedP4_R81_JACK, expectedJill: data.expectedP4_R81_JILL, expectedOsc: data.expectedP4_R81_OSC },
    { name: 'P7_5_R15', params: { period0: 7.5, rmsLength: 15 }, expectedJack: data.expectedP7_5_R15_JACK, expectedJill: data.expectedP7_5_R15_JILL, expectedOsc: data.expectedP7_5_R15_OSC },
    { name: 'P10_R81', params: { period0: 10, rmsLength: 81 }, expectedJack: data.expectedP10_R81_JACK, expectedJill: data.expectedP10_R81_JILL, expectedOsc: data.expectedP10_R81_OSC },
    { name: 'P12_R81', params: { period0: 12, rmsLength: 81 }, expectedJack: data.expectedP12_R81_JACK, expectedJill: data.expectedP12_R81_JILL, expectedOsc: data.expectedP12_R81_OSC },
    { name: 'P12_5_R81', params: { period0: 12.5, rmsLength: 81 }, expectedJack: data.expectedP12_5_R81_JACK, expectedJill: data.expectedP12_5_R81_JILL, expectedOsc: data.expectedP12_5_R81_OSC },
    { name: 'P14_R20', params: { period0: 14, rmsLength: 20 }, expectedJack: data.expectedP14_R20_JACK, expectedJill: data.expectedP14_R20_JILL, expectedOsc: data.expectedP14_R20_OSC },
    { name: 'P30_R81', params: { period0: 30, rmsLength: 81 }, expectedJack: data.expectedP30_R81_JACK, expectedJill: data.expectedP30_R81_JILL, expectedOsc: data.expectedP30_R81_OSC },
    { name: 'P40_R81', params: { period0: 40, rmsLength: 81 }, expectedJack: data.expectedP40_R81_JACK, expectedJill: data.expectedP40_R81_JILL, expectedOsc: data.expectedP40_R81_OSC },
    { name: 'P60_R81', params: { period0: 60, rmsLength: 81 }, expectedJack: data.expectedP60_R81_JACK, expectedJill: data.expectedP60_R81_JILL, expectedOsc: data.expectedP60_R81_OSC },
    { name: 'P120_R81', params: { period0: 120, rmsLength: 81 }, expectedJack: data.expectedP120_R81_JACK, expectedJill: data.expectedP120_R81_JILL, expectedOsc: data.expectedP120_R81_OSC },
    { name: 'P20_R1', params: { period0: 20, rmsLength: 1 }, expectedJack: data.expectedP20_R1_JACK, expectedJill: data.expectedP20_R1_JILL, expectedOsc: data.expectedP20_R1_OSC },
    { name: 'P20_R2', params: { period0: 20, rmsLength: 2 }, expectedJack: data.expectedP20_R2_JACK, expectedJill: data.expectedP20_R2_JILL, expectedOsc: data.expectedP20_R2_OSC },
    { name: 'P20_R10', params: { period0: 20, rmsLength: 10 }, expectedJack: data.expectedP20_R10_JACK, expectedJill: data.expectedP20_R10_JILL, expectedOsc: data.expectedP20_R10_OSC },
    { name: 'P20_R20', params: { period0: 20, rmsLength: 20 }, expectedJack: data.expectedP20_R20_JACK, expectedJill: data.expectedP20_R20_JILL, expectedOsc: data.expectedP20_R20_OSC },
    { name: 'P20_R50', params: { period0: 20, rmsLength: 50 }, expectedJack: data.expectedP20_R50_JACK, expectedJill: data.expectedP20_R50_JILL, expectedOsc: data.expectedP20_R50_OSC },
    { name: 'P20_R120', params: { period0: 20, rmsLength: 120 }, expectedJack: data.expectedP20_R120_JACK, expectedJill: data.expectedP20_R120_JILL, expectedOsc: data.expectedP20_R120_OSC },
    { name: 'P20_R251', params: { period0: 20, rmsLength: 251 }, expectedJack: data.expectedP20_R251_JACK, expectedJill: data.expectedP20_R251_JILL, expectedOsc: data.expectedP20_R251_OSC },
    { name: 'P20_R252', params: { period0: 20, rmsLength: 252 }, expectedJack: data.expectedP20_R252_JACK, expectedJill: data.expectedP20_R252_JILL, expectedOsc: data.expectedP20_R252_OSC },
];

function expectCloseOrNaN(actual: number, expected: number, tolerance = FIXTURE_TOLERANCE): void {
    if (Number.isNaN(expected)) {
        expect(Number.isNaN(actual)).toBeTrue();
        return;
    }
    expect(Number.isNaN(actual)).toBeFalse();
    const scale = Math.max(1.0, Math.abs(expected));
    expect(Math.abs(actual - expected)).toBeLessThanOrEqual(tolerance * scale);
}

describe('JackAndJill', () => {
    for (const testCase of REFERENCE_CASES) {
        it(`matches reference case ${testCase.name}`, () => {
            const indicator = new JackAndJill(testCase.params);
            const rmsLength = testCase.params.rmsLength!;
            expect(indicator.warmupBars).toBe(rmsLength);

            const oracle = chronologicalOracle(data.testInput, testCase.params.period0!, rmsLength);
            for (let barIndex = 0; barIndex < data.testInput.length; barIndex += 1) {
                const computed = indicator.update(data.testInput[barIndex]);
                expectCloseOrNaN(computed.jack, testCase.expectedJack[barIndex], FIXTURE_TOLERANCE);
                expectCloseOrNaN(computed.jill, testCase.expectedJill[barIndex], FIXTURE_TOLERANCE);
                expectCloseOrNaN(computed.osc, testCase.expectedOsc[barIndex], FIXTURE_TOLERANCE);
                expectCloseOrNaN(computed.jack, oracle[barIndex].jack, ORACLE_TOLERANCE);
                expectCloseOrNaN(computed.jill, oracle[barIndex].jill, ORACLE_TOLERANCE);
                expectCloseOrNaN(computed.osc, oracle[barIndex].osc, ORACLE_TOLERANCE);
                expect(indicator.isPrimed()).toBe(barIndex >= rmsLength);
            }
        });
    }

    it('exposes metadata, descriptor, and mnemonics', () => {
        expect(formatNumber(-0)).toBe('0');
        expect(jackAndJillMnemonic()).toBe('jnj(20, 81)');
        expect(jackAndJillJillMnemonic()).toBe('jnj-jill(20, 81)');
        expect(jackAndJillOscMnemonic()).toBe('jnj-osc(20, 81)');
        expect(jackAndJillBandMnemonic()).toBe('jnj-band(20, 81)');

        const customMnemonic = jackAndJillMnemonic({
            period0: 12.5,
            rmsLength: 20,
            barComponent: BarComponent.Median,
            quoteComponent: QuoteComponent.Weighted,
            tradeComponent: TradeComponent.Volume,
        });
        expect(customMnemonic).toBe('jnj(12.5, 20, hl/2, (bbs+aas)/(bs+as), v)');

        const indicator = JackAndJill.default();
        const meta = indicator.metadata();
        expect(meta.identifier).toBe(IndicatorIdentifier.JackAndJill);
        expect(meta.mnemonic).toBe('jnj(20, 81)');
        expect(meta.description).toBe('Jack and Jill jnj(20, 81)');
        expect(meta.outputs.length).toBe(4);
        expect(meta.outputs[0].kind).toBe(JackAndJillOutput.Jack);
        expect(meta.outputs[0].shape).toBe(Shape.Scalar);
        expect(meta.outputs[1].kind).toBe(JackAndJillOutput.Jill);
        expect(meta.outputs[1].shape).toBe(Shape.Scalar);
        expect(meta.outputs[1].description).toBe('Jack and Jill contra-adaptive smoother jnj-jill(20, 81)');
        expect(meta.outputs[2].kind).toBe(JackAndJillOutput.Osc);
        expect(meta.outputs[2].shape).toBe(Shape.Scalar);
        expect(meta.outputs[2].description).toBe('Jack and Jill oscillator jnj-osc(20, 81)');
        expect(meta.outputs[3].kind).toBe(JackAndJillOutput.Band);
        expect(meta.outputs[3].shape).toBe(Shape.Band);
        expect(meta.outputs[3].description).toBe('Jack and Jill band jnj-band(20, 81)');

        const desc = descriptorOf(IndicatorIdentifier.JackAndJill);
        expect(desc).toBeDefined();
        expect(desc!.family).toBe('John Ehlers');
        expect(desc!.adaptivity).toBe(Adaptivity.Adaptive);
        expect(desc!.inputRequirement).toBe(InputRequirement.ScalarInput);
        expect(desc!.volumeUsage).toBe(VolumeUsage.NoVolume);
        expect(desc!.outputs[0].role).toBe(Role.Smoother);
        expect(desc!.outputs[0].pane).toBe(Pane.Price);
        expect(desc!.outputs[1].role).toBe(Role.Smoother);
        expect(desc!.outputs[1].pane).toBe(Pane.Price);
        expect(desc!.outputs[2].role).toBe(Role.Oscillator);
        expect(desc!.outputs[2].pane).toBe(Pane.Own);
        expect(desc!.outputs[3].role).toBe(Role.Envelope);
        expect(desc!.outputs[3].pane).toBe(Pane.Price);
    });

    it('updates entities, sorts band bounds in both trend directions, and guards state', () => {
        const params: JackAndJillParams = { period0: 7.5, rmsLength: 15 };
        const barInd = new JackAndJill(params);
        const scalarInd = new JackAndJill(params);
        const quoteInd = new JackAndJill(params);
        const tradeInd = new JackAndJill(params);

        let sawJackAboveJill = false;
        let sawJackBelowJill = false;

        for (let barIndex = 0; barIndex < 60; barIndex += 1) {
            const timestamp = new Date(Date.UTC(2026, 0, 1 + barIndex));
            const closePrice = data.testInput[barIndex];

            const barSample = new Bar();
            barSample.time = timestamp;
            barSample.open = data.testOpen[barIndex];
            barSample.high = data.testHigh[barIndex];
            barSample.low = data.testLow[barIndex];
            barSample.close = closePrice;
            barSample.volume = 1000;

            const scalarSample = new Scalar();
            scalarSample.time = timestamp;
            scalarSample.value = closePrice;

            const quoteSample = new Quote();
            quoteSample.time = timestamp;
            quoteSample.bidPrice = closePrice - 0.5;
            quoteSample.askPrice = closePrice + 0.5;
            quoteSample.bidSize = 10;
            quoteSample.askSize = 10;

            const tradeSample = new Trade();
            tradeSample.time = timestamp;
            tradeSample.price = closePrice;
            tradeSample.volume = 50;

            const barOut = barInd.updateBar(barSample);
            const scalarOut = scalarInd.updateScalar(scalarSample);
            const quoteOut = quoteInd.updateQuote(quoteSample);
            const tradeOut = tradeInd.updateTrade(tradeSample);

            const bandItem = barOut[3] as Band;
            if (barIndex < 15) {
                expect(Number.isNaN(bandItem.lower)).toBeTrue();
                expect(Number.isNaN(bandItem.upper)).toBeTrue();
            } else {
                const expectedJack = data.expectedP7_5_R15_JACK[barIndex];
                const expectedJill = data.expectedP7_5_R15_JILL[barIndex];
                if (expectedJack > expectedJill) sawJackAboveJill = true;
                if (expectedJack < expectedJill) sawJackBelowJill = true;
                expect(bandItem.lower).toBeLessThanOrEqual(bandItem.upper);
                expectCloseOrNaN(bandItem.lower, Math.min(expectedJack, expectedJill));
                expectCloseOrNaN(bandItem.upper, Math.max(expectedJack, expectedJill));
            }

            for (let channel = 0; channel < 3; channel += 1) {
                expectCloseOrNaN((scalarOut[channel] as Scalar).value, (barOut[channel] as Scalar).value, 1e-14);
                expectCloseOrNaN((quoteOut[channel] as Scalar).value, (barOut[channel] as Scalar).value, 1e-14);
                expectCloseOrNaN((tradeOut[channel] as Scalar).value, (barOut[channel] as Scalar).value, 1e-14);
            }
        }
        expect(sawJackAboveJill).toBeTrue();
        expect(sawJackBelowJill).toBeTrue();

        const snapshot = barInd.state;
        const nanResult = barInd.update(Number.NaN);
        expect(Number.isNaN(nanResult.jack)).toBeTrue();
        expect(barInd.state).toEqual(snapshot);

        expect(() => barInd.update(Number.POSITIVE_INFINITY)).toThrow();
        expect(barInd.state).toEqual(snapshot);

        const overflowInd = new JackAndJill({ period0: 20, rmsLength: 1 });
        overflowInd.update(1e200);
        const overflowSnap = overflowInd.state;
        expect(() => overflowInd.update(-1e200)).toThrow();
        expect(overflowInd.state).toEqual(overflowSnap);

        barInd.reset();
        expect(barInd.isPrimed()).toBeFalse();
        expect(barInd.samplesSeen).toBe(0);
    });

    it('validates parameters and constructs through factory', () => {
        expect(createIndicator(IndicatorIdentifier.JackAndJill, {}).metadata().mnemonic).toBe('jnj(20, 81)');
        expect(
            createIndicator(IndicatorIdentifier.JackAndJill, {
                period0: 12.5,
                rmsLength: 20,
                barComponent: BarComponent.Median,
            }).metadata().mnemonic,
        ).toBe('jnj(12.5, 20, hl/2)');

        for (const bad of [
            { unknown: 1 },
            { period0: null },
            { period0: 1.9 },
            { rmsLength: 0 },
            { rmsLength: 1.5 },
            { rms_length: 81 },
        ]) {
            expect(() => createIndicator(IndicatorIdentifier.JackAndJill, bad as any)).toThrow();
        }
    });
});
