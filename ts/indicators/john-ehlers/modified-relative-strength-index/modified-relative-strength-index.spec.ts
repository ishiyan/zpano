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
import { ModifiedRelativeStrengthIndexOutput } from './output.js';
import { type ModifiedRelativeStrengthIndexParams, defaultParams, modifiedRelativeStrengthIndexMnemonic } from './params.js';
import { ModifiedRelativeStrengthIndex } from './modified-relative-strength-index.js';
import * as data from './testdata.js';

function compare(actual: number, expected: number, index: number): void {
    if (Number.isNaN(expected)) {
        expect(Number.isNaN(actual)).withContext('sample ' + index).toBeTrue();
    } else {
        expect(Math.abs(actual - expected)).withContext('sample ' + index).toBeLessThanOrEqual(1e-13);
    }
}

describe('ModifiedRelativeStrengthIndex', () => {
    const cases: [number, number, number, number[]][] = [
        [10, 48, 10, data.expectedL10_HP48_LP10_VALUE],
        [1, 48, 10, data.expectedL1_HP48_LP10_VALUE],
        [2, 48, 10, data.expectedL2_HP48_LP10_VALUE],
        [5, 48, 10, data.expectedL5_HP48_LP10_VALUE],
        [14, 48, 10, data.expectedL14_HP48_LP10_VALUE],
        [20, 48, 10, data.expectedL20_HP48_LP10_VALUE],
        [40, 48, 10, data.expectedL40_HP48_LP10_VALUE],
        [10, 48, 10.5, data.expectedL10_HP48_LP10_5_VALUE],
        [10, 80, 20, data.expectedL10_HP80_LP20_VALUE],
        [5, 24, 6, data.expectedL5_HP24_LP6_VALUE],
        [250, 48, 10, data.expectedL250_HP48_LP10_VALUE],
        [251, 48, 10, data.expectedL251_HP48_LP10_VALUE],
    ];
    for (const [length, highpassPeriod, smoothingPeriod, expected] of cases) {
        const params = { length, highpassPeriod, smoothingPeriod };
        it('matches the reference for ' + modifiedRelativeStrengthIndexMnemonic(params), () => {
            const indicator = new ModifiedRelativeStrengthIndex(params);
            expect(indicator.parameters).toEqual(jasmine.objectContaining(params));
            expect(indicator.warmupBars()).toBe(length + 1);
            expect(expected.length).toBe(data.testInput.length);
            for (const [i, sample] of data.testInput.entries()) {
                compare(indicator.update(sample), expected[i], i);
                compare(indicator.value, expected[i], i);
                expect(indicator.samplesSeen).toBe(i + 1);
                expect(indicator.isPrimed()).toBe(i >= length + 1);
            }
        });
    }

    it('guards both denominators and shifts held feedback', () => {
        const indicator = new ModifiedRelativeStrengthIndex({ length: 1 });
        compare(indicator.update(0), NaN, 0);
        compare(indicator.update(1), NaN, 1);
        expect(indicator.state.highPass).toBeGreaterThan(0);
        expect(indicator.state.filtered).toBeGreaterThan(0);
        expect(indicator.state.rawRatio).toBe(1);
        expect(indicator.state.value).toBe(0);
        expect(indicator.state.smoothingUpdated).toBeFalse();
        expect(indicator.update(2)).toBeGreaterThan(0);
        expect(indicator.state.smoothingUpdated).toBeTrue();

        // Seed output feedback and feed an exactly flat roofing window.
        indicator.reset();
        indicator['lastState'] = { ...indicator.state, denominator: 1, rawRatio: 0.6, value: 0.4 };
        indicator['olderValue'] = 0.3;
        indicator.update(0);
        expect(indicator.state).toEqual(jasmine.objectContaining({
            denominator: 0, rawRatio: 0.6, value: 0.4, smoothingUpdated: false,
        }));
        expect(indicator['olderValue']).toBe(0.4);
    });

    it('keeps overshoot and replays the same values after reset', () => {
        const indicator = new ModifiedRelativeStrengthIndex({ length: 5 });
        for (let pass = 0; pass < 2; pass++) {
            const output = data.testInput.map(sample => indicator.update(sample));
            expect(output.some(value => value < 0)).toBeTrue();
            expect(output.some(value => value > 1)).toBeTrue();
            for (const [i, value] of output.entries()) {
                compare(value, data.expectedL5_HP48_LP10_VALUE[i], i);
            }
            indicator.reset();
            expect(indicator.isPrimed()).toBeFalse();
            expect(indicator.samplesSeen).toBe(0);
            compare(indicator.value, NaN, 0);
            expect(indicator.state.value).toBe(0);
        }
    });

    it('preserves accepted state on missing and rejected samples', () => {
        const indicator = new ModifiedRelativeStrengthIndex();
        const control = new ModifiedRelativeStrengthIndex();
        for (const [i, sample] of data.testInput.entries()) {
            if ([0, 9, 15].includes(i)) {
                const { state, samplesSeen, value } = indicator;
                compare(indicator.update(NaN), NaN, i);
                for (const invalid of [Infinity, -Infinity]) {
                    expect(() => indicator.update(invalid)).toThrowError();
                }
                expect(indicator.state).toEqual(state);
                expect(indicator.samplesSeen).toBe(samplesSeen);
                compare(indicator.value, value, i);
            }
            compare(indicator.update(sample), control.update(sample), i);
        }
        compare(indicator.update(8e307), control.update(8e307), data.testInput.length);
        const state = indicator.state;
        expect(() => indicator.update(-1.7e308)).toThrowError();
        expect(indicator.state).toEqual(state);
        compare(indicator.update(90), control.update(90), data.testInput.length + 1);
        expect(indicator.state).toEqual(control.state);
    });

    it('rejects downstream overflow before advancing the roof', () => {
        const indicator = new ModifiedRelativeStrengthIndex({ length: 2 });
        const control = new ModifiedRelativeStrengthIndex({ length: 2 });
        indicator['history'][0] = -1e308;
        indicator['history'][1] = 1e308;
        expect(() => indicator.update(1)).toThrowError();
        expect(indicator.samplesSeen).toBe(0);
        expect(indicator['history']).toEqual([-1e308, 1e308]);
        indicator['history'].fill(0);
        indicator.update(1);
        control.update(1);
        expect(indicator.state).toEqual(control.state);
    });

    it('routes all entity inputs and preserves timestamps', () => {
        const indicator = new ModifiedRelativeStrengthIndex({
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
                compare(scalar.value, data.expectedL10_HP48_LP10_VALUE[i], i);
            }
        }
    });

    it('describes the scalar output and builds component mnemonics', () => {
        const bar = { barComponent: BarComponent.Open };
        const quote = { quoteComponent: QuoteComponent.Bid };
        const trade = { tradeComponent: TradeComponent.Volume };
        const mnemonics: [ModifiedRelativeStrengthIndexParams, string][] = [
            [{}, ''], [bar, ', o'], [quote, ', b'], [trade, ', v'],
            [{ ...bar, ...quote }, ', o, b'], [{ ...bar, ...trade }, ', o, v'], [{ ...quote, ...trade }, ', b, v'],
        ];
        expect(modifiedRelativeStrengthIndexMnemonic(defaultParams())).toBe('modrsi(10, 48, 10)');
        for (const [components, suffix] of mnemonics) {
            const metadata = new ModifiedRelativeStrengthIndex({ smoothingPeriod: 10.5, ...components }).metadata();
            const mnemonic = 'modrsi(10, 48, 10.5' + suffix + ')';
            expect(metadata.identifier).toBe(IndicatorIdentifier.ModifiedRelativeStrengthIndex);
            expect(metadata.mnemonic).toBe(mnemonic);
            expect(metadata.description).toContain('MODRSI');
            expect(metadata.outputs).toEqual([
                jasmine.objectContaining({ mnemonic, shape: Shape.Scalar, kind: ModifiedRelativeStrengthIndexOutput.VALUE }),
            ]);
        }
    });

    it('uses factory defaults and validates overrides', () => {
        const id = IndicatorIdentifier.ModifiedRelativeStrengthIndex;
        expect(createIndicator(id, {}).metadata().mnemonic).toBe('modrsi(10, 48, 10)');
        expect(createIndicator(id, { length: 2, highpassPeriod: 24.5, smoothingPeriod: 10.5 }).metadata().mnemonic)
            .toBe('modrsi(2, 24.5, 10.5)');
        for (const params of [
            { length: 0 }, { length: -1 }, { length: 1.5 }, { length: null },
            { highpassPeriod: 4.9 }, { highpassPeriod: true }, { highpassPeriod: Infinity },
            { smoothingPeriod: 1.9 }, { smoothingPeriod: 1e300 }, { unknown: 1 },
        ]) {
            expect(() => createIndicator(id, params)).toThrowError();
        }
    });
});
