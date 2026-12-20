package inversefisheradaptivestochastic

import (
	"encoding/json"
	"fmt"
)

// Output identifies an output series of IFAST.
type Output int

const (
	// Value is the inverse Fisher-transformed adaptive Stochastic.
	Value Output = iota + 1
	// Trigger is the previous transform attenuated to 90 percent.
	Trigger
	// DominantCycle is the dominant cycle estimate in bars.
	DominantCycle
	// LookbackLength is the number of roofed observations used for the adaptive Stochastic.
	LookbackLength
)

var outputNames = [...]string{"value", "trigger", "dominantCycle", "lookbackLength"}

// IsKnown reports whether the output kind is defined.
func (o Output) IsKnown() bool {
	return o >= Value && o <= LookbackLength
}

// String returns the output kind's JSON name.
func (o Output) String() string {
	if o.IsKnown() {
		return outputNames[o-Value]
	}
	return "unknown"
}

// MarshalJSON encodes the output kind by name.
func (o Output) MarshalJSON() ([]byte, error) {
	if !o.IsKnown() {
		return nil, fmt.Errorf("unknown IFAST output: %d", o)
	}
	return json.Marshal(o.String())
}

// UnmarshalJSON decodes the output kind by name.
func (o *Output) UnmarshalJSON(data []byte) error {
	var name string
	if err := json.Unmarshal(data, &name); err != nil {
		return err
	}
	for i, known := range outputNames {
		if name == known {
			*o = Value + Output(i)
			return nil
		}
	}
	return fmt.Errorf("unknown IFAST output: %q", name)
}

// InverseFisherOutput holds the four values published on a single update.
type InverseFisherOutput struct {
	Value, Trigger, DominantCycle, LookbackLength float64
}
