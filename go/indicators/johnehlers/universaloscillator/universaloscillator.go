// Package universaloscillator implements John F. Ehlers' Universal Oscillator indicator
// (Technical Analysis of Stocks & Commodities, January 2015).
package universaloscillator

import (
	"errors"
	"fmt"
	"math"
	"sync"

	"zpano/entities"
	"zpano/indicators/core"
)

const (
	minBandEdge = 2.0
	warmupBars  = 3
	peakDecay   = 0.991
	initialPeak = 0.0000001
)

func isFiniteFloat(number float64) bool {
	return !math.IsNaN(number) && !math.IsInf(number, 0)
}

// UniversalOscillatorState holds an immutable diagnostic snapshot of committed internal state.
type UniversalOscillatorState struct {
	AcceptedSamples int
	Price1          float64
	Price2          float64
	White1          float64
	Filt1           float64
	Filt2           float64
	Peak            float64
	Universal       float64
}

// UniversalOscillator implements Ehlers' Universal Oscillator bounded oscillator (UNOSC).
type UniversalOscillator struct {
	mu sync.RWMutex
	core.LineIndicator

	params Params
	c1     float64
	c2     float64
	c3     float64

	samplesSeen  int
	price1       float64
	price2       float64
	white1       float64
	filt1        float64
	filt2        float64
	peak         float64
	universal    float64
	currentValue float64
}

// NewUniversalOscillatorDefault creates a UniversalOscillator instance with Ehlers' January 2015 defaults.
func NewUniversalOscillatorDefault() (*UniversalOscillator, error) {
	return NewUniversalOscillator(DefaultParams())
}

// NewUniversalOscillatorParams creates a UniversalOscillator instance from supplied parameters.
func NewUniversalOscillatorParams(params *Params) (*UniversalOscillator, error) {
	return NewUniversalOscillator(params)
}

// NewUniversalOscillator creates a UniversalOscillator instance using the supplied parameters.
func NewUniversalOscillator(params *Params) (*UniversalOscillator, error) {
	const invalid = "invalid universal oscillator parameters"

	source := params
	if source == nil {
		source = DefaultParams()
	}

	if !isFiniteFloat(source.BandEdge) || source.BandEdge < minBandEdge {
		return nil, fmt.Errorf("%s: bandEdge must be a finite real >= 2", invalid)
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

	angle := math.Sqrt(2.0) * math.Pi / source.BandEdge
	a1 := math.Exp(-angle)
	c2 := 2.0 * a1 * math.Cos(angle)
	c3 := -a1 * a1
	c1 := 1.0 - c2 - c3
	if !isFiniteFloat(c1) || !isFiniteFloat(c2) || !isFiniteFloat(c3) {
		return nil, fmt.Errorf("%s: bandEdge must yield finite smoother coefficients", invalid)
	}

	mnemonic := source.Mnemonic()
	description := "Universal Oscillator " + mnemonic

	instance := &UniversalOscillator{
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
func (s *UniversalOscillator) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()

	s.samplesSeen = 0
	s.price1 = 0.0
	s.price2 = 0.0
	s.white1 = 0.0
	s.filt1 = 0.0
	s.filt2 = 0.0
	s.peak = 0.0
	s.universal = 0.0
	s.currentValue = math.NaN()
}

// BandEdge returns the configured SuperSmoother critical period in bars.
func (s *UniversalOscillator) BandEdge() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.params.BandEdge
}

// WarmupBars returns the number of initial unprimed NaN observations (3).
func (s *UniversalOscillator) WarmupBars() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return warmupBars
}

// SamplesSeen returns the number of accepted finite observations processed so far.
func (s *UniversalOscillator) SamplesSeen() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.samplesSeen
}

// Value returns the latest published Universal Oscillator output (or NaN while unprimed).
func (s *UniversalOscillator) Value() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.currentValue
}

// IsPrimed indicates whether the indicator has accumulated at least 4 valid observations.
func (s *UniversalOscillator) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.samplesSeen > warmupBars
}

// State returns an immutable diagnostic snapshot of committed internal state.
func (s *UniversalOscillator) State() UniversalOscillatorState {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return UniversalOscillatorState{
		AcceptedSamples: s.samplesSeen,
		Price1:          s.price1,
		Price2:          s.price2,
		White1:          s.white1,
		Filt1:           s.filt1,
		Filt2:           s.filt2,
		Peak:            s.peak,
		Universal:       s.universal,
	}
}

// Metadata describes the output data of the indicator.
func (s *UniversalOscillator) Metadata() core.Metadata {
	return core.BuildMetadata(
		core.UniversalOscillator,
		s.LineIndicator.Mnemonic,
		s.LineIndicator.Description,
		[]core.OutputText{
			{Mnemonic: s.LineIndicator.Mnemonic, Description: s.LineIndicator.Description},
		},
	)
}

// TryUpdate feeds the next scalar sample and returns the oscillator value or an error on invalid/overflowing input.
func (s *UniversalOscillator) TryUpdate(sample float64) (float64, error) {
	s.mu.Lock()
	defer s.mu.Unlock()

	if math.IsInf(sample, 0) {
		return math.NaN(), errors.New("sample must be finite or NaN (missing sample)")
	}
	if math.IsNaN(sample) {
		return math.NaN(), nil
	}

	var white float64
	if s.samplesSeen >= 2 {
		difference := sample - s.price2
		if !isFiniteFloat(difference) {
			return math.NaN(), errors.New("two-bar price difference must be finite")
		}
		white = difference / 2.0
	}

	var filtered float64
	if s.samplesSeen >= warmupBars {
		whiteSum := white + s.white1
		if !isFiniteFloat(whiteSum) {
			return math.NaN(), errors.New("whitened input sum must be finite")
		}
		filtered = s.c1*whiteSum/2.0 + s.c2*s.filt1 + s.c3*s.filt2
		if !isFiniteFloat(filtered) {
			return math.NaN(), errors.New("indicator arithmetic overflowed")
		}
	}

	peak := initialPeak
	if s.samplesSeen > 0 {
		peak = peakDecay * s.peak
	}
	if math.Abs(filtered) > peak {
		peak = math.Abs(filtered)
	}
	if !isFiniteFloat(peak) {
		return math.NaN(), errors.New("indicator arithmetic overflowed")
	}

	universal := s.universal
	if peak != 0.0 {
		universal = filtered / peak
		if !isFiniteFloat(universal) {
			return math.NaN(), errors.New("indicator arithmetic overflowed")
		}
	}

	s.price2 = s.price1
	s.price1 = sample
	s.white1 = white
	s.filt2 = s.filt1
	s.filt1 = filtered
	s.peak = peak
	s.universal = universal
	s.samplesSeen++

	published := math.NaN()
	if s.samplesSeen > warmupBars {
		published = universal
	}
	s.currentValue = published

	return published, nil
}

// Update feeds the next scalar sample and returns the oscillator value, panicking on non-NaN invalid/overflowing input.
func (s *UniversalOscillator) Update(sample float64) float64 {
	computed, err := s.TryUpdate(sample)
	if err != nil {
		panic(err)
	}
	return computed
}
