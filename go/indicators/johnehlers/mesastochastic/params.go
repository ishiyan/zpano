package mesastochastic

import (
	"fmt"

	"zpano/entities"
	"zpano/indicators/core"
)

// Params configures Ehlers' MESA Stochastic (MESTO).
type Params struct {
	// Length is the number of Roofing observations in the window (at least 2). Default: 20.
	Length int
	// ShortestCyclePeriod is the period of both SuperSmoother stages (at least 2). Default: 10.
	ShortestCyclePeriod float64
	// LongestCyclePeriod is the high-pass period (greater than ShortestCyclePeriod). Default: 48.
	LongestCyclePeriod float64
	// BarComponent selects the input from a bar. Zero defaults to Close.
	BarComponent entities.BarComponent
	// QuoteComponent selects the input from a quote. Zero defaults to Mid.
	QuoteComponent entities.QuoteComponent
	// TradeComponent selects the input from a trade. Zero defaults to Price.
	TradeComponent entities.TradeComponent
}

// DefaultParams returns the MESA Stochastic reference defaults.
func DefaultParams() *Params {
	return &Params{Length: 20, ShortestCyclePeriod: 10, LongestCyclePeriod: 48}
}

// Mnemonic returns the configured indicator mnemonic.
func (p Params) Mnemonic() string {
	barComponent, quoteComponent, tradeComponent := p.components()
	suffix := core.ComponentTripleMnemonic(barComponent, quoteComponent, tradeComponent)
	return fmt.Sprintf("mesto(%d, %g, %g%s)", p.Length, p.ShortestCyclePeriod, p.LongestCyclePeriod, suffix)
}

func (p Params) components() (entities.BarComponent, entities.QuoteComponent, entities.TradeComponent) {
	barComponent := p.BarComponent
	if barComponent == 0 {
		barComponent = entities.DefaultBarComponent
	}
	quoteComponent := p.QuoteComponent
	if quoteComponent == 0 {
		quoteComponent = entities.DefaultQuoteComponent
	}
	tradeComponent := p.TradeComponent
	if tradeComponent == 0 {
		tradeComponent = entities.DefaultTradeComponent
	}
	return barComponent, quoteComponent, tradeComponent
}
