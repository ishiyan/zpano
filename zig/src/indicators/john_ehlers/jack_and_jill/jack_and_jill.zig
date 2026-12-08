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
const Metadata = metadata_mod.Metadata;

pub const default_period0: f64 = 20.0;
pub const default_rms_length: i32 = 81;
const min_period0: f64 = 2.0;
const min_rms_length: i32 = 1;
const roc_ceiling: f64 = 2.0;
const period_feedback_weight: f64 = 0.5;
const omega_factor: f64 = @sqrt(2.0) * math.pi;
const mnemonic_buffer_size: usize = 96;
const description_buffer_size: usize = 160;

/// Output indices for Ehlers' Jack and Jill (JNJ) indicator.
pub const JackAndJillOutput = enum(u8) {
    jack = 1,
    jill = 2,
    osc = 3,
    band = 4,
};

/// Parameters to create a `JackAndJill` instance.
pub const JackAndJillParams = struct {
    period0: f64 = default_period0,
    rms_length: i32 = default_rms_length,
    bar_component: ?bar_component.BarComponent = null,
    quote_component: ?quote_component.QuoteComponent = null,
    trade_component: ?trade_component.TradeComponent = null,
};

pub const Params = JackAndJillParams;

pub fn defaultParams() JackAndJillParams {
    return .{};
}

pub const Error = error{
    InvalidPeriod0,
    InvalidRmsLength,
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
    params: JackAndJillParams,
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
        normalizeZero(params.period0),
        params.rms_length,
        comp_suffix,
    }) catch return error.MnemonicTooLong;
}

/// Builds the primary Jack smoother mnemonic into `buffer`.
pub fn mnemonic(buffer: []u8, params: JackAndJillParams) Error![]const u8 {
    return formatMnemonicInternal(buffer, "jnj", params);
}

/// Builds the contra-adaptive Jill smoother mnemonic into `buffer`.
pub fn jillMnemonic(buffer: []u8, params: JackAndJillParams) Error![]const u8 {
    return formatMnemonicInternal(buffer, "jnj-jill", params);
}

/// Builds the oscillator (Jack - Jill) mnemonic into `buffer`.
pub fn oscMnemonic(buffer: []u8, params: JackAndJillParams) Error![]const u8 {
    return formatMnemonicInternal(buffer, "jnj-osc", params);
}

/// Builds the composite (Jack, Jill) band mnemonic into `buffer`.
pub fn bandMnemonic(buffer: []u8, params: JackAndJillParams) Error![]const u8 {
    return formatMnemonicInternal(buffer, "jnj-band", params);
}

const SmootherCoefficients = struct {
    coeff_a0: f64,
    coeff_c1: f64,
    coeff_c2: f64,
};

fn superSmootherCoefficients(period: f64) SmootherCoefficients {
    const omega = omega_factor / period;
    const pole_radius = @exp(-omega);
    const coeff_c1 = if (pole_radius == 0.0) 0.0 else (2.0 * pole_radius) * @cos(omega);
    const coeff_c2 = pole_radius * pole_radius;
    const coeff_a0 = ((1.0 - coeff_c1) + coeff_c2) / 2.0;
    return .{
        .coeff_a0 = coeff_a0,
        .coeff_c1 = coeff_c1,
        .coeff_c2 = coeff_c2,
    };
}

const SmootherPreview = struct {
    output: f64,
    cached_period: f64,
    coeff_a0: f64,
    coeff_c1: f64,
    coeff_c2: f64,
};

const SuperSmoother = struct {
    initial_period: f64,
    cached_period: f64,
    coeff_a0: f64,
    coeff_c1: f64,
    coeff_c2: f64,
    valid_bars: usize = 0,
    previous_input: f64 = 0.0,
    previous_output_1: f64 = 0.0,
    previous_output_2: f64 = 0.0,

    fn init(initial_period: f64) SuperSmoother {
        const coeffs = superSmootherCoefficients(initial_period);
        return .{
            .initial_period = initial_period,
            .cached_period = initial_period,
            .coeff_a0 = coeffs.coeff_a0,
            .coeff_c1 = coeffs.coeff_c1,
            .coeff_c2 = coeffs.coeff_c2,
        };
    }

    fn reset(self: *SuperSmoother) void {
        const coeffs = superSmootherCoefficients(self.initial_period);
        self.cached_period = self.initial_period;
        self.coeff_a0 = coeffs.coeff_a0;
        self.coeff_c1 = coeffs.coeff_c1;
        self.coeff_c2 = coeffs.coeff_c2;
        self.valid_bars = 0;
        self.previous_input = 0.0;
        self.previous_output_1 = 0.0;
        self.previous_output_2 = 0.0;
    }

    fn preview(self: *const SuperSmoother, price: f64, period: f64) SmootherPreview {
        const next_bars = self.valid_bars + 1;
        var next_period = self.cached_period;
        var next_a0 = self.coeff_a0;
        var next_c1 = self.coeff_c1;
        var next_c2 = self.coeff_c2;

        const output = if (next_bars < 4)
            price
        else blk: {
            if (period != next_period) {
                next_period = period;
                const coeffs = superSmootherCoefficients(period);
                next_a0 = coeffs.coeff_a0;
                next_c1 = coeffs.coeff_c1;
                next_c2 = coeffs.coeff_c2;
            }
            break :blk (next_a0 * (price + self.previous_input) + next_c1 * self.previous_output_1) -
                next_c2 * self.previous_output_2;
        };

        return .{
            .output = output,
            .cached_period = next_period,
            .coeff_a0 = next_a0,
            .coeff_c1 = next_c1,
            .coeff_c2 = next_c2,
        };
    }

    fn commit(self: *SuperSmoother, price: f64, previewed: SmootherPreview) void {
        self.valid_bars += 1;
        self.cached_period = previewed.cached_period;
        self.coeff_a0 = previewed.coeff_a0;
        self.coeff_c1 = previewed.coeff_c1;
        self.coeff_c2 = previewed.coeff_c2;
        self.previous_input = price;
        self.previous_output_2 = self.previous_output_1;
        self.previous_output_1 = previewed.output;
    }
};

/// Three scalar outputs emitted per sample by `JackAndJill`.
pub const JackAndJillResult = struct {
    jack: f64,
    jill: f64,
    osc: f64,
};

/// Immutable snapshot of committed internal `JackAndJill` state.
pub const JackAndJillState = struct {
    accepted_samples: usize,
    diff_count: usize,
    jack_period: f64,
    jill_period: f64,
    jack_rms: f64,
    jill_rms: f64,
    jack_roc: f64,
    jill_roc: f64,
};

pub const ResolvedParams = struct {
    period0: f64,
    rms_length: usize,
};

fn unavailableOutput() JackAndJillResult {
    const nan = math.nan(f64);
    return .{
        .jack = nan,
        .jill = nan,
        .osc = nan,
    };
}

/// John F. Ehlers' Jack and Jill (JNJ) indicator (TASC December 2026).
pub const JackAndJill = struct {
    allocator: std.mem.Allocator,
    resolved: ResolvedParams,

    jack_smoother: SuperSmoother,
    jill_smoother: SuperSmoother,

    samples_seen: usize = 0,
    jack_period: f64,
    jill_period: f64,
    jack_rms: f64 = 0.0,
    jill_rms: f64 = 0.0,
    jack_roc: f64 = 0.0,
    jill_roc: f64 = 0.0,
    previous_jack: f64 = 0.0,
    previous_jill: f64 = 0.0,
    has_previous: bool = false,
    jack_diff_ring: []f64,
    jill_diff_ring: []f64,
    ring_next: usize = 0,
    diff_count: usize = 0,
    last_output: JackAndJillResult,

    bar_func: bar_component.BarFunc,
    quote_func: quote_component.QuoteFunc,
    trade_func: trade_component.TradeFunc,

    mnemonic_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_len: usize = 0,
    description_storage: [description_buffer_size]u8 = undefined,
    description_len: usize = 0,

    mnemonic_jill_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_jill_len: usize = 0,
    description_jill_storage: [description_buffer_size]u8 = undefined,
    description_jill_len: usize = 0,

    mnemonic_osc_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_osc_len: usize = 0,
    description_osc_storage: [description_buffer_size]u8 = undefined,
    description_osc_len: usize = 0,

    mnemonic_band_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_band_len: usize = 0,
    description_band_storage: [description_buffer_size]u8 = undefined,
    description_band_len: usize = 0,

    pub fn init(
        allocator: std.mem.Allocator,
        params: JackAndJillParams,
    ) Error!JackAndJill {
        if (!math.isFinite(params.period0) or params.period0 < min_period0) {
            return error.InvalidPeriod0;
        }
        if (params.rms_length < min_rms_length) {
            return error.InvalidRmsLength;
        }

        const length_usize: usize = @intCast(params.rms_length);

        const bar_comp = params.bar_component orelse bar_component.default_bar_component;
        const quote_comp = params.quote_component orelse quote_component.default_quote_component;
        const trade_comp = params.trade_component orelse trade_component.default_trade_component;

        var mnemonic_storage: [mnemonic_buffer_size]u8 = undefined;
        const primary_mnemonic = try mnemonic(&mnemonic_storage, params);
        var description_storage: [description_buffer_size]u8 = undefined;
        const primary_description = std.fmt.bufPrint(
            &description_storage,
            "Jack and Jill {s}",
            .{primary_mnemonic},
        ) catch return error.MnemonicTooLong;

        var mnemonic_jill_storage: [mnemonic_buffer_size]u8 = undefined;
        const jill_mnemonic_text = try jillMnemonic(&mnemonic_jill_storage, params);
        var description_jill_storage: [description_buffer_size]u8 = undefined;
        const jill_description = std.fmt.bufPrint(
            &description_jill_storage,
            "Jack and Jill contra-adaptive smoother {s}",
            .{jill_mnemonic_text},
        ) catch return error.MnemonicTooLong;

        var mnemonic_osc_storage: [mnemonic_buffer_size]u8 = undefined;
        const osc_mnemonic_text = try oscMnemonic(&mnemonic_osc_storage, params);
        var description_osc_storage: [description_buffer_size]u8 = undefined;
        const osc_description = std.fmt.bufPrint(
            &description_osc_storage,
            "Jack and Jill oscillator {s}",
            .{osc_mnemonic_text},
        ) catch return error.MnemonicTooLong;

        var mnemonic_band_storage: [mnemonic_buffer_size]u8 = undefined;
        const band_mnemonic_text = try bandMnemonic(&mnemonic_band_storage, params);
        var description_band_storage: [description_buffer_size]u8 = undefined;
        const band_description = std.fmt.bufPrint(
            &description_band_storage,
            "Jack and Jill band {s}",
            .{band_mnemonic_text},
        ) catch return error.MnemonicTooLong;

        const jack_diff_ring = allocator.alloc(f64, length_usize) catch return error.OutOfMemory;
        errdefer allocator.free(jack_diff_ring);
        const jill_diff_ring = allocator.alloc(f64, length_usize) catch return error.OutOfMemory;
        @memset(jack_diff_ring, 0.0);
        @memset(jill_diff_ring, 0.0);

        return .{
            .allocator = allocator,
            .resolved = .{
                .period0 = params.period0,
                .rms_length = length_usize,
            },
            .jack_smoother = SuperSmoother.init(params.period0),
            .jill_smoother = SuperSmoother.init(params.period0),
            .jack_period = params.period0,
            .jill_period = params.period0,
            .jack_diff_ring = jack_diff_ring,
            .jill_diff_ring = jill_diff_ring,
            .last_output = unavailableOutput(),
            .bar_func = bar_component.componentValue(bar_comp),
            .quote_func = quote_component.componentValue(quote_comp),
            .trade_func = trade_component.componentValue(trade_comp),
            .mnemonic_storage = mnemonic_storage,
            .mnemonic_len = primary_mnemonic.len,
            .description_storage = description_storage,
            .description_len = primary_description.len,
            .mnemonic_jill_storage = mnemonic_jill_storage,
            .mnemonic_jill_len = jill_mnemonic_text.len,
            .description_jill_storage = description_jill_storage,
            .description_jill_len = jill_description.len,
            .mnemonic_osc_storage = mnemonic_osc_storage,
            .mnemonic_osc_len = osc_mnemonic_text.len,
            .description_osc_storage = description_osc_storage,
            .description_osc_len = osc_description.len,
            .mnemonic_band_storage = mnemonic_band_storage,
            .mnemonic_band_len = band_mnemonic_text.len,
            .description_band_storage = description_band_storage,
            .description_band_len = band_description.len,
        };
    }

    pub fn initDefault(allocator: std.mem.Allocator) Error!JackAndJill {
        return init(allocator, defaultParams());
    }

    pub fn deinit(self: *JackAndJill) void {
        self.allocator.free(self.jack_diff_ring);
        self.allocator.free(self.jill_diff_ring);
    }

    pub fn fixSlices(self: *JackAndJill) void {
        _ = self;
    }

    pub fn reset(self: *JackAndJill) void {
        self.jack_smoother.reset();
        self.jill_smoother.reset();
        self.samples_seen = 0;
        self.jack_period = self.resolved.period0;
        self.jill_period = self.resolved.period0;
        self.jack_rms = 0.0;
        self.jill_rms = 0.0;
        self.jack_roc = 0.0;
        self.jill_roc = 0.0;
        self.previous_jack = 0.0;
        self.previous_jill = 0.0;
        self.has_previous = false;
        @memset(self.jack_diff_ring, 0.0);
        @memset(self.jill_diff_ring, 0.0);
        self.ring_next = 0;
        self.diff_count = 0;
        self.last_output = unavailableOutput();
    }

    pub fn mnemonicText(self: *const JackAndJill) []const u8 {
        return self.mnemonic_storage[0..self.mnemonic_len];
    }

    pub fn descriptionText(self: *const JackAndJill) []const u8 {
        return self.description_storage[0..self.description_len];
    }

    pub fn parameters(self: *const JackAndJill) ResolvedParams {
        return self.resolved;
    }

    pub fn period0(self: *const JackAndJill) f64 {
        return self.resolved.period0;
    }

    pub fn rmsLength(self: *const JackAndJill) usize {
        return self.resolved.rms_length;
    }

    pub fn warmupBars(self: *const JackAndJill) usize {
        return self.resolved.rms_length;
    }

    pub fn samplesSeen(self: *const JackAndJill) usize {
        return self.samples_seen;
    }

    pub fn jackPeriod(self: *const JackAndJill) f64 {
        return self.jack_period;
    }

    pub fn jillPeriod(self: *const JackAndJill) f64 {
        return self.jill_period;
    }

    pub fn jack(self: *const JackAndJill) f64 {
        return self.last_output.jack;
    }

    pub fn jill(self: *const JackAndJill) f64 {
        return self.last_output.jill;
    }

    pub fn osc(self: *const JackAndJill) f64 {
        return self.last_output.osc;
    }

    pub fn output(self: *const JackAndJill) JackAndJillResult {
        return self.last_output;
    }

    pub fn state(self: *const JackAndJill) JackAndJillState {
        return .{
            .accepted_samples = self.samples_seen,
            .diff_count = self.diff_count,
            .jack_period = self.jack_period,
            .jill_period = self.jill_period,
            .jack_rms = self.jack_rms,
            .jill_rms = self.jill_rms,
            .jack_roc = self.jack_roc,
            .jill_roc = self.jill_roc,
        };
    }

    pub fn isPrimed(self: *const JackAndJill) bool {
        return self.diff_count >= self.resolved.rms_length;
    }

    pub fn getMetadata(self: *const JackAndJill, out: *Metadata) void {
        const primary_mnemonic = self.mnemonicText();
        const primary_description = self.descriptionText();
        const texts = [_]build_metadata_mod.OutputText{
            .{ .mnemonic = primary_mnemonic, .description = primary_description },
            .{
                .mnemonic = self.mnemonic_jill_storage[0..self.mnemonic_jill_len],
                .description = self.description_jill_storage[0..self.description_jill_len],
            },
            .{
                .mnemonic = self.mnemonic_osc_storage[0..self.mnemonic_osc_len],
                .description = self.description_osc_storage[0..self.description_osc_len],
            },
            .{
                .mnemonic = self.mnemonic_band_storage[0..self.mnemonic_band_len],
                .description = self.description_band_storage[0..self.description_band_len],
            },
        };
        build_metadata_mod.buildMetadata(
            out,
            .jack_and_jill,
            primary_mnemonic,
            primary_description,
            &texts,
        );
    }

    pub fn tryUpdate(self: *JackAndJill, sample: f64) Error!JackAndJillResult {
        if (math.isInf(sample)) {
            return error.InvalidSample;
        }
        if (math.isNan(sample)) {
            return unavailableOutput();
        }

        const jack_preview = self.jack_smoother.preview(sample, self.jack_period);
        const jill_preview = self.jill_smoother.preview(sample, self.jill_period);
        const jack_value = jack_preview.output;
        const jill_value = jill_preview.output;
        if (!math.isFinite(jack_value) or !math.isFinite(jill_value)) {
            return error.NumericOverflow;
        }

        if (!self.has_previous) {
            self.jack_smoother.commit(sample, jack_preview);
            self.jill_smoother.commit(sample, jill_preview);
            self.previous_jack = jack_value;
            self.previous_jill = jill_value;
            self.has_previous = true;
            self.samples_seen += 1;
            const unprimed = unavailableOutput();
            self.last_output = unprimed;
            return unprimed;
        }

        const jack_diff = jack_value - self.previous_jack;
        const jill_diff = jill_value - self.previous_jill;
        if (!math.isFinite(jack_diff) or !math.isFinite(jill_diff)) {
            return error.NumericOverflow;
        }

        const capacity = self.resolved.rms_length;
        const slot = self.ring_next;
        const prospective_diff_count = if (self.diff_count < capacity) self.diff_count + 1 else capacity;

        if (prospective_diff_count < capacity) {
            self.jack_smoother.commit(sample, jack_preview);
            self.jill_smoother.commit(sample, jill_preview);
            self.previous_jack = jack_value;
            self.previous_jill = jill_value;
            self.jack_diff_ring[slot] = jack_diff;
            self.jill_diff_ring[slot] = jill_diff;
            self.ring_next = (slot + 1) % capacity;
            self.diff_count = prospective_diff_count;
            self.samples_seen += 1;
            const unprimed = unavailableOutput();
            self.last_output = unprimed;
            return unprimed;
        }

        var jack_sum_sq: f64 = 0.0 + jack_diff * jack_diff;
        var jill_sum_sq: f64 = 0.0 + jill_diff * jill_diff;
        var offset: usize = 1;
        while (offset < capacity) : (offset += 1) {
            const ring_index = (slot + capacity - offset) % capacity;
            const jack_entry = self.jack_diff_ring[ring_index];
            const jill_entry = self.jill_diff_ring[ring_index];
            jack_sum_sq = jack_sum_sq + jack_entry * jack_entry;
            jill_sum_sq = jill_sum_sq + jill_entry * jill_entry;
        }
        if (!math.isFinite(jack_sum_sq) or !math.isFinite(jill_sum_sq)) {
            return error.NumericOverflow;
        }

        const capacity_f64: f64 = @floatFromInt(capacity);
        var next_jack_rms = self.jack_rms;
        if (jack_sum_sq != 0.0) {
            next_jack_rms = @sqrt(jack_sum_sq / capacity_f64);
        }
        var next_jill_rms = self.jill_rms;
        if (jill_sum_sq != 0.0) {
            next_jill_rms = @sqrt(jill_sum_sq / capacity_f64);
        }

        var next_jack_roc = self.jack_roc;
        if (next_jack_rms != 0.0) {
            next_jack_roc = @abs(jack_diff / next_jack_rms);
        }
        if (next_jack_roc > roc_ceiling) {
            next_jack_roc = roc_ceiling;
        }

        var next_jill_roc = self.jill_roc;
        if (next_jill_rms != 0.0) {
            next_jill_roc = @abs(jill_diff / next_jill_rms);
        }
        if (next_jill_roc > roc_ceiling) {
            next_jill_roc = roc_ceiling;
        }

        const jack_factor = 1.0 - period_feedback_weight * next_jack_roc;
        var next_jack_period = (self.resolved.period0 * jack_factor) * jack_factor;
        if (next_jack_period < min_period0) {
            next_jack_period = min_period0;
        }

        const jill_factor = 1.0 + period_feedback_weight * next_jill_roc;
        const next_jill_period = (self.resolved.period0 * jill_factor) * jill_factor;

        const osc_value = jack_value - jill_value;
        if (!math.isFinite(next_jack_period) or !math.isFinite(next_jill_period) or !math.isFinite(osc_value)) {
            return error.NumericOverflow;
        }

        self.jack_smoother.commit(sample, jack_preview);
        self.jill_smoother.commit(sample, jill_preview);
        self.previous_jack = jack_value;
        self.previous_jill = jill_value;
        self.jack_diff_ring[slot] = jack_diff;
        self.jill_diff_ring[slot] = jill_diff;
        self.ring_next = (slot + 1) % capacity;
        self.diff_count = prospective_diff_count;
        self.samples_seen += 1;
        self.jack_rms = next_jack_rms;
        self.jill_rms = next_jill_rms;
        self.jack_roc = next_jack_roc;
        self.jill_roc = next_jill_roc;
        self.jack_period = next_jack_period;
        self.jill_period = next_jill_period;

        const computed = JackAndJillResult{
            .jack = jack_value,
            .jill = jill_value,
            .osc = osc_value,
        };
        self.last_output = computed;
        return computed;
    }

    pub fn update(self: *JackAndJill, sample: f64) JackAndJillResult {
        return self.tryUpdate(sample) catch @panic("JackAndJill.update failed");
    }

    pub const updateSample = update;

    fn wrapEntity(time: i64, computed: JackAndJillResult) OutputArray {
        var arr = OutputArray{};
        arr.append(.{ .scalar = .{ .time = time, .value = computed.jack } });
        arr.append(.{ .scalar = .{ .time = time, .value = computed.jill } });
        arr.append(.{ .scalar = .{ .time = time, .value = computed.osc } });
        if (math.isNan(computed.jack) or math.isNan(computed.jill)) {
            arr.append(.{ .band = Band.empty(time) });
        } else {
            arr.append(.{ .band = Band.new(time, computed.jack, computed.jill) });
        }
        return arr;
    }

    pub fn updateScalar(self: *JackAndJill, sample: *const Scalar) OutputArray {
        return wrapEntity(sample.time, self.update(sample.value));
    }

    pub fn updateBar(self: *JackAndJill, sample: *const Bar) OutputArray {
        return wrapEntity(sample.time, self.update(self.bar_func(sample.*)));
    }

    pub fn updateQuote(self: *JackAndJill, sample: *const Quote) OutputArray {
        return wrapEntity(sample.time, self.update(self.quote_func(sample.*)));
    }

    pub fn updateTrade(self: *JackAndJill, sample: *const Trade) OutputArray {
        return wrapEntity(sample.time, self.update(self.trade_func(sample.*)));
    }

    pub fn indicator(self: *JackAndJill) indicator_mod.Indicator {
        return .{
            .ptr = @ptrCast(self),
            .vtable = &vtable,
        };
    }

    const vtable = indicator_mod.Indicator.GenVTable(JackAndJill);
};

const testing = std.testing;
const testdata = @import("testdata.zig");

const fixture_tolerance: f64 = 1e-9;
const oracle_tolerance: f64 = 1e-14;

fn expectCloseOrNan(actual: f64, expected: f64, tolerance: f64) !void {
    if (math.isNan(expected)) {
        try testing.expect(math.isNan(actual));
        return;
    }
    try testing.expect(!math.isNan(actual));
    const scale = @max(1.0, @abs(expected));
    try testing.expectApproxEqAbs(expected, actual, tolerance * scale);
}

fn chronologicalOracle(closes: [252]f64, period0_value: f64, rms_length_value: usize) [252]JackAndJillResult {
    var jack_history: [252]f64 = @splat(0.0);
    var jill_history: [252]f64 = @splat(0.0);
    var jack_diffs: [252]f64 = @splat(0.0);
    var jill_diffs: [252]f64 = @splat(0.0);
    var diff_len: usize = 0;

    var jack_period = period0_value;
    var jill_period = period0_value;
    var jack_rms: f64 = 0.0;
    var jill_rms: f64 = 0.0;
    var jack_roc: f64 = 0.0;
    var jill_roc: f64 = 0.0;

    var results: [252]JackAndJillResult = undefined;
    for (closes, 0..) |price, bar_index| {
        const jack_value: f64 = if (bar_index + 1 < 4) price else blk: {
            const coeffs = superSmootherCoefficients(jack_period);
            break :blk (coeffs.coeff_a0 * (price + closes[bar_index - 1]) + coeffs.coeff_c1 * jack_history[bar_index - 1]) -
                coeffs.coeff_c2 * jack_history[bar_index - 2];
        };
        const jill_value: f64 = if (bar_index + 1 < 4) price else blk: {
            const coeffs = superSmootherCoefficients(jill_period);
            break :blk (coeffs.coeff_a0 * (price + closes[bar_index - 1]) + coeffs.coeff_c1 * jill_history[bar_index - 1]) -
                coeffs.coeff_c2 * jill_history[bar_index - 2];
        };
        jack_history[bar_index] = jack_value;
        jill_history[bar_index] = jill_value;

        if (bar_index == 0) {
            results[bar_index] = unavailableOutput();
            continue;
        }

        const jack_diff = jack_value - jack_history[bar_index - 1];
        const jill_diff = jill_value - jill_history[bar_index - 1];
        jack_diffs[diff_len] = jack_diff;
        jill_diffs[diff_len] = jill_diff;
        diff_len += 1;

        if (diff_len < rms_length_value) {
            results[bar_index] = unavailableOutput();
            continue;
        }

        var jack_sum_sq: f64 = 0.0;
        var jill_sum_sq: f64 = 0.0;
        var offset: usize = 0;
        while (offset < rms_length_value) : (offset += 1) {
            const jd = jack_diffs[diff_len - 1 - offset];
            const ld = jill_diffs[diff_len - 1 - offset];
            jack_sum_sq = jack_sum_sq + jd * jd;
            jill_sum_sq = jill_sum_sq + ld * ld;
        }
        const rms_len_f64: f64 = @floatFromInt(rms_length_value);
        if (jack_sum_sq != 0.0) jack_rms = @sqrt(jack_sum_sq / rms_len_f64);
        if (jill_sum_sq != 0.0) jill_rms = @sqrt(jill_sum_sq / rms_len_f64);
        if (jack_rms != 0.0) jack_roc = @abs(jack_diff / jack_rms);
        if (jack_roc > 2.0) jack_roc = 2.0;
        if (jill_rms != 0.0) jill_roc = @abs(jill_diff / jill_rms);
        if (jill_roc > 2.0) jill_roc = 2.0;

        const jack_factor = 1.0 - 0.5 * jack_roc;
        jack_period = @max(2.0, (period0_value * jack_factor) * jack_factor);
        const jill_factor = 1.0 + 0.5 * jill_roc;
        jill_period = (period0_value * jill_factor) * jill_factor;

        results[bar_index] = .{
            .jack = jack_value,
            .jill = jill_value,
            .osc = jack_value - jill_value,
        };
    }
    return results;
}

const ReferenceCase = struct {
    params: JackAndJillParams,
    expected_jack: [252]f64,
    expected_jill: [252]f64,
    expected_osc: [252]f64,
};

test "jack and jill matches all twenty reference cases" {
    const closes = testdata.testInput();
    const cases = [_]ReferenceCase{
        .{ .params = .{ .period0 = 20, .rms_length = 81 }, .expected_jack = testdata.expectedP20_R81_JACK(), .expected_jill = testdata.expectedP20_R81_JILL(), .expected_osc = testdata.expectedP20_R81_OSC() },
        .{ .params = .{ .period0 = 2, .rms_length = 81 }, .expected_jack = testdata.expectedP2_R81_JACK(), .expected_jill = testdata.expectedP2_R81_JILL(), .expected_osc = testdata.expectedP2_R81_OSC() },
        .{ .params = .{ .period0 = 4, .rms_length = 81 }, .expected_jack = testdata.expectedP4_R81_JACK(), .expected_jill = testdata.expectedP4_R81_JILL(), .expected_osc = testdata.expectedP4_R81_OSC() },
        .{ .params = .{ .period0 = 7.5, .rms_length = 15 }, .expected_jack = testdata.expectedP7_5_R15_JACK(), .expected_jill = testdata.expectedP7_5_R15_JILL(), .expected_osc = testdata.expectedP7_5_R15_OSC() },
        .{ .params = .{ .period0 = 10, .rms_length = 81 }, .expected_jack = testdata.expectedP10_R81_JACK(), .expected_jill = testdata.expectedP10_R81_JILL(), .expected_osc = testdata.expectedP10_R81_OSC() },
        .{ .params = .{ .period0 = 12, .rms_length = 81 }, .expected_jack = testdata.expectedP12_R81_JACK(), .expected_jill = testdata.expectedP12_R81_JILL(), .expected_osc = testdata.expectedP12_R81_OSC() },
        .{ .params = .{ .period0 = 12.5, .rms_length = 81 }, .expected_jack = testdata.expectedP12_5_R81_JACK(), .expected_jill = testdata.expectedP12_5_R81_JILL(), .expected_osc = testdata.expectedP12_5_R81_OSC() },
        .{ .params = .{ .period0 = 14, .rms_length = 20 }, .expected_jack = testdata.expectedP14_R20_JACK(), .expected_jill = testdata.expectedP14_R20_JILL(), .expected_osc = testdata.expectedP14_R20_OSC() },
        .{ .params = .{ .period0 = 30, .rms_length = 81 }, .expected_jack = testdata.expectedP30_R81_JACK(), .expected_jill = testdata.expectedP30_R81_JILL(), .expected_osc = testdata.expectedP30_R81_OSC() },
        .{ .params = .{ .period0 = 40, .rms_length = 81 }, .expected_jack = testdata.expectedP40_R81_JACK(), .expected_jill = testdata.expectedP40_R81_JILL(), .expected_osc = testdata.expectedP40_R81_OSC() },
        .{ .params = .{ .period0 = 60, .rms_length = 81 }, .expected_jack = testdata.expectedP60_R81_JACK(), .expected_jill = testdata.expectedP60_R81_JILL(), .expected_osc = testdata.expectedP60_R81_OSC() },
        .{ .params = .{ .period0 = 120, .rms_length = 81 }, .expected_jack = testdata.expectedP120_R81_JACK(), .expected_jill = testdata.expectedP120_R81_JILL(), .expected_osc = testdata.expectedP120_R81_OSC() },
        .{ .params = .{ .period0 = 20, .rms_length = 1 }, .expected_jack = testdata.expectedP20_R1_JACK(), .expected_jill = testdata.expectedP20_R1_JILL(), .expected_osc = testdata.expectedP20_R1_OSC() },
        .{ .params = .{ .period0 = 20, .rms_length = 2 }, .expected_jack = testdata.expectedP20_R2_JACK(), .expected_jill = testdata.expectedP20_R2_JILL(), .expected_osc = testdata.expectedP20_R2_OSC() },
        .{ .params = .{ .period0 = 20, .rms_length = 10 }, .expected_jack = testdata.expectedP20_R10_JACK(), .expected_jill = testdata.expectedP20_R10_JILL(), .expected_osc = testdata.expectedP20_R10_OSC() },
        .{ .params = .{ .period0 = 20, .rms_length = 20 }, .expected_jack = testdata.expectedP20_R20_JACK(), .expected_jill = testdata.expectedP20_R20_JILL(), .expected_osc = testdata.expectedP20_R20_OSC() },
        .{ .params = .{ .period0 = 20, .rms_length = 50 }, .expected_jack = testdata.expectedP20_R50_JACK(), .expected_jill = testdata.expectedP20_R50_JILL(), .expected_osc = testdata.expectedP20_R50_OSC() },
        .{ .params = .{ .period0 = 20, .rms_length = 120 }, .expected_jack = testdata.expectedP20_R120_JACK(), .expected_jill = testdata.expectedP20_R120_JILL(), .expected_osc = testdata.expectedP20_R120_OSC() },
        .{ .params = .{ .period0 = 20, .rms_length = 251 }, .expected_jack = testdata.expectedP20_R251_JACK(), .expected_jill = testdata.expectedP20_R251_JILL(), .expected_osc = testdata.expectedP20_R251_OSC() },
        .{ .params = .{ .period0 = 20, .rms_length = 252 }, .expected_jack = testdata.expectedP20_R252_JACK(), .expected_jill = testdata.expectedP20_R252_JILL(), .expected_osc = testdata.expectedP20_R252_OSC() },
    };

    for (cases) |case_item| {
        var instance = try JackAndJill.init(testing.allocator, case_item.params);
        defer instance.deinit();

        const rms_len_usize: usize = @intCast(case_item.params.rms_length);
        try testing.expectEqual(rms_len_usize, instance.warmupBars());
        const oracle = chronologicalOracle(closes, case_item.params.period0, rms_len_usize);

        for (closes, 0..) |close_price, bar_index| {
            const computed = try instance.tryUpdate(close_price);
            try expectCloseOrNan(computed.jack, case_item.expected_jack[bar_index], fixture_tolerance);
            try expectCloseOrNan(computed.jill, case_item.expected_jill[bar_index], fixture_tolerance);
            try expectCloseOrNan(computed.osc, case_item.expected_osc[bar_index], fixture_tolerance);
            try expectCloseOrNan(computed.jack, oracle[bar_index].jack, oracle_tolerance);
            try expectCloseOrNan(computed.jill, oracle[bar_index].jill, oracle_tolerance);
            try expectCloseOrNan(computed.osc, oracle[bar_index].osc, oracle_tolerance);
            try testing.expectEqual(bar_index >= rms_len_usize, instance.isPrimed());
        }
    }
}

test "jack and jill metadata descriptor entity updates and state safety" {
    var instance = try JackAndJill.initDefault(testing.allocator);
    defer instance.deinit();

    var meta: Metadata = undefined;
    instance.getMetadata(&meta);
    try testing.expectEqualStrings("jnj(20, 81)", meta.mnemonic);
    try testing.expectEqualStrings("Jack and Jill jnj(20, 81)", meta.description);
    try testing.expectEqual(@as(usize, 4), meta.outputs_len);
    try testing.expectEqual(@as(u8, @intFromEnum(JackAndJillOutput.jack)), meta.outputs_buf[0].kind);
    try testing.expectEqual(shape_mod.Shape.scalar, meta.outputs_buf[0].shape);
    try testing.expectEqual(@as(u8, @intFromEnum(JackAndJillOutput.jill)), meta.outputs_buf[1].kind);
    try testing.expectEqualStrings("Jack and Jill contra-adaptive smoother jnj-jill(20, 81)", meta.outputs_buf[1].description);
    try testing.expectEqual(@as(u8, @intFromEnum(JackAndJillOutput.osc)), meta.outputs_buf[2].kind);
    try testing.expectEqualStrings("Jack and Jill oscillator jnj-osc(20, 81)", meta.outputs_buf[2].description);
    try testing.expectEqual(@as(u8, @intFromEnum(JackAndJillOutput.band)), meta.outputs_buf[3].kind);
    try testing.expectEqual(shape_mod.Shape.band, meta.outputs_buf[3].shape);
    try testing.expectEqualStrings("Jack and Jill band jnj-band(20, 81)", meta.outputs_buf[3].description);

    const desc = descriptor_mod.descriptorOf(.jack_and_jill).?;
    try testing.expectEqualStrings("John Ehlers", desc.family);
    try testing.expectEqual(adaptivity_mod.Adaptivity.adaptive, desc.adaptivity);
    try testing.expectEqual(input_requirement_mod.InputRequirement.scalar_input, desc.input_requirement);
    try testing.expectEqual(volume_usage_mod.VolumeUsage.no_volume, desc.volume_usage);
    try testing.expectEqual(role_mod.Role.smoother, desc.outputs[0].role);
    try testing.expectEqual(pane_mod.Pane.price, desc.outputs[0].pane);
    try testing.expectEqual(role_mod.Role.oscillator, desc.outputs[2].role);
    try testing.expectEqual(pane_mod.Pane.own, desc.outputs[2].pane);
    try testing.expectEqual(role_mod.Role.envelope, desc.outputs[3].role);
    try testing.expectEqual(pane_mod.Pane.price, desc.outputs[3].pane);

    const closes = testdata.testInput();
    const opens = testdata.testOpen();
    const highs = testdata.testHigh();
    const lows = testdata.testLow();

    var short_ind = try JackAndJill.init(testing.allocator, .{ .period0 = 7.5, .rms_length = 15 });
    defer short_ind.deinit();
    const iface = short_ind.indicator();

    var bar_index: usize = 0;
    while (bar_index < 30) : (bar_index += 1) {
        const bar_sample = Bar{
            .time = @intCast(bar_index),
            .open = opens[bar_index],
            .high = highs[bar_index],
            .low = lows[bar_index],
            .close = closes[bar_index],
            .volume = 1000.0,
        };
        const out_arr = iface.updateBar(&bar_sample);
        try testing.expectEqual(@as(usize, 4), out_arr.len);
        const band_item = out_arr.values[3].band;
        if (bar_index < 15) {
            try testing.expect(band_item.isEmpty());
        } else {
            try testing.expect(!band_item.isEmpty());
            try testing.expect(band_item.lower <= band_item.upper);
        }
    }

    const snap = short_ind.state();
    const nan_out = try short_ind.tryUpdate(math.nan(f64));
    try testing.expect(math.isNan(nan_out.jack));
    try testing.expectEqual(snap, short_ind.state());

    try testing.expectError(error.InvalidSample, short_ind.tryUpdate(math.inf(f64)));
    try testing.expectEqual(snap, short_ind.state());

    var overflow_ind = try JackAndJill.init(testing.allocator, .{ .period0 = 20, .rms_length = 1 });
    defer overflow_ind.deinit();
    _ = try overflow_ind.tryUpdate(1e200);
    const overflow_snap = overflow_ind.state();
    try testing.expectError(error.NumericOverflow, overflow_ind.tryUpdate(-1e200));
    try testing.expectEqual(overflow_snap, overflow_ind.state());

    try testing.expectError(error.InvalidPeriod0, JackAndJill.init(testing.allocator, .{ .period0 = 1.9 }));
    try testing.expectError(error.InvalidRmsLength, JackAndJill.init(testing.allocator, .{ .rms_length = 0 }));
}
