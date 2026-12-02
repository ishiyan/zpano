//nolint:testpackage
package movingaveragedifference

import (
	"math"
	"math/cmplx"
	"testing"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
	"zpano/indicators/core/outputs/shape"
)

const (
	fixtureTolerance = 5e-13
	exactTolerance   = 1e-14
)

func assertCloseOrNaN(t *testing.T, index int, got, want, tolerance float64) {
	t.Helper()

	if math.IsNaN(want) {
		if !math.IsNaN(got) {
			t.Fatalf("bar %d: got %.17g, want NaN", index, got)
		}
		return
	}
	if math.IsNaN(got) {
		t.Fatalf("bar %d: got NaN, want %.17g", index, want)
	}
	scale := math.Max(math.Abs(got), math.Abs(want))
	allowed := math.Max(tolerance, tolerance*scale)
	if math.Abs(got-want) > allowed {
		t.Fatalf("bar %d: got %.17g, want %.17g (diff %.3e > %.3e)", index, got, want, math.Abs(got-want), allowed)
	}
}

func assertStateEqual(t *testing.T, got, want MovingAverageDifferenceState) {
	t.Helper()

	assertCloseOrNaN(t, -1, got.ShortAverage, want.ShortAverage, 0.0)
	assertCloseOrNaN(t, -1, got.LongAverage, want.LongAverage, 0.0)
	assertCloseOrNaN(t, -1, got.Difference, want.Difference, 0.0)
	assertCloseOrNaN(t, -1, got.Mad, want.Mad, 0.0)
}

func TestReferenceFixtures(t *testing.T) {
	t.Parallel()

	cases := []struct {
		name        string
		shortLength int
		longLength  int
		expected    []float64
	}{
		{"SL8_LL23", 8, 23, expectedSL8_LL23},
		{"SL5_LL20", 5, 20, expectedSL5_LL20},
		{"SL5_LL30", 5, 30, expectedSL5_LL30},
		{"SL8_LL16", 8, 16, expectedSL8_LL16},
		{"SL1_LL2", 1, 2, expectedSL1_LL2},
		{"SL1_LL23", 1, 23, expectedSL1_LL23},
		{"SL2_LL3", 2, 3, expectedSL2_LL3},
		{"SL23_LL8", 23, 8, expectedSL23_LL8},
		{"SL5_LL10", 5, 10, expectedSL5_LL10},
		{"SL10_LL25", 10, 25, expectedSL10_LL25},
		{"SL15_LL30", 15, 30, expectedSL15_LL30},
		{"SL20_LL40", 20, 40, expectedSL20_LL40},
		{"SL30_LL60", 30, 60, expectedSL30_LL60},
		{"SL60_LL120", 60, 120, expectedSL60_LL120},
		{"SL126_LL252", 126, 252, expectedSL126_LL252},
		{"SL8_LL8", 8, 8, expectedSL8_LL8},
	}

	if len(testInput) != 252 {
		t.Fatalf("len(testInput) = %d, want 252", len(testInput))
	}

	for _, testCase := range cases {
		testCase := testCase
		t.Run(testCase.name, func(t *testing.T) {
			t.Parallel()

			indicator, err := NewMovingAverageDifference(&Params{
				ShortLength: testCase.shortLength,
				LongLength:  testCase.longLength,
			})
			if err != nil {
				t.Fatalf("NewMovingAverageDifference(%d, %d) failed: %v", testCase.shortLength, testCase.longLength, err)
			}

			warmup := testCase.shortLength
			if testCase.longLength > warmup {
				warmup = testCase.longLength
			}
			warmup--
			if indicator.WarmupBars() != warmup {
				t.Fatalf("WarmupBars() = %d, want %d", indicator.WarmupBars(), warmup)
			}

			for index, closePrice := range testInput {
				got := indicator.Update(closePrice)
				wantPrimed := index >= warmup
				if indicator.IsPrimed() != wantPrimed {
					t.Fatalf("bar %d: IsPrimed() = %v, want %v", index, indicator.IsPrimed(), wantPrimed)
				}
				if math.IsNaN(indicator.ShortAverage()) != (index < testCase.shortLength-1) {
					t.Fatalf("bar %d: ShortAverage NaN = %v, want %v", index, math.IsNaN(indicator.ShortAverage()), index < testCase.shortLength-1)
				}
				if math.IsNaN(indicator.LongAverage()) != (index < testCase.longLength-1) {
					t.Fatalf("bar %d: LongAverage NaN = %v, want %v", index, math.IsNaN(indicator.LongAverage()), index < testCase.longLength-1)
				}
				assertCloseOrNaN(t, index, got, testCase.expected[index], fixtureTolerance)
			}
		})
	}
}

func TestMetadataAndMnemonics(t *testing.T) {
	t.Parallel()

	defaultIndicator, err := NewMovingAverageDifferenceDefault()
	if err != nil {
		t.Fatalf("NewMovingAverageDifferenceDefault failed: %v", err)
	}

	meta := defaultIndicator.Metadata()
	if meta.Identifier != core.MovingAverageDifference {
		t.Fatalf("Identifier = %v, want %v", meta.Identifier, core.MovingAverageDifference)
	}
	if meta.Mnemonic != "mad(8, 23)" {
		t.Fatalf("Mnemonic = %q, want %q", meta.Mnemonic, "mad(8, 23)")
	}
	if meta.Description != "Moving Average Difference mad(8, 23)" {
		t.Fatalf("Description = %q, want %q", meta.Description, "Moving Average Difference mad(8, 23)")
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
	if meta.Outputs[0].Mnemonic != "mad(8, 23)" {
		t.Fatalf("Outputs[0].Mnemonic = %q, want %q", meta.Outputs[0].Mnemonic, "mad(8, 23)")
	}
	if meta.Outputs[0].Description != "Moving Average Difference mad(8, 23)" {
		t.Fatalf("Outputs[0].Description = %q, want %q", meta.Outputs[0].Description, "Moving Average Difference mad(8, 23)")
	}

	const (
		shortLength = 5
		longLength  = 20
	)
	subtests := []struct {
		name        string
		params      Params
		mnemonic    string
		description string
	}{
		{"all components zero", Params{ShortLength: shortLength, LongLength: longLength}, "mad(5, 20)", "Moving Average Difference mad(5, 20)"},
		{"only bar component set", Params{ShortLength: shortLength, LongLength: longLength, BarComponent: entities.BarMedianPrice}, "mad(5, 20, hl/2)", "Moving Average Difference mad(5, 20, hl/2)"},
		{"only quote component set", Params{ShortLength: shortLength, LongLength: longLength, QuoteComponent: entities.QuoteBidPrice}, "mad(5, 20, b)", "Moving Average Difference mad(5, 20, b)"},
		{"only trade component set", Params{ShortLength: shortLength, LongLength: longLength, TradeComponent: entities.TradeVolume}, "mad(5, 20, v)", "Moving Average Difference mad(5, 20, v)"},
		{"bar and quote components set", Params{ShortLength: shortLength, LongLength: longLength, BarComponent: entities.BarOpenPrice, QuoteComponent: entities.QuoteBidPrice}, "mad(5, 20, o, b)", "Moving Average Difference mad(5, 20, o, b)"},
		{"bar and trade components set", Params{ShortLength: shortLength, LongLength: longLength, BarComponent: entities.BarHighPrice, TradeComponent: entities.TradeVolume}, "mad(5, 20, h, v)", "Moving Average Difference mad(5, 20, h, v)"},
		{"quote and trade components set", Params{ShortLength: shortLength, LongLength: longLength, QuoteComponent: entities.QuoteAskPrice, TradeComponent: entities.TradeVolume}, "mad(5, 20, a, v)", "Moving Average Difference mad(5, 20, a, v)"},
	}

	for _, sub := range subtests {
		sub := sub
		t.Run(sub.name, func(t *testing.T) {
			t.Parallel()

			indicator, createErr := NewMovingAverageDifference(&sub.params)
			if createErr != nil {
				t.Fatalf("NewMovingAverageDifference failed: %v", createErr)
			}
			if indicator.LineIndicator.Mnemonic != sub.mnemonic {
				t.Fatalf("Mnemonic = %q, want %q", indicator.LineIndicator.Mnemonic, sub.mnemonic)
			}
			if indicator.LineIndicator.Description != sub.description {
				t.Fatalf("Description = %q, want %q", indicator.LineIndicator.Description, sub.description)
			}
		})
	}
}

func TestEntityUpdateRoutingParity(t *testing.T) {
	t.Parallel()

	directIndicator, err := NewMovingAverageDifferenceDefault()
	if err != nil {
		t.Fatalf("directIndicator failed: %v", err)
	}
	scalarIndicator, err := NewMovingAverageDifferenceDefault()
	if err != nil {
		t.Fatalf("scalarIndicator failed: %v", err)
	}
	barIndicator, err := NewMovingAverageDifference(&Params{ShortLength: 8, LongLength: 23, BarComponent: entities.BarMedianPrice})
	if err != nil {
		t.Fatalf("barIndicator failed: %v", err)
	}
	medianReference, err := NewMovingAverageDifferenceDefault()
	if err != nil {
		t.Fatalf("medianReference failed: %v", err)
	}
	quoteIndicator, err := NewMovingAverageDifferenceDefault()
	if err != nil {
		t.Fatalf("quoteIndicator failed: %v", err)
	}
	tradeIndicator, err := NewMovingAverageDifferenceDefault()
	if err != nil {
		t.Fatalf("tradeIndicator failed: %v", err)
	}

	baseTime := time.Date(2026, time.January, 1, 0, 0, 0, 0, time.UTC)
	for index := range testInput {
		timestamp := baseTime.Add(time.Duration(index) * time.Minute)
		openPrice := testOpen[index]
		highPrice := testHigh[index]
		lowPrice := testLow[index]
		closePrice := testInput[index]

		direct := directIndicator.Update(closePrice)
		scalarOut := scalarIndicator.UpdateScalar(&entities.Scalar{Time: timestamp, Value: closePrice})
		quoteOut := quoteIndicator.UpdateQuote(&entities.Quote{Time: timestamp, Bid: closePrice, Ask: closePrice, BidSize: 10.0, AskSize: 10.0})
		tradeOut := tradeIndicator.UpdateTrade(&entities.Trade{Time: timestamp, Price: closePrice, Volume: 10.0})

		assertCloseOrNaN(t, index, scalarOut[0].(entities.Scalar).Value, direct, exactTolerance)
		assertCloseOrNaN(t, index, quoteOut[0].(entities.Scalar).Value, direct, exactTolerance)
		assertCloseOrNaN(t, index, tradeOut[0].(entities.Scalar).Value, direct, exactTolerance)

		medianBarOut := barIndicator.UpdateBar(&entities.Bar{
			Time:   timestamp,
			Open:   openPrice,
			High:   highPrice,
			Low:    lowPrice,
			Close:  closePrice,
			Volume: 1000.0,
		})
		medianDirect := medianReference.Update(0.5 * (highPrice + lowPrice))
		assertCloseOrNaN(t, index, medianBarOut[0].(entities.Scalar).Value, medianDirect, exactTolerance)
	}
}

func TestZeroDenominatorReversedWindowsLinearTrendAndCycleResponse(t *testing.T) {
	t.Parallel()

	zeroDenom, err := NewMovingAverageDifference(&Params{ShortLength: 1, LongLength: 2})
	if err != nil {
		t.Fatalf("NewMovingAverageDifference(1, 2) failed: %v", err)
	}
	if !math.IsNaN(zeroDenom.Update(1.0)) {
		t.Fatal("expected NaN on bar 0")
	}
	if !math.IsNaN(zeroDenom.Update(-1.0)) {
		t.Fatal("expected NaN on zero denominator")
	}
	if !zeroDenom.IsPrimed() {
		t.Fatal("expected primed on zero denominator")
	}
	if zeroDenom.LongAverage() != 0.0 || zeroDenom.Difference() != -1.0 {
		t.Fatalf("unexpected state on zero denominator: %+v", zeroDenom.State())
	}
	assertCloseOrNaN(t, 2, zeroDenom.Update(3.0), 200.0, exactTolerance)

	flatZero, err := NewMovingAverageDifference(&Params{ShortLength: 2, LongLength: 3})
	if err != nil {
		t.Fatalf("NewMovingAverageDifference(2, 3) failed: %v", err)
	}
	for step := 0; step < 10; step++ {
		if !math.IsNaN(flatZero.Update(0.0)) {
			t.Fatalf("step %d: expected NaN for all-zero stream", step)
		}
	}
	if !flatZero.IsPrimed() || flatZero.Difference() != 0.0 {
		t.Fatalf("unexpected flatZero state: %+v", flatZero.State())
	}
	assertCloseOrNaN(t, 10, flatZero.Update(3.0), 50.0, exactTolerance)

	forward, _ := NewMovingAverageDifference(&Params{ShortLength: 8, LongLength: 23})
	reverse, _ := NewMovingAverageDifference(&Params{ShortLength: 23, LongLength: 8})
	for index, closePrice := range testInput {
		forwardVal := forward.Update(closePrice)
		reverseVal := reverse.Update(closePrice)
		if forward.IsPrimed() {
			assertCloseOrNaN(t, index, forward.ShortAverage(), reverse.LongAverage(), 0.0)
			assertCloseOrNaN(t, index, reverseVal, -100.0*forwardVal/(100.0+forwardVal), 1e-12)
		}
	}

	step := 0.5
	trend, _ := NewMovingAverageDifferenceDefault()
	for index := 0; index < 100; index++ {
		price := 100.0 + step*float64(index)
		madVal := trend.Update(price)
		if trend.IsPrimed() {
			shortExpected := price - step*float64(8-1)/2.0
			longExpected := price - step*float64(23-1)/2.0
			assertCloseOrNaN(t, index, trend.ShortAverage(), shortExpected, exactTolerance)
			assertCloseOrNaN(t, index, trend.LongAverage(), longExpected, exactTolerance)
			assertCloseOrNaN(t, index, trend.Difference(), step*float64(23-8)/2.0, exactTolerance)
			assertCloseOrNaN(t, index, madVal, 100.0*(shortExpected-longExpected)/longExpected, exactTolerance)
		}
	}

	for _, factor := range []float64{8.0, -1.0} {
		scaled, _ := NewMovingAverageDifferenceDefault()
		for index, closePrice := range testInput {
			assertCloseOrNaN(t, index, scaled.Update(factor*closePrice), expectedSL8_LL23[index], exactTolerance)
		}
	}

	omega := 2.0 * math.Pi / 30.0
	smaResponse := func(windowLength int) complex128 {
		var sum complex128
		for lag := 0; lag < windowLength; lag++ {
			sum += cmplx.Exp(complex(0.0, -omega*float64(lag)))
		}
		return sum / complex(float64(windowLength), 0.0)
	}
	osc, _ := NewMovingAverageDifference(&Params{ShortLength: 8, LongLength: 23})
	gain := smaResponse(8) - smaResponse(23)
	for stepIndex := 0; stepIndex < 100; stepIndex++ {
		osc.Update(100.0 + math.Sin(omega*float64(stepIndex)))
		if osc.IsPrimed() {
			expectedDiff := imag(gain * cmplx.Exp(complex(0.0, omega*float64(stepIndex))))
			assertCloseOrNaN(t, stepIndex, osc.Difference(), expectedDiff, 1e-12)
		}
	}
}

func TestNaNSkipOverflowResetAndValidation(t *testing.T) {
	t.Parallel()

	subject, err := NewMovingAverageDifference(&Params{ShortLength: 5, LongLength: 10})
	if err != nil {
		t.Fatalf("NewMovingAverageDifference(5, 10) failed: %v", err)
	}

	for index, closePrice := range testInput {
		if index == 0 || index == 3 || index == 9 || index == 50 {
			before := subject.State()
			seenBefore := subject.SamplesSeen()
			if !math.IsNaN(subject.Update(math.NaN())) {
				t.Fatalf("bar %d: expected NaN for missing sample", index)
			}
			assertStateEqual(t, subject.State(), before)
			if subject.SamplesSeen() != seenBefore {
				t.Fatalf("bar %d: SamplesSeen changed on NaN", index)
			}
		}
		assertCloseOrNaN(t, index, subject.Update(closePrice), expectedSL5_LL10[index], fixtureTolerance)
	}

	snapshot := subject.State()
	if _, infErr := subject.TryUpdate(math.Inf(1)); infErr == nil {
		t.Fatal("expected error for +Inf")
	}
	if _, negInfErr := subject.TryUpdate(math.Inf(-1)); negInfErr == nil {
		t.Fatal("expected error for -Inf")
	}
	assertStateEqual(t, subject.State(), snapshot)

	overflowProbe, _ := NewMovingAverageDifference(&Params{ShortLength: 1, LongLength: 2})
	overflowProbe.Update(1e308)
	overflowSnapshot := overflowProbe.State()
	if _, ovfErr := overflowProbe.TryUpdate(1e308); ovfErr == nil {
		t.Fatal("expected error for SMA sum overflow")
	}
	if overflowProbe.SamplesSeen() != 1 {
		t.Fatalf("SamplesSeen = %d, want 1", overflowProbe.SamplesSeen())
	}
	assertStateEqual(t, overflowProbe.State(), overflowSnapshot)

	subject.Reset()
	if subject.IsPrimed() || subject.SamplesSeen() != 0 || !math.IsNaN(subject.Value()) {
		t.Fatal("Reset did not restore initial unprimed state")
	}
	for index, closePrice := range testInput {
		assertCloseOrNaN(t, index, subject.Update(closePrice), expectedSL5_LL10[index], fixtureTolerance)
	}

	if _, nilErr := NewMovingAverageDifference(nil); nilErr == nil {
		t.Fatal("expected error for nil params")
	}
	for _, bad := range []Params{
		{ShortLength: 0, LongLength: 23},
		{ShortLength: -1, LongLength: 23},
		{ShortLength: 8, LongLength: 0},
		{ShortLength: 8, LongLength: -5},
		{ShortLength: 8, LongLength: 23, BarComponent: entities.BarComponent(9999)},
		{ShortLength: 8, LongLength: 23, QuoteComponent: entities.QuoteComponent(9999)},
		{ShortLength: 8, LongLength: 23, TradeComponent: entities.TradeComponent(9999)},
	} {
		badCopy := bad
		if _, paramErr := NewMovingAverageDifference(&badCopy); paramErr == nil {
			t.Fatalf("expected error for invalid params %+v", badCopy)
		}
	}
}
