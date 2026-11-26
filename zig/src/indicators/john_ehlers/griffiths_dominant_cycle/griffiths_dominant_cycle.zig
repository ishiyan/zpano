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
const line_indicator_mod = @import("../../core/line_indicator.zig");
const build_metadata_mod = @import("../../core/build_metadata.zig");
const component_triple_mnemonic_mod = @import("../../core/component_triple_mnemonic.zig");
const descriptor_mod = @import("../../core/descriptor.zig");
const identifier_mod = @import("../../core/identifier.zig");
const metadata_mod = @import("../../core/metadata.zig");
const shape_mod = @import("../../core/outputs/shape.zig");

const OutputArray = indicator_mod.OutputArray;
const LineIndicator = line_indicator_mod.LineIndicator;
const Identifier = identifier_mod.Identifier;
const Metadata = metadata_mod.Metadata;

const two_pi: f64 = 2.0 * math.pi;
const agc_decay: f64 = 0.991;
const initial_peak: f64 = 0.1;
const power_scale: f64 = 0.1;
const max_cycle_change: f64 = 2.0;
const array_limit: usize = 200;
const max_bins: usize = 198;
const mnemonic_buffer_size: usize = 64;
const description_buffer_size: usize = 128;

/// Output indices for Ehlers' Griffiths Dominant Cycle indicator.
pub const GriffithsDominantCycleOutput = enum(u8) {
    value = 1,
};

/// Parameters to create a `GriffithsDominantCycle`.
///
/// Defaults correspond to Ehlers' January 2025 article settings.
pub const GriffithsDominantCycleParams = struct {
    lower_bound: i32 = 18,
    upper_bound: i32 = 40,
    length: i32 = 40,
    bar_component: ?bar_component.BarComponent = null,
    quote_component: ?quote_component.QuoteComponent = null,
    trade_component: ?trade_component.TradeComponent = null,
};

pub const Params = GriffithsDominantCycleParams;

pub fn defaultParams() GriffithsDominantCycleParams {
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

/// Builds the mnemonic into `buffer`.
pub fn mnemonic(buffer: []u8, params: GriffithsDominantCycleParams) Error![]const u8 {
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

    return std.fmt.bufPrint(buffer, "gdc({d}, {d}, {d}{s})", .{
        params.lower_bound,
        params.upper_bound,
        params.length,
        comp_suffix,
    }) catch return error.MnemonicTooLong;
}

/// Snapshot of committed internal Griffiths LMS adaptive filter state.
pub const DominantCycleState = struct {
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
    cycle: f64,

    pub fn coefficients(self: *const DominantCycleState) []const f64 {
        return self.coefficients_storage[0..self.coefficients_len];
    }

    pub fn power(self: *const DominantCycleState) []const f64 {
        return self.power_storage[0..self.bins_len];
    }
};

pub const ResolvedParams = struct {
    lower_bound: usize,
    upper_bound: usize,
    length: usize,
};

/// Ehlers' January 2025 Griffiths Dominant Cycle indicator (TASC "Griffiths' Algorithm").
pub const GriffithsDominantCycle = struct {
    allocator: std.mem.Allocator,
    line: LineIndicator,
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
    coefficients: [array_limit + 1]f64 = [_]f64{0.0} ** (array_limit + 1),
    power: [max_bins]f64 = [_]f64{0.0} ** max_bins,
    cycle: f64 = 0.0,
    current_value: f64 = math.nan(f64),
    mnemonic_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_len: usize = 0,
    description_storage: [description_buffer_size]u8 = undefined,
    description_len: usize = 0,

    pub fn init(allocator: std.mem.Allocator, params: GriffithsDominantCycleParams) Error!GriffithsDominantCycle {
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

        var mnemonic_storage: [mnemonic_buffer_size]u8 = undefined;
        const mnemonic_slice = try mnemonic(&mnemonic_storage, params);

        var description_storage: [description_buffer_size]u8 = undefined;
        const description_slice = std.fmt.bufPrint(
            &description_storage,
            "Griffiths dominant cycle {s}",
            .{mnemonic_slice},
        ) catch return error.MnemonicTooLong;

        return .{
            .allocator = allocator,
            .line = LineIndicator.new(
                "",
                "",
                params.bar_component,
                params.quote_component,
                params.trade_component,
            ),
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
            .mnemonic_storage = mnemonic_storage,
            .mnemonic_len = mnemonic_slice.len,
            .description_storage = description_storage,
            .description_len = description_slice.len,
        };
    }

    pub fn initDefault(allocator: std.mem.Allocator) Error!GriffithsDominantCycle {
        return init(allocator, defaultParams());
    }

    pub fn deinit(self: *GriffithsDominantCycle) void {
        self.allocator.free(self.cosines);
        self.allocator.free(self.sines);
    }

    pub fn reset(self: *GriffithsDominantCycle) void {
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
        self.cycle = 0.0;
        self.current_value = math.nan(f64);
    }

    pub fn fixSlices(self: *GriffithsDominantCycle) void {
        self.line.mnemonic = self.mnemonic_storage[0..self.mnemonic_len];
        self.line.description = self.description_storage[0..self.description_len];
    }

    pub fn mnemonicText(self: *const GriffithsDominantCycle) []const u8 {
        return self.mnemonic_storage[0..self.mnemonic_len];
    }

    fn descriptionText(self: *const GriffithsDominantCycle) []const u8 {
        return self.description_storage[0..self.description_len];
    }

    pub fn parameters(self: *const GriffithsDominantCycle) ResolvedParams {
        return self.resolved;
    }

    pub fn warmupBars(self: *const GriffithsDominantCycle) usize {
        return self.prime_count - 1;
    }

    pub fn samplesSeen(self: *const GriffithsDominantCycle) usize {
        return self.sample_count;
    }

    pub fn value(self: *const GriffithsDominantCycle) f64 {
        return self.current_value;
    }

    pub fn state(self: *const GriffithsDominantCycle) DominantCycleState {
        var snapshot = DominantCycleState{
            .accepted_samples = self.sample_count,
            .high_pass = self.hp_previous,
            .filtered = self.lp_previous,
            .peak = self.peak,
            .signal = self.signal,
            .fitted_value = self.fitted_value,
            .coefficients_len = self.resolved.length + 1,
            .bins_len = self.bins_len,
            .cycle = self.cycle,
        };
        @memcpy(
            snapshot.coefficients_storage[0 .. self.resolved.length + 1],
            self.coefficients[0 .. self.resolved.length + 1],
        );
        @memcpy(snapshot.power_storage[0..self.bins_len], self.power[0..self.bins_len]);
        return snapshot;
    }

    /// Consumes one scalar sample and returns an error on infinite or overflowing values.
    pub fn tryUpdate(self: *GriffithsDominantCycle, sample: f64) Error!f64 {
        if (math.isNan(sample)) {
            return math.nan(f64);
        }
        if (!math.isFinite(sample)) {
            return error.InvalidSample;
        }

        const next_count = self.sample_count + 1;
        var high_pass: f64 = 0.0;
        var filtered: f64 = 0.0;
        if (next_count >= 4) {
            high_pass = self.hp1 * (sample - 2.0 * self.price_previous + self.price_older) +
                self.hp2 * self.hp_previous +
                self.hp3 * self.hp_older;
            filtered = self.ss1 * (high_pass + self.hp_previous) / 2.0 +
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

        var peak_maximum: f64 = 0.0;
        var peak_period: f64 = @floatFromInt(self.resolved.lower_bound);
        for (0..self.bins_len) |bin_index| {
            const power_bin = raw_power[bin_index];
            if (power_bin > peak_maximum) {
                peak_maximum = power_bin;
                peak_period = @floatFromInt(self.resolved.lower_bound + bin_index);
            }
        }

        var next_cycle = peak_period;
        if (next_cycle > self.cycle + max_cycle_change) {
            next_cycle = self.cycle + max_cycle_change;
        }
        if (next_cycle < self.cycle - max_cycle_change) {
            next_cycle = self.cycle - max_cycle_change;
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
        self.history = next_history;
        self.coefficients = next_coefficients;
        self.power = raw_power;
        self.cycle = next_cycle;

        if (self.sample_count >= self.prime_count) {
            self.current_value = next_cycle;
            return next_cycle;
        }

        self.current_value = math.nan(f64);
        return math.nan(f64);
    }

    pub fn update(self: *GriffithsDominantCycle, sample: f64) f64 {
        return self.tryUpdate(sample) catch @panic("GriffithsDominantCycle.update failed");
    }

    pub const updateSample = update;

    pub fn updateScalar(self: *GriffithsDominantCycle, sample: *const Scalar) OutputArray {
        return LineIndicator.wrapScalar(sample.time, self.update(sample.value));
    }

    pub fn updateBar(self: *GriffithsDominantCycle, sample: *const Bar) OutputArray {
        return LineIndicator.wrapScalar(sample.time, self.update(self.line.extractBar(sample)));
    }

    pub fn updateQuote(self: *GriffithsDominantCycle, sample: *const Quote) OutputArray {
        return LineIndicator.wrapScalar(sample.time, self.update(self.line.extractQuote(sample)));
    }

    pub fn updateTrade(self: *GriffithsDominantCycle, sample: *const Trade) OutputArray {
        return LineIndicator.wrapScalar(sample.time, self.update(self.line.extractTrade(sample)));
    }

    pub fn isPrimed(self: *const GriffithsDominantCycle) bool {
        return self.sample_count >= self.prime_count;
    }

    pub fn getMetadata(self: *const GriffithsDominantCycle, out: *Metadata) void {
        const mnemonic_slice = self.mnemonicText();
        const description_slice = self.descriptionText();
        const texts = [_]build_metadata_mod.OutputText{
            .{ .mnemonic = mnemonic_slice, .description = description_slice },
        };
        build_metadata_mod.buildMetadata(
            out,
            .griffiths_dominant_cycle,
            mnemonic_slice,
            description_slice,
            &texts,
        );
    }

    pub fn indicator(self: *GriffithsDominantCycle) indicator_mod.Indicator {
        return .{
            .ptr = @ptrCast(self),
            .vtable = &vtable,
        };
    }

    const vtable = indicator_mod.Indicator.GenVTable(GriffithsDominantCycle);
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

fn expectStateEqual(actual: DominantCycleState, expected: DominantCycleState) !void {
    try testing.expectEqual(expected.accepted_samples, actual.accepted_samples);
    try testing.expectEqual(expected.high_pass, actual.high_pass);
    try testing.expectEqual(expected.filtered, actual.filtered);
    try testing.expectEqual(expected.peak, actual.peak);
    try testing.expectEqual(expected.signal, actual.signal);
    try testing.expectEqual(expected.fitted_value, actual.fitted_value);
    try testing.expectEqual(expected.cycle, actual.cycle);
    try testing.expectEqualSlices(f64, expected.coefficients(), actual.coefficients());
    try testing.expectEqualSlices(f64, expected.power(), actual.power());
}

test "GriffithsDominantCycle matches all 8 reference fixtures" {
    const Case = struct {
        params: GriffithsDominantCycleParams,
        expected: [252]f64,
    };
    const cases = [_]Case{
        .{ .params = .{ .lower_bound = 10, .upper_bound = 40, .length = 40 }, .expected = testdata.expectedLB10_UB40_L40_DC() },
        .{ .params = .{ .lower_bound = 10, .upper_bound = 40, .length = 54 }, .expected = testdata.expectedLB10_UB40_L54_DC() },
        .{ .params = .{ .lower_bound = 18, .upper_bound = 40, .length = 40 }, .expected = testdata.expectedLB18_UB40_L40_DC() },
        .{ .params = .{ .lower_bound = 18, .upper_bound = 40, .length = 80 }, .expected = testdata.expectedLB18_UB40_L80_DC() },
        .{ .params = .{ .lower_bound = 12, .upper_bound = 24, .length = 24 }, .expected = testdata.expectedLB12_UB24_L24_DC() },
        .{ .params = .{ .lower_bound = 9, .upper_bound = 18, .length = 18 }, .expected = testdata.expectedLB9_UB18_L18_DC() },
        .{ .params = .{ .lower_bound = 9, .upper_bound = 99, .length = 99 }, .expected = testdata.expectedLB9_UB99_L99_DC() },
        .{ .params = .{ .lower_bound = 24, .upper_bound = 60, .length = 60 }, .expected = testdata.expectedLB24_UB60_L60_DC() },
    };

    const closes = testdata.testInput();
    for (cases) |test_case| {
        var instance = try GriffithsDominantCycle.init(testing.allocator, test_case.params);
        defer instance.deinit();

        const tap_count: usize = @intCast(test_case.params.length);
        const prime_count: usize = @max(@as(usize, 4), tap_count);
        var previous_cycle: f64 = 0.0;

        for (closes, 0..) |close_price, bar_index| {
            const actual = instance.update(close_price);
            try testing.expectEqual(bar_index + 1 >= prime_count, instance.isPrimed());
            try expectCloseOrNan(actual, test_case.expected[bar_index]);
            try expectCloseOrNan(instance.value(), test_case.expected[bar_index]);

            const current_state = instance.state();
            try testing.expect(@abs(current_state.cycle - previous_cycle) <= max_cycle_change + 1e-15);
            previous_cycle = current_state.cycle;
            try testing.expectEqual(@as(f64, 0.0), current_state.coefficients()[0]);
            try testing.expectEqual(@as(f64, 0.0), current_state.coefficients()[tap_count]);
        }
    }
}

test "GriffithsDominantCycle mnemonics, metadata, and descriptor" {
    var buffer: [64]u8 = undefined;
    try testing.expectEqualStrings("gdc(18, 40, 40)", try mnemonic(&buffer, defaultParams()));
    try testing.expectEqualStrings(
        "gdc(12, 24, 24, hl/2)",
        try mnemonic(&buffer, .{
            .lower_bound = 12,
            .upper_bound = 24,
            .length = 24,
            .bar_component = .median,
        }),
    );

    var instance = try GriffithsDominantCycle.initDefault(testing.allocator);
    defer instance.deinit();
    var md: Metadata = undefined;
    instance.getMetadata(&md);
    try testing.expectEqual(Identifier.griffiths_dominant_cycle, md.identifier);
    try testing.expectEqualStrings("gdc(18, 40, 40)", md.mnemonic);
    try testing.expectEqualStrings("Griffiths dominant cycle gdc(18, 40, 40)", md.description);
    try testing.expectEqual(@as(usize, 1), md.outputs_len);
    try testing.expectEqual(@as(u8, @intFromEnum(GriffithsDominantCycleOutput.value)), md.outputs_buf[0].kind);
    try testing.expectEqual(shape_mod.Shape.scalar, md.outputs_buf[0].shape);

    const desc = descriptor_mod.descriptorOf(.griffiths_dominant_cycle) orelse return error.TestUnexpectedResult;
    try testing.expectEqualStrings("John Ehlers", desc.family);
    try testing.expectEqual(@as(usize, 1), desc.outputs.len);
}

test "GriffithsDominantCycle entity routing" {
    const closes = testdata.testInput();
    const opens = testdata.testOpen();
    const highs = testdata.testHigh();
    const lows = testdata.testLow();

    var scalar_ind = try GriffithsDominantCycle.initDefault(testing.allocator);
    defer scalar_ind.deinit();
    var bar_ind = try GriffithsDominantCycle.initDefault(testing.allocator);
    defer bar_ind.deinit();
    var quote_ind = try GriffithsDominantCycle.initDefault(testing.allocator);
    defer quote_ind.deinit();
    var trade_ind = try GriffithsDominantCycle.initDefault(testing.allocator);
    defer trade_ind.deinit();
    var median_ind = try GriffithsDominantCycle.init(testing.allocator, .{
        .lower_bound = 18,
        .upper_bound = 40,
        .length = 40,
        .bar_component = .median,
    });
    defer median_ind.deinit();
    var median_direct = try GriffithsDominantCycle.initDefault(testing.allocator);
    defer median_direct.deinit();

    for (0..60) |bar_index| {
        const stamp: i64 = @intCast(1_700_000_000 + bar_index * 86_400);
        const close_price = closes[bar_index];
        const scalar_sample = Scalar{ .time = stamp, .value = close_price };
        const bar_sample = Bar{
            .time = stamp,
            .open = opens[bar_index],
            .high = highs[bar_index],
            .low = lows[bar_index],
            .close = close_price,
            .volume = 100.0,
        };
        const quote_sample = Quote{
            .time = stamp,
            .bid_price = close_price - 0.5,
            .ask_price = close_price + 0.5,
            .bid_size = 10.0,
            .ask_size = 10.0,
        };
        const trade_sample = Trade{
            .time = stamp,
            .price = close_price,
            .volume = 50.0,
        };

        const scalar_out = scalar_ind.updateScalar(&scalar_sample).values[0].scalar;
        const bar_out = bar_ind.updateBar(&bar_sample).values[0].scalar;
        const quote_out = quote_ind.updateQuote(&quote_sample).values[0].scalar;
        const trade_out = trade_ind.updateTrade(&trade_sample).values[0].scalar;

        try testing.expectEqual(stamp, scalar_out.time);
        try expectCloseOrNan(scalar_out.value, bar_out.value);
        try expectCloseOrNan(scalar_out.value, quote_out.value);
        try expectCloseOrNan(scalar_out.value, trade_out.value);

        const median_out = median_ind.updateBar(&bar_sample).values[0].scalar;
        const expected_median = median_direct.update((highs[bar_index] + lows[bar_index]) / 2.0);
        try expectCloseOrNan(median_out.value, expected_median);
    }
}

test "GriffithsDominantCycle priming, bounds, NaN, Inf/overflow atomicity, and reset" {
    var short_ind = try GriffithsDominantCycle.init(testing.allocator, .{
        .lower_bound = 18,
        .upper_bound = 40,
        .length = 2,
    });
    defer short_ind.deinit();
    try testing.expectEqual(@as(usize, 3), short_ind.warmupBars());

    for (1..15) |step| {
        const output_value = short_ind.update(100.0);
        const expected_internal: f64 = @floatFromInt(@min(2 * step, @as(usize, 18)));
        const current_state = short_ind.state();
        try testing.expectEqual(@as(f64, 0.0), current_state.signal);
        try testing.expectEqual(expected_internal, current_state.cycle);
        if (step < 4) {
            try testing.expect(math.isNan(output_value));
        } else {
            try testing.expectEqual(expected_internal, output_value);
        }
    }

    var boundary_ind = try GriffithsDominantCycle.init(testing.allocator, .{
        .lower_bound = 9,
        .upper_bound = 200,
        .length = 200,
    });
    defer boundary_ind.deinit();
    for (0..210) |step| {
        const synthetic = 100.0 + @sin(two_pi * @as(f64, @floatFromInt(step)) / 30.0);
        const output_value = boundary_ind.update(synthetic);
        if (step + 1 < 200) {
            try testing.expect(math.isNan(output_value));
        } else {
            try testing.expect(math.isFinite(output_value));
        }
    }

    const closes = testdata.testInput();
    var subject = try GriffithsDominantCycle.initDefault(testing.allocator);
    defer subject.deinit();
    var clean = try GriffithsDominantCycle.initDefault(testing.allocator);
    defer clean.deinit();

    for (closes[0..60]) |close_price| {
        const before = subject.state();
        try testing.expect(math.isNan(subject.update(math.nan(f64))));
        try expectStateEqual(subject.state(), before);
        try expectCloseOrNan(subject.update(close_price), clean.update(close_price));
    }

    const saved_state = subject.state();
    try testing.expectError(error.InvalidSample, subject.tryUpdate(math.inf(f64)));
    try expectStateEqual(subject.state(), saved_state);
    try testing.expectError(error.InvalidSample, subject.tryUpdate(-math.inf(f64)));
    try expectStateEqual(subject.state(), saved_state);

    var overflow_ind = try GriffithsDominantCycle.initDefault(testing.allocator);
    defer overflow_ind.deinit();
    _ = overflow_ind.update(0.0);
    _ = overflow_ind.update(0.0);
    _ = overflow_ind.update(-1e308);
    const overflow_before = overflow_ind.state();
    try testing.expectError(error.NumericOverflow, overflow_ind.tryUpdate(1e308));
    try expectStateEqual(overflow_ind.state(), overflow_before);

    subject.reset();
    var fresh = try GriffithsDominantCycle.initDefault(testing.allocator);
    defer fresh.deinit();
    try expectStateEqual(subject.state(), fresh.state());
    for (closes[0..50]) |close_price| {
        try expectCloseOrNan(subject.update(close_price), fresh.update(close_price));
    }

    try testing.expectError(error.InvalidLowerBound, GriffithsDominantCycle.init(testing.allocator, .{ .lower_bound = 2 }));
    try testing.expectError(error.InvalidBoundOrder, GriffithsDominantCycle.init(testing.allocator, .{ .lower_bound = 40, .upper_bound = 40 }));
    try testing.expectError(error.InvalidUpperBound, GriffithsDominantCycle.init(testing.allocator, .{ .upper_bound = 201 }));
    try testing.expectError(error.InvalidLength, GriffithsDominantCycle.init(testing.allocator, .{ .length = 1 }));
    try testing.expectError(error.InvalidLength, GriffithsDominantCycle.init(testing.allocator, .{ .length = 201 }));
}
