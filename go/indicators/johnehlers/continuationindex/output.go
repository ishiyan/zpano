package continuationindex

import (
	"encoding/json"
	"fmt"
)

// Output identifies a Continuation Index output.
type Output int

// Value identifies the scalar continuation value in [-1, 1] after priming.
const Value Output = iota + 1

// IsKnown reports whether the output is defined.
func (o Output) IsKnown() bool {
	return o == Value
}

// String returns the output name.
func (o Output) String() string {
	if o.IsKnown() {
		return "value"
	}
	return "unknown"
}

// MarshalJSON encodes the output name as a JSON string.
func (o Output) MarshalJSON() ([]byte, error) {
	if !o.IsKnown() {
		return nil, fmt.Errorf("unknown Continuation Index output: %d", o)
	}
	return json.Marshal(o.String())
}

// UnmarshalJSON decodes the output name from a JSON string.
func (o *Output) UnmarshalJSON(data []byte) error {
	var name string
	if err := json.Unmarshal(data, &name); err != nil {
		return err
	}
	if name != Value.String() {
		return fmt.Errorf("unknown Continuation Index output: %q", name)
	}
	*o = Value
	return nil
}
