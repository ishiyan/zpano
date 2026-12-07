//nolint:testpackage
package superpassbandfilter

import (
	"math"
	"testing"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
	"zpano/indicators/core/outputs"
	"zpano/indicators/core/outputs/shape"
)

const fixtureTolerance = 1e-13

type referenceCase struct {
	name           string
	params         Params
	expectedPb     []float64
	expectedRms    []float64
	expectedNegRms []float64
}

func allReferenceCases() []referenceCase {
	return []referenceCase{
		{"P12_6_P210_W50", Params{Period1: 2.6, Period2: 10, RmsWindow: 50}, expectedP12_6_P210_W50_PB, expectedP12_6_P210_W50_RMS, expectedP12_6_P210_W50_NEG_RMS},
		{"P13_P24_W50", Params{Period1: 3, Period2: 4, RmsWindow: 50}, expectedP13_P24_W50_PB, expectedP13_P24_W50_RMS, expectedP13_P24_W50_NEG_RMS},
		{"P14_P23_W50", Params{Period1: 4, Period2: 3, RmsWindow: 50}, expectedP14_P23_W50_PB, expectedP14_P23_W50_RMS, expectedP14_P23_W50_NEG_RMS},
		{"P15_P210_W50", Params{Period1: 5, Period2: 10, RmsWindow: 50}, expectedP15_P210_W50_PB, expectedP15_P210_W50_RMS, expectedP15_P210_W50_NEG_RMS},
		{"P110_P220_W50", Params{Period1: 10, Period2: 20, RmsWindow: 50}, expectedP110_P220_W50_PB, expectedP110_P220_W50_RMS, expectedP110_P220_W50_NEG_RMS},
		{"P120_P240_W50", Params{Period1: 20, Period2: 40, RmsWindow: 50}, expectedP120_P240_W50_PB, expectedP120_P240_W50_RMS, expectedP120_P240_W50_NEG_RMS},
		{"P140_P260_W50", Params{Period1: 40, Period2: 60, RmsWindow: 50}, expectedP140_P260_W50_PB, expectedP140_P260_W50_RMS, expectedP140_P260_W50_NEG_RMS},
		{"P160_P240_W50", Params{Period1: 60, Period2: 40, RmsWindow: 50}, expectedP160_P240_W50_PB, expectedP160_P240_W50_RMS, expectedP160_P240_W50_NEG_RMS},
		{"P140_P240_W50", Params{Period1: 40, Period2: 40, RmsWindow: 50}, expectedP140_P240_W50_PB, expectedP140_P240_W50_RMS, expectedP140_P240_W50_NEG_RMS},
		{"P140_P241_W50", Params{Period1: 40, Period2: 41, RmsWindow: 50}, expectedP140_P241_W50_PB, expectedP140_P241_W50_RMS, expectedP140_P241_W50_NEG_RMS},
		{"P140_5_P260_5_W50", Params{Period1: 40.5, Period2: 60.5, RmsWindow: 50}, expectedP140_5_P260_5_W50_PB, expectedP140_5_P260_5_W50_RMS, expectedP140_5_P260_5_W50_NEG_RMS},
		{"P180_P2120_W50", Params{Period1: 80, Period2: 120, RmsWindow: 50}, expectedP180_P2120_W50_PB, expectedP180_P2120_W50_RMS, expectedP180_P2120_W50_NEG_RMS},
		{"P1150_P2200_W50", Params{Period1: 150, Period2: 200, RmsWindow: 50}, expectedP1150_P2200_W50_PB, expectedP1150_P2200_W50_RMS, expectedP1150_P2200_W50_NEG_RMS},
		{"P1200_P2252_W50", Params{Period1: 200, Period2: 252, RmsWindow: 50}, expectedP1200_P2252_W50_PB, expectedP1200_P2252_W50_RMS, expectedP1200_P2252_W50_NEG_RMS},
		{"P140_P260_W1", Params{Period1: 40, Period2: 60, RmsWindow: 1}, expectedP140_P260_W1_PB, expectedP140_P260_W1_RMS, expectedP140_P260_W1_NEG_RMS},
		{"P140_P260_W2", Params{Period1: 40, Period2: 60, RmsWindow: 2}, expectedP140_P260_W2_PB, expectedP140_P260_W2_RMS, expectedP140_P260_W2_NEG_RMS},
		{"P140_P260_W10", Params{Period1: 40, Period2: 60, RmsWindow: 10}, expectedP140_P260_W10_PB, expectedP140_P260_W10_RMS, expectedP140_P260_W10_NEG_RMS},
		{"P140_P260_W100", Params{Period1: 40, Period2: 60, RmsWindow: 100}, expectedP140_P260_W100_PB, expectedP140_P260_W100_RMS, expectedP140_P260_W100_NEG_RMS},
		{"P140_P260_W252", Params{Period1: 40, Period2: 60, RmsWindow: 252}, expectedP140_P260_W252_PB, expectedP140_P260_W252_RMS, expectedP140_P260_W252_NEG_RMS},
		{"P140_P260_W300", Params{Period1: 40, Period2: 60, RmsWindow: 300}, expectedP140_P260_W300_PB, expectedP140_P260_W300_RMS, expectedP140_P260_W300_NEG_RMS},
	}
}

func assertScalarEqual(t *testing.T, actual, expected float64, label string) {
	t.Helper()
	if math.IsNaN(expected) {
		if !math.IsNaN(actual) {
			t.Fatalf("%s: expected NaN, got %.17g", label, actual)
		}
		return
	}
	if math.IsNaN(actual) {
		t.Fatalf("%s: expected %.17g, got NaN", label, expected)
	}
	if math.Abs(actual-expected) > fixtureTolerance {
		t.Fatalf("%s: expected %.17g, got %.17g (diff %.3e)", label, expected, actual, math.Abs(actual-expected))
	}

}

func TestSuperPassbandFilterReferenceCases(t *testing.T) {
	t.Parallel()

	cases := allReferenceCases()
	if len(cases) != 20 {
		t.Fatalf("expected 20 reference cases, got %d", len(cases))
	}

	for _, tc := range cases {
		tc := tc
		t.Run(tc.name, func(t *testing.T) {
			t.Parallel()

			params := tc.params
			indicator, err := NewSuperPassbandFilter(&params)
			if err != nil {
				t.Fatalf("NewSuperPassbandFilter failed: %v", err)
			}

			expectedWarmup := params.RmsWindow - 1
			if expectedWarmup < 1 {
				expectedWarmup = 1
			}
			if indicator.PassbandWarmupBars() != 1 {
				t.Fatalf("PassbandWarmupBars = %d, want 1", indicator.PassbandWarmupBars())
			}
			if indicator.WarmupBars() != expectedWarmup {
				t.Fatalf("WarmupBars = %d, want %d", indicator.WarmupBars(), expectedWarmup)
			}

			for barIndex, closePrice := range testInput {
				computed := indicator.Update(closePrice)
				if indicator.IsPassbandPrimed() != (barIndex >= 1) {
					t.Fatalf("bar %d: IsPassbandPrimed = %v, want %v", barIndex, indicator.IsPassbandPrimed(), barIndex >= 1)
				}
				if indicator.IsPrimed() != (barIndex >= expectedWarmup) {
					t.Fatalf("bar %d: IsPrimed = %v, want %v", barIndex, indicator.IsPrimed(), barIndex >= expectedWarmup)
				}
				assertScalarEqual(t, computed.Passband, tc.expectedPb[barIndex], "passband")
				assertScalarEqual(t, computed.Rms, tc.expectedRms[barIndex], "rms")
				assertScalarEqual(t, computed.NegativeRms, tc.expectedNegRms[barIndex], "negativeRms")
			}

			lastIndex := len(testInput) - 1
			assertScalarEqual(t, indicator.PassbandValue(), tc.expectedPb[lastIndex], "PassbandValue")
			assertScalarEqual(t, indicator.RmsValue(), tc.expectedRms[lastIndex], "RmsValue")
			assertScalarEqual(t, indicator.NegativeRmsValue(), tc.expectedNegRms[lastIndex], "NegativeRmsValue")
		})
	}
}

func TestSuperPassbandFilterMnemonics(t *testing.T) {
	t.Parallel()

	defaults := DefaultParams()
	if got := defaults.Mnemonic(); got != "spbf(40, 60, 50)" {
		t.Fatalf("default mnemonic = %q, want %q", got, "spbf(40, 60, 50)")
	}
	if got := defaults.RmsMnemonic(); got != "spbf-rms(40, 60, 50)" {
		t.Fatalf("rms mnemonic = %q, want %q", got, "spbf-rms(40, 60, 50)")
	}
	if got := defaults.NegativeRmsMnemonic(); got != "spbf-neg-rms(40, 60, 50)" {
		t.Fatalf("neg-rms mnemonic = %q, want %q", got, "spbf-neg-rms(40, 60, 50)")
	}
	if got := defaults.BandMnemonic(); got != "spbf-band(40, 60, 50)" {
		t.Fatalf("band mnemonic = %q, want %q", got, "spbf-band(40, 60, 50)")
	}

	subtests := []struct {
		name   string
		params Params
		want   string
	}{
		{"Fractional", Params{Period1: 40.5, Period2: 60.5, RmsWindow: 50}, "spbf(40.5, 60.5, 50)"},
		{"BarOnly", Params{Period1: 40, Period2: 60, RmsWindow: 50, BarComponent: entities.BarMedianPrice}, "spbf(40, 60, 50, hl/2)"},
		{"QuoteOnly", Params{Period1: 40, Period2: 60, RmsWindow: 50, QuoteComponent: entities.QuoteBidPrice}, "spbf(40, 60, 50, b)"},
		{"TradeOnly", Params{Period1: 40, Period2: 60, RmsWindow: 50, TradeComponent: entities.TradeVolume}, "spbf(40, 60, 50, v)"},
		{"BarAndQuote", Params{Period1: 40, Period2: 60, RmsWindow: 50, BarComponent: entities.BarTypicalPrice, QuoteComponent: entities.QuoteAskPrice}, "spbf(40, 60, 50, hlc/3, a)"},
		{"BarAndTrade", Params{Period1: 40, Period2: 60, RmsWindow: 50, BarComponent: entities.BarOpenPrice, TradeComponent: entities.TradeVolume}, "spbf(40, 60, 50, o, v)"},
		{"QuoteAndTrade", Params{Period1: 40, Period2: 60, RmsWindow: 50, QuoteComponent: entities.QuoteWeightedPrice, TradeComponent: entities.TradeVolume}, "spbf(40, 60, 50, (bbs+aas)/(bs+as), v)"},
		{"AllThree", Params{Period1: 40, Period2: 60, RmsWindow: 50, BarComponent: entities.BarAveragePrice, QuoteComponent: entities.QuoteAskPrice, TradeComponent: entities.TradeVolume}, "spbf(40, 60, 50, ohlc/4, a, v)"},
	}

	for _, tc := range subtests {
		tc := tc
		t.Run(tc.name, func(t *testing.T) {
			t.Parallel()
			if got := tc.params.Mnemonic(); got != tc.want {
				t.Fatalf("Mnemonic() = %q, want %q", got, tc.want)
			}
		})
	}
}

func TestSuperPassbandFilterMetadata(t *testing.T) {
	t.Parallel()

	indicator, err := NewSuperPassbandFilter(nil)
	if err != nil {
		t.Fatalf("NewSuperPassbandFilter(nil) failed: %v", err)
	}

	meta := indicator.Metadata()
	if meta.Identifier != core.SuperPassbandFilter {
		t.Fatalf("Identifier = %v, want %v", meta.Identifier, core.SuperPassbandFilter)
	}
	if meta.Mnemonic != "spbf(40, 60, 50)" {
		t.Fatalf("Mnemonic = %q, want %q", meta.Mnemonic, "spbf(40, 60, 50)")
	}
	if len(meta.Outputs) != 4 {
		t.Fatalf("len(Outputs) = %d, want 4", len(meta.Outputs))
	}

	if meta.Outputs[0].Shape != shape.Scalar || meta.Outputs[0].Mnemonic != "spbf(40, 60, 50)" {
		t.Fatalf("Output[0] = %+v", meta.Outputs[0])
	}
	if meta.Outputs[1].Shape != shape.Scalar || meta.Outputs[1].Mnemonic != "spbf-rms(40, 60, 50)" {
		t.Fatalf("Output[1] = %+v", meta.Outputs[1])
	}
	if meta.Outputs[2].Shape != shape.Scalar || meta.Outputs[2].Mnemonic != "spbf-neg-rms(40, 60, 50)" {
		t.Fatalf("Output[2] = %+v", meta.Outputs[2])
	}
	if meta.Outputs[3].Shape != shape.Band || meta.Outputs[3].Mnemonic != "spbf-band(40, 60, 50)" {
		t.Fatalf("Output[3] = %+v", meta.Outputs[3])
	}
}

func TestSuperPassbandFilterValidationNanInfAndReset(t *testing.T) {
	t.Parallel()

	badParams := []Params{
		{},
		{Period1: 2.5, Period2: 60, RmsWindow: 50},
		{Period1: 40, Period2: 2.5, RmsWindow: 50},
		{Period1: -10, Period2: 60, RmsWindow: 50},
		{Period1: math.NaN(), Period2: 60, RmsWindow: 50},
		{Period1: math.Inf(1), Period2: 60, RmsWindow: 50},
		{Period1: 40, Period2: 60, RmsWindow: 0},
		{Period1: 40, Period2: 60, RmsWindow: -5},
		{Period1: 40, Period2: 60, RmsWindow: 50, BarComponent: entities.BarComponent(99)},
	}
	for _, bad := range badParams {
		candidate := bad
		if _, err := NewSuperPassbandFilter(&candidate); err == nil {
			t.Errorf("expected error for params %+v", candidate)
		}
	}

	first, err := NewSuperPassbandFilterDefault()
	if err != nil {
		t.Fatalf("NewSuperPassbandFilterDefault failed: %v", err)
	}
	second, err := NewSuperPassbandFilterDefault()
	if err != nil {
		t.Fatalf("NewSuperPassbandFilterDefault failed: %v", err)
	}

	for _, price := range testInput[:55] {
		first.Update(price)
		second.Update(price)
	}

	beforeState := first.State()
	nanOut := first.Update(math.NaN())
	if !math.IsNaN(nanOut.Passband) || !math.IsNaN(nanOut.Rms) || !math.IsNaN(nanOut.NegativeRms) {
		t.Fatalf("expected all NaN for NaN sample, got %+v", nanOut)
	}
	if first.State() != beforeState {
		t.Fatalf("NaN mutated state: got %+v, want %+v", first.State(), beforeState)
	}

	if _, err := first.TryUpdate(math.Inf(1)); err == nil {
		t.Fatal("expected error on +Inf")
	}
	if first.State() != beforeState {
		t.Fatalf("+Inf mutated state: got %+v, want %+v", first.State(), beforeState)
	}

	nextFirst := first.Update(testInput[55])
	nextSecond := second.Update(testInput[55])
	if nextFirst != nextSecond {
		t.Fatalf("post-NaN divergence: %+v vs %+v", nextFirst, nextSecond)
	}

	first.Reset()
	if first.IsPrimed() || first.IsPassbandPrimed() || first.SamplesSeen() != 0 {
		t.Fatal("Reset did not clear priming/sample count")
	}
	fresh, _ := NewSuperPassbandFilterDefault()
	for barIndex, price := range testInput {
		got := first.Update(price)
		want := fresh.Update(price)
		assertScalarEqual(t, got.Passband, want.Passband, "reset pb")
		assertScalarEqual(t, got.Rms, want.Rms, "reset rms")
		assertScalarEqual(t, got.NegativeRms, want.NegativeRms, "reset negRms")
		_ = barIndex
	}
}

func TestSuperPassbandFilterEntityUpdates(t *testing.T) {
	t.Parallel()

	timestamp := time.Date(2024, 7, 1, 0, 0, 0, 0, time.UTC)
	indicator, err := NewSuperPassbandFilter(&Params{
		Period1:      10,
		Period2:      20,
		RmsWindow:    3,
		BarComponent: entities.BarMedianPrice,
	})
	if err != nil {
		t.Fatalf("NewSuperPassbandFilter failed: %v", err)
	}

	bar0 := &entities.Bar{Time: timestamp, Open: testOpen[0], High: testHigh[0], Low: testLow[0], Close: testInput[0], Volume: 1000}
	out0 := indicator.UpdateBar(bar0)
	if len(out0) != 4 {
		t.Fatalf("len(out0) = %d, want 4", len(out0))
	}
	band0, ok := out0[3].(*outputs.Band)
	if !ok || !band0.IsEmpty() {
		t.Fatalf("expected empty band on bar 0, got %+v", out0[3])
	}

	quote1 := &entities.Quote{Time: timestamp, Bid: 99.0, Ask: 101.0, BidSize: 10, AskSize: 10}
	out1 := indicator.UpdateQuote(quote1)
	band1 := out1[3].(*outputs.Band)
	if !band1.IsEmpty() {
		t.Fatalf("expected empty band on bar 1, got %+v", band1)
	}

	trade2 := &entities.Trade{Time: timestamp, Price: 104.0, Volume: 50}
	out2 := indicator.UpdateTrade(trade2)
	band2 := out2[3].(*outputs.Band)
	if band2.IsEmpty() {
		t.Fatal("expected primed non-empty band on bar 2")
	}
	rms2 := out2[1].(entities.Scalar).Value
	negRms2 := out2[2].(entities.Scalar).Value
	if band2.Lower != negRms2 || band2.Upper != rms2 {
		t.Fatalf("band mismatch: got (%v, %v), want (%v, %v)", band2.Lower, band2.Upper, negRms2, rms2)
	}

	scalar3 := &entities.Scalar{Time: timestamp, Value: 106.0}
	out3 := indicator.UpdateScalar(scalar3)
	band3 := out3[3].(*outputs.Band)
	if band3.IsEmpty() || band3.Lower > band3.Upper {
		t.Fatalf("invalid band on bar 3: %+v", band3)
	}
}
