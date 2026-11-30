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
    CyberneticOscillator,
    CyberneticOscillatorOutput,
    CyberneticOscillatorParams,
    cyberneticOscillatorMnemonic,
    defaultParams,
    formatNumber,
} from './cybernetic-oscillator';

const FIXTURE_TOLERANCE = 5e-13;
const EXACT_TOLERANCE = 1e-13;

interface ReferenceCase {
    readonly name: string;
    readonly params: CyberneticOscillatorParams;
    readonly expected: readonly number[];
}

const REFERENCE_CASES: readonly ReferenceCase[] = [
    { name: 'HP30_LP20', params: { highpassLength: 30, lowpassLength: 20 }, expected: testdata.expectedHP30_LP20 },
    { name: 'HP250_LP20', params: { highpassLength: 250, lowpassLength: 20 }, expected: testdata.expectedHP250_LP20 },
    { name: 'HP55_LP20', params: { highpassLength: 55, lowpassLength: 20 }, expected: testdata.expectedHP55_LP20 },
    { name: 'HP156_LP20', params: { highpassLength: 156, lowpassLength: 20 }, expected: testdata.expectedHP156_LP20 },
    { name: 'HP1_LP1', params: { highpassLength: 1, lowpassLength: 1 }, expected: testdata.expectedHP1_LP1 },
    { name: 'HP3_LP2', params: { highpassLength: 3, lowpassLength: 2 }, expected: testdata.expectedHP3_LP2 },
    { name: 'HP12_LP8', params: { highpassLength: 12, lowpassLength: 8 }, expected: testdata.expectedHP12_LP8 },
    { name: 'HP15_LP10', params: { highpassLength: 15, lowpassLength: 10 }, expected: testdata.expectedHP15_LP10 },
    { name: 'HP20_LP14', params: { highpassLength: 20, lowpassLength: 14 }, expected: testdata.expectedHP20_LP14 },
    { name: 'HP28_LP20', params: { highpassLength: 28, lowpassLength: 20 }, expected: testdata.expectedHP28_LP20 },
    { name: 'HP30_5_LP20', params: { highpassLength: 30.5, lowpassLength: 20 }, expected: testdata.expectedHP30_5_LP20 },
    { name: 'HP30_LP20_5', params: { highpassLength: 30, lowpassLength: 20.5 }, expected: testdata.expectedHP30_LP20_5 },
    { name: 'HP60_LP40', params: { highpassLength: 60, lowpassLength: 40 }, expected: testdata.expectedHP60_LP40 },
    { name: 'HP150_LP100', params: { highpassLength: 150, lowpassLength: 100 }, expected: testdata.expectedHP150_LP100 },
    { name: 'HP252_LP180', params: { highpassLength: 252, lowpassLength: 180 }, expected: testdata.expectedHP252_LP180 },
    { name: 'HP500_LP20', params: { highpassLength: 500, lowpassLength: 20 }, expected: testdata.expectedHP500_LP20 },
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

describe('CyberneticOscillator', () => {
    it('matches all 16 reference fixtures across 252 bars', () => {
        expect(testdata.testInput.length).toBe(252);
        for (const reference of REFERENCE_CASES) {
            expect(reference.expected.length).withContext(reference.name).toBe(252);
            const indicator = new CyberneticOscillator(reference.params);
            expect(indicator.warmupBars).toBe(99);
            expect(indicator.isPrimed()).toBeFalse();
            expect(Number.isNaN(indicator.value)).toBeTrue();
            expect(Number.isNaN(indicator.rms)).toBeTrue();

            for (let barIndex = 0; barIndex < testdata.testInput.length; barIndex++) {
                const price = testdata.testInput[barIndex];
                const actual = indicator.update(price);
                expect(indicator.samplesSeen).toBe(barIndex + 1);
                if (barIndex < 3) {
                    expect(indicator.highpass).toBe(0);
                    expect(indicator.smoothed).toBe(0);
                }
                if (barIndex < 99) {
                    expect(indicator.isPrimed())
                        .withContext(`${reference.name}[${barIndex}] unprimed`)
                        .toBeFalse();
                    expect(Number.isNaN(actual))
                        .withContext(`${reference.name}[${barIndex}] startup NaN`)
                        .toBeTrue();
                    expect(Number.isNaN(indicator.rms)).toBeTrue();
                } else {
                    expect(indicator.isPrimed())
                        .withContext(`${reference.name}[${barIndex}] primed`)
                        .toBeTrue();
                    expect(Number.isFinite(actual)).toBeTrue();
                    expect(Number.isFinite(indicator.rms)).toBeTrue();
                }
                expectCloseOrNaN(
                    actual,
                    reference.expected[barIndex],
                    FIXTURE_TOLERANCE,
                    `${reference.name}[${barIndex}]`,
                );
                expectCloseOrNaN(
                    indicator.value,
                    reference.expected[barIndex],
                    FIXTURE_TOLERANCE,
                    `${reference.name}.value[${barIndex}]`,
                );
            }
        }
    });

    it('builds mnemonics, metadata, and descriptor accurately', () => {
        expect(formatNumber(-0)).toBe('0');
        expect(cyberneticOscillatorMnemonic()).toBe('cyosc(30, 20)');
        expect(cyberneticOscillatorMnemonic(defaultParams())).toBe('cyosc(30, 20)');
        expect(
            cyberneticOscillatorMnemonic({
                highpassLength: 30,
                lowpassLength: 20,
                barComponent: DefaultBarComponent,
                quoteComponent: DefaultQuoteComponent,
                tradeComponent: DefaultTradeComponent,
            }),
        ).toBe('cyosc(30, 20)');
        expect(
            cyberneticOscillatorMnemonic({ highpassLength: 30.5, lowpassLength: 20.5 }),
        ).toBe('cyosc(30.5, 20.5)');
        expect(
            cyberneticOscillatorMnemonic({ barComponent: BarComponent.Median }),
        ).toBe('cyosc(30, 20, hl/2)');
        expect(
            cyberneticOscillatorMnemonic({ quoteComponent: QuoteComponent.Bid }),
        ).toBe('cyosc(30, 20, b)');
        expect(
            cyberneticOscillatorMnemonic({ tradeComponent: TradeComponent.Volume }),
        ).toBe('cyosc(30, 20, v)');
        expect(
            cyberneticOscillatorMnemonic({
                highpassLength: 55,
                lowpassLength: 20,
                barComponent: BarComponent.Typical,
                quoteComponent: QuoteComponent.Ask,
            }),
        ).toBe('cyosc(55, 20, hlc/3, a)');
        expect(
            cyberneticOscillatorMnemonic({
                highpassLength: 55,
                lowpassLength: 20,
                barComponent: BarComponent.Open,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('cyosc(55, 20, o, v)');
        expect(
            cyberneticOscillatorMnemonic({
                highpassLength: 55,
                lowpassLength: 20,
                quoteComponent: QuoteComponent.Ask,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('cyosc(55, 20, a, v)');
        expect(
            cyberneticOscillatorMnemonic({
                highpassLength: 55,
                lowpassLength: 20,
                barComponent: BarComponent.Weighted,
                quoteComponent: QuoteComponent.SpreadBp,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('cyosc(55, 20, hlcc/4, spread bp, v)');

        const indicator = CyberneticOscillator.default();
        const meta = indicator.metadata();
        expect(meta.identifier).toBe(IndicatorIdentifier.CyberneticOscillator);
        expect(meta.mnemonic).toBe('cyosc(30, 20)');
        expect(meta.description).toBe('Cybernetic Oscillator cyosc(30, 20)');
        expect(meta.outputs.length).toBe(1);
        expect(meta.outputs[CyberneticOscillatorOutput.Value].kind).toBe(0);
        expect(meta.outputs[CyberneticOscillatorOutput.Value].shape).toBe(Shape.Scalar);
        expect(meta.outputs[CyberneticOscillatorOutput.Value].mnemonic).toBe('cyosc(30, 20)');

        const descriptor = descriptorOf(IndicatorIdentifier.CyberneticOscillator);
        expect(descriptor).toBeDefined();
        expect(descriptor!.family).toBe('John Ehlers');
        expect(descriptor!.adaptivity).toBe(Adaptivity.Static);
        expect(descriptor!.inputRequirement).toBe(InputRequirement.ScalarInput);
        expect(descriptor!.volumeUsage).toBe(VolumeUsage.NoVolume);
        expect(descriptor!.outputs[0].role).toBe(Role.Oscillator);
        expect(descriptor!.outputs[0].pane).toBe(Pane.Own);
    });

    it('routes Bar, Quote, Trade, and Scalar entities identically', () => {
        const closeInd = CyberneticOscillator.default();
        const medianInd = new CyberneticOscillator({ barComponent: BarComponent.Median });
        const medianScalarInd = CyberneticOscillator.default();
        const quoteInd = new CyberneticOscillator({ quoteComponent: QuoteComponent.Ask });
        const tradeInd = new CyberneticOscillator({ tradeComponent: TradeComponent.Price });
        const scalarInd = CyberneticOscillator.default();

        for (let barIndex = 0; barIndex < testdata.testInput.length; barIndex++) {
            const stamp = new Date(Date.UTC(2025, 0, 1 + barIndex));
            const barSample = new Bar();
            barSample.time = stamp;
            barSample.open = testdata.testOpen[barIndex];
            barSample.high = testdata.testHigh[barIndex];
            barSample.low = testdata.testLow[barIndex];
            barSample.close = testdata.testInput[barIndex];
            barSample.volume = 1000 + barIndex;

            const barOut = closeInd.updateBar(barSample)[CyberneticOscillatorOutput.Value] as Scalar;
            expect(barOut.time.getTime()).toBe(stamp.getTime());
            expectCloseOrNaN(
                barOut.value,
                testdata.expectedHP30_LP20[barIndex],
                FIXTURE_TOLERANCE,
                `bar[${barIndex}]`,
            );

            const medianOut = medianInd.updateBar(barSample)[0] as Scalar;
            expectCloseOrNaN(
                medianOut.value,
                medianScalarInd.update(barSample.median()),
                EXACT_TOLERANCE,
                `median[${barIndex}]`,
            );

            const quoteSample = new Quote();
            quoteSample.time = stamp;
            quoteSample.bidPrice = testdata.testLow[barIndex];
            quoteSample.askPrice = testdata.testInput[barIndex];
            quoteSample.bidSize = 10;
            quoteSample.askSize = 20;
            const quoteOut = quoteInd.updateQuote(quoteSample)[0] as Scalar;
            expectCloseOrNaN(
                quoteOut.value,
                testdata.expectedHP30_LP20[barIndex],
                FIXTURE_TOLERANCE,
                `quote[${barIndex}]`,
            );

            const tradeSample = new Trade();
            tradeSample.time = stamp;
            tradeSample.price = testdata.testInput[barIndex];
            tradeSample.volume = 25;
            const tradeOut = tradeInd.updateTrade(tradeSample)[0] as Scalar;
            expectCloseOrNaN(
                tradeOut.value,
                testdata.expectedHP30_LP20[barIndex],
                FIXTURE_TOLERANCE,
                `trade[${barIndex}]`,
            );

            const scalarSample = new Scalar();
            scalarSample.time = stamp;
            scalarSample.value = testdata.testInput[barIndex];
            const scalarOut = scalarInd.updateScalar(scalarSample)[0] as Scalar;
            expectCloseOrNaN(
                scalarOut.value,
                testdata.expectedHP30_LP20[barIndex],
                FIXTURE_TOLERANCE,
                `scalar[${barIndex}]`,
            );
        }
    });

    it('preserves algebraic invariants, NaN skip, rollback on overflow, reset, and factory validation', () => {
        const flatInd = CyberneticOscillator.default();
        for (let step = 0; step < 120; step++) {
            const flatOut = flatInd.update(100.0);
            if (step < 99) {
                expect(Number.isNaN(flatOut)).toBeTrue();
            } else {
                expect(flatOut).toBe(0);
                expect(flatInd.rms).toBe(0);
            }
        }

        const baseInd = CyberneticOscillator.default();
        const shiftedInd = CyberneticOscillator.default();
        const scaledInd = CyberneticOscillator.default();
        const negatedInd = CyberneticOscillator.default();
        for (let barIndex = 0; barIndex < testdata.testInput.length; barIndex++) {
            const price = testdata.testInput[barIndex];
            const baseOut = baseInd.update(price);
            const shiftedOut = shiftedInd.update(price + 128);
            const scaledOut = scaledInd.update(8 * price);
            const negatedOut = negatedInd.update(-price);
            expectCloseOrNaN(shiftedOut, baseOut, 1e-10, `shift[${barIndex}]`);
            expectCloseOrNaN(scaledOut, baseOut, 1e-11, `scale[${barIndex}]`);
            expectCloseOrNaN(negatedOut, -baseOut, EXACT_TOLERANCE, `neg[${barIndex}]`);
        }

        const subject = CyberneticOscillator.default();
        const clean = CyberneticOscillator.default();
        for (let barIndex = 0; barIndex < 120; barIndex++) {
            if (barIndex === 0 || barIndex === 2 || barIndex === 50 || barIndex === 99 || barIndex === 105) {
                const beforeState = subject.state;
                const nanOut = subject.update(Number.NaN);
                expect(Number.isNaN(nanOut)).toBeTrue();
                expect(subject.state).toEqual(beforeState);
            }
            expectCloseOrNaN(
                subject.update(testdata.testInput[barIndex]),
                clean.update(testdata.testInput[barIndex]),
                EXACT_TOLERANCE,
                `nanSkip[${barIndex}]`,
            );
        }

        const snapshot = subject.state;
        for (const badSample of [Number.POSITIVE_INFINITY, Number.NEGATIVE_INFINITY, '100' as unknown as number]) {
            expect(() => subject.update(badSample)).toThrow();
            expect(subject.state).toEqual(snapshot);
        }

        const hpOverflow = CyberneticOscillator.default();
        hpOverflow.update(0);
        hpOverflow.update(0);
        hpOverflow.update(-1e308);
        const hpBefore = hpOverflow.state;
        expect(() => hpOverflow.update(1e308)).toThrow();
        expect(hpOverflow.state).toEqual(hpBefore);

        const squareOverflow = CyberneticOscillator.default();
        squareOverflow.update(0);
        squareOverflow.update(0);
        squareOverflow.update(0);
        const squareBefore = squareOverflow.state;
        expect(() => squareOverflow.update(1e200)).toThrow();
        expect(squareOverflow.state).toEqual(squareBefore);

        subject.reset();
        const fresh = CyberneticOscillator.default();
        expect(subject.state).toEqual(fresh.state);
        expect(subject.isPrimed()).toBeFalse();
        expect(Number.isNaN(subject.value)).toBeTrue();

        for (const badParams of [
            { highpassLength: 0 },
            { highpassLength: 0.999999 },
            { highpassLength: -5 },
            { highpassLength: Number.NaN },
            { highpassLength: Number.POSITIVE_INFINITY },
            { lowpassLength: 0 },
            { lowpassLength: 0.5 },
            { lowpassLength: Number.NaN },
            { lowpassLength: Number.NEGATIVE_INFINITY },
        ]) {
            expect(() => new CyberneticOscillator(badParams)).toThrow();
        }

        const defaultFactory = createIndicator(IndicatorIdentifier.CyberneticOscillator, {});
        expect(defaultFactory.metadata().mnemonic).toBe('cyosc(30, 20)');

        const customFactory = createIndicator(IndicatorIdentifier.CyberneticOscillator, {
            highpassLength: 30.5,
            lowpassLength: 20.5,
            barComponent: BarComponent.Median,
        });
        expect(customFactory.metadata().mnemonic).toBe('cyosc(30.5, 20.5, hl/2)');

        for (const badPayload of [
            { unknownKey: 1 },
            { highpassLength: null },
            { lowpassLength: null },
            { highpassLength: 0.5 },
            { lowpassLength: 0 },
            { highpassLength: '30' },
        ]) {
            expect(() =>
                createIndicator(
                    IndicatorIdentifier.CyberneticOscillator,
                    badPayload as unknown as Record<string, unknown>,
                ),
            ).toThrow();
        }
    });
});
