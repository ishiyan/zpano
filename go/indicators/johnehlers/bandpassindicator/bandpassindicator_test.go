//nolint:testpackage
package bandpassindicator

import (
	"math"
	"testing"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
	"zpano/indicators/core/outputs/shape"
)

const (
	fixtureTolerance = 5e-13
	exactTolerance   = 1e-14
)

type referenceCase struct {
	name            string
	params          Params
	expectedSignal  []float64
	expectedTrigger []float64
}

func allReferenceCases() []referenceCase {
	return []referenceCase{
		{"P20_B0_3", Params{Period: 20.0, Bandwidth: 0.3}, expectedP20_B0_3_SIGNAL, expectedP20_B0_3_TRIGGER},
		{"P10_B0_3", Params{Period: 10.0, Bandwidth: 0.3}, expectedP10_B0_3_SIGNAL, expectedP10_B0_3_TRIGGER},
		{"P40_B0_3", Params{Period: 40.0, Bandwidth: 0.3}, expectedP40_B0_3_SIGNAL, expectedP40_B0_3_TRIGGER},
		{"P60_B0_3", Params{Period: 60.0, Bandwidth: 0.3}, expectedP60_B0_3_SIGNAL, expectedP60_B0_3_TRIGGER},
		{"P20_B0_1", Params{Period: 20.0, Bandwidth: 0.1}, expectedP20_B0_1_SIGNAL, expectedP20_B0_1_TRIGGER},
		{"P20_B0_7", Params{Period: 20.0, Bandwidth: 0.7}, expectedP20_B0_7_SIGNAL, expectedP20_B0_7_TRIGGER},
		{"P20_5_B0_3", Params{Period: 20.5, Bandwidth: 0.3}, expectedP20_5_B0_3_SIGNAL, expectedP20_5_B0_3_TRIGGER},
		{"P10_B0_7", Params{Period: 10.0, Bandwidth: 0.7}, expectedP10_B0_7_SIGNAL, expectedP10_B0_7_TRIGGER},
		{"P6_B0_3", Params{Period: 6.0, Bandwidth: 0.3}, expectedP6_B0_3_SIGNAL, expectedP6_B0_3_TRIGGER},
		{"P6_B0_7", Params{Period: 6.0, Bandwidth: 0.7}, expectedP6_B0_7_SIGNAL, expectedP6_B0_7_TRIGGER},
		{"P100_B0_3", Params{Period: 100.0, Bandwidth: 0.3}, expectedP100_B0_3_SIGNAL, expectedP100_B0_3_TRIGGER},
		{"P252_B0_3", Params{Period: 252.0, Bandwidth: 0.3}, expectedP252_B0_3_SIGNAL, expectedP252_B0_3_TRIGGER},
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

func TestBandPassIndicatorReferenceFixtures(t *testing.T) {
	t.Parallel()

	if len(testInput) != 252 {
		t.Fatalf("len(testInput) = %d, want 252", len(testInput))
	}

	for _, refCase := range allReferenceCases() {
		t.Run(refCase.name, func(t *testing.T) {
			t.Parallel()

			paramsCopy := refCase.params
			indicator, err := NewBandPassIndicator(&paramsCopy)
			if err != nil {
				t.Fatalf("NewBandPassIndicator(%+v) failed: %v", paramsCopy, err)
			}
			if indicator.WarmupBars() != 3 {
				t.Fatalf("WarmupBars() = %d, want 3", indicator.WarmupBars())
			}

			for barIndex, sample := range testInput {
				computed := indicator.Update(sample)
				assertCloseOrNaN(t, computed.Signal, refCase.expectedSignal[barIndex], fixtureTolerance, "signal")
				assertCloseOrNaN(t, computed.Trigger, refCase.expectedTrigger[barIndex], fixtureTolerance, "trigger")
				assertCloseOrNaN(t, indicator.Signal(), refCase.expectedSignal[barIndex], fixtureTolerance, "Signal()")
				assertCloseOrNaN(t, indicator.Trigger(), refCase.expectedTrigger[barIndex], fixtureTolerance, "Trigger()")
			}
		})
	}
}

func TestBandPassIndicatorMnemonicsMetadataAndDescriptor(t *testing.T) {
	t.Parallel()

	if got := formatNumber(math.Copysign(0, -1)); got != "0" {
		t.Fatalf("formatNumber(-0) = %q, want %q", got, "0")
	}

	mnemonicCases := []struct {
		name            string
		params          Params
		expectedPrimary string
		expectedTrigger string
	}{
		{"defaults", *DefaultParams(), "bpi(20, 0.3)", "bpi-trig(20, 0.3)"},
		{"explicit_defaults", Params{Period: 20, Bandwidth: 0.3, BarComponent: entities.DefaultBarComponent, QuoteComponent: entities.DefaultQuoteComponent, TradeComponent: entities.DefaultTradeComponent}, "bpi(20, 0.3)", "bpi-trig(20, 0.3)"},
		{"fractional", Params{Period: 20.5, Bandwidth: 0.7}, "bpi(20.5, 0.7)", "bpi-trig(20.5, 0.7)"},
		{"bar_median", Params{Period: 10, Bandwidth: 0.3, BarComponent: entities.BarMedianPrice}, "bpi(10, 0.3, hl/2)", "bpi-trig(10, 0.3, hl/2)"},
		{"quote_bid", Params{Period: 10, Bandwidth: 0.3, QuoteComponent: entities.QuoteBidPrice}, "bpi(10, 0.3, b)", "bpi-trig(10, 0.3, b)"},
		{"trade_volume", Params{Period: 10, Bandwidth: 0.3, TradeComponent: entities.TradeVolume}, "bpi(10, 0.3, v)", "bpi-trig(10, 0.3, v)"},
		{"bar_quote", Params{Period: 10, Bandwidth: 0.3, BarComponent: entities.BarTypicalPrice, QuoteComponent: entities.QuoteAskPrice}, "bpi(10, 0.3, hlc/3, a)", "bpi-trig(10, 0.3, hlc/3, a)"},
		{"bar_trade", Params{Period: 10, Bandwidth: 0.3, BarComponent: entities.BarOpenPrice, TradeComponent: entities.TradeVolume}, "bpi(10, 0.3, o, v)", "bpi-trig(10, 0.3, o, v)"},
		{"quote_trade", Params{Period: 10, Bandwidth: 0.3, QuoteComponent: entities.QuoteSpreadBp, TradeComponent: entities.TradeVolume}, "bpi(10, 0.3, spread bp, v)", "bpi-trig(10, 0.3, spread bp, v)"},
		{"all_components", Params{Period: 20.5, Bandwidth: 0.3, BarComponent: entities.BarWeightedPrice, QuoteComponent: entities.QuoteWeightedMidPrice, TradeComponent: entities.TradeVolume}, "bpi(20.5, 0.3, hlcc/4, (bas+abs)/(bs+as), v)", "bpi-trig(20.5, 0.3, hlcc/4, (bas+abs)/(bs+as), v)"},
	}

	for _, tc := range mnemonicCases {
		t.Run(tc.name, func(t *testing.T) {
			t.Parallel()
			if actual := tc.params.Mnemonic(); actual != tc.expectedPrimary {
				t.Fatalf("Mnemonic() = %q, want %q", actual, tc.expectedPrimary)
			}
			if actual := tc.params.TriggerMnemonic(); actual != tc.expectedTrigger {
				t.Fatalf("TriggerMnemonic() = %q, want %q", actual, tc.expectedTrigger)
			}
		})
	}

	indicator, err := NewBandPassIndicatorDefault()
	if err != nil {
		t.Fatalf("NewBandPassIndicatorDefault() failed: %v", err)
	}
	meta := indicator.Metadata()
	if meta.Identifier != core.BandPassIndicator {
		t.Fatalf("Identifier = %v, want %v", meta.Identifier, core.BandPassIndicator)
	}
	if meta.Mnemonic != "bpi(20, 0.3)" {
		t.Fatalf("Mnemonic = %q, want %q", meta.Mnemonic, "bpi(20, 0.3)")
	}
	if meta.Description != "Band-pass indicator bpi(20, 0.3)" {
		t.Fatalf("Description = %q, want %q", meta.Description, "Band-pass indicator bpi(20, 0.3)")
	}
	if len(meta.Outputs) != 2 {
		t.Fatalf("len(Outputs) = %d, want 2", len(meta.Outputs))
	}
	if meta.Outputs[0].Kind != int(Signal) || meta.Outputs[0].Shape != shape.Scalar || meta.Outputs[0].Mnemonic != "bpi(20, 0.3)" {
		t.Fatalf("unexpected primary output metadata: %+v", meta.Outputs[0])
	}
	if meta.Outputs[1].Kind != int(Trigger) || meta.Outputs[1].Shape != shape.Scalar || meta.Outputs[1].Mnemonic != "bpi-trig(20, 0.3)" {
		t.Fatalf("unexpected trigger output metadata: %+v", meta.Outputs[1])
	}

	descriptor, found := core.DescriptorOf(core.BandPassIndicator)
	if !found {
		t.Fatal("BandPassIndicator descriptor missing")
	}
	if descriptor.Family != "John Ehlers" ||
		descriptor.Adaptivity != core.Static ||
		descriptor.InputRequirement != core.ScalarInput ||
		descriptor.VolumeUsage != core.NoVolume ||
		len(descriptor.Outputs) != 2 ||
		descriptor.Outputs[0].Role != core.Oscillator ||
		descriptor.Outputs[0].Pane != core.Own ||
		descriptor.Outputs[1].Role != core.Signal ||
		descriptor.Outputs[1].Pane != core.Own {
		t.Fatalf("unexpected descriptor: %+v", descriptor)
	}
}

func TestBandPassIndicatorEntityRoutingAndProperties(t *testing.T) {
	t.Parallel()

	baseTime := time.Date(2026, 1, 1, 0, 0, 0, 0, time.UTC)
	barIndicator, err := NewBandPassIndicator(&Params{
		Period:       20.0,
		Bandwidth:    0.3,
		BarComponent: entities.BarOpenPrice,
	})
	if err != nil {
		t.Fatalf("NewBandPassIndicator failed: %v", err)
	}
	directOpen, err := NewBandPassIndicatorDefault()
	if err != nil {
		t.Fatalf("NewBandPassIndicatorDefault failed: %v", err)
	}

	for barIndex := range 40 {
		stamp := baseTime.AddDate(0, 0, barIndex)
		bar := &entities.Bar{
			Time:   stamp,
			Open:   testOpen[barIndex],
			High:   testHigh[barIndex],
			Low:    testLow[barIndex],
			Close:  testInput[barIndex],
			Volume: 1000.0,
		}
		wrapped := barIndicator.UpdateBar(bar)
		direct := directOpen.Update(testOpen[barIndex])
		if len(wrapped) != 2 {
			t.Fatalf("len(wrapped) = %d, want 2", len(wrapped))
		}
		signalScalar, ok := wrapped[0].(entities.Scalar)
		if !ok {
			t.Fatalf("wrapped[0] type = %T, want entities.Scalar", wrapped[0])
		}
		triggerScalar, ok := wrapped[1].(entities.Scalar)
		if !ok {
			t.Fatalf("wrapped[1] type = %T, want entities.Scalar", wrapped[1])
		}
		assertCloseOrNaN(t, signalScalar.Value, direct.Signal, exactTolerance, "bar signal")
		assertCloseOrNaN(t, triggerScalar.Value, direct.Trigger, exactTolerance, "bar trigger")
	}

	scalarIndicator, _ := NewBandPassIndicatorDefault()
	quoteIndicator, _ := NewBandPassIndicator(&Params{Period: 20.0, Bandwidth: 0.3, QuoteComponent: entities.QuoteWeightedPrice})
	tradeIndicator, _ := NewBandPassIndicator(&Params{Period: 20.0, Bandwidth: 0.3, TradeComponent: entities.TradeVolume})
	directScalar, _ := NewBandPassIndicatorDefault()
	directQuote, _ := NewBandPassIndicatorDefault()
	directTrade, _ := NewBandPassIndicatorDefault()
	for barIndex, sample := range testInput[:30] {
		stamp := baseTime.Add(time.Duration(barIndex) * time.Minute)
		scalarOut := scalarIndicator.UpdateScalar(&entities.Scalar{Time: stamp, Value: sample})
		scalarRef := directScalar.Update(sample)
		assertCloseOrNaN(t, scalarOut[0].(entities.Scalar).Value, scalarRef.Signal, exactTolerance, "scalar signal")
		assertCloseOrNaN(t, scalarOut[1].(entities.Scalar).Value, scalarRef.Trigger, exactTolerance, "scalar trigger")

		quote := &entities.Quote{Time: stamp, Bid: sample - 0.5, Ask: sample + 0.5, BidSize: 100, AskSize: 300}
		quoteOut := quoteIndicator.UpdateQuote(quote)
		quoteRef := directQuote.Update(quote.Weighted())
		assertCloseOrNaN(t, quoteOut[0].(entities.Scalar).Value, quoteRef.Signal, exactTolerance, "quote signal")
		assertCloseOrNaN(t, quoteOut[1].(entities.Scalar).Value, quoteRef.Trigger, exactTolerance, "quote trigger")

		trade := &entities.Trade{Time: stamp, Price: sample, Volume: sample * 10}
		tradeOut := tradeIndicator.UpdateTrade(trade)
		tradeRef := directTrade.Update(trade.Volume)
		assertCloseOrNaN(t, tradeOut[0].(entities.Scalar).Value, tradeRef.Signal, exactTolerance, "trade signal")
		assertCloseOrNaN(t, tradeOut[1].(entities.Scalar).Value, tradeRef.Trigger, exactTolerance, "trade trigger")
	}

	baseInd, _ := NewBandPassIndicatorDefault()
	scaledInd, _ := NewBandPassIndicatorDefault()
	angle := 1.5 * 0.3 * twoPi / 20.0
	alpha := (math.Cos(angle) + math.Sin(angle) - 1.0) / math.Cos(angle)
	previousSignal := 0.0
	previousTrigger := 0.0
	maxDifference := 0.0
	for barIndex, sample := range testInput {
		baseInd.Update(sample)
		scaledInd.Update(sample * 8.0)
		state := baseInd.State()
		scaledState := scaledInd.State()
		if barIndex < 2 && state.BandPass != 0.0 {
			t.Fatalf("bar %d: expected BandPass=0, got %g", barIndex, state.BandPass)
		}
		if math.Abs(state.Signal) > 1.0 {
			t.Fatalf("bar %d: |Signal| = %g > 1", barIndex, state.Signal)
		}
		expectedTrigger := (1.0+alpha/2.0)*(state.Signal-previousSignal) + (1.0-alpha)*previousTrigger
		assertCloseOrNaN(t, state.Trigger, expectedTrigger, exactTolerance, "analytic trigger")
		assertCloseOrNaN(t, state.Signal, scaledState.Signal, exactTolerance, "scale signal")
		assertCloseOrNaN(t, state.Trigger, scaledState.Trigger, exactTolerance, "scale trigger")
		diff := math.Abs(state.Trigger - 0.9*previousSignal)
		if diff > maxDifference {
			maxDifference = diff
		}
		previousSignal = state.Signal
		previousTrigger = state.Trigger
	}
	if maxDifference <= 0.2 {
		t.Fatalf("expected trigger to diverge from 0.9*signal[1] by > 0.2, got %g", maxDifference)
	}
}

func TestBandPassIndicatorValidationNaNOverflowAndReset(t *testing.T) {
	t.Parallel()

	invalidConfigs := []Params{
		{Period: 5.0, Bandwidth: 0.3},
		{Period: 5.999999, Bandwidth: 0.3},
		{Period: 0.0, Bandwidth: 0.3},
		{Period: math.NaN(), Bandwidth: 0.3},
		{Period: math.Inf(1), Bandwidth: 0.3},
		{Period: 20.0, Bandwidth: 0.0},
		{Period: 20.0, Bandwidth: -0.1},
		{Period: 20.0, Bandwidth: math.NaN()},
		{Period: 20.0, Bandwidth: math.Inf(1)},
		{Period: 6.0, Bandwidth: 1.0},
		{Period: 20.0, Bandwidth: 20.0 / 6.0},
		{Period: 20.0, Bandwidth: 1e-300},
		{Period: 1e300, Bandwidth: 0.3},
		{Period: 20.0, Bandwidth: 0.3, BarComponent: entities.BarComponent(999)},
		{Period: 20.0, Bandwidth: 0.3, QuoteComponent: entities.QuoteComponent(999)},
		{Period: 20.0, Bandwidth: 0.3, TradeComponent: entities.TradeComponent(999)},
	}
	for caseIndex, badParams := range invalidConfigs {
		if _, err := NewBandPassIndicator(&badParams); err == nil {
			t.Fatalf("case %d: expected validation error for %+v", caseIndex, badParams)
		}
	}

	zeroInd, _ := NewBandPassIndicatorDefault()
	for step := 1; step <= 8; step++ {
		computed := zeroInd.Update(0.0)
		if zeroInd.IsPrimed() != (step >= 4) {
			t.Fatalf("step %d: IsPrimed() = %v, want %v", step, zeroInd.IsPrimed(), step >= 4)
		}
		if zeroInd.SamplesSeen() != step {
			t.Fatalf("step %d: SamplesSeen() = %d, want %d", step, zeroInd.SamplesSeen(), step)
		}
		if step < 4 {
			if !math.IsNaN(computed.Signal) || !math.IsNaN(computed.Trigger) {
				t.Fatalf("step %d: expected NaN warmup, got %+v", step, computed)
			}
		} else if computed.Signal != 0.0 || computed.Trigger != 0.0 {
			t.Fatalf("step %d: expected (0, 0), got %+v", step, computed)
		}
	}

	subject, _ := NewBandPassIndicatorDefault()
	reference, _ := NewBandPassIndicatorDefault()
	for barIndex, sample := range testInput[:60] {
		if barIndex == 0 || barIndex == 2 || barIndex == 15 || barIndex == 25 {
			before := subject.State()
			nanOut := subject.Update(math.NaN())
			if !math.IsNaN(nanOut.Signal) || !math.IsNaN(nanOut.Trigger) {
				t.Fatalf("expected NaN output on NaN input, got %+v", nanOut)
			}
			if subject.State() != before {
				t.Fatal("NaN input mutated state")
			}
		}
		gotSub := subject.Update(sample)
		gotRef := reference.Update(sample)
		assertCloseOrNaN(t, gotSub.Signal, gotRef.Signal, exactTolerance, "nan skip signal")
		assertCloseOrNaN(t, gotSub.Trigger, gotRef.Trigger, exactTolerance, "nan skip trigger")
	}

	snapshot := subject.State()
	if _, err := subject.TryUpdate(math.Inf(1)); err == nil {
		t.Fatal("expected error on +Inf")
	}
	if subject.State() != snapshot {
		t.Fatal("+Inf mutated state")
	}

	overflowInd, _ := NewBandPassIndicatorDefault()
	overflowInd.Update(-1e308)
	overflowBefore := overflowInd.State()
	if _, err := overflowInd.TryUpdate(1e308); err == nil {
		t.Fatal("expected overflow error")
	}
	if overflowInd.State() != overflowBefore {
		t.Fatal("overflow mutated state")
	}

	subject.Reset()
	fresh, _ := NewBandPassIndicatorDefault()
	if subject.State() != fresh.State() {
		t.Fatal("Reset did not restore initial state")
	}
	for _, sample := range testInput[:40] {
		assertCloseOrNaN(t, subject.Update(sample).Trigger, fresh.Update(sample).Trigger, exactTolerance, "post-reset")
	}
}
