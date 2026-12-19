package mesastochastic

import (
	"fmt"
	"math"
	"sync"

	"zpano/entities"
	"zpano/indicators/core"
	"zpano/indicators/johnehlers/roofingfilter"
)

// MesaStochastic streams Ehlers' Roofing Filter, rolling stochastic normalization,
// and final SuperSmoother from Cycle Analytics for Traders, listing 7-4.
type MesaStochastic struct {
	mu sync.RWMutex
	core.LineIndicator

	roofing *roofingfilter.RoofingFilter
	c1      float64
	c2      float64
	c3      float64

	window             []float64
	writeIndex         int
	windowCount        int
	normalizedCount    int
	previousStochastic float64
	output1            float64
	output2            float64
	currentValue       float64
}

// NewMesaStochasticDefault creates a MESA Stochastic with reference defaults.
func NewMesaStochasticDefault() (*MesaStochastic, error) {
	return NewMesaStochastic(DefaultParams())
}

// NewMesaStochastic creates a MESA Stochastic with the supplied parameters.
func NewMesaStochastic(params *Params) (*MesaStochastic, error) {
	if params == nil {
		params = DefaultParams()
	}
	if params.Length < 2 || params.Length > math.MaxInt/8 {
		return nil, fmt.Errorf("invalid MESA Stochastic window length: %d", params.Length)
	}

	roofing, err := roofingfilter.NewRoofingFilter(&roofingfilter.Params{
		ShortestCyclePeriod: params.ShortestCyclePeriod,
		LongestCyclePeriod:  params.LongestCyclePeriod,
		HighpassPoles:       2,
	})
	if err != nil {
		return nil, fmt.Errorf("invalid MESA Stochastic parameters: %w", err)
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

	smootherAngle := math.Sqrt2 * math.Pi / params.ShortestCyclePeriod
	a1 := math.Exp(-smootherAngle)
	c2 := 2.0 * a1 * math.Cos(smootherAngle)
	c3 := -a1 * a1
	indicator := &MesaStochastic{
		roofing:      roofing,
		c1:           1.0 - c2 - c3,
		c2:           c2,
		c3:           c3,
		window:       make([]float64, params.Length),
		currentValue: math.NaN(),
	}
	mnemonic := params.Mnemonic()
	indicator.LineIndicator = core.NewLineIndicator(
		mnemonic, "MESA Stochastic (MESTO) "+mnemonic, barFunc, quoteFunc, tradeFunc, indicator.Update,
	)
	return indicator, nil
}

// Reset clears the rolling window and all filter histories.
func (s *MesaStochastic) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()

	s.roofing.Reset()
	clear(s.window)
	s.writeIndex, s.windowCount, s.normalizedCount = 0, 0, 0
	s.previousStochastic, s.output1, s.output2 = 0, 0, 0
	s.currentValue = math.NaN()
}

// WarmupBars returns the number of observations before the first visible output.
func (s *MesaStochastic) WarmupBars() int {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return len(s.window) + 5
}

// Value returns the latest visible output, or NaN before priming.
func (s *MesaStochastic) Value() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.currentValue
}

// IsPrimed reports whether the final smoother has processed three observations.
func (s *MesaStochastic) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.normalizedCount == 3
}

// Metadata describes the indicator and its scalar output.
func (s *MesaStochastic) Metadata() core.Metadata {
	return core.BuildMetadata(core.MesaStochastic, s.Mnemonic, s.Description, []core.OutputText{
		{Mnemonic: s.Mnemonic, Description: s.Description},
	})
}

// TryUpdate consumes a scalar observation and returns an error for infinite input.
func (s *MesaStochastic) TryUpdate(sample float64) (float64, error) {
	s.mu.Lock()
	defer s.mu.Unlock()

	roofing, err := s.roofing.TryUpdate(sample)
	if err != nil || math.IsNaN(roofing) {
		return roofing, err
	}
	length := len(s.window)
	s.window[s.writeIndex] = roofing
	s.writeIndex = (s.writeIndex + 1) % length
	if s.windowCount < length {
		s.windowCount++
		if s.windowCount < length {
			return math.NaN(), nil
		}
	}

	highest, lowest := roofing, roofing
	for _, value := range s.window {
		if value > highest {
			highest = value
		}
		if value < lowest {
			lowest = value
		}
	}
	span := highest - lowest
	stochastic := 0.5
	if span != 0.0 {
		stochastic = (roofing - lowest) / span
	}

	output := s.c1*(stochastic+s.previousStochastic)/2.0 + s.c2*s.output1 + s.c3*s.output2
	s.previousStochastic = stochastic
	s.output2, s.output1 = s.output1, output
	if s.normalizedCount < 3 {
		s.normalizedCount++
		if s.normalizedCount < 3 {
			return math.NaN(), nil
		}
	}
	s.currentValue = output
	return output, nil
}

// Update consumes a scalar observation and panics for infinite input.
func (s *MesaStochastic) Update(sample float64) float64 {
	output, err := s.TryUpdate(sample)
	if err != nil {
		panic(err)
	}
	return output
}
