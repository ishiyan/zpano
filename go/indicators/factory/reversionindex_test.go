package factory

import (
	"math"
	"testing"

	"zpano/entities"
	"zpano/indicators/core"
	"zpano/indicators/core/outputs"
)

func TestReversionIndexFactory(t *testing.T) {
	t.Parallel()

	defaultInd, err := New(core.ReversionIndex, `{}`)
	if err != nil {
		t.Fatalf("default factory failed: %v", err)
	}
	if defaultInd.Metadata().Identifier != core.ReversionIndex {
		t.Fatalf("identifier = %v, want %v", defaultInd.Metadata().Identifier, core.ReversionIndex)
	}
	if defaultInd.Metadata().Mnemonic != "revi(20, 8, 4)" {
		t.Fatalf("mnemonic = %q, want %q", defaultInd.Metadata().Mnemonic, "revi(20, 8, 4)")
	}

	customInd, err := New(
		core.ReversionIndex,
		`{"length": 1, "smoothPeriod": 8.5, "triggerPeriod": 4.5, "barComponent": "median"}`,
	)
	if err != nil {
		t.Fatalf("custom factory failed: %v", err)
	}
	if customInd.Metadata().Mnemonic != "revi(1, 8.5, 4.5, hl/2)" {
		t.Fatalf("custom mnemonic = %q, want %q", customInd.Metadata().Mnemonic, "revi(1, 8.5, 4.5, hl/2)")
	}

	first := customInd.UpdateBar(&entities.Bar{High: 12, Low: 8, Close: 10})
	if !math.IsNaN(first[0].(entities.Scalar).Value) || !first[3].(*outputs.Band).IsEmpty() {
		t.Fatal("expected unprimed first bar")
	}
	second := customInd.UpdateBar(&entities.Bar{High: 14, Low: 10, Close: 12})
	if second[0].(entities.Scalar).Value != 1.0 || second[3].(*outputs.Band).IsEmpty() {
		t.Fatal("expected primed second bar with ratio 1.0")
	}

	for _, badJSON := range []string{
		`{"unknown": 1}`,
		`{"smooth_period": 8}`,
		`{"trigger_period": 4}`,
		`{"bar_component": 5}`,
		`{"length": 0}`,
		`{"length": 1.5}`,
		`{"length": null}`,
		`{"smoothPeriod": 0}`,
		`{"triggerPeriod": -2}`,
	} {
		if _, err := New(core.ReversionIndex, badJSON); err == nil {
			t.Fatalf("expected error for %s", badJSON)
		}
	}
}
