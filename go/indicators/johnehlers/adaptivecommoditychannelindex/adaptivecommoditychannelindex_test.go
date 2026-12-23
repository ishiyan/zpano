package adaptivecommoditychannelindex

import (
	"math"
	"reflect"
	"testing"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
	"zpano/indicators/core/outputs/shape"
)

func testIndicator(t *testing.T, params *Params) *AdaptiveCommodityChannelIndex {
	t.Helper()
	indicator, err := NewAdaptiveCommodityChannelIndex(params)
	if err != nil {
		t.Fatal(err)
	}
	return indicator
}

func assertOutput(t *testing.T, index int, result AdaptiveOutput, expected [3]float64) {
	t.Helper()
	for i, actual := range [3]float64{result.Value, result.DominantCycle, result.LookbackLength} {
		target := expected[i]
		switch {
		case math.IsNaN(target):
			if !math.IsNaN(actual) {
				t.Fatalf("bar %d output %d: got %g, want NaN", index, i, actual)
			}
		case i == 2:
			if actual != target {
				t.Fatalf("bar %d lookback: got %g, want %g", index, actual, target)
			}
		default:
			if !isFinite(actual) || math.Abs(actual-target) > 1e-13*max(1, math.Abs(target)) {
				t.Fatalf("bar %d output %d: got %.17g, want %.17g", index, i, actual, target)
			}
		}
	}
}

func TestAdaptiveCommodityChannelIndexReference(t *testing.T) {
	cases := []struct {
		params   Params
		expected [3][]float64
	}{
		{Params{MinPeriod: 10, MaxPeriod: 48, AveragingLength: 3, HighpassPeriod: 48, SmoothingPeriod: 10},
			[3][]float64{expectedP010_P148_A3_HP48_LP10_VALUE, expectedP010_P148_A3_HP48_LP10_DOMINANT_CYCLE, expectedP010_P148_A3_HP48_LP10_LOOKBACK_LENGTH}},
		{Params{MinPeriod: 10, MaxPeriod: 48, AveragingLength: 0, HighpassPeriod: 48, SmoothingPeriod: 10},
			[3][]float64{expectedP010_P148_A0_HP48_LP10_VALUE, expectedP010_P148_A0_HP48_LP10_DOMINANT_CYCLE, expectedP010_P148_A0_HP48_LP10_LOOKBACK_LENGTH}},
		{Params{MinPeriod: 10, MaxPeriod: 48, AveragingLength: 2, HighpassPeriod: 48, SmoothingPeriod: 10},
			[3][]float64{expectedP010_P148_A2_HP48_LP10_VALUE, expectedP010_P148_A2_HP48_LP10_DOMINANT_CYCLE, expectedP010_P148_A2_HP48_LP10_LOOKBACK_LENGTH}},
		{Params{MinPeriod: 10, MaxPeriod: 48, AveragingLength: 5, HighpassPeriod: 48, SmoothingPeriod: 10},
			[3][]float64{expectedP010_P148_A5_HP48_LP10_VALUE, expectedP010_P148_A5_HP48_LP10_DOMINANT_CYCLE, expectedP010_P148_A5_HP48_LP10_LOOKBACK_LENGTH}},
		{Params{MinPeriod: 10, MaxPeriod: 48, AveragingLength: 20, HighpassPeriod: 48, SmoothingPeriod: 10},
			[3][]float64{expectedP010_P148_A20_HP48_LP10_VALUE, expectedP010_P148_A20_HP48_LP10_DOMINANT_CYCLE, expectedP010_P148_A20_HP48_LP10_LOOKBACK_LENGTH}},
		{Params{MinPeriod: 10, MaxPeriod: 48, AveragingLength: 100, HighpassPeriod: 48, SmoothingPeriod: 10},
			[3][]float64{expectedP010_P148_A100_HP48_LP10_VALUE, expectedP010_P148_A100_HP48_LP10_DOMINANT_CYCLE, expectedP010_P148_A100_HP48_LP10_LOOKBACK_LENGTH}},
		{Params{MinPeriod: 10, MaxPeriod: 48, AveragingLength: 3, HighpassPeriod: 48, SmoothingPeriod: 10.5},
			[3][]float64{expectedP010_P148_A3_HP48_LP10_5_VALUE, expectedP010_P148_A3_HP48_LP10_5_DOMINANT_CYCLE, expectedP010_P148_A3_HP48_LP10_5_LOOKBACK_LENGTH}},
		{Params{MinPeriod: 10, MaxPeriod: 48, AveragingLength: 3, HighpassPeriod: 80, SmoothingPeriod: 20},
			[3][]float64{expectedP010_P148_A3_HP80_LP20_VALUE, expectedP010_P148_A3_HP80_LP20_DOMINANT_CYCLE, expectedP010_P148_A3_HP80_LP20_LOOKBACK_LENGTH}},
		{Params{MinPeriod: 6, MaxPeriod: 24, AveragingLength: 3, HighpassPeriod: 24, SmoothingPeriod: 6},
			[3][]float64{expectedP06_P124_A3_HP24_LP6_VALUE, expectedP06_P124_A3_HP24_LP6_DOMINANT_CYCLE, expectedP06_P124_A3_HP24_LP6_LOOKBACK_LENGTH}},
		{Params{MinPeriod: 20, MaxPeriod: 20, AveragingLength: 3, HighpassPeriod: 48, SmoothingPeriod: 10},
			[3][]float64{expectedP020_P120_A3_HP48_LP10_VALUE, expectedP020_P120_A3_HP48_LP10_DOMINANT_CYCLE, expectedP020_P120_A3_HP48_LP10_LOOKBACK_LENGTH}},
		{Params{MinPeriod: 10, MaxPeriod: 48, AveragingLength: 204, HighpassPeriod: 48, SmoothingPeriod: 10},
			[3][]float64{expectedP010_P148_A204_HP48_LP10_VALUE, expectedP010_P148_A204_HP48_LP10_DOMINANT_CYCLE, expectedP010_P148_A204_HP48_LP10_LOOKBACK_LENGTH}},
		{Params{MinPeriod: 24, MaxPeriod: 60, AveragingLength: 3, HighpassPeriod: 60, SmoothingPeriod: 12},
			[3][]float64{expectedP024_P160_A3_HP60_LP12_VALUE, expectedP024_P160_A3_HP60_LP12_DOMINANT_CYCLE, expectedP024_P160_A3_HP60_LP12_LOOKBACK_LENGTH}},
	}
	for _, testCase := range cases {
		t.Run(testCase.params.Mnemonic(), func(t *testing.T) {
			indicator := testIndicator(t, &testCase.params)
			for i, sample := range testInput {
				expected := [3]float64{testCase.expected[0][i], testCase.expected[1][i], testCase.expected[2][i]}
				assertOutput(t, i, indicator.Update(sample), expected)
				if indicator.IsPrimed() == math.IsNaN(expected[0]) {
					t.Fatalf("incorrect priming at bar %d", i)
				}
			}
		})
	}
}

func TestAdaptiveCommodityChannelIndexState(t *testing.T) {
	indicator := testIndicator(t, nil)
	if indicator.WarmupBars() != 94 {
		t.Fatal("incorrect default warmup")
	}
	resetState := indicator.State()
	for range 2 {
		for i, sample := range testInput {
			before := indicator.Output()
			state := indicator.State()
			assertOutput(t, i, indicator.Update(math.NaN()), [3]float64{math.NaN(), math.NaN(), math.NaN()})
			for _, invalid := range []float64{math.Inf(1), -1e308} {
				if _, err := indicator.TryUpdate(invalid); err == nil {
					t.Fatalf("accepted invalid sample %g", invalid)
				}
			}
			assertOutput(t, i, indicator.Output(), [3]float64{before.Value, before.DominantCycle, before.LookbackLength})
			if indicator.SamplesSeen() != i || !reflect.DeepEqual(indicator.State(), state) {
				t.Fatal("invalid input advanced the observation count")
			}
			assertOutput(t, i, indicator.Update(sample), [3]float64{
				expectedP010_P148_A3_HP48_LP10_VALUE[i], expectedP010_P148_A3_HP48_LP10_DOMINANT_CYCLE[i],
				expectedP010_P148_A3_HP48_LP10_LOOKBACK_LENGTH[i],
			})
		}
		indicator.Reset()
		if !reflect.DeepEqual(indicator.State(), resetState) {
			t.Fatal("reset did not restore the initial diagnostics")
		}
	}
	for range indicator.WarmupBars() + 1 {
		indicator.Update(0)
	}
	assertOutput(t, 94, indicator.Output(), [3]float64{0, 10, 10})
}

func TestAdaptiveCommodityChannelIndexDiagnostics(t *testing.T) {
	indicator := testIndicator(t, nil)
	for range indicator.WarmupBars() + 1 {
		indicator.Update(0)
	}
	if indicator.State().Cycle.HasCycle {
		t.Fatal("identified a cycle in zero input")
	}
	indicator.Update(1)
	first := indicator.State()
	deviation := first.Cycle.Filtered - first.Mean
	if first.Mean != first.Cycle.Filtered/10 || first.RMS != math.Sqrt(deviation*deviation/10) ||
		first.RawRatio != deviation/(0.015*first.RMS) || first.Value != indicator.cycle.Smooth(first.RawRatio, 0, 0, 0) {
		t.Fatalf("first nonflat observation should smooth from zero: %+v", first)
	}
	indicator.Update(2)
	if indicator.State().Value <= 0 {
		t.Fatal("second observation did not advance the smoother")
	}
	for _, sample := range testInput {
		indicator.Update(sample)
	}
	state := indicator.State()
	if !state.Cycle.HasCycle || state.LookbackLength != int(indicator.Output().LookbackLength) {
		t.Fatal("diagnostics do not describe the latest adaptive estimate")
	}
	state.Cycle.Correlations[0] = 10
	state.Cycle.SmoothedPower[0] = -1
	state.Cycle.NormalizedPower[0] = -1
	current := indicator.State().Cycle
	if current.Correlations[0] == 10 || current.SmoothedPower[0] < 0 || current.NormalizedPower[0] < 0 {
		t.Fatal("snapshot modifies committed diagnostics")
	}
	if first.Cycle.SmoothedPower[0] != 0 {
		t.Fatal("later updates modified an earlier snapshot")
	}
}

func TestAdaptiveCommodityChannelIndexZeroRMS(t *testing.T) {
	indicator := testIndicator(t, nil)
	indicator.ratio = 0.75
	indicator.Update(0)

	state := indicator.State()
	if state.Denominator != 0 || state.RawRatio != 0.75 || state.Value != indicator.cycle.Smooth(0.75, 0.75, 0, 0) {
		t.Fatalf("incorrect output with zero RMS: %+v", state)
	}
}

func TestAdaptiveCommodityChannelIndexMetadataAndEntities(t *testing.T) {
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
		arguments := "(10, 48, 3, 48, 10.5" + testCase.suffix + ")"
		if metadata.Identifier != core.AdaptiveCommodityChannelIndex || len(metadata.Outputs) != 3 ||
			metadata.Mnemonic != "adacci"+arguments {
			t.Fatalf("incorrect metadata: %+v", metadata)
		}
		for i, prefix := range []string{"adacci", "adacci-dc", "adacci-lb"} {
			output := metadata.Outputs[i]
			if output.Shape != shape.Scalar || output.Mnemonic != prefix+arguments || output.Kind != int(Value)+i {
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
		if len(output) != 3 {
			t.Fatalf("got %d outputs at bar %d, want 3", len(output), i)
		}
		var actual [3]float64
		for j, item := range output {
			scalar, ok := item.(entities.Scalar)
			if !ok || scalar.Time != stamp {
				t.Fatalf("incorrect entity at bar %d: %v", i, item)
			}
			actual[j] = scalar.Value
		}
		target := control.Update(selected)
		assertOutput(t, i, AdaptiveOutput{actual[0], actual[1], actual[2]},
			[3]float64{target.Value, target.DominantCycle, target.LookbackLength})
	}
}
