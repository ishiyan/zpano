// Package movingaveragedifferencehann implements John F. Ehlers' Moving Average Difference-Hann (MADH)
// indicator (Technical Analysis of Stocks & Commodities, November 2021).
package movingaveragedifferencehann

import (
	"errors"
	"fmt"
	"math"
	"sync"

	"zpano/entities"
	"zpano/indicators/core"
)

const (
	maxWindowLength  = 1_000_000
	degreesToRadians = math.Pi / 180.0
)

func isFiniteFloat(number float64) bool {
	return !math.IsNaN(number) && !math.IsInf(number, 0)
}

func buildHannKernel(windowLength int) ([]float64, float64) {
	weights := make([]float64, windowLength)
	coefficient := 0.0
	denominator := float64(windowLength + 1)
	for count := 1; count <= windowLength; count++ {
		angleRadians := (360.0 * float64(count) / denominator) * degreesToRadians
		weight := 1.0 - math.Cos(angleRadians)
		weights[count-1] = weight
		coefficient = coefficient + weight
	}
	return weights, coefficient
}

// MovingAverageDifferenceHannState holds an immutable diagnostic snapshot of committed internal MADH state.
type MovingAverageDifferenceHannState struct {
	ShortFilter float64
	LongFilter  float64
	Difference  float64
	Madh        float64
}

func emptyState() MovingAverageDifferenceHannState {
	nanValue := math.NaN()
	return MovingAverageDifferenceHannState{
		ShortFilter: nanValue,
		LongFilter:  nanValue,
		Difference:  nanValue,
		Madh:        0.0,
	}
}

// MovingAverageDifferenceHann implements Ehlers' Moving Average Difference-Hann (MADH) oscillator.
type MovingAverageDifferenceHann struct {
	mu sync.RWMutex
	core.LineIndicator

	params           Params
	longLength       int
	shortWeights     []float64
	shortCoefficient float64
	longWeights      []float64
	longCoefficient  float64

	prices        []float64
	priceCount    int
	nextIndex     int
	samplesSeen   int
	primed        bool
	persistedMadh float64
	currentValue  float64
	stateSnapshot MovingAverageDifferenceHannState
}

// NewMovingAverageDifferenceHannDefault creates an instance with Ehlers' November 2021 defaults (ShortLength: 8, DominantCycle: 27).
func NewMovingAverageDifferenceHannDefault() (*MovingAverageDifferenceHann, error) {
	return NewMovingAverageDifferenceHann(DefaultParams())
}

// NewMovingAverageDifferenceHannParams creates an instance from supplied parameters.
func NewMovingAverageDifferenceHannParams(params *Params) (*MovingAverageDifferenceHann, error) {
	return NewMovingAverageDifferenceHann(params)
}

// NewMovingAverageDifferenceHann creates an instance using the supplied parameters.
func NewMovingAverageDifferenceHann(params *Params) (*MovingAverageDifferenceHann, error) {
	const invalid = "invalid moving average difference hann parameters"

	if params == nil {
		return nil, fmt.Errorf("%s: params cannot be nil", invalid)
	}
	if params.ShortLength < 1 || params.ShortLength > maxWindowLength {
		return nil, fmt.Errorf("%s: shortLength must be a positive integer", invalid)
	}
	if !isFiniteFloat(params.DominantCycle) || params.DominantCycle < 1.0 {
		return nil, fmt.Errorf("%s: dominantCycle must be finite and at least 1.0", invalid)
	}

	combinedLength := float64(params.ShortLength) + params.DominantCycle/2.0
	if !isFiniteFloat(combinedLength) || combinedLength > float64(maxWindowLength) {
		return nil, fmt.Errorf("%s: derived longLength must be finite and within bounds", invalid)
	}
	longLength := int(math.Trunc(combinedLength))

	barComp := params.BarComponent
	if barComp == 0 {
		barComp = entities.DefaultBarComponent
	}
	quoteComp := params.QuoteComponent
	if quoteComp == 0 {
		quoteComp = entities.DefaultQuoteComponent
	}
	tradeComp := params.TradeComponent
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

	shortWeights, shortCoefficient := buildHannKernel(params.ShortLength)
	longWeights, longCoefficient := buildHannKernel(longLength)

	mnemonic := params.Mnemonic()
	description := "Moving Average Difference Hann " + mnemonic

	instance := &MovingAverageDifferenceHann{
		params:           *params,
		longLength:       longLength,
		shortWeights:     shortWeights,
		shortCoefficient: shortCoefficient,
		longWeights:      longWeights,
		longCoefficient:  longCoefficient,
		prices:           make([]float64, longLength),
		persistedMadh:    0.0,
		currentValue:     math.NaN(),
		stateSnapshot:    emptyState(),
	}
	instance.LineIndicator = core.NewLineIndicator(
		mnemonic,
		description,
		barFunc,
		quoteFunc,
		tradeFunc,
		instance.Update,
	)

	return instance, nil
}

// Reset clears all streaming state while preserving configuration and initial MADH(0).
func (s *MovingAverageDifferenceHann) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()

	clear(s.prices)
	s.priceCount = 0
	s.nextIndex = 0
	s.samplesSeen = 0
	s.primed = false
	s.persistedMadh = 0.0
	s.currentValue = math.NaN()
	s.stateSnapshot = emptyState()
}

// ShortLength returns the configured short Hann window length in bars.
func (s *MovingAverageDifferenceHann) ShortLength() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.params.ShortLength
}

// DominantCycle returns the configured design dominant cycle period in bars.
func (s *MovingAverageDifferenceHann) DominantCycle() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.params.DominantCycle
}

// LongLength returns the derived long Hann window length trunc(ShortLength + DominantCycle/2).
func (s *MovingAverageDifferenceHann) LongLength() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.longLength
}

// WarmupBars returns the number of leading unprimed observations (LongLength - 1).
func (s *MovingAverageDifferenceHann) WarmupBars() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.longLength - 1
}

// SamplesSeen returns the count of accepted finite observations processed so far.
func (s *MovingAverageDifferenceHann) SamplesSeen() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.samplesSeen
}

// Value returns the latest published MADH output (or NaN before priming).
func (s *MovingAverageDifferenceHann) Value() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.currentValue
}

// ShortFilter returns the latest complete normalized short Hann filter value (or NaN before ShortLength samples).
func (s *MovingAverageDifferenceHann) ShortFilter() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.stateSnapshot.ShortFilter
}

// LongFilter returns the latest complete normalized long Hann filter value (or NaN before LongLength samples).
func (s *MovingAverageDifferenceHann) LongFilter() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.stateSnapshot.LongFilter
}

// Difference returns the latest unscaled difference ShortFilter - LongFilter (or NaN before priming).
func (s *MovingAverageDifferenceHann) Difference() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.stateSnapshot.Difference
}

// IsPrimed indicates whether the full derived long Hann window has been accumulated.
func (s *MovingAverageDifferenceHann) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.primed
}

// State returns an immutable diagnostic snapshot of committed internal MADH state.
func (s *MovingAverageDifferenceHann) State() MovingAverageDifferenceHannState {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.stateSnapshot
}

// Metadata describes the output data of the indicator.
func (s *MovingAverageDifferenceHann) Metadata() core.Metadata {
	return core.BuildMetadata(
		core.MovingAverageDifferenceHann,
		s.LineIndicator.Mnemonic,
		s.LineIndicator.Description,
		[]core.OutputText{
			{Mnemonic: s.LineIndicator.Mnemonic, Description: s.LineIndicator.Description},
		},
	)
}

func (s *MovingAverageDifferenceHann) computeFilter(
	newestPrice float64,
	newCount int,
	writeIndex int,
	weights []float64,
	coefficient float64,
) (float64, error) {
	windowLength := len(weights)
	if newCount < windowLength {
		return math.NaN(), nil
	}

	total := 0.0 + weights[0]*newestPrice
	capacity := s.longLength
	for lag := 1; lag < windowLength; lag++ {
		ringIndex := (writeIndex + capacity - lag) % capacity
		total = total + weights[lag]*s.prices[ringIndex]
	}
	if !isFiniteFloat(total) {
		return math.NaN(), errors.New("weighted filter sum must be finite")
	}

	normalized := total
	if coefficient != 0.0 {
		normalized = total / coefficient
	}
	if !isFiniteFloat(normalized) {
		return math.NaN(), errors.New("normalized filter value must be finite")
	}
	return normalized, nil
}

// TryUpdate feeds the next scalar sample and returns the percentage MADH value or an error on invalid/overflowing input.
func (s *MovingAverageDifferenceHann) TryUpdate(sample float64) (float64, error) {
	s.mu.Lock()
	defer s.mu.Unlock()

	if math.IsInf(sample, 0) {
		return math.NaN(), errors.New("sample must be finite or NaN (missing sample)")
	}
	if math.IsNaN(sample) {
		return math.NaN(), nil
	}

	capacity := s.longLength
	writeIndex := s.nextIndex
	newCount := s.priceCount
	if newCount < capacity {
		newCount++
	}
	newNext := (writeIndex + 1) % capacity
	nowPrimed := newCount == capacity

	shortFilter, err := s.computeFilter(sample, newCount, writeIndex, s.shortWeights, s.shortCoefficient)
	if err != nil {
		return math.NaN(), err
	}
	longFilter, err := s.computeFilter(sample, newCount, writeIndex, s.longWeights, s.longCoefficient)
	if err != nil {
		return math.NaN(), err
	}

	difference := math.NaN()
	nextMadh := s.persistedMadh
	published := math.NaN()
	if nowPrimed {
		difference = shortFilter - longFilter
		if !isFiniteFloat(difference) {
			return math.NaN(), errors.New("MADH difference must be finite")
		}
		if longFilter != 0.0 {
			candidate := 100.0 * difference / longFilter
			if !isFiniteFloat(candidate) {
				return math.NaN(), errors.New("MADH output must be finite")
			}
			nextMadh = candidate
		}
		published = nextMadh
	}

	s.prices[writeIndex] = sample
	s.priceCount = newCount
	s.nextIndex = newNext
	s.samplesSeen++
	s.primed = nowPrimed
	s.persistedMadh = nextMadh
	s.currentValue = published
	s.stateSnapshot = MovingAverageDifferenceHannState{
		ShortFilter: shortFilter,
		LongFilter:  longFilter,
		Difference:  difference,
		Madh:        nextMadh,
	}

	return published, nil
}

// Update feeds the next scalar sample and returns the percentage MADH value, panicking on non-NaN invalid/overflowing input.
func (s *MovingAverageDifferenceHann) Update(sample float64) float64 {
	computed, err := s.TryUpdate(sample)
	if err != nil {
		panic(err)
	}
	return computed
}
