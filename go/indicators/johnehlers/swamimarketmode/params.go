package swamimarketmode

import (
	"fmt"
	"strconv"

	"zpano/entities"
	"zpano/indicators/core"
)

// Params configures Ehlers' Swami Market Mode (SWAMAM).
type Params struct {
	// MinPeriod and MaxPeriod bound the inclusive period bank. Defaults are 4 and 48.
	MinPeriod, MaxPeriod int
	// Delta sets the band-pass bandwidth. Fraction scales the thresholds. Both default to 0.25.
	Delta, Fraction float64
	// PeakAverageLength is the number of observations of each retained extremum to average. The default is 50.
	PeakAverageLength int
	// BarComponent, QuoteComponent, and TradeComponent default to median, midpoint, and price.
	BarComponent   entities.BarComponent
	QuoteComponent entities.QuoteComponent
	TradeComponent entities.TradeComponent
}

// DefaultParams returns the OmniTrader defaults.
func DefaultParams() *Params {
	return &Params{MinPeriod: 4, MaxPeriod: 48, Delta: 0.25, Fraction: 0.25, PeakAverageLength: 50}
}

func (p Params) components() (entities.BarComponent, entities.QuoteComponent, entities.TradeComponent) {
	barComponent, quoteComponent, tradeComponent := p.BarComponent, p.QuoteComponent, p.TradeComponent
	if barComponent == 0 {
		barComponent = entities.BarMedianPrice
	}
	if quoteComponent == 0 {
		quoteComponent = entities.DefaultQuoteComponent
	}
	if tradeComponent == 0 {
		tradeComponent = entities.DefaultTradeComponent
	}
	return barComponent, quoteComponent, tradeComponent
}

// Mnemonic formats the SWAMAM parameters and input component suffix.
func (p Params) Mnemonic() string {
	return fmt.Sprintf("swamam(%d, %d, %s, %s, %d%s)", p.MinPeriod, p.MaxPeriod,
		strconv.FormatFloat(p.Delta, 'f', -1, 64), strconv.FormatFloat(p.Fraction, 'f', -1, 64),
		p.PeakAverageLength, core.ComponentTripleMnemonic(p.components()))
}
