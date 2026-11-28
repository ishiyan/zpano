package empiricalmodedecomposition

import (
	"fmt"

	"zpano/entities"
	"zpano/indicators/core"
)

// Params describes parameters to create an instance of Ehlers' EmpiricalModeDecomposition.
//
// Explicit zero values are NOT substituted with defaults; use [DefaultParams]
// to obtain Ehlers and Way's March 2010 complete EMD settings.
type Params struct {
	// Period is the nominal center cycle period in bars (>= 3). Default: 20.
	Period int

	// Delta is the fractional half-bandwidth satisfying 0 < Delta < Period/8. Default: 0.5.
	Delta float64

	// Fraction scales average peaks and valleys into mode thresholds (0 <= Fraction <= 1). Default: 0.1.
	Fraction float64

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

// DefaultParams returns a [Params] value populated with Ehlers and Way's complete EMD defaults.
func DefaultParams() *Params {
	return &Params{
		Period:   20,
		Delta:    0.5,
		Fraction: 0.1,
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
		"%s(%d, %s, %s%s)",
		prefix,
		params.Period,
		formatNumber(params.Delta),
		formatNumber(params.Fraction),
		compSuffix,
	)
}

// Mnemonic returns the primary trend mnemonic for p.
func (p Params) Mnemonic() string {
	return formatMnemonic("emd", p)
}

// AveragePeakMnemonic returns the average-peak mnemonic for p.
func (p Params) AveragePeakMnemonic() string {
	return formatMnemonic("emd-avgpeak", p)
}

// FractionAveragePeakMnemonic returns the fraction-average-peak mnemonic for p.
func (p Params) FractionAveragePeakMnemonic() string {
	return formatMnemonic("emd-fpeak", p)
}

// AverageValleyMnemonic returns the average-valley mnemonic for p.
func (p Params) AverageValleyMnemonic() string {
	return formatMnemonic("emd-avgvalley", p)
}

// FractionAverageValleyMnemonic returns the fraction-average-valley mnemonic for p.
func (p Params) FractionAverageValleyMnemonic() string {
	return formatMnemonic("emd-fvalley", p)
}
