//nolint:testpackage
package autotunefilter

import (
	"fmt"
	"math"
	"testing"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
	"zpano/indicators/core/outputs/shape"
)

const epsilon = 2e-13

func assertCloseOrNaN(t *testing.T, actual, expected float64, label string) {
	t.Helper()
	if math.IsNaN(expected) {
		if !math.IsNaN(actual) {
			t.Fatalf("%s: expected NaN, got %.16g", label, actual)
		}
		return
	}
	if math.IsNaN(actual) {
		t.Fatalf("%s: expected %.16g, got NaN", label, expected)
	}
	allowed := max(epsilon, epsilon*math.Abs(expected))
	if math.Abs(actual-expected) > allowed {
		t.Fatalf("%s: expected %.16g, got %.16g (diff %.3e > %.3e)",
			label, expected, actual, math.Abs(actual-expected), allowed)
	}
}

func TestAutoTuneFilterReferenceCases(t *testing.T) {
	t.Parallel()

	cases := []struct {
		window          int
		bandwidth       float64
		expectedBP      []float64
		expectedROC     []float64
		expectedDC      []float64
		expectedMinCorr []float64
		expectedFilt    []float64
	}{
		{10, 0.20, expectedW10_B0_20_BP, expectedW10_B0_20_ROC, expectedW10_B0_20_DC, expectedW10_B0_20_MINCORR, expectedW10_B0_20_FILT},
		{10, 0.22, expectedW10_B0_22_BP, expectedW10_B0_22_ROC, expectedW10_B0_22_DC, expectedW10_B0_22_MINCORR, expectedW10_B0_22_FILT},
		{10, 0.25, expectedW10_B0_25_BP, expectedW10_B0_25_ROC, expectedW10_B0_25_DC, expectedW10_B0_25_MINCORR, expectedW10_B0_25_FILT},
		{19, 0.20, expectedW19_B0_20_BP, expectedW19_B0_20_ROC, expectedW19_B0_20_DC, expectedW19_B0_20_MINCORR, expectedW19_B0_20_FILT},
		{19, 0.22, expectedW19_B0_22_BP, expectedW19_B0_22_ROC, expectedW19_B0_22_DC, expectedW19_B0_22_MINCORR, expectedW19_B0_22_FILT},
		{19, 0.25, expectedW19_B0_25_BP, expectedW19_B0_25_ROC, expectedW19_B0_25_DC, expectedW19_B0_25_MINCORR, expectedW19_B0_25_FILT},
		{20, 0.20, expectedW20_B0_20_BP, expectedW20_B0_20_ROC, expectedW20_B0_20_DC, expectedW20_B0_20_MINCORR, expectedW20_B0_20_FILT},
		{20, 0.22, expectedW20_B0_22_BP, expectedW20_B0_22_ROC, expectedW20_B0_22_DC, expectedW20_B0_22_MINCORR, expectedW20_B0_22_FILT},
		{20, 0.25, expectedW20_B0_25_BP, expectedW20_B0_25_ROC, expectedW20_B0_25_DC, expectedW20_B0_25_MINCORR, expectedW20_B0_25_FILT},
		{26, 0.20, expectedW26_B0_20_BP, expectedW26_B0_20_ROC, expectedW26_B0_20_DC, expectedW26_B0_20_MINCORR, expectedW26_B0_20_FILT},
		{26, 0.22, expectedW26_B0_22_BP, expectedW26_B0_22_ROC, expectedW26_B0_22_DC, expectedW26_B0_22_MINCORR, expectedW26_B0_22_FILT},
		{26, 0.25, expectedW26_B0_25_BP, expectedW26_B0_25_ROC, expectedW26_B0_25_DC, expectedW26_B0_25_MINCORR, expectedW26_B0_25_FILT},
	}

	for _, testCase := range cases {
		t.Run(fmt.Sprintf("W%d_B%.2f", testCase.window, testCase.bandwidth), func(t *testing.T) {
			t.Parallel()
			indicator, err := NewAutoTuneFilter(&Params{
				Window:    testCase.window,
				Bandwidth: testCase.bandwidth,
			})
			if err != nil {
				t.Fatalf("unexpected constructor error: %v", err)
			}
			if indicator.WarmupBars() != 2*testCase.window-1 {
				t.Fatalf("warmup = %d, want %d", indicator.WarmupBars(), 2*testCase.window-1)
			}

			for barIndex, closePrice := range testInput {
				computed := indicator.Update(closePrice)
				wantPrimed := barIndex >= 2*testCase.window-1
				if indicator.IsPrimed() != wantPrimed {
					t.Fatalf("bar %d IsPrimed() = %v, want %v", barIndex, indicator.IsPrimed(), wantPrimed)
				}
				assertCloseOrNaN(t, computed.Bandpass, testCase.expectedBP[barIndex], fmt.Sprintf("bar %d bp", barIndex))
				assertCloseOrNaN(t, computed.Roc, testCase.expectedROC[barIndex], fmt.Sprintf("bar %d roc", barIndex))
				assertCloseOrNaN(t, computed.DominantCycle, testCase.expectedDC[barIndex], fmt.Sprintf("bar %d dc", barIndex))
				assertCloseOrNaN(t, computed.MinCorr, testCase.expectedMinCorr[barIndex], fmt.Sprintf("bar %d mincorr", barIndex))
				assertCloseOrNaN(t, computed.Filt, testCase.expectedFilt[barIndex], fmt.Sprintf("bar %d filt", barIndex))
				assertCloseOrNaN(t, indicator.Bandpass(), testCase.expectedBP[barIndex], "getter bp")
				assertCloseOrNaN(t, indicator.Roc(), testCase.expectedROC[barIndex], "getter roc")
				assertCloseOrNaN(t, indicator.DominantCycle(), testCase.expectedDC[barIndex], "getter dc")
				assertCloseOrNaN(t, indicator.MinCorr(), testCase.expectedMinCorr[barIndex], "getter mincorr")
				assertCloseOrNaN(t, indicator.Filt(), testCase.expectedFilt[barIndex], "getter filt")
			}
		})
	}
}

func TestAutoTuneFilterWindowTwoAndEdgeCases(t *testing.T) {
	t.Parallel()

	indicator, err := NewAutoTuneFilter(&Params{Window: 2, Bandwidth: 0.25})
	if err != nil {
		t.Fatalf("unexpected error: %v", err)
	}
	if indicator.WarmupBars() != 4 {
		t.Fatalf("warmup = %d, want 4", indicator.WarmupBars())
	}
	for barIndex := range 4 {
		computed := indicator.Update(testInput[barIndex])
		if indicator.IsPrimed() {
			t.Fatalf("bar %d should not be primed", barIndex)
		}
		if !math.IsNaN(computed.Filt) {
			t.Fatalf("bar %d filt should be NaN", barIndex)
		}
	}
	fifth := indicator.Update(testInput[4])
	if !indicator.IsPrimed() || math.IsNaN(fifth.Filt) || math.IsNaN(fifth.Bandpass) {
		t.Fatalf("bar 4 should be primed with finite outputs: %+v", fifth)
	}

	snapshot := indicator.State()
	nanOut := indicator.Update(math.NaN())
	if !math.IsNaN(nanOut.Bandpass) || indicator.State() != snapshot {
		t.Fatalf("NaN mutated state or returned finite output")
	}
	if _, err := indicator.TryUpdate(math.Inf(1)); err == nil || indicator.State() != snapshot {
		t.Fatalf("+Inf should error without mutating state")
	}

	indicator.Reset()
	if indicator.IsPrimed() || indicator.SamplesSeen() != 0 {
		t.Fatalf("Reset did not clear priming state")
	}
}

func TestAutoTuneFilterMnemonicsMetadataAndEntities(t *testing.T) {
	t.Parallel()

	mnemonicTests := []struct {
		name     string
		params   Params
		expected string
	}{
		{"defaults", *DefaultParams(), "autf(20, 0.25)"},
		{"bar only", Params{Window: 19, Bandwidth: 0.2, BarComponent: entities.BarMedianPrice}, "autf(19, 0.2, hl/2)"},
		{"quote only", Params{Window: 19, Bandwidth: 0.2, QuoteComponent: entities.QuoteBidPrice}, "autf(19, 0.2, b)"},
		{"trade only", Params{Window: 19, Bandwidth: 0.2, TradeComponent: entities.TradeVolume}, "autf(19, 0.2, v)"},
		{"bar+quote", Params{Window: 19, Bandwidth: 0.2, BarComponent: entities.BarTypicalPrice, QuoteComponent: entities.QuoteAskPrice}, "autf(19, 0.2, hlc/3, a)"},
		{"all three", Params{Window: 19, Bandwidth: 0.2, BarComponent: entities.BarTypicalPrice, QuoteComponent: entities.QuoteAskPrice, TradeComponent: entities.TradeVolume}, "autf(19, 0.2, hlc/3, a, v)"},
	}
	for _, testCase := range mnemonicTests {
		t.Run(testCase.name, func(t *testing.T) {
			t.Parallel()
			if got := testCase.params.Mnemonic(); got != testCase.expected {
				t.Fatalf("Mnemonic() = %q, want %q", got, testCase.expected)
			}
		})
	}

	indicator, err := NewAutoTuneFilterDefault()
	if err != nil {
		t.Fatalf("NewAutoTuneFilterDefault failed: %v", err)
	}
	meta := indicator.Metadata()
	if meta.Identifier != core.AutoTuneFilter {
		t.Fatalf("Identifier = %v, want %v", meta.Identifier, core.AutoTuneFilter)
	}
	if len(meta.Outputs) != 5 {
		t.Fatalf("len(Outputs) = %d, want 5", len(meta.Outputs))
	}
	expectedMnemonics := []string{
		"autf(20, 0.25)",
		"autf-roc(20, 0.25)",
		"autf-dc(20, 0.25)",
		"autf-mincorr(20, 0.25)",
		"autf-filt(20, 0.25)",
	}
	for index, wantMnemonic := range expectedMnemonics {
		if meta.Outputs[index].Shape != shape.Scalar {
			t.Fatalf("output %d shape = %v, want Scalar", index, meta.Outputs[index].Shape)
		}
		if meta.Outputs[index].Mnemonic != wantMnemonic {
			t.Fatalf("output %d mnemonic = %q, want %q", index, meta.Outputs[index].Mnemonic, wantMnemonic)
		}
	}

	barIndicator, err := NewAutoTuneFilter(&Params{Window: 10, Bandwidth: 0.25})
	if err != nil {
		t.Fatalf("unexpected error: %v", err)
	}
	timestamp := time.Date(2026, 5, 1, 0, 0, 0, 0, time.UTC)
	for barIndex := range 20 {
		outputs := barIndicator.UpdateBar(&entities.Bar{
			Time:   timestamp,
			Open:   testOpen[barIndex],
			High:   testHigh[barIndex],
			Low:    testLow[barIndex],
			Close:  testInput[barIndex],
			Volume: 1000,
		})
		if barIndex == 19 {
			scalarBP, ok := outputs[0].(entities.Scalar)
			if !ok {
				t.Fatalf("expected Scalar output")
			}
			assertCloseOrNaN(t, scalarBP.Value, expectedW10_B0_25_BP[19], "UpdateBar[19] bp")
		}
	}
	scalarOut := barIndicator.UpdateScalar(&entities.Scalar{Time: timestamp, Value: testInput[20]})
	assertCloseOrNaN(t, scalarOut[0].(entities.Scalar).Value, expectedW10_B0_25_BP[20], "UpdateScalar[20] bp")
	quoteOut := barIndicator.UpdateQuote(&entities.Quote{Time: timestamp, Bid: testInput[21] - 0.5, Ask: testInput[21] + 0.5, BidSize: 1, AskSize: 1})
	assertCloseOrNaN(t, quoteOut[0].(entities.Scalar).Value, expectedW10_B0_25_BP[21], "UpdateQuote[21] bp")
	tradeOut := barIndicator.UpdateTrade(&entities.Trade{Time: timestamp, Price: testInput[22], Volume: 10})
	assertCloseOrNaN(t, tradeOut[0].(entities.Scalar).Value, expectedW10_B0_25_BP[22], "UpdateTrade[22] bp")

	for _, bad := range []Params{
		{Window: 1, Bandwidth: 0.25},
		{Window: 100_001, Bandwidth: 0.25},
		{Window: 20, Bandwidth: 0.0},
		{Window: 20, Bandwidth: 0.5},
		{Window: 20, Bandwidth: math.NaN()},
		{Window: 20, Bandwidth: 0.25, BarComponent: entities.BarComponent(99)},
	} {
		copied := bad
		if _, err := NewAutoTuneFilter(&copied); err == nil {
			t.Errorf("expected error for invalid params %+v", bad)
		}
	}
}
