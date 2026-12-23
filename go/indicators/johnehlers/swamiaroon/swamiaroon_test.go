//nolint:testpackage
package swamiaroon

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

func testIndicator(t *testing.T, params *Params) *SwamiAroon {
	t.Helper()
	indicator, err := NewSwamiAroon(params)
	if err != nil {
		t.Fatal(err)
	}
	return indicator
}

func TestSwamiAroonReference(t *testing.T) {
	t.Parallel()
	for _, testCase := range []struct {
		minimum, maximum   int
		heatmap            [][]float64
		minimums, maximums []float64
	}{
		{8, 48, expectedP08_P148_HEATMAP, expectedP08_P148_MIN, expectedP08_P148_MAX},
		{12, 48, expectedP012_P148_HEATMAP, expectedP012_P148_MIN, expectedP012_P148_MAX},
		{4, 60, expectedP04_P160_HEATMAP, expectedP04_P160_MIN, expectedP04_P160_MAX},
		{8, 24, expectedP08_P124_HEATMAP, expectedP08_P124_MIN, expectedP08_P124_MAX},
		{24, 48, expectedP024_P148_HEATMAP, expectedP024_P148_MIN, expectedP024_P148_MAX},
		{4, 4, expectedP04_P14_HEATMAP, expectedP04_P14_MIN, expectedP04_P14_MAX},
		{60, 60, expectedP060_P160_HEATMAP, expectedP060_P160_MIN, expectedP060_P160_MAX},
		{12, 32, expectedP012_P132_HEATMAP, expectedP012_P132_MIN, expectedP012_P132_MAX},
	} {
		params := &Params{MinPeriod: testCase.minimum, MaxPeriod: testCase.maximum}
		t.Run(params.Mnemonic(), func(t *testing.T) {
			indicator := testIndicator(t, params)
			if indicator.WarmupBars() != 60 {
				t.Fatalf("warmup = %d, want 60", indicator.WarmupBars())
			}
			width := testCase.maximum - testCase.minimum + 1
			for index, close := range testInput {
				stamp := time.Unix(int64(index), 0)
				bar := &entities.Bar{Time: stamp, Open: testOpen[index], High: testHigh[index], Low: testLow[index], Close: close}
				output := indicator.UpdateBar(bar)
				if len(output) != 1 {
					t.Fatalf("bar %d: got %d outputs, want 1", index, len(output))
				}
				column := output[0].(*outputs.Heatmap)
				if column.Time != stamp || column.ParameterFirst != float64(testCase.minimum) ||
					column.ParameterLast != float64(testCase.maximum) || column.ParameterResolution != 1 {
					t.Fatalf("bar %d: incorrect column geometry or time: %v", index, column)
				}
				values, lower, upper := testCase.heatmap[index], testCase.minimums[index], testCase.maximums[index]
				if len(values) != width || indicator.IsPrimed() != (index >= 60) {
					t.Fatalf("bar %d: wrong width or primed state", index)
				}
				if index < 60 {
					if !column.IsEmpty() || !math.IsNaN(column.ValueMin) || !math.IsNaN(column.ValueMax) ||
						!math.IsNaN(lower) || !math.IsNaN(upper) {
						t.Fatalf("bar %d: expected empty column and NaN bounds", index)
					}
					for _, value := range values {
						if !math.IsNaN(value) {
							t.Fatalf("bar %d: expected NaN fixture value, got %v", index, value)
						}
					}
				} else if !slices.Equal(column.Values, values) || column.ValueMin != lower || column.ValueMax != upper {
					t.Fatalf("bar %d: got %v, want values %v and bounds [%v, %v]", index, column, values, lower, upper)
				}
			}
			if indicator.SamplesSeen() != 252 {
				t.Fatalf("accepted samples = %d, want 252", indicator.SamplesSeen())
			}
		})
	}
}

func TestSwamiAroonRetainedAgesMissingInputAndReset(t *testing.T) {
	t.Parallel()
	indicator := testIndicator(t, &Params{MinPeriod: 4, MaxPeriod: 4})
	stamp := time.Unix(123, 0)
	for range 2 {
		if indicator.IsPrimed() || indicator.SamplesSeen() != 0 || !indicator.Update(math.NaN(), stamp).IsEmpty() {
			t.Fatal("reset state should be empty and skip NaN")
		}
		for value := range 56 {
			if !indicator.Update(float64(value), stamp).IsEmpty() {
				t.Fatal("warm-up produced a column")
			}
		}
		for _, value := range []float64{100, 70, 90, 60} {
			if !indicator.Update(value, stamp).IsEmpty() {
				t.Fatal("warm-up produced a column")
			}
		}
		first := indicator.Update(65, stamp)
		if !slices.Equal(first.Values, []float64{0}) {
			t.Fatalf("first column = %v, want [0]", first.Values)
		}
		if missing := indicator.UpdateHLC(0, math.NaN(), -1, stamp); !missing.IsEmpty() || missing.Time != stamp {
			t.Fatal("NaN should produce an empty timestamped column")
		}
		if _, err := indicator.TryUpdate(math.Inf(1), stamp); err == nil {
			t.Fatal("accepted an infinite price")
		}
		if _, err := indicator.TryUpdateHLC(math.NaN(), math.Inf(1), 0, stamp); err == nil {
			t.Fatal("NaN hid an infinite price")
		}
		if _, err := indicator.TryUpdateHLC(2, 1, 0, stamp); err == nil {
			t.Fatal("accepted an invalid HLC observation")
		}
		if !indicator.IsPrimed() || indicator.SamplesSeen() != 61 {
			t.Fatal("skipped or invalid samples changed the indicator state")
		}
		second := indicator.Update(-1, stamp)
		if !slices.Equal(second.Values, []float64{1}) || !slices.Equal(first.Values, []float64{0}) {
			t.Fatalf("columns = %v and %v, want [0] and [1]", first.Values, second.Values)
		}
		second.Values[0] = -1
		if first.Values[0] != 0 {
			t.Fatal("two columns share their values")
		}
		indicator.Reset()
	}
}

func TestSwamiAroonMetadataAndEntityRouting(t *testing.T) {
	t.Parallel()
	metadata := testIndicator(t, nil).Metadata()
	if metadata.Identifier != core.SwamiAroon || metadata.Mnemonic != "swaaro(8, 48)" ||
		metadata.Description != "Swami Aroon (SWAARO) swaaro(8, 48)" || len(metadata.Outputs) != 1 ||
		metadata.Outputs[0].Mnemonic != metadata.Mnemonic || metadata.Outputs[0].Shape != shape.Heatmap ||
		metadata.Outputs[0].Kind != int(Value) {
		t.Fatalf("incorrect metadata: %+v", metadata)
	}

	params := &Params{MinPeriod: 4, MaxPeriod: 60}
	indicator, control := testIndicator(t, params), testIndicator(t, params)
	stamp := time.Unix(123, 0)
	for range 60 {
		indicator.Update(3, stamp)
		control.Update(3, stamp)
	}
	for _, testCase := range []struct {
		update           func() core.Output
		close, high, low float64
	}{
		{func() core.Output { return indicator.UpdateScalar(&entities.Scalar{Time: stamp, Value: 3}) }, 3, 3, 3},
		{func() core.Output {
			return indicator.UpdateBar(&entities.Bar{Time: stamp, Open: math.NaN(), High: 8, Low: -1, Close: 0, Volume: math.NaN()})
		}, 0, 8, -1},
		{func() core.Output { return indicator.UpdateQuote(&entities.Quote{Time: stamp, Bid: 2, Ask: 6}) }, 4, 4, 4},
		{func() core.Output { return indicator.UpdateTrade(&entities.Trade{Time: stamp, Price: 3, Volume: 100}) }, 3, 3, 3},
	} {
		column := testCase.update()[0].(*outputs.Heatmap)
		want := control.UpdateHLC(testCase.close, testCase.high, testCase.low, stamp)
		if column.Time != stamp || !slices.Equal(column.Values, want.Values) {
			t.Fatalf("entity update = %v, want %v", column, want)
		}
	}
}
