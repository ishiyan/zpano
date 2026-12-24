package reverseema

import (
	"encoding/json"
	"fmt"
)

// Output identifies an output series of REEMA.
type Output int

const (
	// Value is the difference between the forward EMA and the scaled final reverse stage.
	Value Output = iota + 1
)

// IsKnown reports whether the output kind is defined.
func (o Output) IsKnown() bool {
	return o == Value
}

// String returns the output kind's JSON name.
func (o Output) String() string {
	if o.IsKnown() {
		return "value"
	}
	return "unknown"
}

// MarshalJSON encodes the output kind by name.
func (o Output) MarshalJSON() ([]byte, error) {
	if !o.IsKnown() {
		return nil, fmt.Errorf("unknown REEMA output: %d", o)
	}
	return json.Marshal(o.String())
}

// UnmarshalJSON decodes the output kind by name.
func (o *Output) UnmarshalJSON(data []byte) error {
	var name string
	if err := json.Unmarshal(data, &name); err != nil {
		return err
	}
	if name != "value" {
		return fmt.Errorf("unknown REEMA output: %q", name)
	}
	*o = Value
	return nil
}
