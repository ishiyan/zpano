package swamirelativestrengthindex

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

func testIndicator(t *testing.T, params *Params) *SwamiRelativeStrengthIndex {
	t.Helper()
	indicator, err := NewSwamiRelativeStrengthIndex(params)
	if err != nil {
		t.Fatal(err)
	}
	return indicator
}

func TestSwamiRelativeStrengthIndexReference(t *testing.T) {
	t.Parallel()
	cases := []struct {
		name                               string
		variant                            Variant
		minimum, maximum                   int
		alpha, contrast, shortest, longest float64
		rows                               [][]float64
		lower, upper                       []float64
	}{
		{"V2012_P012_P148", Classic2012, 12, 48, 0.33, 4, 10, 48,
			expectedV2012_P012_P148_HEATMAP, expectedV2012_P012_P148_MIN, expectedV2012_P012_P148_MAX},
		{"V2012_P012_P148_C1", Classic2012, 12, 48, 0.33, 1, 10, 48,
			expectedV2012_P012_P148_C1_HEATMAP, expectedV2012_P012_P148_C1_MIN, expectedV2012_P012_P148_C1_MAX},
		{"V2012_P012_P124_A0_1", Classic2012, 12, 24, 0.1, 4, 10, 48,
			expectedV2012_P012_P124_A0_1_HEATMAP, expectedV2012_P012_P124_A0_1_MIN, expectedV2012_P012_P124_A0_1_MAX},
		{"V2012_P01_P11", Classic2012, 1, 1, 0.33, 4, 10, 48,
			expectedV2012_P01_P11_HEATMAP, expectedV2012_P01_P11_MIN, expectedV2012_P01_P11_MAX},
		{"V2013_P05_P148", Roofed2013, 5, 48, 0.33, 4, 10, 48,
			expectedV2013_P05_P148_HEATMAP, expectedV2013_P05_P148_MIN, expectedV2013_P05_P148_MAX},
		{"V2013_P05_P124", Roofed2013, 5, 24, 0.33, 4, 10, 48,
			expectedV2013_P05_P124_HEATMAP, expectedV2013_P05_P124_MIN, expectedV2013_P05_P124_MAX},
		{"V2013_P05_P148_LP10_5", Roofed2013, 5, 48, 0.33, 4, 10.5, 48,
			expectedV2013_P05_P148_LP10_5_HEATMAP, expectedV2013_P05_P148_LP10_5_MIN, expectedV2013_P05_P148_LP10_5_MAX},
		{"V2013_P05_P148_LP20_HP80", Roofed2013, 5, 48, 0.33, 4, 20, 80,
			expectedV2013_P05_P148_LP20_HP80_HEATMAP, expectedV2013_P05_P148_LP20_HP80_MIN, expectedV2013_P05_P148_LP20_HP80_MAX},
	}
	timestamp := time.Unix(1234, 0)
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			indicator := testIndicator(t, &Params{
				MinPeriod: &tc.minimum, MaxPeriod: tc.maximum, Variant: tc.variant,
				Alpha: tc.alpha, Contrast: tc.contrast, ShortestCyclePeriod: tc.shortest, LongestCyclePeriod: tc.longest,
			})
			warmup := tc.maximum
			if tc.variant == Roofed2013 {
				warmup += 4
			}
			if indicator.WarmupBars() != warmup || len(testInput) != len(tc.rows) {
				t.Fatal("unexpected warm-up or fixture length")
			}
			for i, closePrice := range testInput {
				bar := entities.Bar{Time: timestamp, Open: testOpen[i], High: testHigh[i], Low: testLow[i], Close: closePrice}
				column := indicator.UpdateBar(&bar)[0].(*outputs.Heatmap)
				if column.Time != timestamp || column.ParameterFirst != float64(tc.minimum) ||
					column.ParameterLast != float64(tc.maximum) || column.ParameterResolution != 1 {
					t.Fatalf("bar %d: incorrect heatmap axes", i+1)
				}
				expected := tc.rows[i]
				width := tc.maximum - tc.minimum + 1
				if len(expected) != width || indicator.IsPrimed() != (i >= warmup) {
					t.Fatalf("bar %d: incorrect fixture width or priming", i+1)
				}
				if i < warmup {
					if !column.IsEmpty() || !math.IsNaN(column.ValueMin) || !math.IsNaN(column.ValueMax) ||
						!math.IsNaN(tc.lower[i]) || !math.IsNaN(tc.upper[i]) {
						t.Fatalf("bar %d: expected an empty heatmap with NaN bounds", i+1)
					}
					for _, value := range expected {
						if !math.IsNaN(value) {
							t.Fatalf("bar %d: fixture must be entirely NaN during warm-up", i+1)
						}
					}
					continue
				}
				if len(column.Values) != width || column.ValueMin != slices.Min(column.Values) ||
					column.ValueMax != slices.Max(column.Values) {
					t.Fatalf("bar %d: incorrect width or extrema", i+1)
				}
				checkClose(t, i+1, "min", column.ValueMin, tc.lower[i])
				checkClose(t, i+1, "max", column.ValueMax, tc.upper[i])
				for j, value := range column.Values {
					checkClose(t, i+1, fmt.Sprint(j+tc.minimum), value, expected[j])
				}
			}
			if indicator.SamplesSeen() != 252 {
				t.Fatal("expected 252 samples")
			}
		})
	}
}

func checkClose(t *testing.T, bar int, field string, actual, expected float64) {
	t.Helper()
	if !(math.Abs(actual-expected) <= 1e-13) {
		t.Fatalf("bar %d, %s: got %.17g, expected %.17g", bar, field, actual, expected)
	}
}

func TestSwamiRelativeStrengthIndexStreaming(t *testing.T) {
	t.Parallel()
	for _, variant := range []Variant{Classic2012, Roofed2013} {
		t.Run(string(variant), func(t *testing.T) {
			minimum := 1
			params := DefaultParams()
			params.Variant, params.MinPeriod, params.MaxPeriod = variant, &minimum, 2
			indicator, control := testIndicator(t, params), testIndicator(t, params)
			stamp := time.Time{}
			prices := []float64{9, 8, 7, 11, 5, 12, 13, 9}
			var column *outputs.Heatmap
			for _, price := range prices {
				column = indicator.Update(price, stamp)
				if !slices.Equal(column.Values, control.Update(price, stamp).Values) {
					t.Fatal("streams differ")
				}
			}
			saved := slices.Clone(column.Values)
			if skipped, err := indicator.TryUpdate(math.NaN(), stamp); err != nil || !skipped.IsEmpty() {
				t.Fatal("NaN must emit an empty column")
			}
			if _, err := indicator.TryUpdate(math.Inf(1), stamp); err == nil {
				t.Fatal("infinity must be rejected")
			}
			if !indicator.IsPrimed() || indicator.SamplesSeen() != len(prices) ||
				!slices.Equal(indicator.Update(5, stamp).Values, control.Update(5, stamp).Values) ||
				!slices.Equal(saved, column.Values) {
				t.Fatal("skipped or rejected samples changed state or reused a column")
			}
			column.Values[0] = -1
			indicator.Reset()
			for _, price := range prices {
				column = indicator.Update(price, stamp)
			}
			if !slices.Equal(saved, column.Values) {
				t.Fatal("reset did not reproduce the first run")
			}
			indicator.Reset()
			var neutral float64
			if variant == Classic2012 {
				neutral = 0.5
			}
			for i := range 160 {
				column = indicator.Update(-10, stamp)
				if i == 159 {
					for _, value := range column.Values {
						checkClose(t, i+1, "flat", value, neutral)
					}
				}
			}

			indicator.Reset()
			control.Reset()
			indicator.Update(1e308, stamp)
			control.Update(1e308, stamp)
			if variant == Roofed2013 {
				indicator.Update(1e308, stamp)
				control.Update(1e308, stamp)
			}
			count := indicator.SamplesSeen()
			if _, err := indicator.TryUpdate(-1e308, stamp); err != errOverflow || indicator.SamplesSeen() != count {
				t.Fatal("overflow must leave the accepted count unchanged")
			}
		})
	}
}

func TestSwamiRelativeStrengthIndexMetadataAndComponents(t *testing.T) {
	t.Parallel()
	stamp := time.Unix(1234, 0)
	for flags := range 8 {
		minimum := 1
		params := DefaultParams()
		params.Variant, params.MinPeriod, params.MaxPeriod = Classic2012, &minimum, 1
		bar := entities.Bar{Time: stamp, Close: 5, High: 11}
		quote := entities.Quote{Time: stamp, Bid: 9, Ask: 13}
		trade := entities.Trade{Time: stamp, Price: 8, Volume: 15}
		barPrice, quotePrice, tradePrice := 5.0, 11.0, 8.0
		suffix := ""
		if flags&1 != 0 {
			params.BarComponent, barPrice, suffix = entities.BarHighPrice, bar.High, suffix+", h"
		}
		if flags&2 != 0 {
			params.QuoteComponent, quotePrice, suffix = entities.QuoteBidPrice, quote.Bid, suffix+", b"
		}
		if flags&4 != 0 {
			params.TradeComponent, tradePrice, suffix = entities.TradeVolume, trade.Volume, suffix+", v"
		}
		indicator, control := testIndicator(t, params), testIndicator(t, params)
		mnemonic := "swarsi(2012, 1, 1, 0.33, 4" + suffix + ")"
		metadata := indicator.Metadata()
		if metadata.Identifier != core.SwamiRelativeStrengthIndex || metadata.Mnemonic != mnemonic ||
			len(metadata.Outputs) != 1 || metadata.Outputs[0].Kind != int(Value) ||
			metadata.Outputs[0].Shape != shape.Heatmap || metadata.Outputs[0].Mnemonic != mnemonic {
			t.Fatalf("unexpected metadata: %+v", metadata)
		}
		scalar := entities.Scalar{Time: stamp, Value: 4}
		actual := []core.Output{indicator.UpdateBar(&bar), indicator.UpdateQuote(&quote),
			indicator.UpdateTrade(&trade), indicator.UpdateScalar(&scalar)}
		for i, price := range []float64{barPrice, quotePrice, tradePrice, scalar.Value} {
			column := actual[i][0].(*outputs.Heatmap)
			if column.Time != stamp || !slices.Equal(column.Values, control.Update(price, stamp).Values) {
				t.Fatalf("component routing failed for flags %d and entity %d", flags, i)
			}
		}
	}
}
