// Package roofedautocorrelation implements the Chapter 11 cycle estimator.
package roofedautocorrelation

import (
	"errors"
	"fmt"
	"math"
	"math/big"
	"slices"
)

const dftLagStart = 3

// Estimator maintains the shared roofing and periodogram histories.
type Estimator struct {
	minPeriod, maxPeriod, averagingLength int
	required                              int
	periodogramDecay                      float64
	highpass0                             float64
	highpass1                             float64
	highpass2                             float64
	smoother1                             float64
	smoother2                             float64
	smoother3                             float64
	cosines                               []float64
	sines                                 []float64
	lagSpan                               int

	history, nextHistory           []float64
	correlations, nextCorrelations []float64
	power, nextPower               []float64
	price1, price2                 float64
	high1, high2                   float64
	maximum, dominantCycle         float64
}

// Candidate holds a staged cycle and its newest-first scratch history.
type Candidate struct {
	History       []float64
	DominantCycle float64
	high, maximum float64
}

// State holds an independent snapshot of committed roofing and cycle diagnostics.
type State struct {
	HighPass, Filtered                           float64
	Correlations, SmoothedPower, NormalizedPower []float64
	NormalizationMaximum, DominantCycle          float64
	HasCycle                                     bool
}

// New validates the periods and preallocates all estimator histories.
func New(minimum, maximum, averaging int, highpass, smoothing, periodogramDecay float64, name string) (*Estimator, error) {
	if minimum < 6 || maximum < minimum {
		return nil, errors.New("require maxPeriod >= minPeriod >= 6")
	}
	if averaging < 0 || averaging == 1 {
		return nil, errors.New("averagingLength must be zero or >= 2")
	}
	if !isFinite(highpass) || highpass < 5 {
		return nil, errors.New("highpassPeriod must be finite and >= 5")
	}
	if !isFinite(smoothing) || smoothing < 2 {
		return nil, errors.New("smoothingPeriod must be finite and >= 2")
	}
	window := averaging
	if window == 0 {
		window = maximum
	}
	const maxFloatElements = math.MaxInt / 8
	if maximum > maxFloatElements-2 || window > maxFloatElements-maximum {
		return nil, fmt.Errorf("%s history size is too large", name)
	}
	required := maximum + window
	binCount, lagSpan := maximum-minimum+1, maximum-dftLagStart+1
	if binCount > maxFloatElements/lagSpan {
		return nil, fmt.Errorf("%s periodogram size is too large", name)
	}

	twoPi, _, _ := big.ParseFloat("6.283185307179586476925286766559005768394338798750211641949889184615632812572", 10, coefficientPrecision, big.ToNearestEven)
	sqrtTwo := math.Sqrt2
	angle := (2 * math.Pi) / (sqrtTwo * highpass)
	sine, cosine := coefficientSinCos(angle, twoPi)
	alpha := (cosine + sine - 1) / cosine
	pole := 1 - alpha
	angle = (sqrtTwo * math.Pi) / smoothing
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
	return &Estimator{
		minPeriod: minimum, maxPeriod: maximum, averagingLength: averaging,
		required: required, periodogramDecay: periodogramDecay,
		highpass0: (1 - alpha/2) * (1 - alpha/2), highpass1: 2 * pole, highpass2: pole * pole,
		smoother1: smoother1, smoother2: smoother2, smoother3: smoother3,
		cosines: cosines, sines: sines, lagSpan: lagSpan,
		history: make([]float64, required), nextHistory: make([]float64, required),
		correlations: make([]float64, maximum+1), nextCorrelations: make([]float64, maximum+1),
		power: make([]float64, binCount), nextPower: make([]float64, binCount),
		dominantCycle: float64(minimum),
	}, nil
}

// RequiredHistory returns the number of accepted bars needed to fill the lag bank.
func (s *Estimator) RequiredHistory() int { return s.required }

func isFinite(value float64) bool {
	return !math.IsNaN(value) && !math.IsInf(value, 0)
}

// Reset restores the estimator’s zero prehistory.
func (s *Estimator) Reset() {
	clear(s.history)
	clear(s.correlations)
	clear(s.power)
	s.price1, s.price2, s.high1, s.high2 = 0, 0, 0, 0
	s.maximum = 0
	s.dominantCycle = float64(s.minPeriod)
}

// State returns the most recently committed diagnostics.
func (s *Estimator) State() State {
	normalized := make([]float64, len(s.power))
	if s.maximum > 0 {
		for i, power := range s.power {
			normalized[i] = power / s.maximum
		}
	}
	return State{
		HighPass: s.high1, Filtered: s.history[0],
		Correlations: slices.Clone(s.correlations), SmoothedPower: slices.Clone(s.power),
		NormalizedPower: normalized, NormalizationMaximum: s.maximum,
		DominantCycle: s.dominantCycle, HasCycle: s.maximum > 0,
	}
}

// Smooth applies the same SuperSmoother coefficients used by the roofing filter.
func (s *Estimator) Smooth(value, previousValue, output1, output2 float64) float64 {
	return s.smoother1*(value+previousValue)/2 + s.smoother2*output1 + s.smoother3*output2
}

// Prepare computes a candidate without advancing the committed histories.
func (s *Estimator) Prepare(sample float64) (Candidate, error) {
	high := s.highpass0*(sample-2*s.price1+s.price2) + s.highpass1*s.high1 - s.highpass2*s.high2
	filtered := s.Smooth(high, s.high1, s.history[0], s.history[1])
	if !isFinite(high) || !isFinite(filtered) {
		return Candidate{}, errors.New("roofing arithmetic overflowed")
	}
	history := s.nextHistory
	history[0] = filtered
	copy(history[1:], s.history[:len(history)-1])

	maximum, dominantCycle, err := s.estimateCycle(history)
	if err != nil {
		return Candidate{}, err
	}
	return Candidate{History: history, DominantCycle: dominantCycle, high: high, maximum: maximum}, nil
}

// Commit advances the histories using the most recent successful candidate.
func (s *Estimator) Commit(sample float64, candidate Candidate) {
	s.history, s.nextHistory = s.nextHistory, s.history
	s.correlations, s.nextCorrelations = s.nextCorrelations, s.correlations
	s.power, s.nextPower = s.nextPower, s.power
	s.price2, s.price1 = s.price1, sample
	s.high2, s.high1 = s.high1, candidate.high
	s.maximum, s.dominantCycle = candidate.maximum, candidate.DominantCycle
}

func (s *Estimator) estimateCycle(history []float64) (float64, float64, error) {
	correlations := s.nextCorrelations
	for lag := range correlations {
		length := s.averagingLength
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

	maximum := s.periodogramDecay * s.maximum
	for i := range s.power {
		var cosinePart, sinePart float64
		for j := range s.lagSpan {
			correlation := correlations[dftLagStart+j]
			cosinePart += correlation * s.cosines[i*s.lagSpan+j]
			sinePart += correlation * s.sines[i*s.lagSpan+j]
		}
		squaredSum := cosinePart*cosinePart + sinePart*sinePart
		// The Chapter 11 listing squares the Fourier power before smoothing it.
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
				weightedPeriod += float64(s.minPeriod+i) * normalized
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
	return maximum, min(float64(s.maxPeriod), max(float64(s.minPeriod), dominantCycle)), nil
}
