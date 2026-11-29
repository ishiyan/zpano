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
const band_mod = @import("../../core/outputs/band.zig");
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

const Band = band_mod.Band;
const OutputArray = indicator_mod.OutputArray;
const Identifier = identifier_mod.Identifier;
const Metadata = metadata_mod.Metadata;

pub const passthrough_count: usize = 3;
const min_period: f64 = 1.0;
const mnemonic_buffer_size: usize = 96;
const description_buffer_size: usize = 160;

/// Output indices for Ehlers' Ultimate Channel.
pub const UltimateChannelOutput = enum(u8) {
    center = 1,
    smoothed_true_range = 2,
    upper = 3,
    lower = 4,
    band = 5,
};

/// Parameters to create an `UltimateChannel` instance.
///
/// Defaults correspond to Ehlers' May 2024 Ultimate Channel settings.
pub const UltimateChannelParams = struct {
    length: f64 = 20.0,
    str_length: f64 = 20.0,
    num_strs: f64 = 1.0,
    bar_component: ?bar_component.BarComponent = null,
    quote_component: ?quote_component.QuoteComponent = null,
    trade_component: ?trade_component.TradeComponent = null,
};

pub const Params = UltimateChannelParams;

pub fn defaultParams() UltimateChannelParams {
    return .{};
}

pub const Error = error{
    InvalidLength,
    InvalidStrLength,
    InvalidNumStrs,
    InvalidSample,
    InvalidBarBounds,
    NumericOverflow,
    MnemonicTooLong,
};

fn normalizeZero(number: f64) f64 {
    return if (number == 0.0) 0.0 else number;
}

fn formatMnemonicInternal(
    buffer: []u8,
    prefix: []const u8,
    params: UltimateChannelParams,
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
        normalizeZero(params.length),
        normalizeZero(params.str_length),
        normalizeZero(params.num_strs),
        comp_suffix,
    }) catch return error.MnemonicTooLong;
}

/// Builds the primary center mnemonic into `buffer`.
pub fn mnemonic(buffer: []u8, params: UltimateChannelParams) Error![]const u8 {
    return formatMnemonicInternal(buffer, "ulch", params);
}

/// Builds the smoothed true range mnemonic into `buffer`.
pub fn smoothedTrueRangeMnemonic(buffer: []u8, params: UltimateChannelParams) Error![]const u8 {
    return formatMnemonicInternal(buffer, "ulch-str", params);
}

/// Builds the upper-channel scalar mnemonic into `buffer`.
pub fn upperMnemonic(buffer: []u8, params: UltimateChannelParams) Error![]const u8 {
    return formatMnemonicInternal(buffer, "ulch-upper", params);
}

/// Builds the lower-channel scalar mnemonic into `buffer`.
pub fn lowerMnemonic(buffer: []u8, params: UltimateChannelParams) Error![]const u8 {
    return formatMnemonicInternal(buffer, "ulch-lower", params);
}

/// Builds the composite band mnemonic into `buffer`.
pub fn bandMnemonic(buffer: []u8, params: UltimateChannelParams) Error![]const u8 {
    return formatMnemonicInternal(buffer, "ulch-band", params);
}

/// Four scalar outputs emitted per sample by `UltimateChannel`.
pub const ChannelOutput = struct {
    center: f64,
    smoothed_true_range: f64,
    upper: f64,
    lower: f64,
};

pub const SmootherState = struct {
    accepted_samples: usize,
    price_1: f64,
    price_2: f64,
    output_1: f64,
    output_2: f64,
};

pub const UltimateChannelState = struct {
    accepted_samples: usize,
    previous_close: ?f64,
    center: SmootherState,
    smoothed_true_range: SmootherState,
};

pub const ResolvedParams = struct {
    length: f64,
    str_length: f64,
    num_strs: f64,
};

fn unavailableOutput() ChannelOutput {
    const nan = math.nan(f64);
    return .{
        .center = nan,
        .smoothed_true_range = nan,
        .upper = nan,
        .lower = nan,
    };
}

const SmootherCore = struct {
    c1: f64,
    c2: f64,
    c3: f64,
    count: usize = 0,
    price_1: f64 = 0.0,
    price_2: f64 = 0.0,
    output_1: f64 = 0.0,
    output_2: f64 = 0.0,

    fn init(period: f64) SmootherCore {
        const angle = (@sqrt(2.0) * math.pi) / period;
        const a1 = @exp(-angle);
        const b1 = 2.0 * a1 * @cos(angle);
        const c2 = b1;
        const c3 = -a1 * a1;
        const c1 = (1.0 + c2 - c3) / 4.0;
        return .{ .c1 = c1, .c2 = c2, .c3 = c3 };
    }

    fn reset(self: *SmootherCore) void {
        self.count = 0;
        self.price_1 = 0.0;
        self.price_2 = 0.0;
        self.output_1 = 0.0;
        self.output_2 = 0.0;
    }

    fn preview(self: *const SmootherCore, sample: f64) Error!f64 {
        const candidate: f64 = if (self.count < passthrough_count)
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
        return candidate;
    }

    fn commit(self: *SmootherCore, sample: f64, candidate: f64) void {
        self.price_2 = self.price_1;
        self.price_1 = sample;
        self.output_2 = self.output_1;
        self.output_1 = candidate;
        self.count += 1;
    }

    fn snapshot(self: *const SmootherCore) SmootherState {
        return .{
            .accepted_samples = self.count,
            .price_1 = self.price_1,
            .price_2 = self.price_2,
            .output_1 = self.output_1,
            .output_2 = self.output_2,
        };
    }
};

/// John F. Ehlers' Ultimate Channel indicator (TASC May 2024).
pub const UltimateChannel = struct {
    resolved: ResolvedParams,
    center_filter: SmootherCore,
    range_filter: SmootherCore,

    samples_seen: usize = 0,
    previous_close: ?f64 = null,
    last_output: ChannelOutput = .{
        .center = math.nan(f64),
        .smoothed_true_range = math.nan(f64),
        .upper = math.nan(f64),
        .lower = math.nan(f64),
    },

    bar_func: bar_component.BarFunc,
    quote_func: quote_component.QuoteFunc,
    trade_func: trade_component.TradeFunc,

    mnemonic_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_len: usize = 0,
    description_storage: [description_buffer_size]u8 = undefined,
    description_len: usize = 0,

    mnemonic_str_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_str_len: usize = 0,
    description_str_storage: [description_buffer_size]u8 = undefined,
    description_str_len: usize = 0,

    mnemonic_upper_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_upper_len: usize = 0,
    description_upper_storage: [description_buffer_size]u8 = undefined,
    description_upper_len: usize = 0,

    mnemonic_lower_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_lower_len: usize = 0,
    description_lower_storage: [description_buffer_size]u8 = undefined,
    description_lower_len: usize = 0,

    mnemonic_band_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_band_len: usize = 0,
    description_band_storage: [description_buffer_size]u8 = undefined,
    description_band_len: usize = 0,

    pub fn init(params: UltimateChannelParams) Error!UltimateChannel {
        if (!math.isFinite(params.length) or params.length < min_period) {
            return error.InvalidLength;
        }
        if (!math.isFinite(params.str_length) or params.str_length < min_period) {
            return error.InvalidStrLength;
        }
        if (!math.isFinite(params.num_strs) or params.num_strs < 0.0) {
            return error.InvalidNumStrs;
        }

        const bar_comp = params.bar_component orelse bar_component.default_bar_component;
        const quote_comp = params.quote_component orelse quote_component.default_quote_component;
        const trade_comp = params.trade_component orelse trade_component.default_trade_component;

        var mnemonic_storage: [mnemonic_buffer_size]u8 = undefined;
        const primary_mnemonic = try mnemonic(&mnemonic_storage, params);
        var description_storage: [description_buffer_size]u8 = undefined;
        const primary_description = std.fmt.bufPrint(
            &description_storage,
            "Ultimate Channel {s}",
            .{primary_mnemonic},
        ) catch return error.MnemonicTooLong;

        var mnemonic_str_storage: [mnemonic_buffer_size]u8 = undefined;
        const str_mnemonic = try smoothedTrueRangeMnemonic(&mnemonic_str_storage, params);
        var description_str_storage: [description_buffer_size]u8 = undefined;
        const str_description = std.fmt.bufPrint(
            &description_str_storage,
            "Ultimate Channel smoothed true range {s}",
            .{str_mnemonic},
        ) catch return error.MnemonicTooLong;

        var mnemonic_upper_storage: [mnemonic_buffer_size]u8 = undefined;
        const upper_mnemonic = try upperMnemonic(&mnemonic_upper_storage, params);
        var description_upper_storage: [description_buffer_size]u8 = undefined;
        const upper_description = std.fmt.bufPrint(
            &description_upper_storage,
            "Ultimate Channel upper {s}",
            .{upper_mnemonic},
        ) catch return error.MnemonicTooLong;

        var mnemonic_lower_storage: [mnemonic_buffer_size]u8 = undefined;
        const lower_mnemonic = try lowerMnemonic(&mnemonic_lower_storage, params);
        var description_lower_storage: [description_buffer_size]u8 = undefined;
        const lower_description = std.fmt.bufPrint(
            &description_lower_storage,
            "Ultimate Channel lower {s}",
            .{lower_mnemonic},
        ) catch return error.MnemonicTooLong;

        var mnemonic_band_storage: [mnemonic_buffer_size]u8 = undefined;
        const band_mnemonic = try bandMnemonic(&mnemonic_band_storage, params);
        var description_band_storage: [description_buffer_size]u8 = undefined;
        const band_description = std.fmt.bufPrint(
            &description_band_storage,
            "Ultimate Channel band {s}",
            .{band_mnemonic},
        ) catch return error.MnemonicTooLong;

        return .{
            .resolved = .{
                .length = params.length,
                .str_length = params.str_length,
                .num_strs = params.num_strs,
            },
            .center_filter = SmootherCore.init(params.length),
            .range_filter = SmootherCore.init(params.str_length),
            .last_output = unavailableOutput(),
            .bar_func = bar_component.componentValue(bar_comp),
            .quote_func = quote_component.componentValue(quote_comp),
            .trade_func = trade_component.componentValue(trade_comp),
            .mnemonic_storage = mnemonic_storage,
            .mnemonic_len = primary_mnemonic.len,
            .description_storage = description_storage,
            .description_len = primary_description.len,
            .mnemonic_str_storage = mnemonic_str_storage,
            .mnemonic_str_len = str_mnemonic.len,
            .description_str_storage = description_str_storage,
            .description_str_len = str_description.len,
            .mnemonic_upper_storage = mnemonic_upper_storage,
            .mnemonic_upper_len = upper_mnemonic.len,
            .description_upper_storage = description_upper_storage,
            .description_upper_len = upper_description.len,
            .mnemonic_lower_storage = mnemonic_lower_storage,
            .mnemonic_lower_len = lower_mnemonic.len,
            .description_lower_storage = description_lower_storage,
            .description_lower_len = lower_description.len,
            .mnemonic_band_storage = mnemonic_band_storage,
            .mnemonic_band_len = band_mnemonic.len,
            .description_band_storage = description_band_storage,
            .description_band_len = band_description.len,
        };
    }

    pub fn initDefault() Error!UltimateChannel {
        return init(defaultParams());
    }

    pub fn deinit(self: *UltimateChannel) void {
        _ = self;
    }

    pub fn reset(self: *UltimateChannel) void {
        self.center_filter.reset();
        self.range_filter.reset();
        self.samples_seen = 0;
        self.previous_close = null;
        self.last_output = unavailableOutput();
    }

    pub fn mnemonicText(self: *const UltimateChannel) []const u8 {
        return self.mnemonic_storage[0..self.mnemonic_len];
    }

    pub fn descriptionText(self: *const UltimateChannel) []const u8 {
        return self.description_storage[0..self.description_len];
    }

    pub fn parameters(self: *const UltimateChannel) ResolvedParams {
        return self.resolved;
    }

    pub fn length(self: *const UltimateChannel) f64 {
        return self.resolved.length;
    }

    pub fn strLength(self: *const UltimateChannel) f64 {
        return self.resolved.str_length;
    }

    pub fn numStrs(self: *const UltimateChannel) f64 {
        return self.resolved.num_strs;
    }

    pub fn warmupBars(self: *const UltimateChannel) usize {
        _ = self;
        return 0;
    }

    pub fn samplesSeen(self: *const UltimateChannel) usize {
        return self.samples_seen;
    }

    pub fn center(self: *const UltimateChannel) f64 {
        return self.last_output.center;
    }

    pub fn smoothedTrueRange(self: *const UltimateChannel) f64 {
        return self.last_output.smoothed_true_range;
    }

    pub fn upper(self: *const UltimateChannel) f64 {
        return self.last_output.upper;
    }

    pub fn lower(self: *const UltimateChannel) f64 {
        return self.last_output.lower;
    }

    pub fn output(self: *const UltimateChannel) ChannelOutput {
        return self.last_output;
    }

    pub fn state(self: *const UltimateChannel) UltimateChannelState {
        return .{
            .accepted_samples = self.samples_seen,
            .previous_close = self.previous_close,
            .center = self.center_filter.snapshot(),
            .smoothed_true_range = self.range_filter.snapshot(),
        };
    }

    pub fn isPrimed(self: *const UltimateChannel) bool {
        return self.samples_seen >= 1;
    }

    pub fn getMetadata(self: *const UltimateChannel, out: *Metadata) void {
        const primary_mnemonic = self.mnemonicText();
        const primary_description = self.descriptionText();
        const texts = [_]build_metadata_mod.OutputText{
            .{ .mnemonic = primary_mnemonic, .description = primary_description },
            .{
                .mnemonic = self.mnemonic_str_storage[0..self.mnemonic_str_len],
                .description = self.description_str_storage[0..self.description_str_len],
            },
            .{
                .mnemonic = self.mnemonic_upper_storage[0..self.mnemonic_upper_len],
                .description = self.description_upper_storage[0..self.description_upper_len],
            },
            .{
                .mnemonic = self.mnemonic_lower_storage[0..self.mnemonic_lower_len],
                .description = self.description_lower_storage[0..self.description_lower_len],
            },
            .{
                .mnemonic = self.mnemonic_band_storage[0..self.mnemonic_band_len],
                .description = self.description_band_storage[0..self.description_band_len],
            },
        };
        build_metadata_mod.buildMetadata(
            out,
            .ultimate_channel,
            primary_mnemonic,
            primary_description,
            &texts,
        );
    }

    fn tryUpdateComponents(
        self: *UltimateChannel,
        center_sample: f64,
        close_price: f64,
        high_price: f64,
        low_price: f64,
    ) Error!ChannelOutput {
        if (math.isInf(center_sample) or math.isInf(close_price) or math.isInf(high_price) or math.isInf(low_price)) {
            return error.InvalidSample;
        }
        if (math.isNan(center_sample) or math.isNan(close_price) or math.isNan(high_price) or math.isNan(low_price)) {
            return unavailableOutput();
        }
        if (low_price > close_price or close_price > high_price) {
            return error.InvalidBarBounds;
        }

        const true_range: f64 = if (self.previous_close) |prior_close|
            @max(high_price, prior_close) - @min(low_price, prior_close)
        else
            high_price - low_price;

        if (!math.isFinite(true_range)) {
            return error.NumericOverflow;
        }

        const center_value = try self.center_filter.preview(center_sample);
        const str_value = try self.range_filter.preview(true_range);
        const displacement = self.resolved.num_strs * str_value;
        const upper_value = center_value + displacement;
        const lower_value = center_value - displacement;
        if (!math.isFinite(upper_value) or !math.isFinite(lower_value)) {
            return error.NumericOverflow;
        }

        const computed = ChannelOutput{
            .center = center_value,
            .smoothed_true_range = str_value,
            .upper = upper_value,
            .lower = lower_value,
        };

        self.center_filter.commit(center_sample, center_value);
        self.range_filter.commit(true_range, str_value);
        self.previous_close = close_price;
        self.samples_seen += 1;
        self.last_output = computed;
        return computed;
    }

    pub fn tryUpdate(self: *UltimateChannel, close_price: f64, high_price: f64, low_price: f64) Error!ChannelOutput {
        return self.tryUpdateComponents(close_price, close_price, high_price, low_price);
    }

    pub fn update(self: *UltimateChannel, close_price: f64, high_price: f64, low_price: f64) ChannelOutput {
        return self.tryUpdate(close_price, high_price, low_price) catch @panic("UltimateChannel.update failed");
    }

    fn mustUpdateComponents(
        self: *UltimateChannel,
        center_sample: f64,
        close_price: f64,
        high_price: f64,
        low_price: f64,
    ) ChannelOutput {
        return self.tryUpdateComponents(center_sample, close_price, high_price, low_price) catch @panic("UltimateChannel entity update failed");
    }

    fn wrapEntity(time: i64, computed: ChannelOutput) OutputArray {
        var arr = OutputArray{};
        arr.append(.{ .scalar = .{ .time = time, .value = computed.center } });
        arr.append(.{ .scalar = .{ .time = time, .value = computed.smoothed_true_range } });
        arr.append(.{ .scalar = .{ .time = time, .value = computed.upper } });
        arr.append(.{ .scalar = .{ .time = time, .value = computed.lower } });
        if (math.isNan(computed.lower) or math.isNan(computed.upper)) {
            arr.append(.{ .band = Band.empty(time) });
        } else {
            arr.append(.{ .band = Band.new(time, computed.lower, computed.upper) });
        }
        return arr;
    }

    pub fn updateScalar(self: *UltimateChannel, sample: *const Scalar) OutputArray {
        const price = sample.value;
        return wrapEntity(sample.time, self.mustUpdateComponents(price, price, price, price));
    }

    pub fn updateBar(self: *UltimateChannel, sample: *const Bar) OutputArray {
        const center_sample = self.bar_func(sample.*);
        return wrapEntity(
            sample.time,
            self.mustUpdateComponents(center_sample, sample.close, sample.high, sample.low),
        );
    }

    pub fn updateQuote(self: *UltimateChannel, sample: *const Quote) OutputArray {
        const price = self.quote_func(sample.*);
        return wrapEntity(sample.time, self.mustUpdateComponents(price, price, price, price));
    }

    pub fn updateTrade(self: *UltimateChannel, sample: *const Trade) OutputArray {
        const price = self.trade_func(sample.*);
        return wrapEntity(sample.time, self.mustUpdateComponents(price, price, price, price));
    }

    pub fn indicator(self: *UltimateChannel) indicator_mod.Indicator {
        return .{
            .ptr = @ptrCast(self),
            .vtable = &vtable,
        };
    }

    const vtable = indicator_mod.Indicator.GenVTable(UltimateChannel);
};

const testing = std.testing;
const testdata = @import("testdata.zig");

const fixture_tolerance: f64 = 5e-12;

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
    input_high: *const [252]f64,
    input_low: *const [252]f64,
    expected_center: *const [252]f64,
    expected_str: *const [252]f64,
    expected_upper: *const [252]f64,
    expected_lower: *const [252]f64,
) !void {
    var instance = try UltimateChannel.init(params);
    defer instance.deinit();

    try testing.expectEqual(@as(usize, 0), instance.warmupBars());
    try testing.expect(!instance.isPrimed());

    for (input_close, 0..) |close_price, bar_index| {
        const computed = instance.update(close_price, input_high[bar_index], input_low[bar_index]);
        try testing.expect(instance.isPrimed());
        try expectCloseOrNan(computed.center, expected_center[bar_index], fixture_tolerance);
        try expectCloseOrNan(computed.smoothed_true_range, expected_str[bar_index], fixture_tolerance);
        try expectCloseOrNan(computed.upper, expected_upper[bar_index], fixture_tolerance);
        try expectCloseOrNan(computed.lower, expected_lower[bar_index], fixture_tolerance);
    }
}

test "ultimate channel all sixteen reference fixtures" {
    const input_close = testdata.testInput();
    const input_high = testdata.testHigh();
    const input_low = testdata.testLow();

    try verifyReferenceCase(.{ .length = 20, .str_length = 20, .num_strs = 1.0 }, &input_close, &input_high, &input_low, &testdata.expectedL20_S20_M1_CENTER(), &testdata.expectedL20_S20_M1_STR(), &testdata.expectedL20_S20_M1_UPPER(), &testdata.expectedL20_S20_M1_LOWER());
    try verifyReferenceCase(.{ .length = 1, .str_length = 1, .num_strs = 1.0 }, &input_close, &input_high, &input_low, &testdata.expectedL1_S1_M1_CENTER(), &testdata.expectedL1_S1_M1_STR(), &testdata.expectedL1_S1_M1_UPPER(), &testdata.expectedL1_S1_M1_LOWER());
    try verifyReferenceCase(.{ .length = 2, .str_length = 2, .num_strs = 1.0 }, &input_close, &input_high, &input_low, &testdata.expectedL2_S2_M1_CENTER(), &testdata.expectedL2_S2_M1_STR(), &testdata.expectedL2_S2_M1_UPPER(), &testdata.expectedL2_S2_M1_LOWER());
    try verifyReferenceCase(.{ .length = 3, .str_length = 3, .num_strs = 1.0 }, &input_close, &input_high, &input_low, &testdata.expectedL3_S3_M1_CENTER(), &testdata.expectedL3_S3_M1_STR(), &testdata.expectedL3_S3_M1_UPPER(), &testdata.expectedL3_S3_M1_LOWER());
    try verifyReferenceCase(.{ .length = 5, .str_length = 5, .num_strs = 1.0 }, &input_close, &input_high, &input_low, &testdata.expectedL5_S5_M1_CENTER(), &testdata.expectedL5_S5_M1_STR(), &testdata.expectedL5_S5_M1_UPPER(), &testdata.expectedL5_S5_M1_LOWER());
    try verifyReferenceCase(.{ .length = 10.5, .str_length = 10.5, .num_strs = 1.0 }, &input_close, &input_high, &input_low, &testdata.expectedL10_5_S10_5_M1_CENTER(), &testdata.expectedL10_5_S10_5_M1_STR(), &testdata.expectedL10_5_S10_5_M1_UPPER(), &testdata.expectedL10_5_S10_5_M1_LOWER());
    try verifyReferenceCase(.{ .length = 40, .str_length = 40, .num_strs = 1.0 }, &input_close, &input_high, &input_low, &testdata.expectedL40_S40_M1_CENTER(), &testdata.expectedL40_S40_M1_STR(), &testdata.expectedL40_S40_M1_UPPER(), &testdata.expectedL40_S40_M1_LOWER());
    try verifyReferenceCase(.{ .length = 252, .str_length = 252, .num_strs = 1.0 }, &input_close, &input_high, &input_low, &testdata.expectedL252_S252_M1_CENTER(), &testdata.expectedL252_S252_M1_STR(), &testdata.expectedL252_S252_M1_UPPER(), &testdata.expectedL252_S252_M1_LOWER());
    try verifyReferenceCase(.{ .length = 20, .str_length = 5, .num_strs = 1.0 }, &input_close, &input_high, &input_low, &testdata.expectedL20_S5_M1_CENTER(), &testdata.expectedL20_S5_M1_STR(), &testdata.expectedL20_S5_M1_UPPER(), &testdata.expectedL20_S5_M1_LOWER());
    try verifyReferenceCase(.{ .length = 5, .str_length = 20, .num_strs = 1.0 }, &input_close, &input_high, &input_low, &testdata.expectedL5_S20_M1_CENTER(), &testdata.expectedL5_S20_M1_STR(), &testdata.expectedL5_S20_M1_UPPER(), &testdata.expectedL5_S20_M1_LOWER());
    try verifyReferenceCase(.{ .length = 20, .str_length = 60, .num_strs = 1.0 }, &input_close, &input_high, &input_low, &testdata.expectedL20_S60_M1_CENTER(), &testdata.expectedL20_S60_M1_STR(), &testdata.expectedL20_S60_M1_UPPER(), &testdata.expectedL20_S60_M1_LOWER());
    try verifyReferenceCase(.{ .length = 60, .str_length = 20, .num_strs = 1.0 }, &input_close, &input_high, &input_low, &testdata.expectedL60_S20_M1_CENTER(), &testdata.expectedL60_S20_M1_STR(), &testdata.expectedL60_S20_M1_UPPER(), &testdata.expectedL60_S20_M1_LOWER());
    try verifyReferenceCase(.{ .length = 20, .str_length = 10.5, .num_strs = 1.0 }, &input_close, &input_high, &input_low, &testdata.expectedL20_S10_5_M1_CENTER(), &testdata.expectedL20_S10_5_M1_STR(), &testdata.expectedL20_S10_5_M1_UPPER(), &testdata.expectedL20_S10_5_M1_LOWER());
    try verifyReferenceCase(.{ .length = 20, .str_length = 20, .num_strs = 0.0 }, &input_close, &input_high, &input_low, &testdata.expectedL20_S20_M0_CENTER(), &testdata.expectedL20_S20_M0_STR(), &testdata.expectedL20_S20_M0_UPPER(), &testdata.expectedL20_S20_M0_LOWER());
    try verifyReferenceCase(.{ .length = 20, .str_length = 20, .num_strs = 0.5 }, &input_close, &input_high, &input_low, &testdata.expectedL20_S20_M0_5_CENTER(), &testdata.expectedL20_S20_M0_5_STR(), &testdata.expectedL20_S20_M0_5_UPPER(), &testdata.expectedL20_S20_M0_5_LOWER());
    try verifyReferenceCase(.{ .length = 20, .str_length = 20, .num_strs = 2.0 }, &input_close, &input_high, &input_low, &testdata.expectedL20_S20_M2_CENTER(), &testdata.expectedL20_S20_M2_STR(), &testdata.expectedL20_S20_M2_UPPER(), &testdata.expectedL20_S20_M2_LOWER());
}

test "ultimate channel mnemonics metadata and descriptor" {
    var buffer: [96]u8 = undefined;
    try testing.expectEqualStrings("ulch(20, 20, 1)", try mnemonic(&buffer, defaultParams()));
    try testing.expectEqualStrings("ulch-str(20, 20, 1)", try smoothedTrueRangeMnemonic(&buffer, defaultParams()));
    try testing.expectEqualStrings("ulch-upper(20, 20, 1)", try upperMnemonic(&buffer, defaultParams()));
    try testing.expectEqualStrings("ulch-lower(20, 20, 1)", try lowerMnemonic(&buffer, defaultParams()));
    try testing.expectEqualStrings("ulch-band(20, 20, 1)", try bandMnemonic(&buffer, defaultParams()));

    try testing.expectEqualStrings("ulch(10.5, 20, 0)", try mnemonic(&buffer, .{ .length = 10.5, .str_length = 20.0, .num_strs = -0.0 }));
    try testing.expectEqualStrings("ulch(20, 20, 1, hl/2)", try mnemonic(&buffer, .{ .bar_component = .median }));
    try testing.expectEqualStrings("ulch(20, 20, 1, b)", try mnemonic(&buffer, .{ .quote_component = .bid }));
    try testing.expectEqualStrings("ulch(20, 20, 1, v)", try mnemonic(&buffer, .{ .trade_component = .volume }));
    try testing.expectEqualStrings("ulch(20, 20, 1, h, a)", try mnemonic(&buffer, .{ .bar_component = .high, .quote_component = .ask }));
    try testing.expectEqualStrings("ulch(20, 20, 1, l, v)", try mnemonic(&buffer, .{ .bar_component = .low, .trade_component = .volume }));
    try testing.expectEqualStrings("ulch(20, 20, 1, (bas+abs)/(bs+as), v)", try mnemonic(&buffer, .{ .quote_component = .weighted_mid, .trade_component = .volume }));

    var instance = try UltimateChannel.initDefault();
    defer instance.deinit();

    var meta: Metadata = undefined;
    instance.getMetadata(&meta);
    try testing.expectEqual(Identifier.ultimate_channel, meta.identifier);
    try testing.expectEqualStrings("ulch(20, 20, 1)", meta.mnemonic);
    try testing.expectEqualStrings("Ultimate Channel ulch(20, 20, 1)", meta.description);
    try testing.expectEqual(@as(usize, 5), meta.outputs_len);
    try testing.expectEqual(shape_mod.Shape.scalar, meta.outputs_buf[0].shape);
    try testing.expectEqualStrings("ulch-str(20, 20, 1)", meta.outputs_buf[1].mnemonic);
    try testing.expectEqual(shape_mod.Shape.band, meta.outputs_buf[4].shape);

    const desc = descriptor_mod.descriptorOf(.ultimate_channel).?;
    try testing.expectEqualStrings("John Ehlers", desc.family);
    try testing.expectEqual(adaptivity_mod.Adaptivity.static_, desc.adaptivity);
    try testing.expectEqual(input_requirement_mod.InputRequirement.bar_input, desc.input_requirement);
    try testing.expectEqual(volume_usage_mod.VolumeUsage.no_volume, desc.volume_usage);
    try testing.expectEqual(role_mod.Role.smoother, desc.outputs[0].role);
    try testing.expectEqual(pane_mod.Pane.price, desc.outputs[0].pane);
    try testing.expectEqual(role_mod.Role.volatility, desc.outputs[1].role);
    try testing.expectEqual(pane_mod.Pane.own, desc.outputs[1].pane);
}

test "ultimate channel gaps overshoot validation reset and entities" {
    try testing.expectError(error.InvalidLength, UltimateChannel.init(.{ .length = 0.5 }));
    try testing.expectError(error.InvalidStrLength, UltimateChannel.init(.{ .str_length = 0.0 }));
    try testing.expectError(error.InvalidNumStrs, UltimateChannel.init(.{ .num_strs = -0.1 }));
    try testing.expectError(error.InvalidNumStrs, UltimateChannel.init(.{ .num_strs = math.nan(f64) }));
    try testing.expectError(error.InvalidLength, UltimateChannel.init(.{ .length = math.inf(f64) }));

    var gaps = try UltimateChannel.initDefault();
    try testing.expectEqual(ChannelOutput{ .center = 100, .smoothed_true_range = 2, .upper = 102, .lower = 98 }, gaps.update(100, 101, 99));
    try testing.expectEqual(ChannelOutput{ .center = 111, .smoothed_true_range = 12, .upper = 123, .lower = 99 }, gaps.update(111, 112, 110));
    try testing.expectEqual(ChannelOutput{ .center = 90, .smoothed_true_range = 22, .upper = 112, .lower = 68 }, gaps.update(90, 91, 89));

    const timestamp: i64 = 1714521600;
    var overshoot = try UltimateChannel.initDefault();
    for (0..50) |_| {
        _ = overshoot.updateBar(&.{ .time = timestamp, .open = 100, .high = 150, .low = 50, .close = 100, .volume = 100 });
    }
    var saw_negative_str = false;
    for (0..80) |_| {
        const out = overshoot.updateBar(&.{ .time = timestamp, .open = 100, .high = 100, .low = 100, .close = 100, .volume = 100 });
        const str_val = out.slice()[1].scalar.value;
        const upper_val = out.slice()[2].scalar.value;
        const lower_val = out.slice()[3].scalar.value;
        const band_out = out.slice()[4].band;
        if (str_val < 0.0) {
            saw_negative_str = true;
            try testing.expect(upper_val < lower_val);
            try testing.expect(band_out.lower <= band_out.upper);
        }
    }
    try testing.expect(saw_negative_str);

    const input_close = testdata.testInput();
    const input_high = testdata.testHigh();
    const input_low = testdata.testLow();

    var first = try UltimateChannel.initDefault();
    var second = try UltimateChannel.initDefault();
    for (0..25) |bar_index| {
        _ = first.update(input_close[bar_index], input_high[bar_index], input_low[bar_index]);
        _ = second.update(input_close[bar_index], input_high[bar_index], input_low[bar_index]);
    }

    const missing = first.update(math.nan(f64), input_high[25], input_low[25]);
    try testing.expect(math.isNan(missing.center));
    try testing.expect(math.isNan(missing.smoothed_true_range));
    try testing.expectError(error.InvalidSample, first.tryUpdate(math.inf(f64), 105.0, 95.0));
    try testing.expectError(error.InvalidBarBounds, first.tryUpdate(100.0, 99.0, 98.0));
    try testing.expectError(error.NumericOverflow, first.tryUpdate(1e308, 1e308, -1e308));

    const next_first = first.update(input_close[25], input_high[25], input_low[25]);
    const next_second = second.update(input_close[25], input_high[25], input_low[25]);
    try testing.expectEqual(next_second, next_first);

    first.reset();
    try testing.expect(!first.isPrimed());
    try testing.expectEqual(@as(usize, 0), first.samplesSeen());

    var fresh = try UltimateChannel.initDefault();
    for (input_close, 0..) |close_price, bar_index| {
        try testing.expectEqual(
            fresh.update(close_price, input_high[bar_index], input_low[bar_index]),
            first.update(close_price, input_high[bar_index], input_low[bar_index]),
        );
    }

    var entity_indicator = try UltimateChannel.init(.{
        .length = 5.0,
        .str_length = 5.0,
        .num_strs = 1.0,
        .bar_component = .median,
    });
    const out0 = entity_indicator.updateBar(&.{ .time = timestamp, .open = 100.0, .high = 110.0, .low = 90.0, .close = 105.0, .volume = 100.0 });
    try testing.expectEqual(@as(usize, 5), out0.slice().len);
    try testing.expectEqual(@as(f64, 100.0), out0.slice()[0].scalar.value);
    try testing.expectEqual(@as(f64, 20.0), out0.slice()[1].scalar.value);

    const nan_out = entity_indicator.updateBar(&.{ .time = timestamp, .open = 100.0, .high = math.nan(f64), .low = 90.0, .close = 105.0, .volume = 100.0 });
    try testing.expect(nan_out.slice()[4].band.isEmpty());

    _ = entity_indicator.updateQuote(&.{ .time = timestamp, .bid_price = 99.0, .ask_price = 101.0, .bid_size = 10.0, .ask_size = 10.0 });
    _ = entity_indicator.updateTrade(&.{ .time = timestamp, .price = 102.0, .volume = 25.0 });
    const out3 = entity_indicator.updateScalar(&.{ .time = timestamp, .value = 105.0 });
    try testing.expect(!out3.slice()[4].band.isEmpty());
}
