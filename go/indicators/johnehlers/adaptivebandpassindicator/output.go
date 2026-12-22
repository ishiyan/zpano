package adaptivebandpassindicator

import (
	"encoding/json"
	"fmt"
)

// Output identifies an output series of ADABPI.
type Output int

const (
	// Signal is the normalized resonator output.
	Signal Output = iota + 1
	// Trigger is 0.9 times the previous signal.
	Trigger
	// DominantCycle is the dominant cycle estimate in bars.
	DominantCycle
	// TunedPeriod is the resonator's period in bars.
	TunedPeriod
)

var outputNames = [...]string{"signal", "trigger", "dominantCycle", "tunedPeriod"}

// IsKnown reports whether the output kind is defined.
func (o Output) IsKnown() bool {
	return o >= Signal && o <= TunedPeriod
}

// String returns the output kind's JSON name.
func (o Output) String() string {
	if o.IsKnown() {
		return outputNames[o-Signal]
	}
	return "unknown"
}

// MarshalJSON encodes the output kind by name.
func (o Output) MarshalJSON() ([]byte, error) {
	if !o.IsKnown() {
		return nil, fmt.Errorf("unknown ADABPI output: %d", o)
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
			*o = Signal + Output(i)
			return nil
		}
	}
	return fmt.Errorf("unknown ADABPI output: %q", name)
}

// BandPassOutput holds the four values published on a single update.
type BandPassOutput struct {
	Signal, Trigger, DominantCycle, TunedPeriod float64
}
