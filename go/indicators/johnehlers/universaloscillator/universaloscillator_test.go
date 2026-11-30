//nolint:testpackage
package universaloscillator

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
		{"BE2", Params{BandEdge: 2.0}, expectedBE2},
		{"BE4", Params{BandEdge: 4.0}, expectedBE4},
		{"BE5", Params{BandEdge: 5.0}, expectedBE5},
		{"BE10", Params{BandEdge: 10.0}, expectedBE10},
		{"BE20", Params{BandEdge: 20.0}, expectedBE20},
		{"BE20_5", Params{BandEdge: 20.5}, expectedBE20_5},
		{"BE30", Params{BandEdge: 30.0}, expectedBE30},
		{"BE50", Params{BandEdge: 50.0}, expectedBE50},
		{"BE100", Params{BandEdge: 100.0}, expectedBE100},
		{"BE150", Params{BandEdge: 150.0}, expectedBE150},
		{"BE200", Params{BandEdge: 200.0}, expectedBE200},
		{"BE252", Params{BandEdge: 252.0}, expectedBE252},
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

func TestUniversalOscillatorReferenceFixtures(t *testing.T) {
	t.Parallel()

	if len(testInput) != 252 {
		t.Fatalf("len(testInput) = %d, want 252", len(testInput))
	}

	for _, reference := range allReferenceCases() {
		caseCopy := reference
		t.Run(caseCopy.name, func(t *testing.T) {
			t.Parallel()

			if len(caseCopy.expected) != 252 {
				t.Fatalf("len(expected) = %d, want 252", len(caseCopy.expected))
			}

			indicator, err := NewUniversalOscillator(&caseCopy.params)
			if err != nil {
				t.Fatalf("NewUniversalOscillator(%+v) failed: %v", caseCopy.params, err)
			}
			if indicator.WarmupBars() != 3 {
				t.Fatalf("WarmupBars() = %d, want 3", indicator.WarmupBars())
			}
			if indicator.IsPrimed() {
				t.Fatal("indicator should not be primed before receiving samples")
			}
			if !math.IsNaN(indicator.Value()) {
				t.Fatalf("initial Value() = %v, want NaN", indicator.Value())
			}

			for barIndex, price := range testInput {
				actual := indicator.Update(price)
				if barIndex < 3 {
					if indicator.IsPrimed() {
						t.Fatalf("bar %d: IsPrimed() = true, want false", barIndex)
					}
					if !math.IsNaN(actual) {
						t.Fatalf("bar %d: got %.17g, want NaN", barIndex, actual)
					}
				} else {
					if !indicator.IsPrimed() {
						t.Fatalf("bar %d: IsPrimed() = false, want true", barIndex)
					}
					if actual < -1.0 || actual > 1.0 {
						t.Fatalf("bar %d: output %.17g outside [-1, 1]", barIndex, actual)
					}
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

func TestUniversalOscillatorMnemonicMetadataAndDescriptor(t *testing.T) {
	t.Parallel()

	if got := formatNumber(math.Copysign(0, -1)); got != "0" {
		t.Fatalf("formatNumber(-0) = %q, want %q", got, "0")
	}

	mnemonicCases := []struct {
		name   string
		params Params
		want   string
	}{
		{"all components zero", Params{BandEdge: 20.0}, "unosc(20)"},
		{"fractional bandEdge", Params{BandEdge: 20.5}, "unosc(20.5)"},
		{
			"explicit default components",
			Params{
				BandEdge:       20.0,
				BarComponent:   entities.DefaultBarComponent,
				QuoteComponent: entities.DefaultQuoteComponent,
				TradeComponent: entities.DefaultTradeComponent,
			},
			"unosc(20)",
		},
		{"only bar component set", Params{BandEdge: 30.0, BarComponent: entities.BarMedianPrice}, "unosc(30, hl/2)"},
		{"only quote component set", Params{BandEdge: 30.0, QuoteComponent: entities.QuoteBidPrice}, "unosc(30, b)"},
		{"only trade component set", Params{BandEdge: 30.0, TradeComponent: entities.TradeVolume}, "unosc(30, v)"},
		{
			"bar and quote components set",
			Params{BandEdge: 30.0, BarComponent: entities.BarOpenPrice, QuoteComponent: entities.QuoteBidPrice},
			"unosc(30, o, b)",
		},
		{
			"bar and trade components set",
			Params{BandEdge: 30.0, BarComponent: entities.BarHighPrice, TradeComponent: entities.TradeVolume},
			"unosc(30, h, v)",
		},
		{
			"quote and trade components set",
			Params{BandEdge: 30.0, QuoteComponent: entities.QuoteAskPrice, TradeComponent: entities.TradeVolume},
			"unosc(30, a, v)",
		},
		{
			"all three components set",
			Params{
				BandEdge:       30.0,
				BarComponent:   entities.BarAveragePrice,
				QuoteComponent: entities.QuoteAskPrice,
				TradeComponent: entities.TradeVolume,
			},
			"unosc(30, ohlc/4, a, v)",
		},
	}

	for _, mnemonicCase := range mnemonicCases {
		caseCopy := mnemonicCase
		t.Run(caseCopy.name, func(t *testing.T) {
			t.Parallel()
			if got := caseCopy.params.Mnemonic(); got != caseCopy.want {
				t.Fatalf("Mnemonic() = %q, want %q", got, caseCopy.want)
			}
		})
	}

	indicator, err := NewUniversalOscillatorDefault()
	if err != nil {
		t.Fatalf("NewUniversalOscillatorDefault failed: %v", err)
	}
	if indicator.BandEdge() != 20.0 {
		t.Fatalf("BandEdge() = %v, want 20.0", indicator.BandEdge())
	}

	meta := indicator.Metadata()
	if meta.Identifier != core.UniversalOscillator {
		t.Fatalf("Metadata().Identifier = %v, want %v", meta.Identifier, core.UniversalOscillator)
	}
	if meta.Mnemonic != "unosc(20)" {
		t.Fatalf("Metadata().Mnemonic = %q, want %q", meta.Mnemonic, "unosc(20)")
	}
	if meta.Description != "Universal Oscillator unosc(20)" {
		t.Fatalf("Metadata().Description = %q, want %q", meta.Description, "Universal Oscillator unosc(20)")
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
	if meta.Outputs[0].Mnemonic != "unosc(20)" {
		t.Fatalf("Outputs[0].Mnemonic = %q, want %q", meta.Outputs[0].Mnemonic, "unosc(20)")
	}

	descriptor, found := core.DescriptorOf(core.UniversalOscillator)
	if !found {
		t.Fatal("DescriptorOf(core.UniversalOscillator) not found")
	}
	if descriptor.Family != "John Ehlers" {
		t.Fatalf("descriptor.Family = %q, want %q", descriptor.Family, "John Ehlers")
	}
	if descriptor.Adaptivity != core.Static {
		t.Fatalf("descriptor.Adaptivity = %v, want %v", descriptor.Adaptivity, core.Static)
	}
	if descriptor.InputRequirement != core.ScalarInput {
		t.Fatalf("descriptor.InputRequirement = %v, want %v", descriptor.InputRequirement, core.ScalarInput)
	}
	if descriptor.VolumeUsage != core.NoVolume {
		t.Fatalf("descriptor.VolumeUsage = %v, want %v", descriptor.VolumeUsage, core.NoVolume)
	}
	if descriptor.Outputs[0].Role != core.BoundedOscillator {
		t.Fatalf("descriptor.Outputs[0].Role = %v, want %v", descriptor.Outputs[0].Role, core.BoundedOscillator)
	}
	if descriptor.Outputs[0].Pane != core.Own {
		t.Fatalf("descriptor.Outputs[0].Pane = %v, want %v", descriptor.Outputs[0].Pane, core.Own)
	}
}

func TestUniversalOscillatorEntityAdapters(t *testing.T) {
	t.Parallel()

	viaBar, err := NewUniversalOscillator(&Params{BandEdge: 20.0, BarComponent: entities.BarOpenPrice})
	if err != nil {
		t.Fatalf("NewUniversalOscillator(viaBar) failed: %v", err)
	}
	viaScalar, err := NewUniversalOscillatorDefault()
	if err != nil {
		t.Fatalf("NewUniversalOscillatorDefault failed: %v", err)
	}
	viaQuote, err := NewUniversalOscillator(&Params{BandEdge: 20.0, QuoteComponent: entities.QuoteMidPrice})
	if err != nil {
		t.Fatalf("NewUniversalOscillator(viaQuote) failed: %v", err)
	}
	viaTrade, err := NewUniversalOscillator(&Params{BandEdge: 20.0, TradeComponent: entities.TradePrice})
	if err != nil {
		t.Fatalf("NewUniversalOscillator(viaTrade) failed: %v", err)
	}
	viaScalarInterface, err := NewUniversalOscillatorDefault()
	if err != nil {
		t.Fatalf("NewUniversalOscillatorDefault failed: %v", err)
	}

	baseTime := time.Date(2026, time.January, 1, 0, 0, 0, 0, time.UTC)
	for barIndex := 0; barIndex < 40; barIndex++ {
		stamp := baseTime.AddDate(0, 0, barIndex)
		openPrice := testOpen[barIndex]
		barEntity := entities.Bar{
			Time:   stamp,
			Open:   openPrice,
			High:   testHigh[barIndex],
			Low:    testLow[barIndex],
			Close:  testInput[barIndex],
			Volume: 1000.0,
		}
		quoteEntity := entities.Quote{
			Time:    stamp,
			Bid:     openPrice - 0.25,
			Ask:     openPrice + 0.25,
			BidSize: 10.0,
			AskSize: 10.0,
		}
		tradeEntity := entities.Trade{
			Time:   stamp,
			Price:  openPrice,
			Volume: 5.0,
		}
		scalarEntity := entities.Scalar{
			Time:  stamp,
			Value: openPrice,
		}

		expected := viaScalar.Update(openPrice)
		barOut := viaBar.UpdateBar(&barEntity)[0].(entities.Scalar)
		quoteOut := viaQuote.UpdateQuote(&quoteEntity)[0].(entities.Scalar)
		tradeOut := viaTrade.UpdateTrade(&tradeEntity)[0].(entities.Scalar)
		scalarOut := viaScalarInterface.UpdateScalar(&scalarEntity)[0].(entities.Scalar)

		if !barOut.Time.Equal(stamp) {
			t.Fatalf("bar %d: time = %v, want %v", barIndex, barOut.Time, stamp)
		}
		assertCloseOrNaN(t, barOut.Value, expected, exactTolerance, fmt.Sprintf("bar[%d]", barIndex))
		assertCloseOrNaN(t, quoteOut.Value, expected, exactTolerance, fmt.Sprintf("quote[%d]", barIndex))
		assertCloseOrNaN(t, tradeOut.Value, expected, exactTolerance, fmt.Sprintf("trade[%d]", barIndex))
		assertCloseOrNaN(t, scalarOut.Value, expected, exactTolerance, fmt.Sprintf("scalar[%d]", barIndex))
	}
}

func TestUniversalOscillatorInvariantsNaNOverflowAndReset(t *testing.T) {
	t.Parallel()

	startupInd, err := NewUniversalOscillatorDefault()
	if err != nil {
		t.Fatalf("NewUniversalOscillatorDefault failed: %v", err)
	}
	for barIndex := 0; barIndex < 3; barIndex++ {
		out := startupInd.Update(testInput[barIndex])
		if !math.IsNaN(out) {
			t.Fatalf("bar %d: got %v, want NaN", barIndex, out)
		}
		if startupInd.State().Filt1 != 0.0 {
			t.Fatalf("bar %d: Filt1 = %v, want 0", barIndex, startupInd.State().Filt1)
		}
		expectedPeak := 1e-7 * math.Pow(0.991, float64(barIndex))
		if math.Abs(startupInd.State().Peak-expectedPeak) > 1e-22 {
			t.Fatalf("bar %d: Peak = %.17g, want %.17g", barIndex, startupInd.State().Peak, expectedPeak)
		}
	}
	expectedWhiteBarThree := (testInput[2] - testInput[0]) / 2.0
	assertCloseOrNaN(t, startupInd.State().White1, expectedWhiteBarThree, exactTolerance, "bar 3 white")
	if math.IsNaN(startupInd.Update(testInput[3])) || !startupInd.IsPrimed() {
		t.Fatal("bar 4 should produce a finite primed value")
	}

	for _, reference := range allReferenceCases() {
		constInd, err := NewUniversalOscillator(&reference.params)
		if err != nil {
			t.Fatalf("NewUniversalOscillator failed: %v", err)
		}
		for step := 0; step < 60; step++ {
			out := constInd.Update(100.0)
			if step < 3 {
				if !math.IsNaN(out) {
					t.Fatalf("step %d: got %v, want NaN", step, out)
				}
			} else if out != 0.0 {
				t.Fatalf("step %d: constant input got %v, want 0", step, out)
			}
		}
	}

	underflowGuardInd, err := NewUniversalOscillatorDefault()
	if err != nil {
		t.Fatalf("NewUniversalOscillatorDefault failed: %v", err)
	}
	for step := 0; step < 82000; step++ {
		out := underflowGuardInd.Update(100.0)
		if step >= 3 && out != 0.0 {
			t.Fatalf("step %d: zero-peak hold got %v, want 0", step, out)
		}
	}

	baseInd, _ := NewUniversalOscillatorDefault()
	shiftedInd, _ := NewUniversalOscillatorDefault()
	negatedInd, _ := NewUniversalOscillatorDefault()
	for barIndex, price := range testInput {
		baseOut := baseInd.Update(price)
		shiftedOut := shiftedInd.Update(price + 500.0)
		negatedOut := negatedInd.Update(-price)
		assertCloseOrNaN(t, shiftedOut, baseOut, 1e-11, fmt.Sprintf("shift[%d]", barIndex))
		assertCloseOrNaN(t, negatedOut, -baseOut, exactTolerance, fmt.Sprintf("negated[%d]", barIndex))
	}

	subject, _ := NewUniversalOscillatorDefault()
	clean, _ := NewUniversalOscillatorDefault()
	for barIndex := 0; barIndex < 40; barIndex++ {
		if barIndex == 0 || barIndex == 2 || barIndex == 12 {
			beforeState := subject.State()
			nanOut := subject.Update(math.NaN())
			if !math.IsNaN(nanOut) {
				t.Fatalf("NaN update returned %v, want NaN", nanOut)
			}
			if subject.State() != beforeState {
				t.Fatal("NaN sample mutated internal state")
			}
		}
		assertCloseOrNaN(
			t,
			subject.Update(testInput[barIndex]),
			clean.Update(testInput[barIndex]),
			exactTolerance,
			fmt.Sprintf("nanSkip[%d]", barIndex),
		)
	}

	snapshot := subject.State()
	if _, err := subject.TryUpdate(math.Inf(1)); err == nil {
		t.Fatal("expected error on +Inf sample")
	}
	if subject.State() != snapshot {
		t.Fatal("+Inf sample mutated state")
	}
	if _, err := subject.TryUpdate(math.Inf(-1)); err == nil {
		t.Fatal("expected error on -Inf sample")
	}
	if subject.State() != snapshot {
		t.Fatal("-Inf sample mutated state")
	}

	diffOverflow, _ := NewUniversalOscillatorDefault()
	diffOverflow.Update(1e308)
	diffOverflow.Update(0.0)
	diffBefore := diffOverflow.State()
	if _, err := diffOverflow.TryUpdate(-1e308); err == nil {
		t.Fatal("expected error on two-bar difference overflow")
	}
	if diffOverflow.State() != diffBefore {
		t.Fatal("difference overflow mutated state")
	}

	subject.Reset()
	fresh, _ := NewUniversalOscillatorDefault()
	if subject.State() != fresh.State() {
		t.Fatal("Reset() state does not match fresh instance")
	}
	if subject.IsPrimed() || !math.IsNaN(subject.Value()) {
		t.Fatal("Reset() left indicator primed or non-NaN")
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

	invalidParams := []Params{
		{BandEdge: 0.0},
		{BandEdge: 1.0},
		{BandEdge: 1.999999},
		{BandEdge: -10.0},
		{BandEdge: math.NaN()},
		{BandEdge: math.Inf(1)},
		{BandEdge: math.Inf(-1)},
		{BandEdge: 20.0, BarComponent: entities.BarComponent(99)},
		{BandEdge: 20.0, QuoteComponent: entities.QuoteComponent(99)},
		{BandEdge: 20.0, TradeComponent: entities.TradeComponent(99)},
	}
	for _, bad := range invalidParams {
		badCopy := bad
		if _, err := NewUniversalOscillator(&badCopy); err == nil {
			t.Fatalf("expected error for invalid params %+v", badCopy)
		}
	}
}
