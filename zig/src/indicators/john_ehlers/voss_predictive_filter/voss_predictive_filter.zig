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
const indicator_mod = @import("../../core/indicator.zig");
const metadata_mod = @import("../../core/metadata.zig");
const shape_mod = @import("../../core/outputs/shape.zig");
const pane_mod = @import("../../core/pane.zig");
const role_mod = @import("../../core/role.zig");

const OutputArray = indicator_mod.OutputArray;
const Metadata = metadata_mod.Metadata;

const pi_value: f64 = @as(f64, math.pi);
const deg_to_rad: f64 = pi_value / @as(f64, 180.0);
const warmup_bars_count: usize = 5;
const max_predict_bars: i32 = 1_000_000;
const mnemonic_buffer_size: usize = 96;
const description_buffer_size: usize = 160;

/// Output indices for Ehlers' Voss Predictive Filter (VOSS).
pub const VossPredictiveFilterOutput = enum(u8) {
    voss = 1,
    bandpass = 2,
};

pub const Output = VossPredictiveFilterOutput;

/// Parameters to create a `VossPredictiveFilter` instance.
///
/// Defaults correspond to Ehlers' August 2019 TASC EasyLanguage listing
/// (`period = 20, predict = 3, bandwidth = 0.25`).
pub const VossPredictiveFilterParams = struct {
    period: i32 = 20,
    predict: i32 = 3,
    bandwidth: f64 = 0.25,
    bar_component: ?bar_component.BarComponent = null,
    quote_component: ?quote_component.QuoteComponent = null,
    trade_component: ?trade_component.TradeComponent = null,
};

pub const Params = VossPredictiveFilterParams;

pub fn defaultParams() VossPredictiveFilterParams {
    return .{};
}

pub const Error = error{
    InvalidPeriod,
    InvalidPredict,
    InvalidBandwidth,
    InvalidCoefficients,
    InvalidSample,
    NumericOverflow,
    MnemonicTooLong,
    OutOfMemory,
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
    params: VossPredictiveFilterParams,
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

    return std.fmt.bufPrint(destination, "{s}({d}, {d}, {s}{s})", .{
        prefix,
        params.period,
        params.predict,
        bandwidth_text,
        comp_suffix,
    }) catch return error.MnemonicTooLong;
}

/// Builds the primary Voss predictor mnemonic into `destination`.
pub fn mnemonic(destination: []u8, params: VossPredictiveFilterParams) Error![]const u8 {
    return formatMnemonicInternal(destination, "voss", params);
}

/// Builds the companion bandpass filter mnemonic into `destination`.
pub fn bandpassMnemonic(destination: []u8, params: VossPredictiveFilterParams) Error![]const u8 {
    return formatMnemonicInternal(destination, "voss-bpf", params);
}

/// Two scalar outputs produced by `VossPredictiveFilter.update`.
pub const VossPredictiveFilterResult = struct {
    voss: f64,
    bandpass: f64,
};

/// Immutable snapshot of committed internal `VossPredictiveFilter` state.
pub const VossPredictiveFilterState = struct {
    accepted_samples: usize,
    voss: f64,
    bandpass: f64,
};

/// Resolved numeric parameters for `VossPredictiveFilter`.
pub const ResolvedParams = struct {
    period: usize,
    predict: usize,
    bandwidth: f64,
};

fn unavailableOutput() VossPredictiveFilterResult {
    return .{
        .voss = math.nan(f64),
        .bandpass = math.nan(f64),
    };
}

/// Ehlers' August 2019 Voss Predictive Filter (VOSS) indicator.
pub const VossPredictiveFilter = struct {
    allocator: std.mem.Allocator,
    resolved: ResolvedParams,
    order_count: usize,
    f1: f64,
    g1: f64,
    s1: f64,
    gain: f64,
    feedback_weights: []f64,
    voss_ring: []f64,
    voss_head: usize = 0,
    sample_count: usize = 0,
    price_lag_one: f64 = 0.0,
    price_lag_two: f64 = 0.0,
    filter_lag_one: f64 = 0.0,
    filter_lag_two: f64 = 0.0,
    last_output: VossPredictiveFilterResult,
    bar_func: bar_component.BarFunc,
    quote_func: quote_component.QuoteFunc,
    trade_func: trade_component.TradeFunc,
    mnemonic_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_len: usize = 0,
    description_storage: [description_buffer_size]u8 = undefined,
    description_len: usize = 0,
    mnemonic_bandpass_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_bandpass_len: usize = 0,
    description_bandpass_storage: [description_buffer_size]u8 = undefined,
    description_bandpass_len: usize = 0,

    /// Constructs a validated `VossPredictiveFilter` instance using `allocator`.
    pub fn init(
        allocator: std.mem.Allocator,
        params: VossPredictiveFilterParams,
    ) Error!VossPredictiveFilter {
        if (params.period < 3) {
            return error.InvalidPeriod;
        }
        if (params.predict < 0 or params.predict > max_predict_bars) {
            return error.InvalidPredict;
        }

        const period_usize: usize = @intCast(params.period);
        const predict_usize: usize = @intCast(params.predict);
        const period_float: f64 = @floatFromInt(period_usize);
        const quarter_period: f64 = period_float / 4.0;
        if (!math.isFinite(params.bandwidth) or !(params.bandwidth > 0.0 and params.bandwidth < quarter_period)) {
            return error.InvalidBandwidth;
        }

        const f1 = @cos((360.0 / period_float) * deg_to_rad);
        const g1 = @cos(((params.bandwidth * 360.0) / period_float) * deg_to_rad);
        if (!(g1 > 0.0 and g1 < 1.0)) {
            return error.InvalidCoefficients;
        }
        const radicand = 1.0 / (g1 * g1) - 1.0;
        if (!math.isFinite(radicand) or radicand < 0.0) {
            return error.InvalidCoefficients;
        }
        const s1 = 1.0 / g1 - @sqrt(radicand);
        if (!(s1 > 0.0 and s1 < 1.0) or !(f1 > -1.0 and f1 < 1.0)) {
            return error.InvalidCoefficients;
        }

        var mnemonic_storage: [mnemonic_buffer_size]u8 = undefined;
        const primary_mnemonic = try mnemonic(&mnemonic_storage, params);
        var description_storage: [description_buffer_size]u8 = undefined;
        const primary_description = std.fmt.bufPrint(
            &description_storage,
            "Voss predictive filter {s}",
            .{primary_mnemonic},
        ) catch return error.MnemonicTooLong;

        var mnemonic_bandpass_storage: [mnemonic_buffer_size]u8 = undefined;
        const companion_mnemonic = try bandpassMnemonic(&mnemonic_bandpass_storage, params);
        var description_bandpass_storage: [description_buffer_size]u8 = undefined;
        const companion_description = std.fmt.bufPrint(
            &description_bandpass_storage,
            "Voss predictive filter bandpass {s}",
            .{companion_mnemonic},
        ) catch return error.MnemonicTooLong;

        const order_count: usize = 3 * predict_usize;
        const order_float: f64 = @floatFromInt(order_count);

        const feedback_weights = allocator.alloc(f64, order_count) catch return error.OutOfMemory;
        errdefer allocator.free(feedback_weights);

        const voss_ring = allocator.alloc(f64, order_count) catch return error.OutOfMemory;
        errdefer allocator.free(voss_ring);

        if (order_count > 0) {
            @memset(voss_ring, 0.0);
            for (0..order_count) |count| {
                const count_float: f64 = @floatFromInt(count);
                feedback_weights[count] = (count_float + 1.0) / order_float;
            }
        }
        const gain = (3.0 + order_float) / 2.0;

        const bar_comp = params.bar_component orelse bar_component.default_bar_component;
        const quote_comp = params.quote_component orelse quote_component.default_quote_component;
        const trade_comp = params.trade_component orelse trade_component.default_trade_component;

        return .{
            .allocator = allocator,
            .resolved = .{
                .period = period_usize,
                .predict = predict_usize,
                .bandwidth = params.bandwidth,
            },
            .order_count = order_count,
            .f1 = f1,
            .g1 = g1,
            .s1 = s1,
            .gain = gain,
            .feedback_weights = feedback_weights,
            .voss_ring = voss_ring,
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

    /// Constructs a `VossPredictiveFilter` instance with August 2019 TASC defaults.
    pub fn initDefault(allocator: std.mem.Allocator) Error!VossPredictiveFilter {
        return init(allocator, defaultParams());
    }

    /// Frees heap memory owned by this indicator.
    pub fn deinit(self: *VossPredictiveFilter) void {
        self.allocator.free(self.feedback_weights);
        self.allocator.free(self.voss_ring);
    }

    /// No-op hook for `factory.heapAlloc` compatibility; metadata slices are computed on demand.
    pub fn fixSlices(self: *VossPredictiveFilter) void {
        _ = self;
    }

    /// Clears price/filter lags, predictor ring history, and five-bar priming state.
    pub fn reset(self: *VossPredictiveFilter) void {
        if (self.order_count > 0) {
            @memset(self.voss_ring, 0.0);
        }
        self.voss_head = 0;
        self.sample_count = 0;
        self.price_lag_one = 0.0;
        self.price_lag_two = 0.0;
        self.filter_lag_one = 0.0;
        self.filter_lag_two = 0.0;
        self.last_output = unavailableOutput();
    }

    pub fn mnemonicText(self: *const VossPredictiveFilter) []const u8 {
        return self.mnemonic_storage[0..self.mnemonic_len];
    }

    fn descriptionText(self: *const VossPredictiveFilter) []const u8 {
        return self.description_storage[0..self.description_len];
    }

    pub fn bandpassMnemonicText(self: *const VossPredictiveFilter) []const u8 {
        return self.mnemonic_bandpass_storage[0..self.mnemonic_bandpass_len];
    }

    fn bandpassDescriptionText(self: *const VossPredictiveFilter) []const u8 {
        return self.description_bandpass_storage[0..self.description_bandpass_len];
    }

    pub fn parameters(self: *const VossPredictiveFilter) ResolvedParams {
        return self.resolved;
    }

    pub fn period(self: *const VossPredictiveFilter) usize {
        return self.resolved.period;
    }

    pub fn predict(self: *const VossPredictiveFilter) usize {
        return self.resolved.predict;
    }

    pub fn bandwidth(self: *const VossPredictiveFilter) f64 {
        return self.resolved.bandwidth;
    }

    pub fn order(self: *const VossPredictiveFilter) usize {
        return self.order_count;
    }

    pub fn warmupBars(self: *const VossPredictiveFilter) usize {
        _ = self;
        return warmup_bars_count;
    }

    pub fn samplesSeen(self: *const VossPredictiveFilter) usize {
        return self.sample_count;
    }

    pub fn voss(self: *const VossPredictiveFilter) f64 {
        return self.last_output.voss;
    }

    pub fn bandpass(self: *const VossPredictiveFilter) f64 {
        return self.last_output.bandpass;
    }

    pub fn output(self: *const VossPredictiveFilter) VossPredictiveFilterResult {
        return self.last_output;
    }

    pub fn state(self: *const VossPredictiveFilter) VossPredictiveFilterState {
        return .{
            .accepted_samples = self.sample_count,
            .voss = self.last_output.voss,
            .bandpass = self.last_output.bandpass,
        };
    }

    pub fn tryUpdate(self: *VossPredictiveFilter, sample: f64) Error!VossPredictiveFilterResult {
        if (math.isInf(sample)) {
            return error.InvalidSample;
        }
        if (math.isNan(sample)) {
            return unavailableOutput();
        }

        const current_bar = self.sample_count + 1;
        var bandpass_value: f64 = 0.0;
        if (current_bar > warmup_bars_count) {
            const difference = sample - self.price_lag_two;
            bandpass_value =
                0.5 * (1.0 - self.s1) * difference +
                self.f1 * (1.0 + self.s1) * self.filter_lag_one -
                self.s1 * self.filter_lag_two;
            if (!math.isFinite(difference) or !math.isFinite(bandpass_value)) {
                return error.NumericOverflow;
            }
        }

        var sum_c: f64 = 0.0;
        const order_count = self.order_count;
        if (order_count > 0) {
            const head = self.voss_head;
            for (0..order_count) |count| {
                sum_c += self.feedback_weights[count] * self.voss_ring[(head + count) % order_count];
            }
        }

        const voss_value = self.gain * bandpass_value - sum_c;
        if (!math.isFinite(sum_c) or !math.isFinite(voss_value)) {
            return error.NumericOverflow;
        }

        self.price_lag_two = self.price_lag_one;
        self.price_lag_one = sample;
        self.filter_lag_two = self.filter_lag_one;
        self.filter_lag_one = bandpass_value;
        if (order_count > 0) {
            self.voss_ring[self.voss_head] = voss_value;
            self.voss_head = (self.voss_head + 1) % order_count;
        }
        self.sample_count = current_bar;

        self.last_output = if (current_bar > warmup_bars_count)
            .{
                .voss = voss_value,
                .bandpass = bandpass_value,
            }
        else
            unavailableOutput();
        return self.last_output;
    }

    pub fn update(self: *VossPredictiveFilter, sample: f64) VossPredictiveFilterResult {
        return self.tryUpdate(sample) catch @panic("VossPredictiveFilter.update failed");
    }

    pub const updateSample = update;

    fn wrapEntity(time: i64, out_value: VossPredictiveFilterResult) OutputArray {
        var outputs = OutputArray{};
        outputs.append(.{ .scalar = .{ .time = time, .value = out_value.voss } });
        outputs.append(.{ .scalar = .{ .time = time, .value = out_value.bandpass } });
        return outputs;
    }

    pub fn updateScalar(self: *VossPredictiveFilter, sample: *const Scalar) OutputArray {
        return wrapEntity(sample.time, self.update(sample.value));
    }

    pub fn updateBar(self: *VossPredictiveFilter, sample: *const Bar) OutputArray {
        return wrapEntity(sample.time, self.update(self.bar_func(sample.*)));
    }

    pub fn updateQuote(self: *VossPredictiveFilter, sample: *const Quote) OutputArray {
        return wrapEntity(sample.time, self.update(self.quote_func(sample.*)));
    }

    pub fn updateTrade(self: *VossPredictiveFilter, sample: *const Trade) OutputArray {
        return wrapEntity(sample.time, self.update(self.trade_func(sample.*)));
    }

    pub fn isPrimed(self: *const VossPredictiveFilter) bool {
        return self.sample_count > warmup_bars_count;
    }

    pub fn getMetadata(self: *const VossPredictiveFilter, out: *Metadata) void {
        const primary_mnemonic = self.mnemonicText();
        const primary_description = self.descriptionText();
        const texts = [_]build_metadata_mod.OutputText{
            .{ .mnemonic = primary_mnemonic, .description = primary_description },
            .{ .mnemonic = self.bandpassMnemonicText(), .description = self.bandpassDescriptionText() },
        };
        build_metadata_mod.buildMetadata(
            out,
            .voss_predictive_filter,
            primary_mnemonic,
            primary_description,
            &texts,
        );
    }

    pub fn indicator(self: *VossPredictiveFilter) indicator_mod.Indicator {
        return .{
            .ptr = @ptrCast(self),
            .vtable = &vtable,
        };
    }

    const vtable = indicator_mod.Indicator.GenVTable(VossPredictiveFilter);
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
    allocator: std.mem.Allocator,
    period_arg: i32,
    predict_arg: i32,
    bandwidth_arg: f64,
    expected_voss: [252]f64,
    expected_bandpass: [252]f64,
) !void {
    const input_close = testdata.testInput();
    var instance = try VossPredictiveFilter.init(allocator, .{
        .period = period_arg,
        .predict = predict_arg,
        .bandwidth = bandwidth_arg,
    });
    defer instance.deinit();

    const predict_usize: usize = @intCast(predict_arg);
    try std.testing.expectEqual(@as(usize, 5), instance.warmupBars());
    try std.testing.expectEqual(3 * predict_usize, instance.order());

    for (input_close, 0..) |close_price, bar_index| {
        const computed = instance.update(close_price);
        try std.testing.expectEqual(bar_index >= 5, instance.isPrimed());
        try assertCloseOrNan(computed.voss, expected_voss[bar_index]);
        try assertCloseOrNan(computed.bandpass, expected_bandpass[bar_index]);
        try assertCloseOrNan(instance.voss(), expected_voss[bar_index]);
        try assertCloseOrNan(instance.bandpass(), expected_bandpass[bar_index]);
    }
}

test "voss predictive filter matches all 20 reference cases" {
    const allocator = std.testing.allocator;
    try verifyReferenceCase(allocator, 20, 3, 0.25, testdata.expectedP20_PR3_B0_25_VOSS(), testdata.expectedP20_PR3_B0_25_BPF());
    try verifyReferenceCase(allocator, 20, 1, 0.25, testdata.expectedP20_PR1_B0_25_VOSS(), testdata.expectedP20_PR1_B0_25_BPF());
    try verifyReferenceCase(allocator, 20, 2, 0.25, testdata.expectedP20_PR2_B0_25_VOSS(), testdata.expectedP20_PR2_B0_25_BPF());
    try verifyReferenceCase(allocator, 10, 1, 0.25, testdata.expectedP10_PR1_B0_25_VOSS(), testdata.expectedP10_PR1_B0_25_BPF());
    try verifyReferenceCase(allocator, 10, 3, 0.25, testdata.expectedP10_PR3_B0_25_VOSS(), testdata.expectedP10_PR3_B0_25_BPF());
    try verifyReferenceCase(allocator, 14, 1, 0.25, testdata.expectedP14_PR1_B0_25_VOSS(), testdata.expectedP14_PR1_B0_25_BPF());
    try verifyReferenceCase(allocator, 14, 3, 0.25, testdata.expectedP14_PR3_B0_25_VOSS(), testdata.expectedP14_PR3_B0_25_BPF());
    try verifyReferenceCase(allocator, 30, 1, 0.25, testdata.expectedP30_PR1_B0_25_VOSS(), testdata.expectedP30_PR1_B0_25_BPF());
    try verifyReferenceCase(allocator, 30, 3, 0.25, testdata.expectedP30_PR3_B0_25_VOSS(), testdata.expectedP30_PR3_B0_25_BPF());
    try verifyReferenceCase(allocator, 48, 1, 0.25, testdata.expectedP48_PR1_B0_25_VOSS(), testdata.expectedP48_PR1_B0_25_BPF());
    try verifyReferenceCase(allocator, 48, 3, 0.25, testdata.expectedP48_PR3_B0_25_VOSS(), testdata.expectedP48_PR3_B0_25_BPF());
    try verifyReferenceCase(allocator, 3, 1, 0.25, testdata.expectedP3_PR1_B0_25_VOSS(), testdata.expectedP3_PR1_B0_25_BPF());
    try verifyReferenceCase(allocator, 20, 3, 0.1, testdata.expectedP20_PR3_B0_1_VOSS(), testdata.expectedP20_PR3_B0_1_BPF());
    try verifyReferenceCase(allocator, 20, 3, 0.5, testdata.expectedP20_PR3_B0_5_VOSS(), testdata.expectedP20_PR3_B0_5_BPF());
    try verifyReferenceCase(allocator, 20, 3, 0.7, testdata.expectedP20_PR3_B0_7_VOSS(), testdata.expectedP20_PR3_B0_7_BPF());
    try verifyReferenceCase(allocator, 20, 0, 0.25, testdata.expectedP20_PR0_B0_25_VOSS(), testdata.expectedP20_PR0_B0_25_BPF());
    try verifyReferenceCase(allocator, 20, 4, 0.25, testdata.expectedP20_PR4_B0_25_VOSS(), testdata.expectedP20_PR4_B0_25_BPF());
    try verifyReferenceCase(allocator, 20, 8, 0.25, testdata.expectedP20_PR8_B0_25_VOSS(), testdata.expectedP20_PR8_B0_25_BPF());
    try verifyReferenceCase(allocator, 126, 3, 0.25, testdata.expectedP126_PR3_B0_25_VOSS(), testdata.expectedP126_PR3_B0_25_BPF());
    try verifyReferenceCase(allocator, 252, 3, 0.25, testdata.expectedP252_PR3_B0_25_VOSS(), testdata.expectedP252_PR3_B0_25_BPF());
}

test "voss predictive filter mnemonics metadata and descriptor" {
    const allocator = std.testing.allocator;
    var text_buffer: [96]u8 = undefined;

    try std.testing.expectEqualStrings("0", try formatNumber(&text_buffer, -0.0));
    try std.testing.expectEqualStrings("voss(20, 3, 0.25)", try mnemonic(&text_buffer, defaultParams()));
    try std.testing.expectEqualStrings("voss-bpf(20, 3, 0.25)", try bandpassMnemonic(&text_buffer, defaultParams()));
    try std.testing.expectEqualStrings(
        "voss(20, 3, 0.25, hl/2)",
        try mnemonic(&text_buffer, .{ .period = 20, .predict = 3, .bandwidth = 0.25, .bar_component = .median }),
    );
    try std.testing.expectEqualStrings(
        "voss(20, 3, 0.25, b)",
        try mnemonic(&text_buffer, .{ .period = 20, .predict = 3, .bandwidth = 0.25, .quote_component = .bid }),
    );
    try std.testing.expectEqualStrings(
        "voss(20, 3, 0.25, v)",
        try mnemonic(&text_buffer, .{ .period = 20, .predict = 3, .bandwidth = 0.25, .trade_component = .volume }),
    );
    try std.testing.expectEqualStrings(
        "voss(20, 3, 0.25, hl/2, b)",
        try mnemonic(&text_buffer, .{ .period = 20, .predict = 3, .bandwidth = 0.25, .bar_component = .median, .quote_component = .bid }),
    );
    try std.testing.expectEqualStrings(
        "voss(20, 3, 0.25, hl/2, v)",
        try mnemonic(&text_buffer, .{ .period = 20, .predict = 3, .bandwidth = 0.25, .bar_component = .median, .trade_component = .volume }),
    );
    try std.testing.expectEqualStrings(
        "voss(14, 1, 0.5, b, v)",
        try mnemonic(&text_buffer, .{ .period = 14, .predict = 1, .bandwidth = 0.5, .quote_component = .bid, .trade_component = .volume }),
    );
    try std.testing.expectEqualStrings(
        "voss-bpf(14, 1, 0.5, hlc/3, a, v)",
        try bandpassMnemonic(&text_buffer, .{
            .period = 14,
            .predict = 1,
            .bandwidth = 0.5,
            .bar_component = .typical,
            .quote_component = .ask,
            .trade_component = .volume,
        }),
    );

    var instance = try VossPredictiveFilter.initDefault(allocator);
    defer instance.deinit();

    var meta: Metadata = undefined;
    instance.getMetadata(&meta);
    try std.testing.expectEqual(.voss_predictive_filter, meta.identifier);
    try std.testing.expectEqualStrings("voss(20, 3, 0.25)", meta.mnemonic);
    try std.testing.expectEqualStrings("Voss predictive filter voss(20, 3, 0.25)", meta.description);
    try std.testing.expectEqual(@as(usize, 2), meta.outputs_len);
    try std.testing.expectEqual(@as(u8, 1), meta.outputs_buf[0].kind);
    try std.testing.expectEqual(shape_mod.Shape.scalar, meta.outputs_buf[0].shape);
    try std.testing.expectEqualStrings("voss(20, 3, 0.25)", meta.outputs_buf[0].mnemonic);
    try std.testing.expectEqualStrings("Voss predictive filter voss(20, 3, 0.25)", meta.outputs_buf[0].description);
    try std.testing.expectEqual(@as(u8, 2), meta.outputs_buf[1].kind);
    try std.testing.expectEqual(shape_mod.Shape.scalar, meta.outputs_buf[1].shape);
    try std.testing.expectEqualStrings("voss-bpf(20, 3, 0.25)", meta.outputs_buf[1].mnemonic);
    try std.testing.expectEqualStrings("Voss predictive filter bandpass voss-bpf(20, 3, 0.25)", meta.outputs_buf[1].description);

    const desc = descriptor_mod.descriptorOf(.voss_predictive_filter).?;
    try std.testing.expectEqualStrings("John Ehlers", desc.family);
    try std.testing.expectEqual(@as(usize, 2), desc.outputs.len);
    try std.testing.expectEqual(role_mod.Role.oscillator, desc.outputs[0].role);
    try std.testing.expectEqual(pane_mod.Pane.own, desc.outputs[0].pane);
    try std.testing.expectEqual(role_mod.Role.signal, desc.outputs[1].role);
    try std.testing.expectEqual(pane_mod.Pane.own, desc.outputs[1].pane);
}

test "voss predictive filter validation nan reset and entities" {
    const allocator = std.testing.allocator;

    try std.testing.expectError(Error.InvalidPeriod, VossPredictiveFilter.init(allocator, .{ .period = 0 }));
    try std.testing.expectError(Error.InvalidPeriod, VossPredictiveFilter.init(allocator, .{ .period = 2 }));
    try std.testing.expectError(Error.InvalidPeriod, VossPredictiveFilter.init(allocator, .{ .period = -4 }));
    try std.testing.expectError(Error.InvalidPredict, VossPredictiveFilter.init(allocator, .{ .predict = -1 }));
    try std.testing.expectError(Error.InvalidPredict, VossPredictiveFilter.init(allocator, .{ .predict = max_predict_bars + 1 }));
    try std.testing.expectError(Error.InvalidBandwidth, VossPredictiveFilter.init(allocator, .{ .bandwidth = 0.0 }));
    try std.testing.expectError(Error.InvalidBandwidth, VossPredictiveFilter.init(allocator, .{ .bandwidth = -0.25 }));
    try std.testing.expectError(Error.InvalidBandwidth, VossPredictiveFilter.init(allocator, .{ .period = 20, .bandwidth = 5.0 }));
    try std.testing.expectError(Error.InvalidBandwidth, VossPredictiveFilter.init(allocator, .{ .bandwidth = math.nan(f64) }));
    try std.testing.expectError(Error.InvalidBandwidth, VossPredictiveFilter.init(allocator, .{ .bandwidth = math.inf(f64) }));
    try std.testing.expectError(Error.InvalidCoefficients, VossPredictiveFilter.init(allocator, .{ .bandwidth = 1e-20 }));

    const input_close = testdata.testInput();
    const input_open = testdata.testOpen();
    const input_high = testdata.testHigh();
    const input_low = testdata.testLow();
    const expected_default_voss = testdata.expectedP20_PR3_B0_25_VOSS();
    const expected_default_bpf = testdata.expectedP20_PR3_B0_25_BPF();

    var reference = try VossPredictiveFilter.initDefault(allocator);
    defer reference.deinit();
    var candidate = try VossPredictiveFilter.initDefault(allocator);
    defer candidate.deinit();

    for (0..25) |bar_index| {
        _ = reference.update(input_close[bar_index]);
        _ = candidate.update(input_close[bar_index]);
    }

    const before_state = candidate.state();
    const missing = candidate.update(math.nan(f64));
    try std.testing.expect(math.isNan(missing.voss));
    try std.testing.expect(math.isNan(missing.bandpass));
    try std.testing.expectEqual(before_state, candidate.state());

    try std.testing.expectError(Error.InvalidSample, candidate.tryUpdate(math.inf(f64)));
    try std.testing.expectError(Error.InvalidSample, candidate.tryUpdate(-math.inf(f64)));
    try std.testing.expectEqual(before_state, candidate.state());

    for (25..input_close.len) |bar_index| {
        try std.testing.expectEqual(reference.update(input_close[bar_index]), candidate.update(input_close[bar_index]));
    }

    var overflow = try VossPredictiveFilter.initDefault(allocator);
    defer overflow.deinit();
    for (0..5) |_| {
        _ = overflow.update(-1e308);
    }
    try std.testing.expectError(Error.NumericOverflow, overflow.tryUpdate(1e308));
    try std.testing.expectEqual(@as(usize, 5), overflow.samplesSeen());
    try std.testing.expect(!overflow.isPrimed());

    candidate.reset();
    try std.testing.expect(!candidate.isPrimed());
    try std.testing.expectEqual(@as(usize, 0), candidate.samplesSeen());
    for (input_close, 0..) |close_price, bar_index| {
        const replayed = candidate.update(close_price);
        try assertCloseOrNan(replayed.voss, expected_default_voss[bar_index]);
        try assertCloseOrNan(replayed.bandpass, expected_default_bpf[bar_index]);
    }

    var bar_indicator = try VossPredictiveFilter.init(allocator, .{
        .period = 20,
        .predict = 3,
        .bandwidth = 0.25,
        .bar_component = .median,
    });
    defer bar_indicator.deinit();
    var direct_indicator = try VossPredictiveFilter.initDefault(allocator);
    defer direct_indicator.deinit();

    for (0..20) |bar_index| {
        const bar_sample = Bar{
            .time = @intCast(bar_index),
            .open = input_open[bar_index],
            .high = input_high[bar_index],
            .low = input_low[bar_index],
            .close = input_close[bar_index],
            .volume = 1000.0,
        };
        const bar_outputs = bar_indicator.updateBar(&bar_sample);
        const direct_outputs = direct_indicator.update(bar_sample.median());
        try std.testing.expectEqual(@as(usize, 2), bar_outputs.len);
        try assertCloseOrNan(bar_outputs.values[0].scalar.value, direct_outputs.voss);
        try assertCloseOrNan(bar_outputs.values[1].scalar.value, direct_outputs.bandpass);
    }

    var entity_indicator = try VossPredictiveFilter.initDefault(allocator);
    defer entity_indicator.deinit();
    const erased = entity_indicator.indicator();
    const scalar_sample = Scalar{ .time = 1, .value = 100.0 };
    const quote_sample = Quote{ .time = 2, .bid_price = 99.0, .ask_price = 101.0, .bid_size = 10.0, .ask_size = 10.0 };
    const trade_sample = Trade{ .time = 3, .price = 102.0, .volume = 5.0 };
    try std.testing.expectEqual(@as(usize, 2), erased.updateScalar(&scalar_sample).len);
    try std.testing.expectEqual(@as(usize, 2), erased.updateQuote(&quote_sample).len);
    try std.testing.expectEqual(@as(usize, 2), erased.updateTrade(&trade_sample).len);
}
