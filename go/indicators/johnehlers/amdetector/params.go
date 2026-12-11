package amdetector

import "fmt"

// Params configures the complete envelope and averaging windows of AMD.
type Params struct {
	// EnvelopeLength is the positive integer number of differences per maximum (default 4).
	EnvelopeLength int
	// AverageLength is the positive integer number of complete envelopes per average (default 8).
	AverageLength int
	// InputMode is close_open (default) or close_difference, fixed for the instance.
	InputMode string
}

// DefaultParams returns Ehlers' article defaults.
func DefaultParams() *Params {
	return &Params{EnvelopeLength: 4, AverageLength: 8, InputMode: "close_open"}
}

// Mnemonic builds the AMD mnemonic, including a non-default input mode.
func (p Params) Mnemonic() string {
	mode := ""
	if p.InputMode == "close_difference" {
		mode = ",close_difference"
	}
	return fmt.Sprintf("amd(%d,%d%s)", p.EnvelopeLength, p.AverageLength, mode)
}
