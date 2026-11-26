const std = @import("std");
const math = std.math;

const entities = @import("entities");
const Bar = entities.Bar;
const Quote = entities.Quote;
const Trade = entities.Trade;
const Scalar = entities.Scalar;
const bar_component = entities.bar_component;
const quote_component = entities.quote_component;
const trade_component = entities.trade_component;
const indicator_mod = @import("../../core/indicator.zig");
const build_metadata_mod = @import("../../core/build_metadata.zig");
const component_triple_mnemonic_mod = @import("../../core/component_triple_mnemonic.zig");
const descriptor_mod = @import("../../core/descriptor.zig");
const identifier_mod = @import("../../core/identifier.zig");
const metadata_mod = @import("../../core/metadata.zig");
const output_metadata_mod = @import("../../core/output_metadata.zig");
const shape_mod = @import("../../core/outputs/shape.zig");
const heatmap_mod = @import("../../core/outputs/heatmap.zig");

const OutputArray = indicator_mod.OutputArray;
const Identifier = identifier_mod.Identifier;
const Metadata = metadata_mod.Metadata;
const Heatmap = heatmap_mod.Heatmap;

const two_pi: f64 = 2.0 * math.pi;
const four_pi: f64 = 4.0 * math.pi;
const log_ten: f64 = math.ln10;
const db_cap: f64 = 20.0;
const centroid_db_limit: f64 = 3.0;
const dominant_cycle_floor: f64 = 8.0;
const dominant_cycle_fallback: f64 = 20.0;
const initial_delta: f64 = 0.1;

/// Output indices for Ehlers' Filter Bank Spectrum indicator.
pub const FilterBankSpectrumOutput = enum(u8) {
    value = 1,
    dominant_cycle = 2,
    sine = 3,
    cosine = 4,
};

/// Parameters to create a `FilterBankSpectrum`.
///
/// Defaults correspond to Ehlers' March 2008 article settings.
pub const FilterBankSpectrumParams = struct {
    min_period: i32 = 8,
    max_period: i32 = 50,
    centroid_min_period: i32 = 10,
    highpass_period: f64 = 40.0,
    median_length: i32 = 10,
    bandwidth: f64 = 0.15,
    bar_component: ?bar_component.BarComponent = null,
    quote_component: ?quote_component.QuoteComponent = null,
    trade_component: ?trade_component.TradeComponent = null,
};

pub const Params = FilterBankSpectrumParams;

pub fn defaultParams() FilterBankSpectrumParams {
    return .{};
}

pub const Error = error{
    InvalidMinPeriod,
    InvalidMaxPeriod,
    InvalidCentroidMinPeriod,
    SpectrumRangeTooLarge,
    InvalidMedianLength,
    InvalidHighpassPeriod,
    InvalidBandwidth,
    UnstableHighpassCoefficient,
    InvalidSample,
    NumericOverflow,
    MnemonicTooLong,
    OutOfMemory,
};

fn normalizeZero(number: f64) f64 {
    return if (number == 0.0) 0.0 else number;
}

fn formatMnemonicInternal(
    buffer: []u8,
    prefix: []const u8,
    params: FilterBankSpectrumParams,
) Error![]const u8 {
    const bar_comp = params.bar_component orelse bar_component.default_bar_component;
    const quote_comp = params.quote_component orelse quote_component.default_quote_component;
    const trade_comp = params.trade_component orelse trade_component.default_trade_component;

    var triple_storage: [64]u8 = undefined;
    const comp_suffix = component_triple_mnemonic_mod.componentTripleMnemonic(
        &triple_storage,
        bar_comp,
        quote_comp,
        trade_comp,
    );

    return std.fmt.bufPrint(buffer, "{s}({d}, {d}, {d}, {d}, {d}, {d}{s})", .{
        prefix,
        params.min_period,
        params.max_period,
        params.centroid_min_period,
        normalizeZero(params.highpass_period),
        params.median_length,
        normalizeZero(params.bandwidth),
        comp_suffix,
    }) catch return error.MnemonicTooLong;
}

/// Builds the primary heatmap mnemonic into `buffer`.
pub fn mnemonic(buffer: []u8, params: FilterBankSpectrumParams) Error![]const u8 {
    return formatMnemonicInternal(buffer, "fbs", params);
}

/// Builds the dominant-cycle mnemonic into `buffer`.
pub fn dominantCycleMnemonic(buffer: []u8, params: FilterBankSpectrumParams) Error![]const u8 {
    return formatMnemonicInternal(buffer, "fbs-dc", params);
}

/// Builds the tuned sine mnemonic into `buffer`.
pub fn sineMnemonic(buffer: []u8, params: FilterBankSpectrumParams) Error![]const u8 {
    return formatMnemonicInternal(buffer, "fbs-sine", params);
}

/// Builds the tuned cosine mnemonic into `buffer`.
pub fn cosineMnemonic(buffer: []u8, params: FilterBankSpectrumParams) Error![]const u8 {
    return formatMnemonicInternal(buffer, "fbs-cosine", params);
}

/// Transformed dB spectrum heatmap column, dominant cycle, and tuned sine/cosine per observation.
pub const SpectrumOutput = struct {
    heatmap: Heatmap,
    dominant_cycle: f64,
    sine: f64,
    cosine: f64,
};

/// Snapshot of committed internal filter-bank state.
pub const SpectrumState = struct {
    high_pass: f64,
    smoothed_high_pass: f64,
    delta: f64,
    centroid: f64,
    tuned_period: f64,
    sine: f64,
    cosine: f64,
    amplitudes_storage: [heatmap_mod.max_heatmap_values]f64 = [_]f64{0.0} ** heatmap_mod.max_heatmap_values,
    decibels_storage: [heatmap_mod.max_heatmap_values]f64 = [_]f64{0.0} ** heatmap_mod.max_heatmap_values,
    bins_len: usize,

    pub fn amplitudesSlice(self: *const SpectrumState) []const f64 {
        return self.amplitudes_storage[0..self.bins_len];
    }

    pub fn decibelsSlice(self: *const SpectrumState) []const f64 {
        return self.decibels_storage[0..self.bins_len];
    }

    pub fn eql(self: *const SpectrumState, other: *const SpectrumState) bool {
        if (self.bins_len != other.bins_len) return false;
        if (self.high_pass != other.high_pass) return false;
        if (self.smoothed_high_pass != other.smoothed_high_pass) return false;
        if (self.delta != other.delta) return false;
        if (self.centroid != other.centroid) return false;
        if (self.tuned_period != other.tuned_period) return false;
        if (self.sine != other.sine) return false;
        if (self.cosine != other.cosine) return false;
        if (!std.mem.eql(f64, self.amplitudesSlice(), other.amplitudesSlice())) return false;
        return std.mem.eql(f64, self.decibelsSlice(), other.decibelsSlice());
    }
};

/// Validated numeric parameters resolved at construction time.
pub const ResolvedParams = struct {
    min_period: usize,
    max_period: usize,
    centroid_min_period: usize,
    highpass_period: f64,
    median_length: usize,
    bandwidth: f64,
};

fn channelAlpha(period: f64, delta: f64) f64 {
    const cosine_term = @cos((four_pi * delta) / period);
    if (cosine_term == 0.0) {
        return math.nan(f64);
    }
    const gamma = 1.0 / cosine_term;
    const radicand = gamma * gamma - 1.0;
    if (radicand < 0.0) {
        return math.nan(f64);
    }
    return gamma - @sqrt(radicand);
}

/// Ehlers' March 2008 Filter Bank Spectrum indicator.
pub const FilterBankSpectrum = struct {
    allocator: std.mem.Allocator,
    resolved: ResolvedParams,
    bins_len: usize,
    warmup_count: usize,
    highpass_alpha: f64,
    betas: [heatmap_mod.max_heatmap_values]f64 = [_]f64{0.0} ** heatmap_mod.max_heatmap_values,
    centroid_history: []f64,
    next_centroid_history: []f64,
    ordered_centroids: []f64,
    sample_count: usize = 0,
    previous_price: f64 = 0.0,
    highpass_history: [6]f64 = [_]f64{0.0} ** 6,
    smoothed_high_pass: f64 = 0.0,
    old_inphase: [heatmap_mod.max_heatmap_values]f64 = [_]f64{0.0} ** heatmap_mod.max_heatmap_values,
    older_inphase: [heatmap_mod.max_heatmap_values]f64 = [_]f64{0.0} ** heatmap_mod.max_heatmap_values,
    old_quadrature: [heatmap_mod.max_heatmap_values]f64 = [_]f64{0.0} ** heatmap_mod.max_heatmap_values,
    older_quadrature: [heatmap_mod.max_heatmap_values]f64 = [_]f64{0.0} ** heatmap_mod.max_heatmap_values,
    old_real: [heatmap_mod.max_heatmap_values]f64 = [_]f64{0.0} ** heatmap_mod.max_heatmap_values,
    older_real: [heatmap_mod.max_heatmap_values]f64 = [_]f64{0.0} ** heatmap_mod.max_heatmap_values,
    old_imag: [heatmap_mod.max_heatmap_values]f64 = [_]f64{0.0} ** heatmap_mod.max_heatmap_values,
    older_imag: [heatmap_mod.max_heatmap_values]f64 = [_]f64{0.0} ** heatmap_mod.max_heatmap_values,
    amplitudes: [heatmap_mod.max_heatmap_values]f64 = [_]f64{0.0} ** heatmap_mod.max_heatmap_values,
    decibels: [heatmap_mod.max_heatmap_values]f64 = [_]f64{0.0} ** heatmap_mod.max_heatmap_values,
    centroid: f64 = 0.0,
    tuned_period: f64 = 0.0,
    delta: f64 = initial_delta,
    sine: f64 = 0.0,
    older_sine: f64 = 0.0,
    cosine: f64 = 0.0,
    last_output: SpectrumOutput,
    bar_func: bar_component.BarFunc,
    quote_func: quote_component.QuoteFunc,
    trade_func: trade_component.TradeFunc,
    mnemonic_storage: [output_metadata_mod.max_mnemonic_len]u8,
    mnemonic_len: usize,
    description_storage: [output_metadata_mod.max_description_len]u8,
    description_len: usize,
    mnemonic_dc_storage: [output_metadata_mod.max_mnemonic_len]u8,
    mnemonic_dc_len: usize,
    description_dc_storage: [output_metadata_mod.max_description_len]u8,
    description_dc_len: usize,
    mnemonic_sine_storage: [output_metadata_mod.max_mnemonic_len]u8,
    mnemonic_sine_len: usize,
    description_sine_storage: [output_metadata_mod.max_description_len]u8,
    description_sine_len: usize,
    mnemonic_cosine_storage: [output_metadata_mod.max_mnemonic_len]u8,
    mnemonic_cosine_len: usize,
    description_cosine_storage: [output_metadata_mod.max_description_len]u8,
    description_cosine_len: usize,

    pub fn init(
        allocator: std.mem.Allocator,
        params: FilterBankSpectrumParams,
    ) Error!FilterBankSpectrum {
        if (params.min_period < 8) {
            return error.InvalidMinPeriod;
        }
        if (params.max_period < params.min_period) {
            return error.InvalidMaxPeriod;
        }
        const span = @as(i64, params.max_period) - @as(i64, params.min_period) + 1;
        if (span > heatmap_mod.max_heatmap_values) {
            return error.SpectrumRangeTooLarge;
        }
        if (params.centroid_min_period < params.min_period or params.centroid_min_period > params.max_period) {
            return error.InvalidCentroidMinPeriod;
        }
        if (params.median_length < 1) {
            return error.InvalidMedianLength;
        }
        if (!math.isFinite(params.highpass_period) or params.highpass_period <= 4.0) {
            return error.InvalidHighpassPeriod;
        }
        if (!math.isFinite(params.bandwidth) or params.bandwidth <= 0.0 or params.bandwidth > 0.5) {
            return error.InvalidBandwidth;
        }

        const omega = two_pi / params.highpass_period;
        const cosine_omega = @cos(omega);
        if (cosine_omega == 0.0) {
            return error.UnstableHighpassCoefficient;
        }
        const highpass_alpha = (1.0 - @sin(omega)) / cosine_omega;
        if (!math.isFinite(highpass_alpha)) {
            return error.UnstableHighpassCoefficient;
        }

        const min_period: usize = @intCast(params.min_period);
        const max_period: usize = @intCast(params.max_period);
        const centroid_min_period: usize = @intCast(params.centroid_min_period);
        const median_length: usize = @intCast(params.median_length);
        const bins_len: usize = @intCast(span);
        const warmup_count: usize = @max(@as(usize, 6), median_length - 1);

        const centroid_history = allocator.alloc(f64, median_length) catch return error.OutOfMemory;
        errdefer allocator.free(centroid_history);
        const next_centroid_history = allocator.alloc(f64, median_length) catch return error.OutOfMemory;
        errdefer allocator.free(next_centroid_history);
        const ordered_centroids = allocator.alloc(f64, median_length) catch return error.OutOfMemory;
        errdefer allocator.free(ordered_centroids);

        @memset(centroid_history, 0.0);
        @memset(next_centroid_history, 0.0);
        @memset(ordered_centroids, 0.0);

        var betas = [_]f64{0.0} ** heatmap_mod.max_heatmap_values;
        for (0..bins_len) |channel_index| {
            const period_float: f64 = @floatFromInt(min_period + channel_index);
            betas[channel_index] = @cos(two_pi / period_float);
        }

        const bar_comp = params.bar_component orelse bar_component.default_bar_component;
        const quote_comp = params.quote_component orelse quote_component.default_quote_component;
        const trade_comp = params.trade_component orelse trade_component.default_trade_component;

        var mnemonic_storage: [output_metadata_mod.max_mnemonic_len]u8 = undefined;
        const mn = try mnemonic(&mnemonic_storage, params);

        var description_storage: [output_metadata_mod.max_description_len]u8 = undefined;
        const desc = std.fmt.bufPrint(&description_storage, "Filter bank spectrum {s}", .{mn}) catch
            return error.MnemonicTooLong;

        var mnemonic_dc_storage: [output_metadata_mod.max_mnemonic_len]u8 = undefined;
        const mn_dc = try dominantCycleMnemonic(&mnemonic_dc_storage, params);

        var description_dc_storage: [output_metadata_mod.max_description_len]u8 = undefined;
        const desc_dc = std.fmt.bufPrint(
            &description_dc_storage,
            "Filter bank spectrum dominant cycle {s}",
            .{mn_dc},
        ) catch return error.MnemonicTooLong;

        var mnemonic_sine_storage: [output_metadata_mod.max_mnemonic_len]u8 = undefined;
        const mn_sine = try sineMnemonic(&mnemonic_sine_storage, params);

        var description_sine_storage: [output_metadata_mod.max_description_len]u8 = undefined;
        const desc_sine = std.fmt.bufPrint(
            &description_sine_storage,
            "Filter bank spectrum sine {s}",
            .{mn_sine},
        ) catch return error.MnemonicTooLong;

        var mnemonic_cosine_storage: [output_metadata_mod.max_mnemonic_len]u8 = undefined;
        const mn_cosine = try cosineMnemonic(&mnemonic_cosine_storage, params);

        var description_cosine_storage: [output_metadata_mod.max_description_len]u8 = undefined;
        const desc_cosine = std.fmt.bufPrint(
            &description_cosine_storage,
            "Filter bank spectrum cosine {s}",
            .{mn_cosine},
        ) catch return error.MnemonicTooLong;

        const resolved = ResolvedParams{
            .min_period = min_period,
            .max_period = max_period,
            .centroid_min_period = centroid_min_period,
            .highpass_period = params.highpass_period,
            .median_length = median_length,
            .bandwidth = params.bandwidth,
        };

        return .{
            .allocator = allocator,
            .resolved = resolved,
            .bins_len = bins_len,
            .warmup_count = warmup_count,
            .highpass_alpha = highpass_alpha,
            .betas = betas,
            .centroid_history = centroid_history,
            .next_centroid_history = next_centroid_history,
            .ordered_centroids = ordered_centroids,
            .last_output = .{
                .heatmap = Heatmap.empty(0, @floatFromInt(min_period), @floatFromInt(max_period), 1.0),
                .dominant_cycle = math.nan(f64),
                .sine = math.nan(f64),
                .cosine = math.nan(f64),
            },
            .bar_func = bar_component.componentValue(bar_comp),
            .quote_func = quote_component.componentValue(quote_comp),
            .trade_func = trade_component.componentValue(trade_comp),
            .mnemonic_storage = mnemonic_storage,
            .mnemonic_len = mn.len,
            .description_storage = description_storage,
            .description_len = desc.len,
            .mnemonic_dc_storage = mnemonic_dc_storage,
            .mnemonic_dc_len = mn_dc.len,
            .description_dc_storage = description_dc_storage,
            .description_dc_len = desc_dc.len,
            .mnemonic_sine_storage = mnemonic_sine_storage,
            .mnemonic_sine_len = mn_sine.len,
            .description_sine_storage = description_sine_storage,
            .description_sine_len = desc_sine.len,
            .mnemonic_cosine_storage = mnemonic_cosine_storage,
            .mnemonic_cosine_len = mn_cosine.len,
            .description_cosine_storage = description_cosine_storage,
            .description_cosine_len = desc_cosine.len,
        };
    }

    pub fn initDefault(allocator: std.mem.Allocator) Error!FilterBankSpectrum {
        return init(allocator, defaultParams());
    }

    pub fn deinit(self: *FilterBankSpectrum) void {
        self.allocator.free(self.centroid_history);
        self.allocator.free(self.next_centroid_history);
        self.allocator.free(self.ordered_centroids);
    }

    pub fn reset(self: *FilterBankSpectrum) void {
        self.sample_count = 0;
        self.previous_price = 0.0;
        self.highpass_history = [_]f64{0.0} ** 6;
        self.smoothed_high_pass = 0.0;
        @memset(&self.old_inphase, 0.0);
        @memset(&self.older_inphase, 0.0);
        @memset(&self.old_quadrature, 0.0);
        @memset(&self.older_quadrature, 0.0);
        @memset(&self.old_real, 0.0);
        @memset(&self.older_real, 0.0);
        @memset(&self.old_imag, 0.0);
        @memset(&self.older_imag, 0.0);
        @memset(&self.amplitudes, 0.0);
        @memset(&self.decibels, 0.0);
        @memset(self.centroid_history, 0.0);
        @memset(self.next_centroid_history, 0.0);
        @memset(self.ordered_centroids, 0.0);
        self.centroid = 0.0;
        self.tuned_period = 0.0;
        self.delta = initial_delta;
        self.sine = 0.0;
        self.older_sine = 0.0;
        self.cosine = 0.0;
        self.last_output = .{
            .heatmap = Heatmap.empty(
                0,
                @floatFromInt(self.resolved.min_period),
                @floatFromInt(self.resolved.max_period),
                1.0,
            ),
            .dominant_cycle = math.nan(f64),
            .sine = math.nan(f64),
            .cosine = math.nan(f64),
        };
    }

    pub fn fixSlices(self: *FilterBankSpectrum) void {
        _ = self;
    }

    pub fn mnemonicText(self: *const FilterBankSpectrum) []const u8 {
        return self.mnemonic_storage[0..self.mnemonic_len];
    }

    fn descriptionText(self: *const FilterBankSpectrum) []const u8 {
        return self.description_storage[0..self.description_len];
    }

    pub fn dominantCycleMnemonicText(self: *const FilterBankSpectrum) []const u8 {
        return self.mnemonic_dc_storage[0..self.mnemonic_dc_len];
    }

    fn dominantCycleDescriptionText(self: *const FilterBankSpectrum) []const u8 {
        return self.description_dc_storage[0..self.description_dc_len];
    }

    pub fn sineMnemonicText(self: *const FilterBankSpectrum) []const u8 {
        return self.mnemonic_sine_storage[0..self.mnemonic_sine_len];
    }

    fn sineDescriptionText(self: *const FilterBankSpectrum) []const u8 {
        return self.description_sine_storage[0..self.description_sine_len];
    }

    pub fn cosineMnemonicText(self: *const FilterBankSpectrum) []const u8 {
        return self.mnemonic_cosine_storage[0..self.mnemonic_cosine_len];
    }

    fn cosineDescriptionText(self: *const FilterBankSpectrum) []const u8 {
        return self.description_cosine_storage[0..self.description_cosine_len];
    }

    pub fn parameters(self: *const FilterBankSpectrum) ResolvedParams {
        return self.resolved;
    }

    pub fn minPeriod(self: *const FilterBankSpectrum) usize {
        return self.resolved.min_period;
    }

    pub fn maxPeriod(self: *const FilterBankSpectrum) usize {
        return self.resolved.max_period;
    }

    pub fn warmupBars(self: *const FilterBankSpectrum) usize {
        return self.warmup_count;
    }

    pub fn samplesSeen(self: *const FilterBankSpectrum) usize {
        return self.sample_count;
    }

    pub fn state(self: *const FilterBankSpectrum) SpectrumState {
        var out_state = SpectrumState{
            .high_pass = self.highpass_history[0],
            .smoothed_high_pass = self.smoothed_high_pass,
            .delta = self.delta,
            .centroid = self.centroid,
            .tuned_period = self.tuned_period,
            .sine = self.sine,
            .cosine = self.cosine,
            .bins_len = self.bins_len,
        };
        @memcpy(out_state.amplitudes_storage[0..self.bins_len], self.amplitudes[0..self.bins_len]);
        @memcpy(out_state.decibels_storage[0..self.bins_len], self.decibels[0..self.bins_len]);
        return out_state;
    }

    pub fn output(self: *const FilterBankSpectrum) SpectrumOutput {
        return self.last_output;
    }

    pub fn tryUpdate(self: *FilterBankSpectrum, sample: f64, time: i64) Error!SpectrumOutput {
        if (math.isInf(sample)) {
            return error.InvalidSample;
        }
        const min_float: f64 = @floatFromInt(self.resolved.min_period);
        const max_float: f64 = @floatFromInt(self.resolved.max_period);
        if (math.isNan(sample)) {
            return .{
                .heatmap = Heatmap.empty(time, min_float, max_float, 1.0),
                .dominant_cycle = math.nan(f64),
                .sine = math.nan(f64),
                .cosine = math.nan(f64),
            };
        }

        const bar_number = self.sample_count + 1;
        const high_pass = 0.5 * (1.0 + self.highpass_alpha) * (sample - self.previous_price) +
            self.highpass_alpha * self.highpass_history[0];
        var smooth = (high_pass +
            2.0 * self.highpass_history[0] +
            3.0 * self.highpass_history[1] +
            3.0 * self.highpass_history[2] +
            2.0 * self.highpass_history[3] +
            self.highpass_history[4]) / 12.0;
        if (bar_number < 7) {
            smooth = sample - self.previous_price;
        }
        if (bar_number == 1) {
            smooth = 0.0;
        }
        if (!math.isFinite(high_pass) or !math.isFinite(smooth)) {
            return error.NumericOverflow;
        }

        const bar_float: f64 = @floatFromInt(bar_number);
        const delta = @max(self.resolved.bandwidth, -0.015 * bar_float + 0.5);

        var current_inphase = [_]f64{0.0} ** heatmap_mod.max_heatmap_values;
        var current_quadrature = [_]f64{0.0} ** heatmap_mod.max_heatmap_values;
        var real_parts = [_]f64{0.0} ** heatmap_mod.max_heatmap_values;
        var imag_parts = [_]f64{0.0} ** heatmap_mod.max_heatmap_values;
        var powers = [_]f64{0.0} ** heatmap_mod.max_heatmap_values;
        var maximum: f64 = 0.0;

        if (bar_number > 6) {
            for (0..self.bins_len) |channel_index| {
                const period_float: f64 = @floatFromInt(self.resolved.min_period + channel_index);
                const alpha = channelAlpha(period_float, delta);
                const beta = self.betas[channel_index];
                const inphase_value = smooth;
                const quadrature_value = (period_float / two_pi) * (smooth - self.smoothed_high_pass);
                const real_value = 0.5 * (1.0 - alpha) * (inphase_value - self.older_inphase[channel_index]) +
                    beta * (1.0 + alpha) * self.old_real[channel_index] -
                    alpha * self.older_real[channel_index];
                const imag_value = 0.5 * (1.0 - alpha) * (quadrature_value - self.older_quadrature[channel_index]) +
                    beta * (1.0 + alpha) * self.old_imag[channel_index] -
                    alpha * self.older_imag[channel_index];
                const power_value = real_value * real_value + imag_value * imag_value;
                if (!math.isFinite(quadrature_value) or
                    !math.isFinite(real_value) or
                    !math.isFinite(imag_value) or
                    !math.isFinite(power_value))
                {
                    return error.NumericOverflow;
                }
                current_inphase[channel_index] = inphase_value;
                current_quadrature[channel_index] = quadrature_value;
                real_parts[channel_index] = real_value;
                imag_parts[channel_index] = imag_value;
                powers[channel_index] = power_value;
                if (channel_index == 0 or power_value > maximum) {
                    maximum = power_value;
                }
            }
        }

        var next_decibels: [heatmap_mod.max_heatmap_values]f64 = undefined;
        @memcpy(next_decibels[0..self.bins_len], self.decibels[0..self.bins_len]);
        for (0..self.bins_len) |channel_index| {
            const power_value = powers[channel_index];
            if (maximum != 0.0 and power_value / maximum > 0.0) {
                next_decibels[channel_index] = -10.0 * @log(0.01 / (1.0 - 0.99 * power_value / maximum)) / log_ten;
            }
            if (next_decibels[channel_index] > db_cap) {
                next_decibels[channel_index] = db_cap;
            }
            if (!math.isFinite(next_decibels[channel_index])) {
                return error.NumericOverflow;
            }
        }

        var numerator: f64 = 0.0;
        var denominator: f64 = 0.0;
        var next_centroid = self.centroid;
        for (0..self.bins_len) |channel_index| {
            const period = self.resolved.min_period + channel_index;
            if (period >= self.resolved.centroid_min_period) {
                if (next_decibels[channel_index] <= centroid_db_limit) {
                    const weight = db_cap - next_decibels[channel_index];
                    const period_float: f64 = @floatFromInt(period);
                    numerator += period_float * weight;
                    denominator += weight;
                }
                if (denominator != 0.0) {
                    next_centroid = numerator / denominator;
                }
            }
        }

        const median_length = self.resolved.median_length;
        self.next_centroid_history[0] = next_centroid;
        if (median_length > 1) {
            @memcpy(
                self.next_centroid_history[1..median_length],
                self.centroid_history[0 .. median_length - 1],
            );
        }
        @memcpy(self.ordered_centroids, self.next_centroid_history);
        std.mem.sort(f64, self.ordered_centroids, {}, std.sort.asc(f64));

        const middle = median_length / 2;
        var dominant = if (median_length % 2 != 0)
            self.ordered_centroids[middle]
        else
            (self.ordered_centroids[middle - 1] + self.ordered_centroids[middle]) / 2.0;
        if (dominant < dominant_cycle_floor) {
            dominant = dominant_cycle_fallback;
        }

        const tuned_alpha = channelAlpha(dominant, delta);
        const tuned_beta = @cos(two_pi / dominant);
        const next_sine = 0.5 * (1.0 - tuned_alpha) * (smooth - self.smoothed_high_pass) +
            tuned_beta * (1.0 + tuned_alpha) * self.sine -
            tuned_alpha * self.older_sine;
        const next_cosine = (dominant / two_pi) * (next_sine - self.sine);

        if (!math.isFinite(next_centroid) or
            !math.isFinite(dominant) or
            !math.isFinite(next_sine) or
            !math.isFinite(next_cosine))
        {
            return error.NumericOverflow;
        }

        @memcpy(self.older_inphase[0..self.bins_len], self.old_inphase[0..self.bins_len]);
        @memcpy(self.old_inphase[0..self.bins_len], current_inphase[0..self.bins_len]);
        @memcpy(self.older_quadrature[0..self.bins_len], self.old_quadrature[0..self.bins_len]);
        @memcpy(self.old_quadrature[0..self.bins_len], current_quadrature[0..self.bins_len]);
        @memcpy(self.older_real[0..self.bins_len], self.old_real[0..self.bins_len]);
        @memcpy(self.old_real[0..self.bins_len], real_parts[0..self.bins_len]);
        @memcpy(self.older_imag[0..self.bins_len], self.old_imag[0..self.bins_len]);
        @memcpy(self.old_imag[0..self.bins_len], imag_parts[0..self.bins_len]);
        @memcpy(self.amplitudes[0..self.bins_len], powers[0..self.bins_len]);
        @memcpy(self.decibels[0..self.bins_len], next_decibels[0..self.bins_len]);

        var lag_index: usize = 5;
        while (lag_index >= 1) : (lag_index -= 1) {
            self.highpass_history[lag_index] = self.highpass_history[lag_index - 1];
        }
        self.highpass_history[0] = high_pass;
        self.smoothed_high_pass = smooth;
        self.previous_price = sample;
        self.centroid = next_centroid;
        @memcpy(self.centroid_history, self.next_centroid_history);
        self.tuned_period = dominant;
        self.delta = delta;
        self.older_sine = self.sine;
        self.sine = next_sine;
        self.cosine = next_cosine;
        self.sample_count = bar_number;

        const current_output: SpectrumOutput = if (self.sample_count > self.warmup_count) blk: {
            const active_values = next_decibels[0..self.bins_len];
            var value_min = active_values[0];
            var value_max = active_values[0];
            for (active_values[1..]) |channel_value| {
                if (channel_value < value_min) value_min = channel_value;
                if (channel_value > value_max) value_max = channel_value;
            }
            break :blk .{
                .heatmap = Heatmap.new(time, min_float, max_float, 1.0, value_min, value_max, active_values),
                .dominant_cycle = dominant,
                .sine = next_sine,
                .cosine = next_cosine,
            };
        } else .{
            .heatmap = Heatmap.empty(time, min_float, max_float, 1.0),
            .dominant_cycle = math.nan(f64),
            .sine = math.nan(f64),
            .cosine = math.nan(f64),
        };

        self.last_output = current_output;
        return current_output;
    }

    pub fn update(self: *FilterBankSpectrum, sample: f64, time: i64) SpectrumOutput {
        return self.tryUpdate(sample, time) catch |err| {
            std.debug.panic("FilterBankSpectrum.update failed: {s}", .{@errorName(err)});
        };
    }

    pub const updateSample = update;

    fn wrapEntity(time: i64, out_value: SpectrumOutput) OutputArray {
        var arr = OutputArray{};
        arr.append(.{ .heatmap = out_value.heatmap });
        arr.append(.{ .scalar = .{ .time = time, .value = out_value.dominant_cycle } });
        arr.append(.{ .scalar = .{ .time = time, .value = out_value.sine } });
        arr.append(.{ .scalar = .{ .time = time, .value = out_value.cosine } });
        return arr;
    }

    pub fn updateScalar(self: *FilterBankSpectrum, sample: *const Scalar) OutputArray {
        return wrapEntity(sample.time, self.update(sample.value, sample.time));
    }

    pub fn updateBar(self: *FilterBankSpectrum, sample: *const Bar) OutputArray {
        return wrapEntity(sample.time, self.update(self.bar_func(sample.*), sample.time));
    }

    pub fn updateQuote(self: *FilterBankSpectrum, sample: *const Quote) OutputArray {
        return wrapEntity(sample.time, self.update(self.quote_func(sample.*), sample.time));
    }

    pub fn updateTrade(self: *FilterBankSpectrum, sample: *const Trade) OutputArray {
        return wrapEntity(sample.time, self.update(self.trade_func(sample.*), sample.time));
    }

    pub fn isPrimed(self: *const FilterBankSpectrum) bool {
        return self.sample_count > self.warmup_count;
    }

    pub fn getMetadata(self: *const FilterBankSpectrum, out: *Metadata) void {
        const mn = self.mnemonicText();
        const desc = self.descriptionText();
        const texts = [_]build_metadata_mod.OutputText{
            .{ .mnemonic = mn, .description = desc },
            .{
                .mnemonic = self.dominantCycleMnemonicText(),
                .description = self.dominantCycleDescriptionText(),
            },
            .{
                .mnemonic = self.sineMnemonicText(),
                .description = self.sineDescriptionText(),
            },
            .{
                .mnemonic = self.cosineMnemonicText(),
                .description = self.cosineDescriptionText(),
            },
        };
        build_metadata_mod.buildMetadata(out, .filter_bank_spectrum, mn, desc, &texts);
    }

    pub fn indicator(self: *FilterBankSpectrum) indicator_mod.Indicator {
        return .{
            .ptr = @ptrCast(self),
            .vtable = &vtable,
        };
    }

    const vtable = indicator_mod.Indicator.GenVTable(FilterBankSpectrum);
};

const testing = std.testing;
const testdata = @import("testdata.zig");

const heatmap_tolerance: f64 = 3e-10;
const extended_bank_heatmap_tolerance: f64 = 1e-9;
const scalar_tolerance: f64 = 3e-11;

fn expectCloseTol(actual: f64, expected: f64, tolerance: f64) !void {
    if (math.isNan(expected)) {
        try testing.expect(math.isNan(actual));
        return;
    }
    try testing.expect(math.isFinite(actual));
    const bound = @max(tolerance, @abs(expected) * tolerance);
    try testing.expect(@abs(actual - expected) <= bound);
}

fn expectSameOutput(actual: *const SpectrumOutput, expected: *const SpectrumOutput) !void {
    try testing.expectEqual(expected.heatmap.time, actual.heatmap.time);
    try testing.expectEqual(expected.heatmap.parameter_first, actual.heatmap.parameter_first);
    try testing.expectEqual(expected.heatmap.parameter_last, actual.heatmap.parameter_last);
    try testing.expectEqual(expected.heatmap.parameter_resolution, actual.heatmap.parameter_resolution);
    try testing.expectEqual(expected.heatmap.isEmpty(), actual.heatmap.isEmpty());
    try expectCloseTol(actual.heatmap.value_min, expected.heatmap.value_min, 0.0);
    try expectCloseTol(actual.heatmap.value_max, expected.heatmap.value_max, 0.0);
    const lhs = actual.heatmap.valuesSlice();
    const rhs = expected.heatmap.valuesSlice();
    try testing.expectEqual(rhs.len, lhs.len);
    for (0..lhs.len) |bin_index| {
        try expectCloseTol(lhs[bin_index], rhs[bin_index], 0.0);
    }
    try expectCloseTol(actual.dominant_cycle, expected.dominant_cycle, 0.0);
    try expectCloseTol(actual.sine, expected.sine, 0.0);
    try expectCloseTol(actual.cosine, expected.cosine, 0.0);
}

fn verifyReferenceCase(
    comptime cols: usize,
    params: Params,
    input_close: *const [252]f64,
    expected_heatmap: *const [252][cols]f64,
    expected_min: *const [252]f64,
    expected_max: *const [252]f64,
    expected_dc: *const [252]f64,
    expected_sine: *const [252]f64,
    expected_cosine: *const [252]f64,
) !void {
    var indicator_instance = try FilterBankSpectrum.init(testing.allocator, params);
    defer indicator_instance.deinit();

    const case_heatmap_tolerance = if (params.max_period > 50)
        extended_bank_heatmap_tolerance
    else
        heatmap_tolerance;

    for (0..252) |bar_index| {
        const timestamp: i64 = @intCast(bar_index + 1);
        const current_output = indicator_instance.update(input_close[bar_index], timestamp);
        try testing.expectEqual(timestamp, current_output.heatmap.time);
        try testing.expectEqual(@as(f64, @floatFromInt(params.min_period)), current_output.heatmap.parameter_first);
        try testing.expectEqual(@as(f64, @floatFromInt(params.max_period)), current_output.heatmap.parameter_last);
        try testing.expectEqual(@as(f64, 1.0), current_output.heatmap.parameter_resolution);

        if (bar_index < indicator_instance.warmupBars()) {
            try testing.expect(!indicator_instance.isPrimed());
            try testing.expect(current_output.heatmap.isEmpty());
            try testing.expect(math.isNan(current_output.heatmap.value_min));
            try testing.expect(math.isNan(current_output.heatmap.value_max));
            try testing.expect(math.isNan(expected_dc[bar_index]));
            try testing.expect(math.isNan(expected_sine[bar_index]));
            try testing.expect(math.isNan(expected_cosine[bar_index]));
            try testing.expect(math.isNan(current_output.dominant_cycle));
            try testing.expect(math.isNan(current_output.sine));
            try testing.expect(math.isNan(current_output.cosine));
            for (expected_heatmap[bar_index]) |cell| {
                try testing.expect(math.isNan(cell));
            }
        } else {
            try testing.expect(indicator_instance.isPrimed());
            try testing.expect(!current_output.heatmap.isEmpty());
            const values = current_output.heatmap.valuesSlice();
            try testing.expectEqual(cols, values.len);
            try expectCloseTol(current_output.heatmap.value_min, expected_min[bar_index], case_heatmap_tolerance);
            try expectCloseTol(current_output.heatmap.value_max, expected_max[bar_index], case_heatmap_tolerance);
            try expectCloseTol(current_output.dominant_cycle, expected_dc[bar_index], scalar_tolerance);
            try expectCloseTol(current_output.sine, expected_sine[bar_index], scalar_tolerance);
            try expectCloseTol(current_output.cosine, expected_cosine[bar_index], scalar_tolerance);
            for (0..cols) |bin_index| {
                try expectCloseTol(values[bin_index], expected_heatmap[bar_index][bin_index], case_heatmap_tolerance);
            }
        }
    }
}

test "filter bank spectrum all 12 reference cases" {
    const input_close = testdata.testInput();

    {
        const hm = testdata.expectedP8_Q50_C10_HP40_M10_B0_15_HEATMAP();
        const mn = testdata.expectedP8_Q50_C10_HP40_M10_B0_15_MIN();
        const mx = testdata.expectedP8_Q50_C10_HP40_M10_B0_15_MAX();
        const dc = testdata.expectedP8_Q50_C10_HP40_M10_B0_15_DOMINANT_CYCLE();
        const sn = testdata.expectedP8_Q50_C10_HP40_M10_B0_15_SINE();
        const cs = testdata.expectedP8_Q50_C10_HP40_M10_B0_15_COSINE();
        try verifyReferenceCase(43, .{ .min_period = 8, .max_period = 50, .centroid_min_period = 10, .highpass_period = 40.0, .median_length = 10, .bandwidth = 0.15 }, &input_close, &hm, &mn, &mx, &dc, &sn, &cs);
    }
    {
        const hm = testdata.expectedP8_Q50_C8_HP40_M10_B0_15_HEATMAP();
        const mn = testdata.expectedP8_Q50_C8_HP40_M10_B0_15_MIN();
        const mx = testdata.expectedP8_Q50_C8_HP40_M10_B0_15_MAX();
        const dc = testdata.expectedP8_Q50_C8_HP40_M10_B0_15_DOMINANT_CYCLE();
        const sn = testdata.expectedP8_Q50_C8_HP40_M10_B0_15_SINE();
        const cs = testdata.expectedP8_Q50_C8_HP40_M10_B0_15_COSINE();
        try verifyReferenceCase(43, .{ .min_period = 8, .max_period = 50, .centroid_min_period = 8, .highpass_period = 40.0, .median_length = 10, .bandwidth = 0.15 }, &input_close, &hm, &mn, &mx, &dc, &sn, &cs);
    }
    {
        const hm = testdata.expectedP8_Q50_C10_HP40_M1_B0_15_HEATMAP();
        const mn = testdata.expectedP8_Q50_C10_HP40_M1_B0_15_MIN();
        const mx = testdata.expectedP8_Q50_C10_HP40_M1_B0_15_MAX();
        const dc = testdata.expectedP8_Q50_C10_HP40_M1_B0_15_DOMINANT_CYCLE();
        const sn = testdata.expectedP8_Q50_C10_HP40_M1_B0_15_SINE();
        const cs = testdata.expectedP8_Q50_C10_HP40_M1_B0_15_COSINE();
        try verifyReferenceCase(43, .{ .min_period = 8, .max_period = 50, .centroid_min_period = 10, .highpass_period = 40.0, .median_length = 1, .bandwidth = 0.15 }, &input_close, &hm, &mn, &mx, &dc, &sn, &cs);
    }
    {
        const hm = testdata.expectedP8_Q50_C10_HP40_M5_B0_15_HEATMAP();
        const mn = testdata.expectedP8_Q50_C10_HP40_M5_B0_15_MIN();
        const mx = testdata.expectedP8_Q50_C10_HP40_M5_B0_15_MAX();
        const dc = testdata.expectedP8_Q50_C10_HP40_M5_B0_15_DOMINANT_CYCLE();
        const sn = testdata.expectedP8_Q50_C10_HP40_M5_B0_15_SINE();
        const cs = testdata.expectedP8_Q50_C10_HP40_M5_B0_15_COSINE();
        try verifyReferenceCase(43, .{ .min_period = 8, .max_period = 50, .centroid_min_period = 10, .highpass_period = 40.0, .median_length = 5, .bandwidth = 0.15 }, &input_close, &hm, &mn, &mx, &dc, &sn, &cs);
    }
    {
        const hm = testdata.expectedP8_Q50_C10_HP40_M20_B0_15_HEATMAP();
        const mn = testdata.expectedP8_Q50_C10_HP40_M20_B0_15_MIN();
        const mx = testdata.expectedP8_Q50_C10_HP40_M20_B0_15_MAX();
        const dc = testdata.expectedP8_Q50_C10_HP40_M20_B0_15_DOMINANT_CYCLE();
        const sn = testdata.expectedP8_Q50_C10_HP40_M20_B0_15_SINE();
        const cs = testdata.expectedP8_Q50_C10_HP40_M20_B0_15_COSINE();
        try verifyReferenceCase(43, .{ .min_period = 8, .max_period = 50, .centroid_min_period = 10, .highpass_period = 40.0, .median_length = 20, .bandwidth = 0.15 }, &input_close, &hm, &mn, &mx, &dc, &sn, &cs);
    }
    {
        const hm = testdata.expectedP8_Q50_C10_HP40_M10_B0_1_HEATMAP();
        const mn = testdata.expectedP8_Q50_C10_HP40_M10_B0_1_MIN();
        const mx = testdata.expectedP8_Q50_C10_HP40_M10_B0_1_MAX();
        const dc = testdata.expectedP8_Q50_C10_HP40_M10_B0_1_DOMINANT_CYCLE();
        const sn = testdata.expectedP8_Q50_C10_HP40_M10_B0_1_SINE();
        const cs = testdata.expectedP8_Q50_C10_HP40_M10_B0_1_COSINE();
        try verifyReferenceCase(43, .{ .min_period = 8, .max_period = 50, .centroid_min_period = 10, .highpass_period = 40.0, .median_length = 10, .bandwidth = 0.1 }, &input_close, &hm, &mn, &mx, &dc, &sn, &cs);
    }
    {
        const hm = testdata.expectedP8_Q50_C10_HP40_M10_B0_25_HEATMAP();
        const mn = testdata.expectedP8_Q50_C10_HP40_M10_B0_25_MIN();
        const mx = testdata.expectedP8_Q50_C10_HP40_M10_B0_25_MAX();
        const dc = testdata.expectedP8_Q50_C10_HP40_M10_B0_25_DOMINANT_CYCLE();
        const sn = testdata.expectedP8_Q50_C10_HP40_M10_B0_25_SINE();
        const cs = testdata.expectedP8_Q50_C10_HP40_M10_B0_25_COSINE();
        try verifyReferenceCase(43, .{ .min_period = 8, .max_period = 50, .centroid_min_period = 10, .highpass_period = 40.0, .median_length = 10, .bandwidth = 0.25 }, &input_close, &hm, &mn, &mx, &dc, &sn, &cs);
    }
    {
        const hm = testdata.expectedP8_Q50_C10_HP20_M10_B0_15_HEATMAP();
        const mn = testdata.expectedP8_Q50_C10_HP20_M10_B0_15_MIN();
        const mx = testdata.expectedP8_Q50_C10_HP20_M10_B0_15_MAX();
        const dc = testdata.expectedP8_Q50_C10_HP20_M10_B0_15_DOMINANT_CYCLE();
        const sn = testdata.expectedP8_Q50_C10_HP20_M10_B0_15_SINE();
        const cs = testdata.expectedP8_Q50_C10_HP20_M10_B0_15_COSINE();
        try verifyReferenceCase(43, .{ .min_period = 8, .max_period = 50, .centroid_min_period = 10, .highpass_period = 20.0, .median_length = 10, .bandwidth = 0.15 }, &input_close, &hm, &mn, &mx, &dc, &sn, &cs);
    }
    {
        const hm = testdata.expectedP8_Q50_C10_HP80_M10_B0_15_HEATMAP();
        const mn = testdata.expectedP8_Q50_C10_HP80_M10_B0_15_MIN();
        const mx = testdata.expectedP8_Q50_C10_HP80_M10_B0_15_MAX();
        const dc = testdata.expectedP8_Q50_C10_HP80_M10_B0_15_DOMINANT_CYCLE();
        const sn = testdata.expectedP8_Q50_C10_HP80_M10_B0_15_SINE();
        const cs = testdata.expectedP8_Q50_C10_HP80_M10_B0_15_COSINE();
        try verifyReferenceCase(43, .{ .min_period = 8, .max_period = 50, .centroid_min_period = 10, .highpass_period = 80.0, .median_length = 10, .bandwidth = 0.15 }, &input_close, &hm, &mn, &mx, &dc, &sn, &cs);
    }
    {
        const hm = testdata.expectedP10_Q30_C10_HP40_M10_B0_15_HEATMAP();
        const mn = testdata.expectedP10_Q30_C10_HP40_M10_B0_15_MIN();
        const mx = testdata.expectedP10_Q30_C10_HP40_M10_B0_15_MAX();
        const dc = testdata.expectedP10_Q30_C10_HP40_M10_B0_15_DOMINANT_CYCLE();
        const sn = testdata.expectedP10_Q30_C10_HP40_M10_B0_15_SINE();
        const cs = testdata.expectedP10_Q30_C10_HP40_M10_B0_15_COSINE();
        try verifyReferenceCase(21, .{ .min_period = 10, .max_period = 30, .centroid_min_period = 10, .highpass_period = 40.0, .median_length = 10, .bandwidth = 0.15 }, &input_close, &hm, &mn, &mx, &dc, &sn, &cs);
    }
    {
        const hm = testdata.expectedP8_Q80_C10_HP40_M10_B0_15_HEATMAP();
        const mn = testdata.expectedP8_Q80_C10_HP40_M10_B0_15_MIN();
        const mx = testdata.expectedP8_Q80_C10_HP40_M10_B0_15_MAX();
        const dc = testdata.expectedP8_Q80_C10_HP40_M10_B0_15_DOMINANT_CYCLE();
        const sn = testdata.expectedP8_Q80_C10_HP40_M10_B0_15_SINE();
        const cs = testdata.expectedP8_Q80_C10_HP40_M10_B0_15_COSINE();
        try verifyReferenceCase(73, .{ .min_period = 8, .max_period = 80, .centroid_min_period = 10, .highpass_period = 40.0, .median_length = 10, .bandwidth = 0.15 }, &input_close, &hm, &mn, &mx, &dc, &sn, &cs);
    }
    {
        const hm = testdata.expectedP20_Q20_C20_HP40_M10_B0_15_HEATMAP();
        const mn = testdata.expectedP20_Q20_C20_HP40_M10_B0_15_MIN();
        const mx = testdata.expectedP20_Q20_C20_HP40_M10_B0_15_MAX();
        const dc = testdata.expectedP20_Q20_C20_HP40_M10_B0_15_DOMINANT_CYCLE();
        const sn = testdata.expectedP20_Q20_C20_HP40_M10_B0_15_SINE();
        const cs = testdata.expectedP20_Q20_C20_HP40_M10_B0_15_COSINE();
        try verifyReferenceCase(1, .{ .min_period = 20, .max_period = 20, .centroid_min_period = 20, .highpass_period = 40.0, .median_length = 10, .bandwidth = 0.15 }, &input_close, &hm, &mn, &mx, &dc, &sn, &cs);
    }
}

test "filter bank spectrum validation mnemonics metadata entities atomicity reset" {
    try testing.expectError(error.InvalidMinPeriod, FilterBankSpectrum.init(testing.allocator, .{ .min_period = 7 }));
    try testing.expectError(error.InvalidMaxPeriod, FilterBankSpectrum.init(testing.allocator, .{ .min_period = 20, .max_period = 19, .centroid_min_period = 20 }));
    try testing.expectError(error.SpectrumRangeTooLarge, FilterBankSpectrum.init(testing.allocator, .{ .min_period = 8, .max_period = 300 }));
    try testing.expectError(error.InvalidCentroidMinPeriod, FilterBankSpectrum.init(testing.allocator, .{ .min_period = 10, .max_period = 30, .centroid_min_period = 9 }));
    try testing.expectError(error.InvalidCentroidMinPeriod, FilterBankSpectrum.init(testing.allocator, .{ .min_period = 10, .max_period = 30, .centroid_min_period = 31 }));
    try testing.expectError(error.InvalidMedianLength, FilterBankSpectrum.init(testing.allocator, .{ .median_length = 0 }));
    try testing.expectError(error.InvalidHighpassPeriod, FilterBankSpectrum.init(testing.allocator, .{ .highpass_period = 4.0 }));
    try testing.expectError(error.InvalidHighpassPeriod, FilterBankSpectrum.init(testing.allocator, .{ .highpass_period = math.nan(f64) }));
    try testing.expectError(error.InvalidHighpassPeriod, FilterBankSpectrum.init(testing.allocator, .{ .highpass_period = math.inf(f64) }));
    try testing.expectError(error.InvalidBandwidth, FilterBankSpectrum.init(testing.allocator, .{ .bandwidth = 0.0 }));
    try testing.expectError(error.InvalidBandwidth, FilterBankSpectrum.init(testing.allocator, .{ .bandwidth = 0.51 }));
    try testing.expectError(error.InvalidBandwidth, FilterBankSpectrum.init(testing.allocator, .{ .bandwidth = math.nan(f64) }));

    const MnemonicCase = struct {
        params: Params,
        want_main: []const u8,
        want_dc: []const u8,
        want_sine: []const u8,
        want_cosine: []const u8,
    };
    const mnemonic_cases = [_]MnemonicCase{
        .{
            .params = defaultParams(),
            .want_main = "fbs(8, 50, 10, 40, 10, 0.15)",
            .want_dc = "fbs-dc(8, 50, 10, 40, 10, 0.15)",
            .want_sine = "fbs-sine(8, 50, 10, 40, 10, 0.15)",
            .want_cosine = "fbs-cosine(8, 50, 10, 40, 10, 0.15)",
        },
        .{
            .params = .{ .bar_component = .median },
            .want_main = "fbs(8, 50, 10, 40, 10, 0.15, hl/2)",
            .want_dc = "fbs-dc(8, 50, 10, 40, 10, 0.15, hl/2)",
            .want_sine = "fbs-sine(8, 50, 10, 40, 10, 0.15, hl/2)",
            .want_cosine = "fbs-cosine(8, 50, 10, 40, 10, 0.15, hl/2)",
        },
        .{
            .params = .{ .quote_component = .bid },
            .want_main = "fbs(8, 50, 10, 40, 10, 0.15, b)",
            .want_dc = "fbs-dc(8, 50, 10, 40, 10, 0.15, b)",
            .want_sine = "fbs-sine(8, 50, 10, 40, 10, 0.15, b)",
            .want_cosine = "fbs-cosine(8, 50, 10, 40, 10, 0.15, b)",
        },
        .{
            .params = .{ .trade_component = .volume },
            .want_main = "fbs(8, 50, 10, 40, 10, 0.15, v)",
            .want_dc = "fbs-dc(8, 50, 10, 40, 10, 0.15, v)",
            .want_sine = "fbs-sine(8, 50, 10, 40, 10, 0.15, v)",
            .want_cosine = "fbs-cosine(8, 50, 10, 40, 10, 0.15, v)",
        },
        .{
            .params = .{ .bar_component = .open, .quote_component = .ask },
            .want_main = "fbs(8, 50, 10, 40, 10, 0.15, o, a)",
            .want_dc = "fbs-dc(8, 50, 10, 40, 10, 0.15, o, a)",
            .want_sine = "fbs-sine(8, 50, 10, 40, 10, 0.15, o, a)",
            .want_cosine = "fbs-cosine(8, 50, 10, 40, 10, 0.15, o, a)",
        },
        .{
            .params = .{ .quote_component = .bid, .trade_component = .volume },
            .want_main = "fbs(8, 50, 10, 40, 10, 0.15, b, v)",
            .want_dc = "fbs-dc(8, 50, 10, 40, 10, 0.15, b, v)",
            .want_sine = "fbs-sine(8, 50, 10, 40, 10, 0.15, b, v)",
            .want_cosine = "fbs-cosine(8, 50, 10, 40, 10, 0.15, b, v)",
        },
        .{
            .params = .{
                .min_period = 10,
                .max_period = 30,
                .centroid_min_period = 12,
                .highpass_period = 40.5,
                .median_length = 5,
                .bandwidth = 0.1,
                .bar_component = .typical,
                .quote_component = .ask,
                .trade_component = .volume,
            },
            .want_main = "fbs(10, 30, 12, 40.5, 5, 0.1, hlc/3, a, v)",
            .want_dc = "fbs-dc(10, 30, 12, 40.5, 5, 0.1, hlc/3, a, v)",
            .want_sine = "fbs-sine(10, 30, 12, 40.5, 5, 0.1, hlc/3, a, v)",
            .want_cosine = "fbs-cosine(10, 30, 12, 40.5, 5, 0.1, hlc/3, a, v)",
        },
    };

    for (mnemonic_cases) |case_item| {
        var mn_buffer: [output_metadata_mod.max_mnemonic_len]u8 = undefined;
        var dc_buffer: [output_metadata_mod.max_mnemonic_len]u8 = undefined;
        var sine_buffer: [output_metadata_mod.max_mnemonic_len]u8 = undefined;
        var cosine_buffer: [output_metadata_mod.max_mnemonic_len]u8 = undefined;
        try testing.expectEqualStrings(case_item.want_main, try mnemonic(&mn_buffer, case_item.params));
        try testing.expectEqualStrings(case_item.want_dc, try dominantCycleMnemonic(&dc_buffer, case_item.params));
        try testing.expectEqualStrings(case_item.want_sine, try sineMnemonic(&sine_buffer, case_item.params));
        try testing.expectEqualStrings(case_item.want_cosine, try cosineMnemonic(&cosine_buffer, case_item.params));

        var instance = try FilterBankSpectrum.init(testing.allocator, case_item.params);
        defer instance.deinit();
        var md: Metadata = undefined;
        instance.getMetadata(&md);
        try testing.expectEqual(Identifier.filter_bank_spectrum, md.identifier);
        try testing.expectEqual(@as(usize, 4), md.outputs_len);
        try testing.expectEqual(shape_mod.Shape.heatmap, md.outputs_buf[0].shape);
        try testing.expectEqualStrings(case_item.want_main, md.outputs_buf[0].mnemonic);
        try testing.expectEqual(shape_mod.Shape.scalar, md.outputs_buf[1].shape);
        try testing.expectEqualStrings(case_item.want_dc, md.outputs_buf[1].mnemonic);
        try testing.expectEqual(shape_mod.Shape.scalar, md.outputs_buf[2].shape);
        try testing.expectEqualStrings(case_item.want_sine, md.outputs_buf[2].mnemonic);
        try testing.expectEqual(shape_mod.Shape.scalar, md.outputs_buf[3].shape);
        try testing.expectEqualStrings(case_item.want_cosine, md.outputs_buf[3].mnemonic);
    }

    const desc = descriptor_mod.descriptorOf(.filter_bank_spectrum) orelse return error.TestUnexpectedResult;
    try testing.expectEqualStrings("John Ehlers", desc.family);
    try testing.expectEqual(@as(usize, 4), desc.outputs.len);

    const input_close = testdata.testInput();
    const input_open = testdata.testOpen();
    const input_high = testdata.testHigh();
    const input_low = testdata.testLow();

    var atomic_ind = try FilterBankSpectrum.initDefault(testing.allocator);
    defer atomic_ind.deinit();
    var control_ind = try FilterBankSpectrum.initDefault(testing.allocator);
    defer control_ind.deinit();
    for (0..80) |bar_index| {
        const timestamp: i64 = @intCast(bar_index);
        _ = atomic_ind.update(input_close[bar_index], timestamp);
        _ = control_ind.update(input_close[bar_index], timestamp);
    }
    const before_count = atomic_ind.samplesSeen();
    const before_state = atomic_ind.state();
    const nan_output = atomic_ind.update(math.nan(f64), 999);
    try testing.expect(nan_output.heatmap.isEmpty());
    try testing.expectEqual(@as(i64, 999), nan_output.heatmap.time);
    try testing.expectError(error.InvalidSample, atomic_ind.tryUpdate(math.inf(f64), 999));
    try testing.expectError(error.InvalidSample, atomic_ind.tryUpdate(-math.inf(f64), 999));
    try testing.expectError(error.NumericOverflow, atomic_ind.tryUpdate(1e308, 999));
    try testing.expectEqual(before_count, atomic_ind.samplesSeen());
    const after_state = atomic_ind.state();
    try testing.expect(before_state.eql(&after_state));

    const out_80_a = atomic_ind.update(input_close[80], 80);
    const out_80_b = control_ind.update(input_close[80], 80);
    try expectSameOutput(&out_80_a, &out_80_b);

    atomic_ind.reset();
    var fresh_ind = try FilterBankSpectrum.initDefault(testing.allocator);
    defer fresh_ind.deinit();
    for (0..252) |bar_index| {
        const timestamp: i64 = @intCast(bar_index);
        const out_reset = atomic_ind.update(input_close[bar_index], timestamp);
        const out_fresh = fresh_ind.update(input_close[bar_index], timestamp);
        try expectSameOutput(&out_reset, &out_fresh);
    }

    var scalar_ind = try FilterBankSpectrum.initDefault(testing.allocator);
    defer scalar_ind.deinit();
    var bar_ind = try FilterBankSpectrum.initDefault(testing.allocator);
    defer bar_ind.deinit();
    var quote_ind = try FilterBankSpectrum.initDefault(testing.allocator);
    defer quote_ind.deinit();
    var trade_ind = try FilterBankSpectrum.initDefault(testing.allocator);
    defer trade_ind.deinit();
    var open_ind = try FilterBankSpectrum.init(testing.allocator, .{ .bar_component = .open });
    defer open_ind.deinit();
    var open_ref = try FilterBankSpectrum.initDefault(testing.allocator);
    defer open_ref.deinit();

    for (0..252) |bar_index| {
        const timestamp: i64 = @intCast(bar_index);
        const close_price = input_close[bar_index];
        const open_price = input_open[bar_index];
        const sc = Scalar{ .time = timestamp, .value = close_price };
        const br = Bar{
            .time = timestamp,
            .open = open_price,
            .high = input_high[bar_index],
            .low = input_low[bar_index],
            .close = close_price,
            .volume = 1000.0,
        };
        const qt = Quote{
            .time = timestamp,
            .bid_price = close_price,
            .ask_price = close_price,
            .bid_size = 10.0,
            .ask_size = 10.0,
        };
        const tr = Trade{
            .time = timestamp,
            .price = close_price,
            .volume = 10.0,
        };
        const out_sc = scalar_ind.indicator().updateScalar(&sc);
        const out_br = bar_ind.indicator().updateBar(&br);
        const out_qt = quote_ind.indicator().updateQuote(&qt);
        const out_tr = trade_ind.indicator().updateTrade(&tr);
        for (1..4) |output_index| {
            try expectCloseTol(out_sc.slice()[output_index].scalar.value, out_br.slice()[output_index].scalar.value, 0.0);
            try expectCloseTol(out_sc.slice()[output_index].scalar.value, out_qt.slice()[output_index].scalar.value, 0.0);
            try expectCloseTol(out_sc.slice()[output_index].scalar.value, out_tr.slice()[output_index].scalar.value, 0.0);
        }
        const open_sc = Scalar{ .time = timestamp, .value = open_price };
        const out_open_br = open_ind.indicator().updateBar(&br);
        const out_open_ref = open_ref.indicator().updateScalar(&open_sc);
        for (1..4) |output_index| {
            try expectCloseTol(out_open_ref.slice()[output_index].scalar.value, out_open_br.slice()[output_index].scalar.value, 0.0);
        }
    }
}
