package autocorrelationreversals

import (
	"encoding/json"
	"fmt"

	"zpano/entities"
	"zpano/indicators/core"
)

// Source selects the high-pass cutoff source mode for AutoCorrelationReversals.
type Source int

const (
	// Book selects Cycle Analytics for Traders (2013), Listing 8-4 literal 48-bar high-pass cutoff (default).
	Book Source = iota
	// ConfiguredHighpass selects the research correction honoring the configured HighpassPeriod parameter.
	ConfiguredHighpass
	sourceLast
)

const (
	bookSourceStr               = "book"
	configuredHighpassSourceStr = "configured-highpass"
	unknownSourceStr            = "unknown"
)

// String implements the Stringer interface.
func (s Source) String() string {
	switch s {
	case Book:
		return bookSourceStr
	case ConfiguredHighpass:
		return configuredHighpassSourceStr
	default:
		return unknownSourceStr
	}
}

// IsKnown reports whether s is a supported Source variant.
func (s Source) IsKnown() bool {
	return s >= Book && s < sourceLast
}

// MarshalJSON implements json.Marshaler.
func (s Source) MarshalJSON() ([]byte, error) {
	text := s.String()
	if text == unknownSourceStr {
		return nil, fmt.Errorf("cannot marshal %q: unknown autocorrelation reversals source", text)
	}
	return json.Marshal(text)
}

// UnmarshalJSON implements json.Unmarshaler.
func (s *Source) UnmarshalJSON(data []byte) error {
	var text string
	if err := json.Unmarshal(data, &text); err != nil {
		return fmt.Errorf("cannot unmarshal %s: source must be a JSON string", string(data))
	}
	switch text {
	case bookSourceStr:
		*s = Book
		return nil
	case configuredHighpassSourceStr:
		*s = ConfiguredHighpass
		return nil
	default:
		return fmt.Errorf("cannot unmarshal %q: unknown autocorrelation reversals source", text)
	}
}

// Params describes parameters to create an instance of Ehlers' AutoCorrelationReversals indicator.
//
// Explicit zero values are NOT substituted with defaults because AveragingLength == 0 and
// SignChangeThreshold == 0 are valid configurations; use [DefaultParams] to obtain Ehlers'
// 2013 Book Listing 8-4 settings.
type Params struct {
	// MinLag is the first active correlation lag (>= 3). Default: 3.
	MinLag int `json:"minLag"`

	// MaxLag is the last active correlation lag (>= MinLag). Default: 48.
	MaxLag int `json:"maxLag"`

	// AveragingLength is the Pearson window length (>= 0; 0 selects lag-dependent M = lag). Default: 3.
	AveragingLength int `json:"averagingLength"`

	// HighpassPeriod is the two-pole roofing high-pass cutoff period in bars (>= 5.0). Default: 48.0.
	HighpassPeriod float64 `json:"highpassPeriod"`

	// SmoothingPeriod is the two-pole SuperSmoother cutoff period in bars (>= 2.0). Default: 10.0.
	SmoothingPeriod float64 `json:"smoothingPeriod"`

	// SignChangeThreshold is the strict crossing count threshold (>= 0; reversal triggers when count > threshold). Default: 24.
	SignChangeThreshold int `json:"signChangeThreshold"`

	// Source selects the literal 2013 book cutoff (default) or configured high-pass cutoff.
	Source Source `json:"source"`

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

// DefaultParams returns a [Params] value populated with Ehlers' 2013 Book Listing 8-4 defaults.
func DefaultParams() *Params {
	return &Params{
		MinLag:              3,
		MaxLag:              48,
		AveragingLength:     3,
		HighpassPeriod:      48.0,
		SmoothingPeriod:     10.0,
		SignChangeThreshold: 24,
		Source:              Book,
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
	sourceTag := ""
	if parameters.Source == ConfiguredHighpass {
		sourceTag = ", configured-highpass"
	}
	return fmt.Sprintf("%s(%d, %d, %d, %s, %s, %d%s%s)",
		prefix,
		parameters.MinLag,
		parameters.MaxLag,
		parameters.AveragingLength,
		FormatNumber(parameters.HighpassPeriod),
		FormatNumber(parameters.SmoothingPeriod),
		parameters.SignChangeThreshold,
		sourceTag,
		compSuffix,
	)
}

// Mnemonic returns the primary reversal mnemonic for p.
func (p Params) Mnemonic() string {
	return formatMnemonic("acr", p)
}

// SignChangesMnemonic returns the secondary crossing-count mnemonic for p.
func (p Params) SignChangesMnemonic() string {
	return formatMnemonic("acr-sc", p)
}
