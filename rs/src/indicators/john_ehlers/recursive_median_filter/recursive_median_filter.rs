use std::f64::consts::PI;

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

const MEDIAN_LENGTH: usize = 5;
const WARMUP_BARS: usize = MEDIAN_LENGTH - 1;
const MIN_LOWPASS_PERIOD: f64 = 4.0;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum RecursiveMedianFilterOutput {
    Value = 1,
}

pub type OutputKind = RecursiveMedianFilterOutput;

impl RecursiveMedianFilterOutput {
    pub fn as_str(self) -> &'static str {
        match self {
            Self::Value => "value",
        }
    }
}

impl std::fmt::Display for RecursiveMedianFilterOutput {
    fn fmt(&self, formatter: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        formatter.write_str(self.as_str())
    }
}

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct RecursiveMedianFilterParams {
    pub lowpass_period: f64,
    pub bar_component: Option<BarComponent>,
    pub quote_component: Option<QuoteComponent>,
    pub trade_component: Option<TradeComponent>,
}

pub type Params = RecursiveMedianFilterParams;

impl Default for RecursiveMedianFilterParams {
    fn default() -> Self {
        Self {
            lowpass_period: 12.0,
            bar_component: None,
            quote_component: None,
            trade_component: None,
        }
    }
}

pub fn default_params() -> RecursiveMedianFilterParams {
    RecursiveMedianFilterParams::default()
}

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct RecursiveMedianFilterState {
    pub accepted_samples: usize,
    pub window_count: usize,
    pub recursive_median: f64,
}

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct ResolvedRecursiveMedianFilterParams {
    pub lowpass_period: f64,
}

fn format_number(number: f64) -> String {
    let normalized = if number == 0.0 { 0.0 } else { number };
    format!("{normalized}")
}

fn sort5(values: &mut [f64; MEDIAN_LENGTH]) {
    for outer in 1..MEDIAN_LENGTH {
        let current = values[outer];
        let mut inner = outer;
        while inner > 0 && values[inner - 1] > current {
            values[inner] = values[inner - 1];
            inner -= 1;
        }
        values[inner] = current;
    }
}

pub fn mnemonic(params: &RecursiveMedianFilterParams) -> String {
    let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
    let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
    let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);
    let suffix = component_triple_mnemonic(bar_comp, quote_comp, trade_comp);
    let period_text = format_number(params.lowpass_period);
    format!("rmf({period_text}{suffix})")
}

pub struct RecursiveMedianFilter {
    line: LineIndicator,
    metadata: Metadata,
    parameters: ResolvedRecursiveMedianFilterParams,
    alpha: f64,
    prices: [f64; MEDIAN_LENGTH],
    window_count: usize,
    write_index: usize,
    samples_seen: usize,
    recursive_median: f64,
    primed: bool,
    current_value: f64,
}

impl RecursiveMedianFilter {
    pub fn new(params: &RecursiveMedianFilterParams) -> Result<Self, String> {
        if !params.lowpass_period.is_finite() || params.lowpass_period <= MIN_LOWPASS_PERIOD {
            return Err(
                "invalid recursive median filter parameters: lowpass_period must be a finite real strictly greater than 4"
                    .to_string(),
            );
        }

        let angle = 2.0 * PI / params.lowpass_period;
        let cosine = angle.cos();
        let alpha = (cosine + angle.sin() - 1.0) / cosine;
        if !alpha.is_finite() || alpha <= 0.0 || alpha >= 1.0 {
            return Err(
                "invalid recursive median filter parameters: lowpass_period must produce a representable coefficient in (0, 1)"
                    .to_string(),
            );
        }

        let bar_comp = params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT);
        let quote_comp = params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT);
        let trade_comp = params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT);

        let bar_func = bar_component_value(bar_comp);
        let quote_func = quote_component_value(quote_comp);
        let trade_func = trade_component_value(trade_comp);

        let mnemonic_text = mnemonic(params);
        let description_text = format!("Recursive median filter {mnemonic_text}");
        let metadata = build_metadata(
            Identifier::RecursiveMedianFilter,
            &mnemonic_text,
            &description_text,
            &[OutputText {
                mnemonic: mnemonic_text.clone(),
                description: description_text.clone(),
            }],
        );
        let line = LineIndicator::new(
            mnemonic_text,
            description_text,
            bar_func,
            quote_func,
            trade_func,
        );

        Ok(Self {
            line,
            metadata,
            parameters: ResolvedRecursiveMedianFilterParams {
                lowpass_period: params.lowpass_period,
            },
            alpha,
            prices: [0.0; MEDIAN_LENGTH],
            window_count: 0,
            write_index: 0,
            samples_seen: 0,
            recursive_median: 0.0,
            primed: false,
            current_value: f64::NAN,
        })
    }

    pub fn new_default() -> Result<Self, String> {
        Self::new(&default_params())
    }

    pub fn default_instance() -> Result<Self, String> {
        Self::new_default()
    }

    pub fn reset(&mut self) {
        self.prices = [0.0; MEDIAN_LENGTH];
        self.window_count = 0;
        self.write_index = 0;
        self.samples_seen = 0;
        self.recursive_median = 0.0;
        self.primed = false;
        self.current_value = f64::NAN;
    }

    pub fn parameters(&self) -> ResolvedRecursiveMedianFilterParams {
        self.parameters
    }

    pub fn lowpass_period(&self) -> f64 {
        self.parameters.lowpass_period
    }

    pub fn warmup_bars(&self) -> usize {
        WARMUP_BARS
    }

    pub fn samples_seen(&self) -> usize {
        self.samples_seen
    }

    pub fn value(&self) -> f64 {
        self.current_value
    }

    pub fn state(&self) -> RecursiveMedianFilterState {
        RecursiveMedianFilterState {
            accepted_samples: self.samples_seen,
            window_count: self.window_count,
            recursive_median: self.recursive_median,
        }
    }

    pub fn mnemonic_str(&self) -> &str {
        &self.line.mnemonic
    }

    pub fn try_update(&mut self, sample: f64) -> Result<f64, String> {
        if sample.is_infinite() {
            return Err("sample must be finite or NaN".to_string());
        }
        if sample.is_nan() {
            return Ok(f64::NAN);
        }

        let write_slot = self.write_index;
        let next_write = (write_slot + 1) % MEDIAN_LENGTH;
        let next_count = if self.window_count < MEDIAN_LENGTH {
            self.window_count + 1
        } else {
            MEDIAN_LENGTH
        };

        if next_count < MEDIAN_LENGTH {
            self.prices[write_slot] = sample;
            self.write_index = next_write;
            self.window_count = next_count;
            self.samples_seen += 1;
            self.recursive_median = 0.0;
            self.primed = false;
            self.current_value = f64::NAN;
            return Ok(f64::NAN);
        }

        let mut ordered = self.prices;
        ordered[write_slot] = sample;
        sort5(&mut ordered);
        let median_price = ordered[2];

        let next_rm = self.alpha * median_price + (1.0 - self.alpha) * self.recursive_median;
        if !next_rm.is_finite() {
            return Err("indicator arithmetic overflowed".to_string());
        }

        self.prices[write_slot] = sample;
        self.write_index = next_write;
        self.window_count = next_count;
        self.samples_seen += 1;
        self.recursive_median = next_rm;
        self.primed = true;
        self.current_value = next_rm;

        Ok(next_rm)
    }

    pub fn update(&mut self, sample: f64) -> f64 {
        self.try_update(sample)
            .unwrap_or_else(|reason| panic!("RecursiveMedianFilter::update failed: {reason}"))
    }
}

impl Indicator for RecursiveMedianFilter {
    fn is_primed(&self) -> bool {
        self.primed
    }

    fn metadata(&self) -> Metadata {
        self.metadata.clone()
    }

    fn update_scalar(&mut self, sample: &Scalar) -> Output {
        let computed = self.update(sample.value);
        vec![Box::new(Scalar::new(sample.time, computed))]
    }

    fn update_bar(&mut self, sample: &Bar) -> Output {
        let price = (self.line.bar_func)(sample);
        let computed = self.update(price);
        vec![Box::new(Scalar::new(sample.time, computed))]
    }

    fn update_quote(&mut self, sample: &Quote) -> Output {
        let price = (self.line.quote_func)(sample);
        let computed = self.update(price);
        vec![Box::new(Scalar::new(sample.time, computed))]
    }

    fn update_trade(&mut self, sample: &Trade) -> Output {
        let price = (self.line.trade_func)(sample);
        let computed = self.update(price);
        vec![Box::new(Scalar::new(sample.time, computed))]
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
    use crate::indicators::john_ehlers::recursive_median_filter::testdata as fixtures;
    use crate::indicators::john_ehlers::recursive_median_filter::testdata::testdata as inputs;

    const FIXTURE_TOLERANCE: f64 = 5e-12;
    const EXACT_TOLERANCE: f64 = 1e-13;

    fn article_reference(prices: &[f64], lowpass_period: f64) -> Vec<f64> {
        let angle = 2.0 * PI / lowpass_period;
        let cosine = angle.cos();
        let alpha = (cosine + angle.sin() - 1.0) / cosine;
        let mut outputs = vec![f64::NAN; prices.len().min(4)];
        let mut recursive_median = 0.0;
        for step in 4..prices.len() {
            let mut window = [0.0; 5];
            window.copy_from_slice(&prices[step - 4..=step]);
            sort5(&mut window);
            recursive_median = alpha * window[2] + (1.0 - alpha) * recursive_median;
            outputs.push(recursive_median);
        }
        outputs
    }

    fn assert_close_or_nan(actual: f64, expected: f64, tolerance: f64, context: &str) {
        if expected.is_nan() {
            assert!(actual.is_nan(), "{context}: expected NaN, got {actual}");
        } else {
            assert!(
                actual.is_finite() && (actual - expected).abs() <= tolerance,
                "{context}: expected {expected:.17}, got {actual:.17} (diff {:.3e})",
                (actual - expected).abs()
            );
        }
    }

    #[test]
    fn test_all_12_reference_fixtures() {
        let close = inputs::test_input();
        assert_eq!(close.len(), 252);

        let cases: [(&str, f64, Vec<f64>); 12] = [
            ("LP4_5", 4.5, fixtures::expected_lp4_5()),
            ("LP5", 5.0, fixtures::expected_lp5()),
            ("LP6", 6.0, fixtures::expected_lp6()),
            ("LP8", 8.0, fixtures::expected_lp8()),
            ("LP12", 12.0, fixtures::expected_lp12()),
            ("LP16", 16.0, fixtures::expected_lp16()),
            ("LP24", 24.0, fixtures::expected_lp24()),
            ("LP30", 30.0, fixtures::expected_lp30()),
            ("LP40", 40.0, fixtures::expected_lp40()),
            ("LP100", 100.0, fixtures::expected_lp100()),
            ("LP252", 252.0, fixtures::expected_lp252()),
            ("LP500", 500.0, fixtures::expected_lp500()),
        ];

        for (label, lowpass_period, expected) in cases {
            assert_eq!(expected.len(), 252, "{label} length");
            let mut indicator = RecursiveMedianFilter::new(&RecursiveMedianFilterParams {
                lowpass_period,
                ..default_params()
            })
            .unwrap();
            assert_eq!(indicator.warmup_bars(), 4);
            assert!(!indicator.is_primed());
            assert!(indicator.value().is_nan());

            let exact_expected = article_reference(&close, lowpass_period);
            for (bar_index, &price) in close.iter().enumerate() {
                let actual = indicator.update(price);
                assert_eq!(indicator.samples_seen(), bar_index + 1);
                if bar_index < WARMUP_BARS {
                    assert!(!indicator.is_primed(), "{label}[{bar_index}] warmup");
                    assert!(actual.is_nan(), "{label}[{bar_index}] warmup NaN");
                    assert_eq!(indicator.state().recursive_median, 0.0);
                } else {
                    assert!(indicator.is_primed(), "{label}[{bar_index}] primed");
                }
                assert_close_or_nan(
                    actual,
                    expected[bar_index],
                    FIXTURE_TOLERANCE,
                    &format!("{label}[{bar_index}]"),
                );
                assert_close_or_nan(
                    actual,
                    exact_expected[bar_index],
                    EXACT_TOLERANCE,
                    &format!("{label} exact[{bar_index}]"),
                );
                assert_close_or_nan(
                    indicator.value(),
                    expected[bar_index],
                    FIXTURE_TOLERANCE,
                    &format!("{label} value()[{bar_index}]"),
                );
            }
        }
    }

    #[test]
    fn test_mnemonic_metadata_and_descriptor() {
        assert_eq!(format_number(-0.0), "0");
        assert_eq!(mnemonic(&default_params()), "rmf(12)");
        assert_eq!(
            mnemonic(&RecursiveMedianFilterParams {
                lowpass_period: 4.5,
                ..default_params()
            }),
            "rmf(4.5)"
        );
        assert_eq!(
            mnemonic(&RecursiveMedianFilterParams {
                lowpass_period: 16.0,
                bar_component: Some(BarComponent::Open),
                ..default_params()
            }),
            "rmf(16, o)"
        );
        assert_eq!(
            mnemonic(&RecursiveMedianFilterParams {
                lowpass_period: 16.0,
                quote_component: Some(QuoteComponent::Bid),
                ..default_params()
            }),
            "rmf(16, b)"
        );
        assert_eq!(
            mnemonic(&RecursiveMedianFilterParams {
                lowpass_period: 16.0,
                trade_component: Some(TradeComponent::Volume),
                ..default_params()
            }),
            "rmf(16, v)"
        );
        assert_eq!(
            mnemonic(&RecursiveMedianFilterParams {
                lowpass_period: 16.0,
                bar_component: Some(BarComponent::Median),
                quote_component: Some(QuoteComponent::Bid),
                ..default_params()
            }),
            "rmf(16, hl/2, b)"
        );
        assert_eq!(
            mnemonic(&RecursiveMedianFilterParams {
                lowpass_period: 16.0,
                bar_component: Some(BarComponent::Typical),
                trade_component: Some(TradeComponent::Volume),
                ..default_params()
            }),
            "rmf(16, hlc/3, v)"
        );
        assert_eq!(
            mnemonic(&RecursiveMedianFilterParams {
                lowpass_period: 16.0,
                quote_component: Some(QuoteComponent::Ask),
                trade_component: Some(TradeComponent::Volume),
                ..default_params()
            }),
            "rmf(16, a, v)"
        );
        assert_eq!(
            mnemonic(&RecursiveMedianFilterParams {
                lowpass_period: 16.0,
                bar_component: Some(BarComponent::Average),
                quote_component: Some(QuoteComponent::Ask),
                trade_component: Some(TradeComponent::Volume),
            }),
            "rmf(16, ohlc/4, a, v)"
        );

        let indicator = RecursiveMedianFilter::new_default().unwrap();
        let meta = indicator.metadata();
        assert_eq!(meta.identifier, Identifier::RecursiveMedianFilter);
        assert_eq!(meta.mnemonic, "rmf(12)");
        assert_eq!(meta.description, "Recursive median filter rmf(12)");
        assert_eq!(meta.outputs.len(), 1);
        assert_eq!(
            meta.outputs[0].kind,
            RecursiveMedianFilterOutput::Value as i32
        );
        assert_eq!(meta.outputs[0].shape, Shape::Scalar);
        assert_eq!(meta.outputs[0].mnemonic, "rmf(12)");

        let descriptor = descriptor_of(Identifier::RecursiveMedianFilter).unwrap();
        assert_eq!(descriptor.family, "John Ehlers");
        assert_eq!(descriptor.adaptivity, Adaptivity::Static);
        assert_eq!(descriptor.input_requirement, InputRequirement::ScalarInput);
        assert_eq!(descriptor.volume_usage, VolumeUsage::NoVolume);
        assert_eq!(descriptor.outputs.len(), 1);
        assert_eq!(descriptor.outputs[0].kind, 1);
        assert_eq!(descriptor.outputs[0].shape, Shape::Scalar);
        assert_eq!(descriptor.outputs[0].role, Role::Smoother);
        assert_eq!(descriptor.outputs[0].pane, Pane::Price);
    }

    #[test]
    fn test_entity_adapters_match_scalar_stream() {
        let open = inputs::test_open();
        let high = inputs::test_high();
        let low = inputs::test_low();
        let close = inputs::test_input();
        let expected_lp12 = fixtures::expected_lp12();

        let mut via_bar_close = RecursiveMedianFilter::new_default().unwrap();
        let mut via_bar_median = RecursiveMedianFilter::new(&RecursiveMedianFilterParams {
            lowpass_period: 12.0,
            bar_component: Some(BarComponent::Median),
            ..default_params()
        })
        .unwrap();
        let mut via_bar_median_ref = RecursiveMedianFilter::new_default().unwrap();
        let mut via_scalar = RecursiveMedianFilter::new_default().unwrap();
        let mut via_quote = RecursiveMedianFilter::new_default().unwrap();
        let mut via_trade = RecursiveMedianFilter::new_default().unwrap();

        for bar_index in 0..close.len() {
            let close_price = close[bar_index];
            let high_price = high[bar_index];
            let low_price = low[bar_index];
            let open_price = open[bar_index];
            let timestamp = (bar_index + 1) as i64;

            let bar = Bar::new(
                timestamp,
                open_price,
                high_price,
                low_price,
                close_price,
                1000.0,
            );
            let scalar = Scalar::new(timestamp, close_price);
            let quote = Quote::new(timestamp, close_price, close_price, 10.0, 10.0);
            let trade = Trade::new(timestamp, close_price, 50.0);

            let bar_out = via_bar_close.update_bar(&bar)[0]
                .downcast_ref::<Scalar>()
                .unwrap()
                .value;
            let scalar_out = via_scalar.update_scalar(&scalar)[0]
                .downcast_ref::<Scalar>()
                .unwrap()
                .value;
            let quote_out = via_quote.update_quote(&quote)[0]
                .downcast_ref::<Scalar>()
                .unwrap()
                .value;
            let trade_out = via_trade.update_trade(&trade)[0]
                .downcast_ref::<Scalar>()
                .unwrap()
                .value;

            assert_close_or_nan(bar_out, expected_lp12[bar_index], FIXTURE_TOLERANCE, "bar close");
            assert_close_or_nan(bar_out, scalar_out, EXACT_TOLERANCE, "bar vs scalar");
            assert_close_or_nan(quote_out, scalar_out, EXACT_TOLERANCE, "quote vs scalar");
            assert_close_or_nan(trade_out, scalar_out, EXACT_TOLERANCE, "trade vs scalar");

            let bar_med_out = via_bar_median.update_bar(&bar)[0]
                .downcast_ref::<Scalar>()
                .unwrap()
                .value;
            let expected_med = via_bar_median_ref.update(0.5 * (high_price + low_price));
            assert_close_or_nan(bar_med_out, expected_med, EXACT_TOLERANCE, "bar median");
        }
    }

    #[test]
    fn test_nan_skip_inf_rejection_reset_and_validation() {
        for bad_period in [
            -1.0,
            0.0,
            1.0,
            2.0,
            3.0,
            4.0,
            f64::NAN,
            f64::INFINITY,
            f64::NEG_INFINITY,
            1e300,
        ] {
            assert!(
                RecursiveMedianFilter::new(&RecursiveMedianFilterParams {
                    lowpass_period: bad_period,
                    ..default_params()
                })
                .is_err(),
                "expected error for lowpass_period {bad_period}"
            );
        }

        let close = inputs::test_input();
        let expected_lp16 = fixtures::expected_lp16();
        let mut subject = RecursiveMedianFilter::new(&RecursiveMedianFilterParams {
            lowpass_period: 16.0,
            ..default_params()
        })
        .unwrap();

        for (bar_index, &close_price) in close.iter().enumerate() {
            if matches!(bar_index, 0 | 3 | 4 | 25) {
                let before_state = subject.state();
                let nan_out = subject.update(f64::NAN);
                assert!(nan_out.is_nan());
                assert_eq!(subject.state(), before_state);
            }
            let snapshot = subject.state();
            assert!(subject.try_update(f64::INFINITY).is_err());
            assert!(subject.try_update(f64::NEG_INFINITY).is_err());
            assert_eq!(subject.state(), snapshot);

            assert_close_or_nan(
                subject.update(close_price),
                expected_lp16[bar_index],
                FIXTURE_TOLERANCE,
                &format!("nan skip[{bar_index}]"),
            );
        }

        subject.reset();
        let fresh = RecursiveMedianFilter::new(&RecursiveMedianFilterParams {
            lowpass_period: 16.0,
            ..default_params()
        })
        .unwrap();
        assert_eq!(subject.state(), fresh.state());
        assert!(!subject.is_primed());
        assert!(subject.value().is_nan());
        for (bar_index, &close_price) in close.iter().enumerate() {
            assert_close_or_nan(
                subject.update(close_price),
                expected_lp16[bar_index],
                FIXTURE_TOLERANCE,
                &format!("reset[{bar_index}]"),
            );
        }
    }
}
