package directionalmovementhann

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

func newSubject(t *testing.T, params *Params) *DirectionalMovementHann {
	t.Helper()
	subject, err := NewDirectionalMovementHann(params)
	if err != nil {
		t.Fatal(err)
	}
	return subject
}

func TestDirectionalMovementHannReferenceCases(t *testing.T) {
	t.Parallel()
	const barCount = 252
	if len(testOpen) != barCount || len(testInput) != barCount || len(testHigh) != barCount || len(testLow) != barCount {
		t.Fatal("expected 252 aligned fixture bars")
	}
	cases := []struct {
		length   int
		expected []float64
	}{
		{1, expectedL1}, {2, expectedL2}, {3, expectedL3}, {5, expectedL5}, {8, expectedL8}, {10, expectedL10},
		{14, expectedL14}, {20, expectedL20}, {30, expectedL30}, {126, expectedL126}, {251, expectedL251}, {252, expectedL252},
	}
	for _, c := range cases {
		t.Run(fmt.Sprint(c.length), func(t *testing.T) {
			subject := newSubject(t, &Params{Length: c.length})
			if len(c.expected) != barCount || subject.WarmupBars() != c.length || subject.IsPrimed() || !math.IsNaN(subject.Value()) {
				t.Fatal("unexpected fixture length or initial state")
			}
			for i, target := range c.expected {
				timestamp := time.Unix(int64(i), 0)
				bar := entities.Bar{Time: timestamp, Open: testOpen[i], High: testHigh[i], Low: testLow[i], Close: testInput[i]}
				output := subject.UpdateBar(&bar)[0].(entities.Scalar)
				if !output.Time.Equal(timestamp) || subject.IsPrimed() != (i >= c.length) || math.IsNaN(target) != (i < c.length) {
					t.Fatalf("bar %d: invalid timestamp or priming", i)
				}
				if i < c.length {
					if !math.IsNaN(output.Value) || !math.IsNaN(subject.Value()) {
						t.Fatalf("bar %d: expected NaN, got %g", i, output.Value)
					}
				} else if math.IsNaN(output.Value) || math.Abs(output.Value-target) > 1e-14 || output.Value != subject.Value() {
					t.Fatalf("bar %d: got %.17g, want %.17g", i, output.Value, target)
				}
			}
			if c.length == barCount && (!isFinite(subject.Update(testHigh[barCount-1], testLow[barCount-1])) || !subject.IsPrimed()) {
				t.Fatal("length 252 should prime on the 253rd bar")
			}
		})
	}
}

func TestDirectionalMovementHannMovementSelectionAndReset(t *testing.T) {
	t.Parallel()
	subject := newSubject(t, &Params{Length: 1})
	for range 2 {
		if subject.IsPrimed() || !math.IsNaN(subject.Update(10, 8)) {
			t.Fatal("first bar should establish previous prices only")
		}
		for _, c := range []struct {
			high, low, expected float64
		}{{13, 6, 3}, {14, 5, 0}, {13, 6, 0}, {14, 3, -3}} {
			if actual := subject.Update(c.high, c.low); actual != c.expected {
				t.Fatalf("update(%g, %g): got %g, want %g", c.high, c.low, actual, c.expected)
			}
		}
		expected := DirectionalMovementHannState{UpperMove: 1, LowerMove: 3, MinusDM: 3, EMA: -3, DMH: -3}
		if subject.State() != expected {
			t.Fatalf("got state %+v, want %+v", subject.State(), expected)
		}
		subject.Reset()
		if subject.State().EMA != 0 || !math.IsNaN(subject.Value()) {
			t.Fatal("reset did not restore startup state")
		}
	}
}

func TestDirectionalMovementHannSkippedAndInvalidUpdates(t *testing.T) {
	t.Parallel()
	subject := newSubject(t, &Params{Length: 1})
	if !math.IsNaN(subject.Update(math.NaN(), 0)) || !math.IsNaN(subject.Update(0, 0)) || subject.Update(1, 0) != 1 {
		t.Fatal("NaN advanced the unprimed stream")
	}
	before := subject.State()
	if !math.IsNaN(subject.Update(0, math.NaN())) || subject.State() != before {
		t.Fatal("NaN changed an accepted value")
	}
	for _, prices := range [][2]float64{{math.Inf(1), 0}, {0, math.Inf(-1)}, {1, 2}, {1e308, 0}} {
		if _, err := subject.TryUpdate(prices[0], prices[1]); err == nil || subject.State() != before {
			t.Fatalf("invalid prices %v were accepted or changed state", prices)
		}
	}
	if subject.Update(2, 0) != 1 {
		t.Fatal("rejected updates changed previous prices")
	}
	subject.Reset()
	subject.Update(-1e308, -1e308)
	if _, err := subject.TryUpdate(1e308, 1e308); err == nil || !strings.Contains(err.Error(), "differences overflowed") {
		t.Fatalf("expected difference overflow, got %v", err)
	}
	if subject.IsPrimed() || subject.Update(-1e308, -1e308) != 0 {
		t.Fatal("difference overflow advanced the unprimed stream")
	}
}

func TestDirectionalMovementHannEntityAdapters(t *testing.T) {
	t.Parallel()
	timestamp := time.Unix(123, 0)
	subject := newSubject(t, &Params{Length: 1})
	assertOutput := func(output core.Output, expected float64) {
		t.Helper()
		if len(output) != 1 {
			t.Fatalf("got %d outputs, want 1", len(output))
		}
		scalar, ok := output[0].(entities.Scalar)
		if !ok || !scalar.Time.Equal(timestamp) || scalar.Value != expected {
			t.Fatalf("got %+v, want scalar %g at %v", output[0], expected, timestamp)
		}
	}
	subject.UpdateBar(&entities.Bar{High: 10, Low: 8})
	assertOutput(subject.UpdateBar(&entities.Bar{Time: timestamp, High: 13, Low: 6}), 3)
	subject.Reset()
	subject.UpdateQuote(&entities.Quote{Ask: 10, Bid: 8})
	assertOutput(subject.UpdateQuote(&entities.Quote{Time: timestamp, Ask: 13, Bid: 6}), 3)
	subject.Reset()
	subject.UpdateScalar(&entities.Scalar{Value: 10})
	assertOutput(subject.UpdateScalar(&entities.Scalar{Time: timestamp, Value: 13}), 3)
	subject.Reset()
	subject.UpdateTrade(&entities.Trade{Price: 10})
	assertOutput(subject.UpdateTrade(&entities.Trade{Time: timestamp, Price: 7}), -3)
}

func TestDirectionalMovementHannMetadata(t *testing.T) {
	t.Parallel()
	for _, c := range []struct {
		params   *Params
		length   int
		mnemonic string
	}{{nil, 14, "dmh(14)"}, {&Params{Length: 1}, 1, "dmh(1)"}} {
		subject := newSubject(t, c.params)
		meta := subject.Metadata()
		if subject.Length() != c.length || meta.Identifier != core.DirectionalMovementHann || meta.Mnemonic != c.mnemonic ||
			meta.Description != "Directional Movement using Hann Windowing (DMH) "+c.mnemonic || len(meta.Outputs) != 1 {
			t.Fatalf("unexpected metadata: %+v", meta)
		}
		output := meta.Outputs[0]
		if output.Mnemonic != c.mnemonic || output.Shape != shape.Scalar || output.Kind != int(Value) {
			t.Fatalf("unexpected metadata output: %+v", output)
		}
	}
}
