const std = @import("std");
const math = std.math;
const entities = @import("entities");
const Bar = entities.Bar;
const Quote = entities.Quote;
const Trade = entities.Trade;
const Scalar = entities.Scalar;
const indicator_mod = @import("../../core/indicator.zig");
const metadata_mod = @import("../../core/metadata.zig");
const build_metadata_mod = @import("../../core/build_metadata.zig");
const OutputArray = indicator_mod.OutputArray;
const Metadata = metadata_mod.Metadata;

/// Configuration of Ehlers' FM Demodulator (FMD).
pub const FmDemodulatorParams = struct {
    /// Positive integer smoother critical period, default 30.
    period: usize = 30,
    /// Fixed input contract: close_open (default) or close_difference.
    input_mode: []const u8 = "close_open",
};

pub const Params = FmDemodulatorParams;
pub const FmDemodulatorOutput = enum(u8) { value = 1 };
pub const Error = error{ InvalidPeriod, InvalidInputMode, InvalidSample, NumericOverflow, MnemonicTooLong };

/// Returns the article's thirty-bar smoother and paired-input defaults.
pub fn defaultParams() FmDemodulatorParams {
    return .{};
}

/// Builds the mnemonic into caller-owned storage.
pub fn mnemonic(buffer: []u8, params: FmDemodulatorParams) Error![]const u8 {
    const mode = if (std.mem.eql(u8, params.input_mode, "close_difference")) ",close_difference" else "";
    return std.fmt.bufPrint(buffer, "fmd({d}{s})", .{ params.period, mode }) catch error.MnemonicTooLong;
}

/// FM Demodulator (FMD), John F. Ehlers, TASC May 2021.
/// Hard-limits Close-Open with gain 10, then applies a two-pole recurrence.
/// The first two raw derivatives seed output history; limited derivatives seed
/// separate input history. Work and storage are O(1), with no rounded state.
pub const FmDemodulator = struct {
    period: usize,
    close_difference: bool,
    c1: f64,
    c2: f64,
    c3: f64,
    bars: usize = 0,
    count: usize = 0,
    previous_close: ?f64 = null,
    limited1: f64 = 0.0,
    output1: f64 = 0.0,
    output2: f64 = 0.0,
    current_value: f64 = math.nan(f64),
    mnemonic_buf: [64]u8 = undefined,
    mnemonic_len: usize = 0,
    description_buf: [128]u8 = undefined,
    description_len: usize = 0,

    const Self = @This();

    /// Constructs FMD without heap allocation.
    pub fn init(params: FmDemodulatorParams) Error!Self {
        if (params.period < 1) return error.InvalidPeriod;
        const close_difference = if (std.mem.eql(u8, params.input_mode, "close_open")) false else if (std.mem.eql(u8, params.input_mode, "close_difference")) true else return error.InvalidInputMode;
        const angle = @sqrt(@as(f64, 2.0)) * math.pi / @as(f64, @floatFromInt(params.period));
        const a1 = @exp(-angle);
        const c2 = 2.0 * a1 * @cos(angle);
        const c3 = -a1 * a1;
        const c1 = 1.0 - c2 - c3;
        if (!(a1 > 0.0 and a1 < 1.0) or !math.isFinite(c1) or c1 <= 0.0) return error.InvalidPeriod;
        var self = Self{ .period = params.period, .close_difference = close_difference, .c1 = c1, .c2 = c2, .c3 = c3 };
        const text = try mnemonic(&self.mnemonic_buf, params);
        self.mnemonic_len = text.len;
        self.description_len = (std.fmt.bufPrint(&self.description_buf, "FM Demodulator (FMD) {s}", .{text}) catch return error.MnemonicTooLong).len;
        return self;
    }

    /// Clears all observations while retaining configuration and coefficients.
    pub fn reset(self: *Self) void {
        self.bars = 0;
        self.count = 0;
        self.previous_close = null;
        self.limited1 = 0.0;
        self.output1 = 0.0;
        self.output2 = 0.0;
        self.current_value = math.nan(f64);
    }

    pub fn getPeriod(self: *const Self) usize {
        return self.period;
    }
    pub fn inputMode(self: *const Self) []const u8 {
        return if (self.close_difference) "close_difference" else "close_open";
    }
    pub fn warmupBars(self: *const Self) usize {
        return @intFromBool(self.close_difference);
    }
    pub fn samplesSeen(self: *const Self) usize {
        return self.bars;
    }
    pub fn value(self: *const Self) f64 {
        return self.current_value;
    }
    pub fn isPrimed(self: *const Self) bool {
        return self.count > 0;
    }

    /// Form metadata slices from owned buffers at their final address.
    /// No self-referential slices are retained across stack/heap moves.
    pub fn getMetadata(self: *const Self, out: *Metadata) void {
        const text = self.mnemonic_buf[0..self.mnemonic_len];
        const description = self.description_buf[0..self.description_len];
        build_metadata_mod.buildMetadata(out, .fm_demodulator, text, description, &.{.{ .mnemonic = text, .description = description }});
    }

    /// Accepts close/open, or close/null in close_difference mode.
    /// Invalid inputs and arithmetic overflow leave committed state unchanged.
    pub fn tryUpdate(self: *Self, close: f64, open_value: ?f64) Error!f64 {
        if (!math.isFinite(close)) return error.InvalidSample;
        var reference = self.previous_close;
        if (self.close_difference) {
            if (open_value != null) return error.InvalidSample;
        } else {
            const opening = open_value orelse return error.InvalidSample;
            if (!math.isFinite(opening)) return error.InvalidSample;
            reference = opening;
        }
        const previous = reference orelse {
            self.previous_close = close;
            self.bars += 1;
            self.current_value = math.nan(f64);
            return self.current_value;
        };
        const derivative = close - previous;
        if (!math.isFinite(derivative)) return error.NumericOverflow;
        var limited = 10.0 * derivative;
        if (!math.isFinite(limited)) return error.NumericOverflow;
        if (limited > 1.0) limited = 1.0;
        if (limited < -1.0) limited = -1.0;
        const current_bar = self.count + 1;
        var result = derivative;
        if (current_bar >= 3) {
            result = self.c1 * (limited + self.limited1) / 2.0 + self.c2 * self.output1 + self.c3 * self.output2;
            if (!math.isFinite(result)) return error.NumericOverflow;
        }
        self.limited1 = limited;
        self.output2 = self.output1;
        self.output1 = result;
        self.previous_close = close;
        self.count = current_bar;
        self.bars += 1;
        self.current_value = result;
        return result;
    }

    pub fn update(self: *Self, close: f64, open_value: ?f64) f64 {
        return self.tryUpdate(close, open_value) catch @panic("FmDemodulator.update failed");
    }

    fn updateEntity(self: *Self, time: i64, close: f64, open_value: f64) OutputArray {
        const result = self.update(close, if (self.close_difference) null else open_value);
        return OutputArray.fromScalar(.{ .time = time, .value = result });
    }

    pub fn updateBar(self: *Self, sample: *const Bar) OutputArray {
        return self.updateEntity(sample.time, sample.close, sample.open);
    }
    pub fn updateQuote(self: *Self, sample: *const Quote) OutputArray {
        return self.updateEntity(sample.time, if (self.close_difference) sample.mid() else sample.ask_price, sample.bid_price);
    }
    pub fn updateScalar(self: *Self, sample: *const Scalar) OutputArray {
        return self.updateEntity(sample.time, sample.value, sample.value);
    }
    pub fn updateTrade(self: *Self, sample: *const Trade) OutputArray {
        return self.updateEntity(sample.time, sample.price, sample.price);
    }
    pub fn indicator(self: *Self) indicator_mod.Indicator {
        return .{ .ptr = @ptrCast(self), .vtable = &vtable };
    }
    const vtable = indicator_mod.Indicator.GenVTable(Self);
};

const testing = std.testing;
const testdata = @import("testdata.zig");

fn checkValue(actual: f64, expected: f64) !void {
    if (math.isNan(expected)) {
        try testing.expect(math.isNan(actual));
    } else {
        try testing.expect(math.isFinite(actual));
        try testing.expectApproxEqAbs(expected, actual, 1e-13);
    }
}

test "fm demodulator all reference cases and replay" {
    const closes = testdata.testInput();
    const opens = testdata.testOpen();
    const highs = testdata.testHigh();
    const lows = testdata.testLow();
    const Case = struct { period: usize, expected: [252]f64 };
    const cases = [_]Case{
        .{ .period = 30, .expected = testdata.expectedP30() },
        .{ .period = 1, .expected = testdata.expectedP1() },
        .{ .period = 2, .expected = testdata.expectedP2() },
        .{ .period = 3, .expected = testdata.expectedP3() },
        .{ .period = 5, .expected = testdata.expectedP5() },
        .{ .period = 8, .expected = testdata.expectedP8() },
        .{ .period = 10, .expected = testdata.expectedP10() },
        .{ .period = 14, .expected = testdata.expectedP14() },
        .{ .period = 20, .expected = testdata.expectedP20() },
        .{ .period = 48, .expected = testdata.expectedP48() },
        .{ .period = 60, .expected = testdata.expectedP60() },
        .{ .period = 100, .expected = testdata.expectedP100() },
        .{ .period = 126, .expected = testdata.expectedP126() },
        .{ .period = 252, .expected = testdata.expectedP252() },
    };
    for (cases) |case| {
        var detector = try FmDemodulator.init(.{ .period = case.period });
        try testing.expectEqual(@as(usize, 0), detector.warmupBars());
        try testing.expect(!detector.isPrimed());
        for (0..2) |replay| {
            for (closes, 0..) |close, i| {
                const actual = if (replay == 0) try detector.tryUpdate(close, opens[i]) else blk: {
                    const bar = Bar{ .time = @intCast(i), .open = opens[i], .high = highs[i], .low = lows[i], .close = close, .volume = 1.0 };
                    const output = detector.updateBar(&bar);
                    try testing.expectEqual(@as(usize, 1), output.len);
                    try testing.expectEqual(bar.time, output.values[0].scalar.time);
                    break :blk output.values[0].scalar.value;
                };
                checkValue(actual, case.expected[i]) catch |err| {
                    std.debug.print("period={d}, bar={d}\n", .{ case.period, i });
                    return err;
                };
                try testing.expect(detector.isPrimed());
                try testing.expectEqual(i + 1, detector.samplesSeen());
                try testing.expectEqual(actual, detector.value());
            }
            detector.reset();
            try testing.expect(!detector.isPrimed() and math.isNan(detector.value()));
            try testing.expectEqual(@as(usize, 0), detector.samplesSeen());
        }
        var alternate = try FmDemodulator.init(.{ .period = case.period, .input_mode = "close_difference" });
        try checkValue(try alternate.tryUpdate(closes[0], null), math.nan(f64));
        try testing.expect(!alternate.isPrimed());
        try testing.expectEqual(@as(usize, 1), alternate.warmupBars());
        for (1..252) |i| {
            try testing.expectEqual(try detector.tryUpdate(closes[i], closes[i - 1]), try alternate.tryUpdate(closes[i], null));
        }
    }
}

test "fm demodulator raw startup limiter and steady state" {
    var detector = try FmDemodulator.init(.{});
    try testing.expectEqual(@as(f64, 10), try detector.tryUpdate(10, 0));
    try testing.expectEqual(@as(f64, -20), try detector.tryUpdate(-20, 0));
    const angle = @sqrt(@as(f64, 2)) * math.pi / 30.0;
    const radius = @exp(-angle);
    const feedback1 = 2.0 * radius * @cos(angle);
    const feedback2 = -radius * radius;
    try checkValue(try detector.tryUpdate(0, 0), (1.0 - feedback1 - feedback2) * (-1.0) / 2.0 + feedback1 * (-20.0) + feedback2 * 10.0);
    const Case = struct { derivative: f64, limited: f64 };
    for ([_]Case{ .{ .derivative = 0.05, .limited = 0.5 }, .{ .derivative = -0.05, .limited = -0.5 }, .{ .derivative = 0.1, .limited = 1 }, .{ .derivative = -0.1, .limited = -1 }, .{ .derivative = 10, .limited = 1 }, .{ .derivative = -10, .limited = -1 }, .{ .derivative = 0, .limited = 0 } }) |case| {
        _ = try detector.tryUpdate(case.derivative, 0);
        try testing.expectEqual(case.limited, detector.limited1);
    }
    var small = try FmDemodulator.init(.{});
    var large = try FmDemodulator.init(.{});
    for (0..2) |_| {
        _ = try small.tryUpdate(0, 0);
        _ = try large.tryUpdate(0, 0);
    }
    for (0..60) |i| {
        const sign: f64 = if (i % 3 == 0) -1.0 else 1.0;
        try testing.expectEqual(try small.tryUpdate(sign * 0.2, 0), try large.tryUpdate(sign * 100.0, 0));
    }
    for ([_]Case{ .{ .derivative = 0, .limited = 0 }, .{ .derivative = 0.05, .limited = 0.5 }, .{ .derivative = 2, .limited = 1 }, .{ .derivative = -2, .limited = -1 } }) |case| {
        var filter = try FmDemodulator.init(.{ .period = 10 });
        var result = math.nan(f64);
        for (0..300) |_| {
            result = try filter.tryUpdate(case.derivative, 0);
        }
        try checkValue(result, case.limited);
    }
}

test "fm demodulator validation and transactional rejection" {
    try testing.expectError(error.InvalidPeriod, FmDemodulator.init(.{ .period = 0 }));
    try testing.expectError(error.InvalidPeriod, FmDemodulator.init(.{ .period = math.maxInt(usize) }));
    try testing.expectError(error.InvalidInputMode, FmDemodulator.init(.{ .input_mode = "bad" }));
    var detector = try FmDemodulator.init(.{});
    var control = try FmDemodulator.init(.{});
    const closes = testdata.testInput();
    const opens = testdata.testOpen();
    for (0..20) |i| {
        _ = try detector.tryUpdate(closes[i], opens[i]);
        _ = try control.tryUpdate(closes[i], opens[i]);
    }
    const before = detector.value();
    const count = detector.samplesSeen();
    try testing.expectError(error.InvalidSample, detector.tryUpdate(math.nan(f64), 1));
    try testing.expectError(error.InvalidSample, detector.tryUpdate(1, math.inf(f64)));
    try testing.expectError(error.InvalidSample, detector.tryUpdate(1, null));
    try testing.expectError(error.NumericOverflow, detector.tryUpdate(1e308, -1e308));
    try testing.expectError(error.NumericOverflow, detector.tryUpdate(1e308, 0));
    try testing.expectEqual(before, detector.value());
    try testing.expectEqual(count, detector.samplesSeen());
    try testing.expectEqual(try control.tryUpdate(closes[20], opens[20]), try detector.tryUpdate(closes[20], opens[20]));
    var alternate = try FmDemodulator.init(.{ .input_mode = "close_difference" });
    try testing.expectError(error.InvalidSample, alternate.tryUpdate(1, 0));
    try testing.expectEqual(@as(usize, 0), alternate.samplesSeen());
    var paired = try FmDemodulator.init(.{});
    _ = try paired.tryUpdate(100, 100);
    _ = try alternate.tryUpdate(100, null);
    try testing.expectEqual(@as(f64, 0), try paired.tryUpdate(150, 150));
    try testing.expectEqual(@as(f64, 50), try alternate.tryUpdate(150, null));
    var overflow = try FmDemodulator.init(.{ .period = 252 });
    _ = try overflow.tryUpdate(-1e307, 0);
    _ = try overflow.tryUpdate(1e307, 0);
    var rejected = false;
    for (0..252) |_| {
        const previous = overflow.value();
        const samples = overflow.samplesSeen();
        _ = overflow.tryUpdate(0, 0) catch {
            try testing.expectEqual(previous, overflow.value());
            try testing.expectEqual(samples, overflow.samplesSeen());
            rejected = true;
            break;
        };
    }
    try testing.expect(rejected);
}

test "fm demodulator metadata entities and factory" {
    const factory = @import("../../factory/factory.zig");
    const shape_mod = @import("../../core/outputs/shape.zig");
    const identifier_mod = @import("../../core/identifier.zig");
    for ([_][]const u8{ "", "{}", "{\"period\":1}", "{\"inputMode\":\"close_difference\"}" }, 0..) |params_json, i| {
        const result = try factory.create(testing.allocator, .fm_demodulator, params_json);
        defer result.deinit(testing.allocator);
        var metadata: Metadata = undefined;
        result.indicator.metadata(&metadata);
        try testing.expectEqual(identifier_mod.Identifier.fm_demodulator, metadata.identifier);
        try testing.expectEqual(@as(usize, 1), metadata.outputs_len);
        try testing.expectEqual(@as(i32, @backingInt(FmDemodulatorOutput.value)), metadata.outputs_buf[0].kind);
        try testing.expectEqual(shape_mod.Shape.scalar, metadata.outputs_buf[0].shape);
        try testing.expectEqualStrings(metadata.mnemonic, metadata.outputs_buf[0].mnemonic);
        if (i < 2) try testing.expectEqualStrings("fmd(30)", metadata.mnemonic);
        if (i == 3) try testing.expectEqualStrings("fmd(30,close_difference)", metadata.mnemonic);
        const bar = Bar{ .time = 1, .open = 10, .high = 12, .low = 10, .close = 12, .volume = 1 };
        const first = result.indicator.updateBar(&bar).values[0].scalar.value;
        const second = result.indicator.updateBar(&bar).values[0].scalar.value;
        try checkValue(first, if (i == 3) math.nan(f64) else 2);
        try checkValue(second, if (i == 3) 0 else 2);
    }
    for ([_][]const u8{ "{\"period\":0}", "{\"period\":1.5}", "{\"period\":true}", "{\"inputMode\":\"bad\"}", "{\"unknown\":1}" }) |params_json| {
        if (factory.create(testing.allocator, .fm_demodulator, params_json)) |result| {
            result.deinit(testing.allocator);
            return error.TestUnexpectedResult;
        } else |_| {}
    }
    const scalar = Scalar{ .time = 1, .value = 10 };
    const trade = Trade{ .time = 1, .price = 10, .volume = 1 };
    const quote = Quote{ .time = 1, .bid_price = 9, .ask_price = 11, .bid_size = 1, .ask_size = 1 };
    for ([_][]const u8{ "close_open", "close_difference" }, 0..) |mode, mode_index| {
        var detector = try FmDemodulator.init(.{ .input_mode = mode });
        try testing.expectEqualStrings(mode, detector.inputMode());
        try testing.expectEqual(@as(usize, 30), detector.getPeriod());
        for (0..3) |route| {
            detector.reset();
            for (0..2) |replay| {
                const output = switch (route) {
                    0 => detector.updateScalar(&scalar),
                    1 => detector.updateTrade(&trade),
                    else => detector.updateQuote(&quote),
                };
                try testing.expectEqual(@as(usize, 1), output.len);
                try testing.expectEqual(@as(i64, 1), output.values[0].scalar.time);
                const expected: f64 = if (mode_index == 1) (if (replay == 0) math.nan(f64) else 0) else (if (route == 2) 2 else 0);
                try checkValue(output.values[0].scalar.value, expected);
            }
        }
    }
}
