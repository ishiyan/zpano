package empiricalmodedecomposition

import (
	"bytes"
	"fmt"
)

// Output describes the outputs of the EmpiricalModeDecomposition indicator.
type Output int

const (
	// Trend is the 2*period simple moving average of the band-pass component.
	Trend Output = iota + 1
	// AveragePeak is the 50-bar simple moving average of confirmed held band-pass peaks.
	AveragePeak
	// FractionAveragePeak is the upper mode threshold (fraction * averagePeak).
	FractionAveragePeak
	// AverageValley is the 50-bar simple moving average of confirmed held band-pass valleys.
	AverageValley
	// FractionAverageValley is the lower mode threshold (fraction * averageValley).
	FractionAverageValley
	outputLast
)

const (
	trendStr                 = "trend"
	averagePeakStr           = "averagePeak"
	fractionAveragePeakStr   = "fractionAveragePeak"
	averageValleyStr         = "averageValley"
	fractionAverageValleyStr = "fractionAverageValley"
	unknownStr               = "unknown"
)

// String implements the Stringer interface.
func (o Output) String() string {
	switch o {
	case Trend:
		return trendStr
	case AveragePeak:
		return averagePeakStr
	case FractionAveragePeak:
		return fractionAveragePeakStr
	case AverageValley:
		return averageValleyStr
	case FractionAverageValley:
		return fractionAverageValleyStr
	default:
		return unknownStr
	}
}

// IsKnown determines if this output is known.
func (o Output) IsKnown() bool {
	return o >= Trend && o < outputLast
}

// MarshalJSON implements the Marshaler interface.
func (o Output) MarshalJSON() ([]byte, error) {
	const (
		errFmt = "cannot marshal '%s': unknown empirical mode decomposition output"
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
		errFmt = "cannot unmarshal '%s': unknown empirical mode decomposition output"
		dqs    = "\""
	)

	trimmed := bytes.Trim(rawBytes, dqs)
	text := string(trimmed)

	switch text {
	case trendStr:
		*o = Trend
	case averagePeakStr:
		*o = AveragePeak
	case fractionAveragePeakStr:
		*o = FractionAveragePeak
	case averageValleyStr:
		*o = AverageValley
	case fractionAverageValleyStr:
		*o = FractionAverageValley
	default:
		return fmt.Errorf(errFmt, text)
	}

	return nil
}
