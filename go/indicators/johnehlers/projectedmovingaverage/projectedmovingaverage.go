// Package projectedmovingaverage implements John F. Ehlers' Projected Moving Average (PMA)
// indicator (TASC March 2025).
package projectedmovingaverage

import (
	"errors"
	"fmt"
	"math"
	"sync"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
)

const slopeHistoryCapacity = 4

func isFiniteFloat(number float64) bool {
	return !math.IsNaN(number) && !math.IsInf(number, 0)
}

// ProjectedMovingAverageResult holds the five scalar outputs emitted per sample.
type ProjectedMovingAverageResult struct {
	Pma             float64
	Slope           float64
	Prediction      float64
	SlopePrediction float64
	Sma             float64
}

// ProjectedMovingAverageState holds an immutable diagnostic snapshot of committed internal state.
type ProjectedMovingAverageState struct {
	AcceptedSamples int
	ValidSlopes     int
	Pma             float64
	Slope           float64
	Prediction      float64
	SlopePrediction float64
	Sma             float64
}

func unavailableOutput() ProjectedMovingAverageResult {
	nanValue := math.NaN()
	return ProjectedMovingAverageResult{
		Pma:             nanValue,
		Slope:           nanValue,
		Prediction:      nanValue,
		SlopePrediction: nanValue,
		Sma:             nanValue,
	}
}

// ProjectedMovingAverage implements Ehlers' March 2025 Projected Moving Average (PMA) indicator.
type ProjectedMovingAverage struct {
	mu sync.RWMutex

	params                     Params
	mnemonic                   string
	description                string
	mnemonicSlope              string
	descriptionSlope           string
	mnemonicPrediction         string
	descriptionPrediction      string
	mnemonicSlopePrediction    string
	descriptionSlopePrediction string
	mnemonicSma                string
	descriptionSma             string

	priceRing   []float64
	nextSlot    int
	samplesSeen int
	slopeRing   [slopeHistoryCapacity]float64
	slopeHead   int
	validSlopes int
	lastOutput  ProjectedMovingAverageResult

	barFunc   entities.BarFunc
	quoteFunc entities.QuoteFunc
	tradeFunc entities.TradeFunc
}

// NewProjectedMovingAverageDefault creates an instance with Ehlers' March 2025 defaults (Length: 20).
func NewProjectedMovingAverageDefault() (*ProjectedMovingAverage, error) {
	return NewProjectedMovingAverage(DefaultParams())
}

// NewProjectedMovingAverageParams creates an instance from supplied parameters.
func NewProjectedMovingAverageParams(params *Params) (*ProjectedMovingAverage, error) {
	return NewProjectedMovingAverage(params)
}

// NewProjectedMovingAverage creates an instance using the supplied parameters.
func NewProjectedMovingAverage(params *Params) (*ProjectedMovingAverage, error) {
	const invalid = "invalid projected moving average parameters"

	source := DefaultParams()
	if params != nil {
		copied := *params
		source = &copied
	}

	if source.Length < 2 {
		return nil, fmt.Errorf("%s: length must be an integer >= 2", invalid)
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

	mnemonicValue := source.Mnemonic()
	mnemonicSlope := source.SlopeMnemonic()
	mnemonicPrediction := source.PredictionMnemonic()
	mnemonicSlopePrediction := source.SlopePredictionMnemonic()
	mnemonicSma := source.SmaMnemonic()

	instance := &ProjectedMovingAverage{
		params:                     *source,
		mnemonic:                   mnemonicValue,
		description:                "Projected moving average " + mnemonicValue,
		mnemonicSlope:              mnemonicSlope,
		descriptionSlope:           "Projected moving average slope " + mnemonicSlope,
		mnemonicPrediction:         mnemonicPrediction,
		descriptionPrediction:      "Projected moving average prediction " + mnemonicPrediction,
		mnemonicSlopePrediction:    mnemonicSlopePrediction,
		descriptionSlopePrediction: "Projected moving average slope prediction " + mnemonicSlopePrediction,
		mnemonicSma:                mnemonicSma,
		descriptionSma:             "Projected moving average SMA " + mnemonicSma,
		priceRing:                  make([]float64, source.Length),
		barFunc:                    barFunc,
		quoteFunc:                  quoteFunc,
		tradeFunc:                  tradeFunc,
	}
	instance.Reset()
	return instance, nil
}

// Reset clears the price ring, valid-slope history, and priming state while preserving parameters.
func (s *ProjectedMovingAverage) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()

	clear(s.priceRing)
	s.nextSlot = 0
	s.samplesSeen = 0
	clear(s.slopeRing[:])
	s.slopeHead = 0
	s.validSlopes = 0
	s.lastOutput = unavailableOutput()
}

// Parameters returns a copy of the configured parameters.
func (s *ProjectedMovingAverage) Parameters() Params {
	return s.params
}

// Length returns the configured regression and moving-average window length.
func (s *ProjectedMovingAverage) Length() int {
	return s.params.Length
}

// WarmupBars returns the number of leading NaNs in the core PMA, slope, and SMA outputs.
func (s *ProjectedMovingAverage) WarmupBars() int {
	return s.params.Length - 1
}

// PredictionWarmupBars returns the number of leading NaNs in the PMA prediction output.
func (s *ProjectedMovingAverage) PredictionWarmupBars() int {
	return s.params.Length + 1
}

// SlopePredictionWarmupBars returns the number of leading NaNs in the slope prediction output.
func (s *ProjectedMovingAverage) SlopePredictionWarmupBars() int {
	return s.params.Length + 3
}

// SamplesSeen returns the number of accepted finite samples processed so far.
func (s *ProjectedMovingAverage) SamplesSeen() int {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.samplesSeen
}

// IsPrimed indicates whether the core PMA, slope, and SMA outputs have a full price window.
func (s *ProjectedMovingAverage) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.samplesSeen >= s.params.Length
}

// IsPredictionPrimed indicates whether the PMA prediction output is primed.
func (s *ProjectedMovingAverage) IsPredictionPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.validSlopes >= 3
}

// IsSlopePredictionPrimed indicates whether the slope prediction output is primed.
func (s *ProjectedMovingAverage) IsSlopePredictionPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.validSlopes >= 5
}

// Value returns the latest primary PMA output value.
func (s *ProjectedMovingAverage) Value() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.lastOutput.Pma
}

// Pma returns the latest primary PMA output value.
func (s *ProjectedMovingAverage) Pma() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.lastOutput.Pma
}

// Slope returns the latest regression slope output value.
func (s *ProjectedMovingAverage) Slope() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.lastOutput.Slope
}

// Prediction returns the latest PMA prediction output value.
func (s *ProjectedMovingAverage) Prediction() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.lastOutput.Prediction
}

// SlopePrediction returns the latest slope prediction output value.
func (s *ProjectedMovingAverage) SlopePrediction() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.lastOutput.SlopePrediction
}

// Sma returns the latest companion SMA output value.
func (s *ProjectedMovingAverage) Sma() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.lastOutput.Sma
}

// Result returns the latest five-field output tuple.
func (s *ProjectedMovingAverage) Result() ProjectedMovingAverageResult {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.lastOutput
}

// State returns an immutable diagnostic snapshot of committed internal state.
func (s *ProjectedMovingAverage) State() ProjectedMovingAverageState {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return ProjectedMovingAverageState{
		AcceptedSamples: s.samplesSeen,
		ValidSlopes:     s.validSlopes,
		Pma:             s.lastOutput.Pma,
		Slope:           s.lastOutput.Slope,
		Prediction:      s.lastOutput.Prediction,
		SlopePrediction: s.lastOutput.SlopePrediction,
		Sma:             s.lastOutput.Sma,
	}
}

// Metadata describes the output data of the indicator.
func (s *ProjectedMovingAverage) Metadata() core.Metadata {
	return core.BuildMetadata(
		core.ProjectedMovingAverage,
		s.mnemonic,
		s.description,
		[]core.OutputText{
			{Mnemonic: s.mnemonic, Description: s.description},
			{Mnemonic: s.mnemonicSlope, Description: s.descriptionSlope},
			{Mnemonic: s.mnemonicPrediction, Description: s.descriptionPrediction},
			{Mnemonic: s.mnemonicSlopePrediction, Description: s.descriptionSlopePrediction},
			{Mnemonic: s.mnemonicSma, Description: s.descriptionSma},
		},
	)
}

// TryUpdate feeds the next scalar sample and returns ProjectedMovingAverageResult or an error on invalid/overflowing input.
func (s *ProjectedMovingAverage) TryUpdate(sample float64) (ProjectedMovingAverageResult, error) {
	s.mu.Lock()
	defer s.mu.Unlock()

	if math.IsInf(sample, 0) {
		return ProjectedMovingAverageResult{}, errors.New("input must be finite or NaN (missing sample)")
	}
	if math.IsNaN(sample) {
		return unavailableOutput(), nil
	}

	length := s.params.Length
	prospectiveNext := (s.nextSlot + 1) % length
	prospectiveCount := s.samplesSeen + 1
	if prospectiveCount < length {
		s.priceRing[s.nextSlot] = sample
		s.nextSlot = prospectiveNext
		s.samplesSeen = prospectiveCount
		s.lastOutput = unavailableOutput()
		return s.lastOutput, nil
	}

	realLength := float64(length)
	sx := 0.0
	sy := 0.0
	sxx := 0.0
	sxy := 0.0
	for count := 1; count <= length; count++ {
		var observed float64
		if count == 1 {
			observed = sample
		} else {
			ringIndex := (prospectiveNext + length - count) % length
			observed = s.priceRing[ringIndex]
		}
		realCount := float64(count)
		sx = float64(sx + realCount)
		sy = float64(sy + observed)
		sxx = float64(sxx + float64(realCount*realCount))
		sxy = float64(sxy + float64(realCount*observed))
	}

	numerator := float64(float64(realLength*sxy) - float64(sx*sy))
	denominator := float64(float64(realLength*sxx) - float64(sx*sx))
	slope := -numerator / denominator
	sma := sy / realLength
	pma := float64(sma + float64(float64(slope*realLength)/2.0))

	if !(isFiniteFloat(slope) && isFiniteFloat(sma) && isFiniteFloat(pma)) {
		return ProjectedMovingAverageResult{}, errors.New("projected moving average arithmetic overflowed")
	}

	var prediction float64
	if s.validSlopes >= 2 {
		slopeLagTwo := s.slopeRing[(s.slopeHead+2)%slopeHistoryCapacity]
		deltaSlope := float64(slope - slopeLagTwo)
		prediction = float64(pma + float64(float64(0.5*deltaSlope)*realLength))
		if !isFiniteFloat(prediction) {
			return ProjectedMovingAverageResult{}, errors.New("projected moving average prediction overflowed")
		}
	} else {
		prediction = math.NaN()
	}

	var slopePrediction float64
	if s.validSlopes >= 4 {
		slopeLagFour := s.slopeRing[s.slopeHead]
		slopePrediction = float64(float64(1.5*slope) - float64(0.5*slopeLagFour))
		if !isFiniteFloat(slopePrediction) {
			return ProjectedMovingAverageResult{}, errors.New("projected moving average slope prediction overflowed")
		}
	} else {
		slopePrediction = math.NaN()
	}

	computed := ProjectedMovingAverageResult{
		Pma:             pma,
		Slope:           slope,
		Prediction:      prediction,
		SlopePrediction: slopePrediction,
		Sma:             sma,
	}

	s.priceRing[s.nextSlot] = sample
	s.nextSlot = prospectiveNext
	s.samplesSeen = prospectiveCount
	s.slopeRing[s.slopeHead] = slope
	s.slopeHead = (s.slopeHead + 1) % slopeHistoryCapacity
	s.validSlopes++
	s.lastOutput = computed
	return computed, nil
}

// Update feeds the next sample and returns ProjectedMovingAverageResult, panicking on non-NaN invalid/overflowing input.
func (s *ProjectedMovingAverage) Update(sample float64) ProjectedMovingAverageResult {
	computed, err := s.TryUpdate(sample)
	if err != nil {
		panic(err)
	}
	return computed
}

func wrapEntity(timestamp time.Time, computed ProjectedMovingAverageResult) core.Output {
	return core.Output{
		entities.Scalar{Time: timestamp, Value: computed.Pma},
		entities.Scalar{Time: timestamp, Value: computed.Slope},
		entities.Scalar{Time: timestamp, Value: computed.Prediction},
		entities.Scalar{Time: timestamp, Value: computed.SlopePrediction},
		entities.Scalar{Time: timestamp, Value: computed.Sma},
	}
}

// UpdateScalar updates the indicator given the next scalar sample.
func (s *ProjectedMovingAverage) UpdateScalar(sample *entities.Scalar) core.Output {
	return wrapEntity(sample.Time, s.Update(sample.Value))
}

// UpdateBar updates the indicator given the next bar sample.
func (s *ProjectedMovingAverage) UpdateBar(sample *entities.Bar) core.Output {
	return wrapEntity(sample.Time, s.Update(s.barFunc(sample)))
}

// UpdateQuote updates the indicator given the next quote sample.
func (s *ProjectedMovingAverage) UpdateQuote(sample *entities.Quote) core.Output {
	return wrapEntity(sample.Time, s.Update(s.quoteFunc(sample)))
}

// UpdateTrade updates the indicator given the next trade sample.
func (s *ProjectedMovingAverage) UpdateTrade(sample *entities.Trade) core.Output {
	return wrapEntity(sample.Time, s.Update(s.tradeFunc(sample)))
}
