//! Streaming Reverse EMA from John Ehlers' September 2017 TASC article.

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
const Trade = entities.Trade;
const Scalar = entities.Scalar;
const bar_component = entities.bar_component;
const quote_component = entities.quote_component;
const trade_component = entities.trade_component;
const Indicator = indicator_mod.Indicator;
const OutputArray = indicator_mod.OutputArray;

const warmup_bars = 8;

/// Configures the Reverse EMA and its input components.
pub const ReverseEmaParams = struct {
    /// New-sample weight and final subtraction gain. Must be finite and in (0, 1]. Default is 0.1.
    alpha: f64 = 0.1,
    /// Bar input component, defaulting to close and omitted from the mnemonic when default.
    bar_component: ?bar_component.BarComponent = null,
    /// Quote input component, defaulting to mid and omitted from the mnemonic when default.
    quote_component: ?quote_component.QuoteComponent = null,
    /// Trade input component, defaulting to price and omitted from the mnemonic when default.
    trade_component: ?trade_component.TradeComponent = null,
};

/// Describes the output of the Reverse EMA indicator.
pub const ReverseEmaOutput = enum(u8) {
    /// The difference between the forward EMA and the scaled final reverse stage.
    value = 1,
};

/// Returns the mnemonic for the specified parameters.
pub fn mnemonic(buffer: []u8, params: ReverseEmaParams) error{MnemonicTooLong}![]const u8 {
    var suffix_buffer: [64]u8 = undefined;
    const suffix = componentTripleMnemonic(
        &suffix_buffer,
        params.bar_component orelse bar_component.default_bar_component,
        params.quote_component orelse quote_component.default_quote_component,
        params.trade_component orelse trade_component.default_trade_component,
    );
    const alpha = params.alpha;
    return if (alpha > 0 and alpha < 1e-6)
        std.fmt.bufPrint(buffer, "reema({e}{s})", .{ alpha, suffix }) catch error.MnemonicTooLong
    else
        std.fmt.bufPrint(buffer, "reema({d}{s})", .{ alpha, suffix }) catch error.MnemonicTooLong;
}

/// A price-unit oscillator with a forward EMA and eight one-bar reverse stages.
pub const ReverseEma = struct {
    const Self = @This();
    const vtable = Indicator.GenVTable(Self);

    line: LineIndicator,
    mnemonic_buffer: [64]u8 = undefined,
    mnemonic_len: usize = 0,
    description_buffer: [128]u8 = undefined,
    description_len: usize = 0,
    alpha_value: f64,
    complement: f64,
    gains: [warmup_bars]f64 = @splat(0),
    ema: f64 = 0,
    stages: [warmup_bars]f64 = @splat(0),
    count: usize = 0,
    current_value: f64 = math.nan(f64),

    /// Creates a Reverse EMA with the supplied parameters.
    pub fn init(params: ReverseEmaParams) error{ InvalidAlpha, MnemonicTooLong }!Self {
        @setFloatMode(.strict);
        const alpha_value = params.alpha;
        if (!(alpha_value > 0 and alpha_value <= 1)) return error.InvalidAlpha;
        const complement = 1.0 - alpha_value;
        var subject: Self = .{
            .line = LineIndicator.new("", "", params.bar_component, params.quote_component, params.trade_component),
            .alpha_value = alpha_value,
            .complement = complement,
        };
        subject.gains[0] = complement;
        if (complement != 0) {
            // Integer exponents in std.math.pow use repeated squaring, which magnifies rounding.
            const logarithm = @log(complement);
            for ([_]f64{ 2, 4, 8, 16, 32, 64, 128 }, 1..) |exponent, i| {
                subject.gains[i] = @exp(exponent * logarithm);
            }
        }

        const text = try mnemonic(&subject.mnemonic_buffer, params);
        subject.mnemonic_len = text.len;
        const description = std.fmt.bufPrint(&subject.description_buffer, "Reverse EMA (REEMA) {s}", .{text}) catch
            return error.MnemonicTooLong;
        subject.description_len = description.len;
        return subject;
    }

    /// Rebinds line text after the indicator moves to its final address.
    pub fn fixSlices(self: *Self) void {
        self.line.mnemonic = self.mnemonic_buffer[0..self.mnemonic_len];
        self.line.description = self.description_buffer[0..self.description_len];
    }

    /// Returns the configured new-sample weight.
    pub fn alpha(self: *const Self) f64 {
        return self.alpha_value;
    }

    /// Returns the number of accepted samples before the first output.
    pub fn warmupBars(_: *const Self) usize {
        return warmup_bars;
    }

    /// Reports whether the reverse stages have a full history.
    pub fn isPrimed(self: *const Self) bool {
        return self.count > warmup_bars;
    }

    /// Returns the latest published value, or NaN before priming.
    pub fn value(self: *const Self) f64 {
        return self.current_value;
    }

    /// Restores zero prehistory and clears the latest value.
    pub fn reset(self: *Self) void {
        self.ema = 0;
        self.stages = @splat(0);
        self.count = 0;
        self.current_value = math.nan(f64);
    }

    /// Describes the scalar oscillator output.
    pub fn getMetadata(self: *const Self, out: *Metadata) void {
        const text = self.mnemonic_buffer[0..self.mnemonic_len];
        const description = self.description_buffer[0..self.description_len];
        buildMetadata(out, .reverse_ema, text, description, &.{.{ .mnemonic = text, .description = description }});
    }

    /// Consumes one sample, skipping NaN and returning an error on infinities.
    pub fn tryUpdate(self: *Self, sample: f64) error{InvalidSample}!f64 {
        @setFloatMode(.strict);
        if (math.isNan(sample)) return math.nan(f64);
        if (!math.isFinite(sample)) return error.InvalidSample;

        const ema = self.alpha_value * sample + self.complement * self.ema;
        var current_input = ema;
        var previous_input = self.ema;
        // The powers define gains. Every stage reads the preceding stage's one-bar history.
        for (self.gains, &self.stages) |gain, *stage| {
            const old_stage = stage.*;
            const new_stage = gain * current_input + previous_input;
            stage.* = new_stage;
            current_input = new_stage;
            previous_input = old_stage;
        }

        self.ema = ema;
        if (self.count <= warmup_bars) self.count += 1;
        if (!self.isPrimed()) return math.nan(f64);

        self.current_value = ema - self.alpha_value * current_input;
        return self.current_value;
    }

    /// Consumes one sample, panicking on infinite input.
    pub fn update(self: *Self, sample: f64) f64 {
        return self.tryUpdate(sample) catch @panic("sample must be finite or NaN");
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

test "reverse ema matches all reference alpha cases" {
    const input = testdata.testInput();
    const cases = [_]struct { alpha: f64, expected: [252]f64 }{
        .{ .alpha = 0.001, .expected = testdata.expectedA0_001() },
        .{ .alpha = 0.005, .expected = testdata.expectedA0_005() },
        .{ .alpha = 0.01, .expected = testdata.expectedA0_01() },
        .{ .alpha = 0.02, .expected = testdata.expectedA0_02() },
        .{ .alpha = 0.05, .expected = testdata.expectedA0_05() },
        .{ .alpha = 0.075, .expected = testdata.expectedA0_075() },
        .{ .alpha = 0.1, .expected = testdata.expectedA0_1() },
        .{ .alpha = 0.15, .expected = testdata.expectedA0_15() },
        .{ .alpha = 0.2, .expected = testdata.expectedA0_2() },
        .{ .alpha = 0.3, .expected = testdata.expectedA0_3() },
        .{ .alpha = 0.5, .expected = testdata.expectedA0_5() },
        .{ .alpha = 0.8, .expected = testdata.expectedA0_8() },
        .{ .alpha = 0.99, .expected = testdata.expectedA0_99() },
        .{ .alpha = 1, .expected = testdata.expectedA1() },
    };
    for (&cases) |*case| {
        var subject = try ReverseEma.init(.{ .alpha = case.alpha });
        for (input, case.expected, 0..) |sample, expected, i| {
            const actual = subject.update(sample);
            try testing.expectEqual(i >= 8, subject.isPrimed());
            if (math.isNan(expected)) {
                try testing.expect(math.isNan(actual));
            } else {
                try testing.expectApproxEqAbs(expected, actual, 1e-13);
            }
        }
    }
}

test "reverse ema skips missing and infinite samples and replays after reset" {
    var subject = try ReverseEma.init(.{});
    var control = try ReverseEma.init(.{});
    try testing.expectEqual(0.1, subject.alpha());
    try testing.expectEqual(8, subject.warmupBars());
    try testing.expect(!subject.isPrimed());
    try testing.expect(math.isNan(subject.value()));
    const input = testdata.testInput();
    for (input, 0..) |sample, i| {
        const latest = subject.value();
        try testing.expect(math.isNan(subject.update(math.nan(f64))));
        try testing.expectError(error.InvalidSample, subject.tryUpdate(math.inf(f64)));
        try testing.expectError(error.InvalidSample, subject.tryUpdate(-math.inf(f64)));
        try testing.expectEqual(@as(u64, @bitCast(latest)), @as(u64, @bitCast(subject.value())));
        const actual = subject.update(sample);
        const expected = control.update(sample);
        if (i < 8) {
            try testing.expect(math.isNan(actual));
        } else {
            try testing.expectEqual(expected, actual);
        }
    }
    try testing.expectEqual(control.value(), subject.value());
    subject.reset();
    try testing.expect(!subject.isPrimed());
    try testing.expect(math.isNan(subject.value()));
    for (input[0..8]) |sample| try testing.expect(math.isNan(subject.update(sample)));
    try testing.expectApproxEqAbs(testdata.expectedA0_1()[8], subject.update(input[8]), 1e-13);
}

test "reverse ema validates alpha and alpha one is an exact eight-bar difference" {
    for ([_]f64{ 0, -0.1, 1.001, math.nan(f64), math.inf(f64), -math.inf(f64) }) |alpha| {
        try testing.expectError(error.InvalidAlpha, ReverseEma.init(.{ .alpha = alpha }));
    }
    const small_alpha = try ReverseEma.init(.{ .alpha = 1e-300 });
    var metadata: Metadata = undefined;
    small_alpha.getMetadata(&metadata);
    try testing.expectEqualStrings("reema(1e-300)", metadata.mnemonic);
    var subject = try ReverseEma.init(.{ .alpha = 1 });
    const input = testdata.testInput();
    for (input, 0..) |sample, i| {
        const actual = subject.update(sample);
        if (i >= 8) try testing.expectEqual(sample - input[i - 8], actual);
    }
}

test "reverse ema metadata and component mnemonics" {
    const cases = [_]struct { params: ReverseEmaParams, expected: []const u8 }{
        .{ .params = .{}, .expected = "reema(0.1)" },
        .{ .params = .{ .bar_component = .open }, .expected = "reema(0.1, o)" },
        .{ .params = .{ .quote_component = .bid }, .expected = "reema(0.1, b)" },
        .{ .params = .{ .trade_component = .volume }, .expected = "reema(0.1, v)" },
        .{ .params = .{ .bar_component = .open, .quote_component = .bid }, .expected = "reema(0.1, o, b)" },
        .{ .params = .{ .bar_component = .open, .trade_component = .volume }, .expected = "reema(0.1, o, v)" },
        .{ .params = .{ .quote_component = .bid, .trade_component = .volume }, .expected = "reema(0.1, b, v)" },
        .{ .params = .{ .alpha = 1, .bar_component = .close, .quote_component = .mid, .trade_component = .price }, .expected = "reema(1)" },
    };
    for (cases) |case| {
        const subject = try ReverseEma.init(case.params);
        var metadata: Metadata = undefined;
        subject.getMetadata(&metadata);
        try testing.expectEqual(.reverse_ema, metadata.identifier);
        try testing.expectEqualStrings(case.expected, metadata.mnemonic);
        try testing.expect(std.mem.startsWith(u8, metadata.description, "Reverse EMA (REEMA) "));
        try testing.expectEqual(1, metadata.outputs_len);
        try testing.expectEqual(@as(i32, @backingInt(ReverseEmaOutput.value)), metadata.outputs_buf[0].kind);
        try testing.expectEqual(.scalar, metadata.outputs_buf[0].shape);
        try testing.expectEqualStrings(case.expected, metadata.outputs_buf[0].mnemonic);
    }
}

test "reverse ema routes timestamped entities with default and custom components" {
    const time = 123;
    const scalar: Scalar = .{ .time = time, .value = 2.0 };
    const bar: Bar = .{
        .time = time,
        .open = testdata.testOpen()[0],
        .high = testdata.testHigh()[0],
        .low = testdata.testLow()[0],
        .close = testdata.testInput()[0],
        .volume = 10.0,
    };
    const quote: Quote = .{ .time = time, .bid_price = 1.0, .ask_price = 3.0, .bid_size = 4.0, .ask_size = 5.0 };
    const trade: Trade = .{ .time = time, .price = 2.0, .volume = 3.0 };
    const cases = [_]struct { params: ReverseEmaParams, samples: [4]f64 }{
        .{ .params = .{}, .samples = .{ 2.0, bar.close, 2.0, 2.0 } },
        .{ .params = .{ .bar_component = .open, .quote_component = .bid, .trade_component = .volume }, .samples = .{ 2.0, bar.open, 1.0, 3.0 } },
    };
    for (cases) |case| {
        var subject = try ReverseEma.init(case.params);
        var control = try ReverseEma.init(case.params);
        for (testdata.testInput()[0..8]) |sample| {
            _ = subject.update(sample);
            _ = control.update(sample);
        }
        const wrapped = subject.indicator();
        const outputs = [_]OutputArray{
            wrapped.updateScalar(&scalar), wrapped.updateBar(&bar), wrapped.updateQuote(&quote), wrapped.updateTrade(&trade),
        };
        for (&outputs, case.samples) |*output, sample| {
            try testing.expectEqual(1, output.slice().len);
            switch (output.slice()[0]) {
                .scalar => |result| {
                    try testing.expectEqual(time, result.time);
                    try testing.expectEqual(control.update(sample), result.value);
                },
                else => return error.TestUnexpectedResult,
            }
        }
    }
}
