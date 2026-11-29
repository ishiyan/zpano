//nolint:testpackage
package ultimateoscillator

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
	fixtureTolerance = 5e-13
	exactTolerance   = 1e-13
)

type referenceCase struct {
	name     string
	params   Params
	expected []float64
}

func allReferenceCases() []referenceCase {
	return []referenceCase{
		{"BE20_BW2", Params{BandEdge: 20.0, Bandwidth: 2.0}, expectedBE20_BW2},
		{"BE1_BW2", Params{BandEdge: 1.0, Bandwidth: 2.0}, expectedBE1_BW2},
		{"BE2_BW2", Params{BandEdge: 2.0, Bandwidth: 2.0}, expectedBE2_BW2},
		{"BE3_BW2", Params{BandEdge: 3.0, Bandwidth: 2.0}, expectedBE3_BW2},
		{"BE5_BW2", Params{BandEdge: 5.0, Bandwidth: 2.0}, expectedBE5_BW2},
		{"BE10_BW2", Params{BandEdge: 10.0, Bandwidth: 2.0}, expectedBE10_BW2},
		{"BE20_5_BW2", Params{BandEdge: 20.5, Bandwidth: 2.0}, expectedBE20_5_BW2},
		{"BE30_BW2", Params{BandEdge: 30.0, Bandwidth: 2.0}, expectedBE30_BW2},
		{"BE60_BW2", Params{BandEdge: 60.0, Bandwidth: 2.0}, expectedBE60_BW2},
		{"BE100_BW2", Params{BandEdge: 100.0, Bandwidth: 2.0}, expectedBE100_BW2},
		{"BE252_BW2", Params{BandEdge: 252.0, Bandwidth: 2.0}, expectedBE252_BW2},
		{"BE20_BW1_4", Params{BandEdge: 20.0, Bandwidth: 1.4}, expectedBE20_BW1_4},
		{"BE20_BW1_5", Params{BandEdge: 20.0, Bandwidth: 1.5}, expectedBE20_BW1_5},
		{"BE20_BW3", Params{BandEdge: 20.0, Bandwidth: 3.0}, expectedBE20_BW3},
		{"BE20_BW4", Params{BandEdge: 20.0, Bandwidth: 4.0}, expectedBE20_BW4},
		{"BE20_BW8", Params{BandEdge: 20.0, Bandwidth: 8.0}, expectedBE20_BW8},
	}
}

func assertCloseOrNaN(t *testing.T, actual, expected, tolerance float64, label string) {
	t.Helper()
	if math.IsNaN(expected) {
		if !math.IsNaN(actual) {
			t.Fatalf("%s: got %v, want NaN", label, actual)
		}
		return
	}
	if math.IsNaN(actual) {
		t.Fatalf("%s: got NaN, want %v", label, expected)
	}
	diff := math.Abs(actual - expected)
	if diff > tolerance {
		t.Fatalf("%s: got %.17g, want %.17g (diff %.3e > %.3e)", label, actual, expected, diff, tolerance)
	}
}

func TestUltimateOscillatorReferenceFixtures(t *testing.T) {
	t.Parallel()

	if len(testInput) != 252 {
		t.Fatalf("len(testInput) = %d, want 252", len(testInput))
	}

	for _, rc := range allReferenceCases() {
		rc := rc
		t.Run(rc.name, func(t *testing.T) {
			t.Parallel()

			if len(rc.expected) != 252 {
				t.Fatalf("len(expected) = %d, want 252", len(rc.expected))
			}

			ind, err := NewUltimateOscillator(&rc.params)
			if err != nil {
				t.Fatalf("NewUltimateOscillator failed: %v", err)
			}
			if ind.WarmupBars() != 99 {
				t.Fatalf("WarmupBars() = %d, want 99", ind.WarmupBars())
			}
			if ind.IsPrimed() {
				t.Fatal("expected IsPrimed() == false before updates")
			}
			if !math.IsNaN(ind.Value()) {
				t.Fatalf("Value() before updates = %v, want NaN", ind.Value())
			}

			for barIndex, closePrice := range testInput {
				got := ind.Update(closePrice)
				if ind.SamplesSeen() != barIndex+1 {
					t.Fatalf("bar %d: SamplesSeen() = %d, want %d", barIndex, ind.SamplesSeen(), barIndex+1)
				}
				if barIndex < 99 {
					if ind.IsPrimed() {
						t.Fatalf("bar %d: expected IsPrimed() == false", barIndex)
					}
					if !math.IsNaN(got) {
						t.Fatalf("bar %d: expected NaN, got %v", barIndex, got)
					}
				} else {
					if !ind.IsPrimed() {
						t.Fatalf("bar %d: expected IsPrimed() == true", barIndex)
					}
				}
				assertCloseOrNaN(t, got, rc.expected[barIndex], fixtureTolerance, fmt.Sprintf("%s[%d]", rc.name, barIndex))
				assertCloseOrNaN(t, ind.Value(), rc.expected[barIndex], fixtureTolerance, fmt.Sprintf("%s value[%d]", rc.name, barIndex))
			}
		})
	}
}

func TestUltimateOscillatorMnemonicsMetadataAndDescriptor(t *testing.T) {
	t.Parallel()

	if got := formatNumber(-0.0); got != "0" {
		t.Fatalf("formatNumber(-0.0) = %q, want %q", got, "0")
	}

	cases := []struct {
		name   string
		params Params
		want   string
	}{
		{"all components zero", Params{BandEdge: 20.0, Bandwidth: 2.0}, "ulosc(20, 2)"},
		{
			"explicit default components",
			Params{
				BandEdge:       20.0,
				Bandwidth:      2.0,
				BarComponent:   entities.DefaultBarComponent,
				QuoteComponent: entities.DefaultQuoteComponent,
				TradeComponent: entities.DefaultTradeComponent,
			},
			"ulosc(20, 2)",
		},
		{"fractional parameters", Params{BandEdge: 20.5, Bandwidth: 1.5}, "ulosc(20.5, 1.5)"},
		{"only bar component set", Params{BandEdge: 20.0, Bandwidth: 2.0, BarComponent: entities.BarMedianPrice}, "ulosc(20, 2, hl/2)"},
		{"only quote component set", Params{BandEdge: 20.0, Bandwidth: 2.0, QuoteComponent: entities.QuoteBidPrice}, "ulosc(20, 2, b)"},
		{"only trade component set", Params{BandEdge: 20.0, Bandwidth: 2.0, TradeComponent: entities.TradeVolume}, "ulosc(20, 2, v)"},
		{
			"bar and quote components set",
			Params{BandEdge: 20.0, Bandwidth: 2.0, BarComponent: entities.BarOpenPrice, QuoteComponent: entities.QuoteBidPrice},
			"ulosc(20, 2, o, b)",
		},
		{
			"bar and trade components set",
			Params{BandEdge: 20.0, Bandwidth: 2.0, BarComponent: entities.BarHighPrice, TradeComponent: entities.TradeVolume},
			"ulosc(20, 2, h, v)",
		},
		{
			"quote and trade components set",
			Params{BandEdge: 20.0, Bandwidth: 2.0, QuoteComponent: entities.QuoteAskPrice, TradeComponent: entities.TradeVolume},
			"ulosc(20, 2, a, v)",
		},
	}

	for _, tc := range cases {
		tc := tc
		t.Run(tc.name, func(t *testing.T) {
			t.Parallel()
			ind, err := NewUltimateOscillator(&tc.params)
			if err != nil {
				t.Fatalf("NewUltimateOscillator failed: %v", err)
			}
			wantDescription := "Ultimate Oscillator " + tc.want
			if ind.LineIndicator.Mnemonic != tc.want {
				t.Fatalf("Mnemonic = %q, want %q", ind.LineIndicator.Mnemonic, tc.want)
			}
			if ind.LineIndicator.Description != wantDescription {
				t.Fatalf("Description = %q, want %q", ind.LineIndicator.Description, wantDescription)
			}
		})
	}

	defInd, err := NewUltimateOscillatorDefault()
	if err != nil {
		t.Fatalf("NewUltimateOscillatorDefault failed: %v", err)
	}
	meta := defInd.Metadata()
	if meta.Identifier != core.UltimateOscillatorEhlers {
		t.Fatalf("Identifier = %v, want %v", meta.Identifier, core.UltimateOscillatorEhlers)
	}
	if meta.Mnemonic != "ulosc(20, 2)" {
		t.Fatalf("meta.Mnemonic = %q, want %q", meta.Mnemonic, "ulosc(20, 2)")
	}
	if meta.Description != "Ultimate Oscillator ulosc(20, 2)" {
		t.Fatalf("meta.Description = %q, want %q", meta.Description, "Ultimate Oscillator ulosc(20, 2)")
	}
	if len(meta.Outputs) != 1 {
		t.Fatalf("len(meta.Outputs) = %d, want 1", len(meta.Outputs))
	}
	if meta.Outputs[0].Kind != int(Value) {
		t.Fatalf("Outputs[0].Kind = %d, want %d", meta.Outputs[0].Kind, int(Value))
	}
	if meta.Outputs[0].Shape != shape.Scalar {
		t.Fatalf("Outputs[0].Shape = %v, want %v", meta.Outputs[0].Shape, shape.Scalar)
	}
	if meta.Outputs[0].Mnemonic != "ulosc(20, 2)" {
		t.Fatalf("Outputs[0].Mnemonic = %q, want %q", meta.Outputs[0].Mnemonic, "ulosc(20, 2)")
	}

	descriptor, found := core.DescriptorOf(core.UltimateOscillatorEhlers)
	if !found {
		t.Fatal("descriptor not found for UltimateOscillatorEhlers")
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

func TestUltimateOscillatorEntityRouting(t *testing.T) {
	t.Parallel()

	baseTime := time.Date(2026, 1, 1, 0, 0, 0, 0, time.UTC)
	barOpen, err := NewUltimateOscillator(&Params{BandEdge: 20.0, Bandwidth: 2.0, BarComponent: entities.BarOpenPrice})
	if err != nil {
		t.Fatalf("NewUltimateOscillator bar open failed: %v", err)
	}
	scalarDirect, _ := NewUltimateOscillatorDefault()
	quoteMid, _ := NewUltimateOscillatorDefault()
	tradePrice, _ := NewUltimateOscillatorDefault()

	for barIndex := 0; barIndex < 130; barIndex++ {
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

func TestUltimateOscillatorPropertiesAndEdgeCases(t *testing.T) {
	t.Parallel()

	for _, rc := range allReferenceCases() {
		constInd, _ := NewUltimateOscillator(&rc.params)
		rampInd, _ := NewUltimateOscillator(&rc.params)
		for step := 0; step < 252; step++ {
			constOut := constInd.Update(25.0)
			rampOut := rampInd.Update(10.0 + 0.75*float64(step))
			if step < 99 {
				if !math.IsNaN(constOut) || !math.IsNaN(rampOut) {
					t.Fatalf("step %d: expected NaN during warmup", step)
				}
			} else {
				assertCloseOrNaN(t, constOut, 0.0, 1e-12, "constant")
				assertCloseOrNaN(t, rampOut, 0.0, 1e-10, "ramp")
			}
		}
	}

	subject, _ := NewUltimateOscillatorDefault()
	clean, _ := NewUltimateOscillatorDefault()
	for barIndex := 0; barIndex < 130; barIndex++ {
		if barIndex == 0 || barIndex == 2 || barIndex == 50 || barIndex == 99 || barIndex == 105 {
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

	overflowInd, _ := NewUltimateOscillatorDefault()
	overflowInd.Update(1e300)
	overflowInd.Update(-1e300)
	overflowInd.Update(1e300)
	overflowBefore := overflowInd.State()
	if _, err := overflowInd.TryUpdate(-1e300); err == nil {
		t.Fatal("expected overflow error")
	}
	if overflowInd.State() != overflowBefore {
		t.Fatal("state mutated on overflow")
	}

	subject.Reset()
	fresh, _ := NewUltimateOscillatorDefault()
	if subject.State() != fresh.State() || subject.IsPrimed() || !math.IsNaN(subject.Value()) {
		t.Fatal("Reset did not restore initial state")
	}
	for barIndex := 0; barIndex < 120; barIndex++ {
		assertCloseOrNaN(
			t,
			subject.Update(testInput[barIndex]),
			fresh.Update(testInput[barIndex]),
			exactTolerance,
			fmt.Sprintf("reset[%d]", barIndex),
		)
	}

	badEdges := []float64{0.0, 0.5, 0.999999, -1.0, math.NaN(), math.Inf(1), math.Inf(-1)}
	for _, badEdge := range badEdges {
		if _, err := NewUltimateOscillator(&Params{BandEdge: badEdge, Bandwidth: 2.0}); err == nil {
			t.Fatalf("expected error for invalid bandEdge %v", badEdge)
		}
	}
	badWidths := []float64{0.0, 1.0, 1.399999, -2.0, math.NaN(), math.Inf(1), math.Inf(-1)}
	for _, badWidth := range badWidths {
		if _, err := NewUltimateOscillator(&Params{BandEdge: 20.0, Bandwidth: badWidth}); err == nil {
			t.Fatalf("expected error for invalid bandwidth %v", badWidth)
		}
	}
	if _, err := NewUltimateOscillator(&Params{BandEdge: 1e308, Bandwidth: 2.0}); err == nil {
		t.Fatal("expected error for overflowing longPeriod")
	}
	if _, err := NewUltimateOscillator(&Params{BandEdge: 20.0, Bandwidth: 2.0, BarComponent: entities.BarComponent(999)}); err == nil {
		t.Fatal("expected error for invalid BarComponent")
	}
	if nilInd, err := NewUltimateOscillator(nil); err != nil || nilInd.BandEdge() != 20.0 || nilInd.Bandwidth() != 2.0 || nilInd.LongPeriod() != 40.0 {
		t.Fatalf("NewUltimateOscillator(nil) = (%v, %v), want defaults (20, 2, 40)", nilInd, err)
	}
}
