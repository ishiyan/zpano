package swissarmyknife

import (
	"fmt"

	"zpano/entities"
	"zpano/indicators/core"
)

// Params configures Ehlers' Swiss Army Knife (SAKN).
type Params struct {
	// FilterType selects EMA, SMA, Gauss, Butter, Smooth, HP, 2PHP, BP, or BS.
	FilterType string
	// N is the number of startup observations and, for SMA, the averaging length.
	N int
	// Period is the frequency coefficient period in bars. SMA and Smooth ignore it.
	Period float64
	// Delta is the relative bandwidth for BP and BS.
	Delta float64
	// BarComponent selects the bar input. Zero defaults to Close.
	BarComponent entities.BarComponent
	// QuoteComponent selects the quote input. Zero defaults to Mid.
	QuoteComponent entities.QuoteComponent
	// TradeComponent selects the trade input. Zero defaults to Price.
	TradeComponent entities.TradeComponent
}

// Mnemonic returns the configured indicator mnemonic.
func (p Params) Mnemonic() string {
	barComponent, quoteComponent, tradeComponent := p.components()
	suffix := core.ComponentTripleMnemonic(barComponent, quoteComponent, tradeComponent)
	return fmt.Sprintf("sakn(%s, %d, %g, %g%s)", p.FilterType, p.N, p.Period, p.Delta, suffix)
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

// DefaultParams returns the defaults from the MESA implementation.
func DefaultParams() *Params {
	return &Params{FilterType: "BP", N: 0, Period: 20, Delta: 0.1}
}
