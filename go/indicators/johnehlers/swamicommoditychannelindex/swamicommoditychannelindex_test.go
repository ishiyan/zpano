package swamicommoditychannelindex

import (
	"math"
	"slices"
	"testing"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
	"zpano/indicators/core/outputs"
	"zpano/indicators/core/outputs/shape"
)

func testIndicator(t *testing.T, params *Params) *SwamiCommodityChannelIndex {
	t.Helper()
	indicator, err := NewSwamiCommodityChannelIndex(params)
	if err != nil {
		t.Fatal(err)
	}
	return indicator
}

func TestSwamiCommodityChannelIndexReference(t *testing.T) {
	cases := []struct {
		params         Params
		heatmap        [][]float64
		minima, maxima []float64
	}{
		{Params{MinPeriod: 12, MaxPeriod: 48, Alpha: 0.33},
			expectedP012_P148_A0_33_HEATMAP, expectedP012_P148_A0_33_MIN, expectedP012_P148_A0_33_MAX},
		{Params{MinPeriod: 2, MaxPeriod: 48, Alpha: 0.33},
			expectedP02_P148_A0_33_HEATMAP, expectedP02_P148_A0_33_MIN, expectedP02_P148_A0_33_MAX},
		{Params{MinPeriod: 12, MaxPeriod: 24, Alpha: 0.33},
			expectedP012_P124_A0_33_HEATMAP, expectedP012_P124_A0_33_MIN, expectedP012_P124_A0_33_MAX},
		{Params{MinPeriod: 48, MaxPeriod: 48, Alpha: 0.33},
			expectedP048_P148_A0_33_HEATMAP, expectedP048_P148_A0_33_MIN, expectedP048_P148_A0_33_MAX},
		{Params{MinPeriod: 12, MaxPeriod: 48, Alpha: 0.1},
			expectedP012_P148_A0_1_HEATMAP, expectedP012_P148_A0_1_MIN, expectedP012_P148_A0_1_MAX},
		{Params{MinPeriod: 12, MaxPeriod: 48, Alpha: 0.5},
			expectedP012_P148_A0_5_HEATMAP, expectedP012_P148_A0_5_MIN, expectedP012_P148_A0_5_MAX},
		{Params{MinPeriod: 12, MaxPeriod: 48, Alpha: 1},
			expectedP012_P148_A1_HEATMAP, expectedP012_P148_A1_MIN, expectedP012_P148_A1_MAX},
		{Params{MinPeriod: 12, MaxPeriod: 252, Alpha: 0.33},
			expectedP012_P1252_A0_33_HEATMAP, expectedP012_P1252_A0_33_MIN, expectedP012_P1252_A0_33_MAX},
	}
	tstamp := time.Unix(123, 0)
	for _, testCase := range cases {
		t.Run(testCase.params.Mnemonic(), func(t *testing.T) {
			indicator := testIndicator(t, &testCase.params)
			minimum, maximum := testCase.params.MinPeriod, testCase.params.MaxPeriod
			if indicator.WarmupBars() != maximum-1 {
				t.Fatal("incorrect warm-up")
			}
			for i, close := range testInput {
				result := indicator.UpdateBar(&entities.Bar{
					Time: tstamp, Open: testOpen[i], High: testHigh[i], Low: testLow[i], Close: close,
				})
				if len(result) != 1 {
					t.Fatalf("bar %d: want one output, got %d", i, len(result))
				}
				column := result[0].(*outputs.Heatmap)
				expected, lower, upper := testCase.heatmap[i], testCase.minima[i], testCase.maxima[i]
				if column.Time != tstamp || column.ParameterFirst != float64(minimum) ||
					column.ParameterLast != float64(maximum) || column.ParameterResolution != 1 {
					t.Fatalf("bar %d: incorrect heatmap axes or timestamp: %v", i, column)
				}
				if len(expected) != maximum-minimum+1 || indicator.IsPrimed() != (i >= maximum-1) {
					t.Fatalf("bar %d: incorrect fixture width or priming", i)
				}
				if i < maximum-1 {
					if !column.IsEmpty() || !math.IsNaN(column.ValueMin) || !math.IsNaN(column.ValueMax) ||
						!math.IsNaN(lower) || !math.IsNaN(upper) {
						t.Fatalf("bar %d: expected an empty heatmap with NaN bounds", i)
					}
					for _, target := range expected {
						if !math.IsNaN(target) {
							t.Fatalf("bar %d: fixture contains a value during warm-up", i)
						}
					}
					continue
				}
				if len(column.Values) != len(expected) {
					t.Fatalf("bar %d: width %d, want %d", i, len(column.Values), len(expected))
				}
				for j, target := range expected {
					if !isFinite(target) || !isFinite(column.Values[j]) || math.Abs(column.Values[j]-target) > 1e-13 {
						t.Fatalf("bar %d bin %d: got %.17g, want %.17g", i, j, column.Values[j], target)
					}
				}
				if !isFinite(lower) || !isFinite(upper) ||
					math.Abs(column.ValueMin-lower) > 1e-13 || math.Abs(column.ValueMax-upper) > 1e-13 ||
					column.ValueMin != slices.Min(column.Values) || column.ValueMax != slices.Max(column.Values) {
					t.Fatalf("bar %d: bounds (%g, %g), want (%g, %g)", i, column.ValueMin, column.ValueMax, lower, upper)
				}
			}
			if indicator.SamplesSeen() != len(testInput) {
				t.Fatal("incorrect accepted sample count")
			}
		})
	}
}

func TestSwamiCommodityChannelIndexStartupAndReset(t *testing.T) {
	indicator := testIndicator(t, &Params{MinPeriod: 2, MaxPeriod: 4, Alpha: 0.5})
	tstamp := time.Unix(123, 0)
	for range 2 {
		for range 3 {
			if !indicator.Update(-10, tstamp).IsEmpty() {
				t.Fatal("published an incomplete period bank")
			}
		}
		column := indicator.Update(-10, tstamp)
		want := []float64{0.4375, 0.375, 0.25}
		if !slices.Equal(column.Values, want) {
			t.Fatalf("first column = %v, want %v", column.Values, want)
		}
		if !indicator.UpdateHLC(0, math.NaN(), -1, tstamp).IsEmpty() {
			t.Fatal("missing HLC input returned a populated column")
		}
		if _, err := indicator.TryUpdateHLC(2, 1, -1, tstamp); err == nil {
			t.Fatal("accepted invalid HLC order")
		}
		if _, err := indicator.TryUpdate(math.Inf(1), tstamp); err == nil {
			t.Fatal("accepted infinity")
		}
		if _, err := indicator.TryUpdateHLC(1e308, 1e308, 1e308, tstamp); err == nil {
			t.Fatal("accepted overflowing typical price")
		}
		if !indicator.IsPrimed() || indicator.SamplesSeen() != 4 {
			t.Fatal("rejected or missing inputs changed state")
		}
		if actual := indicator.Update(-10, tstamp).Values; !slices.Equal(actual, []float64{0.46875, 0.4375, 0.375}) {
			t.Fatalf("resumed column = %v", actual)
		}
		if !slices.Equal(column.Values, want) {
			t.Fatal("later updates modified an earlier column")
		}
		column.Values[0] = -1
		if actual := indicator.Update(-10, tstamp).Values; !slices.Equal(actual, []float64{0.484375, 0.46875, 0.4375}) {
			t.Fatalf("modifying an earlier column changed state: %v", actual)
		}

		indicator.Reset()
		if indicator.IsPrimed() || indicator.SamplesSeen() != 0 {
			t.Fatal("reset did not restore warm-up")
		}
	}
}

func TestSwamiCommodityChannelIndexRejectsOverflow(t *testing.T) {
	params := &Params{MinPeriod: 2, MaxPeriod: 2, Alpha: 0.33}
	indicator, control := testIndicator(t, params), testIndicator(t, params)
	var stamp time.Time
	indicator.Update(1e308, stamp)
	control.Update(1e308, stamp)
	if _, err := indicator.TryUpdate(1e308, stamp); err == nil || indicator.SamplesSeen() != 1 {
		t.Fatal("overflow must leave the window intact")
	}
	if !slices.Equal(indicator.Update(0, stamp).Values, control.Update(0, stamp).Values) {
		t.Fatal("overflow changed the next result")
	}
}

func TestSwamiCommodityChannelIndexClipsAfterSmoothing(t *testing.T) {
	indicator := testIndicator(t, &Params{MinPeriod: 12, MaxPeriod: 12, Alpha: 0.33})
	var stamp time.Time
	for range 30 {
		indicator.Update(10, stamp)
	}
	if values := indicator.Update(100, stamp).Values; !slices.Equal(values, []float64{1}) {
		t.Fatalf("CCI impulse should saturate the smoothed color, got %v", values)
	}
}

func TestSwamiCommodityChannelIndexMetadataAndRouting(t *testing.T) {
	indicator := testIndicator(t, nil)
	metadata := indicator.Metadata()
	if metadata.Identifier != core.SwamiCommodityChannelIndex || metadata.Mnemonic != "swacci(12, 48, 0.33)" ||
		len(metadata.Outputs) != 1 || metadata.Outputs[0].Mnemonic != metadata.Mnemonic ||
		metadata.Outputs[0].Shape != shape.Heatmap || metadata.Outputs[0].Kind != int(Value) {
		t.Fatalf("incorrect metadata: %+v", metadata)
	}

	params := &Params{MinPeriod: 2, MaxPeriod: 2, Alpha: 0.33}
	indicator, control := testIndicator(t, params), testIndicator(t, params)
	stamp := time.Unix(123, 0)
	// Feed the bar after priming so the typical price is visible on the public column.
	for _, testCase := range []struct {
		update func() core.Output
		price  float64
	}{
		{func() core.Output { return indicator.UpdateScalar(&entities.Scalar{Time: stamp, Value: 2}) }, 2},
		{func() core.Output {
			return indicator.UpdateBar(&entities.Bar{Time: stamp, Open: math.NaN(), High: 5, Low: -1, Close: 0, Volume: math.NaN()})
		}, 4.0 / 3.0},
		{func() core.Output { return indicator.UpdateQuote(&entities.Quote{Time: stamp, Bid: 2, Ask: 6}) }, 4},
		{func() core.Output { return indicator.UpdateTrade(&entities.Trade{Time: stamp, Price: 3, Volume: 100}) }, 3},
	} {
		column := testCase.update()[0].(*outputs.Heatmap)
		target := control.Update(testCase.price, stamp)
		if column.Time != stamp || !slices.Equal(column.Values, target.Values) {
			t.Fatalf("entity update = %v, want %v", column, target)
		}
	}
}
