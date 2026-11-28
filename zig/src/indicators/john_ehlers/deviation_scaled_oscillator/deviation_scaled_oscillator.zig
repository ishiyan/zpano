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

const sqrt_two: f64 = @sqrt(2.0);
const mnemonic_buffer_size: usize = 64;
const description_buffer_size: usize = 128;

pub const DeviationScaledOscillatorOutput = enum(u8) {
    value = 1,
};

pub const DeviationScaledOscillatorParams = struct {
    period: i32 = 40,
    bar_component: ?bar_component.BarComponent = null,
    quote_component: ?quote_component.QuoteComponent = null,
    trade_component: ?trade_component.TradeComponent = null,
};

pub const Params = DeviationScaledOscillatorParams;

pub fn defaultParams() DeviationScaledOscillatorParams {
    return .{};
}

pub const Error = error{
    InvalidPeriod,
    UnstableCoefficients,
    InvalidSample,
    NumericOverflow,
    MnemonicTooLong,
    OutOfMemory,
};

pub const DeviationScaledOscillatorState = struct {
    zeros: f64,
    filtered: f64,
    rms: f64,
    scaled_filtered: f64,
    oscillator: f64,
};

pub const ResolvedParams = struct {
    period: usize,
};

const Coefficients = struct {
    c1: f64,
    c2: f64,
    c3: f64,
};

fn emptyState() DeviationScaledOscillatorState {
    const nan_value = math.nan(f64);
    return .{
        .zeros = nan_value,
        .filtered = nan_value,
        .rms = nan_value,
        .scaled_filtered = nan_value,
        .oscillator = nan_value,
    };
}

fn superSmootherCoefficients(period: usize) Error!Coefficients {
    const real_period: f64 = @floatFromInt(period);
    const angle = sqrt_two * math.pi / (0.5 * real_period);
    const a1 = @exp(-angle);
    const c2 = 2.0 * a1 * @cos(angle);
    const c3 = -a1 * a1;
    const c1 = 1.0 - c2 - c3;
    if (!(a1 > 0.0 and a1 < 1.0 and c1 > 0.0 and math.isFinite(c1) and math.isFinite(c2) and math.isFinite(c3))) {
        return error.UnstableCoefficients;
    }
    return .{ .c1 = c1, .c2 = c2, .c3 = c3 };
}

pub fn mnemonic(buffer: []u8, params: DeviationScaledOscillatorParams) Error![]const u8 {
    var triple_storage: [64]u8 = undefined;
    const suffix = component_triple_mnemonic_mod.componentTripleMnemonic(
        &triple_storage,
        params.bar_component orelse bar_component.default_bar_component,
        params.quote_component orelse quote_component.default_quote_component,
        params.trade_component orelse trade_component.default_trade_component,
    );
    return std.fmt.bufPrint(buffer, "dsosc({d}{s})", .{
        params.period,
        suffix,
    }) catch return error.MnemonicTooLong;
}

pub const formatMnemonic = mnemonic;

pub const DeviationScaledOscillator = struct {
    allocator: std.mem.Allocator,
    line: LineIndicator,
    resolved: ResolvedParams,
    c1: f64,
    c2: f64,
    c3: f64,

    filter_ring: []f64,
    filter_head: usize = 0,
    filter_count: usize = 0,
    samples_seen: usize = 0,
    previous_price: f64 = 0.0,
    two_bars_ago_price: f64 = 0.0,
    zeros1: f64 = 0.0,
    filt1: f64 = 0.0,
    filt2: f64 = 0.0,
    scaled: f64 = 0.0,
    current_value: f64 = math.nan(f64),
    state_snapshot: DeviationScaledOscillatorState = emptyState(),

    mnemonic_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_len: usize = 0,
    description_storage: [description_buffer_size]u8 = undefined,
    description_len: usize = 0,

    pub fn init(allocator: std.mem.Allocator, params: DeviationScaledOscillatorParams) Error!DeviationScaledOscillator {
        if (params.period < 1) {
            return error.InvalidPeriod;
        }
        const period_len: usize = @intCast(params.period);
        const coeffs = try superSmootherCoefficients(period_len);

        var mnemonic_storage: [mnemonic_buffer_size]u8 = undefined;
        const mnemonic_slice = try mnemonic(&mnemonic_storage, params);
        const mnemonic_len = mnemonic_slice.len;

        var description_storage: [description_buffer_size]u8 = undefined;
        const description_slice = std.fmt.bufPrint(
            &description_storage,
            "Deviation-Scaled Oscillator {s}",
            .{mnemonic_slice},
        ) catch return error.MnemonicTooLong;
        const description_len = description_slice.len;

        const filter_ring = allocator.alloc(f64, period_len) catch return error.OutOfMemory;
        @memset(filter_ring, 0.0);

        return .{
            .allocator = allocator,
            .line = LineIndicator.new(
                mnemonic_storage[0..mnemonic_len],
                description_storage[0..description_len],
                params.bar_component,
                params.quote_component,
                params.trade_component,
            ),
            .resolved = .{
                .period = period_len,
            },
            .c1 = coeffs.c1,
            .c2 = coeffs.c2,
            .c3 = coeffs.c3,
            .filter_ring = filter_ring,
            .filter_head = 0,
            .filter_count = 0,
            .samples_seen = 0,
            .previous_price = 0.0,
            .two_bars_ago_price = 0.0,
            .zeros1 = 0.0,
            .filt1 = 0.0,
            .filt2 = 0.0,
            .scaled = 0.0,
            .current_value = math.nan(f64),
            .state_snapshot = emptyState(),
            .mnemonic_storage = mnemonic_storage,
            .mnemonic_len = mnemonic_len,
            .description_storage = description_storage,
            .description_len = description_len,
        };
    }

    pub fn initDefault(allocator: std.mem.Allocator) Error!DeviationScaledOscillator {
        return init(allocator, defaultParams());
    }

    pub fn deinit(self: *DeviationScaledOscillator) void {
        self.allocator.free(self.filter_ring);
    }

    pub fn fixSlices(self: *DeviationScaledOscillator) void {
        self.line.mnemonic = self.mnemonic_storage[0..self.mnemonic_len];
        self.line.description = self.description_storage[0..self.description_len];
    }

    pub fn reset(self: *DeviationScaledOscillator) void {
        @memset(self.filter_ring, 0.0);
        self.filter_head = 0;
        self.filter_count = 0;
        self.samples_seen = 0;
        self.previous_price = 0.0;
        self.two_bars_ago_price = 0.0;
        self.zeros1 = 0.0;
        self.filt1 = 0.0;
        self.filt2 = 0.0;
        self.scaled = 0.0;
        self.current_value = math.nan(f64);
        self.state_snapshot = emptyState();
    }

    pub fn mnemonicText(self: *const DeviationScaledOscillator) []const u8 {
        return self.mnemonic_storage[0..self.mnemonic_len];
    }

    pub fn descriptionText(self: *const DeviationScaledOscillator) []const u8 {
        return self.description_storage[0..self.description_len];
    }

    pub fn parameters(self: *const DeviationScaledOscillator) ResolvedParams {
        return self.resolved;
    }

    pub fn period(self: *const DeviationScaledOscillator) usize {
        return self.resolved.period;
    }

    pub fn smoothPeriod(self: *const DeviationScaledOscillator) f64 {
        const real_period: f64 = @floatFromInt(self.resolved.period);
        return 0.5 * real_period;
    }

    pub fn warmupBars(self: *const DeviationScaledOscillator) usize {
        return self.resolved.period + 1;
    }

    pub fn samplesSeen(self: *const DeviationScaledOscillator) usize {
        return self.samples_seen;
    }

    pub fn value(self: *const DeviationScaledOscillator) f64 {
        return self.current_value;
    }

    pub fn isPrimed(self: *const DeviationScaledOscillator) bool {
        return self.filter_count == self.resolved.period;
    }

    pub fn state(self: *const DeviationScaledOscillator) DeviationScaledOscillatorState {
        return self.state_snapshot;
    }

    pub fn getMetadata(self: *const DeviationScaledOscillator, out: *Metadata) void {
        const mnem = self.mnemonicText();
        const desc = self.descriptionText();
        build_metadata_mod.buildMetadata(
            out,
            .deviation_scaled_oscillator,
            mnem,
            desc,
            &[_]build_metadata_mod.OutputText{
                .{ .mnemonic = mnem, .description = desc },
            },
        );
    }

    pub fn tryUpdate(self: *DeviationScaledOscillator, sample: f64) Error!f64 {
        if (math.isInf(sample)) {
            return error.InvalidSample;
        }
        if (math.isNan(sample)) {
            return math.nan(f64);
        }

        if (self.samples_seen == 0) {
            self.previous_price = sample;
            self.samples_seen = 1;
            self.current_value = math.nan(f64);
            return math.nan(f64);
        }
        if (self.samples_seen == 1) {
            self.two_bars_ago_price = self.previous_price;
            self.previous_price = sample;
            self.samples_seen = 2;
            self.current_value = math.nan(f64);
            return math.nan(f64);
        }

        const zeros = sample - self.two_bars_ago_price;
        const pair = zeros + self.zeros1;
        if (!(math.isFinite(zeros) and math.isFinite(pair))) {
            return error.NumericOverflow;
        }

        const filtered = self.c1 * pair / 2.0 + self.c2 * self.filt1 + self.c3 * self.filt2;
        if (!math.isFinite(filtered)) {
            return error.NumericOverflow;
        }

        const period_len = self.resolved.period;
        const real_period: f64 = @floatFromInt(period_len);
        var power: f64 = 0.0 + filtered * filtered;
        if (!math.isFinite(power)) {
            return error.NumericOverflow;
        }

        const prior_count = @min(self.filter_count, period_len - 1);
        var cursor = self.filter_head;
        for (0..prior_count) |_| {
            const entry = self.filter_ring[cursor];
            power = power + entry * entry;
            if (!math.isFinite(power)) {
                return error.NumericOverflow;
            }
            cursor = if (cursor == 0) period_len - 1 else cursor - 1;
        }

        const rms = @sqrt(power / real_period);
        var scaled = self.scaled;
        if (rms != 0.0) {
            scaled = filtered / rms;
        }
        if (!math.isFinite(scaled)) {
            return error.NumericOverflow;
        }

        const next_head: usize = if (self.filter_count == 0) 0 else (self.filter_head + 1) % period_len;
        const next_count: usize = if (self.filter_count < period_len) self.filter_count + 1 else period_len;
        const published_value: f64 = if (next_count == period_len) scaled else math.nan(f64);

        self.filter_ring[next_head] = filtered;
        self.filter_head = next_head;
        self.filter_count = next_count;
        self.two_bars_ago_price = self.previous_price;
        self.previous_price = sample;
        self.samples_seen += 1;
        self.zeros1 = zeros;
        self.filt2 = self.filt1;
        self.filt1 = filtered;
        self.scaled = scaled;
        self.current_value = published_value;
        self.state_snapshot = .{
            .zeros = zeros,
            .filtered = filtered,
            .rms = rms,
            .scaled_filtered = scaled,
            .oscillator = published_value,
        };

        return published_value;
    }

    pub fn update(self: *DeviationScaledOscillator, sample: f64) f64 {
        return self.tryUpdate(sample) catch @panic("DeviationScaledOscillator.update: sample must be finite or NaN without overflow");
    }

    pub fn updateScalar(self: *DeviationScaledOscillator, sample: *const Scalar) OutputArray {
        const computed = self.update(sample.value);
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateBar(self: *DeviationScaledOscillator, sample: *const Bar) OutputArray {
        const computed = self.update(self.line.extractBar(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateQuote(self: *DeviationScaledOscillator, sample: *const Quote) OutputArray {
        const computed = self.update(self.line.extractQuote(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateTrade(self: *DeviationScaledOscillator, sample: *const Trade) OutputArray {
        const computed = self.update(self.line.extractTrade(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn indicator(self: *DeviationScaledOscillator) indicator_mod.Indicator {
        return .{
            .ptr = @ptrCast(self),
            .vtable = &vtable,
        };
    }

    const vtable = indicator_mod.Indicator.GenVTable(DeviationScaledOscillator);
};

const testing = std.testing;
const testdata = @import("testdata.zig");

const fixture_tolerance: f64 = 5e-13;
const exact_tolerance: f64 = 1e-14;

const ReferenceCase = struct {
    period: i32,
    expected: [252]f64,
};

fn buildReferenceCases() [20]ReferenceCase {
    return .{
        .{ .period = 40, .expected = testdata.expectedP40() },
        .{ .period = 1, .expected = testdata.expectedP1() },
        .{ .period = 2, .expected = testdata.expectedP2() },
        .{ .period = 3, .expected = testdata.expectedP3() },
        .{ .period = 4, .expected = testdata.expectedP4() },
        .{ .period = 5, .expected = testdata.expectedP5() },
        .{ .period = 8, .expected = testdata.expectedP8() },
        .{ .period = 9, .expected = testdata.expectedP9() },
        .{ .period = 10, .expected = testdata.expectedP10() },
        .{ .period = 14, .expected = testdata.expectedP14() },
        .{ .period = 20, .expected = testdata.expectedP20() },
        .{ .period = 30, .expected = testdata.expectedP30() },
        .{ .period = 41, .expected = testdata.expectedP41() },
        .{ .period = 60, .expected = testdata.expectedP60() },
        .{ .period = 80, .expected = testdata.expectedP80() },
        .{ .period = 100, .expected = testdata.expectedP100() },
        .{ .period = 200, .expected = testdata.expectedP200() },
        .{ .period = 249, .expected = testdata.expectedP249() },
        .{ .period = 250, .expected = testdata.expectedP250() },
        .{ .period = 251, .expected = testdata.expectedP251() },
    };
}

fn expectCloseOrNan(actual: f64, expected: f64, tolerance: f64) !void {
    if (math.isNan(expected)) {
        try testing.expect(math.isNan(actual));
        return;
    }
    try testing.expect(!math.isNan(actual));
    const scale = @max(@abs(actual), @abs(expected));
    const allowed = @max(tolerance, tolerance * scale);
    try testing.expect(@abs(actual - expected) <= allowed);
}

fn expectExactOrNan(actual: f64, expected: f64) !void {
    if (math.isNan(expected)) {
        try testing.expect(math.isNan(actual));
    } else {
        try testing.expectEqual(expected, actual);
    }
}

fn expectStateEqual(actual: DeviationScaledOscillatorState, expected: DeviationScaledOscillatorState) !void {
    try expectExactOrNan(actual.zeros, expected.zeros);
    try expectExactOrNan(actual.filtered, expected.filtered);
    try expectExactOrNan(actual.rms, expected.rms);
    try expectExactOrNan(actual.scaled_filtered, expected.scaled_filtered);
    try expectExactOrNan(actual.oscillator, expected.oscillator);
}

test "DeviationScaledOscillator: matches all 20 reference cases across 252 bars" {
    const input_close = testdata.testInput();
    const cases = buildReferenceCases();

    for (cases) |case_item| {
        var instance = try DeviationScaledOscillator.init(testing.allocator, .{
            .period = case_item.period,
        });
        defer instance.deinit();
        instance.fixSlices();

        const period_len: usize = @intCast(case_item.period);
        const expected_warmup: usize = period_len + 1;
        try testing.expectEqual(period_len, instance.period());
        try testing.expectEqual(0.5 * @as(f64, @floatFromInt(period_len)), instance.smoothPeriod());
        try testing.expectEqual(expected_warmup, instance.warmupBars());
        try testing.expect(!instance.isPrimed());
        try testing.expect(math.isNan(instance.value()));

        for (input_close, 0..) |close_price, bar_index| {
            const actual = instance.update(close_price);
            try testing.expectEqual(bar_index >= expected_warmup, instance.isPrimed());
            try testing.expectEqual(bar_index + 1, instance.samplesSeen());
            try expectCloseOrNan(actual, case_item.expected[bar_index], fixture_tolerance);
            try expectCloseOrNan(instance.value(), case_item.expected[bar_index], fixture_tolerance);
        }
    }
}

test "DeviationScaledOscillator: mnemonic, metadata, and descriptor" {
    var storage: [64]u8 = undefined;
    try testing.expectEqualStrings("dsosc(40)", try mnemonic(&storage, .{}));
    try testing.expectEqualStrings(
        "dsosc(40)",
        try mnemonic(&storage, .{
            .period = 40,
            .bar_component = bar_component.default_bar_component,
            .quote_component = quote_component.default_quote_component,
            .trade_component = trade_component.default_trade_component,
        }),
    );
    try testing.expectEqualStrings("dsosc(14, hl/2)", try mnemonic(&storage, .{ .period = 14, .bar_component = .median }));
    try testing.expectEqualStrings("dsosc(14, b)", try mnemonic(&storage, .{ .period = 14, .quote_component = .bid }));
    try testing.expectEqualStrings("dsosc(14, v)", try mnemonic(&storage, .{ .period = 14, .trade_component = .volume }));
    try testing.expectEqualStrings(
        "dsosc(14, o, a)",
        try mnemonic(&storage, .{ .period = 14, .bar_component = .open, .quote_component = .ask }),
    );
    try testing.expectEqualStrings(
        "dsosc(14, hlc/3, v)",
        try mnemonic(&storage, .{ .period = 14, .bar_component = .typical, .trade_component = .volume }),
    );
    try testing.expectEqualStrings(
        "dsosc(14, (bas+abs)/(bs+as), v)",
        try mnemonic(&storage, .{ .period = 14, .quote_component = .weighted_mid, .trade_component = .volume }),
    );
    try testing.expectEqualStrings(
        "dsosc(14, hlcc/4, spread bp, v)",
        try mnemonic(&storage, .{ .period = 14, .bar_component = .weighted, .quote_component = .spread_bp, .trade_component = .volume }),
    );

    var instance = try DeviationScaledOscillator.initDefault(testing.allocator);
    defer instance.deinit();
    instance.fixSlices();

    try testing.expectEqual(@as(usize, 40), instance.period());
    try testing.expectEqual(@as(f64, 20.0), instance.smoothPeriod());

    var meta: Metadata = undefined;
    instance.getMetadata(&meta);
    try testing.expectEqual(Identifier.deviation_scaled_oscillator, meta.identifier);
    try testing.expectEqualStrings("dsosc(40)", meta.mnemonic);
    try testing.expectEqualStrings("Deviation-Scaled Oscillator dsosc(40)", meta.description);
    try testing.expectEqual(@as(usize, 1), meta.outputs_len);
    try testing.expectEqual(@intFromEnum(DeviationScaledOscillatorOutput.value), meta.outputs_buf[0].kind);
    try testing.expectEqual(shape_mod.Shape.scalar, meta.outputs_buf[0].shape);
    try testing.expectEqualStrings("dsosc(40)", meta.outputs_buf[0].mnemonic);
    try testing.expectEqualStrings("Deviation-Scaled Oscillator dsosc(40)", meta.outputs_buf[0].description);

    const desc = descriptor_mod.descriptorOf(.deviation_scaled_oscillator) orelse return error.TestUnexpectedResult;
    try testing.expectEqualStrings("John Ehlers", desc.family);
    try testing.expectEqual(adaptivity_mod.Adaptivity.adaptive, desc.adaptivity);
    try testing.expectEqual(input_requirement_mod.InputRequirement.scalar_input, desc.input_requirement);
    try testing.expectEqual(volume_usage_mod.VolumeUsage.no_volume, desc.volume_usage);
    try testing.expectEqual(@as(usize, 1), desc.outputs.len);
    try testing.expectEqual(shape_mod.Shape.scalar, desc.outputs[0].shape);
    try testing.expectEqual(role_mod.Role.oscillator, desc.outputs[0].role);
    try testing.expectEqual(pane_mod.Pane.own, desc.outputs[0].pane);
}

test "DeviationScaledOscillator: entity adapters and vtable match scalar stream" {
    const input_open = testdata.testOpen();
    const input_high = testdata.testHigh();
    const input_low = testdata.testLow();
    const input_close = testdata.testInput();

    var via_bar = try DeviationScaledOscillator.init(testing.allocator, .{ .bar_component = .open });
    defer via_bar.deinit();
    via_bar.fixSlices();

    var via_scalar = try DeviationScaledOscillator.initDefault(testing.allocator);
    defer via_scalar.deinit();
    via_scalar.fixSlices();

    var via_quote = try DeviationScaledOscillator.init(testing.allocator, .{ .quote_component = .mid });
    defer via_quote.deinit();
    via_quote.fixSlices();

    var via_trade = try DeviationScaledOscillator.init(testing.allocator, .{ .trade_component = .price });
    defer via_trade.deinit();
    via_trade.fixSlices();

    const bar_iface = via_bar.indicator();

    for (0..64) |bar_index| {
        const sample = input_open[bar_index];
        const bar_entity = Bar{
            .time = @intCast(bar_index + 1),
            .open = sample,
            .high = input_high[bar_index],
            .low = input_low[bar_index],
            .close = input_close[bar_index],
            .volume = 1000.0,
        };
        const scalar_entity = Scalar{ .time = @intCast(bar_index + 1), .value = sample };
        const quote_entity = Quote{
            .time = @intCast(bar_index + 1),
            .bid_price = sample - 0.25,
            .ask_price = sample + 0.25,
            .bid_size = 10.0,
            .ask_size = 10.0,
        };
        const trade_entity = Trade{
            .time = @intCast(bar_index + 1),
            .price = sample,
            .volume = 50.0,
        };

        const bar_out = bar_iface.updateBar(&bar_entity);
        const scalar_out = via_scalar.updateScalar(&scalar_entity);
        const quote_out = via_quote.updateQuote(&quote_entity);
        const trade_out = via_trade.updateTrade(&trade_entity);

        try expectCloseOrNan(bar_out.values[0].scalar.value, scalar_out.values[0].scalar.value, exact_tolerance);
        try expectCloseOrNan(quote_out.values[0].scalar.value, scalar_out.values[0].scalar.value, exact_tolerance);
        try expectCloseOrNan(trade_out.values[0].scalar.value, scalar_out.values[0].scalar.value, exact_tolerance);
    }
}

test "DeviationScaledOscillator: NaN skip, overflow transactionality, reset, zero-RMS guard, affine invariance, and invalid params" {
    const input_close = testdata.testInput();
    const expected_p10 = testdata.expectedP10();

    var subject = try DeviationScaledOscillator.init(testing.allocator, .{ .period = 10 });
    defer subject.deinit();
    subject.fixSlices();

    for (input_close, 0..) |close_price, bar_index| {
        if (bar_index == 0 or bar_index == 2 or bar_index == 11 or bar_index == 50) {
            const before = subject.state();
            const seen_before = subject.samplesSeen();
            try testing.expect(math.isNan(subject.update(math.nan(f64))));
            try expectStateEqual(subject.state(), before);
            try testing.expectEqual(seen_before, subject.samplesSeen());
        }
        try expectCloseOrNan(subject.update(close_price), expected_p10[bar_index], fixture_tolerance);
    }

    const snapshot = subject.state();
    try testing.expectError(error.InvalidSample, subject.tryUpdate(math.inf(f64)));
    try testing.expectError(error.InvalidSample, subject.tryUpdate(-math.inf(f64)));
    try expectStateEqual(subject.state(), snapshot);

    var overflow_probe = try DeviationScaledOscillator.initDefault(testing.allocator);
    defer overflow_probe.deinit();
    overflow_probe.fixSlices();
    _ = overflow_probe.update(-1e308);
    _ = overflow_probe.update(0.0);
    const overflow_snapshot = overflow_probe.state();
    try testing.expectError(error.NumericOverflow, overflow_probe.tryUpdate(1e308));
    try testing.expectEqual(@as(usize, 2), overflow_probe.samplesSeen());
    try expectStateEqual(overflow_probe.state(), overflow_snapshot);

    subject.reset();
    var fresh = try DeviationScaledOscillator.init(testing.allocator, .{ .period = 10 });
    defer fresh.deinit();
    fresh.fixSlices();

    try expectStateEqual(subject.state(), fresh.state());
    try testing.expect(!subject.isPrimed());
    try testing.expectEqual(@as(usize, 0), subject.samplesSeen());
    for (input_close, 0..) |close_price, bar_index| {
        try expectCloseOrNan(subject.update(close_price), expected_p10[bar_index], fixture_tolerance);
    }

    // Zero-RMS persistent ScaledFilt guard
    var zero_guard = try DeviationScaledOscillator.init(testing.allocator, .{ .period = 2 });
    defer zero_guard.deinit();
    zero_guard.fixSlices();
    for (0..4) |_| {
        _ = zero_guard.update(10.0);
    }
    zero_guard.scaled = -0.75;
    try testing.expectEqual(@as(f64, -0.75), zero_guard.update(10.0));
    try testing.expectEqual(@as(f64, 0.0), zero_guard.state().rms);
    try testing.expectEqual(@as(f64, -0.75), zero_guard.state().scaled_filtered);
    try testing.expectEqual(@as(f64, -0.75), zero_guard.state().oscillator);

    try testing.expectError(error.InvalidPeriod, DeviationScaledOscillator.init(testing.allocator, .{ .period = 0 }));
    try testing.expectError(error.InvalidPeriod, DeviationScaledOscillator.init(testing.allocator, .{ .period = -1 }));
    try testing.expectError(error.UnstableCoefficients, DeviationScaledOscillator.init(testing.allocator, .{ .period = math.maxInt(i32) }));
}
