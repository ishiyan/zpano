package swamiaroon

import "fmt"

// Params configures the displayed periods of Ehlers' Swami Aroon (SWAARO).
type Params struct {
	// MinPeriod is the first displayed period, at least four.
	MinPeriod int
	// MaxPeriod is the last displayed period, between MinPeriod and 60.
	MaxPeriod int
}

// DefaultParams returns the TradeStation display defaults.
func DefaultParams() *Params {
	return &Params{MinPeriod: 8, MaxPeriod: 48}
}

// Mnemonic returns the configured SWAARO mnemonic.
func (p Params) Mnemonic() string {
	return fmt.Sprintf("swaaro(%d, %d)", p.MinPeriod, p.MaxPeriod)
}
