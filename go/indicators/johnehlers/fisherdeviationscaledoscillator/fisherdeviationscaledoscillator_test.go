//nolint:testpackage
package fisherdeviationscaledoscillator

import (
	"math"
	"testing"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
	"zpano/indicators/core/outputs/shape"
)

const testTolerance = 5e-13

func assertValueClose(t *testing.T, barIndex int, actual, expected float64) {
	t.Helper()

	if math.IsNaN(expected) {
		if !math.IsNaN(actual) {
			t.Fatalf("bar %d: got %v, want NaN", barIndex, actual)
		}
		return
	}
	if !isFiniteFloat(actual) {
		t.Fatalf("bar %d: got %v, want %v", barIndex, actual, expected)
	}
	scale := math.Max(math.Abs(actual), math.Abs(expected))
	allowed := math.Max(testTolerance, testTolerance*scale)
	if math.Abs(actual-expected) > allowed {
		t.Fatalf("bar %d: got %.17g, want %.17g (diff %.3e > %.3e)", barIndex, actual, expected, math.Abs(actual-expected), allowed)
	}
}

func TestFisherDeviationScaledOscillatorReferenceFixtures(t *testing.T) {
	t.Parallel()

	cases := []struct {
		name     string
		period   int
		expected []float64
	}{
		{"P40", 40, expectedP40},
		{"P1", 1, expectedP1},
		{"P2", 2, expectedP2},
		{"P3", 3, expectedP3},
		{"P4", 4, expectedP4},
		{"P5", 5, expectedP5},
		{"P8", 8, expectedP8},
		{"P9", 9, expectedP9},
		{"P10", 10, expectedP10},
		{"P14", 14, expectedP14},
		{"P20", 20, expectedP20},
		{"P30", 30, expectedP30},
		{"P41", 41, expectedP41},
		{"P60", 60, expectedP60},
		{"P80", 80, expectedP80},
		{"P100", 100, expectedP100},
		{"P200", 200, expectedP200},
		{"P249", 249, expectedP249},
		{"P250", 250, expectedP250},
		{"P251", 251, expectedP251},
	}

	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			t.Parallel()

			indicator, err := NewFisherDeviationScaledOscillator(&Params{Period: tc.period})
			if err != nil {
				t.Fatalf("NewFisherDeviationScaledOscillator(%d) error: %v", tc.period, err)
			}
			if indicator.Period() != tc.period {
				t.Fatalf("Period() = %d, want %d", indicator.Period(), tc.period)
			}
			if indicator.SmoothPeriod() != 0.5*float64(tc.period) {
				t.Fatalf("SmoothPeriod() = %v, want %v", indicator.SmoothPeriod(), 0.5*float64(tc.period))
			}
			if indicator.WarmupBars() != tc.period+1 {
				t.Fatalf("WarmupBars() = %d, want %d", indicator.WarmupBars(), tc.period+1)
			}

			warmupPrefix := tc.period + 1
			if warmupPrefix > len(testInput) {
				warmupPrefix = len(testInput)
			}

			for index, closePrice := range testInput {
				computed := indicator.Update(closePrice)
				if index < warmupPrefix {
					if indicator.IsPrimed() {
						t.Fatalf("bar %d: unexpectedly primed", index)
					}
					if !math.IsNaN(computed) || !math.IsNaN(indicator.Value()) {
						t.Fatalf("bar %d: expected NaN during warmup, got %v", index, computed)
					}
				} else {
					if !indicator.IsPrimed() {
						t.Fatalf("bar %d: expected primed", index)
					}
					if !isFiniteFloat(computed) || indicator.Value() != computed {
						t.Fatalf("bar %d: expected finite matching Value(), got %v vs %v", index, computed, indicator.Value())
					}
				}
				assertValueClose(t, index, computed, tc.expected[index])
			}
		})
	}
}

func TestFisherDeviationScaledOscillatorDefaultAndMnemonics(t *testing.T) {
	t.Parallel()

	defaultIndicator, err := NewFisherDeviationScaledOscillatorDefault()
	if err != nil {
		t.Fatalf("NewFisherDeviationScaledOscillatorDefault failed: %v", err)
	}
	for index, closePrice := range testInput {
		assertValueClose(t, index, defaultIndicator.Update(closePrice), expectedP40[index])
	}

	mnemonicCases := []struct {
		name   string
		params Params
		want   string
	}{
		{"all_zero", Params{Period: 40}, "fdso(40)"},
		{"explicit_defaults", Params{
			Period:         40,
			BarComponent:   entities.DefaultBarComponent,
			QuoteComponent: entities.DefaultQuoteComponent,
			TradeComponent: entities.DefaultTradeComponent,
		}, "fdso(40)"},
		{"bar_only", Params{Period: 14, BarComponent: entities.BarMedianPrice}, "fdso(14, hl/2)"},
		{"quote_only", Params{Period: 14, QuoteComponent: entities.QuoteBidPrice}, "fdso(14, b)"},
		{"trade_only", Params{Period: 14, TradeComponent: entities.TradeVolume}, "fdso(14, v)"},
		{"bar_and_quote", Params{Period: 14, BarComponent: entities.BarOpenPrice, QuoteComponent: entities.QuoteAskPrice}, "fdso(14, o, a)"},
		{"bar_and_trade", Params{Period: 14, BarComponent: entities.BarTypicalPrice, TradeComponent: entities.TradeVolume}, "fdso(14, hlc/3, v)"},
		{"quote_and_trade", Params{Period: 14, QuoteComponent: entities.QuoteWeightedMidPrice, TradeComponent: entities.TradeVolume}, "fdso(14, (bas+abs)/(bs+as), v)"},
		{"all_three", Params{Period: 14, BarComponent: entities.BarWeightedPrice, QuoteComponent: entities.QuoteSpreadBp, TradeComponent: entities.TradeVolume}, "fdso(14, hlcc/4, spread bp, v)"},
	}

	for _, tc := range mnemonicCases {
		t.Run(tc.name, func(t *testing.T) {
			t.Parallel()

			if got := tc.params.Mnemonic(); got != tc.want {
				t.Fatalf("Mnemonic() = %q, want %q", got, tc.want)
			}
			instance, createErr := NewFisherDeviationScaledOscillator(&tc.params)
			if createErr != nil {
				t.Fatalf("NewFisherDeviationScaledOscillator error: %v", createErr)
			}
			meta := instance.Metadata()
			if meta.Identifier != core.FisherDeviationScaledOscillator {
				t.Fatalf("Identifier = %v, want %v", meta.Identifier, core.FisherDeviationScaledOscillator)
			}
			if meta.Mnemonic != tc.want {
				t.Fatalf("meta.Mnemonic = %q, want %q", meta.Mnemonic, tc.want)
			}
			wantDescription := "Fisher Deviation-Scaled Oscillator (FDSO) " + tc.want
			if meta.Description != wantDescription {
				t.Fatalf("meta.Description = %q, want %q", meta.Description, wantDescription)
			}
			if len(meta.Outputs) != 1 {
				t.Fatalf("len(meta.Outputs) = %d, want 1", len(meta.Outputs))
			}
			if meta.Outputs[0].Kind != int(Value) {
				t.Fatalf("Outputs[0].Kind = %d, want %d", meta.Outputs[0].Kind, Value)
			}
			if meta.Outputs[0].Shape != shape.Scalar {
				t.Fatalf("Outputs[0].Shape = %v, want %v", meta.Outputs[0].Shape, shape.Scalar)
			}
			if meta.Outputs[0].Mnemonic != tc.want {
				t.Fatalf("Outputs[0].Mnemonic = %q, want %q", meta.Outputs[0].Mnemonic, tc.want)
			}
			if meta.Outputs[0].Description != wantDescription {
				t.Fatalf("Outputs[0].Description = %q, want %q", meta.Outputs[0].Description, wantDescription)
			}
		})
	}
}

func TestFisherDeviationScaledOscillatorEntitiesAndInvariants(t *testing.T) {
	t.Parallel()

	timestamp := time.Date(2026, time.January, 1, 0, 0, 0, 0, time.UTC)
	barIndicator, err := NewFisherDeviationScaledOscillator(&Params{
		Period:       10,
		BarComponent: entities.BarMedianPrice,
	})
	if err != nil {
		t.Fatalf("barIndicator create error: %v", err)
	}
	directIndicator, err := NewFisherDeviationScaledOscillator(&Params{Period: 10})
	if err != nil {
		t.Fatalf("directIndicator create error: %v", err)
	}

	for index := 0; index < 30; index++ {
		bar := entities.Bar{
			Time:   timestamp,
			Open:   testOpen[index],
			High:   testHigh[index],
			Low:    testLow[index],
			Close:  testInput[index],
			Volume: float64(1000 + index),
		}
		barOut := barIndicator.UpdateBar(&bar)
		directValue := directIndicator.Update(bar.Median())
		barScalar := barOut[0].(entities.Scalar)
		assertValueClose(t, index, barScalar.Value, directValue)
	}

	quoteIndicator, err := NewFisherDeviationScaledOscillator(&Params{
		Period:         5,
		QuoteComponent: entities.QuoteAskPrice,
	})
	if err != nil {
		t.Fatalf("quoteIndicator create error: %v", err)
	}
	tradeIndicator, err := NewFisherDeviationScaledOscillator(&Params{
		Period:         5,
		TradeComponent: entities.TradeVolume,
	})
	if err != nil {
		t.Fatalf("tradeIndicator create error: %v", err)
	}
	for index := 0; index < 15; index++ {
		closePrice := testInput[index]
		qOut := quoteIndicator.UpdateQuote(&entities.Quote{Time: timestamp, Bid: closePrice - 0.5, Ask: closePrice, BidSize: 10, AskSize: 10})
		tOut := tradeIndicator.UpdateTrade(&entities.Trade{Time: timestamp, Price: 100, Volume: closePrice})
		assertValueClose(t, index, qOut[0].(entities.Scalar).Value, expectedP5[index])
		assertValueClose(t, index, tOut[0].(entities.Scalar).Value, expectedP5[index])
	}

	// Zero-RMS persistent ScaledFilt guard, NaN skip, Reset replay, and validation
	zeroGuard, err := NewFisherDeviationScaledOscillator(&Params{Period: 2})
	if err != nil {
		t.Fatalf("zeroGuard error: %v", err)
	}
	for step := 0; step < 4; step++ {
		zeroGuard.Update(10.0)
	}
	zeroGuard.scaled = -0.75
	wantFisher := 0.5 * math.Log(0.625/1.375)
	assertValueClose(t, 4, zeroGuard.Update(10.0), wantFisher)
	if zeroGuard.State().RMS != 0.0 || zeroGuard.State().ScaledFiltered != -0.75 || !zeroGuard.State().FisherUpdated {
		t.Fatalf("unexpected zero-RMS state: %+v", zeroGuard.State())
	}

	nanSkip, err := NewFisherDeviationScaledOscillator(&Params{Period: 10})
	if err != nil {
		t.Fatalf("nanSkip error: %v", err)
	}
	for index, closePrice := range testInput {
		if index == 0 || index == 2 || index == 11 || index == 50 {
			if !math.IsNaN(nanSkip.Update(math.NaN())) {
				t.Fatalf("expected NaN for NaN input at index %d", index)
			}
		}
		assertValueClose(t, index, nanSkip.Update(closePrice), expectedP10[index])
	}
	nanSkip.Reset()
	if nanSkip.IsPrimed() || nanSkip.SamplesSeen() != 0 || !math.IsNaN(nanSkip.Value()) {
		t.Fatal("Reset did not clear priming/state")
	}
	for index, closePrice := range testInput {
		assertValueClose(t, index, nanSkip.Update(closePrice), expectedP10[index])
	}

	if _, err := NewFisherDeviationScaledOscillator(nil); err == nil {
		t.Fatal("expected error on nil params")
	}
	for _, badPeriod := range []int{0, -1, math.MaxInt} {
		if _, err := NewFisherDeviationScaledOscillator(&Params{Period: badPeriod}); err == nil {
			t.Fatalf("expected error for period %d", badPeriod)
		}
	}
	if _, err := nanSkip.TryUpdate(math.Inf(1)); err == nil {
		t.Fatal("expected error for +Inf sample")
	}
	overflowInd, err := NewFisherDeviationScaledOscillatorDefault()
	if err != nil {
		t.Fatal(err)
	}
	overflowInd.Update(-1e308)
	overflowInd.Update(0.0)
	if _, err := overflowInd.TryUpdate(1e308); err == nil {
		t.Fatal("expected error on two-bar difference overflow")
	}
	rmsOverflow, err := NewFisherDeviationScaledOscillatorDefault()
	if err != nil {
		t.Fatal(err)
	}
	rmsOverflow.Update(0.0)
	rmsOverflow.Update(0.0)
	if _, err := rmsOverflow.TryUpdate(1e200); err == nil || rmsOverflow.SamplesSeen() != 2 {
		t.Fatal("RMS overflow did not produce a transactional error")
	}
	rmsOverflow.Update(1.0)
	if rmsOverflow.State().Zeros != 1.0 {
		t.Fatal("RMS overflow corrupted the next difference")
	}
	if overflowInd.SamplesSeen() != 2 {
		t.Fatalf("SamplesSeen mutated on overflow: got %d, want 2", overflowInd.SamplesSeen())
	}
}

func TestFisherDeviationScaledOscillatorHoldsAndReenters(t *testing.T) {
	t.Parallel()

	indicator, err := NewFisherDeviationScaledOscillator(&Params{Period: 4})
	if err != nil {
		t.Fatal(err)
	}
	for range 6 {
		indicator.Update(10.0)
	}

	// An exactly zero RMS keeps the manually seeded normalized value.
	indicator.fisher = 0.75
	for _, scaled := range []float64{2.0, -2.0, 3.0, -3.0} {
		indicator.scaled = scaled
		if computed := indicator.Update(10.0); computed != 0.75 || indicator.State().FisherUpdated {
			t.Fatalf("scaled %v: expected held Fisher value, state %+v", scaled, indicator.State())
		}
	}
	indicator.scaled = 1.0
	assertValueClose(t, 0, indicator.Update(10.0), 0.5*math.Log(3.0))
	if !indicator.State().FisherUpdated {
		t.Fatal("Fisher transform did not resume inside the gate")
	}

	indicator, err = NewFisherDeviationScaledOscillator(&Params{Period: 80})
	if err != nil {
		t.Fatal(err)
	}
	for index, price := range testInput[:81] {
		assertValueClose(t, index, indicator.Update(price), math.NaN())
	}
	previousFisher := indicator.State().FisherFiltered
	if previousFisher == 0.0 || indicator.Update(testInput[81]) != previousFisher || indicator.State().FisherUpdated {
		t.Fatalf("first public value did not retain the warmup Fisher value %v: %+v", previousFisher, indicator.State())
	}
}
