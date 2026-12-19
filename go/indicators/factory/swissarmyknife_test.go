package factory_test

import (
	"testing"

	"zpano/indicators/core"
	"zpano/indicators/factory"
)

func TestSwissArmyKnifeFactory(t *testing.T) {
	for _, testCase := range []struct{ params, mnemonic string }{
		{`{}`, "sakn(BP, 0, 20, 0.1)"},
		{`{"filterType":"Gauss","n":5,"period":20.5,"delta":0.05}`, "sakn(Gauss, 5, 20.5, 0.05)"},
	} {
		filter, err := factory.New(core.SwissArmyKnife, testCase.params)
		if err != nil {
			t.Fatal(err)
		}
		if actual := filter.Metadata().Mnemonic; actual != testCase.mnemonic {
			t.Fatalf("got mnemonic %q, want %q", actual, testCase.mnemonic)
		}
	}
	for _, invalid := range []string{
		`{"filterType":"DFT"}`, `{"filterType":"bp"}`, `{"filterType":"SMA"}`,
		`{"n":-1}`, `{"n":true}`, `{"n":1.5}`, `{"period":4}`,
		`{"period":null}`, `{"delta":0.049}`, `{"delta":0.501}`, `{"barComponent":100}`,
	} {
		if _, err := factory.New(core.SwissArmyKnife, invalid); err == nil {
			t.Fatalf("accepted invalid parameters %s", invalid)
		}
	}
}
