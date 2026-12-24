//nolint:testpackage
package core

import (
	"testing"
)

func TestIdentifierString(t *testing.T) {
	t.Parallel()

	tests := []struct {
		i    Identifier
		text string
	}{
		// ── common ────────────────────────────────────────────────────────────
		{AbsolutePriceOscillator, absolutePriceOscillator},
		{ExponentialMovingAverage, exponentialMovingAverage},
		{LinearRegression, linearRegression},
		{Momentum, momentum},
		{PearsonsCorrelationCoefficient, pearsonsCorrelationCoefficient},
		{RateOfChange, rateOfChange},
		{RateOfChangePercent, rateOfChangePercent},
		{RateOfChangeRatio, rateOfChangeRatio},
		{SimpleMovingAverage, simpleMovingAverage},
		{StandardDeviation, standardDeviation},
		{TriangularMovingAverage, triangularMovingAverage},
		{Variance, variance},
		{WeightedMovingAverage, weightedMovingAverage},
		// ── arnaud legoux ──────────────────────────────────────────────────────
		{ArnaudLegouxMovingAverage, arnaudLegouxMovingAverage},
		// ── donald lambert ─────────────────────────────────────────────────────
		{CommodityChannelIndex, commodityChannelIndex},
		// ── gene quong ─────────────────────────────────────────────────────────
		{MoneyFlowIndex, moneyFlowIndex},
		// ── george lane ────────────────────────────────────────────────────────
		{Stochastic, stochastic},
		// ── gerald appel ───────────────────────────────────────────────────────
		{MovingAverageConvergenceDivergence, movingAverageConvergenceDivergence},
		{PercentagePriceOscillator, percentagePriceOscillator},
		// ── igor livshin ───────────────────────────────────────────────────────
		{BalanceOfPower, balanceOfPower},
		// ── jack hutson ────────────────────────────────────────────────────────
		{TripleExponentialMovingAverageOscillator, tripleExponentialMovingAverageOscillator},
		// ── john bollinger ─────────────────────────────────────────────────────
		{BollingerBands, bollingerBands},
		{BollingerBandsTrend, bollingerBandsTrend},
		// ── john ehlers ────────────────────────────────────────────────────────
		{AutoCorrelationIndicator, autoCorrelationIndicator},
		{AutoCorrelationPeriodogram, autoCorrelationPeriodogram},
		{CenterOfGravityOscillator, centerOfGravityOscillator},
		{CombBandPassSpectrum, combBandPassSpectrum},
		{CoronaSignalToNoiseRatio, coronaSignalToNoiseRatio},
		{CoronaSpectrum, coronaSpectrum},
		{CoronaSwingPosition, coronaSwingPosition},
		{CoronaTrendVigor, coronaTrendVigor},
		{CyberCycle, cyberCycle},
		{DiscreteFourierTransformSpectrum, discreteFourierTransformSpectrum},
		{DominantCycle, dominantCycle},
		{FractalAdaptiveMovingAverage, fractalAdaptiveMovingAverage},
		{HilbertTransformerInstantaneousTrendLine, hilbertTransformerInstantaneousTrendLine},
		{InstantaneousTrendLine, instantaneousTrendLine},
		{MesaAdaptiveMovingAverage, mesaAdaptiveMovingAverage},
		{RoofingFilter, roofingFilter},
		{SineWave, sineWave},
		{SuperSmoother, superSmoother},
		{TrendCycleMode, trendCycleMode},
		{ZeroLagErrorCorrectingExponentialMovingAverage, zeroLagErrorCorrectingExponentialMovingAverage},
		{ZeroLagExponentialMovingAverage, zeroLagExponentialMovingAverage},
		{TransformedDiscreteFourierTransformSpectrum, transformedDiscreteFourierTransformSpectrum},
		{AutoCorrelationHeatmap, autoCorrelationHeatmap},
		{RoofedAutoCorrelationHeatmap, roofedAutoCorrelationHeatmap},
		{FilterBankSpectrum, filterBankSpectrum},
		{GriffithsSpectrum, griffithsSpectrum},
		{GriffithsDominantCycle, griffithsDominantCycle},
		{GriffithsPredictor, griffithsPredictor},
		{BandPassIndicator, bandPassIndicator},
		{Decycler, decycler},
		{DecyclerOscillator, decyclerOscillator},
		{HurstCoefficient, hurstCoefficient},
		{EmpiricalModeDecomposition, empiricalModeDecomposition},
		{DeviationScaledMovingAverage, deviationScaledMovingAverage},
		{DeviationScaledOscillator, deviationScaledOscillator},
		{UltimateSmoother, ultimateSmoother},
		{UltimateOscillatorEhlers, ultimateOscillatorEhlers},
		{UltimateBands, ultimateBands},
		{UltimateChannel, ultimateChannel},
		{UltimateStrengthIndex, ultimateStrengthIndex},
		{UniversalOscillator, universalOscillator},
		{SyntheticOscillator, syntheticOscillator},
		{ElegantOscillator, elegantOscillator},
		{CyberneticOscillator, cyberneticOscillator},
		{Reflex, reflex},
		{Trendflex, trendflex},
		{ProjectedMovingAverage, projectedMovingAverage},
		{LaguerreFilter, laguerreFilter},
		{LaguerreOscillator, laguerreOscillator},
		{MovingAverageDifference, movingAverageDifference},
		{MovingAverageDifferenceHann, movingAverageDifferenceHann},
		{AutoCorrelationReversals, autoCorrelationReversals},
		{CorrelationAngle, correlationAngle},
		{CorrelationTrend, correlationTrend},
		{VossPredictiveFilter, vossPredictiveFilter},
		{RecursiveMedianFilter, recursiveMedianFilter},
		{MedianAverageAdaptiveFilter, medianAverageAdaptiveFilter},
		{AutoTuneFilter, autoTuneFilter},
		{OneEuroFilter, oneEuroFilter},
		{SuperPassbandFilter, superPassbandFilter},
		{TruncatedBandpassFilter, truncatedBandpassFilter},
		{JackAndJill, jackAndJill},
		{QuotientTransform, quotientTransform},
		{FourierSeriesAnalysis, fourierSeriesAnalysis},
		{AmDetector, amDetector},
		{FmDemodulator, fmDemodulator},
		{ReversionIndex, reversionIndex},
		{RelativeVigorIndex, relativeVigorIndex},
		{ContinuationIndex, continuationIndex},
		{EvenBetterSinewave, evenBetterSinewave},
		{HilbertTransformerIndicator, hilbertTransformerIndicator},
		{MesaStochastic, mesaStochastic},
		{SwissArmyKnife, swissArmyKnife},
		{FisherAdaptiveRelativeStrengthIndex, fisherAdaptiveRelativeStrengthIndex},
		{FisherDeviationScaledOscillator, fisherDeviationScaledOscillator},
		{InverseFisherAdaptiveStochastic, inverseFisherAdaptiveStochastic},
		{InverseFisherCyberCycle, inverseFisherCyberCycle},
		{DirectionalMovementHann, directionalMovementHann},
		{RsiHann, rsiHann},
		{RsiNet, rsiNet},
		{RocketRsi, rocketRsi},
		{MyRsi, myRsi},
		{ModifiedRelativeStrengthIndex, modifiedRelativeStrengthIndex},
		{AdaptiveRelativeStrengthIndex, adaptiveRelativeStrengthIndex},
		{AdaptiveSuperSmoother, adaptiveSuperSmoother},
		{AdaptiveStochastic, adaptiveStochastic},
		{AdaptiveBandPassIndicator, adaptiveBandPassIndicator},
		{AdaptiveCommodityChannelIndex, adaptiveCommodityChannelIndex},
		{SwamiCommodityChannelIndex, swamiCommodityChannelIndex},
		{SwamiRelativeStrengthIndex, swamiRelativeStrengthIndex},
		{SwamiStochastic, swamiStochastic},
		{SwamiAroon, swamiAroon},
		{SwamiConvolution, swamiConvolution},
		{SwamiMarketMode, swamiMarketMode},
		{SwamiSwingWave, swamiSwingWave},
		{ReverseEma, reverseEma},
		// ── joseph granville ───────────────────────────────────────────────────
		{OnBalanceVolume, onBalanceVolume},
		// ── larry williams ─────────────────────────────────────────────────────
		{UltimateOscillator, ultimateOscillator},
		{WilliamsPercentR, williamsPercentR},
		// ── lars von thienen ──────────────────────────────────────────────────
		{BartelsPeriodicityScore, bartelsPeriodicityScore},
		{CompleteCycleScanner, completeCycleScanner},
		{CompositeCycle, compositeCycle},
		{CyclePhaseScore, cyclePhaseScore},
		{CyclePolarity, cyclePolarity},
		{CycleStrength, cycleStrength},
		{CycleSwingMomentum, cycleSwingMomentum},
		{CyclicSmoothedRelativeStrengthIndex, cyclicSmoothedRelativeStrengthIndex},
		{DetrendedRhythmOscillators, detrendedRhythmOscillators},
		{DominantMarketVibration, dominantMarketVibration},
		{DynamicCycleExplorer, dynamicCycleExplorer},
		{GoertzelCycleSpectrum, goertzelCycleSpectrum},
		{HodrickPrescottSmoothingAndDetrending, hodrickPrescottSmoothingAndDetrending},
		{MetonicRelativeStrengthIndex, metonicRelativeStrengthIndex},
		{MetonicSentimentIndex, metonicSentimentIndex},
		{MetonicWilliamsPercentR, metonicWilliamsPercentR},
		{PhasingOscillator, phasingOscillator},
		{LarsVonThienenZeroLagExponentialMovingAverage, larsVonThienenZeroLagExponentialMovingAverage},
		// ── manfred durschner ──────────────────────────────────────────────────
		{NewMovingAverage, newMovingAverage},
		// ── marc chaikin ───────────────────────────────────────────────────────
		{AdvanceDecline, advanceDecline},
		{AdvanceDeclineOscillator, advanceDeclineOscillator},
		// ── mark jurik ─────────────────────────────────────────────────────────
		{JurikAdaptiveRelativeTrendStrengthIndex, jurikAdaptiveRelativeTrendStrengthIndex},
		{JurikAdaptiveZeroLagVelocity, jurikAdaptiveZeroLagVelocity},
		{JurikCommodityChannelIndex, jurikCommodityChannelIndex},
		{JurikCompositeFractalBehaviorIndex, jurikCompositeFractalBehaviorIndex},
		{JurikDirectionalMovementIndex, jurikDirectionalMovementIndex},
		{JurikFractalAdaptiveZeroLagVelocity, jurikFractalAdaptiveZeroLagVelocity},
		{JurikMovingAverage, jurikMovingAverage},
		{JurikRelativeTrendStrengthIndex, jurikRelativeTrendStrengthIndex},
		{JurikTurningPointOscillator, jurikTurningPointOscillator},
		{JurikWaveletSampler, jurikWaveletSampler},
		{JurikZeroLagVelocity, jurikZeroLagVelocity},
		// ── patrick mulloy ─────────────────────────────────────────────────────
		{DoubleExponentialMovingAverage, doubleExponentialMovingAverage},
		{TripleExponentialMovingAverage, tripleExponentialMovingAverage},
		// ── perry kaufman ──────────────────────────────────────────────────────
		{KaufmanAdaptiveMovingAverage, kaufmanAdaptiveMovingAverage},
		// ── tim tillson ────────────────────────────────────────────────────────
		{T2ExponentialMovingAverage, t2ExponentialMovingAverage},
		{T3ExponentialMovingAverage, t3ExponentialMovingAverage},
		// ── tushar chande ──────────────────────────────────────────────────────
		{Aroon, aroon},
		{ChandeMomentumOscillator, chandeMomentumOscillator},
		{StochasticRelativeStrengthIndex, stochasticRelativeStrengthIndex},
		// ── vladimir kravchuk ──────────────────────────────────────────────────
		{AdaptiveTrendAndCycleFilter, adaptiveTrendAndCycleFilter},
		// ── welles wilder ──────────────────────────────────────────────────────
		{AverageDirectionalMovementIndex, averageDirectionalMovementIndex},
		{AverageDirectionalMovementIndexRating, averageDirectionalMovementIndexRating},
		{AverageTrueRange, averageTrueRange},
		{DirectionalIndicatorMinus, directionalIndicatorMinus},
		{DirectionalIndicatorPlus, directionalIndicatorPlus},
		{DirectionalMovementIndex, directionalMovementIndex},
		{DirectionalMovementMinus, directionalMovementMinus},
		{DirectionalMovementPlus, directionalMovementPlus},
		{NormalizedAverageTrueRange, normalizedAverageTrueRange},
		{ParabolicStopAndReverse, parabolicStopAndReverse},
		{RelativeStrengthIndex, relativeStrengthIndex},
		{TrueRange, trueRange},
		// ── custom ────────────────────────────────────────────────────────────
		{GoertzelSpectrum, goertzelSpectrum},
		{MaximumEntropySpectrum, maximumEntropySpectrum},
		// ── doug schaff ───────────────────────────────────────────────────────
		{SchaffTrendCycle, schaffTrendCycle},
		// ── don mak ───────────────────────────────────────────────────────────
		{AdaptiveExponentialMovingAverage, adaptiveExponentialMovingAverage},
		{InstantaneousSineWavePeriod, instantaneousSineWavePeriod},
		{PolynomialFitDerivative, polynomialFitDerivative},
		{MexicanHatWavelet, mexicanHatWavelet},
		{SincWaveletBandpass, sincWaveletBandpass},
		{ModifiedExponentialMovingAverage, modifiedExponentialMovingAverage},
		{VelocityCorrectedExponentialMovingAverage, velocityCorrectedExponentialMovingAverage},
		{PolynomialForecast, polynomialForecast},
		{ParabolicVertex, parabolicVertex},
		{CubicVertex, cubicVertex},
		{QuantumPriceLevels, quantumPriceLevels},
		{MovingMiniMax, movingMiniMax},
		{TrueStrengthIndex, trueStrengthIndex},
		{ErgodicOscillator, ergodicOscillator},
		{MeanDeviationIndex, meanDeviationIndex},
		{MacdIndex, macdIndex},
		{DoubleSmoothedMomenta, doubleSmoothedMomenta},
		{CandlestickMomentumIndex, candlestickMomentumIndex},
		{CandlestickStrengthIndex, candlestickStrengthIndex},
		{StochasticMomentumIndex, stochasticMomentumIndex},
		{DoubleSmoothedStochastic, doubleSmoothedStochastic},
		{DirectionalTrendIndex, directionalTrendIndex},
		{TickVolumeIndicator, tickVolumeIndicator},
		{SlopeDivergenceTsiFilter, slopeDivergenceTsiFilter},
		{AdxTypeFilter, adxTypeFilter},
		{NonambiguousTrendFilter, nonambiguousTrendFilter},
		// ── boundary ──────────────────────────────────────────────────────────
		{last, unknown},
		{Identifier(0), unknown},
		{Identifier(9999), unknown},
		{Identifier(-9999), unknown},
	}

	for _, tt := range tests {
		exp := tt.text
		act := tt.i.String()

		if exp != act {
			t.Errorf("'%v'.String(): expected '%v', actual '%v'", tt.i, exp, act)
		}
	}
}

func TestIdentifierIsKnown(t *testing.T) {
	t.Parallel()

	tests := []struct {
		i       Identifier
		boolean bool
	}{
		// ── common ────────────────────────────────────────────────────────────
		{AbsolutePriceOscillator, false},
		{ExponentialMovingAverage, true},
		{LinearRegression, true},
		{Momentum, true},
		{PearsonsCorrelationCoefficient, true},
		{RateOfChange, true},
		{RateOfChangePercent, true},
		{RateOfChangeRatio, true},
		{SimpleMovingAverage, true},
		{StandardDeviation, true},
		{TriangularMovingAverage, true},
		{Variance, true},
		{WeightedMovingAverage, true},
		// ── arnaud legoux ──────────────────────────────────────────────────────
		{ArnaudLegouxMovingAverage, true},
		// ── donald lambert ─────────────────────────────────────────────────────
		{CommodityChannelIndex, true},
		// ── gene quong ─────────────────────────────────────────────────────────
		{MoneyFlowIndex, true},
		// ── george lane ────────────────────────────────────────────────────────
		{Stochastic, true},
		// ── gerald appel ───────────────────────────────────────────────────────
		{MovingAverageConvergenceDivergence, true},
		{PercentagePriceOscillator, true},
		// ── igor livshin ───────────────────────────────────────────────────────
		{BalanceOfPower, true},
		// ── jack hutson ────────────────────────────────────────────────────────
		{TripleExponentialMovingAverageOscillator, true},
		// ── john bollinger ─────────────────────────────────────────────────────
		{BollingerBands, true},
		{BollingerBandsTrend, true},
		// ── john ehlers ────────────────────────────────────────────────────────
		{AutoCorrelationIndicator, true},
		{AutoCorrelationPeriodogram, true},
		{CenterOfGravityOscillator, true},
		{CombBandPassSpectrum, true},
		{CoronaSignalToNoiseRatio, true},
		{CoronaSpectrum, true},
		{CoronaSwingPosition, true},
		{CoronaTrendVigor, true},
		{CyberCycle, true},
		{DiscreteFourierTransformSpectrum, true},
		{DominantCycle, true},
		{FractalAdaptiveMovingAverage, true},
		{HilbertTransformerInstantaneousTrendLine, true},
		{InstantaneousTrendLine, true},
		{MesaAdaptiveMovingAverage, true},
		{RoofingFilter, true},
		{SineWave, true},
		{SuperSmoother, true},
		{TrendCycleMode, true},
		{ZeroLagErrorCorrectingExponentialMovingAverage, true},
		{ZeroLagExponentialMovingAverage, true},
		{TransformedDiscreteFourierTransformSpectrum, true},
		{AutoCorrelationHeatmap, true},
		{RoofedAutoCorrelationHeatmap, true},
		{FilterBankSpectrum, true},
		{GriffithsSpectrum, true},
		{GriffithsDominantCycle, true},
		{GriffithsPredictor, true},
		{BandPassIndicator, true},
		{Decycler, true},
		{DecyclerOscillator, true},
		{HurstCoefficient, true},
		{EmpiricalModeDecomposition, true},
		{DeviationScaledMovingAverage, true},
		{DeviationScaledOscillator, true},
		{UltimateSmoother, true},
		{UltimateOscillatorEhlers, true},
		{UltimateBands, true},
		{UltimateChannel, true},
		{UltimateStrengthIndex, true},
		{UniversalOscillator, true},
		{SyntheticOscillator, true},
		{ElegantOscillator, true},
		{CyberneticOscillator, true},
		{Reflex, true},
		{Trendflex, true},
		{ProjectedMovingAverage, true},
		{LaguerreFilter, true},
		{LaguerreOscillator, true},
		{MovingAverageDifference, true},
		{MovingAverageDifferenceHann, true},
		{AutoCorrelationReversals, true},
		{CorrelationAngle, true},
		{CorrelationTrend, true},
		{VossPredictiveFilter, true},
		{RecursiveMedianFilter, true},
		{MedianAverageAdaptiveFilter, true},
		{AutoTuneFilter, true},
		{OneEuroFilter, true},
		{SuperPassbandFilter, true},
		{TruncatedBandpassFilter, true},
		{JackAndJill, true},
		{QuotientTransform, true},
		{FourierSeriesAnalysis, true},
		{AmDetector, true},
		{FmDemodulator, true},
		{ReversionIndex, true},
		{RelativeVigorIndex, true},
		{ContinuationIndex, true},
		{EvenBetterSinewave, true},
		{HilbertTransformerIndicator, true},
		{MesaStochastic, true},
		{SwissArmyKnife, true},
		{FisherAdaptiveRelativeStrengthIndex, true},
		{FisherDeviationScaledOscillator, true},
		{InverseFisherAdaptiveStochastic, true},
		{InverseFisherCyberCycle, true},
		{DirectionalMovementHann, true},
		{RsiHann, true},
		{RsiNet, true},
		{RocketRsi, true},
		{MyRsi, true},
		{ModifiedRelativeStrengthIndex, true},
		{AdaptiveRelativeStrengthIndex, true},
		{AdaptiveSuperSmoother, true},
		{AdaptiveStochastic, true},
		{AdaptiveBandPassIndicator, true},
		{AdaptiveCommodityChannelIndex, true},
		{SwamiCommodityChannelIndex, true},
		{SwamiRelativeStrengthIndex, true},
		{SwamiStochastic, true},
		{SwamiAroon, true},
		{SwamiConvolution, true},
		{SwamiMarketMode, true},
		{SwamiSwingWave, true},
		{ReverseEma, true},
		// ── joseph granville ───────────────────────────────────────────────────
		{OnBalanceVolume, true},
		// ── larry williams ─────────────────────────────────────────────────────
		{UltimateOscillator, true},
		{WilliamsPercentR, true},
		// ── lars von thienen ──────────────────────────────────────────────────
		{BartelsPeriodicityScore, true},
		{CompleteCycleScanner, true},
		{CompositeCycle, true},
		{CyclePhaseScore, true},
		{CyclePolarity, true},
		{CycleStrength, true},
		{CycleSwingMomentum, true},
		{CyclicSmoothedRelativeStrengthIndex, true},
		{DetrendedRhythmOscillators, true},
		{DominantMarketVibration, true},
		{DynamicCycleExplorer, true},
		{GoertzelCycleSpectrum, true},
		{HodrickPrescottSmoothingAndDetrending, true},
		{MetonicRelativeStrengthIndex, true},
		{MetonicSentimentIndex, true},
		{MetonicWilliamsPercentR, true},
		{PhasingOscillator, true},
		{LarsVonThienenZeroLagExponentialMovingAverage, true},
		// ── manfred durschner ──────────────────────────────────────────────────
		{NewMovingAverage, true},
		// ── marc chaikin ───────────────────────────────────────────────────────
		{AdvanceDecline, true},
		{AdvanceDeclineOscillator, true},
		// ── mark jurik ─────────────────────────────────────────────────────────
		{JurikAdaptiveRelativeTrendStrengthIndex, true},
		{JurikAdaptiveZeroLagVelocity, true},
		{JurikCommodityChannelIndex, true},
		{JurikCompositeFractalBehaviorIndex, true},
		{JurikDirectionalMovementIndex, true},
		{JurikFractalAdaptiveZeroLagVelocity, true},
		{JurikMovingAverage, true},
		{JurikRelativeTrendStrengthIndex, true},
		{JurikTurningPointOscillator, true},
		{JurikWaveletSampler, true},
		{JurikZeroLagVelocity, true},
		// ── patrick mulloy ─────────────────────────────────────────────────────
		{DoubleExponentialMovingAverage, true},
		{TripleExponentialMovingAverage, true},
		// ── perry kaufman ──────────────────────────────────────────────────────
		{KaufmanAdaptiveMovingAverage, true},
		// ── tim tillson ────────────────────────────────────────────────────────
		{T2ExponentialMovingAverage, true},
		{T3ExponentialMovingAverage, true},
		// ── tushar chande ──────────────────────────────────────────────────────
		{Aroon, true},
		{ChandeMomentumOscillator, true},
		{StochasticRelativeStrengthIndex, true},
		// ── vladimir kravchuk ──────────────────────────────────────────────────
		{AdaptiveTrendAndCycleFilter, true},
		// ── welles wilder ──────────────────────────────────────────────────────
		{AverageDirectionalMovementIndex, true},
		{AverageDirectionalMovementIndexRating, true},
		{AverageTrueRange, true},
		{DirectionalIndicatorMinus, true},
		{DirectionalIndicatorPlus, true},
		{DirectionalMovementIndex, true},
		{DirectionalMovementMinus, true},
		{DirectionalMovementPlus, true},
		{NormalizedAverageTrueRange, true},
		{ParabolicStopAndReverse, true},
		{RelativeStrengthIndex, true},
		{TrueRange, true},
		// ── custom ────────────────────────────────────────────────────────────
		{GoertzelSpectrum, true},
		{MaximumEntropySpectrum, true},
		// ── doug schaff ───────────────────────────────────────────────────────
		{SchaffTrendCycle, true},
		// ── don mak ───────────────────────────────────────────────────────────
		{AdaptiveExponentialMovingAverage, true},
		{InstantaneousSineWavePeriod, true},
		{PolynomialFitDerivative, true},
		{MexicanHatWavelet, true},
		{SincWaveletBandpass, true},
		{ModifiedExponentialMovingAverage, true},
		{VelocityCorrectedExponentialMovingAverage, true},
		{PolynomialForecast, true},
		{ParabolicVertex, true},
		{CubicVertex, true},
		{QuantumPriceLevels, true},
		{MovingMiniMax, true},
		{TrueStrengthIndex, true},
		{ErgodicOscillator, true},
		{MeanDeviationIndex, true},
		{MacdIndex, true},
		{DoubleSmoothedMomenta, true},
		{CandlestickMomentumIndex, true},
		{CandlestickStrengthIndex, true},
		{StochasticMomentumIndex, true},
		{DoubleSmoothedStochastic, true},
		{DirectionalTrendIndex, true},
		{TickVolumeIndicator, true},
		{SlopeDivergenceTsiFilter, true},
		{AdxTypeFilter, true},
		{NonambiguousTrendFilter, true},
		// ── boundary ──────────────────────────────────────────────────────────
		{last, false},
		{Identifier(0), false},
		{Identifier(9999), false},
		{Identifier(-9999), false},
	}

	for _, tt := range tests {
		exp := tt.boolean
		act := tt.i.IsKnown()

		if exp != act {
			t.Errorf("'%v'.IsKnown(): expected '%v', actual '%v'", tt.i, exp, act)
		}
	}
}

func TestIdentifierMarshalJSON(t *testing.T) {
	t.Parallel()

	const dqs = "\""

	var nilstr string
	tests := []struct {
		i         Identifier
		json      string
		succeeded bool
	}{
		// ── common ────────────────────────────────────────────────────────────
		{AbsolutePriceOscillator, dqs + absolutePriceOscillator + dqs, true},
		{ExponentialMovingAverage, dqs + exponentialMovingAverage + dqs, true},
		{LinearRegression, dqs + linearRegression + dqs, true},
		{Momentum, dqs + momentum + dqs, true},
		{PearsonsCorrelationCoefficient, dqs + pearsonsCorrelationCoefficient + dqs, true},
		{RateOfChange, dqs + rateOfChange + dqs, true},
		{RateOfChangePercent, dqs + rateOfChangePercent + dqs, true},
		{RateOfChangeRatio, dqs + rateOfChangeRatio + dqs, true},
		{SimpleMovingAverage, dqs + simpleMovingAverage + dqs, true},
		{StandardDeviation, dqs + standardDeviation + dqs, true},
		{TriangularMovingAverage, dqs + triangularMovingAverage + dqs, true},
		{Variance, dqs + variance + dqs, true},
		{WeightedMovingAverage, dqs + weightedMovingAverage + dqs, true},
		// ── arnaud legoux ──────────────────────────────────────────────────────
		{ArnaudLegouxMovingAverage, dqs + arnaudLegouxMovingAverage + dqs, true},
		// ── donald lambert ─────────────────────────────────────────────────────
		{CommodityChannelIndex, dqs + commodityChannelIndex + dqs, true},
		// ── gene quong ─────────────────────────────────────────────────────────
		{MoneyFlowIndex, dqs + moneyFlowIndex + dqs, true},
		// ── george lane ────────────────────────────────────────────────────────
		{Stochastic, dqs + stochastic + dqs, true},
		// ── gerald appel ───────────────────────────────────────────────────────
		{MovingAverageConvergenceDivergence, dqs + movingAverageConvergenceDivergence + dqs, true},
		{PercentagePriceOscillator, dqs + percentagePriceOscillator + dqs, true},
		// ── igor livshin ───────────────────────────────────────────────────────
		{BalanceOfPower, dqs + balanceOfPower + dqs, true},
		// ── jack hutson ────────────────────────────────────────────────────────
		{TripleExponentialMovingAverageOscillator, dqs + tripleExponentialMovingAverageOscillator + dqs, true},
		// ── john bollinger ─────────────────────────────────────────────────────
		{BollingerBands, dqs + bollingerBands + dqs, true},
		{BollingerBandsTrend, dqs + bollingerBandsTrend + dqs, true},
		// ── john ehlers ────────────────────────────────────────────────────────
		{AutoCorrelationIndicator, dqs + autoCorrelationIndicator + dqs, true},
		{AutoCorrelationPeriodogram, dqs + autoCorrelationPeriodogram + dqs, true},
		{CenterOfGravityOscillator, dqs + centerOfGravityOscillator + dqs, true},
		{CombBandPassSpectrum, dqs + combBandPassSpectrum + dqs, true},
		{CoronaSignalToNoiseRatio, dqs + coronaSignalToNoiseRatio + dqs, true},
		{CoronaSpectrum, dqs + coronaSpectrum + dqs, true},
		{CoronaSwingPosition, dqs + coronaSwingPosition + dqs, true},
		{CoronaTrendVigor, dqs + coronaTrendVigor + dqs, true},
		{CyberCycle, dqs + cyberCycle + dqs, true},
		{DiscreteFourierTransformSpectrum, dqs + discreteFourierTransformSpectrum + dqs, true},
		{DominantCycle, dqs + dominantCycle + dqs, true},
		{FractalAdaptiveMovingAverage, dqs + fractalAdaptiveMovingAverage + dqs, true},
		{HilbertTransformerInstantaneousTrendLine, dqs + hilbertTransformerInstantaneousTrendLine + dqs, true},
		{InstantaneousTrendLine, dqs + instantaneousTrendLine + dqs, true},
		{MesaAdaptiveMovingAverage, dqs + mesaAdaptiveMovingAverage + dqs, true},
		{RoofingFilter, dqs + roofingFilter + dqs, true},
		{SineWave, dqs + sineWave + dqs, true},
		{SuperSmoother, dqs + superSmoother + dqs, true},
		{TrendCycleMode, dqs + trendCycleMode + dqs, true},
		{ZeroLagErrorCorrectingExponentialMovingAverage, dqs + zeroLagErrorCorrectingExponentialMovingAverage + dqs, true},
		{ZeroLagExponentialMovingAverage, dqs + zeroLagExponentialMovingAverage + dqs, true},
		{TransformedDiscreteFourierTransformSpectrum, dqs + transformedDiscreteFourierTransformSpectrum + dqs, true},
		{AutoCorrelationHeatmap, dqs + autoCorrelationHeatmap + dqs, true},
		{RoofedAutoCorrelationHeatmap, dqs + roofedAutoCorrelationHeatmap + dqs, true},
		{FilterBankSpectrum, dqs + filterBankSpectrum + dqs, true},
		{GriffithsSpectrum, dqs + griffithsSpectrum + dqs, true},
		{GriffithsDominantCycle, dqs + griffithsDominantCycle + dqs, true},
		{GriffithsPredictor, dqs + griffithsPredictor + dqs, true},
		{BandPassIndicator, dqs + bandPassIndicator + dqs, true},
		{Decycler, dqs + decycler + dqs, true},
		{DecyclerOscillator, dqs + decyclerOscillator + dqs, true},
		{HurstCoefficient, dqs + hurstCoefficient + dqs, true},
		{EmpiricalModeDecomposition, dqs + empiricalModeDecomposition + dqs, true},
		{DeviationScaledMovingAverage, dqs + deviationScaledMovingAverage + dqs, true},
		{DeviationScaledOscillator, dqs + deviationScaledOscillator + dqs, true},
		{UltimateSmoother, dqs + ultimateSmoother + dqs, true},
		{UltimateOscillatorEhlers, dqs + ultimateOscillatorEhlers + dqs, true},
		{UltimateBands, dqs + ultimateBands + dqs, true},
		{UltimateChannel, dqs + ultimateChannel + dqs, true},
		{UltimateStrengthIndex, dqs + ultimateStrengthIndex + dqs, true},
		{UniversalOscillator, dqs + universalOscillator + dqs, true},
		{SyntheticOscillator, dqs + syntheticOscillator + dqs, true},
		{ElegantOscillator, dqs + elegantOscillator + dqs, true},
		{CyberneticOscillator, dqs + cyberneticOscillator + dqs, true},
		{Reflex, dqs + reflex + dqs, true},
		{Trendflex, dqs + trendflex + dqs, true},
		{ProjectedMovingAverage, dqs + projectedMovingAverage + dqs, true},
		{LaguerreFilter, dqs + laguerreFilter + dqs, true},
		{LaguerreOscillator, dqs + laguerreOscillator + dqs, true},
		{MovingAverageDifference, dqs + movingAverageDifference + dqs, true},
		{MovingAverageDifferenceHann, dqs + movingAverageDifferenceHann + dqs, true},
		{AutoCorrelationReversals, dqs + autoCorrelationReversals + dqs, true},
		{CorrelationAngle, dqs + correlationAngle + dqs, true},
		{CorrelationTrend, dqs + correlationTrend + dqs, true},
		{VossPredictiveFilter, dqs + vossPredictiveFilter + dqs, true},
		{RecursiveMedianFilter, dqs + recursiveMedianFilter + dqs, true},
		{MedianAverageAdaptiveFilter, dqs + medianAverageAdaptiveFilter + dqs, true},
		{AutoTuneFilter, dqs + autoTuneFilter + dqs, true},
		{OneEuroFilter, dqs + oneEuroFilter + dqs, true},
		{SuperPassbandFilter, dqs + superPassbandFilter + dqs, true},
		{TruncatedBandpassFilter, dqs + truncatedBandpassFilter + dqs, true},
		{JackAndJill, dqs + jackAndJill + dqs, true},
		{QuotientTransform, dqs + quotientTransform + dqs, true},
		{FourierSeriesAnalysis, dqs + fourierSeriesAnalysis + dqs, true},
		{AmDetector, dqs + amDetector + dqs, true},
		{FmDemodulator, dqs + fmDemodulator + dqs, true},
		{ReversionIndex, dqs + reversionIndex + dqs, true},
		{RelativeVigorIndex, dqs + relativeVigorIndex + dqs, true},
		{ContinuationIndex, dqs + continuationIndex + dqs, true},
		{EvenBetterSinewave, dqs + evenBetterSinewave + dqs, true},
		{HilbertTransformerIndicator, dqs + hilbertTransformerIndicator + dqs, true},
		{MesaStochastic, dqs + mesaStochastic + dqs, true},
		{SwissArmyKnife, dqs + swissArmyKnife + dqs, true},
		{FisherAdaptiveRelativeStrengthIndex, dqs + fisherAdaptiveRelativeStrengthIndex + dqs, true},
		{FisherDeviationScaledOscillator, dqs + fisherDeviationScaledOscillator + dqs, true},
		{InverseFisherAdaptiveStochastic, dqs + inverseFisherAdaptiveStochastic + dqs, true},
		{InverseFisherCyberCycle, dqs + inverseFisherCyberCycle + dqs, true},
		{DirectionalMovementHann, dqs + directionalMovementHann + dqs, true},
		{RsiHann, dqs + rsiHann + dqs, true},
		{RsiNet, dqs + rsiNet + dqs, true},
		{RocketRsi, dqs + rocketRsi + dqs, true},
		{MyRsi, dqs + myRsi + dqs, true},
		{ModifiedRelativeStrengthIndex, dqs + modifiedRelativeStrengthIndex + dqs, true},
		{AdaptiveRelativeStrengthIndex, dqs + adaptiveRelativeStrengthIndex + dqs, true},
		{AdaptiveSuperSmoother, dqs + adaptiveSuperSmoother + dqs, true},
		{AdaptiveStochastic, dqs + adaptiveStochastic + dqs, true},
		{AdaptiveBandPassIndicator, dqs + adaptiveBandPassIndicator + dqs, true},
		{AdaptiveCommodityChannelIndex, dqs + adaptiveCommodityChannelIndex + dqs, true},
		{SwamiCommodityChannelIndex, dqs + swamiCommodityChannelIndex + dqs, true},
		{SwamiRelativeStrengthIndex, dqs + swamiRelativeStrengthIndex + dqs, true},
		{SwamiStochastic, dqs + swamiStochastic + dqs, true},
		{SwamiAroon, dqs + swamiAroon + dqs, true},
		{SwamiConvolution, dqs + swamiConvolution + dqs, true},
		{SwamiMarketMode, dqs + swamiMarketMode + dqs, true},
		{SwamiSwingWave, dqs + swamiSwingWave + dqs, true},
		{ReverseEma, dqs + reverseEma + dqs, true},
		// ── joseph granville ───────────────────────────────────────────────────
		{OnBalanceVolume, dqs + onBalanceVolume + dqs, true},
		// ── larry williams ─────────────────────────────────────────────────────
		{UltimateOscillator, dqs + ultimateOscillator + dqs, true},
		{WilliamsPercentR, dqs + williamsPercentR + dqs, true},
		// ── lars von thienen ──────────────────────────────────────────────────
		{BartelsPeriodicityScore, dqs + bartelsPeriodicityScore + dqs, true},
		{CompleteCycleScanner, dqs + completeCycleScanner + dqs, true},
		{CompositeCycle, dqs + compositeCycle + dqs, true},
		{CyclePhaseScore, dqs + cyclePhaseScore + dqs, true},
		{CyclePolarity, dqs + cyclePolarity + dqs, true},
		{CycleStrength, dqs + cycleStrength + dqs, true},
		{CycleSwingMomentum, dqs + cycleSwingMomentum + dqs, true},
		{CyclicSmoothedRelativeStrengthIndex, dqs + cyclicSmoothedRelativeStrengthIndex + dqs, true},
		{DetrendedRhythmOscillators, dqs + detrendedRhythmOscillators + dqs, true},
		{DominantMarketVibration, dqs + dominantMarketVibration + dqs, true},
		{DynamicCycleExplorer, dqs + dynamicCycleExplorer + dqs, true},
		{GoertzelCycleSpectrum, dqs + goertzelCycleSpectrum + dqs, true},
		{HodrickPrescottSmoothingAndDetrending, dqs + hodrickPrescottSmoothingAndDetrending + dqs, true},
		{MetonicRelativeStrengthIndex, dqs + metonicRelativeStrengthIndex + dqs, true},
		{MetonicSentimentIndex, dqs + metonicSentimentIndex + dqs, true},
		{MetonicWilliamsPercentR, dqs + metonicWilliamsPercentR + dqs, true},
		{PhasingOscillator, dqs + phasingOscillator + dqs, true},
		{LarsVonThienenZeroLagExponentialMovingAverage, dqs + larsVonThienenZeroLagExponentialMovingAverage + dqs, true},
		// ── manfred durschner ──────────────────────────────────────────────────
		{NewMovingAverage, dqs + newMovingAverage + dqs, true},
		// ── marc chaikin ───────────────────────────────────────────────────────
		{AdvanceDecline, dqs + advanceDecline + dqs, true},
		{AdvanceDeclineOscillator, dqs + advanceDeclineOscillator + dqs, true},
		// ── mark jurik ─────────────────────────────────────────────────────────
		{JurikAdaptiveRelativeTrendStrengthIndex, dqs + jurikAdaptiveRelativeTrendStrengthIndex + dqs, true},
		{JurikAdaptiveZeroLagVelocity, dqs + jurikAdaptiveZeroLagVelocity + dqs, true},
		{JurikCommodityChannelIndex, dqs + jurikCommodityChannelIndex + dqs, true},
		{JurikCompositeFractalBehaviorIndex, dqs + jurikCompositeFractalBehaviorIndex + dqs, true},
		{JurikDirectionalMovementIndex, dqs + jurikDirectionalMovementIndex + dqs, true},
		{JurikFractalAdaptiveZeroLagVelocity, dqs + jurikFractalAdaptiveZeroLagVelocity + dqs, true},
		{JurikMovingAverage, dqs + jurikMovingAverage + dqs, true},
		{JurikRelativeTrendStrengthIndex, dqs + jurikRelativeTrendStrengthIndex + dqs, true},
		{JurikTurningPointOscillator, dqs + jurikTurningPointOscillator + dqs, true},
		{JurikWaveletSampler, dqs + jurikWaveletSampler + dqs, true},
		{JurikZeroLagVelocity, dqs + jurikZeroLagVelocity + dqs, true},
		// ── patrick mulloy ─────────────────────────────────────────────────────
		{DoubleExponentialMovingAverage, dqs + doubleExponentialMovingAverage + dqs, true},
		{TripleExponentialMovingAverage, dqs + tripleExponentialMovingAverage + dqs, true},
		// ── perry kaufman ──────────────────────────────────────────────────────
		{KaufmanAdaptiveMovingAverage, dqs + kaufmanAdaptiveMovingAverage + dqs, true},
		// ── tim tillson ────────────────────────────────────────────────────────
		{T2ExponentialMovingAverage, dqs + t2ExponentialMovingAverage + dqs, true},
		{T3ExponentialMovingAverage, dqs + t3ExponentialMovingAverage + dqs, true},
		// ── tushar chande ──────────────────────────────────────────────────────
		{Aroon, dqs + aroon + dqs, true},
		{ChandeMomentumOscillator, dqs + chandeMomentumOscillator + dqs, true},
		{StochasticRelativeStrengthIndex, dqs + stochasticRelativeStrengthIndex + dqs, true},
		// ── vladimir kravchuk ──────────────────────────────────────────────────
		{AdaptiveTrendAndCycleFilter, dqs + adaptiveTrendAndCycleFilter + dqs, true},
		// ── welles wilder ──────────────────────────────────────────────────────
		{AverageDirectionalMovementIndex, dqs + averageDirectionalMovementIndex + dqs, true},
		{AverageDirectionalMovementIndexRating, dqs + averageDirectionalMovementIndexRating + dqs, true},
		{AverageTrueRange, dqs + averageTrueRange + dqs, true},
		{DirectionalIndicatorMinus, dqs + directionalIndicatorMinus + dqs, true},
		{DirectionalIndicatorPlus, dqs + directionalIndicatorPlus + dqs, true},
		{DirectionalMovementIndex, dqs + directionalMovementIndex + dqs, true},
		{DirectionalMovementMinus, dqs + directionalMovementMinus + dqs, true},
		{DirectionalMovementPlus, dqs + directionalMovementPlus + dqs, true},
		{NormalizedAverageTrueRange, dqs + normalizedAverageTrueRange + dqs, true},
		{ParabolicStopAndReverse, dqs + parabolicStopAndReverse + dqs, true},
		{RelativeStrengthIndex, dqs + relativeStrengthIndex + dqs, true},
		{TrueRange, dqs + trueRange + dqs, true},
		// ── custom ────────────────────────────────────────────────────────────
		{GoertzelSpectrum, dqs + goertzelSpectrum + dqs, true},
		{MaximumEntropySpectrum, dqs + maximumEntropySpectrum + dqs, true},
		// ── doug schaff ───────────────────────────────────────────────────────
		{SchaffTrendCycle, dqs + schaffTrendCycle + dqs, true},
		// ── don mak ───────────────────────────────────────────────────────────
		{AdaptiveExponentialMovingAverage, dqs + adaptiveExponentialMovingAverage + dqs, true},
		{InstantaneousSineWavePeriod, dqs + instantaneousSineWavePeriod + dqs, true},
		{PolynomialFitDerivative, dqs + polynomialFitDerivative + dqs, true},
		{MexicanHatWavelet, dqs + mexicanHatWavelet + dqs, true},
		{SincWaveletBandpass, dqs + sincWaveletBandpass + dqs, true},
		{ModifiedExponentialMovingAverage, dqs + modifiedExponentialMovingAverage + dqs, true},
		{VelocityCorrectedExponentialMovingAverage, dqs + velocityCorrectedExponentialMovingAverage + dqs, true},
		{PolynomialForecast, dqs + polynomialForecast + dqs, true},
		{ParabolicVertex, dqs + parabolicVertex + dqs, true},
		{CubicVertex, dqs + cubicVertex + dqs, true},
		{QuantumPriceLevels, dqs + quantumPriceLevels + dqs, true},
		{MovingMiniMax, dqs + movingMiniMax + dqs, true},
		{TrueStrengthIndex, dqs + trueStrengthIndex + dqs, true},
		{ErgodicOscillator, dqs + ergodicOscillator + dqs, true},
		{MeanDeviationIndex, dqs + meanDeviationIndex + dqs, true},
		{MacdIndex, dqs + macdIndex + dqs, true},
		{DoubleSmoothedMomenta, dqs + doubleSmoothedMomenta + dqs, true},
		{CandlestickMomentumIndex, dqs + candlestickMomentumIndex + dqs, true},
		{CandlestickStrengthIndex, dqs + candlestickStrengthIndex + dqs, true},
		{StochasticMomentumIndex, dqs + stochasticMomentumIndex + dqs, true},
		{DoubleSmoothedStochastic, dqs + doubleSmoothedStochastic + dqs, true},
		{DirectionalTrendIndex, dqs + directionalTrendIndex + dqs, true},
		{TickVolumeIndicator, dqs + tickVolumeIndicator + dqs, true},
		{SlopeDivergenceTsiFilter, dqs + slopeDivergenceTsiFilter + dqs, true},
		{AdxTypeFilter, dqs + adxTypeFilter + dqs, true},
		{NonambiguousTrendFilter, dqs + nonambiguousTrendFilter + dqs, true},
		// ── boundary ──────────────────────────────────────────────────────────
		{last, nilstr, false},
		{Identifier(9999), nilstr, false},
		{Identifier(-9999), nilstr, false},
		{Identifier(0), nilstr, false},
	}

	for _, tt := range tests {
		exp := tt.json
		bs, err := tt.i.MarshalJSON()

		if err != nil && tt.succeeded {
			t.Errorf("'%v'.MarshalJSON(): expected success '%v', got error %v", tt.i, exp, err)

			continue
		}

		if err == nil && !tt.succeeded {
			t.Errorf("'%v'.MarshalJSON(): expected error, got success", tt.i)

			continue
		}

		act := string(bs)
		if exp != act {
			t.Errorf("'%v'.MarshalJSON(): expected '%v', actual '%v'", tt.i, exp, act)
		}
	}
}

func TestIdentifierUnmarshalJSON(t *testing.T) {
	t.Parallel()

	const dqs = "\""

	var zero Identifier
	tests := []struct {
		i         Identifier
		json      string
		succeeded bool
	}{
		// ── common ────────────────────────────────────────────────────────────
		{AbsolutePriceOscillator, dqs + absolutePriceOscillator + dqs, true},
		{ExponentialMovingAverage, dqs + exponentialMovingAverage + dqs, true},
		{LinearRegression, dqs + linearRegression + dqs, true},
		{Momentum, dqs + momentum + dqs, true},
		{PearsonsCorrelationCoefficient, dqs + pearsonsCorrelationCoefficient + dqs, true},
		{RateOfChange, dqs + rateOfChange + dqs, true},
		{RateOfChangePercent, dqs + rateOfChangePercent + dqs, true},
		{RateOfChangeRatio, dqs + rateOfChangeRatio + dqs, true},
		{SimpleMovingAverage, dqs + simpleMovingAverage + dqs, true},
		{StandardDeviation, dqs + standardDeviation + dqs, true},
		{TriangularMovingAverage, dqs + triangularMovingAverage + dqs, true},
		{Variance, dqs + variance + dqs, true},
		{WeightedMovingAverage, dqs + weightedMovingAverage + dqs, true},
		// ── arnaud legoux ──────────────────────────────────────────────────────
		{ArnaudLegouxMovingAverage, dqs + arnaudLegouxMovingAverage + dqs, true},
		// ── donald lambert ─────────────────────────────────────────────────────
		{CommodityChannelIndex, dqs + commodityChannelIndex + dqs, true},
		// ── gene quong ─────────────────────────────────────────────────────────
		{MoneyFlowIndex, dqs + moneyFlowIndex + dqs, true},
		// ── george lane ────────────────────────────────────────────────────────
		{Stochastic, dqs + stochastic + dqs, true},
		// ── gerald appel ───────────────────────────────────────────────────────
		{MovingAverageConvergenceDivergence, dqs + movingAverageConvergenceDivergence + dqs, true},
		{PercentagePriceOscillator, dqs + percentagePriceOscillator + dqs, true},
		// ── igor livshin ───────────────────────────────────────────────────────
		{BalanceOfPower, dqs + balanceOfPower + dqs, true},
		// ── jack hutson ────────────────────────────────────────────────────────
		{TripleExponentialMovingAverageOscillator, dqs + tripleExponentialMovingAverageOscillator + dqs, true},
		// ── john bollinger ─────────────────────────────────────────────────────
		{BollingerBands, dqs + bollingerBands + dqs, true},
		{BollingerBandsTrend, dqs + bollingerBandsTrend + dqs, true},
		// ── john ehlers ────────────────────────────────────────────────────────
		{AutoCorrelationIndicator, dqs + autoCorrelationIndicator + dqs, true},
		{AutoCorrelationPeriodogram, dqs + autoCorrelationPeriodogram + dqs, true},
		{CenterOfGravityOscillator, dqs + centerOfGravityOscillator + dqs, true},
		{CombBandPassSpectrum, dqs + combBandPassSpectrum + dqs, true},
		{CoronaSignalToNoiseRatio, dqs + coronaSignalToNoiseRatio + dqs, true},
		{CoronaSpectrum, dqs + coronaSpectrum + dqs, true},
		{CoronaSwingPosition, dqs + coronaSwingPosition + dqs, true},
		{CoronaTrendVigor, dqs + coronaTrendVigor + dqs, true},
		{CyberCycle, dqs + cyberCycle + dqs, true},
		{DiscreteFourierTransformSpectrum, dqs + discreteFourierTransformSpectrum + dqs, true},
		{DominantCycle, dqs + dominantCycle + dqs, true},
		{FractalAdaptiveMovingAverage, dqs + fractalAdaptiveMovingAverage + dqs, true},
		{HilbertTransformerInstantaneousTrendLine, dqs + hilbertTransformerInstantaneousTrendLine + dqs, true},
		{InstantaneousTrendLine, dqs + instantaneousTrendLine + dqs, true},
		{MesaAdaptiveMovingAverage, dqs + mesaAdaptiveMovingAverage + dqs, true},
		{RoofingFilter, dqs + roofingFilter + dqs, true},
		{SineWave, dqs + sineWave + dqs, true},
		{SuperSmoother, dqs + superSmoother + dqs, true},
		{TrendCycleMode, dqs + trendCycleMode + dqs, true},
		{ZeroLagErrorCorrectingExponentialMovingAverage, dqs + zeroLagErrorCorrectingExponentialMovingAverage + dqs, true},
		{ZeroLagExponentialMovingAverage, dqs + zeroLagExponentialMovingAverage + dqs, true},
		{TransformedDiscreteFourierTransformSpectrum, dqs + transformedDiscreteFourierTransformSpectrum + dqs, true},
		{AutoCorrelationHeatmap, dqs + autoCorrelationHeatmap + dqs, true},
		{RoofedAutoCorrelationHeatmap, dqs + roofedAutoCorrelationHeatmap + dqs, true},
		{FilterBankSpectrum, dqs + filterBankSpectrum + dqs, true},
		{GriffithsSpectrum, dqs + griffithsSpectrum + dqs, true},
		{GriffithsDominantCycle, dqs + griffithsDominantCycle + dqs, true},
		{GriffithsPredictor, dqs + griffithsPredictor + dqs, true},
		{BandPassIndicator, dqs + bandPassIndicator + dqs, true},
		{Decycler, dqs + decycler + dqs, true},
		{DecyclerOscillator, dqs + decyclerOscillator + dqs, true},
		{HurstCoefficient, dqs + hurstCoefficient + dqs, true},
		{EmpiricalModeDecomposition, dqs + empiricalModeDecomposition + dqs, true},
		{DeviationScaledMovingAverage, dqs + deviationScaledMovingAverage + dqs, true},
		{DeviationScaledOscillator, dqs + deviationScaledOscillator + dqs, true},
		{UltimateSmoother, dqs + ultimateSmoother + dqs, true},
		{UltimateOscillatorEhlers, dqs + ultimateOscillatorEhlers + dqs, true},
		{UltimateBands, dqs + ultimateBands + dqs, true},
		{UltimateChannel, dqs + ultimateChannel + dqs, true},
		{UltimateStrengthIndex, dqs + ultimateStrengthIndex + dqs, true},
		{UniversalOscillator, dqs + universalOscillator + dqs, true},
		{SyntheticOscillator, dqs + syntheticOscillator + dqs, true},
		{ElegantOscillator, dqs + elegantOscillator + dqs, true},
		{CyberneticOscillator, dqs + cyberneticOscillator + dqs, true},
		{Reflex, dqs + reflex + dqs, true},
		{Trendflex, dqs + trendflex + dqs, true},
		{ProjectedMovingAverage, dqs + projectedMovingAverage + dqs, true},
		{LaguerreFilter, dqs + laguerreFilter + dqs, true},
		{LaguerreOscillator, dqs + laguerreOscillator + dqs, true},
		{MovingAverageDifference, dqs + movingAverageDifference + dqs, true},
		{MovingAverageDifferenceHann, dqs + movingAverageDifferenceHann + dqs, true},
		{AutoCorrelationReversals, dqs + autoCorrelationReversals + dqs, true},
		{CorrelationAngle, dqs + correlationAngle + dqs, true},
		{CorrelationTrend, dqs + correlationTrend + dqs, true},
		{VossPredictiveFilter, dqs + vossPredictiveFilter + dqs, true},
		{RecursiveMedianFilter, dqs + recursiveMedianFilter + dqs, true},
		{MedianAverageAdaptiveFilter, dqs + medianAverageAdaptiveFilter + dqs, true},
		{AutoTuneFilter, dqs + autoTuneFilter + dqs, true},
		{OneEuroFilter, dqs + oneEuroFilter + dqs, true},
		{SuperPassbandFilter, dqs + superPassbandFilter + dqs, true},
		{TruncatedBandpassFilter, dqs + truncatedBandpassFilter + dqs, true},
		{JackAndJill, dqs + jackAndJill + dqs, true},
		{QuotientTransform, dqs + quotientTransform + dqs, true},
		{FourierSeriesAnalysis, dqs + fourierSeriesAnalysis + dqs, true},
		{AmDetector, dqs + amDetector + dqs, true},
		{FmDemodulator, dqs + fmDemodulator + dqs, true},
		{ReversionIndex, dqs + reversionIndex + dqs, true},
		{RelativeVigorIndex, dqs + relativeVigorIndex + dqs, true},
		{ContinuationIndex, dqs + continuationIndex + dqs, true},
		{EvenBetterSinewave, dqs + evenBetterSinewave + dqs, true},
		{HilbertTransformerIndicator, dqs + hilbertTransformerIndicator + dqs, true},
		{MesaStochastic, dqs + mesaStochastic + dqs, true},
		{SwissArmyKnife, dqs + swissArmyKnife + dqs, true},
		{FisherAdaptiveRelativeStrengthIndex, dqs + fisherAdaptiveRelativeStrengthIndex + dqs, true},
		{FisherDeviationScaledOscillator, dqs + fisherDeviationScaledOscillator + dqs, true},
		{InverseFisherAdaptiveStochastic, dqs + inverseFisherAdaptiveStochastic + dqs, true},
		{InverseFisherCyberCycle, dqs + inverseFisherCyberCycle + dqs, true},
		{DirectionalMovementHann, dqs + directionalMovementHann + dqs, true},
		{RsiHann, dqs + rsiHann + dqs, true},
		{RsiNet, dqs + rsiNet + dqs, true},
		{RocketRsi, dqs + rocketRsi + dqs, true},
		{MyRsi, dqs + myRsi + dqs, true},
		{ModifiedRelativeStrengthIndex, dqs + modifiedRelativeStrengthIndex + dqs, true},
		{AdaptiveRelativeStrengthIndex, dqs + adaptiveRelativeStrengthIndex + dqs, true},
		{AdaptiveSuperSmoother, dqs + adaptiveSuperSmoother + dqs, true},
		{AdaptiveStochastic, dqs + adaptiveStochastic + dqs, true},
		{AdaptiveBandPassIndicator, dqs + adaptiveBandPassIndicator + dqs, true},
		{AdaptiveCommodityChannelIndex, dqs + adaptiveCommodityChannelIndex + dqs, true},
		{SwamiCommodityChannelIndex, dqs + swamiCommodityChannelIndex + dqs, true},
		{SwamiRelativeStrengthIndex, dqs + swamiRelativeStrengthIndex + dqs, true},
		{SwamiStochastic, dqs + swamiStochastic + dqs, true},
		{SwamiAroon, dqs + swamiAroon + dqs, true},
		{SwamiConvolution, dqs + swamiConvolution + dqs, true},
		{SwamiMarketMode, dqs + swamiMarketMode + dqs, true},
		{SwamiSwingWave, dqs + swamiSwingWave + dqs, true},
		{ReverseEma, dqs + reverseEma + dqs, true},
		// ── joseph granville ───────────────────────────────────────────────────
		{OnBalanceVolume, dqs + onBalanceVolume + dqs, true},
		// ── larry williams ─────────────────────────────────────────────────────
		{UltimateOscillator, dqs + ultimateOscillator + dqs, true},
		{WilliamsPercentR, dqs + williamsPercentR + dqs, true},
		// ── lars von thienen ──────────────────────────────────────────────────
		{BartelsPeriodicityScore, dqs + bartelsPeriodicityScore + dqs, true},
		{CompleteCycleScanner, dqs + completeCycleScanner + dqs, true},
		{CompositeCycle, dqs + compositeCycle + dqs, true},
		{CyclePhaseScore, dqs + cyclePhaseScore + dqs, true},
		{CyclePolarity, dqs + cyclePolarity + dqs, true},
		{CycleStrength, dqs + cycleStrength + dqs, true},
		{CycleSwingMomentum, dqs + cycleSwingMomentum + dqs, true},
		{CyclicSmoothedRelativeStrengthIndex, dqs + cyclicSmoothedRelativeStrengthIndex + dqs, true},
		{DetrendedRhythmOscillators, dqs + detrendedRhythmOscillators + dqs, true},
		{DominantMarketVibration, dqs + dominantMarketVibration + dqs, true},
		{DynamicCycleExplorer, dqs + dynamicCycleExplorer + dqs, true},
		{GoertzelCycleSpectrum, dqs + goertzelCycleSpectrum + dqs, true},
		{HodrickPrescottSmoothingAndDetrending, dqs + hodrickPrescottSmoothingAndDetrending + dqs, true},
		{MetonicRelativeStrengthIndex, dqs + metonicRelativeStrengthIndex + dqs, true},
		{MetonicSentimentIndex, dqs + metonicSentimentIndex + dqs, true},
		{MetonicWilliamsPercentR, dqs + metonicWilliamsPercentR + dqs, true},
		{PhasingOscillator, dqs + phasingOscillator + dqs, true},
		{LarsVonThienenZeroLagExponentialMovingAverage, dqs + larsVonThienenZeroLagExponentialMovingAverage + dqs, true},
		// ── manfred durschner ──────────────────────────────────────────────────
		{NewMovingAverage, dqs + newMovingAverage + dqs, true},
		// ── marc chaikin ───────────────────────────────────────────────────────
		{AdvanceDecline, dqs + advanceDecline + dqs, true},
		{AdvanceDeclineOscillator, dqs + advanceDeclineOscillator + dqs, true},
		// ── mark jurik ─────────────────────────────────────────────────────────
		{JurikAdaptiveRelativeTrendStrengthIndex, dqs + jurikAdaptiveRelativeTrendStrengthIndex + dqs, true},
		{JurikAdaptiveZeroLagVelocity, dqs + jurikAdaptiveZeroLagVelocity + dqs, true},
		{JurikCommodityChannelIndex, dqs + jurikCommodityChannelIndex + dqs, true},
		{JurikCompositeFractalBehaviorIndex, dqs + jurikCompositeFractalBehaviorIndex + dqs, true},
		{JurikDirectionalMovementIndex, dqs + jurikDirectionalMovementIndex + dqs, true},
		{JurikFractalAdaptiveZeroLagVelocity, dqs + jurikFractalAdaptiveZeroLagVelocity + dqs, true},
		{JurikMovingAverage, dqs + jurikMovingAverage + dqs, true},
		{JurikRelativeTrendStrengthIndex, dqs + jurikRelativeTrendStrengthIndex + dqs, true},
		{JurikTurningPointOscillator, dqs + jurikTurningPointOscillator + dqs, true},
		{JurikWaveletSampler, dqs + jurikWaveletSampler + dqs, true},
		{JurikZeroLagVelocity, dqs + jurikZeroLagVelocity + dqs, true},
		// ── patrick mulloy ─────────────────────────────────────────────────────
		{DoubleExponentialMovingAverage, dqs + doubleExponentialMovingAverage + dqs, true},
		{TripleExponentialMovingAverage, dqs + tripleExponentialMovingAverage + dqs, true},
		// ── perry kaufman ──────────────────────────────────────────────────────
		{KaufmanAdaptiveMovingAverage, dqs + kaufmanAdaptiveMovingAverage + dqs, true},
		// ── tim tillson ────────────────────────────────────────────────────────
		{T2ExponentialMovingAverage, dqs + t2ExponentialMovingAverage + dqs, true},
		{T3ExponentialMovingAverage, dqs + t3ExponentialMovingAverage + dqs, true},
		// ── tushar chande ──────────────────────────────────────────────────────
		{Aroon, dqs + aroon + dqs, true},
		{ChandeMomentumOscillator, dqs + chandeMomentumOscillator + dqs, true},
		{StochasticRelativeStrengthIndex, dqs + stochasticRelativeStrengthIndex + dqs, true},
		// ── vladimir kravchuk ──────────────────────────────────────────────────
		{AdaptiveTrendAndCycleFilter, dqs + adaptiveTrendAndCycleFilter + dqs, true},
		// ── welles wilder ──────────────────────────────────────────────────────
		{AverageDirectionalMovementIndex, dqs + averageDirectionalMovementIndex + dqs, true},
		{AverageDirectionalMovementIndexRating, dqs + averageDirectionalMovementIndexRating + dqs, true},
		{AverageTrueRange, dqs + averageTrueRange + dqs, true},
		{DirectionalIndicatorMinus, dqs + directionalIndicatorMinus + dqs, true},
		{DirectionalIndicatorPlus, dqs + directionalIndicatorPlus + dqs, true},
		{DirectionalMovementIndex, dqs + directionalMovementIndex + dqs, true},
		{DirectionalMovementMinus, dqs + directionalMovementMinus + dqs, true},
		{DirectionalMovementPlus, dqs + directionalMovementPlus + dqs, true},
		{NormalizedAverageTrueRange, dqs + normalizedAverageTrueRange + dqs, true},
		{ParabolicStopAndReverse, dqs + parabolicStopAndReverse + dqs, true},
		{RelativeStrengthIndex, dqs + relativeStrengthIndex + dqs, true},
		{TrueRange, dqs + trueRange + dqs, true},
		// ── custom ────────────────────────────────────────────────────────────
		{GoertzelSpectrum, dqs + goertzelSpectrum + dqs, true},
		{MaximumEntropySpectrum, dqs + maximumEntropySpectrum + dqs, true},
		// ── doug schaff ───────────────────────────────────────────────────────
		{SchaffTrendCycle, dqs + schaffTrendCycle + dqs, true},
		// ── don mak ───────────────────────────────────────────────────────────
		{AdaptiveExponentialMovingAverage, dqs + adaptiveExponentialMovingAverage + dqs, true},
		{InstantaneousSineWavePeriod, dqs + instantaneousSineWavePeriod + dqs, true},
		{PolynomialFitDerivative, dqs + polynomialFitDerivative + dqs, true},
		{MexicanHatWavelet, dqs + mexicanHatWavelet + dqs, true},
		{SincWaveletBandpass, dqs + sincWaveletBandpass + dqs, true},
		{ModifiedExponentialMovingAverage, dqs + modifiedExponentialMovingAverage + dqs, true},
		{VelocityCorrectedExponentialMovingAverage, dqs + velocityCorrectedExponentialMovingAverage + dqs, true},
		{PolynomialForecast, dqs + polynomialForecast + dqs, true},
		{ParabolicVertex, dqs + parabolicVertex + dqs, true},
		{CubicVertex, dqs + cubicVertex + dqs, true},
		{QuantumPriceLevels, dqs + quantumPriceLevels + dqs, true},
		{MovingMiniMax, dqs + movingMiniMax + dqs, true},
		{TrueStrengthIndex, dqs + trueStrengthIndex + dqs, true},
		{ErgodicOscillator, dqs + ergodicOscillator + dqs, true},
		{MeanDeviationIndex, dqs + meanDeviationIndex + dqs, true},
		{MacdIndex, dqs + macdIndex + dqs, true},
		{DoubleSmoothedMomenta, dqs + doubleSmoothedMomenta + dqs, true},
		{CandlestickMomentumIndex, dqs + candlestickMomentumIndex + dqs, true},
		{CandlestickStrengthIndex, dqs + candlestickStrengthIndex + dqs, true},
		{StochasticMomentumIndex, dqs + stochasticMomentumIndex + dqs, true},
		{DoubleSmoothedStochastic, dqs + doubleSmoothedStochastic + dqs, true},
		{DirectionalTrendIndex, dqs + directionalTrendIndex + dqs, true},
		{TickVolumeIndicator, dqs + tickVolumeIndicator + dqs, true},
		{SlopeDivergenceTsiFilter, dqs + slopeDivergenceTsiFilter + dqs, true},
		{AdxTypeFilter, dqs + adxTypeFilter + dqs, true},
		{NonambiguousTrendFilter, dqs + nonambiguousTrendFilter + dqs, true},
		// ── boundary ──────────────────────────────────────────────────────────
		{zero, "\"unknown\"", false},
		{zero, "\"foobar\"", false},
	}

	for _, tt := range tests {
		exp := tt.i
		bs := []byte(tt.json)

		var act Identifier

		err := act.UnmarshalJSON(bs)
		if err != nil && tt.succeeded {
			t.Errorf("UnmarshalJSON('%v'): expected success '%v', got error %v", tt.json, exp, err)

			continue
		}

		if err == nil && !tt.succeeded {
			t.Errorf("MarshalJSON('%v'): expected error, got success", tt.json)

			continue
		}

		if exp != act {
			t.Errorf("MarshalJSON('%v'): expected '%v', actual '%v'", tt.json, exp, act)
		}
	}
}
