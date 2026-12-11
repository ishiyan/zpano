package amdetector

import (
	"math"
	"sync"
	"testing"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
	"zpano/indicators/core/outputs/shape"
)

func checkValue(t *testing.T, actual, expected float64) {
	t.Helper()
	if math.IsNaN(expected) {
		if !math.IsNaN(actual) {
			t.Fatalf("expected NaN, got %.17g", actual)
		}
	} else if !isFinite(actual) || math.Abs(actual-expected) > 1e-14 {
		t.Fatalf("expected %.17g, got %.17g", expected, actual)
	}
}

func TestReferenceCases(t *testing.T) {
	cases := []struct {
		envelopeLength, averageLength int
		expected                      []float64
	}{
		{4, 8, expectedE4_A8}, {1, 1, expectedE1_A1}, {1, 8, expectedE1_A8}, {4, 1, expectedE4_A1},
		{2, 4, expectedE2_A4}, {4, 4, expectedE4_A4}, {4, 16, expectedE4_A16}, {4, 32, expectedE4_A32},
		{8, 8, expectedE8_A8}, {8, 16, expectedE8_A16}, {16, 8, expectedE16_A8}, {16, 16, expectedE16_A16},
		{32, 32, expectedE32_A32}, {4, 249, expectedE4_A249}, {4, 250, expectedE4_A250}, {252, 1, expectedE252_A1},
	}
	for _, test := range cases {
		params := &Params{test.envelopeLength, test.averageLength, "close_open"}
		t.Run(params.Mnemonic(), func(t *testing.T) {
			detector, err := NewAmDetector(params)
			if err != nil {
				t.Fatal(err)
			}
			if len(test.expected) != 252 {
				t.Fatal("wrong fixture length")
			}
			for replay := 0; replay < 2; replay++ {
				for i, close := range testInput {
					actual := math.NaN()
					if replay == 0 {
						actual = detector.Update(close, testOpen[i])
					} else {
						bar := entities.Bar{Time: time.Unix(int64(i), 0), Open: testOpen[i], High: testHigh[i], Low: testLow[i], Close: close}
						output := detector.UpdateBar(&bar)
						scalar := output[0].(entities.Scalar)
						if len(output) != 1 || scalar.Time != bar.Time {
							t.Fatal("invalid entity output")
						}
						actual = scalar.Value
					}
					checkValue(t, actual, test.expected[i])
					if detector.IsPrimed() != (i >= params.EnvelopeLength+params.AverageLength-2) {
						t.Fatalf("priming at %d", i)
					}
				}
				detector.Reset()
				if detector.IsPrimed() || !math.IsNaN(detector.Value()) {
					t.Fatal("reset failed")
				}
			}
			params.InputMode = "close_difference"
			alternate, _ := NewAmDetector(params)
			checkValue(t, alternate.Update(testInput[0]), math.NaN())
			for i := 1; i < len(testInput); i++ {
				checkValue(t, alternate.Update(testInput[i]), detector.Update(testInput[i], testInput[i-1]))
			}
			if alternate.WarmupBars() != detector.WarmupBars()+1 {
				t.Fatal("close-only startup")
			}
		})
	}
}

func TestAnalyticAndTransactional(t *testing.T) {
	for _, difference := range []float64{0, 2, -2} {
		detector, _ := NewAmDetector(nil)
		for i := 0; i < 20; i++ {
			actual := detector.Update(100+difference, 100)
			if i >= 10 {
				checkValue(t, actual, math.Abs(difference))
			}
		}
	}
	detector, _ := NewAmDetector(nil)
	values := make([]float64, 45)
	for i := range values {
		close := 0.0
		if i == 20 {
			close = 8
		}
		values[i] = detector.Update(close, 0)
	}
	for i, want := range []float64{1, 2, 3, 4, 4, 4, 4, 4, 3, 2, 1, 0} {
		checkValue(t, values[20+i], want)
	}
	control, _ := NewAmDetector(nil)
	detector.Reset()
	for i := 0; i < 20; i++ {
		detector.Update(testInput[i], testOpen[i])
		control.Update(testInput[i], testOpen[i])
	}
	for _, args := range [][]float64{{math.NaN(), 1}, {1, math.Inf(1)}, {1}, {1e308, -1e308}, {1, 0, 0}} {
		before := detector.Value()
		count := detector.SamplesSeen()
		if _, err := detector.TryUpdate(args[0], args[1:]...); err == nil {
			t.Fatal("expected rejection")
		}
		if detector.Value() != before || detector.SamplesSeen() != count {
			t.Fatal("rejection changed state")
		}
	}
	checkValue(t, detector.Update(testInput[20], testOpen[20]), control.Update(testInput[20], testOpen[20]))
	overflow, _ := NewAmDetector(&Params{1, 2, "close_open"})
	overflow.Update(1e308, 0)
	if _, err := overflow.TryUpdate(1e308, 0); err == nil {
		t.Fatal("expected sum overflow")
	}
	if overflow.SamplesSeen() != 1 {
		t.Fatal("overflow consumed observation")
	}
	checkValue(t, overflow.Update(0, 0), 5e307)
	paired, _ := NewAmDetector(&Params{1, 1, "close_open"})
	alternate, _ := NewAmDetector(&Params{1, 1, "close_difference"})
	paired.Update(100, 100)
	alternate.Update(100)
	checkValue(t, paired.Update(150, 150), 0)
	checkValue(t, alternate.Update(150), 50)
	if _, err := alternate.TryUpdate(1, 0); err == nil {
		t.Fatal("unexpected opening value accepted")
	}
	for _, params := range []*Params{{0, 8, "close_open"}, {4, 0, "close_open"}, {4, 8, "invalid"}} {
		if _, err := NewAmDetector(params); err == nil {
			t.Fatal("invalid params accepted")
		}
	}
}

func TestMetadataAndEntities(t *testing.T) {
	detector, _ := NewAmDetector(nil)
	metadata := detector.Metadata()
	if metadata.Identifier != core.AmDetector || metadata.Mnemonic != "amd(4,8)" || len(metadata.Outputs) != 1 || metadata.Outputs[0].Shape != shape.Scalar || metadata.Outputs[0].Mnemonic != metadata.Mnemonic || metadata.Outputs[0].Kind != int(Value) {
		t.Fatal(metadata)
	}
	scalar := entities.Scalar{Time: time.Unix(1, 0), Value: 10}
	trade := entities.Trade{Time: scalar.Time, Price: 10, Volume: 1}
	quote := entities.Quote{Time: scalar.Time, Bid: 9, Ask: 11}
	for _, mode := range []string{"close_open", "close_difference"} {
		detector, _ := NewAmDetector(&Params{1, 1, mode})
		results := []core.Output{detector.UpdateScalar(&scalar), detector.UpdateTrade(&trade), detector.UpdateQuote(&quote)}
		for i, result := range results {
			output := result[0].(entities.Scalar)
			if output.Time != scalar.Time {
				t.Fatal("timestamp changed")
			}
			want := 0.0
			if mode == "close_difference" && i == 0 {
				want = math.NaN()
			}
			if mode == "close_open" && i == 2 {
				want = 2
			}
			checkValue(t, output.Value, want)
		}
	}
}

func TestConcurrentAccess(t *testing.T) {
	detector, _ := NewAmDetector(nil)
	var wait sync.WaitGroup
	for worker := 0; worker < 4; worker++ {
		wait.Add(1)
		go func() {
			defer wait.Done()
			for i := 0; i < 100; i++ {
				detector.Update(2, 1)
				detector.Value()
				detector.IsPrimed()
				detector.Metadata()
				detector.SamplesSeen()
				detector.WarmupBars()
			}
		}()
	}
	wait.Wait()
	if detector.SamplesSeen() != 400 {
		t.Fatal("lost observations")
	}
	checkValue(t, detector.Value(), 1)
}
