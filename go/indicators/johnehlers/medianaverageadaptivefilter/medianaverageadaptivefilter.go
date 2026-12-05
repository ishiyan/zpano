// Package medianaverageadaptivefilter implements John F. Ehlers' Median-Average Adaptive Filter (MAAF) indicator
// (Technical Analysis of Stocks & Commodities, March 2005).
package medianaverageadaptivefilter

import (
	"errors"
	"fmt"
	"math"
	"sync"

	"zpano/entities"
	"zpano/indicators/core"
)

const (
	searchLength        = 39
	warmupBars          = searchLength - 1
	minimumOutputLength = 3
	initialDiscrepancy  = 0.2
	priceHistoryLimit   = 4
)

func isFiniteFloat(number float64) bool {
	return !math.IsNaN(number) && !math.IsInf(number, 0)
}

func sortAscending(values []float64) {
	for outer := 1; outer < len(values); outer++ {
		current := values[outer]
		inner := outer - 1
		for inner >= 0 && values[inner] > current {
			values[inner+1] = values[inner]
			inner--
		}
		values[inner+1] = current
	}
}

// MedianAverageAdaptiveFilterState holds an immutable diagnostic snapshot of committed internal state.
type MedianAverageAdaptiveFilterState struct {
	SamplesSeen        int
	PreviousPrices     [priceHistoryLimit]float64
	PriceCount         int
	SmoothedHistory    [searchLength]float64
	SmoothedCount      int
	CandidateEMA       float64
	Filtered           float64
	SelectedLength     int
	HasSelectedLength  bool
	EvaluatedLength    int
	HasEvaluatedLength bool
	TrialCount         int
	Discrepancy        float64
	HasDiscrepancy     bool
	Alpha              float64
	HasAlpha           bool
}

// MedianAverageAdaptiveFilter implements Ehlers' Median-Average Adaptive Filter (MAAF) indicator.
type MedianAverageAdaptiveFilter struct {
	mu sync.RWMutex
	core.LineIndicator

	params Params

	prices             [priceHistoryLimit]float64
	priceCount         int
	smoothed           [searchLength]float64
	smoothedCount      int
	samplesSeen        int
	candidate          float64
	filtered           float64
	primed             bool
	currentValue       float64
	selectedLength     int
	hasSelectedLength  bool
	evaluatedLength    int
	hasEvaluatedLength bool
	trialCount         int
	discrepancy        float64
	hasDiscrepancy     bool
	alpha              float64
	hasAlpha           bool
}

// NewMedianAverageAdaptiveFilterDefault creates a MedianAverageAdaptiveFilter instance with Ehlers' March 2005 defaults.
func NewMedianAverageAdaptiveFilterDefault() (*MedianAverageAdaptiveFilter, error) {
	return NewMedianAverageAdaptiveFilter(DefaultParams())
}

// NewMedianAverageAdaptiveFilterParams creates a MedianAverageAdaptiveFilter instance from supplied parameters.
func NewMedianAverageAdaptiveFilterParams(params *Params) (*MedianAverageAdaptiveFilter, error) {
	return NewMedianAverageAdaptiveFilter(params)
}

// NewMedianAverageAdaptiveFilter creates a MedianAverageAdaptiveFilter instance using the supplied parameters.
func NewMedianAverageAdaptiveFilter(params *Params) (*MedianAverageAdaptiveFilter, error) {
	const invalid = "invalid median-average adaptive filter parameters"

	source := params
	if source == nil {
		source = DefaultParams()
	}

	if !isFiniteFloat(source.Threshold) || source.Threshold < 0.0 {
		return nil, fmt.Errorf("%s: threshold must be a finite nonnegative real number", invalid)
	}

	barComponent := source.BarComponent
	if barComponent == 0 {
		barComponent = entities.DefaultBarComponent
	}
	quoteComponent := source.QuoteComponent
	if quoteComponent == 0 {
		quoteComponent = entities.DefaultQuoteComponent
	}
	tradeComponent := source.TradeComponent
	if tradeComponent == 0 {
		tradeComponent = entities.DefaultTradeComponent
	}

	barFunc, err := entities.BarComponentFunc(barComponent)
	if err != nil {
		return nil, fmt.Errorf("%s: %w", invalid, err)
	}
	quoteFunc, err := entities.QuoteComponentFunc(quoteComponent)
	if err != nil {
		return nil, fmt.Errorf("%s: %w", invalid, err)
	}
	tradeFunc, err := entities.TradeComponentFunc(tradeComponent)
	if err != nil {
		return nil, fmt.Errorf("%s: %w", invalid, err)
	}

	mnemonic := source.Mnemonic()
	description := "Median-average adaptive filter " + mnemonic

	instance := &MedianAverageAdaptiveFilter{
		params:       *source,
		currentValue: math.NaN(),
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
func (s *MedianAverageAdaptiveFilter) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()

	s.prices = [priceHistoryLimit]float64{}
	s.priceCount = 0
	s.smoothed = [searchLength]float64{}
	s.smoothedCount = 0
	s.samplesSeen = 0
	s.candidate = 0.0
	s.filtered = 0.0
	s.primed = false
	s.currentValue = math.NaN()
	s.selectedLength = 0
	s.hasSelectedLength = false
	s.evaluatedLength = 0
	s.hasEvaluatedLength = false
	s.trialCount = 0
	s.discrepancy = 0.0
	s.hasDiscrepancy = false
	s.alpha = 0.0
	s.hasAlpha = false
}

// Threshold returns the configured relative discrepancy threshold.
func (s *MedianAverageAdaptiveFilter) Threshold() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.params.Threshold
}

// WarmupBars returns the number of initial unprimed NaN observations (38).
func (s *MedianAverageAdaptiveFilter) WarmupBars() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return warmupBars
}

// SamplesSeen returns the number of accepted finite observations processed so far.
func (s *MedianAverageAdaptiveFilter) SamplesSeen() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.samplesSeen
}

// Value returns the latest published MAAF output (or NaN while warming up).
func (s *MedianAverageAdaptiveFilter) Value() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.currentValue
}

// IsPrimed indicates whether the indicator has accumulated at least 39 valid observations.
func (s *MedianAverageAdaptiveFilter) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.primed
}

// State returns an immutable diagnostic snapshot of committed internal state.
func (s *MedianAverageAdaptiveFilter) State() MedianAverageAdaptiveFilterState {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return MedianAverageAdaptiveFilterState{
		SamplesSeen:        s.samplesSeen,
		PreviousPrices:     s.prices,
		PriceCount:         s.priceCount,
		SmoothedHistory:    s.smoothed,
		SmoothedCount:      s.smoothedCount,
		CandidateEMA:       s.candidate,
		Filtered:           s.filtered,
		SelectedLength:     s.selectedLength,
		HasSelectedLength:  s.hasSelectedLength,
		EvaluatedLength:    s.evaluatedLength,
		HasEvaluatedLength: s.hasEvaluatedLength,
		TrialCount:         s.trialCount,
		Discrepancy:        s.discrepancy,
		HasDiscrepancy:     s.hasDiscrepancy,
		Alpha:              s.alpha,
		HasAlpha:           s.hasAlpha,
	}
}

// Metadata describes the output data of the indicator.
func (s *MedianAverageAdaptiveFilter) Metadata() core.Metadata {
	return core.BuildMetadata(
		core.MedianAverageAdaptiveFilter,
		s.LineIndicator.Mnemonic,
		s.LineIndicator.Description,
		[]core.OutputText{
			{Mnemonic: s.LineIndicator.Mnemonic, Description: s.LineIndicator.Description},
		},
	)
}

// TryUpdate feeds the next scalar sample and returns the filtered value or an error on invalid/overflowing input.
func (s *MedianAverageAdaptiveFilter) TryUpdate(sample float64) (float64, error) {
	s.mu.Lock()
	defer s.mu.Unlock()

	if math.IsInf(sample, 0) {
		return math.NaN(), errors.New("sample must be finite or NaN (missing sample)")
	}
	if math.IsNaN(sample) {
		return math.NaN(), nil
	}

	barNumber := s.samplesSeen + 1
	var nextPrices [priceHistoryLimit]float64
	nextPrices[0] = sample
	for slot := 0; slot < priceHistoryLimit-1 && slot < s.priceCount; slot++ {
		nextPrices[slot+1] = s.prices[slot]
	}
	nextPriceCount := s.priceCount
	if nextPriceCount < priceHistoryLimit {
		nextPriceCount++
	}

	smooth := 0.0
	if barNumber >= priceHistoryLimit {
		smooth = (nextPrices[0] + 2.0*nextPrices[1] + 2.0*nextPrices[2] + nextPrices[3]) / 6.0
	}
	if !isFiniteFloat(smooth) {
		return math.NaN(), errors.New("non-finite smoother arithmetic; state was not changed")
	}

	var nextSmoothed [searchLength]float64
	nextSmoothed[0] = smooth
	for slot := 0; slot < searchLength-1 && slot < s.smoothedCount; slot++ {
		nextSmoothed[slot+1] = s.smoothed[slot]
	}
	nextSmoothedCount := s.smoothedCount
	if nextSmoothedCount < searchLength {
		nextSmoothedCount++
	}

	if barNumber < searchLength {
		s.prices = nextPrices
		s.priceCount = nextPriceCount
		s.smoothed = nextSmoothed
		s.smoothedCount = nextSmoothedCount
		s.samplesSeen = barNumber
		s.primed = false
		s.currentValue = math.NaN()
		return math.NaN(), nil
	}

	length := searchLength
	discrepancy := initialDiscrepancy
	previousCandidate := s.candidate
	candidate := previousCandidate
	evaluatedLength := 0
	hasEvaluatedLength := false
	trials := 0
	var scratch [searchLength]float64

	for discrepancy > s.params.Threshold {
		trialAlpha := 2.0 / (float64(length) + 1.0)
		copy(scratch[:length], nextSmoothed[:length])
		sortAscending(scratch[:length])
		medianValue := scratch[length/2]

		candidate = trialAlpha*smooth + (1.0-trialAlpha)*previousCandidate
		if !isFiniteFloat(candidate) {
			return math.NaN(), errors.New("non-finite trial EMA; state was not changed")
		}

		if medianValue != 0.0 {
			discrepancy = math.Abs(medianValue-candidate) / medianValue
			if !isFiniteFloat(discrepancy) {
				return math.NaN(), errors.New("non-finite discrepancy; state was not changed")
			}
		}
		evaluatedLength = length
		hasEvaluatedLength = true
		trials++
		length -= 2
		if length <= 0 {
			break
		}
	}

	selectedLength := length
	if selectedLength < minimumOutputLength {
		selectedLength = minimumOutputLength
	}
	outputAlpha := 2.0 / (float64(selectedLength) + 1.0)
	filtered := outputAlpha*smooth + (1.0-outputAlpha)*s.filtered
	if !isFiniteFloat(filtered) {
		return math.NaN(), errors.New("non-finite output EMA; state was not changed")
	}

	s.prices = nextPrices
	s.priceCount = nextPriceCount
	s.smoothed = nextSmoothed
	s.smoothedCount = nextSmoothedCount
	s.candidate = candidate
	s.filtered = filtered
	s.samplesSeen = barNumber
	s.primed = true
	s.currentValue = filtered
	s.selectedLength = selectedLength
	s.hasSelectedLength = true
	s.evaluatedLength = evaluatedLength
	s.hasEvaluatedLength = hasEvaluatedLength
	s.trialCount = trials
	s.discrepancy = discrepancy
	s.hasDiscrepancy = true
	s.alpha = outputAlpha
	s.hasAlpha = true

	return filtered, nil
}

// Update feeds the next scalar sample and returns the filtered value, panicking on non-NaN invalid/overflowing input.
func (s *MedianAverageAdaptiveFilter) Update(sample float64) float64 {
	computed, err := s.TryUpdate(sample)
	if err != nil {
		panic(err)
	}
	return computed
}
