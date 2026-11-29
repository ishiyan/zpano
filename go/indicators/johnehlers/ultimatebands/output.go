package ultimatebands

import (
	"bytes"
	"fmt"
)

// Output describes the outputs of the UltimateBands indicator.
type Output int

const (
	// Center is the Ultimate Smoother center line.
	Center Output = iota + 1
	// StandardDeviation is the root-mean-square of same-bar smoother residuals.
	StandardDeviation
	// Upper is the upper band (center + numStandardDeviations * standardDeviation).
	Upper
	// Lower is the lower band (center - numStandardDeviations * standardDeviation).
	Lower
	// Band is the composite (lower, upper) price envelope band.
	Band
	outputLast
)

const (
	centerStr            = "center"
	standardDeviationStr = "standardDeviation"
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
	case StandardDeviation:
		return standardDeviationStr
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
		errFmt = "cannot marshal '%s': unknown ultimate bands output"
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
		errFmt = "cannot unmarshal '%s': unknown ultimate bands output"
		dqs    = "\""
	)

	trimmed := bytes.Trim(rawBytes, dqs)
	text := string(trimmed)

	switch text {
	case centerStr:
		*o = Center
	case standardDeviationStr:
		*o = StandardDeviation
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
