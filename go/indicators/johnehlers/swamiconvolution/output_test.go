package swamiconvolution

import (
	"encoding/json"
	"testing"
)

func TestOutput(t *testing.T) {
	t.Parallel()
	encoded, err := json.Marshal(Value)
	if err != nil || string(encoded) != `"value"` || !Value.IsKnown() {
		t.Fatalf("unexpected encoded output %s, error %v", encoded, err)
	}
	var output Output
	if err := json.Unmarshal(encoded, &output); err != nil || output != Value {
		t.Fatalf("unexpected decoded output %v, error %v", output, err)
	}
	if _, err := json.Marshal(Output(0)); err == nil {
		t.Fatal("expected rejection of unknown output")
	}
	if err := json.Unmarshal([]byte(`"unknown"`), &output); err == nil {
		t.Fatal("expected rejection of unknown output name")
	}
}
