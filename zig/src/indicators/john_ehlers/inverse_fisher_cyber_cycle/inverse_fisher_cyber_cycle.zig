//! Cyber Cycle oscillator from John Ehlers' May 2004 article The Inverse Fisher Transform.

const std = @import("std");
const entities = @import("entities");
const build_metadata = @import("../../core/build_metadata.zig");
const component_triple_mnemonic = @import("../../core/component_triple_mnemonic.zig");
const indicator_mod = @import("../../core/indicator.zig");
const LineIndicator = @import("../../core/line_indicator.zig").LineIndicator;
const Metadata = @import("../../core/metadata.zig").Metadata;

const math = std.math;
const Bar = entities.Bar;
const Quote = entities.Quote;
const Trade = entities.Trade;
const Scalar = entities.Scalar;
const bar_component = entities.bar_component;
const quote_component = entities.quote_component;
const trade_component = entities.trade_component;
const Indicator = indicator_mod.Indicator;
const OutputArray = indicator_mod.OutputArray;

const startup_bars = 6;

pub const Error = error{ InvalidAlpha, InvalidSample, SmootherOverflow, CycleOverflow, MnemonicTooLong };

/// The output series of IFCC.
pub const InverseFisherCyberCycleOutput = enum(u8) {
    /// The inverse Fisher-transformed Cyber Cycle.
    value = 1,
};

/// Configures the Cyber Cycle coefficient and the input components.
pub const InverseFisherCyberCycleParams = struct {
    /// Coefficient in (0, 1] whose pole (1 - alpha) is below one.
    alpha: f64 = 0.07,
    /// Bar input component, defaulting to Close.
    bar_component: ?bar_component.BarComponent = null,
    /// Quote input component, defaulting to Mid.
    quote_component: ?quote_component.QuoteComponent = null,
    /// Trade input component, defaulting to Price.
    trade_component: ?trade_component.TradeComponent = null,
};

/// Returns the mnemonic for the specified parameters.
pub fn mnemonic(buffer: []u8, params: InverseFisherCyberCycleParams) Error![]const u8 {
    var suffix_storage: [64]u8 = undefined;
    const suffix = component_triple_mnemonic.componentTripleMnemonic(
        &suffix_storage,
        params.bar_component orelse bar_component.default_bar_component,
        params.quote_component orelse quote_component.default_quote_component,
        params.trade_component orelse trade_component.default_trade_component,
    );
    const alpha = params.alpha;
    return if (alpha > 0.0 and alpha < 1e-6)
        std.fmt.bufPrint(buffer, "ifcc({e}{s})", .{ alpha, suffix }) catch error.MnemonicTooLong
    else
        std.fmt.bufPrint(buffer, "ifcc({d}{s})", .{ alpha, suffix }) catch error.MnemonicTooLong;
}

/// Applies the inverse Fisher transform to Ehlers' Cyber Cycle.
pub const InverseFisherCyberCycle = struct {
    const Self = @This();
    const vtable = Indicator.GenVTable(Self);

    line: LineIndicator,
    mnemonic_storage: [64]u8 = undefined,
    mnemonic_len: usize = 0,
    description_storage: [128]u8 = undefined,
    description_len: usize = 0,
    feedforward: f64,
    feedback1: f64,
    feedback2: f64,
    price1: f64 = 0.0,
    price2: f64 = 0.0,
    price3: f64 = 0.0,
    smooth1: f64 = 0.0,
    smooth2: f64 = 0.0,
    cycle1: f64 = 0.0,
    cycle2: f64 = 0.0,
    startup_count: u8 = 0,
    current_value: f64 = math.nan(f64),

    /// Creates IFCC with the supplied parameters.
    pub fn init(params: InverseFisherCyberCycleParams) Error!Self {
        @setFloatMode(.strict);
        const alpha = params.alpha;
        const pole = 1.0 - alpha;
        if (!(alpha > 0.0 and alpha <= 1.0) or pole == 1.0) return error.InvalidAlpha;
        const gain = 1.0 - 0.5 * alpha;
        var subject: Self = .{
            .line = LineIndicator.new("", "", params.bar_component, params.quote_component, params.trade_component),
            .feedforward = gain * gain,
            .feedback1 = 2.0 * pole,
            .feedback2 = pole * pole,
        };
        const text = try mnemonic(&subject.mnemonic_storage, params);
        subject.mnemonic_len = text.len;
        const description = std.fmt.bufPrint(&subject.description_storage, "Inverse Fisher Cyber Cycle (IFCC) {s}", .{text}) catch
            return error.MnemonicTooLong;
        subject.description_len = description.len;
        return subject;
    }

    /// Rebinds the line text after moving the indicator to its final address.
    pub fn fixSlices(self: *Self) void {
        self.line.mnemonic = self.mnemonic_storage[0..self.mnemonic_len];
        self.line.description = self.description_storage[0..self.description_len];
    }

    /// Restores zero prehistory and clears the latest value.
    pub fn reset(self: *Self) void {
        self.price1 = 0.0;
        self.price2 = 0.0;
        self.price3 = 0.0;
        self.smooth1 = 0.0;
        self.smooth2 = 0.0;
        self.cycle1 = 0.0;
        self.cycle2 = 0.0;
        self.startup_count = 0;
        self.current_value = math.nan(f64);
    }

    /// Returns the number of accepted samples before the first output.
    pub fn warmupBars(_: *const Self) usize {
        return 0;
    }

    /// Reports whether a sample has been accepted.
    pub fn isPrimed(self: *const Self) bool {
        return self.startup_count > 0;
    }

    /// Returns the latest accepted output, or NaN before priming.
    pub fn value(self: *const Self) f64 {
        return self.current_value;
    }

    /// Describes the scalar oscillator output.
    pub fn getMetadata(self: *const Self, out: *Metadata) void {
        const text = self.mnemonic_storage[0..self.mnemonic_len];
        const description = self.description_storage[0..self.description_len];
        build_metadata.buildMetadata(out, .inverse_fisher_cyber_cycle, text, description, &.{
            .{ .mnemonic = text, .description = description },
        });
    }

    /// Consumes one sample, skipping NaN and rejecting invalid arithmetic.
    pub fn tryUpdate(self: *Self, price: f64) Error!f64 {
        @setFloatMode(.strict);
        if (math.isNan(price)) return math.nan(f64);
        if (!math.isFinite(price)) return error.InvalidSample;

        const smooth = (price + 2.0 * self.price1 + 2.0 * self.price2 + self.price3) / 6.0;
        if (!math.isFinite(smooth)) return error.SmootherOverflow;
        const startup = self.startup_count < startup_bars;
        const cycle = if (startup)
            (price - 2.0 * self.price1 + self.price2) / 4.0
        else
            self.feedforward * (smooth - 2.0 * self.smooth1 + self.smooth2) + self.feedback1 * self.cycle1 - self.feedback2 * self.cycle2;
        if (!math.isFinite(cycle)) return error.CycleOverflow;

        const transformed = if (cycle > 350.0) 1.0 else if (cycle < -350.0) -1.0 else value: {
            const exponential = @exp(2.0 * cycle);
            break :value (exponential - 1.0) / (exponential + 1.0);
        };

        // Preserve both Smooth and raw Cycle seeds for the first recursive bar.
        self.price3 = self.price2;
        self.price2 = self.price1;
        self.price1 = price;
        self.smooth2 = self.smooth1;
        self.smooth1 = smooth;
        self.cycle2 = self.cycle1;
        self.cycle1 = cycle;
        if (startup) self.startup_count += 1;
        self.current_value = transformed;
        return transformed;
    }

    /// Consumes one sample, panicking on invalid input or arithmetic.
    pub fn update(self: *Self, price: f64) f64 {
        return self.tryUpdate(price) catch |err| @panic(@errorName(err));
    }

    pub fn updateScalar(self: *Self, sample: *const Scalar) OutputArray {
        return LineIndicator.wrapScalar(sample.time, self.update(sample.value));
    }

    pub fn updateBar(self: *Self, sample: *const Bar) OutputArray {
        return LineIndicator.wrapScalar(sample.time, self.update(self.line.extractBar(sample)));
    }

    pub fn updateQuote(self: *Self, sample: *const Quote) OutputArray {
        return LineIndicator.wrapScalar(sample.time, self.update(self.line.extractQuote(sample)));
    }

    pub fn updateTrade(self: *Self, sample: *const Trade) OutputArray {
        return LineIndicator.wrapScalar(sample.time, self.update(self.line.extractTrade(sample)));
    }

    /// Returns the type-erased indicator interface.
    pub fn indicator(self: *Self) Indicator {
        return .{ .ptr = @ptrCast(self), .vtable = &vtable };
    }
};

const testing = std.testing;
const testdata = @import("testdata.zig");

test "inverse fisher cyber cycle matches all reference cases" {
    const input = testdata.testInput();
    const cases = [_]struct { alpha: f64, expected: [252]f64 }{
        .{ .alpha = 0.001, .expected = testdata.expectedA0_001() },
        .{ .alpha = 0.005, .expected = testdata.expectedA0_005() },
        .{ .alpha = 0.01, .expected = testdata.expectedA0_01() },
        .{ .alpha = 0.03, .expected = testdata.expectedA0_03() },
        .{ .alpha = 0.05, .expected = testdata.expectedA0_05() },
        .{ .alpha = 0.07, .expected = testdata.expectedA0_07() },
        .{ .alpha = 0.1, .expected = testdata.expectedA0_1() },
        .{ .alpha = 0.15, .expected = testdata.expectedA0_15() },
        .{ .alpha = 0.25, .expected = testdata.expectedA0_25() },
        .{ .alpha = 0.5, .expected = testdata.expectedA0_5() },
        .{ .alpha = 0.9, .expected = testdata.expectedA0_9() },
        .{ .alpha = 1.0, .expected = testdata.expectedA1() },
    };
    for (&cases) |*case| {
        var subject = try InverseFisherCyberCycle.init(.{ .alpha = case.alpha });
        try testing.expectEqual(0, subject.warmupBars());
        try testing.expect(!subject.isPrimed());
        try testing.expect(math.isNan(subject.value()));
        for (input, case.expected, 1..) |price, target, bar| {
            const actual = subject.update(price);
            if (!math.isFinite(actual) or @abs(actual - target) > 1e-13) {
                std.debug.print("alpha {d}, bar {d}: {d} != {d}\n", .{ case.alpha, bar, actual, target });
                return error.TestUnexpectedResult;
            }
            try testing.expect(subject.isPrimed());
            try testing.expectEqual(actual, subject.value());
        }
    }
}

test "inverse fisher cyber cycle omits NaNs and restarts the six startup bars on reset" {
    const input = testdata.testInput();
    var subject = try InverseFisherCyberCycle.init(.{});
    var other = try InverseFisherCyberCycle.init(.{ .alpha = 1.0 });
    try testing.expect(math.isNan(subject.update(math.nan(f64))));
    try testing.expect(!subject.isPrimed());
    var first: [7]f64 = undefined;
    for (input[0..6], 0..) |price, i| {
        first[i] = subject.update(price);
        try testing.expectEqual(other.update(price), first[i]);
    }
    try testing.expect(math.isNan(subject.update(math.nan(f64))));
    try testing.expectEqual(first[5], subject.value());
    first[6] = subject.update(input[6]);
    try testing.expectApproxEqAbs(testdata.expectedA0_07()[6], first[6], 1e-13);
    try testing.expect(first[6] != other.update(input[6]));
    subject.reset();
    try testing.expect(!subject.isPrimed());
    try testing.expect(math.isNan(subject.value()));
    for (input[0..7], first) |price, expected| try testing.expectEqual(expected, subject.update(price));
}

test "inverse fisher cyber cycle rejects invalid alpha and keeps state on update errors" {
    for ([_]f64{ 0.0, -0.01, 1.01, math.inf(f64), math.nan(f64), 1e-300 }) |alpha| {
        try testing.expectError(error.InvalidAlpha, InverseFisherCyberCycle.init(.{ .alpha = alpha }));
    }
    const cases = [_]struct { first: f64, value: f64, overflow: Error }{
        .{ .first = 7e307, .value = 1.0, .overflow = error.SmootherOverflow },
        .{ .first = -7e307, .value = -1.0, .overflow = error.CycleOverflow },
    };
    for (cases) |case| {
        var subject = try InverseFisherCyberCycle.init(.{});
        var control = try InverseFisherCyberCycle.init(.{});
        try testing.expectEqual(case.value, subject.update(case.first));
        _ = control.update(case.first);
        try testing.expectError(case.overflow, subject.tryUpdate(7e307));
        try testing.expectError(error.InvalidSample, subject.tryUpdate(math.inf(f64)));
        try testing.expectError(error.InvalidSample, subject.tryUpdate(-math.inf(f64)));
        try testing.expectEqual(case.value, subject.value());
        try testing.expectEqual(control.update(0.0), subject.update(0.0));
        subject.reset();
        try testing.expectEqual(0.0, subject.update(4e-20));
    }
}

test "inverse fisher cyber cycle metadata and component mnemonics" {
    const cases = [_]struct { params: InverseFisherCyberCycleParams, expected: []const u8 }{
        .{ .params = .{}, .expected = "ifcc(0.07)" },
        .{ .params = .{ .bar_component = .open }, .expected = "ifcc(0.07, o)" },
        .{ .params = .{ .quote_component = .bid }, .expected = "ifcc(0.07, b)" },
        .{ .params = .{ .trade_component = .volume }, .expected = "ifcc(0.07, v)" },
        .{ .params = .{ .bar_component = .open, .quote_component = .bid }, .expected = "ifcc(0.07, o, b)" },
        .{ .params = .{ .bar_component = .open, .trade_component = .volume }, .expected = "ifcc(0.07, o, v)" },
        .{ .params = .{ .quote_component = .bid, .trade_component = .volume }, .expected = "ifcc(0.07, b, v)" },
        .{ .params = .{ .alpha = 1, .bar_component = .close, .quote_component = .mid, .trade_component = .price }, .expected = "ifcc(1)" },
        .{
            .params = .{ .alpha = 1e-16, .bar_component = .average, .quote_component = .weighted, .trade_component = .volume },
            .expected = "ifcc(1e-16, ohlc/4, (bbs+aas)/(bs+as), v)",
        },
    };
    for (cases) |case| {
        const subject = try InverseFisherCyberCycle.init(case.params);
        var meta: Metadata = undefined;
        subject.getMetadata(&meta);
        try testing.expectEqual(.inverse_fisher_cyber_cycle, meta.identifier);
        try testing.expectEqualStrings(case.expected, meta.mnemonic);
        var description_storage: [128]u8 = undefined;
        const description = try std.fmt.bufPrint(&description_storage, "Inverse Fisher Cyber Cycle (IFCC) {s}", .{case.expected});
        try testing.expectEqualStrings(description, meta.description);
        try testing.expectEqual(1, meta.outputs_len);
        try testing.expectEqual(@as(i32, @backingInt(InverseFisherCyberCycleOutput.value)), meta.outputs_buf[0].kind);
        try testing.expectEqual(.scalar, meta.outputs_buf[0].shape);
        try testing.expectEqualStrings(case.expected, meta.outputs_buf[0].mnemonic);
    }
}

test "inverse fisher cyber cycle updates timestamped entities with default and custom components" {
    const time = 123;
    const scalar: Scalar = .{ .time = time, .value = 2.0 };
    const bar: Bar = .{
        .time = time,
        .open = testdata.testOpen()[0] / 100.0,
        .high = testdata.testHigh()[0] / 100.0,
        .low = testdata.testLow()[0] / 100.0,
        .close = testdata.testInput()[0] / 100.0,
        .volume = 10.0,
    };
    const quote: Quote = .{ .time = time, .bid_price = 1.0, .ask_price = 3.0, .bid_size = 4.0, .ask_size = 5.0 };
    const trade: Trade = .{ .time = time, .price = 2.0, .volume = 3.0 };
    const cases = [_]struct { params: InverseFisherCyberCycleParams, prices: [4]f64 }{
        .{ .params = .{}, .prices = .{ 2.0, bar.close, 2.0, 2.0 } },
        .{ .params = .{ .bar_component = .open, .quote_component = .bid, .trade_component = .volume }, .prices = .{ 2.0, bar.open, 1.0, 3.0 } },
    };
    for (cases) |case| {
        var subject = try InverseFisherCyberCycle.init(case.params);
        var control = try InverseFisherCyberCycle.init(case.params);
        const wrapped = subject.indicator();
        const outputs = [_]OutputArray{
            wrapped.updateScalar(&scalar), wrapped.updateBar(&bar), wrapped.updateQuote(&quote), wrapped.updateTrade(&trade),
        };
        for (&outputs, case.prices) |*output, price| {
            try testing.expectEqual(1, output.slice().len);
            switch (output.slice()[0]) {
                .scalar => |result| {
                    try testing.expectEqual(time, result.time);
                    try testing.expectEqual(control.update(price), result.value);
                },
                else => return error.TestUnexpectedResult,
            }
        }
    }
}
