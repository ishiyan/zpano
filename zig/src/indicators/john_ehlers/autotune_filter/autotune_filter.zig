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
const build_metadata_mod = @import("../../core/build_metadata.zig");
const component_triple_mnemonic_mod = @import("../../core/component_triple_mnemonic.zig");
const descriptor_mod = @import("../../core/descriptor.zig");
const indicator_mod = @import("../../core/indicator.zig");
const metadata_mod = @import("../../core/metadata.zig");
const shape_mod = @import("../../core/outputs/shape.zig");
const pane_mod = @import("../../core/pane.zig");
const role_mod = @import("../../core/role.zig");

const OutputArray = indicator_mod.OutputArray;
const Metadata = metadata_mod.Metadata;

const pi_value: f64 = @as(f64, math.pi);
const bandpass_warmup_bars: usize = 3;
const highpass_warmup_bars: usize = 4;
const max_dc_step: f64 = 2.0;
const min_window: i32 = 2;
const max_window: i32 = 100_000;
const mnemonic_buffer_size: usize = 96;
const description_buffer_size: usize = 160;

/// Output indices for Ehlers' AutoTune Filter (AUTF).
pub const AutoTuneFilterOutput = enum(u8) {
    bandpass = 1,
    roc = 2,
    dominant_cycle = 3,
    min_corr = 4,
    filt = 5,
};

pub const Output = AutoTuneFilterOutput;

/// Parameters to create an `AutoTuneFilter` instance.
///
/// Defaults correspond to Ehlers' May 2026 TASC EasyLanguage listing
/// (`window = 20, bandwidth = 0.25`).
pub const AutoTuneFilterParams = struct {
    window: i32 = 20,
    bandwidth: f64 = 0.25,
    bar_component: ?bar_component.BarComponent = null,
    quote_component: ?quote_component.QuoteComponent = null,
    trade_component: ?trade_component.TradeComponent = null,
};

pub const Params = AutoTuneFilterParams;

pub fn defaultParams() AutoTuneFilterParams {
    return .{};
}

pub const Error = error{
    InvalidWindow,
    InvalidBandwidth,
    InvalidSample,
    NumericOverflow,
    MnemonicTooLong,
    OutOfMemory,
};

fn normalizeZero(number: f64) f64 {
    return if (number == 0.0) 0.0 else number;
}

pub fn formatNumber(destination: []u8, number: f64) Error![]const u8 {
    const normalized = normalizeZero(number);
    if (normalized == 0.0) {
        return std.fmt.bufPrint(destination, "0", .{}) catch return error.MnemonicTooLong;
    }
    const magnitude = @abs(normalized);
    if (magnitude >= 1e-4 and magnitude < 1e6) {
        return std.fmt.bufPrint(destination, "{d}", .{normalized}) catch return error.MnemonicTooLong;
    }
    return std.fmt.bufPrint(destination, "{e}", .{normalized}) catch return error.MnemonicTooLong;
}

fn formatMnemonicInternal(
    destination: []u8,
    prefix: []const u8,
    params: AutoTuneFilterParams,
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

    var bandwidth_storage: [48]u8 = undefined;
    const bandwidth_text = try formatNumber(&bandwidth_storage, params.bandwidth);

    return std.fmt.bufPrint(destination, "{s}({d}, {s}{s})", .{
        prefix,
        params.window,
        bandwidth_text,
        comp_suffix,
    }) catch return error.MnemonicTooLong;
}

/// Builds the primary bandpass mnemonic into `destination`.
pub fn mnemonic(destination: []u8, params: AutoTuneFilterParams) Error![]const u8 {
    return formatMnemonicInternal(destination, "autf", params);
}

/// Builds the two-bar bandpass ROC mnemonic into `destination`.
pub fn rocMnemonic(destination: []u8, params: AutoTuneFilterParams) Error![]const u8 {
    return formatMnemonicInternal(destination, "autf-roc", params);
}

/// Builds the dominant cycle mnemonic into `destination`.
pub fn dominantCycleMnemonic(destination: []u8, params: AutoTuneFilterParams) Error![]const u8 {
    return formatMnemonicInternal(destination, "autf-dc", params);
}

/// Builds the minimum correlation mnemonic into `destination`.
pub fn minCorrMnemonic(destination: []u8, params: AutoTuneFilterParams) Error![]const u8 {
    return formatMnemonicInternal(destination, "autf-mincorr", params);
}

/// Builds the two-pole highpass filter mnemonic into `destination`.
pub fn filtMnemonic(destination: []u8, params: AutoTuneFilterParams) Error![]const u8 {
    return formatMnemonicInternal(destination, "autf-filt", params);
}

/// Five scalar outputs produced by `AutoTuneFilter.update`.
pub const AutoTuneFilterResult = struct {
    bandpass: f64,
    roc: f64,
    dominant_cycle: f64,
    min_corr: f64,
    filt: f64,
};

/// Immutable snapshot of committed internal `AutoTuneFilter` state.
pub const AutoTuneFilterState = struct {
    accepted_samples: usize,
    bandpass: f64,
    roc: f64,
    dominant_cycle: f64,
    min_corr: f64,
    filt: f64,
};

/// Resolved numeric parameters for `AutoTuneFilter`.
pub const ResolvedParams = struct {
    window: usize,
    bandwidth: f64,
};

fn unavailableOutput() AutoTuneFilterResult {
    const nan_value = math.nan(f64);
    return .{
        .bandpass = nan_value,
        .roc = nan_value,
        .dominant_cycle = nan_value,
        .min_corr = nan_value,
        .filt = nan_value,
    };
}

/// Ehlers' May 2026 AutoTune Filter (AUTF) streaming indicator.
pub const AutoTuneFilter = struct {
    allocator: std.mem.Allocator,
    resolved: ResolvedParams,
    hp_a0: f64,
    hp_c1: f64,
    hp_c2: f64,
    ring_size: usize,
    prime_count: usize,
    filt_ring: []f64,
    correlations: []f64,
    filt_head: usize = 0,
    sample_count: usize = 0,
    price_lag_one: f64 = 0.0,
    price_lag_two: f64 = 0.0,
    filt_lag_one: f64 = 0.0,
    filt_lag_two: f64 = 0.0,
    bp_lag_one: f64 = 0.0,
    bp_lag_two: f64 = 0.0,
    dc_previous: f64 = 0.0,
    last_output: AutoTuneFilterResult,
    bar_func: bar_component.BarFunc,
    quote_func: quote_component.QuoteFunc,
    trade_func: trade_component.TradeFunc,
    mnemonic_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_len: usize = 0,
    description_storage: [description_buffer_size]u8 = undefined,
    description_len: usize = 0,
    mnemonic_roc_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_roc_len: usize = 0,
    description_roc_storage: [description_buffer_size]u8 = undefined,
    description_roc_len: usize = 0,
    mnemonic_dc_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_dc_len: usize = 0,
    description_dc_storage: [description_buffer_size]u8 = undefined,
    description_dc_len: usize = 0,
    mnemonic_min_corr_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_min_corr_len: usize = 0,
    description_min_corr_storage: [description_buffer_size]u8 = undefined,
    description_min_corr_len: usize = 0,
    mnemonic_filt_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_filt_len: usize = 0,
    description_filt_storage: [description_buffer_size]u8 = undefined,
    description_filt_len: usize = 0,

    /// Constructs a validated `AutoTuneFilter` instance using `allocator`.
    pub fn init(
        allocator: std.mem.Allocator,
        params: AutoTuneFilterParams,
    ) Error!AutoTuneFilter {
        if (params.window < min_window or params.window > max_window) {
            return error.InvalidWindow;
        }
        if (!math.isFinite(params.bandwidth) or
            !(params.bandwidth > 0.0 and params.bandwidth < 0.5) or
            !(@cos(params.bandwidth * pi_value) > 0.0))
        {
            return error.InvalidBandwidth;
        }

        const window_usize: usize = @intCast(params.window);
        const window_float: f64 = @floatFromInt(window_usize);
        const pole_q = @exp((-1.414 * pi_value) / window_float);
        const hp_c1 = 2.0 * pole_q * @cos((1.414 * pi_value) / window_float);
        const hp_c2 = pole_q * pole_q;
        const hp_a0 = (1.0 + hp_c1 + hp_c2) / 4.0;

        const ring_size: usize = 2 * window_usize;
        const prime_count: usize = @max(ring_size, @as(usize, 5));

        var mnemonic_storage: [mnemonic_buffer_size]u8 = undefined;
        const primary_mnemonic = try mnemonic(&mnemonic_storage, params);
        var description_storage: [description_buffer_size]u8 = undefined;
        const primary_description = std.fmt.bufPrint(
            &description_storage,
            "AutoTune filter {s}",
            .{primary_mnemonic},
        ) catch return error.MnemonicTooLong;

        var mnemonic_roc_storage: [mnemonic_buffer_size]u8 = undefined;
        const roc_mnemonic_slice = try rocMnemonic(&mnemonic_roc_storage, params);
        var description_roc_storage: [description_buffer_size]u8 = undefined;
        const roc_description = std.fmt.bufPrint(
            &description_roc_storage,
            "AutoTune filter ROC {s}",
            .{roc_mnemonic_slice},
        ) catch return error.MnemonicTooLong;

        var mnemonic_dc_storage: [mnemonic_buffer_size]u8 = undefined;
        const dc_mnemonic_slice = try dominantCycleMnemonic(&mnemonic_dc_storage, params);
        var description_dc_storage: [description_buffer_size]u8 = undefined;
        const dc_description = std.fmt.bufPrint(
            &description_dc_storage,
            "AutoTune filter dominant cycle {s}",
            .{dc_mnemonic_slice},
        ) catch return error.MnemonicTooLong;

        var mnemonic_min_corr_storage: [mnemonic_buffer_size]u8 = undefined;
        const min_corr_mnemonic_slice = try minCorrMnemonic(&mnemonic_min_corr_storage, params);
        var description_min_corr_storage: [description_buffer_size]u8 = undefined;
        const min_corr_description = std.fmt.bufPrint(
            &description_min_corr_storage,
            "AutoTune filter minimum correlation {s}",
            .{min_corr_mnemonic_slice},
        ) catch return error.MnemonicTooLong;

        var mnemonic_filt_storage: [mnemonic_buffer_size]u8 = undefined;
        const filt_mnemonic_slice = try filtMnemonic(&mnemonic_filt_storage, params);
        var description_filt_storage: [description_buffer_size]u8 = undefined;
        const filt_description = std.fmt.bufPrint(
            &description_filt_storage,
            "AutoTune filter highpass {s}",
            .{filt_mnemonic_slice},
        ) catch return error.MnemonicTooLong;

        const filt_ring = allocator.alloc(f64, ring_size) catch return error.OutOfMemory;
        errdefer allocator.free(filt_ring);
        @memset(filt_ring, 0.0);

        const correlations = allocator.alloc(f64, window_usize + 1) catch return error.OutOfMemory;
        errdefer allocator.free(correlations);
        @memset(correlations, 0.0);

        const bar_comp = params.bar_component orelse bar_component.default_bar_component;
        const quote_comp = params.quote_component orelse quote_component.default_quote_component;
        const trade_comp = params.trade_component orelse trade_component.default_trade_component;

        return .{
            .allocator = allocator,
            .resolved = .{
                .window = window_usize,
                .bandwidth = params.bandwidth,
            },
            .hp_a0 = hp_a0,
            .hp_c1 = hp_c1,
            .hp_c2 = hp_c2,
            .ring_size = ring_size,
            .prime_count = prime_count,
            .filt_ring = filt_ring,
            .correlations = correlations,
            .last_output = unavailableOutput(),
            .bar_func = bar_component.componentValue(bar_comp),
            .quote_func = quote_component.componentValue(quote_comp),
            .trade_func = trade_component.componentValue(trade_comp),
            .mnemonic_storage = mnemonic_storage,
            .mnemonic_len = primary_mnemonic.len,
            .description_storage = description_storage,
            .description_len = primary_description.len,
            .mnemonic_roc_storage = mnemonic_roc_storage,
            .mnemonic_roc_len = roc_mnemonic_slice.len,
            .description_roc_storage = description_roc_storage,
            .description_roc_len = roc_description.len,
            .mnemonic_dc_storage = mnemonic_dc_storage,
            .mnemonic_dc_len = dc_mnemonic_slice.len,
            .description_dc_storage = description_dc_storage,
            .description_dc_len = dc_description.len,
            .mnemonic_min_corr_storage = mnemonic_min_corr_storage,
            .mnemonic_min_corr_len = min_corr_mnemonic_slice.len,
            .description_min_corr_storage = description_min_corr_storage,
            .description_min_corr_len = min_corr_description.len,
            .mnemonic_filt_storage = mnemonic_filt_storage,
            .mnemonic_filt_len = filt_mnemonic_slice.len,
            .description_filt_storage = description_filt_storage,
            .description_filt_len = filt_description.len,
        };
    }

    /// Constructs an `AutoTuneFilter` instance with May 2026 TASC defaults.
    pub fn initDefault(allocator: std.mem.Allocator) Error!AutoTuneFilter {
        return init(allocator, defaultParams());
    }

    /// Frees heap memory owned by this indicator.
    pub fn deinit(self: *AutoTuneFilter) void {
        self.allocator.free(self.filt_ring);
        self.allocator.free(self.correlations);
    }

    /// No-op hook for `factory.heapAlloc` compatibility; metadata slices are computed on demand.
    pub fn fixSlices(self: *AutoTuneFilter) void {
        _ = self;
    }

    /// Clears price/filter lags, autocorrelation ring history, and priming state.
    pub fn reset(self: *AutoTuneFilter) void {
        @memset(self.filt_ring, 0.0);
        @memset(self.correlations, 0.0);
        self.filt_head = 0;
        self.sample_count = 0;
        self.price_lag_one = 0.0;
        self.price_lag_two = 0.0;
        self.filt_lag_one = 0.0;
        self.filt_lag_two = 0.0;
        self.bp_lag_one = 0.0;
        self.bp_lag_two = 0.0;
        self.dc_previous = 0.0;
        self.last_output = unavailableOutput();
    }

    pub fn mnemonicText(self: *const AutoTuneFilter) []const u8 {
        return self.mnemonic_storage[0..self.mnemonic_len];
    }

    fn descriptionText(self: *const AutoTuneFilter) []const u8 {
        return self.description_storage[0..self.description_len];
    }

    pub fn rocMnemonicText(self: *const AutoTuneFilter) []const u8 {
        return self.mnemonic_roc_storage[0..self.mnemonic_roc_len];
    }

    fn rocDescriptionText(self: *const AutoTuneFilter) []const u8 {
        return self.description_roc_storage[0..self.description_roc_len];
    }

    pub fn dominantCycleMnemonicText(self: *const AutoTuneFilter) []const u8 {
        return self.mnemonic_dc_storage[0..self.mnemonic_dc_len];
    }

    fn dominantCycleDescriptionText(self: *const AutoTuneFilter) []const u8 {
        return self.description_dc_storage[0..self.description_dc_len];
    }

    pub fn minCorrMnemonicText(self: *const AutoTuneFilter) []const u8 {
        return self.mnemonic_min_corr_storage[0..self.mnemonic_min_corr_len];
    }

    fn minCorrDescriptionText(self: *const AutoTuneFilter) []const u8 {
        return self.description_min_corr_storage[0..self.description_min_corr_len];
    }

    pub fn filtMnemonicText(self: *const AutoTuneFilter) []const u8 {
        return self.mnemonic_filt_storage[0..self.mnemonic_filt_len];
    }

    fn filtDescriptionText(self: *const AutoTuneFilter) []const u8 {
        return self.description_filt_storage[0..self.description_filt_len];
    }

    pub fn parameters(self: *const AutoTuneFilter) ResolvedParams {
        return self.resolved;
    }

    pub fn window(self: *const AutoTuneFilter) usize {
        return self.resolved.window;
    }

    pub fn bandwidth(self: *const AutoTuneFilter) f64 {
        return self.resolved.bandwidth;
    }

    pub fn warmupBars(self: *const AutoTuneFilter) usize {
        return self.prime_count - 1;
    }

    pub fn samplesSeen(self: *const AutoTuneFilter) usize {
        return self.sample_count;
    }

    pub fn bandpass(self: *const AutoTuneFilter) f64 {
        return self.last_output.bandpass;
    }

    pub fn roc(self: *const AutoTuneFilter) f64 {
        return self.last_output.roc;
    }

    pub fn dominantCycle(self: *const AutoTuneFilter) f64 {
        return self.last_output.dominant_cycle;
    }

    pub fn minCorr(self: *const AutoTuneFilter) f64 {
        return self.last_output.min_corr;
    }

    pub fn filt(self: *const AutoTuneFilter) f64 {
        return self.last_output.filt;
    }

    pub fn output(self: *const AutoTuneFilter) AutoTuneFilterResult {
        return self.last_output;
    }

    pub fn state(self: *const AutoTuneFilter) AutoTuneFilterState {
        return .{
            .accepted_samples = self.sample_count,
            .bandpass = self.last_output.bandpass,
            .roc = self.last_output.roc,
            .dominant_cycle = self.last_output.dominant_cycle,
            .min_corr = self.last_output.min_corr,
            .filt = self.last_output.filt,
        };
    }

    pub fn tryUpdate(self: *AutoTuneFilter, sample: f64) Error!AutoTuneFilterResult {
        if (math.isInf(sample)) {
            return error.InvalidSample;
        }
        if (math.isNan(sample)) {
            return unavailableOutput();
        }

        const nan_value = math.nan(f64);
        const bar_index = self.sample_count;

        var filt_internal: f64 = 0.0;
        var filt_out: f64 = nan_value;
        if (bar_index >= highpass_warmup_bars) {
            filt_internal = self.hp_a0 * (sample - 2.0 * self.price_lag_one + self.price_lag_two) +
                self.hp_c1 * self.filt_lag_one -
                self.hp_c2 * self.filt_lag_two;
            if (!math.isFinite(filt_internal)) {
                return error.NumericOverflow;
            }
            filt_out = filt_internal;
        }

        var min_corr_out: f64 = nan_value;
        var dc_out: f64 = nan_value;
        var dc_next: f64 = self.dc_previous;

        const window_size = self.resolved.window;
        const ring_size = self.ring_size;
        const filt_head = self.filt_head;

        if (bar_index >= 2 * window_size - 1) {
            const window_float: f64 = @floatFromInt(window_size);
            for (1..window_size + 1) |lag| {
                var sum_x: f64 = 0.0;
                var sum_y: f64 = 0.0;
                var sum_xx: f64 = 0.0;
                var sum_xy: f64 = 0.0;
                var sum_yy: f64 = 0.0;
                for (0..window_size) |sample_offset| {
                    const current_filt = if (sample_offset == 0)
                        filt_internal
                    else
                        self.filt_ring[(filt_head + ring_size - sample_offset) % ring_size];
                    const lagged_offset = lag + sample_offset;
                    const lagged_filt = self.filt_ring[(filt_head + ring_size - lagged_offset) % ring_size];
                    sum_x += current_filt;
                    sum_y += lagged_filt;
                    sum_xx += current_filt * current_filt;
                    sum_xy += current_filt * lagged_filt;
                    sum_yy += lagged_filt * lagged_filt;
                }
                const denom_x = window_float * sum_xx - sum_x * sum_x;
                const denom_y = window_float * sum_yy - sum_y * sum_y;
                if (denom_x > 0.0 and denom_y > 0.0) {
                    self.correlations[lag] = (window_float * sum_xy - sum_x * sum_y) / @sqrt(denom_x * denom_y);
                } else {
                    self.correlations[lag] = 0.0;
                }
            }

            var min_corr_value: f64 = 1.0;
            var dc_raw: f64 = self.dc_previous;
            for (1..window_size + 1) |lag| {
                if (self.correlations[lag] < min_corr_value) {
                    min_corr_value = self.correlations[lag];
                    const lag_float: f64 = @floatFromInt(lag);
                    dc_raw = 2.0 * lag_float;
                }
            }

            const previous_dc = self.dc_previous;
            if (dc_raw > previous_dc + max_dc_step) {
                dc_raw = previous_dc + max_dc_step;
            }
            if (dc_raw < previous_dc - max_dc_step) {
                dc_raw = previous_dc - max_dc_step;
            }
            dc_next = dc_raw;
            dc_out = dc_raw;
            min_corr_out = min_corr_value;
        }

        var bp_out: f64 = nan_value;
        if (bar_index >= bandpass_warmup_bars and !math.isNan(dc_out)) {
            if (dc_out <= 0.0) {
                bp_out = 0.0;
            } else {
                const bp_l1 = @cos((2.0 * pi_value) / dc_out);
                const bp_g1 = @cos((self.resolved.bandwidth * 2.0 * pi_value) / dc_out);
                if (bp_g1 > 0.0) {
                    const radicand = 1.0 / (bp_g1 * bp_g1) - 1.0;
                    const clamped_radicand = if (radicand < 0.0) 0.0 else radicand;
                    const bp_s1 = 1.0 / bp_g1 - @sqrt(clamped_radicand);
                    const bp_a0 = 0.5 * (1.0 - bp_s1);
                    const bp_a1 = bp_l1 * (1.0 + bp_s1);
                    const bp_a2 = -bp_s1;
                    bp_out = bp_a0 * (sample - self.price_lag_two) +
                        bp_a1 * self.bp_lag_one +
                        bp_a2 * self.bp_lag_two;
                    if (!math.isFinite(bp_out)) {
                        return error.NumericOverflow;
                    }
                }
            }
        }

        const bp_internal: f64 = if (math.isNan(bp_out)) 0.0 else bp_out;
        var roc_out: f64 = nan_value;
        if (bar_index >= 2 and !math.isNan(bp_out)) {
            roc_out = bp_internal - self.bp_lag_two;
        }

        self.filt_ring[filt_head] = filt_internal;
        self.filt_head = (filt_head + 1) % ring_size;
        self.price_lag_two = self.price_lag_one;
        self.price_lag_one = sample;
        self.filt_lag_two = self.filt_lag_one;
        self.filt_lag_one = filt_internal;
        self.bp_lag_two = self.bp_lag_one;
        self.bp_lag_one = bp_internal;
        self.dc_previous = dc_next;
        self.sample_count = bar_index + 1;

        self.last_output = .{
            .bandpass = bp_out,
            .roc = roc_out,
            .dominant_cycle = dc_out,
            .min_corr = min_corr_out,
            .filt = filt_out,
        };
        return self.last_output;
    }

    pub fn update(self: *AutoTuneFilter, sample: f64) AutoTuneFilterResult {
        return self.tryUpdate(sample) catch @panic("AutoTuneFilter.update failed");
    }

    pub const updateSample = update;

    fn wrapEntity(time: i64, out_value: AutoTuneFilterResult) OutputArray {
        var outputs = OutputArray{};
        outputs.append(.{ .scalar = .{ .time = time, .value = out_value.bandpass } });
        outputs.append(.{ .scalar = .{ .time = time, .value = out_value.roc } });
        outputs.append(.{ .scalar = .{ .time = time, .value = out_value.dominant_cycle } });
        outputs.append(.{ .scalar = .{ .time = time, .value = out_value.min_corr } });
        outputs.append(.{ .scalar = .{ .time = time, .value = out_value.filt } });
        return outputs;
    }

    pub fn updateScalar(self: *AutoTuneFilter, sample: *const Scalar) OutputArray {
        return wrapEntity(sample.time, self.update(sample.value));
    }

    pub fn updateBar(self: *AutoTuneFilter, sample: *const Bar) OutputArray {
        return wrapEntity(sample.time, self.update(self.bar_func(sample.*)));
    }

    pub fn updateQuote(self: *AutoTuneFilter, sample: *const Quote) OutputArray {
        return wrapEntity(sample.time, self.update(self.quote_func(sample.*)));
    }

    pub fn updateTrade(self: *AutoTuneFilter, sample: *const Trade) OutputArray {
        return wrapEntity(sample.time, self.update(self.trade_func(sample.*)));
    }

    pub fn isPrimed(self: *const AutoTuneFilter) bool {
        return self.sample_count >= self.prime_count;
    }

    pub fn getMetadata(self: *const AutoTuneFilter, out: *Metadata) void {
        const primary_mnemonic = self.mnemonicText();
        const primary_description = self.descriptionText();
        const texts = [_]build_metadata_mod.OutputText{
            .{ .mnemonic = primary_mnemonic, .description = primary_description },
            .{ .mnemonic = self.rocMnemonicText(), .description = self.rocDescriptionText() },
            .{ .mnemonic = self.dominantCycleMnemonicText(), .description = self.dominantCycleDescriptionText() },
            .{ .mnemonic = self.minCorrMnemonicText(), .description = self.minCorrDescriptionText() },
            .{ .mnemonic = self.filtMnemonicText(), .description = self.filtDescriptionText() },
        };
        build_metadata_mod.buildMetadata(
            out,
            .auto_tune_filter,
            primary_mnemonic,
            primary_description,
            &texts,
        );
    }

    pub fn indicator(self: *AutoTuneFilter) indicator_mod.Indicator {
        return .{
            .ptr = @ptrCast(self),
            .vtable = &vtable,
        };
    }

    const vtable = indicator_mod.Indicator.GenVTable(AutoTuneFilter);
};

const testdata = @import("testdata.zig");
const fixture_tolerance: f64 = 1e-13;

fn assertCloseOrNan(actual: f64, expected: f64) !void {
    if (math.isNan(expected)) {
        try std.testing.expect(math.isNan(actual));
        return;
    }
    try std.testing.expect(!math.isNan(actual));
    const allowed = @max(fixture_tolerance, fixture_tolerance * @abs(expected));
    try std.testing.expect(@abs(actual - expected) <= allowed);
}

fn verifyReferenceCase(
    allocator: std.mem.Allocator,
    window_arg: i32,
    bandwidth_arg: f64,
    expected_bp: [252]f64,
    expected_roc: [252]f64,
    expected_dc: [252]f64,
    expected_min_corr: [252]f64,
    expected_filt: [252]f64,
) !void {
    const input_close = testdata.testInput();
    var instance = try AutoTuneFilter.init(allocator, .{
        .window = window_arg,
        .bandwidth = bandwidth_arg,
    });
    defer instance.deinit();

    const window_usize: usize = @intCast(window_arg);
    try std.testing.expectEqual(2 * window_usize - 1, instance.warmupBars());

    for (input_close, 0..) |close_price, bar_index| {
        const computed = instance.update(close_price);
        try std.testing.expectEqual(bar_index >= 2 * window_usize - 1, instance.isPrimed());
        try assertCloseOrNan(computed.bandpass, expected_bp[bar_index]);
        try assertCloseOrNan(computed.roc, expected_roc[bar_index]);
        try assertCloseOrNan(computed.dominant_cycle, expected_dc[bar_index]);
        try assertCloseOrNan(computed.min_corr, expected_min_corr[bar_index]);
        try assertCloseOrNan(computed.filt, expected_filt[bar_index]);
        try assertCloseOrNan(instance.bandpass(), expected_bp[bar_index]);
        try assertCloseOrNan(instance.roc(), expected_roc[bar_index]);
        try assertCloseOrNan(instance.dominantCycle(), expected_dc[bar_index]);
        try assertCloseOrNan(instance.minCorr(), expected_min_corr[bar_index]);
        try assertCloseOrNan(instance.filt(), expected_filt[bar_index]);
    }
}

test "autotune filter matches all 12 reference cases" {
    const allocator = std.testing.allocator;
    try verifyReferenceCase(allocator, 10, 0.20, testdata.expectedW10_B0_20_BP(), testdata.expectedW10_B0_20_ROC(), testdata.expectedW10_B0_20_DC(), testdata.expectedW10_B0_20_MINCORR(), testdata.expectedW10_B0_20_FILT());
    try verifyReferenceCase(allocator, 10, 0.22, testdata.expectedW10_B0_22_BP(), testdata.expectedW10_B0_22_ROC(), testdata.expectedW10_B0_22_DC(), testdata.expectedW10_B0_22_MINCORR(), testdata.expectedW10_B0_22_FILT());
    try verifyReferenceCase(allocator, 10, 0.25, testdata.expectedW10_B0_25_BP(), testdata.expectedW10_B0_25_ROC(), testdata.expectedW10_B0_25_DC(), testdata.expectedW10_B0_25_MINCORR(), testdata.expectedW10_B0_25_FILT());
    try verifyReferenceCase(allocator, 19, 0.20, testdata.expectedW19_B0_20_BP(), testdata.expectedW19_B0_20_ROC(), testdata.expectedW19_B0_20_DC(), testdata.expectedW19_B0_20_MINCORR(), testdata.expectedW19_B0_20_FILT());
    try verifyReferenceCase(allocator, 19, 0.22, testdata.expectedW19_B0_22_BP(), testdata.expectedW19_B0_22_ROC(), testdata.expectedW19_B0_22_DC(), testdata.expectedW19_B0_22_MINCORR(), testdata.expectedW19_B0_22_FILT());
    try verifyReferenceCase(allocator, 19, 0.25, testdata.expectedW19_B0_25_BP(), testdata.expectedW19_B0_25_ROC(), testdata.expectedW19_B0_25_DC(), testdata.expectedW19_B0_25_MINCORR(), testdata.expectedW19_B0_25_FILT());
    try verifyReferenceCase(allocator, 20, 0.20, testdata.expectedW20_B0_20_BP(), testdata.expectedW20_B0_20_ROC(), testdata.expectedW20_B0_20_DC(), testdata.expectedW20_B0_20_MINCORR(), testdata.expectedW20_B0_20_FILT());
    try verifyReferenceCase(allocator, 20, 0.22, testdata.expectedW20_B0_22_BP(), testdata.expectedW20_B0_22_ROC(), testdata.expectedW20_B0_22_DC(), testdata.expectedW20_B0_22_MINCORR(), testdata.expectedW20_B0_22_FILT());
    try verifyReferenceCase(allocator, 20, 0.25, testdata.expectedW20_B0_25_BP(), testdata.expectedW20_B0_25_ROC(), testdata.expectedW20_B0_25_DC(), testdata.expectedW20_B0_25_MINCORR(), testdata.expectedW20_B0_25_FILT());
    try verifyReferenceCase(allocator, 26, 0.20, testdata.expectedW26_B0_20_BP(), testdata.expectedW26_B0_20_ROC(), testdata.expectedW26_B0_20_DC(), testdata.expectedW26_B0_20_MINCORR(), testdata.expectedW26_B0_20_FILT());
    try verifyReferenceCase(allocator, 26, 0.22, testdata.expectedW26_B0_22_BP(), testdata.expectedW26_B0_22_ROC(), testdata.expectedW26_B0_22_DC(), testdata.expectedW26_B0_22_MINCORR(), testdata.expectedW26_B0_22_FILT());
    try verifyReferenceCase(allocator, 26, 0.25, testdata.expectedW26_B0_25_BP(), testdata.expectedW26_B0_25_ROC(), testdata.expectedW26_B0_25_DC(), testdata.expectedW26_B0_25_MINCORR(), testdata.expectedW26_B0_25_FILT());
}

test "autotune filter validation mnemonics metadata and entities" {
    const allocator = std.testing.allocator;

    try std.testing.expectError(error.InvalidWindow, AutoTuneFilter.init(allocator, .{ .window = 1 }));
    try std.testing.expectError(error.InvalidWindow, AutoTuneFilter.init(allocator, .{ .window = 100_001 }));
    try std.testing.expectError(error.InvalidBandwidth, AutoTuneFilter.init(allocator, .{ .bandwidth = 0.0 }));
    try std.testing.expectError(error.InvalidBandwidth, AutoTuneFilter.init(allocator, .{ .bandwidth = 0.5 }));
    try std.testing.expectError(error.InvalidBandwidth, AutoTuneFilter.init(allocator, .{ .bandwidth = math.nan(f64) }));

    var storage: [96]u8 = undefined;
    try std.testing.expectEqualStrings("autf(20, 0.25)", try mnemonic(&storage, .{}));
    try std.testing.expectEqualStrings("autf-roc(20, 0.25)", try rocMnemonic(&storage, .{}));
    try std.testing.expectEqualStrings("autf-dc(20, 0.25)", try dominantCycleMnemonic(&storage, .{}));
    try std.testing.expectEqualStrings("autf-mincorr(20, 0.25)", try minCorrMnemonic(&storage, .{}));
    try std.testing.expectEqualStrings("autf-filt(20, 0.25)", try filtMnemonic(&storage, .{}));
    try std.testing.expectEqualStrings(
        "autf(19, 0.2, hl/2)",
        try mnemonic(&storage, .{ .window = 19, .bandwidth = 0.2, .bar_component = .median }),
    );
    try std.testing.expectEqualStrings(
        "autf(19, 0.2, hlc/3, a, v)",
        try mnemonic(&storage, .{
            .window = 19,
            .bandwidth = 0.2,
            .bar_component = .typical,
            .quote_component = .ask,
            .trade_component = .volume,
        }),
    );

    var win_two = try AutoTuneFilter.init(allocator, .{ .window = 2, .bandwidth = 0.25 });
    defer win_two.deinit();
    const input_close = testdata.testInput();
    try std.testing.expectEqual(@as(usize, 4), win_two.warmupBars());
    for (0..4) |bar_index| {
        const computed = win_two.update(input_close[bar_index]);
        try std.testing.expect(!win_two.isPrimed());
        try std.testing.expect(math.isNan(computed.filt));
    }
    const fifth = win_two.update(input_close[4]);
    try std.testing.expect(win_two.isPrimed());
    try std.testing.expect(!math.isNan(fifth.filt));
    try std.testing.expect(!math.isNan(fifth.bandpass));

    const snapshot_count = win_two.samplesSeen();
    const nan_out = win_two.update(math.nan(f64));
    try std.testing.expect(math.isNan(nan_out.bandpass));
    try std.testing.expectEqual(snapshot_count, win_two.samplesSeen());
    try std.testing.expectError(error.InvalidSample, win_two.tryUpdate(math.inf(f64)));
    try std.testing.expectEqual(snapshot_count, win_two.samplesSeen());

    win_two.reset();
    try std.testing.expect(!win_two.isPrimed());
    try std.testing.expectEqual(@as(usize, 0), win_two.samplesSeen());

    var default_instance = try AutoTuneFilter.initDefault(allocator);
    defer default_instance.deinit();
    var meta: Metadata = undefined;
    default_instance.getMetadata(&meta);
    try std.testing.expectEqual(.auto_tune_filter, meta.identifier);
    try std.testing.expectEqual(@as(usize, 5), meta.outputs_len);
    try std.testing.expectEqual(shape_mod.Shape.scalar, meta.outputs_buf[0].shape);
    try std.testing.expectEqualStrings("autf(20, 0.25)", meta.outputs_buf[0].mnemonic);
    try std.testing.expectEqualStrings("autf-filt(20, 0.25)", meta.outputs_buf[4].mnemonic);

    const descriptor = descriptor_mod.descriptorOf(.auto_tune_filter).?;
    try std.testing.expectEqualStrings("John Ehlers", descriptor.family);
    try std.testing.expectEqual(role_mod.Role.oscillator, descriptor.outputs[0].role);
    try std.testing.expectEqual(role_mod.Role.signal, descriptor.outputs[1].role);
    try std.testing.expectEqual(role_mod.Role.cycle_period, descriptor.outputs[2].role);
    try std.testing.expectEqual(role_mod.Role.correlation, descriptor.outputs[3].role);
    try std.testing.expectEqual(role_mod.Role.oscillator, descriptor.outputs[4].role);
    try std.testing.expectEqual(pane_mod.Pane.own, descriptor.outputs[0].pane);

    var entity_instance = try AutoTuneFilter.init(allocator, .{ .window = 10, .bandwidth = 0.25 });
    defer entity_instance.deinit();
    const expected_bp = testdata.expectedW10_B0_25_BP();
    for (0..19) |bar_index| {
        const bar = Bar{
            .time = 1000,
            .open = input_close[bar_index],
            .high = input_close[bar_index] + 1.0,
            .low = input_close[bar_index] - 1.0,
            .close = input_close[bar_index],
            .volume = 100.0,
        };
        _ = entity_instance.updateBar(&bar);
    }
    const scalar = Scalar{ .time = 1000, .value = input_close[19] };
    const scalar_out = entity_instance.updateScalar(&scalar);
    try assertCloseOrNan(scalar_out.values[0].scalar.value, expected_bp[19]);
    const quote = Quote{ .time = 1000, .bid_price = input_close[20] - 0.5, .ask_price = input_close[20] + 0.5, .bid_size = 1.0, .ask_size = 1.0 };
    const quote_out = entity_instance.updateQuote(&quote);
    try assertCloseOrNan(quote_out.values[0].scalar.value, expected_bp[20]);
    const trade = Trade{ .time = 1000, .price = input_close[21], .volume = 10.0 };
    const trade_out = entity_instance.updateTrade(&trade);
    try assertCloseOrNan(trade_out.values[0].scalar.value, expected_bp[21]);
}
