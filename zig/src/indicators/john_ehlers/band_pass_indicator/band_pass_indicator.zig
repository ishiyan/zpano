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
const build_metadata_mod = @import("../../core/build_metadata.zig");
const component_triple_mnemonic_mod = @import("../../core/component_triple_mnemonic.zig");
const descriptor_mod = @import("../../core/descriptor.zig");
const identifier_mod = @import("../../core/identifier.zig");
const metadata_mod = @import("../../core/metadata.zig");
const shape_mod = @import("../../core/outputs/shape.zig");

const OutputArray = indicator_mod.OutputArray;
const Identifier = identifier_mod.Identifier;
const Metadata = metadata_mod.Metadata;

const two_pi: f64 = 2.0 * math.pi;
const agc_decay: f64 = 0.991;
const prime_count: usize = 4;
const mnemonic_buffer_size: usize = 64;
const description_buffer_size: usize = 128;

/// Output indices for Ehlers' Band-Pass Indicator.
pub const BandPassIndicatorOutput = enum(u8) {
    signal = 1,
    trigger = 2,
};

/// Parameters to create a `BandPassIndicator`.
///
/// Defaults correspond to Ehlers' Cycle Analytics for Traders Listing 5-1 settings.
pub const BandPassIndicatorParams = struct {
    period: f64 = 20.0,
    bandwidth: f64 = 0.3,
    bar_component: ?bar_component.BarComponent = null,
    quote_component: ?quote_component.QuoteComponent = null,
    trade_component: ?trade_component.TradeComponent = null,
};

pub const Params = BandPassIndicatorParams;

pub fn defaultParams() BandPassIndicatorParams {
    return .{};
}

pub const Error = error{
    InvalidPeriod,
    InvalidBandwidth,
    UnstablePoles,
    InvalidSample,
    NumericOverflow,
    MnemonicTooLong,
};

fn normalizeZero(number: f64) f64 {
    return if (number == 0.0) 0.0 else number;
}

fn highPassAlpha(angle: f64) Error!f64 {
    const cosine = @cos(angle);
    const value = (cosine + @sin(angle) - 1.0) / cosine;
    if (!(value > 0.0 and value < 2.0)) {
        return error.UnstablePoles;
    }
    return value;
}

fn formatMnemonicInternal(
    buffer: []u8,
    prefix: []const u8,
    params: BandPassIndicatorParams,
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
        normalizeZero(params.period),
        normalizeZero(params.bandwidth),
        comp_suffix,
    }) catch return error.MnemonicTooLong;
}

/// Builds the primary signal mnemonic into `buffer`.
pub fn mnemonic(buffer: []u8, params: BandPassIndicatorParams) Error![]const u8 {
    return formatMnemonicInternal(buffer, "bpi", params);
}

/// Builds the trigger mnemonic into `buffer`.
pub fn triggerMnemonic(buffer: []u8, params: BandPassIndicatorParams) Error![]const u8 {
    return formatMnemonicInternal(buffer, "bpi-trig", params);
}

/// AGC-normalized band-pass signal and high-passed trigger per observation.
pub const BandPassOutput = struct {
    signal: f64,
    trigger: f64,
};

/// Snapshot of committed internal Band-Pass Indicator state.
pub const BandPassState = struct {
    accepted_samples: usize,
    high_pass: f64,
    band_pass: f64,
    peak: f64,
    signal: f64,
    trigger: f64,
};

pub const ResolvedParams = struct {
    period: f64,
    bandwidth: f64,
};

/// Ehlers' Band-Pass Indicator (Cycle Analytics for Traders, Chapter 5, Listing 5-1).
pub const BandPassIndicator = struct {
    resolved: ResolvedParams,
    front_gain: f64,
    front_pole: f64,
    trigger_gain: f64,
    trigger_pole: f64,
    beta: f64,
    bp_alpha: f64,
    sample_count: usize = 0,
    price_previous: f64 = 0.0,
    hp_previous: f64 = 0.0,
    hp_older: f64 = 0.0,
    bp_previous: f64 = 0.0,
    bp_older: f64 = 0.0,
    peak: f64 = 0.0,
    signal_state: f64 = 0.0,
    trigger_state: f64 = 0.0,
    last_output: BandPassOutput,
    bar_func: bar_component.BarFunc,
    quote_func: quote_component.QuoteFunc,
    trade_func: trade_component.TradeFunc,
    mnemonic_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_len: usize = 0,
    description_storage: [description_buffer_size]u8 = undefined,
    description_len: usize = 0,
    mnemonic_trigger_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_trigger_len: usize = 0,
    description_trigger_storage: [description_buffer_size]u8 = undefined,
    description_trigger_len: usize = 0,

    pub fn init(params: BandPassIndicatorParams) Error!BandPassIndicator {
        if (!math.isFinite(params.period) or params.period < 6.0) {
            return error.InvalidPeriod;
        }
        if (!math.isFinite(params.bandwidth) or !(params.bandwidth > 0.0 and params.bandwidth < params.period / 6.0)) {
            return error.InvalidBandwidth;
        }

        const front_alpha = try highPassAlpha(two_pi * 0.25 * params.bandwidth / params.period);
        const trigger_alpha = try highPassAlpha(two_pi * 1.5 * params.bandwidth / params.period);
        const front_gain = 1.0 + front_alpha / 2.0;
        const front_pole = 1.0 - front_alpha;
        const trigger_gain = 1.0 + trigger_alpha / 2.0;
        const trigger_pole = 1.0 - trigger_alpha;
        const beta = @cos(two_pi / params.period);
        const gamma = 1.0 / @cos(two_pi * params.bandwidth / params.period);
        const bp_alpha = gamma - @sqrt(gamma * gamma - 1.0);
        if (!(bp_alpha > 0.0 and bp_alpha < 1.0 and @abs(front_pole) < 1.0 and @abs(trigger_pole) < 1.0)) {
            return error.UnstablePoles;
        }

        const bar_comp = params.bar_component orelse bar_component.default_bar_component;
        const quote_comp = params.quote_component orelse quote_component.default_quote_component;
        const trade_comp = params.trade_component orelse trade_component.default_trade_component;

        var mnemonic_storage: [mnemonic_buffer_size]u8 = undefined;
        const primary_mnemonic = try mnemonic(&mnemonic_storage, params);

        var description_storage: [description_buffer_size]u8 = undefined;
        const primary_description = std.fmt.bufPrint(
            &description_storage,
            "Band-pass indicator {s}",
            .{primary_mnemonic},
        ) catch return error.MnemonicTooLong;

        var mnemonic_trigger_storage: [mnemonic_buffer_size]u8 = undefined;
        const secondary_mnemonic = try triggerMnemonic(&mnemonic_trigger_storage, params);

        var description_trigger_storage: [description_buffer_size]u8 = undefined;
        const secondary_description = std.fmt.bufPrint(
            &description_trigger_storage,
            "Band-pass indicator trigger {s}",
            .{secondary_mnemonic},
        ) catch return error.MnemonicTooLong;

        return .{
            .resolved = .{
                .period = params.period,
                .bandwidth = params.bandwidth,
            },
            .front_gain = front_gain,
            .front_pole = front_pole,
            .trigger_gain = trigger_gain,
            .trigger_pole = trigger_pole,
            .beta = beta,
            .bp_alpha = bp_alpha,
            .last_output = .{
                .signal = math.nan(f64),
                .trigger = math.nan(f64),
            },
            .bar_func = bar_component.componentValue(bar_comp),
            .quote_func = quote_component.componentValue(quote_comp),
            .trade_func = trade_component.componentValue(trade_comp),
            .mnemonic_storage = mnemonic_storage,
            .mnemonic_len = primary_mnemonic.len,
            .description_storage = description_storage,
            .description_len = primary_description.len,
            .mnemonic_trigger_storage = mnemonic_trigger_storage,
            .mnemonic_trigger_len = secondary_mnemonic.len,
            .description_trigger_storage = description_trigger_storage,
            .description_trigger_len = secondary_description.len,
        };
    }

    pub fn initDefault() Error!BandPassIndicator {
        return init(defaultParams());
    }

    pub fn deinit(self: *BandPassIndicator) void {
        _ = self;
    }

    pub fn reset(self: *BandPassIndicator) void {
        self.sample_count = 0;
        self.price_previous = 0.0;
        self.hp_previous = 0.0;
        self.hp_older = 0.0;
        self.bp_previous = 0.0;
        self.bp_older = 0.0;
        self.peak = 0.0;
        self.signal_state = 0.0;
        self.trigger_state = 0.0;
        self.last_output = .{
            .signal = math.nan(f64),
            .trigger = math.nan(f64),
        };
    }

    pub fn fixSlices(self: *BandPassIndicator) void {
        _ = self;
    }

    pub fn mnemonicText(self: *const BandPassIndicator) []const u8 {
        return self.mnemonic_storage[0..self.mnemonic_len];
    }

    fn descriptionText(self: *const BandPassIndicator) []const u8 {
        return self.description_storage[0..self.description_len];
    }

    pub fn triggerMnemonicText(self: *const BandPassIndicator) []const u8 {
        return self.mnemonic_trigger_storage[0..self.mnemonic_trigger_len];
    }

    fn triggerDescriptionText(self: *const BandPassIndicator) []const u8 {
        return self.description_trigger_storage[0..self.description_trigger_len];
    }

    pub fn parameters(self: *const BandPassIndicator) ResolvedParams {
        return self.resolved;
    }

    pub fn period(self: *const BandPassIndicator) f64 {
        return self.resolved.period;
    }

    pub fn bandwidth(self: *const BandPassIndicator) f64 {
        return self.resolved.bandwidth;
    }

    pub fn warmupBars(self: *const BandPassIndicator) usize {
        _ = self;
        return prime_count - 1;
    }

    pub fn samplesSeen(self: *const BandPassIndicator) usize {
        return self.sample_count;
    }

    pub fn signal(self: *const BandPassIndicator) f64 {
        return self.last_output.signal;
    }

    pub fn trigger(self: *const BandPassIndicator) f64 {
        return self.last_output.trigger;
    }

    pub fn output(self: *const BandPassIndicator) BandPassOutput {
        return self.last_output;
    }

    pub fn state(self: *const BandPassIndicator) BandPassState {
        return .{
            .accepted_samples = self.sample_count,
            .high_pass = self.hp_previous,
            .band_pass = self.bp_previous,
            .peak = self.peak,
            .signal = self.signal_state,
            .trigger = self.trigger_state,
        };
    }

    pub fn tryUpdate(self: *BandPassIndicator, sample: f64) Error!BandPassOutput {
        if (math.isInf(sample)) {
            return error.InvalidSample;
        }
        if (math.isNan(sample)) {
            return .{
                .signal = math.nan(f64),
                .trigger = math.nan(f64),
            };
        }

        const high_pass = self.front_gain * (sample - self.price_previous) + self.front_pole * self.hp_previous;
        const alpha = self.bp_alpha;
        var band_pass = 0.5 * (1.0 - alpha) * (high_pass - self.hp_older) +
            self.beta * (1.0 + alpha) * self.bp_previous -
            alpha * self.bp_older;
        if (self.sample_count < 2) {
            band_pass = 0.0;
        }

        var next_peak = agc_decay * self.peak;
        if (@abs(band_pass) > next_peak) {
            next_peak = @abs(band_pass);
        }
        const next_signal = if (next_peak != 0.0) band_pass / next_peak else self.signal_state;
        const next_trigger = self.trigger_gain * (next_signal - self.signal_state) +
            self.trigger_pole * self.trigger_state;

        if (!math.isFinite(high_pass) or
            !math.isFinite(band_pass) or
            !math.isFinite(next_peak) or
            !math.isFinite(next_signal) or
            !math.isFinite(next_trigger))
        {
            return error.NumericOverflow;
        }

        self.price_previous = sample;
        self.hp_older = self.hp_previous;
        self.hp_previous = high_pass;
        self.bp_older = self.bp_previous;
        self.bp_previous = band_pass;
        self.peak = next_peak;
        self.signal_state = next_signal;
        self.trigger_state = next_trigger;
        self.sample_count += 1;

        const computed: BandPassOutput = if (self.sample_count >= prime_count) .{
            .signal = next_signal,
            .trigger = next_trigger,
        } else .{
            .signal = math.nan(f64),
            .trigger = math.nan(f64),
        };
        self.last_output = computed;
        return computed;
    }

    pub fn update(self: *BandPassIndicator, sample: f64) BandPassOutput {
        return self.tryUpdate(sample) catch @panic("BandPassIndicator.update failed");
    }

    pub const updateSample = update;

    fn wrapEntity(time: i64, out_value: BandPassOutput) OutputArray {
        var arr = OutputArray{};
        arr.append(.{ .scalar = .{ .time = time, .value = out_value.signal } });
        arr.append(.{ .scalar = .{ .time = time, .value = out_value.trigger } });
        return arr;
    }

    pub fn updateScalar(self: *BandPassIndicator, sample: *const Scalar) OutputArray {
        return wrapEntity(sample.time, self.update(sample.value));
    }

    pub fn updateBar(self: *BandPassIndicator, sample: *const Bar) OutputArray {
        return wrapEntity(sample.time, self.update(self.bar_func(sample.*)));
    }

    pub fn updateQuote(self: *BandPassIndicator, sample: *const Quote) OutputArray {
        return wrapEntity(sample.time, self.update(self.quote_func(sample.*)));
    }

    pub fn updateTrade(self: *BandPassIndicator, sample: *const Trade) OutputArray {
        return wrapEntity(sample.time, self.update(self.trade_func(sample.*)));
    }

    pub fn isPrimed(self: *const BandPassIndicator) bool {
        return self.sample_count >= prime_count;
    }

    pub fn getMetadata(self: *const BandPassIndicator, out: *Metadata) void {
        const primary_mnemonic = self.mnemonicText();
        const primary_description = self.descriptionText();
        const texts = [_]build_metadata_mod.OutputText{
            .{ .mnemonic = primary_mnemonic, .description = primary_description },
            .{
                .mnemonic = self.triggerMnemonicText(),
                .description = self.triggerDescriptionText(),
            },
        };
        build_metadata_mod.buildMetadata(out, .band_pass_indicator, primary_mnemonic, primary_description, &texts);
    }

    pub fn indicator(self: *BandPassIndicator) indicator_mod.Indicator {
        return .{
            .ptr = @ptrCast(self),
            .vtable = &vtable,
        };
    }

    const vtable = indicator_mod.Indicator.GenVTable(BandPassIndicator);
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
    try testing.expect(@abs(actual - expected) <= tolerance);
}

fn verifyReferenceCase(
    params: Params,
    input_close: *const [252]f64,
    expected_signal: *const [252]f64,
    expected_trigger: *const [252]f64,
) !void {
    var instance = try BandPassIndicator.init(params);
    defer instance.deinit();
    try testing.expectEqual(@as(usize, 3), instance.warmupBars());

    for (0..252) |bar_index| {
        const computed = instance.update(input_close[bar_index]);
        try testing.expectEqual(bar_index + 1 >= prime_count, instance.isPrimed());
        try expectCloseOrNan(computed.signal, expected_signal[bar_index], fixture_tolerance);
        try expectCloseOrNan(computed.trigger, expected_trigger[bar_index], fixture_tolerance);
        try expectCloseOrNan(instance.signal(), expected_signal[bar_index], fixture_tolerance);
        try expectCloseOrNan(instance.trigger(), expected_trigger[bar_index], fixture_tolerance);
    }
}

test "BandPassIndicator reference vectors (12 combinations)" {
    const input_close = testdata.testInput();

    const cases = [_]struct {
        params: Params,
        signal_fn: *const fn () [252]f64,
        trigger_fn: *const fn () [252]f64,
    }{
        .{ .params = .{ .period = 20.0, .bandwidth = 0.3 }, .signal_fn = &testdata.expectedP20_B0_3_SIGNAL, .trigger_fn = &testdata.expectedP20_B0_3_TRIGGER },
        .{ .params = .{ .period = 10.0, .bandwidth = 0.3 }, .signal_fn = &testdata.expectedP10_B0_3_SIGNAL, .trigger_fn = &testdata.expectedP10_B0_3_TRIGGER },
        .{ .params = .{ .period = 40.0, .bandwidth = 0.3 }, .signal_fn = &testdata.expectedP40_B0_3_SIGNAL, .trigger_fn = &testdata.expectedP40_B0_3_TRIGGER },
        .{ .params = .{ .period = 60.0, .bandwidth = 0.3 }, .signal_fn = &testdata.expectedP60_B0_3_SIGNAL, .trigger_fn = &testdata.expectedP60_B0_3_TRIGGER },
        .{ .params = .{ .period = 20.0, .bandwidth = 0.1 }, .signal_fn = &testdata.expectedP20_B0_1_SIGNAL, .trigger_fn = &testdata.expectedP20_B0_1_TRIGGER },
        .{ .params = .{ .period = 20.0, .bandwidth = 0.7 }, .signal_fn = &testdata.expectedP20_B0_7_SIGNAL, .trigger_fn = &testdata.expectedP20_B0_7_TRIGGER },
        .{ .params = .{ .period = 20.5, .bandwidth = 0.3 }, .signal_fn = &testdata.expectedP20_5_B0_3_SIGNAL, .trigger_fn = &testdata.expectedP20_5_B0_3_TRIGGER },
        .{ .params = .{ .period = 10.0, .bandwidth = 0.7 }, .signal_fn = &testdata.expectedP10_B0_7_SIGNAL, .trigger_fn = &testdata.expectedP10_B0_7_TRIGGER },
        .{ .params = .{ .period = 6.0, .bandwidth = 0.3 }, .signal_fn = &testdata.expectedP6_B0_3_SIGNAL, .trigger_fn = &testdata.expectedP6_B0_3_TRIGGER },
        .{ .params = .{ .period = 6.0, .bandwidth = 0.7 }, .signal_fn = &testdata.expectedP6_B0_7_SIGNAL, .trigger_fn = &testdata.expectedP6_B0_7_TRIGGER },
        .{ .params = .{ .period = 100.0, .bandwidth = 0.3 }, .signal_fn = &testdata.expectedP100_B0_3_SIGNAL, .trigger_fn = &testdata.expectedP100_B0_3_TRIGGER },
        .{ .params = .{ .period = 252.0, .bandwidth = 0.3 }, .signal_fn = &testdata.expectedP252_B0_3_SIGNAL, .trigger_fn = &testdata.expectedP252_B0_3_TRIGGER },
    };

    for (cases) |item| {
        const expected_signal = item.signal_fn();
        const expected_trigger = item.trigger_fn();
        try verifyReferenceCase(item.params, &input_close, &expected_signal, &expected_trigger);
    }
}

test "BandPassIndicator mnemonics, metadata, and descriptor" {
    var buffer: [mnemonic_buffer_size]u8 = undefined;
    try testing.expectEqualStrings("bpi(20, 0.3)", try mnemonic(&buffer, defaultParams()));
    try testing.expectEqualStrings("bpi-trig(20, 0.3)", try triggerMnemonic(&buffer, defaultParams()));
    try testing.expectEqualStrings(
        "bpi(0, 0.3)",
        try mnemonic(&buffer, .{ .period = -0.0, .bandwidth = 0.3 }),
    );
    try testing.expectEqualStrings(
        "bpi(20.5, 0.7)",
        try mnemonic(&buffer, .{ .period = 20.5, .bandwidth = 0.7 }),
    );
    try testing.expectEqualStrings(
        "bpi(10, 0.3, hl/2)",
        try mnemonic(&buffer, .{ .period = 10.0, .bandwidth = 0.3, .bar_component = .median }),
    );
    try testing.expectEqualStrings(
        "bpi(10, 0.3, b)",
        try mnemonic(&buffer, .{ .period = 10.0, .bandwidth = 0.3, .quote_component = .bid }),
    );
    try testing.expectEqualStrings(
        "bpi(10, 0.3, v)",
        try mnemonic(&buffer, .{ .period = 10.0, .bandwidth = 0.3, .trade_component = .volume }),
    );
    try testing.expectEqualStrings(
        "bpi(10, 0.3, hlc/3, a)",
        try mnemonic(&buffer, .{ .period = 10.0, .bandwidth = 0.3, .bar_component = .typical, .quote_component = .ask }),
    );
    try testing.expectEqualStrings(
        "bpi(10, 0.3, o, v)",
        try mnemonic(&buffer, .{ .period = 10.0, .bandwidth = 0.3, .bar_component = .open, .trade_component = .volume }),
    );
    try testing.expectEqualStrings(
        "bpi(10, 0.3, spread bp, v)",
        try mnemonic(&buffer, .{ .period = 10.0, .bandwidth = 0.3, .quote_component = .spread_bp, .trade_component = .volume }),
    );
    try testing.expectEqualStrings(
        "bpi-trig(20.5, 0.3, hlcc/4, (bas+abs)/(bs+as), v)",
        try triggerMnemonic(&buffer, .{
            .period = 20.5,
            .bandwidth = 0.3,
            .bar_component = .weighted,
            .quote_component = .weighted_mid,
            .trade_component = .volume,
        }),
    );

    var instance = try BandPassIndicator.initDefault();
    defer instance.deinit();
    var meta: Metadata = undefined;
    instance.getMetadata(&meta);
    try testing.expectEqual(Identifier.band_pass_indicator, meta.identifier);
    try testing.expectEqualStrings("bpi(20, 0.3)", meta.mnemonic);
    try testing.expectEqualStrings("Band-pass indicator bpi(20, 0.3)", meta.description);
    try testing.expectEqual(@as(usize, 2), meta.outputs_len);
    try testing.expectEqual(@as(u8, @intFromEnum(BandPassIndicatorOutput.signal)), meta.outputs_buf[0].kind);
    try testing.expectEqual(shape_mod.Shape.scalar, meta.outputs_buf[0].shape);
    try testing.expectEqualStrings("bpi(20, 0.3)", meta.outputs_buf[0].mnemonic);
    try testing.expectEqual(@as(u8, @intFromEnum(BandPassIndicatorOutput.trigger)), meta.outputs_buf[1].kind);
    try testing.expectEqual(shape_mod.Shape.scalar, meta.outputs_buf[1].shape);
    try testing.expectEqualStrings("bpi-trig(20, 0.3)", meta.outputs_buf[1].mnemonic);
    try testing.expectEqualStrings("Band-pass indicator trigger bpi-trig(20, 0.3)", meta.outputs_buf[1].description);

    const descriptor = descriptor_mod.descriptorOf(.band_pass_indicator).?;
    try testing.expectEqualStrings("John Ehlers", descriptor.family);
    try testing.expectEqual(@as(usize, 2), descriptor.outputs.len);
}

test "BandPassIndicator entity routing, analytic properties, NaN, overflow, and validation" {
    const input_close = testdata.testInput();
    const input_open = testdata.testOpen();
    const input_high = testdata.testHigh();
    const input_low = testdata.testLow();

    var bar_open = try BandPassIndicator.init(.{ .bar_component = .open });
    defer bar_open.deinit();
    var direct_open = try BandPassIndicator.initDefault();
    defer direct_open.deinit();

    for (0..30) |bar_index| {
        const bar = Bar{
            .time = @intCast(bar_index),
            .open = input_open[bar_index],
            .high = input_high[bar_index],
            .low = input_low[bar_index],
            .close = input_close[bar_index],
            .volume = 1000.0,
        };
        const wrapped = bar_open.updateBar(&bar);
        const direct = direct_open.update(input_open[bar_index]);
        try testing.expectEqual(@as(usize, 2), wrapped.len);
        try expectCloseOrNan(wrapped.values[0].scalar.value, direct.signal, exact_tolerance);
        try expectCloseOrNan(wrapped.values[1].scalar.value, direct.trigger, exact_tolerance);
    }

    var base_ind = try BandPassIndicator.initDefault();
    defer base_ind.deinit();
    var scaled_ind = try BandPassIndicator.initDefault();
    defer scaled_ind.deinit();

    const angle = 1.5 * 0.3 * two_pi / 20.0;
    const alpha = (@cos(angle) + @sin(angle) - 1.0) / @cos(angle);
    var previous_signal: f64 = 0.0;
    var previous_trigger: f64 = 0.0;
    var max_difference: f64 = 0.0;
    for (0..252) |bar_index| {
        const price = input_close[bar_index];
        _ = base_ind.update(price);
        _ = scaled_ind.update(price * 8.0);
        const current_state = base_ind.state();
        const scaled_state = scaled_ind.state();
        if (bar_index < 2) {
            try testing.expectEqual(@as(f64, 0.0), current_state.band_pass);
        }
        try testing.expect(@abs(current_state.signal) <= 1.0);
        const expected_trigger = (1.0 + alpha / 2.0) * (current_state.signal - previous_signal) +
            (1.0 - alpha) * previous_trigger;
        try expectCloseOrNan(current_state.trigger, expected_trigger, exact_tolerance);
        try expectCloseOrNan(current_state.signal, scaled_state.signal, exact_tolerance);
        try expectCloseOrNan(current_state.trigger, scaled_state.trigger, exact_tolerance);
        max_difference = @max(max_difference, @abs(current_state.trigger - 0.9 * previous_signal));
        previous_signal = current_state.signal;
        previous_trigger = current_state.trigger;
    }
    try testing.expect(max_difference > 0.2);

    var zero_ind = try BandPassIndicator.initDefault();
    defer zero_ind.deinit();
    for (1..9) |step| {
        const out = zero_ind.update(0.0);
        try testing.expectEqual(step >= 4, zero_ind.isPrimed());
        if (step < 4) {
            try testing.expect(math.isNan(out.signal));
            try testing.expect(math.isNan(out.trigger));
        } else {
            try testing.expectEqual(@as(f64, 0.0), out.signal);
            try testing.expectEqual(@as(f64, 0.0), out.trigger);
        }
    }

    var subject = try BandPassIndicator.initDefault();
    defer subject.deinit();
    var clean = try BandPassIndicator.initDefault();
    defer clean.deinit();
    for (0..40) |bar_index| {
        if (bar_index == 0 or bar_index == 2 or bar_index == 15) {
            const before_state = subject.state();
            const nan_out = subject.update(math.nan(f64));
            try testing.expect(math.isNan(nan_out.signal));
            try testing.expect(math.isNan(nan_out.trigger));
            try testing.expectEqual(before_state, subject.state());
        }
        const sub_out = subject.update(input_close[bar_index]);
        const clean_out = clean.update(input_close[bar_index]);
        try expectCloseOrNan(sub_out.signal, clean_out.signal, exact_tolerance);
        try expectCloseOrNan(sub_out.trigger, clean_out.trigger, exact_tolerance);
    }

    const snapshot = subject.state();
    try testing.expectError(error.InvalidSample, subject.tryUpdate(math.inf(f64)));
    try testing.expectEqual(snapshot, subject.state());

    var overflow_ind = try BandPassIndicator.initDefault();
    defer overflow_ind.deinit();
    _ = overflow_ind.update(-1e308);
    const overflow_before = overflow_ind.state();
    try testing.expectError(error.NumericOverflow, overflow_ind.tryUpdate(1e308));
    try testing.expectEqual(overflow_before, overflow_ind.state());

    subject.reset();
    var fresh = try BandPassIndicator.initDefault();
    defer fresh.deinit();
    try testing.expectEqual(fresh.state(), subject.state());
    for (0..30) |bar_index| {
        try expectCloseOrNan(
            subject.update(input_close[bar_index]).trigger,
            fresh.update(input_close[bar_index]).trigger,
            exact_tolerance,
        );
    }

    try testing.expectError(error.InvalidPeriod, BandPassIndicator.init(.{ .period = 5.0 }));
    try testing.expectError(error.InvalidPeriod, BandPassIndicator.init(.{ .period = math.nan(f64) }));
    try testing.expectError(error.InvalidBandwidth, BandPassIndicator.init(.{ .bandwidth = 0.0 }));
    try testing.expectError(error.InvalidBandwidth, BandPassIndicator.init(.{ .bandwidth = -0.1 }));
    try testing.expectError(error.InvalidBandwidth, BandPassIndicator.init(.{ .period = 6.0, .bandwidth = 1.0 }));
    try testing.expectError(error.UnstablePoles, BandPassIndicator.init(.{ .bandwidth = 1e-300 }));
    try testing.expectError(error.UnstablePoles, BandPassIndicator.init(.{ .period = 1e300 }));
}
