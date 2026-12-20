// Package fisheradaptiverelativestrengthindex implements Ehlers' FARSI
// from Cycle Analytics for Traders, listings 11-1 and 15-1.
package fisheradaptiverelativestrengthindex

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

// FisherAdaptiveRelativeStrengthIndex applies a Fisher transform to the roofed,
// half-cycle adaptive RSI.
type FisherAdaptiveRelativeStrengthIndex struct {
	mu sync.RWMutex

	params    Params
	required  int
	mnemonic  string
	barFunc   entities.BarFunc
	quoteFunc entities.QuoteFunc
	tradeFunc entities.TradeFunc
	cycle     *roofedautocorrelation.Estimator

	ratio, denominator float64
	base1, base2       float64
	count              int
	output             FisherOutput
}

// NewFisherAdaptiveRelativeStrengthIndexDefault creates FARSI with the reference defaults.
func NewFisherAdaptiveRelativeStrengthIndexDefault() (*FisherAdaptiveRelativeStrengthIndex, error) {
	return NewFisherAdaptiveRelativeStrengthIndex(nil)
}

// NewFisherAdaptiveRelativeStrengthIndex creates FARSI with the supplied parameters.
func NewFisherAdaptiveRelativeStrengthIndex(params *Params) (*FisherAdaptiveRelativeStrengthIndex, error) {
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
		params.HighpassPeriod, params.SmoothingPeriod, periodogramDecay, "FARSI")
	if err != nil {
		return nil, err
	}
	return &FisherAdaptiveRelativeStrengthIndex{
		params: *params, required: cycle.RequiredHistory(), mnemonic: params.Mnemonic(),
		barFunc: barFunc, quoteFunc: quoteFunc, tradeFunc: tradeFunc,
		cycle: cycle, output: unavailable(),
	}, nil
}

func unavailable() FisherOutput {
	nan := math.NaN()
	return FisherOutput{nan, nan, nan}
}

func isFinite(value float64) bool {
	return !math.IsNaN(value) && !math.IsInf(value, 0)
}

// Parameters returns a copy of the configuration.
func (s *FisherAdaptiveRelativeStrengthIndex) Parameters() Params {
	return s.params
}

// WarmupBars returns the number of accepted samples preceding the first output.
func (s *FisherAdaptiveRelativeStrengthIndex) WarmupBars() int {
	return s.required - 1
}

// SamplesSeen returns the number of accepted samples since reset.
func (s *FisherAdaptiveRelativeStrengthIndex) SamplesSeen() int {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.count
}

// IsPrimed reports whether the required history has been accepted.
func (s *FisherAdaptiveRelativeStrengthIndex) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.count >= s.required
}

// Output returns the most recent accepted output.
func (s *FisherAdaptiveRelativeStrengthIndex) Output() FisherOutput {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.output
}

// Reset restores zero prehistory while retaining the configuration.
func (s *FisherAdaptiveRelativeStrengthIndex) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()
	s.cycle.Reset()
	s.ratio, s.denominator, s.base1, s.base2 = 0, 0, 0, 0
	s.count, s.output = 0, unavailable()
}

// TryUpdate processes one sample and reports invalid input or arithmetic.
func (s *FisherAdaptiveRelativeStrengthIndex) TryUpdate(sample float64) (FisherOutput, error) {
	s.mu.Lock()
	defer s.mu.Unlock()

	if math.IsNaN(sample) {
		return unavailable(), nil
	}
	if math.IsInf(sample, 0) {
		return FisherOutput{}, errors.New("sample must be finite or NaN")
	}
	candidate, err := s.cycle.Prepare(sample)
	if err != nil {
		return FisherOutput{}, err
	}
	history, dominantCycle := candidate.History, candidate.DominantCycle
	lookbackLength := int(dominantCycle/2-1) + 1
	var up, down float64
	for j := range lookbackLength {
		newer, older := history[j], history[j+1]
		if newer > older {
			up += newer - older
		} else if newer < older {
			down += older - newer
		}
	}
	denominator := up + down
	ratio := s.ratio
	if denominator != 0 {
		ratio = up / denominator
	}
	base := s.base1
	if denominator != 0 && s.denominator != 0 {
		base = s.cycle.Smooth(ratio, s.ratio, s.base1, s.base2)
	}
	amplified := 1.5 * (2 * (base - 0.5))
	if !isFinite(denominator) || !isFinite(ratio) || !isFinite(base) || !isFinite(amplified) {
		return FisherOutput{}, errors.New("adaptive RSI arithmetic overflowed")
	}
	amplified = min(0.999, max(-0.999, amplified))
	value := 0.5 * math.Log((1+amplified)/(1-amplified))
	if !isFinite(value) {
		return FisherOutput{}, errors.New("Fisher transform arithmetic overflowed")
	}

	s.cycle.Commit(sample, candidate)
	s.denominator, s.ratio = denominator, ratio
	s.base2, s.base1 = s.base1, base
	s.count++
	if s.count >= s.required {
		s.output = FisherOutput{value, dominantCycle, float64(lookbackLength)}
	}
	return s.output, nil
}

// Update processes one sample, panicking on invalid input or arithmetic.
func (s *FisherAdaptiveRelativeStrengthIndex) Update(sample float64) FisherOutput {
	result, err := s.TryUpdate(sample)
	if err != nil {
		panic(err)
	}
	return result
}

// Metadata describes the oscillator and its two adaptive lengths.
func (s *FisherAdaptiveRelativeStrengthIndex) Metadata() core.Metadata {
	description := "Fisher Adaptive Relative Strength Index (FARSI) " + s.mnemonic
	suffix := s.mnemonic[len("farsi"):]
	return core.BuildMetadata(core.FisherAdaptiveRelativeStrengthIndex, s.mnemonic, description,
		[]core.OutputText{
			{Mnemonic: s.mnemonic, Description: description},
			{Mnemonic: "farsi-dc" + suffix, Description: "Dominant cycle in bars"},
			{Mnemonic: "farsi-lb" + suffix, Description: "RSI lookback length in bars"},
		})
}

func (s *FisherAdaptiveRelativeStrengthIndex) updateEntity(time time.Time, sample float64) core.Output {
	result := s.Update(sample)
	return core.Output{
		entities.Scalar{Time: time, Value: result.Value},
		entities.Scalar{Time: time, Value: result.DominantCycle},
		entities.Scalar{Time: time, Value: result.LookbackLength},
	}
}

// UpdateScalar processes a scalar and returns the three timestamped outputs.
func (s *FisherAdaptiveRelativeStrengthIndex) UpdateScalar(sample *entities.Scalar) core.Output {
	return s.updateEntity(sample.Time, sample.Value)
}

// UpdateBar processes the configured bar component.
func (s *FisherAdaptiveRelativeStrengthIndex) UpdateBar(sample *entities.Bar) core.Output {
	return s.updateEntity(sample.Time, s.barFunc(sample))
}

// UpdateQuote processes the configured quote component.
func (s *FisherAdaptiveRelativeStrengthIndex) UpdateQuote(sample *entities.Quote) core.Output {
	return s.updateEntity(sample.Time, s.quoteFunc(sample))
}

// UpdateTrade processes the configured trade component.
func (s *FisherAdaptiveRelativeStrengthIndex) UpdateTrade(sample *entities.Trade) core.Output {
	return s.updateEntity(sample.Time, s.tradeFunc(sample))
}
