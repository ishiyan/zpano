// Package adaptivecommoditychannelindex implements Ehlers' ADACCI
// from Cycle Analytics for Traders, Listing 11-3.
package adaptivecommoditychannelindex

import (
	"errors"
	"math"
	"sync"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
	"zpano/indicators/johnehlers/internal/roofedautocorrelation"
)

const periodogramDecay = 0.991

// CycleState holds the latest committed roofing and cycle diagnostics.
type CycleState = roofedautocorrelation.State

// State holds the latest committed diagnostics, including during warmup.
type State struct {
	Cycle                        CycleState
	LookbackLength               int
	RawRatio, Value, Denominator float64
	Mean, RMS                    float64
}

// AdaptiveCommodityChannelIndex smooths the historical-residual RMS CCI of
// roofed prices over the full estimated dominant cycle.
type AdaptiveCommodityChannelIndex struct {
	mu sync.RWMutex

	params    Params
	required  int
	mnemonic  string
	barFunc   entities.BarFunc
	quoteFunc entities.QuoteFunc
	tradeFunc entities.TradeFunc
	cycle     *roofedautocorrelation.Estimator

	meanHistory        []float64
	rms                float64
	ratio, denominator float64
	value1, value2     float64
	lookbackLength     int
	count              int
	output             AdaptiveOutput
}

// NewAdaptiveCommodityChannelIndexDefault creates ADACCI with the reference defaults.
func NewAdaptiveCommodityChannelIndexDefault() (*AdaptiveCommodityChannelIndex, error) {
	return NewAdaptiveCommodityChannelIndex(nil)
}

// NewAdaptiveCommodityChannelIndex creates ADACCI with the supplied parameters.
func NewAdaptiveCommodityChannelIndex(params *Params) (*AdaptiveCommodityChannelIndex, error) {
	if params == nil {
		params = DefaultParams()
	}
	bc, qc, tc := params.components()
	barFunc, err := entities.BarComponentFunc(bc)
	if err != nil {
		return nil, err
	}
	quoteFunc, err := entities.QuoteComponentFunc(qc)
	if err != nil {
		return nil, err
	}
	tradeFunc, err := entities.TradeComponentFunc(tc)
	if err != nil {
		return nil, err
	}

	cycle, err := roofedautocorrelation.New(params.MinPeriod, params.MaxPeriod, params.AveragingLength,
		params.HighpassPeriod, params.SmoothingPeriod, periodogramDecay, "ADACCI")
	if err != nil {
		return nil, err
	}
	return &AdaptiveCommodityChannelIndex{
		params: *params, required: max(cycle.RequiredHistory(), 2*params.MaxPeriod-1), mnemonic: params.Mnemonic(),
		barFunc: barFunc, quoteFunc: quoteFunc, tradeFunc: tradeFunc,
		cycle: cycle, meanHistory: make([]float64, params.MaxPeriod), lookbackLength: params.MinPeriod, output: unavailable(),
	}, nil
}

func unavailable() AdaptiveOutput {
	nan := math.NaN()
	return AdaptiveOutput{nan, nan, nan}
}

func isFinite(value float64) bool {
	return !math.IsNaN(value) && !math.IsInf(value, 0)
}

// Parameters returns a copy of the configuration.
func (s *AdaptiveCommodityChannelIndex) Parameters() Params {
	return s.params
}

// WarmupBars returns the number of accepted samples preceding the first output.
func (s *AdaptiveCommodityChannelIndex) WarmupBars() int {
	return s.required - 1
}

// SamplesSeen returns the number of accepted samples since reset.
func (s *AdaptiveCommodityChannelIndex) SamplesSeen() int {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.count
}

// IsPrimed reports whether the required history has been accepted.
func (s *AdaptiveCommodityChannelIndex) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.count >= s.required
}

// Output returns the most recent accepted output.
func (s *AdaptiveCommodityChannelIndex) Output() AdaptiveOutput {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.output
}

// State returns a snapshot of the latest committed diagnostics.
func (s *AdaptiveCommodityChannelIndex) State() State {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return State{
		Cycle:          s.cycle.State(),
		LookbackLength: s.lookbackLength,
		RawRatio:       s.ratio,
		Value:          s.value1,
		Denominator:    s.denominator,
		Mean:           s.meanHistory[0],
		RMS:            s.rms,
	}
}

// Reset restores zero prehistory while retaining the configuration.
func (s *AdaptiveCommodityChannelIndex) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()
	s.cycle.Reset()
	clear(s.meanHistory)
	s.rms = 0
	s.ratio, s.denominator, s.value1, s.value2 = 0, 0, 0, 0
	s.lookbackLength = s.params.MinPeriod
	s.count, s.output = 0, unavailable()
}

// TryUpdate processes one sample and reports invalid input or arithmetic.
func (s *AdaptiveCommodityChannelIndex) TryUpdate(sample float64) (AdaptiveOutput, error) {
	s.mu.Lock()
	defer s.mu.Unlock()

	if math.IsNaN(sample) {
		return unavailable(), nil
	}
	if math.IsInf(sample, 0) {
		return AdaptiveOutput{}, errors.New("sample must be finite or NaN")
	}
	candidate, err := s.cycle.Prepare(sample)
	if err != nil {
		return AdaptiveOutput{}, err
	}
	history, dominantCycle := candidate.History, candidate.DominantCycle
	lookbackLength := int(math.Floor(dominantCycle-1)) + 1
	var mean float64
	for _, filtered := range history[:lookbackLength] {
		mean += filtered
	}
	// The listing uses the real period as the divisor.
	mean /= dominantCycle

	deviation := history[0] - mean
	energy := deviation * deviation
	for index := 1; index < lookbackLength; index++ {
		// Earlier prices are paired with the means computed on those bars.
		residual := history[index] - s.meanHistory[index-1]
		energy += residual * residual
	}
	rms := math.Sqrt(energy / dominantCycle)
	denominator := 0.015 * rms
	ratio := s.ratio
	if denominator != 0 {
		ratio = deviation / denominator
	}
	value := s.cycle.Smooth(ratio, s.ratio, s.value1, s.value2)
	if !isFinite(mean) || !isFinite(rms) || !isFinite(denominator) || !isFinite(ratio) || !isFinite(value) {
		return AdaptiveOutput{}, errors.New("adaptive CCI arithmetic overflowed")
	}

	s.cycle.Commit(sample, candidate)
	copy(s.meanHistory[1:], s.meanHistory)
	s.meanHistory[0] = mean
	s.rms = rms
	s.denominator, s.ratio = denominator, ratio
	s.value2, s.value1 = s.value1, value
	s.lookbackLength = lookbackLength
	s.count++
	if s.count >= s.required {
		s.output = AdaptiveOutput{value, dominantCycle, float64(lookbackLength)}
	}
	return s.output, nil
}

// Update processes one sample, panicking on invalid input or arithmetic.
func (s *AdaptiveCommodityChannelIndex) Update(sample float64) AdaptiveOutput {
	result, err := s.TryUpdate(sample)
	if err != nil {
		panic(err)
	}
	return result
}

// Metadata describes the oscillator and its two adaptive lengths.
func (s *AdaptiveCommodityChannelIndex) Metadata() core.Metadata {
	description := "Adaptive Commodity Channel Index (ADACCI) " + s.mnemonic
	suffix := s.mnemonic[len("adacci"):]
	return core.BuildMetadata(core.AdaptiveCommodityChannelIndex, s.mnemonic, description,
		[]core.OutputText{
			{Mnemonic: s.mnemonic, Description: description},
			{Mnemonic: "adacci-dc" + suffix, Description: "Dominant cycle in bars"},
			{Mnemonic: "adacci-lb" + suffix, Description: "CCI lookback length in bars"},
		})
}

func (s *AdaptiveCommodityChannelIndex) updateEntity(time time.Time, sample float64) core.Output {
	result := s.Update(sample)
	return core.Output{
		entities.Scalar{Time: time, Value: result.Value},
		entities.Scalar{Time: time, Value: result.DominantCycle},
		entities.Scalar{Time: time, Value: result.LookbackLength},
	}
}

// UpdateScalar processes a scalar and returns the three timestamped outputs.
func (s *AdaptiveCommodityChannelIndex) UpdateScalar(sample *entities.Scalar) core.Output {
	return s.updateEntity(sample.Time, sample.Value)
}

// UpdateBar processes the configured bar component.
func (s *AdaptiveCommodityChannelIndex) UpdateBar(sample *entities.Bar) core.Output {
	return s.updateEntity(sample.Time, s.barFunc(sample))
}

// UpdateQuote processes the configured quote component.
func (s *AdaptiveCommodityChannelIndex) UpdateQuote(sample *entities.Quote) core.Output {
	return s.updateEntity(sample.Time, s.quoteFunc(sample))
}

// UpdateTrade processes the configured trade component.
func (s *AdaptiveCommodityChannelIndex) UpdateTrade(sample *entities.Trade) core.Output {
	return s.updateEntity(sample.Time, s.tradeFunc(sample))
}
