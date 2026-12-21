package myrsi

import (
	"math"
	"testing"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
	"zpano/indicators/core/outputs/shape"
)

func compare(t *testing.T, index int, actual, expected float64) {
	t.Helper()
	if math.IsNaN(expected) {
		if !math.IsNaN(actual) {
			t.Fatalf("sample %d: got %g, want NaN", index, actual)
		}
	} else if !isFinite(actual) || math.Abs(actual-expected) > 1e-13 {
		t.Fatalf("sample %d: got %.16g, want %.16g", index, actual, expected)
	}
}

func subject(t *testing.T, params *Params) *MyRsi {
	t.Helper()
	indicator, err := NewMyRsi(params)
	if err != nil {
		t.Fatal(err)
	}
	return indicator
}

func TestReferenceSeries(t *testing.T) {
	t.Parallel()
	cases := []struct {
		smoothLength float64
		rsiLength    int
		expected     []float64
	}{
		{8, 10, expectedS8_R10},
		{3, 1, expectedS3_R1},
		{3, 2, expectedS3_R2},
		{3, 5, expectedS3_R5},
		{3, 10, expectedS3_R10},
		{5, 10, expectedS5_R10},
		{10, 10, expectedS10_R10},
		{8.5, 10, expectedS8_5_R10},
		{20, 10, expectedS20_R10},
		{8, 5, expectedS8_R5},
		{8, 8, expectedS8_R8},
		{8, 14, expectedS8_R14},
		{8, 20, expectedS8_R20},
		{8, 30, expectedS8_R30},
		{10, 20, expectedS10_R20},
		{20, 40, expectedS20_R40},
		{40, 80, expectedS40_R80},
		{8, 250, expectedS8_R250},
		{8, 251, expectedS8_R251},
		{252, 10, expectedS252_R10},
	}
	for _, testCase := range cases {
		params := &Params{SmoothLength: testCase.smoothLength, RsiLength: testCase.rsiLength}
		t.Run(params.Mnemonic(), func(t *testing.T) {
			indicator := subject(t, params)
			if indicator.SmoothLength() != testCase.smoothLength || indicator.WarmupBars() != testCase.rsiLength+1 {
				t.Fatal("unexpected configuration")
			}
			if len(testInput) != len(testCase.expected) {
				t.Fatal("mismatched fixture lengths")
			}
			for i, sample := range testInput {
				compare(t, i, indicator.Update(sample), testCase.expected[i])
				compare(t, i, indicator.Value(), testCase.expected[i])
				if indicator.IsPrimed() != (i >= indicator.WarmupBars()) {
					t.Fatalf("sample %d: unexpected priming state", i)
				}
			}
		})
	}
}

func TestFullSwingFlatWindowAndReset(t *testing.T) {
	t.Parallel()
	for _, sign := range []float64{1, -1} {
		indicator := subject(t, DefaultParams())
		for i := range 80 {
			actual := indicator.Update(sign * float64(i))
			if i >= 70 {
				compare(t, i, actual, sign)
			}
		}
	}

	indicator := subject(t, &Params{SmoothLength: 3, RsiLength: 1})
	previousFiltered, previousValue := math.NaN(), math.NaN()
	retainedTies := 0
	for i := range 321 {
		value := indicator.Update(float64(min(i, 20)))
		filtered := indicator.FilteredValue()
		if i > 2 && filtered == previousFiltered {
			if value != previousValue || math.Abs(value) != 1 {
				t.Fatalf("sample %d: did not retain the direction on a flat window", i)
			}
			retainedTies++
		}
		previousFiltered, previousValue = filtered, value
	}
	if retainedTies == 0 {
		t.Fatal("expected an exactly flat window")
	}
	indicator.Reset()
	if indicator.IsPrimed() || !math.IsNaN(indicator.Value()) || !math.IsNaN(indicator.FilteredValue()) {
		t.Fatal("reset must restore warmup")
	}
	compare(t, 0, indicator.Update(0), math.NaN())
	compare(t, 0, indicator.FilteredValue(), math.NaN())
	compare(t, 1, indicator.Update(0), math.NaN())
	compare(t, 1, indicator.FilteredValue(), 0)
	compare(t, 2, indicator.Update(0), 0)

	indicator = subject(t, &Params{SmoothLength: 8.5, RsiLength: 10})
	for range 2 {
		for i, sample := range testInput {
			compare(t, i, indicator.Update(sample), expectedS8_5_R10[i])
		}
		indicator.Reset()
	}
}

func TestRejectedUpdatesLeaveStateIntact(t *testing.T) {
	t.Parallel()
	params := &Params{SmoothLength: 8, RsiLength: 2}
	indicator, control := subject(t, params), subject(t, params)
	compare(t, 0, indicator.Update(1e308), control.Update(1e308))
	if _, err := indicator.TryUpdate(1e308); err == nil {
		t.Fatal("accepted pair addition overflow")
	}
	compare(t, 0, indicator.FilteredValue(), math.NaN())
	for i, sample := range []float64{-1e308, 0, 0, 0, 0} {
		compare(t, i+1, indicator.Update(sample), control.Update(sample))
		compare(t, i+1, indicator.FilteredValue(), control.FilteredValue())
	}

	indicator = subject(t, DefaultParams())
	for i, sample := range testInput {
		if i == 0 || i == 9 || i == 15 {
			oldValue, oldFiltered := indicator.Value(), indicator.FilteredValue()
			for _, invalid := range []float64{math.NaN(), math.Inf(1), math.Inf(-1)} {
				if _, err := indicator.TryUpdate(invalid); err == nil {
					t.Fatal("accepted nonfinite sample")
				}
				compare(t, i, indicator.Value(), oldValue)
				compare(t, i, indicator.FilteredValue(), oldFiltered)
			}
		}
		compare(t, i, indicator.Update(sample), expectedS8_R10[i])
	}
}

func TestEntityInputsPreserveTimestamps(t *testing.T) {
	t.Parallel()
	params := DefaultParams()
	params.BarComponent, params.QuoteComponent, params.TradeComponent = entities.BarOpenPrice, entities.QuoteBidPrice, entities.TradeVolume
	indicator := subject(t, params)
	updates := []func(time.Time, float64) core.Output{
		func(at time.Time, sample float64) core.Output {
			return indicator.UpdateScalar(&entities.Scalar{Time: at, Value: sample})
		},
		func(at time.Time, sample float64) core.Output {
			return indicator.UpdateBar(&entities.Bar{Time: at, Open: sample})
		},
		func(at time.Time, sample float64) core.Output {
			return indicator.UpdateQuote(&entities.Quote{Time: at, Bid: sample})
		},
		func(at time.Time, sample float64) core.Output {
			return indicator.UpdateTrade(&entities.Trade{Time: at, Volume: sample})
		},
	}
	for _, update := range updates {
		indicator.Reset()
		for i, sample := range testInput {
			at := time.Unix(int64(i), 0)
			output := update(at, sample)
			if len(output) != 1 {
				t.Fatalf("got %d outputs, want 1", len(output))
			}
			scalar, ok := output[0].(entities.Scalar)
			if !ok || !scalar.Time.Equal(at) {
				t.Fatalf("invalid scalar output for sample %d", i)
			}
			compare(t, i, scalar.Value, expectedS8_R10[i])
		}
	}
}

func TestMnemonicMetadata(t *testing.T) {
	t.Parallel()
	bar, quote, trade := entities.BarOpenPrice, entities.QuoteBidPrice, entities.TradeVolume
	for _, testCase := range []struct {
		bar    entities.BarComponent
		quote  entities.QuoteComponent
		trade  entities.TradeComponent
		suffix string
	}{
		{0, 0, 0, ""}, {bar, 0, 0, ", o"}, {0, quote, 0, ", b"}, {0, 0, trade, ", v"},
		{bar, quote, 0, ", o, b"}, {bar, 0, trade, ", o, v"}, {0, quote, trade, ", b, v"},
	} {
		params := &Params{SmoothLength: 8.5, RsiLength: 10, BarComponent: testCase.bar,
			QuoteComponent: testCase.quote, TradeComponent: testCase.trade}
		want := "myrsi(8.5, 10" + testCase.suffix + ")"
		metadata := subject(t, params).Metadata()
		if metadata.Identifier != core.MyRsi || metadata.Mnemonic != want ||
			metadata.Description != "My RSI (MYRSI) "+want || len(metadata.Outputs) != 1 {
			t.Fatalf("unexpected metadata: %+v", metadata)
		}
		output := metadata.Outputs[0]
		if output.Shape != shape.Scalar || output.Kind != int(Value) || output.Mnemonic != want {
			t.Fatalf("unexpected output metadata: %+v", output)
		}
	}
}
