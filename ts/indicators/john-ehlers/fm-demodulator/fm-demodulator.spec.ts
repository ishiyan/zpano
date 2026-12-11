import { FmDemodulator, FmDemodulatorOutput, defaultParams, fmDemodulatorMnemonic } from './fm-demodulator.js';
import * as data from './testdata.js';
import { Bar } from '../../../entities/bar.js';
import { Quote } from '../../../entities/quote.js';
import { Trade } from '../../../entities/trade.js';
import { Scalar } from '../../../entities/scalar.js';
import { IndicatorIdentifier } from '../../core/indicator-identifier.js';
import { Shape } from '../../core/outputs/shape/shape.js';
import { createIndicator } from '../../factory/factory.js';

function checkValue(actual: number, expected: number): void {
    if (Number.isNaN(expected)) expect(Number.isNaN(actual)).toBeTrue();
    else {
        expect(Number.isFinite(actual)).toBeTrue();
        // Fixtures use 15 significant digits; use the common absolute bound.
        expect(Math.abs(actual - expected)).toBeLessThanOrEqual(1e-13);
    }
}

describe('FmDemodulator', () => {
    const cases: [number, number[]][] = [
        [30, data.expectedP30], [1, data.expectedP1], [2, data.expectedP2],
        [3, data.expectedP3], [5, data.expectedP5], [8, data.expectedP8],
        [10, data.expectedP10], [14, data.expectedP14], [20, data.expectedP20],
        [48, data.expectedP48], [60, data.expectedP60], [100, data.expectedP100],
        [126, data.expectedP126], [252, data.expectedP252],
    ];
    for (const [period, expected] of cases) {
        it(`matches P${period} through direct, bar, replay, and close-difference updates`, () => {
            const detector = new FmDemodulator({ period });
            expect(expected.length).toBe(252);
            expect(detector.warmupBars).toBe(0);
            expect(detector.isPrimed()).toBeFalse();
            for (let replay = 0; replay < 2; replay++) {
                data.testInput.forEach((close, i) => {
                    let actual: number;
                    if (replay === 0) actual = detector.update(close, data.testOpen[i]);
                    else {
                        const bar = new Bar();
                        bar.time = new Date(i * 1000);
                        bar.open = data.testOpen[i]; bar.close = close;
                        bar.high = data.testHigh[i]; bar.low = data.testLow[i];
                        const output = detector.updateBar(bar);
                        expect(output.length).toBe(1);
                        expect((output[0] as Scalar).time).toEqual(bar.time);
                        actual = (output[0] as Scalar).value;
                    }
                    checkValue(actual, expected[i]);
                    expect(detector.isPrimed()).toBeTrue();
                    expect(detector.value).toBe(actual);
                    expect(detector.output).toBe(actual);
                    expect(detector.samplesSeen).toBe(i + 1);
                });
                detector.reset();
                expect(detector.isPrimed()).toBeFalse();
                expect(Number.isNaN(detector.value)).toBeTrue();
                expect(detector.samplesSeen).toBe(0);
            }
            const alternate = new FmDemodulator({ period, inputMode: 'close_difference' });
            checkValue(alternate.update(data.testInput[0]), NaN);
            expect(alternate.isPrimed()).toBeFalse();
            expect(alternate.warmupBars).toBe(1);
            for (let i = 1; i < 252; i++) {
                expect(alternate.update(data.testInput[i])).toBe(detector.update(data.testInput[i], data.testInput[i - 1]));
            }
        });
    }
    it('keeps raw startup seeds and distinct limited input history', () => {
        const detector = new FmDemodulator();
        expect(detector.update(10, 0)).toBe(10);
        expect(detector.update(-20, 0)).toBe(-20);
        const angle = Math.sqrt(2) * Math.PI / 30;
        const radius = Math.exp(-angle);
        const feedback1 = 2 * radius * Math.cos(angle), feedback2 = -radius * radius;
        checkValue(detector.update(0, 0), (1 - feedback1 - feedback2) * (-1) / 2 + feedback1 * (-20) + feedback2 * 10);
    });
    it('handles limiter boundaries, saturated sequences, and steady state', () => {
        for (const [difference, limited] of [[.05,.5],[-.05,-.5],[.1,1],[-.1,-1],[10,1],[-10,-1],[0,0]]) {
            const detector = new FmDemodulator();
            detector.update(0, 0); detector.update(0, 0);
            const angle = Math.sqrt(2) * Math.PI / 30;
            const radius = Math.exp(-angle), c2 = 2 * radius * Math.cos(angle), c3 = -radius * radius;
            checkValue(detector.update(difference, 0), (1 - c2 - c3) * limited / 2);
        }
        const small = new FmDemodulator(), large = new FmDemodulator();
        for (let i = 0; i < 2; i++) { small.update(0, 0); large.update(0, 0); }
        for (let i = 0; i < 60; i++) {
            const sign = i % 3 ? 1 : -1;
            expect(small.update(sign * .2, 0)).toBe(large.update(sign * 100, 0));
        }
        for (const [difference, target] of [[0,0],[.05,.5],[2,1],[-2,-1]]) {
            const detector = new FmDemodulator({ period: 10 });
            let result = NaN;
            for (let i = 0; i < 300; i++) result = detector.update(difference, 0);
            checkValue(result, target);
        }
    });
    it('rejects invalid inputs and overflow without consuming observations', () => {
        for (const params of [{period:0},{period:-1},{period:1.5},{period:true},{period:1e20},{inputMode:'bad'}]) {
            expect(() => new FmDemodulator(params as any)).toThrow();
        }
        const detector = new FmDemodulator(), control = new FmDemodulator();
        for (let i = 0; i < 20; i++) { detector.update(data.testInput[i], data.testOpen[i]); control.update(data.testInput[i], data.testOpen[i]); }
        for (const [close, open] of [[NaN,1],[1,Infinity],[1,undefined],[1e308,-1e308],[1e308,0]]) {
            const before = detector.value, count = detector.samplesSeen;
            expect(() => detector.update(close as number, open)).toThrow();
            expect(detector.value).toBe(before); expect(detector.samplesSeen).toBe(count);
        }
        expect(detector.update(data.testInput[20], data.testOpen[20])).toBe(control.update(data.testInput[20], data.testOpen[20]));
        const overflow = new FmDemodulator({ period: 252 });
        overflow.update(-1e307, 0); overflow.update(1e307, 0);
        let rejected = false;
        for (let i = 0; i < 252; i++) {
            const before = overflow.value, count = overflow.samplesSeen;
            try { overflow.update(0, 0); } catch {
                expect(overflow.value).toBe(before); expect(overflow.samplesSeen).toBe(count);
                rejected = true; break;
            }
        }
        expect(rejected).toBeTrue();
    });
    it('registers defaults, metadata, modes, and entity timestamps', () => {
        expect(defaultParams()).toEqual({ period: 30, inputMode: 'close_open' });
        expect(fmDemodulatorMnemonic({})).toBe('fmd(30)');
        const metadata = createIndicator(IndicatorIdentifier.FmDemodulator, {}).metadata();
        expect(metadata.identifier).toBe(IndicatorIdentifier.FmDemodulator);
        expect(metadata.mnemonic).toBe('fmd(30)');
        expect(metadata.description).toBe('FM Demodulator (FMD) fmd(30)');
        expect(metadata.outputs.length).toBe(1);
        expect(metadata.outputs[0].shape).toBe(Shape.Scalar);
        expect(metadata.outputs[0].kind).toBe(FmDemodulatorOutput.VALUE);
        expect(metadata.outputs[0].mnemonic).toBe(metadata.mnemonic);
        expect(new FmDemodulator({inputMode:'close_difference'}).metadata().mnemonic).toBe('fmd(30,close_difference)');
        const time = new Date(0), scalar = new Scalar({time,value:10}), trade = new Trade({time,price:10,volume:1}), quote = new Quote({time,bidPrice:9,askPrice:11,bidSize:1,askSize:1});
        for (const [sample, method, want] of [[scalar,'updateScalar',0],[trade,'updateTrade',0],[quote,'updateQuote',2]] as const) {
            const detector = new FmDemodulator();
            const result = (detector[method] as any).call(detector, sample)[0] as Scalar;
            expect(result.time).toEqual(time); expect(result.value).toBe(want);
            const alternate = new FmDemodulator({inputMode:'close_difference'});
            checkValue((alternate[method] as any).call(alternate, sample)[0].value, NaN);
            expect((alternate[method] as any).call(alternate, sample)[0].value).toBe(0);
        }
        const paired = new FmDemodulator(), alternate = new FmDemodulator({inputMode:'close_difference'});
        paired.update(100,100); alternate.update(100);
        expect(paired.update(150,150)).toBe(0); expect(alternate.update(150)).toBe(50);
        expect(() => alternate.update(1,0)).toThrow();
        for (const params of [{period:0},{period:1.5},{period:true},{inputMode:'bad'},{unknown:1}]) {
            expect(() => createIndicator(IndicatorIdentifier.FmDemodulator, params)).toThrow();
        }
    });
});
