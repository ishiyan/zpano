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

const min_period: f64 = 1.0;
const passthrough_count: usize = 3;
const mnemonic_buffer_size: usize = 64;
const description_buffer_size: usize = 128;

pub const UltimateSmootherOutput = enum(u8) {
    value = 1,
};

pub const UltimateSmootherParams = struct {
    period: f64 = 20.0,
    bar_component: ?bar_component.BarComponent = null,
    quote_component: ?quote_component.QuoteComponent = null,
    trade_component: ?trade_component.TradeComponent = null,
};

pub const Params = UltimateSmootherParams;

pub fn defaultParams() UltimateSmootherParams {
    return .{};
}

pub const Error = error{
    InvalidPeriod,
    InvalidSample,
    NumericOverflow,
    MnemonicTooLong,
};

pub const UltimateSmootherState = struct {
    accepted_samples: usize,
    price_1: f64,
    price_2: f64,
    output_1: f64,
    output_2: f64,
};

pub const ResolvedParams = struct {
    period: f64,
};

fn normalizeZero(number: f64) f64 {
    return if (number == 0.0) 0.0 else number;
}

pub fn mnemonic(storage: []u8, params: UltimateSmootherParams) Error![]const u8 {
    var triple_storage: [64]u8 = undefined;
    const suffix = component_triple_mnemonic_mod.componentTripleMnemonic(
        &triple_storage,
        params.bar_component orelse bar_component.default_bar_component,
        params.quote_component orelse quote_component.default_quote_component,
        params.trade_component orelse trade_component.default_trade_component,
    );
    return std.fmt.bufPrint(storage, "ulsm({d}{s})", .{
        normalizeZero(params.period),
        suffix,
    }) catch return error.MnemonicTooLong;
}

pub const formatMnemonic = mnemonic;

pub const UltimateSmoother = struct {
    line: LineIndicator,
    resolved: ResolvedParams,
    c1: f64,
    c2: f64,
    c3: f64,

    samples_seen: usize = 0,
    price_1: f64 = 0.0,
    price_2: f64 = 0.0,
    output_1: f64 = 0.0,
    output_2: f64 = 0.0,
    current_value: f64 = math.nan(f64),

    mnemonic_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_len: usize = 0,
    description_storage: [description_buffer_size]u8 = undefined,
    description_len: usize = 0,

    pub fn init(params: UltimateSmootherParams) Error!UltimateSmoother {
        if (!math.isFinite(params.period) or params.period < min_period) {
            return error.InvalidPeriod;
        }

        const angle = @sqrt(@as(f64, 2.0)) * math.pi / params.period;
        const a1 = @exp(-angle);
        const b1 = 2.0 * a1 * @cos(angle);
        const c2 = b1;
        const c3 = -a1 * a1;
        const c1 = (1.0 + c2 - c3) / 4.0;

        var mnemonic_storage: [mnemonic_buffer_size]u8 = undefined;
        const mnemonic_slice = try mnemonic(&mnemonic_storage, params);
        const mnemonic_len = mnemonic_slice.len;

        var description_storage: [description_buffer_size]u8 = undefined;
        const description_slice = std.fmt.bufPrint(
            &description_storage,
            "Ultimate Smoother {s}",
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
            .resolved = .{ .period = params.period },
            .c1 = c1,
            .c2 = c2,
            .c3 = c3,
            .samples_seen = 0,
            .price_1 = 0.0,
            .price_2 = 0.0,
            .output_1 = 0.0,
            .output_2 = 0.0,
            .current_value = math.nan(f64),
            .mnemonic_storage = mnemonic_storage,
            .mnemonic_len = mnemonic_len,
            .description_storage = description_storage,
            .description_len = description_len,
        };
    }

    pub fn initDefault() Error!UltimateSmoother {
        return init(defaultParams());
    }

    pub fn deinit(self: *UltimateSmoother) void {
        _ = self;
    }

    pub fn fixSlices(self: *UltimateSmoother) void {
        self.line.mnemonic = self.mnemonic_storage[0..self.mnemonic_len];
        self.line.description = self.description_storage[0..self.description_len];
    }

    pub fn reset(self: *UltimateSmoother) void {
        self.samples_seen = 0;
        self.price_1 = 0.0;
        self.price_2 = 0.0;
        self.output_1 = 0.0;
        self.output_2 = 0.0;
        self.current_value = math.nan(f64);
    }

    pub fn mnemonicText(self: *const UltimateSmoother) []const u8 {
        return self.mnemonic_storage[0..self.mnemonic_len];
    }

    pub fn descriptionText(self: *const UltimateSmoother) []const u8 {
        return self.description_storage[0..self.description_len];
    }

    pub fn parameters(self: *const UltimateSmoother) ResolvedParams {
        return self.resolved;
    }

    pub fn period(self: *const UltimateSmoother) f64 {
        return self.resolved.period;
    }

    pub fn warmupBars(self: *const UltimateSmoother) usize {
        _ = self;
        return 0;
    }

    pub fn samplesSeen(self: *const UltimateSmoother) usize {
        return self.samples_seen;
    }

    pub fn value(self: *const UltimateSmoother) f64 {
        return self.current_value;
    }

    pub fn isPrimed(self: *const UltimateSmoother) bool {
        return self.samples_seen >= 1;
    }

    pub fn state(self: *const UltimateSmoother) UltimateSmootherState {
        return .{
            .accepted_samples = self.samples_seen,
            .price_1 = self.price_1,
            .price_2 = self.price_2,
            .output_1 = self.output_1,
            .output_2 = self.output_2,
        };
    }

    pub fn getMetadata(self: *const UltimateSmoother, out: *Metadata) void {
        const mnem = self.mnemonicText();
        const desc = self.descriptionText();
        build_metadata_mod.buildMetadata(
            out,
            .ultimate_smoother,
            mnem,
            desc,
            &[_]build_metadata_mod.OutputText{
                .{ .mnemonic = mnem, .description = desc },
            },
        );
    }

    pub fn tryUpdate(self: *UltimateSmoother, sample: f64) Error!f64 {
        if (math.isInf(sample)) {
            return error.InvalidSample;
        }
        if (math.isNan(sample)) {
            return math.nan(f64);
        }

        const candidate: f64 = if (self.samples_seen < passthrough_count)
            sample
        else
            (1.0 - self.c1) * sample +
                (2.0 * self.c1 - self.c2) * self.price_1 -
                (self.c1 + self.c3) * self.price_2 +
                self.c2 * self.output_1 +
                self.c3 * self.output_2;

        if (!math.isFinite(candidate)) {
            return error.NumericOverflow;
        }

        self.price_2 = self.price_1;
        self.price_1 = sample;
        self.output_2 = self.output_1;
        self.output_1 = candidate;
        self.samples_seen += 1;
        self.current_value = candidate;

        return candidate;
    }

    pub fn update(self: *UltimateSmoother, sample: f64) f64 {
        return self.tryUpdate(sample) catch @panic("UltimateSmoother.update: sample must be finite or NaN without overflow");
    }

    pub fn updateScalar(self: *UltimateSmoother, sample: *const Scalar) OutputArray {
        const computed = self.update(sample.value);
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateBar(self: *UltimateSmoother, sample: *const Bar) OutputArray {
        const computed = self.update(self.line.extractBar(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateQuote(self: *UltimateSmoother, sample: *const Quote) OutputArray {
        const computed = self.update(self.line.extractQuote(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateTrade(self: *UltimateSmoother, sample: *const Trade) OutputArray {
        const computed = self.update(self.line.extractTrade(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn indicator(self: *UltimateSmoother) indicator_mod.Indicator {
        return .{
            .ptr = @ptrCast(self),
            .vtable = &vtable,
        };
    }

    const vtable = indicator_mod.Indicator.GenVTable(UltimateSmoother);
};

const testing = std.testing;
const testdata = @import("testdata.zig");

const fixture_tolerance: f64 = 5e-12;
const exact_tolerance: f64 = 1e-13;

const ReferenceCase = struct {
    period_value: f64,
    expected: [252]f64,
};

fn buildReferenceCases() [12]ReferenceCase {
    return .{
        .{ .period_value = 1.0, .expected = testdata.expectedP1() },
        .{ .period_value = 2.0, .expected = testdata.expectedP2() },
        .{ .period_value = 3.0, .expected = testdata.expectedP3() },
        .{ .period_value = 5.0, .expected = testdata.expectedP5() },
        .{ .period_value = 8.0, .expected = testdata.expectedP8() },
        .{ .period_value = 10.5, .expected = testdata.expectedP10_5() },
        .{ .period_value = 15.0, .expected = testdata.expectedP15() },
        .{ .period_value = 20.0, .expected = testdata.expectedP20() },
        .{ .period_value = 30.0, .expected = testdata.expectedP30() },
        .{ .period_value = 40.0, .expected = testdata.expectedP40() },
        .{ .period_value = 60.0, .expected = testdata.expectedP60() },
        .{ .period_value = 252.0, .expected = testdata.expectedP252() },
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

test "UltimateSmoother: matches all 12 reference cases across 252 bars" {
    const input_close = testdata.testInput();
    const cases = buildReferenceCases();

    for (cases) |case_item| {
        var instance = try UltimateSmoother.init(.{ .period = case_item.period_value });
        defer instance.deinit();
        instance.fixSlices();

        try testing.expectEqual(@as(usize, 0), instance.warmupBars());
        try testing.expect(!instance.isPrimed());
        try testing.expect(math.isNan(instance.value()));

        for (input_close, 0..) |close_price, bar_index| {
            const actual = instance.update(close_price);
            try testing.expect(instance.isPrimed());
            try testing.expectEqual(bar_index + 1, instance.samplesSeen());
            if (bar_index < passthrough_count) {
                try expectCloseOrNan(actual, close_price, exact_tolerance);
            }
            try expectCloseOrNan(actual, case_item.expected[bar_index], fixture_tolerance);
            try expectCloseOrNan(instance.value(), case_item.expected[bar_index], fixture_tolerance);
        }
    }
}

test "UltimateSmoother: mnemonic, metadata, and descriptor" {
    var storage: [64]u8 = undefined;
    try testing.expectEqualStrings("ulsm(20)", try mnemonic(&storage, .{}));
    try testing.expectEqualStrings("ulsm(10.5)", try mnemonic(&storage, .{ .period = 10.5 }));
    try testing.expectEqualStrings("ulsm(15, o)", try mnemonic(&storage, .{ .period = 15.0, .bar_component = .open }));
    try testing.expectEqualStrings("ulsm(15, b)", try mnemonic(&storage, .{ .period = 15.0, .quote_component = .bid }));
    try testing.expectEqualStrings("ulsm(15, v)", try mnemonic(&storage, .{ .period = 15.0, .trade_component = .volume }));
    try testing.expectEqualStrings(
        "ulsm(15, hl/2, b)",
        try mnemonic(&storage, .{ .period = 15.0, .bar_component = .median, .quote_component = .bid }),
    );
    try testing.expectEqualStrings(
        "ulsm(15, hlc/3, v)",
        try mnemonic(&storage, .{ .period = 15.0, .bar_component = .typical, .trade_component = .volume }),
    );
    try testing.expectEqualStrings(
        "ulsm(15, a, v)",
        try mnemonic(&storage, .{ .period = 15.0, .quote_component = .ask, .trade_component = .volume }),
    );
    try testing.expectEqualStrings(
        "ulsm(15, ohlc/4, a, v)",
        try mnemonic(&storage, .{ .period = 15.0, .bar_component = .average, .quote_component = .ask, .trade_component = .volume }),
    );

    var instance = try UltimateSmoother.initDefault();
    defer instance.deinit();
    instance.fixSlices();

    var meta: Metadata = undefined;
    instance.getMetadata(&meta);
    try testing.expectEqual(Identifier.ultimate_smoother, meta.identifier);
    try testing.expectEqualStrings("ulsm(20)", meta.mnemonic);
    try testing.expectEqualStrings("Ultimate Smoother ulsm(20)", meta.description);
    try testing.expectEqual(@as(usize, 1), meta.outputs_len);
    try testing.expectEqual(@intFromEnum(UltimateSmootherOutput.value), meta.outputs_buf[0].kind);
    try testing.expectEqual(shape_mod.Shape.scalar, meta.outputs_buf[0].shape);
    try testing.expectEqualStrings("ulsm(20)", meta.outputs_buf[0].mnemonic);

    const desc = descriptor_mod.descriptorOf(.ultimate_smoother) orelse return error.TestUnexpectedResult;
    try testing.expectEqualStrings("John Ehlers", desc.family);
    try testing.expectEqual(adaptivity_mod.Adaptivity.static_, desc.adaptivity);
    try testing.expectEqual(input_requirement_mod.InputRequirement.scalar_input, desc.input_requirement);
    try testing.expectEqual(volume_usage_mod.VolumeUsage.no_volume, desc.volume_usage);
    try testing.expectEqual(@as(usize, 1), desc.outputs.len);
    try testing.expectEqual(role_mod.Role.smoother, desc.outputs[0].role);
    try testing.expectEqual(pane_mod.Pane.price, desc.outputs[0].pane);
    try testing.expectEqual(shape_mod.Shape.scalar, desc.outputs[0].shape);
}

test "UltimateSmoother: entity adapters and vtable match scalar stream" {
    const input_open = testdata.testOpen();
    const input_high = testdata.testHigh();
    const input_low = testdata.testLow();
    const input_close = testdata.testInput();

    var via_bar = try UltimateSmoother.init(.{ .period = 20.0, .bar_component = .open });
    defer via_bar.deinit();
    via_bar.fixSlices();

    var via_scalar = try UltimateSmoother.init(.{ .period = 20.0 });
    defer via_scalar.deinit();
    via_scalar.fixSlices();

    var via_quote = try UltimateSmoother.init(.{ .period = 20.0, .quote_component = .mid });
    defer via_quote.deinit();
    via_quote.fixSlices();

    var via_trade = try UltimateSmoother.init(.{ .period = 20.0, .trade_component = .price });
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

test "UltimateSmoother: constants, ramps, NaN, Inf, overflow, reset, and validation" {
    const input_close = testdata.testInput();
    const cases = buildReferenceCases();

    for (cases) |case_item| {
        var const_ind = try UltimateSmoother.init(.{ .period = case_item.period_value });
        defer const_ind.deinit();
        var ramp_ind = try UltimateSmoother.init(.{ .period = case_item.period_value });
        defer ramp_ind.deinit();

        for (0..252) |step| {
            const step_float: f64 = @floatFromInt(step);
            try expectCloseOrNan(const_ind.update(25.0), 25.0, 1e-9);
            const ramp_price = 10.0 + 0.75 * step_float;
            try expectCloseOrNan(ramp_ind.update(ramp_price), ramp_price, 1e-8);
        }
    }

    var subject = try UltimateSmoother.initDefault();
    defer subject.deinit();
    var clean = try UltimateSmoother.initDefault();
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

    var overflow_ind = try UltimateSmoother.init(.{ .period = 20.0 });
    defer overflow_ind.deinit();
    _ = overflow_ind.update(1e308);
    _ = overflow_ind.update(-1e308);
    _ = overflow_ind.update(1e308);
    const overflow_before = overflow_ind.state();
    try testing.expectError(error.NumericOverflow, overflow_ind.tryUpdate(-1e308));
    try testing.expectEqual(overflow_before, overflow_ind.state());

    subject.reset();
    var fresh = try UltimateSmoother.initDefault();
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

    try testing.expectError(error.InvalidPeriod, UltimateSmoother.init(.{ .period = 0.999999 }));
    try testing.expectError(error.InvalidPeriod, UltimateSmoother.init(.{ .period = 0.0 }));
    try testing.expectError(error.InvalidPeriod, UltimateSmoother.init(.{ .period = -5.0 }));
    try testing.expectError(error.InvalidPeriod, UltimateSmoother.init(.{ .period = math.nan(f64) }));
    try testing.expectError(error.InvalidPeriod, UltimateSmoother.init(.{ .period = math.inf(f64) }));
    try testing.expectError(error.InvalidPeriod, UltimateSmoother.init(.{ .period = -math.inf(f64) }));
}
