//nolint:testpackage
package ultimatechannel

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

func sameChannelOutput(left, right ChannelOutput) bool {
	return sameFloatOrNaN(left.Center, right.Center) &&
		sameFloatOrNaN(left.SmoothedTrueRange, right.SmoothedTrueRange) &&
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
		expectedStr    []float64
		expectedUpper  []float64
		expectedLower  []float64
	}{
		{"L20_S20_M1", Params{Length: 20, StrLength: 20, NumStrs: 1}, expectedL20_S20_M1_CENTER, expectedL20_S20_M1_STR, expectedL20_S20_M1_UPPER, expectedL20_S20_M1_LOWER},
		{"L1_S1_M1", Params{Length: 1, StrLength: 1, NumStrs: 1}, expectedL1_S1_M1_CENTER, expectedL1_S1_M1_STR, expectedL1_S1_M1_UPPER, expectedL1_S1_M1_LOWER},
		{"L2_S2_M1", Params{Length: 2, StrLength: 2, NumStrs: 1}, expectedL2_S2_M1_CENTER, expectedL2_S2_M1_STR, expectedL2_S2_M1_UPPER, expectedL2_S2_M1_LOWER},
		{"L3_S3_M1", Params{Length: 3, StrLength: 3, NumStrs: 1}, expectedL3_S3_M1_CENTER, expectedL3_S3_M1_STR, expectedL3_S3_M1_UPPER, expectedL3_S3_M1_LOWER},
		{"L5_S5_M1", Params{Length: 5, StrLength: 5, NumStrs: 1}, expectedL5_S5_M1_CENTER, expectedL5_S5_M1_STR, expectedL5_S5_M1_UPPER, expectedL5_S5_M1_LOWER},
		{"L10_5_S10_5_M1", Params{Length: 10.5, StrLength: 10.5, NumStrs: 1}, expectedL10_5_S10_5_M1_CENTER, expectedL10_5_S10_5_M1_STR, expectedL10_5_S10_5_M1_UPPER, expectedL10_5_S10_5_M1_LOWER},
		{"L40_S40_M1", Params{Length: 40, StrLength: 40, NumStrs: 1}, expectedL40_S40_M1_CENTER, expectedL40_S40_M1_STR, expectedL40_S40_M1_UPPER, expectedL40_S40_M1_LOWER},
		{"L252_S252_M1", Params{Length: 252, StrLength: 252, NumStrs: 1}, expectedL252_S252_M1_CENTER, expectedL252_S252_M1_STR, expectedL252_S252_M1_UPPER, expectedL252_S252_M1_LOWER},
		{"L20_S5_M1", Params{Length: 20, StrLength: 5, NumStrs: 1}, expectedL20_S5_M1_CENTER, expectedL20_S5_M1_STR, expectedL20_S5_M1_UPPER, expectedL20_S5_M1_LOWER},
		{"L5_S20_M1", Params{Length: 5, StrLength: 20, NumStrs: 1}, expectedL5_S20_M1_CENTER, expectedL5_S20_M1_STR, expectedL5_S20_M1_UPPER, expectedL5_S20_M1_LOWER},
		{"L20_S60_M1", Params{Length: 20, StrLength: 60, NumStrs: 1}, expectedL20_S60_M1_CENTER, expectedL20_S60_M1_STR, expectedL20_S60_M1_UPPER, expectedL20_S60_M1_LOWER},
		{"L60_S20_M1", Params{Length: 60, StrLength: 20, NumStrs: 1}, expectedL60_S20_M1_CENTER, expectedL60_S20_M1_STR, expectedL60_S20_M1_UPPER, expectedL60_S20_M1_LOWER},
		{"L20_S10_5_M1", Params{Length: 20, StrLength: 10.5, NumStrs: 1}, expectedL20_S10_5_M1_CENTER, expectedL20_S10_5_M1_STR, expectedL20_S10_5_M1_UPPER, expectedL20_S10_5_M1_LOWER},
		{"L20_S20_M0", Params{Length: 20, StrLength: 20, NumStrs: 0}, expectedL20_S20_M0_CENTER, expectedL20_S20_M0_STR, expectedL20_S20_M0_UPPER, expectedL20_S20_M0_LOWER},
		{"L20_S20_M0_5", Params{Length: 20, StrLength: 20, NumStrs: 0.5}, expectedL20_S20_M0_5_CENTER, expectedL20_S20_M0_5_STR, expectedL20_S20_M0_5_UPPER, expectedL20_S20_M0_5_LOWER},
		{"L20_S20_M2", Params{Length: 20, StrLength: 20, NumStrs: 2}, expectedL20_S20_M2_CENTER, expectedL20_S20_M2_STR, expectedL20_S20_M2_UPPER, expectedL20_S20_M2_LOWER},
	}

	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			t.Parallel()

			indicator, err := NewUltimateChannel(&tc.params)
			if err != nil {
				t.Fatalf("NewUltimateChannel failed: %v", err)
			}
			if indicator.WarmupBars() != 0 {
				t.Fatalf("WarmupBars() = %d, want 0", indicator.WarmupBars())
			}
			if indicator.IsPrimed() {
				t.Fatal("IsPrimed() = true before any sample")
			}

			for barIndex, closePrice := range testInput {
				computed := indicator.Update(closePrice, testHigh[barIndex], testLow[barIndex])
				if !indicator.IsPrimed() {
					t.Fatalf("bar %d: IsPrimed() = false, want true", barIndex)
				}
				assertScalar(t, computed.Center, tc.expectedCenter[barIndex], "center")
				assertScalar(t, computed.SmoothedTrueRange, tc.expectedStr[barIndex], "str")
				assertScalar(t, computed.Upper, tc.expectedUpper[barIndex], "upper")
				assertScalar(t, computed.Lower, tc.expectedLower[barIndex], "lower")
			}
		})
	}
}

func TestMnemonicAndMetadata(t *testing.T) {
	t.Parallel()

	negZero := math.Copysign(0.0, -1.0)
	tests := []struct {
		name     string
		params   Params
		expected string
	}{
		{"defaults", *DefaultParams(), "ulch(20, 20, 1)"},
		{"fractional", Params{Length: 10.5, StrLength: 15.5, NumStrs: 0.5}, "ulch(10.5, 15.5, 0.5)"},
		{"negative_zero", Params{Length: 20, StrLength: 20, NumStrs: negZero}, "ulch(20, 20, 0)"},
		{"bar_only", Params{Length: 20, StrLength: 20, NumStrs: 1.0, BarComponent: entities.BarMedianPrice}, "ulch(20, 20, 1, hl/2)"},
		{"quote_only", Params{Length: 20, StrLength: 20, NumStrs: 1.0, QuoteComponent: entities.QuoteBidPrice}, "ulch(20, 20, 1, b)"},
		{"trade_only", Params{Length: 20, StrLength: 20, NumStrs: 1.0, TradeComponent: entities.TradeVolume}, "ulch(20, 20, 1, v)"},
		{"bar_and_quote", Params{Length: 20, StrLength: 20, NumStrs: 1.0, BarComponent: entities.BarHighPrice, QuoteComponent: entities.QuoteAskPrice}, "ulch(20, 20, 1, h, a)"},
		{"bar_and_trade", Params{Length: 20, StrLength: 20, NumStrs: 1.0, BarComponent: entities.BarLowPrice, TradeComponent: entities.TradeVolume}, "ulch(20, 20, 1, l, v)"},
		{"quote_and_trade", Params{Length: 20, StrLength: 20, NumStrs: 1.0, QuoteComponent: entities.QuoteWeightedMidPrice, TradeComponent: entities.TradeVolume}, "ulch(20, 20, 1, (bas+abs)/(bs+as), v)"},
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
	if defaults.SmoothedTrueRangeMnemonic() != "ulch-str(20, 20, 1)" {
		t.Fatalf("SmoothedTrueRangeMnemonic() = %q", defaults.SmoothedTrueRangeMnemonic())
	}
	if defaults.UpperMnemonic() != "ulch-upper(20, 20, 1)" {
		t.Fatalf("UpperMnemonic() = %q", defaults.UpperMnemonic())
	}
	if defaults.LowerMnemonic() != "ulch-lower(20, 20, 1)" {
		t.Fatalf("LowerMnemonic() = %q", defaults.LowerMnemonic())
	}
	if defaults.BandMnemonic() != "ulch-band(20, 20, 1)" {
		t.Fatalf("BandMnemonic() = %q", defaults.BandMnemonic())
	}

	indicator, err := NewUltimateChannelDefault()
	if err != nil {
		t.Fatalf("NewUltimateChannelDefault failed: %v", err)
	}
	meta := indicator.Metadata()
	if meta.Identifier != core.UltimateChannel {
		t.Fatalf("Identifier = %v, want %v", meta.Identifier, core.UltimateChannel)
	}
	if len(meta.Outputs) != 5 {
		t.Fatalf("len(Outputs) = %d, want 5", len(meta.Outputs))
	}
	if meta.Outputs[0].Shape != shape.Scalar || meta.Outputs[0].Mnemonic != "ulch(20, 20, 1)" {
		t.Fatalf("output[0] = %+v", meta.Outputs[0])
	}
	if meta.Outputs[1].Shape != shape.Scalar || meta.Outputs[1].Mnemonic != "ulch-str(20, 20, 1)" {
		t.Fatalf("output[1] = %+v", meta.Outputs[1])
	}
	if meta.Outputs[4].Shape != shape.Band || meta.Outputs[4].Mnemonic != "ulch-band(20, 20, 1)" {
		t.Fatalf("output[4] = %+v", meta.Outputs[4])
	}
}

func TestEdgeCasesOvershootEntitiesAndConcurrency(t *testing.T) {
	t.Parallel()

	if _, err := NewUltimateChannel(&Params{Length: 0.5, StrLength: 20, NumStrs: 1}); err == nil {
		t.Fatal("expected error for Length < 1")
	}
	if _, err := NewUltimateChannel(&Params{Length: 20, StrLength: 0, NumStrs: 1}); err == nil {
		t.Fatal("expected error for StrLength < 1")
	}
	if _, err := NewUltimateChannel(&Params{Length: 20, StrLength: 20, NumStrs: -0.1}); err == nil {
		t.Fatal("expected error for negative NumStrs")
	}
	if _, err := NewUltimateChannel(&Params{Length: math.NaN(), StrLength: 20, NumStrs: 1}); err == nil {
		t.Fatal("expected error for NaN Length")
	}

	gaps, _ := NewUltimateChannelDefault()
	if got := gaps.Update(100, 101, 99); got != (ChannelOutput{100, 2, 102, 98}) {
		t.Fatalf("bar 0 = %+v", got)
	}
	if got := gaps.Update(111, 112, 110); got != (ChannelOutput{111, 12, 123, 99}) {
		t.Fatalf("bar 1 = %+v", got)
	}
	if got := gaps.Update(90, 91, 89); got != (ChannelOutput{90, 22, 112, 68}) {
		t.Fatalf("bar 2 = %+v", got)
	}

	overshoot, _ := NewUltimateChannelDefault()
	timestamp := time.Date(2024, time.May, 1, 0, 0, 0, 0, time.UTC)
	for range 50 {
		overshoot.UpdateBar(&entities.Bar{Time: timestamp, Open: 100, High: 150, Low: 50, Close: 100, Volume: 100})
	}
	sawNegativeStr := false
	for range 80 {
		out := overshoot.UpdateBar(&entities.Bar{Time: timestamp, Open: 100, High: 100, Low: 100, Close: 100, Volume: 100})
		strScalar := out[1].(entities.Scalar)
		upperScalar := out[2].(entities.Scalar)
		lowerScalar := out[3].(entities.Scalar)
		bandOut := out[4].(*outputs.Band)
		if strScalar.Value < 0 {
			sawNegativeStr = true
			if upperScalar.Value >= lowerScalar.Value {
				t.Fatalf("expected scalar upper < lower when STR < 0, got %v >= %v", upperScalar.Value, lowerScalar.Value)
			}
			if bandOut.Lower > bandOut.Upper {
				t.Fatalf("expected composite Band Lower <= Upper, got %+v", bandOut)
			}
		}
	}
	if !sawNegativeStr {
		t.Fatal("expected negative STR overshoot on range step-down")
	}

	first, _ := NewUltimateChannelDefault()
	second, _ := NewUltimateChannelDefault()
	for barIndex := range 25 {
		first.Update(testInput[barIndex], testHigh[barIndex], testLow[barIndex])
		second.Update(testInput[barIndex], testHigh[barIndex], testLow[barIndex])
	}

	missing := first.Update(math.NaN(), testHigh[25], testLow[25])
	if !math.IsNaN(missing.Center) || !math.IsNaN(missing.SmoothedTrueRange) {
		t.Fatalf("expected NaN output for missing sample, got %+v", missing)
	}
	if _, err := first.TryUpdate(math.Inf(1), 105, 95); err == nil {
		t.Fatal("expected error for +Inf sample")
	}
	if _, err := first.TryUpdate(100, 99, 98); err == nil {
		t.Fatal("expected error for close > high")
	}
	if _, err := first.TryUpdate(1e308, 1e308, -1e308); err == nil {
		t.Fatal("expected error for true range overflow")
	}
	if !sameChannelOutput(
		first.Update(testInput[25], testHigh[25], testLow[25]),
		second.Update(testInput[25], testHigh[25], testLow[25]),
	) {
		t.Fatal("missing/rejected inputs mutated indicator state")
	}

	first.Reset()
	if first.IsPrimed() || first.SamplesSeen() != 0 || !math.IsNaN(first.Center()) {
		t.Fatal("Reset did not restore initial unprimed state")
	}
	fresh, _ := NewUltimateChannelDefault()
	for barIndex, closePrice := range testInput {
		if !sameChannelOutput(
			first.Update(closePrice, testHigh[barIndex], testLow[barIndex]),
			fresh.Update(closePrice, testHigh[barIndex], testLow[barIndex]),
		) {
			t.Fatalf("mismatch after Reset at bar %d", barIndex)
		}
	}

	entityIndicator, _ := NewUltimateChannel(&Params{
		Length:       5,
		StrLength:    5,
		NumStrs:      1,
		BarComponent: entities.BarMedianPrice,
	})
	out0 := entityIndicator.UpdateBar(&entities.Bar{
		Time: timestamp, Open: 100, High: 110, Low: 90, Close: 105, Volume: 100,
	})
	if out0[0].(entities.Scalar).Value != 100 || out0[1].(entities.Scalar).Value != 20 {
		t.Fatalf("unexpected UpdateBar median output: %#v", out0)
	}
	nanOut := entityIndicator.UpdateBar(&entities.Bar{
		Time: timestamp, Open: 100, High: math.NaN(), Low: 90, Close: 105, Volume: 100,
	})
	if !nanOut[4].(*outputs.Band).IsEmpty() {
		t.Fatalf("expected empty band on NaN bar, got %#v", nanOut[4])
	}
	_ = entityIndicator.UpdateQuote(&entities.Quote{Time: timestamp, Bid: 99, Ask: 101, BidSize: 10, AskSize: 10})
	_ = entityIndicator.UpdateTrade(&entities.Trade{Time: timestamp, Price: 102, Volume: 25})
	_ = entityIndicator.UpdateScalar(&entities.Scalar{Time: timestamp, Value: 105})

	var waitGroup sync.WaitGroup
	waitGroup.Add(2)
	go func() {
		defer waitGroup.Done()
		for barIndex := range 50 {
			entityIndicator.Update(testInput[barIndex], testHigh[barIndex], testLow[barIndex])
		}
	}()
	go func() {
		defer waitGroup.Done()
		for range 50 {
			_ = entityIndicator.IsPrimed()
			_ = entityIndicator.Center()
			_ = entityIndicator.SmoothedTrueRange()
			_ = entityIndicator.Upper()
			_ = entityIndicator.Lower()
			_ = entityIndicator.LastOutput()
			_ = entityIndicator.State()
		}
	}()
	waitGroup.Wait()
}
