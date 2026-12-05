// Package autotunefilter implements John F. Ehlers' May 2026
// AutoTune Filter indicator ("The AutoTune Filter: A Rolling Autocorrelation Function",
// Technical Analysis of Stocks & Commodities, May 2026).
package autotunefilter

import (
	"errors"
	"fmt"
	"math"
	"sync"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
)

const (
	bandpassWarmupBars = 3
	highpassWarmupBars = 4
	maxDcStep          = 2.0
	minWindow          = 2
	maxWindow          = 100_000
)

// AutoTuneFilterResult holds the five scalar outputs emitted per sample.
type AutoTuneFilterResult struct {
	Bandpass      float64
	Roc           float64
	DominantCycle float64
	MinCorr       float64
	Filt          float64
}

// AutoTuneFilterState holds an immutable snapshot of committed internal state.
type AutoTuneFilterState struct {
	AcceptedSamples int
	Bandpass        float64
	Roc             float64
	DominantCycle   float64
	MinCorr         float64
	Filt            float64
}

func isFiniteFloat(number float64) bool {
	return !math.IsNaN(number) && !math.IsInf(number, 0)
}

func unavailableOutput() AutoTuneFilterResult {
	nan := math.NaN()
	return AutoTuneFilterResult{
		Bandpass:      nan,
		Roc:           nan,
		DominantCycle: nan,
		MinCorr:       nan,
		Filt:          nan,
	}
}

// AutoTuneFilter implements Ehlers' May 2026 AutoTune Filter (AUTF) indicator.
type AutoTuneFilter struct {
	mu                 sync.RWMutex
	params             Params
	mnemonic           string
	description        string
	mnemonicRoc        string
	descriptionRoc     string
	mnemonicDC         string
	descriptionDC      string
	mnemonicMinCorr    string
	descriptionMinCorr string
	mnemonicFilt       string
	descriptionFilt    string
	hpA0               float64
	hpC1               float64
	hpC2               float64
	ringSize           int
	primeCount         int
	filtRing           []float64
	correlations       []float64
	filtHead           int
	samplesSeen        int
	priceLagOne        float64
	priceLagTwo        float64
	filtLagOne         float64
	filtLagTwo         float64
	bpLagOne           float64
	bpLagTwo           float64
	dcPrevious         float64
	lastOutput         AutoTuneFilterResult
	barFunc            entities.BarFunc
	quoteFunc          entities.QuoteFunc
	tradeFunc          entities.TradeFunc
}

// NewAutoTuneFilterDefault returns an instance created with Ehlers' May 2026 TASC defaults.
func NewAutoTuneFilterDefault() (*AutoTuneFilter, error) {
	return NewAutoTuneFilterParams(DefaultParams())
}

// NewAutoTuneFilter aliases [NewAutoTuneFilterParams].
func NewAutoTuneFilter(p *Params) (*AutoTuneFilter, error) {
	return NewAutoTuneFilterParams(p)
}

// NewAutoTuneFilterParams returns an instance created with the supplied parameters.
func NewAutoTuneFilterParams(p *Params) (*AutoTuneFilter, error) {
	const invalid = "invalid autotune filter parameters"

	configuration := DefaultParams()
	if p != nil {
		copied := *p
		configuration = &copied
	}

	piValue := float64(math.Pi)
	if configuration.Window < minWindow || configuration.Window > maxWindow {
		return nil, fmt.Errorf("%s: window must be between %d and %d", invalid, minWindow, maxWindow)
	}
	if !isFiniteFloat(configuration.Bandwidth) ||
		!(configuration.Bandwidth > 0.0 && configuration.Bandwidth < 0.5) ||
		!(math.Cos(float64(configuration.Bandwidth*piValue)) > 0.0) {
		return nil, fmt.Errorf("%s: bandwidth must be finite with 0 < bandwidth < 0.5", invalid)
	}

	barComp, quoteComp, tradeComp := configuration.BarComponent, configuration.QuoteComponent, configuration.TradeComponent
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

	windowFloat := float64(configuration.Window)
	factor := 1.414
	angle := float64(float64(factor*piValue) / windowFloat)
	poleQ := math.Exp(-angle)
	hpC1 := float64(float64(2.0*poleQ) * math.Cos(angle))
	hpC2 := float64(poleQ * poleQ)
	hpA0 := float64(float64(float64(1.0+hpC1)+hpC2) / 4.0)

	ringSize := 2 * configuration.Window
	primeCount := max(ringSize, 5)

	primaryMnemonic := configuration.Mnemonic()
	mnemonicRoc := configuration.RocMnemonic()
	mnemonicDC := configuration.DominantCycleMnemonic()
	mnemonicMinCorr := configuration.MinCorrMnemonic()
	mnemonicFilt := configuration.FiltMnemonic()

	instance := &AutoTuneFilter{
		params:             *configuration,
		mnemonic:           primaryMnemonic,
		description:        "AutoTune filter " + primaryMnemonic,
		mnemonicRoc:        mnemonicRoc,
		descriptionRoc:     "AutoTune filter ROC " + mnemonicRoc,
		mnemonicDC:         mnemonicDC,
		descriptionDC:      "AutoTune filter dominant cycle " + mnemonicDC,
		mnemonicMinCorr:    mnemonicMinCorr,
		descriptionMinCorr: "AutoTune filter minimum correlation " + mnemonicMinCorr,
		mnemonicFilt:       mnemonicFilt,
		descriptionFilt:    "AutoTune filter highpass " + mnemonicFilt,
		hpA0:               hpA0,
		hpC1:               hpC1,
		hpC2:               hpC2,
		ringSize:           ringSize,
		primeCount:         primeCount,
		filtRing:           make([]float64, ringSize),
		correlations:       make([]float64, configuration.Window+1),
		barFunc:            barFunc,
		quoteFunc:          quoteFunc,
		tradeFunc:          tradeFunc,
	}
	instance.resetLocked()
	return instance, nil
}

func (s *AutoTuneFilter) resetLocked() {
	clear(s.filtRing)
	clear(s.correlations)
	s.filtHead = 0
	s.samplesSeen = 0
	s.priceLagOne = 0.0
	s.priceLagTwo = 0.0
	s.filtLagOne = 0.0
	s.filtLagTwo = 0.0
	s.bpLagOne = 0.0
	s.bpLagTwo = 0.0
	s.dcPrevious = 0.0
	s.lastOutput = unavailableOutput()
}

// Reset clears filter lags, ring history, and priming state while preserving parameters.
func (s *AutoTuneFilter) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()
	s.resetLocked()
}

// Parameters returns a copy of the validated parameters.
func (s *AutoTuneFilter) Parameters() Params {
	return s.params
}

// Window returns the highpass and autocorrelation window length in bars.
func (s *AutoTuneFilter) Window() int {
	return s.params.Window
}

// Bandwidth returns the fractional bandpass width.
func (s *AutoTuneFilter) Bandwidth() float64 {
	return s.params.Bandwidth
}

// WarmupBars returns the number of leading bars before all five outputs are primed.
func (s *AutoTuneFilter) WarmupBars() int {
	return s.primeCount - 1
}

// SamplesSeen returns the number of accepted samples since construction or Reset.
func (s *AutoTuneFilter) SamplesSeen() int {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.samplesSeen
}

// IsPrimed reports whether all five outputs have completed priming.
func (s *AutoTuneFilter) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.samplesSeen >= s.primeCount
}

// Output returns a copy of the latest committed five-output tuple.
func (s *AutoTuneFilter) Output() AutoTuneFilterResult {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.lastOutput
}

// Bandpass returns the latest committed bandpass filter output (NaN during warmup).
func (s *AutoTuneFilter) Bandpass() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.lastOutput.Bandpass
}

// Roc returns the latest committed two-bar bandpass rate-of-change output (NaN during warmup).
func (s *AutoTuneFilter) Roc() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.lastOutput.Roc
}

// DominantCycle returns the latest committed dominant cycle period (NaN during warmup).
func (s *AutoTuneFilter) DominantCycle() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.lastOutput.DominantCycle
}

// MinCorr returns the latest committed minimum autocorrelation (NaN during warmup).
func (s *AutoTuneFilter) MinCorr() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.lastOutput.MinCorr
}

// Filt returns the latest committed two-pole highpass filter output (NaN during warmup).
func (s *AutoTuneFilter) Filt() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.lastOutput.Filt
}

// State returns an immutable diagnostic snapshot of committed internal state.
func (s *AutoTuneFilter) State() AutoTuneFilterState {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return AutoTuneFilterState{
		AcceptedSamples: s.samplesSeen,
		Bandpass:        s.lastOutput.Bandpass,
		Roc:             s.lastOutput.Roc,
		DominantCycle:   s.lastOutput.DominantCycle,
		MinCorr:         s.lastOutput.MinCorr,
		Filt:            s.lastOutput.Filt,
	}
}

// Metadata describes the five scalar outputs of the indicator.
func (s *AutoTuneFilter) Metadata() core.Metadata {
	return core.BuildMetadata(
		core.AutoTuneFilter,
		s.mnemonic,
		s.description,
		[]core.OutputText{
			{Mnemonic: s.mnemonic, Description: s.description},
			{Mnemonic: s.mnemonicRoc, Description: s.descriptionRoc},
			{Mnemonic: s.mnemonicDC, Description: s.descriptionDC},
			{Mnemonic: s.mnemonicMinCorr, Description: s.descriptionMinCorr},
			{Mnemonic: s.mnemonicFilt, Description: s.descriptionFilt},
		},
	)
}

// TryUpdate feeds the next scalar sample and returns AutoTuneFilterResult or an error on invalid/overflowing input.
func (s *AutoTuneFilter) TryUpdate(sample float64) (AutoTuneFilterResult, error) {
	s.mu.Lock()
	defer s.mu.Unlock()

	if math.IsInf(sample, 0) {
		return AutoTuneFilterResult{}, errors.New("sample must be finite or NaN (missing sample)")
	}
	if math.IsNaN(sample) {
		return unavailableOutput(), nil
	}

	nan := math.NaN()
	barIndex := s.samplesSeen

	var filtInternal float64
	filtOut := nan
	if barIndex >= highpassWarmupBars {
		secondDifference := float64(float64(sample-float64(2.0*s.priceLagOne)) + s.priceLagTwo)
		termZero := float64(s.hpA0 * secondDifference)
		termOne := float64(s.hpC1 * s.filtLagOne)
		termTwo := float64(s.hpC2 * s.filtLagTwo)
		filtInternal = float64(float64(termZero+termOne) - termTwo)
		if !isFiniteFloat(filtInternal) {
			return AutoTuneFilterResult{}, errors.New("highpass arithmetic must remain finite")
		}
		filtOut = filtInternal
	}

	minCorrOut := nan
	dcOut := nan
	dcNext := s.dcPrevious

	windowSize := s.params.Window
	ringSize := s.ringSize
	filtHead := s.filtHead

	if barIndex >= 2*windowSize-1 {
		windowFloat := float64(windowSize)
		for lag := 1; lag <= windowSize; lag++ {
			sumX := 0.0
			sumY := 0.0
			sumXX := 0.0
			sumXY := 0.0
			sumYY := 0.0
			for sampleOffset := range windowSize {
				var currentFilt float64
				if sampleOffset == 0 {
					currentFilt = filtInternal
				} else {
					currentFilt = s.filtRing[(filtHead+ringSize-sampleOffset)%ringSize]
				}
				laggedOffset := lag + sampleOffset
				laggedFilt := s.filtRing[(filtHead+ringSize-laggedOffset)%ringSize]
				sumX = float64(sumX + currentFilt)
				sumY = float64(sumY + laggedFilt)
				sumXX = float64(sumXX + float64(currentFilt*currentFilt))
				sumXY = float64(sumXY + float64(currentFilt*laggedFilt))
				sumYY = float64(sumYY + float64(laggedFilt*laggedFilt))
			}
			denomX := float64(float64(windowFloat*sumXX) - float64(sumX*sumX))
			denomY := float64(float64(windowFloat*sumYY) - float64(sumY*sumY))
			if denomX > 0.0 && denomY > 0.0 {
				numerator := float64(float64(windowFloat*sumXY) - float64(sumX*sumY))
				s.correlations[lag] = float64(numerator / math.Sqrt(float64(denomX*denomY)))
			} else {
				s.correlations[lag] = 0.0
			}
		}

		minCorrValue := 1.0
		dcRaw := s.dcPrevious
		for lag := 1; lag <= windowSize; lag++ {
			if s.correlations[lag] < minCorrValue {
				minCorrValue = s.correlations[lag]
				dcRaw = float64(2.0 * float64(lag))
			}
		}

		previousDC := s.dcPrevious
		if dcRaw > float64(previousDC+maxDcStep) {
			dcRaw = float64(previousDC + maxDcStep)
		}
		if dcRaw < float64(previousDC-maxDcStep) {
			dcRaw = float64(previousDC - maxDcStep)
		}
		dcNext = dcRaw
		dcOut = dcRaw
		minCorrOut = minCorrValue
	}

	bpOut := nan
	if barIndex >= bandpassWarmupBars && !math.IsNaN(dcOut) {
		if dcOut <= 0.0 {
			bpOut = 0.0
		} else {
			piValue := float64(math.Pi)
			bpL1 := math.Cos(float64(float64(2.0*piValue) / dcOut))
			bpG1 := math.Cos(float64(float64(float64(s.params.Bandwidth*2.0)*piValue) / dcOut))
			if bpG1 > 0.0 {
				radicand := float64(float64(1.0/float64(bpG1*bpG1)) - 1.0)
				if radicand < 0.0 {
					radicand = 0.0
				}
				bpS1 := float64(float64(1.0/bpG1) - math.Sqrt(radicand))
				bpA0 := float64(0.5 * float64(1.0-bpS1))
				bpA1 := float64(bpL1 * float64(1.0+bpS1))
				bpA2 := -bpS1
				diffTwo := float64(sample - s.priceLagTwo)
				bpTermZero := float64(bpA0 * diffTwo)
				bpTermOne := float64(bpA1 * s.bpLagOne)
				bpTermTwo := float64(bpA2 * s.bpLagTwo)
				bpOut = float64(float64(bpTermZero+bpTermOne) + bpTermTwo)
				if !isFiniteFloat(bpOut) {
					return AutoTuneFilterResult{}, errors.New("bandpass arithmetic must remain finite")
				}
			}
		}
	}

	bpInternal := 0.0
	if !math.IsNaN(bpOut) {
		bpInternal = bpOut
	}
	rocOut := nan
	if barIndex >= 2 && !math.IsNaN(bpOut) {
		rocOut = float64(bpInternal - s.bpLagTwo)
	}

	s.filtRing[filtHead] = filtInternal
	s.filtHead = (filtHead + 1) % ringSize
	s.priceLagTwo = s.priceLagOne
	s.priceLagOne = sample
	s.filtLagTwo = s.filtLagOne
	s.filtLagOne = filtInternal
	s.bpLagTwo = s.bpLagOne
	s.bpLagOne = bpInternal
	s.dcPrevious = dcNext
	s.samplesSeen = barIndex + 1

	computed := AutoTuneFilterResult{
		Bandpass:      bpOut,
		Roc:           rocOut,
		DominantCycle: dcOut,
		MinCorr:       minCorrOut,
		Filt:          filtOut,
	}
	s.lastOutput = computed
	return computed, nil
}

// Update feeds the next scalar sample and returns AutoTuneFilterResult, panicking on non-NaN invalid/overflowing input.
func (s *AutoTuneFilter) Update(sample float64) AutoTuneFilterResult {
	computed, err := s.TryUpdate(sample)
	if err != nil {
		panic(err)
	}
	return computed
}

func wrapEntity(timestamp time.Time, computed AutoTuneFilterResult) core.Output {
	return core.Output{
		entities.Scalar{Time: timestamp, Value: computed.Bandpass},
		entities.Scalar{Time: timestamp, Value: computed.Roc},
		entities.Scalar{Time: timestamp, Value: computed.DominantCycle},
		entities.Scalar{Time: timestamp, Value: computed.MinCorr},
		entities.Scalar{Time: timestamp, Value: computed.Filt},
	}
}

// UpdateScalar updates the indicator given the next scalar sample.
func (s *AutoTuneFilter) UpdateScalar(sample *entities.Scalar) core.Output {
	return wrapEntity(sample.Time, s.Update(sample.Value))
}

// UpdateBar updates the indicator given the next bar sample.
func (s *AutoTuneFilter) UpdateBar(sample *entities.Bar) core.Output {
	return wrapEntity(sample.Time, s.Update(s.barFunc(sample)))
}

// UpdateQuote updates the indicator given the next quote sample.
func (s *AutoTuneFilter) UpdateQuote(sample *entities.Quote) core.Output {
	return wrapEntity(sample.Time, s.Update(s.quoteFunc(sample)))
}

// UpdateTrade updates the indicator given the next trade sample.
func (s *AutoTuneFilter) UpdateTrade(sample *entities.Trade) core.Output {
	return wrapEntity(sample.Time, s.Update(s.tradeFunc(sample)))
}
