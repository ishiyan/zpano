// Package directionalmovementhann implements John Ehlers' Directional Movement using Hann Windowing
// (Technical Analysis of Stocks & Commodities, December 2021).
package directionalmovementhann

import (
	"errors"
	"math"
	"sync"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
)

var _ core.Indicator = (*DirectionalMovementHann)(nil)

// DirectionalMovementHannState is a snapshot of the last accepted movements, EMA, and DMH.
type DirectionalMovementHannState struct {
	UpperMove float64
	LowerMove float64
	PlusDM    float64
	MinusDM   float64
	EMA       float64
	DMH       float64
}

func initialState() DirectionalMovementHannState {
	nan := math.NaN()
	return DirectionalMovementHannState{UpperMove: nan, LowerMove: nan, PlusDM: nan, MinusDM: nan, DMH: nan}
}

// DirectionalMovementHann smooths signed high/low extensions with an EMA and an interior Hann window.
type DirectionalMovementHann struct {
	mu              sync.RWMutex
	mnemonic        string
	description     string
	length          int
	smoothingFactor float64
	retention       float64
	weights         []float64
	coefficient     float64
	emaHistory      []float64
	hasPrevious     bool
	previousHigh    float64
	previousLow     float64
	historyCount    int
	nextIndex       int
	state           DirectionalMovementHannState
}

// NewDirectionalMovementHann constructs a DMH indicator. Nil params use Ehlers' defaults.
func NewDirectionalMovementHann(params *Params) (*DirectionalMovementHann, error) {
	if params == nil {
		params = DefaultParams()
	}
	length := params.Length
	if length < 1 {
		return nil, errors.New("length must be a positive integer")
	}

	weights := make([]float64, length)
	var coefficient float64
	for i := range weights {
		angleRadians := (360.0 * float64(i+1) / (float64(length) + 1.0)) * (math.Pi / 180.0)
		weight := 1.0 - math.Cos(angleRadians)
		weights[i] = weight
		coefficient += weight
	}

	mnemonic := params.Mnemonic()
	smoothingFactor := 1.0 / float64(length)
	return &DirectionalMovementHann{
		mnemonic: mnemonic, description: "Directional Movement using Hann Windowing (DMH) " + mnemonic,
		length: length, smoothingFactor: smoothingFactor, retention: 1.0 - smoothingFactor,
		weights: weights, coefficient: coefficient, emaHistory: make([]float64, length), state: initialState(),
	}, nil
}

// Length returns the configured Hann window length.
func (s *DirectionalMovementHann) Length() int { return s.length }

// WarmupBars returns the number of leading unavailable outputs on accepted bars.
func (s *DirectionalMovementHann) WarmupBars() int { return s.length }

// IsPrimed reports whether a full window of EMA observations exists.
func (s *DirectionalMovementHann) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.historyCount == s.length
}

// Value returns the latest accepted DMH value, or NaN during warmup.
func (s *DirectionalMovementHann) Value() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.state.DMH
}

// State returns the most recent accepted diagnostic snapshot.
func (s *DirectionalMovementHann) State() DirectionalMovementHannState {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.state
}

// Reset restores the zero EMA seed and discards accepted history.
func (s *DirectionalMovementHann) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()
	s.hasPrevious = false
	s.previousHigh, s.previousLow = 0, 0
	s.historyCount, s.nextIndex = 0, 0
	s.state = initialState()
}

// Metadata describes the single scalar DMH output.
func (s *DirectionalMovementHann) Metadata() core.Metadata {
	return core.BuildMetadata(core.DirectionalMovementHann, s.mnemonic, s.description,
		[]core.OutputText{{Mnemonic: s.mnemonic, Description: s.description}})
}

func isFinite(number float64) bool { return !math.IsNaN(number) && !math.IsInf(number, 0) }

// TryUpdate consumes a high/low pair, skipping NaN and rejecting invalid arithmetic.
func (s *DirectionalMovementHann) TryUpdate(high, low float64) (float64, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	nan := math.NaN()
	if math.IsNaN(high) || math.IsNaN(low) {
		return nan, nil
	}
	if !isFinite(high) || !isFinite(low) || high < low {
		return nan, errors.New("high and low must be finite with high >= low")
	}
	if !s.hasPrevious {
		s.previousHigh, s.previousLow = high, low
		s.hasPrevious = true
		return nan, nil
	}

	upperMove := high - s.previousHigh
	lowerMove := s.previousLow - low
	if !isFinite(upperMove) || !isFinite(lowerMove) {
		return nan, errors.New("directional price differences overflowed")
	}
	var plusDM, minusDM float64
	switch {
	case upperMove > lowerMove && upperMove > 0:
		plusDM = upperMove
	case lowerMove > upperMove && lowerMove > 0:
		minusDM = lowerMove
	}
	// Round the products separately on targets with fused multiply-add.
	ema := float64(s.smoothingFactor*(plusDM-minusDM)) + float64(s.retention*s.state.EMA)
	if !isFinite(ema) {
		return nan, errors.New("DMH EMA overflowed")
	}

	dmh := nan
	if s.historyCount >= s.length-1 {
		// Evaluate the prospective window before replacing its oldest observation.
		var sum float64
		sum += float64(s.weights[0] * ema)
		index := s.nextIndex
		for i := 1; i < s.length; i++ {
			if index == 0 {
				index = s.length
			}
			index--
			sum += float64(s.weights[i] * s.emaHistory[index])
		}
		if !isFinite(sum) {
			return nan, errors.New("DMH Hann weighted sum overflowed")
		}
		dmh = 0
		if s.coefficient != 0 {
			dmh = sum / s.coefficient
		}
		if !isFinite(dmh) {
			return nan, errors.New("DMH output overflowed")
		}
	}

	s.emaHistory[s.nextIndex] = ema
	s.nextIndex = (s.nextIndex + 1) % s.length
	s.historyCount = min(s.historyCount+1, s.length)
	s.previousHigh, s.previousLow = high, low
	s.state = DirectionalMovementHannState{UpperMove: upperMove, LowerMove: lowerMove, PlusDM: plusDM, MinusDM: minusDM, EMA: ema, DMH: dmh}
	return dmh, nil
}

// Update consumes a high/low pair and panics on invalid input or arithmetic.
func (s *DirectionalMovementHann) Update(high, low float64) float64 {
	value, err := s.TryUpdate(high, low)
	if err != nil {
		panic(err)
	}
	return value
}

func (s *DirectionalMovementHann) updateEntity(timestamp time.Time, high, low float64) core.Output {
	return core.Output{entities.Scalar{Time: timestamp, Value: s.Update(high, low)}}
}

// UpdateBar consumes the bar's high and low prices.
func (s *DirectionalMovementHann) UpdateBar(sample *entities.Bar) core.Output {
	return s.updateEntity(sample.Time, sample.High, sample.Low)
}

// UpdateQuote consumes the quote's ask as high and bid as low.
func (s *DirectionalMovementHann) UpdateQuote(sample *entities.Quote) core.Output {
	return s.updateEntity(sample.Time, sample.Ask, sample.Bid)
}

// UpdateScalar uses the scalar's value for both high and low.
func (s *DirectionalMovementHann) UpdateScalar(sample *entities.Scalar) core.Output {
	return s.updateEntity(sample.Time, sample.Value, sample.Value)
}

// UpdateTrade uses the trade price for both high and low.
func (s *DirectionalMovementHann) UpdateTrade(sample *entities.Trade) core.Output {
	return s.updateEntity(sample.Time, sample.Price, sample.Price)
}
