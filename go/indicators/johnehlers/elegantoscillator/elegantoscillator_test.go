//nolint:testpackage
package elegantoscillator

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
		{"BE1", Params{BandEdge: 1.0}, expectedBE1},
		{"BE2", Params{BandEdge: 2.0}, expectedBE2},
		{"BE3", Params{BandEdge: 3.0}, expectedBE3},
		{"BE5", Params{BandEdge: 5.0}, expectedBE5},
		{"BE8", Params{BandEdge: 8.0}, expectedBE8},
		{"BE10", Params{BandEdge: 10.0}, expectedBE10},
		{"BE15", Params{BandEdge: 15.0}, expectedBE15},
		{"BE20", Params{BandEdge: 20.0}, expectedBE20},
		{"BE20_5", Params{BandEdge: 20.5}, expectedBE20_5},
		{"BE30", Params{BandEdge: 30.0}, expectedBE30},
		{"BE50", Params{BandEdge: 50.0}, expectedBE50},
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

func sameFloatOrNaN(left, right float64) bool {
	if math.IsNaN(left) && math.IsNaN(right) {
		return true
	}
	return left == right
}

func assertStatesEqual(t *testing.T, actual, expected ElegantOscillatorState, label string) {
	t.Helper()
	if actual.AcceptedSamples != expected.AcceptedSamples ||
		!sameFloatOrNaN(actual.Price1, expected.Price1) ||
		!sameFloatOrNaN(actual.Price2, expected.Price2) ||
		actual.RmsCount != expected.RmsCount ||
		actual.RmsNext != expected.RmsNext ||
		actual.Squares != expected.Squares ||
		!sameFloatOrNaN(actual.Ifish1, expected.Ifish1) ||
		!sameFloatOrNaN(actual.Ss1, expected.Ss1) ||
		!sameFloatOrNaN(actual.Ss2, expected.Ss2) ||
		!sameFloatOrNaN(actual.Derivative, expected.Derivative) ||
		!sameFloatOrNaN(actual.Rms, expected.Rms) ||
		!sameFloatOrNaN(actual.NormalizedDerivative, expected.NormalizedDerivative) ||
		!sameFloatOrNaN(actual.InverseFisher, expected.InverseFisher) ||
		!sameFloatOrNaN(actual.SuperSmoother, expected.SuperSmoother) {
		t.Fatalf("%s: state mismatch:\ngot  %+v\nwant %+v", label, actual, expected)
	}
}

func TestElegantOscillatorReferenceFixtures(t *testing.T) {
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

			indicator, err := NewElegantOscillator(&caseCopy.params)
			if err != nil {
				t.Fatalf("NewElegantOscillator(%+v) failed: %v", caseCopy.params, err)
			}
			if indicator.WarmupBars() != 51 {
				t.Fatalf("WarmupBars() = %d, want 51", indicator.WarmupBars())
			}
			if indicator.IsPrimed() {
				t.Fatal("indicator should not be primed before receiving samples")
			}
			if !math.IsNaN(indicator.Value()) {
				t.Fatalf("initial Value() = %v, want NaN", indicator.Value())
			}

			for barIndex, price := range testInput {
				actual := indicator.Update(price)
				if barIndex < 51 {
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
					if !isFiniteFloat(actual) {
						t.Fatalf("bar %d: output %.17g is non-finite", barIndex, actual)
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

func TestElegantOscillatorMnemonicMetadataAndDescriptor(t *testing.T) {
	t.Parallel()

	if got := formatNumber(math.Copysign(0, -1)); got != "0" {
		t.Fatalf("formatNumber(-0) = %q, want %q", got, "0")
	}

	mnemonicCases := []struct {
		name   string
		params Params
		want   string
	}{
		{"all components zero", Params{BandEdge: 20.0}, "elosc(20)"},
		{"fractional bandEdge", Params{BandEdge: 20.5}, "elosc(20.5)"},
		{
			"explicit default components",
			Params{
				BandEdge:       20.0,
				BarComponent:   entities.DefaultBarComponent,
				QuoteComponent: entities.DefaultQuoteComponent,
				TradeComponent: entities.DefaultTradeComponent,
			},
			"elosc(20)",
		},
		{"only bar component set", Params{BandEdge: 30.0, BarComponent: entities.BarMedianPrice}, "elosc(30, hl/2)"},
		{"only quote component set", Params{BandEdge: 30.0, QuoteComponent: entities.QuoteBidPrice}, "elosc(30, b)"},
		{"only trade component set", Params{BandEdge: 30.0, TradeComponent: entities.TradeVolume}, "elosc(30, v)"},
		{
			"bar and quote components set",
			Params{BandEdge: 30.0, BarComponent: entities.BarOpenPrice, QuoteComponent: entities.QuoteBidPrice},
			"elosc(30, o, b)",
		},
		{
			"bar and trade components set",
			Params{BandEdge: 30.0, BarComponent: entities.BarHighPrice, TradeComponent: entities.TradeVolume},
			"elosc(30, h, v)",
		},
		{
			"quote and trade components set",
			Params{BandEdge: 30.0, QuoteComponent: entities.QuoteAskPrice, TradeComponent: entities.TradeVolume},
			"elosc(30, a, v)",
		},
		{
			"all three components set",
			Params{
				BandEdge:       30.0,
				BarComponent:   entities.BarAveragePrice,
				QuoteComponent: entities.QuoteAskPrice,
				TradeComponent: entities.TradeVolume,
			},
			"elosc(30, ohlc/4, a, v)",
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

	indicator, err := NewElegantOscillatorDefault()
	if err != nil {
		t.Fatalf("NewElegantOscillatorDefault failed: %v", err)
	}
	if indicator.BandEdge() != 20.0 {
		t.Fatalf("BandEdge() = %v, want 20.0", indicator.BandEdge())
	}

	meta := indicator.Metadata()
	if meta.Identifier != core.ElegantOscillator {
		t.Fatalf("Metadata().Identifier = %v, want %v", meta.Identifier, core.ElegantOscillator)
	}
	if meta.Mnemonic != "elosc(20)" {
		t.Fatalf("Metadata().Mnemonic = %q, want %q", meta.Mnemonic, "elosc(20)")
	}
	if meta.Description != "Elegant Oscillator elosc(20)" {
		t.Fatalf("Metadata().Description = %q, want %q", meta.Description, "Elegant Oscillator elosc(20)")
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
	if meta.Outputs[0].Mnemonic != "elosc(20)" {
		t.Fatalf("Outputs[0].Mnemonic = %q, want %q", meta.Outputs[0].Mnemonic, "elosc(20)")
	}

	descriptor, found := core.DescriptorOf(core.ElegantOscillator)
	if !found {
		t.Fatal("DescriptorOf(core.ElegantOscillator) not found")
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
	if descriptor.Outputs[0].Role != core.Oscillator {
		t.Fatalf("descriptor.Outputs[0].Role = %v, want %v", descriptor.Outputs[0].Role, core.Oscillator)
	}
	if descriptor.Outputs[0].Pane != core.Own {
		t.Fatalf("descriptor.Outputs[0].Pane = %v, want %v", descriptor.Outputs[0].Pane, core.Own)
	}
}

func TestElegantOscillatorEntityAdapters(t *testing.T) {
	t.Parallel()

	viaBar, err := NewElegantOscillator(&Params{BandEdge: 20.0, BarComponent: entities.BarOpenPrice})
	if err != nil {
		t.Fatalf("NewElegantOscillator(viaBar) failed: %v", err)
	}
	viaScalar, err := NewElegantOscillatorDefault()
	if err != nil {
		t.Fatalf("NewElegantOscillatorDefault failed: %v", err)
	}
	viaScalarInterface, err := NewElegantOscillatorDefault()
	if err != nil {
		t.Fatalf("NewElegantOscillatorDefault(interface) failed: %v", err)
	}
	viaQuote, err := NewElegantOscillator(&Params{BandEdge: 20.0, QuoteComponent: entities.QuoteMidPrice})
	if err != nil {
		t.Fatalf("NewElegantOscillator(viaQuote) failed: %v", err)
	}
	viaTrade, err := NewElegantOscillator(&Params{BandEdge: 20.0, TradeComponent: entities.TradePrice})
	if err != nil {
		t.Fatalf("NewElegantOscillator(viaTrade) failed: %v", err)
	}

	baseTime := time.Date(2026, time.January, 1, 0, 0, 0, 0, time.UTC)
	for barIndex := 0; barIndex < 80; barIndex++ {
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

func TestElegantOscillatorInvariantsNaNOverflowAndReset(t *testing.T) {
	t.Parallel()

	angle := math.Sqrt(2.0) * math.Pi / 20.0
	a1 := math.Exp(-angle)
	c2 := 2.0 * a1 * math.Cos(angle)
	c3 := -a1 * a1
	c1 := 1.0 - c2 - c3

	indicator, err := NewElegantOscillatorDefault()
	if err != nil {
		t.Fatalf("NewElegantOscillatorDefault failed: %v", err)
	}
	for barIndex, price := range testInput {
		out := indicator.Update(price)
		state := indicator.State()
		if barIndex < 2 {
			if !math.IsNaN(state.Derivative) {
				t.Fatalf("bar %d: Derivative = %v, want NaN", barIndex, state.Derivative)
			}
		} else {
			assertCloseOrNaN(t, state.Derivative, testInput[barIndex]-testInput[barIndex-2], exactTolerance, "derivative")
		}
		if barIndex < 51 {
			if !math.IsNaN(out) {
				t.Fatalf("bar %d: got %v, want NaN", barIndex, out)
			}
			if state.InverseFisher != 0.0 || state.SuperSmoother != 0.0 {
				t.Fatalf("bar %d: non-zero unprimed stage state %+v", barIndex, state)
			}
		} else {
			if barIndex == 51 {
				assertCloseOrNaN(t, out, c1*state.InverseFisher/2.0, exactTolerance, "bar 51 smoother")
			}
			if math.Abs(state.NormalizedDerivative) > math.Sqrt(50.0)+1e-14 {
				t.Fatalf("bar %d: |normalized| = %.17g exceeds sqrt(50)", barIndex, state.NormalizedDerivative)
			}
			assertCloseOrNaN(t, state.InverseFisher, math.Tanh(state.NormalizedDerivative), 1e-14, "tanh identity")
		}
	}

	flatInd, _ := NewElegantOscillatorDefault()
	for step := 0; step < 120; step++ {
		out := flatInd.Update(100.0)
		if step < 51 {
			if !math.IsNaN(out) {
				t.Fatalf("step %d: got %v, want NaN", step, out)
			}
		} else if out != 0.0 {
			t.Fatalf("step %d: flat input got %v, want 0", step, out)
		}
	}

	for step := 0; step < 52; step++ {
		indicator.Update(testInput[len(testInput)-1])
	}
	if indicator.State().Rms != 0.0 || indicator.State().NormalizedDerivative != 0.0 || indicator.State().InverseFisher != 0.0 {
		t.Fatalf("expected zeroed RMS/normalized/ifish after flat tail, got %+v", indicator.State())
	}
	priorSs1 := indicator.State().Ss1
	priorSs2 := indicator.State().Ss2
	decayed := indicator.Update(testInput[len(testInput)-1])
	assertCloseOrNaN(t, decayed, c2*priorSs1+c3*priorSs2, exactTolerance, "flat decay")

	baseInd, _ := NewElegantOscillatorDefault()
	shiftedInd, _ := NewElegantOscillatorDefault()
	scaledInd, _ := NewElegantOscillatorDefault()
	negatedInd, _ := NewElegantOscillatorDefault()
	for barIndex, price := range testInput {
		baseOut := baseInd.Update(price)
		shiftedOut := shiftedInd.Update(price + 128.0)
		scaledOut := scaledInd.Update(8.0 * price)
		negatedOut := negatedInd.Update(-price)
		assertCloseOrNaN(t, shiftedOut, baseOut, 1e-11, fmt.Sprintf("shift[%d]", barIndex))
		assertCloseOrNaN(t, scaledOut, baseOut, 1e-11, fmt.Sprintf("scale[%d]", barIndex))
		assertCloseOrNaN(t, negatedOut, -baseOut, exactTolerance, fmt.Sprintf("negated[%d]", barIndex))
	}

	subject, _ := NewElegantOscillatorDefault()
	clean, _ := NewElegantOscillatorDefault()
	for barIndex := 0; barIndex < 80; barIndex++ {
		if barIndex == 0 || barIndex == 2 || barIndex == 51 || barIndex == 60 {
			beforeState := subject.State()
			nanOut := subject.Update(math.NaN())
			if !math.IsNaN(nanOut) {
				t.Fatalf("NaN update returned %v, want NaN", nanOut)
			}
			assertStatesEqual(t, subject.State(), beforeState, "NaN skip")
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
	assertStatesEqual(t, subject.State(), snapshot, "+Inf rollback")
	if _, err := subject.TryUpdate(math.Inf(-1)); err == nil {
		t.Fatal("expected error on -Inf sample")
	}
	assertStatesEqual(t, subject.State(), snapshot, "-Inf rollback")

	diffOverflow, _ := NewElegantOscillatorDefault()
	diffOverflow.Update(1e308)
	diffOverflow.Update(0.0)
	diffBefore := diffOverflow.State()
	if _, err := diffOverflow.TryUpdate(-1e308); err == nil {
		t.Fatal("expected error on two-bar difference overflow")
	}
	assertStatesEqual(t, diffOverflow.State(), diffBefore, "diff overflow rollback")

	squareOverflow, _ := NewElegantOscillatorDefault()
	squareOverflow.Update(1e200)
	squareOverflow.Update(0.0)
	squareBefore := squareOverflow.State()
	if _, err := squareOverflow.TryUpdate(0.0); err == nil {
		t.Fatal("expected error on squared difference overflow")
	}
	assertStatesEqual(t, squareOverflow.State(), squareBefore, "square overflow rollback")

	subject.Reset()
	fresh, _ := NewElegantOscillatorDefault()
	assertStatesEqual(t, subject.State(), fresh.State(), "reset state")
	if subject.IsPrimed() || !math.IsNaN(subject.Value()) {
		t.Fatal("reset indicator should be unprimed with NaN value")
	}
	for barIndex := 0; barIndex < 60; barIndex++ {
		assertCloseOrNaN(
			t,
			subject.Update(testInput[barIndex]),
			fresh.Update(testInput[barIndex]),
			exactTolerance,
			fmt.Sprintf("resetReplay[%d]", barIndex),
		)
	}

	invalidParams := []Params{
		{BandEdge: 0.0},
		{BandEdge: 0.999999},
		{BandEdge: -10.0},
		{BandEdge: math.NaN()},
		{BandEdge: math.Inf(1)},
		{BandEdge: math.Inf(-1)},
		{BandEdge: 20.0, BarComponent: entities.BarComponent(99)},
		{BandEdge: 20.0, QuoteComponent: entities.QuoteComponent(99)},
		{BandEdge: 20.0, TradeComponent: entities.TradeComponent(99)},
	}
	for _, badCase := range invalidParams {
		if _, err := NewElegantOscillator(&badCase); err == nil {
			t.Fatalf("expected error for invalid params %+v", badCase)
		}
	}
}
