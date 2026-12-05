package autotunefilter

import (
	"fmt"

	"zpano/entities"
	"zpano/indicators/core"
)

const (
	defaultWindow    = 20
	defaultBandwidth = 0.25
)

// Params describes the parameters to create an instance of AutoTuneFilter.
//
// Explicit zero values are NOT substituted with defaults; use [DefaultParams]
// to obtain Ehlers' May 2026 TASC article settings.
type Params struct {
	// Window is the highpass critical period and rolling autocorrelation window in bars (>= 2). Default is 20.
	Window int

	// Bandwidth is the fractional bandpass width satisfying 0 < Bandwidth < 0.5. Default is 0.25.
	Bandwidth float64

	// BarComponent indicates the component of a bar to use when updating with a bar sample.
	// If zero, DefaultBarComponent (Close) is used and omitted from the mnemonic.
	BarComponent entities.BarComponent

	// QuoteComponent indicates the component of a quote to use when updating with a quote sample.
	// If zero, DefaultQuoteComponent (Mid) is used and omitted from the mnemonic.
	QuoteComponent entities.QuoteComponent

	// TradeComponent indicates the component of a trade to use when updating with a trade sample.
	// If zero, DefaultTradeComponent (Price) is used and omitted from the mnemonic.
	TradeComponent entities.TradeComponent
}

// DefaultParams returns a [Params] value populated with Ehlers' May 2026 TASC defaults.
func DefaultParams() *Params {
	return &Params{
		Window:    defaultWindow,
		Bandwidth: defaultBandwidth,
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
	return fmt.Sprintf("%s(%d, %s%s)",
		prefix,
		parameters.Window,
		FormatNumber(parameters.Bandwidth),
		compSuffix,
	)
}

// Mnemonic returns the primary bandpass mnemonic for p.
func (p Params) Mnemonic() string {
	return formatMnemonic("autf", p)
}

// RocMnemonic returns the two-bar bandpass ROC mnemonic for p.
func (p Params) RocMnemonic() string {
	return formatMnemonic("autf-roc", p)
}

// DominantCycleMnemonic returns the dominant cycle mnemonic for p.
func (p Params) DominantCycleMnemonic() string {
	return formatMnemonic("autf-dc", p)
}

// MinCorrMnemonic returns the minimum correlation mnemonic for p.
func (p Params) MinCorrMnemonic() string {
	return formatMnemonic("autf-mincorr", p)
}

// FiltMnemonic returns the two-pole highpass filter mnemonic for p.
func (p Params) FiltMnemonic() string {
	return formatMnemonic("autf-filt", p)
}
