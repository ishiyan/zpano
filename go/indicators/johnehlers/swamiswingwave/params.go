package swamiswingwave

import (
	"fmt"
	"strconv"

	"zpano/entities"
	"zpano/indicators/core"
)

// Params configures Ehlers' Swami Swing Wave (SWASW).
type Params struct {
	// MinPeriod and MaxPeriod bound the inclusive period bank. Defaults are 8 and 40.
	MinPeriod, MaxPeriod int
	// Delta sets the band-pass bandwidth. The default is 0.1.
	Delta float64
	// BarComponent, QuoteComponent, and TradeComponent default to close, midpoint, and price.
	BarComponent   entities.BarComponent
	QuoteComponent entities.QuoteComponent
	TradeComponent entities.TradeComponent
}

// DefaultParams returns the NinjaTrader defaults.
func DefaultParams() *Params {
	return &Params{MinPeriod: 8, MaxPeriod: 40, Delta: 0.1}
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

// Mnemonic formats the SWASW parameters and input component suffix.
func (p Params) Mnemonic() string {
	return fmt.Sprintf("swasw(%d, %d, %s%s)", p.MinPeriod, p.MaxPeriod,
		strconv.FormatFloat(p.Delta, 'f', -1, 64), core.ComponentTripleMnemonic(p.components()))
}
