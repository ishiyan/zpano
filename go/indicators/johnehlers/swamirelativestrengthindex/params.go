package swamirelativestrengthindex

import (
	"fmt"

	"zpano/entities"
	"zpano/indicators/core"
)

// Variant selects the published RSI calculation.
type Variant string

const (
	// Classic2012 selects the TradeStation Wilder-style RSI.
	Classic2012 Variant = "classic_2012"
	// Roofed2013 selects the Chapter 16 finite-window RSI.
	Roofed2013 Variant = "roofed_2013"
)

// Params configures Ehlers' Swami Relative Strength Index (SWARSI).
type Params struct {
	// MinPeriod defaults to 5 for Roofed2013 or 12 for Classic2012 when nil.
	MinPeriod *int
	// MaxPeriod is the inclusive upper bound of the period bank.
	MaxPeriod int
	// Variant selects the formula and the default minimum period.
	Variant Variant
	// Alpha and Contrast configure the classic RSI.
	Alpha, Contrast float64
	// ShortestCyclePeriod and LongestCyclePeriod configure the roofing filter.
	ShortestCyclePeriod, LongestCyclePeriod float64
	// BarComponent, QuoteComponent, and TradeComponent select the input values.
	BarComponent   entities.BarComponent
	QuoteComponent entities.QuoteComponent
	TradeComponent entities.TradeComponent
}

// DefaultParams returns the 2013 roofed defaults.
func DefaultParams() *Params {
	return &Params{MaxPeriod: 48, Variant: Roofed2013, Alpha: 0.33, Contrast: 4, ShortestCyclePeriod: 10, LongestCyclePeriod: 48}
}

func (p Params) minimum() int {
	if p.MinPeriod != nil {
		return *p.MinPeriod
	}
	if p.Variant == Classic2012 {
		return 12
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
		return fmt.Sprintf("swarsi(2012, %d, %d, %g, %g%s)", p.minimum(), p.MaxPeriod, p.Alpha, p.Contrast+0, suffix)
	}
	return fmt.Sprintf("swarsi(2013, %d, %d, %g, %g%s)", p.minimum(), p.MaxPeriod, p.ShortestCyclePeriod, p.LongestCyclePeriod, suffix)
}
