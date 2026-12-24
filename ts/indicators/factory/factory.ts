import { BartelsPeriodicityScore } from "../lars-von-thienen/bartels-periodicity-score/bartels-periodicity-score.js";
import { defaultParams as defaultLvtBartelsPeriodicityScoreParams } from "../lars-von-thienen/bartels-periodicity-score/params.js";
import { CompleteCycleScanner } from "../lars-von-thienen/complete-cycle-scanner/complete-cycle-scanner.js";
import { defaultParams as defaultLvtCompleteCycleScannerParams } from "../lars-von-thienen/complete-cycle-scanner/params.js";
import { CompositeCycle } from "../lars-von-thienen/composite-cycle/composite-cycle.js";
import { defaultParams as defaultLvtCompositeCycleParams } from "../lars-von-thienen/composite-cycle/params.js";
import { CyclePhaseScore } from "../lars-von-thienen/cycle-phase-score/cycle-phase-score.js";
import { defaultParams as defaultLvtCyclePhaseScoreParams } from "../lars-von-thienen/cycle-phase-score/params.js";
import { CyclePolarity } from "../lars-von-thienen/cycle-polarity/cycle-polarity.js";
import { defaultParams as defaultLvtCyclePolarityParams } from "../lars-von-thienen/cycle-polarity/params.js";
import { CycleStrength } from "../lars-von-thienen/cycle-strength/cycle-strength.js";
import { defaultParams as defaultLvtCycleStrengthParams } from "../lars-von-thienen/cycle-strength/params.js";
import { CycleSwingMomentum } from "../lars-von-thienen/cycle-swing-momentum/cycle-swing-momentum.js";
import { defaultParams as defaultLvtCycleSwingMomentumParams } from "../lars-von-thienen/cycle-swing-momentum/params.js";
import { CyclicSmoothedRelativeStrengthIndex } from "../lars-von-thienen/cyclic-smoothed-relative-strength-index/cyclic-smoothed-relative-strength-index.js";
import { defaultParams as defaultLvtCyclicSmoothedRelativeStrengthIndexParams } from "../lars-von-thienen/cyclic-smoothed-relative-strength-index/params.js";
import { DetrendedRhythmOscillators } from "../lars-von-thienen/detrended-rhythm-oscillators/detrended-rhythm-oscillators.js";
import { defaultParams as defaultLvtDetrendedRhythmOscillatorsParams } from "../lars-von-thienen/detrended-rhythm-oscillators/params.js";
import { DominantMarketVibration } from "../lars-von-thienen/dominant-market-vibration/dominant-market-vibration.js";
import { defaultParams as defaultLvtDominantMarketVibrationParams } from "../lars-von-thienen/dominant-market-vibration/params.js";
import { DynamicCycleExplorer } from "../lars-von-thienen/dynamic-cycle-explorer/dynamic-cycle-explorer.js";
import { defaultParams as defaultLvtDynamicCycleExplorerParams } from "../lars-von-thienen/dynamic-cycle-explorer/params.js";
import { GoertzelCycleSpectrum } from "../lars-von-thienen/goertzel-cycle-spectrum/goertzel-cycle-spectrum.js";
import { defaultParams as defaultLvtGoertzelCycleSpectrumParams } from "../lars-von-thienen/goertzel-cycle-spectrum/params.js";
import { HodrickPrescottSmoothingAndDetrending } from "../lars-von-thienen/hodrick-prescott-smoothing-and-detrending/hodrick-prescott-smoothing-and-detrending.js";
import { defaultParams as defaultLvtHodrickPrescottSmoothingAndDetrendingParams } from "../lars-von-thienen/hodrick-prescott-smoothing-and-detrending/params.js";
import { MetonicRelativeStrengthIndex } from "../lars-von-thienen/metonic-relative-strength-index/metonic-relative-strength-index.js";
import { defaultParams as defaultLvtMetonicRelativeStrengthIndexParams } from "../lars-von-thienen/metonic-relative-strength-index/params.js";
import { MetonicSentimentIndex } from "../lars-von-thienen/metonic-sentiment-index/metonic-sentiment-index.js";
import { defaultParams as defaultLvtMetonicSentimentIndexParams } from "../lars-von-thienen/metonic-sentiment-index/params.js";
import { MetonicWilliamsPercentR } from "../lars-von-thienen/metonic-williams-percent-r/metonic-williams-percent-r.js";
import { defaultParams as defaultLvtMetonicWilliamsPercentRParams } from "../lars-von-thienen/metonic-williams-percent-r/params.js";
import { PhasingOscillator } from "../lars-von-thienen/phasing-oscillator/phasing-oscillator.js";
import { defaultParams as defaultLvtPhasingOscillatorParams } from "../lars-von-thienen/phasing-oscillator/params.js";
import { LarsVonThienenZeroLagExponentialMovingAverage } from "../lars-von-thienen/zero-lag-exponential-moving-average/zero-lag-exponential-moving-average.js";
import { defaultParams as defaultLvtLarsVonThienenZeroLagExponentialMovingAverageParams } from "../lars-von-thienen/zero-lag-exponential-moving-average/params.js";
/**
 * Factory that maps an {@link IndicatorIdentifier} and a plain-object parameter
 * bag to a fully constructed {@link Indicator} instance, so callers don't need
 * to import every indicator module directly.
 *
 * For indicators with **Length / SmoothingFactor** constructor variants the
 * factory auto-detects which to use: if the params object contains a
 * `smoothingFactor` key (or `fastLimitSmoothingFactor`/`slowLimitSmoothingFactor`
 * for MAMA, `fastestSmoothingFactor`/`slowestSmoothingFactor` for KAMA) the
 * SmoothingFactor variant is used; otherwise the Length variant.
 *
 * For indicators with **default / fromParams** static factories: if params is
 * `undefined` or an empty object `{}`, `default()` is called; otherwise
 * `fromParams(params)`.
 *
 * @module
 */

import { type Indicator } from '../core/indicator.js';
import { IndicatorIdentifier } from '../core/indicator-identifier.js';

// ── common ──────────────────────────────────────────────────────────────────
import { SimpleMovingAverage } from '../common/simple-moving-average/simple-moving-average.js';
import { defaultParams as defaultSmaParams } from '../common/simple-moving-average/params.js';
import { WeightedMovingAverage } from '../common/weighted-moving-average/weighted-moving-average.js';
import { defaultParams as defaultWmaParams } from '../common/weighted-moving-average/params.js';
import { TriangularMovingAverage } from '../common/triangular-moving-average/triangular-moving-average.js';
import { defaultParams as defaultTrimaParams } from '../common/triangular-moving-average/params.js';
import { ExponentialMovingAverage } from '../common/exponential-moving-average/exponential-moving-average.js';
import { defaultLengthParams as defaultEmaLengthParams } from '../common/exponential-moving-average/params.js';
import { Momentum } from '../common/momentum/momentum.js';
import { defaultParams as defaultMomentumParams } from '../common/momentum/params.js';
import { RateOfChange } from '../common/rate-of-change/rate-of-change.js';
import { defaultParams as defaultRocParams } from '../common/rate-of-change/params.js';
import { RateOfChangePercent } from '../common/rate-of-change-percent/rate-of-change-percent.js';
import { defaultParams as defaultRocpParams } from '../common/rate-of-change-percent/params.js';
import { RateOfChangeRatio } from '../common/rate-of-change-ratio/rate-of-change-ratio.js';
import { defaultParams as defaultRocrParams } from '../common/rate-of-change-ratio/params.js';
import { Variance } from '../common/variance/variance.js';
import { defaultParams as defaultVarianceParams } from '../common/variance/params.js';
import { StandardDeviation } from '../common/standard-deviation/standard-deviation.js';
import { defaultParams as defaultStdDevParams } from '../common/standard-deviation/params.js';
import { LinearRegression } from '../common/linear-regression/linear-regression.js';
import { defaultParams as defaultLinregParams } from '../common/linear-regression/params.js';
import { PearsonsCorrelationCoefficient } from '../common/pearsons-correlation-coefficient/pearsons-correlation-coefficient.js';
import { defaultParams as defaultCorrelParams } from '../common/pearsons-correlation-coefficient/params.js';
import { AbsolutePriceOscillator } from '../common/absolute-price-oscillator/absolute-price-oscillator.js';
import { defaultParams as defaultApoParams } from '../common/absolute-price-oscillator/params.js';

// ── arnaud-legoux ───────────────────────────────────────────────────────────
import { ArnaudLegouxMovingAverage } from '../arnaud-legoux/arnaud-legoux-moving-average/arnaud-legoux-moving-average.js';
import { defaultParams as defaultAlmaParams } from '../arnaud-legoux/arnaud-legoux-moving-average/params.js';

// ── donald-lambert ──────────────────────────────────────────────────────────
import { CommodityChannelIndex } from '../donald-lambert/commodity-channel-index/commodity-channel-index.js';
import { defaultParams as defaultCciParams } from '../donald-lambert/commodity-channel-index/params.js';

// ── gene-quong ──────────────────────────────────────────────────────────────
import { MoneyFlowIndex } from '../gene-quong/money-flow-index/money-flow-index.js';
import { defaultParams as defaultMfiParams } from '../gene-quong/money-flow-index/params.js';

// ── george-lane ─────────────────────────────────────────────────────────────
import { Stochastic } from '../george-lane/stochastic/stochastic.js';
import { defaultParams as defaultStochParams } from '../george-lane/stochastic/params.js';

// ── gerald-appel ────────────────────────────────────────────────────────────
import { PercentagePriceOscillator } from '../gerald-appel/percentage-price-oscillator/percentage-price-oscillator.js';
import { defaultParams as defaultPpoParams } from '../gerald-appel/percentage-price-oscillator/params.js';
import { MovingAverageConvergenceDivergence } from '../gerald-appel/moving-average-convergence-divergence/moving-average-convergence-divergence.js';

// ── igor-livshin ────────────────────────────────────────────────────────────
import { BalanceOfPower } from '../igor-livshin/balance-of-power/balance-of-power.js';

// ── jack-hutson ─────────────────────────────────────────────────────────────
import { TripleExponentialMovingAverageOscillator } from '../jack-hutson/triple-exponential-moving-average-oscillator/triple-exponential-moving-average-oscillator.js';
import { defaultParams as defaultTrixParams } from '../jack-hutson/triple-exponential-moving-average-oscillator/params.js';

// ── john-bollinger ──────────────────────────────────────────────────────────
import { BollingerBands } from '../john-bollinger/bollinger-bands/bollinger-bands.js';
import { defaultParams as defaultBbParams } from '../john-bollinger/bollinger-bands/params.js';
import { BollingerBandsTrend } from '../john-bollinger/bollinger-bands-trend/bollinger-bands-trend.js';
import { defaultParams as defaultBbtrendParams } from '../john-bollinger/bollinger-bands-trend/params.js';

// ── john-ehlers ─────────────────────────────────────────────────────────────
import { MesaAdaptiveMovingAverage } from '../john-ehlers/mesa-adaptive-moving-average/mesa-adaptive-moving-average.js';
import { defaultLengthParams as defaultMamaLengthParams, defaultSmoothingFactorParams as defaultMamaSfParams } from '../john-ehlers/mesa-adaptive-moving-average/params.js';
import { FractalAdaptiveMovingAverage } from '../john-ehlers/fractal-adaptive-moving-average/fractal-adaptive-moving-average.js';
import { defaultParams as defaultFramaParams } from '../john-ehlers/fractal-adaptive-moving-average/params.js';
import { DominantCycle } from '../john-ehlers/dominant-cycle/dominant-cycle.js';
import { SuperSmoother } from '../john-ehlers/super-smoother/super-smoother.js';
import { defaultParams as defaultSsParams } from '../john-ehlers/super-smoother/params.js';
import { CenterOfGravityOscillator } from '../john-ehlers/center-of-gravity-oscillator/center-of-gravity-oscillator.js';
import { defaultParams as defaultCogParams } from '../john-ehlers/center-of-gravity-oscillator/params.js';
import { CyberCycle } from '../john-ehlers/cyber-cycle/cyber-cycle.js';
import { defaultLengthParams as defaultCcLengthParams } from '../john-ehlers/cyber-cycle/length-params.js';
import { defaultSmoothingFactorParams as defaultCcSfParams } from '../john-ehlers/cyber-cycle/smoothing-factor-params.js';
import { InstantaneousTrendLine } from '../john-ehlers/instantaneous-trend-line/instantaneous-trend-line.js';
import { defaultLengthParams as defaultItlLengthParams } from '../john-ehlers/instantaneous-trend-line/length-params.js';
import { defaultSmoothingFactorParams as defaultItlSfParams } from '../john-ehlers/instantaneous-trend-line/smoothing-factor-params.js';
import { ZeroLagExponentialMovingAverage } from '../john-ehlers/zero-lag-exponential-moving-average/zero-lag-exponential-moving-average.js';
import { defaultParams as defaultZemaParams } from '../john-ehlers/zero-lag-exponential-moving-average/params.js';
import { ZeroLagErrorCorrectingExponentialMovingAverage } from '../john-ehlers/zero-lag-error-correcting-exponential-moving-average/zero-lag-error-correcting-exponential-moving-average.js';
import {
    defaultLengthParams as defaultZecemaLengthParams,
    defaultSmoothingFactorParams as defaultZecemaSfParams,
} from '../john-ehlers/zero-lag-error-correcting-exponential-moving-average/params.js';
import { RoofingFilter } from '../john-ehlers/roofing-filter/roofing-filter.js';
import { defaultParams as defaultRoofParams } from '../john-ehlers/roofing-filter/params.js';
import { SineWave } from '../john-ehlers/sine-wave/sine-wave.js';
import { HilbertTransformerInstantaneousTrendLine } from '../john-ehlers/hilbert-transformer-instantaneous-trend-line/hilbert-transformer-instantaneous-trend-line.js';
import { TrendCycleMode } from '../john-ehlers/trend-cycle-mode/trend-cycle-mode.js';
import { CoronaSpectrum } from '../john-ehlers/corona-spectrum/corona-spectrum.js';
import { CoronaSignalToNoiseRatio } from '../john-ehlers/corona-signal-to-noise-ratio/corona-signal-to-noise-ratio.js';
import { CoronaSwingPosition } from '../john-ehlers/corona-swing-position/corona-swing-position.js';
import { CoronaTrendVigor } from '../john-ehlers/corona-trend-vigor/corona-trend-vigor.js';
import { AutoCorrelationIndicator } from '../john-ehlers/auto-correlation-indicator/auto-correlation-indicator.js';
import { AutoCorrelationPeriodogram } from '../john-ehlers/auto-correlation-periodogram/auto-correlation-periodogram.js';
import { CombBandPassSpectrum } from '../john-ehlers/comb-band-pass-spectrum/comb-band-pass-spectrum.js';
import { DiscreteFourierTransformSpectrum } from '../john-ehlers/discrete-fourier-transform-spectrum/discrete-fourier-transform-spectrum.js';
import { TransformedDiscreteFourierTransformSpectrum } from '../john-ehlers/transformed-discrete-fourier-transform-spectrum/transformed-discrete-fourier-transform-spectrum.js';
import { AutoCorrelationHeatmap } from '../john-ehlers/auto-correlation-heatmap/auto-correlation-heatmap.js';
import { RoofedAutoCorrelationHeatmap } from '../john-ehlers/roofed-auto-correlation-heatmap/roofed-auto-correlation-heatmap.js';
import { FilterBankSpectrum } from '../john-ehlers/filter-bank-spectrum/filter-bank-spectrum.js';
import { GriffithsSpectrum } from '../john-ehlers/griffiths-spectrum/griffiths-spectrum.js';
import { GriffithsDominantCycle } from '../john-ehlers/griffiths-dominant-cycle/griffiths-dominant-cycle.js';
import { GriffithsPredictor } from '../john-ehlers/griffiths-predictor/griffiths-predictor.js';
import { FourierSeriesAnalysis } from '../john-ehlers/fourier-series-analysis/fourier-series-analysis.js';
import { AmDetector } from '../john-ehlers/am-detector/am-detector.js';
import { FmDemodulator } from '../john-ehlers/fm-demodulator/fm-demodulator.js';
import { BandPassIndicator } from '../john-ehlers/band-pass-indicator/band-pass-indicator.js';
import { Decycler } from '../john-ehlers/decycler/decycler.js';
import { DecyclerOscillator } from '../john-ehlers/decycler-oscillator/decycler-oscillator.js';
import { HurstCoefficient } from '../john-ehlers/hurst-coefficient/hurst-coefficient.js';
import { EmpiricalModeDecomposition } from '../john-ehlers/empirical-mode-decomposition/empirical-mode-decomposition.js';
import { DeviationScaledMovingAverage } from '../john-ehlers/deviation-scaled-moving-average/deviation-scaled-moving-average.js';
import { DeviationScaledOscillator } from '../john-ehlers/deviation-scaled-oscillator/deviation-scaled-oscillator.js';
import { UltimateSmoother } from '../john-ehlers/ultimate-smoother/ultimate-smoother.js';
import { UltimateOscillator as EhlersUltimateOscillator } from '../john-ehlers/ultimate-oscillator/ultimate-oscillator.js';
import { UltimateBands } from '../john-ehlers/ultimate-bands/ultimate-bands.js';
import { UltimateChannel } from '../john-ehlers/ultimate-channel/ultimate-channel.js';
import { UltimateStrengthIndex } from '../john-ehlers/ultimate-strength-index/ultimate-strength-index.js';
import { UniversalOscillator } from '../john-ehlers/universal-oscillator/universal-oscillator.js';
import { SyntheticOscillator } from '../john-ehlers/synthetic-oscillator/synthetic-oscillator.js';
import { ElegantOscillator } from '../john-ehlers/elegant-oscillator/elegant-oscillator.js';
import { CyberneticOscillator } from '../john-ehlers/cybernetic-oscillator/cybernetic-oscillator.js';
import { Reflex } from '../john-ehlers/reflex/reflex.js';
import { Trendflex } from '../john-ehlers/trendflex/trendflex.js';
import { ProjectedMovingAverage } from '../john-ehlers/projected-moving-average/projected-moving-average.js';
import { LaguerreFilter } from '../john-ehlers/laguerre-filter/laguerre-filter.js';
import { LaguerreOscillator } from '../john-ehlers/laguerre-oscillator/laguerre-oscillator.js';
import { MovingAverageDifference } from '../john-ehlers/moving-average-difference/moving-average-difference.js';
import { MovingAverageDifferenceHann } from '../john-ehlers/moving-average-difference-hann/moving-average-difference-hann.js';
import { AutoCorrelationReversals } from '../john-ehlers/auto-correlation-reversals/auto-correlation-reversals.js';
import { CorrelationAngle } from '../john-ehlers/correlation-angle/correlation-angle.js';
import { CorrelationTrend } from '../john-ehlers/correlation-trend/correlation-trend.js';
import { VossPredictiveFilter } from '../john-ehlers/voss-predictive-filter/voss-predictive-filter.js';
import { RecursiveMedianFilter } from '../john-ehlers/recursive-median-filter/recursive-median-filter.js';
import { MedianAverageAdaptiveFilter } from '../john-ehlers/median-average-adaptive-filter/median-average-adaptive-filter.js';
import { AutoTuneFilter } from '../john-ehlers/autotune-filter/autotune-filter.js';
import { OneEuroFilter } from '../john-ehlers/one-euro-filter/one-euro-filter.js';
import { SuperPassbandFilter } from '../john-ehlers/super-passband-filter/super-passband-filter.js';
import { TruncatedBandpassFilter } from '../john-ehlers/truncated-bandpass-filter/truncated-bandpass-filter.js';
import { JackAndJill } from '../john-ehlers/jack-and-jill/jack-and-jill.js';
import { QuotientTransform } from '../john-ehlers/quotient-transform/quotient-transform.js';
import { ReversionIndex } from '../john-ehlers/reversion-index/reversion-index.js';
import { RelativeVigorIndex } from '../john-ehlers/relative-vigor-index/relative-vigor-index.js';
import { ContinuationIndex } from '../john-ehlers/continuation-index/continuation-index.js';
import { EvenBetterSinewave } from '../john-ehlers/even-better-sinewave/even-better-sinewave.js';
import { HilbertTransformerIndicator } from '../john-ehlers/hilbert-transformer-indicator/hilbert-transformer-indicator.js';
import { MesaStochastic } from '../john-ehlers/mesa-stochastic/mesa-stochastic.js';
import { SwissArmyKnife } from '../john-ehlers/swiss-army-knife/swiss-army-knife.js';
import { FisherAdaptiveRelativeStrengthIndex } from '../john-ehlers/fisher-adaptive-relative-strength-index/fisher-adaptive-relative-strength-index.js';
import { FisherDeviationScaledOscillator } from '../john-ehlers/fisher-deviation-scaled-oscillator/fisher-deviation-scaled-oscillator.js';
import { InverseFisherAdaptiveStochastic } from '../john-ehlers/inverse-fisher-adaptive-stochastic/inverse-fisher-adaptive-stochastic.js';
import { InverseFisherCyberCycle } from '../john-ehlers/inverse-fisher-cyber-cycle/inverse-fisher-cyber-cycle.js';
import { DirectionalMovementHann } from '../john-ehlers/directional-movement-hann/directional-movement-hann.js';
import { RsiHann } from '../john-ehlers/rsi-hann/rsi-hann.js';
import { RsiNet } from '../john-ehlers/rsi-net/rsi-net.js';
import { RocketRsi } from '../john-ehlers/rocket-rsi/rocket-rsi.js';
import { MyRsi } from '../john-ehlers/my-rsi/my-rsi.js';
import { ModifiedRelativeStrengthIndex } from '../john-ehlers/modified-relative-strength-index/modified-relative-strength-index.js';
import { AdaptiveRelativeStrengthIndex } from '../john-ehlers/adaptive-relative-strength-index/adaptive-relative-strength-index.js';
import { AdaptiveStochastic } from '../john-ehlers/adaptive-stochastic/adaptive-stochastic.js';
import { AdaptiveBandPassIndicator } from '../john-ehlers/adaptive-band-pass-indicator/adaptive-band-pass-indicator.js';
import { AdaptiveCommodityChannelIndex } from '../john-ehlers/adaptive-commodity-channel-index/adaptive-commodity-channel-index.js';
import { SwamiCommodityChannelIndex } from '../john-ehlers/swami-commodity-channel-index/swami-commodity-channel-index.js';
import { SwamiRelativeStrengthIndex } from '../john-ehlers/swami-relative-strength-index/swami-relative-strength-index.js';
import { SwamiStochastic } from '../john-ehlers/swami-stochastic/swami-stochastic.js';
import { SwamiAroon } from '../john-ehlers/swami-aroon/swami-aroon.js';
import { SwamiConvolution } from '../john-ehlers/swami-convolution/swami-convolution.js';
import { SwamiMarketMode } from '../john-ehlers/swami-market-mode/swami-market-mode.js';
import { SwamiSwingWave } from '../john-ehlers/swami-swing-wave/swami-swing-wave.js';
import { ReverseEma } from '../john-ehlers/reverse-ema/reverse-ema.js';
import { AdaptiveSuperSmoother } from '../john-ehlers/adaptive-super-smoother/adaptive-super-smoother.js';

// ── joseph-granville ────────────────────────────────────────────────────────
import { OnBalanceVolume } from '../joseph-granville/on-balance-volume/on-balance-volume.js';

// ── larry-williams ──────────────────────────────────────────────────────────
import { WilliamsPercentR } from '../larry-williams/williams-percent-r/williams-percent-r.js';
import { UltimateOscillator } from '../larry-williams/ultimate-oscillator/ultimate-oscillator.js';

// ── manfred-dürschner ───────────────────────────────────────────────────────
import { NewMovingAverage } from '../manfred-dürschner/new-moving-average/new-moving-average.js';
import { defaultParams as defaultNmaParams } from '../manfred-dürschner/new-moving-average/params.js';

// ── marc-chaikin ────────────────────────────────────────────────────────────
import { AdvanceDecline } from '../marc-chaikin/advance-decline/advance-decline.js';
import { AdvanceDeclineOscillator } from '../marc-chaikin/advance-decline-oscillator/advance-decline-oscillator.js';
import { defaultParams as defaultAdoscParams } from '../marc-chaikin/advance-decline-oscillator/params.js';

// ── mark-jurik ──────────────────────────────────────────────────────────────
import { JurikMovingAverage } from '../mark-jurik/jurik-moving-average/jurik-moving-average.js';
import { defaultParams as defaultJmaParams } from '../mark-jurik/jurik-moving-average/params.js';
import { JurikCompositeFractalBehaviorIndex } from '../mark-jurik/jurik-composite-fractal-behavior-index/jurik-composite-fractal-behavior-index.js';
import { defaultParams as defaultCfbParams } from '../mark-jurik/jurik-composite-fractal-behavior-index/params.js';
import { JurikZeroLagVelocity } from '../mark-jurik/jurik-zero-lag-velocity/jurik-zero-lag-velocity.js';
import { defaultParams as defaultVelParams } from '../mark-jurik/jurik-zero-lag-velocity/params.js';
import { JurikRelativeTrendStrengthIndex } from '../mark-jurik/jurik-relative-trend-strength-index/jurik-relative-trend-strength-index.js';
import { defaultParams as defaultRsxParams } from '../mark-jurik/jurik-relative-trend-strength-index/params.js';
import { JurikDirectionalMovementIndex } from '../mark-jurik/jurik-directional-movement-index/jurik-directional-movement-index.js';
import { defaultParams as defaultDmxParams } from '../mark-jurik/jurik-directional-movement-index/params.js';
import { JurikTurningPointOscillator } from '../mark-jurik/jurik-turning-point-oscillator/jurik-turning-point-oscillator.js';
import { defaultParams as defaultJtpoParams } from '../mark-jurik/jurik-turning-point-oscillator/params.js';
import { JurikAdaptiveRelativeTrendStrengthIndex } from '../mark-jurik/jurik-adaptive-relative-trend-strength-index/jurik-adaptive-relative-trend-strength-index.js';
import { defaultParams as defaultJarsxParams } from '../mark-jurik/jurik-adaptive-relative-trend-strength-index/params.js';
import { JurikAdaptiveZeroLagVelocity } from '../mark-jurik/jurik-adaptive-zero-lag-velocity/jurik-adaptive-zero-lag-velocity.js';
import { defaultParams as defaultJavelParams } from '../mark-jurik/jurik-adaptive-zero-lag-velocity/params.js';
import { JurikCommodityChannelIndex } from '../mark-jurik/jurik-commodity-channel-index/jurik-commodity-channel-index.js';
import { defaultParams as defaultJccxParams } from '../mark-jurik/jurik-commodity-channel-index/params.js';
import { JurikFractalAdaptiveZeroLagVelocity } from '../mark-jurik/jurik-fractal-adaptive-zero-lag-velocity/jurik-fractal-adaptive-zero-lag-velocity.js';
import { defaultParams as defaultJvelcfbParams } from '../mark-jurik/jurik-fractal-adaptive-zero-lag-velocity/params.js';
import { JurikWaveletSampler } from '../mark-jurik/jurik-wavelet-sampler/jurik-wavelet-sampler.js';
import { defaultParams as defaultWavParams } from '../mark-jurik/jurik-wavelet-sampler/params.js';

// ── patrick-mulloy ──────────────────────────────────────────────────────────
import { DoubleExponentialMovingAverage } from '../patrick-mulloy/double-exponential-moving-average/double-exponential-moving-average.js';
import { defaultLengthParams as defaultDemaLengthParams } from '../patrick-mulloy/double-exponential-moving-average/params.js';
import { TripleExponentialMovingAverage } from '../patrick-mulloy/triple-exponential-moving-average/triple-exponential-moving-average.js';
import { defaultLengthParams as defaultTemaLengthParams } from '../patrick-mulloy/triple-exponential-moving-average/params.js';

// ── perry-kaufman ───────────────────────────────────────────────────────────
import { KaufmanAdaptiveMovingAverage } from '../perry-kaufman/kaufman-adaptive-moving-average/kaufman-adaptive-moving-average.js';
import { defaultLengthParams as defaultKamaLengthParams, defaultSmoothingFactorParams as defaultKamaSfParams } from '../perry-kaufman/kaufman-adaptive-moving-average/params.js';

// ── tim-tillson ─────────────────────────────────────────────────────────────
import { T2ExponentialMovingAverage } from '../tim-tillson/t2-exponential-moving-average/t2-exponential-moving-average.js';
import { defaultLengthParams as defaultT2LengthParams, defaultSmoothingFactorParams as defaultT2SfParams } from '../tim-tillson/t2-exponential-moving-average/params.js';
import { T3ExponentialMovingAverage } from '../tim-tillson/t3-exponential-moving-average/t3-exponential-moving-average.js';
import { defaultLengthParams as defaultT3LengthParams, defaultSmoothingFactorParams as defaultT3SfParams } from '../tim-tillson/t3-exponential-moving-average/params.js';

// ── tushar-chande ───────────────────────────────────────────────────────────
import { ChandeMomentumOscillator } from '../tushar-chande/chande-momentum-oscillator/chande-momentum-oscillator.js';
import { defaultParams as defaultCmoParams } from '../tushar-chande/chande-momentum-oscillator/params.js';
import { StochasticRelativeStrengthIndex } from '../tushar-chande/stochastic-relative-strength-index/stochastic-relative-strength-index.js';
import { defaultParams as defaultStochRsiParams } from '../tushar-chande/stochastic-relative-strength-index/params.js';
import { Aroon } from '../tushar-chande/aroon/aroon.js';
import { defaultParams as defaultAroonParams } from '../tushar-chande/aroon/params.js';

// ── vladimir-kravchuk ───────────────────────────────────────────────────────
import { AdaptiveTrendAndCycleFilter } from '../vladimir-kravchuk/adaptive-trend-and-cycle-filter/adaptive-trend-and-cycle-filter.js';

// ── welles-wilder ───────────────────────────────────────────────────────────
import { TrueRange } from '../welles-wilder/true-range/true-range.js';
import { AverageTrueRange } from '../welles-wilder/average-true-range/average-true-range.js';
import { NormalizedAverageTrueRange } from '../welles-wilder/normalized-average-true-range/normalized-average-true-range.js';
import { DirectionalMovementPlus } from '../welles-wilder/directional-movement-plus/directional-movement-plus.js';
import { DirectionalMovementMinus } from '../welles-wilder/directional-movement-minus/directional-movement-minus.js';
import { DirectionalIndicatorPlus } from '../welles-wilder/directional-indicator-plus/directional-indicator-plus.js';
import { DirectionalIndicatorMinus } from '../welles-wilder/directional-indicator-minus/directional-indicator-minus.js';
import { DirectionalMovementIndex } from '../welles-wilder/directional-movement-index/directional-movement-index.js';
import { AverageDirectionalMovementIndex } from '../welles-wilder/average-directional-movement-index/average-directional-movement-index.js';
import { AverageDirectionalMovementIndexRating } from '../welles-wilder/average-directional-movement-index-rating/average-directional-movement-index-rating.js';
import { RelativeStrengthIndex } from '../welles-wilder/relative-strength-index/relative-strength-index.js';
import { defaultParams as defaultRsiParams } from '../welles-wilder/relative-strength-index/params.js';
import { ParabolicStopAndReverse } from '../welles-wilder/parabolic-stop-and-reverse/parabolic-stop-and-reverse.js';

// ── custom ──────────────────────────────────────────────────────────────────
import { GoertzelSpectrum } from '../custom/goertzel-spectrum/goertzel-spectrum.js';
import { MaximumEntropySpectrum } from '../custom/maximum-entropy-spectrum/maximum-entropy-spectrum.js';

// ── jean-philippe poton ─────────────────────────────────────────────────────
import { FractalDimensionIndex } from '../jean-philippe-poton/fractal-dimension-index/fractal-dimension-index.js';
import { defaultParams as defaultFdiParams } from '../jean-philippe-poton/fractal-dimension-index/params.js';
import { FractalGraphDimensionIndex } from '../jean-philippe-poton/fractal-graph-dimension-index/fractal-graph-dimension-index.js';
import { defaultParams as defaultFgdiParams } from '../jean-philippe-poton/fractal-graph-dimension-index/params.js';
import { FractalAdaptiveSimpleMovingAverage } from '../jean-philippe-poton/fractal-adaptive-simple-moving-average/fractal-adaptive-simple-moving-average.js';
import { defaultParams as defaultFrasmaParams } from '../jean-philippe-poton/fractal-adaptive-simple-moving-average/params.js';
import { FractalAdaptiveSimpleMovingAverage2 } from '../jean-philippe-poton/fractal-adaptive-simple-moving-average-2/fractal-adaptive-simple-moving-average-2.js';
import { defaultParams as defaultFrasma2Params } from '../jean-philippe-poton/fractal-adaptive-simple-moving-average-2/params.js';
import { RescaledFractalAdaptiveSimpleMovingAverage } from '../jean-philippe-poton/rescaled-fractal-adaptive-simple-moving-average/rescaled-fractal-adaptive-simple-moving-average.js';
import { defaultParams as defaultRsfrasmaParams } from '../jean-philippe-poton/rescaled-fractal-adaptive-simple-moving-average/params.js';
import { FractalBands } from '../jean-philippe-poton/fractal-bands/fractal-bands.js';
import { defaultParams as defaultFbanParams } from '../jean-philippe-poton/fractal-bands/params.js';
import { FractalBandsHybrideAdaptive } from '../jean-philippe-poton/fractal-bands-hybride-adaptive/fractal-bands-hybride-adaptive.js';
import { defaultParams as defaultFbanhaParams } from '../jean-philippe-poton/fractal-bands-hybride-adaptive/params.js';
import { FractionalBands } from '../jean-philippe-poton/fractional-bands/fractional-bands.js';
import { HurstDifference } from '../jean-philippe-poton/hurst-difference/hurst-difference.js';
import { defaultParams as defaultFctbanParams } from '../jean-philippe-poton/fractional-bands/params.js';
import { defaultParams as defaultHurdifParams } from '../jean-philippe-poton/hurst-difference/params.js';

// ── doug schaff ─────────────────────────────────────────────────────────────
import { SchaffTrendCycle } from '../doug-schaff/schaff-trend-cycle/schaff-trend-cycle.js';
import { defaultParams as defaultStcParams } from '../doug-schaff/schaff-trend-cycle/params.js';

// ── don mak ─────────────────────────────────────────────────────────────────
import { AdaptiveExponentialMovingAverage } from '../don-mak/adaptive-exponential-moving-average/adaptive-exponential-moving-average.js';
import { defaultParams as defaultAemaParams } from '../don-mak/adaptive-exponential-moving-average/params.js';
import { InstantaneousSineWavePeriod } from '../don-mak/instantaneous-sine-wave-period/instantaneous-sine-wave-period.js';
import { defaultParams as defaultIswpParams } from '../don-mak/instantaneous-sine-wave-period/params.js';
import { PolynomialFitDerivative } from '../don-mak/polynomial-fit-derivative/polynomial-fit-derivative.js';
import { defaultParams as defaultPfdParams } from '../don-mak/polynomial-fit-derivative/params.js';
import { MexicanHatWavelet } from '../don-mak/mexican-hat-wavelet/mexican-hat-wavelet.js';
import { defaultParams as defaultMhwParams } from '../don-mak/mexican-hat-wavelet/params.js';
import { SincWaveletBandpass } from '../don-mak/sinc-wavelet-bandpass/sinc-wavelet-bandpass.js';
import { defaultParams as defaultSwbParams } from '../don-mak/sinc-wavelet-bandpass/params.js';
import { ModifiedExponentialMovingAverage } from '../don-mak/modified-exponential-moving-average/modified-exponential-moving-average.js';
import { VelocityCorrectedExponentialMovingAverage } from '../don-mak/velocity-corrected-exponential-moving-average/velocity-corrected-exponential-moving-average.js';
import { PolynomialForecast } from '../don-mak/polynomial-forecast/polynomial-forecast.js';
import { ParabolicVertex } from '../don-mak/parabolic-vertex/parabolic-vertex.js';
import { CubicVertex } from '../don-mak/cubic-vertex/cubic-vertex.js';
import { QuantumPriceLevels } from '../raymond-lee/quantum-price-levels/quantum-price-levels.js';
import { MovingMiniMax } from '../zurab-silagadze/moving-mini-max/moving-mini-max.js';
import { defaultParams as defaultMemaParams } from '../don-mak/modified-exponential-moving-average/params.js';
import { defaultParams as defaultVcemaParams } from '../don-mak/velocity-corrected-exponential-moving-average/params.js';
import { defaultParams as defaultPofParams } from '../don-mak/polynomial-forecast/params.js';
import { defaultParams as defaultPvtxParams } from '../don-mak/parabolic-vertex/params.js';
import { defaultParams as defaultCvtxParams } from '../don-mak/cubic-vertex/params.js';
import { defaultParams as defaultQplParams } from '../raymond-lee/quantum-price-levels/params.js';
import { defaultParams as defaultMmmParams } from '../zurab-silagadze/moving-mini-max/params.js';
import { TrueStrengthIndex } from '../william-blau/true-strength-index/true-strength-index.js';
import { defaultParams as defaultTsiParams } from '../william-blau/true-strength-index/params.js';
import { ErgodicOscillator } from '../william-blau/ergodic-oscillator/ergodic-oscillator.js';
import { defaultParams as defaultErgodicParams } from '../william-blau/ergodic-oscillator/params.js';
import { MeanDeviationIndex } from '../william-blau/mean-deviation-index/mean-deviation-index.js';
import { defaultParams as defaultMdiParams } from '../william-blau/mean-deviation-index/params.js';
import { MacdIndex } from '../william-blau/macd-index/macd-index.js';
import { defaultParams as defaultMacdiParams } from '../william-blau/macd-index/params.js';
import { DoubleSmoothedMomenta } from '../william-blau/double-smoothed-momenta/double-smoothed-momenta.js';
import { defaultParams as defaultDmParams } from '../william-blau/double-smoothed-momenta/params.js';
import { CandlestickMomentumIndex } from '../william-blau/candlestick-momentum-index/candlestick-momentum-index.js';
import { defaultParams as defaultCmiParams } from '../william-blau/candlestick-momentum-index/params.js';
import { CandlestickStrengthIndex } from '../william-blau/candlestick-strength-index/candlestick-strength-index.js';
import { defaultParams as defaultCsiParams } from '../william-blau/candlestick-strength-index/params.js';
import { StochasticMomentumIndex } from '../william-blau/stochastic-momentum-index/stochastic-momentum-index.js';
import { defaultParams as defaultSmiParams } from '../william-blau/stochastic-momentum-index/params.js';
import { DoubleSmoothedStochastic } from '../william-blau/double-smoothed-stochastic/double-smoothed-stochastic.js';
import { defaultParams as defaultDssParams } from '../william-blau/double-smoothed-stochastic/params.js';
import { DirectionalTrendIndex } from '../william-blau/directional-trend-index/directional-trend-index.js';
import { defaultParams as defaultDtiParams } from '../william-blau/directional-trend-index/params.js';
import { TickVolumeIndicator } from '../william-blau/tick-volume-indicator/tick-volume-indicator.js';
import { defaultParams as defaultTviParams } from '../william-blau/tick-volume-indicator/params.js';
import { SlopeDivergenceTsiFilter } from '../william-blau/slope-divergence-tsi-filter/slope-divergence-tsi-filter.js';
import { defaultParams as defaultSdtsiParams } from '../william-blau/slope-divergence-tsi-filter/params.js';
import { AdxTypeFilter } from '../william-blau/adx-type-filter/adx-type-filter.js';
import { defaultParams as defaultAtfParams } from '../william-blau/adx-type-filter/params.js';
import { NonambiguousTrendFilter } from '../william-blau/nonambiguous-trend-filter/nonambiguous-trend-filter.js';
import { defaultParams as defaultNtfParams } from '../william-blau/nonambiguous-trend-filter/params.js';

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

/** Returns `true` when the param key is present in the object. */
function hasKey(params: Record<string, unknown>, key: string): boolean {
    return key in params;
}

/** Returns `true` when `params` is `undefined`, `null`, or `{}`. */
function isEmpty(params: Record<string, unknown> | undefined | null): boolean {
    if (params == null) return true;
    return Object.keys(params).length === 0;
}

// ---------------------------------------------------------------------------
// Factory
// ---------------------------------------------------------------------------

/**
 * Creates an indicator from its identifier and a plain params object.
 *
 * @param identifier - The indicator to create.
 * @param params     - Construction parameters (shape depends on the indicator).
 *                     Pass `undefined` or `{}` for default parameters.
 * @returns A fully constructed {@link Indicator}.
 * @throws  If the identifier is not supported or params are invalid.
 */
// eslint-disable-next-line @typescript-eslint/no-explicit-any
export function createIndicator(identifier: IndicatorIdentifier, params?: Record<string, any>): Indicator {
    const p = params ?? {};

    switch (identifier) {

        // ── common ──────────────────────────────────────────────────────

        case IndicatorIdentifier.SimpleMovingAverage:
            return new SimpleMovingAverage({ ...defaultSmaParams(), ...p });

        case IndicatorIdentifier.WeightedMovingAverage:
            return new WeightedMovingAverage({ ...defaultWmaParams(), ...p });

        case IndicatorIdentifier.TriangularMovingAverage:
            return new TriangularMovingAverage({ ...defaultTrimaParams(), ...p });

        case IndicatorIdentifier.ExponentialMovingAverage:
            if (hasKey(p, 'smoothingFactor')) {
                return new ExponentialMovingAverage(p as any);
            }
            return new ExponentialMovingAverage({ ...defaultEmaLengthParams(), ...p });

        case IndicatorIdentifier.Variance:
            return new Variance({ ...defaultVarianceParams(), ...p });

        case IndicatorIdentifier.StandardDeviation:
            return new StandardDeviation({ ...defaultStdDevParams(), ...p });

        case IndicatorIdentifier.Momentum:
            return new Momentum({ ...defaultMomentumParams(), ...p });

        case IndicatorIdentifier.RateOfChange:
            return new RateOfChange({ ...defaultRocParams(), ...p });

        case IndicatorIdentifier.RateOfChangePercent:
            return new RateOfChangePercent({ ...defaultRocpParams(), ...p });

        case IndicatorIdentifier.RateOfChangeRatio:
            return new RateOfChangeRatio({ ...defaultRocrParams(), ...p });

        case IndicatorIdentifier.AbsolutePriceOscillator:
            return new AbsolutePriceOscillator({ ...defaultApoParams(), ...p });

        case IndicatorIdentifier.PearsonsCorrelationCoefficient:
            return new PearsonsCorrelationCoefficient({ ...defaultCorrelParams(), ...p });

        case IndicatorIdentifier.LinearRegression:
            return new LinearRegression({ ...defaultLinregParams(), ...p });

        // ── arnaud-legoux ───────────────────────────────────────────────

        case IndicatorIdentifier.ArnaudLegouxMovingAverage:
            return new ArnaudLegouxMovingAverage({ ...defaultAlmaParams(), ...p });

        // ── donald-lambert ──────────────────────────────────────────────

        case IndicatorIdentifier.CommodityChannelIndex:
            return new CommodityChannelIndex({ ...defaultCciParams(), ...p });

        // ── gene-quong ──────────────────────────────────────────────────

        case IndicatorIdentifier.MoneyFlowIndex:
            return new MoneyFlowIndex({ ...defaultMfiParams(), ...p });

        // ── george-lane ─────────────────────────────────────────────────

        case IndicatorIdentifier.Stochastic:
            return new Stochastic({ ...defaultStochParams(), ...p });

        // ── gerald-appel ────────────────────────────────────────────────

        case IndicatorIdentifier.PercentagePriceOscillator:
            return new PercentagePriceOscillator({ ...defaultPpoParams(), ...p });

        case IndicatorIdentifier.MovingAverageConvergenceDivergence:
            return new MovingAverageConvergenceDivergence(isEmpty(p) ? undefined : p as any);

        // ── igor-livshin ────────────────────────────────────────────────

        case IndicatorIdentifier.BalanceOfPower:
            return new BalanceOfPower();

        // ── jack-hutson ─────────────────────────────────────────────────

        case IndicatorIdentifier.TripleExponentialMovingAverageOscillator:
            return new TripleExponentialMovingAverageOscillator({ ...defaultTrixParams(), ...p });

        // ── john-bollinger ──────────────────────────────────────────────

        case IndicatorIdentifier.BollingerBands:
            return new BollingerBands({ ...defaultBbParams(), ...p });

        case IndicatorIdentifier.BollingerBandsTrend:
            return new BollingerBandsTrend({
                ...defaultBbtrendParams(),
                ...p,
            });

        // ── john-ehlers ─────────────────────────────────────────────────

        case IndicatorIdentifier.MesaAdaptiveMovingAverage:
            if (hasKey(p, 'fastLimitSmoothingFactor') || hasKey(p, 'slowLimitSmoothingFactor')) {
                return MesaAdaptiveMovingAverage.fromSmoothingFactor({
                    ...defaultMamaSfParams(),
                    ...p,
                } as any);
            }
            if (isEmpty(p)) {
                return MesaAdaptiveMovingAverage.default();
            }
            return MesaAdaptiveMovingAverage.fromLength({ ...defaultMamaLengthParams(), ...p } as any);

        case IndicatorIdentifier.FractalAdaptiveMovingAverage:
            return new FractalAdaptiveMovingAverage({ ...defaultFramaParams(), ...p });

        case IndicatorIdentifier.DominantCycle:
            if (isEmpty(p)) return DominantCycle.default();
            return DominantCycle.fromParams(p as any);

        case IndicatorIdentifier.SuperSmoother:
            return new SuperSmoother({ ...defaultSsParams(), ...p });

        case IndicatorIdentifier.CenterOfGravityOscillator:
            return new CenterOfGravityOscillator({ ...defaultCogParams(), ...p });

        case IndicatorIdentifier.CyberCycle:
            if (hasKey(p, 'smoothingFactor')) {
                return new CyberCycle({ ...defaultCcSfParams(), ...p } as any);
            }
            return new CyberCycle({ ...defaultCcLengthParams(), ...p });

        case IndicatorIdentifier.InstantaneousTrendLine:
            if (hasKey(p, 'smoothingFactor')) {
                return new InstantaneousTrendLine({ ...defaultItlSfParams(), ...p } as any);
            }
            return new InstantaneousTrendLine({ ...defaultItlLengthParams(), ...p });

        case IndicatorIdentifier.ZeroLagExponentialMovingAverage:
            return new ZeroLagExponentialMovingAverage({
                ...defaultZemaParams(),
                ...p,
            });

        case IndicatorIdentifier.ZeroLagErrorCorrectingExponentialMovingAverage:
            if (hasKey(p, 'gainStep')) {
                throw new Error('gainStep is not supported; gain step is fixed at 0.1');
            }
            if (hasKey(p, 'length') && hasKey(p, 'smoothingFactor')) {
                throw new Error('cannot specify both length and smoothingFactor');
            }
            if (hasKey(p, 'smoothingFactor')) {
                return ZeroLagErrorCorrectingExponentialMovingAverage.fromSmoothingFactor({
                    ...defaultZecemaSfParams(),
                    ...p,
                } as any);
            }
            return ZeroLagErrorCorrectingExponentialMovingAverage.fromLength({
                ...defaultZecemaLengthParams(),
                ...p,
            });

        case IndicatorIdentifier.RoofingFilter:
            return new RoofingFilter({ ...defaultRoofParams(), ...p });

        case IndicatorIdentifier.SineWave:
            if (isEmpty(p)) return SineWave.default();
            return SineWave.fromParams(p as any);

        case IndicatorIdentifier.HilbertTransformerInstantaneousTrendLine:
            if (isEmpty(p)) return HilbertTransformerInstantaneousTrendLine.default();
            return HilbertTransformerInstantaneousTrendLine.fromParams(p as any);

        case IndicatorIdentifier.TrendCycleMode:
            if (isEmpty(p)) return TrendCycleMode.default();
            return TrendCycleMode.fromParams(p as any);

        case IndicatorIdentifier.CoronaSpectrum:
            if (isEmpty(p)) return CoronaSpectrum.default();
            return CoronaSpectrum.fromParams(p as any);

        case IndicatorIdentifier.CoronaSignalToNoiseRatio:
            if (isEmpty(p)) return CoronaSignalToNoiseRatio.default();
            return CoronaSignalToNoiseRatio.fromParams(p as any);

        case IndicatorIdentifier.CoronaSwingPosition:
            if (isEmpty(p)) return CoronaSwingPosition.default();
            return CoronaSwingPosition.fromParams(p as any);

        case IndicatorIdentifier.CoronaTrendVigor:
            if (isEmpty(p)) return CoronaTrendVigor.default();
            return CoronaTrendVigor.fromParams(p as any);

        case IndicatorIdentifier.AutoCorrelationIndicator:
            if (isEmpty(p)) return AutoCorrelationIndicator.default();
            return AutoCorrelationIndicator.fromParams(p as any);

        case IndicatorIdentifier.AutoCorrelationPeriodogram:
            if (isEmpty(p)) return AutoCorrelationPeriodogram.default();
            return AutoCorrelationPeriodogram.fromParams(p as any);

        case IndicatorIdentifier.CombBandPassSpectrum:
            if (isEmpty(p)) return CombBandPassSpectrum.default();
            return CombBandPassSpectrum.fromParams(p as any);

        case IndicatorIdentifier.DiscreteFourierTransformSpectrum:
            if (isEmpty(p)) return DiscreteFourierTransformSpectrum.default();
            return DiscreteFourierTransformSpectrum.fromParams(p as any);

        case IndicatorIdentifier.TransformedDiscreteFourierTransformSpectrum:
            if (isEmpty(p)) return TransformedDiscreteFourierTransformSpectrum.default();
            return TransformedDiscreteFourierTransformSpectrum.fromParams(p as any);

        case IndicatorIdentifier.AutoCorrelationHeatmap:
            if (isEmpty(p)) return AutoCorrelationHeatmap.default();
            return AutoCorrelationHeatmap.fromParams(p as any);

        case IndicatorIdentifier.RoofedAutoCorrelationHeatmap:
            if (isEmpty(p)) return RoofedAutoCorrelationHeatmap.default();
            return RoofedAutoCorrelationHeatmap.fromParams(p as any);

        case IndicatorIdentifier.FilterBankSpectrum:
            if (isEmpty(p)) return FilterBankSpectrum.default();
            return FilterBankSpectrum.fromParams(p as any);

        case IndicatorIdentifier.GriffithsSpectrum:
            if (isEmpty(p)) return GriffithsSpectrum.default();
            return GriffithsSpectrum.fromParams(p as any);

        case IndicatorIdentifier.GriffithsDominantCycle:
            if (isEmpty(p)) return GriffithsDominantCycle.default();
            return GriffithsDominantCycle.fromParams(p as any);

        case IndicatorIdentifier.GriffithsPredictor:
            if (isEmpty(p)) return GriffithsPredictor.default();
            return GriffithsPredictor.fromParams(p as any);

        case IndicatorIdentifier.BandPassIndicator:
            if (isEmpty(p)) return BandPassIndicator.default();
            return BandPassIndicator.fromParams(p as any);

        case IndicatorIdentifier.Decycler:
            if (isEmpty(p)) return Decycler.default();
            return Decycler.fromParams(p as any);

        case IndicatorIdentifier.DecyclerOscillator:
            if (isEmpty(p)) return DecyclerOscillator.default();
            return DecyclerOscillator.fromParams(p as any);

        case IndicatorIdentifier.HurstCoefficient:
            if (isEmpty(p)) return HurstCoefficient.default();
            return HurstCoefficient.fromParams(p as any);

        case IndicatorIdentifier.EmpiricalModeDecomposition:
            if (isEmpty(p)) return EmpiricalModeDecomposition.default();
            return EmpiricalModeDecomposition.fromParams(p as any);

        case IndicatorIdentifier.DeviationScaledMovingAverage:
            if (isEmpty(p)) return DeviationScaledMovingAverage.default();
            return DeviationScaledMovingAverage.fromParams(p as any);

        case IndicatorIdentifier.DeviationScaledOscillator:
            if (isEmpty(p)) return DeviationScaledOscillator.default();
            return DeviationScaledOscillator.fromParams(p as any);

        case IndicatorIdentifier.UltimateSmoother:
            if (isEmpty(p)) return UltimateSmoother.default();
            return UltimateSmoother.fromParams(p as any);

        case IndicatorIdentifier.UltimateOscillatorEhlers:
            if (isEmpty(p)) return EhlersUltimateOscillator.default();
            return EhlersUltimateOscillator.fromParams(p as any);

        case IndicatorIdentifier.UltimateBands:
            if (isEmpty(p)) return UltimateBands.default();
            return UltimateBands.fromParams(p as any);

        case IndicatorIdentifier.UltimateChannel:
            if (isEmpty(p)) return UltimateChannel.default();
            return UltimateChannel.fromParams(p as any);

        case IndicatorIdentifier.UltimateStrengthIndex:
            if (isEmpty(p)) return UltimateStrengthIndex.default();
            return UltimateStrengthIndex.fromParams(p as any);

        case IndicatorIdentifier.UniversalOscillator:
            if (isEmpty(p)) return UniversalOscillator.default();
            return UniversalOscillator.fromParams(p as any);

        case IndicatorIdentifier.SyntheticOscillator:
            if (isEmpty(p)) return SyntheticOscillator.default();
            return SyntheticOscillator.fromParams(p as any);

        case IndicatorIdentifier.ElegantOscillator:
            if (isEmpty(p)) return ElegantOscillator.default();
            return ElegantOscillator.fromParams(p as any);

        case IndicatorIdentifier.CyberneticOscillator:
            if (isEmpty(p)) return CyberneticOscillator.default();
            return CyberneticOscillator.fromParams(p as any);

        case IndicatorIdentifier.Reflex:
            if (isEmpty(p)) return Reflex.default();
            return Reflex.fromParams(p as any);

        case IndicatorIdentifier.Trendflex:
            if (isEmpty(p)) return Trendflex.default();
            return Trendflex.fromParams(p as any);

        case IndicatorIdentifier.ProjectedMovingAverage:
            if (isEmpty(p)) return ProjectedMovingAverage.default();
            return ProjectedMovingAverage.fromParams(p as any);

        case IndicatorIdentifier.LaguerreFilter:
            if (isEmpty(p)) return LaguerreFilter.default();
            return LaguerreFilter.fromParams(p as any);

        case IndicatorIdentifier.LaguerreOscillator:
            if (isEmpty(p)) return LaguerreOscillator.default();
            return LaguerreOscillator.fromParams(p as any);

        case IndicatorIdentifier.MovingAverageDifference:
            if (isEmpty(p)) return MovingAverageDifference.default();
            return MovingAverageDifference.fromParams(p as any);

        case IndicatorIdentifier.MovingAverageDifferenceHann:
            if (isEmpty(p)) return MovingAverageDifferenceHann.default();
            return MovingAverageDifferenceHann.fromParams(p as any);

        case IndicatorIdentifier.AutoCorrelationReversals:
            if (isEmpty(p)) return AutoCorrelationReversals.default();
            return AutoCorrelationReversals.fromParams(p as any);

        case IndicatorIdentifier.CorrelationAngle:
            if (isEmpty(p)) return CorrelationAngle.default();
            return CorrelationAngle.fromParams(p as any);

        case IndicatorIdentifier.CorrelationTrend:
            if (isEmpty(p)) return CorrelationTrend.default();
            return CorrelationTrend.fromParams(p as any);

        case IndicatorIdentifier.VossPredictiveFilter:
            if (isEmpty(p)) return VossPredictiveFilter.default();
            return VossPredictiveFilter.fromParams(p as any);

        case IndicatorIdentifier.RecursiveMedianFilter:
            if (isEmpty(p)) return RecursiveMedianFilter.default();
            return RecursiveMedianFilter.fromParams(p as any);

        case IndicatorIdentifier.MedianAverageAdaptiveFilter:
            if (isEmpty(p)) return MedianAverageAdaptiveFilter.default();
            return MedianAverageAdaptiveFilter.fromParams(p as any);

        case IndicatorIdentifier.AutoTuneFilter:
            if (isEmpty(p)) return AutoTuneFilter.default();
            return AutoTuneFilter.fromParams(p as any);

        case IndicatorIdentifier.OneEuroFilter:
            if (isEmpty(p)) return OneEuroFilter.default();
            return OneEuroFilter.fromParams(p as any);

        case IndicatorIdentifier.SuperPassbandFilter:
            if (isEmpty(p)) return SuperPassbandFilter.default();
            return SuperPassbandFilter.fromParams(p as any);

        case IndicatorIdentifier.TruncatedBandpassFilter:
            if (isEmpty(p)) return TruncatedBandpassFilter.default();
            return TruncatedBandpassFilter.fromParams(p as any);

        case IndicatorIdentifier.JackAndJill:
            if (isEmpty(p)) return JackAndJill.default();
            return JackAndJill.fromParams(p as any);

        case IndicatorIdentifier.QuotientTransform:
            if (isEmpty(p)) return QuotientTransform.default();
            return QuotientTransform.fromParams(p as any);

        case IndicatorIdentifier.FourierSeriesAnalysis:
            if (isEmpty(p)) return FourierSeriesAnalysis.default();
            return FourierSeriesAnalysis.fromParams(p);

        case IndicatorIdentifier.AmDetector:
            return new AmDetector(p);
        case IndicatorIdentifier.FmDemodulator:
            return new FmDemodulator(p);
        case IndicatorIdentifier.ReversionIndex:
            if (isEmpty(p)) return ReversionIndex.default();
            return ReversionIndex.fromParams(p as any);
        case IndicatorIdentifier.RelativeVigorIndex:
            return new RelativeVigorIndex(p);
        case IndicatorIdentifier.ContinuationIndex:
            return new ContinuationIndex(p);

        case IndicatorIdentifier.EvenBetterSinewave:
            return new EvenBetterSinewave(p);

        case IndicatorIdentifier.HilbertTransformerIndicator:
            return new HilbertTransformerIndicator(p);

        case IndicatorIdentifier.MesaStochastic:
            return new MesaStochastic(p);

        case IndicatorIdentifier.SwissArmyKnife:
            return new SwissArmyKnife(p);
        case IndicatorIdentifier.FisherAdaptiveRelativeStrengthIndex:
            return new FisherAdaptiveRelativeStrengthIndex(p);

        case IndicatorIdentifier.FisherDeviationScaledOscillator:
            return FisherDeviationScaledOscillator.fromParams(p);

        case IndicatorIdentifier.InverseFisherAdaptiveStochastic:
            return new InverseFisherAdaptiveStochastic(p);

        case IndicatorIdentifier.InverseFisherCyberCycle:
            return new InverseFisherCyberCycle(p);

        case IndicatorIdentifier.DirectionalMovementHann:
            return new DirectionalMovementHann(p);

        case IndicatorIdentifier.RsiHann:
            return new RsiHann(p);
        case IndicatorIdentifier.RsiNet:
            return new RsiNet(p);
        case IndicatorIdentifier.RocketRsi:
            return new RocketRsi(p);
        case IndicatorIdentifier.MyRsi:
            return new MyRsi(p);
        case IndicatorIdentifier.ModifiedRelativeStrengthIndex:
            return new ModifiedRelativeStrengthIndex(p);

        case IndicatorIdentifier.AdaptiveRelativeStrengthIndex:
            return new AdaptiveRelativeStrengthIndex(p);

        case IndicatorIdentifier.AdaptiveSuperSmoother: {
            const keys = ['period0', 'rmsLength', 'barComponent', 'quoteComponent', 'tradeComponent'];
            if (Object.keys(p).some(key => !keys.includes(key))) {
                throw new Error('unknown ADASUS parameter');
            }
            return new AdaptiveSuperSmoother(p);
        }

        case IndicatorIdentifier.AdaptiveStochastic:
            return new AdaptiveStochastic(p);

        case IndicatorIdentifier.AdaptiveBandPassIndicator:
            return new AdaptiveBandPassIndicator(p);

        case IndicatorIdentifier.AdaptiveCommodityChannelIndex:
            return new AdaptiveCommodityChannelIndex(p);

        case IndicatorIdentifier.SwamiCommodityChannelIndex:
            return new SwamiCommodityChannelIndex(p);

        case IndicatorIdentifier.SwamiRelativeStrengthIndex:
            return new SwamiRelativeStrengthIndex(p);

        case IndicatorIdentifier.SwamiStochastic:
            return new SwamiStochastic(p);

        case IndicatorIdentifier.SwamiAroon:
            return new SwamiAroon(p);

        case IndicatorIdentifier.SwamiConvolution:
            return new SwamiConvolution(p);
        case IndicatorIdentifier.SwamiMarketMode:
            return new SwamiMarketMode(p);

        case IndicatorIdentifier.SwamiSwingWave:
            return new SwamiSwingWave(p);

        case IndicatorIdentifier.ReverseEma:
            return new ReverseEma(p);

        // ── joseph-granville ────────────────────────────────────────────

        case IndicatorIdentifier.OnBalanceVolume:
            return new OnBalanceVolume(isEmpty(p) ? undefined : p as any);

        // ── larry-williams ──────────────────────────────────────────────

        case IndicatorIdentifier.WilliamsPercentR:
            return new WilliamsPercentR((p as any).length ?? 14);

        case IndicatorIdentifier.UltimateOscillator:
            return new UltimateOscillator(isEmpty(p) ? undefined : p as any);

        // ── manfred-dürschner ────────────────────────────────────────────

        // ── lars von thienen ──────────────────────────────────────────────────
    case IndicatorIdentifier.BartelsPeriodicityScore: return new BartelsPeriodicityScore({...defaultLvtBartelsPeriodicityScoreParams(),...p});
        case IndicatorIdentifier.CompleteCycleScanner: return new CompleteCycleScanner({...defaultLvtCompleteCycleScannerParams(),...p});
        case IndicatorIdentifier.CompositeCycle: return new CompositeCycle({...defaultLvtCompositeCycleParams(),...p});
        case IndicatorIdentifier.CyclePhaseScore: return new CyclePhaseScore({...defaultLvtCyclePhaseScoreParams(),...p});
        case IndicatorIdentifier.CyclePolarity: return new CyclePolarity({...defaultLvtCyclePolarityParams(),...p});
        case IndicatorIdentifier.CycleStrength: return new CycleStrength({...defaultLvtCycleStrengthParams(),...p});
        case IndicatorIdentifier.CycleSwingMomentum: return new CycleSwingMomentum({...defaultLvtCycleSwingMomentumParams(),...p});
        case IndicatorIdentifier.CyclicSmoothedRelativeStrengthIndex: return new CyclicSmoothedRelativeStrengthIndex({...defaultLvtCyclicSmoothedRelativeStrengthIndexParams(),...p});
        case IndicatorIdentifier.DetrendedRhythmOscillators: return new DetrendedRhythmOscillators({...defaultLvtDetrendedRhythmOscillatorsParams(),...p});
        case IndicatorIdentifier.DominantMarketVibration: return new DominantMarketVibration({...defaultLvtDominantMarketVibrationParams(),...p});
        case IndicatorIdentifier.DynamicCycleExplorer: return new DynamicCycleExplorer({...defaultLvtDynamicCycleExplorerParams(),...p});
        case IndicatorIdentifier.GoertzelCycleSpectrum: return new GoertzelCycleSpectrum({...defaultLvtGoertzelCycleSpectrumParams(),...p});
        case IndicatorIdentifier.HodrickPrescottSmoothingAndDetrending: return new HodrickPrescottSmoothingAndDetrending({...defaultLvtHodrickPrescottSmoothingAndDetrendingParams(),...p});
        case IndicatorIdentifier.MetonicRelativeStrengthIndex: return new MetonicRelativeStrengthIndex({...defaultLvtMetonicRelativeStrengthIndexParams(),...p});
        case IndicatorIdentifier.MetonicSentimentIndex: return new MetonicSentimentIndex({...defaultLvtMetonicSentimentIndexParams(),...p});
        case IndicatorIdentifier.MetonicWilliamsPercentR: return new MetonicWilliamsPercentR({...defaultLvtMetonicWilliamsPercentRParams(),...p});
        case IndicatorIdentifier.PhasingOscillator: return new PhasingOscillator({...defaultLvtPhasingOscillatorParams(),...p});
        case IndicatorIdentifier.LarsVonThienenZeroLagExponentialMovingAverage: return new LarsVonThienenZeroLagExponentialMovingAverage({...defaultLvtLarsVonThienenZeroLagExponentialMovingAverageParams(),...p});


    case IndicatorIdentifier.NewMovingAverage:
            return new NewMovingAverage({ ...defaultNmaParams(), ...p });

        // ── marc-chaikin ────────────────────────────────────────────────

        case IndicatorIdentifier.AdvanceDecline:
            return new AdvanceDecline();

        case IndicatorIdentifier.AdvanceDeclineOscillator:
            return new AdvanceDeclineOscillator({ ...defaultAdoscParams(), ...p });

        // ── mark-jurik ──────────────────────────────────────────────────

        case IndicatorIdentifier.JurikMovingAverage:
            return new JurikMovingAverage({ ...defaultJmaParams(), ...p });

        case IndicatorIdentifier.JurikCompositeFractalBehaviorIndex:
            return new JurikCompositeFractalBehaviorIndex({ ...defaultCfbParams(), ...p });

        case IndicatorIdentifier.JurikZeroLagVelocity:
            return new JurikZeroLagVelocity({ ...defaultVelParams(), ...p });

        case IndicatorIdentifier.JurikRelativeTrendStrengthIndex:
            return new JurikRelativeTrendStrengthIndex({ ...defaultRsxParams(), ...p });

        case IndicatorIdentifier.JurikDirectionalMovementIndex:
            return new JurikDirectionalMovementIndex({ ...defaultDmxParams(), ...p });

        case IndicatorIdentifier.JurikTurningPointOscillator:
            return new JurikTurningPointOscillator({ ...defaultJtpoParams(), ...p });

        case IndicatorIdentifier.JurikAdaptiveRelativeTrendStrengthIndex:
            return new JurikAdaptiveRelativeTrendStrengthIndex({ ...defaultJarsxParams(), ...p });

        case IndicatorIdentifier.JurikAdaptiveZeroLagVelocity:
            return new JurikAdaptiveZeroLagVelocity({ ...defaultJavelParams(), ...p });

        case IndicatorIdentifier.JurikCommodityChannelIndex:
            return new JurikCommodityChannelIndex({ ...defaultJccxParams(), ...p });

        case IndicatorIdentifier.JurikFractalAdaptiveZeroLagVelocity:
            return new JurikFractalAdaptiveZeroLagVelocity({ ...defaultJvelcfbParams(), ...p });

        case IndicatorIdentifier.JurikWaveletSampler:
            return new JurikWaveletSampler({ ...defaultWavParams(), ...p });

        // ── patrick-mulloy ──────────────────────────────────────────────

        case IndicatorIdentifier.DoubleExponentialMovingAverage:
            if (hasKey(p, 'smoothingFactor')) {
                return new DoubleExponentialMovingAverage(p as any);
            }
            return new DoubleExponentialMovingAverage({ ...defaultDemaLengthParams(), ...p });

        case IndicatorIdentifier.TripleExponentialMovingAverage:
            if (hasKey(p, 'smoothingFactor')) {
                return new TripleExponentialMovingAverage(p as any);
            }
            return new TripleExponentialMovingAverage({ ...defaultTemaLengthParams(), ...p });

        // ── perry-kaufman ───────────────────────────────────────────────

        case IndicatorIdentifier.KaufmanAdaptiveMovingAverage:
            if (hasKey(p, 'fastestSmoothingFactor') || hasKey(p, 'slowestSmoothingFactor')) {
                return new KaufmanAdaptiveMovingAverage({ ...defaultKamaSfParams(), ...p } as any);
            }
            return new KaufmanAdaptiveMovingAverage({ ...defaultKamaLengthParams(), ...p });

        // ── tim-tillson ─────────────────────────────────────────────────

        case IndicatorIdentifier.T2ExponentialMovingAverage:
            if (hasKey(p, 'smoothingFactor')) {
                return new T2ExponentialMovingAverage({ ...defaultT2SfParams(), ...p } as any);
            }
            return new T2ExponentialMovingAverage({ ...defaultT2LengthParams(), ...p });

        case IndicatorIdentifier.T3ExponentialMovingAverage:
            if (hasKey(p, 'smoothingFactor')) {
                return new T3ExponentialMovingAverage({ ...defaultT3SfParams(), ...p } as any);
            }
            return new T3ExponentialMovingAverage({ ...defaultT3LengthParams(), ...p });

        // ── tushar-chande ───────────────────────────────────────────────

        case IndicatorIdentifier.ChandeMomentumOscillator:
            return new ChandeMomentumOscillator({ ...defaultCmoParams(), ...p });

        case IndicatorIdentifier.StochasticRelativeStrengthIndex:
            return new StochasticRelativeStrengthIndex({ ...defaultStochRsiParams(), ...p });

        case IndicatorIdentifier.Aroon:
            return new Aroon({ ...defaultAroonParams(), ...p });

        // ── vladimir-kravchuk ───────────────────────────────────────────

        case IndicatorIdentifier.AdaptiveTrendAndCycleFilter:
            if (isEmpty(p)) return AdaptiveTrendAndCycleFilter.default();
            return AdaptiveTrendAndCycleFilter.fromParams(p as any);

        // ── welles-wilder ───────────────────────────────────────────────

        case IndicatorIdentifier.TrueRange:
            return new TrueRange();

        case IndicatorIdentifier.AverageTrueRange:
            return new AverageTrueRange((p as any).length ?? 14);

        case IndicatorIdentifier.NormalizedAverageTrueRange:
            return new NormalizedAverageTrueRange((p as any).length ?? 14);

        case IndicatorIdentifier.DirectionalMovementPlus:
            return new DirectionalMovementPlus((p as any).length ?? 14);

        case IndicatorIdentifier.DirectionalMovementMinus:
            return new DirectionalMovementMinus((p as any).length ?? 14);

        case IndicatorIdentifier.DirectionalIndicatorPlus:
            return new DirectionalIndicatorPlus((p as any).length ?? 14);

        case IndicatorIdentifier.DirectionalIndicatorMinus:
            return new DirectionalIndicatorMinus((p as any).length ?? 14);

        case IndicatorIdentifier.DirectionalMovementIndex:
            return new DirectionalMovementIndex((p as any).length ?? 14);

        case IndicatorIdentifier.AverageDirectionalMovementIndex:
            return new AverageDirectionalMovementIndex((p as any).length ?? 14);

        case IndicatorIdentifier.AverageDirectionalMovementIndexRating:
            return new AverageDirectionalMovementIndexRating((p as any).length ?? 14);

        case IndicatorIdentifier.RelativeStrengthIndex:
            return new RelativeStrengthIndex({ ...defaultRsiParams(), ...p });

        case IndicatorIdentifier.ParabolicStopAndReverse:
            return new ParabolicStopAndReverse(isEmpty(p) ? undefined : p as any);

        // ── custom ──────────────────────────────────────────────────────

        case IndicatorIdentifier.GoertzelSpectrum:
            if (isEmpty(p)) return GoertzelSpectrum.default();
            return GoertzelSpectrum.fromParams(p as any);

        case IndicatorIdentifier.MaximumEntropySpectrum:
            if (isEmpty(p)) return MaximumEntropySpectrum.default();
            return MaximumEntropySpectrum.fromParams(p as any);

        // ── jean-philippe poton ───────────────────────────────────────────

        case IndicatorIdentifier.FractalDimensionIndex:
            return new FractalDimensionIndex({ ...defaultFdiParams(), ...p });

        case IndicatorIdentifier.FractalGraphDimensionIndex:
            return new FractalGraphDimensionIndex({ ...defaultFgdiParams(), ...p });

        case IndicatorIdentifier.FractalAdaptiveSimpleMovingAverage:
            return new FractalAdaptiveSimpleMovingAverage({ ...defaultFrasmaParams(), ...p });

        case IndicatorIdentifier.FractalAdaptiveSimpleMovingAverage2:
            return new FractalAdaptiveSimpleMovingAverage2({ ...defaultFrasma2Params(), ...p });

        case IndicatorIdentifier.RescaledFractalAdaptiveSimpleMovingAverage:
            return new RescaledFractalAdaptiveSimpleMovingAverage({ ...defaultRsfrasmaParams(), ...p });

        case IndicatorIdentifier.FractalBands:
            return new FractalBands({ ...defaultFbanParams(), ...p });

        case IndicatorIdentifier.FractalBandsHybrideAdaptive:
            return new FractalBandsHybrideAdaptive({ ...defaultFbanhaParams(), ...p });

        case IndicatorIdentifier.FractionalBands:
            return new FractionalBands({ ...defaultFctbanParams(), ...p });

        case IndicatorIdentifier.HurstDifference:
            return new HurstDifference({ ...defaultHurdifParams(), ...p });

        case IndicatorIdentifier.SchaffTrendCycle:
            return new SchaffTrendCycle({ ...defaultStcParams(), ...p });

        case IndicatorIdentifier.AdaptiveExponentialMovingAverage:
            return new AdaptiveExponentialMovingAverage({ ...defaultAemaParams(), ...p });

        case IndicatorIdentifier.InstantaneousSineWavePeriod:
            return new InstantaneousSineWavePeriod({ ...defaultIswpParams(), ...p });

        case IndicatorIdentifier.PolynomialFitDerivative:
            return new PolynomialFitDerivative({ ...defaultPfdParams(), ...p });

        case IndicatorIdentifier.MexicanHatWavelet:
            return new MexicanHatWavelet({ ...defaultMhwParams(), ...p });

        case IndicatorIdentifier.SincWaveletBandpass:
            return new SincWaveletBandpass({ ...defaultSwbParams(), ...p });

        case IndicatorIdentifier.ModifiedExponentialMovingAverage:
            return new ModifiedExponentialMovingAverage({ ...defaultMemaParams(), ...p });

        case IndicatorIdentifier.VelocityCorrectedExponentialMovingAverage:
            return new VelocityCorrectedExponentialMovingAverage({ ...defaultVcemaParams(), ...p });

        case IndicatorIdentifier.PolynomialForecast:
            return new PolynomialForecast({ ...defaultPofParams(), ...p });

        case IndicatorIdentifier.ParabolicVertex:
            return new ParabolicVertex({ ...defaultPvtxParams(), ...p });

        case IndicatorIdentifier.CubicVertex:
            return new CubicVertex({ ...defaultCvtxParams(), ...p });

        case IndicatorIdentifier.QuantumPriceLevels:
            return new QuantumPriceLevels({ ...defaultQplParams(), ...p });

        case IndicatorIdentifier.MovingMiniMax:
            return new MovingMiniMax({ ...defaultMmmParams(), ...p });

        case IndicatorIdentifier.TrueStrengthIndex:
            return new TrueStrengthIndex({ ...defaultTsiParams(), ...p });

        case IndicatorIdentifier.ErgodicOscillator:
            return new ErgodicOscillator({ ...defaultErgodicParams(), ...p });

        case IndicatorIdentifier.MeanDeviationIndex:
            return new MeanDeviationIndex({ ...defaultMdiParams(), ...p });

        case IndicatorIdentifier.MacdIndex:
            return new MacdIndex({ ...defaultMacdiParams(), ...p });

        case IndicatorIdentifier.DoubleSmoothedMomenta:
            return new DoubleSmoothedMomenta({ ...defaultDmParams(), ...p });

        case IndicatorIdentifier.CandlestickMomentumIndex:
            return new CandlestickMomentumIndex({ ...defaultCmiParams(), ...p });

        case IndicatorIdentifier.CandlestickStrengthIndex:
            return new CandlestickStrengthIndex({ ...defaultCsiParams(), ...p });

        case IndicatorIdentifier.StochasticMomentumIndex:
            return new StochasticMomentumIndex({ ...defaultSmiParams(), ...p });

        case IndicatorIdentifier.DoubleSmoothedStochastic:
            return new DoubleSmoothedStochastic({ ...defaultDssParams(), ...p });

        case IndicatorIdentifier.DirectionalTrendIndex:
            return new DirectionalTrendIndex({ ...defaultDtiParams(), ...p });

        case IndicatorIdentifier.TickVolumeIndicator:
            return new TickVolumeIndicator({ ...defaultTviParams(), ...p });

        case IndicatorIdentifier.SlopeDivergenceTsiFilter:
            return new SlopeDivergenceTsiFilter({ ...defaultSdtsiParams(), ...p });

        case IndicatorIdentifier.AdxTypeFilter:
            return new AdxTypeFilter({ ...defaultAtfParams(), ...p });

        case IndicatorIdentifier.NonambiguousTrendFilter:
            return new NonambiguousTrendFilter({ ...defaultNtfParams(), ...p });

        default:
            throw new Error(`Unsupported indicator: ${IndicatorIdentifier[identifier] ?? identifier}`);
    }
}
