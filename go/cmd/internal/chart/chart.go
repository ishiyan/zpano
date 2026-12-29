package chart

import (
	"fmt"
	"os"
	"path/filepath"
	"strings"
)

func OutputPaths(outputArg, baseName string) (string, string) {
	trimmed := strings.TrimSpace(outputArg)
	if trimmed == "" {
		return baseName + "-data.json", baseName + "-layout.json"
	}

	if strings.HasSuffix(trimmed, "/") || strings.HasSuffix(trimmed, string(filepath.Separator)) {
		return filepath.Join(trimmed, baseName+"-data.json"), filepath.Join(trimmed, baseName+"-layout.json")
	}
	if info, err := os.Stat(trimmed); err == nil && info.IsDir() {
		return filepath.Join(trimmed, baseName+"-data.json"), filepath.Join(trimmed, baseName+"-layout.json")
	}

	for _, suffix := range []string{"-data.json", "-layout.json", ".data.json", ".layout.json", ".json"} {
		if base, found := strings.CutSuffix(trimmed, suffix); found && base != "" {
			trimmed = base
			break
		}
	}

	return trimmed + "-data.json", trimmed + "-layout.json"
}

func Slug(raw string) string {
	var builder strings.Builder
	prevDash := false

	for _, ch := range strings.ToLower(strings.TrimSpace(raw)) {
		switch {
		case (ch >= 'a' && ch <= 'z') || (ch >= '0' && ch <= '9') || ch == '_':
			builder.WriteRune(ch)
			prevDash = false
		case ch == '%':
			if builder.Len() > 0 && !prevDash {
				builder.WriteByte('-')
			}
			builder.WriteString("pct")
			prevDash = false
		default:
			if builder.Len() > 0 && !prevDash {
				builder.WriteByte('-')
				prevDash = true
			}
		}
	}

	return strings.Trim(builder.String(), "-")
}

func UniqueKey(candidate string, used map[string]bool) string {
	if !used[candidate] {
		used[candidate] = true
		return candidate
	}
	counter := 2
	for {
		suffixed := fmt.Sprintf("%s-%d", candidate, counter)
		if !used[suffixed] {
			used[suffixed] = true
			return suffixed
		}
		counter++
	}
}
