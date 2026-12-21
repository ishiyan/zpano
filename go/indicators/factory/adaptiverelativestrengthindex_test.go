package factory_test

import (
	"testing"

	"zpano/indicators/core"
	"zpano/indicators/factory"
	"zpano/indicators/johnehlers/adaptiverelativestrengthindex"
)

func TestAdaptiveRelativeStrengthIndexFactory(t *testing.T) {
	identifier := core.AdaptiveRelativeStrengthIndex
	for _, testCase := range []struct {
		input    string
		warmup   int
		mnemonic string
	}{
		{`{}`, 50, "adarsi(10, 48, 3, 48, 10)"},
		{`{"averagingLength":0,"smoothingPeriod":10.5}`, 95, "adarsi(10, 48, 0, 48, 10.5)"},
	} {
		indicator, err := factory.New(identifier, testCase.input)
		if err != nil {
			t.Fatal(err)
		}
		adarsi := indicator.(*adaptiverelativestrengthindex.AdaptiveRelativeStrengthIndex)
		if adarsi.WarmupBars() != testCase.warmup || adarsi.Metadata().Mnemonic != testCase.mnemonic {
			t.Fatalf("incorrect factory configuration: %+v", adarsi.Parameters())
		}
	}
	for _, input := range []string{`{"minPeriod":5}`, `{"maxPeriod":9}`, `{"averagingLength":1}`,
		`{"averagingLength":true}`, `{"smoothingPeriod":null}`, `{"smoothingPeriod":1}`,
		`{"highpassPeriod":4}`, `{"highpassPeriod":1e308}`, `{"barComponent":99}`, `{"unknown":1}`} {
		if _, err := factory.New(identifier, input); err == nil {
			t.Fatalf("accepted %s", input)
		}
	}
}
