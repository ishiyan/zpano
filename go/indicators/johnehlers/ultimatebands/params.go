package ultimatebands

import (
	"fmt"

	"zpano/entities"
	"zpano/indicators/core"
)

// Params describes parameters to create an instance of Ehlers' UltimateBands.
//
// Explicit zero values are NOT substituted with defaults (`NumStandardDeviations: 0`
// legitimately produces zero-width bands); use [DefaultParams] to obtain Ehlers'
// May 2024 default settings.
type Params struct {
	// Length is the shared Ultimate Smoother critical period and residual RMS window length (>= 1). Default: 20.
	Length int

	// NumStandardDeviations scales the residual RMS to form upper and lower bands (>= 0). Default: 1.
	NumStandardDeviations float64

	// BarComponent indicates the component of a bar to use when updating the indicator with a bar sample.
	//
	// If zero, the default (BarClosePrice) is used and the component is not shown in the indicator mnemonic.
	BarComponent entities.BarComponent

	// QuoteComponent indicates the component of a quote to use when updating the indicator with a quote sample.
	//
	// If zero, the default (QuoteMidPrice) is used and the component is not shown in the indicator mnemonic.
	QuoteComponent entities.QuoteComponent

	// TradeComponent indicates the component of a trade to use when updating the indicator with a trade sample.
	//
	// If zero, the default (TradePrice) is used and the component is not shown in the indicator mnemonic.
	TradeComponent entities.TradeComponent
}

// DefaultParams returns a [Params] value populated with Ehlers' May 2024 defaults.
func DefaultParams() *Params {
	return &Params{
		Length:                20,
		NumStandardDeviations: 1.0,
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
		"%s(%d, %s%s)",
		prefix,
		params.Length,
		formatNumber(params.NumStandardDeviations),
		compSuffix,
	)
}

// Mnemonic returns the primary center mnemonic for p.
func (p Params) Mnemonic() string {
	return formatMnemonic("ulb", p)
}

// StandardDeviationMnemonic returns the residual RMS mnemonic for p.
func (p Params) StandardDeviationMnemonic() string {
	return formatMnemonic("ulb-sd", p)
}

// UpperMnemonic returns the upper-band scalar mnemonic for p.
func (p Params) UpperMnemonic() string {
	return formatMnemonic("ulb-upper", p)
}

// LowerMnemonic returns the lower-band scalar mnemonic for p.
func (p Params) LowerMnemonic() string {
	return formatMnemonic("ulb-lower", p)
}

// BandMnemonic returns the composite band mnemonic for p.
func (p Params) BandMnemonic() string {
	return formatMnemonic("ulb-band", p)
}
