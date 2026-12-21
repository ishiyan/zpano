package factory_test

import (
	"testing"

	"zpano/indicators/core"
	"zpano/indicators/factory"
)

func TestModifiedRelativeStrengthIndexFactory(t *testing.T) {
	t.Parallel()
	for _, testCase := range []struct{ params, want string }{
		{"{}", "modrsi(10, 48, 10)"},
		{`{"length":2,"highpassPeriod":24.5,"smoothingPeriod":10.5,"barComponent":"open"}`, "modrsi(2, 24.5, 10.5, o)"},
	} {
		indicator, err := factory.New(core.ModifiedRelativeStrengthIndex, testCase.params)
		if err != nil {
			t.Fatal(err)
		}
		if got := indicator.Metadata().Mnemonic; got != testCase.want {
			t.Fatalf("got %q, want %q", got, testCase.want)
		}
	}
	for _, params := range []string{
		`{"length":0}`, `{"length":-1}`, `{"length":1.5}`, `{"length":null}`,
		`{"highpassPeriod":4.9}`, `{"highpassPeriod":true}`, `{"smoothingPeriod":1.9}`,
		`{"smoothingPeriod":1e300}`, `{"smoothingPeriod":"10"}`, `{"unknown":1}`,
	} {
		if _, err := factory.New(core.ModifiedRelativeStrengthIndex, params); err == nil {
			t.Fatalf("accepted invalid parameters %s", params)
		}
	}
}
