package hurstcoefficient

import (
	"bytes"
	"fmt"
)

// Output describes the outputs of the Hurst Coefficient indicator.
type Output int

const (
	// Value is the SuperSmoother-filtered Hurst coefficient estimate (2 minus fractal dimension).
	Value Output = iota + 1
	outputLast
)

const (
	valueStr   = "value"
	unknownStr = "unknown"
)

// String implements the Stringer interface.
func (out Output) String() string {
	switch out {
	case Value:
		return valueStr
	default:
		return unknownStr
	}
}

// IsKnown determines if this output is known.
func (out Output) IsKnown() bool {
	return out >= Value && out < outputLast
}

// MarshalJSON implements the Marshaler interface.
func (out Output) MarshalJSON() ([]byte, error) {
	const (
		errFmt = "cannot marshal '%s': unknown hurst coefficient output"
		extra  = 2
		dqc    = '"'
	)

	text := out.String()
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
func (out *Output) UnmarshalJSON(rawBytes []byte) error {
	const (
		errFmt = "cannot unmarshal '%s': unknown hurst coefficient output"
		dqs    = "\""
	)

	trimmed := bytes.Trim(rawBytes, dqs)
	text := string(trimmed)

	switch text {
	case valueStr:
		*out = Value
	default:
		return fmt.Errorf(errFmt, text)
	}

	return nil
}
