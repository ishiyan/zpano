// Package swamimarketmode implements Ehlers' OmniTrader market-mode heatmap.
package swamimarketmode

import (
	"errors"
	"math"
	"sync"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
	"zpano/indicators/core/outputs"
)

// Result holds one owned column and its diagnostics in ascending period order.
type Result struct {
	Heatmap *outputs.Heatmap
	Mean    []float64
	Upper   []float64
	Lower   []float64
}

type periodState struct {
	alpha, gain, feedback           float64
	bandPassPrevious, bandPassOlder float64
	peak, valley                    float64
	bandPassHistory                 []float64
	peakHistory, valleyHistory      []float64
}

func (p *periodState) update(difference float64, filteredIndex, extremumIndex int) {
	previous, older := p.bandPassPrevious, p.bandPassOlder
	gainTerm := float64(p.gain * difference)
	feedbackTerm := float64(p.feedback * previous)
	poleTerm := float64(p.alpha * older)
	bandPass := float64(gainTerm+feedbackTerm) - poleTerm
	// Today's value confirms yesterday's strict extremum.
	if previous > bandPass && previous > older {
		p.peak = previous
	}
	if previous < bandPass && previous < older {
		p.valley = previous
	}
	p.bandPassOlder, p.bandPassPrevious = previous, bandPass
	p.bandPassHistory[filteredIndex%len(p.bandPassHistory)] = bandPass
	p.peakHistory[extremumIndex] = p.peak
	p.valleyHistory[extremumIndex] = p.valley
}

// windowAverage sums newest to oldest to preserve the reference's rounding order.
func windowAverage(history []float64, newest int) float64 {
	var sum float64
	for i := newest; i >= 0; i-- {
		sum += history[i]
	}
	for i := len(history) - 1; i > newest; i-- {
		sum += history[i]
	}
	return sum / float64(len(history))
}

// coefficientCosine uses the half-angle identity to round the subtraction
// once. Small errors near one are amplified when calculating the filter pole.
func coefficientCosine(angle float64) float64 {
	if angle > math.Pi/4 {
		return math.Cos(angle)
	}
	halfSine := math.Sin(angle / 2)
	return math.FMA(-2*halfSine, halfSine, 1.0)
}

// SwamiMarketMode streams the market regime for each period in an inclusive bank.
type SwamiMarketMode struct {
	mu sync.RWMutex

	params                    Params
	mnemonic                  string
	barFunc                   entities.BarFunc
	quoteFunc                 entities.QuoteFunc
	tradeFunc                 entities.TradeFunc
	periods                   []periodState
	pricePrevious, priceOlder float64
	count                     int
}

// NewSwamiMarketMode creates SWAMAM. Nil selects the OmniTrader defaults.
func NewSwamiMarketMode(params *Params) (*SwamiMarketMode, error) {
	if params == nil {
		params = DefaultParams()
	}
	minimum, maximum, length := params.MinPeriod, params.MaxPeriod, params.PeakAverageLength
	if minimum < 3 || maximum < minimum {
		return nil, errors.New("require maxPeriod >= minPeriod >= 3")
	}
	if length < 1 {
		return nil, errors.New("peakAverageLength must be positive")
	}
	if maximum > math.MaxInt/16 || length > math.MaxInt/8 {
		return nil, errors.New("SWAMAM history is too large")
	}
	if !(params.Delta > 0 && params.Delta < float64(minimum)/8.0) {
		return nil, errors.New("delta must satisfy 0 < delta < minPeriod/8")
	}
	if !(params.Fraction > 0 && params.Fraction <= math.MaxFloat64) {
		return nil, errors.New("fraction must be finite and positive")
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

	periods := make([]periodState, maximum-minimum+1)
	for i := range periods {
		period := minimum + i
		beta := coefficientCosine(2.0 * math.Pi / float64(period))
		gamma := 1.0 / coefficientCosine(4.0*math.Pi*params.Delta/float64(period))
		alpha := gamma - math.Sqrt(float64(gamma*gamma)-1.0)
		if !(alpha > 0 && alpha < 1) {
			return nil, errors.New("delta must yield representably stable band-pass poles")
		}
		periods[i] = periodState{
			alpha: alpha, gain: 0.5 * (1.0 - alpha), feedback: beta * (1.0 + alpha),
			bandPassHistory: make([]float64, 2*period),
			peakHistory:     make([]float64, length), valleyHistory: make([]float64, length),
		}
	}
	return &SwamiMarketMode{
		params: *params, mnemonic: params.Mnemonic(), periods: periods,
		barFunc: barFunc, quoteFunc: quoteFunc, tradeFunc: tradeFunc,
	}, nil
}

// Parameters returns the configuration.
func (s *SwamiMarketMode) Parameters() Params { return s.params }

// WarmupBars returns the number of accepted samples preceding the first full column.
func (s *SwamiMarketMode) WarmupBars() int {
	return max(2*s.params.MaxPeriod, s.params.PeakAverageLength) + 1
}

// SamplesSeen returns the number of accepted samples since reset.
func (s *SwamiMarketMode) SamplesSeen() int {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.count
}

// IsPrimed reports whether the full period bank is available.
func (s *SwamiMarketMode) IsPrimed() bool {
	return s.SamplesSeen() > s.WarmupBars()
}

// Reset restores the input history and recursive seeds.
func (s *SwamiMarketMode) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()
	s.count, s.pricePrevious, s.priceOlder = 0, 0, 0
	for i := range s.periods {
		// Fresh observations overwrite every window element before publication.
		period := &s.periods[i]
		period.bandPassPrevious, period.bandPassOlder, period.peak, period.valley = 0, 0, 0, 0
	}
}

// Metadata describes the SWAMAM heatmap.
func (s *SwamiMarketMode) Metadata() core.Metadata {
	description := "Swami Market Mode (SWAMAM) " + s.mnemonic
	return core.BuildMetadata(core.SwamiMarketMode, s.mnemonic, description,
		[]core.OutputText{{Mnemonic: s.mnemonic, Description: description}})
}

func (s *SwamiMarketMode) emptyResult(stamp time.Time) Result {
	minimum, maximum := float64(s.params.MinPeriod), float64(s.params.MaxPeriod)
	return Result{
		Heatmap: outputs.NewEmptyHeatmap(stamp, minimum, maximum, 1.0),
		Mean:    []float64{}, Upper: []float64{}, Lower: []float64{},
	}
}

// TryUpdate consumes one sample and returns the heatmap and its diagnostics.
func (s *SwamiMarketMode) TryUpdate(sample float64, stamp time.Time) (Result, error) {
	if math.IsInf(sample, 0) {
		return Result{}, errors.New("price must be finite or NaN")
	}
	if math.IsNaN(sample) {
		return s.emptyResult(stamp), nil
	}
	s.mu.Lock()
	defer s.mu.Unlock()

	filteredIndex := s.count - 2
	extremumIndex := filteredIndex % s.params.PeakAverageLength
	if filteredIndex >= 0 {
		difference := float64(sample - s.priceOlder)
		for i := range s.periods {
			s.periods[i].update(difference, filteredIndex, extremumIndex)
		}
	}
	s.priceOlder, s.pricePrevious = s.pricePrevious, sample
	s.count++
	if s.count <= s.WarmupBars() {
		return s.emptyResult(stamp), nil
	}

	width := len(s.periods)
	values, means, uppers, lowers := make([]float64, width), make([]float64, width), make([]float64, width), make([]float64, width)
	valueMin, valueMax := 1.0, 0.0
	for i := range s.periods {
		period := &s.periods[i]
		mean := windowAverage(period.bandPassHistory, filteredIndex%len(period.bandPassHistory))
		upper := s.params.Fraction * windowAverage(period.peakHistory, extremumIndex)
		lower := s.params.Fraction * windowAverage(period.valleyHistory, extremumIndex)
		value := 0.5
		if mean > upper {
			value = 1.0
		} else if mean < lower {
			value = 0.0
		}
		values[i], means[i], uppers[i], lowers[i] = value, mean, upper, lower
		valueMin, valueMax = min(valueMin, value), max(valueMax, value)
	}
	column := outputs.NewHeatmap(stamp, float64(s.params.MinPeriod), float64(s.params.MaxPeriod), 1.0, valueMin, valueMax, values)
	return Result{Heatmap: column, Mean: means, Upper: uppers, Lower: lowers}, nil
}

// Update consumes one sample and panics if the input is invalid.
func (s *SwamiMarketMode) Update(sample float64, stamp time.Time) Result {
	result, err := s.TryUpdate(sample, stamp)
	if err != nil {
		panic(err)
	}
	return result
}

// UpdateScalar consumes a scalar and returns the heatmap.
func (s *SwamiMarketMode) UpdateScalar(sample *entities.Scalar) core.Output {
	return core.Output{s.Update(sample.Value, sample.Time).Heatmap}
}

// UpdateBar consumes the configured bar component and returns the heatmap.
func (s *SwamiMarketMode) UpdateBar(sample *entities.Bar) core.Output {
	return core.Output{s.Update(s.barFunc(sample), sample.Time).Heatmap}
}

// UpdateQuote consumes the configured quote component and returns the heatmap.
func (s *SwamiMarketMode) UpdateQuote(sample *entities.Quote) core.Output {
	return core.Output{s.Update(s.quoteFunc(sample), sample.Time).Heatmap}
}

// UpdateTrade consumes the configured trade component and returns the heatmap.
func (s *SwamiMarketMode) UpdateTrade(sample *entities.Trade) core.Output {
	return core.Output{s.Update(s.tradeFunc(sample), sample.Time).Heatmap}
}
