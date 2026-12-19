const std = @import("std");
const entities = @import("entities");
const build_metadata = @import("../../core/build_metadata.zig");
const componentTripleMnemonic = @import("../../core/component_triple_mnemonic.zig").componentTripleMnemonic;
const indicator_mod = @import("../../core/indicator.zig");
const LineIndicator = @import("../../core/line_indicator.zig").LineIndicator;
const Metadata = @import("../../core/metadata.zig").Metadata;
const output_metadata = @import("../../core/output_metadata.zig");
const math = std.math;
const bar_component = entities.bar_component;
const quote_component = entities.quote_component;
const trade_component = entities.trade_component;
const OutputArray = indicator_mod.OutputArray;

pub const Error = error{ InvalidLength, InvalidPeriod, InvalidDelta, InvalidSample, NumericOverflow, MnemonicTooLong, OutOfMemory };

/// The nine executable filter modes from Ehlers' article.
pub const SwissArmyKnifeFilterType = enum {
    ema,
    sma,
    gauss,
    butter,
    smooth,
    hp,
    two_pole_high_pass,
    bp,
    bs,

    pub fn asStr(self: SwissArmyKnifeFilterType) []const u8 {
        return switch (self) {
            .ema => "EMA",
            .sma => "SMA",
            .gauss => "Gauss",
            .butter => "Butter",
            .smooth => "Smooth",
            .hp => "HP",
            .two_pole_high_pass => "2PHP",
            .bp => "BP",
            .bs => "BS",
        };
    }

    pub fn fromStr(text: []const u8) ?SwissArmyKnifeFilterType {
        inline for (std.meta.tags(SwissArmyKnifeFilterType)) |mode| {
            if (std.mem.eql(u8, text, mode.asStr())) return mode;
        }
        return null;
    }
};

/// Output kinds for the Swiss Army Knife.
pub const SwissArmyKnifeOutput = enum(u8) {
    /// The filtered sample.
    value = 1,
};

/// Configuration for Ehlers' Swiss Army Knife (SAKN).
pub const SwissArmyKnifeParams = struct {
    filter_type: SwissArmyKnifeFilterType = .bp,
    /// Number of startup observations and, for SMA, the averaging length.
    n: usize = 0,
    /// Frequency coefficient period in bars. SMA and Smooth ignore it.
    period: f64 = 20.0,
    /// Relative bandwidth for BP and BS.
    delta: f64 = 0.1,
    /// Bar input component, defaulting to Close.
    bar_component: ?bar_component.BarComponent = null,
    /// Quote input component, defaulting to Mid.
    quote_component: ?quote_component.QuoteComponent = null,
    /// Trade input component, defaulting to Price.
    trade_component: ?trade_component.TradeComponent = null,
};

/// Returns the defaults from the MESA implementation.
pub fn defaultParams() SwissArmyKnifeParams {
    return .{};
}

/// Returns the mnemonic for this configuration.
pub fn mnemonic(storage: []u8, params: SwissArmyKnifeParams) Error![]const u8 {
    var triple_storage: [64]u8 = undefined;
    const suffix = componentTripleMnemonic(
        &triple_storage,
        params.bar_component orelse bar_component.default_bar_component,
        params.quote_component orelse quote_component.default_quote_component,
        params.trade_component orelse trade_component.default_trade_component,
    );
    if (params.period >= 1e6) {
        return std.fmt.bufPrint(storage, "sakn({s}, {d}, {e}, {d}{s})", .{
            params.filter_type.asStr(), params.n, params.period, params.delta, suffix,
        }) catch error.MnemonicTooLong;
    }
    return std.fmt.bufPrint(storage, "sakn({s}, {d}, {d}, {d}{s})", .{
        params.filter_type.asStr(), params.n, params.period, params.delta, suffix,
    }) catch error.MnemonicTooLong;
}

const Coefficients = struct {
    c0: f64 = 1.0,
    c1: f64 = 0.0,
    b0: f64 = 1.0,
    b1: f64 = 0.0,
    b2: f64 = 0.0,
    a1: f64 = 0.0,
    a2: f64 = 0.0,
};

fn filterCoefficients(params: SwissArmyKnifeParams) Coefficients {
    var c = Coefficients{};
    const angle = 2.0 * math.pi / params.period;
    switch (params.filter_type) {
        .ema, .hp => {
            const cosine = @cos(angle);
            const alpha = (cosine + @sin(angle) - 1.0) / cosine;
            c.a1 = 1.0 - alpha;
            if (params.filter_type == .ema) {
                c.b0 = alpha;
            } else {
                c.c0 = 1.0 - alpha / 2.0;
                c.b1 = -1.0;
            }
        },
        .sma => {
            c.b0 = 1.0 / @as(f64, @floatFromInt(params.n));
            c.c1 = c.b0;
            c.a1 = 1.0;
        },
        .gauss, .butter, .two_pole_high_pass => {
            const beta = (1.0 + math.sqrt2) * (1.0 - @cos(angle));
            const alpha = -beta + @sqrt(beta * beta + 2.0 * beta);
            c.a1 = 2.0 * (1.0 - alpha);
            c.a2 = -(1.0 - alpha) * (1.0 - alpha);
            switch (params.filter_type) {
                .gauss => c.c0 = alpha * alpha,
                .butter => {
                    c.c0 = alpha * alpha / 4.0;
                    c.b1 = 2.0;
                    c.b2 = 1.0;
                },
                .two_pole_high_pass => {
                    c.c0 = (1.0 - alpha / 2.0) * (1.0 - alpha / 2.0);
                    c.b1 = -2.0;
                    c.b2 = 1.0;
                },
                else => unreachable,
            }
        },
        .smooth => {
            c.c0 = 0.25;
            c.b1 = 2.0;
            c.b2 = 1.0;
        },
        .bp, .bs => {
            const beta = @cos(angle);
            const gamma = 1.0 / @cos(4.0 * math.pi * params.delta / params.period);
            const alpha = gamma - @sqrt(gamma * gamma - 1.0);
            c.a1 = beta * (1.0 + alpha);
            c.a2 = -alpha;
            if (params.filter_type == .bp) {
                c.c0 = (1.0 - alpha) / 2.0;
                c.b2 = -1.0;
            } else {
                c.c0 = (1.0 + alpha) / 2.0;
                c.b1 = -2.0 * beta;
                c.b2 = 1.0;
            }
        },
    }
    return c;
}

/// Streams one of Ehlers' nine filters using the source startup gate.
pub const SwissArmyKnife = struct {
    line: LineIndicator,
    allocator: std.mem.Allocator,
    filter_type: SwissArmyKnifeFilterType,
    n: usize,
    coefficients: Coefficients,
    history: []f64,
    write_index: usize = 0,
    remaining: usize,
    filtered: f64 = 0.0,
    previous_filtered: f64 = 0.0,
    current_value: f64 = math.nan(f64),

    mnemonic_storage: [output_metadata.max_mnemonic_len]u8 = undefined,
    mnemonic_len: usize = 0,
    description_storage: [output_metadata.max_description_len]u8 = undefined,
    description_len: usize = 0,

    pub fn init(allocator: std.mem.Allocator, params: SwissArmyKnifeParams) Error!SwissArmyKnife {
        if (params.filter_type == .sma and params.n == 0) return error.InvalidLength;
        if (!math.isFinite(params.period) or params.period <= 4.0) return error.InvalidPeriod;
        if (!(params.delta >= 0.05 and params.delta <= 0.5)) return error.InvalidDelta;
        var self = SwissArmyKnife{
            .line = LineIndicator.new("", "", params.bar_component, params.quote_component, params.trade_component),
            .allocator = allocator,
            .filter_type = params.filter_type,
            .n = params.n,
            .coefficients = filterCoefficients(params),
            .history = undefined,
            .remaining = params.n,
        };
        const text = try mnemonic(&self.mnemonic_storage, params);
        self.mnemonic_len = text.len;
        const description = std.fmt.bufPrint(&self.description_storage, "Swiss Army Knife (SAKN) {s}", .{text}) catch
            return error.MnemonicTooLong;
        self.description_len = description.len;
        self.history = try allocator.alloc(f64, @max(params.n, 2));
        @memset(self.history, 0.0);
        return self;
    }

    pub fn deinit(self: *SwissArmyKnife) void {
        self.allocator.free(self.history);
    }

    /// Rebinds the owned text slices after moving the indicator.
    pub fn fixSlices(self: *SwissArmyKnife) void {
        self.line.mnemonic = self.mnemonic_storage[0..self.mnemonic_len];
        self.line.description = self.description_storage[0..self.description_len];
    }

    /// Restores zero prehistory and restarts priming.
    pub fn reset(self: *SwissArmyKnife) void {
        @memset(self.history, 0.0);
        self.write_index = 0;
        self.remaining = self.n;
        self.filtered = 0.0;
        self.previous_filtered = 0.0;
        self.current_value = math.nan(f64);
    }

    pub fn warmupBars(self: *const SwissArmyKnife) usize {
        return self.n;
    }

    pub fn value(self: *const SwissArmyKnife) f64 {
        return self.current_value;
    }

    pub fn isPrimed(self: *const SwissArmyKnife) bool {
        return !math.isNan(self.current_value);
    }

    pub fn getMetadata(self: *const SwissArmyKnife, out: *Metadata) void {
        const text = self.mnemonic_storage[0..self.mnemonic_len];
        const description = self.description_storage[0..self.description_len];
        build_metadata.buildMetadata(out, .swiss_army_knife, text, description, &.{
            .{ .mnemonic = text, .description = description },
        });
    }

    /// Consumes a sample, skipping NaN and rejecting non-finite arithmetic.
    pub fn tryUpdate(self: *SwissArmyKnife, sample: f64) Error!f64 {
        if (math.isNan(sample)) return math.nan(f64);
        if (!math.isFinite(sample)) return error.InvalidSample;

        const length = self.history.len;
        const filtered = if (self.remaining > 0) switch (self.filter_type) {
            .hp, .two_pole_high_pass => 0.0,
            .smooth => self.filtered,
            else => sample,
        } else calculation: {
            const input1 = self.history[(self.write_index + length - 1) % length];
            const input2 = self.history[(self.write_index + length - 2) % length];
            const delayed = if (self.n == 0) sample else self.history[(self.write_index + length - self.n) % length];
            const c = self.coefficients;
            const candidate = c.c0 * (c.b0 * sample + c.b1 * input1 + c.b2 * input2) +
                c.a1 * self.filtered + c.a2 * self.previous_filtered - c.c1 * delayed;
            if (!math.isFinite(candidate)) return error.NumericOverflow;
            break :calculation candidate;
        };
        self.history[self.write_index] = sample;
        self.write_index = (self.write_index + 1) % length;
        self.previous_filtered = self.filtered;
        self.filtered = filtered;
        if (self.remaining > 0) {
            self.remaining -= 1;
            return math.nan(f64);
        }
        self.current_value = filtered;
        return filtered;
    }

    /// Consumes a sample and panics on invalid input or arithmetic.
    pub fn update(self: *SwissArmyKnife, sample: f64) f64 {
        return self.tryUpdate(sample) catch @panic("SwissArmyKnife.update: invalid sample or non-finite filter arithmetic");
    }

    pub fn updateScalar(self: *SwissArmyKnife, sample: *const entities.Scalar) OutputArray {
        return LineIndicator.wrapScalar(sample.time, self.update(sample.value));
    }

    pub fn updateBar(self: *SwissArmyKnife, sample: *const entities.Bar) OutputArray {
        return LineIndicator.wrapScalar(sample.time, self.update(self.line.extractBar(sample)));
    }

    pub fn updateQuote(self: *SwissArmyKnife, sample: *const entities.Quote) OutputArray {
        return LineIndicator.wrapScalar(sample.time, self.update(self.line.extractQuote(sample)));
    }

    pub fn updateTrade(self: *SwissArmyKnife, sample: *const entities.Trade) OutputArray {
        return LineIndicator.wrapScalar(sample.time, self.update(self.line.extractTrade(sample)));
    }

    pub fn indicator(self: *SwissArmyKnife) indicator_mod.Indicator {
        return .{ .ptr = @ptrCast(self), .vtable = &vtable };
    }

    const vtable = indicator_mod.Indicator.GenVTable(SwissArmyKnife);
};

const testing = std.testing;
const fixture = @import("testdata.zig");

fn expectValue(actual: f64, expected: f64) !void {
    if (math.isNan(expected)) {
        try testing.expect(math.isNan(actual));
    } else {
        try testing.expectApproxEqAbs(expected, actual, 3e-11 * @max(1.0, @abs(expected)));
    }
}

test "SwissArmyKnife matches all 36 fixtures and priming boundaries" {
    const cases = [_]struct {
        params: SwissArmyKnifeParams,
        expected: *const fn () [252]f64,
    }{
        .{ .params = .{ .filter_type = .ema, .n = 0, .period = 20.0, .delta = 0.1 }, .expected = &fixture.expectedTEMA_N0_P20_D0_1 },
        .{ .params = .{ .filter_type = .sma, .n = 20, .period = 20.0, .delta = 0.1 }, .expected = &fixture.expectedTSMA_N20_P20_D0_1 },
        .{ .params = .{ .filter_type = .gauss, .n = 0, .period = 20.0, .delta = 0.1 }, .expected = &fixture.expectedTGAUSS_N0_P20_D0_1 },
        .{ .params = .{ .filter_type = .butter, .n = 0, .period = 20.0, .delta = 0.1 }, .expected = &fixture.expectedTBUTTER_N0_P20_D0_1 },
        .{ .params = .{ .filter_type = .smooth, .n = 0, .period = 20.0, .delta = 0.1 }, .expected = &fixture.expectedTSMOOTH_N0_P20_D0_1 },
        .{ .params = .{ .filter_type = .hp, .n = 0, .period = 20.0, .delta = 0.1 }, .expected = &fixture.expectedTHP_N0_P20_D0_1 },
        .{ .params = .{ .filter_type = .two_pole_high_pass, .n = 0, .period = 20.0, .delta = 0.1 }, .expected = &fixture.expectedT2PHP_N0_P20_D0_1 },
        .{ .params = .{ .filter_type = .bp, .n = 0, .period = 20.0, .delta = 0.1 }, .expected = &fixture.expectedTBP_N0_P20_D0_1 },
        .{ .params = .{ .filter_type = .bs, .n = 0, .period = 20.0, .delta = 0.1 }, .expected = &fixture.expectedTBS_N0_P20_D0_1 },
        .{ .params = .{ .filter_type = .ema, .n = 0, .period = 5.0, .delta = 0.1 }, .expected = &fixture.expectedTEMA_N0_P5_D0_1 },
        .{ .params = .{ .filter_type = .gauss, .n = 0, .period = 5.0, .delta = 0.1 }, .expected = &fixture.expectedTGAUSS_N0_P5_D0_1 },
        .{ .params = .{ .filter_type = .butter, .n = 0, .period = 5.0, .delta = 0.1 }, .expected = &fixture.expectedTBUTTER_N0_P5_D0_1 },
        .{ .params = .{ .filter_type = .hp, .n = 0, .period = 5.0, .delta = 0.1 }, .expected = &fixture.expectedTHP_N0_P5_D0_1 },
        .{ .params = .{ .filter_type = .two_pole_high_pass, .n = 0, .period = 5.0, .delta = 0.1 }, .expected = &fixture.expectedT2PHP_N0_P5_D0_1 },
        .{ .params = .{ .filter_type = .bp, .n = 0, .period = 5.0, .delta = 0.1 }, .expected = &fixture.expectedTBP_N0_P5_D0_1 },
        .{ .params = .{ .filter_type = .bs, .n = 0, .period = 5.0, .delta = 0.1 }, .expected = &fixture.expectedTBS_N0_P5_D0_1 },
        .{ .params = .{ .filter_type = .ema, .n = 0, .period = 50.0, .delta = 0.1 }, .expected = &fixture.expectedTEMA_N0_P50_D0_1 },
        .{ .params = .{ .filter_type = .gauss, .n = 0, .period = 50.0, .delta = 0.1 }, .expected = &fixture.expectedTGAUSS_N0_P50_D0_1 },
        .{ .params = .{ .filter_type = .butter, .n = 0, .period = 50.0, .delta = 0.1 }, .expected = &fixture.expectedTBUTTER_N0_P50_D0_1 },
        .{ .params = .{ .filter_type = .hp, .n = 0, .period = 50.0, .delta = 0.1 }, .expected = &fixture.expectedTHP_N0_P50_D0_1 },
        .{ .params = .{ .filter_type = .two_pole_high_pass, .n = 0, .period = 50.0, .delta = 0.1 }, .expected = &fixture.expectedT2PHP_N0_P50_D0_1 },
        .{ .params = .{ .filter_type = .bp, .n = 0, .period = 50.0, .delta = 0.1 }, .expected = &fixture.expectedTBP_N0_P50_D0_1 },
        .{ .params = .{ .filter_type = .bs, .n = 0, .period = 50.0, .delta = 0.1 }, .expected = &fixture.expectedTBS_N0_P50_D0_1 },
        .{ .params = .{ .filter_type = .bp, .n = 0, .period = 20.0, .delta = 0.05 }, .expected = &fixture.expectedTBP_N0_P20_D0_05 },
        .{ .params = .{ .filter_type = .bs, .n = 0, .period = 20.0, .delta = 0.05 }, .expected = &fixture.expectedTBS_N0_P20_D0_05 },
        .{ .params = .{ .filter_type = .bp, .n = 0, .period = 20.0, .delta = 0.5 }, .expected = &fixture.expectedTBP_N0_P20_D0_5 },
        .{ .params = .{ .filter_type = .bs, .n = 0, .period = 20.0, .delta = 0.5 }, .expected = &fixture.expectedTBS_N0_P20_D0_5 },
        .{ .params = .{ .filter_type = .sma, .n = 1, .period = 20.0, .delta = 0.1 }, .expected = &fixture.expectedTSMA_N1_P20_D0_1 },
        .{ .params = .{ .filter_type = .sma, .n = 5, .period = 20.0, .delta = 0.1 }, .expected = &fixture.expectedTSMA_N5_P20_D0_1 },
        .{ .params = .{ .filter_type = .sma, .n = 251, .period = 20.0, .delta = 0.1 }, .expected = &fixture.expectedTSMA_N251_P20_D0_1 },
        .{ .params = .{ .filter_type = .sma, .n = 252, .period = 20.0, .delta = 0.1 }, .expected = &fixture.expectedTSMA_N252_P20_D0_1 },
        .{ .params = .{ .filter_type = .gauss, .n = 5, .period = 20.0, .delta = 0.1 }, .expected = &fixture.expectedTGAUSS_N5_P20_D0_1 },
        .{ .params = .{ .filter_type = .hp, .n = 5, .period = 20.0, .delta = 0.1 }, .expected = &fixture.expectedTHP_N5_P20_D0_1 },
        .{ .params = .{ .filter_type = .bp, .n = 5, .period = 20.0, .delta = 0.1 }, .expected = &fixture.expectedTBP_N5_P20_D0_1 },
        .{ .params = .{ .filter_type = .smooth, .n = 5, .period = 20.0, .delta = 0.1 }, .expected = &fixture.expectedTSMOOTH_N5_P20_D0_1 },
        .{ .params = .{ .filter_type = .bp, .n = 0, .period = 20.5, .delta = 0.1 }, .expected = &fixture.expectedTBP_N0_P20_5_D0_1 },
    };
    const close = fixture.testInput();
    for (cases) |case| {
        var filter = try SwissArmyKnife.init(testing.allocator, case.params);
        defer filter.deinit();
        try testing.expectEqual(case.params.n, filter.warmupBars());
        try testing.expect(!filter.isPrimed() and math.isNan(filter.value()));
        for (close, case.expected(), 0..) |sample, expected, i| {
            const actual = filter.update(sample);
            try expectValue(actual, expected);
            try expectValue(filter.value(), actual);
            try testing.expectEqual(i >= case.params.n, filter.isPrimed());
        }
    }
}

test "SwissArmyKnife skips NaN, rejects errors atomically, and resets" {
    var filter = try SwissArmyKnife.init(testing.allocator, .{ .filter_type = .sma, .n = 5 });
    defer filter.deinit();
    const close = fixture.testInput();
    const expected = fixture.expectedTSMA_N5_P20_D0_1();
    for (0..2) |_| {
        try testing.expect(!filter.isPrimed() and math.isNan(filter.value()));
        for (close, expected) |sample, target| {
            const last = filter.value();
            const primed = filter.isPrimed();
            try testing.expect(math.isNan(try filter.tryUpdate(math.nan(f64))));
            try testing.expectError(error.InvalidSample, filter.tryUpdate(math.inf(f64)));
            try testing.expectError(error.InvalidSample, filter.tryUpdate(-math.inf(f64)));
            try expectValue(filter.value(), last);
            try testing.expectEqual(primed, filter.isPrimed());
            try expectValue(filter.update(sample), target);
        }
        filter.reset();
    }

    var smooth = try SwissArmyKnife.init(testing.allocator, .{ .filter_type = .smooth });
    defer smooth.deinit();
    const last = smooth.update(1e308);
    for (0..2) |_| {
        try testing.expectError(error.NumericOverflow, smooth.tryUpdate(0.0));
        try testing.expectEqual(last, smooth.value());
    }
}

test "SwissArmyKnife metadata and component mnemonics" {
    const cases = [_]struct { bar: ?bar_component.BarComponent, quote: ?quote_component.QuoteComponent, trade: ?trade_component.TradeComponent, suffix: []const u8 }{
        .{ .bar = null, .quote = null, .trade = null, .suffix = "" },
        .{ .bar = .open, .quote = null, .trade = null, .suffix = ", o" },
        .{ .bar = null, .quote = .bid, .trade = null, .suffix = ", b" },
        .{ .bar = null, .quote = null, .trade = .volume, .suffix = ", v" },
        .{ .bar = .open, .quote = .bid, .trade = null, .suffix = ", o, b" },
        .{ .bar = .open, .quote = null, .trade = .volume, .suffix = ", o, v" },
        .{ .bar = null, .quote = .bid, .trade = .volume, .suffix = ", b, v" },
    };
    for (cases) |case| {
        const params = SwissArmyKnifeParams{
            .filter_type = .two_pole_high_pass,
            .n = 5,
            .period = 20.5,
            .bar_component = case.bar,
            .quote_component = case.quote,
            .trade_component = case.trade,
        };
        var filter = try SwissArmyKnife.init(testing.allocator, params);
        defer filter.deinit();
        filter.fixSlices();
        var text_storage: [64]u8 = undefined;
        var expected_storage: [64]u8 = undefined;
        var description_storage: [128]u8 = undefined;
        const expected = try std.fmt.bufPrint(&expected_storage, "sakn(2PHP, 5, 20.5, 0.1{s})", .{case.suffix});
        const description = try std.fmt.bufPrint(&description_storage, "Swiss Army Knife (SAKN) {s}", .{expected});
        try testing.expectEqualStrings(expected, try mnemonic(&text_storage, params));
        var metadata: Metadata = undefined;
        filter.getMetadata(&metadata);
        try testing.expectEqual(.swiss_army_knife, metadata.identifier);
        try testing.expectEqualStrings(expected, metadata.mnemonic);
        try testing.expectEqualStrings(description, metadata.description);
        try testing.expectEqual(@as(usize, 1), metadata.outputs_len);
        try testing.expectEqual(@backingInt(SwissArmyKnifeOutput.value), metadata.outputs_buf[0].kind);
        try testing.expectEqual(.scalar, metadata.outputs_buf[0].shape);
        try testing.expectEqualStrings(expected, metadata.outputs_buf[0].mnemonic);
    }
}

test "SwissArmyKnife routes entity components and timestamps" {
    const params = SwissArmyKnifeParams{
        .filter_type = .gauss,
        .n = 5,
        .period = 20.5,
        .delta = 0.05,
        .bar_component = .open,
        .quote_component = .bid,
        .trade_component = .volume,
    };
    var reference = try SwissArmyKnife.init(testing.allocator, params);
    defer reference.deinit();
    var bar = try SwissArmyKnife.init(testing.allocator, params);
    defer bar.deinit();
    var quote = try SwissArmyKnife.init(testing.allocator, params);
    defer quote.deinit();
    var trade = try SwissArmyKnife.init(testing.allocator, params);
    defer trade.deinit();
    for (fixture.testInput(), fixture.testOpen(), fixture.testHigh(), fixture.testLow(), 0..) |close, open, high, low, i| {
        const time: i64 = @intCast(1000 + i);
        const expected = reference.updateScalar(&.{ .time = time, .value = open }).values[0].scalar;
        const outputs = [_]OutputArray{
            bar.updateBar(&.{ .time = time, .open = open, .high = high, .low = low, .close = close, .volume = 1000 }),
            quote.updateQuote(&.{ .time = time, .bid_price = open, .ask_price = high, .bid_size = 1, .ask_size = 1 }),
            trade.updateTrade(&.{ .time = time, .price = close, .volume = open }),
        };
        for (outputs) |output| {
            try testing.expectEqual(@as(usize, 1), output.len);
            try testing.expectEqual(time, output.values[0].scalar.time);
            try expectValue(output.values[0].scalar.value, expected.value);
        }
    }
}
