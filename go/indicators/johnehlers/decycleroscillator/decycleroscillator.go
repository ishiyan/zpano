// Package decycleroscillator implements John F. Ehlers' Decycler Oscillator indicator
// (Cycle Analytics for Traders, Chapter 4, Listing 4-2).
package decycleroscillator

import (
	"errors"
	"fmt"
	"math"
	"sync"

	"zpano/entities"
	"zpano/indicators/core"
)

const (
	twoPi      = 2.0 * math.Pi
	primeCount = 3
	minPeriod  = 5.0
)

var sqrtTwo = math.Sqrt(2.0)

func isFiniteFloat(number float64) bool {
	return !math.IsNaN(number) && !math.IsInf(number, 0)
}

func highPassAlpha(angle float64) (float64, error) {
	cosine := math.Cos(angle)
	alphaValue := (cosine + math.Sin(angle) - 1.0) / cosine
	if !(alphaValue > 0.0 && alphaValue < 2.0 && isFiniteFloat(alphaValue)) {
		return 0.0, errors.New("period must yield a resolvable stable high-pass pole")
	}
	return alphaValue, nil
}

func twoPoleCoefficients(period float64) (float64, float64, float64, error) {
	alphaValue, err := highPassAlpha(twoPi / (sqrtTwo * period))
	if err != nil {
		return 0.0, 0.0, 0.0, err
	}
	pole := 1.0 - alphaValue
	if !(pole > 0.0 && pole < 1.0 && isFiniteFloat(pole)) {
		return 0.0, 0.0, 0.0, errors.New("period must yield resolvable stable two-pole high-pass")
	}
	halfComplement := 1.0 - alphaValue/2.0
	return halfComplement * halfComplement, 2.0 * pole, pole * pole, nil
}

// DecyclerOscillatorState holds an immutable diagnostic snapshot of committed internal state.
type DecyclerOscillatorState struct {
	AcceptedSamples int
	HighPass1       float64
	HighPass2       float64
	Value           float64
}

// DecyclerOscillator implements Ehlers' Decycler Oscillator (DCCLOSC).
type DecyclerOscillator struct {
	mu sync.RWMutex
	core.LineIndicator

	params Params
	hp1C0  float64
	hp1C1  float64
	hp1C2  float64
	hp2C0  float64
	hp2C1  float64
	hp2C2  float64

	samplesSeen   int
	previousClose float64
	olderClose    float64
	hp1Lag1       float64
	hp1Lag2       float64
	hp2Lag1       float64
	hp2Lag2       float64
	internalValue float64
	currentValue  float64
}

// NewDecyclerOscillatorDefault creates a DecyclerOscillator instance with Ehlers' Listing 4-2 defaults.
func NewDecyclerOscillatorDefault() (*DecyclerOscillator, error) {
	return NewDecyclerOscillator(DefaultParams())
}

// NewDecyclerOscillatorParams creates a DecyclerOscillator instance from supplied parameters.
func NewDecyclerOscillatorParams(params *Params) (*DecyclerOscillator, error) {
	return NewDecyclerOscillator(params)
}

// NewDecyclerOscillator creates a DecyclerOscillator instance using the supplied parameters.
func NewDecyclerOscillator(params *Params) (*DecyclerOscillator, error) {
	const invalid = "invalid decycler oscillator parameters"

	source := params
	if source == nil {
		source = DefaultParams()
	}

	if !isFiniteFloat(source.HighpassPeriod1) || source.HighpassPeriod1 < minPeriod {
		return nil, fmt.Errorf("%s: highpass_period1 must be a finite real >= 5", invalid)
	}
	if !isFiniteFloat(source.HighpassPeriod2) || source.HighpassPeriod2 < minPeriod {
		return nil, fmt.Errorf("%s: highpass_period2 must be a finite real >= 5", invalid)
	}

	hp1C0, hp1C1, hp1C2, err := twoPoleCoefficients(source.HighpassPeriod1)
	if err != nil {
		return nil, fmt.Errorf("%s: %w", invalid, err)
	}
	hp2C0, hp2C1, hp2C2, err := twoPoleCoefficients(source.HighpassPeriod2)
	if err != nil {
		return nil, fmt.Errorf("%s: %w", invalid, err)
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
	description := "Decycler Oscillator " + mnemonic

	instance := &DecyclerOscillator{
		params:       *source,
		hp1C0:        hp1C0,
		hp1C1:        hp1C1,
		hp1C2:        hp1C2,
		hp2C0:        hp2C0,
		hp2C1:        hp2C1,
		hp2C2:        hp2C2,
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
func (s *DecyclerOscillator) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()

	s.samplesSeen = 0
	s.previousClose = 0.0
	s.olderClose = 0.0
	s.hp1Lag1 = 0.0
	s.hp1Lag2 = 0.0
	s.hp2Lag1 = 0.0
	s.hp2Lag2 = 0.0
	s.internalValue = 0.0
	s.currentValue = math.NaN()
}

// HighpassPeriod1 returns the configured first high-pass cutoff period in bars.
func (s *DecyclerOscillator) HighpassPeriod1() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.params.HighpassPeriod1
}

// HighpassPeriod2 returns the configured second high-pass cutoff period in bars.
func (s *DecyclerOscillator) HighpassPeriod2() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.params.HighpassPeriod2
}

// WarmupBars returns the number of initial unprimed observations (2).
func (s *DecyclerOscillator) WarmupBars() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return primeCount - 1
}

// SamplesSeen returns the number of accepted finite observations processed so far.
func (s *DecyclerOscillator) SamplesSeen() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.samplesSeen
}

// Value returns the latest published Decycler Oscillator output (or NaN before priming).
func (s *DecyclerOscillator) Value() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.currentValue
}

// IsPrimed indicates whether the indicator has accumulated at least 3 valid observations.
func (s *DecyclerOscillator) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.samplesSeen >= primeCount
}

// State returns an immutable diagnostic snapshot of committed internal DecyclerOscillator state.
func (s *DecyclerOscillator) State() DecyclerOscillatorState {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return DecyclerOscillatorState{
		AcceptedSamples: s.samplesSeen,
		HighPass1:       s.hp1Lag1,
		HighPass2:       s.hp2Lag1,
		Value:           s.internalValue,
	}
}

// Metadata describes the output data of the indicator.
func (s *DecyclerOscillator) Metadata() core.Metadata {
	return core.BuildMetadata(
		core.DecyclerOscillator,
		s.LineIndicator.Mnemonic,
		s.LineIndicator.Description,
		[]core.OutputText{
			{Mnemonic: s.LineIndicator.Mnemonic, Description: s.LineIndicator.Description},
		},
	)
}

// TryUpdate feeds the next scalar sample and returns the oscillator value or an error on invalid/overflowing input.
func (s *DecyclerOscillator) TryUpdate(sample float64) (float64, error) {
	s.mu.Lock()
	defer s.mu.Unlock()

	if math.IsInf(sample, 0) {
		return math.NaN(), errors.New("input must be finite or NaN (missing sample)")
	}
	if math.IsNaN(sample) {
		return math.NaN(), nil
	}

	difference := sample - 2.0*s.previousClose + s.olderClose
	candidateHP1 := s.hp1C0*difference + s.hp1C1*s.hp1Lag1 - s.hp1C2*s.hp1Lag2
	candidateHP2 := s.hp2C0*difference + s.hp2C1*s.hp2Lag1 - s.hp2C2*s.hp2Lag2
	candidateValue := candidateHP2 - candidateHP1
	if !isFiniteFloat(difference) || !isFiniteFloat(candidateHP1) || !isFiniteFloat(candidateHP2) || !isFiniteFloat(candidateValue) {
		return math.NaN(), errors.New("indicator arithmetic overflowed")
	}

	s.olderClose = s.previousClose
	s.previousClose = sample
	s.hp1Lag2 = s.hp1Lag1
	s.hp1Lag1 = candidateHP1
	s.hp2Lag2 = s.hp2Lag1
	s.hp2Lag1 = candidateHP2
	s.internalValue = candidateValue
	s.samplesSeen++

	if s.samplesSeen >= primeCount {
		s.currentValue = candidateValue
		return candidateValue, nil
	}

	s.currentValue = math.NaN()
	return math.NaN(), nil
}

// Update feeds the next scalar sample and returns the oscillator value, panicking on non-NaN invalid/overflowing input.
func (s *DecyclerOscillator) Update(sample float64) float64 {
	computed, err := s.TryUpdate(sample)
	if err != nil {
		panic(err)
	}
	return computed
}
