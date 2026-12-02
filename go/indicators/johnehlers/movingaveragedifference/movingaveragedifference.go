// Package movingaveragedifference implements John F. Ehlers' Moving Average Difference (MAD) indicator
// (Technical Analysis of Stocks & Commodities, October 2021).
package movingaveragedifference

import (
	"errors"
	"fmt"
	"math"
	"sync"

	"zpano/entities"
	"zpano/indicators/core"
)

func isFiniteFloat(number float64) bool {
	return !math.IsNaN(number) && !math.IsInf(number, 0)
}

// MovingAverageDifferenceState holds an immutable diagnostic snapshot of committed internal MAD state.
type MovingAverageDifferenceState struct {
	ShortAverage float64
	LongAverage  float64
	Difference   float64
	Mad          float64
}

func emptyState() MovingAverageDifferenceState {
	nan := math.NaN()
	return MovingAverageDifferenceState{
		ShortAverage: nan,
		LongAverage:  nan,
		Difference:   nan,
		Mad:          nan,
	}
}

// MovingAverageDifference implements Ehlers' Moving Average Difference (MAD) percentage SMA spread oscillator.
type MovingAverageDifference struct {
	mu sync.RWMutex
	core.LineIndicator

	params        Params
	capacity      int
	prices        []float64
	priceCount    int
	nextIndex     int
	samplesSeen   int
	primed        bool
	currentValue  float64
	stateSnapshot MovingAverageDifferenceState
}

// NewMovingAverageDifferenceDefault creates an instance with Ehlers' October 2021 defaults (ShortLength: 8, LongLength: 23).
func NewMovingAverageDifferenceDefault() (*MovingAverageDifference, error) {
	return NewMovingAverageDifference(DefaultParams())
}

// NewMovingAverageDifferenceParams creates an instance from supplied parameters.
func NewMovingAverageDifferenceParams(params *Params) (*MovingAverageDifference, error) {
	return NewMovingAverageDifference(params)
}

// NewMovingAverageDifference creates an instance using the supplied parameters.
func NewMovingAverageDifference(params *Params) (*MovingAverageDifference, error) {
	const invalid = "invalid moving average difference parameters"

	if params == nil {
		return nil, fmt.Errorf("%s: params cannot be nil", invalid)
	}
	if params.ShortLength < 1 {
		return nil, fmt.Errorf("%s: shortLength must be a positive integer", invalid)
	}
	if params.LongLength < 1 {
		return nil, fmt.Errorf("%s: longLength must be a positive integer", invalid)
	}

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

	capacity := params.ShortLength
	if params.LongLength > capacity {
		capacity = params.LongLength
	}

	mnemonic := params.Mnemonic()
	description := "Moving Average Difference " + mnemonic

	instance := &MovingAverageDifference{
		params:        *params,
		capacity:      capacity,
		prices:        make([]float64, capacity),
		currentValue:  math.NaN(),
		stateSnapshot: emptyState(),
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

// Reset clears all streaming state while preserving configuration.
func (s *MovingAverageDifference) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()

	clear(s.prices)
	s.priceCount = 0
	s.nextIndex = 0
	s.samplesSeen = 0
	s.primed = false
	s.currentValue = math.NaN()
	s.stateSnapshot = emptyState()
}

// ShortLength returns the configured short SMA window length in bars.
func (s *MovingAverageDifference) ShortLength() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.params.ShortLength
}

// LongLength returns the configured long SMA window length in bars.
func (s *MovingAverageDifference) LongLength() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.params.LongLength
}

// WarmupBars returns the number of leading unprimed observations (max(ShortLength, LongLength) - 1).
func (s *MovingAverageDifference) WarmupBars() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.capacity - 1
}

// SamplesSeen returns the count of accepted finite observations processed so far.
func (s *MovingAverageDifference) SamplesSeen() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.samplesSeen
}

// Value returns the latest published MAD output (or NaN before priming or on zero denominator).
func (s *MovingAverageDifference) Value() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.currentValue
}

// ShortAverage returns the latest complete short SMA value (or NaN before ShortLength samples).
func (s *MovingAverageDifference) ShortAverage() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.stateSnapshot.ShortAverage
}

// LongAverage returns the latest complete long SMA value (or NaN before LongLength samples).
func (s *MovingAverageDifference) LongAverage() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.stateSnapshot.LongAverage
}

// Difference returns the latest unscaled difference ShortAverage - LongAverage (or NaN before priming).
func (s *MovingAverageDifference) Difference() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.stateSnapshot.Difference
}

// IsPrimed indicates whether both full SMA windows have been accumulated.
func (s *MovingAverageDifference) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.primed
}

// State returns an immutable diagnostic snapshot of committed internal MAD state.
func (s *MovingAverageDifference) State() MovingAverageDifferenceState {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.stateSnapshot
}

// Metadata describes the output data of the indicator.
func (s *MovingAverageDifference) Metadata() core.Metadata {
	return core.BuildMetadata(
		core.MovingAverageDifference,
		s.LineIndicator.Mnemonic,
		s.LineIndicator.Description,
		[]core.OutputText{
			{Mnemonic: s.LineIndicator.Mnemonic, Description: s.LineIndicator.Description},
		},
	)
}

func (s *MovingAverageDifference) computeAverage(
	newestPrice float64,
	newCount int,
	writeIndex int,
	windowLength int,
) (float64, error) {
	if newCount < windowLength {
		return math.NaN(), nil
	}

	sum := 0.0 + newestPrice
	capacity := s.capacity
	for lag := 1; lag < windowLength; lag++ {
		ringIndex := (writeIndex + capacity - lag) % capacity
		sum = sum + s.prices[ringIndex]
	}
	if !isFiniteFloat(sum) {
		return math.NaN(), errors.New("SMA sum must be finite")
	}

	return sum / float64(windowLength), nil
}

// TryUpdate feeds the next scalar sample and returns the percentage MAD value or an error on invalid/overflowing input.
func (s *MovingAverageDifference) TryUpdate(sample float64) (float64, error) {
	s.mu.Lock()
	defer s.mu.Unlock()

	if math.IsInf(sample, 0) {
		return math.NaN(), errors.New("sample must be finite or NaN (missing sample)")
	}
	if math.IsNaN(sample) {
		return math.NaN(), nil
	}

	capacity := s.capacity
	writeIndex := s.nextIndex
	newCount := s.priceCount
	if newCount < capacity {
		newCount++
	}
	newNext := (writeIndex + 1) % capacity
	nowPrimed := newCount == capacity

	shortAverage, err := s.computeAverage(sample, newCount, writeIndex, s.params.ShortLength)
	if err != nil {
		return math.NaN(), err
	}
	longAverage, err := s.computeAverage(sample, newCount, writeIndex, s.params.LongLength)
	if err != nil {
		return math.NaN(), err
	}

	difference := math.NaN()
	madValue := math.NaN()
	if nowPrimed {
		difference = shortAverage - longAverage
		if !isFiniteFloat(difference) {
			return math.NaN(), errors.New("MAD difference must be finite")
		}
		if longAverage != 0.0 {
			madValue = 100.0 * difference / longAverage
			if !isFiniteFloat(madValue) {
				return math.NaN(), errors.New("MAD output must be finite")
			}
		}
	}

	s.prices[writeIndex] = sample
	s.priceCount = newCount
	s.nextIndex = newNext
	s.samplesSeen++
	s.primed = nowPrimed
	s.currentValue = madValue
	s.stateSnapshot = MovingAverageDifferenceState{
		ShortAverage: shortAverage,
		LongAverage:  longAverage,
		Difference:   difference,
		Mad:          madValue,
	}

	return madValue, nil
}

// Update feeds the next scalar sample and returns the percentage MAD value, panicking on non-NaN invalid/overflowing input.
func (s *MovingAverageDifference) Update(sample float64) float64 {
	computed, err := s.TryUpdate(sample)
	if err != nil {
		panic(err)
	}
	return computed
}
