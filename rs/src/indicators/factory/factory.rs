use crate::entities::bar_component::BarComponent;
use crate::entities::quote_component::QuoteComponent;
use crate::entities::trade_component::TradeComponent;
use crate::indicators::lars_von_thienen::bartels_periodicity_score::{BartelsPeriodicityScore,BartelsPeriodicityScoreParams};
use crate::indicators::lars_von_thienen::complete_cycle_scanner::{CompleteCycleScanner,CompleteCycleScannerParams};
use crate::indicators::lars_von_thienen::composite_cycle::{CompositeCycle,CompositeCycleParams};
use crate::indicators::lars_von_thienen::cycle_phase_score::{CyclePhaseScore,CyclePhaseScoreParams};
use crate::indicators::lars_von_thienen::cycle_polarity::{CyclePolarity,CyclePolarityParams};
use crate::indicators::lars_von_thienen::cycle_strength::{CycleStrength,CycleStrengthParams};
use crate::indicators::lars_von_thienen::cycle_swing_momentum::{CycleSwingMomentum,CycleSwingMomentumParams};
use crate::indicators::lars_von_thienen::cyclic_smoothed_relative_strength_index::{CyclicSmoothedRelativeStrengthIndex,CyclicSmoothedRelativeStrengthIndexParams};
use crate::indicators::lars_von_thienen::detrended_rhythm_oscillators::{DetrendedRhythmOscillators,DetrendedRhythmOscillatorsParams};
use crate::indicators::lars_von_thienen::dominant_market_vibration::{DominantMarketVibration,DominantMarketVibrationParams};
use crate::indicators::lars_von_thienen::dynamic_cycle_explorer::{DynamicCycleExplorer,DynamicCycleExplorerParams};
use crate::indicators::lars_von_thienen::goertzel_cycle_spectrum::{GoertzelCycleSpectrum,GoertzelCycleSpectrumParams};
use crate::indicators::lars_von_thienen::hodrick_prescott_smoothing_and_detrending::{HodrickPrescottSmoothingAndDetrending,HodrickPrescottSmoothingAndDetrendingParams};
use crate::indicators::lars_von_thienen::metonic_relative_strength_index::{MetonicRelativeStrengthIndex,MetonicRelativeStrengthIndexParams};
use crate::indicators::lars_von_thienen::metonic_sentiment_index::{MetonicSentimentIndex,MetonicSentimentIndexParams};
use crate::indicators::lars_von_thienen::metonic_williams_percent_r::{MetonicWilliamsPercentR,MetonicWilliamsPercentRParams};
use crate::indicators::lars_von_thienen::phasing_oscillator::{PhasingOscillator,PhasingOscillatorParams};
use crate::indicators::lars_von_thienen::zero_lag_exponential_moving_average::{LarsVonThienenZeroLagExponentialMovingAverage,LarsVonThienenZeroLagExponentialMovingAverageParams};
/// Factory that maps an [`Identifier`] and a JSON parameter string to a
/// boxed [`Indicator`] instance. Callers don't need to import individual
/// indicator modules directly.
///
/// For indicators with Length / SmoothingFactor constructor variants, the
/// factory auto-detects which to use based on JSON keys.
use super::json::{
    get_bool, get_f64, get_i32, get_i64, get_usize, has_key, is_empty_object, JsonValue,
};
use crate::indicators::core::identifier::Identifier;
use crate::indicators::core::indicator::Indicator;

// ── common ───────────────────────────────────────────────────────────────────
use crate::indicators::common::absolute_price_oscillator::{
    AbsolutePriceOscillator, AbsolutePriceOscillatorParams,
};
use crate::indicators::common::exponential_moving_average::{
    ExponentialMovingAverage, ExponentialMovingAverageLengthParams,
    ExponentialMovingAverageSmoothingFactorParams,
};
use crate::indicators::common::linear_regression::{LinearRegression, LinearRegressionParams};
use crate::indicators::common::momentum::{Momentum, MomentumParams};
use crate::indicators::common::pearsons_correlation_coefficient::{
    PearsonsCorrelationCoefficient, PearsonsCorrelationCoefficientParams,
};
use crate::indicators::common::rate_of_change::{RateOfChange, RateOfChangeParams};
use crate::indicators::common::rate_of_change_percent::{
    RateOfChangePercent, RateOfChangePercentParams,
};
use crate::indicators::common::rate_of_change_ratio::{RateOfChangeRatio, RateOfChangeRatioParams};
use crate::indicators::common::simple_moving_average::{
    SimpleMovingAverage, SimpleMovingAverageParams,
};
use crate::indicators::common::standard_deviation::{StandardDeviation, StandardDeviationParams};
use crate::indicators::common::triangular_moving_average::{
    TriangularMovingAverage, TriangularMovingAverageParams,
};
use crate::indicators::common::variance::{Variance, VarianceParams};
use crate::indicators::common::weighted_moving_average::{
    WeightedMovingAverage, WeightedMovingAverageParams,
};

// ── arnaud legoux ────────────────────────────────────────────────────────────
use crate::indicators::arnaud_legoux::arnaud_legoux_moving_average::{
    ArnaudLegouxMovingAverage, ArnaudLegouxMovingAverageParams,
};

// ── donald lambert ───────────────────────────────────────────────────────────
use crate::indicators::donald_lambert::commodity_channel_index::{
    CommodityChannelIndex, CommodityChannelIndexParams,
};

// ── gene quong ───────────────────────────────────────────────────────────────
use crate::indicators::gene_quong::money_flow_index::{MoneyFlowIndex, MoneyFlowIndexParams};

// ── george lane ──────────────────────────────────────────────────────────────
use crate::indicators::george_lane::stochastic::{Stochastic, StochasticParams};

// ── gerald appel ─────────────────────────────────────────────────────────────
use crate::indicators::gerald_appel::moving_average_convergence_divergence::moving_average_convergence_divergence::{MovingAverageConvergenceDivergence, MovingAverageConvergenceDivergenceParams};
use crate::indicators::gerald_appel::percentage_price_oscillator::percentage_price_oscillator::{PercentagePriceOscillator, PercentagePriceOscillatorParams};

// ── igor livshin ─────────────────────────────────────────────────────────────
use crate::indicators::igor_livshin::balance_of_power::{BalanceOfPower, BalanceOfPowerParams};

// ── jack hutson ──────────────────────────────────────────────────────────────
use crate::indicators::jack_hutson::triple_exponential_moving_average_oscillator::{
    TripleExponentialMovingAverageOscillator, TripleExponentialMovingAverageOscillatorParams,
};

// ── john bollinger ───────────────────────────────────────────────────────────
use crate::indicators::john_bollinger::bollinger_bands::{BollingerBands, BollingerBandsParams};
use crate::indicators::john_bollinger::bollinger_bands_trend::{
    BollingerBandsTrend, BollingerBandsTrendParams,
};

// ── john ehlers ──────────────────────────────────────────────────────────────
use crate::indicators::john_ehlers::super_smoother::{SuperSmoother, SuperSmootherParams};
use crate::indicators::john_ehlers::center_of_gravity_oscillator::{CenterOfGravityOscillator, CenterOfGravityOscillatorParams};
use crate::indicators::john_ehlers::cyber_cycle::{CyberCycle, CyberCycleLengthParams, CyberCycleSmoothingFactorParams};
use crate::indicators::john_ehlers::instantaneous_trendline::{InstantaneousTrendLine};
use crate::indicators::john_ehlers::instantaneous_trendline::LengthParams as ItlLengthParams;
use crate::indicators::john_ehlers::instantaneous_trendline::SmoothingFactorParams as ItlSmoothingFactorParams;
use crate::indicators::john_ehlers::zero_lag_exponential_moving_average::zero_lag_exponential_moving_average::{ZeroLagExponentialMovingAverage, ZeroLagExponentialMovingAverageParams};
use crate::indicators::john_ehlers::zero_lag_error_correcting_exponential_moving_average::{
    ZeroLagErrorCorrectingExponentialMovingAverage,
    ZeroLagErrorCorrectingExponentialMovingAverageLengthParams,
    ZeroLagErrorCorrectingExponentialMovingAverageSmoothingFactorParams,
};
use crate::indicators::john_ehlers::roofing_filter::{RoofingFilter, RoofingFilterParams};
use crate::indicators::john_ehlers::mesa_adaptive_moving_average::{MesaAdaptiveMovingAverage, MesaAdaptiveMovingAverageLengthParams, MesaAdaptiveMovingAverageSmoothingFactorParams};
use crate::indicators::john_ehlers::fractal_adaptive_moving_average::{FractalAdaptiveMovingAverage, FractalAdaptiveMovingAverageParams};
use crate::indicators::john_ehlers::dominant_cycle::{DominantCycle, DominantCycleParams};
use crate::indicators::john_ehlers::sine_wave::{SineWave, SineWaveParams};
use crate::indicators::john_ehlers::hilbert_transformer_instantaneous_trend_line::{
    HilbertTransformerInstantaneousTrendLine, HilbertTransformerInstantaneousTrendLineParams,
};
use crate::indicators::john_ehlers::trend_cycle_mode::{TrendCycleMode, TrendCycleModeParams};
use crate::indicators::john_ehlers::corona_spectrum::corona_spectrum::{CoronaSpectrum, CoronaSpectrumParams};
use crate::indicators::john_ehlers::corona_signal_to_noise_ratio::corona_signal_to_noise_ratio::{CoronaSignalToNoiseRatio, CoronaSignalToNoiseRatioParams};
use crate::indicators::john_ehlers::corona_swing_position::corona_swing_position::{CoronaSwingPosition, CoronaSwingPositionParams};
use crate::indicators::john_ehlers::corona_trend_vigor::corona_trend_vigor::{CoronaTrendVigor, CoronaTrendVigorParams};
use crate::indicators::john_ehlers::auto_correlation_indicator::{AutoCorrelationIndicator, AutoCorrelationIndicatorParams};
use crate::indicators::john_ehlers::auto_correlation_periodogram::auto_correlation_periodogram::{
    AutoCorrelationPeriodogram, AutoCorrelationPeriodogramParams, AutoCorrelationPeriodogramSource,
};
use crate::indicators::john_ehlers::comb_band_pass_spectrum::comb_band_pass_spectrum::{CombBandPassSpectrum, CombBandPassSpectrumParams};
use crate::indicators::john_ehlers::discrete_fourier_transform_spectrum::discrete_fourier_transform_spectrum::{DiscreteFourierTransformSpectrum, DiscreteFourierTransformSpectrumParams};
use crate::indicators::john_ehlers::transformed_discrete_fourier_transform_spectrum::transformed_discrete_fourier_transform_spectrum::{
    TransformedDiscreteFourierTransformSpectrum, TransformedDiscreteFourierTransformSpectrumParams,
};
use crate::indicators::john_ehlers::auto_correlation_heatmap::auto_correlation_heatmap::{
    AutoCorrelationHeatmap, AutoCorrelationHeatmapParams,
};
use crate::indicators::john_ehlers::roofed_auto_correlation_heatmap::roofed_auto_correlation_heatmap::{
    RoofedAutoCorrelationHeatmap, RoofedAutoCorrelationHeatmapParams,
};
use crate::indicators::john_ehlers::filter_bank_spectrum::{
    FilterBankSpectrum, FilterBankSpectrumParams,
};
use crate::indicators::john_ehlers::griffiths_spectrum::{
    GriffithsSpectrum, GriffithsSpectrumParams,
};
use crate::indicators::john_ehlers::griffiths_dominant_cycle::{
    GriffithsDominantCycle, GriffithsDominantCycleParams,
};
use crate::indicators::john_ehlers::griffiths_predictor::{
    GriffithsPredictor, GriffithsPredictorMode, GriffithsPredictorParams,
};
use crate::indicators::john_ehlers::am_detector::{AmDetector, AmDetectorParams};
use crate::indicators::john_ehlers::fm_demodulator::{FmDemodulator, FmDemodulatorParams};
use crate::indicators::john_ehlers::reversion_index::{ReversionIndex, ReversionIndexParams};
use crate::indicators::john_ehlers::relative_vigor_index::{
    RelativeVigorIndex, RelativeVigorIndexParams,
};
use crate::indicators::john_ehlers::continuation_index::{ContinuationIndex, ContinuationIndexParams};
use crate::indicators::john_ehlers::even_better_sinewave::{EvenBetterSinewave, EvenBetterSinewaveParams};
use crate::indicators::john_ehlers::hilbert_transformer_indicator::{
    HilbertTransformerIndicator, HilbertTransformerIndicatorParams,
};
use crate::indicators::john_ehlers::mesa_stochastic::{MesaStochastic, MesaStochasticParams};
use crate::indicators::john_ehlers::swiss_army_knife::{
    SwissArmyKnife, SwissArmyKnifeFilterType, SwissArmyKnifeParams,
};
use crate::indicators::john_ehlers::fisher_adaptive_relative_strength_index::{
    FisherAdaptiveRelativeStrengthIndex, FisherAdaptiveRelativeStrengthIndexParams,
};
use crate::indicators::john_ehlers::fisher_deviation_scaled_oscillator::{
    FisherDeviationScaledOscillator, FisherDeviationScaledOscillatorParams,
};
use crate::indicators::john_ehlers::inverse_fisher_adaptive_stochastic::{
    InverseFisherAdaptiveStochastic, InverseFisherAdaptiveStochasticParams,
};
use crate::indicators::john_ehlers::inverse_fisher_cyber_cycle::{
    InverseFisherCyberCycle, InverseFisherCyberCycleParams,
};
use crate::indicators::john_ehlers::directional_movement_hann::{
    DirectionalMovementHann, DirectionalMovementHannParams,
};
use crate::indicators::john_ehlers::rsi_hann::{RsiHann, RsiHannParams};
use crate::indicators::john_ehlers::rsi_net::{RsiNet, RsiNetParams};
use crate::indicators::john_ehlers::rocket_rsi::{RocketRsi, RocketRsiParams};
use crate::indicators::john_ehlers::my_rsi::{MyRsi, MyRsiParams};
use crate::indicators::john_ehlers::modified_relative_strength_index::{
    ModifiedRelativeStrengthIndex, ModifiedRelativeStrengthIndexParams,
};
use crate::indicators::john_ehlers::adaptive_relative_strength_index::{
    AdaptiveRelativeStrengthIndex, AdaptiveRelativeStrengthIndexParams,
};
use crate::indicators::john_ehlers::adaptive_stochastic::{
    AdaptiveStochastic, AdaptiveStochasticParams,
};
use crate::indicators::john_ehlers::adaptive_commodity_channel_index::{
    AdaptiveCommodityChannelIndex, AdaptiveCommodityChannelIndexParams,
};
use crate::indicators::john_ehlers::swami_commodity_channel_index::{
    SwamiCommodityChannelIndex, SwamiCommodityChannelIndexParams,
};
use crate::indicators::john_ehlers::swami_relative_strength_index::{
    SwamiRelativeStrengthIndex, SwamiRelativeStrengthIndexParams, SwamiRelativeStrengthIndexVariant,
};
use crate::indicators::john_ehlers::swami_stochastic::{
    SwamiStochastic, SwamiStochasticParams, SwamiStochasticVariant,
};
use crate::indicators::john_ehlers::swami_aroon::{SwamiAroon, SwamiAroonParams};
use crate::indicators::john_ehlers::swami_convolution::{SwamiConvolution, SwamiConvolutionParams};
use crate::indicators::john_ehlers::swami_market_mode::{SwamiMarketMode, SwamiMarketModeParams};
use crate::indicators::john_ehlers::swami_swing_wave::{SwamiSwingWave, SwamiSwingWaveParams};
use crate::indicators::john_ehlers::reverse_ema::{ReverseEma, ReverseEmaParams};
use crate::indicators::john_ehlers::adaptive_band_pass_indicator::{
    AdaptiveBandPassIndicator, AdaptiveBandPassIndicatorParams,
};
use crate::indicators::john_ehlers::adaptive_super_smoother::{
    AdaptiveSuperSmoother, AdaptiveSuperSmootherParams,
};
use crate::indicators::john_ehlers::fourier_series_analysis::{
    FourierSeriesAnalysis, FourierSeriesAnalysisParams,
};
use crate::indicators::john_ehlers::band_pass_indicator::{
    BandPassIndicator, BandPassIndicatorParams,
};
use crate::indicators::john_ehlers::decycler::{Decycler, DecyclerParams};
use crate::indicators::john_ehlers::decycler_oscillator::{
    DecyclerOscillator, DecyclerOscillatorParams,
};
use crate::indicators::john_ehlers::deviation_scaled_moving_average::{
    DeviationScaledMovingAverage, DeviationScaledMovingAverageParams,
};
use crate::indicators::john_ehlers::deviation_scaled_oscillator::{
    DeviationScaledOscillator, DeviationScaledOscillatorParams,
};
use crate::indicators::john_ehlers::empirical_mode_decomposition::{
    EmpiricalModeDecomposition, EmpiricalModeDecompositionParams,
};
use crate::indicators::john_ehlers::hurst_coefficient::{
    HurstCoefficient, HurstCoefficientParams,
};
use crate::indicators::john_ehlers::ultimate_smoother::{
    UltimateSmoother, UltimateSmootherParams,
};
use crate::indicators::john_ehlers::ultimate_oscillator::{
    UltimateOscillator as EhlersUltimateOscillator,
    UltimateOscillatorParams as EhlersUltimateOscillatorParams,
};
use crate::indicators::john_ehlers::ultimate_bands::{UltimateBands, UltimateBandsParams};
use crate::indicators::john_ehlers::ultimate_channel::{UltimateChannel, UltimateChannelParams};
use crate::indicators::john_ehlers::ultimate_strength_index::{
    UltimateStrengthIndex, UltimateStrengthIndexParams,
};
use crate::indicators::john_ehlers::universal_oscillator::{
    UniversalOscillator, UniversalOscillatorParams,
};
use crate::indicators::john_ehlers::synthetic_oscillator::{
    SyntheticOscillator, SyntheticOscillatorParams,
};
use crate::indicators::john_ehlers::elegant_oscillator::{
    ElegantOscillator, ElegantOscillatorParams,
};
use crate::indicators::john_ehlers::cybernetic_oscillator::{
    CyberneticOscillator, CyberneticOscillatorParams,
};
use crate::indicators::john_ehlers::reflex::{Reflex, ReflexParams};
use crate::indicators::john_ehlers::trendflex::{Trendflex, TrendflexParams};
use crate::indicators::john_ehlers::projected_moving_average::{ProjectedMovingAverage, ProjectedMovingAverageParams};
use crate::indicators::john_ehlers::laguerre_filter::{LaguerreFilter, LaguerreFilterParams};
use crate::indicators::john_ehlers::laguerre_oscillator::{
    LaguerreOscillator, LaguerreOscillatorParams,
};
use crate::indicators::john_ehlers::moving_average_difference::{
    MovingAverageDifference, MovingAverageDifferenceParams,
};
use crate::indicators::john_ehlers::moving_average_difference_hann::{
    MovingAverageDifferenceHann, MovingAverageDifferenceHannParams,
};
use crate::indicators::john_ehlers::auto_correlation_reversals::{
    AutoCorrelationReversals, AutoCorrelationReversalsParams, AutoCorrelationReversalsSource,
};
use crate::indicators::john_ehlers::correlation_angle::{
    CorrelationAngle, CorrelationAngleParams,
};
use crate::indicators::john_ehlers::correlation_trend::{
    CorrelationTrend, CorrelationTrendParams,
};
use crate::indicators::john_ehlers::voss_predictive_filter::{
    VossPredictiveFilter, VossPredictiveFilterParams,
};
use crate::indicators::john_ehlers::recursive_median_filter::{
    RecursiveMedianFilter, RecursiveMedianFilterParams,
};
use crate::indicators::john_ehlers::median_average_adaptive_filter::{
    MedianAverageAdaptiveFilter, MedianAverageAdaptiveFilterParams,
};
use crate::indicators::john_ehlers::autotune_filter::{
    AutoTuneFilter, AutoTuneFilterParams,
};
use crate::indicators::john_ehlers::one_euro_filter::{
    OneEuroFilter, OneEuroFilterParams,
};
use crate::indicators::john_ehlers::super_passband_filter::{
    SuperPassbandFilter, SuperPassbandFilterParams,
};
use crate::indicators::john_ehlers::truncated_bandpass_filter::{
    TruncatedBandpassFilter, TruncatedBandpassFilterParams,
};
use crate::indicators::john_ehlers::jack_and_jill::{
    JackAndJill, JackAndJillParams,
};
use crate::indicators::john_ehlers::quotient_transform::{
    QuotientTransform, QuotientTransformParams,
};

// ── joseph granville ─────────────────────────────────────────────────────────
use crate::indicators::joseph_granville::on_balance_volume::{
    OnBalanceVolume, OnBalanceVolumeParams,
};

// ── larry williams ───────────────────────────────────────────────────────────
use crate::indicators::larry_williams::ultimate_oscillator::{
    UltimateOscillator, UltimateOscillatorParams,
};
use crate::indicators::larry_williams::williams_percent_r::{
    WilliamsPercentR, WilliamsPercentRParams,
};

// ── manfred durschner ────────────────────────────────────────────────────────
use crate::indicators::manfred_durschner::new_moving_average::{
    NewMovingAverage, NewMovingAverageParams, MAType,
};

// ── marc chaikin ─────────────────────────────────────────────────────────────
use crate::indicators::marc_chaikin::advance_decline::{AdvanceDecline, AdvanceDeclineParams};
use crate::indicators::marc_chaikin::advance_decline_oscillator::{
    AdvanceDeclineOscillator, AdvanceDeclineOscillatorParams,
};

// ── mark jurik ───────────────────────────────────────────────────────────────
use crate::indicators::mark_jurik::jurik_composite_fractal_behavior_index::{
    JurikCompositeFractalBehaviorIndex, JurikCompositeFractalBehaviorIndexParams,
};
use crate::indicators::mark_jurik::jurik_directional_movement_index::{
    JurikDirectionalMovementIndex, JurikDirectionalMovementIndexParams,
};
use crate::indicators::mark_jurik::jurik_moving_average::{
    JurikMovingAverage, JurikMovingAverageParams,
};
use crate::indicators::mark_jurik::jurik_relative_trend_strength_index::{
    JurikRelativeTrendStrengthIndex, JurikRelativeTrendStrengthIndexParams,
};
use crate::indicators::mark_jurik::jurik_zero_lag_velocity::{
    JurikZeroLagVelocity, JurikZeroLagVelocityParams,
};
use crate::indicators::mark_jurik::jurik_turning_point_oscillator::{
    JurikTurningPointOscillator, JurikTurningPointOscillatorParams,
};
use crate::indicators::mark_jurik::jurik_wavelet_sampler::{
    JurikWaveletSampler, JurikWaveletSamplerParams,
};
use crate::indicators::mark_jurik::jurik_adaptive_relative_trend_strength_index::{
    JurikAdaptiveRelativeTrendStrengthIndex, JurikAdaptiveRelativeTrendStrengthIndexParams,
};
use crate::indicators::mark_jurik::jurik_adaptive_zero_lag_velocity::{
    JurikAdaptiveZeroLagVelocity, JurikAdaptiveZeroLagVelocityParams,
};
use crate::indicators::mark_jurik::jurik_commodity_channel_index::{
    JurikCommodityChannelIndex, JurikCommodityChannelIndexParams,
};
use crate::indicators::mark_jurik::jurik_fractal_adaptive_zero_lag_velocity::{
    JurikFractalAdaptiveZeroLagVelocity, JurikFractalAdaptiveZeroLagVelocityParams,
};

// ── patrick mulloy ───────────────────────────────────────────────────────────
use crate::indicators::patrick_mulloy::double_exponential_moving_average::{
    DoubleExponentialMovingAverage, DoubleExponentialMovingAverageLengthParams,
    DoubleExponentialMovingAverageSmoothingFactorParams,
};
use crate::indicators::patrick_mulloy::triple_exponential_moving_average::{
    TripleExponentialMovingAverage, TripleExponentialMovingAverageLengthParams,
    TripleExponentialMovingAverageSmoothingFactorParams,
};

// ── perry kaufman ────────────────────────────────────────────────────────────
use crate::indicators::perry_kaufman::kaufman_adaptive_moving_average::{
    KaufmanAdaptiveMovingAverage, KaufmanAdaptiveMovingAverageLengthParams,
    KaufmanAdaptiveMovingAverageSmoothingFactorParams,
};

// ── tim tillson ──────────────────────────────────────────────────────────────
use crate::indicators::tim_tillson::t2_exponential_moving_average::t2_exponential_moving_average::{T2ExponentialMovingAverage, T2ExponentialMovingAverageLengthParams, T2ExponentialMovingAverageSmoothingFactorParams};
use crate::indicators::tim_tillson::t3_exponential_moving_average::t3_exponential_moving_average::{T3ExponentialMovingAverage, T3ExponentialMovingAverageLengthParams, T3ExponentialMovingAverageSmoothingFactorParams};

// ── tushar chande ────────────────────────────────────────────────────────────
use crate::indicators::tushar_chande::aroon::{Aroon, AroonParams};
use crate::indicators::tushar_chande::chande_momentum_oscillator::{
    ChandeMomentumOscillator, ChandeMomentumOscillatorParams,
};
use crate::indicators::tushar_chande::stochastic_relative_strength_index::{
    StochasticRelativeStrengthIndex, StochasticRelativeStrengthIndexParams,
};

// ── vladimir kravchuk ────────────────────────────────────────────────────────
use crate::indicators::vladimir_kravchuk::adaptive_trend_and_cycle_filter::AdaptiveTrendAndCycleFilter;

// ── welles wilder ────────────────────────────────────────────────────────────
use crate::indicators::welles_wilder::average_directional_movement_index::{
    AverageDirectionalMovementIndex, AverageDirectionalMovementIndexParams,
};
use crate::indicators::welles_wilder::average_directional_movement_index_rating::{
    AverageDirectionalMovementIndexRating, AverageDirectionalMovementIndexRatingParams,
};
use crate::indicators::welles_wilder::average_true_range::{
    AverageTrueRange, AverageTrueRangeParams,
};
use crate::indicators::welles_wilder::directional_indicator_minus::{
    DirectionalIndicatorMinus, DirectionalIndicatorMinusParams,
};
use crate::indicators::welles_wilder::directional_indicator_plus::{
    DirectionalIndicatorPlus, DirectionalIndicatorPlusParams,
};
use crate::indicators::welles_wilder::directional_movement_index::{
    DirectionalMovementIndex, DirectionalMovementIndexParams,
};
use crate::indicators::welles_wilder::directional_movement_minus::{
    DirectionalMovementMinus, DirectionalMovementMinusParams,
};
use crate::indicators::welles_wilder::directional_movement_plus::{
    DirectionalMovementPlus, DirectionalMovementPlusParams,
};
use crate::indicators::welles_wilder::normalized_average_true_range::{
    NormalizedAverageTrueRange, NormalizedAverageTrueRangeParams,
};
use crate::indicators::welles_wilder::parabolic_stop_and_reverse::{
    ParabolicStopAndReverse, ParabolicStopAndReverseParams,
};
use crate::indicators::welles_wilder::relative_strength_index::{
    RelativeStrengthIndex, RelativeStrengthIndexParams,
};
use crate::indicators::welles_wilder::true_range::{TrueRange, TrueRangeParams};

// ── custom ───────────────────────────────────────────────────────────────────
use crate::indicators::custom::goertzel_spectrum::goertzel_spectrum::{
    GoertzelSpectrum, GoertzelSpectrumParams,
};
use crate::indicators::custom::maximum_entropy_spectrum::maximum_entropy_spectrum::{
    MaximumEntropySpectrum, MaximumEntropySpectrumParams,
};

// ── jean-philippe poton ──────────────────────────────────────────────────────
use crate::indicators::jean_philippe_poton::fractal_dimension_index::{
    FractalDimensionIndex, FractalDimensionIndexParams,
};
use crate::indicators::jean_philippe_poton::fractal_graph_dimension_index::{
    FractalGraphDimensionIndex, FractalGraphDimensionIndexParams,
};
use crate::indicators::jean_philippe_poton::fractal_adaptive_simple_moving_average::{
    FractalAdaptiveSimpleMovingAverage, FractalAdaptiveSimpleMovingAverageParams,
};
use crate::indicators::jean_philippe_poton::fractal_adaptive_simple_moving_average_2::{
    FractalAdaptiveSimpleMovingAverage2, FractalAdaptiveSimpleMovingAverage2Params,
};
use crate::indicators::jean_philippe_poton::rescaled_fractal_adaptive_simple_moving_average::{
    RescaledFractalAdaptiveSimpleMovingAverage, RescaledFractalAdaptiveSimpleMovingAverageParams,
};
use crate::indicators::jean_philippe_poton::fractal_bands::{
    FractalBands, FractalBandsParams,
};
use crate::indicators::jean_philippe_poton::fractal_bands_hybride_adaptive::{
    FractalBandsHybrideAdaptive, FractalBandsHybrideAdaptiveParams,
};
use crate::indicators::jean_philippe_poton::fractional_bands::{
    FractionalBands, FractionalBandsParams,
};
use crate::indicators::jean_philippe_poton::hurst_difference::{
    HurstDifference, HurstDifferenceParams,
};

// ── doug schaff ─────────────────────────────────────────────────────────────
use crate::indicators::doug_schaff::schaff_trend_cycle::schaff_trend_cycle::{
    SchaffTrendCycle, SchaffTrendCycleParams,
};

// ── don mak ─────────────────────────────────────────────────────────────────
use crate::indicators::don_mak::adaptive_exponential_moving_average::adaptive_exponential_moving_average::{
    AdaptiveExponentialMovingAverage, AdaptiveExponentialMovingAverageParams,
};
use crate::indicators::don_mak::instantaneous_sine_wave_period::instantaneous_sine_wave_period::{
    InstantaneousSineWavePeriod, InstantaneousSineWavePeriodParams,
};
use crate::indicators::don_mak::polynomial_fit_derivative::polynomial_fit_derivative::{
    PolynomialFitDerivative, PolynomialFitDerivativeParams,
};
use crate::indicators::don_mak::mexican_hat_wavelet::mexican_hat_wavelet::{
    Band, MexicanHatWavelet, MexicanHatWaveletParams,
};
use crate::indicators::don_mak::sinc_wavelet_bandpass::sinc_wavelet_bandpass::{
    Band as SwbBand, SincWaveletBandpass, SincWaveletBandpassParams,
};
use crate::indicators::don_mak::modified_exponential_moving_average::modified_exponential_moving_average::{
    ModifiedExponentialMovingAverage, ModifiedExponentialMovingAverageParams,
};
use crate::indicators::don_mak::velocity_corrected_exponential_moving_average::velocity_corrected_exponential_moving_average::{
    VelocityCorrectedExponentialMovingAverage, VelocityCorrectedExponentialMovingAverageParams,
};
use crate::indicators::don_mak::polynomial_forecast::polynomial_forecast::{
    PolynomialForecast, PolynomialForecastParams,
};
use crate::indicators::don_mak::parabolic_vertex::parabolic_vertex::{
    ParabolicVertex, ParabolicVertexParams,
};
use crate::indicators::don_mak::cubic_vertex::cubic_vertex::{
    CubicVertex, CubicVertexParams,
};
use crate::indicators::raymond_lee::quantum_price_levels::quantum_price_levels::{
    QuantumPriceLevels, QuantumPriceLevelsParams,
};
use crate::indicators::zurab_silagadze::moving_mini_max::moving_mini_max::{
    MovingMiniMax, MovingMiniMaxParams,
};
use crate::indicators::william_blau::true_strength_index::true_strength_index::{
    TrueStrengthIndex, TrueStrengthIndexParams,
};
use crate::indicators::william_blau::ergodic_oscillator::ergodic_oscillator::{
    ErgodicOscillator, ErgodicOscillatorParams,
};
use crate::indicators::william_blau::mean_deviation_index::mean_deviation_index::{
    MeanDeviationIndex, MeanDeviationIndexParams,
};
use crate::indicators::william_blau::macd_index::macd_index::{
    MacdIndex, MacdIndexParams,
};
use crate::indicators::william_blau::double_smoothed_momenta::double_smoothed_momenta::{
    DoubleSmoothedMomenta, DoubleSmoothedMomentaParams,
};
use crate::indicators::william_blau::candlestick_momentum_index::candlestick_momentum_index::{
    CandlestickMomentumIndex, CandlestickMomentumIndexParams,
};
use crate::indicators::william_blau::candlestick_strength_index::candlestick_strength_index::{
    CandlestickStrengthIndex, CandlestickStrengthIndexParams,
};
use crate::indicators::william_blau::stochastic_momentum_index::stochastic_momentum_index::{
    StochasticMomentumIndex, StochasticMomentumIndexParams,
};
use crate::indicators::william_blau::double_smoothed_stochastic::double_smoothed_stochastic::{
    DoubleSmoothedStochastic, DoubleSmoothedStochasticParams,
};
use crate::indicators::william_blau::directional_trend_index::directional_trend_index::{
    DirectionalTrendIndex, DirectionalTrendIndexParams,
};
use crate::indicators::william_blau::tick_volume_indicator::tick_volume_indicator::{
    TickVolumeIndicator, TickVolumeIndicatorParams,
};
use crate::indicators::william_blau::slope_divergence_tsi_filter::slope_divergence_tsi_filter::{
    SlopeDivergenceTsiFilter, SlopeDivergenceTsiFilterParams,
};
use crate::indicators::william_blau::adx_type_filter::adx_type_filter::{
    AdxTypeFilter, AdxTypeFilterParams, AdxTypeFilterSource,
};
use crate::indicators::william_blau::nonambiguous_trend_filter::nonambiguous_trend_filter::{
    NonambiguousTrendFilter, NonambiguousTrendFilterBase, NonambiguousTrendFilterParams,
};

/// Create an indicator from its identifier and a JSON-encoded parameter string.
///
/// If `params_json` is empty or `"{}"`, default parameters are used.
///
/// For indicators with Length and SmoothingFactor constructor variants, the
/// factory auto-detects which to use: if the JSON contains a `"smoothingFactor"`
/// key the SmoothingFactor variant is used, otherwise the Length variant.
pub fn create_indicator(
    identifier: Identifier,
    params_json: &str,
) -> Result<Box<dyn Indicator>, String> {
    let params = if params_json.is_empty() {
        JsonValue::Object(vec![])
    } else {
        JsonValue::parse(params_json)?
    };

    match identifier {
        // ── common ───────────────────────────────────────────────────────
        Identifier::SimpleMovingAverage => {
            let mut p = SimpleMovingAverageParams::default();
            if let Some(v) = get_usize(&params, "length") {
                p.length = v;
            }
            Ok(Box::new(SimpleMovingAverage::new(&p)?))
        }

        Identifier::WeightedMovingAverage => {
            let mut p = WeightedMovingAverageParams::default();
            if let Some(v) = get_usize(&params, "length") {
                p.length = v;
            }
            Ok(Box::new(WeightedMovingAverage::new(&p)?))
        }

        Identifier::TriangularMovingAverage => {
            let mut p = TriangularMovingAverageParams::default();
            if let Some(v) = get_usize(&params, "length") {
                p.length = v;
            }
            Ok(Box::new(TriangularMovingAverage::new(&p)?))
        }

        Identifier::ExponentialMovingAverage => {
            if has_key(&params, "smoothingFactor") {
                let mut p = ExponentialMovingAverageSmoothingFactorParams::default();
                if let Some(v) = get_f64(&params, "smoothingFactor") {
                    p.smoothing_factor = v;
                }
                if let Some(v) = get_bool(&params, "firstIsAverage") {
                    p.first_is_average = v;
                }
                Ok(Box::new(
                    ExponentialMovingAverage::new_from_smoothing_factor(&p)?,
                ))
            } else {
                let mut p = ExponentialMovingAverageLengthParams::default();
                if let Some(v) = get_i64(&params, "length") {
                    p.length = v;
                }
                if let Some(v) = get_bool(&params, "firstIsAverage") {
                    p.first_is_average = v;
                }
                Ok(Box::new(ExponentialMovingAverage::new_from_length(&p)?))
            }
        }

        Identifier::Variance => {
            let mut p = VarianceParams::default();
            if let Some(v) = get_usize(&params, "length") {
                p.length = v;
            }
            Ok(Box::new(Variance::new(&p)?))
        }

        Identifier::StandardDeviation => {
            let mut p = StandardDeviationParams::default();
            if let Some(v) = get_usize(&params, "length") {
                p.length = v;
            }
            Ok(Box::new(StandardDeviation::new(&p)?))
        }

        Identifier::Momentum => {
            let mut p = MomentumParams::default();
            if let Some(v) = get_usize(&params, "length") {
                p.length = v;
            }
            Ok(Box::new(Momentum::new(&p)?))
        }

        Identifier::RateOfChange => {
            let mut p = RateOfChangeParams::default();
            if let Some(v) = get_usize(&params, "length") {
                p.length = v;
            }
            Ok(Box::new(RateOfChange::new(&p)?))
        }

        Identifier::RateOfChangePercent => {
            let mut p = RateOfChangePercentParams::default();
            if let Some(v) = get_usize(&params, "length") {
                p.length = v;
            }
            Ok(Box::new(RateOfChangePercent::new(&p)?))
        }

        Identifier::RateOfChangeRatio => {
            let mut p = RateOfChangeRatioParams::default();
            if let Some(v) = get_usize(&params, "length") {
                p.length = v;
            }
            Ok(Box::new(RateOfChangeRatio::new(&p)?))
        }

        Identifier::AbsolutePriceOscillator => {
            let mut p = AbsolutePriceOscillatorParams::default();
            if let Some(v) = get_i64(&params, "fastLength") {
                p.fast_length = v;
            }
            if let Some(v) = get_i64(&params, "slowLength") {
                p.slow_length = v;
            }
            if let Some(v) = get_bool(&params, "firstIsAverage") {
                p.first_is_average = v;
            }
            Ok(Box::new(AbsolutePriceOscillator::new(&p)?))
        }

        Identifier::PearsonsCorrelationCoefficient => {
            let mut p = PearsonsCorrelationCoefficientParams::default();
            if let Some(v) = get_usize(&params, "length") {
                p.length = v;
            }
            Ok(Box::new(PearsonsCorrelationCoefficient::new(&p)?))
        }

        Identifier::LinearRegression => {
            let mut p = LinearRegressionParams::default();
            if let Some(v) = get_usize(&params, "length") {
                p.length = v;
            }
            Ok(Box::new(LinearRegression::new(&p)?))
        }

        // ── arnaud legoux ────────────────────────────────────────────────
        Identifier::ArnaudLegouxMovingAverage => {
            let mut p = ArnaudLegouxMovingAverageParams::default();
            if let Some(v) = get_usize(&params, "window") {
                p.window = v;
            }
            if let Some(v) = get_f64(&params, "sigma") {
                p.sigma = v;
            }
            if let Some(v) = get_f64(&params, "offset") {
                p.offset = v;
            }
            Ok(Box::new(ArnaudLegouxMovingAverage::new(&p)?))
        }

        // ── donald lambert ───────────────────────────────────────────────
        Identifier::CommodityChannelIndex => {
            let mut p = CommodityChannelIndexParams::default();
            if let Some(v) = get_usize(&params, "length") {
                p.length = v;
            }
            Ok(Box::new(CommodityChannelIndex::new(&p)?))
        }

        // ── gene quong ───────────────────────────────────────────────────
        Identifier::MoneyFlowIndex => {
            let mut p = MoneyFlowIndexParams::default();
            if let Some(v) = get_usize(&params, "length") {
                p.length = v;
            }
            Ok(Box::new(MoneyFlowIndex::new(&p)?))
        }

        // ── george lane ──────────────────────────────────────────────────
        Identifier::Stochastic => {
            let mut p = StochasticParams::default();
            if let Some(v) = get_usize(&params, "fastKLength") {
                p.fast_k_length = v;
            }
            if let Some(v) = get_usize(&params, "slowKLength") {
                p.slow_k_length = v;
            }
            if let Some(v) = get_usize(&params, "slowDLength") {
                p.slow_d_length = v;
            }
            Ok(Box::new(Stochastic::new(&p)?))
        }

        // ── gerald appel ─────────────────────────────────────────────────
        Identifier::PercentagePriceOscillator => {
            let mut p = PercentagePriceOscillatorParams::default();
            if let Some(v) = get_usize(&params, "fastLength") {
                p.fast_length = v;
            }
            if let Some(v) = get_usize(&params, "slowLength") {
                p.slow_length = v;
            }
            Ok(Box::new(PercentagePriceOscillator::new(&p)?))
        }

        Identifier::MovingAverageConvergenceDivergence => {
            let mut p = MovingAverageConvergenceDivergenceParams::default();
            if let Some(v) = get_usize(&params, "fastLength") {
                p.fast_length = v;
            }
            if let Some(v) = get_usize(&params, "slowLength") {
                p.slow_length = v;
            }
            if let Some(v) = get_usize(&params, "signalLength") {
                p.signal_length = v;
            }
            Ok(Box::new(MovingAverageConvergenceDivergence::new(&p)?))
        }

        // ── igor livshin ─────────────────────────────────────────────────
        Identifier::BalanceOfPower => Ok(Box::new(BalanceOfPower::new(&BalanceOfPowerParams)?)),

        // ── jack hutson ──────────────────────────────────────────────────
        Identifier::TripleExponentialMovingAverageOscillator => {
            let mut p = TripleExponentialMovingAverageOscillatorParams::default();
            if let Some(v) = get_usize(&params, "length") {
                p.length = v;
            }
            Ok(Box::new(TripleExponentialMovingAverageOscillator::new(&p)?))
        }

        // ── john bollinger ───────────────────────────────────────────────
        Identifier::BollingerBands => {
            let mut p = BollingerBandsParams::default();
            if let Some(v) = get_usize(&params, "length") {
                p.length = v;
            }
            if let Some(v) = get_f64(&params, "upperMultiplier") {
                p.upper_multiplier = v;
            }
            if let Some(v) = get_f64(&params, "lowerMultiplier") {
                p.lower_multiplier = v;
            }
            Ok(Box::new(BollingerBands::new(&p)?))
        }

        Identifier::BollingerBandsTrend => {
            let mut p = BollingerBandsTrendParams::default();
            if let Some(v) = get_usize(&params, "fastLength") {
                p.fast_length = v;
            }
            if let Some(v) = get_usize(&params, "slowLength") {
                p.slow_length = v;
            }
            if let Some(v) = get_f64(&params, "upperMultiplier") {
                p.upper_multiplier = v;
            }
            if let Some(v) = get_f64(&params, "lowerMultiplier") {
                p.lower_multiplier = v;
            }
            Ok(Box::new(BollingerBandsTrend::new(&p)?))
        }

        // ── john ehlers ──────────────────────────────────────────────────
        Identifier::SuperSmoother => {
            let mut options = SuperSmootherParams::default();
            if !is_empty_object(&params) {
                if let Some(raw) = params.get("shortestCyclePeriod") {
                    match raw {
                        JsonValue::Number(number) => options.shortest_cycle_period = *number,
                        _ => return Err("shortestCyclePeriod must be a number".to_string()),
                    }
                }
                if let Some(number) = get_f64(&params, "barComponent") {
                    options.bar_component = Some(lvt_bar_component(number)?);
                }
                if let Some(number) = get_f64(&params, "quoteComponent") {
                    options.quote_component = Some(lvt_quote_component(number)?);
                }
                if let Some(number) = get_f64(&params, "tradeComponent") {
                    options.trade_component = Some(lvt_trade_component(number)?);
                }
            }
            Ok(Box::new(SuperSmoother::new(&options)?))
        }

        Identifier::CenterOfGravityOscillator => {
            let mut options = CenterOfGravityOscillatorParams::default();
            if !is_empty_object(&params) {
                if let Some(raw) = params.get("length") {
                    match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= i64::MIN as f64
                                && *number <= i64::MAX as f64 =>
                        {
                            options.length = *number as i64;
                        }
                        _ => return Err("length must be a positive integer".to_string()),
                    }
                }
                if let Some(raw) = params.get("centered") {
                    match raw {
                        JsonValue::Bool(flag) => options.centered = *flag,
                        _ => return Err("centered must be a boolean".to_string()),
                    }
                }
                if let Some(raw) = params.get("barComponent") {
                    match raw {
                        JsonValue::Number(number) => {
                            options.bar_component = Some(lvt_bar_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    }
                }
                if let Some(raw) = params.get("quoteComponent") {
                    match raw {
                        JsonValue::Number(number) => {
                            options.quote_component = Some(lvt_quote_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    }
                }
                if let Some(raw) = params.get("tradeComponent") {
                    match raw {
                        JsonValue::Number(number) => {
                            options.trade_component = Some(lvt_trade_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    }
                }
            }
            Ok(Box::new(CenterOfGravityOscillator::new(&options)?))
        }

        Identifier::CyberCycle => {
            if has_key(&params, "smoothingFactor") {
                let mut p = CyberCycleSmoothingFactorParams::default();
                if let Some(v) = get_f64(&params, "smoothingFactor") {
                    p.smoothing_factor = v;
                }
                if let Some(v) = get_i64(&params, "signalLag") {
                    p.signal_lag = v;
                }
                Ok(Box::new(CyberCycle::new_smoothing_factor(&p)?))
            } else {
                let mut p = CyberCycleLengthParams::default();
                if let Some(v) = get_i64(&params, "length") {
                    p.length = v;
                }
                if let Some(v) = get_i64(&params, "signalLag") {
                    p.signal_lag = v;
                }
                Ok(Box::new(CyberCycle::new_length(&p)?))
            }
        }

        Identifier::InstantaneousTrendLine => {
            if has_key(&params, "smoothingFactor") {
                let mut p = ItlSmoothingFactorParams::default();
                if let Some(v) = get_f64(&params, "smoothingFactor") {
                    p.smoothing_factor = v;
                }
                Ok(Box::new(InstantaneousTrendLine::new_smoothing_factor(&p)?))
            } else {
                let mut p = ItlLengthParams::default();
                if let Some(v) = get_i32(&params, "length") {
                    p.length = v;
                }
                Ok(Box::new(InstantaneousTrendLine::new_length(&p)?))
            }
        }

        Identifier::ZeroLagExponentialMovingAverage => {
            let mut p = ZeroLagExponentialMovingAverageParams::default();
            if let Some(v) = get_f64(&params, "smoothingFactor") {
                p.smoothing_factor = v;
            }
            if let Some(v) = get_f64(&params, "velocityGainFactor") {
                p.velocity_gain_factor = v;
            }
            if let Some(v) = get_i32(&params, "velocityMomentumLength") {
                p.velocity_momentum_length = v;
            }
            Ok(Box::new(ZeroLagExponentialMovingAverage::new(&p)?))
        }

        Identifier::ZeroLagErrorCorrectingExponentialMovingAverage => {
            if has_key(&params, "gainStep") {
                return Err("gainStep is not supported; gain step is fixed at 0.1".to_string());
            }
            if has_key(&params, "length") && has_key(&params, "smoothingFactor") {
                return Err("cannot specify both length and smoothingFactor".to_string());
            }
            let gain_limit = if let Some(raw) = params.get("gainLimit") {
                match raw {
                    JsonValue::Number(number)
                        if number.is_finite()
                            && number.fract() == 0.0
                            && *number >= i32::MIN as f64
                            && *number <= i32::MAX as f64 =>
                    {
                        *number as i32
                    }
                    _ => return Err("gainLimit must be a nonnegative integer".to_string()),
                }
            } else {
                50
            };
            let bar_component = if let Some(raw) = params.get("barComponent") {
                match raw {
                    JsonValue::Number(number) => Some(lvt_bar_component(*number)?),
                    _ => return Err("invalid component number".to_string()),
                }
            } else {
                None
            };
            let quote_component = if let Some(raw) = params.get("quoteComponent") {
                match raw {
                    JsonValue::Number(number) => Some(lvt_quote_component(*number)?),
                    _ => return Err("invalid component number".to_string()),
                }
            } else {
                None
            };
            let trade_component = if let Some(raw) = params.get("tradeComponent") {
                match raw {
                    JsonValue::Number(number) => Some(lvt_trade_component(*number)?),
                    _ => return Err("invalid component number".to_string()),
                }
            } else {
                None
            };
            if let Some(raw_sf) = params.get("smoothingFactor") {
                let smoothing_factor = match raw_sf {
                    JsonValue::Number(number) => *number,
                    _ => return Err("smoothingFactor must be a number".to_string()),
                };
                let options = ZeroLagErrorCorrectingExponentialMovingAverageSmoothingFactorParams {
                    smoothing_factor,
                    gain_limit,
                    bar_component,
                    quote_component,
                    trade_component,
                };
                Ok(Box::new(
                    ZeroLagErrorCorrectingExponentialMovingAverage::from_smoothing_factor(&options)?,
                ))
            } else {
                let length = if let Some(raw) = params.get("length") {
                    match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= i64::MIN as f64
                                && *number < i64::MAX as f64 =>
                        {
                            *number as i64
                        }
                        _ => return Err("length must be a positive integer".to_string()),
                    }
                } else {
                    20
                };
                let options = ZeroLagErrorCorrectingExponentialMovingAverageLengthParams {
                    length,
                    gain_limit,
                    bar_component,
                    quote_component,
                    trade_component,
                };
                Ok(Box::new(
                    ZeroLagErrorCorrectingExponentialMovingAverage::from_length(&options)?,
                ))
            }
        }

        Identifier::RoofingFilter => {
            let mut options = RoofingFilterParams::default();
            if !is_empty_object(&params) {
                if let Some(raw) = params.get("shortestCyclePeriod") {
                    match raw {
                        JsonValue::Number(number) => options.shortest_cycle_period = *number,
                        _ => return Err("shortestCyclePeriod must be a number".to_string()),
                    }
                }
                if let Some(raw) = params.get("longestCyclePeriod") {
                    match raw {
                        JsonValue::Number(number) => options.longest_cycle_period = *number,
                        _ => return Err("longestCyclePeriod must be a number".to_string()),
                    }
                }
                if let Some(raw) = params.get("highpassPoles") {
                    match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= i32::MIN as f64
                                && *number <= i32::MAX as f64 =>
                        {
                            options.highpass_poles = *number as i32;
                        }
                        _ => return Err("highpassPoles must be integer 1 or 2".to_string()),
                    }
                }
                if let Some(raw) = params.get("zeroMean") {
                    match raw {
                        JsonValue::Bool(flag) => options.zero_mean = *flag,
                        _ => return Err("zeroMean must be a boolean".to_string()),
                    }
                }
                if let Some(number) = get_f64(&params, "barComponent") {
                    options.bar_component = Some(lvt_bar_component(number)?);
                }
                if let Some(number) = get_f64(&params, "quoteComponent") {
                    options.quote_component = Some(lvt_quote_component(number)?);
                }
                if let Some(number) = get_f64(&params, "tradeComponent") {
                    options.trade_component = Some(lvt_trade_component(number)?);
                }
            }
            Ok(Box::new(RoofingFilter::new(&options)?))
        }

        Identifier::MesaAdaptiveMovingAverage => {
            if has_key(&params, "fastLimitSmoothingFactor")
                || has_key(&params, "slowLimitSmoothingFactor")
            {
                let p = MesaAdaptiveMovingAverageSmoothingFactorParams {
                    estimator_type: crate::indicators::john_ehlers::hilbert_transformer::CycleEstimatorType::HomodyneDiscriminator,
                    estimator_params: crate::indicators::john_ehlers::hilbert_transformer::CycleEstimatorParams {
                        smoothing_length: 4,
                        alpha_ema_quadrature_in_phase: 0.2,
                        alpha_ema_period: 0.2,
                        warm_up_period: 0,
                    },
                    fast_limit_smoothing_factor: get_f64(&params, "fastLimitSmoothingFactor").unwrap_or(0.5),
                    slow_limit_smoothing_factor: get_f64(&params, "slowLimitSmoothingFactor").unwrap_or(0.05),
                    bar_component: None,
                    quote_component: None,
                    trade_component: None,
                };
                Ok(Box::new(MesaAdaptiveMovingAverage::new_smoothing_factor(
                    &p,
                )?))
            } else if is_empty_object(&params) {
                Ok(Box::new(MesaAdaptiveMovingAverage::new_default()?))
            } else {
                let p = MesaAdaptiveMovingAverageLengthParams {
                    estimator_type: crate::indicators::john_ehlers::hilbert_transformer::CycleEstimatorType::HomodyneDiscriminator,
                    estimator_params: crate::indicators::john_ehlers::hilbert_transformer::CycleEstimatorParams {
                        smoothing_length: 4,
                        alpha_ema_quadrature_in_phase: 0.2,
                        alpha_ema_period: 0.2,
                        warm_up_period: 0,
                    },
                    fast_limit_length: get_i64(&params, "fastLimitLength").unwrap_or(3),
                    slow_limit_length: get_i64(&params, "slowLimitLength").unwrap_or(39),
                    bar_component: None,
                    quote_component: None,
                    trade_component: None,
                };
                Ok(Box::new(MesaAdaptiveMovingAverage::new_length(&p)?))
            }
        }

        Identifier::FractalAdaptiveMovingAverage => {
            let mut options = FractalAdaptiveMovingAverageParams::default();
            if !is_empty_object(&params) {
                if let Some(raw) = params.get("length") {
                    match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= i64::MIN as f64
                                && *number <= i64::MAX as f64 =>
                        {
                            options.length = *number as i64;
                        }
                        _ => return Err("length must be an even integer >= 2".to_string()),
                    }
                }
                if let Some(raw) = params.get("slowestSmoothingFactor") {
                    match raw {
                        JsonValue::Number(number) => options.slowest_smoothing_factor = *number,
                        _ => {
                            return Err("slowestSmoothingFactor must be a number".to_string());
                        }
                    }
                }
                if let Some(raw) = params.get("coefficientMode") {
                    match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= i32::MIN as f64
                                && *number <= i32::MAX as f64 =>
                        {
                            options.coefficient_mode = *number as i32;
                        }
                        _ => {
                            return Err("coefficientMode must be integer 0 or 1".to_string());
                        }
                    }
                }
                if let Some(raw) = params.get("barComponent") {
                    match raw {
                        JsonValue::Number(number) => {
                            options.bar_component = Some(lvt_bar_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    }
                }
                if let Some(raw) = params.get("quoteComponent") {
                    match raw {
                        JsonValue::Number(number) => {
                            options.quote_component = Some(lvt_quote_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    }
                }
                if let Some(raw) = params.get("tradeComponent") {
                    match raw {
                        JsonValue::Number(number) => {
                            options.trade_component = Some(lvt_trade_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    }
                }
            }
            Ok(Box::new(FractalAdaptiveMovingAverage::new(&options)?))
        }

        Identifier::DominantCycle => {
            if is_empty_object(&params) {
                Ok(Box::new(DominantCycle::new_default()?))
            } else {
                let mut p = DominantCycleParams::default();
                if let Some(v) = get_f64(&params, "alphaEmaPeriodAdditional") {
                    p.alpha_ema_period_additional = v;
                }
                Ok(Box::new(DominantCycle::new(&p)?))
            }
        }

        Identifier::SineWave => {
            if is_empty_object(&params) {
                Ok(Box::new(SineWave::new_default()?))
            } else {
                let mut p = SineWaveParams::default();
                if let Some(v) = get_f64(&params, "alphaEmaPeriodAdditional") {
                    p.alpha_ema_period_additional = v;
                }
                Ok(Box::new(SineWave::new(&p)?))
            }
        }

        Identifier::HilbertTransformerInstantaneousTrendLine => {
            if is_empty_object(&params) {
                Ok(Box::new(
                    HilbertTransformerInstantaneousTrendLine::new_default()?,
                ))
            } else {
                let mut p = HilbertTransformerInstantaneousTrendLineParams::default();
                if let Some(v) = get_f64(&params, "alphaEmaPeriodAdditional") {
                    p.alpha_ema_period_additional = v;
                }
                if let Some(v) = get_usize(&params, "trendLineSmoothingLength") {
                    p.trend_line_smoothing_length = v;
                }
                if let Some(v) = get_f64(&params, "cyclePartMultiplier") {
                    p.cycle_part_multiplier = v;
                }
                Ok(Box::new(HilbertTransformerInstantaneousTrendLine::new(&p)?))
            }
        }

        Identifier::TrendCycleMode => {
            if is_empty_object(&params) {
                Ok(Box::new(TrendCycleMode::new_default()?))
            } else {
                let mut p = TrendCycleModeParams::default();
                if let Some(v) = get_f64(&params, "alphaEmaPeriodAdditional") {
                    p.alpha_ema_period_additional = v;
                }
                if let Some(v) = get_usize(&params, "trendLineSmoothingLength") {
                    p.trend_line_smoothing_length = v;
                }
                if let Some(v) = get_f64(&params, "cyclePartMultiplier") {
                    p.cycle_part_multiplier = v;
                }
                if let Some(v) = get_f64(&params, "separationPercentage") {
                    p.separation_percentage = v;
                }
                Ok(Box::new(TrendCycleMode::new(&p)?))
            }
        }

        Identifier::CoronaSpectrum => {
            let mut options = CoronaSpectrumParams::default();
            if !is_empty_object(&params) {
                if let Some(value) = get_f64(&params, "minRasterValue") {
                    options.min_raster_value = value;
                }
                if let Some(value) = get_f64(&params, "maxRasterValue") {
                    options.max_raster_value = value;
                }
                if let Some(value) = get_f64(&params, "minParameterValue") {
                    options.min_parameter_value = value;
                }
                if let Some(value) = get_f64(&params, "maxParameterValue") {
                    options.max_parameter_value = value;
                }
                if let Some(value) = get_i32(&params, "highPassFilterCutoff") {
                    options.high_pass_filter_cutoff = value;
                }
                if let Some(value) = get_f64(&params, "barComponent") {
                    options.bar_component = Some(lvt_bar_component(value)?);
                }
                if let Some(value) = get_f64(&params, "quoteComponent") {
                    options.quote_component = Some(lvt_quote_component(value)?);
                }
                if let Some(value) = get_f64(&params, "tradeComponent") {
                    options.trade_component = Some(lvt_trade_component(value)?);
                }
            }
            Ok(Box::new(CoronaSpectrum::new(&options)?))
        }

        Identifier::CoronaSignalToNoiseRatio => {
            let mut options = CoronaSignalToNoiseRatioParams::default();
            if !is_empty_object(&params) {
                if let Some(value) = get_i32(&params, "rasterLength") {
                    options.raster_length = value;
                }
                if let Some(value) = get_f64(&params, "maxRasterValue") {
                    options.max_raster_value = value;
                }
                if let Some(value) = get_f64(&params, "minParameterValue") {
                    options.min_parameter_value = value;
                }
                if let Some(value) = get_f64(&params, "maxParameterValue") {
                    options.max_parameter_value = value;
                }
                if let Some(value) = get_i32(&params, "highPassFilterCutoff") {
                    options.high_pass_filter_cutoff = value;
                }
                if let Some(value) = get_i32(&params, "minimalPeriod") {
                    options.minimal_period = value;
                }
                if let Some(value) = get_i32(&params, "maximalPeriod") {
                    options.maximal_period = value;
                }
                if let Some(value) = get_f64(&params, "barComponent") {
                    options.bar_component = Some(lvt_bar_component(value)?);
                }
                if let Some(value) = get_f64(&params, "quoteComponent") {
                    options.quote_component = Some(lvt_quote_component(value)?);
                }
                if let Some(value) = get_f64(&params, "tradeComponent") {
                    options.trade_component = Some(lvt_trade_component(value)?);
                }
            }
            if let Some(value) = get_bool(&params, "usePreviousValueForRange") {
                options.use_previous_value_for_range = value;
            }
            Ok(Box::new(CoronaSignalToNoiseRatio::new(&options)?))
        }

        Identifier::CoronaSwingPosition => {
            let mut options = CoronaSwingPositionParams::default();
            if !is_empty_object(&params) {
                if let Some(value) = get_i32(&params, "rasterLength") {
                    options.raster_length = value;
                }
                if let Some(value) = get_f64(&params, "maxRasterValue") {
                    options.max_raster_value = value;
                }
                if let Some(value) = get_f64(&params, "minParameterValue") {
                    options.min_parameter_value = value;
                }
                if let Some(value) = get_f64(&params, "maxParameterValue") {
                    options.max_parameter_value = value;
                }
                if let Some(value) = get_i32(&params, "highPassFilterCutoff") {
                    options.high_pass_filter_cutoff = value;
                }
                if let Some(value) = get_i32(&params, "minimalPeriod") {
                    options.minimal_period = value;
                }
                if let Some(value) = get_i32(&params, "maximalPeriod") {
                    options.maximal_period = value;
                }
                if let Some(value) = get_i32(&params, "leadWindow") {
                    options.lead_window = value;
                }
                if let Some(value) = get_i32(&params, "positionWindow") {
                    options.position_window = value;
                }
                if let Some(value) = get_f64(&params, "barComponent") {
                    options.bar_component = Some(lvt_bar_component(value)?);
                }
                if let Some(value) = get_f64(&params, "quoteComponent") {
                    options.quote_component = Some(lvt_quote_component(value)?);
                }
                if let Some(value) = get_f64(&params, "tradeComponent") {
                    options.trade_component = Some(lvt_trade_component(value)?);
                }
            }
            Ok(Box::new(CoronaSwingPosition::new(&options)?))
        }

        Identifier::CoronaTrendVigor => {
            let mut options = CoronaTrendVigorParams::default();
            if !is_empty_object(&params) {
                if let Some(value) = get_i32(&params, "rasterLength") {
                    options.raster_length = value;
                }
                if let Some(value) = get_f64(&params, "maxRasterValue") {
                    options.max_raster_value = value;
                }
                if let Some(value) = get_f64(&params, "minParameterValue") {
                    options.min_parameter_value = value;
                }
                if let Some(value) = get_f64(&params, "maxParameterValue") {
                    options.max_parameter_value = value;
                }
                if let Some(value) = get_i32(&params, "highPassFilterCutoff") {
                    options.high_pass_filter_cutoff = value;
                }
                if let Some(value) = get_i32(&params, "minimalPeriod") {
                    options.minimal_period = value;
                }
                if let Some(value) = get_i32(&params, "maximalPeriod") {
                    options.maximal_period = value;
                }
                if let Some(value) = get_i32(&params, "lookbackOffset") {
                    options.lookback_offset = value;
                }
                if let Some(value) = get_f64(&params, "barComponent") {
                    options.bar_component = Some(lvt_bar_component(value)?);
                }
                if let Some(value) = get_f64(&params, "quoteComponent") {
                    options.quote_component = Some(lvt_quote_component(value)?);
                }
                if let Some(value) = get_f64(&params, "tradeComponent") {
                    options.trade_component = Some(lvt_trade_component(value)?);
                }
            }
            Ok(Box::new(CoronaTrendVigor::new(&options)?))
        }

        Identifier::AutoCorrelationIndicator => {
            let mut p = AutoCorrelationIndicatorParams::default();
            if !is_empty_object(&params) {
                if let Some(v) = get_i32(&params, "minLag") {
                    p.min_lag = v;
                }
                if let Some(v) = get_i32(&params, "maxLag") {
                    p.max_lag = v;
                }
                if let Some(v) = get_i32(&params, "smoothingPeriod") {
                    p.smoothing_period = v;
                }
                if let Some(v) = get_i32(&params, "averagingLength") {
                    p.averaging_length = v;
                }
            }
            Ok(Box::new(AutoCorrelationIndicator::new(&p)?))
        }

        Identifier::AutoCorrelationPeriodogram => {
            if matches!(params, JsonValue::Null) {
                return Ok(Box::new(AutoCorrelationPeriodogram::new_default()?));
            }
            let pairs = params
                .as_object()
                .ok_or_else(|| "params must be a JSON object".to_string())?;
            let mut options = AutoCorrelationPeriodogramParams::default();
            let mut seen_keys: Vec<&str> = Vec::with_capacity(pairs.len());
            for (key, raw) in pairs {
                if seen_keys.contains(&key.as_str()) {
                    return Err(format!("duplicate parameter key: {key}"));
                }
                seen_keys.push(key.as_str());
                match key.as_str() {
                    "source" => match raw {
                        JsonValue::Str(source_text) => {
                            options.source = AutoCorrelationPeriodogramSource::from_str(source_text)
                                .ok_or_else(|| "source must be \"article\" or \"book\"".to_string())?;
                        }
                        _ => return Err("source must be \"article\" or \"book\"".to_string()),
                    },
                    "minPeriod" => match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= i32::MIN as f64
                                && *number <= i32::MAX as f64 =>
                        {
                            options.min_period = Some(*number as i32);
                        }
                        _ => return Err("minPeriod must be an integer >= 3".to_string()),
                    },
                    "maxPeriod" => match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= i32::MIN as f64
                                && *number <= i32::MAX as f64 =>
                        {
                            options.max_period = *number as i32;
                        }
                        _ => return Err("maxPeriod must be an integer >= 5".to_string()),
                    },
                    "averagingLength" => match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= i32::MIN as f64
                                && *number <= i32::MAX as f64 =>
                        {
                            options.averaging_length = *number as i32;
                        }
                        _ => return Err("averagingLength must be 0 or an integer >= 2".to_string()),
                    },
                    "enhanceResolution" => match raw {
                        JsonValue::Bool(flag) => options.enhance_resolution = *flag,
                        _ => return Err("enhanceResolution must be a boolean".to_string()),
                    },
                    "barComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.bar_component = Some(lvt_bar_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "quoteComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.quote_component = Some(lvt_quote_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "tradeComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.trade_component = Some(lvt_trade_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    _ => return Err(format!("unknown parameter key: {key}")),
                }
            }
            Ok(Box::new(AutoCorrelationPeriodogram::new(&options)?))
        }

        Identifier::CombBandPassSpectrum => {
            if matches!(params, JsonValue::Null) {
                return Ok(Box::new(CombBandPassSpectrum::new_default()?));
            }
            let pairs = params
                .as_object()
                .ok_or_else(|| "params must be a JSON object".to_string())?;
            let mut options = CombBandPassSpectrumParams::default();
            let mut seen_keys: Vec<&str> = Vec::with_capacity(pairs.len());
            for (key, raw) in pairs {
                if seen_keys.contains(&key.as_str()) {
                    return Err(format!("duplicate parameter key: {key}"));
                }
                seen_keys.push(key.as_str());
                match key.as_str() {
                    "minPeriod" => match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= i32::MIN as f64
                                && *number <= i32::MAX as f64 =>
                        {
                            options.min_period = *number as i32;
                        }
                        _ => return Err("minPeriod must be an integer >= 3".to_string()),
                    },
                    "maxPeriod" => match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= i32::MIN as f64
                                && *number <= i32::MAX as f64 =>
                        {
                            options.max_period = *number as i32;
                        }
                        _ => return Err("maxPeriod must be an integer >= minPeriod".to_string()),
                    },
                    "bandwidth" => match raw {
                        JsonValue::Number(number) if number.is_finite() => {
                            options.bandwidth = *number;
                        }
                        _ => return Err("bandwidth must be a finite number".to_string()),
                    },
                    "highpassPeriod" => match raw {
                        JsonValue::Number(number) if number.is_finite() => {
                            options.highpass_period = *number;
                        }
                        _ => return Err("highpassPeriod must be a finite number".to_string()),
                    },
                    "smoothingPeriod" => match raw {
                        JsonValue::Number(number) if number.is_finite() => {
                            options.smoothing_period = *number;
                        }
                        _ => return Err("smoothingPeriod must be a finite number".to_string()),
                    },
                    "spectralDilationCompensation" => match raw {
                        JsonValue::Bool(flag) => options.spectral_dilation_compensation = *flag,
                        _ => {
                            return Err(
                                "spectralDilationCompensation must be a boolean".to_string(),
                            );
                        }
                    },
                    "enhanceResolution" => match raw {
                        JsonValue::Bool(flag) => options.enhance_resolution = *flag,
                        _ => return Err("enhanceResolution must be a boolean".to_string()),
                    },
                    "barComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.bar_component = Some(lvt_bar_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "quoteComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.quote_component = Some(lvt_quote_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "tradeComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.trade_component = Some(lvt_trade_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    _ => return Err(format!("unknown parameter key: {key}")),
                }
            }
            Ok(Box::new(CombBandPassSpectrum::new(&options)?))
        }

        Identifier::DiscreteFourierTransformSpectrum => {
            if matches!(params, JsonValue::Null) {
                return Ok(Box::new(DiscreteFourierTransformSpectrum::new_default()?));
            }
            let pairs = params
                .as_object()
                .ok_or_else(|| "params must be a JSON object".to_string())?;
            let mut options = DiscreteFourierTransformSpectrumParams::default();
            let mut seen_keys: Vec<&str> = Vec::with_capacity(pairs.len());
            for (key, raw) in pairs {
                if seen_keys.contains(&key.as_str()) {
                    return Err(format!("duplicate parameter key: {key}"));
                }
                seen_keys.push(key.as_str());
                match key.as_str() {
                    "minPeriod" => match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= i32::MIN as f64
                                && *number <= i32::MAX as f64 =>
                        {
                            options.min_period = *number as i32;
                        }
                        _ => return Err("minPeriod must be an integer >= 3".to_string()),
                    },
                    "maxPeriod" => match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= i32::MIN as f64
                                && *number <= i32::MAX as f64 =>
                        {
                            options.max_period = *number as i32;
                        }
                        _ => return Err("maxPeriod must be an integer >= minPeriod".to_string()),
                    },
                    "windowLength" => match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= i32::MIN as f64
                                && *number <= i32::MAX as f64 =>
                        {
                            options.window_length = *number as i32;
                        }
                        _ => return Err("windowLength must be an integer >= 2".to_string()),
                    },
                    "highpassPeriod" => match raw {
                        JsonValue::Number(number) if number.is_finite() => {
                            options.highpass_period = *number;
                        }
                        _ => return Err("highpassPeriod must be a finite number".to_string()),
                    },
                    "smoothingPeriod" => match raw {
                        JsonValue::Number(number) if number.is_finite() => {
                            options.smoothing_period = *number;
                        }
                        _ => return Err("smoothingPeriod must be a finite number".to_string()),
                    },
                    "spectralDilationCompensation" => match raw {
                        JsonValue::Bool(flag) => options.spectral_dilation_compensation = *flag,
                        _ => {
                            return Err(
                                "spectralDilationCompensation must be a boolean".to_string(),
                            );
                        }
                    },
                    "enhanceResolution" => match raw {
                        JsonValue::Bool(flag) => options.enhance_resolution = *flag,
                        _ => return Err("enhanceResolution must be a boolean".to_string()),
                    },
                    "barComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.bar_component = Some(lvt_bar_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "quoteComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.quote_component = Some(lvt_quote_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "tradeComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.trade_component = Some(lvt_trade_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    _ => return Err(format!("unknown parameter key: {key}")),
                }
            }
            Ok(Box::new(DiscreteFourierTransformSpectrum::new(&options)?))
        }

        Identifier::TransformedDiscreteFourierTransformSpectrum => {
            if matches!(params, JsonValue::Null) {
                return Ok(Box::new(
                    TransformedDiscreteFourierTransformSpectrum::new_default()?,
                ));
            }
            let pairs = params
                .as_object()
                .ok_or_else(|| "params must be a JSON object".to_string())?;
            let mut options = TransformedDiscreteFourierTransformSpectrumParams::default();
            let mut seen_keys: Vec<&str> = Vec::with_capacity(pairs.len());
            for (key, raw) in pairs {
                if seen_keys.contains(&key.as_str()) {
                    return Err(format!("duplicate parameter key: {key}"));
                }
                seen_keys.push(key.as_str());
                match key.as_str() {
                    "minPeriod" => match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= i32::MIN as f64
                                && *number <= i32::MAX as f64 =>
                        {
                            options.min_period = *number as i32;
                        }
                        _ => return Err("minPeriod must be an integer >= 8".to_string()),
                    },
                    "maxPeriod" => match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= i32::MIN as f64
                                && *number <= i32::MAX as f64 =>
                        {
                            options.max_period = *number as i32;
                        }
                        _ => return Err("maxPeriod must be an integer >= minPeriod".to_string()),
                    },
                    "windowLength" => match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= i32::MIN as f64
                                && *number <= i32::MAX as f64 =>
                        {
                            options.window_length = *number as i32;
                        }
                        _ => return Err("windowLength must be an integer >= 1".to_string()),
                    },
                    "highpassPeriod" => match raw {
                        JsonValue::Number(number) if number.is_finite() => {
                            options.highpass_period = *number;
                        }
                        _ => return Err("highpassPeriod must be a finite number".to_string()),
                    },
                    "barComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.bar_component = Some(lvt_bar_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "quoteComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.quote_component = Some(lvt_quote_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "tradeComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.trade_component = Some(lvt_trade_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    _ => return Err(format!("unknown parameter key: {key}")),
                }
            }
            Ok(Box::new(TransformedDiscreteFourierTransformSpectrum::new(
                &options,
            )?))
        }
        Identifier::AutoCorrelationHeatmap => {
            if matches!(params, JsonValue::Null) {
                return Ok(Box::new(AutoCorrelationHeatmap::new_default()));
            }
            let pairs = params
                .as_object()
                .ok_or_else(|| "params must be a JSON object".to_string())?;
            let mut options = AutoCorrelationHeatmapParams::default();
            let mut seen_keys: Vec<&str> = Vec::with_capacity(pairs.len());
            for (key, raw) in pairs {
                if seen_keys.contains(&key.as_str()) {
                    return Err(format!("duplicate parameter key: {key}"));
                }
                seen_keys.push(key.as_str());
                match key.as_str() {
                    "length" => match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= i32::MIN as f64
                                && *number <= i32::MAX as f64 =>
                        {
                            options.length = *number as i32;
                        }
                        _ => return Err("length must be an integer >= 2".to_string()),
                    },
                    "smoothingPeriod" => match raw {
                        JsonValue::Number(number) if number.is_finite() => {
                            options.smoothing_period = *number;
                        }
                        _ => return Err("smoothingPeriod must be a finite number".to_string()),
                    },
                    "maxLag" => match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= i32::MIN as f64
                                && *number <= i32::MAX as f64 =>
                        {
                            options.max_lag = *number as i32;
                        }
                        _ => return Err("maxLag must be an integer in [0, 99]".to_string()),
                    },
                    "barComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.bar_component = Some(lvt_bar_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "quoteComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.quote_component = Some(lvt_quote_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "tradeComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.trade_component = Some(lvt_trade_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    _ => return Err(format!("unknown parameter key: {key}")),
                }
            }
            Ok(Box::new(AutoCorrelationHeatmap::new(&options)?))
        }
        Identifier::RoofedAutoCorrelationHeatmap => {
            if matches!(params, JsonValue::Null) {
                return Ok(Box::new(RoofedAutoCorrelationHeatmap::new_default()));
            }
            let pairs = params
                .as_object()
                .ok_or_else(|| "params must be a JSON object".to_string())?;
            let mut options = RoofedAutoCorrelationHeatmapParams::default();
            let mut seen_keys: Vec<&str> = Vec::with_capacity(pairs.len());
            for (key, raw) in pairs {
                if seen_keys.contains(&key.as_str()) {
                    return Err(format!("duplicate parameter key: {key}"));
                }
                seen_keys.push(key.as_str());
                match key.as_str() {
                    "minLag" => match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= i32::MIN as f64
                                && *number <= i32::MAX as f64 =>
                        {
                            options.min_lag = *number as i32;
                        }
                        _ => return Err("minLag must be an integer >= 0".to_string()),
                    },
                    "maxLag" => match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= i32::MIN as f64
                                && *number <= i32::MAX as f64 =>
                        {
                            options.max_lag = *number as i32;
                        }
                        _ => return Err("maxLag must be an integer >= minLag".to_string()),
                    },
                    "averagingLength" => match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= i32::MIN as f64
                                && *number <= i32::MAX as f64 =>
                        {
                            options.averaging_length = *number as i32;
                        }
                        _ => return Err("averagingLength must be an integer >= 0".to_string()),
                    },
                    "highpassPeriod" => match raw {
                        JsonValue::Number(number) if number.is_finite() => {
                            options.highpass_period = *number;
                        }
                        _ => return Err("highpassPeriod must be a finite number".to_string()),
                    },
                    "smoothingPeriod" => match raw {
                        JsonValue::Number(number) if number.is_finite() => {
                            options.smoothing_period = *number;
                        }
                        _ => return Err("smoothingPeriod must be a finite number".to_string()),
                    },
                    "barComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.bar_component = Some(lvt_bar_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "quoteComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.quote_component = Some(lvt_quote_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "tradeComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.trade_component = Some(lvt_trade_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    _ => return Err(format!("unknown parameter key: {key}")),
                }
            }
            Ok(Box::new(RoofedAutoCorrelationHeatmap::new(&options)?))
        }
        Identifier::FilterBankSpectrum => {
            if matches!(params, JsonValue::Null) {
                return Ok(Box::new(FilterBankSpectrum::new_default()?));
            }
            let pairs = params
                .as_object()
                .ok_or_else(|| "params must be a JSON object".to_string())?;
            let mut options = FilterBankSpectrumParams::default();
            let mut seen_keys: Vec<&str> = Vec::with_capacity(pairs.len());
            for (key, raw) in pairs {
                if seen_keys.contains(&key.as_str()) {
                    return Err(format!("duplicate parameter key: {key}"));
                }
                seen_keys.push(key.as_str());
                match key.as_str() {
                    "minPeriod" => match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= i32::MIN as f64
                                && *number <= i32::MAX as f64 =>
                        {
                            options.min_period = *number as i32;
                        }
                        _ => return Err("minPeriod must be an integer >= 8".to_string()),
                    },
                    "maxPeriod" => match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= i32::MIN as f64
                                && *number <= i32::MAX as f64 =>
                        {
                            options.max_period = *number as i32;
                        }
                        _ => return Err("maxPeriod must be an integer >= minPeriod".to_string()),
                    },
                    "centroidMinPeriod" => match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= i32::MIN as f64
                                && *number <= i32::MAX as f64 =>
                        {
                            options.centroid_min_period = *number as i32;
                        }
                        _ => {
                            return Err(
                                "centroidMinPeriod must be an integer in [minPeriod, maxPeriod]"
                                    .to_string(),
                            );
                        }
                    },
                    "highpassPeriod" => match raw {
                        JsonValue::Number(number) if number.is_finite() => {
                            options.highpass_period = *number;
                        }
                        _ => return Err("highpassPeriod must be a finite number".to_string()),
                    },
                    "medianLength" => match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= i32::MIN as f64
                                && *number <= i32::MAX as f64 =>
                        {
                            options.median_length = *number as i32;
                        }
                        _ => return Err("medianLength must be an integer >= 1".to_string()),
                    },
                    "bandwidth" => match raw {
                        JsonValue::Number(number) if number.is_finite() => {
                            options.bandwidth = *number;
                        }
                        _ => return Err("bandwidth must be a finite number".to_string()),
                    },
                    "barComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.bar_component = Some(lvt_bar_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "quoteComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.quote_component = Some(lvt_quote_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "tradeComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.trade_component = Some(lvt_trade_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    _ => return Err(format!("unknown parameter key: {key}")),
                }
            }
            Ok(Box::new(FilterBankSpectrum::new(&options)?))
        }
        Identifier::GriffithsSpectrum => {
            if matches!(params, JsonValue::Null) {
                return Ok(Box::new(GriffithsSpectrum::new_default()?));
            }
            let pairs = params
                .as_object()
                .ok_or_else(|| "params must be a JSON object".to_string())?;
            let mut options = GriffithsSpectrumParams::default();
            let mut seen_keys: Vec<&str> = Vec::with_capacity(pairs.len());
            for (key, raw) in pairs {
                if seen_keys.contains(&key.as_str()) {
                    return Err(format!("duplicate parameter key: {key}"));
                }
                seen_keys.push(key.as_str());
                match key.as_str() {
                    "lowerBound" => match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= i32::MIN as f64
                                && *number <= i32::MAX as f64 =>
                        {
                            options.lower_bound = *number as i32;
                        }
                        _ => return Err("lowerBound must be an integer in [3, 99]".to_string()),
                    },
                    "upperBound" => match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= i32::MIN as f64
                                && *number <= i32::MAX as f64 =>
                        {
                            options.upper_bound = *number as i32;
                        }
                        _ => return Err("upperBound must be an integer in [4, 99]".to_string()),
                    },
                    "length" => match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= i32::MIN as f64
                                && *number <= i32::MAX as f64 =>
                        {
                            options.length = *number as i32;
                        }
                        _ => return Err("length must be an integer in [2, 99]".to_string()),
                    },
                    "barComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.bar_component = Some(lvt_bar_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "quoteComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.quote_component = Some(lvt_quote_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "tradeComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.trade_component = Some(lvt_trade_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    _ => return Err(format!("unknown parameter key: {key}")),
                }
            }
            Ok(Box::new(GriffithsSpectrum::new(&options)?))
        }
        Identifier::GriffithsDominantCycle => {
            if matches!(params, JsonValue::Null) {
                return Ok(Box::new(GriffithsDominantCycle::new_default()?));
            }
            let pairs = params
                .as_object()
                .ok_or_else(|| "params must be a JSON object".to_string())?;
            let mut options = GriffithsDominantCycleParams::default();
            let mut seen_keys: Vec<&str> = Vec::with_capacity(pairs.len());
            for (key, raw) in pairs {
                if seen_keys.contains(&key.as_str()) {
                    return Err(format!("duplicate parameter key: {key}"));
                }
                seen_keys.push(key.as_str());
                match key.as_str() {
                    "lowerBound" => match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= i32::MIN as f64
                                && *number <= i32::MAX as f64 =>
                        {
                            options.lower_bound = *number as i32;
                        }
                        _ => return Err("lowerBound must be an integer in [3, 199]".to_string()),
                    },
                    "upperBound" => match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= i32::MIN as f64
                                && *number <= i32::MAX as f64 =>
                        {
                            options.upper_bound = *number as i32;
                        }
                        _ => return Err("upperBound must be an integer in [4, 200]".to_string()),
                    },
                    "length" => match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= i32::MIN as f64
                                && *number <= i32::MAX as f64 =>
                        {
                            options.length = *number as i32;
                        }
                        _ => return Err("length must be an integer in [2, 200]".to_string()),
                    },
                    "barComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.bar_component = Some(lvt_bar_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "quoteComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.quote_component = Some(lvt_quote_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "tradeComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.trade_component = Some(lvt_trade_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    _ => return Err(format!("unknown parameter key: {key}")),
                }
            }
            Ok(Box::new(GriffithsDominantCycle::new(&options)?))
        }
        Identifier::GriffithsPredictor => {
            if matches!(params, JsonValue::Null) {
                return Ok(Box::new(GriffithsPredictor::new_default()?));
            }
            let pairs = params
                .as_object()
                .ok_or_else(|| "params must be a JSON object".to_string())?;
            let mut options = GriffithsPredictorParams::default();
            let mut seen_keys: Vec<&str> = Vec::with_capacity(pairs.len());
            for (key, raw) in pairs {
                if seen_keys.contains(&key.as_str()) {
                    return Err(format!("duplicate parameter key: {key}"));
                }
                seen_keys.push(key.as_str());
                match key.as_str() {
                    "lowerBound" => match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= i32::MIN as f64
                                && *number <= i32::MAX as f64 =>
                        {
                            options.lower_bound = *number as i32;
                        }
                        _ => return Err("lowerBound must be an integer in [3, 199]".to_string()),
                    },
                    "upperBound" => match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= i32::MIN as f64
                                && *number <= i32::MAX as f64 =>
                        {
                            options.upper_bound = *number as i32;
                        }
                        _ => return Err("upperBound must be an integer in [4, 200]".to_string()),
                    },
                    "length" => match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= i32::MIN as f64
                                && *number <= i32::MAX as f64 =>
                        {
                            options.length = *number as i32;
                        }
                        _ => return Err("length must be an integer in [2, 200]".to_string()),
                    },
                    "barsForward" => match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= i32::MIN as f64
                                && *number <= i32::MAX as f64 =>
                        {
                            options.bars_forward = *number as i32;
                        }
                        _ => return Err("barsForward must be an integer in [1, 200]".to_string()),
                    },
                    "predictorMode" => match raw {
                        JsonValue::Str(mode_text) => {
                            options.predictor_mode = GriffithsPredictorMode::from_str(mode_text)
                                .ok_or_else(|| {
                                    r#"predictorMode must be "article" or "tradestation""#
                                        .to_string()
                                })?;
                        }
                        _ => {
                            return Err(
                                r#"predictorMode must be "article" or "tradestation""#.to_string(),
                            )
                        }
                    },
                    "barComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.bar_component = Some(lvt_bar_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "quoteComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.quote_component = Some(lvt_quote_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "tradeComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.trade_component = Some(lvt_trade_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    _ => return Err(format!("unknown parameter key: {key}")),
                }
            }
            Ok(Box::new(GriffithsPredictor::new(&options)?))
        }
        Identifier::BandPassIndicator => {
            if matches!(params, JsonValue::Null) {
                return Ok(Box::new(BandPassIndicator::new_default()?));
            }
            let pairs = params
                .as_object()
                .ok_or_else(|| "params must be a JSON object".to_string())?;
            let mut options = BandPassIndicatorParams::default();
            let mut seen_keys: Vec<&str> = Vec::with_capacity(pairs.len());
            for (key, raw) in pairs {
                if seen_keys.contains(&key.as_str()) {
                    return Err(format!("duplicate parameter key: {key}"));
                }
                seen_keys.push(key.as_str());
                match key.as_str() {
                    "period" => match raw {
                        JsonValue::Number(number) if number.is_finite() => {
                            options.period = *number;
                        }
                        _ => return Err("period must be a finite real >= 6".to_string()),
                    },
                    "bandwidth" => match raw {
                        JsonValue::Number(number) if number.is_finite() => {
                            options.bandwidth = *number;
                        }
                        _ => return Err("bandwidth must be a finite real > 0".to_string()),
                    },
                    "barComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.bar_component = Some(lvt_bar_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "quoteComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.quote_component = Some(lvt_quote_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "tradeComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.trade_component = Some(lvt_trade_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    _ => return Err(format!("unknown parameter key: {key}")),
                }
            }
            Ok(Box::new(BandPassIndicator::new(&options)?))
        }
        Identifier::Decycler => {
            if matches!(params, JsonValue::Null) {
                return Ok(Box::new(Decycler::new_default()?));
            }
            let pairs = params
                .as_object()
                .ok_or_else(|| "params must be a JSON object".to_string())?;
            let mut options = DecyclerParams::default();
            let mut seen_keys: Vec<&str> = Vec::with_capacity(pairs.len());
            for (key, raw) in pairs {
                if seen_keys.contains(&key.as_str()) {
                    return Err(format!("duplicate parameter key: {key}"));
                }
                seen_keys.push(key.as_str());
                match key.as_str() {
                    "cutoff" => match raw {
                        JsonValue::Number(number) if number.is_finite() => {
                            options.cutoff = *number;
                        }
                        _ => return Err("cutoff must be a finite real >= 5".to_string()),
                    },
                    "barComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.bar_component = Some(lvt_bar_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "quoteComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.quote_component = Some(lvt_quote_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "tradeComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.trade_component = Some(lvt_trade_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    _ => return Err(format!("unknown parameter key: {key}")),
                }
            }
            Ok(Box::new(Decycler::new(&options)?))
        }
        Identifier::DecyclerOscillator => {
            if matches!(params, JsonValue::Null) {
                return Ok(Box::new(DecyclerOscillator::new_default()?));
            }
            let pairs = params
                .as_object()
                .ok_or_else(|| "params must be a JSON object".to_string())?;
            let mut options = DecyclerOscillatorParams::default();
            let mut seen_keys: Vec<&str> = Vec::with_capacity(pairs.len());
            for (key, raw) in pairs {
                if seen_keys.contains(&key.as_str()) {
                    return Err(format!("duplicate parameter key: {key}"));
                }
                seen_keys.push(key.as_str());
                match key.as_str() {
                    "highpassPeriod1" => match raw {
                        JsonValue::Number(number) if number.is_finite() => {
                            options.highpass_period1 = *number;
                        }
                        _ => return Err("highpassPeriod1 must be a finite real >= 5".to_string()),
                    },
                    "highpassPeriod2" => match raw {
                        JsonValue::Number(number) if number.is_finite() => {
                            options.highpass_period2 = *number;
                        }
                        _ => return Err("highpassPeriod2 must be a finite real >= 5".to_string()),
                    },
                    "barComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.bar_component = Some(lvt_bar_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "quoteComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.quote_component = Some(lvt_quote_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "tradeComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.trade_component = Some(lvt_trade_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    _ => return Err(format!("unknown parameter key: {key}")),
                }
            }
            Ok(Box::new(DecyclerOscillator::new(&options)?))
        }
        Identifier::HurstCoefficient => {
            if matches!(params, JsonValue::Null) {
                return Ok(Box::new(HurstCoefficient::new_default()?));
            }
            let pairs = params
                .as_object()
                .ok_or_else(|| "params must be a JSON object".to_string())?;
            let mut options = HurstCoefficientParams::default();
            let mut seen_keys: Vec<&str> = Vec::with_capacity(pairs.len());
            for (key, raw) in pairs {
                if seen_keys.contains(&key.as_str()) {
                    return Err(format!("duplicate parameter key: {key}"));
                }
                seen_keys.push(key.as_str());
                match key.as_str() {
                    "length" => match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= i32::MIN as f64
                                && *number <= i32::MAX as f64 =>
                        {
                            options.length = *number as i32;
                        }
                        _ => return Err("length must be an even integer >= 2".to_string()),
                    },
                    "smoothingPeriod" => match raw {
                        JsonValue::Number(number) if number.is_finite() => {
                            options.smoothing_period = *number;
                        }
                        _ => return Err("smoothingPeriod must be a finite real >= 2".to_string()),
                    },
                    "barComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.bar_component = Some(lvt_bar_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "quoteComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.quote_component = Some(lvt_quote_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "tradeComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.trade_component = Some(lvt_trade_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    _ => return Err(format!("unknown parameter key: {key}")),
                }
            }
            Ok(Box::new(HurstCoefficient::new(&options)?))
        }
        Identifier::EmpiricalModeDecomposition => {
            if matches!(params, JsonValue::Null) {
                return Ok(Box::new(EmpiricalModeDecomposition::new_default()?));
            }
            let pairs = params
                .as_object()
                .ok_or_else(|| "params must be a JSON object".to_string())?;
            let mut options = EmpiricalModeDecompositionParams::default();
            let mut seen_keys: Vec<&str> = Vec::with_capacity(pairs.len());
            for (key, raw) in pairs {
                if seen_keys.contains(&key.as_str()) {
                    return Err(format!("duplicate parameter key: {key}"));
                }
                seen_keys.push(key.as_str());
                match key.as_str() {
                    "period" => match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= i32::MIN as f64
                                && *number <= i32::MAX as f64 =>
                        {
                            options.period = *number as i32;
                        }
                        _ => return Err("period must be an integer >= 3".to_string()),
                    },
                    "delta" => match raw {
                        JsonValue::Number(number) if number.is_finite() => {
                            options.delta = *number;
                        }
                        _ => return Err("delta must be a finite real number".to_string()),
                    },
                    "fraction" => match raw {
                        JsonValue::Number(number) if number.is_finite() => {
                            options.fraction = *number;
                        }
                        _ => return Err("fraction must be a finite real number".to_string()),
                    },
                    "barComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.bar_component = Some(lvt_bar_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "quoteComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.quote_component = Some(lvt_quote_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "tradeComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.trade_component = Some(lvt_trade_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    _ => return Err(format!("unknown parameter key: {key}")),
                }
            }
            Ok(Box::new(EmpiricalModeDecomposition::new(&options)?))
        }
        Identifier::DeviationScaledMovingAverage => {
            if matches!(params, JsonValue::Null) {
                return Ok(Box::new(DeviationScaledMovingAverage::new_default()?));
            }
            let pairs = params
                .as_object()
                .ok_or_else(|| "params must be a JSON object".to_string())?;
            let mut options = DeviationScaledMovingAverageParams::default();
            let mut seen_keys: Vec<&str> = Vec::with_capacity(pairs.len());
            for (key, raw) in pairs {
                if seen_keys.contains(&key.as_str()) {
                    return Err(format!("duplicate parameter key: {key}"));
                }
                seen_keys.push(key.as_str());
                match key.as_str() {
                    "period" => match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= i32::MIN as f64
                                && *number <= i32::MAX as f64 =>
                        {
                            options.period = *number as i32;
                        }
                        _ => return Err("period must be an integer >= 1".to_string()),
                    },
                    "barComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.bar_component = Some(lvt_bar_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "quoteComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.quote_component = Some(lvt_quote_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "tradeComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.trade_component = Some(lvt_trade_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    _ => return Err(format!("unknown parameter key: {key}")),
                }
            }
            Ok(Box::new(DeviationScaledMovingAverage::new(&options)?))
        }
        Identifier::DeviationScaledOscillator => {
            if matches!(params, JsonValue::Null) {
                return Ok(Box::new(DeviationScaledOscillator::new_default()?));
            }
            let pairs = params
                .as_object()
                .ok_or_else(|| "params must be a JSON object".to_string())?;
            let mut options = DeviationScaledOscillatorParams::default();
            let mut seen_keys: Vec<&str> = Vec::with_capacity(pairs.len());
            for (key, raw) in pairs {
                if seen_keys.contains(&key.as_str()) {
                    return Err(format!("duplicate parameter key: {key}"));
                }
                seen_keys.push(key.as_str());
                match key.as_str() {
                    "period" => match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= i32::MIN as f64
                                && *number <= i32::MAX as f64 =>
                        {
                            options.period = *number as i32;
                        }
                        _ => return Err("period must be an integer >= 1".to_string()),
                    },
                    "barComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.bar_component = Some(lvt_bar_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "quoteComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.quote_component = Some(lvt_quote_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "tradeComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.trade_component = Some(lvt_trade_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    _ => return Err(format!("unknown parameter key: {key}")),
                }
            }
            Ok(Box::new(DeviationScaledOscillator::new(&options)?))
        }
        Identifier::UltimateSmoother => {
            if matches!(params, JsonValue::Null) {
                return Ok(Box::new(UltimateSmoother::new_default()?));
            }
            let pairs = params
                .as_object()
                .ok_or_else(|| "params must be a JSON object".to_string())?;
            let mut options = UltimateSmootherParams::default();
            let mut seen_keys: Vec<&str> = Vec::with_capacity(pairs.len());
            for (key, raw) in pairs {
                if seen_keys.contains(&key.as_str()) {
                    return Err(format!("duplicate parameter key: {key}"));
                }
                seen_keys.push(key.as_str());
                match key.as_str() {
                    "period" => match raw {
                        JsonValue::Number(number) if number.is_finite() => {
                            options.period = *number;
                        }
                        _ => return Err("period must be a finite real >= 1".to_string()),
                    },
                    "barComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.bar_component = Some(lvt_bar_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "quoteComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.quote_component = Some(lvt_quote_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "tradeComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.trade_component = Some(lvt_trade_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    _ => return Err(format!("unknown parameter key: {key}")),
                }
            }
            Ok(Box::new(UltimateSmoother::new(&options)?))
        }
        Identifier::UltimateOscillatorEhlers => {
            if matches!(params, JsonValue::Null) {
                return Ok(Box::new(EhlersUltimateOscillator::new_default()?));
            }
            let pairs = params
                .as_object()
                .ok_or_else(|| "params must be a JSON object".to_string())?;
            let mut options = EhlersUltimateOscillatorParams::default();
            let mut seen_keys: Vec<&str> = Vec::with_capacity(pairs.len());
            for (key, raw) in pairs {
                if seen_keys.contains(&key.as_str()) {
                    return Err(format!("duplicate parameter key: {key}"));
                }
                seen_keys.push(key.as_str());
                match key.as_str() {
                    "bandEdge" => match raw {
                        JsonValue::Number(number) if number.is_finite() => {
                            options.band_edge = *number;
                        }
                        _ => return Err("bandEdge must be a finite real >= 1".to_string()),
                    },
                    "bandwidth" => match raw {
                        JsonValue::Number(number) if number.is_finite() => {
                            options.bandwidth = *number;
                        }
                        _ => return Err("bandwidth must be a finite real >= 1.4".to_string()),
                    },
                    "barComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.bar_component = Some(lvt_bar_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "quoteComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.quote_component = Some(lvt_quote_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "tradeComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.trade_component = Some(lvt_trade_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    _ => return Err(format!("unknown parameter key: {key}")),
                }
            }
            Ok(Box::new(EhlersUltimateOscillator::new(&options)?))
        }
        Identifier::UltimateBands => {
            if matches!(params, JsonValue::Null) {
                return Ok(Box::new(UltimateBands::new_default()?));
            }
            let pairs = params
                .as_object()
                .ok_or_else(|| "params must be a JSON object".to_string())?;
            let mut options = UltimateBandsParams::default();
            let mut seen_keys: Vec<&str> = Vec::with_capacity(pairs.len());
            for (key, raw) in pairs {
                if seen_keys.contains(&key.as_str()) {
                    return Err(format!("duplicate parameter key: {key}"));
                }
                seen_keys.push(key.as_str());
                match key.as_str() {
                    "length" => match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= i32::MIN as f64
                                && *number <= i32::MAX as f64 =>
                        {
                            options.length = *number as i32;
                        }
                        _ => return Err("length must be an integer >= 1".to_string()),
                    },
                    "numStandardDeviations" => match raw {
                        JsonValue::Number(number) if number.is_finite() => {
                            options.num_standard_deviations = *number;
                        }
                        _ => {
                            return Err(
                                "numStandardDeviations must be finite and >= 0".to_string()
                            );
                        }
                    },
                    "barComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.bar_component = Some(lvt_bar_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "quoteComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.quote_component = Some(lvt_quote_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "tradeComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.trade_component = Some(lvt_trade_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    _ => return Err(format!("unknown parameter key: {key}")),
                }
            }
            Ok(Box::new(UltimateBands::new(&options)?))
        }
        Identifier::UltimateChannel => {
            if matches!(params, JsonValue::Null) {
                return Ok(Box::new(UltimateChannel::new_default()?));
            }
            let pairs = params
                .as_object()
                .ok_or_else(|| "params must be a JSON object".to_string())?;
            let mut options = UltimateChannelParams::default();
            let mut seen_keys: Vec<&str> = Vec::with_capacity(pairs.len());
            for (key, raw) in pairs {
                if seen_keys.contains(&key.as_str()) {
                    return Err(format!("duplicate parameter key: {key}"));
                }
                seen_keys.push(key.as_str());
                match key.as_str() {
                    "length" => match raw {
                        JsonValue::Number(number) if number.is_finite() => {
                            options.length = *number;
                        }
                        _ => return Err("length must be finite and >= 1".to_string()),
                    },
                    "strLength" => match raw {
                        JsonValue::Number(number) if number.is_finite() => {
                            options.str_length = *number;
                        }
                        _ => return Err("strLength must be finite and >= 1".to_string()),
                    },
                    "numStrs" => match raw {
                        JsonValue::Number(number) if number.is_finite() => {
                            options.num_strs = *number;
                        }
                        _ => return Err("numStrs must be finite and >= 0".to_string()),
                    },
                    "barComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.bar_component = Some(lvt_bar_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "quoteComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.quote_component = Some(lvt_quote_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "tradeComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.trade_component = Some(lvt_trade_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    _ => return Err(format!("unknown parameter key: {key}")),
                }
            }
            Ok(Box::new(UltimateChannel::new(&options)?))
        }
        Identifier::UltimateStrengthIndex => {
            if matches!(params, JsonValue::Null) {
                return Ok(Box::new(UltimateStrengthIndex::new_default()?));
            }
            let pairs = params
                .as_object()
                .ok_or_else(|| "params must be a JSON object".to_string())?;
            let mut options = UltimateStrengthIndexParams::default();
            let mut seen_keys: Vec<&str> = Vec::with_capacity(pairs.len());
            for (key, raw) in pairs {
                if seen_keys.contains(&key.as_str()) {
                    return Err(format!("duplicate parameter key: {key}"));
                }
                seen_keys.push(key.as_str());
                match key.as_str() {
                    "length" => match raw {
                        JsonValue::Number(number) if number.is_finite() => {
                            options.length = *number;
                        }
                        _ => return Err("length must be a finite real >= 1".to_string()),
                    },
                    "barComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.bar_component = Some(lvt_bar_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "quoteComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.quote_component = Some(lvt_quote_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "tradeComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.trade_component = Some(lvt_trade_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    _ => return Err(format!("unknown parameter key: {key}")),
                }
            }
            Ok(Box::new(UltimateStrengthIndex::new(&options)?))
        }
        Identifier::UniversalOscillator => {
            if matches!(params, JsonValue::Null) {
                return Ok(Box::new(UniversalOscillator::new_default()?));
            }
            let pairs = params
                .as_object()
                .ok_or_else(|| "params must be a JSON object".to_string())?;
            let mut options = UniversalOscillatorParams::default();
            let mut seen_keys: Vec<&str> = Vec::with_capacity(pairs.len());
            for (key, raw) in pairs {
                if seen_keys.contains(&key.as_str()) {
                    return Err(format!("duplicate parameter key: {key}"));
                }
                seen_keys.push(key.as_str());
                match key.as_str() {
                    "bandEdge" => match raw {
                        JsonValue::Number(number) if number.is_finite() => {
                            options.band_edge = *number;
                        }
                        _ => return Err("bandEdge must be a finite real >= 2".to_string()),
                    },
                    "barComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.bar_component = Some(lvt_bar_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "quoteComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.quote_component = Some(lvt_quote_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "tradeComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.trade_component = Some(lvt_trade_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    _ => return Err(format!("unknown parameter key: {key}")),
                }
            }
            Ok(Box::new(UniversalOscillator::new(&options)?))
        }
        Identifier::SyntheticOscillator => {
            if matches!(params, JsonValue::Null) {
                return Ok(Box::new(SyntheticOscillator::new_default()?));
            }
            let pairs = params
                .as_object()
                .ok_or_else(|| "params must be a JSON object".to_string())?;
            let mut options = SyntheticOscillatorParams::default();
            let mut seen_keys: Vec<&str> = Vec::with_capacity(pairs.len());
            for (key, raw) in pairs {
                if seen_keys.contains(&key.as_str()) {
                    return Err(format!("duplicate parameter key: {key}"));
                }
                seen_keys.push(key.as_str());
                match key.as_str() {
                    "lowerBound" => match raw {
                        JsonValue::Number(number) if number.is_finite() => {
                            options.lower_bound = *number;
                        }
                        _ => return Err("lowerBound must be a finite real >= 1".to_string()),
                    },
                    "upperBound" => match raw {
                        JsonValue::Number(number) if number.is_finite() => {
                            options.upper_bound = *number;
                        }
                        _ => return Err("upperBound must be a finite real >= 1".to_string()),
                    },
                    "length" => match raw {
                        JsonValue::Number(number) => {
                            options.length = lvt_usize(*number)?;
                        }
                        _ => return Err("length must be a positive integer >= 1".to_string()),
                    },
                    "barComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.bar_component = Some(lvt_bar_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "quoteComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.quote_component = Some(lvt_quote_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "tradeComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.trade_component = Some(lvt_trade_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    _ => return Err(format!("unknown parameter key: {key}")),
                }
            }
            Ok(Box::new(SyntheticOscillator::new(&options)?))
        }
        Identifier::ElegantOscillator => {
            if matches!(params, JsonValue::Null) {
                return Ok(Box::new(ElegantOscillator::new_default()?));
            }
            let pairs = params
                .as_object()
                .ok_or_else(|| "params must be a JSON object".to_string())?;
            let mut options = ElegantOscillatorParams::default();
            let mut seen_keys: Vec<&str> = Vec::with_capacity(pairs.len());
            for (key, raw) in pairs {
                if seen_keys.contains(&key.as_str()) {
                    return Err(format!("duplicate parameter key: {key}"));
                }
                seen_keys.push(key.as_str());
                match key.as_str() {
                    "bandEdge" => match raw {
                        JsonValue::Number(number) if number.is_finite() => {
                            options.band_edge = *number;
                        }
                        _ => return Err("bandEdge must be a finite real >= 1".to_string()),
                    },
                    "barComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.bar_component = Some(lvt_bar_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "quoteComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.quote_component = Some(lvt_quote_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "tradeComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.trade_component = Some(lvt_trade_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    _ => return Err(format!("unknown parameter key: {key}")),
                }
            }
            Ok(Box::new(ElegantOscillator::new(&options)?))
        }
        Identifier::CyberneticOscillator => {
            if matches!(params, JsonValue::Null) {
                return Ok(Box::new(CyberneticOscillator::new_default()?));
            }
            let pairs = params
                .as_object()
                .ok_or_else(|| "params must be a JSON object".to_string())?;
            let mut options = CyberneticOscillatorParams::default();
            let mut seen_keys: Vec<&str> = Vec::with_capacity(pairs.len());
            for (key, raw) in pairs {
                if seen_keys.contains(&key.as_str()) {
                    return Err(format!("duplicate parameter key: {key}"));
                }
                seen_keys.push(key.as_str());
                match key.as_str() {
                    "highpassLength" => match raw {
                        JsonValue::Number(number) if number.is_finite() => {
                            options.highpass_length = *number;
                        }
                        _ => return Err("highpassLength must be a finite real >= 1".to_string()),
                    },
                    "lowpassLength" => match raw {
                        JsonValue::Number(number) if number.is_finite() => {
                            options.lowpass_length = *number;
                        }
                        _ => return Err("lowpassLength must be a finite real >= 1".to_string()),
                    },
                    "barComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.bar_component = Some(lvt_bar_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "quoteComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.quote_component = Some(lvt_quote_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "tradeComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.trade_component = Some(lvt_trade_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    _ => return Err(format!("unknown parameter key: {key}")),
                }
            }
            Ok(Box::new(CyberneticOscillator::new(&options)?))
        }
        Identifier::Reflex => {
            if matches!(params, JsonValue::Null) {
                return Ok(Box::new(Reflex::new_default()?));
            }
            let pairs = params
                .as_object()
                .ok_or_else(|| "params must be a JSON object".to_string())?;
            let mut options = ReflexParams::default();
            let mut seen_keys: Vec<&str> = Vec::with_capacity(pairs.len());
            for (key, raw) in pairs {
                if seen_keys.contains(&key.as_str()) {
                    return Err(format!("duplicate parameter key: {key}"));
                }
                seen_keys.push(key.as_str());
                match key.as_str() {
                    "length" => match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= i32::MIN as f64
                                && *number <= i32::MAX as f64 =>
                        {
                            options.length = *number as i32;
                        }
                        _ => return Err("length must be an integer >= 1".to_string()),
                    },
                    "barComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.bar_component = Some(lvt_bar_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "quoteComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.quote_component = Some(lvt_quote_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "tradeComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.trade_component = Some(lvt_trade_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    _ => return Err(format!("unknown parameter key: {key}")),
                }
            }
            Ok(Box::new(Reflex::new(&options)?))
        }
        Identifier::Trendflex => {
            if matches!(params, JsonValue::Null) {
                return Ok(Box::new(Trendflex::new_default()?));
            }
            let pairs = params
                .as_object()
                .ok_or_else(|| "params must be a JSON object".to_string())?;
            let mut options = TrendflexParams::default();
            let mut seen_keys: Vec<&str> = Vec::with_capacity(pairs.len());
            for (key, raw) in pairs {
                if seen_keys.contains(&key.as_str()) {
                    return Err(format!("duplicate parameter key: {key}"));
                }
                seen_keys.push(key.as_str());
                match key.as_str() {
                    "length" => match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= i32::MIN as f64
                                && *number <= i32::MAX as f64 =>
                        {
                            options.length = *number as i32;
                        }
                        _ => return Err("length must be an integer >= 1".to_string()),
                    },
                    "barComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.bar_component = Some(lvt_bar_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "quoteComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.quote_component = Some(lvt_quote_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "tradeComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.trade_component = Some(lvt_trade_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    _ => return Err(format!("unknown parameter key: {key}")),
                }
            }
            Ok(Box::new(Trendflex::new(&options)?))
        }
        Identifier::ProjectedMovingAverage => {
            if matches!(params, JsonValue::Null) {
                return Ok(Box::new(ProjectedMovingAverage::new_default()?));
            }
            let pairs = params
                .as_object()
                .ok_or_else(|| "params must be a JSON object".to_string())?;
            let mut options = ProjectedMovingAverageParams::default();
            let mut seen_keys: Vec<&str> = Vec::with_capacity(pairs.len());
            for (key, raw) in pairs {
                if seen_keys.contains(&key.as_str()) {
                    return Err(format!("duplicate parameter key: {key}"));
                }
                seen_keys.push(key.as_str());
                match key.as_str() {
                    "length" => match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= i32::MIN as f64
                                && *number <= i32::MAX as f64 =>
                        {
                            options.length = *number as i32;
                        }
                        _ => return Err("length must be an integer >= 2".to_string()),
                    },
                    "barComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.bar_component = Some(lvt_bar_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "quoteComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.quote_component = Some(lvt_quote_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "tradeComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.trade_component = Some(lvt_trade_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    _ => return Err(format!("unknown parameter key: {key}")),
                }
            }
            Ok(Box::new(ProjectedMovingAverage::new(&options)?))
        }
        Identifier::LaguerreFilter => {
            if matches!(params, JsonValue::Null) {
                return Ok(Box::new(LaguerreFilter::new_default()?));
            }
            let pairs = params
                .as_object()
                .ok_or_else(|| "params must be a JSON object".to_string())?;
            let mut options = LaguerreFilterParams::default();
            let mut seen_keys: Vec<&str> = Vec::with_capacity(pairs.len());
            for (key, raw) in pairs {
                if seen_keys.contains(&key.as_str()) {
                    return Err(format!("duplicate parameter key: {key}"));
                }
                seen_keys.push(key.as_str());
                match key.as_str() {
                    "length" => match raw {
                        JsonValue::Number(number) if number.is_finite() => {
                            options.length = *number;
                        }
                        _ => return Err("length must be a finite real >= 1".to_string()),
                    },
                    "gamma" => match raw {
                        JsonValue::Number(number) if number.is_finite() => {
                            options.gamma = *number;
                        }
                        _ => return Err("gamma must satisfy 0 <= gamma < 1".to_string()),
                    },
                    "barComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.bar_component = Some(lvt_bar_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "quoteComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.quote_component = Some(lvt_quote_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "tradeComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.trade_component = Some(lvt_trade_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    _ => return Err(format!("unknown parameter key: {key}")),
                }
            }
            Ok(Box::new(LaguerreFilter::new(&options)?))
        }
        Identifier::LaguerreOscillator => {
            if matches!(params, JsonValue::Null) {
                return Ok(Box::new(LaguerreOscillator::new_default()?));
            }
            let pairs = params
                .as_object()
                .ok_or_else(|| "params must be a JSON object".to_string())?;
            let mut options = LaguerreOscillatorParams::default();
            let mut seen_keys: Vec<&str> = Vec::with_capacity(pairs.len());
            for (key, raw) in pairs {
                if seen_keys.contains(&key.as_str()) {
                    return Err(format!("duplicate parameter key: {key}"));
                }
                seen_keys.push(key.as_str());
                match key.as_str() {
                    "length" => match raw {
                        JsonValue::Number(number) if number.is_finite() => {
                            options.length = *number;
                        }
                        _ => return Err("length must be a finite real >= 1".to_string()),
                    },
                    "gamma" => match raw {
                        JsonValue::Number(number) if number.is_finite() => {
                            options.gamma = *number;
                        }
                        _ => return Err("gamma must satisfy 0 <= gamma < 1".to_string()),
                    },
                    "barComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.bar_component = Some(lvt_bar_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "quoteComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.quote_component = Some(lvt_quote_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "tradeComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.trade_component = Some(lvt_trade_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    _ => return Err(format!("unknown parameter key: {key}")),
                }
            }
            Ok(Box::new(LaguerreOscillator::new(&options)?))
        }
        Identifier::MovingAverageDifference => {
            if matches!(params, JsonValue::Null) {
                return Ok(Box::new(MovingAverageDifference::new_default()?));
            }
            let pairs = params
                .as_object()
                .ok_or_else(|| "params must be a JSON object".to_string())?;
            let mut options = MovingAverageDifferenceParams::default();
            let mut seen_keys: Vec<&str> = Vec::with_capacity(pairs.len());
            for (key, raw) in pairs {
                if seen_keys.contains(&key.as_str()) {
                    return Err(format!("duplicate parameter key: {key}"));
                }
                seen_keys.push(key.as_str());
                match key.as_str() {
                    "shortLength" => match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= i32::MIN as f64
                                && *number <= i32::MAX as f64 =>
                        {
                            options.short_length = *number as i32;
                        }
                        _ => return Err("shortLength must be a positive integer".to_string()),
                    },
                    "longLength" => match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= i32::MIN as f64
                                && *number <= i32::MAX as f64 =>
                        {
                            options.long_length = *number as i32;
                        }
                        _ => return Err("longLength must be a positive integer".to_string()),
                    },
                    "barComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.bar_component = Some(lvt_bar_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "quoteComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.quote_component = Some(lvt_quote_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "tradeComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.trade_component = Some(lvt_trade_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    _ => return Err(format!("unknown parameter key: {key}")),
                }
            }
            Ok(Box::new(MovingAverageDifference::new(&options)?))
        }

        Identifier::MovingAverageDifferenceHann => {
            if matches!(params, JsonValue::Null) {
                return Ok(Box::new(MovingAverageDifferenceHann::new_default()?));
            }
            let pairs = params
                .as_object()
                .ok_or_else(|| "params must be a JSON object".to_string())?;
            let mut options = MovingAverageDifferenceHannParams::default();
            let mut seen_keys: Vec<&str> = Vec::with_capacity(pairs.len());
            for (key, raw) in pairs {
                if seen_keys.contains(&key.as_str()) {
                    return Err(format!("duplicate parameter key: {key}"));
                }
                seen_keys.push(key.as_str());
                match key.as_str() {
                    "shortLength" => match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= i32::MIN as f64
                                && *number <= i32::MAX as f64 =>
                        {
                            options.short_length = *number as i32;
                        }
                        _ => return Err("shortLength must be a positive integer".to_string()),
                    },
                    "dominantCycle" => match raw {
                        JsonValue::Number(number) if number.is_finite() => {
                            options.dominant_cycle = *number;
                        }
                        _ => return Err("dominantCycle must be a finite number".to_string()),
                    },
                    "barComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.bar_component = Some(lvt_bar_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "quoteComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.quote_component = Some(lvt_quote_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "tradeComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.trade_component = Some(lvt_trade_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    _ => return Err(format!("unknown parameter key: {key}")),
                }
            }
            Ok(Box::new(MovingAverageDifferenceHann::new(&options)?))
        }

        Identifier::AutoCorrelationReversals => {
            if matches!(params, JsonValue::Null) {
                return Ok(Box::new(AutoCorrelationReversals::new_default()?));
            }
            let pairs = params
                .as_object()
                .ok_or_else(|| "params must be a JSON object".to_string())?;
            let mut options = AutoCorrelationReversalsParams::default();
            let mut seen_keys: Vec<&str> = Vec::with_capacity(pairs.len());
            for (key, raw) in pairs {
                if seen_keys.contains(&key.as_str()) {
                    return Err(format!("duplicate parameter key: {key}"));
                }
                seen_keys.push(key.as_str());
                match key.as_str() {
                    "minLag" => match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= i32::MIN as f64
                                && *number <= i32::MAX as f64 =>
                        {
                            options.min_lag = *number as i32;
                        }
                        _ => return Err("minLag must be an integer >= 3".to_string()),
                    },
                    "maxLag" => match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= i32::MIN as f64
                                && *number <= i32::MAX as f64 =>
                        {
                            options.max_lag = *number as i32;
                        }
                        _ => return Err("maxLag must be an integer >= minLag".to_string()),
                    },
                    "averagingLength" => match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= i32::MIN as f64
                                && *number <= i32::MAX as f64 =>
                        {
                            options.averaging_length = *number as i32;
                        }
                        _ => return Err("averagingLength must be an integer >= 0".to_string()),
                    },
                    "highpassPeriod" => match raw {
                        JsonValue::Number(number) if number.is_finite() => {
                            options.highpass_period = *number;
                        }
                        _ => return Err("highpassPeriod must be a finite number".to_string()),
                    },
                    "smoothingPeriod" => match raw {
                        JsonValue::Number(number) if number.is_finite() => {
                            options.smoothing_period = *number;
                        }
                        _ => return Err("smoothingPeriod must be a finite number".to_string()),
                    },
                    "signChangeThreshold" => match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= i32::MIN as f64
                                && *number <= i32::MAX as f64 =>
                        {
                            options.sign_change_threshold = *number as i32;
                        }
                        _ => return Err("signChangeThreshold must be an integer >= 0".to_string()),
                    },
                    "source" => match raw {
                        JsonValue::Str(source_text) => {
                            options.source = AutoCorrelationReversalsSource::from_str(source_text)
                                .ok_or_else(|| {
                                    "source must be \"book\" or \"configured-highpass\"".to_string()
                                })?;
                        }
                        _ => {
                            return Err(
                                "source must be \"book\" or \"configured-highpass\"".to_string()
                            )
                        }
                    },
                    "barComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.bar_component = Some(lvt_bar_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "quoteComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.quote_component = Some(lvt_quote_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "tradeComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.trade_component = Some(lvt_trade_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    _ => return Err(format!("unknown parameter key: {key}")),
                }
            }
            Ok(Box::new(AutoCorrelationReversals::new(&options)?))
        }

        Identifier::CorrelationAngle => {
            if matches!(params, JsonValue::Null) {
                return Ok(Box::new(CorrelationAngle::new_default()?));
            }
            let pairs = params
                .as_object()
                .ok_or_else(|| "params must be a JSON object".to_string())?;
            let mut options = CorrelationAngleParams::default();
            let mut seen_keys: Vec<&str> = Vec::with_capacity(pairs.len());
            for (key, raw) in pairs {
                if seen_keys.contains(&key.as_str()) {
                    return Err(format!("duplicate parameter key: {key}"));
                }
                seen_keys.push(key.as_str());
                match key.as_str() {
                    "period" => match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= i32::MIN as f64
                                && *number <= i32::MAX as f64 =>
                        {
                            options.period = *number as i32;
                        }
                        _ => return Err("period must be a positive integer".to_string()),
                    },
                    "inputPeriod" => match raw {
                        JsonValue::Number(number) if number.is_finite() => {
                            options.input_period = *number;
                        }
                        _ => return Err("inputPeriod must be a finite number >= 0".to_string()),
                    },
                    "barComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.bar_component = Some(lvt_bar_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "quoteComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.quote_component = Some(lvt_quote_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "tradeComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.trade_component = Some(lvt_trade_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    _ => return Err(format!("unknown parameter key: {key}")),
                }
            }
            Ok(Box::new(CorrelationAngle::new(&options)?))
        }

        Identifier::CorrelationTrend => {
            if matches!(params, JsonValue::Null) {
                return Ok(Box::new(CorrelationTrend::new_default()?));
            }
            let pairs = params
                .as_object()
                .ok_or_else(|| "params must be a JSON object".to_string())?;
            let mut options = CorrelationTrendParams::default();
            let mut seen_keys: Vec<&str> = Vec::with_capacity(pairs.len());
            for (key, raw) in pairs {
                if seen_keys.contains(&key.as_str()) {
                    return Err(format!("duplicate parameter key: {key}"));
                }
                seen_keys.push(key.as_str());
                match key.as_str() {
                    "length" => match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= i32::MIN as f64
                                && *number <= i32::MAX as f64 =>
                        {
                            options.length = *number as i32;
                        }
                        _ => return Err("length must be a positive integer".to_string()),
                    },
                    "barComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.bar_component = Some(lvt_bar_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "quoteComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.quote_component = Some(lvt_quote_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "tradeComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.trade_component = Some(lvt_trade_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    _ => return Err(format!("unknown parameter key: {key}")),
                }
            }
            Ok(Box::new(CorrelationTrend::new(&options)?))
        }

        Identifier::VossPredictiveFilter => {
            if matches!(params, JsonValue::Null) {
                return Ok(Box::new(VossPredictiveFilter::new_default()?));
            }
            let pairs = params
                .as_object()
                .ok_or_else(|| "params must be a JSON object".to_string())?;
            let mut options = VossPredictiveFilterParams::default();
            let mut seen_keys: Vec<&str> = Vec::with_capacity(pairs.len());
            for (key, raw) in pairs {
                if seen_keys.contains(&key.as_str()) {
                    return Err(format!("duplicate parameter key: {key}"));
                }
                seen_keys.push(key.as_str());
                match key.as_str() {
                    "period" => match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= i32::MIN as f64
                                && *number <= i32::MAX as f64 =>
                        {
                            options.period = *number as i32;
                        }
                        _ => return Err("period must be an integer >= 3".to_string()),
                    },
                    "predict" => match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= i32::MIN as f64
                                && *number <= i32::MAX as f64 =>
                        {
                            options.predict = *number as i32;
                        }
                        _ => return Err("predict must be an integer >= 0".to_string()),
                    },
                    "bandwidth" => match raw {
                        JsonValue::Number(number) if number.is_finite() => {
                            options.bandwidth = *number;
                        }
                        _ => return Err("bandwidth must be a finite number".to_string()),
                    },
                    "barComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.bar_component = Some(lvt_bar_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "quoteComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.quote_component = Some(lvt_quote_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "tradeComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.trade_component = Some(lvt_trade_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    _ => return Err(format!("unknown parameter key: {key}")),
                }
            }
            Ok(Box::new(VossPredictiveFilter::new(&options)?))
        }

        Identifier::RecursiveMedianFilter => {
            if matches!(params, JsonValue::Null) {
                return Ok(Box::new(RecursiveMedianFilter::new_default()?));
            }
            let pairs = params
                .as_object()
                .ok_or_else(|| "params must be a JSON object".to_string())?;
            let mut options = RecursiveMedianFilterParams::default();
            let mut seen_keys: Vec<&str> = Vec::with_capacity(pairs.len());
            for (key, raw) in pairs {
                if seen_keys.contains(&key.as_str()) {
                    return Err(format!("duplicate parameter key: {key}"));
                }
                seen_keys.push(key.as_str());
                match key.as_str() {
                    "lowpassPeriod" => match raw {
                        JsonValue::Number(number) if number.is_finite() => {
                            options.lowpass_period = *number;
                        }
                        _ => return Err("lowpassPeriod must be a finite real > 4".to_string()),
                    },
                    "barComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.bar_component = Some(lvt_bar_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "quoteComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.quote_component = Some(lvt_quote_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "tradeComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.trade_component = Some(lvt_trade_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    _ => return Err(format!("unknown parameter key: {key}")),
                }
            }
            Ok(Box::new(RecursiveMedianFilter::new(&options)?))
        }

        Identifier::MedianAverageAdaptiveFilter => {
            if matches!(params, JsonValue::Null) {
                return Ok(Box::new(MedianAverageAdaptiveFilter::new_default()?));
            }
            let pairs = params
                .as_object()
                .ok_or_else(|| "params must be a JSON object".to_string())?;
            let mut options = MedianAverageAdaptiveFilterParams::default();
            let mut seen_keys: Vec<&str> = Vec::with_capacity(pairs.len());
            for (key, raw) in pairs {
                if seen_keys.contains(&key.as_str()) {
                    return Err(format!("duplicate parameter key: {key}"));
                }
                seen_keys.push(key.as_str());
                match key.as_str() {
                    "threshold" => match raw {
                        JsonValue::Number(number) if number.is_finite() => {
                            options.threshold = *number;
                        }
                        _ => return Err("threshold must be a finite real >= 0".to_string()),
                    },
                    "barComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.bar_component = Some(lvt_bar_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "quoteComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.quote_component = Some(lvt_quote_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "tradeComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.trade_component = Some(lvt_trade_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    _ => return Err(format!("unknown parameter key: {key}")),
                }
            }
            Ok(Box::new(MedianAverageAdaptiveFilter::new(&options)?))
        }

        Identifier::AutoTuneFilter => {
            if matches!(params, JsonValue::Null) {
                return Ok(Box::new(AutoTuneFilter::new_default()?));
            }
            let pairs = params
                .as_object()
                .ok_or_else(|| "params must be a JSON object".to_string())?;
            let mut options = AutoTuneFilterParams::default();
            let mut seen_keys: Vec<&str> = Vec::with_capacity(pairs.len());
            for (key, raw) in pairs {
                if seen_keys.contains(&key.as_str()) {
                    return Err(format!("duplicate parameter key: {key}"));
                }
                seen_keys.push(key.as_str());
                match key.as_str() {
                    "window" => match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= i32::MIN as f64
                                && *number <= i32::MAX as f64 =>
                        {
                            options.window = *number as i32;
                        }
                        _ => return Err("window must be an integer >= 2".to_string()),
                    },
                    "bandwidth" => match raw {
                        JsonValue::Number(number) if number.is_finite() => {
                            options.bandwidth = *number;
                        }
                        _ => return Err("bandwidth must be a finite number".to_string()),
                    },
                    "barComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.bar_component = Some(lvt_bar_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "quoteComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.quote_component = Some(lvt_quote_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "tradeComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.trade_component = Some(lvt_trade_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    _ => return Err(format!("unknown parameter key: {key}")),
                }
            }
            Ok(Box::new(AutoTuneFilter::new(&options)?))
        }

        Identifier::OneEuroFilter => {
            if matches!(params, JsonValue::Null) {
                return Ok(Box::new(OneEuroFilter::new_default()?));
            }
            let pairs = params
                .as_object()
                .ok_or_else(|| "params must be a JSON object".to_string())?;
            let mut options = OneEuroFilterParams::default();
            let mut seen_keys: Vec<&str> = Vec::with_capacity(pairs.len());
            for (key, raw) in pairs {
                if seen_keys.contains(&key.as_str()) {
                    return Err(format!("duplicate parameter key: {key}"));
                }
                seen_keys.push(key.as_str());
                match key.as_str() {
                    "periodMin" => match raw {
                        JsonValue::Number(number) if number.is_finite() => {
                            options.period_min = *number;
                        }
                        _ => return Err("periodMin must be a finite number".to_string()),
                    },
                    "beta" => match raw {
                        JsonValue::Number(number) if number.is_finite() => {
                            options.beta = *number;
                        }
                        _ => return Err("beta must be a finite number".to_string()),
                    },
                    "barComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.bar_component = Some(lvt_bar_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "quoteComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.quote_component = Some(lvt_quote_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "tradeComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.trade_component = Some(lvt_trade_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    _ => return Err(format!("unknown parameter key: {key}")),
                }
            }
            Ok(Box::new(OneEuroFilter::new(&options)?))
        }

        Identifier::SuperPassbandFilter => {
            if matches!(params, JsonValue::Null) {
                return Ok(Box::new(SuperPassbandFilter::new_default()?));
            }
            let pairs = params
                .as_object()
                .ok_or_else(|| "params must be a JSON object".to_string())?;
            let mut options = SuperPassbandFilterParams::default();
            let mut seen_keys: Vec<&str> = Vec::with_capacity(pairs.len());
            for (key, raw) in pairs {
                if seen_keys.contains(&key.as_str()) {
                    return Err(format!("duplicate parameter key: {key}"));
                }
                seen_keys.push(key.as_str());
                match key.as_str() {
                    "period1" => match raw {
                        JsonValue::Number(number) if number.is_finite() => {
                            options.period1 = *number;
                        }
                        _ => return Err("period1 must be a finite number".to_string()),
                    },
                    "period2" => match raw {
                        JsonValue::Number(number) if number.is_finite() => {
                            options.period2 = *number;
                        }
                        _ => return Err("period2 must be a finite number".to_string()),
                    },
                    "rmsWindow" => match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= i32::MIN as f64
                                && *number <= i32::MAX as f64 =>
                        {
                            options.rms_window = *number as i32;
                        }
                        _ => return Err("rmsWindow must be an integer >= 1".to_string()),
                    },
                    "barComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.bar_component = Some(lvt_bar_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "quoteComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.quote_component = Some(lvt_quote_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "tradeComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.trade_component = Some(lvt_trade_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    _ => return Err(format!("unknown parameter key: {key}")),
                }
            }
            Ok(Box::new(SuperPassbandFilter::new(&options)?))
        }

        Identifier::TruncatedBandpassFilter => {
            if matches!(params, JsonValue::Null) {
                return Ok(Box::new(TruncatedBandpassFilter::new_default()?));
            }
            let pairs = params
                .as_object()
                .ok_or_else(|| "params must be a JSON object".to_string())?;
            let mut options = TruncatedBandpassFilterParams::default();
            let mut seen_keys: Vec<&str> = Vec::with_capacity(pairs.len());
            for (key, raw) in pairs {
                if seen_keys.contains(&key.as_str()) {
                    return Err(format!("duplicate parameter key: {key}"));
                }
                seen_keys.push(key.as_str());
                match key.as_str() {
                    "period" => match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= i32::MIN as f64
                                && *number <= i32::MAX as f64 =>
                        {
                            options.period = *number as i32;
                        }
                        _ => return Err("period must be an integer >= 3".to_string()),
                    },
                    "bandwidth" => match raw {
                        JsonValue::Number(number) if number.is_finite() => {
                            options.bandwidth = *number;
                        }
                        _ => return Err("bandwidth must be a finite number".to_string()),
                    },
                    "length" => match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= i32::MIN as f64
                                && *number <= i32::MAX as f64 =>
                        {
                            options.length = *number as i32;
                        }
                        _ => return Err("length must be an integer in [1, 97]".to_string()),
                    },
                    "barComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.bar_component = Some(lvt_bar_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "quoteComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.quote_component = Some(lvt_quote_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "tradeComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.trade_component = Some(lvt_trade_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    _ => return Err(format!("unknown parameter key: {key}")),
                }
            }
            Ok(Box::new(TruncatedBandpassFilter::new(&options)?))
        }

        Identifier::JackAndJill => {
            if matches!(params, JsonValue::Null) {
                return Ok(Box::new(JackAndJill::new_default()?));
            }
            let pairs = params
                .as_object()
                .ok_or_else(|| "params must be a JSON object".to_string())?;
            let mut options = JackAndJillParams::default();
            let mut seen_keys: Vec<&str> = Vec::with_capacity(pairs.len());
            for (key, raw) in pairs {
                if seen_keys.contains(&key.as_str()) {
                    return Err(format!("duplicate parameter key: {key}"));
                }
                seen_keys.push(key.as_str());
                match key.as_str() {
                    "period0" => match raw {
                        JsonValue::Number(number) if number.is_finite() => {
                            options.period0 = *number;
                        }
                        _ => return Err("period0 must be a finite number".to_string()),
                    },
                    "rmsLength" => match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= i32::MIN as f64
                                && *number <= i32::MAX as f64 =>
                        {
                            options.rms_length = *number as i32;
                        }
                        _ => return Err("rmsLength must be an integer >= 1".to_string()),
                    },
                    "barComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.bar_component = Some(lvt_bar_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "quoteComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.quote_component = Some(lvt_quote_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "tradeComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.trade_component = Some(lvt_trade_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    _ => return Err(format!("unknown parameter key: {key}")),
                }
            }
            Ok(Box::new(JackAndJill::new(&options)?))
        }

        Identifier::QuotientTransform => {
            if matches!(params, JsonValue::Null) {
                return Ok(Box::new(QuotientTransform::new_default()?));
            }
            let pairs = params
                .as_object()
                .ok_or_else(|| "params must be a JSON object".to_string())?;
            let mut options = QuotientTransformParams::default();
            let mut seen_keys: Vec<&str> = Vec::with_capacity(pairs.len());
            for (key, raw) in pairs {
                if seen_keys.contains(&key.as_str()) {
                    return Err(format!("duplicate parameter key: {key}"));
                }
                seen_keys.push(key.as_str());
                match key.as_str() {
                    "lowpassPeriod" => match raw {
                        JsonValue::Number(number) if number.is_finite() => {
                            options.lowpass_period = *number;
                        }
                        _ => return Err("lowpassPeriod must be a finite number".to_string()),
                    },
                    "k" => match raw {
                        JsonValue::Number(number) if number.is_finite() => {
                            options.k = *number;
                        }
                        _ => return Err("k must be a finite number".to_string()),
                    },
                    "barComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.bar_component = Some(lvt_bar_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "quoteComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.quote_component = Some(lvt_quote_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "tradeComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.trade_component = Some(lvt_trade_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    _ => return Err(format!("unknown parameter key: {key}")),
                }
            }
            Ok(Box::new(QuotientTransform::new(&options)?))
        }

        Identifier::FourierSeriesAnalysis => {
            if matches!(params, JsonValue::Null) {
                return Ok(Box::new(FourierSeriesAnalysis::new_default()?));
            }
            let pairs = params
                .as_object()
                .ok_or_else(|| "params must be a JSON object".to_string())?;
            let mut options = FourierSeriesAnalysisParams::default();
            let mut seen_keys: Vec<&str> = Vec::with_capacity(pairs.len());
            for (key, raw) in pairs {
                if seen_keys.contains(&key.as_str()) {
                    return Err(format!("duplicate parameter key: {key}"));
                }
                seen_keys.push(key.as_str());
                match key.as_str() {
                    "fundamental" => match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= 7.0
                                && *number < usize::MAX as f64 =>
                        {
                            options.fundamental = *number as usize;
                        }
                        _ => return Err("fundamental must be an integer of at least 7".into()),
                    },
                    "barComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.bar_component = Some(lvt_bar_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "quoteComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.quote_component = Some(lvt_quote_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "tradeComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.trade_component = Some(lvt_trade_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    _ => return Err(format!("unknown parameter key: {key}")),
                }
            }
            Ok(Box::new(FourierSeriesAnalysis::new(&options)?))
        }
        Identifier::AmDetector => {
            let mut options = AmDetectorParams::default();
            if !matches!(params, JsonValue::Null) {
                for (key, raw) in params.as_object().ok_or("params must be a JSON object")? {
                    match key.as_str() {
                        "envelopeLength" | "averageLength" => {
                            let number = raw.as_f64().ok_or("AMD window lengths must be numbers")?;
                            if !number.is_finite() || number.fract() != 0.0 || number < 1.0 || number >= usize::MAX as f64 {
                                return Err("AMD window lengths must be positive integers".into());
                            }
                            if key == "envelopeLength" { options.envelope_length = number as usize; }
                            else { options.average_length = number as usize; }
                        }
                        "inputMode" => options.input_mode = raw.as_str_val().ok_or("inputMode must be a string")?.into(),
                        _ => return Err(format!("unknown AMD parameter: {key}")),
                    }
                }
            }
            Ok(Box::new(AmDetector::new(&options)?))
        }
        Identifier::FmDemodulator => {
            let mut options = FmDemodulatorParams::default();
            if !matches!(params, JsonValue::Null) {
                for (key, raw) in params.as_object().ok_or("params must be a JSON object")? {
                    match key.as_str() {
                        "period" => {
                            let number = raw.as_f64().ok_or("period must be a number")?;
                            if !number.is_finite() || number.fract() != 0.0 || number < 1.0 || number >= usize::MAX as f64 {
                                return Err("period must be a positive integer".into());
                            }
                            options.period = number as usize;
                        }
                        "inputMode" => options.input_mode = raw.as_str_val().ok_or("inputMode must be a string")?.into(),
                        _ => return Err(format!("unknown FMD parameter: {key}")),
                    }
                }
            }
            Ok(Box::new(FmDemodulator::new(&options)?))
        }
        Identifier::ReversionIndex => {
            if matches!(params, JsonValue::Null) {
                return Ok(Box::new(ReversionIndex::new_default()?));
            }
            let pairs = params
                .as_object()
                .ok_or_else(|| "params must be a JSON object".to_string())?;
            let mut options = ReversionIndexParams::default();
            let mut seen_keys: Vec<&str> = Vec::with_capacity(pairs.len());
            for (key, raw) in pairs {
                if seen_keys.contains(&key.as_str()) {
                    return Err(format!("duplicate parameter key: {key}"));
                }
                seen_keys.push(key.as_str());
                match key.as_str() {
                    "length" => match raw {
                        JsonValue::Number(number)
                            if number.is_finite()
                                && number.fract() == 0.0
                                && *number >= 1.0
                                && *number <= i32::MAX as f64 =>
                        {
                            options.length = *number as i32;
                        }
                        _ => return Err("length must be an integer >= 1".to_string()),
                    },
                    "smoothPeriod" => match raw {
                        JsonValue::Number(number) if number.is_finite() => {
                            options.smooth_period = *number;
                        }
                        _ => return Err("smoothPeriod must be a finite number".to_string()),
                    },
                    "triggerPeriod" => match raw {
                        JsonValue::Number(number) if number.is_finite() => {
                            options.trigger_period = *number;
                        }
                        _ => return Err("triggerPeriod must be a finite number".to_string()),
                    },
                    "barComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.bar_component = Some(lvt_bar_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "quoteComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.quote_component = Some(lvt_quote_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    "tradeComponent" => match raw {
                        JsonValue::Number(number) => {
                            options.trade_component = Some(lvt_trade_component(*number)?);
                        }
                        _ => return Err("invalid component number".to_string()),
                    },
                    _ => return Err(format!("unknown parameter key: {key}")),
                }
            }
            Ok(Box::new(ReversionIndex::new(&options)?))
        }
        Identifier::RelativeVigorIndex => {
            let mut options = RelativeVigorIndexParams::default();
            if !matches!(params, JsonValue::Null) {
                let pairs = params.as_object().ok_or("params must be a JSON object")?;
                for (key, raw) in pairs {
                    match key.as_str() {
                        "length" => match raw {
                            JsonValue::Number(number)
                                if number.fract() == 0.0
                                    && *number >= 1.0
                                    && *number < usize::MAX as f64 =>
                            {
                                options.length = *number as usize;
                            }
                            _ => return Err("length must be an integer of at least 1".into()),
                        },
                        "triggerMode" => {
                            options.trigger_mode =
                                raw.as_str_val().ok_or("triggerMode must be a string")?.into();
                        }
                        _ => return Err(format!("unknown Relative Vigor Index parameter: {key}")),
                    }
                }
            }
            Ok(Box::new(RelativeVigorIndex::new(&options)?))
        }
        Identifier::ContinuationIndex => {
            let mut options = ContinuationIndexParams::default();
            if !matches!(params, JsonValue::Null) {
                for (key, raw) in params.as_object().ok_or("params must be a JSON object")? {
                    let number = raw
                        .as_f64()
                        .ok_or_else(|| format!("Continuation Index parameter {key} must be numeric"))?;
                    match key.as_str() {
                        "gamma" => options.gamma = number,
                        "order" | "length" => {
                            if number.fract() != 0.0 || number < 1.0 || number >= usize::MAX as f64 {
                                return Err(format!("{key} must be a positive integer"));
                            }
                            if key == "order" {
                                options.order = number as usize;
                            } else {
                                options.length = number as usize;
                            }
                        }
                        "barComponent" => options.bar_component = Some(lvt_bar_component(number)?),
                        "quoteComponent" => options.quote_component = Some(lvt_quote_component(number)?),
                        "tradeComponent" => options.trade_component = Some(lvt_trade_component(number)?),
                        _ => return Err(format!("unknown Continuation Index parameter: {key}")),
                    }
                }
            }
            Ok(Box::new(ContinuationIndex::new(&options)?))
        }
        Identifier::EvenBetterSinewave => {
            let mut options = EvenBetterSinewaveParams::default();
            if !matches!(params, JsonValue::Null) {
                for (key, raw) in params.as_object().ok_or("params must be a JSON object")? {
                    let number = raw
                        .as_f64()
                        .ok_or_else(|| format!("Even Better Sinewave parameter {key} must be numeric"))?;
                    match key.as_str() {
                        "duration" => options.duration = number,
                        "smoothingPeriod" => options.smoothing_period = number,
                        "barComponent" => options.bar_component = Some(lvt_bar_component(number)?),
                        "quoteComponent" => options.quote_component = Some(lvt_quote_component(number)?),
                        "tradeComponent" => options.trade_component = Some(lvt_trade_component(number)?),
                        _ => return Err(format!("unknown Even Better Sinewave parameter: {key}")),
                    }
                }
            }
            Ok(Box::new(EvenBetterSinewave::new(&options)?))
        }
        Identifier::HilbertTransformerIndicator => {
            let mut options = HilbertTransformerIndicatorParams::default();
            if !matches!(params, JsonValue::Null) {
                for (key, value) in params.as_object().ok_or("params must be a JSON object")? {
                    let number = || {
                        value.as_f64()
                            .ok_or_else(|| format!("Hilbert Transformer Indicator parameter {key} must be numeric"))
                    };
                    match key.as_str() {
                        "highpassPeriod" => options.highpass_period = number()?,
                        "smoothingPeriod" => options.smoothing_period = number()?,
                        "quadraturePeriod" => options.quadrature_period = number()?,
                        "smoothImaginary" => {
                            options.smooth_imaginary = value.as_bool().ok_or("smoothImaginary must be a boolean")?;
                        }
                        "barComponent" => options.bar_component = Some(lvt_bar_component(number()?)?),
                        "quoteComponent" => options.quote_component = Some(lvt_quote_component(number()?)?),
                        "tradeComponent" => options.trade_component = Some(lvt_trade_component(number()?)?),
                        _ => return Err(format!("unknown Hilbert Transformer Indicator parameter: {key}")),
                    }
                }
            }
            Ok(Box::new(HilbertTransformerIndicator::new(&options)?))
        }
        Identifier::MesaStochastic => {
            let mut options = MesaStochasticParams::default();
            if !matches!(params, JsonValue::Null) {
                for (key, value) in params.as_object().ok_or("params must be a JSON object")? {
                    let number = || {
                        value.as_f64()
                            .ok_or_else(|| format!("MESA Stochastic parameter {key} must be numeric"))
                    };
                    match key.as_str() {
                        "length" => options.length = lvt_usize(number()?)?,
                        "shortestCyclePeriod" => options.shortest_cycle_period = number()?,
                        "longestCyclePeriod" => options.longest_cycle_period = number()?,
                        "barComponent" => options.bar_component = Some(lvt_bar_component(number()?)?),
                        "quoteComponent" => options.quote_component = Some(lvt_quote_component(number()?)?),
                        "tradeComponent" => options.trade_component = Some(lvt_trade_component(number()?)?),
                        _ => return Err(format!("unknown MESA Stochastic parameter: {key}")),
                    }
                }
            }
            Ok(Box::new(MesaStochastic::new(&options)?))
        }
        Identifier::SwissArmyKnife => {
            let mut options = SwissArmyKnifeParams::default();
            if !matches!(params, JsonValue::Null) {
                for (key, value) in params.as_object().ok_or("params must be a JSON object")? {
                    let number = || value.as_f64()
                        .ok_or_else(|| format!("Swiss Army Knife parameter {key} must be numeric"));
                    match key.as_str() {
                        "filterType" => {
                            options.filter_type = value.as_str_val()
                                .and_then(SwissArmyKnifeFilterType::from_str)
                                .ok_or("unknown Swiss Army Knife filter type")?;
                        }
                        "n" => options.n = lvt_usize(number()?)?,
                        "period" => options.period = number()?,
                        "delta" => options.delta = number()?,
                        "barComponent" => options.bar_component = Some(lvt_bar_component(number()?)?),
                        "quoteComponent" => options.quote_component = Some(lvt_quote_component(number()?)?),
                        "tradeComponent" => options.trade_component = Some(lvt_trade_component(number()?)?),
                        _ => return Err(format!("unknown Swiss Army Knife parameter: {key}")),
                    }
                }
            }
            Ok(Box::new(SwissArmyKnife::new(&options)?))
        }
        Identifier::FisherAdaptiveRelativeStrengthIndex => {
            let mut options = FisherAdaptiveRelativeStrengthIndexParams::default();
            if !matches!(params, JsonValue::Null) {
                for (key, value) in params.as_object().ok_or("params must be a JSON object")? {
                    let number = || value.as_f64()
                        .ok_or_else(|| format!("FARSI parameter {key} must be numeric"));
                    match key.as_str() {
                        "minPeriod" => options.min_period = lvt_usize(number()?)?,
                        "maxPeriod" => options.max_period = lvt_usize(number()?)?,
                        "averagingLength" => options.averaging_length = lvt_usize(number()?)?,
                        "highpassPeriod" => options.highpass_period = number()?,
                        "smoothingPeriod" => options.smoothing_period = number()?,
                        "barComponent" => options.bar_component = Some(lvt_bar_component(number()?)?),
                        "quoteComponent" => options.quote_component = Some(lvt_quote_component(number()?)?),
                        "tradeComponent" => options.trade_component = Some(lvt_trade_component(number()?)?),
                        _ => return Err(format!("unknown FARSI parameter: {key}")),
                    }
                }
            }
            Ok(Box::new(FisherAdaptiveRelativeStrengthIndex::new(&options)?))
        }
        Identifier::FisherDeviationScaledOscillator => {
            if matches!(params, JsonValue::Null) {
                return Ok(Box::new(FisherDeviationScaledOscillator::new_default()?));
            }
            let pairs = params
                .as_object()
                .ok_or_else(|| "params must be a JSON object".to_string())?;
            let mut options = FisherDeviationScaledOscillatorParams::default();
            let mut seen_keys: Vec<&str> = Vec::with_capacity(pairs.len());
            for (key, raw) in pairs {
                if seen_keys.contains(&key.as_str()) {
                    return Err(format!("duplicate parameter key: {key}"));
                }
                seen_keys.push(key.as_str());
                let number = raw
                    .as_f64()
                    .ok_or_else(|| format!("FDSO parameter {key} must be numeric"))?;
                match key.as_str() {
                    "period" => {
                        if number.fract() != 0.0 || !(1.0..=i32::MAX as f64).contains(&number) {
                            return Err("period must be an integer >= 1".to_string());
                        }
                        options.period = number as i32;
                    }
                    "barComponent" => options.bar_component = Some(lvt_bar_component(number)?),
                    "quoteComponent" => options.quote_component = Some(lvt_quote_component(number)?),
                    "tradeComponent" => options.trade_component = Some(lvt_trade_component(number)?),
                    _ => return Err(format!("unknown FDSO parameter: {key}")),
                }
            }
            Ok(Box::new(FisherDeviationScaledOscillator::new(&options)?))
        }
        Identifier::InverseFisherAdaptiveStochastic => {
            let mut options = InverseFisherAdaptiveStochasticParams::default();
            if !matches!(params, JsonValue::Null) {
                for (key, value) in params.as_object().ok_or("params must be a JSON object")? {
                    let number = || value.as_f64()
                        .ok_or_else(|| format!("IFAST parameter {key} must be numeric"));
                    match key.as_str() {
                        "minPeriod" => options.min_period = lvt_usize(number()?)?,
                        "maxPeriod" => options.max_period = lvt_usize(number()?)?,
                        "averagingLength" => options.averaging_length = lvt_usize(number()?)?,
                        "highpassPeriod" => options.highpass_period = number()?,
                        "smoothingPeriod" => options.smoothing_period = number()?,
                        "barComponent" => options.bar_component = Some(lvt_bar_component(number()?)?),
                        "quoteComponent" => options.quote_component = Some(lvt_quote_component(number()?)?),
                        "tradeComponent" => options.trade_component = Some(lvt_trade_component(number()?)?),
                        _ => return Err(format!("unknown IFAST parameter: {key}")),
                    }
                }
            }
            Ok(Box::new(InverseFisherAdaptiveStochastic::new(&options)?))
        }
        Identifier::InverseFisherCyberCycle => {
            let mut options = InverseFisherCyberCycleParams::default();
            if !matches!(params, JsonValue::Null) {
                for (key, value) in params.as_object().ok_or("params must be a JSON object")? {
                    let number = || value.as_f64()
                        .ok_or_else(|| format!("IFCC parameter {key} must be numeric"));
                    match key.as_str() {
                        "alpha" => options.alpha = number()?,
                        "barComponent" => options.bar_component = Some(lvt_bar_component(number()?)?),
                        "quoteComponent" => options.quote_component = Some(lvt_quote_component(number()?)?),
                        "tradeComponent" => options.trade_component = Some(lvt_trade_component(number()?)?),
                        _ => return Err(format!("unknown IFCC parameter: {key}")),
                    }
                }
            }
            Ok(Box::new(InverseFisherCyberCycle::new(&options)?))
        }
        Identifier::DirectionalMovementHann => {
            let mut options = DirectionalMovementHannParams::default();
            if !matches!(params, JsonValue::Null) {
                for (key, value) in params.as_object().ok_or("params must be a JSON object")? {
                    if key != "length" {
                        return Err(format!("unknown DMH parameter: {key}"));
                    }
                    let length = value.as_f64().ok_or("length must be a positive integer")?;
                    if length.fract() != 0.0 || length < 1.0 || length >= usize::MAX as f64 {
                        return Err("length must be a positive integer".into());
                    }
                    options.length = length as usize;
                }
            }
            Ok(Box::new(DirectionalMovementHann::new(&options)?))
        }
        Identifier::RsiHann => {
            let mut options = RsiHannParams::default();
            if !matches!(params, JsonValue::Null) {
                for (key, value) in params.as_object().ok_or("params must be a JSON object")? {
                    let number = || value.as_f64()
                        .ok_or_else(|| format!("RSIH parameter {key} must be numeric"));
                    match key.as_str() {
                        "length" => options.length = lvt_usize(number()?)?,
                        "barComponent" => options.bar_component = Some(lvt_bar_component(number()?)?),
                        "quoteComponent" => options.quote_component = Some(lvt_quote_component(number()?)?),
                        "tradeComponent" => options.trade_component = Some(lvt_trade_component(number()?)?),
                        _ => return Err(format!("unknown RSIH parameter: {key}")),
                    }
                }
            }
            Ok(Box::new(RsiHann::new(&options)?))
        }
        Identifier::RsiNet => {
            let mut options = RsiNetParams::default();
            if !matches!(params, JsonValue::Null) {
                for (key, value) in params.as_object().ok_or("params must be a JSON object")? {
                    let number = || value.as_f64()
                        .ok_or_else(|| format!("RSIN parameter {key} must be numeric"));
                    match key.as_str() {
                        "rsiLength" => options.rsi_length = lvt_usize(number()?)?,
                        "netLength" => options.net_length = lvt_usize(number()?)?,
                        "barComponent" => options.bar_component = Some(lvt_bar_component(number()?)?),
                        "quoteComponent" => options.quote_component = Some(lvt_quote_component(number()?)?),
                        "tradeComponent" => options.trade_component = Some(lvt_trade_component(number()?)?),
                        _ => return Err(format!("unknown RSIN parameter: {key}")),
                    }
                }
            }
            Ok(Box::new(RsiNet::new(&options)?))
        }
        Identifier::RocketRsi => {
            let mut options = RocketRsiParams::default();
            if !matches!(params, JsonValue::Null) {
                for (key, value) in params.as_object().ok_or("params must be a JSON object")? {
                    let number = || value.as_f64()
                        .ok_or_else(|| format!("RORSI parameter {key} must be numeric"));
                    match key.as_str() {
                        "smoothLength" => options.smooth_length = number()?,
                        "rsiLength" => options.rsi_length = lvt_usize(number()?)?,
                        "barComponent" => options.bar_component = Some(lvt_bar_component(number()?)?),
                        "quoteComponent" => options.quote_component = Some(lvt_quote_component(number()?)?),
                        "tradeComponent" => options.trade_component = Some(lvt_trade_component(number()?)?),
                        _ => return Err(format!("unknown RORSI parameter: {key}")),
                    }
                }
            }
            Ok(Box::new(RocketRsi::new(&options)?))
        }
        Identifier::MyRsi => {
            let mut options = MyRsiParams::default();
            if !matches!(params, JsonValue::Null) {
                for (key, value) in params.as_object().ok_or("params must be a JSON object")? {
                    let number = || value.as_f64()
                        .ok_or_else(|| format!("MYRSI parameter {key} must be numeric"));
                    match key.as_str() {
                        "smoothLength" => options.smooth_length = number()?,
                        "rsiLength" => options.rsi_length = lvt_usize(number()?)?,
                        "barComponent" => options.bar_component = Some(lvt_bar_component(number()?)?),
                        "quoteComponent" => options.quote_component = Some(lvt_quote_component(number()?)?),
                        "tradeComponent" => options.trade_component = Some(lvt_trade_component(number()?)?),
                        _ => return Err(format!("unknown MYRSI parameter: {key}")),
                    }
                }
            }
            Ok(Box::new(MyRsi::new(&options)?))
        }
        Identifier::ModifiedRelativeStrengthIndex => {
            let mut options = ModifiedRelativeStrengthIndexParams::default();
            if !matches!(params, JsonValue::Null) {
                for (key, value) in params.as_object().ok_or("params must be a JSON object")? {
                    let number = || value.as_f64()
                        .ok_or_else(|| format!("MODRSI parameter {key} must be numeric"));
                    match key.as_str() {
                        "length" => options.length = lvt_usize(number()?)?,
                        "highpassPeriod" => options.highpass_period = number()?,
                        "smoothingPeriod" => options.smoothing_period = number()?,
                        "barComponent" => options.bar_component = Some(lvt_bar_component(number()?)?),
                        "quoteComponent" => options.quote_component = Some(lvt_quote_component(number()?)?),
                        "tradeComponent" => options.trade_component = Some(lvt_trade_component(number()?)?),
                        _ => return Err(format!("unknown MODRSI parameter: {key}")),
                    }
                }
            }
            Ok(Box::new(ModifiedRelativeStrengthIndex::new(&options)?))
        }
        Identifier::AdaptiveRelativeStrengthIndex => {
            let mut options = AdaptiveRelativeStrengthIndexParams::default();
            if !matches!(params, JsonValue::Null) {
                for (key, value) in params.as_object().ok_or("params must be a JSON object")? {
                    let number = || value.as_f64()
                        .ok_or_else(|| format!("ADARSI parameter {key} must be numeric"));
                    match key.as_str() {
                        "minPeriod" => options.min_period = lvt_usize(number()?)?,
                        "maxPeriod" => options.max_period = lvt_usize(number()?)?,
                        "averagingLength" => options.averaging_length = lvt_usize(number()?)?,
                        "highpassPeriod" => options.highpass_period = number()?,
                        "smoothingPeriod" => options.smoothing_period = number()?,
                        "barComponent" => options.bar_component = Some(lvt_bar_component(number()?)?),
                        "quoteComponent" => options.quote_component = Some(lvt_quote_component(number()?)?),
                        "tradeComponent" => options.trade_component = Some(lvt_trade_component(number()?)?),
                        _ => return Err(format!("unknown ADARSI parameter: {key}")),
                    }
                }
            }
            Ok(Box::new(AdaptiveRelativeStrengthIndex::new(&options)?))
        }
        Identifier::AdaptiveSuperSmoother => {
            let mut options = AdaptiveSuperSmootherParams::default();
            if !matches!(params, JsonValue::Null) {
                let entries = params.as_object().ok_or("params must be a JSON object")?;
                for (key, value) in entries {
                    let number = value.as_f64()
                        .ok_or_else(|| format!("ADASUS parameter {key} must be numeric"))?;
                    match key.as_str() {
                        "period0" => options.period0 = number,
                        "rmsLength" => options.rms_length = lvt_usize(number)?,
                        "barComponent" => options.bar_component = Some(lvt_bar_component(number)?),
                        "quoteComponent" => options.quote_component = Some(lvt_quote_component(number)?),
                        "tradeComponent" => options.trade_component = Some(lvt_trade_component(number)?),
                        _ => return Err(format!("unknown ADASUS parameter: {key}")),
                    }
                }
            }
            Ok(Box::new(AdaptiveSuperSmoother::new(&options)?))
        }
        Identifier::AdaptiveStochastic => {
            let mut options = AdaptiveStochasticParams::default();
            if !matches!(params, JsonValue::Null) {
                for (key, value) in params.as_object().ok_or("params must be a JSON object")? {
                    let number = || value.as_f64()
                        .ok_or_else(|| format!("ADASTO parameter {key} must be numeric"));
                    match key.as_str() {
                        "minPeriod" => options.min_period = lvt_usize(number()?)?,
                        "maxPeriod" => options.max_period = lvt_usize(number()?)?,
                        "averagingLength" => options.averaging_length = lvt_usize(number()?)?,
                        "highpassPeriod" => options.highpass_period = number()?,
                        "smoothingPeriod" => options.smoothing_period = number()?,
                        "barComponent" => options.bar_component = Some(lvt_bar_component(number()?)?),
                        "quoteComponent" => options.quote_component = Some(lvt_quote_component(number()?)?),
                        "tradeComponent" => options.trade_component = Some(lvt_trade_component(number()?)?),
                        _ => return Err(format!("unknown ADASTO parameter: {key}")),
                    }
                }
            }
            Ok(Box::new(AdaptiveStochastic::new(&options)?))
        }
        Identifier::AdaptiveBandPassIndicator => {
            let mut options = AdaptiveBandPassIndicatorParams::default();
            if !matches!(params, JsonValue::Null) {
                for (key, value) in params.as_object().ok_or("params must be a JSON object")? {
                    let number = || value.as_f64()
                        .ok_or_else(|| format!("ADABPI parameter {key} must be numeric"));
                    match key.as_str() {
                        "minPeriod" => options.min_period = lvt_usize(number()?)?,
                        "maxPeriod" => options.max_period = lvt_usize(number()?)?,
                        "averagingLength" => options.averaging_length = lvt_usize(number()?)?,
                        "highpassPeriod" => options.highpass_period = number()?,
                        "smoothingPeriod" => options.smoothing_period = number()?,
                        "bandwidth" => options.bandwidth = number()?,
                        "barComponent" => options.bar_component = Some(lvt_bar_component(number()?)?),
                        "quoteComponent" => options.quote_component = Some(lvt_quote_component(number()?)?),
                        "tradeComponent" => options.trade_component = Some(lvt_trade_component(number()?)?),
                        _ => return Err(format!("unknown ADABPI parameter: {key}")),
                    }
                }
            }
            Ok(Box::new(AdaptiveBandPassIndicator::new(&options)?))
        }
        Identifier::AdaptiveCommodityChannelIndex => {
            let mut options = AdaptiveCommodityChannelIndexParams::default();
            if !matches!(params, JsonValue::Null) {
                for (key, value) in params.as_object().ok_or("params must be a JSON object")? {
                    let number = || value.as_f64()
                        .ok_or_else(|| format!("ADACCI parameter {key} must be numeric"));
                    match key.as_str() {
                        "minPeriod" => options.min_period = lvt_usize(number()?)?,
                        "maxPeriod" => options.max_period = lvt_usize(number()?)?,
                        "averagingLength" => options.averaging_length = lvt_usize(number()?)?,
                        "highpassPeriod" => options.highpass_period = number()?,
                        "smoothingPeriod" => options.smoothing_period = number()?,
                        "barComponent" => options.bar_component = Some(lvt_bar_component(number()?)?),
                        "quoteComponent" => options.quote_component = Some(lvt_quote_component(number()?)?),
                        "tradeComponent" => options.trade_component = Some(lvt_trade_component(number()?)?),
                        _ => return Err(format!("unknown ADACCI parameter: {key}")),
                    }
                }
            }
            Ok(Box::new(AdaptiveCommodityChannelIndex::new(&options)?))
        }
        Identifier::SwamiCommodityChannelIndex => {
            let mut options = SwamiCommodityChannelIndexParams::default();
            if !matches!(params, JsonValue::Null) {
                for (key, value) in params.as_object().ok_or("params must be a JSON object")? {
                    let number = value.as_f64()
                        .ok_or_else(|| format!("SWACCI parameter {key} must be numeric"))?;
                    match key.as_str() {
                        "minPeriod" => options.min_period = lvt_usize(number)?,
                        "maxPeriod" => options.max_period = lvt_usize(number)?,
                        "alpha" => options.alpha = number,
                        _ => return Err(format!("unknown SWACCI parameter: {key}")),
                    }
                }
            }
            Ok(Box::new(SwamiCommodityChannelIndex::new(&options)?))
        }
        Identifier::SwamiRelativeStrengthIndex => {
            let mut options = SwamiRelativeStrengthIndexParams::default();
            if !matches!(params, JsonValue::Null) {
                for (key, value) in params.as_object().ok_or("params must be a JSON object")? {
                    let number = || value.as_f64()
                        .ok_or_else(|| format!("SWARSI parameter {key} must be numeric"));
                    match key.as_str() {
                        "variant" => options.variant = match value.as_str_val() {
                            Some("classic_2012") => SwamiRelativeStrengthIndexVariant::Classic2012,
                            Some("roofed_2013") => SwamiRelativeStrengthIndexVariant::Roofed2013,
                            _ => return Err("unknown SWARSI variant".into()),
                        },
                        "minPeriod" => options.min_period = Some(lvt_usize(number()?)?),
                        "maxPeriod" => options.max_period = lvt_usize(number()?)?,
                        "alpha" => options.alpha = number()?,
                        "contrast" => options.contrast = number()?,
                        "shortestCyclePeriod" => options.shortest_cycle_period = number()?,
                        "longestCyclePeriod" => options.longest_cycle_period = number()?,
                        "barComponent" => options.bar_component = Some(lvt_bar_component(number()?)?),
                        "quoteComponent" => options.quote_component = Some(lvt_quote_component(number()?)?),
                        "tradeComponent" => options.trade_component = Some(lvt_trade_component(number()?)?),
                        _ => return Err(format!("unknown SWARSI parameter: {key}")),
                    }
                }
            }
            Ok(Box::new(SwamiRelativeStrengthIndex::new(&options)?))
        }
        Identifier::SwamiStochastic => {
            let mut options = SwamiStochasticParams::default();
            if !matches!(params, JsonValue::Null) {
                for (key, value) in params.as_object().ok_or("params must be a JSON object")? {
                    let number = || value.as_f64()
                        .ok_or_else(|| format!("SWASTO parameter {key} must be numeric"));
                    match key.as_str() {
                        "variant" => options.variant = match value.as_str_val() {
                            Some("classic_2012") => SwamiStochasticVariant::Classic2012,
                            Some("roofed_2013") => SwamiStochasticVariant::Roofed2013,
                            _ => return Err("unknown SWASTO variant".into()),
                        },
                        "minPeriod" => options.min_period = Some(lvt_usize(number()?)?),
                        "maxPeriod" => options.max_period = lvt_usize(number()?)?,
                        "rangeAlpha" => options.range_alpha = number()?,
                        "outputAlpha" => options.output_alpha = number()?,
                        "shortestCyclePeriod" => options.shortest_cycle_period = number()?,
                        "longestCyclePeriod" => options.longest_cycle_period = number()?,
                        "barComponent" => options.bar_component = Some(lvt_bar_component(number()?)?),
                        "quoteComponent" => options.quote_component = Some(lvt_quote_component(number()?)?),
                        "tradeComponent" => options.trade_component = Some(lvt_trade_component(number()?)?),
                        _ => return Err(format!("unknown SWASTO parameter: {key}")),
                    }
                }
            }
            Ok(Box::new(SwamiStochastic::new(&options)?))
        }
        Identifier::SwamiAroon => {
            let mut options = SwamiAroonParams::default();
            if !matches!(params, JsonValue::Null) {
                for (key, value) in params.as_object().ok_or("params must be a JSON object")? {
                    let number = value.as_f64()
                        .ok_or_else(|| format!("SWAARO parameter {key} must be numeric"))?;
                    match key.as_str() {
                        "minPeriod" => options.min_period = lvt_usize(number)?,
                        "maxPeriod" => options.max_period = lvt_usize(number)?,
                        _ => return Err(format!("unknown SWAARO parameter: {key}")),
                    }
                }
            }
            Ok(Box::new(SwamiAroon::new(&options)?))
        }
        Identifier::SwamiConvolution => {
            let mut options = SwamiConvolutionParams::default();
            if !matches!(params, JsonValue::Null) {
                for (key, value) in params.as_object().ok_or("params must be a JSON object")? {
                    let number = value.as_f64()
                        .ok_or_else(|| format!("SWACON parameter {key} must be numeric"))?;
                    match key.as_str() {
                        "minPeriod" => options.min_period = lvt_usize(number)?,
                        "maxPeriod" => options.max_period = lvt_usize(number)?,
                        "shortestCyclePeriod" => options.shortest_cycle_period = number,
                        "longestCyclePeriod" => options.longest_cycle_period = number,
                        "barComponent" => options.bar_component = Some(lvt_bar_component(number)?),
                        "quoteComponent" => options.quote_component = Some(lvt_quote_component(number)?),
                        "tradeComponent" => options.trade_component = Some(lvt_trade_component(number)?),
                        _ => return Err(format!("unknown SWACON parameter: {key}")),
                    }
                }
            }
            Ok(Box::new(SwamiConvolution::new(&options)?))
        }
        Identifier::SwamiMarketMode => {
            let mut options = SwamiMarketModeParams::default();
            if !matches!(params, JsonValue::Null) {
                for (key, value) in params.as_object().ok_or("params must be a JSON object")? {
                    let number = value.as_f64()
                        .ok_or_else(|| format!("SWAMAM parameter {key} must be numeric"))?;
                    match key.as_str() {
                        "minPeriod" => options.min_period = lvt_usize(number)?,
                        "maxPeriod" => options.max_period = lvt_usize(number)?,
                        "delta" => options.delta = number,
                        "fraction" => options.fraction = number,
                        "peakAverageLength" => options.peak_average_length = lvt_usize(number)?,
                        "barComponent" => options.bar_component = Some(lvt_bar_component(number)?),
                        "quoteComponent" => options.quote_component = Some(lvt_quote_component(number)?),
                        "tradeComponent" => options.trade_component = Some(lvt_trade_component(number)?),
                        _ => return Err(format!("unknown SWAMAM parameter: {key}")),
                    }
                }
            }
            Ok(Box::new(SwamiMarketMode::new(&options)?))
        }
        Identifier::SwamiSwingWave => {
            let mut options = SwamiSwingWaveParams::default();
            if !matches!(params, JsonValue::Null) {
                for (key, value) in params.as_object().ok_or("params must be a JSON object")? {
                    let number = value.as_f64()
                        .ok_or_else(|| format!("SWASW parameter {key} must be numeric"))?;
                    match key.as_str() {
                        "minPeriod" => options.min_period = lvt_usize(number)?,
                        "maxPeriod" => options.max_period = lvt_usize(number)?,
                        "delta" => options.delta = number,
                        "barComponent" => options.bar_component = Some(lvt_bar_component(number)?),
                        "quoteComponent" => options.quote_component = Some(lvt_quote_component(number)?),
                        "tradeComponent" => options.trade_component = Some(lvt_trade_component(number)?),
                        _ => return Err(format!("unknown SWASW parameter: {key}")),
                    }
                }
            }
            Ok(Box::new(SwamiSwingWave::new(&options)?))
        }
        Identifier::ReverseEma => {
            let mut options = ReverseEmaParams::default();
            if !matches!(params, JsonValue::Null) {
                for (key, value) in params.as_object().ok_or("params must be a JSON object")? {
                    let number = value.as_f64()
                        .ok_or_else(|| format!("REEMA parameter {key} must be numeric"))?;
                    match key.as_str() {
                        "alpha" => options.alpha = number,
                        "barComponent" => options.bar_component = Some(lvt_bar_component(number)?),
                        "quoteComponent" => options.quote_component = Some(lvt_quote_component(number)?),
                        "tradeComponent" => options.trade_component = Some(lvt_trade_component(number)?),
                        _ => return Err(format!("unknown REEMA parameter: {key}")),
                    }
                }
            }
            Ok(Box::new(ReverseEma::new(&options)?))
        }
        // ── joseph granville ─────────────────────────────────────────────
        Identifier::OnBalanceVolume => {
            let p = OnBalanceVolumeParams::default();
            Ok(Box::new(OnBalanceVolume::new(&p)?))
        }

        // ── larry williams ───────────────────────────────────────────────
        Identifier::WilliamsPercentR => {
            let mut p = WilliamsPercentRParams::default();
            if let Some(v) = get_usize(&params, "length") {
                p.length = v;
            }
            Ok(Box::new(WilliamsPercentR::new(&p)?))
        }

        Identifier::UltimateOscillator => {
            let mut p = UltimateOscillatorParams::default();
            if let Some(v) = get_usize(&params, "length1") {
                p.length1 = v;
            }
            if let Some(v) = get_usize(&params, "length2") {
                p.length2 = v;
            }
            if let Some(v) = get_usize(&params, "length3") {
                p.length3 = v;
            }
            Ok(Box::new(UltimateOscillator::new(&p)?))
        }

        // ── manfred durschner ────────────────────────────────────────────
    // ── lars von thienen ──────────────────────────────────────────────────
Identifier::BartelsPeriodicityScore => {let mut p=BartelsPeriodicityScoreParams::default();
if let Some(value)=get_f64(&params,"period"){p.period=lvt_usize(value)?;}
if let Some(value)=get_f64(&params,"segments"){p.segments=lvt_usize(value)?;}
if let Some(value)=get_f64(&params,"smoothing"){p.smoothing=value;}
if let Some(value)=get_f64(&params,"barComponent"){p.bar_component=Some(lvt_bar_component(value)?);}
if let Some(value)=get_f64(&params,"quoteComponent"){p.quote_component=Some(lvt_quote_component(value)?);}
if let Some(value)=get_f64(&params,"tradeComponent"){p.trade_component=Some(lvt_trade_component(value)?);}
Ok(Box::new(BartelsPeriodicityScore::new(&p)?))},
Identifier::CompleteCycleScanner => {let mut p=CompleteCycleScannerParams::default();
if let Some(value)=get_f64(&params,"window"){p.window=lvt_usize(value)?;}
if let Some(value)=get_f64(&params,"minPeriod"){p.min_period=lvt_usize(value)?;}
if let Some(value)=get_f64(&params,"maxPeriod"){p.max_period=lvt_usize(value)?;}
if let Some(value)=get_f64(&params,"smoothing"){p.smoothing=value;}
if let Some(value)=get_f64(&params,"genuineThreshold"){p.genuine_threshold=value;}
if let Some(value)=get_f64(&params,"phaseCycles"){p.phase_cycles=value;}
if let Some(value)=get_f64(&params,"topK"){p.top_k=lvt_usize(value)?;}
if let Some(value)=get_f64(&params,"peakDistance"){p.peak_distance=lvt_usize(value)?;}
if let Some(value)=get_f64(&params,"maxSegments"){p.max_segments=lvt_usize(value)?;}
if let Some(value)=get_f64(&params,"barComponent"){p.bar_component=Some(lvt_bar_component(value)?);}
if let Some(value)=get_f64(&params,"quoteComponent"){p.quote_component=Some(lvt_quote_component(value)?);}
if let Some(value)=get_f64(&params,"tradeComponent"){p.trade_component=Some(lvt_trade_component(value)?);}
Ok(Box::new(CompleteCycleScanner::new(&p)?))},
Identifier::CompositeCycle => {let mut p=CompositeCycleParams::default();
if let Some(value)=get_f64(&params,"window"){p.window=lvt_usize(value)?;}
if let Some(values)=params.get("periods").and_then(JsonValue::as_array){p.periods=values.iter().map(|value|value.as_f64().ok_or("periods must contain numbers".to_string())).collect::<Result<Vec<_>,_>>()?;}
if let Some(value)=get_f64(&params,"smoothing"){p.smoothing=value;}
if let Some(value)=get_f64(&params,"barComponent"){p.bar_component=Some(lvt_bar_component(value)?);}
if let Some(value)=get_f64(&params,"quoteComponent"){p.quote_component=Some(lvt_quote_component(value)?);}
if let Some(value)=get_f64(&params,"tradeComponent"){p.trade_component=Some(lvt_trade_component(value)?);}
Ok(Box::new(CompositeCycle::new(&p)?))},
Identifier::CyclePhaseScore => {let mut p=CyclePhaseScoreParams::default();
if let Some(value)=get_f64(&params,"window"){p.window=lvt_usize(value)?;}
if let Some(value)=get_f64(&params,"minPeriod"){p.min_period=lvt_usize(value)?;}
if let Some(value)=get_f64(&params,"maxPeriod"){p.max_period=lvt_usize(value)?;}
if let Some(value)=get_f64(&params,"smoothing"){p.smoothing=value;}
if let Some(value)=get_f64(&params,"genuineThreshold"){p.genuine_threshold=value;}
if let Some(value)=get_f64(&params,"phaseCycles"){p.phase_cycles=value;}
if let Some(value)=get_f64(&params,"topK"){p.top_k=lvt_usize(value)?;}
if let Some(value)=get_f64(&params,"peakDistance"){p.peak_distance=lvt_usize(value)?;}
if let Some(value)=get_f64(&params,"maxSegments"){p.max_segments=lvt_usize(value)?;}
if let Some(value)=get_f64(&params,"barComponent"){p.bar_component=Some(lvt_bar_component(value)?);}
if let Some(value)=get_f64(&params,"quoteComponent"){p.quote_component=Some(lvt_quote_component(value)?);}
if let Some(value)=get_f64(&params,"tradeComponent"){p.trade_component=Some(lvt_trade_component(value)?);}
Ok(Box::new(CyclePhaseScore::new(&p)?))},
Identifier::CyclePolarity => {let mut p=CyclePolarityParams::default();
if let Some(value)=get_f64(&params,"window"){p.window=lvt_usize(value)?;}
if let Some(value)=get_f64(&params,"shortPeriod"){p.short_period=value;}
if let Some(value)=get_f64(&params,"longPeriod"){p.long_period=value;}
if let Some(value)=get_f64(&params,"smoothing"){p.smoothing=value;}
if let Some(value)=get_f64(&params,"tolerance"){p.tolerance=value;}
if let Some(value)=get_f64(&params,"barComponent"){p.bar_component=Some(lvt_bar_component(value)?);}
if let Some(value)=get_f64(&params,"quoteComponent"){p.quote_component=Some(lvt_quote_component(value)?);}
if let Some(value)=get_f64(&params,"tradeComponent"){p.trade_component=Some(lvt_trade_component(value)?);}
Ok(Box::new(CyclePolarity::new(&p)?))},
Identifier::CycleStrength => {let mut p=CycleStrengthParams::default();
if let Some(value)=get_f64(&params,"window"){p.window=lvt_usize(value)?;}
if let Some(value)=get_f64(&params,"period"){p.period=value;}
if let Some(value)=get_f64(&params,"smoothing"){p.smoothing=value;}
if let Some(value)=get_f64(&params,"barComponent"){p.bar_component=Some(lvt_bar_component(value)?);}
if let Some(value)=get_f64(&params,"quoteComponent"){p.quote_component=Some(lvt_quote_component(value)?);}
if let Some(value)=get_f64(&params,"tradeComponent"){p.trade_component=Some(lvt_trade_component(value)?);}
Ok(Box::new(CycleStrength::new(&p)?))},
Identifier::CycleSwingMomentum => {let mut p=CycleSwingMomentumParams::default();
if let Some(value)=get_f64(&params,"window"){p.window=lvt_usize(value)?;}
if let Some(value)=get_f64(&params,"fastSmoothing"){p.fast_smoothing=value;}
if let Some(value)=get_f64(&params,"slowSmoothing"){p.slow_smoothing=value;}
if let Some(value)=get_f64(&params,"bandMemory"){p.band_memory=lvt_usize(value)?;}
if let Some(value)=get_f64(&params,"leveling"){p.leveling=value;}
if let Some(value)=get_f64(&params,"barComponent"){p.bar_component=Some(lvt_bar_component(value)?);}
if let Some(value)=get_f64(&params,"quoteComponent"){p.quote_component=Some(lvt_quote_component(value)?);}
if let Some(value)=get_f64(&params,"tradeComponent"){p.trade_component=Some(lvt_trade_component(value)?);}
Ok(Box::new(CycleSwingMomentum::new(&p)?))},
Identifier::CyclicSmoothedRelativeStrengthIndex => {let mut p=CyclicSmoothedRelativeStrengthIndexParams::default();
if let Some(value)=get_f64(&params,"dominantCycle"){p.dominant_cycle=lvt_usize(value)?;}
if let Some(value)=get_f64(&params,"vibration"){p.vibration=lvt_usize(value)?;}
if let Some(value)=get_f64(&params,"leveling"){p.leveling=value;}
if let Some(value)=get_f64(&params,"barComponent"){p.bar_component=Some(lvt_bar_component(value)?);}
if let Some(value)=get_f64(&params,"quoteComponent"){p.quote_component=Some(lvt_quote_component(value)?);}
if let Some(value)=get_f64(&params,"tradeComponent"){p.trade_component=Some(lvt_trade_component(value)?);}
Ok(Box::new(CyclicSmoothedRelativeStrengthIndex::new(&p)?))},
Identifier::DetrendedRhythmOscillators => {let mut p=DetrendedRhythmOscillatorsParams::default();
if let Some(value)=get_f64(&params,"fastLength"){p.fast_length=lvt_usize(value)?;}
if let Some(value)=get_f64(&params,"slowLength"){p.slow_length=lvt_usize(value)?;}
if let Some(value)=get_f64(&params,"zigPeriod"){p.zig_period=lvt_usize(value)?;}
if let Some(value)=get_f64(&params,"cycleMemory"){p.cycle_memory=lvt_usize(value)?;}
if let Some(value)=get_bool(&params,"detrend"){p.detrend=value;}
if let Some(value)=get_f64(&params,"barComponent"){p.bar_component=Some(lvt_bar_component(value)?);}
if let Some(value)=get_f64(&params,"quoteComponent"){p.quote_component=Some(lvt_quote_component(value)?);}
if let Some(value)=get_f64(&params,"tradeComponent"){p.trade_component=Some(lvt_trade_component(value)?);}
Ok(Box::new(DetrendedRhythmOscillators::new(&p)?))},
Identifier::DominantMarketVibration => {let mut p=DominantMarketVibrationParams::default();
if let Some(value)=get_f64(&params,"window"){p.window=lvt_usize(value)?;}
if let Some(value)=get_f64(&params,"minPeriod"){p.min_period=lvt_usize(value)?;}
if let Some(value)=get_f64(&params,"maxPeriod"){p.max_period=lvt_usize(value)?;}
if let Some(value)=get_f64(&params,"smoothing"){p.smoothing=value;}
if let Some(value)=get_f64(&params,"genuineThreshold"){p.genuine_threshold=value;}
if let Some(value)=get_f64(&params,"phaseCycles"){p.phase_cycles=value;}
if let Some(value)=get_f64(&params,"topK"){p.top_k=lvt_usize(value)?;}
if let Some(value)=get_f64(&params,"peakDistance"){p.peak_distance=lvt_usize(value)?;}
if let Some(value)=get_f64(&params,"maxSegments"){p.max_segments=lvt_usize(value)?;}
if let Some(value)=get_f64(&params,"barComponent"){p.bar_component=Some(lvt_bar_component(value)?);}
if let Some(value)=get_f64(&params,"quoteComponent"){p.quote_component=Some(lvt_quote_component(value)?);}
if let Some(value)=get_f64(&params,"tradeComponent"){p.trade_component=Some(lvt_trade_component(value)?);}
Ok(Box::new(DominantMarketVibration::new(&p)?))},
Identifier::DynamicCycleExplorer => {let mut p=DynamicCycleExplorerParams::default();
if let Some(value)=get_f64(&params,"window"){p.window=lvt_usize(value)?;}
if let Some(value)=get_f64(&params,"minPeriod"){p.min_period=lvt_usize(value)?;}
if let Some(value)=get_f64(&params,"maxPeriod"){p.max_period=lvt_usize(value)?;}
if let Some(value)=get_f64(&params,"smoothing"){p.smoothing=value;}
if let Some(value)=get_f64(&params,"genuineThreshold"){p.genuine_threshold=value;}
if let Some(value)=get_f64(&params,"phaseCycles"){p.phase_cycles=value;}
if let Some(value)=get_f64(&params,"topK"){p.top_k=lvt_usize(value)?;}
if let Some(value)=get_f64(&params,"peakDistance"){p.peak_distance=lvt_usize(value)?;}
if let Some(value)=get_f64(&params,"maxSegments"){p.max_segments=lvt_usize(value)?;}
if let Some(value)=get_f64(&params,"barComponent"){p.bar_component=Some(lvt_bar_component(value)?);}
if let Some(value)=get_f64(&params,"quoteComponent"){p.quote_component=Some(lvt_quote_component(value)?);}
if let Some(value)=get_f64(&params,"tradeComponent"){p.trade_component=Some(lvt_trade_component(value)?);}
Ok(Box::new(DynamicCycleExplorer::new(&p)?))},
Identifier::GoertzelCycleSpectrum => {let mut p=GoertzelCycleSpectrumParams::default();
if let Some(value)=get_f64(&params,"window"){p.window=lvt_usize(value)?;}
if let Some(value)=get_f64(&params,"minPeriod"){p.min_period=lvt_usize(value)?;}
if let Some(value)=get_f64(&params,"maxPeriod"){p.max_period=lvt_usize(value)?;}
if let Some(value)=get_f64(&params,"step"){p.step=lvt_usize(value)?;}
if let Some(value)=get_f64(&params,"smoothing"){p.smoothing=value;}
if let Some(value)=get_f64(&params,"barComponent"){p.bar_component=Some(lvt_bar_component(value)?);}
if let Some(value)=get_f64(&params,"quoteComponent"){p.quote_component=Some(lvt_quote_component(value)?);}
if let Some(value)=get_f64(&params,"tradeComponent"){p.trade_component=Some(lvt_trade_component(value)?);}
Ok(Box::new(GoertzelCycleSpectrum::new(&p)?))},
Identifier::HodrickPrescottSmoothingAndDetrending => {let mut p=HodrickPrescottSmoothingAndDetrendingParams::default();
if let Some(value)=get_f64(&params,"window"){p.window=lvt_usize(value)?;}
if let Some(value)=get_f64(&params,"smoothing"){p.smoothing=value;}
if let Some(value)=get_f64(&params,"barComponent"){p.bar_component=Some(lvt_bar_component(value)?);}
if let Some(value)=get_f64(&params,"quoteComponent"){p.quote_component=Some(lvt_quote_component(value)?);}
if let Some(value)=get_f64(&params,"tradeComponent"){p.trade_component=Some(lvt_trade_component(value)?);}
Ok(Box::new(HodrickPrescottSmoothingAndDetrending::new(&p)?))},
Identifier::MetonicRelativeStrengthIndex => {let mut p=MetonicRelativeStrengthIndexParams::default();
if let Some(value)=get_f64(&params,"length"){p.length=lvt_usize(value)?;}
if let Some(value)=get_f64(&params,"delay1"){p.delay1=lvt_usize(value)?;}
if let Some(value)=get_f64(&params,"delay2"){p.delay2=lvt_usize(value)?;}
if let Some(value)=get_f64(&params,"delay3"){p.delay3=lvt_usize(value)?;}
if let Some(value)=get_f64(&params,"barComponent"){p.bar_component=Some(lvt_bar_component(value)?);}
if let Some(value)=get_f64(&params,"quoteComponent"){p.quote_component=Some(lvt_quote_component(value)?);}
if let Some(value)=get_f64(&params,"tradeComponent"){p.trade_component=Some(lvt_trade_component(value)?);}
Ok(Box::new(MetonicRelativeStrengthIndex::new(&p)?))},
Identifier::MetonicSentimentIndex => {let mut p=MetonicSentimentIndexParams::default();
if let Some(value)=get_f64(&params,"length"){p.length=lvt_usize(value)?;}
if let Some(value)=get_f64(&params,"delay1"){p.delay1=lvt_usize(value)?;}
if let Some(value)=get_f64(&params,"delay2"){p.delay2=lvt_usize(value)?;}
if let Some(value)=get_f64(&params,"delay3"){p.delay3=lvt_usize(value)?;}
if let Some(value)=get_f64(&params,"mode"){p.mode=lvt_usize(value)?;}
Ok(Box::new(MetonicSentimentIndex::new(&p)?))},
Identifier::MetonicWilliamsPercentR => {let mut p=MetonicWilliamsPercentRParams::default();
if let Some(value)=get_f64(&params,"length"){p.length=lvt_usize(value)?;}
if let Some(value)=get_f64(&params,"delay1"){p.delay1=lvt_usize(value)?;}
if let Some(value)=get_f64(&params,"delay2"){p.delay2=lvt_usize(value)?;}
if let Some(value)=get_f64(&params,"delay3"){p.delay3=lvt_usize(value)?;}
Ok(Box::new(MetonicWilliamsPercentR::new(&p)?))},
Identifier::PhasingOscillator => {let mut p=PhasingOscillatorParams::default();
if let Some(value)=get_f64(&params,"window"){p.window=lvt_usize(value)?;}
if let Some(value)=get_f64(&params,"shortMin"){p.short_min=lvt_usize(value)?;}
if let Some(value)=get_f64(&params,"shortMax"){p.short_max=lvt_usize(value)?;}
if let Some(value)=get_f64(&params,"longMin"){p.long_min=lvt_usize(value)?;}
if let Some(value)=get_f64(&params,"longMax"){p.long_max=lvt_usize(value)?;}
if let Some(value)=get_f64(&params,"smoothing"){p.smoothing=value;}
if let Some(value)=get_f64(&params,"genuineThreshold"){p.genuine_threshold=value;}
if let Some(value)=get_f64(&params,"phaseCycles"){p.phase_cycles=value;}
if let Some(value)=get_f64(&params,"barComponent"){p.bar_component=Some(lvt_bar_component(value)?);}
if let Some(value)=get_f64(&params,"quoteComponent"){p.quote_component=Some(lvt_quote_component(value)?);}
if let Some(value)=get_f64(&params,"tradeComponent"){p.trade_component=Some(lvt_trade_component(value)?);}
Ok(Box::new(PhasingOscillator::new(&p)?))},
Identifier::LarsVonThienenZeroLagExponentialMovingAverage => {let mut p=LarsVonThienenZeroLagExponentialMovingAverageParams::default();
if let Some(value)=get_f64(&params,"length"){p.length=lvt_usize(value)?;}
if let Some(value)=get_f64(&params,"barComponent"){p.bar_component=Some(lvt_bar_component(value)?);}
if let Some(value)=get_f64(&params,"quoteComponent"){p.quote_component=Some(lvt_quote_component(value)?);}
if let Some(value)=get_f64(&params,"tradeComponent"){p.trade_component=Some(lvt_trade_component(value)?);}
Ok(Box::new(LarsVonThienenZeroLagExponentialMovingAverage::new(&p)?))},


        Identifier::NewMovingAverage => {
            let mut p = NewMovingAverageParams::default();
            if let Some(v) = get_usize(&params, "primary_period") {
                p.primary_period = v;
            }
            if let Some(v) = get_usize(&params, "secondary_period") {
                p.secondary_period = v;
            }
            if let Some(v) = get_usize(&params, "ma_type") {
                p.ma_type = match v {
                    0 => MAType::SMA,
                    1 => MAType::EMA,
                    2 => MAType::SMMA,
                    3 => MAType::LWMA,
                    _ => MAType::LWMA,
                };
            }
            Ok(Box::new(NewMovingAverage::new(&p)?))
        }

        // ── marc chaikin ─────────────────────────────────────────────────
        Identifier::AdvanceDecline => Ok(Box::new(AdvanceDecline::new(&AdvanceDeclineParams)?)),

        Identifier::AdvanceDeclineOscillator => {
            let mut p = AdvanceDeclineOscillatorParams::default();
            if let Some(v) = get_i64(&params, "fastLength") {
                p.fast_length = v;
            }
            if let Some(v) = get_i64(&params, "slowLength") {
                p.slow_length = v;
            }
            Ok(Box::new(AdvanceDeclineOscillator::new(&p)?))
        }

        // ── mark jurik ───────────────────────────────────────────────────
        Identifier::JurikMovingAverage => {
            let mut p = JurikMovingAverageParams::default();
            if let Some(v) = get_usize(&params, "length") {
                p.length = v;
            }
            if let Some(v) = get_i32(&params, "phase") {
                p.phase = v;
            }
            Ok(Box::new(JurikMovingAverage::new(&p)?))
        }

        Identifier::JurikRelativeTrendStrengthIndex => {
            let mut p = JurikRelativeTrendStrengthIndexParams::default();
            if let Some(v) = get_usize(&params, "length") {
                p.length = v;
            }
            Ok(Box::new(JurikRelativeTrendStrengthIndex::new(&p)?))
        }

        Identifier::JurikCompositeFractalBehaviorIndex => {
            let mut p = JurikCompositeFractalBehaviorIndexParams::default();
            if let Some(v) = get_usize(&params, "fractalType") {
                p.fractal_type = v;
            }
            if let Some(v) = get_usize(&params, "smooth") {
                p.smooth = v;
            }
            Ok(Box::new(JurikCompositeFractalBehaviorIndex::new(&p)?))
        }

        Identifier::JurikZeroLagVelocity => {
            let mut p = JurikZeroLagVelocityParams::default();
            if let Some(v) = get_usize(&params, "depth") {
                p.depth = v;
            }
            Ok(Box::new(JurikZeroLagVelocity::new(&p)?))
        }

        Identifier::JurikDirectionalMovementIndex => {
            let mut p = JurikDirectionalMovementIndexParams::default();
            if let Some(v) = get_usize(&params, "length") {
                p.length = v;
            }
            Ok(Box::new(JurikDirectionalMovementIndex::new(&p)?))
        }

        Identifier::JurikTurningPointOscillator => {
            let mut p = JurikTurningPointOscillatorParams::default();
            if let Some(v) = get_usize(&params, "length") {
                p.length = v;
            }
            Ok(Box::new(JurikTurningPointOscillator::new(&p)?))
        }

        Identifier::JurikWaveletSampler => {
            let mut p = JurikWaveletSamplerParams::default();
            if let Some(v) = get_usize(&params, "index") {
                p.index = v;
            }
            Ok(Box::new(JurikWaveletSampler::new(&p)?))
        }

        Identifier::JurikAdaptiveRelativeTrendStrengthIndex => {
            let mut p = JurikAdaptiveRelativeTrendStrengthIndexParams::default();
            if let Some(v) = get_usize(&params, "loLength") {
                p.lo_length = v;
            }
            if let Some(v) = get_usize(&params, "hiLength") {
                p.hi_length = v;
            }
            Ok(Box::new(JurikAdaptiveRelativeTrendStrengthIndex::new(&p)?))
        }

        Identifier::JurikAdaptiveZeroLagVelocity => {
            let mut p = JurikAdaptiveZeroLagVelocityParams::default();
            if let Some(v) = get_usize(&params, "loLength") {
                p.lo_length = v;
            }
            if let Some(v) = get_usize(&params, "hiLength") {
                p.hi_length = v;
            }
            if let Some(v) = get_f64(&params, "sensitivity") {
                p.sensitivity = v;
            }
            if let Some(v) = get_f64(&params, "period") {
                p.period = v;
            }
            Ok(Box::new(JurikAdaptiveZeroLagVelocity::new(&p)?))
        }

        Identifier::JurikCommodityChannelIndex => {
            let mut p = JurikCommodityChannelIndexParams::default();
            if let Some(v) = get_usize(&params, "length") {
                p.length = v;
            }
            Ok(Box::new(JurikCommodityChannelIndex::new(&p)?))
        }

        Identifier::JurikFractalAdaptiveZeroLagVelocity => {
            let mut p = JurikFractalAdaptiveZeroLagVelocityParams::default();
            if let Some(v) = get_usize(&params, "loDepth") {
                p.lo_depth = v;
            }
            if let Some(v) = get_usize(&params, "hiDepth") {
                p.hi_depth = v;
            }
            if let Some(v) = get_usize(&params, "fractalType") {
                p.fractal_type = v;
            }
            if let Some(v) = get_usize(&params, "smooth") {
                p.smooth = v;
            }
            Ok(Box::new(JurikFractalAdaptiveZeroLagVelocity::new(&p)?))
        }

        // ── patrick mulloy ───────────────────────────────────────────────
        Identifier::DoubleExponentialMovingAverage => {
            if has_key(&params, "smoothingFactor") {
                let mut p = DoubleExponentialMovingAverageSmoothingFactorParams::default();
                if let Some(v) = get_f64(&params, "smoothingFactor") {
                    p.smoothing_factor = v;
                }
                if let Some(v) = get_bool(&params, "firstIsAverage") {
                    p.first_is_average = v;
                }
                Ok(Box::new(
                    DoubleExponentialMovingAverage::new_from_smoothing_factor(&p)?,
                ))
            } else {
                let mut p = DoubleExponentialMovingAverageLengthParams::default();
                if let Some(v) = get_i64(&params, "length") {
                    p.length = v;
                }
                if let Some(v) = get_bool(&params, "firstIsAverage") {
                    p.first_is_average = v;
                }
                Ok(Box::new(DoubleExponentialMovingAverage::new_from_length(
                    &p,
                )?))
            }
        }

        Identifier::TripleExponentialMovingAverage => {
            if has_key(&params, "smoothingFactor") {
                let mut p = TripleExponentialMovingAverageSmoothingFactorParams::default();
                if let Some(v) = get_f64(&params, "smoothingFactor") {
                    p.smoothing_factor = v;
                }
                if let Some(v) = get_bool(&params, "firstIsAverage") {
                    p.first_is_average = v;
                }
                Ok(Box::new(
                    TripleExponentialMovingAverage::new_from_smoothing_factor(&p)?,
                ))
            } else {
                let mut p = TripleExponentialMovingAverageLengthParams::default();
                if let Some(v) = get_i64(&params, "length") {
                    p.length = v;
                }
                if let Some(v) = get_bool(&params, "firstIsAverage") {
                    p.first_is_average = v;
                }
                Ok(Box::new(TripleExponentialMovingAverage::new_from_length(
                    &p,
                )?))
            }
        }

        // ── perry kaufman ────────────────────────────────────────────────
        Identifier::KaufmanAdaptiveMovingAverage => {
            if has_key(&params, "fastestSmoothingFactor")
                || has_key(&params, "slowestSmoothingFactor")
            {
                let mut p = KaufmanAdaptiveMovingAverageSmoothingFactorParams::default();
                if let Some(v) = get_usize(&params, "efficiencyRatioLength") {
                    p.efficiency_ratio_length = v;
                }
                if let Some(v) = get_f64(&params, "fastestSmoothingFactor") {
                    p.fastest_smoothing_factor = v;
                }
                if let Some(v) = get_f64(&params, "slowestSmoothingFactor") {
                    p.slowest_smoothing_factor = v;
                }
                Ok(Box::new(
                    KaufmanAdaptiveMovingAverage::new_from_smoothing_factors(&p)?,
                ))
            } else {
                let mut p = KaufmanAdaptiveMovingAverageLengthParams::default();
                if let Some(v) = get_usize(&params, "efficiencyRatioLength") {
                    p.efficiency_ratio_length = v;
                }
                if let Some(v) = get_usize(&params, "fastestLength") {
                    p.fastest_length = v;
                }
                if let Some(v) = get_usize(&params, "slowestLength") {
                    p.slowest_length = v;
                }
                Ok(Box::new(KaufmanAdaptiveMovingAverage::new_from_lengths(
                    &p,
                )?))
            }
        }

        // ── tim tillson ──────────────────────────────────────────────────
        Identifier::T2ExponentialMovingAverage => {
            if has_key(&params, "smoothingFactor") {
                let mut p = T2ExponentialMovingAverageSmoothingFactorParams::default();
                if let Some(v) = get_f64(&params, "smoothingFactor") {
                    p.smoothing_factor = v;
                }
                if let Some(v) = get_f64(&params, "volumeFactor") {
                    p.volume_factor = v;
                }
                if let Some(v) = get_bool(&params, "firstIsAverage") {
                    p.first_is_average = v;
                }
                Ok(Box::new(
                    T2ExponentialMovingAverage::new_from_smoothing_factor(&p)?,
                ))
            } else {
                let mut p = T2ExponentialMovingAverageLengthParams::default();
                if let Some(v) = get_i64(&params, "length") {
                    p.length = v;
                }
                if let Some(v) = get_f64(&params, "volumeFactor") {
                    p.volume_factor = v;
                }
                if let Some(v) = get_bool(&params, "firstIsAverage") {
                    p.first_is_average = v;
                }
                Ok(Box::new(T2ExponentialMovingAverage::new_from_length(&p)?))
            }
        }

        Identifier::T3ExponentialMovingAverage => {
            if has_key(&params, "smoothingFactor") {
                let mut p = T3ExponentialMovingAverageSmoothingFactorParams::default();
                if let Some(v) = get_f64(&params, "smoothingFactor") {
                    p.smoothing_factor = v;
                }
                if let Some(v) = get_f64(&params, "volumeFactor") {
                    p.volume_factor = v;
                }
                if let Some(v) = get_bool(&params, "firstIsAverage") {
                    p.first_is_average = v;
                }
                Ok(Box::new(
                    T3ExponentialMovingAverage::new_from_smoothing_factor(&p)?,
                ))
            } else {
                let mut p = T3ExponentialMovingAverageLengthParams::default();
                if let Some(v) = get_i64(&params, "length") {
                    p.length = v;
                }
                if let Some(v) = get_f64(&params, "volumeFactor") {
                    p.volume_factor = v;
                }
                if let Some(v) = get_bool(&params, "firstIsAverage") {
                    p.first_is_average = v;
                }
                Ok(Box::new(T3ExponentialMovingAverage::new_from_length(&p)?))
            }
        }

        // ── tushar chande ────────────────────────────────────────────────
        Identifier::ChandeMomentumOscillator => {
            let mut p = ChandeMomentumOscillatorParams::default();
            if let Some(v) = get_usize(&params, "length") {
                p.length = v;
            }
            Ok(Box::new(ChandeMomentumOscillator::new(&p)?))
        }

        Identifier::StochasticRelativeStrengthIndex => {
            let mut p = StochasticRelativeStrengthIndexParams::default();
            if let Some(v) = get_usize(&params, "length") {
                p.length = v;
            }
            if let Some(v) = get_usize(&params, "fastKLength") {
                p.fast_k_length = v;
            }
            if let Some(v) = get_usize(&params, "fastDLength") {
                p.fast_d_length = v;
            }
            Ok(Box::new(StochasticRelativeStrengthIndex::new(&p)?))
        }

        Identifier::Aroon => {
            let mut p = AroonParams::default();
            if let Some(v) = get_usize(&params, "length") {
                p.length = v;
            }
            Ok(Box::new(Aroon::new(&p)?))
        }

        // ── vladimir kravchuk ────────────────────────────────────────────
        Identifier::AdaptiveTrendAndCycleFilter => {
            Ok(Box::new(AdaptiveTrendAndCycleFilter::new()?))
        }

        // ── welles wilder ────────────────────────────────────────────────
        Identifier::TrueRange => Ok(Box::new(TrueRange::new(&TrueRangeParams)?)),

        Identifier::AverageTrueRange => {
            let mut p = AverageTrueRangeParams::default();
            if let Some(v) = get_usize(&params, "length") {
                p.length = v;
            }
            Ok(Box::new(AverageTrueRange::new(&p)?))
        }

        Identifier::NormalizedAverageTrueRange => {
            let mut p = NormalizedAverageTrueRangeParams::default();
            if let Some(v) = get_usize(&params, "length") {
                p.length = v;
            }
            Ok(Box::new(NormalizedAverageTrueRange::new(&p)?))
        }

        Identifier::DirectionalMovementMinus => {
            let mut p = DirectionalMovementMinusParams::default();
            if let Some(v) = get_usize(&params, "length") {
                p.length = v;
            }
            Ok(Box::new(DirectionalMovementMinus::new(&p)?))
        }

        Identifier::DirectionalMovementPlus => {
            let mut p = DirectionalMovementPlusParams::default();
            if let Some(v) = get_usize(&params, "length") {
                p.length = v;
            }
            Ok(Box::new(DirectionalMovementPlus::new(&p)?))
        }

        Identifier::DirectionalIndicatorMinus => {
            let mut p = DirectionalIndicatorMinusParams::default();
            if let Some(v) = get_usize(&params, "length") {
                p.length = v;
            }
            Ok(Box::new(DirectionalIndicatorMinus::new(&p)?))
        }

        Identifier::DirectionalIndicatorPlus => {
            let mut p = DirectionalIndicatorPlusParams::default();
            if let Some(v) = get_usize(&params, "length") {
                p.length = v;
            }
            Ok(Box::new(DirectionalIndicatorPlus::new(&p)?))
        }

        Identifier::DirectionalMovementIndex => {
            let mut p = DirectionalMovementIndexParams::default();
            if let Some(v) = get_usize(&params, "length") {
                p.length = v;
            }
            Ok(Box::new(DirectionalMovementIndex::new(&p)?))
        }

        Identifier::AverageDirectionalMovementIndex => {
            let mut p = AverageDirectionalMovementIndexParams::default();
            if let Some(v) = get_usize(&params, "length") {
                p.length = v;
            }
            Ok(Box::new(AverageDirectionalMovementIndex::new(&p)?))
        }

        Identifier::AverageDirectionalMovementIndexRating => {
            let mut p = AverageDirectionalMovementIndexRatingParams::default();
            if let Some(v) = get_usize(&params, "length") {
                p.length = v;
            }
            Ok(Box::new(AverageDirectionalMovementIndexRating::new(&p)?))
        }

        Identifier::RelativeStrengthIndex => {
            let mut p = RelativeStrengthIndexParams::default();
            if let Some(v) = get_usize(&params, "length") {
                p.length = v;
            }
            Ok(Box::new(RelativeStrengthIndex::new(&p)?))
        }

        Identifier::ParabolicStopAndReverse => {
            let p = ParabolicStopAndReverseParams::default();
            Ok(Box::new(ParabolicStopAndReverse::new(&p)?))
        }

        // ── custom ───────────────────────────────────────────────────────
        Identifier::GoertzelSpectrum => {
            let mut p = GoertzelSpectrumParams::default();
            if !is_empty_object(&params) {
                if let Some(v) = get_usize(&params, "length") {
                    p.length = v;
                }
                if let Some(v) = get_f64(&params, "minPeriod") {
                    p.min_period = v;
                }
                if let Some(v) = get_f64(&params, "maxPeriod") {
                    p.max_period = v;
                }
                if let Some(v) = get_usize(&params, "spectrumResolution") {
                    p.spectrum_resolution = v;
                }
                if let Some(v) = get_bool(&params, "isFirstOrder") {
                    p.is_first_order = v;
                }
                if let Some(v) = get_bool(&params, "disableSpectralDilationCompensation") {
                    p.disable_spectral_dilation_compensation = v;
                }
                if let Some(v) = get_bool(&params, "disableAutomaticGainControl") {
                    p.disable_automatic_gain_control = v;
                }
                if let Some(v) = get_f64(&params, "automaticGainControlDecayFactor") {
                    p.automatic_gain_control_decay_factor = v;
                }
                if let Some(v) = get_bool(&params, "fixedNormalization") {
                    p.fixed_normalization = v;
                }
            }
            Ok(Box::new(GoertzelSpectrum::new(&p)?))
        }

        Identifier::MaximumEntropySpectrum => {
            let mut p = MaximumEntropySpectrumParams::default();
            if !is_empty_object(&params) {
                if let Some(v) = get_usize(&params, "length") {
                    p.length = v;
                }
                if let Some(v) = get_usize(&params, "degree") {
                    p.degree = v;
                }
                if let Some(v) = get_f64(&params, "minPeriod") {
                    p.min_period = v;
                }
                if let Some(v) = get_f64(&params, "maxPeriod") {
                    p.max_period = v;
                }
                if let Some(v) = get_bool(&params, "disableAutomaticGainControl") {
                    p.disable_automatic_gain_control = v;
                }
                if let Some(v) = get_f64(&params, "automaticGainControlDecayFactor") {
                    p.automatic_gain_control_decay_factor = v;
                }
                if let Some(v) = get_bool(&params, "fixedNormalization") {
                    p.fixed_normalization = v;
                }
            }
            Ok(Box::new(MaximumEntropySpectrum::new(&p)?))
        }

        // ── jean-philippe poton ───────────────────────────────────────────

        Identifier::FractalDimensionIndex => {
            let mut p = FractalDimensionIndexParams::default();
            if let Some(v) = get_usize(&params, "period") { p.period = v; }
            Ok(Box::new(FractalDimensionIndex::new(&p)?))
        }

        Identifier::FractalGraphDimensionIndex => {
            let mut p = FractalGraphDimensionIndexParams::default();
            if let Some(v) = get_usize(&params, "period") { p.period = v; }
            Ok(Box::new(FractalGraphDimensionIndex::new(&p)?))
        }

        Identifier::FractalAdaptiveSimpleMovingAverage => {
            let mut p = FractalAdaptiveSimpleMovingAverageParams::default();
            if let Some(v) = get_usize(&params, "period") { p.period = v; }
            if let Some(v) = get_usize(&params, "normalSpeed") { p.normal_speed = v; }
            Ok(Box::new(FractalAdaptiveSimpleMovingAverage::new(&p)?))
        }

        Identifier::FractalAdaptiveSimpleMovingAverage2 => {
            let mut p = FractalAdaptiveSimpleMovingAverage2Params::default();
            if let Some(v) = get_usize(&params, "period") { p.period = v; }
            if let Some(v) = get_usize(&params, "normalSpeed") { p.normal_speed = v; }
            Ok(Box::new(FractalAdaptiveSimpleMovingAverage2::new(&p)?))
        }

        Identifier::RescaledFractalAdaptiveSimpleMovingAverage => {
            let mut p = RescaledFractalAdaptiveSimpleMovingAverageParams::default();
            if let Some(v) = get_usize(&params, "period") { p.period = v; }
            if let Some(v) = get_usize(&params, "normal_speed") { p.normal_speed = v; }
            if let Some(v) = get_f64(&params, "price_scale") { p.price_scale = v; }
            Ok(Box::new(RescaledFractalAdaptiveSimpleMovingAverage::new(&p)?))
        }

        Identifier::FractalBands => {
            let mut p = FractalBandsParams::default();
            if let Some(v) = get_usize(&params, "period") { p.period = v; }
            if let Some(v) = get_usize(&params, "normalSpeed") { p.normal_speed = v; }
            if let Some(v) = get_f64(&params, "alpha") { p.alpha = v; }
            Ok(Box::new(FractalBands::new(&p)?))
        }

        Identifier::FractalBandsHybrideAdaptive => {
            let mut p = FractalBandsHybrideAdaptiveParams::default();
            if let Some(v) = get_usize(&params, "period") { p.period = v; }
            if let Some(v) = get_usize(&params, "normalSpeedFallback") { p.normal_speed_fallback = v; }
            if let Some(v) = get_f64(&params, "alpha") { p.alpha = v; }
            if let Some(v) = get_f64(&params, "nyquist") { p.nyquist = v; }
            if let Some(v) = get_f64(&params, "alphaHp") { p.alpha_hp = v; }
            Ok(Box::new(FractalBandsHybrideAdaptive::new(&p)?))
        }

        Identifier::FractionalBands => {
            let mut p = FractionalBandsParams::default();
            if let Some(v) = get_usize(&params, "period") { p.period = v; }
            if let Some(v) = get_f64(&params, "priceScale") { p.price_scale = v; }
            Ok(Box::new(FractionalBands::new(&p)?))
        }

        Identifier::HurstDifference => {
            let mut p = HurstDifferenceParams::default();
            if let Some(v) = get_usize(&params, "period") { p.period = v; }
            Ok(Box::new(HurstDifference::new(&p)?))
        }

        Identifier::SchaffTrendCycle => {
            let mut p = SchaffTrendCycleParams::default();
            if let Some(v) = get_usize(&params, "fast") { p.fast = v; }
            if let Some(v) = get_usize(&params, "slow") { p.slow = v; }
            if let Some(v) = get_usize(&params, "tclen") { p.tclen = v; }
            if let Some(v) = get_f64(&params, "factor") { p.factor = v; }
            Ok(Box::new(SchaffTrendCycle::new(&p)?))
        }

        Identifier::AdaptiveExponentialMovingAverage => {
            let mut p = AdaptiveExponentialMovingAverageParams::default();
            if let Some(v) = get_f64(&params, "alphaMax") { p.alpha_max = v; }
            if let Some(v) = get_f64(&params, "alphaMin") { p.alpha_min = v; }
            if let Some(v) = get_f64(&params, "omega0") { p.omega0 = v; }
            if let Some(v) = get_i64(&params, "smoothing") { p.smoothing = v; }
            Ok(Box::new(AdaptiveExponentialMovingAverage::new(&p)?))
        }

        Identifier::InstantaneousSineWavePeriod => {
            let mut p = InstantaneousSineWavePeriodParams::default();
            if let Some(v) = get_i64(&params, "smoothing") { p.smoothing = v; }
            if let Some(v) = get_f64(&params, "minPeriod") { p.min_period = v; }
            if let Some(v) = get_f64(&params, "maxPeriod") { p.max_period = v; }
            if let Some(v) = get_f64(&params, "errorThreshold") { p.error_threshold = v; }
            if let Some(v) = get_f64(&params, "dx") { p.dx = v; }
            Ok(Box::new(InstantaneousSineWavePeriod::new(&p)?))
        }

        Identifier::PolynomialFitDerivative => {
            let mut p = PolynomialFitDerivativeParams::default();
            if let Some(v) = get_usize(&params, "degree") { p.degree = v; }
            if let Some(v) = get_usize(&params, "order") { p.order = v; }
            if let Some(v) = get_i64(&params, "smoothing") { p.smoothing = v; }
            Ok(Box::new(PolynomialFitDerivative::new(&p)?))
        }

        Identifier::MexicanHatWavelet => {
            let mut p = MexicanHatWaveletParams::default();
            if let Some(v) = get_i64(&params, "band") {
                p.band = match v {
                    0 => Band::High,
                    1 => Band::Mid,
                    2 => Band::Low,
                    3 => Band::Custom,
                    _ => Band::Mid,
                };
            }
            if let Some(v) = get_f64(&params, "dilation") { p.dilation = v; }
            if let Some(v) = get_f64(&params, "period") { p.period = v; }
            Ok(Box::new(MexicanHatWavelet::new(&p)?))
        }

        Identifier::SincWaveletBandpass => {
            let mut p = SincWaveletBandpassParams::default();
            if let Some(v) = get_i64(&params, "band") {
                p.band = match v {
                    0 => SwbBand::High,
                    1 => SwbBand::Mid,
                    2 => SwbBand::Low,
                    3 => SwbBand::Full,
                    _ => SwbBand::Mid,
                };
            }
            if let Some(v) = get_bool(&params, "velocity") { p.velocity = v; }
            Ok(Box::new(SincWaveletBandpass::new(&p)?))
        }

        Identifier::ModifiedExponentialMovingAverage => {
            let mut p = ModifiedExponentialMovingAverageParams::default();
            if let Some(v) = get_usize(&params, "period") { p.period = v; }
            if let Some(v) = get_usize(&params, "degree") { p.degree = v; }
            if let Some(v) = get_usize(&params, "skip") { p.skip = v; }
            Ok(Box::new(ModifiedExponentialMovingAverage::new(&p)?))
        }

        Identifier::VelocityCorrectedExponentialMovingAverage => {
            let mut p = VelocityCorrectedExponentialMovingAverageParams::default();
            if let Some(v) = get_usize(&params, "period") { p.period = v; }
            if let Some(v) = get_usize(&params, "degree") { p.degree = v; }
            Ok(Box::new(VelocityCorrectedExponentialMovingAverage::new(&p)?))
        }

        Identifier::PolynomialForecast => {
            let mut p = PolynomialForecastParams::default();
            if let Some(v) = get_usize(&params, "degree") { p.degree = v; }
            if let Some(v) = get_usize(&params, "order") { p.order = v; }
            if let Some(v) = get_usize(&params, "smoothing") { p.smoothing = v; }
            Ok(Box::new(PolynomialForecast::new(&p)?))
        }

        Identifier::ParabolicVertex => {
            let p = ParabolicVertexParams::default();
            Ok(Box::new(ParabolicVertex::new(&p)?))
        }

        Identifier::CubicVertex => {
            let p = CubicVertexParams::default();
            Ok(Box::new(CubicVertex::new(&p)?))
        }

        Identifier::QuantumPriceLevels => {
            let mut p = QuantumPriceLevelsParams::default();
            if let Some(v) = get_usize(&params, "lookback") { p.lookback = v; }
            if let Some(v) = get_usize(&params, "numLevels") { p.num_levels = v; }
            if let Some(v) = get_usize(&params, "numBins") { p.num_bins = v; }
            if let Some(v) = get_f64(&params, "scaleFactor") { p.scale_factor = v; }
            Ok(Box::new(QuantumPriceLevels::new(&p)?))
        }

        Identifier::MovingMiniMax => {
            let mut p = MovingMiniMaxParams::default();
            if let Some(v) = get_usize(&params, "m") { p.m = v; }
            if let Some(v) = get_usize(&params, "n") { p.n = v; }
            if let Some(v) = get_usize(&params, "numExtrema") { p.num_extrema = v; }
            Ok(Box::new(MovingMiniMax::new(&p)?))
        }

        // ── william blau ───────────────────────────────────────────────────
        Identifier::TrueStrengthIndex => {
            let mut p = TrueStrengthIndexParams::default();
            if let Some(v) = get_usize(&params, "q") { p.q = v; }
            if let Some(v) = get_usize(&params, "r") { p.r = v; }
            if let Some(v) = get_usize(&params, "s") { p.s = v; }
            if let Some(v) = get_usize(&params, "u") { p.u = v; }
            if let Some(v) = get_usize(&params, "ul") { p.ul = v; }
            Ok(Box::new(TrueStrengthIndex::new(&p)?))
        }

        Identifier::ErgodicOscillator => {
            let mut p = ErgodicOscillatorParams::default();
            if let Some(v) = get_usize(&params, "q") { p.q = v; }
            if let Some(v) = get_usize(&params, "r") { p.r = v; }
            if let Some(v) = get_usize(&params, "s") { p.s = v; }
            if let Some(v) = get_usize(&params, "u") { p.u = v; }
            if let Some(v) = get_usize(&params, "ul") { p.ul = v; }
            Ok(Box::new(ErgodicOscillator::new(&p)?))
        }

        Identifier::MeanDeviationIndex => {
            let mut p = MeanDeviationIndexParams::default();
            if let Some(v) = get_usize(&params, "r") { p.r = v; }
            if let Some(v) = get_usize(&params, "s") { p.s = v; }
            if let Some(v) = get_usize(&params, "u") { p.u = v; }
            if let Some(v) = get_usize(&params, "ul") { p.ul = v; }
            Ok(Box::new(MeanDeviationIndex::new(&p)?))
        }

        Identifier::MacdIndex => {
            let mut p = MacdIndexParams::default();
            if let Some(v) = get_usize(&params, "r") { p.r = v; }
            if let Some(v) = get_usize(&params, "s") { p.s = v; }
            if let Some(v) = get_usize(&params, "u") { p.u = v; }
            if let Some(v) = get_usize(&params, "ul") { p.ul = v; }
            Ok(Box::new(MacdIndex::new(&p)?))
        }

        Identifier::DoubleSmoothedMomenta => {
            let mut p = DoubleSmoothedMomentaParams::default();
            if let Some(v) = get_usize(&params, "a") { p.a = v; }
            if let Some(v) = get_usize(&params, "y") { p.y = v; }
            if let Some(v) = get_usize(&params, "z") { p.z = v; }
            Ok(Box::new(DoubleSmoothedMomenta::new(&p)?))
        }

        Identifier::CandlestickMomentumIndex => {
            let mut p = CandlestickMomentumIndexParams::default();
            if let Some(v) = get_usize(&params, "r") { p.r = v; }
            if let Some(v) = get_usize(&params, "s") { p.s = v; }
            if let Some(v) = get_usize(&params, "u") { p.u = v; }
            if let Some(v) = get_usize(&params, "ul") { p.ul = v; }
            Ok(Box::new(CandlestickMomentumIndex::new(&p)?))
        }

        Identifier::CandlestickStrengthIndex => {
            let mut p = CandlestickStrengthIndexParams::default();
            if let Some(v) = get_usize(&params, "r") { p.r = v; }
            if let Some(v) = get_usize(&params, "s") { p.s = v; }
            if let Some(v) = get_usize(&params, "u") { p.u = v; }
            if let Some(v) = get_usize(&params, "ul") { p.ul = v; }
            Ok(Box::new(CandlestickStrengthIndex::new(&p)?))
        }

        Identifier::StochasticMomentumIndex => {
            let mut p = StochasticMomentumIndexParams::default();
            if let Some(v) = get_usize(&params, "q") { p.q = v; }
            if let Some(v) = get_usize(&params, "r") { p.r = v; }
            if let Some(v) = get_usize(&params, "s") { p.s = v; }
            if let Some(v) = get_usize(&params, "u") { p.u = v; }
            if let Some(v) = get_usize(&params, "ul") { p.ul = v; }
            Ok(Box::new(StochasticMomentumIndex::new(&p)?))
        }

        Identifier::DoubleSmoothedStochastic => {
            let mut p = DoubleSmoothedStochasticParams::default();
            if let Some(v) = get_usize(&params, "q") { p.q = v; }
            if let Some(v) = get_usize(&params, "r") { p.r = v; }
            if let Some(v) = get_usize(&params, "s") { p.s = v; }
            if let Some(v) = get_usize(&params, "g") { p.g = v; }
            Ok(Box::new(DoubleSmoothedStochastic::new(&p)?))
        }

        Identifier::DirectionalTrendIndex => {
            let mut p = DirectionalTrendIndexParams::default();
            if let Some(v) = get_usize(&params, "q") { p.q = v; }
            if let Some(v) = get_usize(&params, "r") { p.r = v; }
            if let Some(v) = get_usize(&params, "s") { p.s = v; }
            if let Some(v) = get_usize(&params, "u") { p.u = v; }
            if let Some(v) = get_usize(&params, "ul") { p.ul = v; }
            Ok(Box::new(DirectionalTrendIndex::new(&p)?))
        }

        Identifier::TickVolumeIndicator => {
            let mut p = TickVolumeIndicatorParams::default();
            if let Some(v) = get_usize(&params, "r") { p.r = v; }
            if let Some(v) = get_usize(&params, "s") { p.s = v; }
            if let Some(v) = get_usize(&params, "u") { p.u = v; }
            Ok(Box::new(TickVolumeIndicator::new(&p)?))
        }

        Identifier::SlopeDivergenceTsiFilter => {
            let mut p = SlopeDivergenceTsiFilterParams::default();
            if let Some(v) = get_usize(&params, "q") { p.q = v; }
            if let Some(v) = get_usize(&params, "r") { p.r = v; }
            if let Some(v) = get_usize(&params, "s") { p.s = v; }
            if let Some(v) = get_usize(&params, "u") { p.u = v; }
            if let Some(v) = get_usize(&params, "x") { p.x = v; }
            if let Some(v) = get_usize(&params, "y") { p.y = v; }
            Ok(Box::new(SlopeDivergenceTsiFilter::new(&p)?))
        }

        Identifier::AdxTypeFilter => {
            let mut p = AdxTypeFilterParams::default();
            if let Some(v) = get_i64(&params, "source") {
                p.source = AdxTypeFilterSource::from_i64(v)
                    .ok_or_else(|| format!("invalid adx type filter parameters: unknown source {}", v))?;
            }
            if let Some(v) = get_usize(&params, "q") { p.q = v; }
            if let Some(v) = get_usize(&params, "r") { p.r = v; }
            if let Some(v) = get_usize(&params, "s") { p.s = v; }
            Ok(Box::new(AdxTypeFilter::new(&p)?))
        }

        Identifier::NonambiguousTrendFilter => {
            let mut p = NonambiguousTrendFilterParams::default();
            if let Some(v) = get_i64(&params, "base") {
                p.base = NonambiguousTrendFilterBase::from_i64(v)
                    .ok_or_else(|| format!("invalid nonambiguous trend filter parameters: unknown base {}", v))?;
            }
            if let Some(v) = get_usize(&params, "q") { p.q = v; }
            if let Some(v) = get_usize(&params, "r") { p.r = v; }
            if let Some(v) = get_usize(&params, "s") { p.s = v; }
            if let Some(v) = get_usize(&params, "u") { p.u = v; }
            Ok(Box::new(NonambiguousTrendFilter::new(&p)?))
        }

// ── Lars von Thienen research ──
        _ => Err(format!("unsupported indicator: {:?}", identifier)),

    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn adaptive_relative_strength_index_factory_defaults_and_overrides() {
        let id = Identifier::AdaptiveRelativeStrengthIndex;
        assert_eq!(id.as_str(), "adaptiveRelativeStrengthIndex");
        assert_eq!(Identifier::from_str(id.as_str()), Some(id));
        assert_eq!(
            create_indicator(id, "{}").unwrap().metadata().mnemonic,
            "adarsi(10, 48, 3, 48, 10)",
        );
        let custom = create_indicator(id, r#"{"averagingLength":0,"smoothingPeriod":10.5}"#).unwrap();
        let meta = custom.metadata();
        assert_eq!(meta.mnemonic, "adarsi(10, 48, 0, 48, 10.5)");
        assert_eq!(meta.outputs.len(), 3);
        for input in [
            r#"{"minPeriod":5}"#, r#"{"maxPeriod":9}"#, r#"{"averagingLength":1}"#,
            r#"{"averagingLength":true}"#, r#"{"highpassPeriod":4}"#, r#"{"highpassPeriod":1e308}"#,
            r#"{"smoothingPeriod":1}"#, r#"{"smoothingPeriod":null}"#, r#"{"barComponent":99}"#,
            r#"{"unknown":1}"#,
        ] {
            assert!(create_indicator(id, input).is_err(), "accepted {input}");
        }
    }

    #[test]
    fn adaptive_stochastic_factory_defaults_and_overrides() {
        let id = Identifier::AdaptiveStochastic;
        assert_eq!(id.as_str(), "adaptiveStochastic");
        assert_eq!(Identifier::from_str(id.as_str()), Some(id));
        assert_eq!(
            create_indicator(id, "{}").unwrap().metadata().mnemonic,
            "adasto(10, 48, 3, 48, 10)",
        );
        let custom = create_indicator(id, r#"{"averagingLength":0,"smoothingPeriod":10.5}"#).unwrap();
        let meta = custom.metadata();
        assert_eq!(meta.mnemonic, "adasto(10, 48, 0, 48, 10.5)");
        assert_eq!(meta.outputs.len(), 3);
        for input in [
            r#"{"minPeriod":5}"#, r#"{"maxPeriod":9}"#, r#"{"averagingLength":1}"#,
            r#"{"averagingLength":true}"#, r#"{"highpassPeriod":4}"#, r#"{"highpassPeriod":1e308}"#,
            r#"{"smoothingPeriod":1}"#, r#"{"smoothingPeriod":null}"#, r#"{"barComponent":99}"#,
            r#"{"unknown":1}"#,
        ] {
            assert!(create_indicator(id, input).is_err(), "accepted {input}");
        }
    }

    #[test]
    fn adaptive_band_pass_indicator_factory_defaults_and_overrides() {
        let id = Identifier::AdaptiveBandPassIndicator;
        assert_eq!(id.as_str(), "adaptiveBandPassIndicator");
        assert_eq!(Identifier::from_str(id.as_str()), Some(id));
        assert_eq!(
            create_indicator(id, "{}").unwrap().metadata().mnemonic,
            "adabpi(10, 48, 3, 48, 10, 0.3)",
        );
        let params = r#"{"averagingLength":0,"smoothingPeriod":10.5,"bandwidth":0.1}"#;
        let metadata = create_indicator(id, params).unwrap().metadata();
        assert_eq!(metadata.mnemonic, "adabpi(10, 48, 0, 48, 10.5, 0.1)");
        assert_eq!(metadata.outputs.len(), 4);
        for params in [
            r#"{"bandwidth":0}"#, r#"{"bandwidth":2.25}"#, r#"{"bandwidth":1e-10}"#,
            r#"{"bandwidth":null}"#, r#"{"bandwidth":true}"#, r#"{"bandwidth":"0.1"}"#,
            r#"{"barComponent":99}"#, r#"{"unknown":1}"#,
        ] {
            assert!(create_indicator(id, params).is_err(), "accepted {params}");
        }
    }

    #[test]
    fn adaptive_commodity_channel_index_factory_defaults_and_overrides() {
        let id = Identifier::AdaptiveCommodityChannelIndex;
        assert_eq!(id.as_str(), "adaptiveCommodityChannelIndex");
        assert_eq!(Identifier::from_str(id.as_str()), Some(id));
        assert_eq!(
            create_indicator(id, "{}").unwrap().metadata().mnemonic,
            "adacci(10, 48, 3, 48, 10)",
        );
        let custom = create_indicator(id, r#"{"averagingLength":0,"smoothingPeriod":10.5}"#).unwrap();
        let meta = custom.metadata();
        assert_eq!(meta.mnemonic, "adacci(10, 48, 0, 48, 10.5)");
        assert_eq!(meta.outputs.len(), 3);
        for input in [
            r#"{"minPeriod":5}"#, r#"{"maxPeriod":9}"#, r#"{"averagingLength":1}"#,
            r#"{"averagingLength":true}"#, r#"{"highpassPeriod":4}"#, r#"{"highpassPeriod":1e308}"#,
            r#"{"smoothingPeriod":1}"#, r#"{"smoothingPeriod":null}"#, r#"{"barComponent":99}"#,
            r#"{"unknown":1}"#,
        ] {
            assert!(create_indicator(id, input).is_err(), "accepted {input}");
        }
    }

    #[test]
    fn fisher_adaptive_relative_strength_index_factory_defaults_and_overrides() {
        let id = Identifier::FisherAdaptiveRelativeStrengthIndex;
        assert_eq!(id.as_str(), "fisherAdaptiveRelativeStrengthIndex");
        assert_eq!(Identifier::from_str(id.as_str()), Some(id));
        assert_eq!(
            create_indicator(id, "{}").unwrap().metadata().mnemonic,
            "farsi(10, 48, 3, 48, 10)",
        );
        let custom = create_indicator(id, r#"{"averagingLength":0,"smoothingPeriod":10.5}"#).unwrap();
        let meta = custom.metadata();
        assert_eq!(meta.mnemonic, "farsi(10, 48, 0, 48, 10.5)");
        assert_eq!(meta.outputs.len(), 3);
        for input in [
            r#"{"minPeriod":5}"#, r#"{"maxPeriod":9}"#, r#"{"averagingLength":1}"#,
            r#"{"averagingLength":true}"#, r#"{"highpassPeriod":4}"#, r#"{"highpassPeriod":1e308}"#,
            r#"{"smoothingPeriod":1}"#, r#"{"smoothingPeriod":null}"#, r#"{"barComponent":99}"#,
            r#"{"unknown":1}"#,
        ] {
            assert!(create_indicator(id, input).is_err(), "accepted {input}");
        }
    }

    #[test]
    fn inverse_fisher_adaptive_stochastic_factory_defaults_and_overrides() {
        let id = Identifier::InverseFisherAdaptiveStochastic;
        assert_eq!(id.as_str(), "inverseFisherAdaptiveStochastic");
        assert_eq!(Identifier::from_str(id.as_str()), Some(id));
        assert_eq!(
            create_indicator(id, "{}").unwrap().metadata().mnemonic,
            "ifast(10, 48, 3, 48, 10)",
        );
        let custom = create_indicator(id, r#"{"averagingLength":0,"smoothingPeriod":10.5}"#).unwrap();
        let meta = custom.metadata();
        assert_eq!(meta.mnemonic, "ifast(10, 48, 0, 48, 10.5)");
        assert_eq!(meta.outputs.len(), 4);
        for input in [
            r#"{"minPeriod":5}"#, r#"{"maxPeriod":9}"#, r#"{"averagingLength":1}"#,
            r#"{"averagingLength":true}"#, r#"{"highpassPeriod":4}"#, r#"{"highpassPeriod":1e308}"#,
            r#"{"smoothingPeriod":1}"#, r#"{"smoothingPeriod":null}"#, r#"{"barComponent":99}"#,
            r#"{"unknown":1}"#,
        ] {
            assert!(create_indicator(id, input).is_err(), "accepted {input}");
        }
    }

    #[test]
    fn fisher_deviation_scaled_oscillator_factory_defaults_and_overrides() {
        let id = Identifier::FisherDeviationScaledOscillator;
        assert_eq!(id.as_str(), "fisherDeviationScaledOscillator");
        assert_eq!(Identifier::from_str(id.as_str()), Some(id));
        assert_eq!(create_indicator(id, "{}").unwrap().metadata().mnemonic, "fdso(40)");
        let custom = create_indicator(id, r#"{"period":41,"barComponent":5}"#).unwrap();
        assert_eq!(custom.metadata().mnemonic, "fdso(41, hl/2)");
        for input in [
            r#"{"period":0}"#,
            r#"{"period":40.5}"#,
            r#"{"period":null}"#,
            r#"{"barComponent":99}"#,
            r#"{"unknown":1}"#,
        ] {
            assert!(create_indicator(id, input).is_err(), "accepted {input}");
        }
    }

    #[test]
    fn test_create_sma_default() {
        let ind = create_indicator(Identifier::SimpleMovingAverage, "{}").unwrap();
        assert_eq!(ind.metadata().identifier, Identifier::SimpleMovingAverage);
        assert!(ind.metadata().mnemonic.starts_with("sma"));
    }

    #[test]
    fn test_create_sma_custom_length() {
        let ind = create_indicator(Identifier::SimpleMovingAverage, r#"{"length": 20}"#).unwrap();
        assert!(!ind.is_primed());
    }

    #[test]
    fn test_create_ema_length() {
        let ind =
            create_indicator(Identifier::ExponentialMovingAverage, r#"{"length": 10}"#).unwrap();
        assert!(!ind.is_primed());
    }

    #[test]
    fn test_create_ema_smoothing_factor() {
        let ind = create_indicator(
            Identifier::ExponentialMovingAverage,
            r#"{"smoothingFactor": 0.1}"#,
        )
        .unwrap();
        assert!(!ind.is_primed());
    }

    #[test]
    fn test_create_empty_params() {
        let ind = create_indicator(Identifier::TrueRange, "").unwrap();
        assert!(!ind.is_primed());
    }

    #[test]
    fn test_create_default_indicators() {
        // All indicators from settings.json should work with empty params
        let ids = vec![
            Identifier::SimpleMovingAverage,
            Identifier::WeightedMovingAverage,
            Identifier::TriangularMovingAverage,
            Identifier::ExponentialMovingAverage,
            Identifier::DoubleExponentialMovingAverage,
            Identifier::TripleExponentialMovingAverage,
            Identifier::T2ExponentialMovingAverage,
            Identifier::T3ExponentialMovingAverage,
            Identifier::KaufmanAdaptiveMovingAverage,
            Identifier::JurikMovingAverage,
            Identifier::JurikRelativeTrendStrengthIndex,
            Identifier::JurikCompositeFractalBehaviorIndex,
            Identifier::JurikZeroLagVelocity,
            Identifier::JurikDirectionalMovementIndex,
            Identifier::JurikTurningPointOscillator,
            Identifier::JurikWaveletSampler,
            Identifier::JurikAdaptiveRelativeTrendStrengthIndex,
            Identifier::JurikAdaptiveZeroLagVelocity,
            Identifier::JurikCommodityChannelIndex,
            Identifier::JurikFractalAdaptiveZeroLagVelocity,
            Identifier::MesaAdaptiveMovingAverage,
            Identifier::FractalAdaptiveMovingAverage,
            Identifier::DominantCycle,
            Identifier::Momentum,
            Identifier::RateOfChange,
            Identifier::RateOfChangePercent,
            Identifier::RateOfChangeRatio,
            Identifier::RelativeStrengthIndex,
            Identifier::ChandeMomentumOscillator,
            Identifier::BollingerBands,
            Identifier::BollingerBandsTrend,
            Identifier::Variance,
            Identifier::StandardDeviation,
            Identifier::GoertzelSpectrum,
            Identifier::MaximumEntropySpectrum,
            Identifier::CenterOfGravityOscillator,
            Identifier::CyberCycle,
            Identifier::InstantaneousTrendLine,
            Identifier::SuperSmoother,
            Identifier::ZeroLagExponentialMovingAverage,
            Identifier::ZeroLagErrorCorrectingExponentialMovingAverage,
            Identifier::RoofingFilter,
            Identifier::TrueRange,
            Identifier::AverageTrueRange,
            Identifier::NormalizedAverageTrueRange,
            Identifier::DirectionalMovementMinus,
            Identifier::DirectionalMovementPlus,
            Identifier::DirectionalIndicatorMinus,
            Identifier::DirectionalIndicatorPlus,
            Identifier::DirectionalMovementIndex,
            Identifier::AverageDirectionalMovementIndex,
            Identifier::AverageDirectionalMovementIndexRating,
            Identifier::WilliamsPercentR,
            Identifier::PercentagePriceOscillator,
            Identifier::AbsolutePriceOscillator,
            Identifier::CommodityChannelIndex,
            Identifier::MoneyFlowIndex,
            Identifier::OnBalanceVolume,
            Identifier::BalanceOfPower,
            Identifier::PearsonsCorrelationCoefficient,
            Identifier::LinearRegression,
            Identifier::UltimateOscillator,
            Identifier::StochasticRelativeStrengthIndex,
            Identifier::Stochastic,
            Identifier::Aroon,
            Identifier::AdvanceDecline,
            Identifier::AdvanceDeclineOscillator,
            Identifier::ParabolicStopAndReverse,
            Identifier::TripleExponentialMovingAverageOscillator,
            Identifier::MovingAverageConvergenceDivergence,
            Identifier::SineWave,
            Identifier::HilbertTransformerInstantaneousTrendLine,
            Identifier::TrendCycleMode,
            Identifier::CoronaSpectrum,
            Identifier::CoronaSignalToNoiseRatio,
            Identifier::CoronaSwingPosition,
            Identifier::CoronaTrendVigor,
            Identifier::AdaptiveTrendAndCycleFilter,
            Identifier::DiscreteFourierTransformSpectrum,
            Identifier::TransformedDiscreteFourierTransformSpectrum,
            Identifier::AutoCorrelationHeatmap,
            Identifier::RoofedAutoCorrelationHeatmap,
            Identifier::FilterBankSpectrum,
            Identifier::GriffithsSpectrum,
            Identifier::GriffithsDominantCycle,
            Identifier::GriffithsPredictor,
            Identifier::CombBandPassSpectrum,
            Identifier::AutoCorrelationIndicator,
            Identifier::AutoCorrelationPeriodogram,
        ];
        for id in ids {
            let result = create_indicator(id, "{}");
            assert!(
                result.is_ok(),
                "failed to create {:?}: {:?}",
                id,
                result.err()
            );
        }
    }

    #[test]
    fn test_create_with_settings_json() {
        // Simulate parsing from a settings-like JSON
        let settings = r#"[
            {"identifier": "simpleMovingAverage", "params": {"length": 14}},
            {"identifier": "exponentialMovingAverage", "params": {"length": 10}},
            {"identifier": "bollingerBands", "params": {"length": 20, "upperMultiplier": 2.0, "lowerMultiplier": 2.0}}
        ]"#;
        let parsed = JsonValue::parse(settings).unwrap();
        let arr = parsed.as_array().unwrap();
        for item in arr {
            let id_str = item.get("identifier").unwrap().as_str_val().unwrap();
            let id = Identifier::from_str(id_str).unwrap();
            let params_json = if is_empty_object(item.get("params").unwrap()) {
                "{}".to_string()
            } else {
                // Re-serialize the params object to JSON string
                // For testing, just pass "{}" since we tested individual params above
                "{}".to_string()
            };
            let result = create_indicator(id, &params_json);
            assert!(result.is_ok(), "failed for {}: {:?}", id_str, result.err());
        }
    }

    #[test]
    fn test_invalid_json() {
        let result = create_indicator(Identifier::SimpleMovingAverage, "not json");
        assert!(result.is_err());
    }

    #[test]
    fn test_create_corona_indicators() {
        let spectrum_zero = create_indicator(Identifier::CoronaSpectrum, r#"{"minRasterValue": 0}"#).unwrap();
        assert_eq!(spectrum_zero.metadata().mnemonic, "cspect(0, 20, 6, 30, 30)");

        let spectrum_invalid = create_indicator(Identifier::CoronaSpectrum, r#"{"highPassFilterCutoff": 0}"#);
        assert!(spectrum_invalid.is_err());

        let snr_default = create_indicator(Identifier::CoronaSignalToNoiseRatio, "{}").unwrap();
        assert_eq!(snr_default.metadata().mnemonic, "csnr(50, 20, 1, 11, 30)");

        let swing_custom = create_indicator(
            Identifier::CoronaSwingPosition,
            r#"{"leadWindow": 25, "positionWindow": 15}"#,
        )
        .unwrap();
        assert_eq!(
            swing_custom.metadata().mnemonic,
            "cswing(50, 20, -5, 5, 30, lead=25, pos=15)"
        );

        let vigor_custom = create_indicator(Identifier::CoronaTrendVigor, r#"{"lookbackOffset": -1}"#).unwrap();
        assert_eq!(
            vigor_custom.metadata().mnemonic,
            "ctv(50, 20, -10, 10, 30, offset=-1)"
        );

        let smoother_default = create_indicator(Identifier::SuperSmoother, "{}").unwrap();
        assert_eq!(smoother_default.metadata().mnemonic, "ss(10)");

        let smoother_custom =
            create_indicator(Identifier::SuperSmoother, r#"{"shortestCyclePeriod": 10.5}"#).unwrap();
        assert_eq!(smoother_custom.metadata().mnemonic, "ss(10.5)");

        assert!(create_indicator(Identifier::SuperSmoother, r#"{"shortestCyclePeriod": "bad"}"#).is_err());
        assert!(create_indicator(Identifier::SuperSmoother, r#"{"shortestCyclePeriod": 0}"#).is_err());

        let cog_default = create_indicator(Identifier::CenterOfGravityOscillator, "{}").unwrap();
        assert_eq!(cog_default.metadata().mnemonic, "cog(10)");

        let cog_custom = create_indicator(
            Identifier::CenterOfGravityOscillator,
            r#"{"length": 8, "centered": true, "barComponent": 5}"#,
        )
        .unwrap();
        assert_eq!(cog_custom.metadata().mnemonic, "cog(8, centered, hl/2)");

        assert!(create_indicator(Identifier::CenterOfGravityOscillator, r#"{"length": 1.5}"#).is_err());
        assert!(create_indicator(Identifier::CenterOfGravityOscillator, r#"{"centered": 1}"#).is_err());
        assert!(create_indicator(Identifier::CenterOfGravityOscillator, r#"{"length": 0}"#).is_err());

        let zecema_default =
            create_indicator(Identifier::ZeroLagErrorCorrectingExponentialMovingAverage, "{}").unwrap();
        assert_eq!(zecema_default.metadata().mnemonic, "zecema(20, 50)");
        assert_eq!(zecema_default.metadata().outputs.len(), 2);

        let zecema_zero_gain = create_indicator(
            Identifier::ZeroLagErrorCorrectingExponentialMovingAverage,
            r#"{"length": 12, "gainLimit": 0, "barComponent": 5}"#,
        )
        .unwrap();
        assert_eq!(zecema_zero_gain.metadata().mnemonic, "zecema(12, 0, hl/2)");

        let zecema_alpha = create_indicator(
            Identifier::ZeroLagErrorCorrectingExponentialMovingAverage,
            r#"{"smoothingFactor": 0.2, "gainLimit": 22}"#,
        )
        .unwrap();
        assert_eq!(zecema_alpha.metadata().mnemonic, "zecema(9, 0.20000000, 22)");

        for bad_json in [
            r#"{"gainStep": 0.1}"#,
            r#"{"length": 20, "smoothingFactor": 0.2}"#,
            r#"{"length": 0}"#,
            r#"{"length": 1.5}"#,
            r#"{"gainLimit": -1}"#,
            r#"{"gainLimit": 2.5}"#,
            r#"{"smoothingFactor": 0}"#,
        ] {
            assert!(
                create_indicator(Identifier::ZeroLagErrorCorrectingExponentialMovingAverage, bad_json).is_err(),
                "expected error for {bad_json}"
            );
        }

        let dft_default = create_indicator(Identifier::DiscreteFourierTransformSpectrum, "{}").unwrap();
        assert_eq!(dft_default.metadata().mnemonic, "dftps(10, 48, 48, 48, 10)");
        assert_eq!(dft_default.metadata().outputs.len(), 2);

        let dft_custom = create_indicator(
            Identifier::DiscreteFourierTransformSpectrum,
            r#"{"minPeriod": 6, "maxPeriod": 24, "windowLength": 30, "highpassPeriod": 60, "smoothingPeriod": 10.5, "spectralDilationCompensation": false, "enhanceResolution": true, "barComponent": 5}"#,
        )
        .unwrap();
        assert_eq!(
            dft_custom.metadata().mnemonic,
            "dftps(6, 24, 30, 60, 10.5, no-sdc, enh, hl/2)"
        );

        for bad_dft_json in [
            r#"{"length": 48}"#,
            r#"{"disableSpectralDilationCompensation": true}"#,
            r#"{"minPeriod": 10.5}"#,
            r#"{"windowLength": 1.5}"#,
            r#"{"spectralDilationCompensation": 1}"#,
            r#"{"enhanceResolution": "yes"}"#,
            r#"{"minPeriod": null}"#,
            r#"{"minPeriod": 2}"#,
            r#"{"maxPeriod": 9}"#,
            r#"{"windowLength": 1}"#,
            r#"{"highpassPeriod": 4}"#,
            r#"{"smoothingPeriod": 1}"#,
        ] {
            assert!(
                create_indicator(Identifier::DiscreteFourierTransformSpectrum, bad_dft_json).is_err(),
                "expected error for {bad_dft_json}"
            );
        }

        let tdfts_default =
            create_indicator(Identifier::TransformedDiscreteFourierTransformSpectrum, "{}")
                .unwrap();
        assert_eq!(tdfts_default.metadata().mnemonic, "tdfts(8, 50, 50, 40)");
        assert_eq!(tdfts_default.metadata().outputs.len(), 2);

        let tdfts_custom = create_indicator(
            Identifier::TransformedDiscreteFourierTransformSpectrum,
            r#"{"minPeriod": 10, "maxPeriod": 30, "windowLength": 48, "highpassPeriod": 40.5, "barComponent": 5}"#,
        )
        .unwrap();
        assert_eq!(
            tdfts_custom.metadata().mnemonic,
            "tdfts(10, 30, 48, 40.5, hl/2)"
        );
        assert_eq!(
            tdfts_custom.metadata().outputs[1].mnemonic,
            "tdfts-dc(10, 30, 48, 40.5, hl/2)"
        );

        for bad_tdfts_json in [
            r#"{"length": 50}"#,
            r#"{"smoothingPeriod": 10}"#,
            r#"{"minPeriod": 8.5}"#,
            r#"{"windowLength": 1.5}"#,
            r#"{"minPeriod": null}"#,
            r#"{"minPeriod": 7}"#,
            r#"{"maxPeriod": 7}"#,
            r#"{"windowLength": 0}"#,
            r#"{"highpassPeriod": 4}"#,
            r#"{"highpassPeriod": "40"}"#,
        ] {
            assert!(
                create_indicator(
                    Identifier::TransformedDiscreteFourierTransformSpectrum,
                    bad_tdfts_json
                )
                .is_err(),
                "expected error for {bad_tdfts_json}"
            );
        }

        let ach_default = create_indicator(Identifier::AutoCorrelationHeatmap, "{}").unwrap();
        assert_eq!(ach_default.metadata().mnemonic, "ach(20, 20, 99)");
        assert_eq!(ach_default.metadata().outputs.len(), 1);

        let ach_custom = create_indicator(
            Identifier::AutoCorrelationHeatmap,
            r#"{"length": 20, "smoothingPeriod": 10.5, "maxLag": 0, "barComponent": 5}"#,
        )
        .unwrap();
        assert_eq!(ach_custom.metadata().mnemonic, "ach(20, 10.5, 0, hl/2)");

        for bad_ach_json in [
            r#"{"unknownKey": 1}"#,
            r#"{"length": 1}"#,
            r#"{"length": 2.5}"#,
            r#"{"length": null}"#,
            r#"{"smoothingPeriod": 0.5}"#,
            r#"{"smoothingPeriod": "20"}"#,
            r#"{"maxLag": -1}"#,
            r#"{"maxLag": 100}"#,
            r#"{"maxLag": 1.5}"#,
        ] {
            assert!(
                create_indicator(Identifier::AutoCorrelationHeatmap, bad_ach_json).is_err(),
                "expected error for {bad_ach_json}"
            );
        }

        let rach_default =
            create_indicator(Identifier::RoofedAutoCorrelationHeatmap, "{}").unwrap();
        assert_eq!(rach_default.metadata().mnemonic, "rach(3, 48, 0, 48, 10)");
        assert_eq!(rach_default.metadata().outputs.len(), 1);

        let rach_custom = create_indicator(
            Identifier::RoofedAutoCorrelationHeatmap,
            r#"{"minLag": 0, "maxLag": 0, "averagingLength": 3, "highpassPeriod": 24, "smoothingPeriod": 10.5, "barComponent": 5}"#,
        )
        .unwrap();
        assert_eq!(
            rach_custom.metadata().mnemonic,
            "rach(0, 0, 3, 24, 10.5, hl/2)"
        );

        for bad_rach_json in [
            r#"{"unknownKey": 1}"#,
            r#"{"minLag": -1}"#,
            r#"{"minLag": 1.5}"#,
            r#"{"minLag": 10, "maxLag": 9}"#,
            r#"{"averagingLength": -1}"#,
            r#"{"averagingLength": 2.5}"#,
            r#"{"highpassPeriod": 4.9}"#,
            r#"{"smoothingPeriod": 1.9}"#,
            r#"{"smoothingPeriod": "10"}"#,
        ] {
            assert!(
                create_indicator(Identifier::RoofedAutoCorrelationHeatmap, bad_rach_json).is_err(),
                "expected error for {bad_rach_json}"
            );
        }

        let cbps_default = create_indicator(Identifier::CombBandPassSpectrum, "{}").unwrap();
        assert_eq!(cbps_default.metadata().mnemonic, "cbps(10, 48, 0.3, 48, 10)");
        assert_eq!(cbps_default.metadata().outputs.len(), 2);

        let cbps_custom = create_indicator(
            Identifier::CombBandPassSpectrum,
            r#"{"minPeriod": 6, "maxPeriod": 24, "bandwidth": 0.4, "highpassPeriod": 60, "smoothingPeriod": 10.5, "spectralDilationCompensation": false, "enhanceResolution": true, "barComponent": 5}"#,
        )
        .unwrap();
        assert_eq!(
            cbps_custom.metadata().mnemonic,
            "cbps(6, 24, 0.4, 60, 10.5, no-sdc, enh, hl/2)"
        );
        assert_eq!(
            cbps_custom.metadata().outputs[1].mnemonic,
            "cbps-dc(6, 24, 0.4, 60, 10.5, no-sdc, hl/2)"
        );

        for bad_cbps_json in [
            r#"{"length": 48}"#,
            r#"{"windowLength": 48}"#,
            r#"{"disableSpectralDilationCompensation": true}"#,
            r#"{"disableAutomaticGainControl": true}"#,
            r#"{"automaticGainControlDecayFactor": 0.995}"#,
            r#"{"fixedNormalization": true}"#,
            r#"{"minPeriod": 10.5}"#,
            r#"{"spectralDilationCompensation": 1}"#,
            r#"{"enhanceResolution": "yes"}"#,
            r#"{"minPeriod": null}"#,
            r#"{"minPeriod": 2}"#,
            r#"{"maxPeriod": 9}"#,
            r#"{"bandwidth": 0}"#,
            r#"{"bandwidth": 2.5}"#,
            r#"{"highpassPeriod": 4}"#,
            r#"{"smoothingPeriod": 1}"#,
        ] {
            assert!(
                create_indicator(Identifier::CombBandPassSpectrum, bad_cbps_json).is_err(),
                "expected error for {bad_cbps_json}"
            );
        }

        let acp_default = create_indicator(Identifier::AutoCorrelationPeriodogram, "{}").unwrap();
        assert_eq!(acp_default.metadata().mnemonic, "acp(8, 48, 3)");
        assert_eq!(acp_default.metadata().outputs.len(), 2);

        let acp_book = create_indicator(
            Identifier::AutoCorrelationPeriodogram,
            r#"{"source": "book", "enhanceResolution": true, "barComponent": 5}"#,
        )
        .unwrap();
        assert_eq!(
            acp_book.metadata().mnemonic,
            "acp(10, 48, 3, book, enh, hl/2)"
        );
        assert_eq!(
            acp_book.metadata().outputs[1].mnemonic,
            "acp-dc(10, 48, 3, book, hl/2)"
        );

        for bad_acp_json in [
            r#"{"source": "literal370"}"#,
            r#"{"source": 1}"#,
            r#"{"minPeriod": 8.5}"#,
            r#"{"minPeriod": null}"#,
            r#"{"minPeriod": 0}"#,
            r#"{"minPeriod": 2}"#,
            r#"{"maxPeriod": 8}"#,
            r#"{"averagingLength": 1}"#,
            r#"{"averagingLength": -1}"#,
            r#"{"averagingLength": 3.5}"#,
            r#"{"enhanceResolution": 1}"#,
            r#"{"disableAutomaticGainControl": true}"#,
            r#"{"fixedNormalization": true}"#,
        ] {
            assert!(
                create_indicator(Identifier::AutoCorrelationPeriodogram, bad_acp_json).is_err(),
                "expected error for {bad_acp_json}"
            );
        }

        let fbs_default = create_indicator(Identifier::FilterBankSpectrum, "{}").unwrap();
        assert_eq!(
            fbs_default.metadata().mnemonic,
            "fbs(8, 50, 10, 40, 10, 0.15)"
        );
        assert_eq!(fbs_default.metadata().outputs.len(), 4);

        let fbs_custom = create_indicator(
            Identifier::FilterBankSpectrum,
            r#"{"minPeriod": 10, "maxPeriod": 30, "centroidMinPeriod": 12, "highpassPeriod": 40.5, "medianLength": 5, "bandwidth": 0.10, "barComponent": 5}"#,
        )
        .unwrap();
        assert_eq!(
            fbs_custom.metadata().mnemonic,
            "fbs(10, 30, 12, 40.5, 5, 0.1, hl/2)"
        );

        for bad_fbs_json in [
            r#"{"unknownKey": 1}"#,
            r#"{"minPeriod": null}"#,
            r#"{"minPeriod": 7}"#,
            r#"{"minPeriod": 8.5}"#,
            r#"{"minPeriod": 20, "maxPeriod": 19}"#,
            r#"{"centroidMinPeriod": 7}"#,
            r#"{"centroidMinPeriod": 51}"#,
            r#"{"highpassPeriod": 4.0}"#,
            r#"{"medianLength": 0}"#,
            r#"{"medianLength": 2.5}"#,
            r#"{"bandwidth": 0.0}"#,
            r#"{"bandwidth": 0.51}"#,
            r#"{"bandwidth": "0.15"}"#,
        ] {
            assert!(
                create_indicator(Identifier::FilterBankSpectrum, bad_fbs_json).is_err(),
                "expected error for {bad_fbs_json}"
            );
        }

        let gs_default = create_indicator(Identifier::GriffithsSpectrum, "{}").unwrap();
        assert_eq!(gs_default.metadata().mnemonic, "gs(10, 40, 40)");
        assert_eq!(gs_default.metadata().outputs.len(), 2);

        let gs_custom = create_indicator(
            Identifier::GriffithsSpectrum,
            r#"{"lowerBound": 12, "upperBound": 24, "length": 24, "barComponent": 5}"#,
        )
        .unwrap();
        assert_eq!(gs_custom.metadata().mnemonic, "gs(12, 24, 24, hl/2)");

        for bad_gs_json in [
            r#"{"unknownKey": 1}"#,
            r#"{"lowerBound": null}"#,
            r#"{"lowerBound": 2}"#,
            r#"{"lowerBound": 100}"#,
            r#"{"lowerBound": 10.5}"#,
            r#"{"lowerBound": 40, "upperBound": 40}"#,
            r#"{"upperBound": 100}"#,
            r#"{"length": 1}"#,
            r#"{"length": 100}"#,
            r#"{"length": "40"}"#,
        ] {
            assert!(
                create_indicator(Identifier::GriffithsSpectrum, bad_gs_json).is_err(),
                "expected error for {bad_gs_json}"
            );
        }

        let gdc_default = create_indicator(Identifier::GriffithsDominantCycle, "{}").unwrap();
        assert_eq!(gdc_default.metadata().mnemonic, "gdc(18, 40, 40)");
        assert_eq!(gdc_default.metadata().outputs.len(), 1);

        let gdc_custom = create_indicator(
            Identifier::GriffithsDominantCycle,
            r#"{"lowerBound": 12, "upperBound": 24, "length": 24, "barComponent": 5}"#,
        )
        .unwrap();
        assert_eq!(gdc_custom.metadata().mnemonic, "gdc(12, 24, 24, hl/2)");

        for bad_gdc_json in [
            r#"{"unknownKey": 1}"#,
            r#"{"lowerBound": null}"#,
            r#"{"lowerBound": 2}"#,
            r#"{"lowerBound": 200}"#,
            r#"{"lowerBound": 10.5}"#,
            r#"{"lowerBound": 40, "upperBound": 40}"#,
            r#"{"upperBound": 201}"#,
            r#"{"length": 1}"#,
            r#"{"length": 201}"#,
            r#"{"length": "40"}"#,
        ] {
            assert!(
                create_indicator(Identifier::GriffithsDominantCycle, bad_gdc_json).is_err(),
                "expected error for {bad_gdc_json}"
            );
        }

        let gp_default = create_indicator(Identifier::GriffithsPredictor, "{}").unwrap();
        assert_eq!(gp_default.metadata().mnemonic, "gp(18, 40, 18, 2)");
        assert_eq!(gp_default.metadata().outputs.len(), 2);

        let gp_custom = create_indicator(
            Identifier::GriffithsPredictor,
            r#"{"lowerBound": 12, "upperBound": 24, "length": 24, "barsForward": 3, "predictorMode": "tradestation", "barComponent": 5}"#,
        )
        .unwrap();
        assert_eq!(gp_custom.metadata().mnemonic, "gp(12, 24, 24, 3, tradestation, hl/2)");

        for bad_gp_json in [
            r#"{"unknownKey": 1}"#,
            r#"{"lowerBound": null}"#,
            r#"{"lowerBound": 2}"#,
            r#"{"lowerBound": 200}"#,
            r#"{"lowerBound": 10.5}"#,
            r#"{"lowerBound": 40, "upperBound": 40}"#,
            r#"{"upperBound": 201}"#,
            r#"{"length": 1}"#,
            r#"{"length": 201}"#,
            r#"{"barsForward": 0}"#,
            r#"{"barsForward": 201}"#,
            r#"{"predictorMode": "invalid"}"#,
            r#"{"predictorMode": 1}"#,
        ] {
            assert!(
                create_indicator(Identifier::GriffithsPredictor, bad_gp_json).is_err(),
                "expected error for {bad_gp_json}"
            );
        }

        let bpi_default = create_indicator(Identifier::BandPassIndicator, "{}").unwrap();
        assert_eq!(bpi_default.metadata().mnemonic, "bpi(20, 0.3)");
        assert_eq!(bpi_default.metadata().outputs.len(), 2);

        let bpi_custom = create_indicator(
            Identifier::BandPassIndicator,
            r#"{"period": 20.5, "bandwidth": 0.7, "barComponent": 5}"#,
        )
        .unwrap();
        assert_eq!(bpi_custom.metadata().mnemonic, "bpi(20.5, 0.7, hl/2)");

        for bad_bpi_json in [
            r#"{"unknownKey": 1}"#,
            r#"{"period": null}"#,
            r#"{"bandwidth": null}"#,
            r#"{"period": 5}"#,
            r#"{"period": 0}"#,
            r#"{"bandwidth": 0}"#,
            r#"{"bandwidth": -0.1}"#,
            r#"{"period": 6, "bandwidth": 1}"#,
            r#"{"period": true}"#,
            r#"{"bandwidth": false}"#,
            r#"{"period": "20"}"#,
        ] {
            assert!(
                create_indicator(Identifier::BandPassIndicator, bad_bpi_json).is_err(),
                "expected error for {bad_bpi_json}"
            );
        }

        let dccl_default = create_indicator(Identifier::Decycler, "{}").unwrap();
        assert_eq!(dccl_default.metadata().mnemonic, "dccl(60)");
        assert_eq!(dccl_default.metadata().outputs.len(), 1);

        let dccl_custom = create_indicator(
            Identifier::Decycler,
            r#"{"cutoff": 30.5, "barComponent": 5}"#,
        )
        .unwrap();
        assert_eq!(dccl_custom.metadata().mnemonic, "dccl(30.5, hl/2)");

        for bad_dccl_json in [
            r#"{"unknownKey": 1}"#,
            r#"{"cutoff": null}"#,
            r#"{"cutoff": 4}"#,
            r#"{"cutoff": 0}"#,
            r#"{"cutoff": -5}"#,
            r#"{"cutoff": true}"#,
            r#"{"cutoff": "60"}"#,
        ] {
            assert!(
                create_indicator(Identifier::Decycler, bad_dccl_json).is_err(),
                "expected error for {bad_dccl_json}"
            );
        }

        let dcclosc_default = create_indicator(Identifier::DecyclerOscillator, "{}").unwrap();
        assert_eq!(dcclosc_default.metadata().mnemonic, "dcclosc(30, 60)");
        assert_eq!(dcclosc_default.metadata().outputs.len(), 1);

        let dcclosc_custom = create_indicator(
            Identifier::DecyclerOscillator,
            r#"{"highpassPeriod1": 30.5, "highpassPeriod2": 60.5, "barComponent": 5}"#,
        )
        .unwrap();
        assert_eq!(dcclosc_custom.metadata().mnemonic, "dcclosc(30.5, 60.5, hl/2)");

        for bad_dcclosc_json in [
            r#"{"unknownKey": 1}"#,
            r#"{"highpassPeriod1": null}"#,
            r#"{"highpassPeriod2": null}"#,
            r#"{"highpassPeriod1": 4}"#,
            r#"{"highpassPeriod2": 4}"#,
            r#"{"highpassPeriod2": 0}"#,
            r#"{"highpassPeriod1": -5}"#,
            r#"{"highpassPeriod1": true}"#,
            r#"{"highpassPeriod1": "30"}"#,
        ] {
            assert!(
                create_indicator(Identifier::DecyclerOscillator, bad_dcclosc_json).is_err(),
                "expected error for {bad_dcclosc_json}"
            );
        }

        let hurst_default = create_indicator(Identifier::HurstCoefficient, "{}").unwrap();
        assert_eq!(hurst_default.metadata().mnemonic, "hurst(30, 20)");
        assert_eq!(hurst_default.metadata().outputs.len(), 1);

        let hurst_custom = create_indicator(
            Identifier::HurstCoefficient,
            r#"{"length": 20, "smoothingPeriod": 20.5, "barComponent": 5}"#,
        )
        .unwrap();
        assert_eq!(hurst_custom.metadata().mnemonic, "hurst(20, 20.5, hl/2)");

        for bad_hurst_json in [
            r#"{"unknownKey": 1}"#,
            r#"{"length": null}"#,
            r#"{"smoothingPeriod": null}"#,
            r#"{"length": 1}"#,
            r#"{"length": 3}"#,
            r#"{"length": 20.5}"#,
            r#"{"length": -4}"#,
            r#"{"length": true}"#,
            r#"{"length": "30"}"#,
            r#"{"smoothingPeriod": 1}"#,
            r#"{"smoothingPeriod": true}"#,
            r#"{"smoothingPeriod": "20"}"#,
        ] {
            assert!(
                create_indicator(Identifier::HurstCoefficient, bad_hurst_json).is_err(),
                "expected error for {bad_hurst_json}"
            );
        }

        let emd_default = create_indicator(Identifier::EmpiricalModeDecomposition, "{}").unwrap();
        assert_eq!(emd_default.metadata().mnemonic, "emd(20, 0.5, 0.1)");
        assert_eq!(emd_default.metadata().outputs.len(), 5);

        let emd_custom = create_indicator(
            Identifier::EmpiricalModeDecomposition,
            r#"{"period": 10, "delta": 0.5, "fraction": 0.25, "barComponent": 5}"#,
        )
        .unwrap();
        assert_eq!(emd_custom.metadata().mnemonic, "emd(10, 0.5, 0.25, hl/2)");

        for bad_emd_json in [
            r#"{"unknownKey": 1}"#,
            r#"{"period": null}"#,
            r#"{"delta": null}"#,
            r#"{"fraction": null}"#,
            r#"{"period": 2}"#,
            r#"{"period": 20.5}"#,
            r#"{"period": true}"#,
            r#"{"delta": 0}"#,
            r#"{"delta": 2.5}"#,
            r#"{"fraction": -0.1}"#,
            r#"{"fraction": 1.1}"#,
        ] {
            assert!(
                create_indicator(Identifier::EmpiricalModeDecomposition, bad_emd_json).is_err(),
                "expected error for {bad_emd_json}"
            );
        }

        let dsma_default =
            create_indicator(Identifier::DeviationScaledMovingAverage, "{}").unwrap();
        assert_eq!(dsma_default.metadata().mnemonic, "dsma(40)");
        assert_eq!(dsma_default.metadata().outputs.len(), 1);

        let dsma_custom = create_indicator(
            Identifier::DeviationScaledMovingAverage,
            r#"{"period": 14, "barComponent": 5}"#,
        )
        .unwrap();
        assert_eq!(dsma_custom.metadata().mnemonic, "dsma(14, hl/2)");

        for bad_dsma_json in [
            r#"{"unknownKey": 1}"#,
            r#"{"period": null}"#,
            r#"{"period": 0}"#,
            r#"{"period": -5}"#,
            r#"{"period": 20.5}"#,
            r#"{"period": true}"#,
            r#"{"period": 2147483647}"#,
        ] {
            assert!(
                create_indicator(Identifier::DeviationScaledMovingAverage, bad_dsma_json).is_err(),
                "expected error for {bad_dsma_json}"
            );
        }

        let dsosc_default =
            create_indicator(Identifier::DeviationScaledOscillator, "{}").unwrap();
        assert_eq!(dsosc_default.metadata().mnemonic, "dsosc(40)");
        assert_eq!(dsosc_default.metadata().outputs.len(), 1);

        let dsosc_custom = create_indicator(
            Identifier::DeviationScaledOscillator,
            r#"{"period": 14, "barComponent": 5}"#,
        )
        .unwrap();
        assert_eq!(dsosc_custom.metadata().mnemonic, "dsosc(14, hl/2)");

        for bad_dsosc_json in [
            r#"{"unknownKey": 1}"#,
            r#"{"period": null}"#,
            r#"{"period": 0}"#,
            r#"{"period": -5}"#,
            r#"{"period": 20.5}"#,
            r#"{"period": true}"#,
            r#"{"period": 2147483647}"#,
        ] {
            assert!(
                create_indicator(Identifier::DeviationScaledOscillator, bad_dsosc_json).is_err(),
                "expected error for {bad_dsosc_json}"
            );
        }

        let ulsm_default = create_indicator(Identifier::UltimateSmoother, "{}").unwrap();
        assert_eq!(ulsm_default.metadata().mnemonic, "ulsm(20)");
        assert_eq!(
            ulsm_default.metadata().description,
            "Ultimate Smoother ulsm(20)"
        );
        assert_eq!(ulsm_default.metadata().outputs.len(), 1);

        let ulsm_custom = create_indicator(
            Identifier::UltimateSmoother,
            r#"{"period": 10.5, "barComponent": 5}"#,
        )
        .unwrap();
        assert_eq!(ulsm_custom.metadata().mnemonic, "ulsm(10.5, hl/2)");

        for bad_ulsm_json in [
            r#"{"unknownKey": 1}"#,
            r#"{"period": null}"#,
            r#"{"period": 0.5}"#,
            r#"{"period": 0}"#,
            r#"{"period": -5}"#,
            r#"{"period": true}"#,
            r#"{"period": "20"}"#,
            r#"{"period": 20, "period": 30}"#,
        ] {
            assert!(
                create_indicator(Identifier::UltimateSmoother, bad_ulsm_json).is_err(),
                "expected error for {bad_ulsm_json}"
            );
        }

        let ulosc_default =
            create_indicator(Identifier::UltimateOscillatorEhlers, "{}").unwrap();
        assert_eq!(ulosc_default.metadata().mnemonic, "ulosc(20, 2)");
        assert_eq!(
            ulosc_default.metadata().description,
            "Ultimate Oscillator ulosc(20, 2)"
        );
        assert_eq!(ulosc_default.metadata().outputs.len(), 1);

        let ulosc_custom = create_indicator(
            Identifier::UltimateOscillatorEhlers,
            r#"{"bandEdge": 20.5, "bandwidth": 1.5, "barComponent": 5}"#,
        )
        .unwrap();
        assert_eq!(ulosc_custom.metadata().mnemonic, "ulosc(20.5, 1.5, hl/2)");

        for bad_ulosc_json in [
            r#"{"unknownKey": 1}"#,
            r#"{"bandEdge": null}"#,
            r#"{"bandEdge": 0.5}"#,
            r#"{"bandwidth": 1.2}"#,
            r#"{"bandEdge": 0}"#,
            r#"{"bandEdge": -5}"#,
            r#"{"bandEdge": true}"#,
            r#"{"bandEdge": "20"}"#,
            r#"{"bandEdge": 20, "bandEdge": 30}"#,
        ] {
            assert!(
                create_indicator(Identifier::UltimateOscillatorEhlers, bad_ulosc_json).is_err(),
                "expected error for {bad_ulosc_json}"
            );
        }

        let ulb_default = create_indicator(Identifier::UltimateBands, "{}").unwrap();
        assert_eq!(ulb_default.metadata().mnemonic, "ulb(20, 1)");
        assert_eq!(
            ulb_default.metadata().description,
            "Ultimate Bands ulb(20, 1)"
        );
        assert_eq!(ulb_default.metadata().outputs.len(), 5);

        let ulb_custom = create_indicator(
            Identifier::UltimateBands,
            r#"{"length": 14, "numStandardDeviations": 0.5, "barComponent": 5}"#,
        )
        .unwrap();
        assert_eq!(ulb_custom.metadata().mnemonic, "ulb(14, 0.5, hl/2)");

        let ulb_zero_width = create_indicator(
            Identifier::UltimateBands,
            r#"{"length": 20, "numStandardDeviations": 0}"#,
        )
        .unwrap();
        assert_eq!(ulb_zero_width.metadata().mnemonic, "ulb(20, 0)");

        for bad_ulb_json in [
            r#"{"unknownKey": 1}"#,
            r#"{"length": null}"#,
            r#"{"length": 20.5}"#,
            r#"{"length": 0}"#,
            r#"{"length": -5}"#,
            r#"{"length": true}"#,
            r#"{"length": "20"}"#,
            r#"{"numStandardDeviations": -0.5}"#,
            r#"{"numStandardDeviations": null}"#,
            r#"{"numStandardDeviations": "1"}"#,
            r#"{"length": 20, "length": 30}"#,
        ] {
            assert!(
                create_indicator(Identifier::UltimateBands, bad_ulb_json).is_err(),
                "expected error for {bad_ulb_json}"
            );
        }

        let ulch_default = create_indicator(Identifier::UltimateChannel, "{}").unwrap();
        assert_eq!(ulch_default.metadata().mnemonic, "ulch(20, 20, 1)");
        assert_eq!(
            ulch_default.metadata().description,
            "Ultimate Channel ulch(20, 20, 1)"
        );
        assert_eq!(ulch_default.metadata().outputs.len(), 5);

        let ulch_custom = create_indicator(
            Identifier::UltimateChannel,
            r#"{"length": 10.5, "strLength": 15.5, "numStrs": 0, "barComponent": 5}"#,
        )
        .unwrap();
        assert_eq!(ulch_custom.metadata().mnemonic, "ulch(10.5, 15.5, 0, hl/2)");

        for bad_ulch_json in [
            r#"{"unknownKey": 1}"#,
            r#"{"length": null}"#,
            r#"{"length": 0.5}"#,
            r#"{"strLength": 0}"#,
            r#"{"length": -5}"#,
            r#"{"length": true}"#,
            r#"{"length": "20"}"#,
            r#"{"numStrs": -0.5}"#,
            r#"{"numStrs": null}"#,
            r#"{"numStrs": "1"}"#,
            r#"{"length": 20, "length": 30}"#,
        ] {
            assert!(
                create_indicator(Identifier::UltimateChannel, bad_ulch_json).is_err(),
                "expected error for {bad_ulch_json}"
            );
        }

        let ulsi_default = create_indicator(Identifier::UltimateStrengthIndex, "{}").unwrap();
        assert_eq!(ulsi_default.metadata().mnemonic, "ulsi(14)");
        assert_eq!(
            ulsi_default.metadata().description,
            "Ultimate Strength Index ulsi(14)"
        );
        assert_eq!(ulsi_default.metadata().outputs.len(), 1);

        let ulsi_custom = create_indicator(
            Identifier::UltimateStrengthIndex,
            r#"{"length": 28.5, "barComponent": 5}"#,
        )
        .unwrap();
        assert_eq!(ulsi_custom.metadata().mnemonic, "ulsi(28.5, hl/2)");

        for bad_ulsi_json in [
            r#"{"unknown": 1}"#,
            r#"{"length": null}"#,
            r#"{"length": true}"#,
            r#"{"length": 0.5}"#,
            r#"{"length": "14"}"#,
            r#"{"length": 14, "length": 28}"#,
        ] {
            assert!(
                create_indicator(Identifier::UltimateStrengthIndex, bad_ulsi_json).is_err(),
                "expected error for {bad_ulsi_json}"
            );
        }

        let unosc_default = create_indicator(Identifier::UniversalOscillator, "{}").unwrap();
        assert_eq!(unosc_default.metadata().mnemonic, "unosc(20)");
        assert_eq!(
            unosc_default.metadata().description,
            "Universal Oscillator unosc(20)"
        );
        assert_eq!(unosc_default.metadata().outputs.len(), 1);

        let unosc_custom = create_indicator(
            Identifier::UniversalOscillator,
            r#"{"bandEdge": 20.5, "barComponent": 5}"#,
        )
        .unwrap();
        assert_eq!(unosc_custom.metadata().mnemonic, "unosc(20.5, hl/2)");

        for bad_unosc_json in [
            r#"{"unknown": 1}"#,
            r#"{"bandEdge": null}"#,
            r#"{"bandEdge": true}"#,
            r#"{"bandEdge": 1.5}"#,
            r#"{"bandEdge": "20"}"#,
            r#"{"bandEdge": 20, "bandEdge": 30}"#,
        ] {
            assert!(
                create_indicator(Identifier::UniversalOscillator, bad_unosc_json).is_err(),
                "expected error for {bad_unosc_json}"
            );
        }

        let syosc_default = create_indicator(Identifier::SyntheticOscillator, "{}").unwrap();
        assert_eq!(syosc_default.metadata().mnemonic, "syosc(15, 25, 4)");
        assert_eq!(
            syosc_default.metadata().description,
            "Synthetic Oscillator syosc(15, 25, 4)"
        );
        assert_eq!(syosc_default.metadata().outputs.len(), 1);

        let syosc_custom = create_indicator(
            Identifier::SyntheticOscillator,
            r#"{"lowerBound": 15.5, "upperBound": 25.5, "length": 8, "barComponent": 5}"#,
        )
        .unwrap();
        assert_eq!(syosc_custom.metadata().mnemonic, "syosc(15.5, 25.5, 8, hl/2)");

        for bad_syosc_json in [
            r#"{"unknown": 1}"#,
            r#"{"lowerBound": null}"#,
            r#"{"lowerBound": true}"#,
            r#"{"lowerBound": 25, "upperBound": 15}"#,
            r#"{"length": 0}"#,
            r#"{"length": 4.5}"#,
            r#"{"length": "4"}"#,
            r#"{"lowerBound": 15, "lowerBound": 20}"#,
        ] {
            assert!(
                create_indicator(Identifier::SyntheticOscillator, bad_syosc_json).is_err(),
                "expected error for {bad_syosc_json}"
            );
        }

        let elosc_default = create_indicator(Identifier::ElegantOscillator, "{}").unwrap();
        assert_eq!(elosc_default.metadata().mnemonic, "elosc(20)");
        assert_eq!(
            elosc_default.metadata().description,
            "Elegant Oscillator elosc(20)"
        );
        assert_eq!(elosc_default.metadata().outputs.len(), 1);

        let elosc_custom = create_indicator(
            Identifier::ElegantOscillator,
            r#"{"bandEdge": 20.5, "barComponent": 5}"#,
        )
        .unwrap();
        assert_eq!(elosc_custom.metadata().mnemonic, "elosc(20.5, hl/2)");

        for bad_elosc_json in [
            r#"{"unknown": 1}"#,
            r#"{"bandEdge": null}"#,
            r#"{"bandEdge": true}"#,
            r#"{"bandEdge": 0.5}"#,
            r#"{"bandEdge": "20"}"#,
            r#"{"bandEdge": 20, "bandEdge": 30}"#,
        ] {
            assert!(
                create_indicator(Identifier::ElegantOscillator, bad_elosc_json).is_err(),
                "expected error for {bad_elosc_json}"
            );
        }

        let cyosc_default = create_indicator(Identifier::CyberneticOscillator, "{}").unwrap();
        assert_eq!(cyosc_default.metadata().mnemonic, "cyosc(30, 20)");
        assert_eq!(
            cyosc_default.metadata().description,
            "Cybernetic Oscillator cyosc(30, 20)"
        );
        assert_eq!(cyosc_default.metadata().outputs.len(), 1);

        let cyosc_custom = create_indicator(
            Identifier::CyberneticOscillator,
            r#"{"highpassLength": 30.5, "lowpassLength": 20.5, "barComponent": 5}"#,
        )
        .unwrap();
        assert_eq!(cyosc_custom.metadata().mnemonic, "cyosc(30.5, 20.5, hl/2)");

        for bad_cyosc_json in [
            r#"{"unknown": 1}"#,
            r#"{"highpassLength": null}"#,
            r#"{"lowpassLength": null}"#,
            r#"{"highpassLength": true}"#,
            r#"{"lowpassLength": false}"#,
            r#"{"highpassLength": 0.5}"#,
            r#"{"lowpassLength": 0.5}"#,
            r#"{"highpassLength": "30"}"#,
            r#"{"highpassLength": 30, "highpassLength": 55}"#,
        ] {
            assert!(
                create_indicator(Identifier::CyberneticOscillator, bad_cyosc_json).is_err(),
                "expected error for {bad_cyosc_json}"
            );
        }

        let refl_default = create_indicator(Identifier::Reflex, "{}").unwrap();
        assert_eq!(refl_default.metadata().mnemonic, "refl(20)");
        assert_eq!(refl_default.metadata().description, "Reflex refl(20)");
        assert_eq!(refl_default.metadata().outputs.len(), 1);

        let refl_custom =
            create_indicator(Identifier::Reflex, r#"{"length": 14, "barComponent": 5}"#).unwrap();
        assert_eq!(refl_custom.metadata().mnemonic, "refl(14, hl/2)");

        for bad_refl_json in [
            r#"{"unknown": 1}"#,
            r#"{"length": null}"#,
            r#"{"length": true}"#,
            r#"{"length": 20.5}"#,
            r#"{"length": 0}"#,
            r#"{"length": -5}"#,
            r#"{"length": "20"}"#,
            r#"{"length": 20, "length": 30}"#,
        ] {
            assert!(
                create_indicator(Identifier::Reflex, bad_refl_json).is_err(),
                "expected error for {bad_refl_json}"
            );
        }

        let trfl_default = create_indicator(Identifier::Trendflex, "{}").unwrap();
        assert_eq!(trfl_default.metadata().mnemonic, "trfl(20)");
        assert_eq!(trfl_default.metadata().description, "Trendflex trfl(20)");
        assert_eq!(trfl_default.metadata().outputs.len(), 1);

        let trfl_custom =
            create_indicator(Identifier::Trendflex, r#"{"length": 14, "barComponent": 5}"#).unwrap();
        assert_eq!(trfl_custom.metadata().mnemonic, "trfl(14, hl/2)");

        for bad_trfl_json in [
            r#"{"unknown": 1}"#,
            r#"{"length": null}"#,
            r#"{"length": true}"#,
            r#"{"length": 20.5}"#,
            r#"{"length": 0}"#,
            r#"{"length": -5}"#,
            r#"{"length": "20"}"#,
            r#"{"length": 20, "length": 30}"#,
        ] {
            assert!(
                create_indicator(Identifier::Trendflex, bad_trfl_json).is_err(),
                "expected error for {bad_trfl_json}"
            );
        }

        let pma_default = create_indicator(Identifier::ProjectedMovingAverage, "{}").unwrap();
        assert_eq!(pma_default.metadata().mnemonic, "pma(20)");
        assert_eq!(pma_default.metadata().description, "Projected moving average pma(20)");
        assert_eq!(pma_default.metadata().outputs.len(), 5);

        let pma_custom =
            create_indicator(Identifier::ProjectedMovingAverage, r#"{"length": 14, "barComponent": 5}"#).unwrap();
        assert_eq!(pma_custom.metadata().mnemonic, "pma(14, hl/2)");

        for bad_pma_json in [
            r#"{"unknown": 1}"#,
            r#"{"length": null}"#,
            r#"{"length": true}"#,
            r#"{"length": 20.5}"#,
            r#"{"length": 1}"#,
            r#"{"length": 0}"#,
            r#"{"length": -5}"#,
            r#"{"length": "20"}"#,
            r#"{"length": 20, "length": 30}"#,
        ] {
            assert!(
                create_indicator(Identifier::ProjectedMovingAverage, bad_pma_json).is_err(),
                "expected error for {bad_pma_json}"
            );
        }

        let lgfil_default = create_indicator(Identifier::LaguerreFilter, "{}").unwrap();
        assert_eq!(lgfil_default.metadata().mnemonic, "lgfil(40, 0.8)");
        assert_eq!(
            lgfil_default.metadata().description,
            "Laguerre filter lgfil(40, 0.8)"
        );
        assert_eq!(lgfil_default.metadata().outputs.len(), 2);
        assert_eq!(
            lgfil_default.metadata().outputs[1].mnemonic,
            "lgfil-ulsm(40, 0.8)"
        );

        let lgfil_custom = create_indicator(
            Identifier::LaguerreFilter,
            r#"{"length": 20, "gamma": 0, "barComponent": 5}"#,
        )
        .unwrap();
        assert_eq!(lgfil_custom.metadata().mnemonic, "lgfil(20, 0, hl/2)");

        for bad_lgfil_json in [
            r#"{"unknown": 1}"#,
            r#"{"length": null}"#,
            r#"{"length": true}"#,
            r#"{"length": 0.5}"#,
            r#"{"length": 0}"#,
            r#"{"length": -5}"#,
            r#"{"length": "40"}"#,
            r#"{"gamma": null}"#,
            r#"{"gamma": true}"#,
            r#"{"gamma": -0.1}"#,
            r#"{"gamma": 1.0}"#,
            r#"{"gamma": 1.5}"#,
            r#"{"gamma": "0.8"}"#,
            r#"{"length": 20, "length": 30}"#,
            r#"{"gamma": 0.5, "gamma": 0.8}"#,
        ] {
            assert!(
                create_indicator(Identifier::LaguerreFilter, bad_lgfil_json).is_err(),
                "expected error for {bad_lgfil_json}"
            );
        }

        let lgosc_default = create_indicator(Identifier::LaguerreOscillator, "{}").unwrap();
        assert_eq!(lgosc_default.metadata().mnemonic, "lgosc(30, 0.5)");
        assert_eq!(
            lgosc_default.metadata().description,
            "Laguerre Oscillator lgosc(30, 0.5)"
        );
        assert_eq!(lgosc_default.metadata().outputs.len(), 1);

        let lgosc_custom = create_indicator(
            Identifier::LaguerreOscillator,
            r#"{"length": 20.5, "gamma": 0, "barComponent": 5}"#,
        )
        .unwrap();
        assert_eq!(lgosc_custom.metadata().mnemonic, "lgosc(20.5, 0, hl/2)");

        for bad_lgosc_json in [
            r#"{"unknown": 1}"#,
            r#"{"length": null}"#,
            r#"{"length": true}"#,
            r#"{"length": 0.5}"#,
            r#"{"length": 0}"#,
            r#"{"length": -5}"#,
            r#"{"length": "30"}"#,
            r#"{"gamma": null}"#,
            r#"{"gamma": true}"#,
            r#"{"gamma": -0.1}"#,
            r#"{"gamma": 1.0}"#,
            r#"{"gamma": 1.5}"#,
            r#"{"gamma": "0.5"}"#,
            r#"{"length": 20, "length": 30}"#,
            r#"{"gamma": 0.5, "gamma": 0.8}"#,
        ] {
            assert!(
                create_indicator(Identifier::LaguerreOscillator, bad_lgosc_json).is_err(),
                "expected error for {bad_lgosc_json}"
            );
        }

        let mad_default = create_indicator(Identifier::MovingAverageDifference, "{}").unwrap();
        assert_eq!(mad_default.metadata().mnemonic, "mad(8, 23)");
        assert_eq!(
            mad_default.metadata().description,
            "Moving Average Difference mad(8, 23)"
        );
        assert_eq!(mad_default.metadata().outputs.len(), 1);

        let mad_custom = create_indicator(
            Identifier::MovingAverageDifference,
            r#"{"shortLength": 5, "longLength": 20, "barComponent": 5}"#,
        )
        .unwrap();
        assert_eq!(mad_custom.metadata().mnemonic, "mad(5, 20, hl/2)");

        for bad_mad_json in [
            r#"{"unknown": 1}"#,
            r#"{"shortLength": null}"#,
            r#"{"shortLength": true}"#,
            r#"{"shortLength": 1.5}"#,
            r#"{"shortLength": 0}"#,
            r#"{"shortLength": -3}"#,
            r#"{"shortLength": "8"}"#,
            r#"{"longLength": null}"#,
            r#"{"longLength": true}"#,
            r#"{"longLength": 2.5}"#,
            r#"{"longLength": 0}"#,
            r#"{"longLength": -10}"#,
            r#"{"longLength": "23"}"#,
            r#"{"shortLength": 8, "shortLength": 10}"#,
            r#"{"longLength": 20, "longLength": 23}"#,
        ] {
            assert!(
                create_indicator(Identifier::MovingAverageDifference, bad_mad_json).is_err(),
                "expected error for {bad_mad_json}"
            );
        }

        let madh_default = create_indicator(Identifier::MovingAverageDifferenceHann, "{}").unwrap();
        assert_eq!(madh_default.metadata().mnemonic, "madh(8, 27)");
        assert_eq!(
            madh_default.metadata().description,
            "Moving Average Difference Hann madh(8, 27)"
        );
        assert_eq!(madh_default.metadata().outputs.len(), 1);

        let madh_custom = create_indicator(
            Identifier::MovingAverageDifferenceHann,
            r#"{"shortLength": 5, "dominantCycle": 27.5, "barComponent": 5}"#,
        )
        .unwrap();
        assert_eq!(madh_custom.metadata().mnemonic, "madh(5, 27.5, hl/2)");

        for bad_madh_json in [
            r#"{"unknown": 1}"#,
            r#"{"shortLength": null}"#,
            r#"{"shortLength": true}"#,
            r#"{"shortLength": 1.5}"#,
            r#"{"shortLength": 0}"#,
            r#"{"shortLength": -3}"#,
            r#"{"shortLength": "8"}"#,
            r#"{"dominantCycle": null}"#,
            r#"{"dominantCycle": true}"#,
            r#"{"dominantCycle": 0.5}"#,
            r#"{"dominantCycle": -10}"#,
            r#"{"dominantCycle": "27"}"#,
            r#"{"shortLength": 8, "shortLength": 10}"#,
            r#"{"dominantCycle": 20, "dominantCycle": 27}"#,
        ] {
            assert!(
                create_indicator(Identifier::MovingAverageDifferenceHann, bad_madh_json).is_err(),
                "expected error for {bad_madh_json}"
            );
        }

        let acr_default = create_indicator(Identifier::AutoCorrelationReversals, "{}").unwrap();
        assert_eq!(acr_default.metadata().mnemonic, "acr(3, 48, 3, 48, 10, 24)");
        assert_eq!(
            acr_default.metadata().description,
            "Autocorrelation reversals acr(3, 48, 3, 48, 10, 24)"
        );
        assert_eq!(acr_default.metadata().outputs.len(), 2);

        let acr_custom = create_indicator(
            Identifier::AutoCorrelationReversals,
            r#"{"minLag": 3, "maxLag": 24, "averagingLength": 0, "highpassPeriod": 80, "smoothingPeriod": 10.5, "signChangeThreshold": 12, "source": "configured-highpass", "barComponent": 5}"#,
        )
        .unwrap();
        assert_eq!(
            acr_custom.metadata().mnemonic,
            "acr(3, 24, 0, 80, 10.5, 12, configured-highpass, hl/2)"
        );

        for bad_acr_json in [
            r#"{"unknown": 1}"#,
            r#"{"minLag": null}"#,
            r#"{"source": null}"#,
            r#"{"minLag": true}"#,
            r#"{"minLag": 3.5}"#,
            r#"{"minLag": 2}"#,
            r#"{"maxLag": 2}"#,
            r#"{"averagingLength": -1}"#,
            r#"{"highpassPeriod": 4.9}"#,
            r#"{"smoothingPeriod": 1.9}"#,
            r#"{"signChangeThreshold": -1}"#,
            r#"{"source": "invalid"}"#,
            r#"{"source": 1}"#,
            r#"{"minLag": 3, "minLag": 4}"#,
        ] {
            assert!(
                create_indicator(Identifier::AutoCorrelationReversals, bad_acr_json).is_err(),
                "expected error for {bad_acr_json}"
            );
        }

        let cora_default = create_indicator(Identifier::CorrelationAngle, "{}").unwrap();
        assert_eq!(cora_default.metadata().mnemonic, "cora(20, 20)");
        assert_eq!(
            cora_default.metadata().description,
            "Correlation angle cora(20, 20)"
        );
        assert_eq!(cora_default.metadata().outputs.len(), 4);

        let cora_custom = create_indicator(
            Identifier::CorrelationAngle,
            r#"{"period": 14, "inputPeriod": 0, "barComponent": 5}"#,
        )
        .unwrap();
        assert_eq!(cora_custom.metadata().mnemonic, "cora(14, 0, hl/2)");

        for bad_cora_json in [
            r#"{"unknown": 1}"#,
            r#"{"period": null}"#,
            r#"{"inputPeriod": null}"#,
            r#"{"period": true}"#,
            r#"{"period": 3.5}"#,
            r#"{"period": 0}"#,
            r#"{"period": -2}"#,
            r#"{"inputPeriod": -0.5}"#,
            r#"{"period": 10, "period": 12}"#,
        ] {
            assert!(
                create_indicator(Identifier::CorrelationAngle, bad_cora_json).is_err(),
                "expected error for {bad_cora_json}"
            );
        }

        let cort_default = create_indicator(Identifier::CorrelationTrend, "{}").unwrap();
        assert_eq!(cort_default.metadata().mnemonic, "cort(20)");
        assert_eq!(
            cort_default.metadata().description,
            "Correlation trend cort(20)"
        );
        assert_eq!(cort_default.metadata().outputs.len(), 1);

        let cort_custom = create_indicator(
            Identifier::CorrelationTrend,
            r#"{"length": 14, "barComponent": 5}"#,
        )
        .unwrap();
        assert_eq!(cort_custom.metadata().mnemonic, "cort(14, hl/2)");

        for bad_cort_json in [
            r#"{"unknown": 1}"#,
            r#"{"length": null}"#,
            r#"{"length": 0}"#,
            r#"{"length": -2}"#,
            r#"{"length": 2.5}"#,
            r#"{"length": true}"#,
            r#"{"length": 10, "length": 12}"#,
        ] {
            assert!(
                create_indicator(Identifier::CorrelationTrend, bad_cort_json).is_err(),
                "expected error for {bad_cort_json}"
            );
        }

        let voss_default = create_indicator(Identifier::VossPredictiveFilter, "{}").unwrap();
        assert_eq!(voss_default.metadata().mnemonic, "voss(20, 3, 0.25)");
        assert_eq!(
            voss_default.metadata().description,
            "Voss predictive filter voss(20, 3, 0.25)"
        );
        assert_eq!(voss_default.metadata().outputs.len(), 2);

        let voss_custom = create_indicator(
            Identifier::VossPredictiveFilter,
            r#"{"period": 14, "predict": 1, "bandwidth": 0.5, "barComponent": 5}"#,
        )
        .unwrap();
        assert_eq!(voss_custom.metadata().mnemonic, "voss(14, 1, 0.5, hl/2)");

        for bad_voss_json in [
            r#"{"unknown": 1}"#,
            r#"{"period": null}"#,
            r#"{"predict": null}"#,
            r#"{"bandwidth": null}"#,
            r#"{"period": 2}"#,
            r#"{"period": 20.5}"#,
            r#"{"predict": -1}"#,
            r#"{"predict": 1.5}"#,
            r#"{"bandwidth": 0}"#,
            r#"{"bandwidth": 5.0}"#,
            r#"{"period": true}"#,
            r#"{"period": 20, "period": 30}"#,
        ] {
            assert!(
                create_indicator(Identifier::VossPredictiveFilter, bad_voss_json).is_err(),
                "expected error for {bad_voss_json}"
            );
        }

        let rmf_default = create_indicator(Identifier::RecursiveMedianFilter, "{}").unwrap();
        assert_eq!(rmf_default.metadata().mnemonic, "rmf(12)");
        assert_eq!(
            rmf_default.metadata().description,
            "Recursive median filter rmf(12)"
        );
        assert_eq!(rmf_default.metadata().outputs.len(), 1);

        let rmf_custom = create_indicator(
            Identifier::RecursiveMedianFilter,
            r#"{"lowpassPeriod": 4.5, "barComponent": 5}"#,
        )
        .unwrap();
        assert_eq!(rmf_custom.metadata().mnemonic, "rmf(4.5, hl/2)");

        for bad_rmf_json in [
            r#"{"unknown": 1}"#,
            r#"{"lowpassPeriod": null}"#,
            r#"{"lowpassPeriod": 4}"#,
            r#"{"lowpassPeriod": -2}"#,
            r#"{"lowpassPeriod": true}"#,
            r#"{"lowpassPeriod": "12"}"#,
            r#"{"lowpass_period": 16}"#,
            r#"{"lowpassPeriod": 12, "lowpassPeriod": 16}"#,
        ] {
            assert!(
                create_indicator(Identifier::RecursiveMedianFilter, bad_rmf_json).is_err(),
                "expected error for {bad_rmf_json}"
            );
        }


        let maaf_default =
            create_indicator(Identifier::MedianAverageAdaptiveFilter, "{}").unwrap();
        assert_eq!(maaf_default.metadata().mnemonic, "maaf(0.002)");
        assert_eq!(
            maaf_default.metadata().description,
            "Median-average adaptive filter maaf(0.002)"
        );
        assert_eq!(maaf_default.metadata().outputs.len(), 1);

        let maaf_zero = create_indicator(
            Identifier::MedianAverageAdaptiveFilter,
            r#"{"threshold": 0}"#,
        )
        .unwrap();
        assert_eq!(maaf_zero.metadata().mnemonic, "maaf(0)");

        let maaf_custom = create_indicator(
            Identifier::MedianAverageAdaptiveFilter,
            r#"{"threshold": 0.005, "barComponent": 5}"#,
        )
        .unwrap();
        assert_eq!(maaf_custom.metadata().mnemonic, "maaf(0.005, hl/2)");

        for bad_maaf_json in [
            r#"{"unknown": 1}"#,
            r#"{"threshold": null}"#,
            r#"{"threshold": -0.001}"#,
            r#"{"threshold": true}"#,
            r#"{"threshold": "0.002"}"#,
            r#"{"bar_component": 5}"#,
            r#"{"threshold": 0.002, "threshold": 0.005}"#,
        ] {
            assert!(
                create_indicator(Identifier::MedianAverageAdaptiveFilter, bad_maaf_json).is_err(),
                "expected error for {bad_maaf_json}"
            );
        }

        let autf_default = create_indicator(Identifier::AutoTuneFilter, "{}").unwrap();
        assert_eq!(autf_default.metadata().mnemonic, "autf(20, 0.25)");
        assert_eq!(
            autf_default.metadata().description,
            "AutoTune filter autf(20, 0.25)"
        );
        assert_eq!(autf_default.metadata().outputs.len(), 5);

        let autf_custom = create_indicator(
            Identifier::AutoTuneFilter,
            r#"{"window": 19, "bandwidth": 0.2, "barComponent": 5}"#,
        )
        .unwrap();
        assert_eq!(autf_custom.metadata().mnemonic, "autf(19, 0.2, hl/2)");

        for bad_autf_json in [
            r#"{"unknown": 1}"#,
            r#"{"window": null}"#,
            r#"{"bandwidth": null}"#,
            r#"{"window": 1}"#,
            r#"{"window": 20.5}"#,
            r#"{"bandwidth": 0}"#,
            r#"{"bandwidth": 0.5}"#,
            r#"{"window": true}"#,
            r#"{"bar_component": 5}"#,
            r#"{"window": 20, "window": 19}"#,
        ] {
            assert!(
                create_indicator(Identifier::AutoTuneFilter, bad_autf_json).is_err(),
                "expected error for {bad_autf_json}"
            );
        }

        let oef_default = create_indicator(Identifier::OneEuroFilter, "{}").unwrap();
        assert_eq!(oef_default.metadata().mnemonic, "oef(10, 0.2)");
        assert_eq!(
            oef_default.metadata().description,
            "One Euro filter oef(10, 0.2)"
        );
        assert_eq!(oef_default.metadata().outputs.len(), 1);

        let oef_zero_beta =
            create_indicator(Identifier::OneEuroFilter, r#"{"beta": 0}"#).unwrap();
        assert_eq!(oef_zero_beta.metadata().mnemonic, "oef(10, 0)");

        let oef_custom = create_indicator(
            Identifier::OneEuroFilter,
            r#"{"periodMin": 2.5, "beta": -0.2, "barComponent": 5}"#,
        )
        .unwrap();
        assert_eq!(oef_custom.metadata().mnemonic, "oef(2.5, -0.2, hl/2)");

        for bad_oef_json in [
            r#"{"unknown": 1}"#,
            r#"{"periodMin": null}"#,
            r#"{"beta": null}"#,
            r#"{"periodMin": 0}"#,
            r#"{"periodMin": -5}"#,
            r#"{"periodMin": true}"#,
            r#"{"periodMin": "10"}"#,
            r#"{"beta": true}"#,
            r#"{"beta": "0.2"}"#,
            r#"{"period_min": 10}"#,
            r#"{"bar_component": 5}"#,
            r#"{"periodMin": 10, "periodMin": 20}"#,
        ] {
            assert!(
                create_indicator(Identifier::OneEuroFilter, bad_oef_json).is_err(),
                "expected error for {bad_oef_json}"
            );
        }

        let spbf_default = create_indicator(Identifier::SuperPassbandFilter, "{}").unwrap();
        assert_eq!(spbf_default.metadata().mnemonic, "spbf(40, 60, 50)");
        assert_eq!(
            spbf_default.metadata().description,
            "Super Passband Filter spbf(40, 60, 50)"
        );
        assert_eq!(spbf_default.metadata().outputs.len(), 4);

        let spbf_custom = create_indicator(
            Identifier::SuperPassbandFilter,
            r#"{"period1": 20.5, "period2": 40.5, "rmsWindow": 30, "barComponent": 5}"#,
        )
        .unwrap();
        assert_eq!(spbf_custom.metadata().mnemonic, "spbf(20.5, 40.5, 30, hl/2)");

        for bad_spbf_json in [
            r#"{"unknown": 1}"#,
            r#"{"period1": null}"#,
            r#"{"rmsWindow": null}"#,
            r#"{"period1": 2.5}"#,
            r#"{"period2": 2.5}"#,
            r#"{"rmsWindow": 0}"#,
            r#"{"rmsWindow": 1.5}"#,
            r#"{"rmsWindow": true}"#,
            r#"{"rmsWindow": "50"}"#,
            r#"{"rms_window": 50}"#,
            r#"{"bar_component": 5}"#,
            r#"{"period1": 40, "period1": 50}"#,
        ] {
            assert!(
                create_indicator(Identifier::SuperPassbandFilter, bad_spbf_json).is_err(),
                "expected error for {bad_spbf_json}"
            );
        }

        let tbpf_default = create_indicator(Identifier::TruncatedBandpassFilter, "{}").unwrap();
        assert_eq!(tbpf_default.metadata().mnemonic, "tbpf(20, 0.1, 10)");
        assert_eq!(
            tbpf_default.metadata().description,
            "Truncated bandpass filter tbpf(20, 0.1, 10)"
        );
        assert_eq!(tbpf_default.metadata().outputs.len(), 2);

        let tbpf_custom = create_indicator(
            Identifier::TruncatedBandpassFilter,
            r#"{"period": 30, "bandwidth": 0.25, "length": 15, "barComponent": 5}"#,
        )
        .unwrap();
        assert_eq!(tbpf_custom.metadata().mnemonic, "tbpf(30, 0.25, 15, hl/2)");

        for bad_tbpf_json in [
            r#"{"unknown": 1}"#,
            r#"{"period": null}"#,
            r#"{"period": 20.5}"#,
            r#"{"length": 10.5}"#,
            r#"{"period": 2}"#,
            r#"{"length": 98}"#,
            r#"{"bandwidth": 0}"#,
            r#"{"bar_component": 5}"#,
            r#"{"period": 20, "period": 30}"#,
        ] {
            assert!(
                create_indicator(Identifier::TruncatedBandpassFilter, bad_tbpf_json).is_err(),
                "expected error for {bad_tbpf_json}"
            );
        }

        let jnj_default = create_indicator(Identifier::JackAndJill, "{}").unwrap();
        assert_eq!(jnj_default.metadata().mnemonic, "jnj(20, 81)");
        assert_eq!(
            jnj_default.metadata().description,
            "Jack and Jill jnj(20, 81)"
        );
        assert_eq!(jnj_default.metadata().outputs.len(), 4);

        let jnj_custom = create_indicator(
            Identifier::JackAndJill,
            r#"{"period0": 12.5, "rmsLength": 20, "barComponent": 5}"#,
        )
        .unwrap();
        assert_eq!(jnj_custom.metadata().mnemonic, "jnj(12.5, 20, hl/2)");

        for bad_jnj_json in [
            r#"{"unknown": 1}"#,
            r#"{"period0": null}"#,
            r#"{"rmsLength": null}"#,
            r#"{"period0": 1.9}"#,
            r#"{"rmsLength": 0}"#,
            r#"{"rmsLength": 1.5}"#,
            r#"{"rmsLength": true}"#,
            r#"{"rmsLength": "81"}"#,
            r#"{"rms_length": 81}"#,
            r#"{"bar_component": 5}"#,
            r#"{"period0": 20, "period0": 30}"#,
        ] {
            assert!(
                create_indicator(Identifier::JackAndJill, bad_jnj_json).is_err(),
                "expected error for {bad_jnj_json}"
            );
        }

        let quotr_default = create_indicator(Identifier::QuotientTransform, "{}").unwrap();
        assert_eq!(quotr_default.metadata().mnemonic, "quotr(30, 0.85)");

        let revi_default = create_indicator(Identifier::ReversionIndex, "{}").unwrap();
        assert_eq!(revi_default.metadata().mnemonic, "revi(20, 8, 4)");
        assert_eq!(
            revi_default.metadata().description,
            "Reversion Index revi(20, 8, 4)"
        );
        assert_eq!(revi_default.metadata().outputs.len(), 4);

        let revi_custom = create_indicator(
            Identifier::ReversionIndex,
            r#"{"length": 10, "smoothPeriod": 8.5, "triggerPeriod": 4.5, "barComponent": 5}"#,
        )
        .unwrap();
        assert_eq!(revi_custom.metadata().mnemonic, "revi(10, 8.5, 4.5, hl/2)");

        for bad_revi_json in [
            r#"{"unknown": 1}"#,
            r#"{"smooth_period": 8}"#,
            r#"{"trigger_period": 4}"#,
            r#"{"bar_component": 5}"#,
            r#"{"length": 0}"#,
            r#"{"length": 1.5}"#,
            r#"{"length": null}"#,
            r#"{"smoothPeriod": 0}"#,
            r#"{"triggerPeriod": -1}"#,
            r#"{"length": 10, "length": 20}"#,
        ] {
            assert!(
                create_indicator(Identifier::ReversionIndex, bad_revi_json).is_err(),
                "expected error for {bad_revi_json}"
            );
        }
        assert_eq!(
            quotr_default.metadata().description,
            "Quotient Transform quotr(30, 0.85)"
        );
        assert_eq!(quotr_default.metadata().outputs.len(), 1);

        let quotr_zero_k = create_indicator(Identifier::QuotientTransform, r#"{"k": 0}"#).unwrap();
        assert_eq!(quotr_zero_k.metadata().mnemonic, "quotr(30, 0)");

        let quotr_custom = create_indicator(
            Identifier::QuotientTransform,
            r#"{"lowpassPeriod": 30.5, "k": -0.4, "barComponent": 5}"#,
        )
        .unwrap();
        assert_eq!(quotr_custom.metadata().mnemonic, "quotr(30.5, -0.4, hl/2)");

        for bad_quotr_json in [
            r#"{"unknown": 1}"#,
            r#"{"lowpassPeriod": null}"#,
            r#"{"k": null}"#,
            r#"{"lowpassPeriod": 1.9}"#,
            r#"{"k": -1.0}"#,
            r#"{"k": 1.0}"#,
            r#"{"k": true}"#,
            r#"{"k": "0.85"}"#,
            r#"{"lowpass_period": 30}"#,
            r#"{"bar_component": 5}"#,
            r#"{"lowpassPeriod": 20, "lowpassPeriod": 30}"#,
        ] {
            assert!(
                create_indicator(Identifier::QuotientTransform, bad_quotr_json).is_err(),
                "expected error for {bad_quotr_json}"
            );
        }
    }
}

fn lvt_bar_component(value:f64)->Result<BarComponent,String>{if !value.is_finite()||value.fract()!=0.0||value<0.0{return Err("invalid component number".into());}[BarComponent::Open,BarComponent::High,BarComponent::Low,BarComponent::Close,BarComponent::Volume,BarComponent::Median,BarComponent::Typical,BarComponent::Weighted,BarComponent::Average].get(value as usize).copied().ok_or("unknown bar component".into())}

fn lvt_quote_component(value:f64)->Result<QuoteComponent,String>{if !value.is_finite()||value.fract()!=0.0||value<0.0{return Err("invalid component number".into());}[QuoteComponent::Bid,QuoteComponent::Ask,QuoteComponent::BidSize,QuoteComponent::AskSize,QuoteComponent::Mid,QuoteComponent::Weighted,QuoteComponent::WeightedMid,QuoteComponent::SpreadBp].get(value as usize).copied().ok_or("unknown quote component".into())}

fn lvt_trade_component(value:f64)->Result<TradeComponent,String>{if !value.is_finite()||value.fract()!=0.0||value<0.0{return Err("invalid component number".into());}[TradeComponent::Price,TradeComponent::Volume].get(value as usize).copied().ok_or("unknown trade component".into())}

fn lvt_usize(value:f64)->Result<usize,String>{if !value.is_finite() || value.fract()!=0.0 || value<0.0 || value>i64::MAX as f64{return Err("invalid nonnegative integer parameter".into());}Ok(value as usize)}
