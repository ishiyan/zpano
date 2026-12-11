package fmdemodulator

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
	} else if !isFinite(actual) || math.Abs(actual-expected) > 1e-13 {
		t.Fatalf("expected %.17g, got %.17g (difference %.17g)", expected, actual, actual-expected)
	}
}

func TestReferenceCases(t *testing.T) {
	cases := []struct {
		period   int
		expected []float64
	}{
		{30, expectedP30}, {1, expectedP1}, {2, expectedP2}, {3, expectedP3}, {5, expectedP5},
		{8, expectedP8}, {10, expectedP10}, {14, expectedP14}, {20, expectedP20},
		{48, expectedP48}, {60, expectedP60}, {100, expectedP100}, {126, expectedP126}, {252, expectedP252},
	}
	for _, test := range cases {
		params := &Params{Period: test.period, InputMode: "close_open"}
		t.Run(params.Mnemonic(), func(t *testing.T) {
			detector, err := NewFmDemodulator(params)
			if err != nil {
				t.Fatal(err)
			}
			if len(test.expected) != 252 || len(testInput) != 252 {
				t.Fatal("fixture length")
			}
			if detector.WarmupBars() != 0 || detector.IsPrimed() {
				t.Fatal("initial availability")
			}
			for replay := 0; replay < 2; replay++ {
				for i, close := range testInput {
					actual := math.NaN()
					if replay == 0 {
						actual = detector.Update(close, testOpen[i])
					} else {
						bar := entities.Bar{Time: time.Unix(int64(i), 0), Open: testOpen[i], High: testHigh[i], Low: testLow[i], Close: close}
						output := detector.UpdateBar(&bar)
						if len(output) != 1 {
							t.Fatal("output length")
						}
						scalar := output[0].(entities.Scalar)
						if scalar.Time != bar.Time {
							t.Fatal("timestamp")
						}
						actual = scalar.Value
					}
					checkValue(t, actual, test.expected[i])
					if !detector.IsPrimed() || detector.SamplesSeen() != i+1 || detector.Value() != actual {
						t.Fatalf("state at %d", i)
					}
				}
				detector.Reset()
				if detector.IsPrimed() || !math.IsNaN(detector.Value()) || detector.SamplesSeen() != 0 {
					t.Fatal("reset")
				}
			}
			params.InputMode = "close_difference"
			alternate, err := NewFmDemodulator(params)
			if err != nil {
				t.Fatal(err)
			}
			checkValue(t, alternate.Update(testInput[0]), math.NaN())
			if alternate.IsPrimed() || alternate.WarmupBars() != 1 {
				t.Fatal("close-only startup")
			}
			for i := 1; i < len(testInput); i++ {
				checkValue(t, alternate.Update(testInput[i]), detector.Update(testInput[i], testInput[i-1]))
			}
		})
	}
}

func TestStartupLimiterAndSteadyState(t *testing.T) {
	detector, _ := NewFmDemodulator(nil)
	if detector.Update(10, 0) != 10 || detector.Update(-20, 0) != -20 {
		t.Fatal("raw startup")
	}
	angle := math.Sqrt(2) * math.Pi / 30
	radius := math.Exp(-angle)
	feedback1, feedback2 := 2*radius*math.Cos(angle), -radius*radius
	checkValue(t, detector.Update(0, 0), (1-feedback1-feedback2)*(-1)/2+feedback1*(-20)+feedback2*10)
	for _, test := range []struct{ derivative, limited float64 }{{.05, .5}, {-.05, -.5}, {.1, 1}, {-.1, -1}, {10, 1}, {-10, -1}, {0, 0}} {
		detector.Update(test.derivative, 0)
		if detector.limited1 != test.limited {
			t.Fatal("limiter")
		}
	}
	small, _ := NewFmDemodulator(nil)
	large, _ := NewFmDemodulator(nil)
	for i := 0; i < 2; i++ {
		small.Update(0, 0)
		large.Update(0, 0)
	}
	for i := 0; i < 60; i++ {
		sign := 1.0
		if i%3 == 0 {
			sign = -1
		}
		if small.Update(sign*.2, 0) != large.Update(sign*100, 0) {
			t.Fatal("saturated sequence")
		}
	}
	for _, test := range []struct{ derivative, target float64 }{{0, 0}, {.05, .5}, {2, 1}, {-2, -1}} {
		filter, _ := NewFmDemodulator(&Params{10, "close_open"})
		result := math.NaN()
		for i := 0; i < 300; i++ {
			result = filter.Update(test.derivative, 0)
		}
		checkValue(t, result, test.target)
	}
}

func TestValidationAndTransactionalRejection(t *testing.T) {
	for _, params := range []*Params{{0, "close_open"}, {-1, "close_open"}, {30, "bad"}, {1 << 62, "close_open"}} {
		if _, err := NewFmDemodulator(params); err == nil {
			t.Fatal("invalid params accepted")
		}
	}
	detector, _ := NewFmDemodulator(nil)
	control, _ := NewFmDemodulator(nil)
	for i := 0; i < 20; i++ {
		detector.Update(testInput[i], testOpen[i])
		control.Update(testInput[i], testOpen[i])
	}
	for _, args := range [][]float64{{math.NaN(), 1}, {1, math.Inf(1)}, {1}, {1e308, -1e308}, {1e308, 0}, {1, 0, 0}} {
		before, count := detector.Value(), detector.SamplesSeen()
		if _, err := detector.TryUpdate(args[0], args[1:]...); err == nil {
			t.Fatal("expected rejection")
		}
		if detector.Value() != before || detector.SamplesSeen() != count {
			t.Fatal("rejection changed state")
		}
	}
	checkValue(t, detector.Update(testInput[20], testOpen[20]), control.Update(testInput[20], testOpen[20]))
	alternate, _ := NewFmDemodulator(&Params{30, "close_difference"})
	if _, err := alternate.TryUpdate(1, 0); err == nil || alternate.SamplesSeen() != 0 {
		t.Fatal("unexpected open")
	}
	paired, _ := NewFmDemodulator(nil)
	paired.Update(100, 100)
	alternate.Update(100)
	if paired.Update(150, 150) != 0 || alternate.Update(150) != 50 {
		t.Fatal("gap exclusion")
	}
	overflow, _ := NewFmDemodulator(&Params{252, "close_open"})
	overflow.Update(-1e307, 0)
	overflow.Update(1e307, 0)
	rejected := false
	for i := 0; i < 252; i++ {
		before, count := overflow.Value(), overflow.SamplesSeen()
		if _, err := overflow.TryUpdate(0, 0); err != nil {
			if overflow.Value() != before || overflow.SamplesSeen() != count {
				t.Fatal("overflow changed state")
			}
			rejected = true
			break
		}
	}
	if !rejected {
		t.Fatal("expected recurrence overflow")
	}
}

func TestMetadataAndEntities(t *testing.T) {
	detector, _ := NewFmDemodulator(nil)
	metadata := detector.Metadata()
	if detector.Period() != 30 || detector.InputMode() != "close_open" || metadata.Identifier != core.FmDemodulator || metadata.Mnemonic != "fmd(30)" || len(metadata.Outputs) != 1 || metadata.Outputs[0].Kind != int(Value) || metadata.Outputs[0].Shape != shape.Scalar || metadata.Outputs[0].Mnemonic != metadata.Mnemonic {
		t.Fatal(metadata)
	}
	if (Params{30, "close_difference"}).Mnemonic() != "fmd(30,close_difference)" {
		t.Fatal("mode mnemonic")
	}
	timestamp := time.Unix(1, 0)
	scalar := entities.Scalar{Time: timestamp, Value: 10}
	trade := entities.Trade{Time: timestamp, Price: 10}
	quote := entities.Quote{Time: timestamp, Bid: 9, Ask: 11}
	for _, test := range []struct {
		update   func(*FmDemodulator) core.Output
		expected float64
	}{
		{func(s *FmDemodulator) core.Output { return s.UpdateScalar(&scalar) }, 0},
		{func(s *FmDemodulator) core.Output { return s.UpdateTrade(&trade) }, 0},
		{func(s *FmDemodulator) core.Output { return s.UpdateQuote(&quote) }, 2},
	} {
		detector.Reset()
		output := test.update(detector)
		if len(output) != 1 {
			t.Fatal("output length")
		}
		value := output[0].(entities.Scalar)
		if value.Time != timestamp || value.Value != test.expected {
			t.Fatal("entity mapping")
		}
		alternate, _ := NewFmDemodulator(&Params{30, "close_difference"})
		checkValue(t, test.update(alternate)[0].(entities.Scalar).Value, math.NaN())
		checkValue(t, test.update(alternate)[0].(entities.Scalar).Value, 0)
	}
}

func TestConcurrentAccess(t *testing.T) {
	detector, _ := NewFmDemodulator(nil)
	var workers sync.WaitGroup
	for i := 0; i < 4; i++ {
		workers.Add(1)
		go func() {
			defer workers.Done()
			for j := 0; j < 100; j++ {
				detector.Update(0, 0)
				detector.Value()
				detector.IsPrimed()
				detector.Metadata()
				detector.SamplesSeen()
				detector.WarmupBars()
				detector.Period()
				detector.InputMode()
			}
		}()
	}
	workers.Wait()
	if detector.SamplesSeen() != 400 || detector.Value() != 0 {
		t.Fatal("concurrent updates")
	}
}
