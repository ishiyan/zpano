package factory

import (
	"testing"

	"zpano/indicators/core"
)

func TestSwamiRelativeStrengthIndexFactory(t *testing.T) {
	t.Parallel()
	for _, tc := range []struct{ params, mnemonic string }{
		{`{}`, "swarsi(2013, 5, 48, 10, 48)"},
		{`{"variant":"classic_2012"}`, "swarsi(2012, 12, 48, 0.33, 4)"},
		{`{"minPeriod":1,"maxPeriod":2,"shortestCyclePeriod":10.5}`, "swarsi(2013, 1, 2, 10.5, 48)"},
	} {
		indicator, err := New(core.SwamiRelativeStrengthIndex, tc.params)
		if err != nil {
			t.Fatalf("%s: %v", tc.params, err)
		}
		if got := indicator.Metadata().Mnemonic; got != tc.mnemonic {
			t.Errorf("%s: got %q, want %q", tc.params, got, tc.mnemonic)
		}
	}
	for _, params := range []string{
		`{"variant":"unknown"}`, `{"minPeriod":0}`, `{"maxPeriod":4.5}`, `{"maxPeriod":null}`,
		`{"alpha":0.5}`, `{"variant":"classic_2012","shortestCyclePeriod":9}`, `{"unknown":1}`,
	} {
		if _, err := New(core.SwamiRelativeStrengthIndex, params); err == nil {
			t.Errorf("expected factory to reject %s", params)
		}
	}
}
