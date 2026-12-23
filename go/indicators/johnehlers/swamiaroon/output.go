package swamiaroon

import (
	"encoding/json"
	"fmt"
)

// Output describes the Swami Aroon output.
type Output int

const (
	// Value is the binary Aroon heatmap column.
	Value Output = iota + 1
)

const valueStr = "value"

// String implements the Stringer interface.
func (o Output) String() string {
	if o == Value {
		return valueStr
	}
	return "unknown"
}

// IsKnown reports whether the output is recognized.
func (o Output) IsKnown() bool { return o == Value }

// MarshalJSON implements the Marshaler interface.
func (o Output) MarshalJSON() ([]byte, error) {
	if !o.IsKnown() {
		return nil, fmt.Errorf("cannot marshal unknown SWAARO output %d", int(o))
	}
	return json.Marshal(o.String())
}

// UnmarshalJSON implements the Unmarshaler interface.
func (o *Output) UnmarshalJSON(data []byte) error {
	var text string
	if err := json.Unmarshal(data, &text); err != nil {
		return err
	}
	if text != valueStr {
		return fmt.Errorf("cannot unmarshal unknown SWAARO output %q", text)
	}
	*o = Value
	return nil
}
