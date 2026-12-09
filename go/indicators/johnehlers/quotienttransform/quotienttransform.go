// Package quotienttransform implements John F. Ehlers' Quotient Transform / Early-Onset Trend Indicator (QUOTR)
// (Technical Analysis of Stocks & Commodities, August 2014).
package quotienttransform

import (
	"errors"
	"fmt"
	"math"
	"sync"

	"zpano/entities"
	"zpano/indicators/core"
)

const (
	highpassPeriod   = 100.0
	peakDecay        = 0.991
	minLowpassPeriod = 2.0
	warmupBars       = 4
)

func isFiniteFloat(number float64) bool {
	return !math.IsNaN(number) && !math.IsInf(number, 0)
}

// ApplyQuotientTransform applies (x + k) / (k * x + 1) directly to an oscillator bounded in [-1, 1].
func ApplyQuotientTransform(normalizedInput, k float64) (float64, error) {
	if !isFiniteFloat(k) || k <= -1.0 || k >= 1.0 {
		return math.NaN(), errors.New("k must be finite and strictly between -1 and 1")
	}
	if k == 0 {
		k = 0
	}
	if math.IsNaN(normalizedInput) {
		return math.NaN(), nil
	}
	if !isFiniteFloat(normalizedInput) || normalizedInput < -1.0 || normalizedInput > 1.0 {
		return math.NaN(), errors.New("normalizedInput must be in [-1, 1] or NaN")
	}
	return (normalizedInput + k) / (k*normalizedInput + 1.0), nil
}

// QuotientTransformState holds an immutable diagnostic snapshot of committed internal state.
type QuotientTransformState struct {
	SamplesSeen int
	Price1      float64
	Price2      float64
	Hp1         float64
	Hp2         float64
	Filt1       float64
	Filt2       float64
	Peak        float64
	Normalized  float64
}

// QuotientTransform implements Ehlers' Quotient Transform / Early-Onset Trend Indicator (QUOTR).
type QuotientTransform struct {
	mu sync.RWMutex
	core.LineIndicator

	params  Params
	hpGain  float64
	hpDecay float64
	c1      float64
	c2      float64
	c3      float64

	samplesSeen  int
	price1       float64
	price2       float64
	hp1          float64
	hp2          float64
	filt1        float64
	filt2        float64
	peak         float64
	normalized   float64
	currentValue float64
}

// NewQuotientTransformDefault creates a QuotientTransform instance with Ehlers' August 2014 defaults.
func NewQuotientTransformDefault() (*QuotientTransform, error) {
	return NewQuotientTransform(DefaultParams())
}

// NewQuotientTransformParams creates a QuotientTransform instance from supplied parameters.
func NewQuotientTransformParams(params *Params) (*QuotientTransform, error) {
	return NewQuotientTransform(params)
}

// NewQuotientTransform creates a QuotientTransform instance using the supplied parameters.
func NewQuotientTransform(params *Params) (*QuotientTransform, error) {
	const invalid = "invalid quotient transform parameters"

	source := params
	if source == nil {
		source = DefaultParams()
	}

	if !isFiniteFloat(source.LowpassPeriod) || source.LowpassPeriod < minLowpassPeriod {
		return nil, fmt.Errorf("%s: lowpass_period must be finite and at least 2 bars", invalid)
	}
	if !isFiniteFloat(source.K) || source.K <= -1.0 || source.K >= 1.0 {
		return nil, fmt.Errorf("%s: k must be finite and strictly between -1 and 1", invalid)
	}

	normalizedParams := *source
	if normalizedParams.LowpassPeriod == 0 {
		normalizedParams.LowpassPeriod = 0
	}
	if normalizedParams.K == 0 {
		normalizedParams.K = 0
	}

	barComponent := normalizedParams.BarComponent
	if barComponent == 0 {
		barComponent = entities.DefaultBarComponent
	}
	quoteComponent := normalizedParams.QuoteComponent
	if quoteComponent == 0 {
		quoteComponent = entities.DefaultQuoteComponent
	}
	tradeComponent := normalizedParams.TradeComponent
	if tradeComponent == 0 {
		tradeComponent = entities.DefaultTradeComponent
	}

	barFunc, err := entities.BarComponentFunc(barComponent)
	if err != nil {
		return nil, fmt.Errorf("%s: %w", invalid, err)
	}
	quoteFunc, err := entities.QuoteComponentFunc(quoteComponent)
	if err != nil {
		return nil, fmt.Errorf("%s: %w", invalid, err)
	}
	tradeFunc, err := entities.TradeComponentFunc(tradeComponent)
	if err != nil {
		return nil, fmt.Errorf("%s: %w", invalid, err)
	}

	hpAngle := math.Sqrt(2.0) * math.Pi / highpassPeriod
	tangent := math.Tan(hpAngle / 2.0)
	alpha1 := 2.0 * tangent / (1.0 + tangent)
	hpGain := 1.0 - alpha1/2.0
	hpDecay := 1.0 - alpha1

	angle := math.Sqrt(2.0) * math.Pi / normalizedParams.LowpassPeriod
	a1 := math.Exp(-angle)
	c2 := 2.0 * a1 * math.Cos(angle)
	c3 := -a1 * a1
	c1 := 1.0 - c2 - c3
	if !isFiniteFloat(hpGain) || !isFiniteFloat(hpDecay) || !isFiniteFloat(c1) || !isFiniteFloat(c2) || !isFiniteFloat(c3) {
		return nil, fmt.Errorf("%s: parameters must yield finite filter coefficients", invalid)
	}

	mnemonic := normalizedParams.Mnemonic()
	description := "Quotient Transform " + mnemonic

	instance := &QuotientTransform{
		params:       normalizedParams,
		hpGain:       hpGain,
		hpDecay:      hpDecay,
		c1:           c1,
		c2:           c2,
		c3:           c3,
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

// Reset clears all streaming state while preserving configuration.
func (s *QuotientTransform) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()

	s.samplesSeen = 0
	s.price1 = 0.0
	s.price2 = 0.0
	s.hp1 = 0.0
	s.hp2 = 0.0
	s.filt1 = 0.0
	s.filt2 = 0.0
	s.peak = 0.0
	s.normalized = 0.0
	s.currentValue = math.NaN()
}

// LowpassPeriod returns the configured SuperSmoother low-pass period in bars.
func (s *QuotientTransform) LowpassPeriod() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.params.LowpassPeriod
}

// K returns the configured quotient transform bias parameter.
func (s *QuotientTransform) K() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.params.K
}

// WarmupBars returns the number of initial unprimed NaN observations (4).
func (s *QuotientTransform) WarmupBars() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return warmupBars
}

// SamplesSeen returns the number of accepted finite observations processed so far.
func (s *QuotientTransform) SamplesSeen() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.samplesSeen
}

// Value returns the latest published QUOTR output (or NaN before warmup completes).
func (s *QuotientTransform) Value() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.currentValue
}

// IsPrimed indicates whether the indicator has processed at least 5 finite observations.
func (s *QuotientTransform) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.samplesSeen > warmupBars
}

// State returns an immutable diagnostic snapshot of committed internal state.
func (s *QuotientTransform) State() QuotientTransformState {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return QuotientTransformState{
		SamplesSeen: s.samplesSeen,
		Price1:      s.price1,
		Price2:      s.price2,
		Hp1:         s.hp1,
		Hp2:         s.hp2,
		Filt1:       s.filt1,
		Filt2:       s.filt2,
		Peak:        s.peak,
		Normalized:  s.normalized,
	}
}

// Metadata describes the output data of the indicator.
func (s *QuotientTransform) Metadata() core.Metadata {
	return core.BuildMetadata(
		core.QuotientTransform,
		s.LineIndicator.Mnemonic,
		s.LineIndicator.Description,
		[]core.OutputText{
			{Mnemonic: s.LineIndicator.Mnemonic, Description: s.LineIndicator.Description},
		},
	)
}

// TryUpdate feeds the next scalar sample and returns the quotient value or an error on invalid/inadmissible input.
func (s *QuotientTransform) TryUpdate(sample float64) (float64, error) {
	s.mu.Lock()
	defer s.mu.Unlock()

	if math.IsInf(sample, 0) {
		return math.NaN(), errors.New("sample must be finite or NaN (missing sample)")
	}
	if math.IsNaN(sample) {
		return math.NaN(), nil
	}

	var hp float64
	var filt float64
	var peak float64
	normalized := s.normalized

	if s.samplesSeen >= 2 {
		secondDifference := sample - 2.0*s.price1 + s.price2
		if !isFiniteFloat(secondDifference) {
			return math.NaN(), errors.New("second difference must be finite")
		}
		hp = s.hpGain*s.hpGain*secondDifference + 2.0*s.hpDecay*s.hp1 - s.hpDecay*s.hpDecay*s.hp2
		if !isFiniteFloat(hp) {
			return math.NaN(), errors.New("highpass output must be finite")
		}

		hpSum := hp + s.hp1
		if !isFiniteFloat(hpSum) {
			return math.NaN(), errors.New("highpass input sum must be finite")
		}
		filt = s.c1*hpSum/2.0 + s.c2*s.filt1 + s.c3*s.filt2
		if !isFiniteFloat(filt) {
			return math.NaN(), errors.New("supersmoother output must be finite")
		}

		peak = peakDecay * s.peak
		if math.Abs(filt) > peak {
			peak = math.Abs(filt)
		}
		if peak != 0.0 {
			normalized = filt / peak
		}
	}

	quotient := (normalized + s.params.K) / (s.params.K*normalized + 1.0)
	if !isFiniteFloat(quotient) {
		return math.NaN(), errors.New("quotient output must be finite")
	}

	s.price2 = s.price1
	s.price1 = sample
	s.hp2 = s.hp1
	s.hp1 = hp
	s.filt2 = s.filt1
	s.filt1 = filt
	s.peak = peak
	s.normalized = normalized
	s.samplesSeen++

	if s.samplesSeen > warmupBars {
		s.currentValue = quotient
		return quotient, nil
	}
	s.currentValue = math.NaN()
	return math.NaN(), nil
}

// Update feeds the next scalar sample and returns the quotient value, panicking on non-NaN invalid/inadmissible input.
func (s *QuotientTransform) Update(sample float64) float64 {
	computed, err := s.TryUpdate(sample)
	if err != nil {
		panic(err)
	}
	return computed
}
