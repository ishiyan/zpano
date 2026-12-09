package quotienttransform

import (
	"fmt"

	"zpano/entities"
	"zpano/indicators/core"
)

const (
	// DefaultLowpassPeriod is Ehlers' August 2014 default SuperSmoother low-pass critical period in bars.
	DefaultLowpassPeriod = 30.0

	// DefaultK is Ehlers' August 2014 default quotient transform bias parameter.
	DefaultK = 0.85
)

// Params describes parameters to create an instance of Ehlers' Quotient Transform (QUOTR) indicator.
//
// Explicit zero values are NOT substituted with defaults (K = 0.0 is valid, LowpassPeriod < 2.0 is invalid);
// use [DefaultParams] to obtain Ehlers' August 2014 TASC article settings.
type Params struct {
	// LowpassPeriod is the SuperSmoother low-pass critical period in bars (>= 2.0).
	// Fractional periods are valid. Default: 30.0.
	LowpassPeriod float64

	// K is the quotient transform bias strictly inside (-1.0, 1.0).
	// Positive values bias upward, negative values bias downward, and 0.0 is the identity transform.
	// Default: 0.85.
	K float64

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

// DefaultParams returns a [Params] value populated with Ehlers' August 2014 defaults.
func DefaultParams() *Params {
	return &Params{
		LowpassPeriod: DefaultLowpassPeriod,
		K:             DefaultK,
	}
}

func formatNumber(number float64) string {
	if number == 0 {
		number = 0
	}
	return fmt.Sprintf("%.15g", number)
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
	return fmt.Sprintf("quotr(%s, %s%s)", formatNumber(p.LowpassPeriod), formatNumber(p.K), componentSuffix)
}
