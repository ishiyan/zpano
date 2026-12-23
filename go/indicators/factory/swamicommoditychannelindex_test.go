package factory_test

import (
	"testing"

	"zpano/indicators/core"
	"zpano/indicators/factory"
	"zpano/indicators/johnehlers/swamicommoditychannelindex"
)

func TestSwamiCommodityChannelIndexFactory(t *testing.T) {
	identifier := core.SwamiCommodityChannelIndex
	for _, testCase := range []struct {
		params   string
		warmup   int
		mnemonic string
	}{
		{`{}`, 47, "swacci(12, 48, 0.33)"},
		{`{"minPeriod":2,"maxPeriod":258,"alpha":1}`, 257, "swacci(2, 258, 1)"},
	} {
		indicator, err := factory.New(identifier, testCase.params)
		if err != nil {
			t.Fatal(err)
		}
		swami, ok := indicator.(*swamicommoditychannelindex.SwamiCommodityChannelIndex)
		if !ok || swami.WarmupBars() != testCase.warmup || swami.Metadata().Mnemonic != testCase.mnemonic {
			t.Fatalf("incorrect factory result for %s: %T", testCase.params, indicator)
		}
	}
	for _, params := range []string{
		`{"minPeriod":1}`, `{"maxPeriod":2}`, `{"minPeriod":2.5}`, `{"minPeriod":true}`,
		`{"alpha":0}`, `{"alpha":1.1}`, `{"alpha":null}`, `{"alpha":true}`, `{"unknown":1}`,
	} {
		if _, err := factory.New(identifier, params); err == nil {
			t.Fatalf("accepted %s", params)
		}
	}
}
