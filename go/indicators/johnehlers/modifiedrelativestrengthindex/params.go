package modifiedrelativestrengthindex

import (
	"fmt"
	"strconv"

	"zpano/entities"
	"zpano/indicators/core"
)

// Params configures Ehlers' Modified Relative Strength Index.
type Params struct {
	// Length is the number of filtered changes (at least 1).
	Length int
	// HighpassPeriod is the real two-pole high-pass period (at least 5).
	HighpassPeriod float64
	// SmoothingPeriod is the real SuperSmoother period shared by both stages (at least 2).
	SmoothingPeriod float64
	// BarComponent selects the bar input. Zero defaults to Close.
	BarComponent entities.BarComponent
	// QuoteComponent selects the quote input. Zero defaults to Mid.
	QuoteComponent entities.QuoteComponent
	// TradeComponent selects the trade input. Zero defaults to Price.
	TradeComponent entities.TradeComponent
}

// DefaultParams returns Ehlers' Listing 7-5 defaults.
func DefaultParams() *Params {
	return &Params{Length: 10, HighpassPeriod: 48, SmoothingPeriod: 10}
}

func (p Params) withDefaultComponents() Params {
	if p.BarComponent == 0 {
		p.BarComponent = entities.DefaultBarComponent
	}
	if p.QuoteComponent == 0 {
		p.QuoteComponent = entities.DefaultQuoteComponent
	}
	if p.TradeComponent == 0 {
		p.TradeComponent = entities.DefaultTradeComponent
	}
	return p
}

// Mnemonic returns the configured Modified Relative Strength Index mnemonic.
func (p Params) Mnemonic() string {
	p = p.withDefaultComponents()
	highpassPeriod := strconv.FormatFloat(p.HighpassPeriod, 'f', -1, 64)
	smoothingPeriod := strconv.FormatFloat(p.SmoothingPeriod, 'f', -1, 64)
	suffix := core.ComponentTripleMnemonic(p.BarComponent, p.QuoteComponent, p.TradeComponent)
	return fmt.Sprintf("modrsi(%d, %s, %s%s)", p.Length, highpassPeriod, smoothingPeriod, suffix)
}
