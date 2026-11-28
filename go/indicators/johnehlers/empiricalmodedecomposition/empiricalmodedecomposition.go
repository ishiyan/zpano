// Package empiricalmodedecomposition implements John F. Ehlers and Ric Way's
// Empirical Mode Decomposition indicator (TASC March 2010).
package empiricalmodedecomposition

import (
	"errors"
	"fmt"
	"math"
	"sync"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
)

const peakAverageLength = 50

// DecompositionOutput holds the five scalar outputs emitted per sample by EmpiricalModeDecomposition.
type DecompositionOutput struct {
	Trend                 float64
	AveragePeak           float64
	FractionAveragePeak   float64
	AverageValley         float64
	FractionAverageValley float64
}

// DecompositionState holds an immutable diagnostic snapshot of committed internal EMD state.
type DecompositionState struct {
	AcceptedSamples int
	BandPass        float64
	Peak            float64
	Valley          float64
}

// EmpiricalModeDecomposition implements Ehlers and Way's causal Empirical Mode Decomposition indicator.
type EmpiricalModeDecomposition struct {
	mu                               sync.RWMutex
	params                           Params
	mnemonic                         string
	description                      string
	mnemonicAveragePeak              string
	descriptionAveragePeak           string
	mnemonicFractionAveragePeak      string
	descriptionFractionAveragePeak   string
	mnemonicAverageValley            string
	descriptionAverageValley         string
	mnemonicFractionAverageValley    string
	descriptionFractionAverageValley string
	trendLength                      int
	primeCount                       int
	beta                             float64
	gamma                            float64
	alpha                            float64
	gain                             float64
	feedback                         float64
	samplesSeen                      int
	pricePrevious                    float64
	priceOlder                       float64
	bpPrevious                       float64
	bpOlder                          float64
	peak                             float64
	valley                           float64
	bpRing                           []float64
	bpHead                           int
	peakRing                         [peakAverageLength]float64
	peakHead                         int
	valleyRing                       [peakAverageLength]float64
	valleyHead                       int
	lastOutput                       DecompositionOutput
	barFunc                          entities.BarFunc
	quoteFunc                        entities.QuoteFunc
	tradeFunc                        entities.TradeFunc
}

func isFiniteFloat(number float64) bool {
	return !math.IsNaN(number) && !math.IsInf(number, 0)
}

func unavailableOutput() DecompositionOutput {
	nan := math.NaN()
	return DecompositionOutput{
		Trend:                 nan,
		AveragePeak:           nan,
		FractionAveragePeak:   nan,
		AverageValley:         nan,
		FractionAverageValley: nan,
	}
}

func windowAverage(newestValue float64, ring []float64, head int, length int, prospectiveCount int) (float64, error) {
	if prospectiveCount < length {
		return math.NaN(), nil
	}
	total := 0.0
	total = float64(total + newestValue)
	cursor := head
	for step := 1; step < length; step++ {
		if cursor == 0 {
			cursor = length - 1
		} else {
			cursor--
		}
		total = float64(total + ring[cursor])
	}
	if !isFiniteFloat(total) {
		return 0.0, errors.New("moving-average arithmetic overflowed")
	}
	return float64(total / float64(length)), nil
}

// NewEmpiricalModeDecompositionDefault returns an instance created with Ehlers and Way's complete EMD defaults.
func NewEmpiricalModeDecompositionDefault() (*EmpiricalModeDecomposition, error) {
	return NewEmpiricalModeDecompositionParams(DefaultParams())
}

// NewEmpiricalModeDecomposition aliases [NewEmpiricalModeDecompositionParams].
func NewEmpiricalModeDecomposition(p *Params) (*EmpiricalModeDecomposition, error) {
	return NewEmpiricalModeDecompositionParams(p)
}

// NewEmpiricalModeDecompositionParams returns an instance created with the supplied parameters.
func NewEmpiricalModeDecompositionParams(p *Params) (*EmpiricalModeDecomposition, error) {
	const invalid = "invalid empirical mode decomposition parameters"

	source := DefaultParams()
	if p != nil {
		copied := *p
		source = &copied
	}

	if source.Period < 3 {
		return nil, fmt.Errorf("%s: period must be an integer >= 3", invalid)
	}
	if !isFiniteFloat(source.Delta) || !(source.Delta > 0.0 && source.Delta < float64(source.Period)/8.0) {
		return nil, fmt.Errorf("%s: delta must satisfy 0 < delta < period/8", invalid)
	}
	if !isFiniteFloat(source.Fraction) || !(source.Fraction >= 0.0 && source.Fraction <= 1.0) {
		return nil, fmt.Errorf("%s: fraction must satisfy 0 <= fraction <= 1", invalid)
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

	periodFloat := float64(source.Period)
	beta := math.Cos(float64(2.0*math.Pi) / periodFloat)
	gamma := 1.0 / math.Cos(float64(float64(4.0*math.Pi)*source.Delta)/periodFloat)
	alpha := gamma - math.Sqrt(float64(gamma*gamma)-1.0)
	if !(alpha > 0.0 && alpha < 1.0) {
		return nil, fmt.Errorf("%s: delta must yield a representably stable coefficient", invalid)
	}

	trendLength := 2 * source.Period
	primeCount := max(trendLength, peakAverageLength)

	mnemonicValue := source.Mnemonic()
	mnemonicAvgPeak := source.AveragePeakMnemonic()
	mnemonicFracPeak := source.FractionAveragePeakMnemonic()
	mnemonicAvgValley := source.AverageValleyMnemonic()
	mnemonicFracValley := source.FractionAverageValleyMnemonic()

	instance := &EmpiricalModeDecomposition{
		params:                           *source,
		mnemonic:                         mnemonicValue,
		description:                      "Empirical Mode Decomposition " + mnemonicValue,
		mnemonicAveragePeak:              mnemonicAvgPeak,
		descriptionAveragePeak:           "Empirical Mode Decomposition average peak " + mnemonicAvgPeak,
		mnemonicFractionAveragePeak:      mnemonicFracPeak,
		descriptionFractionAveragePeak:   "Empirical Mode Decomposition fraction average peak " + mnemonicFracPeak,
		mnemonicAverageValley:            mnemonicAvgValley,
		descriptionAverageValley:         "Empirical Mode Decomposition average valley " + mnemonicAvgValley,
		mnemonicFractionAverageValley:    mnemonicFracValley,
		descriptionFractionAverageValley: "Empirical Mode Decomposition fraction average valley " + mnemonicFracValley,
		trendLength:                      trendLength,
		primeCount:                       primeCount,
		beta:                             beta,
		gamma:                            gamma,
		alpha:                            alpha,
		gain:                             float64(0.5 * (1.0 - alpha)),
		feedback:                         float64(beta * (1.0 + alpha)),
		bpRing:                           make([]float64, trendLength),
		barFunc:                          barFunc,
		quoteFunc:                        quoteFunc,
		tradeFunc:                        tradeFunc,
	}
	instance.Reset()
	return instance, nil
}

// Reset clears all streaming bandpass, extremum, and moving-average window state while preserving parameters.
func (s *EmpiricalModeDecomposition) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()

	s.samplesSeen = 0
	s.pricePrevious = 0.0
	s.priceOlder = 0.0
	s.bpPrevious = 0.0
	s.bpOlder = 0.0
	s.peak = 0.0
	s.valley = 0.0
	clear(s.bpRing)
	s.bpHead = 0
	clear(s.peakRing[:])
	s.peakHead = 0
	clear(s.valleyRing[:])
	s.valleyHead = 0
	s.lastOutput = unavailableOutput()
}

// Parameters returns a copy of the configured parameters.
func (s *EmpiricalModeDecomposition) Parameters() Params {
	return s.params
}

// Period returns the configured nominal center cycle period.
func (s *EmpiricalModeDecomposition) Period() int {
	return s.params.Period
}

// Delta returns the configured fractional half-bandwidth.
func (s *EmpiricalModeDecomposition) Delta() float64 {
	return s.params.Delta
}

// Fraction returns the configured mode-threshold scaling factor.
func (s *EmpiricalModeDecomposition) Fraction() float64 {
	return s.params.Fraction
}

// WarmupBars returns the number of initial samples before all five outputs can be finite.
func (s *EmpiricalModeDecomposition) WarmupBars() int {
	return s.primeCount - 1
}

// SamplesSeen returns the number of accepted finite samples processed so far.
func (s *EmpiricalModeDecomposition) SamplesSeen() int {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.samplesSeen
}

// IsPrimed indicates whether all five outputs have completed warmup.
func (s *EmpiricalModeDecomposition) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.samplesSeen >= s.primeCount
}

// Trend returns the latest published trend output (or NaN before priming).
func (s *EmpiricalModeDecomposition) Trend() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.lastOutput.Trend
}

// AveragePeak returns the latest published average-peak output (or NaN before priming).
func (s *EmpiricalModeDecomposition) AveragePeak() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.lastOutput.AveragePeak
}

// FractionAveragePeak returns the latest published fraction-average-peak output (or NaN before priming).
func (s *EmpiricalModeDecomposition) FractionAveragePeak() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.lastOutput.FractionAveragePeak
}

// AverageValley returns the latest published average-valley output (or NaN before priming).
func (s *EmpiricalModeDecomposition) AverageValley() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.lastOutput.AverageValley
}

// FractionAverageValley returns the latest published fraction-average-valley output (or NaN before priming).
func (s *EmpiricalModeDecomposition) FractionAverageValley() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.lastOutput.FractionAverageValley
}

// LastOutput returns the latest published DecompositionOutput struct.
func (s *EmpiricalModeDecomposition) LastOutput() DecompositionOutput {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.lastOutput
}

// State returns an immutable diagnostic snapshot of committed internal state.
func (s *EmpiricalModeDecomposition) State() DecompositionState {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return DecompositionState{
		AcceptedSamples: s.samplesSeen,
		BandPass:        s.bpPrevious,
		Peak:            s.peak,
		Valley:          s.valley,
	}
}

// Metadata describes the output data of the indicator.
func (s *EmpiricalModeDecomposition) Metadata() core.Metadata {
	return core.BuildMetadata(
		core.EmpiricalModeDecomposition,
		s.mnemonic,
		s.description,
		[]core.OutputText{
			{Mnemonic: s.mnemonic, Description: s.description},
			{Mnemonic: s.mnemonicAveragePeak, Description: s.descriptionAveragePeak},
			{Mnemonic: s.mnemonicFractionAveragePeak, Description: s.descriptionFractionAveragePeak},
			{Mnemonic: s.mnemonicAverageValley, Description: s.descriptionAverageValley},
			{Mnemonic: s.mnemonicFractionAverageValley, Description: s.descriptionFractionAverageValley},
		},
	)
}

// TryUpdate feeds the next scalar sample and returns DecompositionOutput or an error on invalid/overflowing input.
func (s *EmpiricalModeDecomposition) TryUpdate(sample float64) (DecompositionOutput, error) {
	s.mu.Lock()
	defer s.mu.Unlock()

	if math.IsInf(sample, 0) {
		return DecompositionOutput{}, errors.New("input must be finite or NaN (missing sample)")
	}
	if math.IsNaN(sample) {
		return unavailableOutput(), nil
	}

	nextPeak := s.peak
	nextValley := s.valley
	var bandPass float64
	if s.samplesSeen < 2 {
		bandPass = 0.0
	} else {
		gainTerm := float64(s.gain * float64(sample-s.priceOlder))
		feedbackTerm := float64(s.feedback * s.bpPrevious)
		poleTerm := float64(s.alpha * s.bpOlder)
		bandPass = float64(gainTerm+feedbackTerm) - poleTerm
		if !isFiniteFloat(bandPass) {
			return DecompositionOutput{}, errors.New("bandpass arithmetic overflowed")
		}
		if s.bpPrevious > bandPass && s.bpPrevious > s.bpOlder {
			nextPeak = s.bpPrevious
		}
		if s.bpPrevious < bandPass && s.bpPrevious < s.bpOlder {
			nextValley = s.bpPrevious
		}
	}

	prospectiveCount := s.samplesSeen + 1
	trend, err := windowAverage(bandPass, s.bpRing, s.bpHead, s.trendLength, prospectiveCount)
	if err != nil {
		return DecompositionOutput{}, err
	}
	averagePeak, err := windowAverage(nextPeak, s.peakRing[:], s.peakHead, peakAverageLength, prospectiveCount)
	if err != nil {
		return DecompositionOutput{}, err
	}
	averageValley, err := windowAverage(nextValley, s.valleyRing[:], s.valleyHead, peakAverageLength, prospectiveCount)
	if err != nil {
		return DecompositionOutput{}, err
	}

	computed := DecompositionOutput{
		Trend:                 trend,
		AveragePeak:           averagePeak,
		FractionAveragePeak:   float64(s.params.Fraction * averagePeak),
		AverageValley:         averageValley,
		FractionAverageValley: float64(s.params.Fraction * averageValley),
	}

	s.priceOlder = s.pricePrevious
	s.pricePrevious = sample
	s.bpOlder = s.bpPrevious
	s.bpPrevious = bandPass
	s.peak = nextPeak
	s.valley = nextValley
	s.bpRing[s.bpHead] = bandPass
	if s.bpHead+1 == s.trendLength {
		s.bpHead = 0
	} else {
		s.bpHead++
	}
	s.peakRing[s.peakHead] = nextPeak
	if s.peakHead+1 == peakAverageLength {
		s.peakHead = 0
	} else {
		s.peakHead++
	}
	s.valleyRing[s.valleyHead] = nextValley
	if s.valleyHead+1 == peakAverageLength {
		s.valleyHead = 0
	} else {
		s.valleyHead++
	}
	s.samplesSeen = prospectiveCount
	s.lastOutput = computed
	return computed, nil
}

// Update feeds the next sample and returns DecompositionOutput, panicking on non-NaN invalid/overflowing input.
func (s *EmpiricalModeDecomposition) Update(sample float64) DecompositionOutput {
	computed, err := s.TryUpdate(sample)
	if err != nil {
		panic(err)
	}
	return computed
}

func wrapEntity(timestamp time.Time, computed DecompositionOutput) core.Output {
	return core.Output{
		entities.Scalar{Time: timestamp, Value: computed.Trend},
		entities.Scalar{Time: timestamp, Value: computed.AveragePeak},
		entities.Scalar{Time: timestamp, Value: computed.FractionAveragePeak},
		entities.Scalar{Time: timestamp, Value: computed.AverageValley},
		entities.Scalar{Time: timestamp, Value: computed.FractionAverageValley},
	}
}

// UpdateScalar updates the indicator given the next scalar sample.
func (s *EmpiricalModeDecomposition) UpdateScalar(sample *entities.Scalar) core.Output {
	return wrapEntity(sample.Time, s.Update(sample.Value))
}

// UpdateBar updates the indicator given the next bar sample.
func (s *EmpiricalModeDecomposition) UpdateBar(sample *entities.Bar) core.Output {
	return wrapEntity(sample.Time, s.Update(s.barFunc(sample)))
}

// UpdateQuote updates the indicator given the next quote sample.
func (s *EmpiricalModeDecomposition) UpdateQuote(sample *entities.Quote) core.Output {
	return wrapEntity(sample.Time, s.Update(s.quoteFunc(sample)))
}

// UpdateTrade updates the indicator given the next trade sample.
func (s *EmpiricalModeDecomposition) UpdateTrade(sample *entities.Trade) core.Output {
	return wrapEntity(sample.Time, s.Update(s.tradeFunc(sample)))
}
