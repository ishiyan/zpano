//nolint:testpackage
package ultimatestrengthindex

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
	fixtureTolerance = 5e-13
	exactTolerance   = 1e-13
)

type referenceCase struct {
	name     string
	params   Params
	expected []float64
}

func allReferenceCases() []referenceCase {
	return []referenceCase{
		{"L1", Params{Length: 1.0}, expectedL1},
		{"L2", Params{Length: 2.0}, expectedL2},
		{"L3", Params{Length: 3.0}, expectedL3},
		{"L4", Params{Length: 4.0}, expectedL4},
		{"L8", Params{Length: 8.0}, expectedL8},
		{"L14", Params{Length: 14.0}, expectedL14},
		{"L20", Params{Length: 20.0}, expectedL20},
		{"L28", Params{Length: 28.0}, expectedL28},
		{"L28_5", Params{Length: 28.5}, expectedL28_5},
		{"L56", Params{Length: 56.0}, expectedL56},
		{"L112", Params{Length: 112.0}, expectedL112},
		{"L252", Params{Length: 252.0}, expectedL252},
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

func TestUltimateStrengthIndexReferenceFixtures(t *testing.T) {
	t.Parallel()

	if len(testInput) != 252 {
		t.Fatalf("len(testInput) = %d, want 252", len(testInput))
	}

	expectedBarTwo := (3.315 - 0.440) / (3.315 + 0.440)

	for _, rc := range allReferenceCases() {
		caseCopy := rc
		t.Run(caseCopy.name, func(t *testing.T) {
			t.Parallel()

			if len(caseCopy.expected) != 252 {
				t.Fatalf("len(expected) = %d, want 252", len(caseCopy.expected))
			}

			indicator, err := NewUltimateStrengthIndex(&caseCopy.params)
			if err != nil {
				t.Fatalf("NewUltimateStrengthIndex(%+v) failed: %v", caseCopy.params, err)
			}
			if indicator.WarmupBars() != 0 {
				t.Fatalf("WarmupBars() = %d, want 0", indicator.WarmupBars())
			}
			if indicator.IsPrimed() {
				t.Fatal("indicator should not be primed before receiving samples")
			}
			if !math.IsNaN(indicator.Value()) {
				t.Fatalf("initial Value() = %v, want NaN", indicator.Value())
			}

			for barIndex, price := range testInput {
				actual := indicator.Update(price)
				if !indicator.IsPrimed() {
					t.Fatalf("bar %d: IsPrimed() = false, want true", barIndex)
				}
				if actual < -1.0 || actual > 1.0 {
					t.Fatalf("bar %d: output %.17g outside [-1, 1]", barIndex, actual)
				}
				if (barIndex == 0 || barIndex == 1) && actual != 0.0 {
					t.Fatalf("bar %d: startup hold = %.17g, want 0.0", barIndex, actual)
				}
				if barIndex == 2 {
					assertCloseOrNaN(t, actual, expectedBarTwo, exactTolerance, fmt.Sprintf("%s bar 2", caseCopy.name))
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
					fmt.Sprintf("%s value[%d]", caseCopy.name, barIndex),
				)
			}
			if indicator.SamplesSeen() != 252 {
				t.Fatalf("SamplesSeen() = %d, want 252", indicator.SamplesSeen())
			}
		})
	}
}

func TestUltimateStrengthIndexMnemonicMetadataAndDescriptor(t *testing.T) {
	t.Parallel()

	if got := formatNumber(math.Copysign(0, -1)); got != "0" {
		t.Fatalf("formatNumber(-0) = %q, want %q", got, "0")
	}

	mnemonicCases := []struct {
		name   string
		params Params
		want   string
	}{
		{"all components zero", Params{Length: 14.0}, "ulsi(14)"},
		{"fractional length", Params{Length: 28.5}, "ulsi(28.5)"},
		{
			"explicit default components",
			Params{
				Length:         14.0,
				BarComponent:   entities.DefaultBarComponent,
				QuoteComponent: entities.DefaultQuoteComponent,
				TradeComponent: entities.DefaultTradeComponent,
			},
			"ulsi(14)",
		},
		{"only bar component set", Params{Length: 28.0, BarComponent: entities.BarMedianPrice}, "ulsi(28, hl/2)"},
		{"only quote component set", Params{Length: 28.0, QuoteComponent: entities.QuoteBidPrice}, "ulsi(28, b)"},
		{"only trade component set", Params{Length: 28.0, TradeComponent: entities.TradeVolume}, "ulsi(28, v)"},
		{
			"bar and quote components set",
			Params{Length: 28.0, BarComponent: entities.BarOpenPrice, QuoteComponent: entities.QuoteBidPrice},
			"ulsi(28, o, b)",
		},
		{
			"bar and trade components set",
			Params{Length: 28.0, BarComponent: entities.BarHighPrice, TradeComponent: entities.TradeVolume},
			"ulsi(28, h, v)",
		},
		{
			"quote and trade components set",
			Params{Length: 28.0, QuoteComponent: entities.QuoteAskPrice, TradeComponent: entities.TradeVolume},
			"ulsi(28, a, v)",
		},
		{
			"all three components set",
			Params{
				Length:         28.0,
				BarComponent:   entities.BarAveragePrice,
				QuoteComponent: entities.QuoteAskPrice,
				TradeComponent: entities.TradeVolume,
			},
			"ulsi(28, ohlc/4, a, v)",
		},
	}

	for _, tc := range mnemonicCases {
		caseCopy := tc
		t.Run(caseCopy.name, func(t *testing.T) {
			t.Parallel()
			indicator, err := NewUltimateStrengthIndex(&caseCopy.params)
			if err != nil {
				t.Fatalf("NewUltimateStrengthIndex failed: %v", err)
			}
			if indicator.LineIndicator.Mnemonic != caseCopy.want {
				t.Fatalf("LineIndicator.Mnemonic = %q, want %q", indicator.LineIndicator.Mnemonic, caseCopy.want)
			}
			wantDesc := "Ultimate Strength Index " + caseCopy.want
			if indicator.LineIndicator.Description != wantDesc {
				t.Fatalf("LineIndicator.Description = %q, want %q", indicator.LineIndicator.Description, wantDesc)
			}
		})
	}

	defaultInd, err := NewUltimateStrengthIndexDefault()
	if err != nil {
		t.Fatalf("NewUltimateStrengthIndexDefault failed: %v", err)
	}
	if defaultInd.Length() != 14.0 {
		t.Fatalf("Length() = %v, want 14", defaultInd.Length())
	}
	meta := defaultInd.Metadata()
	if meta.Identifier != core.UltimateStrengthIndex {
		t.Fatalf("Metadata().Identifier = %v, want %v", meta.Identifier, core.UltimateStrengthIndex)
	}
	if meta.Mnemonic != "ulsi(14)" {
		t.Fatalf("Metadata().Mnemonic = %q, want %q", meta.Mnemonic, "ulsi(14)")
	}
	if meta.Description != "Ultimate Strength Index ulsi(14)" {
		t.Fatalf("Metadata().Description = %q, want %q", meta.Description, "Ultimate Strength Index ulsi(14)")
	}
	if len(meta.Outputs) != 1 {
		t.Fatalf("len(Metadata().Outputs) = %d, want 1", len(meta.Outputs))
	}
	if meta.Outputs[0].Kind != int(Value) {
		t.Fatalf("Outputs[0].Kind = %d, want %d", meta.Outputs[0].Kind, int(Value))
	}
	if meta.Outputs[0].Shape != shape.Scalar {
		t.Fatalf("Outputs[0].Shape = %v, want %v", meta.Outputs[0].Shape, shape.Scalar)
	}
	if meta.Outputs[0].Mnemonic != "ulsi(14)" {
		t.Fatalf("Outputs[0].Mnemonic = %q, want %q", meta.Outputs[0].Mnemonic, "ulsi(14)")
	}

	descriptor, found := core.DescriptorOf(core.UltimateStrengthIndex)
	if !found {
		t.Fatal("DescriptorOf(core.UltimateStrengthIndex) not found")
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
		t.Fatalf("len(Outputs) = %d, want 1", len(descriptor.Outputs))
	}
	if descriptor.Outputs[0].Role != core.BoundedOscillator {
		t.Fatalf("Role = %v, want %v", descriptor.Outputs[0].Role, core.BoundedOscillator)
	}
	if descriptor.Outputs[0].Pane != core.Own {
		t.Fatalf("Pane = %v, want %v", descriptor.Outputs[0].Pane, core.Own)
	}
	if descriptor.Outputs[0].Shape != shape.Scalar {
		t.Fatalf("Shape = %v, want %v", descriptor.Outputs[0].Shape, shape.Scalar)
	}
}

func TestUltimateStrengthIndexEntityRouting(t *testing.T) {
	t.Parallel()

	baseTime := time.Date(2026, 1, 1, 0, 0, 0, 0, time.UTC)
	barOpen, _ := NewUltimateStrengthIndex(&Params{Length: 14.0, BarComponent: entities.BarOpenPrice})
	scalarDirect, _ := NewUltimateStrengthIndexDefault()
	quoteMid, _ := NewUltimateStrengthIndexDefault()
	tradePrice, _ := NewUltimateStrengthIndexDefault()

	for barIndex := 0; barIndex < 30; barIndex++ {
		stamp := baseTime.AddDate(0, 0, barIndex)
		openPrice := testOpen[barIndex]
		bar := entities.Bar{
			Time:   stamp,
			Open:   openPrice,
			High:   testHigh[barIndex],
			Low:    testLow[barIndex],
			Close:  testInput[barIndex],
			Volume: 1000.0,
		}
		scalar := entities.Scalar{Time: stamp, Value: openPrice}
		quote := entities.Quote{
			Time:    stamp,
			Bid:     openPrice - 0.5,
			Ask:     openPrice + 0.5,
			BidSize: 10.0,
			AskSize: 10.0,
		}
		trade := entities.Trade{Time: stamp, Price: openPrice, Volume: 25.0}

		barOut := barOpen.UpdateBar(&bar)[0].(entities.Scalar)
		scalarOut := scalarDirect.UpdateScalar(&scalar)[0].(entities.Scalar)
		quoteOut := quoteMid.UpdateQuote(&quote)[0].(entities.Scalar)
		tradeOut := tradePrice.UpdateTrade(&trade)[0].(entities.Scalar)

		assertCloseOrNaN(t, barOut.Value, scalarOut.Value, exactTolerance, "bar vs scalar")
		assertCloseOrNaN(t, quoteOut.Value, scalarOut.Value, exactTolerance, "quote vs scalar")
		assertCloseOrNaN(t, tradeOut.Value, scalarOut.Value, exactTolerance, "trade vs scalar")
	}
}

func TestUltimateStrengthIndexPropertiesAndEdgeCases(t *testing.T) {
	t.Parallel()

	exactBoundary, _ := NewUltimateStrengthIndexDefault()
	if got := exactBoundary.Update(0.0); got != 0.0 {
		t.Fatalf("Update(0.0) = %v, want 0.0", got)
	}
	if got := exactBoundary.Update(0.04); got != 0.0 {
		t.Fatalf("Update(0.04) = %v, want 0.0", got)
	}
	if got := exactBoundary.Update(-0.04); got != 0.0 {
		t.Fatalf("strict > 0.01 boundary violated: got %v, want 0.0", got)
	}

	aboveBoundary, _ := NewUltimateStrengthIndexDefault()
	aboveBoundary.Update(0.0)
	aboveBoundary.Update(0.0404)
	aboveOut := aboveBoundary.Update(-0.0396)
	assertCloseOrNaN(t, aboveOut, (0.0101-0.02)/(0.0101+0.02), 1e-12, "above boundary")

	for _, rc := range allReferenceCases() {
		constInd, _ := NewUltimateStrengthIndex(&rc.params)
		risingInd, _ := NewUltimateStrengthIndex(&rc.params)
		fallingInd, _ := NewUltimateStrengthIndex(&rc.params)
		for step := 0; step < 80; step++ {
			if got := constInd.Update(50.0); got != 0.0 {
				t.Fatalf("const series bar %d = %v, want 0.0", step, got)
			}
			if got := risingInd.Update(50.0 + 1.25*float64(step)); got != 0.0 {
				t.Fatalf("rising series bar %d = %v, want 0.0", step, got)
			}
			if got := fallingInd.Update(500.0 - 1.25*float64(step)); got != 0.0 {
				t.Fatalf("falling series bar %d = %v, want 0.0", step, got)
			}
		}
	}

	baseInd, _ := NewUltimateStrengthIndexDefault()
	shiftedInd, _ := NewUltimateStrengthIndexDefault()
	negatedInd, _ := NewUltimateStrengthIndexDefault()
	for barIndex, price := range testInput {
		baseOut := baseInd.Update(price)
		shiftedOut := shiftedInd.Update(price + 500.0)
		negatedOut := negatedInd.Update(-price)
		assertCloseOrNaN(t, shiftedOut, baseOut, 1e-11, fmt.Sprintf("shift[%d]", barIndex))
		assertCloseOrNaN(t, negatedOut, -baseOut, exactTolerance, fmt.Sprintf("negated[%d]", barIndex))
	}

	subject, _ := NewUltimateStrengthIndexDefault()
	clean, _ := NewUltimateStrengthIndexDefault()
	for barIndex := 0; barIndex < 40; barIndex++ {
		if barIndex == 0 || barIndex == 2 || barIndex == 12 {
			beforeState := subject.State()
			nanOut := subject.Update(math.NaN())
			if !math.IsNaN(nanOut) {
				t.Fatalf("expected NaN on NaN input, got %v", nanOut)
			}
			if subject.State() != beforeState {
				t.Fatalf("state mutated on NaN input: %+v vs %+v", subject.State(), beforeState)
			}
		}
		assertCloseOrNaN(
			t,
			subject.Update(testInput[barIndex]),
			clean.Update(testInput[barIndex]),
			exactTolerance,
			fmt.Sprintf("nan skip[%d]", barIndex),
		)
	}

	snapshot := subject.State()
	if _, err := subject.TryUpdate(math.Inf(1)); err == nil {
		t.Fatal("expected error on +Inf input")
	}
	if _, err := subject.TryUpdate(math.Inf(-1)); err == nil {
		t.Fatal("expected error on -Inf input")
	}
	if subject.State() != snapshot {
		t.Fatal("state mutated on Inf input")
	}

	diffOverflow, _ := NewUltimateStrengthIndexDefault()
	diffOverflow.Update(1e308)
	diffBefore := diffOverflow.State()
	if _, err := diffOverflow.TryUpdate(-1e308); err == nil {
		t.Fatal("expected one-bar difference overflow error")
	}
	if diffOverflow.State() != diffBefore {
		t.Fatal("state mutated on difference overflow")
	}

	sumOverflow, _ := NewUltimateStrengthIndexDefault()
	sumOverflow.Update(0.0)
	sumOverflow.Update(1e308)
	sumOverflow.Update(0.0)
	sumBefore := sumOverflow.State()
	if _, err := sumOverflow.TryUpdate(1e308); err == nil {
		t.Fatal("expected sum overflow error")
	}
	if sumOverflow.State() != sumBefore {
		t.Fatal("state mutated on sum overflow")
	}

	subject.Reset()
	fresh, _ := NewUltimateStrengthIndexDefault()
	if subject.State() != fresh.State() || subject.IsPrimed() || !math.IsNaN(subject.Value()) {
		t.Fatal("Reset did not restore initial state")
	}
	for barIndex := 0; barIndex < 25; barIndex++ {
		assertCloseOrNaN(
			t,
			subject.Update(testInput[barIndex]),
			fresh.Update(testInput[barIndex]),
			exactTolerance,
			fmt.Sprintf("reset[%d]", barIndex),
		)
	}

	badLengths := []float64{0.0, 0.5, 0.999999, -1.0, math.NaN(), math.Inf(1), math.Inf(-1)}
	for _, badLength := range badLengths {
		if _, err := NewUltimateStrengthIndex(&Params{Length: badLength}); err == nil {
			t.Fatalf("expected error for invalid length %v", badLength)
		}
	}
	if _, err := NewUltimateStrengthIndex(&Params{Length: 14.0, BarComponent: entities.BarComponent(999)}); err == nil {
		t.Fatal("expected error for invalid BarComponent")
	}
	if nilInd, err := NewUltimateStrengthIndex(nil); err != nil || nilInd.Length() != 14.0 {
		t.Fatalf("NewUltimateStrengthIndex(nil) = (%v, %v), want length 14", nilInd, err)
	}
}
