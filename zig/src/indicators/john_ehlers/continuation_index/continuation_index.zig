const std = @import("std");
const entities = @import("entities");
const buildMetadata = @import("../../core/build_metadata.zig").buildMetadata;
const componentTripleMnemonic = @import("../../core/component_triple_mnemonic.zig").componentTripleMnemonic;
const indicator_mod = @import("../../core/indicator.zig");
const LineIndicator = @import("../../core/line_indicator.zig").LineIndicator;
const Metadata = @import("../../core/metadata.zig").Metadata;

const math = std.math;
const Bar = entities.Bar;
const Quote = entities.Quote;
const Scalar = entities.Scalar;
const Trade = entities.Trade;
const bar_component = entities.bar_component;
const quote_component = entities.quote_component;
const trade_component = entities.trade_component;
const OutputArray = indicator_mod.OutputArray;

const passthrough_count = 3;
const max_order = 10;

/// Identifies the scalar Continuation Index output.
pub const ContinuationIndexOutput = enum(u8) { value = 1 };

/// Parameters for Ehlers' Continuation Index (CONI).
pub const ContinuationIndexParams = struct {
    /// Stage retention coefficient in [0, 1). Default: 0.8.
    gamma: f64 = 0.8,
    /// Number of stages from 1 to 10. Default: 8.
    order: usize = 8,
    /// Positive normalization window and slow filter period. Default: 40.
    length: usize = 40,
    /// Bar input. If unset, Close is used and omitted from the mnemonic.
    bar_component: ?bar_component.BarComponent = null,
    /// Quote input. If unset, Mid is used and omitted from the mnemonic.
    quote_component: ?quote_component.QuoteComponent = null,
    /// Trade input. If unset, Price is used and omitted from the mnemonic.
    trade_component: ?trade_component.TradeComponent = null,
};

/// Returns Ehlers' September 2025 article defaults.
pub fn defaultParams() ContinuationIndexParams {
    return .{};
}

pub const Error = std.mem.Allocator.Error || error{
    InvalidGamma,
    InvalidOrder,
    InvalidLength,
    InvalidSample,
    NumericOverflow,
    MnemonicTooLong,
};

/// Builds the Continuation Index mnemonic into caller-provided storage.
pub fn mnemonic(storage: []u8, params: ContinuationIndexParams) Error![]const u8 {
    var suffix_storage: [64]u8 = undefined;
    const suffix = componentTripleMnemonic(
        &suffix_storage,
        params.bar_component orelse bar_component.default_bar_component,
        params.quote_component orelse quote_component.default_quote_component,
        params.trade_component orelse trade_component.default_trade_component,
    );
    const gamma = if (params.gamma == 0) 0.0 else params.gamma;
    if (gamma > 0 and gamma < 1e-4) {
        return std.fmt.bufPrint(storage, "coni({e}, {d}, {d}{s})", .{ gamma, params.order, params.length, suffix }) catch error.MnemonicTooLong;
    }
    return std.fmt.bufPrint(storage, "coni({d}, {d}, {d}{s})", .{ gamma, params.order, params.length, suffix }) catch error.MnemonicTooLong;
}

const UltimateSmoother = struct {
    c1: f64,
    c2: f64,
    a0: f64,
    price1: f64 = 0,
    price2: f64 = 0,
    output1: f64 = 0,
    output2: f64 = 0,

    fn init(period: f64) UltimateSmoother {
        const sqrt_two: f64 = @sqrt(2.0);
        const pi: f64 = math.pi;
        const angle = sqrt_two * pi / period;
        const damping = @exp(-angle);
        const c1 = 2.0 * damping * @cos(angle);
        const c2 = damping * damping;
        return .{ .c1 = c1, .c2 = c2, .a0 = (1.0 + c1 + c2) / 4.0 };
    }

    fn preview(self: *const UltimateSmoother, sample: f64, passthrough: bool) f64 {
        if (passthrough) return sample;
        return (1.0 - self.a0) * sample +
            (2.0 * self.a0 - self.c1) * self.price1 +
            (self.c2 - self.a0) * self.price2 +
            self.c1 * self.output1 -
            self.c2 * self.output2;
    }

    fn commit(self: *UltimateSmoother, sample: f64, output: f64) void {
        self.price2 = self.price1;
        self.price1 = sample;
        self.output2 = self.output1;
        self.output1 = output;
    }

    fn reset(self: *UltimateSmoother) void {
        self.price1 = 0;
        self.price2 = 0;
        self.output1 = 0;
        self.output2 = 0;
    }
};

fn inverseFisher(reference: f64) f64 {
    const exponent = 2.0 * reference;
    var exponential = @exp(exponent);
    if (exponential == math.inf(f64)) {
        exponential = @exp(-exponent);
        return (1.0 - exponential) / (1.0 + exponential);
    }
    return (exponential - 1.0) / (exponential + 1.0);
}

/// John Ehlers' Continuation Index (CONI, TASC September 2025).
pub const ContinuationIndex = struct {
    line: LineIndicator,
    // A round-trip gamma and all three component labels can exceed 64 bytes.
    mnemonic_buf: [96]u8 = undefined,
    mnemonic_len: usize = 0,
    description_buf: [128]u8 = undefined,
    description_len: usize = 0,

    gamma: f64,
    order: usize,
    fast: UltimateSmoother,
    slow: UltimateSmoother,
    components: [max_order]f64 = @splat(0.0),
    differences: []f64,
    allocator: std.mem.Allocator,
    next_slot: usize = 0,
    sample_count: usize = 0,
    reference: f64 = 0,
    current_value: f64 = math.nan(f64),

    const vtable = indicator_mod.Indicator.GenVTable(ContinuationIndex);

    /// Constructs a Continuation Index with an owned normalization window.
    pub fn init(allocator: std.mem.Allocator, params: ContinuationIndexParams) Error!ContinuationIndex {
        if (!math.isFinite(params.gamma) or params.gamma < 0 or params.gamma >= 1) return error.InvalidGamma;
        if (params.order < 1 or params.order > max_order) return error.InvalidOrder;
        if (params.length < 1) return error.InvalidLength;

        const length: f64 = @floatFromInt(params.length);
        var self = ContinuationIndex{
            .line = LineIndicator.new("", "", params.bar_component, params.quote_component, params.trade_component),
            .gamma = params.gamma,
            .order = params.order,
            .fast = UltimateSmoother.init(length / 2.0),
            .slow = UltimateSmoother.init(length),
            .differences = undefined,
            .allocator = allocator,
        };
        const text = try mnemonic(&self.mnemonic_buf, params);
        self.mnemonic_len = text.len;
        const description = std.fmt.bufPrint(&self.description_buf, "Continuation Index (CONI) {s}", .{text}) catch return error.MnemonicTooLong;
        self.description_len = description.len;
        self.differences = try allocator.alloc(f64, params.length);
        @memset(self.differences, 0);
        return self;
    }

    /// Releases the owned normalization window.
    pub fn deinit(self: *ContinuationIndex) void {
        self.allocator.free(self.differences);
    }

    /// Rebinds LineIndicator's text slices after moving the indicator.
    pub fn fixSlices(self: *ContinuationIndex) void {
        self.line.mnemonic = self.mnemonic_buf[0..self.mnemonic_len];
        self.line.description = self.description_buf[0..self.description_len];
    }

    /// Clears the streaming state while preserving configuration.
    pub fn reset(self: *ContinuationIndex) void {
        self.fast.reset();
        self.slow.reset();
        self.components = @splat(0.0);
        @memset(self.differences, 0);
        self.next_slot = 0;
        self.sample_count = 0;
        self.reference = 0;
        self.current_value = math.nan(f64);
    }

    /// Number of initial accepted samples that produce NaN.
    pub fn warmupBars(self: *const ContinuationIndex) usize {
        return self.differences.len - 1;
    }

    /// Reports whether the normalization window is full.
    pub fn isPrimed(self: *const ContinuationIndex) bool {
        return self.sample_count >= self.differences.len;
    }

    /// Latest value from an accepted sample, initially NaN.
    pub fn value(self: *const ContinuationIndex) f64 {
        return self.current_value;
    }

    /// Describes the scalar output of the Continuation Index.
    pub fn getMetadata(self: *const ContinuationIndex, out: *Metadata) void {
        const text = self.mnemonic_buf[0..self.mnemonic_len];
        const description = self.description_buf[0..self.description_len];
        buildMetadata(out, .continuation_index, text, description, &.{.{ .mnemonic = text, .description = description }});
    }

    /// Consumes a finite observation or returns NaN for a missing sample.
    pub fn tryUpdate(self: *ContinuationIndex, sample: f64) Error!f64 {
        if (math.isNan(sample)) return math.nan(f64);
        if (math.isInf(sample)) return error.InvalidSample;

        const passthrough = self.sample_count < passthrough_count;
        const fast = self.fast.preview(sample, passthrough);
        const slow = self.slow.preview(sample, passthrough);
        var components: [max_order]f64 = @splat(0.0);
        components[0] = slow;
        var sum = slow;
        for (1..self.order) |i| {
            const previous = self.components[i - 1];
            const component = -self.gamma * previous + previous + self.gamma * self.components[i];
            components[i] = component;
            sum += component;
        }
        const difference = fast - sum / @as(f64, @floatFromInt(self.order));
        if (!math.isFinite(difference)) return error.NumericOverflow;

        const magnitude = @abs(difference);
        var reference = self.reference;
        var current_value = math.nan(f64);
        const length = self.differences.len;
        if (self.sample_count >= length - 1) {
            // Preview the ring with today's magnitude in place of the oldest entry.
            sum = magnitude;
            var index = self.next_slot;
            for (1..length) |_| {
                index = (if (index == 0) length else index) - 1;
                sum += self.differences[index];
            }
            const normalizer = sum / @as(f64, @floatFromInt(length));
            if (!math.isFinite(normalizer)) return error.NumericOverflow;
            if (normalizer != 0) {
                reference = 2.0 * difference / normalizer;
                if (!math.isFinite(reference)) return error.NumericOverflow;
            }
            current_value = inverseFisher(reference);
        }

        self.fast.commit(sample, fast);
        self.slow.commit(sample, slow);
        self.components = components;
        self.differences[self.next_slot] = magnitude;
        self.next_slot = (self.next_slot + 1) % length;
        if (self.sample_count < @max(length, passthrough_count)) self.sample_count += 1;
        self.reference = reference;
        self.current_value = current_value;
        return current_value;
    }

    /// Consumes the next sample, panicking on an invalid sample or numeric overflow.
    pub fn update(self: *ContinuationIndex, sample: f64) f64 {
        return self.tryUpdate(sample) catch |err| @panic(@errorName(err));
    }

    pub fn updateScalar(self: *ContinuationIndex, sample: *const Scalar) OutputArray {
        return LineIndicator.wrapScalar(sample.time, self.update(sample.value));
    }

    pub fn updateBar(self: *ContinuationIndex, sample: *const Bar) OutputArray {
        return LineIndicator.wrapScalar(sample.time, self.update(self.line.extractBar(sample)));
    }

    pub fn updateQuote(self: *ContinuationIndex, sample: *const Quote) OutputArray {
        return LineIndicator.wrapScalar(sample.time, self.update(self.line.extractQuote(sample)));
    }

    pub fn updateTrade(self: *ContinuationIndex, sample: *const Trade) OutputArray {
        return LineIndicator.wrapScalar(sample.time, self.update(self.line.extractTrade(sample)));
    }

    pub fn indicator(self: *ContinuationIndex) indicator_mod.Indicator {
        self.fixSlices();
        return .{ .ptr = @ptrCast(self), .vtable = &vtable };
    }
};

const testing = std.testing;
const data = @import("testdata.zig");

fn expectValue(actual: f64, expected: f64) !void {
    if (math.isNan(expected)) {
        try testing.expect(math.isNan(actual));
    } else {
        try testing.expectApproxEqAbs(expected, actual, @max(1e-13, 5e-13 * @abs(expected)));
    }
}

test "ContinuationIndex matches all sixteen fixture series" {
    const cases = [_]struct { gamma: f64, order: usize, length: usize, expected: [252]f64 }{
        .{ .gamma = 0.8, .order = 8, .length = 40, .expected = data.expectedG0_8_O8_L40() },
        .{ .gamma = 0.8, .order = 8, .length = 20, .expected = data.expectedG0_8_O8_L20() },
        .{ .gamma = 0.8, .order = 8, .length = 60, .expected = data.expectedG0_8_O8_L60() },
        .{ .gamma = 0.8, .order = 8, .length = 21, .expected = data.expectedG0_8_O8_L21() },
        .{ .gamma = 0.8, .order = 8, .length = 2, .expected = data.expectedG0_8_O8_L2() },
        .{ .gamma = 0.8, .order = 8, .length = 252, .expected = data.expectedG0_8_O8_L252() },
        .{ .gamma = 0, .order = 8, .length = 40, .expected = data.expectedG0_O8_L40() },
        .{ .gamma = 0.4, .order = 8, .length = 40, .expected = data.expectedG0_4_O8_L40() },
        .{ .gamma = 0.95, .order = 8, .length = 40, .expected = data.expectedG0_95_O8_L40() },
        .{ .gamma = 0.999, .order = 8, .length = 40, .expected = data.expectedG0_999_O8_L40() },
        .{ .gamma = 0.8, .order = 1, .length = 40, .expected = data.expectedG0_8_O1_L40() },
        .{ .gamma = 0.8, .order = 2, .length = 40, .expected = data.expectedG0_8_O2_L40() },
        .{ .gamma = 0.8, .order = 4, .length = 40, .expected = data.expectedG0_8_O4_L40() },
        .{ .gamma = 0.8, .order = 10, .length = 40, .expected = data.expectedG0_8_O10_L40() },
        .{ .gamma = 0, .order = 1, .length = 40, .expected = data.expectedG0_O1_L40() },
        .{ .gamma = 0.4, .order = 4, .length = 20, .expected = data.expectedG0_4_O4_L20() },
    };
    const input = data.testInput();
    for (cases) |case| {
        var subject = try ContinuationIndex.init(testing.allocator, .{ .gamma = case.gamma, .order = case.order, .length = case.length });
        defer subject.deinit();
        try testing.expect(!subject.isPrimed());
        try testing.expect(math.isNan(subject.value()));
        try testing.expectEqual(case.length - 1, subject.warmupBars());
        for (input, case.expected, 0..) |sample, expected, i| {
            const primed = i >= case.length - 1;
            const actual = subject.update(sample);
            try testing.expectEqual(primed, subject.isPrimed());
            try testing.expectEqual(!primed, math.isNan(expected));
            try expectValue(actual, expected);
            try expectValue(subject.value(), actual);
        }
    }
}

test "ContinuationIndex skips NaN, rejects infinities, and replays after reset" {
    var subject = try ContinuationIndex.init(testing.allocator, .{});
    defer subject.deinit();
    for (0..2) |_| {
        for (data.testInput(), data.expectedG0_8_O8_L40()) |sample, expected| {
            const before = subject.value();
            const primed = subject.isPrimed();
            try testing.expect(math.isNan(try subject.tryUpdate(math.nan(f64))));
            try testing.expectError(error.InvalidSample, subject.tryUpdate(math.inf(f64)));
            try testing.expectError(error.InvalidSample, subject.tryUpdate(-math.inf(f64)));
            try expectValue(subject.value(), before);
            try testing.expectEqual(primed, subject.isPrimed());
            try expectValue(subject.update(sample), expected);
        }
        subject.reset();
        try testing.expect(!subject.isPrimed());
        try testing.expect(math.isNan(subject.value()));
    }
}

test "ContinuationIndex length one, zero denominator, and overflow" {
    const params = ContinuationIndexParams{ .gamma = 0, .order = 2, .length = 1 };
    var subject = try ContinuationIndex.init(testing.allocator, params);
    defer subject.deinit();
    const first = subject.update(1);
    try testing.expect(subject.isPrimed());
    try testing.expect(first > 0);
    try testing.expectEqual(first, subject.update(1));

    subject.reset();
    var control = try ContinuationIndex.init(testing.allocator, params);
    defer control.deinit();
    const large = subject.update(1e308);
    try testing.expectEqual(large, control.update(1e308));
    try testing.expectError(error.NumericOverflow, subject.tryUpdate(1e308));
    try testing.expectEqual(large, subject.value());
    try testing.expectEqual(control.update(0), subject.update(0));

    for ([_]f64{ 1, -1 }) |expected| {
        var saturation = try ContinuationIndex.init(testing.allocator, .{ .length = 252 });
        defer saturation.deinit();
        for (0..251) |_| try testing.expect(math.isNan(saturation.update(0)));
        try testing.expectEqual(expected, saturation.update(expected * 100));
    }
}

test "ContinuationIndex routes entity components and preserves timestamps" {
    var bar_open = try ContinuationIndex.init(testing.allocator, .{ .bar_component = .open });
    defer bar_open.deinit();
    var scalar = try ContinuationIndex.init(testing.allocator, .{});
    defer scalar.deinit();
    var quote_mid = try ContinuationIndex.init(testing.allocator, .{});
    defer quote_mid.deinit();
    var trade_price = try ContinuationIndex.init(testing.allocator, .{});
    defer trade_price.deinit();
    var bar_close = try ContinuationIndex.init(testing.allocator, .{});
    defer bar_close.deinit();
    const iface = bar_open.indicator();

    for (data.testOpen(), data.testHigh(), data.testLow(), data.testInput(), data.expectedG0_8_O8_L40(), 0..) |sample, high, low, close, expected, i| {
        const time: i64 = @intCast(i);
        const bar = Bar{ .time = time, .open = sample, .high = high, .low = low, .close = close, .volume = 1000 };
        const scalar_out = scalar.updateScalar(&.{ .time = time, .value = sample }).values[0].scalar;
        const outputs = [_]OutputArray{
            iface.updateBar(&bar),
            quote_mid.updateQuote(&.{ .time = time, .bid_price = sample - 1, .ask_price = sample + 1, .bid_size = 10, .ask_size = 10 }),
            trade_price.updateTrade(&.{ .time = time, .price = sample, .volume = 10 }),
        };
        try testing.expectEqual(time, scalar_out.time);
        for (outputs) |output| {
            try testing.expectEqual(@as(usize, 1), output.len);
            const result = output.values[0].scalar;
            try testing.expectEqual(time, result.time);
            try expectValue(result.value, scalar_out.value);
        }
        try expectValue(bar_close.updateBar(&bar).values[0].scalar.value, expected);
    }
}

test "ContinuationIndex metadata and component mnemonics" {
    const cases = [_]struct { params: ContinuationIndexParams, expected: []const u8 }{
        .{ .params = .{}, .expected = "coni(0.8, 8, 40)" },
        .{ .params = .{ .bar_component = .open }, .expected = "coni(0.8, 8, 40, o)" },
        .{ .params = .{ .quote_component = .bid }, .expected = "coni(0.8, 8, 40, b)" },
        .{ .params = .{ .trade_component = .volume }, .expected = "coni(0.8, 8, 40, v)" },
        .{ .params = .{ .bar_component = .open, .quote_component = .bid }, .expected = "coni(0.8, 8, 40, o, b)" },
        .{ .params = .{ .bar_component = .open, .trade_component = .volume }, .expected = "coni(0.8, 8, 40, o, v)" },
        .{ .params = .{ .quote_component = .bid, .trade_component = .volume }, .expected = "coni(0.8, 8, 40, b, v)" },
        .{
            .params = .{ .gamma = 1.2345678901234567e-100, .order = 10, .length = 252, .bar_component = .average, .quote_component = .weighted_mid, .trade_component = .volume },
            .expected = "coni(1.2345678901234567e-100, 10, 252, ohlc/4, (bas+abs)/(bs+as), v)",
        },
    };
    for (cases) |case| {
        var subject = try ContinuationIndex.init(testing.allocator, case.params);
        defer subject.deinit();
        var metadata: Metadata = undefined;
        subject.getMetadata(&metadata);
        try testing.expect(metadata.identifier == .continuation_index);
        try testing.expectEqualStrings(case.expected, metadata.mnemonic);
        try testing.expectEqual(@as(usize, 1), metadata.outputs_len);
        const output = metadata.outputs_buf[0];
        try testing.expectEqual(@backingInt(ContinuationIndexOutput.value), output.kind);
        try testing.expect(output.shape == .scalar);
        try testing.expectEqualStrings(case.expected, output.mnemonic);
    }
}
