import { Bar } from '../../../entities/bar';
import { Quote } from '../../../entities/quote';
import { Scalar } from '../../../entities/scalar';
import { Trade } from '../../../entities/trade';
import { descriptorOf } from '../../core/descriptors';
import { IndicatorIdentifier } from '../../core/indicator-identifier';
import { InputRequirement } from '../../core/input-requirement';
import { Shape } from '../../core/outputs/shape/shape';
import { createIndicator } from '../../factory/factory';
import { RelativeVigorIndexOutput } from './output';
import { RelativeVigorIndex } from './relative-vigor-index';
import * as data from './testdata';

const cases: [number, 'fir' | 'lag', number[], number[]][] = [
    [1, 'fir', data.expectedL1_M0_RVI, data.expectedL1_M0_SIG],
    [1, 'lag', data.expectedL1_M1_RVI, data.expectedL1_M1_SIG],
    [2, 'fir', data.expectedL2_M0_RVI, data.expectedL2_M0_SIG],
    [2, 'lag', data.expectedL2_M1_RVI, data.expectedL2_M1_SIG],
    [3, 'fir', data.expectedL3_M0_RVI, data.expectedL3_M0_SIG],
    [3, 'lag', data.expectedL3_M1_RVI, data.expectedL3_M1_SIG],
    [5, 'fir', data.expectedL5_M0_RVI, data.expectedL5_M0_SIG],
    [5, 'lag', data.expectedL5_M1_RVI, data.expectedL5_M1_SIG],
    [8, 'fir', data.expectedL8_M0_RVI, data.expectedL8_M0_SIG],
    [8, 'lag', data.expectedL8_M1_RVI, data.expectedL8_M1_SIG],
    [9, 'fir', data.expectedL9_M0_RVI, data.expectedL9_M0_SIG],
    [9, 'lag', data.expectedL9_M1_RVI, data.expectedL9_M1_SIG],
    [10, 'fir', data.expectedL10_M0_RVI, data.expectedL10_M0_SIG],
    [10, 'lag', data.expectedL10_M1_RVI, data.expectedL10_M1_SIG],
    [14, 'fir', data.expectedL14_M0_RVI, data.expectedL14_M0_SIG],
    [14, 'lag', data.expectedL14_M1_RVI, data.expectedL14_M1_SIG],
    [20, 'fir', data.expectedL20_M0_RVI, data.expectedL20_M0_SIG],
    [20, 'lag', data.expectedL20_M1_RVI, data.expectedL20_M1_SIG],
    [64, 'fir', data.expectedL64_M0_RVI, data.expectedL64_M0_SIG],
    [64, 'lag', data.expectedL64_M1_RVI, data.expectedL64_M1_SIG],
    [246, 'fir', data.expectedL246_M0_RVI, data.expectedL246_M0_SIG],
    [246, 'lag', data.expectedL246_M1_RVI, data.expectedL246_M1_SIG],
    [248, 'fir', data.expectedL248_M0_RVI, data.expectedL248_M0_SIG],
    [248, 'lag', data.expectedL248_M1_RVI, data.expectedL248_M1_SIG],
    [249, 'fir', data.expectedL249_M0_RVI, data.expectedL249_M0_SIG],
    [249, 'lag', data.expectedL249_M1_RVI, data.expectedL249_M1_SIG],
    [252, 'fir', data.expectedL252_M0_RVI, data.expectedL252_M0_SIG],
    [252, 'lag', data.expectedL252_M1_RVI, data.expectedL252_M1_SIG],
];

function expectNumber(actual: number, expected: number, context: string): void {
    if (Number.isNaN(expected)) {
        expect(actual).withContext(context).toBeNaN();
    } else {
        expect(Math.abs(actual - expected)).withContext(context).toBeLessThanOrEqual(1e-14);
    }
}

describe('RelativeVigorIndex', () => {
    for (const [length, triggerMode, values, signals] of cases) {
        it(`matches the OHLC reference for length ${length}, mode ${triggerMode}`, () => {
            const subject = new RelativeVigorIndex({ length, triggerMode });
            expect([data.testOpen, data.testHigh, data.testLow, values, signals].map(a => a.length))
                .toEqual(Array<number>(5).fill(data.testInput.length));
            for (let i = 0; i < data.testInput.length; i++) {
                const time = new Date(i * 86_400_000);
                const output = subject.updateBar(new Bar({
                    time, open: data.testOpen[i], high: data.testHigh[i],
                    low: data.testLow[i], close: data.testInput[i], volume: 0,
                }));
                expect(output.length).toBe(2);
                const [value, signal] = output as Scalar[];
                expect([value.time, signal.time]).toEqual([time, time]);
                expectNumber(value.value, values[i], `bar ${i}, value`);
                expectNumber(signal.value, signals[i], `bar ${i}, signal`);
                expect(subject.isPrimed()).toBe(!Number.isNaN(values[i]));
                expect(subject.isSignalPrimed()).toBe(!Number.isNaN(signals[i]));
            }
        });
    }

    for (const triggerMode of ['fir', 'lag'] as const) {
        it(`skips invalid bars, holds through zero range, and resets in ${triggerMode} mode`, () => {
            const subject = new RelativeVigorIndex({ length: 1, triggerMode });
            for (let i = 0; i < 3; i++) {
                expect(subject.updateOHLC(0, 2, 0, 1).value).toBeNaN();
            }
            for (let i = 0; i < 4; i++) {
                const prices: [number, number, number, number] = [0, 2, 0, 1];
                prices[i] = NaN;
                const skipped = subject.updateOHLC(...prices);
                expect(skipped.value).toBeNaN();
                expect(skipped.signal).toBeNaN();
                prices[i] = Infinity;
                expect(() => subject.updateOHLC(...prices)).toThrowError(/finite or NaN/);
            }
            expect(() => subject.updateScalar(new Scalar())).toThrowError(/OHLC bar/);
            expect(() => subject.updateQuote(new Quote())).toThrowError(/OHLC bar/);
            expect(() => subject.updateTrade(new Trade())).toThrowError(/OHLC bar/);
            expect(subject.isPrimed()).toBeFalse();
            const first = subject.updateOHLC(0, 2, 0, 1);
            expect(first.value).toBe(0.5);
            expect(first.signal).toBeNaN();
            for (let i = 0; i < 4; i++) {
                subject.updateOHLC(2, 2, 2, 2);
            }
            expect(subject.value).toBe(0.5);
            expect(subject.signal).toBe(0.5);

            subject.reset();
            expect(subject.isPrimed()).toBeFalse();
            expect(subject.isSignalPrimed()).toBeFalse();
            expect(subject.value).toBeNaN();
            expect(subject.signal).toBeNaN();
            const firstSignal = triggerMode === 'fir' ? 6 : 4;
            for (let i = 0; i < 7; i++) {
                const result = subject.updateOHLC(2, 2, 2, 2);
                expectNumber(result.value, i >= 3 ? 0 : NaN, `bar ${i}, reset value`);
                expectNumber(result.signal, i >= firstSignal ? 0 : NaN, `bar ${i}, reset signal`);
            }
        });
    }

    it('uses an exact nonzero range guard', () => {
        for (const [high, low, close, expected] of [[0, 1, 1, -1], [1e-309, 0, 1e-309, 1]]) {
            const subject = new RelativeVigorIndex({ length: 1 });
            for (let i = 0; i < 4; i++) {
                subject.updateOHLC(0, high, low, close);
            }
            expect(subject.value).toBe(expected);
        }
    });

    it('validates factory parameters and describes both output kinds', () => {
        const id = IndicatorIdentifier.RelativeVigorIndex;
        expect(createIndicator(id).metadata().mnemonic).toBe('rvi(10, fir)');
        expect(createIndicator(id, { length: 3 }).metadata().mnemonic).toBe('rvi(3, fir)');
        const metadata = createIndicator(id, { length: 8, triggerMode: 'lag' }).metadata();
        expect(metadata.identifier).toBe(id);
        expect(metadata.mnemonic).toBe('rvi(8, lag)');
        expect(metadata.description).toBe('Relative Vigor Index (RVI)');
        expect(metadata.outputs.map(o => o.mnemonic)).toEqual(['rvi(8, lag)', 'rvi-signal(8, lag)']);
        expect(metadata.outputs.map(o => o.kind)).toEqual([
            RelativeVigorIndexOutput.Value, RelativeVigorIndexOutput.Signal,
        ]);
        expect(metadata.outputs.map(o => o.shape)).toEqual([Shape.Scalar, Shape.Scalar]);
        expect(descriptorOf(id)?.inputRequirement).toBe(InputRequirement.BarInput);
        for (const params of [
            { length: 0 }, { length: 1.5 }, { length: true }, { length: null },
            { triggerMode: 'EMA' }, { triggerMode: null }, { barComponent: 1 },
        ]) {
            expect(() => createIndicator(id, params)).toThrow();
        }
    });
});
