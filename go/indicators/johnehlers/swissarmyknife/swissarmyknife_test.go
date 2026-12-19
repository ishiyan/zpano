package swissarmyknife

import (
	"math"
	"strings"
	"testing"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
	"zpano/indicators/core/outputs/shape"
)

func requireValue(t *testing.T, index int, actual, expected float64) {
	t.Helper()
	if math.IsNaN(expected) {
		if !math.IsNaN(actual) {
			t.Fatalf("sample %d: got %v, want NaN", index, actual)
		}
	} else if !(math.Abs(actual-expected) <= 3e-11*math.Max(1, math.Abs(expected))) {
		t.Fatalf("sample %d: got %.17g, want %.17g", index, actual, expected)
	}
}

func TestSwissArmyKnifeReferenceCases(t *testing.T) {
	cases := []struct {
		filterType    string
		n             int
		period, delta float64
		expected      []float64
	}{
		{"EMA", 0, 20, 0.1, expectedTEMA_N0_P20_D0_1},
		{"SMA", 20, 20, 0.1, expectedTSMA_N20_P20_D0_1},
		{"Gauss", 0, 20, 0.1, expectedTGAUSS_N0_P20_D0_1},
		{"Butter", 0, 20, 0.1, expectedTBUTTER_N0_P20_D0_1},
		{"Smooth", 0, 20, 0.1, expectedTSMOOTH_N0_P20_D0_1},
		{"HP", 0, 20, 0.1, expectedTHP_N0_P20_D0_1},
		{"2PHP", 0, 20, 0.1, expectedT2PHP_N0_P20_D0_1},
		{"BP", 0, 20, 0.1, expectedTBP_N0_P20_D0_1},
		{"BS", 0, 20, 0.1, expectedTBS_N0_P20_D0_1},
		{"EMA", 0, 5, 0.1, expectedTEMA_N0_P5_D0_1},
		{"Gauss", 0, 5, 0.1, expectedTGAUSS_N0_P5_D0_1},
		{"Butter", 0, 5, 0.1, expectedTBUTTER_N0_P5_D0_1},
		{"HP", 0, 5, 0.1, expectedTHP_N0_P5_D0_1},
		{"2PHP", 0, 5, 0.1, expectedT2PHP_N0_P5_D0_1},
		{"BP", 0, 5, 0.1, expectedTBP_N0_P5_D0_1},
		{"BS", 0, 5, 0.1, expectedTBS_N0_P5_D0_1},
		{"EMA", 0, 50, 0.1, expectedTEMA_N0_P50_D0_1},
		{"Gauss", 0, 50, 0.1, expectedTGAUSS_N0_P50_D0_1},
		{"Butter", 0, 50, 0.1, expectedTBUTTER_N0_P50_D0_1},
		{"HP", 0, 50, 0.1, expectedTHP_N0_P50_D0_1},
		{"2PHP", 0, 50, 0.1, expectedT2PHP_N0_P50_D0_1},
		{"BP", 0, 50, 0.1, expectedTBP_N0_P50_D0_1},
		{"BS", 0, 50, 0.1, expectedTBS_N0_P50_D0_1},
		{"BP", 0, 20, 0.05, expectedTBP_N0_P20_D0_05},
		{"BS", 0, 20, 0.05, expectedTBS_N0_P20_D0_05},
		{"BP", 0, 20, 0.5, expectedTBP_N0_P20_D0_5},
		{"BS", 0, 20, 0.5, expectedTBS_N0_P20_D0_5},
		{"SMA", 1, 20, 0.1, expectedTSMA_N1_P20_D0_1},
		{"SMA", 5, 20, 0.1, expectedTSMA_N5_P20_D0_1},
		{"SMA", 251, 20, 0.1, expectedTSMA_N251_P20_D0_1},
		{"SMA", 252, 20, 0.1, expectedTSMA_N252_P20_D0_1},
		{"Gauss", 5, 20, 0.1, expectedTGAUSS_N5_P20_D0_1},
		{"HP", 5, 20, 0.1, expectedTHP_N5_P20_D0_1},
		{"BP", 5, 20, 0.1, expectedTBP_N5_P20_D0_1},
		{"Smooth", 5, 20, 0.1, expectedTSMOOTH_N5_P20_D0_1},
		{"BP", 0, 20.5, 0.1, expectedTBP_N0_P20_5_D0_1},
	}
	for _, testCase := range cases {
		params := Params{FilterType: testCase.filterType, N: testCase.n, Period: testCase.period, Delta: testCase.delta}
		t.Run(params.Mnemonic(), func(t *testing.T) {
			filter, err := NewSwissArmyKnife(&params)
			if err != nil {
				t.Fatal(err)
			}
			if len(testInput) != 252 || len(testCase.expected) != 252 || filter.WarmupBars() != params.N || filter.IsPrimed() || !math.IsNaN(filter.Value()) {
				t.Fatal("unexpected fixture size or initial state")
			}
			for i, sample := range testInput {
				actual := filter.Update(sample)
				requireValue(t, i, actual, testCase.expected[i])
				requireValue(t, i, filter.Value(), actual)
				if filter.IsPrimed() != (i >= params.N) {
					t.Fatalf("unexpected priming at sample %d", i)
				}
			}
		})
	}
}

func TestSwissArmyKnifeMissingInvalidAndReset(t *testing.T) {
	params := DefaultParams()
	params.FilterType, params.N = "SMA", 5
	filter, err := NewSwissArmyKnife(params)
	if err != nil {
		t.Fatal(err)
	}
	for range 2 {
		if filter.IsPrimed() || !math.IsNaN(filter.Value()) {
			t.Fatal("expected no visible output")
		}
		for i, sample := range testInput {
			last, primed := filter.Value(), filter.IsPrimed()
			missing, err := filter.TryUpdate(math.NaN())
			if !math.IsNaN(missing) || err != nil {
				t.Fatalf("expected NaN without error, got %v, %v", missing, err)
			}
			for _, invalid := range []float64{math.Inf(1), math.Inf(-1)} {
				if _, err := filter.TryUpdate(invalid); err == nil {
					t.Fatal("infinite input accepted")
				}
			}
			requireValue(t, i, filter.Value(), last)
			if filter.IsPrimed() != primed {
				t.Fatal("invalid sample changed priming")
			}
			requireValue(t, i, filter.Update(sample), expectedTSMA_N5_P20_D0_1[i])
		}
		filter.Reset()
	}

	params.FilterType, params.N = "Smooth", 0
	filter, err = NewSwissArmyKnife(params)
	if err != nil {
		t.Fatal(err)
	}
	last := filter.Update(1e308)
	for _, sample := range []float64{-1e308, 0} {
		_, err := filter.TryUpdate(sample)
		if err == nil || !strings.Contains(err.Error(), "non-finite filter arithmetic") {
			t.Fatalf("expected overflow error, got %v", err)
		}
		if filter.Value() != last {
			t.Fatal("overflow changed the latest output")
		}
	}
}

func TestSwissArmyKnifeMetadataAndMnemonics(t *testing.T) {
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
		params := Params{FilterType: "2PHP", N: 5, Period: 20.5, Delta: 0.1,
			BarComponent: testCase.bar, QuoteComponent: testCase.quote, TradeComponent: testCase.trade}
		filter, err := NewSwissArmyKnife(&params)
		if err != nil {
			t.Fatal(err)
		}
		want := "sakn(2PHP, 5, 20.5, 0.1" + testCase.suffix + ")"
		metadata := filter.Metadata()
		if params.Mnemonic() != want || metadata.Mnemonic != want || metadata.Description != "Swiss Army Knife (SAKN) "+want || metadata.Identifier != core.SwissArmyKnife {
			t.Fatalf("unexpected metadata: %+v", metadata)
		}
		if len(metadata.Outputs) != 1 || metadata.Outputs[0].Kind != int(Value) ||
			metadata.Outputs[0].Mnemonic != want || metadata.Outputs[0].Shape != shape.Scalar {
			t.Fatalf("unexpected output metadata: %+v", metadata.Outputs)
		}
	}
}

func TestSwissArmyKnifeEntities(t *testing.T) {
	params := Params{FilterType: "Gauss", N: 5, Period: 20.5, Delta: 0.05,
		BarComponent: entities.BarOpenPrice, QuoteComponent: entities.QuoteBidPrice, TradeComponent: entities.TradeVolume}
	indicators := make([]*SwissArmyKnife, 4)
	for i := range indicators {
		var err error
		indicators[i], err = NewSwissArmyKnife(&params)
		if err != nil {
			t.Fatal(err)
		}
	}
	timestamp := time.Date(2024, 1, 2, 0, 0, 0, 0, time.UTC)
	for i, opening := range testOpen {
		expected := indicators[0].UpdateScalar(&entities.Scalar{Time: timestamp, Value: opening})[0].(entities.Scalar)
		for _, output := range []core.Output{
			indicators[1].UpdateBar(&entities.Bar{Time: timestamp, Open: opening, High: testHigh[i], Low: testLow[i], Close: testInput[i]}),
			indicators[2].UpdateQuote(&entities.Quote{Time: timestamp, Bid: opening, Ask: testHigh[i]}),
			indicators[3].UpdateTrade(&entities.Trade{Time: timestamp, Price: testInput[i], Volume: opening}),
		} {
			actual := output[0].(entities.Scalar)
			if actual.Time != timestamp || expected.Time != timestamp {
				t.Fatal("output timestamp changed")
			}
			requireValue(t, i, actual.Value, expected.Value)
		}
	}
}
