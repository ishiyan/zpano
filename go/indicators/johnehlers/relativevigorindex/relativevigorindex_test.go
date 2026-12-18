package relativevigorindex

import (
	"errors"
	"fmt"
	"math"
	"testing"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
	"zpano/indicators/core/outputs/shape"
)

func checkNumber(t *testing.T, actual, expected float64, index int, output string) {
	t.Helper()
	if math.IsNaN(expected) {
		if !math.IsNaN(actual) {
			t.Fatalf("bar %d %s: got %.17g, want NaN", index, output, actual)
		}
	} else if math.IsNaN(actual) || math.Abs(actual-expected) > 1e-14 {
		t.Fatalf("bar %d %s: got %.17g, want %.17g", index, output, actual, expected)
	}
}

func TestReferenceBars(t *testing.T) {
	t.Parallel()
	cases := []struct {
		length  int
		mode    string
		values  []float64
		signals []float64
	}{
		{1, "fir", expectedL1_M0_RVI, expectedL1_M0_SIG},
		{1, "lag", expectedL1_M1_RVI, expectedL1_M1_SIG},
		{2, "fir", expectedL2_M0_RVI, expectedL2_M0_SIG},
		{2, "lag", expectedL2_M1_RVI, expectedL2_M1_SIG},
		{3, "fir", expectedL3_M0_RVI, expectedL3_M0_SIG},
		{3, "lag", expectedL3_M1_RVI, expectedL3_M1_SIG},
		{5, "fir", expectedL5_M0_RVI, expectedL5_M0_SIG},
		{5, "lag", expectedL5_M1_RVI, expectedL5_M1_SIG},
		{8, "fir", expectedL8_M0_RVI, expectedL8_M0_SIG},
		{8, "lag", expectedL8_M1_RVI, expectedL8_M1_SIG},
		{9, "fir", expectedL9_M0_RVI, expectedL9_M0_SIG},
		{9, "lag", expectedL9_M1_RVI, expectedL9_M1_SIG},
		{10, "fir", expectedL10_M0_RVI, expectedL10_M0_SIG},
		{10, "lag", expectedL10_M1_RVI, expectedL10_M1_SIG},
		{14, "fir", expectedL14_M0_RVI, expectedL14_M0_SIG},
		{14, "lag", expectedL14_M1_RVI, expectedL14_M1_SIG},
		{20, "fir", expectedL20_M0_RVI, expectedL20_M0_SIG},
		{20, "lag", expectedL20_M1_RVI, expectedL20_M1_SIG},
		{64, "fir", expectedL64_M0_RVI, expectedL64_M0_SIG},
		{64, "lag", expectedL64_M1_RVI, expectedL64_M1_SIG},
		{246, "fir", expectedL246_M0_RVI, expectedL246_M0_SIG},
		{246, "lag", expectedL246_M1_RVI, expectedL246_M1_SIG},
		{248, "fir", expectedL248_M0_RVI, expectedL248_M0_SIG},
		{248, "lag", expectedL248_M1_RVI, expectedL248_M1_SIG},
		{249, "fir", expectedL249_M0_RVI, expectedL249_M0_SIG},
		{249, "lag", expectedL249_M1_RVI, expectedL249_M1_SIG},
		{252, "fir", expectedL252_M0_RVI, expectedL252_M0_SIG},
		{252, "lag", expectedL252_M1_RVI, expectedL252_M1_SIG},
	}
	for _, tc := range cases {
		t.Run(fmt.Sprintf("%d/%s", tc.length, tc.mode), func(t *testing.T) {
			t.Parallel()
			subject, err := NewRelativeVigorIndex(&Params{Length: tc.length, TriggerMode: tc.mode})
			if err != nil {
				t.Fatal(err)
			}
			if len(testOpen) != len(testInput) || len(testHigh) != len(testInput) ||
				len(testLow) != len(testInput) || len(tc.values) != len(testInput) ||
				len(tc.signals) != len(testInput) {
				t.Fatal("fixture lengths differ")
			}
			for i, close := range testInput {
				timestamp := time.Unix(int64(i), 0)
				bar := entities.Bar{Time: timestamp, Open: testOpen[i], High: testHigh[i], Low: testLow[i], Close: close}
				output := subject.UpdateBar(&bar)
				value, signal := output[0].(entities.Scalar), output[1].(entities.Scalar)
				if !value.Time.Equal(timestamp) || !signal.Time.Equal(timestamp) {
					t.Fatalf("bar %d: expected both timestamps to match the input", i)
				}
				checkNumber(t, value.Value, tc.values[i], i, "value")
				checkNumber(t, signal.Value, tc.signals[i], i, "signal")
				if subject.IsPrimed() == math.IsNaN(tc.values[i]) ||
					subject.IsSignalPrimed() == math.IsNaN(tc.signals[i]) {
					t.Fatalf("bar %d: unexpected priming state", i)
				}
			}
		})
	}
}

func TestSampleValidationAndReset(t *testing.T) {
	t.Parallel()
	for _, mode := range []string{"fir", "lag"} {
		t.Run(mode, func(t *testing.T) {
			subject, err := NewRelativeVigorIndex(&Params{Length: 1, TriggerMode: mode})
			if err != nil {
				t.Fatal(err)
			}
			for i := range 3 {
				checkNumber(t, subject.UpdateOHLC(0, 2, 0, 1).Value, math.NaN(), i, "value")
			}
			for i := range 4 {
				prices := [4]float64{0, 2, 0, 1}
				prices[i] = math.NaN()
				skipped, err := subject.TryUpdateOHLC(prices[0], prices[1], prices[2], prices[3])
				if err != nil || !math.IsNaN(skipped.Value) || !math.IsNaN(skipped.Signal) {
					t.Fatalf("NaN field %d returned %+v, %v", i, skipped, err)
				}
				prices[i] = math.Inf(1)
				if _, err := subject.TryUpdateOHLC(prices[0], prices[1], prices[2], prices[3]); !errors.Is(err, errInvalidSample) {
					t.Fatalf("infinite field %d returned %v", i, err)
				}
			}
			expectPanic(t, requiresBar, func() { subject.UpdateScalar(&entities.Scalar{}) })
			expectPanic(t, requiresBar, func() { subject.UpdateQuote(&entities.Quote{}) })
			expectPanic(t, requiresBar, func() { subject.UpdateTrade(&entities.Trade{}) })
			if subject.IsPrimed() || subject.IsSignalPrimed() {
				t.Fatal("invalid input advanced priming")
			}
			result := subject.UpdateOHLC(0, 2, 0, 1)
			checkNumber(t, result.Value, 0.5, 3, "value")
			checkNumber(t, result.Signal, math.NaN(), 3, "signal")
			for range 4 {
				subject.UpdateOHLC(2, 2, 2, 2)
			}
			if subject.Value() != 0.5 || subject.Signal() != 0.5 {
				t.Fatal("zero range should hold the previous ratio")
			}

			subject.Reset()
			if subject.IsPrimed() || subject.IsSignalPrimed() || !math.IsNaN(subject.Value()) || !math.IsNaN(subject.Signal()) {
				t.Fatal("reset should clear output and priming state")
			}
			firstSignal := 6
			if mode == "lag" {
				firstSignal = 4
			}
			for i := range 7 {
				result = subject.UpdateOHLC(2, 2, 2, 2)
				value, signal := math.NaN(), math.NaN()
				if i >= 3 {
					value = 0
				}
				if i >= firstSignal {
					signal = 0
				}
				checkNumber(t, result.Value, value, i, "value after reset")
				checkNumber(t, result.Signal, signal, i, "signal after reset")
			}
		})
	}
}

func expectPanic(t *testing.T, expected string, call func()) {
	t.Helper()
	defer func() {
		if actual := recover(); fmt.Sprint(actual) != expected {
			t.Errorf("panic = %v, want %q", actual, expected)
		}
	}()
	call()
}

func TestExactNonzeroRangeGuard(t *testing.T) {
	t.Parallel()
	for _, tc := range []struct{ high, low, close, expected float64 }{
		{0, 1, 1, -1}, {1e-309, 0, 1e-309, 1},
	} {
		subject, err := NewRelativeVigorIndex(&Params{Length: 1, TriggerMode: "fir"})
		if err != nil {
			t.Fatal(err)
		}
		var result Result
		for range 4 {
			result = subject.UpdateOHLC(0, tc.high, tc.low, tc.close)
		}
		if result.Value != tc.expected {
			t.Fatalf("got %g for range %g, want %g", result.Value, tc.high-tc.low, tc.expected)
		}
	}
}

func TestMetadata(t *testing.T) {
	t.Parallel()
	subject, err := NewRelativeVigorIndex(nil)
	if err != nil {
		t.Fatal(err)
	}
	metadata := subject.Metadata()
	if metadata.Identifier != core.RelativeVigorIndex || metadata.Mnemonic != "rvi(10, fir)" ||
		metadata.Description != "Relative Vigor Index (RVI)" || len(metadata.Outputs) != 2 {
		t.Fatalf("unexpected metadata: %+v", metadata)
	}
	for i, name := range []string{"rvi(10, fir)", "rvi-signal(10, fir)"} {
		output := metadata.Outputs[i]
		if output.Kind != int(Value)+i || output.Shape != shape.Scalar || output.Mnemonic != name {
			t.Fatalf("unexpected output %d: %+v", i, output)
		}
	}
	descriptor, ok := core.DescriptorOf(metadata.Identifier)
	if !ok || descriptor.InputRequirement != core.BarInput {
		t.Fatalf("unexpected descriptor: %+v", descriptor)
	}
}
