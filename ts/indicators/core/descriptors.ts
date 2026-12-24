import { Adaptivity } from './adaptivity.js';
import { Descriptor } from './descriptor.js';
import { IndicatorIdentifier } from './indicator-identifier.js';
import { InputRequirement } from './input-requirement.js';
import { OutputDescriptor } from './output-descriptor.js';
import { Shape } from './outputs/shape/shape.js';
import { Pane } from './pane.js';
import { Role } from './role.js';
import { VolumeUsage } from './volume-usage.js';

// Helper to keep entries terse. Output Kind values are 0-based, mirroring each
// indicator package's TypeScript Output enumeration.
function out(kind: number, shape: Shape, role: Role, pane: Pane): OutputDescriptor {
  return { kind, shape, role, pane };
}

function desc(
  identifier: IndicatorIdentifier,
  family: string,
  adaptivity: Adaptivity,
  inputRequirement: InputRequirement,
  volumeUsage: VolumeUsage,
  outputs: OutputDescriptor[]
): Descriptor {
  return { identifier, family, adaptivity, inputRequirement, volumeUsage, outputs };
}

const S = Shape;
const R = Role;
const P = Pane;
const A = Adaptivity;
const I = InputRequirement;
const V = VolumeUsage;

/** Static registry of taxonomic descriptors for all implemented indicators. */
const descriptors: Map<IndicatorIdentifier, Descriptor> = new Map<IndicatorIdentifier, Descriptor>([

  // ── common ────────────────────────────────────────────────────────────

  [IndicatorIdentifier.AbsolutePriceOscillator, desc(IndicatorIdentifier.AbsolutePriceOscillator, 'Common', A.Static, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.Oscillator, P.Own)])],
  [IndicatorIdentifier.ExponentialMovingAverage, desc(IndicatorIdentifier.ExponentialMovingAverage, 'Common', A.Static, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.Smoother, P.Price)])],
  [IndicatorIdentifier.LinearRegression, desc(IndicatorIdentifier.LinearRegression, 'Common', A.Static, I.ScalarInput, V.NoVolume, [
    out(0, S.Scalar, R.Smoother, P.Price),
    out(1, S.Scalar, R.Smoother, P.Price),
    out(2, S.Scalar, R.Smoother, P.Price),
    out(3, S.Scalar, R.Oscillator, P.Own),
    out(4, S.Scalar, R.Oscillator, P.Own),
  ])],
  [IndicatorIdentifier.Momentum, desc(IndicatorIdentifier.Momentum, 'Common', A.Static, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.Oscillator, P.Own)])],
  [IndicatorIdentifier.PearsonsCorrelationCoefficient, desc(IndicatorIdentifier.PearsonsCorrelationCoefficient, 'Common', A.Static, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.Correlation, P.Own)])],
  [IndicatorIdentifier.RateOfChange, desc(IndicatorIdentifier.RateOfChange, 'Common', A.Static, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.Oscillator, P.Own)])],
  [IndicatorIdentifier.RateOfChangePercent, desc(IndicatorIdentifier.RateOfChangePercent, 'Common', A.Static, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.Oscillator, P.Own)])],
  [IndicatorIdentifier.RateOfChangeRatio, desc(IndicatorIdentifier.RateOfChangeRatio, 'Common', A.Static, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.Oscillator, P.Own)])],
  [IndicatorIdentifier.SimpleMovingAverage, desc(IndicatorIdentifier.SimpleMovingAverage, 'Common', A.Static, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.Smoother, P.Price)])],
  [IndicatorIdentifier.StandardDeviation, desc(IndicatorIdentifier.StandardDeviation, 'Common', A.Static, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.Volatility, P.Own)])],
  [IndicatorIdentifier.TriangularMovingAverage, desc(IndicatorIdentifier.TriangularMovingAverage, 'Common', A.Static, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.Smoother, P.Price)])],
  [IndicatorIdentifier.Variance, desc(IndicatorIdentifier.Variance, 'Common', A.Static, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.Volatility, P.Own)])],
  [IndicatorIdentifier.WeightedMovingAverage, desc(IndicatorIdentifier.WeightedMovingAverage, 'Common', A.Static, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.Smoother, P.Price)])],

  // ── arnaud legoux ──────────────────────────────────────────────────────

  [IndicatorIdentifier.ArnaudLegouxMovingAverage, desc(IndicatorIdentifier.ArnaudLegouxMovingAverage, 'Arnaud Legoux', A.Static, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.Smoother, P.Price)])],

  // ── donald lambert ─────────────────────────────────────────────────────

  [IndicatorIdentifier.CommodityChannelIndex, desc(IndicatorIdentifier.CommodityChannelIndex, 'Donald Lambert', A.Static, I.BarInput, V.NoVolume, [out(0, S.Scalar, R.BoundedOscillator, P.Own)])],

  // ── gene quong ─────────────────────────────────────────────────────────

  [IndicatorIdentifier.MoneyFlowIndex, desc(IndicatorIdentifier.MoneyFlowIndex, 'Gene Quong', A.Static, I.BarInput, V.AggregateBarVolume, [out(0, S.Scalar, R.BoundedOscillator, P.Own)])],

  // ── george lane ────────────────────────────────────────────────────────

  [IndicatorIdentifier.Stochastic, desc(IndicatorIdentifier.Stochastic, 'George Lane', A.Static, I.BarInput, V.NoVolume, [
    out(0, S.Scalar, R.BoundedOscillator, P.Own),
    out(1, S.Scalar, R.BoundedOscillator, P.Own),
    out(2, S.Scalar, R.Signal, P.Own),
  ])],

  // ── gerald appel ───────────────────────────────────────────────────────

  [IndicatorIdentifier.MovingAverageConvergenceDivergence, desc(IndicatorIdentifier.MovingAverageConvergenceDivergence, 'Gerald Appel', A.Static, I.ScalarInput, V.NoVolume, [
    out(0, S.Scalar, R.Oscillator, P.Own),
    out(1, S.Scalar, R.Signal, P.Own),
    out(2, S.Scalar, R.Histogram, P.Own),
  ])],
  [IndicatorIdentifier.PercentagePriceOscillator, desc(IndicatorIdentifier.PercentagePriceOscillator, 'Gerald Appel', A.Static, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.Oscillator, P.Own)])],

  // ── igor livshin ───────────────────────────────────────────────────────

  [IndicatorIdentifier.BalanceOfPower, desc(IndicatorIdentifier.BalanceOfPower, 'Igor Livshin', A.Static, I.BarInput, V.NoVolume, [out(0, S.Scalar, R.BoundedOscillator, P.Own)])],

  // ── jack hutson ────────────────────────────────────────────────────────

  [IndicatorIdentifier.TripleExponentialMovingAverageOscillator, desc(IndicatorIdentifier.TripleExponentialMovingAverageOscillator, 'Jack Hutson', A.Static, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.Oscillator, P.Own)])],

  // ── john bollinger ─────────────────────────────────────────────────────

  [IndicatorIdentifier.BollingerBands, desc(IndicatorIdentifier.BollingerBands, 'John Bollinger', A.Static, I.ScalarInput, V.NoVolume, [
    out(0, S.Scalar, R.Envelope, P.Price),
    out(1, S.Scalar, R.Smoother, P.Price),
    out(2, S.Scalar, R.Envelope, P.Price),
    out(3, S.Scalar, R.Volatility, P.Own),
    out(4, S.Scalar, R.BoundedOscillator, P.Own),
    out(5, S.Band, R.Envelope, P.Price),
  ])],
  [IndicatorIdentifier.BollingerBandsTrend, desc(IndicatorIdentifier.BollingerBandsTrend, 'John Bollinger', A.Static, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.Oscillator, P.Own)])],

  // ── john ehlers ────────────────────────────────────────────────────────

  [IndicatorIdentifier.AutoCorrelationIndicator, desc(IndicatorIdentifier.AutoCorrelationIndicator, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [out(0, S.Heatmap, R.Correlation, P.Own)])],
  [IndicatorIdentifier.AutoCorrelationPeriodogram, desc(IndicatorIdentifier.AutoCorrelationPeriodogram, 'John Ehlers', A.Adaptive, I.ScalarInput, V.NoVolume, [
    out(0, S.Heatmap, R.Spectrum, P.Own),
    out(1, S.Scalar, R.CyclePeriod, P.Own),
  ])],
  [IndicatorIdentifier.CenterOfGravityOscillator, desc(IndicatorIdentifier.CenterOfGravityOscillator, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [
    out(0, S.Scalar, R.Oscillator, P.Own),
    out(1, S.Scalar, R.Signal, P.Own),
  ])],
  [IndicatorIdentifier.CombBandPassSpectrum, desc(IndicatorIdentifier.CombBandPassSpectrum, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [
    out(0, S.Heatmap, R.Spectrum, P.Own),
    out(1, S.Scalar, R.CyclePeriod, P.Own),
  ])],
  [IndicatorIdentifier.CoronaSignalToNoiseRatio, desc(IndicatorIdentifier.CoronaSignalToNoiseRatio, 'John Ehlers', A.Adaptive, I.BarInput, V.NoVolume, [
    out(0, S.Heatmap, R.Spectrum, P.Own),
    out(1, S.Scalar, R.BoundedOscillator, P.Own),
  ])],
  [IndicatorIdentifier.CoronaSpectrum, desc(IndicatorIdentifier.CoronaSpectrum, 'John Ehlers', A.Adaptive, I.ScalarInput, V.NoVolume, [
    out(0, S.Heatmap, R.Spectrum, P.Own),
    out(1, S.Scalar, R.CyclePeriod, P.Own),
    out(2, S.Scalar, R.CyclePeriod, P.Own),
  ])],
  [IndicatorIdentifier.CoronaSwingPosition, desc(IndicatorIdentifier.CoronaSwingPosition, 'John Ehlers', A.Adaptive, I.ScalarInput, V.NoVolume, [
    out(0, S.Heatmap, R.Spectrum, P.Own),
    out(1, S.Scalar, R.BoundedOscillator, P.Own),
  ])],
  [IndicatorIdentifier.CoronaTrendVigor, desc(IndicatorIdentifier.CoronaTrendVigor, 'John Ehlers', A.Adaptive, I.ScalarInput, V.NoVolume, [
    out(0, S.Heatmap, R.Spectrum, P.Own),
    out(1, S.Scalar, R.Oscillator, P.Own),
  ])],
  [IndicatorIdentifier.CyberCycle, desc(IndicatorIdentifier.CyberCycle, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [
    out(0, S.Scalar, R.Oscillator, P.Own),
    out(1, S.Scalar, R.Signal, P.Own),
  ])],
  [IndicatorIdentifier.DiscreteFourierTransformSpectrum, desc(IndicatorIdentifier.DiscreteFourierTransformSpectrum, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [
    out(0, S.Heatmap, R.Spectrum, P.Own),
    out(1, S.Scalar, R.CyclePeriod, P.Own),
  ])],
  [IndicatorIdentifier.DominantCycle, desc(IndicatorIdentifier.DominantCycle, 'John Ehlers', A.Adaptive, I.ScalarInput, V.NoVolume, [
    out(0, S.Scalar, R.CyclePeriod, P.Own),
    out(1, S.Scalar, R.CyclePeriod, P.Own),
    out(2, S.Scalar, R.CyclePhase, P.Own),
  ])],
  [IndicatorIdentifier.FractalAdaptiveMovingAverage, desc(IndicatorIdentifier.FractalAdaptiveMovingAverage, 'John Ehlers', A.Adaptive, I.ScalarInput, V.NoVolume, [
    out(0, S.Scalar, R.Smoother, P.Price),
    out(1, S.Scalar, R.FractalDimension, P.Own),
  ])],
  [IndicatorIdentifier.HilbertTransformerInstantaneousTrendLine, desc(IndicatorIdentifier.HilbertTransformerInstantaneousTrendLine, 'John Ehlers', A.Adaptive, I.ScalarInput, V.NoVolume, [
    out(0, S.Scalar, R.Smoother, P.Price),
    out(1, S.Scalar, R.CyclePeriod, P.Own),
  ])],
  [IndicatorIdentifier.InstantaneousTrendLine, desc(IndicatorIdentifier.InstantaneousTrendLine, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [
    out(0, S.Scalar, R.Smoother, P.Price),
    out(1, S.Scalar, R.Signal, P.Price),
  ])],
  [IndicatorIdentifier.MesaAdaptiveMovingAverage, desc(IndicatorIdentifier.MesaAdaptiveMovingAverage, 'John Ehlers', A.Adaptive, I.ScalarInput, V.NoVolume, [
    out(0, S.Scalar, R.Smoother, P.Price),
    out(1, S.Scalar, R.Smoother, P.Price),
    out(2, S.Band, R.Envelope, P.Price),
  ])],
  [IndicatorIdentifier.RoofingFilter, desc(IndicatorIdentifier.RoofingFilter, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.Oscillator, P.Own)])],
  [IndicatorIdentifier.SineWave, desc(IndicatorIdentifier.SineWave, 'John Ehlers', A.Adaptive, I.ScalarInput, V.NoVolume, [
    out(0, S.Scalar, R.Oscillator, P.Own),
    out(1, S.Scalar, R.Signal, P.Own),
    out(2, S.Band, R.Envelope, P.Own),
    out(3, S.Scalar, R.CyclePeriod, P.Own),
    out(4, S.Scalar, R.CyclePhase, P.Own),
  ])],
  [IndicatorIdentifier.SuperSmoother, desc(IndicatorIdentifier.SuperSmoother, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.Smoother, P.Price)])],
  [IndicatorIdentifier.TrendCycleMode, desc(IndicatorIdentifier.TrendCycleMode, 'John Ehlers', A.Adaptive, I.ScalarInput, V.NoVolume, [
    out(0, S.Scalar, R.RegimeFlag, P.Own),
    out(1, S.Scalar, R.RegimeFlag, P.Own),
    out(2, S.Scalar, R.RegimeFlag, P.Own),
    out(3, S.Scalar, R.Smoother, P.Price),
    out(4, S.Scalar, R.Oscillator, P.Own),
    out(5, S.Scalar, R.Signal, P.Own),
    out(6, S.Scalar, R.CyclePeriod, P.Own),
    out(7, S.Scalar, R.CyclePhase, P.Own),
  ])],
  [IndicatorIdentifier.ZeroLagErrorCorrectingExponentialMovingAverage, desc(IndicatorIdentifier.ZeroLagErrorCorrectingExponentialMovingAverage, 'John Ehlers', A.Adaptive, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.Smoother, P.Price), out(1, S.Scalar, R.Smoother, P.Price)])],
  [IndicatorIdentifier.ZeroLagExponentialMovingAverage, desc(IndicatorIdentifier.ZeroLagExponentialMovingAverage, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.Smoother, P.Price)])],
  [IndicatorIdentifier.TransformedDiscreteFourierTransformSpectrum, desc(IndicatorIdentifier.TransformedDiscreteFourierTransformSpectrum, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [
    out(0, S.Heatmap, R.Spectrum, P.Own),
    out(1, S.Scalar, R.CyclePeriod, P.Own),
  ])],
  [IndicatorIdentifier.AutoCorrelationHeatmap, desc(IndicatorIdentifier.AutoCorrelationHeatmap, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [
    out(0, S.Heatmap, R.Correlation, P.Own),
  ])],
  [IndicatorIdentifier.RoofedAutoCorrelationHeatmap, desc(IndicatorIdentifier.RoofedAutoCorrelationHeatmap, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [
    out(0, S.Heatmap, R.Correlation, P.Own),
  ])],
  [IndicatorIdentifier.FilterBankSpectrum, desc(IndicatorIdentifier.FilterBankSpectrum, 'John Ehlers', A.Adaptive, I.ScalarInput, V.NoVolume, [
    out(0, S.Heatmap, R.Spectrum, P.Own),
    out(1, S.Scalar, R.CyclePeriod, P.Own),
    out(2, S.Scalar, R.Oscillator, P.Own),
    out(3, S.Scalar, R.Signal, P.Own),
  ])],
  [IndicatorIdentifier.GriffithsSpectrum, desc(IndicatorIdentifier.GriffithsSpectrum, 'John Ehlers', A.Adaptive, I.ScalarInput, V.NoVolume, [
    out(0, S.Heatmap, R.Spectrum, P.Own),
    out(1, S.Scalar, R.CyclePeriod, P.Own),
  ])],
  [IndicatorIdentifier.GriffithsDominantCycle, desc(IndicatorIdentifier.GriffithsDominantCycle, 'John Ehlers', A.Adaptive, I.ScalarInput, V.NoVolume, [
    out(0, S.Scalar, R.CyclePeriod, P.Own),
  ])],
  [IndicatorIdentifier.GriffithsPredictor, desc(IndicatorIdentifier.GriffithsPredictor, 'John Ehlers', A.Adaptive, I.ScalarInput, V.NoVolume, [
    out(0, S.Scalar, R.Oscillator, P.Own),
    out(1, S.Scalar, R.Signal, P.Own),
  ])],
  [IndicatorIdentifier.BandPassIndicator, desc(IndicatorIdentifier.BandPassIndicator, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [
    out(0, S.Scalar, R.Oscillator, P.Own),
    out(1, S.Scalar, R.Signal, P.Own),
  ])],
  [IndicatorIdentifier.Decycler, desc(IndicatorIdentifier.Decycler, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [
    out(0, S.Scalar, R.Smoother, P.Price),
  ])],
  [IndicatorIdentifier.DecyclerOscillator, desc(IndicatorIdentifier.DecyclerOscillator, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [
    out(0, S.Scalar, R.Oscillator, P.Own),
  ])],
  [IndicatorIdentifier.HurstCoefficient, desc(IndicatorIdentifier.HurstCoefficient, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [
    out(0, S.Scalar, R.FractalDimension, P.Own),
  ])],
  [IndicatorIdentifier.EmpiricalModeDecomposition, desc(IndicatorIdentifier.EmpiricalModeDecomposition, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [
    out(0, S.Scalar, R.Oscillator, P.Own),
    out(1, S.Scalar, R.Envelope, P.Own),
    out(2, S.Scalar, R.Envelope, P.Own),
    out(3, S.Scalar, R.Envelope, P.Own),
    out(4, S.Scalar, R.Envelope, P.Own),
  ])],
  [IndicatorIdentifier.DeviationScaledMovingAverage, desc(IndicatorIdentifier.DeviationScaledMovingAverage, 'John Ehlers', A.Adaptive, I.ScalarInput, V.NoVolume, [
    out(0, S.Scalar, R.Smoother, P.Price),
  ])],
  [IndicatorIdentifier.DeviationScaledOscillator, desc(IndicatorIdentifier.DeviationScaledOscillator, 'John Ehlers', A.Adaptive, I.ScalarInput, V.NoVolume, [
    out(0, S.Scalar, R.Oscillator, P.Own),
  ])],
  [IndicatorIdentifier.UltimateSmoother, desc(IndicatorIdentifier.UltimateSmoother, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [
    out(0, S.Scalar, R.Smoother, P.Price),
  ])],
  [IndicatorIdentifier.UltimateOscillatorEhlers, desc(IndicatorIdentifier.UltimateOscillatorEhlers, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [
    out(0, S.Scalar, R.Oscillator, P.Own),
  ])],
  [IndicatorIdentifier.UltimateBands, desc(IndicatorIdentifier.UltimateBands, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [
    out(0, S.Scalar, R.Smoother, P.Price),
    out(1, S.Scalar, R.Volatility, P.Own),
    out(2, S.Scalar, R.Envelope, P.Price),
    out(3, S.Scalar, R.Envelope, P.Price),
    out(4, S.Band, R.Envelope, P.Price),
  ])],
  [IndicatorIdentifier.UltimateChannel, desc(IndicatorIdentifier.UltimateChannel, 'John Ehlers', A.Static, I.BarInput, V.NoVolume, [
    out(0, S.Scalar, R.Smoother, P.Price),
    out(1, S.Scalar, R.Volatility, P.Own),
    out(2, S.Scalar, R.Envelope, P.Price),
    out(3, S.Scalar, R.Envelope, P.Price),
    out(4, S.Band, R.Envelope, P.Price),
  ])],
  [IndicatorIdentifier.UltimateStrengthIndex, desc(IndicatorIdentifier.UltimateStrengthIndex, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [
    out(0, S.Scalar, R.BoundedOscillator, P.Own),
  ])],
  [IndicatorIdentifier.UniversalOscillator, desc(IndicatorIdentifier.UniversalOscillator, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [
    out(0, S.Scalar, R.BoundedOscillator, P.Own),
  ])],
  [IndicatorIdentifier.SyntheticOscillator, desc(IndicatorIdentifier.SyntheticOscillator, 'John Ehlers', A.Adaptive, I.ScalarInput, V.NoVolume, [
    out(0, S.Scalar, R.BoundedOscillator, P.Own),
  ])],
  [IndicatorIdentifier.ElegantOscillator, desc(IndicatorIdentifier.ElegantOscillator, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [
    out(0, S.Scalar, R.Oscillator, P.Own),
  ])],
  [IndicatorIdentifier.CyberneticOscillator, desc(IndicatorIdentifier.CyberneticOscillator, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [
    out(0, S.Scalar, R.Oscillator, P.Own),
  ])],
  [IndicatorIdentifier.Reflex, desc(IndicatorIdentifier.Reflex, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [
    out(0, S.Scalar, R.Oscillator, P.Own),
  ])],
  [IndicatorIdentifier.Trendflex, desc(IndicatorIdentifier.Trendflex, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [
    out(0, S.Scalar, R.Oscillator, P.Own),
  ])],
  [IndicatorIdentifier.ProjectedMovingAverage, desc(IndicatorIdentifier.ProjectedMovingAverage, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [
    out(0, S.Scalar, R.Smoother, P.Price),
    out(1, S.Scalar, R.Oscillator, P.Own),
    out(2, S.Scalar, R.Forecast, P.Price),
    out(3, S.Scalar, R.Signal, P.Own),
    out(4, S.Scalar, R.Smoother, P.Price),
  ])],
  [IndicatorIdentifier.LaguerreFilter, desc(IndicatorIdentifier.LaguerreFilter, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [
    out(0, S.Scalar, R.Smoother, P.Price),
    out(1, S.Scalar, R.Smoother, P.Price),
  ])],
  [IndicatorIdentifier.LaguerreOscillator, desc(IndicatorIdentifier.LaguerreOscillator, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [
    out(0, S.Scalar, R.Oscillator, P.Own),
  ])],
  [IndicatorIdentifier.MovingAverageDifference, desc(IndicatorIdentifier.MovingAverageDifference, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [
    out(0, S.Scalar, R.Oscillator, P.Own),
  ])],
  [IndicatorIdentifier.MovingAverageDifferenceHann, desc(IndicatorIdentifier.MovingAverageDifferenceHann, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [
    out(0, S.Scalar, R.Oscillator, P.Own),
  ])],
  [IndicatorIdentifier.AutoCorrelationReversals, desc(IndicatorIdentifier.AutoCorrelationReversals, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [
    out(0, S.Scalar, R.Reversal, P.Own),
    out(1, S.Scalar, R.BoundedOscillator, P.Own),
  ])],
  [IndicatorIdentifier.CorrelationAngle, desc(IndicatorIdentifier.CorrelationAngle, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [
    out(0, S.Scalar, R.CyclePhase, P.Own),
    out(1, S.Scalar, R.RegimeFlag, P.Own),
    out(2, S.Scalar, R.Correlation, P.Own),
    out(3, S.Scalar, R.Correlation, P.Own),
  ])],
  [IndicatorIdentifier.CorrelationTrend, desc(IndicatorIdentifier.CorrelationTrend, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [
    out(0, S.Scalar, R.Correlation, P.Own),
  ])],
  [IndicatorIdentifier.VossPredictiveFilter, desc(IndicatorIdentifier.VossPredictiveFilter, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [
    out(0, S.Scalar, R.Oscillator, P.Own),
    out(1, S.Scalar, R.Signal, P.Own),
  ])],
  [IndicatorIdentifier.RecursiveMedianFilter, desc(IndicatorIdentifier.RecursiveMedianFilter, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [
    out(0, S.Scalar, R.Smoother, P.Price),
  ])],
  [IndicatorIdentifier.MedianAverageAdaptiveFilter, desc(IndicatorIdentifier.MedianAverageAdaptiveFilter, 'John Ehlers', A.Adaptive, I.ScalarInput, V.NoVolume, [
    out(0, S.Scalar, R.Smoother, P.Price),
  ])],
  [IndicatorIdentifier.AutoTuneFilter, desc(IndicatorIdentifier.AutoTuneFilter, 'John Ehlers', A.Adaptive, I.ScalarInput, V.NoVolume, [
    out(0, S.Scalar, R.Oscillator, P.Own),
    out(1, S.Scalar, R.Signal, P.Own),
    out(2, S.Scalar, R.CyclePeriod, P.Own),
    out(3, S.Scalar, R.Correlation, P.Own),
    out(4, S.Scalar, R.Oscillator, P.Own),
  ])],
  [IndicatorIdentifier.OneEuroFilter, desc(IndicatorIdentifier.OneEuroFilter, 'John Ehlers', A.Adaptive, I.ScalarInput, V.NoVolume, [
    out(0, S.Scalar, R.Smoother, P.Price),
  ])],
  [IndicatorIdentifier.SuperPassbandFilter, desc(IndicatorIdentifier.SuperPassbandFilter, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [
    out(0, S.Scalar, R.Oscillator, P.Own),
    out(1, S.Scalar, R.Envelope, P.Own),
    out(2, S.Scalar, R.Envelope, P.Own),
    out(3, S.Band, R.Envelope, P.Own),
  ])],
  [IndicatorIdentifier.TruncatedBandpassFilter, desc(IndicatorIdentifier.TruncatedBandpassFilter, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [
    out(0, S.Scalar, R.Oscillator, P.Own),
    out(1, S.Scalar, R.Oscillator, P.Own),
  ])],
  [IndicatorIdentifier.JackAndJill, desc(IndicatorIdentifier.JackAndJill, 'John Ehlers', A.Adaptive, I.ScalarInput, V.NoVolume, [
    out(0, S.Scalar, R.Smoother, P.Price),
    out(1, S.Scalar, R.Smoother, P.Price),
    out(2, S.Scalar, R.Oscillator, P.Own),
    out(3, S.Band, R.Envelope, P.Price),
  ])],
  [IndicatorIdentifier.QuotientTransform, desc(IndicatorIdentifier.QuotientTransform, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [
    out(0, S.Scalar, R.BoundedOscillator, P.Own),
  ])],

  [IndicatorIdentifier.FourierSeriesAnalysis, desc(IndicatorIdentifier.FourierSeriesAnalysis, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [
    out(0, S.Scalar, R.Oscillator, P.Own),
    out(1, S.Scalar, R.Signal, P.Own),
  ])],

  [IndicatorIdentifier.AmDetector, desc(IndicatorIdentifier.AmDetector, 'John Ehlers', A.Static, I.BarInput, V.NoVolume, [
    out(0, S.Scalar, R.Volatility, P.Own),
  ])],

  [IndicatorIdentifier.FmDemodulator, desc(IndicatorIdentifier.FmDemodulator, 'John Ehlers', A.Static, I.BarInput, V.NoVolume, [
    out(0, S.Scalar, R.Oscillator, P.Own),
  ])],

  [IndicatorIdentifier.ReversionIndex, desc(IndicatorIdentifier.ReversionIndex, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [
    out(0, S.Scalar, R.BoundedOscillator, P.Own),
    out(1, S.Scalar, R.Oscillator, P.Own),
    out(2, S.Scalar, R.Signal, P.Own),
    out(3, S.Band, R.Envelope, P.Own),
  ])],

  [IndicatorIdentifier.RelativeVigorIndex, desc(IndicatorIdentifier.RelativeVigorIndex, 'John Ehlers', A.Static, I.BarInput, V.NoVolume, [
    out(0, S.Scalar, R.BoundedOscillator, P.Own),
    out(1, S.Scalar, R.Signal, P.Own),
  ])],

  [IndicatorIdentifier.ContinuationIndex, desc(IndicatorIdentifier.ContinuationIndex, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.BoundedOscillator, P.Own)])],

  [IndicatorIdentifier.EvenBetterSinewave, desc(IndicatorIdentifier.EvenBetterSinewave, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.BoundedOscillator, P.Own)])],
  [IndicatorIdentifier.HilbertTransformerIndicator, desc(IndicatorIdentifier.HilbertTransformerIndicator, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume,
    [out(0, S.Scalar, R.BoundedOscillator, P.Own), out(1, S.Scalar, R.Oscillator, P.Own)])],
  [IndicatorIdentifier.MesaStochastic, desc(IndicatorIdentifier.MesaStochastic, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume,
    [out(0, S.Scalar, R.Oscillator, P.Own)])],
  [IndicatorIdentifier.SwissArmyKnife, desc(IndicatorIdentifier.SwissArmyKnife, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume,
    [out(0, S.Scalar, R.Oscillator, P.Own)])],
  [IndicatorIdentifier.FisherAdaptiveRelativeStrengthIndex, desc(IndicatorIdentifier.FisherAdaptiveRelativeStrengthIndex, 'John Ehlers', A.Adaptive, I.ScalarInput, V.NoVolume,
    [out(0, S.Scalar, R.BoundedOscillator, P.Own), out(1, S.Scalar, R.CyclePeriod, P.Own), out(2, S.Scalar, R.CyclePeriod, P.Own)])],
  [IndicatorIdentifier.FisherDeviationScaledOscillator, desc(IndicatorIdentifier.FisherDeviationScaledOscillator, 'John Ehlers', A.Adaptive, I.ScalarInput, V.NoVolume,
    [out(0, S.Scalar, R.Oscillator, P.Own)])],

  [IndicatorIdentifier.InverseFisherAdaptiveStochastic, desc(IndicatorIdentifier.InverseFisherAdaptiveStochastic, 'John Ehlers', A.Adaptive, I.ScalarInput, V.NoVolume,
    [out(0, S.Scalar, R.BoundedOscillator, P.Own), out(1, S.Scalar, R.Signal, P.Own), out(2, S.Scalar, R.CyclePeriod, P.Own), out(3, S.Scalar, R.CyclePeriod, P.Own)])],
  [IndicatorIdentifier.InverseFisherCyberCycle, desc(IndicatorIdentifier.InverseFisherCyberCycle, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume,
    [out(0, S.Scalar, R.BoundedOscillator, P.Own)])],
  [IndicatorIdentifier.DirectionalMovementHann, desc(IndicatorIdentifier.DirectionalMovementHann, 'John Ehlers', A.Static, I.BarInput, V.NoVolume,
    [out(0, S.Scalar, R.Directional, P.Own)])],
  [IndicatorIdentifier.RsiHann, desc(IndicatorIdentifier.RsiHann, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume,
    [out(0, S.Scalar, R.BoundedOscillator, P.Own)])],
  [IndicatorIdentifier.RsiNet, desc(IndicatorIdentifier.RsiNet, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume,
    [out(0, S.Scalar, R.BoundedOscillator, P.Own), out(1, S.Scalar, R.Correlation, P.Own)])],
  [IndicatorIdentifier.RocketRsi, desc(IndicatorIdentifier.RocketRsi, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume,
    [out(0, S.Scalar, R.BoundedOscillator, P.Own)])],
  [IndicatorIdentifier.MyRsi, desc(IndicatorIdentifier.MyRsi, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume,
    [out(0, S.Scalar, R.BoundedOscillator, P.Own)])],
  [IndicatorIdentifier.ModifiedRelativeStrengthIndex, desc(IndicatorIdentifier.ModifiedRelativeStrengthIndex, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume,
    [out(0, S.Scalar, R.Oscillator, P.Own)])],
  [IndicatorIdentifier.AdaptiveRelativeStrengthIndex, desc(IndicatorIdentifier.AdaptiveRelativeStrengthIndex, 'John Ehlers', A.Adaptive, I.ScalarInput, V.NoVolume,
    [out(0, S.Scalar, R.Oscillator, P.Own), out(1, S.Scalar, R.CyclePeriod, P.Own), out(2, S.Scalar, R.CyclePeriod, P.Own)])],
  [IndicatorIdentifier.AdaptiveSuperSmoother, desc(IndicatorIdentifier.AdaptiveSuperSmoother, 'John Ehlers', A.Adaptive, I.ScalarInput, V.NoVolume, [
    out(0, S.Scalar, R.Smoother, P.Price),
    out(1, S.Scalar, R.Smoother, P.Price),
    out(2, S.Scalar, R.Oscillator, P.Own),
    out(3, S.Scalar, R.CyclePeriod, P.Own),
  ])],
  [IndicatorIdentifier.AdaptiveStochastic, desc(IndicatorIdentifier.AdaptiveStochastic, 'John Ehlers', A.Adaptive, I.ScalarInput, V.NoVolume,
    [out(0, S.Scalar, R.Oscillator, P.Own), out(1, S.Scalar, R.CyclePeriod, P.Own), out(2, S.Scalar, R.CyclePeriod, P.Own)])],
  [IndicatorIdentifier.AdaptiveBandPassIndicator, desc(IndicatorIdentifier.AdaptiveBandPassIndicator, 'John Ehlers', A.Adaptive, I.ScalarInput, V.NoVolume,
    [out(0, S.Scalar, R.BoundedOscillator, P.Own), out(1, S.Scalar, R.Signal, P.Own), out(2, S.Scalar, R.CyclePeriod, P.Own), out(3, S.Scalar, R.CyclePeriod, P.Own)])],
  [IndicatorIdentifier.AdaptiveCommodityChannelIndex, desc(IndicatorIdentifier.AdaptiveCommodityChannelIndex, 'John Ehlers', A.Adaptive, I.ScalarInput, V.NoVolume,
    [out(0, S.Scalar, R.Oscillator, P.Own), out(1, S.Scalar, R.CyclePeriod, P.Own), out(2, S.Scalar, R.CyclePeriod, P.Own)])],
  [IndicatorIdentifier.SwamiCommodityChannelIndex, desc(IndicatorIdentifier.SwamiCommodityChannelIndex, 'John Ehlers', A.Static, I.BarInput, V.NoVolume,
    [out(0, S.Heatmap, R.BoundedOscillator, P.Own)])],
  [IndicatorIdentifier.SwamiRelativeStrengthIndex, desc(IndicatorIdentifier.SwamiRelativeStrengthIndex, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume,
    [out(0, S.Heatmap, R.BoundedOscillator, P.Own)])],
  [IndicatorIdentifier.SwamiStochastic, desc(IndicatorIdentifier.SwamiStochastic, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume,
    [out(0, S.Heatmap, R.BoundedOscillator, P.Own)])],
  [IndicatorIdentifier.SwamiAroon, desc(IndicatorIdentifier.SwamiAroon, 'John Ehlers', A.Static, I.BarInput, V.NoVolume,
    [out(0, S.Heatmap, R.RegimeFlag, P.Own)])],
  [IndicatorIdentifier.SwamiConvolution, desc(IndicatorIdentifier.SwamiConvolution, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume,
    [out(0, S.Heatmap, R.BoundedOscillator, P.Own)])],
  [IndicatorIdentifier.SwamiMarketMode, desc(IndicatorIdentifier.SwamiMarketMode, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume,
    [out(0, S.Heatmap, R.RegimeFlag, P.Own)])],
  [IndicatorIdentifier.SwamiSwingWave, desc(IndicatorIdentifier.SwamiSwingWave, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume,
    [out(0, S.Heatmap, R.Oscillator, P.Own)])],
  [IndicatorIdentifier.ReverseEma, desc(IndicatorIdentifier.ReverseEma, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume,
    [out(0, S.Scalar, R.Oscillator, P.Own)])],
  // ── joseph granville ───────────────────────────────────────────────────

  [IndicatorIdentifier.OnBalanceVolume, desc(IndicatorIdentifier.OnBalanceVolume, 'Joseph Granville', A.Static, I.BarInput, V.AggregateBarVolume, [out(0, S.Scalar, R.VolumeFlow, P.Own)])],

  // ── larry williams ─────────────────────────────────────────────────────

  [IndicatorIdentifier.UltimateOscillator, desc(IndicatorIdentifier.UltimateOscillator, 'Larry Williams', A.Static, I.BarInput, V.NoVolume, [out(0, S.Scalar, R.BoundedOscillator, P.Own)])],
  [IndicatorIdentifier.WilliamsPercentR, desc(IndicatorIdentifier.WilliamsPercentR, 'Larry Williams', A.Static, I.BarInput, V.NoVolume, [out(0, S.Scalar, R.BoundedOscillator, P.Own)])],

  // ── manfred durschner ──────────────────────────────────────────────────

      // ── lars von thienen ──────────────────────────────────────────────────
[IndicatorIdentifier.BartelsPeriodicityScore, desc(IndicatorIdentifier.BartelsPeriodicityScore,"Lars von Thienen",Adaptivity.Static,InputRequirement.ScalarInput,VolumeUsage.NoVolume,[out(0,Shape.Scalar,Role.Oscillator,Pane.Own),out(1,Shape.Scalar,Role.BoundedOscillator,Pane.Own),out(2,Shape.Scalar,Role.Oscillator,Pane.Own),])],
[IndicatorIdentifier.CompleteCycleScanner, desc(IndicatorIdentifier.CompleteCycleScanner,"Lars von Thienen",Adaptivity.Adaptive,InputRequirement.ScalarInput,VolumeUsage.NoVolume,[out(0,Shape.Heatmap,Role.Spectrum,Pane.Own),out(1,Shape.Heatmap,Role.Spectrum,Pane.Own),out(2,Shape.Scalar,Role.CyclePeriod,Pane.Own),out(3,Shape.Scalar,Role.Oscillator,Pane.Own),])],
[IndicatorIdentifier.CompositeCycle, desc(IndicatorIdentifier.CompositeCycle,"Lars von Thienen",Adaptivity.Static,InputRequirement.ScalarInput,VolumeUsage.NoVolume,[out(0,Shape.Scalar,Role.CyclePhase,Pane.Own),out(1,Shape.Scalar,Role.Oscillator,Pane.Own),out(2,Shape.Scalar,Role.CyclePhase,Pane.Own),])],
[IndicatorIdentifier.CyclePhaseScore, desc(IndicatorIdentifier.CyclePhaseScore,"Lars von Thienen",Adaptivity.Adaptive,InputRequirement.ScalarInput,VolumeUsage.NoVolume,[out(0,Shape.Scalar,Role.BoundedOscillator,Pane.Own),out(1,Shape.Scalar,Role.CyclePeriod,Pane.Own),out(2,Shape.Scalar,Role.CyclePhase,Pane.Own),])],
[IndicatorIdentifier.CyclePolarity, desc(IndicatorIdentifier.CyclePolarity,"Lars von Thienen",Adaptivity.Static,InputRequirement.ScalarInput,VolumeUsage.NoVolume,[out(0,Shape.Scalar,Role.RegimeFlag,Pane.Own),out(1,Shape.Scalar,Role.CyclePhase,Pane.Own),out(2,Shape.Scalar,Role.CyclePhase,Pane.Own),out(3,Shape.Scalar,Role.Oscillator,Pane.Own),out(4,Shape.Scalar,Role.Oscillator,Pane.Own),])],
[IndicatorIdentifier.CycleStrength, desc(IndicatorIdentifier.CycleStrength,"Lars von Thienen",Adaptivity.Static,InputRequirement.ScalarInput,VolumeUsage.NoVolume,[out(0,Shape.Scalar,Role.Oscillator,Pane.Own),out(1,Shape.Scalar,Role.Oscillator,Pane.Own),out(2,Shape.Scalar,Role.CyclePhase,Pane.Own),])],
[IndicatorIdentifier.CycleSwingMomentum, desc(IndicatorIdentifier.CycleSwingMomentum,"Lars von Thienen",Adaptivity.Static,InputRequirement.ScalarInput,VolumeUsage.NoVolume,[out(0,Shape.Scalar,Role.Oscillator,Pane.Own),out(1,Shape.Scalar,Role.Envelope,Pane.Own),out(2,Shape.Scalar,Role.Envelope,Pane.Own),out(3,Shape.Scalar,Role.RegimeFlag,Pane.Own),out(4,Shape.Band,Role.Envelope,Pane.Own),])],
[IndicatorIdentifier.CyclicSmoothedRelativeStrengthIndex, desc(IndicatorIdentifier.CyclicSmoothedRelativeStrengthIndex,"Lars von Thienen",Adaptivity.Static,InputRequirement.ScalarInput,VolumeUsage.NoVolume,[out(0,Shape.Scalar,Role.BoundedOscillator,Pane.Own),out(1,Shape.Scalar,Role.Envelope,Pane.Own),out(2,Shape.Scalar,Role.Envelope,Pane.Own),out(3,Shape.Band,Role.Envelope,Pane.Own),])],
[IndicatorIdentifier.DetrendedRhythmOscillators, desc(IndicatorIdentifier.DetrendedRhythmOscillators,"Lars von Thienen",Adaptivity.Static,InputRequirement.ScalarInput,VolumeUsage.NoVolume,[out(0,Shape.Scalar,Role.Oscillator,Pane.Own),out(1,Shape.Scalar,Role.RegimeFlag,Pane.Own),out(2,Shape.Scalar,Role.CyclePeriod,Pane.Own),out(3,Shape.Scalar,Role.Oscillator,Pane.Own),out(4,Shape.Scalar,Role.Reversal,Pane.Own),])],
[IndicatorIdentifier.DominantMarketVibration, desc(IndicatorIdentifier.DominantMarketVibration,"Lars von Thienen",Adaptivity.Adaptive,InputRequirement.ScalarInput,VolumeUsage.NoVolume,[out(0,Shape.Scalar,Role.CyclePeriod,Pane.Own),out(1,Shape.Scalar,Role.Oscillator,Pane.Own),out(2,Shape.Scalar,Role.CyclePhase,Pane.Own),out(3,Shape.Scalar,Role.Oscillator,Pane.Own),out(4,Shape.Scalar,Role.BoundedOscillator,Pane.Own),out(5,Shape.Scalar,Role.CyclePhase,Pane.Own),out(6,Shape.Scalar,Role.Oscillator,Pane.Own),out(7,Shape.Scalar,Role.Reversal,Pane.Own),out(8,Shape.Scalar,Role.Reversal,Pane.Own),])],
[IndicatorIdentifier.DynamicCycleExplorer, desc(IndicatorIdentifier.DynamicCycleExplorer,"Lars von Thienen",Adaptivity.Adaptive,InputRequirement.ScalarInput,VolumeUsage.NoVolume,[out(0,Shape.Scalar,Role.CyclePhase,Pane.Own),out(1,Shape.Scalar,Role.CyclePeriod,Pane.Own),out(2,Shape.Scalar,Role.CyclePhase,Pane.Own),out(3,Shape.Scalar,Role.Reversal,Pane.Own),out(4,Shape.Scalar,Role.Reversal,Pane.Own),out(5,Shape.Scalar,Role.Oscillator,Pane.Own),out(6,Shape.Scalar,Role.Reversal,Pane.Own),out(7,Shape.Scalar,Role.CyclePhase,Pane.Own),out(8,Shape.Polyline,Role.Polyline,Pane.Own),])],
[IndicatorIdentifier.GoertzelCycleSpectrum, desc(IndicatorIdentifier.GoertzelCycleSpectrum,"Lars von Thienen",Adaptivity.Static,InputRequirement.ScalarInput,VolumeUsage.NoVolume,[out(0,Shape.Heatmap,Role.Spectrum,Pane.Own),out(1,Shape.Heatmap,Role.Spectrum,Pane.Own),out(2,Shape.Heatmap,Role.Spectrum,Pane.Own),out(3,Shape.Scalar,Role.CyclePeriod,Pane.Own),out(4,Shape.Scalar,Role.Oscillator,Pane.Own),out(5,Shape.Scalar,Role.CyclePhase,Pane.Own),])],
[IndicatorIdentifier.HodrickPrescottSmoothingAndDetrending, desc(IndicatorIdentifier.HodrickPrescottSmoothingAndDetrending,"Lars von Thienen",Adaptivity.Static,InputRequirement.ScalarInput,VolumeUsage.NoVolume,[out(0,Shape.Scalar,Role.Smoother,Pane.Price),out(1,Shape.Scalar,Role.Oscillator,Pane.Own),])],
[IndicatorIdentifier.MetonicRelativeStrengthIndex, desc(IndicatorIdentifier.MetonicRelativeStrengthIndex,"Lars von Thienen",Adaptivity.Static,InputRequirement.ScalarInput,VolumeUsage.NoVolume,[out(0,Shape.Scalar,Role.BoundedOscillator,Pane.Own),out(1,Shape.Scalar,Role.BoundedOscillator,Pane.Own),])],
[IndicatorIdentifier.MetonicSentimentIndex, desc(IndicatorIdentifier.MetonicSentimentIndex,"Lars von Thienen",Adaptivity.Static,InputRequirement.BarInput,VolumeUsage.NoVolume,[out(0,Shape.Scalar,Role.BoundedOscillator,Pane.Own),out(1,Shape.Scalar,Role.BoundedOscillator,Pane.Own),out(2,Shape.Scalar,Role.Smoother,Pane.Price),out(3,Shape.Scalar,Role.Smoother,Pane.Price),])],
[IndicatorIdentifier.MetonicWilliamsPercentR, desc(IndicatorIdentifier.MetonicWilliamsPercentR,"Lars von Thienen",Adaptivity.Static,InputRequirement.BarInput,VolumeUsage.NoVolume,[out(0,Shape.Scalar,Role.BoundedOscillator,Pane.Own),out(1,Shape.Scalar,Role.BoundedOscillator,Pane.Own),])],
[IndicatorIdentifier.PhasingOscillator, desc(IndicatorIdentifier.PhasingOscillator,"Lars von Thienen",Adaptivity.Adaptive,InputRequirement.ScalarInput,VolumeUsage.NoVolume,[out(0,Shape.Scalar,Role.BoundedOscillator,Pane.Own),out(1,Shape.Scalar,Role.BoundedOscillator,Pane.Own),out(2,Shape.Scalar,Role.BoundedOscillator,Pane.Own),out(3,Shape.Scalar,Role.CyclePeriod,Pane.Own),out(4,Shape.Scalar,Role.CyclePeriod,Pane.Own),])],
[IndicatorIdentifier.LarsVonThienenZeroLagExponentialMovingAverage, desc(IndicatorIdentifier.LarsVonThienenZeroLagExponentialMovingAverage,"Lars von Thienen",Adaptivity.Static,InputRequirement.ScalarInput,VolumeUsage.NoVolume,[out(0,Shape.Scalar,Role.Smoother,Pane.Price),])],

[IndicatorIdentifier.NewMovingAverage, desc(IndicatorIdentifier.NewMovingAverage, 'Manfred Dürschner', A.Static, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.Smoother, P.Price)])],

  // ── marc chaikin ───────────────────────────────────────────────────────

  [IndicatorIdentifier.AdvanceDecline, desc(IndicatorIdentifier.AdvanceDecline, 'Marc Chaikin', A.Static, I.BarInput, V.AggregateBarVolume, [out(0, S.Scalar, R.VolumeFlow, P.Own)])],
  [IndicatorIdentifier.AdvanceDeclineOscillator, desc(IndicatorIdentifier.AdvanceDeclineOscillator, 'Marc Chaikin', A.Static, I.BarInput, V.AggregateBarVolume, [out(0, S.Scalar, R.VolumeFlow, P.Own)])],

  // ── mark jurik ─────────────────────────────────────────────────────────

  [IndicatorIdentifier.JurikAdaptiveRelativeTrendStrengthIndex, desc(IndicatorIdentifier.JurikAdaptiveRelativeTrendStrengthIndex, 'Mark Jurik', A.Adaptive, I.ScalarInput, V.NoVolume, [out(1, S.Scalar, R.Oscillator, P.Own)])],
  [IndicatorIdentifier.JurikAdaptiveZeroLagVelocity, desc(IndicatorIdentifier.JurikAdaptiveZeroLagVelocity, 'Mark Jurik', A.Adaptive, I.ScalarInput, V.NoVolume, [out(1, S.Scalar, R.Oscillator, P.Own)])],
  [IndicatorIdentifier.JurikCommodityChannelIndex, desc(IndicatorIdentifier.JurikCommodityChannelIndex, 'Mark Jurik', A.Adaptive, I.ScalarInput, V.NoVolume, [out(1, S.Scalar, R.Oscillator, P.Own)])],
  [IndicatorIdentifier.JurikCompositeFractalBehaviorIndex, desc(IndicatorIdentifier.JurikCompositeFractalBehaviorIndex, 'Mark Jurik', A.Static, I.ScalarInput, V.NoVolume, [out(1, S.Scalar, R.Oscillator, P.Own)])],
  [IndicatorIdentifier.JurikDirectionalMovementIndex, desc(IndicatorIdentifier.JurikDirectionalMovementIndex, 'Mark Jurik', A.Adaptive, I.BarInput, V.NoVolume, [
    out(1, S.Scalar, R.Oscillator, P.Own),
    out(2, S.Scalar, R.Oscillator, P.Own),
    out(3, S.Scalar, R.Oscillator, P.Own),
  ])],
  [IndicatorIdentifier.JurikFractalAdaptiveZeroLagVelocity, desc(IndicatorIdentifier.JurikFractalAdaptiveZeroLagVelocity, 'Mark Jurik', A.Adaptive, I.ScalarInput, V.NoVolume, [out(1, S.Scalar, R.Oscillator, P.Own)])],
  [IndicatorIdentifier.JurikMovingAverage, desc(IndicatorIdentifier.JurikMovingAverage, 'Mark Jurik', A.Adaptive, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.Smoother, P.Price)])],
  [IndicatorIdentifier.JurikRelativeTrendStrengthIndex, desc(IndicatorIdentifier.JurikRelativeTrendStrengthIndex, 'Mark Jurik', A.Static, I.ScalarInput, V.NoVolume, [out(1, S.Scalar, R.Oscillator, P.Own)])],
  [IndicatorIdentifier.JurikTurningPointOscillator, desc(IndicatorIdentifier.JurikTurningPointOscillator, 'Mark Jurik', A.Static, I.ScalarInput, V.NoVolume, [out(1, S.Scalar, R.Oscillator, P.Own)])],
  [IndicatorIdentifier.JurikWaveletSampler, desc(IndicatorIdentifier.JurikWaveletSampler, 'Mark Jurik', A.Static, I.ScalarInput, V.NoVolume, [out(1, S.Scalar, R.Smoother, P.Price)])],
  [IndicatorIdentifier.JurikZeroLagVelocity, desc(IndicatorIdentifier.JurikZeroLagVelocity, 'Mark Jurik', A.Adaptive, I.ScalarInput, V.NoVolume, [out(1, S.Scalar, R.Oscillator, P.Own)])],

  // ── patrick mulloy ─────────────────────────────────────────────────────

  [IndicatorIdentifier.DoubleExponentialMovingAverage, desc(IndicatorIdentifier.DoubleExponentialMovingAverage, 'Patrick Mulloy', A.Static, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.Smoother, P.Price)])],
  [IndicatorIdentifier.TripleExponentialMovingAverage, desc(IndicatorIdentifier.TripleExponentialMovingAverage, 'Patrick Mulloy', A.Static, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.Smoother, P.Price)])],

  // ── perry kaufman ──────────────────────────────────────────────────────

  [IndicatorIdentifier.KaufmanAdaptiveMovingAverage, desc(IndicatorIdentifier.KaufmanAdaptiveMovingAverage, 'Perry Kaufman', A.Adaptive, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.Smoother, P.Price)])],

  // ── tim tillson ────────────────────────────────────────────────────────

  [IndicatorIdentifier.T2ExponentialMovingAverage, desc(IndicatorIdentifier.T2ExponentialMovingAverage, 'Tim Tillson', A.Static, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.Smoother, P.Price)])],
  [IndicatorIdentifier.T3ExponentialMovingAverage, desc(IndicatorIdentifier.T3ExponentialMovingAverage, 'Tim Tillson', A.Static, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.Smoother, P.Price)])],

  // ── tushar chande ──────────────────────────────────────────────────────

  [IndicatorIdentifier.Aroon, desc(IndicatorIdentifier.Aroon, 'Tushar Chande', A.Static, I.BarInput, V.NoVolume, [
    out(0, S.Scalar, R.BoundedOscillator, P.Own),
    out(1, S.Scalar, R.BoundedOscillator, P.Own),
    out(2, S.Scalar, R.Oscillator, P.Own),
  ])],
  [IndicatorIdentifier.ChandeMomentumOscillator, desc(IndicatorIdentifier.ChandeMomentumOscillator, 'Tushar Chande', A.Static, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.BoundedOscillator, P.Own)])],
  [IndicatorIdentifier.StochasticRelativeStrengthIndex, desc(IndicatorIdentifier.StochasticRelativeStrengthIndex, 'Tushar Chande', A.Static, I.ScalarInput, V.NoVolume, [
    out(0, S.Scalar, R.BoundedOscillator, P.Own),
    out(1, S.Scalar, R.Signal, P.Own),
  ])],

  // ── vladimir kravchuk ──────────────────────────────────────────────────

  [IndicatorIdentifier.AdaptiveTrendAndCycleFilter, desc(IndicatorIdentifier.AdaptiveTrendAndCycleFilter, 'Vladimir Kravchuk', A.Adaptive, I.ScalarInput, V.NoVolume, [
    out(0, S.Scalar, R.Smoother, P.Price),
    out(1, S.Scalar, R.Smoother, P.Price),
    out(2, S.Scalar, R.Smoother, P.Price),
    out(3, S.Scalar, R.Smoother, P.Price),
    out(4, S.Scalar, R.Smoother, P.Price),
    out(5, S.Scalar, R.Oscillator, P.Own),
    out(6, S.Scalar, R.Oscillator, P.Own),
    out(7, S.Scalar, R.Oscillator, P.Own),
  ])],

  // ── welles wilder ──────────────────────────────────────────────────────

  [IndicatorIdentifier.AverageDirectionalMovementIndex, desc(IndicatorIdentifier.AverageDirectionalMovementIndex, 'Welles Wilder', A.Static, I.BarInput, V.NoVolume, [
    out(0, S.Scalar, R.BoundedOscillator, P.Own),
    out(1, S.Scalar, R.BoundedOscillator, P.Own),
    out(2, S.Scalar, R.Directional, P.Own),
    out(3, S.Scalar, R.Directional, P.Own),
    out(4, S.Scalar, R.Directional, P.Own),
    out(5, S.Scalar, R.Directional, P.Own),
    out(6, S.Scalar, R.Volatility, P.Own),
    out(7, S.Scalar, R.Volatility, P.Own),
  ])],
  [IndicatorIdentifier.AverageDirectionalMovementIndexRating, desc(IndicatorIdentifier.AverageDirectionalMovementIndexRating, 'Welles Wilder', A.Static, I.BarInput, V.NoVolume, [
    out(0, S.Scalar, R.BoundedOscillator, P.Own),
    out(1, S.Scalar, R.BoundedOscillator, P.Own),
    out(2, S.Scalar, R.BoundedOscillator, P.Own),
    out(3, S.Scalar, R.Directional, P.Own),
    out(4, S.Scalar, R.Directional, P.Own),
    out(5, S.Scalar, R.Directional, P.Own),
    out(6, S.Scalar, R.Directional, P.Own),
    out(7, S.Scalar, R.Volatility, P.Own),
    out(8, S.Scalar, R.Volatility, P.Own),
  ])],
  [IndicatorIdentifier.AverageTrueRange, desc(IndicatorIdentifier.AverageTrueRange, 'Welles Wilder', A.Static, I.BarInput, V.NoVolume, [out(0, S.Scalar, R.Volatility, P.Own)])],
  [IndicatorIdentifier.DirectionalIndicatorMinus, desc(IndicatorIdentifier.DirectionalIndicatorMinus, 'Welles Wilder', A.Static, I.BarInput, V.NoVolume, [
    out(0, S.Scalar, R.Directional, P.Own),
    out(1, S.Scalar, R.Directional, P.Own),
    out(2, S.Scalar, R.Volatility, P.Own),
    out(3, S.Scalar, R.Volatility, P.Own),
  ])],
  [IndicatorIdentifier.DirectionalIndicatorPlus, desc(IndicatorIdentifier.DirectionalIndicatorPlus, 'Welles Wilder', A.Static, I.BarInput, V.NoVolume, [
    out(0, S.Scalar, R.Directional, P.Own),
    out(1, S.Scalar, R.Directional, P.Own),
    out(2, S.Scalar, R.Volatility, P.Own),
    out(3, S.Scalar, R.Volatility, P.Own),
  ])],
  [IndicatorIdentifier.DirectionalMovementIndex, desc(IndicatorIdentifier.DirectionalMovementIndex, 'Welles Wilder', A.Static, I.BarInput, V.NoVolume, [
    out(0, S.Scalar, R.BoundedOscillator, P.Own),
    out(1, S.Scalar, R.Directional, P.Own),
    out(2, S.Scalar, R.Directional, P.Own),
    out(3, S.Scalar, R.Directional, P.Own),
    out(4, S.Scalar, R.Directional, P.Own),
    out(5, S.Scalar, R.Volatility, P.Own),
    out(6, S.Scalar, R.Volatility, P.Own),
  ])],
  [IndicatorIdentifier.DirectionalMovementMinus, desc(IndicatorIdentifier.DirectionalMovementMinus, 'Welles Wilder', A.Static, I.BarInput, V.NoVolume, [out(0, S.Scalar, R.Directional, P.Own)])],
  [IndicatorIdentifier.DirectionalMovementPlus, desc(IndicatorIdentifier.DirectionalMovementPlus, 'Welles Wilder', A.Static, I.BarInput, V.NoVolume, [out(0, S.Scalar, R.Directional, P.Own)])],
  [IndicatorIdentifier.NormalizedAverageTrueRange, desc(IndicatorIdentifier.NormalizedAverageTrueRange, 'Welles Wilder', A.Static, I.BarInput, V.NoVolume, [out(0, S.Scalar, R.Volatility, P.Own)])],
  [IndicatorIdentifier.ParabolicStopAndReverse, desc(IndicatorIdentifier.ParabolicStopAndReverse, 'Welles Wilder', A.Static, I.BarInput, V.NoVolume, [out(0, S.Scalar, R.Overlay, P.Price)])],
  [IndicatorIdentifier.RelativeStrengthIndex, desc(IndicatorIdentifier.RelativeStrengthIndex, 'Welles Wilder', A.Static, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.BoundedOscillator, P.Own)])],
  [IndicatorIdentifier.TrueRange, desc(IndicatorIdentifier.TrueRange, 'Welles Wilder', A.Static, I.BarInput, V.NoVolume, [out(0, S.Scalar, R.Volatility, P.Own)])],

  // ── custom ────────────────────────────────────────────────────────────

  [IndicatorIdentifier.GoertzelSpectrum, desc(IndicatorIdentifier.GoertzelSpectrum, 'Custom', A.Static, I.ScalarInput, V.NoVolume, [out(0, S.Heatmap, R.Spectrum, P.Own)])],
  [IndicatorIdentifier.MaximumEntropySpectrum, desc(IndicatorIdentifier.MaximumEntropySpectrum, 'Custom', A.Static, I.ScalarInput, V.NoVolume, [out(0, S.Heatmap, R.Spectrum, P.Own)])],

  // ── jean-philippe poton ───────────────────────────────────────────────

  [IndicatorIdentifier.FractalDimensionIndex, desc(IndicatorIdentifier.FractalDimensionIndex, 'Jean-Philippe Poton', A.Static, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.Oscillator, P.Own)])],
  [IndicatorIdentifier.FractalGraphDimensionIndex, desc(IndicatorIdentifier.FractalGraphDimensionIndex, 'Jean-Philippe Poton', A.Static, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.Oscillator, P.Own), out(1, S.Scalar, R.Oscillator, P.Own), out(2, S.Scalar, R.Oscillator, P.Own), out(3, S.Scalar, R.Oscillator, P.Own), out(4, S.Band, R.Envelope, P.Own)])],
  [IndicatorIdentifier.FractalAdaptiveSimpleMovingAverage, desc(IndicatorIdentifier.FractalAdaptiveSimpleMovingAverage, 'Jean-Philippe Poton', A.Adaptive, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.Smoother, P.Price)])],
  [IndicatorIdentifier.FractalAdaptiveSimpleMovingAverage2, desc(IndicatorIdentifier.FractalAdaptiveSimpleMovingAverage2, 'Jean-Philippe Poton', A.Adaptive, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.Smoother, P.Price)])],
  [IndicatorIdentifier.RescaledFractalAdaptiveSimpleMovingAverage, desc(IndicatorIdentifier.RescaledFractalAdaptiveSimpleMovingAverage, 'Jean-Philippe Poton', A.Adaptive, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.Smoother, P.Price)])],
  [IndicatorIdentifier.FractalBands, desc(IndicatorIdentifier.FractalBands, 'Jean-Philippe Poton', A.Adaptive, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.Smoother, P.Price), out(1, S.Scalar, R.Envelope, P.Price), out(2, S.Scalar, R.Envelope, P.Price), out(3, S.Band, R.Envelope, P.Price)])],
  [IndicatorIdentifier.FractalBandsHybrideAdaptive, desc(IndicatorIdentifier.FractalBandsHybrideAdaptive, 'Jean-Philippe Poton', A.Adaptive, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.Smoother, P.Price), out(1, S.Scalar, R.Envelope, P.Price), out(2, S.Scalar, R.Envelope, P.Price), out(3, S.Band, R.Envelope, P.Price)])],
  [IndicatorIdentifier.FractionalBands, desc(IndicatorIdentifier.FractionalBands, 'Jean-Philippe Poton', A.Adaptive, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.Smoother, P.Price), out(1, S.Scalar, R.Envelope, P.Price), out(2, S.Scalar, R.Envelope, P.Price), out(3, S.Band, R.Envelope, P.Price)])],
  [IndicatorIdentifier.HurstDifference, desc(IndicatorIdentifier.HurstDifference, 'Jean-Philippe Poton', A.Static, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.Oscillator, P.Own), out(1, S.Scalar, R.Oscillator, P.Own)])],

  // ── doug schaff ───────────────────────────────────────────────────────
  
  [IndicatorIdentifier.SchaffTrendCycle, desc(IndicatorIdentifier.SchaffTrendCycle, 'Doug Schaff', A.Static, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.BoundedOscillator, P.Own), out(1, S.Scalar, R.Oscillator, P.Own), out(2, S.Scalar, R.BoundedOscillator, P.Own)])],

  // ── don mak ───────────────────────────────────────────────────────────
  
  [IndicatorIdentifier.AdaptiveExponentialMovingAverage, desc(IndicatorIdentifier.AdaptiveExponentialMovingAverage, 'Don Mak', A.Adaptive, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.Smoother, P.Price), out(1, S.Scalar, R.CyclePeriod, P.Own), out(2, S.Scalar, R.BoundedOscillator, P.Own)])],
  [IndicatorIdentifier.InstantaneousSineWavePeriod, desc(IndicatorIdentifier.InstantaneousSineWavePeriod, 'Don Mak', A.Static, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.CyclePeriod, P.Own), out(1, S.Scalar, R.CyclePeriod, P.Own), out(2, S.Scalar, R.Oscillator, P.Own), out(3, S.Scalar, R.Oscillator, P.Own), out(4, S.Scalar, R.Oscillator, P.Own), out(5, S.Scalar, R.CyclePhase, P.Own), out(6, S.Scalar, R.Overlay, P.Price)])],
  [IndicatorIdentifier.PolynomialFitDerivative, desc(IndicatorIdentifier.PolynomialFitDerivative, 'Don Mak', A.Static, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.Oscillator, P.Own)])],
  [IndicatorIdentifier.MexicanHatWavelet, desc(IndicatorIdentifier.MexicanHatWavelet, 'Don Mak', A.Static, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.Oscillator, P.Own)])],
  [IndicatorIdentifier.SincWaveletBandpass, desc(IndicatorIdentifier.SincWaveletBandpass, 'Don Mak', A.Static, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.Oscillator, P.Own)])],
  [IndicatorIdentifier.ModifiedExponentialMovingAverage, desc(IndicatorIdentifier.ModifiedExponentialMovingAverage, 'Don Mak', A.Static, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.Smoother, P.Price)])],
  [IndicatorIdentifier.VelocityCorrectedExponentialMovingAverage, desc(IndicatorIdentifier.VelocityCorrectedExponentialMovingAverage, 'Don Mak', A.Static, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.Smoother, P.Price)])],
  [IndicatorIdentifier.PolynomialForecast, desc(IndicatorIdentifier.PolynomialForecast, 'Don Mak', A.Static, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.Forecast, P.Price)])],
  [IndicatorIdentifier.ParabolicVertex, desc(IndicatorIdentifier.ParabolicVertex, 'Don Mak', A.Static, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.Reversal, P.Own)])],
  [IndicatorIdentifier.CubicVertex, desc(IndicatorIdentifier.CubicVertex, 'Don Mak', A.Static, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.Reversal, P.Own), out(1, S.Scalar, R.Reversal, P.Own)])],
  [IndicatorIdentifier.QuantumPriceLevels, desc(IndicatorIdentifier.QuantumPriceLevels, 'Raymond Lee', A.Static, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.Oscillator, P.Own), out(1, S.Scalar, R.Volatility, P.Own), out(2, S.Levels, R.Distribution, P.Own), out(3, S.Levels, R.SupportResistance, P.Price), out(4, S.Levels, R.SupportResistance, P.Price)])],
  [IndicatorIdentifier.MovingMiniMax, desc(IndicatorIdentifier.MovingMiniMax, 'Zurab Silagadze', A.Static, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.Reversal, P.Own), out(1, S.Scalar, R.Reversal, P.Own), out(2, S.Levels, R.SupportResistance, P.Price), out(3, S.Levels, R.SupportResistance, P.Price), out(4, S.Polyline, R.Distribution, P.Own), out(5, S.Polyline, R.Distribution, P.Own)])],

  // ── william blau ───────────────────────────────────────────────────────
  [IndicatorIdentifier.TrueStrengthIndex, desc(IndicatorIdentifier.TrueStrengthIndex, 'William Blau', A.Static, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.BoundedOscillator, P.Own), out(1, S.Scalar, R.Signal, P.Own)])],
  [IndicatorIdentifier.ErgodicOscillator, desc(IndicatorIdentifier.ErgodicOscillator, 'William Blau', A.Static, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.BoundedOscillator, P.Own), out(1, S.Scalar, R.Signal, P.Own)])],
  [IndicatorIdentifier.MeanDeviationIndex, desc(IndicatorIdentifier.MeanDeviationIndex, 'William Blau', A.Static, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.Oscillator, P.Own), out(1, S.Scalar, R.Signal, P.Own)])],
  [IndicatorIdentifier.MacdIndex, desc(IndicatorIdentifier.MacdIndex, 'William Blau', A.Static, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.Oscillator, P.Own), out(1, S.Scalar, R.Signal, P.Own)])],
  [IndicatorIdentifier.DoubleSmoothedMomenta, desc(IndicatorIdentifier.DoubleSmoothedMomenta, 'William Blau', A.Static, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.BoundedOscillator, P.Own)])],
  [IndicatorIdentifier.CandlestickMomentumIndex, desc(IndicatorIdentifier.CandlestickMomentumIndex, 'William Blau', A.Static, I.BarInput, V.NoVolume, [out(0, S.Scalar, R.BoundedOscillator, P.Own), out(1, S.Scalar, R.Signal, P.Own)])],
  [IndicatorIdentifier.CandlestickStrengthIndex, desc(IndicatorIdentifier.CandlestickStrengthIndex, 'William Blau', A.Static, I.BarInput, V.NoVolume, [out(0, S.Scalar, R.BoundedOscillator, P.Own), out(1, S.Scalar, R.Signal, P.Own)])],
  [IndicatorIdentifier.StochasticMomentumIndex, desc(IndicatorIdentifier.StochasticMomentumIndex, 'William Blau', A.Static, I.BarInput, V.NoVolume, [out(0, S.Scalar, R.BoundedOscillator, P.Own), out(1, S.Scalar, R.Signal, P.Own)])],
  [IndicatorIdentifier.DoubleSmoothedStochastic, desc(IndicatorIdentifier.DoubleSmoothedStochastic, 'William Blau', A.Static, I.BarInput, V.NoVolume, [out(0, S.Scalar, R.BoundedOscillator, P.Own), out(1, S.Scalar, R.Signal, P.Own)])],
  [IndicatorIdentifier.DirectionalTrendIndex, desc(IndicatorIdentifier.DirectionalTrendIndex, 'William Blau', A.Static, I.BarInput, V.NoVolume, [out(0, S.Scalar, R.BoundedOscillator, P.Own), out(1, S.Scalar, R.Signal, P.Own)])],
  [IndicatorIdentifier.TickVolumeIndicator, desc(IndicatorIdentifier.TickVolumeIndicator, 'William Blau', A.Static, I.BarInput, V.NoVolume, [out(0, S.Scalar, R.BoundedOscillator, P.Own)])],
  [IndicatorIdentifier.SlopeDivergenceTsiFilter, desc(IndicatorIdentifier.SlopeDivergenceTsiFilter, 'William Blau', A.Static, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.BoundedOscillator, P.Own)])],
  [IndicatorIdentifier.AdxTypeFilter, desc(IndicatorIdentifier.AdxTypeFilter, 'William Blau', A.Static, I.BarInput, V.NoVolume, [out(0, S.Scalar, R.Oscillator, P.Own)])],
  [IndicatorIdentifier.NonambiguousTrendFilter, desc(IndicatorIdentifier.NonambiguousTrendFilter, 'William Blau', A.Static, I.BarInput, V.NoVolume, [out(0, S.Scalar, R.Oscillator, P.Own)])],
// ── Lars von Thienen research ──

]);

/**
 * Returns the taxonomic descriptor for the given indicator identifier, or
 * `undefined` if no descriptor is registered for the identifier.
 */
export function descriptorOf(id: IndicatorIdentifier): Descriptor | undefined {
  return descriptors.get(id);
}

/** Returns a copy of the full descriptor registry. */
export function getDescriptors(): Map<IndicatorIdentifier, Descriptor> {
  return new Map(descriptors);
}
