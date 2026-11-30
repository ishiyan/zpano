package syntheticoscillator

import (
	"fmt"

	"zpano/entities"
	"zpano/indicators/core"
)

// Params describes parameters to create an instance of Ehlers' Synthetic Oscillator indicator.
//
// Explicit zero values are NOT substituted with defaults; use [DefaultParams]
// to obtain Ehlers' April 2026 TASC article settings.
type Params struct {
	// LowerBound is the SuperSmoother critical period and minimum measured dominant cycle in bars (>= 1, <= UpperBound). Default: 15.
	LowerBound float64

	// UpperBound is the measurement high-pass critical period and maximum measured dominant cycle in bars (>= 1, >= LowerBound). Default: 25.
	UpperBound float64

	// Length is the TradeStation compatibility length parameter (>= 1). Default: 4.
	Length int

	// BarComponent indicates the component of a bar to use when updating with a bar sample.
	//
	// If zero, DefaultBarComponent (Close) is used and omitted from the mnemonic.
	BarComponent entities.BarComponent

	// QuoteComponent indicates the component of a quote to use when updating with a quote sample.
	//
	// If zero, DefaultQuoteComponent (Mid) is used and omitted from the mnemonic.
	QuoteComponent entities.QuoteComponent

	// TradeComponent indicates the component of a trade to use when updating with a trade sample.
	//
	// If zero, DefaultTradeComponent (Price) is used and omitted from the mnemonic.
	TradeComponent entities.TradeComponent
}

// DefaultParams returns a [Params] value populated with Ehlers' April 2026 defaults.
func DefaultParams() *Params {
	return &Params{
		LowerBound: 15.0,
		UpperBound: 25.0,
		Length:     4,
	}
}

func formatNumber(number float64) string {
	if number == 0 {
		number = 0
	}
	return fmt.Sprintf("%g", number)
}

// Mnemonic returns the indicator mnemonic for p.
func (p Params) Mnemonic() string {
	barComp := p.BarComponent
	if barComp == 0 {
		barComp = entities.DefaultBarComponent
	}
	quoteComp := p.QuoteComponent
	if quoteComp == 0 {
		quoteComp = entities.DefaultQuoteComponent
	}
	tradeComp := p.TradeComponent
	if tradeComp == 0 {
		tradeComp = entities.DefaultTradeComponent
	}
	compSuffix := core.ComponentTripleMnemonic(barComp, quoteComp, tradeComp)
	return fmt.Sprintf(
		"syosc(%s, %s, %d%s)",
		formatNumber(p.LowerBound),
		formatNumber(p.UpperBound),
		p.Length,
		compSuffix,
	)
}
