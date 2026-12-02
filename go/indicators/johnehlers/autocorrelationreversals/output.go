package autocorrelationreversals

import (
	"bytes"
	"fmt"
)

// Output describes the outputs of the Autocorrelation Reversals indicator.
type Output int

const (
	// Reversal is the binary reversal pulse (1.0 when sign changes exceed threshold, else 0.0).
	Reversal Output = iota + 1
	// SignChanges is the count of active lags whose mapped correlation strictly crossed 0.5.
	SignChanges
	outputLast
)

const (
	reversalStr    = "reversal"
	signChangesStr = "signChanges"
	unknownStr     = "unknown"
)

// String implements the Stringer interface.
func (o Output) String() string {
	switch o {
	case Reversal:
		return reversalStr
	case SignChanges:
		return signChangesStr
	default:
		return unknownStr
	}
}

// IsKnown determines if this output is known.
func (o Output) IsKnown() bool {
	return o >= Reversal && o < outputLast
}

// MarshalJSON implements the Marshaler interface.
func (o Output) MarshalJSON() ([]byte, error) {
	const (
		dqs    = "\""
		errFmt = "cannot marshal '%s': unknown autocorrelation reversals output"
	)

	text := o.String()
	if text == unknownStr {
		return nil, fmt.Errorf(errFmt, text)
	}

	return []byte(dqs + text + dqs), nil
}

// UnmarshalJSON implements the Unmarshaler interface.
func (o *Output) UnmarshalJSON(rawBytes []byte) error {
	const (
		errFmt = "cannot unmarshal '%s': unknown autocorrelation reversals output"
		dqs    = "\""
	)

	trimmed := bytes.Trim(rawBytes, dqs)
	text := string(trimmed)

	switch text {
	case reversalStr:
		*o = Reversal
	case signChangesStr:
		*o = SignChanges
	default:
		return fmt.Errorf(errFmt, text)
	}

	return nil
}
