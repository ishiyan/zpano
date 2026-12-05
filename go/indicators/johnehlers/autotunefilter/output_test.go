//nolint:testpackage
package autotunefilter

import "testing"

func TestOutputString(t *testing.T) {
	t.Parallel()

	tests := []struct {
		output Output
		text   string
	}{
		{Bandpass, bandpassStr},
		{Roc, rocStr},
		{DominantCycle, dominantCycleStr},
		{MinCorr, minCorrStr},
		{Filt, filtStr},
		{outputLast, unknownStr},
		{Output(0), unknownStr},
		{Output(9999), unknownStr},
		{Output(-9999), unknownStr},
	}

	for _, testCase := range tests {
		actual := testCase.output.String()
		if actual != testCase.text {
			t.Errorf("'%v'.String(): expected '%v', actual '%v'", testCase.output, testCase.text, actual)
		}
	}
}

func TestOutputIsKnown(t *testing.T) {
	t.Parallel()

	tests := []struct {
		output Output
		known  bool
	}{
		{Bandpass, true},
		{Roc, true},
		{DominantCycle, true},
		{MinCorr, true},
		{Filt, true},
		{outputLast, false},
		{Output(0), false},
		{Output(9999), false},
		{Output(-9999), false},
	}

	for _, testCase := range tests {
		actual := testCase.output.IsKnown()
		if actual != testCase.known {
			t.Errorf("'%v'.IsKnown(): expected '%v', actual '%v'", testCase.output, testCase.known, actual)
		}
	}
}

func TestOutputMarshalJSON(t *testing.T) {
	t.Parallel()

	const doubleQuote = "\""

	tests := []struct {
		output    Output
		jsonText  string
		succeeded bool
	}{
		{Bandpass, doubleQuote + bandpassStr + doubleQuote, true},
		{Roc, doubleQuote + rocStr + doubleQuote, true},
		{DominantCycle, doubleQuote + dominantCycleStr + doubleQuote, true},
		{MinCorr, doubleQuote + minCorrStr + doubleQuote, true},
		{Filt, doubleQuote + filtStr + doubleQuote, true},
		{outputLast, "", false},
		{Output(0), "", false},
		{Output(9999), "", false},
		{Output(-9999), "", false},
	}

	for _, testCase := range tests {
		encoded, err := testCase.output.MarshalJSON()
		if err != nil && testCase.succeeded {
			t.Errorf("'%v'.MarshalJSON(): expected success '%v', got error %v", testCase.output, testCase.jsonText, err)
			continue
		}
		if err == nil && !testCase.succeeded {
			t.Errorf("'%v'.MarshalJSON(): expected error, got success", testCase.output)
			continue
		}
		if string(encoded) != testCase.jsonText {
			t.Errorf("'%v'.MarshalJSON(): expected '%v', actual '%v'", testCase.output, testCase.jsonText, string(encoded))
		}
	}
}

func TestOutputUnmarshalJSON(t *testing.T) {
	t.Parallel()

	const doubleQuote = "\""

	var zero Output
	tests := []struct {
		expected  Output
		jsonText  string
		succeeded bool
	}{
		{Bandpass, doubleQuote + bandpassStr + doubleQuote, true},
		{Roc, doubleQuote + rocStr + doubleQuote, true},
		{DominantCycle, doubleQuote + dominantCycleStr + doubleQuote, true},
		{MinCorr, doubleQuote + minCorrStr + doubleQuote, true},
		{Filt, doubleQuote + filtStr + doubleQuote, true},
		{zero, doubleQuote + unknownStr + doubleQuote, false},
		{zero, doubleQuote + "foobar" + doubleQuote, false},
		{zero, "", false},
	}

	for _, testCase := range tests {
		var actual Output
		err := actual.UnmarshalJSON([]byte(testCase.jsonText))
		if err != nil && testCase.succeeded {
			t.Errorf("UnmarshalJSON('%v'): expected success '%v', got error %v", testCase.jsonText, testCase.expected, err)
			continue
		}
		if err == nil && !testCase.succeeded {
			t.Errorf("UnmarshalJSON('%v'): expected error, got '%v'", testCase.jsonText, actual)
			continue
		}
		if actual != testCase.expected {
			t.Errorf("UnmarshalJSON('%v'): expected '%v', actual '%v'", testCase.jsonText, testCase.expected, actual)
		}
	}
}
