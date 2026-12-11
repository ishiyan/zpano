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

/// Configuration of Ehlers' AM Detector (AMD).
pub const AmDetectorParams = struct {
    /// Positive number of differences per maximum, default 4.
    envelope_length: usize = 4,
    /// Positive number of complete envelopes per average, default 8.
    average_length: usize = 8,
    /// Fixed input contract, close_open or close_difference.
    input_mode: []const u8 = "close_open",
};

pub const AmDetectorOutput = enum(u8) { value = 1 };
pub const Error = std.mem.Allocator.Error || error{ InvalidLength, InvalidInputMode, InvalidSample, NumericOverflow, MnemonicTooLong };

/// Returns the article's four-bar envelope and eight-bar average defaults.
pub fn defaultParams() AmDetectorParams {
    return .{};
}

/// Builds the mnemonic into caller-owned storage.
pub fn mnemonic(buffer: []u8, params: AmDetectorParams) Error![]const u8 {
    const mode = if (std.mem.eql(u8, params.input_mode, "close_difference")) ",close_difference" else "";
    return std.fmt.bufPrint(buffer, "amd({d},{d}{s})", .{ params.envelope_length, params.average_length, mode }) catch error.MnemonicTooLong;
}

/// AM Detector (AMD), John F. Ehlers, TASC May 2021.
/// Rectifies Close-Open, takes a complete-window maximum, then averages complete
/// envelopes newest to oldest. Work and storage are O(E+A), without partial
/// windows, fabricated history, or rolling sums.
pub const AmDetector = struct {
    allocator: std.mem.Allocator,
    envelope_length: usize,
    average_length: usize,
    close_difference: bool,
    warmup_bars: usize,
    bars: usize = 0,
    previous_close: ?f64 = null,
    rectified: std.ArrayList(f64) = .empty,
    envelopes: std.ArrayList(f64) = .empty,
    current_value: f64 = math.nan(f64),
    mnemonic_buf: [64]u8 = undefined,
    mnemonic_len: usize = 0,
    description_buf: [128]u8 = undefined,
    description_len: usize = 0,

    const Self = @This();

    pub fn init(allocator: std.mem.Allocator, params: AmDetectorParams) Error!Self {
        if (params.envelope_length < 1 or params.average_length < 1) return error.InvalidLength;
        const close_difference = if (std.mem.eql(u8, params.input_mode, "close_open")) false else if (std.mem.eql(u8, params.input_mode, "close_difference")) true else return error.InvalidInputMode;
        const count = @addWithOverflow(params.envelope_length - 1, params.average_length - 1);
        if (count[1] != 0) return error.InvalidLength;
        const warmup = @addWithOverflow(count[0], @as(usize, @intFromBool(close_difference)));
        if (warmup[1] != 0) return error.InvalidLength;
        var self = Self{ .allocator = allocator, .envelope_length = params.envelope_length, .average_length = params.average_length, .close_difference = close_difference, .warmup_bars = warmup[0] };
        const text = try mnemonic(&self.mnemonic_buf, params);
        self.mnemonic_len = text.len;
        self.description_len = (std.fmt.bufPrint(&self.description_buf, "AM Detector (AMD) {s}", .{text}) catch return error.MnemonicTooLong).len;
        return self;
    }

    pub fn deinit(self: *Self) void {
        self.rectified.deinit(self.allocator);
        self.envelopes.deinit(self.allocator);
    }

    pub fn reset(self: *Self) void {
        self.bars = 0;
        self.previous_close = null;
        self.rectified.clearRetainingCapacity();
        self.envelopes.clearRetainingCapacity();
        self.current_value = math.nan(f64);
    }

    pub fn envelopeLength(self: *const Self) usize {
        return self.envelope_length;
    }
    pub fn averageLength(self: *const Self) usize {
        return self.average_length;
    }
    pub fn inputMode(self: *const Self) []const u8 {
        return if (self.close_difference) "close_difference" else "close_open";
    }
    pub fn warmupBars(self: *const Self) usize {
        return self.warmup_bars;
    }
    pub fn samplesSeen(self: *const Self) usize {
        return self.bars;
    }
    pub fn value(self: *const Self) f64 {
        return self.current_value;
    }
    pub fn isPrimed(self: *const Self) bool {
        return self.bars > self.warmup_bars;
    }

    /// Metadata slices are formed from owned storage at its final address.
    /// No self-referential text slices are retained when this struct is moved.
    pub fn getMetadata(self: *const Self, out: *Metadata) void {
        const text = self.mnemonic_buf[0..self.mnemonic_len];
        const description = self.description_buf[0..self.description_len];
        build_metadata_mod.buildMetadata(out, .am_detector, text, description, &.{.{ .mnemonic = text, .description = description }});
    }

    /// Accepts close/open, or close/null in close_difference mode.
    /// Numeric and allocation failures leave all committed state unchanged.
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
        var rectified: std.ArrayList(f64) = .empty;
        errdefer rectified.deinit(self.allocator);
        try rectified.append(self.allocator, @abs(derivative));
        try rectified.appendSlice(self.allocator, self.rectified.items[0..@min(self.rectified.items.len, self.envelope_length - 1)]);
        var envelopes: std.ArrayList(f64) = .empty;
        errdefer envelopes.deinit(self.allocator);
        var result = math.nan(f64);
        if (rectified.items.len == self.envelope_length) {
            var envelope = rectified.items[0];
            for (rectified.items) |item| {
                if (item > envelope) envelope = item;
            }
            try envelopes.append(self.allocator, envelope);
            try envelopes.appendSlice(self.allocator, self.envelopes.items[0..@min(self.envelopes.items.len, self.average_length - 1)]);
            if (envelopes.items.len == self.average_length) {
                var sum: f64 = 0.0;
                for (envelopes.items) |item| {
                    sum = sum + item;
                    if (!math.isFinite(sum)) return error.NumericOverflow;
                }
                result = sum / @as(f64, @floatFromInt(self.average_length));
            }
        } else {
            try envelopes.appendSlice(self.allocator, self.envelopes.items);
        }
        self.rectified.deinit(self.allocator);
        self.envelopes.deinit(self.allocator);
        self.rectified = rectified;
        self.envelopes = envelopes;
        self.previous_close = close;
        self.bars += 1;
        self.current_value = result;
        return result;
    }

    pub fn update(self: *Self, close: f64, open_value: ?f64) f64 {
        return self.tryUpdate(close, open_value) catch @panic("AmDetector.update failed");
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
        try testing.expect(@abs(actual - expected) <= 1e-13);
    }
}

test "am detector all reference cases and close difference" {
    const closes = testdata.testInput();
    const opens = testdata.testOpen();
    const highs = testdata.testHigh();
    const lows = testdata.testLow();
    const Case = struct { envelope_length: usize, average_length: usize, expected: [252]f64 };
    const cases = [_]Case{
        .{ .envelope_length = 4, .average_length = 8, .expected = testdata.expectedE4_A8() },     .{ .envelope_length = 1, .average_length = 1, .expected = testdata.expectedE1_A1() },
        .{ .envelope_length = 1, .average_length = 8, .expected = testdata.expectedE1_A8() },     .{ .envelope_length = 4, .average_length = 1, .expected = testdata.expectedE4_A1() },
        .{ .envelope_length = 2, .average_length = 4, .expected = testdata.expectedE2_A4() },     .{ .envelope_length = 4, .average_length = 4, .expected = testdata.expectedE4_A4() },
        .{ .envelope_length = 4, .average_length = 16, .expected = testdata.expectedE4_A16() },   .{ .envelope_length = 4, .average_length = 32, .expected = testdata.expectedE4_A32() },
        .{ .envelope_length = 8, .average_length = 8, .expected = testdata.expectedE8_A8() },     .{ .envelope_length = 8, .average_length = 16, .expected = testdata.expectedE8_A16() },
        .{ .envelope_length = 16, .average_length = 8, .expected = testdata.expectedE16_A8() },   .{ .envelope_length = 16, .average_length = 16, .expected = testdata.expectedE16_A16() },
        .{ .envelope_length = 32, .average_length = 32, .expected = testdata.expectedE32_A32() }, .{ .envelope_length = 4, .average_length = 249, .expected = testdata.expectedE4_A249() },
        .{ .envelope_length = 4, .average_length = 250, .expected = testdata.expectedE4_A250() }, .{ .envelope_length = 252, .average_length = 1, .expected = testdata.expectedE252_A1() },
    };
    for (cases) |case| {
        var detector = try AmDetector.init(testing.allocator, .{ .envelope_length = case.envelope_length, .average_length = case.average_length });
        defer detector.deinit();
        for (0..2) |replay| {
            for (closes, 0..) |close, i| {
                const actual = if (replay == 0) try detector.tryUpdate(close, opens[i]) else blk: {
                    const bar = Bar{ .time = @intCast(i), .open = opens[i], .high = highs[i], .low = lows[i], .close = close, .volume = 1.0 };
                    const out = detector.updateBar(&bar);
                    try testing.expectEqual(@as(usize, 1), out.len);
                    try testing.expectEqual(bar.time, out.values[0].scalar.time);
                    break :blk out.values[0].scalar.value;
                };
                try checkValue(actual, case.expected[i]);
                try testing.expectEqual(i >= case.envelope_length + case.average_length - 2, detector.isPrimed());
            }
            detector.reset();
            try testing.expect(!detector.isPrimed() and math.isNan(detector.value()));
        }
        var alternate = try AmDetector.init(testing.allocator, .{ .envelope_length = case.envelope_length, .average_length = case.average_length, .input_mode = "close_difference" });
        defer alternate.deinit();
        try checkValue(try alternate.tryUpdate(closes[0], null), math.nan(f64));
        for (1..252) |i| {
            try checkValue(try alternate.tryUpdate(closes[i], null), try detector.tryUpdate(closes[i], closes[i - 1]));
        }
        try testing.expectEqual(detector.warmupBars() + 1, alternate.warmupBars());
    }
}

test "am detector analytic and transactional rejection" {
    for ([_]f64{ 0, 2, -2 }) |difference| {
        var detector = try AmDetector.init(testing.allocator, .{});
        defer detector.deinit();
        for (0..20) |i| {
            const actual = try detector.tryUpdate(100 + difference, 100);
            if (i >= 10) try testing.expectEqual(@abs(difference), actual);
        }
    }
    var detector = try AmDetector.init(testing.allocator, .{});
    defer detector.deinit();
    var values: [45]f64 = undefined;
    for (&values, 0..) |*item, i| {
        item.* = try detector.tryUpdate(if (i == 20) 8 else 0, 0);
    }
    const wanted = [_]f64{ 1, 2, 3, 4, 4, 4, 4, 4, 3, 2, 1, 0 };
    try testing.expectEqualSlices(f64, &wanted, values[20..32]);
    detector.reset();
    var control = try AmDetector.init(testing.allocator, .{});
    defer control.deinit();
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
    try testing.expectEqual(before, detector.value());
    try testing.expectEqual(count, detector.samplesSeen());
    try testing.expectEqual(try control.tryUpdate(closes[20], opens[20]), try detector.tryUpdate(closes[20], opens[20]));
    var overflow = try AmDetector.init(testing.allocator, .{ .envelope_length = 1, .average_length = 2 });
    defer overflow.deinit();
    _ = try overflow.tryUpdate(1e308, 0);
    try testing.expectError(error.NumericOverflow, overflow.tryUpdate(1e308, 0));
    try testing.expectEqual(@as(usize, 1), overflow.samplesSeen());
    try testing.expectEqual(@as(f64, 5e307), try overflow.tryUpdate(0, 0));
    try testing.expectError(error.InvalidLength, AmDetector.init(testing.allocator, .{ .envelope_length = 0 }));
    try testing.expectError(error.InvalidInputMode, AmDetector.init(testing.allocator, .{ .input_mode = "bad" }));
}

test "am detector metadata and entities after move" {
    var detector = try AmDetector.init(testing.allocator, .{ .envelope_length = 1, .average_length = 1 });
    defer detector.deinit();
    var metadata: Metadata = undefined;
    detector.getMetadata(&metadata);
    try testing.expectEqualStrings("amd(1,1)", metadata.mnemonic);
    try testing.expectEqual(@as(usize, 1), metadata.outputs_len);
    try testing.expectEqual(@as(i32, 1), metadata.outputs_buf[0].kind);
    const scalar = Scalar{ .time = 1, .value = 10 };
    const trade = Trade{ .time = 1, .price = 10, .volume = 1 };
    const quote = Quote{ .time = 1, .bid_price = 9, .ask_price = 11, .bid_size = 1, .ask_size = 1 };
    const outputs = [_]OutputArray{ detector.updateScalar(&scalar), detector.updateTrade(&trade), detector.updateQuote(&quote) };
    for (outputs, [_]f64{ 0, 0, 2 }) |out, want| {
        try testing.expectEqual(@as(i64, 1), out.values[0].scalar.time);
        try testing.expectEqual(want, out.values[0].scalar.value);
    }
    var alternate = try AmDetector.init(testing.allocator, .{ .envelope_length = 1, .average_length = 1, .input_mode = "close_difference" });
    defer alternate.deinit();
    _ = try alternate.tryUpdate(100, null);
    try testing.expectEqual(@as(f64, 50), try alternate.tryUpdate(150, null));
    try testing.expectError(error.InvalidSample, alternate.tryUpdate(1, 0));
}

fn allocationScenario(allocator: std.mem.Allocator) !void {
    var detector = try AmDetector.init(allocator, .{ .envelope_length = 1, .average_length = 2 });
    defer detector.deinit();
    for (0..3) |i| {
        _ = detector.tryUpdate(2, 1) catch |err| {
            try testing.expectEqual(i, detector.samplesSeen());
            return err;
        };
    }
}

test "am detector allocation failures preserve state and release candidates" {
    try testing.checkAllAllocationFailures(testing.allocator, allocationScenario, .{});
}
