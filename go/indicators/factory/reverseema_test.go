package factory

import (
	"testing"

	"zpano/indicators/core"
	"zpano/indicators/core/outputs/shape"
)

func TestReverseEmaFactory(t *testing.T) {
	t.Parallel()
	for _, example := range []struct{ params, mnemonic string }{
		{`{}`, "reema(0.1)"},
		{`{"alpha":0.5,"barComponent":"open"}`, "reema(0.5, o)"},
	} {
		indicator, err := New(core.ReverseEma, example.params)
		if err != nil {
			t.Fatal(err)
		}
		metadata := indicator.Metadata()
		if metadata.Identifier != core.ReverseEma || metadata.Mnemonic != example.mnemonic ||
			len(metadata.Outputs) != 1 || metadata.Outputs[0].Shape != shape.Scalar {
			t.Fatalf("unexpected factory metadata: %+v", metadata)
		}
	}
	for _, params := range []string{`{"alpha":0}`, `{"alpha":null}`, `{"alpha":"0.1"}`, `{"barComponent":"unknown"}`} {
		if _, err := New(core.ReverseEma, params); err == nil {
			t.Fatalf("factory accepted %s", params)
		}
	}
}
