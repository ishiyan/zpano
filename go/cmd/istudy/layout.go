package main

import (
	"bytes"
	"encoding/json"
	"fmt"
	"reflect"
)

func toolLayoutOption(key string) bool {
	switch key {
	case "pricePaneHeight", "indicatorPaneHeight", "heatmapPaneHeight", "interpolation":
		return true
	}
	return false
}

// Viewer settings remain opaque so new annotation kinds need no CLI changes.
func (opts *layoutOptions) UnmarshalJSON(raw []byte) error {
	type knownOptions layoutOptions
	var known knownOptions
	var fields map[string]json.RawMessage
	if err := json.Unmarshal(raw, &fields); err != nil {
		return err
	}
	// Match JSON names exactly; unrelated viewer keys must not configure the
	// generator through encoding/json's case-insensitive struct matching.
	typed := make(map[string]json.RawMessage)
	typ := reflect.TypeOf(known)
	for i := 0; i < typ.NumField(); i++ {
		key := typ.Field(i).Tag.Get("json")
		if value, ok := fields[key]; ok && key != "-" {
			typed[key] = value
		}
	}
	knownRaw, err := json.Marshal(typed)
	if err != nil {
		return err
	}
	if err := json.Unmarshal(knownRaw, &known); err != nil {
		return err
	}
	decoder := json.NewDecoder(bytes.NewReader(raw))
	decoder.UseNumber()
	var viewer map[string]any
	if err := decoder.Decode(&viewer); err != nil {
		return err
	}
	for key := range viewer {
		if toolLayoutOption(key) {
			delete(viewer, key)
		}
	}
	for _, key := range []string{"pricePane", "navigationPane"} {
		if value := viewer[key]; value != nil {
			if _, ok := value.(map[string]any); !ok {
				return fmt.Errorf("layout.%s must be an object or null", key)
			}
		}
	}
	if value := viewer["indicatorPanes"]; value != nil {
		panes, ok := value.([]any)
		if !ok {
			return fmt.Errorf("layout.indicatorPanes must be an array or null")
		}
		for i, pane := range panes {
			if _, ok := pane.(map[string]any); !ok {
				return fmt.Errorf("layout.indicatorPanes[%d] must be an object", i)
			}
		}
	}
	*opts = layoutOptions(known)
	opts.viewerOptions = viewer
	return nil
}

type layoutContext int

const (
	layoutRoot layoutContext = iota
	layoutPaneContext
	layoutOther
)

func additiveLayoutArray(key string) bool {
	switch key {
	case "annotations", "lines", "bands", "lineAreas", "horizontals":
		return true
	}
	return false
}

func mergeLayout(base, override any, context layoutContext) any {
	baseObject, baseOK := base.(map[string]any)
	patch, patchOK := override.(map[string]any)
	if !baseOK || !patchOK {
		return override
	}
	merged := make(map[string]any, len(baseObject)+len(patch))
	for key, value := range baseObject {
		merged[key] = value
	}
	for key, value := range patch {
		original := merged[key]
		before, beforeOK := original.([]any)
		after, afterOK := value.([]any)
		if beforeOK && afterOK && context == layoutRoot && key == "indicatorPanes" {
			panes := append([]any{}, before...)
			for i, pane := range after {
				if i < len(panes) {
					panes[i] = mergeLayout(panes[i], pane, layoutPaneContext)
				} else {
					panes = append(panes, pane)
				}
			}
			merged[key] = panes
		} else if beforeOK && afterOK && context == layoutPaneContext && (additiveLayoutArray(key) || key == "series") {
			items := append([]any{}, before...)
			for _, item := range after {
				duplicate := false
				if key == "series" {
					for _, existing := range items {
						if reflect.DeepEqual(existing, item) {
							duplicate = true
							break
						}
					}
				}
				if !duplicate {
					items = append(items, item)
				}
			}
			merged[key] = items
		} else {
			child := layoutOther
			if context == layoutRoot && (key == "pricePane" || key == "navigationPane") {
				child = layoutPaneContext
			}
			merged[key] = mergeLayout(original, value, child)
		}
	}
	return merged
}

func (file studyLayoutFile) MarshalJSON() ([]byte, error) {
	type generatedLayout studyLayoutFile
	raw, err := marshalNoEscape(generatedLayout(file))
	if err != nil || len(file.viewerOptions) == 0 {
		return raw, err
	}
	decoder := json.NewDecoder(bytes.NewReader(raw))
	decoder.UseNumber()
	var generated map[string]any
	if err := decoder.Decode(&generated); err != nil {
		return nil, err
	}
	return marshalNoEscape(mergeLayout(generated, file.viewerOptions, layoutRoot))
}
