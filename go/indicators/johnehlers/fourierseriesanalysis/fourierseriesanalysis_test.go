//nolint:testpackage
package fourierseriesanalysis

import (
	"fmt"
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
		t.Fatalf("got %.17g, expected %.17g; difference %.3g", actual, expected, actual-expected)
	}
}
func createTest(t *testing.T, params *Params) *FourierSeriesAnalysis {
	t.Helper()
	subject, err := NewFourierSeriesAnalysis(params)
	if err != nil {
		t.Fatal(err)
	}
	return subject
}
func TestFixtures(t *testing.T) {
	cases := []struct {
		fundamental int
		wave, roc   []float64
	}{
		{20, expectedF20_WAVE, expectedF20_ROC},
		{7, expectedF7_WAVE, expectedF7_ROC},
		{8, expectedF8_WAVE, expectedF8_ROC},
		{9, expectedF9_WAVE, expectedF9_ROC},
		{10, expectedF10_WAVE, expectedF10_ROC},
		{12, expectedF12_WAVE, expectedF12_ROC},
		{14, expectedF14_WAVE, expectedF14_ROC},
		{16, expectedF16_WAVE, expectedF16_ROC},
		{19, expectedF19_WAVE, expectedF19_ROC},
		{21, expectedF21_WAVE, expectedF21_ROC},
		{24, expectedF24_WAVE, expectedF24_ROC},
		{30, expectedF30_WAVE, expectedF30_ROC},
		{40, expectedF40_WAVE, expectedF40_ROC},
		{60, expectedF60_WAVE, expectedF60_ROC},
		{80, expectedF80_WAVE, expectedF80_ROC},
		{100, expectedF100_WAVE, expectedF100_ROC},
		{200, expectedF200_WAVE, expectedF200_ROC},
		{250, expectedF250_WAVE, expectedF250_ROC},
		{252, expectedF252_WAVE, expectedF252_ROC},
		{253, expectedF253_WAVE, expectedF253_ROC},
	}
	for _, test := range cases {
		t.Run(fmt.Sprintf("F%d", test.fundamental), func(t *testing.T) {
			subject := createTest(t, &Params{Fundamental: test.fundamental})
			if len(test.wave) != 252 || len(test.roc) != 252 {
				t.Fatal("fixture length")
			}
			for replay := 0; replay < 2; replay++ {
				subject.Reset()
				for i, price := range testInput {
					if i == 3 || i == test.fundamental-1 {
						skipped := subject.Update(math.NaN())
						if !math.IsNaN(skipped.Wave) || !math.IsNaN(skipped.ROC) {
							t.Fatal("NaN skip during startup")
						}
					}
					output := subject.Update(price)
					t.Run(fmt.Sprintf("replay%d/bar%d", replay, i), func(t *testing.T) {
						checkValue(t, output.Wave, test.wave[i])
						checkValue(t, output.ROC, test.roc[i])
					})
					if subject.IsPrimed() != (i+1 >= test.fundamental) {
						t.Fatal("priming")
					}
				}
			}
		})
	}
}
func TestMetadataAndComponents(t *testing.T) {
	cases := []struct {
		params   Params
		mnemonic string
	}{
		{Params{Fundamental: 20}, "fsa(20)"},
		{Params{Fundamental: 20, BarComponent: entities.BarHighPrice}, "fsa(20, h)"},
		{Params{Fundamental: 20, QuoteComponent: entities.QuoteBidPrice}, "fsa(20, b)"},
		{Params{Fundamental: 20, TradeComponent: entities.TradeVolume}, "fsa(20, v)"},
		{Params{Fundamental: 20, BarComponent: entities.BarHighPrice, QuoteComponent: entities.QuoteBidPrice}, "fsa(20, h, b)"},
		{Params{Fundamental: 20, BarComponent: entities.BarHighPrice, TradeComponent: entities.TradeVolume}, "fsa(20, h, v)"},
		{Params{Fundamental: 20, QuoteComponent: entities.QuoteBidPrice, TradeComponent: entities.TradeVolume}, "fsa(20, b, v)"},
	}
	for _, test := range cases {
		subject := createTest(t, &test.params)
		metadata := subject.Metadata()
		if metadata.Identifier != core.FourierSeriesAnalysis || metadata.Mnemonic != test.mnemonic || len(metadata.Outputs) != 2 {
			t.Fatal(metadata)
		}
		if metadata.Outputs[0].Kind != int(Wave) || metadata.Outputs[1].Kind != int(ROC) || metadata.Outputs[0].Shape != shape.Scalar || metadata.Outputs[0].Mnemonic != test.mnemonic {
			t.Fatal(metadata)
		}
	}
	params := DefaultParams()
	subject := createTest(t, params)
	params.Fundamental = 7
	copied := subject.Parameters()
	copied.Fundamental = 9
	if subject.Fundamental() != 20 || subject.Bandwidth() != 0.1 {
		t.Fatal("mutable configuration")
	}
}
func TestEntityRouting(t *testing.T) {
	timestamp := time.Date(2026, 1, 1, 0, 0, 0, 0, time.UTC)
	for _, kind := range []string{"scalar", "bar", "quote", "trade"} {
		t.Run(kind, func(t *testing.T) {
			subject := createTest(t, &Params{Fundamental: 20, BarComponent: entities.BarHighPrice, QuoteComponent: entities.QuoteBidPrice, TradeComponent: entities.TradeVolume})
			for i, price := range testInput {
				var outputs core.Output
				switch kind {
				case "scalar":
					outputs = subject.UpdateScalar(&entities.Scalar{Time: timestamp, Value: price})
				case "bar":
					outputs = subject.UpdateBar(&entities.Bar{Time: timestamp, Open: 1, High: price, Low: 2, Close: 3, Volume: 4})
				case "quote":
					outputs = subject.UpdateQuote(&entities.Quote{Time: timestamp, Bid: price, Ask: 1, BidSize: 2, AskSize: 3})
				case "trade":
					outputs = subject.UpdateTrade(&entities.Trade{Time: timestamp, Price: 1, Volume: price})
				}
				if len(outputs) != 2 {
					t.Fatal("outputs")
				}
				wave := outputs[0].(entities.Scalar)
				roc := outputs[1].(entities.Scalar)
				if !wave.Time.Equal(timestamp) || !roc.Time.Equal(timestamp) {
					t.Fatal("timestamp")
				}
				checkValue(t, wave.Value, expectedF20_WAVE[i])
				checkValue(t, roc.Value, expectedF20_ROC[i])
			}
		})
	}
}
func TestMissingAndInvalidSamples(t *testing.T) {
	subject, oracle := createTest(t, nil), createTest(t, nil)
	for _, price := range testInput[:30] {
		subject.Update(price)
		oracle.Update(price)
	}
	previous := subject.Output()
	skipped, err := subject.TryUpdate(math.NaN())
	if err != nil || !math.IsNaN(skipped.Wave) || !math.IsNaN(skipped.ROC) {
		t.Fatal("NaN skip")
	}
	for _, price := range []float64{math.Inf(1), math.Inf(-1), 1e308} {
		if _, err := subject.TryUpdate(price); err == nil {
			t.Fatal("expected rejection")
		}
		checkValue(t, subject.Wave(), previous.Wave)
		checkValue(t, subject.ROC(), previous.ROC)
	}
	for _, price := range testInput[30:] {
		actual, expected := subject.Update(price), oracle.Update(price)
		checkValue(t, actual.Wave, expected.Wave)
		checkValue(t, actual.ROC, expected.ROC)
	}
}
func TestZeroPowerAndValidation(t *testing.T) {
	subject := createTest(t, &Params{Fundamental: 7})
	for i := 0; i < 12; i++ {
		output := subject.Update(100)
		if i < 3 && subject.bp1 != [3]float64{} {
			t.Fatal("startup seeds")
		}
		if i >= 6 && output.Wave != 0 {
			t.Fatal("constant Wave")
		}
		if i >= 8 && output.ROC != 0 {
			t.Fatal("constant ROC")
		}
	}
	subject.Reset()
	subject.wave1 = 3
	for i := 0; i < 7; i++ {
		subject.Update(100)
	}
	if subject.Wave() != 3 {
		t.Fatal("persistent Wave")
	}
	for _, fundamental := range []int{-1, 0, 6, 1 << 50} {
		if _, err := NewFourierSeriesAnalysis(&Params{Fundamental: fundamental}); err == nil {
			t.Fatal("invalid fundamental", fundamental)
		}
	}
	if _, err := NewFourierSeriesAnalysis(&Params{Fundamental: 20, BarComponent: entities.BarComponent(100)}); err == nil {
		t.Fatal("invalid component")
	}
}
func TestConcurrentReadersAndUpdates(t *testing.T) {
	subject := createTest(t, nil)
	var group sync.WaitGroup
	for i := 0; i < 4; i++ {
		group.Go(func() {
			for j := 0; j < 100; j++ {
				subject.Output()
				subject.IsPrimed()
				subject.Metadata()
				subject.Wave()
				subject.ROC()
			}
		})
	}
	for _, price := range testInput {
		subject.Update(price)
	}
	group.Wait()
}
