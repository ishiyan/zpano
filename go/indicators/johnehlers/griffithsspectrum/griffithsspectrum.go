// Package griffithsspectrum implements John F. Ehlers' January 2025 Griffiths
// Spectrum indicator (TASC "Griffiths' Algorithm").
package griffithsspectrum

import (
	"errors"
	"fmt"
	"math"
	"slices"
	"sync"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
	"zpano/indicators/core/outputs"
)

const (
	twoPi       = 2.0 * math.Pi
	agcDecay    = 0.991
	initialPeak = 0.1
	powerScale  = 0.1
	powerMemory = 0.9
	arrayLimit  = 99
)

var sqrtTwo = math.Sqrt(2.0)

// SpectrumOutput holds the normalized spectrum heatmap column and instantaneous peak period.
type SpectrumOutput struct {
	Heatmap             *outputs.Heatmap
	InstantaneousPeriod float64
}

// SpectrumState holds an immutable diagnostic snapshot of committed internal Griffiths LMS state.
type SpectrumState struct {
	AcceptedSamples int
	HighPass        float64
	Filtered        float64
	Peak            float64
	Signal          float64
	FittedValue     float64
	Coefficients    []float64
	Power           []float64
}

// GriffithsSpectrum implements Ehlers' January 2025 Griffiths Spectrum indicator.
type GriffithsSpectrum struct {
	mu            sync.RWMutex
	params        Params
	mnemonic      string
	description   string
	mnemonicIP    string
	descriptionIP string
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
	lastOutput    SpectrumOutput
	barFunc       entities.BarFunc
	quoteFunc     entities.QuoteFunc
	tradeFunc     entities.TradeFunc
}

// NewGriffithsSpectrumDefault returns an instance created with Ehlers' January 2025 article defaults.
func NewGriffithsSpectrumDefault() (*GriffithsSpectrum, error) {
	return NewGriffithsSpectrumParams(DefaultParams())
}

// NewGriffithsSpectrum aliases [NewGriffithsSpectrumParams].
func NewGriffithsSpectrum(p *Params) (*GriffithsSpectrum, error) {
	return NewGriffithsSpectrumParams(p)
}

// NewGriffithsSpectrumParams returns an instance created with the supplied parameters.
func NewGriffithsSpectrumParams(p *Params) (*GriffithsSpectrum, error) {
	const invalid = "invalid Griffiths spectrum parameters"

	source := DefaultParams()
	if p != nil {
		copied := *p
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
	mnemonicIP := source.InstantaneousPeriodMnemonic()

	instance := &GriffithsSpectrum{
		params:        *source,
		mnemonic:      mnemonicValue,
		description:   "Griffiths spectrum " + mnemonicValue,
		mnemonicIP:    mnemonicIP,
		descriptionIP: "Griffiths spectrum instantaneous period " + mnemonicIP,
		binsCount:     binsCount,
		muStep:        1.0 / float64(source.Length),
		primeCount:    primeCount,
		hp1:           hp1,
		hp2:           hp2,
		hp3:           hp3,
		ss1:           ss1,
		ss2:           ss2,
		ss3:           ss3,
		cosines:       cosines,
		sines:         sines,
		barFunc:       barFunc,
		quoteFunc:     quoteFunc,
		tradeFunc:     tradeFunc,
	}
	instance.resetLocked()
	return instance, nil
}

func (s *GriffithsSpectrum) unavailableOutput(timestamp time.Time) SpectrumOutput {
	return SpectrumOutput{
		Heatmap: outputs.NewEmptyHeatmap(
			timestamp,
			float64(s.params.LowerBound),
			float64(s.params.UpperBound),
			1.0,
		),
		InstantaneousPeriod: math.NaN(),
	}
}

func (s *GriffithsSpectrum) resetLocked() {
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
	s.lastOutput = s.unavailableOutput(time.Time{})
}

// Reset resets streaming state while preserving configuration.
func (s *GriffithsSpectrum) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()
	s.resetLocked()
}

// Parameters returns a copy of the indicator parameters.
func (s *GriffithsSpectrum) Parameters() Params {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.params
}

// LowerBound returns the shortest evaluated cycle period.
func (s *GriffithsSpectrum) LowerBound() int {
	return s.params.LowerBound
}

// UpperBound returns the longest evaluated cycle period.
func (s *GriffithsSpectrum) UpperBound() int {
	return s.params.UpperBound
}

// Length returns the LMS adaptive tap count.
func (s *GriffithsSpectrum) Length() int {
	return s.params.Length
}

// WarmupBars returns the number of initial unprimed samples: max(4, Length) - 1.
func (s *GriffithsSpectrum) WarmupBars() int {
	return s.primeCount - 1
}

// SamplesSeen returns the number of accepted finite samples processed so far.
func (s *GriffithsSpectrum) SamplesSeen() int {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.samplesSeen
}

// IsPrimed indicates whether the indicator has accumulated max(4, Length) valid observations.
func (s *GriffithsSpectrum) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.samplesSeen >= s.primeCount
}

// State returns a snapshot of the committed internal Griffiths LMS state.
func (s *GriffithsSpectrum) State() SpectrumState {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return SpectrumState{
		AcceptedSamples: s.samplesSeen,
		HighPass:        s.hpPrevious,
		Filtered:        s.lpPrevious,
		Peak:            s.peak,
		Signal:          s.signal,
		FittedValue:     s.fittedValue,
		Coefficients:    slices.Clone(s.coefficients),
		Power:           slices.Clone(s.power),
	}
}

// Output returns a defensive copy of the latest committed SpectrumOutput.
func (s *GriffithsSpectrum) Output() SpectrumOutput {
	s.mu.RLock()
	defer s.mu.RUnlock()
	current := s.lastOutput.Heatmap
	clonedHeatmap := outputs.NewHeatmap(
		current.Time,
		current.ParameterFirst,
		current.ParameterLast,
		current.ParameterResolution,
		current.ValueMin,
		current.ValueMax,
		slices.Clone(current.Values),
	)
	return SpectrumOutput{
		Heatmap:             clonedHeatmap,
		InstantaneousPeriod: s.lastOutput.InstantaneousPeriod,
	}
}

// Metadata describes the output data of the indicator.
func (s *GriffithsSpectrum) Metadata() core.Metadata {
	return core.BuildMetadata(
		core.GriffithsSpectrum,
		s.mnemonic,
		s.description,
		[]core.OutputText{
			{Mnemonic: s.mnemonic, Description: s.description},
			{Mnemonic: s.mnemonicIP, Description: s.descriptionIP},
		},
	)
}

func isFiniteFloat(number float64) bool {
	return !math.IsNaN(number) && !math.IsInf(number, 0)
}

// TryUpdate feeds the next scalar sample and returns SpectrumOutput or an error on invalid/overflowing input.
func (s *GriffithsSpectrum) TryUpdate(sample float64, timestamp time.Time) (SpectrumOutput, error) {
	s.mu.Lock()
	defer s.mu.Unlock()

	if math.IsInf(sample, 0) {
		return SpectrumOutput{}, errors.New("input must be finite or NaN (missing sample)")
	}
	if math.IsNaN(sample) {
		return s.unavailableOutput(timestamp), nil
	}

	nextCount := s.samplesSeen + 1
	var highPass, filtered float64
	if nextCount < 4 {
		highPass = 0.0
		filtered = 0.0
	} else {
		highPass = s.hp1*(sample-2.0*s.pricePrevious+s.priceOlder) +
			s.hp2*s.hpPrevious +
			s.hp3*s.hpOlder
		filtered = s.ss1*(highPass+s.hpPrevious)/2.0 +
			s.ss2*s.lpPrevious +
			s.ss3*s.lpOlder
	}
	if !isFiniteFloat(highPass) || !isFiniteFloat(filtered) {
		return SpectrumOutput{}, errors.New("filter calculation overflowed; input magnitude is too large")
	}

	nextPeak := agcDecay * s.peak
	if math.Abs(filtered) > nextPeak {
		nextPeak = math.Abs(filtered)
	}
	nextSignal := s.signal
	if nextPeak != 0.0 {
		nextSignal = filtered / nextPeak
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
			return SpectrumOutput{}, errors.New("adaptive coefficient calculation overflowed")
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
			return SpectrumOutput{}, errors.New("all-pole spectrum denominator is not finite and positive")
		}
		powerBin := powerScale / denominator
		if !isFiniteFloat(powerBin) {
			return SpectrumOutput{}, errors.New("all-pole spectrum power overflowed")
		}
		rawPower[binIndex] = powerBin
	}

	smoothedPower := make([]float64, s.binsCount)
	maximumPower := 0.0
	for binIndex := range s.binsCount {
		powerBin := rawPower[binIndex] + powerMemory*s.power[binIndex]
		smoothedPower[binIndex] = powerBin
		if binIndex == 0 || powerBin > maximumPower {
			maximumPower = powerBin
		}
	}
	if maximumPower != 0.0 {
		for binIndex := range s.binsCount {
			smoothedPower[binIndex] /= maximumPower
			if !isFiniteFloat(smoothedPower[binIndex]) {
				return SpectrumOutput{}, errors.New("normalized spectrum power overflowed")
			}
		}
	}

	peakMaximum := 0.0
	peakPeriod := float64(s.params.LowerBound)
	for binIndex, powerBin := range smoothedPower {
		if powerBin > peakMaximum {
			peakMaximum = powerBin
			peakPeriod = float64(s.params.LowerBound + binIndex)
		}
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
	s.power = smoothedPower

	if s.samplesSeen >= s.primeCount {
		valueMin := smoothedPower[0]
		valueMax := smoothedPower[0]
		for _, cell := range smoothedPower[1:] {
			if cell < valueMin {
				valueMin = cell
			}
			if cell > valueMax {
				valueMax = cell
			}
		}
		s.lastOutput = SpectrumOutput{
			Heatmap: outputs.NewHeatmap(
				timestamp,
				float64(s.params.LowerBound),
				float64(s.params.UpperBound),
				1.0,
				valueMin,
				valueMax,
				slices.Clone(smoothedPower),
			),
			InstantaneousPeriod: peakPeriod,
		}
		return SpectrumOutput{
			Heatmap: outputs.NewHeatmap(
				timestamp,
				float64(s.params.LowerBound),
				float64(s.params.UpperBound),
				1.0,
				valueMin,
				valueMax,
				slices.Clone(smoothedPower),
			),
			InstantaneousPeriod: peakPeriod,
		}, nil
	}

	s.lastOutput = s.unavailableOutput(timestamp)
	return s.unavailableOutput(timestamp), nil
}

// Update feeds the next sample and returns SpectrumOutput, panicking on non-NaN invalid/overflowing input.
func (s *GriffithsSpectrum) Update(sample float64, timestamp time.Time) SpectrumOutput {
	result, err := s.TryUpdate(sample, timestamp)
	if err != nil {
		panic(err)
	}
	return result
}

func (s *GriffithsSpectrum) wrapEntity(timestamp time.Time, result SpectrumOutput) core.Output {
	return core.Output{
		result.Heatmap,
		entities.Scalar{Time: timestamp, Value: result.InstantaneousPeriod},
	}
}

// UpdateScalar updates the indicator given the next scalar sample.
func (s *GriffithsSpectrum) UpdateScalar(sample *entities.Scalar) core.Output {
	return s.wrapEntity(sample.Time, s.Update(sample.Value, sample.Time))
}

// UpdateBar updates the indicator given the next bar sample.
func (s *GriffithsSpectrum) UpdateBar(sample *entities.Bar) core.Output {
	return s.wrapEntity(sample.Time, s.Update(s.barFunc(sample), sample.Time))
}

// UpdateQuote updates the indicator given the next quote sample.
func (s *GriffithsSpectrum) UpdateQuote(sample *entities.Quote) core.Output {
	return s.wrapEntity(sample.Time, s.Update(s.quoteFunc(sample), sample.Time))
}

// UpdateTrade updates the indicator given the next trade sample.
func (s *GriffithsSpectrum) UpdateTrade(sample *entities.Trade) core.Output {
	return s.wrapEntity(sample.Time, s.Update(s.tradeFunc(sample), sample.Time))
}
