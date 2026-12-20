package factory_test

import (
	"testing"

	"zpano/indicators/core"
	"zpano/indicators/factory"
)

func TestDirectionalMovementHannFactory(t *testing.T) {
	t.Parallel()
	const identifier = core.DirectionalMovementHann
	for _, c := range []struct{ parameters, mnemonic string }{
		{`{}`, "dmh(14)"}, {`{"length":2}`, "dmh(2)"},
	} {
		subject, err := factory.New(identifier, c.parameters)
		if err != nil {
			t.Fatal(err)
		}
		if meta := subject.Metadata(); meta.Identifier != identifier || meta.Mnemonic != c.mnemonic {
			t.Fatalf("unexpected metadata: %+v", meta)
		}
	}
	for _, invalid := range []string{`{"length":0}`, `{"length":-1}`, `{"length":1.5}`, `{"length":true}`, `{"length":null}`, `{"length":"14"}`, `{"barComponent":1}`} {
		if _, err := factory.New(identifier, invalid); err == nil {
			t.Fatalf("accepted invalid options %s", invalid)
		}
	}
}
