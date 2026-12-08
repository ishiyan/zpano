//nolint:testpackage
package truncatedbandpassfilter

import "testing"

func TestOutputString(t *testing.T) {
	t.Parallel()

	tests := []struct {
		output Output
		text   string
	}{
		{TruncatedBandpass, truncatedBandpassStr},
		{Bandpass, bandpassStr},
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
		{TruncatedBandpass, true},
		{Bandpass, true},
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
		{TruncatedBandpass, doubleQuote + truncatedBandpassStr + doubleQuote, true},
		{Bandpass, doubleQuote + bandpassStr + doubleQuote, true},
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

	tests := []struct {
		output    Output
		jsonText  string
		succeeded bool
	}{
		{TruncatedBandpass, doubleQuote + truncatedBandpassStr + doubleQuote, true},
		{Bandpass, doubleQuote + bandpassStr + doubleQuote, true},
		{Output(0), doubleQuote + unknownStr + doubleQuote, false},
		{Output(0), doubleQuote + "foobar" + doubleQuote, false},
	}

	for _, testCase := range tests {
		var decoded Output
		err := decoded.UnmarshalJSON([]byte(testCase.jsonText))
		if err != nil && testCase.succeeded {
			t.Errorf("UnmarshalJSON(%v): expected success '%v', got error %v", testCase.jsonText, testCase.output, err)
			continue
		}
		if err == nil && !testCase.succeeded {
			t.Errorf("UnmarshalJSON(%v): expected error, got success", testCase.jsonText)
			continue
		}
		if decoded != testCase.output {
			t.Errorf("UnmarshalJSON(%v): expected '%v', actual '%v'", testCase.jsonText, testCase.output, decoded)
		}
	}
}
