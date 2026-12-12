package reversionindex

import (
	"fmt"

	"zpano/entities"
	"zpano/indicators/core"
)

const (
	defaultLength        = 20
	defaultSmoothPeriod  = 8.0
	defaultTriggerPeriod = 4.0
)

// Params describes parameters to create an instance of Ehlers' Reversion Index (REVI) indicator.
//
// Explicit zero values are NOT substituted with defaults (Length < 1 and SmoothPeriod/TriggerPeriod <= 0 are invalid);
// use [DefaultParams] to obtain Ehlers' January 2026 TASC article settings.
type Params struct {
	// Length is the number of 1-bar differences in the displacement window (>= 1, requiring Length + 1 samples). Default: 20.
	Length int `json:"length"`

	// SmoothPeriod is the critical period of the primary 2-pole SuperSmoother (> 0). Default: 8.0.
	SmoothPeriod float64 `json:"smoothPeriod"`

	// TriggerPeriod is the critical period of the faster trigger 2-pole SuperSmoother (> 0). Default: 4.0.
	TriggerPeriod float64 `json:"triggerPeriod"`

	// BarComponent indicates the component of a bar to use when updating the indicator with a bar sample.
	//
	// If zero, the default (BarClosePrice) is used and the component is not shown in the indicator mnemonic.
	BarComponent entities.BarComponent `json:"barComponent"`

	// QuoteComponent indicates the component of a quote to use when updating the indicator with a quote sample.
	//
	// If zero, the default (QuoteMidPrice) is used and the component is not shown in the indicator mnemonic.
	QuoteComponent entities.QuoteComponent `json:"quoteComponent"`

	// TradeComponent indicates the component of a trade to use when updating the indicator with a trade sample.
	//
	// If zero, the default (TradePrice) is used and the component is not shown in the indicator mnemonic.
	TradeComponent entities.TradeComponent `json:"tradeComponent"`
}

// DefaultParams returns a [Params] value populated with Ehlers' January 2026 TASC defaults.
func DefaultParams() *Params {
	return &Params{
		Length:        defaultLength,
		SmoothPeriod:  defaultSmoothPeriod,
		TriggerPeriod: defaultTriggerPeriod,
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
		"%s(%d, %s, %s%s)",
		prefix,
		params.Length,
		formatNumber(params.SmoothPeriod),
		formatNumber(params.TriggerPeriod),
		compSuffix,
	)
}

// Mnemonic returns the primary reversion ratio mnemonic for p.
func (p Params) Mnemonic() string {
	return formatMnemonic("revi", p)
}

// SmoothMnemonic returns the primary SuperSmoother mnemonic for p.
func (p Params) SmoothMnemonic() string {
	return formatMnemonic("revi-smooth", p)
}

// TriggerMnemonic returns the faster trigger SuperSmoother mnemonic for p.
func (p Params) TriggerMnemonic() string {
	return formatMnemonic("revi-trigger", p)
}

// BandMnemonic returns the composite (Smooth, Trigger) band mnemonic for p.
func (p Params) BandMnemonic() string {
	return formatMnemonic("revi-band", p)
}
