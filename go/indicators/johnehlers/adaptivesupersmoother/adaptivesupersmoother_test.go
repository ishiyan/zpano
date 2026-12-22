//nolint:testpackage
package adaptivesupersmoother

import (
	"fmt"
	"math"
	"testing"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
	"zpano/indicators/core/outputs/shape"
)

func values(output AdaptiveSuperSmootherResult) [4]float64 {
	return [4]float64{output.SS, output.FixedSS, output.Osc, output.Period}
}

func checkValues(t *testing.T, index int, actual, expected, tolerances [4]float64) {
	t.Helper()

	for i, value := range actual {
		reference := expected[i]
		if math.IsNaN(reference) {
			if !math.IsNaN(value) {
				t.Fatalf("sample %d output %d = %.17g, want NaN", index, i, value)
			}
		} else if !isFinite(value) || math.Abs(value-reference) > tolerances[i] {
			t.Fatalf("sample %d output %d = %.17g, want %.17g (absolute error %.4g)", index, i, value, reference, math.Abs(value-reference))
		}
	}
}

func newIndicator(t *testing.T, params *Params) *AdaptiveSuperSmoother {
	t.Helper()

	indicator, err := NewAdaptiveSuperSmoother(params)
	if err != nil {
		t.Fatal(err)
	}

	return indicator
}

func TestAdaptiveSuperSmootherReferenceGrid(t *testing.T) {
	cases := []struct {
		period0   float64
		rmsLength int
		expected  [4][]float64
	}{
		{20, 81, [4][]float64{expectedP20_R81_SS, expectedP20_R81_FIXED, expectedP20_R81_OSC, expectedP20_R81_PERIOD}},
		{10, 81, [4][]float64{expectedP10_R81_SS, expectedP10_R81_FIXED, expectedP10_R81_OSC, expectedP10_R81_PERIOD}},
		{12, 81, [4][]float64{expectedP12_R81_SS, expectedP12_R81_FIXED, expectedP12_R81_OSC, expectedP12_R81_PERIOD}},
		{4, 81, [4][]float64{expectedP4_R81_SS, expectedP4_R81_FIXED, expectedP4_R81_OSC, expectedP4_R81_PERIOD}},
		{2, 81, [4][]float64{expectedP2_R81_SS, expectedP2_R81_FIXED, expectedP2_R81_OSC, expectedP2_R81_PERIOD}},
		{30, 81, [4][]float64{expectedP30_R81_SS, expectedP30_R81_FIXED, expectedP30_R81_OSC, expectedP30_R81_PERIOD}},
		{40, 81, [4][]float64{expectedP40_R81_SS, expectedP40_R81_FIXED, expectedP40_R81_OSC, expectedP40_R81_PERIOD}},
		{60, 81, [4][]float64{expectedP60_R81_SS, expectedP60_R81_FIXED, expectedP60_R81_OSC, expectedP60_R81_PERIOD}},
		{20, 2, [4][]float64{expectedP20_R2_SS, expectedP20_R2_FIXED, expectedP20_R2_OSC, expectedP20_R2_PERIOD}},
		{20, 10, [4][]float64{expectedP20_R10_SS, expectedP20_R10_FIXED, expectedP20_R10_OSC, expectedP20_R10_PERIOD}},
		{20, 20, [4][]float64{expectedP20_R20_SS, expectedP20_R20_FIXED, expectedP20_R20_OSC, expectedP20_R20_PERIOD}},
		{20, 50, [4][]float64{expectedP20_R50_SS, expectedP20_R50_FIXED, expectedP20_R50_OSC, expectedP20_R50_PERIOD}},
		{20, 120, [4][]float64{expectedP20_R120_SS, expectedP20_R120_FIXED, expectedP20_R120_OSC, expectedP20_R120_PERIOD}},
		{14, 20, [4][]float64{expectedP14_R20_SS, expectedP14_R20_FIXED, expectedP14_R20_OSC, expectedP14_R20_PERIOD}},
		{12.5, 81, [4][]float64{expectedP12_5_R81_SS, expectedP12_5_R81_FIXED, expectedP12_5_R81_OSC, expectedP12_5_R81_PERIOD}},
		{20, 251, [4][]float64{expectedP20_R251_SS, expectedP20_R251_FIXED, expectedP20_R251_OSC, expectedP20_R251_PERIOD}},
	}
	tolerances := [4]float64{1e-9, 1e-12, 1e-9, 2e-8}
	for _, test := range cases {
		t.Run(fmt.Sprintf("%g/%d", test.period0, test.rmsLength), func(t *testing.T) {
			indicator := newIndicator(t, &Params{Period0: test.period0, RmsLength: test.rmsLength})
			for _, series := range test.expected {
				if len(series) != len(testInput) {
					t.Fatalf("fixture length = %d, want %d", len(series), len(testInput))
				}
			}
			if indicator.WarmupBars() != test.rmsLength {
				t.Fatal("incorrect warmup length")
			}
			for i, sample := range testInput {
				result := indicator.Update(sample)
				want := [4]float64{test.expected[0][i], test.expected[1][i], test.expected[2][i], test.expected[3][i]}
				checkValues(t, i, values(result), want, tolerances)
				if indicator.IsPrimed() != (i >= test.rmsLength) {
					t.Fatalf("wrong priming at sample %d", i)
				}
				if (i == test.rmsLength || test.period0 == 2 && i > test.rmsLength) &&
					(result.SS != result.FixedSS || result.Osc != 0) {
					t.Fatalf("sample %d: the adaptive and fixed lines should coincide", i)
				}
				if test.period0 == 2 && i >= test.rmsLength && result.Period != 2 {
					t.Fatalf("sample %d: period = %g, want 2", i, result.Period)
				}
			}
		})
	}
}

func TestAdaptiveSuperSmootherChronologicalReference(t *testing.T) {
	const period0, rmsLength = 60.0, 81
	indicator := newIndicator(t, &Params{Period0: period0, RmsLength: rmsLength})
	adaptive := make([]float64, len(testInput))
	fixed := make([]float64, len(testInput))
	differences := make([]float64, len(testInput))
	nextPeriod, normalizedRoc := period0, 0.0

	smoother := func(history []float64, i int, period float64) float64 {
		if i < 3 {
			return testInput[i]
		}
		coefficients := computeCoefficients(period)
		inputTerm := float64(coefficients.a0 * float64(testInput[i]+testInput[i-1]))
		firstTerm := float64(coefficients.c1 * history[i-1])
		secondTerm := float64(coefficients.c2 * history[i-2])

		return float64(inputTerm+firstTerm) - secondTerm
	}

	for i, sample := range testInput {
		adaptive[i] = smoother(adaptive, i, nextPeriod)
		fixed[i] = smoother(fixed, i, period0)
		if i > 0 {
			differences[i] = adaptive[i] - adaptive[i-1]
		}
		actual := indicator.Update(sample)
		if i < rmsLength {
			continue
		}

		sumSquared := 0.0
		for j := i; j > i-rmsLength; j-- {
			sumSquared += float64(differences[j] * differences[j])
		}
		rms := math.Sqrt(sumSquared / rmsLength)
		if rms != 0.0 {
			normalizedRoc = min(math.Abs(differences[i]/rms), 2.0)
		}
		factor := 1.0 - float64(0.5*normalizedRoc)
		nextPeriod = max(float64(period0*factor)*factor, 2.0)
		want := [4]float64{adaptive[i], fixed[i], adaptive[i] - fixed[i], nextPeriod}
		checkValues(t, i, values(actual), want, [4]float64{1e-13, 1e-13, 1e-13, 1e-13})
	}
}

func TestAdaptiveSuperSmootherState(t *testing.T) {
	indicator := newIndicator(t, &Params{Period0: 20, RmsLength: 1})
	checkValues(t, 0, values(indicator.Update(100)), values(unavailableOutput()), [4]float64{})
	checkValues(t, 0, values(indicator.Update(math.NaN())), values(unavailableOutput()), [4]float64{})
	for _, sample := range []float64{math.Inf(1), math.Inf(-1), 1e200} {
		if _, err := indicator.TryUpdate(sample); err == nil || indicator.IsPrimed() {
			t.Fatalf("should reject %g without advancing", sample)
		}
	}
	want := [4]float64{110, 110, 0, 5}
	checkValues(t, 1, values(indicator.Update(110)), want, [4]float64{})
	checkValues(t, 2, values(indicator.Update(110)), want, [4]float64{})
	result := indicator.Update(120)
	if result.SS == result.FixedSS {
		t.Fatal("the tuned period should drive the next recursive sample")
	}
	indicator.Update(math.NaN())
	if result != indicator.LastOutput() ||
		values(result) != [4]float64{indicator.SSValue(), indicator.FixedSSValue(), indicator.OscValue(), indicator.PeriodValue()} {
		t.Fatal("latest published outputs changed")
	}
	indicator.Reset()
	if indicator.IsPrimed() {
		t.Fatal("reset failed to restart warmup")
	}
	checkValues(t, 0, values(indicator.LastOutput()), values(unavailableOutput()), [4]float64{})
	checkValues(t, 0, values(indicator.Update(100)), values(unavailableOutput()), [4]float64{})
	checkValues(t, 1, values(indicator.Update(110)), want, [4]float64{})

	warmingUp := newIndicator(t, &Params{Period0: 20, RmsLength: 3})
	warmingUp.Update(0)
	warmingUp.Update(1e154)
	if _, err := warmingUp.TryUpdate(0); err == nil || warmingUp.IsPrimed() {
		t.Fatal("overflowing partial RMS window should be rejected")
	}
	warmingUp.Update(1e154)
	if result := warmingUp.Update(1e154); !warmingUp.IsPrimed() || !isFinite(result.Period) {
		t.Fatal("the RMS window did not recover")
	}
}

func TestAdaptiveSuperSmootherLimits(t *testing.T) {
	tiny := newIndicator(t, &Params{Period0: math.SmallestNonzeroFloat64, RmsLength: 1})
	for _, sample := range []float64{10, 12, 14} {
		tiny.Update(sample)
	}
	result := tiny.Update(16)
	if result.FixedSS != 15 || result.Period != 2 || !isFinite(result.SS) {
		t.Fatalf("unexpected result for subnormal base period: %+v", result)
	}

	longWindow := newIndicator(t, &Params{Period0: 20, RmsLength: len(testInput)})
	for i, sample := range testInput {
		checkValues(t, i, values(longWindow.Update(sample)), values(unavailableOutput()), [4]float64{})
	}
	if longWindow.IsPrimed() {
		t.Fatal("window should still be unprimed")
	}
}

func TestAdaptiveSuperSmootherComponentsAndMetadata(t *testing.T) {
	if got := DefaultParams().Mnemonic(); got != "adasus(20, 81)" {
		t.Fatalf("default mnemonic = %q", got)
	}

	for _, test := range []struct {
		bar    entities.BarComponent
		quote  entities.QuoteComponent
		trade  entities.TradeComponent
		suffix string
	}{
		{0, 0, 0, ""},
		{entities.DefaultBarComponent, entities.DefaultQuoteComponent, entities.DefaultTradeComponent, ""},
		{entities.BarOpenPrice, 0, 0, ", o"},
		{0, entities.QuoteBidPrice, 0, ", b"},
		{0, 0, entities.TradeVolume, ", v"},
		{entities.BarOpenPrice, entities.QuoteBidPrice, 0, ", o, b"},
		{entities.BarOpenPrice, 0, entities.TradeVolume, ", o, v"},
		{0, entities.QuoteBidPrice, entities.TradeVolume, ", b, v"},
	} {
		params := Params{12.5, 2, test.bar, test.quote, test.trade}
		if got, want := params.Mnemonic(), "adasus(12.5, 2"+test.suffix+")"; got != want {
			t.Errorf("mnemonic = %q, want %q", got, want)
		}
	}

	entity := newIndicator(t, &Params{12.5, 1, entities.BarOpenPrice, entities.QuoteBidPrice, entities.TradeVolume})
	metadata := entity.Metadata()
	if metadata.Identifier != core.AdaptiveSuperSmoother || len(metadata.Outputs) != 4 {
		t.Fatalf("incorrect metadata: %+v", metadata)
	}
	for i, prefix := range [4]string{"adasus", "adasus-fixed", "adasus-osc", "adasus-period"} {
		output := metadata.Outputs[i]
		if output.Kind != int(SS)+i || output.Shape != shape.Scalar ||
			output.Mnemonic != prefix+"(12.5, 1, o, b, v)" {
			t.Errorf("output %d metadata = %+v", i, output)
		}
	}

	timestamp := time.Date(2026, time.September, 1, 0, 0, 0, 0, time.UTC)
	numeric := newIndicator(t, &Params{Period0: 12.5, RmsLength: 1})
	outputs := []core.Output{
		entity.UpdateScalar(&entities.Scalar{Time: timestamp, Value: 10}),
		entity.UpdateBar(&entities.Bar{Time: timestamp, Open: testOpen[1], High: testHigh[1], Low: testLow[1], Close: testInput[1]}),
		entity.UpdateQuote(&entities.Quote{Time: timestamp, Bid: 14, Ask: 24}),
		entity.UpdateTrade(&entities.Trade{Time: timestamp, Price: 35, Volume: 23}),
	}
	for i, sample := range []float64{10, testOpen[1], 14, 23} {
		output := outputs[i]
		if len(output) != 4 {
			t.Fatalf("got %d outputs, want 4", len(output))
		}
		var wrapped [4]float64
		for j, value := range output {
			scalar, ok := value.(entities.Scalar)
			if !ok || scalar.Time != timestamp {
				t.Fatalf("expected timestamped scalar, got %v", value)
			}
			wrapped[j] = scalar.Value
		}
		checkValues(t, i, wrapped, values(numeric.Update(sample)), [4]float64{})
	}
}
