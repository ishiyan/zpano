package mesastochastic

import (
	"math"
	"testing"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
	"zpano/indicators/core/outputs/shape"
)

func requireValue(t *testing.T, index int, expected, actual float64) {
	t.Helper()
	if math.IsNaN(expected) {
		if !math.IsNaN(actual) {
			t.Fatalf("bar %d: expected NaN, got %.17g", index+1, actual)
		}
	} else if math.IsNaN(actual) || math.Abs(actual-expected) > 1e-13 {
		t.Fatalf("bar %d: expected %.17g, got %.17g, difference %.3g", index+1, expected, actual, actual-expected)
	}
}

func TestMesaStochasticReferenceCases(t *testing.T) {
	cases := []struct {
		length            int
		shortest, longest float64
		expected          []float64
	}{
		{2, 10, 48, expectedN2_LP10_HP48},
		{5, 10, 48, expectedN5_LP10_HP48},
		{10, 10, 48, expectedN10_LP10_HP48},
		{14, 10, 48, expectedN14_LP10_HP48},
		{20, 10, 48, expectedN20_LP10_HP48},
		{30, 10, 48, expectedN30_LP10_HP48},
		{48, 10, 48, expectedN48_LP10_HP48},
		{100, 10, 48, expectedN100_LP10_HP48},
		{20, 5, 24, expectedN20_LP5_HP24},
		{20, 10.5, 48, expectedN20_LP10_5_HP48},
		{20, 20, 80, expectedN20_LP20_HP80},
		{40, 40, 80, expectedN40_LP40_HP80},
	}
	minimum, maximum := 1.0, 0.0
	for _, testCase := range cases {
		params := Params{Length: testCase.length, ShortestCyclePeriod: testCase.shortest, LongestCyclePeriod: testCase.longest}
		t.Run(params.Mnemonic(), func(t *testing.T) {
			indicator, err := NewMesaStochastic(&params)
			if err != nil {
				t.Fatal(err)
			}
			warmup := testCase.length + 5
			if len(testInput) != 252 || len(testCase.expected) != 252 || indicator.WarmupBars() != warmup || indicator.IsPrimed() || !math.IsNaN(indicator.Value()) {
				t.Fatal("unexpected input size or initial state")
			}
			for index, sample := range testInput {
				actual := indicator.Update(sample)
				requireValue(t, index, testCase.expected[index], actual)
				requireValue(t, index, actual, indicator.Value())
				if indicator.IsPrimed() != (index >= warmup) {
					t.Fatalf("bar %d: unexpected priming", index+1)
				}
				if !math.IsNaN(actual) {
					minimum, maximum = min(minimum, actual), max(maximum, actual)
				}
			}
		})
	}
	if minimum >= 0 || maximum <= 1 {
		t.Fatalf("expected unclipped overshoot, got range [%v, %v]", minimum, maximum)
	}
}

func TestMesaStochasticMissingInvalidAndReset(t *testing.T) {
	indicator, err := NewMesaStochasticDefault()
	if err != nil {
		t.Fatal(err)
	}
	for range 2 {
		if indicator.IsPrimed() || !math.IsNaN(indicator.Value()) {
			t.Fatal("expected a fresh stream")
		}
		for index, sample := range testInput {
			latest, primed := indicator.Value(), indicator.IsPrimed()
			if !math.IsNaN(indicator.Update(math.NaN())) {
				t.Fatal("expected NaN for missing input")
			}
			for _, invalid := range []float64{math.Inf(1), math.Inf(-1)} {
				if actual, err := indicator.TryUpdate(invalid); err == nil || !math.IsNaN(actual) {
					t.Fatal("expected an error for infinite input")
				}
			}
			requireValue(t, index, latest, indicator.Value())
			if indicator.IsPrimed() != primed {
				t.Fatal("invalid observation changed priming")
			}
			requireValue(t, index, expectedN20_LP10_HP48[index], indicator.Update(sample))
		}
		indicator.Reset()
	}
}

func TestMesaStochasticValidationAndFlatWindow(t *testing.T) {
	for _, params := range []Params{
		{Length: 1, ShortestCyclePeriod: 10, LongestCyclePeriod: 48},
		{Length: 20, ShortestCyclePeriod: 1.5, LongestCyclePeriod: 48},
		{Length: 20, ShortestCyclePeriod: math.NaN(), LongestCyclePeriod: 48},
		{Length: 20, ShortestCyclePeriod: math.Inf(1), LongestCyclePeriod: 48},
		{Length: 20, ShortestCyclePeriod: 10, LongestCyclePeriod: 10},
		{Length: 20, ShortestCyclePeriod: 10, LongestCyclePeriod: math.NaN()},
		{Length: 20, ShortestCyclePeriod: 10, LongestCyclePeriod: math.Inf(1)},
	} {
		if _, err := NewMesaStochastic(&params); err == nil {
			t.Fatalf("accepted invalid parameters: %+v", params)
		}
	}
	indicator, err := NewMesaStochastic(nil)
	if err != nil {
		t.Fatal(err)
	}
	for range 252 {
		indicator.Update(-7)
	}
	requireValue(t, 251, 0.5, indicator.Value())
}

func TestMesaStochasticMetadataAndMnemonics(t *testing.T) {
	for _, testCase := range []struct {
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
	} {
		params := DefaultParams()
		params.ShortestCyclePeriod = 10.5
		params.BarComponent, params.QuoteComponent, params.TradeComponent = testCase.bar, testCase.quote, testCase.trade
		expected := "mesto(20, 10.5, 48" + testCase.suffix + ")"
		t.Run(expected, func(t *testing.T) {
			indicator, err := NewMesaStochastic(params)
			if err != nil {
				t.Fatal(err)
			}
			metadata := indicator.Metadata()
			if params.Mnemonic() != expected || metadata.Identifier != core.MesaStochastic || metadata.Mnemonic != expected ||
				metadata.Description != "MESA Stochastic (MESTO) "+expected || len(metadata.Outputs) != 1 ||
				metadata.Outputs[0].Kind != int(Value) || metadata.Outputs[0].Shape != shape.Scalar || metadata.Outputs[0].Mnemonic != expected {
				t.Fatalf("unexpected metadata: %+v", metadata)
			}
		})
	}
}

func TestMesaStochasticEntityRouting(t *testing.T) {
	params := DefaultParams()
	params.BarComponent, params.QuoteComponent, params.TradeComponent = entities.BarOpenPrice, entities.QuoteBidPrice, entities.TradeVolume
	newIndicator := func() *MesaStochastic {
		t.Helper()
		indicator, err := NewMesaStochastic(params)
		if err != nil {
			t.Fatal(err)
		}
		return indicator
	}
	barIndicator, quoteIndicator, tradeIndicator, reference := newIndicator(), newIndicator(), newIndicator(), newIndicator()
	timestamp := time.Date(2024, 1, 2, 0, 0, 0, 0, time.UTC)
	for index, closePrice := range testInput {
		openPrice, high, low := testOpen[index], testHigh[index], testLow[index]
		expected := reference.UpdateScalar(&entities.Scalar{Time: timestamp, Value: openPrice})[0].(entities.Scalar)
		outputs := []core.Output{
			barIndicator.UpdateBar(&entities.Bar{Time: timestamp, Open: openPrice, High: high, Low: low, Close: closePrice, Volume: 1000}),
			quoteIndicator.UpdateQuote(&entities.Quote{Time: timestamp, Bid: openPrice, Ask: high, BidSize: 1, AskSize: 1}),
			tradeIndicator.UpdateTrade(&entities.Trade{Time: timestamp, Price: closePrice, Volume: openPrice}),
		}
		for _, result := range outputs {
			if len(result) != 1 {
				t.Fatal("expected one scalar output")
			}
			actual := result[0].(entities.Scalar)
			if actual.Time != timestamp {
				t.Fatal("output lost the entity timestamp")
			}
			requireValue(t, index, expected.Value, actual.Value)
		}
	}
}
