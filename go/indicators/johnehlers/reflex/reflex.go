// Package reflex implements John F. Ehlers' Reflex (REFL) indicator
// (TASC February 2020).
package reflex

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

// ReflexState holds an immutable diagnostic snapshot of committed internal Reflex state.
type ReflexState struct {
	Filtered    float64
	Slope       float64
	RawAverage  float64
	MeanSquare  float64
	ReflexValue float64
}

func emptyState() ReflexState {
	nanValue := math.NaN()
	return ReflexState{
		Filtered:    nanValue,
		Slope:       nanValue,
		RawAverage:  nanValue,
		MeanSquare:  0.0,
		ReflexValue: nanValue,
	}
}

// Reflex implements Ehlers' Reflex (REFL) chord-detrended, RMS-normalized oscillator.
type Reflex struct {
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
	stateSnapshot ReflexState
}

// NewReflexDefault creates an instance with Ehlers' February 2020 defaults (Length: 20).
func NewReflexDefault() (*Reflex, error) {
	return NewReflex(DefaultParams())
}

// NewReflexParams creates an instance from supplied parameters.
func NewReflexParams(params *Params) (*Reflex, error) {
	return NewReflex(params)
}

// NewReflex creates an instance using the supplied parameters.
func NewReflex(params *Params) (*Reflex, error) {
	const invalid = "invalid reflex parameters"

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
	description := "Reflex " + mnemonic

	instance := &Reflex{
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
func (r *Reflex) Reset() {
	r.mu.Lock()
	defer r.mu.Unlock()

	clear(r.filterRing)
	r.filterHead = 0
	r.filterCount = 0
	r.primed = false
	r.samplesSeen = 0
	r.previousPrice = 0.0
	r.filt1 = 0.0
	r.filt2 = 0.0
	r.meanSquare = 0.0
	r.lastOutput = 0.0
	r.currentValue = math.NaN()
	r.stateSnapshot = emptyState()
}

// Length returns the configured assumed cycle length in bars.
func (r *Reflex) Length() int {
	r.mu.RLock()
	defer r.mu.RUnlock()

	return r.params.Length
}

// SmoothingPeriod returns the exact fractional half-period (0.5 * Length) of the SuperSmoother stage.
func (r *Reflex) SmoothingPeriod() float64 {
	r.mu.RLock()
	defer r.mu.RUnlock()

	return 0.5 * float64(r.params.Length)
}

// WarmupBars returns the number of leading unprimed observations (Length + 1).
func (r *Reflex) WarmupBars() int {
	r.mu.RLock()
	defer r.mu.RUnlock()

	return r.params.Length + 1
}

// SamplesSeen returns the count of accepted finite observations processed so far.
func (r *Reflex) SamplesSeen() int {
	r.mu.RLock()
	defer r.mu.RUnlock()

	return r.samplesSeen
}

// Value returns the latest published Reflex output (or NaN before priming).
func (r *Reflex) Value() float64 {
	r.mu.RLock()
	defer r.mu.RUnlock()

	return r.currentValue
}

// IsPrimed indicates whether Length + 1 filtered observations have completed the chord window.
func (r *Reflex) IsPrimed() bool {
	r.mu.RLock()
	defer r.mu.RUnlock()

	return r.primed
}

// State returns an immutable diagnostic snapshot of committed internal Reflex state.
func (r *Reflex) State() ReflexState {
	r.mu.RLock()
	defer r.mu.RUnlock()

	return r.stateSnapshot
}

// Metadata describes the output data of the indicator.
func (r *Reflex) Metadata() core.Metadata {
	return core.BuildMetadata(
		core.Reflex,
		r.LineIndicator.Mnemonic,
		r.LineIndicator.Description,
		[]core.OutputText{
			{Mnemonic: r.LineIndicator.Mnemonic, Description: r.LineIndicator.Description},
		},
	)
}

// TryUpdate feeds the next scalar sample and returns the Reflex value or an error on invalid/overflowing input.
func (r *Reflex) TryUpdate(sample float64) (float64, error) {
	r.mu.Lock()
	defer r.mu.Unlock()

	if math.IsInf(sample, 0) {
		return math.NaN(), errors.New("sample must be finite or NaN (missing sample)")
	}
	if math.IsNaN(sample) {
		return math.NaN(), nil
	}

	if r.samplesSeen == 0 {
		r.previousPrice = sample
		r.samplesSeen = 1
		r.currentValue = math.NaN()
		return math.NaN(), nil
	}

	pricePair := sample + r.previousPrice
	filtered := r.c1*pricePair/2.0 + r.c2*r.filt1 + r.c3*r.filt2
	if !isFiniteFloat(pricePair) || !isFiniteFloat(filtered) {
		return math.NaN(), errors.New("SuperSmoother arithmetic must remain finite")
	}

	length := r.params.Length
	realLength := float64(length)
	slope := math.NaN()
	rawAverage := math.NaN()
	meanSquare := r.meanSquare
	publishedValue := math.NaN()
	storedOutput := r.lastOutput
	nowPrimed := r.primed

	if r.filterCount == length {
		oldestIndex := (r.filterHead + 1) % length
		slope = (r.filterRing[oldestIndex] - filtered) / realLength
		total := 0.0
		cursor := r.filterHead
		for count := 1; count <= length; count++ {
			lagFiltered := r.filterRing[cursor]
			total = total + (filtered + float64(count)*slope) - lagFiltered
			if cursor == 0 {
				cursor = length - 1
			} else {
				cursor--
			}
		}
		rawAverage = total / realLength
		meanSquare = 0.04*rawAverage*rawAverage + 0.96*r.meanSquare
		if !isFiniteFloat(slope) || !isFiniteFloat(rawAverage) || !isFiniteFloat(meanSquare) {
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
	if r.filterCount > 0 {
		nextHead = (r.filterHead + 1) % length
	}
	nextCount := r.filterCount
	if nextCount < length {
		nextCount++
	}

	r.filterRing[nextHead] = filtered
	r.filterHead = nextHead
	r.filterCount = nextCount
	r.primed = nowPrimed
	r.previousPrice = sample
	r.samplesSeen++
	r.filt2 = r.filt1
	r.filt1 = filtered
	r.meanSquare = meanSquare
	r.lastOutput = storedOutput
	r.currentValue = publishedValue
	r.stateSnapshot = ReflexState{
		Filtered:    filtered,
		Slope:       slope,
		RawAverage:  rawAverage,
		MeanSquare:  meanSquare,
		ReflexValue: publishedValue,
	}

	return publishedValue, nil
}

// Update feeds the next scalar sample and returns the Reflex value, panicking on non-NaN invalid/overflowing input.
func (r *Reflex) Update(sample float64) float64 {
	computed, err := r.TryUpdate(sample)
	if err != nil {
		panic(err)
	}
	return computed
}
