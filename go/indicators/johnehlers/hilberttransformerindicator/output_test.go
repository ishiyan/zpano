package hilberttransformerindicator

import (
	"encoding/json"
	"testing"
)

func TestOutput(t *testing.T) {
	for _, testCase := range []struct {
		kind Output
		text string
	}{{Real, "real"}, {Imaginary, "imaginary"}} {
		encoded, err := json.Marshal(testCase.kind)
		if err != nil || string(encoded) != "\""+testCase.text+"\"" || !testCase.kind.IsKnown() {
			t.Fatalf("invalid output encoding %s: %v", encoded, err)
		}
		var decoded Output
		if err := json.Unmarshal(encoded, &decoded); err != nil || decoded != testCase.kind {
			t.Fatalf("invalid decoded output %v: %v", decoded, err)
		}
	}
	unknown := Output(0)
	if unknown.IsKnown() || unknown.String() != "unknown" {
		t.Fatal("expected unknown output")
	}
	if _, err := json.Marshal(unknown); err == nil {
		t.Fatal("encoded unknown output")
	}
	if err := json.Unmarshal([]byte("\"unknown\""), &unknown); err == nil {
		t.Fatal("decoded unknown output")
	}
}
