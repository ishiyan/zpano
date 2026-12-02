//nolint:testpackage
package movingaveragedifferencehann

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

func assertStateEqual(t *testing.T, got, want MovingAverageDifferenceHannState) {
	t.Helper()

	assertCloseOrNaN(t, -1, got.ShortFilter, want.ShortFilter, 0.0)
	assertCloseOrNaN(t, -1, got.LongFilter, want.LongFilter, 0.0)
	assertCloseOrNaN(t, -1, got.Difference, want.Difference, 0.0)
	assertCloseOrNaN(t, -1, got.Madh, want.Madh, 0.0)
}

func TestReferenceFixtures(t *testing.T) {
	t.Parallel()

	cases := []struct {
		name          string
		shortLength   int
		dominantCycle float64
		expected      []float64
	}{
		{"SL8_DC27", 8, 27.0, expectedSL8_DC27},
		{"SL8_DC26", 8, 26.0, expectedSL8_DC26},
		{"SL8_DC28", 8, 28.0, expectedSL8_DC28},
		{"SL8_DC27_5", 8, 27.5, expectedSL8_DC27_5},
		{"SL1_DC1", 1, 1.0, expectedSL1_DC1},
		{"SL1_DC2", 1, 2.0, expectedSL1_DC2},
		{"SL2_DC4", 2, 4.0, expectedSL2_DC4},
		{"SL5_DC30", 5, 30.0, expectedSL5_DC30},
		{"SL8_DC16", 8, 16.0, expectedSL8_DC16},
		{"SL10_DC30", 10, 30.0, expectedSL10_DC30},
		{"SL15_DC30", 15, 30.0, expectedSL15_DC30},
		{"SL20_DC40", 20, 40.0, expectedSL20_DC40},
		{"SL30_DC60", 30, 60.0, expectedSL30_DC60},
		{"SL60_DC120", 60, 120.0, expectedSL60_DC120},
		{"SL126_DC252", 126, 252.0, expectedSL126_DC252},
		{"SL8_DC1", 8, 1.0, expectedSL8_DC1},
	}

	if len(testInput) != 252 {
		t.Fatalf("len(testInput) = %d, want 252", len(testInput))
	}

	for _, testCase := range cases {
		testCase := testCase
		t.Run(testCase.name, func(t *testing.T) {
			t.Parallel()

			indicator, err := NewMovingAverageDifferenceHann(&Params{
				ShortLength:   testCase.shortLength,
				DominantCycle: testCase.dominantCycle,
			})
			if err != nil {
				t.Fatalf("NewMovingAverageDifferenceHann(%d, %g) failed: %v", testCase.shortLength, testCase.dominantCycle, err)
			}

			derivedLong := int(math.Trunc(float64(testCase.shortLength) + testCase.dominantCycle/2.0))
			warmup := derivedLong - 1
			if indicator.LongLength() != derivedLong {
				t.Fatalf("LongLength() = %d, want %d", indicator.LongLength(), derivedLong)
			}
			if indicator.WarmupBars() != warmup {
				t.Fatalf("WarmupBars() = %d, want %d", indicator.WarmupBars(), warmup)
			}

			for index, closePrice := range testInput {
				got := indicator.Update(closePrice)
				wantPrimed := index >= warmup
				if indicator.IsPrimed() != wantPrimed {
					t.Fatalf("bar %d: IsPrimed() = %v, want %v", index, indicator.IsPrimed(), wantPrimed)
				}
				if math.IsNaN(indicator.ShortFilter()) != (index < testCase.shortLength-1) {
					t.Fatalf("bar %d: ShortFilter NaN = %v, want %v", index, math.IsNaN(indicator.ShortFilter()), index < testCase.shortLength-1)
				}
				if math.IsNaN(indicator.LongFilter()) != (index < derivedLong-1) {
					t.Fatalf("bar %d: LongFilter NaN = %v, want %v", index, math.IsNaN(indicator.LongFilter()), index < derivedLong-1)
				}
				if index < warmup && indicator.State().Madh != 0.0 {
					t.Fatalf("bar %d: unprimed State().Madh = %g, want 0", index, indicator.State().Madh)
				}
				assertCloseOrNaN(t, index, got, testCase.expected[index], fixtureTolerance)
				assertCloseOrNaN(t, index, indicator.Value(), testCase.expected[index], fixtureTolerance)
			}
		})
	}
}

func TestMetadataAndMnemonics(t *testing.T) {
	t.Parallel()

	defaultIndicator, err := NewMovingAverageDifferenceHannDefault()
	if err != nil {
		t.Fatalf("NewMovingAverageDifferenceHannDefault failed: %v", err)
	}

	meta := defaultIndicator.Metadata()
	if meta.Identifier != core.MovingAverageDifferenceHann {
		t.Fatalf("Identifier = %v, want %v", meta.Identifier, core.MovingAverageDifferenceHann)
	}
	if meta.Mnemonic != "madh(8, 27)" {
		t.Fatalf("Mnemonic = %q, want %q", meta.Mnemonic, "madh(8, 27)")
	}
	if meta.Description != "Moving Average Difference Hann madh(8, 27)" {
		t.Fatalf("Description = %q, want %q", meta.Description, "Moving Average Difference Hann madh(8, 27)")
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
	if meta.Outputs[0].Mnemonic != "madh(8, 27)" {
		t.Fatalf("Outputs[0].Mnemonic = %q, want %q", meta.Outputs[0].Mnemonic, "madh(8, 27)")
	}
	if meta.Outputs[0].Description != "Moving Average Difference Hann madh(8, 27)" {
		t.Fatalf("Outputs[0].Description = %q, want %q", meta.Outputs[0].Description, "Moving Average Difference Hann madh(8, 27)")
	}

	fractional, err := NewMovingAverageDifferenceHann(&Params{ShortLength: 8, DominantCycle: 27.5})
	if err != nil {
		t.Fatalf("fractional constructor failed: %v", err)
	}
	if fractional.LineIndicator.Mnemonic != "madh(8, 27.5)" {
		t.Fatalf("fractional mnemonic = %q, want %q", fractional.LineIndicator.Mnemonic, "madh(8, 27.5)")
	}

	const (
		shortLength   = 5
		dominantCycle = 30.0
	)
	subtests := []struct {
		name        string
		params      Params
		mnemonic    string
		description string
	}{
		{"all components zero", Params{ShortLength: shortLength, DominantCycle: dominantCycle}, "madh(5, 30)", "Moving Average Difference Hann madh(5, 30)"},
		{"only bar component set", Params{ShortLength: shortLength, DominantCycle: dominantCycle, BarComponent: entities.BarMedianPrice}, "madh(5, 30, hl/2)", "Moving Average Difference Hann madh(5, 30, hl/2)"},
		{"only quote component set", Params{ShortLength: shortLength, DominantCycle: dominantCycle, QuoteComponent: entities.QuoteBidPrice}, "madh(5, 30, b)", "Moving Average Difference Hann madh(5, 30, b)"},
		{"only trade component set", Params{ShortLength: shortLength, DominantCycle: dominantCycle, TradeComponent: entities.TradeVolume}, "madh(5, 30, v)", "Moving Average Difference Hann madh(5, 30, v)"},
		{"bar and quote components set", Params{ShortLength: shortLength, DominantCycle: dominantCycle, BarComponent: entities.BarOpenPrice, QuoteComponent: entities.QuoteBidPrice}, "madh(5, 30, o, b)", "Moving Average Difference Hann madh(5, 30, o, b)"},
		{"bar and trade components set", Params{ShortLength: shortLength, DominantCycle: dominantCycle, BarComponent: entities.BarHighPrice, TradeComponent: entities.TradeVolume}, "madh(5, 30, h, v)", "Moving Average Difference Hann madh(5, 30, h, v)"},
		{"quote and trade components set", Params{ShortLength: shortLength, DominantCycle: dominantCycle, QuoteComponent: entities.QuoteAskPrice, TradeComponent: entities.TradeVolume}, "madh(5, 30, a, v)", "Moving Average Difference Hann madh(5, 30, a, v)"},
	}

	for _, sub := range subtests {
		sub := sub
		t.Run(sub.name, func(t *testing.T) {
			t.Parallel()

			indicator, createErr := NewMovingAverageDifferenceHann(&sub.params)
			if createErr != nil {
				t.Fatalf("NewMovingAverageDifferenceHann failed: %v", createErr)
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

	directIndicator, err := NewMovingAverageDifferenceHannDefault()
	if err != nil {
		t.Fatalf("directIndicator failed: %v", err)
	}
	scalarIndicator, _ := NewMovingAverageDifferenceHannDefault()
	barIndicator, _ := NewMovingAverageDifferenceHannDefault()
	quoteIndicator, _ := NewMovingAverageDifferenceHannDefault()
	tradeIndicator, _ := NewMovingAverageDifferenceHannDefault()
	medianBarIndicator, _ := NewMovingAverageDifferenceHann(&Params{
		ShortLength:   8,
		DominantCycle: 27.0,
		BarComponent:  entities.BarMedianPrice,
	})
	medianScalarIndicator, _ := NewMovingAverageDifferenceHannDefault()

	baseTime := time.Date(2026, 1, 1, 0, 0, 0, 0, time.UTC)
	for index, closePrice := range testInput {
		timestamp := baseTime.Add(time.Duration(index) * time.Minute)
		directValue := directIndicator.Update(closePrice)

		scalarOut := scalarIndicator.UpdateScalar(&entities.Scalar{Time: timestamp, Value: closePrice})
		barSample := &entities.Bar{
			Time:   timestamp,
			Open:   testOpen[index],
			High:   testHigh[index],
			Low:    testLow[index],
			Close:  closePrice,
			Volume: 1000.0,
		}
		barOut := barIndicator.UpdateBar(barSample)
		quoteOut := quoteIndicator.UpdateQuote(&entities.Quote{
			Time:    timestamp,
			Bid:     closePrice,
			Ask:     closePrice,
			BidSize: 10.0,
			AskSize: 10.0,
		})
		tradeOut := tradeIndicator.UpdateTrade(&entities.Trade{
			Time:   timestamp,
			Price:  closePrice,
			Volume: 25.0,
		})
		medianBarOut := medianBarIndicator.UpdateBar(barSample)
		medianDirect := medianScalarIndicator.Update(0.5 * (testHigh[index] + testLow[index]))

		assertCloseOrNaN(t, index, scalarOut[0].(entities.Scalar).Value, directValue, exactTolerance)
		assertCloseOrNaN(t, index, barOut[0].(entities.Scalar).Value, directValue, exactTolerance)
		assertCloseOrNaN(t, index, quoteOut[0].(entities.Scalar).Value, directValue, exactTolerance)
		assertCloseOrNaN(t, index, tradeOut[0].(entities.Scalar).Value, directValue, exactTolerance)
		assertCloseOrNaN(t, index, medianBarOut[0].(entities.Scalar).Value, medianDirect, exactTolerance)
	}
}

func TestKernelZeroHoldTrendResponseAndEdgeCases(t *testing.T) {
	t.Parallel()

	for _, windowLength := range []int{1, 2, 3, 8, 21, 252} {
		weights, coefficient := buildHannKernel(windowLength)
		if weights[0] <= 0.0 || weights[len(weights)-1] <= 0.0 {
			t.Fatalf("window %d endpoint weights must be positive", windowLength)
		}
		if math.Abs(coefficient-float64(windowLength+1)) > 1e-11 {
			t.Fatalf("window %d coefficient = %.17g, want %d", windowLength, coefficient, windowLength+1)
		}
		weightedLagSum := 0.0
		for lag, weight := range weights {
			mirror := weights[windowLength-1-lag]
			if math.Abs(weight-mirror) > 1e-13 {
				t.Fatalf("window %d asymmetry at lag %d", windowLength, lag)
			}
			weightedLagSum += float64(lag) * weight
		}
		centroid := weightedLagSum / coefficient
		if math.Abs(centroid-float64(windowLength-1)/2.0) > 1e-12 {
			t.Fatalf("window %d centroid = %.17g", windowLength, centroid)
		}
	}

	zeroHold, err := NewMovingAverageDifferenceHann(&Params{ShortLength: 1, DominantCycle: 2.0})
	if err != nil {
		t.Fatalf("zeroHold failed: %v", err)
	}
	if !math.IsNaN(zeroHold.Update(1.0)) {
		t.Fatal("expected NaN on bar 0")
	}
	priorValue := zeroHold.Update(3.0)
	if priorValue == 0.0 {
		t.Fatal("expected nonzero MADH after [1, 3]")
	}
	zeroHold.Update(0.0)
	heldBefore := zeroHold.State().Madh
	if got := zeroHold.Update(0.0); got != heldBefore {
		t.Fatalf("zero denominator got %v, want held %v", got, heldBefore)
	}
	if !zeroHold.IsPrimed() || zeroHold.LongFilter() != 0.0 || zeroHold.Difference() != 0.0 {
		t.Fatal("unexpected state during zero-denominator hold")
	}
	if got := zeroHold.Update(2.0); got == heldBefore {
		t.Fatal("expected recovery from held MADH when denominator becomes nonzero")
	}

	flatZero, _ := NewMovingAverageDifferenceHannDefault()
	for index := 0; index < 60; index++ {
		got := flatZero.Update(0.0)
		if index < 20 {
			if !math.IsNaN(got) {
				t.Fatalf("bar %d: expected NaN, got %v", index, got)
			}
		} else if got != 0.0 {
			t.Fatalf("bar %d: expected 0.0 on flat zero stream, got %v", index, got)
		}
	}

	for _, factor := range []float64{8.0, -1.0} {
		scaled, _ := NewMovingAverageDifferenceHannDefault()
		for index, closePrice := range testInput {
			assertCloseOrNaN(t, index, scaled.Update(factor*closePrice), expectedSL8_DC27[index], fixtureTolerance)
		}
	}

	omega := 2.0 * math.Pi / 30.0
	hannResponse := func(windowLength int) complex128 {
		weights, coefficient := buildHannKernel(windowLength)
		sum := complex(0.0, 0.0)
		for lag, weight := range weights {
			sum += complex(weight, 0.0) * cmplx.Exp(complex(0.0, -omega*float64(lag)))
		}
		return sum / complex(coefficient, 0.0)
	}
	oscillator, _ := NewMovingAverageDifferenceHannDefault()
	gain := hannResponse(8) - hannResponse(21)
	for stepIndex := 0; stepIndex < 100; stepIndex++ {
		oscillator.Update(100.0 + math.Sin(omega*float64(stepIndex)))
		if oscillator.IsPrimed() {
			expectedDiff := imag(gain * cmplx.Exp(complex(0.0, omega*float64(stepIndex))))
			assertCloseOrNaN(t, stepIndex, oscillator.Difference(), expectedDiff, 1e-12)
		}
	}

	subject, _ := NewMovingAverageDifferenceHann(&Params{ShortLength: 8, DominantCycle: 16.0})
	for index, closePrice := range testInput {
		if index == 0 || index == 3 || index == 9 || index == 50 {
			before := subject.State()
			seenBefore := subject.SamplesSeen()
			if !math.IsNaN(subject.Update(math.NaN())) {
				t.Fatal("expected NaN on missing sample")
			}
			assertStateEqual(t, subject.State(), before)
			if subject.SamplesSeen() != seenBefore {
				t.Fatalf("SamplesSeen changed on NaN")
			}
		}
		assertCloseOrNaN(t, index, subject.Update(closePrice), expectedSL8_DC16[index], fixtureTolerance)
	}

	snapshot := subject.State()
	if _, infErr := subject.TryUpdate(math.Inf(1)); infErr == nil {
		t.Fatal("expected error for +Inf")
	}
	if _, negInfErr := subject.TryUpdate(math.Inf(-1)); negInfErr == nil {
		t.Fatal("expected error for -Inf")
	}
	assertStateEqual(t, subject.State(), snapshot)

	overflowProbe, _ := NewMovingAverageDifferenceHann(&Params{ShortLength: 1, DominantCycle: 2.0})
	overflowProbe.Update(8e307)
	overflowSnapshot := overflowProbe.State()
	if _, overflowErr := overflowProbe.TryUpdate(8e307); overflowErr == nil {
		t.Fatal("expected overflow error")
	}
	if overflowProbe.SamplesSeen() != 1 {
		t.Fatalf("SamplesSeen = %d, want 1", overflowProbe.SamplesSeen())
	}
	assertStateEqual(t, overflowProbe.State(), overflowSnapshot)

	subject.Reset()
	if subject.IsPrimed() || subject.SamplesSeen() != 0 {
		t.Fatal("Reset did not clear priming/sample counters")
	}
	for index, closePrice := range testInput {
		assertCloseOrNaN(t, index, subject.Update(closePrice), expectedSL8_DC16[index], fixtureTolerance)
	}

	if _, nilErr := NewMovingAverageDifferenceHann(nil); nilErr == nil {
		t.Fatal("expected error for nil params")
	}
	for _, badShort := range []int{0, -1, maxWindowLength + 1} {
		if _, badErr := NewMovingAverageDifferenceHann(&Params{ShortLength: badShort, DominantCycle: 27.0}); badErr == nil {
			t.Fatalf("expected error for ShortLength=%d", badShort)
		}
	}
	for _, badCycle := range []float64{0.0, 0.5, -1.0, math.NaN(), math.Inf(1), math.Inf(-1), 1e100} {
		if _, badErr := NewMovingAverageDifferenceHann(&Params{ShortLength: 8, DominantCycle: badCycle}); badErr == nil {
			t.Fatalf("expected error for DominantCycle=%v", badCycle)
		}
	}
	if _, badCompErr := NewMovingAverageDifferenceHann(&Params{ShortLength: 8, DominantCycle: 27.0, BarComponent: entities.BarComponent(999)}); badCompErr == nil {
		t.Fatal("expected error for invalid BarComponent")
	}
}
