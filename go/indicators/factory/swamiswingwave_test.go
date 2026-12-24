package factory

import (
	"testing"

	"zpano/indicators/core"
	"zpano/indicators/core/outputs/shape"
)

func TestSwamiSwingWaveFactory(t *testing.T) {
	t.Parallel()
	for _, example := range []struct{ params, mnemonic string }{
		{`{}`, "swasw(8, 40, 0.1)"},
		{`{"maxPeriod":12,"delta":0.25,"barComponent":"high"}`, "swasw(8, 12, 0.25, h)"},
	} {
		indicator, err := New(core.SwamiSwingWave, example.params)
		if err != nil {
			t.Fatal(err)
		}
		metadata := indicator.Metadata()
		if metadata.Identifier != core.SwamiSwingWave || metadata.Mnemonic != example.mnemonic ||
			len(metadata.Outputs) != 1 || metadata.Outputs[0].Shape != shape.Heatmap {
			t.Fatalf("unexpected factory metadata: %+v", metadata)
		}
	}
	for _, params := range []string{
		`{"minPeriod":2}`, `{"minPeriod":true}`, `{"maxPeriod":7}`, `{"maxPeriod":8.5}`, `{"maxPeriod":null}`,
		`{"delta":0}`, `{"delta":1}`, `{"delta":1e-20}`, `{"barComponent":"unknown"}`, `{"unknown":0}`,
	} {
		if _, err := New(core.SwamiSwingWave, params); err == nil {
			t.Fatalf("factory accepted %s", params)
		}
	}
}
