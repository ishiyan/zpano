package swamimarketmode

import (
	"encoding/json"
	"fmt"
)

// Output describes the registered Swami Market Mode output.
type Output int

const (
	// Value is the categorical market-mode heatmap column.
	Value Output = iota + 1
)

// String returns the output name.
func (o Output) String() string {
	if o == Value {
		return "value"
	}
	return "unknown"
}

// IsKnown reports whether the output is registered.
func (o Output) IsKnown() bool { return o == Value }

// MarshalJSON encodes the output name.
func (o Output) MarshalJSON() ([]byte, error) {
	if !o.IsKnown() {
		return nil, fmt.Errorf("unknown SWAMAM output %d", o)
	}
	return json.Marshal(o.String())
}

// UnmarshalJSON decodes the output name.
func (o *Output) UnmarshalJSON(data []byte) error {
	var name string
	if err := json.Unmarshal(data, &name); err != nil {
		return err
	}
	if name != Value.String() {
		return fmt.Errorf("unknown SWAMAM output %q", name)
	}
	*o = Value
	return nil
}
