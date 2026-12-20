package inversefishercybercycle

import (
	"encoding/json"
	"testing"
)

func TestOutputStringAndIsKnown(t *testing.T) {
	t.Parallel()
	if !Value.IsKnown() || Value.String() != "value" {
		t.Fatal("Value must be a known output named value")
	}
	for _, unknown := range []Output{0, 2, 99} {
		if unknown.IsKnown() || unknown.String() != "unknown" {
			t.Fatalf("unexpected output classification: %d", unknown)
		}
	}
}

func TestOutputJSON(t *testing.T) {
	t.Parallel()
	data, err := json.Marshal(Value)
	if err != nil || string(data) != `"value"` {
		t.Fatalf("marshal Value: %s, %v", data, err)
	}
	var output Output
	if err := json.Unmarshal(data, &output); err != nil || output != Value {
		t.Fatalf("unmarshal Value: %v, %v", output, err)
	}
	if _, err := json.Marshal(Output(0)); err == nil {
		t.Fatal("marshal accepted an unknown output")
	}
	for _, invalid := range []string{`"unknown"`, `1`, `null`} {
		if err := json.Unmarshal([]byte(invalid), &output); err == nil || output != Value {
			t.Fatalf("unmarshal accepted %s or changed the output", invalid)
		}
	}
}
