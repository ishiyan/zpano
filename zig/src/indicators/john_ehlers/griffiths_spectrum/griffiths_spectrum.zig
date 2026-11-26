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
const shape_mod = @import("../../core/outputs/shape.zig");
const heatmap_mod = @import("../../core/outputs/heatmap.zig");

const OutputArray = indicator_mod.OutputArray;
const Identifier = identifier_mod.Identifier;
const Metadata = metadata_mod.Metadata;
const Heatmap = heatmap_mod.Heatmap;

const two_pi: f64 = 2.0 * math.pi;
const agc_decay: f64 = 0.991;
const initial_peak: f64 = 0.1;
const power_scale: f64 = 0.1;
const power_memory: f64 = 0.9;
const array_limit: usize = 99;
const max_bins: usize = 97;
const mnemonic_buffer_size: usize = 64;
const description_buffer_size: usize = 128;

/// Output indices for Ehlers' Griffiths Spectrum indicator.
pub const GriffithsSpectrumOutput = enum(u8) {
    value = 1,
    instantaneous_period = 2,
};

/// Parameters to create a `GriffithsSpectrum`.
///
/// Defaults correspond to Ehlers' January 2025 article settings.
pub const GriffithsSpectrumParams = struct {
    lower_bound: i32 = 10,
    upper_bound: i32 = 40,
    length: i32 = 40,
    bar_component: ?bar_component.BarComponent = null,
    quote_component: ?quote_component.QuoteComponent = null,
    trade_component: ?trade_component.TradeComponent = null,
};

pub const Params = GriffithsSpectrumParams;

pub fn defaultParams() GriffithsSpectrumParams {
    return .{};
}

pub const Error = error{
    InvalidLowerBound,
    InvalidUpperBound,
    InvalidLength,
    InvalidBoundOrder,
    InvalidSample,
    NumericOverflow,
    MnemonicTooLong,
    OutOfMemory,
};

fn formatMnemonicInternal(
    buffer: []u8,
    prefix: []const u8,
    params: GriffithsSpectrumParams,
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

    return std.fmt.bufPrint(buffer, "{s}({d}, {d}, {d}{s})", .{
        prefix,
        params.lower_bound,
        params.upper_bound,
        params.length,
        comp_suffix,
    }) catch return error.MnemonicTooLong;
}

/// Builds the primary heatmap mnemonic into `buffer`.
pub fn mnemonic(buffer: []u8, params: GriffithsSpectrumParams) Error![]const u8 {
    return formatMnemonicInternal(buffer, "gs", params);
}

/// Builds the instantaneous-period mnemonic into `buffer`.
pub fn instantaneousPeriodMnemonic(buffer: []u8, params: GriffithsSpectrumParams) Error![]const u8 {
    return formatMnemonicInternal(buffer, "gs-ip", params);
}

/// Normalized spectrum heatmap column and instantaneous peak period per observation.
pub const SpectrumOutput = struct {
    heatmap: Heatmap,
    instantaneous_period: f64,
};

/// Snapshot of committed internal Griffiths LMS adaptive filter state.
pub const SpectrumState = struct {
    accepted_samples: usize,
    high_pass: f64,
    filtered: f64,
    peak: f64,
    signal: f64,
    fitted_value: f64,
    coefficients_storage: [array_limit + 2]f64 = [_]f64{0.0} ** (array_limit + 2),
    coefficients_len: usize = 0,
    power_storage: [max_bins]f64 = [_]f64{0.0} ** max_bins,
    bins_len: usize = 0,

    pub fn coefficients(self: *const SpectrumState) []const f64 {
        return self.coefficients_storage[0..self.coefficients_len];
    }

    pub fn power(self: *const SpectrumState) []const f64 {
        return self.power_storage[0..self.bins_len];
    }
};

pub const ResolvedParams = struct {
    lower_bound: usize,
    upper_bound: usize,
    length: usize,
};

/// Ehlers' Griffiths Spectrum indicator (January 2025 article).
pub const GriffithsSpectrum = struct {
    allocator: std.mem.Allocator,
    resolved: ResolvedParams,
    bins_len: usize,
    row_stride: usize,
    mu_step: f64,
    prime_count: usize,
    hp1: f64,
    hp2: f64,
    hp3: f64,
    ss1: f64,
    ss2: f64,
    ss3: f64,
    cosines: []f64,
    sines: []f64,
    sample_count: usize = 0,
    price_previous: f64 = 0.0,
    price_older: f64 = 0.0,
    hp_previous: f64 = 0.0,
    hp_older: f64 = 0.0,
    lp_previous: f64 = 0.0,
    lp_older: f64 = 0.0,
    peak: f64 = initial_peak,
    signal: f64 = 0.0,
    fitted_value: f64 = 0.0,
    history: [array_limit]f64 = [_]f64{0.0} ** array_limit,
    coefficients: [array_limit + 2]f64 = [_]f64{0.0} ** (array_limit + 2),
    power: [max_bins]f64 = [_]f64{0.0} ** max_bins,
    last_output: SpectrumOutput,
    bar_func: bar_component.BarFunc,
    quote_func: quote_component.QuoteFunc,
    trade_func: trade_component.TradeFunc,
    mnemonic_storage: [mnemonic_buffer_size]u8,
    mnemonic_len: usize,
    description_storage: [description_buffer_size]u8,
    description_len: usize,
    mnemonic_ip_storage: [mnemonic_buffer_size]u8,
    mnemonic_ip_len: usize,
    description_ip_storage: [description_buffer_size]u8,
    description_ip_len: usize,

    pub fn init(
        allocator: std.mem.Allocator,
        params: GriffithsSpectrumParams,
    ) Error!GriffithsSpectrum {
        if (params.lower_bound < 3 or params.lower_bound > array_limit) {
            return error.InvalidLowerBound;
        }
        if (params.upper_bound < 4 or params.upper_bound > array_limit) {
            return error.InvalidUpperBound;
        }
        if (params.length < 2 or params.length > array_limit) {
            return error.InvalidLength;
        }
        if (params.lower_bound >= params.upper_bound) {
            return error.InvalidBoundOrder;
        }

        const lower_bound: usize = @intCast(params.lower_bound);
        const upper_bound: usize = @intCast(params.upper_bound);
        const tap_count: usize = @intCast(params.length);
        const bins_len: usize = upper_bound - lower_bound + 1;
        const row_stride: usize = tap_count + 1;
        const prime_count: usize = @max(@as(usize, 4), tap_count);
        const mu_step: f64 = 1.0 / @as(f64, @floatFromInt(tap_count));

        const sqrt_two = @sqrt(2.0);
        const hp_angle = sqrt_two * math.pi / @as(f64, @floatFromInt(upper_bound));
        const hp_alpha = @exp(-hp_angle);
        const hp2 = 2.0 * hp_alpha * @cos(hp_angle);
        const hp3 = -hp_alpha * hp_alpha;
        const hp1 = (1.0 + hp2 - hp3) / 4.0;

        const ss_angle = sqrt_two * math.pi / @as(f64, @floatFromInt(lower_bound));
        const ss_alpha = @exp(-ss_angle);
        const ss2 = 2.0 * ss_alpha * @cos(ss_angle);
        const ss3 = -ss_alpha * ss_alpha;
        const ss1 = 1.0 - ss2 - ss3;

        const cosines = allocator.alloc(f64, bins_len * row_stride) catch return error.OutOfMemory;
        errdefer allocator.free(cosines);
        const sines = allocator.alloc(f64, bins_len * row_stride) catch return error.OutOfMemory;
        errdefer allocator.free(sines);

        @memset(cosines, 0.0);
        @memset(sines, 0.0);
        for (0..bins_len) |bin_index| {
            const period_float: f64 = @floatFromInt(lower_bound + bin_index);
            const row_offset = bin_index * row_stride;
            for (1..tap_count + 1) |tap| {
                const angle = (two_pi * @as(f64, @floatFromInt(tap))) / period_float;
                cosines[row_offset + tap] = @cos(angle);
                sines[row_offset + tap] = @sin(angle);
            }
        }

        const bar_comp = params.bar_component orelse bar_component.default_bar_component;
        const quote_comp = params.quote_component orelse quote_component.default_quote_component;
        const trade_comp = params.trade_component orelse trade_component.default_trade_component;

        var mnemonic_storage: [mnemonic_buffer_size]u8 = undefined;
        const mn = try mnemonic(&mnemonic_storage, params);

        var description_storage: [description_buffer_size]u8 = undefined;
        const desc = std.fmt.bufPrint(&description_storage, "Griffiths spectrum {s}", .{mn}) catch
            return error.MnemonicTooLong;

        var mnemonic_ip_storage: [mnemonic_buffer_size]u8 = undefined;
        const mn_ip = try instantaneousPeriodMnemonic(&mnemonic_ip_storage, params);

        var description_ip_storage: [description_buffer_size]u8 = undefined;
        const desc_ip = std.fmt.bufPrint(
            &description_ip_storage,
            "Griffiths spectrum instantaneous period {s}",
            .{mn_ip},
        ) catch return error.MnemonicTooLong;

        return .{
            .allocator = allocator,
            .resolved = .{
                .lower_bound = lower_bound,
                .upper_bound = upper_bound,
                .length = tap_count,
            },
            .bins_len = bins_len,
            .row_stride = row_stride,
            .mu_step = mu_step,
            .prime_count = prime_count,
            .hp1 = hp1,
            .hp2 = hp2,
            .hp3 = hp3,
            .ss1 = ss1,
            .ss2 = ss2,
            .ss3 = ss3,
            .cosines = cosines,
            .sines = sines,
            .last_output = .{
                .heatmap = Heatmap.empty(
                    0,
                    @floatFromInt(lower_bound),
                    @floatFromInt(upper_bound),
                    1.0,
                ),
                .instantaneous_period = math.nan(f64),
            },
            .bar_func = bar_component.componentValue(bar_comp),
            .quote_func = quote_component.componentValue(quote_comp),
            .trade_func = trade_component.componentValue(trade_comp),
            .mnemonic_storage = mnemonic_storage,
            .mnemonic_len = mn.len,
            .description_storage = description_storage,
            .description_len = desc.len,
            .mnemonic_ip_storage = mnemonic_ip_storage,
            .mnemonic_ip_len = mn_ip.len,
            .description_ip_storage = description_ip_storage,
            .description_ip_len = desc_ip.len,
        };
    }

    pub fn initDefault(allocator: std.mem.Allocator) Error!GriffithsSpectrum {
        return init(allocator, defaultParams());
    }

    pub fn deinit(self: *GriffithsSpectrum) void {
        self.allocator.free(self.cosines);
        self.allocator.free(self.sines);
    }

    pub fn reset(self: *GriffithsSpectrum) void {
        self.sample_count = 0;
        self.price_previous = 0.0;
        self.price_older = 0.0;
        self.hp_previous = 0.0;
        self.hp_older = 0.0;
        self.lp_previous = 0.0;
        self.lp_older = 0.0;
        self.peak = initial_peak;
        self.signal = 0.0;
        self.fitted_value = 0.0;
        @memset(&self.history, 0.0);
        @memset(&self.coefficients, 0.0);
        @memset(&self.power, 0.0);
        self.last_output = .{
            .heatmap = Heatmap.empty(
                0,
                @floatFromInt(self.resolved.lower_bound),
                @floatFromInt(self.resolved.upper_bound),
                1.0,
            ),
            .instantaneous_period = math.nan(f64),
        };
    }

    pub fn fixSlices(self: *GriffithsSpectrum) void {
        _ = self;
    }

    pub fn mnemonicText(self: *const GriffithsSpectrum) []const u8 {
        return self.mnemonic_storage[0..self.mnemonic_len];
    }

    fn descriptionText(self: *const GriffithsSpectrum) []const u8 {
        return self.description_storage[0..self.description_len];
    }

    pub fn instantaneousPeriodMnemonicText(self: *const GriffithsSpectrum) []const u8 {
        return self.mnemonic_ip_storage[0..self.mnemonic_ip_len];
    }

    fn instantaneousPeriodDescriptionText(self: *const GriffithsSpectrum) []const u8 {
        return self.description_ip_storage[0..self.description_ip_len];
    }

    pub fn parameters(self: *const GriffithsSpectrum) ResolvedParams {
        return self.resolved;
    }

    pub fn lowerBound(self: *const GriffithsSpectrum) usize {
        return self.resolved.lower_bound;
    }

    pub fn upperBound(self: *const GriffithsSpectrum) usize {
        return self.resolved.upper_bound;
    }

    pub fn length(self: *const GriffithsSpectrum) usize {
        return self.resolved.length;
    }

    pub fn warmupBars(self: *const GriffithsSpectrum) usize {
        return self.prime_count - 1;
    }

    pub fn samplesSeen(self: *const GriffithsSpectrum) usize {
        return self.sample_count;
    }

    pub fn state(self: *const GriffithsSpectrum) SpectrumState {
        const coeffs_len = self.resolved.length + 2;
        var out_state = SpectrumState{
            .accepted_samples = self.sample_count,
            .high_pass = self.hp_previous,
            .filtered = self.lp_previous,
            .peak = self.peak,
            .signal = self.signal,
            .fitted_value = self.fitted_value,
            .coefficients_len = coeffs_len,
            .bins_len = self.bins_len,
        };
        @memcpy(out_state.coefficients_storage[0..coeffs_len], self.coefficients[0..coeffs_len]);
        @memcpy(out_state.power_storage[0..self.bins_len], self.power[0..self.bins_len]);
        return out_state;
    }

    pub fn output(self: *const GriffithsSpectrum) SpectrumOutput {
        return self.last_output;
    }

    pub fn tryUpdate(self: *GriffithsSpectrum, sample: f64, time: i64) Error!SpectrumOutput {
        if (math.isInf(sample)) {
            return error.InvalidSample;
        }
        const lower_float: f64 = @floatFromInt(self.resolved.lower_bound);
        const upper_float: f64 = @floatFromInt(self.resolved.upper_bound);
        if (math.isNan(sample)) {
            return .{
                .heatmap = Heatmap.empty(time, lower_float, upper_float, 1.0),
                .instantaneous_period = math.nan(f64),
            };
        }

        const next_count = self.sample_count + 1;
        var high_pass: f64 = 0.0;
        var filtered: f64 = 0.0;
        if (next_count >= 4) {
            high_pass = self.hp1 * (sample - 2.0 * self.price_previous + self.price_older) +
                self.hp2 * self.hp_previous +
                self.hp3 * self.hp_older;
            filtered = self.ss1 * ((high_pass + self.hp_previous) / 2.0) +
                self.ss2 * self.lp_previous +
                self.ss3 * self.lp_older;
            if (!math.isFinite(high_pass) or !math.isFinite(filtered)) {
                return error.NumericOverflow;
            }
        }

        var next_peak = agc_decay * self.peak;
        if (@abs(filtered) > next_peak) {
            next_peak = @abs(filtered);
        }
        var next_signal = self.signal;
        if (next_peak != 0.0) {
            next_signal = filtered / next_peak;
        }
        if (!math.isFinite(next_peak) or !math.isFinite(next_signal)) {
            return error.NumericOverflow;
        }

        const tap_count = self.resolved.length;
        var next_history: [array_limit]f64 = [_]f64{0.0} ** array_limit;
        next_history[0] = next_signal;
        if (tap_count > 1) {
            @memcpy(next_history[1..tap_count], self.history[0 .. tap_count - 1]);
        }

        var window: [array_limit + 1]f64 = [_]f64{0.0} ** (array_limit + 1);
        for (1..tap_count + 1) |tap| {
            window[tap] = next_history[tap_count - tap];
        }

        var fitted: f64 = 0.0;
        for (1..tap_count + 1) |tap| {
            fitted += window[tap_count - tap] * self.coefficients[tap];
        }
        const error_term = window[tap_count] - fitted;
        var next_coefficients = self.coefficients;
        for (1..tap_count + 1) |tap| {
            next_coefficients[tap] += self.mu_step * error_term * window[tap_count - tap];
            if (!math.isFinite(next_coefficients[tap])) {
                return error.NumericOverflow;
            }
        }

        var raw_power: [max_bins]f64 = [_]f64{0.0} ** max_bins;
        for (0..self.bins_len) |bin_index| {
            const row_offset = bin_index * self.row_stride;
            var real_part: f64 = 0.0;
            var imaginary_part: f64 = 0.0;
            for (1..tap_count + 1) |tap| {
                const coefficient = next_coefficients[tap];
                real_part += coefficient * self.cosines[row_offset + tap];
                imaginary_part += coefficient * self.sines[row_offset + tap];
            }
            const denominator = (1.0 - real_part) * (1.0 - real_part) + imaginary_part * imaginary_part;
            if (denominator <= 0.0 or !math.isFinite(denominator)) {
                return error.NumericOverflow;
            }
            const power_bin = power_scale / denominator;
            if (!math.isFinite(power_bin)) {
                return error.NumericOverflow;
            }
            raw_power[bin_index] = power_bin;
        }

        var smoothed_power: [max_bins]f64 = [_]f64{0.0} ** max_bins;
        var maximum_power: f64 = 0.0;
        for (0..self.bins_len) |bin_index| {
            const power_bin = raw_power[bin_index] + power_memory * self.power[bin_index];
            smoothed_power[bin_index] = power_bin;
            if (bin_index == 0 or power_bin > maximum_power) {
                maximum_power = power_bin;
            }
        }
        if (maximum_power != 0.0) {
            for (0..self.bins_len) |bin_index| {
                smoothed_power[bin_index] /= maximum_power;
                if (!math.isFinite(smoothed_power[bin_index])) {
                    return error.NumericOverflow;
                }
            }
        }

        var peak_maximum: f64 = 0.0;
        var peak_period: f64 = lower_float;
        for (0..self.bins_len) |bin_index| {
            const power_bin = smoothed_power[bin_index];
            if (power_bin > peak_maximum) {
                peak_maximum = power_bin;
                peak_period = @floatFromInt(self.resolved.lower_bound + bin_index);
            }
        }

        self.sample_count = next_count;
        self.price_older = self.price_previous;
        self.price_previous = sample;
        self.hp_older = self.hp_previous;
        self.hp_previous = high_pass;
        self.lp_older = self.lp_previous;
        self.lp_previous = filtered;
        self.peak = next_peak;
        self.signal = next_signal;
        self.fitted_value = fitted;
        @memcpy(self.history[0..tap_count], next_history[0..tap_count]);
        self.coefficients = next_coefficients;
        @memcpy(self.power[0..self.bins_len], smoothed_power[0..self.bins_len]);

        const current_output: SpectrumOutput = if (self.sample_count >= self.prime_count) blk: {
            const active_values = smoothed_power[0..self.bins_len];
            var value_min = active_values[0];
            var value_max = active_values[0];
            for (active_values[1..]) |cell| {
                if (cell < value_min) value_min = cell;
                if (cell > value_max) value_max = cell;
            }
            break :blk .{
                .heatmap = Heatmap.new(time, lower_float, upper_float, 1.0, value_min, value_max, active_values),
                .instantaneous_period = peak_period,
            };
        } else .{
            .heatmap = Heatmap.empty(time, lower_float, upper_float, 1.0),
            .instantaneous_period = math.nan(f64),
        };

        self.last_output = current_output;
        return current_output;
    }

    pub fn update(self: *GriffithsSpectrum, sample: f64, time: i64) SpectrumOutput {
        return self.tryUpdate(sample, time) catch @panic("GriffithsSpectrum.update failed");
    }

    pub const updateSample = update;

    fn wrapEntity(time: i64, out_value: SpectrumOutput) OutputArray {
        var arr = OutputArray{};
        arr.append(.{ .heatmap = out_value.heatmap });
        arr.append(.{ .scalar = .{ .time = time, .value = out_value.instantaneous_period } });
        return arr;
    }

    pub fn updateScalar(self: *GriffithsSpectrum, sample: *const Scalar) OutputArray {
        return wrapEntity(sample.time, self.update(sample.value, sample.time));
    }

    pub fn updateBar(self: *GriffithsSpectrum, sample: *const Bar) OutputArray {
        return wrapEntity(sample.time, self.update(self.bar_func(sample.*), sample.time));
    }

    pub fn updateQuote(self: *GriffithsSpectrum, sample: *const Quote) OutputArray {
        return wrapEntity(sample.time, self.update(self.quote_func(sample.*), sample.time));
    }

    pub fn updateTrade(self: *GriffithsSpectrum, sample: *const Trade) OutputArray {
        return wrapEntity(sample.time, self.update(self.trade_func(sample.*), sample.time));
    }

    pub fn isPrimed(self: *const GriffithsSpectrum) bool {
        return self.sample_count >= self.prime_count;
    }

    pub fn getMetadata(self: *const GriffithsSpectrum, out: *Metadata) void {
        const mn = self.mnemonicText();
        const desc = self.descriptionText();
        const texts = [_]build_metadata_mod.OutputText{
            .{ .mnemonic = mn, .description = desc },
            .{
                .mnemonic = self.instantaneousPeriodMnemonicText(),
                .description = self.instantaneousPeriodDescriptionText(),
            },
        };
        build_metadata_mod.buildMetadata(out, .griffiths_spectrum, mn, desc, &texts);
    }

    pub fn indicator(self: *GriffithsSpectrum) indicator_mod.Indicator {
        return .{
            .ptr = @ptrCast(self),
            .vtable = &vtable,
        };
    }

    const vtable = indicator_mod.Indicator.GenVTable(GriffithsSpectrum);
};

const testing = std.testing;
const testdata = @import("testdata.zig");

const fixture_tolerance: f64 = 2e-13;

fn expectCloseOrNan(actual: f64, expected: f64) !void {
    if (math.isNan(expected)) {
        try testing.expect(math.isNan(actual));
        return;
    }
    try testing.expect(math.isFinite(actual));
    try testing.expect(@abs(actual - expected) <= fixture_tolerance);
}

fn verifyReferenceCase(
    comptime cols: usize,
    params: Params,
    input_close: *const [252]f64,
    expected_heatmap: *const [252][cols]f64,
    expected_min: *const [252]f64,
    expected_max: *const [252]f64,
    expected_ip: *const [252]f64,
) !void {
    var instance = try GriffithsSpectrum.init(testing.allocator, params);
    defer instance.deinit();

    const prime_count: usize = @max(@as(usize, 4), @as(usize, @intCast(params.length)));
    for (0..252) |bar_index| {
        const timestamp: i64 = @intCast(bar_index + 1);
        const current_output = instance.update(input_close[bar_index], timestamp);
        try testing.expectEqual(bar_index + 1 >= prime_count, instance.isPrimed());
        try expectCloseOrNan(current_output.heatmap.value_min, expected_min[bar_index]);
        try expectCloseOrNan(current_output.heatmap.value_max, expected_max[bar_index]);
        try expectCloseOrNan(current_output.instantaneous_period, expected_ip[bar_index]);

        if (bar_index + 1 < prime_count) {
            try testing.expect(current_output.heatmap.isEmpty());
        } else {
            const values = current_output.heatmap.valuesSlice();
            try testing.expectEqual(cols, values.len);
            for (0..cols) |bin_index| {
                try expectCloseOrNan(values[bin_index], expected_heatmap[bar_index][bin_index]);
            }
        }
    }

    const snapshot = instance.state();
    const coeffs = snapshot.coefficients();
    try testing.expectEqual(@as(f64, 0.0), coeffs[0]);
    try testing.expectEqual(@as(f64, 0.0), coeffs[coeffs.len - 1]);
}

test "griffiths spectrum reference fixtures" {
    const input_close = testdata.testInput();
    {
        const hm = testdata.expectedLB10_UB40_L40_HEATMAP();
        const mn = testdata.expectedLB10_UB40_L40_MIN();
        const mx = testdata.expectedLB10_UB40_L40_MAX();
        const ip = testdata.expectedLB10_UB40_L40_IP();
        try verifyReferenceCase(31, .{ .lower_bound = 10, .upper_bound = 40, .length = 40 }, &input_close, &hm, &mn, &mx, &ip);
    }
    {
        const hm = testdata.expectedLB10_UB40_L54_HEATMAP();
        const mn = testdata.expectedLB10_UB40_L54_MIN();
        const mx = testdata.expectedLB10_UB40_L54_MAX();
        const ip = testdata.expectedLB10_UB40_L54_IP();
        try verifyReferenceCase(31, .{ .lower_bound = 10, .upper_bound = 40, .length = 54 }, &input_close, &hm, &mn, &mx, &ip);
    }
    {
        const hm = testdata.expectedLB18_UB40_L40_HEATMAP();
        const mn = testdata.expectedLB18_UB40_L40_MIN();
        const mx = testdata.expectedLB18_UB40_L40_MAX();
        const ip = testdata.expectedLB18_UB40_L40_IP();
        try verifyReferenceCase(23, .{ .lower_bound = 18, .upper_bound = 40, .length = 40 }, &input_close, &hm, &mn, &mx, &ip);
    }
    {
        const hm = testdata.expectedLB18_UB40_L80_HEATMAP();
        const mn = testdata.expectedLB18_UB40_L80_MIN();
        const mx = testdata.expectedLB18_UB40_L80_MAX();
        const ip = testdata.expectedLB18_UB40_L80_IP();
        try verifyReferenceCase(23, .{ .lower_bound = 18, .upper_bound = 40, .length = 80 }, &input_close, &hm, &mn, &mx, &ip);
    }
    {
        const hm = testdata.expectedLB12_UB24_L24_HEATMAP();
        const mn = testdata.expectedLB12_UB24_L24_MIN();
        const mx = testdata.expectedLB12_UB24_L24_MAX();
        const ip = testdata.expectedLB12_UB24_L24_IP();
        try verifyReferenceCase(13, .{ .lower_bound = 12, .upper_bound = 24, .length = 24 }, &input_close, &hm, &mn, &mx, &ip);
    }
    {
        const hm = testdata.expectedLB9_UB18_L18_HEATMAP();
        const mn = testdata.expectedLB9_UB18_L18_MIN();
        const mx = testdata.expectedLB9_UB18_L18_MAX();
        const ip = testdata.expectedLB9_UB18_L18_IP();
        try verifyReferenceCase(10, .{ .lower_bound = 9, .upper_bound = 18, .length = 18 }, &input_close, &hm, &mn, &mx, &ip);
    }
    {
        const hm = testdata.expectedLB9_UB99_L99_HEATMAP();
        const mn = testdata.expectedLB9_UB99_L99_MIN();
        const mx = testdata.expectedLB9_UB99_L99_MAX();
        const ip = testdata.expectedLB9_UB99_L99_IP();
        try verifyReferenceCase(91, .{ .lower_bound = 9, .upper_bound = 99, .length = 99 }, &input_close, &hm, &mn, &mx, &ip);
    }
    {
        const hm = testdata.expectedLB24_UB60_L60_HEATMAP();
        const mn = testdata.expectedLB24_UB60_L60_MIN();
        const mx = testdata.expectedLB24_UB60_L60_MAX();
        const ip = testdata.expectedLB24_UB60_L60_IP();
        try verifyReferenceCase(37, .{ .lower_bound = 24, .upper_bound = 60, .length = 60 }, &input_close, &hm, &mn, &mx, &ip);
    }
}

test "griffiths spectrum validation mnemonics metadata entities atomicity reset" {
    try testing.expectError(error.InvalidLowerBound, GriffithsSpectrum.init(testing.allocator, .{ .lower_bound = 2 }));
    try testing.expectError(error.InvalidLowerBound, GriffithsSpectrum.init(testing.allocator, .{ .lower_bound = 100 }));
    try testing.expectError(error.InvalidUpperBound, GriffithsSpectrum.init(testing.allocator, .{ .upper_bound = 3 }));
    try testing.expectError(error.InvalidUpperBound, GriffithsSpectrum.init(testing.allocator, .{ .upper_bound = 100 }));
    try testing.expectError(error.InvalidBoundOrder, GriffithsSpectrum.init(testing.allocator, .{ .lower_bound = 40, .upper_bound = 40 }));
    try testing.expectError(error.InvalidBoundOrder, GriffithsSpectrum.init(testing.allocator, .{ .lower_bound = 41, .upper_bound = 40 }));
    try testing.expectError(error.InvalidLength, GriffithsSpectrum.init(testing.allocator, .{ .length = 1 }));
    try testing.expectError(error.InvalidLength, GriffithsSpectrum.init(testing.allocator, .{ .length = 100 }));

    const MnemonicCase = struct {
        params: Params,
        want_main: []const u8,
        want_ip: []const u8,
    };
    const mnemonic_cases = [_]MnemonicCase{
        .{ .params = defaultParams(), .want_main = "gs(10, 40, 40)", .want_ip = "gs-ip(10, 40, 40)" },
        .{ .params = .{ .bar_component = .median }, .want_main = "gs(10, 40, 40, hl/2)", .want_ip = "gs-ip(10, 40, 40, hl/2)" },
        .{ .params = .{ .quote_component = .bid }, .want_main = "gs(10, 40, 40, b)", .want_ip = "gs-ip(10, 40, 40, b)" },
        .{ .params = .{ .trade_component = .volume }, .want_main = "gs(10, 40, 40, v)", .want_ip = "gs-ip(10, 40, 40, v)" },
        .{ .params = .{ .bar_component = .open, .quote_component = .ask }, .want_main = "gs(10, 40, 40, o, a)", .want_ip = "gs-ip(10, 40, 40, o, a)" },
        .{ .params = .{ .bar_component = .open, .trade_component = .volume }, .want_main = "gs(10, 40, 40, o, v)", .want_ip = "gs-ip(10, 40, 40, o, v)" },
        .{ .params = .{ .quote_component = .bid, .trade_component = .volume }, .want_main = "gs(10, 40, 40, b, v)", .want_ip = "gs-ip(10, 40, 40, b, v)" },
        .{
            .params = .{
                .lower_bound = 12,
                .upper_bound = 24,
                .length = 24,
                .bar_component = .typical,
                .quote_component = .ask,
                .trade_component = .volume,
            },
            .want_main = "gs(12, 24, 24, hlc/3, a, v)",
            .want_ip = "gs-ip(12, 24, 24, hlc/3, a, v)",
        },
    };
    for (mnemonic_cases) |case_item| {
        var main_buffer: [64]u8 = undefined;
        var ip_buffer: [64]u8 = undefined;
        try testing.expectEqualStrings(case_item.want_main, try mnemonic(&main_buffer, case_item.params));
        try testing.expectEqualStrings(case_item.want_ip, try instantaneousPeriodMnemonic(&ip_buffer, case_item.params));

        var instance = try GriffithsSpectrum.init(testing.allocator, case_item.params);
        defer instance.deinit();
        var meta: Metadata = undefined;
        instance.getMetadata(&meta);
        try testing.expectEqual(Identifier.griffiths_spectrum, meta.identifier);
        try testing.expectEqualStrings(case_item.want_main, meta.mnemonic);
        try testing.expectEqual(@as(usize, 2), meta.outputs_len);
        try testing.expectEqual(shape_mod.Shape.heatmap, meta.outputs_buf[0].shape);
        try testing.expectEqualStrings(case_item.want_main, meta.outputs_buf[0].mnemonic);
        try testing.expectEqual(shape_mod.Shape.scalar, meta.outputs_buf[1].shape);
        try testing.expectEqualStrings(case_item.want_ip, meta.outputs_buf[1].mnemonic);
    }

    const desc = descriptor_mod.descriptorOf(.griffiths_spectrum) orelse return error.TestUnexpectedResult;
    try testing.expectEqualStrings("John Ehlers", desc.family);
    try testing.expectEqual(@as(usize, 2), desc.outputs.len);

    const input_close = testdata.testInput();
    const input_open = testdata.testOpen();
    const input_high = testdata.testHigh();
    const input_low = testdata.testLow();

    var scalar_ind = try GriffithsSpectrum.initDefault(testing.allocator);
    defer scalar_ind.deinit();
    var bar_ind = try GriffithsSpectrum.initDefault(testing.allocator);
    defer bar_ind.deinit();
    var quote_ind = try GriffithsSpectrum.initDefault(testing.allocator);
    defer quote_ind.deinit();
    var trade_ind = try GriffithsSpectrum.initDefault(testing.allocator);
    defer trade_ind.deinit();
    var open_ind = try GriffithsSpectrum.init(testing.allocator, .{ .bar_component = .open });
    defer open_ind.deinit();
    var open_ref = try GriffithsSpectrum.initDefault(testing.allocator);
    defer open_ref.deinit();

    for (0..60) |bar_index| {
        const timestamp: i64 = @intCast(bar_index + 1);
        const close_price = input_close[bar_index];
        const scalar_sample = Scalar{ .time = timestamp, .value = close_price };
        const bar_sample = Bar{
            .time = timestamp,
            .open = input_open[bar_index],
            .high = input_high[bar_index],
            .low = input_low[bar_index],
            .close = close_price,
            .volume = 1000.0,
        };
        const quote_sample = Quote{
            .time = timestamp,
            .bid_price = close_price - 0.5,
            .ask_price = close_price + 0.5,
            .bid_size = 10.0,
            .ask_size = 10.0,
        };
        const trade_sample = Trade{
            .time = timestamp,
            .price = close_price,
            .volume = 10.0,
        };

        const s_out = scalar_ind.updateScalar(&scalar_sample);
        const b_out = bar_ind.updateBar(&bar_sample);
        const q_out = quote_ind.updateQuote(&quote_sample);
        const t_out = trade_ind.updateTrade(&trade_sample);

        try expectCloseOrNan(b_out.values[1].scalar.value, s_out.values[1].scalar.value);
        try expectCloseOrNan(q_out.values[1].scalar.value, s_out.values[1].scalar.value);
        try expectCloseOrNan(t_out.values[1].scalar.value, s_out.values[1].scalar.value);

        const open_bar_out = open_ind.updateBar(&bar_sample);
        const open_scalar = Scalar{ .time = timestamp, .value = input_open[bar_index] };
        const open_ref_out = open_ref.updateScalar(&open_scalar);
        try expectCloseOrNan(open_bar_out.values[1].scalar.value, open_ref_out.values[1].scalar.value);
    }

    var short_ind = try GriffithsSpectrum.init(testing.allocator, .{ .lower_bound = 18, .upper_bound = 40, .length = 2 });
    defer short_ind.deinit();
    for (1..11) |step| {
        const out = short_ind.update(100.0, @intCast(step));
        if (step < 4) {
            try testing.expect(out.heatmap.isEmpty());
            try testing.expect(math.isNan(out.instantaneous_period));
        } else {
            try testing.expectEqual(@as(f64, 18.0), out.instantaneous_period);
        }
    }

    const before_count = scalar_ind.samplesSeen();
    const nan_out = scalar_ind.update(math.nan(f64), 999);
    try testing.expect(nan_out.heatmap.isEmpty());
    try testing.expect(math.isNan(nan_out.instantaneous_period));
    try testing.expectError(error.InvalidSample, scalar_ind.tryUpdate(math.inf(f64), 999));
    try testing.expectEqual(before_count, scalar_ind.samplesSeen());

    scalar_ind.reset();
    try testing.expectEqual(@as(usize, 0), scalar_ind.samplesSeen());
    try testing.expect(!scalar_ind.isPrimed());
}
