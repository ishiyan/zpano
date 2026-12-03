// Package correlationangle implements John F. Ehlers' June 2020
// Correlation Angle and Market State indicator ("Correlation As A Cycle
// Indicator", Technical Analysis of Stocks & Commodities, June 2020).
package correlationangle

import (
	"errors"
	"fmt"
	"math"
	"sync"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
)

const maxPeriodLength = 1_000_000

// CorrelationAngleResult holds the four scalar outputs emitted per sample.
type CorrelationAngleResult struct {
	Angle float64
	State float64
	Real  float64
	Imag  float64
}

// CorrelationAngleState holds an immutable snapshot of committed internal state.
type CorrelationAngleState struct {
	AcceptedSamples int
	Angle           float64
	State           float64
	Real            float64
	Imag            float64
}

func isFiniteFloat(number float64) bool {
	return !math.IsNaN(number) && !math.IsInf(number, 0)
}

func unavailableOutput() CorrelationAngleResult {
	return CorrelationAngleResult{
		Angle: math.NaN(),
		State: math.NaN(),
		Real:  math.NaN(),
		Imag:  math.NaN(),
	}
}

func phaseStep(realValue, imagValue, previousAngle float64) (float64, float64) {
	piValue := float64(math.Pi)
	degreesPerRadian := float64(180.0) / piValue

	angleValue := previousAngle
	if imagValue != 0.0 {
		angleValue = 90.0 + float64(degreesPerRadian*math.Atan(realValue/imagValue))
	}
	if imagValue > 0.0 {
		angleValue = angleValue - 180.0
	}
	if previousAngle-angleValue < 270.0 && angleValue < previousAngle {
		angleValue = previousAngle
	}

	stateValue := 0.0
	if math.Abs(angleValue-previousAngle) < 9.0 && angleValue < 0.0 {
		stateValue = -1.0
	}
	if math.Abs(angleValue-previousAngle) < 9.0 && angleValue >= 0.0 {
		stateValue = 1.0
	}
	return angleValue, stateValue
}

// CorrelationAngle implements Ehlers' June 2020 Correlation Angle (CORA) indicator.
type CorrelationAngle struct {
	mu               sync.RWMutex
	params           Params
	mnemonic         string
	description      string
	mnemonicState    string
	descriptionState string
	mnemonicReal     string
	descriptionReal  string
	mnemonicImag     string
	descriptionImag  string
	cosine           []float64
	negativeSine     []float64
	priceRing        []float64
	nextSlot         int
	samplesSeen      int
	realState        float64
	imagState        float64
	angleState       float64
	lastOutput       CorrelationAngleResult
	barFunc          entities.BarFunc
	quoteFunc        entities.QuoteFunc
	tradeFunc        entities.TradeFunc
}

// NewCorrelationAngleDefault returns an instance created with Ehlers' June 2020 TASC defaults.
func NewCorrelationAngleDefault() (*CorrelationAngle, error) {
	return NewCorrelationAngleParams(DefaultParams())
}

// NewCorrelationAngle aliases [NewCorrelationAngleParams].
func NewCorrelationAngle(p *Params) (*CorrelationAngle, error) {
	return NewCorrelationAngleParams(p)
}

// NewCorrelationAngleParams returns an instance created with the supplied parameters.
func NewCorrelationAngleParams(p *Params) (*CorrelationAngle, error) {
	const invalid = "invalid correlation angle parameters"

	configuration := DefaultParams()
	if p != nil {
		copied := *p
		configuration = &copied
	}

	if configuration.Period < 1 || configuration.Period > maxPeriodLength {
		return nil, fmt.Errorf("%s: period must be between 1 and %d", invalid, maxPeriodLength)
	}
	if !isFiniteFloat(configuration.InputPeriod) || configuration.InputPeriod < 0.0 {
		return nil, fmt.Errorf("%s: inputPeriod must be a finite real >= 0.0", invalid)
	}

	barComp, quoteComp, tradeComp := configuration.BarComponent, configuration.QuoteComponent, configuration.TradeComponent
	if barComp == 0 {
		barComp = entities.DefaultBarComponent
	}
	if quoteComp == 0 {
		quoteComp = entities.DefaultQuoteComponent
	}
	if tradeComp == 0 {
		tradeComp = entities.DefaultTradeComponent
	}

	barFunc, err := entities.BarComponentFunc(barComp)
	if err != nil {
		return nil, fmt.Errorf("%s: %w", invalid, err)
	}
	quoteFunc, err := entities.QuoteComponentFunc(quoteComp)
	if err != nil {
		return nil, fmt.Errorf("%s: %w", invalid, err)
	}
	tradeFunc, err := entities.TradeComponentFunc(tradeComp)
	if err != nil {
		return nil, fmt.Errorf("%s: %w", invalid, err)
	}

	period := configuration.Period
	periodFloat := float64(period)
	piValue := float64(math.Pi)
	twoPiValue := float64(2.0 * piValue)
	cosine := make([]float64, period)
	negativeSine := make([]float64, period)
	for lag := range period {
		argument := float64(twoPiValue*float64(lag)) / periodFloat
		cosine[lag] = math.Cos(argument)
		negativeSine[lag] = -math.Sin(argument)
	}

	mnemonicValue := configuration.Mnemonic()
	mnemonicState := configuration.StateMnemonic()
	mnemonicReal := configuration.RealMnemonic()
	mnemonicImag := configuration.ImagMnemonic()

	instance := &CorrelationAngle{
		params:           *configuration,
		mnemonic:         mnemonicValue,
		description:      "Correlation angle " + mnemonicValue,
		mnemonicState:    mnemonicState,
		descriptionState: "Correlation angle state " + mnemonicState,
		mnemonicReal:     mnemonicReal,
		descriptionReal:  "Correlation angle real " + mnemonicReal,
		mnemonicImag:     mnemonicImag,
		descriptionImag:  "Correlation angle imaginary " + mnemonicImag,
		cosine:           cosine,
		negativeSine:     negativeSine,
		barFunc:          barFunc,
		quoteFunc:        quoteFunc,
		tradeFunc:        tradeFunc,
	}
	instance.resetLocked()
	return instance, nil
}

func (s *CorrelationAngle) resetLocked() {
	s.priceRing = make([]float64, s.params.Period)
	s.nextSlot = 0
	s.samplesSeen = 0
	s.realState = 0.0
	s.imagState = 0.0
	s.angleState = 0.0
	s.lastOutput = unavailableOutput()
}

// Reset clears the price ring, recursive correlation/angle state, and priming state.
func (s *CorrelationAngle) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()
	s.resetLocked()
}

// Parameters returns a copy of the configured parameters.
func (s *CorrelationAngle) Parameters() Params {
	return s.params
}

// Period returns the correlation window length and assumed cycle period in bars.
func (s *CorrelationAngle) Period() int {
	return s.params.Period
}

// InputPeriod returns the configured synthetic sinusoid period (0.0 for actual prices).
func (s *CorrelationAngle) InputPeriod() float64 {
	return s.params.InputPeriod
}

// WarmupBars returns the number of accepted samples masked before the first finite output.
func (s *CorrelationAngle) WarmupBars() int {
	return s.params.Period - 1
}

// SamplesSeen returns the count of accepted finite samples processed since creation or reset.
func (s *CorrelationAngle) SamplesSeen() int {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.samplesSeen
}

// IsPrimed reports whether a full observed price window has been accumulated.
func (s *CorrelationAngle) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.samplesSeen >= s.params.Period
}

// Output returns a copy of the latest committed output quadruple.
func (s *CorrelationAngle) Output() CorrelationAngleResult {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.lastOutput
}

// Angle returns the latest committed cycle phase angle in degrees (NaN before warmup completes).
func (s *CorrelationAngle) Angle() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.lastOutput.Angle
}

// MarketState returns the latest committed market state (-1, 0, +1, or NaN before warmup completes).
func (s *CorrelationAngle) MarketState() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.lastOutput.State
}

// Real returns the latest committed cosine correlation (NaN before warmup completes).
func (s *CorrelationAngle) Real() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.lastOutput.Real
}

// Imag returns the latest committed negative-sine correlation (NaN before warmup completes).
func (s *CorrelationAngle) Imag() float64 {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.lastOutput.Imag
}

// State returns an immutable diagnostic snapshot of committed internal state.
func (s *CorrelationAngle) State() CorrelationAngleState {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return CorrelationAngleState{
		AcceptedSamples: s.samplesSeen,
		Angle:           s.lastOutput.Angle,
		State:           s.lastOutput.State,
		Real:            s.lastOutput.Real,
		Imag:            s.lastOutput.Imag,
	}
}

// Metadata describes the four scalar outputs of the indicator.
func (s *CorrelationAngle) Metadata() core.Metadata {
	return core.BuildMetadata(
		core.CorrelationAngle,
		s.mnemonic,
		s.description,
		[]core.OutputText{
			{Mnemonic: s.mnemonic, Description: s.description},
			{Mnemonic: s.mnemonicState, Description: s.descriptionState},
			{Mnemonic: s.mnemonicReal, Description: s.descriptionReal},
			{Mnemonic: s.mnemonicImag, Description: s.descriptionImag},
		},
	)
}

func (s *CorrelationAngle) correlateWindow(latestPrice float64, template []float64, previousComponent float64) (float64, error) {
	period := s.params.Period
	periodFloat := float64(period)
	nextSlot := s.nextSlot

	var sumX, sumY, sumXX, sumXY, sumYY float64
	for lag := range period {
		sampleX := latestPrice
		if lag > 0 {
			sampleX = s.priceRing[(nextSlot+period-lag)%period]
		}
		sampleY := template[lag]
		sumX = sumX + sampleX
		sumY = sumY + sampleY
		sumXX = sumXX + float64(sampleX*sampleX)
		sumXY = sumXY + float64(sampleX*sampleY)
		sumYY = sumYY + float64(sampleY*sampleY)
	}

	priceVariance := float64(periodFloat*sumXX) - float64(sumX*sumX)
	templateVariance := float64(periodFloat*sumYY) - float64(sumY*sumY)
	numerator := float64(periodFloat*sumXY) - float64(sumX*sumY)
	if !isFiniteFloat(sumX) || !isFiniteFloat(sumY) ||
		!isFiniteFloat(sumXX) || !isFiniteFloat(sumXY) || !isFiniteFloat(sumYY) ||
		!isFiniteFloat(numerator) || !isFiniteFloat(priceVariance) || !isFiniteFloat(templateVariance) {
		return 0.0, errors.New("correlation sums must remain finite")
	}

	correlationValue := previousComponent
	if priceVariance > 0.0 && templateVariance > 0.0 {
		product := float64(priceVariance * templateVariance)
		if !isFiniteFloat(product) || product <= 0.0 {
			return 0.0, errors.New("positive correlation variance product must be finite and resolvable")
		}
		correlationValue = numerator / math.Sqrt(product)
		if !isFiniteFloat(correlationValue) {
			return 0.0, errors.New("correlation must remain finite")
		}
	}
	return correlationValue, nil
}

// TryUpdate feeds the next scalar sample and returns the four outputs or an error on invalid/overflowing arithmetic.
func (s *CorrelationAngle) TryUpdate(sample float64) (CorrelationAngleResult, error) {
	s.mu.Lock()
	defer s.mu.Unlock()

	if math.IsInf(sample, 0) {
		return CorrelationAngleResult{}, errors.New("sample must be finite or NaN")
	}
	if math.IsNaN(sample) {
		return unavailableOutput(), nil
	}

	prospectiveCount := s.samplesSeen + 1
	effectivePrice := sample
	if s.params.InputPeriod != 0.0 {
		piValue := float64(math.Pi)
		twoPiValue := float64(2.0 * piValue)
		argument := float64(twoPiValue*float64(prospectiveCount)) / s.params.InputPeriod
		if !isFiniteFloat(argument) {
			return CorrelationAngleResult{}, errors.New("synthetic sinusoid argument must remain finite")
		}
		effectivePrice = math.Sin(argument)
	}

	period := s.params.Period
	if prospectiveCount < period {
		s.priceRing[s.nextSlot] = effectivePrice
		s.nextSlot = (s.nextSlot + 1) % period
		s.samplesSeen = prospectiveCount
		s.lastOutput = unavailableOutput()
		return s.lastOutput, nil
	}

	realValue, err := s.correlateWindow(effectivePrice, s.cosine, s.realState)
	if err != nil {
		return CorrelationAngleResult{}, err
	}
	imagValue, err := s.correlateWindow(effectivePrice, s.negativeSine, s.imagState)
	if err != nil {
		return CorrelationAngleResult{}, err
	}
	angleValue, stateValue := phaseStep(realValue, imagValue, s.angleState)
	if !isFiniteFloat(angleValue) {
		return CorrelationAngleResult{}, errors.New("phase angle must remain finite")
	}

	s.priceRing[s.nextSlot] = effectivePrice
	s.nextSlot = (s.nextSlot + 1) % period
	s.samplesSeen = prospectiveCount
	s.realState = realValue
	s.imagState = imagValue
	s.angleState = angleValue
	s.lastOutput = CorrelationAngleResult{
		Angle: angleValue,
		State: stateValue,
		Real:  realValue,
		Imag:  imagValue,
	}
	return s.lastOutput, nil
}

// Update feeds the next scalar sample and panics on +/-Inf or numerical overflow.
func (s *CorrelationAngle) Update(sample float64) CorrelationAngleResult {
	computed, err := s.TryUpdate(sample)
	if err != nil {
		panic(err)
	}
	return computed
}

func wrapEntity(timestamp time.Time, computed CorrelationAngleResult) core.Output {
	return core.Output{
		entities.Scalar{Time: timestamp, Value: computed.Angle},
		entities.Scalar{Time: timestamp, Value: computed.State},
		entities.Scalar{Time: timestamp, Value: computed.Real},
		entities.Scalar{Time: timestamp, Value: computed.Imag},
	}
}

// UpdateScalar updates the indicator given the next scalar sample.
func (s *CorrelationAngle) UpdateScalar(sample *entities.Scalar) core.Output {
	return wrapEntity(sample.Time, s.Update(sample.Value))
}

// UpdateBar updates the indicator given the next bar sample.
func (s *CorrelationAngle) UpdateBar(sample *entities.Bar) core.Output {
	return wrapEntity(sample.Time, s.Update(s.barFunc(sample)))
}

// UpdateQuote updates the indicator given the next quote sample.
func (s *CorrelationAngle) UpdateQuote(sample *entities.Quote) core.Output {
	return wrapEntity(sample.Time, s.Update(s.quoteFunc(sample)))
}

// UpdateTrade updates the indicator given the next trade sample.
func (s *CorrelationAngle) UpdateTrade(sample *entities.Trade) core.Output {
	return wrapEntity(sample.Time, s.Update(s.tradeFunc(sample)))
}
