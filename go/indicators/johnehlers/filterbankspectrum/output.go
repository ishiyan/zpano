package filterbankspectrum

import (
	"bytes"
	"fmt"
)

// Output describes the outputs of the FilterBankSpectrum indicator.
type Output int

const (
	// Value is the filter bank spectrum heatmap column in dB.
	Value Output = iota + 1
	// DominantCycle is the median-smoothed centroid dominant cycle period estimate in bars.
	DominantCycle
	// Sine is the tuned bandpass sine oscillator output in price units.
	Sine
	// Cosine is the tuned bandpass cosine signal output in price units.
	Cosine
	outputLast
)

const (
	valueStr         = "value"
	dominantCycleStr = "dominantCycle"
	sineStr          = "sine"
	cosineStr        = "cosine"
	unknownStr       = "unknown"
)

// String implements the Stringer interface.
func (o Output) String() string {
	switch o {
	case Value:
		return valueStr
	case DominantCycle:
		return dominantCycleStr
	case Sine:
		return sineStr
	case Cosine:
		return cosineStr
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
		errFmt = "cannot marshal '%s': unknown filter bank spectrum output"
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
		errFmt = "cannot unmarshal '%s': unknown filter bank spectrum output"
		dqs    = "\""
	)

	trimmed := bytes.Trim(rawBytes, dqs)
	text := string(trimmed)

	switch text {
	case valueStr:
		*o = Value
	case dominantCycleStr:
		*o = DominantCycle
	case sineStr:
		*o = Sine
	case cosineStr:
		*o = Cosine
	default:
		return fmt.Errorf(errFmt, text)
	}

	return nil
}
