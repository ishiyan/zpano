package evenbettersinewave

import (
	"math"
	"sync"
	"testing"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
	"zpano/indicators/core/outputs/shape"
)

func makeIndicator(t *testing.T, params *Params) *EvenBetterSinewave {
	t.Helper()
	indicator, err := NewEvenBetterSinewave(params)
	if err != nil {
		t.Fatal(err)
	}
	return indicator
}

func assertValue(t *testing.T, actual, expected float64, index int) {
	t.Helper()
	if math.IsNaN(expected) {
		if !math.IsNaN(actual) {
			t.Fatalf("bar %d: got %.17g, want NaN", index, actual)
		}
		return
	}
	if !isFinite(actual) || math.Abs(actual-expected) > 1e-13 {
		t.Fatalf("bar %d: got %.17g, want %.17g (diff %.3g)", index, actual, expected, math.Abs(actual-expected))
	}
}

func TestEvenBetterSinewaveFixtures(t *testing.T) {
	t.Parallel()
	for _, tc := range []struct {
		duration, smoothingPeriod float64
		expected                  []float64
	}{
		{40, 10, expectedD40_LP10_VALUE},
		{20, 10, expectedD20_LP10_VALUE},
		{5, 10, expectedD5_LP10_VALUE},
		{10, 10, expectedD10_LP10_VALUE},
		{60, 10, expectedD60_LP10_VALUE},
		{80, 10, expectedD80_LP10_VALUE},
		{40.5, 10, expectedD40_5_LP10_VALUE},
		{40, 10.5, expectedD40_LP10_5_VALUE},
		{40, 6, expectedD40_LP6_VALUE},
		{40, 20, expectedD40_LP20_VALUE},
		{252, 10, expectedD252_LP10_VALUE},
		{500, 10, expectedD500_LP10_VALUE},
	} {
		params := &Params{Duration: tc.duration, SmoothingPeriod: tc.smoothingPeriod}
		t.Run(params.Mnemonic(), func(t *testing.T) {
			indicator := makeIndicator(t, params)
			if indicator.IsPrimed() || !math.IsNaN(indicator.Value()) || len(tc.expected) != len(testInput) {
				t.Fatal("incorrect initial state or fixture length")
			}
			for i, sample := range testInput {
				assertValue(t, indicator.Update(sample), tc.expected[i], i)
				if indicator.IsPrimed() != (i >= 4) || math.IsNaN(tc.expected[i]) != (i < 4) {
					t.Fatalf("bar %d: incorrect priming boundary", i)
				}
				assertValue(t, indicator.Value(), tc.expected[i], i)
			}
		})
	}
}

func TestRecoveryAndReset(t *testing.T) {
	t.Parallel()
	indicator := makeIndicator(t, nil)
	for range 2 {
		if indicator.IsPrimed() || !math.IsNaN(indicator.Value()) {
			t.Fatal("expected a fresh stream")
		}
		for i, sample := range testInput {
			before, primed := indicator.Value(), indicator.IsPrimed()
			if result, err := indicator.TryUpdate(math.NaN()); err != nil || !math.IsNaN(result) {
				t.Fatalf("bar %d: skipping NaN returned %v, %v", i, result, err)
			}
			for _, invalid := range []float64{math.Inf(1), math.Inf(-1), 1e308} {
				if _, err := indicator.TryUpdate(invalid); err == nil {
					t.Fatalf("bar %d: accepted %v", i, invalid)
				}
			}
			assertValue(t, indicator.Value(), before, i)
			if indicator.IsPrimed() != primed {
				t.Fatalf("bar %d: invalid or missing observation changed priming", i)
			}
			assertValue(t, indicator.Update(sample), expectedD40_LP10_VALUE[i], i)
		}
		indicator.Reset()
	}
}

func TestConcurrentUpdatesAndReads(t *testing.T) {
	t.Parallel()
	indicator := makeIndicator(t, nil)
	var group sync.WaitGroup
	group.Go(func() {
		for _, sample := range testInput {
			indicator.Update(sample)
		}
	})
	for range testInput {
		indicator.IsPrimed()
		indicator.Value()
	}
	group.Wait()

	last := len(testInput) - 1
	assertValue(t, indicator.Value(), expectedD40_LP10_VALUE[last], last)
}

func TestZeroPower(t *testing.T) {
	t.Parallel()
	zero := makeIndicator(t, nil)
	for i := range 4 {
		assertValue(t, zero.Update(0), math.NaN(), i)
	}
	if zero.Update(0) != 0 {
		t.Fatal("zero input should prime to zero")
	}

	// After the impulse decays, its squared amplitudes underflow to zero.
	tiny := makeIndicator(t, &Params{Duration: 5, SmoothingPeriod: 2})
	tiny.Update(1e-159)
	var previous float64
	for range 6 {
		previous = tiny.Update(0)
	}
	if !isFinite(previous) || previous == 0 || tiny.Update(0) != previous {
		t.Fatal("zero power should retain the preceding normalized value")
	}
}

func TestInvalidPeriods(t *testing.T) {
	t.Parallel()
	for _, tc := range []Params{
		{Duration: 4.9, SmoothingPeriod: 10}, {Duration: 40, SmoothingPeriod: 1.9},
		{Duration: math.NaN(), SmoothingPeriod: 10}, {Duration: 40, SmoothingPeriod: math.NaN()},
		{Duration: math.Inf(1), SmoothingPeriod: 10}, {Duration: 40, SmoothingPeriod: math.Inf(-1)},
		{Duration: 1e300, SmoothingPeriod: 10}, {Duration: 40, SmoothingPeriod: 1e300},
	} {
		if _, err := NewEvenBetterSinewave(&tc); err == nil {
			t.Errorf("accepted invalid periods %v, %v", tc.Duration, tc.SmoothingPeriod)
		}
	}
}

func TestEntityRouting(t *testing.T) {
	t.Parallel()
	scalar, barClose := makeIndicator(t, nil), makeIndicator(t, nil)
	quoteMid, tradePrice := makeIndicator(t, nil), makeIndicator(t, nil)
	barParams, quoteParams, tradeParams := DefaultParams(), DefaultParams(), DefaultParams()
	barParams.BarComponent = entities.BarOpenPrice
	quoteParams.QuoteComponent = entities.QuoteBidPrice
	tradeParams.TradeComponent = entities.TradeVolume
	barOpen, openControl := makeIndicator(t, barParams), makeIndicator(t, nil)
	quoteBid, tradeVolume := makeIndicator(t, quoteParams), makeIndicator(t, tradeParams)
	start := time.Date(2020, 1, 2, 0, 0, 0, 0, time.UTC)

	for i, sample := range testInput {
		timestamp := start.AddDate(0, 0, i)
		bar := &entities.Bar{Time: timestamp, Open: testOpen[i], High: testHigh[i], Low: testLow[i], Close: sample}
		check := func(output core.Output, expected float64) {
			t.Helper()
			if len(output) != 1 {
				t.Fatalf("bar %d: got %d outputs, want one", i, len(output))
			}
			value, ok := output[0].(entities.Scalar)
			if !ok || !value.Time.Equal(timestamp) {
				t.Fatalf("bar %d: unexpected output %v", i, output[0])
			}
			assertValue(t, value.Value, expected, i)
		}
		want := expectedD40_LP10_VALUE[i]
		check(scalar.UpdateScalar(&entities.Scalar{Time: timestamp, Value: sample}), want)
		check(barClose.UpdateBar(bar), want)
		check(quoteMid.UpdateQuote(&entities.Quote{Time: timestamp, Bid: sample - 1, Ask: sample + 1}), want)
		check(quoteBid.UpdateQuote(&entities.Quote{Time: timestamp, Bid: sample, Ask: sample + 2}), want)
		check(tradePrice.UpdateTrade(&entities.Trade{Time: timestamp, Price: sample, Volume: 10}), want)
		check(tradeVolume.UpdateTrade(&entities.Trade{Time: timestamp, Price: 10, Volume: sample}), want)
		check(barOpen.UpdateBar(bar), openControl.Update(testOpen[i]))
	}
}

func TestMetadataAndMnemonic(t *testing.T) {
	t.Parallel()
	for _, tc := range []struct {
		bar    entities.BarComponent
		quote  entities.QuoteComponent
		trade  entities.TradeComponent
		suffix string
	}{
		{0, 0, 0, ""},
		{entities.DefaultBarComponent, entities.DefaultQuoteComponent, entities.DefaultTradeComponent, ""},
		{entities.BarOpenPrice, 0, 0, ", o"},
		{0, entities.QuoteBidPrice, 0, ", b"},
		{0, 0, entities.TradeVolume, ", v"},
		{entities.BarOpenPrice, entities.QuoteBidPrice, 0, ", o, b"},
		{entities.BarOpenPrice, 0, entities.TradeVolume, ", o, v"},
		{0, entities.QuoteBidPrice, entities.TradeVolume, ", b, v"},
	} {
		params := DefaultParams()
		params.BarComponent, params.QuoteComponent, params.TradeComponent = tc.bar, tc.quote, tc.trade
		want := "ebs(40, 10" + tc.suffix + ")"
		t.Run(want, func(t *testing.T) {
			metadata := makeIndicator(t, params).Metadata()
			if params.Mnemonic() != want || metadata.Mnemonic != want ||
				metadata.Description != "Even Better Sinewave (EBS) "+want {
				t.Fatalf("expected mnemonic %q, got %+v", want, metadata)
			}
			if metadata.Identifier != core.EvenBetterSinewave || len(metadata.Outputs) != 1 {
				t.Fatalf("unexpected metadata %+v", metadata)
			}
			output := metadata.Outputs[0]
			if output.Kind != int(Value) || output.Shape != shape.Scalar || output.Mnemonic != want {
				t.Fatalf("unexpected output metadata %+v", output)
			}
		})
	}
}
