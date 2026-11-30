// Package syntheticoscillator implements John F. Ehlers' Synthetic Oscillator indicator
// (Technical Analysis of Stocks & Commodities, April 2026).
package syntheticoscillator

import (
	"errors"
	"fmt"
	"math"
	"sync"

	"zpano/entities"
	"zpano/indicators/core"
)

const (
	minPeriod                = 1.0
	hannLength               = 12
	rmsLength                = 100
	warmupBars               = (hannLength - 1) + (rmsLength - 1)
	twoPi            float64 = 2.0 * math.Pi
	degreesToRadians float64 = math.Pi / 180.0
)

type biquadKind uint8

const (
	kindHighpass biquadKind = iota + 1
	kindSuperSmoother
	kindUltimateSmoother
)

type biquadCoefficients struct {
	b      float64
	square float64
	gain   float64
	kind   biquadKind
}

type biquadState struct {
	count   int
	price1  float64
	price2  float64
	output1 float64
	output2 float64
}

func isFiniteFloat(number float64) bool {
	return !math.IsNaN(number) && !math.IsInf(number, 0)
}

func toRadians(degrees float64) float64 {
	return degrees * degreesToRadians
}

func makeBiquadCoefficients(period float64, kind biquadKind) (biquadCoefficients, error) {
	theta := math.Sqrt2 * math.Pi / period
	radius := math.Exp(-theta)
	b := 2.0 * radius * math.Cos(theta)
	square := radius * radius
	gain := (1.0 + b + square) / 4.0
	if kind == kindSuperSmoother {
		gain = (1.0 - b + square) / 2.0
	}
	if !isFiniteFloat(b) || !isFiniteFloat(square) || !isFiniteFloat(gain) {
		return biquadCoefficients{}, errors.New("period must yield finite second-order filter coefficients")
	}
	return biquadCoefficients{
		b:      b,
		square: square,
		gain:   gain,
		kind:   kind,
	}, nil
}

func stepBiquad(coefficients biquadCoefficients, state biquadState, price float64) (float64, biquadState, error) {
	if !isFiniteFloat(price) {
		return math.NaN(), state, errors.New("biquad input must be finite")
	}

	var output float64
	if state.count < 3 {
		if coefficients.kind == kindHighpass {
			output = 0.0
		} else {
			output = price
		}
	} else {
		switch coefficients.kind {
		case kindHighpass:
			output = coefficients.gain*(price-2.0*state.price1+state.price2) +
				coefficients.b*state.output1 -
				coefficients.square*state.output2
		case kindSuperSmoother:
			output = coefficients.gain*(price+state.price1) +
				coefficients.b*state.output1 -
				coefficients.square*state.output2
		default:
			output = (1.0-coefficients.gain)*price +
				(2.0*coefficients.gain-coefficients.b)*state.price1 -
				(coefficients.gain-coefficients.square)*state.price2 +
				coefficients.b*state.output1 -
				coefficients.square*state.output2
		}
	}

	if !isFiniteFloat(output) {
		return math.NaN(), state, errors.New("biquad output must be finite")
	}

	nextState := biquadState{
		count:   state.count + 1,
		price1:  price,
		price2:  state.price1,
		output1: output,
		output2: state.output1,
	}
	return output, nextState, nil
}

func previewRMS(
	squares *[rmsLength]float64,
	count int,
	nextIndex int,
	lastRMS float64,
	sample float64,
) (float64, bool, float64, int, int, float64, error) {
	if !isFiniteFloat(sample) {
		return math.NaN(), false, 0.0, count, nextIndex, lastRMS, errors.New("RMS input must be finite")
	}
	square := sample * sample
	if !isFiniteFloat(square) {
		return math.NaN(), false, 0.0, count, nextIndex, lastRMS, errors.New("squared RMS input must be finite")
	}

	updatedCount := rmsLength
	if count < rmsLength {
		updatedCount = count + 1
	}
	updatedNext := (nextIndex + 1) % rmsLength
	if updatedCount < rmsLength {
		return math.NaN(), false, square, updatedCount, updatedNext, lastRMS, nil
	}

	var total float64
	for lag := 0; lag < rmsLength; lag++ {
		var term float64
		if lag == 0 {
			term = square
		} else {
			ringIndex := (updatedNext + rmsLength - 1 - lag) % rmsLength
			term = squares[ringIndex]
		}
		total += term
	}
	if !isFiniteFloat(total) {
		return math.NaN(), false, 0.0, count, nextIndex, lastRMS, errors.New("RMS sum must be finite")
	}

	updatedLastRMS := lastRMS
	if total != 0.0 {
		updatedLastRMS = math.Sqrt(total / rmsLength)
	}
	return updatedLastRMS, true, square, updatedCount, updatedNext, updatedLastRMS, nil
}

// SyntheticOscillatorState holds an immutable diagnostic snapshot of committed internal state.
type SyntheticOscillatorState struct {
	Hann          float64
	Highpass      float64
	Lowpass       float64
	Real          float64
	Roc           float64
	Imag          float64
	Denominator   float64
	DominantCycle float64
	Bandpass      float64
	PhaseDegrees  float64
	Synth         float64
}

// SyntheticOscillator implements Ehlers' Synthetic Oscillator bounded oscillator (SYOSC).
type SyntheticOscillator struct {
	mu sync.RWMutex
	core.LineIndicator

	params   Params
	midpoint float64

	hannWeights     [hannLength]float64
	hannCoefficient float64

	measurementHPCoeffs biquadCoefficients
	measurementLPCoeffs biquadCoefficients
	timingHPCoeffs      biquadCoefficients
	timingLPCoeffs      biquadCoefficients

	hannPrices [hannLength]float64
	hannCount  int
	hannNext   int

	measurementHPState biquadState
	measurementLPState biquadState
	timingHPState      biquadState
	timingLPState      biquadState

	rmsRealSquares [rmsLength]float64
	rmsRealCount   int
	rmsRealNext    int
	rmsRealLast    float64

	rmsImagSquares [rmsLength]float64
	rmsImagCount   int
	rmsImagNext    int
	rmsImagLast    float64

	samplesSeen   int
	real          float64
	imag          float64
	dominantCycle float64
	bandpass      float64
	phase         float64
	synth         float64
	currentValue  float64
	state         SyntheticOscillatorState
}

// NewSyntheticOscillatorDefault creates a SyntheticOscillator instance with Ehlers' April 2026 defaults.
func NewSyntheticOscillatorDefault() (*SyntheticOscillator, error) {
	return NewSyntheticOscillator(DefaultParams())
}

// NewSyntheticOscillatorParams creates a SyntheticOscillator instance from supplied parameters.
func NewSyntheticOscillatorParams(params *Params) (*SyntheticOscillator, error) {
	return NewSyntheticOscillator(params)
}

// NewSyntheticOscillator creates a SyntheticOscillator instance using the supplied parameters.
func NewSyntheticOscillator(params *Params) (*SyntheticOscillator, error) {
	const invalid = "invalid synthetic oscillator parameters"

	source := params
	if source == nil {
		source = DefaultParams()
	}

	if !isFiniteFloat(source.LowerBound) || source.LowerBound < minPeriod {
		return nil, fmt.Errorf("%s: lowerBound must be a finite real >= 1", invalid)
	}
	if !isFiniteFloat(source.UpperBound) || source.UpperBound < minPeriod {
		return nil, fmt.Errorf("%s: upperBound must be a finite real >= 1", invalid)
	}
	if source.LowerBound > source.UpperBound {
		return nil, fmt.Errorf("%s: lowerBound must not exceed upperBound", invalid)
	}
	if source.Length < 1 {
		return nil, fmt.Errorf("%s: length must be a positive integer >= 1", invalid)
	}

	product := source.LowerBound * source.UpperBound
	if !isFiniteFloat(product) {
		return nil, fmt.Errorf("%s: bound product must be finite", invalid)
	}
	midpoint := math.Sqrt(product)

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

	var hannWeights [hannLength]float64
	var hannCoefficient float64
	for count := 1; count <= hannLength; count++ {
		weight := 1.0 - math.Cos(toRadians(360.0*float64(count)/float64(hannLength+1)))
		hannWeights[count-1] = weight
		hannCoefficient += weight
	}

	measurementHPCoeffs, err := makeBiquadCoefficients(source.UpperBound, kindHighpass)
	if err != nil {
		return nil, fmt.Errorf("%s: %w", invalid, err)
	}
	measurementLPCoeffs, err := makeBiquadCoefficients(source.LowerBound, kindSuperSmoother)
	if err != nil {
		return nil, fmt.Errorf("%s: %w", invalid, err)
	}
	timingHPCoeffs, err := makeBiquadCoefficients(midpoint, kindHighpass)
	if err != nil {
		return nil, fmt.Errorf("%s: %w", invalid, err)
	}
	timingLPCoeffs, err := makeBiquadCoefficients(midpoint, kindUltimateSmoother)
	if err != nil {
		return nil, fmt.Errorf("%s: %w", invalid, err)
	}

	mnemonic := source.Mnemonic()
	description := "Synthetic Oscillator " + mnemonic

	instance := &SyntheticOscillator{
		params:              *source,
		midpoint:            midpoint,
		hannWeights:         hannWeights,
		hannCoefficient:     hannCoefficient,
		measurementHPCoeffs: measurementHPCoeffs,
		measurementLPCoeffs: measurementLPCoeffs,
		timingHPCoeffs:      timingHPCoeffs,
		timingLPCoeffs:      timingLPCoeffs,
		currentValue:        math.NaN(),
		state: SyntheticOscillatorState{
			Hann:     math.NaN(),
			Highpass: math.NaN(),
			Lowpass:  math.NaN(),
		},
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

// Reset clears all streaming state while preserving configuration and filter coefficients.
func (s *SyntheticOscillator) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()

	s.hannPrices = [hannLength]float64{}
	s.hannCount = 0
	s.hannNext = 0

	s.measurementHPState = biquadState{}
	s.measurementLPState = biquadState{}
	s.timingHPState = biquadState{}
	s.timingLPState = biquadState{}

	s.rmsRealSquares = [rmsLength]float64{}
	s.rmsRealCount = 0
	s.rmsRealNext = 0
	s.rmsRealLast = 0.0

	s.rmsImagSquares = [rmsLength]float64{}
	s.rmsImagCount = 0
	s.rmsImagNext = 0
	s.rmsImagLast = 0.0

	s.samplesSeen = 0
	s.real = 0.0
	s.imag = 0.0
	s.dominantCycle = 0.0
	s.bandpass = 0.0
	s.phase = 0.0
	s.synth = 0.0
	s.currentValue = math.NaN()
	s.state = SyntheticOscillatorState{
		Hann:     math.NaN(),
		Highpass: math.NaN(),
		Lowpass:  math.NaN(),
	}
}

// LowerBound returns the configured SuperSmoother critical period and minimum dominant cycle.
func (s *SyntheticOscillator) LowerBound() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.params.LowerBound
}

// UpperBound returns the configured high-pass critical period and maximum dominant cycle.
func (s *SyntheticOscillator) UpperBound() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.params.UpperBound
}

// Length returns the configured TradeStation compatibility length parameter.
func (s *SyntheticOscillator) Length() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.params.Length
}

// Midpoint returns the geometric midpoint sqrt(LowerBound * UpperBound).
func (s *SyntheticOscillator) Midpoint() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.midpoint
}

// WarmupBars returns the number of initial unprimed NaN observations (110).
func (s *SyntheticOscillator) WarmupBars() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return warmupBars
}

// SamplesSeen returns the number of accepted finite observations processed so far.
func (s *SyntheticOscillator) SamplesSeen() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.samplesSeen
}

// Value returns the latest published Synthetic Oscillator output, or NaN before priming.
func (s *SyntheticOscillator) Value() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.currentValue
}

// IsPrimed reports whether the indicator has processed enough finite observations to produce finite outputs.
func (s *SyntheticOscillator) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.rmsRealCount == rmsLength && s.rmsImagCount == rmsLength
}

// State returns an immutable diagnostic snapshot of internal state.
func (s *SyntheticOscillator) State() SyntheticOscillatorState {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.state
}

// Metadata describes the output data of the indicator.
func (s *SyntheticOscillator) Metadata() core.Metadata {
	return core.BuildMetadata(
		core.SyntheticOscillator,
		s.LineIndicator.Mnemonic,
		s.LineIndicator.Description,
		[]core.OutputText{
			{Mnemonic: s.LineIndicator.Mnemonic, Description: s.LineIndicator.Description},
		},
	)
}

// TryUpdate feeds the next scalar sample and returns the oscillator value or an error on invalid/overflowing input.
func (s *SyntheticOscillator) TryUpdate(sample float64) (float64, error) {
	s.mu.Lock()
	defer s.mu.Unlock()

	if math.IsInf(sample, 0) {
		return math.NaN(), errors.New("sample must be finite or NaN (missing sample)")
	}
	if math.IsNaN(sample) {
		return math.NaN(), nil
	}

	oldReal := s.real
	oldImag := s.imag
	oldBandpass := s.bandpass
	oldSynth := s.synth

	hannWriteIndex := s.hannNext
	nextHannCount := hannLength
	if s.hannCount < hannLength {
		nextHannCount = s.hannCount + 1
	}
	nextHannNext := (hannWriteIndex + 1) % hannLength
	hannPrimed := nextHannCount == hannLength

	hannValue := math.NaN()
	if hannPrimed {
		var hannSum float64
		for lag := 0; lag < hannLength; lag++ {
			var term float64
			if lag == 0 {
				term = sample
			} else {
				ringIndex := (nextHannNext + hannLength - 1 - lag) % hannLength
				term = s.hannPrices[ringIndex]
			}
			product := s.hannWeights[lag] * term
			if !isFiniteFloat(product) {
				return math.NaN(), errors.New("Hann weighted term must be finite")
			}
			hannSum += product
		}
		if !isFiniteFloat(hannSum) {
			return math.NaN(), errors.New("Hann sum must be finite")
		}
		hannValue = hannSum / s.hannCoefficient
		if !isFiniteFloat(hannValue) {
			return math.NaN(), errors.New("Hann output must be finite")
		}
	}

	highpassValue := math.NaN()
	lowpassValue := math.NaN()
	nextMeasurementHP := s.measurementHPState
	nextMeasurementLP := s.measurementLPState
	nextReal := oldReal
	var rmsRealWriteSquare float64
	hasRMSRealWrite := false
	nextRMSRealCount := s.rmsRealCount
	nextRMSRealNext := s.rmsRealNext
	nextRMSRealLast := s.rmsRealLast

	if hannPrimed {
		var err error
		highpassValue, nextMeasurementHP, err = stepBiquad(s.measurementHPCoeffs, s.measurementHPState, hannValue)
		if err != nil {
			return math.NaN(), err
		}
		lowpassValue, nextMeasurementLP, err = stepBiquad(s.measurementLPCoeffs, s.measurementLPState, highpassValue)
		if err != nil {
			return math.NaN(), err
		}
		var rmsRealValue float64
		var rmsRealPrimed bool
		rmsRealValue, rmsRealPrimed, rmsRealWriteSquare, nextRMSRealCount, nextRMSRealNext, nextRMSRealLast, err = previewRMS(
			&s.rmsRealSquares,
			s.rmsRealCount,
			s.rmsRealNext,
			s.rmsRealLast,
			lowpassValue,
		)
		if err != nil {
			return math.NaN(), err
		}
		hasRMSRealWrite = true
		if rmsRealPrimed && rmsRealValue != 0.0 {
			nextReal = lowpassValue / rmsRealValue
			if !isFiniteFloat(nextReal) {
				return math.NaN(), errors.New("normalized real channel must be finite")
			}
		}
	}

	roc := nextReal - oldReal
	if !isFiniteFloat(roc) {
		return math.NaN(), errors.New("real rate of change must be finite")
	}

	qrmsValue, rmsImagPrimed, rmsImagWriteSquare, nextRMSImagCount, nextRMSImagNext, nextRMSImagLast, err := previewRMS(
		&s.rmsImagSquares,
		s.rmsImagCount,
		s.rmsImagNext,
		s.rmsImagLast,
		roc,
	)
	if err != nil {
		return math.NaN(), err
	}

	nextImag := oldImag
	if rmsImagPrimed && qrmsValue != 0.0 {
		nextImag = roc / qrmsValue
		if !isFiniteFloat(nextImag) {
			return math.NaN(), errors.New("normalized imaginary channel must be finite")
		}
	}

	denominator := (nextReal-oldReal)*nextImag - (nextImag-oldImag)*nextReal
	if !isFiniteFloat(denominator) {
		return math.NaN(), errors.New("cycle denominator must be finite")
	}

	nextDominantCycle := s.dominantCycle
	if denominator != 0.0 {
		energy := nextReal*nextReal + nextImag*nextImag
		if !isFiniteFloat(energy) {
			return math.NaN(), errors.New("phasor energy must be finite")
		}
		nextDominantCycle = twoPi * energy / denominator
		if math.IsNaN(nextDominantCycle) {
			return math.NaN(), errors.New("dominant cycle estimate must not be NaN")
		}
	}
	if nextDominantCycle < s.params.LowerBound {
		nextDominantCycle = s.params.LowerBound
	}
	if nextDominantCycle > s.params.UpperBound {
		nextDominantCycle = s.params.UpperBound
	}

	timingHighpass, nextTimingHP, err := stepBiquad(s.timingHPCoeffs, s.timingHPState, sample)
	if err != nil {
		return math.NaN(), err
	}
	bandpassValue, nextTimingLP, err := stepBiquad(s.timingLPCoeffs, s.timingLPState, timingHighpass)
	if err != nil {
		return math.NaN(), err
	}

	nextPhase := s.phase + 360.0/nextDominantCycle
	if !isFiniteFloat(nextPhase) {
		return math.NaN(), errors.New("phase angle must be finite")
	}
	if bandpassValue > 0.0 && oldBandpass <= 0.0 {
		nextPhase = 180.0 / nextDominantCycle
	}
	if bandpassValue < 0.0 && oldBandpass >= 0.0 {
		nextPhase = 180.0 + 180.0/nextDominantCycle
	}

	synthValue := math.Sin(toRadians(nextPhase))
	if nextPhase > 0.0 && nextPhase < 90.0 && synthValue < oldSynth {
		synthValue = oldSynth
	}
	if nextPhase > 180.0 && nextPhase < 270.0 && synthValue > oldSynth {
		synthValue = oldSynth
	}

	// Commit all stages atomically after every arithmetic check succeeds.
	s.hannPrices[hannWriteIndex] = sample
	s.hannCount = nextHannCount
	s.hannNext = nextHannNext

	s.measurementHPState = nextMeasurementHP
	s.measurementLPState = nextMeasurementLP
	if hasRMSRealWrite {
		s.rmsRealSquares[s.rmsRealNext] = rmsRealWriteSquare
		s.rmsRealCount = nextRMSRealCount
		s.rmsRealNext = nextRMSRealNext
		s.rmsRealLast = nextRMSRealLast
	}

	s.rmsImagSquares[s.rmsImagNext] = rmsImagWriteSquare
	s.rmsImagCount = nextRMSImagCount
	s.rmsImagNext = nextRMSImagNext
	s.rmsImagLast = nextRMSImagLast

	s.timingHPState = nextTimingHP
	s.timingLPState = nextTimingLP

	s.real = nextReal
	s.imag = nextImag
	s.dominantCycle = nextDominantCycle
	s.bandpass = bandpassValue
	s.phase = nextPhase
	s.synth = synthValue
	s.samplesSeen++

	s.state = SyntheticOscillatorState{
		Hann:          hannValue,
		Highpass:      highpassValue,
		Lowpass:       lowpassValue,
		Real:          nextReal,
		Roc:           roc,
		Imag:          nextImag,
		Denominator:   denominator,
		DominantCycle: nextDominantCycle,
		Bandpass:      bandpassValue,
		PhaseDegrees:  nextPhase,
		Synth:         synthValue,
	}

	published := math.NaN()
	if s.rmsRealCount == rmsLength && s.rmsImagCount == rmsLength {
		published = synthValue
	}
	s.currentValue = published

	return published, nil
}

// Update feeds the next scalar sample and returns the oscillator value, panicking on non-NaN invalid/overflowing input.
func (s *SyntheticOscillator) Update(sample float64) float64 {
	computed, err := s.TryUpdate(sample)
	if err != nil {
		panic(err)
	}
	return computed
}
