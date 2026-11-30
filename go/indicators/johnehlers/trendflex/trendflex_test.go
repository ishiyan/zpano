//nolint:testpackage
package trendflex

import (
	"math"
	"testing"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
	"zpano/indicators/core/outputs/shape"
)

const fixtureTolerance = 5e-13

func assertCloseOrNaN(t *testing.T, index int, got, want, tolerance float64) {
	t.Helper()

	if math.IsNaN(want) {
		if !math.IsNaN(got) {
			t.Fatalf("bar %d: got %.17g, want NaN", index, got)
		}
		return
	}
	if math.IsNaN(got) {
		t.Fatalf("bar %d: got NaN, want %.17g", index, want)
	}
	scale := math.Max(math.Abs(got), math.Abs(want))
	allowed := math.Max(tolerance, tolerance*scale)
	if math.Abs(got-want) > allowed {
		t.Fatalf("bar %d: got %.17g, want %.17g (diff %.3e > %.3e)", index, got, want, math.Abs(got-want), allowed)
	}
}

func TestReferenceFixtures(t *testing.T) {
	t.Parallel()

	cases := []struct {
		name     string
		length   int
		expected []float64
	}{
		{"L20", 20, expectedL20},
		{"L2", 2, expectedL2},
		{"L3", 3, expectedL3},
		{"L5", 5, expectedL5},
		{"L8", 8, expectedL8},
		{"L10", 10, expectedL10},
		{"L14", 14, expectedL14},
		{"L30", 30, expectedL30},
		{"L50", 50, expectedL50},
		{"L126", 126, expectedL126},
		{"L250", 250, expectedL250},
		{"L251", 251, expectedL251},
	}

	if len(testInput) != 252 {
		t.Fatalf("len(testInput) = %d, want 252", len(testInput))
	}

	for _, testCase := range cases {
		testCase := testCase
		t.Run(testCase.name, func(t *testing.T) {
			t.Parallel()

			indicator, err := NewTrendflex(&Params{Length: testCase.length})
			if err != nil {
				t.Fatalf("NewTrendflex(%d) failed: %v", testCase.length, err)
			}
			if indicator.WarmupBars() != testCase.length+1 {
				t.Fatalf("WarmupBars() = %d, want %d", indicator.WarmupBars(), testCase.length+1)
			}

			for index, closePrice := range testInput {
				got := indicator.Update(closePrice)
				wantPrimed := index > testCase.length
				if indicator.IsPrimed() != wantPrimed {
					t.Fatalf("bar %d: IsPrimed() = %v, want %v", index, indicator.IsPrimed(), wantPrimed)
				}
				if index <= testCase.length && indicator.State().MeanSquare != 0.0 {
					t.Fatalf("bar %d: MeanSquare = %v, want 0.0", index, indicator.State().MeanSquare)
				}
				if index == testCase.length+1 {
					assertCloseOrNaN(t, index, math.Abs(got), 5.0, 1e-13)
				}
				assertCloseOrNaN(t, index, got, testCase.expected[index], fixtureTolerance)
			}
		})
	}

	boundary, err := NewTrendflex(&Params{Length: 251})
	if err != nil {
		t.Fatalf("NewTrendflex(251) failed: %v", err)
	}
	for index, closePrice := range testInput {
		if got := boundary.Update(closePrice); !math.IsNaN(got) {
			t.Fatalf("bar %d: got %v, want NaN", index, got)
		}
	}
	if boundary.IsPrimed() {
		t.Fatal("expected unprimed after 252 samples for Length=251")
	}
	if got := boundary.Update(testInput[len(testInput)-1]); !isFiniteFloat(got) {
		t.Fatalf("253rd sample: got %v, want finite value", got)
	}
	if !boundary.IsPrimed() {
		t.Fatal("expected primed after 253rd sample for Length=251")
	}
}

func TestMetadataAndMnemonics(t *testing.T) {
	t.Parallel()

	defaultIndicator, err := NewTrendflexDefault()
	if err != nil {
		t.Fatalf("NewTrendflexDefault failed: %v", err)
	}

	meta := defaultIndicator.Metadata()
	if meta.Identifier != core.Trendflex {
		t.Fatalf("Identifier = %v, want %v", meta.Identifier, core.Trendflex)
	}
	if meta.Mnemonic != "trfl(20)" {
		t.Fatalf("Mnemonic = %q, want %q", meta.Mnemonic, "trfl(20)")
	}
	if meta.Description != "Trendflex trfl(20)" {
		t.Fatalf("Description = %q, want %q", meta.Description, "Trendflex trfl(20)")
	}
	if len(meta.Outputs) != 1 {
		t.Fatalf("len(Outputs) = %d, want 1", len(meta.Outputs))
	}
	if meta.Outputs[0].Kind != int(Value) {
		t.Fatalf("Outputs[0].Kind = %d, want %d", meta.Outputs[0].Kind, int(Value))
	}
	if meta.Outputs[0].Shape != shape.Scalar {
		t.Fatalf("Outputs[0].Shape = %v, want %v", meta.Outputs[0].Shape, shape.Scalar)
	}
	if meta.Outputs[0].Mnemonic != "trfl(20)" {
		t.Fatalf("Outputs[0].Mnemonic = %q, want %q", meta.Outputs[0].Mnemonic, "trfl(20)")
	}
	if meta.Outputs[0].Description != "Trendflex trfl(20)" {
		t.Fatalf("Outputs[0].Description = %q, want %q", meta.Outputs[0].Description, "Trendflex trfl(20)")
	}

	const length = 14
	subtests := []struct {
		name     string
		params   Params
		mnemonic string
		desc     string
	}{
		{"all components zero", Params{Length: length}, "trfl(14)", "Trendflex trfl(14)"},
		{"only bar component set", Params{Length: length, BarComponent: entities.BarMedianPrice}, "trfl(14, hl/2)", "Trendflex trfl(14, hl/2)"},
		{"only quote component set", Params{Length: length, QuoteComponent: entities.QuoteBidPrice}, "trfl(14, b)", "Trendflex trfl(14, b)"},
		{"only trade component set", Params{Length: length, TradeComponent: entities.TradeVolume}, "trfl(14, v)", "Trendflex trfl(14, v)"},
		{"bar and quote components set", Params{Length: length, BarComponent: entities.BarOpenPrice, QuoteComponent: entities.QuoteBidPrice}, "trfl(14, o, b)", "Trendflex trfl(14, o, b)"},
		{"bar and trade components set", Params{Length: length, BarComponent: entities.BarHighPrice, TradeComponent: entities.TradeVolume}, "trfl(14, h, v)", "Trendflex trfl(14, h, v)"},
		{"quote and trade components set", Params{Length: length, QuoteComponent: entities.QuoteAskPrice, TradeComponent: entities.TradeVolume}, "trfl(14, a, v)", "Trendflex trfl(14, a, v)"},
	}

	for _, sub := range subtests {
		sub := sub
		t.Run(sub.name, func(t *testing.T) {
			t.Parallel()

			indicator, createErr := NewTrendflex(&sub.params)
			if createErr != nil {
				t.Fatalf("NewTrendflex failed: %v", createErr)
			}
			if indicator.LineIndicator.Mnemonic != sub.mnemonic {
				t.Fatalf("Mnemonic = %q, want %q", indicator.LineIndicator.Mnemonic, sub.mnemonic)
			}
			if indicator.LineIndicator.Description != sub.desc {
				t.Fatalf("Description = %q, want %q", indicator.LineIndicator.Description, sub.desc)
			}
		})
	}
}

func TestEntityUpdateRoutingParity(t *testing.T) {
	t.Parallel()

	viaBar, _ := NewTrendflex(&Params{Length: 14, BarComponent: entities.BarOpenPrice})
	viaScalar, _ := NewTrendflex(&Params{Length: 14})
	viaQuote, _ := NewTrendflex(&Params{Length: 14, QuoteComponent: entities.QuoteMidPrice})
	viaTrade, _ := NewTrendflex(&Params{Length: 14, TradeComponent: entities.TradePrice})

	baseTime := time.Date(2026, time.January, 1, 0, 0, 0, 0, time.UTC)
	for index := 0; index < 64; index++ {
		sample := testOpen[index]
		stamp := baseTime.Add(time.Duration(index) * time.Minute)
		barEntity := entities.Bar{
			Time: stamp, Open: sample, High: testHigh[index], Low: testLow[index], Close: testInput[index], Volume: 1000,
		}
		scalarEntity := entities.Scalar{Time: stamp, Value: sample}
		quoteEntity := entities.Quote{Time: stamp, Bid: sample - 0.25, Ask: sample + 0.25, BidSize: 10, AskSize: 10}
		tradeEntity := entities.Trade{Time: stamp, Price: sample, Volume: 50}

		barOut := viaBar.UpdateBar(&barEntity)[0].(entities.Scalar)
		scalarOut := viaScalar.UpdateScalar(&scalarEntity)[0].(entities.Scalar)
		quoteOut := viaQuote.UpdateQuote(&quoteEntity)[0].(entities.Scalar)
		tradeOut := viaTrade.UpdateTrade(&tradeEntity)[0].(entities.Scalar)

		assertCloseOrNaN(t, index, barOut.Value, scalarOut.Value, 0)
		assertCloseOrNaN(t, index, quoteOut.Value, scalarOut.Value, 0)
		assertCloseOrNaN(t, index, tradeOut.Value, scalarOut.Value, 0)
	}
}

func TestLinearTrendRetentionAndScaleEquivariance(t *testing.T) {
	t.Parallel()

	ramp, err := NewTrendflex(&Params{Length: 20})
	if err != nil {
		t.Fatalf("NewTrendflex(20) failed: %v", err)
	}
	settled := math.NaN()
	for step := 0; step < 300; step++ {
		settled = ramp.Update(100.0 + 2.0*float64(step))
	}
	assertCloseOrNaN(t, 299, ramp.State().RawAverage, 21.0, 1e-11)
	assertCloseOrNaN(t, 299, settled, 1.0, 1e-4)

	baseIndicator, _ := NewTrendflex(&Params{Length: 20})
	baseline := make([]float64, len(testInput))
	for index, closePrice := range testInput {
		baseline[index] = baseIndicator.Update(closePrice)
	}
	for _, factor := range []float64{8.0, 0.5, -1.0} {
		scaled, _ := NewTrendflex(&Params{Length: 20})
		sign := 1.0
		if factor < 0.0 {
			sign = -1.0
		}
		for index, closePrice := range testInput {
			assertCloseOrNaN(t, index, scaled.Update(factor*closePrice), sign*baseline[index], 1e-14)
		}
	}
}

func TestResetNaNSkipOverflowZeroMSAndValidation(t *testing.T) {
	t.Parallel()

	indicator, err := NewTrendflex(&Params{Length: 10})
	if err != nil {
		t.Fatalf("NewTrendflex(10) failed: %v", err)
	}

	for index, closePrice := range testInput {
		if index == 0 || index == 2 || index == 11 || index == 50 {
			beforeState := indicator.State()
			beforeSeen := indicator.SamplesSeen()
			if got := indicator.Update(math.NaN()); !math.IsNaN(got) {
				t.Fatalf("NaN update returned %v, want NaN", got)
			}
			if indicator.SamplesSeen() != beforeSeen {
				t.Fatalf("SamplesSeen mutated on NaN: got %d, want %d", indicator.SamplesSeen(), beforeSeen)
			}
			if indicator.State().MeanSquare != beforeState.MeanSquare {
				t.Fatalf("MeanSquare mutated on NaN")
			}
		}
		assertCloseOrNaN(t, index, indicator.Update(closePrice), expectedL10[index], fixtureTolerance)
	}

	if _, infErr := indicator.TryUpdate(math.Inf(1)); infErr == nil {
		t.Fatal("expected error for +Inf")
	}
	if _, infErr := indicator.TryUpdate(math.Inf(-1)); infErr == nil {
		t.Fatal("expected error for -Inf")
	}

	overflowProbe, _ := NewTrendflex(&Params{Length: 2})
	_ = overflowProbe.Update(1e308)
	if _, overflowErr := overflowProbe.TryUpdate(1e308); overflowErr == nil {
		t.Fatal("expected overflow error on 1e308 + 1e308")
	}
	if overflowProbe.SamplesSeen() != 1 {
		t.Fatalf("SamplesSeen = %d, want 1 after rejected overflow", overflowProbe.SamplesSeen())
	}

	indicator.Reset()
	if indicator.IsPrimed() || indicator.SamplesSeen() != 0 {
		t.Fatal("Reset did not clear priming or sample count")
	}
	for index, closePrice := range testInput {
		assertCloseOrNaN(t, index, indicator.Update(closePrice), expectedL10[index], fixtureTolerance)
	}

	zeroStream, _ := NewTrendflex(&Params{Length: 2})
	_ = zeroStream.Update(0.0)
	_ = zeroStream.Update(0.0)
	_ = zeroStream.Update(0.0)
	if got := zeroStream.Update(0.0); got != 0.0 {
		t.Fatalf("zero stream output = %v, want 0.0", got)
	}
	zeroStream.lastOutput = 1.25
	if got := zeroStream.Update(0.0); got != 1.25 {
		t.Fatalf("zero-MS persistent output = %v, want 1.25", got)
	}

	unitLength, err := NewTrendflex(&Params{Length: 1})
	if err != nil {
		t.Fatalf("NewTrendflex(1) failed: %v", err)
	}
	if unitLength.WarmupBars() != 2 {
		t.Fatalf("Length=1 WarmupBars() = %d, want 2", unitLength.WarmupBars())
	}
	_ = unitLength.Update(10.0)
	_ = unitLength.Update(12.0)
	assertCloseOrNaN(t, 2, unitLength.Update(15.0), 5.0, 1e-13)

	if _, nilErr := NewTrendflex(nil); nilErr == nil {
		t.Fatal("expected error for nil params")
	}
	for _, badLength := range []int{0, -1, math.MaxInt32} {
		if _, badErr := NewTrendflex(&Params{Length: badLength}); badErr == nil {
			t.Fatalf("expected error for Length=%d", badLength)
		}
	}
	if _, badCompErr := NewTrendflex(&Params{Length: 20, BarComponent: entities.BarComponent(999)}); badCompErr == nil {
		t.Fatal("expected error for invalid BarComponent")
	}
}
