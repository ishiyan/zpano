package factory_test

import (
	"testing"

	"zpano/indicators/core"
	"zpano/indicators/factory"
	"zpano/indicators/johnehlers/adaptivebandpassindicator"
)

func TestAdaptiveBandPassIndicatorFactory(t *testing.T) {
	identifier := core.AdaptiveBandPassIndicator
	for _, testCase := range []struct {
		params   string
		warmup   int
		mnemonic string
	}{
		{`{}`, 50, "adabpi(10, 48, 3, 48, 10, 0.3)"},
		{`{"averagingLength":0,"smoothingPeriod":10.5,"bandwidth":0.1}`, 95, "adabpi(10, 48, 0, 48, 10.5, 0.1)"},
	} {
		indicator, err := factory.New(identifier, testCase.params)
		if err != nil {
			t.Fatal(err)
		}
		adabpi, ok := indicator.(*adaptivebandpassindicator.AdaptiveBandPassIndicator)
		if !ok || adabpi.WarmupBars() != testCase.warmup || adabpi.Metadata().Mnemonic != testCase.mnemonic {
			t.Fatalf("incorrect factory result for %s: %T", testCase.params, indicator)
		}
	}
	for _, params := range []string{
		`{"bandwidth":0}`, `{"bandwidth":2.25}`, `{"bandwidth":1e-10}`,
		`{"bandwidth":null}`, `{"bandwidth":true}`, `{"bandwidth":"0.1"}`,
		`{"barComponent":99}`, `{"unknown":1}`,
	} {
		if _, err := factory.New(identifier, params); err == nil {
			t.Fatalf("accepted %s", params)
		}
	}
}
