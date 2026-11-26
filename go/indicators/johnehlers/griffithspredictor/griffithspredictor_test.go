//nolint:testpackage
package griffithspredictor

import (
	"math"
	"slices"
	"testing"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
	"zpano/indicators/core/outputs/shape"
)

const fixtureTolerance = 2e-13

type referenceCase struct {
	name           string
	params         Params
	expectedSignal []float64
	expectedPred   []float64
}

func allReferenceCases() []referenceCase {
	return []referenceCase{
		{"LB18_UB40_L18_BF1_V0", Params{LowerBound: 18, UpperBound: 40, Length: 18, BarsForward: 1, PredictorMode: Article}, expectedLB18_UB40_L18_BF1_V0_SIGNAL, expectedLB18_UB40_L18_BF1_V0_PRED},
		{"LB18_UB40_L18_BF1_V1", Params{LowerBound: 18, UpperBound: 40, Length: 18, BarsForward: 1, PredictorMode: TradeStation}, expectedLB18_UB40_L18_BF1_V1_SIGNAL, expectedLB18_UB40_L18_BF1_V1_PRED},
		{"LB18_UB40_L18_BF2_V0", Params{LowerBound: 18, UpperBound: 40, Length: 18, BarsForward: 2, PredictorMode: Article}, expectedLB18_UB40_L18_BF2_V0_SIGNAL, expectedLB18_UB40_L18_BF2_V0_PRED},
		{"LB18_UB40_L18_BF2_V1", Params{LowerBound: 18, UpperBound: 40, Length: 18, BarsForward: 2, PredictorMode: TradeStation}, expectedLB18_UB40_L18_BF2_V1_SIGNAL, expectedLB18_UB40_L18_BF2_V1_PRED},
		{"LB18_UB40_L18_BF3_V0", Params{LowerBound: 18, UpperBound: 40, Length: 18, BarsForward: 3, PredictorMode: Article}, expectedLB18_UB40_L18_BF3_V0_SIGNAL, expectedLB18_UB40_L18_BF3_V0_PRED},
		{"LB18_UB40_L18_BF3_V1", Params{LowerBound: 18, UpperBound: 40, Length: 18, BarsForward: 3, PredictorMode: TradeStation}, expectedLB18_UB40_L18_BF3_V1_SIGNAL, expectedLB18_UB40_L18_BF3_V1_PRED},
		{"LB18_UB40_L18_BF5_V0", Params{LowerBound: 18, UpperBound: 40, Length: 18, BarsForward: 5, PredictorMode: Article}, expectedLB18_UB40_L18_BF5_V0_SIGNAL, expectedLB18_UB40_L18_BF5_V0_PRED},
		{"LB18_UB40_L18_BF5_V1", Params{LowerBound: 18, UpperBound: 40, Length: 18, BarsForward: 5, PredictorMode: TradeStation}, expectedLB18_UB40_L18_BF5_V1_SIGNAL, expectedLB18_UB40_L18_BF5_V1_PRED},
		{"LB18_UB40_L40_BF1_V0", Params{LowerBound: 18, UpperBound: 40, Length: 40, BarsForward: 1, PredictorMode: Article}, expectedLB18_UB40_L40_BF1_V0_SIGNAL, expectedLB18_UB40_L40_BF1_V0_PRED},
		{"LB18_UB40_L40_BF1_V1", Params{LowerBound: 18, UpperBound: 40, Length: 40, BarsForward: 1, PredictorMode: TradeStation}, expectedLB18_UB40_L40_BF1_V1_SIGNAL, expectedLB18_UB40_L40_BF1_V1_PRED},
		{"LB18_UB40_L40_BF2_V0", Params{LowerBound: 18, UpperBound: 40, Length: 40, BarsForward: 2, PredictorMode: Article}, expectedLB18_UB40_L40_BF2_V0_SIGNAL, expectedLB18_UB40_L40_BF2_V0_PRED},
		{"LB18_UB40_L40_BF2_V1", Params{LowerBound: 18, UpperBound: 40, Length: 40, BarsForward: 2, PredictorMode: TradeStation}, expectedLB18_UB40_L40_BF2_V1_SIGNAL, expectedLB18_UB40_L40_BF2_V1_PRED},
		{"LB18_UB40_L40_BF3_V0", Params{LowerBound: 18, UpperBound: 40, Length: 40, BarsForward: 3, PredictorMode: Article}, expectedLB18_UB40_L40_BF3_V0_SIGNAL, expectedLB18_UB40_L40_BF3_V0_PRED},
		{"LB18_UB40_L40_BF3_V1", Params{LowerBound: 18, UpperBound: 40, Length: 40, BarsForward: 3, PredictorMode: TradeStation}, expectedLB18_UB40_L40_BF3_V1_SIGNAL, expectedLB18_UB40_L40_BF3_V1_PRED},
		{"LB18_UB40_L40_BF5_V0", Params{LowerBound: 18, UpperBound: 40, Length: 40, BarsForward: 5, PredictorMode: Article}, expectedLB18_UB40_L40_BF5_V0_SIGNAL, expectedLB18_UB40_L40_BF5_V0_PRED},
		{"LB18_UB40_L40_BF5_V1", Params{LowerBound: 18, UpperBound: 40, Length: 40, BarsForward: 5, PredictorMode: TradeStation}, expectedLB18_UB40_L40_BF5_V1_SIGNAL, expectedLB18_UB40_L40_BF5_V1_PRED},
		{"LB10_UB40_L54_BF1_V0", Params{LowerBound: 10, UpperBound: 40, Length: 54, BarsForward: 1, PredictorMode: Article}, expectedLB10_UB40_L54_BF1_V0_SIGNAL, expectedLB10_UB40_L54_BF1_V0_PRED},
		{"LB10_UB40_L54_BF1_V1", Params{LowerBound: 10, UpperBound: 40, Length: 54, BarsForward: 1, PredictorMode: TradeStation}, expectedLB10_UB40_L54_BF1_V1_SIGNAL, expectedLB10_UB40_L54_BF1_V1_PRED},
		{"LB10_UB40_L54_BF2_V0", Params{LowerBound: 10, UpperBound: 40, Length: 54, BarsForward: 2, PredictorMode: Article}, expectedLB10_UB40_L54_BF2_V0_SIGNAL, expectedLB10_UB40_L54_BF2_V0_PRED},
		{"LB10_UB40_L54_BF2_V1", Params{LowerBound: 10, UpperBound: 40, Length: 54, BarsForward: 2, PredictorMode: TradeStation}, expectedLB10_UB40_L54_BF2_V1_SIGNAL, expectedLB10_UB40_L54_BF2_V1_PRED},
		{"LB10_UB40_L54_BF3_V0", Params{LowerBound: 10, UpperBound: 40, Length: 54, BarsForward: 3, PredictorMode: Article}, expectedLB10_UB40_L54_BF3_V0_SIGNAL, expectedLB10_UB40_L54_BF3_V0_PRED},
		{"LB10_UB40_L54_BF3_V1", Params{LowerBound: 10, UpperBound: 40, Length: 54, BarsForward: 3, PredictorMode: TradeStation}, expectedLB10_UB40_L54_BF3_V1_SIGNAL, expectedLB10_UB40_L54_BF3_V1_PRED},
		{"LB10_UB40_L54_BF5_V0", Params{LowerBound: 10, UpperBound: 40, Length: 54, BarsForward: 5, PredictorMode: Article}, expectedLB10_UB40_L54_BF5_V0_SIGNAL, expectedLB10_UB40_L54_BF5_V0_PRED},
		{"LB10_UB40_L54_BF5_V1", Params{LowerBound: 10, UpperBound: 40, Length: 54, BarsForward: 5, PredictorMode: TradeStation}, expectedLB10_UB40_L54_BF5_V1_SIGNAL, expectedLB10_UB40_L54_BF5_V1_PRED},
		{"LB12_UB24_L24_BF1_V0", Params{LowerBound: 12, UpperBound: 24, Length: 24, BarsForward: 1, PredictorMode: Article}, expectedLB12_UB24_L24_BF1_V0_SIGNAL, expectedLB12_UB24_L24_BF1_V0_PRED},
		{"LB12_UB24_L24_BF1_V1", Params{LowerBound: 12, UpperBound: 24, Length: 24, BarsForward: 1, PredictorMode: TradeStation}, expectedLB12_UB24_L24_BF1_V1_SIGNAL, expectedLB12_UB24_L24_BF1_V1_PRED},
		{"LB12_UB24_L24_BF2_V0", Params{LowerBound: 12, UpperBound: 24, Length: 24, BarsForward: 2, PredictorMode: Article}, expectedLB12_UB24_L24_BF2_V0_SIGNAL, expectedLB12_UB24_L24_BF2_V0_PRED},
		{"LB12_UB24_L24_BF2_V1", Params{LowerBound: 12, UpperBound: 24, Length: 24, BarsForward: 2, PredictorMode: TradeStation}, expectedLB12_UB24_L24_BF2_V1_SIGNAL, expectedLB12_UB24_L24_BF2_V1_PRED},
		{"LB12_UB24_L24_BF3_V0", Params{LowerBound: 12, UpperBound: 24, Length: 24, BarsForward: 3, PredictorMode: Article}, expectedLB12_UB24_L24_BF3_V0_SIGNAL, expectedLB12_UB24_L24_BF3_V0_PRED},
		{"LB12_UB24_L24_BF3_V1", Params{LowerBound: 12, UpperBound: 24, Length: 24, BarsForward: 3, PredictorMode: TradeStation}, expectedLB12_UB24_L24_BF3_V1_SIGNAL, expectedLB12_UB24_L24_BF3_V1_PRED},
		{"LB12_UB24_L24_BF5_V0", Params{LowerBound: 12, UpperBound: 24, Length: 24, BarsForward: 5, PredictorMode: Article}, expectedLB12_UB24_L24_BF5_V0_SIGNAL, expectedLB12_UB24_L24_BF5_V0_PRED},
		{"LB12_UB24_L24_BF5_V1", Params{LowerBound: 12, UpperBound: 24, Length: 24, BarsForward: 5, PredictorMode: TradeStation}, expectedLB12_UB24_L24_BF5_V1_SIGNAL, expectedLB12_UB24_L24_BF5_V1_PRED},
	}
}

func assertCloseOrNaN(t *testing.T, actual, expected float64, label string) {
	t.Helper()
	if math.IsNaN(expected) {
		if !math.IsNaN(actual) {
			t.Fatalf("%s: got %v, want NaN", label, actual)
		}
		return
	}
	if math.IsNaN(actual) {
		t.Fatalf("%s: got NaN, want %v", label, expected)
	}
	if math.Abs(actual-expected) > fixtureTolerance {
		t.Fatalf("%s: got %.17g, want %.17g (diff %.3e)", label, actual, expected, math.Abs(actual-expected))
	}
}

func statesEqual(left, right PredictorState) bool {
	return left.AcceptedSamples == right.AcceptedSamples &&
		left.HighPass == right.HighPass &&
		left.Filtered == right.Filtered &&
		left.Peak == right.Peak &&
		left.Signal == right.Signal &&
		left.FittedValue == right.FittedValue &&
		slices.Equal(left.Coefficients, right.Coefficients)
}

func TestGriffithsPredictorReferenceVectors(t *testing.T) {
	t.Parallel()

	cases := allReferenceCases()
	if len(cases) != 32 {
		t.Fatalf("len(cases) = %d, want 32", len(cases))
	}

	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			t.Parallel()

			indicator, err := NewGriffithsPredictor(&tc.params)
			if err != nil {
				t.Fatalf("NewGriffithsPredictor failed: %v", err)
			}
			primeCount := max(4, tc.params.Length)

			for barIndex, sample := range testInput {
				computed := indicator.Update(sample)
				wantPrimed := barIndex+1 >= primeCount
				if indicator.IsPrimed() != wantPrimed {
					t.Fatalf("bar %d: IsPrimed() = %v, want %v", barIndex, indicator.IsPrimed(), wantPrimed)
				}
				assertCloseOrNaN(t, computed.Signal, tc.expectedSignal[barIndex], "signal")
				assertCloseOrNaN(t, computed.Prediction, tc.expectedPred[barIndex], "prediction")
				assertCloseOrNaN(t, indicator.Signal(), tc.expectedSignal[barIndex], "Signal()")
				assertCloseOrNaN(t, indicator.Prediction(), tc.expectedPred[barIndex], "Prediction()")
			}

			state := indicator.State()
			if state.Coefficients[0] != 0.0 || state.Coefficients[tc.params.Length] != 0.0 {
				t.Fatalf("endpoint coefficients non-zero: c[0]=%v, c[L]=%v", state.Coefficients[0], state.Coefficients[tc.params.Length])
			}
		})
	}
}

func TestGriffithsPredictorMnemonicsAndMetadata(t *testing.T) {
	t.Parallel()

	mnemonicTests := []struct {
		name     string
		params   Params
		wantMain string
		wantPred string
	}{
		{
			name:     "defaults",
			params:   *DefaultParams(),
			wantMain: "gp(18, 40, 18, 2)",
			wantPred: "gp-pred(18, 40, 18, 2)",
		},
		{
			name: "explicit default components",
			params: Params{
				LowerBound:     18,
				UpperBound:     40,
				Length:         18,
				BarsForward:    2,
				PredictorMode:  Article,
				BarComponent:   entities.DefaultBarComponent,
				QuoteComponent: entities.DefaultQuoteComponent,
				TradeComponent: entities.DefaultTradeComponent,
			},
			wantMain: "gp(18, 40, 18, 2)",
			wantPred: "gp-pred(18, 40, 18, 2)",
		},
		{
			name: "tradestation mode",
			params: Params{
				LowerBound:    18,
				UpperBound:    40,
				Length:        18,
				BarsForward:   2,
				PredictorMode: TradeStation,
			},
			wantMain: "gp(18, 40, 18, 2, tradestation)",
			wantPred: "gp-pred(18, 40, 18, 2, tradestation)",
		},
		{
			name: "bar component only",
			params: Params{
				LowerBound:   12,
				UpperBound:   24,
				Length:       24,
				BarsForward:  3,
				BarComponent: entities.BarMedianPrice,
			},
			wantMain: "gp(12, 24, 24, 3, hl/2)",
			wantPred: "gp-pred(12, 24, 24, 3, hl/2)",
		},
		{
			name: "quote component only",
			params: Params{
				LowerBound:     12,
				UpperBound:     24,
				Length:         24,
				BarsForward:    3,
				QuoteComponent: entities.QuoteBidPrice,
			},
			wantMain: "gp(12, 24, 24, 3, b)",
			wantPred: "gp-pred(12, 24, 24, 3, b)",
		},
		{
			name: "trade component only",
			params: Params{
				LowerBound:     12,
				UpperBound:     24,
				Length:         24,
				BarsForward:    3,
				TradeComponent: entities.TradeVolume,
			},
			wantMain: "gp(12, 24, 24, 3, v)",
			wantPred: "gp-pred(12, 24, 24, 3, v)",
		},
		{
			name: "two components",
			params: Params{
				LowerBound:     12,
				UpperBound:     24,
				Length:         24,
				BarsForward:    3,
				BarComponent:   entities.BarTypicalPrice,
				QuoteComponent: entities.QuoteAskPrice,
			},
			wantMain: "gp(12, 24, 24, 3, hlc/3, a)",
			wantPred: "gp-pred(12, 24, 24, 3, hlc/3, a)",
		},
		{
			name: "tradestation with all three components",
			params: Params{
				LowerBound:     12,
				UpperBound:     24,
				Length:         24,
				BarsForward:    3,
				PredictorMode:  TradeStation,
				BarComponent:   entities.BarWeightedPrice,
				QuoteComponent: entities.QuoteWeightedMidPrice,
				TradeComponent: entities.TradeVolume,
			},
			wantMain: "gp(12, 24, 24, 3, tradestation, hlcc/4, (bas+abs)/(bs+as), v)",
			wantPred: "gp-pred(12, 24, 24, 3, tradestation, hlcc/4, (bas+abs)/(bs+as), v)",
		},
	}

	for _, tc := range mnemonicTests {
		t.Run(tc.name, func(t *testing.T) {
			t.Parallel()
			if got := tc.params.Mnemonic(); got != tc.wantMain {
				t.Fatalf("Mnemonic() = %q, want %q", got, tc.wantMain)
			}
			if got := tc.params.PredictionMnemonic(); got != tc.wantPred {
				t.Fatalf("PredictionMnemonic() = %q, want %q", got, tc.wantPred)
			}
		})
	}

	indicator, err := NewGriffithsPredictorDefault()
	if err != nil {
		t.Fatalf("NewGriffithsPredictorDefault failed: %v", err)
	}
	meta := indicator.Metadata()
	if meta.Identifier != core.GriffithsPredictor {
		t.Fatalf("Identifier = %v, want %v", meta.Identifier, core.GriffithsPredictor)
	}
	if meta.Mnemonic != "gp(18, 40, 18, 2)" {
		t.Fatalf("Mnemonic = %q, want %q", meta.Mnemonic, "gp(18, 40, 18, 2)")
	}
	if len(meta.Outputs) != 2 {
		t.Fatalf("len(Outputs) = %d, want 2", len(meta.Outputs))
	}
	if meta.Outputs[0].Shape != shape.Scalar || meta.Outputs[0].Mnemonic != "gp(18, 40, 18, 2)" {
		t.Fatalf("Outputs[0] = %+v", meta.Outputs[0])
	}
	if meta.Outputs[1].Shape != shape.Scalar || meta.Outputs[1].Mnemonic != "gp-pred(18, 40, 18, 2)" {
		t.Fatalf("Outputs[1] = %+v", meta.Outputs[1])
	}
}

func TestGriffithsPredictorEntityRoutingAndInvariants(t *testing.T) {
	t.Parallel()

	baseTime := time.Date(2026, time.January, 1, 0, 0, 0, 0, time.UTC)
	barParams := *DefaultParams()
	barParams.BarComponent = entities.BarOpenPrice
	barIndicator, err := NewGriffithsPredictor(&barParams)
	if err != nil {
		t.Fatalf("NewGriffithsPredictor(bar) failed: %v", err)
	}
	directOpen, err := NewGriffithsPredictorDefault()
	if err != nil {
		t.Fatalf("NewGriffithsPredictorDefault failed: %v", err)
	}

	for barIndex := range 40 {
		stamp := baseTime.AddDate(0, 0, barIndex)
		bar := &entities.Bar{
			Time:   stamp,
			Open:   testOpen[barIndex],
			High:   testHigh[barIndex],
			Low:    testLow[barIndex],
			Close:  testInput[barIndex],
			Volume: 1000.0,
		}
		wrapped := barIndicator.UpdateBar(bar)
		direct := directOpen.Update(testOpen[barIndex])
		if len(wrapped) != 2 {
			t.Fatalf("len(wrapped) = %d, want 2", len(wrapped))
		}
		signalScalar, ok := wrapped[0].(entities.Scalar)
		if !ok {
			t.Fatalf("wrapped[0] type = %T, want entities.Scalar", wrapped[0])
		}
		predScalar, ok := wrapped[1].(entities.Scalar)
		if !ok {
			t.Fatalf("wrapped[1] type = %T, want entities.Scalar", wrapped[1])
		}
		assertCloseOrNaN(t, signalScalar.Value, direct.Signal, "bar signal")
		assertCloseOrNaN(t, predScalar.Value, direct.Prediction, "bar prediction")
	}

	oneArticle, _ := NewGriffithsPredictor(&Params{LowerBound: 18, UpperBound: 40, Length: 18, BarsForward: 1, PredictorMode: Article})
	oneTS, _ := NewGriffithsPredictor(&Params{LowerBound: 18, UpperBound: 40, Length: 18, BarsForward: 1, PredictorMode: TradeStation})
	fiveArticle, _ := NewGriffithsPredictor(&Params{LowerBound: 18, UpperBound: 40, Length: 18, BarsForward: 5, PredictorMode: Article})
	fiveTS, _ := NewGriffithsPredictor(&Params{LowerBound: 18, UpperBound: 40, Length: 18, BarsForward: 5, PredictorMode: TradeStation})

	diverged := false
	for _, sample := range testInput {
		outOneA := oneArticle.Update(sample)
		outOneT := oneTS.Update(sample)
		assertCloseOrNaN(t, outOneA.Signal, outOneT.Signal, "bf=1 signal")
		assertCloseOrNaN(t, outOneA.Prediction, outOneT.Prediction, "bf=1 pred")

		outFiveA := fiveArticle.Update(sample)
		outFiveT := fiveTS.Update(sample)
		if !statesEqual(oneArticle.State(), oneTS.State()) ||
			!statesEqual(oneArticle.State(), fiveArticle.State()) ||
			!statesEqual(fiveArticle.State(), fiveTS.State()) {
			t.Fatal("forecast horizon or shift mode mutated internal LMS state")
		}
		if fiveArticle.IsPrimed() && math.Abs(outFiveA.Prediction-outFiveT.Prediction) > 1e-8 {
			diverged = true
		}
	}
	if !diverged {
		t.Fatal("expected article and tradestation modes to diverge for barsForward=5")
	}
}

func TestGriffithsPredictorValidationNaNOverflowAndReset(t *testing.T) {
	t.Parallel()

	invalidConfigs := []Params{
		{LowerBound: 2, UpperBound: 40, Length: 18, BarsForward: 2, PredictorMode: Article},
		{LowerBound: 200, UpperBound: 200, Length: 18, BarsForward: 2, PredictorMode: Article},
		{LowerBound: 40, UpperBound: 40, Length: 18, BarsForward: 2, PredictorMode: Article},
		{LowerBound: 41, UpperBound: 40, Length: 18, BarsForward: 2, PredictorMode: Article},
		{LowerBound: 18, UpperBound: 201, Length: 18, BarsForward: 2, PredictorMode: Article},
		{LowerBound: 18, UpperBound: 40, Length: 1, BarsForward: 2, PredictorMode: Article},
		{LowerBound: 18, UpperBound: 40, Length: 201, BarsForward: 2, PredictorMode: Article},
		{LowerBound: 18, UpperBound: 40, Length: 18, BarsForward: 0, PredictorMode: Article},
		{LowerBound: 18, UpperBound: 40, Length: 18, BarsForward: 201, PredictorMode: Article},
		{LowerBound: 18, UpperBound: 40, Length: 18, BarsForward: 2, PredictorMode: Mode(99)},
	}
	for caseIndex, badParams := range invalidConfigs {
		if _, err := NewGriffithsPredictor(&badParams); err == nil {
			t.Fatalf("case %d: expected validation error for %+v", caseIndex, badParams)
		}
	}

	subject, _ := NewGriffithsPredictorDefault()
	reference, _ := NewGriffithsPredictorDefault()
	for barIndex, sample := range testInput[:60] {
		if barIndex == 0 || barIndex == 17 || barIndex == 25 {
			before := subject.State()
			nanOut := subject.Update(math.NaN())
			if !math.IsNaN(nanOut.Signal) || !math.IsNaN(nanOut.Prediction) {
				t.Fatalf("expected NaN output on NaN input, got %+v", nanOut)
			}
			if !statesEqual(subject.State(), before) {
				t.Fatal("NaN input mutated state")
			}
		}
		gotSub := subject.Update(sample)
		gotRef := reference.Update(sample)
		assertCloseOrNaN(t, gotSub.Signal, gotRef.Signal, "nan skip sig")
		assertCloseOrNaN(t, gotSub.Prediction, gotRef.Prediction, "nan skip pred")
	}

	snapshot := subject.State()
	if _, err := subject.TryUpdate(math.Inf(1)); err == nil {
		t.Fatal("expected error on +Inf")
	}
	if !statesEqual(subject.State(), snapshot) {
		t.Fatal("+Inf mutated state")
	}

	overflowInd, _ := NewGriffithsPredictorDefault()
	overflowInd.Update(0.0)
	overflowInd.Update(0.0)
	overflowInd.Update(-1e308)
	overflowBefore := overflowInd.State()
	if _, err := overflowInd.TryUpdate(1e308); err == nil {
		t.Fatal("expected overflow error")
	}
	if !statesEqual(overflowInd.State(), overflowBefore) {
		t.Fatal("overflow mutated state")
	}

	subject.Reset()
	fresh, _ := NewGriffithsPredictorDefault()
	if !statesEqual(subject.State(), fresh.State()) {
		t.Fatal("Reset did not restore initial state")
	}
	for _, sample := range testInput[:40] {
		assertCloseOrNaN(t, subject.Update(sample).Prediction, fresh.Update(sample).Prediction, "post-reset")
	}
}
