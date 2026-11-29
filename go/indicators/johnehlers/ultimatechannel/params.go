package ultimatechannel

import (
	"fmt"

	"zpano/entities"
	"zpano/indicators/core"
)

// Params describes parameters to create an instance of Ehlers' UltimateChannel.
//
// Explicit zero values are NOT substituted with defaults (`NumStrs: 0`
// legitimately produces a zero-width channel); use [DefaultParams] to obtain
// Ehlers' May 2024 default settings.
type Params struct {
	// Length is the critical period of the center Ultimate Smoother in bars (>= 1, fractional supported). Default: 20.
	Length float64

	// StrLength is the critical period of the true-range Ultimate Smoother in bars (>= 1, fractional supported). Default: 20.
	StrLength float64

	// NumStrs scales smoothed true range to form upper and lower channel lines (>= 0). Default: 1.
	NumStrs float64

	// BarComponent indicates the component of a bar used by the center smoother when updating with a bar sample.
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
		Length:    20.0,
		StrLength: 20.0,
		NumStrs:   1.0,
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
		"%s(%s, %s, %s%s)",
		prefix,
		formatNumber(params.Length),
		formatNumber(params.StrLength),
		formatNumber(params.NumStrs),
		compSuffix,
	)
}

// Mnemonic returns the primary center mnemonic for p.
func (p Params) Mnemonic() string {
	return formatMnemonic("ulch", p)
}

// SmoothedTrueRangeMnemonic returns the smoothed true range mnemonic for p.
func (p Params) SmoothedTrueRangeMnemonic() string {
	return formatMnemonic("ulch-str", p)
}

// UpperMnemonic returns the upper-channel scalar mnemonic for p.
func (p Params) UpperMnemonic() string {
	return formatMnemonic("ulch-upper", p)
}

// LowerMnemonic returns the lower-channel scalar mnemonic for p.
func (p Params) LowerMnemonic() string {
	return formatMnemonic("ulch-lower", p)
}

// BandMnemonic returns the composite band mnemonic for p.
func (p Params) BandMnemonic() string {
	return formatMnemonic("ulch-band", p)
}
