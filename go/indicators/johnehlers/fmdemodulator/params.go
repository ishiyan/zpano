package fmdemodulator

import "fmt"

// Params configures Ehlers' FM Demodulator.
type Params struct {
	// Period is the positive integer smoother critical period (default 30).
	Period int
	// InputMode is close_open (default) or close_difference, fixed for the instance.
	InputMode string
}

// DefaultParams returns Ehlers' thirty-bar smoother and paired-input defaults.
func DefaultParams() *Params {
	return &Params{Period: 30, InputMode: "close_open"}
}

// Mnemonic builds the FMD mnemonic, including a non-default input mode.
func (p Params) Mnemonic() string {
	mode := ""
	if p.InputMode == "close_difference" {
		mode = ",close_difference"
	}
	return fmt.Sprintf("fmd(%d%s)", p.Period, mode)
}
