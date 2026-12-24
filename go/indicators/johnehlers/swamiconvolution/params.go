package swamiconvolution

import (
	"fmt"
	"strconv"

	"zpano/entities"
	"zpano/indicators/core"
)

// Params configures Ehlers' Swami Convolution (SWACON).
type Params struct {
	// MinPeriod and MaxPeriod bound the inclusive period bank.
	MinPeriod, MaxPeriod int
	// ShortestCyclePeriod and LongestCyclePeriod configure the roofing filter.
	ShortestCyclePeriod, LongestCyclePeriod float64
	// BarComponent, QuoteComponent, and TradeComponent select the input values.
	BarComponent   entities.BarComponent
	QuoteComponent entities.QuoteComponent
	TradeComponent entities.TradeComponent
}

// DefaultParams returns the Listing 13-1 defaults.
func DefaultParams() *Params {
	return &Params{MinPeriod: 3, MaxPeriod: 48, ShortestCyclePeriod: 40, LongestCyclePeriod: 80}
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

// Mnemonic formats the SWACON parameters and input component suffix.
func (p Params) Mnemonic() string {
	shortest := strconv.FormatFloat(p.ShortestCyclePeriod, 'f', -1, 64)
	longest := strconv.FormatFloat(p.LongestCyclePeriod, 'f', -1, 64)
	return fmt.Sprintf("swacon(%d, %d, %s, %s%s)",
		p.MinPeriod, p.MaxPeriod, shortest, longest, core.ComponentTripleMnemonic(p.components()))
}
