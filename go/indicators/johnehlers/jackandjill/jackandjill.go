package jackandjill

import (
	"errors"
	"fmt"
	"math"
	"sync"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
	"zpano/indicators/core/outputs"
)

const (
	minPeriod0           = 2.0
	minRmsLength         = 1
	rocCeiling           = 2.0
	periodFeedbackWeight = 0.5
)

var (
	sqrtTwo     = math.Sqrt(2.0)
	omegaFactor = float64(sqrtTwo * math.Pi)
)

func isFiniteFloat(number float64) bool {
	return !math.IsNaN(number) && !math.IsInf(number, 0)
}

func superSmootherCoefficients(period float64) (float64, float64, float64) {
	omega := float64(omegaFactor / period)
	poleRadius := math.Exp(-omega)
	coeffC1 := 0.0
	if poleRadius != 0.0 {
		coeffC1 = float64(float64(2.0*poleRadius) * math.Cos(omega))
	}
	coeffC2 := float64(poleRadius * poleRadius)
	coeffA0 := float64(float64(float64(1.0-coeffC1)+coeffC2) / 2.0)
	return coeffA0, coeffC1, coeffC2
}

type superSmoother struct {
	initialPeriod   float64
	cachedPeriod    float64
	coeffA0         float64
	coeffC1         float64
	coeffC2         float64
	validBars       int
	previousInput   float64
	previousOutput1 float64
	previousOutput2 float64
}

func newSuperSmoother(initialPeriod float64) superSmoother {
	var smoother superSmoother
	smoother.initialPeriod = initialPeriod
	smoother.reset()
	return smoother
}

func (sm *superSmoother) reset() {
	sm.cachedPeriod = sm.initialPeriod
	sm.coeffA0, sm.coeffC1, sm.coeffC2 = superSmootherCoefficients(sm.initialPeriod)
	sm.validBars = 0
	sm.previousInput = 0.0
	sm.previousOutput1 = 0.0
	sm.previousOutput2 = 0.0
}

func (sm *superSmoother) preview(price, period float64) (float64, float64, float64, float64, float64) {
	nextBars := sm.validBars + 1
	nextPeriod := sm.cachedPeriod
	nextA0 := sm.coeffA0
	nextC1 := sm.coeffC1
	nextC2 := sm.coeffC2

	var output float64
	if nextBars < 4 {
		output = price
	} else {
		if period != nextPeriod {
			nextPeriod = period
			nextA0, nextC1, nextC2 = superSmootherCoefficients(period)
		}
		inputSum := float64(price + sm.previousInput)
		term0 := float64(nextA0 * inputSum)
		term1 := float64(nextC1 * sm.previousOutput1)
		term2 := float64(nextC2 * sm.previousOutput2)
		output = float64(float64(term0+term1) - term2)
	}

	return output, nextPeriod, nextA0, nextC1, nextC2
}

func (sm *superSmoother) commit(price, output, cachedPeriod, coeffA0, coeffC1, coeffC2 float64) {
	sm.validBars++
	sm.cachedPeriod = cachedPeriod
	sm.coeffA0 = coeffA0
	sm.coeffC1 = coeffC1
	sm.coeffC2 = coeffC2
	sm.previousInput = price
	sm.previousOutput2 = sm.previousOutput1
	sm.previousOutput1 = output
}

// JackAndJillResult holds the three scalar outputs produced on a single sample.
type JackAndJillResult struct {
	Jack float64
	Jill float64
	Osc  float64
}

// JackAndJillState holds an immutable diagnostic snapshot of committed internal state.
type JackAndJillState struct {
	AcceptedSamples int
	DiffCount       int
	JackPeriod      float64
	JillPeriod      float64
	JackRms         float64
	JillRms         float64
	JackRoc         float64
	JillRoc         float64
}

func unavailableOutput() JackAndJillResult {
	nan := math.NaN()
	return JackAndJillResult{
		Jack: nan,
		Jill: nan,
		Osc:  nan,
	}
}

// JackAndJill implements Ehlers' Jack and Jill indicator (JNJ, TASC December 2026).
type JackAndJill struct {
	mu sync.RWMutex

	params Params

	mnemonic        string
	description     string
	mnemonicJill    string
	descriptionJill string
	mnemonicOsc     string
	descriptionOsc  string
	mnemonicBand    string
	descriptionBand string

	barFunc   entities.BarFunc
	quoteFunc entities.QuoteFunc
	tradeFunc entities.TradeFunc

	jackSmoother superSmoother
	jillSmoother superSmoother

	samplesSeen  int
	jackPeriod   float64
	jillPeriod   float64
	jackRms      float64
	jillRms      float64
	jackRoc      float64
	jillRoc      float64
	previousJack float64
	previousJill float64
	hasPrevious  bool
	jackDiffRing []float64
	jillDiffRing []float64
	ringNext     int
	diffCount    int
	lastOutput   JackAndJillResult
}

// NewJackAndJillDefault creates a JackAndJill instance with Ehlers' December 2026 defaults.
func NewJackAndJillDefault() (*JackAndJill, error) {
	return NewJackAndJill(DefaultParams())
}

// NewJackAndJillParams creates a JackAndJill instance from supplied parameters.
func NewJackAndJillParams(params *Params) (*JackAndJill, error) {
	return NewJackAndJill(params)
}

// NewJackAndJill creates a JackAndJill instance using the supplied parameters.
func NewJackAndJill(params *Params) (*JackAndJill, error) {
	const invalid = "invalid jack and jill parameters"

	source := params
	if source == nil {
		source = DefaultParams()
	}

	if !isFiniteFloat(source.Period0) || source.Period0 < minPeriod0 {
		return nil, fmt.Errorf("%s: period0 must be finite and >= 2.0", invalid)
	}
	if source.RmsLength < minRmsLength {
		return nil, fmt.Errorf("%s: rmsLength must be an integer >= 1", invalid)
	}

	barComp := source.BarComponent
	if barComp == 0 {
		barComp = entities.DefaultBarComponent
	}
	quoteComp := source.QuoteComponent
	if quoteComp == 0 {
		quoteComp = entities.DefaultQuoteComponent
	}
	tradeComp := source.TradeComponent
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

	mnemonic := source.Mnemonic()
	mnemonicJill := source.JillMnemonic()
	mnemonicOsc := source.OscMnemonic()
	mnemonicBand := source.BandMnemonic()

	return &JackAndJill{
		params:          *source,
		mnemonic:        mnemonic,
		description:     "Jack and Jill " + mnemonic,
		mnemonicJill:    mnemonicJill,
		descriptionJill: "Jack and Jill contra-adaptive smoother " + mnemonicJill,
		mnemonicOsc:     mnemonicOsc,
		descriptionOsc:  "Jack and Jill oscillator " + mnemonicOsc,
		mnemonicBand:    mnemonicBand,
		descriptionBand: "Jack and Jill band " + mnemonicBand,
		barFunc:         barFunc,
		quoteFunc:       quoteFunc,
		tradeFunc:       tradeFunc,
		jackSmoother:    newSuperSmoother(source.Period0),
		jillSmoother:    newSuperSmoother(source.Period0),
		jackPeriod:      source.Period0,
		jillPeriod:      source.Period0,
		jackDiffRing:    make([]float64, source.RmsLength),
		jillDiffRing:    make([]float64, source.RmsLength),
		lastOutput:      unavailableOutput(),
	}, nil
}

// Reset clears all streaming state while preserving configuration.
func (s *JackAndJill) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()

	s.jackSmoother.reset()
	s.jillSmoother.reset()
	s.samplesSeen = 0
	s.jackPeriod = s.params.Period0
	s.jillPeriod = s.params.Period0
	s.jackRms = 0.0
	s.jillRms = 0.0
	s.jackRoc = 0.0
	s.jillRoc = 0.0
	s.previousJack = 0.0
	s.previousJill = 0.0
	s.hasPrevious = false
	clear(s.jackDiffRing)
	clear(s.jillDiffRing)
	s.ringNext = 0
	s.diffCount = 0
	s.lastOutput = unavailableOutput()
}

// Period0 returns the base critical period in bars.
func (s *JackAndJill) Period0() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.params.Period0
}

// RmsLength returns the rolling RMS window length.
func (s *JackAndJill) RmsLength() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.params.RmsLength
}

// WarmupBars returns the number of leading NaN samples (== RmsLength).
func (s *JackAndJill) WarmupBars() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.params.RmsLength
}

// SamplesSeen returns the count of accepted non-NaN finite samples processed.
func (s *JackAndJill) SamplesSeen() int {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.samplesSeen
}

// JackPeriod returns the critical period scheduled for Jack on the next bar.
func (s *JackAndJill) JackPeriod() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.jackPeriod
}

// JillPeriod returns the critical period scheduled for Jill on the next bar.
func (s *JackAndJill) JillPeriod() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.jillPeriod
}

// JackValue returns the latest published Jack smoother value (or NaN).
func (s *JackAndJill) JackValue() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.lastOutput.Jack
}

// JillValue returns the latest published Jill smoother value (or NaN).
func (s *JackAndJill) JillValue() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.lastOutput.Jill
}

// OscValue returns the latest published Jack - Jill oscillator value (or NaN).
func (s *JackAndJill) OscValue() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.lastOutput.Osc
}

// LastOutput returns the latest published JackAndJillResult tuple.
func (s *JackAndJill) LastOutput() JackAndJillResult {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.lastOutput
}

// IsPrimed indicates whether at least RmsLength 1-bar smoother differences have been collected.
func (s *JackAndJill) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.diffCount >= s.params.RmsLength
}

// State returns an immutable diagnostic snapshot of committed internal state.
func (s *JackAndJill) State() JackAndJillState {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return JackAndJillState{
		AcceptedSamples: s.samplesSeen,
		DiffCount:       s.diffCount,
		JackPeriod:      s.jackPeriod,
		JillPeriod:      s.jillPeriod,
		JackRms:         s.jackRms,
		JillRms:         s.jillRms,
		JackRoc:         s.jackRoc,
		JillRoc:         s.jillRoc,
	}
}

// Metadata describes the output data of the indicator.
func (s *JackAndJill) Metadata() core.Metadata {
	return core.BuildMetadata(
		core.JackAndJill,
		s.mnemonic,
		s.description,
		[]core.OutputText{
			{Mnemonic: s.mnemonic, Description: s.description},
			{Mnemonic: s.mnemonicJill, Description: s.descriptionJill},
			{Mnemonic: s.mnemonicOsc, Description: s.descriptionOsc},
			{Mnemonic: s.mnemonicBand, Description: s.descriptionBand},
		},
	)
}

// TryUpdate feeds the next scalar sample and returns JackAndJillResult or an error without mutating state.
func (s *JackAndJill) TryUpdate(sample float64) (JackAndJillResult, error) {
	s.mu.Lock()
	defer s.mu.Unlock()

	if math.IsInf(sample, 0) {
		return unavailableOutput(), errors.New("sample must be finite or NaN")
	}
	if math.IsNaN(sample) {
		return unavailableOutput(), nil
	}

	jack, jackCached, jackA0, jackC1, jackC2 := s.jackSmoother.preview(sample, s.jackPeriod)
	jill, jillCached, jillA0, jillC1, jillC2 := s.jillSmoother.preview(sample, s.jillPeriod)
	if !isFiniteFloat(jack) || !isFiniteFloat(jill) {
		return unavailableOutput(), errors.New("smoother arithmetic overflowed")
	}

	if !s.hasPrevious {
		s.jackSmoother.commit(sample, jack, jackCached, jackA0, jackC1, jackC2)
		s.jillSmoother.commit(sample, jill, jillCached, jillA0, jillC1, jillC2)
		s.previousJack = jack
		s.previousJill = jill
		s.hasPrevious = true
		s.samplesSeen++
		computed := unavailableOutput()
		s.lastOutput = computed
		return computed, nil
	}

	jackDiff := float64(jack - s.previousJack)
	jillDiff := float64(jill - s.previousJill)
	if !isFiniteFloat(jackDiff) || !isFiniteFloat(jillDiff) {
		return unavailableOutput(), errors.New("difference arithmetic overflowed")
	}

	capacity := s.params.RmsLength
	slot := s.ringNext
	prospectiveDiffCount := s.diffCount
	if prospectiveDiffCount < capacity {
		prospectiveDiffCount++
	}

	if prospectiveDiffCount < capacity {
		s.jackSmoother.commit(sample, jack, jackCached, jackA0, jackC1, jackC2)
		s.jillSmoother.commit(sample, jill, jillCached, jillA0, jillC1, jillC2)
		s.previousJack = jack
		s.previousJill = jill
		s.jackDiffRing[slot] = jackDiff
		s.jillDiffRing[slot] = jillDiff
		s.ringNext = (slot + 1) % capacity
		s.diffCount = prospectiveDiffCount
		s.samplesSeen++
		computed := unavailableOutput()
		s.lastOutput = computed
		return computed, nil
	}

	jackSumSq := float64(0.0 + float64(jackDiff*jackDiff))
	jillSumSq := float64(0.0 + float64(jillDiff*jillDiff))
	for offset := 1; offset < capacity; offset++ {
		ringIndex := (slot + capacity - offset) % capacity
		jackEntry := s.jackDiffRing[ringIndex]
		jillEntry := s.jillDiffRing[ringIndex]
		jackSumSq = float64(jackSumSq + float64(jackEntry*jackEntry))
		jillSumSq = float64(jillSumSq + float64(jillEntry*jillEntry))
	}
	if !isFiniteFloat(jackSumSq) || !isFiniteFloat(jillSumSq) {
		return unavailableOutput(), errors.New("rms sum of squares overflowed")
	}

	nextJackRms := s.jackRms
	if jackSumSq != 0.0 {
		nextJackRms = math.Sqrt(float64(jackSumSq / float64(capacity)))
	}
	nextJillRms := s.jillRms
	if jillSumSq != 0.0 {
		nextJillRms = math.Sqrt(float64(jillSumSq / float64(capacity)))
	}

	nextJackRoc := s.jackRoc
	if nextJackRms != 0.0 {
		nextJackRoc = math.Abs(float64(jackDiff / nextJackRms))
	}
	if nextJackRoc > rocCeiling {
		nextJackRoc = rocCeiling
	}

	nextJillRoc := s.jillRoc
	if nextJillRms != 0.0 {
		nextJillRoc = math.Abs(float64(jillDiff / nextJillRms))
	}
	if nextJillRoc > rocCeiling {
		nextJillRoc = rocCeiling
	}

	jackFactor := float64(1.0 - float64(periodFeedbackWeight*nextJackRoc))
	nextJackPeriod := float64(float64(s.params.Period0*jackFactor) * jackFactor)
	if nextJackPeriod < minPeriod0 {
		nextJackPeriod = minPeriod0
	}

	jillFactor := float64(1.0 + float64(periodFeedbackWeight*nextJillRoc))
	nextJillPeriod := float64(float64(s.params.Period0*jillFactor) * jillFactor)

	osc := float64(jack - jill)
	if !isFiniteFloat(nextJackPeriod) || !isFiniteFloat(nextJillPeriod) || !isFiniteFloat(osc) {
		return unavailableOutput(), errors.New("indicator arithmetic overflowed")
	}

	s.jackSmoother.commit(sample, jack, jackCached, jackA0, jackC1, jackC2)
	s.jillSmoother.commit(sample, jill, jillCached, jillA0, jillC1, jillC2)
	s.previousJack = jack
	s.previousJill = jill
	s.jackDiffRing[slot] = jackDiff
	s.jillDiffRing[slot] = jillDiff
	s.ringNext = (slot + 1) % capacity
	s.diffCount = prospectiveDiffCount
	s.samplesSeen++
	s.jackRms = nextJackRms
	s.jillRms = nextJillRms
	s.jackRoc = nextJackRoc
	s.jillRoc = nextJillRoc
	s.jackPeriod = nextJackPeriod
	s.jillPeriod = nextJillPeriod

	computed := JackAndJillResult{
		Jack: jack,
		Jill: jill,
		Osc:  osc,
	}
	s.lastOutput = computed

	return computed, nil
}

// Update feeds the next scalar sample and returns JackAndJillResult, panicking on non-NaN invalid/overflowing input.
func (s *JackAndJill) Update(sample float64) JackAndJillResult {
	computed, err := s.TryUpdate(sample)
	if err != nil {
		panic(err)
	}
	return computed
}

func wrapEntity(timestamp time.Time, computed JackAndJillResult) core.Output {
	const outputCount = 4
	output := make([]any, outputCount)
	output[0] = entities.Scalar{Time: timestamp, Value: computed.Jack}
	output[1] = entities.Scalar{Time: timestamp, Value: computed.Jill}
	output[2] = entities.Scalar{Time: timestamp, Value: computed.Osc}
	if math.IsNaN(computed.Jack) || math.IsNaN(computed.Jill) {
		output[3] = outputs.NewEmptyBand(timestamp)
	} else {
		output[3] = outputs.NewBand(timestamp, computed.Jack, computed.Jill)
	}
	return output
}

// UpdateScalar updates the indicator given the next scalar sample.
func (s *JackAndJill) UpdateScalar(sample *entities.Scalar) core.Output {
	return wrapEntity(sample.Time, s.Update(sample.Value))
}

// UpdateBar updates the indicator given the next bar sample.
func (s *JackAndJill) UpdateBar(sample *entities.Bar) core.Output {
	return wrapEntity(sample.Time, s.Update(s.barFunc(sample)))
}

// UpdateQuote updates the indicator given the next quote sample.
func (s *JackAndJill) UpdateQuote(sample *entities.Quote) core.Output {
	return wrapEntity(sample.Time, s.Update(s.quoteFunc(sample)))
}

// UpdateTrade updates the indicator given the next trade sample.
func (s *JackAndJill) UpdateTrade(sample *entities.Trade) core.Output {
	return wrapEntity(sample.Time, s.Update(s.tradeFunc(sample)))
}
