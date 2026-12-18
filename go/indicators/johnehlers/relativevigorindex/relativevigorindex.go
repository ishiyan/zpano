package relativevigorindex

import (
	"errors"
	"math"
	"sync"

	"zpano/entities"
	"zpano/indicators/core"
)

const (
	description = "Relative Vigor Index (RVI)"
	requiresBar = "Relative Vigor Index requires a completed OHLC bar"
)

var errInvalidSample = errors.New("OHLC fields must be finite or NaN")

var _ core.Indicator = (*RelativeVigorIndex)(nil)

// Result contains the current RVI and signal, with NaN for unavailable values.
type Result struct {
	Value  float64
	Signal float64
}

func unavailable() Result {
	return Result{Value: math.NaN(), Signal: math.NaN()}
}

// RelativeVigorIndex is John Ehlers' Relative Vigor Index (RVI) with fixed OHLC inputs.
type RelativeVigorIndex struct {
	mu sync.RWMutex

	params   Params
	mnemonic string

	changes  [4]float64
	ranges   [4]float64
	rawNext  int
	rawCount int

	filteredChanges []float64
	filteredRanges  []float64
	filteredNext    int
	filteredCount   int

	rviHistory [4]float64
	rviNext    int
	rviCount   int
	lastValue  float64
	lastSignal float64
}

// NewRelativeVigorIndex constructs an RVI instance with empty streaming history.
// A nil parameter bundle uses the article's defaults.
func NewRelativeVigorIndex(p *Params) (*RelativeVigorIndex, error) {
	if p == nil {
		p = DefaultParams()
	}
	if p.Length < 1 {
		return nil, errors.New("length must be an integer of at least 1")
	}
	if p.TriggerMode != "fir" && p.TriggerMode != "lag" {
		return nil, errors.New("trigger mode must be \"fir\" or \"lag\"")
	}
	return &RelativeVigorIndex{
		params:          *p,
		mnemonic:        p.Mnemonic(),
		filteredChanges: make([]float64, p.Length),
		filteredRanges:  make([]float64, p.Length),
		lastSignal:      math.NaN(),
	}, nil
}

// Length returns the summation length.
func (s *RelativeVigorIndex) Length() int { return s.params.Length }

// TriggerMode returns the selected signal variant.
func (s *RelativeVigorIndex) TriggerMode() string { return s.params.TriggerMode }

// IsPrimed reports whether the main value has a full window of filtered samples.
func (s *RelativeVigorIndex) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.filteredCount == s.params.Length
}

func (s *RelativeVigorIndex) isSignalPrimed() bool {
	if s.params.TriggerMode == "fir" {
		return s.rviCount == 4
	}
	return s.rviCount >= 2
}

// IsSignalPrimed reports whether the selected signal has enough calculated RVI values.
func (s *RelativeVigorIndex) IsSignalPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.isSignalPrimed()
}

// Value returns the last calculated RVI, or NaN during warmup.
func (s *RelativeVigorIndex) Value() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()
	if s.filteredCount != s.params.Length {
		return math.NaN()
	}
	return s.lastValue
}

// Signal returns the last calculated signal, or NaN during warmup.
func (s *RelativeVigorIndex) Signal() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.lastSignal
}

// Reset restores startup state and preserves the configuration.
func (s *RelativeVigorIndex) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()

	clear(s.changes[:])
	clear(s.ranges[:])
	clear(s.filteredChanges)
	clear(s.filteredRanges)
	clear(s.rviHistory[:])
	s.rawNext, s.rawCount = 0, 0
	s.filteredNext, s.filteredCount = 0, 0
	s.rviNext, s.rviCount = 0, 0
	s.lastValue, s.lastSignal = 0, math.NaN()
}

// Metadata describes the RVI and signal plots.
func (s *RelativeVigorIndex) Metadata() core.Metadata {
	return core.BuildMetadata(core.RelativeVigorIndex, s.mnemonic, description, []core.OutputText{
		{Mnemonic: s.mnemonic, Description: description},
		{Mnemonic: "rvi-signal" + s.mnemonic[3:], Description: description + " signal"},
	})
}

func fir4(window *[4]float64, nextIndex int) float64 {
	newest := window[(nextIndex+3)%4]
	previous := window[(nextIndex+2)%4]
	older := window[(nextIndex+1)%4]
	oldest := window[nextIndex]
	return (newest + 2.0*previous + 2.0*older + oldest) / 6.0
}

// TryUpdateOHLC feeds one completed OHLC bar. Invalid or missing data leaves
// the indicator state intact.
func (s *RelativeVigorIndex) TryUpdateOHLC(openPrice, high, low, close float64) (Result, error) {
	if math.IsNaN(openPrice) || math.IsNaN(high) || math.IsNaN(low) || math.IsNaN(close) {
		return unavailable(), nil
	}
	if math.IsInf(openPrice, 0) || math.IsInf(high, 0) || math.IsInf(low, 0) || math.IsInf(close, 0) {
		return unavailable(), errInvalidSample
	}

	s.mu.Lock()
	defer s.mu.Unlock()

	s.changes[s.rawNext] = close - openPrice
	s.ranges[s.rawNext] = high - low
	s.rawNext = (s.rawNext + 1) % 4
	s.rawCount = min(s.rawCount+1, 4)
	if s.rawCount < 4 {
		return unavailable(), nil
	}

	length := s.params.Length
	s.filteredChanges[s.filteredNext] = fir4(&s.changes, s.rawNext)
	s.filteredRanges[s.filteredNext] = fir4(&s.ranges, s.rawNext)
	s.filteredNext = (s.filteredNext + 1) % length
	s.filteredCount = min(s.filteredCount+1, length)
	if s.filteredCount < length {
		return unavailable(), nil
	}

	// Recompute the two sums newest first to match the published calculation.
	numerator, denominator := 0.0, 0.0
	index := s.filteredNext
	for range length {
		if index == 0 {
			index = length
		}
		index--
		numerator += s.filteredChanges[index]
		denominator += s.filteredRanges[index]
	}

	previous := math.NaN()
	if s.rviCount > 0 {
		previous = s.lastValue
	}
	if denominator != 0.0 {
		s.lastValue = numerator / denominator
	}

	s.rviHistory[s.rviNext] = s.lastValue
	s.rviNext = (s.rviNext + 1) % 4
	s.rviCount = min(s.rviCount+1, 4)
	if s.params.TriggerMode == "lag" {
		s.lastSignal = previous
	} else if s.isSignalPrimed() {
		s.lastSignal = fir4(&s.rviHistory, s.rviNext)
	}

	return Result{Value: s.lastValue, Signal: s.lastSignal}, nil
}

// UpdateOHLC feeds one completed OHLC bar, panicking if a non-NaN bar contains infinity.
func (s *RelativeVigorIndex) UpdateOHLC(openPrice, high, low, close float64) Result {
	result, err := s.TryUpdateOHLC(openPrice, high, low, close)
	if err != nil {
		panic(err)
	}
	return result
}

// UpdateBar feeds a bar and returns the value and signal with its timestamp.
func (s *RelativeVigorIndex) UpdateBar(sample *entities.Bar) core.Output {
	result := s.UpdateOHLC(sample.Open, sample.High, sample.Low, sample.Close)
	return core.Output{
		entities.Scalar{Time: sample.Time, Value: result.Value},
		entities.Scalar{Time: sample.Time, Value: result.Signal},
	}
}

// UpdateScalar rejects an input that lacks OHLC prices.
func (s *RelativeVigorIndex) UpdateScalar(_ *entities.Scalar) core.Output { panic(requiresBar) }

// UpdateQuote rejects an input that lacks OHLC prices.
func (s *RelativeVigorIndex) UpdateQuote(_ *entities.Quote) core.Output { panic(requiresBar) }

// UpdateTrade rejects an input that lacks OHLC prices.
func (s *RelativeVigorIndex) UpdateTrade(_ *entities.Trade) core.Output { panic(requiresBar) }
