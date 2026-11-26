package griffithspredictor

import (
	"encoding/json"
	"fmt"

	"zpano/entities"
	"zpano/indicators/core"
)

// Mode selects the multi-step forecast shift recurrence for GriffithsPredictor.
type Mode int

const (
	// Article selects Ehlers' TASC January 2025 article single-shift recurrence (default).
	Article Mode = iota
	// TradeStation selects the local MESA / TradeStation listing recurrence with extra partial shift.
	TradeStation
	modeLast
)

const (
	articleModeStr      = "article"
	tradeStationModeStr = "tradestation"
	unknownModeStr      = "unknown"
)

// String implements the Stringer interface.
func (m Mode) String() string {
	switch m {
	case Article:
		return articleModeStr
	case TradeStation:
		return tradeStationModeStr
	default:
		return unknownModeStr
	}
}

// IsKnown reports whether m is a supported Mode variant.
func (m Mode) IsKnown() bool {
	return m >= Article && m < modeLast
}

// MarshalJSON implements json.Marshaler.
func (m Mode) MarshalJSON() ([]byte, error) {
	text := m.String()
	if text == unknownModeStr {
		return nil, fmt.Errorf("cannot marshal %q: unknown Griffiths predictor mode", text)
	}
	return json.Marshal(text)
}

// UnmarshalJSON implements json.Unmarshaler.
func (m *Mode) UnmarshalJSON(data []byte) error {
	var text string
	if err := json.Unmarshal(data, &text); err != nil {
		return fmt.Errorf("cannot unmarshal %s: predictorMode must be a JSON string", string(data))
	}
	switch text {
	case articleModeStr:
		*m = Article
		return nil
	case tradeStationModeStr:
		*m = TradeStation
		return nil
	default:
		return fmt.Errorf("cannot unmarshal %q: unknown Griffiths predictor mode", text)
	}
}

// Params describes parameters to create an instance of Ehlers' GriffithsPredictor indicator.
//
// Explicit zero values are NOT substituted with defaults; use [DefaultParams]
// to obtain Ehlers' January 2025 article settings.
type Params struct {
	// LowerBound is the SuperSmoother low-pass cutoff period in [3, 199], < UpperBound. Default: 18.
	LowerBound int

	// UpperBound is the second-order high-pass cutoff period in [4, 200], > LowerBound. Default: 40.
	UpperBound int

	// Length is the Griffiths LMS adaptive filter tap count and reciprocal step size in [2, 200]. Default: 18.
	Length int

	// BarsForward is the multi-step recursive forecast horizon in [1, 200]. Default: 2.
	BarsForward int

	// PredictorMode selects the Article (default) or TradeStation shift recurrence.
	PredictorMode Mode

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

// DefaultParams returns a [Params] value populated with Ehlers' January 2025 article defaults.
func DefaultParams() *Params {
	return &Params{
		LowerBound:    18,
		UpperBound:    40,
		Length:        18,
		BarsForward:   2,
		PredictorMode: Article,
	}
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
	modeTag := ""
	if params.PredictorMode == TradeStation {
		modeTag = ", tradestation"
	}
	return fmt.Sprintf("%s(%d, %d, %d, %d%s%s)",
		prefix,
		params.LowerBound,
		params.UpperBound,
		params.Length,
		params.BarsForward,
		modeTag,
		compSuffix,
	)
}

// Mnemonic returns the primary signal mnemonic for p.
func (p Params) Mnemonic() string {
	return formatMnemonic("gp", p)
}

// PredictionMnemonic returns the prediction mnemonic for p.
func (p Params) PredictionMnemonic() string {
	return formatMnemonic("gp-pred", p)
}
