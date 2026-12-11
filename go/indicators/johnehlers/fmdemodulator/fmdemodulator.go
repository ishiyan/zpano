// Package fmdemodulator implements John F. Ehlers' FM Demodulator (FMD), TASC May 2021.
package fmdemodulator

import (
	"errors"
	"math"
	"sync"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
)

// FmDemodulator hard-limits Close-Open with gain 10 and smooths it with a
// two-pole recurrence. The first two raw derivatives seed output history,
// while limited derivatives seed separate input history. Work and storage are O(1).
type FmDemodulator struct {
	mu                         sync.RWMutex
	params                     Params
	mnemonic                   string
	description                string
	c1, c2, c3                 float64
	bars, count                int
	previousClose              float64
	hasPreviousClose           bool
	limited1, output1, output2 float64
	currentValue               float64
}

var _ core.Indicator = (*FmDemodulator)(nil)

// NewFmDemodulator creates FMD from supplied parameters; nil uses article defaults.
func NewFmDemodulator(params *Params) (*FmDemodulator, error) {
	source := params
	if source == nil {
		source = DefaultParams()
	}
	if source.Period < 1 {
		return nil, errors.New("period must be a positive integer")
	}
	if source.InputMode != "close_open" && source.InputMode != "close_difference" {
		return nil, errors.New("inputMode must be close_open or close_difference")
	}
	angle := math.Sqrt(2.0) * math.Pi / float64(source.Period)
	a1 := math.Exp(-angle)
	cosine := math.Cos(angle)
	if angle < 0.1 {
		// The half-angle identity avoids Go Cos's one-ulp error near 1,
		// which long-period feedback amplifies beyond the reference tolerance.
		sine := math.Sin(angle / 2.0)
		cosine = 1.0 - 2.0*sine*sine
	}
	c2 := 2.0 * a1 * cosine
	c3 := -a1 * a1
	c1 := 1.0 - c2 - c3
	if !(a1 > 0.0 && a1 < 1.0) || !isFinite(c1) || c1 <= 0.0 {
		return nil, errors.New("period must yield numerically resolvable stable coefficients")
	}
	mnemonic := source.Mnemonic()
	return &FmDemodulator{params: *source, mnemonic: mnemonic,
		description: "FM Demodulator (FMD) " + mnemonic,
		c1:          c1, c2: c2, c3: c3, currentValue: math.NaN()}, nil
}

// Reset clears all observations while retaining configuration and coefficients.
func (s *FmDemodulator) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()
	s.bars, s.count = 0, 0
	s.previousClose, s.hasPreviousClose = 0, false
	s.limited1, s.output1, s.output2 = 0, 0, 0
	s.currentValue = math.NaN()
}

// Period returns the configured smoother critical period.
func (s *FmDemodulator) Period() int {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.params.Period
}

// InputMode returns the fixed input contract.
func (s *FmDemodulator) InputMode() string {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.params.InputMode
}

// WarmupBars returns the NaN-prefix length, independent of IIR settling.
func (s *FmDemodulator) WarmupBars() int {
	s.mu.RLock()
	defer s.mu.RUnlock()
	if s.params.InputMode == "close_difference" {
		return 1
	}
	return 0
}

// SamplesSeen returns the number of accepted price observations.
func (s *FmDemodulator) SamplesSeen() int {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.bars
}

// Value returns the latest accepted output, or NaN before priming.
func (s *FmDemodulator) Value() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.currentValue
}

// IsPrimed reports availability after the first valid derivative.
func (s *FmDemodulator) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.count > 0
}

// Metadata describes FMD's single scalar oscillator output.
func (s *FmDemodulator) Metadata() core.Metadata {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return core.BuildMetadata(core.FmDemodulator, s.mnemonic, s.description,
		[]core.OutputText{{Mnemonic: s.mnemonic, Description: s.description}})
}

func isFinite(value float64) bool { return !math.IsNaN(value) && !math.IsInf(value, 0) }

// TryUpdate accepts close/open, or one close in close_difference mode.
// Invalid inputs and arithmetic overflow leave all committed fields unchanged.
func (s *FmDemodulator) TryUpdate(close float64, openValues ...float64) (float64, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	return s.update(close, openValues)
}

// Update accepts close/open, or one close in close_difference mode, panicking on error.
func (s *FmDemodulator) Update(close float64, openValues ...float64) float64 {
	s.mu.Lock()
	defer s.mu.Unlock()
	result, err := s.update(close, openValues)
	if err != nil {
		panic(err)
	}
	return result
}

func (s *FmDemodulator) update(close float64, openValues []float64) (float64, error) {
	if !isFinite(close) {
		return math.NaN(), errors.New("close must be finite")
	}
	reference := s.previousClose
	if s.params.InputMode == "close_open" {
		if len(openValues) != 1 || !isFinite(openValues[0]) {
			return math.NaN(), errors.New("one finite open value is required")
		}
		reference = openValues[0]
	} else {
		if len(openValues) != 0 {
			return math.NaN(), errors.New("omit open in close_difference mode")
		}
		if !s.hasPreviousClose {
			s.previousClose, s.hasPreviousClose = close, true
			s.bars++
			s.currentValue = math.NaN()
			return s.currentValue, nil
		}
	}
	derivative := close - reference
	if !isFinite(derivative) {
		return math.NaN(), errors.New("bar difference overflowed")
	}
	limited := 10.0 * derivative
	if !isFinite(limited) {
		return math.NaN(), errors.New("limiter multiplication overflowed")
	}
	if limited > 1.0 {
		limited = 1.0
	}
	if limited < -1.0 {
		limited = -1.0
	}
	currentBar := s.count + 1
	result := derivative
	if currentBar >= 3 {
		// Explicit conversions preserve the reference's rounded binary64 products.
		result = float64(s.c1*(limited+s.limited1))/2.0 + float64(s.c2*s.output1) + float64(s.c3*s.output2)
		if !isFinite(result) {
			return math.NaN(), errors.New("SuperSmoother arithmetic overflowed")
		}
	}
	s.limited1 = limited
	s.output2, s.output1 = s.output1, result
	s.previousClose, s.hasPreviousClose = close, true
	s.count = currentBar
	s.bars++
	s.currentValue = result
	return result, nil
}

func (s *FmDemodulator) updateEntity(time time.Time, close, open float64) core.Output {
	result := math.NaN()
	if s.params.InputMode == "close_open" {
		result = s.Update(close, open)
	} else {
		result = s.Update(close)
	}
	return core.Output{entities.Scalar{Time: time, Value: result}}
}

// UpdateBar uses Close-Open, or successive closes.
func (s *FmDemodulator) UpdateBar(sample *entities.Bar) core.Output {
	return s.updateEntity(sample.Time, sample.Close, sample.Open)
}

// UpdateQuote uses Ask-Bid, or successive mid-prices.
func (s *FmDemodulator) UpdateQuote(sample *entities.Quote) core.Output {
	close := sample.Ask
	if s.params.InputMode == "close_difference" {
		close = sample.Mid()
	}
	return s.updateEntity(sample.Time, close, sample.Bid)
}

// UpdateScalar uses zero paired movement, or successive scalar values.
func (s *FmDemodulator) UpdateScalar(sample *entities.Scalar) core.Output {
	return s.updateEntity(sample.Time, sample.Value, sample.Value)
}

// UpdateTrade uses zero paired movement, or successive trade prices.
func (s *FmDemodulator) UpdateTrade(sample *entities.Trade) core.Output {
	return s.updateEntity(sample.Time, sample.Price, sample.Price)
}
