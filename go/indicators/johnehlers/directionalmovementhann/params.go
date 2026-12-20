package directionalmovementhann

import "fmt"

// Params configures Directional Movement Hann.
type Params struct {
	// Length is the number of Hann taps and the inverse of the EMA gain. It must be at least 1. Default: 14.
	Length int
}

// DefaultParams returns Ehlers' default length of 14.
func DefaultParams() *Params {
	return &Params{Length: 14}
}

// Mnemonic returns the DMH mnemonic for the specified length.
func (p Params) Mnemonic() string {
	return fmt.Sprintf("dmh(%d)", p.Length)
}
