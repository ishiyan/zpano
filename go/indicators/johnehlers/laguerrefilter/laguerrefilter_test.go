//nolint:testpackage
package laguerrefilter

import (
	"math"
	"testing"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
	"zpano/indicators/core/outputs/shape"
)

const (
	fixtureTolerance = 5e-13
	exactTolerance   = 1e-14
)

type referenceCase struct {
	name                     string
	params                   Params
	expectedLaguerre         []float64
	expectedUltimateSmoother []float64
}

func allReferenceCases() []referenceCase {
	return []referenceCase{
		{"L40_G0_8", Params{Length: 40.0, Gamma: 0.8}, expectedL40_G0_8_LAGUERRE, expectedL40_G0_8_ULTIMATE_SMOOTHER},
		{"L30_G0_5", Params{Length: 30.0, Gamma: 0.5}, expectedL30_G0_5_LAGUERRE, expectedL30_G0_5_ULTIMATE_SMOOTHER},
		{"L30_G0_8", Params{Length: 30.0, Gamma: 0.8}, expectedL30_G0_8_LAGUERRE, expectedL30_G0_8_ULTIMATE_SMOOTHER},
		{"L60_G0_2", Params{Length: 60.0, Gamma: 0.2}, expectedL60_G0_2_LAGUERRE, expectedL60_G0_2_ULTIMATE_SMOOTHER},
		{"L20_G0_8", Params{Length: 20.0, Gamma: 0.8}, expectedL20_G0_8_LAGUERRE, expectedL20_G0_8_ULTIMATE_SMOOTHER},
		{"L1_G0", Params{Length: 1.0, Gamma: 0.0}, expectedL1_G0_LAGUERRE, expectedL1_G0_ULTIMATE_SMOOTHER},
		{"L2_G0_2", Params{Length: 2.0, Gamma: 0.2}, expectedL2_G0_2_LAGUERRE, expectedL2_G0_2_ULTIMATE_SMOOTHER},
		{"L5_G0_5", Params{Length: 5.0, Gamma: 0.5}, expectedL5_G0_5_LAGUERRE, expectedL5_G0_5_ULTIMATE_SMOOTHER},
		{"L10_G0_8", Params{Length: 10.0, Gamma: 0.8}, expectedL10_G0_8_LAGUERRE, expectedL10_G0_8_ULTIMATE_SMOOTHER},
		{"L20_G0", Params{Length: 20.0, Gamma: 0.0}, expectedL20_G0_LAGUERRE, expectedL20_G0_ULTIMATE_SMOOTHER},
		{"L20_G0_2", Params{Length: 20.0, Gamma: 0.2}, expectedL20_G0_2_LAGUERRE, expectedL20_G0_2_ULTIMATE_SMOOTHER},
		{"L20_G0_5", Params{Length: 20.0, Gamma: 0.5}, expectedL20_G0_5_LAGUERRE, expectedL20_G0_5_ULTIMATE_SMOOTHER},
		{"L20_G0_95", Params{Length: 20.0, Gamma: 0.95}, expectedL20_G0_95_LAGUERRE, expectedL20_G0_95_ULTIMATE_SMOOTHER},
		{"L20_G0_99", Params{Length: 20.0, Gamma: 0.99}, expectedL20_G0_99_LAGUERRE, expectedL20_G0_99_ULTIMATE_SMOOTHER},
		{"L20_5_G0_8", Params{Length: 20.5, Gamma: 0.8}, expectedL20_5_G0_8_LAGUERRE, expectedL20_5_G0_8_ULTIMATE_SMOOTHER},
		{"L252_G0_8", Params{Length: 252.0, Gamma: 0.8}, expectedL252_G0_8_LAGUERRE, expectedL252_G0_8_ULTIMATE_SMOOTHER},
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
	scale := math.Max(1.0, math.Abs(expected))
	if math.IsNaN(actual) || math.Abs(actual-expected) > tolerance*scale {
		t.Fatalf("%s: expected %.17g, got %.17g (diff %.3e)", label, expected, actual, math.Abs(actual-expected))
	}
}

func TestLaguerreFilterReferenceFixtures(t *testing.T) {
	t.Parallel()

	if len(testInput) != 252 {
		t.Fatalf("len(testInput) = %d, want 252", len(testInput))
	}

	for _, refCase := range allReferenceCases() {
		t.Run(refCase.name, func(t *testing.T) {
			t.Parallel()

			paramsCopy := refCase.params
			indicator, err := NewLaguerreFilter(&paramsCopy)
			if err != nil {
				t.Fatalf("NewLaguerreFilter(%+v) failed: %v", paramsCopy, err)
			}
			if indicator.WarmupBars() != 0 {
				t.Fatalf("WarmupBars() = %d, want 0", indicator.WarmupBars())
			}
			if indicator.IsPrimed() {
				t.Fatal("expected IsPrimed() to be false before first sample")
			}

			for barIndex, sample := range testInput {
				computed := indicator.Update(sample)
				if !indicator.IsPrimed() {
					t.Fatalf("expected IsPrimed() to be true at bar %d", barIndex)
				}
				assertCloseOrNaN(t, computed.Laguerre, refCase.expectedLaguerre[barIndex], fixtureTolerance, "laguerre")
				assertCloseOrNaN(t, computed.UltimateSmoother, refCase.expectedUltimateSmoother[barIndex], fixtureTolerance, "ultimateSmoother")
				assertCloseOrNaN(t, indicator.Value(), refCase.expectedLaguerre[barIndex], fixtureTolerance, "Value()")
				assertCloseOrNaN(t, indicator.Laguerre(), refCase.expectedLaguerre[barIndex], fixtureTolerance, "Laguerre()")
				assertCloseOrNaN(t, indicator.UltimateSmoother(), refCase.expectedUltimateSmoother[barIndex], fixtureTolerance, "UltimateSmoother()")
			}
		})
	}
}

func TestLaguerreFilterMnemonicsMetadataAndDescriptor(t *testing.T) {
	t.Parallel()

	if got := formatNumber(math.Copysign(0, -1)); got != "0" {
		t.Fatalf("formatNumber(-0) = %q, want %q", got, "0")
	}

	mnemonicCases := []struct {
		name             string
		params           Params
		expectedPrimary  string
		expectedSmoother string
	}{
		{"defaults", *DefaultParams(), "lgfil(40, 0.8)", "lgfil-ulsm(40, 0.8)"},
		{"explicit_defaults", Params{Length: 40, Gamma: 0.8, BarComponent: entities.DefaultBarComponent, QuoteComponent: entities.DefaultQuoteComponent, TradeComponent: entities.DefaultTradeComponent}, "lgfil(40, 0.8)", "lgfil-ulsm(40, 0.8)"},
		{"fractional_zero_gamma", Params{Length: 20.5, Gamma: 0}, "lgfil(20.5, 0)", "lgfil-ulsm(20.5, 0)"},
		{"bar_median", Params{Length: 30, Gamma: 0.5, BarComponent: entities.BarMedianPrice}, "lgfil(30, 0.5, hl/2)", "lgfil-ulsm(30, 0.5, hl/2)"},
		{"quote_bid", Params{Length: 30, Gamma: 0.5, QuoteComponent: entities.QuoteBidPrice}, "lgfil(30, 0.5, b)", "lgfil-ulsm(30, 0.5, b)"},
		{"trade_volume", Params{Length: 30, Gamma: 0.5, TradeComponent: entities.TradeVolume}, "lgfil(30, 0.5, v)", "lgfil-ulsm(30, 0.5, v)"},
		{"bar_quote", Params{Length: 30, Gamma: 0.5, BarComponent: entities.BarTypicalPrice, QuoteComponent: entities.QuoteAskPrice}, "lgfil(30, 0.5, hlc/3, a)", "lgfil-ulsm(30, 0.5, hlc/3, a)"},
		{"bar_trade", Params{Length: 30, Gamma: 0.5, BarComponent: entities.BarOpenPrice, TradeComponent: entities.TradeVolume}, "lgfil(30, 0.5, o, v)", "lgfil-ulsm(30, 0.5, o, v)"},
		{"quote_trade", Params{Length: 30, Gamma: 0.5, QuoteComponent: entities.QuoteSpreadBp, TradeComponent: entities.TradeVolume}, "lgfil(30, 0.5, spread bp, v)", "lgfil-ulsm(30, 0.5, spread bp, v)"},
		{"all_three", Params{Length: 20.5, Gamma: 0.8, BarComponent: entities.BarWeightedPrice, QuoteComponent: entities.QuoteWeightedMidPrice, TradeComponent: entities.TradeVolume}, "lgfil(20.5, 0.8, hlcc/4, (bas+abs)/(bs+as), v)", "lgfil-ulsm(20.5, 0.8, hlcc/4, (bas+abs)/(bs+as), v)"},
	}

	for _, tc := range mnemonicCases {
		t.Run(tc.name, func(t *testing.T) {
			t.Parallel()
			if got := tc.params.Mnemonic(); got != tc.expectedPrimary {
				t.Fatalf("Mnemonic() = %q, want %q", got, tc.expectedPrimary)
			}
			if got := tc.params.UltimateSmootherMnemonic(); got != tc.expectedSmoother {
				t.Fatalf("UltimateSmootherMnemonic() = %q, want %q", got, tc.expectedSmoother)
			}
		})
	}

	indicator, err := NewLaguerreFilterDefault()
	if err != nil {
		t.Fatalf("NewLaguerreFilterDefault() failed: %v", err)
	}
	meta := indicator.Metadata()
	if meta.Identifier != core.LaguerreFilter {
		t.Fatalf("Identifier = %v, want %v", meta.Identifier, core.LaguerreFilter)
	}
	if meta.Mnemonic != "lgfil(40, 0.8)" {
		t.Fatalf("Mnemonic = %q, want %q", meta.Mnemonic, "lgfil(40, 0.8)")
	}
	if len(meta.Outputs) != 2 {
		t.Fatalf("len(Outputs) = %d, want 2", len(meta.Outputs))
	}
	if meta.Outputs[0].Shape != shape.Scalar || meta.Outputs[0].Mnemonic != "lgfil(40, 0.8)" {
		t.Fatalf("unexpected primary output metadata: %+v", meta.Outputs[0])
	}
	if meta.Outputs[1].Shape != shape.Scalar || meta.Outputs[1].Mnemonic != "lgfil-ulsm(40, 0.8)" {
		t.Fatalf("unexpected companion output metadata: %+v", meta.Outputs[1])
	}

	descriptor, ok := core.DescriptorOf(core.LaguerreFilter)
	if !ok {
		t.Fatal("missing descriptor for LaguerreFilter")
	}
	if descriptor.Family != "John Ehlers" {
		t.Fatalf("Family = %q, want %q", descriptor.Family, "John Ehlers")
	}
	if len(descriptor.Outputs) != 2 {
		t.Fatalf("len(descriptor.Outputs) = %d, want 2", len(descriptor.Outputs))
	}
	for outputIndex, outputDesc := range descriptor.Outputs {
		if outputDesc.Role != core.Smoother || outputDesc.Pane != core.Price {
			t.Fatalf("descriptor.Outputs[%d] = %+v, want Role=Smoother, Pane=Price", outputIndex, outputDesc)
		}
	}
}

func TestLaguerreFilterValidationResetNaNAndEntities(t *testing.T) {
	t.Parallel()

	invalidParams := []Params{
		{},
		{Length: 0.5, Gamma: 0.5},
		{Length: -1.0, Gamma: 0.5},
		{Length: math.NaN(), Gamma: 0.5},
		{Length: math.Inf(1), Gamma: 0.5},
		{Length: 20.0, Gamma: -0.1},
		{Length: 20.0, Gamma: 1.0},
		{Length: 20.0, Gamma: 1.1},
		{Length: 20.0, Gamma: math.NaN()},
		{Length: 20.0, Gamma: math.Inf(1)},
		{Length: 20.0, Gamma: 0.5, BarComponent: entities.BarComponent(99)},
		{Length: 20.0, Gamma: 0.5, QuoteComponent: entities.QuoteComponent(99)},
		{Length: 20.0, Gamma: 0.5, TradeComponent: entities.TradeComponent(99)},
	}
	for caseIndex, badParams := range invalidParams {
		paramsCopy := badParams
		if _, err := NewLaguerreFilter(&paramsCopy); err == nil {
			t.Fatalf("case %d (%+v): expected constructor error", caseIndex, badParams)
		}
	}

	nilIndicator, err := NewLaguerreFilter(nil)
	if err != nil || nilIndicator.Length() != 40.0 || nilIndicator.Gamma() != 0.8 {
		t.Fatalf("NewLaguerreFilter(nil) unexpected outcome: err=%v", err)
	}

	zeroGamma, err := NewLaguerreFilter(&Params{Length: 20.0, Gamma: 0.0})
	if err != nil {
		t.Fatalf("NewLaguerreFilter(gamma=0) failed: %v", err)
	}
	var smootherHistory [4]float64
	for barIndex := range 20 {
		sample := testInput[barIndex]
		computed := zeroGamma.Update(sample)
		if barIndex == 0 {
			assertCloseOrNaN(t, computed.UltimateSmoother, sample, exactTolerance, "first L0")
			assertCloseOrNaN(t, computed.Laguerre, sample/16.0, exactTolerance, "first F0")
		}
		expectedTap := (computed.UltimateSmoother +
			4.0*smootherHistory[0] +
			6.0*smootherHistory[1] +
			4.0*smootherHistory[2] +
			smootherHistory[3]) / 16.0
		assertCloseOrNaN(t, computed.Laguerre, expectedTap, exactTolerance, "zero-gamma tap")
		smootherHistory = [4]float64{computed.UltimateSmoother, smootherHistory[0], smootherHistory[1], smootherHistory[2]}
	}

	reference, err := NewLaguerreFilter(&Params{Length: 20.5, Gamma: 0.8})
	if err != nil {
		t.Fatal(err)
	}
	candidate, err := NewLaguerreFilter(&Params{Length: 20.5, Gamma: 0.8})
	if err != nil {
		t.Fatal(err)
	}
	for _, sample := range testInput[:100] {
		reference.Update(sample)
		candidate.Update(sample)
	}

	stateBefore := candidate.State()
	missing := candidate.Update(math.NaN())
	if !math.IsNaN(missing.Laguerre) || !math.IsNaN(missing.UltimateSmoother) {
		t.Fatalf("expected (NaN, NaN) on missing sample, got %+v", missing)
	}
	if candidate.State() != stateBefore {
		t.Fatal("NaN sample mutated committed state")
	}

	if _, err := candidate.TryUpdate(math.Inf(1)); err == nil {
		t.Fatal("expected error for +Inf")
	}
	if _, err := candidate.TryUpdate(math.Inf(-1)); err == nil {
		t.Fatal("expected error for -Inf")
	}
	if candidate.State() != stateBefore {
		t.Fatal("Inf sample mutated committed state")
	}

	for _, sample := range testInput[100:] {
		want := reference.Update(sample)
		got := candidate.Update(sample)
		assertCloseOrNaN(t, got.Laguerre, want.Laguerre, exactTolerance, "post-NaN laguerre")
		assertCloseOrNaN(t, got.UltimateSmoother, want.UltimateSmoother, exactTolerance, "post-NaN ulsm")
	}

	candidate.Reset()
	if candidate.IsPrimed() || candidate.SamplesSeen() != 0 {
		t.Fatal("expected unprimed zero-count state after Reset()")
	}
	if candidate.Stages() != ([5]float64{}) {
		t.Fatalf("expected zero stages after Reset(), got %+v", candidate.Stages())
	}
	for barIndex, sample := range testInput {
		replayed := candidate.Update(sample)
		assertCloseOrNaN(t, replayed.Laguerre, expectedL20_5_G0_8_LAGUERRE[barIndex], fixtureTolerance, "replay")
	}

	barIndicator, err := NewLaguerreFilter(&Params{
		Length:       10.0,
		Gamma:        0.5,
		BarComponent: entities.BarMedianPrice,
	})
	if err != nil {
		t.Fatal(err)
	}
	directIndicator, err := NewLaguerreFilter(&Params{Length: 10.0, Gamma: 0.5})
	if err != nil {
		t.Fatal(err)
	}
	baseTime := time.Date(2025, time.July, 1, 0, 0, 0, 0, time.UTC)
	for barIndex := range 15 {
		barSample := &entities.Bar{
			Time:   baseTime.AddDate(0, 0, barIndex),
			Open:   testOpen[barIndex],
			High:   testHigh[barIndex],
			Low:    testLow[barIndex],
			Close:  testInput[barIndex],
			Volume: 1000.0,
		}
		barOut := barIndicator.UpdateBar(barSample)
		directOut := directIndicator.Update(barSample.Median())
		if len(barOut) != 2 {
			t.Fatalf("len(barOut) = %d, want 2", len(barOut))
		}
		primaryScalar, ok := barOut[0].(entities.Scalar)
		if !ok {
			t.Fatalf("barOut[0] type = %T, want entities.Scalar", barOut[0])
		}
		smootherScalar, ok := barOut[1].(entities.Scalar)
		if !ok {
			t.Fatalf("barOut[1] type = %T, want entities.Scalar", barOut[1])
		}
		assertCloseOrNaN(t, primaryScalar.Value, directOut.Laguerre, exactTolerance, "bar laguerre")
		assertCloseOrNaN(t, smootherScalar.Value, directOut.UltimateSmoother, exactTolerance, "bar ulsm")
	}

	entityIndicator, err := NewLaguerreFilterDefault()
	if err != nil {
		t.Fatal(err)
	}
	if got := len(entityIndicator.UpdateScalar(&entities.Scalar{Time: baseTime, Value: 100.0})); got != 2 {
		t.Fatalf("len(UpdateScalar) = %d, want 2", got)
	}
	if got := len(entityIndicator.UpdateQuote(&entities.Quote{Time: baseTime, Bid: 99.0, Ask: 101.0, BidSize: 10, AskSize: 10})); got != 2 {
		t.Fatalf("len(UpdateQuote) = %d, want 2", got)
	}
	if got := len(entityIndicator.UpdateTrade(&entities.Trade{Time: baseTime, Price: 102.0, Volume: 5})); got != 2 {
		t.Fatalf("len(UpdateTrade) = %d, want 2", got)
	}
}
