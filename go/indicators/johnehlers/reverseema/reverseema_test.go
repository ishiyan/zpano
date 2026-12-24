package reverseema

import (
	"fmt"
	"math"
	"testing"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
	"zpano/indicators/core/outputs/shape"
)

func newSubject(t *testing.T, params *Params) *ReverseEma {
	t.Helper()
	subject, err := NewReverseEma(params)
	if err != nil {
		t.Fatal(err)
	}
	return subject
}

func TestReverseEmaReferenceCases(t *testing.T) {
	t.Parallel()
	for _, example := range []struct {
		alpha    float64
		expected []float64
	}{
		{0.001, expectedA0_001}, {0.005, expectedA0_005}, {0.01, expectedA0_01}, {0.02, expectedA0_02},
		{0.05, expectedA0_05}, {0.075, expectedA0_075}, {0.1, expectedA0_1}, {0.15, expectedA0_15},
		{0.2, expectedA0_2}, {0.3, expectedA0_3}, {0.5, expectedA0_5}, {0.8, expectedA0_8},
		{0.99, expectedA0_99}, {1, expectedA1},
	} {
		t.Run(fmt.Sprint(example.alpha), func(t *testing.T) {
			if len(testInput) != 252 || len(example.expected) != len(testInput) {
				t.Fatal("fixture must contain 252 input and output values")
			}
			subject := newSubject(t, &Params{Alpha: example.alpha})
			for i, sample := range testInput {
				actual, expected := subject.Update(sample), example.expected[i]
				if math.IsNaN(actual) != math.IsNaN(expected) || math.Abs(actual-expected) > 1e-13 {
					t.Fatalf("bar %d: got %.17g, want %.17g", i+1, actual, expected)
				}
				if subject.IsPrimed() != (i >= 8) {
					t.Fatalf("unexpected priming at bar %d", i+1)
				}
			}
		})
	}
}

func TestReverseEmaMissingAndInvalidSamplesAndReset(t *testing.T) {
	t.Parallel()
	subject, control := newSubject(t, nil), newSubject(t, nil)
	if subject.Alpha() != 0.1 || subject.WarmupBars() != 8 || subject.IsPrimed() || !math.IsNaN(subject.Value()) {
		t.Fatal("unexpected initial state")
	}
	for i, sample := range testInput {
		latest := subject.Value()
		if !math.IsNaN(subject.Update(math.NaN())) {
			t.Fatal("expected NaN for missing sample")
		}
		for _, invalid := range []float64{math.Inf(1), math.Inf(-1)} {
			if _, err := subject.TryUpdate(invalid); err == nil {
				t.Fatalf("accepted infinite sample %v", invalid)
			}
		}
		if current := subject.Value(); current != latest && !(math.IsNaN(current) && math.IsNaN(latest)) {
			t.Fatalf("missing or invalid sample changed the latest value at bar %d", i+1)
		}
		actual, expected := subject.Update(sample), control.Update(sample)
		if (i < 8 && !math.IsNaN(actual)) || (i >= 8 && actual != expected) {
			t.Fatalf("missing or invalid sample changed state at bar %d", i+1)
		}
	}
	subject.Reset()
	if subject.IsPrimed() || !math.IsNaN(subject.Value()) {
		t.Fatal("reset did not clear the stream")
	}
	for i, sample := range testInput[:9] {
		actual, expected := subject.Update(sample), expectedA0_1[i]
		if math.IsNaN(actual) != math.IsNaN(expected) || math.Abs(actual-expected) > 1e-13 {
			t.Fatalf("incorrect reset output at bar %d: got %v, want %v", i+1, actual, expected)
		}
	}
}

func TestReverseEmaAlphaDomainAndEightBarDifference(t *testing.T) {
	t.Parallel()
	for _, alpha := range []float64{0, -0.1, 1.001, math.NaN(), math.Inf(1), math.Inf(-1)} {
		if _, err := NewReverseEma(&Params{Alpha: alpha}); err == nil {
			t.Fatalf("accepted invalid alpha %v", alpha)
		}
	}
	if mnemonic := newSubject(t, &Params{Alpha: 1e-300}).Metadata().Mnemonic; mnemonic != "reema(1e-300)" {
		t.Fatalf("unexpected mnemonic %s", mnemonic)
	}
	subject := newSubject(t, &Params{Alpha: 1})
	for i, sample := range testInput {
		if actual := subject.Update(sample); i >= 8 && actual != sample-testInput[i-8] {
			t.Fatalf("bar %d: expected an exact eight-bar difference, got %v", i+1, actual)
		}
	}
}

func TestReverseEmaMnemonicsAndMetadata(t *testing.T) {
	t.Parallel()
	for _, example := range []struct {
		params   Params
		mnemonic string
	}{
		{*DefaultParams(), "reema(0.1)"},
		{Params{Alpha: 0.1, BarComponent: entities.BarOpenPrice}, "reema(0.1, o)"},
		{Params{Alpha: 0.1, QuoteComponent: entities.QuoteBidPrice}, "reema(0.1, b)"},
		{Params{Alpha: 0.1, TradeComponent: entities.TradeVolume}, "reema(0.1, v)"},
		{Params{0.1, entities.BarOpenPrice, entities.QuoteBidPrice, 0}, "reema(0.1, o, b)"},
		{Params{0.1, entities.BarOpenPrice, 0, entities.TradeVolume}, "reema(0.1, o, v)"},
		{Params{0.1, 0, entities.QuoteBidPrice, entities.TradeVolume}, "reema(0.1, b, v)"},
		{Params{1, entities.DefaultBarComponent, entities.DefaultQuoteComponent, entities.DefaultTradeComponent}, "reema(1)"},
	} {
		t.Run(example.mnemonic, func(t *testing.T) {
			metadata := newSubject(t, &example.params).Metadata()
			if metadata.Identifier != core.ReverseEma || metadata.Mnemonic != example.mnemonic ||
				metadata.Description != "Reverse EMA (REEMA) "+example.mnemonic {
				t.Fatalf("unexpected indicator metadata: %+v", metadata)
			}
			if len(metadata.Outputs) != 1 || metadata.Outputs[0].Shape != shape.Scalar ||
				metadata.Outputs[0].Kind != int(Value) || metadata.Outputs[0].Mnemonic != example.mnemonic {
				t.Fatalf("unexpected output metadata: %+v", metadata.Outputs)
			}
		})
	}
}

func TestReverseEmaTimestampedEntities(t *testing.T) {
	t.Parallel()
	timestamp := time.Date(2024, time.January, 2, 0, 0, 0, 0, time.UTC)
	bar := entities.Bar{Time: timestamp, Open: testOpen[0], High: testHigh[0], Low: testLow[0], Close: testInput[0]}
	quote := entities.Quote{Time: timestamp, Bid: 1, Ask: 3, BidSize: 4, AskSize: 5}
	trade := entities.Trade{Time: timestamp, Price: 2, Volume: 3}
	for _, example := range []struct {
		params  *Params
		samples [4]float64
	}{
		{nil, [4]float64{2, bar.Close, 2, 2}},
		{&Params{0.1, entities.BarOpenPrice, entities.QuoteBidPrice, entities.TradeVolume}, [4]float64{2, bar.Open, 1, 3}},
	} {
		subject, control := newSubject(t, example.params), newSubject(t, example.params)
		for _, sample := range testInput[:8] {
			subject.Update(sample)
			control.Update(sample)
		}
		outputs := []core.Output{
			subject.UpdateScalar(&entities.Scalar{Time: timestamp, Value: 2}),
			subject.UpdateBar(&bar), subject.UpdateQuote(&quote), subject.UpdateTrade(&trade),
		}
		for i, output := range outputs {
			if len(output) != 1 {
				t.Fatalf("expected one scalar, got %v", output)
			}
			scalar, ok := output[0].(entities.Scalar)
			if !ok || scalar.Time != timestamp || scalar.Value != control.Update(example.samples[i]) {
				t.Fatalf("unexpected timestamped scalar: %v", output)
			}
		}
	}
}
