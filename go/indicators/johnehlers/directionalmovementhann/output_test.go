package directionalmovementhann

import (
	"encoding/json"
	"testing"
)

func TestOutputJSON(t *testing.T) {
	t.Parallel()
	data, err := json.Marshal(Value)
	if err != nil || string(data) != `"value"` || !Value.IsKnown() || Value.String() != "value" {
		t.Fatalf("unexpected output encoding: %s, %v", data, err)
	}
	var output Output
	if err := json.Unmarshal(data, &output); err != nil || output != Value {
		t.Fatalf("unmarshal Value: %v, %v", output, err)
	}
	if unknown := Output(0); unknown.IsKnown() || unknown.String() != "unknown" {
		t.Fatal("zero should be an unknown output")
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
