package vosspredictivefilter

import (
	"bytes"
	"fmt"
)

// Output describes the two scalar outputs of Ehlers' Voss Predictive Filter indicator.
type Output int

const (
	// Voss is the multi-delay negative-feedback predictive filter output (Plot2 / Voss).
	Voss Output = iota + 1
	// Bandpass is the two-pole cycle bandpass filter output (Plot1 / Filt).
	Bandpass
	outputLast
)

const (
	vossStr     = "voss"
	bandpassStr = "bandpass"
	unknownStr  = "unknown"
)

// String implements the Stringer interface.
func (o Output) String() string {
	switch o {
	case Voss:
		return vossStr
	case Bandpass:
		return bandpassStr
	default:
		return unknownStr
	}
}

// IsKnown determines if this output is known.
func (o Output) IsKnown() bool {
	return o >= Voss && o < outputLast
}

// MarshalJSON implements the Marshaler interface.
func (o Output) MarshalJSON() ([]byte, error) {
	const (
		doubleQuote = "\""
		errorFormat = "cannot marshal '%s': unknown voss predictive filter output"
	)

	text := o.String()
	if text == unknownStr {
		return nil, fmt.Errorf(errorFormat, text)
	}

	return []byte(doubleQuote + text + doubleQuote), nil
}

// UnmarshalJSON implements the Unmarshaler interface.
func (o *Output) UnmarshalJSON(rawBytes []byte) error {
	const (
		errorFormat = "cannot unmarshal '%s': unknown voss predictive filter output"
		doubleQuote = "\""
	)

	trimmed := bytes.Trim(rawBytes, doubleQuote)
	text := string(trimmed)

	switch text {
	case vossStr:
		*o = Voss
	case bandpassStr:
		*o = Bandpass
	default:
		return fmt.Errorf(errorFormat, text)
	}

	return nil
}
