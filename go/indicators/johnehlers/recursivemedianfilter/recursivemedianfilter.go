// Package recursivemedianfilter implements John F. Ehlers' Recursive Median Filter (RMF) indicator
// (Technical Analysis of Stocks & Commodities, March 2018).
package recursivemedianfilter

import (
	"errors"
	"fmt"
	"math"
	"sync"

	"zpano/entities"
	"zpano/indicators/core"
)

const (
	medianLength     = 5
	warmupBars       = medianLength - 1
	minLowpassPeriod = 4.0
)

func isFiniteFloat(number float64) bool {
	return !math.IsNaN(number) && !math.IsInf(number, 0)
}

func sort5(values *[medianLength]float64) {
	for outer := 1; outer < medianLength; outer++ {
		current := values[outer]
		inner := outer - 1
		for inner >= 0 && values[inner] > current {
			values[inner+1] = values[inner]
			inner--
		}
		values[inner+1] = current
	}
}

// RecursiveMedianFilterState holds an immutable diagnostic snapshot of committed internal state.
type RecursiveMedianFilterState struct {
	AcceptedSamples int
	WindowCount     int
	RecursiveMedian float64
}

// RecursiveMedianFilter implements Ehlers' Recursive Median Filter (RMF) indicator.
type RecursiveMedianFilter struct {
	mu sync.RWMutex
	core.LineIndicator

	params Params
	alpha  float64

	prices          [medianLength]float64
	windowCount     int
	writeIndex      int
	samplesSeen     int
	recursiveMedian float64
	primed          bool
	currentValue    float64
}

// NewRecursiveMedianFilterDefault creates a RecursiveMedianFilter instance with Ehlers' March 2018 defaults.
func NewRecursiveMedianFilterDefault() (*RecursiveMedianFilter, error) {
	return NewRecursiveMedianFilter(DefaultParams())
}

// NewRecursiveMedianFilterParams creates a RecursiveMedianFilter instance from supplied parameters.
func NewRecursiveMedianFilterParams(params *Params) (*RecursiveMedianFilter, error) {
	return NewRecursiveMedianFilter(params)
}

// NewRecursiveMedianFilter creates a RecursiveMedianFilter instance using the supplied parameters.
func NewRecursiveMedianFilter(params *Params) (*RecursiveMedianFilter, error) {
	const invalid = "invalid recursive median filter parameters"

	source := params
	if source == nil {
		source = DefaultParams()
	}

	if !isFiniteFloat(source.LowpassPeriod) || source.LowpassPeriod <= minLowpassPeriod {
		return nil, fmt.Errorf("%s: lowpassPeriod must be a finite real strictly greater than 4", invalid)
	}

	angle := 2.0 * math.Pi / source.LowpassPeriod
	cosine := math.Cos(angle)
	alpha := (cosine + math.Sin(angle) - 1.0) / cosine
	if !isFiniteFloat(alpha) || alpha <= 0.0 || alpha >= 1.0 {
		return nil, fmt.Errorf("%s: lowpassPeriod must produce a representable coefficient in (0, 1)", invalid)
	}

	barComp := source.BarComponent
	if barComp == 0 {
		barComp = entities.DefaultBarComponent
	}
	quoteComp := source.QuoteComponent
	if quoteComp == 0 {
		quoteComp = entities.DefaultQuoteComponent
	}
	tradeComp := source.TradeComponent
	if tradeComp == 0 {
		tradeComp = entities.DefaultTradeComponent
	}

	barFunc, err := entities.BarComponentFunc(barComp)
	if err != nil {
		return nil, fmt.Errorf("%s: %w", invalid, err)
	}
	quoteFunc, err := entities.QuoteComponentFunc(quoteComp)
	if err != nil {
		return nil, fmt.Errorf("%s: %w", invalid, err)
	}
	tradeFunc, err := entities.TradeComponentFunc(tradeComp)
	if err != nil {
		return nil, fmt.Errorf("%s: %w", invalid, err)
	}

	mnemonic := source.Mnemonic()
	description := "Recursive median filter " + mnemonic

	instance := &RecursiveMedianFilter{
		params:       *source,
		alpha:        alpha,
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

// Reset clears all streaming state while preserving configuration and coefficients.
func (s *RecursiveMedianFilter) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()

	s.prices = [medianLength]float64{}
	s.windowCount = 0
	s.writeIndex = 0
	s.samplesSeen = 0
	s.recursiveMedian = 0.0
	s.primed = false
	s.currentValue = math.NaN()
}

// LowpassPeriod returns the configured lowpass critical period in bars.
func (s *RecursiveMedianFilter) LowpassPeriod() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.params.LowpassPeriod
}

// WarmupBars returns the number of initial unprimed NaN observations (4).
func (s *RecursiveMedianFilter) WarmupBars() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return warmupBars
}

// SamplesSeen returns the number of accepted finite observations processed so far.
func (s *RecursiveMedianFilter) SamplesSeen() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.samplesSeen
}

// Value returns the latest published Recursive Median Filter output (or NaN while warming up).
func (s *RecursiveMedianFilter) Value() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.currentValue
}

// IsPrimed indicates whether the indicator has accumulated at least 5 valid observations.
func (s *RecursiveMedianFilter) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.primed
}

// State returns an immutable diagnostic snapshot of committed internal state.
func (s *RecursiveMedianFilter) State() RecursiveMedianFilterState {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return RecursiveMedianFilterState{
		AcceptedSamples: s.samplesSeen,
		WindowCount:     s.windowCount,
		RecursiveMedian: s.recursiveMedian,
	}
}

// Metadata describes the output data of the indicator.
func (s *RecursiveMedianFilter) Metadata() core.Metadata {
	return core.BuildMetadata(
		core.RecursiveMedianFilter,
		s.LineIndicator.Mnemonic,
		s.LineIndicator.Description,
		[]core.OutputText{
			{Mnemonic: s.LineIndicator.Mnemonic, Description: s.LineIndicator.Description},
		},
	)
}

// TryUpdate feeds the next scalar sample and returns the filtered value or an error on invalid/overflowing input.
func (s *RecursiveMedianFilter) TryUpdate(sample float64) (float64, error) {
	s.mu.Lock()
	defer s.mu.Unlock()

	if math.IsInf(sample, 0) {
		return math.NaN(), errors.New("sample must be finite or NaN (missing sample)")
	}
	if math.IsNaN(sample) {
		return math.NaN(), nil
	}

	writeSlot := s.writeIndex
	nextWrite := (writeSlot + 1) % medianLength
	nextCount := s.windowCount
	if nextCount < medianLength {
		nextCount++
	}

	if nextCount < medianLength {
		s.prices[writeSlot] = sample
		s.writeIndex = nextWrite
		s.windowCount = nextCount
		s.samplesSeen++
		s.recursiveMedian = 0.0
		s.primed = false
		s.currentValue = math.NaN()
		return math.NaN(), nil
	}

	ordered := s.prices
	ordered[writeSlot] = sample
	sort5(&ordered)
	medianPrice := ordered[2]

	nextRM := s.alpha*medianPrice + (1.0-s.alpha)*s.recursiveMedian
	if !isFiniteFloat(nextRM) {
		return math.NaN(), errors.New("indicator arithmetic overflowed")
	}

	s.prices[writeSlot] = sample
	s.writeIndex = nextWrite
	s.windowCount = nextCount
	s.samplesSeen++
	s.recursiveMedian = nextRM
	s.primed = true
	s.currentValue = nextRM

	return nextRM, nil
}

// Update feeds the next scalar sample and returns the filtered value, panicking on non-NaN invalid/overflowing input.
func (s *RecursiveMedianFilter) Update(sample float64) float64 {
	computed, err := s.TryUpdate(sample)
	if err != nil {
		panic(err)
	}
	return computed
}
