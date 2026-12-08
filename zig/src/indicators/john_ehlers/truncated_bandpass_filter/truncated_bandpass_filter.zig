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

pub const default_period: i32 = 20;
pub const default_bandwidth: f64 = 0.1;
pub const default_length: i32 = 10;
const min_period: i32 = 3;
const min_length: i32 = 1;
const max_length: i32 = 97;
const max_stored_prices: usize = 99;
const max_trunc_workspace: usize = 100;
const bandpass_warmup_count: usize = 3;
const deg_to_rad: f64 = @as(f64, math.pi) / @as(f64, 180.0);
const mnemonic_storage_size: usize = 96;
const description_storage_size: usize = 160;

/// Output indices for Ehlers' Truncated Bandpass Filter (TBPF).
pub const TruncatedBandpassFilterOutput = enum(u8) {
    truncated_bandpass = 1,
    bandpass = 2,
};

pub const Output = TruncatedBandpassFilterOutput;

/// Parameters to create a `TruncatedBandpassFilter` instance.
///
/// Defaults correspond to Ehlers' July 2020 TASC EasyLanguage listing
/// (`period = 20, bandwidth = 0.1, length = 10`).
pub const TruncatedBandpassFilterParams = struct {
    period: i32 = default_period,
    bandwidth: f64 = default_bandwidth,
    length: i32 = default_length,
    bar_component: ?bar_component.BarComponent = null,
    quote_component: ?quote_component.QuoteComponent = null,
    trade_component: ?trade_component.TradeComponent = null,
};

pub const Params = TruncatedBandpassFilterParams;

pub fn defaultParams() TruncatedBandpassFilterParams {
    return .{};
}

pub const Error = error{
    InvalidPeriod,
    InvalidBandwidth,
    InvalidLength,
    InvalidCoefficients,
    InvalidSample,
    NumericOverflow,
    MnemonicTooLong,
};

fn normalizeZero(number: f64) f64 {
    return if (number == 0.0) 0.0 else number;
}

pub fn formatNumber(destination: []u8, number: f64) Error![]const u8 {
    const normalized = normalizeZero(number);
    if (normalized == 0.0) {
        return std.fmt.bufPrint(destination, "0", .{}) catch return error.MnemonicTooLong;
    }
    const magnitude = @abs(normalized);
    if (magnitude >= 1e-4 and magnitude < 1e6) {
        return std.fmt.bufPrint(destination, "{d}", .{normalized}) catch return error.MnemonicTooLong;
    }
    return std.fmt.bufPrint(destination, "{e}", .{normalized}) catch return error.MnemonicTooLong;
}

fn formatMnemonicInternal(
    destination: []u8,
    prefix: []const u8,
    params: TruncatedBandpassFilterParams,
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

    var bandwidth_storage: [48]u8 = undefined;
    const bandwidth_text = try formatNumber(&bandwidth_storage, params.bandwidth);

    return std.fmt.bufPrint(destination, "{s}({d}, {s}, {d}{s})", .{
        prefix,
        params.period,
        bandwidth_text,
        params.length,
        comp_suffix,
    }) catch return error.MnemonicTooLong;
}

/// Builds the primary truncated bandpass mnemonic into `destination`.
pub fn mnemonic(destination: []u8, params: TruncatedBandpassFilterParams) Error![]const u8 {
    return formatMnemonicInternal(destination, "tbpf", params);
}

/// Builds the companion standard bandpass mnemonic into `destination`.
pub fn bandpassMnemonic(destination: []u8, params: TruncatedBandpassFilterParams) Error![]const u8 {
    return formatMnemonicInternal(destination, "tbpf-bp", params);
}

/// Two scalar outputs produced by `TruncatedBandpassFilter.update`.
pub const TruncatedBandpassFilterResult = struct {
    truncated_bandpass: f64,
    bandpass: f64,
};

/// Immutable snapshot of committed internal `TruncatedBandpassFilter` state.
pub const TruncatedBandpassFilterState = struct {
    accepted_samples: usize,
    price_count: usize,
    bp_lag_one: f64,
    bp_lag_two: f64,
};

/// Resolved numeric parameters for `TruncatedBandpassFilter`.
pub const ResolvedParams = struct {
    period: usize,
    bandwidth: f64,
    length: usize,
};

fn unavailableOutput() TruncatedBandpassFilterResult {
    const nan = math.nan(f64);
    return .{
        .truncated_bandpass = nan,
        .bandpass = nan,
    };
}

/// John F. Ehlers' July 2020 Truncated Bandpass Filter (TBPF) indicator.
pub const TruncatedBandpassFilter = struct {
    resolved: ResolvedParams,
    l1: f64,
    s1: f64,
    prices: [max_stored_prices]f64 = @splat(0.0),
    price_count: usize = 0,
    samples_seen: usize = 0,
    bp_lag_one: f64 = 0.0,
    bp_lag_two: f64 = 0.0,
    last_output: TruncatedBandpassFilterResult,
    bar_func: bar_component.BarFunc,
    quote_func: quote_component.QuoteFunc,
    trade_func: trade_component.TradeFunc,
    mnemonic_storage: [mnemonic_storage_size]u8 = undefined,
    mnemonic_len: usize = 0,
    description_storage: [description_storage_size]u8 = undefined,
    description_len: usize = 0,
    mnemonic_bandpass_storage: [mnemonic_storage_size]u8 = undefined,
    mnemonic_bandpass_len: usize = 0,
    description_bandpass_storage: [description_storage_size]u8 = undefined,
    description_bandpass_len: usize = 0,

    /// Constructs a validated `TruncatedBandpassFilter` instance.
    pub fn init(params: TruncatedBandpassFilterParams) Error!TruncatedBandpassFilter {
        if (params.period < min_period) {
            return error.InvalidPeriod;
        }
        if (params.length < min_length or params.length > max_length) {
            return error.InvalidLength;
        }

        const period_usize: usize = @intCast(params.period);
        const length_usize: usize = @intCast(params.length);
        const period_float: f64 = @floatFromInt(period_usize);
        const quarter_period: f64 = period_float / 4.0;
        if (!math.isFinite(params.bandwidth) or !(params.bandwidth > 0.0 and params.bandwidth < quarter_period)) {
            return error.InvalidBandwidth;
        }

        const l1 = @cos((360.0 / period_float) * deg_to_rad);
        const g1 = @cos(((params.bandwidth * 360.0) / period_float) * deg_to_rad);
        if (!(g1 > 0.0 and g1 < 1.0)) {
            return error.InvalidCoefficients;
        }
        const radicand = 1.0 / (g1 * g1) - 1.0;
        if (!math.isFinite(radicand) or radicand < 0.0) {
            return error.InvalidCoefficients;
        }
        const s1 = 1.0 / g1 - @sqrt(radicand);
        if (!(l1 > -1.0 and l1 < 1.0) or !(s1 > 0.0 and s1 < 1.0)) {
            return error.InvalidCoefficients;
        }

        var mnemonic_storage: [mnemonic_storage_size]u8 = undefined;
        const primary_mnemonic = try mnemonic(&mnemonic_storage, params);
        var description_storage: [description_storage_size]u8 = undefined;
        const primary_description = std.fmt.bufPrint(
            &description_storage,
            "Truncated bandpass filter {s}",
            .{primary_mnemonic},
        ) catch return error.MnemonicTooLong;

        var mnemonic_bandpass_storage: [mnemonic_storage_size]u8 = undefined;
        const companion_mnemonic = try bandpassMnemonic(&mnemonic_bandpass_storage, params);
        var description_bandpass_storage: [description_storage_size]u8 = undefined;
        const companion_description = std.fmt.bufPrint(
            &description_bandpass_storage,
            "Truncated bandpass filter standard bandpass {s}",
            .{companion_mnemonic},
        ) catch return error.MnemonicTooLong;

        const bar_comp = params.bar_component orelse bar_component.default_bar_component;
        const quote_comp = params.quote_component orelse quote_component.default_quote_component;
        const trade_comp = params.trade_component orelse trade_component.default_trade_component;

        return .{
            .resolved = .{
                .period = period_usize,
                .bandwidth = params.bandwidth,
                .length = length_usize,
            },
            .l1 = l1,
            .s1 = s1,
            .last_output = unavailableOutput(),
            .bar_func = bar_component.componentValue(bar_comp),
            .quote_func = quote_component.componentValue(quote_comp),
            .trade_func = trade_component.componentValue(trade_comp),
            .mnemonic_storage = mnemonic_storage,
            .mnemonic_len = primary_mnemonic.len,
            .description_storage = description_storage,
            .description_len = primary_description.len,
            .mnemonic_bandpass_storage = mnemonic_bandpass_storage,
            .mnemonic_bandpass_len = companion_mnemonic.len,
            .description_bandpass_storage = description_bandpass_storage,
            .description_bandpass_len = companion_description.len,
        };
    }

    /// Constructs a `TruncatedBandpassFilter` instance with July 2020 TASC defaults.
    pub fn initDefault() Error!TruncatedBandpassFilter {
        return init(defaultParams());
    }

    /// No-op cleanup hook for `factory.DeinitFn` compatibility.
    pub fn deinit(self: *TruncatedBandpassFilter) void {
        _ = self;
    }

    /// No-op hook for `factory.heapAlloc` compatibility; metadata slices are computed on demand.
    pub fn fixSlices(self: *TruncatedBandpassFilter) void {
        _ = self;
    }

    /// Restores source zero recursive seeds and discards stored price history.
    pub fn reset(self: *TruncatedBandpassFilter) void {
        self.prices = @splat(0.0);
        self.price_count = 0;
        self.samples_seen = 0;
        self.bp_lag_one = 0.0;
        self.bp_lag_two = 0.0;
        self.last_output = unavailableOutput();
    }

    pub fn mnemonicText(self: *const TruncatedBandpassFilter) []const u8 {
        return self.mnemonic_storage[0..self.mnemonic_len];
    }

    pub fn descriptionText(self: *const TruncatedBandpassFilter) []const u8 {
        return self.description_storage[0..self.description_len];
    }

    pub fn bandpassMnemonicText(self: *const TruncatedBandpassFilter) []const u8 {
        return self.mnemonic_bandpass_storage[0..self.mnemonic_bandpass_len];
    }

    pub fn bandpassDescriptionText(self: *const TruncatedBandpassFilter) []const u8 {
        return self.description_bandpass_storage[0..self.description_bandpass_len];
    }

    pub fn parameters(self: *const TruncatedBandpassFilter) ResolvedParams {
        return self.resolved;
    }

    pub fn period(self: *const TruncatedBandpassFilter) usize {
        return self.resolved.period;
    }

    pub fn bandwidth(self: *const TruncatedBandpassFilter) f64 {
        return self.resolved.bandwidth;
    }

    pub fn length(self: *const TruncatedBandpassFilter) usize {
        return self.resolved.length;
    }

    pub fn bandpassWarmupBars(self: *const TruncatedBandpassFilter) usize {
        _ = self;
        return bandpass_warmup_count;
    }

    pub fn truncatedWarmupBars(self: *const TruncatedBandpassFilter) usize {
        return self.resolved.length + 1;
    }

    pub fn warmupBars(self: *const TruncatedBandpassFilter) usize {
        return @max(bandpass_warmup_count, self.resolved.length + 1);
    }

    pub fn samplesSeen(self: *const TruncatedBandpassFilter) usize {
        return self.samples_seen;
    }

    pub fn output(self: *const TruncatedBandpassFilter) TruncatedBandpassFilterResult {
        return self.last_output;
    }

    pub fn state(self: *const TruncatedBandpassFilter) TruncatedBandpassFilterState {
        return .{
            .accepted_samples = self.samples_seen,
            .price_count = self.price_count,
            .bp_lag_one = self.bp_lag_one,
            .bp_lag_two = self.bp_lag_two,
        };
    }

    /// Processes one sample with explicit error reporting without mutating state on failure.
    pub fn tryUpdate(self: *TruncatedBandpassFilter, sample: f64) Error!TruncatedBandpassFilterResult {
        if (math.isInf(sample)) {
            return error.InvalidSample;
        }
        if (math.isNan(sample)) {
            return unavailableOutput();
        }

        const current_bar = self.samples_seen + 1;
        var bp_internal: f64 = 0.0;
        if (current_bar > bandpass_warmup_count) {
            const difference = sample - self.prices[1];
            bp_internal =
                0.5 * (1.0 - self.s1) * difference +
                self.l1 * (1.0 + self.s1) * self.bp_lag_one -
                self.s1 * self.bp_lag_two;
            if (!math.isFinite(difference) or !math.isFinite(bp_internal)) {
                return error.NumericOverflow;
            }
        }

        const max_retained = self.resolved.length + 2;
        const retained_previous = @min(self.price_count, self.resolved.length + 1);
        const new_price_count = @min(retained_previous + 1, max_retained);

        var candidate_prices: [max_stored_prices]f64 = @splat(0.0);
        candidate_prices[0] = sample;
        for (0..retained_previous) |position| {
            candidate_prices[position + 1] = self.prices[position];
        }

        var truncated_value: f64 = math.nan(f64);
        if (new_price_count == max_retained) {
            var trunc: [max_trunc_workspace]f64 = @splat(0.0);
            var step: usize = self.resolved.length;
            while (step >= 1) : (step -= 1) {
                const difference = candidate_prices[step - 1] - candidate_prices[step + 1];
                const computed =
                    0.5 * (1.0 - self.s1) * difference +
                    self.l1 * (1.0 + self.s1) * trunc[step + 1] -
                    self.s1 * trunc[step + 2];
                if (!math.isFinite(difference) or !math.isFinite(computed)) {
                    return error.NumericOverflow;
                }
                trunc[step] = computed;
            }
            truncated_value = trunc[1];
        }

        self.prices = candidate_prices;
        self.price_count = new_price_count;
        self.bp_lag_two = self.bp_lag_one;
        self.bp_lag_one = bp_internal;
        self.samples_seen = current_bar;

        const bandpass_value = if (current_bar > bandpass_warmup_count) bp_internal else math.nan(f64);
        self.last_output = .{
            .truncated_bandpass = truncated_value,
            .bandpass = bandpass_value,
        };
        return self.last_output;
    }

    pub fn update(self: *TruncatedBandpassFilter, sample: f64) TruncatedBandpassFilterResult {
        return self.tryUpdate(sample) catch @panic("TruncatedBandpassFilter.update failed");
    }

    pub const updateSample = update;

    fn wrapEntity(time: i64, output_pair: TruncatedBandpassFilterResult) OutputArray {
        var outputs = OutputArray{};
        outputs.append(.{ .scalar = .{ .time = time, .value = output_pair.truncated_bandpass } });
        outputs.append(.{ .scalar = .{ .time = time, .value = output_pair.bandpass } });
        return outputs;
    }

    pub fn updateScalar(self: *TruncatedBandpassFilter, sample: *const Scalar) OutputArray {
        return wrapEntity(sample.time, self.update(sample.value));
    }

    pub fn updateBar(self: *TruncatedBandpassFilter, sample: *const Bar) OutputArray {
        return wrapEntity(sample.time, self.update(self.bar_func(sample.*)));
    }

    pub fn updateQuote(self: *TruncatedBandpassFilter, sample: *const Quote) OutputArray {
        return wrapEntity(sample.time, self.update(self.quote_func(sample.*)));
    }

    pub fn updateTrade(self: *TruncatedBandpassFilter, sample: *const Trade) OutputArray {
        return wrapEntity(sample.time, self.update(self.trade_func(sample.*)));
    }

    pub fn isPrimed(self: *const TruncatedBandpassFilter) bool {
        return self.samples_seen > self.warmupBars();
    }

    pub fn getMetadata(self: *const TruncatedBandpassFilter, out: *Metadata) void {
        const primary_mnemonic = self.mnemonicText();
        const primary_description = self.descriptionText();
        const texts = [_]build_metadata_mod.OutputText{
            .{ .mnemonic = primary_mnemonic, .description = primary_description },
            .{ .mnemonic = self.bandpassMnemonicText(), .description = self.bandpassDescriptionText() },
        };
        build_metadata_mod.buildMetadata(
            out,
            .truncated_bandpass_filter,
            primary_mnemonic,
            primary_description,
            &texts,
        );
    }

    pub fn indicator(self: *TruncatedBandpassFilter) indicator_mod.Indicator {
        return .{
            .ptr = @ptrCast(self),
            .vtable = &vtable,
        };
    }

    const vtable = indicator_mod.Indicator.GenVTable(TruncatedBandpassFilter);
};

const testdata = @import("testdata.zig");
const fixture_tolerance: f64 = 1e-13;

fn assertCloseOrNan(actual: f64, expected: f64) !void {
    if (math.isNan(expected)) {
        try std.testing.expect(math.isNan(actual));
        return;
    }
    try std.testing.expect(!math.isNan(actual));
    const allowed = @max(fixture_tolerance, fixture_tolerance * @abs(expected));
    try std.testing.expect(@abs(actual - expected) <= allowed);
}

fn verifyReferenceCase(
    period_arg: i32,
    bandwidth_arg: f64,
    length_arg: i32,
    expected_bpt: [252]f64,
    expected_bp: [252]f64,
) !void {
    const input_close = testdata.testInput();
    var instance = try TruncatedBandpassFilter.init(.{
        .period = period_arg,
        .bandwidth = bandwidth_arg,
        .length = length_arg,
    });
    defer instance.deinit();

    const warmup_limit = instance.warmupBars();
    for (input_close, 0..) |close_price, bar_index| {
        const pair = try instance.tryUpdate(close_price);
        try assertCloseOrNan(pair.truncated_bandpass, expected_bpt[bar_index]);
        try assertCloseOrNan(pair.bandpass, expected_bp[bar_index]);
        try std.testing.expectEqual(bar_index >= warmup_limit, instance.isPrimed());
    }
}

test "truncated bandpass filter matches all 20 reference cases" {
    try verifyReferenceCase(20, 0.1, 10, testdata.expectedP20_B0_1_L10_BPT(), testdata.expectedP20_B0_1_L10_BP());
    try verifyReferenceCase(20, 0.1, 1, testdata.expectedP20_B0_1_L1_BPT(), testdata.expectedP20_B0_1_L1_BP());
    try verifyReferenceCase(20, 0.1, 2, testdata.expectedP20_B0_1_L2_BPT(), testdata.expectedP20_B0_1_L2_BP());
    try verifyReferenceCase(20, 0.1, 5, testdata.expectedP20_B0_1_L5_BPT(), testdata.expectedP20_B0_1_L5_BP());
    try verifyReferenceCase(20, 0.1, 20, testdata.expectedP20_B0_1_L20_BPT(), testdata.expectedP20_B0_1_L20_BP());
    try verifyReferenceCase(20, 0.1, 40, testdata.expectedP20_B0_1_L40_BPT(), testdata.expectedP20_B0_1_L40_BP());
    try verifyReferenceCase(20, 0.1, 97, testdata.expectedP20_B0_1_L97_BPT(), testdata.expectedP20_B0_1_L97_BP());
    try verifyReferenceCase(3, 0.1, 10, testdata.expectedP3_B0_1_L10_BPT(), testdata.expectedP3_B0_1_L10_BP());
    try verifyReferenceCase(5, 0.1, 10, testdata.expectedP5_B0_1_L10_BPT(), testdata.expectedP5_B0_1_L10_BP());
    try verifyReferenceCase(10, 0.1, 10, testdata.expectedP10_B0_1_L10_BPT(), testdata.expectedP10_B0_1_L10_BP());
    try verifyReferenceCase(14, 0.1, 10, testdata.expectedP14_B0_1_L10_BPT(), testdata.expectedP14_B0_1_L10_BP());
    try verifyReferenceCase(30, 0.1, 10, testdata.expectedP30_B0_1_L10_BPT(), testdata.expectedP30_B0_1_L10_BP());
    try verifyReferenceCase(48, 0.1, 10, testdata.expectedP48_B0_1_L10_BPT(), testdata.expectedP48_B0_1_L10_BP());
    try verifyReferenceCase(252, 0.1, 10, testdata.expectedP252_B0_1_L10_BPT(), testdata.expectedP252_B0_1_L10_BP());
    try verifyReferenceCase(20, 0.01, 10, testdata.expectedP20_B0_01_L10_BPT(), testdata.expectedP20_B0_01_L10_BP());
    try verifyReferenceCase(20, 0.25, 10, testdata.expectedP20_B0_25_L10_BPT(), testdata.expectedP20_B0_25_L10_BP());
    try verifyReferenceCase(20, 0.5, 10, testdata.expectedP20_B0_5_L10_BPT(), testdata.expectedP20_B0_5_L10_BP());
    try verifyReferenceCase(20, 1.0, 10, testdata.expectedP20_B1_L10_BPT(), testdata.expectedP20_B1_L10_BP());
    try verifyReferenceCase(10, 0.25, 5, testdata.expectedP10_B0_25_L5_BPT(), testdata.expectedP10_B0_25_L5_BP());
    try verifyReferenceCase(48, 0.25, 24, testdata.expectedP48_B0_25_L24_BPT(), testdata.expectedP48_B0_25_L24_BP());
}

test "truncated bandpass filter staged warmups impulse reset and error handling" {
    var short_length = try TruncatedBandpassFilter.init(.{ .period = 20, .bandwidth = 0.1, .length = 1 });
    try std.testing.expectEqual(@as(usize, 3), short_length.bandpassWarmupBars());
    try std.testing.expectEqual(@as(usize, 2), short_length.truncatedWarmupBars());
    try std.testing.expectEqual(@as(usize, 3), short_length.warmupBars());

    const first_pair = short_length.update(100.0);
    try std.testing.expect(math.isNan(first_pair.truncated_bandpass));
    try std.testing.expect(math.isNan(first_pair.bandpass));
    try std.testing.expect(!short_length.isPrimed());

    const second_pair = short_length.update(101.0);
    try std.testing.expect(math.isNan(second_pair.truncated_bandpass));
    try std.testing.expect(math.isNan(second_pair.bandpass));
    try std.testing.expect(!short_length.isPrimed());

    // Bar 3 (0-based index 2): truncated_bandpass (length=1) is already finite while bandpass is still NaN.
    const third_pair = short_length.update(103.0);
    try std.testing.expect(math.isFinite(third_pair.truncated_bandpass));
    try std.testing.expect(math.isNan(third_pair.bandpass));
    try std.testing.expect(!short_length.isPrimed());

    // Bar 4 (0-based index 3): both outputs are finite and indicator becomes primed.
    const fourth_pair = short_length.update(106.0);
    try std.testing.expect(math.isFinite(fourth_pair.truncated_bandpass));
    try std.testing.expect(math.isFinite(fourth_pair.bandpass));
    try std.testing.expect(short_length.isPrimed());

    // Finite impulse support: after warmup + impulse, truncated output uses Close[0..=length+1] and becomes identically 0 after length+2 trailing zeros.
    var impulse_filter = try TruncatedBandpassFilter.init(.{ .period = 20, .bandwidth = 0.1, .length = 5 });
    for (0..6) |_| {
        _ = impulse_filter.update(0.0);
    }
    const impulse_hit = impulse_filter.update(1.0);
    try std.testing.expect(impulse_hit.truncated_bandpass > 0.0);
    for (0..5) |_| {
        _ = impulse_filter.update(0.0);
    }
    const last_in_window = impulse_filter.update(0.0);
    try std.testing.expect(last_in_window.truncated_bandpass < 0.0);
    const after_window = impulse_filter.update(0.0);
    try std.testing.expectEqual(@as(f64, 0.0), after_window.truncated_bandpass);
    try std.testing.expect(@abs(after_window.bandpass) > 0.0);

    // NaN missing sample leaves state untouched; Inf and overflow fail without mutating state.
    var instance = try TruncatedBandpassFilter.initDefault();
    const input_close = testdata.testInput();
    for (input_close[0..15]) |close_price| {
        _ = instance.update(close_price);
    }
    const saved_state = instance.state();
    const saved_output = instance.output();

    const nan_pair = try instance.tryUpdate(math.nan(f64));
    try std.testing.expect(math.isNan(nan_pair.truncated_bandpass));
    try std.testing.expect(math.isNan(nan_pair.bandpass));
    try std.testing.expectEqual(saved_state, instance.state());
    try assertCloseOrNan(instance.output().truncated_bandpass, saved_output.truncated_bandpass);
    try assertCloseOrNan(instance.output().bandpass, saved_output.bandpass);

    try std.testing.expectError(Error.InvalidSample, instance.tryUpdate(math.inf(f64)));
    try std.testing.expectError(Error.InvalidSample, instance.tryUpdate(-math.inf(f64)));
    try std.testing.expectEqual(saved_state, instance.state());

    var overflow_filter = try TruncatedBandpassFilter.init(.{ .period = 3, .bandwidth = 0.01, .length = 10 });
    _ = try overflow_filter.tryUpdate(0.0);
    _ = try overflow_filter.tryUpdate(-math.floatMax(f64));
    _ = try overflow_filter.tryUpdate(0.0);
    const pre_overflow_state = overflow_filter.state();
    try std.testing.expectError(Error.NumericOverflow, overflow_filter.tryUpdate(math.floatMax(f64)));
    try std.testing.expectEqual(pre_overflow_state, overflow_filter.state());

    // Reset replays identically.
    instance.reset();
    try std.testing.expect(!instance.isPrimed());
    try std.testing.expectEqual(@as(usize, 0), instance.samplesSeen());
    try std.testing.expect(math.isNan(instance.output().truncated_bandpass));
    try std.testing.expect(math.isNan(instance.output().bandpass));
    for (input_close[0..15]) |close_price| {
        _ = instance.update(close_price);
    }
    try std.testing.expectEqual(saved_state, instance.state());
    try assertCloseOrNan(instance.output().truncated_bandpass, saved_output.truncated_bandpass);
    try assertCloseOrNan(instance.output().bandpass, saved_output.bandpass);
}

test "truncated bandpass filter validation mnemonics metadata descriptor and entities" {
    try std.testing.expectError(Error.InvalidPeriod, TruncatedBandpassFilter.init(.{ .period = 2 }));
    try std.testing.expectError(Error.InvalidPeriod, TruncatedBandpassFilter.init(.{ .period = 0 }));
    try std.testing.expectError(Error.InvalidLength, TruncatedBandpassFilter.init(.{ .length = 0 }));
    try std.testing.expectError(Error.InvalidLength, TruncatedBandpassFilter.init(.{ .length = 98 }));
    try std.testing.expectError(Error.InvalidBandwidth, TruncatedBandpassFilter.init(.{ .bandwidth = 0.0 }));
    try std.testing.expectError(Error.InvalidBandwidth, TruncatedBandpassFilter.init(.{ .bandwidth = -0.1 }));
    try std.testing.expectError(Error.InvalidBandwidth, TruncatedBandpassFilter.init(.{ .period = 20, .bandwidth = 5.0 }));
    try std.testing.expectError(Error.InvalidBandwidth, TruncatedBandpassFilter.init(.{ .bandwidth = math.nan(f64) }));
    try std.testing.expectError(Error.InvalidBandwidth, TruncatedBandpassFilter.init(.{ .bandwidth = math.inf(f64) }));
    try std.testing.expectError(Error.InvalidCoefficients, TruncatedBandpassFilter.init(.{ .period = 20, .bandwidth = 1e-100 }));

    var storage: [mnemonic_storage_size]u8 = undefined;
    try std.testing.expectEqualStrings("tbpf(20, 0.1, 10)", try mnemonic(&storage, defaultParams()));
    try std.testing.expectEqualStrings("tbpf-bp(20, 0.1, 10)", try bandpassMnemonic(&storage, defaultParams()));
    try std.testing.expectEqualStrings(
        "tbpf(20, 0.1, 10, o)",
        try mnemonic(&storage, .{ .bar_component = .open }),
    );
    try std.testing.expectEqualStrings(
        "tbpf(20, 0.1, 10, b)",
        try mnemonic(&storage, .{ .quote_component = .bid }),
    );
    try std.testing.expectEqualStrings(
        "tbpf(20, 0.1, 10, v)",
        try mnemonic(&storage, .{ .trade_component = .volume }),
    );
    try std.testing.expectEqualStrings(
        "tbpf(30, 0.25, 15, hlc/3, (bbs+aas)/(bs+as))",
        try mnemonic(&storage, .{
            .period = 30,
            .bandwidth = 0.25,
            .length = 15,
            .bar_component = .typical,
            .quote_component = .weighted,
        }),
    );

    var instance = try TruncatedBandpassFilter.init(.{
        .period = 20,
        .bandwidth = 0.1,
        .length = 10,
        .bar_component = .median,
        .quote_component = .weighted_mid,
        .trade_component = .volume,
    });
    defer instance.deinit();

    var meta: Metadata = undefined;
    instance.getMetadata(&meta);
    try std.testing.expectEqual(Identifier.truncated_bandpass_filter, meta.identifier);
    try std.testing.expectEqualStrings("tbpf(20, 0.1, 10, hl/2, (bas+abs)/(bs+as), v)", meta.mnemonic);
    try std.testing.expectEqualStrings(
        "Truncated bandpass filter tbpf(20, 0.1, 10, hl/2, (bas+abs)/(bs+as), v)",
        meta.description,
    );
    try std.testing.expectEqual(@as(usize, 2), meta.outputs_len);
    try std.testing.expectEqual(@intFromEnum(Output.truncated_bandpass), meta.outputs_buf[0].kind);
    try std.testing.expectEqual(shape_mod.Shape.scalar, meta.outputs_buf[0].shape);
    try std.testing.expectEqual(@intFromEnum(Output.bandpass), meta.outputs_buf[1].kind);
    try std.testing.expectEqual(shape_mod.Shape.scalar, meta.outputs_buf[1].shape);
    try std.testing.expectEqualStrings("tbpf-bp(20, 0.1, 10, hl/2, (bas+abs)/(bs+as), v)", meta.outputs_buf[1].mnemonic);
    try std.testing.expectEqualStrings(
        "Truncated bandpass filter standard bandpass tbpf-bp(20, 0.1, 10, hl/2, (bas+abs)/(bs+as), v)",
        meta.outputs_buf[1].description,
    );

    const desc = descriptor_mod.descriptorOf(.truncated_bandpass_filter).?;
    try std.testing.expectEqualStrings("John Ehlers", desc.family);
    try std.testing.expectEqual(adaptivity_mod.Adaptivity.static_, desc.adaptivity);
    try std.testing.expectEqual(input_requirement_mod.InputRequirement.scalar_input, desc.input_requirement);
    try std.testing.expectEqual(volume_usage_mod.VolumeUsage.no_volume, desc.volume_usage);
    try std.testing.expectEqual(@as(usize, 2), desc.outputs.len);
    try std.testing.expectEqual(role_mod.Role.oscillator, desc.outputs[0].role);
    try std.testing.expectEqual(pane_mod.Pane.own, desc.outputs[0].pane);
    try std.testing.expectEqual(role_mod.Role.oscillator, desc.outputs[1].role);
    try std.testing.expectEqual(pane_mod.Pane.own, desc.outputs[1].pane);

    // Entity routing parity with direct scalar stream via vtable Indicator interface.
    var direct = try TruncatedBandpassFilter.initDefault();
    const iface = instance.indicator();
    const input_high = testdata.testHigh();
    const input_low = testdata.testLow();
    for (0..16) |step| {
        const timestamp: i64 = @intCast(1_700_000_000 + step * 60);
        const high_price = input_high[step];
        const low_price = input_low[step];
        const median_price = 0.5 * (high_price + low_price);
        const expected = direct.update(median_price);

        const entity_outputs = switch (step % 4) {
            0 => blk: {
                const bar_sample = Bar{
                    .time = timestamp,
                    .open = median_price,
                    .high = high_price,
                    .low = low_price,
                    .close = median_price,
                    .volume = 1000.0,
                };
                break :blk iface.updateBar(&bar_sample);
            },
            1 => blk: {
                const quote_sample = Quote{
                    .time = timestamp,
                    .bid_price = low_price,
                    .ask_price = high_price,
                    .bid_size = 5.0,
                    .ask_size = 5.0,
                };
                break :blk iface.updateQuote(&quote_sample);
            },
            2 => blk: {
                const trade_sample = Trade{
                    .time = timestamp,
                    .price = 99.0,
                    .volume = median_price,
                };
                break :blk iface.updateTrade(&trade_sample);
            },
            else => blk: {
                const scalar_sample = Scalar{
                    .time = timestamp,
                    .value = median_price,
                };
                break :blk iface.updateScalar(&scalar_sample);
            },
        };

        try std.testing.expectEqual(@as(usize, 2), entity_outputs.len);
        try std.testing.expectEqual(timestamp, entity_outputs.values[0].scalar.time);
        try std.testing.expectEqual(timestamp, entity_outputs.values[1].scalar.time);
        try assertCloseOrNan(entity_outputs.values[0].scalar.value, expected.truncated_bandpass);
        try assertCloseOrNan(entity_outputs.values[1].scalar.value, expected.bandpass);
    }
}
