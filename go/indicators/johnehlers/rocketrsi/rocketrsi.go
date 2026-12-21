// Package rocketrsi implements John F. Ehlers' Rocket RSI (TASC, May 2018).
package rocketrsi

import (
	"errors"
	"math"
	"sync"

	"zpano/entities"
	"zpano/indicators/core"
)

const ratioLimit = 0.999

// RocketRsi Fisher-transforms the centered RSI of SuperSmoother-filtered momentum.
type RocketRsi struct {
	mu sync.RWMutex
	core.LineIndicator

	smoothLength     float64
	c1               float64
	c2               float64
	c3               float64
	prices           []float64
	filteredHistory  []float64
	priceCount       int
	priceIndex       int
	hasMomentum      bool
	previousMomentum float64
	previousFiltered float64
	olderFiltered    float64
	filteredCount    int
	filteredIndex    int
	ratio            float64
	lastOutput       float64
}

// NewRocketRsi creates a Rocket RSI instance using the supplied parameters.
func NewRocketRsi(params *Params) (*RocketRsi, error) {
	if params == nil {
		return nil, errors.New("missing RORSI parameters")
	}
	smoothLength, length := params.SmoothLength, params.RsiLength
	if !isFinite(smoothLength) || smoothLength < 3.0 {
		return nil, errors.New("RORSI smoothing length must be finite and at least 3")
	}
	if length < 1 || length > math.MaxInt/8 {
		return nil, errors.New("RORSI RSI length must be a positive integer that fits in memory")
	}
	angle := (float64(math.Sqrt2) * float64(math.Pi)) / smoothLength
	pole := math.Exp(-angle)
	c2 := float64(2.0*pole) * math.Cos(angle)
	c3 := float64(-pole * pole)
	c1 := float64(1.0-c2) - c3
	if !(0.0 < pole && pole < 1.0 && c1 > 0.0) {
		return nil, errors.New("RORSI smoothing length must yield representable stable coefficients")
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

	instance := &RocketRsi{
		smoothLength: smoothLength, c1: c1, c2: c2, c3: c3,
		prices: make([]float64, length-1), filteredHistory: make([]float64, length),
		lastOutput: math.NaN(),
	}
	mnemonic := resolved.Mnemonic()
	instance.LineIndicator = core.NewLineIndicator(mnemonic, "Rocket RSI (RORSI) "+mnemonic,
		barFunc, quoteFunc, tradeFunc, instance.Update)
	return instance, nil
}

// SmoothLength returns the configured SuperSmoother period.
func (s *RocketRsi) SmoothLength() float64 { return s.smoothLength }

// RsiLength returns the configured number of filtered changes.
func (s *RocketRsi) RsiLength() int { return len(s.filteredHistory) }

// WarmupBars returns the number of samples preceding the first available value.
func (s *RocketRsi) WarmupBars() int { return 2 * s.RsiLength() }

// IsPrimed reports whether the first output has been calculated.
func (s *RocketRsi) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return !math.IsNaN(s.lastOutput)
}

// Value returns the latest accepted output, or NaN during warmup.
func (s *RocketRsi) Value() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.lastOutput
}

// Reset discards accepted history and restores the initial filter and ratio seeds.
func (s *RocketRsi) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()
	s.priceCount = 0
	s.priceIndex = 0
	s.hasMomentum = false
	s.previousMomentum = 0.0
	s.previousFiltered = 0.0
	s.olderFiltered = 0.0
	s.filteredCount = 0
	s.filteredIndex = 0
	s.ratio = 0.0
	s.lastOutput = math.NaN()
}

func isFinite(value float64) bool {
	return !math.IsNaN(value) && !math.IsInf(value, 0)
}

// TryUpdate processes one sample and rejects invalid input or overflow without changing state.
func (s *RocketRsi) TryUpdate(sample float64) (float64, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	if !isFinite(sample) {
		return math.NaN(), errors.New("RORSI input must be finite")
	}

	if s.priceCount < len(s.prices) {
		s.prices[s.priceCount] = sample
		s.priceCount++
		return math.NaN(), nil
	}
	var momentum float64
	if len(s.prices) > 0 {
		momentum = sample - s.prices[s.priceIndex]
	}
	if !isFinite(momentum) {
		return math.NaN(), errors.New("RORSI momentum must be finite")
	}

	var filtered float64
	ratio := s.ratio
	result := math.NaN()
	if s.hasMomentum {
		pair := momentum + s.previousMomentum
		// Round the products separately to preserve the reference's binary64 recurrence.
		filtered = float64(s.c1*pair)/2.0 + float64(s.c2*s.previousFiltered) + float64(s.c3*s.olderFiltered)
		if !isFinite(pair) || !isFinite(filtered) {
			return math.NaN(), errors.New("RORSI SuperSmoother arithmetic must be finite")
		}
		if s.filteredCount == s.RsiLength() {
			var err error
			if ratio, err = s.calculateRatio(filtered); err != nil {
				return math.NaN(), err
			}
			result = 0.5 * math.Log((1.0+ratio)/(1.0-ratio))
		}
	}

	// Commit the candidate only after all its arithmetic has succeeded.
	if len(s.prices) > 0 {
		s.prices[s.priceIndex] = sample
		s.priceIndex = (s.priceIndex + 1) % len(s.prices)
	}
	s.previousMomentum = momentum
	if s.hasMomentum {
		s.olderFiltered, s.previousFiltered = s.previousFiltered, filtered
		s.filteredHistory[s.filteredIndex] = filtered
		s.filteredIndex = (s.filteredIndex + 1) % s.RsiLength()
		s.filteredCount = min(s.filteredCount+1, s.RsiLength())
	}
	s.hasMomentum = true
	s.ratio = ratio
	s.lastOutput = result
	return result, nil
}

func (s *RocketRsi) calculateRatio(filtered float64) (float64, error) {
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
			return math.NaN(), errors.New("RORSI filtered changes must be finite")
		}
		// Preserve the source's left-associated accumulation.
		if difference > 0.0 {
			gains = (gains + newer) - older
		} else if difference < 0.0 {
			losses = (losses + older) - newer
		}
		if !isFinite(gains) || !isFinite(losses) {
			return math.NaN(), errors.New("RORSI gain and loss sums must be finite")
		}
		newer = older
	}
	total := gains + losses
	numerator := gains - losses
	if !isFinite(total) || !isFinite(numerator) {
		return math.NaN(), errors.New("RORSI gain and loss totals must be finite")
	}
	if total == 0.0 {
		return s.ratio, nil
	}
	ratio := numerator / total
	if !isFinite(ratio) {
		return math.NaN(), errors.New("RORSI ratio must be finite")
	}
	return max(-ratioLimit, min(ratioLimit, ratio)), nil
}

// Update processes one sample and panics on invalid input or arithmetic overflow.
func (s *RocketRsi) Update(sample float64) float64 {
	result, err := s.TryUpdate(sample)
	if err != nil {
		panic(err)
	}
	return result
}

// Metadata describes the Rocket RSI scalar output.
func (s *RocketRsi) Metadata() core.Metadata {
	return core.BuildMetadata(core.RocketRsi, s.Mnemonic, s.Description,
		[]core.OutputText{{Mnemonic: s.Mnemonic, Description: s.Description}})
}
