// Package bandpassindicator implements John F. Ehlers' Band-Pass Indicator
// (Cycle Analytics for Traders, Chapter 5, Listing 5-1).
package bandpassindicator

import (
	"errors"
	"fmt"
	"math"
	"sync"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
)

const (
	twoPi      = 2.0 * math.Pi
	agcDecay   = 0.991
	primeCount = 4
)

// BandPassOutput holds the AGC-normalized band-pass signal and high-passed trigger.
type BandPassOutput struct {
	Signal  float64
	Trigger float64
}

// BandPassState holds an immutable diagnostic snapshot of committed internal Band-Pass state.
type BandPassState struct {
	AcceptedSamples int
	HighPass        float64
	BandPass        float64
	Peak            float64
	Signal          float64
	Trigger         float64
}

// BandPassIndicator implements Ehlers' fixed-period Band-Pass Indicator with AGC and high-pass trigger.
type BandPassIndicator struct {
	mu                 sync.RWMutex
	params             Params
	mnemonic           string
	description        string
	mnemonicTrigger    string
	descriptionTrigger string
	frontGain          float64
	frontPole          float64
	triggerGain        float64
	triggerPole        float64
	beta               float64
	bpAlpha            float64
	samplesSeen        int
	pricePrevious      float64
	hpPrevious         float64
	hpOlder            float64
	bpPrevious         float64
	bpOlder            float64
	peak               float64
	signalState        float64
	triggerState       float64
	lastOutput         BandPassOutput
	barFunc            entities.BarFunc
	quoteFunc          entities.QuoteFunc
	tradeFunc          entities.TradeFunc
}

func isFiniteFloat(number float64) bool {
	return !math.IsNaN(number) && !math.IsInf(number, 0)
}

func highPassAlpha(angle float64) (float64, error) {
	cosine := math.Cos(angle)
	value := (cosine + math.Sin(angle) - 1.0) / cosine
	if !(value > 0.0 && value < 2.0) {
		return 0.0, errors.New("period must yield a resolvable stable high-pass pole")
	}
	return value, nil
}

// NewBandPassIndicatorDefault returns an instance created with Ehlers' Listing 5-1 defaults.
func NewBandPassIndicatorDefault() (*BandPassIndicator, error) {
	return NewBandPassIndicatorParams(DefaultParams())
}

// NewBandPassIndicator aliases [NewBandPassIndicatorParams].
func NewBandPassIndicator(p *Params) (*BandPassIndicator, error) {
	return NewBandPassIndicatorParams(p)
}

// NewBandPassIndicatorParams returns an instance created with the supplied parameters.
func NewBandPassIndicatorParams(p *Params) (*BandPassIndicator, error) {
	const invalid = "invalid band-pass indicator parameters"

	source := DefaultParams()
	if p != nil {
		copied := *p
		source = &copied
	}

	if !isFiniteFloat(source.Period) || source.Period < 6.0 {
		return nil, fmt.Errorf("%s: period must be a finite real >= 6", invalid)
	}
	if !isFiniteFloat(source.Bandwidth) || !(source.Bandwidth > 0.0 && source.Bandwidth < source.Period/6.0) {
		return nil, fmt.Errorf("%s: bandwidth must satisfy 0 < bandwidth < period/6", invalid)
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

	frontAlpha, err := highPassAlpha(twoPi * 0.25 * source.Bandwidth / source.Period)
	if err != nil {
		return nil, fmt.Errorf("%s: %w", invalid, err)
	}
	triggerAlpha, err := highPassAlpha(twoPi * 1.5 * source.Bandwidth / source.Period)
	if err != nil {
		return nil, fmt.Errorf("%s: %w", invalid, err)
	}

	frontGain := 1.0 + frontAlpha/2.0
	frontPole := 1.0 - frontAlpha
	triggerGain := 1.0 + triggerAlpha/2.0
	triggerPole := 1.0 - triggerAlpha
	beta := math.Cos(twoPi / source.Period)
	gamma := 1.0 / math.Cos(twoPi*source.Bandwidth/source.Period)
	bpAlpha := gamma - math.Sqrt(gamma*gamma-1.0)
	if !(bpAlpha > 0.0 && bpAlpha < 1.0 && math.Abs(frontPole) < 1.0 && math.Abs(triggerPole) < 1.0) {
		return nil, fmt.Errorf("%s: parameters must yield resolvable stable filter poles", invalid)
	}

	mnemonicValue := source.Mnemonic()
	mnemonicTrigger := source.TriggerMnemonic()

	instance := &BandPassIndicator{
		params:             *source,
		mnemonic:           mnemonicValue,
		description:        "Band-pass indicator " + mnemonicValue,
		mnemonicTrigger:    mnemonicTrigger,
		descriptionTrigger: "Band-pass indicator trigger " + mnemonicTrigger,
		frontGain:          frontGain,
		frontPole:          frontPole,
		triggerGain:        triggerGain,
		triggerPole:        triggerPole,
		beta:               beta,
		bpAlpha:            bpAlpha,
		barFunc:            barFunc,
		quoteFunc:          quoteFunc,
		tradeFunc:          tradeFunc,
	}
	instance.resetLocked()
	return instance, nil
}

func unavailableOutput() BandPassOutput {
	return BandPassOutput{
		Signal:  math.NaN(),
		Trigger: math.NaN(),
	}
}

func (s *BandPassIndicator) resetLocked() {
	s.samplesSeen = 0
	s.pricePrevious = 0.0
	s.hpPrevious = 0.0
	s.hpOlder = 0.0
	s.bpPrevious = 0.0
	s.bpOlder = 0.0
	s.peak = 0.0
	s.signalState = 0.0
	s.triggerState = 0.0
	s.lastOutput = unavailableOutput()
}

// Reset resets streaming state while preserving configuration.
func (s *BandPassIndicator) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()
	s.resetLocked()
}

// Parameters returns a copy of the indicator parameters.
func (s *BandPassIndicator) Parameters() Params {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.params
}

// Period returns the configured center cycle period in bars.
func (s *BandPassIndicator) Period() float64 {
	return s.params.Period
}

// Bandwidth returns the configured fractional passband width.
func (s *BandPassIndicator) Bandwidth() float64 {
	return s.params.Bandwidth
}

// WarmupBars returns the number of initial unprimed samples (3).
func (s *BandPassIndicator) WarmupBars() int {
	return primeCount - 1
}

// SamplesSeen returns the number of accepted finite samples processed so far.
func (s *BandPassIndicator) SamplesSeen() int {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.samplesSeen
}

// IsPrimed indicates whether the indicator has accumulated at least 4 valid observations.
func (s *BandPassIndicator) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.samplesSeen >= primeCount
}

// Signal returns the latest published signal output (or NaN before priming).
func (s *BandPassIndicator) Signal() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.lastOutput.Signal
}

// Trigger returns the latest published trigger output (or NaN before priming).
func (s *BandPassIndicator) Trigger() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.lastOutput.Trigger
}

// LastOutput returns the latest published BandPassOutput pair.
func (s *BandPassIndicator) LastOutput() BandPassOutput {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.lastOutput
}

// State returns an immutable diagnostic snapshot of committed internal state.
func (s *BandPassIndicator) State() BandPassState {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return BandPassState{
		AcceptedSamples: s.samplesSeen,
		HighPass:        s.hpPrevious,
		BandPass:        s.bpPrevious,
		Peak:            s.peak,
		Signal:          s.signalState,
		Trigger:         s.triggerState,
	}
}

// Metadata describes the output data of the indicator.
func (s *BandPassIndicator) Metadata() core.Metadata {
	return core.BuildMetadata(
		core.BandPassIndicator,
		s.mnemonic,
		s.description,
		[]core.OutputText{
			{Mnemonic: s.mnemonic, Description: s.description},
			{Mnemonic: s.mnemonicTrigger, Description: s.descriptionTrigger},
		},
	)
}

// TryUpdate feeds the next scalar sample and returns BandPassOutput or an error on invalid/overflowing input.
func (s *BandPassIndicator) TryUpdate(sample float64) (BandPassOutput, error) {
	s.mu.Lock()
	defer s.mu.Unlock()

	if math.IsInf(sample, 0) {
		return BandPassOutput{}, errors.New("input must be finite or NaN (missing sample)")
	}
	if math.IsNaN(sample) {
		return unavailableOutput(), nil
	}

	highPass := s.frontGain*(sample-s.pricePrevious) + s.frontPole*s.hpPrevious
	alpha := s.bpAlpha
	bandPass := 0.5*(1.0-alpha)*(highPass-s.hpOlder) +
		s.beta*(1.0+alpha)*s.bpPrevious -
		alpha*s.bpOlder
	if s.samplesSeen < 2 {
		bandPass = 0.0
	}

	nextPeak := agcDecay * s.peak
	if math.Abs(bandPass) > nextPeak {
		nextPeak = math.Abs(bandPass)
	}
	nextSignal := s.signalState
	if nextPeak != 0.0 {
		nextSignal = bandPass / nextPeak
	}
	nextTrigger := s.triggerGain*(nextSignal-s.signalState) + s.triggerPole*s.triggerState

	if !isFiniteFloat(highPass) ||
		!isFiniteFloat(bandPass) ||
		!isFiniteFloat(nextPeak) ||
		!isFiniteFloat(nextSignal) ||
		!isFiniteFloat(nextTrigger) {
		return BandPassOutput{}, errors.New("indicator arithmetic overflowed")
	}

	s.pricePrevious = sample
	s.hpOlder = s.hpPrevious
	s.hpPrevious = highPass
	s.bpOlder = s.bpPrevious
	s.bpPrevious = bandPass
	s.peak = nextPeak
	s.signalState = nextSignal
	s.triggerState = nextTrigger
	s.samplesSeen++

	var computed BandPassOutput
	if s.samplesSeen >= primeCount {
		computed = BandPassOutput{
			Signal:  nextSignal,
			Trigger: nextTrigger,
		}
	} else {
		computed = unavailableOutput()
	}
	s.lastOutput = computed
	return computed, nil
}

// Update feeds the next sample and returns BandPassOutput, panicking on non-NaN invalid/overflowing input.
func (s *BandPassIndicator) Update(sample float64) BandPassOutput {
	computed, err := s.TryUpdate(sample)
	if err != nil {
		panic(err)
	}
	return computed
}

func wrapEntity(timestamp time.Time, computed BandPassOutput) core.Output {
	return core.Output{
		entities.Scalar{Time: timestamp, Value: computed.Signal},
		entities.Scalar{Time: timestamp, Value: computed.Trigger},
	}
}

// UpdateScalar updates the indicator given the next scalar sample.
func (s *BandPassIndicator) UpdateScalar(sample *entities.Scalar) core.Output {
	return wrapEntity(sample.Time, s.Update(sample.Value))
}

// UpdateBar updates the indicator given the next bar sample.
func (s *BandPassIndicator) UpdateBar(sample *entities.Bar) core.Output {
	return wrapEntity(sample.Time, s.Update(s.barFunc(sample)))
}

// UpdateQuote updates the indicator given the next quote sample.
func (s *BandPassIndicator) UpdateQuote(sample *entities.Quote) core.Output {
	return wrapEntity(sample.Time, s.Update(s.quoteFunc(sample)))
}

// UpdateTrade updates the indicator given the next trade sample.
func (s *BandPassIndicator) UpdateTrade(sample *entities.Trade) core.Output {
	return wrapEntity(sample.Time, s.Update(s.tradeFunc(sample)))
}
