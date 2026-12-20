import { Bar } from '../../../entities/bar.js';
import { BarComponent } from '../../../entities/bar-component.js';
import { Quote } from '../../../entities/quote.js';
import { QuoteComponent } from '../../../entities/quote-component.js';
import { Scalar } from '../../../entities/scalar.js';
import { Trade } from '../../../entities/trade.js';
import { TradeComponent } from '../../../entities/trade-component.js';
import { IndicatorIdentifier } from '../../core/indicator-identifier.js';
import { Shape } from '../../core/outputs/shape/shape.js';
import { createIndicator } from '../../factory/factory.js';
import { RsiNetOutput } from './output.js';
import { RsiNetParams, defaultParams, rsiNetMnemonic } from './params.js';
import { RsiNet } from './rsi-net.js';
import * as data from './testdata.js';

function compare(actual: readonly number[], expected: readonly number[], i: number): void {
    expect(actual.length).toBe(2);
    for (let j = 0; j < expected.length; j++) {
        const value = expect(actual[j]).withContext(`sample ${i}, output ${j}`);
        if (Number.isNaN(expected[j])) {
            value.toBeNaN();
        } else {
            value.toBeCloseTo(expected[j], 13);
        }
    }
}

describe('RsiNet', () => {
    const cases = [
        [14, 14, data.expectedR14_N14_MYRSI, data.expectedR14_N14_NET],
        [1, 2, data.expectedR1_N2_MYRSI, data.expectedR1_N2_NET],
        [2, 2, data.expectedR2_N2_MYRSI, data.expectedR2_N2_NET],
        [3, 3, data.expectedR3_N3_MYRSI, data.expectedR3_N3_NET],
        [5, 5, data.expectedR5_N5_MYRSI, data.expectedR5_N5_NET],
        [7, 7, data.expectedR7_N7_MYRSI, data.expectedR7_N7_NET],
        [10, 10, data.expectedR10_N10_MYRSI, data.expectedR10_N10_NET],
        [20, 20, data.expectedR20_N20_MYRSI, data.expectedR20_N20_NET],
        [30, 30, data.expectedR30_N30_MYRSI, data.expectedR30_N30_NET],
        [14, 2, data.expectedR14_N2_MYRSI, data.expectedR14_N2_NET],
        [14, 5, data.expectedR14_N5_MYRSI, data.expectedR14_N5_NET],
        [14, 30, data.expectedR14_N30_MYRSI, data.expectedR14_N30_NET],
        [14, 100, data.expectedR14_N100_MYRSI, data.expectedR14_N100_NET],
        [1, 14, data.expectedR1_N14_MYRSI, data.expectedR1_N14_NET],
        [5, 14, data.expectedR5_N14_MYRSI, data.expectedR5_N14_NET],
        [30, 14, data.expectedR30_N14_MYRSI, data.expectedR30_N14_NET],
        [100, 100, data.expectedR100_N100_MYRSI, data.expectedR100_N100_NET],
        [251, 2, data.expectedR251_N2_MYRSI, data.expectedR251_N2_NET],
        [252, 14, data.expectedR252_N14_MYRSI, data.expectedR252_N14_NET],
        [152, 100, data.expectedR152_N100_MYRSI, data.expectedR152_N100_NET],
    ] as const;
    for (const [rsiLength, netLength, myrsi, net] of cases) {
        it(`matches the reference for RSI ${rsiLength} and NET ${netLength}`, () => {
            const indicator = new RsiNet({ rsiLength, netLength });
            const warmup = rsiLength + netLength - 1;
            expect(indicator.rsiWarmupBars()).toBe(rsiLength);
            expect(indicator.netWarmupBars()).toBe(warmup);
            expect(indicator.warmupBars()).toBe(warmup);
            expect(data.testInput.length).toBe(252);
            expect(myrsi.length).toBe(data.testInput.length);
            expect(net.length).toBe(data.testInput.length);
            for (const [i, sample] of data.testInput.entries()) {
                compare(indicator.update(sample), [myrsi[i], net[i]], i);
                compare([indicator.myrsi, indicator.net], [myrsi[i], net[i]], i);
                expect(indicator.isPrimed()).toBe(i >= warmup);
            }
        });
    }

    it('retains MyRSI on flats and replays after reset', () => {
        const indicator = new RsiNet({ rsiLength: 1, netLength: 3 });
        for (const sample of [0, 1, 0, 1]) {
            indicator.update(sample);
        }
        expect(indicator.update(2)).toEqual([1, 2 / 3]);
        expect(indicator.update(2)).toEqual([1, 0]);
        indicator.reset();
        expect(indicator.isPrimed()).toBeFalse();
        compare([indicator.myrsi, indicator.net], [NaN, NaN], 0);
        for (let i = 0; i < 3; i++) {
            indicator.update(-1);
        }
        expect(indicator.update(-1)).toEqual([0, 0]);
        expect(indicator.isPrimed()).toBeTrue();

        const replay = new RsiNet();
        const first = data.testInput.map(sample => replay.update(sample));
        replay.reset();
        for (const [i, sample] of data.testInput.entries()) {
            compare(replay.update(sample), first[i], i);
        }
    });

    it('accepts a short stream with a very long RSI window', () => {
        const indicator = new RsiNet({ rsiLength: 2 ** 30, netLength: 2 });
        expect(indicator.warmupBars()).toBe(2 ** 30 + 1);
        for (const [i, sample] of data.testInput.entries()) {
            compare(indicator.update(sample), [NaN, NaN], i);
        }
        expect(indicator.isPrimed()).toBeFalse();
    });

    it('distinguishes near ties and preserves the source arithmetic order', () => {
        const nearTie = new RsiNet({ rsiLength: 2, netLength: 2 });
        for (const sample of [0, 1, 0]) {
            nearTie.update(sample);
        }
        expect(nearTie.update(1 + 1e-14)[1]).toBe(1);
        const indicator = new RsiNet({ rsiLength: 3, netLength: 2 });
        for (const sample of [2 ** 53, 1, 2 ** 53]) {
            indicator.update(sample);
        }
        expect(indicator.update(2 ** 53 + 2)[0]).toBe(5.551115123125783e-17);
        expect(indicator.update(1)).toEqual([0, -1]);
    });

    it('preserves warmup and primed state when rejecting an update', () => {
        const indicator = new RsiNet({ rsiLength: 1, netLength: 2 });
        for (const sample of [0, 1, -1e308]) {
            indicator.update(sample);
        }
        for (const sample of [NaN, Infinity, -Infinity, 1e308]) {
            expect(() => indicator.update(sample)).toThrowError();
            expect([indicator.myrsi, indicator.net]).toEqual([-1, -1]);
            expect(indicator.isPrimed()).toBeTrue();
        }
        expect(indicator.update(-1e308)).toEqual([-1, 0]);

        const warmup = new RsiNet({ rsiLength: 3, netLength: 2 });
        for (const sample of [8e307, 1.6e308, 9e307]) {
            warmup.update(sample);
        }
        expect(() => warmup.update(1.6e308)).toThrowError();
        compare([warmup.myrsi, warmup.net], [NaN, NaN], 2);
        expect(Number.isFinite(warmup.update(9e307)[0])).toBeTrue();
    });

    it('routes bars and configured entity inputs with their timestamps', () => {
        const indicator = new RsiNet();
        for (const [i, close] of data.testInput.entries()) {
            const time = new Date(i * 1000);
            const output = indicator.updateBar(new Bar({
                time, open: data.testOpen[i], high: data.testHigh[i], low: data.testLow[i], close,
            }));
            expect(output.map(scalar => scalar.time)).toEqual([time, time]);
            compare(output.map(scalar => scalar.value), [data.expectedR14_N14_MYRSI[i], data.expectedR14_N14_NET[i]], i);
        }
        const configured = new RsiNet({ rsiLength: 1, netLength: 2, barComponent: BarComponent.Open,
            quoteComponent: QuoteComponent.Bid, tradeComponent: TradeComponent.Volume });
        const time = new Date(1000);
        const outputs = [
            configured.updateScalar(new Scalar({ time, value: 1 })),
            configured.updateBar(new Bar({ time, open: 2, close: 0 })),
            configured.updateQuote(new Quote({ time, bidPrice: 1, askPrice: 100 })),
            configured.updateTrade(new Trade({ time, price: 0, volume: 2 })),
        ];
        const expected = [[NaN, NaN], [1, NaN], [-1, -1], [1, 1]];
        for (const [i, output] of outputs.entries()) {
            expect(output.map(scalar => scalar.time)).toEqual([time, time]);
            compare(output.map(scalar => scalar.value), expected[i], i);
        }
    });

    it('describes both scalar outputs and the configured components', () => {
        const bar = BarComponent.Open;
        const quote = QuoteComponent.Bid;
        const trade = TradeComponent.Volume;
        const mnemonics: [RsiNetParams, string][] = [
            [{}, ''], [{ barComponent: bar }, ', o'], [{ quoteComponent: quote }, ', b'], [{ tradeComponent: trade }, ', v'],
            [{ barComponent: bar, quoteComponent: quote }, ', o, b'],
            [{ barComponent: bar, tradeComponent: trade }, ', o, v'],
            [{ quoteComponent: quote, tradeComponent: trade }, ', b, v'],
        ];
        expect(rsiNetMnemonic(defaultParams())).toBe('rsin(14, 14)');
        for (const [params, suffix] of mnemonics) {
            const metadata = new RsiNet(params).metadata();
            const mnemonic = `rsin(14, 14${suffix})`;
            expect(metadata.identifier).toBe(IndicatorIdentifier.RsiNet);
            expect(metadata.mnemonic).toBe(mnemonic);
            expect(metadata.description).toContain('RSIN');
            expect(metadata.outputs).toEqual([
                jasmine.objectContaining({ mnemonic: `${mnemonic} myrsi`, shape: Shape.Scalar, kind: RsiNetOutput.MYRSI }),
                jasmine.objectContaining({ mnemonic: `${mnemonic} net`, shape: Shape.Scalar, kind: RsiNetOutput.NET }),
            ]);
        }
    });

    it('applies factory defaults and validates overrides', () => {
        const id = IndicatorIdentifier.RsiNet;
        expect(createIndicator(id, {}).metadata().mnemonic).toBe('rsin(14, 14)');
        expect(createIndicator(id, { rsiLength: 1, barComponent: BarComponent.Open }).metadata().mnemonic).toBe('rsin(1, 14, o)');
        expect(createIndicator(id, { netLength: 2 }).metadata().mnemonic).toBe('rsin(14, 2)');
        for (const params of [
            { rsiLength: 0 }, { rsiLength: -1 }, { rsiLength: 1.5 }, { rsiLength: true },
            { netLength: 1 }, { netLength: 101 }, { netLength: null }, { netLength: '14' },
        ]) {
            expect(() => createIndicator(id, params)).toThrowError();
        }
    });
});
