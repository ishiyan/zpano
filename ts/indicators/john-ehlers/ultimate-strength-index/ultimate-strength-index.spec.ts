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
import * as testdata from './testdata';
import {
    UltimateStrengthIndex,
    UltimateStrengthIndexOutput,
    UltimateStrengthIndexParams,
    defaultParams,
    formatNumber,
    ultimateStrengthIndexMnemonic,
} from './ultimate-strength-index';

const FIXTURE_TOLERANCE = 5e-13;
const EXACT_TOLERANCE = 1e-13;

interface ReferenceCase {
    readonly name: string;
    readonly params: UltimateStrengthIndexParams;
    readonly expected: readonly number[];
}

const REFERENCE_CASES: readonly ReferenceCase[] = [
    { name: 'L1', params: { length: 1 }, expected: testdata.expectedL1 },
    { name: 'L2', params: { length: 2 }, expected: testdata.expectedL2 },
    { name: 'L3', params: { length: 3 }, expected: testdata.expectedL3 },
    { name: 'L4', params: { length: 4 }, expected: testdata.expectedL4 },
    { name: 'L8', params: { length: 8 }, expected: testdata.expectedL8 },
    { name: 'L14', params: { length: 14 }, expected: testdata.expectedL14 },
    { name: 'L20', params: { length: 20 }, expected: testdata.expectedL20 },
    { name: 'L28', params: { length: 28 }, expected: testdata.expectedL28 },
    { name: 'L28_5', params: { length: 28.5 }, expected: testdata.expectedL28_5 },
    { name: 'L56', params: { length: 56 }, expected: testdata.expectedL56 },
    { name: 'L112', params: { length: 112 }, expected: testdata.expectedL112 },
    { name: 'L252', params: { length: 252 }, expected: testdata.expectedL252 },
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

describe('UltimateStrengthIndex', () => {
    it('matches all 12 reference fixtures across 252 bars', () => {
        expect(testdata.testInput.length).toBe(252);
        const expectedBarTwo = (3.315 - 0.440) / (3.315 + 0.440);
        for (const rc of REFERENCE_CASES) {
            expect(rc.expected.length).withContext(rc.name).toBe(252);
            const indicator = new UltimateStrengthIndex(rc.params);
            expect(indicator.warmupBars).toBe(0);
            expect(indicator.isPrimed()).toBeFalse();
            expect(Number.isNaN(indicator.value)).toBeTrue();

            for (let barIndex = 0; barIndex < testdata.testInput.length; barIndex++) {
                const price = testdata.testInput[barIndex];
                const actual = indicator.update(price);
                expect(indicator.isPrimed()).withContext(`${rc.name}[${barIndex}] primed`).toBeTrue();
                expect(actual).toBeGreaterThanOrEqual(-1.0);
                expect(actual).toBeLessThanOrEqual(1.0);
                if (barIndex === 0 || barIndex === 1) {
                    expect(actual).withContext(`${rc.name}[${barIndex}] startup`).toBe(0.0);
                } else if (barIndex === 2) {
                    expectCloseOrNaN(actual, expectedBarTwo, EXACT_TOLERANCE, `${rc.name}[2]`);
                }
                expectCloseOrNaN(actual, rc.expected[barIndex], FIXTURE_TOLERANCE, `${rc.name}[${barIndex}]`);
                expectCloseOrNaN(
                    indicator.value,
                    rc.expected[barIndex],
                    FIXTURE_TOLERANCE,
                    `${rc.name} value[${barIndex}]`,
                );
            }
            expect(indicator.samplesSeen).toBe(252);
        }
    });

    it('builds mnemonics, metadata, and descriptor properly', () => {
        expect(formatNumber(-0)).toBe('0');
        expect(ultimateStrengthIndexMnemonic()).toBe('ulsi(14)');
        expect(ultimateStrengthIndexMnemonic(defaultParams())).toBe('ulsi(14)');
        expect(
            ultimateStrengthIndexMnemonic({
                length: 14,
                barComponent: DefaultBarComponent,
                quoteComponent: DefaultQuoteComponent,
                tradeComponent: DefaultTradeComponent,
            }),
        ).toBe('ulsi(14)');
        expect(ultimateStrengthIndexMnemonic({ length: 28.5 })).toBe('ulsi(28.5)');
        expect(ultimateStrengthIndexMnemonic({ length: 28, barComponent: BarComponent.Median })).toBe(
            'ulsi(28, hl/2)',
        );
        expect(ultimateStrengthIndexMnemonic({ length: 28, quoteComponent: QuoteComponent.Bid })).toBe(
            'ulsi(28, b)',
        );
        expect(ultimateStrengthIndexMnemonic({ length: 28, tradeComponent: TradeComponent.Volume })).toBe(
            'ulsi(28, v)',
        );
        expect(
            ultimateStrengthIndexMnemonic({
                length: 28,
                barComponent: BarComponent.Typical,
                quoteComponent: QuoteComponent.Ask,
            }),
        ).toBe('ulsi(28, hlc/3, a)');
        expect(
            ultimateStrengthIndexMnemonic({
                length: 28,
                barComponent: BarComponent.Open,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('ulsi(28, o, v)');
        expect(
            ultimateStrengthIndexMnemonic({
                length: 28,
                barComponent: BarComponent.Average,
                quoteComponent: QuoteComponent.Ask,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('ulsi(28, ohlc/4, a, v)');

        const indicator = UltimateStrengthIndex.default();
        expect(indicator.length).toBe(14);
        const meta = indicator.metadata();
        expect(meta.identifier).toBe(IndicatorIdentifier.UltimateStrengthIndex);
        expect(meta.mnemonic).toBe('ulsi(14)');
        expect(meta.description).toBe('Ultimate Strength Index ulsi(14)');
        expect(meta.outputs.length).toBe(1);
        expect(meta.outputs[0].kind).toBe(UltimateStrengthIndexOutput.Value);
        expect(meta.outputs[0].shape).toBe(Shape.Scalar);
        expect(meta.outputs[0].mnemonic).toBe('ulsi(14)');
        expect(meta.outputs[0].description).toBe('Ultimate Strength Index ulsi(14)');

        const descriptor = descriptorOf(IndicatorIdentifier.UltimateStrengthIndex);
        expect(descriptor).toBeDefined();
        expect(descriptor!.family).toBe('John Ehlers');
        expect(descriptor!.adaptivity).toBe(Adaptivity.Static);
        expect(descriptor!.inputRequirement).toBe(InputRequirement.ScalarInput);
        expect(descriptor!.volumeUsage).toBe(VolumeUsage.NoVolume);
        expect(descriptor!.outputs.length).toBe(1);
        expect(descriptor!.outputs[0].role).toBe(Role.BoundedOscillator);
        expect(descriptor!.outputs[0].pane).toBe(Pane.Own);
        expect(descriptor!.outputs[0].shape).toBe(Shape.Scalar);
    });

    it('routes Bar, Scalar, Quote, and Trade entities identically', () => {
        const barOpen = new UltimateStrengthIndex({ length: 14, barComponent: BarComponent.Open });
        const scalarDirect = UltimateStrengthIndex.default();
        const quoteMid = UltimateStrengthIndex.default();
        const tradePrice = UltimateStrengthIndex.default();

        for (let barIndex = 0; barIndex < 30; barIndex++) {
            const stamp = new Date(Date.UTC(2026, 0, 1 + barIndex));
            const openPrice = testdata.testOpen[barIndex];

            const bar = new Bar();
            bar.time = stamp;
            bar.open = openPrice;
            bar.high = testdata.testHigh[barIndex];
            bar.low = testdata.testLow[barIndex];
            bar.close = testdata.testInput[barIndex];
            bar.volume = 1000;

            const scalar = new Scalar();
            scalar.time = stamp;
            scalar.value = openPrice;

            const quote = new Quote();
            quote.time = stamp;
            quote.bidPrice = openPrice - 0.5;
            quote.askPrice = openPrice + 0.5;
            quote.bidSize = 10;
            quote.askSize = 10;

            const trade = new Trade();
            trade.time = stamp;
            trade.price = openPrice;
            trade.volume = 25;

            const barOut = barOpen.updateBar(bar)[0] as Scalar;
            const scalarOut = scalarDirect.updateScalar(scalar)[0] as Scalar;
            const quoteOut = quoteMid.updateQuote(quote)[0] as Scalar;
            const tradeOut = tradePrice.updateTrade(trade)[0] as Scalar;

            expectCloseOrNaN(barOut.value, scalarOut.value, EXACT_TOLERANCE, 'bar vs scalar');
            expectCloseOrNaN(quoteOut.value, scalarOut.value, EXACT_TOLERANCE, 'quote vs scalar');
            expectCloseOrNaN(tradeOut.value, scalarOut.value, EXACT_TOLERANCE, 'trade vs scalar');
        }
    });

    it('enforces guarded threshold, flat/monotone/shift/symmetry, NaN/Inf/overflow/reset, and factory', () => {
        const exactBoundary = UltimateStrengthIndex.default();
        expect(exactBoundary.update(0.0)).toBe(0.0);
        expect(exactBoundary.update(0.04)).toBe(0.0);
        expect(exactBoundary.update(-0.04)).toBe(0.0);

        const aboveBoundary = UltimateStrengthIndex.default();
        aboveBoundary.update(0.0);
        aboveBoundary.update(0.0404);
        const aboveOut = aboveBoundary.update(-0.0396);
        expectCloseOrNaN(aboveOut, (0.0101 - 0.02) / (0.0101 + 0.02), 1e-12, 'above boundary');

        for (const rc of REFERENCE_CASES) {
            const constInd = new UltimateStrengthIndex(rc.params);
            const risingInd = new UltimateStrengthIndex(rc.params);
            const fallingInd = new UltimateStrengthIndex(rc.params);
            for (let step = 0; step < 80; step++) {
                expect(constInd.update(50.0)).toBe(0.0);
                expect(risingInd.update(50.0 + 1.25 * step)).toBe(0.0);
                expect(fallingInd.update(500.0 - 1.25 * step)).toBe(0.0);
            }
        }

        const baseInd = UltimateStrengthIndex.default();
        const shiftedInd = UltimateStrengthIndex.default();
        const negatedInd = UltimateStrengthIndex.default();
        for (let barIndex = 0; barIndex < testdata.testInput.length; barIndex++) {
            const price = testdata.testInput[barIndex];
            const baseOut = baseInd.update(price);
            const shiftedOut = shiftedInd.update(price + 500.0);
            const negatedOut = negatedInd.update(-price);
            expectCloseOrNaN(shiftedOut, baseOut, 1e-11, `shift[${barIndex}]`);
            expectCloseOrNaN(negatedOut, -baseOut, EXACT_TOLERANCE, `negated[${barIndex}]`);
        }

        const subject = UltimateStrengthIndex.default();
        const clean = UltimateStrengthIndex.default();
        for (let barIndex = 0; barIndex < 40; barIndex++) {
            if (barIndex === 0 || barIndex === 2 || barIndex === 12) {
                const beforeState = subject.state;
                const nanOut = subject.update(Number.NaN);
                expect(Number.isNaN(nanOut)).toBeTrue();
                expect(subject.state).toEqual(beforeState);
            }
            expectCloseOrNaN(
                subject.update(testdata.testInput[barIndex]),
                clean.update(testdata.testInput[barIndex]),
                EXACT_TOLERANCE,
                `nan skip[${barIndex}]`,
            );
        }

        const snapshot = subject.state;
        for (const invalidSample of [Number.POSITIVE_INFINITY, Number.NEGATIVE_INFINITY, true, '100']) {
            expect(() => subject.update(invalidSample as unknown as number)).toThrow();
            expect(subject.state).toEqual(snapshot);
        }

        const diffOverflow = UltimateStrengthIndex.default();
        diffOverflow.update(1e308);
        const diffBefore = diffOverflow.state;
        expect(() => diffOverflow.update(-1e308)).toThrow();
        expect(diffOverflow.state).toEqual(diffBefore);

        const sumOverflow = UltimateStrengthIndex.default();
        sumOverflow.update(0.0);
        sumOverflow.update(1e308);
        sumOverflow.update(0.0);
        const sumBefore = sumOverflow.state;
        expect(() => sumOverflow.update(1e308)).toThrow();
        expect(sumOverflow.state).toEqual(sumBefore);

        subject.reset();
        const fresh = UltimateStrengthIndex.default();
        expect(subject.state).toEqual(fresh.state);
        expect(subject.isPrimed()).toBeFalse();
        expect(Number.isNaN(subject.value)).toBeTrue();
        for (let barIndex = 0; barIndex < 25; barIndex++) {
            expectCloseOrNaN(
                subject.update(testdata.testInput[barIndex]),
                fresh.update(testdata.testInput[barIndex]),
                EXACT_TOLERANCE,
                `reset[${barIndex}]`,
            );
        }

        for (const badLength of [0, 0.5, 0.999999, -1, Number.NaN, Number.POSITIVE_INFINITY, Number.NEGATIVE_INFINITY]) {
            expect(() => new UltimateStrengthIndex({ length: badLength })).toThrow();
        }
        expect(() => new UltimateStrengthIndex(null as unknown as UltimateStrengthIndexParams)).toThrow();

        const defaultFactory = createIndicator(IndicatorIdentifier.UltimateStrengthIndex, {});
        expect(defaultFactory.metadata().mnemonic).toBe('ulsi(14)');
        const customFactory = createIndicator(IndicatorIdentifier.UltimateStrengthIndex, {
            length: 28.5,
            barComponent: BarComponent.Median,
        });
        expect(customFactory.metadata().mnemonic).toBe('ulsi(28.5, hl/2)');
        for (const badPayload of [
            { unknownKey: 1 },
            { length: null },
            { length: true },
            { length: 0.5 },
            { length: '14' },
        ]) {
            expect(() =>
                createIndicator(
                    IndicatorIdentifier.UltimateStrengthIndex,
                    badPayload as Record<string, unknown>,
                ),
            ).toThrow();
        }
    });
});
