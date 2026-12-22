// Package adaptivesupersmoother implements Ehlers' Adaptive SuperSmoother (ADASUS).
package adaptivesupersmoother

import (
	"errors"
	"math"
	"sync"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
)

type coefficients struct {
	a0 float64
	c1 float64
	c2 float64
}

func computeCoefficients(period float64) coefficients {
	// These products are rounded to binary64 as in the EasyLanguage reference port.
	const exponentNumerator = -0x1.1c4d23dfae25ep+2 // -1.414 * 3.14159
	const angleNumerator = 0x1.fd0a3d70a3d70p+7     // 1.414 * 180.0
	const degreesToRadians = 0x1.1df46a2529d39p-6   // pi / 180.0

	radius := math.Exp(exponentNumerator / period)
	c1 := 0.0
	if radius != 0.0 {
		angle := float64(angleNumerator/period) * degreesToRadians
		c1 = float64(2.0*radius) * math.Cos(angle)
	}
	c2 := float64(radius * radius)

	return coefficients{a0: (float64(1.0-c1) + c2) / 2.0, c1: c1, c2: c2}
}

type superSmoother struct {
	period         float64
	coefficients   coefficients
	startupCount   int
	previousInput  float64
	previousOutput float64
	olderOutput    float64
}

// advance returns the candidate state by value so rejected samples leave the history intact.
func (s superSmoother) advance(sample, period float64) superSmoother {
	output := sample
	if s.startupCount < 3 {
		s.startupCount++
	} else {
		if period != s.period {
			s.period = period
			s.coefficients = computeCoefficients(period)
		}
		coefficients := s.coefficients
		inputTerm := float64(coefficients.a0 * float64(sample+s.previousInput))
		firstTerm := float64(coefficients.c1 * s.previousOutput)
		secondTerm := float64(coefficients.c2 * s.olderOutput)
		output = float64(inputTerm+firstTerm) - secondTerm
	}
	s.previousInput = sample
	s.olderOutput = s.previousOutput
	s.previousOutput = output

	return s
}

// AdaptiveSuperSmootherResult holds the four scalars computed for one sample.
type AdaptiveSuperSmootherResult struct {
	SS      float64
	FixedSS float64
	Osc     float64
	Period  float64
}

func unavailableOutput() AdaptiveSuperSmootherResult {
	nan := math.NaN()

	return AdaptiveSuperSmootherResult{SS: nan, FixedSS: nan, Osc: nan, Period: nan}
}

func isFinite(value float64) bool {
	return !math.IsNaN(value) && !math.IsInf(value, 0)
}

// AdaptiveSuperSmoother streams Ehlers' September 2026 ADASUS indicator.
type AdaptiveSuperSmoother struct {
	mu sync.RWMutex

	params     Params
	mnemonic   string
	barFunc    entities.BarFunc
	quoteFunc  entities.QuoteFunc
	tradeFunc  entities.TradeFunc
	adaptive   superSmoother
	fixed      superSmoother
	nextPeriod float64

	normalizedRoc   float64
	differences     []float64
	nextSlot        int
	differenceCount int
	lastOutput      AdaptiveSuperSmootherResult
}

// NewAdaptiveSuperSmootherDefault constructs an indicator with the article defaults.
func NewAdaptiveSuperSmootherDefault() (*AdaptiveSuperSmoother, error) {
	return NewAdaptiveSuperSmoother(DefaultParams())
}

// NewAdaptiveSuperSmoother constructs an indicator from validated parameters.
func NewAdaptiveSuperSmoother(params *Params) (*AdaptiveSuperSmoother, error) {
	if params == nil {
		return nil, errors.New("adaptive super smoother parameters are required")
	}
	if !isFinite(params.Period0) || params.Period0 <= 0.0 {
		return nil, errors.New("period0 must be finite and > 0")
	}
	if params.RmsLength < 1 {
		return nil, errors.New("rmsLength must be an integer >= 1")
	}
	if params.RmsLength > math.MaxInt/8 {
		return nil, errors.New("rmsLength exceeds the addressable window size")
	}

	barComponent, quoteComponent, tradeComponent := params.components()
	barFunc, err := entities.BarComponentFunc(barComponent)
	if err != nil {
		return nil, err
	}
	quoteFunc, err := entities.QuoteComponentFunc(quoteComponent)
	if err != nil {
		return nil, err
	}
	tradeFunc, err := entities.TradeComponentFunc(tradeComponent)
	if err != nil {
		return nil, err
	}

	s := &AdaptiveSuperSmoother{
		params:      *params,
		mnemonic:    params.Mnemonic(),
		barFunc:     barFunc,
		quoteFunc:   quoteFunc,
		tradeFunc:   tradeFunc,
		differences: make([]float64, params.RmsLength),
	}
	s.Reset()

	return s, nil
}

// Reset restarts the filters and RMS warmup.
func (s *AdaptiveSuperSmoother) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()

	smoother := superSmoother{period: s.params.Period0, coefficients: computeCoefficients(s.params.Period0)}
	s.adaptive, s.fixed = smoother, smoother
	s.nextPeriod = s.params.Period0
	s.normalizedRoc = 0.0
	s.nextSlot = 0
	s.differenceCount = 0
	s.lastOutput = unavailableOutput()
}

// Period0 returns the configured base critical period.
func (s *AdaptiveSuperSmoother) Period0() float64 { return s.params.Period0 }

// RmsLength returns the RMS window length.
func (s *AdaptiveSuperSmoother) RmsLength() int { return s.params.RmsLength }

// WarmupBars returns the number of leading accepted samples with unavailable outputs.
func (s *AdaptiveSuperSmoother) WarmupBars() int { return s.params.RmsLength }

// LastOutput returns the latest output from an accepted sample.
func (s *AdaptiveSuperSmoother) LastOutput() AdaptiveSuperSmootherResult {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.lastOutput
}

// SSValue returns the latest published adaptive line.
func (s *AdaptiveSuperSmoother) SSValue() float64 { return s.LastOutput().SS }

// FixedSSValue returns the latest published fixed-period line.
func (s *AdaptiveSuperSmoother) FixedSSValue() float64 { return s.LastOutput().FixedSS }

// OscValue returns the latest published oscillator.
func (s *AdaptiveSuperSmoother) OscValue() float64 { return s.LastOutput().Osc }

// PeriodValue returns the latest published tuned period.
func (s *AdaptiveSuperSmoother) PeriodValue() float64 { return s.LastOutput().Period }

// IsPrimed reports whether the RMS window contains a full set of differences.
func (s *AdaptiveSuperSmoother) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.differenceCount == s.params.RmsLength
}

// Metadata describes the indicator and its four outputs.
func (s *AdaptiveSuperSmoother) Metadata() core.Metadata {
	description := "Adaptive SuperSmoother (ADASUS) " + s.mnemonic
	suffix := s.mnemonic[len("adasus"):]
	fixedMnemonic := "adasus-fixed" + suffix
	oscMnemonic := "adasus-osc" + suffix
	periodMnemonic := "adasus-period" + suffix

	return core.BuildMetadata(core.AdaptiveSuperSmoother, s.mnemonic, description, []core.OutputText{
		{Mnemonic: s.mnemonic, Description: description},
		{Mnemonic: fixedMnemonic, Description: "Fixed SuperSmoother " + fixedMnemonic},
		{Mnemonic: oscMnemonic, Description: "Adaptive SuperSmoother oscillator " + oscMnemonic},
		{Mnemonic: periodMnemonic, Description: "Tuned critical period " + periodMnemonic},
	})
}

// TryUpdate advances by one sample. NaN skips the sample and returns four NaNs.
func (s *AdaptiveSuperSmoother) TryUpdate(sample float64) (AdaptiveSuperSmootherResult, error) {
	s.mu.Lock()
	defer s.mu.Unlock()

	output := unavailableOutput()
	if math.IsNaN(sample) {
		return output, nil
	}
	if math.IsInf(sample, 0) {
		return output, errors.New("sample must be finite or NaN")
	}

	adaptive := s.adaptive.advance(sample, s.nextPeriod)
	fixed := s.fixed.advance(sample, s.params.Period0)
	ss, fixedSS := adaptive.previousOutput, fixed.previousOutput
	if !isFinite(ss) || !isFinite(fixedSS) {
		return output, errors.New("smoother arithmetic overflowed")
	}
	if s.adaptive.startupCount == 0 {
		s.adaptive, s.fixed = adaptive, fixed

		return output, nil
	}

	difference := float64(ss - s.adaptive.previousOutput)
	if !isFinite(difference) {
		return output, errors.New("difference arithmetic overflowed")
	}
	length := s.params.RmsLength
	differenceCount := min(s.differenceCount+1, length)
	// Visit the candidate first and check the sum even during warmup so a
	// rejected sample cannot leave an overflowing difference in the ring.
	sumSquared := 0.0 + float64(difference*difference)
	index := s.nextSlot
	for i := 1; i < differenceCount; i++ {
		if index == 0 {
			index = length
		}
		index--
		value := s.differences[index]
		sumSquared += float64(value * value)
	}
	if !isFinite(sumSquared) {
		return output, errors.New("RMS arithmetic overflowed")
	}
	if differenceCount == length {
		rms := math.Sqrt(sumSquared / float64(length))
		normalizedRoc := s.normalizedRoc
		if rms != 0.0 {
			normalizedRoc = min(math.Abs(difference/rms), 2.0)
		}
		factor := 1.0 - float64(0.5*normalizedRoc)
		period := max(float64(s.params.Period0*factor)*factor, 2.0)
		osc := ss - fixedSS
		if !isFinite(osc) {
			return output, errors.New("oscillator arithmetic overflowed")
		}

		output = AdaptiveSuperSmootherResult{SS: ss, FixedSS: fixedSS, Osc: osc, Period: period}
		s.nextPeriod = period
		s.normalizedRoc = normalizedRoc
	}

	s.adaptive, s.fixed = adaptive, fixed
	s.differences[s.nextSlot] = difference
	s.nextSlot = (s.nextSlot + 1) % length
	s.differenceCount = differenceCount
	s.lastOutput = output

	return output, nil
}

// Update advances by one sample and panics on an error from TryUpdate.
func (s *AdaptiveSuperSmoother) Update(sample float64) AdaptiveSuperSmootherResult {
	output, err := s.TryUpdate(sample)
	if err != nil {
		panic(err)
	}

	return output
}

func (s *AdaptiveSuperSmoother) updateEntity(timestamp time.Time, sample float64) core.Output {
	output := s.Update(sample)

	return core.Output{
		entities.Scalar{Time: timestamp, Value: output.SS},
		entities.Scalar{Time: timestamp, Value: output.FixedSS},
		entities.Scalar{Time: timestamp, Value: output.Osc},
		entities.Scalar{Time: timestamp, Value: output.Period},
	}
}

// UpdateScalar advances the indicator with a timestamped scalar.
func (s *AdaptiveSuperSmoother) UpdateScalar(sample *entities.Scalar) core.Output {
	return s.updateEntity(sample.Time, sample.Value)
}

// UpdateBar advances the indicator with the configured bar component.
func (s *AdaptiveSuperSmoother) UpdateBar(sample *entities.Bar) core.Output {
	return s.updateEntity(sample.Time, s.barFunc(sample))
}

// UpdateQuote advances the indicator with the configured quote component.
func (s *AdaptiveSuperSmoother) UpdateQuote(sample *entities.Quote) core.Output {
	return s.updateEntity(sample.Time, s.quoteFunc(sample))
}

// UpdateTrade advances the indicator with the configured trade component.
func (s *AdaptiveSuperSmoother) UpdateTrade(sample *entities.Trade) core.Output {
	return s.updateEntity(sample.Time, s.tradeFunc(sample))
}
