// Root module for the indicators library.
// Re-exports all core types and sub-modules.

// --- Core enums ---
pub const shape = @import("core/outputs/shape.zig");
pub const role = @import("core/role.zig");
pub const pane = @import("core/pane.zig");
pub const adaptivity = @import("core/adaptivity.zig");
pub const input_requirement = @import("core/input_requirement.zig");
pub const volume_usage = @import("core/volume_usage.zig");

// --- Core types ---
pub const identifier = @import("core/identifier.zig");
pub const output_descriptor = @import("core/output_descriptor.zig");
pub const output_metadata = @import("core/output_metadata.zig");
pub const metadata = @import("core/metadata.zig");
pub const descriptor = @import("core/descriptor.zig");
pub const descriptors = @import("core/descriptors.zig");
pub const build_metadata = @import("core/build_metadata.zig");
pub const component_triple_mnemonic = @import("core/component_triple_mnemonic.zig");

// --- Indicator interface and outputs ---
pub const indicator = @import("core/indicator.zig");
pub const line_indicator = @import("core/line_indicator.zig");

// --- Output types ---
pub const band = @import("core/outputs/band.zig");
pub const heatmap = @import("core/outputs/heatmap.zig");
pub const polyline = @import("core/outputs/polyline.zig");

// --- Factory ---
pub const factory = @import("factory/factory.zig");

// --- Frequency Response ---
pub const frequency_response = @import("core/frequency_response.zig");

// --- Convenience type aliases ---
pub const Identifier = identifier.Identifier;
pub const Shape = shape.Shape;
pub const Role = role.Role;
pub const Pane = pane.Pane;
pub const Adaptivity = adaptivity.Adaptivity;
pub const InputRequirement = input_requirement.InputRequirement;
pub const VolumeUsage = volume_usage.VolumeUsage;
pub const OutputDescriptor = output_descriptor.OutputDescriptor;
pub const OutputMetadata = output_metadata.OutputMetadata;
pub const Metadata = metadata.Metadata;
pub const Descriptor = descriptor.Descriptor;
pub const Indicator = indicator.Indicator;
pub const OutputValue = indicator.OutputValue;
pub const OutputArray = indicator.OutputArray;
pub const LineIndicator = line_indicator.LineIndicator;
pub const Band = band.Band;
pub const Heatmap = heatmap.Heatmap;
pub const Polyline = polyline.Polyline;
pub const Point = polyline.Point;

// --- Functions ---
pub const descriptorOf = descriptor.descriptorOf;
pub const allDescriptors = descriptor.allDescriptors;
pub const buildMetadata = build_metadata.buildMetadata;
pub const componentTripleMnemonic = component_triple_mnemonic.componentTripleMnemonic;

// --- Indicator implementations ---
pub const simple_moving_average = @import("common/simple_moving_average/simple_moving_average.zig");
pub const weighted_moving_average = @import("common/weighted_moving_average/weighted_moving_average.zig");
pub const triangular_moving_average = @import("common/triangular_moving_average/triangular_moving_average.zig");
pub const exponential_moving_average = @import("common/exponential_moving_average/exponential_moving_average.zig");
pub const momentum = @import("common/momentum/momentum.zig");
pub const rate_of_change = @import("common/rate_of_change/rate_of_change.zig");
pub const rate_of_change_percent = @import("common/rate_of_change_percent/rate_of_change_percent.zig");
pub const rate_of_change_ratio = @import("common/rate_of_change_ratio/rate_of_change_ratio.zig");
pub const variance = @import("common/variance/variance.zig");
pub const standard_deviation = @import("common/standard_deviation/standard_deviation.zig");
pub const absolute_price_oscillator = @import("common/absolute_price_oscillator/absolute_price_oscillator.zig");
pub const linear_regression = @import("common/linear_regression/linear_regression.zig");
pub const pearsons_correlation_coefficient = @import("common/pearsons_correlation_coefficient/pearsons_correlation_coefficient.zig");
pub const balance_of_power = @import("igor_livshin/balance_of_power/balance_of_power.zig");
pub const on_balance_volume = @import("joseph_granville/on_balance_volume/on_balance_volume.zig");
pub const commodity_channel_index = @import("donald_lambert/commodity_channel_index/commodity_channel_index.zig");
pub const triple_exponential_moving_average_oscillator = @import("jack_hutson/triple_exponential_moving_average_oscillator/triple_exponential_moving_average_oscillator.zig");
pub const money_flow_index = @import("gene_quong/money_flow_index/money_flow_index.zig");
pub const kaufman_adaptive_moving_average = @import("perry_kaufman/kaufman_adaptive_moving_average/kaufman_adaptive_moving_average.zig");
pub const jurik_moving_average = @import("mark_jurik/jurik_moving_average/jurik_moving_average.zig");
pub const jurik_relative_trend_strength_index = @import("mark_jurik/jurik_relative_trend_strength_index/jurik_relative_trend_strength_index.zig");
pub const jurik_zero_lag_velocity = @import("mark_jurik/jurik_zero_lag_velocity/jurik_zero_lag_velocity.zig");
pub const jurik_composite_fractal_behavior_index = @import("mark_jurik/jurik_composite_fractal_behavior_index/jurik_composite_fractal_behavior_index.zig");
pub const jurik_directional_movement_index = @import("mark_jurik/jurik_directional_movement_index/jurik_directional_movement_index.zig");
pub const jurik_turning_point_oscillator = @import("mark_jurik/jurik_turning_point_oscillator/jurik_turning_point_oscillator.zig");
pub const jurik_adaptive_relative_trend_strength_index = @import("mark_jurik/jurik_adaptive_relative_trend_strength_index/jurik_adaptive_relative_trend_strength_index.zig");
pub const jurik_adaptive_zero_lag_velocity = @import("mark_jurik/jurik_adaptive_zero_lag_velocity/jurik_adaptive_zero_lag_velocity.zig");
pub const jurik_commodity_channel_index = @import("mark_jurik/jurik_commodity_channel_index/jurik_commodity_channel_index.zig");
pub const jurik_fractal_adaptive_zero_lag_velocity = @import("mark_jurik/jurik_fractal_adaptive_zero_lag_velocity/jurik_fractal_adaptive_zero_lag_velocity.zig");
pub const jurik_wavelet_sampler = @import("mark_jurik/jurik_wavelet_sampler/jurik_wavelet_sampler.zig");
pub const stochastic = @import("george_lane/stochastic/stochastic.zig");
pub const adaptive_trend_and_cycle_filter = @import("vladimir_kravchuk/adaptive_trend_and_cycle_filter/adaptive_trend_and_cycle_filter.zig");
pub const double_exponential_moving_average = @import("patrick_mulloy/double_exponential_moving_average/double_exponential_moving_average.zig");
pub const triple_exponential_moving_average = @import("patrick_mulloy/triple_exponential_moving_average/triple_exponential_moving_average.zig");
pub const t2_exponential_moving_average = @import("tim_tillson/t2_exponential_moving_average/t2_exponential_moving_average.zig");
pub const t3_exponential_moving_average = @import("tim_tillson/t3_exponential_moving_average/t3_exponential_moving_average.zig");
pub const percentage_price_oscillator = @import("gerald_appel/percentage_price_oscillator/percentage_price_oscillator.zig");
pub const moving_average_convergence_divergence = @import("gerald_appel/moving_average_convergence_divergence/moving_average_convergence_divergence.zig");
pub const bollinger_bands = @import("john_bollinger/bollinger_bands/bollinger_bands.zig");
pub const bollinger_bands_trend = @import("john_bollinger/bollinger_bands_trend/bollinger_bands_trend.zig");
pub const williams_percent_r = @import("larry_williams/williams_percent_r/williams_percent_r.zig");
pub const ultimate_oscillator = @import("larry_williams/ultimate_oscillator/ultimate_oscillator.zig");
pub const advance_decline = @import("marc_chaikin/advance_decline/advance_decline.zig");
pub const advance_decline_oscillator = @import("marc_chaikin/advance_decline_oscillator/advance_decline_oscillator.zig");
pub const aroon = @import("tushar_chande/aroon/aroon.zig");
pub const chande_momentum_oscillator = @import("tushar_chande/chande_momentum_oscillator/chande_momentum_oscillator.zig");
pub const stochastic_relative_strength_index = @import("tushar_chande/stochastic_relative_strength_index/stochastic_relative_strength_index.zig");
pub const true_range = @import("welles_wilder/true_range/true_range.zig");
pub const directional_movement_plus = @import("welles_wilder/directional_movement_plus/directional_movement_plus.zig");
pub const directional_movement_minus = @import("welles_wilder/directional_movement_minus/directional_movement_minus.zig");
pub const relative_strength_index = @import("welles_wilder/relative_strength_index/relative_strength_index.zig");
pub const parabolic_stop_and_reverse = @import("welles_wilder/parabolic_stop_and_reverse/parabolic_stop_and_reverse.zig");
pub const average_true_range = @import("welles_wilder/average_true_range/average_true_range.zig");
pub const normalized_average_true_range = @import("welles_wilder/normalized_average_true_range/normalized_average_true_range.zig");
pub const directional_indicator_plus = @import("welles_wilder/directional_indicator_plus/directional_indicator_plus.zig");
pub const directional_indicator_minus = @import("welles_wilder/directional_indicator_minus/directional_indicator_minus.zig");
pub const directional_movement_index = @import("welles_wilder/directional_movement_index/directional_movement_index.zig");
pub const average_directional_movement_index = @import("welles_wilder/average_directional_movement_index/average_directional_movement_index.zig");
pub const average_directional_movement_index_rating = @import("welles_wilder/average_directional_movement_index_rating/average_directional_movement_index_rating.zig");

pub const super_smoother = @import("john_ehlers/super_smoother/super_smoother.zig");
pub const roofing_filter = @import("john_ehlers/roofing_filter/roofing_filter.zig");
pub const instantaneous_trend_line = @import("john_ehlers/instantaneous_trend_line/instantaneous_trend_line.zig");
pub const cyber_cycle = @import("john_ehlers/cyber_cycle/cyber_cycle.zig");
pub const zero_lag_error_correcting_exponential_moving_average = @import("john_ehlers/zero_lag_error_correcting_exponential_moving_average/zero_lag_error_correcting_exponential_moving_average.zig");
pub const zero_lag_exponential_moving_average = @import("john_ehlers/zero_lag_exponential_moving_average/zero_lag_exponential_moving_average.zig");
pub const center_of_gravity_oscillator = @import("john_ehlers/center_of_gravity_oscillator/center_of_gravity_oscillator.zig");
pub const fractal_adaptive_moving_average = @import("john_ehlers/fractal_adaptive_moving_average/fractal_adaptive_moving_average.zig");
pub const discrete_fourier_transform_spectrum = @import("john_ehlers/discrete_fourier_transform_spectrum/discrete_fourier_transform_spectrum.zig");
pub const transformed_discrete_fourier_transform_spectrum = @import("john_ehlers/transformed_discrete_fourier_transform_spectrum/transformed_discrete_fourier_transform_spectrum.zig");
pub const auto_correlation_heatmap = @import("john_ehlers/auto_correlation_heatmap/auto_correlation_heatmap.zig");
pub const roofed_auto_correlation_heatmap = @import("john_ehlers/roofed_auto_correlation_heatmap/roofed_auto_correlation_heatmap.zig");
pub const filter_bank_spectrum = @import("john_ehlers/filter_bank_spectrum/filter_bank_spectrum.zig");
pub const griffiths_spectrum = @import("john_ehlers/griffiths_spectrum/griffiths_spectrum.zig");
pub const griffiths_dominant_cycle = @import("john_ehlers/griffiths_dominant_cycle/griffiths_dominant_cycle.zig");
pub const griffiths_predictor = @import("john_ehlers/griffiths_predictor/griffiths_predictor.zig");
pub const band_pass_indicator = @import("john_ehlers/band_pass_indicator/band_pass_indicator.zig");
pub const decycler = @import("john_ehlers/decycler/decycler.zig");
pub const decycler_oscillator = @import("john_ehlers/decycler_oscillator/decycler_oscillator.zig");
pub const hurst_coefficient = @import("john_ehlers/hurst_coefficient/hurst_coefficient.zig");
pub const empirical_mode_decomposition = @import("john_ehlers/empirical_mode_decomposition/empirical_mode_decomposition.zig");
pub const deviation_scaled_moving_average = @import("john_ehlers/deviation_scaled_moving_average/deviation_scaled_moving_average.zig");
pub const deviation_scaled_oscillator = @import("john_ehlers/deviation_scaled_oscillator/deviation_scaled_oscillator.zig");
pub const ultimate_smoother = @import("john_ehlers/ultimate_smoother/ultimate_smoother.zig");
pub const ultimate_oscillator_ehlers = @import("john_ehlers/ultimate_oscillator/ultimate_oscillator.zig");
pub const ultimate_bands = @import("john_ehlers/ultimate_bands/ultimate_bands.zig");
pub const ultimate_channel = @import("john_ehlers/ultimate_channel/ultimate_channel.zig");
pub const ultimate_strength_index = @import("john_ehlers/ultimate_strength_index/ultimate_strength_index.zig");
pub const universal_oscillator = @import("john_ehlers/universal_oscillator/universal_oscillator.zig");
pub const synthetic_oscillator = @import("john_ehlers/synthetic_oscillator/synthetic_oscillator.zig");
pub const elegant_oscillator = @import("john_ehlers/elegant_oscillator/elegant_oscillator.zig");
pub const cybernetic_oscillator = @import("john_ehlers/cybernetic_oscillator/cybernetic_oscillator.zig");
pub const reflex = @import("john_ehlers/reflex/reflex.zig");
pub const trendflex = @import("john_ehlers/trendflex/trendflex.zig");
pub const projected_moving_average = @import("john_ehlers/projected_moving_average/projected_moving_average.zig");
pub const laguerre_filter = @import("john_ehlers/laguerre_filter/laguerre_filter.zig");
pub const laguerre_oscillator = @import("john_ehlers/laguerre_oscillator/laguerre_oscillator.zig");
pub const moving_average_difference = @import("john_ehlers/moving_average_difference/moving_average_difference.zig");
pub const moving_average_difference_hann = @import("john_ehlers/moving_average_difference_hann/moving_average_difference_hann.zig");
pub const auto_correlation_reversals = @import("john_ehlers/auto_correlation_reversals/auto_correlation_reversals.zig");
pub const correlation_angle = @import("john_ehlers/correlation_angle/correlation_angle.zig");
pub const correlation_trend = @import("john_ehlers/correlation_trend/correlation_trend.zig");
pub const voss_predictive_filter = @import("john_ehlers/voss_predictive_filter/voss_predictive_filter.zig");
pub const recursive_median_filter = @import("john_ehlers/recursive_median_filter/recursive_median_filter.zig");
pub const median_average_adaptive_filter = @import("john_ehlers/median_average_adaptive_filter/median_average_adaptive_filter.zig");
pub const autotune_filter = @import("john_ehlers/autotune_filter/autotune_filter.zig");
pub const one_euro_filter = @import("john_ehlers/one_euro_filter/one_euro_filter.zig");
pub const super_passband_filter = @import("john_ehlers/super_passband_filter/super_passband_filter.zig");
pub const truncated_bandpass_filter = @import("john_ehlers/truncated_bandpass_filter/truncated_bandpass_filter.zig");
pub const jack_and_jill = @import("john_ehlers/jack_and_jill/jack_and_jill.zig");
pub const quotient_transform = @import("john_ehlers/quotient_transform/quotient_transform.zig");
pub const fourier_series_analysis = @import("john_ehlers/fourier_series_analysis/fourier_series_analysis.zig");
pub const autocorrelation_indicator = @import("john_ehlers/autocorrelation_indicator/autocorrelation_indicator.zig");
pub const auto_correlation_periodogram = @import("john_ehlers/auto_correlation_periodogram/auto_correlation_periodogram.zig");
pub const comb_band_pass_spectrum = @import("john_ehlers/comb_band_pass_spectrum/comb_band_pass_spectrum.zig");

// --- Hilbert transformer (helper, not a registered indicator) ---
pub const dominant_cycle = @import("john_ehlers/dominant_cycle/dominant_cycle.zig");
pub const sine_wave = @import("john_ehlers/sinewave/sinewave.zig");
pub const trend_cycle_mode = @import("john_ehlers/trend_cycle_mode/trend_cycle_mode.zig");
pub const hilbert_transformer_instantaneous_trend_line = @import("john_ehlers/hilbert_transformer_instantaneous_trend_line/hilbert_transformer_instantaneous_trend_line.zig");
pub const mesa_adaptive_moving_average = @import("john_ehlers/mesa_adaptive_moving_average/mesa_adaptive_moving_average.zig");

pub const corona = @import("john_ehlers/corona/corona.zig");
pub const corona_spectrum = @import("john_ehlers/corona_spectrum/corona_spectrum.zig");
pub const corona_signal_to_noise_ratio = @import("john_ehlers/corona_signal_to_noise_ratio/corona_signal_to_noise_ratio.zig");
pub const corona_swing_position = @import("john_ehlers/corona_swing_position/corona_swing_position.zig");
pub const corona_trend_vigor = @import("john_ehlers/corona_trend_vigor/corona_trend_vigor.zig");

pub const goertzel_spectrum = @import("custom/goertzel_spectrum/goertzel_spectrum.zig");
pub const maximum_entropy_spectrum = @import("custom/maximum_entropy_spectrum/maximum_entropy_spectrum.zig");

pub const fractal_dimension_index = @import("jean_philippe_poton/fractal_dimension_index/fractal_dimension_index.zig");
pub const fractal_graph_dimension_index = @import("jean_philippe_poton/fractal_graph_dimension_index/fractal_graph_dimension_index.zig");
pub const fractal_adaptive_simple_moving_average = @import("jean_philippe_poton/fractal_adaptive_simple_moving_average/fractal_adaptive_simple_moving_average.zig");
pub const fractal_adaptive_simple_moving_average_2 = @import("jean_philippe_poton/fractal_adaptive_simple_moving_average_2/fractal_adaptive_simple_moving_average_2.zig");
pub const rescaled_fractal_adaptive_simple_moving_average = @import("jean_philippe_poton/rescaled_fractal_adaptive_simple_moving_average/rescaled_fractal_adaptive_simple_moving_average.zig");
pub const fractal_bands = @import("jean_philippe_poton/fractal_bands/fractal_bands.zig");
pub const fractal_bands_hybride_adaptive = @import("jean_philippe_poton/fractal_bands_hybride_adaptive/fractal_bands_hybride_adaptive.zig");
pub const fractional_bands = @import("jean_philippe_poton/fractional_bands/fractional_bands.zig");
pub const hurst_difference = @import("jean_philippe_poton/hurst_difference/hurst_difference.zig");

pub const schaff_trend_cycle = @import("doug_schaff/schaff_trend_cycle/schaff_trend_cycle.zig");

pub const adaptive_exponential_moving_average = @import("don_mak/adaptive_exponential_moving_average/adaptive_exponential_moving_average.zig");

pub const instantaneous_sine_wave_period = @import("don_mak/instantaneous_sine_wave_period/instantaneous_sine_wave_period.zig");

pub const polynomial_fit_derivative = @import("don_mak/polynomial_fit_derivative/polynomial_fit_derivative.zig");

pub const mexican_hat_wavelet = @import("don_mak/mexican_hat_wavelet/mexican_hat_wavelet.zig");

pub const sinc_wavelet_bandpass = @import("don_mak/sinc_wavelet_bandpass/sinc_wavelet_bandpass.zig");

pub const modified_exponential_moving_average = @import("don_mak/modified_exponential_moving_average/modified_exponential_moving_average.zig");
pub const velocity_corrected_exponential_moving_average = @import("don_mak/velocity_corrected_exponential_moving_average/velocity_corrected_exponential_moving_average.zig");
pub const polynomial_forecast = @import("don_mak/polynomial_forecast/polynomial_forecast.zig");
pub const parabolic_vertex = @import("don_mak/parabolic_vertex/parabolic_vertex.zig");
pub const cubic_vertex = @import("don_mak/cubic_vertex/cubic_vertex.zig");
pub const quantum_price_levels = @import("raymond_lee/quantum_price_levels/quantum_price_levels.zig");
pub const moving_mini_max = @import("zurab_silagadze/moving_mini_max/moving_mini_max.zig");

pub const true_strength_index = @import("william_blau/true_strength_index/true_strength_index.zig");
pub const ergodic_oscillator = @import("william_blau/ergodic_oscillator/ergodic_oscillator.zig");
pub const mean_deviation_index = @import("william_blau/mean_deviation_index/mean_deviation_index.zig");
pub const macd_index = @import("william_blau/macd_index/macd_index.zig");
pub const double_smoothed_momenta = @import("william_blau/double_smoothed_momenta/double_smoothed_momenta.zig");
pub const candlestick_momentum_index = @import("william_blau/candlestick_momentum_index/candlestick_momentum_index.zig");
pub const candlestick_strength_index = @import("william_blau/candlestick_strength_index/candlestick_strength_index.zig");
pub const stochastic_momentum_index = @import("william_blau/stochastic_momentum_index/stochastic_momentum_index.zig");
pub const double_smoothed_stochastic = @import("william_blau/double_smoothed_stochastic/double_smoothed_stochastic.zig");
pub const directional_trend_index = @import("william_blau/directional_trend_index/directional_trend_index.zig");
pub const tick_volume_indicator = @import("william_blau/tick_volume_indicator/tick_volume_indicator.zig");
pub const slope_divergence_tsi_filter = @import("william_blau/slope_divergence_tsi_filter/slope_divergence_tsi_filter.zig");
pub const adx_type_filter = @import("william_blau/adx_type_filter/adx_type_filter.zig");
pub const nonambiguous_trend_filter = @import("william_blau/nonambiguous_trend_filter/nonambiguous_trend_filter.zig");

pub const hilbert_transformer = @import("john_ehlers/hilbert_transformer/hilbert_transformer.zig");
pub const homodyne_discriminator = @import("john_ehlers/hilbert_transformer/homodyne_discriminator.zig");
pub const homodyne_discriminator_unrolled = @import("john_ehlers/hilbert_transformer/homodyne_discriminator_unrolled.zig");
pub const phase_accumulator = @import("john_ehlers/hilbert_transformer/phase_accumulator.zig");
pub const dual_differentiator = @import("john_ehlers/hilbert_transformer/dual_differentiator.zig");
pub const arnaud_legoux_moving_average = @import("arnaud_legoux/arnaud_legoux_moving_average/arnaud_legoux_moving_average.zig");
pub const new_moving_average = @import("manfred_durschner/new_moving_average/new_moving_average.zig");

// Force-include tests from sub-modules.
comptime {
    _ = identifier;
    _ = simple_moving_average;
    _ = weighted_moving_average;
    _ = triangular_moving_average;
    _ = exponential_moving_average;
    _ = momentum;
    _ = rate_of_change;
    _ = rate_of_change_percent;
    _ = rate_of_change_ratio;
    _ = variance;
    _ = standard_deviation;
    _ = absolute_price_oscillator;
    _ = linear_regression;
    _ = pearsons_correlation_coefficient;
    _ = balance_of_power;
    _ = on_balance_volume;
    _ = commodity_channel_index;
    _ = triple_exponential_moving_average_oscillator;
    _ = money_flow_index;
    _ = kaufman_adaptive_moving_average;
    _ = jurik_moving_average;
    _ = jurik_relative_trend_strength_index;
    _ = jurik_zero_lag_velocity;
    _ = jurik_composite_fractal_behavior_index;
    _ = jurik_directional_movement_index;
    _ = jurik_turning_point_oscillator;
    _ = jurik_adaptive_relative_trend_strength_index;
    _ = jurik_adaptive_zero_lag_velocity;
    _ = jurik_commodity_channel_index;
    _ = jurik_fractal_adaptive_zero_lag_velocity;
    _ = jurik_wavelet_sampler;
    _ = stochastic;
    _ = adaptive_trend_and_cycle_filter;
    _ = double_exponential_moving_average;
    _ = triple_exponential_moving_average;
    _ = t2_exponential_moving_average;
    _ = t3_exponential_moving_average;
    _ = percentage_price_oscillator;
    _ = moving_average_convergence_divergence;
    _ = bollinger_bands;
    _ = bollinger_bands_trend;
    _ = williams_percent_r;
    _ = ultimate_oscillator;
    _ = advance_decline;
    _ = advance_decline_oscillator;
    _ = aroon;
    _ = chande_momentum_oscillator;
    _ = stochastic_relative_strength_index;
    _ = true_range;
    _ = directional_movement_plus;
    _ = directional_movement_minus;
    _ = relative_strength_index;
    _ = parabolic_stop_and_reverse;
    _ = average_true_range;
    _ = normalized_average_true_range;
    _ = directional_indicator_plus;
    _ = directional_indicator_minus;
    _ = directional_movement_index;
    _ = average_directional_movement_index;
    _ = average_directional_movement_index_rating;
    _ = super_smoother;
    _ = roofing_filter;
    _ = instantaneous_trend_line;
    _ = cyber_cycle;
    _ = zero_lag_error_correcting_exponential_moving_average;
    _ = zero_lag_exponential_moving_average;
    _ = center_of_gravity_oscillator;
    _ = fractal_adaptive_moving_average;
    _ = discrete_fourier_transform_spectrum;
    _ = transformed_discrete_fourier_transform_spectrum;
    _ = auto_correlation_heatmap;
    _ = roofed_auto_correlation_heatmap;
    _ = filter_bank_spectrum;
    _ = griffiths_spectrum;
    _ = griffiths_dominant_cycle;
    _ = griffiths_predictor;
    _ = band_pass_indicator;
    _ = decycler;
    _ = decycler_oscillator;
    _ = hurst_coefficient;
    _ = empirical_mode_decomposition;
    _ = deviation_scaled_moving_average;
    _ = deviation_scaled_oscillator;
    _ = ultimate_smoother;
    _ = ultimate_oscillator_ehlers;
    _ = ultimate_bands;
    _ = ultimate_channel;
    _ = ultimate_strength_index;
    _ = universal_oscillator;
    _ = synthetic_oscillator;
    _ = elegant_oscillator;
    _ = cybernetic_oscillator;
    _ = reflex;
    _ = trendflex;
    _ = projected_moving_average;
    _ = laguerre_filter;
    _ = laguerre_oscillator;
    _ = moving_average_difference;
    _ = moving_average_difference_hann;
    _ = auto_correlation_reversals;
    _ = correlation_angle;
    _ = correlation_trend;
    _ = voss_predictive_filter;
    _ = recursive_median_filter;
    _ = median_average_adaptive_filter;
    _ = autotune_filter;
    _ = one_euro_filter;
    _ = super_passband_filter;
    _ = truncated_bandpass_filter;
    _ = jack_and_jill;
    _ = quotient_transform;
    _ = fourier_series_analysis;
    _ = autocorrelation_indicator;
    _ = auto_correlation_periodogram;
    _ = comb_band_pass_spectrum;
    _ = hilbert_transformer;
    _ = homodyne_discriminator;
    _ = homodyne_discriminator_unrolled;
    _ = phase_accumulator;
    _ = dual_differentiator;
    _ = dominant_cycle;
    _ = sine_wave;
    _ = trend_cycle_mode;
    _ = hilbert_transformer_instantaneous_trend_line;
    _ = mesa_adaptive_moving_average;
    _ = corona;
    _ = corona_spectrum;
    _ = corona_signal_to_noise_ratio;
    _ = corona_swing_position;
    _ = corona_trend_vigor;
    _ = goertzel_spectrum;
    _ = maximum_entropy_spectrum;
    _ = fractal_dimension_index;
    _ = fractal_graph_dimension_index;
    _ = fractal_adaptive_simple_moving_average;
    _ = fractal_adaptive_simple_moving_average_2;
    _ = rescaled_fractal_adaptive_simple_moving_average;
    _ = fractal_bands;
    _ = fractal_bands_hybride_adaptive;
    _ = fractional_bands;
    _ = hurst_difference;
    _ = schaff_trend_cycle;
    _ = adaptive_exponential_moving_average;
    _ = instantaneous_sine_wave_period;
    _ = polynomial_fit_derivative;
    _ = mexican_hat_wavelet;
    _ = sinc_wavelet_bandpass;
    _ = modified_exponential_moving_average;
    _ = velocity_corrected_exponential_moving_average;
    _ = polynomial_forecast;
    _ = parabolic_vertex;
    _ = cubic_vertex;
    _ = quantum_price_levels;
    _ = moving_mini_max;
    _ = true_strength_index;
    _ = ergodic_oscillator;
    _ = mean_deviation_index;
    _ = macd_index;
    _ = double_smoothed_momenta;
    _ = candlestick_momentum_index;
    _ = candlestick_strength_index;
    _ = stochastic_momentum_index;
    _ = double_smoothed_stochastic;
    _ = directional_trend_index;
    _ = tick_volume_indicator;
    _ = slope_divergence_tsi_filter;
    _ = adx_type_filter;
    _ = nonambiguous_trend_filter;
    _ = frequency_response;
    _ = factory;
    _ = arnaud_legoux_moving_average;
    _ = new_moving_average;
}

pub const BartelsPeriodicityScore=@import("lars_von_thienen/bartels_periodicity_score/bartels_periodicity_score.zig").BartelsPeriodicityScore;
pub const CompleteCycleScanner=@import("lars_von_thienen/complete_cycle_scanner/complete_cycle_scanner.zig").CompleteCycleScanner;
pub const CompositeCycle=@import("lars_von_thienen/composite_cycle/composite_cycle.zig").CompositeCycle;
pub const CyclePhaseScore=@import("lars_von_thienen/cycle_phase_score/cycle_phase_score.zig").CyclePhaseScore;
pub const CyclePolarity=@import("lars_von_thienen/cycle_polarity/cycle_polarity.zig").CyclePolarity;
pub const CycleStrength=@import("lars_von_thienen/cycle_strength/cycle_strength.zig").CycleStrength;
pub const CycleSwingMomentum=@import("lars_von_thienen/cycle_swing_momentum/cycle_swing_momentum.zig").CycleSwingMomentum;
pub const CyclicSmoothedRelativeStrengthIndex=@import("lars_von_thienen/cyclic_smoothed_relative_strength_index/cyclic_smoothed_relative_strength_index.zig").CyclicSmoothedRelativeStrengthIndex;
pub const DetrendedRhythmOscillators=@import("lars_von_thienen/detrended_rhythm_oscillators/detrended_rhythm_oscillators.zig").DetrendedRhythmOscillators;
pub const DominantMarketVibration=@import("lars_von_thienen/dominant_market_vibration/dominant_market_vibration.zig").DominantMarketVibration;
pub const DynamicCycleExplorer=@import("lars_von_thienen/dynamic_cycle_explorer/dynamic_cycle_explorer.zig").DynamicCycleExplorer;
pub const GoertzelCycleSpectrum=@import("lars_von_thienen/goertzel_cycle_spectrum/goertzel_cycle_spectrum.zig").GoertzelCycleSpectrum;
pub const HodrickPrescottSmoothingAndDetrending=@import("lars_von_thienen/hodrick_prescott_smoothing_and_detrending/hodrick_prescott_smoothing_and_detrending.zig").HodrickPrescottSmoothingAndDetrending;
pub const MetonicRelativeStrengthIndex=@import("lars_von_thienen/metonic_relative_strength_index/metonic_relative_strength_index.zig").MetonicRelativeStrengthIndex;
pub const MetonicSentimentIndex=@import("lars_von_thienen/metonic_sentiment_index/metonic_sentiment_index.zig").MetonicSentimentIndex;
pub const MetonicWilliamsPercentR=@import("lars_von_thienen/metonic_williams_percent_r/metonic_williams_percent_r.zig").MetonicWilliamsPercentR;
pub const PhasingOscillator=@import("lars_von_thienen/phasing_oscillator/phasing_oscillator.zig").PhasingOscillator;
pub const LarsVonThienenZeroLagExponentialMovingAverage=@import("lars_von_thienen/zero_lag_exponential_moving_average/zero_lag_exponential_moving_average.zig").LarsVonThienenZeroLagExponentialMovingAverage;

pub const lvt_annual_model = @import("lars_von_thienen/annual_cycle_model/model.zig");
pub const lvt_superposition_model = @import("lars_von_thienen/harmonic_energy_superposition_wave/model.zig");
pub const lvt_cycle_scanner = @import("lars_von_thienen/cycle_scanner/scanner.zig");
pub const lvt_harmonic_cycle = @import("lars_von_thienen/harmonic_cycle/model.zig");
pub const lvt_explorer_engine = @import("lars_von_thienen/dynamic_cycle_explorer/engine.zig");
pub const lvt_memory = @import("lars_von_thienen/harmonic_cycle/memory.zig");
pub const OutputText = @import("core/build_metadata.zig").OutputText;
comptime {
    _ = BartelsPeriodicityScore;
    _ = CompleteCycleScanner;
    _ = CompositeCycle;
    _ = CyclePhaseScore;
    _ = CyclePolarity;
    _ = CycleStrength;
    _ = CycleSwingMomentum;
    _ = CyclicSmoothedRelativeStrengthIndex;
    _ = DetrendedRhythmOscillators;
    _ = DominantMarketVibration;
    _ = DynamicCycleExplorer;
    _ = GoertzelCycleSpectrum;
    _ = HodrickPrescottSmoothingAndDetrending;
    _ = MetonicRelativeStrengthIndex;
    _ = MetonicSentimentIndex;
    _ = MetonicWilliamsPercentR;
    _ = PhasingOscillator;
    _ = LarsVonThienenZeroLagExponentialMovingAverage;
}

comptime {
    _ = @import("lars_von_thienen/annual_cycle_pattern_decoder/annual_cycle_pattern_decoder.zig");
    _ = @import("lars_von_thienen/harmonic_energy_superposition_wave/harmonic_energy_superposition_wave.zig");
}

pub const lvt_metonic = @import("lars_von_thienen/metonic/calendar.zig");
