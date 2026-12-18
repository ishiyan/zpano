package hilberttransformerindicator

import (
	"strconv"

	"zpano/entities"
	"zpano/indicators/core"
)

// Params configures Ehlers' Hilbert Transformer Indicator (HTI).
type Params struct {
	// HighpassPeriod is the high-pass cutoff in bars, at least 5. Default: 48.
	HighpassPeriod float64
	// SmoothingPeriod is the roofing SuperSmoother period in bars, at least 2. Default: 20.
	SmoothingPeriod float64
	// QuadraturePeriod is the final SuperSmoother period in bars, at least 2. Default: 10.
	QuadraturePeriod float64
	// SmoothImaginary applies the final SuperSmoother to normalized quadrature. Default: true.
	SmoothImaginary bool
	// BarComponent selects the bar input, defaulting to Close.
	BarComponent entities.BarComponent
	// QuoteComponent selects the quote input, defaulting to Mid.
	QuoteComponent entities.QuoteComponent
	// TradeComponent selects the trade input, defaulting to Price.
	TradeComponent entities.TradeComponent
}

// DefaultParams returns the defaults from Chapter 14, Listing 14-3.
func DefaultParams() *Params {
	return &Params{HighpassPeriod: 48, SmoothingPeriod: 20, QuadraturePeriod: 10, SmoothImaginary: true}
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

// Mnemonic builds the indicator mnemonic for p.
func (p Params) Mnemonic() string {
	p = p.withDefaultComponents()
	highpass := strconv.FormatFloat(p.HighpassPeriod, 'f', -1, 64)
	smoothing := strconv.FormatFloat(p.SmoothingPeriod, 'f', -1, 64)
	quadrature := strconv.FormatFloat(p.QuadraturePeriod, 'f', -1, 64)
	suffix := core.ComponentTripleMnemonic(p.BarComponent, p.QuoteComponent, p.TradeComponent)
	return "hti(" + highpass + ", " + smoothing + ", " + quadrature + ", " + strconv.FormatBool(p.SmoothImaginary) + suffix + ")"
}
