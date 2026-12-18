package continuationindex

import (
	"fmt"
	"strconv"
	"strings"

	"zpano/entities"
	"zpano/indicators/core"
)

// Params configures Ehlers' Continuation Index (CONI).
type Params struct {
	// Gamma is the stage retention coefficient in [0, 1). Default: 0.8.
	Gamma float64
	// Order is the number of stages, from 1 to 10. Default: 8.
	Order int
	// Length is the positive normalization window and slow filter period. Default: 40.
	Length int
	// BarComponent selects the bar input. If zero, Close is used and omitted from the mnemonic.
	BarComponent entities.BarComponent
	// QuoteComponent selects the quote input. If zero, Mid is used and omitted from the mnemonic.
	QuoteComponent entities.QuoteComponent
	// TradeComponent selects the trade input. If zero, Price is used and omitted from the mnemonic.
	TradeComponent entities.TradeComponent
}

func (p Params) withDefaultComponents() Params {
	if p.BarComponent == 0 {
		p.BarComponent = entities.DefaultBarComponent
	}
	if p.QuoteComponent == 0 {
		p.QuoteComponent = entities.DefaultQuoteComponent
	}
	if p.TradeComponent == 0 {
		p.TradeComponent = entities.DefaultTradeComponent
	}
	return p
}

// Mnemonic returns the indicator mnemonic for p.
func (p Params) Mnemonic() string {
	p = p.withDefaultComponents()
	gammaText := "0"
	if p.Gamma != 0 {
		gammaText = strings.Replace(strconv.FormatFloat(p.Gamma, 'g', -1, 64), "e-0", "e-", 1)
	}
	suffix := core.ComponentTripleMnemonic(p.BarComponent, p.QuoteComponent, p.TradeComponent)
	return fmt.Sprintf("coni(%s, %d, %d%s)", gammaText, p.Order, p.Length, suffix)
}

// DefaultParams returns Ehlers' September 2025 article defaults.
func DefaultParams() *Params {
	return &Params{Gamma: 0.8, Order: 8, Length: 40}
}
