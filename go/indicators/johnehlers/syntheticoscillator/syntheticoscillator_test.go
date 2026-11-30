//nolint:testpackage
package syntheticoscillator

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
		{"LB15_UB25_L4", Params{LowerBound: 15.0, UpperBound: 25.0, Length: 4}, expectedLB15_UB25_L4},
		{"LB15_UB25_L8", Params{LowerBound: 15.0, UpperBound: 25.0, Length: 8}, expectedLB15_UB25_L8},
		{"LB17_UB23_L8", Params{LowerBound: 17.0, UpperBound: 23.0, Length: 8}, expectedLB17_UB23_L8},
		{"LB1_UB2_L4", Params{LowerBound: 1.0, UpperBound: 2.0, Length: 4}, expectedLB1_UB2_L4},
		{"LB8_UB16_L4", Params{LowerBound: 8.0, UpperBound: 16.0, Length: 4}, expectedLB8_UB16_L4},
		{"LB10_UB20_L4", Params{LowerBound: 10.0, UpperBound: 20.0, Length: 4}, expectedLB10_UB20_L4},
		{"LB12_UB24_L4", Params{LowerBound: 12.0, UpperBound: 24.0, Length: 4}, expectedLB12_UB24_L4},
		{"LB20_UB20_L4", Params{LowerBound: 20.0, UpperBound: 20.0, Length: 4}, expectedLB20_UB20_L4},
		{"LB20_UB40_L4", Params{LowerBound: 20.0, UpperBound: 40.0, Length: 4}, expectedLB20_UB40_L4},
		{"LB30_UB60_L4", Params{LowerBound: 30.0, UpperBound: 60.0, Length: 4}, expectedLB30_UB60_L4},
		{"LB60_UB120_L4", Params{LowerBound: 60.0, UpperBound: 120.0, Length: 4}, expectedLB60_UB120_L4},
		{"LB100_UB200_L4", Params{LowerBound: 100.0, UpperBound: 200.0, Length: 4}, expectedLB100_UB200_L4},
		{"LB126_UB252_L4", Params{LowerBound: 126.0, UpperBound: 252.0, Length: 4}, expectedLB126_UB252_L4},
		{"LB15_5_UB25_5_L4", Params{LowerBound: 15.5, UpperBound: 25.5, Length: 4}, expectedLB15_5_UB25_5_L4},
		{"LB15_UB25_L1", Params{LowerBound: 15.0, UpperBound: 25.0, Length: 1}, expectedLB15_UB25_L1},
		{"LB15_UB25_L12", Params{LowerBound: 15.0, UpperBound: 25.0, Length: 12}, expectedLB15_UB25_L12},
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

func sameFloatOrNaN(first, second float64) bool {
	if math.IsNaN(first) && math.IsNaN(second) {
		return true
	}
	return first == second
}

func sameState(first, second SyntheticOscillatorState) bool {
	return sameFloatOrNaN(first.Hann, second.Hann) &&
		sameFloatOrNaN(first.Highpass, second.Highpass) &&
		sameFloatOrNaN(first.Lowpass, second.Lowpass) &&
		sameFloatOrNaN(first.Real, second.Real) &&
		sameFloatOrNaN(first.Roc, second.Roc) &&
		sameFloatOrNaN(first.Imag, second.Imag) &&
		sameFloatOrNaN(first.Denominator, second.Denominator) &&
		sameFloatOrNaN(first.DominantCycle, second.DominantCycle) &&
		sameFloatOrNaN(first.Bandpass, second.Bandpass) &&
		sameFloatOrNaN(first.PhaseDegrees, second.PhaseDegrees) &&
		sameFloatOrNaN(first.Synth, second.Synth)
}

func TestSyntheticOscillatorReferenceFixtures(t *testing.T) {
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

			indicator, err := NewSyntheticOscillator(&caseCopy.params)
			if err != nil {
				t.Fatalf("NewSyntheticOscillator(%+v) failed: %v", caseCopy.params, err)
			}
			if indicator.WarmupBars() != 110 {
				t.Fatalf("WarmupBars() = %d, want 110", indicator.WarmupBars())
			}
			if indicator.IsPrimed() {
				t.Fatal("indicator should not be primed before receiving samples")
			}
			if !math.IsNaN(indicator.Value()) {
				t.Fatalf("initial Value() = %v, want NaN", indicator.Value())
			}

			for barIndex, price := range testInput {
				actual := indicator.Update(price)
				if barIndex < 110 {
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

func TestSyntheticOscillatorMnemonicMetadataAndDescriptor(t *testing.T) {
	t.Parallel()

	if got := formatNumber(math.Copysign(0, -1)); got != "0" {
		t.Fatalf("formatNumber(-0) = %q, want %q", got, "0")
	}

	mnemonicCases := []struct {
		name   string
		params Params
		want   string
	}{
		{"all components zero", Params{LowerBound: 15.0, UpperBound: 25.0, Length: 4}, "syosc(15, 25, 4)"},
		{"fractional bounds", Params{LowerBound: 15.5, UpperBound: 25.5, Length: 8}, "syosc(15.5, 25.5, 8)"},
		{
			"explicit default components",
			Params{
				LowerBound:     15.0,
				UpperBound:     25.0,
				Length:         4,
				BarComponent:   entities.DefaultBarComponent,
				QuoteComponent: entities.DefaultQuoteComponent,
				TradeComponent: entities.DefaultTradeComponent,
			},
			"syosc(15, 25, 4)",
		},
		{
			"only bar component set",
			Params{LowerBound: 15.0, UpperBound: 25.0, Length: 4, BarComponent: entities.BarMedianPrice},
			"syosc(15, 25, 4, hl/2)",
		},
		{
			"only quote component set",
			Params{LowerBound: 15.0, UpperBound: 25.0, Length: 4, QuoteComponent: entities.QuoteBidPrice},
			"syosc(15, 25, 4, b)",
		},
		{
			"only trade component set",
			Params{LowerBound: 15.0, UpperBound: 25.0, Length: 4, TradeComponent: entities.TradeVolume},
			"syosc(15, 25, 4, v)",
		},
		{
			"bar and quote components set",
			Params{
				LowerBound:     15.0,
				UpperBound:     25.0,
				Length:         4,
				BarComponent:   entities.BarOpenPrice,
				QuoteComponent: entities.QuoteBidPrice,
			},
			"syosc(15, 25, 4, o, b)",
		},
		{
			"bar and trade components set",
			Params{
				LowerBound:     15.0,
				UpperBound:     25.0,
				Length:         4,
				BarComponent:   entities.BarHighPrice,
				TradeComponent: entities.TradeVolume,
			},
			"syosc(15, 25, 4, h, v)",
		},
		{
			"quote and trade components set",
			Params{
				LowerBound:     15.0,
				UpperBound:     25.0,
				Length:         4,
				QuoteComponent: entities.QuoteAskPrice,
				TradeComponent: entities.TradeVolume,
			},
			"syosc(15, 25, 4, a, v)",
		},
		{
			"all three components set",
			Params{
				LowerBound:     15.0,
				UpperBound:     25.0,
				Length:         4,
				BarComponent:   entities.BarAveragePrice,
				QuoteComponent: entities.QuoteAskPrice,
				TradeComponent: entities.TradeVolume,
			},
			"syosc(15, 25, 4, ohlc/4, a, v)",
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

	indicator, err := NewSyntheticOscillatorDefault()
	if err != nil {
		t.Fatalf("NewSyntheticOscillatorDefault failed: %v", err)
	}
	if indicator.LowerBound() != 15.0 {
		t.Fatalf("LowerBound() = %v, want 15.0", indicator.LowerBound())
	}
	if indicator.UpperBound() != 25.0 {
		t.Fatalf("UpperBound() = %v, want 25.0", indicator.UpperBound())
	}
	if indicator.Length() != 4 {
		t.Fatalf("Length() = %d, want 4", indicator.Length())
	}
	assertCloseOrNaN(t, indicator.Midpoint(), math.Sqrt(375.0), exactTolerance, "Midpoint")

	meta := indicator.Metadata()
	if meta.Identifier != core.SyntheticOscillator {
		t.Fatalf("Metadata().Identifier = %v, want %v", meta.Identifier, core.SyntheticOscillator)
	}
	if meta.Mnemonic != "syosc(15, 25, 4)" {
		t.Fatalf("Metadata().Mnemonic = %q, want %q", meta.Mnemonic, "syosc(15, 25, 4)")
	}
	if meta.Description != "Synthetic Oscillator syosc(15, 25, 4)" {
		t.Fatalf("Metadata().Description = %q, want %q", meta.Description, "Synthetic Oscillator syosc(15, 25, 4)")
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
	if meta.Outputs[0].Mnemonic != "syosc(15, 25, 4)" {
		t.Fatalf("Outputs[0].Mnemonic = %q, want %q", meta.Outputs[0].Mnemonic, "syosc(15, 25, 4)")
	}

	descriptor, found := core.DescriptorOf(core.SyntheticOscillator)
	if !found {
		t.Fatal("DescriptorOf(core.SyntheticOscillator) not found")
	}
	if descriptor.Family != "John Ehlers" {
		t.Fatalf("descriptor.Family = %q, want %q", descriptor.Family, "John Ehlers")
	}
	if descriptor.Adaptivity != core.Adaptive {
		t.Fatalf("descriptor.Adaptivity = %v, want %v", descriptor.Adaptivity, core.Adaptive)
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

func TestSyntheticOscillatorEntityAdapters(t *testing.T) {
	t.Parallel()

	viaBar, err := NewSyntheticOscillator(&Params{
		LowerBound:   15.0,
		UpperBound:   25.0,
		Length:       4,
		BarComponent: entities.BarOpenPrice,
	})
	if err != nil {
		t.Fatalf("NewSyntheticOscillator(viaBar) failed: %v", err)
	}
	viaScalar, err := NewSyntheticOscillatorDefault()
	if err != nil {
		t.Fatalf("NewSyntheticOscillatorDefault failed: %v", err)
	}
	viaQuote, err := NewSyntheticOscillator(&Params{
		LowerBound:     15.0,
		UpperBound:     25.0,
		Length:         4,
		QuoteComponent: entities.QuoteMidPrice,
	})
	if err != nil {
		t.Fatalf("NewSyntheticOscillator(viaQuote) failed: %v", err)
	}
	viaTrade, err := NewSyntheticOscillator(&Params{
		LowerBound:     15.0,
		UpperBound:     25.0,
		Length:         4,
		TradeComponent: entities.TradePrice,
	})
	if err != nil {
		t.Fatalf("NewSyntheticOscillator(viaTrade) failed: %v", err)
	}
	viaScalarInterface, err := NewSyntheticOscillatorDefault()
	if err != nil {
		t.Fatalf("NewSyntheticOscillatorDefault failed: %v", err)
	}

	baseTime := time.Date(2026, time.January, 1, 0, 0, 0, 0, time.UTC)
	for barIndex := 0; barIndex < 150; barIndex++ {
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

func TestSyntheticOscillatorScaleNaNOverflowAndReset(t *testing.T) {
	t.Parallel()

	baseInd, _ := NewSyntheticOscillatorDefault()
	scaledInd, _ := NewSyntheticOscillatorDefault()
	for barIndex, price := range testInput {
		baseOut := baseInd.Update(price)
		scaledOut := scaledInd.Update(8.0 * price)
		assertCloseOrNaN(t, scaledOut, baseOut, 1e-11, fmt.Sprintf("scale[%d]", barIndex))
	}

	subject, _ := NewSyntheticOscillatorDefault()
	clean, _ := NewSyntheticOscillatorDefault()
	for barIndex := 0; barIndex < 140; barIndex++ {
		if barIndex == 0 || barIndex == 5 || barIndex == 11 || barIndex == 50 || barIndex == 109 || barIndex == 115 {
			beforeState := subject.State()
			beforeSeen := subject.SamplesSeen()
			nanOut := subject.Update(math.NaN())
			if !math.IsNaN(nanOut) {
				t.Fatalf("NaN update returned %v, want NaN", nanOut)
			}
			if !sameState(subject.State(), beforeState) {
				t.Fatal("NaN sample mutated internal state")
			}
			if subject.SamplesSeen() != beforeSeen {
				t.Fatal("NaN sample mutated samplesSeen")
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
	snapshotSeen := subject.SamplesSeen()
	if _, err := subject.TryUpdate(math.Inf(1)); err == nil {
		t.Fatal("expected error on +Inf sample")
	}
	if !sameState(subject.State(), snapshot) || subject.SamplesSeen() != snapshotSeen {
		t.Fatal("+Inf sample mutated state")
	}
	if _, err := subject.TryUpdate(math.Inf(-1)); err == nil {
		t.Fatal("expected error on -Inf sample")
	}
	if !sameState(subject.State(), snapshot) || subject.SamplesSeen() != snapshotSeen {
		t.Fatal("-Inf sample mutated state")
	}

	overflowInd, _ := NewSyntheticOscillatorDefault()
	overflowInd.Update(1e308)
	overflowInd.Update(-1e308)
	overflowInd.Update(1e308)
	beforeOverflow := overflowInd.State()
	if _, err := overflowInd.TryUpdate(-1e308); err == nil {
		t.Fatal("expected error on second-difference overflow")
	}
	if !sameState(overflowInd.State(), beforeOverflow) {
		t.Fatal("overflow sample mutated state")
	}

	subject.Reset()
	fresh, _ := NewSyntheticOscillatorDefault()
	if !sameState(subject.State(), fresh.State()) {
		t.Fatal("Reset() state does not match fresh instance")
	}
	if subject.IsPrimed() || !math.IsNaN(subject.Value()) {
		t.Fatal("Reset() left indicator primed or non-NaN")
	}
	for barIndex := 0; barIndex < 130; barIndex++ {
		assertCloseOrNaN(
			t,
			subject.Update(testInput[barIndex]),
			fresh.Update(testInput[barIndex]),
			exactTolerance,
			fmt.Sprintf("reset[%d]", barIndex),
		)
	}

	invalidParams := []Params{
		{LowerBound: 0.0, UpperBound: 25.0, Length: 4},
		{LowerBound: 15.0, UpperBound: 0.0, Length: 4},
		{LowerBound: 25.0, UpperBound: 15.0, Length: 4},
		{LowerBound: -5.0, UpperBound: 25.0, Length: 4},
		{LowerBound: math.NaN(), UpperBound: 25.0, Length: 4},
		{LowerBound: 15.0, UpperBound: math.Inf(1), Length: 4},
		{LowerBound: 1e308, UpperBound: 1e308, Length: 4},
		{LowerBound: 15.0, UpperBound: 25.0, Length: 0},
		{LowerBound: 15.0, UpperBound: 25.0, Length: -1},
		{LowerBound: 15.0, UpperBound: 25.0, Length: 4, BarComponent: entities.BarComponent(99)},
		{LowerBound: 15.0, UpperBound: 25.0, Length: 4, QuoteComponent: entities.QuoteComponent(99)},
		{LowerBound: 15.0, UpperBound: 25.0, Length: 4, TradeComponent: entities.TradeComponent(99)},
	}
	for _, bad := range invalidParams {
		badCopy := bad
		if _, err := NewSyntheticOscillator(&badCopy); err == nil {
			t.Fatalf("expected error for invalid params %+v", badCopy)
		}
	}
}
