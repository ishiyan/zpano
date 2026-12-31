package main

import (
	"encoding/json"
	"os"

	"zpano/indicators/core"
	"zpano/indicators/core/frequencyresponse"
	"zpano/indicators/factory"
)

func component(values frequencyresponse.Component) map[string]any {
	return map[string]any{"data": values.Data, "min": values.Min, "max": values.Max}
}

func main() {
	var settings struct {
		Description  string
		SignalLength int
		Layout       json.RawMessage
		Indicators   []struct {
			Key        string
			Identifier core.Identifier
			Params     json.RawMessage
		}
	}
	if err := json.NewDecoder(os.Stdin).Decode(&settings); err != nil {
		panic(err)
	}
	const prehistory = 128
	series := make(map[string]any)
	for _, entry := range settings.Indicators {
		indicator, err := factory.New(entry.Identifier, string(entry.Params))
		if err != nil {
			panic(err)
		}
		response, err := frequencyresponse.Calculate(settings.SignalLength, indicator.(frequencyresponse.Updater), prehistory, 179)
		if err != nil {
			panic(err)
		}
		series[entry.Key] = map[string]any{
			"mnemonic": response.Label, "warmup": prehistory,
			"amplitudeDecibel": component(response.AmplitudeDecibel), "amplitudePercent": component(response.AmplitudePercent),
			"phaseDegrees": component(response.PhaseDegrees), "phaseDegreesUnwrapped": component(response.PhaseDegreesUnwrapped),
			"powerDecibel": component(response.PowerDecibel), "powerPercent": component(response.PowerPercent),
		}
	}
	frequencies := make([]float64, settings.SignalLength/2-1)
	for index := range frequencies {
		frequencies[index] = 2 * float64(index+1) / float64(settings.SignalLength)
	}
	if err := os.WriteFile(os.Args[1], settings.Layout, 0644); err != nil {
		panic(err)
	}
	if err := json.NewEncoder(os.Stdout).Encode(map[string]any{
		"description": settings.Description, "signalLength": settings.SignalLength,
		"frequencies": frequencies, "series": series,
	}); err != nil {
		panic(err)
	}
}
