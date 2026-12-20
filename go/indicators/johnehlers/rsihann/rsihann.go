// Package rsihann implements John F. Ehlers' RSI with Hann windowing (TASC, January 2022).
package rsihann

import (
	"errors"
	"math"
	"sync"

	"zpano/entities"
	"zpano/indicators/core"
)

// RsiHann compares Hann-weighted gains and losses over consecutive price differences.
type RsiHann struct {
	mu sync.RWMutex
	core.LineIndicator

	weights    []float64
	prices     []float64
	priceCount int
	nextIndex  int
	lastOutput float64
}

// NewRsiHann creates an RSI Hann instance using the supplied parameters.
func NewRsiHann(params *Params) (*RsiHann, error) {
	if params == nil {
		return nil, errors.New("missing RSIH parameters")
	}
	length := params.Length
	if length < 1 || length >= math.MaxInt/8 {
		return nil, errors.New("RSIH length must be a positive integer that fits in memory")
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

	instance := &RsiHann{weights: make([]float64, length), prices: make([]float64, length+1)}
	for i := range instance.weights {
		angleDegrees := 360.0 * float64(i+1) / float64(length+1)
		instance.weights[i] = 1.0 - math.Cos(angleDegrees*(math.Pi/180.0))
	}
	mnemonic := resolved.Mnemonic()
	instance.LineIndicator = core.NewLineIndicator(mnemonic, "RSI with Hann windowing (RSIH) "+mnemonic,
		barFunc, quoteFunc, tradeFunc, instance.Update)
	return instance, nil
}

// Length returns the configured number of consecutive differences.
func (s *RsiHann) Length() int { return len(s.weights) }

// WarmupBars returns the number of samples preceding the first available value.
func (s *RsiHann) WarmupBars() int { return s.Length() }

// IsPrimed reports whether a complete window has been accepted.
func (s *RsiHann) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.priceCount == len(s.prices)
}

// Value returns the latest accepted output, or NaN during warmup.
func (s *RsiHann) Value() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()
	if s.priceCount < len(s.prices) {
		return math.NaN()
	}
	return s.lastOutput
}

// Reset discards accepted history and restores the initial ratio of zero.
func (s *RsiHann) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()
	s.priceCount = 0
	s.nextIndex = 0
	s.lastOutput = 0.0
}

func isFinite(value float64) bool {
	return !math.IsNaN(value) && !math.IsInf(value, 0)
}

func previousIndex(index, length int) int {
	if index == 0 {
		return length
	}
	return index - 1
}

// TryUpdate processes one finite sample and rejects invalid input or overflow without changing state.
func (s *RsiHann) TryUpdate(sample float64) (float64, error) {
	s.mu.Lock()
	defer s.mu.Unlock()

	if !isFinite(sample) {
		return math.NaN(), errors.New("RSIH input must be finite")
	}
	length := s.Length()
	index := previousIndex(s.nextIndex, length)
	if s.priceCount > 0 && !isFinite(sample-s.prices[index]) {
		return math.NaN(), errors.New("RSIH price differences must be finite")
	}

	result := s.lastOutput
	if s.priceCount >= length {
		// All earlier differences were checked when their newer price arrived.
		newer := sample
		var gains, losses float64
		for _, weight := range s.weights {
			older := s.prices[index]
			upChange := newer - older
			downChange := older - newer
			// Round products before adding to match the source's binary64 arithmetic.
			if upChange > 0.0 {
				gains += float64(weight * upChange)
			}
			if downChange > 0.0 {
				losses += float64(weight * downChange)
			}
			newer = older
			index = previousIndex(index, length)
		}
		movement := gains + losses
		if !isFinite(movement) {
			return math.NaN(), errors.New("RSIH weighted price-change sums must be finite")
		}
		if movement != 0.0 {
			result = (gains - losses) / movement
		}
	}

	s.prices[s.nextIndex] = sample
	s.nextIndex = (s.nextIndex + 1) % len(s.prices)
	if s.priceCount < len(s.prices) {
		s.priceCount++
	}
	s.lastOutput = result
	if s.priceCount < len(s.prices) {
		return math.NaN(), nil
	}
	return result, nil
}

// Update processes one sample and panics on invalid input or arithmetic overflow.
func (s *RsiHann) Update(sample float64) float64 {
	result, err := s.TryUpdate(sample)
	if err != nil {
		panic(err)
	}
	return result
}

// Metadata describes the RSI Hann scalar output.
func (s *RsiHann) Metadata() core.Metadata {
	return core.BuildMetadata(core.RsiHann, s.Mnemonic, s.Description,
		[]core.OutputText{{Mnemonic: s.Mnemonic, Description: s.Description}})
}
