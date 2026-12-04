//nolint:testpackage
package recursivemedianfilter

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
	fixtureTolerance = 5e-12
	exactTolerance   = 1e-13
)

type referenceCase struct {
	name     string
	params   Params
	expected []float64
}

func articleReference(prices []float64, lowpassPeriod float64) []float64 {
	angle := 2.0 * math.Pi / lowpassPeriod
	cosine := math.Cos(angle)
	alpha := (cosine + math.Sin(angle) - 1.0) / cosine
	outputs := make([]float64, len(prices))
	for step := 0; step < len(prices) && step < 4; step++ {
		outputs[step] = math.NaN()
	}
	recursiveMedian := 0.0
	for step := 4; step < len(prices); step++ {
		var window [5]float64
		copy(window[:], prices[step-4:step+1])
		sort5(&window)
		recursiveMedian = alpha*window[2] + (1.0-alpha)*recursiveMedian
		outputs[step] = recursiveMedian
	}
	return outputs
}

func allReferenceCases() []referenceCase {
	return []referenceCase{
		{"LP4_5", Params{LowpassPeriod: 4.5}, expectedLP4_5},
		{"LP5", Params{LowpassPeriod: 5.0}, expectedLP5},
		{"LP6", Params{LowpassPeriod: 6.0}, expectedLP6},
		{"LP8", Params{LowpassPeriod: 8.0}, expectedLP8},
		{"LP12", Params{LowpassPeriod: 12.0}, expectedLP12},
		{"LP16", Params{LowpassPeriod: 16.0}, expectedLP16},
		{"LP24", Params{LowpassPeriod: 24.0}, expectedLP24},
		{"LP30", Params{LowpassPeriod: 30.0}, expectedLP30},
		{"LP40", Params{LowpassPeriod: 40.0}, expectedLP40},
		{"LP100", Params{LowpassPeriod: 100.0}, expectedLP100},
		{"LP252", Params{LowpassPeriod: 252.0}, expectedLP252},
		{"LP500", Params{LowpassPeriod: 500.0}, expectedLP500},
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
	if math.IsNaN(actual) || math.Abs(actual-expected) > tolerance {
		t.Fatalf("%s: expected %.17g, got %.17g (diff %.3e)", label, expected, actual, math.Abs(actual-expected))
	}
}

func TestRecursiveMedianFilterReferenceFixtures(t *testing.T) {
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

			indicator, err := NewRecursiveMedianFilter(&caseCopy.params)
			if err != nil {
				t.Fatalf("NewRecursiveMedianFilter(%+v) failed: %v", caseCopy.params, err)
			}
			if indicator.WarmupBars() != 4 {
				t.Fatalf("WarmupBars() = %d, want 4", indicator.WarmupBars())
			}
			if indicator.IsPrimed() {
				t.Fatal("indicator should not be primed before receiving samples")
			}
			if !math.IsNaN(indicator.Value()) {
				t.Fatalf("initial Value() = %v, want NaN", indicator.Value())
			}

			exactExpected := articleReference(testInput, caseCopy.params.LowpassPeriod)
			for barIndex, price := range testInput {
				actual := indicator.Update(price)
				if barIndex < 4 {
					if indicator.IsPrimed() {
						t.Fatalf("bar %d: IsPrimed() = true, want false", barIndex)
					}
					if !math.IsNaN(actual) {
						t.Fatalf("bar %d: warmup output = %.17g, want NaN", barIndex, actual)
					}
					if indicator.State().RecursiveMedian != 0.0 {
						t.Fatalf("bar %d: warmup RecursiveMedian = %.17g, want 0.0", barIndex, indicator.State().RecursiveMedian)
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

func TestRecursiveMedianFilterMnemonicMetadataAndDescriptor(t *testing.T) {
	t.Parallel()

	if got := formatNumber(math.Copysign(0, -1)); got != "0" {
		t.Fatalf("formatNumber(-0) = %q, want %q", got, "0")
	}

	mnemonicCases := []struct {
		name   string
		params Params
		want   string
	}{
		{"all components zero", Params{LowpassPeriod: 12.0}, "rmf(12)"},
		{"fractional period", Params{LowpassPeriod: 4.5}, "rmf(4.5)"},
		{
			"explicit default components",
			Params{
				LowpassPeriod:  12.0,
				BarComponent:   entities.DefaultBarComponent,
				QuoteComponent: entities.DefaultQuoteComponent,
				TradeComponent: entities.DefaultTradeComponent,
			},
			"rmf(12)",
		},
		{"only bar component set", Params{LowpassPeriod: 16.0, BarComponent: entities.BarMedianPrice}, "rmf(16, hl/2)"},
		{"only quote component set", Params{LowpassPeriod: 16.0, QuoteComponent: entities.QuoteBidPrice}, "rmf(16, b)"},
		{"only trade component set", Params{LowpassPeriod: 16.0, TradeComponent: entities.TradeVolume}, "rmf(16, v)"},
		{
			"bar and quote components set",
			Params{LowpassPeriod: 16.0, BarComponent: entities.BarOpenPrice, QuoteComponent: entities.QuoteBidPrice},
			"rmf(16, o, b)",
		},
		{
			"bar and trade components set",
			Params{LowpassPeriod: 16.0, BarComponent: entities.BarHighPrice, TradeComponent: entities.TradeVolume},
			"rmf(16, h, v)",
		},
		{
			"quote and trade components set",
			Params{LowpassPeriod: 16.0, QuoteComponent: entities.QuoteAskPrice, TradeComponent: entities.TradeVolume},
			"rmf(16, a, v)",
		},
		{
			"all three components set",
			Params{
				LowpassPeriod:  16.0,
				BarComponent:   entities.BarAveragePrice,
				QuoteComponent: entities.QuoteAskPrice,
				TradeComponent: entities.TradeVolume,
			},
			"rmf(16, ohlc/4, a, v)",
		},
	}

	for _, tc := range mnemonicCases {
		if got := tc.params.Mnemonic(); got != tc.want {
			t.Fatalf("%s: Mnemonic() = %q, want %q", tc.name, got, tc.want)
		}
	}

	indicator, err := NewRecursiveMedianFilterDefault()
	if err != nil {
		t.Fatalf("NewRecursiveMedianFilterDefault() failed: %v", err)
	}
	meta := indicator.Metadata()
	if meta.Identifier != core.RecursiveMedianFilter {
		t.Fatalf("meta.Identifier = %v, want %v", meta.Identifier, core.RecursiveMedianFilter)
	}
	if meta.Mnemonic != "rmf(12)" {
		t.Fatalf("meta.Mnemonic = %q, want %q", meta.Mnemonic, "rmf(12)")
	}
	if meta.Description != "Recursive median filter rmf(12)" {
		t.Fatalf("meta.Description = %q, want %q", meta.Description, "Recursive median filter rmf(12)")
	}
	if len(meta.Outputs) != 1 {
		t.Fatalf("len(meta.Outputs) = %d, want 1", len(meta.Outputs))
	}
	if meta.Outputs[0].Kind != int(Value) {
		t.Fatalf("meta.Outputs[0].Kind = %d, want %d", meta.Outputs[0].Kind, int(Value))
	}
	if meta.Outputs[0].Shape != shape.Scalar {
		t.Fatalf("meta.Outputs[0].Shape = %v, want %v", meta.Outputs[0].Shape, shape.Scalar)
	}
	if meta.Outputs[0].Mnemonic != "rmf(12)" {
		t.Fatalf("meta.Outputs[0].Mnemonic = %q, want %q", meta.Outputs[0].Mnemonic, "rmf(12)")
	}

	descriptor, found := core.DescriptorOf(core.RecursiveMedianFilter)
	if !found {
		t.Fatal("DescriptorOf(core.RecursiveMedianFilter) not found")
	}
	if descriptor.Family != "John Ehlers" {
		t.Fatalf("Family = %q, want %q", descriptor.Family, "John Ehlers")
	}
	if descriptor.Adaptivity != core.Static {
		t.Fatalf("Adaptivity = %v, want %v", descriptor.Adaptivity, core.Static)
	}
	if descriptor.InputRequirement != core.ScalarInput {
		t.Fatalf("InputRequirement = %v, want %v", descriptor.InputRequirement, core.ScalarInput)
	}
	if descriptor.VolumeUsage != core.NoVolume {
		t.Fatalf("VolumeUsage = %v, want %v", descriptor.VolumeUsage, core.NoVolume)
	}
}

func TestRecursiveMedianFilterEntityRouting(t *testing.T) {
	t.Parallel()

	baseTime := time.Date(2026, 5, 1, 0, 0, 0, 0, time.UTC)
	barClose, _ := NewRecursiveMedianFilterDefault()
	barMedian, err := NewRecursiveMedianFilter(&Params{LowpassPeriod: 12.0, BarComponent: entities.BarMedianPrice})
	if err != nil {
		t.Fatalf("NewRecursiveMedianFilter bar median failed: %v", err)
	}
	barMedianRef, _ := NewRecursiveMedianFilterDefault()
	scalarDirect, _ := NewRecursiveMedianFilterDefault()
	quoteMid, _ := NewRecursiveMedianFilterDefault()
	tradePrice, _ := NewRecursiveMedianFilterDefault()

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

		assertCloseOrNaN(t, barOut.Value, expectedLP12[barIndex], fixtureTolerance, "bar close")
		assertCloseOrNaN(t, barOut.Value, scalarOut.Value, exactTolerance, "bar vs scalar")
		assertCloseOrNaN(t, quoteOut.Value, scalarOut.Value, exactTolerance, "quote vs scalar")
		assertCloseOrNaN(t, tradeOut.Value, scalarOut.Value, exactTolerance, "trade vs scalar")

		barMedOut := barMedian.UpdateBar(&bar)[0].(entities.Scalar)
		expectedMed := barMedianRef.Update(0.5 * (highPrice + lowPrice))
		assertCloseOrNaN(t, barMedOut.Value, expectedMed, exactTolerance, "bar median")
	}
}

func TestRecursiveMedianFilterPropertiesAndEdgeCases(t *testing.T) {
	t.Parallel()

	badPeriods := []float64{-1.0, 0.0, 1.0, 2.0, 3.0, 4.0, math.NaN(), math.Inf(1), math.Inf(-1), 1e300}
	for _, badPeriod := range badPeriods {
		if _, err := NewRecursiveMedianFilter(&Params{LowpassPeriod: badPeriod}); err == nil {
			t.Fatalf("expected error for invalid lowpassPeriod %v", badPeriod)
		}
	}
	if _, err := NewRecursiveMedianFilter(&Params{LowpassPeriod: 12.0, BarComponent: entities.BarComponent(999)}); err == nil {
		t.Fatal("expected error for invalid BarComponent")
	}
	if nilInd, err := NewRecursiveMedianFilter(nil); err != nil || nilInd.LowpassPeriod() != 12.0 {
		t.Fatalf("NewRecursiveMedianFilter(nil) = (%v, %v), want lowpassPeriod 12", nilInd, err)
	}

	subject, _ := NewRecursiveMedianFilter(&Params{LowpassPeriod: 16.0})
	for barIndex, closePrice := range testInput {
		if barIndex == 0 || barIndex == 3 || barIndex == 4 || barIndex == 25 {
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
			expectedLP16[barIndex],
			fixtureTolerance,
			fmt.Sprintf("nan skip[%d]", barIndex),
		)
	}

	subject.Reset()
	fresh, _ := NewRecursiveMedianFilter(&Params{LowpassPeriod: 16.0})
	if subject.State() != fresh.State() || subject.IsPrimed() || !math.IsNaN(subject.Value()) {
		t.Fatal("Reset did not restore initial state")
	}
	for barIndex, closePrice := range testInput {
		assertCloseOrNaN(
			t,
			subject.Update(closePrice),
			expectedLP16[barIndex],
			fixtureTolerance,
			fmt.Sprintf("reset[%d]", barIndex),
		)
	}
}
