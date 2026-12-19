package factory_test

import (
	"testing"

	"zpano/indicators/core"
	"zpano/indicators/factory"
	"zpano/indicators/johnehlers/mesastochastic"
)

func TestMesaStochasticFactory(t *testing.T) {
	for _, testCase := range []struct {
		parameters, mnemonic string
		warmup               int
	}{
		{"{}", "mesto(20, 10, 48)", 25},
		{`{"length":5,"shortestCyclePeriod":10.5,"longestCyclePeriod":60,"barComponent":"open"}`, "mesto(5, 10.5, 60, o)", 10},
	} {
		indicator, err := factory.New(core.MesaStochastic, testCase.parameters)
		if err != nil {
			t.Fatal(err)
		}
		mesto, ok := indicator.(*mesastochastic.MesaStochastic)
		if !ok || indicator.Metadata().Mnemonic != testCase.mnemonic || mesto.WarmupBars() != testCase.warmup {
			t.Fatalf("unexpected indicator for %s", testCase.parameters)
		}
	}
	for _, invalid := range []string{`{"length":2.5}`, `{"length":true}`, `{"shortestCyclePeriod":null}`, `{"extra":5}`} {
		if _, err := factory.New(core.MesaStochastic, invalid); err == nil {
			t.Fatalf("accepted invalid parameters: %s", invalid)
		}
	}
}
