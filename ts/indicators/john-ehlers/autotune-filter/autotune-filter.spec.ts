import {} from 'jasmine';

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
import { Shape } from '../../core/outputs/shape/shape';
import { Pane } from '../../core/pane';
import { Role } from '../../core/role';
import { VolumeUsage } from '../../core/volume-usage';
import { createIndicator } from '../../factory/factory';
import {
    AutoTuneFilter,
    AutoTuneFilterOutput,
    AutoTuneFilterParams,
    autoTuneFilterDominantCycleMnemonic,
    autoTuneFilterFiltMnemonic,
    autoTuneFilterMinCorrMnemonic,
    autoTuneFilterMnemonic,
    autoTuneFilterRocMnemonic,
    defaultParams,
} from './autotune-filter';
import * as testdata from './testdata';

const FIXTURE_TOLERANCE = 1e-13;

interface ReferenceCase {
    readonly name: string;
    readonly params: AutoTuneFilterParams;
    readonly expectedBP: readonly number[];
    readonly expectedROC: readonly number[];
    readonly expectedDC: readonly number[];
    readonly expectedMinCorr: readonly number[];
    readonly expectedFilt: readonly number[];
}

const REFERENCE_CASES: readonly ReferenceCase[] = [
    {
        name: 'W10_B0_20',
        params: { window: 10, bandwidth: 0.20 },
        expectedBP: testdata.expectedW10_B0_20_BP,
        expectedROC: testdata.expectedW10_B0_20_ROC,
        expectedDC: testdata.expectedW10_B0_20_DC,
        expectedMinCorr: testdata.expectedW10_B0_20_MINCORR,
        expectedFilt: testdata.expectedW10_B0_20_FILT,
    },
    {
        name: 'W10_B0_22',
        params: { window: 10, bandwidth: 0.22 },
        expectedBP: testdata.expectedW10_B0_22_BP,
        expectedROC: testdata.expectedW10_B0_22_ROC,
        expectedDC: testdata.expectedW10_B0_22_DC,
        expectedMinCorr: testdata.expectedW10_B0_22_MINCORR,
        expectedFilt: testdata.expectedW10_B0_22_FILT,
    },
    {
        name: 'W10_B0_25',
        params: { window: 10, bandwidth: 0.25 },
        expectedBP: testdata.expectedW10_B0_25_BP,
        expectedROC: testdata.expectedW10_B0_25_ROC,
        expectedDC: testdata.expectedW10_B0_25_DC,
        expectedMinCorr: testdata.expectedW10_B0_25_MINCORR,
        expectedFilt: testdata.expectedW10_B0_25_FILT,
    },
    {
        name: 'W19_B0_20',
        params: { window: 19, bandwidth: 0.20 },
        expectedBP: testdata.expectedW19_B0_20_BP,
        expectedROC: testdata.expectedW19_B0_20_ROC,
        expectedDC: testdata.expectedW19_B0_20_DC,
        expectedMinCorr: testdata.expectedW19_B0_20_MINCORR,
        expectedFilt: testdata.expectedW19_B0_20_FILT,
    },
    {
        name: 'W19_B0_22',
        params: { window: 19, bandwidth: 0.22 },
        expectedBP: testdata.expectedW19_B0_22_BP,
        expectedROC: testdata.expectedW19_B0_22_ROC,
        expectedDC: testdata.expectedW19_B0_22_DC,
        expectedMinCorr: testdata.expectedW19_B0_22_MINCORR,
        expectedFilt: testdata.expectedW19_B0_22_FILT,
    },
    {
        name: 'W19_B0_25',
        params: { window: 19, bandwidth: 0.25 },
        expectedBP: testdata.expectedW19_B0_25_BP,
        expectedROC: testdata.expectedW19_B0_25_ROC,
        expectedDC: testdata.expectedW19_B0_25_DC,
        expectedMinCorr: testdata.expectedW19_B0_25_MINCORR,
        expectedFilt: testdata.expectedW19_B0_25_FILT,
    },
    {
        name: 'W20_B0_20',
        params: { window: 20, bandwidth: 0.20 },
        expectedBP: testdata.expectedW20_B0_20_BP,
        expectedROC: testdata.expectedW20_B0_20_ROC,
        expectedDC: testdata.expectedW20_B0_20_DC,
        expectedMinCorr: testdata.expectedW20_B0_20_MINCORR,
        expectedFilt: testdata.expectedW20_B0_20_FILT,
    },
    {
        name: 'W20_B0_22',
        params: { window: 20, bandwidth: 0.22 },
        expectedBP: testdata.expectedW20_B0_22_BP,
        expectedROC: testdata.expectedW20_B0_22_ROC,
        expectedDC: testdata.expectedW20_B0_22_DC,
        expectedMinCorr: testdata.expectedW20_B0_22_MINCORR,
        expectedFilt: testdata.expectedW20_B0_22_FILT,
    },
    {
        name: 'W20_B0_25',
        params: { window: 20, bandwidth: 0.25 },
        expectedBP: testdata.expectedW20_B0_25_BP,
        expectedROC: testdata.expectedW20_B0_25_ROC,
        expectedDC: testdata.expectedW20_B0_25_DC,
        expectedMinCorr: testdata.expectedW20_B0_25_MINCORR,
        expectedFilt: testdata.expectedW20_B0_25_FILT,
    },
    {
        name: 'W26_B0_20',
        params: { window: 26, bandwidth: 0.20 },
        expectedBP: testdata.expectedW26_B0_20_BP,
        expectedROC: testdata.expectedW26_B0_20_ROC,
        expectedDC: testdata.expectedW26_B0_20_DC,
        expectedMinCorr: testdata.expectedW26_B0_20_MINCORR,
        expectedFilt: testdata.expectedW26_B0_20_FILT,
    },
    {
        name: 'W26_B0_22',
        params: { window: 26, bandwidth: 0.22 },
        expectedBP: testdata.expectedW26_B0_22_BP,
        expectedROC: testdata.expectedW26_B0_22_ROC,
        expectedDC: testdata.expectedW26_B0_22_DC,
        expectedMinCorr: testdata.expectedW26_B0_22_MINCORR,
        expectedFilt: testdata.expectedW26_B0_22_FILT,
    },
    {
        name: 'W26_B0_25',
        params: { window: 26, bandwidth: 0.25 },
        expectedBP: testdata.expectedW26_B0_25_BP,
        expectedROC: testdata.expectedW26_B0_25_ROC,
        expectedDC: testdata.expectedW26_B0_25_DC,
        expectedMinCorr: testdata.expectedW26_B0_25_MINCORR,
        expectedFilt: testdata.expectedW26_B0_25_FILT,
    },
];

function assertCloseOrNaN(actual: number, expected: number, label: string): void {
    if (Number.isNaN(expected)) {
        expect(Number.isNaN(actual)).withContext(label).toBeTrue();
        return;
    }
    expect(Number.isNaN(actual)).withContext(label).toBeFalse();
    const allowed = Math.max(FIXTURE_TOLERANCE, FIXTURE_TOLERANCE * Math.abs(expected));
    expect(Math.abs(actual - expected)).withContext(label).toBeLessThanOrEqual(allowed);
}

describe('AutoTuneFilter', () => {
    for (const refCase of REFERENCE_CASES) {
        it(`matches reference series for ${refCase.name}`, () => {
            const indicator = new AutoTuneFilter(refCase.params);
            const window = refCase.params.window!;
            expect(indicator.warmupBars).toBe(2 * window - 1);

            for (let index = 0; index < testdata.testInput.length; index += 1) {
                const computed = indicator.update(testdata.testInput[index]);
                expect(indicator.isPrimed()).toBe(index >= 2 * window - 1);
                assertCloseOrNaN(computed.bandpass, refCase.expectedBP[index], `bar ${index} bp`);
                assertCloseOrNaN(computed.roc, refCase.expectedROC[index], `bar ${index} roc`);
                assertCloseOrNaN(computed.dominantCycle, refCase.expectedDC[index], `bar ${index} dc`);
                assertCloseOrNaN(computed.minCorr, refCase.expectedMinCorr[index], `bar ${index} minCorr`);
                assertCloseOrNaN(computed.filt, refCase.expectedFilt[index], `bar ${index} filt`);
            }
        });
    }

    it('handles window=2 priming, NaN/Inf guards, and reset', () => {
        const indicator = new AutoTuneFilter({ window: 2, bandwidth: 0.25 });
        expect(indicator.warmupBars).toBe(4);
        for (let index = 0; index < 4; index += 1) {
            const computed = indicator.update(testdata.testInput[index]);
            expect(indicator.isPrimed()).toBeFalse();
            expect(Number.isNaN(computed.filt)).toBeTrue();
        }
        const fifth = indicator.update(testdata.testInput[4]);
        expect(indicator.isPrimed()).toBeTrue();
        expect(Number.isNaN(fifth.filt)).toBeFalse();
        expect(Number.isNaN(fifth.bandpass)).toBeFalse();

        const snapshot = indicator.state;
        const nanResult = indicator.update(Number.NaN);
        expect(Number.isNaN(nanResult.bandpass)).toBeTrue();
        expect(indicator.state).toEqual(snapshot);

        expect(() => indicator.update(Number.POSITIVE_INFINITY)).toThrow();
        expect(indicator.state).toEqual(snapshot);

        indicator.reset();
        expect(indicator.isPrimed()).toBeFalse();
        expect(indicator.samplesSeen).toBe(0);
    });

    it('validates parameters, mnemonics, metadata, entities, and factory', () => {
        expect(autoTuneFilterMnemonic()).toBe('autf(20, 0.25)');
        expect(autoTuneFilterRocMnemonic()).toBe('autf-roc(20, 0.25)');
        expect(autoTuneFilterDominantCycleMnemonic()).toBe('autf-dc(20, 0.25)');
        expect(autoTuneFilterMinCorrMnemonic()).toBe('autf-mincorr(20, 0.25)');
        expect(autoTuneFilterFiltMnemonic()).toBe('autf-filt(20, 0.25)');
        expect(
            autoTuneFilterMnemonic({ window: 19, bandwidth: 0.2, barComponent: BarComponent.Median }),
        ).toBe('autf(19, 0.2, hl/2)');
        expect(
            autoTuneFilterMnemonic({ window: 19, bandwidth: 0.2, quoteComponent: QuoteComponent.Bid }),
        ).toBe('autf(19, 0.2, b)');
        expect(
            autoTuneFilterMnemonic({ window: 19, bandwidth: 0.2, tradeComponent: TradeComponent.Volume }),
        ).toBe('autf(19, 0.2, v)');
        expect(
            autoTuneFilterMnemonic({
                window: 19,
                bandwidth: 0.2,
                barComponent: BarComponent.Typical,
                quoteComponent: QuoteComponent.Ask,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('autf(19, 0.2, hlc/3, a, v)');

        const indicator = AutoTuneFilter.fromParams(defaultParams());
        const meta = indicator.metadata();
        expect(meta.identifier).toBe(IndicatorIdentifier.AutoTuneFilter);
        expect(meta.mnemonic).toBe('autf(20, 0.25)');
        expect(meta.outputs.length).toBe(5);
        expect(meta.outputs[AutoTuneFilterOutput.Bandpass].shape).toBe(Shape.Scalar);
        expect(meta.outputs[AutoTuneFilterOutput.Filt].mnemonic).toBe('autf-filt(20, 0.25)');

        const desc = descriptorOf(IndicatorIdentifier.AutoTuneFilter);
        expect(desc).toBeDefined();
        expect(desc!.family).toBe('John Ehlers');
        expect(desc!.adaptivity).toBe(Adaptivity.Adaptive);
        expect(desc!.inputRequirement).toBe(InputRequirement.ScalarInput);
        expect(desc!.volumeUsage).toBe(VolumeUsage.NoVolume);
        expect(desc!.outputs.map((item) => item.role)).toEqual([
            Role.Oscillator,
            Role.Signal,
            Role.CyclePeriod,
            Role.Correlation,
            Role.Oscillator,
        ]);
        expect(desc!.outputs.map((item) => item.pane)).toEqual([
            Pane.Own,
            Pane.Own,
            Pane.Own,
            Pane.Own,
            Pane.Own,
        ]);

        const entityIndicator = new AutoTuneFilter({ window: 10, bandwidth: 0.25 });
        const time = new Date('2026-05-01T00:00:00Z');
        for (let index = 0; index < 19; index += 1) {
            const bar = new Bar();
            bar.time = time;
            bar.open = testdata.testInput[index];
            bar.high = testdata.testInput[index] + 1;
            bar.low = testdata.testInput[index] - 1;
            bar.close = testdata.testInput[index];
            bar.volume = 100;
            entityIndicator.updateBar(bar);
        }
        const scalarSample = new Scalar();
        scalarSample.time = time;
        scalarSample.value = testdata.testInput[19];
        const scalarOut = entityIndicator.updateScalar(scalarSample) as Scalar[];
        assertCloseOrNaN(scalarOut[0].value, testdata.expectedW10_B0_25_BP[19], 'scalar[19]');

        const quoteSample = new Quote();
        quoteSample.time = time;
        quoteSample.bidPrice = testdata.testInput[20] - 0.5;
        quoteSample.askPrice = testdata.testInput[20] + 0.5;
        quoteSample.bidSize = 1;
        quoteSample.askSize = 1;
        const quoteOut = entityIndicator.updateQuote(quoteSample) as Scalar[];
        assertCloseOrNaN(quoteOut[0].value, testdata.expectedW10_B0_25_BP[20], 'quote[20]');

        const tradeSample = new Trade();
        tradeSample.time = time;
        tradeSample.price = testdata.testInput[21];
        tradeSample.volume = 10;
        const tradeOut = entityIndicator.updateTrade(tradeSample) as Scalar[];
        assertCloseOrNaN(tradeOut[0].value, testdata.expectedW10_B0_25_BP[21], 'trade[21]');

        const createdDefault = createIndicator(IndicatorIdentifier.AutoTuneFilter, {});
        expect(createdDefault.metadata().mnemonic).toBe('autf(20, 0.25)');
        const createdCustom = createIndicator(IndicatorIdentifier.AutoTuneFilter, {
            window: 19,
            bandwidth: 0.2,
            barComponent: BarComponent.Median,
        });
        expect(createdCustom.metadata().mnemonic).toBe('autf(19, 0.2, hl/2)');

        for (const badParams of [
            { unknown: 1 },
            { window: null },
            { window: 1 },
            { window: 20.5 },
            { bandwidth: 0 },
            { bandwidth: 0.5 },
        ]) {
            expect(() =>
                createIndicator(IndicatorIdentifier.AutoTuneFilter, badParams as Record<string, unknown>),
            ).toThrow();
        }
    });
});
