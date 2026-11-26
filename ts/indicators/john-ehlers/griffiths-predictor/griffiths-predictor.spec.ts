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
    GriffithsPredictor,
    GriffithsPredictorMode,
    GriffithsPredictorOutput,
    GriffithsPredictorParams,
    defaultParams,
    griffithsPredictorMnemonic,
    griffithsPredictorPredictionMnemonic,
} from './griffiths-predictor';
import * as testdata from './testdata';

const FIXTURE_TOLERANCE = 2e-13;

interface ReferenceCase {
    readonly name: string;
    readonly params: GriffithsPredictorParams;
    readonly expectedSignal: readonly number[];
    readonly expectedPred: readonly number[];
}

const REFERENCE_CASES: readonly ReferenceCase[] = [
    { name: 'LB18_UB40_L18_BF1_V0', params: { lowerBound: 18, upperBound: 40, length: 18, barsForward: 1, predictorMode: 'article' }, expectedSignal: testdata.expectedLB18_UB40_L18_BF1_V0_SIGNAL, expectedPred: testdata.expectedLB18_UB40_L18_BF1_V0_PRED },
    { name: 'LB18_UB40_L18_BF1_V1', params: { lowerBound: 18, upperBound: 40, length: 18, barsForward: 1, predictorMode: 'tradestation' }, expectedSignal: testdata.expectedLB18_UB40_L18_BF1_V1_SIGNAL, expectedPred: testdata.expectedLB18_UB40_L18_BF1_V1_PRED },
    { name: 'LB18_UB40_L18_BF2_V0', params: { lowerBound: 18, upperBound: 40, length: 18, barsForward: 2, predictorMode: 'article' }, expectedSignal: testdata.expectedLB18_UB40_L18_BF2_V0_SIGNAL, expectedPred: testdata.expectedLB18_UB40_L18_BF2_V0_PRED },
    { name: 'LB18_UB40_L18_BF2_V1', params: { lowerBound: 18, upperBound: 40, length: 18, barsForward: 2, predictorMode: 'tradestation' }, expectedSignal: testdata.expectedLB18_UB40_L18_BF2_V1_SIGNAL, expectedPred: testdata.expectedLB18_UB40_L18_BF2_V1_PRED },
    { name: 'LB18_UB40_L18_BF3_V0', params: { lowerBound: 18, upperBound: 40, length: 18, barsForward: 3, predictorMode: 'article' }, expectedSignal: testdata.expectedLB18_UB40_L18_BF3_V0_SIGNAL, expectedPred: testdata.expectedLB18_UB40_L18_BF3_V0_PRED },
    { name: 'LB18_UB40_L18_BF3_V1', params: { lowerBound: 18, upperBound: 40, length: 18, barsForward: 3, predictorMode: 'tradestation' }, expectedSignal: testdata.expectedLB18_UB40_L18_BF3_V1_SIGNAL, expectedPred: testdata.expectedLB18_UB40_L18_BF3_V1_PRED },
    { name: 'LB18_UB40_L18_BF5_V0', params: { lowerBound: 18, upperBound: 40, length: 18, barsForward: 5, predictorMode: 'article' }, expectedSignal: testdata.expectedLB18_UB40_L18_BF5_V0_SIGNAL, expectedPred: testdata.expectedLB18_UB40_L18_BF5_V0_PRED },
    { name: 'LB18_UB40_L18_BF5_V1', params: { lowerBound: 18, upperBound: 40, length: 18, barsForward: 5, predictorMode: 'tradestation' }, expectedSignal: testdata.expectedLB18_UB40_L18_BF5_V1_SIGNAL, expectedPred: testdata.expectedLB18_UB40_L18_BF5_V1_PRED },
    { name: 'LB18_UB40_L40_BF1_V0', params: { lowerBound: 18, upperBound: 40, length: 40, barsForward: 1, predictorMode: 'article' }, expectedSignal: testdata.expectedLB18_UB40_L40_BF1_V0_SIGNAL, expectedPred: testdata.expectedLB18_UB40_L40_BF1_V0_PRED },
    { name: 'LB18_UB40_L40_BF1_V1', params: { lowerBound: 18, upperBound: 40, length: 40, barsForward: 1, predictorMode: 'tradestation' }, expectedSignal: testdata.expectedLB18_UB40_L40_BF1_V1_SIGNAL, expectedPred: testdata.expectedLB18_UB40_L40_BF1_V1_PRED },
    { name: 'LB18_UB40_L40_BF2_V0', params: { lowerBound: 18, upperBound: 40, length: 40, barsForward: 2, predictorMode: 'article' }, expectedSignal: testdata.expectedLB18_UB40_L40_BF2_V0_SIGNAL, expectedPred: testdata.expectedLB18_UB40_L40_BF2_V0_PRED },
    { name: 'LB18_UB40_L40_BF2_V1', params: { lowerBound: 18, upperBound: 40, length: 40, barsForward: 2, predictorMode: 'tradestation' }, expectedSignal: testdata.expectedLB18_UB40_L40_BF2_V1_SIGNAL, expectedPred: testdata.expectedLB18_UB40_L40_BF2_V1_PRED },
    { name: 'LB18_UB40_L40_BF3_V0', params: { lowerBound: 18, upperBound: 40, length: 40, barsForward: 3, predictorMode: 'article' }, expectedSignal: testdata.expectedLB18_UB40_L40_BF3_V0_SIGNAL, expectedPred: testdata.expectedLB18_UB40_L40_BF3_V0_PRED },
    { name: 'LB18_UB40_L40_BF3_V1', params: { lowerBound: 18, upperBound: 40, length: 40, barsForward: 3, predictorMode: 'tradestation' }, expectedSignal: testdata.expectedLB18_UB40_L40_BF3_V1_SIGNAL, expectedPred: testdata.expectedLB18_UB40_L40_BF3_V1_PRED },
    { name: 'LB18_UB40_L40_BF5_V0', params: { lowerBound: 18, upperBound: 40, length: 40, barsForward: 5, predictorMode: 'article' }, expectedSignal: testdata.expectedLB18_UB40_L40_BF5_V0_SIGNAL, expectedPred: testdata.expectedLB18_UB40_L40_BF5_V0_PRED },
    { name: 'LB18_UB40_L40_BF5_V1', params: { lowerBound: 18, upperBound: 40, length: 40, barsForward: 5, predictorMode: 'tradestation' }, expectedSignal: testdata.expectedLB18_UB40_L40_BF5_V1_SIGNAL, expectedPred: testdata.expectedLB18_UB40_L40_BF5_V1_PRED },
    { name: 'LB10_UB40_L54_BF1_V0', params: { lowerBound: 10, upperBound: 40, length: 54, barsForward: 1, predictorMode: 'article' }, expectedSignal: testdata.expectedLB10_UB40_L54_BF1_V0_SIGNAL, expectedPred: testdata.expectedLB10_UB40_L54_BF1_V0_PRED },
    { name: 'LB10_UB40_L54_BF1_V1', params: { lowerBound: 10, upperBound: 40, length: 54, barsForward: 1, predictorMode: 'tradestation' }, expectedSignal: testdata.expectedLB10_UB40_L54_BF1_V1_SIGNAL, expectedPred: testdata.expectedLB10_UB40_L54_BF1_V1_PRED },
    { name: 'LB10_UB40_L54_BF2_V0', params: { lowerBound: 10, upperBound: 40, length: 54, barsForward: 2, predictorMode: 'article' }, expectedSignal: testdata.expectedLB10_UB40_L54_BF2_V0_SIGNAL, expectedPred: testdata.expectedLB10_UB40_L54_BF2_V0_PRED },
    { name: 'LB10_UB40_L54_BF2_V1', params: { lowerBound: 10, upperBound: 40, length: 54, barsForward: 2, predictorMode: 'tradestation' }, expectedSignal: testdata.expectedLB10_UB40_L54_BF2_V1_SIGNAL, expectedPred: testdata.expectedLB10_UB40_L54_BF2_V1_PRED },
    { name: 'LB10_UB40_L54_BF3_V0', params: { lowerBound: 10, upperBound: 40, length: 54, barsForward: 3, predictorMode: 'article' }, expectedSignal: testdata.expectedLB10_UB40_L54_BF3_V0_SIGNAL, expectedPred: testdata.expectedLB10_UB40_L54_BF3_V0_PRED },
    { name: 'LB10_UB40_L54_BF3_V1', params: { lowerBound: 10, upperBound: 40, length: 54, barsForward: 3, predictorMode: 'tradestation' }, expectedSignal: testdata.expectedLB10_UB40_L54_BF3_V1_SIGNAL, expectedPred: testdata.expectedLB10_UB40_L54_BF3_V1_PRED },
    { name: 'LB10_UB40_L54_BF5_V0', params: { lowerBound: 10, upperBound: 40, length: 54, barsForward: 5, predictorMode: 'article' }, expectedSignal: testdata.expectedLB10_UB40_L54_BF5_V0_SIGNAL, expectedPred: testdata.expectedLB10_UB40_L54_BF5_V0_PRED },
    { name: 'LB10_UB40_L54_BF5_V1', params: { lowerBound: 10, upperBound: 40, length: 54, barsForward: 5, predictorMode: 'tradestation' }, expectedSignal: testdata.expectedLB10_UB40_L54_BF5_V1_SIGNAL, expectedPred: testdata.expectedLB10_UB40_L54_BF5_V1_PRED },
    { name: 'LB12_UB24_L24_BF1_V0', params: { lowerBound: 12, upperBound: 24, length: 24, barsForward: 1, predictorMode: 'article' }, expectedSignal: testdata.expectedLB12_UB24_L24_BF1_V0_SIGNAL, expectedPred: testdata.expectedLB12_UB24_L24_BF1_V0_PRED },
    { name: 'LB12_UB24_L24_BF1_V1', params: { lowerBound: 12, upperBound: 24, length: 24, barsForward: 1, predictorMode: 'tradestation' }, expectedSignal: testdata.expectedLB12_UB24_L24_BF1_V1_SIGNAL, expectedPred: testdata.expectedLB12_UB24_L24_BF1_V1_PRED },
    { name: 'LB12_UB24_L24_BF2_V0', params: { lowerBound: 12, upperBound: 24, length: 24, barsForward: 2, predictorMode: 'article' }, expectedSignal: testdata.expectedLB12_UB24_L24_BF2_V0_SIGNAL, expectedPred: testdata.expectedLB12_UB24_L24_BF2_V0_PRED },
    { name: 'LB12_UB24_L24_BF2_V1', params: { lowerBound: 12, upperBound: 24, length: 24, barsForward: 2, predictorMode: 'tradestation' }, expectedSignal: testdata.expectedLB12_UB24_L24_BF2_V1_SIGNAL, expectedPred: testdata.expectedLB12_UB24_L24_BF2_V1_PRED },
    { name: 'LB12_UB24_L24_BF3_V0', params: { lowerBound: 12, upperBound: 24, length: 24, barsForward: 3, predictorMode: 'article' }, expectedSignal: testdata.expectedLB12_UB24_L24_BF3_V0_SIGNAL, expectedPred: testdata.expectedLB12_UB24_L24_BF3_V0_PRED },
    { name: 'LB12_UB24_L24_BF3_V1', params: { lowerBound: 12, upperBound: 24, length: 24, barsForward: 3, predictorMode: 'tradestation' }, expectedSignal: testdata.expectedLB12_UB24_L24_BF3_V1_SIGNAL, expectedPred: testdata.expectedLB12_UB24_L24_BF3_V1_PRED },
    { name: 'LB12_UB24_L24_BF5_V0', params: { lowerBound: 12, upperBound: 24, length: 24, barsForward: 5, predictorMode: 'article' }, expectedSignal: testdata.expectedLB12_UB24_L24_BF5_V0_SIGNAL, expectedPred: testdata.expectedLB12_UB24_L24_BF5_V0_PRED },
    { name: 'LB12_UB24_L24_BF5_V1', params: { lowerBound: 12, upperBound: 24, length: 24, barsForward: 5, predictorMode: 'tradestation' }, expectedSignal: testdata.expectedLB12_UB24_L24_BF5_V1_SIGNAL, expectedPred: testdata.expectedLB12_UB24_L24_BF5_V1_PRED },
];

function expectCloseOrNaN(actual: number, expected: number, label: string): void {
    if (Number.isNaN(expected)) {
        expect(Number.isNaN(actual)).withContext(`${label}: expected NaN, got ${actual}`).toBeTrue();
    } else {
        expect(Number.isNaN(actual)).withContext(`${label}: got NaN, expected ${expected}`).toBeFalse();
        expect(Math.abs(actual - expected)).withContext(label).toBeLessThanOrEqual(FIXTURE_TOLERANCE);
    }
}

describe('GriffithsPredictor', () => {
    it('matches all 32 reference parameter combinations', () => {
        expect(REFERENCE_CASES.length).toBe(32);
        for (const reference of REFERENCE_CASES) {
            const indicator = new GriffithsPredictor(reference.params);
            const length = reference.params.length ?? 18;
            const primeCount = Math.max(4, length);

            for (let barIndex = 0; barIndex < testdata.testInput.length; barIndex++) {
                const computed = indicator.update(testdata.testInput[barIndex]);
                expect(indicator.isPrimed()).toBe(barIndex + 1 >= primeCount);
                expectCloseOrNaN(computed.signal, reference.expectedSignal[barIndex], `${reference.name}[${barIndex}] signal`);
                expectCloseOrNaN(computed.prediction, reference.expectedPred[barIndex], `${reference.name}[${barIndex}] prediction`);
                expectCloseOrNaN(indicator.signal, reference.expectedSignal[barIndex], `${reference.name}[${barIndex}] getter signal`);
                expectCloseOrNaN(indicator.prediction, reference.expectedPred[barIndex], `${reference.name}[${barIndex}] getter prediction`);
            }

            const state = indicator.state;
            expect(state.coefficients.length).toBe(length + 1);
            expect(state.coefficients[0]).toBe(0.0);
            expect(state.coefficients[length]).toBe(0.0);
        }
    });

    it('builds mnemonics, metadata, and descriptor accurately', () => {
        const cases: Array<[GriffithsPredictorParams | undefined, string, string]> = [
            [undefined, 'gp(18, 40, 18, 2)', 'gp-pred(18, 40, 18, 2)'],
            [defaultParams(), 'gp(18, 40, 18, 2)', 'gp-pred(18, 40, 18, 2)'],
            [
                {
                    lowerBound: 18,
                    upperBound: 40,
                    length: 18,
                    barsForward: 2,
                    predictorMode: GriffithsPredictorMode.Article,
                    barComponent: DefaultBarComponent,
                    quoteComponent: DefaultQuoteComponent,
                    tradeComponent: DefaultTradeComponent,
                },
                'gp(18, 40, 18, 2)',
                'gp-pred(18, 40, 18, 2)',
            ],
            [
                { predictorMode: GriffithsPredictorMode.TradeStation },
                'gp(18, 40, 18, 2, tradestation)',
                'gp-pred(18, 40, 18, 2, tradestation)',
            ],
            [
                { lowerBound: 12, upperBound: 24, length: 24, barsForward: 3, barComponent: BarComponent.Median },
                'gp(12, 24, 24, 3, hl/2)',
                'gp-pred(12, 24, 24, 3, hl/2)',
            ],
            [
                { lowerBound: 12, upperBound: 24, length: 24, barsForward: 3, quoteComponent: QuoteComponent.Bid },
                'gp(12, 24, 24, 3, b)',
                'gp-pred(12, 24, 24, 3, b)',
            ],
            [
                { lowerBound: 12, upperBound: 24, length: 24, barsForward: 3, tradeComponent: TradeComponent.Volume },
                'gp(12, 24, 24, 3, v)',
                'gp-pred(12, 24, 24, 3, v)',
            ],
            [
                {
                    lowerBound: 12,
                    upperBound: 24,
                    length: 24,
                    barsForward: 3,
                    barComponent: BarComponent.Typical,
                    quoteComponent: QuoteComponent.Ask,
                },
                'gp(12, 24, 24, 3, hlc/3, a)',
                'gp-pred(12, 24, 24, 3, hlc/3, a)',
            ],
            [
                {
                    lowerBound: 12,
                    upperBound: 24,
                    length: 24,
                    barsForward: 3,
                    predictorMode: GriffithsPredictorMode.TradeStation,
                    barComponent: BarComponent.Weighted,
                    quoteComponent: QuoteComponent.WeightedMid,
                    tradeComponent: TradeComponent.Volume,
                },
                'gp(12, 24, 24, 3, tradestation, hlcc/4, (bas+abs)/(bs+as), v)',
                'gp-pred(12, 24, 24, 3, tradestation, hlcc/4, (bas+abs)/(bs+as), v)',
            ],
        ];

        for (const [params, wantMain, wantPred] of cases) {
            expect(griffithsPredictorMnemonic(params)).toBe(wantMain);
            expect(griffithsPredictorPredictionMnemonic(params)).toBe(wantPred);
        }

        const indicator = GriffithsPredictor.default();
        const meta = indicator.metadata();
        expect(meta.identifier).toBe(IndicatorIdentifier.GriffithsPredictor);
        expect(meta.mnemonic).toBe('gp(18, 40, 18, 2)');
        expect(meta.description).toBe('Griffiths predictor gp(18, 40, 18, 2)');
        expect(meta.outputs.length).toBe(2);
        expect(meta.outputs[0].kind).toBe(GriffithsPredictorOutput.Signal);
        expect(meta.outputs[0].shape).toBe(Shape.Scalar);
        expect(meta.outputs[0].mnemonic).toBe('gp(18, 40, 18, 2)');
        expect(meta.outputs[1].kind).toBe(GriffithsPredictorOutput.Prediction);
        expect(meta.outputs[1].shape).toBe(Shape.Scalar);
        expect(meta.outputs[1].mnemonic).toBe('gp-pred(18, 40, 18, 2)');

        const descriptor = descriptorOf(IndicatorIdentifier.GriffithsPredictor);
        expect(descriptor).toBeDefined();
        expect(descriptor!.family).toBe('John Ehlers');
        expect(descriptor!.adaptivity).toBe(Adaptivity.Adaptive);
        expect(descriptor!.inputRequirement).toBe(InputRequirement.ScalarInput);
        expect(descriptor!.volumeUsage).toBe(VolumeUsage.NoVolume);
        expect(descriptor!.outputs.length).toBe(2);
        expect(descriptor!.outputs[0].role).toBe(Role.Oscillator);
        expect(descriptor!.outputs[0].pane).toBe(Pane.Own);
        expect(descriptor!.outputs[1].role).toBe(Role.Signal);
        expect(descriptor!.outputs[1].pane).toBe(Pane.Own);
    });

    it('routes entity updates and isolates forecast horizon and shift mode from LMS state', () => {
        const barIndicator = new GriffithsPredictor({ barComponent: BarComponent.Open });
        const directOpen = GriffithsPredictor.default();
        const quoteIndicator = new GriffithsPredictor({ quoteComponent: QuoteComponent.Weighted });
        const directQuote = GriffithsPredictor.default();
        const tradeIndicator = new GriffithsPredictor({ tradeComponent: TradeComponent.Volume });
        const directTrade = GriffithsPredictor.default();

        for (let barIndex = 0; barIndex < 40; barIndex++) {
            const stamp = new Date(Date.UTC(2026, 0, 1 + barIndex));
            const bar = new Bar({
                time: stamp,
                open: testdata.testOpen[barIndex],
                high: testdata.testHigh[barIndex],
                low: testdata.testLow[barIndex],
                close: testdata.testInput[barIndex],
                volume: 1000.0,
            });
            const wrapped = barIndicator.updateBar(bar);
            const direct = directOpen.update(testdata.testOpen[barIndex]);
            expect(wrapped.length).toBe(2);
            const signalScalar = wrapped[GriffithsPredictorOutput.Signal] as Scalar;
            const predScalar = wrapped[GriffithsPredictorOutput.Prediction] as Scalar;
            expect(signalScalar.time).toBe(stamp);
            expect(predScalar.time).toBe(stamp);
            expectCloseOrNaN(signalScalar.value, direct.signal, 'bar signal');
            expectCloseOrNaN(predScalar.value, direct.prediction, 'bar prediction');

            const quote = new Quote({
                time: stamp,
                bidPrice: testdata.testInput[barIndex] - 0.5,
                askPrice: testdata.testInput[barIndex] + 0.5,
                bidSize: 200.0,
                askSize: 600.0,
            });
            const quoteWrapped = quoteIndicator.updateQuote(quote);
            const quoteRef = directQuote.update(quote.weighted());
            expectCloseOrNaN((quoteWrapped[0] as Scalar).value, quoteRef.signal, 'quote signal');
            expectCloseOrNaN((quoteWrapped[1] as Scalar).value, quoteRef.prediction, 'quote pred');

            const trade = new Trade({
                time: stamp,
                price: testdata.testInput[barIndex],
                volume: testdata.testInput[barIndex] * 10.0,
            });
            const tradeWrapped = tradeIndicator.updateTrade(trade);
            const tradeRef = directTrade.update(trade.volume);
            expectCloseOrNaN((tradeWrapped[0] as Scalar).value, tradeRef.signal, 'trade signal');
            expectCloseOrNaN((tradeWrapped[1] as Scalar).value, tradeRef.prediction, 'trade pred');
        }

        const oneArticle = new GriffithsPredictor({ barsForward: 1, predictorMode: 'article' });
        const oneTS = new GriffithsPredictor({ barsForward: 1, predictorMode: 'tradestation' });
        const fiveArticle = new GriffithsPredictor({ barsForward: 5, predictorMode: 'article' });
        const fiveTS = new GriffithsPredictor({ barsForward: 5, predictorMode: 'tradestation' });

        let diverged = false;
        for (const price of testdata.testInput) {
            const outOneA = oneArticle.update(price);
            const outOneT = oneTS.update(price);
            expectCloseOrNaN(outOneA.prediction, outOneT.prediction, 'bf=1 pred');

            const outFiveA = fiveArticle.update(price);
            const outFiveT = fiveTS.update(price);
            expect(oneArticle.state).toEqual(oneTS.state);
            expect(oneArticle.state).toEqual(fiveArticle.state);
            expect(fiveArticle.state).toEqual(fiveTS.state);
            if (fiveArticle.isPrimed() && Math.abs(outFiveA.prediction - outFiveT.prediction) > 1e-8) {
                diverged = true;
            }
        }
        expect(diverged).toBeTrue();
    });

    it('handles NaN, overflow atomicity, reset, validation, and factory creation', () => {
        const subject = GriffithsPredictor.default();
        const clean = GriffithsPredictor.default();
        for (let barIndex = 0; barIndex < 50; barIndex++) {
            if (barIndex === 0 || barIndex === 17 || barIndex === 25) {
                const beforeState = subject.state;
                const nanOut = subject.update(Number.NaN);
                expect(Number.isNaN(nanOut.signal)).toBeTrue();
                expect(Number.isNaN(nanOut.prediction)).toBeTrue();
                expect(subject.state).toEqual(beforeState);
            }
            const subOut = subject.update(testdata.testInput[barIndex]);
            const cleanOut = clean.update(testdata.testInput[barIndex]);
            expectCloseOrNaN(subOut.signal, cleanOut.signal, 'nan skip sig');
            expectCloseOrNaN(subOut.prediction, cleanOut.prediction, 'nan skip pred');
        }

        const snapshot = subject.state;
        expect(() => subject.update(Number.POSITIVE_INFINITY)).toThrow();
        expect(() => subject.update('100' as unknown as number)).toThrow();
        expect(subject.state).toEqual(snapshot);

        const overflowInd = GriffithsPredictor.default();
        overflowInd.update(0.0);
        overflowInd.update(0.0);
        overflowInd.update(-1e308);
        const overflowBefore = overflowInd.state;
        expect(() => overflowInd.update(1e308)).toThrow();
        expect(overflowInd.state).toEqual(overflowBefore);

        subject.reset();
        const fresh = GriffithsPredictor.default();
        expect(subject.state).toEqual(fresh.state);
        for (const price of testdata.testInput.slice(0, 30)) {
            expectCloseOrNaN(subject.update(price).prediction, fresh.update(price).prediction, 'post-reset');
        }

        const defaultFactory = createIndicator(IndicatorIdentifier.GriffithsPredictor);
        expect(defaultFactory.metadata().mnemonic).toBe('gp(18, 40, 18, 2)');

        const customFactory = createIndicator(IndicatorIdentifier.GriffithsPredictor, {
            lowerBound: 12,
            upperBound: 24,
            length: 24,
            barsForward: 3,
            predictorMode: 'tradestation',
            barComponent: BarComponent.Median,
        });
        expect(customFactory.metadata().mnemonic).toBe('gp(12, 24, 24, 3, tradestation, hl/2)');

        const invalidParams: unknown[] = [
            { lowerBound: 2 },
            { lowerBound: 40, upperBound: 40 },
            { upperBound: 201 },
            { length: 1 },
            { length: 201 },
            { length: 2.5 },
            { barsForward: 0 },
            { barsForward: 201 },
            { predictorMode: 'unknown' },
            { lowerBound: null },
            { unknownField: 1 },
        ];
        for (const bad of invalidParams) {
            expect(() => createIndicator(IndicatorIdentifier.GriffithsPredictor, bad as Record<string, unknown>)).toThrow();
        }
    });
});
