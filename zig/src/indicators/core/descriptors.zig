const descriptor_mod = @import("descriptor.zig");
const output_descriptor_mod = @import("output_descriptor.zig");
const identifier_mod = @import("identifier.zig");
const adaptivity_mod = @import("adaptivity.zig");
const input_requirement_mod = @import("input_requirement.zig");
const volume_usage_mod = @import("volume_usage.zig");
const shape_mod = @import("outputs/shape.zig");
const pane_mod = @import("pane.zig");
const role_mod = @import("role.zig");

const Descriptor = descriptor_mod.Descriptor;
const OD = output_descriptor_mod.OutputDescriptor;
const Id = identifier_mod.Identifier;
const A = adaptivity_mod.Adaptivity;
const IR = input_requirement_mod.InputRequirement;
const VU = volume_usage_mod.VolumeUsage;
const S = shape_mod.Shape;
const P = pane_mod.Pane;
const R = role_mod.Role;

/// Static registry of taxonomic descriptors for all implemented indicators.
/// Output Kind values are 1-based (matching Go's iota+1 per-indicator output enums).
pub const descriptors = [_]Descriptor{
    // ── common ──────────────────────────────────────────────────────────
    .{ .identifier = .absolute_price_oscillator, .family = "Common", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own }} },
    .{ .identifier = .exponential_moving_average, .family = "Common", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .smoother, .pane = .price }} },
    .{ .identifier = .linear_regression, .family = "Common", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .scalar, .role = .smoother, .pane = .price },
        .{ .kind = 2, .shape = .scalar, .role = .smoother, .pane = .price },
        .{ .kind = 3, .shape = .scalar, .role = .smoother, .pane = .price },
        .{ .kind = 4, .shape = .scalar, .role = .oscillator, .pane = .own },
        .{ .kind = 5, .shape = .scalar, .role = .oscillator, .pane = .own },
    } },
    .{ .identifier = .momentum, .family = "Common", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own }} },
    .{ .identifier = .pearsons_correlation_coefficient, .family = "Common", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .correlation, .pane = .own }} },
    .{ .identifier = .rate_of_change, .family = "Common", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own }} },
    .{ .identifier = .rate_of_change_percent, .family = "Common", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own }} },
    .{ .identifier = .rate_of_change_ratio, .family = "Common", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own }} },
    .{ .identifier = .simple_moving_average, .family = "Common", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .smoother, .pane = .price }} },
    .{ .identifier = .standard_deviation, .family = "Common", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .volatility, .pane = .own }} },
    .{ .identifier = .triangular_moving_average, .family = "Common", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .smoother, .pane = .price }} },
    .{ .identifier = .variance, .family = "Common", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .volatility, .pane = .own }} },
    .{ .identifier = .weighted_moving_average, .family = "Common", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .smoother, .pane = .price }} },
    // ── arnaud legoux ──────────────────────────────────────────────────────────
    .{ .identifier = .arnaud_legoux_moving_average, .family = "Arnaud Legoux", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .smoother, .pane = .price }} },
    // ── donald lambert ──────────────────────────────────────────────────────────
    .{ .identifier = .commodity_channel_index, .family = "Donald Lambert", .adaptivity = .static_, .input_requirement = .bar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .bounded_oscillator, .pane = .own }} },
    // ── gene quong ──────────────────────────────────────────────────────────
    .{ .identifier = .money_flow_index, .family = "Gene Quong", .adaptivity = .static_, .input_requirement = .bar_input, .volume_usage = .aggregate_bar_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .bounded_oscillator, .pane = .own }} },
    // ── george lane ──────────────────────────────────────────────────────────
    .{ .identifier = .stochastic, .family = "George Lane", .adaptivity = .static_, .input_requirement = .bar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .scalar, .role = .bounded_oscillator, .pane = .own },
        .{ .kind = 2, .shape = .scalar, .role = .bounded_oscillator, .pane = .own },
        .{ .kind = 3, .shape = .scalar, .role = .signal, .pane = .own },
    } },
    // ── gerald appel ──────────────────────────────────────────────────────────
    .{ .identifier = .moving_average_convergence_divergence, .family = "Gerald Appel", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own },
        .{ .kind = 2, .shape = .scalar, .role = .signal, .pane = .own },
        .{ .kind = 3, .shape = .scalar, .role = .histogram, .pane = .own },
    } },
    .{ .identifier = .percentage_price_oscillator, .family = "Gerald Appel", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own }} },
    // ── igor livshin ──────────────────────────────────────────────────────────
    .{ .identifier = .balance_of_power, .family = "Igor Livshin", .adaptivity = .static_, .input_requirement = .bar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .bounded_oscillator, .pane = .own }} },
    // ── jack hutson ──────────────────────────────────────────────────────────
    .{ .identifier = .triple_exponential_moving_average_oscillator, .family = "Jack Hutson", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own }} },
    // ── john bollinger ──────────────────────────────────────────────────────────
    .{ .identifier = .bollinger_bands, .family = "John Bollinger", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .scalar, .role = .envelope, .pane = .price },
        .{ .kind = 2, .shape = .scalar, .role = .smoother, .pane = .price },
        .{ .kind = 3, .shape = .scalar, .role = .envelope, .pane = .price },
        .{ .kind = 4, .shape = .scalar, .role = .volatility, .pane = .own },
        .{ .kind = 5, .shape = .scalar, .role = .bounded_oscillator, .pane = .own },
        .{ .kind = 6, .shape = .band, .role = .envelope, .pane = .price },
    } },
    .{ .identifier = .bollinger_bands_trend, .family = "John Bollinger", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own }} },
    // ── john ehlers ──────────────────────────────────────────────────────────
    .{ .identifier = .auto_correlation_indicator, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .heatmap, .role = .correlation, .pane = .own }} },
    .{ .identifier = .auto_correlation_periodogram, .family = "John Ehlers", .adaptivity = .adaptive, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .heatmap, .role = .spectrum, .pane = .own },
        .{ .kind = 2, .shape = .scalar, .role = .cycle_period, .pane = .own },
    } },
    .{ .identifier = .center_of_gravity_oscillator, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own },
        .{ .kind = 2, .shape = .scalar, .role = .signal, .pane = .own },
    } },
    .{ .identifier = .comb_band_pass_spectrum, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .heatmap, .role = .spectrum, .pane = .own },
        .{ .kind = 2, .shape = .scalar, .role = .cycle_period, .pane = .own },
    } },
    .{ .identifier = .corona_signal_to_noise_ratio, .family = "John Ehlers", .adaptivity = .adaptive, .input_requirement = .bar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .heatmap, .role = .spectrum, .pane = .own },
        .{ .kind = 2, .shape = .scalar, .role = .bounded_oscillator, .pane = .own },
    } },
    .{ .identifier = .corona_spectrum, .family = "John Ehlers", .adaptivity = .adaptive, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .heatmap, .role = .spectrum, .pane = .own },
        .{ .kind = 2, .shape = .scalar, .role = .cycle_period, .pane = .own },
        .{ .kind = 3, .shape = .scalar, .role = .cycle_period, .pane = .own },
    } },
    .{ .identifier = .corona_swing_position, .family = "John Ehlers", .adaptivity = .adaptive, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .heatmap, .role = .spectrum, .pane = .own },
        .{ .kind = 2, .shape = .scalar, .role = .bounded_oscillator, .pane = .own },
    } },
    .{ .identifier = .corona_trend_vigor, .family = "John Ehlers", .adaptivity = .adaptive, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .heatmap, .role = .spectrum, .pane = .own },
        .{ .kind = 2, .shape = .scalar, .role = .oscillator, .pane = .own },
    } },
    .{ .identifier = .cyber_cycle, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own },
        .{ .kind = 2, .shape = .scalar, .role = .signal, .pane = .own },
    } },
    .{ .identifier = .discrete_fourier_transform_spectrum, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .heatmap, .role = .spectrum, .pane = .own },
        .{ .kind = 2, .shape = .scalar, .role = .cycle_period, .pane = .own },
    } },
    .{ .identifier = .dominant_cycle, .family = "John Ehlers", .adaptivity = .adaptive, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .scalar, .role = .cycle_period, .pane = .own },
        .{ .kind = 2, .shape = .scalar, .role = .cycle_period, .pane = .own },
        .{ .kind = 3, .shape = .scalar, .role = .cycle_phase, .pane = .own },
    } },
    .{ .identifier = .fractal_adaptive_moving_average, .family = "John Ehlers", .adaptivity = .adaptive, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .scalar, .role = .smoother, .pane = .price },
        .{ .kind = 2, .shape = .scalar, .role = .fractal_dimension, .pane = .own },
    } },
    .{ .identifier = .hilbert_transformer_instantaneous_trend_line, .family = "John Ehlers", .adaptivity = .adaptive, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .scalar, .role = .smoother, .pane = .price },
        .{ .kind = 2, .shape = .scalar, .role = .cycle_period, .pane = .own },
    } },
    .{ .identifier = .instantaneous_trend_line, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .scalar, .role = .smoother, .pane = .price },
        .{ .kind = 2, .shape = .scalar, .role = .signal, .pane = .price },
    } },
    .{ .identifier = .mesa_adaptive_moving_average, .family = "John Ehlers", .adaptivity = .adaptive, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .scalar, .role = .smoother, .pane = .price },
        .{ .kind = 2, .shape = .scalar, .role = .smoother, .pane = .price },
        .{ .kind = 3, .shape = .band, .role = .envelope, .pane = .price },
    } },
    .{ .identifier = .roofing_filter, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own }} },
    .{ .identifier = .sine_wave, .family = "John Ehlers", .adaptivity = .adaptive, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own },
        .{ .kind = 2, .shape = .scalar, .role = .signal, .pane = .own },
        .{ .kind = 3, .shape = .band, .role = .envelope, .pane = .own },
        .{ .kind = 4, .shape = .scalar, .role = .cycle_period, .pane = .own },
        .{ .kind = 5, .shape = .scalar, .role = .cycle_phase, .pane = .own },
    } },
    .{ .identifier = .super_smoother, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .smoother, .pane = .price }} },
    .{ .identifier = .trend_cycle_mode, .family = "John Ehlers", .adaptivity = .adaptive, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .scalar, .role = .regime_flag, .pane = .own },
        .{ .kind = 2, .shape = .scalar, .role = .regime_flag, .pane = .own },
        .{ .kind = 3, .shape = .scalar, .role = .regime_flag, .pane = .own },
        .{ .kind = 4, .shape = .scalar, .role = .smoother, .pane = .price },
        .{ .kind = 5, .shape = .scalar, .role = .oscillator, .pane = .own },
        .{ .kind = 6, .shape = .scalar, .role = .signal, .pane = .own },
        .{ .kind = 7, .shape = .scalar, .role = .cycle_period, .pane = .own },
        .{ .kind = 8, .shape = .scalar, .role = .cycle_phase, .pane = .own },
    } },
    .{ .identifier = .zero_lag_error_correcting_exponential_moving_average, .family = "John Ehlers", .adaptivity = .adaptive, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .scalar, .role = .smoother, .pane = .price },
        .{ .kind = 2, .shape = .scalar, .role = .smoother, .pane = .price },
    } },
    .{ .identifier = .zero_lag_exponential_moving_average, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .smoother, .pane = .price }} },
    .{ .identifier = .transformed_discrete_fourier_transform_spectrum, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .heatmap, .role = .spectrum, .pane = .own },
        .{ .kind = 2, .shape = .scalar, .role = .cycle_period, .pane = .own },
    } },
    .{ .identifier = .auto_correlation_heatmap, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .heatmap, .role = .correlation, .pane = .own },
    } },
    .{ .identifier = .roofed_auto_correlation_heatmap, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .heatmap, .role = .correlation, .pane = .own },
    } },
    .{ .identifier = .filter_bank_spectrum, .family = "John Ehlers", .adaptivity = .adaptive, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .heatmap, .role = .spectrum, .pane = .own },
        .{ .kind = 2, .shape = .scalar, .role = .cycle_period, .pane = .own },
        .{ .kind = 3, .shape = .scalar, .role = .oscillator, .pane = .own },
        .{ .kind = 4, .shape = .scalar, .role = .signal, .pane = .own },
    } },
    .{ .identifier = .griffiths_spectrum, .family = "John Ehlers", .adaptivity = .adaptive, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .heatmap, .role = .spectrum, .pane = .own },
        .{ .kind = 2, .shape = .scalar, .role = .cycle_period, .pane = .own },
    } },
    .{ .identifier = .griffiths_dominant_cycle, .family = "John Ehlers", .adaptivity = .adaptive, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .scalar, .role = .cycle_period, .pane = .own },
    } },
    .{ .identifier = .griffiths_predictor, .family = "John Ehlers", .adaptivity = .adaptive, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own },
        .{ .kind = 2, .shape = .scalar, .role = .signal, .pane = .own },
    } },
    .{ .identifier = .band_pass_indicator, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own },
        .{ .kind = 2, .shape = .scalar, .role = .signal, .pane = .own },
    } },
    .{ .identifier = .decycler, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .smoother, .pane = .price }} },
    .{ .identifier = .decycler_oscillator, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own }} },
    .{ .identifier = .hurst_coefficient, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .fractal_dimension, .pane = .own }} },
    .{ .identifier = .empirical_mode_decomposition, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own },
        .{ .kind = 2, .shape = .scalar, .role = .envelope, .pane = .own },
        .{ .kind = 3, .shape = .scalar, .role = .envelope, .pane = .own },
        .{ .kind = 4, .shape = .scalar, .role = .envelope, .pane = .own },
        .{ .kind = 5, .shape = .scalar, .role = .envelope, .pane = .own },
    } },
    .{ .identifier = .deviation_scaled_moving_average, .family = "John Ehlers", .adaptivity = .adaptive, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .smoother, .pane = .price }} },
    .{ .identifier = .deviation_scaled_oscillator, .family = "John Ehlers", .adaptivity = .adaptive, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own }} },
    .{ .identifier = .ultimate_smoother, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .smoother, .pane = .price }} },
    .{ .identifier = .ultimate_oscillator_ehlers, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own }} },
    .{ .identifier = .ultimate_bands, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .scalar, .role = .smoother, .pane = .price },
        .{ .kind = 2, .shape = .scalar, .role = .volatility, .pane = .own },
        .{ .kind = 3, .shape = .scalar, .role = .envelope, .pane = .price },
        .{ .kind = 4, .shape = .scalar, .role = .envelope, .pane = .price },
        .{ .kind = 5, .shape = .band, .role = .envelope, .pane = .price },
    } },
    .{ .identifier = .ultimate_channel, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .bar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .scalar, .role = .smoother, .pane = .price },
        .{ .kind = 2, .shape = .scalar, .role = .volatility, .pane = .own },
        .{ .kind = 3, .shape = .scalar, .role = .envelope, .pane = .price },
        .{ .kind = 4, .shape = .scalar, .role = .envelope, .pane = .price },
        .{ .kind = 5, .shape = .band, .role = .envelope, .pane = .price },
    } },
    .{ .identifier = .ultimate_strength_index, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .bounded_oscillator, .pane = .own }} },
    .{ .identifier = .universal_oscillator, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .bounded_oscillator, .pane = .own }} },
    .{ .identifier = .synthetic_oscillator, .family = "John Ehlers", .adaptivity = .adaptive, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .bounded_oscillator, .pane = .own }} },
    .{ .identifier = .elegant_oscillator, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own }} },
    .{ .identifier = .cybernetic_oscillator, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own }} },
    .{ .identifier = .reflex, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own }} },
    .{ .identifier = .trendflex, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own }} },
    .{ .identifier = .projected_moving_average, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .scalar, .role = .smoother, .pane = .price },
        .{ .kind = 2, .shape = .scalar, .role = .oscillator, .pane = .own },
        .{ .kind = 3, .shape = .scalar, .role = .forecast, .pane = .price },
        .{ .kind = 4, .shape = .scalar, .role = .signal, .pane = .own },
        .{ .kind = 5, .shape = .scalar, .role = .smoother, .pane = .price },
    } },
    .{ .identifier = .laguerre_filter, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .scalar, .role = .smoother, .pane = .price },
        .{ .kind = 2, .shape = .scalar, .role = .smoother, .pane = .price },
    } },
    .{ .identifier = .laguerre_oscillator, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own }} },
    .{ .identifier = .moving_average_difference, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own }} },
    .{ .identifier = .moving_average_difference_hann, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own }} },
    .{ .identifier = .auto_correlation_reversals, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .scalar, .role = .reversal, .pane = .own },
        .{ .kind = 2, .shape = .scalar, .role = .bounded_oscillator, .pane = .own },
    } },
    .{ .identifier = .correlation_angle, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .scalar, .role = .cycle_phase, .pane = .own },
        .{ .kind = 2, .shape = .scalar, .role = .regime_flag, .pane = .own },
        .{ .kind = 3, .shape = .scalar, .role = .correlation, .pane = .own },
        .{ .kind = 4, .shape = .scalar, .role = .correlation, .pane = .own },
    } },
    .{ .identifier = .correlation_trend, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .correlation, .pane = .own }} },
    .{ .identifier = .voss_predictive_filter, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own },
        .{ .kind = 2, .shape = .scalar, .role = .signal, .pane = .own },
    } },
    .{ .identifier = .recursive_median_filter, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .smoother, .pane = .price }} },
    .{ .identifier = .median_average_adaptive_filter, .family = "John Ehlers", .adaptivity = .adaptive, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .smoother, .pane = .price }} },
    .{ .identifier = .auto_tune_filter, .family = "John Ehlers", .adaptivity = .adaptive, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own },
        .{ .kind = 2, .shape = .scalar, .role = .signal, .pane = .own },
        .{ .kind = 3, .shape = .scalar, .role = .cycle_period, .pane = .own },
        .{ .kind = 4, .shape = .scalar, .role = .correlation, .pane = .own },
        .{ .kind = 5, .shape = .scalar, .role = .oscillator, .pane = .own },
    } },
    .{ .identifier = .one_euro_filter, .family = "John Ehlers", .adaptivity = .adaptive, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .smoother, .pane = .price }} },
    .{ .identifier = .super_passband_filter, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own },
        .{ .kind = 2, .shape = .scalar, .role = .envelope, .pane = .own },
        .{ .kind = 3, .shape = .scalar, .role = .envelope, .pane = .own },
        .{ .kind = 4, .shape = .band, .role = .envelope, .pane = .own },
    } },
    .{ .identifier = .truncated_bandpass_filter, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own },
        .{ .kind = 2, .shape = .scalar, .role = .oscillator, .pane = .own },
    } },
    .{ .identifier = .jack_and_jill, .family = "John Ehlers", .adaptivity = .adaptive, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .scalar, .role = .smoother, .pane = .price },
        .{ .kind = 2, .shape = .scalar, .role = .smoother, .pane = .price },
        .{ .kind = 3, .shape = .scalar, .role = .oscillator, .pane = .own },
        .{ .kind = 4, .shape = .band, .role = .envelope, .pane = .price },
    } },
    .{ .identifier = .quotient_transform, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .bounded_oscillator, .pane = .own }} },
    .{ .identifier = .fourier_series_analysis, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own },
        .{ .kind = 2, .shape = .scalar, .role = .signal, .pane = .own },
    } },

    .{ .identifier = .am_detector, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .bar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .volatility, .pane = .own }} },
    .{ .identifier = .fm_demodulator, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .bar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own }} },
    .{ .identifier = .reversion_index, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .scalar, .role = .bounded_oscillator, .pane = .own },
        .{ .kind = 2, .shape = .scalar, .role = .oscillator, .pane = .own },
        .{ .kind = 3, .shape = .scalar, .role = .signal, .pane = .own },
        .{ .kind = 4, .shape = .band, .role = .envelope, .pane = .own },
    } },
    .{ .identifier = .relative_vigor_index, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .bar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .scalar, .role = .bounded_oscillator, .pane = .own },
        .{ .kind = 2, .shape = .scalar, .role = .signal, .pane = .own },
    } },
    .{ .identifier = .continuation_index, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .bounded_oscillator, .pane = .own }} },
    .{ .identifier = .even_better_sinewave, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .bounded_oscillator, .pane = .own }} },
    .{ .identifier = .hilbert_transformer_indicator, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .scalar, .role = .bounded_oscillator, .pane = .own },
        .{ .kind = 2, .shape = .scalar, .role = .oscillator, .pane = .own },
    } },
    .{ .identifier = .mesa_stochastic, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own }} },
    .{ .identifier = .swiss_army_knife, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own }} },
    .{ .identifier = .fisher_adaptive_relative_strength_index, .family = "John Ehlers", .adaptivity = .adaptive, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .scalar, .role = .bounded_oscillator, .pane = .own },
        .{ .kind = 2, .shape = .scalar, .role = .cycle_period, .pane = .own },
        .{ .kind = 3, .shape = .scalar, .role = .cycle_period, .pane = .own },
    } },

    .{ .identifier = .fisher_deviation_scaled_oscillator, .family = "John Ehlers", .adaptivity = .adaptive, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own }} },
    .{ .identifier = .inverse_fisher_adaptive_stochastic, .family = "John Ehlers", .adaptivity = .adaptive, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .scalar, .role = .bounded_oscillator, .pane = .own },
        .{ .kind = 2, .shape = .scalar, .role = .signal, .pane = .own },
        .{ .kind = 3, .shape = .scalar, .role = .cycle_period, .pane = .own },
        .{ .kind = 4, .shape = .scalar, .role = .cycle_period, .pane = .own },
    } },
    .{ .identifier = .inverse_fisher_cyber_cycle, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .bounded_oscillator, .pane = .own }} },
    .{ .identifier = .directional_movement_hann, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .bar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .directional, .pane = .own }} },
    .{ .identifier = .rsi_hann, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .bounded_oscillator, .pane = .own }} },
    .{ .identifier = .rsi_net, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{ .{ .kind = 1, .shape = .scalar, .role = .bounded_oscillator, .pane = .own }, .{ .kind = 2, .shape = .scalar, .role = .correlation, .pane = .own } } },
    .{ .identifier = .rocket_rsi, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .bounded_oscillator, .pane = .own }} },
    .{ .identifier = .my_rsi, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .bounded_oscillator, .pane = .own }} },
    .{ .identifier = .modified_relative_strength_index, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own }} },

    .{ .identifier = .adaptive_relative_strength_index, .family = "John Ehlers", .adaptivity = .adaptive, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own },
        .{ .kind = 2, .shape = .scalar, .role = .cycle_period, .pane = .own },
        .{ .kind = 3, .shape = .scalar, .role = .cycle_period, .pane = .own },
    } },

    .{ .identifier = .adaptive_super_smoother, .family = "John Ehlers", .adaptivity = .adaptive, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .scalar, .role = .smoother, .pane = .price },
        .{ .kind = 2, .shape = .scalar, .role = .smoother, .pane = .price },
        .{ .kind = 3, .shape = .scalar, .role = .oscillator, .pane = .own },
        .{ .kind = 4, .shape = .scalar, .role = .cycle_period, .pane = .own },
    } },

    .{ .identifier = .adaptive_stochastic, .family = "John Ehlers", .adaptivity = .adaptive, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own },
        .{ .kind = 2, .shape = .scalar, .role = .cycle_period, .pane = .own },
        .{ .kind = 3, .shape = .scalar, .role = .cycle_period, .pane = .own },
    } },

    .{ .identifier = .adaptive_band_pass_indicator, .family = "John Ehlers", .adaptivity = .adaptive, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .scalar, .role = .bounded_oscillator, .pane = .own },
        .{ .kind = 2, .shape = .scalar, .role = .signal, .pane = .own },
        .{ .kind = 3, .shape = .scalar, .role = .cycle_period, .pane = .own },
        .{ .kind = 4, .shape = .scalar, .role = .cycle_period, .pane = .own },
    } },

    .{ .identifier = .adaptive_commodity_channel_index, .family = "John Ehlers", .adaptivity = .adaptive, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own },
        .{ .kind = 2, .shape = .scalar, .role = .cycle_period, .pane = .own },
        .{ .kind = 3, .shape = .scalar, .role = .cycle_period, .pane = .own },
    } },

    .{ .identifier = .swami_commodity_channel_index, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .bar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .heatmap, .role = .bounded_oscillator, .pane = .own },
    } },
    .{ .identifier = .swami_relative_strength_index, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .heatmap, .role = .bounded_oscillator, .pane = .own },
    } },
    .{ .identifier = .swami_stochastic, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .heatmap, .role = .bounded_oscillator, .pane = .own },
    } },
    .{ .identifier = .swami_aroon, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .bar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .heatmap, .role = .regime_flag, .pane = .own },
    } },
    .{ .identifier = .swami_convolution, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .heatmap, .role = .bounded_oscillator, .pane = .own },
    } },
    .{ .identifier = .swami_market_mode, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .heatmap, .role = .regime_flag, .pane = .own },
    } },
    .{ .identifier = .swami_swing_wave, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .heatmap, .role = .oscillator, .pane = .own },
    } },
    .{ .identifier = .reverse_ema, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own },
    } },
    // ── joseph granville ──────────────────────────────────────────────────────────
    .{ .identifier = .on_balance_volume, .family = "Joseph Granville", .adaptivity = .static_, .input_requirement = .bar_input, .volume_usage = .aggregate_bar_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .volume_flow, .pane = .own }} },
    // ── larry williams ──────────────────────────────────────────────────────────
    .{ .identifier = .ultimate_oscillator, .family = "Larry Williams", .adaptivity = .static_, .input_requirement = .bar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .bounded_oscillator, .pane = .own }} },
    .{ .identifier = .williams_percent_r, .family = "Larry Williams", .adaptivity = .static_, .input_requirement = .bar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .bounded_oscillator, .pane = .own }} },
    // ── manfred durschner ──────────────────────────────────────────────────────────
    // ── lars von thienen ──────────────────────────────────────────────────
    .{.identifier=.bartels_periodicity_score,.family="Lars von Thienen",.adaptivity=.static_,.input_requirement=.scalar_input,.volume_usage=.no_volume,.outputs=&[_]OD{.{.kind=1,.shape=.scalar,.role=.oscillator,.pane=.own},.{.kind=2,.shape=.scalar,.role=.bounded_oscillator,.pane=.own},.{.kind=3,.shape=.scalar,.role=.oscillator,.pane=.own}}},
    .{.identifier=.complete_cycle_scanner,.family="Lars von Thienen",.adaptivity=.adaptive,.input_requirement=.scalar_input,.volume_usage=.no_volume,.outputs=&[_]OD{.{.kind=1,.shape=.heatmap,.role=.spectrum,.pane=.own},.{.kind=2,.shape=.heatmap,.role=.spectrum,.pane=.own},.{.kind=3,.shape=.scalar,.role=.cycle_period,.pane=.own},.{.kind=4,.shape=.scalar,.role=.oscillator,.pane=.own}}},
    .{.identifier=.composite_cycle,.family="Lars von Thienen",.adaptivity=.static_,.input_requirement=.scalar_input,.volume_usage=.no_volume,.outputs=&[_]OD{.{.kind=1,.shape=.scalar,.role=.cycle_phase,.pane=.own},.{.kind=2,.shape=.scalar,.role=.oscillator,.pane=.own},.{.kind=3,.shape=.scalar,.role=.cycle_phase,.pane=.own}}},
    .{.identifier=.cycle_phase_score,.family="Lars von Thienen",.adaptivity=.adaptive,.input_requirement=.scalar_input,.volume_usage=.no_volume,.outputs=&[_]OD{.{.kind=1,.shape=.scalar,.role=.bounded_oscillator,.pane=.own},.{.kind=2,.shape=.scalar,.role=.cycle_period,.pane=.own},.{.kind=3,.shape=.scalar,.role=.cycle_phase,.pane=.own}}},
    .{.identifier=.cycle_polarity,.family="Lars von Thienen",.adaptivity=.static_,.input_requirement=.scalar_input,.volume_usage=.no_volume,.outputs=&[_]OD{.{.kind=1,.shape=.scalar,.role=.regime_flag,.pane=.own},.{.kind=2,.shape=.scalar,.role=.cycle_phase,.pane=.own},.{.kind=3,.shape=.scalar,.role=.cycle_phase,.pane=.own},.{.kind=4,.shape=.scalar,.role=.oscillator,.pane=.own},.{.kind=5,.shape=.scalar,.role=.oscillator,.pane=.own}}},
    .{.identifier=.cycle_strength,.family="Lars von Thienen",.adaptivity=.static_,.input_requirement=.scalar_input,.volume_usage=.no_volume,.outputs=&[_]OD{.{.kind=1,.shape=.scalar,.role=.oscillator,.pane=.own},.{.kind=2,.shape=.scalar,.role=.oscillator,.pane=.own},.{.kind=3,.shape=.scalar,.role=.cycle_phase,.pane=.own}}},
    .{.identifier=.cycle_swing_momentum,.family="Lars von Thienen",.adaptivity=.static_,.input_requirement=.scalar_input,.volume_usage=.no_volume,.outputs=&[_]OD{.{.kind=1,.shape=.scalar,.role=.oscillator,.pane=.own},.{.kind=2,.shape=.scalar,.role=.envelope,.pane=.own},.{.kind=3,.shape=.scalar,.role=.envelope,.pane=.own},.{.kind=4,.shape=.scalar,.role=.regime_flag,.pane=.own},.{.kind=5,.shape=.band,.role=.envelope,.pane=.own}}},
    .{.identifier=.cyclic_smoothed_relative_strength_index,.family="Lars von Thienen",.adaptivity=.static_,.input_requirement=.scalar_input,.volume_usage=.no_volume,.outputs=&[_]OD{.{.kind=1,.shape=.scalar,.role=.bounded_oscillator,.pane=.own},.{.kind=2,.shape=.scalar,.role=.envelope,.pane=.own},.{.kind=3,.shape=.scalar,.role=.envelope,.pane=.own},.{.kind=4,.shape=.band,.role=.envelope,.pane=.own}}},
    .{.identifier=.detrended_rhythm_oscillators,.family="Lars von Thienen",.adaptivity=.static_,.input_requirement=.scalar_input,.volume_usage=.no_volume,.outputs=&[_]OD{.{.kind=1,.shape=.scalar,.role=.oscillator,.pane=.own},.{.kind=2,.shape=.scalar,.role=.regime_flag,.pane=.own},.{.kind=3,.shape=.scalar,.role=.cycle_period,.pane=.own},.{.kind=4,.shape=.scalar,.role=.oscillator,.pane=.own},.{.kind=5,.shape=.scalar,.role=.reversal,.pane=.own}}},
    .{.identifier=.dominant_market_vibration,.family="Lars von Thienen",.adaptivity=.adaptive,.input_requirement=.scalar_input,.volume_usage=.no_volume,.outputs=&[_]OD{.{.kind=1,.shape=.scalar,.role=.cycle_period,.pane=.own},.{.kind=2,.shape=.scalar,.role=.oscillator,.pane=.own},.{.kind=3,.shape=.scalar,.role=.cycle_phase,.pane=.own},.{.kind=4,.shape=.scalar,.role=.oscillator,.pane=.own},.{.kind=5,.shape=.scalar,.role=.bounded_oscillator,.pane=.own},.{.kind=6,.shape=.scalar,.role=.cycle_phase,.pane=.own},.{.kind=7,.shape=.scalar,.role=.oscillator,.pane=.own},.{.kind=8,.shape=.scalar,.role=.reversal,.pane=.own},.{.kind=9,.shape=.scalar,.role=.reversal,.pane=.own}}},
    .{.identifier=.dynamic_cycle_explorer,.family="Lars von Thienen",.adaptivity=.adaptive,.input_requirement=.scalar_input,.volume_usage=.no_volume,.outputs=&[_]OD{.{.kind=1,.shape=.scalar,.role=.cycle_phase,.pane=.own},.{.kind=2,.shape=.scalar,.role=.cycle_period,.pane=.own},.{.kind=3,.shape=.scalar,.role=.cycle_phase,.pane=.own},.{.kind=4,.shape=.scalar,.role=.reversal,.pane=.own},.{.kind=5,.shape=.scalar,.role=.reversal,.pane=.own},.{.kind=6,.shape=.scalar,.role=.oscillator,.pane=.own},.{.kind=7,.shape=.scalar,.role=.reversal,.pane=.own},.{.kind=8,.shape=.scalar,.role=.cycle_phase,.pane=.own},.{.kind=9,.shape=.polyline,.role=.polyline,.pane=.own}}},
    .{.identifier=.goertzel_cycle_spectrum,.family="Lars von Thienen",.adaptivity=.static_,.input_requirement=.scalar_input,.volume_usage=.no_volume,.outputs=&[_]OD{.{.kind=1,.shape=.heatmap,.role=.spectrum,.pane=.own},.{.kind=2,.shape=.heatmap,.role=.spectrum,.pane=.own},.{.kind=3,.shape=.heatmap,.role=.spectrum,.pane=.own},.{.kind=4,.shape=.scalar,.role=.cycle_period,.pane=.own},.{.kind=5,.shape=.scalar,.role=.oscillator,.pane=.own},.{.kind=6,.shape=.scalar,.role=.cycle_phase,.pane=.own}}},
    .{.identifier=.hodrick_prescott_smoothing_and_detrending,.family="Lars von Thienen",.adaptivity=.static_,.input_requirement=.scalar_input,.volume_usage=.no_volume,.outputs=&[_]OD{.{.kind=1,.shape=.scalar,.role=.smoother,.pane=.price},.{.kind=2,.shape=.scalar,.role=.oscillator,.pane=.own}}},
    .{.identifier=.metonic_relative_strength_index,.family="Lars von Thienen",.adaptivity=.static_,.input_requirement=.scalar_input,.volume_usage=.no_volume,.outputs=&[_]OD{.{.kind=1,.shape=.scalar,.role=.bounded_oscillator,.pane=.own},.{.kind=2,.shape=.scalar,.role=.bounded_oscillator,.pane=.own}}},
    .{.identifier=.metonic_sentiment_index,.family="Lars von Thienen",.adaptivity=.static_,.input_requirement=.bar_input,.volume_usage=.no_volume,.outputs=&[_]OD{.{.kind=1,.shape=.scalar,.role=.bounded_oscillator,.pane=.own},.{.kind=2,.shape=.scalar,.role=.bounded_oscillator,.pane=.own},.{.kind=3,.shape=.scalar,.role=.smoother,.pane=.price},.{.kind=4,.shape=.scalar,.role=.smoother,.pane=.price}}},
    .{.identifier=.metonic_williams_percent_r,.family="Lars von Thienen",.adaptivity=.static_,.input_requirement=.bar_input,.volume_usage=.no_volume,.outputs=&[_]OD{.{.kind=1,.shape=.scalar,.role=.bounded_oscillator,.pane=.own},.{.kind=2,.shape=.scalar,.role=.bounded_oscillator,.pane=.own}}},
    .{.identifier=.phasing_oscillator,.family="Lars von Thienen",.adaptivity=.adaptive,.input_requirement=.scalar_input,.volume_usage=.no_volume,.outputs=&[_]OD{.{.kind=1,.shape=.scalar,.role=.bounded_oscillator,.pane=.own},.{.kind=2,.shape=.scalar,.role=.bounded_oscillator,.pane=.own},.{.kind=3,.shape=.scalar,.role=.bounded_oscillator,.pane=.own},.{.kind=4,.shape=.scalar,.role=.cycle_period,.pane=.own},.{.kind=5,.shape=.scalar,.role=.cycle_period,.pane=.own}}},
    .{.identifier=.lars_von_thienen_zero_lag_exponential_moving_average,.family="Lars von Thienen",.adaptivity=.static_,.input_requirement=.scalar_input,.volume_usage=.no_volume,.outputs=&[_]OD{.{.kind=1,.shape=.scalar,.role=.smoother,.pane=.price}}},

    .{ .identifier = .new_moving_average, .family = "Manfred Dürschner", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .smoother, .pane = .price }} },
    // ── marc chaikin ──────────────────────────────────────────────────────────
    .{ .identifier = .advance_decline, .family = "Marc Chaikin", .adaptivity = .static_, .input_requirement = .bar_input, .volume_usage = .aggregate_bar_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .volume_flow, .pane = .own }} },
    .{ .identifier = .advance_decline_oscillator, .family = "Marc Chaikin", .adaptivity = .static_, .input_requirement = .bar_input, .volume_usage = .aggregate_bar_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .volume_flow, .pane = .own }} },
    // ── mark jurik ──────────────────────────────────────────────────────────
    .{ .identifier = .jurik_adaptive_relative_trend_strength_index, .family = "Mark Jurik", .adaptivity = .adaptive, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own }} },
    .{ .identifier = .jurik_adaptive_zero_lag_velocity, .family = "Mark Jurik", .adaptivity = .adaptive, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own }} },
    .{ .identifier = .jurik_commodity_channel_index, .family = "Mark Jurik", .adaptivity = .adaptive, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own }} },
    .{ .identifier = .jurik_composite_fractal_behavior_index, .family = "Mark Jurik", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own }} },
    .{ .identifier = .jurik_directional_movement_index, .family = "Mark Jurik", .adaptivity = .adaptive, .input_requirement = .bar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own },
        .{ .kind = 2, .shape = .scalar, .role = .oscillator, .pane = .own },
        .{ .kind = 3, .shape = .scalar, .role = .oscillator, .pane = .own },
    } },
    .{ .identifier = .jurik_fractal_adaptive_zero_lag_velocity, .family = "Mark Jurik", .adaptivity = .adaptive, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own }} },
    .{ .identifier = .jurik_moving_average, .family = "Mark Jurik", .adaptivity = .adaptive, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .smoother, .pane = .price }} },
    .{ .identifier = .jurik_relative_trend_strength_index, .family = "Mark Jurik", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own }} },
    .{ .identifier = .jurik_turning_point_oscillator, .family = "Mark Jurik", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own }} },
    .{ .identifier = .jurik_wavelet_sampler, .family = "Mark Jurik", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .smoother, .pane = .price }} },
    .{ .identifier = .jurik_zero_lag_velocity, .family = "Mark Jurik", .adaptivity = .adaptive, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own }} },
    // ── patrick mulloy ──────────────────────────────────────────────────────────
    .{ .identifier = .double_exponential_moving_average, .family = "Patrick Mulloy", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .smoother, .pane = .price }} },
    .{ .identifier = .triple_exponential_moving_average, .family = "Patrick Mulloy", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .smoother, .pane = .price }} },
    // ── perry kaufman ──────────────────────────────────────────────────────────
    .{ .identifier = .kaufman_adaptive_moving_average, .family = "Perry Kaufman", .adaptivity = .adaptive, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .smoother, .pane = .price }} },
    // ── tim tillson ──────────────────────────────────────────────────────────
    .{ .identifier = .t2_exponential_moving_average, .family = "Tim Tillson", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .smoother, .pane = .price }} },
    .{ .identifier = .t3_exponential_moving_average, .family = "Tim Tillson", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .smoother, .pane = .price }} },
    // ── tushar chande ──────────────────────────────────────────────────────────
    .{ .identifier = .aroon, .family = "Tushar Chande", .adaptivity = .static_, .input_requirement = .bar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .scalar, .role = .bounded_oscillator, .pane = .own },
        .{ .kind = 2, .shape = .scalar, .role = .bounded_oscillator, .pane = .own },
        .{ .kind = 3, .shape = .scalar, .role = .oscillator, .pane = .own },
    } },
    .{ .identifier = .chande_momentum_oscillator, .family = "Tushar Chande", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .bounded_oscillator, .pane = .own }} },
    .{ .identifier = .stochastic_relative_strength_index, .family = "Tushar Chande", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .scalar, .role = .bounded_oscillator, .pane = .own },
        .{ .kind = 2, .shape = .scalar, .role = .signal, .pane = .own },
    } },
    // ── vladimir kravchuk ──────────────────────────────────────────────────────────
    .{ .identifier = .adaptive_trend_and_cycle_filter, .family = "Vladimir Kravchuk", .adaptivity = .adaptive, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .scalar, .role = .smoother, .pane = .price },
        .{ .kind = 2, .shape = .scalar, .role = .smoother, .pane = .price },
        .{ .kind = 3, .shape = .scalar, .role = .smoother, .pane = .price },
        .{ .kind = 4, .shape = .scalar, .role = .smoother, .pane = .price },
        .{ .kind = 5, .shape = .scalar, .role = .smoother, .pane = .price },
        .{ .kind = 6, .shape = .scalar, .role = .oscillator, .pane = .own },
        .{ .kind = 7, .shape = .scalar, .role = .oscillator, .pane = .own },
        .{ .kind = 8, .shape = .scalar, .role = .oscillator, .pane = .own },
    } },
    // ── welles wilder ──────────────────────────────────────────────────────────
    .{ .identifier = .average_directional_movement_index, .family = "Welles Wilder", .adaptivity = .static_, .input_requirement = .bar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .scalar, .role = .bounded_oscillator, .pane = .own },
        .{ .kind = 2, .shape = .scalar, .role = .bounded_oscillator, .pane = .own },
        .{ .kind = 3, .shape = .scalar, .role = .directional, .pane = .own },
        .{ .kind = 4, .shape = .scalar, .role = .directional, .pane = .own },
        .{ .kind = 5, .shape = .scalar, .role = .directional, .pane = .own },
        .{ .kind = 6, .shape = .scalar, .role = .directional, .pane = .own },
        .{ .kind = 7, .shape = .scalar, .role = .volatility, .pane = .own },
        .{ .kind = 8, .shape = .scalar, .role = .volatility, .pane = .own },
    } },
    .{ .identifier = .average_directional_movement_index_rating, .family = "Welles Wilder", .adaptivity = .static_, .input_requirement = .bar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .scalar, .role = .bounded_oscillator, .pane = .own },
        .{ .kind = 2, .shape = .scalar, .role = .bounded_oscillator, .pane = .own },
        .{ .kind = 3, .shape = .scalar, .role = .bounded_oscillator, .pane = .own },
        .{ .kind = 4, .shape = .scalar, .role = .directional, .pane = .own },
        .{ .kind = 5, .shape = .scalar, .role = .directional, .pane = .own },
        .{ .kind = 6, .shape = .scalar, .role = .directional, .pane = .own },
        .{ .kind = 7, .shape = .scalar, .role = .directional, .pane = .own },
        .{ .kind = 8, .shape = .scalar, .role = .volatility, .pane = .own },
        .{ .kind = 9, .shape = .scalar, .role = .volatility, .pane = .own },
    } },
    .{ .identifier = .average_true_range, .family = "Welles Wilder", .adaptivity = .static_, .input_requirement = .bar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .volatility, .pane = .own }} },
    .{ .identifier = .directional_indicator_minus, .family = "Welles Wilder", .adaptivity = .static_, .input_requirement = .bar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .scalar, .role = .directional, .pane = .own },
        .{ .kind = 2, .shape = .scalar, .role = .directional, .pane = .own },
        .{ .kind = 3, .shape = .scalar, .role = .volatility, .pane = .own },
        .{ .kind = 4, .shape = .scalar, .role = .volatility, .pane = .own },
    } },
    .{ .identifier = .directional_indicator_plus, .family = "Welles Wilder", .adaptivity = .static_, .input_requirement = .bar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .scalar, .role = .directional, .pane = .own },
        .{ .kind = 2, .shape = .scalar, .role = .directional, .pane = .own },
        .{ .kind = 3, .shape = .scalar, .role = .volatility, .pane = .own },
        .{ .kind = 4, .shape = .scalar, .role = .volatility, .pane = .own },
    } },
    .{ .identifier = .directional_movement_index, .family = "Welles Wilder", .adaptivity = .static_, .input_requirement = .bar_input, .volume_usage = .no_volume, .outputs = &[_]OD{
        .{ .kind = 1, .shape = .scalar, .role = .bounded_oscillator, .pane = .own },
        .{ .kind = 2, .shape = .scalar, .role = .directional, .pane = .own },
        .{ .kind = 3, .shape = .scalar, .role = .directional, .pane = .own },
        .{ .kind = 4, .shape = .scalar, .role = .directional, .pane = .own },
        .{ .kind = 5, .shape = .scalar, .role = .directional, .pane = .own },
        .{ .kind = 6, .shape = .scalar, .role = .volatility, .pane = .own },
        .{ .kind = 7, .shape = .scalar, .role = .volatility, .pane = .own },
    } },
    .{ .identifier = .directional_movement_minus, .family = "Welles Wilder", .adaptivity = .static_, .input_requirement = .bar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .directional, .pane = .own }} },
    .{ .identifier = .directional_movement_plus, .family = "Welles Wilder", .adaptivity = .static_, .input_requirement = .bar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .directional, .pane = .own }} },
    .{ .identifier = .normalized_average_true_range, .family = "Welles Wilder", .adaptivity = .static_, .input_requirement = .bar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .volatility, .pane = .own }} },
    .{ .identifier = .parabolic_stop_and_reverse, .family = "Welles Wilder", .adaptivity = .static_, .input_requirement = .bar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .overlay, .pane = .price }} },
    .{ .identifier = .relative_strength_index, .family = "Welles Wilder", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .bounded_oscillator, .pane = .own }} },
    .{ .identifier = .true_range, .family = "Welles Wilder", .adaptivity = .static_, .input_requirement = .bar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .volatility, .pane = .own }} },
    // ── custom ──────────────────────────────────────────────────────────
    .{ .identifier = .goertzel_spectrum, .family = "Custom", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .heatmap, .role = .spectrum, .pane = .own }} },
    .{ .identifier = .maximum_entropy_spectrum, .family = "Custom", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .heatmap, .role = .spectrum, .pane = .own }} },

    // ── jean-philippe poton ───────────────────────────────────────────────
    .{ .identifier = .fractal_dimension_index, .family = "Jean-Philippe Poton", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own }} },
    .{ .identifier = .fractal_graph_dimension_index, .family = "Jean-Philippe Poton", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{ .{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own }, .{ .kind = 2, .shape = .scalar, .role = .oscillator, .pane = .own }, .{ .kind = 3, .shape = .scalar, .role = .oscillator, .pane = .own }, .{ .kind = 4, .shape = .scalar, .role = .oscillator, .pane = .own }, .{ .kind = 5, .shape = .band, .role = .envelope, .pane = .own } } },
    .{ .identifier = .fractal_adaptive_simple_moving_average, .family = "Jean-Philippe Poton", .adaptivity = .adaptive, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .smoother, .pane = .price }} },
    .{ .identifier = .fractal_adaptive_simple_moving_average_2, .family = "Jean-Philippe Poton", .adaptivity = .adaptive, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .smoother, .pane = .price }} },
    .{ .identifier = .rescaled_fractal_adaptive_simple_moving_average, .family = "Jean-Philippe Poton", .adaptivity = .adaptive, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .smoother, .pane = .price }} },
    .{ .identifier = .fractal_bands, .family = "Jean-Philippe Poton", .adaptivity = .adaptive, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{ .{ .kind = 1, .shape = .scalar, .role = .smoother, .pane = .price }, .{ .kind = 2, .shape = .scalar, .role = .envelope, .pane = .price }, .{ .kind = 3, .shape = .scalar, .role = .envelope, .pane = .price }, .{ .kind = 4, .shape = .band, .role = .envelope, .pane = .price } } },
    .{ .identifier = .fractal_bands_hybride_adaptive, .family = "Jean-Philippe Poton", .adaptivity = .adaptive, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{ .{ .kind = 1, .shape = .scalar, .role = .smoother, .pane = .price }, .{ .kind = 2, .shape = .scalar, .role = .envelope, .pane = .price }, .{ .kind = 3, .shape = .scalar, .role = .envelope, .pane = .price }, .{ .kind = 4, .shape = .band, .role = .envelope, .pane = .price } } },
    .{ .identifier = .fractional_bands, .family = "Jean-Philippe Poton", .adaptivity = .adaptive, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{ .{ .kind = 1, .shape = .scalar, .role = .smoother, .pane = .price }, .{ .kind = 2, .shape = .scalar, .role = .envelope, .pane = .price }, .{ .kind = 3, .shape = .scalar, .role = .envelope, .pane = .price }, .{ .kind = 4, .shape = .band, .role = .envelope, .pane = .price } } },
    .{ .identifier = .hurst_difference, .family = "Jean-Philippe Poton", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{ .{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own }, .{ .kind = 2, .shape = .scalar, .role = .oscillator, .pane = .own } } },

    // ── doug schaff ───────────────────────────────────────────────────────
    .{ .identifier = .schaff_trend_cycle, .family = "Doug Schaff", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{ .{ .kind = 1, .shape = .scalar, .role = .bounded_oscillator, .pane = .own }, .{ .kind = 2, .shape = .scalar, .role = .oscillator, .pane = .own }, .{ .kind = 3, .shape = .scalar, .role = .bounded_oscillator, .pane = .own } } },

    // ── don mak ───────────────────────────────────────────────────────────
    .{ .identifier = .adaptive_exponential_moving_average, .family = "Don Mak", .adaptivity = .adaptive, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{ .{ .kind = 1, .shape = .scalar, .role = .smoother, .pane = .price }, .{ .kind = 2, .shape = .scalar, .role = .cycle_period, .pane = .own }, .{ .kind = 3, .shape = .scalar, .role = .bounded_oscillator, .pane = .own } } },
    .{ .identifier = .instantaneous_sine_wave_period, .family = "Don Mak", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{ .{ .kind = 1, .shape = .scalar, .role = .cycle_period, .pane = .own }, .{ .kind = 2, .shape = .scalar, .role = .cycle_period, .pane = .own }, .{ .kind = 3, .shape = .scalar, .role = .oscillator, .pane = .own }, .{ .kind = 4, .shape = .scalar, .role = .oscillator, .pane = .own }, .{ .kind = 5, .shape = .scalar, .role = .oscillator, .pane = .own }, .{ .kind = 6, .shape = .scalar, .role = .cycle_phase, .pane = .own }, .{ .kind = 7, .shape = .scalar, .role = .overlay, .pane = .price } } },
    .{ .identifier = .polynomial_fit_derivative, .family = "Don Mak", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own }} },
    .{ .identifier = .mexican_hat_wavelet, .family = "Don Mak", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own }} },
    .{ .identifier = .sinc_wavelet_bandpass, .family = "Don Mak", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own }} },
    .{ .identifier = .modified_exponential_moving_average, .family = "Don Mak", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .smoother, .pane = .price }} },
    .{ .identifier = .velocity_corrected_exponential_moving_average, .family = "Don Mak", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .smoother, .pane = .price }} },
    .{ .identifier = .polynomial_forecast, .family = "Don Mak", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .forecast, .pane = .price }} },
    .{ .identifier = .parabolic_vertex, .family = "Don Mak", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .reversal, .pane = .own }} },
    .{ .identifier = .cubic_vertex, .family = "Don Mak", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{ .{ .kind = 1, .shape = .scalar, .role = .reversal, .pane = .own }, .{ .kind = 2, .shape = .scalar, .role = .reversal, .pane = .own } } },
    .{ .identifier = .quantum_price_levels, .family = "Raymond Lee", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{ .{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own }, .{ .kind = 2, .shape = .scalar, .role = .volatility, .pane = .own }, .{ .kind = 3, .shape = .levels, .role = .distribution, .pane = .own }, .{ .kind = 4, .shape = .levels, .role = .support_resistance, .pane = .price }, .{ .kind = 5, .shape = .levels, .role = .support_resistance, .pane = .price } } },
    .{ .identifier = .moving_mini_max, .family = "Zurab Silagadze", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{ .{ .kind = 1, .shape = .scalar, .role = .reversal, .pane = .own }, .{ .kind = 2, .shape = .scalar, .role = .reversal, .pane = .own }, .{ .kind = 3, .shape = .levels, .role = .support_resistance, .pane = .price }, .{ .kind = 4, .shape = .levels, .role = .support_resistance, .pane = .price }, .{ .kind = 5, .shape = .polyline, .role = .distribution, .pane = .own }, .{ .kind = 6, .shape = .polyline, .role = .distribution, .pane = .own } } },

    // ── william blau ───────────────────────────────────────────────────────
    .{ .identifier = .true_strength_index, .family = "William Blau", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{ .{ .kind = 1, .shape = .scalar, .role = .bounded_oscillator, .pane = .own }, .{ .kind = 2, .shape = .scalar, .role = .signal, .pane = .own } } },
    .{ .identifier = .ergodic_oscillator, .family = "William Blau", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{ .{ .kind = 1, .shape = .scalar, .role = .bounded_oscillator, .pane = .own }, .{ .kind = 2, .shape = .scalar, .role = .signal, .pane = .own } } },
    .{ .identifier = .mean_deviation_index, .family = "William Blau", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{ .{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own }, .{ .kind = 2, .shape = .scalar, .role = .signal, .pane = .own } } },
    .{ .identifier = .macd_index, .family = "William Blau", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{ .{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own }, .{ .kind = 2, .shape = .scalar, .role = .signal, .pane = .own } } },
    .{ .identifier = .double_smoothed_momenta, .family = "William Blau", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .bounded_oscillator, .pane = .own }} },
    .{ .identifier = .candlestick_momentum_index, .family = "William Blau", .adaptivity = .static_, .input_requirement = .bar_input, .volume_usage = .no_volume, .outputs = &[_]OD{ .{ .kind = 1, .shape = .scalar, .role = .bounded_oscillator, .pane = .own }, .{ .kind = 2, .shape = .scalar, .role = .signal, .pane = .own } } },
    .{ .identifier = .candlestick_strength_index, .family = "William Blau", .adaptivity = .static_, .input_requirement = .bar_input, .volume_usage = .no_volume, .outputs = &[_]OD{ .{ .kind = 1, .shape = .scalar, .role = .bounded_oscillator, .pane = .own }, .{ .kind = 2, .shape = .scalar, .role = .signal, .pane = .own } } },
    .{ .identifier = .stochastic_momentum_index, .family = "William Blau", .adaptivity = .static_, .input_requirement = .bar_input, .volume_usage = .no_volume, .outputs = &[_]OD{ .{ .kind = 1, .shape = .scalar, .role = .bounded_oscillator, .pane = .own }, .{ .kind = 2, .shape = .scalar, .role = .signal, .pane = .own } } },
    .{ .identifier = .double_smoothed_stochastic, .family = "William Blau", .adaptivity = .static_, .input_requirement = .bar_input, .volume_usage = .no_volume, .outputs = &[_]OD{ .{ .kind = 1, .shape = .scalar, .role = .bounded_oscillator, .pane = .own }, .{ .kind = 2, .shape = .scalar, .role = .signal, .pane = .own } } },
    .{ .identifier = .directional_trend_index, .family = "William Blau", .adaptivity = .static_, .input_requirement = .bar_input, .volume_usage = .no_volume, .outputs = &[_]OD{ .{ .kind = 1, .shape = .scalar, .role = .bounded_oscillator, .pane = .own }, .{ .kind = 2, .shape = .scalar, .role = .signal, .pane = .own } } },
    .{ .identifier = .tick_volume_indicator, .family = "William Blau", .adaptivity = .static_, .input_requirement = .bar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .bounded_oscillator, .pane = .own }} },
    .{ .identifier = .slope_divergence_tsi_filter, .family = "William Blau", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .bounded_oscillator, .pane = .own }} },
    .{ .identifier = .adx_type_filter, .family = "William Blau", .adaptivity = .static_, .input_requirement = .bar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own }} },
    .{ .identifier = .nonambiguous_trend_filter, .family = "William Blau", .adaptivity = .static_, .input_requirement = .bar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .oscillator, .pane = .own }} },
    // ── lars von thienen ──

};
