package correlationtrend

import (
	"bytes"
	"fmt"
)

// Output describes the outputs of the Correlation Trend indicator.
type Output int

const (
	// Value is the Pearson correlation of the trailing price window with increasing chronological time.
	Value Output = iota + 1
	outputLast
)

const (
	valueStr   = "value"
	unknownStr = "unknown"
)

// String implements the Stringer interface.
func (o Output) String() string {
	switch o {
	case Value:
		return valueStr
	default:
		return unknownStr
	}
}

// IsKnown determines if this output is known.
func (o Output) IsKnown() bool {
	return o >= Value && o < outputLast
}

// MarshalJSON implements the Marshaler interface.
func (o Output) MarshalJSON() ([]byte, error) {
	const (
		doubleQuote = "\""
		errorFormat = "cannot marshal '%s': unknown correlation trend output"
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
		errorFormat = "cannot unmarshal '%s': unknown correlation trend output"
		doubleQuote = "\""
	)

	trimmed := bytes.Trim(rawBytes, doubleQuote)
	text := string(trimmed)

	switch text {
	case valueStr:
		*o = Value
	default:
		return fmt.Errorf(errorFormat, text)
	}

	return nil
}
