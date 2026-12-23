package factory_test

import (
	"testing"

	"zpano/indicators/core"
	"zpano/indicators/factory"
	"zpano/indicators/johnehlers/adaptivecommoditychannelindex"
)

func TestAdaptiveCommodityChannelIndexFactory(t *testing.T) {
	identifier := core.AdaptiveCommodityChannelIndex
	for _, testCase := range []struct {
		params   string
		warmup   int
		mnemonic string
	}{
		{`{}`, 94, "adacci(10, 48, 3, 48, 10)"},
		{`{"averagingLength":0,"smoothingPeriod":10.5}`, 95, "adacci(10, 48, 0, 48, 10.5)"},
	} {
		indicator, err := factory.New(identifier, testCase.params)
		if err != nil {
			t.Fatal(err)
		}
		adacci, ok := indicator.(*adaptivecommoditychannelindex.AdaptiveCommodityChannelIndex)
		if !ok || adacci.WarmupBars() != testCase.warmup || adacci.Metadata().Mnemonic != testCase.mnemonic {
			t.Fatalf("incorrect factory result for %s: %T", testCase.params, indicator)
		}
	}
	for _, params := range []string{
		`{"minPeriod":5}`, `{"maxPeriod":9}`, `{"averagingLength":1}`,
		`{"smoothingPeriod":null}`, `{"averagingLength":true}`, `{"highpassPeriod":"48"}`,
		`{"barComponent":99}`, `{"unknown":1}`,
	} {
		if _, err := factory.New(identifier, params); err == nil {
			t.Fatalf("accepted %s", params)
		}
	}
}
