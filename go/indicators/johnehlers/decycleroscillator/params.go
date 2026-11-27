package decycleroscillator

import (
	"fmt"

	"zpano/entities"
	"zpano/indicators/core"
)

// Params describes parameters to create an instance of Ehlers' Decycler Oscillator indicator.
//
// Explicit zero values are NOT substituted with defaults; use [DefaultParams]
// to obtain Ehlers' Cycle Analytics for Traders Listing 4-2 settings.
type Params struct {
	// HighpassPeriod1 is the cutoff period in bars for the first two-pole high-pass stage (>= 5). Default: 30.
	HighpassPeriod1 float64

	// HighpassPeriod2 is the cutoff period in bars for the second two-pole high-pass stage (>= 5). Default: 60.
	HighpassPeriod2 float64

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

// DefaultParams returns a [Params] value populated with Ehlers' Listing 4-2 defaults.
func DefaultParams() *Params {
	return &Params{
		HighpassPeriod1: 30.0,
		HighpassPeriod2: 60.0,
	}
}

func formatNumber(value float64) string {
	if value == 0 {
		value = 0
	}
	return fmt.Sprintf("%g", value)
}

// Mnemonic returns the indicator mnemonic for params.
func (params Params) Mnemonic() string {
	barComp := params.BarComponent
	if barComp == 0 {
		barComp = entities.DefaultBarComponent
	}
	quoteComp := params.QuoteComponent
	if quoteComp == 0 {
		quoteComp = entities.DefaultQuoteComponent
	}
	tradeComp := params.TradeComponent
	if tradeComp == 0 {
		tradeComp = entities.DefaultTradeComponent
	}
	compSuffix := core.ComponentTripleMnemonic(barComp, quoteComp, tradeComp)
	return fmt.Sprintf(
		"dcclosc(%s, %s%s)",
		formatNumber(params.HighpassPeriod1),
		formatNumber(params.HighpassPeriod2),
		compSuffix,
	)
}
