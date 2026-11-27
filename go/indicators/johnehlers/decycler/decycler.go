// Package decycler implements John F. Ehlers' Decycler indicator
// (Cycle Analytics for Traders, Chapter 4, Listing 4-1).
package decycler

import (
	"errors"
	"fmt"
	"math"
	"sync"

	"zpano/entities"
	"zpano/indicators/core"
)

const (
	twoPi      = 2.0 * math.Pi
	primeCount = 2
	minCutoff  = 5.0
)

func isFiniteFloat(number float64) bool {
	return !math.IsNaN(number) && !math.IsInf(number, 0)
}

func highPassAlpha(angle float64) (float64, error) {
	cosine := math.Cos(angle)
	alphaValue := (cosine + math.Sin(angle) - 1.0) / cosine
	if !(alphaValue > 0.0 && alphaValue < 2.0 && isFiniteFloat(alphaValue)) {
		return 0.0, errors.New("cutoff must yield a resolvable stable high-pass pole")
	}
	return alphaValue, nil
}

// DecyclerState holds an immutable diagnostic snapshot of committed internal Decycler state.
type DecyclerState struct {
	AcceptedSamples int
	PreviousClose   float64
	Value           float64
}

// Decycler implements Ehlers' single-pole Decycler low-pass trend filter (DCCL).
type Decycler struct {
	mu sync.RWMutex
	core.LineIndicator

	params Params
	gain   float64
	pole   float64

	samplesSeen   int
	previousClose float64
	previousValue float64
	currentValue  float64
}

// NewDecyclerDefault creates a Decycler instance with Ehlers' Listing 4-1 defaults.
func NewDecyclerDefault() (*Decycler, error) {
	return NewDecycler(DefaultParams())
}

// NewDecyclerParams creates a Decycler instance from supplied parameters.
func NewDecyclerParams(params *Params) (*Decycler, error) {
	return NewDecycler(params)
}

// NewDecycler creates a Decycler instance using the supplied parameters.
func NewDecycler(params *Params) (*Decycler, error) {
	const invalid = "invalid decycler parameters"

	source := params
	if source == nil {
		source = DefaultParams()
	}

	if !isFiniteFloat(source.Cutoff) || source.Cutoff < minCutoff {
		return nil, fmt.Errorf("%s: cutoff must be a finite real >= 5", invalid)
	}

	alphaValue, err := highPassAlpha(twoPi / source.Cutoff)
	if err != nil {
		return nil, fmt.Errorf("%s: %w", invalid, err)
	}
	gain := alphaValue / 2.0
	pole := 1.0 - alphaValue
	if !(pole > 0.0 && pole < 1.0 && isFiniteFloat(pole)) {
		return nil, fmt.Errorf("%s: cutoff must yield a resolvable stable low-pass pole", invalid)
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
	description := "Decycler " + mnemonic

	instance := &Decycler{
		params:       *source,
		gain:         gain,
		pole:         pole,
		currentValue: math.NaN(),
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
func (d *Decycler) Reset() {
	d.mu.Lock()
	defer d.mu.Unlock()

	d.samplesSeen = 0
	d.previousClose = 0.0
	d.previousValue = 0.0
	d.currentValue = math.NaN()
}

// Cutoff returns the configured cutoff period in bars.
func (d *Decycler) Cutoff() float64 {
	d.mu.RLock()
	defer d.mu.RUnlock()

	return d.params.Cutoff
}

// WarmupBars returns the number of initial unprimed observations (1).
func (d *Decycler) WarmupBars() int {
	d.mu.RLock()
	defer d.mu.RUnlock()

	return primeCount - 1
}

// SamplesSeen returns the number of accepted finite observations processed so far.
func (d *Decycler) SamplesSeen() int {
	d.mu.RLock()
	defer d.mu.RUnlock()

	return d.samplesSeen
}

// Value returns the latest published Decycler output (or NaN before priming).
func (d *Decycler) Value() float64 {
	d.mu.RLock()
	defer d.mu.RUnlock()

	return d.currentValue
}

// IsPrimed indicates whether the indicator has accumulated at least 2 valid observations.
func (d *Decycler) IsPrimed() bool {
	d.mu.RLock()
	defer d.mu.RUnlock()

	return d.samplesSeen >= primeCount
}

// State returns an immutable diagnostic snapshot of committed internal Decycler state.
func (d *Decycler) State() DecyclerState {
	d.mu.RLock()
	defer d.mu.RUnlock()

	return DecyclerState{
		AcceptedSamples: d.samplesSeen,
		PreviousClose:   d.previousClose,
		Value:           d.previousValue,
	}
}

// Metadata describes the output data of the indicator.
func (d *Decycler) Metadata() core.Metadata {
	return core.BuildMetadata(
		core.Decycler,
		d.LineIndicator.Mnemonic,
		d.LineIndicator.Description,
		[]core.OutputText{
			{Mnemonic: d.LineIndicator.Mnemonic, Description: d.LineIndicator.Description},
		},
	)
}

// TryUpdate feeds the next scalar sample and returns the Decycler value or an error on invalid/overflowing input.
func (d *Decycler) TryUpdate(sample float64) (float64, error) {
	d.mu.Lock()
	defer d.mu.Unlock()

	if math.IsInf(sample, 0) {
		return math.NaN(), errors.New("input must be finite or NaN (missing sample)")
	}
	if math.IsNaN(sample) {
		return math.NaN(), nil
	}

	candidate := d.gain*(sample+d.previousClose) + d.pole*d.previousValue
	if !isFiniteFloat(candidate) {
		return math.NaN(), errors.New("indicator arithmetic overflowed")
	}

	d.previousClose = sample
	d.previousValue = candidate
	d.samplesSeen++

	if d.samplesSeen >= primeCount {
		d.currentValue = candidate
		return candidate, nil
	}

	d.currentValue = math.NaN()
	return math.NaN(), nil
}

// Update feeds the next scalar sample and returns the Decycler value, panicking on non-NaN invalid/overflowing input.
func (d *Decycler) Update(sample float64) float64 {
	computed, err := d.TryUpdate(sample)
	if err != nil {
		panic(err)
	}
	return computed
}
