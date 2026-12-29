package main

import (
	"encoding/json"
	"math"
	"testing"

	"zpano/indicators/core/frequencyresponse"
)

func TestComponentGaps(t *testing.T) {
	source := frequencyresponse.Component{
		Min: math.Inf(-1), Max: math.Inf(1), Data: []float64{0, math.NaN(), 1.25},
	}
	encoded, err := json.Marshal(component(source))
	if err != nil || string(encoded) != `{"data":[0,null,1.25],"max":null,"min":null}` {
		t.Fatalf("unexpected component %s: %v", encoded, err)
	}
}
