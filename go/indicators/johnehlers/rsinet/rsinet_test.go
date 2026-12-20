package rsinet

import (
	"fmt"
	"math"
	"testing"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
	"zpano/indicators/core/outputs/shape"
)

func newSubject(t *testing.T, params *Params) *RsiNet {
	t.Helper()
	indicator, err := NewRsiNet(params)
	if err != nil {
		t.Fatal(err)
	}
	return indicator
}

func compare(t *testing.T, i int, actual, expected float64) {
	t.Helper()
	if math.IsNaN(expected) {
		if !math.IsNaN(actual) {
			t.Fatalf("sample %d: got %g, want NaN", i, actual)
		}
	} else if math.IsNaN(actual) || math.Abs(actual-expected) > 1e-14 {
		t.Fatalf("sample %d: got %.17g, want %.17g", i, actual, expected)
	}
}

func TestRsiNetReferenceSeries(t *testing.T) {
	t.Parallel()
	cases := []struct {
		rsiLength, netLength int
		myrsi, net           []float64
	}{
		{14, 14, expectedR14_N14_MYRSI, expectedR14_N14_NET},
		{1, 2, expectedR1_N2_MYRSI, expectedR1_N2_NET},
		{2, 2, expectedR2_N2_MYRSI, expectedR2_N2_NET},
		{3, 3, expectedR3_N3_MYRSI, expectedR3_N3_NET},
		{5, 5, expectedR5_N5_MYRSI, expectedR5_N5_NET},
		{7, 7, expectedR7_N7_MYRSI, expectedR7_N7_NET},
		{10, 10, expectedR10_N10_MYRSI, expectedR10_N10_NET},
		{20, 20, expectedR20_N20_MYRSI, expectedR20_N20_NET},
		{30, 30, expectedR30_N30_MYRSI, expectedR30_N30_NET},
		{14, 2, expectedR14_N2_MYRSI, expectedR14_N2_NET},
		{14, 5, expectedR14_N5_MYRSI, expectedR14_N5_NET},
		{14, 30, expectedR14_N30_MYRSI, expectedR14_N30_NET},
		{14, 100, expectedR14_N100_MYRSI, expectedR14_N100_NET},
		{1, 14, expectedR1_N14_MYRSI, expectedR1_N14_NET},
		{5, 14, expectedR5_N14_MYRSI, expectedR5_N14_NET},
		{30, 14, expectedR30_N14_MYRSI, expectedR30_N14_NET},
		{100, 100, expectedR100_N100_MYRSI, expectedR100_N100_NET},
		{251, 2, expectedR251_N2_MYRSI, expectedR251_N2_NET},
		{252, 14, expectedR252_N14_MYRSI, expectedR252_N14_NET},
		{152, 100, expectedR152_N100_MYRSI, expectedR152_N100_NET},
	}
	for _, testCase := range cases {
		t.Run(fmt.Sprintf("%d_%d", testCase.rsiLength, testCase.netLength), func(t *testing.T) {
			indicator := newSubject(t, &Params{RsiLength: testCase.rsiLength, NetLength: testCase.netLength})
			warmup := testCase.rsiLength + testCase.netLength - 1
			if indicator.RsiWarmupBars() != testCase.rsiLength || indicator.NetWarmupBars() != warmup ||
				indicator.WarmupBars() != warmup || len(testInput) != 252 ||
				len(testCase.myrsi) != len(testInput) || len(testCase.net) != len(testInput) {
				t.Fatal("unexpected warmup or fixture length")
			}
			for i, sample := range testInput {
				myrsi, net := indicator.Update(sample)
				compare(t, i, myrsi, testCase.myrsi[i])
				compare(t, i, net, testCase.net[i])
				compare(t, i, indicator.MyRSI(), testCase.myrsi[i])
				compare(t, i, indicator.NET(), testCase.net[i])
				if indicator.IsPrimed() != (i >= warmup) {
					t.Fatalf("sample %d: unexpected priming state", i)
				}
			}
		})
	}
}

func TestRsiNetFlatWindowsAndReset(t *testing.T) {
	t.Parallel()
	indicator := newSubject(t, &Params{RsiLength: 1, NetLength: 3})
	for i, sample := range []float64{0, 1, 0, 1, 2, 2} {
		myrsi, net := indicator.Update(sample)
		if i >= 4 {
			compare(t, i, myrsi, 1)
			compare(t, i, net, []float64{2.0 / 3.0, 0}[i-4])
		}
	}
	indicator.Reset()
	if indicator.IsPrimed() || !math.IsNaN(indicator.MyRSI()) || !math.IsNaN(indicator.NET()) {
		t.Fatal("reset should restore warmup")
	}
	for i := range 4 {
		myrsi, net := indicator.Update(-1)
		if i == 3 && (myrsi != 0 || net != 0 || !indicator.IsPrimed()) {
			t.Fatal("flat input did not prime to zero")
		}
	}
	indicator = newSubject(t, DefaultParams())
	for range 2 {
		indicator.Reset()
		for i, sample := range testInput {
			myrsi, net := indicator.Update(sample)
			compare(t, i, myrsi, expectedR14_N14_MYRSI[i])
			compare(t, i, net, expectedR14_N14_NET[i])
		}
	}
}

func TestRsiNetLongWindowWithShortInput(t *testing.T) {
	t.Parallel()
	indicator := newSubject(t, &Params{RsiLength: 1 << 30, NetLength: 2})
	if indicator.WarmupBars() != 1<<30+1 {
		t.Fatal("unexpected warmup")
	}
	for i, sample := range testInput {
		myrsi, net := indicator.Update(sample)
		compare(t, i, myrsi, math.NaN())
		compare(t, i, net, math.NaN())
	}
	if indicator.IsPrimed() {
		t.Fatal("short input primed the long window")
	}
}

func TestRsiNetRankAndArithmeticOrder(t *testing.T) {
	t.Parallel()
	indicator := newSubject(t, &Params{RsiLength: 2, NetLength: 2})
	for _, sample := range []float64{0, 1, 0} {
		indicator.Update(sample)
	}
	if myrsi, net := indicator.Update(1 + 1e-14); myrsi <= 0 || net != 1 {
		t.Fatalf("near ties must retain their rank: %v %v", myrsi, net)
	}

	indicator = newSubject(t, &Params{RsiLength: 3, NetLength: 2})
	for _, sample := range []float64{1 << 53, 1, 1 << 53} {
		indicator.Update(sample)
	}
	if myrsi, _ := indicator.Update(1<<53 + 2); myrsi != 5.551115123125783e-17 {
		t.Fatalf("left-associated MyRSI: got %.17g", myrsi)
	}
	if myrsi, net := indicator.Update(1); myrsi != 0 || net != -1 {
		t.Fatalf("got %v %v, want 0 -1", myrsi, net)
	}
}

func TestRsiNetRejectsInvalidUpdates(t *testing.T) {
	t.Parallel()
	indicator := newSubject(t, &Params{RsiLength: 1, NetLength: 2})
	for _, sample := range []float64{0, 1, -1e308} {
		indicator.Update(sample)
	}
	for _, sample := range []float64{math.NaN(), math.Inf(1), math.Inf(-1), 1e308} {
		if _, _, err := indicator.TryUpdate(sample); err == nil {
			t.Fatalf("accepted invalid sample %g", sample)
		}
		if indicator.MyRSI() != -1 || indicator.NET() != -1 || !indicator.IsPrimed() {
			t.Fatal("rejected input changed state")
		}
	}
	if myrsi, net := indicator.Update(-1e308); myrsi != -1 || net != 0 {
		t.Fatalf("got %v %v, want -1 0", myrsi, net)
	}

	indicator = newSubject(t, &Params{RsiLength: 3, NetLength: 2})
	for _, sample := range []float64{8e307, 1.6e308, 9e307} {
		indicator.Update(sample)
	}
	if _, _, err := indicator.TryUpdate(1.6e308); err == nil || !math.IsNaN(indicator.MyRSI()) {
		t.Fatal("accumulation overflow must preserve warmup")
	}
	if myrsi, _ := indicator.Update(9e307); !isFinite(myrsi) {
		t.Fatal("valid sample did not recover after rejected accumulation")
	}
}

func TestRsiNetEntityInputs(t *testing.T) {
	t.Parallel()
	indicator := newSubject(t, DefaultParams())
	start := time.Date(2020, 12, 1, 0, 0, 0, 0, time.UTC)
	checkOutputs := func(i int, output core.Output, stamp time.Time, myrsi, net float64) {
		t.Helper()
		if len(output) != 2 {
			t.Fatalf("got %d outputs, want 2", len(output))
		}
		for j, expected := range []float64{myrsi, net} {
			scalar, ok := output[j].(entities.Scalar)
			if !ok || !scalar.Time.Equal(stamp) {
				t.Fatalf("output %d has wrong type or timestamp: %v", j, output[j])
			}
			compare(t, i, scalar.Value, expected)
		}
	}
	for i, closePrice := range testInput {
		stamp := start.AddDate(0, 0, i)
		output := indicator.UpdateBar(&entities.Bar{
			Time: stamp, Open: testOpen[i], High: testHigh[i], Low: testLow[i], Close: closePrice,
		})
		checkOutputs(i, output, stamp, expectedR14_N14_MYRSI[i], expectedR14_N14_NET[i])
	}

	indicator = newSubject(t, &Params{
		RsiLength: 1, NetLength: 2, BarComponent: entities.BarOpenPrice,
		QuoteComponent: entities.QuoteBidPrice, TradeComponent: entities.TradeVolume,
	})
	checkOutputs(0, indicator.UpdateScalar(&entities.Scalar{Time: start, Value: 1}), start, math.NaN(), math.NaN())
	checkOutputs(1, indicator.UpdateBar(&entities.Bar{Time: start, Open: 2, Close: 0}), start, 1, math.NaN())
	checkOutputs(2, indicator.UpdateQuote(&entities.Quote{Time: start, Bid: 1, Ask: 100}), start, -1, -1)
	checkOutputs(3, indicator.UpdateTrade(&entities.Trade{Time: start, Price: 0, Volume: 2}), start, 1, 1)
}

func TestRsiNetMetadataAndMnemonics(t *testing.T) {
	t.Parallel()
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
		parameters := DefaultParams()
		parameters.BarComponent, parameters.QuoteComponent, parameters.TradeComponent = testCase.bar, testCase.quote, testCase.trade
		metadata := newSubject(t, parameters).Metadata()
		want := "rsin(14, 14" + testCase.suffix + ")"
		if metadata.Identifier != core.RsiNet || metadata.Mnemonic != want || len(metadata.Outputs) != 2 {
			t.Fatalf("unexpected metadata: %+v", metadata)
		}
		for i, kind := range []Output{MyRSI, NET} {
			output := metadata.Outputs[i]
			if output.Kind != int(kind) || output.Shape != shape.Scalar || output.Mnemonic != want+" "+kind.String() {
				t.Fatalf("unexpected output metadata: %+v", output)
			}
		}
	}
}
