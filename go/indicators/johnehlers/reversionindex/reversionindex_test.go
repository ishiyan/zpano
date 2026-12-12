//nolint:testpackage
package reversionindex

import (
	"math"
	"sync"
	"testing"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
	"zpano/indicators/core/outputs"
	"zpano/indicators/core/outputs/shape"
)

const epsilon = 1e-13

func assertCloseOrNaN(t *testing.T, got, want float64, label string, index int) {
	t.Helper()
	if math.IsNaN(want) {
		if !math.IsNaN(got) {
			t.Fatalf("%s[%d] = %v, want NaN", label, index, got)
		}
		return
	}
	if math.IsNaN(got) {
		t.Fatalf("%s[%d] = NaN, want %.15f", label, index, want)
	}
	if diff := math.Abs(got - want); diff > epsilon {
		t.Fatalf("%s[%d] = %.15f, want %.15f (diff %e > %e)", label, index, got, want, diff, epsilon)
	}
}

func TestReversionIndexReferenceGrid(t *testing.T) {
	t.Parallel()

	if len(testInput) != 252 || len(testOpen) != 252 || len(testHigh) != 252 || len(testLow) != 252 {
		t.Fatalf("unexpected test input lengths: %d/%d/%d/%d", len(testInput), len(testOpen), len(testHigh), len(testLow))
	}

	cases := []struct {
		name          string
		length        int
		smoothPeriod  float64
		triggerPeriod float64
		wantRatio     []float64
		wantSmooth    []float64
		wantTrigger   []float64
	}{
		{"L20_S8_T4", 20, 8, 4, expectedL20_S8_T4_RATIO, expectedL20_S8_T4_SMOOTH, expectedL20_S8_T4_TRIGGER},
		{"L10_S8_T4", 10, 8, 4, expectedL10_S8_T4_RATIO, expectedL10_S8_T4_SMOOTH, expectedL10_S8_T4_TRIGGER},
		{"L1_S8_T4", 1, 8, 4, expectedL1_S8_T4_RATIO, expectedL1_S8_T4_SMOOTH, expectedL1_S8_T4_TRIGGER},
		{"L2_S8_T4", 2, 8, 4, expectedL2_S8_T4_RATIO, expectedL2_S8_T4_SMOOTH, expectedL2_S8_T4_TRIGGER},
		{"L5_S8_T4", 5, 8, 4, expectedL5_S8_T4_RATIO, expectedL5_S8_T4_SMOOTH, expectedL5_S8_T4_TRIGGER},
		{"L14_S8_T4", 14, 8, 4, expectedL14_S8_T4_RATIO, expectedL14_S8_T4_SMOOTH, expectedL14_S8_T4_TRIGGER},
		{"L40_S8_T4", 40, 8, 4, expectedL40_S8_T4_RATIO, expectedL40_S8_T4_SMOOTH, expectedL40_S8_T4_TRIGGER},
		{"L251_S8_T4", 251, 8, 4, expectedL251_S8_T4_RATIO, expectedL251_S8_T4_SMOOTH, expectedL251_S8_T4_TRIGGER},
		{"L252_S8_T4", 252, 8, 4, expectedL252_S8_T4_RATIO, expectedL252_S8_T4_SMOOTH, expectedL252_S8_T4_TRIGGER},
		{"L10_S4_T2", 10, 4, 2, expectedL10_S4_T2_RATIO, expectedL10_S4_T2_SMOOTH, expectedL10_S4_T2_TRIGGER},
		{"L10_S12_T6", 10, 12, 6, expectedL10_S12_T6_RATIO, expectedL10_S12_T6_SMOOTH, expectedL10_S12_T6_TRIGGER},
		{"L10_S16_T8", 10, 16, 8, expectedL10_S16_T8_RATIO, expectedL10_S16_T8_SMOOTH, expectedL10_S16_T8_TRIGGER},
		{"L20_S16_T8", 20, 16, 8, expectedL20_S16_T8_RATIO, expectedL20_S16_T8_SMOOTH, expectedL20_S16_T8_TRIGGER},
		{"L10_S8_T8", 10, 8, 8, expectedL10_S8_T8_RATIO, expectedL10_S8_T8_SMOOTH, expectedL10_S8_T8_TRIGGER},
		{"L10_S4_T8", 10, 4, 8, expectedL10_S4_T8_RATIO, expectedL10_S4_T8_SMOOTH, expectedL10_S4_T8_TRIGGER},
		{"L10_S8_5_T4_5", 10, 8.5, 4.5, expectedL10_S8_5_T4_5_RATIO, expectedL10_S8_5_T4_5_SMOOTH, expectedL10_S8_5_T4_5_TRIGGER},
	}

	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			t.Parallel()

			ind, err := NewReversionIndex(tc.length, tc.smoothPeriod, tc.triggerPeriod)
			if err != nil {
				t.Fatalf("NewReversionIndex failed: %v", err)
			}
			if ind.WarmupBars() != tc.length {
				t.Fatalf("WarmupBars() = %d, want %d", ind.WarmupBars(), tc.length)
			}

			for index, sample := range testInput {
				got := ind.Update(sample)
				assertCloseOrNaN(t, got.Ratio, tc.wantRatio[index], "ratio", index)
				assertCloseOrNaN(t, got.Smooth, tc.wantSmooth[index], "smooth", index)
				assertCloseOrNaN(t, got.Trigger, tc.wantTrigger[index], "trigger", index)
				if index < tc.length && ind.IsPrimed() {
					t.Fatalf("bar %d: expected IsPrimed() == false", index)
				}
				if index >= tc.length && !ind.IsPrimed() {
					t.Fatalf("bar %d: expected IsPrimed() == true", index)
				}
			}
		})
	}
}

func TestReversionIndexMetadataAndMnemonics(t *testing.T) {
	t.Parallel()

	ind, err := NewReversionIndexDefault()
	if err != nil {
		t.Fatalf("NewReversionIndexDefault failed: %v", err)
	}
	meta := ind.Metadata()
	if meta.Identifier != core.ReversionIndex {
		t.Fatalf("Identifier = %v, want %v", meta.Identifier, core.ReversionIndex)
	}
	if meta.Mnemonic != "revi(20, 8, 4)" {
		t.Fatalf("Mnemonic = %q, want %q", meta.Mnemonic, "revi(20, 8, 4)")
	}
	if meta.Description != "Reversion Index revi(20, 8, 4)" {
		t.Fatalf("Description = %q, want %q", meta.Description, "Reversion Index revi(20, 8, 4)")
	}
	if len(meta.Outputs) != 4 {
		t.Fatalf("len(Outputs) = %d, want 4", len(meta.Outputs))
	}
	if meta.Outputs[0].Mnemonic != "revi(20, 8, 4)" || meta.Outputs[0].Shape != shape.Scalar {
		t.Fatalf("output[0] = %+v", meta.Outputs[0])
	}
	if meta.Outputs[1].Mnemonic != "revi-smooth(20, 8, 4)" || meta.Outputs[1].Shape != shape.Scalar {
		t.Fatalf("output[1] = %+v", meta.Outputs[1])
	}
	if meta.Outputs[2].Mnemonic != "revi-trigger(20, 8, 4)" || meta.Outputs[2].Shape != shape.Scalar {
		t.Fatalf("output[2] = %+v", meta.Outputs[2])
	}
	if meta.Outputs[3].Mnemonic != "revi-band(20, 8, 4)" || meta.Outputs[3].Shape != shape.Band {
		t.Fatalf("output[3] = %+v", meta.Outputs[3])
	}

	custom := Params{
		Length:        10,
		SmoothPeriod:  8.5,
		TriggerPeriod: 4.5,
		BarComponent:  entities.BarMedianPrice,
	}
	if got := custom.Mnemonic(); got != "revi(10, 8.5, 4.5, hl/2)" {
		t.Fatalf("custom Mnemonic() = %q, want %q", got, "revi(10, 8.5, 4.5, hl/2)")
	}

	mnemonicCases := []struct {
		name   string
		params Params
		want   string
	}{
		{"all_zero", *DefaultParams(), "revi(20, 8, 4)"},
		{"explicit_defaults", Params{Length: 20, SmoothPeriod: 8, TriggerPeriod: 4, BarComponent: entities.BarClosePrice, QuoteComponent: entities.QuoteMidPrice, TradeComponent: entities.TradePrice}, "revi(20, 8, 4)"},
		{"bar_only", Params{Length: 20, SmoothPeriod: 8, TriggerPeriod: 4, BarComponent: entities.BarMedianPrice}, "revi(20, 8, 4, hl/2)"},
		{"quote_only", Params{Length: 20, SmoothPeriod: 8, TriggerPeriod: 4, QuoteComponent: entities.QuoteBidPrice}, "revi(20, 8, 4, b)"},
		{"trade_only", Params{Length: 20, SmoothPeriod: 8, TriggerPeriod: 4, TradeComponent: entities.TradeVolume}, "revi(20, 8, 4, v)"},
		{"bar_and_quote", Params{Length: 20, SmoothPeriod: 8, TriggerPeriod: 4, BarComponent: entities.BarMedianPrice, QuoteComponent: entities.QuoteBidPrice}, "revi(20, 8, 4, hl/2, b)"},
		{"bar_and_trade", Params{Length: 20, SmoothPeriod: 8, TriggerPeriod: 4, BarComponent: entities.BarMedianPrice, TradeComponent: entities.TradeVolume}, "revi(20, 8, 4, hl/2, v)"},
		{"quote_and_trade", Params{Length: 20, SmoothPeriod: 8, TriggerPeriod: 4, QuoteComponent: entities.QuoteBidPrice, TradeComponent: entities.TradeVolume}, "revi(20, 8, 4, b, v)"},
		{"all_three", Params{Length: 20, SmoothPeriod: 8, TriggerPeriod: 4, BarComponent: entities.BarMedianPrice, QuoteComponent: entities.QuoteBidPrice, TradeComponent: entities.TradeVolume}, "revi(20, 8, 4, hl/2, b, v)"},
	}
	for _, tc := range mnemonicCases {
		t.Run(tc.name, func(t *testing.T) {
			if got := tc.params.Mnemonic(); got != tc.want {
				t.Fatalf("Mnemonic() = %q, want %q", got, tc.want)
			}
		})
	}
}

func TestReversionIndexLiteralExpressionOrderAndEdgeCases(t *testing.T) {
	t.Parallel()

	ind, err := NewReversionIndex(2, 8, 4)
	if err != nil {
		t.Fatal(err)
	}
	var got ReversionIndexResult
	for _, price := range []float64{1e16, 1.0, 2.0} {
		got = ind.Update(price)
	}
	if got.Ratio != -0.9999999999999998 {
		t.Fatalf("literal expression ratio = %.17f, want -0.9999999999999998", got.Ratio)
	}

	for _, dir := range []float64{-1.0, 1.0} {
		retainer, err := NewReversionIndex(1, 8, 4)
		if err != nil {
			t.Fatal(err)
		}
		retainer.Update(10.0)
		first := retainer.Update(10.0 + dir)
		if first.Ratio != dir {
			t.Fatalf("first ratio = %v, want %v", first.Ratio, dir)
		}
		for range 10 {
			step := retainer.Update(10.0 + dir)
			if step.Ratio != dir {
				t.Fatalf("retained ratio = %v, want %v", step.Ratio, dir)
			}
		}
	}

	tiny, err := NewReversionIndex(1, 5e-324, 5e-324)
	if err != nil {
		t.Fatal(err)
	}
	var lastTiny ReversionIndexResult
	for _, v := range []float64{1.0, 2.0, 3.0, 1.0, 4.0} {
		lastTiny = tiny.Update(v)
	}
	if lastTiny.Ratio != 1.0 || lastTiny.Smooth != 0.0 || lastTiny.Trigger != 0.0 {
		t.Fatalf("subnormal result = %+v, want {1, 0, 0}", lastTiny)
	}
}

func TestReversionIndexNaNValidationOverflowResetAndEntities(t *testing.T) {
	t.Parallel()

	if _, err := NewReversionIndexParams(nil); err == nil {
		t.Fatal("expected nil params error")
	}
	for _, bad := range []Params{
		{Length: 0, SmoothPeriod: 8, TriggerPeriod: 4},
		{Length: -1, SmoothPeriod: 8, TriggerPeriod: 4},
		{Length: 10, SmoothPeriod: 0, TriggerPeriod: 4},
		{Length: 10, SmoothPeriod: math.NaN(), TriggerPeriod: 4},
		{Length: 10, SmoothPeriod: math.Inf(1), TriggerPeriod: 4},
		{Length: 10, SmoothPeriod: 8, TriggerPeriod: -1},
	} {
		badCopy := bad
		if _, err := NewReversionIndexParams(&badCopy); err == nil {
			t.Fatalf("expected error for %+v", bad)
		}
	}

	a, _ := NewReversionIndexDefault()
	b, _ := NewReversionIndexDefault()
	for index, price := range testInput[:45] {
		if index == 0 || index == 7 || index == 20 || index == 28 {
			nanRes := a.Update(math.NaN())
			if !math.IsNaN(nanRes.Ratio) || !math.IsNaN(nanRes.Smooth) || !math.IsNaN(nanRes.Trigger) {
				t.Fatalf("NaN update returned %+v", nanRes)
			}
		}
		if _, err := a.TryUpdate(math.Inf(1)); err == nil {
			t.Fatal("expected error on +Inf")
		}
		ra := a.Update(price)
		rb := b.Update(price)
		assertCloseOrNaN(t, ra.Smooth, rb.Smooth, "smooth", index)
		assertCloseOrNaN(t, ra.Trigger, rb.Trigger, "trigger", index)
	}

	overflowInd, _ := NewReversionIndex(1, 8, 4)
	overflowInd.Update(1e308)
	before := overflowInd.State()
	if _, err := overflowInd.TryUpdate(-1e308); err == nil {
		t.Fatal("expected overflow error")
	}
	if overflowInd.State() != before {
		t.Fatalf("state mutated on overflow: got %+v, want %+v", overflowInd.State(), before)
	}

	a.Reset()
	if a.IsPrimed() || a.SamplesSeen() != 0 || !math.IsNaN(a.RatioValue()) {
		t.Fatal("reset did not clear state")
	}

	entityInd, _ := NewReversionIndexParams(&Params{
		Length:         5,
		SmoothPeriod:   8,
		TriggerPeriod:  4,
		BarComponent:   entities.BarMedianPrice,
		QuoteComponent: entities.QuoteMidPrice,
		TradeComponent: entities.TradePrice,
	})
	baseTime := time.Date(2026, 1, 1, 0, 0, 0, 0, time.UTC)
	for index := range 20 {
		ts := baseTime.AddDate(0, 0, index)
		out := entityInd.UpdateBar(&entities.Bar{
			Time:   ts,
			Open:   testOpen[index],
			High:   testHigh[index],
			Low:    testLow[index],
			Close:  testInput[index],
			Volume: 1000,
		})
		if len(out) != 4 {
			t.Fatalf("len(UpdateBar) = %d, want 4", len(out))
		}
		sSmooth := out[1].(entities.Scalar)
		sTrigger := out[2].(entities.Scalar)
		band := out[3].(*outputs.Band)
		if index < 5 {
			if !band.IsEmpty() {
				t.Fatalf("bar %d: expected empty band", index)
			}
		} else {
			if band.IsEmpty() || band.Lower != math.Min(sSmooth.Value, sTrigger.Value) || band.Upper != math.Max(sSmooth.Value, sTrigger.Value) {
				t.Fatalf("bar %d: unexpected band %+v", index, band)
			}
		}
	}

	var wg sync.WaitGroup
	for g := range 4 {
		wg.Add(1)
		go func(offset int) {
			defer wg.Done()
			for i := range 50 {
				_ = entityInd.Update(testInput[(i+offset)%len(testInput)])
				_ = entityInd.IsPrimed()
				_ = entityInd.LastOutput()
			}
		}(g)
	}
	wg.Wait()
}
