package fourierseriesanalysis

import (
	"fmt"

	"zpano/entities"
	"zpano/indicators/core"
)

// Params configures Ehlers' Fourier Series Analysis (FSA).
type Params struct {
	// Fundamental is the integer period and power window (>= 7). Default: 20.
	Fundamental int
	// BarComponent selects the bar input. Zero defaults to Close, omitted from the mnemonic.
	BarComponent entities.BarComponent
	// QuoteComponent selects the quote input. Zero defaults to Mid, omitted from the mnemonic.
	QuoteComponent entities.QuoteComponent
	// TradeComponent selects the trade input. Zero defaults to Price, omitted from the mnemonic.
	TradeComponent entities.TradeComponent
}

// Mnemonic returns the Wave mnemonic, omitting default components.
func (p Params) Mnemonic() string {
	bc, qc, tc := p.BarComponent, p.QuoteComponent, p.TradeComponent
	if bc == 0 {
		bc = entities.DefaultBarComponent
	}
	if qc == 0 {
		qc = entities.DefaultQuoteComponent
	}
	if tc == 0 {
		tc = entities.DefaultTradeComponent
	}
	return fmt.Sprintf("fsa(%d%s)", p.Fundamental, core.ComponentTripleMnemonic(bc, qc, tc))
}

// DefaultParams returns Ehlers' June 2019 defaults.
func DefaultParams() *Params { return &Params{Fundamental: 20} }
