package factory

import (
	"testing"

	"zpano/indicators/core"
	"zpano/indicators/core/outputs/shape"
)

func TestSwamiMarketModeFactory(t *testing.T) {
	t.Parallel()
	for _, example := range []struct{ params, mnemonic string }{
		{`{}`, "swamam(4, 48, 0.25, 0.25, 50, hl/2)"},
		{`{"maxPeriod":5,"delta":0.1,"fraction":0.5,"peakAverageLength":2,"barComponent":"high"}`,
			"swamam(4, 5, 0.1, 0.5, 2, h)"},
	} {
		indicator, err := New(core.SwamiMarketMode, example.params)
		if err != nil {
			t.Fatal(err)
		}
		metadata := indicator.Metadata()
		if metadata.Identifier != core.SwamiMarketMode || metadata.Mnemonic != example.mnemonic ||
			len(metadata.Outputs) != 1 || metadata.Outputs[0].Shape != shape.Heatmap {
			t.Fatalf("unexpected factory metadata: %+v", metadata)
		}
	}
	for _, params := range []string{
		`{"minPeriod":2}`, `{"maxPeriod":3}`, `{"maxPeriod":5.5}`, `{"peakAverageLength":0}`,
		`{"peakAverageLength":1.5}`, `{"delta":0}`, `{"delta":0.5}`, `{"delta":1e-20}`,
		`{"fraction":0}`, `{"fraction":-1}`, `{"fraction":null}`, `{"unknown":0}`,
	} {
		if _, err := New(core.SwamiMarketMode, params); err == nil {
			t.Fatalf("factory accepted %s", params)
		}
	}
}
