// Package fisheradaptiverelativestrengthindex implements Ehlers' FARSI
// from Cycle Analytics for Traders, listings 11-1 and 15-1.
package fisheradaptiverelativestrengthindex

import (
	"errors"
	"math"
	"math/big"
	"sync"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
)

const dftLagStart = 3

// FisherAdaptiveRelativeStrengthIndex applies a Fisher transform to the roofed,
// half-cycle adaptive RSI.
type FisherAdaptiveRelativeStrengthIndex struct {
	mu sync.RWMutex

	params    Params
	required  int
	mnemonic  string
	barFunc   entities.BarFunc
	quoteFunc entities.QuoteFunc
	tradeFunc entities.TradeFunc
	highpass0 float64
	highpass1 float64
	highpass2 float64
	smoother1 float64
	smoother2 float64
	smoother3 float64
	cosines   []float64
	sines     []float64
	lagSpan   int

	history, nextHistory           []float64
	correlations, nextCorrelations []float64
	power, nextPower               []float64
	price1, price2                 float64
	high1, high2                   float64
	maximum, dominantCycle         float64
	ratio, denominator             float64
	base1, base2                   float64
	count                          int
	output                         FisherOutput
}

// NewFisherAdaptiveRelativeStrengthIndexDefault creates FARSI with the reference defaults.
func NewFisherAdaptiveRelativeStrengthIndexDefault() (*FisherAdaptiveRelativeStrengthIndex, error) {
	return NewFisherAdaptiveRelativeStrengthIndex(nil)
}

// NewFisherAdaptiveRelativeStrengthIndex creates FARSI with the supplied parameters.
func NewFisherAdaptiveRelativeStrengthIndex(params *Params) (*FisherAdaptiveRelativeStrengthIndex, error) {
	if params == nil {
		params = DefaultParams()
	}
	minimum, maximum, averaging := params.MinPeriod, params.MaxPeriod, params.AveragingLength
	if minimum < 6 || maximum < minimum {
		return nil, errors.New("require maxPeriod >= minPeriod >= 6")
	}
	if averaging < 0 || averaging == 1 {
		return nil, errors.New("averagingLength must be zero or >= 2")
	}
	if !isFinite(params.HighpassPeriod) || params.HighpassPeriod < 5 {
		return nil, errors.New("highpassPeriod must be finite and >= 5")
	}
	if !isFinite(params.SmoothingPeriod) || params.SmoothingPeriod < 2 {
		return nil, errors.New("smoothingPeriod must be finite and >= 2")
	}
	window := averaging
	if window == 0 {
		window = maximum
	}
	const maxFloatElements = math.MaxInt / 8
	if maximum > maxFloatElements-2 || window > maxFloatElements-maximum {
		return nil, errors.New("FARSI history size is too large")
	}
	required := max(maximum+window, maximum/2+2)
	capacity := max(required, maximum+2)
	binCount, lagSpan := maximum-minimum+1, maximum-dftLagStart+1
	if binCount > maxFloatElements/lagSpan {
		return nil, errors.New("FARSI periodogram size is too large")
	}

	bc, qc, tc := params.components()
	barFunc, err := entities.BarComponentFunc(bc)
	if err != nil {
		return nil, err
	}
	quoteFunc, err := entities.QuoteComponentFunc(qc)
	if err != nil {
		return nil, err
	}
	tradeFunc, err := entities.TradeComponentFunc(tc)
	if err != nil {
		return nil, err
	}

	twoPi, _, _ := big.ParseFloat("6.283185307179586476925286766559005768394338798750211641949889184615632812572", 10, coefficientPrecision, big.ToNearestEven)
	sqrtTwo := math.Sqrt2
	angle := (2 * math.Pi) / (sqrtTwo * params.HighpassPeriod)
	sine, cosine := coefficientSinCos(angle, twoPi)
	alpha := (cosine + sine - 1) / cosine
	pole := 1 - alpha
	angle = (sqrtTwo * math.Pi) / params.SmoothingPeriod
	decay := coefficientExp(-angle)
	_, cosine = coefficientSinCos(angle, twoPi)
	smoother2, smoother3 := 2*decay*cosine, -decay*decay
	smoother1 := 1 - smoother2 - smoother3
	if !(pole > 0 && pole < 1 && decay > 0 && decay < 1 && smoother1 > 0) {
		return nil, errors.New("filter periods must yield stable coefficients")
	}

	cosines, sines := make([]float64, binCount*lagSpan), make([]float64, binCount*lagSpan)
	for i := range binCount {
		period := float64(minimum + i)
		for j := range lagSpan {
			lag := float64(dftLagStart + j)
			sines[i*lagSpan+j], cosines[i*lagSpan+j] = coefficientSinCos((2*math.Pi)*lag/period, twoPi)
		}
	}
	return &FisherAdaptiveRelativeStrengthIndex{
		params: *params, required: required, mnemonic: params.Mnemonic(),
		barFunc: barFunc, quoteFunc: quoteFunc, tradeFunc: tradeFunc,
		highpass0: (1 - alpha/2) * (1 - alpha/2), highpass1: 2 * pole, highpass2: pole * pole,
		smoother1: smoother1, smoother2: smoother2, smoother3: smoother3,
		cosines: cosines, sines: sines, lagSpan: lagSpan,
		history: make([]float64, capacity), nextHistory: make([]float64, capacity),
		correlations: make([]float64, maximum+1), nextCorrelations: make([]float64, maximum+1),
		power: make([]float64, binCount), nextPower: make([]float64, binCount),
		dominantCycle: float64(minimum), output: unavailable(),
	}, nil
}

func unavailable() FisherOutput {
	nan := math.NaN()
	return FisherOutput{nan, nan, nan}
}

func isFinite(value float64) bool {
	return !math.IsNaN(value) && !math.IsInf(value, 0)
}

// Parameters returns a copy of the configuration.
func (s *FisherAdaptiveRelativeStrengthIndex) Parameters() Params {
	return s.params
}

// WarmupBars returns the number of accepted samples preceding the first output.
func (s *FisherAdaptiveRelativeStrengthIndex) WarmupBars() int {
	return s.required - 1
}

// SamplesSeen returns the number of accepted samples since reset.
func (s *FisherAdaptiveRelativeStrengthIndex) SamplesSeen() int {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.count
}

// IsPrimed reports whether the required history has been accepted.
func (s *FisherAdaptiveRelativeStrengthIndex) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.count >= s.required
}

// Output returns the most recent accepted output.
func (s *FisherAdaptiveRelativeStrengthIndex) Output() FisherOutput {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.output
}

// Reset restores zero prehistory while retaining the configuration.
func (s *FisherAdaptiveRelativeStrengthIndex) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()
	clear(s.history)
	clear(s.correlations)
	clear(s.power)
	s.price1, s.price2, s.high1, s.high2 = 0, 0, 0, 0
	s.maximum, s.ratio, s.denominator, s.base1, s.base2 = 0, 0, 0, 0, 0
	s.dominantCycle = float64(s.params.MinPeriod)
	s.count, s.output = 0, unavailable()
}

// TryUpdate processes one sample and reports invalid input or arithmetic.
func (s *FisherAdaptiveRelativeStrengthIndex) TryUpdate(sample float64) (FisherOutput, error) {
	s.mu.Lock()
	defer s.mu.Unlock()

	if math.IsNaN(sample) {
		return unavailable(), nil
	}
	if math.IsInf(sample, 0) {
		return FisherOutput{}, errors.New("sample must be finite or NaN")
	}
	high := s.highpass0*(sample-2*s.price1+s.price2) + s.highpass1*s.high1 - s.highpass2*s.high2
	filtered := s.smoother1*(high+s.high1)/2 + s.smoother2*s.history[0] + s.smoother3*s.history[1]
	if !isFinite(high) || !isFinite(filtered) {
		return FisherOutput{}, errors.New("roofing arithmetic overflowed")
	}
	history := s.nextHistory
	history[0] = filtered
	copy(history[1:], s.history[:len(history)-1])

	maximum, dominantCycle, err := s.estimateCycle(history)
	if err != nil {
		return FisherOutput{}, err
	}
	lookbackLength := int(dominantCycle/2-1) + 1
	var up, down float64
	for j := range lookbackLength {
		newer, older := history[j], history[j+1]
		if newer > older {
			up += newer - older
		} else if newer < older {
			down += older - newer
		}
	}
	denominator := up + down
	ratio := s.ratio
	if denominator != 0 {
		ratio = up / denominator
	}
	base := s.base1
	if denominator != 0 && s.denominator != 0 {
		base = s.smoother1*(ratio+s.ratio)/2 + s.smoother2*s.base1 + s.smoother3*s.base2
	}
	amplified := 1.5 * (2 * (base - 0.5))
	if !isFinite(denominator) || !isFinite(ratio) || !isFinite(base) || !isFinite(amplified) {
		return FisherOutput{}, errors.New("adaptive RSI arithmetic overflowed")
	}
	amplified = min(0.999, max(-0.999, amplified))
	value := 0.5 * math.Log((1+amplified)/(1-amplified))
	if !isFinite(value) {
		return FisherOutput{}, errors.New("Fisher transform arithmetic overflowed")
	}

	// Scratch buffers become visible only after every stage succeeds.
	s.history, s.nextHistory = history, s.history
	s.correlations, s.nextCorrelations = s.nextCorrelations, s.correlations
	s.power, s.nextPower = s.nextPower, s.power
	s.price2, s.price1 = s.price1, sample
	s.high2, s.high1 = s.high1, high
	s.maximum, s.dominantCycle = maximum, dominantCycle
	s.denominator, s.ratio = denominator, ratio
	s.base2, s.base1 = s.base1, base
	s.count++
	if s.count >= s.required {
		s.output = FisherOutput{value, dominantCycle, float64(lookbackLength)}
	}
	return s.output, nil
}

func (s *FisherAdaptiveRelativeStrengthIndex) estimateCycle(history []float64) (float64, float64, error) {
	correlations := s.nextCorrelations
	for lag := range correlations {
		length := s.params.AveragingLength
		if length == 0 {
			length = lag
		}
		var sx, sy, sxx, sxy, syy float64
		for j := range length {
			x, y := history[j], history[lag+j]
			sx += x
			sy += y
			sxx += x * x
			sxy += x * y
			syy += y * y
		}
		window := float64(length)
		denominator := (window*sxx - sx*sx) * (window*syy - sy*sy)
		if !isFinite(sx) || !isFinite(sy) || !isFinite(sxx) || !isFinite(sxy) ||
			!isFinite(syy) || !isFinite(denominator) {
			return 0, 0, errors.New("Pearson arithmetic overflowed")
		}
		correlation := s.correlations[lag]
		if denominator > 0 {
			correlation = (window*sxy - sx*sy) / math.Sqrt(denominator)
		}
		if !isFinite(correlation) {
			return 0, 0, errors.New("Pearson correlation overflowed")
		}
		correlations[lag] = correlation
	}

	maximum := 0.991 * s.maximum
	for i := range s.power {
		var cosinePart, sinePart float64
		for j := range s.lagSpan {
			correlation := correlations[dftLagStart+j]
			cosinePart += correlation * s.cosines[i*s.lagSpan+j]
			sinePart += correlation * s.sines[i*s.lagSpan+j]
		}
		squaredSum := cosinePart*cosinePart + sinePart*sinePart
		power := 0.2*squaredSum*squaredSum + 0.8*s.power[i]
		if !isFinite(power) {
			return 0, 0, errors.New("periodogram arithmetic overflowed")
		}
		s.nextPower[i] = power
		maximum = max(maximum, power)
	}

	var weight, weightedPeriod float64
	if maximum != 0 {
		for i, power := range s.nextPower {
			normalized := power / maximum
			if normalized >= 0.5 {
				weightedPeriod += float64(s.params.MinPeriod+i) * normalized
				weight += normalized
			}
		}
	}
	dominantCycle := s.dominantCycle
	if weight != 0 {
		dominantCycle = weightedPeriod / weight
	}
	if !isFinite(dominantCycle) {
		return 0, 0, errors.New("dominant period arithmetic overflowed")
	}
	return maximum, min(float64(s.params.MaxPeriod), max(float64(s.params.MinPeriod), dominantCycle)), nil
}

// Update processes one sample, panicking on invalid input or arithmetic.
func (s *FisherAdaptiveRelativeStrengthIndex) Update(sample float64) FisherOutput {
	result, err := s.TryUpdate(sample)
	if err != nil {
		panic(err)
	}
	return result
}

// Metadata describes the oscillator and its two adaptive lengths.
func (s *FisherAdaptiveRelativeStrengthIndex) Metadata() core.Metadata {
	description := "Fisher Adaptive Relative Strength Index (FARSI) " + s.mnemonic
	suffix := s.mnemonic[len("farsi"):]
	return core.BuildMetadata(core.FisherAdaptiveRelativeStrengthIndex, s.mnemonic, description,
		[]core.OutputText{
			{Mnemonic: s.mnemonic, Description: description},
			{Mnemonic: "farsi-dc" + suffix, Description: "Dominant cycle in bars"},
			{Mnemonic: "farsi-lb" + suffix, Description: "RSI lookback length in bars"},
		})
}

func (s *FisherAdaptiveRelativeStrengthIndex) updateEntity(time time.Time, sample float64) core.Output {
	result := s.Update(sample)
	return core.Output{
		entities.Scalar{Time: time, Value: result.Value},
		entities.Scalar{Time: time, Value: result.DominantCycle},
		entities.Scalar{Time: time, Value: result.LookbackLength},
	}
}

// UpdateScalar processes a scalar and returns the three timestamped outputs.
func (s *FisherAdaptiveRelativeStrengthIndex) UpdateScalar(sample *entities.Scalar) core.Output {
	return s.updateEntity(sample.Time, sample.Value)
}

// UpdateBar processes the configured bar component.
func (s *FisherAdaptiveRelativeStrengthIndex) UpdateBar(sample *entities.Bar) core.Output {
	return s.updateEntity(sample.Time, s.barFunc(sample))
}

// UpdateQuote processes the configured quote component.
func (s *FisherAdaptiveRelativeStrengthIndex) UpdateQuote(sample *entities.Quote) core.Output {
	return s.updateEntity(sample.Time, s.quoteFunc(sample))
}

// UpdateTrade processes the configured trade component.
func (s *FisherAdaptiveRelativeStrengthIndex) UpdateTrade(sample *entities.Trade) core.Output {
	return s.updateEntity(sample.Time, s.tradeFunc(sample))
}
