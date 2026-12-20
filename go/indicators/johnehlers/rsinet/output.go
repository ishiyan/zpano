package rsinet

import (
	"encoding/json"
	"fmt"
)

// Output describes the RSI NET outputs in display order.
type Output int

const (
	// MyRSI is the unsmoothed normalized gain/loss imbalance.
	MyRSI Output = iota + 1
	// NET is Kendall tau-a of recent MyRSI values against time.
	NET
)

// String implements the Stringer interface.
func (o Output) String() string {
	switch o {
	case MyRSI:
		return "myrsi"
	case NET:
		return "net"
	default:
		return "unknown"
	}
}

// IsKnown reports whether the output is known.
func (o Output) IsKnown() bool {
	return o >= MyRSI && o <= NET
}

// MarshalJSON encodes a known output as its name.
func (o Output) MarshalJSON() ([]byte, error) {
	if !o.IsKnown() {
		return nil, fmt.Errorf("cannot marshal unknown RSI NET output %d", int(o))
	}
	return json.Marshal(o.String())
}

// UnmarshalJSON decodes the name of an RSI NET output.
func (o *Output) UnmarshalJSON(data []byte) error {
	var name string
	if err := json.Unmarshal(data, &name); err != nil {
		return err
	}
	switch name {
	case "myrsi":
		*o = MyRSI
	case "net":
		*o = NET
	default:
		return fmt.Errorf("unknown RSI NET output %q", name)
	}
	return nil
}
