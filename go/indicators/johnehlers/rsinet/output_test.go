package rsinet

import (
	"encoding/json"
	"testing"
)

func TestOutputJSON(t *testing.T) {
	t.Parallel()
	for _, testCase := range []struct {
		output Output
		name   string
	}{
		{MyRSI, "myrsi"},
		{NET, "net"},
	} {
		if !testCase.output.IsKnown() || testCase.output.String() != testCase.name {
			t.Fatalf("unexpected output name for %d: %s", int(testCase.output), testCase.output)
		}
		data, err := json.Marshal(testCase.output)
		if err != nil || string(data) != "\""+testCase.name+"\"" {
			t.Fatalf("marshal %s: %s %v", testCase.output, data, err)
		}
		var parsed Output
		if err := json.Unmarshal(data, &parsed); err != nil || parsed != testCase.output {
			t.Fatalf("unmarshal %s: %v %v", data, parsed, err)
		}
	}
	if _, err := json.Marshal(Output(0)); err == nil {
		t.Fatal("marshaled unknown output")
	}
	var parsed Output
	if err := json.Unmarshal([]byte(`"invalid"`), &parsed); err == nil {
		t.Fatal("unmarshaled unknown output")
	}
}
