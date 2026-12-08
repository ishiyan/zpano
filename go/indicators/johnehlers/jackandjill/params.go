package jackandjill

import (
	"fmt"

	"zpano/entities"
	"zpano/indicators/core"
)

const (
	defaultPeriod0   = 20.0
	defaultRmsLength = 81
)

// Params describes parameters to create an instance of Ehlers' Jack and Jill (JNJ) indicator.
//
// Explicit zero values are NOT substituted with defaults (Period0 < 2.0 and RmsLength < 1 are invalid);
// use [DefaultParams] to obtain Ehlers' December 2026 TASC article settings.
type Params struct {
	// Period0 is the base critical period in bars when normalized rate of change is zero (>= 2.0). Default: 20.0.
	Period0 float64

	// RmsLength is the rolling window length used to normalize 1-bar smoother differences by RMS (>= 1). Default: 81.
	RmsLength int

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

// DefaultParams returns a [Params] value populated with Ehlers' December 2026 defaults.
func DefaultParams() *Params {
	return &Params{
		Period0:   defaultPeriod0,
		RmsLength: defaultRmsLength,
	}
}

func formatNumber(number float64) string {
	if number == 0 {
		number = 0
	}
	return fmt.Sprintf("%.15g", number)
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
		"%s(%s, %d%s)",
		prefix,
		formatNumber(params.Period0),
		params.RmsLength,
		compSuffix,
	)
}

// Mnemonic returns the primary Jack smoother mnemonic for p.
func (p Params) Mnemonic() string {
	return formatMnemonic("jnj", p)
}

// JillMnemonic returns the contra-adaptive Jill smoother mnemonic for p.
func (p Params) JillMnemonic() string {
	return formatMnemonic("jnj-jill", p)
}

// OscMnemonic returns the Jack minus Jill oscillator mnemonic for p.
func (p Params) OscMnemonic() string {
	return formatMnemonic("jnj-osc", p)
}

// BandMnemonic returns the composite (Jack, Jill) band mnemonic for p.
func (p Params) BandMnemonic() string {
	return formatMnemonic("jnj-band", p)
}
