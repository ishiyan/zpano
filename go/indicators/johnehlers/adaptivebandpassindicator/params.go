package adaptivebandpassindicator

import (
	"fmt"
	"strconv"

	"zpano/entities"
	"zpano/indicators/core"
)

// Params configures Ehlers' Adaptive Band-Pass Indicator (ADABPI).
type Params struct {
	// MinPeriod is the shortest trial cycle in bars, at least six.
	MinPeriod int
	// MaxPeriod is the longest trial cycle in bars, at least MinPeriod.
	MaxPeriod int
	// AveragingLength is the Pearson window, at least two or zero to use the lag.
	AveragingLength int
	// HighpassPeriod is the high-pass cutoff in bars, at least five.
	HighpassPeriod float64
	// SmoothingPeriod is the roofing SuperSmoother cutoff, at least two.
	SmoothingPeriod float64
	// Bandwidth is the fractional resonator bandwidth.
	Bandwidth float64
	// BarComponent selects the bar input. Zero defaults to Close.
	BarComponent entities.BarComponent
	// QuoteComponent selects the quote input. Zero defaults to Mid.
	QuoteComponent entities.QuoteComponent
	// TradeComponent selects the trade input. Zero defaults to Price.
	TradeComponent entities.TradeComponent
}

// DefaultParams returns the reference defaults.
func DefaultParams() *Params {
	return &Params{MinPeriod: 10, MaxPeriod: 48, AveragingLength: 3, HighpassPeriod: 48, SmoothingPeriod: 10, Bandwidth: 0.3}
}

// Mnemonic returns the configured ADABPI mnemonic.
func (p Params) Mnemonic() string {
	bc, qc, tc := p.components()
	return fmt.Sprintf("adabpi(%d, %d, %d, %s, %s, %s%s)", p.MinPeriod, p.MaxPeriod, p.AveragingLength,
		strconv.FormatFloat(p.HighpassPeriod, 'f', -1, 64),
		strconv.FormatFloat(p.SmoothingPeriod, 'f', -1, 64),
		strconv.FormatFloat(p.Bandwidth, 'f', -1, 64),
		core.ComponentTripleMnemonic(bc, qc, tc))
}

func (p Params) components() (entities.BarComponent, entities.QuoteComponent, entities.TradeComponent) {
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
	return bc, qc, tc
}
