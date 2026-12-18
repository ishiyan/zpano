// Package hilberttransformerindicator implements John Ehlers' Hilbert Transformer
// Indicator (Cycle Analytics for Traders, Chapter 14).
package hilberttransformerindicator

import (
	"errors"
	"math"
	"sync"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
)

const (
	peakDecay     = 0.991
	indicatorName = "Hilbert Transformer Indicator (HTI)"
)

var (
	errInvalidSample = errors.New("sample must be finite or NaN")
	errOverflow      = errors.New("Hilbert Transformer Indicator arithmetic overflowed")
	errCoefficients  = errors.New("periods must yield resolvable stable filter coefficients")
)

// HilbertTransformerIndicatorResult holds the Real and Imaginary outputs of one observation.
type HilbertTransformerIndicatorResult struct {
	Real      float64
	Imaginary float64
}

// HilbertTransformerIndicatorState is a snapshot of committed filter and normalization state.
type HilbertTransformerIndicatorState struct {
	HighPass             float64
	Filtered             float64
	InPhasePeak          float64
	Real                 float64
	RawDifference        float64
	QuadraturePeak       float64
	NormalizedQuadrature float64
	Imaginary            float64
}

type coefficients struct {
	c1, c2, c3 float64
}

func smootherCoefficients(period float64) (coefficients, error) {
	angle := math.Sqrt(2.0) * math.Pi / period
	damping := math.Exp(-angle)
	c2 := float64(2.0 * damping * math.Cos(angle))
	c3 := float64(-damping * damping)
	c1 := 1.0 - c2 - c3
	if !(0 < damping && damping < 1 && c1 > 0) {
		return coefficients{}, errCoefficients
	}
	return coefficients{c1, c2, c3}, nil
}

// apply evaluates the recurrence using the previous input and two previous outputs.
func (c coefficients) apply(input, previousInput, previousOutput, olderOutput float64) float64 {
	return float64(c.c1*(input+previousInput))/2.0 +
		float64(c.c2*previousOutput) + float64(c.c3*olderOutput)
}

// HilbertTransformerIndicator streams the in-phase and quadrature series from Listing 14-2 or 14-3.
type HilbertTransformerIndicator struct {
	mu sync.RWMutex

	params     Params
	mnemonic   string
	warmupBars int
	barFunc    entities.BarFunc
	quoteFunc  entities.QuoteFunc
	tradeFunc  entities.TradeFunc

	highPass0, highPass1, highPass2 float64
	roofCoefficients                coefficients
	quadratureCoefficients          coefficients

	samplesSeen    int
	previousSample float64
	olderSample    float64
	olderHighPass  float64
	olderFiltered  float64
	olderImaginary float64
	state          HilbertTransformerIndicatorState
}

var _ core.Indicator = (*HilbertTransformerIndicator)(nil)

func isFinite(value float64) bool {
	return !math.IsNaN(value) && !math.IsInf(value, 0)
}

func unavailableOutput() HilbertTransformerIndicatorResult {
	nan := math.NaN()
	return HilbertTransformerIndicatorResult{Real: nan, Imaginary: nan}
}

// NewHilbertTransformerIndicator constructs an HTI. A nil parameter bundle uses defaults.
func NewHilbertTransformerIndicator(params *Params) (*HilbertTransformerIndicator, error) {
	if params == nil {
		params = DefaultParams()
	}
	highpassPeriod, smoothingPeriod, quadraturePeriod := params.HighpassPeriod, params.SmoothingPeriod, params.QuadraturePeriod
	if !isFinite(highpassPeriod) || highpassPeriod < 5 {
		return nil, errors.New("highpassPeriod must be finite and at least 5")
	}
	if !isFinite(smoothingPeriod) || smoothingPeriod < 2 {
		return nil, errors.New("smoothingPeriod must be finite and at least 2")
	}
	if !isFinite(quadraturePeriod) || quadraturePeriod < 2 {
		return nil, errors.New("quadraturePeriod must be finite and at least 2")
	}

	angle := (2.0 * math.Pi) / (math.Sqrt(2.0) * highpassPeriod)
	cosine := math.Cos(angle)
	alpha := (cosine + math.Sin(angle) - 1.0) / cosine
	pole := 1.0 - alpha
	if !(0 < pole && pole < 1) {
		return nil, errCoefficients
	}
	gain := 1.0 - alpha/2.0
	roofCoefficients, err := smootherCoefficients(smoothingPeriod)
	if err != nil {
		return nil, err
	}
	quadratureCoefficients, err := smootherCoefficients(quadraturePeriod)
	if err != nil {
		return nil, err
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
	warmupBars := 3
	if resolved.SmoothImaginary {
		warmupBars = 4
	}
	return &HilbertTransformerIndicator{
		params: resolved, mnemonic: resolved.Mnemonic(), warmupBars: warmupBars,
		barFunc: barFunc, quoteFunc: quoteFunc, tradeFunc: tradeFunc,
		highPass0: gain * gain, highPass1: 2.0 * pole, highPass2: pole * pole,
		roofCoefficients: roofCoefficients, quadratureCoefficients: quadratureCoefficients,
	}, nil
}

// Parameters returns a copy of the resolved initialization parameters.
func (s *HilbertTransformerIndicator) Parameters() Params {
	return s.params
}

// WarmupBars returns the number of accepted observations with unavailable public outputs.
func (s *HilbertTransformerIndicator) WarmupBars() int {
	return s.warmupBars
}

// SamplesSeen returns the number of accepted observations since initialization or reset.
func (s *HilbertTransformerIndicator) SamplesSeen() int {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.samplesSeen
}

// IsPrimed reports whether both public outputs are available.
func (s *HilbertTransformerIndicator) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.samplesSeen > s.warmupBars
}

// State returns a snapshot of the committed filter and normalization state.
func (s *HilbertTransformerIndicator) State() HilbertTransformerIndicatorState {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.state
}

// Output returns the last accepted public output.
func (s *HilbertTransformerIndicator) Output() HilbertTransformerIndicatorResult {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.output()
}

// Real returns the last accepted public Real value.
func (s *HilbertTransformerIndicator) Real() float64 {
	return s.Output().Real
}

// Imaginary returns the last accepted public Imaginary value.
func (s *HilbertTransformerIndicator) Imaginary() float64 {
	return s.Output().Imaginary
}

func (s *HilbertTransformerIndicator) output() HilbertTransformerIndicatorResult {
	if s.samplesSeen <= s.warmupBars {
		return unavailableOutput()
	}
	return HilbertTransformerIndicatorResult{Real: s.state.Real, Imaginary: s.state.Imaginary}
}

// Reset clears the histories and restarts the warm-up.
func (s *HilbertTransformerIndicator) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()
	s.samplesSeen = 0
	s.previousSample, s.olderSample = 0, 0
	s.olderHighPass, s.olderFiltered, s.olderImaginary = 0, 0, 0
	s.state = HilbertTransformerIndicatorState{}
}

// Metadata describes the indicator and its two scalar outputs.
func (s *HilbertTransformerIndicator) Metadata() core.Metadata {
	arguments := s.mnemonic[len("hti"):]
	return core.BuildMetadata(core.HilbertTransformerIndicator, s.mnemonic, indicatorName+" "+s.mnemonic,
		[]core.OutputText{
			{Mnemonic: "hti-real" + arguments, Description: indicatorName + " Real"},
			{Mnemonic: "hti-imaginary" + arguments, Description: indicatorName + " Imaginary"},
		})
}

// TryUpdate advances one observation, or returns two NaNs for a missing observation.
// An invalid sample or arithmetic overflow returns an error without modifying the stream.
func (s *HilbertTransformerIndicator) TryUpdate(sample float64) (HilbertTransformerIndicatorResult, error) {
	s.mu.Lock()
	defer s.mu.Unlock()

	if math.IsNaN(sample) {
		return unavailableOutput(), nil
	}
	if math.IsInf(sample, 0) {
		return unavailableOutput(), errInvalidSample
	}

	previous := s.state
	// Round products before adding so the recurrence matches the reference's binary64 operation order.
	highPass := float64(s.highPass0*(sample-float64(2.0*s.previousSample)+s.olderSample)) +
		float64(s.highPass1*previous.HighPass) - float64(s.highPass2*s.olderHighPass)
	filtered := s.roofCoefficients.apply(highPass, previous.HighPass, previous.Filtered, s.olderFiltered)
	if !isFinite(highPass) || !isFinite(filtered) {
		return unavailableOutput(), errOverflow
	}

	inPhasePeak := math.Max(peakDecay*previous.InPhasePeak, math.Abs(filtered))
	real := previous.Real
	if inPhasePeak != 0 {
		real = filtered / inPhasePeak
	}
	rawDifference := real - previous.Real
	quadraturePeak := math.Max(peakDecay*previous.QuadraturePeak, math.Abs(rawDifference))
	normalizedQuadrature := previous.NormalizedQuadrature
	if quadraturePeak != 0 {
		normalizedQuadrature = rawDifference / quadraturePeak
	}
	imaginary := normalizedQuadrature
	if s.params.SmoothImaginary {
		imaginary = s.quadratureCoefficients.apply(
			normalizedQuadrature, previous.NormalizedQuadrature, previous.Imaginary, s.olderImaginary,
		)
	}
	if !isFinite(inPhasePeak) || !isFinite(real) || !isFinite(rawDifference) ||
		!isFinite(quadraturePeak) || !isFinite(normalizedQuadrature) || !isFinite(imaginary) {
		return unavailableOutput(), errOverflow
	}

	s.olderSample, s.previousSample = s.previousSample, sample
	s.olderHighPass = previous.HighPass
	s.olderFiltered = previous.Filtered
	s.olderImaginary = previous.Imaginary
	s.state = HilbertTransformerIndicatorState{
		HighPass: highPass, Filtered: filtered, InPhasePeak: inPhasePeak, Real: real,
		RawDifference: rawDifference, QuadraturePeak: quadraturePeak,
		NormalizedQuadrature: normalizedQuadrature, Imaginary: imaginary,
	}
	s.samplesSeen++
	return s.output(), nil
}

// Update advances one observation and panics on an invalid sample or arithmetic overflow.
func (s *HilbertTransformerIndicator) Update(sample float64) HilbertTransformerIndicatorResult {
	result, err := s.TryUpdate(sample)
	if err != nil {
		panic(err)
	}
	return result
}

// UpdateScalar advances the stream with a scalar.
func (s *HilbertTransformerIndicator) UpdateScalar(sample *entities.Scalar) core.Output {
	return s.updateEntity(sample.Time, sample.Value)
}

// UpdateBar advances the stream with the configured bar component.
func (s *HilbertTransformerIndicator) UpdateBar(sample *entities.Bar) core.Output {
	return s.updateEntity(sample.Time, s.barFunc(sample))
}

// UpdateQuote advances the stream with the configured quote component.
func (s *HilbertTransformerIndicator) UpdateQuote(sample *entities.Quote) core.Output {
	return s.updateEntity(sample.Time, s.quoteFunc(sample))
}

// UpdateTrade advances the stream with the configured trade component.
func (s *HilbertTransformerIndicator) UpdateTrade(sample *entities.Trade) core.Output {
	return s.updateEntity(sample.Time, s.tradeFunc(sample))
}

func (s *HilbertTransformerIndicator) updateEntity(time time.Time, sample float64) core.Output {
	result := s.Update(sample)
	return core.Output{
		entities.Scalar{Time: time, Value: result.Real},
		entities.Scalar{Time: time, Value: result.Imaginary},
	}
}
