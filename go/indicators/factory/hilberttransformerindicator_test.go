package factory_test

import (
	"testing"

	"zpano/indicators/core"
	"zpano/indicators/factory"
	"zpano/indicators/johnehlers/hilberttransformerindicator"
)

func TestHilbertTransformerIndicatorFactory(t *testing.T) {
	for _, testCase := range []struct {
		parameters, mnemonic string
		warmup               int
	}{
		{"{}", "hti(48, 20, 10, true)", 4},
		{`{"smoothingPeriod":20.5,"smoothImaginary":false,"barComponent":"high"}`, "hti(48, 20.5, 10, false, h)", 3},
	} {
		indicator, err := factory.New(core.HilbertTransformerIndicator, testCase.parameters)
		if err != nil {
			t.Fatal(err)
		}
		hti, ok := indicator.(*hilberttransformerindicator.HilbertTransformerIndicator)
		if !ok || indicator.Metadata().Mnemonic != testCase.mnemonic || hti.WarmupBars() != testCase.warmup {
			t.Fatalf("unexpected indicator for %s", testCase.parameters)
		}
	}
	for _, invalid := range []string{
		`{"smoothImaginary":0}`, `{"smoothImaginary":"false"}`, `{"highpassPeriod":null}`, `{"extra":5}`,
	} {
		if _, err := factory.New(core.HilbertTransformerIndicator, invalid); err == nil {
			t.Fatalf("accepted invalid parameters: %s", invalid)
		}
	}
}
