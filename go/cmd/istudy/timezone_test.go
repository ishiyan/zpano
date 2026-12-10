package main

import (
	"encoding/json"
	"os"
	"strings"
	"testing"
)

func TestDataTimeZoneSharedFixtures(t *testing.T) {
	raw, err := os.ReadFile("../../../testdata/istudy/timezones.json")
	if err != nil {
		t.Fatal(err)
	}
	type testCase struct{ Zone, Input, Expected string }
	var fixtures struct{ Valid, Invalid []testCase }
	if err := json.Unmarshal(raw, &fixtures); err != nil {
		t.Fatal(err)
	}
	for _, tc := range append(fixtures.Valid, fixtures.Invalid...) {
		t.Run(tc.Zone+"/"+tc.Input, func(t *testing.T) {
			cfg := &studyConfig{Data: dataConfig{File: "input.csv", Type: "scalar", DataTimeZone: tc.Zone}, Indicators: []indicatorConfig{}}
			records, err := parseCSV(strings.NewReader(tc.Input+";1"), kindScalar, ';', false)
			var data *studyDataFile
			if err == nil {
				data, _, err = buildStudy(cfg, records)
			}
			if tc.Expected == "" {
				if err == nil {
					t.Fatal("expected an error")
				}
				return
			}
			if err != nil {
				t.Fatal(err)
			}
			got := data.Series[0].entry.Data.([]scalarPoint)[0].Time
			if got != tc.Expected {
				t.Fatalf("got %s, want %s", got, tc.Expected)
			}
		})
	}
}

func TestDataTimeZoneFilters(t *testing.T) {
	zone, err := loadDataTimeZone("America/New_York")
	if err != nil {
		t.Fatal(err)
	}
	for _, date := range []string{"2026-03-08", "2026-11-01"} {
		upper, err := zone.filter(date, true)
		if err != nil {
			t.Fatal(err)
		}
		end, err := zone.filter(date+"T23:59:59.9999999", false)
		if err != nil {
			t.Fatal(err)
		}
		if upper.Sub(end).Nanoseconds() != 99 {
			t.Fatalf("incorrect end of day: %s", upper)
		}
	}
	explicit, err := zone.filter("2026-11-01T01:30:00-04:00", false)
	if err != nil {
		t.Fatal(err)
	}
	if formatTimestamp(explicit) != "2026-11-01T05:30:00Z" {
		t.Fatal(explicit)
	}
}
