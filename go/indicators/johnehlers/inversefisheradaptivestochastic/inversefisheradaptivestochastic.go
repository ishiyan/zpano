// Package inversefisheradaptivestochastic implements Ehlers' IFAST
// from Cycle Analytics for Traders, listings 11-2 and 15-2.
package inversefisheradaptivestochastic

import (
	"errors"
	"math"
	"sync"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
	"zpano/indicators/johnehlers/internal/roofedautocorrelation"
)

const periodogramDecay = 0.995

// InverseFisherAdaptiveStochastic applies an inverse Fisher transform to the
// roofed, full-cycle adaptive Stochastic.
type InverseFisherAdaptiveStochastic struct {
	mu sync.RWMutex

	params    Params
	required  int
	mnemonic  string
	barFunc   entities.BarFunc
	quoteFunc entities.QuoteFunc
	tradeFunc entities.TradeFunc
	cycle     *roofedautocorrelation.Estimator

	ratio, previousValue float64
	base1, base2         float64
	count                int
	output               InverseFisherOutput
}

// NewInverseFisherAdaptiveStochasticDefault creates IFAST with the reference defaults.
func NewInverseFisherAdaptiveStochasticDefault() (*InverseFisherAdaptiveStochastic, error) {
	return NewInverseFisherAdaptiveStochastic(nil)
}

// NewInverseFisherAdaptiveStochastic creates IFAST with the supplied parameters.
func NewInverseFisherAdaptiveStochastic(params *Params) (*InverseFisherAdaptiveStochastic, error) {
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
		params.HighpassPeriod, params.SmoothingPeriod, periodogramDecay, "IFAST")
	if err != nil {
		return nil, err
	}
	return &InverseFisherAdaptiveStochastic{
		params: *params, required: cycle.RequiredHistory(), mnemonic: params.Mnemonic(),
		barFunc: barFunc, quoteFunc: quoteFunc, tradeFunc: tradeFunc,
		cycle: cycle, output: unavailable(),
	}, nil
}

func unavailable() InverseFisherOutput {
	nan := math.NaN()
	return InverseFisherOutput{nan, nan, nan, nan}
}

func isFinite(value float64) bool {
	return !math.IsNaN(value) && !math.IsInf(value, 0)
}

// Parameters returns a copy of the configuration.
func (s *InverseFisherAdaptiveStochastic) Parameters() Params {
	return s.params
}

// WarmupBars returns the number of accepted samples preceding the first output.
func (s *InverseFisherAdaptiveStochastic) WarmupBars() int {
	return s.required - 1
}

// SamplesSeen returns the number of accepted samples since reset.
func (s *InverseFisherAdaptiveStochastic) SamplesSeen() int {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.count
}

// IsPrimed reports whether the required history has been accepted.
func (s *InverseFisherAdaptiveStochastic) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.count >= s.required
}

// Output returns the most recent accepted output.
func (s *InverseFisherAdaptiveStochastic) Output() InverseFisherOutput {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.output
}

// Reset restores zero prehistory while retaining the configuration.
func (s *InverseFisherAdaptiveStochastic) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()
	s.cycle.Reset()
	s.ratio, s.previousValue, s.base1, s.base2 = 0, 0, 0, 0
	s.count, s.output = 0, unavailable()
}

// TryUpdate processes one sample and reports invalid input or arithmetic.
func (s *InverseFisherAdaptiveStochastic) TryUpdate(sample float64) (InverseFisherOutput, error) {
	s.mu.Lock()
	defer s.mu.Unlock()

	if math.IsNaN(sample) {
		return unavailable(), nil
	}
	if math.IsInf(sample, 0) {
		return InverseFisherOutput{}, errors.New("sample must be finite or NaN")
	}
	candidate, err := s.cycle.Prepare(sample)
	if err != nil {
		return InverseFisherOutput{}, err
	}
	history, dominantCycle := candidate.History, candidate.DominantCycle
	lookbackLength := int(math.Floor(dominantCycle-1)) + 1
	highest, lowest := history[0], history[0]
	for j := range lookbackLength {
		highest = max(highest, history[j])
		lowest = min(lowest, history[j])
	}
	denominator := highest - lowest
	ratio := s.ratio
	if denominator != 0 {
		ratio = (history[0] - lowest) / denominator
	}
	base := s.cycle.Smooth(ratio, s.ratio, s.base1, s.base2)
	if !isFinite(denominator) || !isFinite(ratio) || !isFinite(base) {
		return InverseFisherOutput{}, errors.New("adaptive Stochastic arithmetic overflowed")
	}

	exponent := 2.0 * 3.0 * (2.0 * (base - 0.5))
	if !isFinite(exponent) {
		return InverseFisherOutput{}, errors.New("inverse Fisher transform arithmetic overflowed")
	}
	value := 1.0
	if exponent <= 700.0 {
		exponential := math.Exp(exponent)
		value = (exponential - 1.0) / (exponential + 1.0)
	}
	// The trigger uses the prior transform even when that bar was still warming up.
	trigger := 0.9 * s.previousValue

	s.cycle.Commit(sample, candidate)
	s.ratio, s.previousValue = ratio, value
	s.base2, s.base1 = s.base1, base
	s.count++
	if s.count >= s.required {
		s.output = InverseFisherOutput{value, trigger, dominantCycle, float64(lookbackLength)}
	}
	return s.output, nil
}

// Update processes one sample, panicking on invalid input or arithmetic.
func (s *InverseFisherAdaptiveStochastic) Update(sample float64) InverseFisherOutput {
	result, err := s.TryUpdate(sample)
	if err != nil {
		panic(err)
	}
	return result
}

// Metadata describes the oscillator, trigger, and adaptive lengths.
func (s *InverseFisherAdaptiveStochastic) Metadata() core.Metadata {
	description := "Inverse Fisher Adaptive Stochastic (IFAST) " + s.mnemonic
	suffix := s.mnemonic[len("ifast"):]
	return core.BuildMetadata(core.InverseFisherAdaptiveStochastic, s.mnemonic, description,
		[]core.OutputText{
			{Mnemonic: s.mnemonic, Description: description},
			{Mnemonic: "ifast-trig" + suffix, Description: "Delayed inverse Fisher trigger"},
			{Mnemonic: "ifast-dc" + suffix, Description: "Dominant cycle in bars"},
			{Mnemonic: "ifast-lb" + suffix, Description: "Stochastic lookback length in bars"},
		})
}

func (s *InverseFisherAdaptiveStochastic) updateEntity(time time.Time, sample float64) core.Output {
	result := s.Update(sample)
	return core.Output{
		entities.Scalar{Time: time, Value: result.Value},
		entities.Scalar{Time: time, Value: result.Trigger},
		entities.Scalar{Time: time, Value: result.DominantCycle},
		entities.Scalar{Time: time, Value: result.LookbackLength},
	}
}

// UpdateScalar processes a scalar and returns the four timestamped outputs.
func (s *InverseFisherAdaptiveStochastic) UpdateScalar(sample *entities.Scalar) core.Output {
	return s.updateEntity(sample.Time, sample.Value)
}

// UpdateBar processes the configured bar component.
func (s *InverseFisherAdaptiveStochastic) UpdateBar(sample *entities.Bar) core.Output {
	return s.updateEntity(sample.Time, s.barFunc(sample))
}

// UpdateQuote processes the configured quote component.
func (s *InverseFisherAdaptiveStochastic) UpdateQuote(sample *entities.Quote) core.Output {
	return s.updateEntity(sample.Time, s.quoteFunc(sample))
}

// UpdateTrade processes the configured trade component.
func (s *InverseFisherAdaptiveStochastic) UpdateTrade(sample *entities.Trade) core.Output {
	return s.updateEntity(sample.Time, s.tradeFunc(sample))
}
