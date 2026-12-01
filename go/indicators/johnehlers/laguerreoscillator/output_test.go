//nolint:testpackage
package laguerreoscillator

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
		{Output(0), "unknown"},
		{Value, "value"},
		{outputLast, "unknown"},
		{Output(99), "unknown"},
	}

	for _, testCase := range tests {
		if got := testCase.output.String(); got != testCase.want {
			t.Errorf("Output(%d).String() = %q, want %q", testCase.output, got, testCase.want)
		}
	}
}

func TestOutputIsKnown(t *testing.T) {
	t.Parallel()

	if !Value.IsKnown() {
		t.Fatal("Value.IsKnown() = false, want true")
	}
	for _, invalid := range []Output{0, outputLast, Output(99), Output(-1)} {
		if invalid.IsKnown() {
			t.Errorf("Output(%d).IsKnown() = true, want false", invalid)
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
		t.Fatal("expected error marshaling unknown output")
	}
}

func TestOutputUnmarshalJSON(t *testing.T) {
	t.Parallel()

	var parsed Output
	if err := json.Unmarshal([]byte(`"value"`), &parsed); err != nil {
		t.Fatalf("json.Unmarshal(value) failed: %v", err)
	}
	if parsed != Value {
		t.Fatalf("parsed = %v, want %v", parsed, Value)
	}

	if err := json.Unmarshal([]byte(`"invalid"`), &parsed); err == nil {
		t.Fatal("expected error unmarshaling unknown output")
	}
}
