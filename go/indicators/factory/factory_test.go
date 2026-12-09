package factory_test

import (
	"testing"

	"zpano/indicators/core"
	"zpano/indicators/factory"
)

func TestFactoryZeroLagErrorCorrectingExponentialMovingAverage(t *testing.T) {
	t.Parallel()

	defaultIndicator, err := factory.New(core.ZeroLagErrorCorrectingExponentialMovingAverage, "{}")
	if err != nil {
		t.Fatalf("default factory construction failed: %v", err)
	}
	if got := defaultIndicator.Metadata().Mnemonic; got != "zecema(20, 50)" {
		t.Fatalf("default mnemonic = %q, want %q", got, "zecema(20, 50)")
	}
	if got := len(defaultIndicator.Metadata().Outputs); got != 2 {
		t.Fatalf("len(outputs) = %d, want 2", got)
	}

	zeroGainIndicator, err := factory.New(core.ZeroLagErrorCorrectingExponentialMovingAverage, `{"length": 12, "gainLimit": 0, "barComponent": "median"}`)
	if err != nil {
		t.Fatalf("custom length factory construction failed: %v", err)
	}
	if got := zeroGainIndicator.Metadata().Mnemonic; got != "zecema(12, 0, hl/2)" {
		t.Fatalf("custom length mnemonic = %q, want %q", got, "zecema(12, 0, hl/2)")
	}

	alphaIndicator, err := factory.New(core.ZeroLagErrorCorrectingExponentialMovingAverage, `{"smoothingFactor": 0.2, "gainLimit": 22}`)
	if err != nil {
		t.Fatalf("smoothingFactor factory construction failed: %v", err)
	}
	if got := alphaIndicator.Metadata().Mnemonic; got != "zecema(9, 0.20000000, 22)" {
		t.Fatalf("smoothingFactor mnemonic = %q, want %q", got, "zecema(9, 0.20000000, 22)")
	}

	invalidJSONCases := []string{
		`{"gainStep": 0.1}`,
		`{"length": 20, "smoothingFactor": 0.1}`,
		`{"length": 0}`,
		`{"length": 1.5}`,
		`{"gainLimit": -1}`,
		`{"gainLimit": 2.5}`,
		`{"smoothingFactor": 0}`,
	}
	for _, payload := range invalidJSONCases {
		if _, err := factory.New(core.ZeroLagErrorCorrectingExponentialMovingAverage, payload); err == nil {
			t.Fatalf("expected error for payload %s", payload)
		}
	}
}

func TestFactoryCombBandPassSpectrum(t *testing.T) {
	t.Parallel()

	defaultIndicator, err := factory.New(core.CombBandPassSpectrum, "{}")
	if err != nil {
		t.Fatalf("default factory construction failed: %v", err)
	}
	if got := defaultIndicator.Metadata().Mnemonic; got != "cbps(10, 48, 0.3, 48, 10)" {
		t.Fatalf("default mnemonic = %q, want %q", got, "cbps(10, 48, 0.3, 48, 10)")
	}
	if got := len(defaultIndicator.Metadata().Outputs); got != 2 {
		t.Fatalf("len(outputs) = %d, want 2", got)
	}
	if got := defaultIndicator.Metadata().Outputs[1].Mnemonic; got != "cbps-dc(10, 48, 0.3, 48, 10)" {
		t.Fatalf("default dc mnemonic = %q, want %q", got, "cbps-dc(10, 48, 0.3, 48, 10)")
	}

	customIndicator, err := factory.New(
		core.CombBandPassSpectrum,
		`{"minPeriod": 8, "maxPeriod": 32, "bandwidth": 0.4, "highpassPeriod": 40, "smoothingPeriod": 10.5, "spectralDilationCompensation": false, "enhanceResolution": true, "barComponent": "median"}`,
	)
	if err != nil {
		t.Fatalf("custom factory construction failed: %v", err)
	}
	if got := customIndicator.Metadata().Mnemonic; got != "cbps(8, 32, 0.4, 40, 10.5, no-sdc, enh, hl/2)" {
		t.Fatalf("custom mnemonic = %q, want %q", got, "cbps(8, 32, 0.4, 40, 10.5, no-sdc, enh, hl/2)")
	}
	if got := customIndicator.Metadata().Outputs[1].Mnemonic; got != "cbps-dc(8, 32, 0.4, 40, 10.5, no-sdc, hl/2)" {
		t.Fatalf("custom dc mnemonic = %q, want %q", got, "cbps-dc(8, 32, 0.4, 40, 10.5, no-sdc, hl/2)")
	}

	invalidJSONCases := []string{
		`{"length": 48}`,
		`{"windowLength": 48}`,
		`{"disableSpectralDilationCompensation": true}`,
		`{"disableAutomaticGainControl": true}`,
		`{"automaticGainControlDecayFactor": 0.995}`,
		`{"fixedNormalization": true}`,
		`{"unknownField": 1}`,
		`{"minPeriod": 10.5}`,
		`{"minPeriod": 2}`,
		`{"maxPeriod": 9}`,
		`{"bandwidth": 0}`,
		`{"bandwidth": 2.5}`,
		`{"highpassPeriod": 4}`,
		`{"smoothingPeriod": 1}`,
		`{"spectralDilationCompensation": 1}`,
		`{"enhanceResolution": "yes"}`,
		`{"minPeriod": null}`,
	}
	for _, payload := range invalidJSONCases {
		if _, err := factory.New(core.CombBandPassSpectrum, payload); err == nil {
			t.Fatalf("expected error for payload %s", payload)
		}
	}
}

func TestFactoryDiscreteFourierTransformSpectrum(t *testing.T) {
	t.Parallel()

	defaultIndicator, err := factory.New(core.DiscreteFourierTransformSpectrum, "{}")
	if err != nil {
		t.Fatalf("default factory construction failed: %v", err)
	}
	if got := defaultIndicator.Metadata().Mnemonic; got != "dftps(10, 48, 48, 48, 10)" {
		t.Fatalf("default mnemonic = %q, want %q", got, "dftps(10, 48, 48, 48, 10)")
	}
	if got := len(defaultIndicator.Metadata().Outputs); got != 2 {
		t.Fatalf("len(outputs) = %d, want 2", got)
	}

	customIndicator, err := factory.New(
		core.DiscreteFourierTransformSpectrum,
		`{"minPeriod": 8, "maxPeriod": 32, "windowLength": 24, "highpassPeriod": 40, "smoothingPeriod": 10.5, "spectralDilationCompensation": false, "enhanceResolution": true, "barComponent": "median"}`,
	)
	if err != nil {
		t.Fatalf("custom factory construction failed: %v", err)
	}
	if got := customIndicator.Metadata().Mnemonic; got != "dftps(8, 32, 24, 40, 10.5, no-sdc, enh, hl/2)" {
		t.Fatalf("custom mnemonic = %q, want %q", got, "dftps(8, 32, 24, 40, 10.5, no-sdc, enh, hl/2)")
	}
	if got := customIndicator.Metadata().Outputs[1].Mnemonic; got != "dftps-dc(8, 32, 24, 40, 10.5, no-sdc, hl/2)" {
		t.Fatalf("custom dc mnemonic = %q, want %q", got, "dftps-dc(8, 32, 24, 40, 10.5, no-sdc, hl/2)")
	}

	invalidJSONCases := []string{
		`{"length": 48}`,
		`{"spectrumResolution": 1}`,
		`{"disableSpectralDilationCompensation": true}`,
		`{"disableAutomaticGainControl": true}`,
		`{"automaticGainControlDecayFactor": 0.995}`,
		`{"fixedNormalization": true}`,
		`{"unknownField": 1}`,
		`{"minPeriod": 10.5}`,
		`{"minPeriod": 2}`,
		`{"maxPeriod": 9}`,
		`{"windowLength": 1}`,
		`{"windowLength": 12.5}`,
		`{"highpassPeriod": 4}`,
		`{"smoothingPeriod": 1}`,
		`{"spectralDilationCompensation": 1}`,
		`{"enhanceResolution": "yes"}`,
		`{"minPeriod": null}`,
	}
	for _, payload := range invalidJSONCases {
		if _, err := factory.New(core.DiscreteFourierTransformSpectrum, payload); err == nil {
			t.Fatalf("expected error for payload %s", payload)
		}
	}
}

func TestFactoryAutoCorrelationPeriodogram(t *testing.T) {
	t.Parallel()

	defaultIndicator, err := factory.New(core.AutoCorrelationPeriodogram, "{}")
	if err != nil {
		t.Fatalf("default factory construction failed: %v", err)
	}
	if got := defaultIndicator.Metadata().Mnemonic; got != "acp(8, 48, 3)" {
		t.Fatalf("default mnemonic = %q, want %q", got, "acp(8, 48, 3)")
	}
	if got := len(defaultIndicator.Metadata().Outputs); got != 2 {
		t.Fatalf("len(outputs) = %d, want 2", got)
	}
	if got := defaultIndicator.Metadata().Outputs[1].Mnemonic; got != "acp-dc(8, 48, 3)" {
		t.Fatalf("default dc mnemonic = %q, want %q", got, "acp-dc(8, 48, 3)")
	}

	bookDefaultIndicator, err := factory.New(core.AutoCorrelationPeriodogram, `{"source": "book", "enhanceResolution": true}`)
	if err != nil {
		t.Fatalf("book factory construction failed: %v", err)
	}
	if got := bookDefaultIndicator.Metadata().Mnemonic; got != "acp(10, 48, 3, book, enh)" {
		t.Fatalf("book mnemonic = %q, want %q", got, "acp(10, 48, 3, book, enh)")
	}
	if got := bookDefaultIndicator.Metadata().Outputs[1].Mnemonic; got != "acp-dc(10, 48, 3, book)" {
		t.Fatalf("book dc mnemonic = %q, want %q", got, "acp-dc(10, 48, 3, book)")
	}

	customIndicator, err := factory.New(
		core.AutoCorrelationPeriodogram,
		`{"source": "article", "minPeriod": 10, "maxPeriod": 40, "averagingLength": 0, "enhanceResolution": true, "barComponent": "median"}`,
	)
	if err != nil {
		t.Fatalf("custom factory construction failed: %v", err)
	}
	if got := customIndicator.Metadata().Mnemonic; got != "acp(10, 40, 0, enh, hl/2)" {
		t.Fatalf("custom mnemonic = %q, want %q", got, "acp(10, 40, 0, enh, hl/2)")
	}
	if got := customIndicator.Metadata().Outputs[1].Mnemonic; got != "acp-dc(10, 40, 0, enh, hl/2)" {
		t.Fatalf("custom dc mnemonic = %q, want %q", got, "acp-dc(10, 40, 0, enh, hl/2)")
	}

	invalidJSONCases := []string{
		`{"minPeriod": 0}`,
		`{"minPeriod": 2}`,
		`{"minPeriod": 8.5}`,
		`{"minPeriod": null}`,
		`{"maxPeriod": 4}`,
		`{"maxPeriod": 8}`,
		`{"maxPeriod": 48.5}`,
		`{"averagingLength": 1}`,
		`{"averagingLength": -1}`,
		`{"averagingLength": 3.5}`,
		`{"source": "literal370"}`,
		`{"source": 1}`,
		`{"enhanceResolution": 1}`,
		`{"disableAutomaticGainControl": true}`,
		`{"automaticGainControlDecayFactor": 0.995}`,
		`{"fixedNormalization": true}`,
		`{"unknownField": 1}`,
	}
	for _, payload := range invalidJSONCases {
		if _, err := factory.New(core.AutoCorrelationPeriodogram, payload); err == nil {
			t.Fatalf("expected error for payload %s", payload)
		}
	}
}

func TestFactoryTransformedDiscreteFourierTransformSpectrumStrict(t *testing.T) {
	t.Parallel()

	defaultIndicator, err := factory.New(core.TransformedDiscreteFourierTransformSpectrum, `{}`)
	if err != nil {
		t.Fatalf("default factory construction failed: %v", err)
	}
	if got := defaultIndicator.Metadata().Mnemonic; got != "tdfts(8, 50, 50, 40)" {
		t.Fatalf("default mnemonic = %q, want %q", got, "tdfts(8, 50, 50, 40)")
	}
	if got := len(defaultIndicator.Metadata().Outputs); got != 2 {
		t.Fatalf("len(outputs) = %d, want 2", len(defaultIndicator.Metadata().Outputs))
	}
	if got := defaultIndicator.Metadata().Outputs[1].Mnemonic; got != "tdfts-dc(8, 50, 50, 40)" {
		t.Fatalf("default dc mnemonic = %q, want %q", got, "tdfts-dc(8, 50, 50, 40)")
	}

	customIndicator, err := factory.New(
		core.TransformedDiscreteFourierTransformSpectrum,
		`{"minPeriod": 10, "maxPeriod": 30, "windowLength": 48, "highpassPeriod": 40.5, "barComponent": "median"}`,
	)
	if err != nil {
		t.Fatalf("custom factory construction failed: %v", err)
	}
	if got := customIndicator.Metadata().Mnemonic; got != "tdfts(10, 30, 48, 40.5, hl/2)" {
		t.Fatalf("custom mnemonic = %q, want %q", got, "tdfts(10, 30, 48, 40.5, hl/2)")
	}

	invalidJSONCases := []string{
		`{"minPeriod": 7}`,
		`{"minPeriod": 8.5}`,
		`{"minPeriod": null}`,
		`{"maxPeriod": 7}`,
		`{"windowLength": 0}`,
		`{"windowLength": 10.5}`,
		`{"highpassPeriod": 4.0}`,
		`{"unknownField": 1}`,
	}
	for _, payload := range invalidJSONCases {
		if _, err := factory.New(core.TransformedDiscreteFourierTransformSpectrum, payload); err == nil {
			t.Fatalf("expected error for payload %s", payload)
		}
	}
}

func TestFactoryAutoCorrelationHeatmapStrict(t *testing.T) {
	t.Parallel()

	defaultIndicator, err := factory.New(core.AutoCorrelationHeatmap, `{}`)
	if err != nil {
		t.Fatalf("default factory construction failed: %v", err)
	}
	if got := defaultIndicator.Metadata().Mnemonic; got != "ach(20, 20, 99)" {
		t.Fatalf("default mnemonic = %q, want %q", got, "ach(20, 20, 99)")
	}
	if got := len(defaultIndicator.Metadata().Outputs); got != 1 {
		t.Fatalf("len(outputs) = %d, want 1", got)
	}

	customIndicator, err := factory.New(
		core.AutoCorrelationHeatmap,
		`{"length": 20, "smoothingPeriod": 10.5, "maxLag": 0, "barComponent": "median"}`,
	)
	if err != nil {
		t.Fatalf("custom factory construction failed: %v", err)
	}
	if got := customIndicator.Metadata().Mnemonic; got != "ach(20, 10.5, 0, hl/2)" {
		t.Fatalf("custom mnemonic = %q, want %q", got, "ach(20, 10.5, 0, hl/2)")
	}

	invalidJSONCases := []string{
		`{"length": 1}`,
		`{"length": 2.5}`,
		`{"length": null}`,
		`{"smoothingPeriod": 0.5}`,
		`{"maxLag": -1}`,
		`{"maxLag": 100}`,
		`{"maxLag": 1.5}`,
		`{"unknownField": 1}`,
	}
	for _, payload := range invalidJSONCases {
		if _, err := factory.New(core.AutoCorrelationHeatmap, payload); err == nil {
			t.Fatalf("expected error for payload %s", payload)
		}
	}
}

func TestFactoryRoofedAutoCorrelationHeatmapStrict(t *testing.T) {
	t.Parallel()

	defaultIndicator, err := factory.New(core.RoofedAutoCorrelationHeatmap, `{}`)
	if err != nil {
		t.Fatalf("default factory construction failed: %v", err)
	}
	if got := defaultIndicator.Metadata().Mnemonic; got != "rach(3, 48, 0, 48, 10)" {
		t.Fatalf("default mnemonic = %q, want %q", got, "rach(3, 48, 0, 48, 10)")
	}
	if got := len(defaultIndicator.Metadata().Outputs); got != 1 {
		t.Fatalf("len(outputs) = %d, want 1", got)
	}

	customIndicator, err := factory.New(
		core.RoofedAutoCorrelationHeatmap,
		`{"minLag": 0, "maxLag": 0, "averagingLength": 3, "highpassPeriod": 24, "smoothingPeriod": 10.5, "barComponent": "median"}`,
	)
	if err != nil {
		t.Fatalf("custom factory construction failed: %v", err)
	}
	if got := customIndicator.Metadata().Mnemonic; got != "rach(0, 0, 3, 24, 10.5, hl/2)" {
		t.Fatalf("custom mnemonic = %q, want %q", got, "rach(0, 0, 3, 24, 10.5, hl/2)")
	}

	invalidJSONCases := []string{
		`{"minLag": -1}`,
		`{"minLag": 2.5}`,
		`{"minLag": null}`,
		`{"minLag": 10, "maxLag": 9}`,
		`{"averagingLength": -1}`,
		`{"averagingLength": 1.5}`,
		`{"highpassPeriod": 4.9}`,
		`{"smoothingPeriod": 1.9}`,
		`{"unknownField": 1}`,
	}
	for _, payload := range invalidJSONCases {
		if _, err := factory.New(core.RoofedAutoCorrelationHeatmap, payload); err == nil {
			t.Fatalf("expected error for payload %s", payload)
		}
	}
}

func TestFactoryFilterBankSpectrumStrict(t *testing.T) {
	t.Parallel()

	defaultIndicator, err := factory.New(core.FilterBankSpectrum, `{}`)
	if err != nil {
		t.Fatalf("default factory construction failed: %v", err)
	}
	if got := defaultIndicator.Metadata().Mnemonic; got != "fbs(8, 50, 10, 40, 10, 0.15)" {
		t.Fatalf("default mnemonic = %q, want %q", got, "fbs(8, 50, 10, 40, 10, 0.15)")
	}
	if got := len(defaultIndicator.Metadata().Outputs); got != 4 {
		t.Fatalf("len(outputs) = %d, want 4", got)
	}

	customIndicator, err := factory.New(
		core.FilterBankSpectrum,
		`{"minPeriod": 10, "maxPeriod": 30, "centroidMinPeriod": 12, "highpassPeriod": 40.5, "medianLength": 5, "bandwidth": 0.10, "barComponent": "median"}`,
	)
	if err != nil {
		t.Fatalf("custom factory construction failed: %v", err)
	}
	if got := customIndicator.Metadata().Mnemonic; got != "fbs(10, 30, 12, 40.5, 5, 0.1, hl/2)" {
		t.Fatalf("custom mnemonic = %q, want %q", got, "fbs(10, 30, 12, 40.5, 5, 0.1, hl/2)")
	}

	invalidJSONCases := []string{
		`{"minPeriod": null}`,
		`{"minPeriod": 7}`,
		`{"minPeriod": 20, "maxPeriod": 19}`,
		`{"centroidMinPeriod": 7}`,
		`{"centroidMinPeriod": 51}`,
		`{"highpassPeriod": 4.0}`,
		`{"medianLength": 0}`,
		`{"medianLength": 2.5}`,
		`{"bandwidth": 0.0}`,
		`{"bandwidth": 0.51}`,
		`{"unknownField": 1}`,
	}
	for _, payload := range invalidJSONCases {
		if _, err := factory.New(core.FilterBankSpectrum, payload); err == nil {
			t.Fatalf("expected error for payload %s", payload)
		}
	}
}

func TestFactoryGriffithsSpectrumStrict(t *testing.T) {
	t.Parallel()

	defaultIndicator, err := factory.New(core.GriffithsSpectrum, `{}`)
	if err != nil {
		t.Fatalf("default factory construction failed: %v", err)
	}
	if got := defaultIndicator.Metadata().Mnemonic; got != "gs(10, 40, 40)" {
		t.Fatalf("default mnemonic = %q, want %q", got, "gs(10, 40, 40)")
	}
	if got := len(defaultIndicator.Metadata().Outputs); got != 2 {
		t.Fatalf("len(outputs) = %d, want 2", got)
	}

	customIndicator, err := factory.New(
		core.GriffithsSpectrum,
		`{"lowerBound": 12, "upperBound": 24, "length": 24, "barComponent": "median"}`,
	)
	if err != nil {
		t.Fatalf("custom factory construction failed: %v", err)
	}
	if got := customIndicator.Metadata().Mnemonic; got != "gs(12, 24, 24, hl/2)" {
		t.Fatalf("custom mnemonic = %q, want %q", got, "gs(12, 24, 24, hl/2)")
	}

	invalidJSONCases := []string{
		`{"lowerBound": null}`,
		`{"lowerBound": 2}`,
		`{"lowerBound": 40, "upperBound": 40}`,
		`{"upperBound": 100}`,
		`{"length": 1}`,
		`{"length": 100}`,
		`{"length": 10.5}`,
		`{"unknownField": 1}`,
	}
	for _, payload := range invalidJSONCases {
		if _, err := factory.New(core.GriffithsSpectrum, payload); err == nil {
			t.Fatalf("expected error for payload %s", payload)
		}
	}
}

func TestFactoryGriffithsDominantCycleStrict(t *testing.T) {
	t.Parallel()

	defaultIndicator, err := factory.New(core.GriffithsDominantCycle, `{}`)
	if err != nil {
		t.Fatalf("default factory construction failed: %v", err)
	}
	if got := defaultIndicator.Metadata().Mnemonic; got != "gdc(18, 40, 40)" {
		t.Fatalf("default mnemonic = %q, want %q", got, "gdc(18, 40, 40)")
	}
	if got := len(defaultIndicator.Metadata().Outputs); got != 1 {
		t.Fatalf("len(outputs) = %d, want 1", got)
	}

	customIndicator, err := factory.New(
		core.GriffithsDominantCycle,
		`{"lowerBound": 12, "upperBound": 24, "length": 24, "barComponent": "median"}`,
	)
	if err != nil {
		t.Fatalf("custom factory construction failed: %v", err)
	}
	if got := customIndicator.Metadata().Mnemonic; got != "gdc(12, 24, 24, hl/2)" {
		t.Fatalf("custom mnemonic = %q, want %q", got, "gdc(12, 24, 24, hl/2)")
	}

	invalidJSONCases := []string{
		`{"lowerBound": null}`,
		`{"lowerBound": 2}`,
		`{"lowerBound": 40, "upperBound": 40}`,
		`{"upperBound": 201}`,
		`{"length": 1}`,
		`{"length": 201}`,
		`{"length": 10.5}`,
		`{"unknownField": 1}`,
	}
	for _, payload := range invalidJSONCases {
		if _, err := factory.New(core.GriffithsDominantCycle, payload); err == nil {
			t.Fatalf("expected error for payload %s", payload)
		}
	}
}

func TestFactoryGriffithsPredictorStrict(t *testing.T) {
	t.Parallel()

	defaultIndicator, err := factory.New(core.GriffithsPredictor, `{}`)
	if err != nil {
		t.Fatalf("default factory construction failed: %v", err)
	}
	if got := defaultIndicator.Metadata().Mnemonic; got != "gp(18, 40, 18, 2)" {
		t.Fatalf("default mnemonic = %q, want %q", got, "gp(18, 40, 18, 2)")
	}
	if got := len(defaultIndicator.Metadata().Outputs); got != 2 {
		t.Fatalf("len(outputs) = %d, want 2", got)
	}

	customIndicator, err := factory.New(
		core.GriffithsPredictor,
		`{"lowerBound": 12, "upperBound": 24, "length": 24, "barsForward": 3, "predictorMode": "tradestation", "barComponent": "median"}`,
	)
	if err != nil {
		t.Fatalf("custom factory construction failed: %v", err)
	}
	if got := customIndicator.Metadata().Mnemonic; got != "gp(12, 24, 24, 3, tradestation, hl/2)" {
		t.Fatalf("custom mnemonic = %q, want %q", got, "gp(12, 24, 24, 3, tradestation, hl/2)")
	}

	invalidJSONCases := []string{
		`{"lowerBound": null}`,
		`{"lowerBound": 2}`,
		`{"lowerBound": 40, "upperBound": 40}`,
		`{"upperBound": 201}`,
		`{"length": 1}`,
		`{"length": 201}`,
		`{"length": 10.5}`,
		`{"barsForward": 0}`,
		`{"barsForward": 201}`,
		`{"predictorMode": "invalid"}`,
		`{"predictorMode": 1}`,
		`{"unknownField": 1}`,
	}
	for _, payload := range invalidJSONCases {
		if _, err := factory.New(core.GriffithsPredictor, payload); err == nil {
			t.Fatalf("expected error for payload %s", payload)
		}
	}
}

func TestFactoryBandPassIndicatorStrict(t *testing.T) {
	t.Parallel()

	defaultIndicator, err := factory.New(core.BandPassIndicator, `{}`)
	if err != nil {
		t.Fatalf("default factory construction failed: %v", err)
	}
	if got := defaultIndicator.Metadata().Mnemonic; got != "bpi(20, 0.3)" {
		t.Fatalf("default mnemonic = %q, want %q", got, "bpi(20, 0.3)")
	}
	if got := len(defaultIndicator.Metadata().Outputs); got != 2 {
		t.Fatalf("len(outputs) = %d, want 2", got)
	}

	customIndicator, err := factory.New(
		core.BandPassIndicator,
		`{"period": 20.5, "bandwidth": 0.7, "barComponent": "median"}`,
	)
	if err != nil {
		t.Fatalf("custom factory construction failed: %v", err)
	}
	if got := customIndicator.Metadata().Mnemonic; got != "bpi(20.5, 0.7, hl/2)" {
		t.Fatalf("custom mnemonic = %q, want %q", got, "bpi(20.5, 0.7, hl/2)")
	}

	invalidJSONCases := []string{
		`{"period": null}`,
		`{"bandwidth": null}`,
		`{"period": 5}`,
		`{"period": 0}`,
		`{"bandwidth": 0}`,
		`{"bandwidth": -0.1}`,
		`{"period": 6, "bandwidth": 1}`,
		`{"period": true}`,
		`{"bandwidth": false}`,
		`{"unknownField": 1}`,
	}
	for _, payload := range invalidJSONCases {
		if _, err := factory.New(core.BandPassIndicator, payload); err == nil {
			t.Fatalf("expected error for payload %s", payload)
		}
	}
}

func TestFactoryDecyclerStrict(t *testing.T) {
	t.Parallel()

	defaultIndicator, err := factory.New(core.Decycler, `{}`)
	if err != nil {
		t.Fatalf("default factory construction failed: %v", err)
	}
	if got := defaultIndicator.Metadata().Mnemonic; got != "dccl(60)" {
		t.Fatalf("default mnemonic = %q, want %q", got, "dccl(60)")
	}
	if got := len(defaultIndicator.Metadata().Outputs); got != 1 {
		t.Fatalf("len(outputs) = %d, want 1", got)
	}

	customIndicator, err := factory.New(
		core.Decycler,
		`{"cutoff": 30.5, "barComponent": "median"}`,
	)
	if err != nil {
		t.Fatalf("custom factory construction failed: %v", err)
	}
	if got := customIndicator.Metadata().Mnemonic; got != "dccl(30.5, hl/2)" {
		t.Fatalf("custom mnemonic = %q, want %q", got, "dccl(30.5, hl/2)")
	}

	invalidJSONCases := []string{
		`{"cutoff": null}`,
		`{"cutoff": 4}`,
		`{"cutoff": 0}`,
		`{"cutoff": -1}`,
		`{"cutoff": true}`,
		`{"cutoff": false}`,
		`{"cutoff": "60"}`,
		`{"unknownField": 1}`,
	}
	for _, payload := range invalidJSONCases {
		if _, err := factory.New(core.Decycler, payload); err == nil {
			t.Fatalf("expected error for payload %s", payload)
		}
	}
}

func TestFactoryDecyclerOscillatorStrict(t *testing.T) {
	t.Parallel()

	defaultIndicator, err := factory.New(core.DecyclerOscillator, `{}`)
	if err != nil {
		t.Fatalf("default factory construction failed: %v", err)
	}
	if got := defaultIndicator.Metadata().Mnemonic; got != "dcclosc(30, 60)" {
		t.Fatalf("default mnemonic = %q, want %q", got, "dcclosc(30, 60)")
	}
	if got := len(defaultIndicator.Metadata().Outputs); got != 1 {
		t.Fatalf("len(outputs) = %d, want 1", got)
	}

	customIndicator, err := factory.New(
		core.DecyclerOscillator,
		`{"highpassPeriod1": 30.5, "highpassPeriod2": 60.5, "barComponent": "median"}`,
	)
	if err != nil {
		t.Fatalf("custom factory construction failed: %v", err)
	}
	if got := customIndicator.Metadata().Mnemonic; got != "dcclosc(30.5, 60.5, hl/2)" {
		t.Fatalf("custom mnemonic = %q, want %q", got, "dcclosc(30.5, 60.5, hl/2)")
	}

	invalidJSONCases := []string{
		`{"highpassPeriod1": null}`,
		`{"highpassPeriod2": null}`,
		`{"highpassPeriod1": 4}`,
		`{"highpassPeriod2": 4}`,
		`{"highpassPeriod1": 0}`,
		`{"highpassPeriod2": -1}`,
		`{"highpassPeriod1": true}`,
		`{"highpassPeriod2": false}`,
		`{"highpassPeriod1": "30"}`,
		`{"unknownField": 1}`,
	}
	for _, payload := range invalidJSONCases {
		if _, err := factory.New(core.DecyclerOscillator, payload); err == nil {
			t.Fatalf("expected error for payload %s", payload)
		}
	}
}

func TestFactoryHurstCoefficientStrict(t *testing.T) {
	t.Parallel()

	defaultIndicator, err := factory.New(core.HurstCoefficient, `{}`)
	if err != nil {
		t.Fatalf("default factory construction failed: %v", err)
	}
	if got := defaultIndicator.Metadata().Mnemonic; got != "hurst(30, 20)" {
		t.Fatalf("default mnemonic = %q, want %q", got, "hurst(30, 20)")
	}
	if got := len(defaultIndicator.Metadata().Outputs); got != 1 {
		t.Fatalf("len(outputs) = %d, want 1", got)
	}

	customIndicator, err := factory.New(
		core.HurstCoefficient,
		`{"length": 20, "smoothingPeriod": 20.5, "barComponent": "median"}`,
	)
	if err != nil {
		t.Fatalf("custom factory construction failed: %v", err)
	}
	if got := customIndicator.Metadata().Mnemonic; got != "hurst(20, 20.5, hl/2)" {
		t.Fatalf("custom mnemonic = %q, want %q", got, "hurst(20, 20.5, hl/2)")
	}

	invalidJSONCases := []string{
		`{"length": null}`,
		`{"smoothingPeriod": null}`,
		`{"length": 1}`,
		`{"length": 3}`,
		`{"length": 30.0}`,
		`{"length": true}`,
		`{"smoothingPeriod": 1}`,
		`{"smoothingPeriod": true}`,
		`{"smoothingPeriod": "20"}`,
		`{"unknownField": 1}`,
	}
	for _, payload := range invalidJSONCases {
		if _, err := factory.New(core.HurstCoefficient, payload); err == nil {
			t.Fatalf("expected error for payload %s", payload)
		}
	}
}

func TestFactoryEmpiricalModeDecompositionStrict(t *testing.T) {
	t.Parallel()

	defaultIndicator, err := factory.New(core.EmpiricalModeDecomposition, `{}`)
	if err != nil {
		t.Fatalf("default factory construction failed: %v", err)
	}
	if got := defaultIndicator.Metadata().Mnemonic; got != "emd(20, 0.5, 0.1)" {
		t.Fatalf("default mnemonic = %q, want %q", got, "emd(20, 0.5, 0.1)")
	}
	if got := len(defaultIndicator.Metadata().Outputs); got != 5 {
		t.Fatalf("len(outputs) = %d, want 5", got)
	}

	customIndicator, err := factory.New(
		core.EmpiricalModeDecomposition,
		`{"period": 10, "delta": 0.5, "fraction": 0.25, "barComponent": "median"}`,
	)
	if err != nil {
		t.Fatalf("custom factory construction failed: %v", err)
	}
	if got := customIndicator.Metadata().Mnemonic; got != "emd(10, 0.5, 0.25, hl/2)" {
		t.Fatalf("custom mnemonic = %q, want %q", got, "emd(10, 0.5, 0.25, hl/2)")
	}

	invalidJSONCases := []string{
		`{"period": null}`,
		`{"delta": null}`,
		`{"fraction": null}`,
		`{"period": 2}`,
		`{"period": 20.5}`,
		`{"period": true}`,
		`{"delta": 0}`,
		`{"delta": 2.5}`,
		`{"delta": true}`,
		`{"fraction": -0.1}`,
		`{"fraction": 1.1}`,
		`{"unknownField": 1}`,
	}
	for _, payload := range invalidJSONCases {
		if _, err := factory.New(core.EmpiricalModeDecomposition, payload); err == nil {
			t.Fatalf("expected error for payload %s", payload)
		}
	}
}

func TestFactoryDeviationScaledMovingAverageStrict(t *testing.T) {
	t.Parallel()

	defaultIndicator, err := factory.New(core.DeviationScaledMovingAverage, `{}`)
	if err != nil {
		t.Fatalf("default factory construction failed: %v", err)
	}
	if got := defaultIndicator.Metadata().Mnemonic; got != "dsma(40)" {
		t.Fatalf("default mnemonic = %q, want %q", got, "dsma(40)")
	}
	if got := len(defaultIndicator.Metadata().Outputs); got != 1 {
		t.Fatalf("len(outputs) = %d, want 1", got)
	}

	customIndicator, err := factory.New(
		core.DeviationScaledMovingAverage,
		`{"period": 14, "barComponent": "median"}`,
	)
	if err != nil {
		t.Fatalf("custom factory construction failed: %v", err)
	}
	if got := customIndicator.Metadata().Mnemonic; got != "dsma(14, hl/2)" {
		t.Fatalf("custom mnemonic = %q, want %q", got, "dsma(14, hl/2)")
	}

	invalidJSONCases := []string{
		`{"period": null}`,
		`{"period": 0}`,
		`{"period": -1}`,
		`{"period": 20.5}`,
		`{"period": true}`,
		`{"unknownField": 1}`,
	}
	for _, payload := range invalidJSONCases {
		if _, err := factory.New(core.DeviationScaledMovingAverage, payload); err == nil {
			t.Fatalf("expected error for payload %s", payload)
		}
	}
}

func TestFactoryDeviationScaledOscillatorStrict(t *testing.T) {
	t.Parallel()

	defaultIndicator, err := factory.New(core.DeviationScaledOscillator, `{}`)
	if err != nil {
		t.Fatalf("default factory construction failed: %v", err)
	}
	if got := defaultIndicator.Metadata().Mnemonic; got != "dsosc(40)" {
		t.Fatalf("default mnemonic = %q, want %q", got, "dsosc(40)")
	}
	if got := len(defaultIndicator.Metadata().Outputs); got != 1 {
		t.Fatalf("len(outputs) = %d, want 1", got)
	}

	customIndicator, err := factory.New(
		core.DeviationScaledOscillator,
		`{"period": 14, "barComponent": "median"}`,
	)
	if err != nil {
		t.Fatalf("custom factory construction failed: %v", err)
	}
	if got := customIndicator.Metadata().Mnemonic; got != "dsosc(14, hl/2)" {
		t.Fatalf("custom mnemonic = %q, want %q", got, "dsosc(14, hl/2)")
	}

	invalidJSONCases := []string{
		`{"period": null}`,
		`{"period": 0}`,
		`{"period": -1}`,
		`{"period": 20.5}`,
		`{"period": true}`,
		`{"unknownField": 1}`,
	}
	for _, payload := range invalidJSONCases {
		if _, err := factory.New(core.DeviationScaledOscillator, payload); err == nil {
			t.Fatalf("expected error for payload %s", payload)
		}
	}
}

func TestFactoryUltimateSmootherStrict(t *testing.T) {
	t.Parallel()

	defaultIndicator, err := factory.New(core.UltimateSmoother, `{}`)
	if err != nil {
		t.Fatalf("default factory construction failed: %v", err)
	}
	if got := defaultIndicator.Metadata().Mnemonic; got != "ulsm(20)" {
		t.Fatalf("default mnemonic = %q, want %q", got, "ulsm(20)")
	}
	if got := len(defaultIndicator.Metadata().Outputs); got != 1 {
		t.Fatalf("len(outputs) = %d, want 1", got)
	}

	customIndicator, err := factory.New(
		core.UltimateSmoother,
		`{"period": 10.5, "barComponent": "median"}`,
	)
	if err != nil {
		t.Fatalf("custom factory construction failed: %v", err)
	}
	if got := customIndicator.Metadata().Mnemonic; got != "ulsm(10.5, hl/2)" {
		t.Fatalf("custom mnemonic = %q, want %q", got, "ulsm(10.5, hl/2)")
	}

	invalidJSONCases := []string{
		`{"period": null}`,
		`{"period": 0.5}`,
		`{"period": 0}`,
		`{"period": -1}`,
		`{"period": true}`,
		`{"period": false}`,
		`{"period": "20"}`,
		`{"unknownField": 1}`,
	}
	for _, payload := range invalidJSONCases {
		if _, err := factory.New(core.UltimateSmoother, payload); err == nil {
			t.Fatalf("expected error for payload %s", payload)
		}
	}
}

func TestFactoryUltimateOscillatorEhlersStrict(t *testing.T) {
	t.Parallel()

	defaultIndicator, err := factory.New(core.UltimateOscillatorEhlers, `{}`)
	if err != nil {
		t.Fatalf("default factory construction failed: %v", err)
	}
	if got := defaultIndicator.Metadata().Mnemonic; got != "ulosc(20, 2)" {
		t.Fatalf("default mnemonic = %q, want %q", got, "ulosc(20, 2)")
	}
	if got := len(defaultIndicator.Metadata().Outputs); got != 1 {
		t.Fatalf("len(outputs) = %d, want 1", got)
	}

	customIndicator, err := factory.New(
		core.UltimateOscillatorEhlers,
		`{"bandEdge": 20.5, "bandwidth": 1.5, "barComponent": "median"}`,
	)
	if err != nil {
		t.Fatalf("custom factory construction failed: %v", err)
	}
	if got := customIndicator.Metadata().Mnemonic; got != "ulosc(20.5, 1.5, hl/2)" {
		t.Fatalf("custom mnemonic = %q, want %q", got, "ulosc(20.5, 1.5, hl/2)")
	}

	invalidJSONCases := []string{
		`{"bandEdge": null}`,
		`{"bandwidth": null}`,
		`{"bandEdge": 0.5}`,
		`{"bandwidth": 1.2}`,
		`{"bandEdge": 0}`,
		`{"bandEdge": -1}`,
		`{"bandEdge": true}`,
		`{"bandEdge": "20"}`,
		`{"unknownField": 1}`,
	}
	for _, payload := range invalidJSONCases {
		if _, err := factory.New(core.UltimateOscillatorEhlers, payload); err == nil {
			t.Fatalf("expected error for payload %s", payload)
		}
	}
}

func TestFactoryUltimateBandsStrict(t *testing.T) {
	t.Parallel()

	defaultIndicator, err := factory.New(core.UltimateBands, `{}`)
	if err != nil {
		t.Fatalf("default factory construction failed: %v", err)
	}
	if got := defaultIndicator.Metadata().Mnemonic; got != "ulb(20, 1)" {
		t.Fatalf("default mnemonic = %q, want %q", got, "ulb(20, 1)")
	}
	if got := len(defaultIndicator.Metadata().Outputs); got != 5 {
		t.Fatalf("len(outputs) = %d, want 5", got)
	}

	customIndicator, err := factory.New(
		core.UltimateBands,
		`{"length": 10, "numStandardDeviations": 0, "barComponent": "median"}`,
	)
	if err != nil {
		t.Fatalf("custom factory construction failed: %v", err)
	}
	if got := customIndicator.Metadata().Mnemonic; got != "ulb(10, 0, hl/2)" {
		t.Fatalf("custom mnemonic = %q, want %q", got, "ulb(10, 0, hl/2)")
	}

	invalidJSONCases := []string{
		`{"length": null}`,
		`{"numStandardDeviations": null}`,
		`{"length": 0}`,
		`{"length": -1}`,
		`{"length": 1.5}`,
		`{"numStandardDeviations": -0.5}`,
		`{"length": true}`,
		`{"length": "20"}`,
		`{"unknownField": 1}`,
	}
	for _, payload := range invalidJSONCases {
		if _, err := factory.New(core.UltimateBands, payload); err == nil {
			t.Fatalf("expected error for payload %s", payload)
		}
	}
}

func TestFactoryUltimateChannelStrict(t *testing.T) {
	t.Parallel()

	defaultIndicator, err := factory.New(core.UltimateChannel, `{}`)
	if err != nil {
		t.Fatalf("default factory construction failed: %v", err)
	}
	if got := defaultIndicator.Metadata().Mnemonic; got != "ulch(20, 20, 1)" {
		t.Fatalf("default mnemonic = %q, want %q", got, "ulch(20, 20, 1)")
	}
	if got := len(defaultIndicator.Metadata().Outputs); got != 5 {
		t.Fatalf("len(outputs) = %d, want 5", got)
	}

	customIndicator, err := factory.New(
		core.UltimateChannel,
		`{"length": 10.5, "strLength": 15.5, "numStrs": 0, "barComponent": "median"}`,
	)
	if err != nil {
		t.Fatalf("custom factory construction failed: %v", err)
	}
	if got := customIndicator.Metadata().Mnemonic; got != "ulch(10.5, 15.5, 0, hl/2)" {
		t.Fatalf("custom mnemonic = %q, want %q", got, "ulch(10.5, 15.5, 0, hl/2)")
	}

	invalidJSONCases := []string{
		`{"length": null}`,
		`{"strLength": null}`,
		`{"numStrs": null}`,
		`{"length": 0.5}`,
		`{"strLength": 0}`,
		`{"numStrs": -0.5}`,
		`{"length": true}`,
		`{"length": "20"}`,
		`{"unknownField": 1}`,
	}
	for _, payload := range invalidJSONCases {
		if _, err := factory.New(core.UltimateChannel, payload); err == nil {
			t.Fatalf("expected error for payload %s", payload)
		}
	}
}

func TestFactoryUltimateStrengthIndexStrict(t *testing.T) {
	t.Parallel()

	defaultIndicator, err := factory.New(core.UltimateStrengthIndex, `{}`)
	if err != nil {
		t.Fatalf("default factory construction failed: %v", err)
	}
	if got := defaultIndicator.Metadata().Mnemonic; got != "ulsi(14)" {
		t.Fatalf("default mnemonic = %q, want %q", got, "ulsi(14)")
	}
	if got := len(defaultIndicator.Metadata().Outputs); got != 1 {
		t.Fatalf("len(outputs) = %d, want 1", got)
	}

	customIndicator, err := factory.New(
		core.UltimateStrengthIndex,
		`{"length": 28.5, "barComponent": "median"}`,
	)
	if err != nil {
		t.Fatalf("custom factory construction failed: %v", err)
	}
	if got := customIndicator.Metadata().Mnemonic; got != "ulsi(28.5, hl/2)" {
		t.Fatalf("custom mnemonic = %q, want %q", got, "ulsi(28.5, hl/2)")
	}

	invalidJSONCases := []string{
		`{"length": null}`,
		`{"length": 0.5}`,
		`{"length": 0}`,
		`{"length": -1}`,
		`{"length": true}`,
		`{"length": false}`,
		`{"length": "14"}`,
		`{"unknownField": 1}`,
	}
	for _, payload := range invalidJSONCases {
		if _, err := factory.New(core.UltimateStrengthIndex, payload); err == nil {
			t.Fatalf("expected error for payload %s", payload)
		}
	}
}

func TestFactoryUniversalOscillatorStrict(t *testing.T) {
	t.Parallel()

	defaultIndicator, err := factory.New(core.UniversalOscillator, `{}`)
	if err != nil {
		t.Fatalf("default factory construction failed: %v", err)
	}
	if got := defaultIndicator.Metadata().Mnemonic; got != "unosc(20)" {
		t.Fatalf("default mnemonic = %q, want %q", got, "unosc(20)")
	}
	if got := len(defaultIndicator.Metadata().Outputs); got != 1 {
		t.Fatalf("len(outputs) = %d, want 1", got)
	}

	customIndicator, err := factory.New(
		core.UniversalOscillator,
		`{"bandEdge": 20.5, "barComponent": "median"}`,
	)
	if err != nil {
		t.Fatalf("custom factory construction failed: %v", err)
	}
	if got := customIndicator.Metadata().Mnemonic; got != "unosc(20.5, hl/2)" {
		t.Fatalf("custom mnemonic = %q, want %q", got, "unosc(20.5, hl/2)")
	}

	invalidJSONCases := []string{
		`{"bandEdge": null}`,
		`{"bandEdge": 1.5}`,
		`{"bandEdge": 0}`,
		`{"bandEdge": -1}`,
		`{"bandEdge": true}`,
		`{"bandEdge": false}`,
		`{"bandEdge": "20"}`,
		`{"unknownField": 1}`,
	}
	for _, payload := range invalidJSONCases {
		if _, err := factory.New(core.UniversalOscillator, payload); err == nil {
			t.Fatalf("expected error for payload %s", payload)
		}
	}
}

func TestFactorySyntheticOscillatorStrict(t *testing.T) {
	t.Parallel()

	defaultIndicator, err := factory.New(core.SyntheticOscillator, `{}`)
	if err != nil {
		t.Fatalf("default factory construction failed: %v", err)
	}
	if got := defaultIndicator.Metadata().Mnemonic; got != "syosc(15, 25, 4)" {
		t.Fatalf("default mnemonic = %q, want %q", got, "syosc(15, 25, 4)")
	}
	if got := len(defaultIndicator.Metadata().Outputs); got != 1 {
		t.Fatalf("len(outputs) = %d, want 1", got)
	}

	customIndicator, err := factory.New(
		core.SyntheticOscillator,
		`{"lowerBound": 15.5, "upperBound": 25.5, "length": 8, "barComponent": "median"}`,
	)
	if err != nil {
		t.Fatalf("custom factory construction failed: %v", err)
	}
	if got := customIndicator.Metadata().Mnemonic; got != "syosc(15.5, 25.5, 8, hl/2)" {
		t.Fatalf("custom mnemonic = %q, want %q", got, "syosc(15.5, 25.5, 8, hl/2)")
	}

	invalidJSONCases := []string{
		`{"lowerBound": null}`,
		`{"lowerBound": 0.5}`,
		`{"lowerBound": 25, "upperBound": 15}`,
		`{"length": 0}`,
		`{"length": 4.5}`,
		`{"length": true}`,
		`{"length": "4"}`,
		`{"unknownField": 1}`,
	}
	for _, payload := range invalidJSONCases {
		if _, err := factory.New(core.SyntheticOscillator, payload); err == nil {
			t.Fatalf("expected error for payload %s", payload)
		}
	}
}

func TestFactoryElegantOscillatorStrict(t *testing.T) {
	t.Parallel()

	defaultIndicator, err := factory.New(core.ElegantOscillator, `{}`)
	if err != nil {
		t.Fatalf("default factory construction failed: %v", err)
	}
	if got := defaultIndicator.Metadata().Mnemonic; got != "elosc(20)" {
		t.Fatalf("default mnemonic = %q, want %q", got, "elosc(20)")
	}
	if got := len(defaultIndicator.Metadata().Outputs); got != 1 {
		t.Fatalf("len(outputs) = %d, want 1", got)
	}

	customIndicator, err := factory.New(
		core.ElegantOscillator,
		`{"bandEdge": 20.5, "barComponent": "median"}`,
	)
	if err != nil {
		t.Fatalf("custom factory construction failed: %v", err)
	}
	if got := customIndicator.Metadata().Mnemonic; got != "elosc(20.5, hl/2)" {
		t.Fatalf("custom mnemonic = %q, want %q", got, "elosc(20.5, hl/2)")
	}

	invalidJSONCases := []string{
		`{"bandEdge": null}`,
		`{"bandEdge": 0.5}`,
		`{"bandEdge": 0}`,
		`{"bandEdge": -1}`,
		`{"bandEdge": true}`,
		`{"bandEdge": false}`,
		`{"bandEdge": "20"}`,
		`{"unknownField": 1}`,
	}
	for _, payload := range invalidJSONCases {
		if _, err := factory.New(core.ElegantOscillator, payload); err == nil {
			t.Fatalf("expected error for payload %s", payload)
		}
	}
}

func TestFactoryCyberneticOscillatorStrict(t *testing.T) {
	t.Parallel()

	defaultIndicator, err := factory.New(core.CyberneticOscillator, `{}`)
	if err != nil {
		t.Fatalf("default factory construction failed: %v", err)
	}
	if got := defaultIndicator.Metadata().Mnemonic; got != "cyosc(30, 20)" {
		t.Fatalf("default mnemonic = %q, want %q", got, "cyosc(30, 20)")
	}
	if got := len(defaultIndicator.Metadata().Outputs); got != 1 {
		t.Fatalf("len(outputs) = %d, want 1", got)
	}

	customIndicator, err := factory.New(
		core.CyberneticOscillator,
		`{"highpassLength": 30.5, "lowpassLength": 20.5, "barComponent": "median"}`,
	)
	if err != nil {
		t.Fatalf("custom factory construction failed: %v", err)
	}
	if got := customIndicator.Metadata().Mnemonic; got != "cyosc(30.5, 20.5, hl/2)" {
		t.Fatalf("custom mnemonic = %q, want %q", got, "cyosc(30.5, 20.5, hl/2)")
	}

	invalidJSONCases := []string{
		`{"highpassLength": null}`,
		`{"lowpassLength": null}`,
		`{"highpassLength": 0.5}`,
		`{"lowpassLength": 0.5}`,
		`{"highpassLength": 0}`,
		`{"lowpassLength": 0}`,
		`{"highpassLength": -1}`,
		`{"lowpassLength": -1}`,
		`{"highpassLength": true}`,
		`{"lowpassLength": false}`,
		`{"highpassLength": "30"}`,
		`{"unknownField": 1}`,
	}
	for _, payload := range invalidJSONCases {
		if _, err := factory.New(core.CyberneticOscillator, payload); err == nil {
			t.Fatalf("expected error for payload %s", payload)
		}
	}
}

func TestFactoryReflexStrict(t *testing.T) {
	t.Parallel()

	defaultIndicator, err := factory.New(core.Reflex, `{}`)
	if err != nil {
		t.Fatalf("default factory construction failed: %v", err)
	}
	if got := defaultIndicator.Metadata().Mnemonic; got != "refl(20)" {
		t.Fatalf("default mnemonic = %q, want %q", got, "refl(20)")
	}
	if got := len(defaultIndicator.Metadata().Outputs); got != 1 {
		t.Fatalf("len(outputs) = %d, want 1", got)
	}

	customIndicator, err := factory.New(
		core.Reflex,
		`{"length": 14, "barComponent": "median"}`,
	)
	if err != nil {
		t.Fatalf("custom factory construction failed: %v", err)
	}
	if got := customIndicator.Metadata().Mnemonic; got != "refl(14, hl/2)" {
		t.Fatalf("custom mnemonic = %q, want %q", got, "refl(14, hl/2)")
	}

	invalidJSONCases := []string{
		`{"length": null}`,
		`{"length": 20.5}`,
		`{"length": 0}`,
		`{"length": -1}`,
		`{"length": true}`,
		`{"length": "20"}`,
		`{"unknownField": 1}`,
	}
	for _, payload := range invalidJSONCases {
		if _, err := factory.New(core.Reflex, payload); err == nil {
			t.Fatalf("expected error for payload %s", payload)
		}
	}
}

func TestFactoryTrendflexStrict(t *testing.T) {
	t.Parallel()

	defaultIndicator, err := factory.New(core.Trendflex, `{}`)
	if err != nil {
		t.Fatalf("default factory construction failed: %v", err)
	}
	if got := defaultIndicator.Metadata().Mnemonic; got != "trfl(20)" {
		t.Fatalf("default mnemonic = %q, want %q", got, "trfl(20)")
	}
	if got := len(defaultIndicator.Metadata().Outputs); got != 1 {
		t.Fatalf("len(outputs) = %d, want 1", got)
	}

	customIndicator, err := factory.New(
		core.Trendflex,
		`{"length": 14, "barComponent": "median"}`,
	)
	if err != nil {
		t.Fatalf("custom factory construction failed: %v", err)
	}
	if got := customIndicator.Metadata().Mnemonic; got != "trfl(14, hl/2)" {
		t.Fatalf("custom mnemonic = %q, want %q", got, "trfl(14, hl/2)")
	}

	invalidJSONCases := []string{
		`{"length": null}`,
		`{"length": 20.5}`,
		`{"length": 0}`,
		`{"length": -1}`,
		`{"length": true}`,
		`{"length": "20"}`,
		`{"unknownField": 1}`,
	}
	for _, payload := range invalidJSONCases {
		if _, err := factory.New(core.Trendflex, payload); err == nil {
			t.Fatalf("expected error for payload %s", payload)
		}
	}
}

func TestFactoryProjectedMovingAverageStrict(t *testing.T) {
	t.Parallel()

	defaultIndicator, err := factory.New(core.ProjectedMovingAverage, `{}`)
	if err != nil {
		t.Fatalf("default factory construction failed: %v", err)
	}
	if got := defaultIndicator.Metadata().Mnemonic; got != "pma(20)" {
		t.Fatalf("default mnemonic = %q, want %q", got, "pma(20)")
	}
	if got := len(defaultIndicator.Metadata().Outputs); got != 5 {
		t.Fatalf("len(outputs) = %d, want 5", got)
	}

	customIndicator, err := factory.New(
		core.ProjectedMovingAverage,
		`{"length": 14, "barComponent": "median"}`,
	)
	if err != nil {
		t.Fatalf("custom factory construction failed: %v", err)
	}
	if got := customIndicator.Metadata().Mnemonic; got != "pma(14, hl/2)" {
		t.Fatalf("custom mnemonic = %q, want %q", got, "pma(14, hl/2)")
	}

	invalidJSONCases := []string{
		`{"length": null}`,
		`{"length": 20.5}`,
		`{"length": 1}`,
		`{"length": 0}`,
		`{"length": -1}`,
		`{"length": true}`,
		`{"length": "20"}`,
		`{"unknownField": 1}`,
	}
	for _, payload := range invalidJSONCases {
		if _, err := factory.New(core.ProjectedMovingAverage, payload); err == nil {
			t.Fatalf("expected error for payload %s", payload)
		}
	}
}

func TestFactoryLaguerreFilterStrict(t *testing.T) {
	t.Parallel()

	defaultIndicator, err := factory.New(core.LaguerreFilter, `{}`)
	if err != nil {
		t.Fatalf("default factory construction failed: %v", err)
	}
	if got := defaultIndicator.Metadata().Mnemonic; got != "lgfil(40, 0.8)" {
		t.Fatalf("default mnemonic = %q, want %q", got, "lgfil(40, 0.8)")
	}
	if got := len(defaultIndicator.Metadata().Outputs); got != 2 {
		t.Fatalf("len(outputs) = %d, want 2", got)
	}

	customIndicator, err := factory.New(
		core.LaguerreFilter,
		`{"length": 20.5, "gamma": 0, "barComponent": "median"}`,
	)
	if err != nil {
		t.Fatalf("custom factory construction failed: %v", err)
	}
	if got := customIndicator.Metadata().Mnemonic; got != "lgfil(20.5, 0, hl/2)" {
		t.Fatalf("custom mnemonic = %q, want %q", got, "lgfil(20.5, 0, hl/2)")
	}

	invalidJSONCases := []string{
		`{"length": null}`,
		`{"gamma": null}`,
		`{"length": 0.5}`,
		`{"length": 0}`,
		`{"gamma": -0.1}`,
		`{"gamma": 1.0}`,
		`{"length": true}`,
		`{"gamma": false}`,
		`{"length": "40"}`,
		`{"unknownField": 1}`,
	}
	for _, payload := range invalidJSONCases {
		if _, err := factory.New(core.LaguerreFilter, payload); err == nil {
			t.Fatalf("expected error for payload %s", payload)
		}
	}
}

func TestFactoryLaguerreOscillatorStrict(t *testing.T) {
	t.Parallel()

	defaultIndicator, err := factory.New(core.LaguerreOscillator, `{}`)
	if err != nil {
		t.Fatalf("default factory construction failed: %v", err)
	}
	if got := defaultIndicator.Metadata().Mnemonic; got != "lgosc(30, 0.5)" {
		t.Fatalf("default mnemonic = %q, want %q", got, "lgosc(30, 0.5)")
	}
	if got := defaultIndicator.Metadata().Description; got != "Laguerre Oscillator lgosc(30, 0.5)" {
		t.Fatalf("default description = %q, want %q", got, "Laguerre Oscillator lgosc(30, 0.5)")
	}

	customIndicator, err := factory.New(core.LaguerreOscillator, `{"length": 20.5, "gamma": 0, "barComponent": "median"}`)
	if err != nil {
		t.Fatalf("custom factory construction failed: %v", err)
	}
	if got := customIndicator.Metadata().Mnemonic; got != "lgosc(20.5, 0, hl/2)" {
		t.Fatalf("custom mnemonic = %q, want %q", got, "lgosc(20.5, 0, hl/2)")
	}

	for _, badJSON := range []string{
		`{"unknown": 1}`,
		`{"length": null}`,
		`{"gamma": null}`,
		`{"length": true}`,
		`{"gamma": false}`,
		`{"length": 0.5}`,
		`{"gamma": 1.0}`,
		`{"gamma": -0.1}`,
		`{"length": "30"}`,
	} {
		if _, err := factory.New(core.LaguerreOscillator, badJSON); err == nil {
			t.Errorf("expected error for %s", badJSON)
		}
	}
}

func TestFactoryMovingAverageDifferenceStrict(t *testing.T) {
	t.Parallel()

	defaultIndicator, err := factory.New(core.MovingAverageDifference, `{}`)
	if err != nil {
		t.Fatalf("default factory construction failed: %v", err)
	}
	if got := defaultIndicator.Metadata().Mnemonic; got != "mad(8, 23)" {
		t.Fatalf("default mnemonic = %q, want %q", got, "mad(8, 23)")
	}
	if got := defaultIndicator.Metadata().Description; got != "Moving Average Difference mad(8, 23)" {
		t.Fatalf("default description = %q, want %q", got, "Moving Average Difference mad(8, 23)")
	}

	customIndicator, err := factory.New(
		core.MovingAverageDifference,
		`{"shortLength": 5, "longLength": 20, "barComponent": "median"}`,
	)
	if err != nil {
		t.Fatalf("custom factory construction failed: %v", err)
	}
	if got := customIndicator.Metadata().Mnemonic; got != "mad(5, 20, hl/2)" {
		t.Fatalf("custom mnemonic = %q, want %q", got, "mad(5, 20, hl/2)")
	}

	for _, badJSON := range []string{
		`{"unknown": 1}`,
		`{"shortLength": null}`,
		`{"longLength": null}`,
		`{"shortLength": 0}`,
		`{"shortLength": -1}`,
		`{"longLength": 0}`,
		`{"longLength": -1}`,
		`{"shortLength": 8.5}`,
		`{"longLength": 23.5}`,
		`{"shortLength": true}`,
		`{"shortLength": "8"}`,
	} {
		if _, err := factory.New(core.MovingAverageDifference, badJSON); err == nil {
			t.Errorf("expected error for %s", badJSON)
		}
	}
}

func TestFactoryMovingAverageDifferenceHannStrict(t *testing.T) {
	t.Parallel()

	defaultIndicator, err := factory.New(core.MovingAverageDifferenceHann, `{}`)
	if err != nil {
		t.Fatalf("default factory construction failed: %v", err)
	}
	if got := defaultIndicator.Metadata().Mnemonic; got != "madh(8, 27)" {
		t.Fatalf("default mnemonic = %q, want %q", got, "madh(8, 27)")
	}
	if got := defaultIndicator.Metadata().Description; got != "Moving Average Difference Hann madh(8, 27)" {
		t.Fatalf("default description = %q, want %q", got, "Moving Average Difference Hann madh(8, 27)")
	}

	customIndicator, err := factory.New(
		core.MovingAverageDifferenceHann,
		`{"shortLength": 8, "dominantCycle": 27.5, "barComponent": "median"}`,
	)
	if err != nil {
		t.Fatalf("custom factory construction failed: %v", err)
	}
	if got := customIndicator.Metadata().Mnemonic; got != "madh(8, 27.5, hl/2)" {
		t.Fatalf("custom mnemonic = %q, want %q", got, "madh(8, 27.5, hl/2)")
	}

	for _, badJSON := range []string{
		`{"unknown": 1}`,
		`{"shortLength": null}`,
		`{"dominantCycle": null}`,
		`{"shortLength": 0}`,
		`{"shortLength": -1}`,
		`{"dominantCycle": 0}`,
		`{"dominantCycle": 0.5}`,
		`{"shortLength": 8.5}`,
		`{"shortLength": true}`,
		`{"dominantCycle": true}`,
		`{"shortLength": "8"}`,
	} {
		if _, err := factory.New(core.MovingAverageDifferenceHann, badJSON); err == nil {
			t.Errorf("expected error for %s", badJSON)
		}
	}
}

func TestFactoryAutoCorrelationReversalsStrict(t *testing.T) {
	t.Parallel()

	defaultIndicator, err := factory.New(core.AutoCorrelationReversals, `{}`)
	if err != nil {
		t.Fatalf("default factory construction failed: %v", err)
	}
	if got := defaultIndicator.Metadata().Mnemonic; got != "acr(3, 48, 3, 48, 10, 24)" {
		t.Fatalf("default mnemonic = %q, want %q", got, "acr(3, 48, 3, 48, 10, 24)")
	}
	if got := defaultIndicator.Metadata().Description; got != "Autocorrelation reversals acr(3, 48, 3, 48, 10, 24)" {
		t.Fatalf("default description = %q, want %q", got, "Autocorrelation reversals acr(3, 48, 3, 48, 10, 24)")
	}

	customIndicator, err := factory.New(
		core.AutoCorrelationReversals,
		`{"minLag": 3, "maxLag": 24, "averagingLength": 0, "highpassPeriod": 80, "smoothingPeriod": 10.5, "signChangeThreshold": 12, "source": "configured-highpass", "barComponent": "median"}`,
	)
	if err != nil {
		t.Fatalf("custom factory construction failed: %v", err)
	}
	if got := customIndicator.Metadata().Mnemonic; got != "acr(3, 24, 0, 80, 10.5, 12, configured-highpass, hl/2)" {
		t.Fatalf("custom mnemonic = %q, want %q", got, "acr(3, 24, 0, 80, 10.5, 12, configured-highpass, hl/2)")
	}

	for _, badJSON := range []string{
		`{"unknown": 1}`,
		`{"minLag": null}`,
		`{"source": null}`,
		`{"minLag": 2}`,
		`{"maxLag": 2}`,
		`{"averagingLength": -1}`,
		`{"highpassPeriod": 4.9}`,
		`{"smoothingPeriod": 1.9}`,
		`{"signChangeThreshold": -1}`,
		`{"minLag": 3.5}`,
		`{"minLag": true}`,
		`{"source": "invalid"}`,
		`{"source": 1}`,
	} {
		if _, err := factory.New(core.AutoCorrelationReversals, badJSON); err == nil {
			t.Errorf("expected error for %s", badJSON)
		}
	}
}

func TestFactoryCorrelationAngleStrict(t *testing.T) {
	t.Parallel()

	defaultIndicator, err := factory.New(core.CorrelationAngle, `{}`)
	if err != nil {
		t.Fatalf("default factory construction failed: %v", err)
	}
	if got := defaultIndicator.Metadata().Mnemonic; got != "cora(20, 20)" {
		t.Fatalf("default mnemonic = %q, want %q", got, "cora(20, 20)")
	}
	if got := defaultIndicator.Metadata().Description; got != "Correlation angle cora(20, 20)" {
		t.Fatalf("default description = %q, want %q", got, "Correlation angle cora(20, 20)")
	}

	customIndicator, err := factory.New(
		core.CorrelationAngle,
		`{"period": 14, "inputPeriod": 0, "barComponent": "median"}`,
	)
	if err != nil {
		t.Fatalf("custom factory construction failed: %v", err)
	}
	if got := customIndicator.Metadata().Mnemonic; got != "cora(14, 0, hl/2)" {
		t.Fatalf("custom mnemonic = %q, want %q", got, "cora(14, 0, hl/2)")
	}

	for _, badJSON := range []string{
		`{"unknown": 1}`,
		`{"period": null}`,
		`{"inputPeriod": null}`,
		`{"period": 0}`,
		`{"period": -3}`,
		`{"period": 3.5}`,
		`{"period": true}`,
		`{"inputPeriod": -0.1}`,
		`{"inputPeriod": true}`,
	} {
		if _, err := factory.New(core.CorrelationAngle, badJSON); err == nil {
			t.Errorf("expected error for %s", badJSON)
		}
	}
}

func TestFactoryCorrelationTrendStrict(t *testing.T) {
	t.Parallel()

	defaultIndicator, err := factory.New(core.CorrelationTrend, `{}`)
	if err != nil {
		t.Fatalf("default factory construction failed: %v", err)
	}
	if got := defaultIndicator.Metadata().Mnemonic; got != "cort(20)" {
		t.Fatalf("default mnemonic = %q, want %q", got, "cort(20)")
	}
	if got := defaultIndicator.Metadata().Description; got != "Correlation trend cort(20)" {
		t.Fatalf("default description = %q, want %q", got, "Correlation trend cort(20)")
	}

	customIndicator, err := factory.New(
		core.CorrelationTrend,
		`{"length": 14, "barComponent": "median"}`,
	)
	if err != nil {
		t.Fatalf("custom factory construction failed: %v", err)
	}
	if got := customIndicator.Metadata().Mnemonic; got != "cort(14, hl/2)" {
		t.Fatalf("custom mnemonic = %q, want %q", got, "cort(14, hl/2)")
	}

	for _, badJSON := range []string{
		`{"unknown": 1}`,
		`{"length": null}`,
		`{"length": 0}`,
		`{"length": -3}`,
		`{"length": 20.5}`,
		`{"length": true}`,
		`{"length": "20"}`,
	} {
		if _, err := factory.New(core.CorrelationTrend, badJSON); err == nil {
			t.Errorf("expected error for %s", badJSON)
		}
	}
}

func TestFactoryVossPredictiveFilterStrict(t *testing.T) {
	t.Parallel()

	defaultIndicator, err := factory.New(core.VossPredictiveFilter, `{}`)
	if err != nil {
		t.Fatalf("default factory construction failed: %v", err)
	}
	if got := defaultIndicator.Metadata().Mnemonic; got != "voss(20, 3, 0.25)" {
		t.Fatalf("default mnemonic = %q, want %q", got, "voss(20, 3, 0.25)")
	}
	if got := defaultIndicator.Metadata().Description; got != "Voss predictive filter voss(20, 3, 0.25)" {
		t.Fatalf("default description = %q, want %q", got, "Voss predictive filter voss(20, 3, 0.25)")
	}

	customIndicator, err := factory.New(
		core.VossPredictiveFilter,
		`{"period": 14, "predict": 1, "bandwidth": 0.5, "barComponent": "median"}`,
	)
	if err != nil {
		t.Fatalf("custom factory construction failed: %v", err)
	}
	if got := customIndicator.Metadata().Mnemonic; got != "voss(14, 1, 0.5, hl/2)" {
		t.Fatalf("custom mnemonic = %q, want %q", got, "voss(14, 1, 0.5, hl/2)")
	}

	for _, badJSON := range []string{
		`{"unknown": 1}`,
		`{"period": null}`,
		`{"predict": null}`,
		`{"bandwidth": null}`,
		`{"period": 2}`,
		`{"period": -3}`,
		`{"period": 3.5}`,
		`{"period": true}`,
		`{"predict": -1}`,
		`{"predict": 1.5}`,
		`{"predict": true}`,
		`{"bandwidth": 0.0}`,
		`{"bandwidth": -0.25}`,
		`{"bandwidth": 5.0}`,
		`{"bandwidth": true}`,
	} {
		if _, err := factory.New(core.VossPredictiveFilter, badJSON); err == nil {
			t.Errorf("expected error for %s", badJSON)
		}
	}
}

func TestFactoryRecursiveMedianFilterStrict(t *testing.T) {
	t.Parallel()

	defaultIndicator, err := factory.New(core.RecursiveMedianFilter, `{}`)
	if err != nil {
		t.Fatalf("default factory construction failed: %v", err)
	}
	if got := defaultIndicator.Metadata().Mnemonic; got != "rmf(12)" {
		t.Fatalf("default mnemonic = %q, want %q", got, "rmf(12)")
	}
	if got := defaultIndicator.Metadata().Description; got != "Recursive median filter rmf(12)" {
		t.Fatalf("default description = %q, want %q", got, "Recursive median filter rmf(12)")
	}

	customIndicator, err := factory.New(
		core.RecursiveMedianFilter,
		`{"lowpassPeriod": 4.5, "barComponent": "median"}`,
	)
	if err != nil {
		t.Fatalf("custom factory construction failed: %v", err)
	}
	if got := customIndicator.Metadata().Mnemonic; got != "rmf(4.5, hl/2)" {
		t.Fatalf("custom mnemonic = %q, want %q", got, "rmf(4.5, hl/2)")
	}

	for _, badJSON := range []string{
		`{"unknown": 1}`,
		`{"lowpassPeriod": null}`,
		`{"lowpassPeriod": 4}`,
		`{"lowpassPeriod": -2}`,
		`{"lowpassPeriod": true}`,
		`{"lowpassPeriod": "12"}`,
		`{"lowpass_period": 16}`,
	} {
		if _, err := factory.New(core.RecursiveMedianFilter, badJSON); err == nil {
			t.Errorf("expected error for %s", badJSON)
		}
	}
}

func TestFactoryMedianAverageAdaptiveFilterStrict(t *testing.T) {
	t.Parallel()

	defaultIndicator, err := factory.New(core.MedianAverageAdaptiveFilter, `{}`)
	if err != nil {
		t.Fatalf("default factory construction failed: %v", err)
	}
	if got := defaultIndicator.Metadata().Mnemonic; got != "maaf(0.002)" {
		t.Fatalf("default mnemonic = %q, want %q", got, "maaf(0.002)")
	}
	if got := defaultIndicator.Metadata().Description; got != "Median-average adaptive filter maaf(0.002)" {
		t.Fatalf("default description = %q, want %q", got, "Median-average adaptive filter maaf(0.002)")
	}

	zeroIndicator, err := factory.New(core.MedianAverageAdaptiveFilter, `{"threshold": 0}`)
	if err != nil {
		t.Fatalf("zero-threshold factory construction failed: %v", err)
	}
	if got := zeroIndicator.Metadata().Mnemonic; got != "maaf(0)" {
		t.Fatalf("zero mnemonic = %q, want %q", got, "maaf(0)")
	}

	customIndicator, err := factory.New(
		core.MedianAverageAdaptiveFilter,
		`{"threshold": 0.005, "barComponent": "median"}`,
	)
	if err != nil {
		t.Fatalf("custom factory construction failed: %v", err)
	}
	if got := customIndicator.Metadata().Mnemonic; got != "maaf(0.005, hl/2)" {
		t.Fatalf("custom mnemonic = %q, want %q", got, "maaf(0.005, hl/2)")
	}

	for _, badJSON := range []string{
		`{"unknown": 1}`,
		`{"threshold": null}`,
		`{"threshold": -0.001}`,
		`{"threshold": true}`,
		`{"threshold": "0.002"}`,
		`{"bar_component": 5}`,
	} {
		if _, err := factory.New(core.MedianAverageAdaptiveFilter, badJSON); err == nil {
			t.Errorf("expected error for %s", badJSON)
		}
	}
}

func TestFactoryAutoTuneFilterStrict(t *testing.T) {
	t.Parallel()

	defaultIndicator, err := factory.New(core.AutoTuneFilter, `{}`)
	if err != nil {
		t.Fatalf("default factory construction failed: %v", err)
	}
	if got := defaultIndicator.Metadata().Mnemonic; got != "autf(20, 0.25)" {
		t.Fatalf("default mnemonic = %q, want %q", got, "autf(20, 0.25)")
	}
	if got := defaultIndicator.Metadata().Description; got != "AutoTune filter autf(20, 0.25)" {
		t.Fatalf("default description = %q, want %q", got, "AutoTune filter autf(20, 0.25)")
	}

	customIndicator, err := factory.New(
		core.AutoTuneFilter,
		`{"window": 19, "bandwidth": 0.2, "barComponent": "median"}`,
	)
	if err != nil {
		t.Fatalf("custom factory construction failed: %v", err)
	}
	if got := customIndicator.Metadata().Mnemonic; got != "autf(19, 0.2, hl/2)" {
		t.Fatalf("custom mnemonic = %q, want %q", got, "autf(19, 0.2, hl/2)")
	}

	for _, badJSON := range []string{
		`{"unknown": 1}`,
		`{"window": null}`,
		`{"bandwidth": null}`,
		`{"window": 1}`,
		`{"window": -5}`,
		`{"window": 20.5}`,
		`{"window": true}`,
		`{"bandwidth": 0.0}`,
		`{"bandwidth": -0.25}`,
		`{"bandwidth": 0.5}`,
		`{"bandwidth": true}`,
		`{"bar_component": 5}`,
	} {
		if _, err := factory.New(core.AutoTuneFilter, badJSON); err == nil {
			t.Errorf("expected error for %s", badJSON)
		}
	}
}

func TestFactoryOneEuroFilterStrict(t *testing.T) {
	t.Parallel()

	defaultIndicator, err := factory.New(core.OneEuroFilter, `{}`)
	if err != nil {
		t.Fatalf("default factory construction failed: %v", err)
	}
	if got := defaultIndicator.Metadata().Mnemonic; got != "oef(10, 0.2)" {
		t.Fatalf("default mnemonic = %q, want %q", got, "oef(10, 0.2)")
	}
	if got := defaultIndicator.Metadata().Description; got != "One Euro filter oef(10, 0.2)" {
		t.Fatalf("default description = %q, want %q", got, "One Euro filter oef(10, 0.2)")
	}

	zeroBetaIndicator, err := factory.New(core.OneEuroFilter, `{"beta": 0}`)
	if err != nil {
		t.Fatalf("zero-beta factory construction failed: %v", err)
	}
	if got := zeroBetaIndicator.Metadata().Mnemonic; got != "oef(10, 0)" {
		t.Fatalf("zero-beta mnemonic = %q, want %q", got, "oef(10, 0)")
	}

	customIndicator, err := factory.New(
		core.OneEuroFilter,
		`{"periodMin": 2.5, "beta": -0.2, "barComponent": "median"}`,
	)
	if err != nil {
		t.Fatalf("custom factory construction failed: %v", err)
	}
	if got := customIndicator.Metadata().Mnemonic; got != "oef(2.5, -0.2, hl/2)" {
		t.Fatalf("custom mnemonic = %q, want %q", got, "oef(2.5, -0.2, hl/2)")
	}

	for _, badJSON := range []string{
		`{"unknown": 1}`,
		`{"periodMin": null}`,
		`{"beta": null}`,
		`{"periodMin": 0}`,
		`{"periodMin": -5}`,
		`{"periodMin": true}`,
		`{"periodMin": "10"}`,
		`{"beta": true}`,
		`{"beta": "0.2"}`,
		`{"period_min": 10}`,
		`{"bar_component": 5}`,
	} {
		if _, err := factory.New(core.OneEuroFilter, badJSON); err == nil {
			t.Errorf("expected error for %s", badJSON)
		}
	}
}

func TestFactorySuperPassbandFilterStrict(t *testing.T) {
	t.Parallel()

	defaultIndicator, err := factory.New(core.SuperPassbandFilter, `{}`)
	if err != nil {
		t.Fatalf("default factory construction failed: %v", err)
	}
	if got := defaultIndicator.Metadata().Mnemonic; got != "spbf(40, 60, 50)" {
		t.Fatalf("default mnemonic = %q, want %q", got, "spbf(40, 60, 50)")
	}
	if got := defaultIndicator.Metadata().Description; got != "Super Passband Filter spbf(40, 60, 50)" {
		t.Fatalf("default description = %q, want %q", got, "Super Passband Filter spbf(40, 60, 50)")
	}

	customIndicator, err := factory.New(
		core.SuperPassbandFilter,
		`{"period1": 20.5, "period2": 40.5, "rmsWindow": 30, "barComponent": "median"}`,
	)
	if err != nil {
		t.Fatalf("custom factory construction failed: %v", err)
	}
	if got := customIndicator.Metadata().Mnemonic; got != "spbf(20.5, 40.5, 30, hl/2)" {
		t.Fatalf("custom mnemonic = %q, want %q", got, "spbf(20.5, 40.5, 30, hl/2)")
	}

	for _, badJSON := range []string{
		`{"unknown": 1}`,
		`{"period1": null}`,
		`{"period2": null}`,
		`{"rmsWindow": null}`,
		`{"period1": 2.5}`,
		`{"period2": 2.5}`,
		`{"rmsWindow": 0}`,
		`{"rmsWindow": 1.5}`,
		`{"rmsWindow": true}`,
		`{"rmsWindow": "50"}`,
		`{"rms_window": 50}`,
		`{"bar_component": 5}`,
	} {
		if _, err := factory.New(core.SuperPassbandFilter, badJSON); err == nil {
			t.Errorf("expected error for %s", badJSON)
		}
	}
}

func TestFactoryTruncatedBandpassFilterStrict(t *testing.T) {
	t.Parallel()

	defaultIndicator, err := factory.New(core.TruncatedBandpassFilter, `{}`)
	if err != nil {
		t.Fatalf("default factory construction failed: %v", err)
	}
	if got := defaultIndicator.Metadata().Mnemonic; got != "tbpf(20, 0.1, 10)" {
		t.Fatalf("default mnemonic = %q, want %q", got, "tbpf(20, 0.1, 10)")
	}
	if got := defaultIndicator.Metadata().Description; got != "Truncated bandpass filter tbpf(20, 0.1, 10)" {
		t.Fatalf("default description = %q, want %q", got, "Truncated bandpass filter tbpf(20, 0.1, 10)")
	}

	customIndicator, err := factory.New(
		core.TruncatedBandpassFilter,
		`{"period": 14, "bandwidth": 0.25, "length": 7, "barComponent": "median"}`,
	)
	if err != nil {
		t.Fatalf("custom factory construction failed: %v", err)
	}
	if got := customIndicator.Metadata().Mnemonic; got != "tbpf(14, 0.25, 7, hl/2)" {
		t.Fatalf("custom mnemonic = %q, want %q", got, "tbpf(14, 0.25, 7, hl/2)")
	}

	for _, badJSON := range []string{
		`{"unknown": 1}`,
		`{"period": null}`,
		`{"period": 2}`,
		`{"period": 20.5}`,
		`{"length": 0}`,
		`{"length": 98}`,
		`{"length": 1.5}`,
		`{"bandwidth": 0.0}`,
		`{"bandwidth": 5.0}`,
		`{"bar_component": 5}`,
	} {
		if _, err := factory.New(core.TruncatedBandpassFilter, badJSON); err == nil {
			t.Errorf("expected error for %s", badJSON)
		}
	}
}

func TestFactoryJackAndJillStrict(t *testing.T) {
	t.Parallel()

	defaultIndicator, err := factory.New(core.JackAndJill, `{}`)
	if err != nil {
		t.Fatalf("default factory construction failed: %v", err)
	}
	if got := defaultIndicator.Metadata().Mnemonic; got != "jnj(20, 81)" {
		t.Fatalf("default mnemonic = %q, want %q", got, "jnj(20, 81)")
	}
	if got := defaultIndicator.Metadata().Description; got != "Jack and Jill jnj(20, 81)" {
		t.Fatalf("default description = %q, want %q", got, "Jack and Jill jnj(20, 81)")
	}

	customIndicator, err := factory.New(
		core.JackAndJill,
		`{"period0": 12.5, "rmsLength": 20, "barComponent": "median"}`,
	)
	if err != nil {
		t.Fatalf("custom factory construction failed: %v", err)
	}
	if got := customIndicator.Metadata().Mnemonic; got != "jnj(12.5, 20, hl/2)" {
		t.Fatalf("custom mnemonic = %q, want %q", got, "jnj(12.5, 20, hl/2)")
	}

	for _, badJSON := range []string{
		`{"unknown": 1}`,
		`{"period0": null}`,
		`{"period0": 1.9}`,
		`{"rmsLength": 0}`,
		`{"rmsLength": 1.5}`,
		`{"rms_length": 81}`,
		`{"bar_component": 5}`,
	} {
		if _, err := factory.New(core.JackAndJill, badJSON); err == nil {
			t.Errorf("expected error for %s", badJSON)
		}
	}
}

func TestFactoryQuotientTransformStrict(t *testing.T) {
	t.Parallel()

	defaultIndicator, err := factory.New(core.QuotientTransform, `{}`)
	if err != nil {
		t.Fatalf("default factory construction failed: %v", err)
	}
	if got := defaultIndicator.Metadata().Mnemonic; got != "quotr(30, 0.85)" {
		t.Fatalf("default mnemonic = %q, want %q", got, "quotr(30, 0.85)")
	}
	if got := defaultIndicator.Metadata().Description; got != "Quotient Transform quotr(30, 0.85)" {
		t.Fatalf("default description = %q, want %q", got, "Quotient Transform quotr(30, 0.85)")
	}

	zeroKIndicator, err := factory.New(core.QuotientTransform, `{"k": 0}`)
	if err != nil {
		t.Fatalf("zero-k factory construction failed: %v", err)
	}
	if got := zeroKIndicator.Metadata().Mnemonic; got != "quotr(30, 0)" {
		t.Fatalf("zero-k mnemonic = %q, want %q", got, "quotr(30, 0)")
	}

	customIndicator, err := factory.New(
		core.QuotientTransform,
		`{"lowpassPeriod": 30.5, "k": -0.4, "barComponent": "median"}`,
	)
	if err != nil {
		t.Fatalf("custom factory construction failed: %v", err)
	}
	if got := customIndicator.Metadata().Mnemonic; got != "quotr(30.5, -0.4, hl/2)" {
		t.Fatalf("custom mnemonic = %q, want %q", got, "quotr(30.5, -0.4, hl/2)")
	}

	for _, badJSON := range []string{
		`{"unknown": 1}`,
		`{"lowpassPeriod": null}`,
		`{"k": null}`,
		`{"lowpassPeriod": 1.9}`,
		`{"lowpass_period": 30}`,
		`{"k": -1.0}`,
		`{"k": 1.0}`,
		`{"bar_component": 5}`,
	} {
		if _, err := factory.New(core.QuotientTransform, badJSON); err == nil {
			t.Errorf("expected error for %s", badJSON)
		}
	}
}
