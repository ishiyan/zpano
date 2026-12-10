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
import { FourierSeriesAnalysis, FourierSeriesAnalysisParams, FourierSeriesOutput, defaultParams } from './fourier-series-analysis.js';
import * as data from './testdata.js';

const cases: [number, number[], number[]][] = [
    [20, data.expectedF20_WAVE, data.expectedF20_ROC],
    [7, data.expectedF7_WAVE, data.expectedF7_ROC],
    [8, data.expectedF8_WAVE, data.expectedF8_ROC],
    [9, data.expectedF9_WAVE, data.expectedF9_ROC],
    [10, data.expectedF10_WAVE, data.expectedF10_ROC],
    [12, data.expectedF12_WAVE, data.expectedF12_ROC],
    [14, data.expectedF14_WAVE, data.expectedF14_ROC],
    [16, data.expectedF16_WAVE, data.expectedF16_ROC],
    [19, data.expectedF19_WAVE, data.expectedF19_ROC],
    [21, data.expectedF21_WAVE, data.expectedF21_ROC],
    [24, data.expectedF24_WAVE, data.expectedF24_ROC],
    [30, data.expectedF30_WAVE, data.expectedF30_ROC],
    [40, data.expectedF40_WAVE, data.expectedF40_ROC],
    [60, data.expectedF60_WAVE, data.expectedF60_ROC],
    [80, data.expectedF80_WAVE, data.expectedF80_ROC],
    [100, data.expectedF100_WAVE, data.expectedF100_ROC],
    [200, data.expectedF200_WAVE, data.expectedF200_ROC],
    [250, data.expectedF250_WAVE, data.expectedF250_ROC],
    [252, data.expectedF252_WAVE, data.expectedF252_ROC],
    [253, data.expectedF253_WAVE, data.expectedF253_ROC],
];
function checkValue(actual: number, expected: number): void {
    if (Number.isNaN(expected)) {
        if (!Number.isNaN(actual)) throw new Error(`expected NaN, got ${actual}`);
    } else if (!Number.isFinite(actual) || Math.abs(actual - expected) > 1e-13) {
        throw new Error(`expected ${expected}, got ${actual}, difference ${actual - expected}`);
    }
}
function checkPair(actual: FourierSeriesOutput, expected: FourierSeriesOutput): void {
    checkValue(actual.wave, expected.wave); checkValue(actual.roc, expected.roc);
}

describe('FourierSeriesAnalysis', () => {
    for (const [fundamental, wave, roc] of cases) {
        it(`matches both fixtures and reset replay for F${fundamental}`, () => {
            const subject = new FourierSeriesAnalysis({ fundamental });
            expect(wave.length).toBe(252); expect(roc.length).toBe(252);
            for (let replay = 0; replay < 2; replay++) {
                subject.reset(); expect(subject.isPrimed()).toBeFalse();
                data.testInput.forEach((price, i) => {
                    if (i === 3 || i === fundamental - 1) {
                        const skipped = subject.update(NaN);
                        expect(Number.isNaN(skipped.wave) && Number.isNaN(skipped.roc)).toBeTrue();
                    }
                    const output = subject.update(price);
                    checkValue(output.wave, wave[i]); checkValue(output.roc, roc[i]);
                    expect(subject.isPrimed()).toBe(i + 1 >= fundamental);
                });
            }
        });
    }
    it('uses immutable default configuration and registered metadata', () => {
        const params = defaultParams();
        const subject = new FourierSeriesAnalysis(params);
        params.fundamental = 7;
        expect(subject.fundamental).toBe(20); expect(subject.bandwidth).toBe(0.1);
        expect(Object.isFrozen(subject.parameters)).toBeTrue();
        const meta = subject.metadata();
        expect(meta.identifier).toBe(IndicatorIdentifier.FourierSeriesAnalysis);
        expect(meta.mnemonic).toBe('fsa(20)');
        expect(meta.description).toContain('FSA');
        expect(meta.outputs.map(output => output.kind)).toEqual([0, 1]);
        expect(meta.outputs.map(output => output.shape)).toEqual([Shape.Scalar, Shape.Scalar]);
        expect(meta.outputs.map(output => output.mnemonic)).toEqual(['fsa(20)', 'fsa-roc(20)']);
    });
    it('formats default, individual, and pairwise components', () => {
        const choices: [FourierSeriesAnalysisParams, string][] = [
            [{}, 'fsa(20)'], [{ barComponent: BarComponent.Open }, 'fsa(20, o)'],
            [{ barComponent: BarComponent.High }, 'fsa(20, h)'],
            [{ quoteComponent: QuoteComponent.Bid }, 'fsa(20, b)'],
            [{ tradeComponent: TradeComponent.Volume }, 'fsa(20, v)'],
            [{ barComponent: BarComponent.High, quoteComponent: QuoteComponent.Bid }, 'fsa(20, h, b)'],
            [{ barComponent: BarComponent.High, tradeComponent: TradeComponent.Volume }, 'fsa(20, h, v)'],
            [{ quoteComponent: QuoteComponent.Bid, tradeComponent: TradeComponent.Volume }, 'fsa(20, b, v)'],
        ];
        for (const [params, mnemonic] of choices) expect(new FourierSeriesAnalysis(params).metadata().mnemonic).toBe(mnemonic);
    });
    it('routes each selected entity component and preserves timestamps', () => {
        const time = new Date('2026-01-01T00:00:00Z');
        for (const kind of ['scalar', 'bar', 'quote', 'trade']) {
            const subject = new FourierSeriesAnalysis({ barComponent: BarComponent.High, quoteComponent: QuoteComponent.Bid, tradeComponent: TradeComponent.Volume });
            data.testInput.forEach((price, i) => {
                const outputs = kind === 'scalar' ? subject.updateScalar(new Scalar({ time, value: price })) :
                    kind === 'bar' ? subject.updateBar(new Bar({ time, open: 1, high: price, low: 2, close: 3, volume: 4 })) :
                    kind === 'quote' ? subject.updateQuote(new Quote({ time, bidPrice: price, askPrice: 1, bidSize: 2, askSize: 3 })) :
                    subject.updateTrade(new Trade({ time, price: 1, volume: price }));
                expect(outputs.length).toBe(2);
                const wave = outputs[0] as Scalar, roc = outputs[1] as Scalar;
                expect(wave.time).toBe(time); expect(roc.time).toBe(time);
                checkValue(wave.value, data.expectedF20_WAVE[i]); checkValue(roc.value, data.expectedF20_ROC[i]);
            });
        }
    });
    it('skips NaN and rejects infinity and overflow without changing state', () => {
        const subject = new FourierSeriesAnalysis(), oracle = new FourierSeriesAnalysis();
        data.testInput.slice(0, 30).forEach(price => { subject.update(price); oracle.update(price); });
        const previous = subject.output;
        const skipped = subject.update(NaN);
        expect(Number.isNaN(skipped.wave) && Number.isNaN(skipped.roc)).toBeTrue();
        for (const sample of [Infinity, -Infinity, 1e308]) expect(() => subject.update(sample)).toThrowError();
        checkPair(subject.output, previous);
        data.testInput.slice(30).forEach(price => checkPair(subject.update(price), oracle.update(price)));
    });
    it('primes constant streams to zero and preserves Wave when power is exactly zero', () => {
        const subject = new FourierSeriesAnalysis({ fundamental: 7 });
        for (let i = 0; i < 12; i++) {
            const output = subject.update(100);
            if (i >= 6) expect(output.wave).toBe(0);
            if (i >= 8) expect(output.roc).toBe(0);
        }
        subject.reset(); (subject as any).wave1 = 3;
        for (let i = 0; i < 7; i++) subject.update(100);
        expect(subject.wave).toBe(3);
    });
    it('validates configuration and factory overrides', () => {
        for (const fundamental of [true, false, 0, -1, 6, 7.5, NaN, Infinity, '20', null, 1e12]) {
            expect(() => new FourierSeriesAnalysis({ fundamental } as any)).toThrowError();
            expect(() => createIndicator(IndicatorIdentifier.FourierSeriesAnalysis, { fundamental })).toThrowError();
        }
        expect(() => createIndicator(IndicatorIdentifier.FourierSeriesAnalysis, { bandwidth: 0.2 })).toThrowError();
        expect(createIndicator(IndicatorIdentifier.FourierSeriesAnalysis).metadata().mnemonic).toBe('fsa(20)');
        expect(createIndicator(IndicatorIdentifier.FourierSeriesAnalysis, { barComponent: BarComponent.High }).metadata().mnemonic).toBe('fsa(20, h)');
    });
});
