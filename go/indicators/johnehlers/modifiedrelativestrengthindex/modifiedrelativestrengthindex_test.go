package modifiedrelativestrengthindex

import (
	"math"
	"testing"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
	"zpano/indicators/core/outputs/shape"
)

func compare(t *testing.T, index int, actual, expected float64) {
	t.Helper()
	if math.IsNaN(expected) {
		if !math.IsNaN(actual) {
			t.Fatalf("sample %d: got %g, want NaN", index, actual)
		}
	} else if !isFinite(actual) || math.Abs(actual-expected) > 1e-13 {
		t.Fatalf("sample %d: got %.16g, want %.16g", index, actual, expected)
	}
}

func subject(t *testing.T, params *Params) *ModifiedRelativeStrengthIndex {
	t.Helper()
	indicator, err := NewModifiedRelativeStrengthIndex(params)
	if err != nil {
		t.Fatal(err)
	}
	return indicator
}

func TestReferenceSeries(t *testing.T) {
	t.Parallel()
	cases := []struct {
		length              int
		highpass, smoothing float64
		expected            []float64
	}{
		{10, 48, 10, expectedL10_HP48_LP10_VALUE},
		{1, 48, 10, expectedL1_HP48_LP10_VALUE},
		{2, 48, 10, expectedL2_HP48_LP10_VALUE},
		{5, 48, 10, expectedL5_HP48_LP10_VALUE},
		{14, 48, 10, expectedL14_HP48_LP10_VALUE},
		{20, 48, 10, expectedL20_HP48_LP10_VALUE},
		{40, 48, 10, expectedL40_HP48_LP10_VALUE},
		{10, 48, 10.5, expectedL10_HP48_LP10_5_VALUE},
		{10, 80, 20, expectedL10_HP80_LP20_VALUE},
		{5, 24, 6, expectedL5_HP24_LP6_VALUE},
		{250, 48, 10, expectedL250_HP48_LP10_VALUE},
		{251, 48, 10, expectedL251_HP48_LP10_VALUE},
	}
	for _, testCase := range cases {
		params := &Params{Length: testCase.length, HighpassPeriod: testCase.highpass, SmoothingPeriod: testCase.smoothing}
		t.Run(params.Mnemonic(), func(t *testing.T) {
			indicator := subject(t, params)
			if indicator.Parameters() != *params || indicator.WarmupBars() != testCase.length+1 {
				t.Fatal("unexpected configuration")
			}
			if len(testInput) != len(testCase.expected) {
				t.Fatal("mismatched fixture lengths")
			}
			for i, sample := range testInput {
				compare(t, i, indicator.Update(sample), testCase.expected[i])
				compare(t, i, indicator.Value(), testCase.expected[i])
				if indicator.SamplesSeen() != i+1 || indicator.IsPrimed() != (i >= indicator.WarmupBars()) {
					t.Fatalf("sample %d: unexpected accepted count or priming state", i)
				}
			}
		})
	}
}

func TestDenominatorGuardAndHeldOutputLags(t *testing.T) {
	t.Parallel()
	params := DefaultParams()
	params.Length = 1
	indicator := subject(t, params)
	compare(t, 0, indicator.Update(0), math.NaN())
	compare(t, 1, indicator.Update(1), math.NaN())
	state := indicator.State()
	if state.HighPass <= 0 || state.Filtered <= 0 || state.RawRatio != 1 || state.Value != 0 || state.SmoothingUpdated {
		t.Fatalf("unexpected first nonflat state: %+v", state)
	}
	if indicator.Update(2) <= 0 || !indicator.State().SmoothingUpdated {
		t.Fatal("expected the second consecutive nonflat window to update the smoother")
	}

	// Seed output feedback and feed an exactly flat roofing window.
	indicator.Reset()
	indicator.state = State{Denominator: 1, RawRatio: 0.6, Value: 0.4}
	indicator.olderValue = 0.3
	indicator.Update(0)
	state = indicator.State()
	if state.Denominator != 0 || state.RawRatio != 0.6 || state.Value != 0.4 ||
		state.SmoothingUpdated || indicator.olderValue != 0.4 {
		t.Fatalf("unexpected held state: %+v, older value %g", state, indicator.olderValue)
	}
}

func TestOvershootResetAndReplay(t *testing.T) {
	t.Parallel()
	params := DefaultParams()
	params.Length = 5
	indicator := subject(t, params)
	for range 2 {
		below, above := false, false
		for i, sample := range testInput {
			value := indicator.Update(sample)
			compare(t, i, value, expectedL5_HP48_LP10_VALUE[i])
			below = below || value < 0
			above = above || value > 1
		}
		if !below || !above {
			t.Fatal("expected unclipped overshoot at both ends")
		}
		indicator.Reset()
		if indicator.IsPrimed() || indicator.SamplesSeen() != 0 || !math.IsNaN(indicator.Value()) || indicator.State() != (State{}) {
			t.Fatal("reset must restore zero prehistory")
		}
	}
}

func TestMissingAndRejectedUpdatesLeaveStateIntact(t *testing.T) {
	t.Parallel()
	indicator, control := subject(t, nil), subject(t, nil)
	for i, sample := range testInput {
		if i == 0 || i == 9 || i == 15 {
			state, count, value := indicator.State(), indicator.SamplesSeen(), indicator.Value()
			compare(t, i, indicator.Update(math.NaN()), math.NaN())
			for _, invalid := range []float64{math.Inf(1), math.Inf(-1)} {
				if _, err := indicator.TryUpdate(invalid); err == nil {
					t.Fatal("accepted infinite sample")
				}
			}
			if indicator.State() != state || indicator.SamplesSeen() != count {
				t.Fatal("missing or rejected sample advanced state")
			}
			compare(t, i, indicator.Value(), value)
		}
		compare(t, i, indicator.Update(sample), control.Update(sample))
	}
	compare(t, len(testInput), indicator.Update(8e307), control.Update(8e307))
	state := indicator.State()
	if _, err := indicator.TryUpdate(-1.7e308); err == nil || indicator.State() != state {
		t.Fatal("overflow must be rejected before committing state")
	}
	compare(t, len(testInput)+1, indicator.Update(90), control.Update(90))
	if indicator.State() != control.State() {
		t.Fatal("overflow changed the accepted stream")
	}
}

func TestDownstreamOverflowDoesNotAdvanceRoof(t *testing.T) {
	t.Parallel()
	params := DefaultParams()
	params.Length = 2
	indicator, control := subject(t, params), subject(t, params)
	indicator.history[0], indicator.history[1] = -1e308, 1e308
	if _, err := indicator.TryUpdate(1); err == nil {
		t.Fatal("expected gain/loss accumulation to overflow")
	}
	if indicator.SamplesSeen() != 0 || indicator.history[0] != -1e308 || indicator.history[1] != 1e308 {
		t.Fatal("rejected sample advanced RSI history")
	}
	clear(indicator.history)
	indicator.Update(1)
	control.Update(1)
	if indicator.State() != control.State() {
		t.Fatal("rejected sample advanced roofing history")
	}
}

func TestEntityInputsPreserveTimestamps(t *testing.T) {
	t.Parallel()
	params := DefaultParams()
	params.BarComponent, params.QuoteComponent, params.TradeComponent = entities.BarOpenPrice, entities.QuoteBidPrice, entities.TradeVolume
	indicator := subject(t, params)
	updates := []func(time.Time, float64) core.Output{
		func(at time.Time, sample float64) core.Output {
			return indicator.UpdateScalar(&entities.Scalar{Time: at, Value: sample})
		},
		func(at time.Time, sample float64) core.Output {
			return indicator.UpdateBar(&entities.Bar{Time: at, Open: sample})
		},
		func(at time.Time, sample float64) core.Output {
			return indicator.UpdateQuote(&entities.Quote{Time: at, Bid: sample})
		},
		func(at time.Time, sample float64) core.Output {
			return indicator.UpdateTrade(&entities.Trade{Time: at, Volume: sample})
		},
	}
	for _, update := range updates {
		indicator.Reset()
		for i, sample := range testInput {
			at := time.Unix(int64(i), 0)
			output := update(at, sample)
			if len(output) != 1 {
				t.Fatalf("got %d outputs, want 1", len(output))
			}
			scalar, ok := output[0].(entities.Scalar)
			if !ok || !scalar.Time.Equal(at) {
				t.Fatalf("invalid scalar output for sample %d", i)
			}
			compare(t, i, scalar.Value, expectedL10_HP48_LP10_VALUE[i])
		}
	}
}

func TestMnemonicMetadata(t *testing.T) {
	t.Parallel()
	bar, quote, trade := entities.BarOpenPrice, entities.QuoteBidPrice, entities.TradeVolume
	for _, testCase := range []struct {
		bar    entities.BarComponent
		quote  entities.QuoteComponent
		trade  entities.TradeComponent
		suffix string
	}{
		{0, 0, 0, ""}, {bar, 0, 0, ", o"}, {0, quote, 0, ", b"}, {0, 0, trade, ", v"},
		{bar, quote, 0, ", o, b"}, {bar, 0, trade, ", o, v"}, {0, quote, trade, ", b, v"},
	} {
		params := &Params{Length: 10, HighpassPeriod: 48, SmoothingPeriod: 10.5, BarComponent: testCase.bar,
			QuoteComponent: testCase.quote, TradeComponent: testCase.trade}
		want := "modrsi(10, 48, 10.5" + testCase.suffix + ")"
		metadata := subject(t, params).Metadata()
		if metadata.Identifier != core.ModifiedRelativeStrengthIndex || metadata.Mnemonic != want ||
			metadata.Description != "Modified Relative Strength Index (MODRSI) "+want || len(metadata.Outputs) != 1 {
			t.Fatalf("unexpected metadata: %+v", metadata)
		}
		output := metadata.Outputs[0]
		if output.Shape != shape.Scalar || output.Kind != int(Value) || output.Mnemonic != want {
			t.Fatalf("unexpected output metadata: %+v", output)
		}
	}
}
