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
const min_bandwidth: f64 = 1.4;
const startup_zero_count: usize = 3;
const rms_length: usize = 100;
const warmup_bars_count: usize = rms_length - 1;
const mnemonic_buffer_size: usize = 64;
const description_buffer_size: usize = 128;

pub const UltimateOscillatorOutput = enum(u8) {
    value = 1,
};

pub const UltimateOscillatorParams = struct {
    band_edge: f64 = 20.0,
    bandwidth: f64 = 2.0,
    bar_component: ?bar_component.BarComponent = null,
    quote_component: ?quote_component.QuoteComponent = null,
    trade_component: ?trade_component.TradeComponent = null,
};

pub const Params = UltimateOscillatorParams;

pub fn defaultParams() UltimateOscillatorParams {
    return .{};
}

pub const Error = error{
    InvalidBandEdge,
    InvalidBandwidth,
    InvalidPeriodProduct,
    InvalidSample,
    NumericOverflow,
    MnemonicTooLong,
};

pub const UltimateOscillatorState = struct {
    samples_seen: usize,
    price_1: f64,
    price_2: f64,
    long_output_1: f64,
    long_output_2: f64,
    short_output_1: f64,
    short_output_2: f64,
    rms_count: usize,
    rms_next: usize,
    last_rms: f64,
    last_output: f64,
};

pub const ResolvedParams = struct {
    band_edge: f64,
    bandwidth: f64,
    long_period: f64,
};

const HighPassCoefficients = struct {
    c1: f64,
    c2: f64,
    c3: f64,
};

fn normalizeZero(number: f64) f64 {
    return if (number == 0.0) 0.0 else number;
}

fn computeHighPassCoefficients(period: f64) Error!HighPassCoefficients {
    const angle = @sqrt(@as(f64, 2.0)) * math.pi / period;
    const a1 = @exp(-angle);
    const c2 = 2.0 * a1 * @cos(angle);
    const c3 = -a1 * a1;
    const c1 = (1.0 + c2 - c3) / 4.0;
    if (!math.isFinite(c1) or !math.isFinite(c2) or !math.isFinite(c3)) {
        return error.NumericOverflow;
    }
    return .{ .c1 = c1, .c2 = c2, .c3 = c3 };
}

pub fn mnemonic(storage: []u8, params: UltimateOscillatorParams) Error![]const u8 {
    var triple_storage: [64]u8 = undefined;
    const suffix = component_triple_mnemonic_mod.componentTripleMnemonic(
        &triple_storage,
        params.bar_component orelse bar_component.default_bar_component,
        params.quote_component orelse quote_component.default_quote_component,
        params.trade_component orelse trade_component.default_trade_component,
    );
    return std.fmt.bufPrint(storage, "ulosc({d}, {d}{s})", .{
        normalizeZero(params.band_edge),
        normalizeZero(params.bandwidth),
        suffix,
    }) catch return error.MnemonicTooLong;
}

pub const formatMnemonic = mnemonic;

pub const UltimateOscillator = struct {
    line: LineIndicator,
    resolved: ResolvedParams,
    long_c1: f64,
    long_c2: f64,
    long_c3: f64,
    short_c1: f64,
    short_c2: f64,
    short_c3: f64,

    rms_squares: [rms_length]f64 = @splat(0.0),
    samples_seen: usize = 0,
    price_1: f64 = 0.0,
    price_2: f64 = 0.0,
    long_output_1: f64 = 0.0,
    long_output_2: f64 = 0.0,
    short_output_1: f64 = 0.0,
    short_output_2: f64 = 0.0,
    rms_next: usize = 0,
    rms_count: usize = 0,
    last_rms: f64 = 0.0,
    last_output: f64 = 0.0,
    current_value: f64 = math.nan(f64),

    mnemonic_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_len: usize = 0,
    description_storage: [description_buffer_size]u8 = undefined,
    description_len: usize = 0,

    pub fn init(params: UltimateOscillatorParams) Error!UltimateOscillator {
        if (!math.isFinite(params.band_edge) or params.band_edge < min_band_edge) {
            return error.InvalidBandEdge;
        }
        if (!math.isFinite(params.bandwidth) or params.bandwidth < min_bandwidth) {
            return error.InvalidBandwidth;
        }
        const long_period = params.bandwidth * params.band_edge;
        if (!math.isFinite(long_period)) {
            return error.InvalidPeriodProduct;
        }

        const long_coeffs = try computeHighPassCoefficients(long_period);
        const short_coeffs = try computeHighPassCoefficients(params.band_edge);

        var mnemonic_storage: [mnemonic_buffer_size]u8 = undefined;
        const mnemonic_slice = try mnemonic(&mnemonic_storage, params);
        const mnemonic_len = mnemonic_slice.len;

        var description_storage: [description_buffer_size]u8 = undefined;
        const description_slice = std.fmt.bufPrint(
            &description_storage,
            "Ultimate Oscillator {s}",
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
                .band_edge = params.band_edge,
                .bandwidth = params.bandwidth,
                .long_period = long_period,
            },
            .long_c1 = long_coeffs.c1,
            .long_c2 = long_coeffs.c2,
            .long_c3 = long_coeffs.c3,
            .short_c1 = short_coeffs.c1,
            .short_c2 = short_coeffs.c2,
            .short_c3 = short_coeffs.c3,
            .rms_squares = @splat(0.0),
            .samples_seen = 0,
            .price_1 = 0.0,
            .price_2 = 0.0,
            .long_output_1 = 0.0,
            .long_output_2 = 0.0,
            .short_output_1 = 0.0,
            .short_output_2 = 0.0,
            .rms_next = 0,
            .rms_count = 0,
            .last_rms = 0.0,
            .last_output = 0.0,
            .current_value = math.nan(f64),
            .mnemonic_storage = mnemonic_storage,
            .mnemonic_len = mnemonic_len,
            .description_storage = description_storage,
            .description_len = description_len,
        };
    }

    pub fn initDefault() Error!UltimateOscillator {
        return init(defaultParams());
    }

    pub fn deinit(self: *UltimateOscillator) void {
        _ = self;
    }

    pub fn fixSlices(self: *UltimateOscillator) void {
        self.line.mnemonic = self.mnemonic_storage[0..self.mnemonic_len];
        self.line.description = self.description_storage[0..self.description_len];
    }

    pub fn reset(self: *UltimateOscillator) void {
        self.rms_squares = @splat(0.0);
        self.samples_seen = 0;
        self.price_1 = 0.0;
        self.price_2 = 0.0;
        self.long_output_1 = 0.0;
        self.long_output_2 = 0.0;
        self.short_output_1 = 0.0;
        self.short_output_2 = 0.0;
        self.rms_next = 0;
        self.rms_count = 0;
        self.last_rms = 0.0;
        self.last_output = 0.0;
        self.current_value = math.nan(f64);
    }

    pub fn mnemonicText(self: *const UltimateOscillator) []const u8 {
        return self.mnemonic_storage[0..self.mnemonic_len];
    }

    pub fn descriptionText(self: *const UltimateOscillator) []const u8 {
        return self.description_storage[0..self.description_len];
    }

    pub fn parameters(self: *const UltimateOscillator) ResolvedParams {
        return self.resolved;
    }

    pub fn bandEdge(self: *const UltimateOscillator) f64 {
        return self.resolved.band_edge;
    }

    pub fn bandwidth(self: *const UltimateOscillator) f64 {
        return self.resolved.bandwidth;
    }

    pub fn longPeriod(self: *const UltimateOscillator) f64 {
        return self.resolved.long_period;
    }

    pub fn warmupBars(self: *const UltimateOscillator) usize {
        _ = self;
        return warmup_bars_count;
    }

    pub fn samplesSeen(self: *const UltimateOscillator) usize {
        return self.samples_seen;
    }

    pub fn value(self: *const UltimateOscillator) f64 {
        return self.current_value;
    }

    pub fn isPrimed(self: *const UltimateOscillator) bool {
        return self.rms_count == rms_length;
    }

    pub fn state(self: *const UltimateOscillator) UltimateOscillatorState {
        return .{
            .samples_seen = self.samples_seen,
            .price_1 = self.price_1,
            .price_2 = self.price_2,
            .long_output_1 = self.long_output_1,
            .long_output_2 = self.long_output_2,
            .short_output_1 = self.short_output_1,
            .short_output_2 = self.short_output_2,
            .rms_count = self.rms_count,
            .rms_next = self.rms_next,
            .last_rms = self.last_rms,
            .last_output = self.last_output,
        };
    }

    pub fn getMetadata(self: *const UltimateOscillator, out: *Metadata) void {
        const mnem = self.mnemonicText();
        const desc = self.descriptionText();
        build_metadata_mod.buildMetadata(
            out,
            .ultimate_oscillator_ehlers,
            mnem,
            desc,
            &[_]build_metadata_mod.OutputText{
                .{ .mnemonic = mnem, .description = desc },
            },
        );
    }

    pub fn tryUpdate(self: *UltimateOscillator, sample: f64) Error!f64 {
        if (math.isInf(sample)) {
            return error.InvalidSample;
        }
        if (math.isNan(sample)) {
            return math.nan(f64);
        }

        var hp1: f64 = 0.0;
        var hp2: f64 = 0.0;
        if (self.samples_seen >= startup_zero_count) {
            const second_difference = sample - 2.0 * self.price_1 + self.price_2;
            hp1 = self.long_c1 * second_difference +
                self.long_c2 * self.long_output_1 +
                self.long_c3 * self.long_output_2;
            hp2 = self.short_c1 * second_difference +
                self.short_c2 * self.short_output_1 +
                self.short_c3 * self.short_output_2;
        }

        if (!math.isFinite(hp1) or !math.isFinite(hp2)) {
            return error.NumericOverflow;
        }

        const signal = hp1 - hp2;
        if (!math.isFinite(signal)) {
            return error.NumericOverflow;
        }

        const square = signal * signal;
        if (!math.isFinite(square)) {
            return error.NumericOverflow;
        }

        const write_index = self.rms_next;
        const next_rms_next = (write_index + 1) % rms_length;
        const next_rms_count = if (self.rms_count < rms_length) self.rms_count + 1 else rms_length;

        var next_rms = self.last_rms;
        var next_output = self.last_output;
        var published = math.nan(f64);

        if (next_rms_count == rms_length) {
            var total: f64 = 0.0 + square;
            for (1..rms_length) |lag| {
                const ring_index = (write_index + rms_length - lag) % rms_length;
                total = total + self.rms_squares[ring_index];
            }
            if (!math.isFinite(total)) {
                return error.NumericOverflow;
            }
            if (total != 0.0) {
                next_rms = @sqrt(total / @as(f64, @floatFromInt(rms_length)));
            }
            if (next_rms != 0.0) {
                next_output = signal / next_rms;
            }
            if (!math.isFinite(next_output)) {
                return error.NumericOverflow;
            }
            published = next_output;
        }

        self.rms_squares[write_index] = square;
        self.rms_next = next_rms_next;
        self.rms_count = next_rms_count;
        self.last_rms = next_rms;
        self.last_output = next_output;
        self.price_2 = self.price_1;
        self.price_1 = sample;
        self.long_output_2 = self.long_output_1;
        self.long_output_1 = hp1;
        self.short_output_2 = self.short_output_1;
        self.short_output_1 = hp2;
        self.samples_seen += 1;
        self.current_value = published;
        return published;
    }

    pub fn update(self: *UltimateOscillator, sample: f64) f64 {
        return self.tryUpdate(sample) catch @panic("UltimateOscillator.update: sample must be finite or NaN without overflow");
    }

    pub fn updateScalar(self: *UltimateOscillator, sample: *const Scalar) OutputArray {
        const computed = self.update(sample.value);
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateBar(self: *UltimateOscillator, sample: *const Bar) OutputArray {
        const computed = self.update(self.line.extractBar(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateQuote(self: *UltimateOscillator, sample: *const Quote) OutputArray {
        const computed = self.update(self.line.extractQuote(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateTrade(self: *UltimateOscillator, sample: *const Trade) OutputArray {
        const computed = self.update(self.line.extractTrade(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn indicator(self: *UltimateOscillator) indicator_mod.Indicator {
        return .{
            .ptr = @ptrCast(self),
            .vtable = &vtable,
        };
    }

    const vtable = indicator_mod.Indicator.GenVTable(UltimateOscillator);
};

const testing = std.testing;
const testdata = @import("testdata.zig");

const fixture_tolerance: f64 = 5e-13;
const exact_tolerance: f64 = 1e-13;

const ReferenceCase = struct {
    band_edge_value: f64,
    bandwidth_value: f64,
    expected: [252]f64,
};

fn buildReferenceCases() [16]ReferenceCase {
    return .{
        .{ .band_edge_value = 20.0, .bandwidth_value = 2.0, .expected = testdata.expectedBE20_BW2() },
        .{ .band_edge_value = 1.0, .bandwidth_value = 2.0, .expected = testdata.expectedBE1_BW2() },
        .{ .band_edge_value = 2.0, .bandwidth_value = 2.0, .expected = testdata.expectedBE2_BW2() },
        .{ .band_edge_value = 3.0, .bandwidth_value = 2.0, .expected = testdata.expectedBE3_BW2() },
        .{ .band_edge_value = 5.0, .bandwidth_value = 2.0, .expected = testdata.expectedBE5_BW2() },
        .{ .band_edge_value = 10.0, .bandwidth_value = 2.0, .expected = testdata.expectedBE10_BW2() },
        .{ .band_edge_value = 20.5, .bandwidth_value = 2.0, .expected = testdata.expectedBE20_5_BW2() },
        .{ .band_edge_value = 30.0, .bandwidth_value = 2.0, .expected = testdata.expectedBE30_BW2() },
        .{ .band_edge_value = 60.0, .bandwidth_value = 2.0, .expected = testdata.expectedBE60_BW2() },
        .{ .band_edge_value = 100.0, .bandwidth_value = 2.0, .expected = testdata.expectedBE100_BW2() },
        .{ .band_edge_value = 252.0, .bandwidth_value = 2.0, .expected = testdata.expectedBE252_BW2() },
        .{ .band_edge_value = 20.0, .bandwidth_value = 1.4, .expected = testdata.expectedBE20_BW1_4() },
        .{ .band_edge_value = 20.0, .bandwidth_value = 1.5, .expected = testdata.expectedBE20_BW1_5() },
        .{ .band_edge_value = 20.0, .bandwidth_value = 3.0, .expected = testdata.expectedBE20_BW3() },
        .{ .band_edge_value = 20.0, .bandwidth_value = 4.0, .expected = testdata.expectedBE20_BW4() },
        .{ .band_edge_value = 20.0, .bandwidth_value = 8.0, .expected = testdata.expectedBE20_BW8() },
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

test "Ehlers UltimateOscillator: matches all 16 reference cases across 252 bars" {
    const input_close = testdata.testInput();
    const cases = buildReferenceCases();

    for (cases) |case_item| {
        var instance = try UltimateOscillator.init(.{
            .band_edge = case_item.band_edge_value,
            .bandwidth = case_item.bandwidth_value,
        });
        defer instance.deinit();
        instance.fixSlices();

        try testing.expectEqual(@as(usize, 99), instance.warmupBars());
        try testing.expect(!instance.isPrimed());
        try testing.expect(math.isNan(instance.value()));

        for (input_close, 0..) |close_price, bar_index| {
            const actual = instance.update(close_price);
            try testing.expectEqual(bar_index + 1, instance.samplesSeen());
            if (bar_index < 99) {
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

test "Ehlers UltimateOscillator: mnemonic, metadata, and descriptor" {
    var storage: [64]u8 = undefined;
    try testing.expectEqualStrings("ulosc(20, 2)", try mnemonic(&storage, .{}));
    try testing.expectEqualStrings("ulosc(0, 2)", try mnemonic(&storage, .{ .band_edge = -0.0, .bandwidth = 2.0 }));
    try testing.expectEqualStrings("ulosc(20.5, 1.5)", try mnemonic(&storage, .{ .band_edge = 20.5, .bandwidth = 1.5 }));
    try testing.expectEqualStrings("ulosc(30, 2, o)", try mnemonic(&storage, .{ .band_edge = 30.0, .bandwidth = 2.0, .bar_component = .open }));
    try testing.expectEqualStrings("ulosc(30, 2, b)", try mnemonic(&storage, .{ .band_edge = 30.0, .bandwidth = 2.0, .quote_component = .bid }));
    try testing.expectEqualStrings("ulosc(30, 2, v)", try mnemonic(&storage, .{ .band_edge = 30.0, .bandwidth = 2.0, .trade_component = .volume }));
    try testing.expectEqualStrings(
        "ulosc(30, 2, hl/2, b)",
        try mnemonic(&storage, .{ .band_edge = 30.0, .bandwidth = 2.0, .bar_component = .median, .quote_component = .bid }),
    );
    try testing.expectEqualStrings(
        "ulosc(30, 2, hlc/3, v)",
        try mnemonic(&storage, .{ .band_edge = 30.0, .bandwidth = 2.0, .bar_component = .typical, .trade_component = .volume }),
    );
    try testing.expectEqualStrings(
        "ulosc(30, 2, a, v)",
        try mnemonic(&storage, .{ .band_edge = 30.0, .bandwidth = 2.0, .quote_component = .ask, .trade_component = .volume }),
    );
    try testing.expectEqualStrings(
        "ulosc(30, 2, ohlc/4, a, v)",
        try mnemonic(&storage, .{ .band_edge = 30.0, .bandwidth = 2.0, .bar_component = .average, .quote_component = .ask, .trade_component = .volume }),
    );

    var instance = try UltimateOscillator.initDefault();
    defer instance.deinit();
    instance.fixSlices();

    try testing.expectEqual(@as(f64, 20.0), instance.bandEdge());
    try testing.expectEqual(@as(f64, 2.0), instance.bandwidth());
    try testing.expectEqual(@as(f64, 40.0), instance.longPeriod());

    var meta: Metadata = undefined;
    instance.getMetadata(&meta);
    try testing.expectEqual(Identifier.ultimate_oscillator_ehlers, meta.identifier);
    try testing.expectEqualStrings("ulosc(20, 2)", meta.mnemonic);
    try testing.expectEqualStrings("Ultimate Oscillator ulosc(20, 2)", meta.description);
    try testing.expectEqual(@as(usize, 1), meta.outputs_len);
    try testing.expectEqual(@intFromEnum(UltimateOscillatorOutput.value), meta.outputs_buf[0].kind);
    try testing.expectEqual(shape_mod.Shape.scalar, meta.outputs_buf[0].shape);
    try testing.expectEqualStrings("ulosc(20, 2)", meta.outputs_buf[0].mnemonic);

    const desc = descriptor_mod.descriptorOf(.ultimate_oscillator_ehlers) orelse return error.TestUnexpectedResult;
    try testing.expectEqualStrings("John Ehlers", desc.family);
    try testing.expectEqual(adaptivity_mod.Adaptivity.static_, desc.adaptivity);
    try testing.expectEqual(input_requirement_mod.InputRequirement.scalar_input, desc.input_requirement);
    try testing.expectEqual(volume_usage_mod.VolumeUsage.no_volume, desc.volume_usage);
    try testing.expectEqual(@as(usize, 1), desc.outputs.len);
    try testing.expectEqual(role_mod.Role.oscillator, desc.outputs[0].role);
    try testing.expectEqual(pane_mod.Pane.own, desc.outputs[0].pane);
    try testing.expectEqual(shape_mod.Shape.scalar, desc.outputs[0].shape);
}

test "Ehlers UltimateOscillator: entity adapters and vtable match scalar stream" {
    const input_open = testdata.testOpen();
    const input_high = testdata.testHigh();
    const input_low = testdata.testLow();
    const input_close = testdata.testInput();

    var via_bar = try UltimateOscillator.init(.{ .bar_component = .open });
    defer via_bar.deinit();
    via_bar.fixSlices();

    var via_scalar = try UltimateOscillator.initDefault();
    defer via_scalar.deinit();
    via_scalar.fixSlices();

    var via_quote = try UltimateOscillator.init(.{ .quote_component = .mid });
    defer via_quote.deinit();
    via_quote.fixSlices();

    var via_trade = try UltimateOscillator.init(.{ .trade_component = .price });
    defer via_trade.deinit();
    via_trade.fixSlices();

    const bar_iface = via_bar.indicator();

    for (0..130) |bar_index| {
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

test "Ehlers UltimateOscillator: constants, ramps, NaN, Inf, overflow, reset, and validation" {
    const input_close = testdata.testInput();
    const cases = buildReferenceCases();

    for (cases) |case_item| {
        var const_ind = try UltimateOscillator.init(.{
            .band_edge = case_item.band_edge_value,
            .bandwidth = case_item.bandwidth_value,
        });
        defer const_ind.deinit();
        var ramp_ind = try UltimateOscillator.init(.{
            .band_edge = case_item.band_edge_value,
            .bandwidth = case_item.bandwidth_value,
        });
        defer ramp_ind.deinit();

        for (0..252) |step| {
            const step_float: f64 = @floatFromInt(step);
            const const_out = const_ind.update(25.0);
            const ramp_out = ramp_ind.update(10.0 + 0.75 * step_float);
            if (step < 99) {
                try testing.expect(math.isNan(const_out));
                try testing.expect(math.isNan(ramp_out));
            } else {
                try expectCloseOrNan(const_out, 0.0, 1e-12);
                try expectCloseOrNan(ramp_out, 0.0, 1e-10);
            }
        }
    }

    var impulse = try UltimateOscillator.init(.{ .band_edge = 4.0, .bandwidth = 2.0 });
    defer impulse.deinit();
    for (0..3) |_| {
        _ = impulse.update(0.0);
    }
    _ = impulse.update(10.0);
    for (0..96) |_| {
        _ = impulse.update(0.0);
    }
    try testing.expect(impulse.isPrimed());
    try testing.expect(impulse.state().last_rms > 0.0);

    var subject = try UltimateOscillator.initDefault();
    defer subject.deinit();
    var clean = try UltimateOscillator.initDefault();
    defer clean.deinit();

    for (0..130) |bar_index| {
        if (bar_index == 0 or bar_index == 2 or bar_index == 50 or bar_index == 99 or bar_index == 105) {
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

    const inf_before = subject.state();
    try testing.expectError(error.InvalidSample, subject.tryUpdate(math.inf(f64)));
    try testing.expectEqual(inf_before, subject.state());
    try testing.expectError(error.InvalidSample, subject.tryUpdate(-math.inf(f64)));
    try testing.expectEqual(inf_before, subject.state());

    var overflow_ind = try UltimateOscillator.initDefault();
    defer overflow_ind.deinit();
    _ = overflow_ind.update(1e300);
    _ = overflow_ind.update(-1e300);
    _ = overflow_ind.update(1e300);
    const overflow_before = overflow_ind.state();
    try testing.expectError(error.NumericOverflow, overflow_ind.tryUpdate(-1e300));
    try testing.expectEqual(overflow_before, overflow_ind.state());

    subject.reset();
    var fresh = try UltimateOscillator.initDefault();
    defer fresh.deinit();
    try testing.expectEqual(fresh.state(), subject.state());
    try testing.expect(!subject.isPrimed());
    try testing.expect(math.isNan(subject.value()));
    for (0..120) |bar_index| {
        try expectCloseOrNan(
            subject.update(input_close[bar_index]),
            fresh.update(input_close[bar_index]),
            exact_tolerance,
        );
    }

    try testing.expectError(error.InvalidBandEdge, UltimateOscillator.init(.{ .band_edge = 0.999999 }));
    try testing.expectError(error.InvalidBandEdge, UltimateOscillator.init(.{ .band_edge = 0.0 }));
    try testing.expectError(error.InvalidBandEdge, UltimateOscillator.init(.{ .band_edge = -5.0 }));
    try testing.expectError(error.InvalidBandEdge, UltimateOscillator.init(.{ .band_edge = math.nan(f64) }));
    try testing.expectError(error.InvalidBandEdge, UltimateOscillator.init(.{ .band_edge = math.inf(f64) }));
    try testing.expectError(error.InvalidBandwidth, UltimateOscillator.init(.{ .bandwidth = 1.399999 }));
    try testing.expectError(error.InvalidBandwidth, UltimateOscillator.init(.{ .bandwidth = 0.0 }));
    try testing.expectError(error.InvalidBandwidth, UltimateOscillator.init(.{ .bandwidth = -2.0 }));
    try testing.expectError(error.InvalidBandwidth, UltimateOscillator.init(.{ .bandwidth = math.nan(f64) }));
    try testing.expectError(error.InvalidBandwidth, UltimateOscillator.init(.{ .bandwidth = math.inf(f64) }));
    try testing.expectError(error.InvalidPeriodProduct, UltimateOscillator.init(.{ .band_edge = 1e308, .bandwidth = 2.0 }));
}
