package adaptivesupersmoother

import (
	"encoding/json"
	"fmt"
)

// Output describes the four scalar outputs of Ehlers' Adaptive SuperSmoother.
type Output int

const (
	// SS is the adaptive SuperSmoother line.
	SS Output = iota + 1
	// FixedSS is the fixed-period SuperSmoother line.
	FixedSS
	// Osc is the adaptive line minus the fixed-period line.
	Osc
	// Period is the tuned critical period for the next sample.
	Period
	outputLast
)

var outputNames = [...]string{"unknown", "ss", "fixedSs", "osc", "period"}

// IsKnown reports whether o is a defined output kind.
func (o Output) IsKnown() bool {
	return o >= SS && o < outputLast
}

// String returns the output's name.
func (o Output) String() string {
	if !o.IsKnown() {
		return outputNames[0]
	}

	return outputNames[o]
}

// MarshalJSON encodes the output's name.
func (o Output) MarshalJSON() ([]byte, error) {
	if !o.IsKnown() {
		return nil, fmt.Errorf("unknown adaptive super smoother output: %d", o)
	}

	return json.Marshal(o.String())
}

// UnmarshalJSON decodes the output's name.
func (o *Output) UnmarshalJSON(data []byte) error {
	var name string
	if err := json.Unmarshal(data, &name); err != nil {
		return err
	}
	for kind := SS; kind < outputLast; kind++ {
		if name == kind.String() {
			*o = kind

			return nil
		}
	}

	return fmt.Errorf("unknown adaptive super smoother output: %q", name)
}
