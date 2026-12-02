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
    AutoCorrelationReversals,
    AutoCorrelationReversalsOutput,
    AutoCorrelationReversalsParams,
    AutoCorrelationReversalsSource,
    autoCorrelationReversalsMnemonic,
    autoCorrelationReversalsSignChangesMnemonic,
    defaultParams,
    formatNumber,
} from './auto-correlation-reversals';
import * as testdata from './testdata';

const FIXTURE_TOLERANCE = 5e-13;
const EXACT_TOLERANCE = 1e-14;

interface ReferenceCase {
    readonly name: string;
    readonly params: AutoCorrelationReversalsParams;
    readonly expectedReversal: readonly number[];
    readonly expectedSignChanges: readonly number[];
}

const REFERENCE_CASES: readonly ReferenceCase[] = [
    {
        name: 'L03_L148_A3_HP48_LP10_T24_SRCbook',
        params: {
            minLag: 3,
            maxLag: 48,
            averagingLength: 3,
            highpassPeriod: 48.0,
            smoothingPeriod: 10.0,
            signChangeThreshold: 24,
            source: AutoCorrelationReversalsSource.Book,
        },
        expectedReversal: testdata.expectedL03_L148_A3_HP48_LP10_T24_SRCbook_REVERSAL,
        expectedSignChanges: testdata.expectedL03_L148_A3_HP48_LP10_T24_SRCbook_SIGN_CHANGES,
    },
    {
        name: 'L03_L148_A0_HP48_LP10_T24_SRCbook',
        params: {
            minLag: 3,
            maxLag: 48,
            averagingLength: 0,
            highpassPeriod: 48.0,
            smoothingPeriod: 10.0,
            signChangeThreshold: 24,
            source: AutoCorrelationReversalsSource.Book,
        },
        expectedReversal: testdata.expectedL03_L148_A0_HP48_LP10_T24_SRCbook_REVERSAL,
        expectedSignChanges: testdata.expectedL03_L148_A0_HP48_LP10_T24_SRCbook_SIGN_CHANGES,
    },
    {
        name: 'L03_L148_A1_HP48_LP10_T24_SRCbook',
        params: {
            minLag: 3,
            maxLag: 48,
            averagingLength: 1,
            highpassPeriod: 48.0,
            smoothingPeriod: 10.0,
            signChangeThreshold: 24,
            source: AutoCorrelationReversalsSource.Book,
        },
        expectedReversal: testdata.expectedL03_L148_A1_HP48_LP10_T24_SRCbook_REVERSAL,
        expectedSignChanges: testdata.expectedL03_L148_A1_HP48_LP10_T24_SRCbook_SIGN_CHANGES,
    },
    {
        name: 'L03_L148_A2_HP48_LP10_T24_SRCbook',
        params: {
            minLag: 3,
            maxLag: 48,
            averagingLength: 2,
            highpassPeriod: 48.0,
            smoothingPeriod: 10.0,
            signChangeThreshold: 24,
            source: AutoCorrelationReversalsSource.Book,
        },
        expectedReversal: testdata.expectedL03_L148_A2_HP48_LP10_T24_SRCbook_REVERSAL,
        expectedSignChanges: testdata.expectedL03_L148_A2_HP48_LP10_T24_SRCbook_SIGN_CHANGES,
    },
    {
        name: 'L03_L148_A5_HP48_LP10_T24_SRCbook',
        params: {
            minLag: 3,
            maxLag: 48,
            averagingLength: 5,
            highpassPeriod: 48.0,
            smoothingPeriod: 10.0,
            signChangeThreshold: 24,
            source: AutoCorrelationReversalsSource.Book,
        },
        expectedReversal: testdata.expectedL03_L148_A5_HP48_LP10_T24_SRCbook_REVERSAL,
        expectedSignChanges: testdata.expectedL03_L148_A5_HP48_LP10_T24_SRCbook_SIGN_CHANGES,
    },
    {
        name: 'L03_L148_A100_HP48_LP10_T24_SRCbook',
        params: {
            minLag: 3,
            maxLag: 48,
            averagingLength: 100,
            highpassPeriod: 48.0,
            smoothingPeriod: 10.0,
            signChangeThreshold: 24,
            source: AutoCorrelationReversalsSource.Book,
        },
        expectedReversal: testdata.expectedL03_L148_A100_HP48_LP10_T24_SRCbook_REVERSAL,
        expectedSignChanges: testdata.expectedL03_L148_A100_HP48_LP10_T24_SRCbook_SIGN_CHANGES,
    },
    {
        name: 'L03_L148_A3_HP48_LP10_5_T24_SRCbook',
        params: {
            minLag: 3,
            maxLag: 48,
            averagingLength: 3,
            highpassPeriod: 48.0,
            smoothingPeriod: 10.5,
            signChangeThreshold: 24,
            source: AutoCorrelationReversalsSource.Book,
        },
        expectedReversal: testdata.expectedL03_L148_A3_HP48_LP10_5_T24_SRCbook_REVERSAL,
        expectedSignChanges: testdata.expectedL03_L148_A3_HP48_LP10_5_T24_SRCbook_SIGN_CHANGES,
    },
    {
        name: 'L03_L148_A3_HP48_LP20_T24_SRCbook',
        params: {
            minLag: 3,
            maxLag: 48,
            averagingLength: 3,
            highpassPeriod: 48.0,
            smoothingPeriod: 20.0,
            signChangeThreshold: 24,
            source: AutoCorrelationReversalsSource.Book,
        },
        expectedReversal: testdata.expectedL03_L148_A3_HP48_LP20_T24_SRCbook_REVERSAL,
        expectedSignChanges: testdata.expectedL03_L148_A3_HP48_LP20_T24_SRCbook_SIGN_CHANGES,
    },
    {
        name: 'L03_L148_A3_HP80_LP10_T24_SRCbook',
        params: {
            minLag: 3,
            maxLag: 48,
            averagingLength: 3,
            highpassPeriod: 80.0,
            smoothingPeriod: 10.0,
            signChangeThreshold: 24,
            source: AutoCorrelationReversalsSource.Book,
        },
        expectedReversal: testdata.expectedL03_L148_A3_HP80_LP10_T24_SRCbook_REVERSAL,
        expectedSignChanges: testdata.expectedL03_L148_A3_HP80_LP10_T24_SRCbook_SIGN_CHANGES,
    },
    {
        name: 'L03_L148_A3_HP80_LP10_T24_SRCconfigured_highpass',
        params: {
            minLag: 3,
            maxLag: 48,
            averagingLength: 3,
            highpassPeriod: 80.0,
            smoothingPeriod: 10.0,
            signChangeThreshold: 24,
            source: AutoCorrelationReversalsSource.ConfiguredHighpass,
        },
        expectedReversal: testdata.expectedL03_L148_A3_HP80_LP10_T24_SRCconfigured_highpass_REVERSAL,
        expectedSignChanges: testdata.expectedL03_L148_A3_HP80_LP10_T24_SRCconfigured_highpass_SIGN_CHANGES,
    },
    {
        name: 'L03_L124_A3_HP48_LP10_T12_SRCbook',
        params: {
            minLag: 3,
            maxLag: 24,
            averagingLength: 3,
            highpassPeriod: 48.0,
            smoothingPeriod: 10.0,
            signChangeThreshold: 12,
            source: AutoCorrelationReversalsSource.Book,
        },
        expectedReversal: testdata.expectedL03_L124_A3_HP48_LP10_T12_SRCbook_REVERSAL,
        expectedSignChanges: testdata.expectedL03_L124_A3_HP48_LP10_T12_SRCbook_SIGN_CHANGES,
    },
    {
        name: 'L03_L148_A203_HP48_LP10_T24_SRCbook',
        params: {
            minLag: 3,
            maxLag: 48,
            averagingLength: 203,
            highpassPeriod: 48.0,
            smoothingPeriod: 10.0,
            signChangeThreshold: 24,
            source: AutoCorrelationReversalsSource.Book,
        },
        expectedReversal: testdata.expectedL03_L148_A203_HP48_LP10_T24_SRCbook_REVERSAL,
        expectedSignChanges: testdata.expectedL03_L148_A203_HP48_LP10_T24_SRCbook_SIGN_CHANGES,
    },
];

function expectCloseOrNaN(
    actual: number,
    expected: number,
    tolerance = FIXTURE_TOLERANCE,
): void {
    if (Number.isNaN(expected)) {
        expect(Number.isNaN(actual)).toBeTrue();
        return;
    }
    expect(Number.isNaN(actual)).toBeFalse();
    const scale = Math.max(1.0, Math.abs(expected));
    expect(Math.abs(actual - expected)).toBeLessThanOrEqual(tolerance * scale);
}

describe('AutoCorrelationReversals', () => {
    for (const refCase of REFERENCE_CASES) {
        it(`matches reference fixture ${refCase.name}`, () => {
            const indicator = new AutoCorrelationReversals(refCase.params);
            const maxLag = refCase.params.maxLag ?? 48;
            const averagingLength = refCase.params.averagingLength ?? 3;
            const expectedWarmup = maxLag + (averagingLength > 0 ? averagingLength : maxLag);
            expect(indicator.warmupBars).toBe(expectedWarmup);
            expect(indicator.isPrimed()).toBeFalse();

            for (let barIndex = 0; barIndex < testdata.testInput.length; barIndex++) {
                const computed = indicator.update(testdata.testInput[barIndex]!);
                expect(indicator.isPrimed()).toBe(barIndex >= expectedWarmup);
                expectCloseOrNaN(computed.reversal, refCase.expectedReversal[barIndex]!);
                expectCloseOrNaN(computed.signChanges, refCase.expectedSignChanges[barIndex]!);
                expectCloseOrNaN(indicator.reversal, refCase.expectedReversal[barIndex]!);
                expectCloseOrNaN(indicator.signChanges, refCase.expectedSignChanges[barIndex]!);
            }
        });
    }

    it('formats mnemonics, metadata, and descriptor consistently', () => {
        expect(formatNumber(-0)).toBe('0');
        expect(autoCorrelationReversalsMnemonic()).toBe('acr(3, 48, 3, 48, 10, 24)');
        expect(autoCorrelationReversalsSignChangesMnemonic()).toBe('acr-sc(3, 48, 3, 48, 10, 24)');
        expect(
            autoCorrelationReversalsMnemonic({
                ...defaultParams(),
                barComponent: DefaultBarComponent,
                quoteComponent: DefaultQuoteComponent,
                tradeComponent: DefaultTradeComponent,
            }),
        ).toBe('acr(3, 48, 3, 48, 10, 24)');
        expect(
            autoCorrelationReversalsMnemonic({
                minLag: 3,
                maxLag: 48,
                averagingLength: 3,
                highpassPeriod: 80,
                smoothingPeriod: 10.5,
                signChangeThreshold: 24,
                source: 'configured-highpass',
            }),
        ).toBe('acr(3, 48, 3, 80, 10.5, 24, configured-highpass)');
        expect(
            autoCorrelationReversalsMnemonic({
                barComponent: BarComponent.Median,
            }),
        ).toBe('acr(3, 48, 3, 48, 10, 24, hl/2)');
        expect(
            autoCorrelationReversalsMnemonic({
                quoteComponent: QuoteComponent.Bid,
            }),
        ).toBe('acr(3, 48, 3, 48, 10, 24, b)');
        expect(
            autoCorrelationReversalsMnemonic({
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('acr(3, 48, 3, 48, 10, 24, v)');
        expect(
            autoCorrelationReversalsMnemonic({
                barComponent: BarComponent.Typical,
                quoteComponent: QuoteComponent.Ask,
            }),
        ).toBe('acr(3, 48, 3, 48, 10, 24, hlc/3, a)');
        expect(
            autoCorrelationReversalsMnemonic({
                source: AutoCorrelationReversalsSource.ConfiguredHighpass,
                barComponent: BarComponent.Weighted,
                quoteComponent: QuoteComponent.WeightedMid,
                tradeComponent: TradeComponent.Volume,
            }),
        ).toBe('acr(3, 48, 3, 48, 10, 24, configured-highpass, hlcc/4, (bas+abs)/(bs+as), v)');

        const indicator = AutoCorrelationReversals.default();
        const meta = indicator.metadata();
        expect(meta.identifier).toBe(IndicatorIdentifier.AutoCorrelationReversals);
        expect(meta.mnemonic).toBe('acr(3, 48, 3, 48, 10, 24)');
        expect(meta.description).toBe('Autocorrelation reversals acr(3, 48, 3, 48, 10, 24)');
        expect(meta.outputs.length).toBe(2);
        expect(meta.outputs[0]!.kind).toBe(AutoCorrelationReversalsOutput.Reversal);
        expect(meta.outputs[0]!.shape).toBe(Shape.Scalar);
        expect(meta.outputs[0]!.mnemonic).toBe('acr(3, 48, 3, 48, 10, 24)');
        expect(meta.outputs[1]!.kind).toBe(AutoCorrelationReversalsOutput.SignChanges);
        expect(meta.outputs[1]!.shape).toBe(Shape.Scalar);
        expect(meta.outputs[1]!.mnemonic).toBe('acr-sc(3, 48, 3, 48, 10, 24)');
        expect(meta.outputs[1]!.description).toBe(
            'Autocorrelation reversals sign changes acr-sc(3, 48, 3, 48, 10, 24)',
        );

        const desc = descriptorOf(IndicatorIdentifier.AutoCorrelationReversals);
        expect(desc).toBeDefined();
        expect(desc!.family).toBe('John Ehlers');
        expect(desc!.adaptivity).toBe(Adaptivity.Static);
        expect(desc!.inputRequirement).toBe(InputRequirement.ScalarInput);
        expect(desc!.volumeUsage).toBe(VolumeUsage.NoVolume);
        expect(desc!.outputs[0]!.role).toBe(Role.Reversal);
        expect(desc!.outputs[0]!.pane).toBe(Pane.Own);
        expect(desc!.outputs[1]!.role).toBe(Role.BoundedOscillator);
        expect(desc!.outputs[1]!.pane).toBe(Pane.Own);
    });

    it('validates parameters, handles NaN/Inf/reset, and maintains entity stream parity', () => {
        const bookMode = new AutoCorrelationReversals({ highpassPeriod: 80, source: 'book' });
        expect(bookMode.effectiveHighpassPeriod).toBe(48);
        expect(bookMode.highpassPeriod).toBe(80);

        const configuredMode = new AutoCorrelationReversals({
            highpassPeriod: 80,
            source: 'configured-highpass',
        });
        expect(configuredMode.effectiveHighpassPeriod).toBe(80);

        const subject = AutoCorrelationReversals.default();
        for (let index = 0; index < 60; index++) {
            subject.update(testdata.testInput[index]!);
        }
        const beforeState = subject.state;
        const beforeSamples = subject.samplesSeen;

        const nanOut = subject.update(Number.NaN);
        expect(Number.isNaN(nanOut.reversal)).toBeTrue();
        expect(Number.isNaN(nanOut.signChanges)).toBeTrue();
        expect(subject.samplesSeen).toBe(beforeSamples);
        expect(() => subject.update(Number.POSITIVE_INFINITY)).toThrow();
        expect(subject.state.highPass).toBe(beforeState.highPass);
        expect(subject.state.filtered).toBe(beforeState.filtered);

        subject.reset();
        expect(subject.samplesSeen).toBe(0);
        expect(subject.isPrimed()).toBeFalse();
        for (let index = 0; index < 80; index++) {
            const replayed = subject.update(testdata.testInput[index]!);
            expectCloseOrNaN(
                replayed.reversal,
                testdata.expectedL03_L148_A3_HP48_LP10_T24_SRCbook_REVERSAL[index]!,
                EXACT_TOLERANCE,
            );
            expectCloseOrNaN(
                replayed.signChanges,
                testdata.expectedL03_L148_A3_HP48_LP10_T24_SRCbook_SIGN_CHANGES[index]!,
                EXACT_TOLERANCE,
            );
        }

        const scalarStream = AutoCorrelationReversals.default();
        const barStream = AutoCorrelationReversals.default();
        const quoteStream = AutoCorrelationReversals.default();
        const tradeStream = AutoCorrelationReversals.default();

        for (let index = 0; index < 70; index++) {
            const timestamp = new Date(Date.UTC(2026, 0, 1, 0, index, 0));
            const closePrice = testdata.testInput[index]!;

            const scalarEntity = new Scalar();
            scalarEntity.time = timestamp;
            scalarEntity.value = closePrice;
            const scalarOut = scalarStream.updateScalar(scalarEntity);

            const barEntity = new Bar();
            barEntity.time = timestamp;
            barEntity.open = testdata.testOpen[index]!;
            barEntity.high = testdata.testHigh[index]!;
            barEntity.low = testdata.testLow[index]!;
            barEntity.close = closePrice;
            barEntity.volume = 100;
            const barOut = barStream.updateBar(barEntity);

            const quoteEntity = new Quote();
            quoteEntity.time = timestamp;
            quoteEntity.bidPrice = closePrice - 0.5;
            quoteEntity.askPrice = closePrice + 0.5;
            quoteEntity.bidSize = 10;
            quoteEntity.askSize = 10;
            const quoteOut = quoteStream.updateQuote(quoteEntity);

            const tradeEntity = new Trade();
            tradeEntity.time = timestamp;
            tradeEntity.price = closePrice;
            tradeEntity.volume = 25;
            const tradeOut = tradeStream.updateTrade(tradeEntity);

            for (let streamIndex = 0; streamIndex < 2; streamIndex++) {
                const scalarValue = (scalarOut[streamIndex] as Scalar).value;
                const barValue = (barOut[streamIndex] as Scalar).value;
                const quoteValue = (quoteOut[streamIndex] as Scalar).value;
                const tradeValue = (tradeOut[streamIndex] as Scalar).value;
                expectCloseOrNaN(barValue, scalarValue, EXACT_TOLERANCE);
                expectCloseOrNaN(quoteValue, scalarValue, EXACT_TOLERANCE);
                expectCloseOrNaN(tradeValue, scalarValue, EXACT_TOLERANCE);
            }
        }

        const defaultFactory = createIndicator(IndicatorIdentifier.AutoCorrelationReversals, {});
        expect(defaultFactory.metadata().mnemonic).toBe('acr(3, 48, 3, 48, 10, 24)');
        const customFactory = createIndicator(IndicatorIdentifier.AutoCorrelationReversals, {
            minLag: 3,
            maxLag: 24,
            averagingLength: 0,
            highpassPeriod: 80,
            smoothingPeriod: 10.5,
            signChangeThreshold: 12,
            source: 'configured-highpass',
            barComponent: BarComponent.Median,
        });
        expect(customFactory.metadata().mnemonic).toBe(
            'acr(3, 24, 0, 80, 10.5, 12, configured-highpass, hl/2)',
        );

        for (const badPayload of [
            { unknown: 1 },
            { minLag: null },
            { source: null },
            { minLag: 2 },
            { maxLag: 2 },
            { averagingLength: -1 },
            { highpassPeriod: 4.9 },
            { smoothingPeriod: 1.9 },
            { signChangeThreshold: -1 },
            { minLag: 3.5 },
            { minLag: true },
            { source: 'invalid' },
        ]) {
            expect(() =>
                createIndicator(
                    IndicatorIdentifier.AutoCorrelationReversals,
                    badPayload as unknown as Record<string, unknown>,
                ),
            ).toThrow();
        }
    });
});
