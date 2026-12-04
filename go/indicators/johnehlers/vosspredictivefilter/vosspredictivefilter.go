// Package vosspredictivefilter implements John F. Ehlers' August 2019
// Voss Predictive Filter indicator ("A Peek Into The Future",
// Technical Analysis of Stocks & Commodities, August 2019).
package vosspredictivefilter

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
	warmupBarsCount = 5
	maxPredictBars  = 1_000_000
)

// VossPredictiveFilterResult holds the two scalar outputs emitted per sample.
type VossPredictiveFilterResult struct {
	Voss     float64
	Bandpass float64
}

// VossPredictiveFilterState holds an immutable snapshot of committed internal state.
type VossPredictiveFilterState struct {
	AcceptedSamples int
	Voss            float64
	Bandpass        float64
}

func isFiniteFloat(number float64) bool {
	return !math.IsNaN(number) && !math.IsInf(number, 0)
}

func unavailableOutput() VossPredictiveFilterResult {
	return VossPredictiveFilterResult{
		Voss:     math.NaN(),
		Bandpass: math.NaN(),
	}
}

// VossPredictiveFilter implements Ehlers' August 2019 Voss Predictive Filter (VOSS) indicator.
type VossPredictiveFilter struct {
	mu                  sync.RWMutex
	params              Params
	mnemonic            string
	description         string
	mnemonicBandpass    string
	descriptionBandpass string
	order               int
	f1                  float64
	g1                  float64
	s1                  float64
	gain                float64
	feedbackWeights     []float64
	vossRing            []float64
	vossHead            int
	samplesSeen         int
	priceLagOne         float64
	priceLagTwo         float64
	filterLagOne        float64
	filterLagTwo        float64
	lastOutput          VossPredictiveFilterResult
	barFunc             entities.BarFunc
	quoteFunc           entities.QuoteFunc
	tradeFunc           entities.TradeFunc
}

// NewVossPredictiveFilterDefault returns an instance created with Ehlers' August 2019 TASC defaults.
func NewVossPredictiveFilterDefault() (*VossPredictiveFilter, error) {
	return NewVossPredictiveFilterParams(DefaultParams())
}

// NewVossPredictiveFilter aliases [NewVossPredictiveFilterParams].
func NewVossPredictiveFilter(p *Params) (*VossPredictiveFilter, error) {
	return NewVossPredictiveFilterParams(p)
}

// NewVossPredictiveFilterParams returns an instance created with the supplied parameters.
func NewVossPredictiveFilterParams(p *Params) (*VossPredictiveFilter, error) {
	const invalid = "invalid voss predictive filter parameters"

	configuration := DefaultParams()
	if p != nil {
		copied := *p
		configuration = &copied
	}

	if configuration.Period < 3 {
		return nil, fmt.Errorf("%s: period must be at least 3", invalid)
	}
	if configuration.Predict < 0 || configuration.Predict > maxPredictBars {
		return nil, fmt.Errorf("%s: predict must be between 0 and %d", invalid, maxPredictBars)
	}

	periodFloat := float64(configuration.Period)
	quarterPeriod := float64(periodFloat / 4.0)
	if !isFiniteFloat(configuration.Bandwidth) || !(configuration.Bandwidth > 0.0 && configuration.Bandwidth < quarterPeriod) {
		return nil, fmt.Errorf("%s: bandwidth must be finite with 0 < bandwidth < period/4", invalid)
	}

	piValue := float64(math.Pi)
	degreesToRadians := float64(piValue / 180.0)
	centerDegrees := float64(360.0 / periodFloat)
	bandwidthDegrees := float64(float64(configuration.Bandwidth*360.0) / periodFloat)
	f1 := math.Cos(float64(centerDegrees * degreesToRadians))
	g1 := math.Cos(float64(bandwidthDegrees * degreesToRadians))
	if !(g1 > 0.0 && g1 < 1.0) {
		return nil, fmt.Errorf("%s: parameters must produce numerically resolvable stable coefficients", invalid)
	}
	radicand := float64(float64(1.0/float64(g1*g1)) - 1.0)
	if !isFiniteFloat(radicand) || radicand < 0.0 {
		return nil, fmt.Errorf("%s: parameters must produce numerically resolvable stable coefficients", invalid)
	}
	s1 := float64(float64(1.0/g1) - math.Sqrt(radicand))
	if !(s1 > 0.0 && s1 < 1.0) || !(f1 > -1.0 && f1 < 1.0) {
		return nil, fmt.Errorf("%s: parameters must produce numerically resolvable stable coefficients", invalid)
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

	order := 3 * configuration.Predict
	orderFloat := float64(order)
	feedbackWeights := make([]float64, order)
	for count := range order {
		feedbackWeights[count] = float64(float64(count)+1.0) / orderFloat
	}
	gain := float64(3.0+orderFloat) / 2.0

	mnemonicValue := configuration.Mnemonic()
	mnemonicBandpass := configuration.BandpassMnemonic()

	instance := &VossPredictiveFilter{
		params:              *configuration,
		mnemonic:            mnemonicValue,
		description:         "Voss predictive filter " + mnemonicValue,
		mnemonicBandpass:    mnemonicBandpass,
		descriptionBandpass: "Voss predictive filter bandpass " + mnemonicBandpass,
		order:               order,
		f1:                  f1,
		g1:                  g1,
		s1:                  s1,
		gain:                gain,
		feedbackWeights:     feedbackWeights,
		barFunc:             barFunc,
		quoteFunc:           quoteFunc,
		tradeFunc:           tradeFunc,
	}
	instance.resetLocked()
	return instance, nil
}

func (s *VossPredictiveFilter) resetLocked() {
	s.vossRing = make([]float64, s.order)
	s.vossHead = 0
	s.samplesSeen = 0
	s.priceLagOne = 0.0
	s.priceLagTwo = 0.0
	s.filterLagOne = 0.0
	s.filterLagTwo = 0.0
	s.lastOutput = unavailableOutput()
}

// Reset restores zero BPF/predictor state, discards price history, and restarts the five-bar warmup.
func (s *VossPredictiveFilter) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()
	s.resetLocked()
}

// Parameters returns a copy of the configured parameters.
func (s *VossPredictiveFilter) Parameters() Params {
	return s.params
}

// Period returns the bandpass center cycle period in bars.
func (s *VossPredictiveFilter) Period() int {
	return s.params.Period
}

// Predict returns the nominal forward prediction horizon in bars.
func (s *VossPredictiveFilter) Predict() int {
	return s.params.Predict
}

// Bandwidth returns the configured fractional bandpass width.
func (s *VossPredictiveFilter) Bandwidth() float64 {
	return s.params.Bandwidth
}

// Order returns the feedback tap count (3 * Predict).
func (s *VossPredictiveFilter) Order() int {
	return s.order
}

// WarmupBars returns the number of accepted setup samples masked before the first finite output.
func (s *VossPredictiveFilter) WarmupBars() int {
	return warmupBarsCount
}

// SamplesSeen returns the count of accepted finite samples processed since creation or reset.
func (s *VossPredictiveFilter) SamplesSeen() int {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.samplesSeen
}

// IsPrimed reports whether the five-bar setup gate has completed (at least six accepted samples).
func (s *VossPredictiveFilter) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.samplesSeen > warmupBarsCount
}

// Output returns a copy of the latest committed output pair.
func (s *VossPredictiveFilter) Output() VossPredictiveFilterResult {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.lastOutput
}

// Voss returns the latest committed Voss predictor output (NaN during warmup).
func (s *VossPredictiveFilter) Voss() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.lastOutput.Voss
}

// Bandpass returns the latest committed bandpass filter output (NaN during warmup).
func (s *VossPredictiveFilter) Bandpass() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.lastOutput.Bandpass
}

// State returns an immutable diagnostic snapshot of committed internal state.
func (s *VossPredictiveFilter) State() VossPredictiveFilterState {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return VossPredictiveFilterState{
		AcceptedSamples: s.samplesSeen,
		Voss:            s.lastOutput.Voss,
		Bandpass:        s.lastOutput.Bandpass,
	}
}

// Metadata describes the two scalar outputs of the indicator.
func (s *VossPredictiveFilter) Metadata() core.Metadata {
	return core.BuildMetadata(
		core.VossPredictiveFilter,
		s.mnemonic,
		s.description,
		[]core.OutputText{
			{Mnemonic: s.mnemonic, Description: s.description},
			{Mnemonic: s.mnemonicBandpass, Description: s.descriptionBandpass},
		},
	)
}

// TryUpdate feeds the next scalar sample and returns VossPredictiveFilterResult or an error on invalid/overflowing input.
func (s *VossPredictiveFilter) TryUpdate(sample float64) (VossPredictiveFilterResult, error) {
	s.mu.Lock()
	defer s.mu.Unlock()

	if math.IsInf(sample, 0) {
		return VossPredictiveFilterResult{}, errors.New("sample must be finite or NaN (missing sample)")
	}
	if math.IsNaN(sample) {
		return unavailableOutput(), nil
	}

	currentBar := s.samplesSeen + 1
	var bandpassValue float64
	if currentBar <= warmupBarsCount {
		bandpassValue = 0.0
	} else {
		difference := float64(sample - s.priceLagTwo)
		termOne := float64(float64(0.5*float64(1.0-s.s1)) * difference)
		termTwo := float64(float64(s.f1*float64(1.0+s.s1)) * s.filterLagOne)
		termThree := float64(s.s1 * s.filterLagTwo)
		bandpassValue = float64(float64(termOne+termTwo) - termThree)
		if !isFiniteFloat(difference) || !isFiniteFloat(bandpassValue) {
			return VossPredictiveFilterResult{}, errors.New("bandpass arithmetic must remain finite")
		}
	}

	sumC := 0.0
	if s.order > 0 {
		head := s.vossHead
		order := s.order
		for count := range order {
			delayed := s.vossRing[(head+count)%order]
			weighted := float64(s.feedbackWeights[count] * delayed)
			sumC = float64(sumC + weighted)
		}
	}

	vossValue := float64(float64(s.gain*bandpassValue) - sumC)
	if !isFiniteFloat(sumC) || !isFiniteFloat(vossValue) {
		return VossPredictiveFilterResult{}, errors.New("predictor arithmetic must remain finite")
	}

	s.priceLagTwo = s.priceLagOne
	s.priceLagOne = sample
	s.filterLagTwo = s.filterLagOne
	s.filterLagOne = bandpassValue
	if s.order > 0 {
		s.vossRing[s.vossHead] = vossValue
		s.vossHead = (s.vossHead + 1) % s.order
	}
	s.samplesSeen = currentBar

	var computed VossPredictiveFilterResult
	if currentBar > warmupBarsCount {
		computed = VossPredictiveFilterResult{
			Voss:     vossValue,
			Bandpass: bandpassValue,
		}
	} else {
		computed = unavailableOutput()
	}
	s.lastOutput = computed
	return computed, nil
}

// Update feeds the next scalar sample and returns VossPredictiveFilterResult, panicking on non-NaN invalid/overflowing input.
func (s *VossPredictiveFilter) Update(sample float64) VossPredictiveFilterResult {
	computed, err := s.TryUpdate(sample)
	if err != nil {
		panic(err)
	}
	return computed
}

func wrapEntity(timestamp time.Time, computed VossPredictiveFilterResult) core.Output {
	return core.Output{
		entities.Scalar{Time: timestamp, Value: computed.Voss},
		entities.Scalar{Time: timestamp, Value: computed.Bandpass},
	}
}

// UpdateScalar updates the indicator given the next scalar sample.
func (s *VossPredictiveFilter) UpdateScalar(sample *entities.Scalar) core.Output {
	return wrapEntity(sample.Time, s.Update(sample.Value))
}

// UpdateBar updates the indicator given the next bar sample.
func (s *VossPredictiveFilter) UpdateBar(sample *entities.Bar) core.Output {
	return wrapEntity(sample.Time, s.Update(s.barFunc(sample)))
}

// UpdateQuote updates the indicator given the next quote sample.
func (s *VossPredictiveFilter) UpdateQuote(sample *entities.Quote) core.Output {
	return wrapEntity(sample.Time, s.Update(s.quoteFunc(sample)))
}

// UpdateTrade updates the indicator given the next trade sample.
func (s *VossPredictiveFilter) UpdateTrade(sample *entities.Trade) core.Output {
	return wrapEntity(sample.Time, s.Update(s.tradeFunc(sample)))
}
