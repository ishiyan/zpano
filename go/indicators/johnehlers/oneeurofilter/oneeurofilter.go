// Package oneeurofilter implements John F. Ehlers' period-based One Euro Filter (OEF) indicator
// (Technical Analysis of Stocks & Commodities, December 2025).
package oneeurofilter

import (
	"errors"
	"fmt"
	"math"
	"sync"

	"zpano/entities"
	"zpano/indicators/core"
)

const (
	periodDx   = 10.0
	warmupBars = 0
)

func isFiniteFloat(number float64) bool {
	return !math.IsNaN(number) && !math.IsInf(number, 0)
}

// OneEuroFilterState holds an immutable diagnostic snapshot of committed internal state.
type OneEuroFilterState struct {
	SamplesSeen      int
	PreviousPrice    float64
	HasPreviousPrice bool
	SmoothedDx       float64
	Smoothed         float64
	Cutoff           float64
	HasCutoff        bool
	Alpha            float64
	HasAlpha         bool
}

// OneEuroFilter implements Ehlers' period-based One Euro Filter (OEF) indicator.
type OneEuroFilter struct {
	mu sync.RWMutex
	core.LineIndicator

	params  Params
	alphaDx float64

	samplesSeen      int
	previousPrice    float64
	hasPreviousPrice bool
	smoothedDx       float64
	smoothed         float64
	currentValue     float64
	cutoff           float64
	hasCutoff        bool
	alpha            float64
	hasAlpha         bool
	primed           bool
}

// NewOneEuroFilterDefault creates a OneEuroFilter instance with Ehlers' December 2025 defaults.
func NewOneEuroFilterDefault() (*OneEuroFilter, error) {
	return NewOneEuroFilter(DefaultParams())
}

// NewOneEuroFilterParams creates a OneEuroFilter instance from supplied parameters.
func NewOneEuroFilterParams(params *Params) (*OneEuroFilter, error) {
	return NewOneEuroFilter(params)
}

// NewOneEuroFilter creates a OneEuroFilter instance using the supplied parameters.
func NewOneEuroFilter(params *Params) (*OneEuroFilter, error) {
	const invalid = "invalid one euro filter parameters"

	source := params
	if source == nil {
		source = DefaultParams()
	}

	if !isFiniteFloat(source.PeriodMin) || source.PeriodMin <= 0.0 {
		return nil, fmt.Errorf("%s: period_min must be finite and greater than zero", invalid)
	}
	if !isFiniteFloat(source.Beta) {
		return nil, fmt.Errorf("%s: beta must be finite", invalid)
	}

	barComponent := source.BarComponent
	if barComponent == 0 {
		barComponent = entities.DefaultBarComponent
	}
	quoteComponent := source.QuoteComponent
	if quoteComponent == 0 {
		quoteComponent = entities.DefaultQuoteComponent
	}
	tradeComponent := source.TradeComponent
	if tradeComponent == 0 {
		tradeComponent = entities.DefaultTradeComponent
	}

	barFunc, err := entities.BarComponentFunc(barComponent)
	if err != nil {
		return nil, fmt.Errorf("%s: %w", invalid, err)
	}
	quoteFunc, err := entities.QuoteComponentFunc(quoteComponent)
	if err != nil {
		return nil, fmt.Errorf("%s: %w", invalid, err)
	}
	tradeFunc, err := entities.TradeComponentFunc(tradeComponent)
	if err != nil {
		return nil, fmt.Errorf("%s: %w", invalid, err)
	}

	mnemonic := source.Mnemonic()
	description := "One Euro filter " + mnemonic

	instance := &OneEuroFilter{
		params:       *source,
		alphaDx:      2.0 * math.Pi / (4.0*math.Pi + periodDx),
		smoothed:     math.NaN(),
		currentValue: math.NaN(),
	}
	instance.LineIndicator = core.NewLineIndicator(
		mnemonic,
		description,
		barFunc,
		quoteFunc,
		tradeFunc,
		instance.Update,
	)

	return instance, nil
}

// Reset clears all streaming state while preserving configuration.
func (s *OneEuroFilter) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()

	s.samplesSeen = 0
	s.previousPrice = 0.0
	s.hasPreviousPrice = false
	s.smoothedDx = 0.0
	s.smoothed = math.NaN()
	s.currentValue = math.NaN()
	s.cutoff = 0.0
	s.hasCutoff = false
	s.alpha = 0.0
	s.hasAlpha = false
	s.primed = false
}

// PeriodMin returns the configured baseline period in bars.
func (s *OneEuroFilter) PeriodMin() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.params.PeriodMin
}

// Beta returns the configured smoothed derivative magnitude multiplier.
func (s *OneEuroFilter) Beta() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.params.Beta
}

// AlphaDx returns the fixed 10-bar derivative smoothing coefficient.
func (s *OneEuroFilter) AlphaDx() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.alphaDx
}

// WarmupBars returns the number of initial unprimed NaN observations (0).
func (s *OneEuroFilter) WarmupBars() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return warmupBars
}

// SamplesSeen returns the number of accepted finite observations processed so far.
func (s *OneEuroFilter) SamplesSeen() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.samplesSeen
}

// Value returns the latest published OEF output (or NaN before the first finite sample).
func (s *OneEuroFilter) Value() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.currentValue
}

// IsPrimed indicates whether the indicator has received at least one finite observation.
func (s *OneEuroFilter) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.primed
}

// State returns an immutable diagnostic snapshot of committed internal state.
func (s *OneEuroFilter) State() OneEuroFilterState {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return OneEuroFilterState{
		SamplesSeen:      s.samplesSeen,
		PreviousPrice:    s.previousPrice,
		HasPreviousPrice: s.hasPreviousPrice,
		SmoothedDx:       s.smoothedDx,
		Smoothed:         s.smoothed,
		Cutoff:           s.cutoff,
		HasCutoff:        s.hasCutoff,
		Alpha:            s.alpha,
		HasAlpha:         s.hasAlpha,
	}
}

// Metadata describes the output data of the indicator.
func (s *OneEuroFilter) Metadata() core.Metadata {
	return core.BuildMetadata(
		core.OneEuroFilter,
		s.LineIndicator.Mnemonic,
		s.LineIndicator.Description,
		[]core.OutputText{
			{Mnemonic: s.LineIndicator.Mnemonic, Description: s.LineIndicator.Description},
		},
	)
}

// TryUpdate feeds the next scalar sample and returns the filtered value or an error on invalid/inadmissible input.
func (s *OneEuroFilter) TryUpdate(sample float64) (float64, error) {
	s.mu.Lock()
	defer s.mu.Unlock()

	if math.IsInf(sample, 0) {
		return math.NaN(), errors.New("sample must be finite or NaN (missing sample)")
	}
	if math.IsNaN(sample) {
		return math.NaN(), nil
	}

	if !s.hasPreviousPrice {
		s.previousPrice = sample
		s.hasPreviousPrice = true
		s.smoothedDx = 0.0
		s.smoothed = sample
		s.currentValue = sample
		s.cutoff = 0.0
		s.hasCutoff = false
		s.alpha = 0.0
		s.hasAlpha = false
		s.samplesSeen = 1
		s.primed = true
		return sample, nil
	}

	diff := sample - s.previousPrice
	smoothedDx := s.alphaDx*diff + (1.0-s.alphaDx)*s.smoothedDx
	cutoff := s.params.PeriodMin + s.params.Beta*math.Abs(smoothedDx)
	if !isFiniteFloat(smoothedDx) || !isFiniteFloat(cutoff) || cutoff <= 0.0 {
		return math.NaN(), errors.New("adaptive cutoff must be finite and greater than zero")
	}

	alpha := 2.0 * math.Pi / (4.0*math.Pi + cutoff)
	smoothed := alpha*sample + (1.0-alpha)*s.smoothed
	if !isFiniteFloat(smoothed) {
		return math.NaN(), errors.New("filtered output must be finite")
	}

	s.previousPrice = sample
	s.smoothedDx = smoothedDx
	s.smoothed = smoothed
	s.currentValue = smoothed
	s.cutoff = cutoff
	s.hasCutoff = true
	s.alpha = alpha
	s.hasAlpha = true
	s.samplesSeen++
	s.primed = true

	return smoothed, nil
}

// Update feeds the next scalar sample and returns the filtered value, panicking on non-NaN invalid/inadmissible input.
func (s *OneEuroFilter) Update(sample float64) float64 {
	computed, err := s.TryUpdate(sample)
	if err != nil {
		panic(err)
	}
	return computed
}
