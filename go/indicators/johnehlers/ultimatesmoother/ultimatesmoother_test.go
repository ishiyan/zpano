//nolint:testpackage
package ultimatesmoother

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

func allReferenceCases() []referenceCase {
	return []referenceCase{
		{"P1", Params{Period: 1.0}, expectedP1},
		{"P2", Params{Period: 2.0}, expectedP2},
		{"P3", Params{Period: 3.0}, expectedP3},
		{"P5", Params{Period: 5.0}, expectedP5},
		{"P8", Params{Period: 8.0}, expectedP8},
		{"P10_5", Params{Period: 10.5}, expectedP10_5},
		{"P15", Params{Period: 15.0}, expectedP15},
		{"P20", Params{Period: 20.0}, expectedP20},
		{"P30", Params{Period: 30.0}, expectedP30},
		{"P40", Params{Period: 40.0}, expectedP40},
		{"P60", Params{Period: 60.0}, expectedP60},
		{"P252", Params{Period: 252.0}, expectedP252},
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

func TestUltimateSmootherReferenceFixtures(t *testing.T) {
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

			indicator, err := NewUltimateSmoother(&caseCopy.params)
			if err != nil {
				t.Fatalf("NewUltimateSmoother(%+v) failed: %v", caseCopy.params, err)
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

			for barIndex, price := range testInput {
				actual := indicator.Update(price)
				if !indicator.IsPrimed() {
					t.Fatalf("bar %d: IsPrimed() = false, want true", barIndex)
				}
				if barIndex < 3 && actual != price {
					t.Fatalf("bar %d: startup passthrough = %.17g, want %.17g", barIndex, actual, price)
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

func TestUltimateSmootherMnemonicMetadataAndDescriptor(t *testing.T) {
	t.Parallel()

	if got := formatNumber(math.Copysign(0, -1)); got != "0" {
		t.Fatalf("formatNumber(-0) = %q, want %q", got, "0")
	}

	mnemonicCases := []struct {
		name   string
		params Params
		want   string
	}{
		{"all components zero", Params{Period: 20.0}, "ulsm(20)"},
		{"fractional period", Params{Period: 10.5}, "ulsm(10.5)"},
		{
			"explicit default components",
			Params{
				Period:         20.0,
				BarComponent:   entities.DefaultBarComponent,
				QuoteComponent: entities.DefaultQuoteComponent,
				TradeComponent: entities.DefaultTradeComponent,
			},
			"ulsm(20)",
		},
		{"only bar component set", Params{Period: 15.0, BarComponent: entities.BarMedianPrice}, "ulsm(15, hl/2)"},
		{"only quote component set", Params{Period: 15.0, QuoteComponent: entities.QuoteBidPrice}, "ulsm(15, b)"},
		{"only trade component set", Params{Period: 15.0, TradeComponent: entities.TradeVolume}, "ulsm(15, v)"},
		{
			"bar and quote components set",
			Params{Period: 15.0, BarComponent: entities.BarOpenPrice, QuoteComponent: entities.QuoteBidPrice},
			"ulsm(15, o, b)",
		},
		{
			"bar and trade components set",
			Params{Period: 15.0, BarComponent: entities.BarHighPrice, TradeComponent: entities.TradeVolume},
			"ulsm(15, h, v)",
		},
		{
			"quote and trade components set",
			Params{Period: 15.0, QuoteComponent: entities.QuoteAskPrice, TradeComponent: entities.TradeVolume},
			"ulsm(15, a, v)",
		},
		{
			"all three components set",
			Params{
				Period:         15.0,
				BarComponent:   entities.BarAveragePrice,
				QuoteComponent: entities.QuoteAskPrice,
				TradeComponent: entities.TradeVolume,
			},
			"ulsm(15, ohlc/4, a, v)",
		},
	}

	for _, tc := range mnemonicCases {
		caseCopy := tc
		t.Run(caseCopy.name, func(t *testing.T) {
			t.Parallel()
			indicator, err := NewUltimateSmoother(&caseCopy.params)
			if err != nil {
				t.Fatalf("NewUltimateSmoother failed: %v", err)
			}
			if indicator.LineIndicator.Mnemonic != caseCopy.want {
				t.Fatalf("LineIndicator.Mnemonic = %q, want %q", indicator.LineIndicator.Mnemonic, caseCopy.want)
			}
			wantDesc := "Ultimate Smoother " + caseCopy.want
			if indicator.LineIndicator.Description != wantDesc {
				t.Fatalf("LineIndicator.Description = %q, want %q", indicator.LineIndicator.Description, wantDesc)
			}
		})
	}

	defaultInd, err := NewUltimateSmootherDefault()
	if err != nil {
		t.Fatalf("NewUltimateSmootherDefault failed: %v", err)
	}
	if defaultInd.Period() != 20.0 {
		t.Fatalf("Period() = %v, want 20", defaultInd.Period())
	}
	meta := defaultInd.Metadata()
	if meta.Identifier != core.UltimateSmoother {
		t.Fatalf("Metadata().Identifier = %v, want %v", meta.Identifier, core.UltimateSmoother)
	}
	if meta.Mnemonic != "ulsm(20)" {
		t.Fatalf("Metadata().Mnemonic = %q, want %q", meta.Mnemonic, "ulsm(20)")
	}
	if meta.Description != "Ultimate Smoother ulsm(20)" {
		t.Fatalf("Metadata().Description = %q, want %q", meta.Description, "Ultimate Smoother ulsm(20)")
	}
	if len(meta.Outputs) != 1 {
		t.Fatalf("len(Metadata().Outputs) = %d, want 1", len(meta.Outputs))
	}
	if meta.Outputs[0].Kind != int(Value) {
		t.Fatalf("Outputs[0].Kind = %d, want %d", meta.Outputs[0].Kind, int(Value))
	}
	if meta.Outputs[0].Shape != shape.Scalar {
		t.Fatalf("Outputs[0].Shape = %v, want %v", meta.Outputs[0].Shape, shape.Scalar)
	}
	if meta.Outputs[0].Mnemonic != "ulsm(20)" {
		t.Fatalf("Outputs[0].Mnemonic = %q, want %q", meta.Outputs[0].Mnemonic, "ulsm(20)")
	}

	descriptor, found := core.DescriptorOf(core.UltimateSmoother)
	if !found {
		t.Fatal("DescriptorOf(core.UltimateSmoother) not found")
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

func TestUltimateSmootherEntityRouting(t *testing.T) {
	t.Parallel()

	baseTime := time.Date(2026, 1, 1, 0, 0, 0, 0, time.UTC)
	barOpen, err := NewUltimateSmoother(&Params{Period: 20.0, BarComponent: entities.BarOpenPrice})
	if err != nil {
		t.Fatalf("NewUltimateSmoother bar open failed: %v", err)
	}
	scalarDirect, _ := NewUltimateSmootherDefault()
	quoteMid, _ := NewUltimateSmootherDefault()
	tradePrice, _ := NewUltimateSmootherDefault()

	for barIndex := 0; barIndex < 30; barIndex++ {
		stamp := baseTime.AddDate(0, 0, barIndex)
		openPrice := testOpen[barIndex]
		bar := entities.Bar{
			Time:   stamp,
			Open:   openPrice,
			High:   testHigh[barIndex],
			Low:    testLow[barIndex],
			Close:  testInput[barIndex],
			Volume: 1000.0,
		}
		scalar := entities.Scalar{Time: stamp, Value: openPrice}
		quote := entities.Quote{
			Time:    stamp,
			Bid:     openPrice - 0.5,
			Ask:     openPrice + 0.5,
			BidSize: 10.0,
			AskSize: 10.0,
		}
		trade := entities.Trade{Time: stamp, Price: openPrice, Volume: 25.0}

		barOut := barOpen.UpdateBar(&bar)[0].(entities.Scalar)
		scalarOut := scalarDirect.UpdateScalar(&scalar)[0].(entities.Scalar)
		quoteOut := quoteMid.UpdateQuote(&quote)[0].(entities.Scalar)
		tradeOut := tradePrice.UpdateTrade(&trade)[0].(entities.Scalar)

		assertCloseOrNaN(t, barOut.Value, scalarOut.Value, exactTolerance, "bar vs scalar")
		assertCloseOrNaN(t, quoteOut.Value, scalarOut.Value, exactTolerance, "quote vs scalar")
		assertCloseOrNaN(t, tradeOut.Value, scalarOut.Value, exactTolerance, "trade vs scalar")
	}
}

func TestUltimateSmootherPropertiesAndEdgeCases(t *testing.T) {
	t.Parallel()

	zeroInd, _ := NewUltimateSmootherDefault()
	if got := zeroInd.Update(0.0); got != 0.0 {
		t.Fatalf("Update(0.0) = %v, want 0.0", got)
	}
	if !zeroInd.IsPrimed() {
		t.Fatal("expected IsPrimed() == true after Update(0.0)")
	}
	if got := zeroInd.Update(-1.0); got != -1.0 {
		t.Fatalf("Update(-1.0) = %v, want -1.0", got)
	}

	for _, rc := range allReferenceCases() {
		constInd, _ := NewUltimateSmoother(&rc.params)
		rampInd, _ := NewUltimateSmoother(&rc.params)
		for step := 0; step < 252; step++ {
			assertCloseOrNaN(t, constInd.Update(25.0), 25.0, 1e-9, "constant")
			rampPrice := 10.0 + 0.75*float64(step)
			assertCloseOrNaN(t, rampInd.Update(rampPrice), rampPrice, 1e-8, "ramp")
		}
	}

	subject, _ := NewUltimateSmootherDefault()
	clean, _ := NewUltimateSmootherDefault()
	for barIndex := 0; barIndex < 40; barIndex++ {
		if barIndex == 0 || barIndex == 2 || barIndex == 12 {
			beforeState := subject.State()
			nanOut := subject.Update(math.NaN())
			if !math.IsNaN(nanOut) {
				t.Fatalf("expected NaN on NaN input, got %v", nanOut)
			}
			if subject.State() != beforeState {
				t.Fatalf("state mutated on NaN input: %+v vs %+v", subject.State(), beforeState)
			}
		}
		assertCloseOrNaN(
			t,
			subject.Update(testInput[barIndex]),
			clean.Update(testInput[barIndex]),
			exactTolerance,
			fmt.Sprintf("nan skip[%d]", barIndex),
		)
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

	overflowInd, _ := NewUltimateSmootherDefault()
	overflowInd.Update(1e308)
	overflowInd.Update(-1e308)
	overflowInd.Update(1e308)
	overflowBefore := overflowInd.State()
	if _, err := overflowInd.TryUpdate(1e308); err == nil {
		t.Fatal("expected overflow error")
	}
	if overflowInd.State() != overflowBefore {
		t.Fatal("state mutated on overflow")
	}

	subject.Reset()
	fresh, _ := NewUltimateSmootherDefault()
	if subject.State() != fresh.State() || subject.IsPrimed() || !math.IsNaN(subject.Value()) {
		t.Fatal("Reset did not restore initial state")
	}
	for barIndex := 0; barIndex < 25; barIndex++ {
		assertCloseOrNaN(
			t,
			subject.Update(testInput[barIndex]),
			fresh.Update(testInput[barIndex]),
			exactTolerance,
			fmt.Sprintf("reset[%d]", barIndex),
		)
	}

	badPeriods := []float64{0.0, 0.5, 0.999999, -1.0, math.NaN(), math.Inf(1), math.Inf(-1)}
	for _, badPeriod := range badPeriods {
		if _, err := NewUltimateSmoother(&Params{Period: badPeriod}); err == nil {
			t.Fatalf("expected error for invalid period %v", badPeriod)
		}
	}
	if _, err := NewUltimateSmoother(&Params{Period: 20.0, BarComponent: entities.BarComponent(999)}); err == nil {
		t.Fatal("expected error for invalid BarComponent")
	}
	if nilInd, err := NewUltimateSmoother(nil); err != nil || nilInd.Period() != 20.0 {
		t.Fatalf("NewUltimateSmoother(nil) = (%v, %v), want period 20", nilInd, err)
	}
}
