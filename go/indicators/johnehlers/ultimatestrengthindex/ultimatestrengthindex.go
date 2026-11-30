// Package ultimatestrengthindex implements John F. Ehlers' Ultimate Strength Index indicator
// (Technical Analysis of Stocks & Commodities, November 2024).
package ultimatestrengthindex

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
	preaverageLength = 4
	passthroughCount = 3
	minimumStrength  = 0.01
)

func isFiniteFloat(number float64) bool {
	return !math.IsNaN(number) && !math.IsInf(number, 0)
}

// UltimateStrengthIndexState holds an immutable diagnostic snapshot of committed internal state.
type UltimateStrengthIndexState struct {
	AcceptedSamples int
	PreviousClose   float64
	NextIndex       int
	UpHistory       [preaverageLength]float64
	DownHistory     [preaverageLength]float64
	UpInput1        float64
	UpInput2        float64
	UpOutput1       float64
	UpOutput2       float64
	DownInput1      float64
	DownInput2      float64
	DownOutput1     float64
	DownOutput2     float64
	LastOutput      float64
}

// UltimateStrengthIndex implements Ehlers' Ultimate Strength Index bounded oscillator (ULSI).
type UltimateStrengthIndex struct {
	mu sync.RWMutex
	core.LineIndicator

	params Params
	c1     float64
	c2     float64
	c3     float64

	samplesSeen   int
	previousClose float64
	nextIndex     int
	upHistory     [preaverageLength]float64
	downHistory   [preaverageLength]float64
	upInput1      float64
	upInput2      float64
	upOutput1     float64
	upOutput2     float64
	downInput1    float64
	downInput2    float64
	downOutput1   float64
	downOutput2   float64
	lastOutput    float64
	currentValue  float64
}

// NewUltimateStrengthIndexDefault creates an UltimateStrengthIndex instance with Ehlers' November 2024 defaults.
func NewUltimateStrengthIndexDefault() (*UltimateStrengthIndex, error) {
	return NewUltimateStrengthIndex(DefaultParams())
}

// NewUltimateStrengthIndexParams creates an UltimateStrengthIndex instance from supplied parameters.
func NewUltimateStrengthIndexParams(params *Params) (*UltimateStrengthIndex, error) {
	return NewUltimateStrengthIndex(params)
}

// NewUltimateStrengthIndex creates an UltimateStrengthIndex instance using the supplied parameters.
func NewUltimateStrengthIndex(params *Params) (*UltimateStrengthIndex, error) {
	const invalid = "invalid ultimate strength index parameters"

	source := params
	if source == nil {
		source = DefaultParams()
	}

	if !isFiniteFloat(source.Length) || source.Length < minLength {
		return nil, fmt.Errorf("%s: length must be a finite real >= 1", invalid)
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

	angle := math.Sqrt(2.0) * math.Pi / source.Length
	a1 := math.Exp(-angle)
	b1 := 2.0 * a1 * math.Cos(angle)
	c2 := b1
	c3 := -a1 * a1
	c1 := (1.0 + c2 - c3) / 4.0
	if !isFiniteFloat(c1) || !isFiniteFloat(c2) || !isFiniteFloat(c3) {
		return nil, fmt.Errorf("%s: length must yield finite smoother coefficients", invalid)
	}

	mnemonic := source.Mnemonic()
	description := "Ultimate Strength Index " + mnemonic

	instance := &UltimateStrengthIndex{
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
func (s *UltimateStrengthIndex) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()

	s.samplesSeen = 0
	s.previousClose = 0.0
	s.nextIndex = 0
	s.upHistory = [preaverageLength]float64{}
	s.downHistory = [preaverageLength]float64{}
	s.upInput1 = 0.0
	s.upInput2 = 0.0
	s.upOutput1 = 0.0
	s.upOutput2 = 0.0
	s.downInput1 = 0.0
	s.downInput2 = 0.0
	s.downOutput1 = 0.0
	s.downOutput2 = 0.0
	s.lastOutput = 0.0
	s.currentValue = math.NaN()
}

// Length returns the configured Ultimate Smoother critical period in bars.
func (s *UltimateStrengthIndex) Length() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.params.Length
}

// WarmupBars returns the number of initial unprimed NaN observations (0).
func (s *UltimateStrengthIndex) WarmupBars() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return 0
}

// SamplesSeen returns the number of accepted finite observations processed so far.
func (s *UltimateStrengthIndex) SamplesSeen() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.samplesSeen
}

// Value returns the latest published Ultimate Strength Index output (or NaN before first sample).
func (s *UltimateStrengthIndex) Value() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.currentValue
}

// IsPrimed indicates whether the indicator has accumulated at least 1 valid observation.
func (s *UltimateStrengthIndex) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.samplesSeen >= 1
}

// State returns an immutable diagnostic snapshot of committed internal state.
func (s *UltimateStrengthIndex) State() UltimateStrengthIndexState {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return UltimateStrengthIndexState{
		AcceptedSamples: s.samplesSeen,
		PreviousClose:   s.previousClose,
		NextIndex:       s.nextIndex,
		UpHistory:       s.upHistory,
		DownHistory:     s.downHistory,
		UpInput1:        s.upInput1,
		UpInput2:        s.upInput2,
		UpOutput1:       s.upOutput1,
		UpOutput2:       s.upOutput2,
		DownInput1:      s.downInput1,
		DownInput2:      s.downInput2,
		DownOutput1:     s.downOutput1,
		DownOutput2:     s.downOutput2,
		LastOutput:      s.lastOutput,
	}
}

// Metadata describes the output data of the indicator.
func (s *UltimateStrengthIndex) Metadata() core.Metadata {
	return core.BuildMetadata(
		core.UltimateStrengthIndex,
		s.LineIndicator.Mnemonic,
		s.LineIndicator.Description,
		[]core.OutputText{
			{Mnemonic: s.LineIndicator.Mnemonic, Description: s.LineIndicator.Description},
		},
	)
}

// TryUpdate feeds the next scalar sample and returns the strength index value or an error on invalid/overflowing input.
func (s *UltimateStrengthIndex) TryUpdate(sample float64) (float64, error) {
	s.mu.Lock()
	defer s.mu.Unlock()

	if math.IsInf(sample, 0) {
		return math.NaN(), errors.New("sample must be finite or NaN (missing sample)")
	}
	if math.IsNaN(sample) {
		return math.NaN(), nil
	}

	var up, down float64
	if s.samplesSeen == 0 {
		up = 0.0
		down = 0.0
	} else if sample > s.previousClose {
		up = sample - s.previousClose
		down = 0.0
	} else if sample < s.previousClose {
		up = 0.0
		down = s.previousClose - sample
	}

	if !isFiniteFloat(up) || !isFiniteFloat(down) {
		return math.NaN(), errors.New("one-bar price difference must be finite")
	}

	writeIndex := s.nextIndex
	upTotal := 0.0 + up
	downTotal := 0.0 + down
	for lag := 1; lag < preaverageLength; lag++ {
		ringIndex := (writeIndex + preaverageLength - lag) % preaverageLength
		upTotal += s.upHistory[ringIndex]
		downTotal += s.downHistory[ringIndex]
	}

	if !isFiniteFloat(upTotal) || !isFiniteFloat(downTotal) {
		return math.NaN(), errors.New("four-bar strength sum must be finite")
	}

	averagedUp := upTotal / preaverageLength
	averagedDown := downTotal / preaverageLength

	var smoothedUp, smoothedDown float64
	if s.samplesSeen < passthroughCount {
		smoothedUp = averagedUp
		smoothedDown = averagedDown
	} else {
		smoothedUp = (1.0-s.c1)*averagedUp +
			(2.0*s.c1-s.c2)*s.upInput1 -
			(s.c1+s.c3)*s.upInput2 +
			s.c2*s.upOutput1 +
			s.c3*s.upOutput2
		smoothedDown = (1.0-s.c1)*averagedDown +
			(2.0*s.c1-s.c2)*s.downInput1 -
			(s.c1+s.c3)*s.downInput2 +
			s.c2*s.downOutput1 +
			s.c3*s.downOutput2
	}

	if !isFiniteFloat(smoothedUp) || !isFiniteFloat(smoothedDown) {
		return math.NaN(), errors.New("indicator arithmetic overflowed")
	}

	denominator := smoothedUp + smoothedDown
	if !isFiniteFloat(denominator) {
		return math.NaN(), errors.New("indicator arithmetic overflowed")
	}

	nextOutput := s.lastOutput
	if denominator != 0.0 && smoothedUp > minimumStrength && smoothedDown > minimumStrength {
		nextOutput = (smoothedUp - smoothedDown) / denominator
		if !isFiniteFloat(nextOutput) {
			return math.NaN(), errors.New("indicator arithmetic overflowed")
		}
	}

	s.upHistory[writeIndex] = up
	s.downHistory[writeIndex] = down
	s.nextIndex = (writeIndex + 1) % preaverageLength
	s.upInput2 = s.upInput1
	s.upInput1 = averagedUp
	s.upOutput2 = s.upOutput1
	s.upOutput1 = smoothedUp
	s.downInput2 = s.downInput1
	s.downInput1 = averagedDown
	s.downOutput2 = s.downOutput1
	s.downOutput1 = smoothedDown
	s.previousClose = sample
	s.lastOutput = nextOutput
	s.samplesSeen++
	s.currentValue = nextOutput

	return nextOutput, nil
}

// Update feeds the next scalar sample and returns the strength index value, panicking on non-NaN invalid/overflowing input.
func (s *UltimateStrengthIndex) Update(sample float64) float64 {
	computed, err := s.TryUpdate(sample)
	if err != nil {
		panic(err)
	}
	return computed
}
