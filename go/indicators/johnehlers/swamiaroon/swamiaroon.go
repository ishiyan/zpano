// Package swamiaroon implements Ehlers' TradeStation Swami Aroon.
package swamiaroon

import (
	"errors"
	"math"
	"slices"
	"sync"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
	"zpano/indicators/core/outputs"
)

const (
	minPeriod = 4
	maxPeriod = 60
)

// SwamiAroon streams the TradeStation Aroon trend direction over a range of periods.
type SwamiAroon struct {
	mu          sync.RWMutex
	params      Params
	mnemonic    string
	highHistory [maxPeriod + 1]float64
	lowHistory  [maxPeriod + 1]float64
	count       int
	highAge     int
	lowAge      int
}

// NewSwamiAroon creates SWAARO with the supplied parameters.
// Nil selects the TradeStation defaults.
func NewSwamiAroon(params *Params) (*SwamiAroon, error) {
	if params == nil {
		params = DefaultParams()
	}
	if params.MinPeriod < minPeriod || params.MaxPeriod < params.MinPeriod || params.MaxPeriod > maxPeriod {
		return nil, errors.New("require 4 <= minPeriod <= maxPeriod <= 60")
	}
	return &SwamiAroon{params: *params, mnemonic: params.Mnemonic()}, nil
}

// Parameters returns a copy of the display configuration.
func (s *SwamiAroon) Parameters() Params { return s.params }

// WarmupBars returns the number of accepted samples preceding the first column.
func (s *SwamiAroon) WarmupBars() int { return maxPeriod }

// SamplesSeen returns the number of accepted samples since reset.
func (s *SwamiAroon) SamplesSeen() int {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.count
}

// IsPrimed reports whether the full calculation bank has enough history.
func (s *SwamiAroon) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.count > maxPeriod
}

// Reset clears the history and both retained extrema ages.
func (s *SwamiAroon) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()
	clear(s.highHistory[:])
	clear(s.lowHistory[:])
	s.count = 0
	s.highAge = 0
	s.lowAge = 0
}

// Metadata describes the Aroon heatmap output.
func (s *SwamiAroon) Metadata() core.Metadata {
	description := "Swami Aroon (SWAARO) " + s.mnemonic
	return core.BuildMetadata(core.SwamiAroon, s.mnemonic, description,
		[]core.OutputText{{Mnemonic: s.mnemonic, Description: description}})
}

// TryUpdate consumes a scalar price as the close, high, and low.
func (s *SwamiAroon) TryUpdate(sample float64, t time.Time) (*outputs.Heatmap, error) {
	return s.TryUpdateHLC(sample, sample, sample, t)
}

// TryUpdateHLC consumes one observation and returns its Aroon heatmap column.
func (s *SwamiAroon) TryUpdateHLC(close, high, low float64, t time.Time) (*outputs.Heatmap, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	if math.IsInf(close, 0) || math.IsInf(high, 0) || math.IsInf(low, 0) {
		return nil, errors.New("prices must be finite or NaN")
	}

	minimum, maximum := s.params.MinPeriod, s.params.MaxPeriod
	if math.IsNaN(close) || math.IsNaN(high) || math.IsNaN(low) {
		return outputs.NewEmptyHeatmap(t, float64(minimum), float64(maximum), 1), nil
	}
	if close < low || close > high {
		return nil, errors.New("require low <= close <= high")
	}

	copy(s.highHistory[1:], s.highHistory[:maxPeriod])
	copy(s.lowHistory[1:], s.lowHistory[:maxPeriod])
	s.highHistory[0] = high
	s.lowHistory[0] = low
	s.count++
	if s.count <= maxPeriod {
		return outputs.NewEmptyHeatmap(t, float64(minimum), float64(maximum), 1), nil
	}

	values := make([]float64, maximum-minimum+1)
	for period := minPeriod; period <= maxPeriod; period++ {
		// The thresholds restart at the close. The TradeStation ages persist
		// between periods and bars, including periods outside the display range.
		highest, lowest := close, close
		for lag := range period + 1 {
			highValue, lowValue := s.highHistory[lag], s.lowHistory[lag]
			if highValue > highest {
				highest = highValue
				s.highAge = lag
			}
			if lowValue < lowest {
				lowest = lowValue
				s.lowAge = lag
			}
		}
		if minimum <= period && period <= maximum && s.highAge <= s.lowAge {
			values[period-minimum] = 1
		}
	}

	return outputs.NewHeatmap(t, float64(minimum), float64(maximum), 1,
		slices.Min(values), slices.Max(values), values), nil
}

// Update consumes a scalar price and panics on invalid input.
func (s *SwamiAroon) Update(sample float64, t time.Time) *outputs.Heatmap {
	return s.UpdateHLC(sample, sample, sample, t)
}

// UpdateHLC consumes one observation and panics on invalid input.
func (s *SwamiAroon) UpdateHLC(close, high, low float64, t time.Time) *outputs.Heatmap {
	column, err := s.TryUpdateHLC(close, high, low, t)
	if err != nil {
		panic(err)
	}
	return column
}

// UpdateScalar processes a timestamped scalar price.
func (s *SwamiAroon) UpdateScalar(sample *entities.Scalar) core.Output {
	return core.Output{s.Update(sample.Value, sample.Time)}
}

// UpdateBar processes the close, high, and low of a bar.
func (s *SwamiAroon) UpdateBar(sample *entities.Bar) core.Output {
	return core.Output{s.UpdateHLC(sample.Close, sample.High, sample.Low, sample.Time)}
}

// UpdateQuote processes the quote midpoint.
func (s *SwamiAroon) UpdateQuote(sample *entities.Quote) core.Output {
	return core.Output{s.Update(sample.Mid(), sample.Time)}
}

// UpdateTrade processes the trade price.
func (s *SwamiAroon) UpdateTrade(sample *entities.Trade) core.Output {
	return core.Output{s.Update(sample.Price, sample.Time)}
}
