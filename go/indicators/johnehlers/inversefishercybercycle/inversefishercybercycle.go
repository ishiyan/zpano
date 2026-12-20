// Package inversefishercybercycle implements the Cyber Cycle oscillator from
// John Ehlers' May 2004 article The Inverse Fisher Transform.
package inversefishercybercycle

import (
	"errors"
	"math"
	"sync"

	"zpano/entities"
	"zpano/indicators/core"
)

const startupBars = 6

// InverseFisherCyberCycle applies the inverse Fisher transform to Ehlers' Cyber Cycle.
type InverseFisherCyberCycle struct {
	mu sync.RWMutex
	core.LineIndicator

	feedforward, feedback1, feedback2 float64
	price1, price2, price3            float64
	smooth1, smooth2                  float64
	cycle1, cycle2                    float64
	startupCount                      int
	currentValue                      float64
}

// NewInverseFisherCyberCycleDefault creates IFCC with the reference defaults.
func NewInverseFisherCyberCycleDefault() (*InverseFisherCyberCycle, error) {
	return NewInverseFisherCyberCycle(DefaultParams())
}

// NewInverseFisherCyberCycle creates IFCC with the supplied parameters.
func NewInverseFisherCyberCycle(params *Params) (*InverseFisherCyberCycle, error) {
	if params == nil {
		params = DefaultParams()
	}
	alpha := params.Alpha
	pole := 1.0 - alpha
	if !(alpha > 0.0 && alpha <= 1.0) || pole == 1.0 {
		return nil, errors.New("alpha must be finite in (0, 1] and produce a pole below one")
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

	gain := 1.0 - float64(0.5*alpha)
	subject := &InverseFisherCyberCycle{
		feedforward: gain * gain, feedback1: 2.0 * pole, feedback2: pole * pole,
		currentValue: math.NaN(),
	}
	mnemonic := params.Mnemonic()
	description := "Inverse Fisher Cyber Cycle (IFCC) " + mnemonic
	subject.LineIndicator = core.NewLineIndicator(mnemonic, description, barFunc, quoteFunc, tradeFunc, subject.Update)
	return subject, nil
}

// Reset restores zero prehistory and clears the latest value.
func (s *InverseFisherCyberCycle) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()
	s.startupCount = 0
	s.price1, s.price2, s.price3 = 0, 0, 0
	s.smooth1, s.smooth2, s.cycle1, s.cycle2 = 0, 0, 0, 0
	s.currentValue = math.NaN()
}

// WarmupBars returns the number of accepted samples before the first output.
func (s *InverseFisherCyberCycle) WarmupBars() int {
	return 0
}

// IsPrimed reports whether a sample has been accepted.
func (s *InverseFisherCyberCycle) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.startupCount > 0
}

// Value returns the latest accepted output, or NaN before priming.
func (s *InverseFisherCyberCycle) Value() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.currentValue
}

// Metadata describes the scalar oscillator output.
func (s *InverseFisherCyberCycle) Metadata() core.Metadata {
	return core.BuildMetadata(core.InverseFisherCyberCycle, s.Mnemonic, s.Description,
		[]core.OutputText{{Mnemonic: s.Mnemonic, Description: s.Description}})
}

// TryUpdate consumes one sample and reports invalid input or arithmetic.
func (s *InverseFisherCyberCycle) TryUpdate(price float64) (float64, error) {
	s.mu.Lock()
	defer s.mu.Unlock()

	if math.IsNaN(price) {
		return math.NaN(), nil
	}
	if math.IsInf(price, 0) {
		return math.NaN(), errors.New("sample must be finite or NaN")
	}

	// Explicit conversions preserve separate rounding of the products on FMA-capable targets.
	smooth := (price + float64(2.0*s.price1) + float64(2.0*s.price2) + s.price3) / 6.0
	if math.IsNaN(smooth) || math.IsInf(smooth, 0) {
		return math.NaN(), errors.New("Cyber Cycle smoother overflowed")
	}
	startup := s.startupCount < startupBars
	var cycle float64
	if startup {
		cycle = (price - float64(2.0*s.price1) + s.price2) / 4.0
	} else {
		cycle = float64(s.feedforward*(smooth-float64(2.0*s.smooth1)+s.smooth2)) +
			float64(s.feedback1*s.cycle1) - float64(s.feedback2*s.cycle2)
	}
	if math.IsNaN(cycle) || math.IsInf(cycle, 0) {
		return math.NaN(), errors.New("Cyber Cycle arithmetic overflowed")
	}

	var value float64
	switch {
	case cycle > 350.0:
		value = 1.0
	case cycle < -350.0:
		value = -1.0
	default:
		exponential := math.Exp(2.0 * cycle)
		value = (exponential - 1.0) / (exponential + 1.0)
	}

	// Preserve both Smooth and raw Cycle seeds for the first recursive bar.
	s.price1, s.price2, s.price3 = price, s.price1, s.price2
	s.smooth1, s.smooth2 = smooth, s.smooth1
	s.cycle1, s.cycle2 = cycle, s.cycle1
	if startup {
		s.startupCount++
	}
	s.currentValue = value
	return value, nil
}

// Update consumes one sample, panicking on invalid input or arithmetic.
func (s *InverseFisherCyberCycle) Update(price float64) float64 {
	value, err := s.TryUpdate(price)
	if err != nil {
		panic(err)
	}
	return value
}
