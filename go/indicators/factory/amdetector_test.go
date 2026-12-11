package factory

import (
	"math"
	"testing"

	"zpano/entities"
	"zpano/indicators/core"
)

func TestAmDetectorFactory(t *testing.T) {
	for _, parameters := range []string{"", "{}", `{"envelopeLength":1,"averageLength":1}`, `{"envelopeLength":1,"averageLength":1,"inputMode":"close_difference"}`} {
		indicator, err := New(core.AmDetector, parameters)
		if err != nil {
			t.Fatal(err)
		}
		if indicator.Metadata().Identifier != core.AmDetector {
			t.Fatal("wrong metadata identifier")
		}
		bar := entities.Bar{Open: 10, Close: 12}
		first := indicator.UpdateBar(&bar)[0].(entities.Scalar).Value
		second := indicator.UpdateBar(&bar)[0].(entities.Scalar).Value
		if parameters == `{"envelopeLength":1,"averageLength":1}` && (first != 2 || second != 2) {
			t.Fatal("paired factory output")
		}
		if parameters == `{"envelopeLength":1,"averageLength":1,"inputMode":"close_difference"}` && (!math.IsNaN(first) || second != 0) {
			t.Fatal("close-only factory output")
		}
	}
	for _, parameters := range []string{`{"envelopeLength":0}`, `{"averageLength":1.5}`, `{"inputMode":"bad"}`, `{"envelopeLength":true}`, `{"unknown":1}`} {
		if _, err := New(core.AmDetector, parameters); err == nil {
			t.Fatalf("accepted invalid parameters %s", parameters)
		}
	}
}
