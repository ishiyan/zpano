package swamiswingwave

import (
	"encoding/json"
	"fmt"
)

// Output describes the registered Swami Swing Wave output.
type Output int

const (
	// Value is the swing-position heatmap column.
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
		return nil, fmt.Errorf("unknown SWASW output %d", o)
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
		return fmt.Errorf("unknown SWASW output %q", name)
	}
	*o = Value
	return nil
}
