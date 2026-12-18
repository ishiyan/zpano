package evenbettersinewave

import (
	"encoding/json"
	"testing"
)

func TestOutputJSONRoundTrip(t *testing.T) {
	t.Parallel()

	data, err := json.Marshal(Value)
	if err != nil || string(data) != `"value"` || !Value.IsKnown() {
		t.Fatalf("marshal Value: %s, %v", data, err)
	}
	var output Output
	if err := json.Unmarshal(data, &output); err != nil || output != Value {
		t.Fatalf("unmarshal Value: %d, %v", output, err)
	}
	unknown := Output(0)
	if unknown.String() != "unknown" || unknown.IsKnown() {
		t.Fatal("expected undefined output")
	}
	if _, err := json.Marshal(unknown); err == nil {
		t.Fatal("expected marshal failure for undefined output")
	}
	if err := json.Unmarshal([]byte(`"unsupported"`), &output); err == nil || output != Value {
		t.Fatalf("invalid output replaced Value or was accepted: %d, %v", output, err)
	}
}
