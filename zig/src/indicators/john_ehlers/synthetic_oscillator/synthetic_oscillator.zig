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
const line_indicator_mod = @import("../../core/line_indicator.zig");
const metadata_mod = @import("../../core/metadata.zig");
const shape_mod = @import("../../core/outputs/shape.zig");
const pane_mod = @import("../../core/pane.zig");
const role_mod = @import("../../core/role.zig");
const volume_usage_mod = @import("../../core/volume_usage.zig");

const OutputArray = indicator_mod.OutputArray;
const LineIndicator = line_indicator_mod.LineIndicator;
const Identifier = identifier_mod.Identifier;
const Metadata = metadata_mod.Metadata;

const min_period: f64 = 1.0;
const hann_length: usize = 12;
const rms_length: usize = 100;
const warmup_bars: usize = (hann_length - 1) + (rms_length - 1);
const two_pi: f64 = 2.0 * math.pi;
const degrees_to_radians: f64 = math.pi / 180.0;
const mnemonic_buffer_size: usize = 64;
const description_buffer_size: usize = 128;

pub const SyntheticOscillatorOutput = enum(u8) {
    value = 1,
};

pub const SyntheticOscillatorParams = struct {
    lower_bound: f64 = 15.0,
    upper_bound: f64 = 25.0,
    length: usize = 4,
    bar_component: ?bar_component.BarComponent = null,
    quote_component: ?quote_component.QuoteComponent = null,
    trade_component: ?trade_component.TradeComponent = null,
};

pub const Params = SyntheticOscillatorParams;

pub fn defaultParams() SyntheticOscillatorParams {
    return .{};
}

pub const Error = error{
    InvalidBounds,
    InvalidLength,
    InvalidSample,
    NumericOverflow,
    MnemonicTooLong,
};

const BiquadKind = enum(u8) {
    highpass,
    supersmoother,
    ultimatesmoother,
};

const BiquadCoefficients = struct {
    b: f64,
    square: f64,
    gain: f64,
    kind: BiquadKind,
};

const BiquadState = struct {
    count: usize = 0,
    price_1: f64 = 0.0,
    price_2: f64 = 0.0,
    output_1: f64 = 0.0,
    output_2: f64 = 0.0,
};

const RmsPreview = struct {
    rms_value: f64,
    primed: bool,
    write_square: f64,
    next_count: usize,
    next_index: usize,
    next_last_rms: f64,
};

pub const SyntheticOscillatorState = struct {
    hann: f64,
    highpass: f64,
    lowpass: f64,
    real: f64,
    roc: f64,
    imag: f64,
    denominator: f64,
    dominant_cycle: f64,
    bandpass: f64,
    phase_degrees: f64,
    synth: f64,
};

pub const ResolvedParams = struct {
    lower_bound: f64,
    upper_bound: f64,
    length: usize,
};

fn normalizeZero(number: f64) f64 {
    return if (number == 0.0) 0.0 else number;
}

fn toRadians(degrees: f64) f64 {
    return degrees * degrees_to_radians;
}

fn makeBiquadCoefficients(period: f64, kind: BiquadKind) Error!BiquadCoefficients {
    const theta = @sqrt(@as(f64, 2.0)) * math.pi / period;
    const radius = @exp(-theta);
    const b = 2.0 * radius * @cos(theta);
    const square = radius * radius;
    const gain: f64 = if (kind == .supersmoother)
        (1.0 - b + square) / 2.0
    else
        (1.0 + b + square) / 4.0;
    if (!math.isFinite(b) or !math.isFinite(square) or !math.isFinite(gain)) {
        return error.InvalidBounds;
    }
    return .{
        .b = b,
        .square = square,
        .gain = gain,
        .kind = kind,
    };
}

fn stepBiquad(
    coefficients: BiquadCoefficients,
    current_state: BiquadState,
    price: f64,
) Error!struct { output: f64, next_state: BiquadState } {
    if (!math.isFinite(price)) {
        return error.NumericOverflow;
    }

    const output: f64 = if (current_state.count < 3)
        (if (coefficients.kind == .highpass) 0.0 else price)
    else switch (coefficients.kind) {
        .highpass => coefficients.gain * (price - 2.0 * current_state.price_1 + current_state.price_2) +
            coefficients.b * current_state.output_1 -
            coefficients.square * current_state.output_2,
        .supersmoother => coefficients.gain * (price + current_state.price_1) +
            coefficients.b * current_state.output_1 -
            coefficients.square * current_state.output_2,
        .ultimatesmoother => (1.0 - coefficients.gain) * price +
            (2.0 * coefficients.gain - coefficients.b) * current_state.price_1 -
            (coefficients.gain - coefficients.square) * current_state.price_2 +
            coefficients.b * current_state.output_1 -
            coefficients.square * current_state.output_2,
    };

    if (!math.isFinite(output)) {
        return error.NumericOverflow;
    }

    return .{
        .output = output,
        .next_state = .{
            .count = current_state.count + 1,
            .price_1 = price,
            .price_2 = current_state.price_1,
            .output_1 = output,
            .output_2 = current_state.output_1,
        },
    };
}

fn previewRms(
    squares: *const [rms_length]f64,
    count: usize,
    next_index: usize,
    last_rms: f64,
    sample: f64,
) Error!RmsPreview {
    if (!math.isFinite(sample)) {
        return error.NumericOverflow;
    }
    const square = sample * sample;
    if (!math.isFinite(square)) {
        return error.NumericOverflow;
    }

    const updated_count: usize = if (count < rms_length) count + 1 else rms_length;
    const updated_next = (next_index + 1) % rms_length;
    if (updated_count < rms_length) {
        return .{
            .rms_value = math.nan(f64),
            .primed = false,
            .write_square = square,
            .next_count = updated_count,
            .next_index = updated_next,
            .next_last_rms = last_rms,
        };
    }

    var total: f64 = 0.0;
    for (0..rms_length) |lag| {
        const term: f64 = if (lag == 0)
            square
        else
            squares[(updated_next + rms_length - 1 - lag) % rms_length];
        total += term;
    }
    if (!math.isFinite(total)) {
        return error.NumericOverflow;
    }

    const updated_last_rms: f64 = if (total != 0.0)
        @sqrt(total / @as(f64, @floatFromInt(rms_length)))
    else
        last_rms;

    return .{
        .rms_value = updated_last_rms,
        .primed = true,
        .write_square = square,
        .next_count = updated_count,
        .next_index = updated_next,
        .next_last_rms = updated_last_rms,
    };
}

fn initialSnapshotState() SyntheticOscillatorState {
    return .{
        .hann = math.nan(f64),
        .highpass = math.nan(f64),
        .lowpass = math.nan(f64),
        .real = 0.0,
        .roc = 0.0,
        .imag = 0.0,
        .denominator = 0.0,
        .dominant_cycle = 0.0,
        .bandpass = 0.0,
        .phase_degrees = 0.0,
        .synth = 0.0,
    };
}

pub fn mnemonic(storage: []u8, params: SyntheticOscillatorParams) Error![]const u8 {
    var triple_storage: [64]u8 = undefined;
    const suffix = component_triple_mnemonic_mod.componentTripleMnemonic(
        &triple_storage,
        params.bar_component orelse bar_component.default_bar_component,
        params.quote_component orelse quote_component.default_quote_component,
        params.trade_component orelse trade_component.default_trade_component,
    );
    return std.fmt.bufPrint(storage, "syosc({d}, {d}, {d}{s})", .{
        normalizeZero(params.lower_bound),
        normalizeZero(params.upper_bound),
        params.length,
        suffix,
    }) catch return error.MnemonicTooLong;
}

pub const formatMnemonic = mnemonic;

pub const SyntheticOscillator = struct {
    line: LineIndicator,
    resolved: ResolvedParams,
    midpoint_value: f64,

    hann_weights: [hann_length]f64,
    hann_coefficient: f64,

    measurement_hp_coeffs: BiquadCoefficients,
    measurement_lp_coeffs: BiquadCoefficients,
    timing_hp_coeffs: BiquadCoefficients,
    timing_lp_coeffs: BiquadCoefficients,

    hann_prices: [hann_length]f64 = @splat(0.0),
    hann_count: usize = 0,
    hann_next: usize = 0,

    measurement_hp_state: BiquadState = .{},
    measurement_lp_state: BiquadState = .{},
    timing_hp_state: BiquadState = .{},
    timing_lp_state: BiquadState = .{},

    rms_real_squares: [rms_length]f64 = @splat(0.0),
    rms_real_count: usize = 0,
    rms_real_next: usize = 0,
    rms_real_last: f64 = 0.0,

    rms_imag_squares: [rms_length]f64 = @splat(0.0),
    rms_imag_count: usize = 0,
    rms_imag_next: usize = 0,
    rms_imag_last: f64 = 0.0,

    samples_seen: usize = 0,
    real_value: f64 = 0.0,
    imag_value: f64 = 0.0,
    dominant_cycle_value: f64 = 0.0,
    bandpass_value: f64 = 0.0,
    phase_value: f64 = 0.0,
    synth_value: f64 = 0.0,
    current_value: f64 = math.nan(f64),
    snapshot_state: SyntheticOscillatorState,

    mnemonic_storage: [mnemonic_buffer_size]u8 = undefined,
    mnemonic_len: usize = 0,
    description_storage: [description_buffer_size]u8 = undefined,
    description_len: usize = 0,

    pub fn init(params: SyntheticOscillatorParams) Error!SyntheticOscillator {
        if (!math.isFinite(params.lower_bound) or params.lower_bound < min_period) {
            return error.InvalidBounds;
        }
        if (!math.isFinite(params.upper_bound) or params.upper_bound < min_period) {
            return error.InvalidBounds;
        }
        if (params.lower_bound > params.upper_bound) {
            return error.InvalidBounds;
        }
        if (params.length < 1) {
            return error.InvalidLength;
        }

        const product = params.lower_bound * params.upper_bound;
        if (!math.isFinite(product)) {
            return error.InvalidBounds;
        }
        const midpoint_value = @sqrt(product);

        var hann_weights: [hann_length]f64 = undefined;
        var hann_coefficient: f64 = 0.0;
        for (1..hann_length + 1) |step| {
            const weight = 1.0 - @cos(toRadians(
                360.0 * @as(f64, @floatFromInt(step)) / @as(f64, @floatFromInt(hann_length + 1)),
            ));
            hann_weights[step - 1] = weight;
            hann_coefficient += weight;
        }

        const measurement_hp_coeffs = try makeBiquadCoefficients(params.upper_bound, .highpass);
        const measurement_lp_coeffs = try makeBiquadCoefficients(params.lower_bound, .supersmoother);
        const timing_hp_coeffs = try makeBiquadCoefficients(midpoint_value, .highpass);
        const timing_lp_coeffs = try makeBiquadCoefficients(midpoint_value, .ultimatesmoother);

        var mnemonic_storage: [mnemonic_buffer_size]u8 = undefined;
        const mnemonic_slice = try mnemonic(&mnemonic_storage, params);
        const mnemonic_len = mnemonic_slice.len;

        var description_storage: [description_buffer_size]u8 = undefined;
        const description_slice = std.fmt.bufPrint(
            &description_storage,
            "Synthetic Oscillator {s}",
            .{mnemonic_slice},
        ) catch return error.MnemonicTooLong;
        const description_len = description_slice.len;

        return .{
            .line = LineIndicator.new(
                mnemonic_storage[0..mnemonic_len],
                description_storage[0..description_len],
                params.bar_component,
                params.quote_component,
                params.trade_component,
            ),
            .resolved = .{
                .lower_bound = params.lower_bound,
                .upper_bound = params.upper_bound,
                .length = params.length,
            },
            .midpoint_value = midpoint_value,
            .hann_weights = hann_weights,
            .hann_coefficient = hann_coefficient,
            .measurement_hp_coeffs = measurement_hp_coeffs,
            .measurement_lp_coeffs = measurement_lp_coeffs,
            .timing_hp_coeffs = timing_hp_coeffs,
            .timing_lp_coeffs = timing_lp_coeffs,
            .snapshot_state = initialSnapshotState(),
            .mnemonic_storage = mnemonic_storage,
            .mnemonic_len = mnemonic_len,
            .description_storage = description_storage,
            .description_len = description_len,
        };
    }

    pub fn initDefault() Error!SyntheticOscillator {
        return init(defaultParams());
    }

    pub fn deinit(self: *SyntheticOscillator) void {
        _ = self;
    }

    pub fn fixSlices(self: *SyntheticOscillator) void {
        self.line.mnemonic = self.mnemonic_storage[0..self.mnemonic_len];
        self.line.description = self.description_storage[0..self.description_len];
    }

    pub fn reset(self: *SyntheticOscillator) void {
        self.hann_prices = @splat(0.0);
        self.hann_count = 0;
        self.hann_next = 0;

        self.measurement_hp_state = .{};
        self.measurement_lp_state = .{};
        self.timing_hp_state = .{};
        self.timing_lp_state = .{};

        self.rms_real_squares = @splat(0.0);
        self.rms_real_count = 0;
        self.rms_real_next = 0;
        self.rms_real_last = 0.0;

        self.rms_imag_squares = @splat(0.0);
        self.rms_imag_count = 0;
        self.rms_imag_next = 0;
        self.rms_imag_last = 0.0;

        self.samples_seen = 0;
        self.real_value = 0.0;
        self.imag_value = 0.0;
        self.dominant_cycle_value = 0.0;
        self.bandpass_value = 0.0;
        self.phase_value = 0.0;
        self.synth_value = 0.0;
        self.current_value = math.nan(f64);
        self.snapshot_state = initialSnapshotState();
    }

    pub fn mnemonicText(self: *const SyntheticOscillator) []const u8 {
        return self.mnemonic_storage[0..self.mnemonic_len];
    }

    pub fn descriptionText(self: *const SyntheticOscillator) []const u8 {
        return self.description_storage[0..self.description_len];
    }

    pub fn parameters(self: *const SyntheticOscillator) ResolvedParams {
        return self.resolved;
    }

    pub fn lowerBound(self: *const SyntheticOscillator) f64 {
        return self.resolved.lower_bound;
    }

    pub fn upperBound(self: *const SyntheticOscillator) f64 {
        return self.resolved.upper_bound;
    }

    pub fn length(self: *const SyntheticOscillator) usize {
        return self.resolved.length;
    }

    pub fn midpoint(self: *const SyntheticOscillator) f64 {
        return self.midpoint_value;
    }

    pub fn warmupBars(self: *const SyntheticOscillator) usize {
        _ = self;
        return warmup_bars;
    }

    pub fn samplesSeen(self: *const SyntheticOscillator) usize {
        return self.samples_seen;
    }

    pub fn value(self: *const SyntheticOscillator) f64 {
        return self.current_value;
    }

    pub fn isPrimed(self: *const SyntheticOscillator) bool {
        return self.rms_real_count == rms_length and self.rms_imag_count == rms_length;
    }

    pub fn state(self: *const SyntheticOscillator) SyntheticOscillatorState {
        return self.snapshot_state;
    }

    pub fn getMetadata(self: *const SyntheticOscillator, out: *Metadata) void {
        const mnem = self.mnemonicText();
        const desc = self.descriptionText();
        build_metadata_mod.buildMetadata(
            out,
            .synthetic_oscillator,
            mnem,
            desc,
            &[_]build_metadata_mod.OutputText{
                .{ .mnemonic = mnem, .description = desc },
            },
        );
    }

    pub fn tryUpdate(self: *SyntheticOscillator, sample: f64) Error!f64 {
        if (math.isInf(sample)) {
            return error.InvalidSample;
        }
        if (math.isNan(sample)) {
            return math.nan(f64);
        }

        const old_real = self.real_value;
        const old_imag = self.imag_value;
        const old_bandpass = self.bandpass_value;
        const old_synth = self.synth_value;

        const hann_write_index = self.hann_next;
        const next_hann_count: usize = if (self.hann_count < hann_length) self.hann_count + 1 else hann_length;
        const next_hann_next = (hann_write_index + 1) % hann_length;
        const hann_primed = next_hann_count == hann_length;

        var hann_value: f64 = math.nan(f64);
        if (hann_primed) {
            var hann_sum: f64 = 0.0;
            for (0..hann_length) |lag| {
                const term: f64 = if (lag == 0)
                    sample
                else
                    self.hann_prices[(next_hann_next + hann_length - 1 - lag) % hann_length];
                const product = self.hann_weights[lag] * term;
                if (!math.isFinite(product)) {
                    return error.NumericOverflow;
                }
                hann_sum += product;
            }
            if (!math.isFinite(hann_sum)) {
                return error.NumericOverflow;
            }
            hann_value = hann_sum / self.hann_coefficient;
            if (!math.isFinite(hann_value)) {
                return error.NumericOverflow;
            }
        }

        var highpass_value: f64 = math.nan(f64);
        var lowpass_value: f64 = math.nan(f64);
        var next_measurement_hp = self.measurement_hp_state;
        var next_measurement_lp = self.measurement_lp_state;
        var next_real = old_real;
        var rms_real_preview: ?RmsPreview = null;

        if (hann_primed) {
            const hp_step = try stepBiquad(self.measurement_hp_coeffs, self.measurement_hp_state, hann_value);
            highpass_value = hp_step.output;
            next_measurement_hp = hp_step.next_state;

            const lp_step = try stepBiquad(self.measurement_lp_coeffs, self.measurement_lp_state, highpass_value);
            lowpass_value = lp_step.output;
            next_measurement_lp = lp_step.next_state;

            const preview = try previewRms(
                &self.rms_real_squares,
                self.rms_real_count,
                self.rms_real_next,
                self.rms_real_last,
                lowpass_value,
            );
            rms_real_preview = preview;
            if (preview.primed and preview.rms_value != 0.0) {
                next_real = lowpass_value / preview.rms_value;
                if (!math.isFinite(next_real)) {
                    return error.NumericOverflow;
                }
            }
        }

        const roc = next_real - old_real;
        if (!math.isFinite(roc)) {
            return error.NumericOverflow;
        }

        const rms_imag_preview = try previewRms(
            &self.rms_imag_squares,
            self.rms_imag_count,
            self.rms_imag_next,
            self.rms_imag_last,
            roc,
        );
        var next_imag = old_imag;
        if (rms_imag_preview.primed and rms_imag_preview.rms_value != 0.0) {
            next_imag = roc / rms_imag_preview.rms_value;
            if (!math.isFinite(next_imag)) {
                return error.NumericOverflow;
            }
        }

        const denominator = (next_real - old_real) * next_imag - (next_imag - old_imag) * next_real;
        if (!math.isFinite(denominator)) {
            return error.NumericOverflow;
        }

        var next_dominant_cycle = self.dominant_cycle_value;
        if (denominator != 0.0) {
            const energy = next_real * next_real + next_imag * next_imag;
            if (!math.isFinite(energy)) {
                return error.NumericOverflow;
            }
            next_dominant_cycle = two_pi * energy / denominator;
            if (math.isNan(next_dominant_cycle)) {
                return error.NumericOverflow;
            }
        }
        if (next_dominant_cycle < self.resolved.lower_bound) {
            next_dominant_cycle = self.resolved.lower_bound;
        }
        if (next_dominant_cycle > self.resolved.upper_bound) {
            next_dominant_cycle = self.resolved.upper_bound;
        }

        const timing_hp_step = try stepBiquad(self.timing_hp_coeffs, self.timing_hp_state, sample);
        const timing_lp_step = try stepBiquad(self.timing_lp_coeffs, self.timing_lp_state, timing_hp_step.output);
        const bandpass_out = timing_lp_step.output;

        var next_phase = self.phase_value + 360.0 / next_dominant_cycle;
        if (!math.isFinite(next_phase)) {
            return error.NumericOverflow;
        }
        if (bandpass_out > 0.0 and old_bandpass <= 0.0) {
            next_phase = 180.0 / next_dominant_cycle;
        }
        if (bandpass_out < 0.0 and old_bandpass >= 0.0) {
            next_phase = 180.0 + 180.0 / next_dominant_cycle;
        }

        var synth_out = @sin(toRadians(next_phase));
        if (next_phase > 0.0 and next_phase < 90.0 and synth_out < old_synth) {
            synth_out = old_synth;
        }
        if (next_phase > 180.0 and next_phase < 270.0 and synth_out > old_synth) {
            synth_out = old_synth;
        }

        // Commit all stages atomically after every arithmetic check succeeds.
        self.hann_prices[hann_write_index] = sample;
        self.hann_count = next_hann_count;
        self.hann_next = next_hann_next;

        self.measurement_hp_state = next_measurement_hp;
        self.measurement_lp_state = next_measurement_lp;
        if (rms_real_preview) |real_commit| {
            self.rms_real_squares[self.rms_real_next] = real_commit.write_square;
            self.rms_real_count = real_commit.next_count;
            self.rms_real_next = real_commit.next_index;
            self.rms_real_last = real_commit.next_last_rms;
        }

        self.rms_imag_squares[self.rms_imag_next] = rms_imag_preview.write_square;
        self.rms_imag_count = rms_imag_preview.next_count;
        self.rms_imag_next = rms_imag_preview.next_index;
        self.rms_imag_last = rms_imag_preview.next_last_rms;

        self.timing_hp_state = timing_hp_step.next_state;
        self.timing_lp_state = timing_lp_step.next_state;

        self.real_value = next_real;
        self.imag_value = next_imag;
        self.dominant_cycle_value = next_dominant_cycle;
        self.bandpass_value = bandpass_out;
        self.phase_value = next_phase;
        self.synth_value = synth_out;
        self.samples_seen += 1;

        self.snapshot_state = .{
            .hann = hann_value,
            .highpass = highpass_value,
            .lowpass = lowpass_value,
            .real = next_real,
            .roc = roc,
            .imag = next_imag,
            .denominator = denominator,
            .dominant_cycle = next_dominant_cycle,
            .bandpass = bandpass_out,
            .phase_degrees = next_phase,
            .synth = synth_out,
        };

        const published: f64 = if (self.isPrimed()) synth_out else math.nan(f64);
        self.current_value = published;
        return published;
    }

    pub fn update(self: *SyntheticOscillator, sample: f64) f64 {
        return self.tryUpdate(sample) catch @panic("SyntheticOscillator.update: sample must be finite or NaN without overflow");
    }

    pub fn updateScalar(self: *SyntheticOscillator, sample: *const Scalar) OutputArray {
        const computed = self.update(sample.value);
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateBar(self: *SyntheticOscillator, sample: *const Bar) OutputArray {
        const computed = self.update(self.line.extractBar(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateQuote(self: *SyntheticOscillator, sample: *const Quote) OutputArray {
        const computed = self.update(self.line.extractQuote(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn updateTrade(self: *SyntheticOscillator, sample: *const Trade) OutputArray {
        const computed = self.update(self.line.extractTrade(sample));
        return LineIndicator.wrapScalar(sample.time, computed);
    }

    pub fn indicator(self: *SyntheticOscillator) indicator_mod.Indicator {
        return .{
            .ptr = @ptrCast(self),
            .vtable = &vtable,
        };
    }

    const vtable = indicator_mod.Indicator.GenVTable(SyntheticOscillator);
};

const testing = std.testing;
const testdata = @import("testdata.zig");

const fixture_tolerance: f64 = 5e-13;
const exact_tolerance: f64 = 1e-13;

const ReferenceCase = struct {
    lower_bound_value: f64,
    upper_bound_value: f64,
    length_value: usize,
    expected: [252]f64,
};

fn buildReferenceCases() [16]ReferenceCase {
    return .{
        .{ .lower_bound_value = 15.0, .upper_bound_value = 25.0, .length_value = 4, .expected = testdata.expectedLB15_UB25_L4() },
        .{ .lower_bound_value = 15.0, .upper_bound_value = 25.0, .length_value = 8, .expected = testdata.expectedLB15_UB25_L8() },
        .{ .lower_bound_value = 17.0, .upper_bound_value = 23.0, .length_value = 8, .expected = testdata.expectedLB17_UB23_L8() },
        .{ .lower_bound_value = 1.0, .upper_bound_value = 2.0, .length_value = 4, .expected = testdata.expectedLB1_UB2_L4() },
        .{ .lower_bound_value = 8.0, .upper_bound_value = 16.0, .length_value = 4, .expected = testdata.expectedLB8_UB16_L4() },
        .{ .lower_bound_value = 10.0, .upper_bound_value = 20.0, .length_value = 4, .expected = testdata.expectedLB10_UB20_L4() },
        .{ .lower_bound_value = 12.0, .upper_bound_value = 24.0, .length_value = 4, .expected = testdata.expectedLB12_UB24_L4() },
        .{ .lower_bound_value = 20.0, .upper_bound_value = 20.0, .length_value = 4, .expected = testdata.expectedLB20_UB20_L4() },
        .{ .lower_bound_value = 20.0, .upper_bound_value = 40.0, .length_value = 4, .expected = testdata.expectedLB20_UB40_L4() },
        .{ .lower_bound_value = 30.0, .upper_bound_value = 60.0, .length_value = 4, .expected = testdata.expectedLB30_UB60_L4() },
        .{ .lower_bound_value = 60.0, .upper_bound_value = 120.0, .length_value = 4, .expected = testdata.expectedLB60_UB120_L4() },
        .{ .lower_bound_value = 100.0, .upper_bound_value = 200.0, .length_value = 4, .expected = testdata.expectedLB100_UB200_L4() },
        .{ .lower_bound_value = 126.0, .upper_bound_value = 252.0, .length_value = 4, .expected = testdata.expectedLB126_UB252_L4() },
        .{ .lower_bound_value = 15.5, .upper_bound_value = 25.5, .length_value = 4, .expected = testdata.expectedLB15_5_UB25_5_L4() },
        .{ .lower_bound_value = 15.0, .upper_bound_value = 25.0, .length_value = 1, .expected = testdata.expectedLB15_UB25_L1() },
        .{ .lower_bound_value = 15.0, .upper_bound_value = 25.0, .length_value = 12, .expected = testdata.expectedLB15_UB25_L12() },
    };
}

fn expectCloseOrNan(actual: f64, expected: f64, tolerance: f64) !void {
    if (math.isNan(expected)) {
        try testing.expect(math.isNan(actual));
        return;
    }
    try testing.expect(!math.isNan(actual));
    try testing.expect(@abs(actual - expected) <= tolerance);
}

fn sameFloatOrNan(first: f64, second: f64) bool {
    if (math.isNan(first) and math.isNan(second)) {
        return true;
    }
    return first == second;
}

fn sameState(first: SyntheticOscillatorState, second: SyntheticOscillatorState) bool {
    return sameFloatOrNan(first.hann, second.hann) and
        sameFloatOrNan(first.highpass, second.highpass) and
        sameFloatOrNan(first.lowpass, second.lowpass) and
        sameFloatOrNan(first.real, second.real) and
        sameFloatOrNan(first.roc, second.roc) and
        sameFloatOrNan(first.imag, second.imag) and
        sameFloatOrNan(first.denominator, second.denominator) and
        sameFloatOrNan(first.dominant_cycle, second.dominant_cycle) and
        sameFloatOrNan(first.bandpass, second.bandpass) and
        sameFloatOrNan(first.phase_degrees, second.phase_degrees) and
        sameFloatOrNan(first.synth, second.synth);
}

test "SyntheticOscillator: matches all 16 reference cases across 252 bars" {
    const input_close = testdata.testInput();
    const cases = buildReferenceCases();

    for (cases) |case_item| {
        var instance = try SyntheticOscillator.init(.{
            .lower_bound = case_item.lower_bound_value,
            .upper_bound = case_item.upper_bound_value,
            .length = case_item.length_value,
        });
        defer instance.deinit();
        instance.fixSlices();

        try testing.expectEqual(@as(usize, 110), instance.warmupBars());
        try testing.expect(!instance.isPrimed());
        try testing.expect(math.isNan(instance.value()));

        for (input_close, 0..) |close_price, bar_index| {
            const actual = instance.update(close_price);
            try testing.expectEqual(bar_index + 1, instance.samplesSeen());
            if (bar_index < 110) {
                try testing.expect(!instance.isPrimed());
                try testing.expect(math.isNan(actual));
            } else {
                try testing.expect(instance.isPrimed());
                try testing.expect(actual >= -1.0 and actual <= 1.0);
            }
            try expectCloseOrNan(actual, case_item.expected[bar_index], fixture_tolerance);
            try expectCloseOrNan(instance.value(), case_item.expected[bar_index], fixture_tolerance);
        }
    }
}

test "SyntheticOscillator: mnemonic, metadata, and descriptor" {
    var storage: [64]u8 = undefined;
    try testing.expectEqualStrings("syosc(15, 25, 4)", try mnemonic(&storage, .{}));
    try testing.expectEqualStrings(
        "syosc(15.5, 25.5, 8)",
        try mnemonic(&storage, .{ .lower_bound = 15.5, .upper_bound = 25.5, .length = 8 }),
    );
    try testing.expectEqualStrings(
        "syosc(15, 25, 4, o)",
        try mnemonic(&storage, .{ .bar_component = .open }),
    );
    try testing.expectEqualStrings(
        "syosc(15, 25, 4, b)",
        try mnemonic(&storage, .{ .quote_component = .bid }),
    );
    try testing.expectEqualStrings(
        "syosc(15, 25, 4, v)",
        try mnemonic(&storage, .{ .trade_component = .volume }),
    );
    try testing.expectEqualStrings(
        "syosc(15, 25, 4, hl/2, b)",
        try mnemonic(&storage, .{ .bar_component = .median, .quote_component = .bid }),
    );
    try testing.expectEqualStrings(
        "syosc(15, 25, 4, hlc/3, v)",
        try mnemonic(&storage, .{ .bar_component = .typical, .trade_component = .volume }),
    );
    try testing.expectEqualStrings(
        "syosc(15, 25, 4, a, v)",
        try mnemonic(&storage, .{ .quote_component = .ask, .trade_component = .volume }),
    );
    try testing.expectEqualStrings(
        "syosc(15, 25, 4, ohlc/4, a, v)",
        try mnemonic(&storage, .{
            .bar_component = .average,
            .quote_component = .ask,
            .trade_component = .volume,
        }),
    );

    var instance = try SyntheticOscillator.initDefault();
    defer instance.deinit();
    instance.fixSlices();

    try testing.expectEqual(@as(f64, 15.0), instance.lowerBound());
    try testing.expectEqual(@as(f64, 25.0), instance.upperBound());
    try testing.expectEqual(@as(usize, 4), instance.length());
    try expectCloseOrNan(instance.midpoint(), @sqrt(@as(f64, 375.0)), exact_tolerance);

    var meta: Metadata = undefined;
    instance.getMetadata(&meta);
    try testing.expectEqual(Identifier.synthetic_oscillator, meta.identifier);
    try testing.expectEqualStrings("syosc(15, 25, 4)", meta.mnemonic);
    try testing.expectEqualStrings("Synthetic Oscillator syosc(15, 25, 4)", meta.description);
    try testing.expectEqual(@as(usize, 1), meta.outputs_len);
    try testing.expectEqual(@intFromEnum(SyntheticOscillatorOutput.value), meta.outputs_buf[0].kind);
    try testing.expectEqual(shape_mod.Shape.scalar, meta.outputs_buf[0].shape);
    try testing.expectEqualStrings("syosc(15, 25, 4)", meta.outputs_buf[0].mnemonic);

    const desc = descriptor_mod.descriptorOf(.synthetic_oscillator) orelse return error.TestUnexpectedResult;
    try testing.expectEqualStrings("John Ehlers", desc.family);
    try testing.expectEqual(adaptivity_mod.Adaptivity.adaptive, desc.adaptivity);
    try testing.expectEqual(input_requirement_mod.InputRequirement.scalar_input, desc.input_requirement);
    try testing.expectEqual(volume_usage_mod.VolumeUsage.no_volume, desc.volume_usage);
    try testing.expectEqual(@as(usize, 1), desc.outputs.len);
    try testing.expectEqual(role_mod.Role.bounded_oscillator, desc.outputs[0].role);
    try testing.expectEqual(pane_mod.Pane.own, desc.outputs[0].pane);
    try testing.expectEqual(shape_mod.Shape.scalar, desc.outputs[0].shape);
}

test "SyntheticOscillator: entity adapters and vtable routing" {
    const input_open = testdata.testOpen();
    const input_high = testdata.testHigh();
    const input_low = testdata.testLow();
    const input_close = testdata.testInput();

    var via_bar = try SyntheticOscillator.init(.{ .bar_component = .open });
    defer via_bar.deinit();
    via_bar.fixSlices();

    var via_scalar = try SyntheticOscillator.initDefault();
    defer via_scalar.deinit();
    via_scalar.fixSlices();

    var via_quote = try SyntheticOscillator.init(.{ .quote_component = .mid });
    defer via_quote.deinit();
    via_quote.fixSlices();

    var via_trade = try SyntheticOscillator.init(.{ .trade_component = .price });
    defer via_trade.deinit();
    via_trade.fixSlices();

    const bar_iface = via_bar.indicator();

    for (0..150) |bar_index| {
        const sample = input_open[bar_index];
        const bar_entity = Bar{
            .time = @intCast(bar_index + 1),
            .open = sample,
            .high = input_high[bar_index],
            .low = input_low[bar_index],
            .close = input_close[bar_index],
            .volume = 1000.0,
        };
        const scalar_entity = Scalar{ .time = @intCast(bar_index + 1), .value = sample };
        const quote_entity = Quote{
            .time = @intCast(bar_index + 1),
            .bid_price = sample - 0.25,
            .ask_price = sample + 0.25,
            .bid_size = 10.0,
            .ask_size = 10.0,
        };
        const trade_entity = Trade{
            .time = @intCast(bar_index + 1),
            .price = sample,
            .volume = 50.0,
        };

        const bar_out = bar_iface.updateBar(&bar_entity).values[0].scalar;
        const scalar_out = via_scalar.updateScalar(&scalar_entity).values[0].scalar;
        const quote_out = via_quote.updateQuote(&quote_entity).values[0].scalar;
        const trade_out = via_trade.updateTrade(&trade_entity).values[0].scalar;

        try expectCloseOrNan(bar_out.value, scalar_out.value, exact_tolerance);
        try expectCloseOrNan(quote_out.value, scalar_out.value, exact_tolerance);
        try expectCloseOrNan(trade_out.value, scalar_out.value, exact_tolerance);
    }
}

test "SyntheticOscillator: scale invariance, NaN, Inf, overflow, reset, and validation" {
    const input_close = testdata.testInput();

    var base_ind = try SyntheticOscillator.initDefault();
    defer base_ind.deinit();
    var scaled_ind = try SyntheticOscillator.initDefault();
    defer scaled_ind.deinit();
    for (input_close) |price| {
        const base_out = base_ind.update(price);
        const scaled_out = scaled_ind.update(8.0 * price);
        try expectCloseOrNan(scaled_out, base_out, 1e-11);
    }

    var subject = try SyntheticOscillator.initDefault();
    defer subject.deinit();
    var clean = try SyntheticOscillator.initDefault();
    defer clean.deinit();

    for (0..140) |bar_index| {
        if (bar_index == 0 or bar_index == 5 or bar_index == 11 or bar_index == 50 or bar_index == 109 or bar_index == 115) {
            const before_state = subject.state();
            const before_seen = subject.samplesSeen();
            const nan_out = subject.update(math.nan(f64));
            try testing.expect(math.isNan(nan_out));
            try testing.expect(sameState(before_state, subject.state()));
            try testing.expectEqual(before_seen, subject.samplesSeen());
        }
        try expectCloseOrNan(
            subject.update(input_close[bar_index]),
            clean.update(input_close[bar_index]),
            exact_tolerance,
        );
    }

    const inf_snapshot = subject.state();
    try testing.expectError(error.InvalidSample, subject.tryUpdate(math.inf(f64)));
    try testing.expect(sameState(inf_snapshot, subject.state()));
    try testing.expectError(error.InvalidSample, subject.tryUpdate(-math.inf(f64)));
    try testing.expect(sameState(inf_snapshot, subject.state()));

    var overflow_ind = try SyntheticOscillator.initDefault();
    defer overflow_ind.deinit();
    _ = overflow_ind.update(1e308);
    _ = overflow_ind.update(-1e308);
    _ = overflow_ind.update(1e308);
    const before_overflow = overflow_ind.state();
    try testing.expectError(error.NumericOverflow, overflow_ind.tryUpdate(-1e308));
    try testing.expect(sameState(before_overflow, overflow_ind.state()));

    subject.reset();
    var fresh = try SyntheticOscillator.initDefault();
    defer fresh.deinit();
    try testing.expect(sameState(fresh.state(), subject.state()));
    try testing.expect(!subject.isPrimed());
    try testing.expect(math.isNan(subject.value()));
    for (0..130) |bar_index| {
        try expectCloseOrNan(
            subject.update(input_close[bar_index]),
            fresh.update(input_close[bar_index]),
            exact_tolerance,
        );
    }

    try testing.expectError(error.InvalidBounds, SyntheticOscillator.init(.{ .lower_bound = 0.0 }));
    try testing.expectError(error.InvalidBounds, SyntheticOscillator.init(.{ .upper_bound = 0.0 }));
    try testing.expectError(error.InvalidBounds, SyntheticOscillator.init(.{ .lower_bound = 25.0, .upper_bound = 15.0 }));
    try testing.expectError(error.InvalidBounds, SyntheticOscillator.init(.{ .lower_bound = math.nan(f64) }));
    try testing.expectError(error.InvalidBounds, SyntheticOscillator.init(.{ .upper_bound = math.inf(f64) }));
    try testing.expectError(error.InvalidBounds, SyntheticOscillator.init(.{ .lower_bound = 1e308, .upper_bound = 1e308 }));
    try testing.expectError(error.InvalidLength, SyntheticOscillator.init(.{ .length = 0 }));
}
