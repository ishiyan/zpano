// Package ultimatebands implements John F. Ehlers' Ultimate Bands indicator
// (Technical Analysis of Stocks & Commodities, May 2024).
package ultimatebands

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
	passthroughCount = 3
)

func isFiniteFloat(number float64) bool {
	return !math.IsNaN(number) && !math.IsInf(number, 0)
}

// BandsOutput holds the four scalar values emitted per sample by UltimateBands.
type BandsOutput struct {
	Center            float64
	StandardDeviation float64
	Upper             float64
	Lower             float64
}

// UltimateBandsState holds an immutable diagnostic snapshot of committed internal state.
type UltimateBandsState struct {
	AcceptedSamples             int
	Price1                      float64
	Price2                      float64
	Output1                     float64
	Output2                     float64
	PersistentStandardDeviation float64
}

func unavailableOutput() BandsOutput {
	nan := math.NaN()
	return BandsOutput{
		Center:            nan,
		StandardDeviation: nan,
		Upper:             nan,
		Lower:             nan,
	}
}

// UltimateBands implements Ehlers' Ultimate Bands indicator (ULB).
type UltimateBands struct {
	mu sync.RWMutex

	params Params
	c1     float64
	c2     float64
	c3     float64

	mnemonic         string
	description      string
	mnemonicSd       string
	descriptionSd    string
	mnemonicUpper    string
	descriptionUpper string
	mnemonicLower    string
	descriptionLower string
	mnemonicBand     string
	descriptionBand  string

	barFunc   entities.BarFunc
	quoteFunc entities.QuoteFunc
	tradeFunc entities.TradeFunc

	samplesSeen  int
	price1       float64
	price2       float64
	output1      float64
	output2      float64
	squaresRing  []float64
	ringHead     int
	persistentSd float64
	lastOutput   BandsOutput
}

// NewUltimateBandsDefault creates an UltimateBands instance with Ehlers' May 2024 defaults.
func NewUltimateBandsDefault() (*UltimateBands, error) {
	return NewUltimateBands(DefaultParams())
}

// NewUltimateBandsParams creates an UltimateBands instance from supplied parameters.
func NewUltimateBandsParams(params *Params) (*UltimateBands, error) {
	return NewUltimateBands(params)
}

// NewUltimateBands creates an UltimateBands instance using the supplied parameters.
func NewUltimateBands(params *Params) (*UltimateBands, error) {
	const invalid = "invalid ultimate bands parameters"

	source := params
	if source == nil {
		source = DefaultParams()
	}

	if source.Length < minLength {
		return nil, fmt.Errorf("%s: length must be an integer >= 1", invalid)
	}
	if !isFiniteFloat(source.NumStandardDeviations) || source.NumStandardDeviations < 0.0 {
		return nil, fmt.Errorf("%s: numStandardDeviations must be a finite real >= 0", invalid)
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

	period := float64(source.Length)
	angle := math.Sqrt(2.0) * math.Pi / period
	a1 := math.Exp(-angle)
	b1 := 2.0 * a1 * math.Cos(angle)
	c2 := b1
	c3 := -a1 * a1
	c1 := (1.0 + c2 - c3) / 4.0

	mnemonic := source.Mnemonic()
	mnemonicSd := source.StandardDeviationMnemonic()
	mnemonicUpper := source.UpperMnemonic()
	mnemonicLower := source.LowerMnemonic()
	mnemonicBand := source.BandMnemonic()

	return &UltimateBands{
		params:           *source,
		c1:               c1,
		c2:               c2,
		c3:               c3,
		mnemonic:         mnemonic,
		description:      "Ultimate Bands " + mnemonic,
		mnemonicSd:       mnemonicSd,
		descriptionSd:    "Ultimate Bands standard deviation " + mnemonicSd,
		mnemonicUpper:    mnemonicUpper,
		descriptionUpper: "Ultimate Bands upper " + mnemonicUpper,
		mnemonicLower:    mnemonicLower,
		descriptionLower: "Ultimate Bands lower " + mnemonicLower,
		mnemonicBand:     mnemonicBand,
		descriptionBand:  "Ultimate Bands band " + mnemonicBand,
		barFunc:          barFunc,
		quoteFunc:        quoteFunc,
		tradeFunc:        tradeFunc,
		squaresRing:      make([]float64, source.Length),
		lastOutput:       unavailableOutput(),
	}, nil
}

// Reset clears all streaming state while preserving configuration and coefficients.
func (s *UltimateBands) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()

	s.samplesSeen = 0
	s.price1 = 0.0
	s.price2 = 0.0
	s.output1 = 0.0
	s.output2 = 0.0
	clear(s.squaresRing)
	s.ringHead = 0
	s.persistentSd = 0.0
	s.lastOutput = unavailableOutput()
}

// Length returns the shared Ultimate Smoother period and residual RMS window length.
func (s *UltimateBands) Length() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.params.Length
}

// NumStandardDeviations returns the configured band width scale factor.
func (s *UltimateBands) NumStandardDeviations() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.params.NumStandardDeviations
}

// WarmupBars returns the number of initial unprimed NaN band observations (Length - 1).
func (s *UltimateBands) WarmupBars() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.params.Length - 1
}

// SamplesSeen returns the number of accepted finite observations processed so far.
func (s *UltimateBands) SamplesSeen() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.samplesSeen
}

// Center returns the latest published Ultimate Smoother center value.
func (s *UltimateBands) Center() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.lastOutput.Center
}

// StandardDeviation returns the latest published residual RMS value.
func (s *UltimateBands) StandardDeviation() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.lastOutput.StandardDeviation
}

// Upper returns the latest published upper band value.
func (s *UltimateBands) Upper() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.lastOutput.Upper
}

// Lower returns the latest published lower band value.
func (s *UltimateBands) Lower() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.lastOutput.Lower
}

// LastOutput returns the latest published BandsOutput tuple.
func (s *UltimateBands) LastOutput() BandsOutput {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.lastOutput
}

// IsPrimed indicates whether all Length residuals have been accumulated.
func (s *UltimateBands) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.samplesSeen >= s.params.Length
}

// State returns an immutable diagnostic snapshot of committed internal state.
func (s *UltimateBands) State() UltimateBandsState {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return UltimateBandsState{
		AcceptedSamples:             s.samplesSeen,
		Price1:                      s.price1,
		Price2:                      s.price2,
		Output1:                     s.output1,
		Output2:                     s.output2,
		PersistentStandardDeviation: s.persistentSd,
	}
}

// Metadata describes the output data of the indicator.
func (s *UltimateBands) Metadata() core.Metadata {
	return core.BuildMetadata(
		core.UltimateBands,
		s.mnemonic,
		s.description,
		[]core.OutputText{
			{Mnemonic: s.mnemonic, Description: s.description},
			{Mnemonic: s.mnemonicSd, Description: s.descriptionSd},
			{Mnemonic: s.mnemonicUpper, Description: s.descriptionUpper},
			{Mnemonic: s.mnemonicLower, Description: s.descriptionLower},
			{Mnemonic: s.mnemonicBand, Description: s.descriptionBand},
		},
	)
}

// TryUpdate feeds the next scalar sample and returns BandsOutput or an error on invalid/overflowing input.
func (s *UltimateBands) TryUpdate(sample float64) (BandsOutput, error) {
	s.mu.Lock()
	defer s.mu.Unlock()

	if math.IsInf(sample, 0) {
		return BandsOutput{}, errors.New("sample must be finite or NaN (missing sample)")
	}
	if math.IsNaN(sample) {
		return unavailableOutput(), nil
	}

	var center float64
	if s.samplesSeen < passthroughCount {
		center = sample
	} else {
		term0 := float64((1.0 - s.c1) * sample)
		term1 := float64((2.0*s.c1 - s.c2) * s.price1)
		term2 := float64((s.c1 + s.c3) * s.price2)
		term3 := float64(s.c2 * s.output1)
		term4 := float64(s.c3 * s.output2)
		center = float64(float64(float64(term0+term1)-term2)+term3) + term4
	}

	if !isFiniteFloat(center) {
		return BandsOutput{}, errors.New("indicator arithmetic overflowed")
	}

	residual := sample - center
	square := float64(residual * residual)
	if !isFiniteFloat(square) {
		return BandsOutput{}, errors.New("residual square overflowed")
	}

	prospectiveCount := s.samplesSeen + 1
	nextSd := s.persistentSd
	var computed BandsOutput

	if prospectiveCount < s.params.Length {
		nan := math.NaN()
		computed = BandsOutput{
			Center:            center,
			StandardDeviation: nan,
			Upper:             nan,
			Lower:             nan,
		}
	} else {
		sumSquares := 0.0
		sumSquares += square
		cursor := s.ringHead
		for step := 1; step < s.params.Length; step++ {
			if cursor == 0 {
				cursor = s.params.Length - 1
			} else {
				cursor--
			}
			sumSquares += s.squaresRing[cursor]
		}
		if !isFiniteFloat(sumSquares) {
			return BandsOutput{}, errors.New("residual sum of squares overflowed")
		}

		if sumSquares != 0.0 {
			nextSd = math.Sqrt(sumSquares / float64(s.params.Length))
		}

		displacement := float64(s.params.NumStandardDeviations * nextSd)
		upper := center + displacement
		lower := center - displacement
		if !isFiniteFloat(upper) || !isFiniteFloat(lower) {
			return BandsOutput{}, errors.New("band displacement overflowed")
		}
		computed = BandsOutput{
			Center:            center,
			StandardDeviation: nextSd,
			Upper:             upper,
			Lower:             lower,
		}
	}

	s.price2 = s.price1
	s.price1 = sample
	s.output2 = s.output1
	s.output1 = center
	s.squaresRing[s.ringHead] = square
	if s.ringHead+1 == s.params.Length {
		s.ringHead = 0
	} else {
		s.ringHead++
	}
	s.persistentSd = nextSd
	s.samplesSeen = prospectiveCount
	s.lastOutput = computed

	return computed, nil
}

// Update feeds the next scalar sample and returns BandsOutput, panicking on non-NaN invalid/overflowing input.
func (s *UltimateBands) Update(sample float64) BandsOutput {
	computed, err := s.TryUpdate(sample)
	if err != nil {
		panic(err)
	}
	return computed
}

func wrapEntity(timestamp time.Time, computed BandsOutput) core.Output {
	const outputCount = 5
	output := make([]any, outputCount)
	output[0] = entities.Scalar{Time: timestamp, Value: computed.Center}
	output[1] = entities.Scalar{Time: timestamp, Value: computed.StandardDeviation}
	output[2] = entities.Scalar{Time: timestamp, Value: computed.Upper}
	output[3] = entities.Scalar{Time: timestamp, Value: computed.Lower}
	if math.IsNaN(computed.Lower) || math.IsNaN(computed.Upper) {
		output[4] = outputs.NewEmptyBand(timestamp)
	} else {
		output[4] = outputs.NewBand(timestamp, computed.Lower, computed.Upper)
	}
	return output
}

// UpdateScalar updates the indicator given the next scalar sample.
func (s *UltimateBands) UpdateScalar(sample *entities.Scalar) core.Output {
	return wrapEntity(sample.Time, s.Update(sample.Value))
}

// UpdateBar updates the indicator given the next bar sample.
func (s *UltimateBands) UpdateBar(sample *entities.Bar) core.Output {
	return wrapEntity(sample.Time, s.Update(s.barFunc(sample)))
}

// UpdateQuote updates the indicator given the next quote sample.
func (s *UltimateBands) UpdateQuote(sample *entities.Quote) core.Output {
	return wrapEntity(sample.Time, s.Update(s.quoteFunc(sample)))
}

// UpdateTrade updates the indicator given the next trade sample.
func (s *UltimateBands) UpdateTrade(sample *entities.Trade) core.Output {
	return wrapEntity(sample.Time, s.Update(s.tradeFunc(sample)))
}
