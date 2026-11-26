//nolint:testpackage
package filterbankspectrum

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

const (
	heatmapTolerance             = 3e-10
	extendedBankHeatmapTolerance = 1e-9
	scalarTolerance              = 3e-11
	exactTolerance               = 1e-13
)

type referenceCase struct {
	name            string
	params          Params
	expectedHeatmap [][]float64
	expectedMin     []float64
	expectedMax     []float64
	expectedDC      []float64
	expectedSine    []float64
	expectedCosine  []float64
}

func allReferenceCases() []referenceCase {
	return []referenceCase{
		{
			name:            "P8_Q50_C10_HP40_M10_B0_15",
			params:          Params{MinPeriod: 8, MaxPeriod: 50, CentroidMinPeriod: 10, HighpassPeriod: 40, MedianLength: 10, Bandwidth: 0.15},
			expectedHeatmap: expectedP8_Q50_C10_HP40_M10_B0_15_HEATMAP,
			expectedMin:     expectedP8_Q50_C10_HP40_M10_B0_15_MIN,
			expectedMax:     expectedP8_Q50_C10_HP40_M10_B0_15_MAX,
			expectedDC:      expectedP8_Q50_C10_HP40_M10_B0_15_DOMINANT_CYCLE,
			expectedSine:    expectedP8_Q50_C10_HP40_M10_B0_15_SINE,
			expectedCosine:  expectedP8_Q50_C10_HP40_M10_B0_15_COSINE,
		},
		{
			name:            "P8_Q50_C8_HP40_M10_B0_15",
			params:          Params{MinPeriod: 8, MaxPeriod: 50, CentroidMinPeriod: 8, HighpassPeriod: 40, MedianLength: 10, Bandwidth: 0.15},
			expectedHeatmap: expectedP8_Q50_C8_HP40_M10_B0_15_HEATMAP,
			expectedMin:     expectedP8_Q50_C8_HP40_M10_B0_15_MIN,
			expectedMax:     expectedP8_Q50_C8_HP40_M10_B0_15_MAX,
			expectedDC:      expectedP8_Q50_C8_HP40_M10_B0_15_DOMINANT_CYCLE,
			expectedSine:    expectedP8_Q50_C8_HP40_M10_B0_15_SINE,
			expectedCosine:  expectedP8_Q50_C8_HP40_M10_B0_15_COSINE,
		},
		{
			name:            "P8_Q50_C10_HP40_M1_B0_15",
			params:          Params{MinPeriod: 8, MaxPeriod: 50, CentroidMinPeriod: 10, HighpassPeriod: 40, MedianLength: 1, Bandwidth: 0.15},
			expectedHeatmap: expectedP8_Q50_C10_HP40_M1_B0_15_HEATMAP,
			expectedMin:     expectedP8_Q50_C10_HP40_M1_B0_15_MIN,
			expectedMax:     expectedP8_Q50_C10_HP40_M1_B0_15_MAX,
			expectedDC:      expectedP8_Q50_C10_HP40_M1_B0_15_DOMINANT_CYCLE,
			expectedSine:    expectedP8_Q50_C10_HP40_M1_B0_15_SINE,
			expectedCosine:  expectedP8_Q50_C10_HP40_M1_B0_15_COSINE,
		},
		{
			name:            "P8_Q50_C10_HP40_M5_B0_15",
			params:          Params{MinPeriod: 8, MaxPeriod: 50, CentroidMinPeriod: 10, HighpassPeriod: 40, MedianLength: 5, Bandwidth: 0.15},
			expectedHeatmap: expectedP8_Q50_C10_HP40_M5_B0_15_HEATMAP,
			expectedMin:     expectedP8_Q50_C10_HP40_M5_B0_15_MIN,
			expectedMax:     expectedP8_Q50_C10_HP40_M5_B0_15_MAX,
			expectedDC:      expectedP8_Q50_C10_HP40_M5_B0_15_DOMINANT_CYCLE,
			expectedSine:    expectedP8_Q50_C10_HP40_M5_B0_15_SINE,
			expectedCosine:  expectedP8_Q50_C10_HP40_M5_B0_15_COSINE,
		},
		{
			name:            "P8_Q50_C10_HP40_M20_B0_15",
			params:          Params{MinPeriod: 8, MaxPeriod: 50, CentroidMinPeriod: 10, HighpassPeriod: 40, MedianLength: 20, Bandwidth: 0.15},
			expectedHeatmap: expectedP8_Q50_C10_HP40_M20_B0_15_HEATMAP,
			expectedMin:     expectedP8_Q50_C10_HP40_M20_B0_15_MIN,
			expectedMax:     expectedP8_Q50_C10_HP40_M20_B0_15_MAX,
			expectedDC:      expectedP8_Q50_C10_HP40_M20_B0_15_DOMINANT_CYCLE,
			expectedSine:    expectedP8_Q50_C10_HP40_M20_B0_15_SINE,
			expectedCosine:  expectedP8_Q50_C10_HP40_M20_B0_15_COSINE,
		},
		{
			name:            "P8_Q50_C10_HP40_M10_B0_1",
			params:          Params{MinPeriod: 8, MaxPeriod: 50, CentroidMinPeriod: 10, HighpassPeriod: 40, MedianLength: 10, Bandwidth: 0.10},
			expectedHeatmap: expectedP8_Q50_C10_HP40_M10_B0_1_HEATMAP,
			expectedMin:     expectedP8_Q50_C10_HP40_M10_B0_1_MIN,
			expectedMax:     expectedP8_Q50_C10_HP40_M10_B0_1_MAX,
			expectedDC:      expectedP8_Q50_C10_HP40_M10_B0_1_DOMINANT_CYCLE,
			expectedSine:    expectedP8_Q50_C10_HP40_M10_B0_1_SINE,
			expectedCosine:  expectedP8_Q50_C10_HP40_M10_B0_1_COSINE,
		},
		{
			name:            "P8_Q50_C10_HP40_M10_B0_25",
			params:          Params{MinPeriod: 8, MaxPeriod: 50, CentroidMinPeriod: 10, HighpassPeriod: 40, MedianLength: 10, Bandwidth: 0.25},
			expectedHeatmap: expectedP8_Q50_C10_HP40_M10_B0_25_HEATMAP,
			expectedMin:     expectedP8_Q50_C10_HP40_M10_B0_25_MIN,
			expectedMax:     expectedP8_Q50_C10_HP40_M10_B0_25_MAX,
			expectedDC:      expectedP8_Q50_C10_HP40_M10_B0_25_DOMINANT_CYCLE,
			expectedSine:    expectedP8_Q50_C10_HP40_M10_B0_25_SINE,
			expectedCosine:  expectedP8_Q50_C10_HP40_M10_B0_25_COSINE,
		},
		{
			name:            "P8_Q50_C10_HP20_M10_B0_15",
			params:          Params{MinPeriod: 8, MaxPeriod: 50, CentroidMinPeriod: 10, HighpassPeriod: 20, MedianLength: 10, Bandwidth: 0.15},
			expectedHeatmap: expectedP8_Q50_C10_HP20_M10_B0_15_HEATMAP,
			expectedMin:     expectedP8_Q50_C10_HP20_M10_B0_15_MIN,
			expectedMax:     expectedP8_Q50_C10_HP20_M10_B0_15_MAX,
			expectedDC:      expectedP8_Q50_C10_HP20_M10_B0_15_DOMINANT_CYCLE,
			expectedSine:    expectedP8_Q50_C10_HP20_M10_B0_15_SINE,
			expectedCosine:  expectedP8_Q50_C10_HP20_M10_B0_15_COSINE,
		},
		{
			name:            "P8_Q50_C10_HP80_M10_B0_15",
			params:          Params{MinPeriod: 8, MaxPeriod: 50, CentroidMinPeriod: 10, HighpassPeriod: 80, MedianLength: 10, Bandwidth: 0.15},
			expectedHeatmap: expectedP8_Q50_C10_HP80_M10_B0_15_HEATMAP,
			expectedMin:     expectedP8_Q50_C10_HP80_M10_B0_15_MIN,
			expectedMax:     expectedP8_Q50_C10_HP80_M10_B0_15_MAX,
			expectedDC:      expectedP8_Q50_C10_HP80_M10_B0_15_DOMINANT_CYCLE,
			expectedSine:    expectedP8_Q50_C10_HP80_M10_B0_15_SINE,
			expectedCosine:  expectedP8_Q50_C10_HP80_M10_B0_15_COSINE,
		},
		{
			name:            "P10_Q30_C10_HP40_M10_B0_15",
			params:          Params{MinPeriod: 10, MaxPeriod: 30, CentroidMinPeriod: 10, HighpassPeriod: 40, MedianLength: 10, Bandwidth: 0.15},
			expectedHeatmap: expectedP10_Q30_C10_HP40_M10_B0_15_HEATMAP,
			expectedMin:     expectedP10_Q30_C10_HP40_M10_B0_15_MIN,
			expectedMax:     expectedP10_Q30_C10_HP40_M10_B0_15_MAX,
			expectedDC:      expectedP10_Q30_C10_HP40_M10_B0_15_DOMINANT_CYCLE,
			expectedSine:    expectedP10_Q30_C10_HP40_M10_B0_15_SINE,
			expectedCosine:  expectedP10_Q30_C10_HP40_M10_B0_15_COSINE,
		},
		{
			name:            "P8_Q80_C10_HP40_M10_B0_15",
			params:          Params{MinPeriod: 8, MaxPeriod: 80, CentroidMinPeriod: 10, HighpassPeriod: 40, MedianLength: 10, Bandwidth: 0.15},
			expectedHeatmap: expectedP8_Q80_C10_HP40_M10_B0_15_HEATMAP,
			expectedMin:     expectedP8_Q80_C10_HP40_M10_B0_15_MIN,
			expectedMax:     expectedP8_Q80_C10_HP40_M10_B0_15_MAX,
			expectedDC:      expectedP8_Q80_C10_HP40_M10_B0_15_DOMINANT_CYCLE,
			expectedSine:    expectedP8_Q80_C10_HP40_M10_B0_15_SINE,
			expectedCosine:  expectedP8_Q80_C10_HP40_M10_B0_15_COSINE,
		},
		{
			name:            "P20_Q20_C20_HP40_M10_B0_15",
			params:          Params{MinPeriod: 20, MaxPeriod: 20, CentroidMinPeriod: 20, HighpassPeriod: 40, MedianLength: 10, Bandwidth: 0.15},
			expectedHeatmap: expectedP20_Q20_C20_HP40_M10_B0_15_HEATMAP,
			expectedMin:     expectedP20_Q20_C20_HP40_M10_B0_15_MIN,
			expectedMax:     expectedP20_Q20_C20_HP40_M10_B0_15_MAX,
			expectedDC:      expectedP20_Q20_C20_HP40_M10_B0_15_DOMINANT_CYCLE,
			expectedSine:    expectedP20_Q20_C20_HP40_M10_B0_15_SINE,
			expectedCosine:  expectedP20_Q20_C20_HP40_M10_B0_15_COSINE,
		},
	}
}

func assertClose(t *testing.T, actual float64, expected float64, tolerance float64, context string) {
	t.Helper()
	if math.IsNaN(expected) {
		if !math.IsNaN(actual) {
			t.Fatalf("%s: expected NaN, got %.17g", context, actual)
		}
		return
	}
	if math.IsNaN(actual) {
		t.Fatalf("%s: expected %.17g, got NaN", context, expected)
	}
	bound := max(tolerance, math.Abs(expected)*tolerance)
	if math.Abs(actual-expected) > bound {
		t.Fatalf("%s: expected %.17g, got %.17g (diff %.3e > %.3e)", context, expected, actual, math.Abs(actual-expected), bound)
	}
}

func assertSameSpectrumOutput(t *testing.T, actual SpectrumOutput, expected SpectrumOutput) {
	t.Helper()
	if actual.Heatmap == nil || expected.Heatmap == nil {
		t.Fatalf("unexpected nil heatmap")
	}
	if !actual.Heatmap.Time.Equal(expected.Heatmap.Time) {
		t.Fatalf("heatmap time mismatch: %v vs %v", actual.Heatmap.Time, expected.Heatmap.Time)
	}
	if actual.Heatmap.ParameterFirst != expected.Heatmap.ParameterFirst ||
		actual.Heatmap.ParameterLast != expected.Heatmap.ParameterLast ||
		actual.Heatmap.ParameterResolution != expected.Heatmap.ParameterResolution ||
		actual.Heatmap.IsEmpty() != expected.Heatmap.IsEmpty() {
		t.Fatalf("heatmap axis/empty mismatch")
	}
	assertClose(t, actual.Heatmap.ValueMin, expected.Heatmap.ValueMin, exactTolerance, "ValueMin")
	assertClose(t, actual.Heatmap.ValueMax, expected.Heatmap.ValueMax, exactTolerance, "ValueMax")
	assertClose(t, actual.DominantCycle, expected.DominantCycle, exactTolerance, "DominantCycle")
	assertClose(t, actual.Sine, expected.Sine, exactTolerance, "Sine")
	assertClose(t, actual.Cosine, expected.Cosine, exactTolerance, "Cosine")
	if !slices.Equal(actual.Heatmap.Values, expected.Heatmap.Values) {
		if len(actual.Heatmap.Values) != len(expected.Heatmap.Values) {
			t.Fatalf("heatmap values len mismatch: %d vs %d", len(actual.Heatmap.Values), len(expected.Heatmap.Values))
		}
		for channelIndex := range actual.Heatmap.Values {
			assertClose(t, actual.Heatmap.Values[channelIndex], expected.Heatmap.Values[channelIndex], exactTolerance, "HeatmapValue")
		}
	}
}

func TestAllReferenceFixtureCases(t *testing.T) {
	t.Parallel()

	baseTime := time.Date(2026, 1, 1, 0, 0, 0, 0, time.UTC)
	for _, tc := range allReferenceCases() {
		t.Run(tc.name, func(t *testing.T) {
			t.Parallel()
			params := tc.params
			indicator, err := NewFilterBankSpectrumParams(&params)
			if err != nil {
				t.Fatalf("construct failed: %v", err)
			}
			channelCount := params.MaxPeriod - params.MinPeriod + 1
			caseHeatmapTolerance := heatmapTolerance
			if params.MaxPeriod > 50 {
				caseHeatmapTolerance = extendedBankHeatmapTolerance
			}
			for sampleIndex, price := range testInput {
				timestamp := baseTime.AddDate(0, 0, sampleIndex)
				result := indicator.Update(price, timestamp)
				if !result.Heatmap.Time.Equal(timestamp) {
					t.Fatalf("bar %d time mismatch", sampleIndex)
				}
				if result.Heatmap.ParameterFirst != float64(params.MinPeriod) ||
					result.Heatmap.ParameterLast != float64(params.MaxPeriod) ||
					result.Heatmap.ParameterResolution != 1.0 {
					t.Fatalf("bar %d parameter axis mismatch", sampleIndex)
				}

				expectedRow := tc.expectedHeatmap[sampleIndex]
				if sampleIndex < indicator.WarmupBars() {
					if indicator.IsPrimed() {
						t.Fatalf("bar %d should not be primed", sampleIndex)
					}
					if !result.Heatmap.IsEmpty() {
						t.Fatalf("bar %d heatmap should be empty", sampleIndex)
					}
					assertClose(t, result.Heatmap.ValueMin, math.NaN(), exactTolerance, "warmup ValueMin")
					assertClose(t, result.Heatmap.ValueMax, math.NaN(), exactTolerance, "warmup ValueMax")
					assertClose(t, result.DominantCycle, tc.expectedDC[sampleIndex], exactTolerance, "warmup DC")
					assertClose(t, result.Sine, tc.expectedSine[sampleIndex], exactTolerance, "warmup Sine")
					assertClose(t, result.Cosine, tc.expectedCosine[sampleIndex], exactTolerance, "warmup Cosine")
					for _, cell := range expectedRow {
						if !math.IsNaN(cell) {
							t.Fatalf("bar %d expected NaN warmup cell, got %v", sampleIndex, cell)
						}
					}
				} else {
					if !indicator.IsPrimed() {
						t.Fatalf("bar %d should be primed", sampleIndex)
					}
					if result.Heatmap.IsEmpty() || len(result.Heatmap.Values) != channelCount {
						t.Fatalf("bar %d unexpected heatmap length %d", sampleIndex, len(result.Heatmap.Values))
					}
					assertClose(t, result.Heatmap.ValueMin, tc.expectedMin[sampleIndex], caseHeatmapTolerance, "ValueMin")
					assertClose(t, result.Heatmap.ValueMax, tc.expectedMax[sampleIndex], caseHeatmapTolerance, "ValueMax")
					assertClose(t, result.DominantCycle, tc.expectedDC[sampleIndex], scalarTolerance, "DominantCycle")
					assertClose(t, result.Sine, tc.expectedSine[sampleIndex], scalarTolerance, "Sine")
					assertClose(t, result.Cosine, tc.expectedCosine[sampleIndex], scalarTolerance, "Cosine")
					for channelIndex := range channelCount {
						assertClose(t, result.Heatmap.Values[channelIndex], expectedRow[channelIndex], caseHeatmapTolerance, "HeatmapCell")
					}
				}
			}
		})
	}
}

func TestMnemonicsMetadataAndDescriptor(t *testing.T) {
	t.Parallel()

	base := *DefaultParams()
	tests := []struct {
		name       string
		mutate     func(*Params)
		wantMain   string
		wantDC     string
		wantSine   string
		wantCosine string
	}{
		{
			name:       "all_zero_components",
			mutate:     func(*Params) {},
			wantMain:   "fbs(8, 50, 10, 40, 10, 0.15)",
			wantDC:     "fbs-dc(8, 50, 10, 40, 10, 0.15)",
			wantSine:   "fbs-sine(8, 50, 10, 40, 10, 0.15)",
			wantCosine: "fbs-cosine(8, 50, 10, 40, 10, 0.15)",
		},
		{
			name: "explicit_default_components",
			mutate: func(params *Params) {
				params.BarComponent = entities.DefaultBarComponent
				params.QuoteComponent = entities.DefaultQuoteComponent
				params.TradeComponent = entities.DefaultTradeComponent
			},
			wantMain:   "fbs(8, 50, 10, 40, 10, 0.15)",
			wantDC:     "fbs-dc(8, 50, 10, 40, 10, 0.15)",
			wantSine:   "fbs-sine(8, 50, 10, 40, 10, 0.15)",
			wantCosine: "fbs-cosine(8, 50, 10, 40, 10, 0.15)",
		},
		{
			name:       "bar_median",
			mutate:     func(params *Params) { params.BarComponent = entities.BarMedianPrice },
			wantMain:   "fbs(8, 50, 10, 40, 10, 0.15, hl/2)",
			wantDC:     "fbs-dc(8, 50, 10, 40, 10, 0.15, hl/2)",
			wantSine:   "fbs-sine(8, 50, 10, 40, 10, 0.15, hl/2)",
			wantCosine: "fbs-cosine(8, 50, 10, 40, 10, 0.15, hl/2)",
		},
		{
			name:       "quote_bid",
			mutate:     func(params *Params) { params.QuoteComponent = entities.QuoteBidPrice },
			wantMain:   "fbs(8, 50, 10, 40, 10, 0.15, b)",
			wantDC:     "fbs-dc(8, 50, 10, 40, 10, 0.15, b)",
			wantSine:   "fbs-sine(8, 50, 10, 40, 10, 0.15, b)",
			wantCosine: "fbs-cosine(8, 50, 10, 40, 10, 0.15, b)",
		},
		{
			name:       "trade_volume",
			mutate:     func(params *Params) { params.TradeComponent = entities.TradeVolume },
			wantMain:   "fbs(8, 50, 10, 40, 10, 0.15, v)",
			wantDC:     "fbs-dc(8, 50, 10, 40, 10, 0.15, v)",
			wantSine:   "fbs-sine(8, 50, 10, 40, 10, 0.15, v)",
			wantCosine: "fbs-cosine(8, 50, 10, 40, 10, 0.15, v)",
		},
		{
			name: "bar_and_quote",
			mutate: func(params *Params) {
				params.BarComponent = entities.BarTypicalPrice
				params.QuoteComponent = entities.QuoteAskPrice
			},
			wantMain:   "fbs(8, 50, 10, 40, 10, 0.15, hlc/3, a)",
			wantDC:     "fbs-dc(8, 50, 10, 40, 10, 0.15, hlc/3, a)",
			wantSine:   "fbs-sine(8, 50, 10, 40, 10, 0.15, hlc/3, a)",
			wantCosine: "fbs-cosine(8, 50, 10, 40, 10, 0.15, hlc/3, a)",
		},
		{
			name: "bar_and_trade",
			mutate: func(params *Params) {
				params.BarComponent = entities.BarOpenPrice
				params.TradeComponent = entities.TradeVolume
			},
			wantMain:   "fbs(8, 50, 10, 40, 10, 0.15, o, v)",
			wantDC:     "fbs-dc(8, 50, 10, 40, 10, 0.15, o, v)",
			wantSine:   "fbs-sine(8, 50, 10, 40, 10, 0.15, o, v)",
			wantCosine: "fbs-cosine(8, 50, 10, 40, 10, 0.15, o, v)",
		},
		{
			name: "quote_and_trade",
			mutate: func(params *Params) {
				params.QuoteComponent = entities.QuoteWeightedPrice
				params.TradeComponent = entities.TradeVolume
			},
			wantMain:   "fbs(8, 50, 10, 40, 10, 0.15, (bbs+aas)/(bs+as), v)",
			wantDC:     "fbs-dc(8, 50, 10, 40, 10, 0.15, (bbs+aas)/(bs+as), v)",
			wantSine:   "fbs-sine(8, 50, 10, 40, 10, 0.15, (bbs+aas)/(bs+as), v)",
			wantCosine: "fbs-cosine(8, 50, 10, 40, 10, 0.15, (bbs+aas)/(bs+as), v)",
		},
		{
			name: "all_three_and_custom_params",
			mutate: func(params *Params) {
				params.MinPeriod = 10
				params.MaxPeriod = 30
				params.CentroidMinPeriod = 12
				params.HighpassPeriod = 40.5
				params.MedianLength = 5
				params.Bandwidth = 0.10
				params.BarComponent = entities.BarWeightedPrice
				params.QuoteComponent = entities.QuoteSpreadBp
				params.TradeComponent = entities.TradeVolume
			},
			wantMain:   "fbs(10, 30, 12, 40.5, 5, 0.1, hlcc/4, spread bp, v)",
			wantDC:     "fbs-dc(10, 30, 12, 40.5, 5, 0.1, hlcc/4, spread bp, v)",
			wantSine:   "fbs-sine(10, 30, 12, 40.5, 5, 0.1, hlcc/4, spread bp, v)",
			wantCosine: "fbs-cosine(10, 30, 12, 40.5, 5, 0.1, hlcc/4, spread bp, v)",
		},
	}

	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			t.Parallel()
			params := base
			tc.mutate(&params)
			if got := params.Mnemonic(); got != tc.wantMain {
				t.Fatalf("Mnemonic() = %q, want %q", got, tc.wantMain)
			}
			if got := params.DominantCycleMnemonic(); got != tc.wantDC {
				t.Fatalf("DominantCycleMnemonic() = %q, want %q", got, tc.wantDC)
			}
			if got := params.SineMnemonic(); got != tc.wantSine {
				t.Fatalf("SineMnemonic() = %q, want %q", got, tc.wantSine)
			}
			if got := params.CosineMnemonic(); got != tc.wantCosine {
				t.Fatalf("CosineMnemonic() = %q, want %q", got, tc.wantCosine)
			}
			indicator, err := NewFilterBankSpectrum(&params)
			if err != nil {
				t.Fatalf("construct failed: %v", err)
			}
			meta := indicator.Metadata()
			if meta.Identifier != core.FilterBankSpectrum {
				t.Fatalf("Identifier = %v, want %v", meta.Identifier, core.FilterBankSpectrum)
			}
			if meta.Mnemonic != tc.wantMain {
				t.Fatalf("meta.Mnemonic = %q, want %q", meta.Mnemonic, tc.wantMain)
			}
			if len(meta.Outputs) != 4 {
				t.Fatalf("len(meta.Outputs) = %d, want 4", len(meta.Outputs))
			}
			if meta.Outputs[0].Shape != shape.Heatmap || meta.Outputs[0].Mnemonic != tc.wantMain || meta.Outputs[0].Kind != int(Value) {
				t.Fatalf("unexpected output[0]: %+v", meta.Outputs[0])
			}
			if meta.Outputs[1].Shape != shape.Scalar || meta.Outputs[1].Mnemonic != tc.wantDC || meta.Outputs[1].Kind != int(DominantCycle) {
				t.Fatalf("unexpected output[1]: %+v", meta.Outputs[1])
			}
			if meta.Outputs[2].Shape != shape.Scalar || meta.Outputs[2].Mnemonic != tc.wantSine || meta.Outputs[2].Kind != int(Sine) {
				t.Fatalf("unexpected output[2]: %+v", meta.Outputs[2])
			}
			if meta.Outputs[3].Shape != shape.Scalar || meta.Outputs[3].Mnemonic != tc.wantCosine || meta.Outputs[3].Kind != int(Cosine) {
				t.Fatalf("unexpected output[3]: %+v", meta.Outputs[3])
			}
		})
	}

	desc, ok := core.DescriptorOf(core.FilterBankSpectrum)
	if !ok {
		t.Fatalf("missing descriptor for FilterBankSpectrum")
	}
	if desc.Family != "John Ehlers" ||
		desc.Adaptivity != core.Adaptive ||
		desc.InputRequirement != core.ScalarInput ||
		desc.VolumeUsage != core.NoVolume ||
		len(desc.Outputs) != 4 ||
		desc.Outputs[0].Role != core.Spectrum ||
		desc.Outputs[0].Pane != core.Own ||
		desc.Outputs[1].Role != core.CyclePeriod ||
		desc.Outputs[1].Pane != core.Own ||
		desc.Outputs[2].Role != core.Oscillator ||
		desc.Outputs[2].Pane != core.Own ||
		desc.Outputs[3].Role != core.Signal ||
		desc.Outputs[3].Pane != core.Own {
		t.Fatalf("unexpected descriptor: %+v", desc)
	}
}

func TestAtomicityResetAndValidation(t *testing.T) {
	t.Parallel()

	invalidCases := []Params{
		{MinPeriod: 7, MaxPeriod: 50, CentroidMinPeriod: 10, HighpassPeriod: 40, MedianLength: 10, Bandwidth: 0.15},
		{MinPeriod: 20, MaxPeriod: 19, CentroidMinPeriod: 20, HighpassPeriod: 40, MedianLength: 10, Bandwidth: 0.15},
		{MinPeriod: 8, MaxPeriod: 50, CentroidMinPeriod: 7, HighpassPeriod: 40, MedianLength: 10, Bandwidth: 0.15},
		{MinPeriod: 8, MaxPeriod: 50, CentroidMinPeriod: 51, HighpassPeriod: 40, MedianLength: 10, Bandwidth: 0.15},
		{MinPeriod: 8, MaxPeriod: 50, CentroidMinPeriod: 10, HighpassPeriod: 4.0, MedianLength: 10, Bandwidth: 0.15},
		{MinPeriod: 8, MaxPeriod: 50, CentroidMinPeriod: 10, HighpassPeriod: math.Inf(1), MedianLength: 10, Bandwidth: 0.15},
		{MinPeriod: 8, MaxPeriod: 50, CentroidMinPeriod: 10, HighpassPeriod: 40, MedianLength: 0, Bandwidth: 0.15},
		{MinPeriod: 8, MaxPeriod: 50, CentroidMinPeriod: 10, HighpassPeriod: 40, MedianLength: 10, Bandwidth: 0.0},
		{MinPeriod: 8, MaxPeriod: 50, CentroidMinPeriod: 10, HighpassPeriod: 40, MedianLength: 10, Bandwidth: 0.51},
		{MinPeriod: 8, MaxPeriod: 50, CentroidMinPeriod: 10, HighpassPeriod: 40, MedianLength: 10, Bandwidth: math.NaN()},
	}
	for caseIndex, badParams := range invalidCases {
		candidate := badParams
		if _, err := NewFilterBankSpectrumParams(&candidate); err == nil {
			t.Fatalf("case %d: expected validation error", caseIndex)
		}
	}

	indicator, err := NewFilterBankSpectrumDefault()
	if err != nil {
		t.Fatalf("construct failed: %v", err)
	}
	control, err := NewFilterBankSpectrumDefault()
	if err != nil {
		t.Fatalf("construct failed: %v", err)
	}
	baseTime := time.Date(2026, 1, 1, 0, 0, 0, 0, time.UTC)
	for sampleIndex := range 80 {
		timestamp := baseTime.AddDate(0, 0, sampleIndex)
		indicator.Update(testInput[sampleIndex], timestamp)
		control.Update(testInput[sampleIndex], timestamp)
	}

	beforeCount := indicator.SamplesSeen()
	beforeState := indicator.State()
	nanTime := baseTime.AddDate(0, 0, 999)
	nanOutput := indicator.Update(math.NaN(), nanTime)
	if !nanOutput.Heatmap.IsEmpty() || !nanOutput.Heatmap.Time.Equal(nanTime) {
		t.Fatalf("unexpected NaN output")
	}
	for _, badSample := range []float64{math.Inf(1), math.Inf(-1), 1e308} {
		if _, updateErr := indicator.TryUpdate(badSample, nanTime); updateErr == nil {
			t.Fatalf("expected error for sample %v", badSample)
		}
	}
	if indicator.SamplesSeen() != beforeCount || !slices.Equal(indicator.State().Decibels, beforeState.Decibels) {
		t.Fatalf("state mutated on invalid sample")
	}

	nextTime := baseTime.AddDate(0, 0, 80)
	assertSameSpectrumOutput(t, indicator.Update(testInput[80], nextTime), control.Update(testInput[80], nextTime))

	snapshot := indicator.Output()
	snapshot.Heatmap.Values[0] = -999.0
	afterTime := baseTime.AddDate(0, 0, 81)
	assertSameSpectrumOutput(t, indicator.Update(testInput[81], afterTime), control.Update(testInput[81], afterTime))

	indicator.Reset()
	fresh, err := NewFilterBankSpectrumDefault()
	if err != nil {
		t.Fatalf("construct failed: %v", err)
	}
	for sampleIndex, price := range testInput {
		timestamp := baseTime.AddDate(0, 0, sampleIndex)
		assertSameSpectrumOutput(t, indicator.Update(price, timestamp), fresh.Update(price, timestamp))
	}
}

func TestEntityUpdates(t *testing.T) {
	t.Parallel()

	scalarInd, err := NewFilterBankSpectrumDefault()
	if err != nil {
		t.Fatalf("construct failed: %v", err)
	}
	barInd, err := NewFilterBankSpectrumDefault()
	if err != nil {
		t.Fatalf("construct failed: %v", err)
	}
	quoteInd, err := NewFilterBankSpectrumDefault()
	if err != nil {
		t.Fatalf("construct failed: %v", err)
	}
	tradeInd, err := NewFilterBankSpectrumDefault()
	if err != nil {
		t.Fatalf("construct failed: %v", err)
	}
	openParams := *DefaultParams()
	openParams.BarComponent = entities.BarOpenPrice
	openInd, err := NewFilterBankSpectrumParams(&openParams)
	if err != nil {
		t.Fatalf("construct failed: %v", err)
	}
	openRef, err := NewFilterBankSpectrumDefault()
	if err != nil {
		t.Fatalf("construct failed: %v", err)
	}

	baseTime := time.Date(2026, 1, 1, 0, 0, 0, 0, time.UTC)
	for sampleIndex, closePrice := range testInput {
		timestamp := baseTime.AddDate(0, 0, sampleIndex)
		openPrice := testOpen[sampleIndex]
		highPrice := testHigh[sampleIndex]
		lowPrice := testLow[sampleIndex]

		outScalar := scalarInd.UpdateScalar(&entities.Scalar{Time: timestamp, Value: closePrice})
		outBar := barInd.UpdateBar(&entities.Bar{
			Time:   timestamp,
			Open:   openPrice,
			High:   highPrice,
			Low:    lowPrice,
			Close:  closePrice,
			Volume: 1000.0,
		})
		outQuote := quoteInd.UpdateQuote(&entities.Quote{
			Time: timestamp,
			Bid:  closePrice,
			Ask:  closePrice,
		})
		outTrade := tradeInd.UpdateTrade(&entities.Trade{
			Time:  timestamp,
			Price: closePrice,
		})

		wantWrapped := SpectrumOutput{
			Heatmap:       outScalar[0].(*outputs.Heatmap),
			DominantCycle: outScalar[1].(entities.Scalar).Value,
			Sine:          outScalar[2].(entities.Scalar).Value,
			Cosine:        outScalar[3].(entities.Scalar).Value,
		}
		for _, candidate := range []core.Output{outBar, outQuote, outTrade} {
			gotWrapped := SpectrumOutput{
				Heatmap:       candidate[0].(*outputs.Heatmap),
				DominantCycle: candidate[1].(entities.Scalar).Value,
				Sine:          candidate[2].(entities.Scalar).Value,
				Cosine:        candidate[3].(entities.Scalar).Value,
			}
			assertSameSpectrumOutput(t, gotWrapped, wantWrapped)
		}

		outOpenBar := openInd.UpdateBar(&entities.Bar{
			Time:   timestamp,
			Open:   openPrice,
			High:   highPrice,
			Low:    lowPrice,
			Close:  closePrice,
			Volume: 1000.0,
		})
		outOpenRef := openRef.UpdateScalar(&entities.Scalar{Time: timestamp, Value: openPrice})
		assertSameSpectrumOutput(
			t,
			SpectrumOutput{
				Heatmap:       outOpenBar[0].(*outputs.Heatmap),
				DominantCycle: outOpenBar[1].(entities.Scalar).Value,
				Sine:          outOpenBar[2].(entities.Scalar).Value,
				Cosine:        outOpenBar[3].(entities.Scalar).Value,
			},
			SpectrumOutput{
				Heatmap:       outOpenRef[0].(*outputs.Heatmap),
				DominantCycle: outOpenRef[1].(entities.Scalar).Value,
				Sine:          outOpenRef[2].(entities.Scalar).Value,
				Cosine:        outOpenRef[3].(entities.Scalar).Value,
			},
		)
	}
}
