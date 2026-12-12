package reversionindex

import (
	"errors"
	"fmt"
	"math"
	"sync"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
	"zpano/indicators/core/outputs"
)

const (
	minLength        = 1
	degToRad         = math.Pi / 180.0
	articleSqrtTwo   = 1.414
	articlePiLiteral = 3.14159
)

func isFiniteFloat(number float64) bool {
	return !math.IsNaN(number) && !math.IsInf(number, 0)
}

func superSmootherCoefficients(period float64) (float64, float64, float64) {
	poleRadius := math.Exp(float64(-articleSqrtTwo*articlePiLiteral) / period)
	coeffC1 := 0.0
	if poleRadius != 0.0 {
		degrees := float64(articleSqrtTwo*180.0) / period
		angle := float64(degrees * degToRad)
		coeffC1 = float64(float64(2.0*poleRadius) * math.Cos(angle))
	}
	coeffC2 := float64(poleRadius * poleRadius)
	coeffA0 := float64(float64(float64(1.0-coeffC1)+coeffC2) / 2.0)
	return coeffA0, coeffC1, coeffC2
}

type superSmoother struct {
	coeffA0         float64
	coeffC1         float64
	coeffC2         float64
	validBars       int
	previousInput   float64
	previousOutput1 float64
	previousOutput2 float64
}

func newSuperSmoother(period float64) superSmoother {
	coeffA0, coeffC1, coeffC2 := superSmootherCoefficients(period)
	return superSmoother{
		coeffA0: coeffA0,
		coeffC1: coeffC1,
		coeffC2: coeffC2,
	}
}

func (sm *superSmoother) reset() {
	sm.validBars = 0
	sm.previousInput = 0.0
	sm.previousOutput1 = 0.0
	sm.previousOutput2 = 0.0
}

func (sm *superSmoother) preview(value float64) float64 {
	if sm.validBars+1 < 4 {
		return value
	}
	inputSum := float64(value + sm.previousInput)
	term0 := float64(sm.coeffA0 * inputSum)
	term1 := float64(sm.coeffC1 * sm.previousOutput1)
	term2 := float64(sm.coeffC2 * sm.previousOutput2)
	return float64(float64(term0+term1) - term2)
}

func (sm *superSmoother) commit(value, output float64) {
	sm.validBars++
	sm.previousInput = value
	sm.previousOutput2 = sm.previousOutput1
	sm.previousOutput1 = output
}

// ReversionIndexResult holds the three scalar outputs produced on a single sample.
type ReversionIndexResult struct {
	Ratio   float64
	Smooth  float64
	Trigger float64
}

// ReversionIndexState holds an immutable diagnostic snapshot of committed internal state.
type ReversionIndexState struct {
	AcceptedSamples  int
	WindowCount      int
	RetainedRatio    float64
	SmoothValidBars  int
	TriggerValidBars int
}

func unavailableOutput() ReversionIndexResult {
	nan := math.NaN()
	return ReversionIndexResult{
		Ratio:   nan,
		Smooth:  nan,
		Trigger: nan,
	}
}

// ReversionIndex implements Ehlers' Reversion Index indicator (REVI, TASC January 2026).
type ReversionIndex struct {
	mu sync.RWMutex

	params             Params
	mnemonic           string
	description        string
	mnemonicSmooth     string
	descriptionSmooth  string
	mnemonicTrigger    string
	descriptionTrigger string
	mnemonicBand       string
	descriptionBand    string

	barFunc   entities.BarFunc
	quoteFunc entities.QuoteFunc
	tradeFunc entities.TradeFunc

	smoothSmoother  superSmoother
	triggerSmoother superSmoother
	prices          []float64
	nextSlot        int
	count           int
	samplesSeen     int
	retainedRatio   float64
	lastOutput      ReversionIndexResult
}

var (
	errNilParams            = errors.New("params must not be nil")
	errInvalidLength        = errors.New("length must be >= 1")
	errInvalidSmoothPeriod  = errors.New("smoothPeriod must be finite and > 0")
	errInvalidTriggerPeriod = errors.New("triggerPeriod must be finite and > 0")
)

// NewReversionIndexDefault creates a ReversionIndex instance with Ehlers' January 2026 defaults (20, 8, 4).
func NewReversionIndexDefault() (*ReversionIndex, error) {
	return NewReversionIndexParams(DefaultParams())
}

// NewReversionIndex creates a ReversionIndex instance with explicit length, smoothPeriod, and triggerPeriod.
func NewReversionIndex(length int, smoothPeriod, triggerPeriod float64) (*ReversionIndex, error) {
	return NewReversionIndexParams(&Params{
		Length:        length,
		SmoothPeriod:  smoothPeriod,
		TriggerPeriod: triggerPeriod,
	})
}

// NewReversionIndexParams creates a ReversionIndex instance from explicit parameters.
func NewReversionIndexParams(source *Params) (*ReversionIndex, error) {
	const invalid = "invalid reversion index parameters"

	if source == nil {
		return nil, fmt.Errorf("%s: %w", invalid, errNilParams)
	}
	if source.Length < minLength {
		return nil, fmt.Errorf("%s: %w", invalid, errInvalidLength)
	}
	if !isFiniteFloat(source.SmoothPeriod) || source.SmoothPeriod <= 0.0 {
		return nil, fmt.Errorf("%s: %w", invalid, errInvalidSmoothPeriod)
	}
	if !isFiniteFloat(source.TriggerPeriod) || source.TriggerPeriod <= 0.0 {
		return nil, fmt.Errorf("%s: %w", invalid, errInvalidTriggerPeriod)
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

	mnemonic := source.Mnemonic()
	mnemonicSmooth := source.SmoothMnemonic()
	mnemonicTrigger := source.TriggerMnemonic()
	mnemonicBand := source.BandMnemonic()

	return &ReversionIndex{
		params:             *source,
		mnemonic:           mnemonic,
		description:        "Reversion Index " + mnemonic,
		mnemonicSmooth:     mnemonicSmooth,
		descriptionSmooth:  "Reversion Index smooth " + mnemonicSmooth,
		mnemonicTrigger:    mnemonicTrigger,
		descriptionTrigger: "Reversion Index trigger " + mnemonicTrigger,
		mnemonicBand:       mnemonicBand,
		descriptionBand:    "Reversion Index band " + mnemonicBand,
		barFunc:            barFunc,
		quoteFunc:          quoteFunc,
		tradeFunc:          tradeFunc,
		smoothSmoother:     newSuperSmoother(source.SmoothPeriod),
		triggerSmoother:    newSuperSmoother(source.TriggerPeriod),
		prices:             make([]float64, source.Length+1),
		lastOutput:         unavailableOutput(),
	}, nil
}

// Reset clears all streaming state while preserving configuration.
func (s *ReversionIndex) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()

	s.smoothSmoother.reset()
	s.triggerSmoother.reset()
	clear(s.prices)
	s.nextSlot = 0
	s.count = 0
	s.samplesSeen = 0
	s.retainedRatio = 0.0
	s.lastOutput = unavailableOutput()
}

// Length returns the displacement difference window length.
func (s *ReversionIndex) Length() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.params.Length
}

// SmoothPeriod returns the primary SuperSmoother period.
func (s *ReversionIndex) SmoothPeriod() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.params.SmoothPeriod
}

// TriggerPeriod returns the faster trigger SuperSmoother period.
func (s *ReversionIndex) TriggerPeriod() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.params.TriggerPeriod
}

// WarmupBars returns the number of leading NaN samples (== Length).
func (s *ReversionIndex) WarmupBars() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.params.Length
}

// SamplesSeen returns the count of accepted non-NaN finite samples processed.
func (s *ReversionIndex) SamplesSeen() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.samplesSeen
}

// RatioValue returns the latest published Ratio value (or NaN).
func (s *ReversionIndex) RatioValue() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.lastOutput.Ratio
}

// SmoothValue returns the latest published Smooth value (or NaN).
func (s *ReversionIndex) SmoothValue() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.lastOutput.Smooth
}

// TriggerValue returns the latest published Trigger value (or NaN).
func (s *ReversionIndex) TriggerValue() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.lastOutput.Trigger
}

// LastOutput returns the latest published ReversionIndexResult tuple.
func (s *ReversionIndex) LastOutput() ReversionIndexResult {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.lastOutput
}

// IsPrimed indicates whether at least Length + 1 finite samples have been collected.
func (s *ReversionIndex) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.count >= len(s.prices)
}

// State returns an immutable diagnostic snapshot of committed internal state.
func (s *ReversionIndex) State() ReversionIndexState {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return ReversionIndexState{
		AcceptedSamples:  s.samplesSeen,
		WindowCount:      s.count,
		RetainedRatio:    s.retainedRatio,
		SmoothValidBars:  s.smoothSmoother.validBars,
		TriggerValidBars: s.triggerSmoother.validBars,
	}
}

// Metadata describes the output data of the indicator.
func (s *ReversionIndex) Metadata() core.Metadata {
	return core.BuildMetadata(
		core.ReversionIndex,
		s.mnemonic,
		s.description,
		[]core.OutputText{
			{Mnemonic: s.mnemonic, Description: s.description},
			{Mnemonic: s.mnemonicSmooth, Description: s.descriptionSmooth},
			{Mnemonic: s.mnemonicTrigger, Description: s.descriptionTrigger},
			{Mnemonic: s.mnemonicBand, Description: s.descriptionBand},
		},
	)
}

// TryUpdate feeds the next scalar sample and returns ReversionIndexResult or an error without mutating state.
func (s *ReversionIndex) TryUpdate(sample float64) (ReversionIndexResult, error) {
	s.mu.Lock()
	defer s.mu.Unlock()

	if math.IsInf(sample, 0) {
		return unavailableOutput(), errors.New("sample must be finite or NaN")
	}
	if math.IsNaN(sample) {
		return unavailableOutput(), nil
	}

	capacity := len(s.prices)
	slot := s.nextSlot

	if s.count < s.params.Length {
		s.prices[slot] = sample
		s.nextSlot = (slot + 1) % capacity
		s.count++
		s.samplesSeen++
		computed := unavailableOutput()
		s.lastOutput = computed
		return computed, nil
	}

	deltaSum := 0.0
	absDeltaSum := 0.0
	for offset := 0; offset < s.params.Length; offset++ {
		var current float64
		if offset == 0 {
			current = sample
		} else {
			current = s.prices[(slot+capacity-offset)%capacity]
		}
		previous := s.prices[(slot+capacity-offset-1)%capacity]

		// Preserve exact published parenthesization: (deltaSum + current) - previous.
		deltaSum = float64(float64(deltaSum+current) - previous)
		absDeltaSum = float64(absDeltaSum + math.Abs(float64(current-previous)))
	}

	if !isFiniteFloat(deltaSum) || !isFiniteFloat(absDeltaSum) {
		return unavailableOutput(), errors.New("displacement window arithmetic overflowed")
	}

	nextRatio := s.retainedRatio
	if absDeltaSum != 0.0 {
		nextRatio = float64(deltaSum / absDeltaSum)
	}
	if !isFiniteFloat(nextRatio) {
		return unavailableOutput(), errors.New("reversion ratio arithmetic overflowed")
	}

	smoothValue := s.smoothSmoother.preview(nextRatio)
	triggerValue := s.triggerSmoother.preview(nextRatio)
	if !isFiniteFloat(smoothValue) || !isFiniteFloat(triggerValue) {
		return unavailableOutput(), errors.New("smoother arithmetic overflowed")
	}

	s.prices[slot] = sample
	s.nextSlot = (slot + 1) % capacity
	s.count = capacity
	s.samplesSeen++
	s.retainedRatio = nextRatio
	s.smoothSmoother.commit(nextRatio, smoothValue)
	s.triggerSmoother.commit(nextRatio, triggerValue)

	computed := ReversionIndexResult{
		Ratio:   nextRatio,
		Smooth:  smoothValue,
		Trigger: triggerValue,
	}
	s.lastOutput = computed
	return computed, nil
}

// Update feeds the next scalar sample and returns ReversionIndexResult, panicking on non-NaN invalid/overflowing input.
func (s *ReversionIndex) Update(sample float64) ReversionIndexResult {
	computed, err := s.TryUpdate(sample)
	if err != nil {
		panic(err)
	}
	return computed
}

func wrapEntity(timestamp time.Time, computed ReversionIndexResult) core.Output {
	const outputCount = 4
	output := make([]any, outputCount)
	output[0] = entities.Scalar{Time: timestamp, Value: computed.Ratio}
	output[1] = entities.Scalar{Time: timestamp, Value: computed.Smooth}
	output[2] = entities.Scalar{Time: timestamp, Value: computed.Trigger}
	if math.IsNaN(computed.Smooth) || math.IsNaN(computed.Trigger) {
		output[3] = outputs.NewEmptyBand(timestamp)
	} else {
		output[3] = outputs.NewBand(timestamp, computed.Smooth, computed.Trigger)
	}
	return output
}

// UpdateScalar updates the indicator given the next scalar sample.
func (s *ReversionIndex) UpdateScalar(sample *entities.Scalar) core.Output {
	return wrapEntity(sample.Time, s.Update(sample.Value))
}

// UpdateBar updates the indicator given the next bar sample.
func (s *ReversionIndex) UpdateBar(sample *entities.Bar) core.Output {
	return wrapEntity(sample.Time, s.Update(s.barFunc(sample)))
}

// UpdateQuote updates the indicator given the next quote sample.
func (s *ReversionIndex) UpdateQuote(sample *entities.Quote) core.Output {
	return wrapEntity(sample.Time, s.Update(s.quoteFunc(sample)))
}

// UpdateTrade updates the indicator given the next trade sample.
func (s *ReversionIndex) UpdateTrade(sample *entities.Trade) core.Output {
	return wrapEntity(sample.Time, s.Update(s.tradeFunc(sample)))
}
