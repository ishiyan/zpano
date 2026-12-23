package factory

import (
	"testing"

	"zpano/indicators/core"
)

func TestSwamiStochasticFactory(t *testing.T) {
	t.Parallel()
	for _, tc := range []struct{ params, mnemonic string }{
		{`{}`, "swasto(2013, 5, 48, 10, 48)"},
		{`{"variant":"classic_2012"}`, "swasto(2012, 6, 48, 0.5, 0.2)"},
		{`{"minPeriod":2,"maxPeriod":2,"shortestCyclePeriod":10.5}`, "swasto(2013, 2, 2, 10.5, 48)"},
	} {
		indicator, err := New(core.SwamiStochastic, tc.params)
		if err != nil {
			t.Fatalf("%s: %v", tc.params, err)
		}
		if got := indicator.Metadata().Mnemonic; got != tc.mnemonic {
			t.Errorf("%s: got %q, want %q", tc.params, got, tc.mnemonic)
		}
	}
	for _, params := range []string{
		`{"variant":"unknown"}`, `{"minPeriod":1}`, `{"maxPeriod":4.5}`, `{"maxPeriod":null}`,
		`{"rangeAlpha":0.7}`, `{"variant":"classic_2012","shortestCyclePeriod":9}`, `{"unknown":1}`,
	} {
		if _, err := New(core.SwamiStochastic, params); err == nil {
			t.Errorf("expected factory to reject %s", params)
		}
	}
}
