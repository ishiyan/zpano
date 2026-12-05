package autotunefilter

import (
	"bytes"
	"fmt"
)

// Output describes the five scalar outputs of Ehlers' AutoTune Filter indicator.
type Output int

const (
	// Bandpass is the bandpass filter output tuned bar-by-bar to the dominant cycle.
	Bandpass Output = iota + 1
	// Roc is the two-bar rate of change of the bandpass output (BP - BP[2]).
	Roc
	// DominantCycle is the rate-limited dominant cycle period in bars (2 * argmin_lag(corr), +/- 2 per bar).
	DominantCycle
	// MinCorr is the minimum Pearson autocorrelation over lags 1..window.
	MinCorr
	// Filt is the two-pole highpass filtered input series.
	Filt
	outputLast
)

const (
	bandpassStr      = "bandpass"
	rocStr           = "roc"
	dominantCycleStr = "dominantCycle"
	minCorrStr       = "minCorr"
	filtStr          = "filt"
	unknownStr       = "unknown"
)

// String implements the Stringer interface.
func (o Output) String() string {
	switch o {
	case Bandpass:
		return bandpassStr
	case Roc:
		return rocStr
	case DominantCycle:
		return dominantCycleStr
	case MinCorr:
		return minCorrStr
	case Filt:
		return filtStr
	default:
		return unknownStr
	}
}

// IsKnown determines if this output is known.
func (o Output) IsKnown() bool {
	return o >= Bandpass && o < outputLast
}

// MarshalJSON implements the Marshaler interface.
func (o Output) MarshalJSON() ([]byte, error) {
	const (
		doubleQuote = "\""
		errorFormat = "cannot marshal '%s': unknown autotune filter output"
	)

	text := o.String()
	if text == unknownStr {
		return nil, fmt.Errorf(errorFormat, text)
	}

	return []byte(doubleQuote + text + doubleQuote), nil
}

// UnmarshalJSON implements the Unmarshaler interface.
func (o *Output) UnmarshalJSON(rawBytes []byte) error {
	const (
		errorFormat = "cannot unmarshal '%s': unknown autotune filter output"
		doubleQuote = "\""
	)

	trimmed := bytes.Trim(rawBytes, doubleQuote)
	text := string(trimmed)

	switch text {
	case bandpassStr:
		*o = Bandpass
	case rocStr:
		*o = Roc
	case dominantCycleStr:
		*o = DominantCycle
	case minCorrStr:
		*o = MinCorr
	case filtStr:
		*o = Filt
	default:
		return fmt.Errorf(errorFormat, text)
	}

	return nil
}
