package ultimatechannel

import (
	"bytes"
	"fmt"
)

// Output describes the outputs of the UltimateChannel indicator.
type Output int

const (
	// Center is the Ultimate Smoother center line.
	Center Output = iota + 1
	// SmoothedTrueRange is the Ultimate Smoother smoothed true range (STR).
	SmoothedTrueRange
	// Upper is the upper channel line (center + numStrs * smoothedTrueRange).
	Upper
	// Lower is the lower channel line (center - numStrs * smoothedTrueRange).
	Lower
	// Band is the composite (lower, upper) price envelope band.
	Band
	outputLast
)

const (
	centerStr            = "center"
	smoothedTrueRangeStr = "smoothedTrueRange"
	upperStr             = "upper"
	lowerStr             = "lower"
	bandStr              = "band"
	unknownStr           = "unknown"
)

// String implements the Stringer interface.
func (o Output) String() string {
	switch o {
	case Center:
		return centerStr
	case SmoothedTrueRange:
		return smoothedTrueRangeStr
	case Upper:
		return upperStr
	case Lower:
		return lowerStr
	case Band:
		return bandStr
	default:
		return unknownStr
	}
}

// IsKnown determines if this output is known.
func (o Output) IsKnown() bool {
	return o >= Center && o < outputLast
}

// MarshalJSON implements the Marshaler interface.
func (o Output) MarshalJSON() ([]byte, error) {
	const (
		errFmt = "cannot marshal '%s': unknown ultimate channel output"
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
		errFmt = "cannot unmarshal '%s': unknown ultimate channel output"
		dqs    = "\""
	)

	trimmed := bytes.Trim(rawBytes, dqs)
	text := string(trimmed)

	switch text {
	case centerStr:
		*o = Center
	case smoothedTrueRangeStr:
		*o = SmoothedTrueRange
	case upperStr:
		*o = Upper
	case lowerStr:
		*o = Lower
	case bandStr:
		*o = Band
	default:
		return fmt.Errorf(errFmt, text)
	}

	return nil
}
