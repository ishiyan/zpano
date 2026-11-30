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

const min_band_edge: f64 = 2.0;
const warmup_bars: usize = 3;
const peak_decay: f64 = 0.991;
const initial_peak: f64 = 0.0000001;
const mnemonic_buffer_size: usize = 64;
const description_buffer_size: usize = 128;

pub const UniversalOscillatorOutput = enum(u8) {
    value = 1,
};

pub const UniversalOscillatorParams = struct {
    band_edge: f64 = 20.0,
    bar_component: ?bar_component.BarComponent = null,
    quote_component: ?quote_component.QuoteComponent = null,
    trade_component: ?trade_component.TradeComponent = null,
};

pub const Params = UniversalOscillatorParams;

pub fn defaultParams() UniversalOscillatorParams {
    return .{};
}

pub const Error = error{
    InvalidBandEdge,
    InvalidSample,
    NumericOverflow,
    MnemonicTooLong,
};

pub const UniversalOscillatorState = struct {
    accepted_samples: usize,
    price_1: f64,
    price_2: f64,
    white_1: f64,
    filt_1: f64,
    filt_2: f64,
    peak: f64,
    universal: f64,
};

pub const ResolvedParams = struct {
    band_edge: f64,
};

fn normalizeZero(number: f64) f64 {
    return if (number == 0.0) 0.0 else number;
}

pub fn mnemonic(storage: []u8, params: UniversalOscillatorParams) Error![]const u8 {
    var triple_storage: [64]u8 = undefined;
    const suffix = component_triple_mnemonic_mod.componentTripleMnemonic(
        &triple_storage,
        params.bar_component orelse bar_component.default_bar_component,
        params.quote_component orelse quote_component.default_quote_component,
        params.trade_component orelse trade_component.default_trade_component,
    );
    return std.fmt.bufPrint(storage, "unosc({d}{s})", .{
        normalizeZero(params.band_edge),
        suffix,
    }) catch return error.MnemonicTooLong;
}

pub const formatMnemonic = mnemonic;

pub const UniversalOscillator = struct {
    line: LineIndicator,
    resolved: ResolvedParams,
    c1: f64,
    c2: f64,
    c3: f64,

    samples_seen: usize = 0,
    price_1: f64 = 0.0,
    price_2: f64 = 0.0,
    white_1: f64 = 0.0,
    filt_1: f64 = 0.0,
    filt_2: f64 = 0.0,
    peak: f64 = 0.0,
    universal: f64 = 0.0,
    current_value: f64 = math.nan(f64),

    mnemonic_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_len: usize = 0,
    description_storage: [description_buffer_size]u8 = undefined,
    description_len: usize = 0,

    pub fn init(params: UniversalOscillatorParams) Error!UniversalOscillator {
        if (!math.isFinite(params.band_edge) or params.band_edge < min_band_edge) {
            return error.InvalidBandEdge;
        }

        const angle = @sqrt(@as(f64, 2.0)) * math.pi / params.band_edge;
        const a1 = @exp(-angle);
        const c2 = 2.0 * a1 * @cos(angle);
        const c3 = -a1 * a1;
        const c1 = 1.0 - c2 - c3;
        if (!math.isFinite(c1) or !math.isFinite(c2) or !math.isFinite(c3)) {
            return error.InvalidBandEdge;
        }

        var mnemonic_storage: [mnemonic_buffer_size]u8 = undefined;
        const mnemonic_slice = try mnemonic(&mnemonic_storage, params);
        const mnemonic_len = mnemonic_slice.len;

        var description_storage: [description_buffer_size]u8 = undefined;
        const description_slice = std.fmt.bufPrint(
            &description_storage,
            "Universal Oscillator {s}",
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
            .resolved = .{ .band_edge = params.band_edge },
            .c1 = c1,
            .c2 = c2,
            .c3 = c3,
            .samples_seen = 0,
            .price_1 = 0.0,
            .price_2 = 0.0,
            .white_1 = 0.0,
            .filt_1 = 0.0,
            .filt_2 = 0.0,
            .peak = 0.0,
            .universal = 0.0,
            .current_value = math.nan(f64),
            .mnemonic_storage = mnemonic_storage,
            .mnemonic_len = mnemonic_len,
            .description_storage = description_storage,
            .description_len = description_len,
        };
    }

    pub fn initDefault() Error!UniversalOscillator {
        return init(defaultParams());
    }

    pub fn deinit(self: *UniversalOscillator) void {
        _ = self;
    }

    pub fn fixSlices(self: *UniversalOscillator) void {
        self.line.mnemonic = self.mnemonic_storage[0..self.mnemonic_len];
        self.line.description = self.description_storage[0..self.description_len];
    }

    pub fn reset(self: *UniversalOscillator) void {
        self.samples_seen = 0;
        self.price_1 = 0.0;
        self.price_2 = 0.0;
        self.white_1 = 0.0;
        self.filt_1 = 0.0;
        self.filt_2 = 0.0;
        self.peak = 0.0;
        self.universal = 0.0;
        self.current_value = math.nan(f64);
    }

    pub fn mnemonicText(self: *const UniversalOscillator) []const u8 {
        return self.mnemonic_storage[0..self.mnemonic_len];
    }

    pub fn descriptionText(self: *const UniversalOscillator) []const u8 {
        return self.description_storage[0..self.description_len];
    }

    pub fn parameters(self: *const UniversalOscillator) ResolvedParams {
        return self.resolved;
    }

    pub fn bandEdge(self: *const UniversalOscillator) f64 {
        return self.resolved.band_edge;
    }

    pub fn warmupBars(self: *const UniversalOscillator) usize {
        _ = self;
        return warmup_bars;
    }

    pub fn samplesSeen(self: *const UniversalOscillator) usize {
        return self.samples_seen;
    }

    pub fn value(self: *const UniversalOscillator) f64 {
        return self.current_value;
    }

    pub fn isPrimed(self: *const UniversalOscillator) bool {
        return self.samples_seen > warmup_bars;
    }

    pub fn state(self: *const UniversalOscillator) UniversalOscillatorState {
        return .{
            .accepted_samples = self.samples_seen,
            .price_1 = self.price_1,
            .price_2 = self.price_2,
            .white_1 = self.white_1,
            .filt_1 = self.filt_1,
            .filt_2 = self.filt_2,
            .peak = self.peak,
            .universal = self.universal,
        };
    }

    pub fn getMetadata(self: *const UniversalOscillator, out: *Metadata) void {
        const mnem = self.mnemonicText();
        const desc = self.descriptionText();
        build_metadata_mod.buildMetadata(
            out,
            .universal_oscillator,
            mnem,
            desc,
            &[_]build_metadata_mod.OutputText{
                .{ .mnemonic = mnem, .description = desc },
            },
        );
    }

    pub fn tryUpdate(self: *UniversalOscillator, sample: f64) Error!f64 {
        if (math.isInf(sample)) {
            return error.InvalidSample;
        }
        if (math.isNan(sample)) {
            return math.nan(f64);
        }

        var white: f64 = 0.0;
        if (self.samples_seen >= 2) {
            const difference = sample - self.price_2;
            if (!math.isFinite(difference)) {
                return error.NumericOverflow;
            }
            white = difference / 2.0;
        }

        var filtered: f64 = 0.0;
        if (self.samples_seen >= warmup_bars) {
            const white_sum = white + self.white_1;
            if (!math.isFinite(white_sum)) {
                return error.NumericOverflow;
            }
            filtered = self.c1 * white_sum / 2.0 + self.c2 * self.filt_1 + self.c3 * self.filt_2;
            if (!math.isFinite(filtered)) {
                return error.NumericOverflow;
            }
        }

        var next_peak: f64 = if (self.samples_seen == 0) initial_peak else peak_decay * self.peak;
        if (@abs(filtered) > next_peak) {
            next_peak = @abs(filtered);
        }
        if (!math.isFinite(next_peak)) {
            return error.NumericOverflow;
        }

        var next_universal: f64 = self.universal;
        if (next_peak != 0.0) {
            next_universal = filtered / next_peak;
            if (!math.isFinite(next_universal)) {
                return error.NumericOverflow;
            }
        }

        self.price_2 = self.price_1;
        self.price_1 = sample;
        self.white_1 = white;
        self.filt_2 = self.filt_1;
        self.filt_1 = filtered;
        self.peak = next_peak;
        self.universal = next_universal;
        self.samples_seen += 1;

        const published: f64 = if (self.samples_seen > warmup_bars) next_universal else math.nan(f64);
        self.current_value = published;

        return published;
    }

    pub fn update(self: *UniversalOscillator, sample: f64) f64 {
        return self.tryUpdate(sample) catch @panic("UniversalOscillator.update: sample must be finite or NaN without overflow");
    }

    pub fn updateScalar(self: *UniversalOscillator, sample: *const Scalar) OutputArray {
        const computed = self.update(sample.value);
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateBar(self: *UniversalOscillator, sample: *const Bar) OutputArray {
        const computed = self.update(self.line.extractBar(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateQuote(self: *UniversalOscillator, sample: *const Quote) OutputArray {
        const computed = self.update(self.line.extractQuote(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateTrade(self: *UniversalOscillator, sample: *const Trade) OutputArray {
        const computed = self.update(self.line.extractTrade(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn indicator(self: *UniversalOscillator) indicator_mod.Indicator {
        return .{
            .ptr = @ptrCast(self),
            .vtable = &vtable,
        };
    }

    const vtable = indicator_mod.Indicator.GenVTable(UniversalOscillator);
};

const testing = std.testing;
const testdata = @import("testdata.zig");

const fixture_tolerance: f64 = 5e-13;
const exact_tolerance: f64 = 1e-13;

const ReferenceCase = struct {
    band_edge_value: f64,
    expected: [252]f64,
};

fn buildReferenceCases() [12]ReferenceCase {
    return .{
        .{ .band_edge_value = 2.0, .expected = testdata.expectedBE2() },
        .{ .band_edge_value = 4.0, .expected = testdata.expectedBE4() },
        .{ .band_edge_value = 5.0, .expected = testdata.expectedBE5() },
        .{ .band_edge_value = 10.0, .expected = testdata.expectedBE10() },
        .{ .band_edge_value = 20.0, .expected = testdata.expectedBE20() },
        .{ .band_edge_value = 20.5, .expected = testdata.expectedBE20_5() },
        .{ .band_edge_value = 30.0, .expected = testdata.expectedBE30() },
        .{ .band_edge_value = 50.0, .expected = testdata.expectedBE50() },
        .{ .band_edge_value = 100.0, .expected = testdata.expectedBE100() },
        .{ .band_edge_value = 150.0, .expected = testdata.expectedBE150() },
        .{ .band_edge_value = 200.0, .expected = testdata.expectedBE200() },
        .{ .band_edge_value = 252.0, .expected = testdata.expectedBE252() },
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

test "UniversalOscillator: matches all 12 reference cases across 252 bars" {
    const input_close = testdata.testInput();
    const cases = buildReferenceCases();

    for (cases) |case_item| {
        var instance = try UniversalOscillator.init(.{ .band_edge = case_item.band_edge_value });
        defer instance.deinit();
        instance.fixSlices();

        try testing.expectEqual(@as(usize, 3), instance.warmupBars());
        try testing.expect(!instance.isPrimed());
        try testing.expect(math.isNan(instance.value()));

        for (input_close, 0..) |close_price, bar_index| {
            const actual = instance.update(close_price);
            try testing.expectEqual(bar_index + 1, instance.samplesSeen());
            if (bar_index < 3) {
                try testing.expect(!instance.isPrimed());
                try testing.expect(math.isNan(actual));
            } else {
                try testing.expect(instance.isPrimed());
                try testing.expect(actual >= -1.0 and actual <= 1.0);
            }
            try expectCloseOrNan(actual, case_item.expected[bar_index], fixture_tolerance);
            try expectCloseOrNan(instance.value(), case_item.expected[bar_index], fixture_tolerance);
        }
    }
}

test "UniversalOscillator: mnemonic, metadata, and descriptor" {
    var storage: [64]u8 = undefined;
    try testing.expectEqualStrings("unosc(20)", try mnemonic(&storage, .{}));
    try testing.expectEqualStrings("unosc(20.5)", try mnemonic(&storage, .{ .band_edge = 20.5 }));
    try testing.expectEqualStrings("unosc(30, o)", try mnemonic(&storage, .{ .band_edge = 30.0, .bar_component = .open }));
    try testing.expectEqualStrings("unosc(30, b)", try mnemonic(&storage, .{ .band_edge = 30.0, .quote_component = .bid }));
    try testing.expectEqualStrings("unosc(30, v)", try mnemonic(&storage, .{ .band_edge = 30.0, .trade_component = .volume }));
    try testing.expectEqualStrings(
        "unosc(30, hl/2, b)",
        try mnemonic(&storage, .{ .band_edge = 30.0, .bar_component = .median, .quote_component = .bid }),
    );
    try testing.expectEqualStrings(
        "unosc(30, hlc/3, v)",
        try mnemonic(&storage, .{ .band_edge = 30.0, .bar_component = .typical, .trade_component = .volume }),
    );
    try testing.expectEqualStrings(
        "unosc(30, a, v)",
        try mnemonic(&storage, .{ .band_edge = 30.0, .quote_component = .ask, .trade_component = .volume }),
    );
    try testing.expectEqualStrings(
        "unosc(30, ohlc/4, a, v)",
        try mnemonic(&storage, .{ .band_edge = 30.0, .bar_component = .average, .quote_component = .ask, .trade_component = .volume }),
    );

    var instance = try UniversalOscillator.initDefault();
    defer instance.deinit();
    instance.fixSlices();

    try testing.expectEqual(@as(f64, 20.0), instance.bandEdge());

    var meta: Metadata = undefined;
    instance.getMetadata(&meta);
    try testing.expectEqual(Identifier.universal_oscillator, meta.identifier);
    try testing.expectEqualStrings("unosc(20)", meta.mnemonic);
    try testing.expectEqualStrings("Universal Oscillator unosc(20)", meta.description);
    try testing.expectEqual(@as(usize, 1), meta.outputs_len);
    try testing.expectEqual(@intFromEnum(UniversalOscillatorOutput.value), meta.outputs_buf[0].kind);
    try testing.expectEqual(shape_mod.Shape.scalar, meta.outputs_buf[0].shape);
    try testing.expectEqualStrings("unosc(20)", meta.outputs_buf[0].mnemonic);

    const desc = descriptor_mod.descriptorOf(.universal_oscillator) orelse return error.TestUnexpectedResult;
    try testing.expectEqualStrings("John Ehlers", desc.family);
    try testing.expectEqual(adaptivity_mod.Adaptivity.static_, desc.adaptivity);
    try testing.expectEqual(input_requirement_mod.InputRequirement.scalar_input, desc.input_requirement);
    try testing.expectEqual(volume_usage_mod.VolumeUsage.no_volume, desc.volume_usage);
    try testing.expectEqual(@as(usize, 1), desc.outputs.len);
    try testing.expectEqual(role_mod.Role.bounded_oscillator, desc.outputs[0].role);
    try testing.expectEqual(pane_mod.Pane.own, desc.outputs[0].pane);
    try testing.expectEqual(shape_mod.Shape.scalar, desc.outputs[0].shape);
}

test "UniversalOscillator: entity adapters and vtable match scalar stream" {
    const input_open = testdata.testOpen();
    const input_high = testdata.testHigh();
    const input_low = testdata.testLow();
    const input_close = testdata.testInput();

    var via_bar = try UniversalOscillator.init(.{ .band_edge = 20.0, .bar_component = .open });
    defer via_bar.deinit();
    via_bar.fixSlices();

    var via_scalar = try UniversalOscillator.init(.{ .band_edge = 20.0 });
    defer via_scalar.deinit();
    via_scalar.fixSlices();

    var via_quote = try UniversalOscillator.init(.{ .band_edge = 20.0, .quote_component = .mid });
    defer via_quote.deinit();
    via_quote.fixSlices();

    var via_trade = try UniversalOscillator.init(.{ .band_edge = 20.0, .trade_component = .price });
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

        const bar_out = bar_iface.updateBar(&bar_entity).values[0].scalar;
        const scalar_out = via_scalar.updateScalar(&scalar_entity).values[0].scalar;
        const quote_out = via_quote.updateQuote(&quote_entity).values[0].scalar;
        const trade_out = via_trade.updateTrade(&trade_entity).values[0].scalar;

        try expectCloseOrNan(bar_out.value, scalar_out.value, exact_tolerance);
        try expectCloseOrNan(quote_out.value, scalar_out.value, exact_tolerance);
        try expectCloseOrNan(trade_out.value, scalar_out.value, exact_tolerance);
    }
}

test "UniversalOscillator: startup, invariants, NaN, Inf, overflow, reset, and validation" {
    const input_close = testdata.testInput();
    const cases = buildReferenceCases();

    var startup_ind = try UniversalOscillator.initDefault();
    defer startup_ind.deinit();
    for (0..3) |bar_index| {
        const out = startup_ind.update(input_close[bar_index]);
        try testing.expect(math.isNan(out));
        try testing.expectEqual(@as(f64, 0.0), startup_ind.state().filt_1);
        const expected_peak = 1e-7 * math.pow(f64, 0.991, @floatFromInt(bar_index));
        try testing.expect(@abs(startup_ind.state().peak - expected_peak) <= 1e-22);
    }
    const expected_white_bar_three = (input_close[2] - input_close[0]) / 2.0;
    try expectCloseOrNan(startup_ind.state().white_1, expected_white_bar_three, exact_tolerance);
    try testing.expect(math.isFinite(startup_ind.update(input_close[3])));
    try testing.expect(startup_ind.isPrimed());

    for (cases) |case_item| {
        var const_ind = try UniversalOscillator.init(.{ .band_edge = case_item.band_edge_value });
        defer const_ind.deinit();
        for (0..60) |step| {
            const out = const_ind.update(100.0);
            if (step < 3) {
                try testing.expect(math.isNan(out));
            } else {
                try testing.expectEqual(@as(f64, 0.0), out);
            }
        }
    }

    var underflow_guard_ind = try UniversalOscillator.initDefault();
    defer underflow_guard_ind.deinit();
    for (0..82000) |step| {
        const out = underflow_guard_ind.update(100.0);
        if (step >= 3) {
            try testing.expectEqual(@as(f64, 0.0), out);
        }
    }

    var base_ind = try UniversalOscillator.initDefault();
    defer base_ind.deinit();
    var shifted_ind = try UniversalOscillator.initDefault();
    defer shifted_ind.deinit();
    var negated_ind = try UniversalOscillator.initDefault();
    defer negated_ind.deinit();
    for (input_close) |price| {
        const base_out = base_ind.update(price);
        const shifted_out = shifted_ind.update(price + 500.0);
        const negated_out = negated_ind.update(-price);
        try expectCloseOrNan(shifted_out, base_out, 1e-11);
        try expectCloseOrNan(negated_out, -base_out, exact_tolerance);
    }

    var subject = try UniversalOscillator.initDefault();
    defer subject.deinit();
    var clean = try UniversalOscillator.initDefault();
    defer clean.deinit();

    for (0..40) |bar_index| {
        if (bar_index == 0 or bar_index == 2 or bar_index == 12) {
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

    const inf_snapshot = subject.state();
    try testing.expectError(error.InvalidSample, subject.tryUpdate(math.inf(f64)));
    try testing.expectEqual(inf_snapshot, subject.state());
    try testing.expectError(error.InvalidSample, subject.tryUpdate(-math.inf(f64)));
    try testing.expectEqual(inf_snapshot, subject.state());

    var diff_overflow = try UniversalOscillator.initDefault();
    defer diff_overflow.deinit();
    _ = diff_overflow.update(1e308);
    _ = diff_overflow.update(0.0);
    const diff_before = diff_overflow.state();
    try testing.expectError(error.NumericOverflow, diff_overflow.tryUpdate(-1e308));
    try testing.expectEqual(diff_before, diff_overflow.state());

    subject.reset();
    var fresh = try UniversalOscillator.initDefault();
    defer fresh.deinit();
    try testing.expectEqual(fresh.state(), subject.state());
    try testing.expect(!subject.isPrimed());
    try testing.expect(math.isNan(subject.value()));
    for (0..25) |bar_index| {
        try expectCloseOrNan(
            subject.update(input_close[bar_index]),
            fresh.update(input_close[bar_index]),
            exact_tolerance,
        );
    }

    for ([_]f64{ 0.0, 1.0, 1.999999, -10.0, math.nan(f64), math.inf(f64), -math.inf(f64) }) |bad_band_edge| {
        try testing.expectError(error.InvalidBandEdge, UniversalOscillator.init(.{ .band_edge = bad_band_edge }));
    }
}
