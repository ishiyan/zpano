package factory

import (
	"math"
	"testing"

	"zpano/entities"
	"zpano/indicators/core"
)

func TestFmDemodulatorFactory(t *testing.T) {
	for _, parameters := range []string{"", "{}", `{"period":1}`, `{"inputMode":"close_difference"}`} {
		indicator, err := New(core.FmDemodulator, parameters)
		if err != nil {
			t.Fatal(err)
		}
		if indicator.Metadata().Identifier != core.FmDemodulator {
			t.Fatal("metadata")
		}
		bar := entities.Bar{Open: 10, Close: 12}
		first := indicator.UpdateBar(&bar)[0].(entities.Scalar).Value
		second := indicator.UpdateBar(&bar)[0].(entities.Scalar).Value
		if parameters == `{"inputMode":"close_difference"}` {
			if !math.IsNaN(first) || second != 0 {
				t.Fatal("close-only startup")
			}
		} else if first != 2 || second != 2 {
			t.Fatal("paired startup")
		}
	}
	for _, parameters := range []string{`{"period":0}`, `{"period":1.5}`, `{"period":true}`, `{"inputMode":"bad"}`, `{"unknown":1}`} {
		if _, err := New(core.FmDemodulator, parameters); err == nil {
			t.Fatalf("accepted %s", parameters)
		}
	}
}
