//nolint:testpackage
package truncatedbandpassfilter

import (
	"math"
	"testing"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
	"zpano/indicators/core/outputs/shape"
)

const fixtureTolerance = 1e-13

type referenceCase struct {
	name        string
	period      int
	bandwidth   float64
	length      int
	expectedBPT []float64
	expectedBP  []float64
}

func assertCloseOrNaN(t *testing.T, actual, expected float64, label string) {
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
	allowed := math.Max(fixtureTolerance, fixtureTolerance*math.Abs(expected))
	if math.Abs(actual-expected) > allowed {
		t.Fatalf("%s: expected %.17g, got %.17g (diff %.3e > %.3e)", label, expected, actual, math.Abs(actual-expected), allowed)
	}
}

func referenceCases() []referenceCase {
	return []referenceCase{
		{"P20_B0_1_L10", 20, 0.1, 10, expectedP20_B0_1_L10_BPT, expectedP20_B0_1_L10_BP},
		{"P20_B0_1_L1", 20, 0.1, 1, expectedP20_B0_1_L1_BPT, expectedP20_B0_1_L1_BP},
		{"P20_B0_1_L2", 20, 0.1, 2, expectedP20_B0_1_L2_BPT, expectedP20_B0_1_L2_BP},
		{"P20_B0_1_L5", 20, 0.1, 5, expectedP20_B0_1_L5_BPT, expectedP20_B0_1_L5_BP},
		{"P20_B0_1_L20", 20, 0.1, 20, expectedP20_B0_1_L20_BPT, expectedP20_B0_1_L20_BP},
		{"P20_B0_1_L40", 20, 0.1, 40, expectedP20_B0_1_L40_BPT, expectedP20_B0_1_L40_BP},
		{"P20_B0_1_L97", 20, 0.1, 97, expectedP20_B0_1_L97_BPT, expectedP20_B0_1_L97_BP},
		{"P3_B0_1_L10", 3, 0.1, 10, expectedP3_B0_1_L10_BPT, expectedP3_B0_1_L10_BP},
		{"P5_B0_1_L10", 5, 0.1, 10, expectedP5_B0_1_L10_BPT, expectedP5_B0_1_L10_BP},
		{"P10_B0_1_L10", 10, 0.1, 10, expectedP10_B0_1_L10_BPT, expectedP10_B0_1_L10_BP},
		{"P14_B0_1_L10", 14, 0.1, 10, expectedP14_B0_1_L10_BPT, expectedP14_B0_1_L10_BP},
		{"P30_B0_1_L10", 30, 0.1, 10, expectedP30_B0_1_L10_BPT, expectedP30_B0_1_L10_BP},
		{"P48_B0_1_L10", 48, 0.1, 10, expectedP48_B0_1_L10_BPT, expectedP48_B0_1_L10_BP},
		{"P252_B0_1_L10", 252, 0.1, 10, expectedP252_B0_1_L10_BPT, expectedP252_B0_1_L10_BP},
		{"P20_B0_01_L10", 20, 0.01, 10, expectedP20_B0_01_L10_BPT, expectedP20_B0_01_L10_BP},
		{"P20_B0_25_L10", 20, 0.25, 10, expectedP20_B0_25_L10_BPT, expectedP20_B0_25_L10_BP},
		{"P20_B0_5_L10", 20, 0.5, 10, expectedP20_B0_5_L10_BPT, expectedP20_B0_5_L10_BP},
		{"P20_B1_L10", 20, 1.0, 10, expectedP20_B1_L10_BPT, expectedP20_B1_L10_BP},
		{"P10_B0_25_L5", 10, 0.25, 5, expectedP10_B0_25_L5_BPT, expectedP10_B0_25_L5_BP},
		{"P48_B0_25_L24", 48, 0.25, 24, expectedP48_B0_25_L24_BPT, expectedP48_B0_25_L24_BP},
	}
}

func TestTruncatedBandpassFilterAllTwentyReferenceCases(t *testing.T) {
	t.Parallel()

	cases := referenceCases()
	if len(cases) != 20 {
		t.Fatalf("expected 20 reference cases, got %d", len(cases))
	}

	for _, testCase := range cases {
		t.Run(testCase.name, func(t *testing.T) {
			t.Parallel()
			indicator, err := NewTruncatedBandpassFilter(&Params{
				Period:    testCase.period,
				Bandwidth: testCase.bandwidth,
				Length:    testCase.length,
			})
			if err != nil {
				t.Fatalf("NewTruncatedBandpassFilter failed: %v", err)
			}
			for barIndex, sample := range testInput {
				computed := indicator.Update(sample)
				assertCloseOrNaN(t, computed.TruncatedBandpass, testCase.expectedBPT[barIndex], "bpt")
				assertCloseOrNaN(t, computed.Bandpass, testCase.expectedBP[barIndex], "bp")
			}
			if !indicator.IsPrimed() {
				t.Fatalf("indicator should be primed after %d bars", len(testInput))
			}
		})
	}
}

func TestTruncatedBandpassFilterWarmupsImpulseResetAndValidation(t *testing.T) {
	t.Parallel()

	for _, length := range []int{1, 2, 10, 97} {
		indicator, err := NewTruncatedBandpassFilter(&Params{
			Period:    20,
			Bandwidth: 0.1,
			Length:    length,
		})
		if err != nil {
			t.Fatalf("unexpected error: %v", err)
		}
		expectedWarmup := max(3, length+1)
		if indicator.WarmupBars() != expectedWarmup {
			t.Fatalf("WarmupBars() = %d, want %d", indicator.WarmupBars(), expectedWarmup)
		}
		for barIndex := range 101 {
			computed := indicator.Update(testInput[barIndex])
			if math.IsNaN(computed.Bandpass) != (barIndex < 3) {
				t.Fatalf("length %d bar %d: unexpected bandpass NaN state", length, barIndex)
			}
			if math.IsNaN(computed.TruncatedBandpass) != (barIndex < length+1) {
				t.Fatalf("length %d bar %d: unexpected truncated NaN state", length, barIndex)
			}
			if indicator.IsBandpassPrimed() != (barIndex >= 3) {
				t.Fatalf("length %d bar %d: IsBandpassPrimed mismatch", length, barIndex)
			}
			if indicator.IsTruncatedPrimed() != (barIndex >= length+1) {
				t.Fatalf("length %d bar %d: IsTruncatedPrimed mismatch", length, barIndex)
			}
			if indicator.IsPrimed() != (barIndex >= expectedWarmup) {
				t.Fatalf("length %d bar %d: IsPrimed mismatch", length, barIndex)
			}
		}
	}

	impulseIndicator, err := NewTruncatedBandpassFilterDefault()
	if err != nil {
		t.Fatalf("unexpected error: %v", err)
	}
	const spikeBar = 30
	var impulseResults [100]TruncatedBandpassFilterResult
	for barIndex := range 100 {
		sample := 0.0
		if barIndex == spikeBar {
			sample = 1.0
		}
		impulseResults[barIndex] = impulseIndicator.Update(sample)
	}
	if impulseResults[spikeBar+11].TruncatedBandpass == 0.0 {
		t.Fatalf("expected nonzero truncated response at last finite-support lag")
	}
	for barIndex := spikeBar + 12; barIndex < 100; barIndex++ {
		if impulseResults[barIndex].TruncatedBandpass != 0.0 {
			t.Fatalf("bar %d truncated response should be exact 0, got %g", barIndex, impulseResults[barIndex].TruncatedBandpass)
		}
	}

	subject, err := NewTruncatedBandpassFilterDefault()
	if err != nil {
		t.Fatalf("unexpected error: %v", err)
	}
	for barIndex := range 25 {
		subject.Update(testInput[barIndex])
	}
	snapshot := subject.State()
	nanOut := subject.Update(math.NaN())
	if !math.IsNaN(nanOut.TruncatedBandpass) || !math.IsNaN(nanOut.Bandpass) || subject.State() != snapshot {
		t.Fatalf("NaN mutated state or returned finite output")
	}
	if _, err := subject.TryUpdate(math.Inf(1)); err == nil || subject.State() != snapshot {
		t.Fatalf("+Inf should error without mutating state")
	}
	if _, err := subject.TryUpdate(math.Inf(-1)); err == nil || subject.State() != snapshot {
		t.Fatalf("-Inf should error without mutating state")
	}

	extreme, err := NewTruncatedBandpassFilter(&Params{Period: 20, Bandwidth: 0.1, Length: 1})
	if err != nil {
		t.Fatalf("unexpected error: %v", err)
	}
	extreme.Update(0.0)
	extreme.Update(-1e308)
	extreme.Update(0.0)
	extremeSnapshot := extreme.State()
	if _, err := extreme.TryUpdate(1e308); err == nil || extreme.State() != extremeSnapshot {
		t.Fatalf("overflow should error without mutating state")
	}

	subject.Reset()
	if subject.IsPrimed() || subject.SamplesSeen() != 0 || !math.IsNaN(subject.TruncatedBandpass()) || !math.IsNaN(subject.Bandpass()) {
		t.Fatalf("Reset did not clear priming state")
	}
}

func TestTruncatedBandpassFilterMnemonicsMetadataAndEntities(t *testing.T) {
	t.Parallel()

	mnemonicTests := []struct {
		name     string
		params   Params
		expected string
	}{
		{"defaults", *DefaultParams(), "tbpf(20, 0.1, 10)"},
		{"bar only", Params{Period: 14, Bandwidth: 0.25, Length: 7, BarComponent: entities.BarMedianPrice}, "tbpf(14, 0.25, 7, hl/2)"},
		{"quote only", Params{Period: 14, Bandwidth: 0.25, Length: 7, QuoteComponent: entities.QuoteBidPrice}, "tbpf(14, 0.25, 7, b)"},
		{"trade only", Params{Period: 14, Bandwidth: 0.25, Length: 7, TradeComponent: entities.TradeVolume}, "tbpf(14, 0.25, 7, v)"},
		{"bar+quote", Params{Period: 14, Bandwidth: 0.25, Length: 7, BarComponent: entities.BarTypicalPrice, QuoteComponent: entities.QuoteAskPrice}, "tbpf(14, 0.25, 7, hlc/3, a)"},
		{"all three", Params{Period: 14, Bandwidth: 0.25, Length: 7, BarComponent: entities.BarTypicalPrice, QuoteComponent: entities.QuoteAskPrice, TradeComponent: entities.TradeVolume}, "tbpf(14, 0.25, 7, hlc/3, a, v)"},
	}
	for _, testCase := range mnemonicTests {
		t.Run(testCase.name, func(t *testing.T) {
			t.Parallel()
			if got := testCase.params.Mnemonic(); got != testCase.expected {
				t.Fatalf("Mnemonic() = %q, want %q", got, testCase.expected)
			}
		})
	}

	indicator, err := NewTruncatedBandpassFilterDefault()
	if err != nil {
		t.Fatalf("NewTruncatedBandpassFilterDefault failed: %v", err)
	}
	meta := indicator.Metadata()
	if meta.Identifier != core.TruncatedBandpassFilter {
		t.Fatalf("Identifier = %v, want %v", meta.Identifier, core.TruncatedBandpassFilter)
	}
	if meta.Mnemonic != "tbpf(20, 0.1, 10)" {
		t.Fatalf("Mnemonic = %q, want %q", meta.Mnemonic, "tbpf(20, 0.1, 10)")
	}
	if meta.Description != "Truncated bandpass filter tbpf(20, 0.1, 10)" {
		t.Fatalf("Description = %q, want %q", meta.Description, "Truncated bandpass filter tbpf(20, 0.1, 10)")
	}
	if len(meta.Outputs) != 2 {
		t.Fatalf("len(Outputs) = %d, want 2", len(meta.Outputs))
	}
	expectedMnemonics := []string{
		"tbpf(20, 0.1, 10)",
		"tbpf-bp(20, 0.1, 10)",
	}
	for index, wantMnemonic := range expectedMnemonics {
		if meta.Outputs[index].Shape != shape.Scalar {
			t.Fatalf("output %d shape = %v, want Scalar", index, meta.Outputs[index].Shape)
		}
		if meta.Outputs[index].Mnemonic != wantMnemonic {
			t.Fatalf("output %d mnemonic = %q, want %q", index, meta.Outputs[index].Mnemonic, wantMnemonic)
		}
	}

	entityIndicator, err := NewTruncatedBandpassFilterDefault()
	if err != nil {
		t.Fatalf("unexpected error: %v", err)
	}
	timestamp := time.Date(2020, 7, 1, 0, 0, 0, 0, time.UTC)
	for barIndex := range 20 {
		outputs := entityIndicator.UpdateBar(&entities.Bar{
			Time:   timestamp,
			Open:   testOpen[barIndex],
			High:   testHigh[barIndex],
			Low:    testLow[barIndex],
			Close:  testInput[barIndex],
			Volume: 1000,
		})
		if barIndex == 19 {
			scalarBPT, ok := outputs[0].(entities.Scalar)
			if !ok {
				t.Fatalf("expected Scalar output")
			}
			assertCloseOrNaN(t, scalarBPT.Value, expectedP20_B0_1_L10_BPT[19], "UpdateBar[19] bpt")
			assertCloseOrNaN(t, outputs[1].(entities.Scalar).Value, expectedP20_B0_1_L10_BP[19], "UpdateBar[19] bp")
		}
	}
	scalarOut := entityIndicator.UpdateScalar(&entities.Scalar{Time: timestamp, Value: testInput[20]})
	assertCloseOrNaN(t, scalarOut[0].(entities.Scalar).Value, expectedP20_B0_1_L10_BPT[20], "UpdateScalar[20] bpt")
	quoteOut := entityIndicator.UpdateQuote(&entities.Quote{Time: timestamp, Bid: testInput[21] - 0.5, Ask: testInput[21] + 0.5, BidSize: 1, AskSize: 1})
	assertCloseOrNaN(t, quoteOut[0].(entities.Scalar).Value, expectedP20_B0_1_L10_BPT[21], "UpdateQuote[21] bpt")
	tradeOut := entityIndicator.UpdateTrade(&entities.Trade{Time: timestamp, Price: testInput[22], Volume: 10})
	assertCloseOrNaN(t, tradeOut[0].(entities.Scalar).Value, expectedP20_B0_1_L10_BPT[22], "UpdateTrade[22] bpt")

	for _, bad := range []Params{
		{Period: 2, Bandwidth: 0.1, Length: 10},
		{Period: 20, Bandwidth: 0.1, Length: 0},
		{Period: 20, Bandwidth: 0.1, Length: 98},
		{Period: 20, Bandwidth: 0.0, Length: 10},
		{Period: 20, Bandwidth: 5.0, Length: 10},
		{Period: 20, Bandwidth: math.NaN(), Length: 10},
		{Period: 20, Bandwidth: 1e-100, Length: 10},
		{Period: 20, Bandwidth: 0.1, Length: 10, BarComponent: entities.BarComponent(99)},
	} {
		copied := bad
		if _, err := NewTruncatedBandpassFilter(&copied); err == nil {
			t.Errorf("expected error for invalid params %+v", bad)
		}
	}
}
