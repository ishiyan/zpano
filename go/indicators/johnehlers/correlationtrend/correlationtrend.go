// Package correlationtrend implements John F. Ehlers' Correlation Trend (CORT)
// indicator ("Correlation As A Trend Indicator", TASC May 2020).
package correlationtrend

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

// CorrelationTrendState holds an immutable diagnostic snapshot of committed internal state.
type CorrelationTrendState struct {
	SumX              float64
	SumY              float64
	SumXX             float64
	SumXY             float64
	SumYY             float64
	Numerator         float64
	PriceVarianceTerm float64
	TimeVarianceTerm  float64
	Correlation       float64
	VarianceValid     bool
}

func emptyState() CorrelationTrendState {
	nan := math.NaN()
	return CorrelationTrendState{
		SumX:              nan,
		SumY:              nan,
		SumXX:             nan,
		SumXY:             nan,
		SumYY:             nan,
		Numerator:         nan,
		PriceVarianceTerm: nan,
		TimeVarianceTerm:  nan,
		Correlation:       nan,
		VarianceValid:     false,
	}
}

// CorrelationTrend implements Ehlers' May 2020 Correlation Trend (CORT) indicator.
type CorrelationTrend struct {
	mu sync.RWMutex
	core.LineIndicator

	parameters Params
	prices     []float64
	priceCount int
	nextSlot   int

	samplesSeen       int
	primed            bool
	storedCorrelation float64
	currentValue      float64
	stateSnapshot     CorrelationTrendState
}

// NewCorrelationTrendDefault creates an instance with Ehlers' May 2020 defaults (Length: 20).
func NewCorrelationTrendDefault() (*CorrelationTrend, error) {
	return NewCorrelationTrend(DefaultParams())
}

// NewCorrelationTrendParams creates an instance from supplied parameters.
func NewCorrelationTrendParams(params *Params) (*CorrelationTrend, error) {
	return NewCorrelationTrend(params)
}

// NewCorrelationTrend creates an instance using the supplied parameters.
func NewCorrelationTrend(params *Params) (*CorrelationTrend, error) {
	const invalid = "invalid correlation trend parameters"

	if params == nil {
		return nil, fmt.Errorf("%s: params cannot be nil", invalid)
	}
	if params.Length < 1 {
		return nil, fmt.Errorf("%s: length must be a positive integer", invalid)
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

	mnemonic := params.Mnemonic()
	description := "Correlation trend " + mnemonic

	instance := &CorrelationTrend{
		parameters:    *params,
		prices:        make([]float64, params.Length),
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

// Reset clears observed price history and restores initial zero stored correlation.
func (s *CorrelationTrend) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()

	clear(s.prices)
	s.priceCount = 0
	s.nextSlot = 0
	s.samplesSeen = 0
	s.primed = false
	s.storedCorrelation = 0.0
	s.currentValue = math.NaN()
	s.stateSnapshot = emptyState()
}

// Parameters returns a copy of the configured parameters.
func (s *CorrelationTrend) Parameters() Params {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.parameters
}

// Length returns the configured trailing price window length in bars.
func (s *CorrelationTrend) Length() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.parameters.Length
}

// WarmupBars returns the number of leading unprimed observations (Length - 1).
func (s *CorrelationTrend) WarmupBars() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.parameters.Length - 1
}

// SamplesSeen returns the count of accepted finite observations processed so far.
func (s *CorrelationTrend) SamplesSeen() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.samplesSeen
}

// Value returns the latest published Correlation Trend output (or NaN before priming).
func (s *CorrelationTrend) Value() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.currentValue
}

// IsPrimed indicates whether at least Length finite observations have been processed.
func (s *CorrelationTrend) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.primed
}

// State returns an immutable diagnostic snapshot of committed internal state.
func (s *CorrelationTrend) State() CorrelationTrendState {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.stateSnapshot
}

// Metadata describes the output data of the indicator.
func (s *CorrelationTrend) Metadata() core.Metadata {
	return core.BuildMetadata(
		core.CorrelationTrend,
		s.LineIndicator.Mnemonic,
		s.LineIndicator.Description,
		[]core.OutputText{
			{Mnemonic: s.LineIndicator.Mnemonic, Description: s.LineIndicator.Description},
		},
	)
}

// TryUpdate feeds the next scalar sample and returns the Correlation Trend value or an error on invalid/overflowing input.
func (s *CorrelationTrend) TryUpdate(sample float64) (float64, error) {
	s.mu.Lock()
	defer s.mu.Unlock()

	if math.IsInf(sample, 0) {
		return math.NaN(), errors.New("sample must be finite or NaN (missing sample)")
	}
	if math.IsNaN(sample) {
		return math.NaN(), nil
	}

	length := s.parameters.Length
	writeSlot := s.nextSlot
	newCount := s.priceCount
	if newCount < length {
		newCount++
	}
	newNext := (writeSlot + 1) % length

	if newCount < length {
		s.prices[writeSlot] = sample
		s.priceCount = newCount
		s.nextSlot = newNext
		s.samplesSeen++
		s.primed = false
		s.currentValue = math.NaN()
		return math.NaN(), nil
	}

	sumX := 0.0
	sumY := 0.0
	sumXX := 0.0
	sumXY := 0.0
	sumYY := 0.0
	for lag := 0; lag < length; lag++ {
		sampleX := sample
		if lag > 0 {
			sampleX = s.prices[(writeSlot+length-lag)%length]
		}
		sampleY := -float64(lag)
		sumX = sumX + sampleX
		sumY = sumY + sampleY
		sumXX = sumXX + sampleX*sampleX
		sumXY = sumXY + sampleX*sampleY
		sumYY = sumYY + sampleY*sampleY
	}

	realLength := float64(length)
	priceVariance := realLength*sumXX - sumX*sumX
	timeVariance := realLength*sumYY - sumY*sumY
	numerator := realLength*sumXY - sumX*sumY
	if !isFiniteFloat(sumX) ||
		!isFiniteFloat(sumY) ||
		!isFiniteFloat(sumXX) ||
		!isFiniteFloat(sumXY) ||
		!isFiniteFloat(sumYY) ||
		!isFiniteFloat(priceVariance) ||
		!isFiniteFloat(timeVariance) ||
		!isFiniteFloat(numerator) {
		return math.NaN(), errors.New("correlation sums and variance terms must remain finite")
	}

	correlation := s.storedCorrelation
	varianceValid := priceVariance > 0.0 && timeVariance > 0.0
	if varianceValid {
		product := priceVariance * timeVariance
		if !isFiniteFloat(product) || product <= 0.0 {
			return math.NaN(), errors.New("positive variance product must be finite and resolvable")
		}
		correlation = numerator / math.Sqrt(product)
		if !isFiniteFloat(correlation) {
			return math.NaN(), errors.New("normalized correlation must remain finite")
		}
	}

	s.prices[writeSlot] = sample
	s.priceCount = newCount
	s.nextSlot = newNext
	s.samplesSeen++
	s.primed = true
	s.storedCorrelation = correlation
	s.currentValue = correlation
	s.stateSnapshot = CorrelationTrendState{
		SumX:              sumX,
		SumY:              sumY,
		SumXX:             sumXX,
		SumXY:             sumXY,
		SumYY:             sumYY,
		Numerator:         numerator,
		PriceVarianceTerm: priceVariance,
		TimeVarianceTerm:  timeVariance,
		Correlation:       correlation,
		VarianceValid:     varianceValid,
	}

	return correlation, nil
}

// Update feeds the next scalar sample and returns the Correlation Trend value, panicking on non-NaN invalid/overflowing input.
func (s *CorrelationTrend) Update(sample float64) float64 {
	computed, err := s.TryUpdate(sample)
	if err != nil {
		panic(err)
	}
	return computed
}
