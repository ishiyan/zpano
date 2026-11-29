//nolint:testpackage
package ultimatebands

import (
	"math"
	"sync"
	"testing"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
	"zpano/indicators/core/outputs"
	"zpano/indicators/core/outputs/shape"
)

const fixtureTolerance = 5e-12

func sameFloatOrNaN(left, right float64) bool {
	if math.IsNaN(left) && math.IsNaN(right) {
		return true
	}
	return left == right
}

func sameBandsOutput(left, right BandsOutput) bool {
	return sameFloatOrNaN(left.Center, right.Center) &&
		sameFloatOrNaN(left.StandardDeviation, right.StandardDeviation) &&
		sameFloatOrNaN(left.Upper, right.Upper) &&
		sameFloatOrNaN(left.Lower, right.Lower)
}

func assertScalar(t *testing.T, actual, expected float64, label string) {
	t.Helper()
	if math.IsNaN(expected) {
		if !math.IsNaN(actual) {
			t.Fatalf("%s: expected NaN, got %.17g", label, actual)
		}
		return
	}
	if math.IsNaN(actual) || math.Abs(actual-expected) > fixtureTolerance {
		t.Fatalf("%s: expected %.17g, got %.17g (diff=%.3e)", label, expected, actual, math.Abs(actual-expected))
	}
}

func TestReferenceCases(t *testing.T) {
	t.Parallel()

	cases := []struct {
		name           string
		params         Params
		expectedCenter []float64
		expectedSd     []float64
		expectedUpper  []float64
		expectedLower  []float64
	}{
		{"L20_M1", Params{Length: 20, NumStandardDeviations: 1.0}, expectedL20_M1_CENTER, expectedL20_M1_SD, expectedL20_M1_UPPER, expectedL20_M1_LOWER},
		{"L1_M1", Params{Length: 1, NumStandardDeviations: 1.0}, expectedL1_M1_CENTER, expectedL1_M1_SD, expectedL1_M1_UPPER, expectedL1_M1_LOWER},
		{"L2_M1", Params{Length: 2, NumStandardDeviations: 1.0}, expectedL2_M1_CENTER, expectedL2_M1_SD, expectedL2_M1_UPPER, expectedL2_M1_LOWER},
		{"L3_M1", Params{Length: 3, NumStandardDeviations: 1.0}, expectedL3_M1_CENTER, expectedL3_M1_SD, expectedL3_M1_UPPER, expectedL3_M1_LOWER},
		{"L5_M1", Params{Length: 5, NumStandardDeviations: 1.0}, expectedL5_M1_CENTER, expectedL5_M1_SD, expectedL5_M1_UPPER, expectedL5_M1_LOWER},
		{"L8_M1", Params{Length: 8, NumStandardDeviations: 1.0}, expectedL8_M1_CENTER, expectedL8_M1_SD, expectedL8_M1_UPPER, expectedL8_M1_LOWER},
		{"L40_M1", Params{Length: 40, NumStandardDeviations: 1.0}, expectedL40_M1_CENTER, expectedL40_M1_SD, expectedL40_M1_UPPER, expectedL40_M1_LOWER},
		{"L60_M1", Params{Length: 60, NumStandardDeviations: 1.0}, expectedL60_M1_CENTER, expectedL60_M1_SD, expectedL60_M1_UPPER, expectedL60_M1_LOWER},
		{"L252_M1", Params{Length: 252, NumStandardDeviations: 1.0}, expectedL252_M1_CENTER, expectedL252_M1_SD, expectedL252_M1_UPPER, expectedL252_M1_LOWER},
		{"L20_M0", Params{Length: 20, NumStandardDeviations: 0.0}, expectedL20_M0_CENTER, expectedL20_M0_SD, expectedL20_M0_UPPER, expectedL20_M0_LOWER},
		{"L20_M0_5", Params{Length: 20, NumStandardDeviations: 0.5}, expectedL20_M0_5_CENTER, expectedL20_M0_5_SD, expectedL20_M0_5_UPPER, expectedL20_M0_5_LOWER},
		{"L20_M2", Params{Length: 20, NumStandardDeviations: 2.0}, expectedL20_M2_CENTER, expectedL20_M2_SD, expectedL20_M2_UPPER, expectedL20_M2_LOWER},
	}

	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			t.Parallel()

			indicator, err := NewUltimateBands(&tc.params)
			if err != nil {
				t.Fatalf("NewUltimateBands failed: %v", err)
			}
			if indicator.WarmupBars() != tc.params.Length-1 {
				t.Fatalf("WarmupBars() = %d, want %d", indicator.WarmupBars(), tc.params.Length-1)
			}

			for barIndex, closePrice := range testInput {
				computed := indicator.Update(closePrice)
				wantPrimed := barIndex >= tc.params.Length-1
				if indicator.IsPrimed() != wantPrimed {
					t.Fatalf("bar %d: IsPrimed() = %v, want %v", barIndex, indicator.IsPrimed(), wantPrimed)
				}
				assertScalar(t, computed.Center, tc.expectedCenter[barIndex], "center")
				assertScalar(t, computed.StandardDeviation, tc.expectedSd[barIndex], "sd")
				assertScalar(t, computed.Upper, tc.expectedUpper[barIndex], "upper")
				assertScalar(t, computed.Lower, tc.expectedLower[barIndex], "lower")
			}
		})
	}
}

func TestMnemonic(t *testing.T) {
	t.Parallel()

	negZero := math.Copysign(0.0, -1.0)
	tests := []struct {
		name     string
		params   Params
		expected string
	}{
		{"defaults", *DefaultParams(), "ulb(20, 1)"},
		{"fractional_scale", Params{Length: 20, NumStandardDeviations: 0.5}, "ulb(20, 0.5)"},
		{"negative_zero", Params{Length: 20, NumStandardDeviations: negZero}, "ulb(20, 0)"},
		{"bar_only", Params{Length: 20, NumStandardDeviations: 1.0, BarComponent: entities.BarMedianPrice}, "ulb(20, 1, hl/2)"},
		{"quote_only", Params{Length: 20, NumStandardDeviations: 1.0, QuoteComponent: entities.QuoteBidPrice}, "ulb(20, 1, b)"},
		{"trade_only", Params{Length: 20, NumStandardDeviations: 1.0, TradeComponent: entities.TradeVolume}, "ulb(20, 1, v)"},
		{"bar_and_quote", Params{Length: 20, NumStandardDeviations: 1.0, BarComponent: entities.BarHighPrice, QuoteComponent: entities.QuoteAskPrice}, "ulb(20, 1, h, a)"},
		{"bar_and_trade", Params{Length: 20, NumStandardDeviations: 1.0, BarComponent: entities.BarLowPrice, TradeComponent: entities.TradeVolume}, "ulb(20, 1, l, v)"},
		{"quote_and_trade", Params{Length: 20, NumStandardDeviations: 1.0, QuoteComponent: entities.QuoteWeightedMidPrice, TradeComponent: entities.TradeVolume}, "ulb(20, 1, (bas+abs)/(bs+as), v)"},
	}

	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			t.Parallel()
			if actual := tc.params.Mnemonic(); actual != tc.expected {
				t.Fatalf("Mnemonic() = %q, want %q", actual, tc.expected)
			}
		})
	}

	defaults := *DefaultParams()
	if defaults.StandardDeviationMnemonic() != "ulb-sd(20, 1)" {
		t.Fatalf("StandardDeviationMnemonic() = %q", defaults.StandardDeviationMnemonic())
	}
	if defaults.UpperMnemonic() != "ulb-upper(20, 1)" {
		t.Fatalf("UpperMnemonic() = %q", defaults.UpperMnemonic())
	}
	if defaults.LowerMnemonic() != "ulb-lower(20, 1)" {
		t.Fatalf("LowerMnemonic() = %q", defaults.LowerMnemonic())
	}
	if defaults.BandMnemonic() != "ulb-band(20, 1)" {
		t.Fatalf("BandMnemonic() = %q", defaults.BandMnemonic())
	}
}

func TestMetadata(t *testing.T) {
	t.Parallel()

	indicator, err := NewUltimateBandsDefault()
	if err != nil {
		t.Fatalf("NewUltimateBandsDefault failed: %v", err)
	}

	meta := indicator.Metadata()
	if meta.Identifier != core.UltimateBands {
		t.Fatalf("Identifier = %v, want %v", meta.Identifier, core.UltimateBands)
	}
	if len(meta.Outputs) != 5 {
		t.Fatalf("len(Outputs) = %d, want 5", len(meta.Outputs))
	}
	if meta.Outputs[0].Shape != shape.Scalar || meta.Outputs[0].Mnemonic != "ulb(20, 1)" {
		t.Fatalf("output[0] = %+v", meta.Outputs[0])
	}
	if meta.Outputs[4].Shape != shape.Band || meta.Outputs[4].Mnemonic != "ulb-band(20, 1)" {
		t.Fatalf("output[4] = %+v", meta.Outputs[4])
	}
}

func TestEdgeCasesResetEntitiesAndConcurrency(t *testing.T) {
	t.Parallel()

	if _, err := NewUltimateBands(&Params{Length: 0, NumStandardDeviations: 1.0}); err == nil {
		t.Fatal("expected error for Length = 0")
	}
	if _, err := NewUltimateBands(&Params{Length: 20, NumStandardDeviations: -0.5}); err == nil {
		t.Fatal("expected error for negative NumStandardDeviations")
	}
	if _, err := NewUltimateBands(&Params{Length: 20, NumStandardDeviations: math.NaN()}); err == nil {
		t.Fatal("expected error for NaN NumStandardDeviations")
	}
	if _, err := NewUltimateBands(&Params{Length: 20, NumStandardDeviations: math.Inf(1)}); err == nil {
		t.Fatal("expected error for Inf NumStandardDeviations")
	}

	first, _ := NewUltimateBandsDefault()
	second, _ := NewUltimateBandsDefault()
	for barIndex := range 25 {
		first.Update(testInput[barIndex])
		second.Update(testInput[barIndex])
	}

	missing := first.Update(math.NaN())
	if !math.IsNaN(missing.Center) || !math.IsNaN(missing.StandardDeviation) {
		t.Fatalf("expected NaN output for missing sample, got %+v", missing)
	}
	if _, err := first.TryUpdate(math.Inf(1)); err == nil {
		t.Fatal("expected error for +Inf sample")
	}
	if !sameBandsOutput(first.Update(testInput[25]), second.Update(testInput[25])) {
		t.Fatal("missing/rejected inputs mutated indicator state")
	}

	first.Reset()
	if first.IsPrimed() || first.SamplesSeen() != 0 || !math.IsNaN(first.Center()) {
		t.Fatal("Reset did not restore initial unprimed state")
	}

	fresh, _ := NewUltimateBandsDefault()
	for barIndex, closePrice := range testInput {
		if !sameBandsOutput(first.Update(closePrice), fresh.Update(closePrice)) {
			t.Fatalf("mismatch after Reset at bar %d", barIndex)
		}
	}

	entityIndicator, _ := NewUltimateBands(&Params{
		Length:                3,
		NumStandardDeviations: 1.0,
		BarComponent:          entities.BarMedianPrice,
	})
	ts := time.Date(2024, time.May, 1, 0, 0, 0, 0, time.UTC)
	out0 := entityIndicator.UpdateBar(&entities.Bar{
		Time: ts, Open: testOpen[0], High: testHigh[0], Low: testLow[0], Close: testInput[0], Volume: 100,
	})
	band0, ok := out0[4].(*outputs.Band)
	if !ok || !band0.IsEmpty() {
		t.Fatalf("expected empty Band on unprimed bar, got %#v", out0[4])
	}
	_ = entityIndicator.UpdateQuote(&entities.Quote{Time: ts, Bid: 99, Ask: 101, BidSize: 10, AskSize: 10})
	out2 := entityIndicator.UpdateTrade(&entities.Trade{Time: ts, Price: 102, Volume: 25})
	band2, ok := out2[4].(*outputs.Band)
	if !ok || band2.IsEmpty() {
		t.Fatalf("expected primed Band on bar 2, got %#v", out2[4])
	}
	out3 := entityIndicator.UpdateScalar(&entities.Scalar{Time: ts, Value: 105})
	band3, ok := out3[4].(*outputs.Band)
	if !ok || band3.IsEmpty() || band3.Lower > band3.Upper {
		t.Fatalf("unexpected Band on bar 3: %#v", out3[4])
	}

	var waitGroup sync.WaitGroup
	waitGroup.Add(2)
	go func() {
		defer waitGroup.Done()
		for _, closePrice := range testInput[:50] {
			entityIndicator.Update(closePrice)
		}
	}()
	go func() {
		defer waitGroup.Done()
		for range 50 {
			_ = entityIndicator.IsPrimed()
			_ = entityIndicator.Center()
			_ = entityIndicator.StandardDeviation()
			_ = entityIndicator.Upper()
			_ = entityIndicator.Lower()
			_ = entityIndicator.LastOutput()
			_ = entityIndicator.State()
		}
	}()
	waitGroup.Wait()
}
