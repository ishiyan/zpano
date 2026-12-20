//! Ehlers' RSI with Noise Elimination Technology (TASC, December 2020).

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
use crate::indicators::core::metadata::Metadata;

/// Parameters for Ehlers' RSI with Noise Elimination Technology.
pub struct RsiNetParams {
    /// Number of consecutive price changes, at least one.
    pub rsi_length: usize,
    /// Number of valid MyRSIs ranked against time, from 2 through 100.
    pub net_length: usize,
    /// Bar component, defaulting to Close.
    pub bar_component: Option<BarComponent>,
    /// Quote component, defaulting to Mid.
    pub quote_component: Option<QuoteComponent>,
    /// Trade component, defaulting to Price.
    pub trade_component: Option<TradeComponent>,
}

impl Default for RsiNetParams {
    fn default() -> Self {
        Self {
            rsi_length: 14,
            net_length: 14,
            bar_component: None,
            quote_component: None,
            trade_component: None,
        }
    }
}

/// Describes the RSI NET outputs in display order.
#[repr(u8)]
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum RsiNetOutput {
    /// Unsmoothed normalized gain/loss imbalance.
    MyRsi = 1,
    /// Kendall tau-a of recent MyRSI values against time.
    Net = 2,
}

/// Returns the configured RSI NET mnemonic.
pub fn mnemonic(params: &RsiNetParams) -> String {
    let suffix = component_triple_mnemonic(
        params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT),
        params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT),
        params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT),
    );
    format!("rsin({}, {}{suffix})", params.rsi_length, params.net_length)
}

fn previous_index(index: usize, length: usize) -> usize {
    if index == 0 { length - 1 } else { index - 1 }
}

/// Ranks recent unsmoothed relative strength values against time.
pub struct RsiNet {
    bar_func: fn(&Bar) -> f64,
    quote_func: fn(&Quote) -> f64,
    trade_func: fn(&Trade) -> f64,
    metadata: Metadata,
    prices: Vec<f64>,
    rsi_history: Vec<f64>,
    rsi_length: usize,
    denominator: f64,
    rsi_count: usize,
    next_price_index: usize,
    next_rsi_index: usize,
    myrsi: f64,
    net: f64,
}

impl RsiNet {
    /// Creates an RSI NET instance using the supplied parameters.
    pub fn new(params: &RsiNetParams) -> Result<Self, String> {
        let rsi_length = params.rsi_length;
        let net_length = params.net_length;
        if rsi_length == 0 {
            return Err("RSIN RSI length must be a positive integer".into());
        }
        if !(2..=100).contains(&net_length) {
            return Err("RSIN NET length must be an integer from 2 through 100".into());
        }
        rsi_length
            .checked_add(net_length - 1)
            .ok_or("RSIN warmup length overflows")?;

        let label = mnemonic(params);
        let description = format!("RSI with Noise Elimination Technology (RSIN) {label}");
        let metadata = build_metadata(
            Identifier::RsiNet,
            &label,
            &description,
            &[
                OutputText {
                    mnemonic: format!("{label} myrsi"),
                    description: format!("{description} MyRSI"),
                },
                OutputText {
                    mnemonic: format!("{label} net"),
                    description: format!("{description} NET"),
                },
            ],
        );
        Ok(Self {
            bar_func: bar_component_value(params.bar_component.unwrap_or(DEFAULT_BAR_COMPONENT)),
            quote_func: quote_component_value(
                params.quote_component.unwrap_or(DEFAULT_QUOTE_COMPONENT),
            ),
            trade_func: trade_component_value(
                params.trade_component.unwrap_or(DEFAULT_TRADE_COMPONENT),
            ),
            metadata,
            prices: Vec::new(),
            rsi_history: vec![0.0; net_length],
            rsi_length,
            denominator: (net_length * (net_length - 1) / 2) as f64,
            rsi_count: 0,
            next_price_index: 0,
            next_rsi_index: 0,
            myrsi: f64::NAN,
            net: f64::NAN,
        })
    }

    /// Returns the configured number of consecutive price changes.
    pub fn rsi_length(&self) -> usize {
        self.rsi_length
    }

    /// Returns the configured number of MyRSI values to rank.
    pub fn net_length(&self) -> usize {
        self.rsi_history.len()
    }

    /// Returns the number of samples preceding the first MyRSI value.
    pub fn rsi_warmup_bars(&self) -> usize {
        self.rsi_length()
    }

    /// Returns the number of samples preceding the first NET value.
    pub fn net_warmup_bars(&self) -> usize {
        self.rsi_length() + (self.net_length() - 1)
    }

    /// Returns the number of samples preceding full priming.
    pub fn warmup_bars(&self) -> usize {
        self.net_warmup_bars()
    }

    /// Returns the latest MyRSI value.
    pub fn myrsi(&self) -> f64 {
        self.myrsi
    }

    /// Returns the latest NET value.
    pub fn net(&self) -> f64 {
        self.net
    }

    /// Discards accepted observations and restores the MyRSI seed.
    pub fn reset(&mut self) {
        self.prices.clear();
        self.rsi_count = 0;
        self.next_price_index = 0;
        self.next_rsi_index = 0;
        self.myrsi = f64::NAN;
        self.net = f64::NAN;
    }

    fn calculate_myrsi(&self, sample: f64) -> Result<f64, String> {
        let mut gains = 0.0;
        let mut losses = 0.0;
        let mut newer = sample;
        let mut index = self.next_price_index;
        for _ in 0..self.rsi_length() {
            index = previous_index(index, self.prices.len());
            let older = self.prices[index];
            let difference = newer - older;
            if !difference.is_finite() {
                return Err("RSIN price differences must be finite".into());
            }
            // Preserve the source's left association and newest-to-oldest order.
            if difference > 0.0 {
                gains = (gains + newer) - older;
            } else if difference < 0.0 {
                losses = (losses + older) - newer;
            }
            newer = older;
        }

        let movement = gains + losses;
        let imbalance = gains - losses;
        if !movement.is_finite() || !imbalance.is_finite() {
            return Err("RSIN gain/loss arithmetic must be finite".into());
        }
        if movement == 0.0 {
            return Ok(if self.rsi_count == 0 { 0.0 } else { self.myrsi });
        }
        let result = imbalance / movement;
        if !result.is_finite() {
            return Err("RSIN MyRSI must be finite".into());
        }
        Ok(result)
    }

    fn calculate_net(&self, myrsi: f64) -> Result<f64, String> {
        let mut numerator = 0;
        let mut older_index = self.next_rsi_index;
        // The candidate is at lag zero. Subtracting the sign of older minus
        // newer counts rising pairs positively and exact ties as zero.
        for i in 1..self.net_length() {
            older_index = previous_index(older_index, self.net_length());
            let older = self.rsi_history[older_index];
            let mut newer = myrsi;
            let mut newer_index = self.next_rsi_index;
            for _ in 0..i {
                let difference = older - newer;
                if !difference.is_finite() {
                    return Err("RSIN rank differences must be finite".into());
                }
                if difference > 0.0 {
                    numerator -= 1;
                } else if difference < 0.0 {
                    numerator += 1;
                }
                newer_index = previous_index(newer_index, self.net_length());
                newer = self.rsi_history[newer_index];
            }
        }
        Ok(f64::from(numerator) / self.denominator)
    }

    /// Processes one sample and returns (MyRSI, NET).
    /// Invalid input or arithmetic overflow leaves the indicator unchanged.
    pub fn try_update(&mut self, sample: f64) -> Result<(f64, f64), String> {
        if !sample.is_finite() {
            return Err("RSIN input must be finite".into());
        }

        let mut myrsi = f64::NAN;
        let mut net = f64::NAN;
        if self.prices.len() == self.rsi_length() {
            myrsi = self.calculate_myrsi(sample)?;
            if self.rsi_count >= self.net_length() - 1 {
                net = self.calculate_net(myrsi)?;
            }
            self.rsi_history[self.next_rsi_index] = myrsi;
            self.next_rsi_index = (self.next_rsi_index + 1) % self.net_length();
            self.rsi_count = (self.rsi_count + 1).min(self.net_length());
            self.prices[self.next_price_index] = sample;
            self.next_price_index = (self.next_price_index + 1) % self.rsi_length();
        } else {
            self.prices
                .try_reserve(1)
                .map_err(|error| error.to_string())?;
            self.prices.push(sample);
        }

        self.myrsi = myrsi;
        self.net = net;
        Ok((myrsi, net))
    }

    /// Processes one sample and panics on invalid input or arithmetic overflow.
    pub fn update(&mut self, sample: f64) -> (f64, f64) {
        self.try_update(sample).expect("invalid RSIN update")
    }
}

impl Indicator for RsiNet {
    fn is_primed(&self) -> bool {
        self.rsi_count == self.net_length()
    }

    fn metadata(&self) -> Metadata {
        self.metadata.clone()
    }

    fn update_scalar(&mut self, sample: &Scalar) -> Output {
        let (myrsi, net) = self.update(sample.value);
        vec![
            Box::new(Scalar::new(sample.time, myrsi)),
            Box::new(Scalar::new(sample.time, net)),
        ]
    }

    fn update_bar(&mut self, sample: &Bar) -> Output {
        let value = (self.bar_func)(sample);
        self.update_scalar(&Scalar::new(sample.time, value))
    }

    fn update_quote(&mut self, sample: &Quote) -> Output {
        let value = (self.quote_func)(sample);
        self.update_scalar(&Scalar::new(sample.time, value))
    }

    fn update_trade(&mut self, sample: &Trade) -> Output {
        let value = (self.trade_func)(sample);
        self.update_scalar(&Scalar::new(sample.time, value))
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::indicators::core::outputs::shape::Shape;
    use crate::indicators::factory::factory::create_indicator;
    use crate::indicators::john_ehlers::rsi_net::testdata::testdata;

    fn subject(rsi_length: usize, net_length: usize) -> RsiNet {
        RsiNet::new(&RsiNetParams {
            rsi_length,
            net_length,
            ..Default::default()
        })
        .unwrap()
    }

    fn compare(actual: (f64, f64), expected: (f64, f64), i: usize) {
        for (value, want) in [(actual.0, expected.0), (actual.1, expected.1)] {
            if want.is_nan() {
                assert!(value.is_nan(), "sample {i}: got {value}, expected NaN");
            } else {
                assert!(
                    (value - want).abs() <= 1e-13,
                    "sample {i}: got {value}, expected {want}"
                );
            }
        }
    }

    #[test]
    fn matches_both_outputs_for_all_reference_windows() {
        let input = testdata::test_input();
        let cases = [
            (
                14,
                14,
                testdata::expected_r14_n14_myrsi(),
                testdata::expected_r14_n14_net(),
            ),
            (
                1,
                2,
                testdata::expected_r1_n2_myrsi(),
                testdata::expected_r1_n2_net(),
            ),
            (
                2,
                2,
                testdata::expected_r2_n2_myrsi(),
                testdata::expected_r2_n2_net(),
            ),
            (
                3,
                3,
                testdata::expected_r3_n3_myrsi(),
                testdata::expected_r3_n3_net(),
            ),
            (
                5,
                5,
                testdata::expected_r5_n5_myrsi(),
                testdata::expected_r5_n5_net(),
            ),
            (
                7,
                7,
                testdata::expected_r7_n7_myrsi(),
                testdata::expected_r7_n7_net(),
            ),
            (
                10,
                10,
                testdata::expected_r10_n10_myrsi(),
                testdata::expected_r10_n10_net(),
            ),
            (
                20,
                20,
                testdata::expected_r20_n20_myrsi(),
                testdata::expected_r20_n20_net(),
            ),
            (
                30,
                30,
                testdata::expected_r30_n30_myrsi(),
                testdata::expected_r30_n30_net(),
            ),
            (
                14,
                2,
                testdata::expected_r14_n2_myrsi(),
                testdata::expected_r14_n2_net(),
            ),
            (
                14,
                5,
                testdata::expected_r14_n5_myrsi(),
                testdata::expected_r14_n5_net(),
            ),
            (
                14,
                30,
                testdata::expected_r14_n30_myrsi(),
                testdata::expected_r14_n30_net(),
            ),
            (
                14,
                100,
                testdata::expected_r14_n100_myrsi(),
                testdata::expected_r14_n100_net(),
            ),
            (
                1,
                14,
                testdata::expected_r1_n14_myrsi(),
                testdata::expected_r1_n14_net(),
            ),
            (
                5,
                14,
                testdata::expected_r5_n14_myrsi(),
                testdata::expected_r5_n14_net(),
            ),
            (
                30,
                14,
                testdata::expected_r30_n14_myrsi(),
                testdata::expected_r30_n14_net(),
            ),
            (
                100,
                100,
                testdata::expected_r100_n100_myrsi(),
                testdata::expected_r100_n100_net(),
            ),
            (
                251,
                2,
                testdata::expected_r251_n2_myrsi(),
                testdata::expected_r251_n2_net(),
            ),
            (
                252,
                14,
                testdata::expected_r252_n14_myrsi(),
                testdata::expected_r252_n14_net(),
            ),
            (
                152,
                100,
                testdata::expected_r152_n100_myrsi(),
                testdata::expected_r152_n100_net(),
            ),
        ];
        for (rsi_length, net_length, myrsi, net) in cases {
            let mut indicator = subject(rsi_length, net_length);
            let warmup = rsi_length + net_length - 1;
            assert_eq!(indicator.rsi_warmup_bars(), rsi_length);
            assert_eq!(indicator.net_warmup_bars(), warmup);
            assert_eq!(indicator.warmup_bars(), warmup);
            assert_eq!((input.len(), myrsi.len(), net.len()), (252, 252, 252));
            for (i, &sample) in input.iter().enumerate() {
                compare(indicator.update(sample), (myrsi[i], net[i]), i);
                compare((indicator.myrsi(), indicator.net()), (myrsi[i], net[i]), i);
                assert_eq!(indicator.is_primed(), i >= warmup);
            }
        }
    }

    #[test]
    fn retains_myrsi_on_flats_and_replays_after_reset() {
        let mut indicator = subject(1, 3);
        for sample in [0.0, 1.0, 0.0, 1.0] {
            indicator.update(sample);
        }
        assert_eq!(indicator.update(2.0), (1.0, 2.0 / 3.0));
        assert_eq!(indicator.update(2.0), (1.0, 0.0));
        indicator.reset();
        assert!(!indicator.is_primed());
        assert!(indicator.myrsi().is_nan() && indicator.net().is_nan());
        for _ in 0..3 {
            indicator.update(-1.0);
        }
        assert_eq!(indicator.update(-1.0), (0.0, 0.0));
        assert!(indicator.is_primed());

        let mut replay = subject(14, 14);
        let input = testdata::test_input();
        let first: Vec<_> = input.iter().map(|&sample| replay.update(sample)).collect();
        replay.reset();
        for (i, (sample, expected)) in input.into_iter().zip(first).enumerate() {
            compare(replay.update(sample), expected, i);
        }
    }

    #[test]
    fn accepts_short_stream_with_very_long_rsi_window() {
        let mut indicator = subject(1 << 30, 2);
        assert_eq!(indicator.warmup_bars(), (1 << 30) + 1);
        for (i, sample) in testdata::test_input().into_iter().enumerate() {
            compare(indicator.update(sample), (f64::NAN, f64::NAN), i);
        }
        assert!(!indicator.is_primed());
    }

    #[test]
    fn ranks_near_ties_and_preserves_source_arithmetic_order() {
        let mut near_tie = subject(2, 2);
        for sample in [0.0, 1.0, 0.0] {
            near_tie.update(sample);
        }
        assert_eq!(near_tie.update(1.0 + 1e-14).1, 1.0);

        let mut indicator = subject(3, 2);
        for sample in [9007199254740992.0, 1.0, 9007199254740992.0] {
            indicator.update(sample);
        }
        assert_eq!(
            indicator.update(9007199254740994.0).0,
            5.551115123125783e-17
        );
        assert_eq!(indicator.update(1.0), (0.0, -1.0));
    }

    #[test]
    fn rejected_updates_preserve_state() {
        let mut indicator = subject(1, 2);
        for sample in [0.0, 1.0, -1e308] {
            indicator.update(sample);
        }
        for sample in [f64::NAN, f64::INFINITY, f64::NEG_INFINITY, 1e308] {
            assert!(indicator.try_update(sample).is_err());
            assert_eq!((indicator.myrsi(), indicator.net()), (-1.0, -1.0));
            assert!(indicator.is_primed());
        }
        assert_eq!(indicator.update(-1e308), (-1.0, 0.0));

        let mut warmup = subject(3, 2);
        for sample in [8e307, 1.6e308, 9e307] {
            warmup.update(sample);
        }
        assert!(warmup.try_update(1.6e308).is_err());
        assert!(warmup.myrsi().is_nan() && warmup.net().is_nan());
        assert!(warmup.update(9e307).0.is_finite());
    }

    fn check_outputs(output: Output, time: i64, expected: (f64, f64), i: usize) {
        assert_eq!(output.len(), 2);
        let myrsi = output[0].downcast_ref::<Scalar>().unwrap();
        let net = output[1].downcast_ref::<Scalar>().unwrap();
        assert_eq!((myrsi.time, net.time), (time, time));
        compare((myrsi.value, net.value), expected, i);
    }

    #[test]
    fn routes_bars_and_configured_entities_with_timestamps() {
        let mut indicator = subject(14, 14);
        let input = testdata::test_input();
        let opens = testdata::test_open();
        let highs = testdata::test_high();
        let lows = testdata::test_low();
        let myrsis = testdata::expected_r14_n14_myrsi();
        let nets = testdata::expected_r14_n14_net();
        for (i, close) in input.into_iter().enumerate() {
            let time = i as i64;
            let bar = Bar::new(time, opens[i], highs[i], lows[i], close, 0.0);
            check_outputs(indicator.update_bar(&bar), time, (myrsis[i], nets[i]), i);
        }

        let mut configured = RsiNet::new(&RsiNetParams {
            rsi_length: 1,
            net_length: 2,
            bar_component: Some(BarComponent::Open),
            quote_component: Some(QuoteComponent::Bid),
            trade_component: Some(TradeComponent::Volume),
        })
        .unwrap();
        let time = 10;
        let outputs = [
            configured.update_scalar(&Scalar::new(time, 1.0)),
            configured.update_bar(&Bar::new(time, 2.0, 0.0, 0.0, 0.0, 0.0)),
            configured.update_quote(&Quote::new(time, 1.0, 100.0, 0.0, 0.0)),
            configured.update_trade(&Trade::new(time, 0.0, 2.0)),
        ];
        let expected = [
            (f64::NAN, f64::NAN),
            (1.0, f64::NAN),
            (-1.0, -1.0),
            (1.0, 1.0),
        ];
        for (i, (output, want)) in outputs.into_iter().zip(expected).enumerate() {
            check_outputs(output, time, want, i);
        }
    }

    #[test]
    fn metadata_and_mnemonics() {
        let bar = Some(BarComponent::Open);
        let quote = Some(QuoteComponent::Bid);
        let trade = Some(TradeComponent::Volume);
        for (bar_component, quote_component, trade_component, suffix) in [
            (None, None, None, ""),
            (bar, None, None, ", o"),
            (None, quote, None, ", b"),
            (None, None, trade, ", v"),
            (bar, quote, None, ", o, b"),
            (bar, None, trade, ", o, v"),
            (None, quote, trade, ", b, v"),
        ] {
            let indicator = RsiNet::new(&RsiNetParams {
                bar_component,
                quote_component,
                trade_component,
                ..Default::default()
            })
            .unwrap();
            let metadata = indicator.metadata();
            assert_eq!(metadata.identifier, Identifier::RsiNet);
            assert_eq!(metadata.mnemonic, format!("rsin(14, 14{suffix})"));
            assert!(metadata.description.contains("RSIN"));
            assert_eq!(metadata.outputs.len(), 2);
            for (output, (kind, name)) in metadata
                .outputs
                .iter()
                .zip([(RsiNetOutput::MyRsi, "myrsi"), (RsiNetOutput::Net, "net")])
            {
                assert_eq!(output.kind, kind as i32);
                assert_eq!(output.shape, Shape::Scalar);
                assert_eq!(output.mnemonic, format!("{} {name}", metadata.mnemonic));
            }
        }
    }

    #[test]
    fn factory_defaults_and_validation() {
        let id = Identifier::RsiNet;
        assert_eq!(id.as_str(), "rsiNet");
        assert_eq!(Identifier::from_str("rsiNet"), Some(id));
        assert_eq!(
            create_indicator(id, "{}").unwrap().metadata().mnemonic,
            "rsin(14, 14)"
        );
        let configured = create_indicator(
            id, r#"{"rsiLength":1,"netLength":2,"barComponent":0,"quoteComponent":0,"tradeComponent":1}"#,
        ).unwrap();
        assert_eq!(configured.metadata().mnemonic, "rsin(1, 2, o, b, v)");
        for input in [
            r#"{"rsiLength":0}"#,
            r#"{"rsiLength":-1}"#,
            r#"{"rsiLength":1.5}"#,
            r#"{"rsiLength":true}"#,
            r#"{"netLength":1}"#,
            r#"{"netLength":101}"#,
            r#"{"netLength":null}"#,
            r#"{"netLength":"14"}"#,
        ] {
            assert!(create_indicator(id, input).is_err(), "accepted {input}");
        }
    }
}
