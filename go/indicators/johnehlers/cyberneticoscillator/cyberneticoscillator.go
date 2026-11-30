// Package cyberneticoscillator implements John F. Ehlers' Cybernetic Oscillator indicator
// (Technical Analysis of Stocks & Commodities, June 2025).
package cyberneticoscillator

import (
	"errors"
	"fmt"
	"math"
	"sync"

	"zpano/entities"
	"zpano/indicators/core"
)

const (
	minPeriod   = 1.0
	startupBars = 3
	rmsLength   = 100
	warmupBars  = 99
)

func isFiniteFloat(number float64) bool {
	return !math.IsNaN(number) && !math.IsInf(number, 0)
}

func filterCoefficients(period float64, isHighpass bool) (float64, float64, float64, bool) {
	angle := math.Sqrt(2.0) * math.Pi / period
	attenuation := math.Exp(-angle)
	coeff2 := 2.0 * attenuation * math.Cos(angle)
	coeff3 := -attenuation * attenuation
	var coeff1 float64
	if isHighpass {
		coeff1 = (1.0 + coeff2 - coeff3) / 4.0
	} else {
		coeff1 = 1.0 - coeff2 - coeff3
	}
	finite := isFiniteFloat(coeff1) && isFiniteFloat(coeff2) && isFiniteFloat(coeff3)
	return coeff1, coeff2, coeff3, finite
}

// CyberneticOscillatorState holds an immutable diagnostic snapshot of committed internal state.
type CyberneticOscillatorState struct {
	AcceptedSamples int
	Price1          float64
	Price2          float64
	Hp1             float64
	Hp2             float64
	Lp1             float64
	Lp2             float64
	RmsCount        int
	RmsNext         int
	Squares         [rmsLength]float64
	RmsState        float64
	OutputState     float64
	Highpass        float64
	Smoothed        float64
	Rms             float64
}

// CyberneticOscillator implements Ehlers' Cybernetic Oscillator (CYOSC).
type CyberneticOscillator struct {
	mu sync.RWMutex
	core.LineIndicator

	params   Params
	hpCoeff1 float64
	hpCoeff2 float64
	hpCoeff3 float64
	lpCoeff1 float64
	lpCoeff2 float64
	lpCoeff3 float64

	samplesSeen  int
	price1       float64
	price2       float64
	hp1          float64
	hp2          float64
	lp1          float64
	lp2          float64
	squares      [rmsLength]float64
	rmsCount     int
	rmsNext      int
	rmsState     float64
	outputState  float64
	highpass     float64
	smoothed     float64
	rms          float64
	currentValue float64
}

// NewCyberneticOscillatorDefault creates a CyberneticOscillator instance with Ehlers' June 2025 defaults.
func NewCyberneticOscillatorDefault() (*CyberneticOscillator, error) {
	return NewCyberneticOscillator(DefaultParams())
}

// NewCyberneticOscillatorParams creates a CyberneticOscillator instance from supplied parameters.
func NewCyberneticOscillatorParams(params *Params) (*CyberneticOscillator, error) {
	return NewCyberneticOscillator(params)
}

// NewCyberneticOscillator creates a CyberneticOscillator instance using the supplied parameters.
func NewCyberneticOscillator(params *Params) (*CyberneticOscillator, error) {
	const invalid = "invalid cybernetic oscillator parameters"

	source := params
	if source == nil {
		source = DefaultParams()
	}

	if !isFiniteFloat(source.HighpassLength) || source.HighpassLength < minPeriod {
		return nil, fmt.Errorf("%s: highpassLength must be a finite real >= 1", invalid)
	}
	if !isFiniteFloat(source.LowpassLength) || source.LowpassLength < minPeriod {
		return nil, fmt.Errorf("%s: lowpassLength must be a finite real >= 1", invalid)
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

	hpCoeff1, hpCoeff2, hpCoeff3, hpFinite := filterCoefficients(source.HighpassLength, true)
	if !hpFinite {
		return nil, fmt.Errorf("%s: highpassLength must yield finite filter coefficients", invalid)
	}
	lpCoeff1, lpCoeff2, lpCoeff3, lpFinite := filterCoefficients(source.LowpassLength, false)
	if !lpFinite {
		return nil, fmt.Errorf("%s: lowpassLength must yield finite filter coefficients", invalid)
	}

	mnemonic := source.Mnemonic()
	description := "Cybernetic Oscillator " + mnemonic

	instance := &CyberneticOscillator{
		params:       *source,
		hpCoeff1:     hpCoeff1,
		hpCoeff2:     hpCoeff2,
		hpCoeff3:     hpCoeff3,
		lpCoeff1:     lpCoeff1,
		lpCoeff2:     lpCoeff2,
		lpCoeff3:     lpCoeff3,
		rms:          math.NaN(),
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
func (s *CyberneticOscillator) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()

	s.samplesSeen = 0
	s.price1 = 0.0
	s.price2 = 0.0
	s.hp1 = 0.0
	s.hp2 = 0.0
	s.lp1 = 0.0
	s.lp2 = 0.0
	s.squares = [rmsLength]float64{}
	s.rmsCount = 0
	s.rmsNext = 0
	s.rmsState = 0.0
	s.outputState = 0.0
	s.highpass = 0.0
	s.smoothed = 0.0
	s.rms = math.NaN()
	s.currentValue = math.NaN()
}

// HighpassLength returns the configured HighPass critical period in bars.
func (s *CyberneticOscillator) HighpassLength() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.params.HighpassLength
}

// LowpassLength returns the configured SuperSmoother lowpass critical period in bars.
func (s *CyberneticOscillator) LowpassLength() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.params.LowpassLength
}

// WarmupBars returns the number of initial unprimed NaN observations (99).
func (s *CyberneticOscillator) WarmupBars() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return warmupBars
}

// SamplesSeen returns the number of accepted finite observations processed so far.
func (s *CyberneticOscillator) SamplesSeen() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.samplesSeen
}

// Value returns the latest published Cybernetic Oscillator output (or NaN while unprimed).
func (s *CyberneticOscillator) Value() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.currentValue
}

// Highpass returns the latest HighPass filter output in price units.
func (s *CyberneticOscillator) Highpass() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.highpass
}

// Smoothed returns the latest bandpass SuperSmoother output in price units.
func (s *CyberneticOscillator) Smoothed() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.smoothed
}

// Rms returns the latest 100-bar RMS of the smoothed bandpass series (or NaN while unprimed).
func (s *CyberneticOscillator) Rms() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.rms
}

// IsPrimed indicates whether the indicator has accumulated at least 100 valid observations.
func (s *CyberneticOscillator) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.samplesSeen > warmupBars
}

// State returns an immutable diagnostic snapshot of committed internal state.
func (s *CyberneticOscillator) State() CyberneticOscillatorState {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return CyberneticOscillatorState{
		AcceptedSamples: s.samplesSeen,
		Price1:          s.price1,
		Price2:          s.price2,
		Hp1:             s.hp1,
		Hp2:             s.hp2,
		Lp1:             s.lp1,
		Lp2:             s.lp2,
		RmsCount:        s.rmsCount,
		RmsNext:         s.rmsNext,
		Squares:         s.squares,
		RmsState:        s.rmsState,
		OutputState:     s.outputState,
		Highpass:        s.highpass,
		Smoothed:        s.smoothed,
		Rms:             s.rms,
	}
}

// Metadata describes the output data of the indicator.
func (s *CyberneticOscillator) Metadata() core.Metadata {
	return core.BuildMetadata(
		core.CyberneticOscillator,
		s.LineIndicator.Mnemonic,
		s.LineIndicator.Description,
		[]core.OutputText{
			{Mnemonic: s.LineIndicator.Mnemonic, Description: s.LineIndicator.Description},
		},
	)
}

// TryUpdate feeds the next scalar sample and returns the oscillator value or an error on invalid/overflowing input.
func (s *CyberneticOscillator) TryUpdate(sample float64) (float64, error) {
	s.mu.Lock()
	defer s.mu.Unlock()

	if math.IsInf(sample, 0) {
		return math.NaN(), errors.New("sample must be finite or NaN (missing sample)")
	}
	if math.IsNaN(sample) {
		return math.NaN(), nil
	}

	var highpassOutput float64
	if s.samplesSeen >= startupBars {
		secondDifference := sample - 2.0*s.price1 + s.price2
		if !isFiniteFloat(secondDifference) {
			return math.NaN(), errors.New("highpass price difference must be finite")
		}
		highpassOutput = s.hpCoeff1*secondDifference + s.hpCoeff2*s.hp1 + s.hpCoeff3*s.hp2
		if !isFiniteFloat(highpassOutput) {
			return math.NaN(), errors.New("highpass output must be finite")
		}
	}

	var lowpassOutput float64
	if s.samplesSeen < startupBars {
		lowpassOutput = highpassOutput
	} else {
		highpassSum := highpassOutput + s.hp1
		if !isFiniteFloat(highpassSum) {
			return math.NaN(), errors.New("SuperSmoother input sum must be finite")
		}
		lowpassOutput = s.lpCoeff1*highpassSum/2.0 + s.lpCoeff2*s.lp1 + s.lpCoeff3*s.lp2
		if !isFiniteFloat(lowpassOutput) {
			return math.NaN(), errors.New("SuperSmoother output must be finite")
		}
	}

	square := lowpassOutput * lowpassOutput
	if !isFiniteFloat(square) {
		return math.NaN(), errors.New("squared SuperSmoother output must be finite")
	}

	writeIndex := s.rmsNext
	var updatedRmsCount int
	if s.rmsCount >= rmsLength {
		updatedRmsCount = rmsLength
	} else {
		updatedRmsCount = s.rmsCount + 1
	}
	updatedRmsNext := (writeIndex + 1) % rmsLength

	nextRmsState := s.rmsState
	nextOutputState := s.outputState
	rmsOutput := math.NaN()
	published := math.NaN()

	if updatedRmsCount == rmsLength {
		sumSquares := 0.0 + square
		for lag := 1; lag < rmsLength; lag++ {
			ringIndex := (writeIndex + rmsLength - lag) % rmsLength
			sumSquares = sumSquares + s.squares[ringIndex]
		}
		if !isFiniteFloat(sumSquares) {
			return math.NaN(), errors.New("RMS squared sum must be finite")
		}

		if sumSquares != 0.0 {
			nextRmsState = math.Sqrt(sumSquares / float64(rmsLength))
		}
		rmsOutput = nextRmsState

		if nextRmsState != 0.0 {
			nextOutputState = lowpassOutput / nextRmsState
			if !isFiniteFloat(nextOutputState) {
				return math.NaN(), errors.New("normalized Cybernetic Oscillator output must be finite")
			}
		}
		published = nextOutputState
	}

	s.squares[writeIndex] = square
	s.rmsCount = updatedRmsCount
	s.rmsNext = updatedRmsNext
	s.rmsState = nextRmsState
	s.outputState = nextOutputState
	s.price2 = s.price1
	s.price1 = sample
	s.hp2 = s.hp1
	s.hp1 = highpassOutput
	s.lp2 = s.lp1
	s.lp1 = lowpassOutput
	s.samplesSeen++
	s.highpass = highpassOutput
	s.smoothed = lowpassOutput
	s.rms = rmsOutput
	s.currentValue = published

	return published, nil
}

// Update feeds the next scalar sample and returns the oscillator value, panicking on non-NaN invalid/overflowing input.
func (s *CyberneticOscillator) Update(sample float64) float64 {
	computed, err := s.TryUpdate(sample)
	if err != nil {
		panic(err)
	}
	return computed
}
