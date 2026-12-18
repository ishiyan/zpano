package relativevigorindex

import "fmt"

// Params configures Ehlers' Relative Vigor Index.
type Params struct {
	// Length is the number of filtered body and range observations to sum, at least 1.
	Length int
	// TriggerMode is "fir" for the article's signal or "lag" for the book's signal.
	TriggerMode string
}

// DefaultParams returns Ehlers' defaults from the January 2002 article.
func DefaultParams() *Params {
	return &Params{Length: 10, TriggerMode: "fir"}
}

// Mnemonic builds the mnemonic from the length and trigger mode.
func (p Params) Mnemonic() string {
	return fmt.Sprintf("rvi(%d, %s)", p.Length, p.TriggerMode)
}
