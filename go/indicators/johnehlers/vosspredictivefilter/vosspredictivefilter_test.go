//nolint:testpackage
package vosspredictivefilter

import (
	"fmt"
	"math"
	"testing"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
	"zpano/indicators/core/outputs/shape"
)

const fixtureTolerance = 1e-13

type referenceCase struct {
	period       int
	predict      int
	bandwidth    float64
	expectedVoss []float64
	expectedBpf  []float64
}

func referenceCases() []referenceCase {
	return []referenceCase{
		{20, 3, 0.25, expectedP20_PR3_B0_25_VOSS, expectedP20_PR3_B0_25_BPF},
		{20, 1, 0.25, expectedP20_PR1_B0_25_VOSS, expectedP20_PR1_B0_25_BPF},
		{20, 2, 0.25, expectedP20_PR2_B0_25_VOSS, expectedP20_PR2_B0_25_BPF},
		{10, 1, 0.25, expectedP10_PR1_B0_25_VOSS, expectedP10_PR1_B0_25_BPF},
		{10, 3, 0.25, expectedP10_PR3_B0_25_VOSS, expectedP10_PR3_B0_25_BPF},
		{14, 1, 0.25, expectedP14_PR1_B0_25_VOSS, expectedP14_PR1_B0_25_BPF},
		{14, 3, 0.25, expectedP14_PR3_B0_25_VOSS, expectedP14_PR3_B0_25_BPF},
		{30, 1, 0.25, expectedP30_PR1_B0_25_VOSS, expectedP30_PR1_B0_25_BPF},
		{30, 3, 0.25, expectedP30_PR3_B0_25_VOSS, expectedP30_PR3_B0_25_BPF},
		{48, 1, 0.25, expectedP48_PR1_B0_25_VOSS, expectedP48_PR1_B0_25_BPF},
		{48, 3, 0.25, expectedP48_PR3_B0_25_VOSS, expectedP48_PR3_B0_25_BPF},
		{3, 1, 0.25, expectedP3_PR1_B0_25_VOSS, expectedP3_PR1_B0_25_BPF},
		{20, 3, 0.1, expectedP20_PR3_B0_1_VOSS, expectedP20_PR3_B0_1_BPF},
		{20, 3, 0.5, expectedP20_PR3_B0_5_VOSS, expectedP20_PR3_B0_5_BPF},
		{20, 3, 0.7, expectedP20_PR3_B0_7_VOSS, expectedP20_PR3_B0_7_BPF},
		{20, 0, 0.25, expectedP20_PR0_B0_25_VOSS, expectedP20_PR0_B0_25_BPF},
		{20, 4, 0.25, expectedP20_PR4_B0_25_VOSS, expectedP20_PR4_B0_25_BPF},
		{20, 8, 0.25, expectedP20_PR8_B0_25_VOSS, expectedP20_PR8_B0_25_BPF},
		{126, 3, 0.25, expectedP126_PR3_B0_25_VOSS, expectedP126_PR3_B0_25_BPF},
		{252, 3, 0.25, expectedP252_PR3_B0_25_VOSS, expectedP252_PR3_B0_25_BPF},
	}
}

func assertCloseOrNaN(t *testing.T, label string, gotValue, wantValue float64) {
	t.Helper()
	if math.IsNaN(wantValue) {
		if !math.IsNaN(gotValue) {
			t.Fatalf("%s = %.17g, want NaN", label, gotValue)
		}
		return
	}
	if math.IsNaN(gotValue) {
		t.Fatalf("%s = NaN, want %.17g", label, wantValue)
	}
	allowed := math.Max(fixtureTolerance, fixtureTolerance*math.Abs(wantValue))
	if math.Abs(gotValue-wantValue) > allowed {
		t.Fatalf("%s = %.17g, want %.17g (diff %.3e > %.3e)", label, gotValue, wantValue, math.Abs(gotValue-wantValue), allowed)
	}
}

func TestVossPredictiveFilterReferenceCases(t *testing.T) {
	t.Parallel()

	cases := referenceCases()
	if len(cases) != 20 {
		t.Fatalf("len(referenceCases) = %d, want 20", len(cases))
	}
	if len(testInput) != 252 {
		t.Fatalf("len(testInput) = %d, want 252", len(testInput))
	}

	for _, testCase := range cases {
		caseName := fmt.Sprintf("P%d_PR%d_B%s", testCase.period, testCase.predict, FormatNumber(testCase.bandwidth))
		t.Run(caseName, func(t *testing.T) {
			t.Parallel()

			indicator, err := NewVossPredictiveFilter(&Params{
				Period:    testCase.period,
				Predict:   testCase.predict,
				Bandwidth: testCase.bandwidth,
			})
			if err != nil {
				t.Fatalf("NewVossPredictiveFilter failed: %v", err)
			}
			if indicator.Period() != testCase.period {
				t.Fatalf("Period() = %d, want %d", indicator.Period(), testCase.period)
			}
			if indicator.Predict() != testCase.predict {
				t.Fatalf("Predict() = %d, want %d", indicator.Predict(), testCase.predict)
			}
			if indicator.Bandwidth() != testCase.bandwidth {
				t.Fatalf("Bandwidth() = %v, want %v", indicator.Bandwidth(), testCase.bandwidth)
			}
			if indicator.Order() != 3*testCase.predict {
				t.Fatalf("Order() = %d, want %d", indicator.Order(), 3*testCase.predict)
			}
			if indicator.WarmupBars() != 5 {
				t.Fatalf("WarmupBars() = %d, want 5", indicator.WarmupBars())
			}

			for index, closePrice := range testInput {
				computed := indicator.Update(closePrice)
				wantPrimed := index >= 5
				if indicator.IsPrimed() != wantPrimed {
					t.Fatalf("bar %d: IsPrimed() = %v, want %v", index, indicator.IsPrimed(), wantPrimed)
				}
				assertCloseOrNaN(t, fmt.Sprintf("bar %d voss", index), computed.Voss, testCase.expectedVoss[index])
				assertCloseOrNaN(t, fmt.Sprintf("bar %d bandpass", index), computed.Bandpass, testCase.expectedBpf[index])
				assertCloseOrNaN(t, fmt.Sprintf("bar %d Voss()", index), indicator.Voss(), testCase.expectedVoss[index])
				assertCloseOrNaN(t, fmt.Sprintf("bar %d Bandpass()", index), indicator.Bandpass(), testCase.expectedBpf[index])
			}
		})
	}
}

func TestVossPredictiveFilterMnemonicsAndMetadata(t *testing.T) {
	t.Parallel()

	mnemonicTests := []struct {
		name     string
		params   Params
		wantVoss string
		wantBpf  string
	}{
		{
			name:     "all components zero default",
			params:   *DefaultParams(),
			wantVoss: "voss(20, 3, 0.25)",
			wantBpf:  "voss-bpf(20, 3, 0.25)",
		},
		{
			name:     "bar component median",
			params:   Params{Period: 20, Predict: 3, Bandwidth: 0.25, BarComponent: entities.BarMedianPrice},
			wantVoss: "voss(20, 3, 0.25, hl/2)",
			wantBpf:  "voss-bpf(20, 3, 0.25, hl/2)",
		},
		{
			name:     "quote component bid",
			params:   Params{Period: 20, Predict: 3, Bandwidth: 0.25, QuoteComponent: entities.QuoteBidPrice},
			wantVoss: "voss(20, 3, 0.25, b)",
			wantBpf:  "voss-bpf(20, 3, 0.25, b)",
		},
		{
			name:     "trade component volume",
			params:   Params{Period: 20, Predict: 3, Bandwidth: 0.25, TradeComponent: entities.TradeVolume},
			wantVoss: "voss(20, 3, 0.25, v)",
			wantBpf:  "voss-bpf(20, 3, 0.25, v)",
		},
		{
			name: "bar and quote components",
			params: Params{
				Period:         14,
				Predict:        1,
				Bandwidth:      0.5,
				BarComponent:   entities.BarTypicalPrice,
				QuoteComponent: entities.QuoteAskPrice,
			},
			wantVoss: "voss(14, 1, 0.5, hlc/3, a)",
			wantBpf:  "voss-bpf(14, 1, 0.5, hlc/3, a)",
		},
		{
			name: "bar and trade components",
			params: Params{
				Period:         20,
				Predict:        3,
				Bandwidth:      0.25,
				BarComponent:   entities.BarOpenPrice,
				TradeComponent: entities.TradeVolume,
			},
			wantVoss: "voss(20, 3, 0.25, o, v)",
			wantBpf:  "voss-bpf(20, 3, 0.25, o, v)",
		},
	}

	for _, testCase := range mnemonicTests {
		t.Run(testCase.name, func(t *testing.T) {
			t.Parallel()
			if got := testCase.params.Mnemonic(); got != testCase.wantVoss {
				t.Fatalf("Mnemonic() = %q, want %q", got, testCase.wantVoss)
			}
			if got := testCase.params.BandpassMnemonic(); got != testCase.wantBpf {
				t.Fatalf("BandpassMnemonic() = %q, want %q", got, testCase.wantBpf)
			}
		})
	}

	indicator, err := NewVossPredictiveFilterDefault()
	if err != nil {
		t.Fatalf("NewVossPredictiveFilterDefault failed: %v", err)
	}
	meta := indicator.Metadata()
	if meta.Identifier != core.VossPredictiveFilter {
		t.Fatalf("Identifier = %v, want %v", meta.Identifier, core.VossPredictiveFilter)
	}
	if meta.Mnemonic != "voss(20, 3, 0.25)" {
		t.Fatalf("Mnemonic = %q, want %q", meta.Mnemonic, "voss(20, 3, 0.25)")
	}
	if meta.Description != "Voss predictive filter voss(20, 3, 0.25)" {
		t.Fatalf("Description = %q, want %q", meta.Description, "Voss predictive filter voss(20, 3, 0.25)")
	}
	if len(meta.Outputs) != 2 {
		t.Fatalf("len(Outputs) = %d, want 2", len(meta.Outputs))
	}
	if meta.Outputs[0].Kind != int(Voss) || meta.Outputs[0].Shape != shape.Scalar || meta.Outputs[0].Mnemonic != "voss(20, 3, 0.25)" {
		t.Fatalf("unexpected Outputs[0]: %+v", meta.Outputs[0])
	}
	if meta.Outputs[1].Kind != int(Bandpass) || meta.Outputs[1].Shape != shape.Scalar || meta.Outputs[1].Mnemonic != "voss-bpf(20, 3, 0.25)" {
		t.Fatalf("unexpected Outputs[1]: %+v", meta.Outputs[1])
	}
}

func TestVossPredictiveFilterValidationNaNResetAndEntities(t *testing.T) {
	t.Parallel()

	invalidCases := []Params{
		{Period: 0, Predict: 3, Bandwidth: 0.25},
		{Period: 2, Predict: 3, Bandwidth: 0.25},
		{Period: -4, Predict: 3, Bandwidth: 0.25},
		{Period: 20, Predict: -1, Bandwidth: 0.25},
		{Period: 20, Predict: maxPredictBars + 1, Bandwidth: 0.25},
		{Period: 20, Predict: 3, Bandwidth: 0.0},
		{Period: 20, Predict: 3, Bandwidth: -0.25},
		{Period: 20, Predict: 3, Bandwidth: 5.0},
		{Period: 20, Predict: 3, Bandwidth: math.NaN()},
		{Period: 20, Predict: 3, Bandwidth: math.Inf(1)},
		{Period: 20, Predict: 3, Bandwidth: 1e-20},
	}

	for index, badParams := range invalidCases {
		if _, err := NewVossPredictiveFilter(&badParams); err == nil {
			t.Fatalf("case %d (%+v): expected error, got nil", index, badParams)
		}
	}

	reference, err := NewVossPredictiveFilterDefault()
	if err != nil {
		t.Fatalf("NewVossPredictiveFilterDefault failed: %v", err)
	}
	subject, err := NewVossPredictiveFilterDefault()
	if err != nil {
		t.Fatalf("NewVossPredictiveFilterDefault failed: %v", err)
	}

	for index := range 25 {
		reference.Update(testInput[index])
		subject.Update(testInput[index])
	}

	snapshot := subject.State()
	missing := subject.Update(math.NaN())
	if !math.IsNaN(missing.Voss) || !math.IsNaN(missing.Bandpass) {
		t.Fatalf("Update(NaN) = %+v, want NaNs", missing)
	}
	if subject.State() != snapshot {
		t.Fatalf("state mutated on NaN: got %+v, want %+v", subject.State(), snapshot)
	}

	for _, infSample := range []float64{math.Inf(1), math.Inf(-1)} {
		if _, err := subject.TryUpdate(infSample); err == nil {
			t.Fatalf("expected error on TryUpdate(%v)", infSample)
		}
		if subject.State() != snapshot {
			t.Fatalf("state mutated on Inf: got %+v, want %+v", subject.State(), snapshot)
		}
	}

	for index := 25; index < len(testInput); index++ {
		if got, want := subject.Update(testInput[index]), reference.Update(testInput[index]); got != want {
			t.Fatalf("bar %d: post-NaN stream diverged: got %+v, want %+v", index, got, want)
		}
	}

	extreme, err := NewVossPredictiveFilterDefault()
	if err != nil {
		t.Fatalf("NewVossPredictiveFilterDefault failed: %v", err)
	}
	for range 5 {
		extreme.Update(-1e308)
	}
	if _, err := extreme.TryUpdate(1e308); err == nil {
		t.Fatal("expected overflow error on 1e308")
	}
	if extreme.SamplesSeen() != 5 || extreme.IsPrimed() {
		t.Fatalf("overflow mutated state: SamplesSeen=%d IsPrimed=%v", extreme.SamplesSeen(), extreme.IsPrimed())
	}

	subject.Reset()
	if subject.IsPrimed() || subject.SamplesSeen() != 0 {
		t.Fatalf("Reset did not clear state: SamplesSeen=%d IsPrimed=%v", subject.SamplesSeen(), subject.IsPrimed())
	}
	for index, closePrice := range testInput {
		replayed := subject.Update(closePrice)
		assertCloseOrNaN(t, fmt.Sprintf("reset bar %d voss", index), replayed.Voss, expectedP20_PR3_B0_25_VOSS[index])
		assertCloseOrNaN(t, fmt.Sprintf("reset bar %d bandpass", index), replayed.Bandpass, expectedP20_PR3_B0_25_BPF[index])
	}

	barIndicator, err := NewVossPredictiveFilter(&Params{
		Period:       20,
		Predict:      3,
		Bandwidth:    0.25,
		BarComponent: entities.BarMedianPrice,
	})
	if err != nil {
		t.Fatalf("NewVossPredictiveFilter failed: %v", err)
	}
	directIndicator, err := NewVossPredictiveFilterDefault()
	if err != nil {
		t.Fatalf("NewVossPredictiveFilterDefault failed: %v", err)
	}

	baseTime := time.Date(2020, 1, 1, 0, 0, 0, 0, time.UTC)
	for index := range 20 {
		barSample := entities.Bar{
			Time:   baseTime.AddDate(0, 0, index),
			Open:   testOpen[index],
			High:   testHigh[index],
			Low:    testLow[index],
			Close:  testInput[index],
			Volume: 1000.0,
		}
		barOutputs := barIndicator.UpdateBar(&barSample)
		directOutputs := directIndicator.Update(barSample.Median())
		if len(barOutputs) != 2 {
			t.Fatalf("len(barOutputs) = %d, want 2", len(barOutputs))
		}
		vossScalar, okOne := barOutputs[0].(entities.Scalar)
		bpfScalar, okTwo := barOutputs[1].(entities.Scalar)
		if !okOne || !okTwo {
			t.Fatalf("expected entities.Scalar outputs, got %T and %T", barOutputs[0], barOutputs[1])
		}
		assertCloseOrNaN(t, "bar entity voss", vossScalar.Value, directOutputs.Voss)
		assertCloseOrNaN(t, "bar entity bandpass", bpfScalar.Value, directOutputs.Bandpass)
	}

	entityIndicator, err := NewVossPredictiveFilterDefault()
	if err != nil {
		t.Fatalf("NewVossPredictiveFilterDefault failed: %v", err)
	}
	if len(entityIndicator.UpdateScalar(&entities.Scalar{Time: baseTime, Value: 100.0})) != 2 {
		t.Fatal("UpdateScalar output length != 2")
	}
	if len(entityIndicator.UpdateQuote(&entities.Quote{Time: baseTime, Bid: 99.0, Ask: 101.0, BidSize: 10.0, AskSize: 10.0})) != 2 {
		t.Fatal("UpdateQuote output length != 2")
	}
	if len(entityIndicator.UpdateTrade(&entities.Trade{Time: baseTime, Price: 100.5, Volume: 5.0})) != 2 {
		t.Fatal("UpdateTrade output length != 2")
	}
}
