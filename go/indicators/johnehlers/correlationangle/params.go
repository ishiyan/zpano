package correlationangle

import (
	"fmt"

	"zpano/entities"
	"zpano/indicators/core"
)

// Params describes the parameters to create an instance of CorrelationAngle.
type Params struct {
	// Period is the correlation window length and assumed cycle period in bars (>= 1).
	// Default is 20.
	Period int `json:"period"`

	// InputPeriod is the synthetic sinusoid period in bars (>= 0.0; 0.0 uses actual input prices).
	// Default is 20.0.
	InputPeriod float64 `json:"inputPeriod"`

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

// DefaultParams returns a [Params] value populated with Ehlers' June 2020 TASC defaults.
func DefaultParams() *Params {
	return &Params{
		Period:      20,
		InputPeriod: 20.0,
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
		parameters.Period,
		FormatNumber(parameters.InputPeriod),
		compSuffix,
	)
}

// Mnemonic returns the primary phase-angle mnemonic for p.
func (p Params) Mnemonic() string {
	return formatMnemonic("cora", p)
}

// StateMnemonic returns the market-state mnemonic for p.
func (p Params) StateMnemonic() string {
	return formatMnemonic("cora-state", p)
}

// RealMnemonic returns the cosine-correlation (real) mnemonic for p.
func (p Params) RealMnemonic() string {
	return formatMnemonic("cora-real", p)
}

// ImagMnemonic returns the negative-sine-correlation (imaginary) mnemonic for p.
func (p Params) ImagMnemonic() string {
	return formatMnemonic("cora-imag", p)
}
