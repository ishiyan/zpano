// Package ultimateoscillator implements John F. Ehlers' Ultimate Oscillator indicator
// (Technical Analysis of Stocks & Commodities, April 2025).
package ultimateoscillator

import (
	"errors"
	"fmt"
	"math"
	"sync"

	"zpano/entities"
	"zpano/indicators/core"
)

const (
	minBandEdge      = 1.0
	minBandwidth     = 1.4
	startupZeroCount = 3
	rmsLength        = 100
	warmupBarsCount  = rmsLength - 1
)

func isFiniteFloat(number float64) bool {
	return !math.IsNaN(number) && !math.IsInf(number, 0)
}

func highpassCoefficients(period float64) (float64, float64, float64) {
	angle := math.Sqrt(2.0) * math.Pi / period
	a1 := math.Exp(-angle)
	b1 := 2.0 * a1 * math.Cos(angle)
	c2 := b1
	c3 := -a1 * a1
	c1 := (1.0 + c2 - c3) / 4.0
	return c1, c2, c3
}

// UltimateOscillatorState holds an immutable diagnostic snapshot of committed internal state.
type UltimateOscillatorState struct {
	AcceptedSamples int
	Price1          float64
	Price2          float64
	LongOutput1     float64
	LongOutput2     float64
	ShortOutput1    float64
	ShortOutput2    float64
	RMSCount        int
	RMSNext         int
	LastRMS         float64
	LastOutput      float64
}

// UltimateOscillator implements Ehlers' RMS-normalized parallel high-pass Ultimate Oscillator (ULOSC).
type UltimateOscillator struct {
	mu sync.RWMutex
	core.LineIndicator

	params     Params
	longPeriod float64
	longC1     float64
	longC2     float64
	longC3     float64
	shortC1    float64
	shortC2    float64
	shortC3    float64

	samplesSeen  int
	price1       float64
	price2       float64
	longOutput1  float64
	longOutput2  float64
	shortOutput1 float64
	shortOutput2 float64
	rmsSquares   [rmsLength]float64
	rmsNext      int
	rmsCount     int
	lastRMS      float64
	lastOutput   float64
	currentValue float64
}

// NewUltimateOscillatorDefault creates an UltimateOscillator instance with Ehlers' April 2025 defaults.
func NewUltimateOscillatorDefault() (*UltimateOscillator, error) {
	return NewUltimateOscillator(DefaultParams())
}

// NewUltimateOscillatorParams creates an UltimateOscillator instance from supplied parameters.
func NewUltimateOscillatorParams(params *Params) (*UltimateOscillator, error) {
	return NewUltimateOscillator(params)
}

// NewUltimateOscillator creates an UltimateOscillator instance using the supplied parameters.
func NewUltimateOscillator(params *Params) (*UltimateOscillator, error) {
	const invalid = "invalid ultimate oscillator parameters"

	source := params
	if source == nil {
		source = DefaultParams()
	}

	if !isFiniteFloat(source.BandEdge) || source.BandEdge < minBandEdge {
		return nil, fmt.Errorf("%s: bandEdge must be a finite real >= 1", invalid)
	}
	if !isFiniteFloat(source.Bandwidth) || source.Bandwidth < minBandwidth {
		return nil, fmt.Errorf("%s: bandwidth must be a finite real >= 1.4", invalid)
	}
	longPeriod := source.Bandwidth * source.BandEdge
	if !isFiniteFloat(longPeriod) {
		return nil, fmt.Errorf("%s: bandwidth * bandEdge must be finite", invalid)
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

	longC1, longC2, longC3 := highpassCoefficients(longPeriod)
	shortC1, shortC2, shortC3 := highpassCoefficients(source.BandEdge)

	mnemonic := source.Mnemonic()
	description := "Ultimate Oscillator " + mnemonic

	instance := &UltimateOscillator{
		params:       *source,
		longPeriod:   longPeriod,
		longC1:       longC1,
		longC2:       longC2,
		longC3:       longC3,
		shortC1:      shortC1,
		shortC2:      shortC2,
		shortC3:      shortC3,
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
func (s *UltimateOscillator) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()

	s.samplesSeen = 0
	s.price1 = 0.0
	s.price2 = 0.0
	s.longOutput1 = 0.0
	s.longOutput2 = 0.0
	s.shortOutput1 = 0.0
	s.shortOutput2 = 0.0
	s.rmsSquares = [rmsLength]float64{}
	s.rmsNext = 0
	s.rmsCount = 0
	s.lastRMS = 0.0
	s.lastOutput = 0.0
	s.currentValue = math.NaN()
}

// BandEdge returns the configured short high-pass critical period in bars.
func (s *UltimateOscillator) BandEdge() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.params.BandEdge
}

// Bandwidth returns the configured period multiplier for the long high-pass filter.
func (s *UltimateOscillator) Bandwidth() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.params.Bandwidth
}

// LongPeriod returns Bandwidth * BandEdge.
func (s *UltimateOscillator) LongPeriod() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.longPeriod
}

// WarmupBars returns the number of initial unprimed NaN observations (99).
func (s *UltimateOscillator) WarmupBars() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return warmupBarsCount
}

// SamplesSeen returns the number of accepted finite observations processed so far.
func (s *UltimateOscillator) SamplesSeen() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.samplesSeen
}

// Value returns the latest published Ultimate Oscillator output (or NaN while unprimed).
func (s *UltimateOscillator) Value() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.currentValue
}

// IsPrimed indicates whether the 100-sample signal RMS window is complete.
func (s *UltimateOscillator) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.rmsCount == rmsLength
}

// State returns an immutable diagnostic snapshot of committed internal state.
func (s *UltimateOscillator) State() UltimateOscillatorState {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return UltimateOscillatorState{
		AcceptedSamples: s.samplesSeen,
		Price1:          s.price1,
		Price2:          s.price2,
		LongOutput1:     s.longOutput1,
		LongOutput2:     s.longOutput2,
		ShortOutput1:    s.shortOutput1,
		ShortOutput2:    s.shortOutput2,
		RMSCount:        s.rmsCount,
		RMSNext:         s.rmsNext,
		LastRMS:         s.lastRMS,
		LastOutput:      s.lastOutput,
	}
}

// Metadata describes the output data of the indicator.
func (s *UltimateOscillator) Metadata() core.Metadata {
	return core.BuildMetadata(
		core.UltimateOscillatorEhlers,
		s.LineIndicator.Mnemonic,
		s.LineIndicator.Description,
		[]core.OutputText{
			{Mnemonic: s.LineIndicator.Mnemonic, Description: s.LineIndicator.Description},
		},
	)
}

// TryUpdate feeds the next scalar sample and returns the oscillator value or an error on invalid/overflowing input.
func (s *UltimateOscillator) TryUpdate(sample float64) (float64, error) {
	s.mu.Lock()
	defer s.mu.Unlock()

	if math.IsInf(sample, 0) {
		return math.NaN(), errors.New("sample must be finite or NaN (missing sample)")
	}
	if math.IsNaN(sample) {
		return math.NaN(), nil
	}

	var hp1, hp2 float64
	if s.samplesSeen < startupZeroCount {
		hp1 = 0.0
		hp2 = 0.0
	} else {
		secondDifference := sample - 2.0*s.price1 + s.price2
		hp1 = s.longC1*secondDifference + s.longC2*s.longOutput1 + s.longC3*s.longOutput2
		hp2 = s.shortC1*secondDifference + s.shortC2*s.shortOutput1 + s.shortC3*s.shortOutput2
	}

	if !isFiniteFloat(hp1) || !isFiniteFloat(hp2) {
		return math.NaN(), errors.New("indicator high-pass arithmetic overflowed")
	}

	signal := hp1 - hp2
	if !isFiniteFloat(signal) {
		return math.NaN(), errors.New("indicator signal arithmetic overflowed")
	}

	square := signal * signal
	if !isFiniteFloat(square) {
		return math.NaN(), errors.New("indicator RMS square overflowed")
	}

	writeIndex := s.rmsNext
	nextRMSNext := (writeIndex + 1) % rmsLength
	nextRMSCount := s.rmsCount
	if nextRMSCount < rmsLength {
		nextRMSCount++
	}

	nextRMS := s.lastRMS
	nextOutput := s.lastOutput
	published := math.NaN()

	if nextRMSCount == rmsLength {
		total := 0.0 + square
		for lag := 1; lag < rmsLength; lag++ {
			ringIndex := (writeIndex + rmsLength - lag) % rmsLength
			total = total + s.rmsSquares[ringIndex]
		}
		if !isFiniteFloat(total) {
			return math.NaN(), errors.New("indicator RMS window sum overflowed")
		}
		if total != 0.0 {
			nextRMS = math.Sqrt(total / rmsLength)
		}
		if nextRMS != 0.0 {
			nextOutput = signal / nextRMS
		}
		if !isFiniteFloat(nextOutput) {
			return math.NaN(), errors.New("indicator normalized output overflowed")
		}
		published = nextOutput
	}

	s.rmsSquares[writeIndex] = square
	s.rmsNext = nextRMSNext
	s.rmsCount = nextRMSCount
	s.lastRMS = nextRMS
	s.lastOutput = nextOutput
	s.price2 = s.price1
	s.price1 = sample
	s.longOutput2 = s.longOutput1
	s.longOutput1 = hp1
	s.shortOutput2 = s.shortOutput1
	s.shortOutput1 = hp2
	s.samplesSeen++
	s.currentValue = published

	return published, nil
}

// Update feeds the next scalar sample and returns the oscillator value, panicking on non-NaN invalid/overflowing input.
func (s *UltimateOscillator) Update(sample float64) float64 {
	computed, err := s.TryUpdate(sample)
	if err != nil {
		panic(err)
	}
	return computed
}
