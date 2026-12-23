//! Ehlers' TradeStation Swami Aroon binary heatmap.

const std = @import("std");

const entities = @import("entities");
const buildMetadata = @import("../../core/build_metadata.zig").buildMetadata;
const indicator_mod = @import("../../core/indicator.zig");
const Metadata = @import("../../core/metadata.zig").Metadata;
const Heatmap = @import("../../core/outputs/heatmap.zig").Heatmap;

const Bar = entities.Bar;
const Quote = entities.Quote;
const Scalar = entities.Scalar;
const Trade = entities.Trade;
const Indicator = indicator_mod.Indicator;
const OutputArray = indicator_mod.OutputArray;
const math = std.math;

const min_period = 4;
const max_period = 60;

/// The inclusive display range of Ehlers' Swami Aroon (SWAARO).
pub const SwamiAroonParams = struct {
    /// First displayed period, at least four.
    min_period: usize = 8,
    /// Last displayed period, between min_period and 60.
    max_period: usize = 48,
};

/// Returns the TradeStation display defaults.
pub fn defaultParams() SwamiAroonParams {
    return .{};
}

/// Describes the Swami Aroon output.
pub const SwamiAroonOutput = enum(u8) {
    /// The binary Aroon heatmap column.
    value = 1,
};

pub const Error = error{ InvalidParameters, InvalidSample, InvalidHlc, MnemonicTooLong };

/// Formats the configured SWAARO mnemonic.
pub fn mnemonic(storage: []u8, params: SwamiAroonParams) Error![]const u8 {
    return std.fmt.bufPrint(storage, "swaaro({d}, {d})", .{
        params.min_period, params.max_period,
    }) catch error.MnemonicTooLong;
}

/// Streams the TradeStation Aroon trend direction over a range of periods.
pub const SwamiAroon = struct {
    params: SwamiAroonParams,
    high_history: [max_period + 1]f64 = @splat(0),
    low_history: [max_period + 1]f64 = @splat(0),
    count: usize = 0,
    high_age: usize = 0,
    low_age: usize = 0,
    mnemonic_storage: [64]u8 = undefined,
    mnemonic_len: usize = 0,
    description_storage: [128]u8 = undefined,
    description_len: usize = 0,

    /// Creates SWAARO with the supplied parameters.
    pub fn init(params: SwamiAroonParams) Error!SwamiAroon {
        if (params.min_period < min_period or params.max_period < params.min_period or
            params.max_period > max_period) return error.InvalidParameters;

        var self = SwamiAroon{ .params = params };
        const text = try mnemonic(&self.mnemonic_storage, params);
        self.mnemonic_len = text.len;
        const description = std.fmt.bufPrint(&self.description_storage, "Swami Aroon (SWAARO) {s}", .{text}) catch
            return error.MnemonicTooLong;
        self.description_len = description.len;
        return self;
    }

    /// Returns a copy of the display configuration.
    pub fn parameters(self: *const SwamiAroon) SwamiAroonParams {
        return self.params;
    }

    /// Returns the number of accepted samples preceding the first column.
    pub fn warmupBars(_: *const SwamiAroon) usize {
        return max_period;
    }

    /// Returns the number of accepted samples since reset.
    pub fn samplesSeen(self: *const SwamiAroon) usize {
        return self.count;
    }

    /// Reports whether the full calculation bank has enough history.
    pub fn isPrimed(self: *const SwamiAroon) bool {
        return self.count > max_period;
    }

    /// Clears the history and both retained extrema ages.
    pub fn reset(self: *SwamiAroon) void {
        @memset(&self.high_history, 0);
        @memset(&self.low_history, 0);
        self.count = 0;
        self.high_age = 0;
        self.low_age = 0;
    }

    /// Describes the Aroon heatmap output.
    pub fn getMetadata(self: *const SwamiAroon, out: *Metadata) void {
        const text = self.mnemonic_storage[0..self.mnemonic_len];
        const description = self.description_storage[0..self.description_len];
        buildMetadata(out, .swami_aroon, text, description, &.{.{ .mnemonic = text, .description = description }});
    }

    /// Consumes a scalar price as the close, high, and low.
    pub fn tryUpdate(self: *SwamiAroon, sample: f64, time: i64) Error!Heatmap {
        return self.tryUpdateHlc(sample, sample, sample, time);
    }

    /// Consumes one observation and returns its Aroon heatmap column.
    pub fn tryUpdateHlc(self: *SwamiAroon, close: f64, high: f64, low: f64, time: i64) Error!Heatmap {
        if (math.isInf(close) or math.isInf(high) or math.isInf(low)) return error.InvalidSample;

        const minimum = self.params.min_period;
        const maximum = self.params.max_period;
        const first: f64 = @floatFromInt(minimum);
        const last: f64 = @floatFromInt(maximum);
        if (math.isNan(close) or math.isNan(high) or math.isNan(low)) {
            return Heatmap.empty(time, first, last, 1);
        }
        if (close < low or close > high) return error.InvalidHlc;

        std.mem.copyBackwards(f64, self.high_history[1..], self.high_history[0..max_period]);
        std.mem.copyBackwards(f64, self.low_history[1..], self.low_history[0..max_period]);
        self.high_history[0] = high;
        self.low_history[0] = low;
        self.count += 1;
        if (!self.isPrimed()) return Heatmap.empty(time, first, last, 1);

        var values: [max_period - min_period + 1]f64 = undefined;
        for (min_period..max_period + 1) |period| {
            // The thresholds restart at the close. The TradeStation ages persist
            // between periods and bars, including periods outside the display range.
            var highest = close;
            var lowest = close;
            for (0..period + 1) |lag| {
                const high_value = self.high_history[lag];
                const low_value = self.low_history[lag];
                if (high_value > highest) {
                    highest = high_value;
                    self.high_age = lag;
                }
                if (low_value < lowest) {
                    lowest = low_value;
                    self.low_age = lag;
                }
            }
            if (minimum <= period and period <= maximum) {
                values[period - minimum] = if (self.high_age > self.low_age) 0 else 1;
            }
        }

        const display_values = values[0 .. maximum - minimum + 1];
        var value_min = display_values[0];
        var value_max = value_min;
        for (display_values[1..]) |value| {
            value_min = @min(value_min, value);
            value_max = @max(value_max, value);
        }
        return Heatmap.new(time, first, last, 1, value_min, value_max, display_values);
    }

    /// Consumes a scalar price and panics on invalid input.
    pub fn update(self: *SwamiAroon, sample: f64, time: i64) Heatmap {
        return self.updateHlc(sample, sample, sample, time);
    }

    /// Consumes one observation and panics on invalid input.
    pub fn updateHlc(self: *SwamiAroon, close: f64, high: f64, low: f64, time: i64) Heatmap {
        return self.tryUpdateHlc(close, high, low, time) catch |err| @panic(@errorName(err));
    }

    fn wrapColumn(column: Heatmap) OutputArray {
        var output = OutputArray{};
        output.append(.{ .heatmap = column });
        return output;
    }

    pub fn updateScalar(self: *SwamiAroon, sample: *const Scalar) OutputArray {
        return wrapColumn(self.update(sample.value, sample.time));
    }

    pub fn updateBar(self: *SwamiAroon, sample: *const Bar) OutputArray {
        return wrapColumn(self.updateHlc(sample.close, sample.high, sample.low, sample.time));
    }

    pub fn updateQuote(self: *SwamiAroon, sample: *const Quote) OutputArray {
        return wrapColumn(self.update(sample.mid(), sample.time));
    }

    pub fn updateTrade(self: *SwamiAroon, sample: *const Trade) OutputArray {
        return wrapColumn(self.update(sample.price, sample.time));
    }

    const vtable = Indicator.GenVTable(SwamiAroon);

    pub fn indicator(self: *SwamiAroon) Indicator {
        return .{ .ptr = @ptrCast(self), .vtable = &vtable };
    }
};

const testing = std.testing;
const fixture = @import("testdata.zig");

fn expectFixture(
    comptime width: usize,
    params: SwamiAroonParams,
    rows: *const [252][width]f64,
    minimums: [252]f64,
    maximums: [252]f64,
) !void {
    var instance = try SwamiAroon.init(params);
    const highs = fixture.testHigh();
    const lows = fixture.testLow();
    const opens = fixture.testOpen();
    try testing.expectEqual(60, instance.warmupBars());
    try testing.expectEqual(params.max_period - params.min_period + 1, width);
    for (fixture.testInput(), 0..) |close, index| {
        errdefer std.debug.print("SWAARO periods {d}..{d}, bar {d}\n", .{ params.min_period, params.max_period, index });
        const stamp: i64 = @intCast(index);
        const bar = Bar{
            .time = stamp,
            .open = opens[index],
            .high = highs[index],
            .low = lows[index],
            .close = close,
            .volume = 0,
        };
        const output = instance.indicator().updateBar(&bar);
        try testing.expectEqual(1, output.len);
        const column = output.values[0].heatmap;
        try testing.expectEqual(stamp, column.time);
        try testing.expectEqual(@as(f64, @floatFromInt(params.min_period)), column.parameter_first);
        try testing.expectEqual(@as(f64, @floatFromInt(params.max_period)), column.parameter_last);
        try testing.expectEqual(1.0, column.parameter_resolution);
        try testing.expectEqual(index >= 60, instance.isPrimed());
        if (index < 60) {
            try testing.expect(column.isEmpty());
            try testing.expect(math.isNan(column.value_min) and math.isNan(column.value_max));
            try testing.expect(math.isNan(minimums[index]) and math.isNan(maximums[index]));
            for (rows[index]) |value| try testing.expect(math.isNan(value));
        } else {
            try testing.expectEqualSlices(f64, &rows[index], column.valuesSlice());
            try testing.expectEqual(minimums[index], column.value_min);
            try testing.expectEqual(maximums[index], column.value_max);
        }
    }
    try testing.expectEqual(252, instance.samplesSeen());
}

test "SWAARO streams all eight reference heatmaps with their bounds" {
    try expectFixture(41, .{ .min_period = 8, .max_period = 48 }, &fixture.expectedP08_P148_HEATMAP(), fixture.expectedP08_P148_MIN(), fixture.expectedP08_P148_MAX());
    try expectFixture(37, .{ .min_period = 12, .max_period = 48 }, &fixture.expectedP012_P148_HEATMAP(), fixture.expectedP012_P148_MIN(), fixture.expectedP012_P148_MAX());
    try expectFixture(57, .{ .min_period = 4, .max_period = 60 }, &fixture.expectedP04_P160_HEATMAP(), fixture.expectedP04_P160_MIN(), fixture.expectedP04_P160_MAX());
    try expectFixture(17, .{ .min_period = 8, .max_period = 24 }, &fixture.expectedP08_P124_HEATMAP(), fixture.expectedP08_P124_MIN(), fixture.expectedP08_P124_MAX());
    try expectFixture(25, .{ .min_period = 24, .max_period = 48 }, &fixture.expectedP024_P148_HEATMAP(), fixture.expectedP024_P148_MIN(), fixture.expectedP024_P148_MAX());
    try expectFixture(1, .{ .min_period = 4, .max_period = 4 }, &fixture.expectedP04_P14_HEATMAP(), fixture.expectedP04_P14_MIN(), fixture.expectedP04_P14_MAX());
    try expectFixture(1, .{ .min_period = 60, .max_period = 60 }, &fixture.expectedP060_P160_HEATMAP(), fixture.expectedP060_P160_MIN(), fixture.expectedP060_P160_MAX());
    try expectFixture(21, .{ .min_period = 12, .max_period = 32 }, &fixture.expectedP012_P132_HEATMAP(), fixture.expectedP012_P132_MIN(), fixture.expectedP012_P132_MAX());
}

test "SWAARO retains extrema ages, skips NaN, rejects invalid input, and resets" {
    var instance = try SwamiAroon.init(.{ .min_period = 4, .max_period = 4 });
    const time = 123;
    for (0..2) |_| {
        try testing.expect(!instance.isPrimed());
        try testing.expectEqual(0, instance.samplesSeen());
        try testing.expect(instance.update(math.nan(f64), time).isEmpty());
        for (0..56) |index| {
            try testing.expect(instance.update(@floatFromInt(index), time).isEmpty());
        }
        for ([_]f64{ 100, 70, 90, 60 }) |value| {
            try testing.expect(instance.update(value, time).isEmpty());
        }
        const first = instance.update(65, time);
        try testing.expectEqualSlices(f64, &.{0}, first.valuesSlice());

        const missing = instance.updateHlc(0, math.nan(f64), -1, time);
        try testing.expect(missing.isEmpty());
        try testing.expectEqual(time, missing.time);
        try testing.expectError(error.InvalidSample, instance.tryUpdate(math.inf(f64), time));
        try testing.expectError(error.InvalidSample, instance.tryUpdateHlc(math.nan(f64), math.inf(f64), 0, time));
        try testing.expectError(error.InvalidHlc, instance.tryUpdateHlc(2, 1, 0, time));
        try testing.expect(instance.isPrimed());
        try testing.expectEqual(61, instance.samplesSeen());

        var second = instance.update(-1, time);
        try testing.expectEqualSlices(f64, &.{1}, second.valuesSlice());
        try testing.expectEqualSlices(f64, &.{0}, first.valuesSlice());
        second.values[0] = -1;
        try testing.expectEqualSlices(f64, &.{0}, first.valuesSlice());
        instance.reset();
    }
}

test "SWAARO exposes heatmap metadata and routes timestamped entity updates" {
    const defaults = try SwamiAroon.init(defaultParams());
    var meta: Metadata = undefined;
    defaults.getMetadata(&meta);
    try testing.expectEqual(.swami_aroon, meta.identifier);
    try testing.expectEqualStrings("swaaro(8, 48)", meta.mnemonic);
    try testing.expectEqualStrings("Swami Aroon (SWAARO) swaaro(8, 48)", meta.description);
    try testing.expectEqual(1, meta.outputs_len);
    try testing.expectEqualStrings(meta.mnemonic, meta.outputs_buf[0].mnemonic);
    try testing.expectEqual(.heatmap, meta.outputs_buf[0].shape);
    try testing.expectEqual(@backingInt(SwamiAroonOutput.value), meta.outputs_buf[0].kind);

    const params = SwamiAroonParams{ .min_period = 4, .max_period = 60 };
    var instance = try SwamiAroon.init(params);
    var control = try SwamiAroon.init(params);
    const time = 123;
    for (0..60) |_| {
        _ = instance.update(3, time);
        _ = control.update(3, time);
    }
    const scalar = Scalar{ .time = time, .value = 3 };
    const bar = Bar{ .time = time, .open = math.nan(f64), .high = 8, .low = -1, .close = 0, .volume = math.nan(f64) };
    const quote = Quote{ .time = time, .bid_price = 2, .ask_price = 6, .bid_size = 1, .ask_size = 10 };
    const trade = Trade{ .time = time, .price = 3, .volume = 100 };
    const updates = [_]struct { column: Heatmap, close: f64, high: f64, low: f64 }{
        .{ .column = instance.updateScalar(&scalar).values[0].heatmap, .close = 3, .high = 3, .low = 3 },
        .{ .column = instance.updateBar(&bar).values[0].heatmap, .close = 0, .high = 8, .low = -1 },
        .{ .column = instance.updateQuote(&quote).values[0].heatmap, .close = 4, .high = 4, .low = 4 },
        .{ .column = instance.updateTrade(&trade).values[0].heatmap, .close = 3, .high = 3, .low = 3 },
    };
    for (updates) |test_case| {
        const expected = control.updateHlc(test_case.close, test_case.high, test_case.low, time);
        try testing.expectEqual(time, test_case.column.time);
        try testing.expectEqualSlices(f64, expected.valuesSlice(), test_case.column.valuesSlice());
    }
}
