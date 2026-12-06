package oneeurofilter

import (
	"fmt"

	"zpano/entities"
	"zpano/indicators/core"
)

const (
	defaultPeriodMin = 10.0
	defaultBeta      = 0.2
)

// Params describes parameters to create an instance of Ehlers' One Euro Filter (OEF) indicator.
//
// Explicit zero values are NOT substituted with defaults (Beta = 0.0 is valid, PeriodMin = 0.0 is invalid);
// use [DefaultParams] to obtain Ehlers' December 2025 TASC article settings.
type Params struct {
	// PeriodMin is the baseline adaptive smoothing period in bars (> 0.0).
	// Fractional periods are valid. Default: 10.0.
	PeriodMin float64

	// Beta is the smoothed derivative magnitude multiplier controlling period adaptation.
	// Zero disables adaptation, positive values increase smoothing at high change rates,
	// and negative values sharpen response provided every adaptive cutoff stays > 0.0.
	// Default: 0.2.
	Beta float64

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

// DefaultParams returns a [Params] value populated with Ehlers' December 2025 defaults.
func DefaultParams() *Params {
	return &Params{
		PeriodMin: defaultPeriodMin,
		Beta:      defaultBeta,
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
	return fmt.Sprintf("oef(%s, %s%s)", formatNumber(p.PeriodMin), formatNumber(p.Beta), componentSuffix)
}
