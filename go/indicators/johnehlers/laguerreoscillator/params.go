package laguerreoscillator

import (
	"fmt"

	"zpano/entities"
	"zpano/indicators/core"
)

// Params describes parameters to create an instance of Ehlers' LaguerreOscillator indicator.
//
// Explicit zero values are NOT substituted with defaults; use [DefaultParams]
// to obtain Ehlers' July 2025 TASC settings (Length: 30, Gamma: 0.5).
type Params struct {
	// Length is the critical period in bars for the L0 Ultimate Smoother stage (>= 1). Default: 30.
	Length float64 `json:"length"`

	// Gamma is the first-order Laguerre allpass stage coefficient in [0, 1). Default: 0.5.
	Gamma float64 `json:"gamma"`

	// BarComponent indicates the component of a bar to use when updating with a bar sample.
	//
	// If zero, DefaultBarComponent (Close) is used and omitted from the mnemonic.
	BarComponent entities.BarComponent `json:"barComponent"`

	// QuoteComponent indicates the component of a quote to use when updating with a quote sample.
	//
	// If zero, DefaultQuoteComponent (Mid) is used and omitted from the mnemonic.
	QuoteComponent entities.QuoteComponent `json:"quoteComponent"`

	// TradeComponent indicates the component of a trade to use when updating with a trade sample.
	//
	// If zero, DefaultTradeComponent (Price) is used and omitted from the mnemonic.
	TradeComponent entities.TradeComponent `json:"tradeComponent"`
}

// DefaultParams returns a [Params] value populated with Ehlers' July 2025 TASC defaults.
func DefaultParams() *Params {
	return &Params{
		Length: 30.0,
		Gamma:  0.5,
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
		"lgosc(%s, %s%s)",
		formatNumber(p.Length),
		formatNumber(p.Gamma),
		compSuffix,
	)
}
