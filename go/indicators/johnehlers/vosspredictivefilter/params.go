package vosspredictivefilter

import (
	"fmt"

	"zpano/entities"
	"zpano/indicators/core"
)

// Params describes the parameters to create an instance of VossPredictiveFilter.
type Params struct {
	// Period is the bandpass center cycle period in bars (>= 3). Default is 20.
	Period int `json:"period"`

	// Predict is the nominal forward prediction horizon in bars (>= 0; order = 3 * Predict). Default is 3.
	Predict int `json:"predict"`

	// Bandwidth is the fractional bandpass width satisfying 0 < Bandwidth < Period/4. Default is 0.25.
	Bandwidth float64 `json:"bandwidth"`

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

// DefaultParams returns a [Params] value populated with Ehlers' August 2019 TASC defaults.
func DefaultParams() *Params {
	return &Params{
		Period:    20,
		Predict:   3,
		Bandwidth: 0.25,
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
	return fmt.Sprintf("%s(%d, %d, %s%s)",
		prefix,
		parameters.Period,
		parameters.Predict,
		FormatNumber(parameters.Bandwidth),
		compSuffix,
	)
}

// Mnemonic returns the primary Voss predictor mnemonic for p.
func (p Params) Mnemonic() string {
	return formatMnemonic("voss", p)
}

// BandpassMnemonic returns the companion bandpass filter mnemonic for p.
func (p Params) BandpassMnemonic() string {
	return formatMnemonic("voss-bpf", p)
}
