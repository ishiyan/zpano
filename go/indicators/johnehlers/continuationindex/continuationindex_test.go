package continuationindex

import (
	"fmt"
	"math"
	"testing"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
	"zpano/indicators/core/outputs/shape"
)

func makeIndicator(t *testing.T, params *Params) *ContinuationIndex {
	t.Helper()
	indicator, err := NewContinuationIndex(params)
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
	if !isFinite(actual) || math.Abs(actual-expected) > max(1e-13, 5e-13*math.Abs(expected)) {
		t.Fatalf("bar %d: got %.17g, want %.17g (diff %.3g)", index, actual, expected, math.Abs(actual-expected))
	}
}

func TestContinuationIndexFixtures(t *testing.T) {
	t.Parallel()

	for _, tc := range []struct {
		gamma         float64
		order, length int
		expected      []float64
	}{
		{0.8, 8, 40, expectedG0_8_O8_L40},
		{0.8, 8, 20, expectedG0_8_O8_L20},
		{0.8, 8, 60, expectedG0_8_O8_L60},
		{0.8, 8, 21, expectedG0_8_O8_L21},
		{0.8, 8, 2, expectedG0_8_O8_L2},
		{0.8, 8, 252, expectedG0_8_O8_L252},
		{0, 8, 40, expectedG0_O8_L40},
		{0.4, 8, 40, expectedG0_4_O8_L40},
		{0.95, 8, 40, expectedG0_95_O8_L40},
		{0.999, 8, 40, expectedG0_999_O8_L40},
		{0.8, 1, 40, expectedG0_8_O1_L40},
		{0.8, 2, 40, expectedG0_8_O2_L40},
		{0.8, 4, 40, expectedG0_8_O4_L40},
		{0.8, 10, 40, expectedG0_8_O10_L40},
		{0, 1, 40, expectedG0_O1_L40},
		{0.4, 4, 20, expectedG0_4_O4_L20},
	} {
		params := &Params{Gamma: tc.gamma, Order: tc.order, Length: tc.length}
		t.Run(params.Mnemonic(), func(t *testing.T) {
			indicator := makeIndicator(t, params)
			if indicator.IsPrimed() || !math.IsNaN(indicator.Value()) || indicator.WarmupBars() != tc.length-1 {
				t.Fatal("incorrect initial state")
			}
			if len(tc.expected) != len(testInput) {
				t.Fatal("unexpected fixture length")
			}
			for i, sample := range testInput {
				wantPrimed := i >= tc.length-1
				actual := indicator.Update(sample)
				if indicator.IsPrimed() != wantPrimed || math.IsNaN(tc.expected[i]) == wantPrimed {
					t.Fatalf("bar %d: incorrect priming boundary", i)
				}
				assertValue(t, actual, tc.expected[i], i)
				assertValue(t, indicator.Value(), actual, i)
			}
		})
	}
}

func TestContinuationIndexResetAndInvalidSamples(t *testing.T) {
	t.Parallel()

	indicator := makeIndicator(t, nil)
	for range 2 {
		for i, sample := range testInput {
			before, primed := indicator.Value(), indicator.IsPrimed()
			if result, err := indicator.TryUpdate(math.NaN()); err != nil || !math.IsNaN(result) {
				t.Fatalf("bar %d: skipping NaN returned %v, %v", i, result, err)
			}
			for _, invalid := range []float64{math.Inf(1), math.Inf(-1)} {
				if _, err := indicator.TryUpdate(invalid); err == nil {
					t.Fatalf("bar %d: accepted %v", i, invalid)
				}
			}
			assertValue(t, indicator.Value(), before, i)
			if indicator.IsPrimed() != primed {
				t.Fatalf("bar %d: priming changed after an invalid or missing sample", i)
			}
			assertValue(t, indicator.Update(sample), expectedG0_8_O8_L40[i], i)
		}
		indicator.Reset()
		if indicator.IsPrimed() || !math.IsNaN(indicator.Value()) {
			t.Fatal("state survived reset")
		}
	}
}

func TestContinuationIndexLengthOneAndOverflow(t *testing.T) {
	t.Parallel()

	params := &Params{Gamma: 0, Order: 2, Length: 1}
	indicator := makeIndicator(t, params)
	first := indicator.Update(1)
	if !indicator.IsPrimed() || first <= 0 || indicator.Update(1) != first {
		t.Fatal("length one should prime immediately and retain the reference on a zero denominator")
	}
	indicator.Reset()
	control := makeIndicator(t, params)
	first = indicator.Update(1e308)
	control.Update(1e308)
	if _, err := indicator.TryUpdate(1e308); err == nil || indicator.Value() != first {
		t.Fatal("overflow did not preserve the last accepted output")
	}
	if indicator.Update(0) != control.Update(0) {
		t.Fatal("overflow changed the stream state")
	}

	for _, want := range []float64{1, -1} {
		params := DefaultParams()
		params.Length = 252
		saturation := makeIndicator(t, params)
		for i := range params.Length - 1 {
			assertValue(t, saturation.Update(0), math.NaN(), i)
		}
		if actual := saturation.Update(want * 100); actual != want {
			t.Fatalf("saturation: got %v, want %v", actual, want)
		}
	}
}

func TestContinuationIndexEntityUpdates(t *testing.T) {
	t.Parallel()

	params := DefaultParams()
	params.BarComponent = entities.BarOpenPrice
	barOpen := makeIndicator(t, params)
	scalar := makeIndicator(t, nil)
	quoteMid := makeIndicator(t, nil)
	tradePrice := makeIndicator(t, nil)
	barClose := makeIndicator(t, nil)
	for i, sample := range testOpen {
		stamp := time.Unix(int64(i), 0)
		bar := entities.Bar{Time: stamp, Open: sample, High: testHigh[i], Low: testLow[i], Close: testInput[i]}
		scalarOut := scalar.UpdateScalar(&entities.Scalar{Time: stamp, Value: sample})[0].(entities.Scalar)
		for _, output := range []core.Output{
			barOpen.UpdateBar(&bar),
			quoteMid.UpdateQuote(&entities.Quote{Time: stamp, Bid: sample - 1, Ask: sample + 1}),
			tradePrice.UpdateTrade(&entities.Trade{Time: stamp, Price: sample}),
		} {
			if len(output) != 1 || !output[0].(entities.Scalar).Time.Equal(stamp) {
				t.Fatalf("bar %d: wrong entity output", i)
			}
			assertValue(t, output[0].(entities.Scalar).Value, scalarOut.Value, i)
		}
		assertValue(t, barClose.UpdateBar(&bar)[0].(entities.Scalar).Value, expectedG0_8_O8_L40[i], i)
	}
}

func TestContinuationIndexMetadataAndMnemonic(t *testing.T) {
	t.Parallel()

	for _, tc := range []struct {
		bar    entities.BarComponent
		quote  entities.QuoteComponent
		trade  entities.TradeComponent
		suffix string
	}{
		{0, 0, 0, ""},
		{entities.BarOpenPrice, 0, 0, ", o"},
		{0, entities.QuoteBidPrice, 0, ", b"},
		{0, 0, entities.TradeVolume, ", v"},
		{entities.BarOpenPrice, entities.QuoteBidPrice, 0, ", o, b"},
		{entities.BarOpenPrice, 0, entities.TradeVolume, ", o, v"},
		{0, entities.QuoteBidPrice, entities.TradeVolume, ", b, v"},
	} {
		params := DefaultParams()
		params.BarComponent, params.QuoteComponent, params.TradeComponent = tc.bar, tc.quote, tc.trade
		want := fmt.Sprintf("coni(0.8, 8, 40%s)", tc.suffix)
		metadata := makeIndicator(t, params).Metadata()
		if params.Mnemonic() != want || metadata.Mnemonic != want || metadata.Description != "Continuation Index (CONI) "+want {
			t.Fatalf("metadata for %q: %+v", want, metadata)
		}
		if metadata.Identifier != core.ContinuationIndex || len(metadata.Outputs) != 1 {
			t.Fatalf("wrong identifier or output count: %+v", metadata)
		}
		output := metadata.Outputs[0]
		if output.Kind != int(Value) || output.Shape != shape.Scalar || output.Mnemonic != want {
			t.Fatalf("wrong output metadata: %+v", output)
		}
	}
}
