//nolint:testpackage
package decycler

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
	fixtureTolerance = 5e-12
	exactTolerance   = 1e-12
)

type referenceCase struct {
	name     string
	params   Params
	expected []float64
}

func allReferenceCases() []referenceCase {
	return []referenceCase{
		{"C60", Params{Cutoff: 60.0}, expectedC60_VALUE},
		{"C30", Params{Cutoff: 30.0}, expectedC30_VALUE},
		{"C5", Params{Cutoff: 5.0}, expectedC5_VALUE},
		{"C6", Params{Cutoff: 6.0}, expectedC6_VALUE},
		{"C10", Params{Cutoff: 10.0}, expectedC10_VALUE},
		{"C20", Params{Cutoff: 20.0}, expectedC20_VALUE},
		{"C40", Params{Cutoff: 40.0}, expectedC40_VALUE},
		{"C60_5", Params{Cutoff: 60.5}, expectedC60_5_VALUE},
		{"C80", Params{Cutoff: 80.0}, expectedC80_VALUE},
		{"C120", Params{Cutoff: 120.0}, expectedC120_VALUE},
		{"C252", Params{Cutoff: 252.0}, expectedC252_VALUE},
		{"C500", Params{Cutoff: 500.0}, expectedC500_VALUE},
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
	if math.IsNaN(actual) || math.Abs(actual-expected) > tolerance {
		t.Fatalf("%s: expected %.17g, got %.17g (diff %.3e)", label, expected, actual, math.Abs(actual-expected))
	}
}

func TestDecyclerReferenceFixtures(t *testing.T) {
	t.Parallel()

	if len(testInput) != 252 {
		t.Fatalf("len(testInput) = %d, want 252", len(testInput))
	}

	for _, rc := range allReferenceCases() {
		caseCopy := rc
		t.Run(caseCopy.name, func(t *testing.T) {
			t.Parallel()

			if len(caseCopy.expected) != 252 {
				t.Fatalf("len(expected) = %d, want 252", len(caseCopy.expected))
			}

			indicator, err := NewDecycler(&caseCopy.params)
			if err != nil {
				t.Fatalf("NewDecycler(%+v) failed: %v", caseCopy.params, err)
			}
			if indicator.WarmupBars() != 1 {
				t.Fatalf("WarmupBars() = %d, want 1", indicator.WarmupBars())
			}
			if indicator.IsPrimed() {
				t.Fatal("indicator should not be primed before receiving samples")
			}

			for i, price := range testInput {
				actual := indicator.Update(price)
				wantPrimed := i >= 1
				if indicator.IsPrimed() != wantPrimed {
					t.Fatalf("bar %d: IsPrimed() = %v, want %v", i, indicator.IsPrimed(), wantPrimed)
				}
				if i == 0 && !math.IsNaN(caseCopy.expected[i]) {
					t.Fatalf("bar 0 expected value must be NaN")
				}
				assertCloseOrNaN(
					t,
					actual,
					caseCopy.expected[i],
					fixtureTolerance,
					fmt.Sprintf("%s[%d]", caseCopy.name, i),
				)
			}
			if indicator.SamplesSeen() != 252 {
				t.Fatalf("SamplesSeen() = %d, want 252", indicator.SamplesSeen())
			}
		})
	}
}

func TestDecyclerMnemonicsMetadataAndDescriptor(t *testing.T) {
	t.Parallel()

	if got := formatNumber(math.Copysign(0, -1)); got != "0" {
		t.Fatalf("formatNumber(-0) = %q, want %q", got, "0")
	}

	cases := []struct {
		name   string
		params Params
		want   string
	}{
		{"default zero components", *DefaultParams(), "dccl(60)"},
		{
			"explicit default components",
			Params{
				Cutoff:         60.0,
				BarComponent:   entities.DefaultBarComponent,
				QuoteComponent: entities.DefaultQuoteComponent,
				TradeComponent: entities.DefaultTradeComponent,
			},
			"dccl(60)",
		},
		{"fractional cutoff", Params{Cutoff: 60.5}, "dccl(60.5)"},
		{"bar median", Params{Cutoff: 30.0, BarComponent: entities.BarMedianPrice}, "dccl(30, hl/2)"},
		{"quote bid", Params{Cutoff: 30.0, QuoteComponent: entities.QuoteBidPrice}, "dccl(30, b)"},
		{"trade volume", Params{Cutoff: 30.0, TradeComponent: entities.TradeVolume}, "dccl(30, v)"},
		{
			"bar and quote",
			Params{Cutoff: 30.0, BarComponent: entities.BarTypicalPrice, QuoteComponent: entities.QuoteAskPrice},
			"dccl(30, hlc/3, a)",
		},
		{
			"bar and trade",
			Params{Cutoff: 30.0, BarComponent: entities.BarOpenPrice, TradeComponent: entities.TradeVolume},
			"dccl(30, o, v)",
		},
		{
			"quote and trade",
			Params{Cutoff: 30.0, QuoteComponent: entities.QuoteWeightedPrice, TradeComponent: entities.TradeVolume},
			"dccl(30, (bbs+aas)/(bs+as), v)",
		},
	}

	for _, tc := range cases {
		caseCopy := tc
		t.Run(caseCopy.name, func(t *testing.T) {
			t.Parallel()
			if got := caseCopy.params.Mnemonic(); got != caseCopy.want {
				t.Fatalf("Mnemonic() = %q, want %q", got, caseCopy.want)
			}
		})
	}

	indicator, err := NewDecyclerDefault()
	if err != nil {
		t.Fatalf("NewDecyclerDefault() failed: %v", err)
	}
	meta := indicator.Metadata()
	if meta.Identifier != core.Decycler {
		t.Fatalf("Identifier = %v, want %v", meta.Identifier, core.Decycler)
	}
	if meta.Mnemonic != "dccl(60)" {
		t.Fatalf("Mnemonic = %q, want %q", meta.Mnemonic, "dccl(60)")
	}
	if meta.Description != "Decycler dccl(60)" {
		t.Fatalf("Description = %q, want %q", meta.Description, "Decycler dccl(60)")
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
	if meta.Outputs[0].Mnemonic != "dccl(60)" {
		t.Fatalf("Outputs[0].Mnemonic = %q, want %q", meta.Outputs[0].Mnemonic, "dccl(60)")
	}

	descriptor, ok := core.DescriptorOf(core.Decycler)
	if !ok {
		t.Fatal("DescriptorOf(core.Decycler) returned false")
	}
	if descriptor.Family != "John Ehlers" {
		t.Fatalf("Family = %q, want %q", descriptor.Family, "John Ehlers")
	}
	if descriptor.Adaptivity != core.Static {
		t.Fatalf("Adaptivity = %v, want %v", descriptor.Adaptivity, core.Static)
	}
	if descriptor.Outputs[0].Role != core.Smoother || descriptor.Outputs[0].Pane != core.Price {
		t.Fatalf("unexpected output descriptor: %+v", descriptor.Outputs[0])
	}
}

func TestDecyclerEntityRoutingAndInvariants(t *testing.T) {
	t.Parallel()

	barOpen, err := NewDecycler(&Params{Cutoff: 60.0, BarComponent: entities.BarOpenPrice})
	if err != nil {
		t.Fatalf("NewDecycler bar open failed: %v", err)
	}
	scalarDirect, _ := NewDecyclerDefault()
	quoteMid, _ := NewDecyclerDefault()
	tradePrice, _ := NewDecyclerDefault()

	baseTime := time.Date(2026, time.January, 1, 0, 0, 0, 0, time.UTC)
	for i := range 30 {
		timestamp := baseTime.AddDate(0, 0, i)
		openPrice := testOpen[i]
		bar := &entities.Bar{
			Time:   timestamp,
			Open:   openPrice,
			High:   testHigh[i],
			Low:    testLow[i],
			Close:  testInput[i],
			Volume: 1000.0,
		}
		scalar := &entities.Scalar{Time: timestamp, Value: openPrice}
		quote := &entities.Quote{Time: timestamp, Bid: openPrice - 1.0, Ask: openPrice + 1.0, BidSize: 10, AskSize: 10}
		trade := &entities.Trade{Time: timestamp, Price: openPrice, Volume: 25}

		barOut := barOpen.UpdateBar(bar)
		scalarOut := scalarDirect.UpdateScalar(scalar)
		quoteOut := quoteMid.UpdateQuote(quote)
		tradeOut := tradePrice.UpdateTrade(trade)

		barScalar := barOut[0].(entities.Scalar)
		directScalar := scalarOut[0].(entities.Scalar)
		quoteScalar := quoteOut[0].(entities.Scalar)
		tradeScalar := tradeOut[0].(entities.Scalar)

		assertCloseOrNaN(t, barScalar.Value, directScalar.Value, exactTolerance, "bar vs scalar")
		assertCloseOrNaN(t, quoteScalar.Value, directScalar.Value, exactTolerance, "quote vs scalar")
		assertCloseOrNaN(t, tradeScalar.Value, directScalar.Value, exactTolerance, "trade vs scalar")
	}

	impulseInd, err := NewDecycler(&Params{Cutoff: 30.0})
	if err != nil {
		t.Fatalf("NewDecycler(30) failed: %v", err)
	}
	angle := 2.0 * math.Pi / 30.0
	alphaValue := (math.Cos(angle) + math.Sin(angle) - 1.0) / math.Cos(angle)
	pole := 1.0 - alphaValue
	for i := range 100 {
		impulseSample := 0.0
		if i == 0 {
			impulseSample = 1.0
		}
		impulseInd.Update(impulseSample)
		expected := alphaValue / 2.0
		if i > 0 {
			expected = (alphaValue / 2.0) * (1.0 + pole) * math.Pow(pole, float64(i-1))
		}
		assertCloseOrNaN(t, impulseInd.State().Value, expected, exactTolerance, "impulse")
	}
	lastOut := math.NaN()
	for range 1000 {
		lastOut = impulseInd.Update(120.0)
	}
	assertCloseOrNaN(t, lastOut, 120.0, 1e-9, "dc gain")

	baseInd, _ := NewDecyclerDefault()
	scaledInd, _ := NewDecyclerDefault()
	for i, price := range testInput {
		baseOut := baseInd.Update(price)
		scaledOut := scaledInd.Update(8.0 * price)
		assertCloseOrNaN(t, scaledInd.State().Value, 8.0*baseInd.State().Value, 1e-10, fmt.Sprintf("scale state %d", i))
		if math.IsNaN(baseOut) {
			if !math.IsNaN(scaledOut) {
				t.Fatalf("expected NaN at bar %d", i)
			}
		} else {
			assertCloseOrNaN(t, scaledOut, 8.0*baseOut, 1e-10, fmt.Sprintf("scale out %d", i))
		}
	}

	subject, _ := NewDecyclerDefault()
	clean, _ := NewDecyclerDefault()
	for i := range 40 {
		if i == 0 || i == 1 || i == 12 {
			before := subject.State()
			nanOut := subject.Update(math.NaN())
			if !math.IsNaN(nanOut) {
				t.Fatal("expected NaN on missing observation")
			}
			if subject.State() != before {
				t.Fatal("NaN mutated state")
			}
		}
		assertCloseOrNaN(t, subject.Update(testInput[i]), clean.Update(testInput[i]), exactTolerance, "nan skip")
	}

	snapshot := subject.State()
	if _, err := subject.TryUpdate(math.Inf(1)); err == nil {
		t.Fatal("expected error on +Inf")
	}
	if subject.State() != snapshot {
		t.Fatal("+Inf mutated state")
	}

	overflowInd, _ := NewDecycler(&Params{Cutoff: 5.0})
	overflowInd.Update(1e308)
	overflowBefore := overflowInd.State()
	if _, err := overflowInd.TryUpdate(1e308); err == nil {
		t.Fatal("expected overflow error")
	}
	if overflowInd.State() != overflowBefore {
		t.Fatal("overflow mutated state")
	}

	subject.Reset()
	fresh, _ := NewDecyclerDefault()
	if subject.State() != fresh.State() || subject.IsPrimed() {
		t.Fatal("Reset did not restore initial state")
	}
	for i := range 25 {
		assertCloseOrNaN(t, subject.Update(testInput[i]), fresh.Update(testInput[i]), exactTolerance, "post-reset")
	}

	invalidParams := []Params{
		{Cutoff: 4.0},
		{Cutoff: 4.999999},
		{Cutoff: 0.0},
		{Cutoff: -5.0},
		{Cutoff: math.NaN()},
		{Cutoff: math.Inf(1)},
		{Cutoff: 1e300},
		{Cutoff: 60.0, BarComponent: entities.BarComponent(999)},
		{Cutoff: 60.0, QuoteComponent: entities.QuoteComponent(999)},
		{Cutoff: 60.0, TradeComponent: entities.TradeComponent(999)},
	}
	for _, bad := range invalidParams {
		if _, err := NewDecycler(&bad); err == nil {
			t.Fatalf("expected error for invalid params %+v", bad)
		}
	}
}
