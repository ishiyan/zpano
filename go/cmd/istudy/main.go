// Package main implements istudy, a command-line tool that generates
// indicator-study data and layout JSON files from CSV historical market data
// and a JSON study configuration.
//
// Usage:
//
//	istudy <settings.json> [output-prefix-or-dir]
package main

import (
	"fmt"
	"os"
	"path/filepath"
	"strings"
)

func main() {
	if err := run(os.Args[1:]); err != nil {
		fmt.Fprintf(os.Stderr, "istudy: %v\n", err)
		os.Exit(1)
	}
}

func run(args []string) error {
	if len(args) < 1 || len(args) > 2 {
		return fmt.Errorf("usage: istudy <settings.json> [output-prefix-or-dir]")
	}

	settingsPath := args[0]
	rawSettings, err := os.ReadFile(settingsPath)
	if err != nil {
		return fmt.Errorf("read settings %q: %w", settingsPath, err)
	}

	cfg, err := parseStudyConfig(rawSettings)
	if err != nil {
		return fmt.Errorf("%s: %w", settingsPath, err)
	}

	delimiter, err := resolveDelimiter(cfg.Data.Delimiter)
	if err != nil {
		return err
	}

	kind, err := parseDataKind(cfg.Data.Type)
	if err != nil {
		return err
	}

	csvPath := resolveInputFile(settingsPath, cfg.Data.File)
	records, err := loadCSVFile(csvPath, kind, delimiter, cfg.Data.HasHeader)
	if err != nil {
		return err
	}

	dataFile, layoutFile, err := buildStudy(cfg, records)
	if err != nil {
		return err
	}

	outArg := ""
	if len(args) == 2 {
		outArg = args[1]
	}
	dataOutPath, layoutOutPath := resolveOutputPaths(outArg)

	if parentDir := filepath.Dir(dataOutPath); parentDir != "." && parentDir != "" {
		if mkErr := os.MkdirAll(parentDir, 0o755); mkErr != nil {
			return fmt.Errorf("create output directory %q: %w", parentDir, mkErr)
		}
	}

	dataBytes, err := marshalIndentedJSON(dataFile)
	if err != nil {
		return fmt.Errorf("marshal study data: %w", err)
	}
	if err := os.WriteFile(dataOutPath, dataBytes, 0o644); err != nil {
		return fmt.Errorf("write %q: %w", dataOutPath, err)
	}

	layoutBytes, err := marshalIndentedJSON(layoutFile)
	if err != nil {
		return fmt.Errorf("marshal study layout: %w", err)
	}
	if err := os.WriteFile(layoutOutPath, layoutBytes, 0o644); err != nil {
		return fmt.Errorf("write %q: %w", layoutOutPath, err)
	}

	fmt.Printf("wrote %s and %s\n", dataOutPath, layoutOutPath)
	return nil
}

func resolveInputFile(settingsPath, configuredPath string) string {
	if filepath.IsAbs(configuredPath) {
		return configuredPath
	}
	fromSettingsDir := filepath.Join(filepath.Dir(settingsPath), configuredPath)
	if _, err := os.Stat(fromSettingsDir); err == nil {
		return fromSettingsDir
	}
	if _, err := os.Stat(configuredPath); err == nil {
		return configuredPath
	}
	return fromSettingsDir
}

func resolveOutputPaths(outputArg string) (string, string) {
	trimmed := strings.TrimSpace(outputArg)
	if trimmed == "" {
		return "study-data.json", "study-layout.json"
	}

	if strings.HasSuffix(trimmed, "/") || strings.HasSuffix(trimmed, string(filepath.Separator)) {
		return filepath.Join(trimmed, "study-data.json"), filepath.Join(trimmed, "study-layout.json")
	}
	if info, err := os.Stat(trimmed); err == nil && info.IsDir() {
		return filepath.Join(trimmed, "study-data.json"), filepath.Join(trimmed, "study-layout.json")
	}

	for _, suffix := range []string{"-data.json", "-layout.json", ".data.json", ".layout.json", ".json"} {
		if base, found := strings.CutSuffix(trimmed, suffix); found && base != "" {
			trimmed = base
			break
		}
	}

	return trimmed + "-data.json", trimmed + "-layout.json"
}
