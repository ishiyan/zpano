package inversefishercybercycle

import (
	"fmt"
	"math"
	"strings"
	"testing"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
	"zpano/indicators/core/outputs/shape"
)

func newSubject(t *testing.T, params *Params) *InverseFisherCyberCycle {
	t.Helper()
	subject, err := NewInverseFisherCyberCycle(params)
	if err != nil {
		t.Fatal(err)
	}
	return subject
}

func TestInverseFisherCyberCycleReferenceCases(t *testing.T) {
	t.Parallel()
	cases := []struct {
		alpha    float64
		expected []float64
	}{
		{0.001, expectedA0_001}, {0.005, expectedA0_005}, {0.01, expectedA0_01}, {0.03, expectedA0_03},
		{0.05, expectedA0_05}, {0.07, expectedA0_07}, {0.1, expectedA0_1}, {0.15, expectedA0_15},
		{0.25, expectedA0_25}, {0.5, expectedA0_5}, {0.9, expectedA0_9}, {1, expectedA1},
	}
	for _, c := range cases {
		t.Run(fmt.Sprint(c.alpha), func(t *testing.T) {
			if len(testInput) != 252 || len(c.expected) != len(testInput) {
				t.Fatal("fixture must contain 252 input and output values")
			}
			subject := newSubject(t, &Params{Alpha: c.alpha})
			if subject.IsPrimed() || subject.WarmupBars() != 0 || !math.IsNaN(subject.Value()) {
				t.Fatal("invalid initial state")
			}
			for i, price := range testInput {
				actual := subject.Update(price)
				if math.IsNaN(actual) || math.Abs(actual-c.expected[i]) > 1e-14 {
					t.Fatalf("bar %d: got %.17g, want %.17g", i+1, actual, c.expected[i])
				}
				if !subject.IsPrimed() || subject.Value() != actual {
					t.Fatalf("bar %d: latest value was not published", i+1)
				}
			}
		})
	}
}

func TestInverseFisherCyberCycleStartupNaNAndReset(t *testing.T) {
	t.Parallel()
	subject := newSubject(t, nil)
	if !math.IsNaN(subject.Update(math.NaN())) || subject.IsPrimed() {
		t.Fatal("NaN advanced the unprimed stream")
	}
	other := newSubject(t, &Params{Alpha: 1})
	var first [7]float64
	for i, price := range testInput[:6] {
		first[i] = subject.Update(price)
		if first[i] != other.Update(price) {
			t.Fatalf("seed at bar %d depends on alpha", i+1)
		}
	}
	if !math.IsNaN(subject.Update(math.NaN())) || subject.Value() != first[5] {
		t.Fatal("NaN changed the latest accepted value")
	}
	first[6] = subject.Update(testInput[6])
	if math.Abs(first[6]-expectedA0_07[6]) > 1e-14 || first[6] == other.Update(testInput[6]) {
		t.Fatal("bar seven did not start the recurrence")
	}
	subject.Reset()
	if subject.IsPrimed() || !math.IsNaN(subject.Value()) {
		t.Fatal("reset did not clear the stream")
	}
	for i, expected := range first {
		if actual := subject.Update(testInput[i]); actual != expected {
			t.Fatalf("reset changed bar %d: got %v, want %v", i+1, actual, expected)
		}
	}
}

func TestInverseFisherCyberCycleValidationAndAtomicity(t *testing.T) {
	t.Parallel()
	for _, alpha := range []float64{0, -0.01, 1.01, math.NaN(), math.Inf(1), 1e-300} {
		if _, err := NewInverseFisherCyberCycle(&Params{Alpha: alpha}); err == nil {
			t.Fatalf("accepted invalid alpha %v", alpha)
		}
	}
	for _, c := range []struct {
		first   float64
		message string
	}{{7e307, "smoother overflowed"}, {-7e307, "Cycle arithmetic overflowed"}} {
		subject, control := newSubject(t, nil), newSubject(t, nil)
		before := subject.Update(c.first)
		control.Update(c.first)
		if before != math.Copysign(1, c.first) {
			t.Fatalf("expected saturation for %v, got %v", c.first, before)
		}
		if _, err := subject.TryUpdate(7e307); err == nil || !strings.Contains(err.Error(), c.message) || subject.Value() != before {
			t.Fatalf("expected %q without a state change, got %v", c.message, err)
		}
		for _, invalid := range []float64{math.Inf(1), math.Inf(-1)} {
			if _, err := subject.TryUpdate(invalid); err == nil || subject.Value() != before {
				t.Fatalf("invalid sample %v was accepted or changed the latest value", invalid)
			}
		}
		if subject.Update(0) != control.Update(0) {
			t.Fatal("invalid sample changed the history")
		}
		subject.Reset()
		if subject.Update(4e-20) != 0 {
			t.Fatal("the inverse Fisher quotient should round to zero")
		}
	}
}

func TestInverseFisherCyberCycleMetadataAndMnemonics(t *testing.T) {
	t.Parallel()
	cases := []struct {
		params   Params
		mnemonic string
	}{
		{*DefaultParams(), "ifcc(0.07)"},
		{Params{Alpha: 0.07, BarComponent: entities.BarOpenPrice}, "ifcc(0.07, o)"},
		{Params{Alpha: 0.07, QuoteComponent: entities.QuoteBidPrice}, "ifcc(0.07, b)"},
		{Params{Alpha: 0.07, TradeComponent: entities.TradeVolume}, "ifcc(0.07, v)"},
		{Params{0.07, entities.BarOpenPrice, entities.QuoteBidPrice, 0}, "ifcc(0.07, o, b)"},
		{Params{0.07, entities.BarOpenPrice, 0, entities.TradeVolume}, "ifcc(0.07, o, v)"},
		{Params{0.07, 0, entities.QuoteBidPrice, entities.TradeVolume}, "ifcc(0.07, b, v)"},
		{Params{1, entities.DefaultBarComponent, entities.DefaultQuoteComponent, entities.DefaultTradeComponent}, "ifcc(1)"},
		{Params{1e-16, entities.BarAveragePrice, entities.QuoteWeightedPrice, entities.TradeVolume}, "ifcc(1e-16, ohlc/4, (bbs+aas)/(bs+as), v)"},
	}
	for _, c := range cases {
		t.Run(c.mnemonic, func(t *testing.T) {
			meta := newSubject(t, &c.params).Metadata()
			if meta.Identifier != core.InverseFisherCyberCycle || meta.Mnemonic != c.mnemonic ||
				meta.Description != "Inverse Fisher Cyber Cycle (IFCC) "+c.mnemonic {
				t.Fatalf("unexpected metadata: %+v", meta)
			}
			if len(meta.Outputs) != 1 || meta.Outputs[0].Shape != shape.Scalar ||
				meta.Outputs[0].Kind != int(Value) || meta.Outputs[0].Mnemonic != c.mnemonic {
				t.Fatalf("unexpected output metadata: %+v", meta.Outputs)
			}
		})
	}
}

func TestInverseFisherCyberCycleTimestampedEntities(t *testing.T) {
	t.Parallel()
	timestamp := time.Date(2024, time.January, 2, 0, 0, 0, 0, time.UTC)
	bar := entities.Bar{Time: timestamp, Open: testOpen[0] / 100, High: testHigh[0] / 100,
		Low: testLow[0] / 100, Close: testInput[0] / 100, Volume: 10}
	quote := entities.Quote{Time: timestamp, Bid: 1, Ask: 3, BidSize: 4, AskSize: 5}
	trade := entities.Trade{Time: timestamp, Price: 2, Volume: 3}
	for _, c := range []struct {
		params *Params
		prices [4]float64
	}{
		{nil, [4]float64{2, bar.Close, 2, 2}},
		{&Params{0.07, entities.BarOpenPrice, entities.QuoteBidPrice, entities.TradeVolume}, [4]float64{2, bar.Open, 1, 3}},
	} {
		subject, control := newSubject(t, c.params), newSubject(t, c.params)
		outputs := []core.Output{
			subject.UpdateScalar(&entities.Scalar{Time: timestamp, Value: 2}),
			subject.UpdateBar(&bar), subject.UpdateQuote(&quote), subject.UpdateTrade(&trade),
		}
		for i, output := range outputs {
			if len(output) != 1 {
				t.Fatalf("expected one scalar, got %v", output)
			}
			scalar, ok := output[0].(entities.Scalar)
			if !ok || scalar.Time != timestamp || scalar.Value != control.Update(c.prices[i]) {
				t.Fatalf("unexpected timestamped scalar: %v", output)
			}
		}
	}
}
