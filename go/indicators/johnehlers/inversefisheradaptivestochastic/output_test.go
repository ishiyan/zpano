package inversefisheradaptivestochastic

import (
	"encoding/json"
	"testing"
)

func TestOutput(t *testing.T) {
	for kind, name := range map[Output]string{Value: "value", Trigger: "trigger", DominantCycle: "dominantCycle", LookbackLength: "lookbackLength"} {
		data, err := json.Marshal(kind)
		var decoded Output
		if err != nil || string(data) != `"`+name+`"` ||
			json.Unmarshal(data, &decoded) != nil || decoded != kind || !kind.IsKnown() || kind.String() != name {
			t.Fatalf("cannot round-trip %s: %s, %v", name, data, err)
		}
	}
	var unknown Output
	if _, err := json.Marshal(unknown); err == nil || unknown.IsKnown() {
		t.Fatal("encoded an unknown output kind")
	}
	if err := json.Unmarshal([]byte(`"unknown"`), &unknown); err == nil {
		t.Fatal("decoded an unknown output kind")
	}
}
