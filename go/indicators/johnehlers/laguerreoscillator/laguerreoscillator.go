// Package laguerreoscillator implements John F. Ehlers' Laguerre Oscillator indicator
// (Technical Analysis of Stocks & Commodities, July 2025).
package laguerreoscillator

import (
	"errors"
	"fmt"
	"math"
	"sync"

	"zpano/entities"
	"zpano/indicators/core"
)

const (
	minLength        = 1.0
	passthroughCount = 3
	rmsLength        = 100
	warmupBars       = rmsLength - 1
)

func isFiniteFloat(number float64) bool {
	return !math.IsNaN(number) && !math.IsInf(number, 0)
}

func ultimateSmootherCoefficients(period float64) (float64, float64, float64, bool) {
	angle := math.Sqrt(2.0) * math.Pi / period
	attenuation := math.Exp(-angle)
	coeff2 := 2.0 * attenuation * math.Cos(angle)
	coeff3 := -attenuation * attenuation
	coeff1 := (1.0 + coeff2 - coeff3) / 4.0
	finite := isFiniteFloat(coeff1) && isFiniteFloat(coeff2) && isFiniteFloat(coeff3)
	return coeff1, coeff2, coeff3, finite
}

// LaguerreOscillatorState holds an immutable diagnostic snapshot of committed internal state.
type LaguerreOscillatorState struct {
	AcceptedSamples int
	Price1          float64
	Price2          float64
	Output1         float64
	Output2         float64
	L0              float64
	L1              float64
	Signal          float64
	RmsCount        int
	RmsNext         int
	Squares         [rmsLength]float64
	RmsState        float64
	OutputState     float64
	Rms             float64
}

// LaguerreOscillator implements Ehlers' July 2025 Laguerre Oscillator (LGOSC).
type LaguerreOscillator struct {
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
	l0           float64
	l1           float64
	signal       float64
	squares      [rmsLength]float64
	rmsCount     int
	rmsNext      int
	rmsState     float64
	outputState  float64
	rms          float64
	currentValue float64
}

// NewLaguerreOscillatorDefault creates a LaguerreOscillator instance with Ehlers' July 2025 defaults.
func NewLaguerreOscillatorDefault() (*LaguerreOscillator, error) {
	return NewLaguerreOscillator(DefaultParams())
}

// NewLaguerreOscillatorParams creates a LaguerreOscillator instance from supplied parameters.
func NewLaguerreOscillatorParams(params *Params) (*LaguerreOscillator, error) {
	return NewLaguerreOscillator(params)
}

// NewLaguerreOscillator creates a LaguerreOscillator instance using the supplied parameters.
func NewLaguerreOscillator(params *Params) (*LaguerreOscillator, error) {
	const invalid = "invalid laguerre oscillator parameters"

	source := params
	if source == nil {
		source = DefaultParams()
	}

	if !isFiniteFloat(source.Length) || source.Length < minLength {
		return nil, fmt.Errorf("%s: length must be a finite real >= 1", invalid)
	}
	if !isFiniteFloat(source.Gamma) || source.Gamma < 0.0 || source.Gamma >= 1.0 {
		return nil, fmt.Errorf("%s: gamma must be a finite real in [0, 1)", invalid)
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

	coeff1, coeff2, coeff3, coeffsFinite := ultimateSmootherCoefficients(source.Length)
	if !coeffsFinite {
		return nil, fmt.Errorf("%s: length must yield finite Ultimate Smoother coefficients", invalid)
	}

	mnemonic := source.Mnemonic()
	description := "Laguerre Oscillator " + mnemonic

	instance := &LaguerreOscillator{
		params:       *source,
		c1:           coeff1,
		c2:           coeff2,
		c3:           coeff3,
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
func (s *LaguerreOscillator) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()

	s.samplesSeen = 0
	s.price1 = 0.0
	s.price2 = 0.0
	s.output1 = 0.0
	s.output2 = 0.0
	s.l0 = 0.0
	s.l1 = 0.0
	s.signal = 0.0
	s.squares = [rmsLength]float64{}
	s.rmsCount = 0
	s.rmsNext = 0
	s.rmsState = 0.0
	s.outputState = 0.0
	s.rms = math.NaN()
	s.currentValue = math.NaN()
}

// Length returns the configured Ultimate Smoother critical period in bars.
func (s *LaguerreOscillator) Length() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.params.Length
}

// Gamma returns the configured Laguerre allpass stage coefficient.
func (s *LaguerreOscillator) Gamma() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.params.Gamma
}

// WarmupBars returns the number of initial unprimed NaN observations (99).
func (s *LaguerreOscillator) WarmupBars() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return warmupBars
}

// SamplesSeen returns the number of accepted finite observations processed so far.
func (s *LaguerreOscillator) SamplesSeen() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.samplesSeen
}

// Value returns the latest published Laguerre Oscillator output (or NaN while unprimed).
func (s *LaguerreOscillator) Value() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.currentValue
}

// L0 returns the latest Ultimate Smoother stage output in price units.
func (s *LaguerreOscillator) L0() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.l0
}

// L1 returns the latest first-order Laguerre allpass stage output in price units.
func (s *LaguerreOscillator) L1() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.l1
}

// Signal returns the latest unnormalized L0 - L1 difference in price units.
func (s *LaguerreOscillator) Signal() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.signal
}

// Rms returns the latest 100-bar RMS of L0 - L1 (or NaN while unprimed).
func (s *LaguerreOscillator) Rms() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.rms
}

// IsPrimed indicates whether the indicator has accumulated at least 100 valid observations.
func (s *LaguerreOscillator) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.samplesSeen > warmupBars
}

// State returns an immutable diagnostic snapshot of committed internal state.
func (s *LaguerreOscillator) State() LaguerreOscillatorState {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return LaguerreOscillatorState{
		AcceptedSamples: s.samplesSeen,
		Price1:          s.price1,
		Price2:          s.price2,
		Output1:         s.output1,
		Output2:         s.output2,
		L0:              s.l0,
		L1:              s.l1,
		Signal:          s.signal,
		RmsCount:        s.rmsCount,
		RmsNext:         s.rmsNext,
		Squares:         s.squares,
		RmsState:        s.rmsState,
		OutputState:     s.outputState,
		Rms:             s.rms,
	}
}

// Metadata describes the output data of the indicator.
func (s *LaguerreOscillator) Metadata() core.Metadata {
	return core.BuildMetadata(
		core.LaguerreOscillator,
		s.LineIndicator.Mnemonic,
		s.LineIndicator.Description,
		[]core.OutputText{
			{Mnemonic: s.LineIndicator.Mnemonic, Description: s.LineIndicator.Description},
		},
	)
}

// TryUpdate feeds the next scalar sample and returns the oscillator value or an error on invalid/overflowing input.
func (s *LaguerreOscillator) TryUpdate(sample float64) (float64, error) {
	s.mu.Lock()
	defer s.mu.Unlock()

	if math.IsInf(sample, 0) {
		return math.NaN(), errors.New("sample must be finite or NaN (missing sample)")
	}
	if math.IsNaN(sample) {
		return math.NaN(), nil
	}

	var nextL0 float64
	if s.samplesSeen < passthroughCount {
		nextL0 = sample
	} else {
		term1 := float64(float64(1.0-s.c1) * sample)
		term2 := float64(float64(float64(2.0*s.c1)-s.c2) * s.price1)
		term3 := float64(float64(s.c1+s.c3) * s.price2)
		term4 := float64(s.c2 * s.output1)
		term5 := float64(s.c3 * s.output2)
		nextL0 = float64(float64(float64(float64(term1+term2)-term3)+term4) + term5)
		if !isFiniteFloat(nextL0) {
			return math.NaN(), errors.New("Ultimate Smoother output must be finite")
		}
	}

	gamma := s.params.Gamma
	nextL1 := float64(float64(float64(-gamma*nextL0)+s.l0) + float64(gamma*s.l1))
	if !isFiniteFloat(nextL1) {
		return math.NaN(), errors.New("Laguerre allpass stage output must be finite")
	}

	nextSignal := float64(nextL0 - nextL1)
	if !isFiniteFloat(nextSignal) {
		return math.NaN(), errors.New("Laguerre oscillator difference must be finite")
	}

	square := float64(nextSignal * nextSignal)
	if !isFiniteFloat(square) {
		return math.NaN(), errors.New("squared Laguerre oscillator difference must be finite")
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
			sumSquares = float64(sumSquares + s.squares[ringIndex])
		}
		if !isFiniteFloat(sumSquares) {
			return math.NaN(), errors.New("RMS squared sum must be finite")
		}

		if sumSquares != 0.0 {
			nextRmsState = math.Sqrt(sumSquares / float64(rmsLength))
		}
		rmsOutput = nextRmsState

		if nextRmsState != 0.0 {
			candidateOutput := float64(nextSignal / nextRmsState)
			if !isFiniteFloat(candidateOutput) {
				return math.NaN(), errors.New("normalized Laguerre Oscillator output must be finite")
			}
			nextOutputState = candidateOutput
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
	s.output2 = s.output1
	s.output1 = nextL0
	s.l0 = nextL0
	s.l1 = nextL1
	s.signal = nextSignal
	s.rms = rmsOutput
	s.currentValue = published
	s.samplesSeen++

	return published, nil
}

// Update feeds the next scalar sample and returns the oscillator value, panicking on non-NaN invalid/overflowing input.
func (s *LaguerreOscillator) Update(sample float64) float64 {
	computed, err := s.TryUpdate(sample)
	if err != nil {
		panic(err)
	}
	return computed
}
