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
    DecyclerOscillator,
    DecyclerOscillatorOutput,
    DecyclerOscillatorParams,
    decyclerOscillatorMnemonic,
    defaultParams,
    formatNumber,
} from './decycler-oscillator';
import * as testdata from './testdata';

const FIXTURE_TOLERANCE = 5e-12;
const EXACT_TOLERANCE = 1e-12;

interface ReferenceCase {
    readonly name: string;
    readonly params: DecyclerOscillatorParams;
    readonly expected: readonly number[];
}

const REFERENCE_CASES: readonly ReferenceCase[] = [
    { name: 'HP130_HP260', params: { highpassPeriod1: 30, highpassPeriod2: 60 }, expected: testdata.expectedHP130_HP260_VALUE },
    { name: 'HP110_HP220', params: { highpassPeriod1: 10, highpassPeriod2: 20 }, expected: testdata.expectedHP110_HP220_VALUE },
    { name: 'HP120_HP240', params: { highpassPeriod1: 20, highpassPeriod2: 40 }, expected: testdata.expectedHP120_HP240_VALUE },
    { name: 'HP120_HP260', params: { highpassPeriod1: 20, highpassPeriod2: 60 }, expected: testdata.expectedHP120_HP260_VALUE },
    { name: 'HP140_HP280', params: { highpassPeriod1: 40, highpassPeriod2: 80 }, expected: testdata.expectedHP140_HP280_VALUE },
    { name: 'HP160_HP2120', params: { highpassPeriod1: 60, highpassPeriod2: 120 }, expected: testdata.expectedHP160_HP2120_VALUE },
    { name: 'HP130_5_HP260_5', params: { highpassPeriod1: 30.5, highpassPeriod2: 60.5 }, expected: testdata.expectedHP130_5_HP260_5_VALUE },
    { name: 'HP130_HP230', params: { highpassPeriod1: 30, highpassPeriod2: 30 }, expected: testdata.expectedHP130_HP230_VALUE },
    { name: 'HP160_HP230', params: { highpassPeriod1: 60, highpassPeriod2: 30 }, expected: testdata.expectedHP160_HP230_VALUE },
    { name: 'HP15_HP210', params: { highpassPeriod1: 5, highpassPeriod2: 10 }, expected: testdata.expectedHP15_HP210_VALUE },
    { name: 'HP1120_HP2252', params: { highpassPeriod1: 120, highpassPeriod2: 252 }, expected: testdata.expectedHP1120_HP2252_VALUE },
    { name: 'HP1252_HP2500', params: { highpassPeriod1: 252, highpassPeriod2: 500 }, expected: testdata.expectedHP1252_HP2500_VALUE },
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
    expect(Math.abs(actual - expected)).withContext(context).toBeLessThanOrEqual(tolerance);
}

describe('DecyclerOscillator', () => {
    it('matches all 12 reference fixtures across 252 bars', () => {
        expect(testdata.testInput.length).toBe(252);
        for (const refCase of REFERENCE_CASES) {
            expect(refCase.expected.length).withContext(refCase.name).toBe(252);
            const indicator = new DecyclerOscillator(refCase.params);
            expect(indicator.warmupBars).toBe(2);
            expect(indicator.isPrimed()).toBeFalse();

            for (let barIndex = 0; barIndex < testdata.testInput.length; barIndex++) {
                const actual = indicator.update(testdata.testInput[barIndex]);
                expect(indicator.isPrimed())
                    .withContext(`${refCase.name}[${barIndex}] primed`)
                    .toBe(barIndex >= 2);
                if (barIndex < 2) {
                    expect(Number.isNaN(refCase.expected[barIndex])).toBeTrue();
                }
                expectCloseOrNaN(
                    actual,
                    refCase.expected[barIndex],
                    FIXTURE_TOLERANCE,
                    `${refCase.name}[${barIndex}]`,
                );
            }
            expect(indicator.samplesSeen).toBe(252);
        }
    });

    it('builds mnemonics, metadata, and descriptor properly', () => {
        expect(formatNumber(-0)).toBe('0');
        expect(decyclerOscillatorMnemonic(defaultParams())).toBe('dcclosc(30, 60)');
        expect(
            decyclerOscillatorMnemonic({
                highpassPeriod1: 30,
                highpassPeriod2: 60,
                barComponent: DefaultBarComponent,
                quoteComponent: DefaultQuoteComponent,
                tradeComponent: DefaultTradeComponent,
            }),
        ).toBe('dcclosc(30, 60)');
        expect(
            decyclerOscillatorMnemonic({ highpassPeriod1: 30.5, highpassPeriod2: 60.5 }),
        ).toBe('dcclosc(30.5, 60.5)');
        expect(
            decyclerOscillatorMnemonic({
                highpassPeriod1: 30,
                highpassPeriod2: 60,
                barComponent: BarComponent.Median,
            }),
        ).toBe('dcclosc(30, 60, hl/2)');
        expect(
            decyclerOscillatorMnemonic({
                highpassPeriod1: 30,
                highpassPeriod2: 60,
                quoteComponent: QuoteComponent.Bid,
            }),
        ).toBe('dcclosc(30, 60, b)');
        expect(
            decyclerOscillatorMnemonic({
                highpassPeriod1: 30,
                highpassPeriod2: 60,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('dcclosc(30, 60, v)');
        expect(
            decyclerOscillatorMnemonic({
                highpassPeriod1: 30,
                highpassPeriod2: 60,
                barComponent: BarComponent.Typical,
                quoteComponent: QuoteComponent.Ask,
            }),
        ).toBe('dcclosc(30, 60, hlc/3, a)');
        expect(
            decyclerOscillatorMnemonic({
                highpassPeriod1: 30,
                highpassPeriod2: 60,
                barComponent: BarComponent.Open,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('dcclosc(30, 60, o, v)');
        expect(
            decyclerOscillatorMnemonic({
                highpassPeriod1: 30,
                highpassPeriod2: 60,
                quoteComponent: QuoteComponent.Weighted,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('dcclosc(30, 60, (bbs+aas)/(bs+as), v)');

        const indicator = DecyclerOscillator.default();
        const meta = indicator.metadata();
        expect(meta.identifier).toBe(IndicatorIdentifier.DecyclerOscillator);
        expect(meta.mnemonic).toBe('dcclosc(30, 60)');
        expect(meta.description).toBe('Decycler Oscillator dcclosc(30, 60)');
        expect(meta.outputs.length).toBe(1);
        expect(meta.outputs[0].kind).toBe(DecyclerOscillatorOutput.Value);
        expect(meta.outputs[0].shape).toBe(Shape.Scalar);
        expect(meta.outputs[0].mnemonic).toBe('dcclosc(30, 60)');
        expect(meta.outputs[0].description).toBe('Decycler Oscillator dcclosc(30, 60)');

        const descriptor = descriptorOf(IndicatorIdentifier.DecyclerOscillator);
        expect(descriptor).toBeDefined();
        expect(descriptor!.family).toBe('John Ehlers');
        expect(descriptor!.adaptivity).toBe(Adaptivity.Static);
        expect(descriptor!.inputRequirement).toBe(InputRequirement.ScalarInput);
        expect(descriptor!.volumeUsage).toBe(VolumeUsage.NoVolume);
        expect(descriptor!.outputs.length).toBe(1);
        expect(descriptor!.outputs[0].role).toBe(Role.Oscillator);
        expect(descriptor!.outputs[0].pane).toBe(Pane.Own);
    });

    it('routes Bar, Scalar, Quote, and Trade entities identically', () => {
        const barOpen = new DecyclerOscillator({ barComponent: BarComponent.Open });
        const scalarDirect = DecyclerOscillator.default();
        const quoteMid = DecyclerOscillator.default();
        const tradePrice = DecyclerOscillator.default();

        for (let barIndex = 0; barIndex < 40; barIndex++) {
            const timestamp = new Date(Date.UTC(2024, 0, 1 + barIndex));
            const openPrice = testdata.testOpen[barIndex];

            const barEntity = new Bar();
            barEntity.time = timestamp;
            barEntity.open = openPrice;
            barEntity.high = testdata.testHigh[barIndex];
            barEntity.low = testdata.testLow[barIndex];
            barEntity.close = testdata.testInput[barIndex];
            barEntity.volume = 1000;

            const scalarEntity = new Scalar();
            scalarEntity.time = timestamp;
            scalarEntity.value = openPrice;

            const quoteEntity = new Quote();
            quoteEntity.time = timestamp;
            quoteEntity.bidPrice = openPrice - 1;
            quoteEntity.askPrice = openPrice + 1;
            quoteEntity.bidSize = 10;
            quoteEntity.askSize = 10;

            const tradeEntity = new Trade();
            tradeEntity.time = timestamp;
            tradeEntity.price = openPrice;
            tradeEntity.volume = 25;

            const barOut = barOpen.updateBar(barEntity)[0] as Scalar;
            const scalarOut = scalarDirect.updateScalar(scalarEntity)[0] as Scalar;
            const quoteOut = quoteMid.updateQuote(quoteEntity)[0] as Scalar;
            const tradeOut = tradePrice.updateTrade(tradeEntity)[0] as Scalar;

            expectCloseOrNaN(barOut.value, scalarOut.value, EXACT_TOLERANCE, `bar[${barIndex}]`);
            expectCloseOrNaN(quoteOut.value, scalarOut.value, EXACT_TOLERANCE, `quote[${barIndex}]`);
            expectCloseOrNaN(tradeOut.value, scalarOut.value, EXACT_TOLERANCE, `trade[${barIndex}]`);
        }
    });

    it('satisfies equal-period cancellation, antisymmetry, scale equivariance, NaN, overflow, reset, and factory validation', () => {
        const equalInd = new DecyclerOscillator({ highpassPeriod1: 30, highpassPeriod2: 30 });
        const normalInd = DecyclerOscillator.default();
        const reverseInd = new DecyclerOscillator({ highpassPeriod1: 60, highpassPeriod2: 30 });
        const scaledInd = DecyclerOscillator.default();

        for (let barIndex = 0; barIndex < testdata.testInput.length; barIndex++) {
            const price = testdata.testInput[barIndex];
            const equalOut = equalInd.update(price);
            const normalOut = normalInd.update(price);
            const reverseOut = reverseInd.update(price);
            const scaledOut = scaledInd.update(8.0 * price);

            expect(equalInd.state.value).toBe(0);
            expect(Object.is(normalInd.state.value, -reverseInd.state.value) || (normalInd.state.value === 0 && reverseInd.state.value === 0)).toBeTrue();
            expectCloseOrNaN(
                scaledInd.state.value,
                8.0 * normalInd.state.value,
                1e-10,
                `scale state[${barIndex}]`,
            );
            if (Number.isNaN(normalOut)) {
                expect(Number.isNaN(equalOut)).toBeTrue();
                expect(Number.isNaN(reverseOut)).toBeTrue();
                expect(Number.isNaN(scaledOut)).toBeTrue();
            } else {
                expect(equalOut).toBe(0);
                expect(normalOut).toBe(-reverseOut);
                expectCloseOrNaN(scaledOut, 8.0 * normalOut, 1e-10, `scale out[${barIndex}]`);
            }
        }

        const subject = DecyclerOscillator.default();
        const clean = DecyclerOscillator.default();
        for (let barIndex = 0; barIndex < 40; barIndex++) {
            if (barIndex === 0 || barIndex === 1 || barIndex === 2 || barIndex === 12) {
                const before = subject.state;
                const nanOut = subject.update(Number.NaN);
                expect(Number.isNaN(nanOut)).toBeTrue();
                expect(subject.state).toEqual(before);
            }
            expectCloseOrNaN(
                subject.update(testdata.testInput[barIndex]),
                clean.update(testdata.testInput[barIndex]),
                EXACT_TOLERANCE,
                `nan skip[${barIndex}]`,
            );
        }

        const snapshot = subject.state;
        expect(() => subject.update(Number.POSITIVE_INFINITY)).toThrow();
        expect(subject.state).toEqual(snapshot);

        const overflowInd = new DecyclerOscillator({ highpassPeriod1: 5, highpassPeriod2: 10 });
        overflowInd.update(1e308);
        const overflowBefore = overflowInd.state;
        expect(() => overflowInd.update(1e308)).toThrow();
        expect(overflowInd.state).toEqual(overflowBefore);

        subject.reset();
        const fresh = DecyclerOscillator.default();
        expect(subject.state).toEqual(fresh.state);
        expect(subject.isPrimed()).toBeFalse();
        for (let barIndex = 0; barIndex < 25; barIndex++) {
            expectCloseOrNaN(
                subject.update(testdata.testInput[barIndex]),
                fresh.update(testdata.testInput[barIndex]),
                EXACT_TOLERANCE,
                `reset[${barIndex}]`,
            );
        }

        for (const bad of [
            { highpassPeriod1: 4 },
            { highpassPeriod1: 4.999999 },
            { highpassPeriod2: 4 },
            { highpassPeriod1: 0 },
            { highpassPeriod2: -5 },
            { highpassPeriod1: Number.NaN },
            { highpassPeriod2: Number.POSITIVE_INFINITY },
            { highpassPeriod1: 1e300 },
            { highpassPeriod2: 1e300 },
            { highpassPeriod1: true as unknown as number },
            { unknownKey: 1 } as unknown as DecyclerOscillatorParams,
        ]) {
            expect(() => new DecyclerOscillator(bad)).toThrow();
        }

        const defaultFactory = createIndicator(IndicatorIdentifier.DecyclerOscillator, {});
        expect(defaultFactory.metadata().mnemonic).toBe('dcclosc(30, 60)');
        const customFactory = createIndicator(IndicatorIdentifier.DecyclerOscillator, {
            highpassPeriod1: 30.5,
            highpassPeriod2: 60.5,
            barComponent: BarComponent.Median,
        });
        expect(customFactory.metadata().mnemonic).toBe('dcclosc(30.5, 60.5, hl/2)');
        for (const badPayload of [
            { unknownKey: 1 },
            { highpassPeriod1: null },
            { highpassPeriod2: null },
            { highpassPeriod1: true },
            { highpassPeriod1: 4 },
            { highpassPeriod2: 4 },
            { highpassPeriod1: '30' },
        ]) {
            expect(() =>
                createIndicator(
                    IndicatorIdentifier.DecyclerOscillator,
                    badPayload as Record<string, unknown>,
                ),
            ).toThrow();
        }
    });
});
