// Package swamiswingwave implements Ehlers' NinjaTrader Swami Swing Wave heatmap.
package swamiswingwave

import (
	"errors"
	"math"
	"sync"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
	"zpano/indicators/core/outputs"
)

type periodState struct {
	alpha, gain, feedback           float64
	bandPassPrevious, bandPassOlder float64
	bandPassHistory                 []float64
}

func (p *periodState) update(difference float64, filteredIndex int) {
	previous, older := p.bandPassPrevious, p.bandPassOlder
	gainTerm := float64(p.gain * difference)
	feedbackTerm := float64(p.feedback * previous)
	poleTerm := float64(p.alpha * older)
	bandPass := float64(gainTerm+feedbackTerm) - poleTerm
	p.bandPassPrevious, p.bandPassOlder = bandPass, previous
	p.bandPassHistory[filteredIndex%len(p.bandPassHistory)] = bandPass
}

func (p *periodState) value() float64 {
	lower, upper := p.bandPassPrevious, p.bandPassPrevious
	for _, bandPass := range p.bandPassHistory {
		lower, upper = min(lower, bandPass), max(upper, bandPass)
	}
	spread := upper - lower
	if spread <= 1e-12 {
		// The NinjaTrader BPF uses the previous raw filter value here.
		return p.bandPassOlder
	}
	return min(1.0, max(0.0, (p.bandPassPrevious-lower)/spread))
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

// SwamiSwingWave streams swing positions across an inclusive bank of cycle periods.
type SwamiSwingWave struct {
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

// NewSwamiSwingWave creates SWASW. Nil selects the NinjaTrader defaults.
func NewSwamiSwingWave(params *Params) (*SwamiSwingWave, error) {
	if params == nil {
		params = DefaultParams()
	}
	minimum, maximum, delta := params.MinPeriod, params.MaxPeriod, params.Delta
	if minimum < 3 || maximum < minimum {
		return nil, errors.New("require maxPeriod >= minPeriod >= 3")
	}
	if maximum > math.MaxInt/8 {
		return nil, errors.New("SWASW history is too large")
	}
	if !(delta > 0 && delta < float64(minimum)/8.0) {
		return nil, errors.New("delta must satisfy 0 < delta < minPeriod/8")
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
		gamma := 1.0 / coefficientCosine(4.0*math.Pi*delta/float64(period))
		alpha := gamma - math.Sqrt(float64(gamma*gamma)-1.0)
		if !(alpha > 0 && alpha < 1) {
			return nil, errors.New("delta must yield representably stable band-pass poles")
		}
		periods[i] = periodState{
			alpha: alpha, gain: 0.5 * (1.0 - alpha), feedback: beta * (1.0 + alpha),
			bandPassHistory: make([]float64, period),
		}
	}
	return &SwamiSwingWave{
		params: *params, mnemonic: params.Mnemonic(), periods: periods,
		barFunc: barFunc, quoteFunc: quoteFunc, tradeFunc: tradeFunc,
	}, nil
}

// Parameters returns the configuration.
func (s *SwamiSwingWave) Parameters() Params { return s.params }

// WarmupBars returns the number of accepted samples before the first full column.
func (s *SwamiSwingWave) WarmupBars() int { return s.params.MaxPeriod + 1 }

// SamplesSeen returns the number of accepted samples since reset.
func (s *SwamiSwingWave) SamplesSeen() int {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.count
}

// IsPrimed reports whether the full period bank is available.
func (s *SwamiSwingWave) IsPrimed() bool { return s.SamplesSeen() > s.WarmupBars() }

// Reset restores the input history and recursive seeds.
func (s *SwamiSwingWave) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()
	s.count, s.pricePrevious, s.priceOlder = 0, 0, 0
	for i := range s.periods {
		// Each window is overwritten by actual observations before it is read.
		period := &s.periods[i]
		period.bandPassPrevious, period.bandPassOlder = 0, 0
	}
}

// Metadata describes the SWASW heatmap.
func (s *SwamiSwingWave) Metadata() core.Metadata {
	description := "Swami Swing Wave (SWASW) " + s.mnemonic
	return core.BuildMetadata(core.SwamiSwingWave, s.mnemonic, description,
		[]core.OutputText{{Mnemonic: s.mnemonic, Description: description}})
}

// TryUpdate consumes one sample and returns an independently owned heatmap column.
func (s *SwamiSwingWave) TryUpdate(sample float64, stamp time.Time) (*outputs.Heatmap, error) {
	if math.IsInf(sample, 0) {
		return nil, errors.New("price must be finite or NaN")
	}
	minimum, maximum := float64(s.params.MinPeriod), float64(s.params.MaxPeriod)
	if math.IsNaN(sample) {
		return outputs.NewEmptyHeatmap(stamp, minimum, maximum, 1.0), nil
	}
	s.mu.Lock()
	defer s.mu.Unlock()

	filteredIndex := s.count - 2
	if filteredIndex >= 0 {
		difference := sample - s.priceOlder
		for i := range s.periods {
			s.periods[i].update(difference, filteredIndex)
		}
	}
	s.priceOlder, s.pricePrevious = s.pricePrevious, sample
	s.count++
	if s.count <= s.WarmupBars() {
		return outputs.NewEmptyHeatmap(stamp, minimum, maximum, 1.0), nil
	}
	values := make([]float64, len(s.periods))
	valueMin, valueMax := math.Inf(1), math.Inf(-1)
	for i := range s.periods {
		value := s.periods[i].value()
		values[i] = value
		valueMin, valueMax = min(valueMin, value), max(valueMax, value)
	}
	return outputs.NewHeatmap(stamp, minimum, maximum, 1.0, valueMin, valueMax, values), nil
}

// Update consumes one sample and panics if the input is invalid.
func (s *SwamiSwingWave) Update(sample float64, stamp time.Time) *outputs.Heatmap {
	column, err := s.TryUpdate(sample, stamp)
	if err != nil {
		panic(err)
	}
	return column
}

// UpdateScalar consumes a scalar and returns the heatmap.
func (s *SwamiSwingWave) UpdateScalar(sample *entities.Scalar) core.Output {
	return core.Output{s.Update(sample.Value, sample.Time)}
}

// UpdateBar consumes the configured bar component and returns the heatmap.
func (s *SwamiSwingWave) UpdateBar(sample *entities.Bar) core.Output {
	return core.Output{s.Update(s.barFunc(sample), sample.Time)}
}

// UpdateQuote consumes the configured quote component and returns the heatmap.
func (s *SwamiSwingWave) UpdateQuote(sample *entities.Quote) core.Output {
	return core.Output{s.Update(s.quoteFunc(sample), sample.Time)}
}

// UpdateTrade consumes the configured trade component and returns the heatmap.
func (s *SwamiSwingWave) UpdateTrade(sample *entities.Trade) core.Output {
	return core.Output{s.Update(s.tradeFunc(sample), sample.Time)}
}
