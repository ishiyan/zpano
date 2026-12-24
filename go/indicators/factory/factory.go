// Package factory provides a generic constructor that maps a core.Identifier
// and a JSON parameter string to a core.Indicator instance. This avoids the
// need for callers to import individual indicator packages directly.
package factory

import (
	"bytes"
	"encoding/json"
	"fmt"

	"zpano/indicators/arnaudlegoux/arnaudlegouxmovingaverage"
	"zpano/indicators/common/absolutepriceoscillator"
	"zpano/indicators/common/exponentialmovingaverage"
	"zpano/indicators/common/linearregression"
	"zpano/indicators/common/momentum"
	"zpano/indicators/common/pearsonscorrelationcoefficient"
	"zpano/indicators/common/rateofchange"
	"zpano/indicators/common/rateofchangepercent"
	"zpano/indicators/common/rateofchangeratio"
	"zpano/indicators/common/simplemovingaverage"
	"zpano/indicators/common/standarddeviation"
	"zpano/indicators/common/triangularmovingaverage"
	"zpano/indicators/common/variance"
	"zpano/indicators/common/weightedmovingaverage"
	"zpano/indicators/core"
	"zpano/indicators/custom/goertzelspectrum"
	"zpano/indicators/custom/maximumentropyspectrum"
	"zpano/indicators/donaldlambert/commoditychannelindex"
	"zpano/indicators/donmak/adaptiveexponentialmovingaverage"
	"zpano/indicators/donmak/cubicvertex"
	"zpano/indicators/donmak/instantaneoussinewaveperiod"
	"zpano/indicators/donmak/mexicanhatwavelet"
	"zpano/indicators/donmak/modifiedexponentialmovingaverage"
	"zpano/indicators/donmak/parabolicvertex"
	"zpano/indicators/donmak/polynomialfitderivative"
	"zpano/indicators/donmak/polynomialforecast"
	"zpano/indicators/donmak/sincwaveletbandpass"
	"zpano/indicators/donmak/velocitycorrectedexponentialmovingaverage"
	"zpano/indicators/dougschaff/schafftrendcycle"
	"zpano/indicators/genequong/moneyflowindex"
	"zpano/indicators/georgelane/stochastic"
	"zpano/indicators/geraldappel/movingaverageconvergencedivergence"
	"zpano/indicators/geraldappel/percentagepriceoscillator"
	"zpano/indicators/igorlivshin/balanceofpower"
	"zpano/indicators/jackhutson/tripleexponentialmovingaverageoscillator"
	"zpano/indicators/jeanphilippepoton/fractaladaptivesimplemovingaverage"
	"zpano/indicators/jeanphilippepoton/fractaladaptivesimplemovingaverage2"
	"zpano/indicators/jeanphilippepoton/fractalbands"
	"zpano/indicators/jeanphilippepoton/fractalbandshybrideadaptive"
	"zpano/indicators/jeanphilippepoton/fractaldimensionindex"
	fractalgraphdimensionindex "zpano/indicators/jeanphilippepoton/fractalgraphdimensionindex"
	"zpano/indicators/jeanphilippepoton/fractionalbands"
	"zpano/indicators/jeanphilippepoton/hurstdifference"
	"zpano/indicators/jeanphilippepoton/rescaledfractaladaptivesimplemovingaverage"
	"zpano/indicators/johnbollinger/bollingerbands"
	"zpano/indicators/johnbollinger/bollingerbandstrend"
	"zpano/indicators/johnehlers/adaptiverelativestrengthindex"
	"zpano/indicators/johnehlers/adaptivestochastic"
	"zpano/indicators/johnehlers/adaptivebandpassindicator"
	"zpano/indicators/johnehlers/adaptivecommoditychannelindex"
	"zpano/indicators/johnehlers/swamicommoditychannelindex"
	"zpano/indicators/johnehlers/swamirelativestrengthindex"
	"zpano/indicators/johnehlers/swamistochastic"
	"zpano/indicators/johnehlers/swamiaroon"
	"zpano/indicators/johnehlers/swamiconvolution"
	"zpano/indicators/johnehlers/swamimarketmode"
	"zpano/indicators/johnehlers/swamiswingwave"
	"zpano/indicators/johnehlers/adaptivesupersmoother"
	"zpano/indicators/johnehlers/amdetector"
	"zpano/indicators/johnehlers/autocorrelationheatmap"
	"zpano/indicators/johnehlers/autocorrelationindicator"
	"zpano/indicators/johnehlers/autocorrelationperiodogram"
	"zpano/indicators/johnehlers/autocorrelationreversals"
	"zpano/indicators/johnehlers/autotunefilter"
	"zpano/indicators/johnehlers/bandpassindicator"
	"zpano/indicators/johnehlers/centerofgravityoscillator"
	"zpano/indicators/johnehlers/combbandpassspectrum"
	"zpano/indicators/johnehlers/continuationindex"
	"zpano/indicators/johnehlers/coronasignaltonoiseratio"
	"zpano/indicators/johnehlers/coronaspectrum"
	"zpano/indicators/johnehlers/coronaswingposition"
	"zpano/indicators/johnehlers/coronatrendvigor"
	"zpano/indicators/johnehlers/correlationangle"
	"zpano/indicators/johnehlers/correlationtrend"
	"zpano/indicators/johnehlers/cybercycle"
	"zpano/indicators/johnehlers/cyberneticoscillator"
	"zpano/indicators/johnehlers/decycler"
	"zpano/indicators/johnehlers/decycleroscillator"
	"zpano/indicators/johnehlers/deviationscaledmovingaverage"
	"zpano/indicators/johnehlers/deviationscaledoscillator"
	"zpano/indicators/johnehlers/directionalmovementhann"
	"zpano/indicators/johnehlers/discretefouriertransformspectrum"
	"zpano/indicators/johnehlers/dominantcycle"
	"zpano/indicators/johnehlers/elegantoscillator"
	"zpano/indicators/johnehlers/empiricalmodedecomposition"
	"zpano/indicators/johnehlers/evenbettersinewave"
	"zpano/indicators/johnehlers/filterbankspectrum"
	"zpano/indicators/johnehlers/fisheradaptiverelativestrengthindex"
	"zpano/indicators/johnehlers/fisherdeviationscaledoscillator"
	"zpano/indicators/johnehlers/fmdemodulator"
	"zpano/indicators/johnehlers/fourierseriesanalysis"
	"zpano/indicators/johnehlers/fractaladaptivemovingaverage"
	"zpano/indicators/johnehlers/griffithsdominantcycle"
	"zpano/indicators/johnehlers/griffithspredictor"
	"zpano/indicators/johnehlers/griffithsspectrum"
	"zpano/indicators/johnehlers/hilberttransformerindicator"
	"zpano/indicators/johnehlers/mesastochastic"
	"zpano/indicators/johnehlers/modifiedrelativestrengthindex"
	"zpano/indicators/johnehlers/swissarmyknife"
	"zpano/indicators/johnehlers/hilberttransformerinstantaneoustrendline"
	"zpano/indicators/johnehlers/hurstcoefficient"
	"zpano/indicators/johnehlers/instantaneoustrendline"
	"zpano/indicators/johnehlers/inversefisheradaptivestochastic"
	"zpano/indicators/johnehlers/inversefishercybercycle"
	"zpano/indicators/johnehlers/jackandjill"
	"zpano/indicators/johnehlers/laguerrefilter"
	"zpano/indicators/johnehlers/laguerreoscillator"
	"zpano/indicators/johnehlers/medianaverageadaptivefilter"
	"zpano/indicators/johnehlers/mesaadaptivemovingaverage"
	"zpano/indicators/johnehlers/movingaveragedifference"
	"zpano/indicators/johnehlers/movingaveragedifferencehann"
	"zpano/indicators/johnehlers/myrsi"
	"zpano/indicators/johnehlers/oneeurofilter"
	"zpano/indicators/johnehlers/projectedmovingaverage"
	"zpano/indicators/johnehlers/quotienttransform"
	"zpano/indicators/johnehlers/recursivemedianfilter"
	"zpano/indicators/johnehlers/reflex"
	"zpano/indicators/johnehlers/relativevigorindex"
	"zpano/indicators/johnehlers/reverseema"
	"zpano/indicators/johnehlers/reversionindex"
	"zpano/indicators/johnehlers/rocketrsi"
	"zpano/indicators/johnehlers/roofedautocorrelationheatmap"
	"zpano/indicators/johnehlers/roofingfilter"
	"zpano/indicators/johnehlers/rsihann"
	"zpano/indicators/johnehlers/rsinet"
	"zpano/indicators/johnehlers/sinewave"
	"zpano/indicators/johnehlers/superpassbandfilter"
	"zpano/indicators/johnehlers/supersmoother"
	"zpano/indicators/johnehlers/syntheticoscillator"
	"zpano/indicators/johnehlers/transformeddiscretefouriertransformspectrum"
	"zpano/indicators/johnehlers/trendcyclemode"
	"zpano/indicators/johnehlers/trendflex"
	"zpano/indicators/johnehlers/truncatedbandpassfilter"
	"zpano/indicators/johnehlers/ultimatebands"
	"zpano/indicators/johnehlers/ultimatechannel"
	ehlersultimateoscillator "zpano/indicators/johnehlers/ultimateoscillator"
	"zpano/indicators/johnehlers/ultimatesmoother"
	"zpano/indicators/johnehlers/ultimatestrengthindex"
	"zpano/indicators/johnehlers/universaloscillator"
	"zpano/indicators/johnehlers/vosspredictivefilter"
	"zpano/indicators/johnehlers/zerolagerrorcorrectingexponentialmovingaverage"
	"zpano/indicators/johnehlers/zerolagexponentialmovingaverage"
	"zpano/indicators/josephgranville/onbalancevolume"
	"zpano/indicators/larrywilliams/ultimateoscillator"
	"zpano/indicators/larrywilliams/williamspercentr"
	"zpano/indicators/larsvonthienen/bartelsperiodicityscore"
	"zpano/indicators/larsvonthienen/completecyclescanner"
	"zpano/indicators/larsvonthienen/compositecycle"
	"zpano/indicators/larsvonthienen/cyclephasescore"
	"zpano/indicators/larsvonthienen/cyclepolarity"
	"zpano/indicators/larsvonthienen/cyclestrength"
	"zpano/indicators/larsvonthienen/cycleswingmomentum"
	"zpano/indicators/larsvonthienen/cyclicsmoothedrelativestrengthindex"
	"zpano/indicators/larsvonthienen/detrendedrhythmoscillators"
	"zpano/indicators/larsvonthienen/dominantmarketvibration"
	"zpano/indicators/larsvonthienen/dynamiccycleexplorer"
	"zpano/indicators/larsvonthienen/goertzelcyclespectrum"
	"zpano/indicators/larsvonthienen/hodrickprescottsmoothinganddetrending"
	"zpano/indicators/larsvonthienen/metonicrelativestrengthindex"
	"zpano/indicators/larsvonthienen/metonicsentimentindex"
	"zpano/indicators/larsvonthienen/metonicwilliamspercentr"
	"zpano/indicators/larsvonthienen/phasingoscillator"
	lvtzerolagexponentialmovingaverage "zpano/indicators/larsvonthienen/zerolagexponentialmovingaverage"
	"zpano/indicators/manfreddurschner/newmovingaverage"
	"zpano/indicators/marcchaikin/advancedecline"
	"zpano/indicators/marcchaikin/advancedeclineoscillator"
	"zpano/indicators/markjurik/jurikadaptiverelativetrendstrengthindex"
	"zpano/indicators/markjurik/jurikadaptivezerolagvelocity"
	"zpano/indicators/markjurik/jurikcommoditychannelindex"
	"zpano/indicators/markjurik/jurikcompositefractalbehaviorindex"
	"zpano/indicators/markjurik/jurikdirectionalmovementindex"
	"zpano/indicators/markjurik/jurikfractaladaptivezerolagvelocity"
	"zpano/indicators/markjurik/jurikmovingaverage"
	"zpano/indicators/markjurik/jurikrelativetrendstrengthindex"
	"zpano/indicators/markjurik/jurikturningpointoscillator"
	"zpano/indicators/markjurik/jurikwaveletsampler"
	"zpano/indicators/markjurik/jurikzerolagvelocity"
	"zpano/indicators/patrickmulloy/doubleexponentialmovingaverage"
	"zpano/indicators/patrickmulloy/tripleexponentialmovingaverage"
	"zpano/indicators/perrykaufman/kaufmanadaptivemovingaverage"
	"zpano/indicators/raymondlee/quantumpricelevels"
	"zpano/indicators/timtillson/t2exponentialmovingaverage"
	"zpano/indicators/timtillson/t3exponentialmovingaverage"
	"zpano/indicators/tusharchande/aroon"
	"zpano/indicators/tusharchande/chandemomentumoscillator"
	"zpano/indicators/tusharchande/stochasticrelativestrengthindex"
	"zpano/indicators/vladimirkravchuk/adaptivetrendandcyclefilter"
	"zpano/indicators/welleswilder/averagedirectionalmovementindex"
	"zpano/indicators/welleswilder/averagedirectionalmovementindexrating"
	"zpano/indicators/welleswilder/averagetruerange"
	"zpano/indicators/welleswilder/directionalindicatorminus"
	"zpano/indicators/welleswilder/directionalindicatorplus"
	"zpano/indicators/welleswilder/directionalmovementindex"
	"zpano/indicators/welleswilder/directionalmovementminus"
	"zpano/indicators/welleswilder/directionalmovementplus"
	"zpano/indicators/welleswilder/normalizedaveragetruerange"
	"zpano/indicators/welleswilder/parabolicstopandreverse"
	"zpano/indicators/welleswilder/relativestrengthindex"
	"zpano/indicators/welleswilder/truerange"
	"zpano/indicators/williamblau/adxtypefilter"
	"zpano/indicators/williamblau/candlestickmomentumindex"
	"zpano/indicators/williamblau/candlestickstrengthindex"
	"zpano/indicators/williamblau/directionaltrendindex"
	"zpano/indicators/williamblau/doublesmoothedmomenta"
	"zpano/indicators/williamblau/doublesmoothedstochastic"
	"zpano/indicators/williamblau/ergodicoscillator"
	"zpano/indicators/williamblau/macdindex"
	"zpano/indicators/williamblau/meandeviationindex"
	"zpano/indicators/williamblau/nonambiguoustrendfilter"
	"zpano/indicators/williamblau/slopedivergencetsifilter"
	"zpano/indicators/williamblau/stochasticmomentumindex"
	"zpano/indicators/williamblau/tickvolumeindicator"
	"zpano/indicators/williamblau/truestrengthindex"
	"zpano/indicators/zurabsilagadze/movingminimax"
)

// lengthParam is a helper struct for indicators that take a bare int length.
type lengthParam struct {
	Length int `json:"length"`
}

// hasKey checks if a JSON object contains a specific key.
func hasKey(data []byte, key string) bool {
	var m map[string]json.RawMessage
	if err := json.Unmarshal(data, &m); err != nil {
		return false
	}

	_, ok := m[key]

	return ok
}

// unmarshal is a helper that returns a formatted error on failure.
func unmarshal(data []byte, v any) error {
	if err := json.Unmarshal(data, v); err != nil {
		return fmt.Errorf("parse params: %w", err)
	}

	return nil
}

func unmarshalStrictAllowed(data []byte, target any, allowedKeys map[string]struct{}) error {
	trimmed := bytes.TrimSpace(data)
	if len(trimmed) == 0 || bytes.Equal(trimmed, []byte("null")) {
		return nil
	}

	var rawMap map[string]json.RawMessage
	if err := json.Unmarshal(trimmed, &rawMap); err != nil {
		return fmt.Errorf("parse params: %w", err)
	}
	for key, rawValue := range rawMap {
		if _, ok := allowedKeys[key]; !ok {
			return fmt.Errorf("parse params: unknown field %q", key)
		}
		if bytes.Equal(bytes.TrimSpace(rawValue), []byte("null")) {
			return fmt.Errorf("parse params: field %q cannot be null", key)
		}
	}

	decoder := json.NewDecoder(bytes.NewReader(trimmed))
	decoder.DisallowUnknownFields()
	if err := decoder.Decode(target); err != nil {
		return fmt.Errorf("parse params: %w", err)
	}

	return nil
}

// New creates an indicator from its identifier and a JSON-encoded parameter
// string. If params is empty or "null", default parameters are used.
//
// For indicators with Length and SmoothingFactor constructor variants, the
// factory auto-detects which to use: if the JSON contains a "smoothingFactor"
// key the SmoothingFactor variant is used, otherwise the Length variant.
//
//nolint:cyclop,funlen,gocyclo // large switch is intentional — one case per identifier.
func New(identifier core.Identifier, params string) (core.Indicator, error) {
	b := []byte(params)
	if len(b) == 0 {
		b = []byte("{}")
	}

	switch identifier {
	// ── common ──────────────────────────────────────────────────────────────

	case core.SimpleMovingAverage:
		p := simplemovingaverage.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return simplemovingaverage.NewSimpleMovingAverage(p)

	case core.WeightedMovingAverage:
		p := weightedmovingaverage.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return weightedmovingaverage.NewWeightedMovingAverage(p)

	case core.TriangularMovingAverage:
		p := triangularmovingaverage.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return triangularmovingaverage.NewTriangularMovingAverage(p)

	case core.ExponentialMovingAverage:
		if hasKey(b, "smoothingFactor") {
			p := &exponentialmovingaverage.ExponentialMovingAverageSmoothingFactorParams{}
			if err := unmarshal(b, p); err != nil {
				return nil, err
			}

			return exponentialmovingaverage.NewExponentialMovingAverageSmoothingFactor(p)
		}

		p := exponentialmovingaverage.DefaultLengthParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return exponentialmovingaverage.NewExponentialMovingAverageLength(p)

	case core.Variance:
		p := variance.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return variance.NewVariance(p)

	case core.StandardDeviation:
		p := standarddeviation.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return standarddeviation.NewStandardDeviation(p)

	case core.Momentum:
		p := momentum.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return momentum.New(p)

	case core.RateOfChange:
		p := rateofchange.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return rateofchange.New(p)

	case core.RateOfChangePercent:
		p := rateofchangepercent.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return rateofchangepercent.New(p)

	case core.RateOfChangeRatio:
		p := rateofchangeratio.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return rateofchangeratio.New(p)

	case core.AbsolutePriceOscillator:
		p := absolutepriceoscillator.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return absolutepriceoscillator.NewAbsolutePriceOscillator(p)

	case core.PearsonsCorrelationCoefficient:
		p := pearsonscorrelationcoefficient.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return pearsonscorrelationcoefficient.New(p)

	case core.LinearRegression:
		p := linearregression.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return linearregression.New(p)

	// ── arnaud legoux ────────────────────────────────────────────────────────

	case core.ArnaudLegouxMovingAverage:
		p := arnaudlegouxmovingaverage.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return arnaudlegouxmovingaverage.NewArnaudLegouxMovingAverage(p)

	// ── donald lambert ───────────────────────────────────────────────────────

	case core.CommodityChannelIndex:
		p := commoditychannelindex.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return commoditychannelindex.NewCommodityChannelIndex(p)

	// ── gene quong ────────────────────────────────────────────────────────

	case core.MoneyFlowIndex:
		p := moneyflowindex.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return moneyflowindex.NewMoneyFlowIndex(p)

	// ── george lane ───────────────────────────────────────────────────────

	case core.Stochastic:
		p := stochastic.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return stochastic.NewStochastic(p)

	// ── gerald appel ──────────────────────────────────────────────────────

	case core.PercentagePriceOscillator:
		p := percentagepriceoscillator.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return percentagepriceoscillator.NewPercentagePriceOscillator(p)

	case core.MovingAverageConvergenceDivergence:
		p := movingaverageconvergencedivergence.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return movingaverageconvergencedivergence.NewMovingAverageConvergenceDivergence(p)

	// ── igor livshin ──────────────────────────────────────────────────────

	case core.BalanceOfPower:
		return balanceofpower.NewBalanceOfPower(&balanceofpower.Params{})

	// ── jack hutson ───────────────────────────────────────────────────────

	case core.TripleExponentialMovingAverageOscillator:
		p := tripleexponentialmovingaverageoscillator.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return tripleexponentialmovingaverageoscillator.NewTripleExponentialMovingAverageOscillator(p)

	// ── john bollinger ────────────────────────────────────────────────────

	case core.BollingerBands:
		p := bollingerbands.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return bollingerbands.NewBollingerBands(p)

	case core.BollingerBandsTrend:
		p := bollingerbandstrend.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return bollingerbandstrend.NewBollingerBandsTrend(p)

	// ── john ehlers ───────────────────────────────────────────────────────

	case core.SuperSmoother:
		p := supersmoother.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return supersmoother.NewSuperSmoother(p)

	case core.CenterOfGravityOscillator:
		p := centerofgravityoscillator.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return centerofgravityoscillator.NewCenterOfGravityOscillator(p)

	case core.CyberCycle:
		if hasKey(b, "smoothingFactor") {
			p := cybercycle.DefaultSmoothingFactorParams()
			if err := unmarshal(b, p); err != nil {
				return nil, err
			}

			return cybercycle.NewCyberCycleSmoothingFactor(p)
		}

		p := cybercycle.DefaultLengthParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return cybercycle.NewCyberCycleLength(p)

	case core.InstantaneousTrendLine:
		if hasKey(b, "smoothingFactor") {
			p := instantaneoustrendline.DefaultSmoothingFactorParams()
			if err := unmarshal(b, p); err != nil {
				return nil, err
			}

			return instantaneoustrendline.NewInstantaneousTrendLineSmoothingFactor(p)
		}

		p := instantaneoustrendline.DefaultLengthParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return instantaneoustrendline.NewInstantaneousTrendLineLength(p)

	case core.ZeroLagExponentialMovingAverage:
		p := zerolagexponentialmovingaverage.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return zerolagexponentialmovingaverage.NewZeroLagExponentialMovingAverage(p)

	case core.ZeroLagErrorCorrectingExponentialMovingAverage:
		if hasKey(b, "gainStep") {
			return nil, fmt.Errorf("invalid zero-lag error-correcting exponential moving average parameters: gainStep is not supported")
		}
		if hasKey(b, "length") && hasKey(b, "smoothingFactor") {
			return nil, fmt.Errorf("invalid zero-lag error-correcting exponential moving average parameters: length and smoothingFactor are mutually exclusive")
		}
		if hasKey(b, "smoothingFactor") {
			p := zerolagerrorcorrectingexponentialmovingaverage.DefaultSmoothingFactorParams()
			if err := unmarshal(b, p); err != nil {
				return nil, err
			}

			return zerolagerrorcorrectingexponentialmovingaverage.NewZeroLagErrorCorrectingExponentialMovingAverageSmoothingFactor(p)
		}

		p := zerolagerrorcorrectingexponentialmovingaverage.DefaultLengthParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return zerolagerrorcorrectingexponentialmovingaverage.NewZeroLagErrorCorrectingExponentialMovingAverageLength(p)

	case core.RoofingFilter:
		p := roofingfilter.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return roofingfilter.NewRoofingFilter(p)

	case core.MesaAdaptiveMovingAverage:
		if hasKey(b, "fastLimitSmoothingFactor") || hasKey(b, "slowLimitSmoothingFactor") {
			p := mesaadaptivemovingaverage.DefaultSmoothingFactorParams()
			if err := unmarshal(b, p); err != nil {
				return nil, err
			}

			return mesaadaptivemovingaverage.NewMesaAdaptiveMovingAverageSmoothingFactor(p)
		}

		if isEmptyObject(b) {
			return mesaadaptivemovingaverage.NewMesaAdaptiveMovingAverageDefault()
		}

		p := mesaadaptivemovingaverage.DefaultLengthParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return mesaadaptivemovingaverage.NewMesaAdaptiveMovingAverageLength(p)

	case core.FractalAdaptiveMovingAverage:
		p := fractaladaptivemovingaverage.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return fractaladaptivemovingaverage.NewFractalAdaptiveMovingAverage(p)

	case core.DominantCycle:
		if isEmptyObject(b) {
			return dominantcycle.NewDominantCycleDefault()
		}

		p := &dominantcycle.Params{}
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return dominantcycle.NewDominantCycleParams(p)

	case core.SineWave:
		if isEmptyObject(b) {
			return sinewave.NewSineWaveDefault()
		}

		p := &sinewave.Params{}
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return sinewave.NewSineWaveParams(p)

	case core.HilbertTransformerInstantaneousTrendLine:
		if isEmptyObject(b) {
			return hilberttransformerinstantaneoustrendline.NewHilbertTransformerInstantaneousTrendLineDefault()
		}

		p := &hilberttransformerinstantaneoustrendline.Params{}
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return hilberttransformerinstantaneoustrendline.NewHilbertTransformerInstantaneousTrendLineParams(p)

	case core.TrendCycleMode:
		if isEmptyObject(b) {
			return trendcyclemode.NewTrendCycleModeDefault()
		}

		p := &trendcyclemode.Params{}
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return trendcyclemode.NewTrendCycleModeParams(p)

	case core.CoronaSpectrum:
		if isEmptyObject(b) {
			return coronaspectrum.NewCoronaSpectrumDefault()
		}

		p := coronaspectrum.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return coronaspectrum.NewCoronaSpectrumParams(p)

	case core.CoronaSignalToNoiseRatio:
		if isEmptyObject(b) {
			return coronasignaltonoiseratio.NewCoronaSignalToNoiseRatioDefault()
		}

		p := coronasignaltonoiseratio.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return coronasignaltonoiseratio.NewCoronaSignalToNoiseRatioParams(p)

	case core.CoronaSwingPosition:
		if isEmptyObject(b) {
			return coronaswingposition.NewCoronaSwingPositionDefault()
		}

		p := coronaswingposition.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return coronaswingposition.NewCoronaSwingPositionParams(p)

	case core.CoronaTrendVigor:
		if isEmptyObject(b) {
			return coronatrendvigor.NewCoronaTrendVigorDefault()
		}

		p := coronatrendvigor.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return coronatrendvigor.NewCoronaTrendVigorParams(p)

	case core.AutoCorrelationIndicator:
		if isEmptyObject(b) {
			return autocorrelationindicator.NewAutoCorrelationIndicatorDefault()
		}

		p := &autocorrelationindicator.Params{}
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return autocorrelationindicator.NewAutoCorrelationIndicatorParams(p)

	case core.AutoCorrelationPeriodogram:
		if isEmptyObject(b) {
			return autocorrelationperiodogram.NewAutoCorrelationPeriodogramDefault()
		}

		allowed := map[string]struct{}{
			"source":            {},
			"minPeriod":         {},
			"maxPeriod":         {},
			"averagingLength":   {},
			"enhanceResolution": {},
			"barComponent":      {},
			"quoteComponent":    {},
			"tradeComponent":    {},
		}
		p := autocorrelationperiodogram.DefaultParams()
		if err := unmarshalStrictAllowed(b, p, allowed); err != nil {
			return nil, err
		}
		if hasKey(b, "minPeriod") && p.MinPeriod < 3 {
			return nil, fmt.Errorf("invalid autocorrelation periodogram parameters: minPeriod must be >= 3")
		}

		return autocorrelationperiodogram.NewAutoCorrelationPeriodogramParams(p)

	case core.CombBandPassSpectrum:
		if isEmptyObject(b) {
			return combbandpassspectrum.NewCombBandPassSpectrumDefault()
		}

		allowed := map[string]struct{}{
			"minPeriod":                    {},
			"maxPeriod":                    {},
			"bandwidth":                    {},
			"highpassPeriod":               {},
			"smoothingPeriod":              {},
			"spectralDilationCompensation": {},
			"enhanceResolution":            {},
			"barComponent":                 {},
			"quoteComponent":               {},
			"tradeComponent":               {},
		}
		p := combbandpassspectrum.DefaultParams()
		if err := unmarshalStrictAllowed(b, p, allowed); err != nil {
			return nil, err
		}

		return combbandpassspectrum.NewCombBandPassSpectrumParams(p)

	case core.DiscreteFourierTransformSpectrum:
		if isEmptyObject(b) {
			return discretefouriertransformspectrum.NewDiscreteFourierTransformSpectrumDefault()
		}

		allowed := map[string]struct{}{
			"minPeriod":                    {},
			"maxPeriod":                    {},
			"windowLength":                 {},
			"highpassPeriod":               {},
			"smoothingPeriod":              {},
			"spectralDilationCompensation": {},
			"enhanceResolution":            {},
			"barComponent":                 {},
			"quoteComponent":               {},
			"tradeComponent":               {},
		}
		p := discretefouriertransformspectrum.DefaultParams()
		if err := unmarshalStrictAllowed(b, p, allowed); err != nil {
			return nil, err
		}

		return discretefouriertransformspectrum.NewDiscreteFourierTransformSpectrumParams(p)

	case core.TransformedDiscreteFourierTransformSpectrum:
		if isEmptyObject(b) {
			return transformeddiscretefouriertransformspectrum.NewTransformedDiscreteFourierTransformSpectrumDefault()
		}

		allowed := map[string]struct{}{
			"minPeriod":      {},
			"maxPeriod":      {},
			"windowLength":   {},
			"highpassPeriod": {},
			"barComponent":   {},
			"quoteComponent": {},
			"tradeComponent": {},
		}
		p := transformeddiscretefouriertransformspectrum.DefaultParams()
		if err := unmarshalStrictAllowed(b, p, allowed); err != nil {
			return nil, err
		}

		return transformeddiscretefouriertransformspectrum.NewTransformedDiscreteFourierTransformSpectrumParams(p)

	case core.AutoCorrelationHeatmap:
		if isEmptyObject(b) {
			return autocorrelationheatmap.NewAutoCorrelationHeatmapDefault()
		}

		allowed := map[string]struct{}{
			"length":          {},
			"smoothingPeriod": {},
			"maxLag":          {},
			"barComponent":    {},
			"quoteComponent":  {},
			"tradeComponent":  {},
		}
		p := autocorrelationheatmap.DefaultParams()
		if err := unmarshalStrictAllowed(b, p, allowed); err != nil {
			return nil, err
		}

		return autocorrelationheatmap.NewAutoCorrelationHeatmapParams(p)

	case core.RoofedAutoCorrelationHeatmap:
		if isEmptyObject(b) {
			return roofedautocorrelationheatmap.NewRoofedAutoCorrelationHeatmapDefault()
		}

		allowed := map[string]struct{}{
			"minLag":          {},
			"maxLag":          {},
			"averagingLength": {},
			"highpassPeriod":  {},
			"smoothingPeriod": {},
			"barComponent":    {},
			"quoteComponent":  {},
			"tradeComponent":  {},
		}
		p := roofedautocorrelationheatmap.DefaultParams()
		if err := unmarshalStrictAllowed(b, p, allowed); err != nil {
			return nil, err
		}

		return roofedautocorrelationheatmap.NewRoofedAutoCorrelationHeatmapParams(p)

	case core.FilterBankSpectrum:
		if isEmptyObject(b) {
			return filterbankspectrum.NewFilterBankSpectrumDefault()
		}

		allowed := map[string]struct{}{
			"minPeriod":         {},
			"maxPeriod":         {},
			"centroidMinPeriod": {},
			"highpassPeriod":    {},
			"medianLength":      {},
			"bandwidth":         {},
			"barComponent":      {},
			"quoteComponent":    {},
			"tradeComponent":    {},
		}
		params := filterbankspectrum.DefaultParams()
		if err := unmarshalStrictAllowed(b, params, allowed); err != nil {
			return nil, err
		}

		return filterbankspectrum.NewFilterBankSpectrumParams(params)

	case core.GriffithsSpectrum:
		if isEmptyObject(b) {
			return griffithsspectrum.NewGriffithsSpectrumDefault()
		}

		allowed := map[string]struct{}{
			"lowerBound":     {},
			"upperBound":     {},
			"length":         {},
			"barComponent":   {},
			"quoteComponent": {},
			"tradeComponent": {},
		}
		params := griffithsspectrum.DefaultParams()
		if err := unmarshalStrictAllowed(b, params, allowed); err != nil {
			return nil, err
		}

		return griffithsspectrum.NewGriffithsSpectrumParams(params)

	case core.GriffithsDominantCycle:
		if isEmptyObject(b) {
			return griffithsdominantcycle.NewGriffithsDominantCycleDefault()
		}

		allowed := map[string]struct{}{
			"lowerBound":     {},
			"upperBound":     {},
			"length":         {},
			"barComponent":   {},
			"quoteComponent": {},
			"tradeComponent": {},
		}
		params := griffithsdominantcycle.DefaultParams()
		if err := unmarshalStrictAllowed(b, params, allowed); err != nil {
			return nil, err
		}

		return griffithsdominantcycle.NewGriffithsDominantCycleParams(params)

	case core.GriffithsPredictor:
		if isEmptyObject(b) {
			return griffithspredictor.NewGriffithsPredictorDefault()
		}

		allowed := map[string]struct{}{
			"lowerBound":     {},
			"upperBound":     {},
			"length":         {},
			"barsForward":    {},
			"predictorMode":  {},
			"barComponent":   {},
			"quoteComponent": {},
			"tradeComponent": {},
		}
		params := griffithspredictor.DefaultParams()
		if err := unmarshalStrictAllowed(b, params, allowed); err != nil {
			return nil, err
		}

		return griffithspredictor.NewGriffithsPredictorParams(params)

	case core.BandPassIndicator:
		if isEmptyObject(b) {
			return bandpassindicator.NewBandPassIndicatorDefault()
		}

		allowed := map[string]struct{}{
			"period":         {},
			"bandwidth":      {},
			"barComponent":   {},
			"quoteComponent": {},
			"tradeComponent": {},
		}
		params := bandpassindicator.DefaultParams()
		if err := unmarshalStrictAllowed(b, params, allowed); err != nil {
			return nil, err
		}

		return bandpassindicator.NewBandPassIndicatorParams(params)

	case core.Decycler:
		if isEmptyObject(b) {
			return decycler.NewDecyclerDefault()
		}

		allowed := map[string]struct{}{
			"cutoff":         {},
			"barComponent":   {},
			"quoteComponent": {},
			"tradeComponent": {},
		}
		params := decycler.DefaultParams()
		if err := unmarshalStrictAllowed(b, params, allowed); err != nil {
			return nil, err
		}

		return decycler.NewDecyclerParams(params)

	case core.DecyclerOscillator:
		if isEmptyObject(b) {
			return decycleroscillator.NewDecyclerOscillatorDefault()
		}

		allowed := map[string]struct{}{
			"highpassPeriod1": {},
			"highpassPeriod2": {},
			"barComponent":    {},
			"quoteComponent":  {},
			"tradeComponent":  {},
		}
		params := decycleroscillator.DefaultParams()
		if err := unmarshalStrictAllowed(b, params, allowed); err != nil {
			return nil, err
		}

		return decycleroscillator.NewDecyclerOscillatorParams(params)

	case core.HurstCoefficient:
		if isEmptyObject(b) {
			return hurstcoefficient.NewHurstCoefficientDefault()
		}

		allowed := map[string]struct{}{
			"length":          {},
			"smoothingPeriod": {},
			"barComponent":    {},
			"quoteComponent":  {},
			"tradeComponent":  {},
		}
		params := hurstcoefficient.DefaultParams()
		if err := unmarshalStrictAllowed(b, params, allowed); err != nil {
			return nil, err
		}

		return hurstcoefficient.NewHurstCoefficientParams(params)

	case core.EmpiricalModeDecomposition:
		if isEmptyObject(b) {
			return empiricalmodedecomposition.NewEmpiricalModeDecompositionDefault()
		}

		allowed := map[string]struct{}{
			"period":         {},
			"delta":          {},
			"fraction":       {},
			"barComponent":   {},
			"quoteComponent": {},
			"tradeComponent": {},
		}
		params := empiricalmodedecomposition.DefaultParams()
		if err := unmarshalStrictAllowed(b, params, allowed); err != nil {
			return nil, err
		}

		return empiricalmodedecomposition.NewEmpiricalModeDecompositionParams(params)

	case core.DeviationScaledMovingAverage:
		if isEmptyObject(b) {
			return deviationscaledmovingaverage.NewDeviationScaledMovingAverageDefault()
		}

		allowed := map[string]struct{}{
			"period":         {},
			"barComponent":   {},
			"quoteComponent": {},
			"tradeComponent": {},
		}
		params := deviationscaledmovingaverage.DefaultParams()
		if err := unmarshalStrictAllowed(b, params, allowed); err != nil {
			return nil, err
		}

		return deviationscaledmovingaverage.NewDeviationScaledMovingAverageParams(params)

	case core.DeviationScaledOscillator:
		if isEmptyObject(b) {
			return deviationscaledoscillator.NewDeviationScaledOscillatorDefault()
		}

		allowed := map[string]struct{}{
			"period":         {},
			"barComponent":   {},
			"quoteComponent": {},
			"tradeComponent": {},
		}
		params := deviationscaledoscillator.DefaultParams()
		if err := unmarshalStrictAllowed(b, params, allowed); err != nil {
			return nil, err
		}

		return deviationscaledoscillator.NewDeviationScaledOscillatorParams(params)

	case core.UltimateSmoother:
		if isEmptyObject(b) {
			return ultimatesmoother.NewUltimateSmootherDefault()
		}

		allowed := map[string]struct{}{
			"period":         {},
			"barComponent":   {},
			"quoteComponent": {},
			"tradeComponent": {},
		}
		params := ultimatesmoother.DefaultParams()
		if err := unmarshalStrictAllowed(b, params, allowed); err != nil {
			return nil, err
		}

		return ultimatesmoother.NewUltimateSmootherParams(params)

	case core.UltimateOscillatorEhlers:
		if isEmptyObject(b) {
			return ehlersultimateoscillator.NewUltimateOscillatorDefault()
		}

		allowed := map[string]struct{}{
			"bandEdge":       {},
			"bandwidth":      {},
			"barComponent":   {},
			"quoteComponent": {},
			"tradeComponent": {},
		}
		params := ehlersultimateoscillator.DefaultParams()
		if err := unmarshalStrictAllowed(b, params, allowed); err != nil {
			return nil, err
		}

		return ehlersultimateoscillator.NewUltimateOscillatorParams(params)

	case core.UltimateBands:
		if isEmptyObject(b) {
			return ultimatebands.NewUltimateBandsDefault()
		}

		allowed := map[string]struct{}{
			"length":                {},
			"numStandardDeviations": {},
			"barComponent":          {},
			"quoteComponent":        {},
			"tradeComponent":        {},
		}
		params := ultimatebands.DefaultParams()
		if err := unmarshalStrictAllowed(b, params, allowed); err != nil {
			return nil, err
		}

		return ultimatebands.NewUltimateBandsParams(params)

	case core.UltimateChannel:
		if isEmptyObject(b) {
			return ultimatechannel.NewUltimateChannelDefault()
		}

		allowed := map[string]struct{}{
			"length":         {},
			"strLength":      {},
			"numStrs":        {},
			"barComponent":   {},
			"quoteComponent": {},
			"tradeComponent": {},
		}
		params := ultimatechannel.DefaultParams()
		if err := unmarshalStrictAllowed(b, params, allowed); err != nil {
			return nil, err
		}

		return ultimatechannel.NewUltimateChannelParams(params)

	case core.UltimateStrengthIndex:
		if isEmptyObject(b) {
			return ultimatestrengthindex.NewUltimateStrengthIndexDefault()
		}

		allowed := map[string]struct{}{
			"length":         {},
			"barComponent":   {},
			"quoteComponent": {},
			"tradeComponent": {},
		}
		params := ultimatestrengthindex.DefaultParams()
		if err := unmarshalStrictAllowed(b, params, allowed); err != nil {
			return nil, err
		}

		return ultimatestrengthindex.NewUltimateStrengthIndexParams(params)

	case core.UniversalOscillator:
		if isEmptyObject(b) {
			return universaloscillator.NewUniversalOscillatorDefault()
		}

		allowed := map[string]struct{}{
			"bandEdge":       {},
			"barComponent":   {},
			"quoteComponent": {},
			"tradeComponent": {},
		}
		params := universaloscillator.DefaultParams()
		if err := unmarshalStrictAllowed(b, params, allowed); err != nil {
			return nil, err
		}

		return universaloscillator.NewUniversalOscillatorParams(params)

	case core.SyntheticOscillator:
		if isEmptyObject(b) {
			return syntheticoscillator.NewSyntheticOscillatorDefault()
		}

		allowed := map[string]struct{}{
			"lowerBound":     {},
			"upperBound":     {},
			"length":         {},
			"barComponent":   {},
			"quoteComponent": {},
			"tradeComponent": {},
		}
		params := syntheticoscillator.DefaultParams()
		if err := unmarshalStrictAllowed(b, params, allowed); err != nil {
			return nil, err
		}

		return syntheticoscillator.NewSyntheticOscillatorParams(params)

	case core.ElegantOscillator:
		if isEmptyObject(b) {
			return elegantoscillator.NewElegantOscillatorDefault()
		}

		allowed := map[string]struct{}{
			"bandEdge":       {},
			"barComponent":   {},
			"quoteComponent": {},
			"tradeComponent": {},
		}
		params := elegantoscillator.DefaultParams()
		if err := unmarshalStrictAllowed(b, params, allowed); err != nil {
			return nil, err
		}

		return elegantoscillator.NewElegantOscillatorParams(params)

	case core.CyberneticOscillator:
		if isEmptyObject(b) {
			return cyberneticoscillator.NewCyberneticOscillatorDefault()
		}

		allowed := map[string]struct{}{
			"highpassLength": {},
			"lowpassLength":  {},
			"barComponent":   {},
			"quoteComponent": {},
			"tradeComponent": {},
		}
		params := cyberneticoscillator.DefaultParams()
		if err := unmarshalStrictAllowed(b, params, allowed); err != nil {
			return nil, err
		}

		return cyberneticoscillator.NewCyberneticOscillatorParams(params)

	case core.Reflex:
		if isEmptyObject(b) {
			return reflex.NewReflexDefault()
		}

		allowed := map[string]struct{}{
			"length":         {},
			"barComponent":   {},
			"quoteComponent": {},
			"tradeComponent": {},
		}
		params := reflex.DefaultParams()
		if err := unmarshalStrictAllowed(b, params, allowed); err != nil {
			return nil, err
		}

		return reflex.NewReflexParams(params)

	case core.Trendflex:
		if isEmptyObject(b) {
			return trendflex.NewTrendflexDefault()
		}

		allowed := map[string]struct{}{
			"length":         {},
			"barComponent":   {},
			"quoteComponent": {},
			"tradeComponent": {},
		}
		params := trendflex.DefaultParams()
		if err := unmarshalStrictAllowed(b, params, allowed); err != nil {
			return nil, err
		}

		return trendflex.NewTrendflexParams(params)

	case core.ProjectedMovingAverage:
		if isEmptyObject(b) {
			return projectedmovingaverage.NewProjectedMovingAverageDefault()
		}

		allowed := map[string]struct{}{
			"length":         {},
			"barComponent":   {},
			"quoteComponent": {},
			"tradeComponent": {},
		}
		params := projectedmovingaverage.DefaultParams()
		if err := unmarshalStrictAllowed(b, params, allowed); err != nil {
			return nil, err
		}

		return projectedmovingaverage.NewProjectedMovingAverageParams(params)

	case core.LaguerreFilter:
		if isEmptyObject(b) {
			return laguerrefilter.NewLaguerreFilterDefault()
		}

		allowed := map[string]struct{}{
			"length":         {},
			"gamma":          {},
			"barComponent":   {},
			"quoteComponent": {},
			"tradeComponent": {},
		}
		params := laguerrefilter.DefaultParams()
		if err := unmarshalStrictAllowed(b, params, allowed); err != nil {
			return nil, err
		}

		return laguerrefilter.NewLaguerreFilterParams(params)

	case core.LaguerreOscillator:
		if isEmptyObject(b) {
			return laguerreoscillator.NewLaguerreOscillatorDefault()
		}

		allowed := map[string]struct{}{
			"length":         {},
			"gamma":          {},
			"barComponent":   {},
			"quoteComponent": {},
			"tradeComponent": {},
		}
		params := laguerreoscillator.DefaultParams()
		if err := unmarshalStrictAllowed(b, params, allowed); err != nil {
			return nil, err
		}

		return laguerreoscillator.NewLaguerreOscillatorParams(params)

	case core.MovingAverageDifference:
		if isEmptyObject(b) {
			return movingaveragedifference.NewMovingAverageDifferenceDefault()
		}

		allowed := map[string]struct{}{
			"shortLength":    {},
			"longLength":     {},
			"barComponent":   {},
			"quoteComponent": {},
			"tradeComponent": {},
		}
		params := movingaveragedifference.DefaultParams()
		if err := unmarshalStrictAllowed(b, params, allowed); err != nil {
			return nil, err
		}

		return movingaveragedifference.NewMovingAverageDifferenceParams(params)

	case core.MovingAverageDifferenceHann:
		if isEmptyObject(b) {
			return movingaveragedifferencehann.NewMovingAverageDifferenceHannDefault()
		}

		allowed := map[string]struct{}{
			"shortLength":    {},
			"dominantCycle":  {},
			"barComponent":   {},
			"quoteComponent": {},
			"tradeComponent": {},
		}
		params := movingaveragedifferencehann.DefaultParams()
		if err := unmarshalStrictAllowed(b, params, allowed); err != nil {
			return nil, err
		}

		return movingaveragedifferencehann.NewMovingAverageDifferenceHannParams(params)

	case core.AutoCorrelationReversals:
		if isEmptyObject(b) {
			return autocorrelationreversals.NewAutoCorrelationReversalsDefault()
		}

		allowed := map[string]struct{}{
			"minLag":              {},
			"maxLag":              {},
			"averagingLength":     {},
			"highpassPeriod":      {},
			"smoothingPeriod":     {},
			"signChangeThreshold": {},
			"source":              {},
			"barComponent":        {},
			"quoteComponent":      {},
			"tradeComponent":      {},
		}
		params := autocorrelationreversals.DefaultParams()
		if err := unmarshalStrictAllowed(b, params, allowed); err != nil {
			return nil, err
		}

		return autocorrelationreversals.NewAutoCorrelationReversalsParams(params)

	case core.CorrelationAngle:
		if isEmptyObject(b) {
			return correlationangle.NewCorrelationAngleDefault()
		}

		allowedKeys := map[string]struct{}{
			"period":         {},
			"inputPeriod":    {},
			"barComponent":   {},
			"quoteComponent": {},
			"tradeComponent": {},
		}
		parameters := correlationangle.DefaultParams()
		if err := unmarshalStrictAllowed(b, parameters, allowedKeys); err != nil {
			return nil, err
		}

		return correlationangle.NewCorrelationAngleParams(parameters)

	case core.CorrelationTrend:
		if isEmptyObject(b) {
			return correlationtrend.NewCorrelationTrendDefault()
		}

		allowedKeys := map[string]struct{}{
			"length":         {},
			"barComponent":   {},
			"quoteComponent": {},
			"tradeComponent": {},
		}
		parameters := correlationtrend.DefaultParams()
		if err := unmarshalStrictAllowed(b, parameters, allowedKeys); err != nil {
			return nil, err
		}

		return correlationtrend.NewCorrelationTrendParams(parameters)

	case core.VossPredictiveFilter:
		if isEmptyObject(b) {
			return vosspredictivefilter.NewVossPredictiveFilterDefault()
		}

		allowedKeys := map[string]struct{}{
			"period":         {},
			"predict":        {},
			"bandwidth":      {},
			"barComponent":   {},
			"quoteComponent": {},
			"tradeComponent": {},
		}
		parameters := vosspredictivefilter.DefaultParams()
		if err := unmarshalStrictAllowed(b, parameters, allowedKeys); err != nil {
			return nil, err
		}

		return vosspredictivefilter.NewVossPredictiveFilterParams(parameters)

	case core.RecursiveMedianFilter:
		if isEmptyObject(b) {
			return recursivemedianfilter.NewRecursiveMedianFilterDefault()
		}

		allowedKeys := map[string]struct{}{
			"lowpassPeriod":  {},
			"barComponent":   {},
			"quoteComponent": {},
			"tradeComponent": {},
		}
		parameters := recursivemedianfilter.DefaultParams()
		if err := unmarshalStrictAllowed(b, parameters, allowedKeys); err != nil {
			return nil, err
		}

		return recursivemedianfilter.NewRecursiveMedianFilterParams(parameters)

	case core.MedianAverageAdaptiveFilter:
		if isEmptyObject(b) {
			return medianaverageadaptivefilter.NewMedianAverageAdaptiveFilterDefault()
		}

		allowedKeys := map[string]struct{}{
			"threshold":      {},
			"barComponent":   {},
			"quoteComponent": {},
			"tradeComponent": {},
		}
		parameters := medianaverageadaptivefilter.DefaultParams()
		if err := unmarshalStrictAllowed(b, parameters, allowedKeys); err != nil {
			return nil, err
		}

		return medianaverageadaptivefilter.NewMedianAverageAdaptiveFilterParams(parameters)

	case core.AutoTuneFilter:
		if isEmptyObject(b) {
			return autotunefilter.NewAutoTuneFilterDefault()
		}

		allowedKeys := map[string]struct{}{
			"window":         {},
			"bandwidth":      {},
			"barComponent":   {},
			"quoteComponent": {},
			"tradeComponent": {},
		}
		parameters := autotunefilter.DefaultParams()
		if err := unmarshalStrictAllowed(b, parameters, allowedKeys); err != nil {
			return nil, err
		}

		return autotunefilter.NewAutoTuneFilterParams(parameters)

	case core.OneEuroFilter:
		if isEmptyObject(b) {
			return oneeurofilter.NewOneEuroFilterDefault()
		}

		allowedKeys := map[string]struct{}{
			"periodMin":      {},
			"beta":           {},
			"barComponent":   {},
			"quoteComponent": {},
			"tradeComponent": {},
		}
		parameters := oneeurofilter.DefaultParams()
		if err := unmarshalStrictAllowed(b, parameters, allowedKeys); err != nil {
			return nil, err
		}

		return oneeurofilter.NewOneEuroFilterParams(parameters)

	case core.SuperPassbandFilter:
		if isEmptyObject(b) {
			return superpassbandfilter.NewSuperPassbandFilterDefault()
		}

		allowedKeys := map[string]struct{}{
			"period1":        {},
			"period2":        {},
			"rmsWindow":      {},
			"barComponent":   {},
			"quoteComponent": {},
			"tradeComponent": {},
		}
		parameters := superpassbandfilter.DefaultParams()
		if err := unmarshalStrictAllowed(b, parameters, allowedKeys); err != nil {
			return nil, err
		}

		return superpassbandfilter.NewSuperPassbandFilterParams(parameters)

	case core.TruncatedBandpassFilter:
		if isEmptyObject(b) {
			return truncatedbandpassfilter.NewTruncatedBandpassFilterDefault()
		}

		allowedKeys := map[string]struct{}{
			"period":         {},
			"bandwidth":      {},
			"length":         {},
			"barComponent":   {},
			"quoteComponent": {},
			"tradeComponent": {},
		}
		parameters := truncatedbandpassfilter.DefaultParams()
		if err := unmarshalStrictAllowed(b, parameters, allowedKeys); err != nil {
			return nil, err
		}

		return truncatedbandpassfilter.NewTruncatedBandpassFilterParams(parameters)

	case core.JackAndJill:
		if isEmptyObject(b) {
			return jackandjill.NewJackAndJillDefault()
		}

		allowedKeys := map[string]struct{}{
			"period0":        {},
			"rmsLength":      {},
			"barComponent":   {},
			"quoteComponent": {},
			"tradeComponent": {},
		}
		parameters := jackandjill.DefaultParams()
		if err := unmarshalStrictAllowed(b, parameters, allowedKeys); err != nil {
			return nil, err
		}

		return jackandjill.NewJackAndJillParams(parameters)

	case core.QuotientTransform:
		if isEmptyObject(b) {
			return quotienttransform.NewQuotientTransformDefault()
		}

		allowedKeys := map[string]struct{}{
			"lowpassPeriod":  {},
			"k":              {},
			"barComponent":   {},
			"quoteComponent": {},
			"tradeComponent": {},
		}
		parameters := quotienttransform.DefaultParams()
		if err := unmarshalStrictAllowed(b, parameters, allowedKeys); err != nil {
			return nil, err
		}

		return quotienttransform.NewQuotientTransformParams(parameters)

	case core.FourierSeriesAnalysis:
		if isEmptyObject(b) {
			return fourierseriesanalysis.NewFourierSeriesAnalysisDefault()
		}

		allowedKeys := map[string]struct{}{
			"fundamental":    {},
			"barComponent":   {},
			"quoteComponent": {},
			"tradeComponent": {},
		}
		parameters := fourierseriesanalysis.DefaultParams()
		if err := unmarshalStrictAllowed(b, parameters, allowedKeys); err != nil {
			return nil, err
		}

		return fourierseriesanalysis.NewFourierSeriesAnalysisParams(parameters)

	case core.AmDetector:
		parameters := amdetector.DefaultParams()
		allowedKeys := map[string]struct{}{"envelopeLength": {}, "averageLength": {}, "inputMode": {}}
		if err := unmarshalStrictAllowed(b, parameters, allowedKeys); err != nil {
			return nil, err
		}
		return amdetector.NewAmDetector(parameters)

	case core.FmDemodulator:
		parameters := fmdemodulator.DefaultParams()
		allowedKeys := map[string]struct{}{"period": {}, "inputMode": {}}
		if err := unmarshalStrictAllowed(b, parameters, allowedKeys); err != nil {
			return nil, err
		}
		return fmdemodulator.NewFmDemodulator(parameters)

	case core.ReversionIndex:
		if isEmptyObject(b) {
			return reversionindex.NewReversionIndexDefault()
		}

		allowedKeys := map[string]struct{}{
			"length":         {},
			"smoothPeriod":   {},
			"triggerPeriod":  {},
			"barComponent":   {},
			"quoteComponent": {},
			"tradeComponent": {},
		}
		parameters := reversionindex.DefaultParams()
		if err := unmarshalStrictAllowed(b, parameters, allowedKeys); err != nil {
			return nil, err
		}

		return reversionindex.NewReversionIndexParams(parameters)

	case core.RelativeVigorIndex:
		parameters := relativevigorindex.DefaultParams()
		allowedKeys := map[string]struct{}{"length": {}, "triggerMode": {}}
		if err := unmarshalStrictAllowed(b, parameters, allowedKeys); err != nil {
			return nil, err
		}
		return relativevigorindex.NewRelativeVigorIndex(parameters)

	case core.ContinuationIndex:
		parameters := continuationindex.DefaultParams()
		allowed := map[string]struct{}{
			"gamma": {}, "order": {}, "length": {},
			"barComponent": {}, "quoteComponent": {}, "tradeComponent": {},
		}
		if err := unmarshalStrictAllowed(b, parameters, allowed); err != nil {
			return nil, err
		}
		return continuationindex.NewContinuationIndex(parameters)

	case core.EvenBetterSinewave:
		parameters := evenbettersinewave.DefaultParams()
		allowed := map[string]struct{}{
			"duration": {}, "smoothingPeriod": {},
			"barComponent": {}, "quoteComponent": {}, "tradeComponent": {},
		}
		if err := unmarshalStrictAllowed(b, parameters, allowed); err != nil {
			return nil, err
		}
		return evenbettersinewave.NewEvenBetterSinewave(parameters)

	case core.HilbertTransformerIndicator:
		parameters := hilberttransformerindicator.DefaultParams()
		allowed := map[string]struct{}{
			"highpassPeriod": {}, "smoothingPeriod": {}, "quadraturePeriod": {}, "smoothImaginary": {},
			"barComponent": {}, "quoteComponent": {}, "tradeComponent": {},
		}
		if err := unmarshalStrictAllowed(b, parameters, allowed); err != nil {
			return nil, err
		}
		return hilberttransformerindicator.NewHilbertTransformerIndicator(parameters)

	case core.MesaStochastic:
		parameters := mesastochastic.DefaultParams()
		allowed := map[string]struct{}{
			"length": {}, "shortestCyclePeriod": {}, "longestCyclePeriod": {},
			"barComponent": {}, "quoteComponent": {}, "tradeComponent": {},
		}
		if err := unmarshalStrictAllowed(b, parameters, allowed); err != nil {
			return nil, err
		}
		return mesastochastic.NewMesaStochastic(parameters)

	case core.SwissArmyKnife:
		parameters := swissarmyknife.DefaultParams()
		allowed := map[string]struct{}{
			"filterType": {}, "n": {}, "period": {}, "delta": {},
			"barComponent": {}, "quoteComponent": {}, "tradeComponent": {},
		}
		if err := unmarshalStrictAllowed(b, parameters, allowed); err != nil {
			return nil, err
		}
		return swissarmyknife.NewSwissArmyKnife(parameters)

	case core.FisherAdaptiveRelativeStrengthIndex:
		parameters := fisheradaptiverelativestrengthindex.DefaultParams()
		allowed := map[string]struct{}{
			"minPeriod": {}, "maxPeriod": {}, "averagingLength": {}, "highpassPeriod": {}, "smoothingPeriod": {},
			"barComponent": {}, "quoteComponent": {}, "tradeComponent": {},
		}
		if err := unmarshalStrictAllowed(b, parameters, allowed); err != nil {
			return nil, err
		}
		return fisheradaptiverelativestrengthindex.NewFisherAdaptiveRelativeStrengthIndex(parameters)

	case core.FisherDeviationScaledOscillator:
		parameters := fisherdeviationscaledoscillator.DefaultParams()
		allowed := map[string]struct{}{
			"period": {}, "barComponent": {}, "quoteComponent": {}, "tradeComponent": {},
		}
		if err := unmarshalStrictAllowed(b, parameters, allowed); err != nil {
			return nil, err
		}
		return fisherdeviationscaledoscillator.NewFisherDeviationScaledOscillator(parameters)

	case core.InverseFisherAdaptiveStochastic:
		parameters := inversefisheradaptivestochastic.DefaultParams()
		allowed := map[string]struct{}{
			"minPeriod": {}, "maxPeriod": {}, "averagingLength": {}, "highpassPeriod": {}, "smoothingPeriod": {},
			"barComponent": {}, "quoteComponent": {}, "tradeComponent": {},
		}
		if err := unmarshalStrictAllowed(b, parameters, allowed); err != nil {
			return nil, err
		}
		return inversefisheradaptivestochastic.NewInverseFisherAdaptiveStochastic(parameters)

	case core.InverseFisherCyberCycle:
		parameters := inversefishercybercycle.DefaultParams()
		allowed := map[string]struct{}{"alpha": {}, "barComponent": {}, "quoteComponent": {}, "tradeComponent": {}}
		if err := unmarshalStrictAllowed(b, parameters, allowed); err != nil {
			return nil, err
		}
		return inversefishercybercycle.NewInverseFisherCyberCycle(parameters)

	case core.DirectionalMovementHann:
		parameters := directionalmovementhann.DefaultParams()
		if err := unmarshalStrictAllowed(b, parameters, map[string]struct{}{"length": {}}); err != nil {
			return nil, err
		}
		return directionalmovementhann.NewDirectionalMovementHann(parameters)

	case core.RsiHann:
		parameters := rsihann.DefaultParams()
		allowed := map[string]struct{}{
			"length": {}, "barComponent": {}, "quoteComponent": {}, "tradeComponent": {},
		}
		if err := unmarshalStrictAllowed(b, parameters, allowed); err != nil {
			return nil, err
		}
		return rsihann.NewRsiHann(parameters)

	case core.RsiNet:
		parameters := rsinet.DefaultParams()
		allowed := map[string]struct{}{
			"rsiLength": {}, "netLength": {}, "barComponent": {}, "quoteComponent": {}, "tradeComponent": {},
		}
		if err := unmarshalStrictAllowed(b, parameters, allowed); err != nil {
			return nil, err
		}
		return rsinet.NewRsiNet(parameters)

	case core.RocketRsi:
		parameters := rocketrsi.DefaultParams()
		allowed := map[string]struct{}{
			"smoothLength": {}, "rsiLength": {}, "barComponent": {}, "quoteComponent": {}, "tradeComponent": {},
		}
		if err := unmarshalStrictAllowed(b, parameters, allowed); err != nil {
			return nil, err
		}
		return rocketrsi.NewRocketRsi(parameters)

	case core.MyRsi:
		parameters := myrsi.DefaultParams()
		allowed := map[string]struct{}{
			"smoothLength": {}, "rsiLength": {}, "barComponent": {}, "quoteComponent": {}, "tradeComponent": {},
		}
		if err := unmarshalStrictAllowed(b, parameters, allowed); err != nil {
			return nil, err
		}
		return myrsi.NewMyRsi(parameters)

	case core.ModifiedRelativeStrengthIndex:
		parameters := modifiedrelativestrengthindex.DefaultParams()
		allowed := map[string]struct{}{
			"length": {}, "highpassPeriod": {}, "smoothingPeriod": {}, "barComponent": {}, "quoteComponent": {}, "tradeComponent": {},
		}
		if err := unmarshalStrictAllowed(b, parameters, allowed); err != nil {
			return nil, err
		}
		return modifiedrelativestrengthindex.NewModifiedRelativeStrengthIndex(parameters)

	case core.AdaptiveRelativeStrengthIndex:
		parameters := adaptiverelativestrengthindex.DefaultParams()
		allowed := map[string]struct{}{
			"minPeriod": {}, "maxPeriod": {}, "averagingLength": {}, "highpassPeriod": {}, "smoothingPeriod": {},
			"barComponent": {}, "quoteComponent": {}, "tradeComponent": {},
		}
		if err := unmarshalStrictAllowed(b, parameters, allowed); err != nil {
			return nil, err
		}
		return adaptiverelativestrengthindex.NewAdaptiveRelativeStrengthIndex(parameters)

	case core.AdaptiveSuperSmoother:
		parameters := adaptivesupersmoother.DefaultParams()
		allowed := map[string]struct{}{
			"period0": {}, "rmsLength": {}, "barComponent": {}, "quoteComponent": {}, "tradeComponent": {},
		}
		if err := unmarshalStrictAllowed(b, parameters, allowed); err != nil {
			return nil, err
		}

		return adaptivesupersmoother.NewAdaptiveSuperSmoother(parameters)

	case core.AdaptiveStochastic:
		parameters := adaptivestochastic.DefaultParams()
		allowed := map[string]struct{}{
			"minPeriod": {}, "maxPeriod": {}, "averagingLength": {}, "highpassPeriod": {}, "smoothingPeriod": {},
			"barComponent": {}, "quoteComponent": {}, "tradeComponent": {},
		}
		if err := unmarshalStrictAllowed(b, parameters, allowed); err != nil {
			return nil, err
		}
		return adaptivestochastic.NewAdaptiveStochastic(parameters)

	case core.AdaptiveBandPassIndicator:
		parameters := adaptivebandpassindicator.DefaultParams()
		allowed := map[string]struct{}{
			"minPeriod": {}, "maxPeriod": {}, "averagingLength": {}, "highpassPeriod": {}, "smoothingPeriod": {}, "bandwidth": {},
			"barComponent": {}, "quoteComponent": {}, "tradeComponent": {},
		}
		if err := unmarshalStrictAllowed(b, parameters, allowed); err != nil {
			return nil, err
		}
		return adaptivebandpassindicator.NewAdaptiveBandPassIndicator(parameters)

	case core.AdaptiveCommodityChannelIndex:
		parameters := adaptivecommoditychannelindex.DefaultParams()
		allowed := map[string]struct{}{
			"minPeriod": {}, "maxPeriod": {}, "averagingLength": {}, "highpassPeriod": {}, "smoothingPeriod": {},
			"barComponent": {}, "quoteComponent": {}, "tradeComponent": {},
		}
		if err := unmarshalStrictAllowed(b, parameters, allowed); err != nil {
			return nil, err
		}
		return adaptivecommoditychannelindex.NewAdaptiveCommodityChannelIndex(parameters)

	case core.SwamiCommodityChannelIndex:
		parameters := swamicommoditychannelindex.DefaultParams()
		allowed := map[string]struct{}{"minPeriod": {}, "maxPeriod": {}, "alpha": {}}
		if err := unmarshalStrictAllowed(b, parameters, allowed); err != nil {
			return nil, err
		}
		return swamicommoditychannelindex.NewSwamiCommodityChannelIndex(parameters)

	case core.SwamiRelativeStrengthIndex:
		parameters := swamirelativestrengthindex.DefaultParams()
		allowed := map[string]struct{}{
			"minPeriod": {}, "maxPeriod": {}, "variant": {}, "alpha": {}, "contrast": {},
			"shortestCyclePeriod": {}, "longestCyclePeriod": {},
			"barComponent": {}, "quoteComponent": {}, "tradeComponent": {},
		}
		if err := unmarshalStrictAllowed(b, parameters, allowed); err != nil {
			return nil, err
		}
		return swamirelativestrengthindex.NewSwamiRelativeStrengthIndex(parameters)

	case core.SwamiStochastic:
		parameters := swamistochastic.DefaultParams()
		allowed := map[string]struct{}{
			"minPeriod": {}, "maxPeriod": {}, "variant": {}, "rangeAlpha": {}, "outputAlpha": {},
			"shortestCyclePeriod": {}, "longestCyclePeriod": {},
			"barComponent": {}, "quoteComponent": {}, "tradeComponent": {},
		}
		if err := unmarshalStrictAllowed(b, parameters, allowed); err != nil {
			return nil, err
		}
		return swamistochastic.NewSwamiStochastic(parameters)

	case core.SwamiAroon:
		parameters := swamiaroon.DefaultParams()
		allowed := map[string]struct{}{"minPeriod": {}, "maxPeriod": {}}
		if err := unmarshalStrictAllowed(b, parameters, allowed); err != nil {
			return nil, err
		}
		return swamiaroon.NewSwamiAroon(parameters)

	case core.SwamiConvolution:
		parameters := swamiconvolution.DefaultParams()
		allowed := map[string]struct{}{
			"minPeriod": {}, "maxPeriod": {}, "shortestCyclePeriod": {}, "longestCyclePeriod": {},
			"barComponent": {}, "quoteComponent": {}, "tradeComponent": {},
		}
		if err := unmarshalStrictAllowed(b, parameters, allowed); err != nil {
			return nil, err
		}
		return swamiconvolution.NewSwamiConvolution(parameters)

	case core.SwamiMarketMode:
		parameters := swamimarketmode.DefaultParams()
		allowed := map[string]struct{}{
			"minPeriod": {}, "maxPeriod": {}, "delta": {}, "fraction": {}, "peakAverageLength": {},
			"barComponent": {}, "quoteComponent": {}, "tradeComponent": {},
		}
		if err := unmarshalStrictAllowed(b, parameters, allowed); err != nil {
			return nil, err
		}
		return swamimarketmode.NewSwamiMarketMode(parameters)

	case core.SwamiSwingWave:
		parameters := swamiswingwave.DefaultParams()
		allowed := map[string]struct{}{
			"minPeriod": {}, "maxPeriod": {}, "delta": {},
			"barComponent": {}, "quoteComponent": {}, "tradeComponent": {},
		}
		if err := unmarshalStrictAllowed(b, parameters, allowed); err != nil {
			return nil, err
		}
		return swamiswingwave.NewSwamiSwingWave(parameters)

	case core.ReverseEma:
		parameters := reverseema.DefaultParams()
		allowed := map[string]struct{}{"alpha": {}, "barComponent": {}, "quoteComponent": {}, "tradeComponent": {}}
		if err := unmarshalStrictAllowed(b, parameters, allowed); err != nil {
			return nil, err
		}
		return reverseema.NewReverseEma(parameters)

	// ── joseph granville ──────────────────────────────────────────────────

	case core.OnBalanceVolume:
		p := &onbalancevolume.Params{}
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return onbalancevolume.NewOnBalanceVolume(p)

	// ── larry williams ────────────────────────────────────────────────────

	case core.WilliamsPercentR:
		p := &lengthParam{Length: 14}
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return williamspercentr.NewWilliamsPercentR(p.Length), nil

	case core.UltimateOscillator:
		p := ultimateoscillator.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return ultimateoscillator.NewUltimateOscillator(p)

	// ── manfred durschner ────────────────────────────────────────────────────

	// ── lars von thienen ──────────────────────────────────────────────────
	case core.BartelsPeriodicityScore:
		p := bartelsperiodicityscore.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}
		return bartelsperiodicityscore.NewBartelsPeriodicityScore(p)
	case core.CompleteCycleScanner:
		p := completecyclescanner.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}
		return completecyclescanner.NewCompleteCycleScanner(p)
	case core.CompositeCycle:
		p := compositecycle.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}
		return compositecycle.NewCompositeCycle(p)
	case core.CyclePhaseScore:
		p := cyclephasescore.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}
		return cyclephasescore.NewCyclePhaseScore(p)
	case core.CyclePolarity:
		p := cyclepolarity.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}
		return cyclepolarity.NewCyclePolarity(p)
	case core.CycleStrength:
		p := cyclestrength.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}
		return cyclestrength.NewCycleStrength(p)
	case core.CycleSwingMomentum:
		p := cycleswingmomentum.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}
		return cycleswingmomentum.NewCycleSwingMomentum(p)
	case core.CyclicSmoothedRelativeStrengthIndex:
		p := cyclicsmoothedrelativestrengthindex.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}
		return cyclicsmoothedrelativestrengthindex.NewCyclicSmoothedRelativeStrengthIndex(p)
	case core.DetrendedRhythmOscillators:
		p := detrendedrhythmoscillators.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}
		return detrendedrhythmoscillators.NewDetrendedRhythmOscillators(p)
	case core.DominantMarketVibration:
		p := dominantmarketvibration.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}
		return dominantmarketvibration.NewDominantMarketVibration(p)
	case core.DynamicCycleExplorer:
		p := dynamiccycleexplorer.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}
		return dynamiccycleexplorer.NewDynamicCycleExplorer(p)
	case core.GoertzelCycleSpectrum:
		p := goertzelcyclespectrum.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}
		return goertzelcyclespectrum.NewGoertzelCycleSpectrum(p)
	case core.HodrickPrescottSmoothingAndDetrending:
		p := hodrickprescottsmoothinganddetrending.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}
		return hodrickprescottsmoothinganddetrending.NewHodrickPrescottSmoothingAndDetrending(p)
	case core.MetonicRelativeStrengthIndex:
		p := metonicrelativestrengthindex.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}
		return metonicrelativestrengthindex.NewMetonicRelativeStrengthIndex(p)
	case core.MetonicSentimentIndex:
		p := metonicsentimentindex.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}
		return metonicsentimentindex.NewMetonicSentimentIndex(p)
	case core.MetonicWilliamsPercentR:
		p := metonicwilliamspercentr.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}
		return metonicwilliamspercentr.NewMetonicWilliamsPercentR(p)
	case core.PhasingOscillator:
		p := phasingoscillator.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}
		return phasingoscillator.NewPhasingOscillator(p)
	case core.LarsVonThienenZeroLagExponentialMovingAverage:
		p := lvtzerolagexponentialmovingaverage.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}
		return lvtzerolagexponentialmovingaverage.NewLarsVonThienenZeroLagExponentialMovingAverage(p)

	case core.NewMovingAverage:
		p := newmovingaverage.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return newmovingaverage.NewNewMovingAverage(p)

	// ── marc chaikin ─────────────────────────────────────────────────────────

	case core.AdvanceDecline:
		return advancedecline.NewAdvanceDecline(&advancedecline.Params{})

	case core.AdvanceDeclineOscillator:
		p := advancedeclineoscillator.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return advancedeclineoscillator.NewAdvanceDeclineOscillator(p)

	// ── mark jurik ────────────────────────────────────────────────────────

	case core.JurikMovingAverage:
		p := jurikmovingaverage.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return jurikmovingaverage.NewJurikMovingAverage(p)

	case core.JurikRelativeTrendStrengthIndex:
		p := jurikrelativetrendstrengthindex.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return jurikrelativetrendstrengthindex.NewJurikRelativeTrendStrengthIndex(p)

	case core.JurikCompositeFractalBehaviorIndex:
		p := jurikcompositefractalbehaviorindex.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return jurikcompositefractalbehaviorindex.NewJurikCompositeFractalBehaviorIndex(p)

	case core.JurikZeroLagVelocity:
		p := jurikzerolagvelocity.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return jurikzerolagvelocity.NewJurikZeroLagVelocity(p)

	case core.JurikDirectionalMovementIndex:
		p := jurikdirectionalmovementindex.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return jurikdirectionalmovementindex.NewJurikDirectionalMovementIndex(p)

	case core.JurikCommodityChannelIndex:
		p := jurikcommoditychannelindex.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return jurikcommoditychannelindex.NewJurikCommodityChannelIndex(p)

	case core.JurikWaveletSampler:
		p := jurikwaveletsampler.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return jurikwaveletsampler.NewJurikWaveletSampler(p)

	case core.JurikAdaptiveZeroLagVelocity:
		p := jurikadaptivezerolagvelocity.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return jurikadaptivezerolagvelocity.NewJurikAdaptiveZeroLagVelocity(p)

	case core.JurikFractalAdaptiveZeroLagVelocity:
		p := jurikfractaladaptivezerolagvelocity.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return jurikfractaladaptivezerolagvelocity.NewJurikFractalAdaptiveZeroLagVelocity(p)

	case core.JurikAdaptiveRelativeTrendStrengthIndex:
		p := jurikadaptiverelativetrendstrengthindex.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return jurikadaptiverelativetrendstrengthindex.NewJurikAdaptiveRelativeTrendStrengthIndex(p)

	case core.JurikTurningPointOscillator:
		p := jurikturningpointoscillator.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return jurikturningpointoscillator.NewJurikTurningPointOscillator(p)

	// ── patrick mulloy ────────────────────────────────────────────────────

	case core.DoubleExponentialMovingAverage:
		if hasKey(b, "smoothingFactor") {
			p := &doubleexponentialmovingaverage.DoubleExponentialMovingAverageSmoothingFactorParams{}
			if err := unmarshal(b, p); err != nil {
				return nil, err
			}

			return doubleexponentialmovingaverage.NewDoubleExponentialMovingAverageSmoothingFactor(p)
		}

		p := doubleexponentialmovingaverage.DefaultLengthParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return doubleexponentialmovingaverage.NewDoubleExponentialMovingAverageLength(p)

	case core.TripleExponentialMovingAverage:
		if hasKey(b, "smoothingFactor") {
			p := &tripleexponentialmovingaverage.TripleExponentialMovingAverageSmoothingFactorParams{}
			if err := unmarshal(b, p); err != nil {
				return nil, err
			}

			return tripleexponentialmovingaverage.NewTripleExponentialMovingAverageSmoothingFactor(p)
		}

		p := tripleexponentialmovingaverage.DefaultLengthParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return tripleexponentialmovingaverage.NewTripleExponentialMovingAverageLength(p)

	// ── perry kaufman ─────────────────────────────────────────────────────

	case core.KaufmanAdaptiveMovingAverage:
		if hasKey(b, "fastestSmoothingFactor") || hasKey(b, "slowestSmoothingFactor") {
			p := kaufmanadaptivemovingaverage.DefaultSmoothingFactorParams()
			if err := unmarshal(b, p); err != nil {
				return nil, err
			}

			return kaufmanadaptivemovingaverage.NewKaufmanAdaptiveMovingAverageSmoothingFactor(p)
		}

		p := kaufmanadaptivemovingaverage.DefaultLengthParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return kaufmanadaptivemovingaverage.NewKaufmanAdaptiveMovingAverageLength(p)

	// ── tim tillson ───────────────────────────────────────────────────────

	case core.T2ExponentialMovingAverage:
		if hasKey(b, "smoothingFactor") {
			p := t2exponentialmovingaverage.DefaultSmoothingFactorParams()
			if err := unmarshal(b, p); err != nil {
				return nil, err
			}

			return t2exponentialmovingaverage.NewT2ExponentialMovingAverageSmoothingFactor(p)
		}

		p := t2exponentialmovingaverage.DefaultLengthParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return t2exponentialmovingaverage.NewT2ExponentialMovingAverageLength(p)

	case core.T3ExponentialMovingAverage:
		if hasKey(b, "smoothingFactor") {
			p := t3exponentialmovingaverage.DefaultSmoothingFactorParams()
			if err := unmarshal(b, p); err != nil {
				return nil, err
			}

			return t3exponentialmovingaverage.NewT3ExponentialMovingAverageSmoothingFactor(p)
		}

		p := t3exponentialmovingaverage.DefaultLengthParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return t3exponentialmovingaverage.NewT3ExponentialMovingAverageLength(p)

	// ── tushar chande ─────────────────────────────────────────────────────

	case core.ChandeMomentumOscillator:
		p := chandemomentumoscillator.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return chandemomentumoscillator.New(p)

	case core.StochasticRelativeStrengthIndex:
		p := stochasticrelativestrengthindex.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return stochasticrelativestrengthindex.NewStochasticRelativeStrengthIndex(p)

	case core.Aroon:
		p := aroon.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return aroon.NewAroon(p)

	// ── vladimir kravchuk ─────────────────────────────────────────────────

	case core.AdaptiveTrendAndCycleFilter:
		if isEmptyObject(b) {
			return adaptivetrendandcyclefilter.NewAdaptiveTrendAndCycleFilterDefault()
		}

		p := &adaptivetrendandcyclefilter.Params{}
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return adaptivetrendandcyclefilter.NewAdaptiveTrendAndCycleFilterParams(p)

	// ── welles wilder ─────────────────────────────────────────────────────

	case core.TrueRange:
		return truerange.NewTrueRange(), nil

	case core.AverageTrueRange:
		p := &lengthParam{Length: 14}
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return averagetruerange.NewAverageTrueRange(p.Length)

	case core.NormalizedAverageTrueRange:
		p := &lengthParam{Length: 14}
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return normalizedaveragetruerange.NewNormalizedAverageTrueRange(p.Length)

	case core.DirectionalMovementMinus:
		p := &lengthParam{Length: 14}
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return directionalmovementminus.NewDirectionalMovementMinus(p.Length)

	case core.DirectionalMovementPlus:
		p := &lengthParam{Length: 14}
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return directionalmovementplus.NewDirectionalMovementPlus(p.Length)

	case core.DirectionalIndicatorMinus:
		p := &lengthParam{Length: 14}
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return directionalindicatorminus.NewDirectionalIndicatorMinus(p.Length)

	case core.DirectionalIndicatorPlus:
		p := &lengthParam{Length: 14}
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return directionalindicatorplus.NewDirectionalIndicatorPlus(p.Length)

	case core.DirectionalMovementIndex:
		p := &lengthParam{Length: 14}
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return directionalmovementindex.NewDirectionalMovementIndex(p.Length)

	case core.AverageDirectionalMovementIndex:
		p := &lengthParam{Length: 14}
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return averagedirectionalmovementindex.NewAverageDirectionalMovementIndex(p.Length)

	case core.AverageDirectionalMovementIndexRating:
		p := &lengthParam{Length: 14}
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return averagedirectionalmovementindexrating.NewAverageDirectionalMovementIndexRating(p.Length)

	case core.RelativeStrengthIndex:
		p := relativestrengthindex.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return relativestrengthindex.NewRelativeStrengthIndex(p)

	case core.ParabolicStopAndReverse:
		p := parabolicstopandreverse.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return parabolicstopandreverse.NewParabolicStopAndReverse(p)

	// ── custom ──────────────────────────────────────────────────────────────

	case core.GoertzelSpectrum:
		if isEmptyObject(b) {
			return goertzelspectrum.NewGoertzelSpectrumDefault()
		}

		p := &goertzelspectrum.Params{}
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return goertzelspectrum.NewGoertzelSpectrumParams(p)

	case core.MaximumEntropySpectrum:
		if isEmptyObject(b) {
			return maximumentropyspectrum.NewMaximumEntropySpectrumDefault()
		}

		p := &maximumentropyspectrum.Params{}
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return maximumentropyspectrum.NewMaximumEntropySpectrumParams(p)

	// ── jean-philippe poton ───────────────────────────────────────────────

	case core.FractalDimensionIndex:
		p := fractaldimensionindex.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return fractaldimensionindex.NewFractalDimensionIndex(p)

	case core.FractalGraphDimensionIndex:
		p := fractalgraphdimensionindex.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return fractalgraphdimensionindex.NewFractalGraphDimensionIndex(p)

	case core.FractalAdaptiveSimpleMovingAverage:
		p := fractaladaptivesimplemovingaverage.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return fractaladaptivesimplemovingaverage.NewFractalAdaptiveSimpleMovingAverage(p)

	case core.FractalAdaptiveSimpleMovingAverage2:
		p := fractaladaptivesimplemovingaverage2.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return fractaladaptivesimplemovingaverage2.NewFractalAdaptiveSimpleMovingAverage2(p)

	case core.RescaledFractalAdaptiveSimpleMovingAverage:
		p := rescaledfractaladaptivesimplemovingaverage.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return rescaledfractaladaptivesimplemovingaverage.NewRescaledFractalAdaptiveSimpleMovingAverage(p)

	case core.FractalBands:
		p := fractalbands.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return fractalbands.NewFractalBands(p)

	case core.FractalBandsHybrideAdaptive:
		p := fractalbandshybrideadaptive.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return fractalbandshybrideadaptive.NewFractalBandsHybrideAdaptive(p)

	case core.FractionalBands:
		p := fractionalbands.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return fractionalbands.NewFractionalBands(p)

	case core.HurstDifference:
		p := hurstdifference.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return hurstdifference.NewHurstDifference(p)

	// ── doug schaff ───────────────────────────────────────────────────────

	case core.SchaffTrendCycle:
		p := schafftrendcycle.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return schafftrendcycle.NewSchaffTrendCycle(p)

	// ── don mak ───────────────────────────────────────────────────────────

	case core.AdaptiveExponentialMovingAverage:
		p := adaptiveexponentialmovingaverage.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return adaptiveexponentialmovingaverage.NewAdaptiveExponentialMovingAverage(p)

	case core.InstantaneousSineWavePeriod:
		p := instantaneoussinewaveperiod.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return instantaneoussinewaveperiod.NewInstantaneousSineWavePeriod(p)

	case core.PolynomialFitDerivative:
		p := polynomialfitderivative.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return polynomialfitderivative.NewPolynomialFitDerivative(p)

	case core.MexicanHatWavelet:
		p := mexicanhatwavelet.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return mexicanhatwavelet.NewMexicanHatWavelet(p)

	case core.SincWaveletBandpass:
		p := sincwaveletbandpass.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return sincwaveletbandpass.NewSincWaveletBandpass(p)

	case core.ModifiedExponentialMovingAverage:
		p := modifiedexponentialmovingaverage.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return modifiedexponentialmovingaverage.NewModifiedExponentialMovingAverage(p)

	case core.VelocityCorrectedExponentialMovingAverage:
		p := velocitycorrectedexponentialmovingaverage.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return velocitycorrectedexponentialmovingaverage.NewVelocityCorrectedExponentialMovingAverage(p)

	case core.PolynomialForecast:
		p := polynomialforecast.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return polynomialforecast.NewPolynomialForecast(p)

	case core.ParabolicVertex:
		p := parabolicvertex.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return parabolicvertex.NewParabolicVertex(p)

	case core.CubicVertex:
		p := cubicvertex.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return cubicvertex.NewCubicVertex(p)

	case core.QuantumPriceLevels:
		p := quantumpricelevels.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return quantumpricelevels.NewQuantumPriceLevels(p)

	case core.MovingMiniMax:
		p := movingminimax.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return movingminimax.NewMovingMiniMax(p)

	// ── william blau ───────────────────────────────────────────────────────

	case core.TrueStrengthIndex:
		p := truestrengthindex.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return truestrengthindex.NewTrueStrengthIndex(p)

	case core.ErgodicOscillator:
		p := ergodicoscillator.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return ergodicoscillator.NewErgodicOscillator(p)

	case core.MeanDeviationIndex:
		p := meandeviationindex.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return meandeviationindex.NewMeanDeviationIndex(p)

	case core.MacdIndex:
		p := macdindex.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return macdindex.NewMacdIndex(p)

	case core.DoubleSmoothedMomenta:
		p := doublesmoothedmomenta.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return doublesmoothedmomenta.NewDoubleSmoothedMomenta(p)

	case core.CandlestickMomentumIndex:
		p := candlestickmomentumindex.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return candlestickmomentumindex.NewCandlestickMomentumIndex(p)

	case core.CandlestickStrengthIndex:
		p := candlestickstrengthindex.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return candlestickstrengthindex.NewCandlestickStrengthIndex(p)

	case core.StochasticMomentumIndex:
		p := stochasticmomentumindex.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return stochasticmomentumindex.NewStochasticMomentumIndex(p)

	case core.DoubleSmoothedStochastic:
		p := doublesmoothedstochastic.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return doublesmoothedstochastic.NewDoubleSmoothedStochastic(p)

	case core.DirectionalTrendIndex:
		p := directionaltrendindex.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return directionaltrendindex.NewDirectionalTrendIndex(p)

	case core.TickVolumeIndicator:
		p := tickvolumeindicator.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return tickvolumeindicator.NewTickVolumeIndicator(p)

	case core.SlopeDivergenceTsiFilter:
		p := slopedivergencetsifilter.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return slopedivergencetsifilter.NewSlopeDivergenceTsiFilter(p)

	case core.AdxTypeFilter:
		p := adxtypefilter.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return adxtypefilter.NewAdxTypeFilter(p)

	case core.NonambiguousTrendFilter:
		p := nonambiguoustrendfilter.DefaultParams()
		if err := unmarshal(b, p); err != nil {
			return nil, err
		}

		return nonambiguoustrendfilter.NewNonambiguousTrendFilter(p)

	// ── Lars von Thienen research ──
	default:
		return nil, fmt.Errorf("unsupported indicator: %s", identifier)
	}
}

// isEmptyObject returns true if data is "{}" (with optional whitespace).
func isEmptyObject(data []byte) bool {
	var m map[string]json.RawMessage
	if err := json.Unmarshal(data, &m); err != nil {
		return false
	}

	return len(m) == 0
}
