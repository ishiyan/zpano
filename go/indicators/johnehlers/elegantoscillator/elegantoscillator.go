// Package elegantoscillator implements John F. Ehlers' Elegant Oscillator indicator
// (Technical Analysis of Stocks & Commodities, February 2022).
package elegantoscillator

import (
	"errors"
	"fmt"
	"math"
	"sync"

	"zpano/entities"
	"zpano/indicators/core"
)

const (
	minBandEdge   = 1.0
	derivativeLag = 2
	rmsLength     = 50
	warmupBars    = 51
)

func isFiniteFloat(number float64) bool {
	return !math.IsNaN(number) && !math.IsInf(number, 0)
}

// ElegantOscillatorState holds an immutable diagnostic snapshot of committed internal state.
type ElegantOscillatorState struct {
	AcceptedSamples      int
	Price1               float64
	Price2               float64
	RmsCount             int
	RmsNext              int
	Squares              [rmsLength]float64
	Ifish1               float64
	Ss1                  float64
	Ss2                  float64
	Derivative           float64
	Rms                  float64
	NormalizedDerivative float64
	InverseFisher        float64
	SuperSmoother        float64
}

// ElegantOscillator implements Ehlers' Elegant Oscillator (ELOSC).
type ElegantOscillator struct {
	mu sync.RWMutex
	core.LineIndicator

	params Params
	c1     float64
	c2     float64
	c3     float64

	samplesSeen          int
	price1               float64
	price2               float64
	squares              [rmsLength]float64
	rmsCount             int
	rmsNext              int
	ifish1               float64
	ss1                  float64
	ss2                  float64
	derivative           float64
	rms                  float64
	normalizedDerivative float64
	inverseFisher        float64
	superSmoother        float64
	currentValue         float64
}

// NewElegantOscillatorDefault creates an ElegantOscillator instance with Ehlers' February 2022 defaults.
func NewElegantOscillatorDefault() (*ElegantOscillator, error) {
	return NewElegantOscillator(DefaultParams())
}

// NewElegantOscillatorParams creates an ElegantOscillator instance from supplied parameters.
func NewElegantOscillatorParams(params *Params) (*ElegantOscillator, error) {
	return NewElegantOscillator(params)
}

// NewElegantOscillator creates an ElegantOscillator instance using the supplied parameters.
func NewElegantOscillator(params *Params) (*ElegantOscillator, error) {
	const invalid = "invalid elegant oscillator parameters"

	source := params
	if source == nil {
		source = DefaultParams()
	}

	if !isFiniteFloat(source.BandEdge) || source.BandEdge < minBandEdge {
		return nil, fmt.Errorf("%s: bandEdge must be a finite real >= 1", invalid)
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
	description := "Elegant Oscillator " + mnemonic

	instance := &ElegantOscillator{
		params:       *source,
		c1:           c1,
		c2:           c2,
		c3:           c3,
		derivative:   math.NaN(),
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
func (s *ElegantOscillator) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()

	s.samplesSeen = 0
	s.price1 = 0.0
	s.price2 = 0.0
	s.squares = [rmsLength]float64{}
	s.rmsCount = 0
	s.rmsNext = 0
	s.ifish1 = 0.0
	s.ss1 = 0.0
	s.ss2 = 0.0
	s.derivative = math.NaN()
	s.rms = math.NaN()
	s.normalizedDerivative = 0.0
	s.inverseFisher = 0.0
	s.superSmoother = 0.0
	s.currentValue = math.NaN()
}

// BandEdge returns the configured SuperSmoother critical period in bars.
func (s *ElegantOscillator) BandEdge() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.params.BandEdge
}

// WarmupBars returns the number of initial unprimed NaN observations (51).
func (s *ElegantOscillator) WarmupBars() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return warmupBars
}

// SamplesSeen returns the number of accepted finite observations processed so far.
func (s *ElegantOscillator) SamplesSeen() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.samplesSeen
}

// Value returns the latest published Elegant Oscillator output (or NaN while unprimed).
func (s *ElegantOscillator) Value() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.currentValue
}

// IsPrimed indicates whether the indicator has accumulated at least 52 valid observations.
func (s *ElegantOscillator) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.samplesSeen > warmupBars
}

// State returns an immutable diagnostic snapshot of committed internal state.
func (s *ElegantOscillator) State() ElegantOscillatorState {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return ElegantOscillatorState{
		AcceptedSamples:      s.samplesSeen,
		Price1:               s.price1,
		Price2:               s.price2,
		RmsCount:             s.rmsCount,
		RmsNext:              s.rmsNext,
		Squares:              s.squares,
		Ifish1:               s.ifish1,
		Ss1:                  s.ss1,
		Ss2:                  s.ss2,
		Derivative:           s.derivative,
		Rms:                  s.rms,
		NormalizedDerivative: s.normalizedDerivative,
		InverseFisher:        s.inverseFisher,
		SuperSmoother:        s.superSmoother,
	}
}

// Metadata describes the output data of the indicator.
func (s *ElegantOscillator) Metadata() core.Metadata {
	return core.BuildMetadata(
		core.ElegantOscillator,
		s.LineIndicator.Mnemonic,
		s.LineIndicator.Description,
		[]core.OutputText{
			{Mnemonic: s.LineIndicator.Mnemonic, Description: s.LineIndicator.Description},
		},
	)
}

// TryUpdate feeds the next scalar sample and returns the oscillator value or an error on invalid/overflowing input.
func (s *ElegantOscillator) TryUpdate(sample float64) (float64, error) {
	s.mu.Lock()
	defer s.mu.Unlock()

	if math.IsInf(sample, 0) {
		return math.NaN(), errors.New("sample must be finite or NaN (missing sample)")
	}
	if math.IsNaN(sample) {
		return math.NaN(), nil
	}

	derivative := math.NaN()
	rms := math.NaN()
	normalizedDerivative := 0.0
	inverseFisher := 0.0
	hasDerivative := s.samplesSeen >= derivativeLag
	square := 0.0
	writeIndex := s.rmsNext
	updatedRmsCount := s.rmsCount
	updatedRmsNext := s.rmsNext

	if hasDerivative {
		derivative = sample - s.price2
		if !isFiniteFloat(derivative) {
			return math.NaN(), errors.New("two-bar price difference must be finite")
		}
		square = derivative * derivative
		if !isFiniteFloat(square) {
			return math.NaN(), errors.New("squared price difference must be finite")
		}

		if s.rmsCount >= rmsLength {
			updatedRmsCount = rmsLength
		} else {
			updatedRmsCount = s.rmsCount + 1
		}
		updatedRmsNext = (writeIndex + 1) % rmsLength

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
				rms = math.Sqrt(sumSquares / float64(rmsLength))
			} else {
				rms = 0.0
			}

			if rms != 0.0 {
				normalizedDerivative = derivative / rms
				if !isFiniteFloat(normalizedDerivative) {
					return math.NaN(), errors.New("normalized derivative must be finite")
				}
			}

			exponential := math.Exp(2.0 * normalizedDerivative)
			if !isFiniteFloat(exponential) {
				return math.NaN(), errors.New("inverse Fisher exponential must be finite")
			}
			inverseFisher = (exponential - 1.0) / (exponential + 1.0)
			if !isFiniteFloat(inverseFisher) {
				return math.NaN(), errors.New("inverse Fisher value must be finite")
			}
		}
	}

	var superSmoother float64
	if s.samplesSeen >= derivativeLag {
		ifishSum := inverseFisher + s.ifish1
		if !isFiniteFloat(ifishSum) {
			return math.NaN(), errors.New("inverse Fisher sum must be finite")
		}
		superSmoother = s.c1*ifishSum/2.0 + s.c2*s.ss1 + s.c3*s.ss2
		if !isFiniteFloat(superSmoother) {
			return math.NaN(), errors.New("SuperSmoother output must be finite")
		}
	}

	if hasDerivative {
		s.squares[writeIndex] = square
		s.rmsCount = updatedRmsCount
		s.rmsNext = updatedRmsNext
	}
	s.price2 = s.price1
	s.price1 = sample
	s.ifish1 = inverseFisher
	s.ss2 = s.ss1
	s.ss1 = superSmoother
	s.samplesSeen++
	s.derivative = derivative
	s.rms = rms
	s.normalizedDerivative = normalizedDerivative
	s.inverseFisher = inverseFisher
	s.superSmoother = superSmoother

	published := math.NaN()
	if s.samplesSeen > warmupBars {
		published = superSmoother
	}
	s.currentValue = published

	return published, nil
}

// Update feeds the next scalar sample and returns the oscillator value, panicking on non-NaN invalid/overflowing input.
func (s *ElegantOscillator) Update(sample float64) float64 {
	computed, err := s.TryUpdate(sample)
	if err != nil {
		panic(err)
	}
	return computed
}
