package relativevigorindex

import (
	"encoding/json"
	"testing"
)

func TestOutputJSON(t *testing.T) {
	t.Parallel()
	for _, tc := range []struct {
		kind Output
		name string
	}{{Value, "value"}, {Signal, "signal"}} {
		if !tc.kind.IsKnown() || tc.kind.String() != tc.name {
			t.Fatalf("unexpected output kind: %v", tc.kind)
		}
		encoded, err := json.Marshal(tc.kind)
		if err != nil || string(encoded) != "\""+tc.name+"\"" {
			t.Fatalf("marshal %s: %s, %v", tc.name, encoded, err)
		}
		var decoded Output
		if err := json.Unmarshal(encoded, &decoded); err != nil || decoded != tc.kind {
			t.Fatalf("unmarshal %s: %v, %v", encoded, decoded, err)
		}
	}
	if _, err := json.Marshal(Output(0)); err == nil {
		t.Fatal("unknown output was accepted")
	}
	var decoded Output
	if err := json.Unmarshal([]byte("\"unknown\""), &decoded); err == nil {
		t.Fatal("unknown output name was accepted")
	}
}
