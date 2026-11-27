package bandpassindicator

import (
	"fmt"

	"zpano/entities"
	"zpano/indicators/core"
)

// Params describes parameters to create an instance of Ehlers' BandPassIndicator.
//
// Explicit zero values are NOT substituted with defaults; use [DefaultParams]
// to obtain Ehlers' Cycle Analytics for Traders Listing 5-1 settings.
type Params struct {
	// Period is the center cycle period in bars (>= 6). Default: 20.
	Period float64

	// Bandwidth is the fractional passband width satisfying 0 < Bandwidth < Period/6. Default: 0.3.
	Bandwidth float64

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

// DefaultParams returns a [Params] value populated with Ehlers' Listing 5-1 defaults.
func DefaultParams() *Params {
	return &Params{
		Period:    20.0,
		Bandwidth: 0.3,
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
		formatNumber(params.Period),
		formatNumber(params.Bandwidth),
		compSuffix,
	)
}

// Mnemonic returns the primary signal mnemonic for p.
func (p Params) Mnemonic() string {
	return formatMnemonic("bpi", p)
}

// TriggerMnemonic returns the trigger mnemonic for p.
func (p Params) TriggerMnemonic() string {
	return formatMnemonic("bpi-trig", p)
}
