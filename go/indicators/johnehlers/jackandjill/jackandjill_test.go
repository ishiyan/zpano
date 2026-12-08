//nolint:testpackage
package jackandjill

import (
	"math"
	"testing"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
	"zpano/indicators/core/outputs"
	"zpano/indicators/core/outputs/shape"
)

const (
	// fixtureTolerance bounds the closed-loop positive-feedback amplification of 1-ulp
	// differences between Go's pure-Go math.Exp/math.Cos and C libm (max ~7.06e-10 on P60_R81).
	fixtureTolerance = 1e-9
	// oracleTolerance verifies exact parity against an independent batch oracle in Go.
	oracleTolerance = 1e-14
)

func chronologicalOracle(closes []float64, period0 float64, rmsLength int) []JackAndJillResult {
	jackHistory := make([]float64, 0, len(closes))
	jillHistory := make([]float64, 0, len(closes))
	jackDiffs := make([]float64, 0, len(closes))
	jillDiffs := make([]float64, 0, len(closes))

	jackPeriod := period0
	jillPeriod := period0
	jackRms := 0.0
	jillRms := 0.0
	jackRoc := 0.0
	jillRoc := 0.0

	results := make([]JackAndJillResult, 0, len(closes))
	for barIndex, price := range closes {
		var jackVal, jillVal float64
		if barIndex+1 < 4 {
			jackVal = price
			jillVal = price
		} else {
			previousPrice := closes[barIndex-1]
			omegaJack := float64(float64(math.Sqrt(2.0)*math.Pi) / jackPeriod)
			qJack := math.Exp(-omegaJack)
			c1Jack := float64(float64(2.0*qJack) * math.Cos(omegaJack))
			c2Jack := float64(qJack * qJack)
			a0Jack := float64(float64(float64(1.0-c1Jack)+c2Jack) / 2.0)
			jackVal = float64(float64(float64(a0Jack*float64(price+previousPrice))+float64(c1Jack*jackHistory[barIndex-1])) - float64(c2Jack*jackHistory[barIndex-2]))

			omegaJill := float64(float64(math.Sqrt(2.0)*math.Pi) / jillPeriod)
			qJill := math.Exp(-omegaJill)
			c1Jill := float64(float64(2.0*qJill) * math.Cos(omegaJill))
			c2Jill := float64(qJill * qJill)
			a0Jill := float64(float64(float64(1.0-c1Jill)+c2Jill) / 2.0)
			jillVal = float64(float64(float64(a0Jill*float64(price+previousPrice))+float64(c1Jill*jillHistory[barIndex-1])) - float64(c2Jill*jillHistory[barIndex-2]))
		}
		jackHistory = append(jackHistory, jackVal)
		jillHistory = append(jillHistory, jillVal)

		if barIndex == 0 {
			results = append(results, unavailableOutput())
			continue
		}

		jackDiff := float64(jackVal - jackHistory[barIndex-1])
		jillDiff := float64(jillVal - jillHistory[barIndex-1])
		jackDiffs = append(jackDiffs, jackDiff)
		jillDiffs = append(jillDiffs, jillDiff)

		if len(jackDiffs) < rmsLength {
			results = append(results, unavailableOutput())
			continue
		}

		jackSumSq := 0.0
		jillSumSq := 0.0
		for offset := 0; offset < rmsLength; offset++ {
			jd := jackDiffs[len(jackDiffs)-1-offset]
			ld := jillDiffs[len(jillDiffs)-1-offset]
			jackSumSq = float64(jackSumSq + float64(jd*jd))
			jillSumSq = float64(jillSumSq + float64(ld*ld))
		}
		if jackSumSq != 0.0 {
			jackRms = math.Sqrt(float64(jackSumSq / float64(rmsLength)))
		}
		if jillSumSq != 0.0 {
			jillRms = math.Sqrt(float64(jillSumSq / float64(rmsLength)))
		}
		if jackRms != 0.0 {
			jackRoc = math.Abs(float64(jackDiff / jackRms))
		}
		if jackRoc > 2.0 {
			jackRoc = 2.0
		}
		if jillRms != 0.0 {
			jillRoc = math.Abs(float64(jillDiff / jillRms))
		}
		if jillRoc > 2.0 {
			jillRoc = 2.0
		}
		jackFactor := float64(1.0 - float64(0.5*jackRoc))
		jackPeriod = math.Max(2.0, float64(float64(period0*jackFactor)*jackFactor))
		jillFactor := float64(1.0 + float64(0.5*jillRoc))
		jillPeriod = float64(float64(period0*jillFactor) * jillFactor)

		results = append(results, JackAndJillResult{
			Jack: jackVal,
			Jill: jillVal,
			Osc:  float64(jackVal - jillVal),
		})
	}
	return results
}

type referenceCase struct {
	name         string
	params       Params
	expectedJack []float64
	expectedJill []float64
	expectedOsc  []float64
}

func allReferenceCases() []referenceCase {
	return []referenceCase{
		{"P20_R81", Params{Period0: 20, RmsLength: 81}, expectedP20_R81_JACK, expectedP20_R81_JILL, expectedP20_R81_OSC},
		{"P2_R81", Params{Period0: 2, RmsLength: 81}, expectedP2_R81_JACK, expectedP2_R81_JILL, expectedP2_R81_OSC},
		{"P4_R81", Params{Period0: 4, RmsLength: 81}, expectedP4_R81_JACK, expectedP4_R81_JILL, expectedP4_R81_OSC},
		{"P7_5_R15", Params{Period0: 7.5, RmsLength: 15}, expectedP7_5_R15_JACK, expectedP7_5_R15_JILL, expectedP7_5_R15_OSC},
		{"P10_R81", Params{Period0: 10, RmsLength: 81}, expectedP10_R81_JACK, expectedP10_R81_JILL, expectedP10_R81_OSC},
		{"P12_R81", Params{Period0: 12, RmsLength: 81}, expectedP12_R81_JACK, expectedP12_R81_JILL, expectedP12_R81_OSC},
		{"P12_5_R81", Params{Period0: 12.5, RmsLength: 81}, expectedP12_5_R81_JACK, expectedP12_5_R81_JILL, expectedP12_5_R81_OSC},
		{"P14_R20", Params{Period0: 14, RmsLength: 20}, expectedP14_R20_JACK, expectedP14_R20_JILL, expectedP14_R20_OSC},
		{"P30_R81", Params{Period0: 30, RmsLength: 81}, expectedP30_R81_JACK, expectedP30_R81_JILL, expectedP30_R81_OSC},
		{"P40_R81", Params{Period0: 40, RmsLength: 81}, expectedP40_R81_JACK, expectedP40_R81_JILL, expectedP40_R81_OSC},
		{"P60_R81", Params{Period0: 60, RmsLength: 81}, expectedP60_R81_JACK, expectedP60_R81_JILL, expectedP60_R81_OSC},
		{"P120_R81", Params{Period0: 120, RmsLength: 81}, expectedP120_R81_JACK, expectedP120_R81_JILL, expectedP120_R81_OSC},
		{"P20_R1", Params{Period0: 20, RmsLength: 1}, expectedP20_R1_JACK, expectedP20_R1_JILL, expectedP20_R1_OSC},
		{"P20_R2", Params{Period0: 20, RmsLength: 2}, expectedP20_R2_JACK, expectedP20_R2_JILL, expectedP20_R2_OSC},
		{"P20_R10", Params{Period0: 20, RmsLength: 10}, expectedP20_R10_JACK, expectedP20_R10_JILL, expectedP20_R10_OSC},
		{"P20_R20", Params{Period0: 20, RmsLength: 20}, expectedP20_R20_JACK, expectedP20_R20_JILL, expectedP20_R20_OSC},
		{"P20_R50", Params{Period0: 20, RmsLength: 50}, expectedP20_R50_JACK, expectedP20_R50_JILL, expectedP20_R50_OSC},
		{"P20_R120", Params{Period0: 20, RmsLength: 120}, expectedP20_R120_JACK, expectedP20_R120_JILL, expectedP20_R120_OSC},
		{"P20_R251", Params{Period0: 20, RmsLength: 251}, expectedP20_R251_JACK, expectedP20_R251_JILL, expectedP20_R251_OSC},
		{"P20_R252", Params{Period0: 20, RmsLength: 252}, expectedP20_R252_JACK, expectedP20_R252_JILL, expectedP20_R252_OSC},
	}
}

func assertCloseOrNaN(t *testing.T, actual, expected, tolerance float64, label string) {
	t.Helper()
	if math.IsNaN(expected) {
		if !math.IsNaN(actual) {
			t.Fatalf("%s: expected NaN, got %.17g", label, actual)
		}
		return
	}
	if math.IsNaN(actual) {
		t.Fatalf("%s: expected %.17g, got NaN", label, expected)
	}
	scale := math.Max(1.0, math.Abs(expected))
	diff := math.Abs(actual - expected)
	if diff > tolerance*scale {
		t.Fatalf("%s: expected %.17g, got %.17g (diff %.17g)", label, expected, actual, diff)
	}
}

func TestJackAndJillAllTwentyReferenceCases(t *testing.T) {
	t.Parallel()

	cases := allReferenceCases()
	if len(cases) != 20 {
		t.Fatalf("expected 20 reference cases, got %d", len(cases))
	}

	for _, testCase := range cases {
		t.Run(testCase.name, func(t *testing.T) {
			t.Parallel()
			params := testCase.params
			indicator, err := NewJackAndJill(&params)
			if err != nil {
				t.Fatalf("NewJackAndJill failed: %v", err)
			}
			if indicator.WarmupBars() != params.RmsLength {
				t.Fatalf("WarmupBars() = %d, want %d", indicator.WarmupBars(), params.RmsLength)
			}

			oracle := chronologicalOracle(testInput, params.Period0, params.RmsLength)
			for barIndex, closePrice := range testInput {
				computed := indicator.Update(closePrice)
				assertCloseOrNaN(t, computed.Jack, testCase.expectedJack[barIndex], fixtureTolerance, "jack")
				assertCloseOrNaN(t, computed.Jill, testCase.expectedJill[barIndex], fixtureTolerance, "jill")
				assertCloseOrNaN(t, computed.Osc, testCase.expectedOsc[barIndex], fixtureTolerance, "osc")
				assertCloseOrNaN(t, computed.Jack, oracle[barIndex].Jack, oracleTolerance, "oracle.jack")
				assertCloseOrNaN(t, computed.Jill, oracle[barIndex].Jill, oracleTolerance, "oracle.jill")
				assertCloseOrNaN(t, computed.Osc, oracle[barIndex].Osc, oracleTolerance, "oracle.osc")
				wantPrimed := barIndex >= params.RmsLength
				if indicator.IsPrimed() != wantPrimed {
					t.Fatalf("bar %d: IsPrimed() = %v, want %v", barIndex, indicator.IsPrimed(), wantPrimed)
				}
			}
		})
	}
}

func TestJackAndJillMetadataDescriptorAndMnemonics(t *testing.T) {
	t.Parallel()

	defaults := DefaultParams()
	if got := defaults.Mnemonic(); got != "jnj(20, 81)" {
		t.Fatalf("Mnemonic() = %q, want %q", got, "jnj(20, 81)")
	}
	if got := defaults.JillMnemonic(); got != "jnj-jill(20, 81)" {
		t.Fatalf("JillMnemonic() = %q, want %q", got, "jnj-jill(20, 81)")
	}
	if got := defaults.OscMnemonic(); got != "jnj-osc(20, 81)" {
		t.Fatalf("OscMnemonic() = %q, want %q", got, "jnj-osc(20, 81)")
	}
	if got := defaults.BandMnemonic(); got != "jnj-band(20, 81)" {
		t.Fatalf("BandMnemonic() = %q, want %q", got, "jnj-band(20, 81)")
	}

	custom := Params{
		Period0:        12.5,
		RmsLength:      20,
		BarComponent:   entities.BarMedianPrice,
		QuoteComponent: entities.QuoteWeightedPrice,
		TradeComponent: entities.TradeVolume,
	}
	if got := custom.Mnemonic(); got != "jnj(12.5, 20, hl/2, (bbs+aas)/(bs+as), v)" {
		t.Fatalf("custom Mnemonic() = %q", got)
	}

	indicator, err := NewJackAndJillDefault()
	if err != nil {
		t.Fatalf("NewJackAndJillDefault failed: %v", err)
	}
	meta := indicator.Metadata()
	if meta.Identifier != core.JackAndJill {
		t.Fatalf("Identifier = %v, want %v", meta.Identifier, core.JackAndJill)
	}
	if meta.Mnemonic != "jnj(20, 81)" {
		t.Fatalf("Mnemonic = %q, want %q", meta.Mnemonic, "jnj(20, 81)")
	}
	if meta.Description != "Jack and Jill jnj(20, 81)" {
		t.Fatalf("Description = %q", meta.Description)
	}
	if len(meta.Outputs) != 4 {
		t.Fatalf("len(Outputs) = %d, want 4", len(meta.Outputs))
	}
	if meta.Outputs[0].Kind != int(Jack) || meta.Outputs[0].Shape != shape.Scalar {
		t.Fatalf("output 0 mismatch: %+v", meta.Outputs[0])
	}
	if meta.Outputs[1].Kind != int(Jill) || meta.Outputs[1].Shape != shape.Scalar || meta.Outputs[1].Description != "Jack and Jill contra-adaptive smoother jnj-jill(20, 81)" {
		t.Fatalf("output 1 mismatch: %+v", meta.Outputs[1])
	}
	if meta.Outputs[2].Kind != int(Osc) || meta.Outputs[2].Shape != shape.Scalar || meta.Outputs[2].Description != "Jack and Jill oscillator jnj-osc(20, 81)" {
		t.Fatalf("output 2 mismatch: %+v", meta.Outputs[2])
	}
	if meta.Outputs[3].Kind != int(Band) || meta.Outputs[3].Shape != shape.Band || meta.Outputs[3].Description != "Jack and Jill band jnj-band(20, 81)" {
		t.Fatalf("output 3 mismatch: %+v", meta.Outputs[3])
	}

	desc, ok := core.DescriptorOf(core.JackAndJill)
	if !ok {
		t.Fatalf("DescriptorOf(core.JackAndJill) not found")
	}
	if desc.Family != "John Ehlers" || desc.Adaptivity != core.Adaptive || desc.InputRequirement != core.ScalarInput || desc.VolumeUsage != core.NoVolume {
		t.Fatalf("unexpected descriptor: %+v", desc)
	}
}

func TestJackAndJillEntityUpdatesAndStateSafety(t *testing.T) {
	t.Parallel()

	params := &Params{Period0: 7.5, RmsLength: 15}
	barInd, err := NewJackAndJill(params)
	if err != nil {
		t.Fatalf("NewJackAndJill failed: %v", err)
	}
	scalarInd, _ := NewJackAndJill(params)
	quoteInd, _ := NewJackAndJill(params)
	tradeInd, _ := NewJackAndJill(params)

	baseTime := time.Date(2026, time.January, 1, 0, 0, 0, 0, time.UTC)
	for barIndex := 0; barIndex < 40; barIndex++ {
		timestamp := baseTime.AddDate(0, 0, barIndex)
		closePrice := testInput[barIndex]
		barOut := barInd.UpdateBar(&entities.Bar{
			Time:   timestamp,
			Open:   testOpen[barIndex],
			High:   testHigh[barIndex],
			Low:    testLow[barIndex],
			Close:  closePrice,
			Volume: 1000.0,
		})
		scalarOut := scalarInd.UpdateScalar(&entities.Scalar{Time: timestamp, Value: closePrice})
		quoteOut := quoteInd.UpdateQuote(&entities.Quote{Time: timestamp, Bid: closePrice - 0.5, Ask: closePrice + 0.5, BidSize: 10, AskSize: 10})
		tradeOut := tradeInd.UpdateTrade(&entities.Trade{Time: timestamp, Price: closePrice, Volume: 50})

		bandItem, ok := barOut[3].(*outputs.Band)
		if !ok {
			t.Fatalf("expected *outputs.Band, got %T", barOut[3])
		}
		if barIndex < 15 {
			if !bandItem.IsEmpty() {
				t.Fatalf("bar %d: expected empty band", barIndex)
			}
		} else {
			if bandItem.IsEmpty() {
				t.Fatalf("bar %d: expected non-empty band", barIndex)
			}
			wantLower := math.Min(expectedP7_5_R15_JACK[barIndex], expectedP7_5_R15_JILL[barIndex])
			wantUpper := math.Max(expectedP7_5_R15_JACK[barIndex], expectedP7_5_R15_JILL[barIndex])
			assertCloseOrNaN(t, bandItem.Lower, wantLower, fixtureTolerance, "band.Lower")
			assertCloseOrNaN(t, bandItem.Upper, wantUpper, fixtureTolerance, "band.Upper")
		}

		for channel := 0; channel < 3; channel++ {
			bs := barOut[channel].(entities.Scalar)
			ss := scalarOut[channel].(entities.Scalar)
			qs := quoteOut[channel].(entities.Scalar)
			ts := tradeOut[channel].(entities.Scalar)
			assertCloseOrNaN(t, ss.Value, bs.Value, oracleTolerance, "scalar")
			assertCloseOrNaN(t, qs.Value, bs.Value, oracleTolerance, "quote")
			assertCloseOrNaN(t, ts.Value, bs.Value, oracleTolerance, "trade")
		}
	}

	snapshot := barInd.State()
	nanOut, err := barInd.TryUpdate(math.NaN())
	if err != nil || !math.IsNaN(nanOut.Jack) || barInd.State() != snapshot {
		t.Fatalf("NaN sample mutated state or errored: err=%v, out=%+v", err, nanOut)
	}

	if _, err := barInd.TryUpdate(math.Inf(1)); err == nil || barInd.State() != snapshot {
		t.Fatalf("+Inf should fail without mutating state")
	}

	overflowInd, _ := NewJackAndJill(&Params{Period0: 20, RmsLength: 1})
	overflowInd.Update(1e200)
	overflowSnap := overflowInd.State()
	if _, err := overflowInd.TryUpdate(-1e200); err == nil || overflowInd.State() != overflowSnap {
		t.Fatalf("sumSq overflow should fail without mutating state")
	}

	barInd.Reset()
	if barInd.IsPrimed() || barInd.SamplesSeen() != 0 {
		t.Fatalf("Reset did not clear priming state")
	}

	for _, bad := range []Params{
		{Period0: 1.999, RmsLength: 81},
		{Period0: math.NaN(), RmsLength: 81},
		{Period0: math.Inf(1), RmsLength: 81},
		{Period0: 20, RmsLength: 0},
		{Period0: 20, RmsLength: -1},
	} {
		candidate := bad
		if _, err := NewJackAndJill(&candidate); err == nil {
			t.Errorf("expected error for invalid params %+v", bad)
		}
	}
}
