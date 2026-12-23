// Package swamicommoditychannelindex implements Ehlers' TradeStation Swami CCI.
package swamicommoditychannelindex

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

// SwamiCommodityChannelIndex plots normalized, smoothed CCI values over a range of periods.
type SwamiCommodityChannelIndex struct {
	mu         sync.RWMutex
	params     Params
	mnemonic   string
	complement float64
	history    []float64
	colors     []float64
	nextColors []float64
	count      int
}

// NewSwamiCommodityChannelIndex creates SWACCI with the supplied parameters.
// Nil selects the TradeStation defaults.
func NewSwamiCommodityChannelIndex(params *Params) (*SwamiCommodityChannelIndex, error) {
	if params == nil {
		params = DefaultParams()
	}
	if params.MinPeriod < 2 || params.MaxPeriod < params.MinPeriod {
		return nil, errors.New("require maxPeriod >= minPeriod >= 2")
	}
	if !(params.Alpha > 0 && params.Alpha <= 1) {
		return nil, errors.New("alpha must be finite and in (0, 1]")
	}
	if params.MaxPeriod > math.MaxInt/8 {
		return nil, errors.New("SWACCI history size is too large")
	}

	complement := 1 - params.Alpha
	if params.Alpha == 0.33 {
		complement = 0.67
	}
	width := params.MaxPeriod - params.MinPeriod + 1
	return &SwamiCommodityChannelIndex{
		params:     *params,
		mnemonic:   params.Mnemonic(),
		complement: complement,
		history:    make([]float64, params.MaxPeriod),
		colors:     make([]float64, width),
		nextColors: make([]float64, width),
	}, nil
}

// Parameters returns a copy of the configuration.
func (s *SwamiCommodityChannelIndex) Parameters() Params { return s.params }

// WarmupBars returns the number of accepted samples preceding the first column.
func (s *SwamiCommodityChannelIndex) WarmupBars() int { return s.params.MaxPeriod - 1 }

// SamplesSeen returns the number of accepted samples since reset.
func (s *SwamiCommodityChannelIndex) SamplesSeen() int {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.count
}

// IsPrimed reports whether the entire period bank is available.
func (s *SwamiCommodityChannelIndex) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.count >= s.params.MaxPeriod
}

// Reset restores the initial history and zero-seeded EMA states.
func (s *SwamiCommodityChannelIndex) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()
	clear(s.history)
	clear(s.colors)
	clear(s.nextColors)
	s.count = 0
}

// Metadata describes the CCI heatmap output.
func (s *SwamiCommodityChannelIndex) Metadata() core.Metadata {
	description := "Swami Commodity Channel Index (SWACCI) " + s.mnemonic
	return core.BuildMetadata(core.SwamiCommodityChannelIndex, s.mnemonic, description,
		[]core.OutputText{{Mnemonic: s.mnemonic, Description: description}})
}

func isFinite(value float64) bool {
	return !math.IsNaN(value) && !math.IsInf(value, 0)
}

// TryUpdate consumes a scalar price and reports invalid input or arithmetic.
func (s *SwamiCommodityChannelIndex) TryUpdate(sample float64, t time.Time) (*outputs.Heatmap, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	minimum, maximum := s.params.MinPeriod, s.params.MaxPeriod
	if math.IsNaN(sample) {
		return outputs.NewEmptyHeatmap(t, float64(minimum), float64(maximum), 1), nil
	}
	if !isFinite(sample) {
		return nil, errors.New("price must be finite or NaN")
	}

	available := min(s.count+1, maximum)
	// Stage the EMA states with the new price as the first sample of every window.
	for period := minimum; period <= available; period++ {
		window := s.history[:period-1]
		total := sample
		for _, price := range window {
			total += price
		}
		average := total / float64(period)
		distance := sample - average
		deviation := math.Abs(distance)
		for _, price := range window {
			deviation += math.Abs(price - average)
		}
		deviation /= float64(period)
		if !isFinite(deviation) {
			return nil, errors.New("SWACCI deviation overflowed")
		}
		var cci float64
		if deviation != 0 {
			denominator := 0.015 * deviation
			if denominator == 0 {
				return nil, errors.New("SWACCI denominator underflowed")
			}
			cci = distance / denominator
		}
		target := (cci/100 + 1) / 2
		index := period - minimum
		color := float64(s.params.Alpha*target) + float64(s.complement*s.colors[index])
		if !isFinite(color) {
			return nil, errors.New("SWACCI arithmetic overflowed")
		}
		s.nextColors[index] = min(1, max(0, color))
	}

	copy(s.history[1:available], s.history)
	s.history[0] = sample
	s.colors, s.nextColors = s.nextColors, s.colors
	s.count++

	if s.count < maximum {
		return outputs.NewEmptyHeatmap(t, float64(minimum), float64(maximum), 1), nil
	}
	return outputs.NewHeatmap(t, float64(minimum), float64(maximum), 1,
		slices.Min(s.colors), slices.Max(s.colors), slices.Clone(s.colors)), nil
}

// TryUpdateHLC consumes a high, low, and close using their typical price.
func (s *SwamiCommodityChannelIndex) TryUpdateHLC(close, high, low float64, t time.Time) (*outputs.Heatmap, error) {
	if math.IsInf(close, 0) || math.IsInf(high, 0) || math.IsInf(low, 0) {
		return nil, errors.New("prices must be finite or NaN")
	}
	if math.IsNaN(close) || math.IsNaN(high) || math.IsNaN(low) {
		return s.TryUpdate(math.NaN(), t)
	}
	if close < low || close > high {
		return nil, errors.New("require low <= close <= high")
	}
	return s.TryUpdate((high+low+close)/3, t)
}

// Update consumes a scalar price, panicking on invalid input or arithmetic.
func (s *SwamiCommodityChannelIndex) Update(sample float64, t time.Time) *outputs.Heatmap {
	output, err := s.TryUpdate(sample, t)
	if err != nil {
		panic(err)
	}
	return output
}

// UpdateHLC consumes a high, low, and close, panicking on invalid input or arithmetic.
func (s *SwamiCommodityChannelIndex) UpdateHLC(close, high, low float64, t time.Time) *outputs.Heatmap {
	output, err := s.TryUpdateHLC(close, high, low, t)
	if err != nil {
		panic(err)
	}
	return output
}

// UpdateScalar processes a timestamped scalar price.
func (s *SwamiCommodityChannelIndex) UpdateScalar(sample *entities.Scalar) core.Output {
	return core.Output{s.Update(sample.Value, sample.Time)}
}

// UpdateBar processes the bar's typical price.
func (s *SwamiCommodityChannelIndex) UpdateBar(sample *entities.Bar) core.Output {
	return core.Output{s.UpdateHLC(sample.Close, sample.High, sample.Low, sample.Time)}
}

// UpdateQuote processes the quote midpoint.
func (s *SwamiCommodityChannelIndex) UpdateQuote(sample *entities.Quote) core.Output {
	return core.Output{s.Update(sample.Mid(), sample.Time)}
}

// UpdateTrade processes the trade price.
func (s *SwamiCommodityChannelIndex) UpdateTrade(sample *entities.Trade) core.Output {
	return core.Output{s.Update(sample.Price, sample.Time)}
}
