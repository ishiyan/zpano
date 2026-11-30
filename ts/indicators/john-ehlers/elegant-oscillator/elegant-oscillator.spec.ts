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
    ElegantOscillator,
    ElegantOscillatorOutput,
    ElegantOscillatorParams,
    defaultParams,
    elegantOscillatorMnemonic,
    formatNumber,
} from './elegant-oscillator';

const FIXTURE_TOLERANCE = 5e-13;
const EXACT_TOLERANCE = 1e-13;

interface ReferenceCase {
    readonly name: string;
    readonly params: ElegantOscillatorParams;
    readonly expected: readonly number[];
}

const REFERENCE_CASES: readonly ReferenceCase[] = [
    { name: 'BE1', params: { bandEdge: 1 }, expected: testdata.expectedBE1 },
    { name: 'BE2', params: { bandEdge: 2 }, expected: testdata.expectedBE2 },
    { name: 'BE3', params: { bandEdge: 3 }, expected: testdata.expectedBE3 },
    { name: 'BE5', params: { bandEdge: 5 }, expected: testdata.expectedBE5 },
    { name: 'BE8', params: { bandEdge: 8 }, expected: testdata.expectedBE8 },
    { name: 'BE10', params: { bandEdge: 10 }, expected: testdata.expectedBE10 },
    { name: 'BE15', params: { bandEdge: 15 }, expected: testdata.expectedBE15 },
    { name: 'BE20', params: { bandEdge: 20 }, expected: testdata.expectedBE20 },
    { name: 'BE20_5', params: { bandEdge: 20.5 }, expected: testdata.expectedBE20_5 },
    { name: 'BE30', params: { bandEdge: 30 }, expected: testdata.expectedBE30 },
    { name: 'BE50', params: { bandEdge: 50 }, expected: testdata.expectedBE50 },
    { name: 'BE252', params: { bandEdge: 252 }, expected: testdata.expectedBE252 },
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

describe('ElegantOscillator', () => {
    it('matches all 12 reference fixtures across 252 bars', () => {
        expect(testdata.testInput.length).toBe(252);
        for (const reference of REFERENCE_CASES) {
            expect(reference.expected.length).withContext(reference.name).toBe(252);
            const indicator = new ElegantOscillator(reference.params);
            expect(indicator.warmupBars).toBe(51);
            expect(indicator.isPrimed()).toBeFalse();
            expect(Number.isNaN(indicator.value)).toBeTrue();

            for (let barIndex = 0; barIndex < testdata.testInput.length; barIndex++) {
                const price = testdata.testInput[barIndex];
                const actual = indicator.update(price);
                if (barIndex < 51) {
                    expect(indicator.isPrimed())
                        .withContext(`${reference.name}[${barIndex}] unprimed`)
                        .toBeFalse();
                    expect(Number.isNaN(actual))
                        .withContext(`${reference.name}[${barIndex}] startup NaN`)
                        .toBeTrue();
                } else {
                    expect(indicator.isPrimed())
                        .withContext(`${reference.name}[${barIndex}] primed`)
                        .toBeTrue();
                    expect(Number.isFinite(actual)).toBeTrue();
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
                    `${reference.name} value[${barIndex}]`,
                );
            }
            expect(indicator.samplesSeen).toBe(252);
        }
    });

    it('builds mnemonics, metadata, and descriptor properly', () => {
        expect(formatNumber(-0)).toBe('0');
        expect(elegantOscillatorMnemonic()).toBe('elosc(20)');
        expect(elegantOscillatorMnemonic(defaultParams())).toBe('elosc(20)');
        expect(
            elegantOscillatorMnemonic({
                bandEdge: 20,
                barComponent: DefaultBarComponent,
                quoteComponent: DefaultQuoteComponent,
                tradeComponent: DefaultTradeComponent,
            }),
        ).toBe('elosc(20)');
        expect(elegantOscillatorMnemonic({ bandEdge: 20.5 })).toBe('elosc(20.5)');
        expect(
            elegantOscillatorMnemonic({ bandEdge: 30, barComponent: BarComponent.Median }),
        ).toBe('elosc(30, hl/2)');
        expect(
            elegantOscillatorMnemonic({ bandEdge: 30, quoteComponent: QuoteComponent.Bid }),
        ).toBe('elosc(30, b)');
        expect(
            elegantOscillatorMnemonic({ bandEdge: 30, tradeComponent: TradeComponent.Volume }),
        ).toBe('elosc(30, v)');
        expect(
            elegantOscillatorMnemonic({
                bandEdge: 30,
                barComponent: BarComponent.Typical,
                quoteComponent: QuoteComponent.Ask,
            }),
        ).toBe('elosc(30, hlc/3, a)');
        expect(
            elegantOscillatorMnemonic({
                bandEdge: 30,
                barComponent: BarComponent.Open,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('elosc(30, o, v)');
        expect(
            elegantOscillatorMnemonic({
                bandEdge: 30,
                quoteComponent: QuoteComponent.Ask,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('elosc(30, a, v)');
        expect(
            elegantOscillatorMnemonic({
                bandEdge: 30,
                barComponent: BarComponent.Average,
                quoteComponent: QuoteComponent.Ask,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('elosc(30, ohlc/4, a, v)');

        const indicator = ElegantOscillator.default();
        expect(indicator.bandEdge).toBe(20);
        const meta = indicator.metadata();
        expect(meta.identifier).toBe(IndicatorIdentifier.ElegantOscillator);
        expect(meta.mnemonic).toBe('elosc(20)');
        expect(meta.description).toBe('Elegant Oscillator elosc(20)');
        expect(meta.outputs.length).toBe(1);
        expect(meta.outputs[0].kind).toBe(ElegantOscillatorOutput.Value);
        expect(meta.outputs[0].shape).toBe(Shape.Scalar);
        expect(meta.outputs[0].mnemonic).toBe('elosc(20)');
        expect(meta.outputs[0].description).toBe('Elegant Oscillator elosc(20)');

        const descriptor = descriptorOf(IndicatorIdentifier.ElegantOscillator);
        expect(descriptor).toBeDefined();
        expect(descriptor!.family).toBe('John Ehlers');
        expect(descriptor!.adaptivity).toBe(Adaptivity.Static);
        expect(descriptor!.inputRequirement).toBe(InputRequirement.ScalarInput);
        expect(descriptor!.volumeUsage).toBe(VolumeUsage.NoVolume);
        expect(descriptor!.outputs.length).toBe(1);
        expect(descriptor!.outputs[0].role).toBe(Role.Oscillator);
        expect(descriptor!.outputs[0].pane).toBe(Pane.Own);
        expect(descriptor!.outputs[0].shape).toBe(Shape.Scalar);
    });

    it('routes Bar, Scalar, Quote, and Trade entities identically', () => {
        const barOpen = new ElegantOscillator({ bandEdge: 20, barComponent: BarComponent.Open });
        const scalarWrap = ElegantOscillator.default();
        const quoteMid = ElegantOscillator.default();
        const tradePrice = ElegantOscillator.default();

        for (let barIndex = 0; barIndex < 80; barIndex++) {
            const stamp = new Date(Date.UTC(2026, 0, 1 + barIndex));
            const openPrice = testdata.testOpen[barIndex];
            const barEntity = new Bar();
            barEntity.time = stamp;
            barEntity.open = openPrice;
            barEntity.high = testdata.testHigh[barIndex];
            barEntity.low = testdata.testLow[barIndex];
            barEntity.close = testdata.testInput[barIndex];
            barEntity.volume = 1000.0;

            const quoteEntity = new Quote();
            quoteEntity.time = stamp;
            quoteEntity.bidPrice = openPrice - 0.25;
            quoteEntity.askPrice = openPrice + 0.25;
            quoteEntity.bidSize = 10.0;
            quoteEntity.askSize = 10.0;

            const tradeEntity = new Trade();
            tradeEntity.time = stamp;
            tradeEntity.price = openPrice;
            tradeEntity.volume = 5.0;

            const scalarEntity = new Scalar();
            scalarEntity.time = stamp;
            scalarEntity.value = openPrice;

            const barOut = barOpen.updateBar(barEntity)[0] as Scalar;
            const quoteOut = quoteMid.updateQuote(quoteEntity)[0] as Scalar;
            const tradeOut = tradePrice.updateTrade(tradeEntity)[0] as Scalar;
            const scalarOut = scalarWrap.updateScalar(scalarEntity)[0] as Scalar;

            expect(barOut.time.getTime()).toBe(stamp.getTime());
            expectCloseOrNaN(barOut.value, scalarOut.value, EXACT_TOLERANCE, 'bar vs scalar');
            expectCloseOrNaN(quoteOut.value, scalarOut.value, EXACT_TOLERANCE, 'quote vs scalar');
            expectCloseOrNaN(tradeOut.value, scalarOut.value, EXACT_TOLERANCE, 'trade vs scalar');
        }
    });

    it('enforces warmup invariants, symmetries, NaN/Inf/overflow/reset, and factory', () => {
        const angle = (Math.sqrt(2.0) * Math.PI) / 20.0;
        const a1 = Math.exp(-angle);
        const c2 = 2.0 * a1 * Math.cos(angle);
        const c3 = -a1 * a1;
        const c1 = 1.0 - c2 - c3;

        const indicator = ElegantOscillator.default();
        for (let barIndex = 0; barIndex < testdata.testInput.length; barIndex++) {
            const out = indicator.update(testdata.testInput[barIndex]);
            const state = indicator.state;
            if (barIndex < 2) {
                expect(Number.isNaN(state.derivative)).toBeTrue();
            } else {
                expectCloseOrNaN(
                    state.derivative,
                    testdata.testInput[barIndex] - testdata.testInput[barIndex - 2],
                    EXACT_TOLERANCE,
                    'derivative',
                );
            }
            if (barIndex < 51) {
                expect(Number.isNaN(out)).toBeTrue();
                expect(state.inverseFisher).toBe(0.0);
                expect(state.superSmoother).toBe(0.0);
            } else {
                if (barIndex === 51) {
                    expectCloseOrNaN(
                        out,
                        (c1 * state.inverseFisher) / 2.0,
                        EXACT_TOLERANCE,
                        'bar 51 smoother',
                    );
                }
                expect(Math.abs(state.normalizedDerivative)).toBeLessThanOrEqual(
                    Math.sqrt(50.0) + 1e-14,
                );
                expectCloseOrNaN(
                    state.inverseFisher,
                    Math.tanh(state.normalizedDerivative),
                    1e-14,
                    'tanh identity',
                );
            }
        }

        const flatInd = ElegantOscillator.default();
        for (let step = 0; step < 120; step++) {
            const out = flatInd.update(100.0);
            if (step < 51) {
                expect(Number.isNaN(out)).toBeTrue();
            } else {
                expect(out).toBe(0.0);
            }
        }

        const lastClose = testdata.testInput[testdata.testInput.length - 1];
        for (let step = 0; step < 52; step++) {
            indicator.update(lastClose);
        }
        expect(indicator.state.rms).toBe(0.0);
        expect(indicator.state.normalizedDerivative).toBe(0.0);
        expect(indicator.state.inverseFisher).toBe(0.0);
        const priorSs1 = indicator.state.ss1;
        const priorSs2 = indicator.state.ss2;
        expectCloseOrNaN(
            indicator.update(lastClose),
            c2 * priorSs1 + c3 * priorSs2,
            EXACT_TOLERANCE,
            'flat decay',
        );

        const baseInd = ElegantOscillator.default();
        const shiftedInd = ElegantOscillator.default();
        const scaledInd = ElegantOscillator.default();
        const negatedInd = ElegantOscillator.default();
        for (let barIndex = 0; barIndex < testdata.testInput.length; barIndex++) {
            const price = testdata.testInput[barIndex];
            const baseOut = baseInd.update(price);
            const shiftedOut = shiftedInd.update(price + 128.0);
            const scaledOut = scaledInd.update(8.0 * price);
            const negatedOut = negatedInd.update(-price);
            expectCloseOrNaN(shiftedOut, baseOut, 1e-11, `shift[${barIndex}]`);
            expectCloseOrNaN(scaledOut, baseOut, 1e-11, `scale[${barIndex}]`);
            expectCloseOrNaN(negatedOut, -baseOut, EXACT_TOLERANCE, `negated[${barIndex}]`);
        }

        const subject = ElegantOscillator.default();
        const clean = ElegantOscillator.default();
        for (let barIndex = 0; barIndex < 80; barIndex++) {
            if (barIndex === 0 || barIndex === 2 || barIndex === 51 || barIndex === 60) {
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
        for (const invalidSample of [
            Number.POSITIVE_INFINITY,
            Number.NEGATIVE_INFINITY,
            true,
            '100',
        ]) {
            expect(() => subject.update(invalidSample as unknown as number)).toThrow();
            expect(subject.state).toEqual(snapshot);
        }

        const diffOverflow = ElegantOscillator.default();
        diffOverflow.update(1e308);
        diffOverflow.update(0.0);
        const diffBefore = diffOverflow.state;
        expect(() => diffOverflow.update(-1e308)).toThrow();
        expect(diffOverflow.state).toEqual(diffBefore);

        const squareOverflow = ElegantOscillator.default();
        squareOverflow.update(1e200);
        squareOverflow.update(0.0);
        const squareBefore = squareOverflow.state;
        expect(() => squareOverflow.update(0.0)).toThrow();
        expect(squareOverflow.state).toEqual(squareBefore);

        subject.reset();
        const fresh = ElegantOscillator.default();
        expect(subject.state).toEqual(fresh.state);
        expect(subject.isPrimed()).toBeFalse();
        expect(Number.isNaN(subject.value)).toBeTrue();
        for (let barIndex = 0; barIndex < 60; barIndex++) {
            expectCloseOrNaN(
                subject.update(testdata.testInput[barIndex]),
                fresh.update(testdata.testInput[barIndex]),
                EXACT_TOLERANCE,
                `reset[${barIndex}]`,
            );
        }

        for (const badBandEdge of [
            0,
            0.999999,
            -10,
            Number.NaN,
            Number.POSITIVE_INFINITY,
            Number.NEGATIVE_INFINITY,
        ]) {
            expect(() => new ElegantOscillator({ bandEdge: badBandEdge })).toThrow();
        }
        expect(() => new ElegantOscillator(null as unknown as ElegantOscillatorParams)).toThrow();

        const defaultFactory = createIndicator(IndicatorIdentifier.ElegantOscillator, {});
        expect(defaultFactory.metadata().mnemonic).toBe('elosc(20)');
        const customFactory = createIndicator(IndicatorIdentifier.ElegantOscillator, {
            bandEdge: 20.5,
            barComponent: BarComponent.Median,
        });
        expect(customFactory.metadata().mnemonic).toBe('elosc(20.5, hl/2)');
        for (const badPayload of [
            { bandEdge: null },
            { bandEdge: 0.5 },
            { bandEdge: true },
            { bandEdge: '20' },
            { unknownField: 1 },
        ]) {
            expect(() =>
                createIndicator(
                    IndicatorIdentifier.ElegantOscillator,
                    badPayload as unknown as Record<string, unknown>,
                ),
            ).toThrow();
        }
    });
});
