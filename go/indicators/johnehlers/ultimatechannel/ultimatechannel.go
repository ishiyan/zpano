// Package ultimatechannel implements John F. Ehlers' Ultimate Channel indicator
// (Technical Analysis of Stocks & Commodities, May 2024).
package ultimatechannel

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
	minPeriod        = 1.0
	passthroughCount = 3
)

func isFiniteFloat(number float64) bool {
	return !math.IsNaN(number) && !math.IsInf(number, 0)
}

// ChannelOutput holds the four scalar values emitted per sample by UltimateChannel.
type ChannelOutput struct {
	Center            float64
	SmoothedTrueRange float64
	Upper             float64
	Lower             float64
}

// SmootherState holds an immutable diagnostic snapshot of one inner Ultimate Smoother.
type SmootherState struct {
	AcceptedSamples int
	Price1          float64
	Price2          float64
	Output1         float64
	Output2         float64
}

// UltimateChannelState holds an immutable diagnostic snapshot of committed internal state.
type UltimateChannelState struct {
	AcceptedSamples   int
	HasPreviousClose  bool
	PreviousClose     float64
	Center            SmootherState
	SmoothedTrueRange SmootherState
}

func unavailableOutput() ChannelOutput {
	nan := math.NaN()
	return ChannelOutput{
		Center:            nan,
		SmoothedTrueRange: nan,
		Upper:             nan,
		Lower:             nan,
	}
}

type smootherCore struct {
	c1      float64
	c2      float64
	c3      float64
	count   int
	price1  float64
	price2  float64
	output1 float64
	output2 float64
}

func newSmootherCore(period float64) smootherCore {
	angle := math.Sqrt(2.0) * math.Pi / period
	a1 := math.Exp(-angle)
	b1 := 2.0 * a1 * math.Cos(angle)
	c2 := b1
	c3 := -a1 * a1
	c1 := (1.0 + c2 - c3) / 4.0
	return smootherCore{
		c1: c1,
		c2: c2,
		c3: c3,
	}
}

func (f *smootherCore) reset() {
	f.count = 0
	f.price1 = 0.0
	f.price2 = 0.0
	f.output1 = 0.0
	f.output2 = 0.0
}

func (f *smootherCore) preview(sample float64) (float64, error) {
	var candidate float64
	if f.count < passthroughCount {
		candidate = sample
	} else {
		term0 := float64((1.0 - f.c1) * sample)
		term1 := float64((2.0*f.c1 - f.c2) * f.price1)
		term2 := float64((f.c1 + f.c3) * f.price2)
		term3 := float64(f.c2 * f.output1)
		term4 := float64(f.c3 * f.output2)
		candidate = float64(float64(float64(term0+term1)-term2)+term3) + term4
	}
	if !isFiniteFloat(candidate) {
		return 0.0, errors.New("indicator arithmetic overflowed")
	}
	return candidate, nil
}

func (f *smootherCore) commit(sample, candidate float64) {
	f.price2 = f.price1
	f.price1 = sample
	f.output2 = f.output1
	f.output1 = candidate
	f.count++
}

func (f *smootherCore) snapshot() SmootherState {
	return SmootherState{
		AcceptedSamples: f.count,
		Price1:          f.price1,
		Price2:          f.price2,
		Output1:         f.output1,
		Output2:         f.output2,
	}
}

// UltimateChannel implements Ehlers' Ultimate Channel indicator (ULCH).
type UltimateChannel struct {
	mu sync.RWMutex

	params       Params
	centerFilter smootherCore
	rangeFilter  smootherCore

	mnemonic         string
	description      string
	mnemonicStr      string
	descriptionStr   string
	mnemonicUpper    string
	descriptionUpper string
	mnemonicLower    string
	descriptionLower string
	mnemonicBand     string
	descriptionBand  string

	barFunc   entities.BarFunc
	quoteFunc entities.QuoteFunc
	tradeFunc entities.TradeFunc

	samplesSeen      int
	hasPreviousClose bool
	previousClose    float64
	lastOutput       ChannelOutput
}

// NewUltimateChannelDefault creates an UltimateChannel instance with Ehlers' May 2024 defaults.
func NewUltimateChannelDefault() (*UltimateChannel, error) {
	return NewUltimateChannel(DefaultParams())
}

// NewUltimateChannelParams creates an UltimateChannel instance from supplied parameters.
func NewUltimateChannelParams(params *Params) (*UltimateChannel, error) {
	return NewUltimateChannel(params)
}

// NewUltimateChannel creates an UltimateChannel instance using the supplied parameters.
func NewUltimateChannel(params *Params) (*UltimateChannel, error) {
	const invalid = "invalid ultimate channel parameters"

	source := params
	if source == nil {
		source = DefaultParams()
	}

	if !isFiniteFloat(source.Length) || source.Length < minPeriod {
		return nil, fmt.Errorf("%s: length must be finite and >= 1", invalid)
	}
	if !isFiniteFloat(source.StrLength) || source.StrLength < minPeriod {
		return nil, fmt.Errorf("%s: strLength must be finite and >= 1", invalid)
	}
	if !isFiniteFloat(source.NumStrs) || source.NumStrs < 0.0 {
		return nil, fmt.Errorf("%s: numStrs must be finite and >= 0", invalid)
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

	resolved := *source
	m := resolved.Mnemonic()
	mStr := resolved.SmoothedTrueRangeMnemonic()
	mUpper := resolved.UpperMnemonic()
	mLower := resolved.LowerMnemonic()
	mBand := resolved.BandMnemonic()

	return &UltimateChannel{
		params:           resolved,
		centerFilter:     newSmootherCore(resolved.Length),
		rangeFilter:      newSmootherCore(resolved.StrLength),
		mnemonic:         m,
		description:      "Ultimate Channel " + m,
		mnemonicStr:      mStr,
		descriptionStr:   "Ultimate Channel smoothed true range " + mStr,
		mnemonicUpper:    mUpper,
		descriptionUpper: "Ultimate Channel upper " + mUpper,
		mnemonicLower:    mLower,
		descriptionLower: "Ultimate Channel lower " + mLower,
		mnemonicBand:     mBand,
		descriptionBand:  "Ultimate Channel band " + mBand,
		barFunc:          barFunc,
		quoteFunc:        quoteFunc,
		tradeFunc:        tradeFunc,
		lastOutput:       unavailableOutput(),
	}, nil
}

// Reset clears streaming state while preserving configuration.
func (s *UltimateChannel) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()

	s.centerFilter.reset()
	s.rangeFilter.reset()
	s.samplesSeen = 0
	s.hasPreviousClose = false
	s.previousClose = 0.0
	s.lastOutput = unavailableOutput()
}

// Parameters returns a copy of the resolved parameters.
func (s *UltimateChannel) Parameters() Params {
	return s.params
}

// Length returns the configured center Ultimate Smoother critical period.
func (s *UltimateChannel) Length() float64 {
	return s.params.Length
}

// StrLength returns the configured true-range Ultimate Smoother critical period.
func (s *UltimateChannel) StrLength() float64 {
	return s.params.StrLength
}

// NumStrs returns the configured channel width multiplier.
func (s *UltimateChannel) NumStrs() float64 {
	return s.params.NumStrs
}

// WarmupBars returns 0 because both Ultimate Smoothers pass through their first three samples.
func (s *UltimateChannel) WarmupBars() int {
	return 0
}

// SamplesSeen returns the number of finite bars accepted since construction or Reset.
func (s *UltimateChannel) SamplesSeen() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.samplesSeen
}

// Center returns the latest published Ultimate Smoother center value.
func (s *UltimateChannel) Center() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.lastOutput.Center
}

// SmoothedTrueRange returns the latest published smoothed true range value.
func (s *UltimateChannel) SmoothedTrueRange() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.lastOutput.SmoothedTrueRange
}

// Upper returns the latest published upper channel value.
func (s *UltimateChannel) Upper() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.lastOutput.Upper
}

// Lower returns the latest published lower channel value.
func (s *UltimateChannel) Lower() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.lastOutput.Lower
}

// LastOutput returns the latest published ChannelOutput tuple.
func (s *UltimateChannel) LastOutput() ChannelOutput {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.lastOutput
}

// IsPrimed indicates whether at least one finite observation has been accepted.
func (s *UltimateChannel) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.samplesSeen >= 1
}

// State returns an immutable diagnostic snapshot of committed internal state.
func (s *UltimateChannel) State() UltimateChannelState {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return UltimateChannelState{
		AcceptedSamples:   s.samplesSeen,
		HasPreviousClose:  s.hasPreviousClose,
		PreviousClose:     s.previousClose,
		Center:            s.centerFilter.snapshot(),
		SmoothedTrueRange: s.rangeFilter.snapshot(),
	}
}

// Metadata describes the output data of the indicator.
func (s *UltimateChannel) Metadata() core.Metadata {
	return core.BuildMetadata(
		core.UltimateChannel,
		s.mnemonic,
		s.description,
		[]core.OutputText{
			{Mnemonic: s.mnemonic, Description: s.description},
			{Mnemonic: s.mnemonicStr, Description: s.descriptionStr},
			{Mnemonic: s.mnemonicUpper, Description: s.descriptionUpper},
			{Mnemonic: s.mnemonicLower, Description: s.descriptionLower},
			{Mnemonic: s.mnemonicBand, Description: s.descriptionBand},
		},
	)
}

func (s *UltimateChannel) tryUpdateComponents(
	centerSample float64,
	closePrice float64,
	highPrice float64,
	lowPrice float64,
) (ChannelOutput, error) {
	s.mu.Lock()
	defer s.mu.Unlock()

	if math.IsInf(centerSample, 0) || math.IsInf(closePrice, 0) || math.IsInf(highPrice, 0) || math.IsInf(lowPrice, 0) {
		return ChannelOutput{}, errors.New("sample values must be finite or NaN (missing sample)")
	}
	if math.IsNaN(centerSample) || math.IsNaN(closePrice) || math.IsNaN(highPrice) || math.IsNaN(lowPrice) {
		return unavailableOutput(), nil
	}
	if lowPrice > closePrice || closePrice > highPrice {
		return ChannelOutput{}, errors.New("bar must satisfy low <= close <= high")
	}

	var trueRange float64
	if !s.hasPreviousClose {
		trueRange = highPrice - lowPrice
	} else {
		trueHigh := math.Max(highPrice, s.previousClose)
		trueLow := math.Min(lowPrice, s.previousClose)
		trueRange = trueHigh - trueLow
	}
	if !isFiniteFloat(trueRange) {
		return ChannelOutput{}, errors.New("true range arithmetic overflowed")
	}

	centerValue, err := s.centerFilter.preview(centerSample)
	if err != nil {
		return ChannelOutput{}, err
	}
	strValue, err := s.rangeFilter.preview(trueRange)
	if err != nil {
		return ChannelOutput{}, err
	}

	displacement := float64(s.params.NumStrs * strValue)
	upperValue := centerValue + displacement
	lowerValue := centerValue - displacement
	if !isFiniteFloat(upperValue) || !isFiniteFloat(lowerValue) {
		return ChannelOutput{}, errors.New("channel displacement overflowed")
	}

	computed := ChannelOutput{
		Center:            centerValue,
		SmoothedTrueRange: strValue,
		Upper:             upperValue,
		Lower:             lowerValue,
	}

	s.centerFilter.commit(centerSample, centerValue)
	s.rangeFilter.commit(trueRange, strValue)
	s.previousClose = closePrice
	s.hasPreviousClose = true
	s.samplesSeen++
	s.lastOutput = computed

	return computed, nil
}

// TryUpdate feeds the next HLC observation and returns ChannelOutput or an error on invalid/overflowing input.
func (s *UltimateChannel) TryUpdate(closePrice, highPrice, lowPrice float64) (ChannelOutput, error) {
	return s.tryUpdateComponents(closePrice, closePrice, highPrice, lowPrice)
}

// Update feeds the next HLC observation and returns ChannelOutput, panicking on non-NaN invalid/overflowing input.
func (s *UltimateChannel) Update(closePrice, highPrice, lowPrice float64) ChannelOutput {
	computed, err := s.TryUpdate(closePrice, highPrice, lowPrice)
	if err != nil {
		panic(err)
	}
	return computed
}

func wrapEntity(timestamp time.Time, computed ChannelOutput) core.Output {
	const outputCount = 5
	output := make([]any, outputCount)
	output[0] = entities.Scalar{Time: timestamp, Value: computed.Center}
	output[1] = entities.Scalar{Time: timestamp, Value: computed.SmoothedTrueRange}
	output[2] = entities.Scalar{Time: timestamp, Value: computed.Upper}
	output[3] = entities.Scalar{Time: timestamp, Value: computed.Lower}
	if math.IsNaN(computed.Lower) || math.IsNaN(computed.Upper) {
		output[4] = outputs.NewEmptyBand(timestamp)
	} else {
		output[4] = outputs.NewBand(timestamp, computed.Lower, computed.Upper)
	}
	return output
}

func (s *UltimateChannel) mustUpdateComponents(
	centerSample float64,
	closePrice float64,
	highPrice float64,
	lowPrice float64,
) ChannelOutput {
	computed, err := s.tryUpdateComponents(centerSample, closePrice, highPrice, lowPrice)
	if err != nil {
		panic(err)
	}
	return computed
}

// UpdateScalar updates the indicator given the next scalar sample.
func (s *UltimateChannel) UpdateScalar(sample *entities.Scalar) core.Output {
	price := sample.Value
	return wrapEntity(sample.Time, s.mustUpdateComponents(price, price, price, price))
}

// UpdateBar updates the indicator given the next bar sample.
func (s *UltimateChannel) UpdateBar(sample *entities.Bar) core.Output {
	centerSample := s.barFunc(sample)
	return wrapEntity(sample.Time, s.mustUpdateComponents(centerSample, sample.Close, sample.High, sample.Low))
}

// UpdateQuote updates the indicator given the next quote sample.
func (s *UltimateChannel) UpdateQuote(sample *entities.Quote) core.Output {
	price := s.quoteFunc(sample)
	return wrapEntity(sample.Time, s.mustUpdateComponents(price, price, price, price))
}

// UpdateTrade updates the indicator given the next trade sample.
func (s *UltimateChannel) UpdateTrade(sample *entities.Trade) core.Output {
	price := s.tradeFunc(sample)
	return wrapEntity(sample.Time, s.mustUpdateComponents(price, price, price, price))
}
