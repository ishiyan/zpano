package movingaveragedifferencehann

import (
	"bytes"
	"fmt"
)

// Output describes the outputs of the MovingAverageDifferenceHann indicator.
type Output int

const (
	// Value is the difference of short and long Hann FIR filters expressed as a percentage of the long filter.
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
		errFmt = "cannot marshal '%s': unknown moving average difference hann output"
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
		errFmt = "cannot unmarshal '%s': unknown moving average difference hann output"
		dqc    = '"'
	)

	trimmed := bytes.Trim(rawBytes, string(dqc))
	switch string(trimmed) {
	case valueStr:
		*o = Value
	default:
		return fmt.Errorf(errFmt, string(rawBytes))
	}

	return nil
}
