// Package adaptivestochastic implements Ehlers' ADASTO
// from Cycle Analytics for Traders, Listing 11-2.
package adaptivestochastic

import (
	"errors"
	"math"
	"sync"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
	"zpano/indicators/johnehlers/internal/roofedautocorrelation"
)

const periodogramDecay = 0.995

// CycleState holds the latest committed roofing and cycle diagnostics.
type CycleState = roofedautocorrelation.State

// State holds the latest committed diagnostics, including during warmup.
type State struct {
	Cycle                        CycleState
	LookbackLength               int
	RawRatio, Value, Denominator float64
}

// AdaptiveStochastic smooths the Stochastic ratio of roofed prices over the full
// estimated dominant cycle.
type AdaptiveStochastic struct {
	mu sync.RWMutex

	params    Params
	required  int
	mnemonic  string
	barFunc   entities.BarFunc
	quoteFunc entities.QuoteFunc
	tradeFunc entities.TradeFunc
	cycle     *roofedautocorrelation.Estimator

	ratio, denominator float64
	value1, value2     float64
	lookbackLength     int
	count              int
	output             AdaptiveOutput
}

// NewAdaptiveStochasticDefault creates ADASTO with the reference defaults.
func NewAdaptiveStochasticDefault() (*AdaptiveStochastic, error) {
	return NewAdaptiveStochastic(nil)
}

// NewAdaptiveStochastic creates ADASTO with the supplied parameters.
func NewAdaptiveStochastic(params *Params) (*AdaptiveStochastic, error) {
	if params == nil {
		params = DefaultParams()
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
		params.HighpassPeriod, params.SmoothingPeriod, periodogramDecay, "ADASTO")
	if err != nil {
		return nil, err
	}
	return &AdaptiveStochastic{
		params: *params, required: cycle.RequiredHistory(), mnemonic: params.Mnemonic(),
		barFunc: barFunc, quoteFunc: quoteFunc, tradeFunc: tradeFunc,
		cycle: cycle, lookbackLength: params.MinPeriod, output: unavailable(),
	}, nil
}

func unavailable() AdaptiveOutput {
	nan := math.NaN()
	return AdaptiveOutput{nan, nan, nan}
}

func isFinite(value float64) bool {
	return !math.IsNaN(value) && !math.IsInf(value, 0)
}

func stochasticRatio(history []float64, previousRatio float64) (float64, float64) {
	highest, lowest := history[0], history[0]
	for _, sample := range history[1:] {
		if sample > highest {
			highest = sample
		}
		if sample < lowest {
			lowest = sample
		}
	}
	denominator := highest - lowest
	ratio := previousRatio
	if denominator != 0 {
		ratio = (history[0] - lowest) / denominator
	}
	return ratio, denominator
}

// Parameters returns a copy of the configuration.
func (s *AdaptiveStochastic) Parameters() Params {
	return s.params
}

// WarmupBars returns the number of accepted samples preceding the first output.
func (s *AdaptiveStochastic) WarmupBars() int {
	return s.required - 1
}

// SamplesSeen returns the number of accepted samples since reset.
func (s *AdaptiveStochastic) SamplesSeen() int {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.count
}

// IsPrimed reports whether the required history has been accepted.
func (s *AdaptiveStochastic) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.count >= s.required
}

// Output returns the most recent accepted output.
func (s *AdaptiveStochastic) Output() AdaptiveOutput {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.output
}

// State returns a snapshot of the latest committed diagnostics.
func (s *AdaptiveStochastic) State() State {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return State{
		Cycle:          s.cycle.State(),
		LookbackLength: s.lookbackLength,
		RawRatio:       s.ratio,
		Value:          s.value1,
		Denominator:    s.denominator,
	}
}

// Reset restores zero prehistory while retaining the configuration.
func (s *AdaptiveStochastic) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()
	s.cycle.Reset()
	s.ratio, s.denominator, s.value1, s.value2 = 0, 0, 0, 0
	s.lookbackLength = s.params.MinPeriod
	s.count, s.output = 0, unavailable()
}

// TryUpdate processes one sample and reports invalid input or arithmetic.
func (s *AdaptiveStochastic) TryUpdate(sample float64) (AdaptiveOutput, error) {
	s.mu.Lock()
	defer s.mu.Unlock()

	if math.IsNaN(sample) {
		return unavailable(), nil
	}
	if math.IsInf(sample, 0) {
		return AdaptiveOutput{}, errors.New("sample must be finite or NaN")
	}
	candidate, err := s.cycle.Prepare(sample)
	if err != nil {
		return AdaptiveOutput{}, err
	}
	history, dominantCycle := candidate.History, candidate.DominantCycle
	lookbackLength := int(math.Floor(dominantCycle-1)) + 1
	ratio, denominator := stochasticRatio(history[:lookbackLength], s.ratio)
	value := s.cycle.Smooth(ratio, s.ratio, s.value1, s.value2)
	if !isFinite(denominator) || !isFinite(ratio) || !isFinite(value) {
		return AdaptiveOutput{}, errors.New("adaptive Stochastic arithmetic overflowed")
	}

	s.cycle.Commit(sample, candidate)
	s.denominator, s.ratio = denominator, ratio
	s.value2, s.value1 = s.value1, value
	s.lookbackLength = lookbackLength
	s.count++
	if s.count >= s.required {
		s.output = AdaptiveOutput{value, dominantCycle, float64(lookbackLength)}
	}
	return s.output, nil
}

// Update processes one sample, panicking on invalid input or arithmetic.
func (s *AdaptiveStochastic) Update(sample float64) AdaptiveOutput {
	result, err := s.TryUpdate(sample)
	if err != nil {
		panic(err)
	}
	return result
}

// Metadata describes the oscillator and its two adaptive lengths.
func (s *AdaptiveStochastic) Metadata() core.Metadata {
	description := "Adaptive Stochastic (ADASTO) " + s.mnemonic
	suffix := s.mnemonic[len("adasto"):]
	return core.BuildMetadata(core.AdaptiveStochastic, s.mnemonic, description,
		[]core.OutputText{
			{Mnemonic: s.mnemonic, Description: description},
			{Mnemonic: "adasto-dc" + suffix, Description: "Dominant cycle in bars"},
			{Mnemonic: "adasto-lb" + suffix, Description: "Stochastic lookback length in bars"},
		})
}

func (s *AdaptiveStochastic) updateEntity(time time.Time, sample float64) core.Output {
	result := s.Update(sample)
	return core.Output{
		entities.Scalar{Time: time, Value: result.Value},
		entities.Scalar{Time: time, Value: result.DominantCycle},
		entities.Scalar{Time: time, Value: result.LookbackLength},
	}
}

// UpdateScalar processes a scalar and returns the three timestamped outputs.
func (s *AdaptiveStochastic) UpdateScalar(sample *entities.Scalar) core.Output {
	return s.updateEntity(sample.Time, sample.Value)
}

// UpdateBar processes the configured bar component.
func (s *AdaptiveStochastic) UpdateBar(sample *entities.Bar) core.Output {
	return s.updateEntity(sample.Time, s.barFunc(sample))
}

// UpdateQuote processes the configured quote component.
func (s *AdaptiveStochastic) UpdateQuote(sample *entities.Quote) core.Output {
	return s.updateEntity(sample.Time, s.quoteFunc(sample))
}

// UpdateTrade processes the configured trade component.
func (s *AdaptiveStochastic) UpdateTrade(sample *entities.Trade) core.Output {
	return s.updateEntity(sample.Time, s.tradeFunc(sample))
}
