package main

import (
	"bytes"
	"encoding/json"
	"fmt"
	"math"
	"os"
	"path/filepath"
	"strings"

	"zpano/cmd/internal/chart"
	"zpano/indicators/core"
	"zpano/indicators/core/frequencyresponse"
	"zpano/indicators/core/outputs/shape"
	"zpano/indicators/factory"
)

const (
	maxWarmup                   = 10000
	phaseDegreesUnwrappingLimit = 179.0
)

type settingsEntry struct {
	Key        string          `json:"key"`
	Identifier core.Identifier `json:"identifier"`
	Params     json.RawMessage `json:"params"`
}

type settings struct {
	Description  string          `json:"description"`
	SignalLength int             `json:"signalLength"`
	Indicators   []settingsEntry `json:"indicators"`
	Layout       json.RawMessage `json:"layout"`
}

func main() {
	if err := run(os.Args[1:]); err != nil {
		fmt.Fprintln(os.Stderr, "ifres:", err)
		os.Exit(1)
	}
}

func run(args []string) error {
	summary := len(args) > 0 && args[0] == "--summary"
	if summary {
		args = args[1:]
	}
	if len(args) < 1 || len(args) > 2 || (summary && len(args) != 1) {
		return fmt.Errorf("usage: ifres <settings.json> [output-prefix-or-dir] | ifres --summary <settings.json>")
	}
	raw, err := os.ReadFile(args[0])
	if err != nil {
		return err
	}
	cfg := settings{SignalLength: 1024, Layout: json.RawMessage("{}")}
	var target any = &cfg
	if bytes.HasPrefix(bytes.TrimSpace(raw), []byte("[")) {
		target = &cfg.Indicators
	}
	if err := json.Unmarshal(raw, target); err != nil {
		return err
	}
	if len(cfg.Indicators) == 0 || cfg.Layout[0] != '{' {
		return fmt.Errorf("expected a nonempty indicators array and an optional layout object")
	}
	if cfg.SignalLength < 4 || cfg.SignalLength&(cfg.SignalLength-1) != 0 {
		return fmt.Errorf("signalLength must be a power of two >= 4")
	}
	var series bytes.Buffer
	series.WriteByte('{')
	used := make(map[string]bool)
	var frequencies []float64
	for index, entry := range cfg.Indicators {
		if descriptor, ok := core.DescriptorOf(entry.Identifier); !ok || descriptor.InputRequirement != core.ScalarInput {
			return fmt.Errorf("indicators[%d]: expected a scalar-input indicator", index)
		}
		params := string(entry.Params)
		if params == "" {
			params = "{}"
		}
		if params[0] != '{' {
			return fmt.Errorf("indicators[%d].params must be an object", index)
		}
		probe, err := factory.New(entry.Identifier, params)
		if err != nil {
			return fmt.Errorf("indicators[%d]: %w", index, err)
		}
		updater, ok := probe.(frequencyresponse.Updater)
		outputs := probe.Metadata().Outputs
		if !ok || len(outputs) == 0 || outputs[0].Shape != shape.Scalar {
			return fmt.Errorf("%s requires a scalar update method", entry.Identifier)
		}
		warmup := detectWarmup(updater, probe)
		ind, err := factory.New(entry.Identifier, params)
		if err != nil {
			return err
		}
		response, err := frequencyresponse.Calculate(cfg.SignalLength, ind.(frequencyresponse.Updater), warmup, phaseDegreesUnwrappingLimit)
		if err != nil {
			return fmt.Errorf("%s: %w", entry.Identifier, err)
		}
		if summary {
			printFrequencyResponse(response, warmup)
			continue
		}
		frequencies = response.NormalizedFrequency
		key := strings.TrimSpace(entry.Key)
		if key == "" {
			key = chart.Slug(response.Label)
		}
		if key == "" {
			key = fmt.Sprintf("series-%d", index+1)
		}
		if index > 0 {
			series.WriteByte(',')
		}
		encoded, _ := json.Marshal(chart.UniqueKey(key, used))
		series.Write(encoded)
		series.WriteByte(':')
		if err := json.NewEncoder(&series).Encode(map[string]any{
			"mnemonic": response.Label, "warmup": warmup,
			"powerPercent": component(response.PowerPercent), "powerDecibel": component(response.PowerDecibel),
			"amplitudePercent": component(response.AmplitudePercent), "amplitudeDecibel": component(response.AmplitudeDecibel),
			"phaseDegrees": component(response.PhaseDegrees), "phaseDegreesUnwrapped": component(response.PhaseDegreesUnwrapped),
		}); err != nil {
			return err
		}
	}
	if summary {
		return nil
	}
	series.WriteByte('}')
	data, err := json.Marshal(map[string]any{
		"description": cfg.Description, "signalLength": cfg.SignalLength,
		"frequencies": frequencies, "series": json.RawMessage(series.Bytes()),
	})
	if err != nil {
		return err
	}
	output := ""
	if len(args) == 2 {
		output = args[1]
	}
	dataPath, layoutPath := chart.OutputPaths(output, "fres")
	if err := os.MkdirAll(filepath.Dir(dataPath), 0o755); err != nil {
		return err
	}
	if err := os.WriteFile(dataPath, data, 0o644); err != nil {
		return err
	}
	return os.WriteFile(layoutPath, cfg.Layout, 0o644)
}

func finite(value float64) any {
	if math.IsNaN(value) || math.IsInf(value, 0) {
		return nil
	}
	return value
}

func component(source frequencyresponse.Component) map[string]any {
	values := make([]any, len(source.Data))
	for index, value := range source.Data {
		values[index] = finite(value)
	}
	return map[string]any{"data": values, "min": finite(source.Min), "max": finite(source.Max)}
}

// detectWarmup feeds zeros into the indicator until it is primed,
// returning the number of samples needed.
func detectWarmup(updater frequencyresponse.Updater, ind core.Indicator) int {
	for i := range maxWarmup {
		if ind.IsPrimed() {
			return i
		}

		updater.Update(0)
	}

	return maxWarmup
}

// printFrequencyResponse prints a summary of the frequency response data.
func printFrequencyResponse(fr *frequencyresponse.FrequencyResponse, warmup int) {
	fmt.Printf("=== %s (warmup=%d) ===\n", fr.Label, warmup)
	fmt.Printf("  Spectrum length: %d\n", len(fr.NormalizedFrequency))

	printComponent("PowerPercent", fr.PowerPercent)
	printComponent("PowerDecibel", fr.PowerDecibel)
	printComponent("AmplitudePercent", fr.AmplitudePercent)
	printComponent("AmplitudeDecibel", fr.AmplitudeDecibel)
	printComponent("PhaseDegrees", fr.PhaseDegrees)
	printComponent("PhaseDegreesUnwrapped", fr.PhaseDegreesUnwrapped)

	fmt.Println()
}

// printComponent prints min, max, and a few sample values from a frequency response component.
func printComponent(name string, c frequencyresponse.Component) {
	fmt.Printf("  %-25s min=%10.4f  max=%10.4f", name, c.Min, c.Max)

	n := len(c.Data)
	if n == 0 {
		fmt.Println()
		return
	}

	// Print first 3 and last 3 values as a preview.
	preview := 3
	if n <= preview*2 {
		fmt.Printf("  data=%v", c.Data)
	} else {
		fmt.Printf("  data=[%.4f %.4f %.4f ... %.4f %.4f %.4f]",
			c.Data[0], c.Data[1], c.Data[2],
			c.Data[n-3], c.Data[n-2], c.Data[n-1])
	}

	fmt.Println()
}
