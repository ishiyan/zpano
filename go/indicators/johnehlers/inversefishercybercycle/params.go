package inversefishercybercycle

import (
	"strconv"
	"strings"

	"zpano/entities"
	"zpano/indicators/core"
)

// Params configures the Cyber Cycle coefficient and the input components.
type Params struct {
	// Alpha is the coefficient in (0, 1] whose pole (1 - Alpha) is below one. Default: 0.07.
	Alpha float64
	// BarComponent selects the bar input. Zero uses Close and omits it from the mnemonic.
	BarComponent entities.BarComponent
	// QuoteComponent selects the quote input. Zero uses Mid and omits it from the mnemonic.
	QuoteComponent entities.QuoteComponent
	// TradeComponent selects the trade input. Zero uses Price and omits it from the mnemonic.
	TradeComponent entities.TradeComponent
}

// DefaultParams returns the default IFCC parameters.
func DefaultParams() *Params {
	return &Params{Alpha: 0.07}
}

func (p Params) components() (entities.BarComponent, entities.QuoteComponent, entities.TradeComponent) {
	bar, quote, trade := p.BarComponent, p.QuoteComponent, p.TradeComponent
	if bar == 0 {
		bar = entities.DefaultBarComponent
	}
	if quote == 0 {
		quote = entities.DefaultQuoteComponent
	}
	if trade == 0 {
		trade = entities.DefaultTradeComponent
	}
	return bar, quote, trade
}

// Mnemonic returns the mnemonic for the specified parameters.
func (p Params) Mnemonic() string {
	var number string
	if p.Alpha > 0 && p.Alpha < 1e-6 {
		number = strings.Replace(strconv.FormatFloat(p.Alpha, 'e', -1, 64), "e-0", "e-", 1)
	} else {
		number = strconv.FormatFloat(p.Alpha, 'f', -1, 64)
	}
	bar, quote, trade := p.components()
	return "ifcc(" + number + core.ComponentTripleMnemonic(bar, quote, trade) + ")"
}
