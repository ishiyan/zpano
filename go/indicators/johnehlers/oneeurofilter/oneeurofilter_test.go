//nolint:testpackage
package oneeurofilter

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
	fixtureTolerance = 1e-13
	exactTolerance   = 1e-14
)

type referenceCase struct {
	name     string
	params   Params
	expected []float64
}

func chronologicalOracle(prices []float64, periodMin, beta float64) []float64 {
	outputs := make([]float64, len(prices))
	if len(prices) == 0 {
		return outputs
	}

	alphaDx := 2.0 * math.Pi / (4.0*math.Pi + 10.0)
	smoothedDx := 0.0
	outputs[0] = prices[0]

	for barIndex := 1; barIndex < len(prices); barIndex++ {
		diff := prices[barIndex] - prices[barIndex-1]
		smoothedDx = alphaDx*diff + (1.0-alphaDx)*smoothedDx
		cutoff := periodMin + beta*math.Abs(smoothedDx)
		alpha := 2.0 * math.Pi / (4.0*math.Pi + cutoff)
		outputs[barIndex] = alpha*prices[barIndex] + (1.0-alpha)*outputs[barIndex-1]
	}
	return outputs
}

func allReferenceCases() []referenceCase {
	return []referenceCase{
		{"PM2_B0", Params{PeriodMin: 2.0, Beta: 0.0}, expectedPM2_B0},
		{"PM2_B0_2", Params{PeriodMin: 2.0, Beta: 0.2}, expectedPM2_B0_2},
		{"PM2_B2", Params{PeriodMin: 2.0, Beta: 2.0}, expectedPM2_B2},
		{"PM2_Bm0_2", Params{PeriodMin: 2.0, Beta: -0.2}, expectedPM2_Bm0_2},
		{"PM10_B0", Params{PeriodMin: 10.0, Beta: 0.0}, expectedPM10_B0},
		{"PM10_B0_2", Params{PeriodMin: 10.0, Beta: 0.2}, expectedPM10_B0_2},
		{"PM10_B2", Params{PeriodMin: 10.0, Beta: 2.0}, expectedPM10_B2},
		{"PM10_Bm0_2", Params{PeriodMin: 10.0, Beta: -0.2}, expectedPM10_Bm0_2},
		{"PM30_B0", Params{PeriodMin: 30.0, Beta: 0.0}, expectedPM30_B0},
		{"PM30_B0_2", Params{PeriodMin: 30.0, Beta: 0.2}, expectedPM30_B0_2},
		{"PM30_B2", Params{PeriodMin: 30.0, Beta: 2.0}, expectedPM30_B2},
		{"PM30_Bm0_2", Params{PeriodMin: 30.0, Beta: -0.2}, expectedPM30_Bm0_2},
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

func TestOneEuroFilterReferenceFixtures(t *testing.T) {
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

			indicator, err := NewOneEuroFilter(&caseCopy.params)
			if err != nil {
				t.Fatalf("NewOneEuroFilter(%+v) failed: %v", caseCopy.params, err)
			}
			if indicator.WarmupBars() != 0 {
				t.Fatalf("WarmupBars() = %d, want 0", indicator.WarmupBars())
			}
			if indicator.IsPrimed() {
				t.Fatal("indicator should not be primed before receiving samples")
			}
			if !math.IsNaN(indicator.Value()) {
				t.Fatalf("initial Value() = %v, want NaN", indicator.Value())
			}

			exactExpected := chronologicalOracle(testInput, caseCopy.params.PeriodMin, caseCopy.params.Beta)
			for barIndex, price := range testInput {
				actual := indicator.Update(price)
				if !indicator.IsPrimed() {
					t.Fatalf("bar %d: IsPrimed() = false, want true", barIndex)
				}
				if barIndex == 0 && actual != price {
					t.Fatalf("bar 0: output = %.17g, want exact seed %.17g", actual, price)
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
					fmt.Sprintf("%s Value()[%d]", caseCopy.name, barIndex),
				)
			}
			if indicator.SamplesSeen() != 252 {
				t.Fatalf("SamplesSeen() = %d, want 252", indicator.SamplesSeen())
			}
		})
	}
}

func TestOneEuroFilterMnemonicMetadataAndDescriptor(t *testing.T) {
	t.Parallel()

	if got := formatNumber(math.Copysign(0, -1)); got != "0" {
		t.Fatalf("formatNumber(-0) = %q, want %q", got, "0")
	}

	mnemonicCases := []struct {
		name   string
		params Params
		want   string
	}{
		{"default params", *DefaultParams(), "oef(10, 0.2)"},
		{"zero beta", Params{PeriodMin: 2.0, Beta: 0.0}, "oef(2, 0)"},
		{"negative zero beta", Params{PeriodMin: 10.0, Beta: math.Copysign(0, -1)}, "oef(10, 0)"},
		{"negative beta", Params{PeriodMin: 10.0, Beta: -0.2}, "oef(10, -0.2)"},
		{"fractional period", Params{PeriodMin: 2.5, Beta: 0.2}, "oef(2.5, 0.2)"},
		{
			"explicit default components",
			Params{
				PeriodMin:      10.0,
				Beta:           0.2,
				BarComponent:   entities.DefaultBarComponent,
				QuoteComponent: entities.DefaultQuoteComponent,
				TradeComponent: entities.DefaultTradeComponent,
			},
			"oef(10, 0.2)",
		},
		{"only bar component set", Params{PeriodMin: 10.0, Beta: 0.2, BarComponent: entities.BarMedianPrice}, "oef(10, 0.2, hl/2)"},
		{"only quote component set", Params{PeriodMin: 10.0, Beta: 0.2, QuoteComponent: entities.QuoteBidPrice}, "oef(10, 0.2, b)"},
		{"only trade component set", Params{PeriodMin: 10.0, Beta: 0.2, TradeComponent: entities.TradeVolume}, "oef(10, 0.2, v)"},
		{"bar and quote components", Params{PeriodMin: 10.0, Beta: 0.2, BarComponent: entities.BarOpenPrice, QuoteComponent: entities.QuoteBidPrice}, "oef(10, 0.2, o, b)"},
		{"bar and trade components", Params{PeriodMin: 10.0, Beta: 0.2, BarComponent: entities.BarHighPrice, TradeComponent: entities.TradeVolume}, "oef(10, 0.2, h, v)"},
		{"quote and trade components", Params{PeriodMin: 10.0, Beta: 0.2, QuoteComponent: entities.QuoteAskPrice, TradeComponent: entities.TradeVolume}, "oef(10, 0.2, a, v)"},
		{
			"all three components",
			Params{
				PeriodMin:      30.0,
				Beta:           -0.2,
				BarComponent:   entities.BarAveragePrice,
				QuoteComponent: entities.QuoteAskPrice,
				TradeComponent: entities.TradeVolume,
			},
			"oef(30, -0.2, ohlc/4, a, v)",
		},
	}

	for _, tc := range mnemonicCases {
		caseCopy := tc
		t.Run(caseCopy.name, func(t *testing.T) {
			t.Parallel()

			if got := caseCopy.params.Mnemonic(); got != caseCopy.want {
				t.Fatalf("Mnemonic() = %q, want %q", got, caseCopy.want)
			}
			indicator, err := NewOneEuroFilter(&caseCopy.params)
			if err != nil {
				t.Fatalf("NewOneEuroFilter failed: %v", err)
			}
			if indicator.Metadata().Mnemonic != caseCopy.want {
				t.Fatalf("Metadata().Mnemonic = %q, want %q", indicator.Metadata().Mnemonic, caseCopy.want)
			}
		})
	}

	defaultInd, err := NewOneEuroFilterDefault()
	if err != nil {
		t.Fatalf("NewOneEuroFilterDefault failed: %v", err)
	}
	meta := defaultInd.Metadata()
	if meta.Identifier != core.OneEuroFilter {
		t.Fatalf("meta.Identifier = %v, want %v", meta.Identifier, core.OneEuroFilter)
	}
	if meta.Mnemonic != "oef(10, 0.2)" {
		t.Fatalf("meta.Mnemonic = %q, want %q", meta.Mnemonic, "oef(10, 0.2)")
	}
	if meta.Description != "One Euro filter oef(10, 0.2)" {
		t.Fatalf("meta.Description = %q, want %q", meta.Description, "One Euro filter oef(10, 0.2)")
	}
	if len(meta.Outputs) != 1 {
		t.Fatalf("len(meta.Outputs) = %d, want 1", len(meta.Outputs))
	}
	if meta.Outputs[0].Shape != shape.Scalar {
		t.Fatalf("meta.Outputs[0].Shape = %v, want %v", meta.Outputs[0].Shape, shape.Scalar)
	}
	if meta.Outputs[0].Mnemonic != "oef(10, 0.2)" {
		t.Fatalf("meta.Outputs[0].Mnemonic = %q, want %q", meta.Outputs[0].Mnemonic, "oef(10, 0.2)")
	}

	descriptor, found := core.DescriptorOf(core.OneEuroFilter)
	if !found {
		t.Fatal("DescriptorOf(core.OneEuroFilter) not found")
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

func TestOneEuroFilterEntityRouting(t *testing.T) {
	t.Parallel()

	baseTime := time.Date(2026, 5, 1, 0, 0, 0, 0, time.UTC)
	barClose, _ := NewOneEuroFilterDefault()
	barMedian, err := NewOneEuroFilter(&Params{PeriodMin: 10.0, Beta: 0.2, BarComponent: entities.BarMedianPrice})
	if err != nil {
		t.Fatalf("NewOneEuroFilter bar median failed: %v", err)
	}
	barMedianRef, _ := NewOneEuroFilterDefault()
	scalarDirect, _ := NewOneEuroFilterDefault()
	quoteMid, _ := NewOneEuroFilterDefault()
	tradePrice, _ := NewOneEuroFilterDefault()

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

		assertCloseOrNaN(t, barOut.Value, expectedPM10_B0_2[barIndex], fixtureTolerance, "bar close")
		assertCloseOrNaN(t, barOut.Value, scalarOut.Value, exactTolerance, "bar vs scalar")
		assertCloseOrNaN(t, quoteOut.Value, scalarOut.Value, exactTolerance, "quote vs scalar")
		assertCloseOrNaN(t, tradeOut.Value, scalarOut.Value, exactTolerance, "trade vs scalar")

		barMedOut := barMedian.UpdateBar(&bar)[0].(entities.Scalar)
		expectedMed := barMedianRef.Update(0.5 * (highPrice + lowPrice))
		assertCloseOrNaN(t, barMedOut.Value, expectedMed, exactTolerance, "bar median")
	}
}

func TestOneEuroFilterPropertiesAndEdgeCases(t *testing.T) {
	t.Parallel()

	badPeriodMins := []float64{0.0, -0.0001, -10.0, math.NaN(), math.Inf(1), math.Inf(-1)}
	for _, badPeriod := range badPeriodMins {
		if _, err := NewOneEuroFilter(&Params{PeriodMin: badPeriod, Beta: 0.2}); err == nil {
			t.Fatalf("expected error for invalid periodMin %v", badPeriod)
		}
	}
	for _, badBeta := range []float64{math.NaN(), math.Inf(1), math.Inf(-1)} {
		if _, err := NewOneEuroFilter(&Params{PeriodMin: 10.0, Beta: badBeta}); err == nil {
			t.Fatalf("expected error for invalid beta %v", badBeta)
		}
	}
	if _, err := NewOneEuroFilter(&Params{PeriodMin: 10.0, Beta: 0.2, BarComponent: entities.BarComponent(999)}); err == nil {
		t.Fatal("expected error for invalid BarComponent")
	}
	if nilInd, err := NewOneEuroFilter(nil); err != nil || nilInd.PeriodMin() != 10.0 || nilInd.Beta() != 0.2 {
		t.Fatalf("NewOneEuroFilter(nil) = (%v, %v), want defaults (10.0, 0.2)", nilInd, err)
	}

	// Zero price is valid and distinct from uninitialized sentinel
	zeroStream, _ := NewOneEuroFilterDefault()
	if zeroOut := zeroStream.Update(0.0); zeroOut != 0.0 || !zeroStream.IsPrimed() {
		t.Fatalf("zero seed failed: out=%v primed=%v", zeroOut, zeroStream.IsPrimed())
	}
	if stepOut := zeroStream.Update(10.0); !(stepOut > 0.0 && stepOut < 10.0) {
		t.Fatalf("expected step response in (0, 10) after zero seed, got %v", stepOut)
	}

	// Constant stream invariant
	constantStream, _ := NewOneEuroFilterDefault()
	for step := 0; step < 30; step++ {
		if out := constantStream.Update(42.5); out != 42.5 {
			t.Fatalf("constant stream bar %d = %.17g, want 42.5", step, out)
		}
	}

	// Negative-beta non-positive cutoff rejection preserves state
	sharpening, _ := NewOneEuroFilter(&Params{PeriodMin: 1.0, Beta: -2.0})
	sharpening.Update(100.0)
	snapshotBeforeCutoffFail := sharpening.State()
	if _, err := sharpening.TryUpdate(110.0); err == nil {
		t.Fatal("expected error when negative beta drives cutoff <= 0")
	}
	if !statesEqual(sharpening.State(), snapshotBeforeCutoffFail) {
		t.Fatalf("state mutated on cutoff rejection: %+v vs %+v", sharpening.State(), snapshotBeforeCutoffFail)
	}
	if validAfterReject := sharpening.Update(100.5); !(validAfterReject > 100.0 && validAfterReject < 100.5) {
		t.Fatalf("stream corrupted after rejected sample: %v", validAfterReject)
	}

	// NaN passthrough and Inf rejection preserve state
	subject, _ := NewOneEuroFilterDefault()
	for barIndex, closePrice := range testInput {
		if barIndex == 0 || barIndex == 1 || barIndex == 50 || barIndex == 150 {
			beforeState := subject.State()
			nanOut := subject.Update(math.NaN())
			if !math.IsNaN(nanOut) {
				t.Fatalf("expected NaN on NaN input, got %v", nanOut)
			}
			if !statesEqual(subject.State(), beforeState) {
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
		if !statesEqual(subject.State(), snapshot) {
			t.Fatal("state mutated on Inf input")
		}

		assertCloseOrNaN(
			t,
			subject.Update(closePrice),
			expectedPM10_B0_2[barIndex],
			fixtureTolerance,
			fmt.Sprintf("nan skip[%d]", barIndex),
		)
	}

	// Reset restores clean initial state
	subject.Reset()
	fresh, _ := NewOneEuroFilterDefault()
	if !math.IsNaN(subject.Value()) || subject.IsPrimed() || subject.SamplesSeen() != 0 || !statesEqual(subject.State(), fresh.State()) {
		t.Fatal("Reset did not restore initial state")
	}
	for barIndex, closePrice := range testInput {
		assertCloseOrNaN(
			t,
			subject.Update(closePrice),
			expectedPM10_B0_2[barIndex],
			fixtureTolerance,
			fmt.Sprintf("reset[%d]", barIndex),
		)
	}
}

func floatsIdenticalOrNaN(left, right float64) bool {
	if math.IsNaN(left) && math.IsNaN(right) {
		return true
	}
	return left == right
}

func statesEqual(left, right OneEuroFilterState) bool {
	return left.SamplesSeen == right.SamplesSeen &&
		left.HasPreviousPrice == right.HasPreviousPrice &&
		floatsIdenticalOrNaN(left.PreviousPrice, right.PreviousPrice) &&
		floatsIdenticalOrNaN(left.SmoothedDx, right.SmoothedDx) &&
		floatsIdenticalOrNaN(left.Smoothed, right.Smoothed) &&
		left.HasCutoff == right.HasCutoff &&
		floatsIdenticalOrNaN(left.Cutoff, right.Cutoff) &&
		left.HasAlpha == right.HasAlpha &&
		floatsIdenticalOrNaN(left.Alpha, right.Alpha)
}
