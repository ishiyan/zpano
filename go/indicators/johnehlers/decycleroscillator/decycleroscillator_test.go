//nolint:testpackage
package decycleroscillator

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
	exactTolerance   = 1e-12
)

type referenceCase struct {
	name     string
	params   Params
	expected []float64
}

func allReferenceCases() []referenceCase {
	return []referenceCase{
		{"HP130_HP260", Params{HighpassPeriod1: 30.0, HighpassPeriod2: 60.0}, expectedHP130_HP260_VALUE},
		{"HP110_HP220", Params{HighpassPeriod1: 10.0, HighpassPeriod2: 20.0}, expectedHP110_HP220_VALUE},
		{"HP120_HP240", Params{HighpassPeriod1: 20.0, HighpassPeriod2: 40.0}, expectedHP120_HP240_VALUE},
		{"HP120_HP260", Params{HighpassPeriod1: 20.0, HighpassPeriod2: 60.0}, expectedHP120_HP260_VALUE},
		{"HP140_HP280", Params{HighpassPeriod1: 40.0, HighpassPeriod2: 80.0}, expectedHP140_HP280_VALUE},
		{"HP160_HP2120", Params{HighpassPeriod1: 60.0, HighpassPeriod2: 120.0}, expectedHP160_HP2120_VALUE},
		{"HP130_5_HP260_5", Params{HighpassPeriod1: 30.5, HighpassPeriod2: 60.5}, expectedHP130_5_HP260_5_VALUE},
		{"HP130_HP230", Params{HighpassPeriod1: 30.0, HighpassPeriod2: 30.0}, expectedHP130_HP230_VALUE},
		{"HP160_HP230", Params{HighpassPeriod1: 60.0, HighpassPeriod2: 30.0}, expectedHP160_HP230_VALUE},
		{"HP15_HP210", Params{HighpassPeriod1: 5.0, HighpassPeriod2: 10.0}, expectedHP15_HP210_VALUE},
		{"HP1120_HP2252", Params{HighpassPeriod1: 120.0, HighpassPeriod2: 252.0}, expectedHP1120_HP2252_VALUE},
		{"HP1252_HP2500", Params{HighpassPeriod1: 252.0, HighpassPeriod2: 500.0}, expectedHP1252_HP2500_VALUE},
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

func TestDecyclerOscillatorReferenceFixtures(t *testing.T) {
	t.Parallel()

	if len(testInput) != 252 {
		t.Fatalf("len(testInput) = %d, want 252", len(testInput))
	}

	for _, refCase := range allReferenceCases() {
		caseCopy := refCase
		t.Run(caseCopy.name, func(t *testing.T) {
			t.Parallel()

			if len(caseCopy.expected) != 252 {
				t.Fatalf("len(expected) = %d, want 252", len(caseCopy.expected))
			}

			indicator, err := NewDecyclerOscillator(&caseCopy.params)
			if err != nil {
				t.Fatalf("NewDecyclerOscillator(%+v) failed: %v", caseCopy.params, err)
			}
			if indicator.WarmupBars() != 2 {
				t.Fatalf("WarmupBars() = %d, want 2", indicator.WarmupBars())
			}
			if indicator.IsPrimed() {
				t.Fatal("indicator should not be primed before receiving samples")
			}

			for barIndex, price := range testInput {
				actual := indicator.Update(price)
				wantPrimed := barIndex >= 2
				if indicator.IsPrimed() != wantPrimed {
					t.Fatalf("bar %d: IsPrimed() = %v, want %v", barIndex, indicator.IsPrimed(), wantPrimed)
				}
				if barIndex < 2 && !math.IsNaN(caseCopy.expected[barIndex]) {
					t.Fatalf("bar %d expected value must be NaN", barIndex)
				}
				assertCloseOrNaN(
					t,
					actual,
					caseCopy.expected[barIndex],
					fixtureTolerance,
					fmt.Sprintf("%s[%d]", caseCopy.name, barIndex),
				)
			}
			if indicator.SamplesSeen() != 252 {
				t.Fatalf("SamplesSeen() = %d, want 252", indicator.SamplesSeen())
			}
		})
	}
}

func TestDecyclerOscillatorMnemonicsMetadataAndDescriptor(t *testing.T) {
	t.Parallel()

	if got := formatNumber(math.Copysign(0, -1)); got != "0" {
		t.Fatalf("formatNumber(-0) = %q, want %q", got, "0")
	}

	cases := []struct {
		name   string
		params Params
		want   string
	}{
		{"all components zero", *DefaultParams(), "dcclosc(30, 60)"},
		{
			"explicit default components",
			Params{
				HighpassPeriod1: 30.0,
				HighpassPeriod2: 60.0,
				BarComponent:    entities.DefaultBarComponent,
				QuoteComponent:  entities.DefaultQuoteComponent,
				TradeComponent:  entities.DefaultTradeComponent,
			},
			"dcclosc(30, 60)",
		},
		{"fractional periods", Params{HighpassPeriod1: 30.5, HighpassPeriod2: 60.5}, "dcclosc(30.5, 60.5)"},
		{"only bar component set", Params{HighpassPeriod1: 30.0, HighpassPeriod2: 60.0, BarComponent: entities.BarMedianPrice}, "dcclosc(30, 60, hl/2)"},
		{"only quote component set", Params{HighpassPeriod1: 30.0, HighpassPeriod2: 60.0, QuoteComponent: entities.QuoteBidPrice}, "dcclosc(30, 60, b)"},
		{"only trade component set", Params{HighpassPeriod1: 30.0, HighpassPeriod2: 60.0, TradeComponent: entities.TradeVolume}, "dcclosc(30, 60, v)"},
		{
			"bar and quote components set",
			Params{HighpassPeriod1: 30.0, HighpassPeriod2: 60.0, BarComponent: entities.BarTypicalPrice, QuoteComponent: entities.QuoteAskPrice},
			"dcclosc(30, 60, hlc/3, a)",
		},
		{
			"bar and trade components set",
			Params{HighpassPeriod1: 30.0, HighpassPeriod2: 60.0, BarComponent: entities.BarOpenPrice, TradeComponent: entities.TradeVolume},
			"dcclosc(30, 60, o, v)",
		},
		{
			"quote and trade components set",
			Params{HighpassPeriod1: 30.0, HighpassPeriod2: 60.0, QuoteComponent: entities.QuoteWeightedPrice, TradeComponent: entities.TradeVolume},
			"dcclosc(30, 60, (bbs+aas)/(bs+as), v)",
		},
	}

	for _, testCase := range cases {
		caseCopy := testCase
		t.Run(caseCopy.name, func(t *testing.T) {
			t.Parallel()
			if got := caseCopy.params.Mnemonic(); got != caseCopy.want {
				t.Fatalf("Mnemonic() = %q, want %q", got, caseCopy.want)
			}
		})
	}

	indicator, err := NewDecyclerOscillatorDefault()
	if err != nil {
		t.Fatalf("NewDecyclerOscillatorDefault() failed: %v", err)
	}
	meta := indicator.Metadata()
	if meta.Identifier != core.DecyclerOscillator {
		t.Fatalf("Identifier = %v, want %v", meta.Identifier, core.DecyclerOscillator)
	}
	if meta.Mnemonic != "dcclosc(30, 60)" {
		t.Fatalf("Mnemonic = %q, want %q", meta.Mnemonic, "dcclosc(30, 60)")
	}
	if meta.Description != "Decycler Oscillator dcclosc(30, 60)" {
		t.Fatalf("Description = %q, want %q", meta.Description, "Decycler Oscillator dcclosc(30, 60)")
	}
	if len(meta.Outputs) != 1 {
		t.Fatalf("len(Outputs) = %d, want 1", len(meta.Outputs))
	}
	if meta.Outputs[0].Kind != int(Value) {
		t.Fatalf("Outputs[0].Kind = %d, want %d", meta.Outputs[0].Kind, int(Value))
	}
	if meta.Outputs[0].Shape != shape.Scalar {
		t.Fatalf("Outputs[0].Shape = %v, want %v", meta.Outputs[0].Shape, shape.Scalar)
	}
	if meta.Outputs[0].Mnemonic != "dcclosc(30, 60)" {
		t.Fatalf("Outputs[0].Mnemonic = %q, want %q", meta.Outputs[0].Mnemonic, "dcclosc(30, 60)")
	}
	if meta.Outputs[0].Description != "Decycler Oscillator dcclosc(30, 60)" {
		t.Fatalf("Outputs[0].Description = %q, want %q", meta.Outputs[0].Description, "Decycler Oscillator dcclosc(30, 60)")
	}

	descriptor, ok := core.DescriptorOf(core.DecyclerOscillator)
	if !ok {
		t.Fatal("DescriptorOf(core.DecyclerOscillator) returned false")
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
	if len(descriptor.Outputs) != 1 {
		t.Fatalf("len(descriptor.Outputs) = %d, want 1", len(descriptor.Outputs))
	}
	if descriptor.Outputs[0].Role != core.Oscillator {
		t.Fatalf("Role = %v, want %v", descriptor.Outputs[0].Role, core.Oscillator)
	}
	if descriptor.Outputs[0].Pane != core.Own {
		t.Fatalf("Pane = %v, want %v", descriptor.Outputs[0].Pane, core.Own)
	}
}

func TestDecyclerOscillatorEntitiesInvariantsAndErrors(t *testing.T) {
	t.Parallel()

	barOpen, err := NewDecyclerOscillator(&Params{
		HighpassPeriod1: 30.0,
		HighpassPeriod2: 60.0,
		BarComponent:    entities.BarOpenPrice,
	})
	if err != nil {
		t.Fatalf("NewDecyclerOscillator(BarOpenPrice) failed: %v", err)
	}
	scalarDirect, _ := NewDecyclerOscillatorDefault()
	quoteMid, _ := NewDecyclerOscillatorDefault()
	tradePrice, _ := NewDecyclerOscillatorDefault()

	baseTime := time.Date(2024, time.January, 1, 0, 0, 0, 0, time.UTC)
	for barIndex := range 40 {
		timestamp := baseTime.AddDate(0, 0, barIndex)
		openPrice := testOpen[barIndex]
		barEntity := entities.Bar{
			Time:   timestamp,
			Open:   openPrice,
			High:   testHigh[barIndex],
			Low:    testLow[barIndex],
			Close:  testInput[barIndex],
			Volume: 1000.0,
		}
		scalarEntity := entities.Scalar{Time: timestamp, Value: openPrice}
		quoteEntity := entities.Quote{
			Time:    timestamp,
			Bid:     openPrice - 1.0,
			Ask:     openPrice + 1.0,
			BidSize: 10.0,
			AskSize: 10.0,
		}
		tradeEntity := entities.Trade{Time: timestamp, Price: openPrice, Volume: 25.0}

		barOut := barOpen.UpdateBar(&barEntity)
		scalarOut := scalarDirect.UpdateScalar(&scalarEntity)
		quoteOut := quoteMid.UpdateQuote(&quoteEntity)
		tradeOut := tradePrice.UpdateTrade(&tradeEntity)

		barScalar := barOut[0].(entities.Scalar)
		directScalar := scalarOut[0].(entities.Scalar)
		quoteScalar := quoteOut[0].(entities.Scalar)
		tradeScalar := tradeOut[0].(entities.Scalar)

		assertCloseOrNaN(t, barScalar.Value, directScalar.Value, exactTolerance, "bar vs scalar")
		assertCloseOrNaN(t, quoteScalar.Value, directScalar.Value, exactTolerance, "quote vs scalar")
		assertCloseOrNaN(t, tradeScalar.Value, directScalar.Value, exactTolerance, "trade vs scalar")
	}

	equalInd, _ := NewDecyclerOscillator(&Params{HighpassPeriod1: 30.0, HighpassPeriod2: 30.0})
	normalInd, _ := NewDecyclerOscillatorDefault()
	reverseInd, _ := NewDecyclerOscillator(&Params{HighpassPeriod1: 60.0, HighpassPeriod2: 30.0})
	scaledInd, _ := NewDecyclerOscillatorDefault()
	for barIndex, price := range testInput {
		equalOut := equalInd.Update(price)
		normalOut := normalInd.Update(price)
		reverseOut := reverseInd.Update(price)
		scaledOut := scaledInd.Update(8.0 * price)

		if equalInd.State().Value != 0.0 {
			t.Fatalf("equal periods bar %d: got %.17g, want 0", barIndex, equalInd.State().Value)
		}
		if normalInd.State().Value != -reverseInd.State().Value {
			t.Fatalf("antisymmetry bar %d: %.17g vs %.17g", barIndex, normalInd.State().Value, -reverseInd.State().Value)
		}
		assertCloseOrNaN(t, scaledInd.State().Value, 8.0*normalInd.State().Value, 1e-10, fmt.Sprintf("scale state %d", barIndex))
		if math.IsNaN(normalOut) {
			if !math.IsNaN(equalOut) || !math.IsNaN(reverseOut) || !math.IsNaN(scaledOut) {
				t.Fatalf("expected NaN at bar %d", barIndex)
			}
		} else {
			if equalOut != 0.0 {
				t.Fatalf("equal out bar %d: got %.17g, want 0", barIndex, equalOut)
			}
			if normalOut != -reverseOut {
				t.Fatalf("reverse out bar %d: %.17g vs %.17g", barIndex, normalOut, -reverseOut)
			}
			assertCloseOrNaN(t, scaledOut, 8.0*normalOut, 1e-10, fmt.Sprintf("scale out %d", barIndex))
		}
	}

	subject, _ := NewDecyclerOscillatorDefault()
	clean, _ := NewDecyclerOscillatorDefault()
	for barIndex := range 40 {
		if barIndex == 0 || barIndex == 1 || barIndex == 2 || barIndex == 12 {
			before := subject.State()
			nanOut := subject.Update(math.NaN())
			if !math.IsNaN(nanOut) {
				t.Fatal("expected NaN on missing observation")
			}
			if subject.State() != before {
				t.Fatal("NaN mutated state")
			}
		}
		assertCloseOrNaN(t, subject.Update(testInput[barIndex]), clean.Update(testInput[barIndex]), exactTolerance, "nan skip")
	}

	snapshot := subject.State()
	if _, err := subject.TryUpdate(math.Inf(1)); err == nil {
		t.Fatal("expected error on +Inf")
	}
	if subject.State() != snapshot {
		t.Fatal("+Inf mutated state")
	}

	overflowInd, _ := NewDecyclerOscillator(&Params{HighpassPeriod1: 5.0, HighpassPeriod2: 10.0})
	overflowInd.Update(1e308)
	overflowBefore := overflowInd.State()
	if _, err := overflowInd.TryUpdate(1e308); err == nil {
		t.Fatal("expected overflow error")
	}
	if overflowInd.State() != overflowBefore {
		t.Fatal("overflow mutated state")
	}

	subject.Reset()
	fresh, _ := NewDecyclerOscillatorDefault()
	if subject.State() != fresh.State() || subject.IsPrimed() {
		t.Fatal("Reset did not restore initial state")
	}
	for barIndex := range 25 {
		assertCloseOrNaN(t, subject.Update(testInput[barIndex]), fresh.Update(testInput[barIndex]), exactTolerance, "post-reset")
	}

	invalidParams := []Params{
		{HighpassPeriod1: 4.0, HighpassPeriod2: 60.0},
		{HighpassPeriod1: 4.999999, HighpassPeriod2: 60.0},
		{HighpassPeriod1: 30.0, HighpassPeriod2: 4.0},
		{HighpassPeriod1: 0.0, HighpassPeriod2: 60.0},
		{HighpassPeriod1: 30.0, HighpassPeriod2: -5.0},
		{HighpassPeriod1: math.NaN(), HighpassPeriod2: 60.0},
		{HighpassPeriod1: 30.0, HighpassPeriod2: math.Inf(1)},
		{HighpassPeriod1: 1e300, HighpassPeriod2: 60.0},
		{HighpassPeriod1: 30.0, HighpassPeriod2: 1e300},
		{HighpassPeriod1: 30.0, HighpassPeriod2: 60.0, BarComponent: entities.BarComponent(999)},
		{HighpassPeriod1: 30.0, HighpassPeriod2: 60.0, QuoteComponent: entities.QuoteComponent(999)},
		{HighpassPeriod1: 30.0, HighpassPeriod2: 60.0, TradeComponent: entities.TradeComponent(999)},
	}
	for _, bad := range invalidParams {
		if _, err := NewDecyclerOscillator(&bad); err == nil {
			t.Fatalf("expected error for invalid params %+v", bad)
		}
	}
}
