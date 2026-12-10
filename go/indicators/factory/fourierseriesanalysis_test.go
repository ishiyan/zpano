package factory_test

import (
	"testing"
	"zpano/indicators/core"
	"zpano/indicators/factory"
)

func TestFactoryFourierSeriesAnalysis(t *testing.T) {
	for _, payload := range []string{"{}", `{"fundamental":7}`, `{"barComponent":"high"}`} {
		subject, err := factory.New(core.FourierSeriesAnalysis, payload)
		if err != nil {
			t.Fatal(err)
		}
		if len(subject.Metadata().Outputs) != 2 {
			t.Fatal("outputs")
		}
	}
	for _, payload := range []string{`{"fundamental":0}`, `{"fundamental":6}`, `{"fundamental":7.5}`, `{"fundamental":true}`, `{"fundamental":null}`, `{"bandwidth":0.2}`} {
		if _, err := factory.New(core.FourierSeriesAnalysis, payload); err == nil {
			t.Fatal("accepted invalid params", payload)
		}
	}
}
