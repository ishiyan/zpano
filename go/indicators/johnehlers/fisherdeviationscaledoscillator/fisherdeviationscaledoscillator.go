// Package fisherdeviationscaledoscillator implements John F. Ehlers'
// Fisher Deviation-Scaled Oscillator (FDSO) indicator (TASC October 2018).
package fisherdeviationscaledoscillator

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
	c3 := float64(-a1 * a1)
	c1 := 1.0 - c2 - c3
	if !(a1 > 0.0 && a1 < 1.0 && c1 > 0.0 && isFiniteFloat(c1) && isFiniteFloat(c2) && isFiniteFloat(c3)) {
		return 0.0, 0.0, 0.0, errors.New("period must yield representable stable coefficients")
	}
	return c1, c2, c3, nil
}

// FisherDeviationScaledOscillatorState holds an immutable diagnostic snapshot of committed FDSO state.
type FisherDeviationScaledOscillatorState struct {
	Zeros          float64
	Filtered       float64
	RMS            float64
	ScaledFiltered float64
	FisherFiltered float64
	FisherUpdated  bool
	Oscillator     float64
}

func emptyState() FisherDeviationScaledOscillatorState {
	nan := math.NaN()
	return FisherDeviationScaledOscillatorState{
		Zeros:          nan,
		Filtered:       nan,
		RMS:            nan,
		ScaledFiltered: nan,
		FisherFiltered: nan,
		Oscillator:     nan,
	}
}

// FisherDeviationScaledOscillator implements Ehlers' Fisher Deviation-Scaled Oscillator (FDSO).
type FisherDeviationScaledOscillator struct {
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
	fisher          float64
	stateSnapshot   FisherDeviationScaledOscillatorState
}

// NewFisherDeviationScaledOscillatorDefault creates an instance with Ehlers' October 2018 defaults (Period: 40).
func NewFisherDeviationScaledOscillatorDefault() (*FisherDeviationScaledOscillator, error) {
	return NewFisherDeviationScaledOscillator(DefaultParams())
}

// NewFisherDeviationScaledOscillator creates an instance using the supplied parameters.
func NewFisherDeviationScaledOscillator(params *Params) (*FisherDeviationScaledOscillator, error) {
	const invalid = "invalid fisher deviation scaled oscillator parameters"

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
	description := "Fisher Deviation-Scaled Oscillator (FDSO) " + mnemonic

	instance := &FisherDeviationScaledOscillator{
		params:        *source,
		c1:            c1,
		c2:            c2,
		c3:            c3,
		filterRing:    make([]float64, source.Period),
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
func (s *FisherDeviationScaledOscillator) Reset() {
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
	s.fisher = 0.0
	s.stateSnapshot = emptyState()
}

// Period returns the configured integer RMS window and critical-period parameter.
func (s *FisherDeviationScaledOscillator) Period() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.params.Period
}

// SmoothPeriod returns the exact fractional half-period (0.5 * Period) of the SuperSmoother stage.
func (s *FisherDeviationScaledOscillator) SmoothPeriod() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return 0.5 * float64(s.params.Period)
}

// WarmupBars returns the number of leading unprimed observations (Period + 1).
func (s *FisherDeviationScaledOscillator) WarmupBars() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.params.Period + 1
}

// SamplesSeen returns the count of accepted finite observations processed so far.
func (s *FisherDeviationScaledOscillator) SamplesSeen() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.samplesSeen
}

// Value returns the latest published FDSO output (or NaN before priming).
func (s *FisherDeviationScaledOscillator) Value() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.stateSnapshot.Oscillator
}

// IsPrimed indicates whether Period filtered values have filled the RMS window.
func (s *FisherDeviationScaledOscillator) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.filterCount == s.params.Period
}

// State returns an immutable diagnostic snapshot of committed internal FDSO state.
func (s *FisherDeviationScaledOscillator) State() FisherDeviationScaledOscillatorState {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.stateSnapshot
}

// Metadata describes the output data of the indicator.
func (s *FisherDeviationScaledOscillator) Metadata() core.Metadata {
	return core.BuildMetadata(
		core.FisherDeviationScaledOscillator,
		s.LineIndicator.Mnemonic,
		s.LineIndicator.Description,
		[]core.OutputText{
			{Mnemonic: s.LineIndicator.Mnemonic, Description: s.LineIndicator.Description},
		},
	)
}

// TryUpdate feeds the next scalar sample and returns the FDSO value or an error on invalid/overflowing input.
func (s *FisherDeviationScaledOscillator) TryUpdate(sample float64) (float64, error) {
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
		return math.NaN(), nil
	}
	if s.samplesSeen == 1 {
		s.twoBarsAgoPrice = s.previousPrice
		s.previousPrice = sample
		s.samplesSeen = 2
		return math.NaN(), nil
	}

	zeros := sample - s.twoBarsAgoPrice
	pair := zeros + s.zeros1
	if !isFiniteFloat(zeros) || !isFiniteFloat(pair) {
		return math.NaN(), errors.New("two-bar difference arithmetic must remain finite")
	}

	// Round each term before adding to preserve the source recurrence on FMA targets.
	filtered := float64(s.c1*pair/2.0) + float64(s.c2*s.filt1)
	filtered += float64(s.c3 * s.filt2)
	if !isFiniteFloat(filtered) {
		return math.NaN(), errors.New("SuperSmoother arithmetic must remain finite")
	}

	period := s.params.Period
	realPeriod := float64(period)
	sum := 0.0 + float64(filtered*filtered)
	if !isFiniteFloat(sum) {
		return math.NaN(), errors.New("RMS square accumulation must remain finite")
	}

	priorCount := s.filterCount
	if priorCount > period-1 {
		priorCount = period - 1
	}
	cursor := s.filterHead
	for step := 0; step < priorCount; step++ {
		entry := s.filterRing[cursor]
		sum += float64(entry * entry)
		if !isFiniteFloat(sum) {
			return math.NaN(), errors.New("RMS square accumulation must remain finite")
		}
		if cursor == 0 {
			cursor = period - 1
		} else {
			cursor--
		}
	}

	rms := math.Sqrt(sum / realPeriod)
	scaled := s.scaled
	if rms != 0.0 {
		scaled = filtered / rms
	}
	if !isFiniteFloat(scaled) {
		return math.NaN(), errors.New("normalized oscillator arithmetic must remain finite")
	}

	// The source holds the prior Fisher value at and beyond either endpoint.
	fisher := s.fisher
	fisherUpdated := math.Abs(scaled) < 2.0
	if fisherUpdated {
		halfScaled := scaled / 2.0
		fisher = 0.5 * math.Log((1.0+halfScaled)/(1.0-halfScaled))
		if !isFiniteFloat(fisher) {
			return math.NaN(), errors.New("Fisher transform arithmetic must remain finite")
		}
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
		publishedValue = fisher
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
	s.fisher = fisher
	s.stateSnapshot = FisherDeviationScaledOscillatorState{
		Zeros:          zeros,
		Filtered:       filtered,
		RMS:            rms,
		ScaledFiltered: scaled,
		FisherFiltered: fisher,
		FisherUpdated:  fisherUpdated,
		Oscillator:     publishedValue,
	}

	return publishedValue, nil
}

// Update feeds the next scalar sample and returns the FDSO value, panicking on invalid/overflowing input.
func (s *FisherDeviationScaledOscillator) Update(sample float64) float64 {
	computed, err := s.TryUpdate(sample)
	if err != nil {
		panic(err)
	}
	return computed
}
