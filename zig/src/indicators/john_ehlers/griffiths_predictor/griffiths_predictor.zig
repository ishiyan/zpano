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

const agc_decay: f64 = 0.991;
const initial_peak: f64 = 0.1;
const array_limit: usize = 200;
const mnemonic_buffer_size: usize = 96;
const description_buffer_size: usize = 160;

/// Output indices for Ehlers' Griffiths Predictor indicator.
pub const GriffithsPredictorOutput = enum(u8) {
    signal = 1,
    prediction = 2,
};

/// Selects the multi-step forecast shift recurrence for `GriffithsPredictor`.
pub const Mode = enum(u8) {
    article = 0,
    tradestation = 1,

    pub fn asStr(self: Mode) []const u8 {
        return switch (self) {
            .article => "article",
            .tradestation => "tradestation",
        };
    }

    pub fn fromStr(text: []const u8) ?Mode {
        if (std.mem.eql(u8, text, "article")) return .article;
        if (std.mem.eql(u8, text, "tradestation")) return .tradestation;
        return null;
    }
};

pub const GriffithsPredictorMode = Mode;

/// Parameters to create a `GriffithsPredictor`.
///
/// Defaults correspond to Ehlers' January 2025 article settings.
pub const GriffithsPredictorParams = struct {
    lower_bound: i32 = 18,
    upper_bound: i32 = 40,
    length: i32 = 18,
    bars_forward: i32 = 2,
    predictor_mode: Mode = .article,
    bar_component: ?bar_component.BarComponent = null,
    quote_component: ?quote_component.QuoteComponent = null,
    trade_component: ?trade_component.TradeComponent = null,
};

pub const Params = GriffithsPredictorParams;

pub fn defaultParams() GriffithsPredictorParams {
    return .{};
}

pub const Error = error{
    InvalidLowerBound,
    InvalidUpperBound,
    InvalidLength,
    InvalidBarsForward,
    InvalidBoundOrder,
    InvalidSample,
    NumericOverflow,
    MnemonicTooLong,
};

fn formatMnemonicInternal(
    buffer: []u8,
    prefix: []const u8,
    params: GriffithsPredictorParams,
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
    const mode_tag: []const u8 = if (params.predictor_mode == .tradestation)
        ", tradestation"
    else
        "";

    return std.fmt.bufPrint(buffer, "{s}({d}, {d}, {d}, {d}{s}{s})", .{
        prefix,
        params.lower_bound,
        params.upper_bound,
        params.length,
        params.bars_forward,
        mode_tag,
        comp_suffix,
    }) catch return error.MnemonicTooLong;
}

/// Builds the primary signal mnemonic into `buffer`.
pub fn mnemonic(buffer: []u8, params: GriffithsPredictorParams) Error![]const u8 {
    return formatMnemonicInternal(buffer, "gp", params);
}

/// Builds the prediction mnemonic into `buffer`.
pub fn predictionMnemonic(buffer: []u8, params: GriffithsPredictorParams) Error![]const u8 {
    return formatMnemonicInternal(buffer, "gp-pred", params);
}

/// Normalized band-limited signal and multi-step linear prediction per observation.
pub const PredictorOutput = struct {
    signal: f64,
    prediction: f64,
};

/// Snapshot of committed internal Griffiths LMS adaptive filter state.
pub const PredictorState = struct {
    accepted_samples: usize,
    high_pass: f64,
    filtered: f64,
    peak: f64,
    signal: f64,
    fitted_value: f64,
    coefficients_storage: [array_limit + 1]f64 = [_]f64{0.0} ** (array_limit + 1),
    coefficients_len: usize = 0,

    pub fn coefficients(self: *const PredictorState) []const f64 {
        return self.coefficients_storage[0..self.coefficients_len];
    }
};

pub const ResolvedParams = struct {
    lower_bound: usize,
    upper_bound: usize,
    length: usize,
    bars_forward: usize,
    predictor_mode: Mode,
};

/// Ehlers' Griffiths Predictor indicator (January 2025 article).
pub const GriffithsPredictor = struct {
    resolved: ResolvedParams,
    mu_step: f64,
    prime_count: usize,
    hp1: f64,
    hp2: f64,
    hp3: f64,
    ss1: f64,
    ss2: f64,
    ss3: f64,
    sample_count: usize = 0,
    price_previous: f64 = 0.0,
    price_older: f64 = 0.0,
    hp_previous: f64 = 0.0,
    hp_older: f64 = 0.0,
    lp_previous: f64 = 0.0,
    lp_older: f64 = 0.0,
    peak: f64 = initial_peak,
    signal_value: f64 = 0.0,
    fitted_value: f64 = 0.0,
    history_values: [array_limit]f64 = [_]f64{0.0} ** array_limit,
    coefficients: [array_limit + 1]f64 = [_]f64{0.0} ** (array_limit + 1),
    last_output: PredictorOutput,
    bar_func: bar_component.BarFunc,
    quote_func: quote_component.QuoteFunc,
    trade_func: trade_component.TradeFunc,
    mnemonic_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_len: usize = 0,
    description_storage: [description_buffer_size]u8 = undefined,
    description_len: usize = 0,
    mnemonic_pred_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_pred_len: usize = 0,
    description_pred_storage: [description_buffer_size]u8 = undefined,
    description_pred_len: usize = 0,

    pub fn init(params: GriffithsPredictorParams) Error!GriffithsPredictor {
        if (params.lower_bound < 3 or params.lower_bound > @as(i32, @intCast(array_limit))) {
            return error.InvalidLowerBound;
        }
        if (params.upper_bound < 4 or params.upper_bound > @as(i32, @intCast(array_limit))) {
            return error.InvalidUpperBound;
        }
        if (params.length < 2 or params.length > @as(i32, @intCast(array_limit))) {
            return error.InvalidLength;
        }
        if (params.bars_forward < 1 or params.bars_forward > @as(i32, @intCast(array_limit))) {
            return error.InvalidBarsForward;
        }
        if (params.lower_bound >= params.upper_bound) {
            return error.InvalidBoundOrder;
        }

        const lower_bound: usize = @intCast(params.lower_bound);
        const upper_bound: usize = @intCast(params.upper_bound);
        const tap_count: usize = @intCast(params.length);
        const bars_forward: usize = @intCast(params.bars_forward);
        const prime_count: usize = @max(@as(usize, 4), tap_count);
        const mu_step: f64 = 1.0 / @as(f64, @floatFromInt(tap_count));

        const sqrt_two = @sqrt(2.0);
        const hp_angle = sqrt_two * math.pi / @as(f64, @floatFromInt(upper_bound));
        const hp_alpha = @exp(-hp_angle);
        const hp2 = 2.0 * hp_alpha * @cos(hp_angle);
        const hp3 = -hp_alpha * hp_alpha;
        const hp1 = (1.0 + hp2 - hp3) / 4.0;

        const ss_angle = sqrt_two * math.pi / @as(f64, @floatFromInt(lower_bound));
        const ss_alpha = @exp(-ss_angle);
        const ss2 = 2.0 * ss_alpha * @cos(ss_angle);
        const ss3 = -ss_alpha * ss_alpha;
        const ss1 = 1.0 - ss2 - ss3;

        const bar_comp = params.bar_component orelse bar_component.default_bar_component;
        const quote_comp = params.quote_component orelse quote_component.default_quote_component;
        const trade_comp = params.trade_component orelse trade_component.default_trade_component;

        var mnemonic_storage: [mnemonic_buffer_size]u8 = undefined;
        const mn = try mnemonic(&mnemonic_storage, params);

        var description_storage: [description_buffer_size]u8 = undefined;
        const desc = std.fmt.bufPrint(
            &description_storage,
            "Griffiths predictor {s}",
            .{mn},
        ) catch return error.MnemonicTooLong;

        var mnemonic_pred_storage: [mnemonic_buffer_size]u8 = undefined;
        const mn_pred = try predictionMnemonic(&mnemonic_pred_storage, params);

        var description_pred_storage: [description_buffer_size]u8 = undefined;
        const desc_pred = std.fmt.bufPrint(
            &description_pred_storage,
            "Griffiths predictor prediction {s}",
            .{mn_pred},
        ) catch return error.MnemonicTooLong;

        return .{
            .resolved = .{
                .lower_bound = lower_bound,
                .upper_bound = upper_bound,
                .length = tap_count,
                .bars_forward = bars_forward,
                .predictor_mode = params.predictor_mode,
            },
            .mu_step = mu_step,
            .prime_count = prime_count,
            .hp1 = hp1,
            .hp2 = hp2,
            .hp3 = hp3,
            .ss1 = ss1,
            .ss2 = ss2,
            .ss3 = ss3,
            .last_output = .{
                .signal = math.nan(f64),
                .prediction = math.nan(f64),
            },
            .bar_func = bar_component.componentValue(bar_comp),
            .quote_func = quote_component.componentValue(quote_comp),
            .trade_func = trade_component.componentValue(trade_comp),
            .mnemonic_storage = mnemonic_storage,
            .mnemonic_len = mn.len,
            .description_storage = description_storage,
            .description_len = desc.len,
            .mnemonic_pred_storage = mnemonic_pred_storage,
            .mnemonic_pred_len = mn_pred.len,
            .description_pred_storage = description_pred_storage,
            .description_pred_len = desc_pred.len,
        };
    }

    pub fn initDefault() Error!GriffithsPredictor {
        return init(defaultParams());
    }

    pub fn deinit(self: *GriffithsPredictor) void {
        _ = self;
    }

    pub fn reset(self: *GriffithsPredictor) void {
        self.sample_count = 0;
        self.price_previous = 0.0;
        self.price_older = 0.0;
        self.hp_previous = 0.0;
        self.hp_older = 0.0;
        self.lp_previous = 0.0;
        self.lp_older = 0.0;
        self.peak = initial_peak;
        self.signal_value = 0.0;
        self.fitted_value = 0.0;
        @memset(&self.history_values, 0.0);
        @memset(&self.coefficients, 0.0);
        self.last_output = .{
            .signal = math.nan(f64),
            .prediction = math.nan(f64),
        };
    }

    pub fn fixSlices(self: *GriffithsPredictor) void {
        _ = self;
    }

    pub fn mnemonicText(self: *const GriffithsPredictor) []const u8 {
        return self.mnemonic_storage[0..self.mnemonic_len];
    }

    fn descriptionText(self: *const GriffithsPredictor) []const u8 {
        return self.description_storage[0..self.description_len];
    }

    pub fn predictionMnemonicText(self: *const GriffithsPredictor) []const u8 {
        return self.mnemonic_pred_storage[0..self.mnemonic_pred_len];
    }

    fn predictionDescriptionText(self: *const GriffithsPredictor) []const u8 {
        return self.description_pred_storage[0..self.description_pred_len];
    }

    pub fn parameters(self: *const GriffithsPredictor) ResolvedParams {
        return self.resolved;
    }

    pub fn lowerBound(self: *const GriffithsPredictor) usize {
        return self.resolved.lower_bound;
    }

    pub fn upperBound(self: *const GriffithsPredictor) usize {
        return self.resolved.upper_bound;
    }

    pub fn length(self: *const GriffithsPredictor) usize {
        return self.resolved.length;
    }

    pub fn barsForward(self: *const GriffithsPredictor) usize {
        return self.resolved.bars_forward;
    }

    pub fn predictorMode(self: *const GriffithsPredictor) Mode {
        return self.resolved.predictor_mode;
    }

    pub fn warmupBars(self: *const GriffithsPredictor) usize {
        return self.prime_count - 1;
    }

    pub fn samplesSeen(self: *const GriffithsPredictor) usize {
        return self.sample_count;
    }

    pub fn signal(self: *const GriffithsPredictor) f64 {
        return self.last_output.signal;
    }

    pub fn prediction(self: *const GriffithsPredictor) f64 {
        return self.last_output.prediction;
    }

    pub fn output(self: *const GriffithsPredictor) PredictorOutput {
        return self.last_output;
    }

    pub fn state(self: *const GriffithsPredictor) PredictorState {
        const coeffs_len = self.resolved.length + 1;
        var out_state = PredictorState{
            .accepted_samples = self.sample_count,
            .high_pass = self.hp_previous,
            .filtered = self.lp_previous,
            .peak = self.peak,
            .signal = self.signal_value,
            .fitted_value = self.fitted_value,
            .coefficients_len = coeffs_len,
        };
        @memcpy(out_state.coefficients_storage[0..coeffs_len], self.coefficients[0..coeffs_len]);
        return out_state;
    }

    pub fn tryUpdate(self: *GriffithsPredictor, sample: f64) Error!PredictorOutput {
        if (math.isInf(sample)) {
            return error.InvalidSample;
        }
        if (math.isNan(sample)) {
            return .{
                .signal = math.nan(f64),
                .prediction = math.nan(f64),
            };
        }

        const next_count = self.sample_count + 1;
        var high_pass: f64 = 0.0;
        var filtered: f64 = 0.0;
        if (next_count >= 4) {
            high_pass = self.hp1 * (sample - 2.0 * self.price_previous + self.price_older) +
                self.hp2 * self.hp_previous +
                self.hp3 * self.hp_older;
            filtered = self.ss1 * ((high_pass + self.hp_previous) / 2.0) +
                self.ss2 * self.lp_previous +
                self.ss3 * self.lp_older;
            if (!math.isFinite(high_pass) or !math.isFinite(filtered)) {
                return error.NumericOverflow;
            }
        }

        var next_peak = agc_decay * self.peak;
        if (@abs(filtered) > next_peak) {
            next_peak = @abs(filtered);
        }
        var next_signal = self.signal_value;
        if (next_peak != 0.0) {
            next_signal = filtered / next_peak;
        }
        if (!math.isFinite(next_peak) or !math.isFinite(next_signal)) {
            return error.NumericOverflow;
        }

        const tap_count = self.resolved.length;
        var next_history: [array_limit]f64 = [_]f64{0.0} ** array_limit;
        next_history[0] = next_signal;
        if (tap_count > 1) {
            @memcpy(next_history[1..tap_count], self.history_values[0 .. tap_count - 1]);
        }

        var window: [array_limit + 1]f64 = [_]f64{0.0} ** (array_limit + 1);
        for (1..tap_count + 1) |tap| {
            window[tap] = next_history[tap_count - tap];
        }

        var fitted: f64 = 0.0;
        for (1..tap_count + 1) |tap| {
            fitted += window[tap_count - tap] * self.coefficients[tap];
        }
        const error_term = window[tap_count] - fitted;

        var next_coefficients: [array_limit + 1]f64 = [_]f64{0.0} ** (array_limit + 1);
        @memcpy(next_coefficients[0 .. tap_count + 1], self.coefficients[0 .. tap_count + 1]);
        for (1..tap_count + 1) |tap| {
            next_coefficients[tap] += self.mu_step * error_term * window[tap_count - tap];
            if (!math.isFinite(next_coefficients[tap])) {
                return error.NumericOverflow;
            }
        }

        var forecast_window: [array_limit + 1]f64 = [_]f64{0.0} ** (array_limit + 1);
        @memcpy(forecast_window[0 .. tap_count + 1], window[0 .. tap_count + 1]);
        var forecast_value: f64 = 0.0;
        const is_tradestation = self.resolved.predictor_mode == .tradestation;
        for (1..self.resolved.bars_forward + 1) |advance| {
            forecast_value = 0.0;
            for (1..tap_count + 1) |tap| {
                forecast_value += forecast_window[tap_count + 1 - tap] * next_coefficients[tap];
            }
            if (is_tradestation and advance <= tap_count and advance <= tap_count - advance) {
                const end_inclusive = tap_count - advance;
                for (advance..end_inclusive + 1) |index| {
                    forecast_window[index] = forecast_window[index + 1];
                }
            }
            if (tap_count > 1) {
                for (1..tap_count) |index| {
                    forecast_window[index] = forecast_window[index + 1];
                }
            }
            forecast_window[tap_count] = forecast_value;
        }
        if (!math.isFinite(forecast_value)) {
            return error.NumericOverflow;
        }

        self.sample_count = next_count;
        self.price_older = self.price_previous;
        self.price_previous = sample;
        self.hp_older = self.hp_previous;
        self.hp_previous = high_pass;
        self.lp_older = self.lp_previous;
        self.lp_previous = filtered;
        self.peak = next_peak;
        self.signal_value = next_signal;
        self.fitted_value = fitted;
        @memcpy(self.history_values[0..tap_count], next_history[0..tap_count]);
        @memcpy(self.coefficients[0 .. tap_count + 1], next_coefficients[0 .. tap_count + 1]);

        const computed: PredictorOutput = if (self.sample_count >= self.prime_count) .{
            .signal = next_signal,
            .prediction = forecast_value,
        } else .{
            .signal = math.nan(f64),
            .prediction = math.nan(f64),
        };
        self.last_output = computed;
        return computed;
    }

    pub fn update(self: *GriffithsPredictor, sample: f64) PredictorOutput {
        return self.tryUpdate(sample) catch @panic("GriffithsPredictor.update failed");
    }

    pub const updateSample = update;

    fn wrapEntity(time: i64, out_value: PredictorOutput) OutputArray {
        var arr = OutputArray{};
        arr.append(.{ .scalar = .{ .time = time, .value = out_value.signal } });
        arr.append(.{ .scalar = .{ .time = time, .value = out_value.prediction } });
        return arr;
    }

    pub fn updateScalar(self: *GriffithsPredictor, sample: *const Scalar) OutputArray {
        return wrapEntity(sample.time, self.update(sample.value));
    }

    pub fn updateBar(self: *GriffithsPredictor, sample: *const Bar) OutputArray {
        return wrapEntity(sample.time, self.update(self.bar_func(sample.*)));
    }

    pub fn updateQuote(self: *GriffithsPredictor, sample: *const Quote) OutputArray {
        return wrapEntity(sample.time, self.update(self.quote_func(sample.*)));
    }

    pub fn updateTrade(self: *GriffithsPredictor, sample: *const Trade) OutputArray {
        return wrapEntity(sample.time, self.update(self.trade_func(sample.*)));
    }

    pub fn isPrimed(self: *const GriffithsPredictor) bool {
        return self.sample_count >= self.prime_count;
    }

    pub fn getMetadata(self: *const GriffithsPredictor, out: *Metadata) void {
        const mn = self.mnemonicText();
        const desc = self.descriptionText();
        const texts = [_]build_metadata_mod.OutputText{
            .{ .mnemonic = mn, .description = desc },
            .{
                .mnemonic = self.predictionMnemonicText(),
                .description = self.predictionDescriptionText(),
            },
        };
        build_metadata_mod.buildMetadata(out, .griffiths_predictor, mn, desc, &texts);
    }

    pub fn indicator(self: *GriffithsPredictor) indicator_mod.Indicator {
        return .{
            .ptr = @ptrCast(self),
            .vtable = &vtable,
        };
    }

    const vtable = indicator_mod.Indicator.GenVTable(GriffithsPredictor);
};

const testing = std.testing;
const testdata = @import("testdata.zig");

const fixture_tolerance: f64 = 2e-13;

fn expectCloseOrNan(actual: f64, expected: f64) !void {
    if (math.isNan(expected)) {
        try testing.expect(math.isNan(actual));
        return;
    }
    try testing.expect(math.isFinite(actual));
    try testing.expect(@abs(actual - expected) <= fixture_tolerance);
}

fn statesEqual(left: *const PredictorState, right: *const PredictorState) bool {
    return left.accepted_samples == right.accepted_samples and
        left.high_pass == right.high_pass and
        left.filtered == right.filtered and
        left.peak == right.peak and
        left.signal == right.signal and
        left.fitted_value == right.fitted_value and
        std.mem.eql(f64, left.coefficients(), right.coefficients());
}

fn verifyReferenceCase(
    params: Params,
    input_close: *const [252]f64,
    expected_signal: *const [252]f64,
    expected_pred: *const [252]f64,
) !void {
    var instance = try GriffithsPredictor.init(params);
    defer instance.deinit();

    const tap_count: usize = @intCast(params.length);
    const prime_count: usize = @max(@as(usize, 4), tap_count);

    for (0..252) |bar_index| {
        const computed = instance.update(input_close[bar_index]);
        try testing.expectEqual(bar_index + 1 >= prime_count, instance.isPrimed());
        try expectCloseOrNan(computed.signal, expected_signal[bar_index]);
        try expectCloseOrNan(computed.prediction, expected_pred[bar_index]);
        try expectCloseOrNan(instance.signal(), expected_signal[bar_index]);
        try expectCloseOrNan(instance.prediction(), expected_pred[bar_index]);
    }

    const final_state = instance.state();
    const coeffs = final_state.coefficients();
    try testing.expectEqual(tap_count + 1, coeffs.len);
    try testing.expectEqual(@as(f64, 0.0), coeffs[0]);
    try testing.expectEqual(@as(f64, 0.0), coeffs[tap_count]);
}

test "GriffithsPredictor reference vectors (32 combinations)" {
    const input_close = testdata.testInput();

    const cases = [_]struct {
        params: Params,
        sig_fn: *const fn () [252]f64,
        pred_fn: *const fn () [252]f64,
    }{
        .{ .params = .{ .lower_bound = 18, .upper_bound = 40, .length = 18, .bars_forward = 1, .predictor_mode = .article }, .sig_fn = &testdata.expectedLB18_UB40_L18_BF1_V0_SIGNAL, .pred_fn = &testdata.expectedLB18_UB40_L18_BF1_V0_PRED },
        .{ .params = .{ .lower_bound = 18, .upper_bound = 40, .length = 18, .bars_forward = 1, .predictor_mode = .tradestation }, .sig_fn = &testdata.expectedLB18_UB40_L18_BF1_V1_SIGNAL, .pred_fn = &testdata.expectedLB18_UB40_L18_BF1_V1_PRED },
        .{ .params = .{ .lower_bound = 18, .upper_bound = 40, .length = 18, .bars_forward = 2, .predictor_mode = .article }, .sig_fn = &testdata.expectedLB18_UB40_L18_BF2_V0_SIGNAL, .pred_fn = &testdata.expectedLB18_UB40_L18_BF2_V0_PRED },
        .{ .params = .{ .lower_bound = 18, .upper_bound = 40, .length = 18, .bars_forward = 2, .predictor_mode = .tradestation }, .sig_fn = &testdata.expectedLB18_UB40_L18_BF2_V1_SIGNAL, .pred_fn = &testdata.expectedLB18_UB40_L18_BF2_V1_PRED },
        .{ .params = .{ .lower_bound = 18, .upper_bound = 40, .length = 18, .bars_forward = 3, .predictor_mode = .article }, .sig_fn = &testdata.expectedLB18_UB40_L18_BF3_V0_SIGNAL, .pred_fn = &testdata.expectedLB18_UB40_L18_BF3_V0_PRED },
        .{ .params = .{ .lower_bound = 18, .upper_bound = 40, .length = 18, .bars_forward = 3, .predictor_mode = .tradestation }, .sig_fn = &testdata.expectedLB18_UB40_L18_BF3_V1_SIGNAL, .pred_fn = &testdata.expectedLB18_UB40_L18_BF3_V1_PRED },
        .{ .params = .{ .lower_bound = 18, .upper_bound = 40, .length = 18, .bars_forward = 5, .predictor_mode = .article }, .sig_fn = &testdata.expectedLB18_UB40_L18_BF5_V0_SIGNAL, .pred_fn = &testdata.expectedLB18_UB40_L18_BF5_V0_PRED },
        .{ .params = .{ .lower_bound = 18, .upper_bound = 40, .length = 18, .bars_forward = 5, .predictor_mode = .tradestation }, .sig_fn = &testdata.expectedLB18_UB40_L18_BF5_V1_SIGNAL, .pred_fn = &testdata.expectedLB18_UB40_L18_BF5_V1_PRED },
        .{ .params = .{ .lower_bound = 18, .upper_bound = 40, .length = 40, .bars_forward = 1, .predictor_mode = .article }, .sig_fn = &testdata.expectedLB18_UB40_L40_BF1_V0_SIGNAL, .pred_fn = &testdata.expectedLB18_UB40_L40_BF1_V0_PRED },
        .{ .params = .{ .lower_bound = 18, .upper_bound = 40, .length = 40, .bars_forward = 1, .predictor_mode = .tradestation }, .sig_fn = &testdata.expectedLB18_UB40_L40_BF1_V1_SIGNAL, .pred_fn = &testdata.expectedLB18_UB40_L40_BF1_V1_PRED },
        .{ .params = .{ .lower_bound = 18, .upper_bound = 40, .length = 40, .bars_forward = 2, .predictor_mode = .article }, .sig_fn = &testdata.expectedLB18_UB40_L40_BF2_V0_SIGNAL, .pred_fn = &testdata.expectedLB18_UB40_L40_BF2_V0_PRED },
        .{ .params = .{ .lower_bound = 18, .upper_bound = 40, .length = 40, .bars_forward = 2, .predictor_mode = .tradestation }, .sig_fn = &testdata.expectedLB18_UB40_L40_BF2_V1_SIGNAL, .pred_fn = &testdata.expectedLB18_UB40_L40_BF2_V1_PRED },
        .{ .params = .{ .lower_bound = 18, .upper_bound = 40, .length = 40, .bars_forward = 3, .predictor_mode = .article }, .sig_fn = &testdata.expectedLB18_UB40_L40_BF3_V0_SIGNAL, .pred_fn = &testdata.expectedLB18_UB40_L40_BF3_V0_PRED },
        .{ .params = .{ .lower_bound = 18, .upper_bound = 40, .length = 40, .bars_forward = 3, .predictor_mode = .tradestation }, .sig_fn = &testdata.expectedLB18_UB40_L40_BF3_V1_SIGNAL, .pred_fn = &testdata.expectedLB18_UB40_L40_BF3_V1_PRED },
        .{ .params = .{ .lower_bound = 18, .upper_bound = 40, .length = 40, .bars_forward = 5, .predictor_mode = .article }, .sig_fn = &testdata.expectedLB18_UB40_L40_BF5_V0_SIGNAL, .pred_fn = &testdata.expectedLB18_UB40_L40_BF5_V0_PRED },
        .{ .params = .{ .lower_bound = 18, .upper_bound = 40, .length = 40, .bars_forward = 5, .predictor_mode = .tradestation }, .sig_fn = &testdata.expectedLB18_UB40_L40_BF5_V1_SIGNAL, .pred_fn = &testdata.expectedLB18_UB40_L40_BF5_V1_PRED },
        .{ .params = .{ .lower_bound = 10, .upper_bound = 40, .length = 54, .bars_forward = 1, .predictor_mode = .article }, .sig_fn = &testdata.expectedLB10_UB40_L54_BF1_V0_SIGNAL, .pred_fn = &testdata.expectedLB10_UB40_L54_BF1_V0_PRED },
        .{ .params = .{ .lower_bound = 10, .upper_bound = 40, .length = 54, .bars_forward = 1, .predictor_mode = .tradestation }, .sig_fn = &testdata.expectedLB10_UB40_L54_BF1_V1_SIGNAL, .pred_fn = &testdata.expectedLB10_UB40_L54_BF1_V1_PRED },
        .{ .params = .{ .lower_bound = 10, .upper_bound = 40, .length = 54, .bars_forward = 2, .predictor_mode = .article }, .sig_fn = &testdata.expectedLB10_UB40_L54_BF2_V0_SIGNAL, .pred_fn = &testdata.expectedLB10_UB40_L54_BF2_V0_PRED },
        .{ .params = .{ .lower_bound = 10, .upper_bound = 40, .length = 54, .bars_forward = 2, .predictor_mode = .tradestation }, .sig_fn = &testdata.expectedLB10_UB40_L54_BF2_V1_SIGNAL, .pred_fn = &testdata.expectedLB10_UB40_L54_BF2_V1_PRED },
        .{ .params = .{ .lower_bound = 10, .upper_bound = 40, .length = 54, .bars_forward = 3, .predictor_mode = .article }, .sig_fn = &testdata.expectedLB10_UB40_L54_BF3_V0_SIGNAL, .pred_fn = &testdata.expectedLB10_UB40_L54_BF3_V0_PRED },
        .{ .params = .{ .lower_bound = 10, .upper_bound = 40, .length = 54, .bars_forward = 3, .predictor_mode = .tradestation }, .sig_fn = &testdata.expectedLB10_UB40_L54_BF3_V1_SIGNAL, .pred_fn = &testdata.expectedLB10_UB40_L54_BF3_V1_PRED },
        .{ .params = .{ .lower_bound = 10, .upper_bound = 40, .length = 54, .bars_forward = 5, .predictor_mode = .article }, .sig_fn = &testdata.expectedLB10_UB40_L54_BF5_V0_SIGNAL, .pred_fn = &testdata.expectedLB10_UB40_L54_BF5_V0_PRED },
        .{ .params = .{ .lower_bound = 10, .upper_bound = 40, .length = 54, .bars_forward = 5, .predictor_mode = .tradestation }, .sig_fn = &testdata.expectedLB10_UB40_L54_BF5_V1_SIGNAL, .pred_fn = &testdata.expectedLB10_UB40_L54_BF5_V1_PRED },
        .{ .params = .{ .lower_bound = 12, .upper_bound = 24, .length = 24, .bars_forward = 1, .predictor_mode = .article }, .sig_fn = &testdata.expectedLB12_UB24_L24_BF1_V0_SIGNAL, .pred_fn = &testdata.expectedLB12_UB24_L24_BF1_V0_PRED },
        .{ .params = .{ .lower_bound = 12, .upper_bound = 24, .length = 24, .bars_forward = 1, .predictor_mode = .tradestation }, .sig_fn = &testdata.expectedLB12_UB24_L24_BF1_V1_SIGNAL, .pred_fn = &testdata.expectedLB12_UB24_L24_BF1_V1_PRED },
        .{ .params = .{ .lower_bound = 12, .upper_bound = 24, .length = 24, .bars_forward = 2, .predictor_mode = .article }, .sig_fn = &testdata.expectedLB12_UB24_L24_BF2_V0_SIGNAL, .pred_fn = &testdata.expectedLB12_UB24_L24_BF2_V0_PRED },
        .{ .params = .{ .lower_bound = 12, .upper_bound = 24, .length = 24, .bars_forward = 2, .predictor_mode = .tradestation }, .sig_fn = &testdata.expectedLB12_UB24_L24_BF2_V1_SIGNAL, .pred_fn = &testdata.expectedLB12_UB24_L24_BF2_V1_PRED },
        .{ .params = .{ .lower_bound = 12, .upper_bound = 24, .length = 24, .bars_forward = 3, .predictor_mode = .article }, .sig_fn = &testdata.expectedLB12_UB24_L24_BF3_V0_SIGNAL, .pred_fn = &testdata.expectedLB12_UB24_L24_BF3_V0_PRED },
        .{ .params = .{ .lower_bound = 12, .upper_bound = 24, .length = 24, .bars_forward = 3, .predictor_mode = .tradestation }, .sig_fn = &testdata.expectedLB12_UB24_L24_BF3_V1_SIGNAL, .pred_fn = &testdata.expectedLB12_UB24_L24_BF3_V1_PRED },
        .{ .params = .{ .lower_bound = 12, .upper_bound = 24, .length = 24, .bars_forward = 5, .predictor_mode = .article }, .sig_fn = &testdata.expectedLB12_UB24_L24_BF5_V0_SIGNAL, .pred_fn = &testdata.expectedLB12_UB24_L24_BF5_V0_PRED },
        .{ .params = .{ .lower_bound = 12, .upper_bound = 24, .length = 24, .bars_forward = 5, .predictor_mode = .tradestation }, .sig_fn = &testdata.expectedLB12_UB24_L24_BF5_V1_SIGNAL, .pred_fn = &testdata.expectedLB12_UB24_L24_BF5_V1_PRED },
    };

    try testing.expectEqual(@as(usize, 32), cases.len);
    for (cases) |tc| {
        const expected_sig = tc.sig_fn();
        const expected_pred = tc.pred_fn();
        try verifyReferenceCase(tc.params, &input_close, &expected_sig, &expected_pred);
    }
}

test "GriffithsPredictor mnemonics, metadata, and entity routing" {
    var mn_storage: [mnemonic_buffer_size]u8 = undefined;
    var pred_storage: [mnemonic_buffer_size]u8 = undefined;

    try testing.expectEqualStrings("gp(18, 40, 18, 2)", try mnemonic(&mn_storage, defaultParams()));
    try testing.expectEqualStrings("gp-pred(18, 40, 18, 2)", try predictionMnemonic(&pred_storage, defaultParams()));

    try testing.expectEqualStrings(
        "gp(18, 40, 18, 2)",
        try mnemonic(&mn_storage, .{
            .bar_component = bar_component.default_bar_component,
            .quote_component = quote_component.default_quote_component,
            .trade_component = trade_component.default_trade_component,
        }),
    );
    try testing.expectEqualStrings(
        "gp(18, 40, 18, 2, tradestation)",
        try mnemonic(&mn_storage, .{ .predictor_mode = .tradestation }),
    );
    try testing.expectEqualStrings(
        "gp(12, 24, 24, 3, hl/2)",
        try mnemonic(&mn_storage, .{ .lower_bound = 12, .upper_bound = 24, .length = 24, .bars_forward = 3, .bar_component = .median }),
    );
    try testing.expectEqualStrings(
        "gp(12, 24, 24, 3, b)",
        try mnemonic(&mn_storage, .{ .lower_bound = 12, .upper_bound = 24, .length = 24, .bars_forward = 3, .quote_component = .bid }),
    );
    try testing.expectEqualStrings(
        "gp(12, 24, 24, 3, v)",
        try mnemonic(&mn_storage, .{ .lower_bound = 12, .upper_bound = 24, .length = 24, .bars_forward = 3, .trade_component = .volume }),
    );
    try testing.expectEqualStrings(
        "gp(12, 24, 24, 3, hlc/3, a)",
        try mnemonic(&mn_storage, .{
            .lower_bound = 12,
            .upper_bound = 24,
            .length = 24,
            .bars_forward = 3,
            .bar_component = .typical,
            .quote_component = .ask,
        }),
    );
    try testing.expectEqualStrings(
        "gp(12, 24, 24, 3, tradestation, hlcc/4, (bas+abs)/(bs+as), v)",
        try mnemonic(&mn_storage, .{
            .lower_bound = 12,
            .upper_bound = 24,
            .length = 24,
            .bars_forward = 3,
            .predictor_mode = .tradestation,
            .bar_component = .weighted,
            .quote_component = .weighted_mid,
            .trade_component = .volume,
        }),
    );

    var default_ind = try GriffithsPredictor.initDefault();
    var md: Metadata = undefined;
    default_ind.indicator().metadata(&md);
    try testing.expectEqual(Identifier.griffiths_predictor, md.identifier);
    try testing.expectEqualStrings("gp(18, 40, 18, 2)", md.mnemonic);
    try testing.expectEqual(@as(usize, 2), md.outputs_len);
    try testing.expectEqual(shape_mod.Shape.scalar, md.outputs_buf[0].shape);
    try testing.expectEqualStrings("gp(18, 40, 18, 2)", md.outputs_buf[0].mnemonic);
    try testing.expectEqual(shape_mod.Shape.scalar, md.outputs_buf[1].shape);
    try testing.expectEqualStrings("gp-pred(18, 40, 18, 2)", md.outputs_buf[1].mnemonic);

    const desc = descriptor_mod.descriptorOf(.griffiths_predictor).?;
    try testing.expectEqualStrings("John Ehlers", desc.family);
    try testing.expectEqual(@as(usize, 2), desc.outputs.len);

    const input_open = testdata.testOpen();
    const input_high = testdata.testHigh();
    const input_low = testdata.testLow();
    const input_close = testdata.testInput();

    var bar_ind = try GriffithsPredictor.init(.{ .bar_component = .open });
    var direct_open = try GriffithsPredictor.initDefault();
    for (0..40) |bar_index| {
        const bar = Bar{
            .time = @intCast(bar_index + 1),
            .open = input_open[bar_index],
            .high = input_high[bar_index],
            .low = input_low[bar_index],
            .close = input_close[bar_index],
            .volume = 1000.0,
        };
        const out_arr = bar_ind.indicator().updateBar(&bar);
        const direct_out = direct_open.update(input_open[bar_index]);
        try testing.expectEqual(@as(usize, 2), out_arr.len);
        try expectCloseOrNan(out_arr.values[0].scalar.value, direct_out.signal);
        try expectCloseOrNan(out_arr.values[1].scalar.value, direct_out.prediction);
    }
}

test "GriffithsPredictor horizon invariants, NaN, overflow, reset, and validation" {
    const input_close = testdata.testInput();

    var one_article = try GriffithsPredictor.init(.{ .bars_forward = 1, .predictor_mode = .article });
    var one_ts = try GriffithsPredictor.init(.{ .bars_forward = 1, .predictor_mode = .tradestation });
    var five_article = try GriffithsPredictor.init(.{ .bars_forward = 5, .predictor_mode = .article });
    var five_ts = try GriffithsPredictor.init(.{ .bars_forward = 5, .predictor_mode = .tradestation });

    var diverged = false;
    for (input_close) |sample| {
        const out_one_a = one_article.update(sample);
        const out_one_t = one_ts.update(sample);
        try expectCloseOrNan(out_one_a.prediction, out_one_t.prediction);

        const out_five_a = five_article.update(sample);
        const out_five_t = five_ts.update(sample);
        const st_one_a = one_article.state();
        const st_one_t = one_ts.state();
        const st_five_a = five_article.state();
        const st_five_t = five_ts.state();
        try testing.expect(statesEqual(&st_one_a, &st_one_t));
        try testing.expect(statesEqual(&st_one_a, &st_five_a));
        try testing.expect(statesEqual(&st_five_a, &st_five_t));
        if (five_article.isPrimed() and @abs(out_five_a.prediction - out_five_t.prediction) > 1e-8) {
            diverged = true;
        }
    }
    try testing.expect(diverged);

    var subject = try GriffithsPredictor.initDefault();
    var clean = try GriffithsPredictor.initDefault();
    for (input_close[0..50], 0..) |sample, bar_index| {
        if (bar_index == 0 or bar_index == 17 or bar_index == 25) {
            const before = subject.state();
            const nan_out = subject.update(math.nan(f64));
            try testing.expect(math.isNan(nan_out.signal));
            try testing.expect(math.isNan(nan_out.prediction));
            const after = subject.state();
            try testing.expect(statesEqual(&before, &after));
        }
        const sub_out = subject.update(sample);
        const clean_out = clean.update(sample);
        try expectCloseOrNan(sub_out.signal, clean_out.signal);
        try expectCloseOrNan(sub_out.prediction, clean_out.prediction);
    }

    const before_inf = subject.state();
    try testing.expectError(error.InvalidSample, subject.tryUpdate(math.inf(f64)));
    const after_inf = subject.state();
    try testing.expect(statesEqual(&before_inf, &after_inf));

    var overflow_ind = try GriffithsPredictor.initDefault();
    _ = overflow_ind.update(0.0);
    _ = overflow_ind.update(0.0);
    _ = overflow_ind.update(-1e308);
    const before_overflow = overflow_ind.state();
    try testing.expectError(error.NumericOverflow, overflow_ind.tryUpdate(1e308));
    const after_overflow = overflow_ind.state();
    try testing.expect(statesEqual(&before_overflow, &after_overflow));

    subject.reset();
    var fresh = try GriffithsPredictor.initDefault();
    const st_subject = subject.state();
    const st_fresh = fresh.state();
    try testing.expect(statesEqual(&st_subject, &st_fresh));
    for (input_close[0..30]) |sample| {
        try expectCloseOrNan(subject.update(sample).prediction, fresh.update(sample).prediction);
    }

    try testing.expectError(error.InvalidLowerBound, GriffithsPredictor.init(.{ .lower_bound = 2 }));
    try testing.expectError(error.InvalidBoundOrder, GriffithsPredictor.init(.{ .lower_bound = 40, .upper_bound = 40 }));
    try testing.expectError(error.InvalidUpperBound, GriffithsPredictor.init(.{ .upper_bound = 201 }));
    try testing.expectError(error.InvalidLength, GriffithsPredictor.init(.{ .length = 1 }));
    try testing.expectError(error.InvalidLength, GriffithsPredictor.init(.{ .length = 201 }));
    try testing.expectError(error.InvalidBarsForward, GriffithsPredictor.init(.{ .bars_forward = 0 }));
    try testing.expectError(error.InvalidBarsForward, GriffithsPredictor.init(.{ .bars_forward = 201 }));
}
