package truncatedbandpassfilter

import (
	"bytes"
	"fmt"
)

// Output describes the two scalar outputs of Ehlers' Truncated Bandpass Filter indicator.
type Output int

const (
	// TruncatedBandpass is the bounded-history truncated bandpass filter output (Plot2 / BPT).
	TruncatedBandpass Output = iota + 1
	// Bandpass is the companion standard two-pole IIR bandpass filter output (Plot1 / BP).
	Bandpass
	outputLast
)

const (
	truncatedBandpassStr = "truncatedBandpass"
	bandpassStr          = "bandpass"
	unknownStr           = "unknown"
)

// String implements the Stringer interface.
func (o Output) String() string {
	switch o {
	case TruncatedBandpass:
		return truncatedBandpassStr
	case Bandpass:
		return bandpassStr
	default:
		return unknownStr
	}
}

// IsKnown determines if this output is known.
func (o Output) IsKnown() bool {
	return o >= TruncatedBandpass && o < outputLast
}

// MarshalJSON implements the Marshaler interface.
func (o Output) MarshalJSON() ([]byte, error) {
	const (
		doubleQuote = "\""
		errorFormat = "cannot marshal '%s': unknown truncated bandpass filter output"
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
		errorFormat = "cannot unmarshal '%s': unknown truncated bandpass filter output"
		doubleQuote = "\""
	)

	trimmed := bytes.Trim(rawBytes, doubleQuote)
	text := string(trimmed)

	switch text {
	case truncatedBandpassStr:
		*o = TruncatedBandpass
	case bandpassStr:
		*o = Bandpass
	default:
		return fmt.Errorf(errorFormat, text)
	}

	return nil
}
