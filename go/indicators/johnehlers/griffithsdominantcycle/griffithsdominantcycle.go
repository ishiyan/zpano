// Package griffithsdominantcycle implements John F. Ehlers' January 2025 Griffiths
// Dominant Cycle indicator (TASC "Griffiths' Algorithm").
package griffithsdominantcycle

import (
	"errors"
	"fmt"
	"math"
	"slices"
	"sync"

	"zpano/entities"
	"zpano/indicators/core"
)

const (
	twoPi          = 2.0 * math.Pi
	agcDecay       = 0.991
	initialPeak    = 0.1
	powerScale     = 0.1
	maxCycleChange = 2.0
	arrayLimit     = 200
)

var sqrtTwo = math.Sqrt(2.0)

func isFiniteFloat(number float64) bool {
	return !math.IsNaN(number) && !math.IsInf(number, 0)
}

// DominantCycleState holds an immutable diagnostic snapshot of committed internal Griffiths LMS state.
type DominantCycleState struct {
	AcceptedSamples int
	HighPass        float64
	Filtered        float64
	Peak            float64
	Signal          float64
	FittedValue     float64
	Coefficients    []float64
	Power           []float64
	Cycle           float64
}

// GriffithsDominantCycle implements Ehlers' January 2025 Griffiths Dominant Cycle indicator.
type GriffithsDominantCycle struct {
	mu sync.RWMutex
	core.LineIndicator

	params        Params
	binsCount     int
	muStep        float64
	primeCount    int
	hp1           float64
	hp2           float64
	hp3           float64
	ss1           float64
	ss2           float64
	ss3           float64
	cosines       [][]float64
	sines         [][]float64
	samplesSeen   int
	pricePrevious float64
	priceOlder    float64
	hpPrevious    float64
	hpOlder       float64
	lpPrevious    float64
	lpOlder       float64
	peak          float64
	signal        float64
	fittedValue   float64
	history       []float64
	coefficients  []float64
	power         []float64
	cycle         float64
	currentValue  float64
}

// NewGriffithsDominantCycleDefault returns an instance created with Ehlers' January 2025 article defaults.
func NewGriffithsDominantCycleDefault() (*GriffithsDominantCycle, error) {
	return NewGriffithsDominantCycleParams(DefaultParams())
}

// NewGriffithsDominantCycle aliases [NewGriffithsDominantCycleParams].
func NewGriffithsDominantCycle(params *Params) (*GriffithsDominantCycle, error) {
	return NewGriffithsDominantCycleParams(params)
}

// NewGriffithsDominantCycleParams returns an instance created with the supplied parameters.
func NewGriffithsDominantCycleParams(params *Params) (*GriffithsDominantCycle, error) {
	const invalid = "invalid Griffiths dominant cycle parameters"

	source := DefaultParams()
	if params != nil {
		copied := *params
		source = &copied
	}

	if source.LowerBound < 3 || source.LowerBound > arrayLimit {
		return nil, fmt.Errorf("%s: lowerBound must be in [3, %d]", invalid, arrayLimit)
	}
	if source.UpperBound < 4 || source.UpperBound > arrayLimit {
		return nil, fmt.Errorf("%s: upperBound must be in [4, %d]", invalid, arrayLimit)
	}
	if source.Length < 2 || source.Length > arrayLimit {
		return nil, fmt.Errorf("%s: length must be in [2, %d]", invalid, arrayLimit)
	}
	if source.LowerBound >= source.UpperBound {
		return nil, fmt.Errorf("%s: lowerBound must be less than upperBound", invalid)
	}

	barComp, quoteComp, tradeComp := source.BarComponent, source.QuoteComponent, source.TradeComponent
	if barComp == 0 {
		barComp = entities.DefaultBarComponent
	}
	if quoteComp == 0 {
		quoteComp = entities.DefaultQuoteComponent
	}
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

	hpAngle := sqrtTwo * math.Pi / float64(source.UpperBound)
	hpAlpha := math.Exp(-hpAngle)
	hp2 := 2.0 * hpAlpha * math.Cos(hpAngle)
	hp3 := -hpAlpha * hpAlpha
	hp1 := (1.0 + hp2 - hp3) / 4.0

	ssAngle := sqrtTwo * math.Pi / float64(source.LowerBound)
	ssAlpha := math.Exp(-ssAngle)
	ss2 := 2.0 * ssAlpha * math.Cos(ssAngle)
	ss3 := -ssAlpha * ssAlpha
	ss1 := 1.0 - ss2 - ss3

	binsCount := source.UpperBound - source.LowerBound + 1
	cosines := make([][]float64, binsCount)
	sines := make([][]float64, binsCount)
	for binIndex := range binsCount {
		period := float64(source.LowerBound + binIndex)
		cosineRow := make([]float64, source.Length+1)
		sineRow := make([]float64, source.Length+1)
		for tap := 1; tap <= source.Length; tap++ {
			angle := (twoPi * float64(tap)) / period
			cosineRow[tap] = math.Cos(angle)
			sineRow[tap] = math.Sin(angle)
		}
		cosines[binIndex] = cosineRow
		sines[binIndex] = sineRow
	}

	primeCount := max(4, source.Length)
	mnemonicValue := source.Mnemonic()
	descriptionValue := "Griffiths dominant cycle " + mnemonicValue

	instance := &GriffithsDominantCycle{
		params:     *source,
		binsCount:  binsCount,
		muStep:     1.0 / float64(source.Length),
		primeCount: primeCount,
		hp1:        hp1,
		hp2:        hp2,
		hp3:        hp3,
		ss1:        ss1,
		ss2:        ss2,
		ss3:        ss3,
		cosines:    cosines,
		sines:      sines,
	}
	instance.LineIndicator = core.NewLineIndicator(
		mnemonicValue,
		descriptionValue,
		barFunc,
		quoteFunc,
		tradeFunc,
		instance.Update,
	)
	instance.resetLocked()
	return instance, nil
}

func (s *GriffithsDominantCycle) resetLocked() {
	s.samplesSeen = 0
	s.pricePrevious = 0.0
	s.priceOlder = 0.0
	s.hpPrevious = 0.0
	s.hpOlder = 0.0
	s.lpPrevious = 0.0
	s.lpOlder = 0.0
	s.peak = initialPeak
	s.signal = 0.0
	s.fittedValue = 0.0
	s.history = make([]float64, s.params.Length)
	s.coefficients = make([]float64, s.params.Length+1)
	s.power = make([]float64, s.binsCount)
	s.cycle = 0.0
	s.currentValue = math.NaN()
}

// Reset resets streaming state while preserving configuration.
func (s *GriffithsDominantCycle) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()
	s.resetLocked()
}

// Parameters returns a copy of the indicator parameters.
func (s *GriffithsDominantCycle) Parameters() Params {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.params
}

// LowerBound returns the shortest evaluated cycle period.
func (s *GriffithsDominantCycle) LowerBound() int {
	return s.params.LowerBound
}

// UpperBound returns the longest evaluated cycle period.
func (s *GriffithsDominantCycle) UpperBound() int {
	return s.params.UpperBound
}

// Length returns the LMS adaptive tap count.
func (s *GriffithsDominantCycle) Length() int {
	return s.params.Length
}

// WarmupBars returns the number of initial unprimed samples: max(4, Length) - 1.
func (s *GriffithsDominantCycle) WarmupBars() int {
	return s.primeCount - 1
}

// SamplesSeen returns the number of accepted finite samples processed so far.
func (s *GriffithsDominantCycle) SamplesSeen() int {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.samplesSeen
}

// Value returns the latest dominant cycle period (NaN before priming).
func (s *GriffithsDominantCycle) Value() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.currentValue
}

// IsPrimed indicates whether the indicator has accumulated max(4, Length) valid observations.
func (s *GriffithsDominantCycle) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.samplesSeen >= s.primeCount
}

// State returns a snapshot of the committed internal Griffiths LMS state.
func (s *GriffithsDominantCycle) State() DominantCycleState {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return DominantCycleState{
		AcceptedSamples: s.samplesSeen,
		HighPass:        s.hpPrevious,
		Filtered:        s.lpPrevious,
		Peak:            s.peak,
		Signal:          s.signal,
		FittedValue:     s.fittedValue,
		Coefficients:    slices.Clone(s.coefficients),
		Power:           slices.Clone(s.power),
		Cycle:           s.cycle,
	}
}

// Metadata describes the output data of the indicator.
func (s *GriffithsDominantCycle) Metadata() core.Metadata {
	return core.BuildMetadata(
		core.GriffithsDominantCycle,
		s.LineIndicator.Mnemonic,
		s.LineIndicator.Description,
		[]core.OutputText{
			{Mnemonic: s.LineIndicator.Mnemonic, Description: s.LineIndicator.Description},
		},
	)
}

// TryUpdate consumes one scalar sample and returns an error on infinite or overflowing values.
func (s *GriffithsDominantCycle) TryUpdate(sample float64) (float64, error) {
	s.mu.Lock()
	defer s.mu.Unlock()

	if math.IsNaN(sample) {
		return math.NaN(), nil
	}
	if math.IsInf(sample, 0) {
		return math.NaN(), errors.New("input must be finite or NaN (missing sample)")
	}

	nextCount := s.samplesSeen + 1
	highPass := 0.0
	filtered := 0.0
	if nextCount >= 4 {
		highPass = s.hp1*(sample-2.0*s.pricePrevious+s.priceOlder) +
			s.hp2*s.hpPrevious +
			s.hp3*s.hpOlder
		filtered = s.ss1*(highPass+s.hpPrevious)/2.0 +
			s.ss2*s.lpPrevious +
			s.ss3*s.lpOlder
		if !isFiniteFloat(highPass) || !isFiniteFloat(filtered) {
			return math.NaN(), errors.New("filter calculation overflowed; input magnitude is too large")
		}
	}

	nextPeak := agcDecay * s.peak
	if math.Abs(filtered) > nextPeak {
		nextPeak = math.Abs(filtered)
	}
	nextSignal := s.signal
	if nextPeak != 0.0 {
		nextSignal = filtered / nextPeak
	}
	if !isFiniteFloat(nextPeak) || !isFiniteFloat(nextSignal) {
		return math.NaN(), errors.New("AGC calculation overflowed")
	}

	length := s.params.Length
	nextHistory := make([]float64, length)
	nextHistory[0] = nextSignal
	copy(nextHistory[1:], s.history[:length-1])

	window := make([]float64, length+1)
	for tap := 1; tap <= length; tap++ {
		window[tap] = nextHistory[length-tap]
	}

	fitted := 0.0
	for tap := 1; tap <= length; tap++ {
		fitted += window[length-tap] * s.coefficients[tap]
	}
	errorTerm := window[length] - fitted
	nextCoefficients := slices.Clone(s.coefficients)
	for tap := 1; tap <= length; tap++ {
		nextCoefficients[tap] += s.muStep * errorTerm * window[length-tap]
		if !isFiniteFloat(nextCoefficients[tap]) {
			return math.NaN(), errors.New("adaptive coefficient calculation overflowed")
		}
	}

	rawPower := make([]float64, s.binsCount)
	for binIndex := range s.binsCount {
		cosineRow := s.cosines[binIndex]
		sineRow := s.sines[binIndex]
		realPart := 0.0
		imaginaryPart := 0.0
		for tap := 1; tap <= length; tap++ {
			coefficient := nextCoefficients[tap]
			realPart += coefficient * cosineRow[tap]
			imaginaryPart += coefficient * sineRow[tap]
		}
		denominator := (1.0-realPart)*(1.0-realPart) + imaginaryPart*imaginaryPart
		if denominator <= 0.0 || !isFiniteFloat(denominator) {
			return math.NaN(), errors.New("all-pole spectrum denominator is not finite and positive")
		}
		powerBin := powerScale / denominator
		if !isFiniteFloat(powerBin) {
			return math.NaN(), errors.New("all-pole spectrum power overflowed")
		}
		rawPower[binIndex] = powerBin
	}

	peakMaximum := 0.0
	peakPeriod := float64(s.params.LowerBound)
	for binIndex, powerBin := range rawPower {
		if powerBin > peakMaximum {
			peakMaximum = powerBin
			peakPeriod = float64(s.params.LowerBound + binIndex)
		}
	}

	nextCycle := peakPeriod
	if nextCycle > s.cycle+maxCycleChange {
		nextCycle = s.cycle + maxCycleChange
	}
	if nextCycle < s.cycle-maxCycleChange {
		nextCycle = s.cycle - maxCycleChange
	}

	s.samplesSeen = nextCount
	s.priceOlder = s.pricePrevious
	s.pricePrevious = sample
	s.hpOlder = s.hpPrevious
	s.hpPrevious = highPass
	s.lpOlder = s.lpPrevious
	s.lpPrevious = filtered
	s.peak = nextPeak
	s.signal = nextSignal
	s.fittedValue = fitted
	s.history = nextHistory
	s.coefficients = nextCoefficients
	s.power = rawPower
	s.cycle = nextCycle

	if s.samplesSeen >= s.primeCount {
		s.currentValue = nextCycle
		return nextCycle, nil
	}

	s.currentValue = math.NaN()
	return math.NaN(), nil
}

// Update feeds the next sample and returns the dominant cycle period, panicking on non-NaN invalid/overflowing input.
func (s *GriffithsDominantCycle) Update(sample float64) float64 {
	result, err := s.TryUpdate(sample)
	if err != nil {
		panic(err)
	}
	return result
}
