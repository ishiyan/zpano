// Package swamistochastic implements Ehlers' 2012 and 2013 Swami Stochastic.
package swamistochastic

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

type bin struct {
	numerator, denominator      float64
	ratio, value, previousValue float64
}

// SwamiStochastic streams a classic or roofed stochastic period bank.
type SwamiStochastic struct {
	mu sync.RWMutex

	params          Params
	mnemonic        string
	minimum, warmup int
	barFunc         entities.BarFunc
	quoteFunc       entities.QuoteFunc
	tradeFunc       entities.TradeFunc
	history         []float64
	bins, nextBins  []bin
	count           int
	roof            *rooffilter.Filter
}

var errOverflow = errors.New("SWASTO arithmetic overflowed")

func isFinite(value float64) bool {
	return !math.IsNaN(value) && !math.IsInf(value, 0)
}

// NewSwamiStochastic creates SWASTO with the supplied parameters.
// Nil selects the 2013 roofed defaults.
func NewSwamiStochastic(params *Params) (*SwamiStochastic, error) {
	if params == nil {
		params = DefaultParams()
	}
	if params.Variant != Classic2012 && params.Variant != Roofed2013 {
		return nil, errors.New("unknown SWASTO variant")
	}
	minimum, maximum := params.minimum(), params.MaxPeriod
	if minimum < 2 || maximum < minimum {
		return nil, errors.New("require maxPeriod >= minPeriod >= 2")
	}
	width := maximum - minimum + 1
	if maximum > math.MaxInt/8 || width > math.MaxInt/40 {
		return nil, errors.New("SWASTO period range is too large")
	}
	rangeAlpha, outputAlpha := params.RangeAlpha, params.OutputAlpha
	shortest, longest := params.ShortestCyclePeriod, params.LongestCyclePeriod
	if !(rangeAlpha > 0 && rangeAlpha <= 1 && outputAlpha > 0 && outputAlpha <= 1) {
		return nil, errors.New("rangeAlpha and outputAlpha must be in (0, 1]")
	}
	if !isFinite(shortest) || !isFinite(longest) || shortest < 2 || longest <= shortest {
		return nil, errors.New("require finite longestCyclePeriod > shortestCyclePeriod >= 2")
	}
	if params.Variant == Classic2012 && (shortest != 10 || longest != 48) {
		return nil, errors.New("cycle periods do not configure classic_2012")
	}
	if params.Variant == Roofed2013 && (rangeAlpha != 0.5 || outputAlpha != 0.2) {
		return nil, errors.New("EMA weights do not configure roofed_2013")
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

	var roof *rooffilter.Filter
	warmup := maximum - 1
	if params.Variant == Roofed2013 {
		filter, err := rooffilter.NewSwami(longest, shortest)
		if err != nil {
			return nil, err
		}
		roof = &filter
		warmup = maximum + 3
	}
	config := *params
	config.MinPeriod = nil
	return &SwamiStochastic{
		params: config, mnemonic: params.Mnemonic(), minimum: minimum, warmup: warmup,
		barFunc: barFunc, quoteFunc: quoteFunc, tradeFunc: tradeFunc, history: make([]float64, maximum-1),
		bins: make([]bin, width), nextBins: make([]bin, width), roof: roof,
	}, nil
}

// Parameters returns the resolved configuration.
func (s *SwamiStochastic) Parameters() Params {
	params, minimum := s.params, s.minimum
	params.MinPeriod = &minimum
	return params
}

// WarmupBars returns the number of accepted samples preceding the first full column.
func (s *SwamiStochastic) WarmupBars() int { return s.warmup }

// SamplesSeen returns the number of accepted samples since reset.
func (s *SwamiStochastic) SamplesSeen() int {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.count
}

// IsPrimed reports whether the whole period bank is available.
func (s *SwamiStochastic) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.count > s.warmup
}

// Reset clears sample history and restores the zero-seeded recurrences.
func (s *SwamiStochastic) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()
	s.count = 0
	clear(s.history)
	clear(s.bins)
	clear(s.nextBins)
	if s.roof != nil {
		s.roof.Reset()
	}
}

// Metadata describes the SWASTO heatmap output.
func (s *SwamiStochastic) Metadata() core.Metadata {
	description := "Swami Stochastic (SWASTO) " + s.mnemonic
	return core.BuildMetadata(core.SwamiStochastic, s.mnemonic, description,
		[]core.OutputText{{Mnemonic: s.mnemonic, Description: description}})
}

func (s *SwamiStochastic) updateClassic(state bin, distance, span float64) (bin, error) {
	rangeAlpha, outputAlpha := s.params.RangeAlpha, s.params.OutputAlpha
	numerator := float64(rangeAlpha*distance) + float64((1-rangeAlpha)*state.numerator)
	denominator := float64(rangeAlpha*span) + float64((1-rangeAlpha)*state.denominator)
	value := state.value
	if denominator != 0 {
		value = float64(outputAlpha*(numerator/denominator)) + float64((1-outputAlpha)*value)
	}
	if !isFinite(numerator) || !isFinite(denominator) || !isFinite(value) {
		return bin{}, errOverflow
	}
	return bin{numerator: numerator, denominator: denominator, value: value}, nil
}

func (s *SwamiStochastic) updateBank(current float64, historyCount int) error {
	// Extending the window by one observation gives the extrema for the next period.
	high, low := current, current
	available := min(historyCount, len(s.history))
	for i, older := range s.history[:available] {
		high, low = max(high, older), min(low, older)
		period := i + 2
		if period < s.minimum {
			continue
		}
		index := period - s.minimum
		state := s.bins[index]
		distance, span := current-low, high-low
		if !isFinite(distance) || !isFinite(span) {
			return errOverflow
		}
		if s.roof == nil {
			nextState, err := s.updateClassic(state, distance, span)
			if err != nil {
				return err
			}
			s.nextBins[index] = nextState
			continue
		}
		ratio := 0.5
		if span != 0 {
			ratio = distance / span
		}
		value := s.roof.Smooth(ratio, state.ratio, state.value, state.previousValue)
		if !isFinite(value) {
			return errOverflow
		}
		s.nextBins[index] = bin{ratio: ratio, value: min(1, max(0, value)), previousValue: state.value}
	}
	copy(s.history[1:min(available+1, len(s.history))], s.history)
	s.history[0] = current
	s.bins, s.nextBins = s.nextBins, s.bins
	return nil
}

// TryUpdate consumes one price and reports invalid input or arithmetic.
func (s *SwamiStochastic) TryUpdate(sample float64, t time.Time) (*outputs.Heatmap, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	first, last := float64(s.minimum), float64(s.params.MaxPeriod)
	if math.IsNaN(sample) {
		return outputs.NewEmptyHeatmap(t, first, last, 1), nil
	}
	if !isFinite(sample) {
		return nil, errors.New("price must be finite or NaN")
	}

	if s.roof == nil {
		if err := s.updateBank(sample, s.count); err != nil {
			return nil, err
		}
	} else if s.count < 2 {
		s.roof.Commit(sample, 0, 0)
	} else {
		highpass, filtered, err := s.roof.Candidate(sample)
		if err != nil {
			return nil, err
		}
		if err := s.updateBank(filtered, s.count-2); err != nil {
			return nil, err
		}
		s.roof.Commit(sample, highpass, filtered)
	}
	s.count++

	if s.count <= s.warmup {
		return outputs.NewEmptyHeatmap(t, first, last, 1), nil
	}
	values := make([]float64, len(s.bins))
	for i, state := range s.bins {
		values[i] = state.value
	}
	return outputs.NewHeatmap(t, first, last, 1, slices.Min(values), slices.Max(values), values), nil
}

// Update consumes one price and returns its heatmap column.
func (s *SwamiStochastic) Update(sample float64, t time.Time) *outputs.Heatmap {
	column, err := s.TryUpdate(sample, t)
	if err != nil {
		panic(err)
	}
	return column
}

// UpdateScalar processes a timestamped scalar.
func (s *SwamiStochastic) UpdateScalar(sample *entities.Scalar) core.Output {
	return core.Output{s.Update(sample.Value, sample.Time)}
}

// UpdateBar processes the selected bar component.
func (s *SwamiStochastic) UpdateBar(sample *entities.Bar) core.Output {
	return core.Output{s.Update(s.barFunc(sample), sample.Time)}
}

// UpdateQuote processes the selected quote component.
func (s *SwamiStochastic) UpdateQuote(sample *entities.Quote) core.Output {
	return core.Output{s.Update(s.quoteFunc(sample), sample.Time)}
}

// UpdateTrade processes the selected trade component.
func (s *SwamiStochastic) UpdateTrade(sample *entities.Trade) core.Output {
	return core.Output{s.Update(s.tradeFunc(sample), sample.Time)}
}
