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
const priming_count = 5;

/// Identifies the scalar RMS-normalized waveform.
pub const EvenBetterSinewaveOutput = enum(u8) { value = 1 };

/// Parameters for Ehlers' Even Better Sinewave (EBS).
pub const EvenBetterSinewaveParams = struct {
    /// High-pass cutoff period in bars. Must be finite and at least 5. Default: 40.
    duration: f64 = 40,
    /// SuperSmoother period in bars. Must be finite and at least 2. Default: 10.
    smoothing_period: f64 = 10,
    /// Bar input. If unset, Close is used and omitted from the mnemonic.
    bar_component: ?bar_component.BarComponent = null,
    /// Quote input. If unset, Mid is used and omitted from the mnemonic.
    quote_component: ?quote_component.QuoteComponent = null,
    /// Trade input. If unset, Price is used and omitted from the mnemonic.
    trade_component: ?trade_component.TradeComponent = null,
};

/// Returns the defaults from Ehlers' Chapter 12, Listing 12-1.
pub fn defaultParams() EvenBetterSinewaveParams {
    return .{};
}

pub const Error = error{
    InvalidDuration,
    InvalidSmoothingPeriod,
    UnresolvableCoefficients,
    InvalidSample,
    NumericOverflow,
    MnemonicTooLong,
};

/// Builds the Even Better Sinewave mnemonic into caller-provided storage.
pub fn mnemonic(storage: []u8, params: EvenBetterSinewaveParams) Error![]const u8 {
    var suffix_storage: [64]u8 = undefined;
    const suffix = componentTripleMnemonic(
        &suffix_storage,
        params.bar_component orelse bar_component.default_bar_component,
        params.quote_component orelse quote_component.default_quote_component,
        params.trade_component orelse trade_component.default_trade_component,
    );
    return std.fmt.bufPrint(storage, "ebs({d}, {d}{s})", .{ params.duration, params.smoothing_period, suffix }) catch error.MnemonicTooLong;
}

/// John Ehlers' Even Better Sinewave (Cycle Analytics for Traders, Listing 12-1).
pub const EvenBetterSinewave = struct {
    line: LineIndicator,
    // Two full-precision periods and three component labels can exceed 64 bytes.
    mnemonic_buffer: [96]u8 = undefined,
    mnemonic_length: usize = 0,
    description_buffer: [128]u8 = undefined,
    description_length: usize = 0,

    pole: f64,
    high_pass_gain: f64,
    c1: f64,
    c2: f64,
    c3: f64,
    previous_sample: f64 = 0,
    previous_high_pass: f64 = 0,
    previous_filtered: f64 = 0,
    older_filtered: f64 = 0,
    normalized: f64 = 0,
    sample_count: usize = 0,

    const vtable = indicator_mod.Indicator.GenVTable(EvenBetterSinewave);

    /// Constructs an Even Better Sinewave from validated parameters.
    pub fn init(params: EvenBetterSinewaveParams) Error!EvenBetterSinewave {
        if (!math.isFinite(params.duration) or params.duration < 5) return error.InvalidDuration;
        if (!math.isFinite(params.smoothing_period) or params.smoothing_period < 2) return error.InvalidSmoothingPeriod;

        const pi: f64 = math.pi;
        const sqrt_two: f64 = @sqrt(2.0);
        const high_pass_angle = 2.0 * pi / params.duration;
        const pole = (1.0 - @sin(high_pass_angle)) / @cos(high_pass_angle);
        const high_pass_gain = 0.5 * (1.0 + pole);
        const smoother_angle = sqrt_two * pi / params.smoothing_period;
        const damping = @exp(-smoother_angle);
        const c2 = 2.0 * damping * @cos(smoother_angle);
        const c3 = -damping * damping;
        const c1 = 1.0 - c2 - c3;
        if (!(0 < pole and pole < 1 and 0 < damping and damping < 1 and c1 > 0)) {
            return error.UnresolvableCoefficients;
        }

        var self = EvenBetterSinewave{
            .line = LineIndicator.new("", "", params.bar_component, params.quote_component, params.trade_component),
            .pole = pole,
            .high_pass_gain = high_pass_gain,
            .c1 = c1,
            .c2 = c2,
            .c3 = c3,
        };
        const text = try mnemonic(&self.mnemonic_buffer, params);
        self.mnemonic_length = text.len;
        const description = std.fmt.bufPrint(&self.description_buffer, "Even Better Sinewave (EBS) {s}", .{text}) catch return error.MnemonicTooLong;
        self.description_length = description.len;
        return self;
    }

    /// Rebinds LineIndicator's text slices after moving the indicator.
    pub fn fixSlices(self: *EvenBetterSinewave) void {
        self.line.mnemonic = self.mnemonic_buffer[0..self.mnemonic_length];
        self.line.description = self.description_buffer[0..self.description_length];
    }

    /// Clears the streaming history and priming state.
    pub fn reset(self: *EvenBetterSinewave) void {
        self.previous_sample = 0;
        self.previous_high_pass = 0;
        self.previous_filtered = 0;
        self.older_filtered = 0;
        self.normalized = 0;
        self.sample_count = 0;
    }

    /// Reports whether five observations have been accepted.
    pub fn isPrimed(self: *const EvenBetterSinewave) bool {
        return self.sample_count == priming_count;
    }

    /// Returns the last accepted public output, or NaN during warm-up.
    pub fn value(self: *const EvenBetterSinewave) f64 {
        return if (self.isPrimed()) self.normalized else math.nan(f64);
    }

    /// Describes the scalar output of the Even Better Sinewave.
    pub fn getMetadata(self: *const EvenBetterSinewave, out: *Metadata) void {
        const text = self.mnemonic_buffer[0..self.mnemonic_length];
        const description = self.description_buffer[0..self.description_length];
        buildMetadata(out, .even_better_sinewave, text, description, &.{.{ .mnemonic = text, .description = description }});
    }

    /// Consumes a finite observation or returns NaN for a missing sample.
    /// Invalid samples and arithmetic overflow return an error without advancing the stream.
    pub fn tryUpdate(self: *EvenBetterSinewave, sample: f64) Error!f64 {
        if (math.isNan(sample)) return math.nan(f64);
        if (math.isInf(sample)) return error.InvalidSample;

        const high_pass = self.high_pass_gain * (sample - self.previous_sample) + self.pole * self.previous_high_pass;
        const previous_filtered = self.previous_filtered;
        const older_filtered = self.older_filtered;
        const filtered = self.c1 * (high_pass + self.previous_high_pass) / 2.0 +
            self.c2 * previous_filtered + self.c3 * older_filtered;
        const mean_wave = (filtered + previous_filtered + older_filtered) / 3.0;
        const mean_power = (filtered * filtered + previous_filtered * previous_filtered +
            older_filtered * older_filtered) / 3.0;
        const normalized = if (mean_power != 0) mean_wave / @sqrt(mean_power) else self.normalized;
        if (!math.isFinite(high_pass) or !math.isFinite(filtered) or !math.isFinite(mean_wave) or
            !math.isFinite(mean_power) or !math.isFinite(normalized))
        {
            return error.NumericOverflow;
        }

        self.previous_sample = sample;
        self.previous_high_pass = high_pass;
        self.older_filtered = previous_filtered;
        self.previous_filtered = filtered;
        self.normalized = normalized;
        // The oldest filtered term first has its full feedforward history on sample five.
        if (self.sample_count < priming_count) self.sample_count += 1;
        return self.value();
    }

    /// Consumes the next sample, panicking on an invalid sample or arithmetic overflow.
    pub fn update(self: *EvenBetterSinewave, sample: f64) f64 {
        return self.tryUpdate(sample) catch |err| @panic(@errorName(err));
    }

    pub fn updateScalar(self: *EvenBetterSinewave, sample: *const Scalar) OutputArray {
        return LineIndicator.wrapScalar(sample.time, self.update(sample.value));
    }

    pub fn updateBar(self: *EvenBetterSinewave, sample: *const Bar) OutputArray {
        return LineIndicator.wrapScalar(sample.time, self.update(self.line.extractBar(sample)));
    }

    pub fn updateQuote(self: *EvenBetterSinewave, sample: *const Quote) OutputArray {
        return LineIndicator.wrapScalar(sample.time, self.update(self.line.extractQuote(sample)));
    }

    pub fn updateTrade(self: *EvenBetterSinewave, sample: *const Trade) OutputArray {
        return LineIndicator.wrapScalar(sample.time, self.update(self.line.extractTrade(sample)));
    }

    pub fn indicator(self: *EvenBetterSinewave) indicator_mod.Indicator {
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
        try testing.expectApproxEqAbs(expected, actual, 1e-13);
    }
}

test "EvenBetterSinewave matches all twelve fixture series" {
    const cases = [_]struct { duration: f64, smoothing_period: f64, expected: [252]f64 }{
        .{ .duration = 40, .smoothing_period = 10, .expected = data.expectedD40_LP10_VALUE() },
        .{ .duration = 20, .smoothing_period = 10, .expected = data.expectedD20_LP10_VALUE() },
        .{ .duration = 5, .smoothing_period = 10, .expected = data.expectedD5_LP10_VALUE() },
        .{ .duration = 10, .smoothing_period = 10, .expected = data.expectedD10_LP10_VALUE() },
        .{ .duration = 60, .smoothing_period = 10, .expected = data.expectedD60_LP10_VALUE() },
        .{ .duration = 80, .smoothing_period = 10, .expected = data.expectedD80_LP10_VALUE() },
        .{ .duration = 40.5, .smoothing_period = 10, .expected = data.expectedD40_5_LP10_VALUE() },
        .{ .duration = 40, .smoothing_period = 10.5, .expected = data.expectedD40_LP10_5_VALUE() },
        .{ .duration = 40, .smoothing_period = 6, .expected = data.expectedD40_LP6_VALUE() },
        .{ .duration = 40, .smoothing_period = 20, .expected = data.expectedD40_LP20_VALUE() },
        .{ .duration = 252, .smoothing_period = 10, .expected = data.expectedD252_LP10_VALUE() },
        .{ .duration = 500, .smoothing_period = 10, .expected = data.expectedD500_LP10_VALUE() },
    };
    const input = data.testInput();
    for (cases) |case| {
        var subject = try EvenBetterSinewave.init(.{ .duration = case.duration, .smoothing_period = case.smoothing_period });
        try testing.expect(!subject.isPrimed());
        try testing.expect(math.isNan(subject.value()));
        for (input, case.expected, 0..) |sample, expected, i| {
            try testing.expectEqual(i < 4, math.isNan(expected));
            try expectValue(subject.update(sample), expected);
            try testing.expectEqual(i >= 4, subject.isPrimed());
            try expectValue(subject.value(), expected);
        }
    }
}

test "EvenBetterSinewave skips NaN, rejects invalid samples, and replays after reset" {
    var subject = try EvenBetterSinewave.init(.{});
    for (0..2) |_| {
        try testing.expect(!subject.isPrimed());
        try testing.expect(math.isNan(subject.value()));
        for (data.testInput(), data.expectedD40_LP10_VALUE()) |sample, expected| {
            const previous = subject.value();
            const primed = subject.isPrimed();
            try testing.expect(math.isNan(try subject.tryUpdate(math.nan(f64))));
            try testing.expectError(error.InvalidSample, subject.tryUpdate(math.inf(f64)));
            try testing.expectError(error.InvalidSample, subject.tryUpdate(-math.inf(f64)));
            try testing.expectError(error.NumericOverflow, subject.tryUpdate(1e308));
            try expectValue(subject.value(), previous);
            try testing.expectEqual(primed, subject.isPrimed());
            try expectValue(subject.update(sample), expected);
        }
        subject.reset();
    }
}

test "EvenBetterSinewave retains the normalized value on zero power" {
    var zero = try EvenBetterSinewave.init(.{});
    for (0..4) |_| try testing.expect(math.isNan(zero.update(0)));
    try testing.expectEqual(0, zero.update(0));

    // After the impulse decays, its squared amplitudes underflow to zero.
    var tiny = try EvenBetterSinewave.init(.{ .duration = 5, .smoothing_period = 2 });
    _ = tiny.update(1e-159);
    for (0..6) |_| _ = tiny.update(0);
    const previous = tiny.value();
    try testing.expect(math.isFinite(previous) and previous != 0);
    try testing.expectEqual(previous, tiny.update(0));
}

test "EvenBetterSinewave rejects invalid periods" {
    for ([_]f64{ math.nan(f64), math.inf(f64), -math.inf(f64) }) |period| {
        try testing.expectError(error.InvalidDuration, EvenBetterSinewave.init(.{ .duration = period }));
        try testing.expectError(error.InvalidSmoothingPeriod, EvenBetterSinewave.init(.{ .smoothing_period = period }));
    }
    try testing.expectError(error.InvalidDuration, EvenBetterSinewave.init(.{ .duration = 4.9 }));
    try testing.expectError(error.InvalidSmoothingPeriod, EvenBetterSinewave.init(.{ .smoothing_period = 1.9 }));
    try testing.expectError(error.UnresolvableCoefficients, EvenBetterSinewave.init(.{ .duration = 1e300 }));
    try testing.expectError(error.UnresolvableCoefficients, EvenBetterSinewave.init(.{ .smoothing_period = 1e300 }));
}

fn expectScalar(output: OutputArray, time: i64, expected: f64) !void {
    try testing.expectEqual(@as(usize, 1), output.len);
    const result = output.values[0].scalar;
    try testing.expectEqual(time, result.time);
    try expectValue(result.value, expected);
}

test "EvenBetterSinewave routes entity components and preserves timestamps" {
    var scalar = try EvenBetterSinewave.init(.{});
    var bar_close = try EvenBetterSinewave.init(.{});
    var bar_open = try EvenBetterSinewave.init(.{ .bar_component = .open });
    var quote_mid = try EvenBetterSinewave.init(.{});
    var quote_bid = try EvenBetterSinewave.init(.{ .quote_component = .bid });
    var trade_price = try EvenBetterSinewave.init(.{});
    var trade_volume = try EvenBetterSinewave.init(.{ .trade_component = .volume });
    var open_control = try EvenBetterSinewave.init(.{});
    const interface = bar_open.indicator();

    for (data.testInput(), data.testOpen(), data.testHigh(), data.testLow(), data.expectedD40_LP10_VALUE(), 0..) |sample, open, high, low, expected, i| {
        const time: i64 = @intCast(i);
        const bar = Bar{ .time = time, .open = open, .high = high, .low = low, .close = sample, .volume = 1000 };
        try expectScalar(scalar.updateScalar(&.{ .time = time, .value = sample }), time, expected);
        try expectScalar(bar_close.updateBar(&bar), time, expected);
        const mid_quote = Quote{ .time = time, .bid_price = sample - 1, .ask_price = sample + 1, .bid_size = 0, .ask_size = 0 };
        const bid_quote = Quote{ .time = time, .bid_price = sample, .ask_price = sample + 2, .bid_size = 0, .ask_size = 0 };
        try expectScalar(quote_mid.updateQuote(&mid_quote), time, expected);
        try expectScalar(quote_bid.updateQuote(&bid_quote), time, expected);
        try expectScalar(trade_price.updateTrade(&.{ .time = time, .price = sample, .volume = 10 }), time, expected);
        try expectScalar(trade_volume.updateTrade(&.{ .time = time, .price = 10, .volume = sample }), time, expected);
        try expectScalar(interface.updateBar(&bar), time, open_control.update(open));
    }
}

test "EvenBetterSinewave metadata and component mnemonics" {
    const cases = [_]struct { params: EvenBetterSinewaveParams, expected: []const u8 }{
        .{ .params = .{}, .expected = "ebs(40, 10)" },
        .{ .params = .{ .bar_component = .close, .quote_component = .mid, .trade_component = .price }, .expected = "ebs(40, 10)" },
        .{ .params = .{ .bar_component = .open }, .expected = "ebs(40, 10, o)" },
        .{ .params = .{ .quote_component = .bid }, .expected = "ebs(40, 10, b)" },
        .{ .params = .{ .trade_component = .volume }, .expected = "ebs(40, 10, v)" },
        .{ .params = .{ .bar_component = .open, .quote_component = .bid }, .expected = "ebs(40, 10, o, b)" },
        .{ .params = .{ .bar_component = .open, .trade_component = .volume }, .expected = "ebs(40, 10, o, v)" },
        .{ .params = .{ .quote_component = .bid, .trade_component = .volume }, .expected = "ebs(40, 10, b, v)" },
        .{
            .params = .{ .duration = 40.12345678901234, .smoothing_period = 10.12345678901234, .bar_component = .average, .quote_component = .weighted_mid, .trade_component = .volume },
            .expected = "ebs(40.12345678901234, 10.12345678901234, ohlc/4, (bas+abs)/(bs+as), v)",
        },
    };
    for (cases) |case| {
        const subject = try EvenBetterSinewave.init(case.params);
        var metadata: Metadata = undefined;
        subject.getMetadata(&metadata);
        try testing.expect(metadata.identifier == .even_better_sinewave);
        try testing.expectEqualStrings(case.expected, metadata.mnemonic);
        var storage: [128]u8 = undefined;
        try testing.expectEqualStrings(try std.fmt.bufPrint(&storage, "Even Better Sinewave (EBS) {s}", .{case.expected}), metadata.description);
        try testing.expectEqual(@as(usize, 1), metadata.outputs_len);
        const output = metadata.outputs_buf[0];
        try testing.expectEqual(@backingInt(EvenBetterSinewaveOutput.value), output.kind);
        try testing.expect(output.shape == .scalar);
        try testing.expectEqualStrings(case.expected, output.mnemonic);
    }
}
