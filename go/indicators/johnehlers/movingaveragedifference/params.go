package movingaveragedifference

import (
	"fmt"

	"zpano/entities"
	"zpano/indicators/core"
)

// Params describes parameters to create an instance of Ehlers' Moving Average Difference indicator.
//
// Explicit zero values are NOT substituted with defaults; use [DefaultParams]
// to obtain Ehlers' October 2021 TASC article settings (ShortLength: 8, LongLength: 23).
type Params struct {
	// ShortLength is the short simple moving average window length in bars (>= 1). Default: 8.
	ShortLength int

	// LongLength is the long simple moving average window length in bars (>= 1). Default: 23.
	LongLength int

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

// DefaultParams returns a [Params] value populated with Ehlers' October 2021 TASC defaults.
func DefaultParams() *Params {
	return &Params{
		ShortLength: 8,
		LongLength:  23,
	}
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
	return fmt.Sprintf("mad(%d, %d%s)", p.ShortLength, p.LongLength, compSuffix)
}
