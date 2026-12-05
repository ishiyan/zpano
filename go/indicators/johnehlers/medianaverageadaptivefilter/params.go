package medianaverageadaptivefilter

import (
	"fmt"

	"zpano/entities"
	"zpano/indicators/core"
)

const defaultThreshold = 0.002

// Params describes parameters to create an instance of Ehlers' Median-Average Adaptive Filter (MAAF) indicator.
//
// Explicit zero values are NOT substituted with defaults (Threshold = 0.0 is valid);
// use [DefaultParams] to obtain Ehlers' March 2005 TASC article settings.
type Params struct {
	// Threshold is the relative median-to-trial-EMA discrepancy tolerance (>= 0.0).
	// A value of 0.002 means 0.2 percent; >= 0.2 skips the search loop. Default: 0.002.
	Threshold float64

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

// DefaultParams returns a [Params] value populated with Ehlers' March 2005 defaults.
func DefaultParams() *Params {
	return &Params{
		Threshold: defaultThreshold,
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
	componentSuffix := core.ComponentTripleMnemonic(barComponent, quoteComponent, tradeComponent)
	return fmt.Sprintf("maaf(%s%s)", formatNumber(p.Threshold), componentSuffix)
}
