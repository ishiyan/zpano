package adaptivebandpassindicator

import (
	"math"
	"reflect"
	"testing"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
	"zpano/indicators/core/outputs/shape"
)

func testIndicator(t *testing.T, params *Params) *AdaptiveBandPassIndicator {
	t.Helper()
	indicator, err := NewAdaptiveBandPassIndicator(params)
	if err != nil {
		t.Fatal(err)
	}
	return indicator
}

func outputValues(result BandPassOutput) [4]float64 {
	return [4]float64{result.Signal, result.Trigger, result.DominantCycle, result.TunedPeriod}
}

func assertOutput(t *testing.T, i int, actual, expected [4]float64) {
	t.Helper()
	for j, value := range actual {
		target := expected[j]
		if math.IsNaN(target) {
			if !math.IsNaN(value) {
				t.Fatalf("bar %d output %d: got %g, want NaN", i, j, value)
			}
		} else if !isFinite(value) || math.Abs(value-target) > 1e-13*max(1, math.Abs(target)) {
			t.Fatalf("bar %d output %d: got %.17g, want %.17g", i, j, value, target)
		}
	}
}

func TestAdaptiveBandPassIndicatorReference(t *testing.T) {
	cases := []struct {
		params   Params
		expected [4][]float64
	}{
		{Params{MinPeriod: 10, MaxPeriod: 48, AveragingLength: 3, HighpassPeriod: 48, SmoothingPeriod: 10, Bandwidth: 0.3}, [4][]float64{
			expectedP010_P148_A3_HP48_LP10_B0_3_SIGNAL,
			expectedP010_P148_A3_HP48_LP10_B0_3_TRIGGER,
			expectedP010_P148_A3_HP48_LP10_B0_3_DOMINANT_CYCLE,
			expectedP010_P148_A3_HP48_LP10_B0_3_TUNED_PERIOD,
		}},
		{Params{MinPeriod: 10, MaxPeriod: 48, AveragingLength: 0, HighpassPeriod: 48, SmoothingPeriod: 10, Bandwidth: 0.3}, [4][]float64{
			expectedP010_P148_A0_HP48_LP10_B0_3_SIGNAL,
			expectedP010_P148_A0_HP48_LP10_B0_3_TRIGGER,
			expectedP010_P148_A0_HP48_LP10_B0_3_DOMINANT_CYCLE,
			expectedP010_P148_A0_HP48_LP10_B0_3_TUNED_PERIOD,
		}},
		{Params{MinPeriod: 10, MaxPeriod: 48, AveragingLength: 2, HighpassPeriod: 48, SmoothingPeriod: 10, Bandwidth: 0.3}, [4][]float64{
			expectedP010_P148_A2_HP48_LP10_B0_3_SIGNAL,
			expectedP010_P148_A2_HP48_LP10_B0_3_TRIGGER,
			expectedP010_P148_A2_HP48_LP10_B0_3_DOMINANT_CYCLE,
			expectedP010_P148_A2_HP48_LP10_B0_3_TUNED_PERIOD,
		}},
		{Params{MinPeriod: 10, MaxPeriod: 48, AveragingLength: 5, HighpassPeriod: 48, SmoothingPeriod: 10, Bandwidth: 0.3}, [4][]float64{
			expectedP010_P148_A5_HP48_LP10_B0_3_SIGNAL,
			expectedP010_P148_A5_HP48_LP10_B0_3_TRIGGER,
			expectedP010_P148_A5_HP48_LP10_B0_3_DOMINANT_CYCLE,
			expectedP010_P148_A5_HP48_LP10_B0_3_TUNED_PERIOD,
		}},
		{Params{MinPeriod: 10, MaxPeriod: 48, AveragingLength: 3, HighpassPeriod: 48, SmoothingPeriod: 10, Bandwidth: 0.1}, [4][]float64{
			expectedP010_P148_A3_HP48_LP10_B0_1_SIGNAL,
			expectedP010_P148_A3_HP48_LP10_B0_1_TRIGGER,
			expectedP010_P148_A3_HP48_LP10_B0_1_DOMINANT_CYCLE,
			expectedP010_P148_A3_HP48_LP10_B0_1_TUNED_PERIOD,
		}},
		{Params{MinPeriod: 10, MaxPeriod: 48, AveragingLength: 3, HighpassPeriod: 48, SmoothingPeriod: 10, Bandwidth: 0.7}, [4][]float64{
			expectedP010_P148_A3_HP48_LP10_B0_7_SIGNAL,
			expectedP010_P148_A3_HP48_LP10_B0_7_TRIGGER,
			expectedP010_P148_A3_HP48_LP10_B0_7_DOMINANT_CYCLE,
			expectedP010_P148_A3_HP48_LP10_B0_7_TUNED_PERIOD,
		}},
		{Params{MinPeriod: 10, MaxPeriod: 48, AveragingLength: 3, HighpassPeriod: 48, SmoothingPeriod: 10.5, Bandwidth: 0.3}, [4][]float64{
			expectedP010_P148_A3_HP48_LP10_5_B0_3_SIGNAL,
			expectedP010_P148_A3_HP48_LP10_5_B0_3_TRIGGER,
			expectedP010_P148_A3_HP48_LP10_5_B0_3_DOMINANT_CYCLE,
			expectedP010_P148_A3_HP48_LP10_5_B0_3_TUNED_PERIOD,
		}},
		{Params{MinPeriod: 10, MaxPeriod: 48, AveragingLength: 3, HighpassPeriod: 80, SmoothingPeriod: 20, Bandwidth: 0.3}, [4][]float64{
			expectedP010_P148_A3_HP80_LP20_B0_3_SIGNAL,
			expectedP010_P148_A3_HP80_LP20_B0_3_TRIGGER,
			expectedP010_P148_A3_HP80_LP20_B0_3_DOMINANT_CYCLE,
			expectedP010_P148_A3_HP80_LP20_B0_3_TUNED_PERIOD,
		}},
		{Params{MinPeriod: 6, MaxPeriod: 24, AveragingLength: 3, HighpassPeriod: 24, SmoothingPeriod: 6, Bandwidth: 0.3}, [4][]float64{
			expectedP06_P124_A3_HP24_LP6_B0_3_SIGNAL,
			expectedP06_P124_A3_HP24_LP6_B0_3_TRIGGER,
			expectedP06_P124_A3_HP24_LP6_B0_3_DOMINANT_CYCLE,
			expectedP06_P124_A3_HP24_LP6_B0_3_TUNED_PERIOD,
		}},
		{Params{MinPeriod: 20, MaxPeriod: 20, AveragingLength: 3, HighpassPeriod: 48, SmoothingPeriod: 10, Bandwidth: 0.3}, [4][]float64{
			expectedP020_P120_A3_HP48_LP10_B0_3_SIGNAL,
			expectedP020_P120_A3_HP48_LP10_B0_3_TRIGGER,
			expectedP020_P120_A3_HP48_LP10_B0_3_DOMINANT_CYCLE,
			expectedP020_P120_A3_HP48_LP10_B0_3_TUNED_PERIOD,
		}},
		{Params{MinPeriod: 10, MaxPeriod: 48, AveragingLength: 204, HighpassPeriod: 48, SmoothingPeriod: 10, Bandwidth: 0.3}, [4][]float64{
			expectedP010_P148_A204_HP48_LP10_B0_3_SIGNAL,
			expectedP010_P148_A204_HP48_LP10_B0_3_TRIGGER,
			expectedP010_P148_A204_HP48_LP10_B0_3_DOMINANT_CYCLE,
			expectedP010_P148_A204_HP48_LP10_B0_3_TUNED_PERIOD,
		}},
		{Params{MinPeriod: 24, MaxPeriod: 60, AveragingLength: 3, HighpassPeriod: 60, SmoothingPeriod: 12, Bandwidth: 0.3}, [4][]float64{
			expectedP024_P160_A3_HP60_LP12_B0_3_SIGNAL,
			expectedP024_P160_A3_HP60_LP12_B0_3_TRIGGER,
			expectedP024_P160_A3_HP60_LP12_B0_3_DOMINANT_CYCLE,
			expectedP024_P160_A3_HP60_LP12_B0_3_TUNED_PERIOD,
		}},
	}
	for _, testCase := range cases {
		t.Run(testCase.params.Mnemonic(), func(t *testing.T) {
			indicator := testIndicator(t, &testCase.params)
			for i, sample := range testInput {
				var expected [4]float64
				for j, series := range testCase.expected {
					expected[j] = series[i]
				}
				result := indicator.Update(sample)
				assertOutput(t, i, outputValues(result), expected)
				if indicator.IsPrimed() == math.IsNaN(expected[0]) {
					t.Fatalf("incorrect priming at bar %d", i)
				}
				tuning := 0.9
				if indicator.IsPrimed() && result.TunedPeriod != tuning*result.DominantCycle {
					t.Fatalf("incorrect tuning at bar %d: %+v", i, result)
				}
			}
		})
	}
}

func TestAdaptiveBandPassIndicatorState(t *testing.T) {
	indicator := testIndicator(t, nil)
	initial := indicator.State()
	if indicator.WarmupBars() != 50 {
		t.Fatal("incorrect default warmup")
	}
	var previousFiltered, leadPeak float64
	var signals [3]float64
	for i, sample := range testInput {
		if i == 2 || i == 51 {
			published, state := indicator.Output(), indicator.State()
			nan := math.NaN()
			assertOutput(t, i, outputValues(indicator.Update(nan)), [4]float64{nan, nan, nan, nan})
			for _, bad := range []float64{math.Inf(1), -1e308} {
				if _, err := indicator.TryUpdate(bad); err == nil {
					t.Fatalf("accepted invalid sample %g", bad)
				}
			}
			assertOutput(t, i, outputValues(indicator.Output()), outputValues(published))
			if indicator.SamplesSeen() != i || !reflect.DeepEqual(indicator.State(), state) {
				t.Fatal("invalid input changed the committed state")
			}
		}

		result := indicator.Update(sample)
		assertOutput(t, i, outputValues(result), [4]float64{
			expectedP010_P148_A3_HP48_LP10_B0_3_SIGNAL[i],
			expectedP010_P148_A3_HP48_LP10_B0_3_TRIGGER[i],
			expectedP010_P148_A3_HP48_LP10_B0_3_DOMINANT_CYCLE[i],
			expectedP010_P148_A3_HP48_LP10_B0_3_TUNED_PERIOD[i],
		})
		state := indicator.State()
		if i < 2 && (state.BandPass != 0 || state.Signal != 0 || state.Cycle.Filtered == previousFiltered) {
			t.Fatalf("incorrect startup at bar %d", i)
		}
		if state.Trigger != 0.9*signals[0] {
			t.Fatalf("incorrect trigger at bar %d", i)
		}
		lead := 1.3 * (state.Signal + signals[0] - signals[1] - signals[2]) / 4
		leadPeak = max(0.93*leadPeak, math.Abs(lead))
		leadSignal := 0.0
		if leadPeak > 0 {
			leadSignal = 0.7 * lead / leadPeak
		}
		if state.Lead != lead || state.LeadPeak != leadPeak || state.LeadSignal != leadSignal {
			t.Fatalf("incorrect lead diagnostics at bar %d", i)
		}
		previousFiltered = state.Cycle.Filtered
		signals = [3]float64{state.Signal, signals[0], signals[1]}
	}
	indicator.Reset()
	if indicator.IsPrimed() || indicator.SamplesSeen() != 0 || !reflect.DeepEqual(indicator.State(), initial) {
		t.Fatal("reset did not restore initial state")
	}
	for range 51 {
		indicator.Update(0)
	}
	assertOutput(t, 50, outputValues(indicator.Output()), [4]float64{0, 0, 10, 9})
}

func TestAdaptiveBandPassIndicatorMetadataAndEntities(t *testing.T) {
	cases := []struct {
		bar    entities.BarComponent
		quote  entities.QuoteComponent
		trade  entities.TradeComponent
		suffix string
	}{
		{0, 0, 0, ""},
		{entities.BarOpenPrice, 0, 0, ", o"},
		{0, entities.QuoteBidPrice, 0, ", b"},
		{0, 0, entities.TradeVolume, ", v"},
		{entities.BarOpenPrice, entities.QuoteBidPrice, 0, ", o, b"},
		{entities.BarOpenPrice, 0, entities.TradeVolume, ", o, v"},
		{0, entities.QuoteBidPrice, entities.TradeVolume, ", b, v"},
	}
	for _, testCase := range cases {
		params := DefaultParams()
		params.SmoothingPeriod = 10.5
		params.BarComponent, params.QuoteComponent, params.TradeComponent = testCase.bar, testCase.quote, testCase.trade
		metadata := testIndicator(t, params).Metadata()
		arguments := "(10, 48, 3, 48, 10.5, 0.3" + testCase.suffix + ")"
		if metadata.Identifier != core.AdaptiveBandPassIndicator || len(metadata.Outputs) != 4 ||
			metadata.Mnemonic != "adabpi"+arguments {
			t.Fatalf("incorrect metadata: %+v", metadata)
		}
		for i, prefix := range []string{"adabpi", "adabpi-trig", "adabpi-dc", "adabpi-tp"} {
			output := metadata.Outputs[i]
			if output.Shape != shape.Scalar || output.Mnemonic != prefix+arguments || output.Kind != i+1 {
				t.Fatalf("incorrect output: %+v", output)
			}
		}
	}

	params := DefaultParams()
	params.BarComponent, params.QuoteComponent, params.TradeComponent =
		entities.BarOpenPrice, entities.QuoteBidPrice, entities.TradeVolume
	indicator, control := testIndicator(t, params), testIndicator(t, nil)
	stamp := time.Unix(123, 0)
	for i, sample := range testInput {
		var output core.Output
		selected := sample
		switch i % 4 {
		case 0:
			selected = testOpen[i]
			output = indicator.UpdateBar(&entities.Bar{Time: stamp, Open: selected, High: testHigh[i], Low: testLow[i], Close: sample})
		case 1:
			output = indicator.UpdateQuote(&entities.Quote{Time: stamp, Bid: sample, Ask: sample + 2})
		case 2:
			output = indicator.UpdateTrade(&entities.Trade{Time: stamp, Price: -sample, Volume: sample})
		default:
			output = indicator.UpdateScalar(&entities.Scalar{Time: stamp, Value: sample})
		}
		if len(output) != 4 {
			t.Fatalf("got %d outputs at bar %d, want 4", len(output), i)
		}
		var actual [4]float64
		for j, item := range output {
			scalar, ok := item.(entities.Scalar)
			if !ok || scalar.Time != stamp {
				t.Fatalf("incorrect entity at bar %d: %v", i, item)
			}
			actual[j] = scalar.Value
		}
		target := control.Update(selected)
		assertOutput(t, i, actual, outputValues(target))
	}
}
