package projectedmovingaverage

import (
	"fmt"

	"zpano/entities"
	"zpano/indicators/core"
)

// Params describes parameters to create an instance of Ehlers' ProjectedMovingAverage indicator.
//
// Explicit zero values are NOT substituted with defaults; use [DefaultParams]
// to obtain Ehlers' March 2025 TASC settings (Length: 20).
type Params struct {
	// Length is the regression and moving-average window length in bars (>= 2). Default: 20.
	Length int `json:"length"`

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

// DefaultParams returns a [Params] value populated with Ehlers' March 2025 TASC defaults.
func DefaultParams() *Params {
	return &Params{
		Length: 20,
	}
}

func (p Params) formatMnemonic(prefix string) string {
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

	suffix := core.ComponentTripleMnemonic(barComp, quoteComp, tradeComp)
	return fmt.Sprintf("%s(%d%s)", prefix, p.Length, suffix)
}

// Mnemonic returns the primary PMA mnemonic for p.
func (p Params) Mnemonic() string {
	return p.formatMnemonic("pma")
}

// SlopeMnemonic returns the regression slope mnemonic for p.
func (p Params) SlopeMnemonic() string {
	return p.formatMnemonic("pma-slope")
}

// PredictionMnemonic returns the PMA prediction mnemonic for p.
func (p Params) PredictionMnemonic() string {
	return p.formatMnemonic("pma-pred")
}

// SlopePredictionMnemonic returns the slope prediction mnemonic for p.
func (p Params) SlopePredictionMnemonic() string {
	return p.formatMnemonic("pma-slope-pred")
}

// SmaMnemonic returns the companion SMA mnemonic for p.
func (p Params) SmaMnemonic() string {
	return p.formatMnemonic("pma-sma")
}
