// Package deviationscaledoscillator implements John F. Ehlers'
// Deviation-Scaled Oscillator (DSOSC) indicator (TASC October 2018).
package deviationscaledoscillator

import (
	"errors"
	"fmt"
	"math"
	"sync"

	"zpano/entities"
	"zpano/indicators/core"
)

const sqrtTwo = math.Sqrt2

func isFiniteFloat(number float64) bool {
	return !math.IsNaN(number) && !math.IsInf(number, 0)
}

func superSmootherCoefficients(period int) (float64, float64, float64, error) {
	realPeriod := float64(period)
	angle := sqrtTwo * math.Pi / (0.5 * realPeriod)
	a1 := math.Exp(-angle)
	c2 := 2.0 * a1 * math.Cos(angle)
	c3 := -a1 * a1
	c1 := 1.0 - c2 - c3
	if !(a1 > 0.0 && a1 < 1.0 && c1 > 0.0 && isFiniteFloat(c1) && isFiniteFloat(c2) && isFiniteFloat(c3)) {
		return 0.0, 0.0, 0.0, errors.New("period must yield representable stable coefficients")
	}
	return c1, c2, c3, nil
}

// DeviationScaledOscillatorState holds an immutable diagnostic snapshot of committed DSOSC state.
type DeviationScaledOscillatorState struct {
	Zeros          float64
	Filtered       float64
	RMS            float64
	ScaledFiltered float64
	Oscillator     float64
}

func emptyState() DeviationScaledOscillatorState {
	nan := math.NaN()
	return DeviationScaledOscillatorState{
		Zeros:          nan,
		Filtered:       nan,
		RMS:            nan,
		ScaledFiltered: nan,
		Oscillator:     nan,
	}
}

// DeviationScaledOscillator implements Ehlers' Deviation-Scaled Oscillator (DSOSC).
type DeviationScaledOscillator struct {
	mu sync.RWMutex
	core.LineIndicator

	params Params
	c1     float64
	c2     float64
	c3     float64

	filterRing      []float64
	filterHead      int
	filterCount     int
	samplesSeen     int
	previousPrice   float64
	twoBarsAgoPrice float64
	zeros1          float64
	filt1           float64
	filt2           float64
	scaled          float64
	currentValue    float64
	stateSnapshot   DeviationScaledOscillatorState
}

// NewDeviationScaledOscillatorDefault creates an instance with Ehlers' October 2018 defaults (Period: 40).
func NewDeviationScaledOscillatorDefault() (*DeviationScaledOscillator, error) {
	return NewDeviationScaledOscillator(DefaultParams())
}

// NewDeviationScaledOscillatorParams creates an instance from supplied parameters.
func NewDeviationScaledOscillatorParams(params *Params) (*DeviationScaledOscillator, error) {
	return NewDeviationScaledOscillator(params)
}

// NewDeviationScaledOscillator creates an instance using the supplied parameters.
func NewDeviationScaledOscillator(params *Params) (*DeviationScaledOscillator, error) {
	const invalid = "invalid deviation scaled oscillator parameters"

	source := params
	if source == nil {
		return nil, fmt.Errorf("%s: params cannot be nil", invalid)
	}
	if source.Period < 1 {
		return nil, fmt.Errorf("%s: period must be an integer of at least 1", invalid)
	}

	c1, c2, c3, err := superSmootherCoefficients(source.Period)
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
	description := "Deviation-Scaled Oscillator " + mnemonic

	instance := &DeviationScaledOscillator{
		params:        *source,
		c1:            c1,
		c2:            c2,
		c3:            c3,
		filterRing:    make([]float64, source.Period),
		currentValue:  math.NaN(),
		stateSnapshot: emptyState(),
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
func (s *DeviationScaledOscillator) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()

	clear(s.filterRing)
	s.filterHead = 0
	s.filterCount = 0
	s.samplesSeen = 0
	s.previousPrice = 0.0
	s.twoBarsAgoPrice = 0.0
	s.zeros1 = 0.0
	s.filt1 = 0.0
	s.filt2 = 0.0
	s.scaled = 0.0
	s.currentValue = math.NaN()
	s.stateSnapshot = emptyState()
}

// Period returns the configured integer RMS window and critical-period parameter.
func (s *DeviationScaledOscillator) Period() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.params.Period
}

// SmoothPeriod returns the exact fractional half-period (0.5 * Period) of the SuperSmoother stage.
func (s *DeviationScaledOscillator) SmoothPeriod() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return 0.5 * float64(s.params.Period)
}

// WarmupBars returns the number of leading unprimed observations (Period + 1).
func (s *DeviationScaledOscillator) WarmupBars() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.params.Period + 1
}

// SamplesSeen returns the count of accepted finite observations processed so far.
func (s *DeviationScaledOscillator) SamplesSeen() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.samplesSeen
}

// Value returns the latest published DSOSC output (or NaN before priming).
func (s *DeviationScaledOscillator) Value() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.currentValue
}

// IsPrimed indicates whether Period filtered values have filled the RMS window.
func (s *DeviationScaledOscillator) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.filterCount == s.params.Period
}

// State returns an immutable diagnostic snapshot of committed internal DSOSC state.
func (s *DeviationScaledOscillator) State() DeviationScaledOscillatorState {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.stateSnapshot
}

// Metadata describes the output data of the indicator.
func (s *DeviationScaledOscillator) Metadata() core.Metadata {
	return core.BuildMetadata(
		core.DeviationScaledOscillator,
		s.LineIndicator.Mnemonic,
		s.LineIndicator.Description,
		[]core.OutputText{
			{Mnemonic: s.LineIndicator.Mnemonic, Description: s.LineIndicator.Description},
		},
	)
}

// TryUpdate feeds the next scalar sample and returns the DSOSC value or an error on invalid/overflowing input.
func (s *DeviationScaledOscillator) TryUpdate(sample float64) (float64, error) {
	s.mu.Lock()
	defer s.mu.Unlock()

	if math.IsInf(sample, 0) {
		return math.NaN(), errors.New("sample must be finite or NaN (missing sample)")
	}
	if math.IsNaN(sample) {
		return math.NaN(), nil
	}

	if s.samplesSeen == 0 {
		s.previousPrice = sample
		s.samplesSeen = 1
		s.currentValue = math.NaN()
		return math.NaN(), nil
	}
	if s.samplesSeen == 1 {
		s.twoBarsAgoPrice = s.previousPrice
		s.previousPrice = sample
		s.samplesSeen = 2
		s.currentValue = math.NaN()
		return math.NaN(), nil
	}

	zeros := sample - s.twoBarsAgoPrice
	pair := zeros + s.zeros1
	if !isFiniteFloat(zeros) || !isFiniteFloat(pair) {
		return math.NaN(), errors.New("two-bar difference arithmetic must remain finite")
	}

	filtered := s.c1*pair/2.0 + s.c2*s.filt1 + s.c3*s.filt2
	if !isFiniteFloat(filtered) {
		return math.NaN(), errors.New("SuperSmoother arithmetic must remain finite")
	}

	period := s.params.Period
	realPeriod := float64(period)
	power := 0.0 + filtered*filtered
	if !isFiniteFloat(power) {
		return math.NaN(), errors.New("RMS square accumulation must remain finite")
	}

	priorCount := s.filterCount
	if priorCount > period-1 {
		priorCount = period - 1
	}
	cursor := s.filterHead
	for step := 0; step < priorCount; step++ {
		entry := s.filterRing[cursor]
		power = power + entry*entry
		if !isFiniteFloat(power) {
			return math.NaN(), errors.New("RMS square accumulation must remain finite")
		}
		if cursor == 0 {
			cursor = period - 1
		} else {
			cursor--
		}
	}

	rms := math.Sqrt(power / realPeriod)
	scaled := s.scaled
	if rms != 0.0 {
		scaled = filtered / rms
	}
	if !isFiniteFloat(scaled) {
		return math.NaN(), errors.New("normalized oscillator arithmetic must remain finite")
	}

	nextHead := 0
	if s.filterCount > 0 {
		nextHead = (s.filterHead + 1) % period
	}
	nextCount := s.filterCount
	if nextCount < period {
		nextCount++
	}
	publishedValue := math.NaN()
	if nextCount == period {
		publishedValue = scaled
	}

	s.filterRing[nextHead] = filtered
	s.filterHead = nextHead
	s.filterCount = nextCount
	s.twoBarsAgoPrice = s.previousPrice
	s.previousPrice = sample
	s.samplesSeen++
	s.zeros1 = zeros
	s.filt2 = s.filt1
	s.filt1 = filtered
	s.scaled = scaled
	s.currentValue = publishedValue
	s.stateSnapshot = DeviationScaledOscillatorState{
		Zeros:          zeros,
		Filtered:       filtered,
		RMS:            rms,
		ScaledFiltered: scaled,
		Oscillator:     publishedValue,
	}

	return publishedValue, nil
}

// Update feeds the next scalar sample and returns the DSOSC value, panicking on invalid/overflowing input.
func (s *DeviationScaledOscillator) Update(sample float64) float64 {
	computed, err := s.TryUpdate(sample)
	if err != nil {
		panic(err)
	}
	return computed
}
