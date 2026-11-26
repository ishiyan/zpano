//nolint:testpackage
package griffithsspectrum

import (
	"math"
	"testing"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
	"zpano/indicators/core/outputs"
	"zpano/indicators/core/outputs/shape"
)

const fixtureTolerance = 2e-13

func assertCloseOrNaN(t *testing.T, actual, expected float64, label string) {
	t.Helper()
	if math.IsNaN(expected) {
		if !math.IsNaN(actual) {
			t.Fatalf("%s: got %v, want NaN", label, actual)
		}
		return
	}
	if math.IsNaN(actual) || math.Abs(actual-expected) > fixtureTolerance {
		t.Fatalf("%s: got %.17g, want %.17g (diff %.3e)", label, actual, expected, math.Abs(actual-expected))
	}
}

func TestGriffithsSpectrumReferenceFixtures(t *testing.T) {
	t.Parallel()

	cases := []struct {
		name            string
		params          Params
		expectedHeatmap [][]float64
		expectedMin     []float64
		expectedMax     []float64
		expectedIP      []float64
	}{
		{
			name:            "LB10_UB40_L40",
			params:          Params{LowerBound: 10, UpperBound: 40, Length: 40},
			expectedHeatmap: expectedLB10_UB40_L40_HEATMAP,
			expectedMin:     expectedLB10_UB40_L40_MIN,
			expectedMax:     expectedLB10_UB40_L40_MAX,
			expectedIP:      expectedLB10_UB40_L40_IP,
		},
		{
			name:            "LB10_UB40_L54",
			params:          Params{LowerBound: 10, UpperBound: 40, Length: 54},
			expectedHeatmap: expectedLB10_UB40_L54_HEATMAP,
			expectedMin:     expectedLB10_UB40_L54_MIN,
			expectedMax:     expectedLB10_UB40_L54_MAX,
			expectedIP:      expectedLB10_UB40_L54_IP,
		},
		{
			name:            "LB18_UB40_L40",
			params:          Params{LowerBound: 18, UpperBound: 40, Length: 40},
			expectedHeatmap: expectedLB18_UB40_L40_HEATMAP,
			expectedMin:     expectedLB18_UB40_L40_MIN,
			expectedMax:     expectedLB18_UB40_L40_MAX,
			expectedIP:      expectedLB18_UB40_L40_IP,
		},
		{
			name:            "LB18_UB40_L80",
			params:          Params{LowerBound: 18, UpperBound: 40, Length: 80},
			expectedHeatmap: expectedLB18_UB40_L80_HEATMAP,
			expectedMin:     expectedLB18_UB40_L80_MIN,
			expectedMax:     expectedLB18_UB40_L80_MAX,
			expectedIP:      expectedLB18_UB40_L80_IP,
		},
		{
			name:            "LB12_UB24_L24",
			params:          Params{LowerBound: 12, UpperBound: 24, Length: 24},
			expectedHeatmap: expectedLB12_UB24_L24_HEATMAP,
			expectedMin:     expectedLB12_UB24_L24_MIN,
			expectedMax:     expectedLB12_UB24_L24_MAX,
			expectedIP:      expectedLB12_UB24_L24_IP,
		},
		{
			name:            "LB9_UB18_L18",
			params:          Params{LowerBound: 9, UpperBound: 18, Length: 18},
			expectedHeatmap: expectedLB9_UB18_L18_HEATMAP,
			expectedMin:     expectedLB9_UB18_L18_MIN,
			expectedMax:     expectedLB9_UB18_L18_MAX,
			expectedIP:      expectedLB9_UB18_L18_IP,
		},
		{
			name:            "LB9_UB99_L99",
			params:          Params{LowerBound: 9, UpperBound: 99, Length: 99},
			expectedHeatmap: expectedLB9_UB99_L99_HEATMAP,
			expectedMin:     expectedLB9_UB99_L99_MIN,
			expectedMax:     expectedLB9_UB99_L99_MAX,
			expectedIP:      expectedLB9_UB99_L99_IP,
		},
		{
			name:            "LB24_UB60_L60",
			params:          Params{LowerBound: 24, UpperBound: 60, Length: 60},
			expectedHeatmap: expectedLB24_UB60_L60_HEATMAP,
			expectedMin:     expectedLB24_UB60_L60_MIN,
			expectedMax:     expectedLB24_UB60_L60_MAX,
			expectedIP:      expectedLB24_UB60_L60_IP,
		},
	}

	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			t.Parallel()
			indicator, err := NewGriffithsSpectrumParams(&tc.params)
			if err != nil {
				t.Fatalf("unexpected error: %v", err)
			}
			binsCount := tc.params.UpperBound - tc.params.LowerBound + 1
			primeCount := max(4, tc.params.Length)
			baseTime := time.Date(2025, time.January, 1, 0, 0, 0, 0, time.UTC)

			for barIndex, price := range testInput {
				stamp := baseTime.AddDate(0, 0, barIndex)
				result := indicator.Update(price, stamp)
				if gotPrimed := indicator.IsPrimed(); gotPrimed != (barIndex+1 >= primeCount) {
					t.Fatalf("bar %d: IsPrimed() = %v, want %v", barIndex, gotPrimed, barIndex+1 >= primeCount)
				}
				if barIndex+1 < primeCount {
					if !result.Heatmap.IsEmpty() {
						t.Fatalf("bar %d: expected empty heatmap before prime", barIndex)
					}
				} else {
					if len(result.Heatmap.Values) != binsCount {
						t.Fatalf("bar %d: len(Values) = %d, want %d", barIndex, len(result.Heatmap.Values), binsCount)
					}
					for binIndex, expectedCell := range tc.expectedHeatmap[barIndex] {
						assertCloseOrNaN(t, result.Heatmap.Values[binIndex], expectedCell, tc.name)
					}
				}
				assertCloseOrNaN(t, result.Heatmap.ValueMin, tc.expectedMin[barIndex], tc.name+" min")
				assertCloseOrNaN(t, result.Heatmap.ValueMax, tc.expectedMax[barIndex], tc.name+" max")
				assertCloseOrNaN(t, result.InstantaneousPeriod, tc.expectedIP[barIndex], tc.name+" ip")
			}

			state := indicator.State()
			if state.Coefficients[0] != 0.0 || state.Coefficients[len(state.Coefficients)-1] != 0.0 {
				t.Fatalf("expected boundary coefficients to remain 0, got %v and %v",
					state.Coefficients[0], state.Coefficients[len(state.Coefficients)-1])
			}
		})
	}
}

func TestGriffithsSpectrumMnemonicsAndMetadata(t *testing.T) {
	t.Parallel()

	cases := []struct {
		name     string
		params   Params
		wantMain string
		wantIP   string
	}{
		{
			name:     "all zero components",
			params:   *DefaultParams(),
			wantMain: "gs(10, 40, 40)",
			wantIP:   "gs-ip(10, 40, 40)",
		},
		{
			name: "bar median",
			params: Params{
				LowerBound:   12,
				UpperBound:   24,
				Length:       24,
				BarComponent: entities.BarMedianPrice,
			},
			wantMain: "gs(12, 24, 24, hl/2)",
			wantIP:   "gs-ip(12, 24, 24, hl/2)",
		},
		{
			name: "quote weighted",
			params: Params{
				LowerBound:     12,
				UpperBound:     24,
				Length:         24,
				QuoteComponent: entities.QuoteWeightedPrice,
			},
			wantMain: "gs(12, 24, 24, (bbs+aas)/(bs+as))",
			wantIP:   "gs-ip(12, 24, 24, (bbs+aas)/(bs+as))",
		},
		{
			name: "trade volume",
			params: Params{
				LowerBound:     12,
				UpperBound:     24,
				Length:         24,
				TradeComponent: entities.TradeVolume,
			},
			wantMain: "gs(12, 24, 24, v)",
			wantIP:   "gs-ip(12, 24, 24, v)",
		},
		{
			name: "bar typical and quote ask",
			params: Params{
				LowerBound:     18,
				UpperBound:     40,
				Length:         54,
				BarComponent:   entities.BarTypicalPrice,
				QuoteComponent: entities.QuoteAskPrice,
			},
			wantMain: "gs(18, 40, 54, hlc/3, a)",
			wantIP:   "gs-ip(18, 40, 54, hlc/3, a)",
		},
		{
			name: "all three components",
			params: Params{
				LowerBound:     9,
				UpperBound:     99,
				Length:         99,
				BarComponent:   entities.BarOpenPrice,
				QuoteComponent: entities.QuoteBidPrice,
				TradeComponent: entities.TradeVolume,
			},
			wantMain: "gs(9, 99, 99, o, b, v)",
			wantIP:   "gs-ip(9, 99, 99, o, b, v)",
		},
	}

	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			t.Parallel()
			if got := tc.params.Mnemonic(); got != tc.wantMain {
				t.Fatalf("Mnemonic() = %q, want %q", got, tc.wantMain)
			}
			if got := tc.params.InstantaneousPeriodMnemonic(); got != tc.wantIP {
				t.Fatalf("InstantaneousPeriodMnemonic() = %q, want %q", got, tc.wantIP)
			}
		})
	}

	indicator, err := NewGriffithsSpectrumDefault()
	if err != nil {
		t.Fatalf("NewGriffithsSpectrumDefault() failed: %v", err)
	}
	meta := indicator.Metadata()
	if meta.Identifier != core.GriffithsSpectrum {
		t.Fatalf("Identifier = %v, want %v", meta.Identifier, core.GriffithsSpectrum)
	}
	if len(meta.Outputs) != 2 {
		t.Fatalf("len(Outputs) = %d, want 2", len(meta.Outputs))
	}
	if meta.Outputs[0].Shape != shape.Heatmap || meta.Outputs[0].Mnemonic != "gs(10, 40, 40)" {
		t.Fatalf("unexpected output[0]: %+v", meta.Outputs[0])
	}
	if meta.Outputs[1].Shape != shape.Scalar || meta.Outputs[1].Mnemonic != "gs-ip(10, 40, 40)" {
		t.Fatalf("unexpected output[1]: %+v", meta.Outputs[1])
	}

	descriptor, ok := core.DescriptorOf(core.GriffithsSpectrum)
	if !ok {
		t.Fatal("missing descriptor for GriffithsSpectrum")
	}
	if descriptor.Family != "John Ehlers" || descriptor.Adaptivity != core.Adaptive {
		t.Fatalf("unexpected descriptor: %+v", descriptor)
	}
}

func TestGriffithsSpectrumEntityRoutingAndEdgeCases(t *testing.T) {
	t.Parallel()

	scalarInd, _ := NewGriffithsSpectrumDefault()
	barCloseInd, _ := NewGriffithsSpectrumDefault()
	barMedianInd, _ := NewGriffithsSpectrumParams(&Params{
		LowerBound:   10,
		UpperBound:   40,
		Length:       40,
		BarComponent: entities.BarMedianPrice,
	})
	medianDirect, _ := NewGriffithsSpectrumDefault()
	quoteInd, _ := NewGriffithsSpectrumDefault()
	tradeInd, _ := NewGriffithsSpectrumDefault()
	baseTime := time.Date(2025, time.January, 1, 0, 0, 0, 0, time.UTC)

	for barIndex := range 60 {
		stamp := baseTime.AddDate(0, 0, barIndex)
		closePrice := testInput[barIndex]
		bar := entities.Bar{
			Time:   stamp,
			Open:   testOpen[barIndex],
			High:   testHigh[barIndex],
			Low:    testLow[barIndex],
			Close:  closePrice,
			Volume: 1000,
		}
		scalarOut := scalarInd.UpdateScalar(&entities.Scalar{Time: stamp, Value: closePrice})
		barOut := barCloseInd.UpdateBar(&bar)
		quoteOut := quoteInd.UpdateQuote(&entities.Quote{
			Time:    stamp,
			Bid:     closePrice - 0.5,
			Ask:     closePrice + 0.5,
			BidSize: 10,
			AskSize: 10,
		})
		tradeOut := tradeInd.UpdateTrade(&entities.Trade{Time: stamp, Price: closePrice, Volume: 50})

		scalarHeatmap := scalarOut[0].(*outputs.Heatmap)
		barHeatmap := barOut[0].(*outputs.Heatmap)
		quoteHeatmap := quoteOut[0].(*outputs.Heatmap)
		tradeHeatmap := tradeOut[0].(*outputs.Heatmap)
		if len(scalarHeatmap.Values) != len(barHeatmap.Values) ||
			len(scalarHeatmap.Values) != len(quoteHeatmap.Values) ||
			len(scalarHeatmap.Values) != len(tradeHeatmap.Values) {
			t.Fatalf("bar %d: entity output length mismatch", barIndex)
		}
		assertCloseOrNaN(t, scalarOut[1].(entities.Scalar).Value, barOut[1].(entities.Scalar).Value, "bar ip")

		barMedianOut := barMedianInd.UpdateBar(&bar)
		expectedMedian := medianDirect.Update((testHigh[barIndex]+testLow[barIndex])/2.0, stamp)
		assertCloseOrNaN(t, barMedianOut[1].(entities.Scalar).Value, expectedMedian.InstantaneousPeriod, "median ip")

		if !scalarHeatmap.IsEmpty() {
			scalarHeatmap.Values[0] = -999.0
		}
	}

	clean, _ := NewGriffithsSpectrumDefault()
	var cleanLast SpectrumOutput
	for barIndex := range 60 {
		cleanLast = clean.Update(testInput[barIndex], baseTime)
	}
	if scalarInd.Output().Heatmap.Values[0] != cleanLast.Heatmap.Values[0] {
		t.Fatal("mutating returned heatmap slice corrupted stored output")
	}

	shortInd, _ := NewGriffithsSpectrumParams(&Params{LowerBound: 18, UpperBound: 40, Length: 2})
	for step := 1; step <= 10; step++ {
		out := shortInd.Update(100.0, baseTime)
		if step < 4 {
			if !out.Heatmap.IsEmpty() || !math.IsNaN(out.InstantaneousPeriod) {
				t.Fatalf("step %d: expected unprimed output", step)
			}
		} else if out.InstantaneousPeriod != 18.0 {
			t.Fatalf("step %d: expected tie period 18.0, got %v", step, out.InstantaneousPeriod)
		}
	}

	subject, _ := NewGriffithsSpectrumDefault()
	reference, _ := NewGriffithsSpectrumDefault()
	for barIndex := range 50 {
		before := subject.State()
		missing := subject.Update(math.NaN(), baseTime)
		if !missing.Heatmap.IsEmpty() || !math.IsNaN(missing.InstantaneousPeriod) {
			t.Fatal("expected empty output on NaN")
		}
		if subject.State().AcceptedSamples != before.AcceptedSamples {
			t.Fatal("NaN modified accepted sample count")
		}
		got := subject.Update(testInput[barIndex], baseTime)
		want := reference.Update(testInput[barIndex], baseTime)
		assertCloseOrNaN(t, got.InstantaneousPeriod, want.InstantaneousPeriod, "nan skip ip")
	}

	beforeErr := subject.State()
	if _, err := subject.TryUpdate(math.Inf(1), baseTime); err == nil {
		t.Fatal("expected error for +Inf")
	}
	if subject.State().AcceptedSamples != beforeErr.AcceptedSamples {
		t.Fatal("+Inf mutated state")
	}

	subject.Reset()
	if subject.SamplesSeen() != 0 || subject.IsPrimed() {
		t.Fatal("Reset() did not clear state")
	}

	invalidParams := []Params{
		{LowerBound: 2, UpperBound: 40, Length: 40},
		{LowerBound: 100, UpperBound: 100, Length: 40},
		{LowerBound: 40, UpperBound: 40, Length: 40},
		{LowerBound: 41, UpperBound: 40, Length: 40},
		{LowerBound: 10, UpperBound: 100, Length: 40},
		{LowerBound: 10, UpperBound: 40, Length: 1},
		{LowerBound: 10, UpperBound: 40, Length: 100},
	}
	for _, bad := range invalidParams {
		if _, err := NewGriffithsSpectrumParams(&bad); err == nil {
			t.Fatalf("expected validation error for %+v", bad)
		}
	}
}
