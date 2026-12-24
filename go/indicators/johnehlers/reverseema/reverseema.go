// Package reverseema implements John Ehlers' Reverse EMA from his September 2017 TASC article.
package reverseema

import (
	"errors"
	"math"
	"sync"

	"zpano/entities"
	"zpano/indicators/core"
)

const warmupBars = 8

// ReverseEma is a price-unit oscillator with a forward EMA and eight one-bar reverse stages.
type ReverseEma struct {
	mu sync.RWMutex
	core.LineIndicator

	alpha        float64
	complement   float64
	gains        [warmupBars]float64
	ema          float64
	stages       [warmupBars]float64
	count        int
	currentValue float64
}

// NewReverseEma creates a Reverse EMA with the supplied parameters, or defaults if nil.
func NewReverseEma(params *Params) (*ReverseEma, error) {
	if params == nil {
		params = DefaultParams()
	}
	alpha := params.Alpha
	if !(alpha > 0 && alpha <= 1) {
		return nil, errors.New("alpha must be finite and in (0, 1]")
	}
	bar, quote, trade := params.components()
	barFunc, err := entities.BarComponentFunc(bar)
	if err != nil {
		return nil, err
	}
	quoteFunc, err := entities.QuoteComponentFunc(quote)
	if err != nil {
		return nil, err
	}
	tradeFunc, err := entities.TradeComponentFunc(trade)
	if err != nil {
		return nil, err
	}

	complement := 1.0 - alpha
	subject := &ReverseEma{alpha: alpha, complement: complement, currentValue: math.NaN()}
	subject.gains[0] = complement
	if complement != 0 {
		// Integer powers in math.Pow use repeated squaring, which magnifies rounding in the fixtures.
		logarithm := math.Log(complement)
		for i, exponent := range [...]float64{2, 4, 8, 16, 32, 64, 128} {
			subject.gains[i+1] = math.Exp(exponent * logarithm)
		}
	}

	mnemonic := params.Mnemonic()
	description := "Reverse EMA (REEMA) " + mnemonic
	subject.LineIndicator = core.NewLineIndicator(mnemonic, description, barFunc, quoteFunc, tradeFunc, subject.Update)
	return subject, nil
}

// Alpha returns the configured new-sample weight.
func (s *ReverseEma) Alpha() float64 {
	return s.alpha
}

// WarmupBars returns the number of accepted samples before the first output.
func (s *ReverseEma) WarmupBars() int {
	return warmupBars
}

// IsPrimed reports whether the reverse stages have a full history.
func (s *ReverseEma) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.count > warmupBars
}

// Value returns the latest published value, or NaN before priming.
func (s *ReverseEma) Value() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.currentValue
}

// Reset restores zero prehistory and clears the latest value.
func (s *ReverseEma) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()
	s.ema = 0
	clear(s.stages[:])
	s.count = 0
	s.currentValue = math.NaN()
}

// Metadata describes the scalar oscillator output.
func (s *ReverseEma) Metadata() core.Metadata {
	return core.BuildMetadata(core.ReverseEma, s.Mnemonic, s.Description,
		[]core.OutputText{{Mnemonic: s.Mnemonic, Description: s.Description}})
}

// TryUpdate consumes one sample, skipping NaN and returning an error on infinities.
func (s *ReverseEma) TryUpdate(sample float64) (float64, error) {
	s.mu.Lock()
	defer s.mu.Unlock()

	if math.IsNaN(sample) {
		return math.NaN(), nil
	}
	if math.IsInf(sample, 0) {
		return math.NaN(), errors.New("sample must be finite or NaN")
	}

	// Explicit conversions preserve separate binary64 rounding on FMA-capable targets.
	ema := float64(s.alpha*sample) + float64(s.complement*s.ema)
	currentInput, previousInput := ema, s.ema
	// The powers define gains. Every stage reads the preceding stage's one-bar history.
	for i, gain := range s.gains {
		oldStage := s.stages[i]
		newStage := float64(gain*currentInput) + previousInput
		s.stages[i] = newStage
		currentInput, previousInput = newStage, oldStage
	}
	s.ema = ema
	if s.count <= warmupBars {
		s.count++
	}
	if s.count <= warmupBars {
		return math.NaN(), nil
	}
	s.currentValue = ema - float64(s.alpha*currentInput)
	return s.currentValue, nil
}

// Update consumes one sample, panicking on infinite input.
func (s *ReverseEma) Update(sample float64) float64 {
	value, err := s.TryUpdate(sample)
	if err != nil {
		panic(err)
	}
	return value
}
