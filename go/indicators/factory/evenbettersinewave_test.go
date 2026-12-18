package factory_test

import (
	"testing"

	"zpano/indicators/core"
	"zpano/indicators/factory"
)

func TestEvenBetterSinewaveFactory(t *testing.T) {
	t.Parallel()

	for _, tc := range []struct{ parameters, want string }{
		{`{}`, "ebs(40, 10)"},
		{`{"duration":40.5,"smoothingPeriod":10.5,"barComponent":"open"}`, "ebs(40.5, 10.5, o)"},
		{`{"smoothingPeriod":10.5}`, "ebs(40, 10.5)"},
	} {
		indicator, err := factory.New(core.EvenBetterSinewave, tc.parameters)
		if err != nil {
			t.Fatal(err)
		}
		if got := indicator.Metadata().Mnemonic; got != tc.want {
			t.Fatalf("params %s: mnemonic %q, want %q", tc.parameters, got, tc.want)
		}
	}
	for _, invalid := range []string{
		`{"duration":4}`, `{"smoothingPeriod":1}`, `{"smoothingPeriod":false}`,
		`{"duration":null}`, `{"duration":1e300}`, `{"tradeComponent":"unsupported"}`,
	} {
		if _, err := factory.New(core.EvenBetterSinewave, invalid); err == nil {
			t.Errorf("expected error for params %s", invalid)
		}
	}
}
