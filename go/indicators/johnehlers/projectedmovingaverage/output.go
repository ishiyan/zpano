package projectedmovingaverage

import (
	"bytes"
	"fmt"
)

// Output describes the outputs of the ProjectedMovingAverage indicator.
type Output int

const (
	// Value is the lag-compensated projected moving average: SMA + slope * length / 2.
	Value Output = iota + 1
	// Slope is the chronological linear-regression slope across the length-bar window.
	Slope
	// Prediction is the projected PMA forecast: PMA + 0.5 * (slope - slope[2]) * length.
	Prediction
	// SlopePrediction is the projected slope turning-point signal: 1.5 * slope - 0.5 * slope[4].
	SlopePrediction
	// Sma is the arithmetic mean across the length-bar price window.
	Sma
	outputLast
)

const (
	valueStr           = "value"
	slopeStr           = "slope"
	predictionStr      = "prediction"
	slopePredictionStr = "slopePrediction"
	smaStr             = "sma"
	unknownStr         = "unknown"
)

// String implements the Stringer interface.
func (o Output) String() string {
	switch o {
	case Value:
		return valueStr
	case Slope:
		return slopeStr
	case Prediction:
		return predictionStr
	case SlopePrediction:
		return slopePredictionStr
	case Sma:
		return smaStr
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
		errFmt = "cannot marshal '%s': unknown projected moving average output"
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
		errFmt = "cannot unmarshal '%s': unknown projected moving average output"
		dqs    = "\""
	)

	trimmed := bytes.Trim(rawBytes, dqs)
	text := string(trimmed)

	switch text {
	case valueStr:
		*o = Value
	case slopeStr:
		*o = Slope
	case predictionStr:
		*o = Prediction
	case slopePredictionStr:
		*o = SlopePrediction
	case smaStr:
		*o = Sma
	default:
		return fmt.Errorf(errFmt, text)
	}

	return nil
}
