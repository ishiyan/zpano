package factory

import (
	"testing"

	"zpano/indicators/core"
)

func TestSwamiAroonFactory(t *testing.T) {
	t.Parallel()
	for _, testCase := range []struct{ params, mnemonic string }{
		{`{}`, "swaaro(8, 48)"},
		{`{"minPeriod":4,"maxPeriod":4}`, "swaaro(4, 4)"},
		{`{"maxPeriod":60}`, "swaaro(8, 60)"},
	} {
		indicator, err := New(core.SwamiAroon, testCase.params)
		if err != nil {
			t.Fatalf("%s: %v", testCase.params, err)
		}
		if got := indicator.Metadata().Mnemonic; got != testCase.mnemonic {
			t.Errorf("%s: got %q, want %q", testCase.params, got, testCase.mnemonic)
		}
	}
	for _, params := range []string{
		`{"minPeriod":3}`, `{"maxPeriod":61}`, `{"maxPeriod":7}`,
		`{"minPeriod":4.5}`, `{"minPeriod":true}`, `{"maxPeriod":null}`, `{"unknown":1}`,
	} {
		if _, err := New(core.SwamiAroon, params); err == nil {
			t.Errorf("expected factory to reject %s", params)
		}
	}
}
