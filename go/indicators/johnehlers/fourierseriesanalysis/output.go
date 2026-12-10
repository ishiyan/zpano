package fourierseriesanalysis

import (
	"bytes"
	"fmt"
)

// Output describes the outputs of the FourierSeriesAnalysis indicator.
type Output int

const (
	// Wave is the relative-power-weighted three-harmonic waveform.
	Wave Output = iota + 1
	// ROC is the scaled two-bar difference of Wave.
	ROC
	outputLast
)

const (
	waveStr    = "wave"
	rocStr     = "roc"
	unknownStr = "unknown"
)

// String implements the Stringer interface.
func (o Output) String() string {
	switch o {
	case Wave:
		return waveStr
	case ROC:
		return rocStr
	default:
		return unknownStr
	}
}

// IsKnown determines if this output is known.
func (o Output) IsKnown() bool {
	return o >= Wave && o < outputLast
}

// MarshalJSON implements the Marshaler interface.
func (o Output) MarshalJSON() ([]byte, error) {
	const (
		errFmt = "cannot marshal '%s': unknown Fourier series analysis output"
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
		errFmt = "cannot unmarshal '%s': unknown Fourier series analysis output"
		dqs    = "\""
	)

	trimmed := bytes.Trim(rawBytes, dqs)
	text := string(trimmed)

	switch text {
	case waveStr:
		*o = Wave
	case rocStr:
		*o = ROC
	default:
		return fmt.Errorf(errFmt, text)
	}

	return nil
}
