// Package superpassbandfilter implements John F. Ehlers' Super Passband Filter indicator
// (Technical Analysis of Stocks & Commodities, July 2016).
package superpassbandfilter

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
	minPeriodExclusive   = 2.5
	minRmsWindow         = 1
	heuristicAlphaFactor = 5.0
)

func isFiniteFloat(number float64) bool {
	return !math.IsNaN(number) && !math.IsInf(number, 0)
}

// PassbandOutput holds the three scalar values emitted per sample by SuperPassbandFilter.
type PassbandOutput struct {
	Passband    float64
	Rms         float64
	NegativeRms float64
}

// SuperPassbandFilterState holds an immutable diagnostic snapshot of committed internal state.
type SuperPassbandFilterState struct {
	AcceptedSamples int
	Price1          float64
	Pb1             float64
	Pb2             float64
}

func unavailableOutput() PassbandOutput {
	nan := math.NaN()
	return PassbandOutput{
		Passband:    nan,
		Rms:         nan,
		NegativeRms: nan,
	}
}

// SuperPassbandFilter implements Ehlers' Super Passband Filter indicator (SPBF).
type SuperPassbandFilter struct {
	mu sync.RWMutex

	params     Params
	primeCount int
	q1         float64
	q2         float64
	input0     float64
	input1     float64
	feedback1  float64
	feedback2  float64

	mnemonic               string
	description            string
	mnemonicRms            string
	descriptionRms         string
	mnemonicNegativeRms    string
	descriptionNegativeRms string
	mnemonicBand           string
	descriptionBand        string

	barFunc   entities.BarFunc
	quoteFunc entities.QuoteFunc
	tradeFunc entities.TradeFunc

	samplesSeen int
	price1      float64
	pb1         float64
	pb2         float64
	rmsRing     []float64
	ringHead    int
	lastOutput  PassbandOutput
}

// NewSuperPassbandFilterDefault creates a SuperPassbandFilter instance with Ehlers' July 2016 defaults.
func NewSuperPassbandFilterDefault() (*SuperPassbandFilter, error) {
	return NewSuperPassbandFilter(DefaultParams())
}

// NewSuperPassbandFilterParams creates a SuperPassbandFilter instance from supplied parameters.
func NewSuperPassbandFilterParams(params *Params) (*SuperPassbandFilter, error) {
	return NewSuperPassbandFilter(params)
}

// NewSuperPassbandFilter creates a SuperPassbandFilter instance using the supplied parameters.
func NewSuperPassbandFilter(params *Params) (*SuperPassbandFilter, error) {
	const invalid = "invalid super passband filter parameters"

	source := params
	if source == nil {
		source = DefaultParams()
	}

	if !isFiniteFloat(source.Period1) || source.Period1 <= minPeriodExclusive {
		return nil, fmt.Errorf("%s: period1 must be finite and greater than 2.5", invalid)
	}
	if !isFiniteFloat(source.Period2) || source.Period2 <= minPeriodExclusive {
		return nil, fmt.Errorf("%s: period2 must be finite and greater than 2.5", invalid)
	}
	if source.RmsWindow < minRmsWindow {
		return nil, fmt.Errorf("%s: rmsWindow must be an integer >= 1", invalid)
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

	a1 := float64(heuristicAlphaFactor / source.Period1)
	a2 := float64(heuristicAlphaFactor / source.Period2)
	q1 := float64(1.0 - a1)
	q2 := float64(1.0 - a2)
	input0 := float64(a1 - a2)
	input1 := float64(float64(a2*q1) - float64(a1*q2))
	feedback1 := float64(q1 + q2)
	feedback2 := float64(q1 * q2)

	primeCount := source.RmsWindow
	if primeCount < 2 {
		primeCount = 2
	}

	mnemonic := source.Mnemonic()
	mnemonicRms := source.RmsMnemonic()
	mnemonicNegativeRms := source.NegativeRmsMnemonic()
	mnemonicBand := source.BandMnemonic()

	return &SuperPassbandFilter{
		params:                 *source,
		primeCount:             primeCount,
		q1:                     q1,
		q2:                     q2,
		input0:                 input0,
		input1:                 input1,
		feedback1:              feedback1,
		feedback2:              feedback2,
		mnemonic:               mnemonic,
		description:            "Super Passband Filter " + mnemonic,
		mnemonicRms:            mnemonicRms,
		descriptionRms:         "Super Passband Filter RMS " + mnemonicRms,
		mnemonicNegativeRms:    mnemonicNegativeRms,
		descriptionNegativeRms: "Super Passband Filter negative RMS " + mnemonicNegativeRms,
		mnemonicBand:           mnemonicBand,
		descriptionBand:        "Super Passband Filter band " + mnemonicBand,
		barFunc:                barFunc,
		quoteFunc:              quoteFunc,
		tradeFunc:              tradeFunc,
		rmsRing:                make([]float64, source.RmsWindow),
		lastOutput:             unavailableOutput(),
	}, nil
}

// Reset clears all streaming state while preserving configuration and coefficients.
func (s *SuperPassbandFilter) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()

	s.samplesSeen = 0
	s.price1 = 0.0
	s.pb1 = 0.0
	s.pb2 = 0.0
	clear(s.rmsRing)
	s.ringHead = 0
	s.lastOutput = unavailableOutput()
}

// Period1 returns the first EMA heuristic critical period in bars.
func (s *SuperPassbandFilter) Period1() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.params.Period1
}

// Period2 returns the second EMA heuristic critical period in bars.
func (s *SuperPassbandFilter) Period2() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.params.Period2
}

// RmsWindow returns the rolling RMS window length.
func (s *SuperPassbandFilter) RmsWindow() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.params.RmsWindow
}

// PassbandWarmupBars returns the number of leading unprimed passband bars (1).
func (s *SuperPassbandFilter) PassbandWarmupBars() int {
	return 1
}

// RmsWarmupBars returns the number of leading unprimed RMS bars (max(1, RmsWindow - 1)).
func (s *SuperPassbandFilter) RmsWarmupBars() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	if s.params.RmsWindow <= 2 {
		return 1
	}
	return s.params.RmsWindow - 1
}

// WarmupBars returns the number of leading bars before all outputs are available.
func (s *SuperPassbandFilter) WarmupBars() int {
	return s.RmsWarmupBars()
}

// SamplesSeen returns the number of accepted finite observations processed so far.
func (s *SuperPassbandFilter) SamplesSeen() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.samplesSeen
}

// PassbandValue returns the latest published passband value.
func (s *SuperPassbandFilter) PassbandValue() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.lastOutput.Passband
}

// RmsValue returns the latest published positive RMS value (+RMS).
func (s *SuperPassbandFilter) RmsValue() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.lastOutput.Rms
}

// NegativeRmsValue returns the latest published negative RMS value (-RMS).
func (s *SuperPassbandFilter) NegativeRmsValue() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.lastOutput.NegativeRms
}

// LastOutput returns the latest published PassbandOutput tuple.
func (s *SuperPassbandFilter) LastOutput() PassbandOutput {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.lastOutput
}

// IsPassbandPrimed indicates whether the passband waveform is primed (>= 2 accepted samples).
func (s *SuperPassbandFilter) IsPassbandPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.samplesSeen >= 2
}

// IsPrimed indicates whether all outputs including the RMS envelope are primed.
func (s *SuperPassbandFilter) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.samplesSeen >= s.primeCount
}

// State returns an immutable diagnostic snapshot of committed internal state.
func (s *SuperPassbandFilter) State() SuperPassbandFilterState {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return SuperPassbandFilterState{
		AcceptedSamples: s.samplesSeen,
		Price1:          s.price1,
		Pb1:             s.pb1,
		Pb2:             s.pb2,
	}
}

// Metadata describes the output data of the indicator.
func (s *SuperPassbandFilter) Metadata() core.Metadata {
	return core.BuildMetadata(
		core.SuperPassbandFilter,
		s.mnemonic,
		s.description,
		[]core.OutputText{
			{Mnemonic: s.mnemonic, Description: s.description},
			{Mnemonic: s.mnemonicRms, Description: s.descriptionRms},
			{Mnemonic: s.mnemonicNegativeRms, Description: s.descriptionNegativeRms},
			{Mnemonic: s.mnemonicBand, Description: s.descriptionBand},
		},
	)
}

// TryUpdate feeds the next scalar sample and returns PassbandOutput or an error without mutating state.
func (s *SuperPassbandFilter) TryUpdate(sample float64) (PassbandOutput, error) {
	s.mu.Lock()
	defer s.mu.Unlock()

	if math.IsInf(sample, 0) {
		return unavailableOutput(), errors.New("sample must be finite or NaN")
	}
	if math.IsNaN(sample) {
		return unavailableOutput(), nil
	}

	var pb float64
	if s.samplesSeen == 0 {
		pb = 0.0
	} else {
		term0 := float64(s.input0 * sample)
		term1 := float64(s.input1 * s.price1)
		term2 := float64(s.feedback1 * s.pb1)
		term3 := float64(s.feedback2 * s.pb2)
		pb = float64(float64(float64(term0+term1)+term2) - term3)
		if !isFiniteFloat(pb) {
			return unavailableOutput(), errors.New("passband arithmetic overflowed")
		}
	}

	prospectiveCount := s.samplesSeen + 1
	rms := math.NaN()
	if prospectiveCount >= s.primeCount {
		sumSquares := float64(0.0 + float64(pb*pb))
		cursor := s.ringHead
		for step := 1; step < s.params.RmsWindow; step++ {
			if cursor == 0 {
				cursor = s.params.RmsWindow - 1
			} else {
				cursor--
			}
			entry := s.rmsRing[cursor]
			sumSquares = float64(sumSquares + float64(entry*entry))
		}
		if !isFiniteFloat(sumSquares) {
			return unavailableOutput(), errors.New("rms sum of squares overflowed")
		}
		rms = math.Sqrt(float64(sumSquares / float64(s.params.RmsWindow)))
	}

	s.rmsRing[s.ringHead] = pb
	if s.ringHead+1 == s.params.RmsWindow {
		s.ringHead = 0
	} else {
		s.ringHead++
	}
	s.price1 = sample
	s.pb2 = s.pb1
	s.pb1 = pb
	s.samplesSeen = prospectiveCount

	passbandOut := math.NaN()
	if prospectiveCount >= 2 {
		passbandOut = pb
	}
	computed := PassbandOutput{
		Passband:    passbandOut,
		Rms:         rms,
		NegativeRms: -rms,
	}
	s.lastOutput = computed

	return computed, nil
}

// Update feeds the next scalar sample and returns PassbandOutput, panicking on non-NaN invalid/overflowing input.
func (s *SuperPassbandFilter) Update(sample float64) PassbandOutput {
	computed, err := s.TryUpdate(sample)
	if err != nil {
		panic(err)
	}
	return computed
}

func wrapEntity(timestamp time.Time, computed PassbandOutput) core.Output {
	const outputCount = 4
	output := make([]any, outputCount)
	output[0] = entities.Scalar{Time: timestamp, Value: computed.Passband}
	output[1] = entities.Scalar{Time: timestamp, Value: computed.Rms}
	output[2] = entities.Scalar{Time: timestamp, Value: computed.NegativeRms}
	if math.IsNaN(computed.NegativeRms) || math.IsNaN(computed.Rms) {
		output[3] = outputs.NewEmptyBand(timestamp)
	} else {
		output[3] = outputs.NewBand(timestamp, computed.NegativeRms, computed.Rms)
	}
	return output
}

// UpdateScalar updates the indicator given the next scalar sample.
func (s *SuperPassbandFilter) UpdateScalar(sample *entities.Scalar) core.Output {
	return wrapEntity(sample.Time, s.Update(sample.Value))
}

// UpdateBar updates the indicator given the next bar sample.
func (s *SuperPassbandFilter) UpdateBar(sample *entities.Bar) core.Output {
	return wrapEntity(sample.Time, s.Update(s.barFunc(sample)))
}

// UpdateQuote updates the indicator given the next quote sample.
func (s *SuperPassbandFilter) UpdateQuote(sample *entities.Quote) core.Output {
	return wrapEntity(sample.Time, s.Update(s.quoteFunc(sample)))
}

// UpdateTrade updates the indicator given the next trade sample.
func (s *SuperPassbandFilter) UpdateTrade(sample *entities.Trade) core.Output {
	return wrapEntity(sample.Time, s.Update(s.tradeFunc(sample)))
}
