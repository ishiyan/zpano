package main

import (
	"strings"
	"testing"
	"time"
)

func TestParseTimestampValid(t *testing.T) {
	t.Parallel()

	cases := []struct {
		name  string
		input string
		want  time.Time
	}{
		{
			name:  "slash date only",
			input: "1999/01/04",
			want:  time.Date(1999, 1, 4, 0, 0, 0, 0, time.UTC),
		},
		{
			name:  "slash date hour minute",
			input: "1999/01/04 00:00",
			want:  time.Date(1999, 1, 4, 0, 0, 0, 0, time.UTC),
		},
		{
			name:  "slash date hour minute second",
			input: "1999/01/04 00:00:00",
			want:  time.Date(1999, 1, 4, 0, 0, 0, 0, time.UTC),
		},
		{
			name:  "slash date 7 fractional digits",
			input: "1999/01/04 00:00:00.0000000",
			want:  time.Date(1999, 1, 4, 0, 0, 0, 0, time.UTC),
		},
		{
			name:  "dash date only",
			input: "1999-01-04",
			want:  time.Date(1999, 1, 4, 0, 0, 0, 0, time.UTC),
		},
		{
			name:  "dash date hour minute",
			input: "1999-01-04 00:00",
			want:  time.Date(1999, 1, 4, 0, 0, 0, 0, time.UTC),
		},
		{
			name:  "dash date hour minute second",
			input: "1999-01-04 00:00:00",
			want:  time.Date(1999, 1, 4, 0, 0, 0, 0, time.UTC),
		},
		{
			name:  "dash date 7 fractional digits",
			input: "1999-01-04 00:00:00.0000000",
			want:  time.Date(1999, 1, 4, 0, 0, 0, 0, time.UTC),
		},
		{
			name:  "compact date only",
			input: "19990104",
			want:  time.Date(1999, 1, 4, 0, 0, 0, 0, time.UTC),
		},
		{
			name:  "compact date hour minute",
			input: "19990104 00:00",
			want:  time.Date(1999, 1, 4, 0, 0, 0, 0, time.UTC),
		},
		{
			name:  "compact date hour minute second",
			input: "19990104 00:00:00",
			want:  time.Date(1999, 1, 4, 0, 0, 0, 0, time.UTC),
		},
		{
			name:  "compact date 7 fractional digits",
			input: "19990104 00:00:00.0000000",
			want:  time.Date(1999, 1, 4, 0, 0, 0, 0, time.UTC),
		},
		{
			name:  "T separator and 1 fractional digit",
			input: "2020-02-29T14:35:09.5Z",
			want:  time.Date(2020, 2, 29, 14, 35, 9, 500_000_000, time.UTC),
		},
		{
			name:  "5 fractional digits",
			input: "2020-06-15 09:30:01.03125",
			want:  time.Date(2020, 6, 15, 9, 30, 1, 31_250_000, time.UTC),
		},
		{
			name:  "7 fractional digits non-zero",
			input: "2020-06-15T09:30:01.1234567Z",
			want:  time.Date(2020, 6, 15, 9, 30, 1, 123_456_700, time.UTC),
		},
		{
			name:  "colonless hhmm",
			input: "1999-01-04T0430",
			want:  time.Date(1999, 1, 4, 4, 30, 0, 0, time.UTC),
		},
		{
			name:  "colonless hhmmss with fraction and Z",
			input: "19990104T043030.25Z",
			want:  time.Date(1999, 1, 4, 4, 30, 30, 250_000_000, time.UTC),
		},
		{
			name:  "timezone +hh",
			input: "1999-01-04T10:00+02",
			want:  time.Date(1999, 1, 4, 8, 0, 0, 0, time.UTC),
		},
		{
			name:  "timezone -hh:mm",
			input: "1999-01-04 10:00:00-05:30",
			want:  time.Date(1999, 1, 4, 15, 30, 0, 0, time.UTC),
		},
		{
			name:  "timezone +hhmm",
			input: "1999-01-04T10:00:00.100+0130",
			want:  time.Date(1999, 1, 4, 8, 30, 0, 100_000_000, time.UTC),
		},
	}

	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			t.Parallel()
			got, err := parseTimestamp(tc.input)
			if err != nil {
				t.Fatalf("parseTimestamp(%q) unexpected error: %v", tc.input, err)
			}
			if !got.UTC().Equal(tc.want) {
				t.Fatalf("parseTimestamp(%q) = %s, want %s", tc.input, got.UTC().Format(time.RFC3339Nano), tc.want.Format(time.RFC3339Nano))
			}
		})
	}
}

func TestParseTimestampInvalid(t *testing.T) {
	t.Parallel()

	invalidInputs := []string{
		"",
		"1999010",
		"1999/01-04",
		"1999-01/04",
		"1999-02-29",
		"2021-04-31",
		"2021-13-01",
		"2021-00-10",
		"1999-01-04_00:00",
		"1999-01-04 04:30.5",
		"1999-01-04 0430.5",
		"1999-01-04 0430:00",
		"1999-01-04 04:3000",
		"1999-01-04 00:00:00.",
		"1999-01-04 00:00:00.12345678",
		"1999-01-04 24:00:00",
		"1999-01-04 12:60:00",
		"1999-01-04 12:00:60",
		"1999-01-04 12:00:00+2",
		"1999-01-04 12:00:00+24:00",
		"1999-01-04 12:00:00+02:60",
		"1999-01-04 12:00:00UTC",
	}

	for _, input := range invalidInputs {
		t.Run(input, func(t *testing.T) {
			t.Parallel()
			if got, err := parseTimestamp(input); err == nil {
				t.Fatalf("parseTimestamp(%q) succeeded with %v, expected error", input, got)
			}
		})
	}
}

func TestParseCSVEntities(t *testing.T) {
	t.Parallel()

	t.Run("ohlcv with optional volume, header, comments, and BOM", func(t *testing.T) {
		t.Parallel()
		csvData := "\uFEFF# sample comment\n" +
			"date;open;high;low;close;volume\n" +
			"1999/01/04 00:00:00.0000000;168;176.1;167.5;176.1;1222\n" +
			"// second comment\n" +
			"1999/01/05;176.1;180.0;175.0;179.5\n"

		records, err := parseCSV(strings.NewReader(csvData), kindOHLCV, ';', true)
		if err != nil {
			t.Fatalf("parseCSV failed: %v", err)
		}
		if len(records) != 2 {
			t.Fatalf("expected 2 records, got %d", len(records))
		}
		if !records[0].hasBarVolume || records[0].bar.Volume != 1222 || records[0].bar.Open != 168 {
			t.Fatalf("unexpected first bar: %+v (hasVol=%v)", records[0].bar, records[0].hasBarVolume)
		}
		if records[1].hasBarVolume || records[1].bar.Volume != 0 || records[1].bar.Close != 179.5 {
			t.Fatalf("unexpected second bar: %+v (hasVol=%v)", records[1].bar, records[1].hasBarVolume)
		}
	})

	t.Run("trade with and without volume", func(t *testing.T) {
		t.Parallel()
		csvData := "1999/01/04 00:00:00.0000000;176.1;1222\n1999/01/05 00:00:00;177.2\n"
		records, err := parseCSV(strings.NewReader(csvData), kindTrade, ';', false)
		if err != nil {
			t.Fatalf("parseCSV trade failed: %v", err)
		}
		if len(records) != 2 {
			t.Fatalf("expected 2 trade records, got %d", len(records))
		}
		if records[0].trade.Price != 176.1 || records[0].trade.Volume != 1222 || !records[0].hasTradeVolume {
			t.Fatalf("unexpected first trade: %+v", records[0])
		}
		if records[1].trade.Price != 177.2 || records[1].hasTradeVolume {
			t.Fatalf("unexpected second trade: %+v", records[1])
		}
	})

	t.Run("quote maps ask before bid", func(t *testing.T) {
		t.Parallel()
		csvData := "1999/01/04 00:00:00.0000000;176.5;176.1;900;1222\n1999/01/05;177.0;176.8\n"
		records, err := parseCSV(strings.NewReader(csvData), kindQuote, ';', false)
		if err != nil {
			t.Fatalf("parseCSV quote failed: %v", err)
		}
		if len(records) != 2 {
			t.Fatalf("expected 2 quote records, got %d", len(records))
		}
		first := records[0].quote
		if first.Ask != 176.5 || first.Bid != 176.1 || first.AskSize != 900 || first.BidSize != 1222 || !records[0].hasQuoteSizes {
			t.Fatalf("quote columns mapped incorrectly: %+v", first)
		}
		if records[1].hasQuoteSizes || records[1].quote.Ask != 177.0 || records[1].quote.Bid != 176.8 {
			t.Fatalf("unexpected second quote: %+v", records[1])
		}
	})

	t.Run("scalar", func(t *testing.T) {
		t.Parallel()
		csvData := "1999-01-04,176.1\n1999-01-05,180.25\n"
		records, err := parseCSV(strings.NewReader(csvData), kindScalar, ',', false)
		if err != nil {
			t.Fatalf("parseCSV scalar failed: %v", err)
		}
		if len(records) != 2 || records[1].scalar.Value != 180.25 {
			t.Fatalf("unexpected scalar records: %+v", records)
		}
	})

	t.Run("rejects malformed rows and NaN", func(t *testing.T) {
		t.Parallel()
		badInputs := []struct {
			kind dataKind
			csv  string
		}{
			{kindOHLCV, "1999-01-04;1;2;3\n"},
			{kindOHLCV, "1999-01-04;NaN;2;1;2;10\n"},
			{kindQuote, "1999-01-04;101;100;50;\n"},
			{kindScalar, "1999-01-04;10;20\n"},
		}
		for _, item := range badInputs {
			if _, err := parseCSV(strings.NewReader(item.csv), item.kind, ';', false); err == nil {
				t.Fatalf("expected error for %q", item.csv)
			}
		}
	})
}
