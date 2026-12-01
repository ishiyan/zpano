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
const build_metadata_mod = @import("../../core/build_metadata.zig");
const component_triple_mnemonic_mod = @import("../../core/component_triple_mnemonic.zig");
const descriptor_mod = @import("../../core/descriptor.zig");
const identifier_mod = @import("../../core/identifier.zig");
const indicator_mod = @import("../../core/indicator.zig");
const metadata_mod = @import("../../core/metadata.zig");
const shape_mod = @import("../../core/outputs/shape.zig");
const pane_mod = @import("../../core/pane.zig");
const role_mod = @import("../../core/role.zig");

const OutputArray = indicator_mod.OutputArray;
const Metadata = metadata_mod.Metadata;

const sqrt_two: f64 = @sqrt(2.0);
const passthrough_count: usize = 3;
const mnemonic_buffer_size: usize = 64;
const description_buffer_size: usize = 128;

/// Output indices for Ehlers' Laguerre Filter (LGFIL).
pub const LaguerreFilterOutput = enum(u8) {
    value = 1,
    ultimate_smoother = 2,
};

/// Parameters to create a `LaguerreFilter`.
///
/// Defaults correspond to Ehlers' July 2025 TASC settings (`length = 40.0`, `gamma = 0.8`).
pub const LaguerreFilterParams = struct {
    length: f64 = 40.0,
    gamma: f64 = 0.8,
    bar_component: ?bar_component.BarComponent = null,
    quote_component: ?quote_component.QuoteComponent = null,
    trade_component: ?trade_component.TradeComponent = null,
};

pub const Params = LaguerreFilterParams;

pub fn defaultParams() LaguerreFilterParams {
    return .{};
}

pub const Error = error{
    InvalidLength,
    InvalidGamma,
    InvalidSample,
    NumericOverflow,
    MnemonicTooLong,
};

fn normalizeZero(number: f64) f64 {
    return if (number == 0.0) 0.0 else number;
}

fn formatMnemonicInternal(
    buffer: []u8,
    prefix: []const u8,
    params: LaguerreFilterParams,
) Error![]const u8 {
    const bar_comp = params.bar_component orelse bar_component.default_bar_component;
    const quote_comp = params.quote_component orelse quote_component.default_quote_component;
    const trade_comp = params.trade_component orelse trade_component.default_trade_component;

    var triple_storage: [64]u8 = undefined;
    const comp_suffix = component_triple_mnemonic_mod.componentTripleMnemonic(
        &triple_storage,
        bar_comp,
        quote_comp,
        trade_comp,
    );

    return std.fmt.bufPrint(buffer, "{s}({d}, {d}{s})", .{
        prefix,
        normalizeZero(params.length),
        normalizeZero(params.gamma),
        comp_suffix,
    }) catch return error.MnemonicTooLong;
}

/// Builds the primary Laguerre filter mnemonic into `buffer`.
pub fn mnemonic(buffer: []u8, params: LaguerreFilterParams) Error![]const u8 {
    return formatMnemonicInternal(buffer, "lgfil", params);
}

/// Builds the companion L0 Ultimate Smoother mnemonic into `buffer`.
pub fn ultimateSmootherMnemonic(buffer: []u8, params: LaguerreFilterParams) Error![]const u8 {
    return formatMnemonicInternal(buffer, "lgfil-ulsm", params);
}

/// Five-tap weighted Laguerre filter and companion L0 Ultimate Smoother per observation.
pub const LaguerreFilterResult = struct {
    laguerre: f64,
    ultimate_smoother: f64,
};

/// Snapshot of committed internal Laguerre Filter state.
pub const LaguerreFilterState = struct {
    accepted_samples: usize,
    price1: f64,
    price2: f64,
    output1: f64,
    output2: f64,
    stages: [5]f64,
};

pub const ResolvedParams = struct {
    length: f64,
    gamma: f64,
};

/// Ehlers' July 2025 five-tap Laguerre Filter with Ultimate Smoother L0 stage.
pub const LaguerreFilter = struct {
    resolved: ResolvedParams,
    c1: f64,
    c2: f64,
    c3: f64,
    sample_count: usize = 0,
    price1: f64 = 0.0,
    price2: f64 = 0.0,
    output1: f64 = 0.0,
    output2: f64 = 0.0,
    stage_values: [5]f64 = @splat(0.0),
    last_output: LaguerreFilterResult,
    bar_func: bar_component.BarFunc,
    quote_func: quote_component.QuoteFunc,
    trade_func: trade_component.TradeFunc,
    mnemonic_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_len: usize = 0,
    description_storage: [description_buffer_size]u8 = undefined,
    description_len: usize = 0,
    mnemonic_smoother_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_smoother_len: usize = 0,
    description_smoother_storage: [description_buffer_size]u8 = undefined,
    description_smoother_len: usize = 0,

    pub fn init(params: LaguerreFilterParams) Error!LaguerreFilter {
        if (!math.isFinite(params.length) or params.length < 1.0) {
            return error.InvalidLength;
        }
        if (!math.isFinite(params.gamma) or !(params.gamma >= 0.0 and params.gamma < 1.0)) {
            return error.InvalidGamma;
        }

        const angle = (sqrt_two * math.pi) / params.length;
        const a1 = @exp(-angle);
        const b1 = 2.0 * a1 * @cos(angle);
        const c2 = b1;
        const c3 = -a1 * a1;
        const c1 = (1.0 + c2 - c3) / 4.0;

        const bar_comp = params.bar_component orelse bar_component.default_bar_component;
        const quote_comp = params.quote_component orelse quote_component.default_quote_component;
        const trade_comp = params.trade_component orelse trade_component.default_trade_component;

        var mnemonic_storage: [mnemonic_buffer_size]u8 = undefined;
        const primary_mnemonic = try mnemonic(&mnemonic_storage, params);

        var description_storage: [description_buffer_size]u8 = undefined;
        const primary_description = std.fmt.bufPrint(
            &description_storage,
            "Laguerre filter {s}",
            .{primary_mnemonic},
        ) catch return error.MnemonicTooLong;

        var mnemonic_smoother_storage: [mnemonic_buffer_size]u8 = undefined;
        const smoother_mnemonic = try ultimateSmootherMnemonic(&mnemonic_smoother_storage, params);

        var description_smoother_storage: [description_buffer_size]u8 = undefined;
        const smoother_description = std.fmt.bufPrint(
            &description_smoother_storage,
            "Laguerre filter Ultimate Smoother {s}",
            .{smoother_mnemonic},
        ) catch return error.MnemonicTooLong;

        return .{
            .resolved = .{
                .length = params.length,
                .gamma = params.gamma,
            },
            .c1 = c1,
            .c2 = c2,
            .c3 = c3,
            .last_output = .{
                .laguerre = math.nan(f64),
                .ultimate_smoother = math.nan(f64),
            },
            .bar_func = bar_component.componentValue(bar_comp),
            .quote_func = quote_component.componentValue(quote_comp),
            .trade_func = trade_component.componentValue(trade_comp),
            .mnemonic_storage = mnemonic_storage,
            .mnemonic_len = primary_mnemonic.len,
            .description_storage = description_storage,
            .description_len = primary_description.len,
            .mnemonic_smoother_storage = mnemonic_smoother_storage,
            .mnemonic_smoother_len = smoother_mnemonic.len,
            .description_smoother_storage = description_smoother_storage,
            .description_smoother_len = smoother_description.len,
        };
    }

    pub fn initDefault() Error!LaguerreFilter {
        return init(defaultParams());
    }

    pub fn deinit(self: *LaguerreFilter) void {
        _ = self;
    }

    pub fn reset(self: *LaguerreFilter) void {
        self.sample_count = 0;
        self.price1 = 0.0;
        self.price2 = 0.0;
        self.output1 = 0.0;
        self.output2 = 0.0;
        self.stage_values = @splat(0.0);
        self.last_output = .{
            .laguerre = math.nan(f64),
            .ultimate_smoother = math.nan(f64),
        };
    }

    pub fn fixSlices(self: *LaguerreFilter) void {
        _ = self;
    }

    pub fn mnemonicText(self: *const LaguerreFilter) []const u8 {
        return self.mnemonic_storage[0..self.mnemonic_len];
    }

    fn descriptionText(self: *const LaguerreFilter) []const u8 {
        return self.description_storage[0..self.description_len];
    }

    pub fn ultimateSmootherMnemonicText(self: *const LaguerreFilter) []const u8 {
        return self.mnemonic_smoother_storage[0..self.mnemonic_smoother_len];
    }

    fn ultimateSmootherDescriptionText(self: *const LaguerreFilter) []const u8 {
        return self.description_smoother_storage[0..self.description_smoother_len];
    }

    pub fn parameters(self: *const LaguerreFilter) ResolvedParams {
        return self.resolved;
    }

    pub fn length(self: *const LaguerreFilter) f64 {
        return self.resolved.length;
    }

    pub fn gamma(self: *const LaguerreFilter) f64 {
        return self.resolved.gamma;
    }

    pub fn warmupBars(self: *const LaguerreFilter) usize {
        _ = self;
        return 0;
    }

    pub fn samplesSeen(self: *const LaguerreFilter) usize {
        return self.sample_count;
    }

    pub fn value(self: *const LaguerreFilter) f64 {
        return self.last_output.laguerre;
    }

    pub fn laguerre(self: *const LaguerreFilter) f64 {
        return self.last_output.laguerre;
    }

    pub fn ultimateSmoother(self: *const LaguerreFilter) f64 {
        return self.last_output.ultimate_smoother;
    }

    pub fn output(self: *const LaguerreFilter) LaguerreFilterResult {
        return self.last_output;
    }

    pub fn stages(self: *const LaguerreFilter) [5]f64 {
        return self.stage_values;
    }

    pub fn state(self: *const LaguerreFilter) LaguerreFilterState {
        return .{
            .accepted_samples = self.sample_count,
            .price1 = self.price1,
            .price2 = self.price2,
            .output1 = self.output1,
            .output2 = self.output2,
            .stages = self.stage_values,
        };
    }

    pub fn tryUpdate(self: *LaguerreFilter, sample: f64) Error!LaguerreFilterResult {
        if (math.isInf(sample)) {
            return error.InvalidSample;
        }
        if (math.isNan(sample)) {
            return .{
                .laguerre = math.nan(f64),
                .ultimate_smoother = math.nan(f64),
            };
        }

        const l0 = if (self.sample_count < passthrough_count)
            sample
        else
            (1.0 - self.c1) * sample +
                (2.0 * self.c1 - self.c2) * self.price1 -
                (self.c1 + self.c3) * self.price2 +
                self.c2 * self.output1 +
                self.c3 * self.output2;

        const old_stages = self.stage_values;
        const stage_gamma = self.resolved.gamma;
        const l1 = -stage_gamma * old_stages[0] + old_stages[0] + stage_gamma * old_stages[1];
        const l2 = -stage_gamma * old_stages[1] + old_stages[1] + stage_gamma * old_stages[2];
        const l3 = -stage_gamma * old_stages[2] + old_stages[2] + stage_gamma * old_stages[3];
        const l4 = -stage_gamma * old_stages[3] + old_stages[3] + stage_gamma * old_stages[4];
        const weighted = (l0 + 4.0 * l1 + 6.0 * l2 + 4.0 * l3 + l4) / 16.0;

        if (!math.isFinite(l0) or
            !math.isFinite(l1) or
            !math.isFinite(l2) or
            !math.isFinite(l3) or
            !math.isFinite(l4) or
            !math.isFinite(weighted))
        {
            return error.NumericOverflow;
        }

        self.price2 = self.price1;
        self.price1 = sample;
        self.output2 = self.output1;
        self.output1 = l0;
        self.stage_values = .{ l0, l1, l2, l3, l4 };
        self.sample_count += 1;

        const computed = LaguerreFilterResult{
            .laguerre = weighted,
            .ultimate_smoother = l0,
        };
        self.last_output = computed;
        return computed;
    }

    pub fn update(self: *LaguerreFilter, sample: f64) LaguerreFilterResult {
        return self.tryUpdate(sample) catch @panic("LaguerreFilter.update failed");
    }

    pub const updateSample = update;

    fn wrapEntity(time: i64, out_value: LaguerreFilterResult) OutputArray {
        var arr = OutputArray{};
        arr.append(.{ .scalar = .{ .time = time, .value = out_value.laguerre } });
        arr.append(.{ .scalar = .{ .time = time, .value = out_value.ultimate_smoother } });
        return arr;
    }

    pub fn updateScalar(self: *LaguerreFilter, sample: *const Scalar) OutputArray {
        return wrapEntity(sample.time, self.update(sample.value));
    }

    pub fn updateBar(self: *LaguerreFilter, sample: *const Bar) OutputArray {
        return wrapEntity(sample.time, self.update(self.bar_func(sample.*)));
    }

    pub fn updateQuote(self: *LaguerreFilter, sample: *const Quote) OutputArray {
        return wrapEntity(sample.time, self.update(self.quote_func(sample.*)));
    }

    pub fn updateTrade(self: *LaguerreFilter, sample: *const Trade) OutputArray {
        return wrapEntity(sample.time, self.update(self.trade_func(sample.*)));
    }

    pub fn isPrimed(self: *const LaguerreFilter) bool {
        return self.sample_count >= 1;
    }

    pub fn getMetadata(self: *const LaguerreFilter, out: *Metadata) void {
        const primary_mnemonic = self.mnemonicText();
        const primary_description = self.descriptionText();
        const texts = [_]build_metadata_mod.OutputText{
            .{ .mnemonic = primary_mnemonic, .description = primary_description },
            .{
                .mnemonic = self.ultimateSmootherMnemonicText(),
                .description = self.ultimateSmootherDescriptionText(),
            },
        };
        build_metadata_mod.buildMetadata(out, .laguerre_filter, primary_mnemonic, primary_description, &texts);
    }

    pub fn indicator(self: *LaguerreFilter) indicator_mod.Indicator {
        return .{
            .ptr = @ptrCast(self),
            .vtable = &vtable,
        };
    }

    const vtable = indicator_mod.Indicator.GenVTable(LaguerreFilter);
};

const testing = std.testing;
const testdata = @import("testdata.zig");

const fixture_tolerance: f64 = 5e-13;
const exact_tolerance: f64 = 1e-14;

fn expectCloseOrNan(actual: f64, expected: f64, tolerance: f64) !void {
    if (math.isNan(expected)) {
        try testing.expect(math.isNan(actual));
        return;
    }
    try testing.expect(math.isFinite(actual));
    const scale = @max(1.0, @abs(expected));
    try testing.expect(@abs(actual - expected) <= tolerance * scale);
}

fn verifyReferenceCase(
    params: Params,
    input_close: *const [252]f64,
    expected_laguerre: *const [252]f64,
    expected_smoother: *const [252]f64,
) !void {
    var instance = try LaguerreFilter.init(params);
    defer instance.deinit();
    try testing.expectEqual(@as(usize, 0), instance.warmupBars());
    try testing.expect(!instance.isPrimed());

    for (0..252) |bar_index| {
        const computed = instance.update(input_close[bar_index]);
        try testing.expect(instance.isPrimed());
        try expectCloseOrNan(computed.laguerre, expected_laguerre[bar_index], fixture_tolerance);
        try expectCloseOrNan(computed.ultimate_smoother, expected_smoother[bar_index], fixture_tolerance);
        try expectCloseOrNan(instance.value(), expected_laguerre[bar_index], fixture_tolerance);
        try expectCloseOrNan(instance.laguerre(), expected_laguerre[bar_index], fixture_tolerance);
        try expectCloseOrNan(instance.ultimateSmoother(), expected_smoother[bar_index], fixture_tolerance);
    }
}

test "LaguerreFilter reference vectors (16 combinations)" {
    const input_close = testdata.testInput();

    const cases = [_]struct {
        params: Params,
        laguerre_fn: *const fn () [252]f64,
        smoother_fn: *const fn () [252]f64,
    }{
        .{ .params = .{ .length = 40.0, .gamma = 0.8 }, .laguerre_fn = &testdata.expectedL40_G0_8_LAGUERRE, .smoother_fn = &testdata.expectedL40_G0_8_ULTIMATE_SMOOTHER },
        .{ .params = .{ .length = 30.0, .gamma = 0.5 }, .laguerre_fn = &testdata.expectedL30_G0_5_LAGUERRE, .smoother_fn = &testdata.expectedL30_G0_5_ULTIMATE_SMOOTHER },
        .{ .params = .{ .length = 30.0, .gamma = 0.8 }, .laguerre_fn = &testdata.expectedL30_G0_8_LAGUERRE, .smoother_fn = &testdata.expectedL30_G0_8_ULTIMATE_SMOOTHER },
        .{ .params = .{ .length = 60.0, .gamma = 0.2 }, .laguerre_fn = &testdata.expectedL60_G0_2_LAGUERRE, .smoother_fn = &testdata.expectedL60_G0_2_ULTIMATE_SMOOTHER },
        .{ .params = .{ .length = 20.0, .gamma = 0.8 }, .laguerre_fn = &testdata.expectedL20_G0_8_LAGUERRE, .smoother_fn = &testdata.expectedL20_G0_8_ULTIMATE_SMOOTHER },
        .{ .params = .{ .length = 1.0, .gamma = 0.0 }, .laguerre_fn = &testdata.expectedL1_G0_LAGUERRE, .smoother_fn = &testdata.expectedL1_G0_ULTIMATE_SMOOTHER },
        .{ .params = .{ .length = 2.0, .gamma = 0.2 }, .laguerre_fn = &testdata.expectedL2_G0_2_LAGUERRE, .smoother_fn = &testdata.expectedL2_G0_2_ULTIMATE_SMOOTHER },
        .{ .params = .{ .length = 5.0, .gamma = 0.5 }, .laguerre_fn = &testdata.expectedL5_G0_5_LAGUERRE, .smoother_fn = &testdata.expectedL5_G0_5_ULTIMATE_SMOOTHER },
        .{ .params = .{ .length = 10.0, .gamma = 0.8 }, .laguerre_fn = &testdata.expectedL10_G0_8_LAGUERRE, .smoother_fn = &testdata.expectedL10_G0_8_ULTIMATE_SMOOTHER },
        .{ .params = .{ .length = 20.0, .gamma = 0.0 }, .laguerre_fn = &testdata.expectedL20_G0_LAGUERRE, .smoother_fn = &testdata.expectedL20_G0_ULTIMATE_SMOOTHER },
        .{ .params = .{ .length = 20.0, .gamma = 0.2 }, .laguerre_fn = &testdata.expectedL20_G0_2_LAGUERRE, .smoother_fn = &testdata.expectedL20_G0_2_ULTIMATE_SMOOTHER },
        .{ .params = .{ .length = 20.0, .gamma = 0.5 }, .laguerre_fn = &testdata.expectedL20_G0_5_LAGUERRE, .smoother_fn = &testdata.expectedL20_G0_5_ULTIMATE_SMOOTHER },
        .{ .params = .{ .length = 20.0, .gamma = 0.95 }, .laguerre_fn = &testdata.expectedL20_G0_95_LAGUERRE, .smoother_fn = &testdata.expectedL20_G0_95_ULTIMATE_SMOOTHER },
        .{ .params = .{ .length = 20.0, .gamma = 0.99 }, .laguerre_fn = &testdata.expectedL20_G0_99_LAGUERRE, .smoother_fn = &testdata.expectedL20_G0_99_ULTIMATE_SMOOTHER },
        .{ .params = .{ .length = 20.5, .gamma = 0.8 }, .laguerre_fn = &testdata.expectedL20_5_G0_8_LAGUERRE, .smoother_fn = &testdata.expectedL20_5_G0_8_ULTIMATE_SMOOTHER },
        .{ .params = .{ .length = 252.0, .gamma = 0.8 }, .laguerre_fn = &testdata.expectedL252_G0_8_LAGUERRE, .smoother_fn = &testdata.expectedL252_G0_8_ULTIMATE_SMOOTHER },
    };

    for (cases) |case_entry| {
        const expected_lag = case_entry.laguerre_fn();
        const expected_ulsm = case_entry.smoother_fn();
        try verifyReferenceCase(case_entry.params, &input_close, &expected_lag, &expected_ulsm);
    }
}

test "LaguerreFilter mnemonics, metadata, and descriptor" {
    var buffer: [64]u8 = undefined;
    try testing.expectEqualStrings("lgfil(40, 0.8)", try mnemonic(&buffer, defaultParams()));
    try testing.expectEqualStrings("lgfil-ulsm(40, 0.8)", try ultimateSmootherMnemonic(&buffer, defaultParams()));
    try testing.expectEqualStrings("lgfil(20.5, 0)", try mnemonic(&buffer, .{ .length = 20.5, .gamma = -0.0 }));
    try testing.expectEqualStrings("lgfil(30, 0.5, hl/2)", try mnemonic(&buffer, .{ .length = 30.0, .gamma = 0.5, .bar_component = .median }));
    try testing.expectEqualStrings("lgfil(30, 0.5, b)", try mnemonic(&buffer, .{ .length = 30.0, .gamma = 0.5, .quote_component = .bid }));
    try testing.expectEqualStrings("lgfil(30, 0.5, v)", try mnemonic(&buffer, .{ .length = 30.0, .gamma = 0.5, .trade_component = .volume }));
    try testing.expectEqualStrings("lgfil(30, 0.5, hlc/3, a)", try mnemonic(&buffer, .{
        .length = 30.0,
        .gamma = 0.5,
        .bar_component = .typical,
        .quote_component = .ask,
    }));
    try testing.expectEqualStrings("lgfil(30, 0.5, o, v)", try mnemonic(&buffer, .{
        .length = 30.0,
        .gamma = 0.5,
        .bar_component = .open,
        .trade_component = .volume,
    }));
    try testing.expectEqualStrings("lgfil(30, 0.5, spread bp, v)", try mnemonic(&buffer, .{
        .length = 30.0,
        .gamma = 0.5,
        .quote_component = .spread_bp,
        .trade_component = .volume,
    }));
    try testing.expectEqualStrings("lgfil-ulsm(20.5, 0.8, hlcc/4, (bas+abs)/(bs+as), v)", try ultimateSmootherMnemonic(&buffer, .{
        .length = 20.5,
        .gamma = 0.8,
        .bar_component = .weighted,
        .quote_component = .weighted_mid,
        .trade_component = .volume,
    }));

    var default_instance = try LaguerreFilter.initDefault();
    defer default_instance.deinit();
    var meta: Metadata = undefined;
    default_instance.getMetadata(&meta);
    try testing.expectEqual(identifier_mod.Identifier.laguerre_filter, meta.identifier);
    try testing.expectEqualStrings("lgfil(40, 0.8)", meta.mnemonic);
    try testing.expectEqual(@as(usize, 2), meta.outputs_len);
    try testing.expectEqualStrings("lgfil(40, 0.8)", meta.outputs_buf[0].mnemonic);
    try testing.expectEqualStrings("lgfil-ulsm(40, 0.8)", meta.outputs_buf[1].mnemonic);
    try testing.expectEqual(shape_mod.Shape.scalar, meta.outputs_buf[0].shape);
    try testing.expectEqual(shape_mod.Shape.scalar, meta.outputs_buf[1].shape);

    const desc = descriptor_mod.descriptorOf(.laguerre_filter).?;
    try testing.expectEqualStrings("John Ehlers", desc.family);
    try testing.expectEqual(@as(usize, 2), desc.outputs.len);
    try testing.expectEqual(role_mod.Role.smoother, desc.outputs[0].role);
    try testing.expectEqual(pane_mod.Pane.price, desc.outputs[0].pane);
    try testing.expectEqual(role_mod.Role.smoother, desc.outputs[1].role);
    try testing.expectEqual(pane_mod.Pane.price, desc.outputs[1].pane);
}

test "LaguerreFilter validation, zero-gamma identity, NaN/Inf, reset, and entity updates" {
    try testing.expectError(error.InvalidLength, LaguerreFilter.init(.{ .length = 0.0 }));
    try testing.expectError(error.InvalidLength, LaguerreFilter.init(.{ .length = 0.5 }));
    try testing.expectError(error.InvalidLength, LaguerreFilter.init(.{ .length = -1.0 }));
    try testing.expectError(error.InvalidLength, LaguerreFilter.init(.{ .length = math.nan(f64) }));
    try testing.expectError(error.InvalidLength, LaguerreFilter.init(.{ .length = math.inf(f64) }));

    try testing.expectError(error.InvalidGamma, LaguerreFilter.init(.{ .gamma = -0.1 }));
    try testing.expectError(error.InvalidGamma, LaguerreFilter.init(.{ .gamma = 1.0 }));
    try testing.expectError(error.InvalidGamma, LaguerreFilter.init(.{ .gamma = 1.1 }));
    try testing.expectError(error.InvalidGamma, LaguerreFilter.init(.{ .gamma = math.nan(f64) }));
    try testing.expectError(error.InvalidGamma, LaguerreFilter.init(.{ .gamma = math.inf(f64) }));

    const input_close = testdata.testInput();
    const input_open = testdata.testOpen();
    const input_high = testdata.testHigh();
    const input_low = testdata.testLow();

    var zero_gamma = try LaguerreFilter.init(.{ .length = 20.0, .gamma = 0.0 });
    defer zero_gamma.deinit();
    var smoother_history: [4]f64 = @splat(0.0);
    for (0..20) |bar_index| {
        const sample = input_close[bar_index];
        const computed = zero_gamma.update(sample);
        if (bar_index == 0) {
            try expectCloseOrNan(computed.ultimate_smoother, sample, exact_tolerance);
            try expectCloseOrNan(computed.laguerre, sample / 16.0, exact_tolerance);
        }
        const expected_tap = (computed.ultimate_smoother +
            4.0 * smoother_history[0] +
            6.0 * smoother_history[1] +
            4.0 * smoother_history[2] +
            smoother_history[3]) / 16.0;
        try expectCloseOrNan(computed.laguerre, expected_tap, exact_tolerance);
        const previous_history = smoother_history;
        smoother_history = .{ computed.ultimate_smoother, previous_history[0], previous_history[1], previous_history[2] };
    }

    var reference = try LaguerreFilter.init(.{ .length = 20.5, .gamma = 0.8 });
    defer reference.deinit();
    var candidate = try LaguerreFilter.init(.{ .length = 20.5, .gamma = 0.8 });
    defer candidate.deinit();

    for (input_close[0..100]) |price| {
        _ = reference.update(price);
        _ = candidate.update(price);
    }

    const state_before = candidate.state();
    const missing = candidate.update(math.nan(f64));
    try testing.expect(math.isNan(missing.laguerre));
    try testing.expect(math.isNan(missing.ultimate_smoother));
    try testing.expectEqual(state_before, candidate.state());

    try testing.expectError(error.InvalidSample, candidate.tryUpdate(math.inf(f64)));
    try testing.expectError(error.InvalidSample, candidate.tryUpdate(-math.inf(f64)));
    try testing.expectEqual(state_before, candidate.state());

    for (input_close[100..]) |price| {
        const want = reference.update(price);
        const got = candidate.update(price);
        try expectCloseOrNan(got.laguerre, want.laguerre, exact_tolerance);
        try expectCloseOrNan(got.ultimate_smoother, want.ultimate_smoother, exact_tolerance);
    }

    candidate.reset();
    try testing.expect(!candidate.isPrimed());
    try testing.expectEqual(@as(usize, 0), candidate.samplesSeen());
    try testing.expectEqual(@as([5]f64, @splat(0.0)), candidate.stages());

    const expected_l20_5 = testdata.expectedL20_5_G0_8_LAGUERRE();
    for (0..252) |bar_index| {
        const replayed = candidate.update(input_close[bar_index]);
        try expectCloseOrNan(replayed.laguerre, expected_l20_5[bar_index], fixture_tolerance);
    }

    var bar_indicator = try LaguerreFilter.init(.{
        .length = 10.0,
        .gamma = 0.5,
        .bar_component = .median,
    });
    defer bar_indicator.deinit();
    var direct_indicator = try LaguerreFilter.init(.{ .length = 10.0, .gamma = 0.5 });
    defer direct_indicator.deinit();

    for (0..15) |bar_index| {
        const bar_sample = Bar{
            .time = 1000 + @as(i64, @intCast(bar_index)),
            .open = input_open[bar_index],
            .high = input_high[bar_index],
            .low = input_low[bar_index],
            .close = input_close[bar_index],
            .volume = 1000.0,
        };
        const bar_out = bar_indicator.updateBar(&bar_sample);
        const direct_out = direct_indicator.update(bar_sample.median());
        try testing.expectEqual(@as(usize, 2), bar_out.len);
        try expectCloseOrNan(bar_out.values[0].scalar.value, direct_out.laguerre, exact_tolerance);
        try expectCloseOrNan(bar_out.values[1].scalar.value, direct_out.ultimate_smoother, exact_tolerance);
    }

    var entity_indicator = try LaguerreFilter.initDefault();
    defer entity_indicator.deinit();
    const scalar_sample = Scalar{ .time = 1, .value = 100.0 };
    const quote_sample = Quote{ .time = 2, .bid_price = 99.0, .ask_price = 101.0, .bid_size = 10.0, .ask_size = 10.0 };
    const trade_sample = Trade{ .time = 3, .price = 102.0, .volume = 5.0 };
    try testing.expectEqual(@as(usize, 2), entity_indicator.updateScalar(&scalar_sample).len);
    try testing.expectEqual(@as(usize, 2), entity_indicator.updateQuote(&quote_sample).len);
    try testing.expectEqual(@as(usize, 2), entity_indicator.updateTrade(&trade_sample).len);
}
