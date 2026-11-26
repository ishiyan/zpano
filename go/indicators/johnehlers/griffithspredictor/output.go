package griffithspredictor

import (
	"bytes"
	"fmt"
)

// Output describes the outputs of the GriffithsPredictor indicator.
type Output int

const (
	// Signal is the current AGC-normalized, band-limited input signal.
	Signal Output = iota + 1
	// Prediction is the multi-step adaptive LMS linear forecast barsForward bars ahead.
	Prediction
	outputLast
)

const (
	signalStr     = "signal"
	predictionStr = "prediction"
	unknownStr    = "unknown"
)

// String implements the Stringer interface.
func (o Output) String() string {
	switch o {
	case Signal:
		return signalStr
	case Prediction:
		return predictionStr
	default:
		return unknownStr
	}
}

// IsKnown determines if this output is known.
func (o Output) IsKnown() bool {
	return o >= Signal && o < outputLast
}

// MarshalJSON implements the Marshaler interface.
func (o Output) MarshalJSON() ([]byte, error) {
	const (
		errFmt = "cannot marshal '%s': unknown Griffiths predictor output"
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
		errFmt = "cannot unmarshal '%s': unknown Griffiths predictor output"
		dqs    = "\""
	)

	trimmed := bytes.Trim(rawBytes, dqs)
	text := string(trimmed)

	switch text {
	case signalStr:
		*o = Signal
	case predictionStr:
		*o = Prediction
	default:
		return fmt.Errorf(errFmt, text)
	}

	return nil
}
