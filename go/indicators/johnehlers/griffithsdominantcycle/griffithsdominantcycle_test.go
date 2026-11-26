//nolint:testpackage
package griffithsdominantcycle

import (
	"fmt"
	"math"
	"slices"
	"testing"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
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

func assertStateEqual(t *testing.T, actual, expected DominantCycleState) {
	t.Helper()
	if actual.AcceptedSamples != expected.AcceptedSamples ||
		actual.HighPass != expected.HighPass ||
		actual.Filtered != expected.Filtered ||
		actual.Peak != expected.Peak ||
		actual.Signal != expected.Signal ||
		actual.FittedValue != expected.FittedValue ||
		actual.Cycle != expected.Cycle ||
		!slices.Equal(actual.Coefficients, expected.Coefficients) ||
		!slices.Equal(actual.Power, expected.Power) {
		t.Fatalf("state mismatch:\nactual:   %+v\nexpected: %+v", actual, expected)
	}
}

func TestGriffithsDominantCycleReferenceFixtures(t *testing.T) {
	t.Parallel()

	cases := []struct {
		name       string
		params     Params
		expectedDC []float64
	}{
		{
			name:       "LB10_UB40_L40",
			params:     Params{LowerBound: 10, UpperBound: 40, Length: 40},
			expectedDC: expectedLB10_UB40_L40_DC,
		},
		{
			name:       "LB10_UB40_L54",
			params:     Params{LowerBound: 10, UpperBound: 40, Length: 54},
			expectedDC: expectedLB10_UB40_L54_DC,
		},
		{
			name:       "LB18_UB40_L40",
			params:     Params{LowerBound: 18, UpperBound: 40, Length: 40},
			expectedDC: expectedLB18_UB40_L40_DC,
		},
		{
			name:       "LB18_UB40_L80",
			params:     Params{LowerBound: 18, UpperBound: 40, Length: 80},
			expectedDC: expectedLB18_UB40_L80_DC,
		},
		{
			name:       "LB12_UB24_L24",
			params:     Params{LowerBound: 12, UpperBound: 24, Length: 24},
			expectedDC: expectedLB12_UB24_L24_DC,
		},
		{
			name:       "LB9_UB18_L18",
			params:     Params{LowerBound: 9, UpperBound: 18, Length: 18},
			expectedDC: expectedLB9_UB18_L18_DC,
		},
		{
			name:       "LB9_UB99_L99",
			params:     Params{LowerBound: 9, UpperBound: 99, Length: 99},
			expectedDC: expectedLB9_UB99_L99_DC,
		},
		{
			name:       "LB24_UB60_L60",
			params:     Params{LowerBound: 24, UpperBound: 60, Length: 60},
			expectedDC: expectedLB24_UB60_L60_DC,
		},
	}

	if len(testInput) != 252 {
		t.Fatalf("len(testInput) = %d, want 252", len(testInput))
	}

	for _, testCase := range cases {
		t.Run(testCase.name, func(t *testing.T) {
			t.Parallel()

			copiedParams := testCase.params
			indicator, err := NewGriffithsDominantCycle(&copiedParams)
			if err != nil {
				t.Fatalf("NewGriffithsDominantCycle failed: %v", err)
			}
			primeCount := max(4, testCase.params.Length)
			previousCycle := 0.0

			for barIndex, closePrice := range testInput {
				actual := indicator.Update(closePrice)
				wantPrimed := barIndex+1 >= primeCount
				if indicator.IsPrimed() != wantPrimed {
					t.Fatalf("bar %d: IsPrimed() = %v, want %v", barIndex, indicator.IsPrimed(), wantPrimed)
				}
				assertCloseOrNaN(t, actual, testCase.expectedDC[barIndex], fmt.Sprintf("%s[%d]", testCase.name, barIndex))
				assertCloseOrNaN(t, indicator.Value(), testCase.expectedDC[barIndex], fmt.Sprintf("%s[%d].Value", testCase.name, barIndex))

				state := indicator.State()
				if math.Abs(state.Cycle-previousCycle) > maxCycleChange+1e-15 {
					t.Fatalf("bar %d: slew limit exceeded: previous=%v current=%v", barIndex, previousCycle, state.Cycle)
				}
				previousCycle = state.Cycle
				if state.Coefficients[0] != 0.0 || state.Coefficients[testCase.params.Length] != 0.0 {
					t.Fatalf("bar %d: endpoints of coefficients must stay zero", barIndex)
				}
			}
		})
	}
}

func TestGriffithsDominantCycleMetadataAndMnemonics(t *testing.T) {
	t.Parallel()

	defaultIndicator, err := NewGriffithsDominantCycleDefault()
	if err != nil {
		t.Fatalf("NewGriffithsDominantCycleDefault failed: %v", err)
	}
	metadata := defaultIndicator.Metadata()
	if metadata.Identifier != core.GriffithsDominantCycle {
		t.Fatalf("Identifier = %v, want %v", metadata.Identifier, core.GriffithsDominantCycle)
	}
	if metadata.Mnemonic != "gdc(18, 40, 40)" {
		t.Fatalf("Mnemonic = %q, want %q", metadata.Mnemonic, "gdc(18, 40, 40)")
	}
	if metadata.Description != "Griffiths dominant cycle gdc(18, 40, 40)" {
		t.Fatalf("Description = %q, want %q", metadata.Description, "Griffiths dominant cycle gdc(18, 40, 40)")
	}
	if len(metadata.Outputs) != 1 {
		t.Fatalf("len(Outputs) = %d, want 1", len(metadata.Outputs))
	}
	if metadata.Outputs[0].Kind != int(Value) || metadata.Outputs[0].Shape != shape.Scalar {
		t.Fatalf("unexpected output metadata: %+v", metadata.Outputs[0])
	}

	descriptor, found := core.DescriptorOf(core.GriffithsDominantCycle)
	if !found {
		t.Fatal("DescriptorOf(GriffithsDominantCycle) returned false")
	}
	if descriptor.Family != "John Ehlers" ||
		descriptor.Adaptivity != core.Adaptive ||
		descriptor.InputRequirement != core.ScalarInput ||
		descriptor.VolumeUsage != core.NoVolume ||
		len(descriptor.Outputs) != 1 ||
		descriptor.Outputs[0].Role != core.CyclePeriod ||
		descriptor.Outputs[0].Pane != core.Own {
		t.Fatalf("unexpected descriptor: %+v", descriptor)
	}

	medianParams := Params{
		LowerBound:   12,
		UpperBound:   24,
		Length:       24,
		BarComponent: entities.BarMedianPrice,
	}
	if got := medianParams.Mnemonic(); got != "gdc(12, 24, 24, hl/2)" {
		t.Fatalf("Mnemonic() = %q, want %q", got, "gdc(12, 24, 24, hl/2)")
	}
}

func TestGriffithsDominantCycleEntityRouting(t *testing.T) {
	t.Parallel()

	scalarInd, _ := NewGriffithsDominantCycleDefault()
	barInd, _ := NewGriffithsDominantCycleDefault()
	quoteInd, _ := NewGriffithsDominantCycleDefault()
	tradeInd, _ := NewGriffithsDominantCycleDefault()
	barMedianInd, _ := NewGriffithsDominantCycle(&Params{
		LowerBound:   18,
		UpperBound:   40,
		Length:       40,
		BarComponent: entities.BarMedianPrice,
	})
	medianDirect, _ := NewGriffithsDominantCycleDefault()

	baseTime := time.Date(2025, 1, 1, 0, 0, 0, 0, time.UTC)
	for barIndex := range 60 {
		stamp := baseTime.AddDate(0, 0, barIndex)
		closePrice := testInput[barIndex]
		openPrice := testOpen[barIndex]
		highPrice := testHigh[barIndex]
		lowPrice := testLow[barIndex]

		scalarOut := scalarInd.UpdateScalar(&entities.Scalar{Time: stamp, Value: closePrice})
		barSample := &entities.Bar{
			Time:   stamp,
			Open:   openPrice,
			High:   highPrice,
			Low:    lowPrice,
			Close:  closePrice,
			Volume: 100.0,
		}
		barOut := barInd.UpdateBar(barSample)
		quoteOut := quoteInd.UpdateQuote(&entities.Quote{
			Time:    stamp,
			Bid:     closePrice - 0.5,
			Ask:     closePrice + 0.5,
			BidSize: 10.0,
			AskSize: 10.0,
		})
		tradeOut := tradeInd.UpdateTrade(&entities.Trade{
			Time:   stamp,
			Price:  closePrice,
			Volume: 50.0,
		})

		scalarValue := scalarOut[0].(entities.Scalar)
		barValue := barOut[0].(entities.Scalar)
		quoteValue := quoteOut[0].(entities.Scalar)
		tradeValue := tradeOut[0].(entities.Scalar)
		if !scalarValue.Time.Equal(stamp) {
			t.Fatalf("timestamp mismatch: got %v, want %v", scalarValue.Time, stamp)
		}
		assertCloseOrNaN(t, scalarValue.Value, barValue.Value, "bar routing")
		assertCloseOrNaN(t, scalarValue.Value, quoteValue.Value, "quote routing")
		assertCloseOrNaN(t, scalarValue.Value, tradeValue.Value, "trade routing")

		medianOut := barMedianInd.UpdateBar(barSample)[0].(entities.Scalar)
		expectedMedian := medianDirect.Update((highPrice + lowPrice) / 2.0)
		assertCloseOrNaN(t, medianOut.Value, expectedMedian, "median routing")
	}
}

func TestGriffithsDominantCycleEdgeCasesAndValidation(t *testing.T) {
	t.Parallel()

	shortInd, err := NewGriffithsDominantCycle(&Params{LowerBound: 18, UpperBound: 40, Length: 2})
	if err != nil {
		t.Fatalf("unexpected error: %v", err)
	}
	if shortInd.WarmupBars() != 3 {
		t.Fatalf("WarmupBars() = %d, want 3", shortInd.WarmupBars())
	}
	for step := 1; step <= 14; step++ {
		outputValue := shortInd.Update(100.0)
		state := shortInd.State()
		if state.Signal != 0.0 {
			t.Fatalf("step %d: expected zero signal on constant input, got %v", step, state.Signal)
		}
		expectedInternal := float64(min(2*step, 18))
		if state.Cycle != expectedInternal {
			t.Fatalf("step %d: internal cycle = %v, want %v", step, state.Cycle, expectedInternal)
		}
		if step < 4 {
			if !math.IsNaN(outputValue) {
				t.Fatalf("step %d: expected NaN, got %v", step, outputValue)
			}
		} else if outputValue != expectedInternal {
			t.Fatalf("step %d: output = %v, want %v", step, outputValue, expectedInternal)
		}
	}

	boundaryInd, err := NewGriffithsDominantCycle(&Params{LowerBound: 9, UpperBound: 200, Length: 200})
	if err != nil {
		t.Fatalf("boundary construction failed: %v", err)
	}
	for step := range 210 {
		synthetic := 100.0 + math.Sin(2.0*math.Pi*float64(step)/30.0)
		outputValue := boundaryInd.Update(synthetic)
		if step+1 < 200 {
			if !math.IsNaN(outputValue) {
				t.Fatalf("step %d: expected NaN, got %v", step, outputValue)
			}
		} else if !isFiniteFloat(outputValue) {
			t.Fatalf("step %d: expected finite output, got %v", step, outputValue)
		}
	}

	subject, _ := NewGriffithsDominantCycleDefault()
	clean, _ := NewGriffithsDominantCycleDefault()
	for _, closePrice := range testInput[:60] {
		before := subject.State()
		missing := subject.Update(math.NaN())
		if !math.IsNaN(missing) {
			t.Fatalf("expected NaN for missing sample, got %v", missing)
		}
		assertStateEqual(t, subject.State(), before)
		assertCloseOrNaN(t, subject.Update(closePrice), clean.Update(closePrice), "NaN invariance")
	}

	savedState := subject.State()
	for _, badSample := range []float64{math.Inf(1), math.Inf(-1)} {
		if _, tryErr := subject.TryUpdate(badSample); tryErr == nil {
			t.Fatalf("expected error from TryUpdate(%v)", badSample)
		}
		assertStateEqual(t, subject.State(), savedState)
	}

	overflowInd, _ := NewGriffithsDominantCycleDefault()
	for _, sample := range []float64{0.0, 0.0, -1e308} {
		overflowInd.Update(sample)
	}
	overflowBefore := overflowInd.State()
	if _, tryErr := overflowInd.TryUpdate(1e308); tryErr == nil {
		t.Fatal("expected overflow error on extreme step")
	}
	assertStateEqual(t, overflowInd.State(), overflowBefore)

	subject.Reset()
	fresh, _ := NewGriffithsDominantCycleDefault()
	assertStateEqual(t, subject.State(), fresh.State())
	for _, closePrice := range testInput[:50] {
		assertCloseOrNaN(t, subject.Update(closePrice), fresh.Update(closePrice), "post-reset parity")
	}

	invalidParams := []Params{
		{LowerBound: 2, UpperBound: 40, Length: 40},
		{LowerBound: 200, UpperBound: 200, Length: 40},
		{LowerBound: 40, UpperBound: 40, Length: 40},
		{LowerBound: 41, UpperBound: 40, Length: 40},
		{LowerBound: 18, UpperBound: 201, Length: 40},
		{LowerBound: 18, UpperBound: 40, Length: 1},
		{LowerBound: 18, UpperBound: 40, Length: 201},
	}
	for _, badParams := range invalidParams {
		candidate := badParams
		if _, badErr := NewGriffithsDominantCycle(&candidate); badErr == nil {
			t.Fatalf("expected error for invalid params %+v", badParams)
		}
	}
}
