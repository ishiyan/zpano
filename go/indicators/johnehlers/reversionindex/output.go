package reversionindex

import (
	"bytes"
	"fmt"
)

// Output describes the outputs of the ReversionIndex indicator.
type Output int

const (
	// Ratio is the normalized window displacement ratio in [-1, +1].
	Ratio Output = iota + 1
	// Smooth is the primary 2-pole SuperSmoother of Ratio.
	Smooth
	// Trigger is the faster trigger 2-pole SuperSmoother of Ratio.
	Trigger
	// Band is the envelope band spanned by Smooth and Trigger.
	Band
	outputLast
)

const (
	ratioStr   = "ratio"
	smoothStr  = "smooth"
	triggerStr = "trigger"
	bandStr    = "band"
	unknownStr = "unknown"
)

// String implements the Stringer interface.
func (o Output) String() string {
	switch o {
	case Ratio:
		return ratioStr
	case Smooth:
		return smoothStr
	case Trigger:
		return triggerStr
	case Band:
		return bandStr
	default:
		return unknownStr
	}
}

// IsKnown determines if this output is known.
func (o Output) IsKnown() bool {
	return o >= Ratio && o < outputLast
}

// MarshalJSON implements the Marshaler interface.
func (o Output) MarshalJSON() ([]byte, error) {
	const (
		errFmt = "cannot marshal '%s': unknown reversion index output"
		extra  = 2
		dqc    = '"'
	)

	text := o.String()
	if text == unknownStr {
		return nil, fmt.Errorf(errFmt, text)
	}

	buffer := make([]byte, 0, len(text)+extra)
	buffer = append(buffer, dqc)
	buffer = append(buffer, text...)
	buffer = append(buffer, dqc)

	return buffer, nil
}

// UnmarshalJSON implements the Unmarshaler interface.
func (o *Output) UnmarshalJSON(rawBytes []byte) error {
	const (
		errFmt = "cannot unmarshal '%s': unknown reversion index output"
		dqs    = "\""
	)

	trimmed := bytes.Trim(rawBytes, dqs)
	text := string(trimmed)

	switch text {
	case ratioStr:
		*o = Ratio
	case smoothStr:
		*o = Smooth
	case triggerStr:
		*o = Trigger
	case bandStr:
		*o = Band
	default:
		return fmt.Errorf(errFmt, text)
	}

	return nil
}
