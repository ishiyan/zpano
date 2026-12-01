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
    LaguerreFilter,
    LaguerreFilterOutput,
    LaguerreFilterParams,
    defaultParams,
    formatNumber,
    laguerreFilterMnemonic,
    laguerreFilterUltimateSmootherMnemonic,
} from './laguerre-filter';
import * as testdata from './testdata';

const FIXTURE_TOLERANCE = 5e-13;
const EXACT_TOLERANCE = 1e-14;

interface ReferenceCase {
    readonly name: string;
    readonly params: LaguerreFilterParams;
    readonly expectedLaguerre: readonly number[];
    readonly expectedUltimateSmoother: readonly number[];
}

const REFERENCE_CASES: readonly ReferenceCase[] = [
    { name: 'L40_G0_8', params: { length: 40, gamma: 0.8 }, expectedLaguerre: testdata.expectedL40_G0_8_LAGUERRE, expectedUltimateSmoother: testdata.expectedL40_G0_8_ULTIMATE_SMOOTHER },
    { name: 'L30_G0_5', params: { length: 30, gamma: 0.5 }, expectedLaguerre: testdata.expectedL30_G0_5_LAGUERRE, expectedUltimateSmoother: testdata.expectedL30_G0_5_ULTIMATE_SMOOTHER },
    { name: 'L30_G0_8', params: { length: 30, gamma: 0.8 }, expectedLaguerre: testdata.expectedL30_G0_8_LAGUERRE, expectedUltimateSmoother: testdata.expectedL30_G0_8_ULTIMATE_SMOOTHER },
    { name: 'L60_G0_2', params: { length: 60, gamma: 0.2 }, expectedLaguerre: testdata.expectedL60_G0_2_LAGUERRE, expectedUltimateSmoother: testdata.expectedL60_G0_2_ULTIMATE_SMOOTHER },
    { name: 'L20_G0_8', params: { length: 20, gamma: 0.8 }, expectedLaguerre: testdata.expectedL20_G0_8_LAGUERRE, expectedUltimateSmoother: testdata.expectedL20_G0_8_ULTIMATE_SMOOTHER },
    { name: 'L1_G0', params: { length: 1, gamma: 0 }, expectedLaguerre: testdata.expectedL1_G0_LAGUERRE, expectedUltimateSmoother: testdata.expectedL1_G0_ULTIMATE_SMOOTHER },
    { name: 'L2_G0_2', params: { length: 2, gamma: 0.2 }, expectedLaguerre: testdata.expectedL2_G0_2_LAGUERRE, expectedUltimateSmoother: testdata.expectedL2_G0_2_ULTIMATE_SMOOTHER },
    { name: 'L5_G0_5', params: { length: 5, gamma: 0.5 }, expectedLaguerre: testdata.expectedL5_G0_5_LAGUERRE, expectedUltimateSmoother: testdata.expectedL5_G0_5_ULTIMATE_SMOOTHER },
    { name: 'L10_G0_8', params: { length: 10, gamma: 0.8 }, expectedLaguerre: testdata.expectedL10_G0_8_LAGUERRE, expectedUltimateSmoother: testdata.expectedL10_G0_8_ULTIMATE_SMOOTHER },
    { name: 'L20_G0', params: { length: 20, gamma: 0 }, expectedLaguerre: testdata.expectedL20_G0_LAGUERRE, expectedUltimateSmoother: testdata.expectedL20_G0_ULTIMATE_SMOOTHER },
    { name: 'L20_G0_2', params: { length: 20, gamma: 0.2 }, expectedLaguerre: testdata.expectedL20_G0_2_LAGUERRE, expectedUltimateSmoother: testdata.expectedL20_G0_2_ULTIMATE_SMOOTHER },
    { name: 'L20_G0_5', params: { length: 20, gamma: 0.5 }, expectedLaguerre: testdata.expectedL20_G0_5_LAGUERRE, expectedUltimateSmoother: testdata.expectedL20_G0_5_ULTIMATE_SMOOTHER },
    { name: 'L20_G0_95', params: { length: 20, gamma: 0.95 }, expectedLaguerre: testdata.expectedL20_G0_95_LAGUERRE, expectedUltimateSmoother: testdata.expectedL20_G0_95_ULTIMATE_SMOOTHER },
    { name: 'L20_G0_99', params: { length: 20, gamma: 0.99 }, expectedLaguerre: testdata.expectedL20_G0_99_LAGUERRE, expectedUltimateSmoother: testdata.expectedL20_G0_99_ULTIMATE_SMOOTHER },
    { name: 'L20_5_G0_8', params: { length: 20.5, gamma: 0.8 }, expectedLaguerre: testdata.expectedL20_5_G0_8_LAGUERRE, expectedUltimateSmoother: testdata.expectedL20_5_G0_8_ULTIMATE_SMOOTHER },
    { name: 'L252_G0_8', params: { length: 252, gamma: 0.8 }, expectedLaguerre: testdata.expectedL252_G0_8_LAGUERRE, expectedUltimateSmoother: testdata.expectedL252_G0_8_ULTIMATE_SMOOTHER },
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
    const scale = Math.max(1.0, Math.abs(expected));
    expect(Math.abs(actual - expected))
        .withContext(`${context}: expected ${expected}, got ${actual}`)
        .toBeLessThanOrEqual(tolerance * scale);
}

describe('LaguerreFilter', () => {
    it('matches all 16 reference fixtures', () => {
        expect(testdata.testInput.length).toBe(252);
        for (const refCase of REFERENCE_CASES) {
            const indicator = new LaguerreFilter(refCase.params);
            expect(indicator.warmupBars).toBe(0);
            expect(indicator.isPrimed()).toBeFalse();
            for (let barIndex = 0; barIndex < testdata.testInput.length; barIndex++) {
                const computed = indicator.update(testdata.testInput[barIndex]);
                expect(indicator.isPrimed()).toBeTrue();
                expectCloseOrNaN(
                    computed.laguerre,
                    refCase.expectedLaguerre[barIndex],
                    FIXTURE_TOLERANCE,
                    `${refCase.name} laguerre[${barIndex}]`,
                );
                expectCloseOrNaN(
                    computed.ultimateSmoother,
                    refCase.expectedUltimateSmoother[barIndex],
                    FIXTURE_TOLERANCE,
                    `${refCase.name} ultimateSmoother[${barIndex}]`,
                );
                expectCloseOrNaN(
                    indicator.value,
                    refCase.expectedLaguerre[barIndex],
                    FIXTURE_TOLERANCE,
                    `${refCase.name} getter value[${barIndex}]`,
                );
                expectCloseOrNaN(
                    indicator.laguerre,
                    refCase.expectedLaguerre[barIndex],
                    FIXTURE_TOLERANCE,
                    `${refCase.name} getter laguerre[${barIndex}]`,
                );
                expectCloseOrNaN(
                    indicator.ultimateSmoother,
                    refCase.expectedUltimateSmoother[barIndex],
                    FIXTURE_TOLERANCE,
                    `${refCase.name} getter ultimateSmoother[${barIndex}]`,
                );
            }
        }
    });

    it('formats mnemonics, metadata, and descriptor accurately', () => {
        expect(formatNumber(-0)).toBe('0');
        expect(laguerreFilterMnemonic()).toBe('lgfil(40, 0.8)');
        expect(laguerreFilterUltimateSmootherMnemonic()).toBe('lgfil-ulsm(40, 0.8)');
        expect(laguerreFilterMnemonic(defaultParams())).toBe('lgfil(40, 0.8)');
        expect(
            laguerreFilterMnemonic({
                barComponent: DefaultBarComponent,
                quoteComponent: DefaultQuoteComponent,
                tradeComponent: DefaultTradeComponent,
            }),
        ).toBe('lgfil(40, 0.8)');
        expect(laguerreFilterMnemonic({ length: 20.5, gamma: 0 })).toBe('lgfil(20.5, 0)');
        expect(laguerreFilterUltimateSmootherMnemonic({ length: 20.5, gamma: 0 })).toBe('lgfil-ulsm(20.5, 0)');
        expect(laguerreFilterMnemonic({ length: 30, gamma: 0.5, barComponent: BarComponent.Median })).toBe('lgfil(30, 0.5, hl/2)');
        expect(laguerreFilterMnemonic({ length: 30, gamma: 0.5, quoteComponent: QuoteComponent.Bid })).toBe('lgfil(30, 0.5, b)');
        expect(laguerreFilterMnemonic({ length: 30, gamma: 0.5, tradeComponent: TradeComponent.Volume })).toBe('lgfil(30, 0.5, v)');
        expect(
            laguerreFilterMnemonic({
                length: 30,
                gamma: 0.5,
                barComponent: BarComponent.Typical,
                quoteComponent: QuoteComponent.Ask,
            }),
        ).toBe('lgfil(30, 0.5, hlc/3, a)');
        expect(
            laguerreFilterMnemonic({
                length: 30,
                gamma: 0.5,
                barComponent: BarComponent.Open,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('lgfil(30, 0.5, o, v)');
        expect(
            laguerreFilterMnemonic({
                length: 30,
                gamma: 0.5,
                quoteComponent: QuoteComponent.SpreadBp,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('lgfil(30, 0.5, spread bp, v)');
        expect(
            laguerreFilterUltimateSmootherMnemonic({
                length: 20.5,
                gamma: 0.8,
                barComponent: BarComponent.Weighted,
                quoteComponent: QuoteComponent.WeightedMid,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('lgfil-ulsm(20.5, 0.8, hlcc/4, (bas+abs)/(bs+as), v)');

        const indicator = LaguerreFilter.default();
        const meta = indicator.metadata();
        expect(meta.identifier).toBe(IndicatorIdentifier.LaguerreFilter);
        expect(meta.mnemonic).toBe('lgfil(40, 0.8)');
        expect(meta.description).toBe('Laguerre filter lgfil(40, 0.8)');
        expect(meta.outputs.length).toBe(2);
        expect(meta.outputs[0].kind).toBe(LaguerreFilterOutput.Value);
        expect(meta.outputs[0].shape).toBe(Shape.Scalar);
        expect(meta.outputs[0].mnemonic).toBe('lgfil(40, 0.8)');
        expect(meta.outputs[1].kind).toBe(LaguerreFilterOutput.UltimateSmoother);
        expect(meta.outputs[1].shape).toBe(Shape.Scalar);
        expect(meta.outputs[1].mnemonic).toBe('lgfil-ulsm(40, 0.8)');

        const descriptor = descriptorOf(IndicatorIdentifier.LaguerreFilter);
        expect(descriptor).toBeDefined();
        expect(descriptor!.family).toBe('John Ehlers');
        expect(descriptor!.adaptivity).toBe(Adaptivity.Static);
        expect(descriptor!.inputRequirement).toBe(InputRequirement.ScalarInput);
        expect(descriptor!.volumeUsage).toBe(VolumeUsage.NoVolume);
        expect(descriptor!.outputs.length).toBe(2);
        expect(descriptor!.outputs[0].role).toBe(Role.Smoother);
        expect(descriptor!.outputs[0].pane).toBe(Pane.Price);
        expect(descriptor!.outputs[1].role).toBe(Role.Smoother);
        expect(descriptor!.outputs[1].pane).toBe(Pane.Price);
    });

    it('handles validation, zero-gamma identity, NaN/Inf, reset, entity updates, and factory', () => {
        for (const badLength of [0, 0.5, -1, Number.NaN, Number.POSITIVE_INFINITY, true, '40']) {
            expect(() => new LaguerreFilter({ length: badLength as unknown as number })).toThrow();
        }
        for (const badGamma of [-0.1, 1.0, 1.1, Number.NaN, Number.POSITIVE_INFINITY, false, '0.8']) {
            expect(() => new LaguerreFilter({ gamma: badGamma as unknown as number })).toThrow();
        }
        expect(() => new LaguerreFilter({ unknownKey: 1 } as unknown as LaguerreFilterParams)).toThrow();
        expect(() => new LaguerreFilter({ length: null as unknown as number })).toThrow();
        expect(() => new LaguerreFilter({ gamma: null as unknown as number })).toThrow();

        const zeroGamma = new LaguerreFilter({ length: 20, gamma: 0 });
        let smootherHistory = [0, 0, 0, 0];
        for (let barIndex = 0; barIndex < 20; barIndex++) {
            const sample = testdata.testInput[barIndex];
            const computed = zeroGamma.update(sample);
            if (barIndex === 0) {
                expectCloseOrNaN(computed.ultimateSmoother, sample, EXACT_TOLERANCE, 'first L0');
                expectCloseOrNaN(computed.laguerre, sample / 16, EXACT_TOLERANCE, 'first F0');
            }
            const expectedTap =
                (computed.ultimateSmoother +
                    4 * smootherHistory[0] +
                    6 * smootherHistory[1] +
                    4 * smootherHistory[2] +
                    smootherHistory[3]) /
                16;
            expectCloseOrNaN(computed.laguerre, expectedTap, EXACT_TOLERANCE, 'zero-gamma tap');
            smootherHistory = [computed.ultimateSmoother, smootherHistory[0], smootherHistory[1], smootherHistory[2]];
        }

        const reference = new LaguerreFilter({ length: 20.5, gamma: 0.8 });
        const candidate = new LaguerreFilter({ length: 20.5, gamma: 0.8 });
        for (const sample of testdata.testInput.slice(0, 100)) {
            reference.update(sample);
            candidate.update(sample);
        }

        const stateBefore = candidate.state;
        const missing = candidate.update(Number.NaN);
        expect(Number.isNaN(missing.laguerre)).toBeTrue();
        expect(Number.isNaN(missing.ultimateSmoother)).toBeTrue();
        expect(candidate.state).toEqual(stateBefore);

        for (const invalidSample of [Number.POSITIVE_INFINITY, Number.NEGATIVE_INFINITY, true, 'bad']) {
            expect(() => candidate.update(invalidSample as unknown as number)).toThrow();
        }
        expect(candidate.state).toEqual(stateBefore);

        for (const sample of testdata.testInput.slice(100)) {
            const want = reference.update(sample);
            const got = candidate.update(sample);
            expectCloseOrNaN(got.laguerre, want.laguerre, EXACT_TOLERANCE, 'post-NaN laguerre');
            expectCloseOrNaN(got.ultimateSmoother, want.ultimateSmoother, EXACT_TOLERANCE, 'post-NaN ulsm');
        }

        candidate.reset();
        expect(candidate.isPrimed()).toBeFalse();
        expect(candidate.samplesSeen).toBe(0);
        expect(candidate.stages).toEqual([0, 0, 0, 0, 0]);
        expect(Number.isNaN(candidate.value)).toBeTrue();
        expect(Number.isNaN(candidate.ultimateSmoother)).toBeTrue();

        for (let barIndex = 0; barIndex < testdata.testInput.length; barIndex++) {
            const replayed = candidate.update(testdata.testInput[barIndex]);
            expectCloseOrNaN(
                replayed.laguerre,
                testdata.expectedL20_5_G0_8_LAGUERRE[barIndex],
                FIXTURE_TOLERANCE,
                `replay[${barIndex}]`,
            );
        }

        const barIndicator = new LaguerreFilter({
            length: 10,
            gamma: 0.5,
            barComponent: BarComponent.Median,
        });
        const directIndicator = new LaguerreFilter({ length: 10, gamma: 0.5 });
        for (let barIndex = 0; barIndex < 15; barIndex++) {
            const barSample = new Bar();
            barSample.time = new Date(Date.UTC(2025, 6, 1 + barIndex));
            barSample.open = testdata.testOpen[barIndex];
            barSample.high = testdata.testHigh[barIndex];
            barSample.low = testdata.testLow[barIndex];
            barSample.close = testdata.testInput[barIndex];
            barSample.volume = 1000;
            const barOut = barIndicator.updateBar(barSample);
            const directOut = directIndicator.update(barSample.median());
            expect(barOut.length).toBe(2);
            expectCloseOrNaN((barOut[0] as Scalar).value, directOut.laguerre, EXACT_TOLERANCE, 'bar laguerre');
            expectCloseOrNaN((barOut[1] as Scalar).value, directOut.ultimateSmoother, EXACT_TOLERANCE, 'bar ulsm');
        }

        const entityIndicator = LaguerreFilter.default();
        const scalarSample = new Scalar();
        scalarSample.time = new Date();
        scalarSample.value = 100;
        expect(entityIndicator.updateScalar(scalarSample).length).toBe(2);

        const quoteSample = new Quote();
        quoteSample.time = new Date();
        quoteSample.bidPrice = 99;
        quoteSample.askPrice = 101;
        quoteSample.bidSize = 10;
        quoteSample.askSize = 10;
        expect(entityIndicator.updateQuote(quoteSample).length).toBe(2);

        const tradeSample = new Trade();
        tradeSample.time = new Date();
        tradeSample.price = 102;
        tradeSample.volume = 5;
        expect(entityIndicator.updateTrade(tradeSample).length).toBe(2);

        const factoryDefault = createIndicator(IndicatorIdentifier.LaguerreFilter, {});
        expect(factoryDefault.metadata().mnemonic).toBe('lgfil(40, 0.8)');

        const factoryCustom = createIndicator(IndicatorIdentifier.LaguerreFilter, {
            length: 20.5,
            gamma: 0,
            barComponent: BarComponent.Median,
        });
        expect(factoryCustom.metadata().mnemonic).toBe('lgfil(20.5, 0, hl/2)');

        expect(() => createIndicator(IndicatorIdentifier.LaguerreFilter, { unknown: 1 })).toThrow();
    });
});
