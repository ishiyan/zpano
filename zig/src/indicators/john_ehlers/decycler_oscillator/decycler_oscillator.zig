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

const two_pi: f64 = 2.0 * math.pi;
const sqrt_two: f64 = @sqrt(2.0);
const prime_count: usize = 3;
const min_period: f64 = 5.0;
const mnemonic_buffer_size: usize = 64;
const description_buffer_size: usize = 128;

pub const DecyclerOscillatorOutput = enum(u8) {
    value = 1,
};

pub const DecyclerOscillatorParams = struct {
    highpass_period1: f64 = 30.0,
    highpass_period2: f64 = 60.0,
    bar_component: ?bar_component.BarComponent = null,
    quote_component: ?quote_component.QuoteComponent = null,
    trade_component: ?trade_component.TradeComponent = null,
};

pub const Params = DecyclerOscillatorParams;

pub fn defaultParams() DecyclerOscillatorParams {
    return .{};
}

pub const Error = error{
    InvalidPeriod,
    UnstablePoles,
    InvalidSample,
    NumericOverflow,
    MnemonicTooLong,
};

pub const DecyclerOscillatorState = struct {
    accepted_samples: usize,
    high_pass1: f64,
    high_pass2: f64,
    value: f64,
};

pub const ResolvedParams = struct {
    highpass_period1: f64,
    highpass_period2: f64,
};

const StageCoefficients = struct {
    c0: f64,
    c1: f64,
    c2: f64,
};

fn normalizeZero(number: f64) f64 {
    return if (number == 0.0) 0.0 else number;
}

fn highPassAlpha(angle: f64) Error!f64 {
    const cosine = @cos(angle);
    const alpha_value = (cosine + @sin(angle) - 1.0) / cosine;
    if (!(alpha_value > 0.0 and alpha_value < 2.0 and math.isFinite(alpha_value))) {
        return error.UnstablePoles;
    }
    return alpha_value;
}

fn twoPoleCoefficients(period: f64) Error!StageCoefficients {
    const alpha_value = try highPassAlpha(two_pi / (sqrt_two * period));
    const pole = 1.0 - alpha_value;
    if (!(pole > 0.0 and pole < 1.0 and math.isFinite(pole))) {
        return error.UnstablePoles;
    }
    const half_complement = 1.0 - alpha_value / 2.0;
    return .{
        .c0 = half_complement * half_complement,
        .c1 = 2.0 * pole,
        .c2 = pole * pole,
    };
}

pub fn mnemonic(buffer: []u8, params: DecyclerOscillatorParams) Error![]const u8 {
    var triple_storage: [64]u8 = undefined;
    const suffix = component_triple_mnemonic_mod.componentTripleMnemonic(
        &triple_storage,
        params.bar_component orelse bar_component.default_bar_component,
        params.quote_component orelse quote_component.default_quote_component,
        params.trade_component orelse trade_component.default_trade_component,
    );
    return std.fmt.bufPrint(buffer, "dcclosc({d}, {d}{s})", .{
        normalizeZero(params.highpass_period1),
        normalizeZero(params.highpass_period2),
        suffix,
    }) catch return error.MnemonicTooLong;
}

pub const formatMnemonic = mnemonic;

pub const DecyclerOscillator = struct {
    line: LineIndicator,
    resolved: ResolvedParams,
    hp1_c0: f64,
    hp1_c1: f64,
    hp1_c2: f64,
    hp2_c0: f64,
    hp2_c1: f64,
    hp2_c2: f64,

    samples_seen: usize = 0,
    previous_close: f64 = 0.0,
    older_close: f64 = 0.0,
    hp1_lag1: f64 = 0.0,
    hp1_lag2: f64 = 0.0,
    hp2_lag1: f64 = 0.0,
    hp2_lag2: f64 = 0.0,
    internal_value: f64 = 0.0,
    current_value: f64 = math.nan(f64),

    mnemonic_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_len: usize = 0,
    description_storage: [description_buffer_size]u8 = undefined,
    description_len: usize = 0,

    pub fn init(params: DecyclerOscillatorParams) Error!DecyclerOscillator {
        if (!math.isFinite(params.highpass_period1) or params.highpass_period1 < min_period) {
            return error.InvalidPeriod;
        }
        if (!math.isFinite(params.highpass_period2) or params.highpass_period2 < min_period) {
            return error.InvalidPeriod;
        }

        const stage1 = try twoPoleCoefficients(params.highpass_period1);
        const stage2 = try twoPoleCoefficients(params.highpass_period2);

        var mnemonic_storage: [mnemonic_buffer_size]u8 = undefined;
        const mnemonic_slice = try mnemonic(&mnemonic_storage, params);
        const mnemonic_len = mnemonic_slice.len;

        var description_storage: [description_buffer_size]u8 = undefined;
        const description_slice = std.fmt.bufPrint(
            &description_storage,
            "Decycler Oscillator {s}",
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
                .highpass_period1 = params.highpass_period1,
                .highpass_period2 = params.highpass_period2,
            },
            .hp1_c0 = stage1.c0,
            .hp1_c1 = stage1.c1,
            .hp1_c2 = stage1.c2,
            .hp2_c0 = stage2.c0,
            .hp2_c1 = stage2.c1,
            .hp2_c2 = stage2.c2,
            .samples_seen = 0,
            .previous_close = 0.0,
            .older_close = 0.0,
            .hp1_lag1 = 0.0,
            .hp1_lag2 = 0.0,
            .hp2_lag1 = 0.0,
            .hp2_lag2 = 0.0,
            .internal_value = 0.0,
            .current_value = math.nan(f64),
            .mnemonic_storage = mnemonic_storage,
            .mnemonic_len = mnemonic_len,
            .description_storage = description_storage,
            .description_len = description_len,
        };
    }

    pub fn initDefault() Error!DecyclerOscillator {
        return init(defaultParams());
    }

    pub fn deinit(self: *DecyclerOscillator) void {
        _ = self;
    }

    pub fn fixSlices(self: *DecyclerOscillator) void {
        self.line.mnemonic = self.mnemonic_storage[0..self.mnemonic_len];
        self.line.description = self.description_storage[0..self.description_len];
    }

    pub fn reset(self: *DecyclerOscillator) void {
        self.samples_seen = 0;
        self.previous_close = 0.0;
        self.older_close = 0.0;
        self.hp1_lag1 = 0.0;
        self.hp1_lag2 = 0.0;
        self.hp2_lag1 = 0.0;
        self.hp2_lag2 = 0.0;
        self.internal_value = 0.0;
        self.current_value = math.nan(f64);
    }

    pub fn mnemonicText(self: *const DecyclerOscillator) []const u8 {
        return self.mnemonic_storage[0..self.mnemonic_len];
    }

    pub fn descriptionText(self: *const DecyclerOscillator) []const u8 {
        return self.description_storage[0..self.description_len];
    }

    pub fn parameters(self: *const DecyclerOscillator) ResolvedParams {
        return self.resolved;
    }

    pub fn highpassPeriod1(self: *const DecyclerOscillator) f64 {
        return self.resolved.highpass_period1;
    }

    pub fn highpassPeriod2(self: *const DecyclerOscillator) f64 {
        return self.resolved.highpass_period2;
    }

    pub fn warmupBars(self: *const DecyclerOscillator) usize {
        _ = self;
        return prime_count - 1;
    }

    pub fn samplesSeen(self: *const DecyclerOscillator) usize {
        return self.samples_seen;
    }

    pub fn value(self: *const DecyclerOscillator) f64 {
        return self.current_value;
    }

    pub fn isPrimed(self: *const DecyclerOscillator) bool {
        return self.samples_seen >= prime_count;
    }

    pub fn state(self: *const DecyclerOscillator) DecyclerOscillatorState {
        return .{
            .accepted_samples = self.samples_seen,
            .high_pass1 = self.hp1_lag1,
            .high_pass2 = self.hp2_lag1,
            .value = self.internal_value,
        };
    }

    pub fn getMetadata(self: *const DecyclerOscillator, out: *Metadata) void {
        const mnem = self.mnemonicText();
        const desc = self.descriptionText();
        build_metadata_mod.buildMetadata(
            out,
            .decycler_oscillator,
            mnem,
            desc,
            &[_]build_metadata_mod.OutputText{
                .{ .mnemonic = mnem, .description = desc },
            },
        );
    }

    pub fn tryUpdate(self: *DecyclerOscillator, sample: f64) Error!f64 {
        if (math.isInf(sample)) {
            return error.InvalidSample;
        }
        if (math.isNan(sample)) {
            return math.nan(f64);
        }

        const difference = sample - 2.0 * self.previous_close + self.older_close;
        const candidate_hp1 = self.hp1_c0 * difference + self.hp1_c1 * self.hp1_lag1 - self.hp1_c2 * self.hp1_lag2;
        const candidate_hp2 = self.hp2_c0 * difference + self.hp2_c1 * self.hp2_lag1 - self.hp2_c2 * self.hp2_lag2;
        const candidate_value = candidate_hp2 - candidate_hp1;
        if (!(math.isFinite(difference) and math.isFinite(candidate_hp1) and math.isFinite(candidate_hp2) and math.isFinite(candidate_value))) {
            return error.NumericOverflow;
        }

        self.older_close = self.previous_close;
        self.previous_close = sample;
        self.hp1_lag2 = self.hp1_lag1;
        self.hp1_lag1 = candidate_hp1;
        self.hp2_lag2 = self.hp2_lag1;
        self.hp2_lag1 = candidate_hp2;
        self.internal_value = candidate_value;
        self.samples_seen += 1;

        if (self.samples_seen >= prime_count) {
            self.current_value = candidate_value;
            return candidate_value;
        }

        self.current_value = math.nan(f64);
        return math.nan(f64);
    }

    pub fn update(self: *DecyclerOscillator, sample: f64) f64 {
        return self.tryUpdate(sample) catch @panic("DecyclerOscillator.update: sample must be finite or NaN without overflow");
    }

    pub fn updateScalar(self: *DecyclerOscillator, sample: *const Scalar) OutputArray {
        const computed = self.update(sample.value);
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateBar(self: *DecyclerOscillator, sample: *const Bar) OutputArray {
        const computed = self.update(self.line.extractBar(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateQuote(self: *DecyclerOscillator, sample: *const Quote) OutputArray {
        const computed = self.update(self.line.extractQuote(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateTrade(self: *DecyclerOscillator, sample: *const Trade) OutputArray {
        const computed = self.update(self.line.extractTrade(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn indicator(self: *DecyclerOscillator) indicator_mod.Indicator {
        return .{
            .ptr = @ptrCast(self),
            .vtable = &vtable,
        };
    }

    const vtable = indicator_mod.Indicator.GenVTable(DecyclerOscillator);
};

const testing = std.testing;
const testdata = @import("testdata.zig");

const fixture_tolerance: f64 = 5e-12;
const exact_tolerance: f64 = 1e-13;

const ReferenceCase = struct {
    period1: f64,
    period2: f64,
    expected: [252]f64,
};

fn buildReferenceCases() [12]ReferenceCase {
    return .{
        .{ .period1 = 30.0, .period2 = 60.0, .expected = testdata.expectedHP130_HP260_VALUE() },
        .{ .period1 = 10.0, .period2 = 20.0, .expected = testdata.expectedHP110_HP220_VALUE() },
        .{ .period1 = 20.0, .period2 = 40.0, .expected = testdata.expectedHP120_HP240_VALUE() },
        .{ .period1 = 20.0, .period2 = 60.0, .expected = testdata.expectedHP120_HP260_VALUE() },
        .{ .period1 = 40.0, .period2 = 80.0, .expected = testdata.expectedHP140_HP280_VALUE() },
        .{ .period1 = 60.0, .period2 = 120.0, .expected = testdata.expectedHP160_HP2120_VALUE() },
        .{ .period1 = 30.5, .period2 = 60.5, .expected = testdata.expectedHP130_5_HP260_5_VALUE() },
        .{ .period1 = 30.0, .period2 = 30.0, .expected = testdata.expectedHP130_HP230_VALUE() },
        .{ .period1 = 60.0, .period2 = 30.0, .expected = testdata.expectedHP160_HP230_VALUE() },
        .{ .period1 = 5.0, .period2 = 10.0, .expected = testdata.expectedHP15_HP210_VALUE() },
        .{ .period1 = 120.0, .period2 = 252.0, .expected = testdata.expectedHP1120_HP2252_VALUE() },
        .{ .period1 = 252.0, .period2 = 500.0, .expected = testdata.expectedHP1252_HP2500_VALUE() },
    };
}

fn expectCloseOrNan(actual: f64, expected: f64, tolerance: f64) !void {
    if (math.isNan(expected)) {
        try testing.expect(math.isNan(actual));
        return;
    }
    try testing.expect(!math.isNan(actual));
    try testing.expect(@abs(actual - expected) <= tolerance);
}

test "DecyclerOscillator: matches all 12 reference cases across 252 bars" {
    const input_close = testdata.testInput();
    const cases = buildReferenceCases();

    for (cases) |case_item| {
        var instance = try DecyclerOscillator.init(.{
            .highpass_period1 = case_item.period1,
            .highpass_period2 = case_item.period2,
        });
        defer instance.deinit();
        instance.fixSlices();

        try testing.expectEqual(@as(usize, 2), instance.warmupBars());
        try testing.expect(!instance.isPrimed());
        try testing.expect(math.isNan(instance.value()));

        for (input_close, 0..) |close_price, bar_index| {
            const actual = instance.update(close_price);
            try testing.expectEqual(bar_index >= 2, instance.isPrimed());
            try testing.expectEqual(bar_index + 1, instance.samplesSeen());
            try expectCloseOrNan(actual, case_item.expected[bar_index], fixture_tolerance);
            try expectCloseOrNan(instance.value(), case_item.expected[bar_index], fixture_tolerance);
        }
    }
}

test "DecyclerOscillator: mnemonic, metadata, and descriptor" {
    var storage: [64]u8 = undefined;
    try testing.expectEqualStrings("dcclosc(30, 60)", try mnemonic(&storage, .{}));
    try testing.expectEqualStrings("dcclosc(30.5, 60.5)", try mnemonic(&storage, .{ .highpass_period1 = 30.5, .highpass_period2 = 60.5 }));
    try testing.expectEqualStrings("dcclosc(30, 60, o)", try mnemonic(&storage, .{ .bar_component = .open }));
    try testing.expectEqualStrings("dcclosc(30, 60, b)", try mnemonic(&storage, .{ .quote_component = .bid }));
    try testing.expectEqualStrings("dcclosc(30, 60, v)", try mnemonic(&storage, .{ .trade_component = .volume }));
    try testing.expectEqualStrings(
        "dcclosc(30, 60, hl/2, b)",
        try mnemonic(&storage, .{ .bar_component = .median, .quote_component = .bid }),
    );
    try testing.expectEqualStrings(
        "dcclosc(30, 60, hlc/3, v)",
        try mnemonic(&storage, .{ .bar_component = .typical, .trade_component = .volume }),
    );
    try testing.expectEqualStrings(
        "dcclosc(30, 60, a, v)",
        try mnemonic(&storage, .{ .quote_component = .ask, .trade_component = .volume }),
    );
    try testing.expectEqualStrings(
        "dcclosc(30, 60, ohlc/4, a, v)",
        try mnemonic(&storage, .{ .bar_component = .average, .quote_component = .ask, .trade_component = .volume }),
    );

    var instance = try DecyclerOscillator.initDefault();
    defer instance.deinit();
    instance.fixSlices();

    var meta: Metadata = undefined;
    instance.getMetadata(&meta);
    try testing.expectEqual(Identifier.decycler_oscillator, meta.identifier);
    try testing.expectEqualStrings("dcclosc(30, 60)", meta.mnemonic);
    try testing.expectEqualStrings("Decycler Oscillator dcclosc(30, 60)", meta.description);
    try testing.expectEqual(@as(usize, 1), meta.outputs_len);
    try testing.expectEqual(@intFromEnum(DecyclerOscillatorOutput.value), meta.outputs_buf[0].kind);
    try testing.expectEqual(shape_mod.Shape.scalar, meta.outputs_buf[0].shape);
    try testing.expectEqualStrings("dcclosc(30, 60)", meta.outputs_buf[0].mnemonic);

    const desc = descriptor_mod.descriptorOf(.decycler_oscillator) orelse return error.TestUnexpectedResult;
    try testing.expectEqualStrings("John Ehlers", desc.family);
    try testing.expectEqual(adaptivity_mod.Adaptivity.static_, desc.adaptivity);
    try testing.expectEqual(input_requirement_mod.InputRequirement.scalar_input, desc.input_requirement);
    try testing.expectEqual(volume_usage_mod.VolumeUsage.no_volume, desc.volume_usage);
    try testing.expectEqual(@as(usize, 1), desc.outputs.len);
    try testing.expectEqual(shape_mod.Shape.scalar, desc.outputs[0].shape);
    try testing.expectEqual(role_mod.Role.oscillator, desc.outputs[0].role);
    try testing.expectEqual(pane_mod.Pane.own, desc.outputs[0].pane);
}

test "DecyclerOscillator: entity adapters and vtable match scalar stream" {
    const input_open = testdata.testOpen();
    const input_high = testdata.testHigh();
    const input_low = testdata.testLow();
    const input_close = testdata.testInput();

    var via_bar = try DecyclerOscillator.init(.{ .bar_component = .open });
    defer via_bar.deinit();
    via_bar.fixSlices();

    var via_scalar = try DecyclerOscillator.initDefault();
    defer via_scalar.deinit();
    via_scalar.fixSlices();

    var via_quote = try DecyclerOscillator.init(.{ .quote_component = .mid });
    defer via_quote.deinit();
    via_quote.fixSlices();

    var via_trade = try DecyclerOscillator.init(.{ .trade_component = .price });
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
            .volume = 25.0,
        };

        const bar_out = bar_iface.updateBar(&bar_entity).values[0].scalar;
        const scalar_out = via_scalar.updateScalar(&scalar_entity).values[0].scalar;
        const quote_out = via_quote.updateQuote(&quote_entity).values[0].scalar;
        const trade_out = via_trade.updateTrade(&trade_entity).values[0].scalar;

        try expectCloseOrNan(bar_out.value, scalar_out.value, exact_tolerance);
        try expectCloseOrNan(quote_out.value, scalar_out.value, exact_tolerance);
        try expectCloseOrNan(trade_out.value, scalar_out.value, exact_tolerance);
    }
}

test "DecyclerOscillator: equal periods, antisymmetry, scale equivariance, NaN, overflow, reset, validation" {
    const input_close = testdata.testInput();

    var equal_ind = try DecyclerOscillator.init(.{ .highpass_period1 = 30.0, .highpass_period2 = 30.0 });
    defer equal_ind.deinit();
    var normal_ind = try DecyclerOscillator.initDefault();
    defer normal_ind.deinit();
    var reverse_ind = try DecyclerOscillator.init(.{ .highpass_period1 = 60.0, .highpass_period2 = 30.0 });
    defer reverse_ind.deinit();
    var scaled_ind = try DecyclerOscillator.initDefault();
    defer scaled_ind.deinit();

    for (input_close) |close_price| {
        const equal_out = equal_ind.update(close_price);
        const normal_out = normal_ind.update(close_price);
        const reverse_out = reverse_ind.update(close_price);
        const scaled_out = scaled_ind.update(8.0 * close_price);

        try testing.expectEqual(@as(f64, 0.0), equal_ind.state().value);
        try testing.expectEqual(normal_ind.state().value, -reverse_ind.state().value);
        try expectCloseOrNan(scaled_ind.state().value, 8.0 * normal_ind.state().value, 1e-10);
        if (math.isNan(normal_out)) {
            try testing.expect(math.isNan(equal_out));
            try testing.expect(math.isNan(reverse_out));
            try testing.expect(math.isNan(scaled_out));
        } else {
            try testing.expectEqual(@as(f64, 0.0), equal_out);
            try testing.expectEqual(normal_out, -reverse_out);
            try expectCloseOrNan(scaled_out, 8.0 * normal_out, 1e-10);
        }
    }

    var subject = try DecyclerOscillator.initDefault();
    defer subject.deinit();
    var clean = try DecyclerOscillator.initDefault();
    defer clean.deinit();
    for (0..40) |bar_index| {
        if (bar_index == 0 or bar_index == 1 or bar_index == 2 or bar_index == 12) {
            const before_state = subject.state();
            const nan_out = subject.update(math.nan(f64));
            try testing.expect(math.isNan(nan_out));
            try testing.expectEqual(before_state, subject.state());
        }
        try expectCloseOrNan(
            subject.update(input_close[bar_index]),
            clean.update(input_close[bar_index]),
            exact_tolerance,
        );
    }

    const snapshot = subject.state();
    try testing.expectError(error.InvalidSample, subject.tryUpdate(math.inf(f64)));
    try testing.expectError(error.InvalidSample, subject.tryUpdate(-math.inf(f64)));
    try testing.expectEqual(snapshot, subject.state());

    var overflow_ind = try DecyclerOscillator.init(.{ .highpass_period1 = 5.0, .highpass_period2 = 10.0 });
    defer overflow_ind.deinit();
    _ = overflow_ind.update(1e308);
    const overflow_before = overflow_ind.state();
    try testing.expectError(error.NumericOverflow, overflow_ind.tryUpdate(1e308));
    try testing.expectEqual(overflow_before, overflow_ind.state());

    subject.reset();
    var fresh = try DecyclerOscillator.initDefault();
    defer fresh.deinit();
    try testing.expectEqual(fresh.state(), subject.state());
    try testing.expect(!subject.isPrimed());
    for (0..25) |bar_index| {
        try expectCloseOrNan(
            subject.update(input_close[bar_index]),
            fresh.update(input_close[bar_index]),
            exact_tolerance,
        );
    }

    try testing.expectError(error.InvalidPeriod, DecyclerOscillator.init(.{ .highpass_period1 = 4.0 }));
    try testing.expectError(error.InvalidPeriod, DecyclerOscillator.init(.{ .highpass_period1 = 4.999999 }));
    try testing.expectError(error.InvalidPeriod, DecyclerOscillator.init(.{ .highpass_period2 = 0.0 }));
    try testing.expectError(error.InvalidPeriod, DecyclerOscillator.init(.{ .highpass_period2 = -5.0 }));
    try testing.expectError(error.InvalidPeriod, DecyclerOscillator.init(.{ .highpass_period1 = math.nan(f64) }));
    try testing.expectError(error.InvalidPeriod, DecyclerOscillator.init(.{ .highpass_period2 = math.inf(f64) }));
    try testing.expectError(error.UnstablePoles, DecyclerOscillator.init(.{ .highpass_period1 = 1e300 }));
    try testing.expectError(error.UnstablePoles, DecyclerOscillator.init(.{ .highpass_period2 = 1e300 }));
}
