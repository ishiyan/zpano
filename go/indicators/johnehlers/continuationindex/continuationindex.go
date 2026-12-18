// Package continuationindex implements John Ehlers' Continuation Index (CONI, TASC September 2025).
package continuationindex

import (
	"errors"
	"fmt"
	"math"
	"sync"

	"zpano/entities"
	"zpano/indicators/core"
)

const (
	passthroughCount = 3
	maxOrder         = 10
)

var (
	errInvalidSample = errors.New("sample must be finite or NaN")
	errOverflow      = errors.New("Continuation Index arithmetic overflowed")
)

type ultimateSmoother struct {
	c1, c2, a0       float64
	price1, price2   float64
	output1, output2 float64
}

func makeUltimateSmoother(period float64) ultimateSmoother {
	angle := math.Sqrt(2.0) * math.Pi / period
	damping := math.Exp(-angle)
	c1 := 2.0 * damping * math.Cos(angle)
	c2 := float64(damping * damping)
	return ultimateSmoother{c1: c1, c2: c2, a0: (1.0 + c1 + c2) / 4.0}
}

func (s *ultimateSmoother) preview(sample float64, passthrough bool) float64 {
	if passthrough {
		return sample
	}
	// The conversions keep the products rounded separately from the sums.
	return float64((1.0-s.a0)*sample) +
		float64((2.0*s.a0-s.c1)*s.price1) +
		float64((s.c2-s.a0)*s.price2) +
		float64(s.c1*s.output1) -
		float64(s.c2*s.output2)
}

func (s *ultimateSmoother) commit(sample, output float64) {
	s.price2, s.price1 = s.price1, sample
	s.output2, s.output1 = s.output1, output
}

func (s *ultimateSmoother) reset() {
	s.price1, s.price2 = 0, 0
	s.output1, s.output2 = 0, 0
}

func isFinite(value float64) bool {
	return !math.IsNaN(value) && !math.IsInf(value, 0)
}

func inverseFisher(reference float64) float64 {
	exponent := 2.0 * reference
	exponential := math.Exp(exponent)
	if math.IsInf(exponential, 1) {
		exponential = math.Exp(-exponent)
		return (1.0 - exponential) / (1.0 + exponential)
	}
	return (exponential - 1.0) / (exponential + 1.0)
}

// ContinuationIndex compares a fast smoothed price with a delayed trend reference.
type ContinuationIndex struct {
	mu sync.RWMutex
	core.LineIndicator

	gamma        float64
	order        int
	fast         ultimateSmoother
	slow         ultimateSmoother
	components   [maxOrder]float64
	differences  []float64
	nextSlot     int
	sampleCount  int
	reference    float64
	currentValue float64
}

// NewContinuationIndex constructs a Continuation Index. A nil parameter bundle uses defaults.
func NewContinuationIndex(params *Params) (*ContinuationIndex, error) {
	if params == nil {
		params = DefaultParams()
	}
	if !isFinite(params.Gamma) || params.Gamma < 0 || params.Gamma >= 1 {
		return nil, errors.New("gamma must be finite and in [0, 1)")
	}
	if params.Order < 1 || params.Order > maxOrder {
		return nil, fmt.Errorf("order must be an integer from 1 to %d", maxOrder)
	}
	if params.Length < 1 {
		return nil, errors.New("length must be a positive integer")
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

	mnemonic := resolved.Mnemonic()
	instance := &ContinuationIndex{
		gamma:        params.Gamma,
		order:        params.Order,
		fast:         makeUltimateSmoother(float64(params.Length) / 2.0),
		slow:         makeUltimateSmoother(float64(params.Length)),
		differences:  make([]float64, params.Length),
		currentValue: math.NaN(),
	}
	instance.LineIndicator = core.NewLineIndicator(
		mnemonic, "Continuation Index (CONI) "+mnemonic, barFunc, quoteFunc, tradeFunc, instance.Update,
	)
	return instance, nil
}

// Reset clears the streaming state while preserving configuration.
func (s *ContinuationIndex) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()

	s.fast.reset()
	s.slow.reset()
	clear(s.components[:])
	clear(s.differences)
	s.nextSlot = 0
	s.sampleCount = 0
	s.reference = 0
	s.currentValue = math.NaN()
}

// WarmupBars returns the number of initial accepted samples that produce NaN.
func (s *ContinuationIndex) WarmupBars() int {
	return len(s.differences) - 1
}

// IsPrimed reports whether the normalization window is full.
func (s *ContinuationIndex) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.sampleCount >= len(s.differences)
}

// Value returns the latest value from an accepted sample, initially NaN.
func (s *ContinuationIndex) Value() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.currentValue
}

// Metadata describes the scalar output of the Continuation Index.
func (s *ContinuationIndex) Metadata() core.Metadata {
	return core.BuildMetadata(core.ContinuationIndex, s.Mnemonic, s.Description,
		[]core.OutputText{{Mnemonic: s.Mnemonic, Description: s.Description}})
}

// TryUpdate consumes a finite observation or returns NaN for a missing sample.
// An invalid sample or numeric overflow returns an error without advancing the stream.
func (s *ContinuationIndex) TryUpdate(sample float64) (float64, error) {
	s.mu.Lock()
	defer s.mu.Unlock()

	nan := math.NaN()
	if math.IsNaN(sample) {
		return nan, nil
	}
	if math.IsInf(sample, 0) {
		return nan, errInvalidSample
	}

	passthrough := s.sampleCount < passthroughCount
	fast := s.fast.preview(sample, passthrough)
	slow := s.slow.preview(sample, passthrough)
	components := [maxOrder]float64{slow}
	sum := slow
	for i := 1; i < s.order; i++ {
		previous := s.components[i-1]
		component := float64(-s.gamma*previous) + previous + float64(s.gamma*s.components[i])
		components[i] = component
		sum += component
	}
	difference := fast - sum/float64(s.order)
	if !isFinite(difference) {
		return nan, errOverflow
	}

	magnitude := math.Abs(difference)
	reference := s.reference
	value := nan
	length := len(s.differences)
	if s.sampleCount >= length-1 {
		// Preview the ring with today's magnitude in place of the oldest entry.
		sum = magnitude
		index := s.nextSlot
		for range length - 1 {
			if index == 0 {
				index = length
			}
			index--
			sum += s.differences[index]
		}
		normalizer := sum / float64(length)
		if !isFinite(normalizer) {
			return nan, errOverflow
		}
		if normalizer != 0 {
			reference = 2.0 * difference / normalizer
			if !isFinite(reference) {
				return nan, errOverflow
			}
		}
		value = inverseFisher(reference)
	}

	s.fast.commit(sample, fast)
	s.slow.commit(sample, slow)
	s.components = components
	s.differences[s.nextSlot] = magnitude
	s.nextSlot = (s.nextSlot + 1) % length
	if s.sampleCount < max(length, passthroughCount) {
		s.sampleCount++
	}
	s.reference = reference
	s.currentValue = value
	return value, nil
}

// Update consumes the next sample, panicking on an invalid sample or numeric overflow.
func (s *ContinuationIndex) Update(sample float64) float64 {
	value, err := s.TryUpdate(sample)
	if err != nil {
		panic(err)
	}
	return value
}
