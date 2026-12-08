package truncatedbandpassfilter

import (
	"fmt"

	"zpano/entities"
	"zpano/indicators/core"
)

const (
	defaultPeriod    = 20
	defaultBandwidth = 0.1
	defaultLength    = 10
)

// Params describes parameters to create an instance of Ehlers' Truncated Bandpass Filter (TBPF).
//
// Explicit zero values are NOT substituted with defaults; use [DefaultParams]
// to obtain Ehlers' July 2020 TASC article settings.
type Params struct {
	// Period is the center cycle period in bars (>= 3). Default is 20.
	Period int

	// Bandwidth is the fractional passband width satisfying 0 < Bandwidth < Period/4. Default is 0.1.
	Bandwidth float64

	// Length is the number of historical recurrence steps in the truncated replay (1..97). Default is 10.
	Length int

	// BarComponent indicates the component of a bar to use when updating the indicator with a bar sample.
	//
	// If zero, DefaultBarComponent (Close) is used and omitted from the mnemonic.
	BarComponent entities.BarComponent

	// QuoteComponent indicates the component of a quote to use when updating the indicator with a quote sample.
	//
	// If zero, DefaultQuoteComponent (Mid) is used and omitted from the mnemonic.
	QuoteComponent entities.QuoteComponent

	// TradeComponent indicates the component of a trade to use when updating the indicator with a trade sample.
	//
	// If zero, DefaultTradeComponent (Price) is used and omitted from the mnemonic.
	TradeComponent entities.TradeComponent
}

// DefaultParams returns a [Params] value populated with Ehlers' July 2020 TASC defaults.
func DefaultParams() *Params {
	return &Params{
		Period:    defaultPeriod,
		Bandwidth: defaultBandwidth,
		Length:    defaultLength,
	}
}

// FormatNumber formats a float parameter cleanly without negative zero.
func FormatNumber(number float64) string {
	if number == 0 {
		number = 0
	}
	return fmt.Sprintf("%g", number)
}

func formatMnemonic(prefix string, parameters Params) string {
	barComp, quoteComp, tradeComp := parameters.BarComponent, parameters.QuoteComponent, parameters.TradeComponent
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
		"%s(%d, %s, %d%s)",
		prefix,
		parameters.Period,
		FormatNumber(parameters.Bandwidth),
		parameters.Length,
		compSuffix,
	)
}

// Mnemonic returns the primary truncated bandpass mnemonic for p.
func (p Params) Mnemonic() string {
	return formatMnemonic("tbpf", p)
}

// BandpassMnemonic returns the companion standard bandpass mnemonic for p.
func (p Params) BandpassMnemonic() string {
	return formatMnemonic("tbpf-bp", p)
}
