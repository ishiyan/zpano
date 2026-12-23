package swamistochastic

import (
	"fmt"

	"zpano/entities"
	"zpano/indicators/core"
)

// Variant selects the published stochastic calculation.
type Variant string

const (
	// Classic2012 selects the TradeStation EMA cascade.
	Classic2012 Variant = "classic_2012"
	// Roofed2013 selects the Chapter 16 roofed stochastic.
	Roofed2013 Variant = "roofed_2013"
)

// Params configures Ehlers' Swami Stochastic (SWASTO).
type Params struct {
	// MinPeriod defaults to 5 for Roofed2013 or 6 for Classic2012 when nil.
	MinPeriod *int
	// MaxPeriod is the inclusive upper bound of the period bank.
	MaxPeriod int
	// Variant selects the formula and the default minimum period.
	Variant Variant
	// RangeAlpha and OutputAlpha configure the classic EMA cascade.
	RangeAlpha, OutputAlpha float64
	// ShortestCyclePeriod and LongestCyclePeriod configure the roofing filter.
	ShortestCyclePeriod, LongestCyclePeriod float64
	// BarComponent, QuoteComponent, and TradeComponent select the input values.
	BarComponent   entities.BarComponent
	QuoteComponent entities.QuoteComponent
	TradeComponent entities.TradeComponent
}

// DefaultParams returns the 2013 roofed defaults.
func DefaultParams() *Params {
	return &Params{MaxPeriod: 48, Variant: Roofed2013, RangeAlpha: 0.5, OutputAlpha: 0.2, ShortestCyclePeriod: 10, LongestCyclePeriod: 48}
}

func (p Params) minimum() int {
	if p.MinPeriod != nil {
		return *p.MinPeriod
	}
	if p.Variant == Classic2012 {
		return 6
	}
	return 5
}

func (p Params) components() (entities.BarComponent, entities.QuoteComponent, entities.TradeComponent) {
	barComponent, quoteComponent, tradeComponent := p.BarComponent, p.QuoteComponent, p.TradeComponent
	if barComponent == 0 {
		barComponent = entities.DefaultBarComponent
	}
	if quoteComponent == 0 {
		quoteComponent = entities.DefaultQuoteComponent
	}
	if tradeComponent == 0 {
		tradeComponent = entities.DefaultTradeComponent
	}
	return barComponent, quoteComponent, tradeComponent
}

// Mnemonic formats the active variant's parameters and component suffix.
func (p Params) Mnemonic() string {
	suffix := core.ComponentTripleMnemonic(p.components())
	if p.Variant == Classic2012 {
		return fmt.Sprintf("swasto(2012, %d, %d, %g, %g%s)", p.minimum(), p.MaxPeriod, p.RangeAlpha, p.OutputAlpha, suffix)
	}
	return fmt.Sprintf("swasto(2013, %d, %d, %g, %g%s)", p.minimum(), p.MaxPeriod, p.ShortestCyclePeriod, p.LongestCyclePeriod, suffix)
}
