//nolint:testpackage
package quotienttransform

import (
	"fmt"
	"math"
	"testing"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
	"zpano/indicators/core/outputs/shape"
)

const (
	fixtureTolerance = 5e-14
	exactTolerance   = 1e-14
)

type referenceCase struct {
	name     string
	params   Params
	expected []float64
}

func chronologicalOracle(prices []float64, lowpassPeriod, kValue float64) []float64 {
	hpAngle := math.Sqrt(2.0) * math.Pi / 100.0
	alpha1 := (math.Cos(hpAngle) + math.Sin(hpAngle) - 1.0) / math.Cos(hpAngle)
	hpGain := 1.0 - alpha1/2.0
	hpDecay := 1.0 - alpha1

	ssAngle := math.Sqrt(2.0) * math.Pi / lowpassPeriod
	a1 := math.Exp(-ssAngle)
	c2 := 2.0 * a1 * math.Cos(ssAngle)
	c3 := -a1 * a1
	c1 := 1.0 - c2 - c3

	hpSeries := make([]float64, len(prices))
	filtSeries := make([]float64, len(prices))
	peakSeries := make([]float64, len(prices))
	normSeries := make([]float64, len(prices))
	outputs := make([]float64, len(prices))

	for barIndex := range prices {
		if barIndex >= 2 {
			secondDifference := prices[barIndex] - 2.0*prices[barIndex-1] + prices[barIndex-2]
			hpSeries[barIndex] = hpGain*hpGain*secondDifference +
				2.0*hpDecay*hpSeries[barIndex-1] -
				hpDecay*hpDecay*hpSeries[barIndex-2]
			filtSeries[barIndex] = c1*(hpSeries[barIndex]+hpSeries[barIndex-1])/2.0 +
				c2*filtSeries[barIndex-1] +
				c3*filtSeries[barIndex-2]
			peakSeries[barIndex] = math.Max(0.991*peakSeries[barIndex-1], math.Abs(filtSeries[barIndex]))
			if peakSeries[barIndex] != 0.0 {
				normSeries[barIndex] = filtSeries[barIndex] / peakSeries[barIndex]
			} else {
				normSeries[barIndex] = normSeries[barIndex-1]
			}
		}
		if barIndex < 4 {
			outputs[barIndex] = math.NaN()
		} else {
			xValue := normSeries[barIndex]
			outputs[barIndex] = (xValue + kValue) / (kValue*xValue + 1.0)
		}
	}

	return outputs
}

func allReferenceCases() []referenceCase {
	return []referenceCase{
		{"LP30_Km0_999", Params{LowpassPeriod: 30.0, K: -0.999}, expectedLP30_Km0_999},
		{"LP30_Km0_85", Params{LowpassPeriod: 30.0, K: -0.85}, expectedLP30_Km0_85},
		{"LP30_Km0_4", Params{LowpassPeriod: 30.0, K: -0.4}, expectedLP30_Km0_4},
		{"LP30_K0", Params{LowpassPeriod: 30.0, K: 0.0}, expectedLP30_K0},
		{"LP30_K0_4", Params{LowpassPeriod: 30.0, K: 0.4}, expectedLP30_K0_4},
		{"LP30_K0_8", Params{LowpassPeriod: 30.0, K: 0.8}, expectedLP30_K0_8},
		{"LP30_K0_85", Params{LowpassPeriod: 30.0, K: 0.85}, expectedLP30_K0_85},
		{"LP30_K0_9", Params{LowpassPeriod: 30.0, K: 0.9}, expectedLP30_K0_9},
		{"LP30_K0_999", Params{LowpassPeriod: 30.0, K: 0.999}, expectedLP30_K0_999},
		{"LP2_K0_85", Params{LowpassPeriod: 2.0, K: 0.85}, expectedLP2_K0_85},
		{"LP2_K0_4", Params{LowpassPeriod: 2.0, K: 0.4}, expectedLP2_K0_4},
		{"LP5_K0_85", Params{LowpassPeriod: 5.0, K: 0.85}, expectedLP5_K0_85},
		{"LP5_K0_4", Params{LowpassPeriod: 5.0, K: 0.4}, expectedLP5_K0_4},
		{"LP10_K0_85", Params{LowpassPeriod: 10.0, K: 0.85}, expectedLP10_K0_85},
		{"LP10_K0_4", Params{LowpassPeriod: 10.0, K: 0.4}, expectedLP10_K0_4},
		{"LP20_K0_85", Params{LowpassPeriod: 20.0, K: 0.85}, expectedLP20_K0_85},
		{"LP20_K0_4", Params{LowpassPeriod: 20.0, K: 0.4}, expectedLP20_K0_4},
		{"LP30_5_K0_85", Params{LowpassPeriod: 30.5, K: 0.85}, expectedLP30_5_K0_85},
		{"LP30_5_K0_4", Params{LowpassPeriod: 30.5, K: 0.4}, expectedLP30_5_K0_4},
		{"LP60_K0_85", Params{LowpassPeriod: 60.0, K: 0.85}, expectedLP60_K0_85},
		{"LP60_K0_4", Params{LowpassPeriod: 60.0, K: 0.4}, expectedLP60_K0_4},
		{"LP100_K0_85", Params{LowpassPeriod: 100.0, K: 0.85}, expectedLP100_K0_85},
		{"LP100_K0_4", Params{LowpassPeriod: 100.0, K: 0.4}, expectedLP100_K0_4},
		{"LP252_K0_85", Params{LowpassPeriod: 252.0, K: 0.85}, expectedLP252_K0_85},
	}
}

func assertCloseOrNaN(t *testing.T, actual, expected, tolerance float64, label string) {
	t.Helper()
	if math.IsNaN(expected) {
		if !math.IsNaN(actual) {
			t.Fatalf("%s: expected NaN, got %.17g", label, actual)
		}
		return
	}
	scale := math.Max(1.0, math.Abs(expected))
	if math.IsNaN(actual) || math.Abs(actual-expected) > tolerance*scale {
		t.Fatalf("%s: expected %.17g, got %.17g (diff %.3e)", label, expected, actual, math.Abs(actual-expected))
	}
}

func TestQuotientTransformReferenceFixtures(t *testing.T) {
	t.Parallel()

	if len(testInput) != 252 {
		t.Fatalf("len(testInput) = %d, want 252", len(testInput))
	}

	for _, rc := range allReferenceCases() {
		caseCopy := rc
		t.Run(caseCopy.name, func(t *testing.T) {
			t.Parallel()

			if len(caseCopy.expected) != 252 {
				t.Fatalf("len(expected) = %d, want 252", len(caseCopy.expected))
			}

			indicator, err := NewQuotientTransform(&caseCopy.params)
			if err != nil {
				t.Fatalf("NewQuotientTransform(%+v) failed: %v", caseCopy.params, err)
			}
			if indicator.WarmupBars() != 4 {
				t.Fatalf("WarmupBars() = %d, want 4", indicator.WarmupBars())
			}
			if indicator.IsPrimed() {
				t.Fatal("indicator should not be primed before receiving samples")
			}
			if !math.IsNaN(indicator.Value()) {
				t.Fatalf("initial Value() = %v, want NaN", indicator.Value())
			}

			oracle := chronologicalOracle(testInput, caseCopy.params.LowpassPeriod, caseCopy.params.K)
			for barIndex, price := range testInput {
				actual := indicator.Update(price)
				expectedPrimed := barIndex >= 4
				if indicator.IsPrimed() != expectedPrimed {
					t.Fatalf("bar %d: IsPrimed() = %v, want %v", barIndex, indicator.IsPrimed(), expectedPrimed)
				}
				if barIndex < 4 {
					if !math.IsNaN(actual) {
						t.Fatalf("bar %d: expected NaN during warmup, got %.17g", barIndex, actual)
					}
				} else if actual < -1.0 || actual > 1.0 {
					t.Fatalf("bar %d: output %.17g out of [-1, 1]", barIndex, actual)
				}
				assertCloseOrNaN(
					t,
					actual,
					caseCopy.expected[barIndex],
					fixtureTolerance,
					fmt.Sprintf("%s[%d] fixture", caseCopy.name, barIndex),
				)
				assertCloseOrNaN(
					t,
					actual,
					oracle[barIndex],
					1e-11,
					fmt.Sprintf("%s[%d] oracle", caseCopy.name, barIndex),
				)
			}
		})
	}
}

func TestQuotientTransformMetadataAndDescriptor(t *testing.T) {
	t.Parallel()

	indicator, err := NewQuotientTransformDefault()
	if err != nil {
		t.Fatalf("NewQuotientTransformDefault() failed: %v", err)
	}

	metadata := indicator.Metadata()
	if metadata.Identifier != core.QuotientTransform {
		t.Fatalf("Identifier = %v, want %v", metadata.Identifier, core.QuotientTransform)
	}
	if metadata.Mnemonic != "quotr(30, 0.85)" {
		t.Fatalf("Mnemonic = %q, want %q", metadata.Mnemonic, "quotr(30, 0.85)")
	}
	if metadata.Description != "Quotient Transform quotr(30, 0.85)" {
		t.Fatalf("Description = %q, want %q", metadata.Description, "Quotient Transform quotr(30, 0.85)")
	}
	if len(metadata.Outputs) != 1 {
		t.Fatalf("len(Outputs) = %d, want 1", len(metadata.Outputs))
	}
	if metadata.Outputs[0].Kind != int(Value) {
		t.Fatalf("Outputs[0].Kind = %d, want %d", metadata.Outputs[0].Kind, int(Value))
	}
	if metadata.Outputs[0].Shape != shape.Scalar {
		t.Fatalf("Outputs[0].Shape = %v, want %v", metadata.Outputs[0].Shape, shape.Scalar)
	}
	if metadata.Outputs[0].Mnemonic != "quotr(30, 0.85)" {
		t.Fatalf("Outputs[0].Mnemonic = %q, want %q", metadata.Outputs[0].Mnemonic, "quotr(30, 0.85)")
	}
	if metadata.Outputs[0].Description != "Quotient Transform quotr(30, 0.85)" {
		t.Fatalf("Outputs[0].Description = %q, want %q", metadata.Outputs[0].Description, "Quotient Transform quotr(30, 0.85)")
	}

	descriptor, found := core.DescriptorOf(core.QuotientTransform)
	if !found {
		t.Fatal("DescriptorOf(core.QuotientTransform) returned false")
	}
	if descriptor.Family != "John Ehlers" {
		t.Fatalf("Family = %q, want %q", descriptor.Family, "John Ehlers")
	}
	if descriptor.Adaptivity != core.Static {
		t.Fatalf("Adaptivity = %v, want %v", descriptor.Adaptivity, core.Static)
	}
	if descriptor.InputRequirement != core.ScalarInput {
		t.Fatalf("InputRequirement = %v, want %v", descriptor.InputRequirement, core.ScalarInput)
	}
	if descriptor.VolumeUsage != core.NoVolume {
		t.Fatalf("VolumeUsage = %v, want %v", descriptor.VolumeUsage, core.NoVolume)
	}
	if len(descriptor.Outputs) != 1 {
		t.Fatalf("len(descriptor.Outputs) = %d, want 1", len(descriptor.Outputs))
	}
	if descriptor.Outputs[0].Role != core.BoundedOscillator {
		t.Fatalf("Outputs[0].Role = %v, want %v", descriptor.Outputs[0].Role, core.BoundedOscillator)
	}
	if descriptor.Outputs[0].Pane != core.Own {
		t.Fatalf("Outputs[0].Pane = %v, want %v", descriptor.Outputs[0].Pane, core.Own)
	}
}

func TestQuotientTransformMnemonics(t *testing.T) {
	t.Parallel()

	negativeZero := math.Copysign(0.0, -1.0)
	tests := []struct {
		name     string
		params   Params
		expected string
	}{
		{
			name:     "defaults all zero components",
			params:   *DefaultParams(),
			expected: "quotr(30, 0.85)",
		},
		{
			name:     "negative zero k",
			params:   Params{LowpassPeriod: 30.0, K: negativeZero},
			expected: "quotr(30, 0)",
		},
		{
			name:     "fractional lowpass and negative k",
			params:   Params{LowpassPeriod: 30.5, K: -0.4},
			expected: "quotr(30.5, -0.4)",
		},
		{
			name:     "bar component only",
			params:   Params{LowpassPeriod: 30.0, K: 0.85, BarComponent: entities.BarMedianPrice},
			expected: "quotr(30, 0.85, hl/2)",
		},
		{
			name:     "quote component only",
			params:   Params{LowpassPeriod: 30.0, K: 0.85, QuoteComponent: entities.QuoteBidPrice},
			expected: "quotr(30, 0.85, b)",
		},
		{
			name:     "trade component only",
			params:   Params{LowpassPeriod: 30.0, K: 0.85, TradeComponent: entities.TradeVolume},
			expected: "quotr(30, 0.85, v)",
		},
		{
			name:     "bar and quote components",
			params:   Params{LowpassPeriod: 20.0, K: 0.4, BarComponent: entities.BarOpenPrice, QuoteComponent: entities.QuoteAskPrice},
			expected: "quotr(20, 0.4, o, a)",
		},
		{
			name:     "bar and trade components",
			params:   Params{LowpassPeriod: 20.0, K: 0.4, BarComponent: entities.BarTypicalPrice, TradeComponent: entities.TradeVolume},
			expected: "quotr(20, 0.4, hlc/3, v)",
		},
		{
			name:     "quote and trade components",
			params:   Params{LowpassPeriod: 20.0, K: 0.4, QuoteComponent: entities.QuoteWeightedPrice, TradeComponent: entities.TradeVolume},
			expected: "quotr(20, 0.4, (bbs+aas)/(bs+as), v)",
		},
		{
			name:     "all three components custom",
			params:   Params{LowpassPeriod: 10.0, K: -0.85, BarComponent: entities.BarAveragePrice, QuoteComponent: entities.QuoteAskPrice, TradeComponent: entities.TradeVolume},
			expected: "quotr(10, -0.85, ohlc/4, a, v)",
		},
	}

	for _, tc := range tests {
		caseCopy := tc
		t.Run(caseCopy.name, func(t *testing.T) {
			t.Parallel()
			actual := caseCopy.params.Mnemonic()
			if actual != caseCopy.expected {
				t.Fatalf("Mnemonic() = %q, want %q", actual, caseCopy.expected)
			}
		})
	}
}

func TestQuotientTransformParameterValidation(t *testing.T) {
	t.Parallel()

	zeroKIndicator, err := NewQuotientTransform(&Params{LowpassPeriod: 30.0, K: 0.0})
	if err != nil {
		t.Fatalf("NewQuotientTransform(K=0) failed: %v", err)
	}
	if zeroKIndicator.K() != 0.0 {
		t.Fatalf("K() = %v, want 0.0 (explicit zero must not be overwritten)", zeroKIndicator.K())
	}

	invalidCases := []Params{
		{LowpassPeriod: 0.0, K: 0.85},
		{LowpassPeriod: 1.999999, K: 0.85},
		{LowpassPeriod: -30.0, K: 0.85},
		{LowpassPeriod: math.NaN(), K: 0.85},
		{LowpassPeriod: math.Inf(1), K: 0.85},
		{LowpassPeriod: 30.0, K: -1.0},
		{LowpassPeriod: 30.0, K: 1.0},
		{LowpassPeriod: 30.0, K: -1.2},
		{LowpassPeriod: 30.0, K: 1.2},
		{LowpassPeriod: 30.0, K: math.NaN()},
		{LowpassPeriod: 30.0, K: math.Inf(1)},
		{LowpassPeriod: 30.0, K: math.Inf(-1)},
		{LowpassPeriod: 30.0, K: 0.85, BarComponent: entities.BarComponent(99)},
		{LowpassPeriod: 30.0, K: 0.85, QuoteComponent: entities.QuoteComponent(99)},
		{LowpassPeriod: 30.0, K: 0.85, TradeComponent: entities.TradeComponent(99)},
	}

	for caseNumber, invalidParams := range invalidCases {
		if _, err := NewQuotientTransform(&invalidParams); err == nil {
			t.Errorf("case %d (%+v): expected error, got nil", caseNumber, invalidParams)
		}
	}
}

func TestApplyQuotientTransformHelper(t *testing.T) {
	t.Parallel()

	for _, kValue := range []float64{-0.999, -0.85, -0.4, 0.0, 0.4, 0.85, 0.999} {
		atNegOne, err := ApplyQuotientTransform(-1.0, kValue)
		if err != nil || math.Abs(atNegOne-(-1.0)) > exactTolerance {
			t.Fatalf("ApplyQuotientTransform(-1, %v) = (%v, %v), want -1", kValue, atNegOne, err)
		}
		atZero, err := ApplyQuotientTransform(0.0, kValue)
		if err != nil || math.Abs(atZero-kValue) > exactTolerance {
			t.Fatalf("ApplyQuotientTransform(0, %v) = (%v, %v), want %v", kValue, atZero, err, kValue)
		}
		atPosOne, err := ApplyQuotientTransform(1.0, kValue)
		if err != nil || math.Abs(atPosOne-1.0) > exactTolerance {
			t.Fatalf("ApplyQuotientTransform(1, %v) = (%v, %v), want 1", kValue, atPosOne, err)
		}
	}

	for _, xValue := range []float64{-1.0, -0.73, -0.25, 0.0, 0.37, 0.91, 1.0} {
		identity, err := ApplyQuotientTransform(xValue, 0.0)
		if err != nil || math.Abs(identity-xValue) > exactTolerance {
			t.Fatalf("ApplyQuotientTransform(%v, 0) = (%v, %v), want %v", xValue, identity, err, xValue)
		}
		posOut, err := ApplyQuotientTransform(xValue, 0.85)
		if err != nil {
			t.Fatalf("unexpected error: %v", err)
		}
		negOut, err := ApplyQuotientTransform(-xValue, -0.85)
		if err != nil {
			t.Fatalf("unexpected error: %v", err)
		}
		if math.Abs(negOut-(-posOut)) > exactTolerance {
			t.Fatalf("symmetry failed for x=%v: Q(-x;-k)=%.17g vs -Q(x;k)=%.17g", xValue, negOut, -posOut)
		}
	}

	nanOut, err := ApplyQuotientTransform(math.NaN(), 0.85)
	if err != nil || !math.IsNaN(nanOut) {
		t.Fatalf("ApplyQuotientTransform(NaN, 0.85) = (%v, %v), want (NaN, nil)", nanOut, err)
	}

	for _, badArgs := range [][2]float64{
		{-1.0001, 0.85},
		{1.0001, 0.85},
		{math.Inf(1), 0.85},
		{0.5, -1.0},
		{0.5, 1.0},
		{0.5, math.NaN()},
		{0.5, math.Inf(-1)},
	} {
		if _, err := ApplyQuotientTransform(badArgs[0], badArgs[1]); err == nil {
			t.Errorf("expected error for ApplyQuotientTransform(%v, %v)", badArgs[0], badArgs[1])
		}
	}
}

func TestQuotientTransformEntityRouting(t *testing.T) {
	t.Parallel()

	baseTime := time.Date(2026, time.January, 1, 0, 0, 0, 0, time.UTC)
	scalarIndicator, _ := NewQuotientTransformDefault()
	barCloseIndicator, _ := NewQuotientTransformDefault()
	barMedianIndicator, _ := NewQuotientTransform(&Params{
		LowpassPeriod: 30.0,
		K:             0.85,
		BarComponent:  entities.BarMedianPrice,
	})
	medianDirectIndicator, _ := NewQuotientTransformDefault()
	quoteMidIndicator, _ := NewQuotientTransformDefault()
	tradePriceIndicator, _ := NewQuotientTransformDefault()

	for barIndex := 0; barIndex < 60; barIndex++ {
		stamp := baseTime.Add(time.Duration(barIndex) * 24 * time.Hour)
		closePrice := testInput[barIndex]
		bar := entities.Bar{
			Time:   stamp,
			Open:   testOpen[barIndex],
			High:   testHigh[barIndex],
			Low:    testLow[barIndex],
			Close:  closePrice,
			Volume: 1000.0 + float64(barIndex),
		}
		quote := entities.Quote{
			Time:    stamp,
			Bid:     closePrice - 0.5,
			Ask:     closePrice + 0.5,
			BidSize: 10.0,
			AskSize: 10.0,
		}
		trade := entities.Trade{
			Time:   stamp,
			Price:  closePrice,
			Volume: 25.0,
		}

		scalarOutput := scalarIndicator.UpdateScalar(&entities.Scalar{Time: stamp, Value: closePrice})[0].(entities.Scalar).Value
		barCloseOutput := barCloseIndicator.UpdateBar(&bar)[0].(entities.Scalar).Value
		quoteMidOutput := quoteMidIndicator.UpdateQuote(&quote)[0].(entities.Scalar).Value
		tradePriceOutput := tradePriceIndicator.UpdateTrade(&trade)[0].(entities.Scalar).Value

		assertCloseOrNaN(t, scalarOutput, expectedLP30_K0_85[barIndex], fixtureTolerance, fmt.Sprintf("scalar[%d]", barIndex))
		assertCloseOrNaN(t, barCloseOutput, scalarOutput, exactTolerance, fmt.Sprintf("barClose[%d]", barIndex))
		assertCloseOrNaN(t, quoteMidOutput, scalarOutput, exactTolerance, fmt.Sprintf("quoteMid[%d]", barIndex))
		assertCloseOrNaN(t, tradePriceOutput, scalarOutput, exactTolerance, fmt.Sprintf("tradePrice[%d]", barIndex))

		barMedianOutput := barMedianIndicator.UpdateBar(&bar)[0].(entities.Scalar).Value
		medianDirectOutput := medianDirectIndicator.Update((testHigh[barIndex] + testLow[barIndex]) / 2.0)
		assertCloseOrNaN(t, barMedianOutput, medianDirectOutput, exactTolerance, fmt.Sprintf("barMedian[%d]", barIndex))
	}
}

func TestQuotientTransformNaNInfResetAndScaleInvariance(t *testing.T) {
	t.Parallel()

	cleanIndicator, _ := NewQuotientTransformDefault()
	noisyIndicator, _ := NewQuotientTransformDefault()
	scaledIndicator, _ := NewQuotientTransformDefault()

	for barIndex, price := range testInput[:80] {
		if barIndex == 2 || barIndex == 4 || barIndex == 17 || barIndex == 45 {
			beforeState := noisyIndicator.State()
			nanOut := noisyIndicator.Update(math.NaN())
			if !math.IsNaN(nanOut) {
				t.Fatalf("NaN input returned %v, want NaN", nanOut)
			}
			if noisyIndicator.State() != beforeState {
				t.Fatalf("NaN input mutated state: got %+v, want %+v", noisyIndicator.State(), beforeState)
			}
		}

		cleanValue := cleanIndicator.Update(price)
		noisyValue := noisyIndicator.Update(price)
		scaledValue := scaledIndicator.Update(price * 137.5)

		assertCloseOrNaN(t, noisyValue, cleanValue, exactTolerance, fmt.Sprintf("nanSkip[%d]", barIndex))
		assertCloseOrNaN(t, scaledValue, cleanValue, 1e-12, fmt.Sprintf("scale[%d]", barIndex))
	}

	stateBeforeInf := cleanIndicator.State()
	if _, err := cleanIndicator.TryUpdate(math.Inf(1)); err == nil {
		t.Fatal("TryUpdate(+Inf) expected error, got nil")
	}
	if cleanIndicator.State() != stateBeforeInf {
		t.Fatal("TryUpdate(+Inf) mutated state")
	}

	didPanic := false
	func() {
		defer func() {
			if recover() != nil {
				didPanic = true
			}
		}()
		_ = cleanIndicator.Update(math.Inf(-1))
	}()
	if !didPanic {
		t.Fatal("Update(-Inf) expected panic")
	}
	if cleanIndicator.State() != stateBeforeInf {
		t.Fatal("Update(-Inf) mutated state")
	}

	cleanIndicator.Reset()
	if cleanIndicator.IsPrimed() || cleanIndicator.SamplesSeen() != 0 || !math.IsNaN(cleanIndicator.Value()) {
		t.Fatal("Reset() did not restore initial unprimed state")
	}
	for barIndex, price := range testInput[:30] {
		replayed := cleanIndicator.Update(price)
		assertCloseOrNaN(t, replayed, expectedLP30_K0_85[barIndex], fixtureTolerance, fmt.Sprintf("reset[%d]", barIndex))
	}
}
