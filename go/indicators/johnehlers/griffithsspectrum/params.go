package griffithsspectrum

import (
	"fmt"

	"zpano/entities"
	"zpano/indicators/core"
)

// Params describes parameters to create an instance of Ehlers' GriffithsSpectrum indicator.
//
// Explicit zero values are NOT substituted with defaults; use [DefaultParams]
// to obtain Ehlers' January 2025 article settings.
type Params struct {
	// LowerBound is the shortest evaluated integer cycle period and SuperSmoother cutoff in [3, 99]. Default: 10.
	LowerBound int `json:"lowerBound"`

	// UpperBound is the longest evaluated integer cycle period and high-pass cutoff in [4, 99], > LowerBound. Default: 40.
	UpperBound int `json:"upperBound"`

	// Length is the Griffiths LMS adaptive filter tap count and reciprocal step size in [2, 99]. Default: 40.
	Length int `json:"length"`

	// BarComponent indicates the component of a bar to use when updating with a bar sample.
	// If zero, DefaultBarComponent (Close) is used and omitted from the mnemonic.
	BarComponent entities.BarComponent `json:"barComponent"`

	// QuoteComponent indicates the component of a quote to use when updating with a quote sample.
	// If zero, DefaultQuoteComponent (Mid) is used and omitted from the mnemonic.
	QuoteComponent entities.QuoteComponent `json:"quoteComponent"`

	// TradeComponent indicates the component of a trade to use when updating with a trade sample.
	// If zero, DefaultTradeComponent (Price) is used and omitted from the mnemonic.
	TradeComponent entities.TradeComponent `json:"tradeComponent"`
}

// DefaultParams returns a [Params] value populated with Ehlers' January 2025 article defaults.
func DefaultParams() *Params {
	return &Params{
		LowerBound: 10,
		UpperBound: 40,
		Length:     40,
	}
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
	return fmt.Sprintf("%s(%d, %d, %d%s)",
		prefix,
		params.LowerBound,
		params.UpperBound,
		params.Length,
		compSuffix,
	)
}

// Mnemonic returns the primary heatmap mnemonic for p.
func (p Params) Mnemonic() string {
	return formatMnemonic("gs", p)
}

// InstantaneousPeriodMnemonic returns the instantaneous-period mnemonic for p.
func (p Params) InstantaneousPeriodMnemonic() string {
	return formatMnemonic("gs-ip", p)
}
