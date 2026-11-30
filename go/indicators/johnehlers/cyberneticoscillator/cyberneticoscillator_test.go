//nolint:testpackage
package cyberneticoscillator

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
		{"HP30_LP20", Params{HighpassLength: 30.0, LowpassLength: 20.0}, expectedHP30_LP20},
		{"HP250_LP20", Params{HighpassLength: 250.0, LowpassLength: 20.0}, expectedHP250_LP20},
		{"HP55_LP20", Params{HighpassLength: 55.0, LowpassLength: 20.0}, expectedHP55_LP20},
		{"HP156_LP20", Params{HighpassLength: 156.0, LowpassLength: 20.0}, expectedHP156_LP20},
		{"HP1_LP1", Params{HighpassLength: 1.0, LowpassLength: 1.0}, expectedHP1_LP1},
		{"HP3_LP2", Params{HighpassLength: 3.0, LowpassLength: 2.0}, expectedHP3_LP2},
		{"HP12_LP8", Params{HighpassLength: 12.0, LowpassLength: 8.0}, expectedHP12_LP8},
		{"HP15_LP10", Params{HighpassLength: 15.0, LowpassLength: 10.0}, expectedHP15_LP10},
		{"HP20_LP14", Params{HighpassLength: 20.0, LowpassLength: 14.0}, expectedHP20_LP14},
		{"HP28_LP20", Params{HighpassLength: 28.0, LowpassLength: 20.0}, expectedHP28_LP20},
		{"HP30_5_LP20", Params{HighpassLength: 30.5, LowpassLength: 20.0}, expectedHP30_5_LP20},
		{"HP30_LP20_5", Params{HighpassLength: 30.0, LowpassLength: 20.5}, expectedHP30_LP20_5},
		{"HP60_LP40", Params{HighpassLength: 60.0, LowpassLength: 40.0}, expectedHP60_LP40},
		{"HP150_LP100", Params{HighpassLength: 150.0, LowpassLength: 100.0}, expectedHP150_LP100},
		{"HP252_LP180", Params{HighpassLength: 252.0, LowpassLength: 180.0}, expectedHP252_LP180},
		{"HP500_LP20", Params{HighpassLength: 500.0, LowpassLength: 20.0}, expectedHP500_LP20},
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

func assertStatesEqual(t *testing.T, actual, expected CyberneticOscillatorState, label string) {
	t.Helper()
	if actual.AcceptedSamples != expected.AcceptedSamples ||
		!sameFloatOrNaN(actual.Price1, expected.Price1) ||
		!sameFloatOrNaN(actual.Price2, expected.Price2) ||
		!sameFloatOrNaN(actual.Hp1, expected.Hp1) ||
		!sameFloatOrNaN(actual.Hp2, expected.Hp2) ||
		!sameFloatOrNaN(actual.Lp1, expected.Lp1) ||
		!sameFloatOrNaN(actual.Lp2, expected.Lp2) ||
		actual.RmsCount != expected.RmsCount ||
		actual.RmsNext != expected.RmsNext ||
		actual.Squares != expected.Squares ||
		!sameFloatOrNaN(actual.RmsState, expected.RmsState) ||
		!sameFloatOrNaN(actual.OutputState, expected.OutputState) ||
		!sameFloatOrNaN(actual.Highpass, expected.Highpass) ||
		!sameFloatOrNaN(actual.Smoothed, expected.Smoothed) ||
		!sameFloatOrNaN(actual.Rms, expected.Rms) {
		t.Fatalf("%s: state mismatch:\ngot  %+v\nwant %+v", label, actual, expected)
	}
}

func TestCyberneticOscillatorReferenceFixtures(t *testing.T) {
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

			indicator, err := NewCyberneticOscillator(&caseCopy.params)
			if err != nil {
				t.Fatalf("NewCyberneticOscillator(%+v) failed: %v", caseCopy.params, err)
			}
			if indicator.WarmupBars() != 99 {
				t.Fatalf("WarmupBars() = %d, want 99", indicator.WarmupBars())
			}
			if indicator.IsPrimed() {
				t.Fatal("indicator should not be primed before receiving samples")
			}
			if !math.IsNaN(indicator.Value()) {
				t.Fatalf("initial Value() = %v, want NaN", indicator.Value())
			}
			if !math.IsNaN(indicator.Rms()) {
				t.Fatalf("initial Rms() = %v, want NaN", indicator.Rms())
			}

			for barIndex, price := range testInput {
				actual := indicator.Update(price)
				if indicator.SamplesSeen() != barIndex+1 {
					t.Fatalf("bar %d: SamplesSeen() = %d, want %d", barIndex, indicator.SamplesSeen(), barIndex+1)
				}
				if barIndex < 3 {
					if indicator.Highpass() != 0.0 || indicator.Smoothed() != 0.0 {
						t.Fatalf("bar %d: startup stage outputs = (%v, %v), want (0, 0)", barIndex, indicator.Highpass(), indicator.Smoothed())
					}
				}
				if barIndex < 99 {
					if indicator.IsPrimed() {
						t.Fatalf("bar %d: expected unprimed", barIndex)
					}
					if !math.IsNaN(actual) || !math.IsNaN(indicator.Value()) || !math.IsNaN(indicator.Rms()) {
						t.Fatalf("bar %d: expected NaN during warmup, got %v", barIndex, actual)
					}
				} else {
					if !indicator.IsPrimed() {
						t.Fatalf("bar %d: expected primed", barIndex)
					}
					if math.IsNaN(actual) || math.IsInf(actual, 0) {
						t.Fatalf("bar %d: expected finite output once primed, got %v", barIndex, actual)
					}
				}

				assertCloseOrNaN(t, actual, caseCopy.expected[barIndex], fixtureTolerance, fmt.Sprintf("%s[%d]", caseCopy.name, barIndex))
				assertCloseOrNaN(t, indicator.Value(), caseCopy.expected[barIndex], fixtureTolerance, fmt.Sprintf("%s.Value[%d]", caseCopy.name, barIndex))
			}
		})
	}
}

func TestCyberneticOscillatorMnemonicsMetadataAndDescriptor(t *testing.T) {
	t.Parallel()

	if got := formatNumber(math.Copysign(0.0, -1.0)); got != "0" {
		t.Fatalf("formatNumber(-0.0) = %q, want %q", got, "0")
	}

	mnemonicCases := []struct {
		name   string
		params Params
		want   string
	}{
		{"default params", *DefaultParams(), "cyosc(30, 20)"},
		{
			"explicit default components omitted",
			Params{
				HighpassLength: 30.0,
				LowpassLength:  20.0,
				BarComponent:   entities.DefaultBarComponent,
				QuoteComponent: entities.DefaultQuoteComponent,
				TradeComponent: entities.DefaultTradeComponent,
			},
			"cyosc(30, 20)",
		},
		{
			"fractional periods",
			Params{HighpassLength: 30.5, LowpassLength: 20.5},
			"cyosc(30.5, 20.5)",
		},
		{
			"bar component only",
			Params{HighpassLength: 30.0, LowpassLength: 20.0, BarComponent: entities.BarMedianPrice},
			"cyosc(30, 20, hl/2)",
		},
		{
			"quote component only",
			Params{HighpassLength: 30.0, LowpassLength: 20.0, QuoteComponent: entities.QuoteBidPrice},
			"cyosc(30, 20, b)",
		},
		{
			"trade component only",
			Params{HighpassLength: 30.0, LowpassLength: 20.0, TradeComponent: entities.TradeVolume},
			"cyosc(30, 20, v)",
		},
		{
			"bar and quote components set",
			Params{HighpassLength: 55.0, LowpassLength: 20.0, BarComponent: entities.BarOpenPrice, QuoteComponent: entities.QuoteBidPrice},
			"cyosc(55, 20, o, b)",
		},
		{
			"bar and trade components set",
			Params{HighpassLength: 55.0, LowpassLength: 20.0, BarComponent: entities.BarHighPrice, TradeComponent: entities.TradeVolume},
			"cyosc(55, 20, h, v)",
		},
		{
			"quote and trade components set",
			Params{HighpassLength: 55.0, LowpassLength: 20.0, QuoteComponent: entities.QuoteAskPrice, TradeComponent: entities.TradeVolume},
			"cyosc(55, 20, a, v)",
		},
		{
			"all three components set",
			Params{
				HighpassLength: 55.0,
				LowpassLength:  20.0,
				BarComponent:   entities.BarAveragePrice,
				QuoteComponent: entities.QuoteAskPrice,
				TradeComponent: entities.TradeVolume,
			},
			"cyosc(55, 20, ohlc/4, a, v)",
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

	indicator, err := NewCyberneticOscillatorDefault()
	if err != nil {
		t.Fatalf("NewCyberneticOscillatorDefault failed: %v", err)
	}
	if indicator.HighpassLength() != 30.0 || indicator.LowpassLength() != 20.0 {
		t.Fatalf("periods = (%v, %v), want (30, 20)", indicator.HighpassLength(), indicator.LowpassLength())
	}

	meta := indicator.Metadata()
	if meta.Identifier != core.CyberneticOscillator {
		t.Fatalf("Metadata().Identifier = %v, want %v", meta.Identifier, core.CyberneticOscillator)
	}
	if meta.Mnemonic != "cyosc(30, 20)" {
		t.Fatalf("Metadata().Mnemonic = %q, want %q", meta.Mnemonic, "cyosc(30, 20)")
	}
	if meta.Description != "Cybernetic Oscillator cyosc(30, 20)" {
		t.Fatalf("Metadata().Description = %q, want %q", meta.Description, "Cybernetic Oscillator cyosc(30, 20)")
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
	if meta.Outputs[0].Mnemonic != "cyosc(30, 20)" {
		t.Fatalf("Outputs[0].Mnemonic = %q, want %q", meta.Outputs[0].Mnemonic, "cyosc(30, 20)")
	}

	descriptor, found := core.DescriptorOf(core.CyberneticOscillator)
	if !found {
		t.Fatal("DescriptorOf(core.CyberneticOscillator) not found")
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

func TestCyberneticOscillatorEntityAdapters(t *testing.T) {
	t.Parallel()

	viaBar, err := NewCyberneticOscillator(&Params{
		HighpassLength: 30.0,
		LowpassLength:  20.0,
		BarComponent:   entities.BarOpenPrice,
	})
	if err != nil {
		t.Fatalf("NewCyberneticOscillator(viaBar) failed: %v", err)
	}
	viaScalar, err := NewCyberneticOscillatorDefault()
	if err != nil {
		t.Fatalf("NewCyberneticOscillatorDefault failed: %v", err)
	}
	viaScalarInterface, err := NewCyberneticOscillatorDefault()
	if err != nil {
		t.Fatalf("NewCyberneticOscillatorDefault(interface) failed: %v", err)
	}
	viaQuote, err := NewCyberneticOscillator(&Params{
		HighpassLength: 30.0,
		LowpassLength:  20.0,
		QuoteComponent: entities.QuoteMidPrice,
	})
	if err != nil {
		t.Fatalf("NewCyberneticOscillator(viaQuote) failed: %v", err)
	}
	viaTrade, err := NewCyberneticOscillator(&Params{
		HighpassLength: 30.0,
		LowpassLength:  20.0,
		TradeComponent: entities.TradePrice,
	})
	if err != nil {
		t.Fatalf("NewCyberneticOscillator(viaTrade) failed: %v", err)
	}

	baseTime := time.Date(2026, time.January, 1, 0, 0, 0, 0, time.UTC)
	for barIndex := 0; barIndex < 140; barIndex++ {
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

func TestCyberneticOscillatorInvariantsNaNOverflowAndReset(t *testing.T) {
	t.Parallel()

	flatInd, _ := NewCyberneticOscillatorDefault()
	for step := 0; step < 120; step++ {
		out := flatInd.Update(100.0)
		if step < 99 {
			if !math.IsNaN(out) {
				t.Fatalf("step %d: expected NaN during warmup, got %v", step, out)
			}
		} else if out != 0.0 || flatInd.Rms() != 0.0 {
			t.Fatalf("step %d: flat input got (%v, rms=%v), want (0, 0)", step, out, flatInd.Rms())
		}
	}

	baseInd, _ := NewCyberneticOscillatorDefault()
	shiftedInd, _ := NewCyberneticOscillatorDefault()
	scaledInd, _ := NewCyberneticOscillatorDefault()
	negatedInd, _ := NewCyberneticOscillatorDefault()
	for barIndex, price := range testInput {
		baseOut := baseInd.Update(price)
		shiftedOut := shiftedInd.Update(price + 128.0)
		scaledOut := scaledInd.Update(8.0 * price)
		negatedOut := negatedInd.Update(-price)
		assertCloseOrNaN(t, shiftedOut, baseOut, 1e-10, fmt.Sprintf("shift[%d]", barIndex))
		assertCloseOrNaN(t, scaledOut, baseOut, 1e-11, fmt.Sprintf("scale[%d]", barIndex))
		assertCloseOrNaN(t, negatedOut, -baseOut, exactTolerance, fmt.Sprintf("negated[%d]", barIndex))
	}

	subject, _ := NewCyberneticOscillatorDefault()
	clean, _ := NewCyberneticOscillatorDefault()
	for barIndex := 0; barIndex < 120; barIndex++ {
		if barIndex == 0 || barIndex == 2 || barIndex == 50 || barIndex == 99 || barIndex == 105 {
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

	hpOverflow, _ := NewCyberneticOscillatorDefault()
	hpOverflow.Update(0.0)
	hpOverflow.Update(0.0)
	hpOverflow.Update(-1e308)
	hpBefore := hpOverflow.State()
	if _, err := hpOverflow.TryUpdate(1e308); err == nil {
		t.Fatal("expected error on highpass difference overflow")
	}
	assertStatesEqual(t, hpOverflow.State(), hpBefore, "highpass overflow rollback")

	squareOverflow, _ := NewCyberneticOscillatorDefault()
	squareOverflow.Update(0.0)
	squareOverflow.Update(0.0)
	squareOverflow.Update(0.0)
	squareBefore := squareOverflow.State()
	if _, err := squareOverflow.TryUpdate(1e200); err == nil {
		t.Fatal("expected error on squared SuperSmoother overflow")
	}
	assertStatesEqual(t, squareOverflow.State(), squareBefore, "square overflow rollback")

	subject.Reset()
	fresh, _ := NewCyberneticOscillatorDefault()
	assertStatesEqual(t, subject.State(), fresh.State(), "reset state")
	if subject.IsPrimed() || !math.IsNaN(subject.Value()) {
		t.Fatal("reset indicator should be unprimed with NaN value")
	}
	for barIndex := 0; barIndex < 110; barIndex++ {
		assertCloseOrNaN(
			t,
			subject.Update(testInput[barIndex]),
			fresh.Update(testInput[barIndex]),
			exactTolerance,
			fmt.Sprintf("resetReplay[%d]", barIndex),
		)
	}

	invalidParams := []Params{
		{HighpassLength: 0.0, LowpassLength: 20.0},
		{HighpassLength: 0.999999, LowpassLength: 20.0},
		{HighpassLength: -10.0, LowpassLength: 20.0},
		{HighpassLength: math.NaN(), LowpassLength: 20.0},
		{HighpassLength: math.Inf(1), LowpassLength: 20.0},
		{HighpassLength: math.Inf(-1), LowpassLength: 20.0},
		{HighpassLength: 30.0, LowpassLength: 0.0},
		{HighpassLength: 30.0, LowpassLength: 0.999999},
		{HighpassLength: 30.0, LowpassLength: -5.0},
		{HighpassLength: 30.0, LowpassLength: math.NaN()},
		{HighpassLength: 30.0, LowpassLength: math.Inf(1)},
		{HighpassLength: 30.0, LowpassLength: 20.0, BarComponent: entities.BarComponent(99)},
		{HighpassLength: 30.0, LowpassLength: 20.0, QuoteComponent: entities.QuoteComponent(99)},
		{HighpassLength: 30.0, LowpassLength: 20.0, TradeComponent: entities.TradeComponent(99)},
	}
	for _, badCase := range invalidParams {
		if _, err := NewCyberneticOscillator(&badCase); err == nil {
			t.Fatalf("expected error for invalid params %+v", badCase)
		}
	}
}
