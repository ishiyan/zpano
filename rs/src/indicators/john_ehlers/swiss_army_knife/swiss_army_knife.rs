use std::f64::consts::{PI, SQRT_2};

use crate::entities::bar::Bar;
use crate::entities::bar_component::{
    BarComponent, DEFAULT_BAR_COMPONENT, component_value as bar_component_value,
};
use crate::entities::quote::Quote;
use crate::entities::quote_component::{
    DEFAULT_QUOTE_COMPONENT, QuoteComponent, component_value as quote_component_value,
};
use crate::entities::scalar::Scalar;
use crate::entities::trade::Trade;
use crate::entities::trade_component::{
    DEFAULT_TRADE_COMPONENT, TradeComponent, component_value as trade_component_value,
};
use crate::indicators::core::build_metadata::{OutputText, build_metadata};
use crate::indicators::core::component_triple_mnemonic::component_triple_mnemonic;
use crate::indicators::core::identifier::Identifier;
use crate::indicators::core::indicator::{Indicator, Output};
use crate::indicators::core::line_indicator::LineIndicator;
use crate::indicators::core::metadata::Metadata;

/// The nine executable filter modes from Ehlers' article.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum SwissArmyKnifeFilterType {
    Ema,
    Sma,
    Gauss,
    Butter,
    Smooth,
    Hp,
    TwoPoleHighPass,
    Bp,
    Bs,
}

impl SwissArmyKnifeFilterType {
    /// Returns the case-sensitive mode name used in JSON and mnemonics.
    pub fn as_str(self) -> &'static str {
        match self {
            Self::Ema => "EMA",
            Self::Sma => "SMA",
            Self::Gauss => "Gauss",
            Self::Butter => "Butter",
            Self::Smooth => "Smooth",
            Self::Hp => "HP",
            Self::TwoPoleHighPass => "2PHP",
            Self::Bp => "BP",
            Self::Bs => "BS",
        }
    }

    /// Parses a case-sensitive mode name.
    pub fn from_str(text: &str) -> Option<Self> {
        Some(match text {
            "EMA" => Self::Ema,
            "SMA" => Self::Sma,
            "Gauss" => Self::Gauss,
            "Butter" => Self::Butter,
            "Smooth" => Self::Smooth,
            "HP" => Self::Hp,
            "2PHP" => Self::TwoPoleHighPass,
            "BP" => Self::Bp,
            "BS" => Self::Bs,
            _ => return None,
        })
    }
}

/// Output kinds for the Swiss Army Knife.
#[repr(u8)]
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum SwissArmyKnifeOutput {
    /// The filtered sample.
    Value = 1,
}

/// Configuration for Ehlers' Swiss Army Knife (SAKN).
#[derive(Debug, Clone, Copy)]
pub struct SwissArmyKnifeParams {
    pub filter_type: SwissArmyKnifeFilterType,
    /// Number of startup observations and, for SMA, the averaging length.
    pub n: usize,
    /// Frequency coefficient period in bars. SMA and Smooth ignore it.
    pub period: f64,
    /// Relative bandwidth for BP and BS.
    pub delta: f64,
    /// Bar input component, defaulting to Close.
    pub bar_component: Option<BarComponent>,
    /// Quote input component, defaulting to Mid.
    pub quote_component: Option<QuoteComponent>,
    /// Trade input component, defaulting to Price.
    pub trade_component: Option<TradeComponent>,
}

impl Default for SwissArmyKnifeParams {
    fn default() -> Self {
        Self {
            filter_type: SwissArmyKnifeFilterType::Bp,
            n: 0,
            period: 20.0,
            delta: 0.1,
            bar_component: None,
            quote_component: None,
            trade_component: None,
        }
    }
}

/// Returns the defaults from the MESA implementation.
pub fn default_params() -> SwissArmyKnifeParams {
    SwissArmyKnifeParams::default()
}

/// Returns the mnemonic for this configuration.
pub fn mnemonic(params: &SwissArmyKnifeParams) -> String {
    let suffix = component_triple_mnemonic(
        params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT),
        params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT),
        params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT),
    );
    format!(
        "sakn({}, {}, {}, {}{suffix})",
        params.filter_type.as_str(),
        params.n,
        params.period,
        params.delta
    )
}

struct Coefficients {
    c0: f64,
    c1: f64,
    b0: f64,
    b1: f64,
    b2: f64,
    a1: f64,
    a2: f64,
}

fn filter_coefficients(params: &SwissArmyKnifeParams) -> Coefficients {
    use SwissArmyKnifeFilterType::*;
    let mut c = Coefficients {
        c0: 1.0,
        c1: 0.0,
        b0: 1.0,
        b1: 0.0,
        b2: 0.0,
        a1: 0.0,
        a2: 0.0,
    };
    let angle = 2.0 * PI / params.period;
    match params.filter_type {
        Ema | Hp => {
            let cosine = angle.cos();
            let alpha = (cosine + angle.sin() - 1.0) / cosine;
            c.a1 = 1.0 - alpha;
            if params.filter_type == Ema {
                c.b0 = alpha;
            } else {
                c.c0 = 1.0 - alpha / 2.0;
                c.b1 = -1.0;
            }
        }
        Sma => {
            c.b0 = 1.0 / params.n as f64;
            c.c1 = c.b0;
            c.a1 = 1.0;
        }
        Gauss | Butter | TwoPoleHighPass => {
            let beta = (1.0 + SQRT_2) * (1.0 - angle.cos());
            let alpha = -beta + (beta * beta + 2.0 * beta).sqrt();
            c.a1 = 2.0 * (1.0 - alpha);
            c.a2 = -(1.0 - alpha) * (1.0 - alpha);
            match params.filter_type {
                Gauss => c.c0 = alpha * alpha,
                Butter => {
                    c.c0 = alpha * alpha / 4.0;
                    c.b1 = 2.0;
                    c.b2 = 1.0;
                }
                TwoPoleHighPass => {
                    c.c0 = (1.0 - alpha / 2.0) * (1.0 - alpha / 2.0);
                    c.b1 = -2.0;
                    c.b2 = 1.0;
                }
                _ => unreachable!(),
            }
        }
        Smooth => {
            c.c0 = 0.25;
            c.b1 = 2.0;
            c.b2 = 1.0;
        }
        Bp | Bs => {
            let beta = angle.cos();
            let gamma = 1.0 / (4.0 * PI * params.delta / params.period).cos();
            let alpha = gamma - (gamma * gamma - 1.0).sqrt();
            c.a1 = beta * (1.0 + alpha);
            c.a2 = -alpha;
            if params.filter_type == Bp {
                c.c0 = (1.0 - alpha) / 2.0;
                c.b2 = -1.0;
            } else {
                c.c0 = (1.0 + alpha) / 2.0;
                c.b1 = -2.0 * beta;
                c.b2 = 1.0;
            }
        }
    }
    c
}

/// Streams one of Ehlers' nine filters using the source startup gate.
pub struct SwissArmyKnife {
    line: LineIndicator,
    metadata: Metadata,
    filter_type: SwissArmyKnifeFilterType,
    n: usize,
    coefficients: Coefficients,
    history: Vec<f64>,
    write_index: usize,
    remaining: usize,
    filtered: f64,
    previous_filtered: f64,
    current_value: f64,
}

impl SwissArmyKnife {
    /// Creates an indicator using the supplied parameters.
    ///
    /// # Errors
    ///
    /// Returns an error if the filter parameters are out of range or the history cannot be allocated.
    pub fn new(params: &SwissArmyKnifeParams) -> Result<Self, String> {
        if params.filter_type == SwissArmyKnifeFilterType::Sma && params.n == 0 {
            return Err("SMA requires n >= 1".to_string());
        }
        if !params.period.is_finite() || params.period <= 4.0 {
            return Err("period must be finite and exceed 4 bars".to_string());
        }
        if !(0.05..=0.5).contains(&params.delta) {
            return Err("delta must be in [0.05, 0.5]".to_string());
        }
        let text = mnemonic(params);
        let description = format!("Swiss Army Knife (SAKN) {text}");
        let line = LineIndicator::new(
            text,
            description,
            bar_component_value(params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT)),
            quote_component_value(params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT)),
            trade_component_value(params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT)),
        );
        let metadata = build_metadata(
            Identifier::SwissArmyKnife,
            &line.mnemonic,
            &line.description,
            &[OutputText {
                mnemonic: line.mnemonic.clone(),
                description: line.description.clone(),
            }],
        );
        let length = params.n.max(2);
        let mut history = Vec::new();
        history
            .try_reserve_exact(length)
            .map_err(|error| format!("cannot allocate filter history: {error}"))?;
        history.resize(length, 0.0);
        Ok(Self {
            line,
            metadata,
            filter_type: params.filter_type,
            n: params.n,
            coefficients: filter_coefficients(params),
            history,
            write_index: 0,
            remaining: params.n,
            filtered: 0.0,
            previous_filtered: 0.0,
            current_value: f64::NAN,
        })
    }

    /// Restores zero prehistory and restarts priming.
    pub fn reset(&mut self) {
        self.history.fill(0.0);
        self.write_index = 0;
        self.remaining = self.n;
        self.filtered = 0.0;
        self.previous_filtered = 0.0;
        self.current_value = f64::NAN;
    }

    /// Returns the number of accepted observations before the first output.
    pub fn warmup_bars(&self) -> usize {
        self.n
    }

    /// Returns the latest visible output.
    pub fn value(&self) -> f64 {
        self.current_value
    }

    /// Consumes a sample and skips NaN without affecting the stream.
    ///
    /// # Errors
    ///
    /// Returns an error for infinity or non-finite candidate arithmetic.
    pub fn try_update(&mut self, sample: f64) -> Result<f64, String> {
        if sample.is_nan() {
            return Ok(f64::NAN);
        }
        if !sample.is_finite() {
            return Err("sample must be finite or NaN".to_string());
        }

        let length = self.history.len();
        let filtered = if self.remaining > 0 {
            match self.filter_type {
                SwissArmyKnifeFilterType::Hp | SwissArmyKnifeFilterType::TwoPoleHighPass => 0.0,
                SwissArmyKnifeFilterType::Smooth => self.filtered,
                _ => sample,
            }
        } else {
            let input1 = self.history[(self.write_index + length - 1) % length];
            let input2 = self.history[(self.write_index + length - 2) % length];
            let delayed = if self.n == 0 {
                sample
            } else {
                self.history[(self.write_index + length - self.n) % length]
            };
            let c = &self.coefficients;
            let candidate = c.c0 * (c.b0 * sample + c.b1 * input1 + c.b2 * input2)
                + c.a1 * self.filtered
                + c.a2 * self.previous_filtered
                - c.c1 * delayed;
            if !candidate.is_finite() {
                return Err("non-finite filter arithmetic".to_string());
            }
            candidate
        };
        self.history[self.write_index] = sample;
        self.write_index = (self.write_index + 1) % length;
        self.previous_filtered = self.filtered;
        self.filtered = filtered;
        if self.remaining > 0 {
            self.remaining -= 1;
            return Ok(f64::NAN);
        }
        self.current_value = filtered;
        Ok(filtered)
    }

    /// Consumes a sample.
    ///
    /// # Panics
    ///
    /// Panics for infinity or non-finite candidate arithmetic.
    pub fn update(&mut self, sample: f64) -> f64 {
        self.try_update(sample)
            .expect("SwissArmyKnife::update: invalid sample or non-finite filter arithmetic")
    }

    fn update_entity(&mut self, time: i64, sample: f64) -> Output {
        vec![Box::new(Scalar::new(time, self.update(sample)))]
    }
}

impl Indicator for SwissArmyKnife {
    fn is_primed(&self) -> bool {
        !self.current_value.is_nan()
    }

    fn metadata(&self) -> Metadata {
        self.metadata.clone()
    }

    fn update_scalar(&mut self, sample: &Scalar) -> Output {
        self.update_entity(sample.time, sample.value)
    }

    fn update_bar(&mut self, sample: &Bar) -> Output {
        let value = (self.line.bar_func)(sample);
        self.update_entity(sample.time, value)
    }

    fn update_quote(&mut self, sample: &Quote) -> Output {
        let value = (self.line.quote_func)(sample);
        self.update_entity(sample.time, value)
    }

    fn update_trade(&mut self, sample: &Trade) -> Output {
        let value = (self.line.trade_func)(sample);
        self.update_entity(sample.time, value)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::indicators::core::outputs::shape::Shape;
    use crate::indicators::factory::create_indicator;
    use crate::indicators::john_ehlers::swiss_army_knife::testdata::testdata as fixture;

    fn assert_value(actual: f64, expected: f64, index: usize) {
        if expected.is_nan() {
            assert!(
                actual.is_nan(),
                "sample {index}: expected NaN, got {actual}"
            );
        } else {
            assert!(
                (actual - expected).abs() <= 3e-11 * expected.abs().max(1.0),
                "sample {index}: got {actual:.17}, want {expected:.17}"
            );
        }
    }

    #[test]
    fn reference_cases() {
        use SwissArmyKnifeFilterType::*;
        type Case = (SwissArmyKnifeFilterType, usize, f64, f64, fn() -> Vec<f64>);
        let cases: [Case; 36] = [
            (Ema, 0, 20.0, 0.1, fixture::expected_tema_n0_p20_d0_1),
            (Sma, 20, 20.0, 0.1, fixture::expected_tsma_n20_p20_d0_1),
            (Gauss, 0, 20.0, 0.1, fixture::expected_tgauss_n0_p20_d0_1),
            (Butter, 0, 20.0, 0.1, fixture::expected_tbutter_n0_p20_d0_1),
            (Smooth, 0, 20.0, 0.1, fixture::expected_tsmooth_n0_p20_d0_1),
            (Hp, 0, 20.0, 0.1, fixture::expected_thp_n0_p20_d0_1),
            (
                TwoPoleHighPass,
                0,
                20.0,
                0.1,
                fixture::expected_t2php_n0_p20_d0_1,
            ),
            (Bp, 0, 20.0, 0.1, fixture::expected_tbp_n0_p20_d0_1),
            (Bs, 0, 20.0, 0.1, fixture::expected_tbs_n0_p20_d0_1),
            (Ema, 0, 5.0, 0.1, fixture::expected_tema_n0_p5_d0_1),
            (Gauss, 0, 5.0, 0.1, fixture::expected_tgauss_n0_p5_d0_1),
            (Butter, 0, 5.0, 0.1, fixture::expected_tbutter_n0_p5_d0_1),
            (Hp, 0, 5.0, 0.1, fixture::expected_thp_n0_p5_d0_1),
            (
                TwoPoleHighPass,
                0,
                5.0,
                0.1,
                fixture::expected_t2php_n0_p5_d0_1,
            ),
            (Bp, 0, 5.0, 0.1, fixture::expected_tbp_n0_p5_d0_1),
            (Bs, 0, 5.0, 0.1, fixture::expected_tbs_n0_p5_d0_1),
            (Ema, 0, 50.0, 0.1, fixture::expected_tema_n0_p50_d0_1),
            (Gauss, 0, 50.0, 0.1, fixture::expected_tgauss_n0_p50_d0_1),
            (Butter, 0, 50.0, 0.1, fixture::expected_tbutter_n0_p50_d0_1),
            (Hp, 0, 50.0, 0.1, fixture::expected_thp_n0_p50_d0_1),
            (
                TwoPoleHighPass,
                0,
                50.0,
                0.1,
                fixture::expected_t2php_n0_p50_d0_1,
            ),
            (Bp, 0, 50.0, 0.1, fixture::expected_tbp_n0_p50_d0_1),
            (Bs, 0, 50.0, 0.1, fixture::expected_tbs_n0_p50_d0_1),
            (Bp, 0, 20.0, 0.05, fixture::expected_tbp_n0_p20_d0_05),
            (Bs, 0, 20.0, 0.05, fixture::expected_tbs_n0_p20_d0_05),
            (Bp, 0, 20.0, 0.5, fixture::expected_tbp_n0_p20_d0_5),
            (Bs, 0, 20.0, 0.5, fixture::expected_tbs_n0_p20_d0_5),
            (Sma, 1, 20.0, 0.1, fixture::expected_tsma_n1_p20_d0_1),
            (Sma, 5, 20.0, 0.1, fixture::expected_tsma_n5_p20_d0_1),
            (Sma, 251, 20.0, 0.1, fixture::expected_tsma_n251_p20_d0_1),
            (Sma, 252, 20.0, 0.1, fixture::expected_tsma_n252_p20_d0_1),
            (Gauss, 5, 20.0, 0.1, fixture::expected_tgauss_n5_p20_d0_1),
            (Hp, 5, 20.0, 0.1, fixture::expected_thp_n5_p20_d0_1),
            (Bp, 5, 20.0, 0.1, fixture::expected_tbp_n5_p20_d0_1),
            (Smooth, 5, 20.0, 0.1, fixture::expected_tsmooth_n5_p20_d0_1),
            (Bp, 0, 20.5, 0.1, fixture::expected_tbp_n0_p20_5_d0_1),
        ];
        let close = fixture::test_input();
        assert_eq!(close.len(), 252);
        for (filter_type, n, period, delta, expected) in cases {
            let expected = expected();
            assert_eq!(expected.len(), 252);
            let params = SwissArmyKnifeParams {
                filter_type,
                n,
                period,
                delta,
                ..default_params()
            };
            let mut filter = SwissArmyKnife::new(&params).unwrap();
            assert_eq!(filter.warmup_bars(), n);
            assert!(!filter.is_primed() && filter.value().is_nan());
            for (i, (&sample, expected)) in close.iter().zip(expected).enumerate() {
                let actual = filter.update(sample);
                assert_value(actual, expected, i);
                assert_value(filter.value(), actual, i);
                assert_eq!(i >= n, filter.is_primed());
            }
        }
    }

    #[test]
    fn missing_invalid_and_reset() {
        let params = SwissArmyKnifeParams {
            filter_type: SwissArmyKnifeFilterType::Sma,
            n: 5,
            ..default_params()
        };
        let mut filter = SwissArmyKnife::new(&params).unwrap();
        for _ in 0..2 {
            assert!(!filter.is_primed() && filter.value().is_nan());
            for (i, (sample, expected)) in fixture::test_input()
                .into_iter()
                .zip(fixture::expected_tsma_n5_p20_d0_1())
                .enumerate()
            {
                let last = filter.value();
                let primed = filter.is_primed();
                assert!(filter.try_update(f64::NAN).unwrap().is_nan());
                assert!(filter.try_update(f64::INFINITY).is_err());
                assert!(filter.try_update(f64::NEG_INFINITY).is_err());
                assert_value(filter.value(), last, i);
                assert_eq!(filter.is_primed(), primed);
                assert_value(filter.update(sample), expected, i);
            }
            filter.reset();
        }
        let params = SwissArmyKnifeParams {
            filter_type: SwissArmyKnifeFilterType::Smooth,
            ..default_params()
        };
        let mut smooth = SwissArmyKnife::new(&params).unwrap();
        let last = smooth.update(1e308);
        for _ in 0..2 {
            assert_eq!(
                smooth.try_update(0.0).unwrap_err(),
                "non-finite filter arithmetic"
            );
            assert_eq!(smooth.value(), last);
        }
    }

    #[test]
    fn metadata_and_mnemonics() {
        let (bar, quote, trade) = (
            Some(BarComponent::Open),
            Some(QuoteComponent::Bid),
            Some(TradeComponent::Volume),
        );
        let cases = [
            (None, None, None, ""),
            (bar, None, None, ", o"),
            (None, quote, None, ", b"),
            (None, None, trade, ", v"),
            (bar, quote, None, ", o, b"),
            (bar, None, trade, ", o, v"),
            (None, quote, trade, ", b, v"),
        ];
        for (bar_component, quote_component, trade_component, suffix) in cases {
            let params = SwissArmyKnifeParams {
                filter_type: SwissArmyKnifeFilterType::TwoPoleHighPass,
                n: 5,
                period: 20.5,
                bar_component,
                quote_component,
                trade_component,
                ..default_params()
            };
            let expected = format!("sakn(2PHP, 5, 20.5, 0.1{suffix})");
            let metadata = SwissArmyKnife::new(&params).unwrap().metadata();
            assert_eq!(mnemonic(&params), expected);
            assert_eq!(metadata.identifier, Identifier::SwissArmyKnife);
            assert_eq!(metadata.mnemonic, expected);
            assert_eq!(
                metadata.description,
                format!("Swiss Army Knife (SAKN) {expected}")
            );
            assert_eq!(metadata.outputs.len(), 1);
            assert_eq!(metadata.outputs[0].kind, SwissArmyKnifeOutput::Value as i32);
            assert_eq!(metadata.outputs[0].shape, Shape::Scalar);
            assert_eq!(metadata.outputs[0].mnemonic, expected);
        }
    }

    #[test]
    fn entities_and_factory() {
        let id = Identifier::SwissArmyKnife;
        assert_eq!(id.as_str(), "swissArmyKnife");
        assert_eq!(Identifier::from_str("swissArmyKnife"), Some(id));
        assert_eq!(
            create_indicator(id, "{}").unwrap().metadata().mnemonic,
            "sakn(BP, 0, 20, 0.1)"
        );
        for invalid in [
            r#"{"filterType":"DFT"}"#,
            r#"{"filterType":"bp"}"#,
            r#"{"filterType":"SMA"}"#,
            r#"{"n":-1}"#,
            r#"{"n":true}"#,
            r#"{"n":1.5}"#,
            r#"{"period":4}"#,
            r#"{"period":null}"#,
            r#"{"delta":0.049}"#,
            r#"{"delta":0.501}"#,
            r#"{"barComponent":100}"#,
        ] {
            assert!(create_indicator(id, invalid).is_err(), "accepted {invalid}");
        }
        let options = r#"{"filterType":"Gauss","n":5,"period":20.5,"delta":0.05}"#;
        let configured = r#"{"filterType":"Gauss","n":5,"period":20.5,"delta":0.05,"barComponent":0,"quoteComponent":0,"tradeComponent":1}"#;
        let mut reference = create_indicator(id, options).unwrap();
        let mut bar = create_indicator(id, configured).unwrap();
        let mut quote = create_indicator(id, configured).unwrap();
        let mut trade = create_indicator(id, configured).unwrap();
        assert_eq!(
            bar.metadata().mnemonic,
            "sakn(Gauss, 5, 20.5, 0.05, o, b, v)"
        );
        let (opens, highs, lows) = (
            fixture::test_open(),
            fixture::test_high(),
            fixture::test_low(),
        );
        for (i, close) in fixture::test_input().into_iter().enumerate() {
            let (open, high, low) = (opens[i], highs[i], lows[i]);
            let time = 1000 + i as i64;
            let expected = reference.update_scalar(&Scalar::new(time, open));
            let target = expected[0].downcast_ref::<Scalar>().unwrap();
            let outputs = [
                bar.update_bar(&Bar::new(time, open, high, low, close, 1000.0)),
                quote.update_quote(&Quote::new(time, open, high, 1.0, 1.0)),
                trade.update_trade(&Trade::new(time, close, open)),
            ];
            for output in outputs {
                assert_eq!(output.len(), 1);
                let scalar = output[0].downcast_ref::<Scalar>().unwrap();
                assert_eq!(scalar.time, time);
                assert_value(scalar.value, target.value, i);
            }
        }
    }
}
