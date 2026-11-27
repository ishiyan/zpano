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
const indicator_mod = @import("../../core/indicator.zig");
const line_indicator_mod = @import("../../core/line_indicator.zig");
const build_metadata_mod = @import("../../core/build_metadata.zig");
const component_triple_mnemonic_mod = @import("../../core/component_triple_mnemonic.zig");
const descriptor_mod = @import("../../core/descriptor.zig");
const identifier_mod = @import("../../core/identifier.zig");
const metadata_mod = @import("../../core/metadata.zig");
const shape_mod = @import("../../core/outputs/shape.zig");

const OutputArray = indicator_mod.OutputArray;
const LineIndicator = line_indicator_mod.LineIndicator;
const Identifier = identifier_mod.Identifier;
const Metadata = metadata_mod.Metadata;

const two_pi: f64 = 2.0 * math.pi;
const prime_count: usize = 2;
const min_cutoff: f64 = 5.0;
const mnemonic_buffer_size: usize = 64;
const description_buffer_size: usize = 128;

pub const DecyclerOutput = enum(u8) {
    value = 1,
};

pub const DecyclerParams = struct {
    cutoff: f64 = 60.0,
    bar_component: ?bar_component.BarComponent = null,
    quote_component: ?quote_component.QuoteComponent = null,
    trade_component: ?trade_component.TradeComponent = null,
};

pub const Params = DecyclerParams;

pub fn defaultParams() DecyclerParams {
    return .{};
}

pub const Error = error{
    InvalidCutoff,
    UnstablePoles,
    InvalidSample,
    NumericOverflow,
    MnemonicTooLong,
};

pub const DecyclerState = struct {
    accepted_samples: usize,
    previous_close: f64,
    value: f64,
};

pub const ResolvedParams = struct {
    cutoff: f64,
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

pub fn mnemonic(buffer: []u8, params: DecyclerParams) Error![]const u8 {
    var triple_storage: [64]u8 = undefined;
    const suffix = component_triple_mnemonic_mod.componentTripleMnemonic(
        &triple_storage,
        params.bar_component orelse bar_component.default_bar_component,
        params.quote_component orelse quote_component.default_quote_component,
        params.trade_component orelse trade_component.default_trade_component,
    );
    return std.fmt.bufPrint(buffer, "dccl({d}{s})", .{
        normalizeZero(params.cutoff),
        suffix,
    }) catch return error.MnemonicTooLong;
}

pub const formatMnemonic = mnemonic;

pub const Decycler = struct {
    line: LineIndicator,
    resolved: ResolvedParams,
    gain: f64,
    pole: f64,

    samples_seen: usize = 0,
    previous_close: f64 = 0.0,
    previous_value: f64 = 0.0,
    current_value: f64 = math.nan(f64),

    mnemonic_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_len: usize = 0,
    description_storage: [description_buffer_size]u8 = undefined,
    description_len: usize = 0,

    pub fn init(params: DecyclerParams) Error!Decycler {
        if (!math.isFinite(params.cutoff) or params.cutoff < min_cutoff) {
            return error.InvalidCutoff;
        }

        const alpha_value = try highPassAlpha(two_pi / params.cutoff);
        const gain = alpha_value / 2.0;
        const pole = 1.0 - alpha_value;
        if (!(pole > 0.0 and pole < 1.0 and math.isFinite(pole))) {
            return error.UnstablePoles;
        }

        var mnemonic_storage: [mnemonic_buffer_size]u8 = undefined;
        const mnemonic_slice = try mnemonic(&mnemonic_storage, params);
        const mnemonic_len = mnemonic_slice.len;

        var description_storage: [description_buffer_size]u8 = undefined;
        const description_slice = std.fmt.bufPrint(
            &description_storage,
            "Decycler {s}",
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
            .resolved = .{ .cutoff = params.cutoff },
            .gain = gain,
            .pole = pole,
            .samples_seen = 0,
            .previous_close = 0.0,
            .previous_value = 0.0,
            .current_value = math.nan(f64),
            .mnemonic_storage = mnemonic_storage,
            .mnemonic_len = mnemonic_len,
            .description_storage = description_storage,
            .description_len = description_len,
        };
    }

    pub fn initDefault() Error!Decycler {
        return init(defaultParams());
    }

    pub fn deinit(self: *Decycler) void {
        _ = self;
    }

    pub fn fixSlices(self: *Decycler) void {
        self.line.mnemonic = self.mnemonic_storage[0..self.mnemonic_len];
        self.line.description = self.description_storage[0..self.description_len];
    }

    pub fn reset(self: *Decycler) void {
        self.samples_seen = 0;
        self.previous_close = 0.0;
        self.previous_value = 0.0;
        self.current_value = math.nan(f64);
    }

    pub fn mnemonicText(self: *const Decycler) []const u8 {
        return self.mnemonic_storage[0..self.mnemonic_len];
    }

    pub fn descriptionText(self: *const Decycler) []const u8 {
        return self.description_storage[0..self.description_len];
    }

    pub fn parameters(self: *const Decycler) ResolvedParams {
        return self.resolved;
    }

    pub fn cutoff(self: *const Decycler) f64 {
        return self.resolved.cutoff;
    }

    pub fn warmupBars(self: *const Decycler) usize {
        _ = self;
        return prime_count - 1;
    }

    pub fn samplesSeen(self: *const Decycler) usize {
        return self.samples_seen;
    }

    pub fn value(self: *const Decycler) f64 {
        return self.current_value;
    }

    pub fn isPrimed(self: *const Decycler) bool {
        return self.samples_seen >= prime_count;
    }

    pub fn state(self: *const Decycler) DecyclerState {
        return .{
            .accepted_samples = self.samples_seen,
            .previous_close = self.previous_close,
            .value = self.previous_value,
        };
    }

    pub fn getMetadata(self: *const Decycler, out: *Metadata) void {
        const mnem = self.mnemonicText();
        const desc = self.descriptionText();
        build_metadata_mod.buildMetadata(
            out,
            .decycler,
            mnem,
            desc,
            &[_]build_metadata_mod.OutputText{
                .{ .mnemonic = mnem, .description = desc },
            },
        );
    }

    pub fn tryUpdate(self: *Decycler, sample: f64) Error!f64 {
        if (math.isInf(sample)) {
            return error.InvalidSample;
        }
        if (math.isNan(sample)) {
            return math.nan(f64);
        }

        const candidate = self.gain * (sample + self.previous_close) + self.pole * self.previous_value;
        if (!math.isFinite(candidate)) {
            return error.NumericOverflow;
        }

        self.previous_close = sample;
        self.previous_value = candidate;
        self.samples_seen += 1;

        if (self.samples_seen >= prime_count) {
            self.current_value = candidate;
            return candidate;
        }

        self.current_value = math.nan(f64);
        return math.nan(f64);
    }

    pub fn update(self: *Decycler, sample: f64) f64 {
        return self.tryUpdate(sample) catch @panic("Decycler.update: sample must be finite or NaN without overflow");
    }

    pub fn updateScalar(self: *Decycler, sample: *const Scalar) OutputArray {
        const computed = self.update(sample.value);
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateBar(self: *Decycler, sample: *const Bar) OutputArray {
        const computed = self.update(self.line.extractBar(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateQuote(self: *Decycler, sample: *const Quote) OutputArray {
        const computed = self.update(self.line.extractQuote(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateTrade(self: *Decycler, sample: *const Trade) OutputArray {
        const computed = self.update(self.line.extractTrade(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn indicator(self: *Decycler) indicator_mod.Indicator {
        return .{
            .ptr = @ptrCast(self),
            .vtable = &vtable,
        };
    }

    const vtable = indicator_mod.Indicator.GenVTable(Decycler);
};

const testing = std.testing;
const testdata = @import("testdata.zig");

const fixture_tolerance: f64 = 5e-12;
const exact_tolerance: f64 = 1e-13;

const ReferenceCase = struct {
    cutoff_value: f64,
    expected: [252]f64,
};

fn buildReferenceCases() [12]ReferenceCase {
    return .{
        .{ .cutoff_value = 60.0, .expected = testdata.expectedC60_VALUE() },
        .{ .cutoff_value = 30.0, .expected = testdata.expectedC30_VALUE() },
        .{ .cutoff_value = 5.0, .expected = testdata.expectedC5_VALUE() },
        .{ .cutoff_value = 6.0, .expected = testdata.expectedC6_VALUE() },
        .{ .cutoff_value = 10.0, .expected = testdata.expectedC10_VALUE() },
        .{ .cutoff_value = 20.0, .expected = testdata.expectedC20_VALUE() },
        .{ .cutoff_value = 40.0, .expected = testdata.expectedC40_VALUE() },
        .{ .cutoff_value = 60.5, .expected = testdata.expectedC60_5_VALUE() },
        .{ .cutoff_value = 80.0, .expected = testdata.expectedC80_VALUE() },
        .{ .cutoff_value = 120.0, .expected = testdata.expectedC120_VALUE() },
        .{ .cutoff_value = 252.0, .expected = testdata.expectedC252_VALUE() },
        .{ .cutoff_value = 500.0, .expected = testdata.expectedC500_VALUE() },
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

test "Decycler: matches all 12 reference cases across 252 bars" {
    const input_close = testdata.testInput();
    const cases = buildReferenceCases();

    for (cases) |case_item| {
        var instance = try Decycler.init(.{ .cutoff = case_item.cutoff_value });
        defer instance.deinit();
        instance.fixSlices();

        try testing.expectEqual(@as(usize, 1), instance.warmupBars());
        try testing.expect(!instance.isPrimed());
        try testing.expect(math.isNan(instance.value()));

        for (input_close, 0..) |close_price, bar_index| {
            const actual = instance.update(close_price);
            try testing.expectEqual(bar_index >= 1, instance.isPrimed());
            try testing.expectEqual(bar_index + 1, instance.samplesSeen());
            try expectCloseOrNan(actual, case_item.expected[bar_index], fixture_tolerance);
            try expectCloseOrNan(instance.value(), case_item.expected[bar_index], fixture_tolerance);
        }
    }
}

test "Decycler: mnemonic, metadata, and descriptor" {
    var storage: [64]u8 = undefined;
    try testing.expectEqualStrings("dccl(60)", try mnemonic(&storage, .{}));
    try testing.expectEqualStrings("dccl(60.5)", try mnemonic(&storage, .{ .cutoff = 60.5 }));
    try testing.expectEqualStrings("dccl(30, o)", try mnemonic(&storage, .{ .cutoff = 30.0, .bar_component = .open }));
    try testing.expectEqualStrings("dccl(30, b)", try mnemonic(&storage, .{ .cutoff = 30.0, .quote_component = .bid }));
    try testing.expectEqualStrings("dccl(30, v)", try mnemonic(&storage, .{ .cutoff = 30.0, .trade_component = .volume }));
    try testing.expectEqualStrings(
        "dccl(30, hl/2, b)",
        try mnemonic(&storage, .{ .cutoff = 30.0, .bar_component = .median, .quote_component = .bid }),
    );
    try testing.expectEqualStrings(
        "dccl(30, hlc/3, v)",
        try mnemonic(&storage, .{ .cutoff = 30.0, .bar_component = .typical, .trade_component = .volume }),
    );
    try testing.expectEqualStrings(
        "dccl(30, a, v)",
        try mnemonic(&storage, .{ .cutoff = 30.0, .quote_component = .ask, .trade_component = .volume }),
    );
    try testing.expectEqualStrings(
        "dccl(30, ohlc/4, a, v)",
        try mnemonic(&storage, .{ .cutoff = 30.0, .bar_component = .average, .quote_component = .ask, .trade_component = .volume }),
    );

    var instance = try Decycler.initDefault();
    defer instance.deinit();
    instance.fixSlices();

    var meta: Metadata = undefined;
    instance.getMetadata(&meta);
    try testing.expectEqual(Identifier.decycler, meta.identifier);
    try testing.expectEqualStrings("dccl(60)", meta.mnemonic);
    try testing.expectEqualStrings("Decycler dccl(60)", meta.description);
    try testing.expectEqual(@as(usize, 1), meta.outputs_len);
    try testing.expectEqual(@intFromEnum(DecyclerOutput.value), meta.outputs_buf[0].kind);
    try testing.expectEqual(shape_mod.Shape.scalar, meta.outputs_buf[0].shape);
    try testing.expectEqualStrings("dccl(60)", meta.outputs_buf[0].mnemonic);

    const desc = descriptor_mod.descriptorOf(.decycler) orelse return error.TestUnexpectedResult;
    try testing.expectEqualStrings("John Ehlers", desc.family);
    try testing.expectEqual(@as(usize, 1), desc.outputs.len);
}

test "Decycler: entity adapters and vtable match scalar stream" {
    const input_open = testdata.testOpen();
    const input_high = testdata.testHigh();
    const input_low = testdata.testLow();
    const input_close = testdata.testInput();

    var via_bar = try Decycler.init(.{ .cutoff = 30.0, .bar_component = .open });
    defer via_bar.deinit();
    via_bar.fixSlices();

    var via_scalar = try Decycler.init(.{ .cutoff = 30.0 });
    defer via_scalar.deinit();
    via_scalar.fixSlices();

    var via_quote = try Decycler.init(.{ .cutoff = 30.0, .quote_component = .mid });
    defer via_quote.deinit();
    via_quote.fixSlices();

    var via_trade = try Decycler.init(.{ .cutoff = 30.0, .trade_component = .price });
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

test "Decycler: impulse response, DC gain, scale equivariance, NaN, overflow, reset, validation" {
    const input_close = testdata.testInput();

    var impulse_ind = try Decycler.init(.{ .cutoff = 30.0 });
    defer impulse_ind.deinit();
    const angle = two_pi / 30.0;
    const alpha_value = (@cos(angle) + @sin(angle) - 1.0) / @cos(angle);
    const pole = 1.0 - alpha_value;
    for (0..100) |bar_index| {
        _ = impulse_ind.update(if (bar_index == 0) 1.0 else 0.0);
        const expected = if (bar_index == 0)
            alpha_value / 2.0
        else
            (alpha_value / 2.0) * (1.0 + pole) * math.pow(f64, pole, @floatFromInt(bar_index - 1));
        try expectCloseOrNan(impulse_ind.state().value, expected, exact_tolerance);
    }
    var steady_value: f64 = math.nan(f64);
    for (0..1000) |_| {
        steady_value = impulse_ind.update(120.0);
    }
    try expectCloseOrNan(steady_value, 120.0, 1e-9);

    var base_ind = try Decycler.initDefault();
    defer base_ind.deinit();
    var scaled_ind = try Decycler.initDefault();
    defer scaled_ind.deinit();
    for (input_close) |close_price| {
        const base_out = base_ind.update(close_price);
        const scaled_out = scaled_ind.update(8.0 * close_price);
        try expectCloseOrNan(scaled_ind.state().value, 8.0 * base_ind.state().value, 1e-10);
        if (math.isNan(base_out)) {
            try testing.expect(math.isNan(scaled_out));
        } else {
            try expectCloseOrNan(scaled_out, 8.0 * base_out, 1e-10);
        }
    }

    var subject = try Decycler.initDefault();
    defer subject.deinit();
    var clean = try Decycler.initDefault();
    defer clean.deinit();
    for (0..40) |bar_index| {
        if (bar_index == 0 or bar_index == 1 or bar_index == 12) {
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
    try testing.expectEqual(snapshot, subject.state());

    var overflow_ind = try Decycler.init(.{ .cutoff = 5.0 });
    defer overflow_ind.deinit();
    _ = overflow_ind.update(1e308);
    const overflow_before = overflow_ind.state();
    try testing.expectError(error.NumericOverflow, overflow_ind.tryUpdate(1e308));
    try testing.expectEqual(overflow_before, overflow_ind.state());

    subject.reset();
    var fresh = try Decycler.initDefault();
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

    try testing.expectError(error.InvalidCutoff, Decycler.init(.{ .cutoff = 4.0 }));
    try testing.expectError(error.InvalidCutoff, Decycler.init(.{ .cutoff = 4.999999 }));
    try testing.expectError(error.InvalidCutoff, Decycler.init(.{ .cutoff = 0.0 }));
    try testing.expectError(error.InvalidCutoff, Decycler.init(.{ .cutoff = -5.0 }));
    try testing.expectError(error.InvalidCutoff, Decycler.init(.{ .cutoff = math.nan(f64) }));
    try testing.expectError(error.InvalidCutoff, Decycler.init(.{ .cutoff = math.inf(f64) }));
    try testing.expectError(error.UnstablePoles, Decycler.init(.{ .cutoff = 1e300 }));
}
