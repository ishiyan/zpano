// Package rsinet implements Ehlers' RSI with Noise Elimination Technology (TASC, December 2020).
package rsinet

import (
	"errors"
	"math"
	"sync"

	"zpano/entities"
	"zpano/indicators/core"
)

// RsiNet ranks recent unsmoothed relative strength values against time.
type RsiNet struct {
	mu sync.RWMutex

	barFunc     entities.BarFunc
	quoteFunc   entities.QuoteFunc
	tradeFunc   entities.TradeFunc
	mnemonic    string
	prices      []float64
	rsiHistory  []float64
	rsiLength   int
	denominator float64

	rsiCount       int
	nextPriceIndex int
	nextRsiIndex   int
	myrsi          float64
	net            float64
}

// NewRsiNet creates an RSI NET instance using the supplied parameters.
func NewRsiNet(params *Params) (*RsiNet, error) {
	if params == nil {
		return nil, errors.New("missing RSIN parameters")
	}
	rsiLength, netLength := params.RsiLength, params.NetLength
	if netLength < 2 || netLength > 100 {
		return nil, errors.New("RSIN NET length must be an integer from 2 through 100")
	}
	if rsiLength < 1 || rsiLength > math.MaxInt-(netLength-1) {
		return nil, errors.New("RSIN RSI length must be a positive integer with a representable warmup")
	}

	resolved := params.withDefaultComponents()
	barFunc, err := entities.BarComponentFunc(resolved.BarComponent)
	if err != nil {
		return nil, err
	}
	quoteFunc, err := entities.QuoteComponentFunc(resolved.QuoteComponent)
	if err != nil {
		return nil, err
	}
	tradeFunc, err := entities.TradeComponentFunc(resolved.TradeComponent)
	if err != nil {
		return nil, err
	}

	return &RsiNet{
		barFunc: barFunc, quoteFunc: quoteFunc, tradeFunc: tradeFunc,
		mnemonic:    resolved.Mnemonic(),
		rsiHistory:  make([]float64, netLength),
		rsiLength:   rsiLength,
		denominator: float64(netLength * (netLength - 1) / 2),
		myrsi:       math.NaN(),
		net:         math.NaN(),
	}, nil
}

// RsiLength returns the configured number of consecutive price changes.
func (s *RsiNet) RsiLength() int { return s.rsiLength }

// NetLength returns the configured number of MyRSI values to rank.
func (s *RsiNet) NetLength() int { return len(s.rsiHistory) }

// RsiWarmupBars returns the number of samples preceding the first MyRSI value.
func (s *RsiNet) RsiWarmupBars() int { return s.RsiLength() }

// NetWarmupBars returns the number of samples preceding the first NET value.
func (s *RsiNet) NetWarmupBars() int { return s.RsiLength() + (s.NetLength() - 1) }

// WarmupBars returns the number of samples preceding full priming.
func (s *RsiNet) WarmupBars() int { return s.NetWarmupBars() }

// IsPrimed reports whether a complete NET window has been accepted.
func (s *RsiNet) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.rsiCount == s.NetLength()
}

// MyRSI returns the latest MyRSI value.
func (s *RsiNet) MyRSI() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.myrsi
}

// NET returns the latest NET value.
func (s *RsiNet) NET() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.net
}

// Reset discards accepted observations and restores the MyRSI seed.
func (s *RsiNet) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()
	s.prices = s.prices[:0]
	s.rsiCount = 0
	s.nextPriceIndex = 0
	s.nextRsiIndex = 0
	s.myrsi = math.NaN()
	s.net = math.NaN()
}

func isFinite(value float64) bool {
	return !math.IsNaN(value) && !math.IsInf(value, 0)
}

func previousIndex(index, length int) int {
	if index == 0 {
		return length - 1
	}
	return index - 1
}

func (s *RsiNet) calculateMyrsi(sample float64) (float64, error) {
	var gains, losses float64
	newer := sample
	index := s.nextPriceIndex
	for range s.RsiLength() {
		index = previousIndex(index, len(s.prices))
		older := s.prices[index]
		difference := newer - older
		if !isFinite(difference) {
			return math.NaN(), errors.New("RSIN price differences must be finite")
		}
		// Preserve the source's left association and newest-to-oldest order.
		if difference > 0.0 {
			gains = (gains + newer) - older
		} else if difference < 0.0 {
			losses = (losses + older) - newer
		}
		newer = older
	}

	movement := gains + losses
	imbalance := gains - losses
	if !isFinite(movement) || !isFinite(imbalance) {
		return math.NaN(), errors.New("RSIN gain/loss arithmetic must be finite")
	}
	if movement == 0.0 {
		if s.rsiCount == 0 {
			return 0.0, nil
		}
		return s.myrsi, nil
	}
	result := imbalance / movement
	if !isFinite(result) {
		return math.NaN(), errors.New("RSIN MyRSI must be finite")
	}
	return result, nil
}

func (s *RsiNet) calculateNet(myrsi float64) (float64, error) {
	numerator := 0
	olderIndex := s.nextRsiIndex
	// The candidate is at lag zero. Subtracting the sign of older minus
	// newer counts rising pairs positively and exact ties as zero.
	for i := 1; i < s.NetLength(); i++ {
		olderIndex = previousIndex(olderIndex, s.NetLength())
		older := s.rsiHistory[olderIndex]
		newer := myrsi
		newerIndex := s.nextRsiIndex
		for range i {
			difference := older - newer
			if !isFinite(difference) {
				return math.NaN(), errors.New("RSIN rank differences must be finite")
			}
			if difference > 0.0 {
				numerator--
			} else if difference < 0.0 {
				numerator++
			}
			newerIndex = previousIndex(newerIndex, s.NetLength())
			newer = s.rsiHistory[newerIndex]
		}
	}
	return float64(numerator) / s.denominator, nil
}

// TryUpdate processes one sample and returns MyRSI and NET in that order.
// Invalid input or arithmetic overflow leaves the indicator unchanged.
func (s *RsiNet) TryUpdate(sample float64) (float64, float64, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	nan := math.NaN()
	if !isFinite(sample) {
		return nan, nan, errors.New("RSIN input must be finite")
	}

	myrsi, net := nan, nan
	if len(s.prices) == s.RsiLength() {
		var err error
		myrsi, err = s.calculateMyrsi(sample)
		if err != nil {
			return nan, nan, err
		}
		if s.rsiCount >= s.NetLength()-1 {
			net, err = s.calculateNet(myrsi)
			if err != nil {
				return nan, nan, err
			}
		}
		s.rsiHistory[s.nextRsiIndex] = myrsi
		s.nextRsiIndex = (s.nextRsiIndex + 1) % s.NetLength()
		s.rsiCount = min(s.rsiCount+1, s.NetLength())
		s.prices[s.nextPriceIndex] = sample
		s.nextPriceIndex = (s.nextPriceIndex + 1) % s.RsiLength()
	} else {
		s.prices = append(s.prices, sample)
	}

	s.myrsi, s.net = myrsi, net
	return myrsi, net, nil
}

// Update processes one sample and returns MyRSI and NET in that order.
// Update panics on invalid input or arithmetic overflow.
func (s *RsiNet) Update(sample float64) (float64, float64) {
	myrsi, net, err := s.TryUpdate(sample)
	if err != nil {
		panic(err)
	}
	return myrsi, net
}

// Metadata describes the MyRSI and NET scalar outputs.
func (s *RsiNet) Metadata() core.Metadata {
	description := "RSI with Noise Elimination Technology (RSIN) " + s.mnemonic
	return core.BuildMetadata(core.RsiNet, s.mnemonic, description, []core.OutputText{
		{Mnemonic: s.mnemonic + " myrsi", Description: description + " MyRSI"},
		{Mnemonic: s.mnemonic + " net", Description: description + " NET"},
	})
}

// UpdateScalar processes the next scalar sample.
func (s *RsiNet) UpdateScalar(sample *entities.Scalar) core.Output {
	myrsi, net := s.Update(sample.Value)
	return core.Output{
		entities.Scalar{Time: sample.Time, Value: myrsi},
		entities.Scalar{Time: sample.Time, Value: net},
	}
}

// UpdateBar processes the configured component of the next bar.
func (s *RsiNet) UpdateBar(sample *entities.Bar) core.Output {
	return s.UpdateScalar(&entities.Scalar{Time: sample.Time, Value: s.barFunc(sample)})
}

// UpdateQuote processes the configured component of the next quote.
func (s *RsiNet) UpdateQuote(sample *entities.Quote) core.Output {
	return s.UpdateScalar(&entities.Scalar{Time: sample.Time, Value: s.quoteFunc(sample)})
}

// UpdateTrade processes the configured component of the next trade.
func (s *RsiNet) UpdateTrade(sample *entities.Trade) core.Output {
	return s.UpdateScalar(&entities.Scalar{Time: sample.Time, Value: s.tradeFunc(sample)})
}
