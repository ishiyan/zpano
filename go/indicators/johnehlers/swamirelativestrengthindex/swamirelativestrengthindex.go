// Package swamirelativestrengthindex implements Ehlers' 2012 and 2013 Swami RSI.
package swamirelativestrengthindex

import (
	"errors"
	"math"
	"slices"
	"sync"
	"time"

	"zpano/entities"
	"zpano/indicators/core"
	"zpano/indicators/core/outputs"
)

type bin struct {
	netChange, absoluteChange   float64
	ratio, value, previousValue float64
}

type roofing struct {
	gain, pole, c1, c2, c3                     float64
	highpass1, highpass2, filtered1, filtered2 float64
	history                                    []float64
}

// SwamiRelativeStrengthIndex streams a classic or roofed RSI period bank.
type SwamiRelativeStrengthIndex struct {
	mu sync.RWMutex

	params          Params
	mnemonic        string
	minimum, warmup int
	barFunc         entities.BarFunc
	quoteFunc       entities.QuoteFunc
	tradeFunc       entities.TradeFunc
	complement      float64
	bins, nextBins  []bin
	count           int
	price1, price2  float64
	roof            *roofing
}

var errOverflow = errors.New("SWARSI arithmetic overflowed")

func isFinite(value float64) bool {
	return !math.IsNaN(value) && !math.IsInf(value, 0)
}

func newRoofing(shortest, longest float64, maximum int) (*roofing, error) {
	sqrtTwo := math.Sqrt2
	angle := sqrtTwo * math.Pi / longest
	if !(angle > 0 && angle < math.Pi) {
		return nil, errors.New("high-pass angle must be strictly between zero and pi")
	}
	tangent := math.Tan(angle / 2)
	highpassAlpha := 2 * tangent / (1 + tangent)
	gain, pole := 1-highpassAlpha/2, 1-highpassAlpha
	angle = sqrtTwo * math.Pi / shortest
	decay := math.Exp(-angle)
	c2 := 2 * decay * math.Cos(angle)
	c3 := -decay * decay
	c1 := 1 - c2 - c3
	if !(math.Abs(pole) < 1 && decay > 0 && decay < 1 && c1 > 0) {
		return nil, errors.New("cycle periods must yield stable roofing coefficients")
	}
	return &roofing{gain: gain, pole: pole, c1: c1, c2: c2, c3: c3, history: make([]float64, maximum)}, nil
}

// NewSwamiRelativeStrengthIndex creates SWARSI with the supplied parameters.
// Nil selects the 2013 roofed defaults.
func NewSwamiRelativeStrengthIndex(params *Params) (*SwamiRelativeStrengthIndex, error) {
	if params == nil {
		params = DefaultParams()
	}
	if params.Variant != Classic2012 && params.Variant != Roofed2013 {
		return nil, errors.New("unknown SWARSI variant")
	}
	minimum, maximum := params.minimum(), params.MaxPeriod
	if minimum < 1 || maximum < minimum {
		return nil, errors.New("require maxPeriod >= minPeriod >= 1")
	}
	width := maximum - minimum + 1
	if maximum > math.MaxInt-5 || width > math.MaxInt/40 || (params.Variant == Roofed2013 && maximum > math.MaxInt/8) {
		return nil, errors.New("SWARSI period range is too large")
	}
	alpha, contrast := params.Alpha, params.Contrast
	shortest, longest := params.ShortestCyclePeriod, params.LongestCyclePeriod
	if !(alpha > 0 && alpha <= 1) || !isFinite(contrast) || contrast < 0 {
		return nil, errors.New("require alpha in (0, 1] and finite contrast >= 0")
	}
	if !isFinite(shortest) || !isFinite(longest) || shortest < 2 || longest <= shortest {
		return nil, errors.New("require finite longestCyclePeriod > shortestCyclePeriod >= 2")
	}
	if params.Variant == Classic2012 && (shortest != 10 || longest != 48) {
		return nil, errors.New("cycle periods do not configure classic_2012")
	}
	if params.Variant == Roofed2013 && (alpha != 0.33 || contrast != 4) {
		return nil, errors.New("alpha and contrast do not configure roofed_2013")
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

	var roof *roofing
	warmup := maximum
	if params.Variant == Roofed2013 {
		roof, err = newRoofing(shortest, longest, maximum)
		if err != nil {
			return nil, err
		}
		warmup += 4
	}
	complement := 1 - alpha
	if alpha == 0.33 {
		complement = 0.67
	}
	config := *params
	config.MinPeriod = nil
	return &SwamiRelativeStrengthIndex{
		params: config, mnemonic: params.Mnemonic(), minimum: minimum, warmup: warmup,
		barFunc: barFunc, quoteFunc: quoteFunc, tradeFunc: tradeFunc, complement: complement,
		bins: make([]bin, width), nextBins: make([]bin, width), roof: roof,
	}, nil
}

// Parameters returns the resolved configuration.
func (s *SwamiRelativeStrengthIndex) Parameters() Params {
	params, minimum := s.params, s.minimum
	params.MinPeriod = &minimum
	return params
}

// WarmupBars returns the number of accepted samples preceding the first full column.
func (s *SwamiRelativeStrengthIndex) WarmupBars() int { return s.warmup }

// SamplesSeen returns the number of accepted samples since reset.
func (s *SwamiRelativeStrengthIndex) SamplesSeen() int {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.count
}

// IsPrimed reports whether the whole period bank is available.
func (s *SwamiRelativeStrengthIndex) IsPrimed() bool {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.count > s.warmup
}

// Reset clears sample history and restores the zero-seeded recurrences.
func (s *SwamiRelativeStrengthIndex) Reset() {
	s.mu.Lock()
	defer s.mu.Unlock()
	s.count = 0
	s.price1, s.price2 = 0, 0
	clear(s.bins)
	clear(s.nextBins)
	if s.roof != nil {
		s.roof.highpass1, s.roof.highpass2 = 0, 0
		s.roof.filtered1, s.roof.filtered2 = 0, 0
		clear(s.roof.history)
	}
}

// Metadata describes the SWARSI heatmap output.
func (s *SwamiRelativeStrengthIndex) Metadata() core.Metadata {
	description := "Swami Relative Strength Index (SWARSI) " + s.mnemonic
	return core.BuildMetadata(core.SwamiRelativeStrengthIndex, s.mnemonic, description,
		[]core.OutputText{{Mnemonic: s.mnemonic, Description: description}})
}

func (s *SwamiRelativeStrengthIndex) updateClassic(price float64) error {
	if s.count == 0 {
		return nil
	}
	difference := price - s.price1
	for index, state := range s.bins {
		weight := 1 / float64(s.minimum+index)
		netChange := state.netChange + float64(weight*(difference-state.netChange))
		absoluteChange := state.absoluteChange + float64(weight*(math.Abs(difference)-state.absoluteChange))
		var ratio float64
		if absoluteChange != 0 {
			ratio = netChange / absoluteChange
		}
		value := s.params.Alpha*(float64(s.params.Contrast*ratio)+1)/2 + float64(s.complement*state.value)
		if !isFinite(netChange) || !isFinite(absoluteChange) || !isFinite(value) {
			return errOverflow
		}
		s.nextBins[index] = bin{netChange: netChange, absoluteChange: absoluteChange, value: min(1, max(0, value))}
	}
	return nil
}

func (s *SwamiRelativeStrengthIndex) updateRoofed(price float64) error {
	if s.count < 2 {
		return nil
	}
	roof := s.roof
	difference := price - float64(2*s.price1) + s.price2
	highpass := float64(roof.gain*roof.gain*difference) +
		float64(2*roof.pole*roof.highpass1) - float64(roof.pole*roof.pole*roof.highpass2)
	filtered := roof.c1*(highpass+roof.highpass1)/2 +
		float64(roof.c2*roof.filtered1) + float64(roof.c3*roof.filtered2)
	if !isFinite(highpass) || !isFinite(filtered) {
		return errOverflow
	}

	// Each longer window extends the same newest-first sums by one change.
	var gains, losses float64
	newer := filtered
	available := min(s.count-2, len(roof.history))
	for i, older := range roof.history[:available] {
		if newer > older {
			gains += newer - older
		} else if newer < older {
			losses += older - newer
		}
		newer = older
		period := i + 1
		if period < s.minimum {
			continue
		}
		index := period - s.minimum
		state := s.bins[index]
		changeSum := gains + losses
		ratio := state.ratio
		if changeSum != 0 {
			ratio = gains / changeSum
		}
		value := roof.c1*(ratio+state.ratio)/2 +
			float64(roof.c2*state.value) + float64(roof.c3*state.previousValue)
		if !isFinite(changeSum) || !isFinite(value) {
			return errOverflow
		}
		s.nextBins[index] = bin{ratio: ratio, previousValue: state.value, value: min(1, max(0, value))}
	}

	copy(roof.history[1:min(available+1, len(roof.history))], roof.history)
	roof.history[0] = filtered
	roof.highpass2, roof.highpass1 = roof.highpass1, highpass
	roof.filtered2, roof.filtered1 = roof.filtered1, filtered
	return nil
}

// TryUpdate consumes one price and reports invalid input or arithmetic.
func (s *SwamiRelativeStrengthIndex) TryUpdate(sample float64, t time.Time) (*outputs.Heatmap, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	first, last := float64(s.minimum), float64(s.params.MaxPeriod)
	if math.IsNaN(sample) {
		return outputs.NewEmptyHeatmap(t, first, last, 1), nil
	}
	if !isFinite(sample) {
		return nil, errors.New("price must be finite or NaN")
	}

	var err error
	if s.roof == nil {
		err = s.updateClassic(sample)
	} else {
		err = s.updateRoofed(sample)
	}
	if err != nil {
		return nil, err
	}
	s.bins, s.nextBins = s.nextBins, s.bins
	s.price2, s.price1 = s.price1, sample
	s.count++

	if s.count <= s.warmup {
		return outputs.NewEmptyHeatmap(t, first, last, 1), nil
	}
	values := make([]float64, len(s.bins))
	for i, state := range s.bins {
		values[i] = state.value
	}
	return outputs.NewHeatmap(t, first, last, 1, slices.Min(values), slices.Max(values), values), nil
}

// Update consumes one price and returns its heatmap column.
func (s *SwamiRelativeStrengthIndex) Update(sample float64, t time.Time) *outputs.Heatmap {
	column, err := s.TryUpdate(sample, t)
	if err != nil {
		panic(err)
	}
	return column
}

// UpdateScalar processes a timestamped scalar.
func (s *SwamiRelativeStrengthIndex) UpdateScalar(sample *entities.Scalar) core.Output {
	return core.Output{s.Update(sample.Value, sample.Time)}
}

// UpdateBar processes the selected bar component.
func (s *SwamiRelativeStrengthIndex) UpdateBar(sample *entities.Bar) core.Output {
	return core.Output{s.Update(s.barFunc(sample), sample.Time)}
}

// UpdateQuote processes the selected quote component.
func (s *SwamiRelativeStrengthIndex) UpdateQuote(sample *entities.Quote) core.Output {
	return core.Output{s.Update(s.quoteFunc(sample), sample.Time)}
}

// UpdateTrade processes the selected trade component.
func (s *SwamiRelativeStrengthIndex) UpdateTrade(sample *entities.Trade) core.Output {
	return core.Output{s.Update(s.tradeFunc(sample), sample.Time)}
}
