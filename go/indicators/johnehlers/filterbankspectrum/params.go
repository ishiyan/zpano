package filterbankspectrum

import (
	"fmt"

	"zpano/entities"
	"zpano/indicators/core"
)

// Params describes parameters to create an instance of Ehlers' FilterBankSpectrum indicator.
//
// Explicit zero values are NOT substituted with defaults; use [DefaultParams]
// to obtain Ehlers' March 2008 article settings.
type Params struct {
	// MinPeriod is the shortest evaluated integer cycle period in bars (>= 8). Default: 8.
	MinPeriod int

	// MaxPeriod is the longest evaluated integer cycle period in bars (>= MinPeriod). Default: 50.
	MaxPeriod int

	// CentroidMinPeriod is the shortest integer period included in the 3 dB centroid ([MinPeriod, MaxPeriod]). Default: 10.
	CentroidMinPeriod int

	// HighpassPeriod is the single-pole high-pass filter cutoff period in bars (> 4.0). Default: 40.
	HighpassPeriod float64

	// MedianLength is the rolling median window length applied to raw centroid periods (>= 1). Default: 10.
	MedianLength int

	// Bandwidth is the steady-state fractional bandpass filter bandwidth in (0.0, 0.5]. Default: 0.15.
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

// DefaultParams returns a [Params] value populated with Ehlers' March 2008 article defaults.
func DefaultParams() *Params {
	return &Params{
		MinPeriod:         8,
		MaxPeriod:         50,
		CentroidMinPeriod: 10,
		HighpassPeriod:    40.0,
		MedianLength:      10,
		Bandwidth:         0.15,
	}
}

// FormatNumber formats a float parameter cleanly without negative zero.
func FormatNumber(value float64) string {
	if value == 0 {
		value = 0
	}
	return fmt.Sprintf("%g", value)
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
	return fmt.Sprintf("%s(%d, %d, %d, %s, %d, %s%s)",
		prefix,
		params.MinPeriod,
		params.MaxPeriod,
		params.CentroidMinPeriod,
		FormatNumber(params.HighpassPeriod),
		params.MedianLength,
		FormatNumber(params.Bandwidth),
		compSuffix,
	)
}

// Mnemonic returns the primary heatmap mnemonic for p.
func (p Params) Mnemonic() string {
	return formatMnemonic("fbs", p)
}

// DominantCycleMnemonic returns the dominant-cycle mnemonic for p.
func (p Params) DominantCycleMnemonic() string {
	return formatMnemonic("fbs-dc", p)
}

// SineMnemonic returns the tuned sine mnemonic for p.
func (p Params) SineMnemonic() string {
	return formatMnemonic("fbs-sine", p)
}

// CosineMnemonic returns the tuned cosine mnemonic for p.
func (p Params) CosineMnemonic() string {
	return formatMnemonic("fbs-cosine", p)
}
