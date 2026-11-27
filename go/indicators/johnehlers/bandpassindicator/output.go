package bandpassindicator

import (
	"bytes"
	"fmt"
)

// Output describes the outputs of the BandPassIndicator indicator.
type Output int

const (
	// Signal is the AGC-normalized band-pass resonator signal.
	Signal Output = iota + 1
	// Trigger is the high-passed leading trigger derived from the normalized signal.
	Trigger
	outputLast
)

const (
	signalStr  = "signal"
	triggerStr = "trigger"
	unknownStr = "unknown"
)

// String implements the Stringer interface.
func (o Output) String() string {
	switch o {
	case Signal:
		return signalStr
	case Trigger:
		return triggerStr
	default:
		return unknownStr
	}
}

// IsKnown determines if this output is known.
func (o Output) IsKnown() bool {
	return o >= Signal && o < outputLast
}

// MarshalJSON implements the Marshaler interface.
func (o Output) MarshalJSON() ([]byte, error) {
	const (
		errFmt = "cannot marshal '%s': unknown band-pass indicator output"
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
		errFmt = "cannot unmarshal '%s': unknown band-pass indicator output"
		dqs    = "\""
	)

	trimmed := bytes.Trim(rawBytes, dqs)
	text := string(trimmed)

	switch text {
	case signalStr:
		*o = Signal
	case triggerStr:
		*o = Trigger
	default:
		return fmt.Errorf(errFmt, text)
	}

	return nil
}
