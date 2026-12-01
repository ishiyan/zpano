package laguerrefilter

import (
	"fmt"

	"zpano/entities"
	"zpano/indicators/core"
)

// Params describes parameters to create an instance of Ehlers' LaguerreFilter indicator.
//
// Explicit zero values are NOT substituted with defaults; use [DefaultParams]
// to obtain Ehlers' July 2025 TASC settings (Length: 40, Gamma: 0.8).
type Params struct {
	// Length is the critical period in bars for the L0 Ultimate Smoother stage (>= 1). Default: 40.
	Length float64 `json:"length"`

	// Gamma is the common recursive stage damping coefficient in [0, 1). Default: 0.8.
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
		Length: 40.0,
		Gamma:  0.8,
	}
}

func formatNumber(value float64) string {
	if value == 0 {
		value = 0
	}
	return fmt.Sprintf("%g", value)
}

func formatMnemonic(prefix string, params Params) string {
	barComp, quoteComp, tradeComp := params.BarComponent, params.QuoteComponent, params.TradeComponent
	if barComp == 0 {
		barComp = entities.DefaultBarComponent
	}
	if quoteComp == 0 {
		quoteComp = entities.DefaultQuoteComponent
	}
	if tradeComp == 0 {
		tradeComp = entities.DefaultTradeComponent
	}
	compSuffix := core.ComponentTripleMnemonic(barComp, quoteComp, tradeComp)
	return fmt.Sprintf(
		"%s(%s, %s%s)",
		prefix,
		formatNumber(params.Length),
		formatNumber(params.Gamma),
		compSuffix,
	)
}

// Mnemonic returns the primary Laguerre filter mnemonic for p.
func (p Params) Mnemonic() string {
	return formatMnemonic("lgfil", p)
}

// UltimateSmootherMnemonic returns the companion L0 Ultimate Smoother mnemonic for p.
func (p Params) UltimateSmootherMnemonic() string {
	return formatMnemonic("lgfil-ulsm", p)
}
