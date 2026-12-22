package factory_test

import (
	"testing"

	"zpano/indicators/core"
	"zpano/indicators/factory"
)

func TestAdaptiveSuperSmootherFactory(t *testing.T) {
	for _, test := range []struct {
		payload  string
		mnemonic string
	}{
		{`{}`, "adasus(20, 81)"},
		{`{"rmsLength":2}`, "adasus(20, 2)"},
		{`{"period0":12.5,"rmsLength":1,"barComponent":"open","quoteComponent":"bid","tradeComponent":"volume"}`, "adasus(12.5, 1, o, b, v)"},
	} {
		indicator, err := factory.New(core.AdaptiveSuperSmoother, test.payload)
		if err != nil {
			t.Fatal(err)
		}
		if got := indicator.Metadata().Mnemonic; got != test.mnemonic {
			t.Errorf("mnemonic = %q, want %q", got, test.mnemonic)
		}
	}

	for _, payload := range []string{
		`{"period0":0}`, `{"period0":"20"}`, `{"period0":true}`, `{"rmsLength":0}`,
		`{"rmsLength":1.5}`, `{"rmsLength":null}`, `{"unknown":1}`,
	} {
		if _, err := factory.New(core.AdaptiveSuperSmoother, payload); err == nil {
			t.Errorf("invalid parameters accepted: %s", payload)
		}
	}
}
