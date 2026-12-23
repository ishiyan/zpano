//! Ehlers' TradeStation Swami CCI, with one smoothed CCI per period.

const std = @import("std");
const math = std.math;

const entities = @import("entities");
const Bar = entities.Bar;
const Quote = entities.Quote;
const Scalar = entities.Scalar;
const Trade = entities.Trade;
const buildMetadata = @import("../../core/build_metadata.zig").buildMetadata;
const indicator_mod = @import("../../core/indicator.zig");
const Metadata = @import("../../core/metadata.zig").Metadata;
const output_metadata = @import("../../core/output_metadata.zig");
const heatmap_mod = @import("../../core/outputs/heatmap.zig");
const Heatmap = heatmap_mod.Heatmap;
const OutputArray = indicator_mod.OutputArray;

/// Configuration for Ehlers' Swami Commodity Channel Index (SWACCI).
pub const SwamiCommodityChannelIndexParams = struct {
    /// Shortest CCI period, at least two.
    min_period: usize = 12,
    /// Longest CCI period, at least min_period. The range may hold at most 256 bins.
    max_period: usize = 48,
    /// EMA weight, greater than zero and at most one.
    alpha: f64 = 0.33,
};

/// Returns the TradeStation defaults.
pub fn defaultParams() SwamiCommodityChannelIndexParams {
    return .{};
}

/// Output kind for Ehlers' Swami Commodity Channel Index.
pub const SwamiCommodityChannelIndexOutput = enum(u8) {
    /// The normalized CCI heatmap column.
    value = 1,
};

pub const Error = error{
    InvalidParameters,
    PeriodRangeTooWide,
    InvalidSample,
    InvalidHlc,
    ArithmeticOverflow,
    ArithmeticUnderflow,
    MnemonicTooLong,
    OutOfMemory,
};

/// Formats the configured SWACCI mnemonic.
pub fn mnemonic(storage: []u8, params: SwamiCommodityChannelIndexParams) Error![]const u8 {
    var alpha_storage: [32]u8 = undefined;
    const alpha = (if (params.alpha < 1e-6)
        std.fmt.bufPrint(&alpha_storage, "{e}", .{params.alpha})
    else
        std.fmt.bufPrint(&alpha_storage, "{d}", .{params.alpha})) catch return error.MnemonicTooLong;
    return std.fmt.bufPrint(storage, "swacci({d}, {d}, {s})", .{
        params.min_period, params.max_period, alpha,
    }) catch error.MnemonicTooLong;
}

/// Plots normalized, smoothed CCI values over a range of periods.
pub const SwamiCommodityChannelIndex = struct {
    allocator: std.mem.Allocator,
    params: SwamiCommodityChannelIndexParams,
    complement: f64,
    history: []f64,
    colors: []f64,
    next_colors: []f64,
    count: usize = 0,
    mnemonic_storage: [output_metadata.max_mnemonic_len]u8 = undefined,
    mnemonic_len: usize = 0,
    description_storage: [output_metadata.max_description_len]u8 = undefined,
    description_len: usize = 0,

    /// Creates SWACCI with the supplied parameters.
    pub fn init(allocator: std.mem.Allocator, params: SwamiCommodityChannelIndexParams) Error!SwamiCommodityChannelIndex {
        if (params.min_period < 2 or params.max_period < params.min_period or
            !(params.alpha > 0.0 and params.alpha <= 1.0)) return error.InvalidParameters;
        const width = params.max_period - params.min_period + 1;
        if (width > heatmap_mod.max_heatmap_values) return error.PeriodRangeTooWide;

        const history = try allocator.alloc(f64, params.max_period);
        errdefer allocator.free(history);
        const colors = try allocator.alloc(f64, width);
        errdefer allocator.free(colors);
        const next_colors = try allocator.alloc(f64, width);
        errdefer allocator.free(next_colors);
        @memset(history, 0.0);
        @memset(colors, 0.0);
        @memset(next_colors, 0.0);

        var self = SwamiCommodityChannelIndex{
            .allocator = allocator,
            .params = params,
            .complement = if (params.alpha == 0.33) 0.67 else 1.0 - params.alpha,
            .history = history,
            .colors = colors,
            .next_colors = next_colors,
        };
        const text = try mnemonic(&self.mnemonic_storage, params);
        self.mnemonic_len = text.len;
        const description = std.fmt.bufPrint(&self.description_storage, "Swami Commodity Channel Index (SWACCI) {s}", .{text}) catch
            return error.MnemonicTooLong;
        self.description_len = description.len;
        return self;
    }

    /// Releases all owned buffers.
    pub fn deinit(self: *SwamiCommodityChannelIndex) void {
        self.allocator.free(self.next_colors);
        self.allocator.free(self.colors);
        self.allocator.free(self.history);
    }

    pub fn parameters(self: *const SwamiCommodityChannelIndex) SwamiCommodityChannelIndexParams {
        return self.params;
    }

    pub fn warmupBars(self: *const SwamiCommodityChannelIndex) usize {
        return self.params.max_period - 1;
    }

    pub fn samplesSeen(self: *const SwamiCommodityChannelIndex) usize {
        return self.count;
    }

    pub fn isPrimed(self: *const SwamiCommodityChannelIndex) bool {
        return self.count >= self.params.max_period;
    }

    /// Restores the initial history and zero-seeded EMA states.
    pub fn reset(self: *SwamiCommodityChannelIndex) void {
        self.count = 0;
        @memset(self.history, 0.0);
        @memset(self.colors, 0.0);
        @memset(self.next_colors, 0.0);
    }

    /// Consumes a scalar price and reports invalid input or arithmetic.
    pub fn tryUpdate(self: *SwamiCommodityChannelIndex, sample: f64, time: i64) Error!Heatmap {
        @setFloatMode(.strict);
        const minimum = self.params.min_period;
        const maximum = self.params.max_period;
        const first: f64 = @floatFromInt(minimum);
        const last: f64 = @floatFromInt(maximum);
        if (math.isNan(sample)) return Heatmap.empty(time, first, last, 1.0);
        if (!math.isFinite(sample)) return error.InvalidSample;

        const available = @min(self.count + 1, maximum);
        // Stage the EMA states with the new price as the first sample of every window.
        for (minimum..@max(minimum, available + 1)) |period| {
            const window = self.history[0 .. period - 1];
            const period_float: f64 = @floatFromInt(period);
            var total = sample;
            for (window) |price| total += price;
            const average = total / period_float;
            const distance = sample - average;
            var deviation = @abs(distance);
            for (window) |price| deviation += @abs(price - average);
            deviation /= period_float;
            if (!math.isFinite(deviation)) return error.ArithmeticOverflow;
            const denominator = 0.015 * deviation;
            if (denominator == 0.0 and deviation != 0.0) return error.ArithmeticUnderflow;
            const cci = if (deviation != 0.0) distance / denominator else 0.0;
            const target = (cci / 100.0 + 1.0) / 2.0;
            const index = period - minimum;
            const color = self.params.alpha * target + self.complement * self.colors[index];
            if (!math.isFinite(color)) return error.ArithmeticOverflow;
            self.next_colors[index] = math.clamp(color, 0.0, 1.0);
        }

        std.mem.copyBackwards(f64, self.history[1..available], self.history[0 .. available - 1]);
        self.history[0] = sample;
        std.mem.swap([]f64, &self.colors, &self.next_colors);
        self.count += 1;

        if (!self.isPrimed()) return Heatmap.empty(time, first, last, 1.0);
        var value_min = self.colors[0];
        var value_max = value_min;
        for (self.colors[1..]) |value| {
            value_min = @min(value_min, value);
            value_max = @max(value_max, value);
        }
        return Heatmap.new(time, first, last, 1.0, value_min, value_max, self.colors);
    }

    /// Consumes a high, low, and close using their typical price.
    pub fn tryUpdateHlc(self: *SwamiCommodityChannelIndex, close: f64, high: f64, low: f64, time: i64) Error!Heatmap {
        @setFloatMode(.strict);
        if (math.isInf(close) or math.isInf(high) or math.isInf(low)) return error.InvalidSample;
        if (math.isNan(close) or math.isNan(high) or math.isNan(low)) {
            return self.tryUpdate(math.nan(f64), time);
        }
        if (close < low or close > high) return error.InvalidHlc;
        return self.tryUpdate((high + low + close) / 3.0, time);
    }

    /// Consumes a scalar price, panicking on invalid input or arithmetic.
    pub fn update(self: *SwamiCommodityChannelIndex, sample: f64, time: i64) Heatmap {
        return self.tryUpdate(sample, time) catch |err| @panic(@errorName(err));
    }

    /// Consumes a high, low, and close, panicking on invalid input or arithmetic.
    pub fn updateHlc(self: *SwamiCommodityChannelIndex, close: f64, high: f64, low: f64, time: i64) Heatmap {
        return self.tryUpdateHlc(close, high, low, time) catch |err| @panic(@errorName(err));
    }

    pub fn getMetadata(self: *const SwamiCommodityChannelIndex, out: *Metadata) void {
        const text = self.mnemonic_storage[0..self.mnemonic_len];
        const description = self.description_storage[0..self.description_len];
        buildMetadata(out, .swami_commodity_channel_index, text, description, &.{.{ .mnemonic = text, .description = description }});
    }

    fn wrapColumn(column: Heatmap) OutputArray {
        var output = OutputArray{};
        output.append(.{ .heatmap = column });
        return output;
    }

    pub fn updateScalar(self: *SwamiCommodityChannelIndex, sample: *const Scalar) OutputArray {
        return wrapColumn(self.update(sample.value, sample.time));
    }

    pub fn updateBar(self: *SwamiCommodityChannelIndex, sample: *const Bar) OutputArray {
        return wrapColumn(self.updateHlc(sample.close, sample.high, sample.low, sample.time));
    }

    pub fn updateQuote(self: *SwamiCommodityChannelIndex, sample: *const Quote) OutputArray {
        return wrapColumn(self.update(sample.mid(), sample.time));
    }

    pub fn updateTrade(self: *SwamiCommodityChannelIndex, sample: *const Trade) OutputArray {
        return wrapColumn(self.update(sample.price, sample.time));
    }

    pub fn indicator(self: *SwamiCommodityChannelIndex) indicator_mod.Indicator {
        return .{ .ptr = @ptrCast(self), .vtable = &vtable };
    }

    const vtable = indicator_mod.Indicator.GenVTable(SwamiCommodityChannelIndex);
};

const testing = std.testing;
const fixture = @import("testdata.zig");

fn expectFixture(
    comptime width: usize,
    params: SwamiCommodityChannelIndexParams,
    values: *const [252][width]f64,
    minima: [252]f64,
    maxima: [252]f64,
) !void {
    var instance = try SwamiCommodityChannelIndex.init(testing.allocator, params);
    defer instance.deinit();
    const high = fixture.testHigh();
    const low = fixture.testLow();
    const open = fixture.testOpen();
    const stamp = 123;
    try testing.expectEqual(params.max_period - 1, instance.warmupBars());
    for (fixture.testInput(), 0..) |close, index| {
        errdefer std.debug.print("SWACCI periods {d}..{d}, alpha {d}, bar {d}\n", .{
            params.min_period, params.max_period, params.alpha, index,
        });
        const bar = Bar{
            .time = stamp,
            .open = open[index],
            .high = high[index],
            .low = low[index],
            .close = close,
            .volume = 0,
        };
        const output = instance.updateBar(&bar);
        try testing.expectEqual(1, output.len);
        const column = output.values[0].heatmap;
        try testing.expectEqual(stamp, column.time);
        try testing.expectEqual(@as(f64, @floatFromInt(params.min_period)), column.parameter_first);
        try testing.expectEqual(@as(f64, @floatFromInt(params.max_period)), column.parameter_last);
        try testing.expectEqual(1.0, column.parameter_resolution);
        try testing.expectEqual(params.max_period - params.min_period + 1, width);
        try testing.expectEqual(index >= params.max_period - 1, instance.isPrimed());

        if (index < params.max_period - 1) {
            try testing.expect(column.isEmpty());
            try testing.expect(math.isNan(column.value_min) and math.isNan(column.value_max));
            try testing.expect(math.isNan(minima[index]) and math.isNan(maxima[index]));
            for (values[index]) |target| try testing.expect(math.isNan(target));
        } else {
            try testing.expectEqual(width, column.values_len);
            var value_min = math.inf(f64);
            var value_max = -math.inf(f64);
            for (values[index], column.valuesSlice()) |expected, actual| {
                try testing.expectApproxEqAbs(expected, actual, 1e-13);
                value_min = @min(value_min, actual);
                value_max = @max(value_max, actual);
            }
            try testing.expectApproxEqAbs(minima[index], column.value_min, 1e-13);
            try testing.expectApproxEqAbs(maxima[index], column.value_max, 1e-13);
            try testing.expectEqual(value_min, column.value_min);
            try testing.expectEqual(value_max, column.value_max);
        }
    }
    try testing.expectEqual(252, instance.samplesSeen());
}

test "SWACCI streams all eight reference heatmaps with their bounds" {
    try expectFixture(37, .{ .min_period = 12, .max_period = 48, .alpha = 0.33 }, &fixture.expectedP012_P148_A0_33_HEATMAP(), fixture.expectedP012_P148_A0_33_MIN(), fixture.expectedP012_P148_A0_33_MAX());
    try expectFixture(47, .{ .min_period = 2, .max_period = 48, .alpha = 0.33 }, &fixture.expectedP02_P148_A0_33_HEATMAP(), fixture.expectedP02_P148_A0_33_MIN(), fixture.expectedP02_P148_A0_33_MAX());
    try expectFixture(13, .{ .min_period = 12, .max_period = 24, .alpha = 0.33 }, &fixture.expectedP012_P124_A0_33_HEATMAP(), fixture.expectedP012_P124_A0_33_MIN(), fixture.expectedP012_P124_A0_33_MAX());
    try expectFixture(1, .{ .min_period = 48, .max_period = 48, .alpha = 0.33 }, &fixture.expectedP048_P148_A0_33_HEATMAP(), fixture.expectedP048_P148_A0_33_MIN(), fixture.expectedP048_P148_A0_33_MAX());
    try expectFixture(37, .{ .min_period = 12, .max_period = 48, .alpha = 0.1 }, &fixture.expectedP012_P148_A0_1_HEATMAP(), fixture.expectedP012_P148_A0_1_MIN(), fixture.expectedP012_P148_A0_1_MAX());
    try expectFixture(37, .{ .min_period = 12, .max_period = 48, .alpha = 0.5 }, &fixture.expectedP012_P148_A0_5_HEATMAP(), fixture.expectedP012_P148_A0_5_MIN(), fixture.expectedP012_P148_A0_5_MAX());
    try expectFixture(37, .{ .min_period = 12, .max_period = 48, .alpha = 1.0 }, &fixture.expectedP012_P148_A1_HEATMAP(), fixture.expectedP012_P148_A1_MIN(), fixture.expectedP012_P148_A1_MAX());
    try expectFixture(241, .{ .min_period = 12, .max_period = 252, .alpha = 0.33 }, &fixture.expectedP012_P1252_A0_33_HEATMAP(), fixture.expectedP012_P1252_A0_33_MIN(), fixture.expectedP012_P1252_A0_33_MAX());
}

test "SWACCI primes each bin, skips or rejects input, and resets" {
    var instance = try SwamiCommodityChannelIndex.init(testing.allocator, .{ .min_period = 2, .max_period = 4, .alpha = 0.5 });
    defer instance.deinit();
    for (0..2) |_| {
        for (0..3) |_| try testing.expect(instance.update(-10, 1).isEmpty());
        var first = instance.update(-10, 1);
        try testing.expectEqualSlices(f64, &.{ 0.4375, 0.375, 0.25 }, first.valuesSlice());

        try testing.expect(instance.updateHlc(0, math.nan(f64), -1, 2).isEmpty());
        try testing.expectError(error.InvalidHlc, instance.tryUpdateHlc(2, 1, -1, 2));
        try testing.expectError(error.InvalidSample, instance.tryUpdate(math.inf(f64), 2));
        try testing.expectError(error.InvalidSample, instance.tryUpdateHlc(1e308, 1e308, 1e308, 2));
        try testing.expect(instance.isPrimed());
        try testing.expectEqual(4, instance.samplesSeen());
        const next = instance.update(-10, 3);
        try testing.expectEqualSlices(f64, &.{ 0.46875, 0.4375, 0.375 }, next.valuesSlice());
        try testing.expectEqualSlices(f64, &.{ 0.4375, 0.375, 0.25 }, first.valuesSlice());

        first.values[0] = -1;
        const last = instance.update(-10, 4);
        try testing.expectEqualSlices(f64, &.{ 0.484375, 0.46875, 0.4375 }, last.valuesSlice());
        instance.reset();
        try testing.expect(!instance.isPrimed());
        try testing.expectEqual(0, instance.samplesSeen());
    }
}

test "SWACCI rejects overflow without advancing the price window" {
    const params = SwamiCommodityChannelIndexParams{ .min_period = 2, .max_period = 2 };
    var instance = try SwamiCommodityChannelIndex.init(testing.allocator, params);
    defer instance.deinit();
    var control = try SwamiCommodityChannelIndex.init(testing.allocator, params);
    defer control.deinit();
    _ = instance.update(1e308, 0);
    _ = control.update(1e308, 0);
    try testing.expectError(error.ArithmeticOverflow, instance.tryUpdate(1e308, 0));
    try testing.expectEqual(1, instance.samplesSeen());
    const actual = instance.update(0, 0);
    const expected = control.update(0, 0);
    try testing.expectEqualSlices(f64, expected.valuesSlice(), actual.valuesSlice());
}

test "SWACCI clips the smoothed color after the EMA" {
    var instance = try SwamiCommodityChannelIndex.init(testing.allocator, .{ .min_period = 12, .max_period = 12 });
    defer instance.deinit();
    for (0..30) |_| _ = instance.update(10, 0);
    const column = instance.update(100, 0);
    try testing.expectEqualSlices(f64, &.{1.0}, column.valuesSlice());
}

test "SWACCI uses the shared heatmap capacity as its bin limit" {
    const limit = heatmap_mod.max_heatmap_values;
    var full = try SwamiCommodityChannelIndex.init(testing.allocator, .{ .min_period = 2, .max_period = limit + 1 });
    defer full.deinit();
    for (0..limit) |_| try testing.expect(full.update(10, 0).isEmpty());
    const column = full.update(10, 0);
    try testing.expectEqual(limit, column.values_len);
    try testing.expectError(error.PeriodRangeTooWide, SwamiCommodityChannelIndex.init(testing.allocator, .{ .min_period = 2, .max_period = limit + 2 }));
    var single = try SwamiCommodityChannelIndex.init(testing.allocator, .{ .min_period = 300, .max_period = 300, .alpha = 1e-300 });
    defer single.deinit();
    try testing.expectEqual(299, single.warmupBars());
}

test "SWACCI exposes heatmap metadata and routes entity updates with their timestamps" {
    var defaults = try SwamiCommodityChannelIndex.init(testing.allocator, defaultParams());
    defer defaults.deinit();
    var meta: Metadata = undefined;
    defaults.getMetadata(&meta);
    try testing.expectEqual(.swami_commodity_channel_index, meta.identifier);
    try testing.expectEqualStrings("swacci(12, 48, 0.33)", meta.mnemonic);
    try testing.expectEqual(1, meta.outputs_len);
    try testing.expectEqualStrings(meta.mnemonic, meta.outputs_buf[0].mnemonic);
    try testing.expectEqual(.heatmap, meta.outputs_buf[0].shape);
    try testing.expectEqual(@backingInt(SwamiCommodityChannelIndexOutput.value), meta.outputs_buf[0].kind);

    const params = SwamiCommodityChannelIndexParams{ .min_period = 2, .max_period = 2 };
    var instance = try SwamiCommodityChannelIndex.init(testing.allocator, params);
    defer instance.deinit();
    var control = try SwamiCommodityChannelIndex.init(testing.allocator, params);
    defer control.deinit();
    const time = 123;
    const scalar = Scalar{ .time = time, .value = 2 };
    const bar = Bar{ .time = time, .open = math.nan(f64), .high = 5, .low = -1, .close = 0, .volume = math.nan(f64) };
    const quote = Quote{ .time = time, .bid_price = 2, .ask_price = 6, .bid_size = 1, .ask_size = 10 };
    const trade = Trade{ .time = time, .price = 3, .volume = 100 };
    const updates = [_]struct { column: Heatmap, sample: f64 }{
        .{ .column = instance.updateScalar(&scalar).values[0].heatmap, .sample = 2 },
        .{ .column = instance.updateBar(&bar).values[0].heatmap, .sample = 4.0 / 3.0 },
        .{ .column = instance.updateQuote(&quote).values[0].heatmap, .sample = 4 },
        .{ .column = instance.updateTrade(&trade).values[0].heatmap, .sample = 3 },
    };
    for (updates) |test_case| {
        const target = control.update(test_case.sample, time);
        try testing.expectEqual(time, test_case.column.time);
        try testing.expectEqualSlices(f64, target.valuesSlice(), test_case.column.valuesSlice());
    }
}
