// Package swamiconvolution implements Ehlers' Listing 13-1 folded-window correlation heatmap.
package swamiconvolution

import (
	"errors"
	"math"
	"slices"
	"sync"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
	"zpano/indicators/core/outputs"
	"zpano/indicators/johnehlers/internal/rooffilter"
)

// DisplayOffsetBars is the optional chart displacement from calculation time.
const DisplayOffsetBars = -4

// Result holds one owned column and its diagnostics in ascending period order.
type Result struct {
	Heatmap     *outputs.Heatmap
	Correlation []float64
	Strength    []float64
	Direction   []float64
}

// SwamiConvolution streams a signed correlation heatmap over an inclusive period range.
type SwamiConvolution struct {
	mu sync.RWMutex

	params      Params
	mnemonic    string
	barFunc     entities.BarFunc
	quoteFunc   entities.QuoteFunc
	tradeFunc   entities.TradeFunc
	roof        rooffilter.Filter
	history     []float64
	correlation []float64
	count       int
}

// NewSwamiConvolution creates SWACON. Nil selects the Listing 13-1 defaults.
func NewSwamiConvolution(params *Params) (*SwamiConvolution, error) {
	if params == nil {
		params = DefaultParams()
	}
	minimum, maximum := params.MinPeriod, params.MaxPeriod
	if minimum < 3 || maximum < minimum {
		return nil, errors.New("require maxPeriod >= minPeriod >= 3")
	}
	if maximum > math.MaxInt/8 {
		return nil, errors.New("SWACON period range is too large")
	}
	roof, err := rooffilter.NewSwamiConvolution(params.LongestCyclePeriod, params.ShortestCyclePeriod)
	if err != nil {
		return nil, err
	}
	barComponent, quoteComponent, tradeComponent := params.components()
	barFunc, err := entities.BarComponentFunc(barComponent)
	if err != nil {
		return nil, err
	}
	quoteFunc, err := entities.QuoteComponentFunc(quoteComponent)
	if err != nil {
		return nil, err
	}
	tradeFunc, err := entities.TradeComponentFunc(tradeComponent)
	if err != nil {
		return nil, err
	}
	return &SwamiConvolution{
		params: *params, mnemonic: params.Mnemonic(), barFunc: barFunc, quoteFunc: quoteFunc,
		tradeFunc: tradeFunc, roof: roof, history: make([]float64, maximum),
		correlation: make([]float64, maximum-minimum+1),
	}, nil
}

// Parameters returns the configuration.
func (s *SwamiConvolution) Parameters() Params { return s.params }

// WarmupBars returns the number of accepted samples preceding the first full column.
func (s *SwamiConvolution) WarmupBars() int { return s.params.MaxPeriod + 1 }

// SamplesSeen returns the number of accepted samples since reset.
func (s *SwamiConvolution) SamplesSeen() int {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.count
}

// IsPrimed reports whether the full period bank is available.
func (s *SwamiConvolution) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.count > s.WarmupBars()
}

// Reset restores zero-seeded filter and correlation histories.
func (s *SwamiConvolution) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()
	s.roof.Reset()
	clear(s.history)
	clear(s.correlation)
	s.count = 0
}

// Metadata describes the SWACON heatmap.
func (s *SwamiConvolution) Metadata() core.Metadata {
	description := "Swami Convolution (SWACON) " + s.mnemonic
	return core.BuildMetadata(core.SwamiConvolution, s.mnemonic, description,
		[]core.OutputText{{Mnemonic: s.mnemonic, Description: description}})
}

func (s *SwamiConvolution) updateCorrelation(filtered float64) {
	history := s.history
	retained := min(s.count-2, len(history)-1)
	copy(history[1:retained+1], history[:retained])
	history[0] = filtered

	for period := s.params.MinPeriod; period <= retained+1; period++ {
		var sumX, sumY, sumXX, sumXY, sumYY float64
		for j := 0; j < period; j++ {
			x, y := history[j], history[period-1-j]
			sumX += x
			sumY += y
			sumXX += float64(x * x)
			sumXY += float64(x * y)
			sumYY += float64(y * y)
		}
		width := float64(period)
		varianceX := float64(width*sumXX) - float64(sumX*sumX)
		varianceY := float64(width*sumYY) - float64(sumY*sumY)
		product := varianceX * varianceY
		// The listing retains the previous correlation for a degenerate window.
		if product > 0.0 {
			s.correlation[period-s.params.MinPeriod] =
				(float64(width*sumXY) - float64(sumX*sumY)) / math.Sqrt(product)
		}
	}
}

func (s *SwamiConvolution) emptyResult(stamp time.Time) Result {
	return Result{
		Heatmap:     outputs.NewEmptyHeatmap(stamp, float64(s.params.MinPeriod), float64(s.params.MaxPeriod), 1.0),
		Correlation: []float64{}, Strength: []float64{}, Direction: []float64{},
	}
}

// TryUpdate consumes one sample and returns the heatmap and its diagnostics.
func (s *SwamiConvolution) TryUpdate(sample float64, stamp time.Time) (Result, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	if math.IsNaN(sample) {
		return s.emptyResult(stamp), nil
	}
	if math.IsInf(sample, 0) {
		return Result{}, errors.New("price must be finite or NaN")
	}

	var highpass, filtered float64
	if s.count >= 2 {
		var err error
		highpass, filtered, err = s.roof.Candidate(sample)
		if err != nil {
			return Result{}, err
		}
		s.updateCorrelation(filtered)
	}
	s.roof.Commit(sample, highpass, filtered)
	s.count++
	if s.count <= s.WarmupBars() {
		return s.emptyResult(stamp), nil
	}

	width := len(s.correlation)
	strength, direction, values := make([]float64, width), make([]float64, width), make([]float64, width)
	valueMin, valueMax := math.Inf(1), math.Inf(-1)
	for i, correlation := range s.correlation {
		period := s.params.MinPeriod + i
		exponential := math.Exp(3.0 * correlation)
		magnitude := (1.0 + (exponential-1.0)/(exponential+1.0)) / 2.0
		sign := -1.0
		if s.history[period/2] < filtered {
			sign = 1.0
		}
		value := sign * magnitude
		strength[i], direction[i], values[i] = magnitude, sign, value
		valueMin, valueMax = min(valueMin, value), max(valueMax, value)
	}
	heatmap := outputs.NewHeatmap(stamp, float64(s.params.MinPeriod), float64(s.params.MaxPeriod),
		1.0, valueMin, valueMax, values)
	return Result{Heatmap: heatmap, Correlation: slices.Clone(s.correlation), Strength: strength, Direction: direction}, nil
}

// Update consumes one sample and panics if the input is invalid.
func (s *SwamiConvolution) Update(sample float64, stamp time.Time) Result {
	result, err := s.TryUpdate(sample, stamp)
	if err != nil {
		panic(err)
	}
	return result
}

// UpdateScalar consumes a scalar and returns the heatmap.
func (s *SwamiConvolution) UpdateScalar(sample *entities.Scalar) core.Output {
	return core.Output{s.Update(sample.Value, sample.Time).Heatmap}
}

// UpdateBar consumes the configured bar component and returns the heatmap.
func (s *SwamiConvolution) UpdateBar(sample *entities.Bar) core.Output {
	return core.Output{s.Update(s.barFunc(sample), sample.Time).Heatmap}
}

// UpdateQuote consumes the configured quote component and returns the heatmap.
func (s *SwamiConvolution) UpdateQuote(sample *entities.Quote) core.Output {
	return core.Output{s.Update(s.quoteFunc(sample), sample.Time).Heatmap}
}

// UpdateTrade consumes the configured trade component and returns the heatmap.
func (s *SwamiConvolution) UpdateTrade(sample *entities.Trade) core.Output {
	return core.Output{s.Update(s.tradeFunc(sample), sample.Time).Heatmap}
}
