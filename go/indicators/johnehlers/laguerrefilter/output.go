package laguerrefilter

import (
	"bytes"
	"fmt"
)

// Output describes the outputs of the LaguerreFilter indicator.
type Output int

const (
	// Value is the five-tap weighted Laguerre filter: (L0 + 4*L1 + 6*L2 + 4*L3 + L4) / 16.
	Value Output = iota + 1
	// UltimateSmoother is the companion L0 Ultimate Smoother stage.
	UltimateSmoother
	outputLast
)

const (
	valueStr            = "value"
	ultimateSmootherStr = "ultimateSmoother"
	unknownStr          = "unknown"
)

// String implements the Stringer interface.
func (o Output) String() string {
	switch o {
	case Value:
		return valueStr
	case UltimateSmoother:
		return ultimateSmootherStr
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
		errFmt = "cannot marshal '%s': unknown laguerre filter output"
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
		errFmt = "cannot unmarshal '%s': unknown laguerre filter output"
		dqs    = "\""
	)

	trimmed := bytes.Trim(rawBytes, dqs)
	text := string(trimmed)

	switch text {
	case valueStr:
		*o = Value
	case ultimateSmootherStr:
		*o = UltimateSmoother
	default:
		return fmt.Errorf(errFmt, text)
	}

	return nil
}
