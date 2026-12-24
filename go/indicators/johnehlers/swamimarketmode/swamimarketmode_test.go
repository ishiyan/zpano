package swamimarketmode

import (
	"math"
	"slices"
	"strings"
	"testing"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
	"zpano/indicators/core/outputs"
	"zpano/indicators/core/outputs/shape"
)

func TestSwamiMarketModeReference(t *testing.T) {
	t.Parallel()
	cases := []struct {
		params             Params
		heatmap            [][]float64
		minima, maxima     []float64
		mean, upper, lower [][]float64
	}{
		{Params{MinPeriod: 4, MaxPeriod: 48, Delta: 0.25, Fraction: 0.25, PeakAverageLength: 50},
			expectedP04_P148_D0_25_F0_25_PA50_HEATMAP, expectedP04_P148_D0_25_F0_25_PA50_MIN, expectedP04_P148_D0_25_F0_25_PA50_MAX,
			expectedP04_P148_D0_25_F0_25_PA50_MEAN, expectedP04_P148_D0_25_F0_25_PA50_UPPER, expectedP04_P148_D0_25_F0_25_PA50_LOWER},
		{Params{MinPeriod: 12, MaxPeriod: 48, Delta: 0.5, Fraction: 0.1, PeakAverageLength: 50},
			expectedP012_P148_D0_5_F0_1_PA50_HEATMAP, expectedP012_P148_D0_5_F0_1_PA50_MIN, expectedP012_P148_D0_5_F0_1_PA50_MAX,
			expectedP012_P148_D0_5_F0_1_PA50_MEAN, expectedP012_P148_D0_5_F0_1_PA50_UPPER, expectedP012_P148_D0_5_F0_1_PA50_LOWER},
		{Params{MinPeriod: 4, MaxPeriod: 24, Delta: 0.25, Fraction: 0.25, PeakAverageLength: 50},
			expectedP04_P124_D0_25_F0_25_PA50_HEATMAP, expectedP04_P124_D0_25_F0_25_PA50_MIN, expectedP04_P124_D0_25_F0_25_PA50_MAX,
			expectedP04_P124_D0_25_F0_25_PA50_MEAN, expectedP04_P124_D0_25_F0_25_PA50_UPPER, expectedP04_P124_D0_25_F0_25_PA50_LOWER},
		{Params{MinPeriod: 4, MaxPeriod: 48, Delta: 0.1, Fraction: 0.25, PeakAverageLength: 50},
			expectedP04_P148_D0_1_F0_25_PA50_HEATMAP, expectedP04_P148_D0_1_F0_25_PA50_MIN, expectedP04_P148_D0_1_F0_25_PA50_MAX,
			expectedP04_P148_D0_1_F0_25_PA50_MEAN, expectedP04_P148_D0_1_F0_25_PA50_UPPER, expectedP04_P148_D0_1_F0_25_PA50_LOWER},
		{Params{MinPeriod: 4, MaxPeriod: 48, Delta: 0.25, Fraction: 0.1, PeakAverageLength: 50},
			expectedP04_P148_D0_25_F0_1_PA50_HEATMAP, expectedP04_P148_D0_25_F0_1_PA50_MIN, expectedP04_P148_D0_25_F0_1_PA50_MAX,
			expectedP04_P148_D0_25_F0_1_PA50_MEAN, expectedP04_P148_D0_25_F0_1_PA50_UPPER, expectedP04_P148_D0_25_F0_1_PA50_LOWER},
		{Params{MinPeriod: 4, MaxPeriod: 48, Delta: 0.25, Fraction: 0.5, PeakAverageLength: 50},
			expectedP04_P148_D0_25_F0_5_PA50_HEATMAP, expectedP04_P148_D0_25_F0_5_PA50_MIN, expectedP04_P148_D0_25_F0_5_PA50_MAX,
			expectedP04_P148_D0_25_F0_5_PA50_MEAN, expectedP04_P148_D0_25_F0_5_PA50_UPPER, expectedP04_P148_D0_25_F0_5_PA50_LOWER},
		{Params{MinPeriod: 4, MaxPeriod: 48, Delta: 0.25, Fraction: 0.25, PeakAverageLength: 20},
			expectedP04_P148_D0_25_F0_25_PA20_HEATMAP, expectedP04_P148_D0_25_F0_25_PA20_MIN, expectedP04_P148_D0_25_F0_25_PA20_MAX,
			expectedP04_P148_D0_25_F0_25_PA20_MEAN, expectedP04_P148_D0_25_F0_25_PA20_UPPER, expectedP04_P148_D0_25_F0_25_PA20_LOWER},
		{Params{MinPeriod: 4, MaxPeriod: 48, Delta: 0.25, Fraction: 0.25, PeakAverageLength: 251},
			expectedP04_P148_D0_25_F0_25_PA251_HEATMAP, expectedP04_P148_D0_25_F0_25_PA251_MIN, expectedP04_P148_D0_25_F0_25_PA251_MAX,
			expectedP04_P148_D0_25_F0_25_PA251_MEAN, expectedP04_P148_D0_25_F0_25_PA251_UPPER, expectedP04_P148_D0_25_F0_25_PA251_LOWER},
	}
	if len(testHigh) != 252 || len(testLow) != 252 {
		t.Fatal("expected 252 input bars")
	}
	for _, example := range cases {
		t.Run(example.params.Mnemonic(), func(t *testing.T) {
			s := newTestIndicator(t, &example.params)
			warmup := max(2*example.params.MaxPeriod, example.params.PeakAverageLength) + 1
			width := example.params.MaxPeriod - example.params.MinPeriod + 1
			if s.WarmupBars() != warmup || len(example.heatmap) != 252 || len(example.minima) != 252 ||
				len(example.maxima) != 252 || len(example.mean) != 252 || len(example.upper) != 252 || len(example.lower) != 252 {
				t.Fatal("incorrect warm-up or fixture length")
			}
			for i, high := range testHigh {
				stamp := time.Unix(int64(i), 0)
				result := s.Update((high+testLow[i])/2.0, stamp)
				column := result.Heatmap
				if column.Time != stamp || column.ParameterFirst != float64(example.params.MinPeriod) ||
					column.ParameterLast != float64(example.params.MaxPeriod) || column.ParameterResolution != 1 ||
					s.IsPrimed() != (i >= warmup) {
					t.Fatalf("bar %d: incorrect metadata or priming", i)
				}
				expected := [4][]float64{example.heatmap[i], example.mean[i], example.upper[i], example.lower[i]}
				for j, actual := range resultValues(result) {
					if len(expected[j]) != width {
						t.Fatalf("bar %d: fixture row %d has the wrong width", i, j)
					}
					if i < warmup {
						if len(actual) != 0 {
							t.Fatalf("bar %d: output %d must be empty", i, j)
						}
						for _, value := range expected[j] {
							if !math.IsNaN(value) {
								t.Fatalf("bar %d: fixture row %d must be NaN", i, j)
							}
						}
						continue
					}
					if len(actual) != width {
						t.Fatalf("bar %d: output %d has the wrong width", i, j)
					}
					for k, value := range actual {
						tolerance := 1e-14
						if j == 0 {
							tolerance = 0
						}
						if !(math.Abs(value-expected[j][k]) <= tolerance) {
							t.Fatalf("bar %d, output %d, bin %d: got %.17g, want %.17g", i, j, k, value, expected[j][k])
						}
					}
				}
				if i < warmup {
					if !math.IsNaN(column.ValueMin) || !math.IsNaN(column.ValueMax) ||
						!math.IsNaN(example.minima[i]) || !math.IsNaN(example.maxima[i]) {
						t.Fatalf("bar %d: bounds must be NaN", i)
					}
				} else if column.ValueMin != example.minima[i] || column.ValueMax != example.maxima[i] {
					t.Fatalf("bar %d: incorrect bounds", i)
				}
			}
			if s.SamplesSeen() != 252 {
				t.Fatal("incorrect accepted sample count")
			}
		})
	}
}

func newTestIndicator(t *testing.T, params *Params) *SwamiMarketMode {
	t.Helper()
	indicator, err := NewSwamiMarketMode(params)
	if err != nil {
		t.Fatal(err)
	}
	return indicator
}

func resultValues(result Result) [4][]float64 {
	return [4][]float64{result.Heatmap.Values, result.Mean, result.Upper, result.Lower}
}

func TestSwamiMarketModeResetAndOwnership(t *testing.T) {
	t.Parallel()
	params := DefaultParams()
	params.MinPeriod, params.MaxPeriod, params.PeakAverageLength = 3, 3, 1
	s := newTestIndicator(t, params)
	stamp := time.Unix(100, 0)
	if !s.Update(math.NaN(), stamp).Heatmap.IsEmpty() || s.SamplesSeen() != 0 {
		t.Fatal("missing input advanced the stream")
	}
	for _, price := range testHigh[:7] {
		if !s.Update(price, stamp).Heatmap.IsEmpty() {
			t.Fatal("published before warming up")
		}
	}
	first := s.Update(testHigh[7], stamp)
	var saved [4][]float64
	for i, values := range resultValues(first) {
		saved[i] = slices.Clone(values)
	}
	missing := s.Update(math.NaN(), stamp.Add(time.Hour))
	for _, values := range resultValues(missing) {
		if len(values) != 0 {
			t.Fatal("missing input published nonempty output")
		}
	}
	if missing.Heatmap.Time != stamp.Add(time.Hour) || !math.IsNaN(missing.Heatmap.ValueMin) || !math.IsNaN(missing.Heatmap.ValueMax) {
		t.Fatal("missing input column has incorrect metadata")
	}
	for _, invalid := range []float64{math.Inf(1), math.Inf(-1)} {
		if _, err := s.TryUpdate(invalid, stamp); err == nil {
			t.Fatal("expected an invalid sample error")
		}
	}
	if !s.IsPrimed() || s.SamplesSeen() != 8 {
		t.Fatal("skipped or invalid sample changed priming")
	}
	for _, values := range resultValues(s.Update(testHigh[8], stamp)) {
		values[0] = math.NaN()
	}
	following := s.Update(testHigh[9], stamp)
	for i, values := range resultValues(first) {
		if !slices.Equal(values, saved[i]) {
			t.Fatal("subsequent update changed an earlier result")
		}
	}
	s.Reset()
	if s.IsPrimed() || s.SamplesSeen() != 0 {
		t.Fatal("reset did not clear priming")
	}
	for i, price := range testHigh[:10] {
		replay := s.Update(price, stamp)
		if i == 7 || i == 9 {
			expected := saved
			if i == 9 {
				expected = resultValues(following)
			}
			for j, values := range resultValues(replay) {
				if !slices.Equal(values, expected[j]) {
					t.Fatal("reset replay differs")
				}
			}
		}
	}
}

func TestSwamiMarketModeFlatPricesAndWideBank(t *testing.T) {
	t.Parallel()
	params := DefaultParams()
	params.MinPeriod, params.MaxPeriod, params.PeakAverageLength = 3, 259, 1
	s := newTestIndicator(t, params)
	var result Result
	for range s.WarmupBars() + 1 {
		result = s.Update(-10, time.Time{})
	}
	if len(result.Heatmap.Values) != 257 || result.Heatmap.ValueMin != 0.5 || result.Heatmap.ValueMax != 0.5 {
		t.Fatal("incorrect flat heatmap")
	}
	for i, value := range result.Heatmap.Values {
		if value != 0.5 || result.Mean[i] != 0 || result.Upper[i] != 0 || result.Lower[i] != 0 {
			t.Fatalf("bin %d: flat prices must produce cycle mode with zero diagnostics", i)
		}
	}
}

func TestSwamiMarketModeEntityRouting(t *testing.T) {
	t.Parallel()
	params := DefaultParams()
	params.MinPeriod, params.MaxPeriod, params.PeakAverageLength = 3, 5, 5
	params.BarComponent, params.QuoteComponent, params.TradeComponent = entities.BarHighPrice, entities.QuoteBidPrice, entities.TradeVolume
	stamp := time.Unix(100, 0)
	for _, update := range []func(*SwamiMarketMode, float64, int) core.Output{
		func(s *SwamiMarketMode, price float64, _ int) core.Output {
			return s.UpdateScalar(&entities.Scalar{Time: stamp, Value: price})
		},
		func(s *SwamiMarketMode, price float64, i int) core.Output {
			return s.UpdateBar(&entities.Bar{Time: stamp, Open: 10, High: price, Close: 10 + float64(i%3)})
		},
		func(s *SwamiMarketMode, price float64, i int) core.Output {
			return s.UpdateQuote(&entities.Quote{Time: stamp, Bid: price, Ask: 200 + 10*float64(i%4)})
		},
		func(s *SwamiMarketMode, price float64, i int) core.Output {
			return s.UpdateTrade(&entities.Trade{Time: stamp, Price: 100 + 20*float64(i%3), Volume: price})
		},
	} {
		s, control := newTestIndicator(t, params), newTestIndicator(t, params)
		for i, price := range testHigh {
			result := update(s, price, i)
			if len(result) != 1 {
				t.Fatal("expected one wrapped output")
			}
			column, ok := result[0].(*outputs.Heatmap)
			if !ok || column.Time != stamp || !slices.Equal(column.Values, control.Update(price, stamp).Heatmap.Values) {
				t.Fatal("entity wrapper did not route the configured component")
			}
		}
	}
}

func TestSwamiMarketModeMetadata(t *testing.T) {
	t.Parallel()
	for _, example := range []struct {
		bar    entities.BarComponent
		quote  entities.QuoteComponent
		trade  entities.TradeComponent
		suffix string
	}{
		{0, 0, 0, ", hl/2"},
		{entities.BarHighPrice, 0, 0, ", h"},
		{0, entities.QuoteBidPrice, 0, ", hl/2, b"},
		{0, 0, entities.TradeVolume, ", hl/2, v"},
		{entities.BarHighPrice, entities.QuoteBidPrice, 0, ", h, b"},
		{entities.BarHighPrice, 0, entities.TradeVolume, ", h, v"},
		{0, entities.QuoteBidPrice, entities.TradeVolume, ", hl/2, b, v"},
	} {
		params := DefaultParams()
		params.BarComponent, params.QuoteComponent, params.TradeComponent = example.bar, example.quote, example.trade
		metadata := newTestIndicator(t, params).Metadata()
		expected := "swamam(4, 48, 0.25, 0.25, 50" + example.suffix + ")"
		if metadata.Identifier != core.SwamiMarketMode || metadata.Mnemonic != expected ||
			!strings.Contains(metadata.Description, "SWAMAM") || len(metadata.Outputs) != 1 {
			t.Fatalf("unexpected metadata: %+v", metadata)
		}
		output := metadata.Outputs[0]
		if output.Kind != int(Value) || output.Shape != shape.Heatmap || output.Mnemonic != expected {
			t.Fatalf("unexpected output metadata: %+v", output)
		}
	}
}
