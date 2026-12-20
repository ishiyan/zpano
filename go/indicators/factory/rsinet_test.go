package factory_test

import (
	"testing"

	"zpano/indicators/core"
	"zpano/indicators/factory"
)

func TestRsiNetFactory(t *testing.T) {
	t.Parallel()
	for _, testCase := range []struct{ params, want string }{
		{`{}`, "rsin(14, 14)"},
		{`{"rsiLength":1,"barComponent":"open"}`, "rsin(1, 14, o)"},
		{`{"netLength":2,"quoteComponent":"bid","tradeComponent":"volume"}`, "rsin(14, 2, b, v)"},
	} {
		indicator, err := factory.New(core.RsiNet, testCase.params)
		if err != nil {
			t.Fatal(err)
		}
		if got := indicator.Metadata().Mnemonic; got != testCase.want {
			t.Fatalf("got %s, want %s", got, testCase.want)
		}
	}
	for _, params := range []string{
		`{"rsiLength":0}`, `{"rsiLength":-1}`, `{"rsiLength":true}`, `{"rsiLength":14.5}`,
		`{"netLength":1}`, `{"netLength":101}`, `{"netLength":null}`, `{"netLength":"14"}`,
	} {
		if _, err := factory.New(core.RsiNet, params); err == nil {
			t.Fatalf("accepted invalid parameters %s", params)
		}
	}
}
