const std = @import("std");
const math = std.math;

const entities = @import("entities");
const Bar = entities.Bar;
const Quote = entities.Quote;
const Trade = entities.Trade;
const Scalar = entities.Scalar;
const bar_component = entities.bar_component;
const quote_component = entities.quote_component;
const trade_component = entities.trade_component;
const adaptivity_mod = @import("../../core/adaptivity.zig");
const build_metadata_mod = @import("../../core/build_metadata.zig");
const component_triple_mnemonic_mod = @import("../../core/component_triple_mnemonic.zig");
const descriptor_mod = @import("../../core/descriptor.zig");
const identifier_mod = @import("../../core/identifier.zig");
const indicator_mod = @import("../../core/indicator.zig");
const input_requirement_mod = @import("../../core/input_requirement.zig");
const line_indicator_mod = @import("../../core/line_indicator.zig");
const metadata_mod = @import("../../core/metadata.zig");
const shape_mod = @import("../../core/outputs/shape.zig");
const pane_mod = @import("../../core/pane.zig");
const role_mod = @import("../../core/role.zig");
const volume_usage_mod = @import("../../core/volume_usage.zig");

const OutputArray = indicator_mod.OutputArray;
const LineIndicator = line_indicator_mod.LineIndicator;
const Identifier = identifier_mod.Identifier;
const Metadata = metadata_mod.Metadata;

const period_dx: f64 = 10.0;
const warmup_bars: usize = 0;
const default_period_min: f64 = 10.0;
const default_beta: f64 = 0.2;
const mnemonic_buffer_size: usize = 64;
const description_buffer_size: usize = 128;

pub const OneEuroFilterOutput = enum(u8) {
    value = 1,
};

pub const OneEuroFilterParams = struct {
    period_min: f64 = default_period_min,
    beta: f64 = default_beta,
    bar_component: ?bar_component.BarComponent = null,
    quote_component: ?quote_component.QuoteComponent = null,
    trade_component: ?trade_component.TradeComponent = null,
};

pub const Params = OneEuroFilterParams;

pub fn defaultParams() OneEuroFilterParams {
    return .{};
}

pub const Error = error{
    InvalidPeriodMin,
    InvalidBeta,
    InvalidSample,
    InvalidCutoff,
    NumericOverflow,
    MnemonicTooLong,
};

pub const OneEuroFilterState = struct {
    samples_seen: usize,
    previous_price: ?f64,
    smoothed_dx: f64,
    smoothed: f64,
    cutoff: ?f64,
    alpha: ?f64,
};

pub const ResolvedParams = struct {
    period_min: f64,
    beta: f64,
};

fn normalizeZero(number: f64) f64 {
    return if (number == 0.0) 0.0 else number;
}

pub fn mnemonic(storage: []u8, params: OneEuroFilterParams) Error![]const u8 {
    var triple_storage: [64]u8 = undefined;
    const suffix = component_triple_mnemonic_mod.componentTripleMnemonic(
        &triple_storage,
        params.bar_component orelse bar_component.default_bar_component,
        params.quote_component orelse quote_component.default_quote_component,
        params.trade_component orelse trade_component.default_trade_component,
    );
    return std.fmt.bufPrint(storage, "oef({d}, {d}{s})", .{
        normalizeZero(params.period_min),
        normalizeZero(params.beta),
        suffix,
    }) catch return error.MnemonicTooLong;
}

pub const formatMnemonic = mnemonic;

pub const OneEuroFilter = struct {
    line: LineIndicator,
    resolved: ResolvedParams,
    alpha_dx: f64,

    samples_seen: usize = 0,
    previous_price: ?f64 = null,
    smoothed_dx: f64 = 0.0,
    smoothed: f64 = math.nan(f64),
    current_value: f64 = math.nan(f64),
    cutoff: ?f64 = null,
    alpha: ?f64 = null,
    primed: bool = false,

    mnemonic_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_len: usize = 0,
    description_storage: [description_buffer_size]u8 = undefined,
    description_len: usize = 0,

    pub fn init(params: OneEuroFilterParams) Error!OneEuroFilter {
        if (!math.isFinite(params.period_min) or params.period_min <= 0.0) {
            return error.InvalidPeriodMin;
        }
        if (!math.isFinite(params.beta)) {
            return error.InvalidBeta;
        }

        var mnemonic_storage: [mnemonic_buffer_size]u8 = undefined;
        const mnemonic_slice = try mnemonic(&mnemonic_storage, params);
        const mnemonic_len = mnemonic_slice.len;

        var description_storage: [description_buffer_size]u8 = undefined;
        const description_slice = std.fmt.bufPrint(
            &description_storage,
            "One Euro filter {s}",
            .{mnemonic_slice},
        ) catch return error.MnemonicTooLong;
        const description_len = description_slice.len;

        return .{
            .line = LineIndicator.new(
                mnemonic_storage[0..mnemonic_len],
                description_storage[0..description_len],
                params.bar_component,
                params.quote_component,
                params.trade_component,
            ),
            .resolved = .{
                .period_min = params.period_min,
                .beta = params.beta,
            },
            .alpha_dx = 2.0 * math.pi / (4.0 * math.pi + period_dx),
            .samples_seen = 0,
            .previous_price = null,
            .smoothed_dx = 0.0,
            .smoothed = math.nan(f64),
            .current_value = math.nan(f64),
            .cutoff = null,
            .alpha = null,
            .primed = false,
            .mnemonic_storage = mnemonic_storage,
            .mnemonic_len = mnemonic_len,
            .description_storage = description_storage,
            .description_len = description_len,
        };
    }

    pub fn initDefault() Error!OneEuroFilter {
        return init(defaultParams());
    }

    pub fn deinit(self: *OneEuroFilter) void {
        _ = self;
    }

    pub fn fixSlices(self: *OneEuroFilter) void {
        self.line.mnemonic = self.mnemonic_storage[0..self.mnemonic_len];
        self.line.description = self.description_storage[0..self.description_len];
    }

    pub fn reset(self: *OneEuroFilter) void {
        self.samples_seen = 0;
        self.previous_price = null;
        self.smoothed_dx = 0.0;
        self.smoothed = math.nan(f64);
        self.current_value = math.nan(f64);
        self.cutoff = null;
        self.alpha = null;
        self.primed = false;
    }

    pub fn mnemonicText(self: *const OneEuroFilter) []const u8 {
        return self.mnemonic_storage[0..self.mnemonic_len];
    }

    pub fn descriptionText(self: *const OneEuroFilter) []const u8 {
        return self.description_storage[0..self.description_len];
    }

    pub fn parameters(self: *const OneEuroFilter) ResolvedParams {
        return self.resolved;
    }

    pub fn periodMin(self: *const OneEuroFilter) f64 {
        return self.resolved.period_min;
    }

    pub fn beta(self: *const OneEuroFilter) f64 {
        return self.resolved.beta;
    }

    pub fn alphaDx(self: *const OneEuroFilter) f64 {
        return self.alpha_dx;
    }

    pub fn warmupBars(self: *const OneEuroFilter) usize {
        _ = self;
        return warmup_bars;
    }

    pub fn samplesSeen(self: *const OneEuroFilter) usize {
        return self.samples_seen;
    }

    pub fn value(self: *const OneEuroFilter) f64 {
        return self.current_value;
    }

    pub fn isPrimed(self: *const OneEuroFilter) bool {
        return self.primed;
    }

    pub fn state(self: *const OneEuroFilter) OneEuroFilterState {
        return .{
            .samples_seen = self.samples_seen,
            .previous_price = self.previous_price,
            .smoothed_dx = self.smoothed_dx,
            .smoothed = self.smoothed,
            .cutoff = self.cutoff,
            .alpha = self.alpha,
        };
    }

    pub fn getMetadata(self: *const OneEuroFilter, out: *Metadata) void {
        const mnem = self.mnemonicText();
        const desc = self.descriptionText();
        build_metadata_mod.buildMetadata(
            out,
            .one_euro_filter,
            mnem,
            desc,
            &[_]build_metadata_mod.OutputText{
                .{ .mnemonic = mnem, .description = desc },
            },
        );
    }

    pub fn tryUpdate(self: *OneEuroFilter, sample: f64) Error!f64 {
        if (math.isInf(sample)) {
            return error.InvalidSample;
        }
        if (math.isNan(sample)) {
            return math.nan(f64);
        }

        if (self.previous_price == null) {
            self.previous_price = sample;
            self.smoothed_dx = 0.0;
            self.smoothed = sample;
            self.current_value = sample;
            self.cutoff = null;
            self.alpha = null;
            self.samples_seen = 1;
            self.primed = true;
            return sample;
        }

        const prior_price = self.previous_price.?;
        const diff = sample - prior_price;
        const smoothed_dx = self.alpha_dx * diff + (1.0 - self.alpha_dx) * self.smoothed_dx;
        const cutoff = self.resolved.period_min + self.resolved.beta * @abs(smoothed_dx);
        if (!math.isFinite(smoothed_dx) or !math.isFinite(cutoff) or cutoff <= 0.0) {
            return error.InvalidCutoff;
        }

        const alpha = 2.0 * math.pi / (4.0 * math.pi + cutoff);
        const smoothed = alpha * sample + (1.0 - alpha) * self.smoothed;
        if (!math.isFinite(smoothed)) {
            return error.NumericOverflow;
        }

        self.previous_price = sample;
        self.smoothed_dx = smoothed_dx;
        self.smoothed = smoothed;
        self.current_value = smoothed;
        self.cutoff = cutoff;
        self.alpha = alpha;
        self.samples_seen += 1;
        self.primed = true;

        return smoothed;
    }

    pub fn update(self: *OneEuroFilter, sample: f64) f64 {
        return self.tryUpdate(sample) catch @panic("OneEuroFilter.update: sample must be finite or NaN with positive cutoff");
    }

    pub fn updateScalar(self: *OneEuroFilter, sample: *const Scalar) OutputArray {
        const computed = self.update(sample.value);
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateBar(self: *OneEuroFilter, sample: *const Bar) OutputArray {
        const computed = self.update(self.line.extractBar(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateQuote(self: *OneEuroFilter, sample: *const Quote) OutputArray {
        const computed = self.update(self.line.extractQuote(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateTrade(self: *OneEuroFilter, sample: *const Trade) OutputArray {
        const computed = self.update(self.line.extractTrade(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn indicator(self: *OneEuroFilter) indicator_mod.Indicator {
        return .{
            .ptr = @ptrCast(self),
            .vtable = &vtable,
        };
    }

    const vtable = indicator_mod.Indicator.GenVTable(OneEuroFilter);
};

const testing = std.testing;
const testdata = @import("testdata.zig");

const fixture_tolerance: f64 = 1e-13;
const exact_tolerance: f64 = 1e-14;

const ReferenceCase = struct {
    period_min: f64,
    beta: f64,
    expected: [252]f64,
};

fn chronologicalOracle(prices: []const f64, period_min: f64, beta_value: f64, outputs: *[252]f64) void {
    if (prices.len == 0) return;
    const alpha_dx = 2.0 * math.pi / (4.0 * math.pi + 10.0);
    var smoothed_dx: f64 = 0.0;
    outputs[0] = prices[0];

    var bar_index: usize = 1;
    while (bar_index < prices.len) : (bar_index += 1) {
        const diff = prices[bar_index] - prices[bar_index - 1];
        smoothed_dx = alpha_dx * diff + (1.0 - alpha_dx) * smoothed_dx;
        const cutoff = period_min + beta_value * @abs(smoothed_dx);
        const alpha = 2.0 * math.pi / (4.0 * math.pi + cutoff);
        outputs[bar_index] = alpha * prices[bar_index] + (1.0 - alpha) * outputs[bar_index - 1];
    }
}

fn expectCloseOrNan(actual: f64, expected: f64, tolerance: f64) !void {
    if (math.isNan(expected)) {
        try testing.expect(math.isNan(actual));
        return;
    }
    try testing.expect(math.isFinite(actual));
    const scale = @max(1.0, @abs(expected));
    try testing.expect(@abs(actual - expected) <= tolerance * scale);
}

fn expectFloatIdenticalOrNan(left: f64, right: f64) !void {
    if (math.isNan(left) and math.isNan(right)) return;
    try testing.expectEqual(left, right);
}

fn expectStatesEqual(left: OneEuroFilterState, right: OneEuroFilterState) !void {
    try testing.expectEqual(left.samples_seen, right.samples_seen);
    try testing.expectEqual(left.previous_price, right.previous_price);
    try expectFloatIdenticalOrNan(left.smoothed_dx, right.smoothed_dx);
    try expectFloatIdenticalOrNan(left.smoothed, right.smoothed);
    try testing.expectEqual(left.cutoff, right.cutoff);
    try testing.expectEqual(left.alpha, right.alpha);
}

test "OneEuroFilter: matches all 12 reference fixtures and chronological oracle" {
    const input_close = testdata.testInput();
    const cases = [_]ReferenceCase{
        .{ .period_min = 2.0, .beta = 0.0, .expected = testdata.expectedPM2_B0() },
        .{ .period_min = 2.0, .beta = 0.2, .expected = testdata.expectedPM2_B0_2() },
        .{ .period_min = 2.0, .beta = 2.0, .expected = testdata.expectedPM2_B2() },
        .{ .period_min = 2.0, .beta = -0.2, .expected = testdata.expectedPM2_Bm0_2() },
        .{ .period_min = 10.0, .beta = 0.0, .expected = testdata.expectedPM10_B0() },
        .{ .period_min = 10.0, .beta = 0.2, .expected = testdata.expectedPM10_B0_2() },
        .{ .period_min = 10.0, .beta = 2.0, .expected = testdata.expectedPM10_B2() },
        .{ .period_min = 10.0, .beta = -0.2, .expected = testdata.expectedPM10_Bm0_2() },
        .{ .period_min = 30.0, .beta = 0.0, .expected = testdata.expectedPM30_B0() },
        .{ .period_min = 30.0, .beta = 0.2, .expected = testdata.expectedPM30_B0_2() },
        .{ .period_min = 30.0, .beta = 2.0, .expected = testdata.expectedPM30_B2() },
        .{ .period_min = 30.0, .beta = -0.2, .expected = testdata.expectedPM30_Bm0_2() },
    };

    for (cases) |rc| {
        var subject = try OneEuroFilter.init(.{
            .period_min = rc.period_min,
            .beta = rc.beta,
        });
        defer subject.deinit();
        subject.fixSlices();

        try testing.expectEqual(@as(usize, 0), subject.warmupBars());
        try testing.expect(!subject.isPrimed());
        try testing.expect(math.isNan(subject.value()));

        var exact_outputs: [252]f64 = undefined;
        chronologicalOracle(&input_close, rc.period_min, rc.beta, &exact_outputs);

        for (input_close, 0..) |price, bar_index| {
            const actual = subject.update(price);
            try testing.expect(subject.isPrimed());
            if (bar_index == 0) {
                try testing.expectEqual(price, actual);
            }
            try expectCloseOrNan(actual, rc.expected[bar_index], fixture_tolerance);
            try expectCloseOrNan(actual, exact_outputs[bar_index], exact_tolerance);
            try expectCloseOrNan(subject.value(), rc.expected[bar_index], fixture_tolerance);
        }
        try testing.expectEqual(@as(usize, 252), subject.samplesSeen());
    }
}

test "OneEuroFilter: mnemonics, metadata, and descriptor" {
    const MnemonicCase = struct {
        params: OneEuroFilterParams,
        want: []const u8,
    };
    const mnemonic_cases = [_]MnemonicCase{
        .{ .params = defaultParams(), .want = "oef(10, 0.2)" },
        .{ .params = .{ .period_min = 2.0, .beta = 0.0 }, .want = "oef(2, 0)" },
        .{ .params = .{ .period_min = 10.0, .beta = -0.0 }, .want = "oef(10, 0)" },
        .{ .params = .{ .period_min = 10.0, .beta = -0.2 }, .want = "oef(10, -0.2)" },
        .{ .params = .{ .period_min = 2.5, .beta = 0.2 }, .want = "oef(2.5, 0.2)" },
        .{
            .params = .{
                .period_min = 10.0,
                .beta = 0.2,
                .bar_component = bar_component.default_bar_component,
                .quote_component = quote_component.default_quote_component,
                .trade_component = trade_component.default_trade_component,
            },
            .want = "oef(10, 0.2)",
        },
        .{ .params = .{ .period_min = 10.0, .beta = 0.2, .bar_component = .median }, .want = "oef(10, 0.2, hl/2)" },
        .{ .params = .{ .period_min = 10.0, .beta = 0.2, .quote_component = .bid }, .want = "oef(10, 0.2, b)" },
        .{ .params = .{ .period_min = 10.0, .beta = 0.2, .trade_component = .volume }, .want = "oef(10, 0.2, v)" },
        .{ .params = .{ .period_min = 10.0, .beta = 0.2, .bar_component = .open, .quote_component = .bid }, .want = "oef(10, 0.2, o, b)" },
        .{ .params = .{ .period_min = 10.0, .beta = 0.2, .bar_component = .high, .trade_component = .volume }, .want = "oef(10, 0.2, h, v)" },
        .{ .params = .{ .period_min = 10.0, .beta = 0.2, .quote_component = .ask, .trade_component = .volume }, .want = "oef(10, 0.2, a, v)" },
        .{
            .params = .{
                .period_min = 30.0,
                .beta = -0.2,
                .bar_component = .average,
                .quote_component = .ask,
                .trade_component = .volume,
            },
            .want = "oef(30, -0.2, ohlc/4, a, v)",
        },
    };

    var storage: [64]u8 = undefined;
    for (mnemonic_cases) |mc| {
        const mnem = try mnemonic(&storage, mc.params);
        try testing.expectEqualStrings(mc.want, mnem);

        var ind = try OneEuroFilter.init(mc.params);
        defer ind.deinit();
        ind.fixSlices();
        var meta: Metadata = undefined;
        ind.getMetadata(&meta);
        try testing.expectEqualStrings(mc.want, meta.mnemonic);
    }

    var default_ind = try OneEuroFilter.initDefault();
    defer default_ind.deinit();
    default_ind.fixSlices();
    var meta: Metadata = undefined;
    default_ind.getMetadata(&meta);
    try testing.expectEqual(Identifier.one_euro_filter, meta.identifier);
    try testing.expectEqualStrings("oef(10, 0.2)", meta.mnemonic);
    try testing.expectEqualStrings("One Euro filter oef(10, 0.2)", meta.description);
    try testing.expectEqual(@as(usize, 1), meta.outputs_len);
    try testing.expectEqual(@intFromEnum(OneEuroFilterOutput.value), meta.outputs_buf[0].kind);
    try testing.expectEqual(shape_mod.Shape.scalar, meta.outputs_buf[0].shape);
    try testing.expectEqualStrings("oef(10, 0.2)", meta.outputs_buf[0].mnemonic);
    try testing.expectEqualStrings("One Euro filter oef(10, 0.2)", meta.outputs_buf[0].description);

    const descriptor = descriptor_mod.descriptorOf(.one_euro_filter) orelse return error.TestUnexpectedResult;
    try testing.expectEqualStrings("John Ehlers", descriptor.family);
    try testing.expectEqual(adaptivity_mod.Adaptivity.adaptive, descriptor.adaptivity);
    try testing.expectEqual(input_requirement_mod.InputRequirement.scalar_input, descriptor.input_requirement);
    try testing.expectEqual(volume_usage_mod.VolumeUsage.no_volume, descriptor.volume_usage);
    try testing.expectEqual(@as(usize, 1), descriptor.outputs.len);
    try testing.expectEqual(role_mod.Role.smoother, descriptor.outputs[0].role);
    try testing.expectEqual(pane_mod.Pane.price, descriptor.outputs[0].pane);
}

test "OneEuroFilter: entity routing parity" {
    const input_close = testdata.testInput();
    const input_high = testdata.testHigh();
    const input_low = testdata.testLow();
    const input_open = testdata.testOpen();
    const expected_default = testdata.expectedPM10_B0_2();

    var via_bar_close = try OneEuroFilter.initDefault();
    defer via_bar_close.deinit();
    via_bar_close.fixSlices();
    const bar_iface = via_bar_close.indicator();

    var via_bar_median = try OneEuroFilter.init(.{ .bar_component = .median });
    defer via_bar_median.deinit();
    via_bar_median.fixSlices();

    var via_bar_median_ref = try OneEuroFilter.initDefault();
    defer via_bar_median_ref.deinit();
    via_bar_median_ref.fixSlices();

    var via_scalar = try OneEuroFilter.initDefault();
    defer via_scalar.deinit();
    via_scalar.fixSlices();

    var via_quote = try OneEuroFilter.initDefault();
    defer via_quote.deinit();
    via_quote.fixSlices();

    var via_trade = try OneEuroFilter.initDefault();
    defer via_trade.deinit();
    via_trade.fixSlices();

    for (0..input_close.len) |bar_index| {
        const close_price = input_close[bar_index];
        const high_price = input_high[bar_index];
        const low_price = input_low[bar_index];
        const open_price = input_open[bar_index];

        const bar_entity = Bar{
            .time = @intCast(bar_index + 1),
            .open = open_price,
            .high = high_price,
            .low = low_price,
            .close = close_price,
            .volume = 1000.0,
        };
        const scalar_entity = Scalar{ .time = @intCast(bar_index + 1), .value = close_price };
        const quote_entity = Quote{
            .time = @intCast(bar_index + 1),
            .bid_price = close_price,
            .ask_price = close_price,
            .bid_size = 10.0,
            .ask_size = 10.0,
        };
        const trade_entity = Trade{
            .time = @intCast(bar_index + 1),
            .price = close_price,
            .volume = 50.0,
        };

        const bar_out = bar_iface.updateBar(&bar_entity).values[0].scalar;
        const scalar_out = via_scalar.updateScalar(&scalar_entity).values[0].scalar;
        const quote_out = via_quote.updateQuote(&quote_entity).values[0].scalar;
        const trade_out = via_trade.updateTrade(&trade_entity).values[0].scalar;

        try expectCloseOrNan(bar_out.value, expected_default[bar_index], fixture_tolerance);
        try expectCloseOrNan(bar_out.value, scalar_out.value, exact_tolerance);
        try expectCloseOrNan(quote_out.value, scalar_out.value, exact_tolerance);
        try expectCloseOrNan(trade_out.value, scalar_out.value, exact_tolerance);

        const bar_med_out = via_bar_median.updateBar(&bar_entity).values[0].scalar;
        const expected_med = via_bar_median_ref.update(0.5 * (high_price + low_price));
        try expectCloseOrNan(bar_med_out.value, expected_med, exact_tolerance);
    }
}

test "OneEuroFilter: edge branches, NaN/Inf atomicity, reset, and validation" {
    const input_close = testdata.testInput();
    const expected_default = testdata.expectedPM10_B0_2();

    try testing.expectError(error.InvalidPeriodMin, OneEuroFilter.init(.{ .period_min = 0.0 }));
    try testing.expectError(error.InvalidPeriodMin, OneEuroFilter.init(.{ .period_min = -0.001 }));
    try testing.expectError(error.InvalidPeriodMin, OneEuroFilter.init(.{ .period_min = -10.0 }));
    try testing.expectError(error.InvalidPeriodMin, OneEuroFilter.init(.{ .period_min = math.nan(f64) }));
    try testing.expectError(error.InvalidPeriodMin, OneEuroFilter.init(.{ .period_min = math.inf(f64) }));
    try testing.expectError(error.InvalidPeriodMin, OneEuroFilter.init(.{ .period_min = -math.inf(f64) }));

    try testing.expectError(error.InvalidBeta, OneEuroFilter.init(.{ .beta = math.nan(f64) }));
    try testing.expectError(error.InvalidBeta, OneEuroFilter.init(.{ .beta = math.inf(f64) }));
    try testing.expectError(error.InvalidBeta, OneEuroFilter.init(.{ .beta = -math.inf(f64) }));

    var zero_stream = try OneEuroFilter.initDefault();
    defer zero_stream.deinit();
    zero_stream.fixSlices();
    try testing.expectEqual(@as(f64, 0.0), zero_stream.update(0.0));
    try testing.expect(zero_stream.isPrimed());
    const step_response = zero_stream.update(10.0);
    try testing.expect(step_response > 0.0 and step_response < 10.0);

    var constant_stream = try OneEuroFilter.initDefault();
    defer constant_stream.deinit();
    constant_stream.fixSlices();
    for (0..30) |_| {
        try testing.expectEqual(@as(f64, 42.5), constant_stream.update(42.5));
    }

    var sharpening = try OneEuroFilter.init(.{ .period_min = 1.0, .beta = -2.0 });
    defer sharpening.deinit();
    sharpening.fixSlices();
    _ = sharpening.update(100.0);
    const snapshot_before_cutoff_fail = sharpening.state();
    try testing.expectError(error.InvalidCutoff, sharpening.tryUpdate(110.0));
    try expectStatesEqual(snapshot_before_cutoff_fail, sharpening.state());
    const recovered = sharpening.update(100.5);
    try testing.expect(recovered > 100.0 and recovered < 100.5);

    var subject = try OneEuroFilter.initDefault();
    defer subject.deinit();
    subject.fixSlices();

    for (input_close, 0..) |close_price, bar_index| {
        if (bar_index == 0 or bar_index == 1 or bar_index == 50 or bar_index == 150) {
            const before_state = subject.state();
            const nan_out = subject.update(math.nan(f64));
            try testing.expect(math.isNan(nan_out));
            try expectStatesEqual(before_state, subject.state());
        }
        const snapshot = subject.state();
        try testing.expectError(error.InvalidSample, subject.tryUpdate(math.inf(f64)));
        try testing.expectError(error.InvalidSample, subject.tryUpdate(-math.inf(f64)));
        try expectStatesEqual(snapshot, subject.state());

        try expectCloseOrNan(subject.update(close_price), expected_default[bar_index], fixture_tolerance);
    }

    subject.reset();
    var fresh = try OneEuroFilter.initDefault();
    defer fresh.deinit();
    fresh.fixSlices();

    try expectStatesEqual(fresh.state(), subject.state());
    try testing.expect(!subject.isPrimed());
    try testing.expect(math.isNan(subject.value()));
    for (input_close, 0..) |close_price, bar_index| {
        try expectCloseOrNan(subject.update(close_price), expected_default[bar_index], fixture_tolerance);
    }
}
