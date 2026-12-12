//nolint:testpackage
package reversionindex

import "testing"

func TestOutputString(t *testing.T) {
	t.Parallel()

	tests := []struct {
		output Output
		text   string
	}{
		{Ratio, ratioStr},
		{Smooth, smoothStr},
		{Trigger, triggerStr},
		{Band, bandStr},
		{Output(0), unknownStr},
		{outputLast, unknownStr},
	}

	for _, tc := range tests {
		if got := tc.output.String(); got != tc.text {
			t.Errorf("Output(%d).String() = %q, want %q", tc.output, got, tc.text)
		}
	}
}

func TestOutputIsKnown(t *testing.T) {
	t.Parallel()

	for _, out := range []Output{Ratio, Smooth, Trigger, Band} {
		if !out.IsKnown() {
			t.Errorf("Output(%v).IsKnown() = false, want true", out)
		}
	}
	for _, out := range []Output{Output(0), outputLast, Output(-1)} {
		if out.IsKnown() {
			t.Errorf("Output(%d).IsKnown() = true, want false", out)
		}
	}
}

func TestOutputJSONRoundTrip(t *testing.T) {
	t.Parallel()

	for _, out := range []Output{Ratio, Smooth, Trigger, Band} {
		raw, err := out.MarshalJSON()
		if err != nil {
			t.Fatalf("MarshalJSON(%v) unexpected error: %v", out, err)
		}
		var decoded Output
		if err := decoded.UnmarshalJSON(raw); err != nil {
			t.Fatalf("UnmarshalJSON(%s) unexpected error: %v", raw, err)
		}
		if decoded != out {
			t.Errorf("JSON round-trip = %v, want %v", decoded, out)
		}
	}

	if _, err := Output(0).MarshalJSON(); err == nil {
		t.Error("expected MarshalJSON error for unknown Output")
	}

	var bad Output
	if err := bad.UnmarshalJSON([]byte(`"bogus"`)); err == nil {
		t.Error("expected UnmarshalJSON error for unknown Output string")
	}
}
