//nolint:testpackage
package autocorrelationreversals

import (
	"math"
	"testing"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
	"zpano/indicators/core/outputs/shape"
)

const (
	fixtureTolerance = 5e-13
	exactTolerance   = 1e-14
)

type referenceCase struct {
	name                string
	params              Params
	expectedReversal    []float64
	expectedSignChanges []float64
}

func allReferenceCases() []referenceCase {
	return []referenceCase{
		{
			"L03_L148_A3_HP48_LP10_T24_SRCbook",
			Params{MinLag: 3, MaxLag: 48, AveragingLength: 3, HighpassPeriod: 48.0, SmoothingPeriod: 10.0, SignChangeThreshold: 24, Source: Book},
			expectedL03_L148_A3_HP48_LP10_T24_SRCbook_REVERSAL,
			expectedL03_L148_A3_HP48_LP10_T24_SRCbook_SIGN_CHANGES,
		},
		{
			"L03_L148_A0_HP48_LP10_T24_SRCbook",
			Params{MinLag: 3, MaxLag: 48, AveragingLength: 0, HighpassPeriod: 48.0, SmoothingPeriod: 10.0, SignChangeThreshold: 24, Source: Book},
			expectedL03_L148_A0_HP48_LP10_T24_SRCbook_REVERSAL,
			expectedL03_L148_A0_HP48_LP10_T24_SRCbook_SIGN_CHANGES,
		},
		{
			"L03_L148_A1_HP48_LP10_T24_SRCbook",
			Params{MinLag: 3, MaxLag: 48, AveragingLength: 1, HighpassPeriod: 48.0, SmoothingPeriod: 10.0, SignChangeThreshold: 24, Source: Book},
			expectedL03_L148_A1_HP48_LP10_T24_SRCbook_REVERSAL,
			expectedL03_L148_A1_HP48_LP10_T24_SRCbook_SIGN_CHANGES,
		},
		{
			"L03_L148_A2_HP48_LP10_T24_SRCbook",
			Params{MinLag: 3, MaxLag: 48, AveragingLength: 2, HighpassPeriod: 48.0, SmoothingPeriod: 10.0, SignChangeThreshold: 24, Source: Book},
			expectedL03_L148_A2_HP48_LP10_T24_SRCbook_REVERSAL,
			expectedL03_L148_A2_HP48_LP10_T24_SRCbook_SIGN_CHANGES,
		},
		{
			"L03_L148_A5_HP48_LP10_T24_SRCbook",
			Params{MinLag: 3, MaxLag: 48, AveragingLength: 5, HighpassPeriod: 48.0, SmoothingPeriod: 10.0, SignChangeThreshold: 24, Source: Book},
			expectedL03_L148_A5_HP48_LP10_T24_SRCbook_REVERSAL,
			expectedL03_L148_A5_HP48_LP10_T24_SRCbook_SIGN_CHANGES,
		},
		{
			"L03_L148_A100_HP48_LP10_T24_SRCbook",
			Params{MinLag: 3, MaxLag: 48, AveragingLength: 100, HighpassPeriod: 48.0, SmoothingPeriod: 10.0, SignChangeThreshold: 24, Source: Book},
			expectedL03_L148_A100_HP48_LP10_T24_SRCbook_REVERSAL,
			expectedL03_L148_A100_HP48_LP10_T24_SRCbook_SIGN_CHANGES,
		},
		{
			"L03_L148_A3_HP48_LP10_5_T24_SRCbook",
			Params{MinLag: 3, MaxLag: 48, AveragingLength: 3, HighpassPeriod: 48.0, SmoothingPeriod: 10.5, SignChangeThreshold: 24, Source: Book},
			expectedL03_L148_A3_HP48_LP10_5_T24_SRCbook_REVERSAL,
			expectedL03_L148_A3_HP48_LP10_5_T24_SRCbook_SIGN_CHANGES,
		},
		{
			"L03_L148_A3_HP48_LP20_T24_SRCbook",
			Params{MinLag: 3, MaxLag: 48, AveragingLength: 3, HighpassPeriod: 48.0, SmoothingPeriod: 20.0, SignChangeThreshold: 24, Source: Book},
			expectedL03_L148_A3_HP48_LP20_T24_SRCbook_REVERSAL,
			expectedL03_L148_A3_HP48_LP20_T24_SRCbook_SIGN_CHANGES,
		},
		{
			"L03_L148_A3_HP80_LP10_T24_SRCbook",
			Params{MinLag: 3, MaxLag: 48, AveragingLength: 3, HighpassPeriod: 80.0, SmoothingPeriod: 10.0, SignChangeThreshold: 24, Source: Book},
			expectedL03_L148_A3_HP80_LP10_T24_SRCbook_REVERSAL,
			expectedL03_L148_A3_HP80_LP10_T24_SRCbook_SIGN_CHANGES,
		},
		{
			"L03_L148_A3_HP80_LP10_T24_SRCconfigured_highpass",
			Params{MinLag: 3, MaxLag: 48, AveragingLength: 3, HighpassPeriod: 80.0, SmoothingPeriod: 10.0, SignChangeThreshold: 24, Source: ConfiguredHighpass},
			expectedL03_L148_A3_HP80_LP10_T24_SRCconfigured_highpass_REVERSAL,
			expectedL03_L148_A3_HP80_LP10_T24_SRCconfigured_highpass_SIGN_CHANGES,
		},
		{
			"L03_L124_A3_HP48_LP10_T12_SRCbook",
			Params{MinLag: 3, MaxLag: 24, AveragingLength: 3, HighpassPeriod: 48.0, SmoothingPeriod: 10.0, SignChangeThreshold: 12, Source: Book},
			expectedL03_L124_A3_HP48_LP10_T12_SRCbook_REVERSAL,
			expectedL03_L124_A3_HP48_LP10_T12_SRCbook_SIGN_CHANGES,
		},
		{
			"L03_L148_A203_HP48_LP10_T24_SRCbook",
			Params{MinLag: 3, MaxLag: 48, AveragingLength: 203, HighpassPeriod: 48.0, SmoothingPeriod: 10.0, SignChangeThreshold: 24, Source: Book},
			expectedL03_L148_A203_HP48_LP10_T24_SRCbook_REVERSAL,
			expectedL03_L148_A203_HP48_LP10_T24_SRCbook_SIGN_CHANGES,
		},
	}
}

func assertCloseOrNaN(t *testing.T, actual, expected, tolerance float64, label string) {
	t.Helper()
	if math.IsNaN(expected) {
		if !math.IsNaN(actual) {
			t.Fatalf("%s: expected NaN, got %.17g", label, actual)
		}
		return
	}
	scale := math.Max(1.0, math.Abs(expected))
	if math.IsNaN(actual) || math.Abs(actual-expected) > tolerance*scale {
		t.Fatalf("%s: expected %.17g, got %.17g (diff %.3e)", label, expected, actual, math.Abs(actual-expected))
	}
}

func TestAutoCorrelationReversalsReferenceFixtures(t *testing.T) {
	t.Parallel()

	if len(testInput) != 252 {
		t.Fatalf("len(testInput) = %d, want 252", len(testInput))
	}

	for _, refCase := range allReferenceCases() {
		t.Run(refCase.name, func(t *testing.T) {
			t.Parallel()

			paramsCopy := refCase.params
			indicator, err := NewAutoCorrelationReversals(&paramsCopy)
			if err != nil {
				t.Fatalf("NewAutoCorrelationReversals(%+v) failed: %v", paramsCopy, err)
			}

			expectedTail := paramsCopy.AveragingLength
			if expectedTail == 0 {
				expectedTail = paramsCopy.MaxLag
			}
			expectedWarmup := paramsCopy.MaxLag + expectedTail
			if indicator.WarmupBars() != expectedWarmup {
				t.Fatalf("WarmupBars() = %d, want %d", indicator.WarmupBars(), expectedWarmup)
			}
			if indicator.IsPrimed() {
				t.Fatal("expected IsPrimed() to be false before first sample")
			}

			for barIndex, sample := range testInput {
				computed := indicator.Update(sample)
				expectedPrimed := barIndex >= expectedWarmup
				if indicator.IsPrimed() != expectedPrimed {
					t.Fatalf("bar %d: IsPrimed() = %v, want %v", barIndex, indicator.IsPrimed(), expectedPrimed)
				}
				assertCloseOrNaN(t, computed.Reversal, refCase.expectedReversal[barIndex], fixtureTolerance, "reversal")
				assertCloseOrNaN(t, computed.SignChanges, refCase.expectedSignChanges[barIndex], fixtureTolerance, "signChanges")
				assertCloseOrNaN(t, indicator.Reversal(), refCase.expectedReversal[barIndex], fixtureTolerance, "Reversal()")
				assertCloseOrNaN(t, indicator.SignChanges(), refCase.expectedSignChanges[barIndex], fixtureTolerance, "SignChanges()")
			}
		})
	}
}

func TestAutoCorrelationReversalsMnemonicsMetadataAndDescriptor(t *testing.T) {
	t.Parallel()

	if got := FormatNumber(math.Copysign(0, -1)); got != "0" {
		t.Fatalf("FormatNumber(-0) = %q, want %q", got, "0")
	}

	mnemonicCases := []struct {
		name                string
		params              Params
		expectedPrimary     string
		expectedSignChanges string
	}{
		{
			"defaults",
			*DefaultParams(),
			"acr(3, 48, 3, 48, 10, 24)",
			"acr-sc(3, 48, 3, 48, 10, 24)",
		},
		{
			"explicit_defaults",
			Params{
				MinLag: 3, MaxLag: 48, AveragingLength: 3, HighpassPeriod: 48, SmoothingPeriod: 10, SignChangeThreshold: 24, Source: Book,
				BarComponent: entities.DefaultBarComponent, QuoteComponent: entities.DefaultQuoteComponent, TradeComponent: entities.DefaultTradeComponent,
			},
			"acr(3, 48, 3, 48, 10, 24)",
			"acr-sc(3, 48, 3, 48, 10, 24)",
		},
		{
			"configured_highpass",
			Params{MinLag: 3, MaxLag: 48, AveragingLength: 3, HighpassPeriod: 80, SmoothingPeriod: 10.5, SignChangeThreshold: 24, Source: ConfiguredHighpass},
			"acr(3, 48, 3, 80, 10.5, 24, configured-highpass)",
			"acr-sc(3, 48, 3, 80, 10.5, 24, configured-highpass)",
		},
		{
			"bar_median",
			Params{MinLag: 3, MaxLag: 24, AveragingLength: 0, HighpassPeriod: 48, SmoothingPeriod: 10, SignChangeThreshold: 12, BarComponent: entities.BarMedianPrice},
			"acr(3, 24, 0, 48, 10, 12, hl/2)",
			"acr-sc(3, 24, 0, 48, 10, 12, hl/2)",
		},
		{
			"quote_bid",
			Params{MinLag: 3, MaxLag: 24, AveragingLength: 3, HighpassPeriod: 48, SmoothingPeriod: 10, SignChangeThreshold: 12, QuoteComponent: entities.QuoteBidPrice},
			"acr(3, 24, 3, 48, 10, 12, b)",
			"acr-sc(3, 24, 3, 48, 10, 12, b)",
		},
		{
			"trade_volume",
			Params{MinLag: 3, MaxLag: 24, AveragingLength: 3, HighpassPeriod: 48, SmoothingPeriod: 10, SignChangeThreshold: 12, TradeComponent: entities.TradeVolume},
			"acr(3, 24, 3, 48, 10, 12, v)",
			"acr-sc(3, 24, 3, 48, 10, 12, v)",
		},
		{
			"bar_quote",
			Params{MinLag: 3, MaxLag: 24, AveragingLength: 3, HighpassPeriod: 48, SmoothingPeriod: 10, SignChangeThreshold: 12, BarComponent: entities.BarTypicalPrice, QuoteComponent: entities.QuoteAskPrice},
			"acr(3, 24, 3, 48, 10, 12, hlc/3, a)",
			"acr-sc(3, 24, 3, 48, 10, 12, hlc/3, a)",
		},
		{
			"bar_trade",
			Params{MinLag: 3, MaxLag: 24, AveragingLength: 3, HighpassPeriod: 48, SmoothingPeriod: 10, SignChangeThreshold: 12, BarComponent: entities.BarOpenPrice, TradeComponent: entities.TradeVolume},
			"acr(3, 24, 3, 48, 10, 12, o, v)",
			"acr-sc(3, 24, 3, 48, 10, 12, o, v)",
		},
		{
			"quote_trade",
			Params{MinLag: 3, MaxLag: 24, AveragingLength: 3, HighpassPeriod: 48, SmoothingPeriod: 10, SignChangeThreshold: 12, QuoteComponent: entities.QuoteSpreadBp, TradeComponent: entities.TradeVolume},
			"acr(3, 24, 3, 48, 10, 12, spread bp, v)",
			"acr-sc(3, 24, 3, 48, 10, 12, spread bp, v)",
		},
		{
			"all_three_configured",
			Params{
				MinLag: 3, MaxLag: 24, AveragingLength: 3, HighpassPeriod: 60, SmoothingPeriod: 10, SignChangeThreshold: 12, Source: ConfiguredHighpass,
				BarComponent: entities.BarWeightedPrice, QuoteComponent: entities.QuoteWeightedMidPrice, TradeComponent: entities.TradeVolume,
			},
			"acr(3, 24, 3, 60, 10, 12, configured-highpass, hlcc/4, (bas+abs)/(bs+as), v)",
			"acr-sc(3, 24, 3, 60, 10, 12, configured-highpass, hlcc/4, (bas+abs)/(bs+as), v)",
		},
	}

	for _, tc := range mnemonicCases {
		t.Run(tc.name, func(t *testing.T) {
			t.Parallel()
			if got := tc.params.Mnemonic(); got != tc.expectedPrimary {
				t.Fatalf("Mnemonic() = %q, want %q", got, tc.expectedPrimary)
			}
			if got := tc.params.SignChangesMnemonic(); got != tc.expectedSignChanges {
				t.Fatalf("SignChangesMnemonic() = %q, want %q", got, tc.expectedSignChanges)
			}
		})
	}

	indicator, err := NewAutoCorrelationReversalsDefault()
	if err != nil {
		t.Fatalf("NewAutoCorrelationReversalsDefault() failed: %v", err)
	}
	meta := indicator.Metadata()
	if meta.Identifier != core.AutoCorrelationReversals {
		t.Fatalf("Metadata().Identifier = %v, want %v", meta.Identifier, core.AutoCorrelationReversals)
	}
	if meta.Mnemonic != "acr(3, 48, 3, 48, 10, 24)" {
		t.Fatalf("Metadata().Mnemonic = %q", meta.Mnemonic)
	}
	if meta.Description != "Autocorrelation reversals acr(3, 48, 3, 48, 10, 24)" {
		t.Fatalf("Metadata().Description = %q", meta.Description)
	}
	if len(meta.Outputs) != 2 {
		t.Fatalf("len(Metadata().Outputs) = %d, want 2", len(meta.Outputs))
	}
	if meta.Outputs[0].Kind != int(Reversal) || meta.Outputs[0].Shape != shape.Scalar || meta.Outputs[0].Mnemonic != "acr(3, 48, 3, 48, 10, 24)" {
		t.Fatalf("unexpected Outputs[0]: %+v", meta.Outputs[0])
	}
	if meta.Outputs[1].Kind != int(SignChanges) || meta.Outputs[1].Shape != shape.Scalar || meta.Outputs[1].Mnemonic != "acr-sc(3, 48, 3, 48, 10, 24)" {
		t.Fatalf("unexpected Outputs[1]: %+v", meta.Outputs[1])
	}
	if meta.Outputs[1].Description != "Autocorrelation reversals sign changes acr-sc(3, 48, 3, 48, 10, 24)" {
		t.Fatalf("unexpected Outputs[1].Description: %q", meta.Outputs[1].Description)
	}
}

func TestAutoCorrelationReversalsValidationNaNResetAndEntities(t *testing.T) {
	t.Parallel()

	invalidCases := []Params{
		{MinLag: 2, MaxLag: 48, AveragingLength: 3, HighpassPeriod: 48, SmoothingPeriod: 10, SignChangeThreshold: 24, Source: Book},
		{MinLag: 10, MaxLag: 9, AveragingLength: 3, HighpassPeriod: 48, SmoothingPeriod: 10, SignChangeThreshold: 24, Source: Book},
		{MinLag: 3, MaxLag: 48, AveragingLength: -1, HighpassPeriod: 48, SmoothingPeriod: 10, SignChangeThreshold: 24, Source: Book},
		{MinLag: 3, MaxLag: 48, AveragingLength: 3, HighpassPeriod: 4.9, SmoothingPeriod: 10, SignChangeThreshold: 24, Source: Book},
		{MinLag: 3, MaxLag: 48, AveragingLength: 3, HighpassPeriod: math.NaN(), SmoothingPeriod: 10, SignChangeThreshold: 24, Source: Book},
		{MinLag: 3, MaxLag: 48, AveragingLength: 3, HighpassPeriod: 48, SmoothingPeriod: 1.9, SignChangeThreshold: 24, Source: Book},
		{MinLag: 3, MaxLag: 48, AveragingLength: 3, HighpassPeriod: 48, SmoothingPeriod: math.Inf(1), SignChangeThreshold: 24, Source: Book},
		{MinLag: 3, MaxLag: 48, AveragingLength: 3, HighpassPeriod: 48, SmoothingPeriod: 10, SignChangeThreshold: -1, Source: Book},
		{MinLag: 3, MaxLag: 48, AveragingLength: 3, HighpassPeriod: 48, SmoothingPeriod: 10, SignChangeThreshold: 24, Source: Source(99)},
	}
	for caseIndex, invalid := range invalidCases {
		copied := invalid
		if _, err := NewAutoCorrelationReversals(&copied); err == nil {
			t.Fatalf("case %d (%+v): expected validation error", caseIndex, copied)
		}
	}

	bookIndicator, err := NewAutoCorrelationReversals(&Params{
		MinLag: 3, MaxLag: 48, AveragingLength: 3, HighpassPeriod: 80.0, SmoothingPeriod: 10.0, SignChangeThreshold: 24, Source: Book,
	})
	if err != nil {
		t.Fatalf("unexpected error: %v", err)
	}
	if bookIndicator.EffectiveHighpassPeriod() != 48.0 || bookIndicator.HighpassPeriod() != 80.0 {
		t.Fatalf("EffectiveHighpassPeriod() = %v, HighpassPeriod() = %v", bookIndicator.EffectiveHighpassPeriod(), bookIndicator.HighpassPeriod())
	}

	configuredIndicator, err := NewAutoCorrelationReversals(&Params{
		MinLag: 3, MaxLag: 48, AveragingLength: 3, HighpassPeriod: 80.0, SmoothingPeriod: 10.0, SignChangeThreshold: 24, Source: ConfiguredHighpass,
	})
	if err != nil {
		t.Fatalf("unexpected error: %v", err)
	}
	if configuredIndicator.EffectiveHighpassPeriod() != 80.0 {
		t.Fatalf("EffectiveHighpassPeriod() = %v, want 80", configuredIndicator.EffectiveHighpassPeriod())
	}

	indicator, err := NewAutoCorrelationReversalsDefault()
	if err != nil {
		t.Fatalf("unexpected error: %v", err)
	}
	for index := range 60 {
		indicator.Update(testInput[index])
	}
	snapshotBefore := indicator.State()
	samplesBefore := indicator.SamplesSeen()

	nanOut := indicator.Update(math.NaN())
	if !math.IsNaN(nanOut.Reversal) || !math.IsNaN(nanOut.SignChanges) {
		t.Fatalf("expected NaN output for NaN sample, got %+v", nanOut)
	}
	if indicator.SamplesSeen() != samplesBefore {
		t.Fatalf("SamplesSeen mutated on NaN: %d != %d", indicator.SamplesSeen(), samplesBefore)
	}
	if _, err := indicator.TryUpdate(math.Inf(1)); err == nil {
		t.Fatal("expected error on +Inf sample")
	}
	snapshotAfter := indicator.State()
	if snapshotAfter.HighPass != snapshotBefore.HighPass || snapshotAfter.Filtered != snapshotBefore.Filtered {
		t.Fatal("state mutated on NaN/+Inf")
	}

	indicator.Reset()
	if indicator.SamplesSeen() != 0 || indicator.IsPrimed() {
		t.Fatal("Reset() failed to clear state")
	}
	for index := range 80 {
		replayed := indicator.Update(testInput[index])
		assertCloseOrNaN(t, replayed.Reversal, expectedL03_L148_A3_HP48_LP10_T24_SRCbook_REVERSAL[index], exactTolerance, "replay reversal")
		assertCloseOrNaN(t, replayed.SignChanges, expectedL03_L148_A3_HP48_LP10_T24_SRCbook_SIGN_CHANGES[index], exactTolerance, "replay signChanges")
	}

	scalarStream, _ := NewAutoCorrelationReversalsDefault()
	barStream, _ := NewAutoCorrelationReversalsDefault()
	quoteStream, _ := NewAutoCorrelationReversalsDefault()
	tradeStream, _ := NewAutoCorrelationReversalsDefault()
	baseTime := time.Date(2026, 1, 1, 0, 0, 0, 0, time.UTC)

	for index := range 70 {
		timestamp := baseTime.Add(time.Duration(index) * time.Minute)
		closePrice := testInput[index]
		scalarOut := scalarStream.UpdateScalar(&entities.Scalar{Time: timestamp, Value: closePrice})
		barOut := barStream.UpdateBar(&entities.Bar{
			Time: timestamp, Open: testOpen[index], High: testHigh[index], Low: testLow[index], Close: closePrice, Volume: 100,
		})
		quoteOut := quoteStream.UpdateQuote(&entities.Quote{
			Time: timestamp, Bid: closePrice - 0.5, Ask: closePrice + 0.5, BidSize: 10, AskSize: 10,
		})
		tradeOut := tradeStream.UpdateTrade(&entities.Trade{
			Time: timestamp, Price: closePrice, Volume: 25,
		})
		for streamIndex := range 2 {
			scalarValue := scalarOut[streamIndex].(entities.Scalar).Value
			barValue := barOut[streamIndex].(entities.Scalar).Value
			quoteValue := quoteOut[streamIndex].(entities.Scalar).Value
			tradeValue := tradeOut[streamIndex].(entities.Scalar).Value
			assertCloseOrNaN(t, barValue, scalarValue, exactTolerance, "bar parity")
			assertCloseOrNaN(t, quoteValue, scalarValue, exactTolerance, "quote parity")
			assertCloseOrNaN(t, tradeValue, scalarValue, exactTolerance, "trade parity")
		}
	}
}
