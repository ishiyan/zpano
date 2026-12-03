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
const two_pi_value: f64 = @as(f64, 2.0) * pi_value;
const max_period_length: usize = 1_000_000;
const mnemonic_buffer_size: usize = 96;
const description_buffer_size: usize = 160;

/// Output indices for Ehlers' Correlation Angle (CORA).
pub const CorrelationAngleOutput = enum(u8) {
    angle = 1,
    state = 2,
    real = 3,
    imag = 4,
};

pub const Output = CorrelationAngleOutput;

/// Parameters to create a `CorrelationAngle` instance.
///
/// Defaults correspond to Ehlers' June 2020 TASC EasyLanguage listing (`period = 20, input_period = 20.0`).
pub const CorrelationAngleParams = struct {
    period: i32 = 20,
    input_period: f64 = 20.0,
    bar_component: ?bar_component.BarComponent = null,
    quote_component: ?quote_component.QuoteComponent = null,
    trade_component: ?trade_component.TradeComponent = null,
};

pub const Params = CorrelationAngleParams;

pub fn defaultParams() CorrelationAngleParams {
    return .{};
}

pub const Error = error{
    InvalidPeriod,
    InvalidInputPeriod,
    InvalidSample,
    NumericOverflow,
    MnemonicTooLong,
    OutOfMemory,
};

fn normalizeZero(number: f64) f64 {
    return if (number == 0.0) 0.0 else number;
}

pub fn formatNumber(buffer: []u8, number: f64) Error![]const u8 {
    const normalized = normalizeZero(number);
    if (normalized == 0.0) {
        return std.fmt.bufPrint(buffer, "0", .{}) catch return error.MnemonicTooLong;
    }
    const magnitude = @abs(normalized);
    if (magnitude >= 1e-4 and magnitude < 1e6) {
        return std.fmt.bufPrint(buffer, "{d}", .{normalized}) catch return error.MnemonicTooLong;
    }
    return std.fmt.bufPrint(buffer, "{e}", .{normalized}) catch return error.MnemonicTooLong;
}

fn formatMnemonicInternal(
    buffer: []u8,
    prefix: []const u8,
    params: CorrelationAngleParams,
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

    var input_period_storage: [48]u8 = undefined;
    const input_period_text = try formatNumber(&input_period_storage, params.input_period);

    return std.fmt.bufPrint(buffer, "{s}({d}, {s}{s})", .{
        prefix,
        params.period,
        input_period_text,
        comp_suffix,
    }) catch return error.MnemonicTooLong;
}

/// Builds the primary phase-angle mnemonic into `buffer`.
pub fn mnemonic(buffer: []u8, params: CorrelationAngleParams) Error![]const u8 {
    return formatMnemonicInternal(buffer, "cora", params);
}

/// Builds the market-state mnemonic into `buffer`.
pub fn stateMnemonic(buffer: []u8, params: CorrelationAngleParams) Error![]const u8 {
    return formatMnemonicInternal(buffer, "cora-state", params);
}

/// Builds the cosine-correlation (real) mnemonic into `buffer`.
pub fn realMnemonic(buffer: []u8, params: CorrelationAngleParams) Error![]const u8 {
    return formatMnemonicInternal(buffer, "cora-real", params);
}

/// Builds the negative-sine-correlation (imaginary) mnemonic into `buffer`.
pub fn imagMnemonic(buffer: []u8, params: CorrelationAngleParams) Error![]const u8 {
    return formatMnemonicInternal(buffer, "cora-imag", params);
}

/// Four scalar outputs produced by `CorrelationAngle.update`.
pub const CorrelationAngleResult = struct {
    angle: f64,
    state: f64,
    real: f64,
    imag: f64,
};

/// Immutable snapshot of committed internal `CorrelationAngle` state.
pub const CorrelationAngleState = struct {
    accepted_samples: usize,
    angle: f64,
    state: f64,
    real: f64,
    imag: f64,
};

/// Resolved numeric parameters for `CorrelationAngle`.
pub const ResolvedParams = struct {
    period: usize,
    input_period: f64,
};

fn unavailableOutput() CorrelationAngleResult {
    return .{
        .angle = math.nan(f64),
        .state = math.nan(f64),
        .real = math.nan(f64),
        .imag = math.nan(f64),
    };
}

fn phaseStep(real_value: f64, imag_value: f64, previous_angle: f64) struct { angle: f64, state: f64 } {
    const degrees_per_radian: f64 = @as(f64, 180.0) / pi_value;
    var angle_value: f64 = previous_angle;
    if (imag_value != 0.0) {
        angle_value = 90.0 + degrees_per_radian * math.atan(real_value / imag_value);
    }
    if (imag_value > 0.0) {
        angle_value = angle_value - 180.0;
    }
    if (previous_angle - angle_value < 270.0 and angle_value < previous_angle) {
        angle_value = previous_angle;
    }

    var state_value: f64 = 0.0;
    if (@abs(angle_value - previous_angle) < 9.0 and angle_value < 0.0) {
        state_value = -1.0;
    }
    if (@abs(angle_value - previous_angle) < 9.0 and angle_value >= 0.0) {
        state_value = 1.0;
    }
    return .{ .angle = angle_value, .state = state_value };
}

/// Ehlers' June 2020 Correlation Angle (CORA) indicator.
pub const CorrelationAngle = struct {
    allocator: std.mem.Allocator,
    resolved: ResolvedParams,
    cosine: []f64,
    negative_sine: []f64,
    price_ring: []f64,
    next_slot: usize = 0,
    sample_count: usize = 0,
    real_state: f64 = 0.0,
    imag_state: f64 = 0.0,
    angle_state: f64 = 0.0,
    last_output: CorrelationAngleResult,
    bar_func: bar_component.BarFunc,
    quote_func: quote_component.QuoteFunc,
    trade_func: trade_component.TradeFunc,
    mnemonic_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_len: usize = 0,
    description_storage: [description_buffer_size]u8 = undefined,
    description_len: usize = 0,
    mnemonic_state_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_state_len: usize = 0,
    description_state_storage: [description_buffer_size]u8 = undefined,
    description_state_len: usize = 0,
    mnemonic_real_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_real_len: usize = 0,
    description_real_storage: [description_buffer_size]u8 = undefined,
    description_real_len: usize = 0,
    mnemonic_imag_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_imag_len: usize = 0,
    description_imag_storage: [description_buffer_size]u8 = undefined,
    description_imag_len: usize = 0,

    /// Constructs a validated `CorrelationAngle` instance using `allocator`.
    pub fn init(
        allocator: std.mem.Allocator,
        params: CorrelationAngleParams,
    ) Error!CorrelationAngle {
        if (params.period < 1 or params.period > @as(i32, @intCast(max_period_length))) {
            return error.InvalidPeriod;
        }
        if (!math.isFinite(params.input_period) or params.input_period < 0.0) {
            return error.InvalidInputPeriod;
        }

        const period_usize: usize = @intCast(params.period);
        const period_float: f64 = @floatFromInt(period_usize);

        var mnemonic_storage: [mnemonic_buffer_size]u8 = undefined;
        const angle_mnemonic = try mnemonic(&mnemonic_storage, params);
        var description_storage: [description_buffer_size]u8 = undefined;
        const angle_description = std.fmt.bufPrint(
            &description_storage,
            "Correlation angle {s}",
            .{angle_mnemonic},
        ) catch return error.MnemonicTooLong;

        var mnemonic_state_storage: [mnemonic_buffer_size]u8 = undefined;
        const state_mnemonic = try stateMnemonic(&mnemonic_state_storage, params);
        var description_state_storage: [description_buffer_size]u8 = undefined;
        const state_description = std.fmt.bufPrint(
            &description_state_storage,
            "Correlation angle state {s}",
            .{state_mnemonic},
        ) catch return error.MnemonicTooLong;

        var mnemonic_real_storage: [mnemonic_buffer_size]u8 = undefined;
        const real_mnemonic = try realMnemonic(&mnemonic_real_storage, params);
        var description_real_storage: [description_buffer_size]u8 = undefined;
        const real_description = std.fmt.bufPrint(
            &description_real_storage,
            "Correlation angle real {s}",
            .{real_mnemonic},
        ) catch return error.MnemonicTooLong;

        var mnemonic_imag_storage: [mnemonic_buffer_size]u8 = undefined;
        const imag_mnemonic = try imagMnemonic(&mnemonic_imag_storage, params);
        var description_imag_storage: [description_buffer_size]u8 = undefined;
        const imag_description = std.fmt.bufPrint(
            &description_imag_storage,
            "Correlation angle imaginary {s}",
            .{imag_mnemonic},
        ) catch return error.MnemonicTooLong;

        const cosine = allocator.alloc(f64, period_usize) catch return error.OutOfMemory;
        errdefer allocator.free(cosine);

        const negative_sine = allocator.alloc(f64, period_usize) catch return error.OutOfMemory;
        errdefer allocator.free(negative_sine);

        const price_ring = allocator.alloc(f64, period_usize) catch return error.OutOfMemory;
        errdefer allocator.free(price_ring);
        @memset(price_ring, 0.0);

        for (0..period_usize) |lag| {
            const lag_float: f64 = @floatFromInt(lag);
            const argument = (two_pi_value * lag_float) / period_float;
            cosine[lag] = @cos(argument);
            negative_sine[lag] = -@sin(argument);
        }

        const bar_comp = params.bar_component orelse bar_component.default_bar_component;
        const quote_comp = params.quote_component orelse quote_component.default_quote_component;
        const trade_comp = params.trade_component orelse trade_component.default_trade_component;

        return .{
            .allocator = allocator,
            .resolved = .{
                .period = period_usize,
                .input_period = params.input_period,
            },
            .cosine = cosine,
            .negative_sine = negative_sine,
            .price_ring = price_ring,
            .last_output = unavailableOutput(),
            .bar_func = bar_component.componentValue(bar_comp),
            .quote_func = quote_component.componentValue(quote_comp),
            .trade_func = trade_component.componentValue(trade_comp),
            .mnemonic_storage = mnemonic_storage,
            .mnemonic_len = angle_mnemonic.len,
            .description_storage = description_storage,
            .description_len = angle_description.len,
            .mnemonic_state_storage = mnemonic_state_storage,
            .mnemonic_state_len = state_mnemonic.len,
            .description_state_storage = description_state_storage,
            .description_state_len = state_description.len,
            .mnemonic_real_storage = mnemonic_real_storage,
            .mnemonic_real_len = real_mnemonic.len,
            .description_real_storage = description_real_storage,
            .description_real_len = real_description.len,
            .mnemonic_imag_storage = mnemonic_imag_storage,
            .mnemonic_imag_len = imag_mnemonic.len,
            .description_imag_storage = description_imag_storage,
            .description_imag_len = imag_description.len,
        };
    }

    /// Constructs a `CorrelationAngle` instance with June 2020 TASC defaults.
    pub fn initDefault(allocator: std.mem.Allocator) Error!CorrelationAngle {
        return init(allocator, defaultParams());
    }

    /// Frees heap memory owned by this indicator.
    pub fn deinit(self: *CorrelationAngle) void {
        self.allocator.free(self.cosine);
        self.allocator.free(self.negative_sine);
        self.allocator.free(self.price_ring);
    }

    /// No-op hook for `factory.heapAlloc` compatibility; metadata slices are computed on demand.
    pub fn fixSlices(self: *CorrelationAngle) void {
        _ = self;
    }

    /// Clears the price ring, recursive correlation/angle state, and priming state.
    pub fn reset(self: *CorrelationAngle) void {
        @memset(self.price_ring, 0.0);
        self.next_slot = 0;
        self.sample_count = 0;
        self.real_state = 0.0;
        self.imag_state = 0.0;
        self.angle_state = 0.0;
        self.last_output = unavailableOutput();
    }

    pub fn mnemonicText(self: *const CorrelationAngle) []const u8 {
        return self.mnemonic_storage[0..self.mnemonic_len];
    }

    fn descriptionText(self: *const CorrelationAngle) []const u8 {
        return self.description_storage[0..self.description_len];
    }

    pub fn stateMnemonicText(self: *const CorrelationAngle) []const u8 {
        return self.mnemonic_state_storage[0..self.mnemonic_state_len];
    }

    fn stateDescriptionText(self: *const CorrelationAngle) []const u8 {
        return self.description_state_storage[0..self.description_state_len];
    }

    pub fn realMnemonicText(self: *const CorrelationAngle) []const u8 {
        return self.mnemonic_real_storage[0..self.mnemonic_real_len];
    }

    fn realDescriptionText(self: *const CorrelationAngle) []const u8 {
        return self.description_real_storage[0..self.description_real_len];
    }

    pub fn imagMnemonicText(self: *const CorrelationAngle) []const u8 {
        return self.mnemonic_imag_storage[0..self.mnemonic_imag_len];
    }

    fn imagDescriptionText(self: *const CorrelationAngle) []const u8 {
        return self.description_imag_storage[0..self.description_imag_len];
    }

    pub fn parameters(self: *const CorrelationAngle) ResolvedParams {
        return self.resolved;
    }

    pub fn period(self: *const CorrelationAngle) usize {
        return self.resolved.period;
    }

    pub fn inputPeriod(self: *const CorrelationAngle) f64 {
        return self.resolved.input_period;
    }

    pub fn warmupBars(self: *const CorrelationAngle) usize {
        return self.resolved.period - 1;
    }

    pub fn samplesSeen(self: *const CorrelationAngle) usize {
        return self.sample_count;
    }

    pub fn angle(self: *const CorrelationAngle) f64 {
        return self.last_output.angle;
    }

    pub fn marketState(self: *const CorrelationAngle) f64 {
        return self.last_output.state;
    }

    pub fn real(self: *const CorrelationAngle) f64 {
        return self.last_output.real;
    }

    pub fn imag(self: *const CorrelationAngle) f64 {
        return self.last_output.imag;
    }

    pub fn output(self: *const CorrelationAngle) CorrelationAngleResult {
        return self.last_output;
    }

    pub fn state(self: *const CorrelationAngle) CorrelationAngleState {
        return .{
            .accepted_samples = self.sample_count,
            .angle = self.last_output.angle,
            .state = self.last_output.state,
            .real = self.last_output.real,
            .imag = self.last_output.imag,
        };
    }

    fn correlateWindow(
        self: *const CorrelationAngle,
        latest_price: f64,
        template: []const f64,
        previous_component: f64,
    ) Error!f64 {
        const period_usize = self.resolved.period;
        const period_float: f64 = @floatFromInt(period_usize);
        const next_slot = self.next_slot;

        var sum_x: f64 = 0.0;
        var sum_y: f64 = 0.0;
        var sum_xx: f64 = 0.0;
        var sum_xy: f64 = 0.0;
        var sum_yy: f64 = 0.0;
        for (0..period_usize) |lag| {
            const sample_x = if (lag == 0)
                latest_price
            else
                self.price_ring[(next_slot + period_usize - lag) % period_usize];
            const sample_y = template[lag];
            sum_x = sum_x + sample_x;
            sum_y = sum_y + sample_y;
            sum_xx = sum_xx + sample_x * sample_x;
            sum_xy = sum_xy + sample_x * sample_y;
            sum_yy = sum_yy + sample_y * sample_y;
        }

        const price_variance = period_float * sum_xx - sum_x * sum_x;
        const template_variance = period_float * sum_yy - sum_y * sum_y;
        const numerator = period_float * sum_xy - sum_x * sum_y;
        if (!math.isFinite(sum_x) or !math.isFinite(sum_y) or
            !math.isFinite(sum_xx) or !math.isFinite(sum_xy) or !math.isFinite(sum_yy) or
            !math.isFinite(numerator) or !math.isFinite(price_variance) or !math.isFinite(template_variance))
        {
            return error.NumericOverflow;
        }

        var correlation_value = previous_component;
        if (price_variance > 0.0 and template_variance > 0.0) {
            const product = price_variance * template_variance;
            if (!math.isFinite(product) or product <= 0.0) {
                return error.NumericOverflow;
            }
            correlation_value = numerator / @sqrt(product);
            if (!math.isFinite(correlation_value)) {
                return error.NumericOverflow;
            }
        }
        return correlation_value;
    }

    pub fn tryUpdate(self: *CorrelationAngle, sample: f64) Error!CorrelationAngleResult {
        if (math.isInf(sample)) {
            return error.InvalidSample;
        }
        if (math.isNan(sample)) {
            return unavailableOutput();
        }

        const prospective_count = self.sample_count + 1;
        var effective_price = sample;
        if (self.resolved.input_period != 0.0) {
            const count_float: f64 = @floatFromInt(prospective_count);
            const argument = (two_pi_value * count_float) / self.resolved.input_period;
            if (!math.isFinite(argument)) {
                return error.NumericOverflow;
            }
            effective_price = @sin(argument);
        }

        const period_usize = self.resolved.period;
        if (prospective_count < period_usize) {
            self.price_ring[self.next_slot] = effective_price;
            self.next_slot = (self.next_slot + 1) % period_usize;
            self.sample_count = prospective_count;
            self.last_output = unavailableOutput();
            return self.last_output;
        }

        const real_value = try self.correlateWindow(effective_price, self.cosine, self.real_state);
        const imag_value = try self.correlateWindow(effective_price, self.negative_sine, self.imag_state);
        const stepped = phaseStep(real_value, imag_value, self.angle_state);
        if (!math.isFinite(stepped.angle)) {
            return error.NumericOverflow;
        }

        self.price_ring[self.next_slot] = effective_price;
        self.next_slot = (self.next_slot + 1) % period_usize;
        self.sample_count = prospective_count;
        self.real_state = real_value;
        self.imag_state = imag_value;
        self.angle_state = stepped.angle;
        self.last_output = .{
            .angle = stepped.angle,
            .state = stepped.state,
            .real = real_value,
            .imag = imag_value,
        };
        return self.last_output;
    }

    pub fn update(self: *CorrelationAngle, sample: f64) CorrelationAngleResult {
        return self.tryUpdate(sample) catch @panic("CorrelationAngle.update failed");
    }

    pub const updateSample = update;

    fn wrapEntity(time: i64, out_value: CorrelationAngleResult) OutputArray {
        var outputs = OutputArray{};
        outputs.append(.{ .scalar = .{ .time = time, .value = out_value.angle } });
        outputs.append(.{ .scalar = .{ .time = time, .value = out_value.state } });
        outputs.append(.{ .scalar = .{ .time = time, .value = out_value.real } });
        outputs.append(.{ .scalar = .{ .time = time, .value = out_value.imag } });
        return outputs;
    }

    pub fn updateScalar(self: *CorrelationAngle, sample: *const Scalar) OutputArray {
        return wrapEntity(sample.time, self.update(sample.value));
    }

    pub fn updateBar(self: *CorrelationAngle, sample: *const Bar) OutputArray {
        return wrapEntity(sample.time, self.update(self.bar_func(sample.*)));
    }

    pub fn updateQuote(self: *CorrelationAngle, sample: *const Quote) OutputArray {
        return wrapEntity(sample.time, self.update(self.quote_func(sample.*)));
    }

    pub fn updateTrade(self: *CorrelationAngle, sample: *const Trade) OutputArray {
        return wrapEntity(sample.time, self.update(self.trade_func(sample.*)));
    }

    pub fn isPrimed(self: *const CorrelationAngle) bool {
        return self.sample_count >= self.resolved.period;
    }

    pub fn getMetadata(self: *const CorrelationAngle, out: *Metadata) void {
        const primary_mnemonic = self.mnemonicText();
        const primary_description = self.descriptionText();
        const texts = [_]build_metadata_mod.OutputText{
            .{ .mnemonic = primary_mnemonic, .description = primary_description },
            .{ .mnemonic = self.stateMnemonicText(), .description = self.stateDescriptionText() },
            .{ .mnemonic = self.realMnemonicText(), .description = self.realDescriptionText() },
            .{ .mnemonic = self.imagMnemonicText(), .description = self.imagDescriptionText() },
        };
        build_metadata_mod.buildMetadata(
            out,
            .correlation_angle,
            primary_mnemonic,
            primary_description,
            &texts,
        );
    }

    pub fn indicator(self: *CorrelationAngle) indicator_mod.Indicator {
        return .{
            .ptr = @ptrCast(self),
            .vtable = &vtable,
        };
    }

    const vtable = indicator_mod.Indicator.GenVTable(CorrelationAngle);
};

const testdata = @import("testdata.zig");
const fixture_tolerance: f64 = 5e-13;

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
    period: i32,
    input_period: f64,
    expected_angle: [252]f64,
    expected_state: [252]f64,
    expected_real: [252]f64,
    expected_imag: [252]f64,
) !void {
    const input_close = testdata.testInput();
    var instance = try CorrelationAngle.init(allocator, .{
        .period = period,
        .input_period = input_period,
    });
    defer instance.deinit();

    const period_usize: usize = @intCast(period);
    try std.testing.expectEqual(period_usize - 1, instance.warmupBars());

    for (input_close, 0..) |close_price, bar_index| {
        const computed = instance.update(close_price);
        try std.testing.expectEqual(bar_index >= period_usize - 1, instance.isPrimed());
        try assertCloseOrNan(computed.angle, expected_angle[bar_index]);
        if (math.isNan(expected_state[bar_index])) {
            try std.testing.expect(math.isNan(computed.state));
        } else {
            try std.testing.expectEqual(expected_state[bar_index], computed.state);
        }
        try assertCloseOrNan(computed.real, expected_real[bar_index]);
        try assertCloseOrNan(computed.imag, expected_imag[bar_index]);
    }
}

test "correlation angle matches all 16 reference cases" {
    const allocator = std.testing.allocator;
    try verifyReferenceCase(allocator, 20, 20.0, testdata.expectedP20_IP20_ANGLE(), testdata.expectedP20_IP20_STATE(), testdata.expectedP20_IP20_REAL(), testdata.expectedP20_IP20_IMAG());
    try verifyReferenceCase(allocator, 14, 0.0, testdata.expectedP14_IP0_ANGLE(), testdata.expectedP14_IP0_STATE(), testdata.expectedP14_IP0_REAL(), testdata.expectedP14_IP0_IMAG());
    try verifyReferenceCase(allocator, 20, 0.0, testdata.expectedP20_IP0_ANGLE(), testdata.expectedP20_IP0_STATE(), testdata.expectedP20_IP0_REAL(), testdata.expectedP20_IP0_IMAG());
    try verifyReferenceCase(allocator, 10, 0.0, testdata.expectedP10_IP0_ANGLE(), testdata.expectedP10_IP0_STATE(), testdata.expectedP10_IP0_REAL(), testdata.expectedP10_IP0_IMAG());
    try verifyReferenceCase(allocator, 40, 0.0, testdata.expectedP40_IP0_ANGLE(), testdata.expectedP40_IP0_STATE(), testdata.expectedP40_IP0_REAL(), testdata.expectedP40_IP0_IMAG());
    try verifyReferenceCase(allocator, 60, 0.0, testdata.expectedP60_IP0_ANGLE(), testdata.expectedP60_IP0_STATE(), testdata.expectedP60_IP0_REAL(), testdata.expectedP60_IP0_IMAG());
    try verifyReferenceCase(allocator, 3, 0.0, testdata.expectedP3_IP0_ANGLE(), testdata.expectedP3_IP0_STATE(), testdata.expectedP3_IP0_REAL(), testdata.expectedP3_IP0_IMAG());
    try verifyReferenceCase(allocator, 4, 0.0, testdata.expectedP4_IP0_ANGLE(), testdata.expectedP4_IP0_STATE(), testdata.expectedP4_IP0_REAL(), testdata.expectedP4_IP0_IMAG());
    try verifyReferenceCase(allocator, 5, 0.0, testdata.expectedP5_IP0_ANGLE(), testdata.expectedP5_IP0_STATE(), testdata.expectedP5_IP0_REAL(), testdata.expectedP5_IP0_IMAG());
    try verifyReferenceCase(allocator, 252, 0.0, testdata.expectedP252_IP0_ANGLE(), testdata.expectedP252_IP0_STATE(), testdata.expectedP252_IP0_REAL(), testdata.expectedP252_IP0_IMAG());
    try verifyReferenceCase(allocator, 253, 0.0, testdata.expectedP253_IP0_ANGLE(), testdata.expectedP253_IP0_STATE(), testdata.expectedP253_IP0_REAL(), testdata.expectedP253_IP0_IMAG());
    try verifyReferenceCase(allocator, 20, 21.0, testdata.expectedP20_IP21_ANGLE(), testdata.expectedP20_IP21_STATE(), testdata.expectedP20_IP21_REAL(), testdata.expectedP20_IP21_IMAG());
    try verifyReferenceCase(allocator, 20, 30.0, testdata.expectedP20_IP30_ANGLE(), testdata.expectedP20_IP30_STATE(), testdata.expectedP20_IP30_REAL(), testdata.expectedP20_IP30_IMAG());
    try verifyReferenceCase(allocator, 20, 15.0, testdata.expectedP20_IP15_ANGLE(), testdata.expectedP20_IP15_STATE(), testdata.expectedP20_IP15_REAL(), testdata.expectedP20_IP15_IMAG());
    try verifyReferenceCase(allocator, 20, 40.0, testdata.expectedP20_IP40_ANGLE(), testdata.expectedP20_IP40_STATE(), testdata.expectedP20_IP40_REAL(), testdata.expectedP20_IP40_IMAG());
    try verifyReferenceCase(allocator, 20, 20.5, testdata.expectedP20_IP20_5_ANGLE(), testdata.expectedP20_IP20_5_STATE(), testdata.expectedP20_IP20_5_REAL(), testdata.expectedP20_IP20_5_IMAG());
}

test "correlation angle mnemonics metadata and descriptor" {
    const allocator = std.testing.allocator;
    var text_buffer: [96]u8 = undefined;

    try std.testing.expectEqualStrings("cora(20, 20)", try mnemonic(&text_buffer, defaultParams()));
    try std.testing.expectEqualStrings("cora-state(20, 20)", try stateMnemonic(&text_buffer, defaultParams()));
    try std.testing.expectEqualStrings("cora-real(20, 20)", try realMnemonic(&text_buffer, defaultParams()));
    try std.testing.expectEqualStrings("cora-imag(20, 20)", try imagMnemonic(&text_buffer, defaultParams()));
    try std.testing.expectEqualStrings(
        "cora(20, 20.5, hl/2)",
        try mnemonic(&text_buffer, .{ .period = 20, .input_period = 20.5, .bar_component = .median }),
    );
    try std.testing.expectEqualStrings(
        "cora(14, 0, b, v)",
        try mnemonic(&text_buffer, .{ .period = 14, .input_period = -0.0, .quote_component = .bid, .trade_component = .volume }),
    );

    var instance = try CorrelationAngle.initDefault(allocator);
    defer instance.deinit();

    var meta: Metadata = undefined;
    instance.getMetadata(&meta);
    try std.testing.expectEqual(.correlation_angle, meta.identifier);
    try std.testing.expectEqualStrings("cora(20, 20)", meta.mnemonic);
    try std.testing.expectEqualStrings("Correlation angle cora(20, 20)", meta.description);
    try std.testing.expectEqual(@as(usize, 4), meta.outputs_len);
    try std.testing.expectEqual(@as(u8, 1), meta.outputs_buf[0].kind);
    try std.testing.expectEqual(shape_mod.Shape.scalar, meta.outputs_buf[0].shape);
    try std.testing.expectEqualStrings("cora(20, 20)", meta.outputs_buf[0].mnemonic);
    try std.testing.expectEqualStrings("Correlation angle cora(20, 20)", meta.outputs_buf[0].description);
    try std.testing.expectEqual(@as(u8, 2), meta.outputs_buf[1].kind);
    try std.testing.expectEqualStrings("cora-state(20, 20)", meta.outputs_buf[1].mnemonic);
    try std.testing.expectEqualStrings("Correlation angle state cora-state(20, 20)", meta.outputs_buf[1].description);
    try std.testing.expectEqual(@as(u8, 3), meta.outputs_buf[2].kind);
    try std.testing.expectEqualStrings("cora-real(20, 20)", meta.outputs_buf[2].mnemonic);
    try std.testing.expectEqualStrings("Correlation angle real cora-real(20, 20)", meta.outputs_buf[2].description);
    try std.testing.expectEqual(@as(u8, 4), meta.outputs_buf[3].kind);
    try std.testing.expectEqualStrings("cora-imag(20, 20)", meta.outputs_buf[3].mnemonic);
    try std.testing.expectEqualStrings("Correlation angle imaginary cora-imag(20, 20)", meta.outputs_buf[3].description);

    const desc = descriptor_mod.descriptorOf(.correlation_angle).?;
    try std.testing.expectEqualStrings("John Ehlers", desc.family);
    try std.testing.expectEqual(@as(usize, 4), desc.outputs.len);
    try std.testing.expectEqual(role_mod.Role.cycle_phase, desc.outputs[0].role);
    try std.testing.expectEqual(role_mod.Role.regime_flag, desc.outputs[1].role);
    try std.testing.expectEqual(role_mod.Role.correlation, desc.outputs[2].role);
    try std.testing.expectEqual(role_mod.Role.correlation, desc.outputs[3].role);
    for (desc.outputs) |output_desc| {
        try std.testing.expectEqual(pane_mod.Pane.own, output_desc.pane);
    }
}

test "correlation angle validation nan reset and entities" {
    const allocator = std.testing.allocator;

    try std.testing.expectError(Error.InvalidPeriod, CorrelationAngle.init(allocator, .{ .period = 0 }));
    try std.testing.expectError(Error.InvalidPeriod, CorrelationAngle.init(allocator, .{ .period = -3 }));
    try std.testing.expectError(Error.InvalidInputPeriod, CorrelationAngle.init(allocator, .{ .input_period = -0.1 }));
    try std.testing.expectError(Error.InvalidInputPeriod, CorrelationAngle.init(allocator, .{ .input_period = math.nan(f64) }));
    try std.testing.expectError(Error.InvalidInputPeriod, CorrelationAngle.init(allocator, .{ .input_period = math.inf(f64) }));

    const input_close = testdata.testInput();
    const input_open = testdata.testOpen();
    const input_high = testdata.testHigh();
    const input_low = testdata.testLow();
    const expected_default_angle = testdata.expectedP20_IP20_ANGLE();

    var reference = try CorrelationAngle.initDefault(allocator);
    defer reference.deinit();
    var candidate = try CorrelationAngle.initDefault(allocator);
    defer candidate.deinit();

    for (0..30) |bar_index| {
        _ = reference.update(input_close[bar_index]);
        _ = candidate.update(input_close[bar_index]);
    }

    const before_state = candidate.state();
    const missing = candidate.update(math.nan(f64));
    try std.testing.expect(math.isNan(missing.angle));
    try std.testing.expect(math.isNan(missing.state));
    try std.testing.expect(math.isNan(missing.real));
    try std.testing.expect(math.isNan(missing.imag));
    try std.testing.expectEqual(before_state, candidate.state());

    try std.testing.expectError(Error.InvalidSample, candidate.tryUpdate(math.inf(f64)));
    try std.testing.expectError(Error.InvalidSample, candidate.tryUpdate(-math.inf(f64)));
    try std.testing.expectEqual(before_state, candidate.state());

    for (30..input_close.len) |bar_index| {
        try std.testing.expectEqual(reference.update(input_close[bar_index]), candidate.update(input_close[bar_index]));
    }

    var overflow = try CorrelationAngle.init(allocator, .{ .period = 3, .input_period = 0.0 });
    defer overflow.deinit();
    _ = overflow.update(3e153);
    _ = overflow.update(-3e153);
    try std.testing.expectError(Error.NumericOverflow, overflow.tryUpdate(3e153));
    try std.testing.expectEqual(@as(usize, 2), overflow.samplesSeen());

    var tiny_input = try CorrelationAngle.init(allocator, .{ .period = 20, .input_period = math.floatTrueMin(f64) });
    defer tiny_input.deinit();
    try std.testing.expectError(Error.NumericOverflow, tiny_input.tryUpdate(1.0));
    try std.testing.expectEqual(@as(usize, 0), tiny_input.samplesSeen());

    candidate.reset();
    try std.testing.expect(!candidate.isPrimed());
    try std.testing.expectEqual(@as(usize, 0), candidate.samplesSeen());
    for (input_close, 0..) |close_price, bar_index| {
        const replayed = candidate.update(close_price);
        try assertCloseOrNan(replayed.angle, expected_default_angle[bar_index]);
    }

    var bar_indicator = try CorrelationAngle.init(allocator, .{
        .period = 10,
        .input_period = 0.0,
        .bar_component = .median,
    });
    defer bar_indicator.deinit();
    var direct_indicator = try CorrelationAngle.init(allocator, .{
        .period = 10,
        .input_period = 0.0,
    });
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
        try std.testing.expectEqual(@as(usize, 4), bar_outputs.len);
        try assertCloseOrNan(bar_outputs.values[0].scalar.value, direct_outputs.angle);
    }

    var entity_indicator = try CorrelationAngle.init(allocator, .{ .period = 2, .input_period = 0.0 });
    defer entity_indicator.deinit();
    const erased = entity_indicator.indicator();
    const scalar_sample = Scalar{ .time = 1, .value = 100.0 };
    const quote_sample = Quote{ .time = 2, .bid_price = 99.0, .ask_price = 101.0, .bid_size = 10.0, .ask_size = 10.0 };
    const trade_sample = Trade{ .time = 3, .price = 102.0, .volume = 5.0 };
    try std.testing.expectEqual(@as(usize, 4), erased.updateScalar(&scalar_sample).len);
    try std.testing.expectEqual(@as(usize, 4), erased.updateQuote(&quote_sample).len);
    try std.testing.expectEqual(@as(usize, 4), erased.updateTrade(&trade_sample).len);
}
