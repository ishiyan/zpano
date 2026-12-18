package hilberttransformerindicator

import (
	"math"
	"sync"
	"testing"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
	"zpano/indicators/core/outputs/shape"
)

func newSubject(t *testing.T, params *Params) *HilbertTransformerIndicator {
	t.Helper()
	subject, err := NewHilbertTransformerIndicator(params)
	if err != nil {
		t.Fatal(err)
	}
	return subject
}

func checkValue(t *testing.T, i int, actual, expected float64) {
	t.Helper()
	if math.IsNaN(expected) {
		if !math.IsNaN(actual) {
			t.Fatalf("bar %d: got %.16g, want NaN", i, actual)
		}
	} else if !isFinite(actual) || math.Abs(actual-expected) > 1e-13 {
		t.Fatalf("bar %d: got %.16g, want %.16g", i, actual, expected)
	}
}

func checkResult(t *testing.T, i int, actual, expected HilbertTransformerIndicatorResult) {
	t.Helper()
	checkValue(t, i, actual.Real, expected.Real)
	checkValue(t, i, actual.Imaginary, expected.Imaginary)
}

func TestHilbertTransformerIndicatorReferenceFixtures(t *testing.T) {
	if len(testInput) != 252 {
		t.Fatalf("got %d fixture inputs, want 252", len(testInput))
	}
	cases := []struct {
		highpassPeriod, smoothingPeriod, quadraturePeriod float64
		smoothImaginary                                   bool
		real, imaginary                                   []float64
	}{
		{48, 20, 10, true, expectedHP48_LP20_QP10_SI1_REAL, expectedHP48_LP20_QP10_SI1_IMAGINARY},
		{48, 20, 10, false, expectedHP48_LP20_QP10_SI0_REAL, expectedHP48_LP20_QP10_SI0_IMAGINARY},
		{48, 10, 10, true, expectedHP48_LP10_QP10_SI1_REAL, expectedHP48_LP10_QP10_SI1_IMAGINARY},
		{48, 40, 10, true, expectedHP48_LP40_QP10_SI1_REAL, expectedHP48_LP40_QP10_SI1_IMAGINARY},
		{48, 20.5, 10, true, expectedHP48_LP20_5_QP10_SI1_REAL, expectedHP48_LP20_5_QP10_SI1_IMAGINARY},
		{48, 20, 10.5, true, expectedHP48_LP20_QP10_5_SI1_REAL, expectedHP48_LP20_QP10_5_SI1_IMAGINARY},
		{48, 20, 2, true, expectedHP48_LP20_QP2_SI1_REAL, expectedHP48_LP20_QP2_SI1_IMAGINARY},
		{48, 20, 20, true, expectedHP48_LP20_QP20_SI1_REAL, expectedHP48_LP20_QP20_SI1_IMAGINARY},
		{24, 6, 6, true, expectedHP24_LP6_QP6_SI1_REAL, expectedHP24_LP6_QP6_SI1_IMAGINARY},
		{80, 20, 10, true, expectedHP80_LP20_QP10_SI1_REAL, expectedHP80_LP20_QP10_SI1_IMAGINARY},
		{48, 2, 10, false, expectedHP48_LP2_QP10_SI0_REAL, expectedHP48_LP2_QP10_SI0_IMAGINARY},
		{48, 252, 10, true, expectedHP48_LP252_QP10_SI1_REAL, expectedHP48_LP252_QP10_SI1_IMAGINARY},
	}
	for _, testCase := range cases {
		params := &Params{
			HighpassPeriod: testCase.highpassPeriod, SmoothingPeriod: testCase.smoothingPeriod,
			QuadraturePeriod: testCase.quadraturePeriod, SmoothImaginary: testCase.smoothImaginary,
		}
		t.Run(params.Mnemonic(), func(t *testing.T) {
			subject := newSubject(t, params)
			warmup := 3
			if testCase.smoothImaginary {
				warmup = 4
			}
			if subject.WarmupBars() != warmup || len(testCase.real) != 252 || len(testCase.imaginary) != 252 {
				t.Fatal("unexpected warm-up or fixture length")
			}
			for i, sample := range testInput {
				expected := HilbertTransformerIndicatorResult{testCase.real[i], testCase.imaginary[i]}
				if math.IsNaN(expected.Real) != (i < warmup) || math.IsNaN(expected.Imaginary) != (i < warmup) {
					t.Fatalf("unexpected fixture NaN mask at bar %d", i)
				}
				checkResult(t, i, subject.Update(sample), expected)
				checkResult(t, i, HilbertTransformerIndicatorResult{subject.Real(), subject.Imaginary()}, expected)
				if subject.IsPrimed() != (i >= warmup) || subject.SamplesSeen() != i+1 {
					t.Fatalf("unexpected priming or sample count at bar %d", i)
				}
			}
		})
	}
}

func TestResetAndAtomicRejection(t *testing.T) {
	subject := newSubject(t, nil)
	control := newSubject(t, nil)
	for range 2 {
		if subject.SamplesSeen() != 0 || subject.IsPrimed() || subject.State() != (HilbertTransformerIndicatorState{}) {
			t.Fatal("expected empty stream")
		}
		checkResult(t, 0, subject.Output(), unavailableOutput())
		checkResult(t, 0, subject.Update(math.NaN()), unavailableOutput())
		for i, sample := range testInput[:10] {
			checkResult(t, i, subject.Update(sample), control.Update(sample))
		}
		checkResult(t, 10, subject.Update(7e307), control.Update(7e307))
		state, count, output := subject.State(), subject.SamplesSeen(), subject.Output()
		checkResult(t, 11, subject.Update(math.NaN()), unavailableOutput())
		for _, sample := range []float64{math.Inf(1), math.Inf(-1), -7e307} {
			if result, err := subject.TryUpdate(sample); err == nil {
				t.Fatal("expected sample rejection")
			} else {
				checkResult(t, 11, result, unavailableOutput())
			}
			if subject.State() != state || subject.SamplesSeen() != count || subject.Output() != output {
				t.Fatal("rejected observation mutated the stream")
			}
		}
		if subject.Update(0) != control.Update(0) {
			t.Fatal("rejected observation modified recursive history")
		}
		subject.Reset()
		control.Reset()
	}
}

func TestZeroInputAndInvalidParameters(t *testing.T) {
	for _, smoothImaginary := range []bool{true, false} {
		params := DefaultParams()
		params.SmoothImaginary = smoothImaginary
		subject := newSubject(t, params)
		for i := range subject.WarmupBars() {
			checkResult(t, i, subject.Update(0), unavailableOutput())
		}
		checkResult(t, subject.WarmupBars(), subject.Update(0), HilbertTransformerIndicatorResult{})
	}
	for _, value := range []float64{1.9, math.NaN(), math.Inf(1), 1e300} {
		for _, params := range []Params{
			{HighpassPeriod: value, SmoothingPeriod: 20, QuadraturePeriod: 10, SmoothImaginary: true},
			{HighpassPeriod: 48, SmoothingPeriod: value, QuadraturePeriod: 10, SmoothImaginary: true},
			{HighpassPeriod: 48, SmoothingPeriod: 20, QuadraturePeriod: value, SmoothImaginary: false},
		} {
			if _, err := NewHilbertTransformerIndicator(&params); err == nil {
				t.Fatalf("accepted invalid parameters %+v", params)
			}
		}
	}
}

func TestEntityRouting(t *testing.T) {
	time := time.Date(2020, 1, 2, 0, 0, 0, 0, time.UTC)
	for _, custom := range []bool{false, true} {
		params := DefaultParams()
		if custom {
			params.BarComponent = entities.BarHighPrice
			params.QuoteComponent = entities.QuoteBidPrice
			params.TradeComponent = entities.TradeVolume
		}
		scalar, bar, quote, trade := newSubject(t, params), newSubject(t, params), newSubject(t, params), newSubject(t, params)
		for i, sample := range testInput[:10] {
			barSample := entities.Bar{Time: time, Open: testOpen[i], High: testHigh[i], Low: testLow[i], Close: sample}
			quoteSample := entities.Quote{Time: time, Bid: sample - 1, Ask: sample + 1}
			tradeSample := entities.Trade{Time: time, Price: sample, Volume: sample + 1}
			if custom {
				barSample.High, barSample.Close = sample, sample-1
				quoteSample.Bid, quoteSample.Ask = sample, sample+2
				tradeSample.Price, tradeSample.Volume = sample+1, sample
			}
			for _, output := range []core.Output{
				scalar.UpdateScalar(&entities.Scalar{Time: time, Value: sample}),
				bar.UpdateBar(&barSample), quote.UpdateQuote(&quoteSample), trade.UpdateTrade(&tradeSample),
			} {
				if len(output) != 2 {
					t.Fatalf("got %d outputs, want 2", len(output))
				}
				real, imaginary := output[0].(entities.Scalar), output[1].(entities.Scalar)
				if real.Time != time || imaginary.Time != time {
					t.Fatal("output timestamps differ from input")
				}
				checkValue(t, i, real.Value, expectedHP48_LP20_QP10_SI1_REAL[i])
				checkValue(t, i, imaginary.Value, expectedHP48_LP20_QP10_SI1_IMAGINARY[i])
			}
			for _, subject := range []*HilbertTransformerIndicator{scalar, bar, quote, trade} {
				if subject.SamplesSeen() != i+1 {
					t.Fatal("entity update must accept exactly one observation")
				}
			}
		}
	}
}

func TestMnemonicAndMetadata(t *testing.T) {
	for mask := range 8 {
		params := DefaultParams()
		var suffix string
		if mask&1 != 0 {
			params.BarComponent = entities.BarHighPrice
			suffix += ", h"
		}
		if mask&2 != 0 {
			params.QuoteComponent = entities.QuoteBidPrice
			suffix += ", b"
		}
		if mask&4 != 0 {
			params.TradeComponent = entities.TradeVolume
			suffix += ", v"
		}
		subject := newSubject(t, params)
		metadata := subject.Metadata()
		arguments := "(48, 20, 10, true" + suffix + ")"
		if metadata.Identifier != core.HilbertTransformerIndicator ||
			metadata.Mnemonic != "hti"+arguments || metadata.Description != indicatorName+" hti"+arguments {
			t.Fatalf("incorrect metadata: %+v", metadata)
		}
		if len(metadata.Outputs) != 2 {
			t.Fatalf("got %d outputs, want 2", len(metadata.Outputs))
		}
		for i, want := range []Output{Real, Imaginary} {
			output := metadata.Outputs[i]
			if output.Kind != int(want) || output.Shape != shape.Scalar || output.Mnemonic != "hti-"+want.String()+arguments {
				t.Fatalf("incorrect output metadata: %+v", output)
			}
		}
	}
}

func TestConcurrentAccess(t *testing.T) {
	subject := newSubject(t, nil)
	var workers sync.WaitGroup
	workers.Go(func() {
		for _, sample := range testInput {
			subject.Update(sample)
		}
	})
	workers.Go(func() {
		for range testInput {
			_ = subject.IsPrimed()
			_ = subject.SamplesSeen()
			_ = subject.State()
			_ = subject.Output()
		}
	})
	workers.Wait()
	if subject.SamplesSeen() != len(testInput) {
		t.Fatal("unexpected sample count")
	}
}
