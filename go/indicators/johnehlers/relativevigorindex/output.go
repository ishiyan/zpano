package relativevigorindex

import (
	"encoding/json"
	"fmt"
)

// Output identifies the two scalar plots of the Relative Vigor Index.
type Output int

const (
	// Value is the ratio of summed filtered candle bodies to summed filtered ranges.
	Value Output = iota + 1
	// Signal is the selected FIR or one-bar lag signal of the ratio.
	Signal
)

// String returns the output name used for serialization.
func (o Output) String() string {
	switch o {
	case Value:
		return "value"
	case Signal:
		return "signal"
	default:
		return "unknown"
	}
}

// IsKnown reports whether the output kind is defined.
func (o Output) IsKnown() bool {
	return o == Value || o == Signal
}

// MarshalJSON encodes the output name.
func (o Output) MarshalJSON() ([]byte, error) {
	if !o.IsKnown() {
		return nil, fmt.Errorf("unknown Relative Vigor Index output: %d", o)
	}
	return json.Marshal(o.String())
}

// UnmarshalJSON decodes an output name.
func (o *Output) UnmarshalJSON(data []byte) error {
	var name string
	if err := json.Unmarshal(data, &name); err != nil {
		return err
	}
	switch name {
	case "value":
		*o = Value
	case "signal":
		*o = Signal
	default:
		return fmt.Errorf("unknown Relative Vigor Index output: %q", name)
	}
	return nil
}
