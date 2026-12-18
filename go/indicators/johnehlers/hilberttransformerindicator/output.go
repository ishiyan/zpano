package hilberttransformerindicator

import (
	"encoding/json"
	"fmt"
)

// Output identifies an HTI scalar output.
type Output int

const (
	// Real identifies the peak-normalized roofing filter output.
	Real Output = iota + 1
	// Imaginary identifies the normalized quadrature, optionally smoothed.
	Imaginary
)

// IsKnown reports whether the output is defined.
func (o Output) IsKnown() bool {
	return o == Real || o == Imaginary
}

// String returns the output name.
func (o Output) String() string {
	switch o {
	case Real:
		return "real"
	case Imaginary:
		return "imaginary"
	default:
		return "unknown"
	}
}

// MarshalJSON encodes the output name as a JSON string.
func (o Output) MarshalJSON() ([]byte, error) {
	if !o.IsKnown() {
		return nil, fmt.Errorf("unknown Hilbert Transformer Indicator output: %d", o)
	}
	return json.Marshal(o.String())
}

// UnmarshalJSON decodes the output name from a JSON string.
func (o *Output) UnmarshalJSON(data []byte) error {
	var name string
	if err := json.Unmarshal(data, &name); err != nil {
		return err
	}
	switch name {
	case "real":
		*o = Real
	case "imaginary":
		*o = Imaginary
	default:
		return fmt.Errorf("unknown Hilbert Transformer Indicator output: %q", name)
	}
	return nil
}
