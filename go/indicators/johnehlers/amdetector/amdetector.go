// Package amdetector implements John F. Ehlers' AM Detector (AMD), TASC May 2021.
package amdetector

import (
	"errors"
	"math"
	"sync"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
)

// AmDetector rectifies Close-Open, takes a complete-window sliding maximum,
// then averages complete envelopes newest to oldest with binary64 addition.
// Work and storage are O(EnvelopeLength + AverageLength). There are no partial
// windows, invented history, or rolling sums. The article defaults are 4 and 8.
type AmDetector struct {
	mu               sync.RWMutex
	params           Params
	mnemonic         string
	description      string
	bars             int
	previousClose    float64
	hasPreviousClose bool
	rectified        []float64
	envelopes        []float64
	currentValue     float64
}

var _ core.Indicator = (*AmDetector)(nil)

// NewAmDetector creates AMD from supplied parameters; nil uses article defaults.
func NewAmDetector(params *Params) (*AmDetector, error) {
	source := params
	if source == nil {
		source = DefaultParams()
	}
	if source.EnvelopeLength < 1 || source.AverageLength < 1 {
		return nil, errors.New("AMD window lengths must be positive integers")
	}
	if source.InputMode != "close_open" && source.InputMode != "close_difference" {
		return nil, errors.New("inputMode must be close_open or close_difference")
	}
	extra := 0
	if source.InputMode == "close_difference" {
		extra = 1
	}
	maxInt := int(^uint(0) >> 1)
	if source.EnvelopeLength-1 > maxInt-(source.AverageLength-1)-extra {
		return nil, errors.New("AMD warmup exceeds the integer range")
	}
	mnemonic := source.Mnemonic()
	return &AmDetector{params: *source, mnemonic: mnemonic,
		description: "AM Detector (AMD) " + mnemonic, currentValue: math.NaN()}, nil
}

// Reset clears observations while retaining configuration.
func (s *AmDetector) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()
	s.bars = 0
	s.previousClose = 0
	s.hasPreviousClose = false
	s.rectified = nil
	s.envelopes = nil
	s.currentValue = math.NaN()
}

// EnvelopeLength returns the configured maximum-window length.
func (s *AmDetector) EnvelopeLength() int {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.params.EnvelopeLength
}

// AverageLength returns the configured averaging-window length.
func (s *AmDetector) AverageLength() int {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.params.AverageLength
}

// InputMode returns the fixed input contract.
func (s *AmDetector) InputMode() string {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.params.InputMode
}

func (s *AmDetector) warmupBars() int {
	warmup := (s.params.EnvelopeLength - 1) + (s.params.AverageLength - 1)
	if s.params.InputMode == "close_difference" {
		warmup++
	}
	return warmup
}

// WarmupBars returns the NaN prefix length and zero-based first numeric index.
func (s *AmDetector) WarmupBars() int {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.warmupBars()
}

// SamplesSeen returns the accepted observation count.
func (s *AmDetector) SamplesSeen() int {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.bars
}

// Value returns the current output, or NaN before priming.
func (s *AmDetector) Value() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.currentValue
}

// IsPrimed reports availability of a complete output, including zero.
func (s *AmDetector) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.bars > s.warmupBars()
}

// Metadata describes AMD's single scalar volatility output.
func (s *AmDetector) Metadata() core.Metadata {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return core.BuildMetadata(core.AmDetector, s.mnemonic, s.description,
		[]core.OutputText{{Mnemonic: s.mnemonic, Description: s.description}})
}

func isFinite(value float64) bool { return !math.IsNaN(value) && !math.IsInf(value, 0) }

// TryUpdate accepts close/open, or one close in close_difference mode.
// Invalid inputs and overflow leave every committed field unchanged.
func (s *AmDetector) TryUpdate(close float64, openValues ...float64) (float64, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	return s.update(close, openValues)
}

// Update accepts close/open, or one close in close_difference mode, panicking on error.
func (s *AmDetector) Update(close float64, openValues ...float64) float64 {
	s.mu.Lock()
	defer s.mu.Unlock()
	result, err := s.update(close, openValues)
	if err != nil {
		panic(err)
	}
	return result
}

func (s *AmDetector) update(close float64, openValues []float64) (float64, error) {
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
			s.previousClose = close
			s.hasPreviousClose = true
			s.bars++
			s.currentValue = math.NaN()
			return s.currentValue, nil
		}
	}
	derivative := close - reference
	if !isFinite(derivative) {
		return math.NaN(), errors.New("bar difference overflowed")
	}
	retained := min(len(s.rectified), s.params.EnvelopeLength-1)
	rectified := make([]float64, 1, retained+1)
	rectified[0] = math.Abs(derivative)
	rectified = append(rectified, s.rectified[:retained]...)
	envelopes := s.envelopes
	result := math.NaN()
	if len(rectified) == s.params.EnvelopeLength {
		envelope := rectified[0]
		for _, value := range rectified[1:] {
			if value > envelope {
				envelope = value
			}
		}
		retained = min(len(s.envelopes), s.params.AverageLength-1)
		envelopes = make([]float64, 1, retained+1)
		envelopes[0] = envelope
		envelopes = append(envelopes, s.envelopes[:retained]...)
		if len(envelopes) == s.params.AverageLength {
			sum := 0.0
			for _, value := range envelopes {
				sum = sum + value
				if !isFinite(sum) {
					return math.NaN(), errors.New("envelope sum overflowed")
				}
			}
			result = sum / float64(s.params.AverageLength)
		}
	}
	s.rectified = rectified
	s.envelopes = envelopes
	s.previousClose = close
	s.hasPreviousClose = true
	s.bars++
	s.currentValue = result
	return result, nil
}

func (s *AmDetector) updateEntity(time time.Time, close, open float64) core.Output {
	result := math.NaN()
	if s.params.InputMode == "close_open" {
		result = s.Update(close, open)
	} else {
		result = s.Update(close)
	}
	return core.Output{entities.Scalar{Time: time, Value: result}}
}

// UpdateBar uses the bar's close and open, or successive closes.
func (s *AmDetector) UpdateBar(sample *entities.Bar) core.Output {
	return s.updateEntity(sample.Time, sample.Close, sample.Open)
}

// UpdateQuote uses ask/bid, or successive mid-prices.
func (s *AmDetector) UpdateQuote(sample *entities.Quote) core.Output {
	close := sample.Ask
	if s.params.InputMode == "close_difference" {
		close = sample.Mid()
	}
	return s.updateEntity(sample.Time, close, sample.Bid)
}

// UpdateScalar uses zero candle movement, or successive scalar values.
func (s *AmDetector) UpdateScalar(sample *entities.Scalar) core.Output {
	return s.updateEntity(sample.Time, sample.Value, sample.Value)
}

// UpdateTrade uses zero candle movement, or successive trade prices.
func (s *AmDetector) UpdateTrade(sample *entities.Trade) core.Output {
	return s.updateEntity(sample.Time, sample.Price, sample.Price)
}
