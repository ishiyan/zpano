//nolint:testpackage
package correlationangle

import (
	"fmt"
	"math"
	"testing"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
	"zpano/indicators/core/outputs/shape"
)

const baseTolerance = 5e-13

type referenceCase struct {
	period        int
	inputPeriod   float64
	expectedAngle []float64
	expectedState []float64
	expectedReal  []float64
	expectedImag  []float64
}

func assertCloseOrNaN(t *testing.T, actual, expected float64, barIndex int, label string) {
	t.Helper()
	if math.IsNaN(expected) {
		if !math.IsNaN(actual) {
			t.Fatalf("%s bar %d: expected NaN, got %.17g", label, barIndex, actual)
		}
		return
	}
	if math.IsNaN(actual) {
		t.Fatalf("%s bar %d: expected %.17g, got NaN", label, barIndex, expected)
	}
	allowed := math.Max(baseTolerance, baseTolerance*math.Abs(expected))
	if math.Abs(actual-expected) > allowed {
		t.Fatalf("%s bar %d: expected %.17g, got %.17g (diff %.3e > %.3e)",
			label, barIndex, expected, actual, math.Abs(actual-expected), allowed)
	}
}

func TestCorrelationAngleReferenceSeries(t *testing.T) {
	t.Parallel()

	cases := []referenceCase{
		{20, 20.0, expectedP20_IP20_ANGLE, expectedP20_IP20_STATE, expectedP20_IP20_REAL, expectedP20_IP20_IMAG},
		{14, 0.0, expectedP14_IP0_ANGLE, expectedP14_IP0_STATE, expectedP14_IP0_REAL, expectedP14_IP0_IMAG},
		{20, 0.0, expectedP20_IP0_ANGLE, expectedP20_IP0_STATE, expectedP20_IP0_REAL, expectedP20_IP0_IMAG},
		{10, 0.0, expectedP10_IP0_ANGLE, expectedP10_IP0_STATE, expectedP10_IP0_REAL, expectedP10_IP0_IMAG},
		{40, 0.0, expectedP40_IP0_ANGLE, expectedP40_IP0_STATE, expectedP40_IP0_REAL, expectedP40_IP0_IMAG},
		{60, 0.0, expectedP60_IP0_ANGLE, expectedP60_IP0_STATE, expectedP60_IP0_REAL, expectedP60_IP0_IMAG},
		{3, 0.0, expectedP3_IP0_ANGLE, expectedP3_IP0_STATE, expectedP3_IP0_REAL, expectedP3_IP0_IMAG},
		{4, 0.0, expectedP4_IP0_ANGLE, expectedP4_IP0_STATE, expectedP4_IP0_REAL, expectedP4_IP0_IMAG},
		{5, 0.0, expectedP5_IP0_ANGLE, expectedP5_IP0_STATE, expectedP5_IP0_REAL, expectedP5_IP0_IMAG},
		{252, 0.0, expectedP252_IP0_ANGLE, expectedP252_IP0_STATE, expectedP252_IP0_REAL, expectedP252_IP0_IMAG},
		{253, 0.0, expectedP253_IP0_ANGLE, expectedP253_IP0_STATE, expectedP253_IP0_REAL, expectedP253_IP0_IMAG},
		{20, 21.0, expectedP20_IP21_ANGLE, expectedP20_IP21_STATE, expectedP20_IP21_REAL, expectedP20_IP21_IMAG},
		{20, 30.0, expectedP20_IP30_ANGLE, expectedP20_IP30_STATE, expectedP20_IP30_REAL, expectedP20_IP30_IMAG},
		{20, 15.0, expectedP20_IP15_ANGLE, expectedP20_IP15_STATE, expectedP20_IP15_REAL, expectedP20_IP15_IMAG},
		{20, 40.0, expectedP20_IP40_ANGLE, expectedP20_IP40_STATE, expectedP20_IP40_REAL, expectedP20_IP40_IMAG},
		{20, 20.5, expectedP20_IP20_5_ANGLE, expectedP20_IP20_5_STATE, expectedP20_IP20_5_REAL, expectedP20_IP20_5_IMAG},
	}

	if len(testInput) != 252 {
		t.Fatalf("expected 252 reference bars, got %d", len(testInput))
	}

	for _, testCase := range cases {
		name := fmt.Sprintf("P%d_IP%s", testCase.period, FormatNumber(testCase.inputPeriod))
		t.Run(name, func(t *testing.T) {
			t.Parallel()

			indicator, err := NewCorrelationAngle(&Params{
				Period:      testCase.period,
				InputPeriod: testCase.inputPeriod,
			})
			if err != nil {
				t.Fatalf("NewCorrelationAngle failed: %v", err)
			}
			if indicator.WarmupBars() != testCase.period-1 {
				t.Fatalf("WarmupBars() = %d, want %d", indicator.WarmupBars(), testCase.period-1)
			}

			for barIndex, closePrice := range testInput {
				computed := indicator.Update(closePrice)
				wantPrimed := barIndex >= testCase.period-1
				if indicator.IsPrimed() != wantPrimed {
					t.Fatalf("bar %d: IsPrimed() = %v, want %v", barIndex, indicator.IsPrimed(), wantPrimed)
				}
				assertCloseOrNaN(t, computed.Angle, testCase.expectedAngle[barIndex], barIndex, "angle")
				if math.IsNaN(testCase.expectedState[barIndex]) {
					if !math.IsNaN(computed.State) {
						t.Fatalf("state bar %d: expected NaN, got %v", barIndex, computed.State)
					}
				} else if computed.State != testCase.expectedState[barIndex] {
					t.Fatalf("state bar %d: expected %v, got %v", barIndex, testCase.expectedState[barIndex], computed.State)
				}
				assertCloseOrNaN(t, computed.Real, testCase.expectedReal[barIndex], barIndex, "real")
				assertCloseOrNaN(t, computed.Imag, testCase.expectedImag[barIndex], barIndex, "imag")
			}
		})
	}
}

func TestCorrelationAngleMnemonicsAndMetadata(t *testing.T) {
	t.Parallel()

	defaults := DefaultParams()
	if got := defaults.Mnemonic(); got != "cora(20, 20)" {
		t.Fatalf("default Mnemonic() = %q, want %q", got, "cora(20, 20)")
	}
	if got := defaults.StateMnemonic(); got != "cora-state(20, 20)" {
		t.Fatalf("default StateMnemonic() = %q, want %q", got, "cora-state(20, 20)")
	}
	if got := defaults.RealMnemonic(); got != "cora-real(20, 20)" {
		t.Fatalf("default RealMnemonic() = %q, want %q", got, "cora-real(20, 20)")
	}
	if got := defaults.ImagMnemonic(); got != "cora-imag(20, 20)" {
		t.Fatalf("default ImagMnemonic() = %q, want %q", got, "cora-imag(20, 20)")
	}

	custom := Params{
		Period:       20,
		InputPeriod:  20.5,
		BarComponent: entities.BarMedianPrice,
	}
	if got := custom.Mnemonic(); got != "cora(20, 20.5, hl/2)" {
		t.Fatalf("custom Mnemonic() = %q, want %q", got, "cora(20, 20.5, hl/2)")
	}

	zeroInput := Params{
		Period:         14,
		InputPeriod:    math.Copysign(0.0, -1.0),
		QuoteComponent: entities.QuoteBidPrice,
		TradeComponent: entities.TradeVolume,
	}
	if got := zeroInput.Mnemonic(); got != "cora(14, 0, b, v)" {
		t.Fatalf("zeroInput Mnemonic() = %q, want %q", got, "cora(14, 0, b, v)")
	}

	indicator, err := NewCorrelationAngleDefault()
	if err != nil {
		t.Fatalf("NewCorrelationAngleDefault failed: %v", err)
	}
	meta := indicator.Metadata()
	if meta.Identifier != core.CorrelationAngle {
		t.Fatalf("Metadata().Identifier = %v, want %v", meta.Identifier, core.CorrelationAngle)
	}
	if meta.Mnemonic != "cora(20, 20)" {
		t.Fatalf("Metadata().Mnemonic = %q, want %q", meta.Mnemonic, "cora(20, 20)")
	}
	if meta.Description != "Correlation angle cora(20, 20)" {
		t.Fatalf("Metadata().Description = %q, want %q", meta.Description, "Correlation angle cora(20, 20)")
	}
	if len(meta.Outputs) != 4 {
		t.Fatalf("len(Metadata().Outputs) = %d, want 4", len(meta.Outputs))
	}

	expectedOutputs := []struct {
		kind        int
		mnemonic    string
		description string
	}{
		{int(Angle), "cora(20, 20)", "Correlation angle cora(20, 20)"},
		{int(State), "cora-state(20, 20)", "Correlation angle state cora-state(20, 20)"},
		{int(Real), "cora-real(20, 20)", "Correlation angle real cora-real(20, 20)"},
		{int(Imag), "cora-imag(20, 20)", "Correlation angle imaginary cora-imag(20, 20)"},
	}
	for outputIndex, want := range expectedOutputs {
		gotOutput := meta.Outputs[outputIndex]
		if gotOutput.Kind != want.kind || gotOutput.Shape != shape.Scalar ||
			gotOutput.Mnemonic != want.mnemonic || gotOutput.Description != want.description {
			t.Fatalf("output %d mismatch: got %+v, want %+v", outputIndex, gotOutput, want)
		}
	}

	descriptor, found := core.DescriptorOf(core.CorrelationAngle)
	if !found {
		t.Fatalf("DescriptorOf(CorrelationAngle) not found")
	}
	if descriptor.Family != "John Ehlers" || len(descriptor.Outputs) != 4 {
		t.Fatalf("unexpected descriptor: %+v", descriptor)
	}
	expectedRoles := []core.Role{core.CyclePhase, core.RegimeFlag, core.Correlation, core.Correlation}
	for outputIndex, wantRole := range expectedRoles {
		if descriptor.Outputs[outputIndex].Role != wantRole || descriptor.Outputs[outputIndex].Pane != core.Own {
			t.Fatalf("descriptor output %d = %+v", outputIndex, descriptor.Outputs[outputIndex])
		}
	}
}

func TestCorrelationAngleValidationNaNResetAndEntities(t *testing.T) {
	t.Parallel()

	invalidParams := []Params{
		{Period: 0, InputPeriod: 20.0},
		{Period: -4, InputPeriod: 20.0},
		{Period: maxPeriodLength + 1, InputPeriod: 20.0},
		{Period: 20, InputPeriod: -0.5},
		{Period: 20, InputPeriod: math.NaN()},
		{Period: 20, InputPeriod: math.Inf(1)},
		{Period: 20, InputPeriod: math.Inf(-1)},
		{Period: 20, InputPeriod: 0.0, BarComponent: entities.BarComponent(99)},
	}
	for _, bad := range invalidParams {
		candidate := bad
		if _, err := NewCorrelationAngle(&candidate); err == nil {
			t.Fatalf("expected error for invalid params %+v", bad)
		}
	}

	reference, err := NewCorrelationAngleDefault()
	if err != nil {
		t.Fatalf("NewCorrelationAngleDefault failed: %v", err)
	}
	candidate, err := NewCorrelationAngle(nil)
	if err != nil {
		t.Fatalf("NewCorrelationAngle(nil) failed: %v", err)
	}

	for barIndex := range 30 {
		reference.Update(testInput[barIndex])
		candidate.Update(testInput[barIndex])
	}

	snapshotBefore := candidate.State()
	missing := candidate.Update(math.NaN())
	if !math.IsNaN(missing.Angle) || !math.IsNaN(missing.State) || !math.IsNaN(missing.Real) || !math.IsNaN(missing.Imag) {
		t.Fatalf("expected all-NaN output on NaN input, got %+v", missing)
	}
	if candidate.State() != snapshotBefore {
		t.Fatalf("NaN input mutated state: got %+v, want %+v", candidate.State(), snapshotBefore)
	}

	for _, infiniteSample := range []float64{math.Inf(1), math.Inf(-1)} {
		if _, tryErr := candidate.TryUpdate(infiniteSample); tryErr == nil {
			t.Fatalf("expected TryUpdate error on %v", infiniteSample)
		}
		if candidate.State() != snapshotBefore {
			t.Fatalf("rejected sample mutated state: got %+v, want %+v", candidate.State(), snapshotBefore)
		}
	}

	for barIndex := 30; barIndex < len(testInput); barIndex++ {
		if candidate.Update(testInput[barIndex]) != reference.Update(testInput[barIndex]) {
			t.Fatalf("diverged after NaN/Inf rejection at bar %d", barIndex)
		}
	}

	overflow, err := NewCorrelationAngle(&Params{Period: 3, InputPeriod: 0.0})
	if err != nil {
		t.Fatalf("overflow setup failed: %v", err)
	}
	overflow.Update(3e153)
	overflow.Update(-3e153)
	if _, overflowErr := overflow.TryUpdate(3e153); overflowErr == nil {
		t.Fatalf("expected correlation overflow error")
	}
	if overflow.SamplesSeen() != 2 {
		t.Fatalf("SamplesSeen() after failed TryUpdate = %d, want 2", overflow.SamplesSeen())
	}

	tinyInputPeriod, err := NewCorrelationAngle(&Params{Period: 20, InputPeriod: math.SmallestNonzeroFloat64})
	if err != nil {
		t.Fatalf("tinyInputPeriod setup failed: %v", err)
	}
	if _, tinyErr := tinyInputPeriod.TryUpdate(1.0); tinyErr == nil {
		t.Fatalf("expected synthetic argument overflow error")
	}
	if tinyInputPeriod.SamplesSeen() != 0 {
		t.Fatalf("SamplesSeen() after synthetic overflow = %d, want 0", tinyInputPeriod.SamplesSeen())
	}

	candidate.Reset()
	if candidate.IsPrimed() || candidate.SamplesSeen() != 0 {
		t.Fatalf("Reset() left primed=%v samplesSeen=%d", candidate.IsPrimed(), candidate.SamplesSeen())
	}
	for barIndex, closePrice := range testInput {
		replayed := candidate.Update(closePrice)
		assertCloseOrNaN(t, replayed.Angle, expectedP20_IP20_ANGLE[barIndex], barIndex, "reset.angle")
	}

	barIndicator, err := NewCorrelationAngle(&Params{
		Period:       10,
		InputPeriod:  0.0,
		BarComponent: entities.BarMedianPrice,
	})
	if err != nil {
		t.Fatalf("barIndicator setup failed: %v", err)
	}
	directIndicator, err := NewCorrelationAngle(&Params{Period: 10, InputPeriod: 0.0})
	if err != nil {
		t.Fatalf("directIndicator setup failed: %v", err)
	}
	baseTime := time.Date(2026, time.January, 1, 0, 0, 0, 0, time.UTC)
	for barIndex := range 20 {
		barSample := entities.Bar{
			Time:   baseTime.Add(time.Duration(barIndex) * time.Minute),
			Open:   testOpen[barIndex],
			High:   testHigh[barIndex],
			Low:    testLow[barIndex],
			Close:  testInput[barIndex],
			Volume: 1000.0,
		}
		barOutputs := barIndicator.UpdateBar(&barSample)
		directOutputs := directIndicator.Update(barSample.Median())
		if len(barOutputs) != 4 {
			t.Fatalf("len(UpdateBar) = %d, want 4", len(barOutputs))
		}
		scalarAngle, ok := barOutputs[0].(entities.Scalar)
		if !ok {
			t.Fatalf("expected entities.Scalar output, got %T", barOutputs[0])
		}
		assertCloseOrNaN(t, scalarAngle.Value, directOutputs.Angle, barIndex, "bar.angle")
	}

	entityIndicator, err := NewCorrelationAngle(&Params{Period: 2, InputPeriod: 0.0})
	if err != nil {
		t.Fatalf("entityIndicator setup failed: %v", err)
	}
	if got := len(entityIndicator.UpdateScalar(&entities.Scalar{Time: baseTime, Value: 100.0})); got != 4 {
		t.Fatalf("len(UpdateScalar) = %d, want 4", got)
	}
	if got := len(entityIndicator.UpdateQuote(&entities.Quote{Time: baseTime, Bid: 99.0, Ask: 101.0, BidSize: 10.0, AskSize: 10.0})); got != 4 {
		t.Fatalf("len(UpdateQuote) = %d, want 4", got)
	}
	if got := len(entityIndicator.UpdateTrade(&entities.Trade{Time: baseTime, Price: 102.0, Volume: 5.0})); got != 4 {
		t.Fatalf("len(UpdateTrade) = %d, want 4", got)
	}
}
