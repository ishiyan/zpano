// Package truncatedbandpassfilter implements John F. Ehlers' July 2020
// Truncated Bandpass Filter indicator ("Truncated Indicators",
// Technical Analysis of Stocks & Commodities, July 2020).
package truncatedbandpassfilter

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
	minPeriod          = 3
	minLength          = 1
	maxLength          = 97
	bandpassWarmupBars = 3
	degToRad           = math.Pi / 180.0
)

// TruncatedBandpassFilterResult holds the two scalar outputs emitted per sample.
type TruncatedBandpassFilterResult struct {
	TruncatedBandpass float64
	Bandpass          float64
}

// TruncatedBandpassFilterState holds an immutable snapshot of committed internal state.
type TruncatedBandpassFilterState struct {
	AcceptedSamples int
	PriceCount      int
	BpLagOne        float64
	BpLagTwo        float64
}

func isFiniteFloat(number float64) bool {
	return !math.IsNaN(number) && !math.IsInf(number, 0)
}

func unavailableOutput() TruncatedBandpassFilterResult {
	nan := math.NaN()
	return TruncatedBandpassFilterResult{
		TruncatedBandpass: nan,
		Bandpass:          nan,
	}
}

// TruncatedBandpassFilter implements Ehlers' July 2020 Truncated Bandpass Filter (TBPF) indicator.
type TruncatedBandpassFilter struct {
	mu                  sync.RWMutex
	params              Params
	mnemonic            string
	description         string
	mnemonicBandpass    string
	descriptionBandpass string
	l1                  float64
	s1                  float64
	prices              [99]float64
	priceCount          int
	samplesSeen         int
	bpLagOne            float64
	bpLagTwo            float64
	lastOutput          TruncatedBandpassFilterResult
	barFunc             entities.BarFunc
	quoteFunc           entities.QuoteFunc
	tradeFunc           entities.TradeFunc
}

// NewTruncatedBandpassFilterDefault returns an instance created with Ehlers' July 2020 TASC defaults.
func NewTruncatedBandpassFilterDefault() (*TruncatedBandpassFilter, error) {
	return NewTruncatedBandpassFilterParams(DefaultParams())
}

// NewTruncatedBandpassFilter aliases [NewTruncatedBandpassFilterParams].
func NewTruncatedBandpassFilter(p *Params) (*TruncatedBandpassFilter, error) {
	return NewTruncatedBandpassFilterParams(p)
}

// NewTruncatedBandpassFilterParams returns an instance created with the supplied parameters.
func NewTruncatedBandpassFilterParams(p *Params) (*TruncatedBandpassFilter, error) {
	const invalid = "invalid truncated bandpass filter parameters"

	configuration := DefaultParams()
	if p != nil {
		copied := *p
		configuration = &copied
	}

	if configuration.Period < minPeriod {
		return nil, fmt.Errorf("%s: period must be an integer >= %d", invalid, minPeriod)
	}
	if configuration.Length < minLength || configuration.Length > maxLength {
		return nil, fmt.Errorf("%s: length must be between %d and %d", invalid, minLength, maxLength)
	}

	periodFloat := float64(configuration.Period)
	if !isFiniteFloat(configuration.Bandwidth) || !(configuration.Bandwidth > 0.0 && configuration.Bandwidth < periodFloat/4.0) {
		return nil, fmt.Errorf("%s: bandwidth must be finite with 0 < bandwidth < period/4", invalid)
	}

	l1 := math.Cos((360.0 / periodFloat) * degToRad)
	g1 := math.Cos(((configuration.Bandwidth * 360.0) / periodFloat) * degToRad)
	if !(g1 > 0.0 && g1 < 1.0) {
		return nil, fmt.Errorf("%s: parameters must yield numerically resolvable stable coefficients", invalid)
	}
	radicand := 1.0/(g1*g1) - 1.0
	if !isFiniteFloat(radicand) || radicand < 0.0 {
		return nil, fmt.Errorf("%s: parameters must yield numerically resolvable stable coefficients", invalid)
	}
	s1 := 1.0/g1 - math.Sqrt(radicand)
	if !(l1 > -1.0 && l1 < 1.0) || !(s1 > 0.0 && s1 < 1.0) {
		return nil, fmt.Errorf("%s: parameters must yield numerically resolvable stable coefficients", invalid)
	}

	barComp, quoteComp, tradeComp := configuration.BarComponent, configuration.QuoteComponent, configuration.TradeComponent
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

	primaryMnemonic := configuration.Mnemonic()
	companionMnemonic := configuration.BandpassMnemonic()

	instance := &TruncatedBandpassFilter{
		params:              *configuration,
		mnemonic:            primaryMnemonic,
		description:         "Truncated bandpass filter " + primaryMnemonic,
		mnemonicBandpass:    companionMnemonic,
		descriptionBandpass: "Truncated bandpass filter standard bandpass " + companionMnemonic,
		l1:                  l1,
		s1:                  s1,
		barFunc:             barFunc,
		quoteFunc:           quoteFunc,
		tradeFunc:           tradeFunc,
	}
	instance.resetLocked()
	return instance, nil
}

func (s *TruncatedBandpassFilter) resetLocked() {
	s.prices = [99]float64{}
	s.priceCount = 0
	s.samplesSeen = 0
	s.bpLagOne = 0.0
	s.bpLagTwo = 0.0
	s.lastOutput = unavailableOutput()
}

// Reset clears recursive seeds, price history, and priming state while preserving parameters.
func (s *TruncatedBandpassFilter) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()
	s.resetLocked()
}

// Parameters returns a copy of the validated parameters.
func (s *TruncatedBandpassFilter) Parameters() Params {
	return s.params
}

// Period returns the center cycle period in bars.
func (s *TruncatedBandpassFilter) Period() int {
	return s.params.Period
}

// Bandwidth returns the fractional passband width.
func (s *TruncatedBandpassFilter) Bandwidth() float64 {
	return s.params.Bandwidth
}

// Length returns the number of historical recurrence steps in the truncated replay.
func (s *TruncatedBandpassFilter) Length() int {
	return s.params.Length
}

// BandpassWarmupBars returns the number of leading NaN bars for the standard bandpass output.
func (s *TruncatedBandpassFilter) BandpassWarmupBars() int {
	return bandpassWarmupBars
}

// TruncatedWarmupBars returns the number of leading NaN bars for the truncated bandpass output.
func (s *TruncatedBandpassFilter) TruncatedWarmupBars() int {
	return s.params.Length + 1
}

// WarmupBars returns the number of leading bars before both outputs are primed.
func (s *TruncatedBandpassFilter) WarmupBars() int {
	return max(bandpassWarmupBars, s.params.Length+1)
}

// SamplesSeen returns the number of accepted samples since construction or Reset.
func (s *TruncatedBandpassFilter) SamplesSeen() int {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.samplesSeen
}

// IsBandpassPrimed reports whether the standard bandpass output is primed.
func (s *TruncatedBandpassFilter) IsBandpassPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.samplesSeen > bandpassWarmupBars
}

// IsTruncatedPrimed reports whether the truncated bandpass output is primed.
func (s *TruncatedBandpassFilter) IsTruncatedPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.samplesSeen > s.params.Length+1
}

// IsPrimed reports whether both outputs have completed priming.
func (s *TruncatedBandpassFilter) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.samplesSeen > s.WarmupBars()
}

// Output returns a copy of the latest committed two-output tuple.
func (s *TruncatedBandpassFilter) Output() TruncatedBandpassFilterResult {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.lastOutput
}

// TruncatedBandpass returns the latest committed truncated bandpass output (NaN during warmup).
func (s *TruncatedBandpassFilter) TruncatedBandpass() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.lastOutput.TruncatedBandpass
}

// Bandpass returns the latest committed standard bandpass output (NaN during warmup).
func (s *TruncatedBandpassFilter) Bandpass() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.lastOutput.Bandpass
}

// State returns an immutable diagnostic snapshot of committed internal state.
func (s *TruncatedBandpassFilter) State() TruncatedBandpassFilterState {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return TruncatedBandpassFilterState{
		AcceptedSamples: s.samplesSeen,
		PriceCount:      s.priceCount,
		BpLagOne:        s.bpLagOne,
		BpLagTwo:        s.bpLagTwo,
	}
}

// Metadata describes the two scalar outputs of the indicator.
func (s *TruncatedBandpassFilter) Metadata() core.Metadata {
	return core.BuildMetadata(
		core.TruncatedBandpassFilter,
		s.mnemonic,
		s.description,
		[]core.OutputText{
			{Mnemonic: s.mnemonic, Description: s.description},
			{Mnemonic: s.mnemonicBandpass, Description: s.descriptionBandpass},
		},
	)
}

// TryUpdate feeds the next scalar sample and returns TruncatedBandpassFilterResult or an error on invalid/overflowing input.
func (s *TruncatedBandpassFilter) TryUpdate(sample float64) (TruncatedBandpassFilterResult, error) {
	s.mu.Lock()
	defer s.mu.Unlock()

	if math.IsInf(sample, 0) {
		return TruncatedBandpassFilterResult{}, errors.New("sample must be finite or NaN (missing sample)")
	}
	if math.IsNaN(sample) {
		return unavailableOutput(), nil
	}

	currentBar := s.samplesSeen + 1
	var bpInternal float64
	if currentBar <= bandpassWarmupBars {
		bpInternal = 0.0
	} else {
		difference := sample - s.prices[1]
		bpInternal = 0.5*(1.0-s.s1)*difference + s.l1*(1.0+s.s1)*s.bpLagOne - s.s1*s.bpLagTwo
		if !isFiniteFloat(difference) || !isFiniteFloat(bpInternal) {
			return TruncatedBandpassFilterResult{}, errors.New("bandpass arithmetic must remain finite")
		}
	}

	keepCount := min(s.priceCount, s.params.Length+1)
	var candidatePrices [99]float64
	candidatePrices[0] = sample
	copy(candidatePrices[1:keepCount+1], s.prices[:keepCount])
	newPriceCount := keepCount + 1

	nan := math.NaN()
	bptValue := nan
	if newPriceCount == s.params.Length+2 {
		var trunc [100]float64
		for count := s.params.Length; count >= 1; count-- {
			difference := candidatePrices[count-1] - candidatePrices[count+1]
			trunc[count] = 0.5*(1.0-s.s1)*difference + s.l1*(1.0+s.s1)*trunc[count+1] - s.s1*trunc[count+2]
			if !isFiniteFloat(difference) || !isFiniteFloat(trunc[count]) {
				return TruncatedBandpassFilterResult{}, errors.New("truncated bandpass arithmetic must remain finite")
			}
		}
		bptValue = trunc[1]
	}

	copy(s.prices[:newPriceCount], candidatePrices[:newPriceCount])
	s.priceCount = newPriceCount
	s.bpLagTwo = s.bpLagOne
	s.bpLagOne = bpInternal
	s.samplesSeen = currentBar

	bpOut := nan
	if currentBar > bandpassWarmupBars {
		bpOut = bpInternal
	}
	computed := TruncatedBandpassFilterResult{
		TruncatedBandpass: bptValue,
		Bandpass:          bpOut,
	}
	s.lastOutput = computed
	return computed, nil
}

// Update feeds the next scalar sample and returns TruncatedBandpassFilterResult, panicking on non-NaN invalid/overflowing input.
func (s *TruncatedBandpassFilter) Update(sample float64) TruncatedBandpassFilterResult {
	computed, err := s.TryUpdate(sample)
	if err != nil {
		panic(err)
	}
	return computed
}

func wrapEntity(timestamp time.Time, computed TruncatedBandpassFilterResult) core.Output {
	return core.Output{
		entities.Scalar{Time: timestamp, Value: computed.TruncatedBandpass},
		entities.Scalar{Time: timestamp, Value: computed.Bandpass},
	}
}

// UpdateScalar updates the indicator given the next scalar sample.
func (s *TruncatedBandpassFilter) UpdateScalar(sample *entities.Scalar) core.Output {
	return wrapEntity(sample.Time, s.Update(sample.Value))
}

// UpdateBar updates the indicator given the next bar sample.
func (s *TruncatedBandpassFilter) UpdateBar(sample *entities.Bar) core.Output {
	return wrapEntity(sample.Time, s.Update(s.barFunc(sample)))
}

// UpdateQuote updates the indicator given the next quote sample.
func (s *TruncatedBandpassFilter) UpdateQuote(sample *entities.Quote) core.Output {
	return wrapEntity(sample.Time, s.Update(s.quoteFunc(sample)))
}

// UpdateTrade updates the indicator given the next trade sample.
func (s *TruncatedBandpassFilter) UpdateTrade(sample *entities.Trade) core.Output {
	return wrapEntity(sample.Time, s.Update(s.tradeFunc(sample)))
}
