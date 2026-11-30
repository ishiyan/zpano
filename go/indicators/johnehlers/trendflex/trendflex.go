// Package trendflex implements John F. Ehlers' Trendflex (TRFL) indicator
// (TASC February 2020).
package trendflex

import (
	"errors"
	"fmt"
	"math"
	"sync"

	"zpano/entities"
	"zpano/indicators/core"
)

const sqrtTwo = math.Sqrt2

func isFiniteFloat(number float64) bool {
	return !math.IsNaN(number) && !math.IsInf(number, 0)
}

func superSmootherCoefficients(length int) (float64, float64, float64, error) {
	smoothingPeriod := 0.5 * float64(length)
	angle := sqrtTwo * math.Pi / smoothingPeriod
	a1 := math.Exp(-angle)
	b1 := 2.0 * a1 * math.Cos(angle)
	c2 := b1
	c3 := -a1 * a1
	c1 := 1.0 - c2 - c3
	if !(a1 > 0.0 && a1 < 1.0 && c1 > 0.0 && isFiniteFloat(c1) && isFiniteFloat(c2) && isFiniteFloat(c3)) {
		return 0.0, 0.0, 0.0, errors.New("length must produce numerically resolvable stable smoother coefficients")
	}
	return c1, c2, c3, nil
}

// TrendflexState holds an immutable diagnostic snapshot of committed internal Trendflex state.
type TrendflexState struct {
	Filtered       float64
	RawAverage     float64
	MeanSquare     float64
	TrendflexValue float64
}

func emptyState() TrendflexState {
	nanValue := math.NaN()
	return TrendflexState{
		Filtered:       nanValue,
		RawAverage:     nanValue,
		MeanSquare:     0.0,
		TrendflexValue: nanValue,
	}
}

// Trendflex implements Ehlers' Trendflex (TRFL) trend-retaining, RMS-normalized oscillator.
type Trendflex struct {
	mu sync.RWMutex
	core.LineIndicator

	params Params
	c1     float64
	c2     float64
	c3     float64

	filterRing    []float64
	filterHead    int
	filterCount   int
	primed        bool
	samplesSeen   int
	previousPrice float64
	filt1         float64
	filt2         float64
	meanSquare    float64
	lastOutput    float64
	currentValue  float64
	stateSnapshot TrendflexState
}

// NewTrendflexDefault creates an instance with Ehlers' February 2020 defaults (Length: 20).
func NewTrendflexDefault() (*Trendflex, error) {
	return NewTrendflex(DefaultParams())
}

// NewTrendflexParams creates an instance from supplied parameters.
func NewTrendflexParams(params *Params) (*Trendflex, error) {
	return NewTrendflex(params)
}

// NewTrendflex creates an instance using the supplied parameters.
func NewTrendflex(params *Params) (*Trendflex, error) {
	const invalid = "invalid trendflex parameters"

	source := params
	if source == nil {
		return nil, fmt.Errorf("%s: params cannot be nil", invalid)
	}
	if source.Length < 1 {
		return nil, fmt.Errorf("%s: length must be a positive integer", invalid)
	}

	c1, c2, c3, err := superSmootherCoefficients(source.Length)
	if err != nil {
		return nil, fmt.Errorf("%s: %w", invalid, err)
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
	description := "Trendflex " + mnemonic

	instance := &Trendflex{
		params:        *source,
		c1:            c1,
		c2:            c2,
		c3:            c3,
		filterRing:    make([]float64, source.Length),
		currentValue:  math.NaN(),
		stateSnapshot: emptyState(),
	}
	instance.LineIndicator = core.NewLineIndicator(
		mnemonic,
		description,
		barFunc,
		quoteFunc,
		tradeFunc,
		instance.Update,
	)

	return instance, nil
}

// Reset clears all streaming state while preserving configuration and coefficients.
func (t *Trendflex) Reset() {
	t.mu.Lock()
	defer t.mu.Unlock()

	clear(t.filterRing)
	t.filterHead = 0
	t.filterCount = 0
	t.primed = false
	t.samplesSeen = 0
	t.previousPrice = 0.0
	t.filt1 = 0.0
	t.filt2 = 0.0
	t.meanSquare = 0.0
	t.lastOutput = 0.0
	t.currentValue = math.NaN()
	t.stateSnapshot = emptyState()
}

// Length returns the configured assumed cycle length in bars.
func (t *Trendflex) Length() int {
	t.mu.RLock()
	defer t.mu.RUnlock()

	return t.params.Length
}

// SmoothingPeriod returns the exact fractional half-period (0.5 * Length) of the SuperSmoother stage.
func (t *Trendflex) SmoothingPeriod() float64 {
	t.mu.RLock()
	defer t.mu.RUnlock()

	return 0.5 * float64(t.params.Length)
}

// WarmupBars returns the number of leading unprimed observations (Length + 1).
func (t *Trendflex) WarmupBars() int {
	t.mu.RLock()
	defer t.mu.RUnlock()

	return t.params.Length + 1
}

// SamplesSeen returns the count of accepted finite observations processed so far.
func (t *Trendflex) SamplesSeen() int {
	t.mu.RLock()
	defer t.mu.RUnlock()

	return t.samplesSeen
}

// Value returns the latest published Trendflex output (or NaN before priming).
func (t *Trendflex) Value() float64 {
	t.mu.RLock()
	defer t.mu.RUnlock()

	return t.currentValue
}

// IsPrimed indicates whether Length + 1 filtered observations have completed the difference window.
func (t *Trendflex) IsPrimed() bool {
	t.mu.RLock()
	defer t.mu.RUnlock()

	return t.primed
}

// State returns an immutable diagnostic snapshot of committed internal Trendflex state.
func (t *Trendflex) State() TrendflexState {
	t.mu.RLock()
	defer t.mu.RUnlock()

	return t.stateSnapshot
}

// Metadata describes the output data of the indicator.
func (t *Trendflex) Metadata() core.Metadata {
	return core.BuildMetadata(
		core.Trendflex,
		t.LineIndicator.Mnemonic,
		t.LineIndicator.Description,
		[]core.OutputText{
			{Mnemonic: t.LineIndicator.Mnemonic, Description: t.LineIndicator.Description},
		},
	)
}

// TryUpdate feeds the next scalar sample and returns the Trendflex value or an error on invalid/overflowing input.
func (t *Trendflex) TryUpdate(sample float64) (float64, error) {
	t.mu.Lock()
	defer t.mu.Unlock()

	if math.IsInf(sample, 0) {
		return math.NaN(), errors.New("sample must be finite or NaN (missing sample)")
	}
	if math.IsNaN(sample) {
		return math.NaN(), nil
	}

	if t.samplesSeen == 0 {
		t.previousPrice = sample
		t.samplesSeen = 1
		t.currentValue = math.NaN()
		return math.NaN(), nil
	}

	pricePair := sample + t.previousPrice
	filtered := t.c1*pricePair/2.0 + t.c2*t.filt1 + t.c3*t.filt2
	if !isFiniteFloat(pricePair) || !isFiniteFloat(filtered) {
		return math.NaN(), errors.New("SuperSmoother arithmetic must remain finite")
	}

	length := t.params.Length
	realLength := float64(length)
	rawAverage := math.NaN()
	meanSquare := t.meanSquare
	publishedValue := math.NaN()
	storedOutput := t.lastOutput
	nowPrimed := t.primed

	if t.filterCount == length {
		total := 0.0
		cursor := t.filterHead
		for count := 1; count <= length; count++ {
			lagFiltered := t.filterRing[cursor]
			total = total + filtered - lagFiltered
			if cursor == 0 {
				cursor = length - 1
			} else {
				cursor--
			}
		}
		rawAverage = total / realLength
		meanSquare = 0.04*rawAverage*rawAverage + 0.96*t.meanSquare
		if !isFiniteFloat(rawAverage) || !isFiniteFloat(meanSquare) {
			return math.NaN(), errors.New("distance sum and mean square must remain finite")
		}
		if meanSquare != 0.0 {
			storedOutput = rawAverage / math.Sqrt(meanSquare)
		}
		publishedValue = storedOutput
		if !isFiniteFloat(publishedValue) {
			return math.NaN(), errors.New("normalized output must remain finite")
		}
		nowPrimed = true
	}

	nextHead := 0
	if t.filterCount > 0 {
		nextHead = (t.filterHead + 1) % length
	}
	nextCount := t.filterCount
	if nextCount < length {
		nextCount++
	}

	t.filterRing[nextHead] = filtered
	t.filterHead = nextHead
	t.filterCount = nextCount
	t.primed = nowPrimed
	t.previousPrice = sample
	t.samplesSeen++
	t.filt2 = t.filt1
	t.filt1 = filtered
	t.meanSquare = meanSquare
	t.lastOutput = storedOutput
	t.currentValue = publishedValue
	t.stateSnapshot = TrendflexState{
		Filtered:       filtered,
		RawAverage:     rawAverage,
		MeanSquare:     meanSquare,
		TrendflexValue: publishedValue,
	}

	return publishedValue, nil
}

// Update feeds the next scalar sample and returns the Trendflex value, panicking on non-NaN invalid/overflowing input.
func (t *Trendflex) Update(sample float64) float64 {
	computed, err := t.TryUpdate(sample)
	if err != nil {
		panic(err)
	}
	return computed
}
