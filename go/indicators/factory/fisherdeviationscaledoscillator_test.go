package factory

import (
	"testing"

	"zpano/indicators/core"
)

func TestFisherDeviationScaledOscillatorFactory(t *testing.T) {
	t.Parallel()

	for _, test := range []struct {
		params string
		want   string
	}{
		{`{}`, "fdso(40)"},
		{`{"period":41,"barComponent":"median"}`, "fdso(41, hl/2)"},
		{`{"barComponent":"median"}`, "fdso(40, hl/2)"},
	} {
		indicator, err := New(core.FisherDeviationScaledOscillator, test.params)
		if err != nil {
			t.Fatalf("params %s: %v", test.params, err)
		}
		if got := indicator.Metadata().Mnemonic; got != test.want {
			t.Errorf("params %s: mnemonic %q, want %q", test.params, got, test.want)
		}
	}

	for _, params := range []string{`{"period":0}`, `{"period":40.5}`, `{"period":null}`, `{"tradeComponent":"unknown"}`, `{"unknown":1}`} {
		if _, err := New(core.FisherDeviationScaledOscillator, params); err == nil {
			t.Errorf("params %s: expected an error", params)
		}
	}
}
