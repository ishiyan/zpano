// Package myrsi implements John F. Ehlers' My RSI (TASC, May 2018).
package myrsi

import (
	"errors"
	"math"
	"sync"

	"zpano/entities"
	"zpano/indicators/core"
)

// MyRsi calculates the centered gain/loss ratio of SuperSmoother-filtered prices.
type MyRsi struct {
	mu sync.RWMutex
	core.LineIndicator

	smoothLength     float64
	c1               float64
	c2               float64
	c3               float64
	filteredHistory  []float64
	hasSample        bool
	previousSample   float64
	previousFiltered float64
	olderFiltered    float64
	filteredCount    int
	filteredIndex    int
	lastOutput       float64
}

// NewMyRsi creates a My RSI instance using the supplied parameters.
func NewMyRsi(params *Params) (*MyRsi, error) {
	if params == nil {
		return nil, errors.New("missing MYRSI parameters")
	}
	smoothLength, length := params.SmoothLength, params.RsiLength
	if !isFinite(smoothLength) || smoothLength < 3.0 {
		return nil, errors.New("MYRSI smoothing length must be finite and at least 3")
	}
	if length < 1 || length > math.MaxInt/8 {
		return nil, errors.New("MYRSI RSI length must be a positive integer that fits in memory")
	}
	angle := (float64(math.Sqrt2) * float64(math.Pi)) / smoothLength
	pole := math.Exp(-angle)
	c2 := float64(2.0*pole) * math.Cos(angle)
	c3 := float64(-pole * pole)
	c1 := float64(1.0-c2) - c3
	if !(0.0 < pole && pole < 1.0 && c1 > 0.0) {
		return nil, errors.New("MYRSI smoothing length must yield representable stable coefficients")
	}

	resolved := params.withDefaultComponents()
	barFunc, err := entities.BarComponentFunc(resolved.BarComponent)
	if err != nil {
		return nil, err
	}
	quoteFunc, err := entities.QuoteComponentFunc(resolved.QuoteComponent)
	if err != nil {
		return nil, err
	}
	tradeFunc, err := entities.TradeComponentFunc(resolved.TradeComponent)
	if err != nil {
		return nil, err
	}

	instance := &MyRsi{
		smoothLength: smoothLength, c1: c1, c2: c2, c3: c3,
		filteredHistory: make([]float64, length),
		lastOutput:      math.NaN(),
	}
	mnemonic := resolved.Mnemonic()
	instance.LineIndicator = core.NewLineIndicator(mnemonic, "My RSI (MYRSI) "+mnemonic,
		barFunc, quoteFunc, tradeFunc, instance.Update)
	return instance, nil
}

// SmoothLength returns the configured SuperSmoother period.
func (s *MyRsi) SmoothLength() float64 { return s.smoothLength }

// RsiLength returns the configured number of filtered changes.
func (s *MyRsi) RsiLength() int { return len(s.filteredHistory) }

// WarmupBars returns the number of samples preceding the first available value.
func (s *MyRsi) WarmupBars() int { return s.RsiLength() + 1 }

// IsPrimed reports whether the first output has been calculated.
func (s *MyRsi) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return !math.IsNaN(s.lastOutput)
}

// Value returns the latest accepted output, or NaN during warmup.
func (s *MyRsi) Value() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.lastOutput
}

// FilteredValue returns the latest actual SuperSmoother output, or NaN before the first pair.
func (s *MyRsi) FilteredValue() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()
	if s.filteredCount == 0 {
		return math.NaN()
	}
	return s.previousFiltered
}

// Reset discards accepted history and restores the initial filter and ratio seeds.
func (s *MyRsi) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()
	s.hasSample = false
	s.previousSample = 0.0
	s.previousFiltered = 0.0
	s.olderFiltered = 0.0
	s.filteredCount = 0
	s.filteredIndex = 0
	s.lastOutput = math.NaN()
}

func isFinite(value float64) bool {
	return !math.IsNaN(value) && !math.IsInf(value, 0)
}

// TryUpdate processes one sample and rejects invalid input or overflow without changing state.
func (s *MyRsi) TryUpdate(sample float64) (float64, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	if !isFinite(sample) {
		return math.NaN(), errors.New("MYRSI input must be finite")
	}

	if !s.hasSample {
		s.previousSample = sample
		s.hasSample = true
		return math.NaN(), nil
	}

	pair := sample + s.previousSample
	// Round the products separately to preserve the reference's binary64 recurrence.
	filtered := float64(s.c1*pair)/2.0 + float64(s.c2*s.previousFiltered) + float64(s.c3*s.olderFiltered)
	if !isFinite(pair) || !isFinite(filtered) {
		return math.NaN(), errors.New("MYRSI SuperSmoother arithmetic must be finite")
	}
	result := math.NaN()
	if s.filteredCount == s.RsiLength() {
		var err error
		if result, err = s.calculateRatio(filtered); err != nil {
			return math.NaN(), err
		}
	}

	// Commit the candidate only after all its arithmetic has succeeded.
	s.previousSample = sample
	s.olderFiltered, s.previousFiltered = s.previousFiltered, filtered
	s.filteredHistory[s.filteredIndex] = filtered
	s.filteredIndex = (s.filteredIndex + 1) % s.RsiLength()
	s.filteredCount = min(s.filteredCount+1, s.RsiLength())
	s.lastOutput = result
	return result, nil
}

func (s *MyRsi) calculateRatio(filtered float64) (float64, error) {
	// Treat the candidate as newest, then read the stored filter values backwards.
	index := s.filteredIndex
	newer := filtered
	var gains, losses float64
	for range s.filteredHistory {
		if index == 0 {
			index = s.RsiLength()
		}
		index--
		older := s.filteredHistory[index]
		difference := newer - older
		if !isFinite(difference) {
			return math.NaN(), errors.New("MYRSI filtered changes must be finite")
		}
		// Preserve the source's left-associated accumulation.
		if difference > 0.0 {
			gains = (gains + newer) - older
		} else if difference < 0.0 {
			losses = (losses + older) - newer
		}
		if !isFinite(gains) || !isFinite(losses) {
			return math.NaN(), errors.New("MYRSI gain and loss sums must be finite")
		}
		newer = older
	}
	total := gains + losses
	numerator := gains - losses
	if !isFinite(total) || !isFinite(numerator) {
		return math.NaN(), errors.New("MYRSI gain and loss totals must be finite")
	}
	if total == 0.0 {
		if math.IsNaN(s.lastOutput) {
			return 0.0, nil
		}
		return s.lastOutput, nil
	}
	ratio := numerator / total
	if !isFinite(ratio) {
		return math.NaN(), errors.New("MYRSI ratio must be finite")
	}
	return ratio, nil
}

// Update processes one sample and panics on invalid input or arithmetic overflow.
func (s *MyRsi) Update(sample float64) float64 {
	result, err := s.TryUpdate(sample)
	if err != nil {
		panic(err)
	}
	return result
}

// Metadata describes the My RSI scalar output.
func (s *MyRsi) Metadata() core.Metadata {
	return core.BuildMetadata(core.MyRsi, s.Mnemonic, s.Description,
		[]core.OutputText{{Mnemonic: s.Mnemonic, Description: s.Description}})
}
