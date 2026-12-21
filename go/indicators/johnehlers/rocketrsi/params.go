package rocketrsi

import (
	"fmt"
	"strconv"

	"zpano/entities"
	"zpano/indicators/core"
)

// Params configures Ehlers' Rocket RSI.
type Params struct {
	// SmoothLength is the real SuperSmoother period (at least 3).
	SmoothLength float64
	// RsiLength is the number of filtered changes (at least 1). Momentum uses this length minus one.
	RsiLength int
	// BarComponent selects the bar input. Zero defaults to Close.
	BarComponent entities.BarComponent
	// QuoteComponent selects the quote input. Zero defaults to Mid.
	QuoteComponent entities.QuoteComponent
	// TradeComponent selects the trade input. Zero defaults to Price.
	TradeComponent entities.TradeComponent
}

// DefaultParams returns Ehlers' May 2018 defaults.
func DefaultParams() *Params {
	return &Params{SmoothLength: 8.0, RsiLength: 10}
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

// Mnemonic returns the configured Rocket RSI mnemonic.
func (p Params) Mnemonic() string {
	p = p.withDefaultComponents()
	smoothLength := strconv.FormatFloat(p.SmoothLength, 'f', -1, 64)
	suffix := core.ComponentTripleMnemonic(p.BarComponent, p.QuoteComponent, p.TradeComponent)
	return fmt.Sprintf("rorsi(%s, %d%s)", smoothLength, p.RsiLength, suffix)
}
