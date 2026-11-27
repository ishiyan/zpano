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
    HurstCoefficient,
    HurstCoefficientOutput,
    HurstCoefficientParams,
    defaultParams,
    formatNumber,
    hurstCoefficientMnemonic,
} from './hurst-coefficient';
import * as testdata from './testdata';

const FIXTURE_TOLERANCE = 1e-13;
const EXACT_TOLERANCE = 1e-14;

interface ReferenceCase {
    readonly name: string;
    readonly params: HurstCoefficientParams;
    readonly expected: readonly number[];
}

const REFERENCE_CASES: readonly ReferenceCase[] = [
    { name: 'L30_LP20', params: { length: 30, smoothingPeriod: 20 }, expected: testdata.expectedL30_LP20_VALUE },
    { name: 'L20_LP20', params: { length: 20, smoothingPeriod: 20 }, expected: testdata.expectedL20_LP20_VALUE },
    { name: 'L200_LP20', params: { length: 200, smoothingPeriod: 20 }, expected: testdata.expectedL200_LP20_VALUE },
    { name: 'L2_LP20', params: { length: 2, smoothingPeriod: 20 }, expected: testdata.expectedL2_LP20_VALUE },
    { name: 'L4_LP20', params: { length: 4, smoothingPeriod: 20 }, expected: testdata.expectedL4_LP20_VALUE },
    { name: 'L10_LP20', params: { length: 10, smoothingPeriod: 20 }, expected: testdata.expectedL10_LP20_VALUE },
    { name: 'L60_LP20', params: { length: 60, smoothingPeriod: 20 }, expected: testdata.expectedL60_LP20_VALUE },
    { name: 'L100_LP20', params: { length: 100, smoothingPeriod: 20 }, expected: testdata.expectedL100_LP20_VALUE },
    { name: 'L250_LP20', params: { length: 250, smoothingPeriod: 20 }, expected: testdata.expectedL250_LP20_VALUE },
    { name: 'L252_LP20', params: { length: 252, smoothingPeriod: 20 }, expected: testdata.expectedL252_LP20_VALUE },
    { name: 'L30_LP10', params: { length: 30, smoothingPeriod: 10 }, expected: testdata.expectedL30_LP10_VALUE },
    { name: 'L30_LP20_5', params: { length: 30, smoothingPeriod: 20.5 }, expected: testdata.expectedL30_LP20_5_VALUE },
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
    const scale = Math.max(1.0, Math.abs(expected));
    expect(Math.abs(actual - expected)).withContext(context).toBeLessThanOrEqual(tolerance * scale);
}

describe('HurstCoefficient', () => {
    it('matches all 12 reference fixtures across 252 bars', () => {
        for (const refCase of REFERENCE_CASES) {
            expect(refCase.expected.length).toBe(252);
            const indicator = new HurstCoefficient(refCase.params);
            const expectedWarmup = refCase.params.length ?? 30;
            expect(indicator.warmupBars).toBe(expectedWarmup);
            expect(indicator.isPrimed()).toBeFalse();

            for (let barIndex = 0; barIndex < testdata.testInput.length; barIndex += 1) {
                const actual = indicator.update(testdata.testInput[barIndex]);
                expect(indicator.isPrimed())
                    .withContext(`${refCase.name}[${barIndex}] primed`)
                    .toBe(barIndex >= expectedWarmup);
                expectCloseOrNaN(
                    actual,
                    refCase.expected[barIndex],
                    FIXTURE_TOLERANCE,
                    `${refCase.name}[${barIndex}]`,
                );
                expectCloseOrNaN(
                    indicator.value,
                    refCase.expected[barIndex],
                    FIXTURE_TOLERANCE,
                    `${refCase.name} value[${barIndex}]`,
                );
            }
            expect(indicator.samplesSeen).toBe(252);
        }
    });

    it('formats mnemonics, metadata, and descriptor properly', () => {
        expect(formatNumber(-0)).toBe('0');
        expect(hurstCoefficientMnemonic(defaultParams())).toBe('hurst(30, 20)');
        expect(
            hurstCoefficientMnemonic({
                length: 30,
                smoothingPeriod: 20,
                barComponent: DefaultBarComponent,
                quoteComponent: DefaultQuoteComponent,
                tradeComponent: DefaultTradeComponent,
            }),
        ).toBe('hurst(30, 20)');
        expect(
            hurstCoefficientMnemonic({ length: 30, smoothingPeriod: 20.5 }),
        ).toBe('hurst(30, 20.5)');
        expect(
            hurstCoefficientMnemonic({
                length: 30,
                smoothingPeriod: 20,
                barComponent: BarComponent.Median,
            }),
        ).toBe('hurst(30, 20, hl/2)');
        expect(
            hurstCoefficientMnemonic({
                length: 30,
                smoothingPeriod: 20,
                quoteComponent: QuoteComponent.Bid,
            }),
        ).toBe('hurst(30, 20, b)');
        expect(
            hurstCoefficientMnemonic({
                length: 30,
                smoothingPeriod: 20,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('hurst(30, 20, v)');
        expect(
            hurstCoefficientMnemonic({
                length: 30,
                smoothingPeriod: 20,
                barComponent: BarComponent.Typical,
                quoteComponent: QuoteComponent.Ask,
            }),
        ).toBe('hurst(30, 20, hlc/3, a)');
        expect(
            hurstCoefficientMnemonic({
                length: 30,
                smoothingPeriod: 20,
                barComponent: BarComponent.Open,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('hurst(30, 20, o, v)');
        expect(
            hurstCoefficientMnemonic({
                length: 30,
                smoothingPeriod: 20,
                quoteComponent: QuoteComponent.Weighted,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('hurst(30, 20, (bbs+aas)/(bs+as), v)');

        const indicator = HurstCoefficient.default();
        expect(indicator.length).toBe(30);
        expect(indicator.smoothingPeriod).toBe(20);
        const meta = indicator.metadata();
        expect(meta.identifier).toBe(IndicatorIdentifier.HurstCoefficient);
        expect(meta.mnemonic).toBe('hurst(30, 20)');
        expect(meta.description).toBe('Hurst Coefficient hurst(30, 20)');
        expect(meta.outputs.length).toBe(1);
        expect(meta.outputs[0].kind).toBe(HurstCoefficientOutput.Value);
        expect(meta.outputs[0].shape).toBe(Shape.Scalar);
        expect(meta.outputs[0].mnemonic).toBe('hurst(30, 20)');
        expect(meta.outputs[0].description).toBe('Hurst Coefficient hurst(30, 20)');

        const descriptor = descriptorOf(IndicatorIdentifier.HurstCoefficient);
        expect(descriptor).toBeDefined();
        expect(descriptor!.family).toBe('John Ehlers');
        expect(descriptor!.adaptivity).toBe(Adaptivity.Static);
        expect(descriptor!.inputRequirement).toBe(InputRequirement.ScalarInput);
        expect(descriptor!.volumeUsage).toBe(VolumeUsage.NoVolume);
        expect(descriptor!.outputs.length).toBe(1);
        expect(descriptor!.outputs[0].role).toBe(Role.FractalDimension);
        expect(descriptor!.outputs[0].pane).toBe(Pane.Own);
    });

    it('routes Bar, Quote, Trade, and Scalar entities consistently', () => {
        const barOpen = new HurstCoefficient({
            length: 30,
            smoothingPeriod: 20,
            barComponent: BarComponent.Open,
        });
        const scalarDirect = HurstCoefficient.default();
        const quoteMid = HurstCoefficient.default();
        const tradePrice = HurstCoefficient.default();

        for (let barIndex = 0; barIndex < 60; barIndex += 1) {
            const stamp = new Date(Date.UTC(2024, 0, 1 + barIndex));
            const openPrice = testdata.testOpen[barIndex];
            const barEntity = new Bar();
            barEntity.time = stamp;
            barEntity.open = openPrice;
            barEntity.high = testdata.testHigh[barIndex];
            barEntity.low = testdata.testLow[barIndex];
            barEntity.close = testdata.testInput[barIndex];
            barEntity.volume = 1000;

            const scalarEntity = new Scalar();
            scalarEntity.time = stamp;
            scalarEntity.value = openPrice;

            const quoteEntity = new Quote();
            quoteEntity.time = stamp;
            quoteEntity.bidPrice = openPrice - 1;
            quoteEntity.askPrice = openPrice + 1;
            quoteEntity.bidSize = 10;
            quoteEntity.askSize = 10;

            const tradeEntity = new Trade();
            tradeEntity.time = stamp;
            tradeEntity.price = openPrice;
            tradeEntity.volume = 25;

            const barOut = barOpen.updateBar(barEntity)[0] as Scalar;
            const scalarOut = scalarDirect.updateScalar(scalarEntity)[0] as Scalar;
            const quoteOut = quoteMid.updateQuote(quoteEntity)[0] as Scalar;
            const tradeOut = tradePrice.updateTrade(tradeEntity)[0] as Scalar;

            expectCloseOrNaN(barOut.value, scalarOut.value, EXACT_TOLERANCE, 'bar vs scalar');
            expectCloseOrNaN(quoteOut.value, scalarOut.value, EXACT_TOLERANCE, 'quote vs scalar');
            expectCloseOrNaN(tradeOut.value, scalarOut.value, EXACT_TOLERANCE, 'trade vs scalar');
        }
    });

    it('preserves NaN, overflow transactionality, reset, scale invariance, and guards', () => {
        const subject = HurstCoefficient.default();
        const clean = HurstCoefficient.default();
        for (let barIndex = 0; barIndex < 60; barIndex += 1) {
            if (barIndex === 0 || barIndex === 15 || barIndex === 30 || barIndex === 45) {
                const before = subject.state;
                expect(Number.isNaN(subject.update(Number.NaN))).toBeTrue();
                expect(subject.state).toEqual(before);
            }
            expectCloseOrNaN(
                subject.update(testdata.testInput[barIndex]),
                clean.update(testdata.testInput[barIndex]),
                EXACT_TOLERANCE,
                `nan skip ${barIndex}`,
            );
        }

        const snapshot = subject.state;
        for (const bad of [Number.POSITIVE_INFINITY, Number.NEGATIVE_INFINITY, true, 'bad']) {
            expect(() => subject.update(bad as unknown as number)).toThrow();
            expect(subject.state).toEqual(snapshot);
        }

        const overflowProbe = HurstCoefficient.default();
        const overflowControl = HurstCoefficient.default();
        for (let barIndex = 0; barIndex < 60; barIndex += 1) {
            overflowProbe.update(testdata.testInput[barIndex]);
            overflowControl.update(testdata.testInput[barIndex]);
        }
        overflowProbe.update(1e308);
        overflowControl.update(1e308);
        const overflowSnapshot = overflowProbe.state;
        expect(() => overflowProbe.update(-1e308)).toThrow();
        expect(overflowProbe.state).toEqual(overflowSnapshot);
        expectCloseOrNaN(
            overflowProbe.update(testdata.testInput[60]),
            overflowControl.update(testdata.testInput[60]),
            EXACT_TOLERANCE,
            'post-overflow recovery',
        );

        subject.reset();
        const fresh = HurstCoefficient.default();
        expect(subject.state).toEqual(fresh.state);
        expect(subject.isPrimed()).toBeFalse();
        for (let barIndex = 0; barIndex < 45; barIndex += 1) {
            expectCloseOrNaN(
                subject.update(testdata.testInput[barIndex]),
                fresh.update(testdata.testInput[barIndex]),
                EXACT_TOLERANCE,
                `post-reset ${barIndex}`,
            );
        }

        const normal = HurstCoefficient.default();
        const scaled = HurstCoefficient.default();
        const shortWindow = new HurstCoefficient({ length: 2, smoothingPeriod: 20 });
        for (const price of testdata.testInput) {
            const normalOut = normal.update(price);
            const scaledOut = scaled.update(8.0 * price);
            shortWindow.update(price);
            expectCloseOrNaN(scaled.state.value, normal.state.value, 1e-11, 'scale state');
            expectCloseOrNaN(scaledOut, normalOut, 1e-11, 'scale output');
        }
        expect(shortWindow.state.dimension).toBe(0.0);
        expect(shortWindow.state.hurst).toBe(2.0);

        const longWindow = new HurstCoefficient({ length: 252, smoothingPeriod: 20 });
        for (const price of testdata.testInput) {
            expect(Number.isNaN(longWindow.update(price))).toBeTrue();
        }
        expect(longWindow.isPrimed()).toBeFalse();
        expect(Number.isFinite(longWindow.update(108.0))).toBeTrue();
        expect(longWindow.isPrimed()).toBeTrue();
    });

    it('validates parameters and factory creation strictly', () => {
        const invalidParams: unknown[] = [
            null,
            [],
            { length: 0 },
            { length: 1 },
            { length: 3 },
            { length: -4 },
            { length: 20.5 },
            { length: Number.NaN },
            { smoothingPeriod: 1.9 },
            { smoothingPeriod: Number.NaN },
            { smoothingPeriod: Number.POSITIVE_INFINITY },
            { smoothingPeriod: 1e300 },
            { unknownField: 1 },
            { length: null },
            { barComponent: 999 },
        ];
        for (const bad of invalidParams) {
            expect(() => new HurstCoefficient(bad as HurstCoefficientParams)).toThrow();
        }

        const defaultInst = createIndicator(IndicatorIdentifier.HurstCoefficient, {});
        expect(defaultInst.metadata().mnemonic).toBe('hurst(30, 20)');

        const customInst = createIndicator(IndicatorIdentifier.HurstCoefficient, {
            length: 20,
            smoothingPeriod: 20.5,
            barComponent: BarComponent.Median,
        });
        expect(customInst.metadata().mnemonic).toBe('hurst(20, 20.5, hl/2)');

        for (const badFactoryParams of [
            { unknownKey: 1 },
            { length: null },
            { length: 3 },
            { length: 20.5 },
            { length: true },
            { smoothingPeriod: 1 },
            { smoothingPeriod: true },
        ]) {
            expect(() =>
                createIndicator(
                    IndicatorIdentifier.HurstCoefficient,
                    badFactoryParams as Record<string, unknown>,
                ),
            ).toThrow();
        }
    });
});
