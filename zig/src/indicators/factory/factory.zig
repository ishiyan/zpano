/// Factory creates indicator instances from an Identifier and a JSON parameter string.
/// This avoids the need for callers to import individual indicator modules directly.
const std = @import("std");

const entities = @import("entities");
const bar_component = entities.bar_component;
const quote_component = entities.quote_component;
const trade_component = entities.trade_component;
const json = std.json;

// -- Core types --
const indicator_mod = @import("../core/indicator.zig");
const Indicator = indicator_mod.Indicator;
const identifier_mod = @import("../core/identifier.zig");
const Identifier = identifier_mod.Identifier;

// -- Entity component types --

// -- Indicator imports (alphabetical by author/family) --

// common
const sma_mod = @import("../common/simple_moving_average/simple_moving_average.zig");
const wma_mod = @import("../common/weighted_moving_average/weighted_moving_average.zig");
const trima_mod = @import("../common/triangular_moving_average/triangular_moving_average.zig");
const ema_mod = @import("../common/exponential_moving_average/exponential_moving_average.zig");
const variance_mod = @import("../common/variance/variance.zig");
const stddev_mod = @import("../common/standard_deviation/standard_deviation.zig");
const momentum_mod = @import("../common/momentum/momentum.zig");
const roc_mod = @import("../common/rate_of_change/rate_of_change.zig");
const rocp_mod = @import("../common/rate_of_change_percent/rate_of_change_percent.zig");
const rocr_mod = @import("../common/rate_of_change_ratio/rate_of_change_ratio.zig");
const apo_mod = @import("../common/absolute_price_oscillator/absolute_price_oscillator.zig");
const pcc_mod = @import("../common/pearsons_correlation_coefficient/pearsons_correlation_coefficient.zig");
const linreg_mod = @import("../common/linear_regression/linear_regression.zig");

// arnaud_legoux
const alma_mod = @import("../arnaud_legoux/arnaud_legoux_moving_average/arnaud_legoux_moving_average.zig");

// donald_lambert
const cci_mod = @import("../donald_lambert/commodity_channel_index/commodity_channel_index.zig");

// gene_quong
const mfi_mod = @import("../gene_quong/money_flow_index/money_flow_index.zig");

// george_lane
const stoch_mod = @import("../george_lane/stochastic/stochastic.zig");

// gerald_appel
const ppo_mod = @import("../gerald_appel/percentage_price_oscillator/percentage_price_oscillator.zig");
const macd_mod = @import("../gerald_appel/moving_average_convergence_divergence/moving_average_convergence_divergence.zig");

// igor_livshin
const bop_mod = @import("../igor_livshin/balance_of_power/balance_of_power.zig");

// jack_hutson
const trix_mod = @import("../jack_hutson/triple_exponential_moving_average_oscillator/triple_exponential_moving_average_oscillator.zig");

// john_bollinger
const bb_mod = @import("../john_bollinger/bollinger_bands/bollinger_bands.zig");
const bbt_mod = @import("../john_bollinger/bollinger_bands_trend/bollinger_bands_trend.zig");

// john_ehlers
const ss_mod = @import("../john_ehlers/super_smoother/super_smoother.zig");
const cog_mod = @import("../john_ehlers/center_of_gravity_oscillator/center_of_gravity_oscillator.zig");
const cc_mod = @import("../john_ehlers/cyber_cycle/cyber_cycle.zig");
const itl_mod = @import("../john_ehlers/instantaneous_trend_line/instantaneous_trend_line.zig");
const zlema_mod = @import("../john_ehlers/zero_lag_exponential_moving_average/zero_lag_exponential_moving_average.zig");
const zlecema_mod = @import("../john_ehlers/zero_lag_error_correcting_exponential_moving_average/zero_lag_error_correcting_exponential_moving_average.zig");
const rf_mod = @import("../john_ehlers/roofing_filter/roofing_filter.zig");
const mama_mod = @import("../john_ehlers/mesa_adaptive_moving_average/mesa_adaptive_moving_average.zig");
const frama_mod = @import("../john_ehlers/fractal_adaptive_moving_average/fractal_adaptive_moving_average.zig");
const dc_mod = @import("../john_ehlers/dominant_cycle/dominant_cycle.zig");
const sw_mod = @import("../john_ehlers/sinewave/sinewave.zig");
const htitl_mod = @import("../john_ehlers/hilbert_transformer_instantaneous_trend_line/hilbert_transformer_instantaneous_trend_line.zig");
const tcm_mod = @import("../john_ehlers/trend_cycle_mode/trend_cycle_mode.zig");
const cs_mod = @import("../john_ehlers/corona_spectrum/corona_spectrum.zig");
const csnr_mod = @import("../john_ehlers/corona_signal_to_noise_ratio/corona_signal_to_noise_ratio.zig");
const cswp_mod = @import("../john_ehlers/corona_swing_position/corona_swing_position.zig");
const ctv_mod = @import("../john_ehlers/corona_trend_vigor/corona_trend_vigor.zig");
const aci_mod = @import("../john_ehlers/auto_correlation_indicator/auto_correlation_indicator.zig");
const acp_mod = @import("../john_ehlers/auto_correlation_periodogram/auto_correlation_periodogram.zig");
const cbps_mod = @import("../john_ehlers/comb_band_pass_spectrum/comb_band_pass_spectrum.zig");
const dfts_mod = @import("../john_ehlers/discrete_fourier_transform_spectrum/discrete_fourier_transform_spectrum.zig");
const tdfts_mod = @import("../john_ehlers/transformed_discrete_fourier_transform_spectrum/transformed_discrete_fourier_transform_spectrum.zig");
const ach_mod = @import("../john_ehlers/auto_correlation_heatmap/auto_correlation_heatmap.zig");
const rach_mod = @import("../john_ehlers/roofed_auto_correlation_heatmap/roofed_auto_correlation_heatmap.zig");
const fbs_mod = @import("../john_ehlers/filter_bank_spectrum/filter_bank_spectrum.zig");
const gs_mod = @import("../john_ehlers/griffiths_spectrum/griffiths_spectrum.zig");
const gdc_mod = @import("../john_ehlers/griffiths_dominant_cycle/griffiths_dominant_cycle.zig");
const gp_mod = @import("../john_ehlers/griffiths_predictor/griffiths_predictor.zig");
const fsa_mod = @import("../john_ehlers/fourier_series_analysis/fourier_series_analysis.zig");
const amd_mod = @import("../john_ehlers/am_detector/am_detector.zig");
const fmd_mod = @import("../john_ehlers/fm_demodulator/fm_demodulator.zig");
const revi_mod = @import("../john_ehlers/reversion_index/reversion_index.zig");
const rvi_mod = @import("../john_ehlers/relative_vigor_index/relative_vigor_index.zig");
const coni_mod = @import("../john_ehlers/continuation_index/continuation_index.zig");
const ebs_mod = @import("../john_ehlers/even_better_sinewave/even_better_sinewave.zig");
const hti_mod = @import("../john_ehlers/hilbert_transformer_indicator/hilbert_transformer_indicator.zig");
const mesto_mod = @import("../john_ehlers/mesa_stochastic/mesa_stochastic.zig");
const sakn_mod = @import("../john_ehlers/swiss_army_knife/swiss_army_knife.zig");
const farsi_mod = @import("../john_ehlers/fisher_adaptive_relative_strength_index/fisher_adaptive_relative_strength_index.zig");
const bpi_mod = @import("../john_ehlers/band_pass_indicator/band_pass_indicator.zig");
const dccl_mod = @import("../john_ehlers/decycler/decycler.zig");
const dcclosc_mod = @import("../john_ehlers/decycler_oscillator/decycler_oscillator.zig");
const hurst_mod = @import("../john_ehlers/hurst_coefficient/hurst_coefficient.zig");
const emd_mod = @import("../john_ehlers/empirical_mode_decomposition/empirical_mode_decomposition.zig");
const dsma_mod = @import("../john_ehlers/deviation_scaled_moving_average/deviation_scaled_moving_average.zig");
const dsosc_mod = @import("../john_ehlers/deviation_scaled_oscillator/deviation_scaled_oscillator.zig");
const fdso_mod = @import("../john_ehlers/fisher_deviation_scaled_oscillator/fisher_deviation_scaled_oscillator.zig");
const ifast_mod = @import("../john_ehlers/inverse_fisher_adaptive_stochastic/inverse_fisher_adaptive_stochastic.zig");
const ifcc_mod = @import("../john_ehlers/inverse_fisher_cyber_cycle/inverse_fisher_cyber_cycle.zig");
const dmh_mod = @import("../john_ehlers/directional_movement_hann/directional_movement_hann.zig");
const rsih_mod = @import("../john_ehlers/rsi_hann/rsi_hann.zig");
const rsin_mod = @import("../john_ehlers/rsi_net/rsi_net.zig");
const rorsi_mod = @import("../john_ehlers/rocket_rsi/rocket_rsi.zig");
const myrsi_mod = @import("../john_ehlers/my_rsi/my_rsi.zig");
const modrsi_mod = @import("../john_ehlers/modified_relative_strength_index/modified_relative_strength_index.zig");
const adarsi_mod = @import("../john_ehlers/adaptive_relative_strength_index/adaptive_relative_strength_index.zig");
const adasto_mod = @import("../john_ehlers/adaptive_stochastic/adaptive_stochastic.zig");
const adabpi_mod = @import("../john_ehlers/adaptive_band_pass_indicator/adaptive_band_pass_indicator.zig");
const adacci_mod = @import("../john_ehlers/adaptive_commodity_channel_index/adaptive_commodity_channel_index.zig");
const swacci_mod = @import("../john_ehlers/swami_commodity_channel_index/swami_commodity_channel_index.zig");
const swarsi_mod = @import("../john_ehlers/swami_relative_strength_index/swami_relative_strength_index.zig");
const swasto_mod = @import("../john_ehlers/swami_stochastic/swami_stochastic.zig");
const swaaro_mod = @import("../john_ehlers/swami_aroon/swami_aroon.zig");
const swacon_mod = @import("../john_ehlers/swami_convolution/swami_convolution.zig");
const swamam_mod = @import("../john_ehlers/swami_market_mode/swami_market_mode.zig");
const swasw_mod = @import("../john_ehlers/swami_swing_wave/swami_swing_wave.zig");
const reema_mod = @import("../john_ehlers/reverse_ema/reverse_ema.zig");
const adaptive_super_smoother = @import("../john_ehlers/adaptive_super_smoother/adaptive_super_smoother.zig");
const ulsm_mod = @import("../john_ehlers/ultimate_smoother/ultimate_smoother.zig");
const ehlers_ulosc_mod = @import("../john_ehlers/ultimate_oscillator/ultimate_oscillator.zig");
const ulb_mod = @import("../john_ehlers/ultimate_bands/ultimate_bands.zig");
const ulch_mod = @import("../john_ehlers/ultimate_channel/ultimate_channel.zig");
const ulsi_mod = @import("../john_ehlers/ultimate_strength_index/ultimate_strength_index.zig");
const unosc_mod = @import("../john_ehlers/universal_oscillator/universal_oscillator.zig");
const syosc_mod = @import("../john_ehlers/synthetic_oscillator/synthetic_oscillator.zig");
const elosc_mod = @import("../john_ehlers/elegant_oscillator/elegant_oscillator.zig");
const cyosc_mod = @import("../john_ehlers/cybernetic_oscillator/cybernetic_oscillator.zig");
const refl_mod = @import("../john_ehlers/reflex/reflex.zig");
const trfl_mod = @import("../john_ehlers/trendflex/trendflex.zig");
const pma_mod = @import("../john_ehlers/projected_moving_average/projected_moving_average.zig");
const lgfil_mod = @import("../john_ehlers/laguerre_filter/laguerre_filter.zig");
const lgosc_mod = @import("../john_ehlers/laguerre_oscillator/laguerre_oscillator.zig");
const mad_mod = @import("../john_ehlers/moving_average_difference/moving_average_difference.zig");
const madh_mod = @import("../john_ehlers/moving_average_difference_hann/moving_average_difference_hann.zig");
const acr_mod = @import("../john_ehlers/auto_correlation_reversals/auto_correlation_reversals.zig");
const cora_mod = @import("../john_ehlers/correlation_angle/correlation_angle.zig");
const cort_mod = @import("../john_ehlers/correlation_trend/correlation_trend.zig");
const voss_mod = @import("../john_ehlers/voss_predictive_filter/voss_predictive_filter.zig");
const rmf_mod = @import("../john_ehlers/recursive_median_filter/recursive_median_filter.zig");
const maaf_mod = @import("../john_ehlers/median_average_adaptive_filter/median_average_adaptive_filter.zig");
const autf_mod = @import("../john_ehlers/autotune_filter/autotune_filter.zig");
const oef_mod = @import("../john_ehlers/one_euro_filter/one_euro_filter.zig");
const spbf_mod = @import("../john_ehlers/super_passband_filter/super_passband_filter.zig");
const tbpf_mod = @import("../john_ehlers/truncated_bandpass_filter/truncated_bandpass_filter.zig");
const jnj_mod = @import("../john_ehlers/jack_and_jill/jack_and_jill.zig");
const quotr_mod = @import("../john_ehlers/quotient_transform/quotient_transform.zig");

// joseph_granville
const obv_mod = @import("../joseph_granville/on_balance_volume/on_balance_volume.zig");

// larry_williams
const wpr_mod = @import("../larry_williams/williams_percent_r/williams_percent_r.zig");
const uo_mod = @import("../larry_williams/ultimate_oscillator/ultimate_oscillator.zig");

// manfred_durschner
const nma_mod = @import("../manfred_durschner/new_moving_average/new_moving_average.zig");

// marc_chaikin
const ad_mod = @import("../marc_chaikin/advance_decline/advance_decline.zig");
const ado_mod = @import("../marc_chaikin/advance_decline_oscillator/advance_decline_oscillator.zig");

// mark_jurik
const jma_mod = @import("../mark_jurik/jurik_moving_average/jurik_moving_average.zig");
const jrsx_mod = @import("../mark_jurik/jurik_relative_trend_strength_index/jurik_relative_trend_strength_index.zig");
const jcfb_mod = @import("../mark_jurik/jurik_composite_fractal_behavior_index/jurik_composite_fractal_behavior_index.zig");
const jvel_mod = @import("../mark_jurik/jurik_zero_lag_velocity/jurik_zero_lag_velocity.zig");
const jdmx_mod = @import("../mark_jurik/jurik_directional_movement_index/jurik_directional_movement_index.zig");
const jtpo_mod = @import("../mark_jurik/jurik_turning_point_oscillator/jurik_turning_point_oscillator.zig");
const jarsx_mod = @import("../mark_jurik/jurik_adaptive_relative_trend_strength_index/jurik_adaptive_relative_trend_strength_index.zig");
const javel_mod = @import("../mark_jurik/jurik_adaptive_zero_lag_velocity/jurik_adaptive_zero_lag_velocity.zig");
const jccx_mod = @import("../mark_jurik/jurik_commodity_channel_index/jurik_commodity_channel_index.zig");
const jvelcfb_mod = @import("../mark_jurik/jurik_fractal_adaptive_zero_lag_velocity/jurik_fractal_adaptive_zero_lag_velocity.zig");
const wav_mod = @import("../mark_jurik/jurik_wavelet_sampler/jurik_wavelet_sampler.zig");

// patrick_mulloy
const dema_mod = @import("../patrick_mulloy/double_exponential_moving_average/double_exponential_moving_average.zig");
const tema_mod = @import("../patrick_mulloy/triple_exponential_moving_average/triple_exponential_moving_average.zig");

// perry_kaufman
const kama_mod = @import("../perry_kaufman/kaufman_adaptive_moving_average/kaufman_adaptive_moving_average.zig");

// tim_tillson
const t2_mod = @import("../tim_tillson/t2_exponential_moving_average/t2_exponential_moving_average.zig");
const t3_mod = @import("../tim_tillson/t3_exponential_moving_average/t3_exponential_moving_average.zig");

// tushar_chande
const cmo_mod = @import("../tushar_chande/chande_momentum_oscillator/chande_momentum_oscillator.zig");
const srsi_mod = @import("../tushar_chande/stochastic_relative_strength_index/stochastic_relative_strength_index.zig");
const aroon_mod = @import("../tushar_chande/aroon/aroon.zig");

// vladimir_kravchuk
const atcf_mod = @import("../vladimir_kravchuk/adaptive_trend_and_cycle_filter/adaptive_trend_and_cycle_filter.zig");

// welles_wilder
const tr_mod = @import("../welles_wilder/true_range/true_range.zig");
const atr_mod = @import("../welles_wilder/average_true_range/average_true_range.zig");
const natr_mod = @import("../welles_wilder/normalized_average_true_range/normalized_average_true_range.zig");
const dmm_mod = @import("../welles_wilder/directional_movement_minus/directional_movement_minus.zig");
const dmp_mod = @import("../welles_wilder/directional_movement_plus/directional_movement_plus.zig");
const dim_mod = @import("../welles_wilder/directional_indicator_minus/directional_indicator_minus.zig");
const dip_mod = @import("../welles_wilder/directional_indicator_plus/directional_indicator_plus.zig");
const dmx_mod = @import("../welles_wilder/directional_movement_index/directional_movement_index.zig");
const adx_mod = @import("../welles_wilder/average_directional_movement_index/average_directional_movement_index.zig");
const adxr_mod = @import("../welles_wilder/average_directional_movement_index_rating/average_directional_movement_index_rating.zig");
const rsi_mod = @import("../welles_wilder/relative_strength_index/relative_strength_index.zig");
const psar_mod = @import("../welles_wilder/parabolic_stop_and_reverse/parabolic_stop_and_reverse.zig");

// custom
const goertzel_mod = @import("../custom/goertzel_spectrum/goertzel_spectrum.zig");
const maxent_mod = @import("../custom/maximum_entropy_spectrum/maximum_entropy_spectrum.zig");

// jean_philippe_poton
const fdi_mod = @import("../jean_philippe_poton/fractal_dimension_index/fractal_dimension_index.zig");
const fgdi_mod = @import("../jean_philippe_poton/fractal_graph_dimension_index/fractal_graph_dimension_index.zig");
const frasma_mod = @import("../jean_philippe_poton/fractal_adaptive_simple_moving_average/fractal_adaptive_simple_moving_average.zig");
const frasma2_mod = @import("../jean_philippe_poton/fractal_adaptive_simple_moving_average_2/fractal_adaptive_simple_moving_average_2.zig");
const rsfrasma_mod = @import("../jean_philippe_poton/rescaled_fractal_adaptive_simple_moving_average/rescaled_fractal_adaptive_simple_moving_average.zig");
const fban_mod = @import("../jean_philippe_poton/fractal_bands/fractal_bands.zig");
const fbanha_mod = @import("../jean_philippe_poton/fractal_bands_hybride_adaptive/fractal_bands_hybride_adaptive.zig");
const fctban_mod = @import("../jean_philippe_poton/fractional_bands/fractional_bands.zig");
const hurdif_mod = @import("../jean_philippe_poton/hurst_difference/hurst_difference.zig");

// doug_schaff
const stc_mod = @import("../doug_schaff/schaff_trend_cycle/schaff_trend_cycle.zig");

// don_mak
const aema_mod = @import("../don_mak/adaptive_exponential_moving_average/adaptive_exponential_moving_average.zig");
const iswp_mod = @import("../don_mak/instantaneous_sine_wave_period/instantaneous_sine_wave_period.zig");
const pfd_mod = @import("../don_mak/polynomial_fit_derivative/polynomial_fit_derivative.zig");
const mhw_mod = @import("../don_mak/mexican_hat_wavelet/mexican_hat_wavelet.zig");
const swb_mod = @import("../don_mak/sinc_wavelet_bandpass/sinc_wavelet_bandpass.zig");
const mema_mod = @import("../don_mak/modified_exponential_moving_average/modified_exponential_moving_average.zig");
const vcema_mod = @import("../don_mak/velocity_corrected_exponential_moving_average/velocity_corrected_exponential_moving_average.zig");
const pof_mod = @import("../don_mak/polynomial_forecast/polynomial_forecast.zig");
const pvtx_mod = @import("../don_mak/parabolic_vertex/parabolic_vertex.zig");
const cvtx_mod = @import("../don_mak/cubic_vertex/cubic_vertex.zig");
const qpl_mod = @import("../raymond_lee/quantum_price_levels/quantum_price_levels.zig");
const mmm_mod = @import("../zurab_silagadze/moving_mini_max/moving_mini_max.zig");
const tsi_mod = @import("../william_blau/true_strength_index/true_strength_index.zig");
const ergodic_mod = @import("../william_blau/ergodic_oscillator/ergodic_oscillator.zig");
const mdi_mod = @import("../william_blau/mean_deviation_index/mean_deviation_index.zig");
const macdi_mod = @import("../william_blau/macd_index/macd_index.zig");
const dm_mod = @import("../william_blau/double_smoothed_momenta/double_smoothed_momenta.zig");
const cmi_mod = @import("../william_blau/candlestick_momentum_index/candlestick_momentum_index.zig");
const csi_mod = @import("../william_blau/candlestick_strength_index/candlestick_strength_index.zig");
const smi_mod = @import("../william_blau/stochastic_momentum_index/stochastic_momentum_index.zig");
const dss_mod = @import("../william_blau/double_smoothed_stochastic/double_smoothed_stochastic.zig");
const dti_mod = @import("../william_blau/directional_trend_index/directional_trend_index.zig");
const tvi_mod = @import("../william_blau/tick_volume_indicator/tick_volume_indicator.zig");
const sdtsi_mod = @import("../william_blau/slope_divergence_tsi_filter/slope_divergence_tsi_filter.zig");
const atf_mod = @import("../william_blau/adx_type_filter/adx_type_filter.zig");
const ntf_mod = @import("../william_blau/nonambiguous_trend_filter/nonambiguous_trend_filter.zig");

pub const FactoryError = error{
    UnsupportedIndicator,
    InvalidParams,
    OutOfMemory,
    IndicatorInitFailed,
};

/// Result of a factory creation: an Indicator interface plus a cleanup mechanism.
pub const FactoryResult = struct {
    indicator: Indicator,
    /// Opaque pointer to the heap-allocated indicator (used for deinit).
    ctx: *anyopaque,
    /// Type-erased deinit function. Call as `result.deinit_fn(result.ctx, allocator)`.
    deinit_fn: *const fn (*anyopaque, std.mem.Allocator) void,

    /// Convenience method to free the indicator.
    pub fn deinit(self: FactoryResult, allocator: std.mem.Allocator) void {
        self.deinit_fn(self.ctx, allocator);
    }
};

// ── JSON helpers ────────────────────────────────────────────────────────────

const ObjectMap = json.ObjectMap;

fn getInt(obj: ObjectMap, key: []const u8, default: i32) i32 {
    const val = obj.get(key) orelse return default;
    return switch (val) {
        .integer => |i| @intCast(i),
        .float => |f| @intFromFloat(f),
        else => default,
    };
}

fn getUsize(obj: ObjectMap, key: []const u8, default: usize) usize {
    const val = obj.get(key) orelse return default;
    return switch (val) {
        .integer => |i| if (i >= 0) @intCast(i) else default,
        .float => |f| if (f >= 0) @intFromFloat(f) else default,
        else => default,
    };
}

fn getF64(obj: ObjectMap, key: []const u8, default: f64) f64 {
    const val = obj.get(key) orelse return default;
    return switch (val) {
        .float => |f| f,
        .integer => |i| @floatFromInt(i),
        else => default,
    };
}

fn getBool(obj: ObjectMap, key: []const u8, default: bool) bool {
    const val = obj.get(key) orelse return default;
    return switch (val) {
        .bool => |b| b,
        else => default,
    };
}

fn getU8(obj: ObjectMap, key: []const u8, default: u8) u8 {
    const val = obj.get(key) orelse return default;
    return switch (val) {
        .integer => |i| if (i >= 0 and i <= 255) @intCast(i) else default,
        .float => |f| if (f >= 0 and f <= 255) @intFromFloat(f) else default,
        else => default,
    };
}

fn hasKey(obj: ObjectMap, key: []const u8) bool {
    return obj.get(key) != null;
}

fn getBarComponent(obj: ObjectMap) ?bar_component.BarComponent {
    const val = obj.get("barComponent") orelse return null;
    const i: u8 = switch (val) {
        .integer => |n| if (n >= 0 and n <= 8) @intCast(n) else return null,
        .float => |f| if (f >= 0 and f <= 8) @intFromFloat(f) else return null,
        else => return null,
    };
    return @enumFromInt(i);
}

fn getQuoteComponent(obj: ObjectMap) ?quote_component.QuoteComponent {
    const val = obj.get("quoteComponent") orelse return null;
    const i: u8 = switch (val) {
        .integer => |n| if (n >= 0 and n <= 7) @intCast(n) else return null,
        .float => |f| if (f >= 0 and f <= 7) @intFromFloat(f) else return null,
        else => return null,
    };
    return @enumFromInt(i);
}

fn getTradeComponent(obj: ObjectMap) ?trade_component.TradeComponent {
    const val = obj.get("tradeComponent") orelse return null;
    const i: u8 = switch (val) {
        .integer => |n| if (n >= 0 and n <= 1) @intCast(n) else return null,
        .float => |f| if (f >= 0 and f <= 1) @intFromFloat(f) else return null,
        else => return null,
    };
    return @enumFromInt(i);
}

/// Parse a JSON string into an ObjectMap. Returns an empty map for empty/null input.
fn parseParams(allocator: std.mem.Allocator, params: []const u8) !json.Parsed(json.Value) {
    const input = if (params.len == 0) "{}" else params;
    return json.parseFromSlice(json.Value, allocator, input, .{});
}

fn getObject(parsed: json.Parsed(json.Value)) ?ObjectMap {
    return switch (parsed.value) {
        .object => |obj| obj,
        else => null,
    };
}

// ── Heap allocation helper ──────────────────────────────────────────────────

/// Allocates a copy of `val` on the heap and returns a pointer.
/// After copying, calls fixSlices() if available to fix up self-referential
/// slice pointers that were invalidated by the move from stack to heap.
fn heapAlloc(comptime T: type, allocator: std.mem.Allocator, val: T) !*T {
    const ptr = try allocator.create(T);
    ptr.* = val;
    if (@hasDecl(T, "fixSlices")) ptr.fixSlices();
    return ptr;
}

/// Creates a type-erased deinit function for a heap-allocated indicator.
fn DeinitFn(comptime T: type) *const fn (*anyopaque, std.mem.Allocator) void {
    return &struct {
        fn deinit(ctx: *anyopaque, alloc: std.mem.Allocator) void {
            const ptr: *T = @ptrCast(@alignCast(ctx));
            if (@hasDecl(T, "deinit")) {
                ptr.deinit();
            }
            alloc.destroy(ptr);
        }
    }.deinit;
}

// ── Public API ──────────────────────────────────────────────────────────────

/// Creates an indicator from its identifier and a JSON-encoded parameter string.
/// The caller must call `result.deinit_fn(allocator)` when done to free the indicator.
pub fn create(allocator: std.mem.Allocator, id: Identifier, params_json: []const u8) FactoryError!FactoryResult {
    const parsed = parseParams(allocator, params_json) catch |err| switch (err) {
        error.OutOfMemory => return FactoryError.OutOfMemory,
        else => return FactoryError.InvalidParams,
    };
    defer parsed.deinit();

    const obj = getObject(parsed) orelse return FactoryError.InvalidParams;

    return switch (id) {

        // ── common ──────────────────────────────────────────────────────

        .simple_moving_average => createWithAllocParams(sma_mod.SimpleMovingAverage, sma_mod.SimpleMovingAverageParams, allocator, obj, .{
            .length = getUsize(obj, "length", 14),
            .bar_component = getBarComponent(obj),
            .quote_component = getQuoteComponent(obj),
            .trade_component = getTradeComponent(obj),
        }),

        .weighted_moving_average => createWithAllocParams(wma_mod.WeightedMovingAverage, wma_mod.WeightedMovingAverageParams, allocator, obj, .{
            .length = getUsize(obj, "length", 14),
            .bar_component = getBarComponent(obj),
            .quote_component = getQuoteComponent(obj),
            .trade_component = getTradeComponent(obj),
        }),

        .triangular_moving_average => createWithAllocParams(trima_mod.TriangularMovingAverage, trima_mod.TriangularMovingAverageParams, allocator, obj, .{
            .length = getUsize(obj, "length", 14),
            .bar_component = getBarComponent(obj),
            .quote_component = getQuoteComponent(obj),
            .trade_component = getTradeComponent(obj),
        }),

        .exponential_moving_average => blk: {
            if (hasKey(obj, "smoothingFactor")) {
                break :blk createWithParams(ema_mod.ExponentialMovingAverage, allocator, ema_mod.ExponentialMovingAverage.initSmoothingFactor(.{
                    .smoothing_factor = getF64(obj, "smoothingFactor", 0.1),
                    .first_is_average = getBool(obj, "firstIsAverage", false),
                    .bar_component = getBarComponent(obj),
                    .quote_component = getQuoteComponent(obj),
                    .trade_component = getTradeComponent(obj),
                }));
            }
            break :blk createWithParams(ema_mod.ExponentialMovingAverage, allocator, ema_mod.ExponentialMovingAverage.initLength(.{
                .length = getUsize(obj, "length", 14),
                .first_is_average = getBool(obj, "firstIsAverage", false),
                .bar_component = getBarComponent(obj),
                .quote_component = getQuoteComponent(obj),
                .trade_component = getTradeComponent(obj),
            }));
        },

        .variance => createWithAllocParams(variance_mod.Variance, variance_mod.VarianceParams, allocator, obj, .{
            .length = getUsize(obj, "length", 14),
            .is_unbiased = getBool(obj, "isUnbiased", true),
            .bar_component = getBarComponent(obj),
            .quote_component = getQuoteComponent(obj),
            .trade_component = getTradeComponent(obj),
        }),

        .standard_deviation => createWithAllocParams(stddev_mod.StandardDeviation, stddev_mod.StandardDeviationParams, allocator, obj, .{
            .length = getUsize(obj, "length", 14),
            .is_unbiased = getBool(obj, "isUnbiased", true),
            .bar_component = getBarComponent(obj),
            .quote_component = getQuoteComponent(obj),
            .trade_component = getTradeComponent(obj),
        }),

        .momentum => createWithAllocParams(momentum_mod.Momentum, momentum_mod.MomentumParams, allocator, obj, .{
            .length = getUsize(obj, "length", 14),
            .bar_component = getBarComponent(obj),
            .quote_component = getQuoteComponent(obj),
            .trade_component = getTradeComponent(obj),
        }),

        .rate_of_change => createWithAllocParams(roc_mod.RateOfChange, roc_mod.RateOfChangeParams, allocator, obj, .{
            .length = getUsize(obj, "length", 14),
            .bar_component = getBarComponent(obj),
            .quote_component = getQuoteComponent(obj),
            .trade_component = getTradeComponent(obj),
        }),

        .rate_of_change_percent => createWithAllocParams(rocp_mod.RateOfChangePercent, rocp_mod.RateOfChangePercentParams, allocator, obj, .{
            .length = getUsize(obj, "length", 14),
            .bar_component = getBarComponent(obj),
            .quote_component = getQuoteComponent(obj),
            .trade_component = getTradeComponent(obj),
        }),

        .rate_of_change_ratio => createWithAllocParams(rocr_mod.RateOfChangeRatio, rocr_mod.RateOfChangeRatioParams, allocator, obj, .{
            .length = getUsize(obj, "length", 14),
            .hundred_scale = getBool(obj, "hundredScale", false),
            .bar_component = getBarComponent(obj),
            .quote_component = getQuoteComponent(obj),
            .trade_component = getTradeComponent(obj),
        }),

        .absolute_price_oscillator => createWithAllocParams(apo_mod.AbsolutePriceOscillator, apo_mod.AbsolutePriceOscillatorParams, allocator, obj, .{
            .fast_length = getUsize(obj, "fastLength", 12),
            .slow_length = getUsize(obj, "slowLength", 26),
            .first_is_average = getBool(obj, "firstIsAverage", false),
            .bar_component = getBarComponent(obj),
            .quote_component = getQuoteComponent(obj),
            .trade_component = getTradeComponent(obj),
        }),

        .pearsons_correlation_coefficient => createWithAllocParams(pcc_mod.PearsonsCorrelationCoefficient, pcc_mod.PearsonsCorrelationCoefficientParams, allocator, obj, .{
            .length = getUsize(obj, "length", 14),
            .bar_component = getBarComponent(obj),
            .quote_component = getQuoteComponent(obj),
            .trade_component = getTradeComponent(obj),
        }),

        .linear_regression => createWithAllocParams(linreg_mod.LinearRegression, linreg_mod.LinearRegressionParams, allocator, obj, .{
            .length = getUsize(obj, "length", 14),
            .bar_component = getBarComponent(obj),
            .quote_component = getQuoteComponent(obj),
            .trade_component = getTradeComponent(obj),
        }),

        // ── arnaud legoux ────────────────────────────────────────────────

        .arnaud_legoux_moving_average => createWithAllocParams(alma_mod.ArnaudLegouxMovingAverage, alma_mod.ArnaudLegouxMovingAverageParams, allocator, obj, .{
            .window = getUsize(obj, "window", 9),
            .sigma = getF64(obj, "sigma", 6.0),
            .offset = getF64(obj, "offset", 0.85),
            .bar_component = getBarComponent(obj),
            .quote_component = getQuoteComponent(obj),
            .trade_component = getTradeComponent(obj),
        }),

        // ── donald lambert ───────────────────────────────────────────────

        .commodity_channel_index => createWithAllocParams(cci_mod.CommodityChannelIndex, cci_mod.CommodityChannelIndexParams, allocator, obj, .{
            .length = getUsize(obj, "length", 14),
            .inverse_scaling_factor = getF64(obj, "inverseScalingFactor", 0),
            .bar_component = getBarComponent(obj),
            .quote_component = getQuoteComponent(obj),
            .trade_component = getTradeComponent(obj),
        }),

        // ── gene quong ───────────────────────────────────────────────────

        .money_flow_index => createWithAllocParams(mfi_mod.MoneyFlowIndex, mfi_mod.MoneyFlowIndexParams, allocator, obj, .{
            .length = @as(u32, @intCast(getUsize(obj, "length", 14))),
            .bar_component = getBarComponent(obj),
            .quote_component = getQuoteComponent(obj),
            .trade_component = getTradeComponent(obj),
        }),

        // ── george lane ──────────────────────────────────────────────────

        .stochastic => createWithAllocParams(stoch_mod.Stochastic, stoch_mod.StochasticParams, allocator, obj, .{
            .fast_k_length = getUsize(obj, "fastKLength", 5),
            .slow_k_length = getUsize(obj, "slowKLength", 3),
            .slow_d_length = getUsize(obj, "slowDLength", 3),
            .first_is_average = getBool(obj, "firstIsAverage", false),
        }),

        // ── gerald appel ─────────────────────────────────────────────────

        .percentage_price_oscillator => createWithAllocParams(ppo_mod.PercentagePriceOscillator, ppo_mod.PercentagePriceOscillatorParams, allocator, obj, .{
            .fast_length = getUsize(obj, "fastLength", 12),
            .slow_length = getUsize(obj, "slowLength", 26),
            .first_is_average = getBool(obj, "firstIsAverage", false),
            .bar_component = getBarComponent(obj),
            .quote_component = getQuoteComponent(obj),
            .trade_component = getTradeComponent(obj),
        }),

        .moving_average_convergence_divergence => createWithAllocParams(macd_mod.MovingAverageConvergenceDivergence, macd_mod.MacdParams, allocator, obj, .{
            .fast_length = getUsize(obj, "fastLength", 12),
            .slow_length = getUsize(obj, "slowLength", 26),
            .signal_length = getUsize(obj, "signalLength", 9),
            .bar_component = getBarComponent(obj),
            .quote_component = getQuoteComponent(obj),
            .trade_component = getTradeComponent(obj),
        }),

        // ── igor livshin ─────────────────────────────────────────────────

        .balance_of_power => blk: {
            const ind = bop_mod.BalanceOfPower.init();
            const ptr = heapAlloc(bop_mod.BalanceOfPower, allocator, ind) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(bop_mod.BalanceOfPower) };
        },

        // ── jack hutson ──────────────────────────────────────────────────

        .triple_exponential_moving_average_oscillator => createWithParams(trix_mod.TripleExponentialMovingAverageOscillator, allocator, trix_mod.TripleExponentialMovingAverageOscillator.init(.{
            .length = getUsize(obj, "length", 14),
            .bar_component = getBarComponent(obj),
            .quote_component = getQuoteComponent(obj),
            .trade_component = getTradeComponent(obj),
        })),

        // ── john bollinger ───────────────────────────────────────────────

        .bollinger_bands => createWithAllocParams(bb_mod.BollingerBands, bb_mod.BollingerBandsParams, allocator, obj, .{
            .length = getUsize(obj, "length", 20),
            .upper_multiplier = getF64(obj, "upperMultiplier", 2.0),
            .lower_multiplier = getF64(obj, "lowerMultiplier", 2.0),
            .bar_component = getBarComponent(obj),
            .quote_component = getQuoteComponent(obj),
            .trade_component = getTradeComponent(obj),
        }),

        .bollinger_bands_trend => createWithAllocParams(bbt_mod.BollingerBandsTrend, bbt_mod.BollingerBandsTrendParams, allocator, obj, .{
            .fast_length = getUsize(obj, "fastLength", 20),
            .slow_length = getUsize(obj, "slowLength", 50),
            .upper_multiplier = getF64(obj, "upperMultiplier", 2.0),
            .lower_multiplier = getF64(obj, "lowerMultiplier", 2.0),
            .bar_component = getBarComponent(obj),
            .quote_component = getQuoteComponent(obj),
            .trade_component = getTradeComponent(obj),
        }),

        // ── john ehlers ──────────────────────────────────────────────────

        .super_smoother => blk: {
            const shortest: f64 = if (obj.get("shortestCyclePeriod")) |raw| switch (raw) {
                .float => |number| number,
                .integer => |number| @floatFromInt(number),
                else => return FactoryError.InvalidParams,
            } else 10.0;
            break :blk createWithParams(ss_mod.SuperSmoother, allocator, ss_mod.SuperSmoother.init(.{
                .shortest_cycle_period = shortest,
                .bar_component = getBarComponent(obj),
                .quote_component = getQuoteComponent(obj),
                .trade_component = getTradeComponent(obj),
            }));
        },

        .center_of_gravity_oscillator => blk: {
            const length: i32 = if (obj.get("length")) |raw| switch (raw) {
                .integer => |number| if (number >= std.math.minInt(i32) and number <= std.math.maxInt(i32)) @intCast(number) else return FactoryError.InvalidParams,
                .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= @as(f64, @floatFromInt(std.math.minInt(i32))) and number <= @as(f64, @floatFromInt(std.math.maxInt(i32)))) @intFromFloat(number) else return FactoryError.InvalidParams,
                else => return FactoryError.InvalidParams,
            } else 10;
            const centered: bool = if (obj.get("centered")) |raw| switch (raw) {
                .bool => |flag| flag,
                else => return FactoryError.InvalidParams,
            } else false;
            const p = cog_mod.Params{
                .length = length,
                .centered = centered,
                .bar_component = getBarComponent(obj),
                .quote_component = getQuoteComponent(obj),
                .trade_component = getTradeComponent(obj),
            };
            const ind = cog_mod.CenterOfGravityOscillator.init(allocator, p) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(cog_mod.CenterOfGravityOscillator, allocator, ind) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(cog_mod.CenterOfGravityOscillator) };
        },

        .cyber_cycle => blk: {
            if (hasKey(obj, "smoothingFactor")) {
                const ind = cc_mod.CyberCycle.initSmoothingFactor(.{
                    .smoothing_factor = getF64(obj, "smoothingFactor", 0.07),
                    .signal_lag = getInt(obj, "signalLag", 9),
                    .bar_component = getBarComponent(obj),
                    .quote_component = getQuoteComponent(obj),
                    .trade_component = getTradeComponent(obj),
                }) catch return FactoryError.IndicatorInitFailed;
                const ptr = heapAlloc(cc_mod.CyberCycle, allocator, ind) catch return FactoryError.OutOfMemory;
                break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(cc_mod.CyberCycle) };
            }
            const ind = cc_mod.CyberCycle.initLength(.{
                .length = getInt(obj, "length", 28),
                .signal_lag = getInt(obj, "signalLag", 9),
                .bar_component = getBarComponent(obj),
                .quote_component = getQuoteComponent(obj),
                .trade_component = getTradeComponent(obj),
            }) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(cc_mod.CyberCycle, allocator, ind) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(cc_mod.CyberCycle) };
        },

        .instantaneous_trend_line => blk: {
            if (hasKey(obj, "smoothingFactor")) {
                const ind = itl_mod.InstantaneousTrendLine.initSmoothingFactor(.{
                    .smoothing_factor = getF64(obj, "smoothingFactor", 0.07),
                    .bar_component = getBarComponent(obj),
                    .quote_component = getQuoteComponent(obj),
                    .trade_component = getTradeComponent(obj),
                }) catch return FactoryError.IndicatorInitFailed;
                const ptr = heapAlloc(itl_mod.InstantaneousTrendLine, allocator, ind) catch return FactoryError.OutOfMemory;
                break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(itl_mod.InstantaneousTrendLine) };
            }
            const ind = itl_mod.InstantaneousTrendLine.initLength(.{
                .length = getInt(obj, "length", 14),
                .bar_component = getBarComponent(obj),
                .quote_component = getQuoteComponent(obj),
                .trade_component = getTradeComponent(obj),
            }) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(itl_mod.InstantaneousTrendLine, allocator, ind) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(itl_mod.InstantaneousTrendLine) };
        },

        .zero_lag_exponential_moving_average => createWithAllocParams(zlema_mod.ZeroLagExponentialMovingAverage, zlema_mod.ZeroLagExponentialMovingAverageParams, allocator, obj, .{
            .smoothing_factor = getF64(obj, "smoothingFactor", 0.25),
            .velocity_gain_factor = getF64(obj, "velocityGainFactor", 0.5),
            .velocity_momentum_length = getInt(obj, "velocityMomentumLength", 3),
            .bar_component = getBarComponent(obj),
            .quote_component = getQuoteComponent(obj),
            .trade_component = getTradeComponent(obj),
        }),

        .zero_lag_error_correcting_exponential_moving_average => blk: {
            if (hasKey(obj, "gainStep") or (hasKey(obj, "length") and hasKey(obj, "smoothingFactor"))) {
                return FactoryError.InvalidParams;
            }
            const gain_limit: i32 = if (obj.get("gainLimit")) |raw| switch (raw) {
                .integer => |number| if (number >= std.math.minInt(i32) and number <= std.math.maxInt(i32)) @intCast(number) else return FactoryError.InvalidParams,
                .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= @as(f64, @floatFromInt(std.math.minInt(i32))) and number <= @as(f64, @floatFromInt(std.math.maxInt(i32)))) @intFromFloat(number) else return FactoryError.InvalidParams,
                else => return FactoryError.InvalidParams,
            } else 50;
            if (obj.get("smoothingFactor")) |raw_sf| {
                const sf: f64 = switch (raw_sf) {
                    .float => |number| number,
                    .integer => |number| @floatFromInt(number),
                    else => return FactoryError.InvalidParams,
                };
                break :blk createWithParams(
                    zlecema_mod.ZeroLagErrorCorrectingExponentialMovingAverage,
                    allocator,
                    zlecema_mod.ZeroLagErrorCorrectingExponentialMovingAverage.initFromSmoothingFactor(.{
                        .smoothing_factor = sf,
                        .gain_limit = gain_limit,
                        .bar_component = getBarComponent(obj),
                        .quote_component = getQuoteComponent(obj),
                        .trade_component = getTradeComponent(obj),
                    }),
                );
            }
            const length: i64 = if (obj.get("length")) |raw| switch (raw) {
                .integer => |number| number,
                .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= @as(f64, @floatFromInt(std.math.minInt(i64))) and number < @as(f64, @floatFromInt(std.math.maxInt(i64)))) @intFromFloat(number) else return FactoryError.InvalidParams,
                else => return FactoryError.InvalidParams,
            } else 20;
            break :blk createWithParams(
                zlecema_mod.ZeroLagErrorCorrectingExponentialMovingAverage,
                allocator,
                zlecema_mod.ZeroLagErrorCorrectingExponentialMovingAverage.initFromLength(.{
                    .length = length,
                    .gain_limit = gain_limit,
                    .bar_component = getBarComponent(obj),
                    .quote_component = getQuoteComponent(obj),
                    .trade_component = getTradeComponent(obj),
                }),
            );
        },

        .roofing_filter => blk: {
            const shortest: f64 = if (obj.get("shortestCyclePeriod")) |raw| switch (raw) {
                .float => |number| number,
                .integer => |number| @floatFromInt(number),
                else => return FactoryError.InvalidParams,
            } else 10.0;
            const longest: f64 = if (obj.get("longestCyclePeriod")) |raw| switch (raw) {
                .float => |number| number,
                .integer => |number| @floatFromInt(number),
                else => return FactoryError.InvalidParams,
            } else 48.0;
            const poles: i32 = if (obj.get("highpassPoles")) |raw| switch (raw) {
                .integer => |number| if (number >= std.math.minInt(i32) and number <= std.math.maxInt(i32)) @intCast(number) else return FactoryError.InvalidParams,
                .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= @as(f64, @floatFromInt(std.math.minInt(i32))) and number <= @as(f64, @floatFromInt(std.math.maxInt(i32)))) @intFromFloat(number) else return FactoryError.InvalidParams,
                else => return FactoryError.InvalidParams,
            } else 2;
            const zero_mean: bool = if (obj.get("zeroMean")) |raw| switch (raw) {
                .bool => |flag| flag,
                else => return FactoryError.InvalidParams,
            } else false;
            break :blk createWithParams(rf_mod.RoofingFilter, allocator, rf_mod.RoofingFilter.init(.{
                .shortest_cycle_period = shortest,
                .longest_cycle_period = longest,
                .highpass_poles = poles,
                .zero_mean = zero_mean,
                .bar_component = getBarComponent(obj),
                .quote_component = getQuoteComponent(obj),
                .trade_component = getTradeComponent(obj),
            }));
        },

        .mesa_adaptive_moving_average => blk: {
            if (hasKey(obj, "fastLimitSmoothingFactor") or hasKey(obj, "slowLimitSmoothingFactor")) {
                const ind = mama_mod.MesaAdaptiveMovingAverage.initSmoothingFactor(.{
                    .fast_limit_smoothing_factor = getF64(obj, "fastLimitSmoothingFactor", 0.5),
                    .slow_limit_smoothing_factor = getF64(obj, "slowLimitSmoothingFactor", 0.05),
                    .bar_component = getBarComponent(obj),
                    .quote_component = getQuoteComponent(obj),
                    .trade_component = getTradeComponent(obj),
                }) catch return FactoryError.IndicatorInitFailed;
                const ptr = heapAlloc(mama_mod.MesaAdaptiveMovingAverage, allocator, ind) catch return FactoryError.OutOfMemory;
                break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(mama_mod.MesaAdaptiveMovingAverage) };
            }
            if (obj.count() == 0) {
                const ind = mama_mod.MesaAdaptiveMovingAverage.initDefault() catch return FactoryError.IndicatorInitFailed;
                const ptr = heapAlloc(mama_mod.MesaAdaptiveMovingAverage, allocator, ind) catch return FactoryError.OutOfMemory;
                break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(mama_mod.MesaAdaptiveMovingAverage) };
            }
            const ind = mama_mod.MesaAdaptiveMovingAverage.initLength(.{
                .fast_limit_length = getInt(obj, "fastLimitLength", 3),
                .slow_limit_length = getInt(obj, "slowLimitLength", 39),
                .bar_component = getBarComponent(obj),
                .quote_component = getQuoteComponent(obj),
                .trade_component = getTradeComponent(obj),
            }) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(mama_mod.MesaAdaptiveMovingAverage, allocator, ind) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(mama_mod.MesaAdaptiveMovingAverage) };
        },

        .fractal_adaptive_moving_average => blk: {
            const length: i32 = if (obj.get("length")) |raw| switch (raw) {
                .integer => |number| if (number >= std.math.minInt(i32) and number <= std.math.maxInt(i32)) @intCast(number) else return FactoryError.InvalidParams,
                .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= @as(f64, @floatFromInt(std.math.minInt(i32))) and number <= @as(f64, @floatFromInt(std.math.maxInt(i32)))) @intFromFloat(number) else return FactoryError.InvalidParams,
                else => return FactoryError.InvalidParams,
            } else 16;
            const slowest: f64 = if (obj.get("slowestSmoothingFactor")) |raw| switch (raw) {
                .float => |number| number,
                .integer => |number| @floatFromInt(number),
                else => return FactoryError.InvalidParams,
            } else 0.01;
            const mode: i32 = if (obj.get("coefficientMode")) |raw| switch (raw) {
                .integer => |number| if (number >= std.math.minInt(i32) and number <= std.math.maxInt(i32)) @intCast(number) else return FactoryError.InvalidParams,
                .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= @as(f64, @floatFromInt(std.math.minInt(i32))) and number <= @as(f64, @floatFromInt(std.math.maxInt(i32)))) @intFromFloat(number) else return FactoryError.InvalidParams,
                else => return FactoryError.InvalidParams,
            } else 1;
            const options = frama_mod.FractalAdaptiveMovingAverageParams{
                .length = length,
                .slowest_smoothing_factor = slowest,
                .coefficient_mode = mode,
                .bar_component = getBarComponent(obj),
                .quote_component = getQuoteComponent(obj),
                .trade_component = getTradeComponent(obj),
            };
            const ind = frama_mod.FractalAdaptiveMovingAverage.init(allocator, options) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(frama_mod.FractalAdaptiveMovingAverage, allocator, ind) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(frama_mod.FractalAdaptiveMovingAverage) };
        },

        .dominant_cycle => blk: {
            if (obj.count() == 0) {
                const ind = dc_mod.DominantCycle.initDefault() catch return FactoryError.IndicatorInitFailed;
                const ptr = heapAlloc(dc_mod.DominantCycle, allocator, ind) catch return FactoryError.OutOfMemory;
                break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(dc_mod.DominantCycle) };
            }
            const ind = dc_mod.DominantCycle.init(.{
                .bar_component = getBarComponent(obj),
                .quote_component = getQuoteComponent(obj),
                .trade_component = getTradeComponent(obj),
            }) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(dc_mod.DominantCycle, allocator, ind) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(dc_mod.DominantCycle) };
        },

        .sine_wave => blk: {
            if (obj.count() == 0) {
                const ind = sw_mod.SineWave.initDefault() catch return FactoryError.IndicatorInitFailed;
                const ptr = heapAlloc(sw_mod.SineWave, allocator, ind) catch return FactoryError.OutOfMemory;
                break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(sw_mod.SineWave) };
            }
            const ind = sw_mod.SineWave.init(.{
                .bar_component = getBarComponent(obj),
                .quote_component = getQuoteComponent(obj),
                .trade_component = getTradeComponent(obj),
            }) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(sw_mod.SineWave, allocator, ind) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(sw_mod.SineWave) };
        },

        .hilbert_transformer_instantaneous_trend_line => blk: {
            if (obj.count() == 0) {
                const ind = htitl_mod.HilbertTransformerInstantaneousTrendLine.initDefault() catch return FactoryError.IndicatorInitFailed;
                const ptr = heapAlloc(htitl_mod.HilbertTransformerInstantaneousTrendLine, allocator, ind) catch return FactoryError.OutOfMemory;
                break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(htitl_mod.HilbertTransformerInstantaneousTrendLine) };
            }
            const ind = htitl_mod.HilbertTransformerInstantaneousTrendLine.init(.{
                .trend_line_smoothing_length = getU8(obj, "trendLineSmoothingLength", 4),
                .cycle_part_multiplier = getF64(obj, "cyclePartMultiplier", 1.0),
                .bar_component = getBarComponent(obj),
                .quote_component = getQuoteComponent(obj),
                .trade_component = getTradeComponent(obj),
            }) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(htitl_mod.HilbertTransformerInstantaneousTrendLine, allocator, ind) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(htitl_mod.HilbertTransformerInstantaneousTrendLine) };
        },

        .trend_cycle_mode => blk: {
            if (obj.count() == 0) {
                const ind = tcm_mod.TrendCycleMode.initDefault() catch return FactoryError.IndicatorInitFailed;
                const ptr = heapAlloc(tcm_mod.TrendCycleMode, allocator, ind) catch return FactoryError.OutOfMemory;
                break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(tcm_mod.TrendCycleMode) };
            }
            const ind = tcm_mod.TrendCycleMode.init(.{
                .trend_line_smoothing_length = getU8(obj, "trendLineSmoothingLength", 4),
                .cycle_part_multiplier = getF64(obj, "cyclePartMultiplier", 1.0),
                .separation_percentage = getF64(obj, "separationPercentage", 1.5),
                .bar_component = getBarComponent(obj),
                .quote_component = getQuoteComponent(obj),
                .trade_component = getTradeComponent(obj),
            }) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(tcm_mod.TrendCycleMode, allocator, ind) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(tcm_mod.TrendCycleMode) };
        },

        .corona_spectrum => blk: {
            const defaults = cs_mod.defaultParams();
            const p = cs_mod.Params{
                .min_raster_value = getF64(obj, "minRasterValue", defaults.min_raster_value),
                .max_raster_value = getF64(obj, "maxRasterValue", defaults.max_raster_value),
                .min_parameter_value = getF64(obj, "minParameterValue", defaults.min_parameter_value),
                .max_parameter_value = getF64(obj, "maxParameterValue", defaults.max_parameter_value),
                .high_pass_filter_cutoff = getInt(obj, "highPassFilterCutoff", defaults.high_pass_filter_cutoff),
                .bar_component = getBarComponent(obj),
                .quote_component = getQuoteComponent(obj),
                .trade_component = getTradeComponent(obj),
            };
            const ind = cs_mod.CoronaSpectrum.init(allocator, p) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(cs_mod.CoronaSpectrum, allocator, ind) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(cs_mod.CoronaSpectrum) };
        },

        .corona_signal_to_noise_ratio => blk: {
            const defaults = csnr_mod.defaultParams();
            const p = csnr_mod.Params{
                .raster_length = getInt(obj, "rasterLength", defaults.raster_length),
                .max_raster_value = getF64(obj, "maxRasterValue", defaults.max_raster_value),
                .min_parameter_value = getF64(obj, "minParameterValue", defaults.min_parameter_value),
                .max_parameter_value = getF64(obj, "maxParameterValue", defaults.max_parameter_value),
                .high_pass_filter_cutoff = getInt(obj, "highPassFilterCutoff", defaults.high_pass_filter_cutoff),
                .minimal_period = getInt(obj, "minimalPeriod", defaults.minimal_period),
                .maximal_period = getInt(obj, "maximalPeriod", defaults.maximal_period),
                .bar_component = getBarComponent(obj),
                .quote_component = getQuoteComponent(obj),
                .trade_component = getTradeComponent(obj),
                .use_previous_value_for_range = getBool(obj, "usePreviousValueForRange", defaults.use_previous_value_for_range),
            };
            const ind = csnr_mod.CoronaSignalToNoiseRatio.init(allocator, p) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(csnr_mod.CoronaSignalToNoiseRatio, allocator, ind) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(csnr_mod.CoronaSignalToNoiseRatio) };
        },

        .corona_swing_position => blk: {
            const defaults = cswp_mod.defaultParams();
            const p = cswp_mod.Params{
                .raster_length = getInt(obj, "rasterLength", defaults.raster_length),
                .max_raster_value = getF64(obj, "maxRasterValue", defaults.max_raster_value),
                .min_parameter_value = getF64(obj, "minParameterValue", defaults.min_parameter_value),
                .max_parameter_value = getF64(obj, "maxParameterValue", defaults.max_parameter_value),
                .high_pass_filter_cutoff = getInt(obj, "highPassFilterCutoff", defaults.high_pass_filter_cutoff),
                .minimal_period = getInt(obj, "minimalPeriod", defaults.minimal_period),
                .maximal_period = getInt(obj, "maximalPeriod", defaults.maximal_period),
                .lead_window = getInt(obj, "leadWindow", defaults.lead_window),
                .position_window = getInt(obj, "positionWindow", defaults.position_window),
                .bar_component = getBarComponent(obj),
                .quote_component = getQuoteComponent(obj),
                .trade_component = getTradeComponent(obj),
            };
            const ind = cswp_mod.CoronaSwingPosition.init(allocator, p) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(cswp_mod.CoronaSwingPosition, allocator, ind) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(cswp_mod.CoronaSwingPosition) };
        },

        .corona_trend_vigor => blk: {
            const defaults = ctv_mod.defaultParams();
            const p = ctv_mod.Params{
                .raster_length = getInt(obj, "rasterLength", defaults.raster_length),
                .max_raster_value = getF64(obj, "maxRasterValue", defaults.max_raster_value),
                .min_parameter_value = getF64(obj, "minParameterValue", defaults.min_parameter_value),
                .max_parameter_value = getF64(obj, "maxParameterValue", defaults.max_parameter_value),
                .high_pass_filter_cutoff = getInt(obj, "highPassFilterCutoff", defaults.high_pass_filter_cutoff),
                .minimal_period = getInt(obj, "minimalPeriod", defaults.minimal_period),
                .maximal_period = getInt(obj, "maximalPeriod", defaults.maximal_period),
                .lookback_offset = getInt(obj, "lookbackOffset", defaults.lookback_offset),
                .bar_component = getBarComponent(obj),
                .quote_component = getQuoteComponent(obj),
                .trade_component = getTradeComponent(obj),
            };
            const ind = ctv_mod.CoronaTrendVigor.init(allocator, p) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(ctv_mod.CoronaTrendVigor, allocator, ind) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(ctv_mod.CoronaTrendVigor) };
        },

        .auto_correlation_indicator => blk: {
            const p = aci_mod.Params{
                .min_lag = getInt(obj, "minLag", 3),
                .max_lag = getInt(obj, "maxLag", 48),
                .smoothing_period = getInt(obj, "smoothingPeriod", 10),
                .averaging_length = getInt(obj, "averagingLength", 0),
                .bar_component = getBarComponent(obj),
                .quote_component = getQuoteComponent(obj),
                .trade_component = getTradeComponent(obj),
            };
            const ind = aci_mod.AutoCorrelationIndicator.init(allocator, p) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(aci_mod.AutoCorrelationIndicator, allocator, ind) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(aci_mod.AutoCorrelationIndicator) };
        },

        .auto_correlation_periodogram => blk: {
            var p = acp_mod.defaultParams();
            for (obj.keys(), obj.values()) |key, raw| {
                if (std.mem.eql(u8, key, "source")) {
                    p.source = switch (raw) {
                        .string => |text| acp_mod.Source.fromStr(text) orelse return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "minPeriod")) {
                    p.min_period = switch (raw) {
                        .integer => |number| if (number >= std.math.minInt(i32) and number <= std.math.maxInt(i32)) @intCast(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "maxPeriod")) {
                    p.max_period = switch (raw) {
                        .integer => |number| if (number >= std.math.minInt(i32) and number <= std.math.maxInt(i32)) @intCast(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "averagingLength")) {
                    p.averaging_length = switch (raw) {
                        .integer => |number| if (number >= std.math.minInt(i32) and number <= std.math.maxInt(i32)) @intCast(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "enhanceResolution")) {
                    p.enhance_resolution = switch (raw) {
                        .bool => |flag| flag,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "barComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 8) @intCast(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    p.bar_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "quoteComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 7) @intCast(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    p.quote_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "tradeComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 1) @intCast(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    p.trade_component = @enumFromInt(comp_code);
                } else {
                    return FactoryError.InvalidParams;
                }
            }
            const ind = acp_mod.AutoCorrelationPeriodogram.init(allocator, p) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(acp_mod.AutoCorrelationPeriodogram, allocator, ind) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(acp_mod.AutoCorrelationPeriodogram) };
        },

        .comb_band_pass_spectrum => blk: {
            var p = cbps_mod.defaultParams();
            for (obj.keys(), obj.values()) |key, raw| {
                if (std.mem.eql(u8, key, "minPeriod")) {
                    p.min_period = switch (raw) {
                        .integer => |number| if (number >= std.math.minInt(i32) and number <= std.math.maxInt(i32)) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= @as(f64, @floatFromInt(std.math.minInt(i32))) and number <= @as(f64, @floatFromInt(std.math.maxInt(i32)))) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "maxPeriod")) {
                    p.max_period = switch (raw) {
                        .integer => |number| if (number >= std.math.minInt(i32) and number <= std.math.maxInt(i32)) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= @as(f64, @floatFromInt(std.math.minInt(i32))) and number <= @as(f64, @floatFromInt(std.math.maxInt(i32)))) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "bandwidth")) {
                    p.bandwidth = switch (raw) {
                        .float => |number| if (std.math.isFinite(number)) number else return FactoryError.InvalidParams,
                        .integer => |number| @floatFromInt(number),
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "highpassPeriod")) {
                    p.highpass_period = switch (raw) {
                        .float => |number| if (std.math.isFinite(number)) number else return FactoryError.InvalidParams,
                        .integer => |number| @floatFromInt(number),
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "smoothingPeriod")) {
                    p.smoothing_period = switch (raw) {
                        .float => |number| if (std.math.isFinite(number)) number else return FactoryError.InvalidParams,
                        .integer => |number| @floatFromInt(number),
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "spectralDilationCompensation")) {
                    p.spectral_dilation_compensation = switch (raw) {
                        .bool => |flag| flag,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "enhanceResolution")) {
                    p.enhance_resolution = switch (raw) {
                        .bool => |flag| flag,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "barComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 8) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 8) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    p.bar_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "quoteComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 7) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 7) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    p.quote_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "tradeComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 1) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 1) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    p.trade_component = @enumFromInt(comp_code);
                } else {
                    return FactoryError.InvalidParams;
                }
            }
            const ind = cbps_mod.CombBandPassSpectrum.init(allocator, p) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(cbps_mod.CombBandPassSpectrum, allocator, ind) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(cbps_mod.CombBandPassSpectrum) };
        },

        .discrete_fourier_transform_spectrum => blk: {
            var p = dfts_mod.defaultParams();
            for (obj.keys(), obj.values()) |key, raw| {
                if (std.mem.eql(u8, key, "minPeriod")) {
                    p.min_period = switch (raw) {
                        .integer => |number| if (number >= std.math.minInt(i32) and number <= std.math.maxInt(i32)) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= @as(f64, @floatFromInt(std.math.minInt(i32))) and number <= @as(f64, @floatFromInt(std.math.maxInt(i32)))) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "maxPeriod")) {
                    p.max_period = switch (raw) {
                        .integer => |number| if (number >= std.math.minInt(i32) and number <= std.math.maxInt(i32)) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= @as(f64, @floatFromInt(std.math.minInt(i32))) and number <= @as(f64, @floatFromInt(std.math.maxInt(i32)))) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "windowLength")) {
                    p.window_length = switch (raw) {
                        .integer => |number| if (number >= std.math.minInt(i32) and number <= std.math.maxInt(i32)) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= @as(f64, @floatFromInt(std.math.minInt(i32))) and number <= @as(f64, @floatFromInt(std.math.maxInt(i32)))) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "highpassPeriod")) {
                    p.highpass_period = switch (raw) {
                        .float => |number| if (std.math.isFinite(number)) number else return FactoryError.InvalidParams,
                        .integer => |number| @floatFromInt(number),
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "smoothingPeriod")) {
                    p.smoothing_period = switch (raw) {
                        .float => |number| if (std.math.isFinite(number)) number else return FactoryError.InvalidParams,
                        .integer => |number| @floatFromInt(number),
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "spectralDilationCompensation")) {
                    p.spectral_dilation_compensation = switch (raw) {
                        .bool => |flag| flag,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "enhanceResolution")) {
                    p.enhance_resolution = switch (raw) {
                        .bool => |flag| flag,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "barComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 8) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 8) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    p.bar_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "quoteComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 7) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 7) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    p.quote_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "tradeComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 1) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 1) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    p.trade_component = @enumFromInt(comp_code);
                } else {
                    return FactoryError.InvalidParams;
                }
            }
            const ind = dfts_mod.DiscreteFourierTransformSpectrum.init(allocator, p) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(dfts_mod.DiscreteFourierTransformSpectrum, allocator, ind) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(dfts_mod.DiscreteFourierTransformSpectrum) };
        },

        .transformed_discrete_fourier_transform_spectrum => blk: {
            var p = tdfts_mod.defaultParams();
            for (obj.keys(), obj.values()) |key, raw| {
                if (std.mem.eql(u8, key, "minPeriod")) {
                    p.min_period = switch (raw) {
                        .integer => |number| if (number >= std.math.minInt(i32) and number <= std.math.maxInt(i32)) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= @as(f64, @floatFromInt(std.math.minInt(i32))) and number <= @as(f64, @floatFromInt(std.math.maxInt(i32)))) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "maxPeriod")) {
                    p.max_period = switch (raw) {
                        .integer => |number| if (number >= std.math.minInt(i32) and number <= std.math.maxInt(i32)) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= @as(f64, @floatFromInt(std.math.minInt(i32))) and number <= @as(f64, @floatFromInt(std.math.maxInt(i32)))) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "windowLength")) {
                    p.window_length = switch (raw) {
                        .integer => |number| if (number >= std.math.minInt(i32) and number <= std.math.maxInt(i32)) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= @as(f64, @floatFromInt(std.math.minInt(i32))) and number <= @as(f64, @floatFromInt(std.math.maxInt(i32)))) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "highpassPeriod")) {
                    p.highpass_period = switch (raw) {
                        .float => |number| if (std.math.isFinite(number)) number else return FactoryError.InvalidParams,
                        .integer => |number| @floatFromInt(number),
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "barComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 8) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 8) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    p.bar_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "quoteComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 7) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 7) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    p.quote_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "tradeComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 1) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 1) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    p.trade_component = @enumFromInt(comp_code);
                } else {
                    return FactoryError.InvalidParams;
                }
            }
            const ind = tdfts_mod.TransformedDiscreteFourierTransformSpectrum.init(allocator, p) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(tdfts_mod.TransformedDiscreteFourierTransformSpectrum, allocator, ind) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(tdfts_mod.TransformedDiscreteFourierTransformSpectrum) };
        },

        .auto_correlation_heatmap => blk: {
            var p = ach_mod.defaultParams();
            for (obj.keys(), obj.values()) |key, raw| {
                if (std.mem.eql(u8, key, "length")) {
                    p.length = switch (raw) {
                        .integer => |number| if (number >= std.math.minInt(i32) and number <= std.math.maxInt(i32)) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= @as(f64, @floatFromInt(std.math.minInt(i32))) and number <= @as(f64, @floatFromInt(std.math.maxInt(i32)))) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "smoothingPeriod")) {
                    p.smoothing_period = switch (raw) {
                        .float => |number| if (std.math.isFinite(number)) number else return FactoryError.InvalidParams,
                        .integer => |number| @floatFromInt(number),
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "maxLag")) {
                    p.max_lag = switch (raw) {
                        .integer => |number| if (number >= std.math.minInt(i32) and number <= std.math.maxInt(i32)) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= @as(f64, @floatFromInt(std.math.minInt(i32))) and number <= @as(f64, @floatFromInt(std.math.maxInt(i32)))) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "barComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 8) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 8) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    p.bar_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "quoteComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 7) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 7) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    p.quote_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "tradeComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 1) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 1) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    p.trade_component = @enumFromInt(comp_code);
                } else {
                    return FactoryError.InvalidParams;
                }
            }
            const ind = ach_mod.AutoCorrelationHeatmap.init(allocator, p) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(ach_mod.AutoCorrelationHeatmap, allocator, ind) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(ach_mod.AutoCorrelationHeatmap) };
        },

        .roofed_auto_correlation_heatmap => blk: {
            var p = rach_mod.defaultParams();
            for (obj.keys(), obj.values()) |key, raw| {
                if (std.mem.eql(u8, key, "minLag")) {
                    p.min_lag = switch (raw) {
                        .integer => |number| if (number >= std.math.minInt(i32) and number <= std.math.maxInt(i32)) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= @as(f64, @floatFromInt(std.math.minInt(i32))) and number <= @as(f64, @floatFromInt(std.math.maxInt(i32)))) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "maxLag")) {
                    p.max_lag = switch (raw) {
                        .integer => |number| if (number >= std.math.minInt(i32) and number <= std.math.maxInt(i32)) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= @as(f64, @floatFromInt(std.math.minInt(i32))) and number <= @as(f64, @floatFromInt(std.math.maxInt(i32)))) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "averagingLength")) {
                    p.averaging_length = switch (raw) {
                        .integer => |number| if (number >= std.math.minInt(i32) and number <= std.math.maxInt(i32)) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= @as(f64, @floatFromInt(std.math.minInt(i32))) and number <= @as(f64, @floatFromInt(std.math.maxInt(i32)))) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "highpassPeriod")) {
                    p.highpass_period = switch (raw) {
                        .float => |number| if (std.math.isFinite(number)) number else return FactoryError.InvalidParams,
                        .integer => |number| @floatFromInt(number),
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "smoothingPeriod")) {
                    p.smoothing_period = switch (raw) {
                        .float => |number| if (std.math.isFinite(number)) number else return FactoryError.InvalidParams,
                        .integer => |number| @floatFromInt(number),
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "barComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 8) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 8) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    p.bar_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "quoteComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 7) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 7) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    p.quote_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "tradeComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 1) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 1) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    p.trade_component = @enumFromInt(comp_code);
                } else {
                    return FactoryError.InvalidParams;
                }
            }
            const ind = rach_mod.RoofedAutoCorrelationHeatmap.init(allocator, p) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(rach_mod.RoofedAutoCorrelationHeatmap, allocator, ind) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(rach_mod.RoofedAutoCorrelationHeatmap) };
        },

        .filter_bank_spectrum => blk: {
            var options = fbs_mod.defaultParams();
            for (obj.keys(), obj.values()) |key, raw| {
                if (std.mem.eql(u8, key, "minPeriod")) {
                    options.min_period = switch (raw) {
                        .integer => |number| if (number >= std.math.minInt(i32) and number <= std.math.maxInt(i32)) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= @as(f64, @floatFromInt(std.math.minInt(i32))) and number <= @as(f64, @floatFromInt(std.math.maxInt(i32)))) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "maxPeriod")) {
                    options.max_period = switch (raw) {
                        .integer => |number| if (number >= std.math.minInt(i32) and number <= std.math.maxInt(i32)) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= @as(f64, @floatFromInt(std.math.minInt(i32))) and number <= @as(f64, @floatFromInt(std.math.maxInt(i32)))) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "centroidMinPeriod")) {
                    options.centroid_min_period = switch (raw) {
                        .integer => |number| if (number >= std.math.minInt(i32) and number <= std.math.maxInt(i32)) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= @as(f64, @floatFromInt(std.math.minInt(i32))) and number <= @as(f64, @floatFromInt(std.math.maxInt(i32)))) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "medianLength")) {
                    options.median_length = switch (raw) {
                        .integer => |number| if (number >= std.math.minInt(i32) and number <= std.math.maxInt(i32)) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= @as(f64, @floatFromInt(std.math.minInt(i32))) and number <= @as(f64, @floatFromInt(std.math.maxInt(i32)))) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "highpassPeriod")) {
                    options.highpass_period = switch (raw) {
                        .float => |number| if (std.math.isFinite(number)) number else return FactoryError.InvalidParams,
                        .integer => |number| @floatFromInt(number),
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "bandwidth")) {
                    options.bandwidth = switch (raw) {
                        .float => |number| if (std.math.isFinite(number)) number else return FactoryError.InvalidParams,
                        .integer => |number| @floatFromInt(number),
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "barComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 8) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 8) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.bar_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "quoteComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 7) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 7) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.quote_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "tradeComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 1) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 1) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.trade_component = @enumFromInt(comp_code);
                } else {
                    return FactoryError.InvalidParams;
                }
            }
            const instance = fbs_mod.FilterBankSpectrum.init(allocator, options) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(fbs_mod.FilterBankSpectrum, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(fbs_mod.FilterBankSpectrum) };
        },

        .griffiths_spectrum => blk: {
            var options = gs_mod.defaultParams();
            for (obj.keys(), obj.values()) |key, raw| {
                if (std.mem.eql(u8, key, "lowerBound")) {
                    options.lower_bound = switch (raw) {
                        .integer => |number| if (number >= std.math.minInt(i32) and number <= std.math.maxInt(i32)) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= @as(f64, @floatFromInt(std.math.minInt(i32))) and number <= @as(f64, @floatFromInt(std.math.maxInt(i32)))) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "upperBound")) {
                    options.upper_bound = switch (raw) {
                        .integer => |number| if (number >= std.math.minInt(i32) and number <= std.math.maxInt(i32)) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= @as(f64, @floatFromInt(std.math.minInt(i32))) and number <= @as(f64, @floatFromInt(std.math.maxInt(i32)))) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "length")) {
                    options.length = switch (raw) {
                        .integer => |number| if (number >= std.math.minInt(i32) and number <= std.math.maxInt(i32)) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= @as(f64, @floatFromInt(std.math.minInt(i32))) and number <= @as(f64, @floatFromInt(std.math.maxInt(i32)))) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "barComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 8) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 8) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.bar_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "quoteComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 7) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 7) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.quote_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "tradeComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 1) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 1) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.trade_component = @enumFromInt(comp_code);
                } else {
                    return FactoryError.InvalidParams;
                }
            }
            const instance = gs_mod.GriffithsSpectrum.init(allocator, options) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(gs_mod.GriffithsSpectrum, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(gs_mod.GriffithsSpectrum) };
        },

        .griffiths_dominant_cycle => blk: {
            var options = gdc_mod.defaultParams();
            for (obj.keys(), obj.values()) |key, raw| {
                if (std.mem.eql(u8, key, "lowerBound")) {
                    options.lower_bound = switch (raw) {
                        .integer => |number| if (number >= std.math.minInt(i32) and number <= std.math.maxInt(i32)) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= @as(f64, @floatFromInt(std.math.minInt(i32))) and number <= @as(f64, @floatFromInt(std.math.maxInt(i32)))) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "upperBound")) {
                    options.upper_bound = switch (raw) {
                        .integer => |number| if (number >= std.math.minInt(i32) and number <= std.math.maxInt(i32)) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= @as(f64, @floatFromInt(std.math.minInt(i32))) and number <= @as(f64, @floatFromInt(std.math.maxInt(i32)))) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "length")) {
                    options.length = switch (raw) {
                        .integer => |number| if (number >= std.math.minInt(i32) and number <= std.math.maxInt(i32)) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= @as(f64, @floatFromInt(std.math.minInt(i32))) and number <= @as(f64, @floatFromInt(std.math.maxInt(i32)))) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "barComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 8) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 8) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.bar_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "quoteComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 7) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 7) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.quote_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "tradeComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 1) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 1) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.trade_component = @enumFromInt(comp_code);
                } else {
                    return FactoryError.InvalidParams;
                }
            }
            const instance = gdc_mod.GriffithsDominantCycle.init(allocator, options) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(gdc_mod.GriffithsDominantCycle, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(gdc_mod.GriffithsDominantCycle) };
        },

        .griffiths_predictor => blk: {
            var options = gp_mod.defaultParams();
            for (obj.keys(), obj.values()) |key, raw| {
                if (std.mem.eql(u8, key, "lowerBound")) {
                    options.lower_bound = switch (raw) {
                        .integer => |number| if (number >= std.math.minInt(i32) and number <= std.math.maxInt(i32)) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= @as(f64, @floatFromInt(std.math.minInt(i32))) and number <= @as(f64, @floatFromInt(std.math.maxInt(i32)))) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "upperBound")) {
                    options.upper_bound = switch (raw) {
                        .integer => |number| if (number >= std.math.minInt(i32) and number <= std.math.maxInt(i32)) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= @as(f64, @floatFromInt(std.math.minInt(i32))) and number <= @as(f64, @floatFromInt(std.math.maxInt(i32)))) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "length")) {
                    options.length = switch (raw) {
                        .integer => |number| if (number >= std.math.minInt(i32) and number <= std.math.maxInt(i32)) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= @as(f64, @floatFromInt(std.math.minInt(i32))) and number <= @as(f64, @floatFromInt(std.math.maxInt(i32)))) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "barsForward")) {
                    options.bars_forward = switch (raw) {
                        .integer => |number| if (number >= std.math.minInt(i32) and number <= std.math.maxInt(i32)) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= @as(f64, @floatFromInt(std.math.minInt(i32))) and number <= @as(f64, @floatFromInt(std.math.maxInt(i32)))) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "predictorMode")) {
                    options.predictor_mode = switch (raw) {
                        .string => |text| gp_mod.Mode.fromStr(text) orelse return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "barComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 8) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 8) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.bar_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "quoteComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 7) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 7) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.quote_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "tradeComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 1) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 1) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.trade_component = @enumFromInt(comp_code);
                } else {
                    return FactoryError.InvalidParams;
                }
            }
            const instance = gp_mod.GriffithsPredictor.init(options) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(gp_mod.GriffithsPredictor, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(gp_mod.GriffithsPredictor) };
        },

        .band_pass_indicator => blk: {
            var options = bpi_mod.defaultParams();
            for (obj.keys(), obj.values()) |key, raw| {
                if (std.mem.eql(u8, key, "period")) {
                    options.period = switch (raw) {
                        .float => |number| if (std.math.isFinite(number)) number else return FactoryError.InvalidParams,
                        .integer => |number| @floatFromInt(number),
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "bandwidth")) {
                    options.bandwidth = switch (raw) {
                        .float => |number| if (std.math.isFinite(number)) number else return FactoryError.InvalidParams,
                        .integer => |number| @floatFromInt(number),
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "barComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 8) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 8) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.bar_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "quoteComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 7) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 7) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.quote_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "tradeComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 1) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 1) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.trade_component = @enumFromInt(comp_code);
                } else {
                    return FactoryError.InvalidParams;
                }
            }
            const instance = bpi_mod.BandPassIndicator.init(options) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(bpi_mod.BandPassIndicator, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(bpi_mod.BandPassIndicator) };
        },

        .decycler => blk: {
            var options = dccl_mod.defaultParams();
            for (obj.keys(), obj.values()) |key, raw| {
                if (std.mem.eql(u8, key, "cutoff")) {
                    options.cutoff = switch (raw) {
                        .float => |number| if (std.math.isFinite(number)) number else return FactoryError.InvalidParams,
                        .integer => |number| @floatFromInt(number),
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "barComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 8) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 8) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.bar_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "quoteComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 7) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 7) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.quote_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "tradeComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 1) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 1) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.trade_component = @enumFromInt(comp_code);
                } else {
                    return FactoryError.InvalidParams;
                }
            }
            const instance = dccl_mod.Decycler.init(options) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(dccl_mod.Decycler, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(dccl_mod.Decycler) };
        },

        .decycler_oscillator => blk: {
            var options = dcclosc_mod.defaultParams();
            for (obj.keys(), obj.values()) |key, raw| {
                if (std.mem.eql(u8, key, "highpassPeriod1")) {
                    options.highpass_period1 = switch (raw) {
                        .float => |number| if (std.math.isFinite(number)) number else return FactoryError.InvalidParams,
                        .integer => |number| @floatFromInt(number),
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "highpassPeriod2")) {
                    options.highpass_period2 = switch (raw) {
                        .float => |number| if (std.math.isFinite(number)) number else return FactoryError.InvalidParams,
                        .integer => |number| @floatFromInt(number),
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "barComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 8) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 8) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.bar_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "quoteComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 7) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 7) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.quote_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "tradeComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 1) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 1) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.trade_component = @enumFromInt(comp_code);
                } else {
                    return FactoryError.InvalidParams;
                }
            }
            const instance = dcclosc_mod.DecyclerOscillator.init(options) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(dcclosc_mod.DecyclerOscillator, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(dcclosc_mod.DecyclerOscillator) };
        },

        .hurst_coefficient => blk: {
            var options = hurst_mod.HurstCoefficientParams{};
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = entry.key_ptr.*;
                const raw = entry.value_ptr.*;
                if (std.mem.eql(u8, key, "length")) {
                    options.length = switch (raw) {
                        .integer => |number| std.math.cast(i32, number) orelse return FactoryError.IndicatorInitFailed,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "smoothingPeriod")) {
                    options.smoothing_period = switch (raw) {
                        .float => |number| number,
                        .integer => |number| @floatFromInt(number),
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "barComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 8) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 8) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.bar_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "quoteComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 7) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 7) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.quote_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "tradeComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 1) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 1) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.trade_component = @enumFromInt(comp_code);
                } else {
                    return FactoryError.InvalidParams;
                }
            }
            var instance = hurst_mod.HurstCoefficient.init(allocator, options) catch |err| switch (err) {
                error.OutOfMemory => return FactoryError.OutOfMemory,
                else => return FactoryError.IndicatorInitFailed,
            };
            errdefer instance.deinit();
            const ptr = heapAlloc(hurst_mod.HurstCoefficient, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(hurst_mod.HurstCoefficient) };
        },

        .empirical_mode_decomposition => blk: {
            var options = emd_mod.EmpiricalModeDecompositionParams{};
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = entry.key_ptr.*;
                const raw = entry.value_ptr.*;
                if (std.mem.eql(u8, key, "period")) {
                    options.period = switch (raw) {
                        .integer => |number| std.math.cast(i32, number) orelse return FactoryError.IndicatorInitFailed,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "delta")) {
                    options.delta = switch (raw) {
                        .float => |number| number,
                        .integer => |number| @floatFromInt(number),
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "fraction")) {
                    options.fraction = switch (raw) {
                        .float => |number| number,
                        .integer => |number| @floatFromInt(number),
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "barComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 8) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 8) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.bar_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "quoteComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 7) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 7) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.quote_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "tradeComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 1) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 1) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.trade_component = @enumFromInt(comp_code);
                } else {
                    return FactoryError.InvalidParams;
                }
            }
            var instance = emd_mod.EmpiricalModeDecomposition.init(allocator, options) catch |err| switch (err) {
                error.OutOfMemory => return FactoryError.OutOfMemory,
                else => return FactoryError.IndicatorInitFailed,
            };
            errdefer instance.deinit();
            const ptr = heapAlloc(emd_mod.EmpiricalModeDecomposition, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(emd_mod.EmpiricalModeDecomposition) };
        },

        .deviation_scaled_moving_average => blk: {
            var options = dsma_mod.DeviationScaledMovingAverageParams{};
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = entry.key_ptr.*;
                const raw = entry.value_ptr.*;
                if (std.mem.eql(u8, key, "period")) {
                    options.period = switch (raw) {
                        .integer => |number| std.math.cast(i32, number) orelse return FactoryError.IndicatorInitFailed,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "barComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 8) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 8) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.bar_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "quoteComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 7) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 7) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.quote_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "tradeComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 1) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 1) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.trade_component = @enumFromInt(comp_code);
                } else {
                    return FactoryError.InvalidParams;
                }
            }
            var instance = dsma_mod.DeviationScaledMovingAverage.init(allocator, options) catch |err| switch (err) {
                error.OutOfMemory => return FactoryError.OutOfMemory,
                else => return FactoryError.IndicatorInitFailed,
            };
            errdefer instance.deinit();
            const ptr = heapAlloc(dsma_mod.DeviationScaledMovingAverage, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(dsma_mod.DeviationScaledMovingAverage) };
        },

        .deviation_scaled_oscillator => blk: {
            var options = dsosc_mod.DeviationScaledOscillatorParams{};
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = entry.key_ptr.*;
                const raw = entry.value_ptr.*;
                if (std.mem.eql(u8, key, "period")) {
                    options.period = switch (raw) {
                        .integer => |number| std.math.cast(i32, number) orelse return FactoryError.IndicatorInitFailed,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "barComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 8) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 8) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.bar_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "quoteComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 7) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 7) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.quote_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "tradeComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 1) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 1) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.trade_component = @enumFromInt(comp_code);
                } else {
                    return FactoryError.InvalidParams;
                }
            }
            var instance = dsosc_mod.DeviationScaledOscillator.init(allocator, options) catch |err| switch (err) {
                error.OutOfMemory => return FactoryError.OutOfMemory,
                else => return FactoryError.IndicatorInitFailed,
            };
            errdefer instance.deinit();
            const ptr = heapAlloc(dsosc_mod.DeviationScaledOscillator, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(dsosc_mod.DeviationScaledOscillator) };
        },

        .ultimate_smoother => blk: {
            var options = ulsm_mod.defaultParams();
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = entry.key_ptr.*;
                const raw = entry.value_ptr.*;
                if (std.mem.eql(u8, key, "period")) {
                    options.period = switch (raw) {
                        .float => |number| if (std.math.isFinite(number)) number else return FactoryError.InvalidParams,
                        .integer => |number| @floatFromInt(number),
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "barComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 8) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 8) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.bar_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "quoteComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 7) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 7) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.quote_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "tradeComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 1) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 1) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.trade_component = @enumFromInt(comp_code);
                } else {
                    return FactoryError.InvalidParams;
                }
            }
            const instance = ulsm_mod.UltimateSmoother.init(options) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(ulsm_mod.UltimateSmoother, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(ulsm_mod.UltimateSmoother) };
        },

        .ultimate_oscillator_ehlers => blk: {
            var options = ehlers_ulosc_mod.defaultParams();
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = entry.key_ptr.*;
                const raw = entry.value_ptr.*;
                if (std.mem.eql(u8, key, "bandEdge")) {
                    options.band_edge = switch (raw) {
                        .float => |number| if (std.math.isFinite(number)) number else return FactoryError.InvalidParams,
                        .integer => |number| @floatFromInt(number),
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "bandwidth")) {
                    options.bandwidth = switch (raw) {
                        .float => |number| if (std.math.isFinite(number)) number else return FactoryError.InvalidParams,
                        .integer => |number| @floatFromInt(number),
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "barComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 8) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 8) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.bar_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "quoteComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 7) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 7) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.quote_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "tradeComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 1) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 1) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.trade_component = @enumFromInt(comp_code);
                } else {
                    return FactoryError.InvalidParams;
                }
            }
            const instance = ehlers_ulosc_mod.UltimateOscillator.init(options) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(ehlers_ulosc_mod.UltimateOscillator, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(ehlers_ulosc_mod.UltimateOscillator) };
        },

        .ultimate_bands => blk: {
            var options = ulb_mod.defaultParams();
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = entry.key_ptr.*;
                const raw = entry.value_ptr.*;
                if (std.mem.eql(u8, key, "length")) {
                    options.length = switch (raw) {
                        .integer => |number| std.math.cast(i32, number) orelse return FactoryError.IndicatorInitFailed,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "numStandardDeviations")) {
                    options.num_standard_deviations = switch (raw) {
                        .float => |number| if (std.math.isFinite(number)) number else return FactoryError.InvalidParams,
                        .integer => |number| @floatFromInt(number),
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "barComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 8) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 8) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.bar_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "quoteComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 7) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 7) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.quote_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "tradeComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 1) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 1) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.trade_component = @enumFromInt(comp_code);
                } else {
                    return FactoryError.InvalidParams;
                }
            }
            var instance = ulb_mod.UltimateBands.init(allocator, options) catch |err| switch (err) {
                error.OutOfMemory => return FactoryError.OutOfMemory,
                else => return FactoryError.IndicatorInitFailed,
            };
            errdefer instance.deinit();
            const ptr = heapAlloc(ulb_mod.UltimateBands, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(ulb_mod.UltimateBands) };
        },

        .ultimate_channel => blk: {
            var options = ulch_mod.defaultParams();
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = entry.key_ptr.*;
                const raw = entry.value_ptr.*;
                if (std.mem.eql(u8, key, "length")) {
                    options.length = switch (raw) {
                        .float => |number| if (std.math.isFinite(number)) number else return FactoryError.InvalidParams,
                        .integer => |number| @floatFromInt(number),
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "strLength")) {
                    options.str_length = switch (raw) {
                        .float => |number| if (std.math.isFinite(number)) number else return FactoryError.InvalidParams,
                        .integer => |number| @floatFromInt(number),
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "numStrs")) {
                    options.num_strs = switch (raw) {
                        .float => |number| if (std.math.isFinite(number)) number else return FactoryError.InvalidParams,
                        .integer => |number| @floatFromInt(number),
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "barComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 8) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 8) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.bar_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "quoteComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 7) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 7) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.quote_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "tradeComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 1) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 1) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.trade_component = @enumFromInt(comp_code);
                } else {
                    return FactoryError.InvalidParams;
                }
            }
            const instance = ulch_mod.UltimateChannel.init(options) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(ulch_mod.UltimateChannel, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(ulch_mod.UltimateChannel) };
        },

        .ultimate_strength_index => blk: {
            var options = ulsi_mod.defaultParams();
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = entry.key_ptr.*;
                const raw = entry.value_ptr.*;
                if (std.mem.eql(u8, key, "length")) {
                    options.length = switch (raw) {
                        .float => |number| if (std.math.isFinite(number)) number else return FactoryError.InvalidParams,
                        .integer => |number| @floatFromInt(number),
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "barComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 8) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 8) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.bar_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "quoteComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 7) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 7) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.quote_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "tradeComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 1) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 1) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.trade_component = @enumFromInt(comp_code);
                } else {
                    return FactoryError.InvalidParams;
                }
            }
            const instance = ulsi_mod.UltimateStrengthIndex.init(options) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(ulsi_mod.UltimateStrengthIndex, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(ulsi_mod.UltimateStrengthIndex) };
        },

        .universal_oscillator => blk: {
            var options = unosc_mod.defaultParams();
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = entry.key_ptr.*;
                const raw = entry.value_ptr.*;
                if (std.mem.eql(u8, key, "bandEdge")) {
                    options.band_edge = switch (raw) {
                        .float => |number| if (std.math.isFinite(number)) number else return FactoryError.InvalidParams,
                        .integer => |number| @floatFromInt(number),
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "barComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 8) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 8) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.bar_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "quoteComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 7) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 7) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.quote_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "tradeComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 1) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 1) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.trade_component = @enumFromInt(comp_code);
                } else {
                    return FactoryError.InvalidParams;
                }
            }
            const instance = unosc_mod.UniversalOscillator.init(options) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(unosc_mod.UniversalOscillator, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(unosc_mod.UniversalOscillator) };
        },

        .synthetic_oscillator => blk: {
            var options = syosc_mod.defaultParams();
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = entry.key_ptr.*;
                const raw = entry.value_ptr.*;
                if (std.mem.eql(u8, key, "lowerBound")) {
                    options.lower_bound = switch (raw) {
                        .float => |number| if (std.math.isFinite(number)) number else return FactoryError.InvalidParams,
                        .integer => |number| @floatFromInt(number),
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "upperBound")) {
                    options.upper_bound = switch (raw) {
                        .float => |number| if (std.math.isFinite(number)) number else return FactoryError.InvalidParams,
                        .integer => |number| @floatFromInt(number),
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "length")) {
                    options.length = switch (raw) {
                        .integer => |number| if (number >= 1) @intCast(number) else return FactoryError.IndicatorInitFailed,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "barComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 8) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 8) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.bar_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "quoteComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 7) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 7) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.quote_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "tradeComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 1) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 1) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.trade_component = @enumFromInt(comp_code);
                } else {
                    return FactoryError.InvalidParams;
                }
            }
            const instance = syosc_mod.SyntheticOscillator.init(options) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(syosc_mod.SyntheticOscillator, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(syosc_mod.SyntheticOscillator) };
        },

        .elegant_oscillator => blk: {
            var options = elosc_mod.defaultParams();
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = entry.key_ptr.*;
                const raw = entry.value_ptr.*;
                if (std.mem.eql(u8, key, "bandEdge")) {
                    options.band_edge = switch (raw) {
                        .float => |number| if (std.math.isFinite(number)) number else return FactoryError.InvalidParams,
                        .integer => |number| @floatFromInt(number),
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "barComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 8) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 8) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.bar_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "quoteComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 7) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 7) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.quote_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "tradeComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 1) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 1) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.trade_component = @enumFromInt(comp_code);
                } else {
                    return FactoryError.InvalidParams;
                }
            }
            const instance = elosc_mod.ElegantOscillator.init(options) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(elosc_mod.ElegantOscillator, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(elosc_mod.ElegantOscillator) };
        },

        .cybernetic_oscillator => blk: {
            var options = cyosc_mod.defaultParams();
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = entry.key_ptr.*;
                const raw = entry.value_ptr.*;
                if (std.mem.eql(u8, key, "highpassLength")) {
                    options.highpass_length = switch (raw) {
                        .float => |number| if (std.math.isFinite(number)) number else return FactoryError.InvalidParams,
                        .integer => |number| @floatFromInt(number),
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "lowpassLength")) {
                    options.lowpass_length = switch (raw) {
                        .float => |number| if (std.math.isFinite(number)) number else return FactoryError.InvalidParams,
                        .integer => |number| @floatFromInt(number),
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "barComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 8) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 8) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.bar_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "quoteComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 7) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 7) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.quote_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "tradeComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 1) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 1) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.trade_component = @enumFromInt(comp_code);
                } else {
                    return FactoryError.InvalidParams;
                }
            }
            const instance = cyosc_mod.CyberneticOscillator.init(options) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(cyosc_mod.CyberneticOscillator, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(cyosc_mod.CyberneticOscillator) };
        },

        .reflex => blk: {
            var options = refl_mod.defaultParams();
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = entry.key_ptr.*;
                const raw = entry.value_ptr.*;
                if (std.mem.eql(u8, key, "length")) {
                    options.length = switch (raw) {
                        .integer => |number| std.math.cast(i32, number) orelse return FactoryError.IndicatorInitFailed,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "barComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 8) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 8) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.bar_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "quoteComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 7) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 7) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.quote_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "tradeComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 1) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 1) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.trade_component = @enumFromInt(comp_code);
                } else {
                    return FactoryError.InvalidParams;
                }
            }
            var instance = refl_mod.Reflex.init(allocator, options) catch |err| switch (err) {
                error.OutOfMemory => return FactoryError.OutOfMemory,
                else => return FactoryError.IndicatorInitFailed,
            };
            errdefer instance.deinit();
            const ptr = heapAlloc(refl_mod.Reflex, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(refl_mod.Reflex) };
        },

        .trendflex => blk: {
            var options = trfl_mod.defaultParams();
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = entry.key_ptr.*;
                const raw = entry.value_ptr.*;
                if (std.mem.eql(u8, key, "length")) {
                    options.length = switch (raw) {
                        .integer => |number| std.math.cast(i32, number) orelse return FactoryError.IndicatorInitFailed,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "barComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 8) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 8) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.bar_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "quoteComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 7) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 7) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.quote_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "tradeComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 1) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 1) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.trade_component = @enumFromInt(comp_code);
                } else {
                    return FactoryError.InvalidParams;
                }
            }
            var instance = trfl_mod.Trendflex.init(allocator, options) catch |err| switch (err) {
                error.OutOfMemory => return FactoryError.OutOfMemory,
                else => return FactoryError.IndicatorInitFailed,
            };
            errdefer instance.deinit();
            const ptr = heapAlloc(trfl_mod.Trendflex, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(trfl_mod.Trendflex) };
        },

        .projected_moving_average => blk: {
            var options = pma_mod.defaultParams();
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = entry.key_ptr.*;
                const raw = entry.value_ptr.*;
                if (std.mem.eql(u8, key, "length")) {
                    options.length = switch (raw) {
                        .integer => |number| std.math.cast(i32, number) orelse return FactoryError.IndicatorInitFailed,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "barComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 8) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 8) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.bar_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "quoteComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 7) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 7) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.quote_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "tradeComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 1) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 1) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.trade_component = @enumFromInt(comp_code);
                } else {
                    return FactoryError.InvalidParams;
                }
            }
            var instance = pma_mod.ProjectedMovingAverage.init(allocator, options) catch |err| switch (err) {
                error.OutOfMemory => return FactoryError.OutOfMemory,
                else => return FactoryError.IndicatorInitFailed,
            };
            errdefer instance.deinit();
            const ptr = heapAlloc(pma_mod.ProjectedMovingAverage, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(pma_mod.ProjectedMovingAverage) };
        },

        .laguerre_filter => blk: {
            var options = lgfil_mod.defaultParams();
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = entry.key_ptr.*;
                const raw = entry.value_ptr.*;
                if (std.mem.eql(u8, key, "length")) {
                    options.length = switch (raw) {
                        .float => |number| if (std.math.isFinite(number)) number else return FactoryError.InvalidParams,
                        .integer => |number| @floatFromInt(number),
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "gamma")) {
                    options.gamma = switch (raw) {
                        .float => |number| if (std.math.isFinite(number)) number else return FactoryError.InvalidParams,
                        .integer => |number| @floatFromInt(number),
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "barComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 8) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 8) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.bar_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "quoteComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 7) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 7) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.quote_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "tradeComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 1) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 1) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.trade_component = @enumFromInt(comp_code);
                } else {
                    return FactoryError.InvalidParams;
                }
            }
            const instance = lgfil_mod.LaguerreFilter.init(options) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(lgfil_mod.LaguerreFilter, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(lgfil_mod.LaguerreFilter) };
        },

        .laguerre_oscillator => blk: {
            var options = lgosc_mod.defaultParams();
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = entry.key_ptr.*;
                const raw = entry.value_ptr.*;
                if (std.mem.eql(u8, key, "length")) {
                    options.length = switch (raw) {
                        .float => |number| if (std.math.isFinite(number)) number else return FactoryError.InvalidParams,
                        .integer => |number| @floatFromInt(number),
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "gamma")) {
                    options.gamma = switch (raw) {
                        .float => |number| if (std.math.isFinite(number)) number else return FactoryError.InvalidParams,
                        .integer => |number| @floatFromInt(number),
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "barComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 8) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 8) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.bar_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "quoteComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 7) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 7) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.quote_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "tradeComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 1) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 1) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.trade_component = @enumFromInt(comp_code);
                } else {
                    return FactoryError.InvalidParams;
                }
            }
            const instance = lgosc_mod.LaguerreOscillator.init(options) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(lgosc_mod.LaguerreOscillator, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(lgosc_mod.LaguerreOscillator) };
        },

        .moving_average_difference => blk: {
            var options = mad_mod.defaultParams();
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = entry.key_ptr.*;
                const raw = entry.value_ptr.*;
                if (std.mem.eql(u8, key, "shortLength")) {
                    options.short_length = switch (raw) {
                        .integer => |number| if (number >= std.math.minInt(i32) and number <= std.math.maxInt(i32)) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= std.math.minInt(i32) and number <= std.math.maxInt(i32)) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "longLength")) {
                    options.long_length = switch (raw) {
                        .integer => |number| if (number >= std.math.minInt(i32) and number <= std.math.maxInt(i32)) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= std.math.minInt(i32) and number <= std.math.maxInt(i32)) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "barComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 8) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 8) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.bar_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "quoteComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 7) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 7) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.quote_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "tradeComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 1) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 1) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.trade_component = @enumFromInt(comp_code);
                } else {
                    return FactoryError.InvalidParams;
                }
            }
            var instance = mad_mod.MovingAverageDifference.init(allocator, options) catch |err| switch (err) {
                error.OutOfMemory => return FactoryError.OutOfMemory,
                else => return FactoryError.IndicatorInitFailed,
            };
            errdefer instance.deinit();
            const ptr = heapAlloc(mad_mod.MovingAverageDifference, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(mad_mod.MovingAverageDifference) };
        },

        .moving_average_difference_hann => blk: {
            var options = madh_mod.defaultParams();
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = entry.key_ptr.*;
                const raw = entry.value_ptr.*;
                if (std.mem.eql(u8, key, "shortLength")) {
                    options.short_length = switch (raw) {
                        .integer => |number| if (number >= std.math.minInt(i32) and number <= std.math.maxInt(i32)) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= std.math.minInt(i32) and number <= std.math.maxInt(i32)) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "dominantCycle")) {
                    options.dominant_cycle = switch (raw) {
                        .float => |number| if (std.math.isFinite(number)) number else return FactoryError.InvalidParams,
                        .integer => |number| @floatFromInt(number),
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "barComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 8) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 8) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.bar_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "quoteComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 7) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 7) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.quote_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "tradeComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 1) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 1) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.trade_component = @enumFromInt(comp_code);
                } else {
                    return FactoryError.InvalidParams;
                }
            }
            var instance = madh_mod.MovingAverageDifferenceHann.init(allocator, options) catch |err| switch (err) {
                error.OutOfMemory => return FactoryError.OutOfMemory,
                else => return FactoryError.IndicatorInitFailed,
            };
            errdefer instance.deinit();
            const ptr = heapAlloc(madh_mod.MovingAverageDifferenceHann, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(madh_mod.MovingAverageDifferenceHann) };
        },

        .auto_correlation_reversals => blk: {
            var options = acr_mod.defaultParams();
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = entry.key_ptr.*;
                const raw = entry.value_ptr.*;
                if (std.mem.eql(u8, key, "minLag")) {
                    options.min_lag = switch (raw) {
                        .integer => |number| if (number >= std.math.minInt(i32) and number <= std.math.maxInt(i32)) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= std.math.minInt(i32) and number <= std.math.maxInt(i32)) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "maxLag")) {
                    options.max_lag = switch (raw) {
                        .integer => |number| if (number >= std.math.minInt(i32) and number <= std.math.maxInt(i32)) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= std.math.minInt(i32) and number <= std.math.maxInt(i32)) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "averagingLength")) {
                    options.averaging_length = switch (raw) {
                        .integer => |number| if (number >= std.math.minInt(i32) and number <= std.math.maxInt(i32)) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= std.math.minInt(i32) and number <= std.math.maxInt(i32)) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "highpassPeriod")) {
                    options.highpass_period = switch (raw) {
                        .float => |number| if (std.math.isFinite(number)) number else return FactoryError.InvalidParams,
                        .integer => |number| @floatFromInt(number),
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "smoothingPeriod")) {
                    options.smoothing_period = switch (raw) {
                        .float => |number| if (std.math.isFinite(number)) number else return FactoryError.InvalidParams,
                        .integer => |number| @floatFromInt(number),
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "signChangeThreshold")) {
                    options.sign_change_threshold = switch (raw) {
                        .integer => |number| if (number >= std.math.minInt(i32) and number <= std.math.maxInt(i32)) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= std.math.minInt(i32) and number <= std.math.maxInt(i32)) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "source")) {
                    options.source = switch (raw) {
                        .string => |text| acr_mod.Source.fromStr(text) orelse return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "barComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 8) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 8) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.bar_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "quoteComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 7) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 7) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.quote_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "tradeComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 1) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 1) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.trade_component = @enumFromInt(comp_code);
                } else {
                    return FactoryError.InvalidParams;
                }
            }
            var instance = acr_mod.AutoCorrelationReversals.init(allocator, options) catch |err| switch (err) {
                error.OutOfMemory => return FactoryError.OutOfMemory,
                else => return FactoryError.IndicatorInitFailed,
            };
            errdefer instance.deinit();
            const ptr = heapAlloc(acr_mod.AutoCorrelationReversals, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(acr_mod.AutoCorrelationReversals) };
        },

        .correlation_angle => blk: {
            var options = cora_mod.defaultParams();
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = entry.key_ptr.*;
                const raw = entry.value_ptr.*;
                if (std.mem.eql(u8, key, "period")) {
                    options.period = switch (raw) {
                        .integer => |number| if (number >= std.math.minInt(i32) and number <= std.math.maxInt(i32)) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= std.math.minInt(i32) and number <= std.math.maxInt(i32)) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "inputPeriod")) {
                    options.input_period = switch (raw) {
                        .float => |number| if (std.math.isFinite(number)) number else return FactoryError.InvalidParams,
                        .integer => |number| @floatFromInt(number),
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "barComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 8) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 8) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.bar_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "quoteComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 7) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 7) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.quote_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "tradeComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 1) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 1) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.trade_component = @enumFromInt(comp_code);
                } else {
                    return FactoryError.InvalidParams;
                }
            }
            var instance = cora_mod.CorrelationAngle.init(allocator, options) catch |err| switch (err) {
                error.OutOfMemory => return FactoryError.OutOfMemory,
                else => return FactoryError.IndicatorInitFailed,
            };
            errdefer instance.deinit();
            const ptr = heapAlloc(cora_mod.CorrelationAngle, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(cora_mod.CorrelationAngle) };
        },

        .correlation_trend => blk: {
            var options = cort_mod.defaultParams();
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = entry.key_ptr.*;
                const raw = entry.value_ptr.*;
                if (std.mem.eql(u8, key, "length")) {
                    options.length = switch (raw) {
                        .integer => |number| if (number >= std.math.minInt(i32) and number <= std.math.maxInt(i32)) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= std.math.minInt(i32) and number <= std.math.maxInt(i32)) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "barComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 8) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 8) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.bar_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "quoteComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 7) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 7) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.quote_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "tradeComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 1) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 1) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.trade_component = @enumFromInt(comp_code);
                } else {
                    return FactoryError.InvalidParams;
                }
            }
            var instance = cort_mod.CorrelationTrend.init(allocator, options) catch |err| switch (err) {
                error.OutOfMemory => return FactoryError.OutOfMemory,
                else => return FactoryError.IndicatorInitFailed,
            };
            errdefer instance.deinit();
            const ptr = heapAlloc(cort_mod.CorrelationTrend, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(cort_mod.CorrelationTrend) };
        },

        .voss_predictive_filter => blk: {
            var options = voss_mod.defaultParams();
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = entry.key_ptr.*;
                const raw = entry.value_ptr.*;
                if (std.mem.eql(u8, key, "period")) {
                    options.period = switch (raw) {
                        .integer => |number| if (number >= std.math.minInt(i32) and number <= std.math.maxInt(i32)) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= std.math.minInt(i32) and number <= std.math.maxInt(i32)) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "predict")) {
                    options.predict = switch (raw) {
                        .integer => |number| if (number >= std.math.minInt(i32) and number <= std.math.maxInt(i32)) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= std.math.minInt(i32) and number <= std.math.maxInt(i32)) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "bandwidth")) {
                    options.bandwidth = switch (raw) {
                        .float => |number| if (std.math.isFinite(number)) number else return FactoryError.InvalidParams,
                        .integer => |number| @floatFromInt(number),
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "barComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 8) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 8) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.bar_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "quoteComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 7) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 7) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.quote_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "tradeComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 1) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 1) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.trade_component = @enumFromInt(comp_code);
                } else {
                    return FactoryError.InvalidParams;
                }
            }
            var instance = voss_mod.VossPredictiveFilter.init(allocator, options) catch |err| switch (err) {
                error.OutOfMemory => return FactoryError.OutOfMemory,
                else => return FactoryError.IndicatorInitFailed,
            };
            errdefer instance.deinit();
            const ptr = heapAlloc(voss_mod.VossPredictiveFilter, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(voss_mod.VossPredictiveFilter) };
        },

        .recursive_median_filter => blk: {
            var options = rmf_mod.defaultParams();
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = entry.key_ptr.*;
                const raw = entry.value_ptr.*;
                if (std.mem.eql(u8, key, "lowpassPeriod")) {
                    options.lowpass_period = switch (raw) {
                        .float => |number| if (std.math.isFinite(number)) number else return FactoryError.InvalidParams,
                        .integer => |number| @floatFromInt(number),
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "barComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 8) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 8) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.bar_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "quoteComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 7) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 7) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.quote_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "tradeComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 1) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 1) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.trade_component = @enumFromInt(comp_code);
                } else {
                    return FactoryError.InvalidParams;
                }
            }
            const instance = rmf_mod.RecursiveMedianFilter.init(options) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(rmf_mod.RecursiveMedianFilter, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(rmf_mod.RecursiveMedianFilter) };
        },

        .median_average_adaptive_filter => blk: {
            var options = maaf_mod.defaultParams();
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = entry.key_ptr.*;
                const raw = entry.value_ptr.*;
                if (std.mem.eql(u8, key, "threshold")) {
                    options.threshold = switch (raw) {
                        .float => |number| if (std.math.isFinite(number)) number else return FactoryError.InvalidParams,
                        .integer => |number| @floatFromInt(number),
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "barComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 8) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 8) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.bar_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "quoteComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 7) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 7) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.quote_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "tradeComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 1) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 1) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.trade_component = @enumFromInt(comp_code);
                } else {
                    return FactoryError.InvalidParams;
                }
            }
            const instance = maaf_mod.MedianAverageAdaptiveFilter.init(options) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(maaf_mod.MedianAverageAdaptiveFilter, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(maaf_mod.MedianAverageAdaptiveFilter) };
        },

        .auto_tune_filter => blk: {
            var options = autf_mod.defaultParams();
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = entry.key_ptr.*;
                const raw = entry.value_ptr.*;
                if (std.mem.eql(u8, key, "window")) {
                    options.window = switch (raw) {
                        .integer => |number| if (number >= std.math.minInt(i32) and number <= std.math.maxInt(i32)) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= std.math.minInt(i32) and number <= std.math.maxInt(i32)) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "bandwidth")) {
                    options.bandwidth = switch (raw) {
                        .float => |number| if (std.math.isFinite(number)) number else return FactoryError.InvalidParams,
                        .integer => |number| @floatFromInt(number),
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "barComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 8) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 8) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.bar_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "quoteComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 7) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 7) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.quote_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "tradeComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 1) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 1) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.trade_component = @enumFromInt(comp_code);
                } else {
                    return FactoryError.InvalidParams;
                }
            }
            var instance = autf_mod.AutoTuneFilter.init(allocator, options) catch |err| switch (err) {
                error.OutOfMemory => return FactoryError.OutOfMemory,
                else => return FactoryError.IndicatorInitFailed,
            };
            errdefer instance.deinit();
            const ptr = heapAlloc(autf_mod.AutoTuneFilter, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(autf_mod.AutoTuneFilter) };
        },

        .one_euro_filter => blk: {
            var options = oef_mod.defaultParams();
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = entry.key_ptr.*;
                const raw = entry.value_ptr.*;
                if (std.mem.eql(u8, key, "periodMin")) {
                    options.period_min = switch (raw) {
                        .float => |number| if (std.math.isFinite(number)) number else return FactoryError.InvalidParams,
                        .integer => |number| @floatFromInt(number),
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "beta")) {
                    options.beta = switch (raw) {
                        .float => |number| if (std.math.isFinite(number)) number else return FactoryError.InvalidParams,
                        .integer => |number| @floatFromInt(number),
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "barComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 8) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 8) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.bar_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "quoteComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 7) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 7) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.quote_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "tradeComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 1) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 1) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.trade_component = @enumFromInt(comp_code);
                } else {
                    return FactoryError.InvalidParams;
                }
            }
            const instance = oef_mod.OneEuroFilter.init(options) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(oef_mod.OneEuroFilter, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(oef_mod.OneEuroFilter) };
        },

        .super_passband_filter => blk: {
            var options = spbf_mod.defaultParams();
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = entry.key_ptr.*;
                const raw = entry.value_ptr.*;
                if (std.mem.eql(u8, key, "period1")) {
                    options.period1 = switch (raw) {
                        .float => |number| if (std.math.isFinite(number)) number else return FactoryError.InvalidParams,
                        .integer => |number| @floatFromInt(number),
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "period2")) {
                    options.period2 = switch (raw) {
                        .float => |number| if (std.math.isFinite(number)) number else return FactoryError.InvalidParams,
                        .integer => |number| @floatFromInt(number),
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "rmsWindow")) {
                    options.rms_window = switch (raw) {
                        .integer => |number| std.math.cast(i32, number) orelse return FactoryError.IndicatorInitFailed,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "barComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 8) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 8) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.bar_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "quoteComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 7) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 7) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.quote_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "tradeComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 1) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 1) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.trade_component = @enumFromInt(comp_code);
                } else {
                    return FactoryError.InvalidParams;
                }
            }
            var instance = spbf_mod.SuperPassbandFilter.init(allocator, options) catch |err| switch (err) {
                error.OutOfMemory => return FactoryError.OutOfMemory,
                else => return FactoryError.IndicatorInitFailed,
            };
            errdefer instance.deinit();
            const ptr = heapAlloc(spbf_mod.SuperPassbandFilter, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(spbf_mod.SuperPassbandFilter) };
        },

        .truncated_bandpass_filter => blk: {
            var options = tbpf_mod.defaultParams();
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = entry.key_ptr.*;
                const raw = entry.value_ptr.*;
                if (std.mem.eql(u8, key, "period")) {
                    options.period = switch (raw) {
                        .integer => |number| std.math.cast(i32, number) orelse return FactoryError.IndicatorInitFailed,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "bandwidth")) {
                    options.bandwidth = switch (raw) {
                        .float => |number| if (std.math.isFinite(number)) number else return FactoryError.InvalidParams,
                        .integer => |number| @floatFromInt(number),
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "length")) {
                    options.length = switch (raw) {
                        .integer => |number| std.math.cast(i32, number) orelse return FactoryError.IndicatorInitFailed,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "barComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 8) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 8) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.bar_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "quoteComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 7) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 7) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.quote_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "tradeComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 1) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 1) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.trade_component = @enumFromInt(comp_code);
                } else {
                    return FactoryError.InvalidParams;
                }
            }
            const instance = tbpf_mod.TruncatedBandpassFilter.init(options) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(tbpf_mod.TruncatedBandpassFilter, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(tbpf_mod.TruncatedBandpassFilter) };
        },

        .jack_and_jill => blk: {
            var options = jnj_mod.defaultParams();
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = entry.key_ptr.*;
                const raw = entry.value_ptr.*;
                if (std.mem.eql(u8, key, "period0")) {
                    options.period0 = switch (raw) {
                        .float => |number| if (std.math.isFinite(number)) number else return FactoryError.InvalidParams,
                        .integer => |number| @floatFromInt(number),
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "rmsLength")) {
                    options.rms_length = switch (raw) {
                        .integer => |number| std.math.cast(i32, number) orelse return FactoryError.IndicatorInitFailed,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "barComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 8) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 8) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.bar_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "quoteComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 7) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 7) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.quote_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "tradeComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 1) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 1) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.trade_component = @enumFromInt(comp_code);
                } else {
                    return FactoryError.InvalidParams;
                }
            }
            var instance = jnj_mod.JackAndJill.init(allocator, options) catch |err| switch (err) {
                error.OutOfMemory => return FactoryError.OutOfMemory,
                else => return FactoryError.IndicatorInitFailed,
            };
            errdefer instance.deinit();
            const ptr = heapAlloc(jnj_mod.JackAndJill, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(jnj_mod.JackAndJill) };
        },

        .quotient_transform => blk: {
            var options = quotr_mod.defaultParams();
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = entry.key_ptr.*;
                const raw = entry.value_ptr.*;
                if (std.mem.eql(u8, key, "lowpassPeriod")) {
                    options.lowpass_period = switch (raw) {
                        .float => |number| if (std.math.isFinite(number)) number else return FactoryError.InvalidParams,
                        .integer => |number| @floatFromInt(number),
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "k")) {
                    options.k = switch (raw) {
                        .float => |number| if (std.math.isFinite(number)) number else return FactoryError.InvalidParams,
                        .integer => |number| @floatFromInt(number),
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "barComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 8) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 8) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.bar_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "quoteComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 7) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 7) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.quote_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "tradeComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 1) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 1) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.trade_component = @enumFromInt(comp_code);
                } else {
                    return FactoryError.InvalidParams;
                }
            }
            const instance = quotr_mod.QuotientTransform.init(options) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(quotr_mod.QuotientTransform, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(quotr_mod.QuotientTransform) };
        },

        .fourier_series_analysis => blk: {
            var options = fsa_mod.defaultParams();
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = entry.key_ptr.*;
                const raw = entry.value_ptr.*;
                if (std.mem.eql(u8, key, "fundamental")) {
                    options.fundamental = switch (raw) {
                        .integer => |number| std.math.cast(usize, number) orelse return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "barComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 8) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 8) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.bar_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "quoteComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 7) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 7) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.quote_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "tradeComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 1) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 1) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.trade_component = @enumFromInt(comp_code);
                } else {
                    return FactoryError.InvalidParams;
                }
            }
            var instance = fsa_mod.FourierSeriesAnalysis.init(allocator, options) catch |err| switch (err) {
                error.OutOfMemory => return FactoryError.OutOfMemory,
                else => return FactoryError.IndicatorInitFailed,
            };
            errdefer instance.deinit();
            const ptr = heapAlloc(fsa_mod.FourierSeriesAnalysis, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(fsa_mod.FourierSeriesAnalysis) };
        },

        .am_detector => blk: {
            var options = amd_mod.defaultParams();
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = entry.key_ptr.*;
                const raw = entry.value_ptr.*;
                if (std.mem.eql(u8, key, "envelopeLength") or std.mem.eql(u8, key, "averageLength")) {
                    const length: usize = switch (raw) {
                        .integer => |number| if (number > 0) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and number >= 1.0 and @trunc(number) == number and number < @as(f64, @floatFromInt(std.math.maxInt(usize)))) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    if (std.mem.eql(u8, key, "envelopeLength")) options.envelope_length = length else options.average_length = length;
                } else if (std.mem.eql(u8, key, "inputMode")) {
                    options.input_mode = switch (raw) { .string => |value| value, else => return FactoryError.InvalidParams };
                } else return FactoryError.InvalidParams;
            }
            break :blk try createWithAllocParams(amd_mod.AmDetector, amd_mod.AmDetectorParams, allocator, obj, options);
        },
        .fm_demodulator => blk: {
            var options = fmd_mod.defaultParams();
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = entry.key_ptr.*;
                const raw = entry.value_ptr.*;
                if (std.mem.eql(u8, key, "period")) {
                    options.period = switch (raw) {
                        .integer => |number| if (number > 0) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and number >= 1.0 and @trunc(number) == number and number < @as(f64, @floatFromInt(std.math.maxInt(usize)))) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "inputMode")) {
                    options.input_mode = switch (raw) { .string => |value| value, else => return FactoryError.InvalidParams };
                } else return FactoryError.InvalidParams;
            }
            break :blk try createWithParams(fmd_mod.FmDemodulator, allocator, fmd_mod.FmDemodulator.init(options));
        },
        .reversion_index => blk: {
            var options = revi_mod.defaultParams();
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = entry.key_ptr.*;
                const raw = entry.value_ptr.*;
                if (std.mem.eql(u8, key, "length")) {
                    options.length = switch (raw) {
                        .integer => |number| if (number >= 1 and number <= std.math.maxInt(i32)) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 1.0 and number <= @as(f64, @floatFromInt(std.math.maxInt(i32)))) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "smoothPeriod")) {
                    options.smooth_period = switch (raw) {
                        .float => |number| if (std.math.isFinite(number)) number else return FactoryError.InvalidParams,
                        .integer => |number| @floatFromInt(number),
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "triggerPeriod")) {
                    options.trigger_period = switch (raw) {
                        .float => |number| if (std.math.isFinite(number)) number else return FactoryError.InvalidParams,
                        .integer => |number| @floatFromInt(number),
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "barComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 8) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 8) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.bar_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "quoteComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 7) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 7) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.quote_component = @enumFromInt(comp_code);
                } else if (std.mem.eql(u8, key, "tradeComponent")) {
                    const comp_code: u8 = switch (raw) {
                        .integer => |number| if (number >= 0 and number <= 1) @intCast(number) else return FactoryError.InvalidParams,
                        .float => |number| if (std.math.isFinite(number) and @trunc(number) == number and number >= 0 and number <= 1) @intFromFloat(number) else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                    options.trade_component = @enumFromInt(comp_code);
                } else {
                    return FactoryError.InvalidParams;
                }
            }
            var instance = revi_mod.ReversionIndex.init(allocator, options) catch |err| switch (err) {
                error.OutOfMemory => return FactoryError.OutOfMemory,
                else => return FactoryError.IndicatorInitFailed,
            };
            errdefer instance.deinit();
            const ptr = heapAlloc(revi_mod.ReversionIndex, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(revi_mod.ReversionIndex) };
        },
        .relative_vigor_index => blk: {
            var options = rvi_mod.defaultParams();
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = entry.key_ptr.*;
                const raw = entry.value_ptr.*;
                if (std.mem.eql(u8, key, "length")) {
                    options.length = switch (raw) {
                        .integer => |number| if (number > 0) std.math.cast(usize, number) orelse return FactoryError.InvalidParams else return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    };
                } else if (std.mem.eql(u8, key, "triggerMode")) {
                    options.trigger_mode = switch (raw) {
                        .string => |value| value,
                        else => return FactoryError.InvalidParams,
                    };
                } else return FactoryError.InvalidParams;
            }
            var instance = rvi_mod.RelativeVigorIndex.init(allocator, options) catch |err| switch (err) {
                error.OutOfMemory => return FactoryError.OutOfMemory,
                else => return FactoryError.InvalidParams,
            };
            errdefer instance.deinit();
            const ptr = heapAlloc(rvi_mod.RelativeVigorIndex, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(rvi_mod.RelativeVigorIndex) };
        },
        .continuation_index => blk: {
            var options = coni_mod.defaultParams();
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = entry.key_ptr.*;
                const raw = entry.value_ptr.*;
                if (std.mem.eql(u8, key, "gamma")) {
                    options.gamma = switch (raw) {
                        .integer => |number| @floatFromInt(number),
                        .float => |number| number,
                        else => return FactoryError.InvalidParams,
                    };
                    continue;
                }

                const number = switch (raw) {
                    .integer => |number| number,
                    else => return FactoryError.InvalidParams,
                };
                if (std.mem.eql(u8, key, "order")) {
                    options.order = std.math.cast(usize, number) orelse return FactoryError.InvalidParams;
                } else if (std.mem.eql(u8, key, "length")) {
                    options.length = std.math.cast(usize, number) orelse return FactoryError.InvalidParams;
                } else if (std.mem.eql(u8, key, "barComponent")) {
                    options.bar_component = std.enums.fromInt(bar_component.BarComponent, number) orelse return FactoryError.InvalidParams;
                } else if (std.mem.eql(u8, key, "quoteComponent")) {
                    options.quote_component = std.enums.fromInt(quote_component.QuoteComponent, number) orelse return FactoryError.InvalidParams;
                } else if (std.mem.eql(u8, key, "tradeComponent")) {
                    options.trade_component = std.enums.fromInt(trade_component.TradeComponent, number) orelse return FactoryError.InvalidParams;
                } else return FactoryError.InvalidParams;
            }
            var instance = coni_mod.ContinuationIndex.init(allocator, options) catch |err| switch (err) {
                error.OutOfMemory => return FactoryError.OutOfMemory,
                else => return FactoryError.InvalidParams,
            };
            errdefer instance.deinit();
            const ptr = heapAlloc(coni_mod.ContinuationIndex, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(coni_mod.ContinuationIndex) };
        },
        .even_better_sinewave => blk: {
            var options = ebs_mod.defaultParams();
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = entry.key_ptr.*;
                if (std.mem.eql(u8, key, "duration")) {
                    options.duration = getF64(obj, key, std.math.nan(f64));
                    continue;
                }
                if (std.mem.eql(u8, key, "smoothingPeriod")) {
                    options.smoothing_period = getF64(obj, key, std.math.nan(f64));
                    continue;
                }

                const number = switch (entry.value_ptr.*) {
                    .integer => |number| number,
                    else => return FactoryError.InvalidParams,
                };
                if (std.mem.eql(u8, key, "barComponent")) {
                    options.bar_component = std.enums.fromInt(bar_component.BarComponent, number) orelse return FactoryError.InvalidParams;
                } else if (std.mem.eql(u8, key, "quoteComponent")) {
                    options.quote_component = std.enums.fromInt(quote_component.QuoteComponent, number) orelse return FactoryError.InvalidParams;
                } else if (std.mem.eql(u8, key, "tradeComponent")) {
                    options.trade_component = std.enums.fromInt(trade_component.TradeComponent, number) orelse return FactoryError.InvalidParams;
                } else return FactoryError.InvalidParams;
            }
            const instance = ebs_mod.EvenBetterSinewave.init(options) catch return FactoryError.InvalidParams;
            break :blk createWithParams(ebs_mod.EvenBetterSinewave, allocator, instance);
        },
        .hilbert_transformer_indicator => blk: {
            var options = hti_mod.defaultParams();
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = entry.key_ptr.*;
                const value = entry.value_ptr.*;
                if (std.mem.eql(u8, key, "highpassPeriod")) {
                    options.highpass_period = getF64(obj, key, std.math.nan(f64));
                } else if (std.mem.eql(u8, key, "smoothingPeriod")) {
                    options.smoothing_period = getF64(obj, key, std.math.nan(f64));
                } else if (std.mem.eql(u8, key, "quadraturePeriod")) {
                    options.quadrature_period = getF64(obj, key, std.math.nan(f64));
                } else if (std.mem.eql(u8, key, "smoothImaginary")) {
                    options.smooth_imaginary = switch (value) {
                        .bool => |flag| flag,
                        else => return FactoryError.InvalidParams,
                    };
                } else {
                    const number = switch (value) {
                        .integer => |number| number,
                        else => return FactoryError.InvalidParams,
                    };
                    if (std.mem.eql(u8, key, "barComponent")) {
                        options.bar_component = std.enums.fromInt(bar_component.BarComponent, number) orelse return FactoryError.InvalidParams;
                    } else if (std.mem.eql(u8, key, "quoteComponent")) {
                        options.quote_component = std.enums.fromInt(quote_component.QuoteComponent, number) orelse return FactoryError.InvalidParams;
                    } else if (std.mem.eql(u8, key, "tradeComponent")) {
                        options.trade_component = std.enums.fromInt(trade_component.TradeComponent, number) orelse return FactoryError.InvalidParams;
                    } else return FactoryError.InvalidParams;
                }
            }
            const instance = hti_mod.HilbertTransformerIndicator.init(options) catch return FactoryError.InvalidParams;
            break :blk createWithParams(hti_mod.HilbertTransformerIndicator, allocator, instance);
        },
        .mesa_stochastic => blk: {
            var options = mesto_mod.defaultParams();
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = entry.key_ptr.*;
                if (std.mem.eql(u8, key, "shortestCyclePeriod")) {
                    options.shortest_cycle_period = getF64(obj, key, std.math.nan(f64));
                    continue;
                }
                if (std.mem.eql(u8, key, "longestCyclePeriod")) {
                    options.longest_cycle_period = getF64(obj, key, std.math.nan(f64));
                    continue;
                }

                const number = switch (entry.value_ptr.*) {
                    .integer => |number| number,
                    else => return FactoryError.InvalidParams,
                };
                if (std.mem.eql(u8, key, "length")) {
                    options.length = std.math.cast(usize, number) orelse return FactoryError.InvalidParams;
                } else if (std.mem.eql(u8, key, "barComponent")) {
                    options.bar_component = std.enums.fromInt(bar_component.BarComponent, number) orelse return FactoryError.InvalidParams;
                } else if (std.mem.eql(u8, key, "quoteComponent")) {
                    options.quote_component = std.enums.fromInt(quote_component.QuoteComponent, number) orelse return FactoryError.InvalidParams;
                } else if (std.mem.eql(u8, key, "tradeComponent")) {
                    options.trade_component = std.enums.fromInt(trade_component.TradeComponent, number) orelse return FactoryError.InvalidParams;
                } else return FactoryError.InvalidParams;
            }
            var instance = mesto_mod.MesaStochastic.init(allocator, options) catch |err| switch (err) {
                error.OutOfMemory => return FactoryError.OutOfMemory,
                else => return FactoryError.InvalidParams,
            };
            errdefer instance.deinit();
            const ptr = heapAlloc(mesto_mod.MesaStochastic, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(mesto_mod.MesaStochastic) };
        },
        .swiss_army_knife => blk: {
            const keys = std.StaticStringMap(enum { filter_type, n, period, delta, bar, quote, trade }).initComptime(.{
                .{ "filterType", .filter_type },
                .{ "n", .n },
                .{ "period", .period },
                .{ "delta", .delta },
                .{ "barComponent", .bar },
                .{ "quoteComponent", .quote },
                .{ "tradeComponent", .trade },
            });
            var options = sakn_mod.defaultParams();
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = entry.key_ptr.*;
                const value = entry.value_ptr.*;
                switch (keys.get(key) orelse return FactoryError.InvalidParams) {
                    .filter_type => options.filter_type = switch (value) {
                        .string => |mode| sakn_mod.SwissArmyKnifeFilterType.fromStr(mode) orelse return FactoryError.InvalidParams,
                        else => return FactoryError.InvalidParams,
                    },
                    .period => options.period = getF64(obj, key, std.math.nan(f64)),
                    .delta => options.delta = getF64(obj, key, std.math.nan(f64)),
                    .n, .bar, .quote, .trade => |kind| {
                        const number = switch (value) {
                            .integer => |number| number,
                            else => return FactoryError.InvalidParams,
                        };
                        switch (kind) {
                            .n => options.n = std.math.cast(usize, number) orelse return FactoryError.InvalidParams,
                            .bar => options.bar_component = std.enums.fromInt(bar_component.BarComponent, number) orelse return FactoryError.InvalidParams,
                            .quote => options.quote_component = std.enums.fromInt(quote_component.QuoteComponent, number) orelse return FactoryError.InvalidParams,
                            .trade => options.trade_component = std.enums.fromInt(trade_component.TradeComponent, number) orelse return FactoryError.InvalidParams,
                            else => unreachable,
                        }
                    },
                }
            }
            var instance = sakn_mod.SwissArmyKnife.init(allocator, options) catch |err| switch (err) {
                error.OutOfMemory => return FactoryError.OutOfMemory,
                else => return FactoryError.InvalidParams,
            };
            errdefer instance.deinit();
            const ptr = heapAlloc(sakn_mod.SwissArmyKnife, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(sakn_mod.SwissArmyKnife) };
        },
        .fisher_adaptive_relative_strength_index => blk: {
            const keys = std.StaticStringMap(enum { minimum, maximum, averaging, highpass, smoothing, bar, quote, trade }).initComptime(.{
                .{ "minPeriod", .minimum },
                .{ "maxPeriod", .maximum },
                .{ "averagingLength", .averaging },
                .{ "highpassPeriod", .highpass },
                .{ "smoothingPeriod", .smoothing },
                .{ "barComponent", .bar },
                .{ "quoteComponent", .quote },
                .{ "tradeComponent", .trade },
            });
            var options = farsi_mod.defaultParams();
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = entry.key_ptr.*;
                const kind = keys.get(key) orelse return FactoryError.InvalidParams;
                switch (kind) {
                    .highpass => options.highpass_period = getF64(obj, key, std.math.nan(f64)),
                    .smoothing => options.smoothing_period = getF64(obj, key, std.math.nan(f64)),
                    else => {
                        const number = switch (entry.value_ptr.*) {
                            .integer => |number| number,
                            else => return FactoryError.InvalidParams,
                        };
                        switch (kind) {
                            .minimum => options.min_period = std.math.cast(usize, number) orelse return FactoryError.InvalidParams,
                            .maximum => options.max_period = std.math.cast(usize, number) orelse return FactoryError.InvalidParams,
                            .averaging => options.averaging_length = std.math.cast(usize, number) orelse return FactoryError.InvalidParams,
                            .bar => options.bar_component = std.enums.fromInt(bar_component.BarComponent, number) orelse return FactoryError.InvalidParams,
                            .quote => options.quote_component = std.enums.fromInt(quote_component.QuoteComponent, number) orelse return FactoryError.InvalidParams,
                            .trade => options.trade_component = std.enums.fromInt(trade_component.TradeComponent, number) orelse return FactoryError.InvalidParams,
                            .highpass, .smoothing => unreachable,
                        }
                    },
                }
            }
            var instance = farsi_mod.FisherAdaptiveRelativeStrengthIndex.init(allocator, options) catch |err| switch (err) {
                error.OutOfMemory => return FactoryError.OutOfMemory,
                else => return FactoryError.InvalidParams,
            };
            errdefer instance.deinit();
            const ptr = heapAlloc(farsi_mod.FisherAdaptiveRelativeStrengthIndex, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(farsi_mod.FisherAdaptiveRelativeStrengthIndex) };
        },
        .fisher_deviation_scaled_oscillator => blk: {
            const fields = std.StaticStringMap(enum { period, bar, quote, trade }).initComptime(.{
                .{ "period", .period },
                .{ "barComponent", .bar },
                .{ "quoteComponent", .quote },
                .{ "tradeComponent", .trade },
            });
            var options = fdso_mod.defaultParams();
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const field = fields.get(entry.key_ptr.*) orelse return FactoryError.InvalidParams;
                const number: i64 = switch (entry.value_ptr.*) {
                    .integer => |integer| integer,
                    .float => |real| if (field != .period and real >= 0 and
                        real <= std.math.maxInt(u8) and @trunc(real) == real)
                        @intFromFloat(real)
                    else
                        return FactoryError.InvalidParams,
                    else => return FactoryError.InvalidParams,
                };
                switch (field) {
                    .period => options.period = std.math.cast(i32, number) orelse return FactoryError.IndicatorInitFailed,
                    .bar => options.bar_component = std.enums.fromInt(bar_component.BarComponent, number) orelse return FactoryError.InvalidParams,
                    .quote => options.quote_component = std.enums.fromInt(quote_component.QuoteComponent, number) orelse return FactoryError.InvalidParams,
                    .trade => options.trade_component = std.enums.fromInt(trade_component.TradeComponent, number) orelse return FactoryError.InvalidParams,
                }
            }
            var instance = fdso_mod.FisherDeviationScaledOscillator.init(allocator, options) catch |err| switch (err) {
                error.OutOfMemory => return FactoryError.OutOfMemory,
                else => return FactoryError.IndicatorInitFailed,
            };
            errdefer instance.deinit();
            const ptr = heapAlloc(fdso_mod.FisherDeviationScaledOscillator, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(fdso_mod.FisherDeviationScaledOscillator) };
        },

        .inverse_fisher_adaptive_stochastic => blk: {
            const keys = std.StaticStringMap(enum { minimum, maximum, averaging, highpass, smoothing, bar, quote, trade }).initComptime(.{
                .{ "minPeriod", .minimum },
                .{ "maxPeriod", .maximum },
                .{ "averagingLength", .averaging },
                .{ "highpassPeriod", .highpass },
                .{ "smoothingPeriod", .smoothing },
                .{ "barComponent", .bar },
                .{ "quoteComponent", .quote },
                .{ "tradeComponent", .trade },
            });
            var options = ifast_mod.defaultParams();
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = entry.key_ptr.*;
                const kind = keys.get(key) orelse return FactoryError.InvalidParams;
                switch (kind) {
                    .highpass => options.highpass_period = getF64(obj, key, std.math.nan(f64)),
                    .smoothing => options.smoothing_period = getF64(obj, key, std.math.nan(f64)),
                    else => {
                        const number = switch (entry.value_ptr.*) {
                            .integer => |number| number,
                            else => return FactoryError.InvalidParams,
                        };
                        switch (kind) {
                            .minimum => options.min_period = std.math.cast(usize, number) orelse return FactoryError.InvalidParams,
                            .maximum => options.max_period = std.math.cast(usize, number) orelse return FactoryError.InvalidParams,
                            .averaging => options.averaging_length = std.math.cast(usize, number) orelse return FactoryError.InvalidParams,
                            .bar => options.bar_component = std.enums.fromInt(bar_component.BarComponent, number) orelse return FactoryError.InvalidParams,
                            .quote => options.quote_component = std.enums.fromInt(quote_component.QuoteComponent, number) orelse return FactoryError.InvalidParams,
                            .trade => options.trade_component = std.enums.fromInt(trade_component.TradeComponent, number) orelse return FactoryError.InvalidParams,
                            .highpass, .smoothing => unreachable,
                        }
                    },
                }
            }
            var instance = ifast_mod.InverseFisherAdaptiveStochastic.init(allocator, options) catch |err| switch (err) {
                error.OutOfMemory => return FactoryError.OutOfMemory,
                else => return FactoryError.InvalidParams,
            };
            errdefer instance.deinit();
            const ptr = heapAlloc(ifast_mod.InverseFisherAdaptiveStochastic, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(ifast_mod.InverseFisherAdaptiveStochastic) };
        },

        .inverse_fisher_cyber_cycle => blk: {
            const keys = std.StaticStringMap(enum { alpha, bar, quote, trade }).initComptime(.{
                .{ "alpha", .alpha },
                .{ "barComponent", .bar },
                .{ "quoteComponent", .quote },
                .{ "tradeComponent", .trade },
            });
            var options: ifcc_mod.InverseFisherCyberCycleParams = .{};
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const kind = keys.get(entry.key_ptr.*) orelse return FactoryError.InvalidParams;
                if (kind == .alpha) {
                    options.alpha = getF64(obj, "alpha", std.math.nan(f64));
                    continue;
                }
                const number = switch (entry.value_ptr.*) {
                    .integer => |number| number,
                    else => return FactoryError.InvalidParams,
                };
                switch (kind) {
                    .bar => options.bar_component = std.enums.fromInt(bar_component.BarComponent, number) orelse return FactoryError.InvalidParams,
                    .quote => options.quote_component = std.enums.fromInt(quote_component.QuoteComponent, number) orelse return FactoryError.InvalidParams,
                    .trade => options.trade_component = std.enums.fromInt(trade_component.TradeComponent, number) orelse return FactoryError.InvalidParams,
                    .alpha => unreachable,
                }
            }
            const instance = ifcc_mod.InverseFisherCyberCycle.init(options) catch return FactoryError.InvalidParams;
            break :blk createWithParams(ifcc_mod.InverseFisherCyberCycle, allocator, instance);
        },

        .directional_movement_hann => blk: {
            var options = dmh_mod.defaultParams();
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                if (!std.mem.eql(u8, entry.key_ptr.*, "length")) return FactoryError.InvalidParams;
                options.length = switch (entry.value_ptr.*) {
                    .integer => |number| std.math.cast(usize, number) orelse return FactoryError.InvalidParams,
                    else => return FactoryError.InvalidParams,
                };
            }
            const T = dmh_mod.DirectionalMovementHann;
            var instance = T.init(allocator, options) catch |err| switch (err) {
                error.OutOfMemory => return FactoryError.OutOfMemory,
                else => return FactoryError.InvalidParams,
            };
            errdefer instance.deinit();
            const ptr = heapAlloc(T, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(T) };
        },
        .rsi_hann => blk: {
            const keys = std.StaticStringMap(enum { length, bar, quote, trade }).initComptime(.{
                .{ "length", .length },
                .{ "barComponent", .bar },
                .{ "quoteComponent", .quote },
                .{ "tradeComponent", .trade },
            });
            var options: rsih_mod.RsiHannParams = .{};
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = keys.get(entry.key_ptr.*) orelse return FactoryError.InvalidParams;
                const number = switch (entry.value_ptr.*) {
                    .integer => |number| number,
                    else => return FactoryError.InvalidParams,
                };
                switch (key) {
                    .length => options.length = std.math.cast(usize, number) orelse return FactoryError.InvalidParams,
                    .bar => options.bar_component = std.enums.fromInt(bar_component.BarComponent, number) orelse return FactoryError.InvalidParams,
                    .quote => options.quote_component = std.enums.fromInt(quote_component.QuoteComponent, number) orelse return FactoryError.InvalidParams,
                    .trade => options.trade_component = std.enums.fromInt(trade_component.TradeComponent, number) orelse return FactoryError.InvalidParams,
                }
            }
            const T = rsih_mod.RsiHann;
            var instance = T.init(allocator, options) catch |err| switch (err) {
                error.OutOfMemory => return FactoryError.OutOfMemory,
                else => return FactoryError.InvalidParams,
            };
            errdefer instance.deinit();
            const ptr = heapAlloc(T, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(T) };
        },
        .rsi_net => blk: {
            const keys = std.StaticStringMap(enum { rsi_length, net_length, bar, quote, trade }).initComptime(.{
                .{ "rsiLength", .rsi_length },
                .{ "netLength", .net_length },
                .{ "barComponent", .bar },
                .{ "quoteComponent", .quote },
                .{ "tradeComponent", .trade },
            });
            var options: rsin_mod.RsiNetParams = .{};
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = keys.get(entry.key_ptr.*) orelse return FactoryError.InvalidParams;
                const number = switch (entry.value_ptr.*) {
                    .integer => |number| number,
                    else => return FactoryError.InvalidParams,
                };
                switch (key) {
                    .rsi_length => options.rsi_length = std.math.cast(usize, number) orelse return FactoryError.InvalidParams,
                    .net_length => options.net_length = std.math.cast(usize, number) orelse return FactoryError.InvalidParams,
                    .bar => options.bar_component = std.enums.fromInt(bar_component.BarComponent, number) orelse return FactoryError.InvalidParams,
                    .quote => options.quote_component = std.enums.fromInt(quote_component.QuoteComponent, number) orelse return FactoryError.InvalidParams,
                    .trade => options.trade_component = std.enums.fromInt(trade_component.TradeComponent, number) orelse return FactoryError.InvalidParams,
                }
            }
            const T = rsin_mod.RsiNet;
            var instance = T.init(allocator, options) catch |err| switch (err) {
                error.OutOfMemory => return FactoryError.OutOfMemory,
                else => return FactoryError.InvalidParams,
            };
            errdefer instance.deinit();
            const ptr = heapAlloc(T, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(T) };
        },
        .rocket_rsi => blk: {
            const keys = std.StaticStringMap(enum { smooth_length, rsi_length, bar, quote, trade }).initComptime(.{
                .{ "smoothLength", .smooth_length },
                .{ "rsiLength", .rsi_length },
                .{ "barComponent", .bar },
                .{ "quoteComponent", .quote },
                .{ "tradeComponent", .trade },
            });
            var options: rorsi_mod.RocketRsiParams = .{};
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = keys.get(entry.key_ptr.*) orelse return FactoryError.InvalidParams;
                const value = entry.value_ptr.*;
                if (key == .smooth_length) {
                    options.smooth_length = switch (value) {
                        .integer => |number| @floatFromInt(number),
                        .float => |number| number,
                        else => return FactoryError.InvalidParams,
                    };
                    continue;
                }
                const number = switch (value) {
                    .integer => |number| number,
                    else => return FactoryError.InvalidParams,
                };
                switch (key) {
                    .smooth_length => unreachable,
                    .rsi_length => options.rsi_length = std.math.cast(usize, number) orelse return FactoryError.InvalidParams,
                    .bar => options.bar_component = std.enums.fromInt(bar_component.BarComponent, number) orelse return FactoryError.InvalidParams,
                    .quote => options.quote_component = std.enums.fromInt(quote_component.QuoteComponent, number) orelse return FactoryError.InvalidParams,
                    .trade => options.trade_component = std.enums.fromInt(trade_component.TradeComponent, number) orelse return FactoryError.InvalidParams,
                }
            }
            const T = rorsi_mod.RocketRsi;
            var instance = T.init(allocator, options) catch |err| switch (err) {
                error.OutOfMemory => return FactoryError.OutOfMemory,
                else => return FactoryError.InvalidParams,
            };
            errdefer instance.deinit();
            const ptr = heapAlloc(T, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(T) };
        },
        .my_rsi => blk: {
            const keys = std.StaticStringMap(enum { smooth_length, rsi_length, bar, quote, trade }).initComptime(.{
                .{ "smoothLength", .smooth_length },
                .{ "rsiLength", .rsi_length },
                .{ "barComponent", .bar },
                .{ "quoteComponent", .quote },
                .{ "tradeComponent", .trade },
            });
            var options: myrsi_mod.MyRsiParams = .{};
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = keys.get(entry.key_ptr.*) orelse return FactoryError.InvalidParams;
                const value = entry.value_ptr.*;
                if (key == .smooth_length) {
                    options.smooth_length = switch (value) {
                        .integer => |number| @floatFromInt(number),
                        .float => |number| number,
                        else => return FactoryError.InvalidParams,
                    };
                    continue;
                }
                const number = switch (value) {
                    .integer => |number| number,
                    else => return FactoryError.InvalidParams,
                };
                switch (key) {
                    .smooth_length => unreachable,
                    .rsi_length => options.rsi_length = std.math.cast(usize, number) orelse return FactoryError.InvalidParams,
                    .bar => options.bar_component = std.enums.fromInt(bar_component.BarComponent, number) orelse return FactoryError.InvalidParams,
                    .quote => options.quote_component = std.enums.fromInt(quote_component.QuoteComponent, number) orelse return FactoryError.InvalidParams,
                    .trade => options.trade_component = std.enums.fromInt(trade_component.TradeComponent, number) orelse return FactoryError.InvalidParams,
                }
            }
            const T = myrsi_mod.MyRsi;
            var instance = T.init(allocator, options) catch |err| switch (err) {
                error.OutOfMemory => return FactoryError.OutOfMemory,
                else => return FactoryError.InvalidParams,
            };
            errdefer instance.deinit();
            const ptr = heapAlloc(T, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(T) };
        },
        .modified_relative_strength_index => blk: {
            const keys = comptime keys: {
                @setEvalBranchQuota(5000);
                break :keys std.StaticStringMap(enum { length, highpass_period, smoothing_period, bar, quote, trade }).initComptime(.{
                    .{ "length", .length },
                    .{ "highpassPeriod", .highpass_period },
                    .{ "smoothingPeriod", .smoothing_period },
                    .{ "barComponent", .bar },
                    .{ "quoteComponent", .quote },
                    .{ "tradeComponent", .trade },
                });
            };
            var options: modrsi_mod.ModifiedRelativeStrengthIndexParams = .{};
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = keys.get(entry.key_ptr.*) orelse return FactoryError.InvalidParams;
                const value = entry.value_ptr.*;
                if (key == .highpass_period or key == .smoothing_period) {
                    const period: f64 = switch (value) {
                        .integer => |number| @floatFromInt(number),
                        .float => |number| number,
                        else => return FactoryError.InvalidParams,
                    };
                    if (key == .highpass_period) options.highpass_period = period else options.smoothing_period = period;
                    continue;
                }
                const number = switch (value) {
                    .integer => |number| number,
                    else => return FactoryError.InvalidParams,
                };
                switch (key) {
                    .highpass_period, .smoothing_period => unreachable,
                    .length => options.length = std.math.cast(usize, number) orelse return FactoryError.InvalidParams,
                    .bar => options.bar_component = std.enums.fromInt(bar_component.BarComponent, number) orelse return FactoryError.InvalidParams,
                    .quote => options.quote_component = std.enums.fromInt(quote_component.QuoteComponent, number) orelse return FactoryError.InvalidParams,
                    .trade => options.trade_component = std.enums.fromInt(trade_component.TradeComponent, number) orelse return FactoryError.InvalidParams,
                }
            }
            const T = modrsi_mod.ModifiedRelativeStrengthIndex;
            var instance = T.init(allocator, options) catch |err| switch (err) {
                error.OutOfMemory => return FactoryError.OutOfMemory,
                else => return FactoryError.InvalidParams,
            };
            errdefer instance.deinit();
            const ptr = heapAlloc(T, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(T) };
        },
        .adaptive_relative_strength_index => blk: {
            const keys = std.StaticStringMap(enum { minimum, maximum, averaging, highpass, smoothing, bar, quote, trade }).initComptime(.{
                .{ "minPeriod", .minimum },
                .{ "maxPeriod", .maximum },
                .{ "averagingLength", .averaging },
                .{ "highpassPeriod", .highpass },
                .{ "smoothingPeriod", .smoothing },
                .{ "barComponent", .bar },
                .{ "quoteComponent", .quote },
                .{ "tradeComponent", .trade },
            });
            var options = adarsi_mod.defaultParams();
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = entry.key_ptr.*;
                const kind = keys.get(key) orelse return FactoryError.InvalidParams;
                switch (kind) {
                    .highpass => options.highpass_period = getF64(obj, key, std.math.nan(f64)),
                    .smoothing => options.smoothing_period = getF64(obj, key, std.math.nan(f64)),
                    else => {
                        const number = switch (entry.value_ptr.*) {
                            .integer => |number| number,
                            else => return FactoryError.InvalidParams,
                        };
                        switch (kind) {
                            .minimum => options.min_period = std.math.cast(usize, number) orelse return FactoryError.InvalidParams,
                            .maximum => options.max_period = std.math.cast(usize, number) orelse return FactoryError.InvalidParams,
                            .averaging => options.averaging_length = std.math.cast(usize, number) orelse return FactoryError.InvalidParams,
                            .bar => options.bar_component = std.enums.fromInt(bar_component.BarComponent, number) orelse return FactoryError.InvalidParams,
                            .quote => options.quote_component = std.enums.fromInt(quote_component.QuoteComponent, number) orelse return FactoryError.InvalidParams,
                            .trade => options.trade_component = std.enums.fromInt(trade_component.TradeComponent, number) orelse return FactoryError.InvalidParams,
                            .highpass, .smoothing => unreachable,
                        }
                    },
                }
            }
            var instance = adarsi_mod.AdaptiveRelativeStrengthIndex.init(allocator, options) catch |err| switch (err) {
                error.OutOfMemory => return FactoryError.OutOfMemory,
                else => return FactoryError.InvalidParams,
            };
            errdefer instance.deinit();
            const ptr = heapAlloc(adarsi_mod.AdaptiveRelativeStrengthIndex, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(adarsi_mod.AdaptiveRelativeStrengthIndex) };
        },
        .adaptive_super_smoother => blk: {
            const keys = std.StaticStringMap(enum { period, length, bar, quote, trade }).initComptime(.{
                .{ "period0", .period },
                .{ "rmsLength", .length },
                .{ "barComponent", .bar },
                .{ "quoteComponent", .quote },
                .{ "tradeComponent", .trade },
            });
            var options: adaptive_super_smoother.AdaptiveSuperSmootherParams = .{};
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = entry.key_ptr.*;
                const kind = keys.get(key) orelse return FactoryError.InvalidParams;
                if (kind == .period) {
                    options.period0 = getF64(obj, key, std.math.nan(f64));
                    continue;
                }
                const number = switch (entry.value_ptr.*) {
                    .integer => |number| number,
                    else => return FactoryError.InvalidParams,
                };
                switch (kind) {
                    .length => options.rms_length = std.math.cast(usize, number) orelse return FactoryError.InvalidParams,
                    .bar => options.bar_component = std.enums.fromInt(bar_component.BarComponent, number) orelse return FactoryError.InvalidParams,
                    .quote => options.quote_component = std.enums.fromInt(quote_component.QuoteComponent, number) orelse return FactoryError.InvalidParams,
                    .trade => options.trade_component = std.enums.fromInt(trade_component.TradeComponent, number) orelse return FactoryError.InvalidParams,
                    .period => unreachable,
                }
            }
            const AdaptiveSuperSmoother = adaptive_super_smoother.AdaptiveSuperSmoother;
            var instance = AdaptiveSuperSmoother.init(allocator, options) catch |err| switch (err) {
                error.OutOfMemory => return FactoryError.OutOfMemory,
                else => return FactoryError.InvalidParams,
            };
            errdefer instance.deinit();
            const ptr = heapAlloc(AdaptiveSuperSmoother, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(AdaptiveSuperSmoother) };
        },
        .adaptive_stochastic => blk: {
            const keys = std.StaticStringMap(enum { minimum, maximum, averaging, highpass, smoothing, bar, quote, trade }).initComptime(.{
                .{ "minPeriod", .minimum },
                .{ "maxPeriod", .maximum },
                .{ "averagingLength", .averaging },
                .{ "highpassPeriod", .highpass },
                .{ "smoothingPeriod", .smoothing },
                .{ "barComponent", .bar },
                .{ "quoteComponent", .quote },
                .{ "tradeComponent", .trade },
            });
            var options = adasto_mod.defaultParams();
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = entry.key_ptr.*;
                const kind = keys.get(key) orelse return FactoryError.InvalidParams;
                switch (kind) {
                    .highpass => options.highpass_period = getF64(obj, key, std.math.nan(f64)),
                    .smoothing => options.smoothing_period = getF64(obj, key, std.math.nan(f64)),
                    else => {
                        const number = switch (entry.value_ptr.*) {
                            .integer => |number| number,
                            else => return FactoryError.InvalidParams,
                        };
                        switch (kind) {
                            .minimum => options.min_period = std.math.cast(usize, number) orelse return FactoryError.InvalidParams,
                            .maximum => options.max_period = std.math.cast(usize, number) orelse return FactoryError.InvalidParams,
                            .averaging => options.averaging_length = std.math.cast(usize, number) orelse return FactoryError.InvalidParams,
                            .bar => options.bar_component = std.enums.fromInt(bar_component.BarComponent, number) orelse return FactoryError.InvalidParams,
                            .quote => options.quote_component = std.enums.fromInt(quote_component.QuoteComponent, number) orelse return FactoryError.InvalidParams,
                            .trade => options.trade_component = std.enums.fromInt(trade_component.TradeComponent, number) orelse return FactoryError.InvalidParams,
                            .highpass, .smoothing => unreachable,
                        }
                    },
                }
            }
            var instance = adasto_mod.AdaptiveStochastic.init(allocator, options) catch |err| switch (err) {
                error.OutOfMemory => return FactoryError.OutOfMemory,
                else => return FactoryError.InvalidParams,
            };
            errdefer instance.deinit();
            const ptr = heapAlloc(adasto_mod.AdaptiveStochastic, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(adasto_mod.AdaptiveStochastic) };
        },
        .adaptive_band_pass_indicator => blk: {
            const keys = std.StaticStringMap(enum { minimum, maximum, averaging, highpass, smoothing, bandwidth, bar, quote, trade }).initComptime(.{
                .{ "minPeriod", .minimum },
                .{ "maxPeriod", .maximum },
                .{ "averagingLength", .averaging },
                .{ "highpassPeriod", .highpass },
                .{ "smoothingPeriod", .smoothing },
                .{ "bandwidth", .bandwidth },
                .{ "barComponent", .bar },
                .{ "quoteComponent", .quote },
                .{ "tradeComponent", .trade },
            });
            var options = adabpi_mod.defaultParams();
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = entry.key_ptr.*;
                const kind = keys.get(key) orelse return FactoryError.InvalidParams;
                switch (kind) {
                    .highpass => options.highpass_period = getF64(obj, key, std.math.nan(f64)),
                    .smoothing => options.smoothing_period = getF64(obj, key, std.math.nan(f64)),
                    .bandwidth => options.bandwidth = getF64(obj, key, std.math.nan(f64)),
                    else => {
                        const number = switch (entry.value_ptr.*) {
                            .integer => |number| number,
                            else => return FactoryError.InvalidParams,
                        };
                        switch (kind) {
                            .minimum => options.min_period = std.math.cast(usize, number) orelse return FactoryError.InvalidParams,
                            .maximum => options.max_period = std.math.cast(usize, number) orelse return FactoryError.InvalidParams,
                            .averaging => options.averaging_length = std.math.cast(usize, number) orelse return FactoryError.InvalidParams,
                            .bar => options.bar_component = std.enums.fromInt(bar_component.BarComponent, number) orelse return FactoryError.InvalidParams,
                            .quote => options.quote_component = std.enums.fromInt(quote_component.QuoteComponent, number) orelse return FactoryError.InvalidParams,
                            .trade => options.trade_component = std.enums.fromInt(trade_component.TradeComponent, number) orelse return FactoryError.InvalidParams,
                            .highpass, .smoothing, .bandwidth => unreachable,
                        }
                    },
                }
            }
            var instance = adabpi_mod.AdaptiveBandPassIndicator.init(allocator, options) catch |err| switch (err) {
                error.OutOfMemory => return FactoryError.OutOfMemory,
                else => return FactoryError.InvalidParams,
            };
            errdefer instance.deinit();
            const ptr = heapAlloc(adabpi_mod.AdaptiveBandPassIndicator, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(adabpi_mod.AdaptiveBandPassIndicator) };
        },
        .adaptive_commodity_channel_index => blk: {
            const keys = std.StaticStringMap(enum { minimum, maximum, averaging, highpass, smoothing, bar, quote, trade }).initComptime(.{
                .{ "minPeriod", .minimum },
                .{ "maxPeriod", .maximum },
                .{ "averagingLength", .averaging },
                .{ "highpassPeriod", .highpass },
                .{ "smoothingPeriod", .smoothing },
                .{ "barComponent", .bar },
                .{ "quoteComponent", .quote },
                .{ "tradeComponent", .trade },
            });
            var options = adacci_mod.defaultParams();
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = entry.key_ptr.*;
                const kind = keys.get(key) orelse return FactoryError.InvalidParams;
                switch (kind) {
                    .highpass => options.highpass_period = getF64(obj, key, std.math.nan(f64)),
                    .smoothing => options.smoothing_period = getF64(obj, key, std.math.nan(f64)),
                    else => {
                        const number = switch (entry.value_ptr.*) {
                            .integer => |number| number,
                            else => return FactoryError.InvalidParams,
                        };
                        switch (kind) {
                            .minimum => options.min_period = std.math.cast(usize, number) orelse return FactoryError.InvalidParams,
                            .maximum => options.max_period = std.math.cast(usize, number) orelse return FactoryError.InvalidParams,
                            .averaging => options.averaging_length = std.math.cast(usize, number) orelse return FactoryError.InvalidParams,
                            .bar => options.bar_component = std.enums.fromInt(bar_component.BarComponent, number) orelse return FactoryError.InvalidParams,
                            .quote => options.quote_component = std.enums.fromInt(quote_component.QuoteComponent, number) orelse return FactoryError.InvalidParams,
                            .trade => options.trade_component = std.enums.fromInt(trade_component.TradeComponent, number) orelse return FactoryError.InvalidParams,
                            .highpass, .smoothing => unreachable,
                        }
                    },
                }
            }
            var instance = adacci_mod.AdaptiveCommodityChannelIndex.init(allocator, options) catch |err| switch (err) {
                error.OutOfMemory => return FactoryError.OutOfMemory,
                else => return FactoryError.InvalidParams,
            };
            errdefer instance.deinit();
            const ptr = heapAlloc(adacci_mod.AdaptiveCommodityChannelIndex, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(adacci_mod.AdaptiveCommodityChannelIndex) };
        },
        .swami_commodity_channel_index => blk: {
            const keys = std.StaticStringMap(enum { minimum, maximum, alpha }).initComptime(.{
                .{ "minPeriod", .minimum },
                .{ "maxPeriod", .maximum },
                .{ "alpha", .alpha },
            });
            var params = swacci_mod.defaultParams();
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = entry.key_ptr.*;
                const kind = keys.get(key) orelse return FactoryError.InvalidParams;
                switch (kind) {
                    .alpha => params.alpha = getF64(obj, key, std.math.nan(f64)),
                    .minimum, .maximum => {
                        const period = switch (entry.value_ptr.*) {
                            .integer => |value| std.math.cast(usize, value) orelse return FactoryError.InvalidParams,
                            else => return FactoryError.InvalidParams,
                        };
                        switch (kind) {
                            .minimum => params.min_period = period,
                            .maximum => params.max_period = period,
                            .alpha => unreachable,
                        }
                    },
                }
            }
            var instance = swacci_mod.SwamiCommodityChannelIndex.init(allocator, params) catch |err| switch (err) {
                error.OutOfMemory => return FactoryError.OutOfMemory,
                else => return FactoryError.InvalidParams,
            };
            errdefer instance.deinit();
            const ptr = heapAlloc(swacci_mod.SwamiCommodityChannelIndex, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(swacci_mod.SwamiCommodityChannelIndex) };
        },
        .swami_relative_strength_index => blk: {
            const keys = std.StaticStringMap(enum { variant, minimum, maximum, alpha, contrast, shortest, longest, bar, quote, trade }).initComptime(.{
                .{ "variant", .variant },
                .{ "minPeriod", .minimum },
                .{ "maxPeriod", .maximum },
                .{ "alpha", .alpha },
                .{ "contrast", .contrast },
                .{ "shortestCyclePeriod", .shortest },
                .{ "longestCyclePeriod", .longest },
                .{ "barComponent", .bar },
                .{ "quoteComponent", .quote },
                .{ "tradeComponent", .trade },
            });
            var options = swarsi_mod.defaultParams();
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = entry.key_ptr.*;
                const kind = keys.get(key) orelse return FactoryError.InvalidParams;
                switch (kind) {
                    .variant => {
                        const name = switch (entry.value_ptr.*) {
                            .string => |value| value,
                            else => return FactoryError.InvalidParams,
                        };
                        options.variant = std.meta.stringToEnum(swarsi_mod.SwamiRelativeStrengthIndexVariant, name) orelse
                            return FactoryError.InvalidParams;
                    },
                    .alpha => options.alpha = getF64(obj, key, std.math.nan(f64)),
                    .contrast => options.contrast = getF64(obj, key, std.math.nan(f64)),
                    .shortest => options.shortest_cycle_period = getF64(obj, key, std.math.nan(f64)),
                    .longest => options.longest_cycle_period = getF64(obj, key, std.math.nan(f64)),
                    else => {
                        const number = switch (entry.value_ptr.*) {
                            .integer => |number| number,
                            else => return FactoryError.InvalidParams,
                        };
                        switch (kind) {
                            .minimum => options.min_period = std.math.cast(usize, number) orelse return FactoryError.InvalidParams,
                            .maximum => options.max_period = std.math.cast(usize, number) orelse return FactoryError.InvalidParams,
                            .bar => options.bar_component = std.enums.fromInt(bar_component.BarComponent, number) orelse return FactoryError.InvalidParams,
                            .quote => options.quote_component = std.enums.fromInt(quote_component.QuoteComponent, number) orelse return FactoryError.InvalidParams,
                            .trade => options.trade_component = std.enums.fromInt(trade_component.TradeComponent, number) orelse return FactoryError.InvalidParams,
                            else => unreachable,
                        }
                    },
                }
            }
            var instance = swarsi_mod.SwamiRelativeStrengthIndex.init(allocator, options) catch |err| switch (err) {
                error.OutOfMemory => return FactoryError.OutOfMemory,
                else => return FactoryError.InvalidParams,
            };
            errdefer instance.deinit();
            const ptr = heapAlloc(swarsi_mod.SwamiRelativeStrengthIndex, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(swarsi_mod.SwamiRelativeStrengthIndex) };
        },
        .swami_stochastic => blk: {
            const keys = std.StaticStringMap(enum { variant, minimum, maximum, range_alpha, output_alpha, shortest, longest, bar, quote, trade }).initComptime(.{
                .{ "variant", .variant },
                .{ "minPeriod", .minimum },
                .{ "maxPeriod", .maximum },
                .{ "rangeAlpha", .range_alpha },
                .{ "outputAlpha", .output_alpha },
                .{ "shortestCyclePeriod", .shortest },
                .{ "longestCyclePeriod", .longest },
                .{ "barComponent", .bar },
                .{ "quoteComponent", .quote },
                .{ "tradeComponent", .trade },
            });
            var options = swasto_mod.defaultParams();
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = entry.key_ptr.*;
                const kind = keys.get(key) orelse return FactoryError.InvalidParams;
                switch (kind) {
                    .variant => {
                        const name = switch (entry.value_ptr.*) {
                            .string => |value| value,
                            else => return FactoryError.InvalidParams,
                        };
                        options.variant = std.meta.stringToEnum(swasto_mod.SwamiStochasticVariant, name) orelse
                            return FactoryError.InvalidParams;
                    },
                    .range_alpha => options.range_alpha = getF64(obj, key, std.math.nan(f64)),
                    .output_alpha => options.output_alpha = getF64(obj, key, std.math.nan(f64)),
                    .shortest => options.shortest_cycle_period = getF64(obj, key, std.math.nan(f64)),
                    .longest => options.longest_cycle_period = getF64(obj, key, std.math.nan(f64)),
                    else => {
                        const number = switch (entry.value_ptr.*) {
                            .integer => |number| number,
                            else => return FactoryError.InvalidParams,
                        };
                        switch (kind) {
                            .minimum => options.min_period = std.math.cast(usize, number) orelse return FactoryError.InvalidParams,
                            .maximum => options.max_period = std.math.cast(usize, number) orelse return FactoryError.InvalidParams,
                            .bar => options.bar_component = std.enums.fromInt(bar_component.BarComponent, number) orelse return FactoryError.InvalidParams,
                            .quote => options.quote_component = std.enums.fromInt(quote_component.QuoteComponent, number) orelse return FactoryError.InvalidParams,
                            .trade => options.trade_component = std.enums.fromInt(trade_component.TradeComponent, number) orelse return FactoryError.InvalidParams,
                            else => unreachable,
                        }
                    },
                }
            }
            var instance = swasto_mod.SwamiStochastic.init(allocator, options) catch |err| switch (err) {
                error.OutOfMemory => return FactoryError.OutOfMemory,
                else => return FactoryError.InvalidParams,
            };
            errdefer instance.deinit();
            const ptr = heapAlloc(swasto_mod.SwamiStochastic, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(swasto_mod.SwamiStochastic) };
        },
        .swami_aroon => blk: {
            var params = swaaro_mod.defaultParams();
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const period = switch (entry.value_ptr.*) {
                    .integer => |value| std.math.cast(usize, value) orelse return FactoryError.InvalidParams,
                    else => return FactoryError.InvalidParams,
                };
                const key = entry.key_ptr.*;
                if (std.mem.eql(u8, key, "minPeriod")) {
                    params.min_period = period;
                } else if (std.mem.eql(u8, key, "maxPeriod")) {
                    params.max_period = period;
                } else {
                    return FactoryError.InvalidParams;
                }
            }
            const instance = swaaro_mod.SwamiAroon.init(params) catch return FactoryError.InvalidParams;
            break :blk createWithParams(swaaro_mod.SwamiAroon, allocator, instance);
        },
        .swami_convolution => blk: {
            const keys = std.StaticStringMap(enum { minimum, maximum, shortest, longest, bar, quote, trade }).initComptime(.{
                .{ "minPeriod", .minimum },
                .{ "maxPeriod", .maximum },
                .{ "shortestCyclePeriod", .shortest },
                .{ "longestCyclePeriod", .longest },
                .{ "barComponent", .bar },
                .{ "quoteComponent", .quote },
                .{ "tradeComponent", .trade },
            });
            var options = swacon_mod.defaultParams();
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = entry.key_ptr.*;
                const kind = keys.get(key) orelse return FactoryError.InvalidParams;
                switch (kind) {
                    .shortest => options.shortest_cycle_period = getF64(obj, key, std.math.nan(f64)),
                    .longest => options.longest_cycle_period = getF64(obj, key, std.math.nan(f64)),
                    else => {
                        const number = switch (entry.value_ptr.*) {
                            .integer => |number| number,
                            else => return FactoryError.InvalidParams,
                        };
                        switch (kind) {
                            .minimum => options.min_period = std.math.cast(usize, number) orelse return FactoryError.InvalidParams,
                            .maximum => options.max_period = std.math.cast(usize, number) orelse return FactoryError.InvalidParams,
                            .bar => options.bar_component = std.enums.fromInt(bar_component.BarComponent, number) orelse return FactoryError.InvalidParams,
                            .quote => options.quote_component = std.enums.fromInt(quote_component.QuoteComponent, number) orelse return FactoryError.InvalidParams,
                            .trade => options.trade_component = std.enums.fromInt(trade_component.TradeComponent, number) orelse return FactoryError.InvalidParams,
                            else => unreachable,
                        }
                    },
                }
            }
            var instance = swacon_mod.SwamiConvolution.init(allocator, options) catch |err| switch (err) {
                error.OutOfMemory => return FactoryError.OutOfMemory,
                else => return FactoryError.InvalidParams,
            };
            errdefer instance.deinit();
            const ptr = heapAlloc(swacon_mod.SwamiConvolution, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(swacon_mod.SwamiConvolution) };
        },
        .swami_market_mode => blk: {
            const keys = std.StaticStringMap(enum { minimum, maximum, delta, fraction, peak_average, bar, quote, trade }).initComptime(.{
                .{ "minPeriod", .minimum },
                .{ "maxPeriod", .maximum },
                .{ "delta", .delta },
                .{ "fraction", .fraction },
                .{ "peakAverageLength", .peak_average },
                .{ "barComponent", .bar },
                .{ "quoteComponent", .quote },
                .{ "tradeComponent", .trade },
            });
            var options = swamam_mod.defaultParams();
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = entry.key_ptr.*;
                const kind = keys.get(key) orelse return FactoryError.InvalidParams;
                switch (kind) {
                    .delta => options.delta = getF64(obj, key, std.math.nan(f64)),
                    .fraction => options.fraction = getF64(obj, key, std.math.nan(f64)),
                    else => {
                        const number = switch (entry.value_ptr.*) {
                            .integer => |number| number,
                            else => return FactoryError.InvalidParams,
                        };
                        switch (kind) {
                            .minimum => options.min_period = std.math.cast(usize, number) orelse return FactoryError.InvalidParams,
                            .maximum => options.max_period = std.math.cast(usize, number) orelse return FactoryError.InvalidParams,
                            .peak_average => options.peak_average_length = std.math.cast(usize, number) orelse return FactoryError.InvalidParams,
                            .bar => options.bar_component = std.enums.fromInt(bar_component.BarComponent, number) orelse return FactoryError.InvalidParams,
                            .quote => options.quote_component = std.enums.fromInt(quote_component.QuoteComponent, number) orelse return FactoryError.InvalidParams,
                            .trade => options.trade_component = std.enums.fromInt(trade_component.TradeComponent, number) orelse return FactoryError.InvalidParams,
                            else => unreachable,
                        }
                    },
                }
            }
            var instance = swamam_mod.SwamiMarketMode.init(allocator, options) catch |err| switch (err) {
                error.OutOfMemory => return FactoryError.OutOfMemory,
                else => return FactoryError.InvalidParams,
            };
            errdefer instance.deinit();
            const ptr = heapAlloc(swamam_mod.SwamiMarketMode, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(swamam_mod.SwamiMarketMode) };
        },
        .swami_swing_wave => blk: {
            const keys = std.StaticStringMap(enum { minimum, maximum, delta, bar, quote, trade }).initComptime(.{
                .{ "minPeriod", .minimum },
                .{ "maxPeriod", .maximum },
                .{ "delta", .delta },
                .{ "barComponent", .bar },
                .{ "quoteComponent", .quote },
                .{ "tradeComponent", .trade },
            });
            var options = swasw_mod.defaultParams();
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const key = entry.key_ptr.*;
                const kind = keys.get(key) orelse return FactoryError.InvalidParams;
                switch (kind) {
                    .delta => options.delta = getF64(obj, key, std.math.nan(f64)),
                    else => {
                        const number = switch (entry.value_ptr.*) {
                            .integer => |number| number,
                            else => return FactoryError.InvalidParams,
                        };
                        switch (kind) {
                            .minimum => options.min_period = std.math.cast(usize, number) orelse return FactoryError.InvalidParams,
                            .maximum => options.max_period = std.math.cast(usize, number) orelse return FactoryError.InvalidParams,
                            .bar => options.bar_component = std.enums.fromInt(bar_component.BarComponent, number) orelse return FactoryError.InvalidParams,
                            .quote => options.quote_component = std.enums.fromInt(quote_component.QuoteComponent, number) orelse return FactoryError.InvalidParams,
                            .trade => options.trade_component = std.enums.fromInt(trade_component.TradeComponent, number) orelse return FactoryError.InvalidParams,
                            else => unreachable,
                        }
                    },
                }
            }
            var instance = swasw_mod.SwamiSwingWave.init(allocator, options) catch |err| switch (err) {
                error.OutOfMemory => return FactoryError.OutOfMemory,
                else => return FactoryError.InvalidParams,
            };
            errdefer instance.deinit();
            const ptr = heapAlloc(swasw_mod.SwamiSwingWave, allocator, instance) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(swasw_mod.SwamiSwingWave) };
        },
        .reverse_ema => blk: {
            const keys = std.StaticStringMap(enum { alpha, bar, quote, trade }).initComptime(.{
                .{ "alpha", .alpha },
                .{ "barComponent", .bar },
                .{ "quoteComponent", .quote },
                .{ "tradeComponent", .trade },
            });
            var options: reema_mod.ReverseEmaParams = .{};
            var iterator = obj.iterator();
            while (iterator.next()) |entry| {
                const kind = keys.get(entry.key_ptr.*) orelse return FactoryError.InvalidParams;
                if (kind == .alpha) {
                    options.alpha = getF64(obj, "alpha", std.math.nan(f64));
                    continue;
                }
                const number = switch (entry.value_ptr.*) {
                    .integer => |number| number,
                    else => return FactoryError.InvalidParams,
                };
                switch (kind) {
                    .bar => options.bar_component = std.enums.fromInt(bar_component.BarComponent, number) orelse return FactoryError.InvalidParams,
                    .quote => options.quote_component = std.enums.fromInt(quote_component.QuoteComponent, number) orelse return FactoryError.InvalidParams,
                    .trade => options.trade_component = std.enums.fromInt(trade_component.TradeComponent, number) orelse return FactoryError.InvalidParams,
                    .alpha => unreachable,
                }
            }
            const instance = reema_mod.ReverseEma.init(options) catch return FactoryError.InvalidParams;
            break :blk createWithParams(reema_mod.ReverseEma, allocator, instance);
        },
        // ── joseph granville ─────────────────────────────────────────────

        .on_balance_volume => createWithParams(obv_mod.OnBalanceVolume, allocator, obv_mod.OnBalanceVolume.init(.{})),

        // ── larry williams ───────────────────────────────────────────────

        .williams_percent_r => createWithAllocParams(wpr_mod.WilliamsPercentR, wpr_mod.WilliamsPercentRParams, allocator, obj, .{
            .length = getUsize(obj, "length", 14),
        }),

        .ultimate_oscillator => createWithAllocParams(uo_mod.UltimateOscillator, uo_mod.UltimateOscillatorParams, allocator, obj, .{
            .length1 = getUsize(obj, "length1", 7),
            .length2 = getUsize(obj, "length2", 14),
            .length3 = getUsize(obj, "length3", 28),
        }),

        // ── manfred durschner ────────────────────────────────────────────

        // ── lars von thienen ──────────────────────────────────────────────────
        .bartels_periodicity_score => createWithAllocParams(lvt_bps.BartelsPeriodicityScore,lvt_bps.BartelsPeriodicityScoreParams,allocator,obj,.{.period=getInt(obj,"period",20),.segments=getInt(obj,"segments",5),.smoothing=getF64(obj,"smoothing",0.0),.bar_component=getBarComponent(obj),.quote_component=getQuoteComponent(obj),.trade_component=getTradeComponent(obj)}),
        .complete_cycle_scanner => createWithAllocParams(lvt_cscan.CompleteCycleScanner, lvt_cscan.CompleteCycleScannerParams, allocator, obj, .{
            .window = getInt(obj, "window", 200),
            .min_period = getInt(obj, "minPeriod", getInt(obj, "min_period", 5)),
            .max_period = getInt(obj, "maxPeriod", getInt(obj, "max_period", 80)),
            .smoothing = getF64(obj, "smoothing", 1600.0),
            .genuine_threshold = getF64(obj, "genuineThreshold", getF64(obj, "genuine_threshold", 49.0)),
            .phase_cycles = getF64(obj, "phaseCycles", getF64(obj, "phase_cycles", 2.0)),
            .top_k = getInt(obj, "topK", getInt(obj, "top_k", 3)),
            .peak_distance = getInt(obj, "peakDistance", getInt(obj, "peak_distance", 2)),
            .max_segments = getInt(obj, "maxSegments", getInt(obj, "max_segments", 5)),
            .bar_component = getBarComponent(obj),
            .quote_component = getQuoteComponent(obj),
            .trade_component = getTradeComponent(obj),
        }),
        .composite_cycle => createWithAllocParams(lvt_ccyc.CompositeCycle,lvt_ccyc.CompositeCycleParams,allocator,obj,.{.window=getInt(obj,"window",100),.periods=@constCast(&[_]f64{20,40}),.smoothing=getF64(obj,"smoothing",1600.0),.bar_component=getBarComponent(obj),.quote_component=getQuoteComponent(obj),.trade_component=getTradeComponent(obj)}),
        .cycle_phase_score => createWithAllocParams(lvt_cphase.CyclePhaseScore,lvt_cphase.CyclePhaseScoreParams,allocator,obj,.{.window=getInt(obj,"window",200),.min_period=getInt(obj,"min_period",5),.max_period=getInt(obj,"max_period",80),.smoothing=getF64(obj,"smoothing",1600.0),.genuine_threshold=getF64(obj,"genuine_threshold",49.0),.phase_cycles=getF64(obj,"phase_cycles",2.0),.top_k=getInt(obj,"top_k",3),.peak_distance=getInt(obj,"peak_distance",2),.max_segments=getInt(obj,"max_segments",5),.bar_component=getBarComponent(obj),.quote_component=getQuoteComponent(obj),.trade_component=getTradeComponent(obj)}),
        .cycle_polarity => createWithAllocParams(lvt_cpol.CyclePolarity,lvt_cpol.CyclePolarityParams,allocator,obj,.{.window=getInt(obj,"window",100),.short_period=getF64(obj,"short_period",20.0),.long_period=getF64(obj,"long_period",40.0),.smoothing=getF64(obj,"smoothing",1600.0),.tolerance=getF64(obj,"tolerance",0.0),.bar_component=getBarComponent(obj),.quote_component=getQuoteComponent(obj),.trade_component=getTradeComponent(obj)}),
        .cycle_strength => createWithAllocParams(lvt_cstr.CycleStrength,lvt_cstr.CycleStrengthParams,allocator,obj,.{.window=getInt(obj,"window",100),.period=getF64(obj,"period",20.0),.smoothing=getF64(obj,"smoothing",1600.0),.bar_component=getBarComponent(obj),.quote_component=getQuoteComponent(obj),.trade_component=getTradeComponent(obj)}),
        .cycle_swing_momentum => createWithAllocParams(lvt_csmo.CycleSwingMomentum,lvt_csmo.CycleSwingMomentumParams,allocator,obj,.{.window=getInt(obj,"window",50),.fast_smoothing=getF64(obj,"fast_smoothing",160.0),.slow_smoothing=getF64(obj,"slow_smoothing",1600.0),.band_memory=getInt(obj,"band_memory",34),.leveling=getF64(obj,"leveling",10.0),.bar_component=getBarComponent(obj),.quote_component=getQuoteComponent(obj),.trade_component=getTradeComponent(obj)}),
        .cyclic_smoothed_relative_strength_index => createWithAllocParams(lvt_crsi.CyclicSmoothedRelativeStrengthIndex,lvt_crsi.CyclicSmoothedRelativeStrengthIndexParams,allocator,obj,.{.dominant_cycle=getInt(obj,"dominant_cycle",20),.vibration=getInt(obj,"vibration",10),.leveling=getF64(obj,"leveling",10.0),.bar_component=getBarComponent(obj),.quote_component=getQuoteComponent(obj),.trade_component=getTradeComponent(obj)}),
        .detrended_rhythm_oscillators => createWithAllocParams(lvt_dro.DetrendedRhythmOscillators,lvt_dro.DetrendedRhythmOscillatorsParams,allocator,obj,.{.fast_length=getInt(obj,"fast_length",3),.slow_length=getInt(obj,"slow_length",50),.zig_period=getInt(obj,"zig_period",30),.cycle_memory=getInt(obj,"cycle_memory",15),.detrend=getBool(obj,"detrend",true),.bar_component=getBarComponent(obj),.quote_component=getQuoteComponent(obj),.trade_component=getTradeComponent(obj)}),
        .dominant_market_vibration => createWithAllocParams(lvt_dmv.DominantMarketVibration,lvt_dmv.DominantMarketVibrationParams,allocator,obj,.{.window=getInt(obj,"window",200),.min_period=getInt(obj,"min_period",5),.max_period=getInt(obj,"max_period",80),.smoothing=getF64(obj,"smoothing",1600.0),.genuine_threshold=getF64(obj,"genuine_threshold",49.0),.phase_cycles=getF64(obj,"phase_cycles",2.0),.top_k=getInt(obj,"top_k",3),.peak_distance=getInt(obj,"peak_distance",2),.max_segments=getInt(obj,"max_segments",5),.bar_component=getBarComponent(obj),.quote_component=getQuoteComponent(obj),.trade_component=getTradeComponent(obj)}),
        .dynamic_cycle_explorer => createWithAllocParams(lvt_dce.DynamicCycleExplorer,lvt_dce.DynamicCycleExplorerParams,allocator,obj,.{.window=getInt(obj,"window",200),.min_period=getInt(obj,"min_period",5),.max_period=getInt(obj,"max_period",80),.smoothing=getF64(obj,"smoothing",1600.0),.genuine_threshold=getF64(obj,"genuine_threshold",49.0),.phase_cycles=getF64(obj,"phase_cycles",2.0),.top_k=getInt(obj,"top_k",3),.peak_distance=getInt(obj,"peak_distance",2),.max_segments=getInt(obj,"max_segments",5),.bar_component=getBarComponent(obj),.quote_component=getQuoteComponent(obj),.trade_component=getTradeComponent(obj)}),
        .goertzel_cycle_spectrum => createWithAllocParams(lvt_gcs.GoertzelCycleSpectrum, lvt_gcs.GoertzelCycleSpectrumParams, allocator, obj, .{
            .window = getInt(obj, "window", 128),
            .min_period = getInt(obj, "minPeriod", getInt(obj, "min_period", 5)),
            .max_period = getInt(obj, "maxPeriod", getInt(obj, "max_period", 50)),
            .step = getInt(obj, "step", 1),
            .smoothing = getF64(obj, "smoothing", 1600.0),
            .bar_component = getBarComponent(obj),
            .quote_component = getQuoteComponent(obj),
            .trade_component = getTradeComponent(obj),
        }),
        .hodrick_prescott_smoothing_and_detrending => createWithAllocParams(lvt_hpsd.HodrickPrescottSmoothingAndDetrending,lvt_hpsd.HodrickPrescottSmoothingAndDetrendingParams,allocator,obj,.{.window=getInt(obj,"window",50),.smoothing=getF64(obj,"smoothing",1600.0),.bar_component=getBarComponent(obj),.quote_component=getQuoteComponent(obj),.trade_component=getTradeComponent(obj)}),
        .metonic_relative_strength_index => createWithAllocParams(lvt_mrsi.MetonicRelativeStrengthIndex,lvt_mrsi.MetonicRelativeStrengthIndexParams,allocator,obj,.{.length=getInt(obj,"length",13),.delay1=getInt(obj,"delay1",6939),.delay2=getInt(obj,"delay2",4016),.delay3=getInt(obj,"delay3",2922),.bar_component=getBarComponent(obj),.quote_component=getQuoteComponent(obj),.trade_component=getTradeComponent(obj)}),
        .metonic_sentiment_index => createWithAllocParams(lvt_msent.MetonicSentimentIndex,lvt_msent.MetonicSentimentIndexParams,allocator,obj,.{.length=getInt(obj,"length",13),.delay1=getInt(obj,"delay1",6939),.delay2=getInt(obj,"delay2",4016),.delay3=getInt(obj,"delay3",2922),.mode=getInt(obj,"mode",0)}),
        .metonic_williams_percent_r => createWithAllocParams(lvt_mwillr.MetonicWilliamsPercentR,lvt_mwillr.MetonicWilliamsPercentRParams,allocator,obj,.{.length=getInt(obj,"length",13),.delay1=getInt(obj,"delay1",6939),.delay2=getInt(obj,"delay2",4016),.delay3=getInt(obj,"delay3",2922)}),
        .phasing_oscillator => createWithAllocParams(lvt_phosc.PhasingOscillator,lvt_phosc.PhasingOscillatorParams,allocator,obj,.{.window=getInt(obj,"window",200),.short_min=getInt(obj,"short_min",5),.short_max=getInt(obj,"short_max",30),.long_min=getInt(obj,"long_min",31),.long_max=getInt(obj,"long_max",80),.smoothing=getF64(obj,"smoothing",1600.0),.genuine_threshold=getF64(obj,"genuine_threshold",49.0),.phase_cycles=getF64(obj,"phase_cycles",2.0),.bar_component=getBarComponent(obj),.quote_component=getQuoteComponent(obj),.trade_component=getTradeComponent(obj)}),
        .lars_von_thienen_zero_lag_exponential_moving_average => createWithAllocParams(lvt_lzlema.LarsVonThienenZeroLagExponentialMovingAverage,lvt_lzlema.LarsVonThienenZeroLagExponentialMovingAverageParams,allocator,obj,.{.length=getInt(obj,"length",13),.bar_component=getBarComponent(obj),.quote_component=getQuoteComponent(obj),.trade_component=getTradeComponent(obj)}),

        .new_moving_average => createWithAllocParams(nma_mod.NewMovingAverage, nma_mod.NewMovingAverageParams, allocator, obj, .{
            .primary_period = getUsize(obj, "primaryPeriod", 0),
            .secondary_period = getUsize(obj, "secondaryPeriod", 8),
            .ma_type = @enumFromInt(getUsize(obj, "maType", 3)),
            .bar_component = getBarComponent(obj),
            .quote_component = getQuoteComponent(obj),
            .trade_component = getTradeComponent(obj),
        }),

        // ── marc chaikin ─────────────────────────────────────────────────

        .advance_decline => blk: {
            const ind = ad_mod.AdvanceDecline.init();
            const ptr = heapAlloc(ad_mod.AdvanceDecline, allocator, ind) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(ad_mod.AdvanceDecline) };
        },

        .advance_decline_oscillator => createWithAllocParams(ado_mod.AdvanceDeclineOscillator, ado_mod.AdvanceDeclineOscillatorParams, allocator, obj, .{
            .fast_length = @as(u32, @intCast(getUsize(obj, "fastLength", 3))),
            .slow_length = @as(u32, @intCast(getUsize(obj, "slowLength", 10))),
        }),

        // ── mark jurik ───────────────────────────────────────────────────

        .jurik_moving_average => createWithParams(jma_mod.JurikMovingAverage, allocator, jma_mod.JurikMovingAverage.init(.{
            .length = @as(u32, @intCast(getUsize(obj, "length", 14))),
            .phase = getInt(obj, "phase", 0),
            .bar_component = getBarComponent(obj),
            .quote_component = getQuoteComponent(obj),
            .trade_component = getTradeComponent(obj),
        })),

        .jurik_relative_trend_strength_index => createWithParams(jrsx_mod.JurikRelativeTrendStrengthIndex, allocator, jrsx_mod.JurikRelativeTrendStrengthIndex.init(.{
            .length = @as(u32, @intCast(getUsize(obj, "length", 14))),
            .bar_component = getBarComponent(obj),
            .quote_component = getQuoteComponent(obj),
            .trade_component = getTradeComponent(obj),
        })),

        .jurik_composite_fractal_behavior_index => createWithParams(jcfb_mod.JurikCompositeFractalBehaviorIndex, allocator, jcfb_mod.JurikCompositeFractalBehaviorIndex.init(.{
            .fractal_type = @as(u32, @intCast(getUsize(obj, "fractalType", 1))),
            .smooth = @as(u32, @intCast(getUsize(obj, "smooth", 10))),
            .bar_component = getBarComponent(obj),
            .quote_component = getQuoteComponent(obj),
            .trade_component = getTradeComponent(obj),
        })),

        .jurik_zero_lag_velocity => createWithParams(jvel_mod.JurikZeroLagVelocity, allocator, jvel_mod.JurikZeroLagVelocity.init(.{
            .depth = @as(u32, @intCast(getUsize(obj, "depth", 10))),
            .bar_component = getBarComponent(obj),
            .quote_component = getQuoteComponent(obj),
            .trade_component = getTradeComponent(obj),
        })),

        .jurik_directional_movement_index => createWithParams(jdmx_mod.JurikDirectionalMovementIndex, allocator, jdmx_mod.JurikDirectionalMovementIndex.init(.{
            .length = @as(u32, @intCast(getUsize(obj, "length", 14))),
        })),

        .jurik_turning_point_oscillator => createWithParams(jtpo_mod.JurikTurningPointOscillator, allocator, jtpo_mod.JurikTurningPointOscillator.init(.{
            .length = @as(u32, @intCast(getUsize(obj, "length", 14))),
            .bar_component = getBarComponent(obj),
            .quote_component = getQuoteComponent(obj),
            .trade_component = getTradeComponent(obj),
        })),

        .jurik_commodity_channel_index => createWithParams(jccx_mod.JurikCommodityChannelIndex, allocator, jccx_mod.JurikCommodityChannelIndex.init(.{
            .length = @as(u32, @intCast(getUsize(obj, "length", 20))),
            .bar_component = getBarComponent(obj),
            .quote_component = getQuoteComponent(obj),
            .trade_component = getTradeComponent(obj),
        })),

        .jurik_wavelet_sampler => createWithParams(wav_mod.JurikWaveletSampler, allocator, wav_mod.JurikWaveletSampler.init(.{
            .index = @as(u32, @intCast(getUsize(obj, "index", 12))),
            .bar_component = getBarComponent(obj),
            .quote_component = getQuoteComponent(obj),
            .trade_component = getTradeComponent(obj),
        })),

        .jurik_adaptive_zero_lag_velocity => createWithParams(javel_mod.JurikAdaptiveZeroLagVelocity, allocator, javel_mod.JurikAdaptiveZeroLagVelocity.init(.{
            .lo_length = @as(u32, @intCast(getUsize(obj, "loLength", 5))),
            .hi_length = @as(u32, @intCast(getUsize(obj, "hiLength", 30))),
            .sensitivity = getF64(obj, "sensitivity", 1.0),
            .period = getF64(obj, "period", 3.0),
            .bar_component = getBarComponent(obj),
            .quote_component = getQuoteComponent(obj),
            .trade_component = getTradeComponent(obj),
        })),

        .jurik_fractal_adaptive_zero_lag_velocity => createWithParams(jvelcfb_mod.JurikFractalAdaptiveZeroLagVelocity, allocator, jvelcfb_mod.JurikFractalAdaptiveZeroLagVelocity.init(.{
            .lo_depth = @as(u32, @intCast(getUsize(obj, "loDepth", 5))),
            .hi_depth = @as(u32, @intCast(getUsize(obj, "hiDepth", 30))),
            .fractal_type = @as(u32, @intCast(getUsize(obj, "fractalType", 1))),
            .smooth = @as(u32, @intCast(getUsize(obj, "smooth", 10))),
            .bar_component = getBarComponent(obj),
            .quote_component = getQuoteComponent(obj),
            .trade_component = getTradeComponent(obj),
        })),

        .jurik_adaptive_relative_trend_strength_index => createWithParams(jarsx_mod.JurikAdaptiveRelativeTrendStrengthIndex, allocator, jarsx_mod.JurikAdaptiveRelativeTrendStrengthIndex.init(.{
            .lo_length = @as(u32, @intCast(getUsize(obj, "loLength", 5))),
            .hi_length = @as(u32, @intCast(getUsize(obj, "hiLength", 30))),
            .bar_component = getBarComponent(obj),
            .quote_component = getQuoteComponent(obj),
            .trade_component = getTradeComponent(obj),
        })),

        // ── patrick mulloy ───────────────────────────────────────────────

        .double_exponential_moving_average => blk: {
            if (hasKey(obj, "smoothingFactor")) {
                break :blk createWithParams(dema_mod.DoubleExponentialMovingAverage, allocator, dema_mod.DoubleExponentialMovingAverage.initSmoothingFactor(.{
                    .smoothing_factor = getF64(obj, "smoothingFactor", 0.1),
                    .bar_component = getBarComponent(obj),
                    .quote_component = getQuoteComponent(obj),
                    .trade_component = getTradeComponent(obj),
                }));
            }
            break :blk createWithParams(dema_mod.DoubleExponentialMovingAverage, allocator, dema_mod.DoubleExponentialMovingAverage.initLength(.{
                .length = getUsize(obj, "length", 14),
                .bar_component = getBarComponent(obj),
                .quote_component = getQuoteComponent(obj),
                .trade_component = getTradeComponent(obj),
            }));
        },

        .triple_exponential_moving_average => blk: {
            if (hasKey(obj, "smoothingFactor")) {
                break :blk createWithParams(tema_mod.TripleExponentialMovingAverage, allocator, tema_mod.TripleExponentialMovingAverage.initSmoothingFactor(.{
                    .smoothing_factor = getF64(obj, "smoothingFactor", 0.1),
                    .bar_component = getBarComponent(obj),
                    .quote_component = getQuoteComponent(obj),
                    .trade_component = getTradeComponent(obj),
                }));
            }
            break :blk createWithParams(tema_mod.TripleExponentialMovingAverage, allocator, tema_mod.TripleExponentialMovingAverage.initLength(.{
                .length = getUsize(obj, "length", 14),
                .bar_component = getBarComponent(obj),
                .quote_component = getQuoteComponent(obj),
                .trade_component = getTradeComponent(obj),
            }));
        },

        // ── perry kaufman ────────────────────────────────────────────────

        .kaufman_adaptive_moving_average => blk: {
            if (hasKey(obj, "fastestSmoothingFactor") or hasKey(obj, "slowestSmoothingFactor")) {
                const ind = kama_mod.KaufmanAdaptiveMovingAverage.initSmoothingFactor(allocator, .{
                    .efficiency_ratio_length = @as(u32, @intCast(getUsize(obj, "efficiencyRatioLength", 10))),
                    .fastest_smoothing_factor = getF64(obj, "fastestSmoothingFactor", 2.0 / 3.0),
                    .slowest_smoothing_factor = getF64(obj, "slowestSmoothingFactor", 2.0 / 31.0),
                    .bar_component = getBarComponent(obj),
                    .quote_component = getQuoteComponent(obj),
                    .trade_component = getTradeComponent(obj),
                }) catch return FactoryError.IndicatorInitFailed;
                const ptr = heapAlloc(kama_mod.KaufmanAdaptiveMovingAverage, allocator, ind) catch return FactoryError.OutOfMemory;
                break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(kama_mod.KaufmanAdaptiveMovingAverage) };
            }
            const ind = kama_mod.KaufmanAdaptiveMovingAverage.initLength(allocator, .{
                .efficiency_ratio_length = @as(u32, @intCast(getUsize(obj, "efficiencyRatioLength", 10))),
                .fastest_length = @as(u32, @intCast(getUsize(obj, "fastestLength", 2))),
                .slowest_length = @as(u32, @intCast(getUsize(obj, "slowestLength", 30))),
                .bar_component = getBarComponent(obj),
                .quote_component = getQuoteComponent(obj),
                .trade_component = getTradeComponent(obj),
            }) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(kama_mod.KaufmanAdaptiveMovingAverage, allocator, ind) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(kama_mod.KaufmanAdaptiveMovingAverage) };
        },

        // ── tim tillson ──────────────────────────────────────────────────

        .t2_exponential_moving_average => blk: {
            if (hasKey(obj, "smoothingFactor")) {
                break :blk createWithParams(t2_mod.T2ExponentialMovingAverage, allocator, t2_mod.T2ExponentialMovingAverage.initSmoothingFactor(.{
                    .smoothing_factor = getF64(obj, "smoothingFactor", 0.1),
                    .volume_factor = getF64(obj, "volumeFactor", 0.7),
                    .bar_component = getBarComponent(obj),
                    .quote_component = getQuoteComponent(obj),
                    .trade_component = getTradeComponent(obj),
                }));
            }
            break :blk createWithParams(t2_mod.T2ExponentialMovingAverage, allocator, t2_mod.T2ExponentialMovingAverage.initLength(.{
                .length = getUsize(obj, "length", 14),
                .volume_factor = getF64(obj, "volumeFactor", 0.7),
                .bar_component = getBarComponent(obj),
                .quote_component = getQuoteComponent(obj),
                .trade_component = getTradeComponent(obj),
            }));
        },

        .t3_exponential_moving_average => blk: {
            if (hasKey(obj, "smoothingFactor")) {
                break :blk createWithParams(t3_mod.T3ExponentialMovingAverage, allocator, t3_mod.T3ExponentialMovingAverage.initSmoothingFactor(.{
                    .smoothing_factor = getF64(obj, "smoothingFactor", 0.1),
                    .volume_factor = getF64(obj, "volumeFactor", 0.7),
                    .bar_component = getBarComponent(obj),
                    .quote_component = getQuoteComponent(obj),
                    .trade_component = getTradeComponent(obj),
                }));
            }
            break :blk createWithParams(t3_mod.T3ExponentialMovingAverage, allocator, t3_mod.T3ExponentialMovingAverage.initLength(.{
                .length = getUsize(obj, "length", 14),
                .volume_factor = getF64(obj, "volumeFactor", 0.7),
                .bar_component = getBarComponent(obj),
                .quote_component = getQuoteComponent(obj),
                .trade_component = getTradeComponent(obj),
            }));
        },

        // ── tushar chande ────────────────────────────────────────────────

        .chande_momentum_oscillator => createWithAllocParams(cmo_mod.ChandeMomentumOscillator, cmo_mod.ChandeMomentumOscillatorParams, allocator, obj, .{
            .length = getUsize(obj, "length", 14),
            .bar_component = getBarComponent(obj),
            .quote_component = getQuoteComponent(obj),
            .trade_component = getTradeComponent(obj),
        }),

        .stochastic_relative_strength_index => createWithAllocParams(srsi_mod.StochasticRelativeStrengthIndex, srsi_mod.StochasticRelativeStrengthIndexParams, allocator, obj, .{
            .length = getUsize(obj, "rsiLength", 14),
            .fast_k_length = getUsize(obj, "fastKLength", 5),
            .fast_d_length = getUsize(obj, "fastDLength", 3),
            .first_is_average = getBool(obj, "firstIsAverage", false),
            .bar_component = getBarComponent(obj),
            .quote_component = getQuoteComponent(obj),
            .trade_component = getTradeComponent(obj),
        }),

        .aroon => createWithAllocParams(aroon_mod.Aroon, aroon_mod.AroonParams, allocator, obj, .{
            .length = getUsize(obj, "length", 14),
        }),

        // ── vladimir kravchuk ─────────────────────────────────────────────

        .adaptive_trend_and_cycle_filter => blk: {
            const ind = atcf_mod.AdaptiveTrendAndCycleFilter.init(allocator) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(atcf_mod.AdaptiveTrendAndCycleFilter, allocator, ind) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(atcf_mod.AdaptiveTrendAndCycleFilter) };
        },

        // ── welles wilder ────────────────────────────────────────────────

        .true_range => blk: {
            const ind = tr_mod.TrueRange.init();
            const ptr = heapAlloc(tr_mod.TrueRange, allocator, ind) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(tr_mod.TrueRange) };
        },

        .average_true_range => blk: {
            const ind = atr_mod.AverageTrueRange.init(allocator, .{
                .length = getInt(obj, "length", 14),
            }) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(atr_mod.AverageTrueRange, allocator, ind) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(atr_mod.AverageTrueRange) };
        },

        .normalized_average_true_range => blk: {
            const ind = natr_mod.NormalizedAverageTrueRange.init(allocator, .{
                .length = getInt(obj, "length", 14),
            }) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(natr_mod.NormalizedAverageTrueRange, allocator, ind) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(natr_mod.NormalizedAverageTrueRange) };
        },

        .directional_movement_minus => createWithParams(dmm_mod.DirectionalMovementMinus, allocator, dmm_mod.DirectionalMovementMinus.init(.{
            .length = getUsize(obj, "length", 14),
        })),

        .directional_movement_plus => createWithParams(dmp_mod.DirectionalMovementPlus, allocator, dmp_mod.DirectionalMovementPlus.init(.{
            .length = getUsize(obj, "length", 14),
        })),

        .directional_indicator_minus => blk: {
            const ind = dim_mod.DirectionalIndicatorMinus.init(allocator, .{
                .length = getInt(obj, "length", 14),
            }) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(dim_mod.DirectionalIndicatorMinus, allocator, ind) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(dim_mod.DirectionalIndicatorMinus) };
        },

        .directional_indicator_plus => blk: {
            const ind = dip_mod.DirectionalIndicatorPlus.init(allocator, .{
                .length = getInt(obj, "length", 14),
            }) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(dip_mod.DirectionalIndicatorPlus, allocator, ind) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(dip_mod.DirectionalIndicatorPlus) };
        },

        .directional_movement_index => blk: {
            const ind = dmx_mod.DirectionalMovementIndex.init(allocator, .{
                .length = getInt(obj, "length", 14),
            }) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(dmx_mod.DirectionalMovementIndex, allocator, ind) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(dmx_mod.DirectionalMovementIndex) };
        },

        .average_directional_movement_index => blk: {
            const ind = adx_mod.AverageDirectionalMovementIndex.init(allocator, .{
                .length = getInt(obj, "length", 14),
            }) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(adx_mod.AverageDirectionalMovementIndex, allocator, ind) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(adx_mod.AverageDirectionalMovementIndex) };
        },

        .average_directional_movement_index_rating => blk: {
            const ind = adxr_mod.AverageDirectionalMovementIndexRating.init(allocator, .{
                .length = getInt(obj, "length", 14),
            }) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(adxr_mod.AverageDirectionalMovementIndexRating, allocator, ind) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(adxr_mod.AverageDirectionalMovementIndexRating) };
        },

        .relative_strength_index => createWithParams(rsi_mod.RelativeStrengthIndex, allocator, rsi_mod.RelativeStrengthIndex.init(.{
            .length = getUsize(obj, "length", 14),
            .bar_component = getBarComponent(obj),
            .quote_component = getQuoteComponent(obj),
            .trade_component = getTradeComponent(obj),
        })),

        .parabolic_stop_and_reverse => createWithParams(psar_mod.ParabolicStopAndReverse, allocator, psar_mod.ParabolicStopAndReverse.init(.{
            .start_value = getF64(obj, "startValue", 0),
            .offset_on_reverse = getF64(obj, "offsetOnReverse", 0),
            .acceleration_init_long = getF64(obj, "accelerationInitLong", 0),
            .acceleration_long = getF64(obj, "accelerationLong", 0),
            .acceleration_max_long = getF64(obj, "accelerationMaxLong", 0),
            .acceleration_init_short = getF64(obj, "accelerationInitShort", 0),
            .acceleration_short = getF64(obj, "accelerationShort", 0),
            .acceleration_max_short = getF64(obj, "accelerationMaxShort", 0),
        })),

        // ── custom ──────────────────────────────────────────────────────

        .goertzel_spectrum => blk: {
            const p = goertzel_mod.Params{
                .length = getInt(obj, "length", 0),
                .min_period = getF64(obj, "minPeriod", 0),
                .max_period = getF64(obj, "maxPeriod", 0),
                .spectrum_resolution = getInt(obj, "spectrumResolution", 0),
                .is_first_order = getBool(obj, "isFirstOrder", false),
                .disable_spectral_dilation_compensation = getBool(obj, "disableSpectralDilationCompensation", false),
                .disable_automatic_gain_control = getBool(obj, "disableAutomaticGainControl", false),
                .automatic_gain_control_decay_factor = getF64(obj, "automaticGainControlDecayFactor", 0),
                .fixed_normalization = getBool(obj, "fixedNormalization", false),
                .bar_component = getBarComponent(obj),
                .quote_component = getQuoteComponent(obj),
                .trade_component = getTradeComponent(obj),
            };
            const ind = goertzel_mod.GoertzelSpectrum.init(allocator, p) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(goertzel_mod.GoertzelSpectrum, allocator, ind) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(goertzel_mod.GoertzelSpectrum) };
        },

        .maximum_entropy_spectrum => blk: {
            const p = maxent_mod.Params{
                .length = getInt(obj, "length", 0),
                .degree = getInt(obj, "degree", 0),
                .min_period = getF64(obj, "minPeriod", 0),
                .max_period = getF64(obj, "maxPeriod", 0),
                .spectrum_resolution = getInt(obj, "spectrumResolution", 0),
                .disable_automatic_gain_control = getBool(obj, "disableAutomaticGainControl", false),
                .automatic_gain_control_decay_factor = getF64(obj, "automaticGainControlDecayFactor", 0),
                .fixed_normalization = getBool(obj, "fixedNormalization", false),
                .bar_component = getBarComponent(obj),
                .quote_component = getQuoteComponent(obj),
                .trade_component = getTradeComponent(obj),
            };
            const ind = maxent_mod.MaximumEntropySpectrum.init(allocator, p) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(maxent_mod.MaximumEntropySpectrum, allocator, ind) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(maxent_mod.MaximumEntropySpectrum) };
        },

        .fractal_dimension_index => blk: {
            const p = fdi_mod.FractalDimensionIndexParams{
                .period = @as(usize, @intCast(if (getInt(obj, "period", 0) > 0) getInt(obj, "period", 0) else 30)),
                .bar_component = getBarComponent(obj),
                .quote_component = getQuoteComponent(obj),
                .trade_component = getTradeComponent(obj),
            };
            const ind = fdi_mod.FractalDimensionIndex.init(allocator, p) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(fdi_mod.FractalDimensionIndex, allocator, ind) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(fdi_mod.FractalDimensionIndex) };
        },

        .fractal_graph_dimension_index => blk: {
            const p = fgdi_mod.FractalGraphDimensionIndexParams{
                .period = @as(usize, @intCast(if (getInt(obj, "period", 0) > 0) getInt(obj, "period", 0) else 30)),
                .bar_component = getBarComponent(obj),
                .quote_component = getQuoteComponent(obj),
                .trade_component = getTradeComponent(obj),
            };
            const ind = fgdi_mod.FractalGraphDimensionIndex.init(allocator, p) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(fgdi_mod.FractalGraphDimensionIndex, allocator, ind) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(fgdi_mod.FractalGraphDimensionIndex) };
        },

        .fractal_adaptive_simple_moving_average => blk: {
            const p = frasma_mod.FractalAdaptiveSimpleMovingAverageParams{
                .period = @as(usize, @intCast(if (getInt(obj, "period", 0) > 0) getInt(obj, "period", 0) else 30)),
                .normal_speed = @as(usize, @intCast(if (getInt(obj, "normalSpeed", 0) > 0) getInt(obj, "normalSpeed", 0) else 20)),
                .bar_component = getBarComponent(obj),
                .quote_component = getQuoteComponent(obj),
                .trade_component = getTradeComponent(obj),
            };
            const ind = frasma_mod.FractalAdaptiveSimpleMovingAverage.init(allocator, p) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(frasma_mod.FractalAdaptiveSimpleMovingAverage, allocator, ind) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(frasma_mod.FractalAdaptiveSimpleMovingAverage) };
        },
        .fractal_adaptive_simple_moving_average_2 => blk: {
            const p = frasma2_mod.FractalAdaptiveSimpleMovingAverage2Params{
                .period = @as(usize, @intCast(if (getInt(obj, "period", 0) > 0) getInt(obj, "period", 0) else 30)),
                .normal_speed = @as(usize, @intCast(if (getInt(obj, "normalSpeed", 0) > 0) getInt(obj, "normalSpeed", 0) else 20)),
                .bar_component = getBarComponent(obj),
                .quote_component = getQuoteComponent(obj),
                .trade_component = getTradeComponent(obj),
            };
            const ind = frasma2_mod.FractalAdaptiveSimpleMovingAverage2.init(allocator, p) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(frasma2_mod.FractalAdaptiveSimpleMovingAverage2, allocator, ind) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(frasma2_mod.FractalAdaptiveSimpleMovingAverage2) };
        },
        .rescaled_fractal_adaptive_simple_moving_average => blk: {
            const p = rsfrasma_mod.RescaledFractalAdaptiveSimpleMovingAverageParams{
                .period = @as(usize, @intCast(if (getInt(obj, "period", 0) > 0) getInt(obj, "period", 0) else 64)),
                .normal_speed = @as(usize, @intCast(if (getInt(obj, "normal_speed", 0) > 0) getInt(obj, "normal_speed", 0) else 30)),
                .price_scale = getF64(obj, "price_scale", 1.0),
                .bar_component = getBarComponent(obj),
                .quote_component = getQuoteComponent(obj),
                .trade_component = getTradeComponent(obj),
            };
            const ind = rsfrasma_mod.RescaledFractalAdaptiveSimpleMovingAverage.init(allocator, p) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(rsfrasma_mod.RescaledFractalAdaptiveSimpleMovingAverage, allocator, ind) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(rsfrasma_mod.RescaledFractalAdaptiveSimpleMovingAverage) };
        },
        .fractal_bands => blk: {
            const p = fban_mod.FractalBandsParams{
                .period = @as(usize, @intCast(if (getInt(obj, "period", 0) > 0) getInt(obj, "period", 0) else 30)),
                .normal_speed = @as(usize, @intCast(if (getInt(obj, "normalSpeed", 0) > 0) getInt(obj, "normalSpeed", 0) else 20)),
                .alpha = getF64(obj, "alpha", 2.0),
                .bar_component = getBarComponent(obj),
                .quote_component = getQuoteComponent(obj),
                .trade_component = getTradeComponent(obj),
            };
            const ind = fban_mod.FractalBands.init(allocator, p) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(fban_mod.FractalBands, allocator, ind) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(fban_mod.FractalBands) };
        },
        .fractal_bands_hybride_adaptive => blk: {
            const p = fbanha_mod.FractalBandsHybrideAdaptiveParams{
                .period = @as(usize, @intCast(if (getInt(obj, "period", 0) > 0) getInt(obj, "period", 0) else 30)),
                .normal_speed_fallback = @as(usize, @intCast(if (getInt(obj, "normalSpeedFallback", 0) > 0) getInt(obj, "normalSpeedFallback", 0) else 30)),
                .alpha = getF64(obj, "alpha", 2.0),
                .nyquist = getF64(obj, "nyquist", 0.5),
                .alpha_hp = getF64(obj, "alphaHP", 0.07),
                .bar_component = getBarComponent(obj),
                .quote_component = getQuoteComponent(obj),
                .trade_component = getTradeComponent(obj),
            };
            const ind = fbanha_mod.FractalBandsHybrideAdaptive.init(allocator, p) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(fbanha_mod.FractalBandsHybrideAdaptive, allocator, ind) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(fbanha_mod.FractalBandsHybrideAdaptive) };
        },
        .fractional_bands => blk: {
            const p = fctban_mod.FractionalBandsParams{
                .period = @as(usize, @intCast(if (getInt(obj, "period", 0) > 0) getInt(obj, "period", 0) else 30)),
                .price_scale = getF64(obj, "priceScale", 1.0),
                .bar_component = getBarComponent(obj),
                .quote_component = getQuoteComponent(obj),
                .trade_component = getTradeComponent(obj),
            };
            const ind = fctban_mod.FractionalBands.init(allocator, p) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(fctban_mod.FractionalBands, allocator, ind) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(fctban_mod.FractionalBands) };
        },
        .hurst_difference => blk: {
            const p = hurdif_mod.HurstDifferenceParams{
                .period = @as(usize, @intCast(if (getInt(obj, "period", 0) > 0) getInt(obj, "period", 0) else 30)),
                .bar_component = getBarComponent(obj),
                .quote_component = getQuoteComponent(obj),
                .trade_component = getTradeComponent(obj),
            };
            const ind = hurdif_mod.HurstDifference.init(allocator, p) catch return FactoryError.IndicatorInitFailed;
            const ptr = heapAlloc(hurdif_mod.HurstDifference, allocator, ind) catch return FactoryError.OutOfMemory;
            break :blk .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(hurdif_mod.HurstDifference) };
        },

        // ── doug schaff ───────────────────────────────────────────────────
        .schaff_trend_cycle => createWithAllocParams(stc_mod.SchaffTrendCycle, stc_mod.SchaffTrendCycleParams, allocator, obj, .{
            .fast = getUsize(obj, "fast", 23),
            .slow = getUsize(obj, "slow", 50),
            .tclen = getUsize(obj, "tclen", 10),
            .factor = getF64(obj, "factor", 0.5),
            .bar_component = getBarComponent(obj),
            .quote_component = getQuoteComponent(obj),
            .trade_component = getTradeComponent(obj),
        }),

        // ── don mak ────────────────────────────────────────────────────────
        .adaptive_exponential_moving_average => createWithAllocParams(aema_mod.AdaptiveExponentialMovingAverage, aema_mod.AdaptiveExponentialMovingAverageParams, allocator, obj, .{
            .alpha_max = getF64(obj, "alphaMax", 0.5),
            .alpha_min = getF64(obj, "alphaMin", 0.05),
            .omega0 = getF64(obj, "omega0", 1.0),
            .smoothing = @as(i64, getInt(obj, "smoothing", 3)),
            .bar_component = getBarComponent(obj),
            .quote_component = getQuoteComponent(obj),
            .trade_component = getTradeComponent(obj),
        }),

        .instantaneous_sine_wave_period => createWithAllocParams(iswp_mod.InstantaneousSineWavePeriod, iswp_mod.InstantaneousSineWavePeriodParams, allocator, obj, .{
            .smoothing = @as(i64, getInt(obj, "smoothing", 0)),
            .min_period = getF64(obj, "minPeriod", 4.0),
            .max_period = getF64(obj, "maxPeriod", 50.0),
            .error_threshold = getF64(obj, "errorThreshold", 20.0),
            .dx = getF64(obj, "dx", 0.01),
            .bar_component = getBarComponent(obj),
            .quote_component = getQuoteComponent(obj),
            .trade_component = getTradeComponent(obj),
        }),

        .polynomial_fit_derivative => createWithAllocParams(pfd_mod.PolynomialFitDerivative, pfd_mod.PolynomialFitDerivativeParams, allocator, obj, .{
            .degree = getUsize(obj, "degree", 3),
            .order = getUsize(obj, "order", 1),
            .smoothing = @as(i64, getInt(obj, "smoothing", 6)),
            .bar_component = getBarComponent(obj),
            .quote_component = getQuoteComponent(obj),
            .trade_component = getTradeComponent(obj),
        }),

        .mexican_hat_wavelet => createWithAllocParams(mhw_mod.MexicanHatWavelet, mhw_mod.MexicanHatWaveletParams, allocator, obj, .{
            .band = band_blk: {
                const bi = getInt(obj, "band", 1);
                break :band_blk if (bi >= 0 and bi <= 3) @as(mhw_mod.Band, @enumFromInt(@as(u8, @intCast(bi)))) else mhw_mod.Band.mid;
            },
            .dilation = getF64(obj, "dilation", 0.0),
            .period = getF64(obj, "period", 0.0),
            .bar_component = getBarComponent(obj),
            .quote_component = getQuoteComponent(obj),
            .trade_component = getTradeComponent(obj),
        }),

        .sinc_wavelet_bandpass => createWithAllocParams(swb_mod.SincWaveletBandpass, swb_mod.SincWaveletBandpassParams, allocator, obj, .{
            .band = swb_band_blk: {
                const bi = getInt(obj, "band", 1);
                break :swb_band_blk if (bi >= 0 and bi <= 3) @as(swb_mod.Band, @enumFromInt(@as(u8, @intCast(bi)))) else swb_mod.Band.mid;
            },
            .velocity = getBool(obj, "velocity", false),
            .bar_component = getBarComponent(obj),
            .quote_component = getQuoteComponent(obj),
            .trade_component = getTradeComponent(obj),
        }),

        .modified_exponential_moving_average => createWithAllocParams(mema_mod.ModifiedExponentialMovingAverage, mema_mod.ModifiedExponentialMovingAverageParams, allocator, obj, .{
            .period = getUsize(obj, "period", 6),
            .degree = getUsize(obj, "degree", 3),
            .skip = getUsize(obj, "skip", 1),
            .bar_component = getBarComponent(obj),
            .quote_component = getQuoteComponent(obj),
            .trade_component = getTradeComponent(obj),
        }),
        .velocity_corrected_exponential_moving_average => createWithAllocParams(vcema_mod.VelocityCorrectedExponentialMovingAverage, vcema_mod.VelocityCorrectedExponentialMovingAverageParams, allocator, obj, .{
            .period = getUsize(obj, "period", 6),
            .degree = getUsize(obj, "degree", 3),
            .bar_component = getBarComponent(obj),
            .quote_component = getQuoteComponent(obj),
            .trade_component = getTradeComponent(obj),
        }),
        .polynomial_forecast => createWithAllocParams(pof_mod.PolynomialForecast, pof_mod.PolynomialForecastParams, allocator, obj, .{
            .degree = getUsize(obj, "degree", 3),
            .order = getUsize(obj, "order", 1),
            .smoothing = getUsize(obj, "smoothing", 0),
            .bar_component = getBarComponent(obj),
            .quote_component = getQuoteComponent(obj),
            .trade_component = getTradeComponent(obj),
        }),
        .parabolic_vertex => createWithParams(pvtx_mod.ParabolicVertex, allocator, pvtx_mod.ParabolicVertex.init(.{
            .bar_component = getBarComponent(obj),
            .quote_component = getQuoteComponent(obj),
            .trade_component = getTradeComponent(obj),
        })),
        .cubic_vertex => createWithParams(cvtx_mod.CubicVertex, allocator, cvtx_mod.CubicVertex.init(.{
            .bar_component = getBarComponent(obj),
            .quote_component = getQuoteComponent(obj),
            .trade_component = getTradeComponent(obj),
        })),
        .quantum_price_levels => createWithAllocParams(qpl_mod.QuantumPriceLevels, qpl_mod.QuantumPriceLevelsParams, allocator, obj, .{
            .lookback = getUsize(obj, "lookback", 2048),
            .num_levels = getUsize(obj, "numLevels", 21),
            .num_bins = getUsize(obj, "numBins", 100),
            .scale_factor = getF64(obj, "scaleFactor", 0.21),
            .bar_component = getBarComponent(obj),
            .quote_component = getQuoteComponent(obj),
            .trade_component = getTradeComponent(obj),
        }),
        .moving_mini_max => createWithAllocParams(mmm_mod.MovingMiniMax, mmm_mod.MovingMiniMaxParams, allocator, obj, .{
            .m = getUsize(obj, "m", 5),
            .n = getUsize(obj, "n", 50),
            .num_extrema = getUsize(obj, "numExtrema", 3),
            .bar_component = getBarComponent(obj),
            .quote_component = getQuoteComponent(obj),
            .trade_component = getTradeComponent(obj),
        }),

        // ── william blau ───────────────────────────────────────────────────
        .true_strength_index => createWithAllocParams(tsi_mod.TrueStrengthIndex, tsi_mod.TrueStrengthIndexParams, allocator, obj, .{
            .q = getUsize(obj, "q", 2),
            .r = getUsize(obj, "r", 20),
            .s = getUsize(obj, "s", 5),
            .u = getUsize(obj, "u", 3),
            .ul = getUsize(obj, "ul", 3),
            .bar_component = getBarComponent(obj),
            .quote_component = getQuoteComponent(obj),
            .trade_component = getTradeComponent(obj),
        }),
        .ergodic_oscillator => createWithAllocParams(ergodic_mod.ErgodicOscillator, ergodic_mod.ErgodicOscillatorParams, allocator, obj, .{
            .q = getUsize(obj, "q", 2),
            .r = getUsize(obj, "r", 20),
            .s = getUsize(obj, "s", 5),
            .u = getUsize(obj, "u", 3),
            .ul = getUsize(obj, "ul", 3),
            .bar_component = getBarComponent(obj),
            .quote_component = getQuoteComponent(obj),
            .trade_component = getTradeComponent(obj),
        }),
        .mean_deviation_index => createWithParams(mdi_mod.MeanDeviationIndex, allocator, mdi_mod.MeanDeviationIndex.init(.{
            .r = getUsize(obj, "r", 20),
            .s = getUsize(obj, "s", 5),
            .u = getUsize(obj, "u", 3),
            .ul = getUsize(obj, "ul", 3),
            .bar_component = getBarComponent(obj),
            .quote_component = getQuoteComponent(obj),
            .trade_component = getTradeComponent(obj),
        })),
        .macd_index => createWithParams(macdi_mod.MacdIndex, allocator, macdi_mod.MacdIndex.init(.{
            .r = getUsize(obj, "r", 20),
            .s = getUsize(obj, "s", 5),
            .u = getUsize(obj, "u", 3),
            .ul = getUsize(obj, "ul", 3),
            .bar_component = getBarComponent(obj),
            .quote_component = getQuoteComponent(obj),
            .trade_component = getTradeComponent(obj),
        })),
        .double_smoothed_momenta => createWithAllocParams(dm_mod.DoubleSmoothedMomenta, dm_mod.DoubleSmoothedMomentaParams, allocator, obj, .{
            .a = getUsize(obj, "a", 2),
            .y = getUsize(obj, "y", 2),
            .z = getUsize(obj, "z", 14),
            .bar_component = getBarComponent(obj),
            .quote_component = getQuoteComponent(obj),
            .trade_component = getTradeComponent(obj),
        }),
        .candlestick_momentum_index => createWithParams(cmi_mod.CandlestickMomentumIndex, allocator, cmi_mod.CandlestickMomentumIndex.init(.{
            .r = getUsize(obj, "r", 20),
            .s = getUsize(obj, "s", 5),
            .u = getUsize(obj, "u", 3),
            .ul = getUsize(obj, "ul", 3),
        })),
        .candlestick_strength_index => createWithParams(csi_mod.CandlestickStrengthIndex, allocator, csi_mod.CandlestickStrengthIndex.init(.{
            .r = getUsize(obj, "r", 20),
            .s = getUsize(obj, "s", 5),
            .u = getUsize(obj, "u", 3),
            .ul = getUsize(obj, "ul", 3),
        })),
        .stochastic_momentum_index => createWithAllocParams(smi_mod.StochasticMomentumIndex, smi_mod.StochasticMomentumIndexParams, allocator, obj, .{
            .q = getUsize(obj, "q", 5),
            .r = getUsize(obj, "r", 20),
            .s = getUsize(obj, "s", 5),
            .u = getUsize(obj, "u", 3),
            .ul = getUsize(obj, "ul", 3),
        }),
        .double_smoothed_stochastic => createWithAllocParams(dss_mod.DoubleSmoothedStochastic, dss_mod.DoubleSmoothedStochasticParams, allocator, obj, .{
            .q = getUsize(obj, "q", 5),
            .r = getUsize(obj, "r", 7),
            .s = getUsize(obj, "s", 3),
            .g = getUsize(obj, "g", 3),
        }),
        .directional_trend_index => createWithAllocParams(dti_mod.DirectionalTrendIndex, dti_mod.DirectionalTrendIndexParams, allocator, obj, .{
            .q = getUsize(obj, "q", 2),
            .r = getUsize(obj, "r", 20),
            .s = getUsize(obj, "s", 5),
            .u = getUsize(obj, "u", 3),
            .ul = getUsize(obj, "ul", 3),
        }),
        .tick_volume_indicator => createWithParams(tvi_mod.TickVolumeIndicator, allocator, tvi_mod.TickVolumeIndicator.init(.{
            .r = getUsize(obj, "r", 12),
            .s = getUsize(obj, "s", 12),
            .u = getUsize(obj, "u", 1),
        })),
        .slope_divergence_tsi_filter => createWithAllocParams(sdtsi_mod.SlopeDivergenceTsiFilter, sdtsi_mod.SlopeDivergenceTsiFilterParams, allocator, obj, .{
            .q = getUsize(obj, "q", 2),
            .r = getUsize(obj, "r", 32),
            .s = getUsize(obj, "s", 32),
            .u = getUsize(obj, "u", 7),
            .x = getUsize(obj, "x", 32),
            .y = getUsize(obj, "y", 7),
            .bar_component = getBarComponent(obj),
            .quote_component = getQuoteComponent(obj),
            .trade_component = getTradeComponent(obj),
        }),
        .adx_type_filter => createWithAllocParams(atf_mod.AdxTypeFilter, atf_mod.AdxTypeFilterParams, allocator, obj, .{
            .source = std.enums.fromInt(atf_mod.AdxTypeFilterSource, getInt(obj, "source", 0)) orelse
                return FactoryError.IndicatorInitFailed,
            .q = getUsize(obj, "q", 0),
            .r = getUsize(obj, "r", 32),
            .s = getUsize(obj, "s", 32),
            .bar_component = getBarComponent(obj),
            .quote_component = getQuoteComponent(obj),
            .trade_component = getTradeComponent(obj),
        }),
        .nonambiguous_trend_filter => createWithAllocParams(ntf_mod.NonambiguousTrendFilter, ntf_mod.NonambiguousTrendFilterParams, allocator, obj, .{
            .base = std.enums.fromInt(ntf_mod.NonambiguousTrendFilterBase, getInt(obj, "base", 0)) orelse
                return FactoryError.IndicatorInitFailed,
            .q = getUsize(obj, "q", 0),
            .r = getUsize(obj, "r", 0),
            .s = getUsize(obj, "s", 0),
            .u = getUsize(obj, "u", 0),
            .bar_component = getBarComponent(obj),
            .quote_component = getQuoteComponent(obj),
            .trade_component = getTradeComponent(obj),
        }),
    };
}

// ── Generic construction helpers ────────────────────────────────────────────

/// For indicators with `init(allocator, params)` pattern (Pattern A with named params).
fn createWithAllocParams(
    comptime T: type,
    comptime P: type,
    allocator: std.mem.Allocator,
    _: ObjectMap,
    params: P,
) FactoryError!FactoryResult {
    const ind = T.init(allocator, params) catch return FactoryError.IndicatorInitFailed;
    const ptr = heapAlloc(T, allocator, ind) catch return FactoryError.OutOfMemory;
    return .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(T) };
}

test "SWACON factory applies defaults and validates overrides" {
    const testing = std.testing;
    const allocator = testing.allocator;
    const id = Identifier.swami_convolution;
    try testing.expectEqualStrings("swamiConvolution", id.asStr());
    try testing.expectEqual(id, Identifier.fromStr("swamiConvolution").?);
    const defaults = try create(allocator, id, "{}");
    defer defaults.deinit(allocator);
    var metadata: metadata_mod.Metadata = undefined;
    defaults.indicator.metadata(&metadata);
    try testing.expectEqualStrings("swacon(3, 48, 40, 80)", metadata.mnemonic);
    const configured = try create(allocator, id, "{\"maxPeriod\":3,\"shortestCyclePeriod\":10.5}");
    defer configured.deinit(allocator);
    configured.indicator.metadata(&metadata);
    try testing.expectEqualStrings("swacon(3, 3, 10.5, 80)", metadata.mnemonic);
    for ([_][]const u8{
        "{\"minPeriod\":2}",
        "{\"minPeriod\":true}",
        "{\"maxPeriod\":3.5}",
        "{\"maxPeriod\":null}",
        "{\"minPeriod\":5,\"maxPeriod\":3}",
        "{\"shortestCyclePeriod\":1}",
        "{\"longestCyclePeriod\":40}",
        "{\"shortestCyclePeriod\":2,\"longestCyclePeriod\":2.5}",
        "{\"longestCyclePeriod\":1e300}",
        "{\"barComponent\":255}",
        "{\"unknown\":0}",
    }) |invalid| try testing.expectError(error.InvalidParams, create(allocator, id, invalid));
}

test "SWAMAM factory applies defaults and validates overrides" {
    const testing = std.testing;
    const allocator = testing.allocator;
    const id = Identifier.swami_market_mode;
    try testing.expectEqualStrings("swamiMarketMode", id.asStr());
    try testing.expectEqual(id, Identifier.fromStr("swamiMarketMode").?);
    var metadata: metadata_mod.Metadata = undefined;
    const defaults = try create(allocator, id, "{}");
    defer defaults.deinit(allocator);
    defaults.indicator.metadata(&metadata);
    try testing.expectEqualStrings("swamam(4, 48, 0.25, 0.25, 50, hl/2)", metadata.mnemonic);
    const configured = try create(allocator, id,
        "{\"maxPeriod\":5,\"delta\":0.1,\"fraction\":0.5,\"peakAverageLength\":2}");
    defer configured.deinit(allocator);
    configured.indicator.metadata(&metadata);
    try testing.expectEqualStrings("swamam(4, 5, 0.1, 0.5, 2, hl/2)", metadata.mnemonic);
    for ([_][]const u8{
        "{\"minPeriod\":2}",
        "{\"minPeriod\":true}",
        "{\"maxPeriod\":3}",
        "{\"maxPeriod\":5.5}",
        "{\"peakAverageLength\":0}",
        "{\"peakAverageLength\":1.5}",
        "{\"delta\":0}",
        "{\"delta\":0.5}",
        "{\"delta\":1e-20}",
        "{\"fraction\":0}",
        "{\"fraction\":-1}",
        "{\"fraction\":null}",
        "{\"barComponent\":255}",
        "{\"unknown\":0}",
    }) |invalid| try testing.expectError(error.InvalidParams, create(allocator, id, invalid));
}

test "SWASW factory applies defaults and validates overrides" {
    const testing = std.testing;
    const allocator = testing.allocator;
    const id = Identifier.swami_swing_wave;
    try testing.expectEqualStrings("swamiSwingWave", id.asStr());
    try testing.expectEqual(id, Identifier.fromStr("swamiSwingWave").?);
    for ([_]struct { input: []const u8, expected: []const u8 }{
        .{ .input = "{}", .expected = "swasw(8, 40, 0.1)" },
        .{ .input = "{\"maxPeriod\":12,\"delta\":0.25,\"barComponent\":1}", .expected = "swasw(8, 12, 0.25, h)" },
    }) |example| {
        const result = try create(allocator, id, example.input);
        defer result.deinit(allocator);
        var metadata: metadata_mod.Metadata = undefined;
        result.indicator.metadata(&metadata);
        try testing.expectEqual(id, metadata.identifier);
        try testing.expectEqualStrings(example.expected, metadata.mnemonic);
    }
    for ([_][]const u8{
        "{\"minPeriod\":2}",
        "{\"minPeriod\":true}",
        "{\"maxPeriod\":7}",
        "{\"maxPeriod\":9.5}",
        "{\"maxPeriod\":null}",
        "{\"delta\":0}",
        "{\"delta\":1}",
        "{\"delta\":1e-20}",
        "{\"delta\":null}",
        "{\"barComponent\":255}",
        "{\"unknown\":0}",
    }) |invalid| try testing.expectError(error.InvalidParams, create(allocator, id, invalid));
}

test "RSIH factory applies defaults and validates overrides" {
    const testing = std.testing;
    const Metadata = @import("../core/metadata.zig").Metadata;
    const allocator = testing.allocator;
    const id = Identifier.rsi_hann;
    try testing.expectEqualStrings("rsiHann", id.asStr());
    try testing.expectEqual(id, Identifier.fromStr("rsiHann").?);
    const defaults = try create(allocator, id, "{}");
    defer defaults.deinit(allocator);
    var metadata: Metadata = undefined;
    defaults.indicator.metadata(&metadata);
    try testing.expectEqualStrings("rsih(14)", metadata.mnemonic);
    const configured = try create(allocator, id,
        \\{"length":1,"barComponent":0,"quoteComponent":0,"tradeComponent":1}
    );
    defer configured.deinit(allocator);
    configured.indicator.metadata(&metadata);
    try testing.expectEqualStrings("rsih(1, o, b, v)", metadata.mnemonic);
    for ([_][]const u8{
        "{\"length\":0}", "{\"length\":-1}", "{\"length\":1.5}",
        "{\"length\":true}", "{\"length\":null}", "{\"length\":\"14\"}",
    }) |input| try testing.expectError(error.InvalidParams, create(allocator, id, input));
}

test "RSIN factory applies defaults and validates overrides" {
    const testing = std.testing;
    const Metadata = @import("../core/metadata.zig").Metadata;
    const allocator = testing.allocator;
    const id = Identifier.rsi_net;
    try testing.expectEqualStrings("rsiNet", id.asStr());
    try testing.expectEqual(id, Identifier.fromStr("rsiNet").?);
    const defaults = try create(allocator, id, "{}");
    defer defaults.deinit(allocator);
    var metadata: Metadata = undefined;
    defaults.indicator.metadata(&metadata);
    try testing.expectEqualStrings("rsin(14, 14)", metadata.mnemonic);
    const configured = try create(allocator, id, "{\"rsiLength\":1,\"netLength\":2,\"barComponent\":0,\"quoteComponent\":0,\"tradeComponent\":1}");
    defer configured.deinit(allocator);
    configured.indicator.metadata(&metadata);
    try testing.expectEqualStrings("rsin(1, 2, o, b, v)", metadata.mnemonic);
    for ([_][]const u8{
        "{\"rsiLength\":0}", "{\"rsiLength\":-1}", "{\"rsiLength\":1.5}", "{\"rsiLength\":true}",
        "{\"netLength\":1}", "{\"netLength\":101}", "{\"netLength\":null}", "{\"netLength\":\"14\"}",
    }) |input| try testing.expectError(error.InvalidParams, create(allocator, id, input));
}

test "RORSI factory applies defaults and validates overrides" {
    const testing = std.testing;
    const Metadata = @import("../core/metadata.zig").Metadata;
    const allocator = testing.allocator;
    const id = Identifier.rocket_rsi;
    try testing.expectEqualStrings("rocketRsi", id.asStr());
    try testing.expectEqual(id, Identifier.fromStr("rocketRsi").?);
    const defaults = try create(allocator, id, "{}");
    defer defaults.deinit(allocator);
    var metadata: Metadata = undefined;
    defaults.indicator.metadata(&metadata);
    try testing.expectEqualStrings("rorsi(8, 10)", metadata.mnemonic);
    const configured = try create(allocator, id, "{\"smoothLength\":8.5,\"rsiLength\":2,\"barComponent\":0}");
    defer configured.deinit(allocator);
    configured.indicator.metadata(&metadata);
    try testing.expectEqualStrings("rorsi(8.5, 2, o)", metadata.mnemonic);
    for ([_][]const u8{
        "{\"smoothLength\":2.9}", "{\"smoothLength\":1e300}", "{\"smoothLength\":true}",
        "{\"rsiLength\":0}",      "{\"rsiLength\":-1}",       "{\"rsiLength\":1.5}",
        "{\"rsiLength\":null}",   "{\"unknown\":1}",
    }) |input| try testing.expectError(error.InvalidParams, create(allocator, id, input));
}

test "MYRSI factory applies defaults and validates overrides" {
    const testing = std.testing;
    const Metadata = @import("../core/metadata.zig").Metadata;
    const allocator = testing.allocator;
    const id = Identifier.my_rsi;
    try testing.expectEqualStrings("myRsi", id.asStr());
    try testing.expectEqual(id, Identifier.fromStr("myRsi").?);
    const defaults = try create(allocator, id, "{}");
    defer defaults.deinit(allocator);
    var metadata: Metadata = undefined;
    defaults.indicator.metadata(&metadata);
    try testing.expectEqualStrings("myrsi(8, 10)", metadata.mnemonic);
    const configured = try create(allocator, id, "{\"smoothLength\":8.5,\"rsiLength\":2,\"barComponent\":0}");
    defer configured.deinit(allocator);
    configured.indicator.metadata(&metadata);
    try testing.expectEqualStrings("myrsi(8.5, 2, o)", metadata.mnemonic);
    for ([_][]const u8{
        "{\"smoothLength\":2.9}", "{\"smoothLength\":1e300}", "{\"smoothLength\":true}",
        "{\"rsiLength\":0}",      "{\"rsiLength\":-1}",       "{\"rsiLength\":1.5}",
        "{\"rsiLength\":null}",   "{\"unknown\":1}",
    }) |input| try testing.expectError(error.InvalidParams, create(allocator, id, input));
}

test "MODRSI factory applies defaults and validates overrides" {
    const testing = std.testing;
    const Metadata = @import("../core/metadata.zig").Metadata;
    const allocator = testing.allocator;
    const id = Identifier.modified_relative_strength_index;
    try testing.expectEqualStrings("modifiedRelativeStrengthIndex", id.asStr());
    try testing.expectEqual(id, Identifier.fromStr("modifiedRelativeStrengthIndex").?);
    const defaults = try create(allocator, id, "{}");
    defer defaults.deinit(allocator);
    var metadata: Metadata = undefined;
    defaults.indicator.metadata(&metadata);
    try testing.expectEqualStrings("modrsi(10, 48, 10)", metadata.mnemonic);
    const configured = try create(allocator, id, "{\"length\":2,\"highpassPeriod\":24.5,\"smoothingPeriod\":10.5,\"barComponent\":0}");
    defer configured.deinit(allocator);
    configured.indicator.metadata(&metadata);
    try testing.expectEqualStrings("modrsi(2, 24.5, 10.5, o)", metadata.mnemonic);
    for ([_][]const u8{
        "{\"length\":0}",
        "{\"length\":-1}",
        "{\"length\":1.5}",
        "{\"length\":null}",
        "{\"highpassPeriod\":4.9}",
        "{\"highpassPeriod\":true}",
        "{\"smoothingPeriod\":1.9}",
        "{\"smoothingPeriod\":1e300}",
        "{\"unknown\":1}",
    }) |input| try testing.expectError(error.InvalidParams, create(allocator, id, input));
}

test "ADARSI factory applies defaults and validates overrides" {
    const testing = std.testing;
    const Metadata = @import("../core/metadata.zig").Metadata;
    const allocator = testing.allocator;
    const id = Identifier.adaptive_relative_strength_index;
    try testing.expectEqualStrings("adaptiveRelativeStrengthIndex", id.asStr());
    try testing.expectEqual(id, Identifier.fromStr("adaptiveRelativeStrengthIndex").?);
    const defaults = try create(allocator, id, "{}");
    defer defaults.deinit(allocator);
    var meta: Metadata = undefined;
    defaults.indicator.metadata(&meta);
    try testing.expectEqualStrings("adarsi(10, 48, 3, 48, 10)", meta.mnemonic);
    const custom = try create(allocator, id, "{\"averagingLength\":0,\"smoothingPeriod\":10.5}");
    defer custom.deinit(allocator);
    custom.indicator.metadata(&meta);
    try testing.expectEqualStrings("adarsi(10, 48, 0, 48, 10.5)", meta.mnemonic);
    for ([_][]const u8{
        "{\"minPeriod\":5}", "{\"maxPeriod\":9}", "{\"averagingLength\":1}",
        "{\"averagingLength\":true}", "{\"highpassPeriod\":4}", "{\"highpassPeriod\":1e308}",
        "{\"smoothingPeriod\":1}", "{\"smoothingPeriod\":null}", "{\"barComponent\":99}",
        "{\"unknown\":1}",
    }) |input| try testing.expectError(error.InvalidParams, create(allocator, id, input));
}

test "ADASTO factory applies defaults and validates overrides" {
    const testing = std.testing;
    const Metadata = @import("../core/metadata.zig").Metadata;
    const allocator = testing.allocator;
    const id = Identifier.adaptive_stochastic;
    try testing.expectEqualStrings("adaptiveStochastic", id.asStr());
    try testing.expectEqual(id, Identifier.fromStr("adaptiveStochastic").?);
    const defaults = try create(allocator, id, "{}");
    defer defaults.deinit(allocator);
    var meta: Metadata = undefined;
    defaults.indicator.metadata(&meta);
    try testing.expectEqualStrings("adasto(10, 48, 3, 48, 10)", meta.mnemonic);
    const custom = try create(allocator, id, "{\"averagingLength\":0,\"smoothingPeriod\":10.5}");
    defer custom.deinit(allocator);
    custom.indicator.metadata(&meta);
    try testing.expectEqualStrings("adasto(10, 48, 0, 48, 10.5)", meta.mnemonic);
    for ([_][]const u8{
        "{\"minPeriod\":5}", "{\"maxPeriod\":9}", "{\"averagingLength\":1}",
        "{\"averagingLength\":true}", "{\"highpassPeriod\":4}", "{\"highpassPeriod\":1e308}",
        "{\"smoothingPeriod\":1}", "{\"smoothingPeriod\":null}", "{\"barComponent\":99}",
        "{\"unknown\":1}",
    }) |input| try testing.expectError(error.InvalidParams, create(allocator, id, input));
}

test "ADABPI factory applies defaults and validates overrides" {
    const testing = std.testing;
    const Metadata = @import("../core/metadata.zig").Metadata;
    const allocator = testing.allocator;
    const id = Identifier.adaptive_band_pass_indicator;
    try testing.expectEqualStrings("adaptiveBandPassIndicator", id.asStr());
    try testing.expectEqual(id, Identifier.fromStr(id.asStr()).?);
    const defaults = try create(allocator, id, "{}");
    defer defaults.deinit(allocator);
    var metadata: Metadata = undefined;
    defaults.indicator.metadata(&metadata);
    try testing.expectEqualStrings("adabpi(10, 48, 3, 48, 10, 0.3)", metadata.mnemonic);
    const custom = try create(allocator, id, "{\"averagingLength\":0,\"smoothingPeriod\":10.5,\"bandwidth\":0.1}");
    defer custom.deinit(allocator);
    custom.indicator.metadata(&metadata);
    try testing.expectEqualStrings("adabpi(10, 48, 0, 48, 10.5, 0.1)", metadata.mnemonic);
    try testing.expectEqual(4, metadata.outputs_len);
    for ([_][]const u8{
        "{\"bandwidth\":0}",     "{\"bandwidth\":2.25}", "{\"bandwidth\":1e-10}",
        "{\"bandwidth\":null}",  "{\"bandwidth\":true}", "{\"bandwidth\":\"0.1\"}",
        "{\"barComponent\":99}", "{\"unknown\":1}",
    }) |params| try testing.expectError(error.InvalidParams, create(allocator, id, params));
}

test "ADACCI factory applies defaults and validates overrides" {
    const testing = std.testing;
    const Metadata = @import("../core/metadata.zig").Metadata;
    const allocator = testing.allocator;
    const id = Identifier.adaptive_commodity_channel_index;
    try testing.expectEqualStrings("adaptiveCommodityChannelIndex", id.asStr());
    try testing.expectEqual(id, Identifier.fromStr("adaptiveCommodityChannelIndex").?);
    const defaults = try create(allocator, id, "{}");
    defer defaults.deinit(allocator);
    var meta: Metadata = undefined;
    defaults.indicator.metadata(&meta);
    try testing.expectEqualStrings("adacci(10, 48, 3, 48, 10)", meta.mnemonic);
    const custom = try create(allocator, id, "{\"averagingLength\":0,\"smoothingPeriod\":10.5}");
    defer custom.deinit(allocator);
    custom.indicator.metadata(&meta);
    try testing.expectEqualStrings("adacci(10, 48, 0, 48, 10.5)", meta.mnemonic);
    for ([_][]const u8{
        "{\"minPeriod\":5}", "{\"maxPeriod\":9}", "{\"averagingLength\":1}",
        "{\"averagingLength\":true}", "{\"highpassPeriod\":4}", "{\"highpassPeriod\":1e308}",
        "{\"smoothingPeriod\":1}", "{\"smoothingPeriod\":null}", "{\"barComponent\":99}",
        "{\"unknown\":1}",
    }) |input| try testing.expectError(error.InvalidParams, create(allocator, id, input));
}

test "SWAARO factory applies defaults and validates overrides" {
    const testing = std.testing;
    const allocator = testing.allocator;
    const id = Identifier.swami_aroon;
    try testing.expectEqualStrings("swamiAroon", id.asStr());
    try testing.expectEqual(id, Identifier.fromStr(id.asStr()).?);
    for ([_]struct { input: []const u8, expected: []const u8 }{
        .{ .input = "{}", .expected = "swaaro(8, 48)" },
        .{ .input = "{\"minPeriod\":4,\"maxPeriod\":4}", .expected = "swaaro(4, 4)" },
        .{ .input = "{\"maxPeriod\":60}", .expected = "swaaro(8, 60)" },
    }) |test_case| {
        const instance = try create(allocator, id, test_case.input);
        defer instance.deinit(allocator);
        var meta: metadata_mod.Metadata = undefined;
        instance.indicator.metadata(&meta);
        try testing.expectEqualStrings(test_case.expected, meta.mnemonic);
    }
    for ([_][]const u8{
        "{\"minPeriod\":3}", "{\"maxPeriod\":61}", "{\"maxPeriod\":7}",
        "{\"minPeriod\":4.5}", "{\"minPeriod\":true}", "{\"maxPeriod\":null}", "{\"unknown\":1}",
    }) |input| try testing.expectError(error.InvalidParams, create(allocator, id, input));
}

test "SWACCI factory applies defaults and validates overrides" {
    const testing = std.testing;
    const Metadata = @import("../core/metadata.zig").Metadata;
    const allocator = testing.allocator;
    const id = Identifier.swami_commodity_channel_index;
    try testing.expectEqualStrings("swamiCommodityChannelIndex", id.asStr());
    try testing.expectEqual(id, Identifier.fromStr(id.asStr()).?);
    const defaults = try create(allocator, id, "{}");
    defer defaults.deinit(allocator);
    var meta: Metadata = undefined;
    defaults.indicator.metadata(&meta);
    try testing.expectEqualStrings("swacci(12, 48, 0.33)", meta.mnemonic);
    const custom = try create(allocator, id, "{\"minPeriod\":2,\"maxPeriod\":4,\"alpha\":0.5}");
    defer custom.deinit(allocator);
    custom.indicator.metadata(&meta);
    try testing.expectEqualStrings("swacci(2, 4, 0.5)", meta.mnemonic);
    for ([_][]const u8{
        "{\"minPeriod\":1}",    "{\"maxPeriod\":2}", "{\"minPeriod\":2.5}",
        "{\"minPeriod\":true}", "{\"alpha\":0}",     "{\"alpha\":1.1}",
        "{\"alpha\":null}",     "{\"alpha\":true}",  "{\"unknown\":1}",
        "{\"minPeriod\":2,\"maxPeriod\":258}",
    }) |input| try testing.expectError(error.InvalidParams, create(allocator, id, input));
}

test "SWARSI factory applies variant defaults and validates overrides" {
    const testing = std.testing;
    const Metadata = @import("../core/metadata.zig").Metadata;
    const allocator = testing.allocator;
    const id = Identifier.swami_relative_strength_index;
    try testing.expectEqualStrings("swamiRelativeStrengthIndex", id.asStr());
    try testing.expectEqual(id, Identifier.fromStr(id.asStr()).?);
    for ([_]struct { input: []const u8, expected: []const u8 }{
        .{ .input = "{}", .expected = "swarsi(2013, 5, 48, 10, 48)" },
        .{ .input = "{\"variant\":\"classic_2012\"}", .expected = "swarsi(2012, 12, 48, 0.33, 4)" },
        .{ .input = "{\"minPeriod\":1,\"maxPeriod\":2,\"shortestCyclePeriod\":10.5}", .expected = "swarsi(2013, 1, 2, 10.5, 48)" },
    }) |item| {
        const instance = try create(allocator, id, item.input);
        defer instance.deinit(allocator);
        var metadata: Metadata = undefined;
        instance.indicator.metadata(&metadata);
        try testing.expectEqualStrings(item.expected, metadata.mnemonic);
    }
    for ([_][]const u8{
        "{\"variant\":\"unknown\"}", "{\"minPeriod\":0}", "{\"maxPeriod\":4.5}",
        "{\"maxPeriod\":null}", "{\"alpha\":0.5}", "{\"variant\":\"classic_2012\",\"shortestCyclePeriod\":9}",
        "{\"unknown\":1}",
    }) |input| try testing.expectError(error.InvalidParams, create(allocator, id, input));
}

test "SWASTO factory applies variant defaults and validates overrides" {
    const testing = std.testing;
    const Metadata = @import("../core/metadata.zig").Metadata;
    const allocator = testing.allocator;
    const id = Identifier.swami_stochastic;
    try testing.expectEqualStrings("swamiStochastic", id.asStr());
    try testing.expectEqual(id, Identifier.fromStr(id.asStr()).?);
    for ([_]struct { input: []const u8, expected: []const u8 }{
        .{ .input = "{}", .expected = "swasto(2013, 5, 48, 10, 48)" },
        .{ .input = "{\"variant\":\"classic_2012\"}", .expected = "swasto(2012, 6, 48, 0.5, 0.2)" },
        .{ .input = "{\"minPeriod\":2,\"maxPeriod\":2,\"shortestCyclePeriod\":10.5}", .expected = "swasto(2013, 2, 2, 10.5, 48)" },
    }) |item| {
        const instance = try create(allocator, id, item.input);
        defer instance.deinit(allocator);
        var metadata: Metadata = undefined;
        instance.indicator.metadata(&metadata);
        try testing.expectEqualStrings(item.expected, metadata.mnemonic);
    }
    for ([_][]const u8{
        "{\"variant\":\"unknown\"}", "{\"minPeriod\":1}", "{\"maxPeriod\":4.5}",
        "{\"maxPeriod\":null}", "{\"outputAlpha\":0.7}", "{\"variant\":\"classic_2012\",\"shortestCyclePeriod\":9}",
        "{\"unknown\":1}",
    }) |input| try testing.expectError(error.InvalidParams, create(allocator, id, input));
}

test "FARSI factory applies defaults and validates overrides" {
    const testing = std.testing;
    const Metadata = @import("../core/metadata.zig").Metadata;
    const allocator = testing.allocator;
    const id = Identifier.fisher_adaptive_relative_strength_index;
    try testing.expectEqualStrings("fisherAdaptiveRelativeStrengthIndex", id.asStr());
    try testing.expectEqual(id, Identifier.fromStr("fisherAdaptiveRelativeStrengthIndex").?);
    const defaults = try create(allocator, id, "{}");
    defer defaults.deinit(allocator);
    var meta: Metadata = undefined;
    defaults.indicator.metadata(&meta);
    try testing.expectEqualStrings("farsi(10, 48, 3, 48, 10)", meta.mnemonic);
    const custom = try create(allocator, id, "{\"averagingLength\":0,\"smoothingPeriod\":10.5}");
    defer custom.deinit(allocator);
    custom.indicator.metadata(&meta);
    try testing.expectEqualStrings("farsi(10, 48, 0, 48, 10.5)", meta.mnemonic);
    for ([_][]const u8{
        "{\"minPeriod\":5}", "{\"maxPeriod\":9}", "{\"averagingLength\":1}",
        "{\"averagingLength\":true}", "{\"highpassPeriod\":4}", "{\"highpassPeriod\":1e308}",
        "{\"smoothingPeriod\":1}", "{\"smoothingPeriod\":null}", "{\"barComponent\":99}",
        "{\"unknown\":1}",
    }) |input| try testing.expectError(error.InvalidParams, create(allocator, id, input));
}

test "IFAST factory applies defaults and validates overrides" {
    const testing = std.testing;
    const Metadata = @import("../core/metadata.zig").Metadata;
    const allocator = testing.allocator;
    const id = Identifier.inverse_fisher_adaptive_stochastic;
    try testing.expectEqualStrings("inverseFisherAdaptiveStochastic", id.asStr());
    try testing.expectEqual(id, Identifier.fromStr("inverseFisherAdaptiveStochastic").?);
    const defaults = try create(allocator, id, "{}");
    defer defaults.deinit(allocator);
    var meta: Metadata = undefined;
    defaults.indicator.metadata(&meta);
    try testing.expectEqualStrings("ifast(10, 48, 3, 48, 10)", meta.mnemonic);
    const custom = try create(allocator, id, "{\"averagingLength\":0,\"smoothingPeriod\":10.5}");
    defer custom.deinit(allocator);
    custom.indicator.metadata(&meta);
    try testing.expectEqualStrings("ifast(10, 48, 0, 48, 10.5)", meta.mnemonic);
    for ([_][]const u8{
        "{\"minPeriod\":5}", "{\"maxPeriod\":9}", "{\"averagingLength\":1}",
        "{\"averagingLength\":true}", "{\"highpassPeriod\":4}", "{\"highpassPeriod\":1e308}",
        "{\"smoothingPeriod\":1}", "{\"smoothingPeriod\":null}", "{\"barComponent\":99}",
        "{\"unknown\":1}",
    }) |input| try testing.expectError(error.InvalidParams, create(allocator, id, input));
}

fn dmhAllocationScenario(allocator: std.mem.Allocator) !void {
    const result = try create(allocator, .directional_movement_hann, "{\"length\":2}");
    defer result.deinit(allocator);
}

test "directional movement hann factory defaults, overrides, and invalid parameters" {
    const testing = std.testing;
    const allocator = testing.allocator;
    const id = Identifier.directional_movement_hann;
    try testing.expectEqualStrings("directionalMovementHann", id.asStr());
    try testing.expectEqual(id, Identifier.fromStr(id.asStr()).?);
    for ([_]struct { params: []const u8, mnemonic: []const u8, description: []const u8 }{
        .{ .params = "{}", .mnemonic = "dmh(14)", .description = "Directional Movement using Hann Windowing (DMH) dmh(14)" },
        .{ .params = "{\"length\":2}", .mnemonic = "dmh(2)", .description = "Directional Movement using Hann Windowing (DMH) dmh(2)" },
    }) |case| {
        const result = try create(allocator, id, case.params);
        defer result.deinit(allocator);
        var meta: metadata_mod.Metadata = undefined;
        result.indicator.metadata(&meta);
        try testing.expectEqual(id, meta.identifier);
        try testing.expectEqualStrings(case.mnemonic, meta.mnemonic);
        try testing.expectEqualStrings(case.description, meta.description);
        try testing.expectEqual(1, meta.outputs_len);
        try testing.expectEqual(.scalar, meta.outputs_buf[0].shape);
        try testing.expectEqual(@intFromEnum(dmh_mod.DirectionalMovementHannOutput.value), meta.outputs_buf[0].kind);
        try testing.expectEqualStrings(case.mnemonic, meta.outputs_buf[0].mnemonic);
    }
    for ([_][]const u8{
        "{\"length\":0}", "{\"length\":-1}", "{\"length\":1.5}", "{\"length\":true}",
        "{\"length\":null}", "{\"length\":\"14\"}", "{\"barComponent\":1}",
    }) |invalid| try testing.expectError(error.InvalidParams, create(allocator, id, invalid));
    try testing.checkAllAllocationFailures(allocator, dmhAllocationScenario, .{});
}

test "inverse fisher cyber cycle factory defaults, overrides, and invalid parameters" {
    const testing = std.testing;
    const allocator = testing.allocator;
    const id = Identifier.inverse_fisher_cyber_cycle;
    try testing.expectEqualStrings("inverseFisherCyberCycle", id.asStr());
    try testing.expectEqual(id, Identifier.fromStr(id.asStr()).?);
    for ([_]struct { params: []const u8, mnemonic: []const u8 }{
        .{ .params = "{}", .mnemonic = "ifcc(0.07)" },
        .{ .params = "{\"alpha\":0.5,\"barComponent\":5}", .mnemonic = "ifcc(0.5, hl/2)" },
    }) |case| {
        const result = try create(allocator, id, case.params);
        defer result.deinit(allocator);
        var meta: metadata_mod.Metadata = undefined;
        result.indicator.metadata(&meta);
        try testing.expectEqual(id, meta.identifier);
        try testing.expectEqualStrings(case.mnemonic, meta.mnemonic);
    }
    for ([_][]const u8{
        "{\"alpha\":0}", "{\"alpha\":1e-300}", "{\"alpha\":null}", "{\"alpha\":\"0.07\"}", "{\"beta\":0.5}",
    }) |invalid| try testing.expectError(error.InvalidParams, create(allocator, id, invalid));
}

/// For indicators with `init(params)` or `initLength(params)` pattern (no allocator).
/// Takes the result of the init call directly (which may be error union).
fn createWithParams(
    comptime T: type,
    allocator: std.mem.Allocator,
    init_result: anytype,
) FactoryError!FactoryResult {
    const ind = switch (@typeInfo(@TypeOf(init_result))) {
        .error_union => init_result catch return FactoryError.IndicatorInitFailed,
        else => init_result,
    };
    const ptr = heapAlloc(T, allocator, ind) catch return FactoryError.OutOfMemory;
    return .{ .indicator = ptr.indicator(), .ctx = ptr, .deinit_fn = DeinitFn(T) };
}

// ── Tests ───────────────────────────────────────────────────────────────────

const metadata_mod = @import("../core/metadata.zig");

test "reverse ema factory defaults overrides and invalid parameters" {
    const testing = std.testing;
    const allocator = testing.allocator;
    const id = Identifier.reverse_ema;
    try testing.expectEqualStrings("reverseEma", id.asStr());
    try testing.expectEqual(id, Identifier.fromStr(id.asStr()).?);
    for ([_]struct { params: []const u8, mnemonic: []const u8 }{
        .{ .params = "{}", .mnemonic = "reema(0.1)" },
        .{ .params = "{\"alpha\":0.5,\"barComponent\":0}", .mnemonic = "reema(0.5, o)" },
    }) |example| {
        const result = try create(allocator, id, example.params);
        defer result.deinit(allocator);
        var metadata: metadata_mod.Metadata = undefined;
        result.indicator.metadata(&metadata);
        try testing.expectEqual(id, metadata.identifier);
        try testing.expectEqualStrings(example.mnemonic, metadata.mnemonic);
    }
    for ([_][]const u8{
        "{\"alpha\":0}", "{\"alpha\":null}", "{\"alpha\":\"0.1\"}", "{\"barComponent\":99}",
    }) |invalid| try testing.expectError(error.InvalidParams, create(allocator, id, invalid));
}

test "SwissArmyKnife factory defaults, overrides, and invalid parameters" {
    const testing = std.testing;
    const allocator = testing.allocator;
    const id = Identifier.swiss_army_knife;
    try testing.expectEqualStrings("swissArmyKnife", id.asStr());
    try testing.expectEqual(id, Identifier.fromStr("swissArmyKnife").?);
    for ([_]struct { params: []const u8, mnemonic: []const u8, warmup: usize }{
        .{ .params = "{}", .mnemonic = "sakn(BP, 0, 20, 0.1)", .warmup = 0 },
        .{
            .params = "{\"filterType\":\"Gauss\",\"n\":5,\"period\":20.5,\"delta\":0.05,\"barComponent\":0}",
            .mnemonic = "sakn(Gauss, 5, 20.5, 0.05, o)",
            .warmup = 5,
        },
    }) |case| {
        const result = try create(allocator, id, case.params);
        defer result.deinit(allocator);
        var metadata: metadata_mod.Metadata = undefined;
        result.indicator.metadata(&metadata);
        try testing.expectEqual(id, metadata.identifier);
        try testing.expectEqualStrings(case.mnemonic, metadata.mnemonic);
        for (0..case.warmup + 1) |i| {
            const output = result.indicator.updateScalar(&.{ .time = @intCast(i), .value = 90.0 });
            try testing.expectEqual(@as(usize, 1), output.len);
            try testing.expectEqual(i >= case.warmup, result.indicator.isPrimed());
        }
    }
    for ([_][]const u8{
        "{\"filterType\":\"DFT\"}", "{\"filterType\":\"bp\"}", "{\"filterType\":\"SMA\"}",
        "{\"n\":-1}", "{\"n\":true}", "{\"n\":1.5}", "{\"period\":4}",
        "{\"period\":null}", "{\"delta\":0.049}", "{\"delta\":0.501}", "{\"barComponent\":100}",
    }) |params| {
        try testing.expectError(FactoryError.InvalidParams, create(allocator, id, params));
    }
}

test "MesaStochastic factory defaults, overrides, and invalid parameters" {
    const testing = std.testing;
    const allocator = testing.allocator;
    const id = Identifier.mesa_stochastic;
    try testing.expectEqualStrings("mesaStochastic", id.asStr());
    try testing.expectEqual(id, Identifier.fromStr("mesaStochastic").?);
    for ([_]struct { params: []const u8, mnemonic: []const u8, warmup: usize }{
        .{ .params = "{}", .mnemonic = "mesto(20, 10, 48)", .warmup = 25 },
        .{
            .params = "{\"length\":5,\"shortestCyclePeriod\":10.5,\"longestCyclePeriod\":60,\"barComponent\":0}",
            .mnemonic = "mesto(5, 10.5, 60, o)",
            .warmup = 10,
        },
    }) |case| {
        const result = try create(allocator, id, case.params);
        defer result.deinit(allocator);
        var metadata: metadata_mod.Metadata = undefined;
        result.indicator.metadata(&metadata);
        try testing.expectEqual(id, metadata.identifier);
        try testing.expectEqualStrings(case.mnemonic, metadata.mnemonic);
        try testing.expectEqual(@as(usize, 1), metadata.outputs_len);
        for (0..case.warmup + 1) |index| {
            const output = result.indicator.updateScalar(&.{ .time = @intCast(index), .value = 0 });
            try testing.expectEqual(@as(usize, 1), output.len);
            try testing.expectEqual(index >= case.warmup, result.indicator.isPrimed());
        }
    }
    for ([_][]const u8{
        "{\"length\":2.5}", "{\"length\":true}", "{\"shortestCyclePeriod\":null}", "{\"extra\":5}",
    }) |params| {
        try testing.expectError(FactoryError.InvalidParams, create(allocator, id, params));
    }
}

test "HilbertTransformerIndicator factory defaults, overrides, and invalid parameters" {
    const allocator = std.testing.allocator;
    const id = Identifier.hilbert_transformer_indicator;
    try std.testing.expectEqualStrings("hilbertTransformerIndicator", id.asStr());
    try std.testing.expectEqual(id, Identifier.fromStr("hilbertTransformerIndicator").?);
    const cases = [_]struct { params: []const u8, mnemonic: []const u8, warmup: usize }{
        .{ .params = "{}", .mnemonic = "hti(48, 20, 10, true)", .warmup = 4 },
        .{ .params = "{\"smoothingPeriod\":20.5,\"smoothImaginary\":false,\"barComponent\":1}", .mnemonic = "hti(48, 20.5, 10, false, h)", .warmup = 3 },
    };
    for (cases) |case| {
        const result = try create(allocator, id, case.params);
        defer result.deinit(allocator);
        var metadata: metadata_mod.Metadata = undefined;
        result.indicator.metadata(&metadata);
        try std.testing.expectEqual(id, metadata.identifier);
        try std.testing.expectEqualStrings(case.mnemonic, metadata.mnemonic);
        try std.testing.expectEqual(@as(usize, 2), metadata.outputs_len);
        for (0..case.warmup + 1) |i| {
            const output = result.indicator.updateScalar(&.{ .time = @intCast(i), .value = 0 });
            try std.testing.expectEqual(@as(usize, 2), output.len);
            try std.testing.expectEqual(i >= case.warmup, result.indicator.isPrimed());
        }
    }
    for ([_][]const u8{
        "{\"smoothImaginary\":0}", "{\"smoothImaginary\":\"false\"}", "{\"highpassPeriod\":null}", "{\"extra\":5}",
    }) |params| {
        try std.testing.expectError(FactoryError.InvalidParams, create(allocator, id, params));
    }
}

test "EvenBetterSinewave factory defaults, overrides, and invalid parameters" {
    const allocator = std.testing.allocator;
    const id = Identifier.even_better_sinewave;
    try std.testing.expectEqualStrings("evenBetterSinewave", id.asStr());
    try std.testing.expectEqual(id, Identifier.fromStr("evenBetterSinewave").?);
    const cases = [_]struct { parameters: []const u8, expected: []const u8 }{
        .{ .parameters = "{}", .expected = "ebs(40, 10)" },
        .{ .parameters = "{\"duration\":40.5,\"smoothingPeriod\":10.5,\"barComponent\":0}", .expected = "ebs(40.5, 10.5, o)" },
        .{ .parameters = "{\"smoothingPeriod\":10.5}", .expected = "ebs(40, 10.5)" },
    };
    for (cases) |case| {
        const result = try create(allocator, id, case.parameters);
        defer result.deinit(allocator);
        var metadata: metadata_mod.Metadata = undefined;
        result.indicator.metadata(&metadata);
        try std.testing.expectEqual(id, metadata.identifier);
        try std.testing.expectEqualStrings(case.expected, metadata.mnemonic);
        try std.testing.expectEqualStrings(case.expected, metadata.outputs_buf[0].mnemonic);
    }
    for ([_][]const u8{
        "{\"duration\":4}", "{\"smoothingPeriod\":1}", "{\"smoothingPeriod\":false}",
        "{\"duration\":null}", "{\"duration\":1e300}", "{\"tradeComponent\":99}",
    }) |params| {
        try std.testing.expectError(FactoryError.InvalidParams, create(allocator, id, params));
    }
}

test "ContinuationIndex factory defaults, overrides, and invalid parameters" {
    const allocator = std.testing.allocator;
    for ([_][]const u8{ "{}", "{\"gamma\":0,\"length\":1,\"barComponent\":0}" },
        [_][]const u8{ "coni(0.8, 8, 40)", "coni(0, 8, 1, o)" }) |params, expected|
    {
        const result = try create(allocator, .continuation_index, params);
        defer result.deinit(allocator);
        var metadata: metadata_mod.Metadata = undefined;
        result.indicator.metadata(&metadata);
        try std.testing.expectEqual(Identifier.continuation_index, metadata.identifier);
        try std.testing.expectEqualStrings(expected, metadata.mnemonic);
        try std.testing.expectEqualStrings(expected, metadata.outputs_buf[0].mnemonic);
    }
    for ([_][]const u8{
        "{\"gamma\":-0.1}", "{\"gamma\":1}", "{\"gamma\":false}", "{\"gamma\":null}",
        "{\"order\":0}", "{\"order\":11}", "{\"order\":1.5}", "{\"order\":true}",
        "{\"length\":0}", "{\"length\":-1}", "{\"length\":1.5}", "{\"length\":true}", "{\"barComponent\":99}",
    }) |params| {
        try std.testing.expectError(FactoryError.InvalidParams, create(allocator, .continuation_index, params));
    }
}

test "create relative vigor index and validate its parameters" {
    const allocator = std.testing.allocator;
    const cases = [_]struct { parameters: []const u8, mnemonic: []const u8, signal_mnemonic: []const u8 }{
        .{ .parameters = "{}", .mnemonic = "rvi(10, fir)", .signal_mnemonic = "rvi-signal(10, fir)" },
        .{ .parameters = "{\"length\":3}", .mnemonic = "rvi(3, fir)", .signal_mnemonic = "rvi-signal(3, fir)" },
        .{ .parameters = "{\"length\":8,\"triggerMode\":\"lag\"}", .mnemonic = "rvi(8, lag)", .signal_mnemonic = "rvi-signal(8, lag)" },
    };
    for (cases) |case| {
        const result = try create(allocator, .relative_vigor_index, case.parameters);
        defer result.deinit(allocator);
        var metadata: metadata_mod.Metadata = undefined;
        result.indicator.metadata(&metadata);
        try std.testing.expectEqual(Identifier.relative_vigor_index, metadata.identifier);
        try std.testing.expectEqualStrings(case.mnemonic, metadata.mnemonic);
        try std.testing.expectEqualStrings("Relative Vigor Index (RVI)", metadata.description);
        try std.testing.expectEqual(@as(usize, 2), metadata.outputs_len);
        try std.testing.expectEqualStrings(case.mnemonic, metadata.outputs_buf[0].mnemonic);
        try std.testing.expectEqualStrings(case.signal_mnemonic, metadata.outputs_buf[1].mnemonic);
        try std.testing.expectEqual(@intFromEnum(rvi_mod.RelativeVigorIndexOutput.value), metadata.outputs_buf[0].kind);
        try std.testing.expectEqual(@intFromEnum(rvi_mod.RelativeVigorIndexOutput.signal), metadata.outputs_buf[1].kind);
        try std.testing.expect(metadata.outputs_buf[0].shape == .scalar and metadata.outputs_buf[1].shape == .scalar);
    }
    const descriptor = @import("../core/descriptor.zig").descriptorOf(.relative_vigor_index).?;
    try std.testing.expect(descriptor.input_requirement == .bar_input);
    for ([_][]const u8{
        "{\"length\":0}", "{\"length\":1.5}", "{\"length\":true}", "{\"length\":null}",
        "{\"triggerMode\":\"EMA\"}", "{\"triggerMode\":null}", "{\"barComponent\":1}",
    }) |parameters| {
        try std.testing.expectError(FactoryError.InvalidParams, create(allocator, .relative_vigor_index, parameters));
    }
}

test "create am detector with default and alternate modes" {
    for ([_][]const u8{ "{}", "{\"envelopeLength\":1,\"averageLength\":1}", "{\"envelopeLength\":1,\"averageLength\":1,\"inputMode\":\"close_difference\"}" }, 0..) |params_json, i| {
        const result = try create(std.testing.allocator, .am_detector, params_json);
        defer result.deinit(std.testing.allocator);
        var metadata: metadata_mod.Metadata = undefined;
        result.indicator.metadata(&metadata);
        try std.testing.expectEqual(Identifier.am_detector, metadata.identifier);
        const bar = entities.Bar{ .time = 1, .open = 10, .high = 12, .low = 10, .close = 12, .volume = 1 };
        const first = result.indicator.updateBar(&bar).values[0].scalar.value;
        const second = result.indicator.updateBar(&bar).values[0].scalar.value;
        if (i == 1) { try std.testing.expectEqual(@as(f64, 2), first); try std.testing.expectEqual(@as(f64, 2), second); }
        if (i == 2) { try std.testing.expect(std.math.isNan(first)); try std.testing.expectEqual(@as(f64, 0), second); }
    }
}

test "create am detector rejects invalid parameters" {
    for ([_][]const u8{ "{\"envelopeLength\":0}", "{\"averageLength\":1.5}", "{\"inputMode\":\"bad\"}", "{\"envelopeLength\":true}" }) |params_json| {
        if (create(std.testing.allocator, .am_detector, params_json)) |result| {
            result.deinit(std.testing.allocator);
            return error.TestExpectedError;
        } else |_| {}
    }
}

test "create simple moving average with default params" {
    const allocator = std.testing.allocator;
    const result = try create(allocator, .simple_moving_average, "{}");
    defer result.deinit(allocator);
    var md: metadata_mod.Metadata = undefined;
    result.indicator.metadata(&md);
    try std.testing.expect(md.outputs_len > 0);
}

test "create simple moving average with length" {
    const allocator = std.testing.allocator;
    const result = try create(allocator, .simple_moving_average,
        \\{"length": 20}
    );
    defer result.deinit(allocator);
    var md: metadata_mod.Metadata = undefined;
    result.indicator.metadata(&md);
    try std.testing.expect(md.outputs_len > 0);
}

test "create exponential moving average with smoothing factor" {
    const allocator = std.testing.allocator;
    const result = try create(allocator, .exponential_moving_average,
        \\{"smoothingFactor": 0.1}
    );
    defer result.deinit(allocator);
    var md: metadata_mod.Metadata = undefined;
    result.indicator.metadata(&md);
    try std.testing.expect(md.outputs_len > 0);
}


test "create corona indicators with defaults, explicit zero threshold, and invalid zero cutoff" {
    const allocator = std.testing.allocator;

    const spec_default = try create(allocator, .corona_spectrum, "{}");
    defer spec_default.deinit(allocator);
    var md_spec: metadata_mod.Metadata = undefined;
    spec_default.indicator.metadata(&md_spec);
    try std.testing.expectEqualStrings("cspect(6, 20, 6, 30, 30)", md_spec.mnemonic);

    const spec_zero = try create(allocator, .corona_spectrum,
        \\{"minRasterValue": 0}
    );
    defer spec_zero.deinit(allocator);
    var md_zero: metadata_mod.Metadata = undefined;
    spec_zero.indicator.metadata(&md_zero);
    try std.testing.expectEqualStrings("cspect(0, 20, 6, 30, 30)", md_zero.mnemonic);

    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .corona_spectrum,
            \\{"highPassFilterCutoff": 0}
        ),
    );

    const snr_default = try create(allocator, .corona_signal_to_noise_ratio, "{}");
    defer snr_default.deinit(allocator);
    var md_snr: metadata_mod.Metadata = undefined;
    snr_default.indicator.metadata(&md_snr);
    try std.testing.expectEqualStrings("csnr(50, 20, 1, 11, 30)", md_snr.mnemonic);

    const swing_custom = try create(allocator, .corona_swing_position,
        \\{"leadWindow": 25, "positionWindow": 15}
    );
    defer swing_custom.deinit(allocator);
    var md_swing: metadata_mod.Metadata = undefined;
    swing_custom.indicator.metadata(&md_swing);
    try std.testing.expectEqualStrings("cswing(50, 20, -5, 5, 30, lead=25, pos=15)", md_swing.mnemonic);

    const vigor_custom = try create(allocator, .corona_trend_vigor,
        \\{"lookbackOffset": -1}
    );
    defer vigor_custom.deinit(allocator);
    var md_vigor: metadata_mod.Metadata = undefined;
    vigor_custom.indicator.metadata(&md_vigor);
    try std.testing.expectEqualStrings("ctv(50, 20, -10, 10, 30, offset=-1)", md_vigor.mnemonic);

    const roof_default = try create(allocator, .roofing_filter, "{}");
    defer roof_default.deinit(allocator);
    var md_roof_default: metadata_mod.Metadata = undefined;
    roof_default.indicator.metadata(&md_roof_default);
    try std.testing.expectEqualStrings("roof2hp(10, 48)", md_roof_default.mnemonic);

    const roof_custom = try create(allocator, .roofing_filter,
        \\{"shortestCyclePeriod": 10.5, "longestCyclePeriod": 48, "highpassPoles": 1, "zeroMean": true}
    );
    defer roof_custom.deinit(allocator);
    var md_roof_custom: metadata_mod.Metadata = undefined;
    roof_custom.indicator.metadata(&md_roof_custom);
    try std.testing.expectEqualStrings("roof1hpzm(10.5, 48)", md_roof_custom.mnemonic);

    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .roofing_filter,
            \\{"highpassPoles": 1.5}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .roofing_filter,
            \\{"highpassPoles": 2, "zeroMean": true}
        ),
    );

    const smoother_default = try create(allocator, .super_smoother, "{}");
    defer smoother_default.deinit(allocator);
    var md_smoother_default: metadata_mod.Metadata = undefined;
    smoother_default.indicator.metadata(&md_smoother_default);
    try std.testing.expectEqualStrings("ss(10)", md_smoother_default.mnemonic);

    const smoother_custom = try create(allocator, .super_smoother,
        \\{"shortestCyclePeriod": 10.5}
    );
    defer smoother_custom.deinit(allocator);
    var md_smoother_custom: metadata_mod.Metadata = undefined;
    smoother_custom.indicator.metadata(&md_smoother_custom);
    try std.testing.expectEqualStrings("ss(10.5)", md_smoother_custom.mnemonic);

    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .super_smoother,
            \\{"shortestCyclePeriod": "bad"}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .super_smoother,
            \\{"shortestCyclePeriod": 0}
        ),
    );

    const cog_default = try create(allocator, .center_of_gravity_oscillator, "{}");
    defer cog_default.deinit(allocator);
    var md_cog_default: metadata_mod.Metadata = undefined;
    cog_default.indicator.metadata(&md_cog_default);
    try std.testing.expectEqualStrings("cog(10)", md_cog_default.mnemonic);

    const cog_custom = try create(allocator, .center_of_gravity_oscillator,
        \\{"length": 8, "centered": true, "barComponent": 5}
    );
    defer cog_custom.deinit(allocator);
    var md_cog_custom: metadata_mod.Metadata = undefined;
    cog_custom.indicator.metadata(&md_cog_custom);
    try std.testing.expectEqualStrings("cog(8, centered, hl/2)", md_cog_custom.mnemonic);

    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .center_of_gravity_oscillator,
            \\{"length": 1.5}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .center_of_gravity_oscillator,
            \\{"centered": 1}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .center_of_gravity_oscillator,
            \\{"length": 0}
        ),
    );

    const zecema_default = try create(allocator, .zero_lag_error_correcting_exponential_moving_average, "{}");
    defer zecema_default.deinit(allocator);
    var md_zecema_default: metadata_mod.Metadata = undefined;
    zecema_default.indicator.metadata(&md_zecema_default);
    try std.testing.expectEqualStrings("zecema(20, 50)", md_zecema_default.mnemonic);
    try std.testing.expectEqual(@as(usize, 2), md_zecema_default.outputs_len);

    const zecema_zero_gain = try create(allocator, .zero_lag_error_correcting_exponential_moving_average,
        \\{"length": 12, "gainLimit": 0, "barComponent": 5}
    );
    defer zecema_zero_gain.deinit(allocator);
    var md_zecema_zero_gain: metadata_mod.Metadata = undefined;
    zecema_zero_gain.indicator.metadata(&md_zecema_zero_gain);
    try std.testing.expectEqualStrings("zecema(12, 0, hl/2)", md_zecema_zero_gain.mnemonic);

    const zecema_alpha = try create(allocator, .zero_lag_error_correcting_exponential_moving_average,
        \\{"smoothingFactor": 0.2, "gainLimit": 22}
    );
    defer zecema_alpha.deinit(allocator);
    var md_zecema_alpha: metadata_mod.Metadata = undefined;
    zecema_alpha.indicator.metadata(&md_zecema_alpha);
    try std.testing.expectEqualStrings("zecema(9, 0.20000000, 22)", md_zecema_alpha.mnemonic);

    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .zero_lag_error_correcting_exponential_moving_average,
            \\{"gainStep": 0.1}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .zero_lag_error_correcting_exponential_moving_average,
            \\{"length": 20, "smoothingFactor": 0.2}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .zero_lag_error_correcting_exponential_moving_average,
            \\{"length": 1.5}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .zero_lag_error_correcting_exponential_moving_average,
            \\{"gainLimit": 2.5}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .zero_lag_error_correcting_exponential_moving_average,
            \\{"length": 0}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .zero_lag_error_correcting_exponential_moving_average,
            \\{"gainLimit": -1}
        ),
    );

    const dft_default = try create(allocator, .discrete_fourier_transform_spectrum, "{}");
    defer dft_default.deinit(allocator);
    var md_dft_default: metadata_mod.Metadata = undefined;
    dft_default.indicator.metadata(&md_dft_default);
    try std.testing.expectEqualStrings("dftps(10, 48, 48, 48, 10)", md_dft_default.mnemonic);
    try std.testing.expectEqual(@as(usize, 2), md_dft_default.outputs_len);

    const cbps_default = try create(allocator, .comb_band_pass_spectrum, "{}");
    defer cbps_default.deinit(allocator);
    var md_cbps_default: metadata_mod.Metadata = undefined;
    cbps_default.indicator.metadata(&md_cbps_default);
    try std.testing.expectEqualStrings("cbps(10, 48, 0.3, 48, 10)", md_cbps_default.mnemonic);
    try std.testing.expectEqual(@as(usize, 2), md_cbps_default.outputs_len);

    const cbps_custom = try create(allocator, .comb_band_pass_spectrum,
        \\{"minPeriod": 6, "maxPeriod": 24, "bandwidth": 0.4, "highpassPeriod": 60, "smoothingPeriod": 10.5, "spectralDilationCompensation": false, "enhanceResolution": true, "barComponent": 5}
    );
    defer cbps_custom.deinit(allocator);
    var md_cbps_custom: metadata_mod.Metadata = undefined;
    cbps_custom.indicator.metadata(&md_cbps_custom);
    try std.testing.expectEqualStrings("cbps(6, 24, 0.4, 60, 10.5, no-sdc, enh, hl/2)", md_cbps_custom.mnemonic);
    try std.testing.expectEqualStrings("cbps-dc(6, 24, 0.4, 60, 10.5, no-sdc, hl/2)", md_cbps_custom.outputs_buf[1].mnemonic);

    const invalid_type_cbps_jsons = [_][]const u8{
        \\{"length": 48}
        ,
        \\{"windowLength": 48}
        ,
        \\{"disableSpectralDilationCompensation": true}
        ,
        \\{"minPeriod": 10.5}
        ,
        \\{"spectralDilationCompensation": 1}
        ,
        \\{"enhanceResolution": "yes"}
        ,
        \\{"minPeriod": null}
        ,
    };
    for (invalid_type_cbps_jsons) |bad_json| {
        try std.testing.expectError(
            FactoryError.InvalidParams,
            create(allocator, .comb_band_pass_spectrum, bad_json),
        );
    }

    const invalid_domain_cbps_jsons = [_][]const u8{
        \\{"minPeriod": 2}
        ,
        \\{"maxPeriod": 9}
        ,
        \\{"bandwidth": 0}
        ,
        \\{"bandwidth": 2.5}
        ,
        \\{"highpassPeriod": 4}
        ,
        \\{"smoothingPeriod": 1}
        ,
    };
    for (invalid_domain_cbps_jsons) |bad_json| {
        try std.testing.expectError(
            FactoryError.IndicatorInitFailed,
            create(allocator, .comb_band_pass_spectrum, bad_json),
        );
    }

    const dft_custom = try create(allocator, .discrete_fourier_transform_spectrum,
        \\{"minPeriod": 6, "maxPeriod": 24, "windowLength": 30, "highpassPeriod": 60, "smoothingPeriod": 10.5, "spectralDilationCompensation": false, "enhanceResolution": true, "barComponent": 5}
    );
    defer dft_custom.deinit(allocator);
    var md_dft_custom: metadata_mod.Metadata = undefined;
    dft_custom.indicator.metadata(&md_dft_custom);
    try std.testing.expectEqualStrings("dftps(6, 24, 30, 60, 10.5, no-sdc, enh, hl/2)", md_dft_custom.mnemonic);

    const invalid_type_dft_jsons = [_][]const u8{
        \\{"length": 48}
        ,
        \\{"disableSpectralDilationCompensation": true}
        ,
        \\{"minPeriod": 10.5}
        ,
        \\{"windowLength": 1.5}
        ,
        \\{"spectralDilationCompensation": 1}
        ,
        \\{"enhanceResolution": "yes"}
        ,
        \\{"minPeriod": null}
        ,
    };
    for (invalid_type_dft_jsons) |bad_json| {
        try std.testing.expectError(
            FactoryError.InvalidParams,
            create(allocator, .discrete_fourier_transform_spectrum, bad_json),
        );
    }

    const invalid_domain_dft_jsons = [_][]const u8{
        \\{"minPeriod": 2}
        ,
        \\{"maxPeriod": 9}
        ,
        \\{"windowLength": 1}
        ,
        \\{"highpassPeriod": 4}
        ,
        \\{"smoothingPeriod": 1}
        ,
    };
    for (invalid_domain_dft_jsons) |bad_json| {
        try std.testing.expectError(
            FactoryError.IndicatorInitFailed,
            create(allocator, .discrete_fourier_transform_spectrum, bad_json),
        );
    }
}

test "create auto correlation periodogram strict params" {
    const allocator = std.testing.allocator;

    const acp_default = try create(allocator, .auto_correlation_periodogram, "{}");
    defer acp_default.deinit(allocator);
    var md_acp_default: metadata_mod.Metadata = undefined;
    acp_default.indicator.metadata(&md_acp_default);
    try std.testing.expectEqualStrings("acp(8, 48, 3)", md_acp_default.mnemonic);
    try std.testing.expectEqual(@as(usize, 2), md_acp_default.outputs_len);

    const acp_book = try create(allocator, .auto_correlation_periodogram,
        \\{"source": "book", "enhanceResolution": true, "barComponent": 5}
    );
    defer acp_book.deinit(allocator);
    var md_acp_book: metadata_mod.Metadata = undefined;
    acp_book.indicator.metadata(&md_acp_book);
    try std.testing.expectEqualStrings("acp(10, 48, 3, book, enh, hl/2)", md_acp_book.mnemonic);
    try std.testing.expectEqualStrings("acp-dc(10, 48, 3, book, hl/2)", md_acp_book.outputs_buf[1].mnemonic);

    const invalid_type_acp_jsons = [_][]const u8{
        \\{"source": "literal370"}
        ,
        \\{"source": 1}
        ,
        \\{"minPeriod": 8.5}
        ,
        \\{"minPeriod": null}
        ,
        \\{"averagingLength": 3.5}
        ,
        \\{"enhanceResolution": 1}
        ,
        \\{"disableAutomaticGainControl": true}
        ,
        \\{"fixedNormalization": true}
        ,
    };
    for (invalid_type_acp_jsons) |bad_json| {
        try std.testing.expectError(
            FactoryError.InvalidParams,
            create(allocator, .auto_correlation_periodogram, bad_json),
        );
    }

    const invalid_domain_acp_jsons = [_][]const u8{
        \\{"minPeriod": 0}
        ,
        \\{"minPeriod": 2}
        ,
        \\{"maxPeriod": 8}
        ,
        \\{"averagingLength": 1}
        ,
        \\{"averagingLength": -1}
        ,
    };
    for (invalid_domain_acp_jsons) |bad_json| {
        try std.testing.expectError(
            FactoryError.IndicatorInitFailed,
            create(allocator, .auto_correlation_periodogram, bad_json),
        );
    }

    const tdfts_default = try create(allocator, .transformed_discrete_fourier_transform_spectrum, "{}");
    defer tdfts_default.deinit(allocator);
    var md_tdfts_default: metadata_mod.Metadata = undefined;
    tdfts_default.indicator.metadata(&md_tdfts_default);
    try std.testing.expectEqualStrings("tdfts(8, 50, 50, 40)", md_tdfts_default.mnemonic);
    try std.testing.expectEqual(@as(usize, 2), md_tdfts_default.outputs_len);
    try std.testing.expectEqualStrings("tdfts-dc(8, 50, 50, 40)", md_tdfts_default.outputs_buf[1].mnemonic);

    const tdfts_custom = try create(allocator, .transformed_discrete_fourier_transform_spectrum,
        \\{"minPeriod": 10, "maxPeriod": 30, "windowLength": 48, "highpassPeriod": 40.5, "barComponent": 5}
    );
    defer tdfts_custom.deinit(allocator);
    var md_tdfts_custom: metadata_mod.Metadata = undefined;
    tdfts_custom.indicator.metadata(&md_tdfts_custom);
    try std.testing.expectEqualStrings("tdfts(10, 30, 48, 40.5, hl/2)", md_tdfts_custom.mnemonic);

    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .transformed_discrete_fourier_transform_spectrum,
            \\{"unknownKey": 1}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .transformed_discrete_fourier_transform_spectrum,
            \\{"minPeriod": 7}
        ),
    );

    const ach_default = try create(allocator, .auto_correlation_heatmap, "{}");
    defer ach_default.deinit(allocator);
    var md_ach_default: metadata_mod.Metadata = undefined;
    ach_default.indicator.metadata(&md_ach_default);
    try std.testing.expectEqualStrings("ach(20, 20, 99)", md_ach_default.mnemonic);
    try std.testing.expectEqual(@as(usize, 1), md_ach_default.outputs_len);

    const ach_custom = try create(allocator, .auto_correlation_heatmap,
        \\{"length": 20, "smoothingPeriod": 10.5, "maxLag": 0, "barComponent": 5}
    );
    defer ach_custom.deinit(allocator);
    var md_ach_custom: metadata_mod.Metadata = undefined;
    ach_custom.indicator.metadata(&md_ach_custom);
    try std.testing.expectEqualStrings("ach(20, 10.5, 0, hl/2)", md_ach_custom.mnemonic);

    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .auto_correlation_heatmap,
            \\{"unknownKey": 1}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .auto_correlation_heatmap,
            \\{"length": 1}
        ),
    );

    const rach_default = try create(allocator, .roofed_auto_correlation_heatmap, "{}");
    defer rach_default.deinit(allocator);
    var md_rach_default: metadata_mod.Metadata = undefined;
    rach_default.indicator.metadata(&md_rach_default);
    try std.testing.expectEqualStrings("rach(3, 48, 0, 48, 10)", md_rach_default.mnemonic);
    try std.testing.expectEqual(@as(usize, 1), md_rach_default.outputs_len);

    const rach_custom = try create(allocator, .roofed_auto_correlation_heatmap,
        \\{"minLag": 0, "maxLag": 0, "averagingLength": 3, "highpassPeriod": 24, "smoothingPeriod": 10.5, "barComponent": 5}
    );
    defer rach_custom.deinit(allocator);
    var md_rach_custom: metadata_mod.Metadata = undefined;
    rach_custom.indicator.metadata(&md_rach_custom);
    try std.testing.expectEqualStrings("rach(0, 0, 3, 24, 10.5, hl/2)", md_rach_custom.mnemonic);

    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .roofed_auto_correlation_heatmap,
            \\{"unknownKey": 1}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .roofed_auto_correlation_heatmap,
            \\{"minLag": -1}
        ),
    );

    const fbs_default = try create(allocator, .filter_bank_spectrum, "{}");
    defer fbs_default.deinit(allocator);
    var md_fbs_default: metadata_mod.Metadata = undefined;
    fbs_default.indicator.metadata(&md_fbs_default);
    try std.testing.expectEqualStrings("fbs(8, 50, 10, 40, 10, 0.15)", md_fbs_default.mnemonic);
    try std.testing.expectEqual(@as(usize, 4), md_fbs_default.outputs_len);

    const fbs_custom = try create(allocator, .filter_bank_spectrum,
        \\{"minPeriod": 10, "maxPeriod": 30, "centroidMinPeriod": 12, "highpassPeriod": 40.5, "medianLength": 5, "bandwidth": 0.2, "barComponent": 5}
    );
    defer fbs_custom.deinit(allocator);
    var md_fbs_custom: metadata_mod.Metadata = undefined;
    fbs_custom.indicator.metadata(&md_fbs_custom);
    try std.testing.expectEqualStrings("fbs(10, 30, 12, 40.5, 5, 0.2, hl/2)", md_fbs_custom.mnemonic);

    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .filter_bank_spectrum,
            \\{"unknownKey": 1}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .filter_bank_spectrum,
            \\{"minPeriod": 7}
        ),
    );

    const gs_default = try create(allocator, .griffiths_spectrum, "{}");
    defer gs_default.deinit(allocator);
    var md_gs_default: metadata_mod.Metadata = undefined;
    gs_default.indicator.metadata(&md_gs_default);
    try std.testing.expectEqualStrings("gs(10, 40, 40)", md_gs_default.mnemonic);
    try std.testing.expectEqual(@as(usize, 2), md_gs_default.outputs_len);

    const gs_custom = try create(allocator, .griffiths_spectrum,
        \\{"lowerBound": 12, "upperBound": 24, "length": 24, "barComponent": 5}
    );
    defer gs_custom.deinit(allocator);
    var md_gs_custom: metadata_mod.Metadata = undefined;
    gs_custom.indicator.metadata(&md_gs_custom);
    try std.testing.expectEqualStrings("gs(12, 24, 24, hl/2)", md_gs_custom.mnemonic);

    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .griffiths_spectrum,
            \\{"unknownKey": 1}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .griffiths_spectrum,
            \\{"lowerBound": 2}
        ),
    );

    const gdc_default = try create(allocator, .griffiths_dominant_cycle, "{}");
    defer gdc_default.deinit(allocator);
    var md_gdc_default: metadata_mod.Metadata = undefined;
    gdc_default.indicator.metadata(&md_gdc_default);
    try std.testing.expectEqualStrings("gdc(18, 40, 40)", md_gdc_default.mnemonic);
    try std.testing.expectEqual(@as(usize, 1), md_gdc_default.outputs_len);

    const gdc_custom = try create(allocator, .griffiths_dominant_cycle,
        \\{"lowerBound": 12, "upperBound": 24, "length": 24, "barComponent": 5}
    );
    defer gdc_custom.deinit(allocator);
    var md_gdc_custom: metadata_mod.Metadata = undefined;
    gdc_custom.indicator.metadata(&md_gdc_custom);
    try std.testing.expectEqualStrings("gdc(12, 24, 24, hl/2)", md_gdc_custom.mnemonic);

    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .griffiths_dominant_cycle,
            \\{"unknownKey": 1}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .griffiths_dominant_cycle,
            \\{"lowerBound": 2}
        ),
    );

    const gp_default = try create(allocator, .griffiths_predictor, "{}");
    defer gp_default.deinit(allocator);
    var md_gp_default: metadata_mod.Metadata = undefined;
    gp_default.indicator.metadata(&md_gp_default);
    try std.testing.expectEqualStrings("gp(18, 40, 18, 2)", md_gp_default.mnemonic);
    try std.testing.expectEqual(@as(usize, 2), md_gp_default.outputs_len);

    const gp_custom = try create(allocator, .griffiths_predictor,
        \\{"lowerBound": 12, "upperBound": 24, "length": 24, "barsForward": 3, "predictorMode": "tradestation", "barComponent": 5}
    );
    defer gp_custom.deinit(allocator);
    var md_gp_custom: metadata_mod.Metadata = undefined;
    gp_custom.indicator.metadata(&md_gp_custom);
    try std.testing.expectEqualStrings("gp(12, 24, 24, 3, tradestation, hl/2)", md_gp_custom.mnemonic);

    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .griffiths_predictor,
            \\{"unknownKey": 1}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .griffiths_predictor,
            \\{"predictorMode": "invalid"}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .griffiths_predictor,
            \\{"lowerBound": 2}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .griffiths_predictor,
            \\{"barsForward": 0}
        ),
    );

    const bpi_default = try create(allocator, .band_pass_indicator, "{}");
    defer bpi_default.deinit(allocator);
    var md_bpi_default: metadata_mod.Metadata = undefined;
    bpi_default.indicator.metadata(&md_bpi_default);
    try std.testing.expectEqualStrings("bpi(20, 0.3)", md_bpi_default.mnemonic);
    try std.testing.expectEqual(@as(usize, 2), md_bpi_default.outputs_len);

    const bpi_custom = try create(allocator, .band_pass_indicator,
        \\{"period": 20.5, "bandwidth": 0.7, "barComponent": 5}
    );
    defer bpi_custom.deinit(allocator);
    var md_bpi_custom: metadata_mod.Metadata = undefined;
    bpi_custom.indicator.metadata(&md_bpi_custom);
    try std.testing.expectEqualStrings("bpi(20.5, 0.7, hl/2)", md_bpi_custom.mnemonic);

    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .band_pass_indicator,
            \\{"unknownKey": 1}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .band_pass_indicator,
            \\{"period": true}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .band_pass_indicator,
            \\{"period": 5}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .band_pass_indicator,
            \\{"bandwidth": 0}
        ),
    );

    const dccl_default = try create(allocator, .decycler, "{}");
    defer dccl_default.deinit(allocator);
    var md_dccl_default: metadata_mod.Metadata = undefined;
    dccl_default.indicator.metadata(&md_dccl_default);
    try std.testing.expectEqualStrings("dccl(60)", md_dccl_default.mnemonic);
    try std.testing.expectEqual(@as(usize, 1), md_dccl_default.outputs_len);

    const dccl_custom = try create(allocator, .decycler,
        \\{"cutoff": 30.5, "barComponent": 5}
    );
    defer dccl_custom.deinit(allocator);
    var md_dccl_custom: metadata_mod.Metadata = undefined;
    dccl_custom.indicator.metadata(&md_dccl_custom);
    try std.testing.expectEqualStrings("dccl(30.5, hl/2)", md_dccl_custom.mnemonic);

    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .decycler,
            \\{"unknownKey": 1}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .decycler,
            \\{"cutoff": true}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .decycler,
            \\{"cutoff": 4}
        ),
    );

    const dcclosc_default = try create(allocator, .decycler_oscillator, "{}");
    defer dcclosc_default.deinit(allocator);
    var md_dcclosc_default: metadata_mod.Metadata = undefined;
    dcclosc_default.indicator.metadata(&md_dcclosc_default);
    try std.testing.expectEqualStrings("dcclosc(30, 60)", md_dcclosc_default.mnemonic);
    try std.testing.expectEqual(@as(usize, 1), md_dcclosc_default.outputs_len);

    const dcclosc_custom = try create(allocator, .decycler_oscillator,
        \\{"highpassPeriod1": 30.5, "highpassPeriod2": 60.5, "barComponent": 5}
    );
    defer dcclosc_custom.deinit(allocator);
    var md_dcclosc_custom: metadata_mod.Metadata = undefined;
    dcclosc_custom.indicator.metadata(&md_dcclosc_custom);
    try std.testing.expectEqualStrings("dcclosc(30.5, 60.5, hl/2)", md_dcclosc_custom.mnemonic);

    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .decycler_oscillator,
            \\{"unknownKey": 1}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .decycler_oscillator,
            \\{"highpassPeriod1": true}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .decycler_oscillator,
            \\{"highpassPeriod1": 4}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .decycler_oscillator,
            \\{"highpassPeriod2": 4}
        ),
    );

    const hurst_default = try create(allocator, .hurst_coefficient, "{}");
    defer hurst_default.deinit(allocator);
    var md_hurst_default: metadata_mod.Metadata = undefined;
    hurst_default.indicator.metadata(&md_hurst_default);
    try std.testing.expectEqualStrings("hurst(30, 20)", md_hurst_default.mnemonic);
    try std.testing.expectEqual(@as(usize, 1), md_hurst_default.outputs_len);

    const hurst_custom = try create(allocator, .hurst_coefficient,
        \\{"length": 20, "smoothingPeriod": 20.5, "barComponent": 5}
    );
    defer hurst_custom.deinit(allocator);
    var md_hurst_custom: metadata_mod.Metadata = undefined;
    hurst_custom.indicator.metadata(&md_hurst_custom);
    try std.testing.expectEqualStrings("hurst(20, 20.5, hl/2)", md_hurst_custom.mnemonic);

    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .hurst_coefficient,
            \\{"unknownKey": 1}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .hurst_coefficient,
            \\{"length": 30.0}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .hurst_coefficient,
            \\{"length": true}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .hurst_coefficient,
            \\{"smoothingPeriod": true}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .hurst_coefficient,
            \\{"length": 3}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .hurst_coefficient,
            \\{"smoothingPeriod": 1}
        ),
    );

    const emd_default = try create(allocator, .empirical_mode_decomposition, "{}");
    defer emd_default.deinit(allocator);
    var md_emd_default: metadata_mod.Metadata = undefined;
    emd_default.indicator.metadata(&md_emd_default);
    try std.testing.expectEqualStrings("emd(20, 0.5, 0.1)", md_emd_default.mnemonic);
    try std.testing.expectEqual(@as(usize, 5), md_emd_default.outputs_len);

    const emd_custom = try create(allocator, .empirical_mode_decomposition,
        \\{"period": 10, "delta": 0.5, "fraction": 0.25, "barComponent": 5}
    );
    defer emd_custom.deinit(allocator);
    var md_emd_custom: metadata_mod.Metadata = undefined;
    emd_custom.indicator.metadata(&md_emd_custom);
    try std.testing.expectEqualStrings("emd(10, 0.5, 0.25, hl/2)", md_emd_custom.mnemonic);

    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .empirical_mode_decomposition,
            \\{"unknownKey": 1}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .empirical_mode_decomposition,
            \\{"period": 20.5}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .empirical_mode_decomposition,
            \\{"period": 2}
        ),
    );

    const dsma_default = try create(allocator, .deviation_scaled_moving_average, "{}");
    defer dsma_default.deinit(allocator);
    var md_dsma_default: metadata_mod.Metadata = undefined;
    dsma_default.indicator.metadata(&md_dsma_default);
    try std.testing.expectEqualStrings("dsma(40)", md_dsma_default.mnemonic);
    try std.testing.expectEqual(@as(usize, 1), md_dsma_default.outputs_len);

    const dsma_custom = try create(allocator, .deviation_scaled_moving_average,
        \\{"period": 14, "barComponent": 5}
    );
    defer dsma_custom.deinit(allocator);
    var md_dsma_custom: metadata_mod.Metadata = undefined;
    dsma_custom.indicator.metadata(&md_dsma_custom);
    try std.testing.expectEqualStrings("dsma(14, hl/2)", md_dsma_custom.mnemonic);

    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .deviation_scaled_moving_average,
            \\{"unknownKey": 1}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .deviation_scaled_moving_average,
            \\{"period": 20.5}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .deviation_scaled_moving_average,
            \\{"period": null}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .deviation_scaled_moving_average,
            \\{"period": 0}
        ),
    );

    const dsosc_default = try create(allocator, .deviation_scaled_oscillator, "{}");
    defer dsosc_default.deinit(allocator);
    var md_dsosc_default: metadata_mod.Metadata = undefined;
    dsosc_default.indicator.metadata(&md_dsosc_default);
    try std.testing.expectEqualStrings("dsosc(40)", md_dsosc_default.mnemonic);
    try std.testing.expectEqual(@as(usize, 1), md_dsosc_default.outputs_len);

    const dsosc_custom = try create(allocator, .deviation_scaled_oscillator,
        \\{"period": 14, "barComponent": 5}
    );
    defer dsosc_custom.deinit(allocator);
    var md_dsosc_custom: metadata_mod.Metadata = undefined;
    dsosc_custom.indicator.metadata(&md_dsosc_custom);
    try std.testing.expectEqualStrings("dsosc(14, hl/2)", md_dsosc_custom.mnemonic);

    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .deviation_scaled_oscillator,
            \\{"unknownKey": 1}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .deviation_scaled_oscillator,
            \\{"period": 20.5}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .deviation_scaled_oscillator,
            \\{"period": null}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .deviation_scaled_oscillator,
            \\{"period": 0}
        ),
    );

    const ulsm_default = try create(allocator, .ultimate_smoother, "");
    defer ulsm_default.deinit(allocator);
    var ulsm_meta: metadata_mod.Metadata = undefined;
    ulsm_default.indicator.metadata(&ulsm_meta);
    try std.testing.expectEqualStrings("ulsm(20)", ulsm_meta.mnemonic);
    try std.testing.expectEqualStrings("Ultimate Smoother ulsm(20)", ulsm_meta.description);

    const ulsm_custom = try create(
        allocator,
        .ultimate_smoother,
        \\{"period": 10.5, "barComponent": 5}
        ,
    );
    defer ulsm_custom.deinit(allocator);
    ulsm_custom.indicator.metadata(&ulsm_meta);
    try std.testing.expectEqualStrings("ulsm(10.5, hl/2)", ulsm_meta.mnemonic);

    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .ultimate_smoother,
            \\{"unknown": 1}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .ultimate_smoother,
            \\{"period": null}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .ultimate_smoother,
            \\{"period": "20"}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .ultimate_smoother,
            \\{"period": 0.5}
        ),
    );

    const ulosc_default = try create(allocator, .ultimate_oscillator_ehlers, "");
    defer ulosc_default.deinit(allocator);
    var ulosc_meta: metadata_mod.Metadata = undefined;
    ulosc_default.indicator.metadata(&ulosc_meta);
    try std.testing.expectEqualStrings("ulosc(20, 2)", ulosc_meta.mnemonic);
    try std.testing.expectEqualStrings("Ultimate Oscillator ulosc(20, 2)", ulosc_meta.description);

    const ulosc_custom = try create(
        allocator,
        .ultimate_oscillator_ehlers,
        \\{"bandEdge": 20.5, "bandwidth": 1.5, "barComponent": 5}
        ,
    );
    defer ulosc_custom.deinit(allocator);
    ulosc_custom.indicator.metadata(&ulosc_meta);
    try std.testing.expectEqualStrings("ulosc(20.5, 1.5, hl/2)", ulosc_meta.mnemonic);

    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .ultimate_oscillator_ehlers,
            \\{"unknown": 1}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .ultimate_oscillator_ehlers,
            \\{"bandEdge": null}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .ultimate_oscillator_ehlers,
            \\{"bandEdge": "20"}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .ultimate_oscillator_ehlers,
            \\{"bandEdge": 0.5}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .ultimate_oscillator_ehlers,
            \\{"bandwidth": 1.2}
        ),
    );

    const ulb_default = try create(allocator, .ultimate_bands, "");
    defer ulb_default.deinit(allocator);
    var ulb_meta: metadata_mod.Metadata = undefined;
    ulb_default.indicator.metadata(&ulb_meta);
    try std.testing.expectEqualStrings("ulb(20, 1)", ulb_meta.mnemonic);
    try std.testing.expectEqualStrings("Ultimate Bands ulb(20, 1)", ulb_meta.description);
    try std.testing.expectEqual(@as(usize, 5), ulb_meta.outputs_len);

    const ulb_custom = try create(
        allocator,
        .ultimate_bands,
        \\{"length": 10, "numStandardDeviations": 0, "barComponent": 5}
        ,
    );
    defer ulb_custom.deinit(allocator);
    ulb_custom.indicator.metadata(&ulb_meta);
    try std.testing.expectEqualStrings("ulb(10, 0, hl/2)", ulb_meta.mnemonic);

    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .ultimate_bands,
            \\{"unknown": 1}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .ultimate_bands,
            \\{"length": 20.5}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .ultimate_bands,
            \\{"length": 0}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .ultimate_bands,
            \\{"numStandardDeviations": -0.5}
        ),
    );

    const ulch_default = try create(allocator, .ultimate_channel, "");
    defer ulch_default.deinit(allocator);
    var ulch_meta: metadata_mod.Metadata = undefined;
    ulch_default.indicator.metadata(&ulch_meta);
    try std.testing.expectEqualStrings("ulch(20, 20, 1)", ulch_meta.mnemonic);
    try std.testing.expectEqualStrings("Ultimate Channel ulch(20, 20, 1)", ulch_meta.description);
    try std.testing.expectEqual(@as(usize, 5), ulch_meta.outputs_len);

    const ulch_custom = try create(
        allocator,
        .ultimate_channel,
        \\{"length": 10.5, "strLength": 15.5, "numStrs": 0, "barComponent": 5}
        ,
    );
    defer ulch_custom.deinit(allocator);
    ulch_custom.indicator.metadata(&ulch_meta);
    try std.testing.expectEqualStrings("ulch(10.5, 15.5, 0, hl/2)", ulch_meta.mnemonic);

    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .ultimate_channel,
            \\{"unknown": 1}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .ultimate_channel,
            \\{"length": null}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .ultimate_channel,
            \\{"length": 0.5}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .ultimate_channel,
            \\{"numStrs": -0.5}
        ),
    );

    const ulsi_default = try create(allocator, .ultimate_strength_index, "");
    defer ulsi_default.deinit(allocator);
    var ulsi_meta: metadata_mod.Metadata = undefined;
    ulsi_default.indicator.metadata(&ulsi_meta);
    try std.testing.expectEqualStrings("ulsi(14)", ulsi_meta.mnemonic);
    try std.testing.expectEqualStrings("Ultimate Strength Index ulsi(14)", ulsi_meta.description);
    try std.testing.expectEqual(@as(usize, 1), ulsi_meta.outputs_len);

    const ulsi_custom = try create(
        allocator,
        .ultimate_strength_index,
        \\{"length": 28.5, "barComponent": 5}
        ,
    );
    defer ulsi_custom.deinit(allocator);
    ulsi_custom.indicator.metadata(&ulsi_meta);
    try std.testing.expectEqualStrings("ulsi(28.5, hl/2)", ulsi_meta.mnemonic);

    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .ultimate_strength_index,
            \\{"unknown": 1}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .ultimate_strength_index,
            \\{"length": null}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .ultimate_strength_index,
            \\{"length": 0.5}
        ),
    );

    const unosc_default = try create(allocator, .universal_oscillator, "");
    defer unosc_default.deinit(allocator);
    var unosc_meta: metadata_mod.Metadata = undefined;
    unosc_default.indicator.metadata(&unosc_meta);
    try std.testing.expectEqualStrings("unosc(20)", unosc_meta.mnemonic);
    try std.testing.expectEqualStrings("Universal Oscillator unosc(20)", unosc_meta.description);
    try std.testing.expectEqual(@as(usize, 1), unosc_meta.outputs_len);

    const unosc_custom = try create(
        allocator,
        .universal_oscillator,
        \\{"bandEdge": 20.5, "barComponent": 5}
        ,
    );
    defer unosc_custom.deinit(allocator);
    unosc_custom.indicator.metadata(&unosc_meta);
    try std.testing.expectEqualStrings("unosc(20.5, hl/2)", unosc_meta.mnemonic);

    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .universal_oscillator,
            \\{"unknown": 1}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .universal_oscillator,
            \\{"bandEdge": null}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .universal_oscillator,
            \\{"bandEdge": 1.5}
        ),
    );

    const syosc_default = try create(allocator, .synthetic_oscillator, "");
    defer syosc_default.deinit(allocator);
    var syosc_meta: metadata_mod.Metadata = undefined;
    syosc_default.indicator.metadata(&syosc_meta);
    try std.testing.expectEqualStrings("syosc(15, 25, 4)", syosc_meta.mnemonic);
    try std.testing.expectEqualStrings("Synthetic Oscillator syosc(15, 25, 4)", syosc_meta.description);
    try std.testing.expectEqual(@as(usize, 1), syosc_meta.outputs_len);

    const syosc_custom = try create(
        allocator,
        .synthetic_oscillator,
        \\{"lowerBound": 15.5, "upperBound": 25.5, "length": 8, "barComponent": 5}
        ,
    );
    defer syosc_custom.deinit(allocator);
    syosc_custom.indicator.metadata(&syosc_meta);
    try std.testing.expectEqualStrings("syosc(15.5, 25.5, 8, hl/2)", syosc_meta.mnemonic);

    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .synthetic_oscillator,
            \\{"unknown": 1}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .synthetic_oscillator,
            \\{"lowerBound": null}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .synthetic_oscillator,
            \\{"length": 4.5}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .synthetic_oscillator,
            \\{"lowerBound": 25, "upperBound": 15}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .synthetic_oscillator,
            \\{"length": 0}
        ),
    );

    const elosc_default = try create(allocator, .elegant_oscillator, "");
    defer elosc_default.deinit(allocator);
    var elosc_meta: metadata_mod.Metadata = undefined;
    elosc_default.indicator.metadata(&elosc_meta);
    try std.testing.expectEqualStrings("elosc(20)", elosc_meta.mnemonic);
    try std.testing.expectEqualStrings("Elegant Oscillator elosc(20)", elosc_meta.description);
    try std.testing.expectEqual(@as(usize, 1), elosc_meta.outputs_len);

    const elosc_custom = try create(
        allocator,
        .elegant_oscillator,
        \\{"bandEdge": 20.5, "barComponent": 5}
        ,
    );
    defer elosc_custom.deinit(allocator);
    elosc_custom.indicator.metadata(&elosc_meta);
    try std.testing.expectEqualStrings("elosc(20.5, hl/2)", elosc_meta.mnemonic);

    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .elegant_oscillator,
            \\{"unknown": 1}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .elegant_oscillator,
            \\{"bandEdge": null}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .elegant_oscillator,
            \\{"bandEdge": 0.5}
        ),
    );

    const cyosc_default = try create(allocator, .cybernetic_oscillator, "");
    defer cyosc_default.deinit(allocator);
    var cyosc_meta: metadata_mod.Metadata = undefined;
    cyosc_default.indicator.metadata(&cyosc_meta);
    try std.testing.expectEqualStrings("cyosc(30, 20)", cyosc_meta.mnemonic);
    try std.testing.expectEqualStrings("Cybernetic Oscillator cyosc(30, 20)", cyosc_meta.description);
    try std.testing.expectEqual(@as(usize, 1), cyosc_meta.outputs_len);

    const cyosc_custom = try create(
        allocator,
        .cybernetic_oscillator,
        \\{"highpassLength": 30.5, "lowpassLength": 20.5, "barComponent": 5}
        ,
    );
    defer cyosc_custom.deinit(allocator);
    cyosc_custom.indicator.metadata(&cyosc_meta);
    try std.testing.expectEqualStrings("cyosc(30.5, 20.5, hl/2)", cyosc_meta.mnemonic);

    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .cybernetic_oscillator,
            \\{"unknown": 1}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .cybernetic_oscillator,
            \\{"highpassLength": null}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .cybernetic_oscillator,
            \\{"highpassLength": 0.5}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .cybernetic_oscillator,
            \\{"lowpassLength": 0.5}
        ),
    );

    const refl_default = try create(allocator, .reflex, "");
    defer refl_default.deinit(allocator);
    var refl_meta: metadata_mod.Metadata = undefined;
    refl_default.indicator.metadata(&refl_meta);
    try std.testing.expectEqualStrings("refl(20)", refl_meta.mnemonic);
    try std.testing.expectEqualStrings("Reflex refl(20)", refl_meta.description);
    try std.testing.expectEqual(@as(usize, 1), refl_meta.outputs_len);

    const refl_custom = try create(
        allocator,
        .reflex,
        \\{"length": 14, "barComponent": 5}
        ,
    );
    defer refl_custom.deinit(allocator);
    refl_custom.indicator.metadata(&refl_meta);
    try std.testing.expectEqualStrings("refl(14, hl/2)", refl_meta.mnemonic);

    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .reflex,
            \\{"unknown": 1}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .reflex,
            \\{"length": null}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .reflex,
            \\{"length": 20.5}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .reflex,
            \\{"length": 0}
        ),
    );

    const trfl_default = try create(allocator, .trendflex, "");
    defer trfl_default.deinit(allocator);
    var trfl_meta: metadata_mod.Metadata = undefined;
    trfl_default.indicator.metadata(&trfl_meta);
    try std.testing.expectEqualStrings("trfl(20)", trfl_meta.mnemonic);
    try std.testing.expectEqualStrings("Trendflex trfl(20)", trfl_meta.description);
    try std.testing.expectEqual(@as(usize, 1), trfl_meta.outputs_len);

    const trfl_custom = try create(
        allocator,
        .trendflex,
        \\{"length": 14, "barComponent": 5}
        ,
    );
    defer trfl_custom.deinit(allocator);
    trfl_custom.indicator.metadata(&trfl_meta);
    try std.testing.expectEqualStrings("trfl(14, hl/2)", trfl_meta.mnemonic);

    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .trendflex,
            \\{"unknown": 1}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .trendflex,
            \\{"length": null}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .trendflex,
            \\{"length": 20.5}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .trendflex,
            \\{"length": 0}
        ),
    );
}

test "create projected moving average strict" {
    const allocator = std.testing.allocator;
    const pma_default = try create(allocator, .projected_moving_average, "{}");
    defer pma_default.deinit(allocator);
    var pma_default_meta: metadata_mod.Metadata = undefined;
    pma_default.indicator.metadata(&pma_default_meta);
    try std.testing.expectEqualStrings("pma(20)", pma_default_meta.mnemonic);
    try std.testing.expectEqual(@as(usize, 5), pma_default_meta.outputs_len);

    const pma_custom = try create(allocator, .projected_moving_average,
        \\{"length": 14, "barComponent": 5}
    );
    defer pma_custom.deinit(allocator);
    var pma_custom_meta: metadata_mod.Metadata = undefined;
    pma_custom.indicator.metadata(&pma_custom_meta);
    try std.testing.expectEqualStrings("pma(14, hl/2)", pma_custom_meta.mnemonic);

    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .projected_moving_average,
            \\{"unknown": 1}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .projected_moving_average,
            \\{"length": null}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .projected_moving_average,
            \\{"length": 20.5}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .projected_moving_average,
            \\{"length": 1}
        ),
    );
}

test "create laguerre filter strict" {
    const allocator = std.testing.allocator;
    const lgfil_default = try create(allocator, .laguerre_filter, "{}");
    defer lgfil_default.deinit(allocator);
    var lgfil_default_meta: metadata_mod.Metadata = undefined;
    lgfil_default.indicator.metadata(&lgfil_default_meta);
    try std.testing.expectEqualStrings("lgfil(40, 0.8)", lgfil_default_meta.mnemonic);
    try std.testing.expectEqual(@as(usize, 2), lgfil_default_meta.outputs_len);

    const lgfil_custom = try create(allocator, .laguerre_filter,
        \\{"length": 20.5, "gamma": 0, "barComponent": 5}
    );
    defer lgfil_custom.deinit(allocator);
    var lgfil_custom_meta: metadata_mod.Metadata = undefined;
    lgfil_custom.indicator.metadata(&lgfil_custom_meta);
    try std.testing.expectEqualStrings("lgfil(20.5, 0, hl/2)", lgfil_custom_meta.mnemonic);

    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .laguerre_filter,
            \\{"unknown": 1}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .laguerre_filter,
            \\{"length": null}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .laguerre_filter,
            \\{"gamma": true}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .laguerre_filter,
            \\{"length": 0.5}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .laguerre_filter,
            \\{"gamma": 1.0}
        ),
    );
}

test "create laguerre oscillator strict" {
    const allocator = std.testing.allocator;
    const lgosc_default = try create(allocator, .laguerre_oscillator, "{}");
    defer lgosc_default.deinit(allocator);
    var lgosc_default_meta: metadata_mod.Metadata = undefined;
    lgosc_default.indicator.metadata(&lgosc_default_meta);
    try std.testing.expectEqualStrings("lgosc(30, 0.5)", lgosc_default_meta.mnemonic);
    try std.testing.expectEqual(@as(usize, 1), lgosc_default_meta.outputs_len);

    const lgosc_custom = try create(allocator, .laguerre_oscillator,
        \\{"length": 20.5, "gamma": 0, "barComponent": 5}
    );
    defer lgosc_custom.deinit(allocator);
    var lgosc_custom_meta: metadata_mod.Metadata = undefined;
    lgosc_custom.indicator.metadata(&lgosc_custom_meta);
    try std.testing.expectEqualStrings("lgosc(20.5, 0, hl/2)", lgosc_custom_meta.mnemonic);

    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .laguerre_oscillator,
            \\{"unknown": 1}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .laguerre_oscillator,
            \\{"length": null}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .laguerre_oscillator,
            \\{"gamma": true}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .laguerre_oscillator,
            \\{"length": 0.5}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .laguerre_oscillator,
            \\{"gamma": 1.0}
        ),
    );
}

test "create true range no params" {
    const allocator = std.testing.allocator;
    const result = try create(allocator, .true_range, "");
    defer result.deinit(allocator);
    var md: metadata_mod.Metadata = undefined;
    result.indicator.metadata(&md);
    try std.testing.expect(md.outputs_len > 0);
}

const lvt_bps=@import("../lars_von_thienen/bartels_periodicity_score/bartels_periodicity_score.zig");
const lvt_cscan=@import("../lars_von_thienen/complete_cycle_scanner/complete_cycle_scanner.zig");
const lvt_ccyc=@import("../lars_von_thienen/composite_cycle/composite_cycle.zig");
const lvt_cphase=@import("../lars_von_thienen/cycle_phase_score/cycle_phase_score.zig");
const lvt_cpol=@import("../lars_von_thienen/cycle_polarity/cycle_polarity.zig");
const lvt_cstr=@import("../lars_von_thienen/cycle_strength/cycle_strength.zig");
const lvt_csmo=@import("../lars_von_thienen/cycle_swing_momentum/cycle_swing_momentum.zig");
const lvt_crsi=@import("../lars_von_thienen/cyclic_smoothed_relative_strength_index/cyclic_smoothed_relative_strength_index.zig");
const lvt_dro=@import("../lars_von_thienen/detrended_rhythm_oscillators/detrended_rhythm_oscillators.zig");
const lvt_dmv=@import("../lars_von_thienen/dominant_market_vibration/dominant_market_vibration.zig");
const lvt_dce=@import("../lars_von_thienen/dynamic_cycle_explorer/dynamic_cycle_explorer.zig");
const lvt_gcs=@import("../lars_von_thienen/goertzel_cycle_spectrum/goertzel_cycle_spectrum.zig");
const lvt_hpsd=@import("../lars_von_thienen/hodrick_prescott_smoothing_and_detrending/hodrick_prescott_smoothing_and_detrending.zig");
const lvt_mrsi=@import("../lars_von_thienen/metonic_relative_strength_index/metonic_relative_strength_index.zig");
const lvt_msent=@import("../lars_von_thienen/metonic_sentiment_index/metonic_sentiment_index.zig");
const lvt_mwillr=@import("../lars_von_thienen/metonic_williams_percent_r/metonic_williams_percent_r.zig");
const lvt_phosc=@import("../lars_von_thienen/phasing_oscillator/phasing_oscillator.zig");
const lvt_lzlema=@import("../lars_von_thienen/zero_lag_exponential_moving_average/zero_lag_exponential_moving_average.zig");

test "create moving average difference strict" {
    const allocator = std.testing.allocator;
    const mad_default = try create(allocator, .moving_average_difference, "{}");
    defer mad_default.deinit(allocator);
    var mad_meta: metadata_mod.Metadata = undefined;
    mad_default.indicator.metadata(&mad_meta);
    try std.testing.expectEqualStrings("mad(8, 23)", mad_meta.mnemonic);
    try std.testing.expectEqualStrings("Moving Average Difference mad(8, 23)", mad_meta.description);
    try std.testing.expectEqual(@as(usize, 1), mad_meta.outputs_len);

    const mad_custom = try create(
        allocator,
        .moving_average_difference,
        \\{"shortLength": 5, "longLength": 20, "barComponent": 5}
        ,
    );
    defer mad_custom.deinit(allocator);
    mad_custom.indicator.metadata(&mad_meta);
    try std.testing.expectEqualStrings("mad(5, 20, hl/2)", mad_meta.mnemonic);

    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .moving_average_difference,
            \\{"unknown": 1}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .moving_average_difference,
            \\{"shortLength": null}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .moving_average_difference,
            \\{"shortLength": 8.5}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .moving_average_difference,
            \\{"shortLength": 0}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .moving_average_difference,
            \\{"longLength": 0}
        ),
    );
}

test "create moving average difference hann strict" {
    const allocator = std.testing.allocator;
    const madh_default = try create(allocator, .moving_average_difference_hann, "{}");
    defer madh_default.deinit(allocator);
    var madh_meta: metadata_mod.Metadata = undefined;
    madh_default.indicator.metadata(&madh_meta);
    try std.testing.expectEqualStrings("madh(8, 27)", madh_meta.mnemonic);

    const madh_custom = try create(
        allocator,
        .moving_average_difference_hann,
        \\{"shortLength": 5, "dominantCycle": 27.5, "barComponent": 5}
        ,
    );
    defer madh_custom.deinit(allocator);
    madh_custom.indicator.metadata(&madh_meta);
    try std.testing.expectEqualStrings("madh(5, 27.5, hl/2)", madh_meta.mnemonic);

    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .moving_average_difference_hann,
            \\{"unknown": 1}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .moving_average_difference_hann,
            \\{"shortLength": null}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .moving_average_difference_hann,
            \\{"dominantCycle": null}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .moving_average_difference_hann,
            \\{"shortLength": 8.5}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .moving_average_difference_hann,
            \\{"shortLength": 0}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .moving_average_difference_hann,
            \\{"dominantCycle": 0.5}
        ),
    );
}

test "create auto correlation reversals strict" {
    const allocator = std.testing.allocator;
    const acr_default = try create(allocator, .auto_correlation_reversals, "{}");
    defer acr_default.deinit(allocator);
    var acr_meta: metadata_mod.Metadata = undefined;
    acr_default.indicator.metadata(&acr_meta);
    try std.testing.expectEqualStrings("acr(3, 48, 3, 48, 10, 24)", acr_meta.mnemonic);

    const acr_custom = try create(
        allocator,
        .auto_correlation_reversals,
        \\{"minLag": 3, "maxLag": 24, "averagingLength": 0, "highpassPeriod": 80, "smoothingPeriod": 10.5, "signChangeThreshold": 12, "source": "configured-highpass", "barComponent": 5}
        ,
    );
    defer acr_custom.deinit(allocator);
    acr_custom.indicator.metadata(&acr_meta);
    try std.testing.expectEqualStrings("acr(3, 24, 0, 80, 10.5, 12, configured-highpass, hl/2)", acr_meta.mnemonic);

    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .auto_correlation_reversals,
            \\{"unknown": 1}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .auto_correlation_reversals,
            \\{"minLag": null}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .auto_correlation_reversals,
            \\{"source": "invalid"}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .auto_correlation_reversals,
            \\{"minLag": 3.5}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .auto_correlation_reversals,
            \\{"minLag": 2}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .auto_correlation_reversals,
            \\{"highpassPeriod": 4.9}
        ),
    );
}


test "create correlation angle strict" {
    const allocator = std.testing.allocator;
    const cora_default = try create(allocator, .correlation_angle, "{}");
    defer cora_default.deinit(allocator);
    var cora_meta: metadata_mod.Metadata = undefined;
    cora_default.indicator.metadata(&cora_meta);
    try std.testing.expectEqualStrings("cora(20, 20)", cora_meta.mnemonic);
    try std.testing.expectEqualStrings("Correlation angle cora(20, 20)", cora_meta.description);

    const cora_custom = try create(
        allocator,
        .correlation_angle,
        \\{"period": 14, "inputPeriod": 0, "barComponent": 5}
        ,
    );
    defer cora_custom.deinit(allocator);
    cora_custom.indicator.metadata(&cora_meta);
    try std.testing.expectEqualStrings("cora(14, 0, hl/2)", cora_meta.mnemonic);

    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .correlation_angle,
            \\{"unknown": 1}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .correlation_angle,
            \\{"period": null}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .correlation_angle,
            \\{"period": 3.5}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .correlation_angle,
            \\{"period": 0}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .correlation_angle,
            \\{"inputPeriod": -1}
        ),
    );
}

test "create correlation trend strict" {
    const allocator = std.testing.allocator;
    const cort_default = try create(allocator, .correlation_trend, "{}");
    defer cort_default.deinit(allocator);
    var cort_meta: metadata_mod.Metadata = undefined;
    cort_default.indicator.metadata(&cort_meta);
    try std.testing.expectEqualStrings("cort(20)", cort_meta.mnemonic);
    try std.testing.expectEqualStrings("Correlation trend cort(20)", cort_meta.description);

    const cort_custom = try create(
        allocator,
        .correlation_trend,
        \\{"length": 14, "barComponent": 5}
        ,
    );
    defer cort_custom.deinit(allocator);
    cort_custom.indicator.metadata(&cort_meta);
    try std.testing.expectEqualStrings("cort(14, hl/2)", cort_meta.mnemonic);

    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .correlation_trend,
            \\{"unknown": 1}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .correlation_trend,
            \\{"length": null}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .correlation_trend,
            \\{"length": 3.5}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .correlation_trend,
            \\{"length": 0}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .correlation_trend,
            \\{"length": -2}
        ),
    );
}

test "create voss predictive filter strict" {
    const allocator = std.testing.allocator;
    const voss_default = try create(allocator, .voss_predictive_filter, "{}");
    defer voss_default.deinit(allocator);
    var voss_meta: metadata_mod.Metadata = undefined;
    voss_default.indicator.metadata(&voss_meta);
    try std.testing.expectEqualStrings("voss(20, 3, 0.25)", voss_meta.mnemonic);
    try std.testing.expectEqualStrings("Voss predictive filter voss(20, 3, 0.25)", voss_meta.description);

    const voss_custom = try create(
        allocator,
        .voss_predictive_filter,
        \\{"period": 14, "predict": 1, "bandwidth": 0.5, "barComponent": 5}
        ,
    );
    defer voss_custom.deinit(allocator);
    voss_custom.indicator.metadata(&voss_meta);
    try std.testing.expectEqualStrings("voss(14, 1, 0.5, hl/2)", voss_meta.mnemonic);

    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .voss_predictive_filter,
            \\{"unknown": 1}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .voss_predictive_filter,
            \\{"period": null}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .voss_predictive_filter,
            \\{"period": 3.5}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .voss_predictive_filter,
            \\{"predict": 1.5}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .voss_predictive_filter,
            \\{"period": 2}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .voss_predictive_filter,
            \\{"bandwidth": 0}
        ),
    );
}

test "create recursive median filter strict" {
    const allocator = std.testing.allocator;
    const rmf_default = try create(allocator, .recursive_median_filter, "{}");
    defer rmf_default.deinit(allocator);
    var rmf_meta: metadata_mod.Metadata = undefined;
    rmf_default.indicator.metadata(&rmf_meta);
    try std.testing.expectEqualStrings("rmf(12)", rmf_meta.mnemonic);
    try std.testing.expectEqualStrings("Recursive median filter rmf(12)", rmf_meta.description);

    const rmf_custom = try create(
        allocator,
        .recursive_median_filter,
        \\{"lowpassPeriod": 4.5, "barComponent": 5}
        ,
    );
    defer rmf_custom.deinit(allocator);
    rmf_custom.indicator.metadata(&rmf_meta);
    try std.testing.expectEqualStrings("rmf(4.5, hl/2)", rmf_meta.mnemonic);

    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .recursive_median_filter,
            \\{"unknown": 1}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .recursive_median_filter,
            \\{"lowpassPeriod": null}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .recursive_median_filter,
            \\{"lowpassPeriod": true}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .recursive_median_filter,
            \\{"lowpass_period": 16}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .recursive_median_filter,
            \\{"lowpassPeriod": 4}
        ),
    );
}

test "create median average adaptive filter strict" {
    const allocator = std.testing.allocator;
    const maaf_default = try create(allocator, .median_average_adaptive_filter, "{}");
    defer maaf_default.deinit(allocator);
    var maaf_meta: metadata_mod.Metadata = undefined;
    maaf_default.indicator.metadata(&maaf_meta);
    try std.testing.expectEqualStrings("maaf(0.002)", maaf_meta.mnemonic);
    try std.testing.expectEqualStrings("Median-average adaptive filter maaf(0.002)", maaf_meta.description);

    const maaf_zero = try create(
        allocator,
        .median_average_adaptive_filter,
        \\{"threshold": 0}
        ,
    );
    defer maaf_zero.deinit(allocator);
    maaf_zero.indicator.metadata(&maaf_meta);
    try std.testing.expectEqualStrings("maaf(0)", maaf_meta.mnemonic);

    const maaf_custom = try create(
        allocator,
        .median_average_adaptive_filter,
        \\{"threshold": 0.005, "barComponent": 5}
        ,
    );
    defer maaf_custom.deinit(allocator);
    maaf_custom.indicator.metadata(&maaf_meta);
    try std.testing.expectEqualStrings("maaf(0.005, hl/2)", maaf_meta.mnemonic);

    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .median_average_adaptive_filter,
            \\{"unknown": 1}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .median_average_adaptive_filter,
            \\{"threshold": 0.002, "threshold": 0.005}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .median_average_adaptive_filter,
            \\{"threshold": null}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .median_average_adaptive_filter,
            \\{"threshold": true}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .median_average_adaptive_filter,
            \\{"threshold": "0.002"}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .median_average_adaptive_filter,
            \\{"bar_component": 5}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .median_average_adaptive_filter,
            \\{"threshold": -0.001}
        ),
    );
}

test "create autotune filter strict" {
    const allocator = std.testing.allocator;
    const autf_default = try create(allocator, .auto_tune_filter, "{}");
    defer autf_default.deinit(allocator);
    var autf_meta: metadata_mod.Metadata = undefined;
    autf_default.indicator.metadata(&autf_meta);
    try std.testing.expectEqualStrings("autf(20, 0.25)", autf_meta.mnemonic);
    try std.testing.expectEqualStrings("AutoTune filter autf(20, 0.25)", autf_meta.description);

    const autf_custom = try create(
        allocator,
        .auto_tune_filter,
        \\{"window": 19, "bandwidth": 0.2, "barComponent": 5}
        ,
    );
    defer autf_custom.deinit(allocator);
    autf_custom.indicator.metadata(&autf_meta);
    try std.testing.expectEqualStrings("autf(19, 0.2, hl/2)", autf_meta.mnemonic);

    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .auto_tune_filter,
            \\{"unknown": 1}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .auto_tune_filter,
            \\{"window": null}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .auto_tune_filter,
            \\{"window": 3.5}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .auto_tune_filter,
            \\{"window": 1}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .auto_tune_filter,
            \\{"bandwidth": 0.5}
        ),
    );
}

test "create one euro filter strict" {
    const allocator = std.testing.allocator;
    const oef_default = try create(allocator, .one_euro_filter, "{}");
    defer oef_default.deinit(allocator);
    var oef_meta: metadata_mod.Metadata = undefined;
    oef_default.indicator.metadata(&oef_meta);
    try std.testing.expectEqualStrings("oef(10, 0.2)", oef_meta.mnemonic);
    try std.testing.expectEqualStrings("One Euro filter oef(10, 0.2)", oef_meta.description);

    const oef_zero_beta = try create(
        allocator,
        .one_euro_filter,
        \\{"beta": 0}
        ,
    );
    defer oef_zero_beta.deinit(allocator);
    oef_zero_beta.indicator.metadata(&oef_meta);
    try std.testing.expectEqualStrings("oef(10, 0)", oef_meta.mnemonic);

    const oef_custom = try create(
        allocator,
        .one_euro_filter,
        \\{"periodMin": 2.5, "beta": -0.2, "barComponent": 5}
        ,
    );
    defer oef_custom.deinit(allocator);
    oef_custom.indicator.metadata(&oef_meta);
    try std.testing.expectEqualStrings("oef(2.5, -0.2, hl/2)", oef_meta.mnemonic);

    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .one_euro_filter,
            \\{"unknown": 1}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .one_euro_filter,
            \\{"periodMin": 10, "periodMin": 20}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .one_euro_filter,
            \\{"periodMin": null}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .one_euro_filter,
            \\{"beta": null}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .one_euro_filter,
            \\{"periodMin": true}
        ),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .one_euro_filter,
            \\{"period_min": 10}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .one_euro_filter,
            \\{"periodMin": 0}
        ),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .one_euro_filter,
            \\{"periodMin": -5}
        ),
    );
}


test "create super passband filter strict" {
    const allocator = std.testing.allocator;
    const spbf_default = try create(allocator, .super_passband_filter, "{}");
    defer spbf_default.deinit(allocator);
    var spbf_meta: metadata_mod.Metadata = undefined;
    spbf_default.indicator.metadata(&spbf_meta);
    try std.testing.expectEqualStrings("spbf(40, 60, 50)", spbf_meta.mnemonic);
    try std.testing.expectEqualStrings("Super Passband Filter spbf(40, 60, 50)", spbf_meta.description);

    const spbf_custom = try create(
        allocator,
        .super_passband_filter,
        "{\"period1\": 20.5, \"period2\": 40.5, \"rmsWindow\": 30, \"barComponent\": 5}",
    );
    defer spbf_custom.deinit(allocator);
    spbf_custom.indicator.metadata(&spbf_meta);
    try std.testing.expectEqualStrings("spbf(20.5, 40.5, 30, hl/2)", spbf_meta.mnemonic);

    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .super_passband_filter, "{\"unknown\": 1}"),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .super_passband_filter, "{\"period1\": null}"),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .super_passband_filter, "{\"rmsWindow\": 1.5}"),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .super_passband_filter, "{\"rms_window\": 50}"),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .super_passband_filter, "{\"period1\": 2.5}"),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .super_passband_filter, "{\"rmsWindow\": 0}"),
    );
}

test "create truncated bandpass filter strict" {
    const allocator = std.testing.allocator;
    const tbpf_default = try create(allocator, .truncated_bandpass_filter, "{}");
    defer tbpf_default.deinit(allocator);
    var tbpf_meta: metadata_mod.Metadata = undefined;
    tbpf_default.indicator.metadata(&tbpf_meta);
    try std.testing.expectEqualStrings("tbpf(20, 0.1, 10)", tbpf_meta.mnemonic);
    try std.testing.expectEqualStrings("Truncated bandpass filter tbpf(20, 0.1, 10)", tbpf_meta.description);

    const tbpf_custom = try create(
        allocator,
        .truncated_bandpass_filter,
        "{\"period\": 30, \"bandwidth\": 0.25, \"length\": 15, \"barComponent\": 5}",
    );
    defer tbpf_custom.deinit(allocator);
    tbpf_custom.indicator.metadata(&tbpf_meta);
    try std.testing.expectEqualStrings("tbpf(30, 0.25, 15, hl/2)", tbpf_meta.mnemonic);

    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .truncated_bandpass_filter, "{\"unknown\": 1}"),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .truncated_bandpass_filter, "{\"period\": null}"),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .truncated_bandpass_filter, "{\"period\": 20.5}"),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .truncated_bandpass_filter, "{\"length\": 10.5}"),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .truncated_bandpass_filter, "{\"bar_component\": 1}"),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .truncated_bandpass_filter, "{\"period\": 2}"),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .truncated_bandpass_filter, "{\"length\": 98}"),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .truncated_bandpass_filter, "{\"bandwidth\": 0}"),
    );
}


test "create jack and jill strict" {
    const allocator = std.testing.allocator;
    const jnj_default = try create(allocator, .jack_and_jill, "{}");
    defer jnj_default.deinit(allocator);
    var jnj_meta: metadata_mod.Metadata = undefined;
    jnj_default.indicator.metadata(&jnj_meta);
    try std.testing.expectEqualStrings("jnj(20, 81)", jnj_meta.mnemonic);
    try std.testing.expectEqualStrings("Jack and Jill jnj(20, 81)", jnj_meta.description);

    const jnj_custom = try create(
        allocator,
        .jack_and_jill,
        "{\"period0\": 12.5, \"rmsLength\": 20, \"barComponent\": 5}",
    );
    defer jnj_custom.deinit(allocator);
    jnj_custom.indicator.metadata(&jnj_meta);
    try std.testing.expectEqualStrings("jnj(12.5, 20, hl/2)", jnj_meta.mnemonic);

    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .jack_and_jill, "{\"unknown\": 1}"),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .jack_and_jill, "{\"period0\": null}"),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .jack_and_jill, "{\"rmsLength\": 1.5}"),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .jack_and_jill, "{\"rms_length\": 81}"),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .jack_and_jill, "{\"period0\": 1.9}"),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .jack_and_jill, "{\"rmsLength\": 0}"),
    );
}

test "create quotient transform strict" {
    const allocator = std.testing.allocator;
    const quotr_default = try create(allocator, .quotient_transform, "{}");
    defer quotr_default.deinit(allocator);
    var quotr_meta: metadata_mod.Metadata = undefined;
    quotr_default.indicator.metadata(&quotr_meta);
    try std.testing.expectEqualStrings("quotr(30, 0.85)", quotr_meta.mnemonic);
    try std.testing.expectEqualStrings("Quotient Transform quotr(30, 0.85)", quotr_meta.description);

    const quotr_zero_k = try create(allocator, .quotient_transform, "{\"k\": 0}");
    defer quotr_zero_k.deinit(allocator);
    quotr_zero_k.indicator.metadata(&quotr_meta);
    try std.testing.expectEqualStrings("quotr(30, 0)", quotr_meta.mnemonic);

    const quotr_custom = try create(
        allocator,
        .quotient_transform,
        "{\"lowpassPeriod\": 30.5, \"k\": -0.4, \"barComponent\": 5}",
    );
    defer quotr_custom.deinit(allocator);
    quotr_custom.indicator.metadata(&quotr_meta);
    try std.testing.expectEqualStrings("quotr(30.5, -0.4, hl/2)", quotr_meta.mnemonic);

    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .quotient_transform, "{\"unknown\": 1}"),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .quotient_transform, "{\"lowpassPeriod\": null}"),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .quotient_transform, "{\"k\": null}"),
    );
    try std.testing.expectError(
        FactoryError.InvalidParams,
        create(allocator, .quotient_transform, "{\"lowpass_period\": 30}"),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .quotient_transform, "{\"lowpassPeriod\": 1.9}"),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .quotient_transform, "{\"k\": 1.0}"),
    );
}

fn fsaAllocationScenario(allocator: std.mem.Allocator) !void {
    const subject = try create(allocator, .fourier_series_analysis, "{}");
    defer subject.deinit(allocator);
}
test "FSA factory defaults overrides invalid params and allocation cleanup" {
    const allocator = std.testing.allocator;
    for ([_][]const u8{ "{}", "{\"fundamental\":7}", "{\"barComponent\":1}" }) |params_json| {
        const subject = try create(allocator, .fourier_series_analysis, params_json);
        defer subject.deinit(allocator);
        var meta: @import("../core/metadata.zig").Metadata = undefined;
        subject.indicator.metadata(&meta);
        try std.testing.expectEqual(@as(usize, 2), meta.outputs_len);
        try std.testing.expect(std.mem.startsWith(u8, meta.mnemonic, "fsa("));
    }
    for ([_][]const u8{ "{\"fundamental\":0}", "{\"fundamental\":6}", "{\"fundamental\":7.5}", "{\"fundamental\":true}", "{\"fundamental\":null}", "{\"bandwidth\":0.2}" }) |params_json| {
        if (create(allocator, .fourier_series_analysis, params_json)) |subject| {
            subject.deinit(allocator);
            return error.TestUnexpectedResult;
        } else |_| {}
    }
    try std.testing.checkAllAllocationFailures(allocator, fsaAllocationScenario, .{});
}

fn reviAllocationScenario(allocator: std.mem.Allocator) !void {
    const subject = try create(allocator, .reversion_index, "{}");
    defer subject.deinit(allocator);
}

test "create reversion index strict" {
    const allocator = std.testing.allocator;
    const revi_default = try create(allocator, .reversion_index, "{}");
    defer revi_default.deinit(allocator);
    var revi_meta: metadata_mod.Metadata = undefined;
    revi_default.indicator.metadata(&revi_meta);
    try std.testing.expectEqualStrings("revi(20, 8, 4)", revi_meta.mnemonic);
    try std.testing.expectEqualStrings("Reversion Index revi(20, 8, 4)", revi_meta.description);
    try std.testing.expectEqual(@as(usize, 4), revi_meta.outputs_len);

    const revi_custom = try create(
        allocator,
        .reversion_index,
        "{\"length\": 10, \"smoothPeriod\": 8.5, \"triggerPeriod\": 4.5, \"barComponent\": 5}",
    );
    defer revi_custom.deinit(allocator);
    revi_custom.indicator.metadata(&revi_meta);
    try std.testing.expectEqualStrings("revi(10, 8.5, 4.5, hl/2)", revi_meta.mnemonic);

    for ([_][]const u8{
        "{\"unknown\": 1}",
        "{\"smooth_period\": 8}",
        "{\"trigger_period\": 4}",
        "{\"bar_component\": 5}",
        "{\"length\": 0}",
        "{\"length\": 1.5}",
        "{\"length\": null}",
    }) |bad_json| {
        try std.testing.expectError(FactoryError.InvalidParams, create(allocator, .reversion_index, bad_json));
    }
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .reversion_index, "{\"smoothPeriod\": 0}"),
    );
    try std.testing.expectError(
        FactoryError.IndicatorInitFailed,
        create(allocator, .reversion_index, "{\"triggerPeriod\": -1}"),
    );
    try std.testing.checkAllAllocationFailures(allocator, reviAllocationScenario, .{});
}

test "FisherDeviationScaledOscillator factory defaults and overrides" {
    const allocator = std.testing.allocator;
    const id = Identifier.fisher_deviation_scaled_oscillator;
    try std.testing.expectEqualStrings("fisherDeviationScaledOscillator", id.asStr());
    try std.testing.expectEqual(id, Identifier.fromStr(id.asStr()).?);

    const default_instance = try create(allocator, id, "{}");
    defer default_instance.deinit(allocator);
    var metadata: metadata_mod.Metadata = undefined;
    default_instance.indicator.metadata(&metadata);
    try std.testing.expectEqualStrings("fdso(40)", metadata.mnemonic);

    const custom_instance = try create(allocator, id, "{\"period\":41,\"barComponent\":5}");
    defer custom_instance.deinit(allocator);
    custom_instance.indicator.metadata(&metadata);
    try std.testing.expectEqualStrings("fdso(41, hl/2)", metadata.mnemonic);

    try std.testing.expectError(FactoryError.IndicatorInitFailed, create(allocator, id, "{\"period\":0}"));
    for ([_][]const u8{
        "{\"period\":40.5}",
        "{\"period\":null}",
        "{\"barComponent\":99}",
        "{\"unknown\":1}",
    }) |parameters| {
        try std.testing.expectError(FactoryError.InvalidParams, create(allocator, id, parameters));
    }
}

test "ADASUS factory applies defaults and validates overrides" {
    const testing = std.testing;
    const Metadata = @import("../core/metadata.zig").Metadata;
    const allocator = testing.allocator;
    const identifier = Identifier.adaptive_super_smoother;
    try testing.expectEqualStrings("adaptiveSuperSmoother", identifier.asStr());
    try testing.expectEqual(identifier, Identifier.fromStr(identifier.asStr()).?);

    const defaults = try create(allocator, identifier, "{}");
    defer defaults.deinit(allocator);
    var metadata: Metadata = undefined;
    defaults.indicator.metadata(&metadata);
    try testing.expectEqualStrings("adasus(20, 81)", metadata.mnemonic);

    const configured = try create(allocator, identifier,
        \\{"period0":12.5,"rmsLength":1,"barComponent":0,"quoteComponent":0,"tradeComponent":1}
    );
    defer configured.deinit(allocator);
    configured.indicator.metadata(&metadata);
    try testing.expectEqualStrings("adasus(12.5, 1, o, b, v)", metadata.mnemonic);

    for ([_][]const u8{
        "{\"period0\":0}",         "{\"period0\":true}", "{\"period0\":\"20\"}",
        "{\"rmsLength\":0}",       "{\"rmsLength\":1.5}", "{\"rmsLength\":null}",
        "{\"unknown\":1}",
    }) |params| {
        try testing.expectError(FactoryError.InvalidParams, create(allocator, identifier, params));
    }
}
