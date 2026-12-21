import { Bar } from '../../../entities/bar.js';
import { BarComponent } from '../../../entities/bar-component.js';
import { Quote } from '../../../entities/quote.js';
import { QuoteComponent } from '../../../entities/quote-component.js';
import { Scalar } from '../../../entities/scalar.js';
import { Trade } from '../../../entities/trade.js';
import { TradeComponent } from '../../../entities/trade-component.js';
import { IndicatorIdentifier } from '../../core/indicator-identifier.js';
import { type IndicatorOutput } from '../../core/indicator-output.js';
import { Shape } from '../../core/outputs/shape/shape.js';
import { createIndicator } from '../../factory/factory.js';
import { MyRsiOutput } from './output.js';
import { type MyRsiParams, defaultParams, myRsiMnemonic } from './params.js';
import { MyRsi } from './my-rsi.js';
import * as data from './testdata.js';

function compare(actual: number, expected: number, index: number): void {
    if (Number.isNaN(expected)) {
        expect(Number.isNaN(actual)).withContext('sample ' + index).toBeTrue();
    } else {
        expect(Math.abs(actual - expected)).withContext('sample ' + index).toBeLessThanOrEqual(1e-13);
    }
}

describe('MyRsi', () => {
    const cases: [number, number, number[]][] = [
        [8, 10, data.expectedS8_R10],
        [3, 1, data.expectedS3_R1],
        [3, 2, data.expectedS3_R2],
        [3, 5, data.expectedS3_R5],
        [3, 10, data.expectedS3_R10],
        [5, 10, data.expectedS5_R10],
        [10, 10, data.expectedS10_R10],
        [8.5, 10, data.expectedS8_5_R10],
        [20, 10, data.expectedS20_R10],
        [8, 5, data.expectedS8_R5],
        [8, 8, data.expectedS8_R8],
        [8, 14, data.expectedS8_R14],
        [8, 20, data.expectedS8_R20],
        [8, 30, data.expectedS8_R30],
        [10, 20, data.expectedS10_R20],
        [20, 40, data.expectedS20_R40],
        [40, 80, data.expectedS40_R80],
        [8, 250, data.expectedS8_R250],
        [8, 251, data.expectedS8_R251],
        [252, 10, data.expectedS252_R10],
    ];
    for (const [smoothLength, rsiLength, expected] of cases) {
        it('matches the reference for ' + smoothLength + ', ' + rsiLength, () => {
            const indicator = new MyRsi({ smoothLength, rsiLength });
            expect(indicator.smoothLength).toBe(smoothLength);
            expect(indicator.warmupBars()).toBe(rsiLength + 1);
            expect(expected.length).toBe(data.testInput.length);
            for (const [i, sample] of data.testInput.entries()) {
                compare(indicator.update(sample), expected[i], i);
                compare(indicator.value, expected[i], i);
                expect(indicator.isPrimed()).toBe(i >= rsiLength + 1);
            }
        });
    }

    it('reaches full swing, retains the ratio on a flat window, and resets for replay', () => {
        for (const sign of [1, -1]) {
            const indicator = new MyRsi();
            for (let i = 0; i < 80; i++) {
                const actual = indicator.update(sign * i);
                if (i >= 70) compare(actual, sign, i);
            }
        }
        const indicator = new MyRsi({ smoothLength: 3, rsiLength: 1 });
        let previousFiltered = NaN;
        let previousValue = NaN;
        let retainedTies = 0;
        for (let i = 0; i < 321; i++) {
            const value = indicator.update(Math.min(i, 20));
            const filtered = indicator.filteredValue;
            if (i > 2 && filtered === previousFiltered) {
                expect(value).toBe(previousValue);
                expect(Math.abs(value)).toBe(1);
                retainedTies++;
            }
            previousFiltered = filtered;
            previousValue = value;
        }
        expect(retainedTies).toBeGreaterThan(0);
        indicator.reset();
        expect(indicator.isPrimed()).toBeFalse();
        compare(indicator.value, NaN, 0);
        compare(indicator.filteredValue, NaN, 0);
        compare(indicator.update(0), NaN, 0);
        compare(indicator.filteredValue, NaN, 0);
        compare(indicator.update(0), NaN, 1);
        compare(indicator.filteredValue, 0, 1);
        compare(indicator.update(0), 0, 2);

        const replay = new MyRsi({ smoothLength: 8.5 });
        for (let pass = 0; pass < 2; pass++) {
            for (const [i, sample] of data.testInput.entries()) {
                compare(replay.update(sample), data.expectedS8_5_R10[i], i);
            }
            replay.reset();
        }
    });

    it('rejects invalid updates without changing state', () => {
        const indicator = new MyRsi({ rsiLength: 2 });
        const control = new MyRsi({ rsiLength: 2 });
        compare(indicator.update(1e308), control.update(1e308), 0);
        expect(() => indicator.update(1e308)).toThrowError();
        compare(indicator.filteredValue, NaN, 0);
        for (const [i, sample] of [-1e308, 0, 0, 0, 0].entries()) {
            compare(indicator.update(sample), control.update(sample), i + 1);
            compare(indicator.filteredValue, control.filteredValue, i + 1);
        }

        const replay = new MyRsi();
        for (const [i, sample] of data.testInput.entries()) {
            if ([0, 9, 15].includes(i)) {
                const oldValue = replay.value;
                const oldFiltered = replay.filteredValue;
                for (const invalid of [NaN, Infinity, -Infinity]) {
                    expect(() => replay.update(invalid)).toThrowError();
                    compare(replay.value, oldValue, i);
                    compare(replay.filteredValue, oldFiltered, i);
                }
            }
            compare(replay.update(sample), data.expectedS8_R10[i], i);
        }
    });

    it('routes all entity inputs and preserves timestamps', () => {
        const indicator = new MyRsi({
            barComponent: BarComponent.Open, quoteComponent: QuoteComponent.Bid, tradeComponent: TradeComponent.Volume,
        });
        const updates: ((time: Date, value: number) => IndicatorOutput)[] = [
            (time, value) => indicator.updateScalar(new Scalar({ time, value })),
            (time, open) => indicator.updateBar(new Bar({ time, open, close: 0 })),
            (time, bidPrice) => indicator.updateQuote(new Quote({ time, bidPrice, askPrice: 0 })),
            (time, volume) => indicator.updateTrade(new Trade({ time, volume, price: 0 })),
        ];
        for (const update of updates) {
            indicator.reset();
            for (const [i, sample] of data.testInput.entries()) {
                const time = new Date(i * 1000);
                const output = update(time, sample);
                expect(output.length).toBe(1);
                const [scalar] = output;
                if (!(scalar instanceof Scalar)) {
                    fail('expected a scalar output');
                    return;
                }
                expect(scalar.time).toEqual(time);
                compare(scalar.value, data.expectedS8_R10[i], i);
            }
        }
    });

    it('describes the scalar output and builds component mnemonics', () => {
        const bar = { barComponent: BarComponent.Open };
        const quote = { quoteComponent: QuoteComponent.Bid };
        const trade = { tradeComponent: TradeComponent.Volume };
        const mnemonics: [MyRsiParams, string][] = [
            [{}, ''], [bar, ', o'], [quote, ', b'], [trade, ', v'],
            [{ ...bar, ...quote }, ', o, b'], [{ ...bar, ...trade }, ', o, v'], [{ ...quote, ...trade }, ', b, v'],
        ];
        expect(myRsiMnemonic(defaultParams())).toBe('myrsi(8, 10)');
        for (const [components, suffix] of mnemonics) {
            const metadata = new MyRsi({ smoothLength: 8.5, ...components }).metadata();
            const mnemonic = 'myrsi(8.5, 10' + suffix + ')';
            expect(metadata.identifier).toBe(IndicatorIdentifier.MyRsi);
            expect(metadata.mnemonic).toBe(mnemonic);
            expect(metadata.description).toContain('MYRSI');
            expect(metadata.outputs).toEqual([
                jasmine.objectContaining({ mnemonic, shape: Shape.Scalar, kind: MyRsiOutput.VALUE }),
            ]);
        }
    });

    it('uses factory defaults and validates overrides', () => {
        const id = IndicatorIdentifier.MyRsi;
        expect(createIndicator(id, {}).metadata().mnemonic).toBe('myrsi(8, 10)');
        expect(createIndicator(id, { smoothLength: 8.5, rsiLength: 2 }).metadata().mnemonic).toBe('myrsi(8.5, 2)');
        for (const params of [
            { smoothLength: 2.9 }, { smoothLength: 1e300 }, { smoothLength: Infinity }, { smoothLength: true },
            { rsiLength: 0 }, { rsiLength: -1 }, { rsiLength: 1.5 }, { rsiLength: null }, { unknown: 1 },
        ]) {
            expect(() => createIndicator(id, params)).toThrowError();
        }
    });
});
