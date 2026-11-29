use crate::entities::bar::Bar;
use crate::entities::bar_component::{
    component_value as bar_component_value, BarComponent, DEFAULT_BAR_COMPONENT,
};
use crate::entities::quote::Quote;
use crate::entities::quote_component::{
    component_value as quote_component_value, QuoteComponent, DEFAULT_QUOTE_COMPONENT,
};
use crate::entities::scalar::Scalar;
use crate::entities::trade::Trade;
use crate::entities::trade_component::{
    component_value as trade_component_value, TradeComponent, DEFAULT_TRADE_COMPONENT,
};
use crate::indicators::core::build_metadata::{build_metadata, OutputText};
use crate::indicators::core::component_triple_mnemonic::component_triple_mnemonic;
use crate::indicators::core::identifier::Identifier;
use crate::indicators::core::indicator::{Indicator, Output};
use crate::indicators::core::line_indicator::LineIndicator;
use crate::indicators::core::metadata::Metadata;
use crate::indicators::core::outputs::band::Band;

const PASSTHROUGH_COUNT: usize = 3;
const MIN_PERIOD: f64 = 1.0;

/// Describes the outputs of Ehlers' `UltimateChannel` indicator.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum UltimateChannelOutput {
    /// The second-order Ultimate Smoother center line.
    Center = 1,
    /// The second-order Ultimate Smoother smoothed true range (`STR`).
    SmoothedTrueRange = 2,
    /// The upper channel line (`center + num_strs * smoothed_true_range`).
    Upper = 3,
    /// The lower channel line (`center - num_strs * smoothed_true_range`).
    Lower = 4,
    /// The composite envelope band pairing `lower` and `upper`.
    Band = 5,
}

pub type OutputKind = UltimateChannelOutput;

impl UltimateChannelOutput {
    pub fn as_str(self) -> &'static str {
        match self {
            Self::Center => "center",
            Self::SmoothedTrueRange => "smoothedTrueRange",
            Self::Upper => "upper",
            Self::Lower => "lower",
            Self::Band => "band",
        }
    }
}

impl std::fmt::Display for UltimateChannelOutput {
    fn fmt(&self, formatter: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        formatter.write_str(self.as_str())
    }
}

/// Parameters to create an `UltimateChannel` instance.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct UltimateChannelParams {
    /// Critical period of the center Ultimate Smoother in bars (`>= 1.0`). Default is `20.0`.
    pub length: f64,
    /// Critical period of the true-range Ultimate Smoother in bars (`>= 1.0`). Default is `20.0`.
    pub str_length: f64,
    /// Nonnegative finite channel width scale factor (`>= 0.0`). Default is `1.0`.
    pub num_strs: f64,
    /// Bar component used by the center smoother (`None` defaults to `Close` and is omitted from the mnemonic).
    pub bar_component: Option<BarComponent>,
    /// Quote component to extract (`None` defaults to `Mid` and is omitted from the mnemonic).
    pub quote_component: Option<QuoteComponent>,
    /// Trade component to extract (`None` defaults to `Price` and is omitted from the mnemonic).
    pub trade_component: Option<TradeComponent>,
}

pub type Params = UltimateChannelParams;

impl Default for UltimateChannelParams {
    fn default() -> Self {
        Self {
            length: 20.0,
            str_length: 20.0,
            num_strs: 1.0,
            bar_component: None,
            quote_component: None,
            trade_component: None,
        }
    }
}

/// Returns default Ehlers May 2024 Ultimate Channel parameters (`length = 20`, `str_length = 20`, `num_strs = 1`).
pub fn default_params() -> UltimateChannelParams {
    UltimateChannelParams::default()
}

fn format_number(number: f64) -> String {
    let normalized = if number == 0.0 { 0.0 } else { number };
    format!("{normalized}")
}

fn format_mnemonic(prefix: &str, params: &UltimateChannelParams) -> String {
    let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
    let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
    let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);
    let suffix = component_triple_mnemonic(bar_comp, quote_comp, trade_comp);
    let length_text = format_number(params.length);
    let str_length_text = format_number(params.str_length);
    let multiplier_text = format_number(params.num_strs);
    format!("{prefix}({length_text}, {str_length_text}, {multiplier_text}{suffix})")
}

/// Formats the primary center mnemonic (`ulch(...)`).
pub fn mnemonic(params: &UltimateChannelParams) -> String {
    format_mnemonic("ulch", params)
}

/// Formats the smoothed true range mnemonic (`ulch-str(...)`).
pub fn smoothed_true_range_mnemonic(params: &UltimateChannelParams) -> String {
    format_mnemonic("ulch-str", params)
}

/// Formats the upper channel mnemonic (`ulch-upper(...)`).
pub fn upper_mnemonic(params: &UltimateChannelParams) -> String {
    format_mnemonic("ulch-upper", params)
}

/// Formats the lower channel mnemonic (`ulch-lower(...)`).
pub fn lower_mnemonic(params: &UltimateChannelParams) -> String {
    format_mnemonic("ulch-lower", params)
}

/// Formats the composite band mnemonic (`ulch-band(...)`).
pub fn band_mnemonic(params: &UltimateChannelParams) -> String {
    format_mnemonic("ulch-band", params)
}

/// Scalar outputs produced on a single observation of `UltimateChannel`.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct ChannelOutput {
    pub center: f64,
    pub smoothed_true_range: f64,
    pub upper: f64,
    pub lower: f64,
}

/// Immutable diagnostic snapshot of one inner Ultimate Smoother filter.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct SmootherState {
    pub accepted_samples: usize,
    pub price_1: f64,
    pub price_2: f64,
    pub output_1: f64,
    pub output_2: f64,
}

/// Immutable diagnostic snapshot of committed internal `UltimateChannel` state.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct UltimateChannelState {
    pub accepted_samples: usize,
    pub previous_close: Option<f64>,
    pub center: SmootherState,
    pub smoothed_true_range: SmootherState,
}

/// Validated runtime parameters retained by `UltimateChannel`.
#[derive(Debug, Clone, Copy, PartialEq)]
pub struct ResolvedUltimateChannelParams {
    pub length: f64,
    pub str_length: f64,
    pub num_strs: f64,
}

fn unavailable_output() -> ChannelOutput {
    ChannelOutput {
        center: f64::NAN,
        smoothed_true_range: f64::NAN,
        upper: f64::NAN,
        lower: f64::NAN,
    }
}

#[derive(Debug, Clone, Copy)]
struct SmootherCore {
    c1: f64,
    c2: f64,
    c3: f64,
    count: usize,
    price_1: f64,
    price_2: f64,
    output_1: f64,
    output_2: f64,
}

impl SmootherCore {
    fn new(period: f64) -> Self {
        let angle = (2.0_f64.sqrt() * std::f64::consts::PI) / period;
        let a1 = (-angle).exp();
        let b1 = 2.0 * a1 * angle.cos();
        let c2 = b1;
        let c3 = -a1 * a1;
        let c1 = (1.0 + c2 - c3) / 4.0;
        Self {
            c1,
            c2,
            c3,
            count: 0,
            price_1: 0.0,
            price_2: 0.0,
            output_1: 0.0,
            output_2: 0.0,
        }
    }

    fn reset(&mut self) {
        self.count = 0;
        self.price_1 = 0.0;
        self.price_2 = 0.0;
        self.output_1 = 0.0;
        self.output_2 = 0.0;
    }

    fn preview(&self, sample: f64) -> Result<f64, String> {
        let candidate = if self.count < PASSTHROUGH_COUNT {
            sample
        } else {
            (1.0 - self.c1) * sample
                + (2.0 * self.c1 - self.c2) * self.price_1
                - (self.c1 + self.c3) * self.price_2
                + self.c2 * self.output_1
                + self.c3 * self.output_2
        };
        if !candidate.is_finite() {
            return Err("indicator arithmetic overflowed".to_string());
        }
        Ok(candidate)
    }

    fn commit(&mut self, sample: f64, candidate: f64) {
        self.price_2 = self.price_1;
        self.price_1 = sample;
        self.output_2 = self.output_1;
        self.output_1 = candidate;
        self.count += 1;
    }

    fn snapshot(&self) -> SmootherState {
        SmootherState {
            accepted_samples: self.count,
            price_1: self.price_1,
            price_2: self.price_2,
            output_1: self.output_1,
            output_2: self.output_2,
        }
    }
}

/// John F. Ehlers' Ultimate Channel indicator (TASC May 2024).
pub struct UltimateChannel {
    line: LineIndicator,
    metadata: Metadata,
    parameters: ResolvedUltimateChannelParams,
    center_filter: SmootherCore,
    range_filter: SmootherCore,
    samples_seen: usize,
    previous_close: Option<f64>,
    last_output: ChannelOutput,
}

impl UltimateChannel {
    /// Creates a new `UltimateChannel` instance from `params`.
    pub fn new(params: &UltimateChannelParams) -> Result<Self, String> {
        if !params.length.is_finite() || params.length < MIN_PERIOD {
            return Err("length must be finite and >= 1.0".to_string());
        }
        if !params.str_length.is_finite() || params.str_length < MIN_PERIOD {
            return Err("str_length must be finite and >= 1.0".to_string());
        }
        if !params.num_strs.is_finite() || params.num_strs < 0.0 {
            return Err("num_strs must be finite and >= 0.0".to_string());
        }

        let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
        let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
        let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);

        let bar_func = bar_component_value(bar_comp);
        let quote_func = quote_component_value(quote_comp);
        let trade_func = trade_component_value(trade_comp);

        let mnemonic_center = mnemonic(params);
        let description_center = format!("Ultimate Channel {mnemonic_center}");
        let mnemonic_str = smoothed_true_range_mnemonic(params);
        let description_str = format!("Ultimate Channel smoothed true range {mnemonic_str}");
        let mnemonic_upper = upper_mnemonic(params);
        let description_upper = format!("Ultimate Channel upper {mnemonic_upper}");
        let mnemonic_lower = lower_mnemonic(params);
        let description_lower = format!("Ultimate Channel lower {mnemonic_lower}");
        let mnemonic_band = band_mnemonic(params);
        let description_band = format!("Ultimate Channel band {mnemonic_band}");

        let metadata = build_metadata(
            Identifier::UltimateChannel,
            &mnemonic_center,
            &description_center,
            &[
                OutputText {
                    mnemonic: mnemonic_center.clone(),
                    description: description_center.clone(),
                },
                OutputText {
                    mnemonic: mnemonic_str,
                    description: description_str,
                },
                OutputText {
                    mnemonic: mnemonic_upper,
                    description: description_upper,
                },
                OutputText {
                    mnemonic: mnemonic_lower,
                    description: description_lower,
                },
                OutputText {
                    mnemonic: mnemonic_band,
                    description: description_band,
                },
            ],
        );

        let line = LineIndicator::new(
            mnemonic_center,
            description_center,
            bar_func,
            quote_func,
            trade_func,
        );

        Ok(Self {
            line,
            metadata,
            parameters: ResolvedUltimateChannelParams {
                length: params.length,
                str_length: params.str_length,
                num_strs: params.num_strs,
            },
            center_filter: SmootherCore::new(params.length),
            range_filter: SmootherCore::new(params.str_length),
            samples_seen: 0,
            previous_close: None,
            last_output: unavailable_output(),
        })
    }

    /// Creates a new `UltimateChannel` instance using default parameters.
    pub fn new_default() -> Result<Self, String> {
        Self::new(&default_params())
    }

    /// Alias for `new_default()`.
    pub fn default_instance() -> Result<Self, String> {
        Self::new_default()
    }

    /// Clears streaming history while retaining configured coefficients.
    pub fn reset(&mut self) {
        self.center_filter.reset();
        self.range_filter.reset();
        self.samples_seen = 0;
        self.previous_close = None;
        self.last_output = unavailable_output();
    }

    pub fn parameters(&self) -> ResolvedUltimateChannelParams {
        self.parameters
    }

    pub fn length(&self) -> f64 {
        self.parameters.length
    }

    pub fn str_length(&self) -> f64 {
        self.parameters.str_length
    }

    pub fn num_strs(&self) -> f64 {
        self.parameters.num_strs
    }

    pub fn warmup_bars(&self) -> usize {
        0
    }

    pub fn samples_seen(&self) -> usize {
        self.samples_seen
    }

    pub fn output(&self) -> ChannelOutput {
        self.last_output
    }

    pub fn center(&self) -> f64 {
        self.last_output.center
    }

    pub fn smoothed_true_range(&self) -> f64 {
        self.last_output.smoothed_true_range
    }

    pub fn upper(&self) -> f64 {
        self.last_output.upper
    }

    pub fn lower(&self) -> f64 {
        self.last_output.lower
    }

    pub fn state(&self) -> UltimateChannelState {
        UltimateChannelState {
            accepted_samples: self.samples_seen,
            previous_close: self.previous_close,
            center: self.center_filter.snapshot(),
            smoothed_true_range: self.range_filter.snapshot(),
        }
    }

    pub fn mnemonic_str(&self) -> &str {
        &self.line.mnemonic
    }

    fn try_update_components(
        &mut self,
        center_sample: f64,
        close_price: f64,
        high_price: f64,
        low_price: f64,
    ) -> Result<ChannelOutput, String> {
        if center_sample.is_infinite()
            || close_price.is_infinite()
            || high_price.is_infinite()
            || low_price.is_infinite()
        {
            return Err("sample values must be finite or NaN".to_string());
        }
        if center_sample.is_nan()
            || close_price.is_nan()
            || high_price.is_nan()
            || low_price.is_nan()
        {
            return Ok(unavailable_output());
        }
        if low_price > close_price || close_price > high_price {
            return Err("bar must satisfy low <= close <= high".to_string());
        }

        let true_range = match self.previous_close {
            None => high_price - low_price,
            Some(prior_close) => high_price.max(prior_close) - low_price.min(prior_close),
        };
        if !true_range.is_finite() {
            return Err("true range arithmetic overflowed".to_string());
        }

        let center_value = self.center_filter.preview(center_sample)?;
        let str_valueue = self.range_filter.preview(true_range)?;
        let displacement = self.parameters.num_strs * str_valueue;
        let upper_valueue = center_value + displacement;
        let lower_valueue = center_value - displacement;
        if !upper_valueue.is_finite() || !lower_valueue.is_finite() {
            return Err("channel displacement overflowed".to_string());
        }

        let computed = ChannelOutput {
            center: center_value,
            smoothed_true_range: str_valueue,
            upper: upper_valueue,
            lower: lower_valueue,
        };

        self.center_filter.commit(center_sample, center_value);
        self.range_filter.commit(true_range, str_valueue);
        self.previous_close = Some(close_price);
        self.samples_seen += 1;
        self.last_output = computed;

        Ok(computed)
    }

    /// Consumes one HLC observation, returning `Err` on infinite, invalid bounds, or overflowing arithmetic without mutating state.
    pub fn try_update(
        &mut self,
        close_price: f64,
        high_price: f64,
        low_price: f64,
    ) -> Result<ChannelOutput, String> {
        self.try_update_components(close_price, close_price, high_price, low_price)
    }

    /// Consumes one HLC observation, panicking on non-NaN invalid/overflowing input.
    pub fn update(&mut self, close_price: f64, high_price: f64, low_price: f64) -> ChannelOutput {
        self.try_update(close_price, high_price, low_price)
            .unwrap_or_else(|reason| panic!("UltimateChannel::update failed: {reason}"))
    }

    fn must_update_components(
        &mut self,
        center_sample: f64,
        close_price: f64,
        high_price: f64,
        low_price: f64,
    ) -> ChannelOutput {
        self.try_update_components(center_sample, close_price, high_price, low_price)
            .unwrap_or_else(|reason| panic!("UltimateChannel entity update failed: {reason}"))
    }
}

fn wrap_entity(timestamp: i64, computed: ChannelOutput) -> Output {
    let band_item = if computed.lower.is_nan() || computed.upper.is_nan() {
        Band::empty(timestamp)
    } else {
        Band::new(timestamp, computed.lower, computed.upper)
    };
    vec![
        Box::new(Scalar::new(timestamp, computed.center)),
        Box::new(Scalar::new(timestamp, computed.smoothed_true_range)),
        Box::new(Scalar::new(timestamp, computed.upper)),
        Box::new(Scalar::new(timestamp, computed.lower)),
        Box::new(band_item),
    ]
}

impl Indicator for UltimateChannel {
    fn is_primed(&self) -> bool {
        self.samples_seen >= 1
    }

    fn metadata(&self) -> Metadata {
        self.metadata.clone()
    }

    fn update_scalar(&mut self, sample: &Scalar) -> Output {
        let price = sample.value;
        let computed = self.must_update_components(price, price, price, price);
        wrap_entity(sample.time, computed)
    }

    fn update_bar(&mut self, sample: &Bar) -> Output {
        let center_sample = (self.line.bar_func)(sample);
        let computed =
            self.must_update_components(center_sample, sample.close, sample.high, sample.low);
        wrap_entity(sample.time, computed)
    }

    fn update_quote(&mut self, sample: &Quote) -> Output {
        let price = (self.line.quote_func)(sample);
        let computed = self.must_update_components(price, price, price, price);
        wrap_entity(sample.time, computed)
    }

    fn update_trade(&mut self, sample: &Trade) -> Output {
        let price = (self.line.trade_func)(sample);
        let computed = self.must_update_components(price, price, price, price);
        wrap_entity(sample.time, computed)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::indicators::core::adaptivity::Adaptivity;
    use crate::indicators::core::descriptor::descriptor_of;
    use crate::indicators::core::input_requirement::InputRequirement;
    use crate::indicators::core::outputs::shape::Shape;
    use crate::indicators::core::pane::Pane;
    use crate::indicators::core::role::Role;
    use crate::indicators::core::volume_usage::VolumeUsage;
    use crate::indicators::john_ehlers::ultimate_channel::testdata as fixtures;
    use crate::indicators::john_ehlers::ultimate_channel::testdata::testdata as inputs;

    const FIXTURE_TOLERANCE: f64 = 5e-12;

    fn assert_series_close(
        actual: &[f64],
        expected: &[f64],
        tolerance: f64,
        label: &str,
    ) {
        assert_eq!(actual.len(), expected.len(), "{label} length mismatch");
        for (index, (&got, &want)) in actual.iter().zip(expected.iter()).enumerate() {
            if want.is_nan() {
                assert!(
                    got.is_nan(),
                    "{label}[{index}]: expected NaN, got {got:.17e}"
                );
            } else {
                assert!(
                    !got.is_nan(),
                    "{label}[{index}]: expected {want:.17e}, got NaN"
                );
                let difference = (got - want).abs();
                assert!(
                    difference <= tolerance,
                    "{label}[{index}]: expected {want:.17e}, got {got:.17e}, diff {difference:.3e}"
                );
            }
        }
    }

    fn verify_reference_case(
        length: f64,
        str_length: f64,
        num_strs: f64,
        expected_center: &[f64],
        expected_str: &[f64],
        expected_upper: &[f64],
        expected_lower: &[f64],
        case_name: &str,
    ) {
        let input_open = inputs::test_open();
        let input_close = inputs::test_input();
        let input_high = inputs::test_high();
        let input_low = inputs::test_low();
        assert_eq!(input_open.len(), input_close.len());
        let mut indicator = UltimateChannel::new(&UltimateChannelParams {
            length,
            str_length,
            num_strs,
            ..Default::default()
        })
        .expect("valid parameters");

        assert_eq!(indicator.warmup_bars(), 0);
        assert!(!indicator.is_primed());

        let mut center_values = Vec::with_capacity(input_close.len());
        let mut str_valueues = Vec::with_capacity(input_close.len());
        let mut upper_valueues = Vec::with_capacity(input_close.len());
        let mut lower_valueues = Vec::with_capacity(input_close.len());

        for index in 0..input_close.len() {
            let computed = indicator.update(input_close[index], input_high[index], input_low[index]);
            assert!(indicator.is_primed(), "{case_name} primed state at bar {index}");
            center_values.push(computed.center);
            str_valueues.push(computed.smoothed_true_range);
            upper_valueues.push(computed.upper);
            lower_valueues.push(computed.lower);
        }

        assert_series_close(
            &center_values,
            expected_center,
            FIXTURE_TOLERANCE,
            &format!("{case_name}.center"),
        );
        assert_series_close(
            &str_valueues,
            expected_str,
            FIXTURE_TOLERANCE,
            &format!("{case_name}.str"),
        );
        assert_series_close(
            &upper_valueues,
            expected_upper,
            FIXTURE_TOLERANCE,
            &format!("{case_name}.upper"),
        );
        assert_series_close(
            &lower_valueues,
            expected_lower,
            FIXTURE_TOLERANCE,
            &format!("{case_name}.lower"),
        );
    }

    #[test]
    fn test_all_sixteen_reference_fixtures() {
        verify_reference_case(20.0, 20.0, 1.0, &fixtures::expected_l20_s20_m1_center(), &fixtures::expected_l20_s20_m1_str(), &fixtures::expected_l20_s20_m1_upper(), &fixtures::expected_l20_s20_m1_lower(), "L20_S20_M1");
        verify_reference_case(1.0, 1.0, 1.0, &fixtures::expected_l1_s1_m1_center(), &fixtures::expected_l1_s1_m1_str(), &fixtures::expected_l1_s1_m1_upper(), &fixtures::expected_l1_s1_m1_lower(), "L1_S1_M1");
        verify_reference_case(2.0, 2.0, 1.0, &fixtures::expected_l2_s2_m1_center(), &fixtures::expected_l2_s2_m1_str(), &fixtures::expected_l2_s2_m1_upper(), &fixtures::expected_l2_s2_m1_lower(), "L2_S2_M1");
        verify_reference_case(3.0, 3.0, 1.0, &fixtures::expected_l3_s3_m1_center(), &fixtures::expected_l3_s3_m1_str(), &fixtures::expected_l3_s3_m1_upper(), &fixtures::expected_l3_s3_m1_lower(), "L3_S3_M1");
        verify_reference_case(5.0, 5.0, 1.0, &fixtures::expected_l5_s5_m1_center(), &fixtures::expected_l5_s5_m1_str(), &fixtures::expected_l5_s5_m1_upper(), &fixtures::expected_l5_s5_m1_lower(), "L5_S5_M1");
        verify_reference_case(10.5, 10.5, 1.0, &fixtures::expected_l10_5_s10_5_m1_center(), &fixtures::expected_l10_5_s10_5_m1_str(), &fixtures::expected_l10_5_s10_5_m1_upper(), &fixtures::expected_l10_5_s10_5_m1_lower(), "L10_S10_5_M1");
        verify_reference_case(40.0, 40.0, 1.0, &fixtures::expected_l40_s40_m1_center(), &fixtures::expected_l40_s40_m1_str(), &fixtures::expected_l40_s40_m1_upper(), &fixtures::expected_l40_s40_m1_lower(), "L40_S40_M1");
        verify_reference_case(252.0, 252.0, 1.0, &fixtures::expected_l252_s252_m1_center(), &fixtures::expected_l252_s252_m1_str(), &fixtures::expected_l252_s252_m1_upper(), &fixtures::expected_l252_s252_m1_lower(), "L252_S252_M1");
        verify_reference_case(20.0, 5.0, 1.0, &fixtures::expected_l20_s5_m1_center(), &fixtures::expected_l20_s5_m1_str(), &fixtures::expected_l20_s5_m1_upper(), &fixtures::expected_l20_s5_m1_lower(), "L20_S5_M1");
        verify_reference_case(5.0, 20.0, 1.0, &fixtures::expected_l5_s20_m1_center(), &fixtures::expected_l5_s20_m1_str(), &fixtures::expected_l5_s20_m1_upper(), &fixtures::expected_l5_s20_m1_lower(), "L5_S20_M1");
        verify_reference_case(20.0, 60.0, 1.0, &fixtures::expected_l20_s60_m1_center(), &fixtures::expected_l20_s60_m1_str(), &fixtures::expected_l20_s60_m1_upper(), &fixtures::expected_l20_s60_m1_lower(), "L20_S60_M1");
        verify_reference_case(60.0, 20.0, 1.0, &fixtures::expected_l60_s20_m1_center(), &fixtures::expected_l60_s20_m1_str(), &fixtures::expected_l60_s20_m1_upper(), &fixtures::expected_l60_s20_m1_lower(), "L60_S20_M1");
        verify_reference_case(20.0, 10.5, 1.0, &fixtures::expected_l20_s10_5_m1_center(), &fixtures::expected_l20_s10_5_m1_str(), &fixtures::expected_l20_s10_5_m1_upper(), &fixtures::expected_l20_s10_5_m1_lower(), "L20_S10_5_M1");
        verify_reference_case(20.0, 20.0, 0.0, &fixtures::expected_l20_s20_m0_center(), &fixtures::expected_l20_s20_m0_str(), &fixtures::expected_l20_s20_m0_upper(), &fixtures::expected_l20_s20_m0_lower(), "L20_S20_M0");
        verify_reference_case(20.0, 20.0, 0.5, &fixtures::expected_l20_s20_m0_5_center(), &fixtures::expected_l20_s20_m0_5_str(), &fixtures::expected_l20_s20_m0_5_upper(), &fixtures::expected_l20_s20_m0_5_lower(), "L20_S20_M0_5");
        verify_reference_case(20.0, 20.0, 2.0, &fixtures::expected_l20_s20_m2_center(), &fixtures::expected_l20_s20_m2_str(), &fixtures::expected_l20_s20_m2_upper(), &fixtures::expected_l20_s20_m2_lower(), "L20_S20_M2");
    }

    #[test]
    fn test_mnemonics_metadata_and_descriptor() {
        let defaults = default_params();
        assert_eq!(mnemonic(&defaults), "ulch(20, 20, 1)");
        assert_eq!(smoothed_true_range_mnemonic(&defaults), "ulch-str(20, 20, 1)");
        assert_eq!(upper_mnemonic(&defaults), "ulch-upper(20, 20, 1)");
        assert_eq!(lower_mnemonic(&defaults), "ulch-lower(20, 20, 1)");
        assert_eq!(band_mnemonic(&defaults), "ulch-band(20, 20, 1)");

        assert_eq!(
            mnemonic(&UltimateChannelParams {
                length: 10.5,
                str_length: 20.0,
                num_strs: -0.0,
                bar_component: Some(BarComponent::Median),
                ..Default::default()
            }),
            "ulch(10.5, 20, 0, hl/2)"
        );
        assert_eq!(
            mnemonic(&UltimateChannelParams {
                bar_component: Some(BarComponent::Median),
                ..Default::default()
            }),
            "ulch(20, 20, 1, hl/2)"
        );
        assert_eq!(
            mnemonic(&UltimateChannelParams {
                quote_component: Some(QuoteComponent::Bid),
                ..Default::default()
            }),
            "ulch(20, 20, 1, b)"
        );
        assert_eq!(
            mnemonic(&UltimateChannelParams {
                trade_component: Some(TradeComponent::Volume),
                ..Default::default()
            }),
            "ulch(20, 20, 1, v)"
        );
        assert_eq!(
            mnemonic(&UltimateChannelParams {
                bar_component: Some(BarComponent::High),
                quote_component: Some(QuoteComponent::Ask),
                ..Default::default()
            }),
            "ulch(20, 20, 1, h, a)"
        );
        assert_eq!(
            mnemonic(&UltimateChannelParams {
                bar_component: Some(BarComponent::Low),
                trade_component: Some(TradeComponent::Volume),
                ..Default::default()
            }),
            "ulch(20, 20, 1, l, v)"
        );
        assert_eq!(
            mnemonic(&UltimateChannelParams {
                quote_component: Some(QuoteComponent::WeightedMid),
                trade_component: Some(TradeComponent::Volume),
                ..Default::default()
            }),
            "ulch(20, 20, 1, (bas+abs)/(bs+as), v)"
        );

        let indicator = UltimateChannel::new_default().unwrap();
        let meta = indicator.metadata();
        assert_eq!(meta.identifier, Identifier::UltimateChannel);
        assert_eq!(meta.mnemonic, "ulch(20, 20, 1)");
        assert_eq!(meta.description, "Ultimate Channel ulch(20, 20, 1)");
        assert_eq!(meta.outputs.len(), 5);
        assert_eq!(meta.outputs[0].shape, Shape::Scalar);
        assert_eq!(meta.outputs[1].mnemonic, "ulch-str(20, 20, 1)");
        assert_eq!(meta.outputs[4].shape, Shape::Band);

        let desc = descriptor_of(Identifier::UltimateChannel).unwrap();
        assert_eq!(desc.family, "John Ehlers");
        assert_eq!(desc.adaptivity, Adaptivity::Static);
        assert_eq!(desc.input_requirement, InputRequirement::BarInput);
        assert_eq!(desc.volume_usage, VolumeUsage::NoVolume);
        assert_eq!(desc.outputs[0].role, Role::Smoother);
        assert_eq!(desc.outputs[0].pane, Pane::Price);
        assert_eq!(desc.outputs[1].role, Role::Volatility);
        assert_eq!(desc.outputs[1].pane, Pane::Own);
    }

    #[test]
    fn test_gaps_overshoot_validation_reset_and_entities() {
        assert!(UltimateChannel::new(&UltimateChannelParams {
            length: 0.5,
            ..Default::default()
        })
        .is_err());
        assert!(UltimateChannel::new(&UltimateChannelParams {
            str_length: 0.0,
            ..Default::default()
        })
        .is_err());
        assert!(UltimateChannel::new(&UltimateChannelParams {
            num_strs: -0.1,
            ..Default::default()
        })
        .is_err());

        let mut gaps = UltimateChannel::new_default().unwrap();
        assert_eq!(
            gaps.update(100.0, 101.0, 99.0),
            ChannelOutput {
                center: 100.0,
                smoothed_true_range: 2.0,
                upper: 102.0,
                lower: 98.0
            }
        );
        assert_eq!(
            gaps.update(111.0, 112.0, 110.0),
            ChannelOutput {
                center: 111.0,
                smoothed_true_range: 12.0,
                upper: 123.0,
                lower: 99.0
            }
        );
        assert_eq!(
            gaps.update(90.0, 91.0, 89.0),
            ChannelOutput {
                center: 90.0,
                smoothed_true_range: 22.0,
                upper: 112.0,
                lower: 68.0
            }
        );

        let timestamp = 1_714_521_600_i64;
        let mut overshoot = UltimateChannel::new_default().unwrap();
        for _ in 0..50 {
            overshoot.update_bar(&Bar {
                time: timestamp,
                open: 100.0,
                high: 150.0,
                low: 50.0,
                close: 100.0,
                volume: 100.0,
            });
        }
        let mut saw_negative_str = false;
        for _ in 0..80 {
            let out = overshoot.update_bar(&Bar {
                time: timestamp,
                open: 100.0,
                high: 100.0,
                low: 100.0,
                close: 100.0,
                volume: 100.0,
            });
            let str_value = out[1].downcast_ref::<Scalar>().unwrap().value;
            let upper_value = out[2].downcast_ref::<Scalar>().unwrap().value;
            let lower_value = out[3].downcast_ref::<Scalar>().unwrap().value;
            let band_out = out[4].downcast_ref::<Band>().unwrap();
            if str_value < 0.0 {
                saw_negative_str = true;
                assert!(upper_value < lower_value);
                assert!(band_out.lower <= band_out.upper);
            }
        }
        assert!(saw_negative_str);

        let input_close = inputs::test_input();
        let input_high = inputs::test_high();
        let input_low = inputs::test_low();

        let mut first = UltimateChannel::new_default().unwrap();
        let mut second = UltimateChannel::new_default().unwrap();
        for index in 0..25 {
            first.update(input_close[index], input_high[index], input_low[index]);
            second.update(input_close[index], input_high[index], input_low[index]);
        }

        let missing = first.update(f64::NAN, input_high[25], input_low[25]);
        assert!(missing.center.is_nan() && missing.smoothed_true_range.is_nan());
        assert!(first.try_update(f64::INFINITY, 105.0, 95.0).is_err());
        assert!(first.try_update(100.0, 99.0, 98.0).is_err());
        assert!(first.try_update(1e308, 1e308, -1e308).is_err());
        assert_eq!(
            first.update(input_close[25], input_high[25], input_low[25]),
            second.update(input_close[25], input_high[25], input_low[25]),
        );

        first.reset();
        assert!(!first.is_primed());
        let mut fresh = UltimateChannel::new_default().unwrap();
        for index in 0..input_close.len() {
            assert_eq!(
                first.update(input_close[index], input_high[index], input_low[index]),
                fresh.update(input_close[index], input_high[index], input_low[index]),
            );
        }

        let mut entity_indicator = UltimateChannel::new(&UltimateChannelParams {
            length: 5.0,
            str_length: 5.0,
            num_strs: 1.0,
            bar_component: Some(BarComponent::Median),
            ..Default::default()
        })
        .unwrap();
        let out0 = entity_indicator.update_bar(&Bar {
            time: timestamp,
            open: 100.0,
            high: 110.0,
            low: 90.0,
            close: 105.0,
            volume: 100.0,
        });
        assert_eq!(out0[0].downcast_ref::<Scalar>().unwrap().value, 100.0);
        assert_eq!(out0[1].downcast_ref::<Scalar>().unwrap().value, 20.0);

        let nan_out = entity_indicator.update_bar(&Bar {
            time: timestamp,
            open: 100.0,
            high: f64::NAN,
            low: 90.0,
            close: 105.0,
            volume: 100.0,
        });
        assert!(nan_out[4].downcast_ref::<Band>().unwrap().is_empty());

        entity_indicator.update_quote(&Quote {
            time: timestamp,
            bid_price: 99.0,
            ask_price: 101.0,
            bid_size: 10.0,
            ask_size: 10.0,
        });
        entity_indicator.update_trade(&Trade {
            time: timestamp,
            price: 102.0,
            volume: 25.0,
        });
        let out3 = entity_indicator.update_scalar(&Scalar {
            time: timestamp,
            value: 105.0,
        });
        assert!(!out3[4].downcast_ref::<Band>().unwrap().is_empty());
    }
}
