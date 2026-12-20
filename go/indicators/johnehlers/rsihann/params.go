package rsihann

import (
	"fmt"

	"zpano/entities"
	"zpano/indicators/core"
)

// Params configures Ehlers' RSI with Hann windowing.
type Params struct {
	// Length is the number of consecutive differences to weigh (>= 1).
	Length int
	// BarComponent selects the bar input. Zero defaults to Close.
	BarComponent entities.BarComponent
	// QuoteComponent selects the quote input. Zero defaults to Mid.
	QuoteComponent entities.QuoteComponent
	// TradeComponent selects the trade input. Zero defaults to Price.
	TradeComponent entities.TradeComponent
}

// DefaultParams returns Ehlers' January 2022 defaults.
func DefaultParams() *Params {
	return &Params{Length: 14}
}

func (p Params) withDefaultComponents() Params {
	if p.BarComponent == 0 {
		p.BarComponent = entities.DefaultBarComponent
	}
	if p.QuoteComponent == 0 {
		p.QuoteComponent = entities.DefaultQuoteComponent
	}
	if p.TradeComponent == 0 {
		p.TradeComponent = entities.DefaultTradeComponent
	}
	return p
}

// Mnemonic returns the configured RSI Hann mnemonic.
func (p Params) Mnemonic() string {
	p = p.withDefaultComponents()
	suffix := core.ComponentTripleMnemonic(p.BarComponent, p.QuoteComponent, p.TradeComponent)
	return fmt.Sprintf("rsih(%d%s)", p.Length, suffix)
}
