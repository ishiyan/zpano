package rsihann

import (
	"fmt"
	"math"
	"testing"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
	"zpano/indicators/core/outputs/shape"
)

func newSubject(t *testing.T, params *Params) *RsiHann {
	t.Helper()
	indicator, err := NewRsiHann(params)
	if err != nil {
		t.Fatal(err)
	}
	return indicator
}

func compare(t *testing.T, i int, actual, expected float64) {
	t.Helper()
	if math.IsNaN(expected) {
		if !math.IsNaN(actual) {
			t.Fatalf("sample %d: got %g, want NaN", i, actual)
		}
	} else if math.IsNaN(actual) || math.Abs(actual-expected) > 1e-14 || math.Abs(actual) > 1.0 {
		t.Fatalf("sample %d: got %.17g, want %.17g", i, actual, expected)
	}
}

func TestRsiHannReferenceSeries(t *testing.T) {
	t.Parallel()
	cases := []struct {
		length   int
		expected []float64
	}{
		{1, expectedL1}, {2, expectedL2}, {3, expectedL3}, {5, expectedL5},
		{8, expectedL8}, {10, expectedL10}, {14, expectedL14}, {20, expectedL20},
		{30, expectedL30}, {126, expectedL126}, {251, expectedL251}, {252, expectedL252},
	}
	for _, testCase := range cases {
		t.Run(fmt.Sprint(testCase.length), func(t *testing.T) {
			indicator := newSubject(t, &Params{Length: testCase.length})
			if indicator.WarmupBars() != testCase.length || len(testCase.expected) != len(testInput) {
				t.Fatal("invalid warmup or fixture length")
			}
			for i, sample := range testInput {
				compare(t, i, indicator.Update(sample), testCase.expected[i])
				compare(t, i, indicator.Value(), testCase.expected[i])
				if indicator.IsPrimed() != (i >= testCase.length) {
					t.Fatalf("sample %d: unexpected priming state", i)
				}
			}
		})
	}
}

func TestRsiHannFlatWindowsAndReset(t *testing.T) {
	t.Parallel()
	indicator := newSubject(t, &Params{Length: 3})
	for i, sample := range []float64{-2, -1, 0} {
		compare(t, i, indicator.Update(sample), math.NaN())
	}
	for i := range 4 {
		compare(t, i, indicator.Update(1), 1)
	}
	indicator.Reset()
	if indicator.IsPrimed() || !math.IsNaN(indicator.Value()) {
		t.Fatal("reset should restore warmup")
	}
	for i := range 3 {
		compare(t, i, indicator.Update(1), math.NaN())
	}
	compare(t, 3, indicator.Update(1), 0)

	indicator = newSubject(t, DefaultParams())
	first := make([]float64, len(testInput))
	for i, sample := range testInput {
		first[i] = indicator.Update(sample)
	}
	indicator.Reset()
	for i, sample := range testInput {
		compare(t, i, indicator.Update(sample), first[i])
	}
}

func TestRsiHannRejectsInvalidUpdates(t *testing.T) {
	t.Parallel()
	indicator := newSubject(t, &Params{Length: 2})
	compare(t, 0, indicator.Update(-1e308), math.NaN())
	for _, sample := range []float64{math.NaN(), math.Inf(1), math.Inf(-1), 1e308} {
		if _, err := indicator.TryUpdate(sample); err == nil {
			t.Fatalf("accepted invalid sample %g", sample)
		}
	}
	compare(t, 1, indicator.Update(-1e308), math.NaN())
	compare(t, 2, indicator.Update(-1e308), 0)

	indicator = newSubject(t, &Params{Length: 1})
	indicator.Update(0)
	compare(t, 1, indicator.Update(1), 1)
	if _, err := indicator.TryUpdate(1e308); err == nil {
		t.Fatal("accepted overflowing weighted change")
	}
	if !indicator.IsPrimed() || indicator.Value() != 1.0 {
		t.Fatal("rejected update changed the current state")
	}
	compare(t, 2, indicator.Update(1), 1)
}

func TestRsiHannBarInput(t *testing.T) {
	t.Parallel()
	indicator := newSubject(t, DefaultParams())
	for i, closePrice := range testInput {
		timestamp := time.Unix(int64(i), 0)
		output := indicator.UpdateBar(&entities.Bar{
			Time: timestamp, Open: testOpen[i], High: testHigh[i], Low: testLow[i], Close: closePrice,
		})
		scalar := output[0].(entities.Scalar)
		if !scalar.Time.Equal(timestamp) {
			t.Fatalf("sample %d: timestamp changed", i)
		}
		compare(t, i, scalar.Value, expectedL14[i])
	}
}

func TestRsiHannConfiguredInputs(t *testing.T) {
	t.Parallel()
	indicator := newSubject(t, &Params{Length: 1, BarComponent: entities.BarOpenPrice,
		QuoteComponent: entities.QuoteBidPrice, TradeComponent: entities.TradeVolume})
	timestamp := time.Unix(10, 0)
	cases := []struct {
		name   string
		update func(float64, float64) core.Output
	}{
		{"bar", func(sample, alternate float64) core.Output {
			return indicator.UpdateBar(&entities.Bar{Time: timestamp, Open: sample, Close: alternate})
		}},
		{"quote", func(sample, alternate float64) core.Output {
			return indicator.UpdateQuote(&entities.Quote{Time: timestamp, Bid: sample, Ask: alternate})
		}},
		{"trade", func(sample, alternate float64) core.Output {
			return indicator.UpdateTrade(&entities.Trade{Time: timestamp, Price: alternate, Volume: sample})
		}},
		{"scalar", func(sample, _ float64) core.Output {
			return indicator.UpdateScalar(&entities.Scalar{Time: timestamp, Value: sample})
		}},
	}
	for _, testCase := range cases {
		t.Run(testCase.name, func(t *testing.T) {
			indicator.Reset()
			compare(t, 0, testCase.update(1, 9)[0].(entities.Scalar).Value, math.NaN())
			scalar := testCase.update(2, 5)[0].(entities.Scalar)
			compare(t, 1, scalar.Value, 1)
			if !scalar.Time.Equal(timestamp) {
				t.Fatal("timestamp changed")
			}
		})
	}
}

func TestRsiHannMetadata(t *testing.T) {
	t.Parallel()
	const open = entities.BarOpenPrice
	const bid = entities.QuoteBidPrice
	const volume = entities.TradeVolume
	for _, testCase := range []struct {
		params Params
		want   string
	}{
		{*DefaultParams(), "rsih(14)"},
		{Params{14, open, 0, 0}, "rsih(14, o)"},
		{Params{14, 0, bid, 0}, "rsih(14, b)"},
		{Params{14, 0, 0, volume}, "rsih(14, v)"},
		{Params{14, open, bid, 0}, "rsih(14, o, b)"},
		{Params{14, open, 0, volume}, "rsih(14, o, v)"},
		{Params{14, 0, bid, volume}, "rsih(14, b, v)"},
	} {
		t.Run(testCase.want, func(t *testing.T) {
			metadata := newSubject(t, &testCase.params).Metadata()
			if metadata.Identifier != core.RsiHann || metadata.Mnemonic != testCase.want || len(metadata.Outputs) != 1 {
				t.Fatalf("unexpected metadata: %+v", metadata)
			}
			output := metadata.Outputs[0]
			if output.Kind != int(Value) || output.Shape != shape.Scalar || output.Mnemonic != testCase.want {
				t.Fatalf("unexpected output metadata: %+v", output)
			}
		})
	}
}
