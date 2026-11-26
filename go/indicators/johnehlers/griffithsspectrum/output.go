package griffithsspectrum

import (
	"bytes"
	"fmt"
)

// Output describes the outputs of the GriffithsSpectrum indicator.
type Output int

const (
	// Value is the normalized Griffiths all-pole spectrum heatmap column in [0, 1].
	Value Output = iota + 1
	// InstantaneousPeriod is the instantaneous cycle period at the peak of the smoothed spectrum in bars.
	InstantaneousPeriod
	outputLast
)

const (
	valueStr               = "value"
	instantaneousPeriodStr = "instantaneousPeriod"
	unknownStr             = "unknown"
)

// String implements the Stringer interface.
func (o Output) String() string {
	switch o {
	case Value:
		return valueStr
	case InstantaneousPeriod:
		return instantaneousPeriodStr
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
		errFmt = "cannot marshal '%s': unknown Griffiths spectrum output"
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
		errFmt = "cannot unmarshal '%s': unknown Griffiths spectrum output"
		dqs    = "\""
	)

	trimmed := bytes.Trim(rawBytes, dqs)
	text := string(trimmed)

	switch text {
	case valueStr:
		*o = Value
	case instantaneousPeriodStr:
		*o = InstantaneousPeriod
	default:
		return fmt.Errorf(errFmt, text)
	}

	return nil
}
