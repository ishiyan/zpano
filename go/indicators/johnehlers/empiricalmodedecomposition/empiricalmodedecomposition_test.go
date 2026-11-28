//nolint:testpackage
package empiricalmodedecomposition

import (
	"math"
	"sync"
	"testing"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
	"zpano/indicators/core/outputs/shape"
)

const fixtureTolerance = 1e-12

type referenceCase struct {
	name                   string
	params                 Params
	expectedTrend          []float64
	expectedAveragePeak    []float64
	expectedFractionPeak   []float64
	expectedAverageValley  []float64
	expectedFractionValley []float64
}

func assertSeriesElement(t *testing.T, actual, expected float64, caseName, fieldName string, index int) {
	t.Helper()
	if math.IsNaN(expected) {
		if !math.IsNaN(actual) {
			t.Fatalf("%s %s[%d]: expected NaN, got %.17g", caseName, fieldName, index, actual)
		}
		return
	}
	if math.IsNaN(actual) || math.Abs(actual-expected) > fixtureTolerance {
		t.Fatalf("%s %s[%d]: expected %.17g, got %.17g (diff %.3e)", caseName, fieldName, index, expected, actual, math.Abs(actual-expected))
	}
}

func assertOutputEqual(t *testing.T, actual, expected DecompositionOutput) {
	t.Helper()
	fields := []struct {
		name string
		got  float64
		want float64
	}{
		{"Trend", actual.Trend, expected.Trend},
		{"AveragePeak", actual.AveragePeak, expected.AveragePeak},
		{"FractionAveragePeak", actual.FractionAveragePeak, expected.FractionAveragePeak},
		{"AverageValley", actual.AverageValley, expected.AverageValley},
		{"FractionAverageValley", actual.FractionAverageValley, expected.FractionAverageValley},
	}
	for _, field := range fields {
		if math.IsNaN(field.want) {
			if !math.IsNaN(field.got) {
				t.Fatalf("%s: expected NaN, got %v", field.name, field.got)
			}
		} else if field.got != field.want {
			t.Fatalf("%s: expected %v, got %v", field.name, field.want, field.got)
		}
	}
}

func TestReferenceFixtures(t *testing.T) {
	t.Parallel()

	cases := []referenceCase{
		{
			"P20_D0_5_F0_1",
			Params{Period: 20, Delta: 0.5, Fraction: 0.1},
			expectedP20_D0_5_F0_1_TREND,
			expectedP20_D0_5_F0_1_AVGPEAK,
			expectedP20_D0_5_F0_1_FRACTALABGPEAK,
			expectedP20_D0_5_F0_1_AVGVALLEY,
			expectedP20_D0_5_F0_1_FRACTALAVHVALLEY,
		},
		{
			"P20_D0_5_F0_25",
			Params{Period: 20, Delta: 0.5, Fraction: 0.25},
			expectedP20_D0_5_F0_25_TREND,
			expectedP20_D0_5_F0_25_AVGPEAK,
			expectedP20_D0_5_F0_25_FRACTALABGPEAK,
			expectedP20_D0_5_F0_25_AVGVALLEY,
			expectedP20_D0_5_F0_25_FRACTALAVHVALLEY,
		},
		{
			"P20_D0_1_F0_1",
			Params{Period: 20, Delta: 0.1, Fraction: 0.1},
			expectedP20_D0_1_F0_1_TREND,
			expectedP20_D0_1_F0_1_AVGPEAK,
			expectedP20_D0_1_F0_1_FRACTALABGPEAK,
			expectedP20_D0_1_F0_1_AVGVALLEY,
			expectedP20_D0_1_F0_1_FRACTALAVHVALLEY,
		},
		{
			"P20_D0_25_F0_1",
			Params{Period: 20, Delta: 0.25, Fraction: 0.1},
			expectedP20_D0_25_F0_1_TREND,
			expectedP20_D0_25_F0_1_AVGPEAK,
			expectedP20_D0_25_F0_1_FRACTALABGPEAK,
			expectedP20_D0_25_F0_1_AVGVALLEY,
			expectedP20_D0_25_F0_1_FRACTALAVHVALLEY,
		},
		{
			"P20_D1_F0_1",
			Params{Period: 20, Delta: 1.0, Fraction: 0.1},
			expectedP20_D1_F0_1_TREND,
			expectedP20_D1_F0_1_AVGPEAK,
			expectedP20_D1_F0_1_FRACTALABGPEAK,
			expectedP20_D1_F0_1_AVGVALLEY,
			expectedP20_D1_F0_1_FRACTALAVHVALLEY,
		},
		{
			"P3_D0_25_F0_1",
			Params{Period: 3, Delta: 0.25, Fraction: 0.1},
			expectedP3_D0_25_F0_1_TREND,
			expectedP3_D0_25_F0_1_AVGPEAK,
			expectedP3_D0_25_F0_1_FRACTALABGPEAK,
			expectedP3_D0_25_F0_1_AVGVALLEY,
			expectedP3_D0_25_F0_1_FRACTALAVHVALLEY,
		},
		{
			"P10_D0_5_F0_1",
			Params{Period: 10, Delta: 0.5, Fraction: 0.1},
			expectedP10_D0_5_F0_1_TREND,
			expectedP10_D0_5_F0_1_AVGPEAK,
			expectedP10_D0_5_F0_1_FRACTALABGPEAK,
			expectedP10_D0_5_F0_1_AVGVALLEY,
			expectedP10_D0_5_F0_1_FRACTALAVHVALLEY,
		},
		{
			"P21_D0_5_F0_1",
			Params{Period: 21, Delta: 0.5, Fraction: 0.1},
			expectedP21_D0_5_F0_1_TREND,
			expectedP21_D0_5_F0_1_AVGPEAK,
			expectedP21_D0_5_F0_1_FRACTALABGPEAK,
			expectedP21_D0_5_F0_1_AVGVALLEY,
			expectedP21_D0_5_F0_1_FRACTALAVHVALLEY,
		},
		{
			"P25_D0_5_F0_1",
			Params{Period: 25, Delta: 0.5, Fraction: 0.1},
			expectedP25_D0_5_F0_1_TREND,
			expectedP25_D0_5_F0_1_AVGPEAK,
			expectedP25_D0_5_F0_1_FRACTALABGPEAK,
			expectedP25_D0_5_F0_1_AVGVALLEY,
			expectedP25_D0_5_F0_1_FRACTALAVHVALLEY,
		},
		{
			"P40_D0_5_F0_1",
			Params{Period: 40, Delta: 0.5, Fraction: 0.1},
			expectedP40_D0_5_F0_1_TREND,
			expectedP40_D0_5_F0_1_AVGPEAK,
			expectedP40_D0_5_F0_1_FRACTALABGPEAK,
			expectedP40_D0_5_F0_1_AVGVALLEY,
			expectedP40_D0_5_F0_1_FRACTALAVHVALLEY,
		},
		{
			"P126_D0_5_F0_1",
			Params{Period: 126, Delta: 0.5, Fraction: 0.1},
			expectedP126_D0_5_F0_1_TREND,
			expectedP126_D0_5_F0_1_AVGPEAK,
			expectedP126_D0_5_F0_1_FRACTALABGPEAK,
			expectedP126_D0_5_F0_1_AVGVALLEY,
			expectedP126_D0_5_F0_1_FRACTALAVHVALLEY,
		},
		{
			"P127_D0_5_F0_1",
			Params{Period: 127, Delta: 0.5, Fraction: 0.1},
			expectedP127_D0_5_F0_1_TREND,
			expectedP127_D0_5_F0_1_AVGPEAK,
			expectedP127_D0_5_F0_1_FRACTALABGPEAK,
			expectedP127_D0_5_F0_1_AVGVALLEY,
			expectedP127_D0_5_F0_1_FRACTALAVHVALLEY,
		},
		{
			"P20_D0_5_F0",
			Params{Period: 20, Delta: 0.5, Fraction: 0.0},
			expectedP20_D0_5_F0_TREND,
			expectedP20_D0_5_F0_AVGPEAK,
			expectedP20_D0_5_F0_FRACTALABGPEAK,
			expectedP20_D0_5_F0_AVGVALLEY,
			expectedP20_D0_5_F0_FRACTALAVHVALLEY,
		},
		{
			"P20_D0_5_F1",
			Params{Period: 20, Delta: 0.5, Fraction: 1.0},
			expectedP20_D0_5_F1_TREND,
			expectedP20_D0_5_F1_AVGPEAK,
			expectedP20_D0_5_F1_FRACTALABGPEAK,
			expectedP20_D0_5_F1_AVGVALLEY,
			expectedP20_D0_5_F1_FRACTALAVHVALLEY,
		},
		{
			"P20_D0_01_F0_1",
			Params{Period: 20, Delta: 0.01, Fraction: 0.1},
			expectedP20_D0_01_F0_1_TREND,
			expectedP20_D0_01_F0_1_AVGPEAK,
			expectedP20_D0_01_F0_1_FRACTALABGPEAK,
			expectedP20_D0_01_F0_1_AVGVALLEY,
			expectedP20_D0_01_F0_1_FRACTALAVHVALLEY,
		},
		{
			"P4_D0_49_F0_1",
			Params{Period: 4, Delta: 0.49, Fraction: 0.1},
			expectedP4_D0_49_F0_1_TREND,
			expectedP4_D0_49_F0_1_AVGPEAK,
			expectedP4_D0_49_F0_1_FRACTALABGPEAK,
			expectedP4_D0_49_F0_1_AVGVALLEY,
			expectedP4_D0_49_F0_1_FRACTALAVHVALLEY,
		},
	}

	for _, tc := range cases {
		tc := tc
		t.Run(tc.name, func(t *testing.T) {
			t.Parallel()
			params := tc.params
			indicator, err := NewEmpiricalModeDecomposition(&params)
			if err != nil {
				t.Fatalf("NewEmpiricalModeDecomposition failed: %v", err)
			}
			expectedWarmup := max(2*tc.params.Period, peakAverageLength) - 1
			if indicator.WarmupBars() != expectedWarmup {
				t.Fatalf("WarmupBars() = %d, want %d", indicator.WarmupBars(), expectedWarmup)
			}
			for index, closePrice := range testInput {
				computed := indicator.Update(closePrice)
				assertSeriesElement(t, computed.Trend, tc.expectedTrend[index], tc.name, "Trend", index)
				assertSeriesElement(t, computed.AveragePeak, tc.expectedAveragePeak[index], tc.name, "AveragePeak", index)
				assertSeriesElement(t, computed.FractionAveragePeak, tc.expectedFractionPeak[index], tc.name, "FractionAveragePeak", index)
				assertSeriesElement(t, computed.AverageValley, tc.expectedAverageValley[index], tc.name, "AverageValley", index)
				assertSeriesElement(t, computed.FractionAverageValley, tc.expectedFractionValley[index], tc.name, "FractionAverageValley", index)
				if indicator.IsPrimed() != (index >= expectedWarmup) {
					t.Fatalf("%s IsPrimed()[%d] = %v, want %v", tc.name, index, indicator.IsPrimed(), index >= expectedWarmup)
				}
			}
		})
	}
}

func TestParameterValidation(t *testing.T) {
	t.Parallel()

	invalidCases := []Params{
		{},
		{Period: 2, Delta: 0.1, Fraction: 0.1},
		{Period: -4, Delta: 0.1, Fraction: 0.1},
		{Period: 20, Delta: 0.0, Fraction: 0.1},
		{Period: 20, Delta: -0.1, Fraction: 0.1},
		{Period: 20, Delta: 2.5, Fraction: 0.1},
		{Period: 20, Delta: 3.0, Fraction: 0.1},
		{Period: 20, Delta: 1e-30, Fraction: 0.1},
		{Period: 20, Delta: math.NaN(), Fraction: 0.1},
		{Period: 20, Delta: math.Inf(1), Fraction: 0.1},
		{Period: 20, Delta: 0.5, Fraction: -0.01},
		{Period: 20, Delta: 0.5, Fraction: 1.01},
		{Period: 20, Delta: 0.5, Fraction: math.NaN()},
		{Period: 20, Delta: 0.5, Fraction: math.Inf(-1)},
		{Period: 20, Delta: 0.5, Fraction: 0.1, BarComponent: entities.BarComponent(99)},
		{Period: 20, Delta: 0.5, Fraction: 0.1, QuoteComponent: entities.QuoteComponent(99)},
		{Period: 20, Delta: 0.5, Fraction: 0.1, TradeComponent: entities.TradeComponent(99)},
	}

	for index, params := range invalidCases {
		copied := params
		if _, err := NewEmpiricalModeDecomposition(&copied); err == nil {
			t.Fatalf("case %d (%+v): expected error, got nil", index, params)
		}
	}
}

func TestNaNSkippingResetAndGuards(t *testing.T) {
	t.Parallel()

	baseline, err := NewEmpiricalModeDecompositionDefault()
	if err != nil {
		t.Fatal(err)
	}
	tested, err := NewEmpiricalModeDecomposition(nil)
	if err != nil {
		t.Fatal(err)
	}

	for index, closePrice := range testInput[:60] {
		want := baseline.Update(closePrice)
		got := tested.Update(closePrice)
		assertOutputEqual(t, got, want)

		if index == 0 || index == 1 || index == 15 || index == 49 {
			previousOutput := tested.LastOutput()
			previousState := tested.State()
			skipped := tested.Update(math.NaN())
			assertOutputEqual(t, skipped, unavailableOutput())
			assertOutputEqual(t, tested.LastOutput(), previousOutput)
			if tested.State() != previousState {
				t.Fatalf("NaN mutated state at %d", index)
			}
			if _, err := tested.TryUpdate(math.Inf(1)); err == nil {
				t.Fatal("expected error on +Inf")
			}
			assertOutputEqual(t, tested.LastOutput(), previousOutput)
			if tested.State() != previousState {
				t.Fatalf("+Inf mutated state at %d", index)
			}
		}
	}

	tested.Reset()
	if tested.IsPrimed() || tested.SamplesSeen() != 0 {
		t.Fatal("expected unprimed state after Reset")
	}
	for _, closePrice := range testInput[:60] {
		tested.Update(closePrice)
	}
	assertOutputEqual(t, tested.LastOutput(), baseline.LastOutput())
}

func TestMnemonicMetadataAndConcurrency(t *testing.T) {
	t.Parallel()

	mnemonicCases := []struct {
		params   Params
		expected string
	}{
		{*DefaultParams(), "emd(20, 0.5, 0.1)"},
		{Params{Period: 20, Delta: 0.5, Fraction: 0.1, BarComponent: entities.BarMedianPrice}, "emd(20, 0.5, 0.1, hl/2)"},
		{Params{Period: 20, Delta: 0.5, Fraction: 0.1, QuoteComponent: entities.QuoteBidPrice}, "emd(20, 0.5, 0.1, b)"},
		{Params{Period: 20, Delta: 0.5, Fraction: 0.1, TradeComponent: entities.TradeVolume}, "emd(20, 0.5, 0.1, v)"},
		{Params{Period: 20, Delta: 0.5, Fraction: 0.1, BarComponent: entities.BarOpenPrice, QuoteComponent: entities.QuoteAskPrice}, "emd(20, 0.5, 0.1, o, a)"},
		{Params{Period: 20, Delta: 0.5, Fraction: 0.1, BarComponent: entities.BarHighPrice, QuoteComponent: entities.QuoteWeightedPrice, TradeComponent: entities.TradeVolume}, "emd(20, 0.5, 0.1, h, (bbs+aas)/(bs+as), v)"},
	}

	for _, tc := range mnemonicCases {
		if actual := tc.params.Mnemonic(); actual != tc.expected {
			t.Fatalf("Mnemonic() = %q, want %q", actual, tc.expected)
		}
	}

	indicator, err := NewEmpiricalModeDecompositionDefault()
	if err != nil {
		t.Fatal(err)
	}
	meta := indicator.Metadata()
	if meta.Identifier != core.EmpiricalModeDecomposition {
		t.Fatalf("Identifier = %v, want %v", meta.Identifier, core.EmpiricalModeDecomposition)
	}
	if len(meta.Outputs) != 5 {
		t.Fatalf("len(Outputs) = %d, want 5", len(meta.Outputs))
	}
	expectedMnemonics := []string{
		"emd(20, 0.5, 0.1)",
		"emd-avgpeak(20, 0.5, 0.1)",
		"emd-fpeak(20, 0.5, 0.1)",
		"emd-avgvalley(20, 0.5, 0.1)",
		"emd-fvalley(20, 0.5, 0.1)",
	}
	for index, wantMnemonic := range expectedMnemonics {
		if meta.Outputs[index].Shape != shape.Scalar {
			t.Fatalf("Outputs[%d].Shape = %v, want Scalar", index, meta.Outputs[index].Shape)
		}
		if meta.Outputs[index].Mnemonic != wantMnemonic {
			t.Fatalf("Outputs[%d].Mnemonic = %q, want %q", index, meta.Outputs[index].Mnemonic, wantMnemonic)
		}
	}

	now := time.Unix(1700000000, 0).UTC()
	if out := indicator.UpdateBar(&entities.Bar{Time: now, Open: 100, High: 105, Low: 95, Close: 102, Volume: 10}); len(out) != 5 {
		t.Fatalf("UpdateBar len = %d, want 5", len(out))
	}
	if out := indicator.UpdateQuote(&entities.Quote{Time: now, Bid: 100, Ask: 102, BidSize: 1, AskSize: 1}); len(out) != 5 {
		t.Fatalf("UpdateQuote len = %d, want 5", len(out))
	}
	if out := indicator.UpdateTrade(&entities.Trade{Time: now, Price: 101, Volume: 5}); len(out) != 5 {
		t.Fatalf("UpdateTrade len = %d, want 5", len(out))
	}
	if out := indicator.UpdateScalar(&entities.Scalar{Time: now, Value: 101}); len(out) != 5 {
		t.Fatalf("UpdateScalar len = %d, want 5", len(out))
	}

	var waitGroup sync.WaitGroup
	waitGroup.Add(2)
	go func() {
		defer waitGroup.Done()
		for _, closePrice := range testInput {
			indicator.Update(closePrice)
		}
	}()
	go func() {
		defer waitGroup.Done()
		for range testInput {
			_ = indicator.IsPrimed()
			_ = indicator.Trend()
			_ = indicator.AveragePeak()
			_ = indicator.FractionAveragePeak()
			_ = indicator.AverageValley()
			_ = indicator.FractionAverageValley()
			_ = indicator.LastOutput()
		}
	}()
	waitGroup.Wait()

	medianParams := Params{Period: 20, Delta: 0.5, Fraction: 0.1, BarComponent: entities.BarMedianPrice}
	barIndicator, err := NewEmpiricalModeDecomposition(&medianParams)
	if err != nil {
		t.Fatal(err)
	}
	scalarIndicator, err := NewEmpiricalModeDecompositionDefault()
	if err != nil {
		t.Fatal(err)
	}
	for index := range testInput {
		barOut := barIndicator.UpdateBar(&entities.Bar{
			Time:   now,
			Open:   testOpen[index],
			High:   testHigh[index],
			Low:    testLow[index],
			Close:  testInput[index],
			Volume: 1000.0,
		})
		medianOut := scalarIndicator.Update(0.5 * (testHigh[index] + testLow[index]))
		barScalar := barOut[0].(entities.Scalar)
		assertSeriesElement(t, barScalar.Value, medianOut.Trend, "median_bar", "Trend", index)
	}
}
