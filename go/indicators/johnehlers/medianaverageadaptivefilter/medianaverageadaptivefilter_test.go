//nolint:testpackage
package medianaverageadaptivefilter

import (
	"fmt"
	"math"
	"testing"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
	"zpano/indicators/core/outputs/shape"
)

const (
	fixtureTolerance = 3e-12
	exactTolerance   = 1e-13
)

type referenceCase struct {
	name     string
	params   Params
	expected []float64
}

func chronologicalOracle(prices []float64, threshold float64) []float64 {
	smooth := make([]float64, len(prices))
	trialHistory := make([]float64, len(prices))
	filterHistory := make([]float64, len(prices))
	outputs := make([]float64, len(prices))
	var window [searchLength]float64

	for barIndex := 0; barIndex < len(prices); barIndex++ {
		if barIndex >= 3 {
			smooth[barIndex] = (prices[barIndex] + 2.0*prices[barIndex-1] + 2.0*prices[barIndex-2] + prices[barIndex-3]) / 6.0
		}
		if barIndex < 38 {
			outputs[barIndex] = math.NaN()
			continue
		}
		previousTrial := trialHistory[barIndex-1]
		length := 39
		difference := 0.2
		trial := previousTrial
		for difference > threshold {
			copy(window[:length], smooth[barIndex-length+1:barIndex+1])
			sortAscending(window[:length])
			middle := window[(length-1)/2]
			trial = (2.0/float64(length+1))*smooth[barIndex] + (1.0-2.0/float64(length+1))*previousTrial
			if middle != 0.0 {
				difference = math.Abs(middle-trial) / middle
			}
			length -= 2
			if length <= 0 {
				break
			}
		}
		selected := length
		if selected < 3 {
			selected = 3
		}
		filterHistory[barIndex] = (2.0/float64(selected+1))*smooth[barIndex] + (1.0-2.0/float64(selected+1))*filterHistory[barIndex-1]
		trialHistory[barIndex] = trial
		outputs[barIndex] = filterHistory[barIndex]
	}
	return outputs
}

func allReferenceCases() []referenceCase {
	return []referenceCase{
		{"T0", Params{Threshold: 0.0}, expectedT0},
		{"T0_0001", Params{Threshold: 0.0001}, expectedT0_0001},
		{"T0_0005", Params{Threshold: 0.0005}, expectedT0_0005},
		{"T0_001", Params{Threshold: 0.001}, expectedT0_001},
		{"T0_002", Params{Threshold: 0.002}, expectedT0_002},
		{"T0_003", Params{Threshold: 0.003}, expectedT0_003},
		{"T0_005", Params{Threshold: 0.005}, expectedT0_005},
		{"T0_01", Params{Threshold: 0.01}, expectedT0_01},
		{"T0_02", Params{Threshold: 0.02}, expectedT0_02},
		{"T0_05", Params{Threshold: 0.05}, expectedT0_05},
		{"T0_1", Params{Threshold: 0.1}, expectedT0_1},
		{"T0_199", Params{Threshold: 0.199}, expectedT0_199},
		{"T0_2", Params{Threshold: 0.2}, expectedT0_2},
		{"T0_25", Params{Threshold: 0.25}, expectedT0_25},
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

func TestMedianAverageAdaptiveFilterReferenceFixtures(t *testing.T) {
	t.Parallel()

	if len(testInput) != 252 {
		t.Fatalf("len(testInput) = %d, want 252", len(testInput))
	}

	for _, rc := range allReferenceCases() {
		caseCopy := rc
		t.Run(caseCopy.name, func(t *testing.T) {
			t.Parallel()

			if len(caseCopy.expected) != 252 {
				t.Fatalf("len(expected) = %d, want 252", len(caseCopy.expected))
			}

			indicator, err := NewMedianAverageAdaptiveFilter(&caseCopy.params)
			if err != nil {
				t.Fatalf("NewMedianAverageAdaptiveFilter(%+v) failed: %v", caseCopy.params, err)
			}
			if indicator.WarmupBars() != 38 {
				t.Fatalf("WarmupBars() = %d, want 38", indicator.WarmupBars())
			}
			if indicator.IsPrimed() {
				t.Fatal("indicator should not be primed before receiving samples")
			}
			if !math.IsNaN(indicator.Value()) {
				t.Fatalf("initial Value() = %v, want NaN", indicator.Value())
			}

			exactExpected := chronologicalOracle(testInput, caseCopy.params.Threshold)
			for barIndex, price := range testInput {
				actual := indicator.Update(price)
				if barIndex < 38 {
					if indicator.IsPrimed() {
						t.Fatalf("bar %d: IsPrimed() = true, want false", barIndex)
					}
					if !math.IsNaN(actual) {
						t.Fatalf("bar %d: warmup output = %.17g, want NaN", barIndex, actual)
					}
					if indicator.State().CandidateEMA != 0.0 || indicator.State().Filtered != 0.0 {
						t.Fatalf("bar %d: warmup recursive state mutated: %+v", barIndex, indicator.State())
					}
				} else if !indicator.IsPrimed() {
					t.Fatalf("bar %d: IsPrimed() = false, want true", barIndex)
				}
				assertCloseOrNaN(
					t,
					actual,
					caseCopy.expected[barIndex],
					fixtureTolerance,
					fmt.Sprintf("%s[%d]", caseCopy.name, barIndex),
				)
				assertCloseOrNaN(
					t,
					actual,
					exactExpected[barIndex],
					exactTolerance,
					fmt.Sprintf("%s exact[%d]", caseCopy.name, barIndex),
				)
				assertCloseOrNaN(
					t,
					indicator.Value(),
					caseCopy.expected[barIndex],
					fixtureTolerance,
					fmt.Sprintf("%s value[%d]", caseCopy.name, barIndex),
				)
			}
			if indicator.SamplesSeen() != 252 {
				t.Fatalf("SamplesSeen() = %d, want 252", indicator.SamplesSeen())
			}
		})
	}
}

func TestMedianAverageAdaptiveFilterMnemonicMetadataAndDescriptor(t *testing.T) {
	t.Parallel()

	if got := formatNumber(math.Copysign(0, -1)); got != "0" {
		t.Fatalf("formatNumber(-0) = %q, want %q", got, "0")
	}

	mnemonicCases := []struct {
		name   string
		params Params
		want   string
	}{
		{"default threshold", *DefaultParams(), "maaf(0.002)"},
		{"zero threshold", Params{Threshold: 0.0}, "maaf(0)"},
		{
			"explicit default components",
			Params{
				Threshold:      0.002,
				BarComponent:   entities.DefaultBarComponent,
				QuoteComponent: entities.DefaultQuoteComponent,
				TradeComponent: entities.DefaultTradeComponent,
			},
			"maaf(0.002)",
		},
		{"only bar component set", Params{Threshold: 0.002, BarComponent: entities.BarMedianPrice}, "maaf(0.002, hl/2)"},
		{"only quote component set", Params{Threshold: 0.002, QuoteComponent: entities.QuoteBidPrice}, "maaf(0.002, b)"},
		{"only trade component set", Params{Threshold: 0.002, TradeComponent: entities.TradeVolume}, "maaf(0.002, v)"},
		{"bar and quote components", Params{Threshold: 0.01, BarComponent: entities.BarOpenPrice, QuoteComponent: entities.QuoteBidPrice}, "maaf(0.01, o, b)"},
		{"bar and trade components", Params{Threshold: 0.01, BarComponent: entities.BarHighPrice, TradeComponent: entities.TradeVolume}, "maaf(0.01, h, v)"},
		{"quote and trade components", Params{Threshold: 0.01, QuoteComponent: entities.QuoteAskPrice, TradeComponent: entities.TradeVolume}, "maaf(0.01, a, v)"},
		{
			"all three components",
			Params{
				Threshold:      0.01,
				BarComponent:   entities.BarAveragePrice,
				QuoteComponent: entities.QuoteAskPrice,
				TradeComponent: entities.TradeVolume,
			},
			"maaf(0.01, ohlc/4, a, v)",
		},
	}

	for _, tc := range mnemonicCases {
		caseCopy := tc
		t.Run(caseCopy.name, func(t *testing.T) {
			t.Parallel()

			if got := caseCopy.params.Mnemonic(); got != caseCopy.want {
				t.Fatalf("Mnemonic() = %q, want %q", got, caseCopy.want)
			}
			indicator, err := NewMedianAverageAdaptiveFilter(&caseCopy.params)
			if err != nil {
				t.Fatalf("NewMedianAverageAdaptiveFilter failed: %v", err)
			}
			if indicator.Metadata().Mnemonic != caseCopy.want {
				t.Fatalf("Metadata().Mnemonic = %q, want %q", indicator.Metadata().Mnemonic, caseCopy.want)
			}
		})
	}

	defaultInd, err := NewMedianAverageAdaptiveFilterDefault()
	if err != nil {
		t.Fatalf("NewMedianAverageAdaptiveFilterDefault failed: %v", err)
	}
	meta := defaultInd.Metadata()
	if meta.Identifier != core.MedianAverageAdaptiveFilter {
		t.Fatalf("meta.Identifier = %v, want %v", meta.Identifier, core.MedianAverageAdaptiveFilter)
	}
	if meta.Mnemonic != "maaf(0.002)" {
		t.Fatalf("meta.Mnemonic = %q, want %q", meta.Mnemonic, "maaf(0.002)")
	}
	if meta.Description != "Median-average adaptive filter maaf(0.002)" {
		t.Fatalf("meta.Description = %q, want %q", meta.Description, "Median-average adaptive filter maaf(0.002)")
	}
	if len(meta.Outputs) != 1 {
		t.Fatalf("len(meta.Outputs) = %d, want 1", len(meta.Outputs))
	}
	if meta.Outputs[0].Shape != shape.Scalar {
		t.Fatalf("meta.Outputs[0].Shape = %v, want %v", meta.Outputs[0].Shape, shape.Scalar)
	}
	if meta.Outputs[0].Mnemonic != "maaf(0.002)" {
		t.Fatalf("meta.Outputs[0].Mnemonic = %q, want %q", meta.Outputs[0].Mnemonic, "maaf(0.002)")
	}

	descriptor, found := core.DescriptorOf(core.MedianAverageAdaptiveFilter)
	if !found {
		t.Fatal("DescriptorOf(core.MedianAverageAdaptiveFilter) not found")
	}
	if descriptor.Family != "John Ehlers" {
		t.Fatalf("Family = %q, want %q", descriptor.Family, "John Ehlers")
	}
	if descriptor.Adaptivity != core.Adaptive {
		t.Fatalf("Adaptivity = %v, want %v", descriptor.Adaptivity, core.Adaptive)
	}
	if descriptor.InputRequirement != core.ScalarInput {
		t.Fatalf("InputRequirement = %v, want %v", descriptor.InputRequirement, core.ScalarInput)
	}
	if descriptor.VolumeUsage != core.NoVolume {
		t.Fatalf("VolumeUsage = %v, want %v", descriptor.VolumeUsage, core.NoVolume)
	}
}

func TestMedianAverageAdaptiveFilterEntityRouting(t *testing.T) {
	t.Parallel()

	baseTime := time.Date(2026, 5, 1, 0, 0, 0, 0, time.UTC)
	barClose, _ := NewMedianAverageAdaptiveFilterDefault()
	barMedian, err := NewMedianAverageAdaptiveFilter(&Params{Threshold: 0.002, BarComponent: entities.BarMedianPrice})
	if err != nil {
		t.Fatalf("NewMedianAverageAdaptiveFilter bar median failed: %v", err)
	}
	barMedianRef, _ := NewMedianAverageAdaptiveFilterDefault()
	scalarDirect, _ := NewMedianAverageAdaptiveFilterDefault()
	quoteMid, _ := NewMedianAverageAdaptiveFilterDefault()
	tradePrice, _ := NewMedianAverageAdaptiveFilterDefault()

	for barIndex := 0; barIndex < len(testInput); barIndex++ {
		stamp := baseTime.AddDate(0, 0, barIndex)
		closePrice := testInput[barIndex]
		highPrice := testHigh[barIndex]
		lowPrice := testLow[barIndex]
		openPrice := testOpen[barIndex]

		bar := entities.Bar{
			Time:   stamp,
			Open:   openPrice,
			High:   highPrice,
			Low:    lowPrice,
			Close:  closePrice,
			Volume: 1000.0,
		}
		scalar := entities.Scalar{Time: stamp, Value: closePrice}
		quote := entities.Quote{
			Time:    stamp,
			Bid:     closePrice,
			Ask:     closePrice,
			BidSize: 10.0,
			AskSize: 10.0,
		}
		trade := entities.Trade{Time: stamp, Price: closePrice, Volume: 50.0}

		barOut := barClose.UpdateBar(&bar)[0].(entities.Scalar)
		scalarOut := scalarDirect.UpdateScalar(&scalar)[0].(entities.Scalar)
		quoteOut := quoteMid.UpdateQuote(&quote)[0].(entities.Scalar)
		tradeOut := tradePrice.UpdateTrade(&trade)[0].(entities.Scalar)

		assertCloseOrNaN(t, barOut.Value, expectedT0_002[barIndex], fixtureTolerance, "bar close")
		assertCloseOrNaN(t, barOut.Value, scalarOut.Value, exactTolerance, "bar vs scalar")
		assertCloseOrNaN(t, quoteOut.Value, scalarOut.Value, exactTolerance, "quote vs scalar")
		assertCloseOrNaN(t, tradeOut.Value, scalarOut.Value, exactTolerance, "trade vs scalar")

		barMedOut := barMedian.UpdateBar(&bar)[0].(entities.Scalar)
		expectedMed := barMedianRef.Update(0.5 * (highPrice + lowPrice))
		assertCloseOrNaN(t, barMedOut.Value, expectedMed, exactTolerance, "bar median")
	}
}

func TestMedianAverageAdaptiveFilterPropertiesAndEdgeCases(t *testing.T) {
	t.Parallel()

	badThresholds := []float64{-0.0001, -1.0, math.NaN(), math.Inf(1), math.Inf(-1)}
	for _, badThreshold := range badThresholds {
		if _, err := NewMedianAverageAdaptiveFilter(&Params{Threshold: badThreshold}); err == nil {
			t.Fatalf("expected error for invalid threshold %v", badThreshold)
		}
	}
	if _, err := NewMedianAverageAdaptiveFilter(&Params{Threshold: 0.002, BarComponent: entities.BarComponent(999)}); err == nil {
		t.Fatal("expected error for invalid BarComponent")
	}
	if nilInd, err := NewMedianAverageAdaptiveFilter(nil); err != nil || nilInd.Threshold() != 0.002 {
		t.Fatalf("NewMedianAverageAdaptiveFilter(nil) = (%v, %v), want threshold 0.002", nilInd, err)
	}

	// Zero-median guard and sentinel skip
	zeroStream, _ := NewMedianAverageAdaptiveFilter(&Params{Threshold: 0.0})
	for step := 0; step < 45; step++ {
		computed := zeroStream.Update(0.0)
		if zeroStream.IsPrimed() {
			if computed != 0.0 || zeroStream.State().TrialCount != 20 || zeroStream.State().SelectedLength != 3 {
				t.Fatalf("unexpected zero-stream state: out=%v state=%+v", computed, zeroStream.State())
			}
		}
	}

	sentinelStream, _ := NewMedianAverageAdaptiveFilter(&Params{Threshold: 0.2})
	for _, closePrice := range testInput[:50] {
		sentinelStream.Update(closePrice)
	}
	if sentinelStream.State().HasEvaluatedLength || sentinelStream.State().TrialCount != 0 || sentinelStream.State().SelectedLength != 39 {
		t.Fatalf("sentinel threshold should skip trials: %+v", sentinelStream.State())
	}

	subject, _ := NewMedianAverageAdaptiveFilter(&Params{Threshold: 0.005})
	for barIndex, closePrice := range testInput {
		if barIndex == 0 || barIndex == 3 || barIndex == 38 || barIndex == 80 {
			beforeState := subject.State()
			nanOut := subject.Update(math.NaN())
			if !math.IsNaN(nanOut) {
				t.Fatalf("expected NaN on NaN input, got %v", nanOut)
			}
			if subject.State() != beforeState {
				t.Fatalf("state mutated on NaN input: %+v vs %+v", subject.State(), beforeState)
			}
		}

		snapshot := subject.State()
		if _, err := subject.TryUpdate(math.Inf(1)); err == nil {
			t.Fatal("expected error on +Inf input")
		}
		if _, err := subject.TryUpdate(math.Inf(-1)); err == nil {
			t.Fatal("expected error on -Inf input")
		}
		if subject.State() != snapshot {
			t.Fatal("state mutated on Inf input")
		}

		assertCloseOrNaN(
			t,
			subject.Update(closePrice),
			expectedT0_005[barIndex],
			fixtureTolerance,
			fmt.Sprintf("nan skip[%d]", barIndex),
		)
	}

	overflowing, _ := NewMedianAverageAdaptiveFilterDefault()
	for step := 0; step < 3; step++ {
		overflowing.Update(1e308)
	}
	overflowSnapshot := overflowing.State()
	if _, err := overflowing.TryUpdate(1e308); err == nil {
		t.Fatal("expected error on smoother overflow")
	}
	if overflowing.State() != overflowSnapshot {
		t.Fatal("state mutated on smoother overflow")
	}

	subject.Reset()
	fresh, _ := NewMedianAverageAdaptiveFilter(&Params{Threshold: 0.005})
	if subject.State() != fresh.State() || subject.IsPrimed() || !math.IsNaN(subject.Value()) {
		t.Fatal("Reset did not restore initial state")
	}
	for barIndex, closePrice := range testInput {
		assertCloseOrNaN(
			t,
			subject.Update(closePrice),
			expectedT0_005[barIndex],
			fixtureTolerance,
			fmt.Sprintf("reset[%d]", barIndex),
		)
	}
}
