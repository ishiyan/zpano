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

const min_band_edge: f64 = 1.0;
const derivative_lag: usize = 2;
const rms_length: usize = 50;
const warmup_bars: usize = 51;
const mnemonic_buffer_size: usize = 64;
const description_buffer_size: usize = 128;

pub const ElegantOscillatorOutput = enum(u8) {
    value = 1,
};

pub const ElegantOscillatorParams = struct {
    band_edge: f64 = 20.0,
    bar_component: ?bar_component.BarComponent = null,
    quote_component: ?quote_component.QuoteComponent = null,
    trade_component: ?trade_component.TradeComponent = null,
};

pub const Params = ElegantOscillatorParams;

pub fn defaultParams() ElegantOscillatorParams {
    return .{};
}

pub const Error = error{
    InvalidBandEdge,
    InvalidSample,
    NumericOverflow,
    MnemonicTooLong,
};

pub const ElegantOscillatorState = struct {
    accepted_samples: usize,
    price_1: f64,
    price_2: f64,
    rms_count: usize,
    rms_next: usize,
    squares: [rms_length]f64,
    ifish_1: f64,
    ss_1: f64,
    ss_2: f64,
    derivative: f64,
    rms: f64,
    normalized_derivative: f64,
    inverse_fisher: f64,
    super_smoother: f64,
};

pub const ResolvedParams = struct {
    band_edge: f64,
};

fn normalizeZero(number: f64) f64 {
    return if (number == 0.0) 0.0 else number;
}

pub fn mnemonic(storage: []u8, params: ElegantOscillatorParams) Error![]const u8 {
    var triple_storage: [64]u8 = undefined;
    const suffix = component_triple_mnemonic_mod.componentTripleMnemonic(
        &triple_storage,
        params.bar_component orelse bar_component.default_bar_component,
        params.quote_component orelse quote_component.default_quote_component,
        params.trade_component orelse trade_component.default_trade_component,
    );
    return std.fmt.bufPrint(storage, "elosc({d}{s})", .{
        normalizeZero(params.band_edge),
        suffix,
    }) catch return error.MnemonicTooLong;
}

pub const formatMnemonic = mnemonic;

pub const ElegantOscillator = struct {
    line: LineIndicator,
    resolved: ResolvedParams,
    c1: f64,
    c2: f64,
    c3: f64,

    samples_seen: usize = 0,
    price_1: f64 = 0.0,
    price_2: f64 = 0.0,
    squares: [rms_length]f64 = @splat(0.0),
    rms_count: usize = 0,
    rms_next: usize = 0,
    ifish_1: f64 = 0.0,
    ss_1: f64 = 0.0,
    ss_2: f64 = 0.0,
    derivative: f64 = math.nan(f64),
    rms: f64 = math.nan(f64),
    normalized_derivative: f64 = 0.0,
    inverse_fisher: f64 = 0.0,
    super_smoother: f64 = 0.0,
    current_value: f64 = math.nan(f64),

    mnemonic_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_len: usize = 0,
    description_storage: [description_buffer_size]u8 = undefined,
    description_len: usize = 0,

    pub fn init(params: ElegantOscillatorParams) Error!ElegantOscillator {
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
            "Elegant Oscillator {s}",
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
            .squares = @splat(0.0),
            .rms_count = 0,
            .rms_next = 0,
            .ifish_1 = 0.0,
            .ss_1 = 0.0,
            .ss_2 = 0.0,
            .derivative = math.nan(f64),
            .rms = math.nan(f64),
            .normalized_derivative = 0.0,
            .inverse_fisher = 0.0,
            .super_smoother = 0.0,
            .current_value = math.nan(f64),
            .mnemonic_storage = mnemonic_storage,
            .mnemonic_len = mnemonic_len,
            .description_storage = description_storage,
            .description_len = description_len,
        };
    }

    pub fn initDefault() Error!ElegantOscillator {
        return init(defaultParams());
    }

    pub fn deinit(self: *ElegantOscillator) void {
        _ = self;
    }

    pub fn fixSlices(self: *ElegantOscillator) void {
        self.line.mnemonic = self.mnemonic_storage[0..self.mnemonic_len];
        self.line.description = self.description_storage[0..self.description_len];
    }

    pub fn reset(self: *ElegantOscillator) void {
        self.samples_seen = 0;
        self.price_1 = 0.0;
        self.price_2 = 0.0;
        self.squares = @splat(0.0);
        self.rms_count = 0;
        self.rms_next = 0;
        self.ifish_1 = 0.0;
        self.ss_1 = 0.0;
        self.ss_2 = 0.0;
        self.derivative = math.nan(f64);
        self.rms = math.nan(f64);
        self.normalized_derivative = 0.0;
        self.inverse_fisher = 0.0;
        self.super_smoother = 0.0;
        self.current_value = math.nan(f64);
    }

    pub fn mnemonicText(self: *const ElegantOscillator) []const u8 {
        return self.mnemonic_storage[0..self.mnemonic_len];
    }

    pub fn descriptionText(self: *const ElegantOscillator) []const u8 {
        return self.description_storage[0..self.description_len];
    }

    pub fn parameters(self: *const ElegantOscillator) ResolvedParams {
        return self.resolved;
    }

    pub fn bandEdge(self: *const ElegantOscillator) f64 {
        return self.resolved.band_edge;
    }

    pub fn warmupBars(self: *const ElegantOscillator) usize {
        _ = self;
        return warmup_bars;
    }

    pub fn samplesSeen(self: *const ElegantOscillator) usize {
        return self.samples_seen;
    }

    pub fn value(self: *const ElegantOscillator) f64 {
        return self.current_value;
    }

    pub fn isPrimed(self: *const ElegantOscillator) bool {
        return self.samples_seen > warmup_bars;
    }

    pub fn state(self: *const ElegantOscillator) ElegantOscillatorState {
        return .{
            .accepted_samples = self.samples_seen,
            .price_1 = self.price_1,
            .price_2 = self.price_2,
            .rms_count = self.rms_count,
            .rms_next = self.rms_next,
            .squares = self.squares,
            .ifish_1 = self.ifish_1,
            .ss_1 = self.ss_1,
            .ss_2 = self.ss_2,
            .derivative = self.derivative,
            .rms = self.rms,
            .normalized_derivative = self.normalized_derivative,
            .inverse_fisher = self.inverse_fisher,
            .super_smoother = self.super_smoother,
        };
    }

    pub fn getMetadata(self: *const ElegantOscillator, out: *Metadata) void {
        const mnem = self.mnemonicText();
        const desc = self.descriptionText();
        build_metadata_mod.buildMetadata(
            out,
            .elegant_oscillator,
            mnem,
            desc,
            &[_]build_metadata_mod.OutputText{
                .{ .mnemonic = mnem, .description = desc },
            },
        );
    }

    pub fn tryUpdate(self: *ElegantOscillator, sample: f64) Error!f64 {
        if (math.isInf(sample)) {
            return error.InvalidSample;
        }
        if (math.isNan(sample)) {
            return math.nan(f64);
        }

        var derivative: f64 = math.nan(f64);
        var rms: f64 = math.nan(f64);
        var normalized_derivative: f64 = 0.0;
        var inverse_fisher: f64 = 0.0;
        const has_derivative = self.samples_seen >= derivative_lag;
        var square: f64 = 0.0;
        const write_index = self.rms_next;
        var updated_rms_count = self.rms_count;
        var updated_rms_next = self.rms_next;

        if (has_derivative) {
            derivative = sample - self.price_2;
            if (!math.isFinite(derivative)) {
                return error.NumericOverflow;
            }
            square = derivative * derivative;
            if (!math.isFinite(square)) {
                return error.NumericOverflow;
            }

            updated_rms_count = if (self.rms_count >= rms_length) rms_length else self.rms_count + 1;
            updated_rms_next = (write_index + 1) % rms_length;

            if (updated_rms_count == rms_length) {
                var sum_squares: f64 = 0.0 + square;
                for (1..rms_length) |lag| {
                    const ring_index = (write_index + rms_length - lag) % rms_length;
                    sum_squares = sum_squares + self.squares[ring_index];
                }
                if (!math.isFinite(sum_squares)) {
                    return error.NumericOverflow;
                }

                rms = if (sum_squares != 0.0)
                    @sqrt(sum_squares / @as(f64, @floatFromInt(rms_length)))
                else
                    0.0;

                if (rms != 0.0) {
                    normalized_derivative = derivative / rms;
                    if (!math.isFinite(normalized_derivative)) {
                        return error.NumericOverflow;
                    }
                }

                const exponential = @exp(2.0 * normalized_derivative);
                if (!math.isFinite(exponential)) {
                    return error.NumericOverflow;
                }
                inverse_fisher = (exponential - 1.0) / (exponential + 1.0);
                if (!math.isFinite(inverse_fisher)) {
                    return error.NumericOverflow;
                }
            }
        }

        var super_smoother: f64 = 0.0;
        if (self.samples_seen >= derivative_lag) {
            const ifish_sum = inverse_fisher + self.ifish_1;
            if (!math.isFinite(ifish_sum)) {
                return error.NumericOverflow;
            }
            super_smoother = self.c1 * ifish_sum / 2.0 + self.c2 * self.ss_1 + self.c3 * self.ss_2;
            if (!math.isFinite(super_smoother)) {
                return error.NumericOverflow;
            }
        }

        if (has_derivative) {
            self.squares[write_index] = square;
            self.rms_count = updated_rms_count;
            self.rms_next = updated_rms_next;
        }
        self.price_2 = self.price_1;
        self.price_1 = sample;
        self.ifish_1 = inverse_fisher;
        self.ss_2 = self.ss_1;
        self.ss_1 = super_smoother;
        self.samples_seen += 1;
        self.derivative = derivative;
        self.rms = rms;
        self.normalized_derivative = normalized_derivative;
        self.inverse_fisher = inverse_fisher;
        self.super_smoother = super_smoother;

        const published: f64 = if (self.samples_seen > warmup_bars) super_smoother else math.nan(f64);
        self.current_value = published;
        return published;
    }

    pub fn update(self: *ElegantOscillator, sample: f64) f64 {
        return self.tryUpdate(sample) catch @panic("ElegantOscillator.update: sample must be finite or NaN without overflow");
    }

    pub fn updateScalar(self: *ElegantOscillator, sample: *const Scalar) OutputArray {
        const computed = self.update(sample.value);
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateBar(self: *ElegantOscillator, sample: *const Bar) OutputArray {
        const computed = self.update(self.line.extractBar(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateQuote(self: *ElegantOscillator, sample: *const Quote) OutputArray {
        const computed = self.update(self.line.extractQuote(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateTrade(self: *ElegantOscillator, sample: *const Trade) OutputArray {
        const computed = self.update(self.line.extractTrade(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn indicator(self: *ElegantOscillator) indicator_mod.Indicator {
        return .{
            .ptr = @ptrCast(self),
            .vtable = &vtable,
        };
    }

    const vtable = indicator_mod.Indicator.GenVTable(ElegantOscillator);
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
        .{ .band_edge_value = 1.0, .expected = testdata.expectedBE1() },
        .{ .band_edge_value = 2.0, .expected = testdata.expectedBE2() },
        .{ .band_edge_value = 3.0, .expected = testdata.expectedBE3() },
        .{ .band_edge_value = 5.0, .expected = testdata.expectedBE5() },
        .{ .band_edge_value = 8.0, .expected = testdata.expectedBE8() },
        .{ .band_edge_value = 10.0, .expected = testdata.expectedBE10() },
        .{ .band_edge_value = 15.0, .expected = testdata.expectedBE15() },
        .{ .band_edge_value = 20.0, .expected = testdata.expectedBE20() },
        .{ .band_edge_value = 20.5, .expected = testdata.expectedBE20_5() },
        .{ .band_edge_value = 30.0, .expected = testdata.expectedBE30() },
        .{ .band_edge_value = 50.0, .expected = testdata.expectedBE50() },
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

fn sameFloatOrNan(left: f64, right: f64) bool {
    if (math.isNan(left) and math.isNan(right)) {
        return true;
    }
    return left == right;
}

fn expectStatesEqual(actual: ElegantOscillatorState, expected: ElegantOscillatorState) !void {
    try testing.expectEqual(expected.accepted_samples, actual.accepted_samples);
    try testing.expect(sameFloatOrNan(actual.price_1, expected.price_1));
    try testing.expect(sameFloatOrNan(actual.price_2, expected.price_2));
    try testing.expectEqual(expected.rms_count, actual.rms_count);
    try testing.expectEqual(expected.rms_next, actual.rms_next);
    for (0..rms_length) |slot| {
        try testing.expect(sameFloatOrNan(actual.squares[slot], expected.squares[slot]));
    }
    try testing.expect(sameFloatOrNan(actual.ifish_1, expected.ifish_1));
    try testing.expect(sameFloatOrNan(actual.ss_1, expected.ss_1));
    try testing.expect(sameFloatOrNan(actual.ss_2, expected.ss_2));
    try testing.expect(sameFloatOrNan(actual.derivative, expected.derivative));
    try testing.expect(sameFloatOrNan(actual.rms, expected.rms));
    try testing.expect(sameFloatOrNan(actual.normalized_derivative, expected.normalized_derivative));
    try testing.expect(sameFloatOrNan(actual.inverse_fisher, expected.inverse_fisher));
    try testing.expect(sameFloatOrNan(actual.super_smoother, expected.super_smoother));
}

test "ElegantOscillator: matches all 12 reference cases across 252 bars" {
    const input_close = testdata.testInput();
    const cases = buildReferenceCases();

    for (cases) |case_item| {
        var instance = try ElegantOscillator.init(.{ .band_edge = case_item.band_edge_value });
        defer instance.deinit();
        instance.fixSlices();

        try testing.expectEqual(@as(usize, 51), instance.warmupBars());
        try testing.expect(!instance.isPrimed());
        try testing.expect(math.isNan(instance.value()));

        for (input_close, 0..) |close_price, bar_index| {
            const actual = instance.update(close_price);
            try testing.expectEqual(bar_index + 1, instance.samplesSeen());
            if (bar_index < 51) {
                try testing.expect(!instance.isPrimed());
                try testing.expect(math.isNan(actual));
            } else {
                try testing.expect(instance.isPrimed());
                try testing.expect(math.isFinite(actual));
            }
            try expectCloseOrNan(actual, case_item.expected[bar_index], fixture_tolerance);
            try expectCloseOrNan(instance.value(), case_item.expected[bar_index], fixture_tolerance);
        }
    }
}

test "ElegantOscillator: mnemonic, metadata, and descriptor" {
    var storage: [64]u8 = undefined;
    try testing.expectEqualStrings("elosc(20)", try mnemonic(&storage, .{}));
    try testing.expectEqualStrings("elosc(20.5)", try mnemonic(&storage, .{ .band_edge = 20.5 }));
    try testing.expectEqualStrings("elosc(30, o)", try mnemonic(&storage, .{ .band_edge = 30.0, .bar_component = .open }));
    try testing.expectEqualStrings("elosc(30, b)", try mnemonic(&storage, .{ .band_edge = 30.0, .quote_component = .bid }));
    try testing.expectEqualStrings("elosc(30, v)", try mnemonic(&storage, .{ .band_edge = 30.0, .trade_component = .volume }));
    try testing.expectEqualStrings(
        "elosc(30, hl/2, b)",
        try mnemonic(&storage, .{ .band_edge = 30.0, .bar_component = .median, .quote_component = .bid }),
    );
    try testing.expectEqualStrings(
        "elosc(30, hlc/3, v)",
        try mnemonic(&storage, .{ .band_edge = 30.0, .bar_component = .typical, .trade_component = .volume }),
    );
    try testing.expectEqualStrings(
        "elosc(30, a, v)",
        try mnemonic(&storage, .{ .band_edge = 30.0, .quote_component = .ask, .trade_component = .volume }),
    );
    try testing.expectEqualStrings(
        "elosc(30, ohlc/4, a, v)",
        try mnemonic(&storage, .{ .band_edge = 30.0, .bar_component = .average, .quote_component = .ask, .trade_component = .volume }),
    );

    var instance = try ElegantOscillator.initDefault();
    defer instance.deinit();
    instance.fixSlices();

    try testing.expectEqual(@as(f64, 20.0), instance.bandEdge());

    var meta: Metadata = undefined;
    instance.getMetadata(&meta);
    try testing.expectEqual(Identifier.elegant_oscillator, meta.identifier);
    try testing.expectEqualStrings("elosc(20)", meta.mnemonic);
    try testing.expectEqualStrings("Elegant Oscillator elosc(20)", meta.description);
    try testing.expectEqual(@as(usize, 1), meta.outputs_len);
    try testing.expectEqual(@intFromEnum(ElegantOscillatorOutput.value), meta.outputs_buf[0].kind);
    try testing.expectEqual(shape_mod.Shape.scalar, meta.outputs_buf[0].shape);
    try testing.expectEqualStrings("elosc(20)", meta.outputs_buf[0].mnemonic);

    const desc = descriptor_mod.descriptorOf(.elegant_oscillator) orelse return error.TestUnexpectedResult;
    try testing.expectEqualStrings("John Ehlers", desc.family);
    try testing.expectEqual(adaptivity_mod.Adaptivity.static_, desc.adaptivity);
    try testing.expectEqual(input_requirement_mod.InputRequirement.scalar_input, desc.input_requirement);
    try testing.expectEqual(volume_usage_mod.VolumeUsage.no_volume, desc.volume_usage);
    try testing.expectEqual(@as(usize, 1), desc.outputs.len);
    try testing.expectEqual(role_mod.Role.oscillator, desc.outputs[0].role);
    try testing.expectEqual(pane_mod.Pane.own, desc.outputs[0].pane);
    try testing.expectEqual(shape_mod.Shape.scalar, desc.outputs[0].shape);
}

test "ElegantOscillator: entity adapters and vtable match scalar stream" {
    const input_open = testdata.testOpen();
    const input_high = testdata.testHigh();
    const input_low = testdata.testLow();
    const input_close = testdata.testInput();

    var via_bar = try ElegantOscillator.init(.{ .band_edge = 20.0, .bar_component = .open });
    defer via_bar.deinit();
    via_bar.fixSlices();

    var via_scalar = try ElegantOscillator.init(.{ .band_edge = 20.0 });
    defer via_scalar.deinit();
    via_scalar.fixSlices();

    var via_quote = try ElegantOscillator.init(.{ .band_edge = 20.0, .quote_component = .mid });
    defer via_quote.deinit();
    via_quote.fixSlices();

    var via_trade = try ElegantOscillator.init(.{ .band_edge = 20.0, .trade_component = .price });
    defer via_trade.deinit();
    via_trade.fixSlices();

    const bar_iface = via_bar.indicator();

    for (0..80) |bar_index| {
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

        try testing.expectEqual(@as(i64, @intCast(bar_index + 1)), bar_out.time);
        try expectCloseOrNan(bar_out.value, scalar_out.value, exact_tolerance);
        try expectCloseOrNan(quote_out.value, scalar_out.value, exact_tolerance);
        try expectCloseOrNan(trade_out.value, scalar_out.value, exact_tolerance);
    }
}

test "ElegantOscillator: warmup invariants, symmetries, NaN/Inf/overflow, and reset" {
    const input_close = testdata.testInput();

    const angle = @sqrt(@as(f64, 2.0)) * math.pi / 20.0;
    const a1 = @exp(-angle);
    const c2 = 2.0 * a1 * @cos(angle);
    const c3 = -a1 * a1;
    const c1 = 1.0 - c2 - c3;

    var indicator = try ElegantOscillator.initDefault();
    defer indicator.deinit();
    indicator.fixSlices();

    for (input_close, 0..) |close_price, bar_index| {
        const out = indicator.update(close_price);
        const current = indicator.state();
        if (bar_index < 2) {
            try testing.expect(math.isNan(current.derivative));
        } else {
            try expectCloseOrNan(current.derivative, input_close[bar_index] - input_close[bar_index - 2], exact_tolerance);
        }
        if (bar_index < 51) {
            try testing.expect(math.isNan(out));
            try testing.expectEqual(@as(f64, 0.0), current.inverse_fisher);
            try testing.expectEqual(@as(f64, 0.0), current.super_smoother);
        } else {
            if (bar_index == 51) {
                try expectCloseOrNan(out, c1 * current.inverse_fisher / 2.0, exact_tolerance);
            }
            try testing.expect(@abs(current.normalized_derivative) <= @sqrt(@as(f64, 50.0)) + 1e-14);
        }
    }

    var flat_ind = try ElegantOscillator.initDefault();
    defer flat_ind.deinit();
    for (0..120) |step| {
        const out = flat_ind.update(100.0);
        if (step < 51) {
            try testing.expect(math.isNan(out));
        } else {
            try testing.expectEqual(@as(f64, 0.0), out);
        }
    }

    const last_close = input_close[input_close.len - 1];
    for (0..52) |_| {
        _ = indicator.update(last_close);
    }
    try testing.expectEqual(@as(f64, 0.0), indicator.state().rms);
    try testing.expectEqual(@as(f64, 0.0), indicator.state().normalized_derivative);
    try testing.expectEqual(@as(f64, 0.0), indicator.state().inverse_fisher);
    const prior_ss1 = indicator.state().ss_1;
    const prior_ss2 = indicator.state().ss_2;
    try expectCloseOrNan(indicator.update(last_close), c2 * prior_ss1 + c3 * prior_ss2, exact_tolerance);

    var base_ind = try ElegantOscillator.initDefault();
    defer base_ind.deinit();
    var shifted_ind = try ElegantOscillator.initDefault();
    defer shifted_ind.deinit();
    var scaled_ind = try ElegantOscillator.initDefault();
    defer scaled_ind.deinit();
    var negated_ind = try ElegantOscillator.initDefault();
    defer negated_ind.deinit();

    for (input_close) |close_price| {
        const base_out = base_ind.update(close_price);
        const shifted_out = shifted_ind.update(close_price + 128.0);
        const scaled_out = scaled_ind.update(8.0 * close_price);
        const negated_out = negated_ind.update(-close_price);
        try expectCloseOrNan(shifted_out, base_out, 1e-11);
        try expectCloseOrNan(scaled_out, base_out, 1e-11);
        try expectCloseOrNan(negated_out, -base_out, exact_tolerance);
    }

    var subject = try ElegantOscillator.initDefault();
    defer subject.deinit();
    var clean = try ElegantOscillator.initDefault();
    defer clean.deinit();

    for (0..80) |bar_index| {
        if (bar_index == 0 or bar_index == 2 or bar_index == 51 or bar_index == 60) {
            const before_state = subject.state();
            const nan_out = subject.update(math.nan(f64));
            try testing.expect(math.isNan(nan_out));
            try expectStatesEqual(subject.state(), before_state);
        }
        try expectCloseOrNan(
            subject.update(input_close[bar_index]),
            clean.update(input_close[bar_index]),
            exact_tolerance,
        );
    }

    const inf_snapshot = subject.state();
    try testing.expectError(error.InvalidSample, subject.tryUpdate(math.inf(f64)));
    try expectStatesEqual(subject.state(), inf_snapshot);
    try testing.expectError(error.InvalidSample, subject.tryUpdate(-math.inf(f64)));
    try expectStatesEqual(subject.state(), inf_snapshot);

    var diff_overflow = try ElegantOscillator.initDefault();
    defer diff_overflow.deinit();
    _ = diff_overflow.update(1e308);
    _ = diff_overflow.update(0.0);
    const diff_before = diff_overflow.state();
    try testing.expectError(error.NumericOverflow, diff_overflow.tryUpdate(-1e308));
    try expectStatesEqual(diff_overflow.state(), diff_before);

    var square_overflow = try ElegantOscillator.initDefault();
    defer square_overflow.deinit();
    _ = square_overflow.update(1e200);
    _ = square_overflow.update(0.0);
    const square_before = square_overflow.state();
    try testing.expectError(error.NumericOverflow, square_overflow.tryUpdate(0.0));
    try expectStatesEqual(square_overflow.state(), square_before);

    subject.reset();
    var fresh = try ElegantOscillator.initDefault();
    defer fresh.deinit();
    try expectStatesEqual(subject.state(), fresh.state());
    try testing.expect(!subject.isPrimed());
    try testing.expect(math.isNan(subject.value()));
    for (0..60) |bar_index| {
        try expectCloseOrNan(
            subject.update(input_close[bar_index]),
            fresh.update(input_close[bar_index]),
            exact_tolerance,
        );
    }

    for ([_]f64{ 0.0, 0.999999, -10.0, math.nan(f64), math.inf(f64), -math.inf(f64) }) |bad_band_edge| {
        try testing.expectError(error.InvalidBandEdge, ElegantOscillator.init(.{ .band_edge = bad_band_edge }));
    }
}
