package factory_test

import (
	"testing"

	"zpano/indicators/core"
	"zpano/indicators/factory"
)

func TestContinuationIndexFactory(t *testing.T) {
	t.Parallel()

	for _, tc := range []struct{ parameters, want string }{
		{`{}`, "coni(0.8, 8, 40)"},
		{`{"gamma":0,"length":1,"barComponent":"open"}`, "coni(0, 8, 1, o)"},
	} {
		indicator, err := factory.New(core.ContinuationIndex, tc.parameters)
		if err != nil {
			t.Fatal(err)
		}
		if got := indicator.Metadata().Mnemonic; got != tc.want {
			t.Fatalf("params %s: mnemonic %q, want %q", tc.parameters, got, tc.want)
		}
	}
	for _, invalid := range []string{
		`{"gamma":-0.1}`, `{"gamma":1}`, `{"gamma":false}`, `{"gamma":null}`, `{"order":0}`,
		`{"order":11}`, `{"order":1.5}`, `{"order":true}`, `{"length":0}`, `{"length":-1}`,
		`{"length":1.5}`, `{"length":true}`, `{"barComponent":"unsupported"}`,
	} {
		if _, err := factory.New(core.ContinuationIndex, invalid); err == nil {
			t.Errorf("expected error for params %s", invalid)
		}
	}
}
