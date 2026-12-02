// Package autocorrelationreversals implements John F. Ehlers' 2013
// Autocorrelation Reversals indicator ("Cycle Analytics for Traders",
// Wiley 2013, Code Listing 8-4).
package autocorrelationreversals

import (
	"errors"
	"fmt"
	"math"
	"slices"
	"sync"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
)

const (
	twoPi            = 2.0 * math.Pi
	sqrtTwo          = math.Sqrt2
	bookHighpassBars = 48.0
	maxHistoryLength = 1_000_000
)

// AutoCorrelationReversalsResult holds the binary reversal pulse and strict crossing count.
type AutoCorrelationReversalsResult struct {
	Reversal    float64
	SignChanges float64
}

// AutoCorrelationReversalsState holds an immutable diagnostic snapshot of committed internal state.
type AutoCorrelationReversalsState struct {
	HighPass             float64
	Filtered             float64
	Correlations         []float64
	PreviousCorrelations []float64
	SignChanges          int
	Reversal             float64
}

type roofFilter struct {
	hp0 float64
	hp1 float64
	hp2 float64
	ss1 float64
	ss2 float64
	ss3 float64
	x1  float64
	x2  float64
	h1  float64
	h2  float64
	f1  float64
	f2  float64
}

func isFiniteFloat(number float64) bool {
	return !math.IsNaN(number) && !math.IsInf(number, 0)
}

func unavailableOutput() AutoCorrelationReversalsResult {
	return AutoCorrelationReversalsResult{
		Reversal:    math.NaN(),
		SignChanges: math.NaN(),
	}
}

func newRoofFilter(highpassPeriod, smoothingPeriod float64) (roofFilter, error) {
	if !isFiniteFloat(highpassPeriod) || highpassPeriod < 5.0 {
		return roofFilter{}, errors.New("highpassPeriod must be a finite real >= 5.0")
	}
	if !isFiniteFloat(smoothingPeriod) || smoothingPeriod < 2.0 {
		return roofFilter{}, errors.New("smoothingPeriod must be a finite real >= 2.0")
	}

	angle := twoPi / (sqrtTwo * highpassPeriod)
	cosine := math.Cos(angle)
	alpha := (cosine + math.Sin(angle) - 1.0) / cosine
	pole := 1.0 - alpha
	attenuation := math.Exp(-sqrtTwo * math.Pi / smoothingPeriod)
	hp0 := (1.0 - alpha/2.0) * (1.0 - alpha/2.0)
	hp1 := 2.0 * pole
	hp2 := pole * pole
	ss2 := 2.0 * attenuation * math.Cos(sqrtTwo*math.Pi/smoothingPeriod)
	ss3 := -attenuation * attenuation
	ss1 := 1.0 - ss2 - ss3

	if !(pole > 0.0 && pole < 1.0 && attenuation > 0.0 && attenuation < 1.0 && ss1 > 0.0) ||
		!isFiniteFloat(hp0) || !isFiniteFloat(hp1) || !isFiniteFloat(hp2) ||
		!isFiniteFloat(ss1) || !isFiniteFloat(ss2) || !isFiniteFloat(ss3) {
		return roofFilter{}, errors.New("periods must produce finite resolvable stable coefficients")
	}

	return roofFilter{
		hp0: hp0,
		hp1: hp1,
		hp2: hp2,
		ss1: ss1,
		ss2: ss2,
		ss3: ss3,
	}, nil
}

func (r *roofFilter) reset() {
	r.x1 = 0.0
	r.x2 = 0.0
	r.h1 = 0.0
	r.h2 = 0.0
	r.f1 = 0.0
	r.f2 = 0.0
}

func (r *roofFilter) candidate(price float64) (float64, float64, error) {
	high := float64(float64(r.hp0*(price-float64(2.0*r.x1)+r.x2))+float64(r.hp1*r.h1)) - float64(r.hp2*r.h2)
	filtered := float64(float64(r.ss1*(high+r.h1)/2.0)+float64(r.ss2*r.f1)) + float64(r.ss3*r.f2)
	if !isFiniteFloat(high) || !isFiniteFloat(filtered) {
		return 0.0, 0.0, errors.New("roofing arithmetic overflowed")
	}
	return high, filtered, nil
}

func (r *roofFilter) commit(price, high, filtered float64) {
	r.x2 = r.x1
	r.x1 = price
	r.h2 = r.h1
	r.h1 = high
	r.f2 = r.f1
	r.f1 = filtered
}

// AutoCorrelationReversals implements Ehlers' 2013 Autocorrelation Reversals (ACR) indicator.
type AutoCorrelationReversals struct {
	mu                      sync.RWMutex
	params                  Params
	mnemonic                string
	description             string
	mnemonicSignChanges     string
	descriptionSignChanges  string
	effectiveHighpassPeriod float64
	historyLength           int
	activeLagCount          int
	roof                    roofFilter
	samplesSeen             int
	history                 []float64
	correlations            []float64
	previousCorrelations    []float64
	signChanges             int
	reversal                float64
	lastOutput              AutoCorrelationReversalsResult
	barFunc                 entities.BarFunc
	quoteFunc               entities.QuoteFunc
	tradeFunc               entities.TradeFunc
}

// NewAutoCorrelationReversalsDefault returns an instance created with Ehlers' Listing 8-4 defaults.
func NewAutoCorrelationReversalsDefault() (*AutoCorrelationReversals, error) {
	return NewAutoCorrelationReversalsParams(DefaultParams())
}

// NewAutoCorrelationReversals aliases [NewAutoCorrelationReversalsParams].
func NewAutoCorrelationReversals(p *Params) (*AutoCorrelationReversals, error) {
	return NewAutoCorrelationReversalsParams(p)
}

// NewAutoCorrelationReversalsParams returns an instance created with the supplied parameters.
func NewAutoCorrelationReversalsParams(p *Params) (*AutoCorrelationReversals, error) {
	const invalid = "invalid autocorrelation reversals parameters"

	configuration := DefaultParams()
	if p != nil {
		copied := *p
		configuration = &copied
	}

	if configuration.MinLag < 3 {
		return nil, fmt.Errorf("%s: minLag must be >= 3", invalid)
	}
	if configuration.MaxLag < configuration.MinLag {
		return nil, fmt.Errorf("%s: maxLag must be >= minLag", invalid)
	}
	if configuration.AveragingLength < 0 {
		return nil, fmt.Errorf("%s: averagingLength must be >= 0", invalid)
	}
	if !isFiniteFloat(configuration.HighpassPeriod) || configuration.HighpassPeriod < 5.0 {
		return nil, fmt.Errorf("%s: highpassPeriod must be a finite real >= 5.0", invalid)
	}
	if !isFiniteFloat(configuration.SmoothingPeriod) || configuration.SmoothingPeriod < 2.0 {
		return nil, fmt.Errorf("%s: smoothingPeriod must be a finite real >= 2.0", invalid)
	}
	if configuration.SignChangeThreshold < 0 {
		return nil, fmt.Errorf("%s: signChangeThreshold must be >= 0", invalid)
	}
	if !configuration.Source.IsKnown() {
		return nil, fmt.Errorf("%s: source must be 'book' or 'configured-highpass'", invalid)
	}

	windowTail := configuration.AveragingLength
	if windowTail == 0 {
		windowTail = configuration.MaxLag
	}
	historyLength := configuration.MaxLag + windowTail
	if historyLength <= 0 || historyLength > maxHistoryLength {
		return nil, fmt.Errorf("%s: history length exceeds maximum supported limit", invalid)
	}

	effectiveHighpass := configuration.HighpassPeriod
	if configuration.Source == Book {
		effectiveHighpass = bookHighpassBars
	}

	roof, err := newRoofFilter(effectiveHighpass, configuration.SmoothingPeriod)
	if err != nil {
		return nil, fmt.Errorf("%s: %w", invalid, err)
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

	mnemonicValue := configuration.Mnemonic()
	mnemonicSignChanges := configuration.SignChangesMnemonic()

	instance := &AutoCorrelationReversals{
		params:                  *configuration,
		mnemonic:                mnemonicValue,
		description:             "Autocorrelation reversals " + mnemonicValue,
		mnemonicSignChanges:     mnemonicSignChanges,
		descriptionSignChanges:  "Autocorrelation reversals sign changes " + mnemonicSignChanges,
		effectiveHighpassPeriod: effectiveHighpass,
		historyLength:           historyLength,
		activeLagCount:          configuration.MaxLag - configuration.MinLag + 1,
		roof:                    roof,
		barFunc:                 barFunc,
		quoteFunc:               quoteFunc,
		tradeFunc:               tradeFunc,
	}
	instance.resetLocked()
	return instance, nil
}

func (s *AutoCorrelationReversals) resetLocked() {
	s.roof.reset()
	s.samplesSeen = 0
	s.history = make([]float64, s.historyLength)
	s.correlations = make([]float64, s.activeLagCount)
	s.previousCorrelations = make([]float64, s.activeLagCount)
	s.signChanges = 0
	s.reversal = 0.0
	s.lastOutput = unavailableOutput()
}

// Reset clears all internal roofing and correlation histories while preserving configuration.
func (s *AutoCorrelationReversals) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()
	s.resetLocked()
}

// Parameters returns a copy of the configured parameters.
func (s *AutoCorrelationReversals) Parameters() Params {
	return s.params
}

// MinLag returns the first active correlation lag.
func (s *AutoCorrelationReversals) MinLag() int {
	return s.params.MinLag
}

// MaxLag returns the last active correlation lag.
func (s *AutoCorrelationReversals) MaxLag() int {
	return s.params.MaxLag
}

// AveragingLength returns the configured Pearson window length (0 when M = lag).
func (s *AutoCorrelationReversals) AveragingLength() int {
	return s.params.AveragingLength
}

// HighpassPeriod returns the configured roofing high-pass cutoff period.
func (s *AutoCorrelationReversals) HighpassPeriod() float64 {
	return s.params.HighpassPeriod
}

// EffectiveHighpassPeriod returns the effective high-pass cutoff period (48.0 in Book mode).
func (s *AutoCorrelationReversals) EffectiveHighpassPeriod() float64 {
	return s.effectiveHighpassPeriod
}

// SmoothingPeriod returns the configured SuperSmoother cutoff period.
func (s *AutoCorrelationReversals) SmoothingPeriod() float64 {
	return s.params.SmoothingPeriod
}

// SignChangeThreshold returns the configured strict crossing count threshold.
func (s *AutoCorrelationReversals) SignChangeThreshold() int {
	return s.params.SignChangeThreshold
}

// Source returns the configured high-pass cutoff source mode.
func (s *AutoCorrelationReversals) Source() Source {
	return s.params.Source
}

// WarmupBars returns the number of accepted samples masked before the first finite output.
func (s *AutoCorrelationReversals) WarmupBars() int {
	return s.historyLength
}

// SamplesSeen returns the count of accepted finite samples processed since creation or reset.
func (s *AutoCorrelationReversals) SamplesSeen() int {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.samplesSeen
}

// IsPrimed reports whether both current and previous active correlation banks are populated.
func (s *AutoCorrelationReversals) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.samplesSeen > s.historyLength
}

// Output returns a copy of the latest committed output pair.
func (s *AutoCorrelationReversals) Output() AutoCorrelationReversalsResult {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.lastOutput
}

// Reversal returns the latest committed reversal pulse (NaN before warmup completes).
func (s *AutoCorrelationReversals) Reversal() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.lastOutput.Reversal
}

// SignChanges returns the latest committed strict crossing count (NaN before warmup completes).
func (s *AutoCorrelationReversals) SignChanges() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.lastOutput.SignChanges
}

// State returns an immutable diagnostic snapshot of internal roofing and correlation state.
func (s *AutoCorrelationReversals) State() AutoCorrelationReversalsState {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return AutoCorrelationReversalsState{
		HighPass:             s.roof.h1,
		Filtered:             s.roof.f1,
		Correlations:         slices.Clone(s.correlations),
		PreviousCorrelations: slices.Clone(s.previousCorrelations),
		SignChanges:          s.signChanges,
		Reversal:             s.reversal,
	}
}

// Metadata describes the output data of the indicator.
func (s *AutoCorrelationReversals) Metadata() core.Metadata {
	return core.BuildMetadata(
		core.AutoCorrelationReversals,
		s.mnemonic,
		s.description,
		[]core.OutputText{
			{Mnemonic: s.mnemonic, Description: s.description},
			{Mnemonic: s.mnemonicSignChanges, Description: s.descriptionSignChanges},
		},
	)
}

// TryUpdate feeds the next scalar sample and returns the reversal output pair or an error on non-finite/overflowing arithmetic.
func (s *AutoCorrelationReversals) TryUpdate(sample float64) (AutoCorrelationReversalsResult, error) {
	s.mu.Lock()
	defer s.mu.Unlock()

	if math.IsInf(sample, 0) {
		return AutoCorrelationReversalsResult{}, errors.New("price must be finite or NaN (missing)")
	}
	if math.IsNaN(sample) {
		return unavailableOutput(), nil
	}

	high, filtered, err := s.roof.candidate(sample)
	if err != nil {
		return AutoCorrelationReversalsResult{}, err
	}

	nextHistory := make([]float64, s.historyLength)
	nextHistory[0] = filtered
	copy(nextHistory[1:], s.history[:s.historyLength-1])

	previous := slices.Clone(s.correlations)
	correlations := slices.Clone(previous)
	configuredWindow := s.params.AveragingLength
	minLag := s.params.MinLag

	for index := range s.activeLagCount {
		lag := minLag + index
		window := configuredWindow
		if window == 0 {
			window = lag
		}
		windowFloat := float64(window)

		var sumX, sumY, sumXX, sumXY, sumYY float64
		for offset := range window {
			sampleX := nextHistory[offset]
			sampleY := nextHistory[lag+offset]
			sumX += sampleX
			sumY += sampleY
			sumXX += float64(sampleX * sampleX)
			sumXY += float64(sampleX * sampleY)
			sumYY += float64(sampleY * sampleY)
		}

		varX := float64(windowFloat*sumXX) - float64(sumX*sumX)
		varY := float64(windowFloat*sumYY) - float64(sumY*sumY)
		denominator := float64(varX * varY)
		if !isFiniteFloat(sumX) || !isFiniteFloat(sumY) ||
			!isFiniteFloat(sumXX) || !isFiniteFloat(sumXY) || !isFiniteFloat(sumYY) ||
			!isFiniteFloat(denominator) {
			return AutoCorrelationReversalsResult{}, errors.New("Pearson arithmetic overflowed")
		}
		if denominator > 0.0 {
			numerator := float64(windowFloat*sumXY) - float64(sumX*sumY)
			correlations[index] = numerator / math.Sqrt(denominator)
		}
		correlations[index] = float64(0.5 * float64(correlations[index]+1.0))
		if !isFiniteFloat(correlations[index]) {
			return AutoCorrelationReversalsResult{}, errors.New("correlation arithmetic overflowed")
		}
	}

	crossingCount := 0
	for index := range s.activeLagCount {
		currentValue := correlations[index]
		previousValue := previous[index]
		if (currentValue > 0.5 && previousValue < 0.5) || (currentValue < 0.5 && previousValue > 0.5) {
			crossingCount++
		}
	}

	reversal := 0.0
	if crossingCount > s.params.SignChangeThreshold {
		reversal = 1.0
	}

	s.roof.commit(sample, high, filtered)
	s.history = nextHistory
	s.correlations = correlations
	s.previousCorrelations = previous
	s.signChanges = crossingCount
	s.reversal = reversal
	s.samplesSeen++

	computed := unavailableOutput()
	if s.samplesSeen > s.historyLength {
		computed = AutoCorrelationReversalsResult{
			Reversal:    reversal,
			SignChanges: float64(crossingCount),
		}
	}
	s.lastOutput = computed
	return computed, nil
}

// Update feeds the next sample and returns AutoCorrelationReversalsResult, panicking on non-NaN invalid/overflowing input.
func (s *AutoCorrelationReversals) Update(sample float64) AutoCorrelationReversalsResult {
	computed, err := s.TryUpdate(sample)
	if err != nil {
		panic(err)
	}
	return computed
}

func wrapEntity(timestamp time.Time, computed AutoCorrelationReversalsResult) core.Output {
	return core.Output{
		entities.Scalar{Time: timestamp, Value: computed.Reversal},
		entities.Scalar{Time: timestamp, Value: computed.SignChanges},
	}
}

// UpdateScalar updates the indicator given the next scalar sample.
func (s *AutoCorrelationReversals) UpdateScalar(sample *entities.Scalar) core.Output {
	return wrapEntity(sample.Time, s.Update(sample.Value))
}

// UpdateBar updates the indicator given the next bar sample.
func (s *AutoCorrelationReversals) UpdateBar(sample *entities.Bar) core.Output {
	return wrapEntity(sample.Time, s.Update(s.barFunc(sample)))
}

// UpdateQuote updates the indicator given the next quote sample.
func (s *AutoCorrelationReversals) UpdateQuote(sample *entities.Quote) core.Output {
	return wrapEntity(sample.Time, s.Update(s.quoteFunc(sample)))
}

// UpdateTrade updates the indicator given the next trade sample.
func (s *AutoCorrelationReversals) UpdateTrade(sample *entities.Trade) core.Output {
	return wrapEntity(sample.Time, s.Update(s.tradeFunc(sample)))
}
