//nolint:testpackage
package correlationtrend

import (
	"math"
	"sync"
	"testing"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
	"zpano/indicators/core/outputs/shape"
)

const fixtureTolerance = 5e-13

func floatOrNaNEqual(left, right float64) bool {
	return (math.IsNaN(left) && math.IsNaN(right)) || left == right
}

func statesEqual(left, right CorrelationTrendState) bool {
	return floatOrNaNEqual(left.SumX, right.SumX) &&
		floatOrNaNEqual(left.SumY, right.SumY) &&
		floatOrNaNEqual(left.SumXX, right.SumXX) &&
		floatOrNaNEqual(left.SumXY, right.SumXY) &&
		floatOrNaNEqual(left.SumYY, right.SumYY) &&
		floatOrNaNEqual(left.Numerator, right.Numerator) &&
		floatOrNaNEqual(left.PriceVarianceTerm, right.PriceVarianceTerm) &&
		floatOrNaNEqual(left.TimeVarianceTerm, right.TimeVarianceTerm) &&
		floatOrNaNEqual(left.Correlation, right.Correlation) &&
		left.VarianceValid == right.VarianceValid
}

func assertValueClose(t *testing.T, barIndex int, gotValue, wantValue, tolerance float64) {
	t.Helper()

	if math.IsNaN(wantValue) {
		if !math.IsNaN(gotValue) {
			t.Fatalf("bar %d: got %v, want NaN", barIndex, gotValue)
		}
		return
	}
	if math.IsNaN(gotValue) {
		t.Fatalf("bar %d: got NaN, want %.15g", barIndex, wantValue)
	}

	scale := math.Max(math.Abs(gotValue), math.Abs(wantValue))
	allowed := math.Max(tolerance, tolerance*scale)
	if math.Abs(gotValue-wantValue) > allowed {
		t.Fatalf("bar %d: got %.17g, want %.17g (diff %.3e > %.3e)",
			barIndex, gotValue, wantValue, math.Abs(gotValue-wantValue), allowed)
	}
}

func assertSeriesClose(t *testing.T, gotSeries, wantSeries []float64, tolerance float64) {
	t.Helper()

	if len(gotSeries) != len(wantSeries) {
		t.Fatalf("series length = %d, want %d", len(gotSeries), len(wantSeries))
	}
	for index := range wantSeries {
		assertValueClose(t, index, gotSeries[index], wantSeries[index], tolerance)
	}
}

func TestCorrelationTrendReferenceFixtures(t *testing.T) {
	t.Parallel()

	cases := []struct {
		name     string
		length   int
		expected []float64
	}{
		{"L20", 20, expectedL20},
		{"L1", 1, expectedL1},
		{"L2", 2, expectedL2},
		{"L3", 3, expectedL3},
		{"L5", 5, expectedL5},
		{"L10", 10, expectedL10},
		{"L40", 40, expectedL40},
		{"L60", 60, expectedL60},
		{"L126", 126, expectedL126},
		{"L251", 251, expectedL251},
		{"L252", 252, expectedL252},
		{"L253", 253, expectedL253},
	}

	for _, testCase := range cases {
		t.Run(testCase.name, func(t *testing.T) {
			t.Parallel()

			indicator, err := NewCorrelationTrend(&Params{Length: testCase.length})
			if err != nil {
				t.Fatalf("NewCorrelationTrend(%d) failed: %v", testCase.length, err)
			}
			if indicator.WarmupBars() != testCase.length-1 {
				t.Fatalf("WarmupBars() = %d, want %d", indicator.WarmupBars(), testCase.length-1)
			}

			outputs := make([]float64, len(testInput))
			nanCount := 0
			for index, closePrice := range testInput {
				computed := indicator.Update(closePrice)
				outputs[index] = computed
				if math.IsNaN(computed) {
					nanCount++
				}
				wantPrimed := index >= testCase.length-1
				if indicator.IsPrimed() != wantPrimed {
					t.Fatalf("bar %d: IsPrimed() = %v, want %v", index, indicator.IsPrimed(), wantPrimed)
				}
			}

			wantNaNs := testCase.length - 1
			if wantNaNs > len(testInput) {
				wantNaNs = len(testInput)
			}
			if nanCount != wantNaNs {
				t.Fatalf("NaN count = %d, want %d", nanCount, wantNaNs)
			}
			assertSeriesClose(t, outputs, testCase.expected, fixtureTolerance)
		})
	}

	boundary, err := NewCorrelationTrend(&Params{Length: 253})
	if err != nil {
		t.Fatalf("NewCorrelationTrend(253) failed: %v", err)
	}
	for _, closePrice := range testInput {
		if !math.IsNaN(boundary.Update(closePrice)) {
			t.Fatal("expected NaN during 252-bar record for length 253")
		}
	}
	if boundary.IsPrimed() {
		t.Fatal("expected IsPrimed() == false after 252 bars for length 253")
	}
	if math.IsNaN(boundary.Update(testInput[len(testInput)-1])) || !boundary.IsPrimed() {
		t.Fatal("expected finite primed value on bar 253")
	}
}

func TestCorrelationTrendMetadataAndDescriptor(t *testing.T) {
	t.Parallel()

	indicator, err := NewCorrelationTrendDefault()
	if err != nil {
		t.Fatalf("NewCorrelationTrendDefault failed: %v", err)
	}

	meta := indicator.Metadata()
	if meta.Identifier != core.CorrelationTrend {
		t.Fatalf("Identifier = %v, want %v", meta.Identifier, core.CorrelationTrend)
	}
	if meta.Mnemonic != "cort(20)" {
		t.Fatalf("Mnemonic = %q, want %q", meta.Mnemonic, "cort(20)")
	}
	if meta.Description != "Correlation trend cort(20)" {
		t.Fatalf("Description = %q, want %q", meta.Description, "Correlation trend cort(20)")
	}
	if len(meta.Outputs) != 1 {
		t.Fatalf("len(Outputs) = %d, want 1", len(meta.Outputs))
	}
	if meta.Outputs[0].Kind != int(Value) {
		t.Fatalf("Outputs[0].Kind = %d, want %d", meta.Outputs[0].Kind, int(Value))
	}
	if meta.Outputs[0].Shape != shape.Scalar {
		t.Fatalf("Outputs[0].Shape = %v, want %v", meta.Outputs[0].Shape, shape.Scalar)
	}
	if meta.Outputs[0].Mnemonic != "cort(20)" {
		t.Fatalf("Outputs[0].Mnemonic = %q, want %q", meta.Outputs[0].Mnemonic, "cort(20)")
	}
	if meta.Outputs[0].Description != "Correlation trend cort(20)" {
		t.Fatalf("Outputs[0].Description = %q, want %q", meta.Outputs[0].Description, "Correlation trend cort(20)")
	}

	descriptor, ok := core.DescriptorOf(core.CorrelationTrend)
	if !ok {
		t.Fatal("missing descriptor for CorrelationTrend")
	}
	if descriptor.Family != "John Ehlers" ||
		descriptor.Adaptivity != core.Static ||
		descriptor.InputRequirement != core.ScalarInput ||
		descriptor.VolumeUsage != core.NoVolume ||
		len(descriptor.Outputs) != 1 ||
		descriptor.Outputs[0].Role != core.Correlation ||
		descriptor.Outputs[0].Pane != core.Own {
		t.Fatalf("unexpected descriptor: %+v", descriptor)
	}
}

func TestCorrelationTrendMnemonics(t *testing.T) {
	t.Parallel()

	cases := []struct {
		name   string
		params Params
		want   string
	}{
		{"all components zero", Params{Length: 20}, "cort(20)"},
		{
			"explicit defaults omitted",
			Params{
				Length:         20,
				BarComponent:   entities.BarClosePrice,
				QuoteComponent: entities.QuoteMidPrice,
				TradeComponent: entities.TradePrice,
			},
			"cort(20)",
		},
		{"only bar component set", Params{Length: 14, BarComponent: entities.BarMedianPrice}, "cort(14, hl/2)"},
		{"only quote component set", Params{Length: 14, QuoteComponent: entities.QuoteBidPrice}, "cort(14, b)"},
		{"only trade component set", Params{Length: 14, TradeComponent: entities.TradeVolume}, "cort(14, v)"},
		{
			"bar and quote components set",
			Params{Length: 14, BarComponent: entities.BarOpenPrice, QuoteComponent: entities.QuoteBidPrice},
			"cort(14, o, b)",
		},
		{
			"bar and trade components set",
			Params{Length: 14, BarComponent: entities.BarHighPrice, TradeComponent: entities.TradeVolume},
			"cort(14, h, v)",
		},
		{
			"quote and trade components set",
			Params{Length: 14, QuoteComponent: entities.QuoteAskPrice, TradeComponent: entities.TradeVolume},
			"cort(14, a, v)",
		},
		{
			"all three non-default components",
			Params{
				Length:         14,
				BarComponent:   entities.BarTypicalPrice,
				QuoteComponent: entities.QuoteWeightedPrice,
				TradeComponent: entities.TradeVolume,
			},
			"cort(14, hlc/3, (bbs+aas)/(bs+as), v)",
		},
	}

	for _, testCase := range cases {
		t.Run(testCase.name, func(t *testing.T) {
			t.Parallel()

			indicator, err := NewCorrelationTrend(&testCase.params)
			if err != nil {
				t.Fatalf("NewCorrelationTrend failed: %v", err)
			}
			if indicator.LineIndicator.Mnemonic != testCase.want {
				t.Fatalf("Mnemonic = %q, want %q", indicator.LineIndicator.Mnemonic, testCase.want)
			}
			wantDesc := "Correlation trend " + testCase.want
			if indicator.LineIndicator.Description != wantDesc {
				t.Fatalf("Description = %q, want %q", indicator.LineIndicator.Description, wantDesc)
			}
		})
	}
}

func TestCorrelationTrendEntityUpdates(t *testing.T) {
	t.Parallel()

	viaBar, err := NewCorrelationTrend(&Params{Length: 10, BarComponent: entities.BarMedianPrice})
	if err != nil {
		t.Fatalf("NewCorrelationTrend bar failed: %v", err)
	}
	viaScalar, _ := NewCorrelationTrend(&Params{Length: 10})
	viaQuote, _ := NewCorrelationTrend(&Params{Length: 10})
	viaTrade, _ := NewCorrelationTrend(&Params{Length: 10})

	baseTime := time.Date(2026, 5, 1, 0, 0, 0, 0, time.UTC)
	for index := range testInput {
		stamp := baseTime.Add(time.Duration(index) * time.Minute)
		medianPrice := 0.5 * (testHigh[index] + testLow[index])

		barOut := viaBar.UpdateBar(&entities.Bar{
			Time:   stamp,
			Open:   testOpen[index],
			High:   testHigh[index],
			Low:    testLow[index],
			Close:  testInput[index],
			Volume: 1000.0,
		})[0].(entities.Scalar)

		scalarOut := viaScalar.UpdateScalar(&entities.Scalar{
			Time:  stamp,
			Value: medianPrice,
		})[0].(entities.Scalar)

		quoteOut := viaQuote.UpdateQuote(&entities.Quote{
			Time:    stamp,
			Bid:     medianPrice - 0.25,
			Ask:     medianPrice + 0.25,
			BidSize: 10.0,
			AskSize: 10.0,
		})[0].(entities.Scalar)

		tradeOut := viaTrade.UpdateTrade(&entities.Trade{
			Time:   stamp,
			Price:  medianPrice,
			Volume: 50.0,
		})[0].(entities.Scalar)

		assertValueClose(t, index, barOut.Value, scalarOut.Value, 0.0)
		assertValueClose(t, index, quoteOut.Value, scalarOut.Value, 0.0)
		assertValueClose(t, index, tradeOut.Value, scalarOut.Value, 0.0)
	}
}

func TestCorrelationTrendInvariantsValidationAndConcurrency(t *testing.T) {
	t.Parallel()

	if _, err := NewCorrelationTrend(nil); err == nil {
		t.Fatal("expected error for nil params")
	}
	for _, badLength := range []int{0, -1, -20} {
		if _, err := NewCorrelationTrend(&Params{Length: badLength}); err == nil {
			t.Fatalf("expected error for Length=%d", badLength)
		}
	}
	if _, err := NewCorrelationTrend(&Params{Length: 10, BarComponent: entities.BarComponent(9999)}); err == nil {
		t.Fatal("expected error for invalid BarComponent")
	}
	if _, err := NewCorrelationTrend(&Params{Length: 10, QuoteComponent: entities.QuoteComponent(9999)}); err == nil {
		t.Fatal("expected error for invalid QuoteComponent")
	}
	if _, err := NewCorrelationTrend(&Params{Length: 10, TradeComponent: entities.TradeComponent(9999)}); err == nil {
		t.Fatal("expected error for invalid TradeComponent")
	}

	pearsonProbe, _ := NewCorrelationTrend(&Params{Length: 3})
	pearsonProbe.Update(1.0)
	pearsonProbe.Update(2.0)
	assertValueClose(t, 2, pearsonProbe.Update(10.0), 27.0/math.Sqrt(876.0), 1e-14)

	tieHold, _ := NewCorrelationTrend(&Params{Length: 2})
	if !math.IsNaN(tieHold.Update(1.0)) {
		t.Fatal("expected NaN on bar 0")
	}
	assertValueClose(t, 1, tieHold.Update(2.0), 1.0, 1e-14)
	assertValueClose(t, 2, tieHold.Update(2.0), 1.0, 1e-14)
	if tieHold.State().VarianceValid {
		t.Fatal("expected VarianceValid == false on tied window")
	}

	indicator, _ := NewCorrelationTrend(&Params{Length: 10})
	for index, closePrice := range testInput {
		if index == 0 || index == 4 || index == 9 || index == 50 {
			beforeState := indicator.State()
			beforeSeen := indicator.SamplesSeen()
			if !math.IsNaN(indicator.Update(math.NaN())) {
				t.Fatal("expected NaN for missing sample")
			}
			if !statesEqual(indicator.State(), beforeState) || indicator.SamplesSeen() != beforeSeen {
				t.Fatal("NaN sample mutated state")
			}
		}
		assertValueClose(t, index, indicator.Update(closePrice), expectedL10[index], fixtureTolerance)
	}

	snapshot := indicator.State()
	seenBefore := indicator.SamplesSeen()
	for _, badSample := range []float64{math.Inf(1), math.Inf(-1)} {
		if _, err := indicator.TryUpdate(badSample); err == nil {
			t.Fatalf("expected TryUpdate error for %v", badSample)
		}
		if !statesEqual(indicator.State(), snapshot) || indicator.SamplesSeen() != seenBefore {
			t.Fatal("rejected sample mutated state")
		}
	}

	overflowProbe, _ := NewCorrelationTrend(&Params{Length: 3})
	overflowProbe.Update(3e153)
	overflowProbe.Update(-3e153)
	if _, err := overflowProbe.TryUpdate(3e153); err == nil {
		t.Fatal("expected overflow error on variance product")
	}
	if overflowProbe.SamplesSeen() != 2 || overflowProbe.IsPrimed() {
		t.Fatal("overflowing sample mutated state")
	}

	indicator.Reset()
	if indicator.IsPrimed() || indicator.SamplesSeen() != 0 || !math.IsNaN(indicator.Value()) {
		t.Fatal("Reset did not clear state")
	}
	replayed := make([]float64, len(testInput))
	for index, closePrice := range testInput {
		replayed[index] = indicator.Update(closePrice)
	}
	assertSeriesClose(t, replayed, expectedL10, fixtureTolerance)

	var waitGroup sync.WaitGroup
	shared, _ := NewCorrelationTrendDefault()
	for worker := 0; worker < 4; worker++ {
		waitGroup.Add(1)
		go func() {
			defer waitGroup.Done()
			for _, closePrice := range testInput[:60] {
				_ = shared.Update(closePrice)
				_ = shared.IsPrimed()
				_ = shared.Value()
				_ = shared.State()
			}
		}()
	}
	waitGroup.Wait()
}
