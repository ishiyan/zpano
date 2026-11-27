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
    Decycler,
    DecyclerOutput,
    DecyclerParams,
    decyclerMnemonic,
    defaultParams,
    formatNumber,
} from './decycler';
import * as testdata from './testdata';

const FIXTURE_TOLERANCE = 5e-12;
const EXACT_TOLERANCE = 1e-12;

interface ReferenceCase {
    readonly name: string;
    readonly params: DecyclerParams;
    readonly expected: readonly number[];
}

const REFERENCE_CASES: readonly ReferenceCase[] = [
    { name: 'C60', params: { cutoff: 60 }, expected: testdata.expectedC60_VALUE },
    { name: 'C30', params: { cutoff: 30 }, expected: testdata.expectedC30_VALUE },
    { name: 'C5', params: { cutoff: 5 }, expected: testdata.expectedC5_VALUE },
    { name: 'C6', params: { cutoff: 6 }, expected: testdata.expectedC6_VALUE },
    { name: 'C10', params: { cutoff: 10 }, expected: testdata.expectedC10_VALUE },
    { name: 'C20', params: { cutoff: 20 }, expected: testdata.expectedC20_VALUE },
    { name: 'C40', params: { cutoff: 40 }, expected: testdata.expectedC40_VALUE },
    { name: 'C60_5', params: { cutoff: 60.5 }, expected: testdata.expectedC60_5_VALUE },
    { name: 'C80', params: { cutoff: 80 }, expected: testdata.expectedC80_VALUE },
    { name: 'C120', params: { cutoff: 120 }, expected: testdata.expectedC120_VALUE },
    { name: 'C252', params: { cutoff: 252 }, expected: testdata.expectedC252_VALUE },
    { name: 'C500', params: { cutoff: 500 }, expected: testdata.expectedC500_VALUE },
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

describe('Decycler', () => {
    it('matches all 12 reference fixtures across 252 bars', () => {
        expect(testdata.testInput.length).toBe(252);
        for (const rc of REFERENCE_CASES) {
            expect(rc.expected.length).withContext(rc.name).toBe(252);
            const indicator = new Decycler(rc.params);
            expect(indicator.warmupBars).toBe(1);
            expect(indicator.isPrimed()).toBeFalse();

            for (let i = 0; i < testdata.testInput.length; i++) {
                const actual = indicator.update(testdata.testInput[i]);
                expect(indicator.isPrimed()).withContext(`${rc.name}[${i}] primed`).toBe(i >= 1);
                if (i === 0) {
                    expect(Number.isNaN(rc.expected[i])).toBeTrue();
                }
                expectCloseOrNaN(actual, rc.expected[i], FIXTURE_TOLERANCE, `${rc.name}[${i}]`);
            }
            expect(indicator.samplesSeen).toBe(252);
        }
    });

    it('builds mnemonics, metadata, and descriptor properly', () => {
        expect(formatNumber(-0)).toBe('0');
        expect(decyclerMnemonic(defaultParams())).toBe('dccl(60)');
        expect(
            decyclerMnemonic({
                cutoff: 60,
                barComponent: DefaultBarComponent,
                quoteComponent: DefaultQuoteComponent,
                tradeComponent: DefaultTradeComponent,
            }),
        ).toBe('dccl(60)');
        expect(decyclerMnemonic({ cutoff: 60.5 })).toBe('dccl(60.5)');
        expect(decyclerMnemonic({ cutoff: 30, barComponent: BarComponent.Median })).toBe(
            'dccl(30, hl/2)',
        );
        expect(decyclerMnemonic({ cutoff: 30, quoteComponent: QuoteComponent.Bid })).toBe(
            'dccl(30, b)',
        );
        expect(decyclerMnemonic({ cutoff: 30, tradeComponent: TradeComponent.Volume })).toBe(
            'dccl(30, v)',
        );
        expect(
            decyclerMnemonic({
                cutoff: 30,
                barComponent: BarComponent.Typical,
                quoteComponent: QuoteComponent.Ask,
            }),
        ).toBe('dccl(30, hlc/3, a)');
        expect(
            decyclerMnemonic({
                cutoff: 30,
                barComponent: BarComponent.Open,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('dccl(30, o, v)');
        expect(
            decyclerMnemonic({
                cutoff: 30,
                quoteComponent: QuoteComponent.Weighted,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('dccl(30, (bbs+aas)/(bs+as), v)');

        const indicator = Decycler.default();
        const meta = indicator.metadata();
        expect(meta.identifier).toBe(IndicatorIdentifier.Decycler);
        expect(meta.mnemonic).toBe('dccl(60)');
        expect(meta.description).toBe('Decycler dccl(60)');
        expect(meta.outputs.length).toBe(1);
        expect(meta.outputs[0].kind).toBe(DecyclerOutput.Value);
        expect(meta.outputs[0].shape).toBe(Shape.Scalar);
        expect(meta.outputs[0].mnemonic).toBe('dccl(60)');
        expect(meta.outputs[0].description).toBe('Decycler dccl(60)');

        const descriptor = descriptorOf(IndicatorIdentifier.Decycler);
        expect(descriptor).toBeDefined();
        expect(descriptor!.family).toBe('John Ehlers');
        expect(descriptor!.adaptivity).toBe(Adaptivity.Static);
        expect(descriptor!.inputRequirement).toBe(InputRequirement.ScalarInput);
        expect(descriptor!.volumeUsage).toBe(VolumeUsage.NoVolume);
        expect(descriptor!.outputs.length).toBe(1);
        expect(descriptor!.outputs[0].role).toBe(Role.Smoother);
        expect(descriptor!.outputs[0].pane).toBe(Pane.Price);
        expect(descriptor!.outputs[0].shape).toBe(Shape.Scalar);
    });

    it('routes Bar, Quote, Trade, and Scalar entities identically', () => {
        const barOpen = new Decycler({ barComponent: BarComponent.Open });
        const scalarDirect = Decycler.default();
        const quoteMid = Decycler.default();
        const tradePrice = Decycler.default();

        for (let i = 0; i < 30; i++) {
            const timestamp = new Date(Date.UTC(2026, 0, 1 + i));
            const openPrice = testdata.testOpen[i];

            const bar = new Bar();
            bar.time = timestamp;
            bar.open = openPrice;
            bar.high = testdata.testHigh[i];
            bar.low = testdata.testLow[i];
            bar.close = testdata.testInput[i];
            bar.volume = 1000;

            const scalar = new Scalar();
            scalar.time = timestamp;
            scalar.value = openPrice;

            const quote = new Quote();
            quote.time = timestamp;
            quote.bidPrice = openPrice - 1.0;
            quote.askPrice = openPrice + 1.0;
            quote.bidSize = 10;
            quote.askSize = 10;

            const trade = new Trade();
            trade.time = timestamp;
            trade.price = openPrice;
            trade.volume = 25;

            const barOut = barOpen.updateBar(bar)[0] as Scalar;
            const scalarOut = scalarDirect.updateScalar(scalar)[0] as Scalar;
            const quoteOut = quoteMid.updateQuote(quote)[0] as Scalar;
            const tradeOut = tradePrice.updateTrade(trade)[0] as Scalar;

            expectCloseOrNaN(barOut.value, scalarOut.value, EXACT_TOLERANCE, `bar[${i}]`);
            expectCloseOrNaN(quoteOut.value, scalarOut.value, EXACT_TOLERANCE, `quote[${i}]`);
            expectCloseOrNaN(tradeOut.value, scalarOut.value, EXACT_TOLERANCE, `trade[${i}]`);
        }
    });

    it('satisfies impulse response, DC gain, scale equivariance, NaN, overflow, reset, and factory validation', () => {
        const impulseInd = new Decycler({ cutoff: 30 });
        const angle = (2.0 * Math.PI) / 30.0;
        const alphaValue = (Math.cos(angle) + Math.sin(angle) - 1.0) / Math.cos(angle);
        const pole = 1.0 - alphaValue;
        for (let i = 0; i < 100; i++) {
            impulseInd.update(i === 0 ? 1.0 : 0.0);
            const expected =
                i === 0
                    ? alphaValue / 2.0
                    : (alphaValue / 2.0) * (1.0 + pole) * Math.pow(pole, i - 1);
            expectCloseOrNaN(impulseInd.state.value, expected, EXACT_TOLERANCE, `impulse[${i}]`);
        }
        let lastOut = Number.NaN;
        for (let i = 0; i < 1000; i++) {
            lastOut = impulseInd.update(120.0);
        }
        expectCloseOrNaN(lastOut, 120.0, 1e-9, 'dc gain');

        const baseInd = Decycler.default();
        const scaledInd = Decycler.default();
        for (let i = 0; i < testdata.testInput.length; i++) {
            const baseOut = baseInd.update(testdata.testInput[i]);
            const scaledOut = scaledInd.update(8.0 * testdata.testInput[i]);
            expectCloseOrNaN(
                scaledInd.state.value,
                8.0 * baseInd.state.value,
                1e-10,
                `scale state[${i}]`,
            );
            if (Number.isNaN(baseOut)) {
                expect(Number.isNaN(scaledOut)).toBeTrue();
            } else {
                expectCloseOrNaN(scaledOut, 8.0 * baseOut, 1e-10, `scale out[${i}]`);
            }
        }

        const subject = Decycler.default();
        const clean = Decycler.default();
        for (let i = 0; i < 40; i++) {
            if (i === 0 || i === 1 || i === 12) {
                const before = subject.state;
                const nanOut = subject.update(Number.NaN);
                expect(Number.isNaN(nanOut)).toBeTrue();
                expect(subject.state).toEqual(before);
            }
            expectCloseOrNaN(
                subject.update(testdata.testInput[i]),
                clean.update(testdata.testInput[i]),
                EXACT_TOLERANCE,
                `nan skip[${i}]`,
            );
        }

        const snapshot = subject.state;
        expect(() => subject.update(Number.POSITIVE_INFINITY)).toThrow();
        expect(subject.state).toEqual(snapshot);

        const overflowInd = new Decycler({ cutoff: 5 });
        overflowInd.update(1e308);
        const overflowBefore = overflowInd.state;
        expect(() => overflowInd.update(1e308)).toThrow();
        expect(overflowInd.state).toEqual(overflowBefore);

        subject.reset();
        const fresh = Decycler.default();
        expect(subject.state).toEqual(fresh.state);
        expect(subject.isPrimed()).toBeFalse();
        for (let i = 0; i < 25; i++) {
            expectCloseOrNaN(
                subject.update(testdata.testInput[i]),
                fresh.update(testdata.testInput[i]),
                EXACT_TOLERANCE,
                `reset[${i}]`,
            );
        }

        for (const bad of [
            { cutoff: 4 },
            { cutoff: 4.999999 },
            { cutoff: 0 },
            { cutoff: -5 },
            { cutoff: Number.NaN },
            { cutoff: Number.POSITIVE_INFINITY },
            { cutoff: 1e300 },
            { cutoff: true as unknown as number },
            { unknownKey: 1 } as unknown as DecyclerParams,
        ]) {
            expect(() => new Decycler(bad)).toThrow();
        }

        const defaultFactory = createIndicator(IndicatorIdentifier.Decycler, {});
        expect(defaultFactory.metadata().mnemonic).toBe('dccl(60)');
        const customFactory = createIndicator(IndicatorIdentifier.Decycler, {
            cutoff: 30.5,
            barComponent: BarComponent.Median,
        });
        expect(customFactory.metadata().mnemonic).toBe('dccl(30.5, hl/2)');
        for (const badPayload of [
            { unknownKey: 1 },
            { cutoff: null },
            { cutoff: true },
            { cutoff: 4 },
            { cutoff: '60' },
        ]) {
            expect(() =>
                createIndicator(
                    IndicatorIdentifier.Decycler,
                    badPayload as Record<string, unknown>,
                ),
            ).toThrow();
        }
    });
});
