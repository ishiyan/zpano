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
    Trendflex,
    TrendflexOutput,
    TrendflexParams,
    defaultParams,
    trendflexMnemonic,
} from './trendflex';
import * as testdata from './testdata';

const FIXTURE_TOLERANCE = 5e-13;
const EXACT_TOLERANCE = 1e-14;

interface ReferenceCase {
    readonly name: string;
    readonly length: number;
    readonly expected: readonly number[];
}

const REFERENCE_CASES: readonly ReferenceCase[] = [
    { name: 'L20', length: 20, expected: testdata.expectedL20 },
    { name: 'L2', length: 2, expected: testdata.expectedL2 },
    { name: 'L3', length: 3, expected: testdata.expectedL3 },
    { name: 'L5', length: 5, expected: testdata.expectedL5 },
    { name: 'L8', length: 8, expected: testdata.expectedL8 },
    { name: 'L10', length: 10, expected: testdata.expectedL10 },
    { name: 'L14', length: 14, expected: testdata.expectedL14 },
    { name: 'L30', length: 30, expected: testdata.expectedL30 },
    { name: 'L50', length: 50, expected: testdata.expectedL50 },
    { name: 'L126', length: 126, expected: testdata.expectedL126 },
    { name: 'L250', length: 250, expected: testdata.expectedL250 },
    { name: 'L251', length: 251, expected: testdata.expectedL251 },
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
    const scale = Math.max(Math.abs(actual), Math.abs(expected));
    const allowed = Math.max(tolerance, tolerance * scale);
    expect(Math.abs(actual - expected)).withContext(context).toBeLessThanOrEqual(allowed);
}

describe('Trendflex', () => {
    it('matches all 12 reference fixtures across 252 bars', () => {
        expect(testdata.testInput.length).toBe(252);
        for (const refCase of REFERENCE_CASES) {
            expect(refCase.expected.length).toBe(252);
            const indicator = new Trendflex({ length: refCase.length });
            expect(indicator.warmupBars).toBe(refCase.length + 1);
            for (let barIndex = 0; barIndex < 252; barIndex += 1) {
                const got = indicator.update(testdata.testInput[barIndex]);
                expect(indicator.isPrimed())
                    .withContext(`${refCase.name}[${barIndex}] primed`)
                    .toBe(barIndex > refCase.length);
                if (barIndex <= refCase.length) {
                    expect(indicator.state.meanSquare).toBe(0.0);
                } else if (barIndex === refCase.length + 1) {
                    expectCloseOrNaN(Math.abs(got), 5.0, 1e-13, `${refCase.name} first primed`);
                }
                expectCloseOrNaN(
                    got,
                    refCase.expected[barIndex],
                    FIXTURE_TOLERANCE,
                    `${refCase.name}[${barIndex}]`,
                );
            }
        }

        const boundary = new Trendflex({ length: 251 });
        for (const closePrice of testdata.testInput) {
            expect(Number.isNaN(boundary.update(closePrice))).toBeTrue();
        }
        expect(boundary.isPrimed()).toBeFalse();
        expect(Number.isFinite(boundary.update(testdata.testInput[251]))).toBeTrue();
        expect(boundary.isPrimed()).toBeTrue();
    });

    it('exposes expected metadata, descriptor, and component mnemonics', () => {
        const indicator = Trendflex.default();
        const meta = indicator.metadata();
        expect(meta.identifier).toBe(IndicatorIdentifier.Trendflex);
        expect(meta.mnemonic).toBe('trfl(20)');
        expect(meta.description).toBe('Trendflex trfl(20)');
        expect(meta.outputs.length).toBe(1);
        expect(meta.outputs[0].kind).toBe(TrendflexOutput.Value);
        expect(meta.outputs[0].shape).toBe(Shape.Scalar);
        expect(meta.outputs[0].mnemonic).toBe('trfl(20)');
        expect(meta.outputs[0].description).toBe('Trendflex trfl(20)');

        const descriptor = descriptorOf(IndicatorIdentifier.Trendflex);
        expect(descriptor).toBeDefined();
        expect(descriptor!.family).toBe('John Ehlers');
        expect(descriptor!.adaptivity).toBe(Adaptivity.Static);
        expect(descriptor!.inputRequirement).toBe(InputRequirement.ScalarInput);
        expect(descriptor!.volumeUsage).toBe(VolumeUsage.NoVolume);
        expect(descriptor!.outputs.length).toBe(1);
        expect(descriptor!.outputs[0].shape).toBe(Shape.Scalar);
        expect(descriptor!.outputs[0].role).toBe(Role.Oscillator);
        expect(descriptor!.outputs[0].pane).toBe(Pane.Own);

        const mnemonicCases: Array<[TrendflexParams, string]> = [
            [defaultParams(), 'trfl(20)'],
            [{ length: 14, barComponent: BarComponent.Median }, 'trfl(14, hl/2)'],
            [{ length: 14, quoteComponent: QuoteComponent.Bid }, 'trfl(14, b)'],
            [{ length: 14, tradeComponent: TradeComponent.Volume }, 'trfl(14, v)'],
            [
                { length: 14, barComponent: BarComponent.Open, quoteComponent: QuoteComponent.Bid },
                'trfl(14, o, b)',
            ],
            [
                { length: 14, barComponent: BarComponent.High, tradeComponent: TradeComponent.Volume },
                'trfl(14, h, v)',
            ],
            [
                { length: 14, quoteComponent: QuoteComponent.Ask, tradeComponent: TradeComponent.Volume },
                'trfl(14, a, v)',
            ],
        ];
        for (const [params, wantMnemonic] of mnemonicCases) {
            expect(trendflexMnemonic(params)).toBe(wantMnemonic);
            expect(new Trendflex(params).metadata().mnemonic).toBe(wantMnemonic);
        }
    });

    it('routes Bar, Quote, Trade, and Scalar entities consistently', () => {
        const barMedian = new Trendflex({ length: 10, barComponent: BarComponent.Median });
        const directMedian = new Trendflex({ length: 10 });
        const quoteAsk = new Trendflex({ length: 5, quoteComponent: QuoteComponent.Ask });
        const tradeVolume = new Trendflex({ length: 5, tradeComponent: TradeComponent.Volume });
        const scalarClose = new Trendflex({ length: 5 });

        for (let barIndex = 0; barIndex < 40; barIndex += 1) {
            const stamp = new Date(Date.UTC(2026, 0, 1 + barIndex));
            const barEntity = new Bar();
            barEntity.time = stamp;
            barEntity.open = testdata.testOpen[barIndex];
            barEntity.high = testdata.testHigh[barIndex];
            barEntity.low = testdata.testLow[barIndex];
            barEntity.close = testdata.testInput[barIndex];
            barEntity.volume = 1000 + barIndex;

            const barOut = barMedian.updateBar(barEntity)[0] as Scalar;
            const directOut = directMedian.update(barEntity.median());
            expectCloseOrNaN(barOut.value, directOut, EXACT_TOLERANCE, `bar[${barIndex}]`);

            const closePrice = testdata.testInput[barIndex];
            const quoteEntity = new Quote();
            quoteEntity.time = stamp;
            quoteEntity.bidPrice = closePrice - 0.5;
            quoteEntity.askPrice = closePrice;
            quoteEntity.bidSize = 10;
            quoteEntity.askSize = 10;

            const tradeEntity = new Trade();
            tradeEntity.time = stamp;
            tradeEntity.price = 100.0;
            tradeEntity.volume = closePrice;

            const scalarEntity = new Scalar();
            scalarEntity.time = stamp;
            scalarEntity.value = closePrice;

            const quoteOut = quoteAsk.updateQuote(quoteEntity)[0] as Scalar;
            const tradeOut = tradeVolume.updateTrade(tradeEntity)[0] as Scalar;
            const scalarOut = scalarClose.updateScalar(scalarEntity)[0] as Scalar;

            expectCloseOrNaN(quoteOut.value, scalarOut.value, EXACT_TOLERANCE, `quote[${barIndex}]`);
            expectCloseOrNaN(tradeOut.value, scalarOut.value, EXACT_TOLERANCE, `trade[${barIndex}]`);
        }
    });

    it('preserves linear trend retention and scale/sign equivariance', () => {
        const ramp = new Trendflex({ length: 20 });
        let settled = Number.NaN;
        for (let step = 0; step < 300; step += 1) {
            settled = ramp.update(100.0 + 2.0 * step);
        }
        expectCloseOrNaN(ramp.state.rawAverage, 21.0, 1e-11, 'ramp rawAverage');
        expectCloseOrNaN(settled, 1.0, 1e-4, 'ramp settled');

        const baseIndicator = new Trendflex({ length: 20 });
        const baseline = testdata.testInput.map((price) => baseIndicator.update(price));
        for (const factor of [8.0, 0.5, -1.0]) {
            const scaled = new Trendflex({ length: 20 });
            const sign = factor > 0.0 ? 1.0 : -1.0;
            for (let barIndex = 0; barIndex < testdata.testInput.length; barIndex += 1) {
                expectCloseOrNaN(
                    scaled.update(factor * testdata.testInput[barIndex]),
                    sign * baseline[barIndex],
                    EXACT_TOLERANCE,
                    `scale[${factor}][${barIndex}]`,
                );
            }
        }
    });

    it('handles reset, NaN skips, overflow rejection, zero-MS guard, and factory validation', () => {
        const indicator = new Trendflex({ length: 10 });
        for (let barIndex = 0; barIndex < testdata.testInput.length; barIndex += 1) {
            if (barIndex === 0 || barIndex === 2 || barIndex === 11 || barIndex === 50) {
                const beforeSeen = indicator.samplesSeen;
                expect(Number.isNaN(indicator.update(Number.NaN))).toBeTrue();
                expect(indicator.samplesSeen).toBe(beforeSeen);
            }
            expectCloseOrNaN(
                indicator.update(testdata.testInput[barIndex]),
                testdata.expectedL10[barIndex],
                FIXTURE_TOLERANCE,
                `nan-skip[${barIndex}]`,
            );
        }

        expect(() => indicator.update(Number.POSITIVE_INFINITY)).toThrow();
        expect(() => indicator.update(Number.NEGATIVE_INFINITY)).toThrow();

        const overflowProbe = new Trendflex({ length: 2 });
        overflowProbe.update(1e308);
        expect(() => overflowProbe.update(1e308)).toThrow();
        expect(overflowProbe.samplesSeen).toBe(1);

        indicator.reset();
        expect(indicator.isPrimed()).toBeFalse();
        expect(indicator.samplesSeen).toBe(0);
        for (let barIndex = 0; barIndex < testdata.testInput.length; barIndex += 1) {
            expectCloseOrNaN(
                indicator.update(testdata.testInput[barIndex]),
                testdata.expectedL10[barIndex],
                FIXTURE_TOLERANCE,
                `reset[${barIndex}]`,
            );
        }

        const zeroStream = new Trendflex({ length: 2 });
        expect(Number.isNaN(zeroStream.update(0.0))).toBeTrue();
        expect(Number.isNaN(zeroStream.update(0.0))).toBeTrue();
        expect(Number.isNaN(zeroStream.update(0.0))).toBeTrue();
        expect(zeroStream.update(0.0)).toBe(0.0);
        (zeroStream as any).lastOutput = 1.25;
        expect(zeroStream.update(0.0)).toBe(1.25);

        const unitLength = new Trendflex({ length: 1 });
        expect(unitLength.warmupBars).toBe(2);
        expect(Number.isNaN(unitLength.update(10.0))).toBeTrue();
        expect(Number.isNaN(unitLength.update(12.0))).toBeTrue();
        expectCloseOrNaN(unitLength.update(15.0), 5.0, 1e-13, 'length=1 first primed');

        const defaultViaFactory = createIndicator(IndicatorIdentifier.Trendflex, {});
        expect(defaultViaFactory.metadata().mnemonic).toBe('trfl(20)');
        const customViaFactory = createIndicator(IndicatorIdentifier.Trendflex, {
            length: 14,
            barComponent: BarComponent.Median,
        });
        expect(customViaFactory.metadata().mnemonic).toBe('trfl(14, hl/2)');

        for (const badParams of [
            { unknownKey: 1 },
            { length: null },
            { length: 0 },
            { length: -1 },
            { length: 20.5 },
            { length: true },
            { length: Number.MAX_SAFE_INTEGER },
        ]) {
            expect(() => createIndicator(IndicatorIdentifier.Trendflex, badParams as any)).toThrow();
        }
    });
});
