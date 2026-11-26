// Package griffithspredictor implements John F. Ehlers' January 2025 Griffiths
// Predictor indicator (TASC "Griffiths' Algorithm").
package griffithspredictor

import (
	"errors"
	"fmt"
	"math"
	"slices"
	"sync"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
)

const (
	agcDecay    = 0.991
	initialPeak = 0.1
	arrayLimit  = 200
)

var sqrtTwo = math.Sqrt(2.0)

// PredictorOutput holds the normalized band-limited signal and multi-step linear prediction.
type PredictorOutput struct {
	Signal     float64
	Prediction float64
}

// PredictorState holds an immutable diagnostic snapshot of committed internal Griffiths LMS state.
type PredictorState struct {
	AcceptedSamples int
	HighPass        float64
	Filtered        float64
	Peak            float64
	Signal          float64
	FittedValue     float64
	Coefficients    []float64
}

// GriffithsPredictor implements Ehlers' January 2025 Griffiths Predictor indicator.
type GriffithsPredictor struct {
	mu              sync.RWMutex
	params          Params
	mnemonic        string
	description     string
	mnemonicPred    string
	descriptionPred string
	muStep          float64
	primeCount      int
	hp1             float64
	hp2             float64
	hp3             float64
	ss1             float64
	ss2             float64
	ss3             float64
	samplesSeen     int
	pricePrevious   float64
	priceOlder      float64
	hpPrevious      float64
	hpOlder         float64
	lpPrevious      float64
	lpOlder         float64
	peak            float64
	signal          float64
	fittedValue     float64
	historyValues   []float64
	coefficients    []float64
	lastOutput      PredictorOutput
	barFunc         entities.BarFunc
	quoteFunc       entities.QuoteFunc
	tradeFunc       entities.TradeFunc
}

// NewGriffithsPredictorDefault returns an instance created with Ehlers' January 2025 article defaults.
func NewGriffithsPredictorDefault() (*GriffithsPredictor, error) {
	return NewGriffithsPredictorParams(DefaultParams())
}

// NewGriffithsPredictor aliases [NewGriffithsPredictorParams].
func NewGriffithsPredictor(p *Params) (*GriffithsPredictor, error) {
	return NewGriffithsPredictorParams(p)
}

// NewGriffithsPredictorParams returns an instance created with the supplied parameters.
func NewGriffithsPredictorParams(p *Params) (*GriffithsPredictor, error) {
	const invalid = "invalid Griffiths predictor parameters"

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
	if source.BarsForward < 1 || source.BarsForward > arrayLimit {
		return nil, fmt.Errorf("%s: barsForward must be in [1, %d]", invalid, arrayLimit)
	}
	if source.LowerBound >= source.UpperBound {
		return nil, fmt.Errorf("%s: lowerBound must be less than upperBound", invalid)
	}
	if !source.PredictorMode.IsKnown() {
		return nil, fmt.Errorf("%s: predictorMode must be article or tradestation", invalid)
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

	primeCount := max(4, source.Length)
	mnemonicValue := source.Mnemonic()
	mnemonicPred := source.PredictionMnemonic()

	instance := &GriffithsPredictor{
		params:          *source,
		mnemonic:        mnemonicValue,
		description:     "Griffiths predictor " + mnemonicValue,
		mnemonicPred:    mnemonicPred,
		descriptionPred: "Griffiths predictor prediction " + mnemonicPred,
		muStep:          1.0 / float64(source.Length),
		primeCount:      primeCount,
		hp1:             hp1,
		hp2:             hp2,
		hp3:             hp3,
		ss1:             ss1,
		ss2:             ss2,
		ss3:             ss3,
		barFunc:         barFunc,
		quoteFunc:       quoteFunc,
		tradeFunc:       tradeFunc,
	}
	instance.resetLocked()
	return instance, nil
}

func unavailableOutput() PredictorOutput {
	return PredictorOutput{
		Signal:     math.NaN(),
		Prediction: math.NaN(),
	}
}

func (s *GriffithsPredictor) resetLocked() {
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
	s.historyValues = make([]float64, s.params.Length)
	s.coefficients = make([]float64, s.params.Length+1)
	s.lastOutput = unavailableOutput()
}

// Reset resets streaming state while preserving configuration.
func (s *GriffithsPredictor) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()
	s.resetLocked()
}

// Parameters returns a copy of the indicator parameters.
func (s *GriffithsPredictor) Parameters() Params {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.params
}

// LowerBound returns the SuperSmoother low-pass cutoff period.
func (s *GriffithsPredictor) LowerBound() int {
	return s.params.LowerBound
}

// UpperBound returns the second-order high-pass cutoff period.
func (s *GriffithsPredictor) UpperBound() int {
	return s.params.UpperBound
}

// Length returns the LMS adaptive tap count.
func (s *GriffithsPredictor) Length() int {
	return s.params.Length
}

// BarsForward returns the multi-step recursive forecast horizon in bars.
func (s *GriffithsPredictor) BarsForward() int {
	return s.params.BarsForward
}

// PredictorMode returns the active forecast shift recurrence mode.
func (s *GriffithsPredictor) PredictorMode() Mode {
	return s.params.PredictorMode
}

// WarmupBars returns the number of initial unprimed samples: max(4, Length) - 1.
func (s *GriffithsPredictor) WarmupBars() int {
	return s.primeCount - 1
}

// SamplesSeen returns the number of accepted finite samples processed so far.
func (s *GriffithsPredictor) SamplesSeen() int {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.samplesSeen
}

// IsPrimed indicates whether the indicator has accumulated max(4, Length) valid observations.
func (s *GriffithsPredictor) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.samplesSeen >= s.primeCount
}

// Signal returns the latest published signal output (or NaN before priming).
func (s *GriffithsPredictor) Signal() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.lastOutput.Signal
}

// Prediction returns the latest published multi-step prediction output (or NaN before priming).
func (s *GriffithsPredictor) Prediction() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.lastOutput.Prediction
}

// Output returns the latest committed PredictorOutput.
func (s *GriffithsPredictor) Output() PredictorOutput {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.lastOutput
}

// State returns a snapshot of the committed internal Griffiths LMS state.
func (s *GriffithsPredictor) State() PredictorState {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return PredictorState{
		AcceptedSamples: s.samplesSeen,
		HighPass:        s.hpPrevious,
		Filtered:        s.lpPrevious,
		Peak:            s.peak,
		Signal:          s.signal,
		FittedValue:     s.fittedValue,
		Coefficients:    slices.Clone(s.coefficients),
	}
}

// Metadata describes the output data of the indicator.
func (s *GriffithsPredictor) Metadata() core.Metadata {
	return core.BuildMetadata(
		core.GriffithsPredictor,
		s.mnemonic,
		s.description,
		[]core.OutputText{
			{Mnemonic: s.mnemonic, Description: s.description},
			{Mnemonic: s.mnemonicPred, Description: s.descriptionPred},
		},
	)
}

func isFiniteFloat(number float64) bool {
	return !math.IsNaN(number) && !math.IsInf(number, 0)
}

// TryUpdate feeds the next scalar sample and returns PredictorOutput or an error on invalid/overflowing input.
func (s *GriffithsPredictor) TryUpdate(sample float64) (PredictorOutput, error) {
	s.mu.Lock()
	defer s.mu.Unlock()

	if math.IsInf(sample, 0) {
		return PredictorOutput{}, errors.New("input must be finite or NaN (missing sample)")
	}
	if math.IsNaN(sample) {
		return unavailableOutput(), nil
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
		return PredictorOutput{}, errors.New("filter calculation overflowed; input magnitude is too large")
	}

	nextPeak := agcDecay * s.peak
	if math.Abs(filtered) > nextPeak {
		nextPeak = math.Abs(filtered)
	}
	nextSignal := s.signal
	if nextPeak != 0.0 {
		nextSignal = filtered / nextPeak
	}
	if !isFiniteFloat(nextSignal) {
		return PredictorOutput{}, errors.New("normalized signal overflowed")
	}

	length := s.params.Length
	nextHistory := make([]float64, length)
	nextHistory[0] = nextSignal
	copy(nextHistory[1:], s.historyValues[:length-1])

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
			return PredictorOutput{}, errors.New("adaptive coefficient calculation overflowed")
		}
	}

	forecastWindow := slices.Clone(window)
	prediction := 0.0
	isTradeStation := s.params.PredictorMode == TradeStation
	for advance := 1; advance <= s.params.BarsForward; advance++ {
		prediction = 0.0
		for tap := 1; tap <= length; tap++ {
			prediction += forecastWindow[length+1-tap] * nextCoefficients[tap]
		}
		if isTradeStation {
			for index := advance; index <= length-advance; index++ {
				forecastWindow[index] = forecastWindow[index+1]
			}
		}
		for index := 1; index < length; index++ {
			forecastWindow[index] = forecastWindow[index+1]
		}
		forecastWindow[length] = prediction
	}
	if !isFiniteFloat(prediction) {
		return PredictorOutput{}, errors.New("forecast overflowed; shorten barsForward")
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
	s.historyValues = nextHistory
	s.coefficients = nextCoefficients

	var computed PredictorOutput
	if s.samplesSeen >= s.primeCount {
		computed = PredictorOutput{
			Signal:     nextSignal,
			Prediction: prediction,
		}
	} else {
		computed = unavailableOutput()
	}
	s.lastOutput = computed
	return computed, nil
}

// Update feeds the next sample and returns PredictorOutput, panicking on non-NaN invalid/overflowing input.
func (s *GriffithsPredictor) Update(sample float64) PredictorOutput {
	computed, err := s.TryUpdate(sample)
	if err != nil {
		panic(err)
	}
	return computed
}

func wrapEntity(timestamp time.Time, computed PredictorOutput) core.Output {
	return core.Output{
		entities.Scalar{Time: timestamp, Value: computed.Signal},
		entities.Scalar{Time: timestamp, Value: computed.Prediction},
	}
}

// UpdateScalar updates the indicator given the next scalar sample.
func (s *GriffithsPredictor) UpdateScalar(sample *entities.Scalar) core.Output {
	return wrapEntity(sample.Time, s.Update(sample.Value))
}

// UpdateBar updates the indicator given the next bar sample.
func (s *GriffithsPredictor) UpdateBar(sample *entities.Bar) core.Output {
	return wrapEntity(sample.Time, s.Update(s.barFunc(sample)))
}

// UpdateQuote updates the indicator given the next quote sample.
func (s *GriffithsPredictor) UpdateQuote(sample *entities.Quote) core.Output {
	return wrapEntity(sample.Time, s.Update(s.quoteFunc(sample)))
}

// UpdateTrade updates the indicator given the next trade sample.
func (s *GriffithsPredictor) UpdateTrade(sample *entities.Trade) core.Output {
	return wrapEntity(sample.Time, s.Update(s.tradeFunc(sample)))
}
