package fisheradaptiverelativestrengthindex

import (
	"encoding/json"
	"fmt"
)

// Output identifies an output series of FARSI.
type Output int

const (
	// Value is the Fisher-transformed adaptive RSI.
	Value Output = iota + 1
	// DominantCycle is the dominant cycle estimate in bars.
	DominantCycle
	// LookbackLength is the number of changes used for the adaptive RSI.
	LookbackLength
)

var outputNames = [...]string{"value", "dominantCycle", "lookbackLength"}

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
		return nil, fmt.Errorf("unknown FARSI output: %d", o)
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
	return fmt.Errorf("unknown FARSI output: %q", name)
}

// FisherOutput holds the three values published on a single update.
type FisherOutput struct {
	Value, DominantCycle, LookbackLength float64
}
