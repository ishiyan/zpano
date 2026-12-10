package main

import (
	"encoding/json"
	"os"
	"reflect"
	"strings"
	"testing"
)

func layoutPath(value any, path []any) any {
	for _, part := range path {
		if key, ok := part.(string); ok {
			value = value.(map[string]any)[key]
		} else {
			value = value.([]any)[int(part.(float64))]
		}
	}
	return value
}
func expectLayoutJSON(t *testing.T, actual, expected any, subset bool) {
	t.Helper()
	if fields, ok := expected.(map[string]any); ok {
		got, ok := actual.(map[string]any)
		if !ok {
			t.Fatalf("expected object, got %v", actual)
		}
		if !subset && len(got) != len(fields) {
			t.Fatalf("object fields differ: %v / %v", got, fields)
		}
		for key, value := range fields {
			expectLayoutJSON(t, got[key], value, subset)
		}
	} else if !reflect.DeepEqual(actual, expected) {
		t.Fatalf("got %v, want %v", actual, expected)
	}
}
func TestLayoutViewerSettings(t *testing.T) {
	raw, err := os.ReadFile("../../../testdata/istudy/layouts.json")
	if err != nil {
		t.Fatal(err)
	}
	var fixtures struct {
		Cases []struct {
			Name           string
			Settings       json.RawMessage
			CSV            string
			Expected       any
			ExpectedSubset any
			ExpectedCounts []struct {
				Path  []any
				Value int
			}
			ArraySuffixes []struct {
				Path  []any
				Value []any
			}
		}
		InvalidSettings []json.RawMessage
	}
	if err := json.Unmarshal(raw, &fixtures); err != nil {
		t.Fatal(err)
	}
	for _, tc := range fixtures.Cases {
		t.Run(tc.Name, func(t *testing.T) {
			cfg, err := parseStudyConfig(tc.Settings)
			if err != nil {
				t.Fatal(err)
			}
			kind, err := parseDataKind(cfg.Data.Type)
			if err != nil {
				t.Fatal(err)
			}
			records, err := parseCSV(strings.NewReader(tc.CSV), kind, ';', false)
			if err != nil {
				t.Fatal(err)
			}
			var previous []byte
			for range 2 {
				_, layout, err := buildStudy(cfg, records)
				if err != nil {
					t.Fatal(err)
				}
				encoded, err := marshalIndentedJSON(layout)
				if err != nil {
					t.Fatal(err)
				}
				if previous != nil && string(previous) != string(encoded) {
					t.Fatal("layout merging mutated the settings")
				}
				previous = encoded
				var actual any
				if err := json.Unmarshal(encoded, &actual); err != nil {
					t.Fatal(err)
				}
				if tc.Expected != nil {
					expectLayoutJSON(t, actual, tc.Expected, false)
				}
				if tc.ExpectedSubset != nil {
					expectLayoutJSON(t, actual, tc.ExpectedSubset, true)
				}
				for _, check := range tc.ExpectedCounts {
					got := layoutPath(actual, check.Path).([]any)
					if len(got) != check.Value {
						t.Fatalf("%v: got %d entries, want %d", check.Path, len(got), check.Value)
					}
				}
				for _, check := range tc.ArraySuffixes {
					got := layoutPath(actual, check.Path).([]any)
					if !reflect.DeepEqual(got[len(got)-len(check.Value):], check.Value) {
						t.Fatalf("manual overlays missing: %v", check.Path)
					}
				}
			}
		})
	}
	for _, invalid := range fixtures.InvalidSettings {
		if _, err := parseStudyConfig(invalid); err == nil {
			t.Fatalf("expected invalid settings: %s", invalid)
		}
	}
}
