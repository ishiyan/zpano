//nolint:testpackage
package laguerreoscillator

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
		{"L40_G0_8", Params{Length: 40.0, Gamma: 0.8}, expectedL40_G0_8},
		{"L30_G0_5", Params{Length: 30.0, Gamma: 0.5}, expectedL30_G0_5},
		{"L30_G0_8", Params{Length: 30.0, Gamma: 0.8}, expectedL30_G0_8},
		{"L60_G0_2", Params{Length: 60.0, Gamma: 0.2}, expectedL60_G0_2},
		{"L20_G0_8", Params{Length: 20.0, Gamma: 0.8}, expectedL20_G0_8},
		{"L1_G0", Params{Length: 1.0, Gamma: 0.0}, expectedL1_G0},
		{"L2_G0_2", Params{Length: 2.0, Gamma: 0.2}, expectedL2_G0_2},
		{"L5_G0_5", Params{Length: 5.0, Gamma: 0.5}, expectedL5_G0_5},
		{"L10_G0_8", Params{Length: 10.0, Gamma: 0.8}, expectedL10_G0_8},
		{"L20_G0", Params{Length: 20.0, Gamma: 0.0}, expectedL20_G0},
		{"L20_G0_2", Params{Length: 20.0, Gamma: 0.2}, expectedL20_G0_2},
		{"L20_G0_5", Params{Length: 20.0, Gamma: 0.5}, expectedL20_G0_5},
		{"L20_G0_95", Params{Length: 20.0, Gamma: 0.95}, expectedL20_G0_95},
		{"L20_G0_99", Params{Length: 20.0, Gamma: 0.99}, expectedL20_G0_99},
		{"L20_5_G0_8", Params{Length: 20.5, Gamma: 0.8}, expectedL20_5_G0_8},
		{"L252_G0_8", Params{Length: 252.0, Gamma: 0.8}, expectedL252_G0_8},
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

func assertStatesEqual(t *testing.T, actual, expected LaguerreOscillatorState, label string) {
	t.Helper()
	if actual.AcceptedSamples != expected.AcceptedSamples ||
		!sameFloatOrNaN(actual.Price1, expected.Price1) ||
		!sameFloatOrNaN(actual.Price2, expected.Price2) ||
		!sameFloatOrNaN(actual.Output1, expected.Output1) ||
		!sameFloatOrNaN(actual.Output2, expected.Output2) ||
		!sameFloatOrNaN(actual.L0, expected.L0) ||
		!sameFloatOrNaN(actual.L1, expected.L1) ||
		!sameFloatOrNaN(actual.Signal, expected.Signal) ||
		actual.RmsCount != expected.RmsCount ||
		actual.RmsNext != expected.RmsNext ||
		actual.Squares != expected.Squares ||
		!sameFloatOrNaN(actual.RmsState, expected.RmsState) ||
		!sameFloatOrNaN(actual.OutputState, expected.OutputState) ||
		!sameFloatOrNaN(actual.Rms, expected.Rms) {
		t.Fatalf("%s: state mismatch:\ngot  %+v\nwant %+v", label, actual, expected)
	}
}

func TestLaguerreOscillatorReferenceFixtures(t *testing.T) {
	t.Parallel()

	if len(testInput) != 252 || len(testHigh) != 252 || len(testLow) != 252 || len(testOpen) != 252 {
		t.Fatalf("unexpected test input lengths: %d %d %d %d", len(testInput), len(testHigh), len(testLow), len(testOpen))
	}

	for _, reference := range allReferenceCases() {
		caseCopy := reference
		t.Run(caseCopy.name, func(t *testing.T) {
			t.Parallel()

			if len(caseCopy.expected) != 252 {
				t.Fatalf("len(expected) = %d, want 252", len(caseCopy.expected))
			}

			indicator, err := NewLaguerreOscillator(&caseCopy.params)
			if err != nil {
				t.Fatalf("NewLaguerreOscillator(%+v) failed: %v", caseCopy.params, err)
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
				if barIndex < 3 && indicator.L0() != price {
					t.Fatalf("bar %d: L0() = %v, want %v", barIndex, indicator.L0(), price)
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

	defaultIndicator, err := NewLaguerreOscillatorDefault()
	if err != nil {
		t.Fatalf("NewLaguerreOscillatorDefault failed: %v", err)
	}
	for barIndex, price := range testInput {
		assertCloseOrNaN(t, defaultIndicator.Update(price), expectedL30_G0_5[barIndex], fixtureTolerance, fmt.Sprintf("default[%d]", barIndex))
	}
}

func TestLaguerreOscillatorMnemonicsMetadataAndDescriptor(t *testing.T) {
	t.Parallel()

	if got := formatNumber(math.Copysign(0.0, -1.0)); got != "0" {
		t.Fatalf("formatNumber(-0.0) = %q, want %q", got, "0")
	}

	mnemonicTests := []struct {
		name   string
		params Params
		want   string
	}{
		{"all_components_zero", Params{Length: 30, Gamma: 0.5}, "lgosc(30, 0.5)"},
		{"explicit_defaults", Params{Length: 30, Gamma: math.Copysign(0.0, -1.0), BarComponent: entities.BarClosePrice, QuoteComponent: entities.QuoteMidPrice, TradeComponent: entities.TradePrice}, "lgosc(30, 0)"},
		{"bar_only", Params{Length: 20.5, Gamma: 0.8, BarComponent: entities.BarMedianPrice}, "lgosc(20.5, 0.8, hl/2)"},
		{"quote_only", Params{Length: 30, Gamma: 0.5, QuoteComponent: entities.QuoteBidPrice}, "lgosc(30, 0.5, b)"},
		{"trade_only", Params{Length: 30, Gamma: 0.5, TradeComponent: entities.TradeVolume}, "lgosc(30, 0.5, v)"},
		{"bar_and_quote", Params{Length: 40, Gamma: 0.8, BarComponent: entities.BarOpenPrice, QuoteComponent: entities.QuoteAskPrice}, "lgosc(40, 0.8, o, a)"},
		{"bar_and_trade", Params{Length: 40, Gamma: 0.8, BarComponent: entities.BarHighPrice, TradeComponent: entities.TradeVolume}, "lgosc(40, 0.8, h, v)"},
		{"quote_and_trade", Params{Length: 40, Gamma: 0.8, QuoteComponent: entities.QuoteWeightedPrice, TradeComponent: entities.TradeVolume}, "lgosc(40, 0.8, (bbs+aas)/(bs+as), v)"},
	}

	for _, testCase := range mnemonicTests {
		caseCopy := testCase
		t.Run(caseCopy.name, func(t *testing.T) {
			t.Parallel()
			if got := caseCopy.params.Mnemonic(); got != caseCopy.want {
				t.Fatalf("Mnemonic() = %q, want %q", got, caseCopy.want)
			}
		})
	}

	indicator, err := NewLaguerreOscillator(nil)
	if err != nil {
		t.Fatalf("NewLaguerreOscillator(nil) failed: %v", err)
	}
	meta := indicator.Metadata()
	if meta.Identifier != core.LaguerreOscillator {
		t.Fatalf("meta.Identifier = %v, want %v", meta.Identifier, core.LaguerreOscillator)
	}
	if meta.Mnemonic != "lgosc(30, 0.5)" {
		t.Fatalf("meta.Mnemonic = %q, want %q", meta.Mnemonic, "lgosc(30, 0.5)")
	}
	if meta.Description != "Laguerre Oscillator lgosc(30, 0.5)" {
		t.Fatalf("meta.Description = %q, want %q", meta.Description, "Laguerre Oscillator lgosc(30, 0.5)")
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
	if meta.Outputs[0].Mnemonic != "lgosc(30, 0.5)" {
		t.Fatalf("Outputs[0].Mnemonic = %q, want %q", meta.Outputs[0].Mnemonic, "lgosc(30, 0.5)")
	}
	if meta.Outputs[0].Description != "Laguerre Oscillator lgosc(30, 0.5)" {
		t.Fatalf("Outputs[0].Description = %q, want %q", meta.Outputs[0].Description, "Laguerre Oscillator lgosc(30, 0.5)")
	}

	descriptor, found := core.DescriptorOf(core.LaguerreOscillator)
	if !found {
		t.Fatal("missing descriptor for LaguerreOscillator")
	}
	if descriptor.Family != "John Ehlers" || descriptor.Adaptivity != core.Static || descriptor.InputRequirement != core.ScalarInput || descriptor.VolumeUsage != core.NoVolume {
		t.Fatalf("unexpected descriptor header: %+v", descriptor)
	}
	if len(descriptor.Outputs) != 1 || descriptor.Outputs[0].Role != core.Oscillator || descriptor.Outputs[0].Pane != core.Own {
		t.Fatalf("unexpected descriptor outputs: %+v", descriptor.Outputs)
	}
}

func TestLaguerreOscillatorInvariantsEntitiesAndValidation(t *testing.T) {
	t.Parallel()

	zeroGamma, err := NewLaguerreOscillator(&Params{Length: 20.0, Gamma: 0.0})
	if err != nil {
		t.Fatalf("NewLaguerreOscillator failed: %v", err)
	}
	previousL0 := 0.0
	for barIndex, price := range testInput[:30] {
		zeroGamma.Update(price)
		assertCloseOrNaN(t, zeroGamma.L1(), previousL0, exactTolerance, fmt.Sprintf("l1[%d]", barIndex))
		assertCloseOrNaN(t, zeroGamma.Signal(), zeroGamma.L0()-previousL0, exactTolerance, fmt.Sprintf("signal[%d]", barIndex))
		previousL0 = zeroGamma.L0()
	}

	zeroStream, _ := NewLaguerreOscillatorDefault()
	for barIndex := 0; barIndex < 105; barIndex++ {
		zeroValue := zeroStream.Update(0.0)
		if barIndex < 99 {
			if !math.IsNaN(zeroValue) {
				t.Fatalf("bar %d: expected NaN, got %v", barIndex, zeroValue)
			}
		} else if zeroValue != 0.0 || zeroStream.Rms() != 0.0 {
			t.Fatalf("bar %d: expected (0, 0), got (%v, %v)", barIndex, zeroValue, zeroStream.Rms())
		}
	}

	retainedRms, _ := NewLaguerreOscillator(&Params{Length: 10.0, Gamma: 0.0})
	for barIndex := 0; barIndex < 100; barIndex++ {
		retainedRms.Update(50.0)
	}
	priorNonzeroRms := retainedRms.Rms()
	assertCloseOrNaN(t, priorNonzeroRms, 5.0, exactTolerance, "priorNonzeroRms")
	for barIndex := 0; barIndex < 25; barIndex++ {
		retainedRms.Update(50.0)
	}
	if retainedRms.Rms() != priorNonzeroRms || retainedRms.Value() != 0.0 {
		t.Fatalf("expected retained RMS %v and value 0, got (%v, %v)", priorNonzeroRms, retainedRms.Rms(), retainedRms.Value())
	}

	startTime := time.Date(2025, time.July, 1, 0, 0, 0, 0, time.UTC)
	entityIndicator, err := NewLaguerreOscillator(&Params{
		Length:         20.0,
		Gamma:          0.8,
		BarComponent:   entities.BarTypicalPrice,
		QuoteComponent: entities.QuoteMidPrice,
		TradeComponent: entities.TradePrice,
	})
	if err != nil {
		t.Fatalf("entityIndicator init failed: %v", err)
	}
	scalarRef, _ := NewLaguerreOscillator(&Params{Length: 20.0, Gamma: 0.8})

	for barIndex := 0; barIndex < 120; barIndex++ {
		stamp := startTime.Add(time.Duration(barIndex) * time.Minute)
		barSample := entities.Bar{
			Time:   stamp,
			Open:   testOpen[barIndex],
			High:   testHigh[barIndex],
			Low:    testLow[barIndex],
			Close:  testInput[barIndex],
			Volume: 1000.0,
		}
		typicalPrice := barSample.Typical()
		expectedVal := scalarRef.Update(typicalPrice)

		var output core.Output
		switch barIndex % 4 {
		case 0:
			output = entityIndicator.UpdateBar(&barSample)
		case 1:
			output = entityIndicator.UpdateScalar(&entities.Scalar{Time: stamp, Value: typicalPrice})
		case 2:
			output = entityIndicator.UpdateQuote(&entities.Quote{
				Time:    stamp,
				Bid:     typicalPrice - 0.25,
				Ask:     typicalPrice + 0.25,
				BidSize: 10.0,
				AskSize: 10.0,
			})
		default:
			output = entityIndicator.UpdateTrade(&entities.Trade{Time: stamp, Price: typicalPrice, Volume: 25.0})
		}

		if len(output) != 1 {
			t.Fatalf("bar %d: len(output) = %d, want 1", barIndex, len(output))
		}
		scalarItem, ok := output[0].(entities.Scalar)
		if !ok {
			t.Fatalf("bar %d: output[0] has type %T, want entities.Scalar", barIndex, output[0])
		}
		if !scalarItem.Time.Equal(stamp) {
			t.Fatalf("bar %d: timestamp = %v, want %v", barIndex, scalarItem.Time, stamp)
		}
		assertCloseOrNaN(t, scalarItem.Value, expectedVal, exactTolerance, fmt.Sprintf("entity[%d]", barIndex))
	}

	subject, _ := NewLaguerreOscillatorDefault()
	clean, _ := NewLaguerreOscillatorDefault()
	for barIndex, price := range testInput[:120] {
		if barIndex == 0 || barIndex == 2 || barIndex == 50 || barIndex == 99 || barIndex == 105 {
			beforeState := subject.State()
			nanOut := subject.Update(math.NaN())
			if !math.IsNaN(nanOut) {
				t.Fatalf("bar %d: expected NaN for missing sample, got %v", barIndex, nanOut)
			}
			assertStatesEqual(t, subject.State(), beforeState, fmt.Sprintf("nanState[%d]", barIndex))
		}
		assertCloseOrNaN(t, subject.Update(price), clean.Update(price), exactTolerance, fmt.Sprintf("nanSkip[%d]", barIndex))
	}

	snapshot := subject.State()
	for _, invalidSample := range []float64{math.Inf(1), math.Inf(-1), 1e200} {
		if _, err := subject.TryUpdate(invalidSample); err == nil {
			t.Fatalf("expected TryUpdate(%v) error", invalidSample)
		}
		assertStatesEqual(t, subject.State(), snapshot, "invalidSampleState")
	}

	subject.Reset()
	fresh, _ := NewLaguerreOscillatorDefault()
	assertStatesEqual(t, subject.State(), fresh.State(), "afterReset")
	if subject.IsPrimed() || !math.IsNaN(subject.Value()) {
		t.Fatal("expected unprimed NaN state after Reset()")
	}

	for _, badParams := range []Params{
		{Length: 0.0, Gamma: 0.5},
		{Length: 0.999999, Gamma: 0.5},
		{Length: -5.0, Gamma: 0.5},
		{Length: math.NaN(), Gamma: 0.5},
		{Length: math.Inf(1), Gamma: 0.5},
		{Length: 30.0, Gamma: -0.001},
		{Length: 30.0, Gamma: 1.0},
		{Length: 30.0, Gamma: 1.5},
		{Length: 30.0, Gamma: math.NaN()},
		{Length: 30.0, Gamma: math.Inf(1)},
		{Length: 30.0, Gamma: 0.5, BarComponent: entities.BarComponent(99)},
		{Length: 30.0, Gamma: 0.5, QuoteComponent: entities.QuoteComponent(99)},
		{Length: 30.0, Gamma: 0.5, TradeComponent: entities.TradeComponent(99)},
	} {
		if _, err := NewLaguerreOscillator(&badParams); err == nil {
			t.Errorf("expected error for invalid params %+v", badParams)
		}
	}
}
