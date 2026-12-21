// Package modifiedrelativestrengthindex implements John F. Ehlers' Modified
// Relative Strength Index (Cycle Analytics for Traders, 2013, Listing 7-5).
package modifiedrelativestrengthindex

import (
	"errors"
	"math"
	"sync"

	"zpano/entities"
	"zpano/indicators/core"
	"zpano/indicators/johnehlers/internal/rooffilter"
)

// State holds diagnostic values from the latest accepted sample.
type State struct {
	HighPass         float64
	Filtered         float64
	ClosesUp         float64
	ClosesDown       float64
	Denominator      float64
	RawRatio         float64
	Value            float64
	SmoothingUpdated bool
}

// ModifiedRelativeStrengthIndex smooths the finite-window gain fraction of a two-pole roofing filter.
type ModifiedRelativeStrengthIndex struct {
	mu sync.RWMutex
	core.LineIndicator

	parameters  Params
	roof        rooffilter.Filter
	history     []float64
	nextIndex   int
	samplesSeen int
	olderValue  float64
	state       State
}

// NewModifiedRelativeStrengthIndex constructs a Modified Relative Strength Index with the supplied parameters.
func NewModifiedRelativeStrengthIndex(params *Params) (*ModifiedRelativeStrengthIndex, error) {
	if params == nil {
		params = DefaultParams()
	}
	if params.Length < 1 || params.Length > math.MaxInt/8 {
		return nil, errors.New("MODRSI length must be a positive integer that fits in memory")
	}
	roof, err := rooffilter.New(params.HighpassPeriod, params.SmoothingPeriod)
	if err != nil {
		return nil, err
	}

	resolved := params.withDefaultComponents()
	barFunc, err := entities.BarComponentFunc(resolved.BarComponent)
	if err != nil {
		return nil, err
	}
	quoteFunc, err := entities.QuoteComponentFunc(resolved.QuoteComponent)
	if err != nil {
		return nil, err
	}
	tradeFunc, err := entities.TradeComponentFunc(resolved.TradeComponent)
	if err != nil {
		return nil, err
	}

	instance := &ModifiedRelativeStrengthIndex{
		parameters: *params,
		roof:       roof,
		history:    make([]float64, params.Length),
	}
	mnemonic := resolved.Mnemonic()
	instance.LineIndicator = core.NewLineIndicator(mnemonic, "Modified Relative Strength Index (MODRSI) "+mnemonic,
		barFunc, quoteFunc, tradeFunc, instance.Update)
	return instance, nil
}

// Parameters returns a copy of the configuration.
func (s *ModifiedRelativeStrengthIndex) Parameters() Params { return s.parameters }

// WarmupBars returns the number of accepted samples preceding the first public value.
func (s *ModifiedRelativeStrengthIndex) WarmupBars() int { return s.parameters.Length + 1 }

// SamplesSeen returns the number of accepted samples since reset.
func (s *ModifiedRelativeStrengthIndex) SamplesSeen() int {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.samplesSeen
}

// IsPrimed reports whether the required history has been accepted.
func (s *ModifiedRelativeStrengthIndex) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.samplesSeen > s.WarmupBars()
}

// Value returns the latest accepted scalar, or NaN during warmup.
func (s *ModifiedRelativeStrengthIndex) Value() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.publicValue()
}

func (s *ModifiedRelativeStrengthIndex) publicValue() float64 {
	if s.samplesSeen <= s.WarmupBars() {
		return math.NaN()
	}
	return s.state.Value
}

// State returns a copy of the latest diagnostics, including during warmup.
func (s *ModifiedRelativeStrengthIndex) State() State {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.state
}

// Reset restores zero prehistory for the configured filters and lookback.
func (s *ModifiedRelativeStrengthIndex) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()
	s.roof.Reset()
	clear(s.history)
	s.nextIndex = 0
	s.samplesSeen = 0
	s.olderValue = 0
	s.state = State{}
}

func isFinite(value float64) bool {
	return !math.IsNaN(value) && !math.IsInf(value, 0)
}

// TryUpdate processes a finite sample or skips a missing NaN.
func (s *ModifiedRelativeStrengthIndex) TryUpdate(sample float64) (float64, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	if math.IsNaN(sample) {
		return math.NaN(), nil
	}
	if math.IsInf(sample, 0) {
		return math.NaN(), errors.New("MODRSI input must be finite or NaN")
	}
	highPass, filtered, err := s.roof.Candidate(sample)
	if err != nil {
		return math.NaN(), err
	}

	length := len(s.history)
	index, newer := s.nextIndex, filtered
	var closesUp, closesDown float64
	for range s.history {
		if index == 0 {
			index = length
		}
		index--
		older := s.history[index]
		if newer > older {
			closesUp += newer - older
		} else if newer < older {
			closesDown += older - newer
		}
		newer = older
	}

	denominator := closesUp + closesDown
	previous := s.state
	ratio := previous.RawRatio
	if denominator != 0 {
		ratio = closesUp / denominator
	}
	smoothingUpdated := denominator != 0 && previous.Denominator != 0
	value := previous.Value
	if smoothingUpdated {
		value = s.roof.Smooth(ratio, previous.RawRatio, previous.Value, s.olderValue)
	}
	if !isFinite(closesUp) || !isFinite(closesDown) || !isFinite(denominator) || !isFinite(ratio) || !isFinite(value) {
		return math.NaN(), errors.New("MODRSI arithmetic overflowed")
	}

	s.roof.Commit(sample, highPass, filtered)
	s.history[s.nextIndex] = filtered
	s.nextIndex = (s.nextIndex + 1) % length
	// The output lags advance even when the denominator guard holds the value.
	s.olderValue = previous.Value
	s.state = State{
		HighPass: highPass, Filtered: filtered, ClosesUp: closesUp, ClosesDown: closesDown,
		Denominator: denominator, RawRatio: ratio, Value: value, SmoothingUpdated: smoothingUpdated,
	}
	s.samplesSeen++
	return s.publicValue(), nil
}

// Update processes one sample and panics on invalid input or arithmetic overflow.
func (s *ModifiedRelativeStrengthIndex) Update(sample float64) float64 {
	result, err := s.TryUpdate(sample)
	if err != nil {
		panic(err)
	}
	return result
}

// Metadata describes the scalar output.
func (s *ModifiedRelativeStrengthIndex) Metadata() core.Metadata {
	return core.BuildMetadata(core.ModifiedRelativeStrengthIndex, s.Mnemonic, s.Description,
		[]core.OutputText{{Mnemonic: s.Mnemonic, Description: s.Description}})
}
