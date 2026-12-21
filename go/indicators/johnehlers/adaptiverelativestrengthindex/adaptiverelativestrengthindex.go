// Package adaptiverelativestrengthindex implements Ehlers' ADARSI
// from Cycle Analytics for Traders, Listing 11-1.
package adaptiverelativestrengthindex

import (
	"errors"
	"math"
	"sync"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
	"zpano/indicators/johnehlers/internal/roofedautocorrelation"
)

const periodogramDecay = 0.991

// CycleState holds the latest committed roofing and cycle diagnostics.
type CycleState = roofedautocorrelation.State

// State holds the latest committed diagnostics, including during warmup.
type State struct {
	Cycle                        CycleState
	LookbackLength               int
	RawRatio, Value, Denominator float64
}

// AdaptiveRelativeStrengthIndex smooths the RSI of roofed prices over half
// the estimated dominant cycle.
type AdaptiveRelativeStrengthIndex struct {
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

// NewAdaptiveRelativeStrengthIndexDefault creates ADARSI with the reference defaults.
func NewAdaptiveRelativeStrengthIndexDefault() (*AdaptiveRelativeStrengthIndex, error) {
	return NewAdaptiveRelativeStrengthIndex(nil)
}

// NewAdaptiveRelativeStrengthIndex creates ADARSI with the supplied parameters.
func NewAdaptiveRelativeStrengthIndex(params *Params) (*AdaptiveRelativeStrengthIndex, error) {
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
		params.HighpassPeriod, params.SmoothingPeriod, periodogramDecay, "ADARSI")
	if err != nil {
		return nil, err
	}
	return &AdaptiveRelativeStrengthIndex{
		params: *params, required: max(cycle.RequiredHistory(), params.MaxPeriod/2+2), mnemonic: params.Mnemonic(),
		barFunc: barFunc, quoteFunc: quoteFunc, tradeFunc: tradeFunc,
		cycle: cycle, lookbackLength: params.MinPeriod / 2, output: unavailable(),
	}, nil
}

func unavailable() AdaptiveOutput {
	nan := math.NaN()
	return AdaptiveOutput{nan, nan, nan}
}

func isFinite(value float64) bool {
	return !math.IsNaN(value) && !math.IsInf(value, 0)
}

// Parameters returns a copy of the configuration.
func (s *AdaptiveRelativeStrengthIndex) Parameters() Params {
	return s.params
}

// WarmupBars returns the number of accepted samples preceding the first output.
func (s *AdaptiveRelativeStrengthIndex) WarmupBars() int {
	return s.required - 1
}

// SamplesSeen returns the number of accepted samples since reset.
func (s *AdaptiveRelativeStrengthIndex) SamplesSeen() int {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.count
}

// IsPrimed reports whether the required history has been accepted.
func (s *AdaptiveRelativeStrengthIndex) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.count >= s.required
}

// Output returns the most recent accepted output.
func (s *AdaptiveRelativeStrengthIndex) Output() AdaptiveOutput {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.output
}

// State returns a snapshot of the latest committed diagnostics.
func (s *AdaptiveRelativeStrengthIndex) State() State {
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
func (s *AdaptiveRelativeStrengthIndex) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()
	s.cycle.Reset()
	s.ratio, s.denominator, s.value1, s.value2 = 0, 0, 0, 0
	s.lookbackLength = s.params.MinPeriod / 2
	s.count, s.output = 0, unavailable()
}

// TryUpdate processes one sample and reports invalid input or arithmetic.
func (s *AdaptiveRelativeStrengthIndex) TryUpdate(sample float64) (AdaptiveOutput, error) {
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
	lookbackLength := int(dominantCycle/2-1) + 1
	var up, down float64
	for j := range lookbackLength {
		newer, older := history[j], history[j+1]
		if newer > older {
			up += newer - older
		} else if newer < older {
			down += older - newer
		}
	}
	denominator := up + down
	ratio := s.ratio
	if denominator != 0 {
		ratio = up / denominator
	}
	value := s.value1
	// The previous ratio was computed with that bar's own lookback.
	if denominator != 0 && s.denominator != 0 {
		value = s.cycle.Smooth(ratio, s.ratio, s.value1, s.value2)
	}
	if !isFinite(denominator) || !isFinite(ratio) || !isFinite(value) {
		return AdaptiveOutput{}, errors.New("adaptive RSI arithmetic overflowed")
	}

	s.cycle.Commit(sample, candidate)
	s.denominator, s.ratio = denominator, ratio
	// Advance both output lags even when zero movement holds the value.
	s.value2, s.value1 = s.value1, value
	s.lookbackLength = lookbackLength
	s.count++
	if s.count >= s.required {
		s.output = AdaptiveOutput{value, dominantCycle, float64(lookbackLength)}
	}
	return s.output, nil
}

// Update processes one sample, panicking on invalid input or arithmetic.
func (s *AdaptiveRelativeStrengthIndex) Update(sample float64) AdaptiveOutput {
	result, err := s.TryUpdate(sample)
	if err != nil {
		panic(err)
	}
	return result
}

// Metadata describes the oscillator and its two adaptive lengths.
func (s *AdaptiveRelativeStrengthIndex) Metadata() core.Metadata {
	description := "Adaptive Relative Strength Index (ADARSI) " + s.mnemonic
	suffix := s.mnemonic[len("adarsi"):]
	return core.BuildMetadata(core.AdaptiveRelativeStrengthIndex, s.mnemonic, description,
		[]core.OutputText{
			{Mnemonic: s.mnemonic, Description: description},
			{Mnemonic: "adarsi-dc" + suffix, Description: "Dominant cycle in bars"},
			{Mnemonic: "adarsi-lb" + suffix, Description: "RSI lookback length in bars"},
		})
}

func (s *AdaptiveRelativeStrengthIndex) updateEntity(time time.Time, sample float64) core.Output {
	result := s.Update(sample)
	return core.Output{
		entities.Scalar{Time: time, Value: result.Value},
		entities.Scalar{Time: time, Value: result.DominantCycle},
		entities.Scalar{Time: time, Value: result.LookbackLength},
	}
}

// UpdateScalar processes a scalar and returns the three timestamped outputs.
func (s *AdaptiveRelativeStrengthIndex) UpdateScalar(sample *entities.Scalar) core.Output {
	return s.updateEntity(sample.Time, sample.Value)
}

// UpdateBar processes the configured bar component.
func (s *AdaptiveRelativeStrengthIndex) UpdateBar(sample *entities.Bar) core.Output {
	return s.updateEntity(sample.Time, s.barFunc(sample))
}

// UpdateQuote processes the configured quote component.
func (s *AdaptiveRelativeStrengthIndex) UpdateQuote(sample *entities.Quote) core.Output {
	return s.updateEntity(sample.Time, s.quoteFunc(sample))
}

// UpdateTrade processes the configured trade component.
func (s *AdaptiveRelativeStrengthIndex) UpdateTrade(sample *entities.Trade) core.Output {
	return s.updateEntity(sample.Time, s.tradeFunc(sample))
}
