package correlationangle

import (
	"bytes"
	"fmt"
)

// Output describes the four scalar outputs of Ehlers' Correlation Angle indicator.
type Output int

const (
	// Angle is the cycle phase angle in degrees [-180, 180] with 270-degree wrap guard.
	Angle Output = iota + 1
	// State is the market state flag (-1.0 downtrend, 0.0 cycle, +1.0 uptrend).
	State
	// Real is the Pearson correlation of the price window with a cosine reference.
	Real
	// Imag is the Pearson correlation of the price window with a negative-sine reference.
	Imag
	outputLast
)

const (
	angleStr   = "angle"
	stateStr   = "state"
	realStr    = "real"
	imagStr    = "imag"
	unknownStr = "unknown"
)

// String implements the Stringer interface.
func (o Output) String() string {
	switch o {
	case Angle:
		return angleStr
	case State:
		return stateStr
	case Real:
		return realStr
	case Imag:
		return imagStr
	default:
		return unknownStr
	}
}

// IsKnown determines if this output is known.
func (o Output) IsKnown() bool {
	return o >= Angle && o < outputLast
}

// MarshalJSON implements the Marshaler interface.
func (o Output) MarshalJSON() ([]byte, error) {
	const (
		doubleQuote = "\""
		errorFormat = "cannot marshal '%s': unknown correlation angle output"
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
		errorFormat = "cannot unmarshal '%s': unknown correlation angle output"
		doubleQuote = "\""
	)

	trimmed := bytes.Trim(rawBytes, doubleQuote)
	text := string(trimmed)

	switch text {
	case angleStr:
		*o = Angle
	case stateStr:
		*o = State
	case realStr:
		*o = Real
	case imagStr:
		*o = Imag
	default:
		return fmt.Errorf(errorFormat, text)
	}

	return nil
}
