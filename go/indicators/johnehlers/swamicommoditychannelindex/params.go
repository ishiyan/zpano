package swamicommoditychannelindex

import "fmt"

// Params configures Ehlers' Swami Commodity Channel Index (SWACCI).
type Params struct {
	// MinPeriod is the shortest CCI period, at least two.
	MinPeriod int
	// MaxPeriod is the longest CCI period, at least MinPeriod.
	MaxPeriod int
	// Alpha is the EMA weight, greater than zero and at most one.
	Alpha float64
}

// DefaultParams returns the TradeStation defaults.
func DefaultParams() *Params {
	return &Params{MinPeriod: 12, MaxPeriod: 48, Alpha: 0.33}
}

// Mnemonic returns the configured SWACCI mnemonic.
func (p Params) Mnemonic() string {
	return fmt.Sprintf("swacci(%d, %d, %g)", p.MinPeriod, p.MaxPeriod, p.Alpha)
}
