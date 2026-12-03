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
    CorrelationAngle,
    CorrelationAngleOutput,
    CorrelationAngleParams,
    correlationAngleImagMnemonic,
    correlationAngleMnemonic,
    correlationAngleRealMnemonic,
    correlationAngleStateMnemonic,
    defaultParams,
    formatNumber,
} from './correlation-angle';
import * as testdata from './testdata';

const FIXTURE_TOLERANCE = 5e-13;

interface ReferenceCase {
    readonly name: string;
    readonly params: CorrelationAngleParams;
    readonly expectedAngle: readonly number[];
    readonly expectedState: readonly number[];
    readonly expectedReal: readonly number[];
    readonly expectedImag: readonly number[];
}

const REFERENCE_CASES: readonly ReferenceCase[] = [
    {
        name: 'P20_IP20',
        params: { period: 20, inputPeriod: 20.0 },
        expectedAngle: testdata.expectedP20_IP20_ANGLE,
        expectedState: testdata.expectedP20_IP20_STATE,
        expectedReal: testdata.expectedP20_IP20_REAL,
        expectedImag: testdata.expectedP20_IP20_IMAG,
    },
    {
        name: 'P14_IP0',
        params: { period: 14, inputPeriod: 0.0 },
        expectedAngle: testdata.expectedP14_IP0_ANGLE,
        expectedState: testdata.expectedP14_IP0_STATE,
        expectedReal: testdata.expectedP14_IP0_REAL,
        expectedImag: testdata.expectedP14_IP0_IMAG,
    },
    {
        name: 'P20_IP0',
        params: { period: 20, inputPeriod: 0.0 },
        expectedAngle: testdata.expectedP20_IP0_ANGLE,
        expectedState: testdata.expectedP20_IP0_STATE,
        expectedReal: testdata.expectedP20_IP0_REAL,
        expectedImag: testdata.expectedP20_IP0_IMAG,
    },
    {
        name: 'P10_IP0',
        params: { period: 10, inputPeriod: 0.0 },
        expectedAngle: testdata.expectedP10_IP0_ANGLE,
        expectedState: testdata.expectedP10_IP0_STATE,
        expectedReal: testdata.expectedP10_IP0_REAL,
        expectedImag: testdata.expectedP10_IP0_IMAG,
    },
    {
        name: 'P40_IP0',
        params: { period: 40, inputPeriod: 0.0 },
        expectedAngle: testdata.expectedP40_IP0_ANGLE,
        expectedState: testdata.expectedP40_IP0_STATE,
        expectedReal: testdata.expectedP40_IP0_REAL,
        expectedImag: testdata.expectedP40_IP0_IMAG,
    },
    {
        name: 'P60_IP0',
        params: { period: 60, inputPeriod: 0.0 },
        expectedAngle: testdata.expectedP60_IP0_ANGLE,
        expectedState: testdata.expectedP60_IP0_STATE,
        expectedReal: testdata.expectedP60_IP0_REAL,
        expectedImag: testdata.expectedP60_IP0_IMAG,
    },
    {
        name: 'P3_IP0',
        params: { period: 3, inputPeriod: 0.0 },
        expectedAngle: testdata.expectedP3_IP0_ANGLE,
        expectedState: testdata.expectedP3_IP0_STATE,
        expectedReal: testdata.expectedP3_IP0_REAL,
        expectedImag: testdata.expectedP3_IP0_IMAG,
    },
    {
        name: 'P4_IP0',
        params: { period: 4, inputPeriod: 0.0 },
        expectedAngle: testdata.expectedP4_IP0_ANGLE,
        expectedState: testdata.expectedP4_IP0_STATE,
        expectedReal: testdata.expectedP4_IP0_REAL,
        expectedImag: testdata.expectedP4_IP0_IMAG,
    },
    {
        name: 'P5_IP0',
        params: { period: 5, inputPeriod: 0.0 },
        expectedAngle: testdata.expectedP5_IP0_ANGLE,
        expectedState: testdata.expectedP5_IP0_STATE,
        expectedReal: testdata.expectedP5_IP0_REAL,
        expectedImag: testdata.expectedP5_IP0_IMAG,
    },
    {
        name: 'P252_IP0',
        params: { period: 252, inputPeriod: 0.0 },
        expectedAngle: testdata.expectedP252_IP0_ANGLE,
        expectedState: testdata.expectedP252_IP0_STATE,
        expectedReal: testdata.expectedP252_IP0_REAL,
        expectedImag: testdata.expectedP252_IP0_IMAG,
    },
    {
        name: 'P253_IP0',
        params: { period: 253, inputPeriod: 0.0 },
        expectedAngle: testdata.expectedP253_IP0_ANGLE,
        expectedState: testdata.expectedP253_IP0_STATE,
        expectedReal: testdata.expectedP253_IP0_REAL,
        expectedImag: testdata.expectedP253_IP0_IMAG,
    },
    {
        name: 'P20_IP21',
        params: { period: 20, inputPeriod: 21.0 },
        expectedAngle: testdata.expectedP20_IP21_ANGLE,
        expectedState: testdata.expectedP20_IP21_STATE,
        expectedReal: testdata.expectedP20_IP21_REAL,
        expectedImag: testdata.expectedP20_IP21_IMAG,
    },
    {
        name: 'P20_IP30',
        params: { period: 20, inputPeriod: 30.0 },
        expectedAngle: testdata.expectedP20_IP30_ANGLE,
        expectedState: testdata.expectedP20_IP30_STATE,
        expectedReal: testdata.expectedP20_IP30_REAL,
        expectedImag: testdata.expectedP20_IP30_IMAG,
    },
    {
        name: 'P20_IP15',
        params: { period: 20, inputPeriod: 15.0 },
        expectedAngle: testdata.expectedP20_IP15_ANGLE,
        expectedState: testdata.expectedP20_IP15_STATE,
        expectedReal: testdata.expectedP20_IP15_REAL,
        expectedImag: testdata.expectedP20_IP15_IMAG,
    },
    {
        name: 'P20_IP40',
        params: { period: 20, inputPeriod: 40.0 },
        expectedAngle: testdata.expectedP20_IP40_ANGLE,
        expectedState: testdata.expectedP20_IP40_STATE,
        expectedReal: testdata.expectedP20_IP40_REAL,
        expectedImag: testdata.expectedP20_IP40_IMAG,
    },
    {
        name: 'P20_IP20_5',
        params: { period: 20, inputPeriod: 20.5 },
        expectedAngle: testdata.expectedP20_IP20_5_ANGLE,
        expectedState: testdata.expectedP20_IP20_5_STATE,
        expectedReal: testdata.expectedP20_IP20_5_REAL,
        expectedImag: testdata.expectedP20_IP20_5_IMAG,
    },
];

function assertCloseOrNaN(
    actual: number,
    expected: number,
    barIndex: number,
    label: string,
): void {
    if (Number.isNaN(expected)) {
        expect(Number.isNaN(actual)).withContext(`${label} bar ${barIndex}`).toBeTrue();
        return;
    }
    expect(Number.isNaN(actual)).withContext(`${label} bar ${barIndex}`).toBeFalse();
    const allowed = Math.max(FIXTURE_TOLERANCE, FIXTURE_TOLERANCE * Math.abs(expected));
    expect(Math.abs(actual - expected))
        .withContext(`${label} bar ${barIndex}: expected ${expected}, got ${actual}`)
        .toBeLessThanOrEqual(allowed);
}

describe('CorrelationAngle', () => {
    it('matches all 16 reference cases across 252 bars', () => {
        expect(testdata.testInput.length).toBe(252);

        for (const testCase of REFERENCE_CASES) {
            const indicator = new CorrelationAngle(testCase.params);
            const period = testCase.params.period ?? 20;
            expect(indicator.warmupBars).toBe(period - 1);

            for (let barIndex = 0; barIndex < testdata.testInput.length; barIndex += 1) {
                const computed = indicator.update(testdata.testInput[barIndex]);
                expect(indicator.isPrimed()).toBe(barIndex >= period - 1);
                assertCloseOrNaN(
                    computed.angle,
                    testCase.expectedAngle[barIndex],
                    barIndex,
                    `${testCase.name}.angle`,
                );
                if (Number.isNaN(testCase.expectedState[barIndex])) {
                    expect(Number.isNaN(computed.state)).toBeTrue();
                } else {
                    expect(computed.state).toBe(testCase.expectedState[barIndex]);
                }
                assertCloseOrNaN(
                    computed.real,
                    testCase.expectedReal[barIndex],
                    barIndex,
                    `${testCase.name}.real`,
                );
                assertCloseOrNaN(
                    computed.imag,
                    testCase.expectedImag[barIndex],
                    barIndex,
                    `${testCase.name}.imag`,
                );
            }
        }
    });

    it('formats mnemonics, metadata, and descriptor accurately', () => {
        expect(formatNumber(-0)).toBe('0');
        expect(correlationAngleMnemonic(defaultParams())).toBe('cora(20, 20)');
        expect(correlationAngleStateMnemonic(defaultParams())).toBe('cora-state(20, 20)');
        expect(correlationAngleRealMnemonic(defaultParams())).toBe('cora-real(20, 20)');
        expect(correlationAngleImagMnemonic(defaultParams())).toBe('cora-imag(20, 20)');

        expect(
            correlationAngleMnemonic({
                period: 20,
                inputPeriod: 20.5,
                barComponent: BarComponent.Median,
            }),
        ).toBe('cora(20, 20.5, hl/2)');
        expect(
            correlationAngleMnemonic({
                period: 14,
                inputPeriod: 0,
                quoteComponent: QuoteComponent.Bid,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('cora(14, 0, b, v)');

        const indicator = CorrelationAngle.default();
        const meta = indicator.metadata();
        expect(meta.identifier).toBe(IndicatorIdentifier.CorrelationAngle);
        expect(meta.mnemonic).toBe('cora(20, 20)');
        expect(meta.description).toBe('Correlation angle cora(20, 20)');
        expect(meta.outputs.length).toBe(4);
        expect(meta.outputs[CorrelationAngleOutput.Angle]).toEqual({
            kind: CorrelationAngleOutput.Angle,
            shape: Shape.Scalar,
            mnemonic: 'cora(20, 20)',
            description: 'Correlation angle cora(20, 20)',
        });
        expect(meta.outputs[CorrelationAngleOutput.State]).toEqual({
            kind: CorrelationAngleOutput.State,
            shape: Shape.Scalar,
            mnemonic: 'cora-state(20, 20)',
            description: 'Correlation angle state cora-state(20, 20)',
        });
        expect(meta.outputs[CorrelationAngleOutput.Real]).toEqual({
            kind: CorrelationAngleOutput.Real,
            shape: Shape.Scalar,
            mnemonic: 'cora-real(20, 20)',
            description: 'Correlation angle real cora-real(20, 20)',
        });
        expect(meta.outputs[CorrelationAngleOutput.Imag]).toEqual({
            kind: CorrelationAngleOutput.Imag,
            shape: Shape.Scalar,
            mnemonic: 'cora-imag(20, 20)',
            description: 'Correlation angle imaginary cora-imag(20, 20)',
        });

        const descriptor = descriptorOf(IndicatorIdentifier.CorrelationAngle);
        expect(descriptor).toBeDefined();
        expect(descriptor?.family).toBe('John Ehlers');
        expect(descriptor?.adaptivity).toBe(Adaptivity.Static);
        expect(descriptor?.inputRequirement).toBe(InputRequirement.ScalarInput);
        expect(descriptor?.volumeUsage).toBe(VolumeUsage.NoVolume);
        expect(descriptor?.outputs).toEqual([
            { kind: CorrelationAngleOutput.Angle, shape: Shape.Scalar, role: Role.CyclePhase, pane: Pane.Own },
            { kind: CorrelationAngleOutput.State, shape: Shape.Scalar, role: Role.RegimeFlag, pane: Pane.Own },
            { kind: CorrelationAngleOutput.Real, shape: Shape.Scalar, role: Role.Correlation, pane: Pane.Own },
            { kind: CorrelationAngleOutput.Imag, shape: Shape.Scalar, role: Role.Correlation, pane: Pane.Own },
        ]);
    });

    it('validates parameters, handles NaN/Inf/overflow without state corruption, resets, and supports factory and entities', () => {
        for (const bad of [
            { period: 0 },
            { period: -2 },
            { period: 2.5 },
            { inputPeriod: -0.1 },
            { inputPeriod: Number.NaN },
            { inputPeriod: Number.POSITIVE_INFINITY },
            { unknown: 1 } as unknown as CorrelationAngleParams,
            { period: null as unknown as number },
        ]) {
            expect(() => new CorrelationAngle(bad)).toThrow();
        }

        const reference = CorrelationAngle.default();
        const candidate = CorrelationAngle.default();
        for (let barIndex = 0; barIndex < 30; barIndex += 1) {
            reference.update(testdata.testInput[barIndex]);
            candidate.update(testdata.testInput[barIndex]);
        }

        const stateBefore = candidate.state;
        const missing = candidate.update(Number.NaN);
        expect(Number.isNaN(missing.angle)).toBeTrue();
        expect(Number.isNaN(missing.state)).toBeTrue();
        expect(Number.isNaN(missing.real)).toBeTrue();
        expect(Number.isNaN(missing.imag)).toBeTrue();
        expect(candidate.state).toEqual(stateBefore);

        for (const invalid of [Number.POSITIVE_INFINITY, Number.NEGATIVE_INFINITY, true as unknown as number]) {
            expect(() => candidate.update(invalid)).toThrow();
            expect(candidate.state).toEqual(stateBefore);
        }

        for (let barIndex = 30; barIndex < testdata.testInput.length; barIndex += 1) {
            expect(candidate.update(testdata.testInput[barIndex])).toEqual(
                reference.update(testdata.testInput[barIndex]),
            );
        }

        const overflow = new CorrelationAngle({ period: 3, inputPeriod: 0.0 });
        overflow.update(3e153);
        overflow.update(-3e153);
        expect(() => overflow.update(3e153)).toThrow();
        expect(overflow.samplesSeen).toBe(2);

        const tinyInputPeriod = new CorrelationAngle({ period: 20, inputPeriod: Number.MIN_VALUE });
        expect(() => tinyInputPeriod.update(1.0)).toThrow();
        expect(tinyInputPeriod.samplesSeen).toBe(0);

        candidate.reset();
        expect(candidate.isPrimed()).toBeFalse();
        expect(candidate.samplesSeen).toBe(0);
        for (let barIndex = 0; barIndex < testdata.testInput.length; barIndex += 1) {
            const replayed = candidate.update(testdata.testInput[barIndex]);
            assertCloseOrNaN(
                replayed.angle,
                testdata.expectedP20_IP20_ANGLE[barIndex],
                barIndex,
                'reset.angle',
            );
        }

        const barIndicator = new CorrelationAngle({
            period: 10,
            inputPeriod: 0.0,
            barComponent: BarComponent.Median,
        });
        const directIndicator = new CorrelationAngle({ period: 10, inputPeriod: 0.0 });
        for (let barIndex = 0; barIndex < 20; barIndex += 1) {
            const barSample = new Bar();
            barSample.time = new Date(Date.UTC(2026, 0, 1, 0, barIndex));
            barSample.open = testdata.testOpen[barIndex];
            barSample.high = testdata.testHigh[barIndex];
            barSample.low = testdata.testLow[barIndex];
            barSample.close = testdata.testInput[barIndex];
            barSample.volume = 1000.0;

            const barOutputs = barIndicator.updateBar(barSample);
            const directOutputs = directIndicator.update(barSample.median());
            expect(barOutputs.length).toBe(4);
            assertCloseOrNaN(
                (barOutputs[0] as Scalar).value,
                directOutputs.angle,
                barIndex,
                'bar.angle',
            );
        }

        const entityIndicator = new CorrelationAngle({ period: 2, inputPeriod: 0.0 });
        const scalarSample = new Scalar();
        scalarSample.time = new Date(Date.UTC(2026, 0, 1));
        scalarSample.value = 100.0;
        expect(entityIndicator.updateScalar(scalarSample).length).toBe(4);

        const quoteSample = new Quote();
        quoteSample.time = new Date(Date.UTC(2026, 0, 1));
        quoteSample.bidPrice = 99.0;
        quoteSample.askPrice = 101.0;
        quoteSample.bidSize = 10.0;
        quoteSample.askSize = 10.0;
        expect(entityIndicator.updateQuote(quoteSample).length).toBe(4);

        const tradeSample = new Trade();
        tradeSample.time = new Date(Date.UTC(2026, 0, 1));
        tradeSample.price = 102.0;
        tradeSample.volume = 5.0;
        expect(entityIndicator.updateTrade(tradeSample).length).toBe(4);

        const factoryDefault = createIndicator(IndicatorIdentifier.CorrelationAngle, {});
        expect(factoryDefault.metadata().mnemonic).toBe('cora(20, 20)');

        const factoryCustom = createIndicator(IndicatorIdentifier.CorrelationAngle, {
            period: 14,
            inputPeriod: 0,
            barComponent: BarComponent.Median,
        });
        expect(factoryCustom.metadata().mnemonic).toBe('cora(14, 0, hl/2)');

        expect(() =>
            createIndicator(IndicatorIdentifier.CorrelationAngle, { unknown: 1 }),
        ).toThrow();
    });
});
