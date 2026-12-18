// Package evenbettersinewave implements John Ehlers' Even Better Sinewave
// (Cycle Analytics for Traders, Listing 12-1).
package evenbettersinewave

import (
	"errors"
	"math"
	"sync"

	"zpano/entities"
	"zpano/indicators/core"
)

const primingCount = 5

var (
	errInvalidSample = errors.New("sample must be finite or NaN")
	errOverflow      = errors.New("Even Better Sinewave arithmetic overflowed")
)

// EvenBetterSinewave normalizes the mean of three successive filtered samples by their RMS.
type EvenBetterSinewave struct {
	mu sync.RWMutex
	core.LineIndicator

	pole             float64
	highPassGain     float64
	c1, c2, c3       float64
	previousSample   float64
	previousHighPass float64
	previousFiltered float64
	olderFiltered    float64
	normalized       float64
	sampleCount      int
}

func isFinite(value float64) bool {
	return !math.IsNaN(value) && !math.IsInf(value, 0)
}

// NewEvenBetterSinewave constructs an Even Better Sinewave. A nil parameter bundle uses defaults.
func NewEvenBetterSinewave(params *Params) (*EvenBetterSinewave, error) {
	if params == nil {
		params = DefaultParams()
	}
	duration, smoothingPeriod := params.Duration, params.SmoothingPeriod
	if !isFinite(duration) || duration < 5 {
		return nil, errors.New("duration must be finite and at least 5")
	}
	if !isFinite(smoothingPeriod) || smoothingPeriod < 2 {
		return nil, errors.New("smoothingPeriod must be finite and at least 2")
	}

	highPassAngle := 2.0 * math.Pi / duration
	pole := (1.0 - math.Sin(highPassAngle)) / math.Cos(highPassAngle)
	highPassGain := 0.5 * (1.0 + pole)
	smootherAngle := math.Sqrt(2.0) * math.Pi / smoothingPeriod
	damping := math.Exp(-smootherAngle)
	c2 := float64(2.0 * damping * math.Cos(smootherAngle))
	c3 := float64(-damping * damping)
	c1 := 1.0 - c2 - c3
	if !(0 < pole && pole < 1 && 0 < damping && damping < 1 && c1 > 0) {
		return nil, errors.New("periods must yield resolvable stable filter coefficients")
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
	indicator := &EvenBetterSinewave{pole: pole, highPassGain: highPassGain, c1: c1, c2: c2, c3: c3}
	indicator.LineIndicator = core.NewLineIndicator(
		mnemonic, "Even Better Sinewave (EBS) "+mnemonic, barFunc, quoteFunc, tradeFunc, indicator.Update,
	)
	return indicator, nil
}

// Reset clears the streaming history and priming state.
func (s *EvenBetterSinewave) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()

	s.previousSample = 0
	s.previousHighPass = 0
	s.previousFiltered = 0
	s.olderFiltered = 0
	s.normalized = 0
	s.sampleCount = 0
}

// IsPrimed reports whether five observations have been accepted.
func (s *EvenBetterSinewave) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.sampleCount == primingCount
}

// Value returns the last accepted public output, or NaN during warm-up.
func (s *EvenBetterSinewave) Value() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.value()
}

func (s *EvenBetterSinewave) value() float64 {
	if s.sampleCount < primingCount {
		return math.NaN()
	}
	return s.normalized
}

// Metadata describes the scalar output of the Even Better Sinewave.
func (s *EvenBetterSinewave) Metadata() core.Metadata {
	return core.BuildMetadata(core.EvenBetterSinewave, s.Mnemonic, s.Description,
		[]core.OutputText{{Mnemonic: s.Mnemonic, Description: s.Description}})
}

// TryUpdate consumes a finite observation or returns NaN for a missing sample.
// Invalid samples and arithmetic overflow return an error without advancing the stream.
func (s *EvenBetterSinewave) TryUpdate(sample float64) (float64, error) {
	s.mu.Lock()
	defer s.mu.Unlock()

	nan := math.NaN()
	if math.IsNaN(sample) {
		return nan, nil
	}
	if math.IsInf(sample, 0) {
		return nan, errInvalidSample
	}

	// Round products before adding to preserve the reference's binary64 arithmetic.
	highPass := float64(s.highPassGain*(sample-s.previousSample)) + float64(s.pole*s.previousHighPass)
	previousFiltered, olderFiltered := s.previousFiltered, s.olderFiltered
	filtered := float64(s.c1*(highPass+s.previousHighPass))/2.0 +
		float64(s.c2*previousFiltered) + float64(s.c3*olderFiltered)
	meanWave := (filtered + previousFiltered + olderFiltered) / 3.0
	meanPower := (float64(filtered*filtered) + float64(previousFiltered*previousFiltered) +
		float64(olderFiltered*olderFiltered)) / 3.0
	normalized := s.normalized
	if meanPower != 0 {
		normalized = meanWave / math.Sqrt(meanPower)
	}
	if !isFinite(highPass) || !isFinite(filtered) || !isFinite(meanWave) || !isFinite(meanPower) || !isFinite(normalized) {
		return nan, errOverflow
	}

	s.previousSample = sample
	s.previousHighPass = highPass
	s.olderFiltered = previousFiltered
	s.previousFiltered = filtered
	s.normalized = normalized
	// The oldest filtered term first has its full feedforward history on sample five.
	if s.sampleCount < primingCount {
		s.sampleCount++
	}
	return s.value(), nil
}

// Update consumes the next sample, panicking on an invalid sample or arithmetic overflow.
func (s *EvenBetterSinewave) Update(sample float64) float64 {
	value, err := s.TryUpdate(sample)
	if err != nil {
		panic(err)
	}
	return value
}
