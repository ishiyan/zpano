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
const metadata_mod = @import("../../core/metadata.zig");
const shape_mod = @import("../../core/outputs/shape.zig");
const pane_mod = @import("../../core/pane.zig");
const role_mod = @import("../../core/role.zig");
const volume_usage_mod = @import("../../core/volume_usage.zig");

const OutputArray = indicator_mod.OutputArray;
const Identifier = identifier_mod.Identifier;
const Metadata = metadata_mod.Metadata;

pub const peak_average_length: usize = 50;
const mnemonic_buffer_size: usize = 96;
const description_buffer_size: usize = 160;

/// Output indices for Ehlers' Empirical Mode Decomposition.
pub const EmpiricalModeDecompositionOutput = enum(u8) {
    trend = 1,
    average_peak = 2,
    fraction_average_peak = 3,
    average_valley = 4,
    fraction_average_valley = 5,
};

/// Parameters to create an `EmpiricalModeDecomposition`.
///
/// Defaults correspond to Ehlers and Way's March 2010 complete EMD settings.
pub const EmpiricalModeDecompositionParams = struct {
    period: i32 = 20,
    delta: f64 = 0.5,
    fraction: f64 = 0.1,
    bar_component: ?bar_component.BarComponent = null,
    quote_component: ?quote_component.QuoteComponent = null,
    trade_component: ?trade_component.TradeComponent = null,
};

pub const Params = EmpiricalModeDecompositionParams;

pub fn defaultParams() EmpiricalModeDecompositionParams {
    return .{};
}

pub const Error = error{
    InvalidPeriod,
    InvalidDelta,
    InvalidFraction,
    UnstableCoefficients,
    InvalidSample,
    NumericOverflow,
    MnemonicTooLong,
    OutOfMemory,
};

fn normalizeZero(number: f64) f64 {
    return if (number == 0.0) 0.0 else number;
}

fn formatMnemonicInternal(
    buffer: []u8,
    prefix: []const u8,
    params: EmpiricalModeDecompositionParams,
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

    return std.fmt.bufPrint(buffer, "{s}({d}, {d}, {d}{s})", .{
        prefix,
        params.period,
        normalizeZero(params.delta),
        normalizeZero(params.fraction),
        comp_suffix,
    }) catch return error.MnemonicTooLong;
}

/// Builds the primary trend mnemonic into `buffer`.
pub fn mnemonic(buffer: []u8, params: EmpiricalModeDecompositionParams) Error![]const u8 {
    return formatMnemonicInternal(buffer, "emd", params);
}

/// Builds the average-peak mnemonic into `buffer`.
pub fn averagePeakMnemonic(buffer: []u8, params: EmpiricalModeDecompositionParams) Error![]const u8 {
    return formatMnemonicInternal(buffer, "emd-avgpeak", params);
}

/// Builds the fraction-average-peak mnemonic into `buffer`.
pub fn fractionAveragePeakMnemonic(buffer: []u8, params: EmpiricalModeDecompositionParams) Error![]const u8 {
    return formatMnemonicInternal(buffer, "emd-fpeak", params);
}

/// Builds the average-valley mnemonic into `buffer`.
pub fn averageValleyMnemonic(buffer: []u8, params: EmpiricalModeDecompositionParams) Error![]const u8 {
    return formatMnemonicInternal(buffer, "emd-avgvalley", params);
}

/// Builds the fraction-average-valley mnemonic into `buffer`.
pub fn fractionAverageValleyMnemonic(buffer: []u8, params: EmpiricalModeDecompositionParams) Error![]const u8 {
    return formatMnemonicInternal(buffer, "emd-fvalley", params);
}

/// Five scalar outputs emitted per sample by `EmpiricalModeDecomposition`.
pub const DecompositionOutput = struct {
    trend: f64,
    average_peak: f64,
    fraction_average_peak: f64,
    average_valley: f64,
    fraction_average_valley: f64,
};

/// Snapshot of committed internal EMD state.
pub const DecompositionState = struct {
    accepted_samples: usize,
    band_pass: f64,
    peak: f64,
    valley: f64,
};

pub const ResolvedParams = struct {
    period: usize,
    delta: f64,
    fraction: f64,
};

fn unavailableOutput() DecompositionOutput {
    const nan = math.nan(f64);
    return .{
        .trend = nan,
        .average_peak = nan,
        .fraction_average_peak = nan,
        .average_valley = nan,
        .fraction_average_valley = nan,
    };
}

fn windowAverage(
    newest_value: f64,
    ring: []const f64,
    head: usize,
    length: usize,
    prospective_count: usize,
) Error!f64 {
    if (prospective_count < length) {
        return math.nan(f64);
    }
    var total: f64 = 0.0;
    total += newest_value;
    var cursor = head;
    for (1..length) |_| {
        cursor = if (cursor == 0) length - 1 else cursor - 1;
        total += ring[cursor];
    }
    if (!math.isFinite(total)) {
        return error.NumericOverflow;
    }
    const denom: f64 = @floatFromInt(length);
    return total / denom;
}

/// Ehlers and Way's Empirical Mode Decomposition (TASC March 2010).
pub const EmpiricalModeDecomposition = struct {
    allocator: std.mem.Allocator,
    resolved: ResolvedParams,
    trend_length: usize,
    prime_count: usize,
    alpha: f64,
    gain: f64,
    feedback: f64,
    sample_count: usize = 0,
    price_previous: f64 = 0.0,
    price_older: f64 = 0.0,
    bp_previous: f64 = 0.0,
    bp_older: f64 = 0.0,
    peak: f64 = 0.0,
    valley: f64 = 0.0,
    bp_ring: []f64,
    bp_head: usize = 0,
    peak_ring: [peak_average_length]f64 = @splat(0.0),
    peak_head: usize = 0,
    valley_ring: [peak_average_length]f64 = @splat(0.0),
    valley_head: usize = 0,
    last_output: DecompositionOutput,
    bar_func: bar_component.BarFunc,
    quote_func: quote_component.QuoteFunc,
    trade_func: trade_component.TradeFunc,

    mnemonic_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_len: usize = 0,
    description_storage: [description_buffer_size]u8 = undefined,
    description_len: usize = 0,

    mnemonic_average_peak_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_average_peak_len: usize = 0,
    description_average_peak_storage: [description_buffer_size]u8 = undefined,
    description_average_peak_len: usize = 0,

    mnemonic_fraction_peak_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_fraction_peak_len: usize = 0,
    description_fraction_peak_storage: [description_buffer_size]u8 = undefined,
    description_fraction_peak_len: usize = 0,

    mnemonic_average_valley_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_average_valley_len: usize = 0,
    description_average_valley_storage: [description_buffer_size]u8 = undefined,
    description_average_valley_len: usize = 0,

    mnemonic_fraction_valley_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_fraction_valley_len: usize = 0,
    description_fraction_valley_storage: [description_buffer_size]u8 = undefined,
    description_fraction_valley_len: usize = 0,

    pub fn init(allocator: std.mem.Allocator, params: EmpiricalModeDecompositionParams) Error!EmpiricalModeDecomposition {
        if (params.period < 3) {
            return error.InvalidPeriod;
        }
        const period_usize: usize = @intCast(params.period);
        const period_float: f64 = @floatFromInt(params.period);
        if (!math.isFinite(params.delta) or !(params.delta > 0.0 and params.delta < period_float / 8.0)) {
            return error.InvalidDelta;
        }
        if (!math.isFinite(params.fraction) or !(params.fraction >= 0.0 and params.fraction <= 1.0)) {
            return error.InvalidFraction;
        }

        const beta = @cos(2.0 * math.pi / period_float);
        const gamma = 1.0 / @cos(4.0 * math.pi * params.delta / period_float);
        const alpha = gamma - @sqrt(gamma * gamma - 1.0);
        if (!(alpha > 0.0 and alpha < 1.0)) {
            return error.UnstableCoefficients;
        }

        const trend_length = 2 * period_usize;
        const prime_count = @max(trend_length, peak_average_length);

        const bar_comp = params.bar_component orelse bar_component.default_bar_component;
        const quote_comp = params.quote_component orelse quote_component.default_quote_component;
        const trade_comp = params.trade_component orelse trade_component.default_trade_component;

        var mnemonic_storage: [mnemonic_buffer_size]u8 = undefined;
        const primary_mnemonic = try mnemonic(&mnemonic_storage, params);
        var description_storage: [description_buffer_size]u8 = undefined;
        const primary_description = std.fmt.bufPrint(
            &description_storage,
            "Empirical Mode Decomposition {s}",
            .{primary_mnemonic},
        ) catch return error.MnemonicTooLong;

        var mnemonic_avg_peak_storage: [mnemonic_buffer_size]u8 = undefined;
        const avg_peak_mnemonic = try averagePeakMnemonic(&mnemonic_avg_peak_storage, params);
        var description_avg_peak_storage: [description_buffer_size]u8 = undefined;
        const avg_peak_description = std.fmt.bufPrint(
            &description_avg_peak_storage,
            "Empirical Mode Decomposition average peak {s}",
            .{avg_peak_mnemonic},
        ) catch return error.MnemonicTooLong;

        var mnemonic_frac_peak_storage: [mnemonic_buffer_size]u8 = undefined;
        const frac_peak_mnemonic = try fractionAveragePeakMnemonic(&mnemonic_frac_peak_storage, params);
        var description_frac_peak_storage: [description_buffer_size]u8 = undefined;
        const frac_peak_description = std.fmt.bufPrint(
            &description_frac_peak_storage,
            "Empirical Mode Decomposition fraction average peak {s}",
            .{frac_peak_mnemonic},
        ) catch return error.MnemonicTooLong;

        var mnemonic_avg_valley_storage: [mnemonic_buffer_size]u8 = undefined;
        const avg_valley_mnemonic = try averageValleyMnemonic(&mnemonic_avg_valley_storage, params);
        var description_avg_valley_storage: [description_buffer_size]u8 = undefined;
        const avg_valley_description = std.fmt.bufPrint(
            &description_avg_valley_storage,
            "Empirical Mode Decomposition average valley {s}",
            .{avg_valley_mnemonic},
        ) catch return error.MnemonicTooLong;

        var mnemonic_frac_valley_storage: [mnemonic_buffer_size]u8 = undefined;
        const frac_valley_mnemonic = try fractionAverageValleyMnemonic(&mnemonic_frac_valley_storage, params);
        var description_frac_valley_storage: [description_buffer_size]u8 = undefined;
        const frac_valley_description = std.fmt.bufPrint(
            &description_frac_valley_storage,
            "Empirical Mode Decomposition fraction average valley {s}",
            .{frac_valley_mnemonic},
        ) catch return error.MnemonicTooLong;

        const bp_ring = allocator.alloc(f64, trend_length) catch return error.OutOfMemory;
        @memset(bp_ring, 0.0);

        return .{
            .allocator = allocator,
            .resolved = .{
                .period = period_usize,
                .delta = params.delta,
                .fraction = params.fraction,
            },
            .trend_length = trend_length,
            .prime_count = prime_count,
            .alpha = alpha,
            .gain = 0.5 * (1.0 - alpha),
            .feedback = beta * (1.0 + alpha),
            .bp_ring = bp_ring,
            .last_output = unavailableOutput(),
            .bar_func = bar_component.componentValue(bar_comp),
            .quote_func = quote_component.componentValue(quote_comp),
            .trade_func = trade_component.componentValue(trade_comp),
            .mnemonic_storage = mnemonic_storage,
            .mnemonic_len = primary_mnemonic.len,
            .description_storage = description_storage,
            .description_len = primary_description.len,
            .mnemonic_average_peak_storage = mnemonic_avg_peak_storage,
            .mnemonic_average_peak_len = avg_peak_mnemonic.len,
            .description_average_peak_storage = description_avg_peak_storage,
            .description_average_peak_len = avg_peak_description.len,
            .mnemonic_fraction_peak_storage = mnemonic_frac_peak_storage,
            .mnemonic_fraction_peak_len = frac_peak_mnemonic.len,
            .description_fraction_peak_storage = description_frac_peak_storage,
            .description_fraction_peak_len = frac_peak_description.len,
            .mnemonic_average_valley_storage = mnemonic_avg_valley_storage,
            .mnemonic_average_valley_len = avg_valley_mnemonic.len,
            .description_average_valley_storage = description_avg_valley_storage,
            .description_average_valley_len = avg_valley_description.len,
            .mnemonic_fraction_valley_storage = mnemonic_frac_valley_storage,
            .mnemonic_fraction_valley_len = frac_valley_mnemonic.len,
            .description_fraction_valley_storage = description_frac_valley_storage,
            .description_fraction_valley_len = frac_valley_description.len,
        };
    }

    pub fn initDefault(allocator: std.mem.Allocator) Error!EmpiricalModeDecomposition {
        return init(allocator, defaultParams());
    }

    pub fn deinit(self: *EmpiricalModeDecomposition) void {
        self.allocator.free(self.bp_ring);
    }

    pub fn reset(self: *EmpiricalModeDecomposition) void {
        self.sample_count = 0;
        self.price_previous = 0.0;
        self.price_older = 0.0;
        self.bp_previous = 0.0;
        self.bp_older = 0.0;
        self.peak = 0.0;
        self.valley = 0.0;
        @memset(self.bp_ring, 0.0);
        self.bp_head = 0;
        @memset(&self.peak_ring, 0.0);
        self.peak_head = 0;
        @memset(&self.valley_ring, 0.0);
        self.valley_head = 0;
        self.last_output = unavailableOutput();
    }

    pub fn fixSlices(self: *EmpiricalModeDecomposition) void {
        _ = self;
    }

    pub fn mnemonicText(self: *const EmpiricalModeDecomposition) []const u8 {
        return self.mnemonic_storage[0..self.mnemonic_len];
    }

    fn descriptionText(self: *const EmpiricalModeDecomposition) []const u8 {
        return self.description_storage[0..self.description_len];
    }

    pub fn parameters(self: *const EmpiricalModeDecomposition) ResolvedParams {
        return self.resolved;
    }

    pub fn period(self: *const EmpiricalModeDecomposition) usize {
        return self.resolved.period;
    }

    pub fn delta(self: *const EmpiricalModeDecomposition) f64 {
        return self.resolved.delta;
    }

    pub fn fraction(self: *const EmpiricalModeDecomposition) f64 {
        return self.resolved.fraction;
    }

    pub fn warmupBars(self: *const EmpiricalModeDecomposition) usize {
        return self.prime_count - 1;
    }

    pub fn samplesSeen(self: *const EmpiricalModeDecomposition) usize {
        return self.sample_count;
    }

    pub fn trend(self: *const EmpiricalModeDecomposition) f64 {
        return self.last_output.trend;
    }

    pub fn averagePeak(self: *const EmpiricalModeDecomposition) f64 {
        return self.last_output.average_peak;
    }

    pub fn fractionAveragePeak(self: *const EmpiricalModeDecomposition) f64 {
        return self.last_output.fraction_average_peak;
    }

    pub fn averageValley(self: *const EmpiricalModeDecomposition) f64 {
        return self.last_output.average_valley;
    }

    pub fn fractionAverageValley(self: *const EmpiricalModeDecomposition) f64 {
        return self.last_output.fraction_average_valley;
    }

    pub fn output(self: *const EmpiricalModeDecomposition) DecompositionOutput {
        return self.last_output;
    }

    pub fn state(self: *const EmpiricalModeDecomposition) DecompositionState {
        return .{
            .accepted_samples = self.sample_count,
            .band_pass = self.bp_previous,
            .peak = self.peak,
            .valley = self.valley,
        };
    }

    pub fn tryUpdate(self: *EmpiricalModeDecomposition, sample: f64) Error!DecompositionOutput {
        if (math.isInf(sample)) {
            return error.InvalidSample;
        }
        if (math.isNan(sample)) {
            return unavailableOutput();
        }

        var next_peak = self.peak;
        var next_valley = self.valley;
        var band_pass: f64 = 0.0;
        if (self.sample_count >= 2) {
            band_pass = self.gain * (sample - self.price_older) +
                self.feedback * self.bp_previous -
                self.alpha * self.bp_older;
            if (!math.isFinite(band_pass)) {
                return error.NumericOverflow;
            }
            if (self.bp_previous > band_pass and self.bp_previous > self.bp_older) {
                next_peak = self.bp_previous;
            }
            if (self.bp_previous < band_pass and self.bp_previous < self.bp_older) {
                next_valley = self.bp_previous;
            }
        }

        const prospective_count = self.sample_count + 1;
        const trend_value = try windowAverage(
            band_pass,
            self.bp_ring,
            self.bp_head,
            self.trend_length,
            prospective_count,
        );
        const average_peak_value = try windowAverage(
            next_peak,
            &self.peak_ring,
            self.peak_head,
            peak_average_length,
            prospective_count,
        );
        const average_valley_value = try windowAverage(
            next_valley,
            &self.valley_ring,
            self.valley_head,
            peak_average_length,
            prospective_count,
        );

        const computed: DecompositionOutput = .{
            .trend = trend_value,
            .average_peak = average_peak_value,
            .fraction_average_peak = self.resolved.fraction * average_peak_value,
            .average_valley = average_valley_value,
            .fraction_average_valley = self.resolved.fraction * average_valley_value,
        };

        self.price_older = self.price_previous;
        self.price_previous = sample;
        self.bp_older = self.bp_previous;
        self.bp_previous = band_pass;
        self.peak = next_peak;
        self.valley = next_valley;
        self.bp_ring[self.bp_head] = band_pass;
        self.bp_head = if (self.bp_head + 1 == self.trend_length) 0 else self.bp_head + 1;
        self.peak_ring[self.peak_head] = next_peak;
        self.peak_head = if (self.peak_head + 1 == peak_average_length) 0 else self.peak_head + 1;
        self.valley_ring[self.valley_head] = next_valley;
        self.valley_head = if (self.valley_head + 1 == peak_average_length) 0 else self.valley_head + 1;
        self.sample_count = prospective_count;
        self.last_output = computed;
        return computed;
    }

    pub fn update(self: *EmpiricalModeDecomposition, sample: f64) DecompositionOutput {
        return self.tryUpdate(sample) catch @panic("EmpiricalModeDecomposition.update failed");
    }

    pub const updateSample = update;

    fn wrapEntity(time: i64, out_value: DecompositionOutput) OutputArray {
        var arr = OutputArray{};
        arr.append(.{ .scalar = .{ .time = time, .value = out_value.trend } });
        arr.append(.{ .scalar = .{ .time = time, .value = out_value.average_peak } });
        arr.append(.{ .scalar = .{ .time = time, .value = out_value.fraction_average_peak } });
        arr.append(.{ .scalar = .{ .time = time, .value = out_value.average_valley } });
        arr.append(.{ .scalar = .{ .time = time, .value = out_value.fraction_average_valley } });
        return arr;
    }

    pub fn updateScalar(self: *EmpiricalModeDecomposition, sample: *const Scalar) OutputArray {
        return wrapEntity(sample.time, self.update(sample.value));
    }

    pub fn updateBar(self: *EmpiricalModeDecomposition, sample: *const Bar) OutputArray {
        return wrapEntity(sample.time, self.update(self.bar_func(sample.*)));
    }

    pub fn updateQuote(self: *EmpiricalModeDecomposition, sample: *const Quote) OutputArray {
        return wrapEntity(sample.time, self.update(self.quote_func(sample.*)));
    }

    pub fn updateTrade(self: *EmpiricalModeDecomposition, sample: *const Trade) OutputArray {
        return wrapEntity(sample.time, self.update(self.trade_func(sample.*)));
    }

    pub fn isPrimed(self: *const EmpiricalModeDecomposition) bool {
        return self.sample_count >= self.prime_count;
    }

    pub fn getMetadata(self: *const EmpiricalModeDecomposition, out: *Metadata) void {
        const primary_mnemonic = self.mnemonicText();
        const primary_description = self.descriptionText();
        const texts = [_]build_metadata_mod.OutputText{
            .{ .mnemonic = primary_mnemonic, .description = primary_description },
            .{
                .mnemonic = self.mnemonic_average_peak_storage[0..self.mnemonic_average_peak_len],
                .description = self.description_average_peak_storage[0..self.description_average_peak_len],
            },
            .{
                .mnemonic = self.mnemonic_fraction_peak_storage[0..self.mnemonic_fraction_peak_len],
                .description = self.description_fraction_peak_storage[0..self.description_fraction_peak_len],
            },
            .{
                .mnemonic = self.mnemonic_average_valley_storage[0..self.mnemonic_average_valley_len],
                .description = self.description_average_valley_storage[0..self.description_average_valley_len],
            },
            .{
                .mnemonic = self.mnemonic_fraction_valley_storage[0..self.mnemonic_fraction_valley_len],
                .description = self.description_fraction_valley_storage[0..self.description_fraction_valley_len],
            },
        };
        build_metadata_mod.buildMetadata(
            out,
            .empirical_mode_decomposition,
            primary_mnemonic,
            primary_description,
            &texts,
        );
    }

    pub fn indicator(self: *EmpiricalModeDecomposition) indicator_mod.Indicator {
        return .{
            .ptr = @ptrCast(self),
            .vtable = &vtable,
        };
    }

    const vtable = indicator_mod.Indicator.GenVTable(EmpiricalModeDecomposition);
};

const testing = std.testing;
const testdata = @import("testdata.zig");

const fixture_tolerance: f64 = 1e-12;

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
    expected_trend: *const [252]f64,
    expected_avg_peak: *const [252]f64,
    expected_frac_peak: *const [252]f64,
    expected_avg_valley: *const [252]f64,
    expected_frac_valley: *const [252]f64,
) !void {
    var instance = try EmpiricalModeDecomposition.init(testing.allocator, params);
    defer instance.deinit();
    const expected_prime = @max(@as(usize, @intCast(2 * params.period)), peak_average_length);
    try testing.expectEqual(expected_prime - 1, instance.warmupBars());

    for (0..252) |bar_index| {
        const computed = instance.update(input_close[bar_index]);
        try expectCloseOrNan(computed.trend, expected_trend[bar_index], fixture_tolerance);
        try expectCloseOrNan(computed.average_peak, expected_avg_peak[bar_index], fixture_tolerance);
        try expectCloseOrNan(computed.fraction_average_peak, expected_frac_peak[bar_index], fixture_tolerance);
        try expectCloseOrNan(computed.average_valley, expected_avg_valley[bar_index], fixture_tolerance);
        try expectCloseOrNan(computed.fraction_average_valley, expected_frac_valley[bar_index], fixture_tolerance);
        try testing.expectEqual(bar_index + 1 >= expected_prime, instance.isPrimed());
    }
}

test "EmpiricalModeDecomposition matches all 16 reference fixtures" {
    const input_close = testdata.testInput();

    try verifyReferenceCase(
        .{ .period = 20, .delta = 0.5, .fraction = 0.1 },
        &input_close,
        &testdata.expectedP20_D0_5_F0_1_TREND(),
        &testdata.expectedP20_D0_5_F0_1_AVGPEAK(),
        &testdata.expectedP20_D0_5_F0_1_FRACTALABGPEAK(),
        &testdata.expectedP20_D0_5_F0_1_AVGVALLEY(),
        &testdata.expectedP20_D0_5_F0_1_FRACTALAVHVALLEY(),
    );
    try verifyReferenceCase(
        .{ .period = 20, .delta = 0.5, .fraction = 0.25 },
        &input_close,
        &testdata.expectedP20_D0_5_F0_25_TREND(),
        &testdata.expectedP20_D0_5_F0_25_AVGPEAK(),
        &testdata.expectedP20_D0_5_F0_25_FRACTALABGPEAK(),
        &testdata.expectedP20_D0_5_F0_25_AVGVALLEY(),
        &testdata.expectedP20_D0_5_F0_25_FRACTALAVHVALLEY(),
    );
    try verifyReferenceCase(
        .{ .period = 20, .delta = 0.1, .fraction = 0.1 },
        &input_close,
        &testdata.expectedP20_D0_1_F0_1_TREND(),
        &testdata.expectedP20_D0_1_F0_1_AVGPEAK(),
        &testdata.expectedP20_D0_1_F0_1_FRACTALABGPEAK(),
        &testdata.expectedP20_D0_1_F0_1_AVGVALLEY(),
        &testdata.expectedP20_D0_1_F0_1_FRACTALAVHVALLEY(),
    );
    try verifyReferenceCase(
        .{ .period = 20, .delta = 0.25, .fraction = 0.1 },
        &input_close,
        &testdata.expectedP20_D0_25_F0_1_TREND(),
        &testdata.expectedP20_D0_25_F0_1_AVGPEAK(),
        &testdata.expectedP20_D0_25_F0_1_FRACTALABGPEAK(),
        &testdata.expectedP20_D0_25_F0_1_AVGVALLEY(),
        &testdata.expectedP20_D0_25_F0_1_FRACTALAVHVALLEY(),
    );
    try verifyReferenceCase(
        .{ .period = 20, .delta = 1.0, .fraction = 0.1 },
        &input_close,
        &testdata.expectedP20_D1_F0_1_TREND(),
        &testdata.expectedP20_D1_F0_1_AVGPEAK(),
        &testdata.expectedP20_D1_F0_1_FRACTALABGPEAK(),
        &testdata.expectedP20_D1_F0_1_AVGVALLEY(),
        &testdata.expectedP20_D1_F0_1_FRACTALAVHVALLEY(),
    );
    try verifyReferenceCase(
        .{ .period = 3, .delta = 0.25, .fraction = 0.1 },
        &input_close,
        &testdata.expectedP3_D0_25_F0_1_TREND(),
        &testdata.expectedP3_D0_25_F0_1_AVGPEAK(),
        &testdata.expectedP3_D0_25_F0_1_FRACTALABGPEAK(),
        &testdata.expectedP3_D0_25_F0_1_AVGVALLEY(),
        &testdata.expectedP3_D0_25_F0_1_FRACTALAVHVALLEY(),
    );
    try verifyReferenceCase(
        .{ .period = 10, .delta = 0.5, .fraction = 0.1 },
        &input_close,
        &testdata.expectedP10_D0_5_F0_1_TREND(),
        &testdata.expectedP10_D0_5_F0_1_AVGPEAK(),
        &testdata.expectedP10_D0_5_F0_1_FRACTALABGPEAK(),
        &testdata.expectedP10_D0_5_F0_1_AVGVALLEY(),
        &testdata.expectedP10_D0_5_F0_1_FRACTALAVHVALLEY(),
    );
    try verifyReferenceCase(
        .{ .period = 21, .delta = 0.5, .fraction = 0.1 },
        &input_close,
        &testdata.expectedP21_D0_5_F0_1_TREND(),
        &testdata.expectedP21_D0_5_F0_1_AVGPEAK(),
        &testdata.expectedP21_D0_5_F0_1_FRACTALABGPEAK(),
        &testdata.expectedP21_D0_5_F0_1_AVGVALLEY(),
        &testdata.expectedP21_D0_5_F0_1_FRACTALAVHVALLEY(),
    );
    try verifyReferenceCase(
        .{ .period = 25, .delta = 0.5, .fraction = 0.1 },
        &input_close,
        &testdata.expectedP25_D0_5_F0_1_TREND(),
        &testdata.expectedP25_D0_5_F0_1_AVGPEAK(),
        &testdata.expectedP25_D0_5_F0_1_FRACTALABGPEAK(),
        &testdata.expectedP25_D0_5_F0_1_AVGVALLEY(),
        &testdata.expectedP25_D0_5_F0_1_FRACTALAVHVALLEY(),
    );
    try verifyReferenceCase(
        .{ .period = 40, .delta = 0.5, .fraction = 0.1 },
        &input_close,
        &testdata.expectedP40_D0_5_F0_1_TREND(),
        &testdata.expectedP40_D0_5_F0_1_AVGPEAK(),
        &testdata.expectedP40_D0_5_F0_1_FRACTALABGPEAK(),
        &testdata.expectedP40_D0_5_F0_1_AVGVALLEY(),
        &testdata.expectedP40_D0_5_F0_1_FRACTALAVHVALLEY(),
    );
    try verifyReferenceCase(
        .{ .period = 126, .delta = 0.5, .fraction = 0.1 },
        &input_close,
        &testdata.expectedP126_D0_5_F0_1_TREND(),
        &testdata.expectedP126_D0_5_F0_1_AVGPEAK(),
        &testdata.expectedP126_D0_5_F0_1_FRACTALABGPEAK(),
        &testdata.expectedP126_D0_5_F0_1_AVGVALLEY(),
        &testdata.expectedP126_D0_5_F0_1_FRACTALAVHVALLEY(),
    );
    try verifyReferenceCase(
        .{ .period = 127, .delta = 0.5, .fraction = 0.1 },
        &input_close,
        &testdata.expectedP127_D0_5_F0_1_TREND(),
        &testdata.expectedP127_D0_5_F0_1_AVGPEAK(),
        &testdata.expectedP127_D0_5_F0_1_FRACTALABGPEAK(),
        &testdata.expectedP127_D0_5_F0_1_AVGVALLEY(),
        &testdata.expectedP127_D0_5_F0_1_FRACTALAVHVALLEY(),
    );
    try verifyReferenceCase(
        .{ .period = 20, .delta = 0.5, .fraction = 0.0 },
        &input_close,
        &testdata.expectedP20_D0_5_F0_TREND(),
        &testdata.expectedP20_D0_5_F0_AVGPEAK(),
        &testdata.expectedP20_D0_5_F0_FRACTALABGPEAK(),
        &testdata.expectedP20_D0_5_F0_AVGVALLEY(),
        &testdata.expectedP20_D0_5_F0_FRACTALAVHVALLEY(),
    );
    try verifyReferenceCase(
        .{ .period = 20, .delta = 0.5, .fraction = 1.0 },
        &input_close,
        &testdata.expectedP20_D0_5_F1_TREND(),
        &testdata.expectedP20_D0_5_F1_AVGPEAK(),
        &testdata.expectedP20_D0_5_F1_FRACTALABGPEAK(),
        &testdata.expectedP20_D0_5_F1_AVGVALLEY(),
        &testdata.expectedP20_D0_5_F1_FRACTALAVHVALLEY(),
    );
    try verifyReferenceCase(
        .{ .period = 20, .delta = 0.01, .fraction = 0.1 },
        &input_close,
        &testdata.expectedP20_D0_01_F0_1_TREND(),
        &testdata.expectedP20_D0_01_F0_1_AVGPEAK(),
        &testdata.expectedP20_D0_01_F0_1_FRACTALABGPEAK(),
        &testdata.expectedP20_D0_01_F0_1_AVGVALLEY(),
        &testdata.expectedP20_D0_01_F0_1_FRACTALAVHVALLEY(),
    );
    try verifyReferenceCase(
        .{ .period = 4, .delta = 0.49, .fraction = 0.1 },
        &input_close,
        &testdata.expectedP4_D0_49_F0_1_TREND(),
        &testdata.expectedP4_D0_49_F0_1_AVGPEAK(),
        &testdata.expectedP4_D0_49_F0_1_FRACTALABGPEAK(),
        &testdata.expectedP4_D0_49_F0_1_AVGVALLEY(),
        &testdata.expectedP4_D0_49_F0_1_FRACTALAVHVALLEY(),
    );
}

test "EmpiricalModeDecomposition validation, NaN skipping, reset, mnemonics, metadata, and entities" {
    try testing.expectError(error.InvalidPeriod, EmpiricalModeDecomposition.init(testing.allocator, .{ .period = 2 }));
    try testing.expectError(error.InvalidPeriod, EmpiricalModeDecomposition.init(testing.allocator, .{ .period = 0 }));
    try testing.expectError(error.InvalidDelta, EmpiricalModeDecomposition.init(testing.allocator, .{ .period = 20, .delta = 0.0 }));
    try testing.expectError(error.InvalidDelta, EmpiricalModeDecomposition.init(testing.allocator, .{ .period = 20, .delta = 2.5 }));
    try testing.expectError(error.UnstableCoefficients, EmpiricalModeDecomposition.init(testing.allocator, .{ .period = 20, .delta = 1e-30 }));
    try testing.expectError(error.InvalidFraction, EmpiricalModeDecomposition.init(testing.allocator, .{ .period = 20, .fraction = -0.01 }));
    try testing.expectError(error.InvalidFraction, EmpiricalModeDecomposition.init(testing.allocator, .{ .period = 20, .fraction = 1.01 }));

    var indicator = try EmpiricalModeDecomposition.initDefault(testing.allocator);
    defer indicator.deinit();

    const input_close = testdata.testInput();
    for (input_close[0..60], 0..) |close_price, index| {
        _ = indicator.update(close_price);
        if (index == 0 or index == 15 or index == 49) {
            const snapshot = indicator.state();
            const skipped = indicator.update(math.nan(f64));
            try testing.expect(math.isNan(skipped.trend));
            try testing.expectEqual(snapshot, indicator.state());
            try testing.expectError(error.InvalidSample, indicator.tryUpdate(math.inf(f64)));
            try testing.expectEqual(snapshot, indicator.state());
        }
    }
    try testing.expect(indicator.isPrimed());
    indicator.reset();
    try testing.expect(!indicator.isPrimed());
    try testing.expectEqual(@as(usize, 0), indicator.samplesSeen());

    var buffer: [mnemonic_buffer_size]u8 = undefined;
    try testing.expectEqualStrings("emd(20, 0.5, 0.1)", try mnemonic(&buffer, .{}));
    try testing.expectEqualStrings("emd(20, 0.5, 0.1, hl/2)", try mnemonic(&buffer, .{ .bar_component = .median }));
    try testing.expectEqualStrings("emd(20, 0.5, 0.1, b)", try mnemonic(&buffer, .{ .quote_component = .bid }));
    try testing.expectEqualStrings("emd(20, 0.5, 0.1, v)", try mnemonic(&buffer, .{ .trade_component = .volume }));
    try testing.expectEqualStrings("emd(20, 0.5, 0.1, o, a)", try mnemonic(&buffer, .{ .bar_component = .open, .quote_component = .ask }));
    try testing.expectEqualStrings("emd(20, 0.5, 0.1, h, (bbs+aas)/(bs+as), v)", try mnemonic(&buffer, .{
        .bar_component = .high,
        .quote_component = .weighted,
        .trade_component = .volume,
    }));

    var meta: Metadata = undefined;
    indicator.getMetadata(&meta);
    try testing.expectEqual(Identifier.empirical_mode_decomposition, meta.identifier);
    try testing.expectEqual(@as(usize, 5), meta.outputs_len);
    try testing.expectEqual(shape_mod.Shape.scalar, meta.outputs_buf[0].shape);
    try testing.expectEqualStrings("emd(20, 0.5, 0.1)", meta.outputs_buf[0].mnemonic);
    try testing.expectEqualStrings("emd-avgpeak(20, 0.5, 0.1)", meta.outputs_buf[1].mnemonic);
    try testing.expectEqualStrings("emd-fpeak(20, 0.5, 0.1)", meta.outputs_buf[2].mnemonic);
    try testing.expectEqualStrings("emd-avgvalley(20, 0.5, 0.1)", meta.outputs_buf[3].mnemonic);
    try testing.expectEqualStrings("emd-fvalley(20, 0.5, 0.1)", meta.outputs_buf[4].mnemonic);

    const desc = descriptor_mod.descriptorOf(.empirical_mode_decomposition).?;
    try testing.expectEqualStrings("John Ehlers", desc.family);
    try testing.expectEqual(adaptivity_mod.Adaptivity.static_, desc.adaptivity);
    try testing.expectEqual(input_requirement_mod.InputRequirement.scalar_input, desc.input_requirement);
    try testing.expectEqual(volume_usage_mod.VolumeUsage.no_volume, desc.volume_usage);
    try testing.expectEqual(role_mod.Role.oscillator, desc.outputs[0].role);
    try testing.expectEqual(role_mod.Role.envelope, desc.outputs[1].role);
    try testing.expectEqual(pane_mod.Pane.own, desc.outputs[1].pane);

    const bar_out = indicator.updateBar(&.{ .time = 1, .open = 100, .high = 105, .low = 95, .close = 102, .volume = 10 });
    try testing.expectEqual(@as(usize, 5), bar_out.len);
    const quote_out = indicator.updateQuote(&.{ .time = 1, .bid_price = 100, .ask_price = 102, .bid_size = 1, .ask_size = 1 });
    try testing.expectEqual(@as(usize, 5), quote_out.len);
    const trade_out = indicator.updateTrade(&.{ .time = 1, .price = 101, .volume = 5 });
    try testing.expectEqual(@as(usize, 5), trade_out.len);
    const scalar_out = indicator.updateScalar(&.{ .time = 1, .value = 101 });
    try testing.expectEqual(@as(usize, 5), scalar_out.len);

    const input_open = testdata.testOpen();
    const input_high = testdata.testHigh();
    const input_low = testdata.testLow();
    var bar_indicator = try EmpiricalModeDecomposition.init(testing.allocator, .{ .bar_component = .median });
    defer bar_indicator.deinit();
    var scalar_indicator = try EmpiricalModeDecomposition.initDefault(testing.allocator);
    defer scalar_indicator.deinit();
    for (0..252) |bar_index| {
        const ohlc_out = bar_indicator.updateBar(&.{
            .time = 1,
            .open = input_open[bar_index],
            .high = input_high[bar_index],
            .low = input_low[bar_index],
            .close = input_close[bar_index],
            .volume = 1000.0,
        });
        const median_out = scalar_indicator.update(0.5 * (input_high[bar_index] + input_low[bar_index]));
        try expectCloseOrNan(ohlc_out.values[0].scalar.value, median_out.trend, 1e-14);
    }
}
