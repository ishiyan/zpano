// Package ultimatesmoother implements John F. Ehlers' Ultimate Smoother indicator
// (Technical Analysis of Stocks & Commodities, April 2024).
package ultimatesmoother

import (
	"errors"
	"fmt"
	"math"
	"sync"

	"zpano/entities"
	"zpano/indicators/core"
)

const (
	minPeriod        = 1.0
	passthroughCount = 3
)

func isFiniteFloat(number float64) bool {
	return !math.IsNaN(number) && !math.IsInf(number, 0)
}

// UltimateSmootherState holds an immutable diagnostic snapshot of committed internal state.
type UltimateSmootherState struct {
	AcceptedSamples int
	Price1          float64
	Price2          float64
	Output1         float64
	Output2         float64
}

// UltimateSmoother implements Ehlers' second-order Ultimate Smoother low-pass filter (ULSM).
type UltimateSmoother struct {
	mu sync.RWMutex
	core.LineIndicator

	params Params
	c1     float64
	c2     float64
	c3     float64

	samplesSeen  int
	price1       float64
	price2       float64
	output1      float64
	output2      float64
	currentValue float64
}

// NewUltimateSmootherDefault creates an UltimateSmoother instance with Ehlers' April 2024 defaults.
func NewUltimateSmootherDefault() (*UltimateSmoother, error) {
	return NewUltimateSmoother(DefaultParams())
}

// NewUltimateSmootherParams creates an UltimateSmoother instance from supplied parameters.
func NewUltimateSmootherParams(params *Params) (*UltimateSmoother, error) {
	return NewUltimateSmoother(params)
}

// NewUltimateSmoother creates an UltimateSmoother instance using the supplied parameters.
func NewUltimateSmoother(params *Params) (*UltimateSmoother, error) {
	const invalid = "invalid ultimate smoother parameters"

	source := params
	if source == nil {
		source = DefaultParams()
	}

	if !isFiniteFloat(source.Period) || source.Period < minPeriod {
		return nil, fmt.Errorf("%s: period must be a finite real >= 1", invalid)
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

	angle := math.Sqrt(2.0) * math.Pi / source.Period
	a1 := math.Exp(-angle)
	b1 := 2.0 * a1 * math.Cos(angle)
	c2 := b1
	c3 := -a1 * a1
	c1 := (1.0 + c2 - c3) / 4.0

	mnemonic := source.Mnemonic()
	description := "Ultimate Smoother " + mnemonic

	instance := &UltimateSmoother{
		params:       *source,
		c1:           c1,
		c2:           c2,
		c3:           c3,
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
func (s *UltimateSmoother) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()

	s.samplesSeen = 0
	s.price1 = 0.0
	s.price2 = 0.0
	s.output1 = 0.0
	s.output2 = 0.0
	s.currentValue = math.NaN()
}

// Period returns the configured critical period in bars.
func (s *UltimateSmoother) Period() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.params.Period
}

// WarmupBars returns the number of initial unprimed NaN observations (0).
func (s *UltimateSmoother) WarmupBars() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return 0
}

// SamplesSeen returns the number of accepted finite observations processed so far.
func (s *UltimateSmoother) SamplesSeen() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.samplesSeen
}

// Value returns the latest published Ultimate Smoother output (or NaN before first sample).
func (s *UltimateSmoother) Value() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.currentValue
}

// IsPrimed indicates whether the indicator has accumulated at least 1 valid observation.
func (s *UltimateSmoother) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.samplesSeen >= 1
}

// State returns an immutable diagnostic snapshot of committed internal state.
func (s *UltimateSmoother) State() UltimateSmootherState {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return UltimateSmootherState{
		AcceptedSamples: s.samplesSeen,
		Price1:          s.price1,
		Price2:          s.price2,
		Output1:         s.output1,
		Output2:         s.output2,
	}
}

// Metadata describes the output data of the indicator.
func (s *UltimateSmoother) Metadata() core.Metadata {
	return core.BuildMetadata(
		core.UltimateSmoother,
		s.LineIndicator.Mnemonic,
		s.LineIndicator.Description,
		[]core.OutputText{
			{Mnemonic: s.LineIndicator.Mnemonic, Description: s.LineIndicator.Description},
		},
	)
}

// TryUpdate feeds the next scalar sample and returns the smoothed value or an error on invalid/overflowing input.
func (s *UltimateSmoother) TryUpdate(sample float64) (float64, error) {
	s.mu.Lock()
	defer s.mu.Unlock()

	if math.IsInf(sample, 0) {
		return math.NaN(), errors.New("sample must be finite or NaN (missing sample)")
	}
	if math.IsNaN(sample) {
		return math.NaN(), nil
	}

	var candidate float64
	if s.samplesSeen < passthroughCount {
		candidate = sample
	} else {
		candidate = (1.0-s.c1)*sample +
			(2.0*s.c1-s.c2)*s.price1 -
			(s.c1+s.c3)*s.price2 +
			s.c2*s.output1 +
			s.c3*s.output2
	}

	if !isFiniteFloat(candidate) {
		return math.NaN(), errors.New("indicator arithmetic overflowed")
	}

	s.price2 = s.price1
	s.price1 = sample
	s.output2 = s.output1
	s.output1 = candidate
	s.samplesSeen++
	s.currentValue = candidate

	return candidate, nil
}

// Update feeds the next scalar sample and returns the smoothed value, panicking on non-NaN invalid/overflowing input.
func (s *UltimateSmoother) Update(sample float64) float64 {
	computed, err := s.TryUpdate(sample)
	if err != nil {
		panic(err)
	}
	return computed
}
