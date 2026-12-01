// Package laguerrefilter implements John F. Ehlers' Laguerre Filter indicator
// (Technical Analysis of Stocks & Commodities, July 2025).
package laguerrefilter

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
	minLength        = 1.0
	passthroughCount = 3
)

// LaguerreFilterResult holds the weighted five-tap Laguerre filter value and companion L0 Ultimate Smoother.
type LaguerreFilterResult struct {
	Laguerre         float64
	UltimateSmoother float64
}

// LaguerreFilterState holds an immutable diagnostic snapshot of committed internal state.
type LaguerreFilterState struct {
	AcceptedSamples int
	Price1          float64
	Price2          float64
	Output1         float64
	Output2         float64
	Stages          [5]float64
}

// LaguerreFilter implements Ehlers' July 2025 five-tap Laguerre Filter with Ultimate Smoother L0 stage.
type LaguerreFilter struct {
	mu                          sync.RWMutex
	params                      Params
	mnemonic                    string
	description                 string
	mnemonicUltimateSmoother    string
	descriptionUltimateSmoother string
	c1                          float64
	c2                          float64
	c3                          float64
	samplesSeen                 int
	price1                      float64
	price2                      float64
	output1                     float64
	output2                     float64
	stages                      [5]float64
	lastOutput                  LaguerreFilterResult
	barFunc                     entities.BarFunc
	quoteFunc                   entities.QuoteFunc
	tradeFunc                   entities.TradeFunc
}

func isFiniteFloat(number float64) bool {
	return !math.IsNaN(number) && !math.IsInf(number, 0)
}

func unavailableOutput() LaguerreFilterResult {
	return LaguerreFilterResult{
		Laguerre:         math.NaN(),
		UltimateSmoother: math.NaN(),
	}
}

// NewLaguerreFilterDefault returns an instance created with Ehlers' July 2025 TASC defaults.
func NewLaguerreFilterDefault() (*LaguerreFilter, error) {
	return NewLaguerreFilterParams(DefaultParams())
}

// NewLaguerreFilter aliases [NewLaguerreFilterParams].
func NewLaguerreFilter(p *Params) (*LaguerreFilter, error) {
	return NewLaguerreFilterParams(p)
}

// NewLaguerreFilterParams returns an instance created with the supplied parameters.
func NewLaguerreFilterParams(p *Params) (*LaguerreFilter, error) {
	const invalid = "invalid laguerre filter parameters"

	source := DefaultParams()
	if p != nil {
		copied := *p
		source = &copied
	}

	if !isFiniteFloat(source.Length) || source.Length < minLength {
		return nil, fmt.Errorf("%s: length must be a finite real >= 1", invalid)
	}
	if !isFiniteFloat(source.Gamma) || !(source.Gamma >= 0.0 && source.Gamma < 1.0) {
		return nil, fmt.Errorf("%s: gamma must satisfy 0 <= gamma < 1", invalid)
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

	angle := float64(float64(math.Sqrt(2.0)*math.Pi) / source.Length)
	a1 := math.Exp(-angle)
	b1 := float64(float64(2.0*a1) * math.Cos(angle))
	c2 := b1
	c3 := -float64(a1 * a1)
	c1 := float64(float64(1.0+c2)-c3) / 4.0

	mnemonicValue := source.Mnemonic()
	mnemonicSmoother := source.UltimateSmootherMnemonic()

	instance := &LaguerreFilter{
		params:                      *source,
		mnemonic:                    mnemonicValue,
		description:                 "Laguerre filter " + mnemonicValue,
		mnemonicUltimateSmoother:    mnemonicSmoother,
		descriptionUltimateSmoother: "Laguerre filter Ultimate Smoother " + mnemonicSmoother,
		c1:                          c1,
		c2:                          c2,
		c3:                          c3,
		barFunc:                     barFunc,
		quoteFunc:                   quoteFunc,
		tradeFunc:                   tradeFunc,
	}
	instance.resetLocked()
	return instance, nil
}

func (s *LaguerreFilter) resetLocked() {
	s.samplesSeen = 0
	s.price1 = 0.0
	s.price2 = 0.0
	s.output1 = 0.0
	s.output2 = 0.0
	clear(s.stages[:])
	s.lastOutput = unavailableOutput()
}

// Reset clears all Ultimate Smoother and Laguerre stage histories while preserving configuration.
func (s *LaguerreFilter) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()
	s.resetLocked()
}

// Parameters returns a copy of the configured parameters.
func (s *LaguerreFilter) Parameters() Params {
	return s.params
}

// Length returns the configured critical period in bars.
func (s *LaguerreFilter) Length() float64 {
	return s.params.Length
}

// Gamma returns the configured stage damping coefficient.
func (s *LaguerreFilter) Gamma() float64 {
	return s.params.Gamma
}

// WarmupBars returns the number of initial unprimed NaN observations (0).
func (s *LaguerreFilter) WarmupBars() int {
	return 0
}

// SamplesSeen returns the number of accepted finite samples processed so far.
func (s *LaguerreFilter) SamplesSeen() int {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.samplesSeen
}

// IsPrimed indicates whether the indicator has accumulated at least 1 valid observation.
func (s *LaguerreFilter) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.samplesSeen >= 1
}

// Value returns the latest primary Laguerre filter output (or NaN before first sample).
func (s *LaguerreFilter) Value() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.lastOutput.Laguerre
}

// Laguerre returns the latest primary Laguerre filter output (or NaN before first sample).
func (s *LaguerreFilter) Laguerre() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.lastOutput.Laguerre
}

// UltimateSmoother returns the latest companion L0 Ultimate Smoother output (or NaN before first sample).
func (s *LaguerreFilter) UltimateSmoother() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.lastOutput.UltimateSmoother
}

// LastOutput returns the latest published LaguerreFilterResult pair.
func (s *LaguerreFilter) LastOutput() LaguerreFilterResult {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.lastOutput
}

// Stages returns a copy of the latest committed L0..L4 stage values.
func (s *LaguerreFilter) Stages() [5]float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.stages
}

// State returns an immutable diagnostic snapshot of committed internal state.
func (s *LaguerreFilter) State() LaguerreFilterState {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return LaguerreFilterState{
		AcceptedSamples: s.samplesSeen,
		Price1:          s.price1,
		Price2:          s.price2,
		Output1:         s.output1,
		Output2:         s.output2,
		Stages:          s.stages,
	}
}

// Metadata describes the output data of the indicator.
func (s *LaguerreFilter) Metadata() core.Metadata {
	return core.BuildMetadata(
		core.LaguerreFilter,
		s.mnemonic,
		s.description,
		[]core.OutputText{
			{Mnemonic: s.mnemonic, Description: s.description},
			{Mnemonic: s.mnemonicUltimateSmoother, Description: s.descriptionUltimateSmoother},
		},
	)
}

// TryUpdate feeds the next scalar sample and returns LaguerreFilterResult or an error on invalid/overflowing input.
func (s *LaguerreFilter) TryUpdate(sample float64) (LaguerreFilterResult, error) {
	s.mu.Lock()
	defer s.mu.Unlock()

	if math.IsInf(sample, 0) {
		return LaguerreFilterResult{}, errors.New("input must be finite or NaN (missing sample)")
	}
	if math.IsNaN(sample) {
		return unavailableOutput(), nil
	}

	var l0 float64
	if s.samplesSeen < passthroughCount {
		l0 = sample
	} else {
		term1 := float64(float64(1.0-s.c1) * sample)
		term2 := float64(float64(float64(2.0*s.c1)-s.c2) * s.price1)
		term3 := float64(float64(s.c1+s.c3) * s.price2)
		term4 := float64(s.c2 * s.output1)
		term5 := float64(s.c3 * s.output2)
		l0 = float64(float64(float64(float64(term1+term2)-term3)+term4) + term5)
	}

	oldStages := s.stages
	gamma := s.params.Gamma
	l1 := float64(float64(float64(-gamma*oldStages[0])+oldStages[0]) + float64(gamma*oldStages[1]))
	l2 := float64(float64(float64(-gamma*oldStages[1])+oldStages[1]) + float64(gamma*oldStages[2]))
	l3 := float64(float64(float64(-gamma*oldStages[2])+oldStages[2]) + float64(gamma*oldStages[3]))
	l4 := float64(float64(float64(-gamma*oldStages[3])+oldStages[3]) + float64(gamma*oldStages[4]))
	weightedSum := float64(float64(float64(float64(l0+float64(4.0*l1))+float64(6.0*l2))+float64(4.0*l3)) + l4)
	laguerre := weightedSum / 16.0

	if !isFiniteFloat(l0) ||
		!isFiniteFloat(l1) ||
		!isFiniteFloat(l2) ||
		!isFiniteFloat(l3) ||
		!isFiniteFloat(l4) ||
		!isFiniteFloat(laguerre) {
		return LaguerreFilterResult{}, errors.New("indicator arithmetic overflowed")
	}

	s.price2 = s.price1
	s.price1 = sample
	s.output2 = s.output1
	s.output1 = l0
	s.stages = [5]float64{l0, l1, l2, l3, l4}
	s.samplesSeen++

	computed := LaguerreFilterResult{
		Laguerre:         laguerre,
		UltimateSmoother: l0,
	}
	s.lastOutput = computed
	return computed, nil
}

// Update feeds the next sample and returns LaguerreFilterResult, panicking on non-NaN invalid/overflowing input.
func (s *LaguerreFilter) Update(sample float64) LaguerreFilterResult {
	computed, err := s.TryUpdate(sample)
	if err != nil {
		panic(err)
	}
	return computed
}

func wrapEntity(timestamp time.Time, computed LaguerreFilterResult) core.Output {
	return core.Output{
		entities.Scalar{Time: timestamp, Value: computed.Laguerre},
		entities.Scalar{Time: timestamp, Value: computed.UltimateSmoother},
	}
}

// UpdateScalar updates the indicator given the next scalar sample.
func (s *LaguerreFilter) UpdateScalar(sample *entities.Scalar) core.Output {
	return wrapEntity(sample.Time, s.Update(sample.Value))
}

// UpdateBar updates the indicator given the next bar sample.
func (s *LaguerreFilter) UpdateBar(sample *entities.Bar) core.Output {
	return wrapEntity(sample.Time, s.Update(s.barFunc(sample)))
}

// UpdateQuote updates the indicator given the next quote sample.
func (s *LaguerreFilter) UpdateQuote(sample *entities.Quote) core.Output {
	return wrapEntity(sample.Time, s.Update(s.quoteFunc(sample)))
}

// UpdateTrade updates the indicator given the next trade sample.
func (s *LaguerreFilter) UpdateTrade(sample *entities.Trade) core.Output {
	return wrapEntity(sample.Time, s.Update(s.tradeFunc(sample)))
}
