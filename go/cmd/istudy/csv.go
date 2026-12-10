package main

import (
	"bufio"
	"errors"
	"fmt"
	"io"
	"math"
	"os"
	"strconv"
	"strings"
	"time"

	"zpano/entities"
)

type dataKind int

const (
	kindOHLCV dataKind = iota + 1
	kindTrade
	kindQuote
	kindScalar
)

func parseDataKind(raw string) (dataKind, error) {
	switch strings.ToLower(strings.TrimSpace(raw)) {
	case "ohlcv", "bar":
		return kindOHLCV, nil
	case "trade":
		return kindTrade, nil
	case "quote":
		return kindQuote, nil
	case "scalar":
		return kindScalar, nil
	default:
		return 0, fmt.Errorf("unsupported data type %q (expected ohlcv, trade, quote, or scalar)", raw)
	}
}

func (kind dataKind) seriesType() string {
	switch kind {
	case kindOHLCV:
		return "bar"
	case kindTrade:
		return "trade"
	case kindQuote:
		return "quote"
	case kindScalar:
		return "scalar"
	default:
		return "scalar"
	}
}

type csvRecord struct {
	timestamp      time.Time
	clock          csvClock
	timeText       string
	lineNumber     int
	bar            entities.Bar
	hasBarVolume   bool
	trade          entities.Trade
	hasTradeVolume bool
	quote          entities.Quote
	hasQuoteSizes  bool
	scalar         entities.Scalar
}

func loadCSVFile(path string, kind dataKind, delimiter rune, hasHeader bool) ([]csvRecord, error) {
	file, err := os.Open(path)
	if err != nil {
		return nil, fmt.Errorf("open csv %q: %w", path, err)
	}
	defer file.Close()

	records, err := parseCSV(file, kind, delimiter, hasHeader)
	if err != nil {
		return nil, fmt.Errorf("%s: %w", path, err)
	}

	return records, nil
}

func parseCSV(reader io.Reader, kind dataKind, delimiter rune, hasHeader bool) ([]csvRecord, error) {
	scanner := bufio.NewScanner(reader)
	const maxLineBytes = 1024 * 1024
	scanner.Buffer(make([]byte, 0, 64*1024), maxLineBytes)

	separator := string(delimiter)
	var records []csvRecord
	lineNumber := 0
	headerSkipped := false

	for scanner.Scan() {
		line := scanner.Text()
		if lineNumber == 0 {
			line, _ = strings.CutPrefix(line, "\uFEFF")
		}
		lineNumber++

		trimmed := strings.TrimSpace(line)
		if trimmed == "" || strings.HasPrefix(trimmed, "#") || strings.HasPrefix(trimmed, "//") {
			continue
		}
		if hasHeader && !headerSkipped {
			headerSkipped = true
			continue
		}

		fields := strings.Split(trimmed, separator)
		for idx := range fields {
			fields[idx] = strings.TrimSpace(fields[idx])
		}

		record, err := parseCSVRecord(fields, kind)
		if err != nil {
			return nil, fmt.Errorf("line %d: %w", lineNumber, err)
		}
		record.lineNumber = lineNumber
		records = append(records, record)
	}

	if err := scanner.Err(); err != nil {
		return nil, fmt.Errorf("scan csv: %w", err)
	}

	return records, nil
}

func parseCSVRecord(fields []string, kind dataKind) (csvRecord, error) {
	if len(fields) < 2 {
		return csvRecord{}, fmt.Errorf("expected at least 2 columns, got %d", len(fields))
	}

	timestamp, err := parseTimestamp(fields[0])
	if err != nil {
		return csvRecord{}, fmt.Errorf("invalid timestamp %q: %w", fields[0], err)
	}

	clock, err := parseClock(fields[0])
	if err != nil {
		return csvRecord{}, err
	}
	switch kind {
	case kindOHLCV:
		if len(fields) != 5 && len(fields) != 6 {
			return csvRecord{}, fmt.Errorf("ohlcv expects 5 or 6 columns, got %d", len(fields))
		}
		openPrice, err := parseFiniteFloat(fields[1], "open")
		if err != nil {
			return csvRecord{}, err
		}
		highPrice, err := parseFiniteFloat(fields[2], "high")
		if err != nil {
			return csvRecord{}, err
		}
		lowPrice, err := parseFiniteFloat(fields[3], "low")
		if err != nil {
			return csvRecord{}, err
		}
		closePrice, err := parseFiniteFloat(fields[4], "close")
		if err != nil {
			return csvRecord{}, err
		}
		var volume float64
		hasVolume := false
		if len(fields) == 6 && fields[5] != "" {
			volume, err = parseFiniteFloat(fields[5], "volume")
			if err != nil {
				return csvRecord{}, err
			}
			hasVolume = true
		}
		return csvRecord{
			timestamp: timestamp,
			clock:     clock,
			bar: entities.Bar{
				Time:   timestamp,
				Open:   openPrice,
				High:   highPrice,
				Low:    lowPrice,
				Close:  closePrice,
				Volume: volume,
			},
			hasBarVolume: hasVolume,
		}, nil

	case kindTrade:
		if len(fields) != 2 && len(fields) != 3 {
			return csvRecord{}, fmt.Errorf("trade expects 2 or 3 columns, got %d", len(fields))
		}
		price, err := parseFiniteFloat(fields[1], "price")
		if err != nil {
			return csvRecord{}, err
		}
		var volume float64
		hasVolume := false
		if len(fields) == 3 && fields[2] != "" {
			volume, err = parseFiniteFloat(fields[2], "volume")
			if err != nil {
				return csvRecord{}, err
			}
			hasVolume = true
		}
		return csvRecord{
			timestamp: timestamp,
			clock:     clock,
			trade: entities.Trade{
				Time:   timestamp,
				Price:  price,
				Volume: volume,
			},
			hasTradeVolume: hasVolume,
		}, nil

	case kindQuote:
		if len(fields) != 3 && len(fields) != 5 {
			return csvRecord{}, fmt.Errorf("quote expects 3 or 5 columns, got %d", len(fields))
		}
		askPrice, err := parseFiniteFloat(fields[1], "askPrice")
		if err != nil {
			return csvRecord{}, err
		}
		bidPrice, err := parseFiniteFloat(fields[2], "bidPrice")
		if err != nil {
			return csvRecord{}, err
		}
		var askSize float64
		var bidSize float64
		hasSizes := false
		if len(fields) == 5 && (fields[3] != "" || fields[4] != "") {
			if fields[3] == "" || fields[4] == "" {
				return csvRecord{}, errors.New("quote askSize and bidSize must both be provided or both be empty")
			}
			askSize, err = parseFiniteFloat(fields[3], "askSize")
			if err != nil {
				return csvRecord{}, err
			}
			bidSize, err = parseFiniteFloat(fields[4], "bidSize")
			if err != nil {
				return csvRecord{}, err
			}
			hasSizes = true
		}
		return csvRecord{
			timestamp: timestamp,
			clock:     clock,
			quote: entities.Quote{
				Time:    timestamp,
				Bid:     bidPrice,
				Ask:     askPrice,
				BidSize: bidSize,
				AskSize: askSize,
			},
			hasQuoteSizes: hasSizes,
		}, nil

	case kindScalar:
		if len(fields) != 2 {
			return csvRecord{}, fmt.Errorf("scalar expects 2 columns, got %d", len(fields))
		}
		value, err := parseFiniteFloat(fields[1], "value")
		if err != nil {
			return csvRecord{}, err
		}
		return csvRecord{
			timestamp: timestamp,
			clock:     clock,
			scalar: entities.Scalar{
				Time:  timestamp,
				Value: value,
			},
		}, nil

	default:
		return csvRecord{}, fmt.Errorf("unsupported data kind %d", kind)
	}
}

func parseFiniteFloat(raw, fieldName string) (float64, error) {
	value, err := strconv.ParseFloat(raw, 64)
	if err != nil {
		return 0, fmt.Errorf("invalid %s %q: %w", fieldName, raw, err)
	}
	if math.IsNaN(value) || math.IsInf(value, 0) {
		return 0, fmt.Errorf("non-finite %s %q", fieldName, raw)
	}
	return value, nil
}

func parseTimestamp(raw string) (time.Time, error) {
	rest := strings.TrimSpace(raw)
	if len(rest) < 8 {
		return time.Time{}, errors.New("timestamp too short")
	}

	year, err := parseFixedDigits(rest[:4])
	if err != nil {
		return time.Time{}, errors.New("invalid year")
	}

	var month int
	var day int
	switch rest[4] {
	case '/', '-':
		sep := rest[4]
		if len(rest) < 10 || rest[7] != sep {
			return time.Time{}, errors.New("inconsistent or incomplete date format")
		}
		month, err = parseFixedDigits(rest[5:7])
		if err != nil {
			return time.Time{}, errors.New("invalid month")
		}
		day, err = parseFixedDigits(rest[8:10])
		if err != nil {
			return time.Time{}, errors.New("invalid day")
		}
		rest = rest[10:]
	default:
		if !isASCIIDigit(rest[4]) {
			return time.Time{}, errors.New("invalid date separator")
		}
		month, err = parseFixedDigits(rest[4:6])
		if err != nil {
			return time.Time{}, errors.New("invalid month")
		}
		day, err = parseFixedDigits(rest[6:8])
		if err != nil {
			return time.Time{}, errors.New("invalid day")
		}
		rest = rest[8:]
	}

	if month < 1 || month > 12 || day < 1 || day > 31 {
		return time.Time{}, errors.New("date out of range")
	}

	if len(rest) == 0 {
		return buildValidatedTime(year, month, day, 0, 0, 0, 0, time.UTC)
	}

	if rest[0] != ' ' && rest[0] != 'T' {
		return time.Time{}, errors.New("expected ' ' or 'T' between date and time")
	}
	rest = rest[1:]
	if len(rest) < 4 {
		return time.Time{}, errors.New("incomplete time component")
	}

	hour, err := parseFixedDigits(rest[:2])
	if err != nil || hour > 23 {
		return time.Time{}, errors.New("invalid hour")
	}
	rest = rest[2:]

	hasColon := false
	if len(rest) > 0 && rest[0] == ':' {
		hasColon = true
		rest = rest[1:]
	}
	if len(rest) < 2 {
		return time.Time{}, errors.New("incomplete minute component")
	}
	minute, err := parseFixedDigits(rest[:2])
	if err != nil || minute > 59 {
		return time.Time{}, errors.New("invalid minute")
	}
	rest = rest[2:]

	second := 0
	nanosecond := 0
	location := time.UTC

	if len(rest) > 0 {
		switch rest[0] {
		case 'Z', '+', '-':
			location, err = parseTimezone(rest)
			if err != nil {
				return time.Time{}, err
			}
			rest = ""
		case '.':
			return time.Time{}, errors.New("fractional minutes are not supported")
		default:
			if hasColon {
				if rest[0] != ':' {
					return time.Time{}, errors.New("expected ':' before seconds")
				}
				rest = rest[1:]
			} else if rest[0] == ':' {
				return time.Time{}, errors.New("unexpected ':' before seconds")
			}

			if len(rest) < 2 {
				return time.Time{}, errors.New("incomplete second component")
			}
			second, err = parseFixedDigits(rest[:2])
			if err != nil || second > 59 {
				return time.Time{}, errors.New("invalid second")
			}
			rest = rest[2:]

			if len(rest) > 0 && rest[0] == '.' {
				rest = rest[1:]
				digitCount := 0
				for digitCount < len(rest) && isASCIIDigit(rest[digitCount]) {
					digitCount++
				}
				if digitCount < 1 || digitCount > 7 {
					return time.Time{}, errors.New("fractional seconds must have between 1 and 7 digits")
				}
				scale := 100_000_000
				for idx := range digitCount {
					nanosecond += int(rest[idx]-'0') * scale
					scale /= 10
				}
				rest = rest[digitCount:]
			}

			if len(rest) > 0 {
				location, err = parseTimezone(rest)
				if err != nil {
					return time.Time{}, err
				}
				rest = ""
			}
		}
	}

	if len(rest) != 0 {
		return time.Time{}, errors.New("unexpected trailing characters")
	}

	return buildValidatedTime(year, month, day, hour, minute, second, nanosecond, location)
}

func parseTimezone(raw string) (*time.Location, error) {
	if raw == "Z" {
		return time.UTC, nil
	}
	if len(raw) < 3 || (raw[0] != '+' && raw[0] != '-') {
		return nil, errors.New("invalid timezone")
	}

	sign := 1
	if raw[0] == '-' {
		sign = -1
	}
	body := raw[1:]

	var tzHour int
	var tzMinute int
	var err error

	switch len(body) {
	case 2:
		tzHour, err = parseFixedDigits(body)
		if err != nil {
			return nil, errors.New("invalid timezone hour")
		}
	case 4:
		tzHour, err = parseFixedDigits(body[:2])
		if err != nil {
			return nil, errors.New("invalid timezone hour")
		}
		tzMinute, err = parseFixedDigits(body[2:4])
		if err != nil {
			return nil, errors.New("invalid timezone minute")
		}
	case 5:
		if body[2] != ':' {
			return nil, errors.New("invalid timezone separator")
		}
		tzHour, err = parseFixedDigits(body[:2])
		if err != nil {
			return nil, errors.New("invalid timezone hour")
		}
		tzMinute, err = parseFixedDigits(body[3:5])
		if err != nil {
			return nil, errors.New("invalid timezone minute")
		}
	default:
		return nil, errors.New("invalid timezone length")
	}

	if tzHour > 23 || tzMinute > 59 {
		return nil, errors.New("timezone offset out of range")
	}

	offsetSeconds := sign * (tzHour*3600 + tzMinute*60)
	if offsetSeconds == 0 {
		return time.UTC, nil
	}
	return time.FixedZone(raw, offsetSeconds), nil
}

func buildValidatedTime(
	year, month, day, hour, minute, second, nanosecond int,
	location *time.Location,
) (time.Time, error) {
	constructed := time.Date(year, time.Month(month), day, hour, minute, second, nanosecond, location)
	if constructed.Year() != year || int(constructed.Month()) != month || constructed.Day() != day {
		return time.Time{}, errors.New("calendar date does not exist")
	}
	return constructed, nil
}

func parseFixedDigits(segment string) (int, error) {
	total := 0
	for idx := range len(segment) {
		ch := segment[idx]
		if !isASCIIDigit(ch) {
			return 0, errors.New("non-digit character")
		}
		total = total*10 + int(ch-'0')
	}
	return total, nil
}

func isASCIIDigit(ch byte) bool {
	return ch >= '0' && ch <= '9'
}

func formatTimestamp(timestamp time.Time) string {
	utcTime := timestamp.UTC()
	if utcTime.Nanosecond() == 0 {
		return utcTime.Format("2006-01-02T15:04:05Z")
	}
	return utcTime.Format("2006-01-02T15:04:05.999999999Z")
}
