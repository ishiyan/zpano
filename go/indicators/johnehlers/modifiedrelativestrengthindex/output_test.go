//nolint:testpackage
package modifiedrelativestrengthindex

import (
	"encoding/json"
	"testing"
)

func TestOutputString(t *testing.T) {
	t.Parallel()

	tests := []struct {
		output Output
		want   string
	}{
		{Value, "value"},
		{Output(0), "unknown"},
		{outputLast, "unknown"},
		{Output(99), "unknown"},
	}

	for _, testCase := range tests {
		if got := testCase.output.String(); got != testCase.want {
			t.Fatalf("Output(%d).String() = %q, want %q", testCase.output, got, testCase.want)
		}
	}
}

func TestOutputIsKnown(t *testing.T) {
	t.Parallel()

	tests := []struct {
		output Output
		want   bool
	}{
		{Value, true},
		{Output(0), false},
		{outputLast, false},
		{Output(-1), false},
	}

	for _, testCase := range tests {
		if got := testCase.output.IsKnown(); got != testCase.want {
			t.Fatalf("Output(%d).IsKnown() = %v, want %v", testCase.output, got, testCase.want)
		}
	}
}

func TestOutputMarshalJSON(t *testing.T) {
	t.Parallel()

	rawBytes, err := json.Marshal(Value)
	if err != nil {
		t.Fatalf("json.Marshal(Value) failed: %v", err)
	}
	if string(rawBytes) != `"value"` {
		t.Fatalf("json.Marshal(Value) = %s, want %q", string(rawBytes), `"value"`)
	}

	if _, err := json.Marshal(outputLast); err == nil {
		t.Fatal("expected error marshaling unknown Output")
	}
}

func TestOutputUnmarshalJSON(t *testing.T) {
	t.Parallel()

	var parsed Output
	if err := json.Unmarshal([]byte(`"value"`), &parsed); err != nil {
		t.Fatalf("json.Unmarshal valid failed: %v", err)
	}
	if parsed != Value {
		t.Fatalf("parsed = %v, want %v", parsed, Value)
	}

	if err := json.Unmarshal([]byte(`"invalid"`), &parsed); err == nil {
		t.Fatal("expected error unmarshaling invalid Output")
	}
}
