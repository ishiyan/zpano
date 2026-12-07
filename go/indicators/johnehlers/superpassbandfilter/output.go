package superpassbandfilter

import (
	"bytes"
	"fmt"
)

// Output describes the outputs of the SuperPassbandFilter indicator.
type Output int

const (
	// Passband is the two-EMA difference passband waveform.
	Passband Output = iota + 1
	// Rms is the positive root-mean-square trigger level (+RMS).
	Rms
	// NegativeRms is the negative root-mean-square trigger level (-RMS).
	NegativeRms
	// Band is the composite (-RMS, +RMS) trigger envelope band.
	Band
	outputLast
)

const (
	passbandStr    = "passband"
	rmsStr         = "rms"
	negativeRmsStr = "negativeRms"
	bandStr        = "band"
	unknownStr     = "unknown"
)

// String implements the Stringer interface.
func (o Output) String() string {
	switch o {
	case Passband:
		return passbandStr
	case Rms:
		return rmsStr
	case NegativeRms:
		return negativeRmsStr
	case Band:
		return bandStr
	default:
		return unknownStr
	}
}

// IsKnown determines if this output is known.
func (o Output) IsKnown() bool {
	return o >= Passband && o < outputLast
}

// MarshalJSON implements the Marshaler interface.
func (o Output) MarshalJSON() ([]byte, error) {
	const (
		errFmt = "cannot marshal '%s': unknown super passband filter output"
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
		errFmt = "cannot unmarshal '%s': unknown super passband filter output"
		dqs    = "\""
	)

	trimmed := bytes.Trim(rawBytes, dqs)
	text := string(trimmed)

	switch text {
	case passbandStr:
		*o = Passband
	case rmsStr:
		*o = Rms
	case negativeRmsStr:
		*o = NegativeRms
	case bandStr:
		*o = Band
	default:
		return fmt.Errorf(errFmt, text)
	}

	return nil
}
