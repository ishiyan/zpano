//nolint:dupl
package griffithsdominantcycle

import (
	"bytes"
	"fmt"
)

// Output describes the outputs of the GriffithsDominantCycle indicator.
type Output int

const (
	// Value is the slew-limited dominant cycle period in bars.
	Value Output = iota + 1
	outputLast
)

const (
	valueStr   = "value"
	unknownStr = "unknown"
)

// String implements the Stringer interface.
func (output Output) String() string {
	switch output {
	case Value:
		return valueStr
	default:
		return unknownStr
	}
}

// IsKnown determines if this output is known.
func (output Output) IsKnown() bool {
	return output >= Value && output < outputLast
}

// MarshalJSON implements the Marshaler interface.
func (output Output) MarshalJSON() ([]byte, error) {
	const (
		errFmt = "cannot marshal '%s': unknown Griffiths dominant cycle output"
		extra  = 2
		dqc    = '"'
	)

	text := output.String()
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
func (output *Output) UnmarshalJSON(rawBytes []byte) error {
	const (
		errFmt = "cannot unmarshal '%s': unknown Griffiths dominant cycle output"
		dqs    = "\""
	)

	trimmed := bytes.Trim(rawBytes, dqs)
	text := string(trimmed)

	switch text {
	case valueStr:
		*output = Value
	default:
		return fmt.Errorf(errFmt, text)
	}

	return nil
}
