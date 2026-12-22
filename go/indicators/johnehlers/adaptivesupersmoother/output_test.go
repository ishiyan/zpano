package adaptivesupersmoother

import (
	"encoding/json"
	"testing"
)

func TestOutputJSON(t *testing.T) {
	for _, test := range []struct {
		kind Output
		name string
	}{
		{SS, "ss"},
		{FixedSS, "fixedSs"},
		{Osc, "osc"},
		{Period, "period"},
	} {
		data, err := json.Marshal(test.kind)
		if err != nil || string(data) != `"`+test.name+`"` {
			t.Fatalf("marshal %s = %s, %v", test.name, data, err)
		}
		var kind Output
		if err := json.Unmarshal(data, &kind); err != nil || kind != test.kind {
			t.Fatalf("unmarshal %s = %v, %v", data, kind, err)
		}
	}
	if _, err := json.Marshal(Output(0)); err == nil {
		t.Fatal("zero output kind marshaled")
	}
	var kind Output
	if err := json.Unmarshal([]byte(`"unknown"`), &kind); err == nil {
		t.Fatal("unknown output kind unmarshaled")
	}
}
