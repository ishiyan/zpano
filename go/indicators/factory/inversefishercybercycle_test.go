package factory_test

import (
	"testing"

	"zpano/indicators/core"
	"zpano/indicators/factory"
)

func TestInverseFisherCyberCycleFactory(t *testing.T) {
	t.Parallel()
	for _, c := range []struct{ params, mnemonic string }{
		{`{}`, "ifcc(0.07)"},
		{`{"alpha":0.5,"barComponent":"median"}`, "ifcc(0.5, hl/2)"},
	} {
		subject, err := factory.New(core.InverseFisherCyberCycle, c.params)
		if err != nil {
			t.Fatal(err)
		}
		if meta := subject.Metadata(); meta.Identifier != core.InverseFisherCyberCycle || meta.Mnemonic != c.mnemonic {
			t.Fatalf("unexpected metadata for %s: %+v", c.params, meta)
		}
	}
	for _, invalid := range []string{`{"alpha":0}`, `{"alpha":1e-300}`, `{"alpha":null}`, `{"alpha":"0.07"}`, `{"beta":0.5}`} {
		if _, err := factory.New(core.InverseFisherCyberCycle, invalid); err == nil {
			t.Fatalf("factory accepted %s", invalid)
		}
	}
}
