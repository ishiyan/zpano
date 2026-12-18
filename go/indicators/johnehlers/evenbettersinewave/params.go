package evenbettersinewave

import (
	"strconv"

	"zpano/entities"
	"zpano/indicators/core"
)

// Params configures Ehlers' Even Better Sinewave (EBS).
type Params struct {
	// Duration is the high-pass cutoff period in bars. It must be finite and at least 5. Default: 40.
	Duration float64

	// SmoothingPeriod is the SuperSmoother period in bars. It must be finite and at least 2. Default: 10.
	SmoothingPeriod float64

	// BarComponent selects the bar input. If zero, Close is used and omitted from the mnemonic.
	BarComponent entities.BarComponent

	// QuoteComponent selects the quote input. If zero, Mid is used and omitted from the mnemonic.
	QuoteComponent entities.QuoteComponent

	// TradeComponent selects the trade input. If zero, Price is used and omitted from the mnemonic.
	TradeComponent entities.TradeComponent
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

// Mnemonic returns the indicator mnemonic for p.
func (p Params) Mnemonic() string {
	p = p.withDefaultComponents()
	duration := strconv.FormatFloat(p.Duration, 'f', -1, 64)
	smoothingPeriod := strconv.FormatFloat(p.SmoothingPeriod, 'f', -1, 64)
	suffix := core.ComponentTripleMnemonic(p.BarComponent, p.QuoteComponent, p.TradeComponent)
	return "ebs(" + duration + ", " + smoothingPeriod + suffix + ")"
}

// DefaultParams returns the defaults from Ehlers' Chapter 12, Listing 12-1.
func DefaultParams() *Params {
	return &Params{Duration: 40, SmoothingPeriod: 10}
}
