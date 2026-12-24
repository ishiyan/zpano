package swamiswingwave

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

func newTestIndicator(t *testing.T, params *Params) *SwamiSwingWave {
	t.Helper()
	indicator, err := NewSwamiSwingWave(params)
	if err != nil {
		t.Fatal(err)
	}
	return indicator
}

func TestSwamiSwingWaveReference(t *testing.T) {
	t.Parallel()
	cases := []struct {
		params         Params
		heatmaps       [][]float64
		minima, maxima []float64
	}{
		{Params{MinPeriod: 8, MaxPeriod: 40, Delta: 0.1}, expectedP08_P140_D0_1_HEATMAP,
			expectedP08_P140_D0_1_MIN, expectedP08_P140_D0_1_MAX},
		{Params{MinPeriod: 16, MaxPeriod: 48, Delta: 0.1}, expectedP016_P148_D0_1_HEATMAP,
			expectedP016_P148_D0_1_MIN, expectedP016_P148_D0_1_MAX},
		{Params{MinPeriod: 3, MaxPeriod: 12, Delta: 0.1}, expectedP03_P112_D0_1_HEATMAP,
			expectedP03_P112_D0_1_MIN, expectedP03_P112_D0_1_MAX},
		{Params{MinPeriod: 8, MaxPeriod: 24, Delta: 0.1}, expectedP08_P124_D0_1_HEATMAP,
			expectedP08_P124_D0_1_MIN, expectedP08_P124_D0_1_MAX},
		{Params{MinPeriod: 8, MaxPeriod: 40, Delta: 0.25}, expectedP08_P140_D0_25_HEATMAP,
			expectedP08_P140_D0_25_MIN, expectedP08_P140_D0_25_MAX},
		{Params{MinPeriod: 8, MaxPeriod: 40, Delta: 0.5}, expectedP08_P140_D0_5_HEATMAP,
			expectedP08_P140_D0_5_MIN, expectedP08_P140_D0_5_MAX},
		{Params{MinPeriod: 40, MaxPeriod: 40, Delta: 0.1}, expectedP040_P140_D0_1_HEATMAP,
			expectedP040_P140_D0_1_MIN, expectedP040_P140_D0_1_MAX},
		{Params{MinPeriod: 8, MaxPeriod: 250, Delta: 0.1}, expectedP08_P1250_D0_1_HEATMAP,
			expectedP08_P1250_D0_1_MIN, expectedP08_P1250_D0_1_MAX},
	}
	const tolerance = 1e-13
	if len(testInput) != 252 {
		t.Fatal("expected 252 fixture samples")
	}
	for _, example := range cases {
		t.Run(example.params.Mnemonic(), func(t *testing.T) {
			t.Parallel()
			indicator := newTestIndicator(t, &example.params)
			warmup := example.params.MaxPeriod + 1
			width := example.params.MaxPeriod - example.params.MinPeriod + 1
			if indicator.WarmupBars() != warmup || len(example.heatmaps) != 252 ||
				len(example.minima) != 252 || len(example.maxima) != 252 {
				t.Fatal("unexpected warmup or fixture length")
			}
			for i, price := range testInput {
				stamp := time.Unix(int64(i), 0)
				column := indicator.Update(price, stamp)
				if column.Time != stamp || column.ParameterFirst != float64(example.params.MinPeriod) ||
					column.ParameterLast != float64(example.params.MaxPeriod) || column.ParameterResolution != 1 {
					t.Fatalf("bar %d: invalid column axes or timestamp", i)
				}
				if len(example.heatmaps[i]) != width || indicator.IsPrimed() != (i >= warmup) {
					t.Fatalf("bar %d: invalid fixture width or primed state", i)
				}
				if i < warmup {
					if !column.IsEmpty() || !math.IsNaN(column.ValueMin) || !math.IsNaN(column.ValueMax) ||
						!math.IsNaN(example.minima[i]) || !math.IsNaN(example.maxima[i]) {
						t.Fatalf("bar %d: expected unavailable column", i)
					}
					for _, value := range example.heatmaps[i] {
						if !math.IsNaN(value) {
							t.Fatalf("bar %d: expected NaN in fixture row", i)
						}
					}
					continue
				}
				if len(column.Values) != width || column.ValueMin != slices.Min(column.Values) ||
					column.ValueMax != slices.Max(column.Values) ||
					!(math.Abs(column.ValueMin-example.minima[i]) <= tolerance) ||
					!(math.Abs(column.ValueMax-example.maxima[i]) <= tolerance) {
					t.Fatalf("bar %d: invalid populated column width or bounds", i)
				}
				for j, value := range column.Values {
					expected := example.heatmaps[i][j]
					if !(math.Abs(value-expected) <= tolerance) {
						t.Fatalf("bar %d, bin %d: got %.17g, want %.17g", i, j, value, expected)
					}
				}
			}
			if indicator.SamplesSeen() != 252 {
				t.Fatalf("samples seen = %d", indicator.SamplesSeen())
			}
		})
	}
}

func TestSwamiSwingWaveResetAndOwnership(t *testing.T) {
	t.Parallel()
	indicator := newTestIndicator(t, &Params{MinPeriod: 3, MaxPeriod: 5, Delta: 0.1})
	stamp := time.Unix(100, 0)
	samples := testInput[:12]
	indicator.Update(samples[0], stamp)
	if !indicator.Update(math.NaN(), stamp).IsEmpty() {
		t.Fatal("expected empty column for skipped sample")
	}
	for _, price := range samples[1:6] {
		if !indicator.Update(price, stamp).IsEmpty() {
			t.Fatal("expected empty column during warmup")
		}
	}
	first := indicator.Update(samples[6], stamp)
	saved := slices.Clone(first.Values)
	missing := indicator.Update(math.NaN(), stamp)
	if !missing.IsEmpty() || missing.Time != stamp || !math.IsNaN(missing.ValueMin) || !math.IsNaN(missing.ValueMax) {
		t.Fatal("invalid empty column after priming")
	}
	for _, invalid := range []float64{math.Inf(1), math.Inf(-1)} {
		if _, err := indicator.TryUpdate(invalid, stamp); err == nil {
			t.Fatal("expected infinity to be rejected")
		}
	}
	if !indicator.IsPrimed() || indicator.SamplesSeen() != 7 {
		t.Fatal("skipped or invalid input changed state")
	}
	indicator.Update(samples[7], stamp).Values[0] = math.NaN()
	following := indicator.Update(samples[8], stamp)
	if !slices.Equal(first.Values, saved) {
		t.Fatal("updating or mutating a later column changed a retained column")
	}

	indicator.Reset()
	if indicator.IsPrimed() || indicator.SamplesSeen() != 0 {
		t.Fatal("reset did not restore startup state")
	}
	for _, price := range samples[:6] {
		if !indicator.Update(price, stamp).IsEmpty() {
			t.Fatal("expected empty column after reset")
		}
	}
	if !slices.Equal(indicator.Update(samples[6], stamp).Values, saved) {
		t.Fatal("replay differed at first complete column")
	}
	indicator.Update(samples[7], stamp)
	if !slices.Equal(indicator.Update(samples[8], stamp).Values, following.Values) {
		t.Fatal("replay differed after rejected or skipped input")
	}
}

func TestSwamiSwingWaveRawFallback(t *testing.T) {
	t.Parallel()
	indicator := newTestIndicator(t, &Params{MinPeriod: 8, MaxPeriod: 8, Delta: 0.5})
	stamp := time.Time{}
	for range 9 {
		indicator.Update(-10, stamp)
	}
	if column := indicator.Update(-10, stamp); !slices.Equal(column.Values, []float64{0}) {
		t.Fatalf("flat input = %v", column.Values)
	}
	indicator.Reset()
	for i := range 499 {
		indicator.Update(20*float64(i), stamp)
	}
	column := indicator.Update(20*499, stamp)
	if len(column.Values) != 1 || !(math.Abs(column.Values[0]-20*math.Sqrt2) <= 1e-10) ||
		column.ValueMin != column.Values[0] || column.ValueMax != column.Values[0] {
		t.Fatalf("unexpected raw fallback: %v", column)
	}
}

func TestSwamiSwingWaveEntityRouting(t *testing.T) {
	t.Parallel()
	params := &Params{
		MinPeriod: 3, MaxPeriod: 5, Delta: 0.1,
		BarComponent: entities.BarHighPrice, QuoteComponent: entities.QuoteBidPrice, TradeComponent: entities.TradeVolume,
	}
	stamp := time.Unix(100, 0)
	for _, route := range []struct {
		name   string
		params *Params
		update func(*SwamiSwingWave, float64) core.Output
	}{
		{"scalar", params, func(s *SwamiSwingWave, price float64) core.Output {
			return s.UpdateScalar(&entities.Scalar{Time: stamp, Value: price})
		}},
		{"bar", params, func(s *SwamiSwingWave, price float64) core.Output {
			return s.UpdateBar(&entities.Bar{Time: stamp, High: price, Close: 10})
		}},
		{"quote", params, func(s *SwamiSwingWave, price float64) core.Output {
			return s.UpdateQuote(&entities.Quote{Time: stamp, Bid: price, Ask: 200})
		}},
		{"trade", params, func(s *SwamiSwingWave, price float64) core.Output {
			return s.UpdateTrade(&entities.Trade{Time: stamp, Price: 100, Volume: price})
		}},
		{"default bar", nil, func(s *SwamiSwingWave, price float64) core.Output {
			return s.UpdateBar(&entities.Bar{Time: stamp, High: 200, Close: price})
		}},
	} {
		t.Run(route.name, func(t *testing.T) {
			indicator := newTestIndicator(t, route.params)
			control := newTestIndicator(t, route.params)
			for _, price := range testInput[:50] {
				result := route.update(indicator, price)
				if len(result) != 1 {
					t.Fatal("expected one wrapped output")
				}
				column, ok := result[0].(*outputs.Heatmap)
				if !ok || column.Time != stamp || !slices.Equal(column.Values, control.Update(price, stamp).Values) {
					t.Fatal("entity wrapper did not route the configured component")
				}
			}
		})
	}
}

func TestSwamiSwingWaveMetadata(t *testing.T) {
	t.Parallel()
	for _, example := range []struct {
		bar    entities.BarComponent
		quote  entities.QuoteComponent
		trade  entities.TradeComponent
		suffix string
	}{
		{0, 0, 0, ""},
		{entities.DefaultBarComponent, entities.DefaultQuoteComponent, entities.DefaultTradeComponent, ""},
		{entities.BarHighPrice, 0, 0, ", h"},
		{0, entities.QuoteBidPrice, 0, ", b"},
		{0, 0, entities.TradeVolume, ", v"},
		{entities.BarHighPrice, entities.QuoteBidPrice, 0, ", h, b"},
		{entities.BarHighPrice, 0, entities.TradeVolume, ", h, v"},
		{0, entities.QuoteBidPrice, entities.TradeVolume, ", b, v"},
	} {
		t.Run(example.suffix, func(t *testing.T) {
			params := DefaultParams()
			params.BarComponent, params.QuoteComponent, params.TradeComponent = example.bar, example.quote, example.trade
			metadata := newTestIndicator(t, params).Metadata()
			expected := "swasw(8, 40, 0.1" + example.suffix + ")"
			if metadata.Identifier != core.SwamiSwingWave || metadata.Mnemonic != expected ||
				!strings.Contains(metadata.Description, "SWASW") || len(metadata.Outputs) != 1 {
				t.Fatalf("unexpected metadata: %+v", metadata)
			}
			output := metadata.Outputs[0]
			if output.Kind != int(Value) || output.Shape != shape.Heatmap || output.Mnemonic != expected {
				t.Fatalf("unexpected output metadata: %+v", output)
			}
		})
	}
}
