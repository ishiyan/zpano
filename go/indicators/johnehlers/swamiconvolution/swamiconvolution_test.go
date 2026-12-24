package swamiconvolution

import (
	"fmt"
	"math"
	"slices"
	"testing"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
	"zpano/indicators/core/outputs"
	"zpano/indicators/core/outputs/shape"
)

func TestSwamiConvolutionReference(t *testing.T) {
	t.Parallel()
	cases := []struct {
		minimum, maximum                 int
		shortest, longest                float64
		heatmap                          [][]float64
		minima, maxima                   []float64
		correlation, strength, direction [][]float64
	}{
		{3, 48, 40, 80, expectedP03_P148_LP40_HP80_HEATMAP, expectedP03_P148_LP40_HP80_MIN, expectedP03_P148_LP40_HP80_MAX,
			expectedP03_P148_LP40_HP80_CORRELATION, expectedP03_P148_LP40_HP80_STRENGTH, expectedP03_P148_LP40_HP80_DIRECTION},
		{3, 48, 10, 48, expectedP03_P148_LP10_HP48_HEATMAP, expectedP03_P148_LP10_HP48_MIN, expectedP03_P148_LP10_HP48_MAX,
			expectedP03_P148_LP10_HP48_CORRELATION, expectedP03_P148_LP10_HP48_STRENGTH, expectedP03_P148_LP10_HP48_DIRECTION},
		{3, 48, 20, 80, expectedP03_P148_LP20_HP80_HEATMAP, expectedP03_P148_LP20_HP80_MIN, expectedP03_P148_LP20_HP80_MAX,
			expectedP03_P148_LP20_HP80_CORRELATION, expectedP03_P148_LP20_HP80_STRENGTH, expectedP03_P148_LP20_HP80_DIRECTION},
		{3, 48, 40.5, 80, expectedP03_P148_LP40_5_HP80_HEATMAP, expectedP03_P148_LP40_5_HP80_MIN, expectedP03_P148_LP40_5_HP80_MAX,
			expectedP03_P148_LP40_5_HP80_CORRELATION, expectedP03_P148_LP40_5_HP80_STRENGTH, expectedP03_P148_LP40_5_HP80_DIRECTION},
		{3, 24, 40, 80, expectedP03_P124_LP40_HP80_HEATMAP, expectedP03_P124_LP40_HP80_MIN, expectedP03_P124_LP40_HP80_MAX,
			expectedP03_P124_LP40_HP80_CORRELATION, expectedP03_P124_LP40_HP80_STRENGTH, expectedP03_P124_LP40_HP80_DIRECTION},
		{3, 3, 10, 48, expectedP03_P13_LP10_HP48_HEATMAP, expectedP03_P13_LP10_HP48_MIN, expectedP03_P13_LP10_HP48_MAX,
			expectedP03_P13_LP10_HP48_CORRELATION, expectedP03_P13_LP10_HP48_STRENGTH, expectedP03_P13_LP10_HP48_DIRECTION},
		{24, 48, 40, 80, expectedP024_P148_LP40_HP80_HEATMAP, expectedP024_P148_LP40_HP80_MIN, expectedP024_P148_LP40_HP80_MAX,
			expectedP024_P148_LP40_HP80_CORRELATION, expectedP024_P148_LP40_HP80_STRENGTH, expectedP024_P148_LP40_HP80_DIRECTION},
		{3, 48, 40, 160, expectedP03_P148_LP40_HP160_HEATMAP, expectedP03_P148_LP40_HP160_MIN, expectedP03_P148_LP40_HP160_MAX,
			expectedP03_P148_LP40_HP160_CORRELATION, expectedP03_P148_LP40_HP160_STRENGTH, expectedP03_P148_LP40_HP160_DIRECTION},
	}
	stamp := time.Date(2020, 1, 2, 0, 0, 0, 0, time.UTC)
	for _, example := range cases {
		name := fmt.Sprintf("%d-%d/%g-%g", example.minimum, example.maximum, example.shortest, example.longest)
		t.Run(name, func(t *testing.T) {
			s := newTestIndicator(t, &Params{
				MinPeriod: example.minimum, MaxPeriod: example.maximum,
				ShortestCyclePeriod: example.shortest, LongestCyclePeriod: example.longest,
			})
			warmup := example.maximum + 1
			width := example.maximum - example.minimum + 1
			if s.WarmupBars() != warmup || len(example.heatmap) != len(testInput) ||
				len(example.minima) != len(testInput) || len(example.maxima) != len(testInput) ||
				len(example.correlation) != len(testInput) || len(example.strength) != len(testInput) ||
				len(example.direction) != len(testInput) {
				t.Fatal("warm-up or fixture length differs")
			}
			for i, price := range testInput {
				stamp := stamp.AddDate(0, 0, i)
				result := s.Update(price, stamp)
				column := result.Heatmap
				if column.Time != stamp || column.ParameterFirst != float64(example.minimum) ||
					column.ParameterLast != float64(example.maximum) || column.ParameterResolution != 1 ||
					s.IsPrimed() != (i >= warmup) {
					t.Fatalf("bar %d: unexpected column metadata or priming", i)
				}
				checkClose(t, i, "minimum", column.ValueMin, example.minima[i])
				checkClose(t, i, "maximum", column.ValueMax, example.maxima[i])
				for _, field := range []struct {
					name             string
					actual, expected []float64
				}{
					{"heatmap", column.Values, example.heatmap[i]},
					{"correlation", result.Correlation, example.correlation[i]},
					{"strength", result.Strength, example.strength[i]},
					{"direction", result.Direction, example.direction[i]},
				} {
					if len(field.expected) != width {
						t.Fatalf("bar %d: %s fixture has the wrong width", i, field.name)
					}
					if i < warmup {
						if len(field.actual) != 0 {
							t.Fatalf("bar %d: %s warm-up output must be empty", i, field.name)
						}
						for _, expected := range field.expected {
							if !math.IsNaN(expected) {
								t.Fatalf("bar %d: %s fixture must be NaN in warm-up", i, field.name)
							}
						}
						continue
					}
					if len(field.actual) != width {
						t.Fatalf("bar %d: %s has the wrong width", i, field.name)
					}
					for j, expected := range field.expected {
						if field.name == "direction" && field.actual[j] != expected {
							t.Fatalf("bar %d, bin %d: expected exact direction %g, got %g", i, j, expected, field.actual[j])
						}
						checkClose(t, i, field.name, field.actual[j], expected)
					}
				}
			}
			if s.SamplesSeen() != len(testInput) {
				t.Fatal("incorrect accepted sample count")
			}
		})
	}
}

func newTestIndicator(t *testing.T, params *Params) *SwamiConvolution {
	t.Helper()
	indicator, err := NewSwamiConvolution(params)
	if err != nil {
		t.Fatal(err)
	}
	return indicator
}

func checkClose(t *testing.T, bar int, field string, actual, expected float64) {
	t.Helper()
	if math.IsNaN(expected) && math.IsNaN(actual) {
		return
	}
	if !(math.Abs(actual-expected) <= 1e-14) {
		t.Fatalf("bar %d, %s: got %.17g, expected %.17g", bar, field, actual, expected)
	}
}

func resultValues(result Result) [][]float64 {
	return [][]float64{result.Heatmap.Values, result.Correlation, result.Strength, result.Direction}
}

func TestSwamiConvolutionStreaming(t *testing.T) {
	t.Parallel()
	params := DefaultParams()
	params.MaxPeriod = 3
	s := newTestIndicator(t, params)
	stamp := time.Date(2020, 1, 2, 0, 0, 0, 0, time.UTC)
	if missing := s.Update(math.NaN(), stamp); !missing.Heatmap.IsEmpty() || s.SamplesSeen() != 0 {
		t.Fatal("NaN advanced the stream")
	}
	for _, price := range testInput[:4] {
		if !s.Update(price, stamp).Heatmap.IsEmpty() {
			t.Fatal("unexpected full column in warm-up")
		}
	}
	first := s.Update(testInput[4], stamp)
	saved := make([][]float64, 0, 4)
	for _, values := range resultValues(first) {
		saved = append(saved, slices.Clone(values))
	}
	missing := s.Update(math.NaN(), stamp.Add(time.Hour))
	for _, values := range resultValues(missing) {
		if len(values) != 0 {
			t.Fatal("NaN returned nonempty data")
		}
	}
	if missing.Heatmap.Time != stamp.Add(time.Hour) ||
		!math.IsNaN(missing.Heatmap.ValueMin) || !math.IsNaN(missing.Heatmap.ValueMax) {
		t.Fatal("NaN result has incorrect metadata")
	}
	for _, invalid := range []float64{math.Inf(1), math.Inf(-1)} {
		if _, err := s.TryUpdate(invalid, stamp); err == nil {
			t.Fatal("expected an invalid input error")
		}
	}
	if !s.IsPrimed() || s.SamplesSeen() != 5 {
		t.Fatal("skipped or invalid sample changed priming")
	}
	following := s.Update(testInput[5], stamp)
	for i, values := range resultValues(first) {
		if !slices.Equal(values, saved[i]) {
			t.Fatal("subsequent update changed an earlier snapshot")
		}
	}
	for _, values := range resultValues(following) {
		values[0] = math.NaN()
	}
	expected := s.Update(testInput[6], stamp)
	s.Reset()
	if s.IsPrimed() || s.SamplesSeen() != 0 || DisplayOffsetBars != -4 {
		t.Fatal("invalid reset state or display offset")
	}
	var replay Result
	for i, price := range testInput[:7] {
		replay = s.Update(price, stamp)
		if i == 4 {
			for j, values := range resultValues(replay) {
				if !slices.Equal(values, saved[j]) {
					t.Fatal("reset did not restore the first result")
				}
			}
		}
	}
	for i, values := range resultValues(replay) {
		if !slices.Equal(values, resultValues(expected)[i]) {
			t.Fatal("caller mutation changed streaming state")
		}
	}
}

func TestSwamiConvolutionFlatPrices(t *testing.T) {
	t.Parallel()
	params := DefaultParams()
	params.MaxPeriod = 4
	s := newTestIndicator(t, params)
	var result Result
	for range 8 {
		result = s.Update(-10, time.Time{})
	}
	for i := range 2 {
		if result.Heatmap.Values[i] != -0.5 || result.Correlation[i] != 0 ||
			result.Strength[i] != 0.5 || result.Direction[i] != -1 {
			t.Fatal("incorrect response to tied, degenerate windows")
		}
	}
}

func TestSwamiConvolutionEntityRouting(t *testing.T) {
	t.Parallel()
	params := DefaultParams()
	params.MaxPeriod = 3
	params.BarComponent, params.QuoteComponent, params.TradeComponent = entities.BarHighPrice, entities.QuoteBidPrice, entities.TradeVolume
	stamp := time.Date(2020, 1, 2, 0, 0, 0, 0, time.UTC)
	for _, update := range []func(*SwamiConvolution) core.Output{
		func(s *SwamiConvolution) core.Output { return s.UpdateScalar(&entities.Scalar{Time: stamp, Value: 8}) },
		func(s *SwamiConvolution) core.Output {
			return s.UpdateBar(&entities.Bar{Time: stamp, High: 8, Close: 4})
		},
		func(s *SwamiConvolution) core.Output {
			return s.UpdateQuote(&entities.Quote{Time: stamp, Bid: 8, Ask: 10})
		},
		func(s *SwamiConvolution) core.Output {
			return s.UpdateTrade(&entities.Trade{Time: stamp, Price: 4, Volume: 8})
		},
	} {
		s, control := newTestIndicator(t, params), newTestIndicator(t, params)
		for _, price := range [...]float64{1, 2, 1, 4} {
			s.Update(price, stamp)
			control.Update(price, stamp)
		}
		output := update(s)
		if len(output) != 1 {
			t.Fatal("expected one registered output")
		}
		column := output[0].(*outputs.Heatmap)
		if column.Time != stamp || !slices.Equal(column.Values, control.Update(8, stamp).Heatmap.Values) {
			t.Fatal("entity component or timestamp did not reach the heatmap")
		}
	}
}

func TestSwamiConvolutionMetadataAndMnemonics(t *testing.T) {
	t.Parallel()
	for _, example := range []struct {
		bar    entities.BarComponent
		quote  entities.QuoteComponent
		trade  entities.TradeComponent
		suffix string
	}{
		{0, 0, 0, ""},
		{entities.BarHighPrice, 0, 0, ", h"},
		{0, entities.QuoteBidPrice, 0, ", b"},
		{0, 0, entities.TradeVolume, ", v"},
		{entities.BarHighPrice, entities.QuoteBidPrice, 0, ", h, b"},
		{entities.BarHighPrice, 0, entities.TradeVolume, ", h, v"},
		{0, entities.QuoteBidPrice, entities.TradeVolume, ", b, v"},
	} {
		params := DefaultParams()
		params.ShortestCyclePeriod = 40.5
		params.BarComponent, params.QuoteComponent, params.TradeComponent = example.bar, example.quote, example.trade
		s := newTestIndicator(t, params)
		expected := "swacon(3, 48, 40.5, 80" + example.suffix + ")"
		metadata := s.Metadata()
		if metadata.Identifier != core.SwamiConvolution || metadata.Mnemonic != expected || len(metadata.Outputs) != 1 {
			t.Fatalf("incorrect metadata: %+v", metadata)
		}
		output := metadata.Outputs[0]
		if output.Kind != int(Value) || output.Shape != shape.Heatmap || output.Mnemonic != expected {
			t.Fatalf("incorrect output metadata: %+v", output)
		}
	}
}
