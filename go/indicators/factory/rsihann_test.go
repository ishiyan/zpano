package factory_test

import (
	"testing"

	"zpano/indicators/core"
	"zpano/indicators/factory"
)

func TestRsiHannFactory(t *testing.T) {
	t.Parallel()
	for _, testCase := range []struct{ params, want string }{
		{`{}`, "rsih(14)"},
		{`{"length":1,"barComponent":"open","quoteComponent":"bid","tradeComponent":"volume"}`, "rsih(1, o, b, v)"},
	} {
		indicator, err := factory.New(core.RsiHann, testCase.params)
		if err != nil {
			t.Fatal(err)
		}
		if got := indicator.Metadata().Mnemonic; got != testCase.want {
			t.Fatalf("got %s, want %s", got, testCase.want)
		}
	}
	for _, params := range []string{
		`{"length":0}`, `{"length":-1}`, `{"length":1.5}`, `{"length":true}`, `{"length":null}`, `{"length":"14"}`,
	} {
		if _, err := factory.New(core.RsiHann, params); err == nil {
			t.Fatalf("accepted invalid parameters %s", params)
		}
	}
}
