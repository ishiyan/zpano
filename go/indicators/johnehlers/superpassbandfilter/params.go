package superpassbandfilter

import (
	"fmt"

	"zpano/entities"
	"zpano/indicators/core"
)

const (
	defaultPeriod1   = 40.0
	defaultPeriod2   = 60.0
	defaultRmsWindow = 50
)

// Params describes parameters to create an instance of Ehlers' Super Passband Filter (SPBF).
//
// Explicit zero values are NOT substituted with defaults (Period1, Period2 <= 2.5 and RmsWindow < 1 are invalid);
// use [DefaultParams] to obtain Ehlers' July 2016 TASC article settings.
type Params struct {
	// Period1 is the first EMA heuristic critical period in bars (> 2.5). Default: 40.0.
	Period1 float64

	// Period2 is the second EMA heuristic critical period in bars (> 2.5). Default: 60.0.
	Period2 float64

	// RmsWindow is the rolling window length and divisor for the passband RMS calculation (>= 1). Default: 50.
	RmsWindow int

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

// DefaultParams returns a [Params] value populated with Ehlers' July 2016 defaults.
func DefaultParams() *Params {
	return &Params{
		Period1:   defaultPeriod1,
		Period2:   defaultPeriod2,
		RmsWindow: defaultRmsWindow,
	}
}

func formatNumber(number float64) string {
	if number == 0 {
		number = 0
	}
	return fmt.Sprintf("%g", number)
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
		"%s(%s, %s, %d%s)",
		prefix,
		formatNumber(params.Period1),
		formatNumber(params.Period2),
		params.RmsWindow,
		compSuffix,
	)
}

// Mnemonic returns the primary passband mnemonic for p.
func (p Params) Mnemonic() string {
	return formatMnemonic("spbf", p)
}

// RmsMnemonic returns the positive RMS (+RMS) mnemonic for p.
func (p Params) RmsMnemonic() string {
	return formatMnemonic("spbf-rms", p)
}

// NegativeRmsMnemonic returns the negative RMS (-RMS) mnemonic for p.
func (p Params) NegativeRmsMnemonic() string {
	return formatMnemonic("spbf-neg-rms", p)
}

// BandMnemonic returns the composite (-RMS, +RMS) band mnemonic for p.
func (p Params) BandMnemonic() string {
	return formatMnemonic("spbf-band", p)
}
