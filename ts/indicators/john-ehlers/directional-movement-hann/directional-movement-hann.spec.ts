import { Bar } from '../../../entities/bar';
import { Quote } from '../../../entities/quote';
import { Scalar } from '../../../entities/scalar';
import { Trade } from '../../../entities/trade';
import { IndicatorIdentifier } from '../../core/indicator-identifier';
import { Shape } from '../../core/outputs/shape/shape';
import { createIndicator } from '../../factory/factory';
import {
    DirectionalMovementHann, DirectionalMovementHannOutput, defaultParams, directionalMovementHannMnemonic,
} from './directional-movement-hann';
import * as testdata from './testdata';

describe('DirectionalMovementHann', () => {
    const time = new Date('2024-01-02T00:00:00Z');
    const cases = [
        [1, testdata.expectedL1], [2, testdata.expectedL2], [3, testdata.expectedL3],
        [5, testdata.expectedL5], [8, testdata.expectedL8], [10, testdata.expectedL10],
        [14, testdata.expectedL14], [20, testdata.expectedL20], [30, testdata.expectedL30],
        [126, testdata.expectedL126], [251, testdata.expectedL251], [252, testdata.expectedL252],
    ] as const;

    for (const [length, expected] of cases) {
        it(`matches the ${length}-bar reference case`, () => {
            for (const series of [testdata.testInput, testdata.testHigh, testdata.testLow, testdata.testOpen, expected]) {
                expect(series.length).toBe(252);
            }
            const subject = new DirectionalMovementHann({ length });
            expect(subject.warmupBars).toBe(length);
            expect(subject.isPrimed()).toBeFalse();
            expect(subject.value).toBeNaN();
            for (let i = 0; i < expected.length; i++) {
                const bar = new Bar({ time, open: testdata.testOpen[i], high: testdata.testHigh[i],
                    low: testdata.testLow[i], close: testdata.testInput[i], volume: 0 });
                const [output] = subject.updateBar(bar) as Scalar[];
                expect(output.time).toBe(time);
                expect(subject.isPrimed()).withContext(`bar ${i}`).toBe(i >= length);
                expect(Number.isNaN(expected[i])).toBe(i < length);
                if (i < length) {
                    expect(output.value).withContext(`bar ${i}`).toBeNaN();
                    expect(subject.value).toBeNaN();
                } else {
                    expect(Math.abs(output.value - expected[i])).withContext(`bar ${i}`).toBeLessThanOrEqual(1e-13);
                    expect(subject.value).toBe(output.value);
                }
            }
            if (length === expected.length) {
                expect(Number.isFinite(subject.update(testdata.testHigh[length - 1], testdata.testLow[length - 1]))).toBeTrue();
                expect(subject.isPrimed()).toBeTrue();
            }
        });
    }

    it('selects strictly winning movements and replays after reset', () => {
        const subject = new DirectionalMovementHann({ length: 1 });
        for (let i = 0; i < 2; i++) {
            expect(subject.isPrimed()).toBeFalse();
            expect(subject.update(10, 8)).toBeNaN();
            expect(subject.update(13, 6)).toBe(3);
            expect(subject.state).toEqual({ upperMove: 3, lowerMove: 2, plusDM: 3, minusDM: 0, ema: 3, dmh: 3 });
            expect(subject.update(14, 5)).toBe(0);
            expect(subject.update(13, 6)).toBe(0);
            expect(subject.update(14, 3)).toBe(-3);
            expect(subject.state).toEqual({ upperMove: 1, lowerMove: 3, plusDM: 0, minusDM: 3, ema: -3, dmh: -3 });
            subject.reset();
            expect(subject.state.ema).toBe(0);
            expect(subject.value).toBeNaN();
        }
    });

    it('leaves state intact for missing prices and invalid updates', () => {
        const subject = new DirectionalMovementHann({ length: 1 });
        expect(subject.update(NaN, 0)).toBeNaN();
        expect(subject.update(0, 0)).toBeNaN();
        expect(subject.update(1, 0)).toBe(1);
        const before = subject.state;
        expect(subject.update(0, NaN)).toBeNaN();
        for (const [high, low] of [[Infinity, 0], [0, -Infinity], [1, 2], [1e308, 0]]) {
            expect(() => subject.update(high, low)).toThrowError();
            expect(subject.state).toEqual(before);
        }
        expect(subject.update(2, 0)).toBe(1);

        subject.reset();
        subject.update(-1e308, -1e308);
        expect(() => subject.update(1e308, 1e308)).toThrowError(/differences overflowed/);
        expect(subject.isPrimed()).toBeFalse();
        expect(subject.update(-1e308, -1e308)).toBe(0);
    });

    it('uses the fixed entity adapters and preserves timestamps', () => {
        const subject = new DirectionalMovementHann({ length: 1 });
        const adapters = [
            [() => subject.updateBar(new Bar({ time, high: 10, low: 8 })),
                () => subject.updateBar(new Bar({ time, high: 13, low: 6 })), 3],
            [() => subject.updateQuote(new Quote({ time, askPrice: 10, bidPrice: 8 })),
                () => subject.updateQuote(new Quote({ time, askPrice: 13, bidPrice: 6 })), 3],
            [() => subject.updateScalar(new Scalar({ time, value: 10 })),
                () => subject.updateScalar(new Scalar({ time, value: 13 })), 3],
            [() => subject.updateTrade(new Trade({ time, price: 10 })),
                () => subject.updateTrade(new Trade({ time, price: 7 })), -3],
        ] as const;
        for (const [first, second, expected] of adapters) {
            subject.reset();
            expect((first()[0] as Scalar).value).toBeNaN();
            const outputs = second();
            expect(outputs).toEqual([new Scalar({ time, value: expected })]);
        }
    });

    it('registers the descriptor and validates factory options', () => {
        const identifier = IndicatorIdentifier.DirectionalMovementHann;
        expect(defaultParams().length).toBe(14);
        expect(directionalMovementHannMnemonic()).toBe('dmh(14)');
        for (const [params, mnemonic] of [[{}, 'dmh(14)'], [{ length: 2 }, 'dmh(2)']] as const) {
            const meta = createIndicator(identifier, params).metadata();
            const description = `Directional Movement using Hann Windowing (DMH) ${mnemonic}`;
            expect(meta.identifier).toBe(identifier);
            expect(meta.mnemonic).toBe(mnemonic);
            expect(meta.description).toBe(description);
            expect(meta.outputs).toEqual([{ kind: DirectionalMovementHannOutput.Value, shape: Shape.Scalar, mnemonic, description }]);
        }
        for (const length of [0, -1, 1.5, true, NaN, Infinity, null, '14']) {
            expect(() => createIndicator(identifier, { length })).toThrowError();
        }
        expect(() => createIndicator(identifier, { barComponent: 1 })).toThrowError();
    });
});
