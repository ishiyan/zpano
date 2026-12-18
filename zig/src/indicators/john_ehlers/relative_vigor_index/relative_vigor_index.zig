const std = @import("std");
const entities = @import("entities");
const build_metadata = @import("../../core/build_metadata.zig");
const indicator_mod = @import("../../core/indicator.zig");
const Metadata = @import("../../core/metadata.zig").Metadata;

const math = std.math;
const Indicator = indicator_mod.Indicator;
const OutputArray = indicator_mod.OutputArray;
const nan = math.nan(f64);
const description = "Relative Vigor Index (RVI)";
const requires_bar = "Relative Vigor Index requires a completed OHLC bar";

/// Configuration for John Ehlers' Relative Vigor Index (RVI).
pub const RelativeVigorIndexParams = struct {
    /// Number of filtered body and range observations to sum, at least 1.
    length: usize = 10,
    /// The article's four-bar FIR or the book's one-bar lag.
    trigger_mode: []const u8 = "fir",
};

/// Ehlers' defaults from the January 2002 article.
pub fn defaultParams() RelativeVigorIndexParams {
    return .{};
}

/// Identifies the two scalar plots of the Relative Vigor Index.
pub const RelativeVigorIndexOutput = enum(u8) {
    /// Ratio of summed filtered candle bodies to summed filtered ranges.
    value = 1,
    /// The selected FIR or one-bar lag signal of the ratio.
    signal = 2,
};

/// The current RVI and signal, with NaN for unavailable values.
pub const RelativeVigorIndexResult = struct { value: f64, signal: f64 };

const unavailable = RelativeVigorIndexResult{ .value = nan, .signal = nan };
const TriggerMode = enum { fir, lag };

pub const Error = std.mem.Allocator.Error || error{ InvalidLength, InvalidTriggerMode, InvalidSample, MnemonicTooLong };

/// Builds the mnemonic into caller-owned storage.
pub fn mnemonic(buffer: []u8, params: RelativeVigorIndexParams) Error![]const u8 {
    return std.fmt.bufPrint(buffer, "rvi({d}, {s})", .{ params.length, params.trigger_mode }) catch error.MnemonicTooLong;
}

fn fir4(window: *const [4]f64, next_index: usize) f64 {
    const newest = window[(next_index + 3) % 4];
    const previous = window[(next_index + 2) % 4];
    const older = window[(next_index + 1) % 4];
    const oldest = window[next_index];
    return (newest + 2.0 * previous + 2.0 * older + oldest) / 6.0;
}

/// John Ehlers' Relative Vigor Index (RVI), with fixed OHLC inputs.
pub const RelativeVigorIndex = struct {
    allocator: std.mem.Allocator,
    mode: TriggerMode,
    mnemonic_buf: [64]u8 = undefined,
    mnemonic_len: usize = 0,
    signal_mnemonic_buf: [64]u8 = undefined,
    signal_mnemonic_len: usize = 0,

    changes: [4]f64 = @splat(0.0),
    ranges: [4]f64 = @splat(0.0),
    raw_next: usize = 0,
    raw_count: usize = 0,

    filtered_changes: []f64,
    filtered_ranges: []f64,
    filtered_next: usize = 0,
    filtered_count: usize = 0,

    rvi_history: [4]f64 = @splat(0.0),
    rvi_next: usize = 0,
    rvi_count: usize = 0,
    last_value: f64 = 0.0,
    last_signal: f64 = nan,

    const Self = @This();
    const vtable = Indicator.GenVTable(Self);

    /// Constructs an RVI instance with empty streaming history.
    pub fn init(allocator: std.mem.Allocator, params: RelativeVigorIndexParams) Error!Self {
        if (params.length < 1) return error.InvalidLength;
        const mode: TriggerMode = if (std.mem.eql(u8, params.trigger_mode, "fir"))
            .fir
        else if (std.mem.eql(u8, params.trigger_mode, "lag"))
            .lag
        else
            return error.InvalidTriggerMode;

        var self = Self{
            .allocator = allocator,
            .mode = mode,
            .filtered_changes = undefined,
            .filtered_ranges = undefined,
        };
        self.mnemonic_len = (try mnemonic(&self.mnemonic_buf, params)).len;
        const signal_mnemonic = std.fmt.bufPrint(&self.signal_mnemonic_buf, "rvi-signal{s}", .{
            self.mnemonic_buf[3..self.mnemonic_len],
        }) catch return error.MnemonicTooLong;
        self.signal_mnemonic_len = signal_mnemonic.len;
        self.filtered_changes = try allocator.alloc(f64, params.length);
        errdefer allocator.free(self.filtered_changes);
        self.filtered_ranges = try allocator.alloc(f64, params.length);
        return self;
    }

    /// Frees the two filtered observation windows.
    pub fn deinit(self: *Self) void {
        self.allocator.free(self.filtered_changes);
        self.allocator.free(self.filtered_ranges);
    }

    /// Metadata slices are derived from owned buffers after the move.
    pub fn fixSlices(self: *Self) void {
        _ = self;
    }

    pub fn length(self: *const Self) usize {
        return self.filtered_changes.len;
    }

    pub fn triggerMode(self: *const Self) []const u8 {
        return @tagName(self.mode);
    }

    pub fn isPrimed(self: *const Self) bool {
        return self.filtered_count == self.length();
    }

    pub fn isSignalPrimed(self: *const Self) bool {
        return self.rvi_count >= (if (self.mode == .fir) @as(usize, 4) else 2);
    }

    pub fn value(self: *const Self) f64 {
        return if (self.isPrimed()) self.last_value else nan;
    }

    pub fn signal(self: *const Self) f64 {
        return self.last_signal;
    }

    /// Restores startup state and preserves the configuration.
    pub fn reset(self: *Self) void {
        self.changes = @splat(0.0);
        self.ranges = @splat(0.0);
        @memset(self.filtered_changes, 0.0);
        @memset(self.filtered_ranges, 0.0);
        self.rvi_history = @splat(0.0);
        self.raw_next = 0;
        self.raw_count = 0;
        self.filtered_next = 0;
        self.filtered_count = 0;
        self.rvi_next = 0;
        self.rvi_count = 0;
        self.last_value = 0.0;
        self.last_signal = nan;
    }

    pub fn getMetadata(self: *const Self, out: *Metadata) void {
        const text = self.mnemonic_buf[0..self.mnemonic_len];
        build_metadata.buildMetadata(out, .relative_vigor_index, text, description, &.{
            .{ .mnemonic = text, .description = description },
            .{ .mnemonic = self.signal_mnemonic_buf[0..self.signal_mnemonic_len], .description = description ++ " signal" },
        });
    }

    /// Feeds one completed OHLC bar. Invalid or missing data leaves the indicator state intact.
    pub fn tryUpdateOHLC(self: *Self, open_price: f64, high: f64, low: f64, close: f64) Error!RelativeVigorIndexResult {
        if (math.isNan(open_price) or math.isNan(high) or math.isNan(low) or math.isNan(close)) return unavailable;
        if (!math.isFinite(open_price) or !math.isFinite(high) or !math.isFinite(low) or !math.isFinite(close)) return error.InvalidSample;

        self.changes[self.raw_next] = close - open_price;
        self.ranges[self.raw_next] = high - low;
        self.raw_next = (self.raw_next + 1) % 4;
        self.raw_count = @min(self.raw_count + 1, 4);
        if (self.raw_count < 4) return unavailable;

        const window_length = self.length();
        self.filtered_changes[self.filtered_next] = fir4(&self.changes, self.raw_next);
        self.filtered_ranges[self.filtered_next] = fir4(&self.ranges, self.raw_next);
        self.filtered_next = (self.filtered_next + 1) % window_length;
        self.filtered_count = @min(self.filtered_count + 1, window_length);
        if (!self.isPrimed()) return unavailable;

        // Recompute the two sums newest first to match the published calculation.
        var numerator: f64 = 0.0;
        var denominator: f64 = 0.0;
        var index = self.filtered_next;
        for (0..window_length) |_| {
            if (index == 0) index = window_length;
            index -= 1;
            numerator += self.filtered_changes[index];
            denominator += self.filtered_ranges[index];
        }

        const previous = if (self.rvi_count > 0) self.last_value else nan;
        if (denominator != 0.0) self.last_value = numerator / denominator;

        self.rvi_history[self.rvi_next] = self.last_value;
        self.rvi_next = (self.rvi_next + 1) % 4;
        self.rvi_count = @min(self.rvi_count + 1, 4);
        if (self.mode == .lag) {
            self.last_signal = previous;
        } else if (self.isSignalPrimed()) {
            self.last_signal = fir4(&self.rvi_history, self.rvi_next);
        }

        return .{ .value = self.last_value, .signal = self.last_signal };
    }

    /// Feeds one completed OHLC bar, panicking if a non-NaN bar contains infinity.
    pub fn updateOHLC(self: *Self, open_price: f64, high: f64, low: f64, close: f64) RelativeVigorIndexResult {
        return self.tryUpdateOHLC(open_price, high, low, close) catch @panic("OHLC fields must be finite or NaN");
    }

    /// Feeds a bar and returns the value and signal with its timestamp.
    pub fn updateBar(self: *Self, sample: *const entities.Bar) OutputArray {
        const result = self.updateOHLC(sample.open, sample.high, sample.low, sample.close);
        var outputs = OutputArray{};
        outputs.append(.{ .scalar = .{ .time = sample.time, .value = result.value } });
        outputs.append(.{ .scalar = .{ .time = sample.time, .value = result.signal } });
        return outputs;
    }

    pub fn updateScalar(_: *Self, _: *const entities.Scalar) OutputArray {
        @panic(requires_bar);
    }

    pub fn updateQuote(_: *Self, _: *const entities.Quote) OutputArray {
        @panic(requires_bar);
    }

    pub fn updateTrade(_: *Self, _: *const entities.Trade) OutputArray {
        @panic(requires_bar);
    }

    pub fn indicator(self: *Self) Indicator {
        return .{ .ptr = self, .vtable = &vtable };
    }
};

const testing = std.testing;
const data = @import("testdata.zig");

fn expectNumber(expected: f64, actual: f64) !void {
    if (math.isNan(expected)) {
        try testing.expect(math.isNan(actual));
    } else {
        try testing.expectApproxEqAbs(expected, actual, 1e-14);
    }
}

test "relative vigor index matches the OHLC reference matrix" {
    const Fixture = *const fn () [252]f64;
    const cases = [_]struct { length: usize, mode: []const u8, value: Fixture, signal: Fixture }{
        .{ .length = 1, .mode = "fir", .value = data.expectedL1_M0_RVI, .signal = data.expectedL1_M0_SIG },
        .{ .length = 1, .mode = "lag", .value = data.expectedL1_M1_RVI, .signal = data.expectedL1_M1_SIG },
        .{ .length = 2, .mode = "fir", .value = data.expectedL2_M0_RVI, .signal = data.expectedL2_M0_SIG },
        .{ .length = 2, .mode = "lag", .value = data.expectedL2_M1_RVI, .signal = data.expectedL2_M1_SIG },
        .{ .length = 3, .mode = "fir", .value = data.expectedL3_M0_RVI, .signal = data.expectedL3_M0_SIG },
        .{ .length = 3, .mode = "lag", .value = data.expectedL3_M1_RVI, .signal = data.expectedL3_M1_SIG },
        .{ .length = 5, .mode = "fir", .value = data.expectedL5_M0_RVI, .signal = data.expectedL5_M0_SIG },
        .{ .length = 5, .mode = "lag", .value = data.expectedL5_M1_RVI, .signal = data.expectedL5_M1_SIG },
        .{ .length = 8, .mode = "fir", .value = data.expectedL8_M0_RVI, .signal = data.expectedL8_M0_SIG },
        .{ .length = 8, .mode = "lag", .value = data.expectedL8_M1_RVI, .signal = data.expectedL8_M1_SIG },
        .{ .length = 9, .mode = "fir", .value = data.expectedL9_M0_RVI, .signal = data.expectedL9_M0_SIG },
        .{ .length = 9, .mode = "lag", .value = data.expectedL9_M1_RVI, .signal = data.expectedL9_M1_SIG },
        .{ .length = 10, .mode = "fir", .value = data.expectedL10_M0_RVI, .signal = data.expectedL10_M0_SIG },
        .{ .length = 10, .mode = "lag", .value = data.expectedL10_M1_RVI, .signal = data.expectedL10_M1_SIG },
        .{ .length = 14, .mode = "fir", .value = data.expectedL14_M0_RVI, .signal = data.expectedL14_M0_SIG },
        .{ .length = 14, .mode = "lag", .value = data.expectedL14_M1_RVI, .signal = data.expectedL14_M1_SIG },
        .{ .length = 20, .mode = "fir", .value = data.expectedL20_M0_RVI, .signal = data.expectedL20_M0_SIG },
        .{ .length = 20, .mode = "lag", .value = data.expectedL20_M1_RVI, .signal = data.expectedL20_M1_SIG },
        .{ .length = 64, .mode = "fir", .value = data.expectedL64_M0_RVI, .signal = data.expectedL64_M0_SIG },
        .{ .length = 64, .mode = "lag", .value = data.expectedL64_M1_RVI, .signal = data.expectedL64_M1_SIG },
        .{ .length = 246, .mode = "fir", .value = data.expectedL246_M0_RVI, .signal = data.expectedL246_M0_SIG },
        .{ .length = 246, .mode = "lag", .value = data.expectedL246_M1_RVI, .signal = data.expectedL246_M1_SIG },
        .{ .length = 248, .mode = "fir", .value = data.expectedL248_M0_RVI, .signal = data.expectedL248_M0_SIG },
        .{ .length = 248, .mode = "lag", .value = data.expectedL248_M1_RVI, .signal = data.expectedL248_M1_SIG },
        .{ .length = 249, .mode = "fir", .value = data.expectedL249_M0_RVI, .signal = data.expectedL249_M0_SIG },
        .{ .length = 249, .mode = "lag", .value = data.expectedL249_M1_RVI, .signal = data.expectedL249_M1_SIG },
        .{ .length = 252, .mode = "fir", .value = data.expectedL252_M0_RVI, .signal = data.expectedL252_M0_SIG },
        .{ .length = 252, .mode = "lag", .value = data.expectedL252_M1_RVI, .signal = data.expectedL252_M1_SIG },
    };
    const opens = data.testOpen();
    const highs = data.testHigh();
    const lows = data.testLow();
    const closes = data.testInput();
    for (cases) |case| {
        var subject = try RelativeVigorIndex.init(testing.allocator, .{ .length = case.length, .trigger_mode = case.mode });
        defer subject.deinit();
        const values = case.value();
        const signals = case.signal();
        for (opens, highs, lows, closes, values, signals, 0..) |open_price, high, low, close, value, signal, i| {
            const time: i64 = @intCast(i);
            const bar = entities.Bar{ .time = time, .open = open_price, .high = high, .low = low, .close = close, .volume = 0.0 };
            const output = subject.updateBar(&bar);
            try testing.expectEqual(@as(usize, 2), output.len);
            try testing.expectEqual(time, output.values[0].scalar.time);
            try testing.expectEqual(time, output.values[1].scalar.time);
            errdefer std.debug.print("length {d}, mode {s}, bar {d}\n", .{ case.length, case.mode, i });
            try expectNumber(value, output.values[0].scalar.value);
            try expectNumber(signal, output.values[1].scalar.value);
            try testing.expectEqual(!math.isNan(value), subject.isPrimed());
            try testing.expectEqual(!math.isNan(signal), subject.isSignalPrimed());
        }
    }
}

test "relative vigor index skips invalid bars, holds through zero range, and resets" {
    for ([_][]const u8{ "fir", "lag" }, [_]usize{ 6, 4 }) |mode, first_signal| {
        var subject = try RelativeVigorIndex.init(testing.allocator, .{ .length = 1, .trigger_mode = mode });
        defer subject.deinit();
        for (0..3) |_| {
            try expectNumber(nan, subject.updateOHLC(0, 2, 0, 1).value);
        }
        for (0..4) |i| {
            var prices = [4]f64{ 0, 2, 0, 1 };
            prices[i] = nan;
            const skipped = try subject.tryUpdateOHLC(prices[0], prices[1], prices[2], prices[3]);
            try expectNumber(nan, skipped.value);
            try expectNumber(nan, skipped.signal);
            prices[i] = math.inf(f64);
            try testing.expectError(error.InvalidSample, subject.tryUpdateOHLC(prices[0], prices[1], prices[2], prices[3]));
        }
        try testing.expect(!subject.isPrimed());
        const first = subject.updateOHLC(0, 2, 0, 1);
        try expectNumber(0.5, first.value);
        try expectNumber(nan, first.signal);
        for (0..4) |_| {
            _ = subject.updateOHLC(2, 2, 2, 2);
        }
        try testing.expectEqual(@as(f64, 0.5), subject.value());
        try testing.expectEqual(@as(f64, 0.5), subject.signal());

        subject.reset();
        try testing.expect(!subject.isPrimed());
        try testing.expect(!subject.isSignalPrimed());
        try expectNumber(nan, subject.value());
        try expectNumber(nan, subject.signal());
        for (0..7) |i| {
            const result = subject.updateOHLC(2, 2, 2, 2);
            try expectNumber(if (i >= 3) 0.0 else nan, result.value);
            try expectNumber(if (i >= first_signal) 0.0 else nan, result.signal);
        }
    }
}

test "relative vigor index uses an exact nonzero range guard" {
    const cases = [_]struct { high: f64, low: f64, close: f64, expected: f64 }{
        .{ .high = 0, .low = 1, .close = 1, .expected = -1 },
        .{ .high = 1e-309, .low = 0, .close = 1e-309, .expected = 1 },
    };
    for (cases) |case| {
        var subject = try RelativeVigorIndex.init(testing.allocator, .{ .length = 1 });
        defer subject.deinit();
        for (0..4) |_| {
            _ = subject.updateOHLC(0, case.high, case.low, case.close);
        }
        try testing.expectEqual(case.expected, subject.value());
    }
}
