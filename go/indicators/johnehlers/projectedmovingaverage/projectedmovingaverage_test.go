//nolint:testpackage
package projectedmovingaverage

import (
	"fmt"
	"math"
	"testing"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
	"zpano/indicators/core/outputs/shape"
)

const testTolerance = 5e-13

func assertSeriesMatch(t *testing.T, actual, expected []float64, label string) {
	t.Helper()
	if len(actual) != len(expected) {
		t.Fatalf("%s: len(actual)=%d, len(expected)=%d", label, len(actual), len(expected))
	}
	for barIndex, expectedValue := range expected {
		actualValue := actual[barIndex]
		if math.IsNaN(expectedValue) {
			if !math.IsNaN(actualValue) {
				t.Fatalf("%s[%d]: expected NaN, got %.16g", label, barIndex, actualValue)
			}
			continue
		}
		if !isFiniteFloat(actualValue) {
			t.Fatalf("%s[%d]: expected finite %.16g, got %.16g", label, barIndex, expectedValue, actualValue)
		}
		scale := math.Max(1.0, math.Abs(expectedValue))
		if math.Abs(actualValue-expectedValue) > testTolerance*scale {
			t.Fatalf(
				"%s[%d]: actual=%.16g, expected=%.16g, diff=%.3e",
				label,
				barIndex,
				actualValue,
				expectedValue,
				math.Abs(actualValue-expectedValue),
			)
		}
	}
}

func TestProjectedMovingAverageReferenceVectors(t *testing.T) {
	t.Parallel()

	cases := []struct {
		length                  int
		expectedPma             []float64
		expectedSlope           []float64
		expectedPrediction      []float64
		expectedSlopePrediction []float64
		expectedSma             []float64
	}{
		{2, expectedL2_PMA, expectedL2_SLOPE, expectedL2_PREDICTION, expectedL2_SLOPE_PREDICTION, expectedL2_SMA},
		{3, expectedL3_PMA, expectedL3_SLOPE, expectedL3_PREDICTION, expectedL3_SLOPE_PREDICTION, expectedL3_SMA},
		{4, expectedL4_PMA, expectedL4_SLOPE, expectedL4_PREDICTION, expectedL4_SLOPE_PREDICTION, expectedL4_SMA},
		{5, expectedL5_PMA, expectedL5_SLOPE, expectedL5_PREDICTION, expectedL5_SLOPE_PREDICTION, expectedL5_SMA},
		{8, expectedL8_PMA, expectedL8_SLOPE, expectedL8_PREDICTION, expectedL8_SLOPE_PREDICTION, expectedL8_SMA},
		{14, expectedL14_PMA, expectedL14_SLOPE, expectedL14_PREDICTION, expectedL14_SLOPE_PREDICTION, expectedL14_SMA},
		{20, expectedL20_PMA, expectedL20_SLOPE, expectedL20_PREDICTION, expectedL20_SLOPE_PREDICTION, expectedL20_SMA},
		{30, expectedL30_PMA, expectedL30_SLOPE, expectedL30_PREDICTION, expectedL30_SLOPE_PREDICTION, expectedL30_SMA},
		{60, expectedL60_PMA, expectedL60_SLOPE, expectedL60_PREDICTION, expectedL60_SLOPE_PREDICTION, expectedL60_SMA},
		{100, expectedL100_PMA, expectedL100_SLOPE, expectedL100_PREDICTION, expectedL100_SLOPE_PREDICTION, expectedL100_SMA},
		{200, expectedL200_PMA, expectedL200_SLOPE, expectedL200_PREDICTION, expectedL200_SLOPE_PREDICTION, expectedL200_SMA},
		{252, expectedL252_PMA, expectedL252_SLOPE, expectedL252_PREDICTION, expectedL252_SLOPE_PREDICTION, expectedL252_SMA},
	}

	for _, tc := range cases {
		tc := tc
		t.Run(fmt.Sprintf("L%d", tc.length), func(t *testing.T) {
			t.Parallel()

			indicator, err := NewProjectedMovingAverage(&Params{Length: tc.length})
			if err != nil {
				t.Fatalf("NewProjectedMovingAverage(L=%d): %v", tc.length, err)
			}
			if indicator.Length() != tc.length {
				t.Fatalf("Length() = %d, want %d", indicator.Length(), tc.length)
			}
			if indicator.WarmupBars() != tc.length-1 {
				t.Fatalf("WarmupBars() = %d, want %d", indicator.WarmupBars(), tc.length-1)
			}
			if indicator.PredictionWarmupBars() != tc.length+1 {
				t.Fatalf("PredictionWarmupBars() = %d, want %d", indicator.PredictionWarmupBars(), tc.length+1)
			}
			if indicator.SlopePredictionWarmupBars() != tc.length+3 {
				t.Fatalf("SlopePredictionWarmupBars() = %d, want %d", indicator.SlopePredictionWarmupBars(), tc.length+3)
			}

			actualPma := make([]float64, len(testInput))
			actualSlope := make([]float64, len(testInput))
			actualPrediction := make([]float64, len(testInput))
			actualSlopePrediction := make([]float64, len(testInput))
			actualSma := make([]float64, len(testInput))

			for barIndex, closePrice := range testInput {
				computed := indicator.Update(closePrice)
				actualPma[barIndex] = computed.Pma
				actualSlope[barIndex] = computed.Slope
				actualPrediction[barIndex] = computed.Prediction
				actualSlopePrediction[barIndex] = computed.SlopePrediction
				actualSma[barIndex] = computed.Sma

				if got, want := indicator.IsPrimed(), barIndex >= tc.length-1; got != want {
					t.Fatalf("bar %d: IsPrimed()=%v, want %v", barIndex, got, want)
				}
				if got, want := indicator.IsPredictionPrimed(), barIndex >= tc.length+1; got != want {
					t.Fatalf("bar %d: IsPredictionPrimed()=%v, want %v", barIndex, got, want)
				}
				if got, want := indicator.IsSlopePredictionPrimed(), barIndex >= tc.length+3; got != want {
					t.Fatalf("bar %d: IsSlopePredictionPrimed()=%v, want %v", barIndex, got, want)
				}
			}

			assertSeriesMatch(t, actualPma, tc.expectedPma, "PMA")
			assertSeriesMatch(t, actualSlope, tc.expectedSlope, "SLOPE")
			assertSeriesMatch(t, actualPrediction, tc.expectedPrediction, "PREDICTION")
			assertSeriesMatch(t, actualSlopePrediction, tc.expectedSlopePrediction, "SLOPE_PREDICTION")
			assertSeriesMatch(t, actualSma, tc.expectedSma, "SMA")
		})
	}
}

func TestProjectedMovingAverageMnemonicsAndMetadata(t *testing.T) {
	t.Parallel()

	mnemonicCases := []struct {
		name     string
		params   Params
		expected string
	}{
		{"all_zero", Params{Length: 20}, "pma(20)"},
		{"bar_only", Params{Length: 14, BarComponent: entities.BarMedianPrice}, "pma(14, hl/2)"},
		{"quote_only", Params{Length: 14, QuoteComponent: entities.QuoteWeightedPrice}, "pma(14, (bbs+aas)/(bs+as))"},
		{"trade_only", Params{Length: 14, TradeComponent: entities.TradeVolume}, "pma(14, v)"},
		{"bar_and_quote", Params{Length: 14, BarComponent: entities.BarTypicalPrice, QuoteComponent: entities.QuoteAskPrice}, "pma(14, hlc/3, a)"},
		{"all_three", Params{Length: 14, BarComponent: entities.BarOpenPrice, QuoteComponent: entities.QuoteBidPrice, TradeComponent: entities.TradeVolume}, "pma(14, o, b, v)"},
	}

	for _, tc := range mnemonicCases {
		tc := tc
		t.Run(tc.name, func(t *testing.T) {
			t.Parallel()
			if got := tc.params.Mnemonic(); got != tc.expected {
				t.Fatalf("Mnemonic() = %q, want %q", got, tc.expected)
			}
		})
	}

	indicator, err := NewProjectedMovingAverageDefault()
	if err != nil {
		t.Fatalf("NewProjectedMovingAverageDefault(): %v", err)
	}
	meta := indicator.Metadata()
	if meta.Identifier != core.ProjectedMovingAverage {
		t.Fatalf("Identifier = %v, want %v", meta.Identifier, core.ProjectedMovingAverage)
	}
	if meta.Mnemonic != "pma(20)" {
		t.Fatalf("Mnemonic = %q, want %q", meta.Mnemonic, "pma(20)")
	}
	if meta.Description != "Projected moving average pma(20)" {
		t.Fatalf("Description = %q, want %q", meta.Description, "Projected moving average pma(20)")
	}
	if len(meta.Outputs) != 5 {
		t.Fatalf("len(Outputs) = %d, want 5", len(meta.Outputs))
	}

	expectedOutputs := []struct {
		kind        int
		mnemonic    string
		description string
	}{
		{int(Value), "pma(20)", "Projected moving average pma(20)"},
		{int(Slope), "pma-slope(20)", "Projected moving average slope pma-slope(20)"},
		{int(Prediction), "pma-pred(20)", "Projected moving average prediction pma-pred(20)"},
		{int(SlopePrediction), "pma-slope-pred(20)", "Projected moving average slope prediction pma-slope-pred(20)"},
		{int(Sma), "pma-sma(20)", "Projected moving average SMA pma-sma(20)"},
	}
	for index, want := range expectedOutputs {
		outMeta := meta.Outputs[index]
		if outMeta.Kind != want.kind {
			t.Fatalf("Outputs[%d].Kind = %d, want %d", index, outMeta.Kind, want.kind)
		}
		if outMeta.Shape != shape.Scalar {
			t.Fatalf("Outputs[%d].Shape = %v, want %v", index, outMeta.Shape, shape.Scalar)
		}
		if outMeta.Mnemonic != want.mnemonic {
			t.Fatalf("Outputs[%d].Mnemonic = %q, want %q", index, outMeta.Mnemonic, want.mnemonic)
		}
		if outMeta.Description != want.description {
			t.Fatalf("Outputs[%d].Description = %q, want %q", index, outMeta.Description, want.description)
		}
	}
}

func TestProjectedMovingAverageEntitiesValidationAndReset(t *testing.T) {
	t.Parallel()

	for _, badLength := range []int{0, 1, -5} {
		if _, err := NewProjectedMovingAverage(&Params{Length: badLength}); err == nil {
			t.Fatalf("expected error for Length=%d", badLength)
		}
	}

	reference, err := NewProjectedMovingAverageDefault()
	if err != nil {
		t.Fatalf("reference init: %v", err)
	}
	candidate, err := NewProjectedMovingAverageDefault()
	if err != nil {
		t.Fatalf("candidate init: %v", err)
	}
	for _, price := range testInput[:80] {
		reference.Update(price)
		candidate.Update(price)
	}

	missing := candidate.Update(math.NaN())
	if !math.IsNaN(missing.Pma) || !math.IsNaN(missing.Slope) || !math.IsNaN(missing.Prediction) || !math.IsNaN(missing.SlopePrediction) || !math.IsNaN(missing.Sma) {
		t.Fatalf("expected all-NaN output on NaN sample, got %+v", missing)
	}
	if _, err := candidate.TryUpdate(math.Inf(1)); err == nil {
		t.Fatal("expected error on +Inf")
	}
	if _, err := candidate.TryUpdate(math.Inf(-1)); err == nil {
		t.Fatal("expected error on -Inf")
	}

	for barIndex, price := range testInput[80:] {
		want := reference.Update(price)
		got := candidate.Update(price)
		if math.Abs(got.Pma-want.Pma) > 1e-14 {
			t.Fatalf("post-rejection bar %d: got %v, want %v", barIndex, got, want)
		}
	}

	candidate.Reset()
	if candidate.IsPrimed() || candidate.IsPredictionPrimed() || candidate.IsSlopePredictionPrimed() || candidate.SamplesSeen() != 0 {
		t.Fatal("Reset did not clear priming state")
	}

	replayed := make([]float64, len(testInput))
	for barIndex, price := range testInput {
		replayed[barIndex] = candidate.Update(price).Pma
	}
	assertSeriesMatch(t, replayed, expectedL20_PMA, "reset_replay")

	timestamp := time.Date(2025, time.March, 1, 0, 0, 0, 0, time.UTC)
	barIndicator, err := NewProjectedMovingAverage(&Params{Length: 5, BarComponent: entities.BarMedianPrice})
	if err != nil {
		t.Fatalf("barIndicator: %v", err)
	}
	directIndicator, err := NewProjectedMovingAverage(&Params{Length: 5})
	if err != nil {
		t.Fatalf("directIndicator: %v", err)
	}
	for barIndex := 0; barIndex < 12; barIndex++ {
		bar := &entities.Bar{
			Time:   timestamp,
			Open:   testOpen[barIndex],
			High:   testHigh[barIndex],
			Low:    testLow[barIndex],
			Close:  testInput[barIndex],
			Volume: 1000.0,
		}
		barOut := barIndicator.UpdateBar(bar)
		directOut := directIndicator.Update(bar.Median())
		if len(barOut) != 5 {
			t.Fatalf("len(UpdateBar) = %d, want 5", len(barOut))
		}
		gotPma := barOut[0].(entities.Scalar).Value
		if math.IsNaN(directOut.Pma) {
			if !math.IsNaN(gotPma) {
				t.Fatalf("bar %d: expected NaN, got %v", barIndex, gotPma)
			}
		} else if math.Abs(gotPma-directOut.Pma) > 1e-14 {
			t.Fatalf("bar %d: got %v, want %v", barIndex, gotPma, directOut.Pma)
		}
	}

	entityIndicator, err := NewProjectedMovingAverage(&Params{Length: 2})
	if err != nil {
		t.Fatalf("entityIndicator: %v", err)
	}
	if len(entityIndicator.UpdateScalar(&entities.Scalar{Time: timestamp, Value: 100.0})) != 5 {
		t.Fatal("UpdateScalar length mismatch")
	}
	if len(entityIndicator.UpdateQuote(&entities.Quote{Time: timestamp, Bid: 101.0, Ask: 103.0, BidSize: 10, AskSize: 10})) != 5 {
		t.Fatal("UpdateQuote length mismatch")
	}
	if len(entityIndicator.UpdateTrade(&entities.Trade{Time: timestamp, Price: 104.0, Volume: 5})) != 5 {
		t.Fatal("UpdateTrade length mismatch")
	}
}
