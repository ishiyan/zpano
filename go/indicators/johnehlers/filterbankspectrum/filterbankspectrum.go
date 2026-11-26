// Package filterbankspectrum implements John F. Ehlers' March 2008 Filter Bank
// Spectrum indicator (TASC "Measuring Cycle Periods").
package filterbankspectrum

import (
	"errors"
	"fmt"
	"math"
	"slices"
	"sync"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
	"zpano/indicators/core/outputs"
)

const (
	twoPi                 = 2.0 * math.Pi
	fourPi                = 4.0 * math.Pi
	logTen                = math.Ln10
	dbCap                 = 20.0
	centroidDBLimit       = 3.0
	dominantCycleFloor    = 8.0
	dominantCycleFallback = 20.0
	initialDelta          = 0.1
)

// SpectrumOutput holds the transformed dB heatmap column, dominant cycle period, and tuned sine/cosine outputs.
type SpectrumOutput struct {
	Heatmap       *outputs.Heatmap
	DominantCycle float64
	Sine          float64
	Cosine        float64
}

// SpectrumState holds an immutable diagnostic snapshot of committed internal filter-bank state.
type SpectrumState struct {
	HighPass         float64
	SmoothedHighPass float64
	Delta            float64
	Centroid         float64
	TunedPeriod      float64
	Sine             float64
	Cosine           float64
	Amplitudes       []float64
	Decibels         []float64
}

// FilterBankSpectrum implements Ehlers' March 2008 Filter Bank Spectrum indicator.
type FilterBankSpectrum struct {
	mu                sync.RWMutex
	params            Params
	mnemonic          string
	description       string
	mnemonicDC        string
	descriptionDC     string
	mnemonicSine      string
	descriptionSine   string
	mnemonicCosine    string
	descriptionCosine string
	highpassAlpha     float64
	warmupBars        int
	periods           []int
	betas             []float64
	samplesSeen       int
	previousPrice     float64
	highpassHistory   [6]float64
	smoothedHighPass  float64
	oldInphase        []float64
	olderInphase      []float64
	oldQuadrature     []float64
	olderQuadrature   []float64
	oldReal           []float64
	olderReal         []float64
	oldImag           []float64
	olderImag         []float64
	amplitudes        []float64
	decibels          []float64
	centroid          float64
	centroidHistory   []float64
	tunedPeriod       float64
	delta             float64
	sine              float64
	olderSine         float64
	cosine            float64
	lastOutput        SpectrumOutput
	barFunc           entities.BarFunc
	quoteFunc         entities.QuoteFunc
	tradeFunc         entities.TradeFunc
}

// NewFilterBankSpectrumDefault returns an instance created with default parameters.
func NewFilterBankSpectrumDefault() (*FilterBankSpectrum, error) {
	return NewFilterBankSpectrumParams(DefaultParams())
}

// NewFilterBankSpectrum aliases [NewFilterBankSpectrumParams].
func NewFilterBankSpectrum(params *Params) (*FilterBankSpectrum, error) {
	return NewFilterBankSpectrumParams(params)
}

// NewFilterBankSpectrumParams returns an instance created with the supplied parameters.
func NewFilterBankSpectrumParams(params *Params) (*FilterBankSpectrum, error) {
	const invalid = "invalid filter bank spectrum parameters"

	source := DefaultParams()
	if params != nil {
		copied := *params
		source = &copied
	}

	if source.MinPeriod < 8 {
		return nil, fmt.Errorf("%s: minPeriod must be >= 8", invalid)
	}
	if source.MaxPeriod < source.MinPeriod {
		return nil, fmt.Errorf("%s: maxPeriod must be >= minPeriod", invalid)
	}
	if source.CentroidMinPeriod < source.MinPeriod || source.CentroidMinPeriod > source.MaxPeriod {
		return nil, fmt.Errorf("%s: centroidMinPeriod must be in [minPeriod, maxPeriod]", invalid)
	}
	if source.MedianLength < 1 {
		return nil, fmt.Errorf("%s: medianLength must be >= 1", invalid)
	}
	if !isFiniteFloat(source.HighpassPeriod) || source.HighpassPeriod <= 4.0 {
		return nil, fmt.Errorf("%s: highpassPeriod must be a finite real > 4", invalid)
	}
	if !isFiniteFloat(source.Bandwidth) || source.Bandwidth <= 0.0 || source.Bandwidth > 0.5 {
		return nil, fmt.Errorf("%s: bandwidth must be a finite real in (0, 0.5]", invalid)
	}

	omega := twoPi / source.HighpassPeriod
	cosineOmega := math.Cos(omega)
	if cosineOmega == 0.0 {
		return nil, fmt.Errorf("%s: highpassPeriod produces singular high-pass coefficient", invalid)
	}
	highpassAlpha := (1.0 - math.Sin(omega)) / cosineOmega
	if !isFiniteFloat(highpassAlpha) {
		return nil, fmt.Errorf("%s: highpassPeriod produces non-finite high-pass coefficient", invalid)
	}

	barComp, quoteComp, tradeComp := source.BarComponent, source.QuoteComponent, source.TradeComponent
	if barComp == 0 {
		barComp = entities.DefaultBarComponent
	}
	if quoteComp == 0 {
		quoteComp = entities.DefaultQuoteComponent
	}
	if tradeComp == 0 {
		tradeComp = entities.DefaultTradeComponent
	}

	barFunc, err := entities.BarComponentFunc(barComp)
	if err != nil {
		return nil, fmt.Errorf("%s: %w", invalid, err)
	}
	quoteFunc, err := entities.QuoteComponentFunc(quoteComp)
	if err != nil {
		return nil, fmt.Errorf("%s: %w", invalid, err)
	}
	tradeFunc, err := entities.TradeComponentFunc(tradeComp)
	if err != nil {
		return nil, fmt.Errorf("%s: %w", invalid, err)
	}

	channelCount := source.MaxPeriod - source.MinPeriod + 1
	periods := make([]int, channelCount)
	betas := make([]float64, channelCount)
	for channelIndex := range channelCount {
		period := source.MinPeriod + channelIndex
		periods[channelIndex] = period
		betas[channelIndex] = math.Cos(twoPi / float64(period))
	}

	warmupBars := 6
	if source.MedianLength-1 > warmupBars {
		warmupBars = source.MedianLength - 1
	}

	mnemonicValue := source.Mnemonic()
	mnemonicDC := source.DominantCycleMnemonic()
	mnemonicSine := source.SineMnemonic()
	mnemonicCosine := source.CosineMnemonic()

	instance := &FilterBankSpectrum{
		params:            *source,
		mnemonic:          mnemonicValue,
		description:       "Filter bank spectrum " + mnemonicValue,
		mnemonicDC:        mnemonicDC,
		descriptionDC:     "Filter bank spectrum dominant cycle " + mnemonicDC,
		mnemonicSine:      mnemonicSine,
		descriptionSine:   "Filter bank spectrum sine " + mnemonicSine,
		mnemonicCosine:    mnemonicCosine,
		descriptionCosine: "Filter bank spectrum cosine " + mnemonicCosine,
		highpassAlpha:     highpassAlpha,
		warmupBars:        warmupBars,
		periods:           periods,
		betas:             betas,
		barFunc:           barFunc,
		quoteFunc:         quoteFunc,
		tradeFunc:         tradeFunc,
	}
	instance.resetLocked()
	return instance, nil
}

func (s *FilterBankSpectrum) unavailableOutput(timestamp time.Time) SpectrumOutput {
	nan := math.NaN()
	return SpectrumOutput{
		Heatmap:       outputs.NewEmptyHeatmap(timestamp, float64(s.params.MinPeriod), float64(s.params.MaxPeriod), 1.0),
		DominantCycle: nan,
		Sine:          nan,
		Cosine:        nan,
	}
}

func (s *FilterBankSpectrum) resetLocked() {
	channelCount := len(s.periods)
	s.samplesSeen = 0
	s.previousPrice = 0
	s.highpassHistory = [6]float64{}
	s.smoothedHighPass = 0
	s.oldInphase = make([]float64, channelCount)
	s.olderInphase = make([]float64, channelCount)
	s.oldQuadrature = make([]float64, channelCount)
	s.olderQuadrature = make([]float64, channelCount)
	s.oldReal = make([]float64, channelCount)
	s.olderReal = make([]float64, channelCount)
	s.oldImag = make([]float64, channelCount)
	s.olderImag = make([]float64, channelCount)
	s.amplitudes = make([]float64, channelCount)
	s.decibels = make([]float64, channelCount)
	s.centroid = 0
	s.centroidHistory = make([]float64, s.params.MedianLength)
	s.tunedPeriod = 0
	s.delta = initialDelta
	s.sine = 0
	s.olderSine = 0
	s.cosine = 0
	s.lastOutput = s.unavailableOutput(time.Time{})
}

// Reset resets streaming state while preserving configuration.
func (s *FilterBankSpectrum) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()
	s.resetLocked()
}

// Parameters returns a copy of the indicator parameters.
func (s *FilterBankSpectrum) Parameters() Params {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.params
}

// MinPeriod returns the shortest evaluated cycle period.
func (s *FilterBankSpectrum) MinPeriod() int {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.params.MinPeriod
}

// MaxPeriod returns the longest evaluated cycle period.
func (s *FilterBankSpectrum) MaxPeriod() int {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.params.MaxPeriod
}

// WarmupBars returns the number of initial unprimed samples: max(6, MedianLength - 1).
func (s *FilterBankSpectrum) WarmupBars() int {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.warmupBars
}

// SamplesSeen returns the number of accepted finite samples processed so far.
func (s *FilterBankSpectrum) SamplesSeen() int {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.samplesSeen
}

// IsPrimed indicates whether the indicator has accumulated max(7, MedianLength) valid observations.
func (s *FilterBankSpectrum) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.samplesSeen > s.warmupBars
}

// State returns a snapshot of the committed internal filter-bank state.
func (s *FilterBankSpectrum) State() SpectrumState {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return SpectrumState{
		HighPass:         s.highpassHistory[0],
		SmoothedHighPass: s.smoothedHighPass,
		Delta:            s.delta,
		Centroid:         s.centroid,
		TunedPeriod:      s.tunedPeriod,
		Sine:             s.sine,
		Cosine:           s.cosine,
		Amplitudes:       slices.Clone(s.amplitudes),
		Decibels:         slices.Clone(s.decibels),
	}
}

// Output returns the latest committed SpectrumOutput.
func (s *FilterBankSpectrum) Output() SpectrumOutput {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.lastOutput
}

// Metadata describes the output data of the indicator.
func (s *FilterBankSpectrum) Metadata() core.Metadata {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return core.BuildMetadata(
		core.FilterBankSpectrum,
		s.mnemonic,
		s.description,
		[]core.OutputText{
			{Mnemonic: s.mnemonic, Description: s.description},
			{Mnemonic: s.mnemonicDC, Description: s.descriptionDC},
			{Mnemonic: s.mnemonicSine, Description: s.descriptionSine},
			{Mnemonic: s.mnemonicCosine, Description: s.descriptionCosine},
		},
	)
}

func isFiniteFloat(number float64) bool {
	return !math.IsNaN(number) && !math.IsInf(number, 0)
}

func channelAlpha(period float64, delta float64) float64 {
	cosineTerm := math.Cos(fourPi * delta / period)
	if cosineTerm == 0.0 {
		return math.NaN()
	}
	gamma := 1.0 / cosineTerm
	radicand := gamma*gamma - 1.0
	if radicand < 0.0 {
		return math.NaN()
	}
	return gamma - math.Sqrt(radicand)
}

// TryUpdate feeds the next scalar sample and returns SpectrumOutput or an error on invalid/overflowing input.
func (s *FilterBankSpectrum) TryUpdate(sample float64, timestamp time.Time) (SpectrumOutput, error) {
	s.mu.Lock()
	defer s.mu.Unlock()

	if math.IsInf(sample, 0) {
		return SpectrumOutput{}, errors.New("input must not be infinite")
	}
	if math.IsNaN(sample) {
		return s.unavailableOutput(timestamp), nil
	}

	barNumber := s.samplesSeen + 1
	highPass := 0.5*(1.0+s.highpassAlpha)*(sample-s.previousPrice) + s.highpassAlpha*s.highpassHistory[0]
	smooth := (highPass +
		2.0*s.highpassHistory[0] +
		3.0*s.highpassHistory[1] +
		3.0*s.highpassHistory[2] +
		2.0*s.highpassHistory[3] +
		s.highpassHistory[4]) / 12.0
	if barNumber < 7 {
		smooth = sample - s.previousPrice
	}
	if barNumber == 1 {
		smooth = 0.0
	}
	if !isFiniteFloat(highPass) || !isFiniteFloat(smooth) {
		return SpectrumOutput{}, errors.New("input causes non-finite filter arithmetic; state was not changed")
	}

	delta := max(s.params.Bandwidth, -0.015*float64(barNumber)+0.5)
	channelCount := len(s.periods)
	currentInphase := make([]float64, channelCount)
	currentQuadrature := make([]float64, channelCount)
	realParts := make([]float64, channelCount)
	imagParts := make([]float64, channelCount)
	powers := make([]float64, channelCount)
	maximum := 0.0

	if barNumber > 6 {
		for channelIndex, period := range s.periods {
			periodFloat := float64(period)
			alpha := channelAlpha(periodFloat, delta)
			beta := s.betas[channelIndex]
			inphaseValue := smooth
			quadratureValue := (periodFloat / twoPi) * (smooth - s.smoothedHighPass)
			realValue := 0.5*(1.0-alpha)*(inphaseValue-s.olderInphase[channelIndex]) +
				beta*(1.0+alpha)*s.oldReal[channelIndex] -
				alpha*s.olderReal[channelIndex]
			imagValue := 0.5*(1.0-alpha)*(quadratureValue-s.olderQuadrature[channelIndex]) +
				beta*(1.0+alpha)*s.oldImag[channelIndex] -
				alpha*s.olderImag[channelIndex]
			powerValue := realValue*realValue + imagValue*imagValue
			if !isFiniteFloat(quadratureValue) || !isFiniteFloat(realValue) || !isFiniteFloat(imagValue) || !isFiniteFloat(powerValue) {
				return SpectrumOutput{}, errors.New("input causes non-finite filter arithmetic; state was not changed")
			}
			currentInphase[channelIndex] = inphaseValue
			currentQuadrature[channelIndex] = quadratureValue
			realParts[channelIndex] = realValue
			imagParts[channelIndex] = imagValue
			powers[channelIndex] = powerValue
			if channelIndex == 0 || powerValue > maximum {
				maximum = powerValue
			}
		}
	}

	nextDecibels := slices.Clone(s.decibels)
	for channelIndex, powerValue := range powers {
		if maximum != 0.0 && powerValue/maximum > 0.0 {
			nextDecibels[channelIndex] = -10.0 * math.Log(0.01/(1.0-0.99*powerValue/maximum)) / logTen
		}
		if nextDecibels[channelIndex] > dbCap {
			nextDecibels[channelIndex] = dbCap
		}
		if !isFiniteFloat(nextDecibels[channelIndex]) {
			return SpectrumOutput{}, errors.New("input causes non-finite filter arithmetic; state was not changed")
		}
	}

	numerator := 0.0
	denominator := 0.0
	nextCentroid := s.centroid
	for channelIndex, period := range s.periods {
		if period >= s.params.CentroidMinPeriod {
			if nextDecibels[channelIndex] <= centroidDBLimit {
				weight := dbCap - nextDecibels[channelIndex]
				numerator += float64(period) * weight
				denominator += weight
			}
			if denominator != 0.0 {
				nextCentroid = numerator / denominator
			}
		}
	}

	medianLength := s.params.MedianLength
	nextCentroidHistory := make([]float64, medianLength)
	nextCentroidHistory[0] = nextCentroid
	copy(nextCentroidHistory[1:], s.centroidHistory[:medianLength-1])

	ordered := slices.Clone(nextCentroidHistory)
	slices.Sort(ordered)
	middle := medianLength / 2
	var dominant float64
	if medianLength%2 != 0 {
		dominant = ordered[middle]
	} else {
		dominant = (ordered[middle-1] + ordered[middle]) / 2.0
	}
	if dominant < dominantCycleFloor {
		dominant = dominantCycleFallback
	}

	tunedAlpha := channelAlpha(dominant, delta)
	tunedBeta := math.Cos(twoPi / dominant)
	nextSine := 0.5*(1.0-tunedAlpha)*(smooth-s.smoothedHighPass) +
		tunedBeta*(1.0+tunedAlpha)*s.sine -
		tunedAlpha*s.olderSine
	nextCosine := (dominant / twoPi) * (nextSine - s.sine)

	if !isFiniteFloat(nextCentroid) || !isFiniteFloat(dominant) || !isFiniteFloat(nextSine) || !isFiniteFloat(nextCosine) {
		return SpectrumOutput{}, errors.New("input causes non-finite filter arithmetic; state was not changed")
	}

	s.olderInphase = s.oldInphase
	s.oldInphase = currentInphase
	s.olderQuadrature = s.oldQuadrature
	s.oldQuadrature = currentQuadrature
	s.olderReal = s.oldReal
	s.oldReal = realParts
	s.olderImag = s.oldImag
	s.oldImag = imagParts
	s.amplitudes = powers
	s.decibels = nextDecibels
	for lag := 5; lag >= 1; lag-- {
		s.highpassHistory[lag] = s.highpassHistory[lag-1]
	}
	s.highpassHistory[0] = highPass
	s.smoothedHighPass = smooth
	s.previousPrice = sample
	s.centroid = nextCentroid
	s.centroidHistory = nextCentroidHistory
	s.tunedPeriod = dominant
	s.delta = delta
	s.olderSine = s.sine
	s.sine = nextSine
	s.cosine = nextCosine
	s.samplesSeen = barNumber

	if s.samplesSeen > s.warmupBars {
		clonedValues := slices.Clone(nextDecibels)
		valueMin := clonedValues[0]
		valueMax := clonedValues[0]
		for _, channelValue := range clonedValues[1:] {
			if channelValue < valueMin {
				valueMin = channelValue
			}
			if channelValue > valueMax {
				valueMax = channelValue
			}
		}
		s.lastOutput = SpectrumOutput{
			Heatmap: outputs.NewHeatmap(
				timestamp,
				float64(s.params.MinPeriod),
				float64(s.params.MaxPeriod),
				1.0,
				valueMin,
				valueMax,
				clonedValues,
			),
			DominantCycle: dominant,
			Sine:          nextSine,
			Cosine:        nextCosine,
		}
	} else {
		s.lastOutput = s.unavailableOutput(timestamp)
	}

	return s.lastOutput, nil
}

// Update feeds the next sample and returns SpectrumOutput, panicking on non-NaN invalid/overflowing input.
func (s *FilterBankSpectrum) Update(sample float64, timestamp time.Time) SpectrumOutput {
	result, err := s.TryUpdate(sample, timestamp)
	if err != nil {
		panic(err)
	}
	return result
}

func (s *FilterBankSpectrum) wrapEntity(timestamp time.Time, result SpectrumOutput) core.Output {
	return core.Output{
		result.Heatmap,
		entities.Scalar{Time: timestamp, Value: result.DominantCycle},
		entities.Scalar{Time: timestamp, Value: result.Sine},
		entities.Scalar{Time: timestamp, Value: result.Cosine},
	}
}

// UpdateScalar updates the indicator given the next scalar sample.
func (s *FilterBankSpectrum) UpdateScalar(sample *entities.Scalar) core.Output {
	return s.wrapEntity(sample.Time, s.Update(sample.Value, sample.Time))
}

// UpdateBar updates the indicator given the next bar sample.
func (s *FilterBankSpectrum) UpdateBar(sample *entities.Bar) core.Output {
	return s.wrapEntity(sample.Time, s.Update(s.barFunc(sample), sample.Time))
}

// UpdateQuote updates the indicator given the next quote sample.
func (s *FilterBankSpectrum) UpdateQuote(sample *entities.Quote) core.Output {
	return s.wrapEntity(sample.Time, s.Update(s.quoteFunc(sample), sample.Time))
}

// UpdateTrade updates the indicator given the next trade sample.
func (s *FilterBankSpectrum) UpdateTrade(sample *entities.Trade) core.Output {
	return s.wrapEntity(sample.Time, s.Update(s.tradeFunc(sample), sample.Time))
}
