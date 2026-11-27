// Package hurstcoefficient implements John F. Ehlers' Hurst Coefficient indicator
// (Cycle Analytics for Traders, Chapter 6, Listing 6-1).
package hurstcoefficient

import (
	"errors"
	"fmt"
	"math"
	"sync"

	"zpano/entities"
	"zpano/indicators/core"
)

const minSmoothingPeriod = 2.0

var (
	sqrtTwoPi = math.Sqrt(2.0) * math.Pi
	lnTwo     = math.Log(2.0)
)

func isFiniteFloat(number float64) bool {
	return !math.IsNaN(number) && !math.IsInf(number, 0)
}

func superSmootherCoefficients(smoothingPeriod float64) (float64, float64, float64, error) {
	angle := sqrtTwoPi / smoothingPeriod
	aFactor := math.Exp(-angle)
	c2 := 2.0 * aFactor * math.Cos(angle)
	c3 := -aFactor * aFactor
	c1 := 1.0 - c2 - c3
	if !(aFactor > 0.0 && aFactor < 1.0 && c1 > 0.0 && isFiniteFloat(c1) && isFiniteFloat(c2) && isFiniteFloat(c3)) {
		return 0.0, 0.0, 0.0, errors.New("smoothing period must yield resolvable stable coefficients")
	}
	return c1, c2, c3, nil
}

// HurstCoefficientState holds an immutable diagnostic snapshot of committed internal state.
type HurstCoefficientState struct {
	AcceptedSamples  int
	N1               float64
	N2               float64
	N3               float64
	Dimension        float64
	Hurst            float64
	Value            float64
	DimensionUpdated bool
}

// HurstCoefficient implements Ehlers' Hurst Coefficient (HURST).
type HurstCoefficient struct {
	mu sync.RWMutex
	core.LineIndicator

	params     Params
	halfLength int
	c1         float64
	c2         float64
	c3         float64

	history          []float64
	samplesSeen      int
	n1               float64
	n2               float64
	n3               float64
	dimension        float64
	hurst            float64
	y1               float64
	y2               float64
	dimensionUpdated bool
	currentValue     float64
}

// NewHurstCoefficientDefault creates a HurstCoefficient instance with Ehlers' Listing 6-1 defaults.
func NewHurstCoefficientDefault() (*HurstCoefficient, error) {
	return NewHurstCoefficient(DefaultParams())
}

// NewHurstCoefficientParams creates a HurstCoefficient instance from supplied parameters.
func NewHurstCoefficientParams(params *Params) (*HurstCoefficient, error) {
	return NewHurstCoefficient(params)
}

// NewHurstCoefficient creates a HurstCoefficient instance using the supplied parameters.
func NewHurstCoefficient(params *Params) (*HurstCoefficient, error) {
	const invalid = "invalid hurst coefficient parameters"

	source := params
	if source == nil {
		source = DefaultParams()
	}

	if source.Length < 2 || source.Length%2 != 0 {
		return nil, fmt.Errorf("%s: length must be an even integer >= 2", invalid)
	}
	if !isFiniteFloat(source.SmoothingPeriod) || source.SmoothingPeriod < minSmoothingPeriod {
		return nil, fmt.Errorf("%s: smoothing_period must be a finite real >= 2", invalid)
	}

	c1, c2, c3, err := superSmootherCoefficients(source.SmoothingPeriod)
	if err != nil {
		return nil, fmt.Errorf("%s: %w", invalid, err)
	}

	barComp := source.BarComponent
	if barComp == 0 {
		barComp = entities.DefaultBarComponent
	}
	quoteComp := source.QuoteComponent
	if quoteComp == 0 {
		quoteComp = entities.DefaultQuoteComponent
	}
	tradeComp := source.TradeComponent
	if tradeComp == 0 {
		tradeComp = entities.DefaultTradeComponent
	}

	barFunc, err := entities.BarComponentFunc(barComp)
	if err != nil {
		return nil, fmt.Errorf("%s: %w", invalid, err)
	}
	quoteFunc, err := entities.QuoteComponentFunc(quoteComp)
	if err != nil {
		return nil, fmt.Errorf("%s: %w", invalid, err)
	}
	tradeFunc, err := entities.TradeComponentFunc(tradeComp)
	if err != nil {
		return nil, fmt.Errorf("%s: %w", invalid, err)
	}

	mnemonic := source.Mnemonic()
	description := "Hurst Coefficient " + mnemonic

	instance := &HurstCoefficient{
		params:       *source,
		halfLength:   source.Length / 2,
		c1:           c1,
		c2:           c2,
		c3:           c3,
		history:      make([]float64, source.Length),
		currentValue: math.NaN(),
	}
	instance.LineIndicator = core.NewLineIndicator(
		mnemonic,
		description,
		barFunc,
		quoteFunc,
		tradeFunc,
		instance.Update,
	)

	return instance, nil
}

// Reset clears all streaming state while preserving configuration and coefficients.
func (s *HurstCoefficient) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()

	clear(s.history)
	s.samplesSeen = 0
	s.n1 = 0.0
	s.n2 = 0.0
	s.n3 = 0.0
	s.dimension = 0.0
	s.hurst = 0.0
	s.y1 = 0.0
	s.y2 = 0.0
	s.dimensionUpdated = false
	s.currentValue = math.NaN()
}

// Length returns the configured full range measurement window in bars.
func (s *HurstCoefficient) Length() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.params.Length
}

// SmoothingPeriod returns the configured SuperSmoother cutoff period in bars.
func (s *HurstCoefficient) SmoothingPeriod() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.params.SmoothingPeriod
}

// WarmupBars returns the number of leading unprimed observations (equal to Length).
func (s *HurstCoefficient) WarmupBars() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.params.Length
}

// SamplesSeen returns the number of accepted finite observations processed so far.
func (s *HurstCoefficient) SamplesSeen() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.samplesSeen
}

// Value returns the latest published Hurst Coefficient output (or NaN before priming).
func (s *HurstCoefficient) Value() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.currentValue
}

// IsPrimed indicates whether the indicator has accumulated at least Length + 1 valid observations.
func (s *HurstCoefficient) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.samplesSeen > s.params.Length
}

// State returns an immutable diagnostic snapshot of committed internal HurstCoefficient state.
func (s *HurstCoefficient) State() HurstCoefficientState {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return HurstCoefficientState{
		AcceptedSamples:  s.samplesSeen,
		N1:               s.n1,
		N2:               s.n2,
		N3:               s.n3,
		Dimension:        s.dimension,
		Hurst:            s.hurst,
		Value:            s.y1,
		DimensionUpdated: s.dimensionUpdated,
	}
}

// Metadata describes the output data of the indicator.
func (s *HurstCoefficient) Metadata() core.Metadata {
	return core.BuildMetadata(
		core.HurstCoefficient,
		s.LineIndicator.Mnemonic,
		s.LineIndicator.Description,
		[]core.OutputText{
			{Mnemonic: s.LineIndicator.Mnemonic, Description: s.LineIndicator.Description},
		},
	)
}

// TryUpdate feeds the next scalar sample and returns the Hurst coefficient or an error on invalid/overflowing input.
func (s *HurstCoefficient) TryUpdate(sample float64) (float64, error) {
	s.mu.Lock()
	defer s.mu.Unlock()

	if math.IsInf(sample, 0) {
		return math.NaN(), errors.New("input must be finite or NaN (missing sample)")
	}
	if math.IsNaN(sample) {
		return math.NaN(), nil
	}

	windowLength := s.params.Length
	half := s.halfLength

	recentHigh := sample
	recentLow := sample
	for index := 1; index < half; index++ {
		entry := s.history[index-1]
		if entry > recentHigh {
			recentHigh = entry
		}
		if entry < recentLow {
			recentLow = entry
		}
	}
	n1 := (recentHigh - recentLow) / float64(half)

	olderHigh := s.history[half-1]
	olderLow := olderHigh
	for index := half + 1; index < windowLength; index++ {
		entry := s.history[index-1]
		if entry > olderHigh {
			olderHigh = entry
		}
		if entry < olderLow {
			olderLow = entry
		}
	}
	n2 := (olderHigh - olderLow) / float64(half)

	fullHigh := recentHigh
	if olderHigh > fullHigh {
		fullHigh = olderHigh
	}
	fullLow := recentLow
	if olderLow < fullLow {
		fullLow = olderLow
	}
	n3 := (fullHigh - fullLow) / float64(windowLength)

	dimension := s.dimension
	updated := n1 > 0.0 && n2 > 0.0 && n3 > 0.0
	if updated {
		dimension = 0.5 * ((math.Log(n1+n2)-math.Log(n3))/lnTwo + s.dimension)
	}
	hurst := 2.0 - dimension
	candidateValue := s.c1*(hurst+s.hurst)/2.0 + s.c2*s.y1 + s.c3*s.y2

	if !isFiniteFloat(n1) || !isFiniteFloat(n2) || !isFiniteFloat(n3) || !isFiniteFloat(dimension) || !isFiniteFloat(hurst) || !isFiniteFloat(candidateValue) {
		return math.NaN(), errors.New("indicator arithmetic overflowed")
	}

	copy(s.history[1:], s.history[:windowLength-1])
	s.history[0] = sample
	s.n1 = n1
	s.n2 = n2
	s.n3 = n3
	s.dimension = dimension
	s.hurst = hurst
	s.dimensionUpdated = updated
	s.y2 = s.y1
	s.y1 = candidateValue
	s.samplesSeen++

	if s.samplesSeen > windowLength {
		s.currentValue = candidateValue
		return candidateValue, nil
	}

	s.currentValue = math.NaN()
	return math.NaN(), nil
}

// Update feeds the next scalar sample and returns the Hurst coefficient, panicking on non-NaN invalid/overflowing input.
func (s *HurstCoefficient) Update(sample float64) float64 {
	computed, err := s.TryUpdate(sample)
	if err != nil {
		panic(err)
	}
	return computed
}
