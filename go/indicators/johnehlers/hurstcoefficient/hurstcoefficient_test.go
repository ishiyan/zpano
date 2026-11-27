//nolint:testpackage
package hurstcoefficient

import (
	"fmt"
	"math"
	"testing"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
	"zpano/indicators/core/outputs/shape"
)

const (
	fixtureTolerance = 1e-13
	exactTolerance   = 1e-14
)

func assertCloseOrNaN(t *testing.T, actual, expected, tolerance float64, label string) {
	t.Helper()
	if math.IsNaN(expected) {
		if !math.IsNaN(actual) {
			t.Fatalf("%s: got %.17g, expected NaN", label, actual)
		}
		return
	}
	if math.IsNaN(actual) {
		t.Fatalf("%s: got NaN, expected %.17g", label, expected)
	}
	scale := math.Max(1.0, math.Abs(expected))
	if math.Abs(actual-expected) > tolerance*scale {
		t.Fatalf("%s: got %.17g, expected %.17g (diff=%.3e)", label, actual, expected, math.Abs(actual-expected))
	}
}

func TestHurstCoefficientReferenceCases(t *testing.T) {
	t.Parallel()

	referenceCases := []struct {
		name     string
		params   Params
		expected []float64
	}{
		{"L30_LP20", Params{Length: 30, SmoothingPeriod: 20.0}, expectedL30_LP20_VALUE},
		{"L20_LP20", Params{Length: 20, SmoothingPeriod: 20.0}, expectedL20_LP20_VALUE},
		{"L200_LP20", Params{Length: 200, SmoothingPeriod: 20.0}, expectedL200_LP20_VALUE},
		{"L2_LP20", Params{Length: 2, SmoothingPeriod: 20.0}, expectedL2_LP20_VALUE},
		{"L4_LP20", Params{Length: 4, SmoothingPeriod: 20.0}, expectedL4_LP20_VALUE},
		{"L10_LP20", Params{Length: 10, SmoothingPeriod: 20.0}, expectedL10_LP20_VALUE},
		{"L60_LP20", Params{Length: 60, SmoothingPeriod: 20.0}, expectedL60_LP20_VALUE},
		{"L100_LP20", Params{Length: 100, SmoothingPeriod: 20.0}, expectedL100_LP20_VALUE},
		{"L250_LP20", Params{Length: 250, SmoothingPeriod: 20.0}, expectedL250_LP20_VALUE},
		{"L252_LP20", Params{Length: 252, SmoothingPeriod: 20.0}, expectedL252_LP20_VALUE},
		{"L30_LP10", Params{Length: 30, SmoothingPeriod: 10.0}, expectedL30_LP10_VALUE},
		{"L30_LP20_5", Params{Length: 30, SmoothingPeriod: 20.5}, expectedL30_LP20_5_VALUE},
	}

	for _, refCase := range referenceCases {
		caseCopy := refCase
		t.Run(caseCopy.name, func(t *testing.T) {
			t.Parallel()

			if len(caseCopy.expected) != 252 {
				t.Fatalf("len(expected) = %d, want 252", len(caseCopy.expected))
			}

			indicator, err := NewHurstCoefficient(&caseCopy.params)
			if err != nil {
				t.Fatalf("NewHurstCoefficient(%+v) failed: %v", caseCopy.params, err)
			}
			if indicator.WarmupBars() != caseCopy.params.Length {
				t.Fatalf("WarmupBars() = %d, want %d", indicator.WarmupBars(), caseCopy.params.Length)
			}
			if indicator.IsPrimed() {
				t.Fatal("indicator should not be primed before receiving samples")
			}

			for barIndex, price := range testInput {
				actual := indicator.Update(price)
				wantPrimed := barIndex >= caseCopy.params.Length
				if indicator.IsPrimed() != wantPrimed {
					t.Fatalf("bar %d: IsPrimed() = %v, want %v", barIndex, indicator.IsPrimed(), wantPrimed)
				}
				if barIndex < caseCopy.params.Length && !math.IsNaN(caseCopy.expected[barIndex]) {
					t.Fatalf("bar %d expected value must be NaN", barIndex)
				}
				assertCloseOrNaN(
					t,
					actual,
					caseCopy.expected[barIndex],
					fixtureTolerance,
					fmt.Sprintf("%s[%d]", caseCopy.name, barIndex),
				)
				assertCloseOrNaN(
					t,
					indicator.Value(),
					caseCopy.expected[barIndex],
					fixtureTolerance,
					fmt.Sprintf("%s Value()[%d]", caseCopy.name, barIndex),
				)
			}
			if indicator.SamplesSeen() != 252 {
				t.Fatalf("SamplesSeen() = %d, want 252", indicator.SamplesSeen())
			}
		})
	}
}

func TestHurstCoefficientMnemonicsMetadataAndDescriptor(t *testing.T) {
	t.Parallel()

	if got := formatNumber(math.Copysign(0, -1)); got != "0" {
		t.Fatalf("formatNumber(-0) = %q, want %q", got, "0")
	}

	cases := []struct {
		name   string
		params Params
		want   string
	}{
		{"all components zero", *DefaultParams(), "hurst(30, 20)"},
		{
			"explicit default components",
			Params{
				Length:          30,
				SmoothingPeriod: 20.0,
				BarComponent:    entities.DefaultBarComponent,
				QuoteComponent:  entities.DefaultQuoteComponent,
				TradeComponent:  entities.DefaultTradeComponent,
			},
			"hurst(30, 20)",
		},
		{"fractional smoothing period", Params{Length: 30, SmoothingPeriod: 20.5}, "hurst(30, 20.5)"},
		{"only bar component set", Params{Length: 30, SmoothingPeriod: 20.0, BarComponent: entities.BarMedianPrice}, "hurst(30, 20, hl/2)"},
		{"only quote component set", Params{Length: 30, SmoothingPeriod: 20.0, QuoteComponent: entities.QuoteBidPrice}, "hurst(30, 20, b)"},
		{"only trade component set", Params{Length: 30, SmoothingPeriod: 20.0, TradeComponent: entities.TradeVolume}, "hurst(30, 20, v)"},
		{
			"bar and quote components set",
			Params{Length: 30, SmoothingPeriod: 20.0, BarComponent: entities.BarTypicalPrice, QuoteComponent: entities.QuoteAskPrice},
			"hurst(30, 20, hlc/3, a)",
		},
		{
			"bar and trade components set",
			Params{Length: 30, SmoothingPeriod: 20.0, BarComponent: entities.BarOpenPrice, TradeComponent: entities.TradeVolume},
			"hurst(30, 20, o, v)",
		},
		{
			"quote and trade components set",
			Params{Length: 30, SmoothingPeriod: 20.0, QuoteComponent: entities.QuoteWeightedPrice, TradeComponent: entities.TradeVolume},
			"hurst(30, 20, (bbs+aas)/(bs+as), v)",
		},
	}

	for _, testCase := range cases {
		caseCopy := testCase
		t.Run(caseCopy.name, func(t *testing.T) {
			t.Parallel()
			if got := caseCopy.params.Mnemonic(); got != caseCopy.want {
				t.Fatalf("Mnemonic() = %q, want %q", got, caseCopy.want)
			}
		})
	}

	indicator, err := NewHurstCoefficientDefault()
	if err != nil {
		t.Fatalf("NewHurstCoefficientDefault() failed: %v", err)
	}
	if indicator.Length() != 30 {
		t.Fatalf("Length() = %d, want 30", indicator.Length())
	}
	if indicator.SmoothingPeriod() != 20.0 {
		t.Fatalf("SmoothingPeriod() = %g, want 20", indicator.SmoothingPeriod())
	}

	meta := indicator.Metadata()
	if meta.Identifier != core.HurstCoefficient {
		t.Fatalf("Identifier = %v, want %v", meta.Identifier, core.HurstCoefficient)
	}
	if meta.Mnemonic != "hurst(30, 20)" {
		t.Fatalf("Mnemonic = %q, want %q", meta.Mnemonic, "hurst(30, 20)")
	}
	if meta.Description != "Hurst Coefficient hurst(30, 20)" {
		t.Fatalf("Description = %q, want %q", meta.Description, "Hurst Coefficient hurst(30, 20)")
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
	if meta.Outputs[0].Mnemonic != "hurst(30, 20)" {
		t.Fatalf("Outputs[0].Mnemonic = %q, want %q", meta.Outputs[0].Mnemonic, "hurst(30, 20)")
	}
	if meta.Outputs[0].Description != "Hurst Coefficient hurst(30, 20)" {
		t.Fatalf("Outputs[0].Description = %q, want %q", meta.Outputs[0].Description, "Hurst Coefficient hurst(30, 20)")
	}

	descriptor, ok := core.DescriptorOf(core.HurstCoefficient)
	if !ok {
		t.Fatal("DescriptorOf(core.HurstCoefficient) returned false")
	}
	if descriptor.Family != "John Ehlers" {
		t.Fatalf("Family = %q, want %q", descriptor.Family, "John Ehlers")
	}
	if descriptor.Adaptivity != core.Static {
		t.Fatalf("Adaptivity = %v, want %v", descriptor.Adaptivity, core.Static)
	}
	if descriptor.InputRequirement != core.ScalarInput {
		t.Fatalf("InputRequirement = %v, want %v", descriptor.InputRequirement, core.ScalarInput)
	}
	if descriptor.VolumeUsage != core.NoVolume {
		t.Fatalf("VolumeUsage = %v, want %v", descriptor.VolumeUsage, core.NoVolume)
	}
	if len(descriptor.Outputs) != 1 {
		t.Fatalf("len(descriptor.Outputs) = %d, want 1", len(descriptor.Outputs))
	}
	if descriptor.Outputs[0].Role != core.FractalDimension {
		t.Fatalf("Role = %v, want %v", descriptor.Outputs[0].Role, core.FractalDimension)
	}
	if descriptor.Outputs[0].Pane != core.Own {
		t.Fatalf("Pane = %v, want %v", descriptor.Outputs[0].Pane, core.Own)
	}
}

func TestHurstCoefficientEntitiesInvariantsAndErrors(t *testing.T) {
	t.Parallel()

	barOpen, err := NewHurstCoefficient(&Params{
		Length:          30,
		SmoothingPeriod: 20.0,
		BarComponent:    entities.BarOpenPrice,
	})
	if err != nil {
		t.Fatalf("NewHurstCoefficient(BarOpenPrice) failed: %v", err)
	}
	scalarDirect, _ := NewHurstCoefficientDefault()
	quoteMid, _ := NewHurstCoefficientDefault()
	tradePrice, _ := NewHurstCoefficientDefault()

	baseTime := time.Date(2024, time.January, 1, 0, 0, 0, 0, time.UTC)
	for barIndex := range 60 {
		timestamp := baseTime.AddDate(0, 0, barIndex)
		openPrice := testOpen[barIndex]
		barEntity := entities.Bar{
			Time:   timestamp,
			Open:   openPrice,
			High:   testHigh[barIndex],
			Low:    testLow[barIndex],
			Close:  testInput[barIndex],
			Volume: 1000.0,
		}
		scalarEntity := entities.Scalar{Time: timestamp, Value: openPrice}
		quoteEntity := entities.Quote{
			Time:    timestamp,
			Bid:     openPrice - 1.0,
			Ask:     openPrice + 1.0,
			BidSize: 10.0,
			AskSize: 10.0,
		}
		tradeEntity := entities.Trade{Time: timestamp, Price: openPrice, Volume: 25.0}

		barOut := barOpen.UpdateBar(&barEntity)
		scalarOut := scalarDirect.UpdateScalar(&scalarEntity)
		quoteOut := quoteMid.UpdateQuote(&quoteEntity)
		tradeOut := tradePrice.UpdateTrade(&tradeEntity)

		barScalar := barOut[0].(entities.Scalar)
		directScalar := scalarOut[0].(entities.Scalar)
		quoteScalar := quoteOut[0].(entities.Scalar)
		tradeScalar := tradeOut[0].(entities.Scalar)

		assertCloseOrNaN(t, barScalar.Value, directScalar.Value, exactTolerance, "bar vs scalar")
		assertCloseOrNaN(t, quoteScalar.Value, directScalar.Value, exactTolerance, "quote vs scalar")
		assertCloseOrNaN(t, tradeScalar.Value, directScalar.Value, exactTolerance, "trade vs scalar")
	}

	normalInd, _ := NewHurstCoefficientDefault()
	scaledInd, _ := NewHurstCoefficientDefault()
	shortInd, _ := NewHurstCoefficient(&Params{Length: 2, SmoothingPeriod: 20.0})
	for barIndex, price := range testInput {
		normalOut := normalInd.Update(price)
		scaledOut := scaledInd.Update(8.0 * price)
		shortInd.Update(price)

		assertCloseOrNaN(t, scaledInd.State().Value, normalInd.State().Value, 1e-11, fmt.Sprintf("scale state %d", barIndex))
		assertCloseOrNaN(t, scaledOut, normalOut, 1e-11, fmt.Sprintf("scale out %d", barIndex))
	}
	if shortInd.State().Dimension != 0.0 || shortInd.State().Hurst != 2.0 {
		t.Fatalf("length=2 state = %+v, want Dimension=0, Hurst=2", shortInd.State())
	}

	longInd, _ := NewHurstCoefficient(&Params{Length: 252, SmoothingPeriod: 20.0})
	for _, price := range testInput {
		if !math.IsNaN(longInd.Update(price)) {
			t.Fatal("expected NaN for first 252 observations when Length=252")
		}
	}
	if longInd.IsPrimed() {
		t.Fatal("expected IsPrimed() == false at bar 252 when Length=252")
	}
	if math.IsNaN(longInd.Update(108.0)) || !longInd.IsPrimed() {
		t.Fatal("expected finite primed value at bar 253 when Length=252")
	}

	subject, _ := NewHurstCoefficientDefault()
	clean, _ := NewHurstCoefficientDefault()
	for barIndex := range 60 {
		if barIndex == 0 || barIndex == 15 || barIndex == 30 || barIndex == 45 {
			before := subject.State()
			nanOut := subject.Update(math.NaN())
			if !math.IsNaN(nanOut) {
				t.Fatal("expected NaN on missing observation")
			}
			if subject.State() != before {
				t.Fatal("NaN mutated state")
			}
		}
		assertCloseOrNaN(t, subject.Update(testInput[barIndex]), clean.Update(testInput[barIndex]), exactTolerance, "nan skip")
	}

	snapshot := subject.State()
	if _, err := subject.TryUpdate(math.Inf(1)); err == nil {
		t.Fatal("expected error on +Inf")
	}
	if subject.State() != snapshot {
		t.Fatal("+Inf mutated state")
	}

	overflowInd, _ := NewHurstCoefficientDefault()
	overflowControl, _ := NewHurstCoefficientDefault()
	for barIndex := range 60 {
		overflowInd.Update(testInput[barIndex])
		overflowControl.Update(testInput[barIndex])
	}
	overflowInd.Update(1e308)
	overflowControl.Update(1e308)
	overflowBefore := overflowInd.State()
	if _, err := overflowInd.TryUpdate(-1e308); err == nil {
		t.Fatal("expected overflow error")
	}
	if overflowInd.State() != overflowBefore {
		t.Fatal("overflow mutated state")
	}
	assertCloseOrNaN(t, overflowInd.Update(testInput[60]), overflowControl.Update(testInput[60]), exactTolerance, "post-overflow")

	subject.Reset()
	fresh, _ := NewHurstCoefficientDefault()
	if subject.State() != fresh.State() || subject.IsPrimed() {
		t.Fatal("Reset did not restore initial state")
	}
	for barIndex := range 45 {
		assertCloseOrNaN(t, subject.Update(testInput[barIndex]), fresh.Update(testInput[barIndex]), exactTolerance, "post-reset")
	}

	invalidParams := []Params{
		{Length: 0, SmoothingPeriod: 20.0},
		{Length: 1, SmoothingPeriod: 20.0},
		{Length: 3, SmoothingPeriod: 20.0},
		{Length: -4, SmoothingPeriod: 20.0},
		{Length: 30, SmoothingPeriod: 1.999999},
		{Length: 30, SmoothingPeriod: 0.0},
		{Length: 30, SmoothingPeriod: -5.0},
		{Length: 30, SmoothingPeriod: math.NaN()},
		{Length: 30, SmoothingPeriod: math.Inf(1)},
		{Length: 30, SmoothingPeriod: 1e300},
		{Length: 30, SmoothingPeriod: 20.0, BarComponent: entities.BarComponent(999)},
		{Length: 30, SmoothingPeriod: 20.0, QuoteComponent: entities.QuoteComponent(999)},
		{Length: 30, SmoothingPeriod: 20.0, TradeComponent: entities.TradeComponent(999)},
	}
	for _, bad := range invalidParams {
		if _, err := NewHurstCoefficient(&bad); err == nil {
			t.Fatalf("expected error for invalid params %+v", bad)
		}
	}
}
