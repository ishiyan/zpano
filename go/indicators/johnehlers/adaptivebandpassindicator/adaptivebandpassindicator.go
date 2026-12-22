// Package adaptivebandpassindicator implements Ehlers' ADABPI
// from Cycle Analytics for Traders, Listing 11-4.
package adaptivebandpassindicator

import (
	"errors"
	"math"
	"sync"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
	"zpano/indicators/johnehlers/internal/roofedautocorrelation"
)

const (
	periodogramDecay = 0.995
	tuningFactor     = 0.9
	peakDecay        = 0.991
	leadPeakDecay    = 0.93
	leadGain         = 1.3
	leadScale        = 0.7
	twoPi            = 2.0 * math.Pi
)

// CycleState holds the latest committed roofing and cycle diagnostics.
type CycleState = roofedautocorrelation.State

// BandPassState holds the latest committed diagnostics, including during warmup.
type BandPassState struct {
	Cycle                                        CycleState
	BandPass, Peak, Signal, Trigger, TunedPeriod float64
	Lead, LeadPeak, LeadSignal                   float64
}

// AdaptiveBandPassIndicator tunes a band-pass resonator to the estimated dominant cycle.
type AdaptiveBandPassIndicator struct {
	mu sync.RWMutex

	params    Params
	required  int
	mnemonic  string
	barFunc   entities.BarFunc
	quoteFunc entities.QuoteFunc
	tradeFunc entities.TradeFunc
	cycle     *roofedautocorrelation.Estimator

	bandPass1, bandPass2       float64
	signal1, signal2, signal3  float64
	peak, trigger, tunedPeriod float64
	lead, leadPeak, leadSignal float64
	count                      int
	output                     BandPassOutput
}

// NewAdaptiveBandPassIndicatorDefault creates ADABPI with the reference defaults.
func NewAdaptiveBandPassIndicatorDefault() (*AdaptiveBandPassIndicator, error) {
	return NewAdaptiveBandPassIndicator(nil)
}

// NewAdaptiveBandPassIndicator creates ADABPI with the supplied parameters.
func NewAdaptiveBandPassIndicator(params *Params) (*AdaptiveBandPassIndicator, error) {
	if params == nil {
		params = DefaultParams()
	}
	if !isFinite(params.Bandwidth) || !(params.Bandwidth > 0 && params.Bandwidth < tuningFactor*float64(params.MinPeriod)/4) {
		return nil, errors.New("bandwidth must satisfy 0 < bandwidth < 0.9 * minPeriod / 4")
	}
	for _, period := range [2]int{params.MinPeriod, params.MaxPeriod} {
		alpha := bandPassAlpha(params.Bandwidth, tuningFactor*float64(period))
		if !(alpha > 0 && alpha < 1) {
			return nil, errors.New("bandwidth must yield resolvable stable band-pass poles")
		}
	}
	bc, qc, tc := params.components()
	barFunc, err := entities.BarComponentFunc(bc)
	if err != nil {
		return nil, err
	}
	quoteFunc, err := entities.QuoteComponentFunc(qc)
	if err != nil {
		return nil, err
	}
	tradeFunc, err := entities.TradeComponentFunc(tc)
	if err != nil {
		return nil, err
	}

	cycle, err := roofedautocorrelation.New(params.MinPeriod, params.MaxPeriod, params.AveragingLength,
		params.HighpassPeriod, params.SmoothingPeriod, periodogramDecay, "ADABPI")
	if err != nil {
		return nil, err
	}
	return &AdaptiveBandPassIndicator{
		params: *params, required: max(cycle.RequiredHistory(), 4), mnemonic: params.Mnemonic(),
		barFunc: barFunc, quoteFunc: quoteFunc, tradeFunc: tradeFunc,
		cycle: cycle, tunedPeriod: tuningFactor * float64(params.MinPeriod), output: unavailable(),
	}, nil
}

func unavailable() BandPassOutput {
	nan := math.NaN()
	return BandPassOutput{nan, nan, nan, nan}
}

func isFinite(value float64) bool {
	return !math.IsNaN(value) && !math.IsInf(value, 0)
}

func bandPassAlpha(bandwidth, tunedPeriod float64) float64 {
	gamma := 1.0 / math.Cos(twoPi*bandwidth/tunedPeriod)
	return gamma - math.Sqrt(float64(gamma*gamma)-1.0)
}

// Parameters returns a copy of the configuration.
func (s *AdaptiveBandPassIndicator) Parameters() Params {
	return s.params
}

// WarmupBars returns the number of accepted samples preceding the first output.
func (s *AdaptiveBandPassIndicator) WarmupBars() int {
	return s.required - 1
}

// SamplesSeen returns the number of accepted samples since reset.
func (s *AdaptiveBandPassIndicator) SamplesSeen() int {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.count
}

// IsPrimed reports whether the required history has been accepted.
func (s *AdaptiveBandPassIndicator) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.count >= s.required
}

// Output returns the most recent accepted output.
func (s *AdaptiveBandPassIndicator) Output() BandPassOutput {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.output
}

// State returns a snapshot of the latest committed diagnostics.
func (s *AdaptiveBandPassIndicator) State() BandPassState {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return BandPassState{
		Cycle: s.cycle.State(), BandPass: s.bandPass1, Peak: s.peak, Signal: s.signal1,
		Trigger: s.trigger, TunedPeriod: s.tunedPeriod,
		Lead: s.lead, LeadPeak: s.leadPeak, LeadSignal: s.leadSignal,
	}
}

// Reset restores zero prehistory while retaining the configuration.
func (s *AdaptiveBandPassIndicator) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()
	s.cycle.Reset()
	s.bandPass1, s.bandPass2, s.peak = 0, 0, 0
	s.signal1, s.signal2, s.signal3 = 0, 0, 0
	s.trigger, s.lead, s.leadPeak, s.leadSignal = 0, 0, 0, 0
	s.tunedPeriod = tuningFactor * float64(s.params.MinPeriod)
	s.count, s.output = 0, unavailable()
}

// TryUpdate processes one sample and reports invalid input or arithmetic.
func (s *AdaptiveBandPassIndicator) TryUpdate(sample float64) (BandPassOutput, error) {
	s.mu.Lock()
	defer s.mu.Unlock()

	if math.IsNaN(sample) {
		return unavailable(), nil
	}
	if math.IsInf(sample, 0) {
		return BandPassOutput{}, errors.New("sample must be finite or NaN")
	}
	candidate, err := s.cycle.Prepare(sample)
	if err != nil {
		return BandPassOutput{}, err
	}
	history, dominantCycle := candidate.History, candidate.DominantCycle
	tunedPeriod := tuningFactor * dominantCycle
	beta := math.Cos(twoPi / tunedPeriod)
	alpha := bandPassAlpha(s.params.Bandwidth, tunedPeriod)
	if !(alpha > 0 && alpha < 1) {
		return BandPassOutput{}, errors.New("adaptive band-pass poles lost numerical resolution")
	}

	inputTerm := float64(float64(0.5*(1.0-alpha)) * (history[0] - history[2]))
	firstTerm := float64(float64(beta*(1.0+alpha)) * s.bandPass1)
	secondTerm := float64(alpha * s.bandPass2)
	bandPass := float64(inputTerm+firstTerm) - secondTerm
	if s.count < 2 {
		bandPass = 0
	}
	peak := max(peakDecay*s.peak, math.Abs(bandPass))
	signal := s.signal1
	if peak != 0 {
		signal = bandPass / peak
	}
	trigger := tuningFactor * s.signal1
	lead := leadGain * (signal + s.signal1 - s.signal2 - s.signal3) / 4.0
	leadPeak := max(leadPeakDecay*s.leadPeak, math.Abs(lead))
	leadSignal := s.leadSignal
	if leadPeak != 0 {
		leadSignal = leadScale * lead / leadPeak
	}
	if !isFinite(bandPass) || !isFinite(peak) || !isFinite(signal) || !isFinite(trigger) ||
		!isFinite(lead) || !isFinite(leadPeak) || !isFinite(leadSignal) {
		return BandPassOutput{}, errors.New("adaptive band-pass arithmetic overflowed")
	}

	s.cycle.Commit(sample, candidate)
	s.bandPass2, s.bandPass1 = s.bandPass1, bandPass
	s.signal3, s.signal2, s.signal1 = s.signal2, s.signal1, signal
	s.peak, s.trigger, s.tunedPeriod = peak, trigger, tunedPeriod
	s.lead, s.leadPeak, s.leadSignal = lead, leadPeak, leadSignal
	s.count++
	if s.count >= s.required {
		s.output = BandPassOutput{signal, trigger, dominantCycle, tunedPeriod}
	}
	return s.output, nil
}

// Update processes one sample, panicking on invalid input or arithmetic.
func (s *AdaptiveBandPassIndicator) Update(sample float64) BandPassOutput {
	result, err := s.TryUpdate(sample)
	if err != nil {
		panic(err)
	}
	return result
}

// Metadata describes the oscillator, trigger, and periods.
func (s *AdaptiveBandPassIndicator) Metadata() core.Metadata {
	description := "Adaptive Band-Pass Indicator (ADABPI) " + s.mnemonic
	suffix := s.mnemonic[len("adabpi"):]
	return core.BuildMetadata(core.AdaptiveBandPassIndicator, s.mnemonic, description,
		[]core.OutputText{
			{Mnemonic: s.mnemonic, Description: description},
			{Mnemonic: "adabpi-trig" + suffix, Description: "Delayed signal trigger"},
			{Mnemonic: "adabpi-dc" + suffix, Description: "Dominant cycle in bars"},
			{Mnemonic: "adabpi-tp" + suffix, Description: "Tuned resonator period in bars"},
		})
}

func (s *AdaptiveBandPassIndicator) updateEntity(time time.Time, sample float64) core.Output {
	result := s.Update(sample)
	return core.Output{
		entities.Scalar{Time: time, Value: result.Signal},
		entities.Scalar{Time: time, Value: result.Trigger},
		entities.Scalar{Time: time, Value: result.DominantCycle},
		entities.Scalar{Time: time, Value: result.TunedPeriod},
	}
}

// UpdateScalar processes a scalar and returns the four timestamped outputs.
func (s *AdaptiveBandPassIndicator) UpdateScalar(sample *entities.Scalar) core.Output {
	return s.updateEntity(sample.Time, sample.Value)
}

// UpdateBar processes the configured bar component.
func (s *AdaptiveBandPassIndicator) UpdateBar(sample *entities.Bar) core.Output {
	return s.updateEntity(sample.Time, s.barFunc(sample))
}

// UpdateQuote processes the configured quote component.
func (s *AdaptiveBandPassIndicator) UpdateQuote(sample *entities.Quote) core.Output {
	return s.updateEntity(sample.Time, s.quoteFunc(sample))
}

// UpdateTrade processes the configured trade component.
func (s *AdaptiveBandPassIndicator) UpdateTrade(sample *entities.Trade) core.Output {
	return s.updateEntity(sample.Time, s.tradeFunc(sample))
}
