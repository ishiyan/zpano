package swissarmyknife

import (
	"errors"
	"fmt"
	"math"
	"sync"

	"zpano/entities"
	"zpano/indicators/core"
)

type coefficients struct {
	c0, c1, b0, b1, b2, a1, a2 float64
}

func filterCoefficients(filterType string, n int, period, delta float64) coefficients {
	c := coefficients{c0: 1, b0: 1}
	angle := 2 * math.Pi / period
	switch filterType {
	case "EMA", "HP":
		cosine := math.Cos(angle)
		alpha := (cosine + math.Sin(angle) - 1) / cosine
		c.a1 = 1 - alpha
		if filterType == "EMA" {
			c.b0 = alpha
		} else {
			c.c0, c.b1 = 1-alpha/2, -1
		}
	case "SMA":
		c.b0 = 1 / float64(n)
		c.c1, c.a1 = c.b0, 1
	case "Gauss", "Butter", "2PHP":
		beta := (1 + math.Sqrt2) * (1 - math.Cos(angle))
		alpha := -beta + math.Sqrt(beta*beta+2*beta)
		c.a1, c.a2 = 2*(1-alpha), -(1-alpha)*(1-alpha)
		switch filterType {
		case "Gauss":
			c.c0 = alpha * alpha
		case "Butter":
			c.c0, c.b1, c.b2 = alpha*alpha/4, 2, 1
		case "2PHP":
			c.c0 = (1 - alpha/2) * (1 - alpha/2)
			c.b1, c.b2 = -2, 1
		}
	case "Smooth":
		c.c0, c.b1, c.b2 = 0.25, 2, 1
	case "BP", "BS":
		beta := math.Cos(angle)
		gamma := 1 / math.Cos(4*math.Pi*delta/period)
		alpha := gamma - math.Sqrt(gamma*gamma-1)
		c.a1, c.a2 = beta*(1+alpha), -alpha
		if filterType == "BP" {
			c.c0, c.b2 = (1-alpha)/2, -1
		} else {
			c.c0, c.b1, c.b2 = (1+alpha)/2, -2*beta, 1
		}
	}
	return c
}

// SwissArmyKnife streams one of Ehlers' nine filters using the source startup gate.
type SwissArmyKnife struct {
	mu sync.RWMutex
	core.LineIndicator

	filterType   string
	n            int
	coefficients coefficients

	history          []float64
	writeIndex       int
	remaining        int
	filtered         float64
	previousFiltered float64
	currentValue     float64
}

// NewSwissArmyKnifeDefault creates the indicator with the reference defaults.
func NewSwissArmyKnifeDefault() (*SwissArmyKnife, error) {
	return NewSwissArmyKnife(DefaultParams())
}

// NewSwissArmyKnife creates the indicator using the supplied parameters.
func NewSwissArmyKnife(params *Params) (*SwissArmyKnife, error) {
	if params == nil {
		params = DefaultParams()
	}
	switch params.FilterType {
	case "EMA", "SMA", "Gauss", "Butter", "Smooth", "HP", "2PHP", "BP", "BS":
	default:
		return nil, fmt.Errorf("unknown Swiss Army Knife filter type: %q", params.FilterType)
	}
	if params.N < 0 || params.N > math.MaxInt/8 || (params.FilterType == "SMA" && params.N == 0) {
		return nil, fmt.Errorf("invalid n for %s: %d", params.FilterType, params.N)
	}
	if !(params.Period > 4) || math.IsInf(params.Period, 0) {
		return nil, errors.New("period must be finite and exceed 4 bars")
	}
	if !(params.Delta >= 0.05 && params.Delta <= 0.5) {
		return nil, errors.New("delta must be in [0.05, 0.5]")
	}

	barComponent, quoteComponent, tradeComponent := params.components()
	barFunc, err := entities.BarComponentFunc(barComponent)
	if err != nil {
		return nil, err
	}
	quoteFunc, err := entities.QuoteComponentFunc(quoteComponent)
	if err != nil {
		return nil, err
	}
	tradeFunc, err := entities.TradeComponentFunc(tradeComponent)
	if err != nil {
		return nil, err
	}
	filter := &SwissArmyKnife{
		filterType:   params.FilterType,
		n:            params.N,
		coefficients: filterCoefficients(params.FilterType, params.N, params.Period, params.Delta),
		history:      make([]float64, max(params.N, 2)),
		remaining:    params.N,
		currentValue: math.NaN(),
	}
	mnemonic := params.Mnemonic()
	filter.LineIndicator = core.NewLineIndicator(
		mnemonic, "Swiss Army Knife (SAKN) "+mnemonic, barFunc, quoteFunc, tradeFunc, filter.Update,
	)
	return filter, nil
}

// Reset restores zero prehistory and restarts priming.
func (s *SwissArmyKnife) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()

	clear(s.history)
	s.writeIndex = 0
	s.filtered, s.previousFiltered = 0, 0
	s.remaining = s.n
	s.currentValue = math.NaN()
}

// WarmupBars returns the number of accepted observations before the first output.
func (s *SwissArmyKnife) WarmupBars() int {
	return s.n
}

// Value returns the latest visible output.
func (s *SwissArmyKnife) Value() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()

	return s.currentValue
}

// IsPrimed reports whether the filter has published its first output.
func (s *SwissArmyKnife) IsPrimed() bool {
	return !math.IsNaN(s.Value())
}

// Metadata describes the indicator and its filtered scalar output.
func (s *SwissArmyKnife) Metadata() core.Metadata {
	return core.BuildMetadata(core.SwissArmyKnife, s.Mnemonic, s.Description, []core.OutputText{
		{Mnemonic: s.Mnemonic, Description: s.Description},
	})
}

// TryUpdate consumes a sample. NaN is skipped. Infinity or overflow returns an error.
func (s *SwissArmyKnife) TryUpdate(sample float64) (float64, error) {
	s.mu.Lock()
	defer s.mu.Unlock()

	if math.IsNaN(sample) {
		return math.NaN(), nil
	}
	if math.IsInf(sample, 0) {
		return math.NaN(), errors.New("sample must be finite or NaN")
	}

	var filtered float64
	if s.remaining > 0 {
		switch s.filterType {
		case "HP", "2PHP":
			filtered = 0
		case "Smooth":
			filtered = s.filtered
		default:
			filtered = sample
		}
	} else {
		length := len(s.history)
		input1 := s.history[(s.writeIndex+length-1)%length]
		input2 := s.history[(s.writeIndex+length-2)%length]
		delayed := sample
		if s.n > 0 {
			delayed = s.history[(s.writeIndex+length-s.n)%length]
		}
		c := s.coefficients
		// Round each product to binary64 before summing, including on targets with FMA.
		input := float64(c.b0*sample) + float64(c.b1*input1) + float64(c.b2*input2)
		filtered = float64(c.c0*input) + float64(c.a1*s.filtered) +
			float64(c.a2*s.previousFiltered) - float64(c.c1*delayed)
		if math.IsInf(filtered, 0) || math.IsNaN(filtered) {
			return math.NaN(), errors.New("non-finite filter arithmetic")
		}
	}

	s.history[s.writeIndex] = sample
	s.writeIndex = (s.writeIndex + 1) % len(s.history)
	s.previousFiltered, s.filtered = s.filtered, filtered
	if s.remaining > 0 {
		s.remaining--
		return math.NaN(), nil
	}
	s.currentValue = filtered
	return filtered, nil
}

// Update consumes one sample and panics on invalid input or arithmetic.
func (s *SwissArmyKnife) Update(sample float64) float64 {
	result, err := s.TryUpdate(sample)
	if err != nil {
		panic(err)
	}
	return result
}
