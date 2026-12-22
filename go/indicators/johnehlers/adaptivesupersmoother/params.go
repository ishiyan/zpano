package adaptivesupersmoother

import (
	"fmt"

	"zpano/entities"
	"zpano/indicators/core"
)

// Params configures Ehlers' Adaptive SuperSmoother (ADASUS).
type Params struct {
	// Period0 is the positive, finite base critical period. Default: 20.
	Period0 float64
	// RmsLength is the positive RMS window length. Default: 81.
	RmsLength int
	// BarComponent defaults to Close.
	BarComponent entities.BarComponent
	// QuoteComponent defaults to Mid.
	QuoteComponent entities.QuoteComponent
	// TradeComponent defaults to Price.
	TradeComponent entities.TradeComponent
}

// DefaultParams returns the September 2026 article defaults.
func DefaultParams() *Params {
	return &Params{Period0: 20.0, RmsLength: 81}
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

// Mnemonic returns the adaptive line mnemonic, omitting default components.
func (p Params) Mnemonic() string {
	barComponent, quoteComponent, tradeComponent := p.components()
	suffix := core.ComponentTripleMnemonic(barComponent, quoteComponent, tradeComponent)

	return fmt.Sprintf("adasus(%.15g, %d%s)", p.Period0, p.RmsLength, suffix)
}
