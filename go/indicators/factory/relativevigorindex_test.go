package factory_test

import (
	"testing"

	"zpano/indicators/core"
	"zpano/indicators/factory"
)

func TestRelativeVigorIndexFactory(t *testing.T) {
	t.Parallel()
	for _, tc := range []struct{ parameters, mnemonic string }{
		{"{}", "rvi(10, fir)"},
		{"{\"length\":3}", "rvi(3, fir)"},
		{"{\"length\":8,\"triggerMode\":\"lag\"}", "rvi(8, lag)"},
	} {
		subject, err := factory.New(core.RelativeVigorIndex, tc.parameters)
		if err != nil {
			t.Fatal(err)
		}
		if subject.Metadata().Mnemonic != tc.mnemonic {
			t.Fatalf("params %s: got %q, want %q", tc.parameters, subject.Metadata().Mnemonic, tc.mnemonic)
		}
	}
	for _, parameters := range []string{
		"{\"length\":0}", "{\"length\":1.5}", "{\"length\":true}", "{\"length\":null}",
		"{\"triggerMode\":\"EMA\"}", "{\"triggerMode\":null}", "{\"barComponent\":1}",
	} {
		if _, err := factory.New(core.RelativeVigorIndex, parameters); err == nil {
			t.Errorf("accepted invalid parameters %s", parameters)
		}
	}
}
