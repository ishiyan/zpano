package movingaveragedifferencehann

import (
	"fmt"

	"zpano/entities"
	"zpano/indicators/core"
)

// Params describes parameters to create an instance of Ehlers' Moving Average Difference-Hann indicator.
//
// Explicit zero values are NOT substituted with defaults; use [DefaultParams]
// to obtain Ehlers' November 2021 TASC settings (ShortLength: 8, DominantCycle: 27).
type Params struct {
	// ShortLength is the short Hann FIR window length in bars (>= 1). Default: 8.
	ShortLength int `json:"shortLength"`

	// DominantCycle is the fixed design cycle period in bars (>= 1.0) used to derive LongLength. Default: 27.
	DominantCycle float64 `json:"dominantCycle"`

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

// DefaultParams returns a [Params] value populated with Ehlers' November 2021 TASC defaults.
func DefaultParams() *Params {
	return &Params{
		ShortLength:   8,
		DominantCycle: 27.0,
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
	return fmt.Sprintf("madh(%d, %s%s)", p.ShortLength, formatNumber(p.DominantCycle), compSuffix)
}
