//nolint:testpackage
package swamiaroon

import (
	"encoding/json"
	"testing"
)

func TestOutput(t *testing.T) {
	t.Parallel()
	for _, testCase := range []struct {
		output Output
		text   string
		known  bool
	}{
		{Value, "value", true},
		{0, "unknown", false},
		{2, "unknown", false},
		{-1, "unknown", false},
	} {
		if testCase.output.String() != testCase.text || testCase.output.IsKnown() != testCase.known {
			t.Errorf("output %d has incorrect text or known status", int(testCase.output))
		}
		encoded, err := json.Marshal(testCase.output)
		if !testCase.known {
			if err == nil {
				t.Errorf("marshaled unknown output %d", int(testCase.output))
			}
			continue
		}
		if err != nil || string(encoded) != `"value"` {
			t.Fatalf("marshal Value = %s, %v", encoded, err)
		}
		var decoded Output
		if err := json.Unmarshal(encoded, &decoded); err != nil || decoded != Value {
			t.Fatalf("unmarshal %s = %d, %v", encoded, int(decoded), err)
		}
	}
	for _, input := range []string{`"unknown"`, `null`, `1`} {
		var decoded Output
		if err := json.Unmarshal([]byte(input), &decoded); err == nil {
			t.Errorf("unmarshaled unknown output %s", input)
		}
	}
}
