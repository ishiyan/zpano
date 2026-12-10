// Package fourierseriesanalysis implements Ehlers' Fourier Series Analysis (FSA), TASC June 2019.
package fourierseriesanalysis

import (
	"errors"
	"math"
	"strings"
	"sync"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
)

// FourierSeriesOutput contains Wave and ROC in price units. Unavailable values are NaN.
type FourierSeriesOutput struct{ Wave, ROC float64 }

type harmonicCoefficients struct{ l, decay float64 }
type observation struct{ bandPass, quadrature [3]float64 }

// FourierSeriesAnalysis is a causal three-harmonic filter bank with bounded history.
type FourierSeriesAnalysis struct {
	mu                        sync.RWMutex
	params                    Params
	mnemonic, description     string
	coefficients              [3]harmonicCoefficients
	quadratureScale, rocScale float64
	barFunc                   entities.BarFunc
	quoteFunc                 entities.QuoteFunc
	tradeFunc                 entities.TradeFunc
	history                   []observation
	historyIndex, samplesSeen int
	price1, price2            float64
	bp1, bp2                  [3]float64
	wave1, wave2              float64
	lastOutput                FourierSeriesOutput
}

func isFinite(value float64) bool            { return !math.IsNaN(value) && !math.IsInf(value, 0) }
func unavailableOutput() FourierSeriesOutput { return FourierSeriesOutput{math.NaN(), math.NaN()} }

// NewFourierSeriesAnalysisDefault constructs FSA with Ehlers' defaults.
func NewFourierSeriesAnalysisDefault() (*FourierSeriesAnalysis, error) {
	return NewFourierSeriesAnalysis(nil)
}

// NewFourierSeriesAnalysisParams constructs FSA with the supplied parameters.
func NewFourierSeriesAnalysisParams(p *Params) (*FourierSeriesAnalysis, error) {
	return NewFourierSeriesAnalysis(p)
}

// NewFourierSeriesAnalysis constructs FSA; nil selects the default parameters.
func NewFourierSeriesAnalysis(p *Params) (*FourierSeriesAnalysis, error) {
	params := *DefaultParams()
	if p != nil {
		params = *p
	}
	if params.Fundamental < 7 {
		return nil, errors.New("fundamental must be an integer of at least 7")
	}
	realFundamental := float64(params.Fundamental)
	twoPi := 2.0 * math.Pi
	fourPi := 4.0 * math.Pi
	bandwidth := 0.1
	var coefficients [3]harmonicCoefficients
	for h := range coefficients {
		period := realFundamental / float64(h+1)
		l := coefficientCosine(twoPi / period)
		g := coefficientCosine(bandwidth * twoPi / period)
		decay := 1.0/g - math.Sqrt(1.0/(g*g)-1.0)
		if !(l > -1.0 && l < 1.0 && g > 0.0 && g < 1.0 && decay > 0.0 && decay < 1.0) {
			return nil, errors.New("fundamental must yield stable binary64 coefficients")
		}
		coefficients[h] = harmonicCoefficients{l, decay}
	}
	bc, qc, tc := params.BarComponent, params.QuoteComponent, params.TradeComponent
	if bc == 0 {
		bc = entities.DefaultBarComponent
	}
	if qc == 0 {
		qc = entities.DefaultQuoteComponent
	}
	if tc == 0 {
		tc = entities.DefaultTradeComponent
	}
	barFunc, err := entities.BarComponentFunc(bc)
	if err != nil {
		return nil, err
	}
	quoteFunc, err := entities.QuoteComponentFunc(qc)
	if err != nil {
		return nil, err
	}
	tradeFunc, err := entities.TradeComponentFunc(tc)
	if err != nil {
		return nil, err
	}
	mnemonic := params.Mnemonic()
	instance := &FourierSeriesAnalysis{
		params: params, coefficients: coefficients,
		quadratureScale: realFundamental / twoPi, rocScale: realFundamental / fourPi,
		barFunc: barFunc, quoteFunc: quoteFunc, tradeFunc: tradeFunc,
		mnemonic: mnemonic, description: "Fourier series analysis (FSA) " + mnemonic,
		history: make([]observation, params.Fundamental),
	}
	instance.resetLocked()
	return instance, nil
}

func (s *FourierSeriesAnalysis) resetLocked() {
	s.samplesSeen, s.historyIndex = 0, 0
	s.price1, s.price2, s.wave1, s.wave2 = 0, 0, 0, 0
	s.bp1, s.bp2 = [3]float64{}, [3]float64{}
	s.lastOutput = unavailableOutput()
}

// Reset restores the original seeds and clears accepted history.
func (s *FourierSeriesAnalysis) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()
	s.resetLocked()
}

// Parameters returns a copy of the configuration.
func (s *FourierSeriesAnalysis) Parameters() Params { return s.params }

// Fundamental returns the period and power window in bars.
func (s *FourierSeriesAnalysis) Fundamental() int { return s.params.Fundamental }

// Bandwidth returns the fixed source bandwidth.
func (s *FourierSeriesAnalysis) Bandwidth() float64 { return 0.1 }

// IsPrimed indicates that Wave has a complete source observation window.
func (s *FourierSeriesAnalysis) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.samplesSeen >= s.params.Fundamental
}

// Output returns the last accepted output pair.
func (s *FourierSeriesAnalysis) Output() FourierSeriesOutput {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.lastOutput
}

// Wave returns the last accepted Wave value.
func (s *FourierSeriesAnalysis) Wave() float64 { return s.Output().Wave }

// ROC returns the last accepted ROC value.
func (s *FourierSeriesAnalysis) ROC() float64 { return s.Output().ROC }

// Metadata describes Wave and ROC in their registered order.
func (s *FourierSeriesAnalysis) Metadata() core.Metadata {
	rocMnemonic := strings.Replace(s.mnemonic, "fsa(", "fsa-roc(", 1)
	return core.BuildMetadata(core.FourierSeriesAnalysis, s.mnemonic, s.description, []core.OutputText{
		{Mnemonic: s.mnemonic, Description: s.description + " Wave"},
		{Mnemonic: rocMnemonic, Description: "Fourier series analysis (FSA) ROC " + rocMnemonic},
	})
}

// TryUpdate accepts a sample; NaN skips it, and failures leave all state unchanged.
func (s *FourierSeriesAnalysis) TryUpdate(sample float64) (FourierSeriesOutput, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	if math.IsNaN(sample) {
		return unavailableOutput(), nil
	}
	if !isFinite(sample) {
		return FourierSeriesOutput{}, errors.New("sample must be finite or NaN")
	}
	sourceBar := s.samplesSeen + 1
	difference := 0.0
	if sourceBar > 3 {
		difference = sample - s.price2
	}
	var candidate observation
	for h, coefficient := range s.coefficients {
		l, decay := coefficient.l, coefficient.decay
		bp := 0.0
		if sourceBar > 3 {
			bp = 0.5*(1.0-decay)*difference + l*(1.0+decay)*s.bp1[h] - decay*s.bp2[h]
		}
		q := 0.0
		if sourceBar > 4 {
			q = s.quadratureScale * (bp - s.bp1[h])
		}
		candidate.bandPass[h], candidate.quadrature[h] = bp, q
	}
	var powers [3]float64
	count := min(s.samplesSeen, s.params.Fundamental-1)
	for i := 0; i <= count; i++ {
		old := candidate
		if i > 0 {
			index := (s.historyIndex - i + s.params.Fundamental) % s.params.Fundamental
			old = s.history[index]
		}
		for h := range powers {
			// Preserve (P + BP*BP) + Q*Q, newest to oldest.
			powers[h] = powers[h] + old.bandPass[h]*old.bandPass[h] + old.quadrature[h]*old.quadrature[h]
		}
	}
	wave := s.wave1
	if powers[0] != 0.0 {
		wave = candidate.bandPass[0] + math.Sqrt(powers[1]/powers[0])*candidate.bandPass[1] + math.Sqrt(powers[2]/powers[0])*candidate.bandPass[2]
	}
	roc := s.rocScale * (wave - s.wave2)
	if !isFinite(difference) || !isFinite(wave) || !isFinite(roc) {
		return FourierSeriesOutput{}, errors.New("indicator arithmetic overflowed")
	}
	for h := range powers {
		if !isFinite(candidate.bandPass[h]) || !isFinite(candidate.quadrature[h]) || !isFinite(powers[h]) {
			return FourierSeriesOutput{}, errors.New("indicator arithmetic overflowed")
		}
	}
	output := unavailableOutput()
	if sourceBar >= s.params.Fundamental {
		output.Wave = wave
	}
	if sourceBar >= s.params.Fundamental+2 {
		output.ROC = roc
	}
	s.history[s.historyIndex] = candidate
	s.historyIndex = (s.historyIndex + 1) % s.params.Fundamental
	s.price2, s.price1 = s.price1, sample
	s.bp2, s.bp1 = s.bp1, candidate.bandPass
	s.wave2, s.wave1 = s.wave1, wave
	s.samplesSeen, s.lastOutput = sourceBar, output
	return output, nil
}

// Update accepts a sample, panicking on invalid input or arithmetic overflow.
func (s *FourierSeriesAnalysis) Update(sample float64) FourierSeriesOutput {
	output, err := s.TryUpdate(sample)
	if err != nil {
		panic(err)
	}
	return output
}

func wrapEntity(timestamp time.Time, computed FourierSeriesOutput) core.Output {
	return core.Output{entities.Scalar{Time: timestamp, Value: computed.Wave}, entities.Scalar{Time: timestamp, Value: computed.ROC}}
}

// UpdateScalar updates FSA from a scalar, preserving its timestamp.
func (s *FourierSeriesAnalysis) UpdateScalar(sample *entities.Scalar) core.Output {
	return wrapEntity(sample.Time, s.Update(sample.Value))
}

// UpdateBar updates FSA from the selected bar component.
func (s *FourierSeriesAnalysis) UpdateBar(sample *entities.Bar) core.Output {
	return wrapEntity(sample.Time, s.Update(s.barFunc(sample)))
}

// UpdateQuote updates FSA from the selected quote component.
func (s *FourierSeriesAnalysis) UpdateQuote(sample *entities.Quote) core.Output {
	return wrapEntity(sample.Time, s.Update(s.quoteFunc(sample)))
}

// UpdateTrade updates FSA from the selected trade component.
func (s *FourierSeriesAnalysis) UpdateTrade(sample *entities.Trade) core.Output {
	return wrapEntity(sample.Time, s.Update(s.tradeFunc(sample)))
}
