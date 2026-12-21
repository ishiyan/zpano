package factory_test

import (
	"testing"

	"zpano/indicators/core"
	"zpano/indicators/factory"
)

func TestRocketRsiFactory(t *testing.T) {
	t.Parallel()
	for _, testCase := range []struct{ params, want string }{
		{"{}", "rorsi(8, 10)"},
		{"{\"smoothLength\":8.5,\"rsiLength\":2,\"barComponent\":\"open\"}", "rorsi(8.5, 2, o)"},
	} {
		indicator, err := factory.New(core.RocketRsi, testCase.params)
		if err != nil {
			t.Fatal(err)
		}
		if got := indicator.Metadata().Mnemonic; got != testCase.want {
			t.Fatalf("got %q, want %q", got, testCase.want)
		}
	}
	for _, params := range []string{
		"{\"smoothLength\":2.9}", "{\"smoothLength\":1e300}", "{\"smoothLength\":true}", "{\"smoothLength\":\"8\"}",
		"{\"rsiLength\":0}", "{\"rsiLength\":-1}", "{\"rsiLength\":1.5}", "{\"rsiLength\":null}", "{\"unknown\":1}",
	} {
		if _, err := factory.New(core.RocketRsi, params); err == nil {
			t.Fatalf("accepted invalid parameters %s", params)
		}
	}
}
