package main

import (
	"bytes"
	"encoding/json"
	"fmt"
	"os"
	"path/filepath"
	"reflect"
	"slices"
	"strings"
)

func loadStudySettings(settingsPath string) (*studyConfig, string, error) {
	var layers []map[string]any
	seen := make(map[string]string)
	var dataSettingsPath string
	path := settingsPath
	for {
		raw, err := os.ReadFile(path)
		if err != nil {
			return nil, "", fmt.Errorf("read settings %q: %w", path, err)
		}
		decoder := json.NewDecoder(bytes.NewReader(raw))
		decoder.UseNumber()
		var layer map[string]any
		if err := decodeStudyJSON(decoder, &layer); err != nil {
			return nil, "", fmt.Errorf("%s: %w", path, err)
		}
		if layer == nil {
			return nil, "", fmt.Errorf("%s: decode config: top-level JSON value must be an object", path)
		}
		include, hasInclude := layer["include"]
		if len(layers) == 0 && !hasInclude {
			cfg, err := parseStudyConfig(raw)
			if err != nil {
				return nil, "", fmt.Errorf("%s: %w", path, err)
			}
			return cfg, path, nil
		}

		canonical, err := canonicalSettingsPath(path)
		if err != nil {
			return nil, "", err
		}
		if earlier, found := seen[canonical]; found {
			return nil, "", fmt.Errorf("%s: include cycle: %q refers to settings already loaded as %q", settingsPath, path, earlier)
		}
		seen[canonical] = path

		if data, ok := layer["data"].(map[string]any); ok && dataSettingsPath == "" {
			if _, setsFile := data["file"]; setsFile {
				// Resolve symlinks in the parent before CSV lookup cleans path segments.
				dir, name := filepath.Split(path)
				if dir == "" {
					dir = "."
				}
				dir, err = canonicalSettingsPath(dir)
				if err != nil {
					return nil, "", err
				}
				dataSettingsPath = filepath.Join(dir, name)
			}
		}
		delete(layer, "include")
		layers = append(layers, layer)
		if !hasInclude {
			break
		}
		includePath, ok := include.(string)
		if !ok || strings.Trim(includePath, " \t\r\n") == "" {
			return nil, "", fmt.Errorf("%s: include must be a nonblank path string", path)
		}
		if !filepath.IsAbs(includePath) {
			dir, _ := filepath.Split(path)
			includePath = dir + includePath
		}
		path = includePath
	}

	merged := layers[len(layers)-1]
	for _, layer := range slices.Backward(layers[:len(layers)-1]) {
		mergeSettings(merged, layer)
	}
	// The typed Go decoder also matches case variants. Use exact names here
	// so data.file provenance agrees with the keys used for inheritance.
	if err := checkSettingsKeys(merged, reflect.TypeFor[studyConfig]()); err != nil {
		return nil, "", fmt.Errorf("%s: %w", settingsPath, err)
	}
	if data, ok := merged["data"].(map[string]any); ok {
		if err := checkSettingsKeys(data, reflect.TypeFor[dataConfig]()); err != nil {
			return nil, "", fmt.Errorf("%s: data: %w", settingsPath, err)
		}
	}
	raw, err := json.Marshal(merged)
	if err != nil {
		return nil, "", fmt.Errorf("%s: encode merged settings: %w", settingsPath, err)
	}
	cfg, err := parseStudyConfig(raw)
	if err != nil {
		return nil, "", fmt.Errorf("%s: %w", settingsPath, err)
	}
	return cfg, dataSettingsPath, nil
}

func canonicalSettingsPath(path string) (string, error) {
	canonical, err := filepath.EvalSymlinks(path)
	if err == nil {
		canonical, err = filepath.Abs(canonical)
	}
	if err != nil {
		return "", fmt.Errorf("resolve settings path %q: %w", path, err)
	}
	return canonical, nil
}

func checkSettingsKeys(object map[string]any, schema reflect.Type) error {
	known := make(map[string]struct{}, schema.NumField())
	for field := range schema.Fields() {
		known[field.Tag.Get("json")] = struct{}{}
	}
	for key := range object {
		if _, ok := known[key]; !ok {
			return fmt.Errorf("decode config: unknown field %q", key)
		}
	}
	return nil
}

func mergeSettings(base, patch map[string]any) {
	for key, value := range patch {
		before, beforeObject := base[key].(map[string]any)
		after, afterObject := value.(map[string]any)
		if beforeObject && afterObject {
			mergeSettings(before, after)
		} else {
			base[key] = value
		}
	}
}
