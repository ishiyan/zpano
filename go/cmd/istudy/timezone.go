package main

import (
	"encoding/binary"
	"fmt"
	"os"
	"path/filepath"
	"regexp"
	"strings"
	"time"
)

// csvClock retains the wall clock and zone spelling independently of the instant.
type csvClock struct {
	wall   time.Time
	suffix string
}

func timestampSuffix(raw string) string {
	raw = strings.TrimSpace(raw)
	if i := strings.IndexAny(raw, " T"); i >= 0 {
		if j := strings.IndexAny(raw[i+1:], "Z+-"); j >= 0 {
			return raw[i+1+j:]
		}
	}
	return ""
}

func parseClock(raw string) (csvClock, error) {
	t, err := parseTimestamp(raw)
	if err != nil {
		return csvClock{}, err
	}
	return csvClock{
		wall:   time.Date(t.Year(), t.Month(), t.Day(), t.Hour(), t.Minute(), t.Second(), t.Nanosecond(), time.UTC),
		suffix: timestampSuffix(raw),
	}, nil
}

type dataTimeZone struct {
	name        string
	location    *time.Location
	fixedSuffix string
	local       bool
}

func loadDataTimeZone(raw string) (*dataTimeZone, error) {
	name := strings.TrimSpace(raw)
	if name == "" || strings.EqualFold(name, "local") {
		return &dataTimeZone{local: true}, nil
	}
	if strings.EqualFold(name, "UTC") || strings.EqualFold(name, "Z") {
		return &dataTimeZone{location: time.UTC, fixedSuffix: "Z"}, nil
	}
	if strings.HasPrefix(name, "+") || strings.HasPrefix(name, "-") {
		loc, err := parseTimezone(name)
		if err != nil {
			return nil, fmt.Errorf("data.dataTimeZone: %w", err)
		}
		return &dataTimeZone{location: loc, fixedSuffix: name}, nil
	}
	for _, part := range strings.Split(name, "/") {
		if part == "" || part == "." || part == ".." || strings.Contains(part, "\\") {
			return nil, fmt.Errorf("invalid data.dataTimeZone %q", name)
		}
	}
	root := os.Getenv("TZDIR")
	if root == "" {
		root = "/usr/share/zoneinfo"
	}
	data, err := os.ReadFile(filepath.Join(root, name))
	if err != nil {
		return nil, fmt.Errorf("data.dataTimeZone %q: %w", name, err)
	}
	loc, err := time.LoadLocationFromTZData(name, data)
	if err != nil {
		return nil, fmt.Errorf("data.dataTimeZone %q: %w", name, err)
	}
	if err := validateTZifFooter(data); err != nil {
		return nil, fmt.Errorf("data.dataTimeZone %q: %w", name, err)
	}
	return &dataTimeZone{name: name, location: loc}, nil
}

var posixName = regexp.MustCompile(`^(?:[A-Za-z]{3,}|<[^<>]+>)`)
var posixSeconds = regexp.MustCompile(`^[+-]?[0-9]{1,3}(?::[0-9]{1,2}(?::[0-9]{1,2})?)?`)
var posixDate = regexp.MustCompile(`^(?:M[0-9]{1,2}\.[0-9]\.[0-9]|J?[0-9]{1,3})`)

// The standard loader silently ignores invalid future rules. Validate them so
// every port rejects a malformed database instead of freezing the last offset.
func validateTZifFooter(data []byte) error {
	if data[4] == 0 {
		return nil
	}
	blockSize := func(header int, width uint64) (uint64, error) {
		if header < 0 || header+44 > len(data) {
			return 0, fmt.Errorf("invalid TZif header")
		}
		var c [6]uint64
		for i := range c {
			c[i] = uint64(binary.BigEndian.Uint32(data[header+20+i*4:]))
		}
		return c[3]*(width+1) + c[4]*6 + c[5] + c[2]*(width+4) + c[0] + c[1], nil
	}
	first, err := blockSize(0, 4)
	if err != nil || first+44 > uint64(len(data)) {
		return fmt.Errorf("invalid TZif block")
	}
	secondHeader := int(first + 44)
	second, err := blockSize(secondHeader, 8)
	end := uint64(secondHeader) + 44 + second
	if err != nil || end+2 > uint64(len(data)) {
		return fmt.Errorf("invalid TZif block")
	}
	footer := data[end:]
	if footer[0] != '\n' || footer[len(footer)-1] != '\n' {
		return fmt.Errorf("invalid TZif footer")
	}
	rest := string(footer[1 : len(footer)-1])
	if rest == "" {
		return nil
	}
	take := func(pattern *regexp.Regexp) (string, bool) {
		value := pattern.FindString(rest)
		if value == "" {
			return "", false
		}
		rest = rest[len(value):]
		return value, true
	}
	takeSeconds := func() bool {
		value, ok := take(posixSeconds)
		if !ok {
			return false
		}
		parts := strings.Split(strings.TrimLeft(value, "+-"), ":")
		for i, part := range parts {
			n, err := parseFixedDigits(part)
			if err != nil || (i == 0 && n > 167) || (i > 0 && n > 59) {
				return false
			}
		}
		return true
	}
	if _, ok := take(posixName); !ok || !takeSeconds() {
		return fmt.Errorf("invalid TZif future rule")
	}
	if rest == "" {
		return nil
	}
	if _, ok := take(posixName); !ok {
		return fmt.Errorf("invalid TZif future rule")
	}
	if !strings.HasPrefix(rest, ",") && !takeSeconds() {
		return fmt.Errorf("invalid TZif future rule")
	}
	for range 2 {
		if !strings.HasPrefix(rest, ",") {
			return fmt.Errorf("invalid TZif future rule")
		}
		rest = rest[1:]
		value, ok := take(posixDate)
		if !ok {
			return fmt.Errorf("invalid TZif future rule")
		}
		if value[0] == 'M' {
			parts := strings.Split(value[1:], ".")
			month, _ := parseFixedDigits(parts[0])
			week, _ := parseFixedDigits(parts[1])
			day, _ := parseFixedDigits(parts[2])
			if month < 1 || month > 12 || week < 1 || week > 5 || day > 6 {
				return fmt.Errorf("invalid TZif future date")
			}
		} else {
			julian := value[0] == 'J'
			day, _ := parseFixedDigits(strings.TrimPrefix(value, "J"))
			if day > 365 || (julian && day == 0) {
				return fmt.Errorf("invalid TZif future date")
			}
		}
		if strings.HasPrefix(rest, "/") {
			rest = rest[1:]
			if !takeSeconds() {
				return fmt.Errorf("invalid TZif future time")
			}
		}
	}
	if rest != "" {
		return fmt.Errorf("invalid TZif future rule")
	}
	return nil
}

func offsetSuffix(offset int, negativeZero bool) (string, error) {
	if offset%60 != 0 || offset <= -86400 || offset >= 86400 {
		return "", fmt.Errorf("timezone offset cannot be represented as ±HH:MM")
	}
	sign := "+"
	if offset < 0 || negativeZero {
		sign = "-"
	}
	if offset < 0 {
		offset = -offset
	}
	return fmt.Sprintf("%s%02d:%02d", sign, offset/3600, offset%3600/60), nil
}

func (zone *dataTimeZone) resolve(clock csvClock, filter bool) (time.Time, string, error) {
	suffix := clock.suffix
	offset := 0
	if zone.local || (filter && suffix != "") {
		if suffix != "" {
			loc, err := parseTimezone(suffix)
			if err != nil {
				return time.Time{}, "", err
			}
			_, offset = clock.wall.In(loc).Zone()
		}
	} else if zone.fixedSuffix != "" {
		suffix = zone.fixedSuffix
		_, offset = clock.wall.In(zone.location).Zone()
	} else {
		// Enumerate offsets in the surrounding intervals rather than letting
		// time.Date silently pick an occurrence or normalize a DST gap.
		offsets := make(map[int]bool)
		limit := clock.wall.Add(48 * time.Hour)
		for cursor := clock.wall.Add(-48 * time.Hour); !cursor.After(limit); {
			t := cursor.In(zone.location)
			_, candidate := t.Zone()
			offsets[candidate] = true
			_, end := t.ZoneBounds()
			if end.IsZero() || end.After(limit) {
				break
			}
			cursor = end
		}
		matches := 0
		for candidate := range offsets {
			instant := clock.wall.Add(-time.Duration(candidate) * time.Second)
			_, actual := instant.In(zone.location).Zone()
			if actual == candidate {
				offset = candidate
				matches++
			}
		}
		if matches == 0 {
			return time.Time{}, "", fmt.Errorf("nonexistent local time in %s", zone.name)
		}
		if matches > 1 {
			return time.Time{}, "", fmt.Errorf("ambiguous local time in %s", zone.name)
		}
		suffix = "+"
	}
	if suffix != "" && suffix != "Z" {
		var err error
		suffix, err = offsetSuffix(offset, offset == 0 && strings.HasPrefix(suffix, "-"))
		if err != nil {
			return time.Time{}, "", err
		}
	}
	text := strings.TrimSuffix(formatTimestamp(clock.wall), "Z") + suffix
	return clock.wall.Add(-time.Duration(offset) * time.Second), text, nil
}

func (zone *dataTimeZone) filter(raw string, upper bool) (time.Time, error) {
	clock, err := parseClock(raw)
	if err != nil {
		return time.Time{}, err
	}
	if upper && !strings.ContainsAny(strings.TrimSpace(raw), " T") {
		clock.wall = clock.wall.Add(24*time.Hour - time.Nanosecond)
	}
	t, _, err := zone.resolve(clock, true)
	return t, err
}
