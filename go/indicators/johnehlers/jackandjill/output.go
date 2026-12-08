package jackandjill

import (
	"bytes"
	"fmt"
)

// Output describes the outputs of the JackAndJill indicator.
type Output int

const (
	// Jack is the closed-loop adaptive SuperSmoother line.
	Jack Output = iota + 1
	// Jill is the closed-loop contra-adaptive SuperSmoother line.
	Jill
	// Osc is the Jack minus Jill trend oscillator.
	Osc
	// Band is the envelope band spanned by Jack and Jill.
	Band
	outputLast
)

const (
	jackStr    = "jack"
	jillStr    = "jill"
	oscStr     = "osc"
	bandStr    = "band"
	unknownStr = "unknown"
)

// String implements the Stringer interface.
func (o Output) String() string {
	switch o {
	case Jack:
		return jackStr
	case Jill:
		return jillStr
	case Osc:
		return oscStr
	case Band:
		return bandStr
	default:
		return unknownStr
	}
}

// IsKnown determines if this output is known.
func (o Output) IsKnown() bool {
	return o >= Jack && o < outputLast
}

// MarshalJSON implements the Marshaler interface.
func (o Output) MarshalJSON() ([]byte, error) {
	const (
		errFmt = "cannot marshal '%s': unknown jack and jill output"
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
		errFmt = "cannot unmarshal '%s': unknown jack and jill output"
		dqs    = "\""
	)

	trimmed := bytes.Trim(rawBytes, dqs)
	text := string(trimmed)

	switch text {
	case jackStr:
		*o = Jack
	case jillStr:
		*o = Jill
	case oscStr:
		*o = Osc
	case bandStr:
		*o = Band
	default:
		return fmt.Errorf(errFmt, text)
	}

	return nil
}
