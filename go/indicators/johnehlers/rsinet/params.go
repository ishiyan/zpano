package rsinet

import (
	"fmt"

	"zpano/entities"
	"zpano/indicators/core"
)

// Params configures Ehlers' RSI with Noise Elimination Technology.
type Params struct {
	// RsiLength is the number of consecutive price changes, at least one.
	RsiLength int
	// NetLength is the number of valid MyRSIs ranked against time, from 2 through 100.
	NetLength int
	// BarComponent selects the bar input. Zero defaults to Close.
	BarComponent entities.BarComponent
	// QuoteComponent selects the quote input. Zero defaults to Mid.
	QuoteComponent entities.QuoteComponent
	// TradeComponent selects the trade input. Zero defaults to Price.
	TradeComponent entities.TradeComponent
}

// DefaultParams returns Ehlers' December 2020 defaults.
func DefaultParams() *Params {
	return &Params{RsiLength: 14, NetLength: 14}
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

// Mnemonic returns the configured RSI NET mnemonic.
func (p Params) Mnemonic() string {
	p = p.withDefaultComponents()
	suffix := core.ComponentTripleMnemonic(p.BarComponent, p.QuoteComponent, p.TradeComponent)
	return fmt.Sprintf("rsin(%d, %d%s)", p.RsiLength, p.NetLength, suffix)
}
