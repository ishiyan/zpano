const std = @import("std");
const math = std.math;

const entities = @import("entities");
const Bar = entities.Bar;
const Quote = entities.Quote;
const Scalar = entities.Scalar;
const Trade = entities.Trade;
const bar_component = entities.bar_component;
const quote_component = entities.quote_component;
const trade_component = entities.trade_component;
const buildMetadata = @import("../../core/build_metadata.zig").buildMetadata;
const componentTripleMnemonic = @import("../../core/component_triple_mnemonic.zig").componentTripleMnemonic;
const indicator_mod = @import("../../core/indicator.zig");
const Metadata = @import("../../core/metadata.zig").Metadata;
const output_metadata = @import("../../core/output_metadata.zig");
const OutputArray = indicator_mod.OutputArray;

const cycle_estimator = @import("../roofed_autocorrelation.zig");
const RoofedAutocorrelation = cycle_estimator.RoofedAutocorrelation;
pub const CycleState = cycle_estimator.CycleState;

const periodogram_decay = 0.995;
const tuning_factor = 0.9;
const peak_decay = 0.991;
const lead_peak_decay = 0.93;
const lead_gain = 1.3;
const lead_scale = 0.7;
const two_pi: f64 = 2.0 * math.pi;
const unavailable: BandPassOutput = .{
    .signal = math.nan(f64),
    .trigger = math.nan(f64),
    .dominant_cycle = math.nan(f64),
    .tuned_period = math.nan(f64),
};

pub const Error = error{ InvalidParameters, UnstableCoefficients, InvalidSample, ArithmeticOverflow, OutOfMemory, MnemonicTooLong };

/// The four output kinds in their stream order.
pub const AdaptiveBandPassIndicatorOutput = enum(u8) {
    signal = 1,
    trigger,
    dominant_cycle,
    tuned_period,
};

/// The four values published on a single update.
pub const BandPassOutput = struct {
    signal: f64,
    trigger: f64,
    dominant_cycle: f64,
    tuned_period: f64,
};

/// Configuration for Ehlers' Adaptive Band-Pass Indicator (ADABPI).
pub const AdaptiveBandPassIndicatorParams = struct {
    /// Shortest trial cycle in bars, at least six.
    min_period: usize = 10,
    /// Longest trial cycle in bars, at least min_period.
    max_period: usize = 48,
    /// Pearson window length, at least two or zero to use the lag.
    averaging_length: usize = 3,
    /// High-pass cutoff in bars, at least five.
    highpass_period: f64 = 48.0,
    /// Roofing SuperSmoother cutoff in bars, at least two.
    smoothing_period: f64 = 10.0,
    /// Fractional resonator bandwidth.
    bandwidth: f64 = 0.3,
    /// Bar input component, defaulting to Close.
    bar_component: ?bar_component.BarComponent = null,
    /// Quote input component, defaulting to Mid.
    quote_component: ?quote_component.QuoteComponent = null,
    /// Trade input component, defaulting to Price.
    trade_component: ?trade_component.TradeComponent = null,
};

/// Returns the reference defaults.
pub fn defaultParams() AdaptiveBandPassIndicatorParams {
    return .{};
}

/// Formats the configured ADABPI mnemonic.
pub fn mnemonic(storage: []u8, params: AdaptiveBandPassIndicatorParams) Error![]const u8 {
    var triple_storage: [64]u8 = undefined;
    const suffix = componentTripleMnemonic(
        &triple_storage,
        params.bar_component orelse bar_component.default_bar_component,
        params.quote_component orelse quote_component.default_quote_component,
        params.trade_component orelse trade_component.default_trade_component,
    );
    return std.fmt.bufPrint(storage, "adabpi({d}, {d}, {d}, {d}, {d}, {d}{s})", .{
        params.min_period,      params.max_period,       params.averaging_length,
        params.highpass_period, params.smoothing_period, params.bandwidth,
        suffix,
    }) catch error.MnemonicTooLong;
}

/// Committed diagnostics, including during warmup.
pub const BandPassState = struct {
    cycle: CycleState,
    band_pass: f64,
    peak: f64,
    signal: f64,
    trigger: f64,
    tuned_period: f64,
    lead: f64,
    lead_peak: f64,
    lead_signal: f64,

    pub fn deinit(self: *BandPassState) void {
        self.cycle.deinit();
    }
};

fn bandPassAlpha(bandwidth: f64, tuned_period: f64) f64 {
    @setFloatMode(.strict);
    const gamma = 1.0 / @cos(two_pi * bandwidth / tuned_period);
    return gamma - @sqrt(gamma * gamma - 1.0);
}

/// Tunes a band-pass resonator to the estimated dominant cycle.
/// See Ehlers' Cycle Analytics for Traders, Listing 11-4.
pub const AdaptiveBandPassIndicator = struct {
    params: AdaptiveBandPassIndicatorParams,
    required: usize,
    bar_func: bar_component.BarFunc,
    quote_func: quote_component.QuoteFunc,
    trade_func: trade_component.TradeFunc,
    cycle: RoofedAutocorrelation,
    band_pass1: f64 = 0.0,
    band_pass2: f64 = 0.0,
    signal1: f64 = 0.0,
    signal2: f64 = 0.0,
    signal3: f64 = 0.0,
    peak: f64 = 0.0,
    trigger: f64 = 0.0,
    tuned_period: f64,
    lead: f64 = 0.0,
    lead_peak: f64 = 0.0,
    lead_signal: f64 = 0.0,
    count: usize = 0,
    last_output: BandPassOutput = unavailable,
    mnemonic_storage: [output_metadata.max_mnemonic_len - 5]u8 = undefined,
    mnemonic_len: usize = 0,
    description_storage: [output_metadata.max_description_len]u8 = undefined,
    description_len: usize = 0,

    /// Creates ADABPI and allocates the history and periodogram buffers.
    pub fn init(allocator: std.mem.Allocator, params: AdaptiveBandPassIndicatorParams) Error!AdaptiveBandPassIndicator {
        const minimum: f64 = @floatFromInt(params.min_period);
        if (!(params.bandwidth > 0.0 and params.bandwidth < tuning_factor * minimum / 4.0)) return error.InvalidParameters;
        for ([_]usize{ params.min_period, params.max_period }) |period| {
            const alpha = bandPassAlpha(params.bandwidth, tuning_factor * @as(f64, @floatFromInt(period)));
            if (!(alpha > 0.0 and alpha < 1.0)) return error.UnstableCoefficients;
        }

        var cycle = try RoofedAutocorrelation.init(allocator, params.min_period, params.max_period, params.averaging_length, params.highpass_period, params.smoothing_period, periodogram_decay);
        errdefer cycle.deinit();

        var self = AdaptiveBandPassIndicator{
            .params = params,
            .required = @max(cycle.required, 4),
            .bar_func = bar_component.componentValue(params.bar_component orelse bar_component.default_bar_component),
            .quote_func = quote_component.componentValue(params.quote_component orelse quote_component.default_quote_component),
            .trade_func = trade_component.componentValue(params.trade_component orelse trade_component.default_trade_component),
            .cycle = cycle,
            .tuned_period = tuning_factor * minimum,
        };
        const text = try mnemonic(&self.mnemonic_storage, params);
        self.mnemonic_len = text.len;
        const description = std.fmt.bufPrint(&self.description_storage, "Adaptive Band-Pass Indicator (ADABPI) {s}", .{text}) catch
            return error.MnemonicTooLong;
        self.description_len = description.len;
        return self;
    }

    /// Releases all owned buffers.
    pub fn deinit(self: *AdaptiveBandPassIndicator) void {
        self.cycle.deinit();
    }

    pub fn parameters(self: *const AdaptiveBandPassIndicator) AdaptiveBandPassIndicatorParams {
        return self.params;
    }

    pub fn warmupBars(self: *const AdaptiveBandPassIndicator) usize {
        return self.required - 1;
    }

    pub fn samplesSeen(self: *const AdaptiveBandPassIndicator) usize {
        return self.count;
    }

    pub fn isPrimed(self: *const AdaptiveBandPassIndicator) bool {
        return self.count >= self.required;
    }

    pub fn output(self: *const AdaptiveBandPassIndicator) BandPassOutput {
        return self.last_output;
    }

    /// Returns independent diagnostics. The caller must deinit the snapshot.
    pub fn state(self: *const AdaptiveBandPassIndicator, allocator: std.mem.Allocator) std.mem.Allocator.Error!BandPassState {
        return .{
            .cycle = try self.cycle.state(allocator),
            .band_pass = self.band_pass1,
            .peak = self.peak,
            .signal = self.signal1,
            .trigger = self.trigger,
            .tuned_period = self.tuned_period,
            .lead = self.lead,
            .lead_peak = self.lead_peak,
            .lead_signal = self.lead_signal,
        };
    }

    /// Restores zero prehistory while retaining the configuration.
    pub fn reset(self: *AdaptiveBandPassIndicator) void {
        self.cycle.reset();
        self.band_pass1 = 0.0;
        self.band_pass2 = 0.0;
        self.signal1 = 0.0;
        self.signal2 = 0.0;
        self.signal3 = 0.0;
        self.peak = 0.0;
        self.trigger = 0.0;
        self.tuned_period = tuning_factor * @as(f64, @floatFromInt(self.params.min_period));
        self.lead = 0.0;
        self.lead_peak = 0.0;
        self.lead_signal = 0.0;
        self.count = 0;
        self.last_output = unavailable;
    }

    /// Processes one observation and reports invalid input or arithmetic.
    pub fn tryUpdate(self: *AdaptiveBandPassIndicator, sample: f64) Error!BandPassOutput {
        @setFloatMode(.strict);
        if (math.isNan(sample)) return unavailable;
        if (!math.isFinite(sample)) return error.InvalidSample;

        const candidate = try self.cycle.prepare(sample);
        const history = candidate.history;
        const dominant_cycle = candidate.dominant_cycle;
        const tuned_period = tuning_factor * dominant_cycle;
        const beta = @cos(two_pi / tuned_period);
        const alpha = bandPassAlpha(self.params.bandwidth, tuned_period);
        if (!(alpha > 0.0 and alpha < 1.0)) return error.UnstableCoefficients;

        var band_pass = 0.5 * (1.0 - alpha) * (history[0] - history[2]) +
            beta * (1.0 + alpha) * self.band_pass1 - alpha * self.band_pass2;
        if (self.count < 2) band_pass = 0.0;
        const peak = @max(peak_decay * self.peak, @abs(band_pass));
        const signal = if (peak != 0.0) band_pass / peak else self.signal1;
        const trigger = tuning_factor * self.signal1;
        const lead = lead_gain * (signal + self.signal1 - self.signal2 - self.signal3) / 4.0;
        const lead_peak = @max(lead_peak_decay * self.lead_peak, @abs(lead));
        const lead_signal = if (lead_peak != 0.0) lead_scale * lead / lead_peak else self.lead_signal;
        for ([_]f64{ band_pass, peak, signal, trigger, lead, lead_peak, lead_signal }) |value| {
            if (!math.isFinite(value)) return error.ArithmeticOverflow;
        }

        self.cycle.commit(sample, candidate);
        self.band_pass2 = self.band_pass1;
        self.band_pass1 = band_pass;
        self.signal3 = self.signal2;
        self.signal2 = self.signal1;
        self.signal1 = signal;
        self.peak = peak;
        self.trigger = trigger;
        self.tuned_period = tuned_period;
        self.lead = lead;
        self.lead_peak = lead_peak;
        self.lead_signal = lead_signal;
        self.count += 1;
        if (self.isPrimed()) self.last_output = .{
            .signal = signal,
            .trigger = trigger,
            .dominant_cycle = dominant_cycle,
            .tuned_period = tuned_period,
        };
        return self.last_output;
    }

    /// Processes one observation, panicking on invalid input or arithmetic.
    pub fn update(self: *AdaptiveBandPassIndicator, sample: f64) BandPassOutput {
        return self.tryUpdate(sample) catch |err| @panic(@errorName(err));
    }

    /// Describes the oscillator, trigger, and periods.
    pub fn getMetadata(self: *const AdaptiveBandPassIndicator, out: *Metadata) void {
        const text = self.mnemonic_storage[0..self.mnemonic_len];
        const description = self.description_storage[0..self.description_len];
        const suffix = text["adabpi".len..];
        var trigger_storage: [output_metadata.max_mnemonic_len]u8 = undefined;
        var cycle_storage: [output_metadata.max_mnemonic_len]u8 = undefined;
        var tuned_storage: [output_metadata.max_mnemonic_len]u8 = undefined;
        const trigger_text = std.fmt.bufPrint(&trigger_storage, "adabpi-trig{s}", .{suffix}) catch unreachable;
        const cycle_text = std.fmt.bufPrint(&cycle_storage, "adabpi-dc{s}", .{suffix}) catch unreachable;
        const tuned_text = std.fmt.bufPrint(&tuned_storage, "adabpi-tp{s}", .{suffix}) catch unreachable;
        buildMetadata(out, .adaptive_band_pass_indicator, text, description, &.{
            .{ .mnemonic = text, .description = description },
            .{ .mnemonic = trigger_text, .description = "Delayed signal trigger" },
            .{ .mnemonic = cycle_text, .description = "Dominant cycle in bars" },
            .{ .mnemonic = tuned_text, .description = "Tuned resonator period in bars" },
        });
    }

    fn updateEntity(self: *AdaptiveBandPassIndicator, time: i64, sample: f64) OutputArray {
        const result = self.update(sample);
        var values = OutputArray{};
        values.append(.{ .scalar = .{ .time = time, .value = result.signal } });
        values.append(.{ .scalar = .{ .time = time, .value = result.trigger } });
        values.append(.{ .scalar = .{ .time = time, .value = result.dominant_cycle } });
        values.append(.{ .scalar = .{ .time = time, .value = result.tuned_period } });
        return values;
    }

    pub fn updateScalar(self: *AdaptiveBandPassIndicator, sample: *const Scalar) OutputArray {
        return self.updateEntity(sample.time, sample.value);
    }

    pub fn updateBar(self: *AdaptiveBandPassIndicator, sample: *const Bar) OutputArray {
        return self.updateEntity(sample.time, self.bar_func(sample.*));
    }

    pub fn updateQuote(self: *AdaptiveBandPassIndicator, sample: *const Quote) OutputArray {
        return self.updateEntity(sample.time, self.quote_func(sample.*));
    }

    pub fn updateTrade(self: *AdaptiveBandPassIndicator, sample: *const Trade) OutputArray {
        return self.updateEntity(sample.time, self.trade_func(sample.*));
    }

    pub fn indicator(self: *AdaptiveBandPassIndicator) indicator_mod.Indicator {
        return .{ .ptr = @ptrCast(self), .vtable = &vtable };
    }

    const vtable = indicator_mod.Indicator.GenVTable(AdaptiveBandPassIndicator);
};

const testing = std.testing;
const fixture = @import("testdata.zig");

fn outputValues(result: BandPassOutput) [4]f64 {
    return .{ result.signal, result.trigger, result.dominant_cycle, result.tuned_period };
}

fn expectOutput(expected: [4]f64, actual: BandPassOutput) !void {
    for (expected, outputValues(actual)) |target, value| {
        if (math.isNan(target)) {
            try testing.expect(math.isNan(value));
        } else {
            try testing.expectApproxEqAbs(target, value, 1e-13 * @max(1.0, @abs(target)));
        }
    }
}

test "ADABPI streams all twelve reference cases" {
    const cases = [_]struct {
        params: AdaptiveBandPassIndicatorParams,
        expected: [4][252]f64,
    }{
        .{
            .params = .{ .min_period = 10, .max_period = 48, .averaging_length = 3, .highpass_period = 48, .smoothing_period = 10, .bandwidth = 0.3 },
            .expected = .{
                fixture.expectedP010_P148_A3_HP48_LP10_B0_3_SIGNAL(),
                fixture.expectedP010_P148_A3_HP48_LP10_B0_3_TRIGGER(),
                fixture.expectedP010_P148_A3_HP48_LP10_B0_3_DOMINANT_CYCLE(),
                fixture.expectedP010_P148_A3_HP48_LP10_B0_3_TUNED_PERIOD(),
            },
        },
        .{
            .params = .{ .min_period = 10, .max_period = 48, .averaging_length = 0, .highpass_period = 48, .smoothing_period = 10, .bandwidth = 0.3 },
            .expected = .{
                fixture.expectedP010_P148_A0_HP48_LP10_B0_3_SIGNAL(),
                fixture.expectedP010_P148_A0_HP48_LP10_B0_3_TRIGGER(),
                fixture.expectedP010_P148_A0_HP48_LP10_B0_3_DOMINANT_CYCLE(),
                fixture.expectedP010_P148_A0_HP48_LP10_B0_3_TUNED_PERIOD(),
            },
        },
        .{
            .params = .{ .min_period = 10, .max_period = 48, .averaging_length = 2, .highpass_period = 48, .smoothing_period = 10, .bandwidth = 0.3 },
            .expected = .{
                fixture.expectedP010_P148_A2_HP48_LP10_B0_3_SIGNAL(),
                fixture.expectedP010_P148_A2_HP48_LP10_B0_3_TRIGGER(),
                fixture.expectedP010_P148_A2_HP48_LP10_B0_3_DOMINANT_CYCLE(),
                fixture.expectedP010_P148_A2_HP48_LP10_B0_3_TUNED_PERIOD(),
            },
        },
        .{
            .params = .{ .min_period = 10, .max_period = 48, .averaging_length = 5, .highpass_period = 48, .smoothing_period = 10, .bandwidth = 0.3 },
            .expected = .{
                fixture.expectedP010_P148_A5_HP48_LP10_B0_3_SIGNAL(),
                fixture.expectedP010_P148_A5_HP48_LP10_B0_3_TRIGGER(),
                fixture.expectedP010_P148_A5_HP48_LP10_B0_3_DOMINANT_CYCLE(),
                fixture.expectedP010_P148_A5_HP48_LP10_B0_3_TUNED_PERIOD(),
            },
        },
        .{
            .params = .{ .min_period = 10, .max_period = 48, .averaging_length = 3, .highpass_period = 48, .smoothing_period = 10, .bandwidth = 0.1 },
            .expected = .{
                fixture.expectedP010_P148_A3_HP48_LP10_B0_1_SIGNAL(),
                fixture.expectedP010_P148_A3_HP48_LP10_B0_1_TRIGGER(),
                fixture.expectedP010_P148_A3_HP48_LP10_B0_1_DOMINANT_CYCLE(),
                fixture.expectedP010_P148_A3_HP48_LP10_B0_1_TUNED_PERIOD(),
            },
        },
        .{
            .params = .{ .min_period = 10, .max_period = 48, .averaging_length = 3, .highpass_period = 48, .smoothing_period = 10, .bandwidth = 0.7 },
            .expected = .{
                fixture.expectedP010_P148_A3_HP48_LP10_B0_7_SIGNAL(),
                fixture.expectedP010_P148_A3_HP48_LP10_B0_7_TRIGGER(),
                fixture.expectedP010_P148_A3_HP48_LP10_B0_7_DOMINANT_CYCLE(),
                fixture.expectedP010_P148_A3_HP48_LP10_B0_7_TUNED_PERIOD(),
            },
        },
        .{
            .params = .{ .min_period = 10, .max_period = 48, .averaging_length = 3, .highpass_period = 48, .smoothing_period = 10.5, .bandwidth = 0.3 },
            .expected = .{
                fixture.expectedP010_P148_A3_HP48_LP10_5_B0_3_SIGNAL(),
                fixture.expectedP010_P148_A3_HP48_LP10_5_B0_3_TRIGGER(),
                fixture.expectedP010_P148_A3_HP48_LP10_5_B0_3_DOMINANT_CYCLE(),
                fixture.expectedP010_P148_A3_HP48_LP10_5_B0_3_TUNED_PERIOD(),
            },
        },
        .{
            .params = .{ .min_period = 10, .max_period = 48, .averaging_length = 3, .highpass_period = 80, .smoothing_period = 20, .bandwidth = 0.3 },
            .expected = .{
                fixture.expectedP010_P148_A3_HP80_LP20_B0_3_SIGNAL(),
                fixture.expectedP010_P148_A3_HP80_LP20_B0_3_TRIGGER(),
                fixture.expectedP010_P148_A3_HP80_LP20_B0_3_DOMINANT_CYCLE(),
                fixture.expectedP010_P148_A3_HP80_LP20_B0_3_TUNED_PERIOD(),
            },
        },
        .{
            .params = .{ .min_period = 6, .max_period = 24, .averaging_length = 3, .highpass_period = 24, .smoothing_period = 6, .bandwidth = 0.3 },
            .expected = .{
                fixture.expectedP06_P124_A3_HP24_LP6_B0_3_SIGNAL(),
                fixture.expectedP06_P124_A3_HP24_LP6_B0_3_TRIGGER(),
                fixture.expectedP06_P124_A3_HP24_LP6_B0_3_DOMINANT_CYCLE(),
                fixture.expectedP06_P124_A3_HP24_LP6_B0_3_TUNED_PERIOD(),
            },
        },
        .{
            .params = .{ .min_period = 20, .max_period = 20, .averaging_length = 3, .highpass_period = 48, .smoothing_period = 10, .bandwidth = 0.3 },
            .expected = .{
                fixture.expectedP020_P120_A3_HP48_LP10_B0_3_SIGNAL(),
                fixture.expectedP020_P120_A3_HP48_LP10_B0_3_TRIGGER(),
                fixture.expectedP020_P120_A3_HP48_LP10_B0_3_DOMINANT_CYCLE(),
                fixture.expectedP020_P120_A3_HP48_LP10_B0_3_TUNED_PERIOD(),
            },
        },
        .{
            .params = .{ .min_period = 10, .max_period = 48, .averaging_length = 204, .highpass_period = 48, .smoothing_period = 10, .bandwidth = 0.3 },
            .expected = .{
                fixture.expectedP010_P148_A204_HP48_LP10_B0_3_SIGNAL(),
                fixture.expectedP010_P148_A204_HP48_LP10_B0_3_TRIGGER(),
                fixture.expectedP010_P148_A204_HP48_LP10_B0_3_DOMINANT_CYCLE(),
                fixture.expectedP010_P148_A204_HP48_LP10_B0_3_TUNED_PERIOD(),
            },
        },
        .{
            .params = .{ .min_period = 24, .max_period = 60, .averaging_length = 3, .highpass_period = 60, .smoothing_period = 12, .bandwidth = 0.3 },
            .expected = .{
                fixture.expectedP024_P160_A3_HP60_LP12_B0_3_SIGNAL(),
                fixture.expectedP024_P160_A3_HP60_LP12_B0_3_TRIGGER(),
                fixture.expectedP024_P160_A3_HP60_LP12_B0_3_DOMINANT_CYCLE(),
                fixture.expectedP024_P160_A3_HP60_LP12_B0_3_TUNED_PERIOD(),
            },
        },
    };
    for (&cases) |*test_case| {
        var instance = try AdaptiveBandPassIndicator.init(testing.allocator, test_case.params);
        defer instance.deinit();
        for (fixture.testInput(), 0..) |sample, i| {
            var expected: [4]f64 = undefined;
            for (test_case.expected, &expected) |series, *value| value.* = series[i];
            const result = instance.update(sample);
            try expectOutput(expected, result);
            try testing.expectEqual(!math.isNan(expected[0]), instance.isPrimed());
            if (instance.isPrimed()) try testing.expectEqual(@as(f64, 0.9) * result.dominant_cycle, result.tuned_period);
        }
    }
}

test "ADABPI startup diagnostics, skipped samples, rollback, and reset" {
    @setFloatMode(.strict);
    var instance = try AdaptiveBandPassIndicator.init(testing.allocator, .{});
    defer instance.deinit();
    var initial = try instance.state(testing.allocator);
    defer initial.deinit();
    try testing.expectEqual(50, instance.warmupBars());
    var signals: [3]f64 = .{ 0, 0, 0 };
    var previous_filtered: f64 = 0;
    var lead_peak: f64 = 0;
    const series = .{
        fixture.expectedP010_P148_A3_HP48_LP10_B0_3_SIGNAL(),
        fixture.expectedP010_P148_A3_HP48_LP10_B0_3_TRIGGER(),
        fixture.expectedP010_P148_A3_HP48_LP10_B0_3_DOMINANT_CYCLE(),
        fixture.expectedP010_P148_A3_HP48_LP10_B0_3_TUNED_PERIOD(),
    };
    for (fixture.testInput(), 0..) |sample, i| {
        if (i == 2 or i == 51) {
            const published = instance.output();
            var before = try instance.state(testing.allocator);
            defer before.deinit();
            try expectOutput(outputValues(unavailable), try instance.tryUpdate(math.nan(f64)));
            try testing.expectError(error.InvalidSample, instance.tryUpdate(math.inf(f64)));
            try testing.expectError(error.ArithmeticOverflow, instance.tryUpdate(-1e308));
            var after = try instance.state(testing.allocator);
            defer after.deinit();
            try testing.expectEqualDeep(before, after);
            try testing.expectEqual(i, instance.samplesSeen());
            try expectOutput(outputValues(published), instance.output());
        }
        const result = instance.update(sample);
        try expectOutput(.{ series[0][i], series[1][i], series[2][i], series[3][i] }, result);
        var state = try instance.state(testing.allocator);
        defer state.deinit();
        if (i < 2) {
            try testing.expectEqual(0, state.band_pass);
            try testing.expectEqual(0, state.signal);
            try testing.expect(state.cycle.filtered != previous_filtered);
        }
        try testing.expectEqual(@as(f64, 0.9) * signals[0], state.trigger);
        const lead = 1.3 * (state.signal + signals[0] - signals[1] - signals[2]) / 4.0;
        lead_peak = @max(0.93 * lead_peak, @abs(lead));
        const lead_signal = if (lead_peak > 0.0) 0.7 * lead / lead_peak else 0.0;
        try testing.expectEqual(lead, state.lead);
        try testing.expectEqual(lead_peak, state.lead_peak);
        try testing.expectEqual(lead_signal, state.lead_signal);
        previous_filtered = state.cycle.filtered;
        signals[2] = signals[1];
        signals[1] = signals[0];
        signals[0] = state.signal;
    }
    instance.reset();
    var reset_state = try instance.state(testing.allocator);
    defer reset_state.deinit();
    try testing.expectEqualDeep(initial, reset_state);
    try testing.expectEqual(0, instance.samplesSeen());
    try testing.expect(!instance.isPrimed());
    for (0..51) |_| _ = instance.update(0);
    try expectOutput(.{ 0, 0, 10, 9 }, instance.output());
}

test "ADABPI metadata and entity updates use the configured components and timestamps" {
    const cases = [_]struct { params: AdaptiveBandPassIndicatorParams, suffix: []const u8 }{
        .{ .params = .{}, .suffix = "" },
        .{ .params = .{ .bar_component = .open }, .suffix = ", o" },
        .{ .params = .{ .quote_component = .bid }, .suffix = ", b" },
        .{ .params = .{ .trade_component = .volume }, .suffix = ", v" },
        .{ .params = .{ .bar_component = .open, .quote_component = .bid }, .suffix = ", o, b" },
        .{ .params = .{ .bar_component = .open, .trade_component = .volume }, .suffix = ", o, v" },
        .{ .params = .{ .quote_component = .bid, .trade_component = .volume }, .suffix = ", b, v" },
    };
    for (cases) |test_case| {
        var params = test_case.params;
        params.smoothing_period = 10.5;
        var instance = try AdaptiveBandPassIndicator.init(testing.allocator, params);
        defer instance.deinit();
        var meta: Metadata = undefined;
        instance.getMetadata(&meta);
        try testing.expectEqual(.adaptive_band_pass_indicator, meta.identifier);
        try testing.expectEqual(4, meta.outputs_len);
        for ([_][]const u8{ "adabpi", "adabpi-trig", "adabpi-dc", "adabpi-tp" }, 0..) |prefix, i| {
            var storage: [80]u8 = undefined;
            const expected = try std.fmt.bufPrint(&storage, "{s}(10, 48, 3, 48, 10.5, 0.3{s})", .{ prefix, test_case.suffix });
            try testing.expectEqualStrings(expected, meta.outputs_buf[i].mnemonic);
            try testing.expectEqual(.scalar, meta.outputs_buf[i].shape);
            try testing.expectEqual(@as(i32, @intCast(i + 1)), meta.outputs_buf[i].kind);
        }
        try testing.expectEqualStrings(meta.mnemonic, meta.outputs_buf[0].mnemonic);
    }

    var instance = try AdaptiveBandPassIndicator.init(testing.allocator, .{
        .bar_component = .open,
        .quote_component = .bid,
        .trade_component = .volume,
    });
    defer instance.deinit();
    var control = try AdaptiveBandPassIndicator.init(testing.allocator, .{});
    defer control.deinit();
    const time = 123;
    const open = fixture.testOpen();
    const high = fixture.testHigh();
    const low = fixture.testLow();
    for (fixture.testInput(), 0..) |sample, i| {
        const result = switch (i % 4) {
            0 => instance.updateBar(&.{ .time = time, .open = open[i], .high = high[i], .low = low[i], .close = sample, .volume = 0 }),
            1 => instance.updateQuote(&.{ .time = time, .bid_price = sample, .ask_price = sample + 2, .bid_size = 0, .ask_size = 0 }),
            2 => instance.updateTrade(&.{ .time = time, .price = -sample, .volume = sample }),
            else => instance.updateScalar(&.{ .time = time, .value = sample }),
        };
        try testing.expectEqual(4, result.len);
        for (result.slice()) |item| try testing.expectEqual(time, item.scalar.time);
        try expectOutput(outputValues(control.update(if (i % 4 == 0) open[i] else sample)), .{
            .signal = result.values[0].scalar.value,
            .trigger = result.values[1].scalar.value,
            .dominant_cycle = result.values[2].scalar.value,
            .tuned_period = result.values[3].scalar.value,
        });
    }
}
