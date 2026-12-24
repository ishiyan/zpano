package factory

import (
	"testing"

	"zpano/indicators/core"
)

func TestSwamiConvolutionFactory(t *testing.T) {
	t.Parallel()
	for _, example := range []struct{ params, mnemonic string }{
		{`{}`, "swacon(3, 48, 40, 80)"},
		{`{"maxPeriod":3,"shortestCyclePeriod":10.5}`, "swacon(3, 3, 10.5, 80)"},
	} {
		indicator, err := New(core.SwamiConvolution, example.params)
		if err != nil {
			t.Fatal(err)
		}
		if mnemonic := indicator.Metadata().Mnemonic; mnemonic != example.mnemonic {
			t.Errorf("%s: got %q, want %q", example.params, mnemonic, example.mnemonic)
		}
	}
	for _, params := range []string{
		`{"minPeriod":2}`, `{"minPeriod":true}`, `{"maxPeriod":3.5}`, `{"maxPeriod":null}`,
		`{"minPeriod":5,"maxPeriod":3}`, `{"shortestCyclePeriod":1}`, `{"longestCyclePeriod":40}`,
		`{"shortestCyclePeriod":2,"longestCyclePeriod":2.5}`, `{"longestCyclePeriod":1e300}`,
		`{"barComponent":"unknown"}`, `{"unknown":0}`,
	} {
		if _, err := New(core.SwamiConvolution, params); err == nil {
			t.Errorf("expected rejection of %s", params)
		}
	}
}
