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

const two_pi: f64 = 2.0 * math.pi;
const sqrt_two: f64 = @sqrt(2.0);
const book_highpass_period: f64 = 48.0;
const max_history_length: usize = 1_000_000;
const mnemonic_buffer_size: usize = 128;
const description_buffer_size: usize = 192;

/// Output indices for Ehlers' Autocorrelation Reversals (ACR).
pub const AutoCorrelationReversalsOutput = enum(u8) {
    reversal = 1,
    sign_changes = 2,
};

pub const Output = AutoCorrelationReversalsOutput;

/// Selects the high-pass cutoff source mode for `AutoCorrelationReversals`.
pub const AutoCorrelationReversalsSource = enum(u8) {
    book = 0,
    configured_highpass = 1,

    pub fn asStr(self: AutoCorrelationReversalsSource) []const u8 {
        return switch (self) {
            .book => "book",
            .configured_highpass => "configured-highpass",
        };
    }

    pub fn fromStr(text: []const u8) ?AutoCorrelationReversalsSource {
        if (std.mem.eql(u8, text, "book")) return .book;
        if (std.mem.eql(u8, text, "configured-highpass")) return .configured_highpass;
        return null;
    }
};

pub const Source = AutoCorrelationReversalsSource;

/// Parameters to create an `AutoCorrelationReversals` instance.
///
/// Defaults correspond to Ehlers' Cycle Analytics for Traders (2013), Listing 8-4.
pub const AutoCorrelationReversalsParams = struct {
    min_lag: i32 = 3,
    max_lag: i32 = 48,
    averaging_length: i32 = 3,
    highpass_period: f64 = 48.0,
    smoothing_period: f64 = 10.0,
    sign_change_threshold: i32 = 24,
    source: AutoCorrelationReversalsSource = .book,
    bar_component: ?bar_component.BarComponent = null,
    quote_component: ?quote_component.QuoteComponent = null,
    trade_component: ?trade_component.TradeComponent = null,
};

pub const Params = AutoCorrelationReversalsParams;

pub fn defaultParams() AutoCorrelationReversalsParams {
    return .{};
}

pub const Error = error{
    InvalidMinLag,
    InvalidMaxLag,
    InvalidAveragingLength,
    InvalidHighpassPeriod,
    InvalidSmoothingPeriod,
    InvalidSignChangeThreshold,
    InvalidCoefficients,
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
    params: AutoCorrelationReversalsParams,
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
    const source_tag: []const u8 = if (params.source == .configured_highpass) ", configured-highpass" else "";

    return std.fmt.bufPrint(buffer, "{s}({d}, {d}, {d}, {d}, {d}, {d}{s}{s})", .{
        prefix,
        params.min_lag,
        params.max_lag,
        params.averaging_length,
        normalizeZero(params.highpass_period),
        normalizeZero(params.smoothing_period),
        params.sign_change_threshold,
        source_tag,
        comp_suffix,
    }) catch return error.MnemonicTooLong;
}

/// Builds the primary reversal mnemonic into `buffer`.
pub fn mnemonic(buffer: []u8, params: AutoCorrelationReversalsParams) Error![]const u8 {
    return formatMnemonicInternal(buffer, "acr", params);
}

/// Builds the secondary sign-changes mnemonic into `buffer`.
pub fn signChangesMnemonic(buffer: []u8, params: AutoCorrelationReversalsParams) Error![]const u8 {
    return formatMnemonicInternal(buffer, "acr-sc", params);
}

/// Paired output produced by `AutoCorrelationReversals.update`.
pub const AutoCorrelationReversalsResult = struct {
    reversal: f64,
    sign_changes: f64,
};

/// Diagnostic snapshot of committed internal state.
pub const AutoCorrelationReversalsState = struct {
    high_pass: f64,
    filtered: f64,
    correlations: []const f64,
    previous_correlations: []const f64,
    sign_changes: usize,
    reversal: f64,
};

pub const ResolvedParams = struct {
    min_lag: usize,
    max_lag: usize,
    averaging_length: usize,
    highpass_period: f64,
    smoothing_period: f64,
    sign_change_threshold: usize,
    source: AutoCorrelationReversalsSource,
};

const RoofCoefficients = struct {
    hp0: f64,
    hp1: f64,
    hp2: f64,
    ss1: f64,
    ss2: f64,
    ss3: f64,
};

fn computeRoofCoefficients(highpass_period: f64, smoothing_period: f64) Error!RoofCoefficients {
    const angle = two_pi / (sqrt_two * highpass_period);
    const cosine = @cos(angle);
    const alpha = (cosine + @sin(angle) - 1.0) / cosine;
    const pole = 1.0 - alpha;
    const attenuation = @exp(-sqrt_two * math.pi / smoothing_period);
    const hp0 = (1.0 - alpha / 2.0) * (1.0 - alpha / 2.0);
    const hp1 = 2.0 * pole;
    const hp2 = pole * pole;
    const ss2 = 2.0 * attenuation * @cos(sqrt_two * math.pi / smoothing_period);
    const ss3 = -attenuation * attenuation;
    const ss1 = 1.0 - ss2 - ss3;

    if (!(pole > 0.0 and pole < 1.0 and attenuation > 0.0 and attenuation < 1.0 and ss1 > 0.0) or
        !math.isFinite(hp0) or !math.isFinite(hp1) or !math.isFinite(hp2) or
        !math.isFinite(ss1) or !math.isFinite(ss2) or !math.isFinite(ss3))
    {
        return error.InvalidCoefficients;
    }

    return .{
        .hp0 = hp0,
        .hp1 = hp1,
        .hp2 = hp2,
        .ss1 = ss1,
        .ss2 = ss2,
        .ss3 = ss3,
    };
}

fn unavailableOutput() AutoCorrelationReversalsResult {
    return .{
        .reversal = math.nan(f64),
        .sign_changes = math.nan(f64),
    };
}

/// Ehlers' 2013 Autocorrelation Reversals (ACR) indicator.
pub const AutoCorrelationReversals = struct {
    allocator: std.mem.Allocator,
    resolved: ResolvedParams,
    effective_highpass: f64,
    history_length: usize,
    active_lag_count: usize,
    coefficients: RoofCoefficients,
    x1: f64 = 0.0,
    x2: f64 = 0.0,
    h1: f64 = 0.0,
    h2: f64 = 0.0,
    f1: f64 = 0.0,
    f2: f64 = 0.0,
    history: []f64,
    correlations: []f64,
    previous_correlations: []f64,
    scratch_history: []f64,
    scratch_correlations: []f64,
    latest_sign_changes: usize = 0,
    latest_reversal: f64 = 0.0,
    sample_count: usize = 0,
    last_output: AutoCorrelationReversalsResult,
    bar_func: bar_component.BarFunc,
    quote_func: quote_component.QuoteFunc,
    trade_func: trade_component.TradeFunc,
    mnemonic_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_len: usize = 0,
    description_storage: [description_buffer_size]u8 = undefined,
    description_len: usize = 0,
    mnemonic_sc_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_sc_len: usize = 0,
    description_sc_storage: [description_buffer_size]u8 = undefined,
    description_sc_len: usize = 0,

    /// Constructs a validated `AutoCorrelationReversals` instance using `allocator`.
    pub fn init(
        allocator: std.mem.Allocator,
        params: AutoCorrelationReversalsParams,
    ) Error!AutoCorrelationReversals {
        if (params.min_lag < 3 or params.min_lag > @as(i32, @intCast(max_history_length))) {
            return error.InvalidMinLag;
        }
        if (params.max_lag < params.min_lag or params.max_lag > @as(i32, @intCast(max_history_length))) {
            return error.InvalidMaxLag;
        }
        if (params.averaging_length < 0 or params.averaging_length > @as(i32, @intCast(max_history_length))) {
            return error.InvalidAveragingLength;
        }
        if (!math.isFinite(params.highpass_period) or params.highpass_period < 5.0) {
            return error.InvalidHighpassPeriod;
        }
        if (!math.isFinite(params.smoothing_period) or params.smoothing_period < 2.0) {
            return error.InvalidSmoothingPeriod;
        }
        if (params.sign_change_threshold < 0) {
            return error.InvalidSignChangeThreshold;
        }

        const min_lag_usize: usize = @intCast(params.min_lag);
        const max_lag_usize: usize = @intCast(params.max_lag);
        const averaging_usize: usize = @intCast(params.averaging_length);
        const threshold_usize: usize = @intCast(params.sign_change_threshold);

        const window_tail = if (averaging_usize > 0) averaging_usize else max_lag_usize;
        const history_length = std.math.add(usize, max_lag_usize, window_tail) catch return error.InvalidMaxLag;
        if (history_length == 0 or history_length > max_history_length) {
            return error.InvalidMaxLag;
        }
        const active_lag_count = max_lag_usize - min_lag_usize + 1;

        const effective_highpass = if (params.source == .book) book_highpass_period else params.highpass_period;
        const coefficients = try computeRoofCoefficients(effective_highpass, params.smoothing_period);

        var mnemonic_storage: [mnemonic_buffer_size]u8 = undefined;
        const primary_mnemonic = try mnemonic(&mnemonic_storage, params);

        var description_storage: [description_buffer_size]u8 = undefined;
        const primary_description = std.fmt.bufPrint(
            &description_storage,
            "Autocorrelation reversals {s}",
            .{primary_mnemonic},
        ) catch return error.MnemonicTooLong;

        var mnemonic_sc_storage: [mnemonic_buffer_size]u8 = undefined;
        const secondary_mnemonic = try signChangesMnemonic(&mnemonic_sc_storage, params);

        var description_sc_storage: [description_buffer_size]u8 = undefined;
        const secondary_description = std.fmt.bufPrint(
            &description_sc_storage,
            "Autocorrelation reversals sign changes {s}",
            .{secondary_mnemonic},
        ) catch return error.MnemonicTooLong;

        const history = allocator.alloc(f64, history_length) catch return error.OutOfMemory;
        errdefer allocator.free(history);
        @memset(history, 0.0);

        const correlations = allocator.alloc(f64, active_lag_count) catch return error.OutOfMemory;
        errdefer allocator.free(correlations);
        @memset(correlations, 0.0);

        const previous_correlations = allocator.alloc(f64, active_lag_count) catch return error.OutOfMemory;
        errdefer allocator.free(previous_correlations);
        @memset(previous_correlations, 0.0);

        const scratch_history = allocator.alloc(f64, history_length) catch return error.OutOfMemory;
        errdefer allocator.free(scratch_history);
        @memset(scratch_history, 0.0);

        const scratch_correlations = allocator.alloc(f64, active_lag_count) catch return error.OutOfMemory;
        errdefer allocator.free(scratch_correlations);
        @memset(scratch_correlations, 0.0);

        const bar_comp = params.bar_component orelse bar_component.default_bar_component;
        const quote_comp = params.quote_component orelse quote_component.default_quote_component;
        const trade_comp = params.trade_component orelse trade_component.default_trade_component;

        return .{
            .allocator = allocator,
            .resolved = .{
                .min_lag = min_lag_usize,
                .max_lag = max_lag_usize,
                .averaging_length = averaging_usize,
                .highpass_period = params.highpass_period,
                .smoothing_period = params.smoothing_period,
                .sign_change_threshold = threshold_usize,
                .source = params.source,
            },
            .effective_highpass = effective_highpass,
            .history_length = history_length,
            .active_lag_count = active_lag_count,
            .coefficients = coefficients,
            .history = history,
            .correlations = correlations,
            .previous_correlations = previous_correlations,
            .scratch_history = scratch_history,
            .scratch_correlations = scratch_correlations,
            .last_output = unavailableOutput(),
            .bar_func = bar_component.componentValue(bar_comp),
            .quote_func = quote_component.componentValue(quote_comp),
            .trade_func = trade_component.componentValue(trade_comp),
            .mnemonic_storage = mnemonic_storage,
            .mnemonic_len = primary_mnemonic.len,
            .description_storage = description_storage,
            .description_len = primary_description.len,
            .mnemonic_sc_storage = mnemonic_sc_storage,
            .mnemonic_sc_len = secondary_mnemonic.len,
            .description_sc_storage = description_sc_storage,
            .description_sc_len = secondary_description.len,
        };
    }

    /// Constructs an `AutoCorrelationReversals` instance with Listing 8-4 defaults.
    pub fn initDefault(allocator: std.mem.Allocator) Error!AutoCorrelationReversals {
        return init(allocator, defaultParams());
    }

    /// Frees heap memory owned by this indicator.
    pub fn deinit(self: *AutoCorrelationReversals) void {
        self.allocator.free(self.history);
        self.allocator.free(self.correlations);
        self.allocator.free(self.previous_correlations);
        self.allocator.free(self.scratch_history);
        self.allocator.free(self.scratch_correlations);
    }

    /// No-op hook for `factory.heapAlloc` compatibility; metadata slices are computed on demand.
    pub fn fixSlices(self: *AutoCorrelationReversals) void {
        _ = self;
    }

    /// Clears streaming state while preserving configuration and filter coefficients.
    pub fn reset(self: *AutoCorrelationReversals) void {
        self.x1 = 0.0;
        self.x2 = 0.0;
        self.h1 = 0.0;
        self.h2 = 0.0;
        self.f1 = 0.0;
        self.f2 = 0.0;
        @memset(self.history, 0.0);
        @memset(self.correlations, 0.0);
        @memset(self.previous_correlations, 0.0);
        @memset(self.scratch_history, 0.0);
        @memset(self.scratch_correlations, 0.0);
        self.latest_sign_changes = 0;
        self.latest_reversal = 0.0;
        self.sample_count = 0;
        self.last_output = unavailableOutput();
    }

    pub fn mnemonicText(self: *const AutoCorrelationReversals) []const u8 {
        return self.mnemonic_storage[0..self.mnemonic_len];
    }

    fn descriptionText(self: *const AutoCorrelationReversals) []const u8 {
        return self.description_storage[0..self.description_len];
    }

    pub fn signChangesMnemonicText(self: *const AutoCorrelationReversals) []const u8 {
        return self.mnemonic_sc_storage[0..self.mnemonic_sc_len];
    }

    fn signChangesDescriptionText(self: *const AutoCorrelationReversals) []const u8 {
        return self.description_sc_storage[0..self.description_sc_len];
    }

    pub fn parameters(self: *const AutoCorrelationReversals) ResolvedParams {
        return self.resolved;
    }

    pub fn minLag(self: *const AutoCorrelationReversals) usize {
        return self.resolved.min_lag;
    }

    pub fn maxLag(self: *const AutoCorrelationReversals) usize {
        return self.resolved.max_lag;
    }

    pub fn averagingLength(self: *const AutoCorrelationReversals) usize {
        return self.resolved.averaging_length;
    }

    pub fn highpassPeriod(self: *const AutoCorrelationReversals) f64 {
        return self.resolved.highpass_period;
    }

    pub fn effectiveHighpassPeriod(self: *const AutoCorrelationReversals) f64 {
        return self.effective_highpass;
    }

    pub fn smoothingPeriod(self: *const AutoCorrelationReversals) f64 {
        return self.resolved.smoothing_period;
    }

    pub fn signChangeThreshold(self: *const AutoCorrelationReversals) usize {
        return self.resolved.sign_change_threshold;
    }

    pub fn source(self: *const AutoCorrelationReversals) AutoCorrelationReversalsSource {
        return self.resolved.source;
    }

    pub fn warmupBars(self: *const AutoCorrelationReversals) usize {
        return self.history_length;
    }

    pub fn samplesSeen(self: *const AutoCorrelationReversals) usize {
        return self.sample_count;
    }

    pub fn reversal(self: *const AutoCorrelationReversals) f64 {
        return self.last_output.reversal;
    }

    pub fn signChanges(self: *const AutoCorrelationReversals) f64 {
        return self.last_output.sign_changes;
    }

    pub fn output(self: *const AutoCorrelationReversals) AutoCorrelationReversalsResult {
        return self.last_output;
    }

    pub fn state(self: *const AutoCorrelationReversals) AutoCorrelationReversalsState {
        return .{
            .high_pass = self.h1,
            .filtered = self.f1,
            .correlations = self.correlations,
            .previous_correlations = self.previous_correlations,
            .sign_changes = self.latest_sign_changes,
            .reversal = self.latest_reversal,
        };
    }

    pub fn tryUpdate(self: *AutoCorrelationReversals, sample: f64) Error!AutoCorrelationReversalsResult {
        if (math.isInf(sample)) {
            return error.InvalidSample;
        }
        if (math.isNan(sample)) {
            return unavailableOutput();
        }

        const coeff = self.coefficients;
        const high = coeff.hp0 * (sample - 2.0 * self.x1 + self.x2) +
            coeff.hp1 * self.h1 -
            coeff.hp2 * self.h2;
        const filtered = (coeff.ss1 * (high + self.h1)) / 2.0 +
            coeff.ss2 * self.f1 +
            coeff.ss3 * self.f2;
        if (!math.isFinite(high) or !math.isFinite(filtered)) {
            return error.NumericOverflow;
        }

        self.scratch_history[0] = filtered;
        @memcpy(self.scratch_history[1..self.history_length], self.history[0 .. self.history_length - 1]);
        @memcpy(self.scratch_correlations, self.correlations);

        const configured_window = self.resolved.averaging_length;
        const min_lag_value = self.resolved.min_lag;

        for (0..self.active_lag_count) |index| {
            const lag = min_lag_value + index;
            const window = if (configured_window > 0) configured_window else lag;
            const window_float: f64 = @floatFromInt(window);

            var sum_x: f64 = 0.0;
            var sum_y: f64 = 0.0;
            var sum_xx: f64 = 0.0;
            var sum_xy: f64 = 0.0;
            var sum_yy: f64 = 0.0;
            for (0..window) |offset| {
                const sample_x = self.scratch_history[offset];
                const sample_y = self.scratch_history[lag + offset];
                sum_x += sample_x;
                sum_y += sample_y;
                sum_xx += sample_x * sample_x;
                sum_xy += sample_x * sample_y;
                sum_yy += sample_y * sample_y;
            }

            const var_x = window_float * sum_xx - sum_x * sum_x;
            const var_y = window_float * sum_yy - sum_y * sum_y;
            const denominator = var_x * var_y;
            if (!math.isFinite(sum_x) or !math.isFinite(sum_y) or
                !math.isFinite(sum_xx) or !math.isFinite(sum_xy) or !math.isFinite(sum_yy) or
                !math.isFinite(denominator))
            {
                return error.NumericOverflow;
            }
            if (denominator > 0.0) {
                const numerator = window_float * sum_xy - sum_x * sum_y;
                self.scratch_correlations[index] = numerator / @sqrt(denominator);
            }
            self.scratch_correlations[index] = 0.5 * (self.scratch_correlations[index] + 1.0);
            if (!math.isFinite(self.scratch_correlations[index])) {
                return error.NumericOverflow;
            }
        }

        var crossing_count: usize = 0;
        for (0..self.active_lag_count) |index| {
            const current_value = self.scratch_correlations[index];
            const previous_value = self.correlations[index];
            if ((current_value > 0.5 and previous_value < 0.5) or
                (current_value < 0.5 and previous_value > 0.5))
            {
                crossing_count += 1;
            }
        }

        const reversal_value: f64 = if (crossing_count > self.resolved.sign_change_threshold) 1.0 else 0.0;

        self.x2 = self.x1;
        self.x1 = sample;
        self.h2 = self.h1;
        self.h1 = high;
        self.f2 = self.f1;
        self.f1 = filtered;
        @memcpy(self.previous_correlations, self.correlations);
        @memcpy(self.correlations, self.scratch_correlations);
        @memcpy(self.history, self.scratch_history);
        self.latest_sign_changes = crossing_count;
        self.latest_reversal = reversal_value;
        self.sample_count += 1;

        const computed = if (self.sample_count > self.history_length)
            AutoCorrelationReversalsResult{
                .reversal = reversal_value,
                .sign_changes = @floatFromInt(crossing_count),
            }
        else
            unavailableOutput();
        self.last_output = computed;
        return computed;
    }

    pub fn update(self: *AutoCorrelationReversals, sample: f64) AutoCorrelationReversalsResult {
        return self.tryUpdate(sample) catch @panic("AutoCorrelationReversals.update failed");
    }

    pub const updateSample = update;

    fn wrapEntity(time: i64, out_value: AutoCorrelationReversalsResult) OutputArray {
        var arr = OutputArray{};
        arr.append(.{ .scalar = .{ .time = time, .value = out_value.reversal } });
        arr.append(.{ .scalar = .{ .time = time, .value = out_value.sign_changes } });
        return arr;
    }

    pub fn updateScalar(self: *AutoCorrelationReversals, sample: *const Scalar) OutputArray {
        return wrapEntity(sample.time, self.update(sample.value));
    }

    pub fn updateBar(self: *AutoCorrelationReversals, sample: *const Bar) OutputArray {
        return wrapEntity(sample.time, self.update(self.bar_func(sample.*)));
    }

    pub fn updateQuote(self: *AutoCorrelationReversals, sample: *const Quote) OutputArray {
        return wrapEntity(sample.time, self.update(self.quote_func(sample.*)));
    }

    pub fn updateTrade(self: *AutoCorrelationReversals, sample: *const Trade) OutputArray {
        return wrapEntity(sample.time, self.update(self.trade_func(sample.*)));
    }

    pub fn isPrimed(self: *const AutoCorrelationReversals) bool {
        return self.sample_count > self.history_length;
    }

    pub fn getMetadata(self: *const AutoCorrelationReversals, out: *Metadata) void {
        const primary_mnemonic = self.mnemonicText();
        const primary_description = self.descriptionText();
        const texts = [_]build_metadata_mod.OutputText{
            .{ .mnemonic = primary_mnemonic, .description = primary_description },
            .{
                .mnemonic = self.signChangesMnemonicText(),
                .description = self.signChangesDescriptionText(),
            },
        };
        build_metadata_mod.buildMetadata(
            out,
            .auto_correlation_reversals,
            primary_mnemonic,
            primary_description,
            &texts,
        );
    }

    pub fn indicator(self: *AutoCorrelationReversals) indicator_mod.Indicator {
        return .{
            .ptr = @ptrCast(self),
            .vtable = &vtable,
        };
    }

    const vtable = indicator_mod.Indicator.GenVTable(AutoCorrelationReversals);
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
    try testing.expect(!math.isNan(actual));
    const scale = @max(1.0, @abs(expected));
    try testing.expect(@abs(actual - expected) <= tolerance * scale);
}

fn assertReferenceFixture(
    params: AutoCorrelationReversalsParams,
    expected_reversal: [252]f64,
    expected_sign_changes: [252]f64,
) !void {
    const inputs = testdata.testInput();
    var instance = try AutoCorrelationReversals.init(testing.allocator, params);
    defer instance.deinit();

    const max_lag_usize: usize = @intCast(params.max_lag);
    const averaging_usize: usize = @intCast(params.averaging_length);
    const expected_warmup = max_lag_usize + (if (averaging_usize > 0) averaging_usize else max_lag_usize);
    try testing.expectEqual(expected_warmup, instance.warmupBars());
    try testing.expect(!instance.isPrimed());

    for (inputs, 0..) |sample, bar_index| {
        const computed = instance.update(sample);
        try testing.expectEqual(bar_index >= expected_warmup, instance.isPrimed());
        try expectCloseOrNan(computed.reversal, expected_reversal[bar_index], fixture_tolerance);
        try expectCloseOrNan(computed.sign_changes, expected_sign_changes[bar_index], fixture_tolerance);
        try expectCloseOrNan(instance.reversal(), expected_reversal[bar_index], fixture_tolerance);
        try expectCloseOrNan(instance.signChanges(), expected_sign_changes[bar_index], fixture_tolerance);
    }
}

test "AutoCorrelationReversals matches all 12 reference fixtures" {
    try assertReferenceFixture(
        .{ .min_lag = 3, .max_lag = 48, .averaging_length = 3, .highpass_period = 48.0, .smoothing_period = 10.0, .sign_change_threshold = 24, .source = .book },
        testdata.expectedL03_L148_A3_HP48_LP10_T24_SRCbook_REVERSAL(),
        testdata.expectedL03_L148_A3_HP48_LP10_T24_SRCbook_SIGN_CHANGES(),
    );
    try assertReferenceFixture(
        .{ .min_lag = 3, .max_lag = 48, .averaging_length = 0, .highpass_period = 48.0, .smoothing_period = 10.0, .sign_change_threshold = 24, .source = .book },
        testdata.expectedL03_L148_A0_HP48_LP10_T24_SRCbook_REVERSAL(),
        testdata.expectedL03_L148_A0_HP48_LP10_T24_SRCbook_SIGN_CHANGES(),
    );
    try assertReferenceFixture(
        .{ .min_lag = 3, .max_lag = 48, .averaging_length = 1, .highpass_period = 48.0, .smoothing_period = 10.0, .sign_change_threshold = 24, .source = .book },
        testdata.expectedL03_L148_A1_HP48_LP10_T24_SRCbook_REVERSAL(),
        testdata.expectedL03_L148_A1_HP48_LP10_T24_SRCbook_SIGN_CHANGES(),
    );
    try assertReferenceFixture(
        .{ .min_lag = 3, .max_lag = 48, .averaging_length = 2, .highpass_period = 48.0, .smoothing_period = 10.0, .sign_change_threshold = 24, .source = .book },
        testdata.expectedL03_L148_A2_HP48_LP10_T24_SRCbook_REVERSAL(),
        testdata.expectedL03_L148_A2_HP48_LP10_T24_SRCbook_SIGN_CHANGES(),
    );
    try assertReferenceFixture(
        .{ .min_lag = 3, .max_lag = 48, .averaging_length = 5, .highpass_period = 48.0, .smoothing_period = 10.0, .sign_change_threshold = 24, .source = .book },
        testdata.expectedL03_L148_A5_HP48_LP10_T24_SRCbook_REVERSAL(),
        testdata.expectedL03_L148_A5_HP48_LP10_T24_SRCbook_SIGN_CHANGES(),
    );
    try assertReferenceFixture(
        .{ .min_lag = 3, .max_lag = 48, .averaging_length = 100, .highpass_period = 48.0, .smoothing_period = 10.0, .sign_change_threshold = 24, .source = .book },
        testdata.expectedL03_L148_A100_HP48_LP10_T24_SRCbook_REVERSAL(),
        testdata.expectedL03_L148_A100_HP48_LP10_T24_SRCbook_SIGN_CHANGES(),
    );
    try assertReferenceFixture(
        .{ .min_lag = 3, .max_lag = 48, .averaging_length = 3, .highpass_period = 48.0, .smoothing_period = 10.5, .sign_change_threshold = 24, .source = .book },
        testdata.expectedL03_L148_A3_HP48_LP10_5_T24_SRCbook_REVERSAL(),
        testdata.expectedL03_L148_A3_HP48_LP10_5_T24_SRCbook_SIGN_CHANGES(),
    );
    try assertReferenceFixture(
        .{ .min_lag = 3, .max_lag = 48, .averaging_length = 3, .highpass_period = 48.0, .smoothing_period = 20.0, .sign_change_threshold = 24, .source = .book },
        testdata.expectedL03_L148_A3_HP48_LP20_T24_SRCbook_REVERSAL(),
        testdata.expectedL03_L148_A3_HP48_LP20_T24_SRCbook_SIGN_CHANGES(),
    );
    try assertReferenceFixture(
        .{ .min_lag = 3, .max_lag = 48, .averaging_length = 3, .highpass_period = 80.0, .smoothing_period = 10.0, .sign_change_threshold = 24, .source = .book },
        testdata.expectedL03_L148_A3_HP80_LP10_T24_SRCbook_REVERSAL(),
        testdata.expectedL03_L148_A3_HP80_LP10_T24_SRCbook_SIGN_CHANGES(),
    );
    try assertReferenceFixture(
        .{ .min_lag = 3, .max_lag = 48, .averaging_length = 3, .highpass_period = 80.0, .smoothing_period = 10.0, .sign_change_threshold = 24, .source = .configured_highpass },
        testdata.expectedL03_L148_A3_HP80_LP10_T24_SRCconfigured_highpass_REVERSAL(),
        testdata.expectedL03_L148_A3_HP80_LP10_T24_SRCconfigured_highpass_SIGN_CHANGES(),
    );
    try assertReferenceFixture(
        .{ .min_lag = 3, .max_lag = 24, .averaging_length = 3, .highpass_period = 48.0, .smoothing_period = 10.0, .sign_change_threshold = 12, .source = .book },
        testdata.expectedL03_L124_A3_HP48_LP10_T12_SRCbook_REVERSAL(),
        testdata.expectedL03_L124_A3_HP48_LP10_T12_SRCbook_SIGN_CHANGES(),
    );
    try assertReferenceFixture(
        .{ .min_lag = 3, .max_lag = 48, .averaging_length = 203, .highpass_period = 48.0, .smoothing_period = 10.0, .sign_change_threshold = 24, .source = .book },
        testdata.expectedL03_L148_A203_HP48_LP10_T24_SRCbook_REVERSAL(),
        testdata.expectedL03_L148_A203_HP48_LP10_T24_SRCbook_SIGN_CHANGES(),
    );
}

test "AutoCorrelationReversals mnemonics, metadata, validation, reset, and entity parity" {
    var storage: [mnemonic_buffer_size]u8 = undefined;
    try testing.expectEqualStrings("acr(3, 48, 3, 48, 10, 24)", try mnemonic(&storage, defaultParams()));
    try testing.expectEqualStrings("acr-sc(3, 48, 3, 48, 10, 24)", try signChangesMnemonic(&storage, defaultParams()));
    try testing.expectEqualStrings(
        "acr(3, 48, 3, 80, 10.5, 24, configured-highpass)",
        try mnemonic(&storage, .{ .highpass_period = 80.0, .smoothing_period = 10.5, .source = .configured_highpass }),
    );
    try testing.expectEqualStrings(
        "acr(3, 48, 3, 48, 10, 24, hl/2)",
        try mnemonic(&storage, .{ .bar_component = .median }),
    );
    try testing.expectEqualStrings(
        "acr(3, 48, 3, 48, 10, 24, b)",
        try mnemonic(&storage, .{ .quote_component = .bid }),
    );
    try testing.expectEqualStrings(
        "acr(3, 48, 3, 48, 10, 24, v)",
        try mnemonic(&storage, .{ .trade_component = .volume }),
    );
    try testing.expectEqualStrings(
        "acr(3, 48, 3, 48, 10, 24, configured-highpass, hlcc/4, (bas+abs)/(bs+as), v)",
        try mnemonic(&storage, .{
            .source = .configured_highpass,
            .bar_component = .weighted,
            .quote_component = .weighted_mid,
            .trade_component = .volume,
        }),
    );

    var instance = try AutoCorrelationReversals.initDefault(testing.allocator);
    defer instance.deinit();
    var meta: Metadata = undefined;
    instance.getMetadata(&meta);
    try testing.expectEqual(identifier_mod.Identifier.auto_correlation_reversals, meta.identifier);
    try testing.expectEqualStrings("acr(3, 48, 3, 48, 10, 24)", meta.mnemonic);
    try testing.expectEqualStrings("Autocorrelation reversals acr(3, 48, 3, 48, 10, 24)", meta.description);
    try testing.expectEqual(@as(usize, 2), meta.outputs_len);
    try testing.expectEqual(@as(i32, 1), meta.outputs_buf[0].kind);
    try testing.expectEqual(shape_mod.Shape.scalar, meta.outputs_buf[0].shape);
    try testing.expectEqualStrings("acr(3, 48, 3, 48, 10, 24)", meta.outputs_buf[0].mnemonic);
    try testing.expectEqual(@as(i32, 2), meta.outputs_buf[1].kind);
    try testing.expectEqual(shape_mod.Shape.scalar, meta.outputs_buf[1].shape);
    try testing.expectEqualStrings("acr-sc(3, 48, 3, 48, 10, 24)", meta.outputs_buf[1].mnemonic);

    const desc = descriptor_mod.descriptorOf(.auto_correlation_reversals).?;
    try testing.expectEqualStrings("John Ehlers", desc.family);
    try testing.expectEqual(role_mod.Role.reversal, desc.outputs[0].role);
    try testing.expectEqual(pane_mod.Pane.own, desc.outputs[0].pane);
    try testing.expectEqual(role_mod.Role.bounded_oscillator, desc.outputs[1].role);
    try testing.expectEqual(pane_mod.Pane.own, desc.outputs[1].pane);

    try testing.expectError(error.InvalidMinLag, AutoCorrelationReversals.init(testing.allocator, .{ .min_lag = 2 }));
    try testing.expectError(error.InvalidMaxLag, AutoCorrelationReversals.init(testing.allocator, .{ .min_lag = 10, .max_lag = 9 }));
    try testing.expectError(error.InvalidAveragingLength, AutoCorrelationReversals.init(testing.allocator, .{ .averaging_length = -1 }));
    try testing.expectError(error.InvalidHighpassPeriod, AutoCorrelationReversals.init(testing.allocator, .{ .highpass_period = 4.9 }));
    try testing.expectError(error.InvalidSmoothingPeriod, AutoCorrelationReversals.init(testing.allocator, .{ .smoothing_period = 1.9 }));
    try testing.expectError(error.InvalidSignChangeThreshold, AutoCorrelationReversals.init(testing.allocator, .{ .sign_change_threshold = -1 }));

    const inputs = testdata.testInput();
    for (inputs[0..60]) |sample| {
        _ = instance.update(sample);
    }
    const before_samples = instance.samplesSeen();
    const before_high = instance.state().high_pass;
    const nan_out = instance.update(math.nan(f64));
    try testing.expect(math.isNan(nan_out.reversal));
    try testing.expect(math.isNan(nan_out.sign_changes));
    try testing.expectEqual(before_samples, instance.samplesSeen());
    try testing.expectError(error.InvalidSample, instance.tryUpdate(math.inf(f64)));
    try testing.expectEqual(before_high, instance.state().high_pass);

    instance.reset();
    try testing.expectEqual(@as(usize, 0), instance.samplesSeen());
    try testing.expect(!instance.isPrimed());

    var scalar_stream = try AutoCorrelationReversals.initDefault(testing.allocator);
    defer scalar_stream.deinit();
    var bar_stream = try AutoCorrelationReversals.initDefault(testing.allocator);
    defer bar_stream.deinit();
    var quote_stream = try AutoCorrelationReversals.initDefault(testing.allocator);
    defer quote_stream.deinit();
    var trade_stream = try AutoCorrelationReversals.initDefault(testing.allocator);
    defer trade_stream.deinit();

    const opens = testdata.testOpen();
    const highs = testdata.testHigh();
    const lows = testdata.testLow();
    for (0..70) |index| {
        const close_price = inputs[index];
        const timestamp: i64 = @intCast(index);
        const scalar_out = scalar_stream.updateScalar(&.{ .time = timestamp, .value = close_price });
        const bar_out = bar_stream.updateBar(&.{
            .time = timestamp,
            .open = opens[index],
            .high = highs[index],
            .low = lows[index],
            .close = close_price,
            .volume = 100.0,
        });
        const quote_out = quote_stream.updateQuote(&.{
            .time = timestamp,
            .bid_price = close_price - 0.5,
            .ask_price = close_price + 0.5,
            .bid_size = 10.0,
            .ask_size = 10.0,
        });
        const trade_out = trade_stream.updateTrade(&.{
            .time = timestamp,
            .price = close_price,
            .volume = 25.0,
        });
        for (0..2) |stream_index| {
            try expectCloseOrNan(bar_out.values[stream_index].scalar.value, scalar_out.values[stream_index].scalar.value, exact_tolerance);
            try expectCloseOrNan(quote_out.values[stream_index].scalar.value, scalar_out.values[stream_index].scalar.value, exact_tolerance);
            try expectCloseOrNan(trade_out.values[stream_index].scalar.value, scalar_out.values[stream_index].scalar.value, exact_tolerance);
        }
    }
}
