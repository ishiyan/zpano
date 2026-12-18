use crate::entities::bar::Bar;
use crate::entities::quote::Quote;
use crate::entities::scalar::Scalar;
use crate::entities::trade::Trade;
use crate::indicators::core::build_metadata::{build_metadata, OutputText};
use crate::indicators::core::identifier::Identifier;
use crate::indicators::core::indicator::{Indicator, Output};
use crate::indicators::core::metadata::Metadata;

const DESCRIPTION: &str = "Relative Vigor Index (RVI)";
const REQUIRES_BAR: &str = "Relative Vigor Index requires a completed OHLC bar";
const INVALID_SAMPLE: &str = "OHLC fields must be finite or NaN";

/// Configuration for John Ehlers' Relative Vigor Index (RVI).
#[derive(Debug, Clone)]
pub struct RelativeVigorIndexParams {
    /// Number of filtered body and range observations to sum, at least 1.
    pub length: usize,
    /// The article's four-bar FIR or the book's one-bar lag.
    pub trigger_mode: String,
}

impl Default for RelativeVigorIndexParams {
    /// Ehlers' defaults from the January 2002 article.
    fn default() -> Self {
        Self {
            length: 10,
            trigger_mode: "fir".into(),
        }
    }
}

/// Identifies the two scalar plots of the Relative Vigor Index.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum RelativeVigorIndexOutput {
    /// Ratio of summed filtered candle bodies to summed filtered ranges.
    Value = 1,
    /// The selected FIR or one-bar lag signal of the ratio.
    Signal = 2,
}

/// The current RVI and signal, with NaN for unavailable values.
#[derive(Debug, Clone, Copy)]
pub struct RelativeVigorIndexResult {
    pub value: f64,
    pub signal: f64,
}

const UNAVAILABLE: RelativeVigorIndexResult = RelativeVigorIndexResult {
    value: f64::NAN,
    signal: f64::NAN,
};

#[derive(Clone, Copy, PartialEq, Eq)]
enum TriggerMode {
    Fir,
    Lag,
}

/// Builds the mnemonic from the length and trigger mode.
pub fn mnemonic(params: &RelativeVigorIndexParams) -> String {
    format!("rvi({}, {})", params.length, params.trigger_mode)
}

fn fir4(window: &[f64; 4], next_index: usize) -> f64 {
    let newest = window[(next_index + 3) % 4];
    let previous = window[(next_index + 2) % 4];
    let older = window[(next_index + 1) % 4];
    let oldest = window[next_index];
    (newest + 2.0 * previous + 2.0 * older + oldest) / 6.0
}

/// John Ehlers' Relative Vigor Index (RVI), with fixed OHLC inputs.
pub struct RelativeVigorIndex {
    mode: TriggerMode,
    metadata: Metadata,

    changes: [f64; 4],
    ranges: [f64; 4],
    raw_next: usize,
    raw_count: usize,

    filtered_changes: Vec<f64>,
    filtered_ranges: Vec<f64>,
    filtered_next: usize,
    filtered_count: usize,

    rvi_history: [f64; 4],
    rvi_next: usize,
    rvi_count: usize,
    last_value: f64,
    last_signal: f64,
}

impl RelativeVigorIndex {
    /// Constructs an RVI instance with empty streaming history.
    pub fn new(params: &RelativeVigorIndexParams) -> Result<Self, String> {
        if params.length == 0 {
            return Err("length must be an integer of at least 1".into());
        }
        let mode = match params.trigger_mode.as_str() {
            "fir" => TriggerMode::Fir,
            "lag" => TriggerMode::Lag,
            _ => return Err("trigger_mode must be \"fir\" or \"lag\"".into()),
        };
        let mnemonic = mnemonic(params);
        let metadata = build_metadata(
            Identifier::RelativeVigorIndex,
            &mnemonic,
            DESCRIPTION,
            &[
                OutputText {
                    mnemonic: mnemonic.clone(),
                    description: DESCRIPTION.into(),
                },
                OutputText {
                    mnemonic: format!("rvi-signal{}", &mnemonic[3..]),
                    description: format!("{DESCRIPTION} signal"),
                },
            ],
        );
        let mut filtered_changes = Vec::new();
        let mut filtered_ranges = Vec::new();
        for window in [&mut filtered_changes, &mut filtered_ranges] {
            window
                .try_reserve_exact(params.length)
                .map_err(|err| format!("could not allocate Relative Vigor Index window: {err}"))?;
            window.resize(params.length, 0.0);
        }
        Ok(Self {
            mode,
            metadata,
            changes: [0.0; 4],
            ranges: [0.0; 4],
            raw_next: 0,
            raw_count: 0,
            filtered_changes,
            filtered_ranges,
            filtered_next: 0,
            filtered_count: 0,
            rvi_history: [0.0; 4],
            rvi_next: 0,
            rvi_count: 0,
            last_value: 0.0,
            last_signal: f64::NAN,
        })
    }

    /// The summation length.
    pub fn length(&self) -> usize {
        self.filtered_changes.len()
    }

    /// The selected signal variant.
    pub fn trigger_mode(&self) -> &str {
        match self.mode {
            TriggerMode::Fir => "fir",
            TriggerMode::Lag => "lag",
        }
    }

    /// Whether the main value has a full window of filtered samples.
    pub fn is_primed(&self) -> bool {
        self.filtered_count == self.length()
    }

    /// Whether the selected signal has enough calculated RVI values.
    pub fn is_signal_primed(&self) -> bool {
        self.rvi_count >= if self.mode == TriggerMode::Fir { 4 } else { 2 }
    }

    /// The last calculated RVI, or NaN during warmup.
    pub fn value(&self) -> f64 {
        if self.is_primed() {
            self.last_value
        } else {
            f64::NAN
        }
    }

    /// The last calculated signal, or NaN during warmup.
    pub fn signal(&self) -> f64 {
        self.last_signal
    }

    /// Restores startup state and preserves the configuration.
    pub fn reset(&mut self) {
        self.changes.fill(0.0);
        self.ranges.fill(0.0);
        self.filtered_changes.fill(0.0);
        self.filtered_ranges.fill(0.0);
        self.rvi_history.fill(0.0);
        self.raw_next = 0;
        self.raw_count = 0;
        self.filtered_next = 0;
        self.filtered_count = 0;
        self.rvi_next = 0;
        self.rvi_count = 0;
        self.last_value = 0.0;
        self.last_signal = f64::NAN;
    }

    /// Feeds one completed OHLC bar. Invalid or missing data leaves the indicator state intact.
    pub fn try_update_ohlc(
        &mut self,
        open_price: f64,
        high: f64,
        low: f64,
        close: f64,
    ) -> Result<RelativeVigorIndexResult, String> {
        let prices = [open_price, high, low, close];
        if prices.iter().any(|price| price.is_nan()) {
            return Ok(UNAVAILABLE);
        }
        if prices.iter().any(|price| !price.is_finite()) {
            return Err(INVALID_SAMPLE.into());
        }

        self.changes[self.raw_next] = close - open_price;
        self.ranges[self.raw_next] = high - low;
        self.raw_next = (self.raw_next + 1) % 4;
        self.raw_count = (self.raw_count + 1).min(4);
        if self.raw_count < 4 {
            return Ok(UNAVAILABLE);
        }

        let length = self.length();
        self.filtered_changes[self.filtered_next] = fir4(&self.changes, self.raw_next);
        self.filtered_ranges[self.filtered_next] = fir4(&self.ranges, self.raw_next);
        self.filtered_next = (self.filtered_next + 1) % length;
        self.filtered_count = (self.filtered_count + 1).min(length);
        if !self.is_primed() {
            return Ok(UNAVAILABLE);
        }

        // Recompute the two sums newest first to match the published calculation.
        let mut numerator = 0.0;
        let mut denominator = 0.0;
        let mut index = self.filtered_next;
        for _ in 0..length {
            if index == 0 {
                index = length;
            }
            index -= 1;
            numerator += self.filtered_changes[index];
            denominator += self.filtered_ranges[index];
        }

        let previous = if self.rvi_count > 0 {
            self.last_value
        } else {
            f64::NAN
        };
        if denominator != 0.0 {
            self.last_value = numerator / denominator;
        }

        self.rvi_history[self.rvi_next] = self.last_value;
        self.rvi_next = (self.rvi_next + 1) % 4;
        self.rvi_count = (self.rvi_count + 1).min(4);
        if self.mode == TriggerMode::Lag {
            self.last_signal = previous;
        } else if self.is_signal_primed() {
            self.last_signal = fir4(&self.rvi_history, self.rvi_next);
        }

        Ok(RelativeVigorIndexResult {
            value: self.last_value,
            signal: self.last_signal,
        })
    }

    /// Feeds one completed OHLC bar, panicking if a non-NaN bar contains infinity.
    pub fn update_ohlc(
        &mut self,
        open_price: f64,
        high: f64,
        low: f64,
        close: f64,
    ) -> RelativeVigorIndexResult {
        self.try_update_ohlc(open_price, high, low, close)
            .unwrap_or_else(|err| panic!("{err}"))
    }
}

impl Indicator for RelativeVigorIndex {
    fn is_primed(&self) -> bool {
        Self::is_primed(self)
    }

    fn metadata(&self) -> Metadata {
        self.metadata.clone()
    }

    fn update_bar(&mut self, sample: &Bar) -> Output {
        let result = self.update_ohlc(sample.open, sample.high, sample.low, sample.close);
        vec![
            Box::new(Scalar::new(sample.time, result.value)),
            Box::new(Scalar::new(sample.time, result.signal)),
        ]
    }

    fn update_scalar(&mut self, _sample: &Scalar) -> Output {
        panic!("{REQUIRES_BAR}")
    }

    fn update_quote(&mut self, _sample: &Quote) -> Output {
        panic!("{REQUIRES_BAR}")
    }

    fn update_trade(&mut self, _sample: &Trade) -> Output {
        panic!("{REQUIRES_BAR}")
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::indicators::core::descriptor::descriptor_of;
    use crate::indicators::core::input_requirement::InputRequirement;
    use crate::indicators::core::outputs::shape::Shape;
    use crate::indicators::factory::factory::create_indicator;
    use crate::indicators::john_ehlers::relative_vigor_index::testdata::testdata as data;
    use std::panic::{catch_unwind, AssertUnwindSafe};

    fn check_number(actual: f64, expected: f64, bar: usize, output: &str) {
        if expected.is_nan() {
            assert!(
                actual.is_nan(),
                "bar {bar} {output}: expected NaN, got {actual}"
            );
        } else {
            assert!(
                (actual - expected).abs() <= 1e-14,
                "bar {bar} {output}: expected {expected:.17}, got {actual:.17}",
            );
        }
    }

    #[test]
    fn relative_vigor_index_matches_reference_bars() {
        type Fixture = fn() -> Vec<f64>;
        let cases: [(usize, &str, Fixture, Fixture); 28] = [
            (1, "fir", data::expected_l1_m0_rvi, data::expected_l1_m0_sig),
            (1, "lag", data::expected_l1_m1_rvi, data::expected_l1_m1_sig),
            (2, "fir", data::expected_l2_m0_rvi, data::expected_l2_m0_sig),
            (2, "lag", data::expected_l2_m1_rvi, data::expected_l2_m1_sig),
            (3, "fir", data::expected_l3_m0_rvi, data::expected_l3_m0_sig),
            (3, "lag", data::expected_l3_m1_rvi, data::expected_l3_m1_sig),
            (5, "fir", data::expected_l5_m0_rvi, data::expected_l5_m0_sig),
            (5, "lag", data::expected_l5_m1_rvi, data::expected_l5_m1_sig),
            (8, "fir", data::expected_l8_m0_rvi, data::expected_l8_m0_sig),
            (8, "lag", data::expected_l8_m1_rvi, data::expected_l8_m1_sig),
            (9, "fir", data::expected_l9_m0_rvi, data::expected_l9_m0_sig),
            (9, "lag", data::expected_l9_m1_rvi, data::expected_l9_m1_sig),
            (
                10,
                "fir",
                data::expected_l10_m0_rvi,
                data::expected_l10_m0_sig,
            ),
            (
                10,
                "lag",
                data::expected_l10_m1_rvi,
                data::expected_l10_m1_sig,
            ),
            (
                14,
                "fir",
                data::expected_l14_m0_rvi,
                data::expected_l14_m0_sig,
            ),
            (
                14,
                "lag",
                data::expected_l14_m1_rvi,
                data::expected_l14_m1_sig,
            ),
            (
                20,
                "fir",
                data::expected_l20_m0_rvi,
                data::expected_l20_m0_sig,
            ),
            (
                20,
                "lag",
                data::expected_l20_m1_rvi,
                data::expected_l20_m1_sig,
            ),
            (
                64,
                "fir",
                data::expected_l64_m0_rvi,
                data::expected_l64_m0_sig,
            ),
            (
                64,
                "lag",
                data::expected_l64_m1_rvi,
                data::expected_l64_m1_sig,
            ),
            (
                246,
                "fir",
                data::expected_l246_m0_rvi,
                data::expected_l246_m0_sig,
            ),
            (
                246,
                "lag",
                data::expected_l246_m1_rvi,
                data::expected_l246_m1_sig,
            ),
            (
                248,
                "fir",
                data::expected_l248_m0_rvi,
                data::expected_l248_m0_sig,
            ),
            (
                248,
                "lag",
                data::expected_l248_m1_rvi,
                data::expected_l248_m1_sig,
            ),
            (
                249,
                "fir",
                data::expected_l249_m0_rvi,
                data::expected_l249_m0_sig,
            ),
            (
                249,
                "lag",
                data::expected_l249_m1_rvi,
                data::expected_l249_m1_sig,
            ),
            (
                252,
                "fir",
                data::expected_l252_m0_rvi,
                data::expected_l252_m0_sig,
            ),
            (
                252,
                "lag",
                data::expected_l252_m1_rvi,
                data::expected_l252_m1_sig,
            ),
        ];
        let opens = data::test_open();
        let highs = data::test_high();
        let lows = data::test_low();
        let closes = data::test_input();
        for (length, mode, values, signals) in cases {
            let mut subject = RelativeVigorIndex::new(&RelativeVigorIndexParams {
                length,
                trigger_mode: mode.into(),
            })
            .unwrap();
            let values = values();
            let signals = signals();
            assert_eq!(
                [
                    opens.len(),
                    highs.len(),
                    lows.len(),
                    values.len(),
                    signals.len()
                ],
                [closes.len(); 5],
            );
            for i in 0..closes.len() {
                let time = i as i64;
                let bar = Bar::new(time, opens[i], highs[i], lows[i], closes[i], 0.0);
                let output = subject.update_bar(&bar);
                assert_eq!(output.len(), 2);
                let value = output[0].downcast_ref::<Scalar>().unwrap();
                let signal = output[1].downcast_ref::<Scalar>().unwrap();
                assert_eq!([value.time, signal.time], [time, time]);
                check_number(
                    value.value,
                    values[i],
                    i,
                    &format!("value ({length}/{mode})"),
                );
                check_number(
                    signal.value,
                    signals[i],
                    i,
                    &format!("signal ({length}/{mode})"),
                );
                assert_eq!(subject.is_primed(), !values[i].is_nan());
                assert_eq!(subject.is_signal_primed(), !signals[i].is_nan());
            }
        }
    }

    #[test]
    fn relative_vigor_index_skips_invalid_bars_holds_through_zero_range_and_resets() {
        for (mode, first_signal) in [("fir", 6), ("lag", 4)] {
            let mut subject = RelativeVigorIndex::new(&RelativeVigorIndexParams {
                length: 1,
                trigger_mode: mode.into(),
            })
            .unwrap();
            for _ in 0..3 {
                assert!(subject.update_ohlc(0.0, 2.0, 0.0, 1.0).value.is_nan());
            }
            for i in 0..4 {
                let mut prices = [0.0, 2.0, 0.0, 1.0];
                prices[i] = f64::NAN;
                let [open, high, low, close] = prices;
                let skipped = subject.try_update_ohlc(open, high, low, close).unwrap();
                assert!(skipped.value.is_nan() && skipped.signal.is_nan());
                prices[i] = f64::INFINITY;
                let [open, high, low, close] = prices;
                assert_eq!(
                    subject.try_update_ohlc(open, high, low, close).unwrap_err(),
                    INVALID_SAMPLE,
                );
            }
            assert!(catch_unwind(AssertUnwindSafe(
                || subject.update_scalar(&Scalar::new(0, 1.0))
            ))
            .is_err());
            assert!(catch_unwind(AssertUnwindSafe(
                || subject.update_quote(&Quote::new(0, 1.0, 2.0, 0.0, 0.0))
            ))
            .is_err());
            assert!(catch_unwind(AssertUnwindSafe(
                || subject.update_trade(&Trade::new(0, 1.0, 0.0))
            ))
            .is_err());
            assert!(!subject.is_primed());
            let first = subject.update_ohlc(0.0, 2.0, 0.0, 1.0);
            assert_eq!(first.value, 0.5);
            assert!(first.signal.is_nan());
            for _ in 0..4 {
                subject.update_ohlc(2.0, 2.0, 2.0, 2.0);
            }
            assert_eq!((subject.value(), subject.signal()), (0.5, 0.5));

            subject.reset();
            assert!(!subject.is_primed() && !subject.is_signal_primed());
            assert!(subject.value().is_nan() && subject.signal().is_nan());
            for i in 0..7 {
                let result = subject.update_ohlc(2.0, 2.0, 2.0, 2.0);
                check_number(
                    result.value,
                    if i >= 3 { 0.0 } else { f64::NAN },
                    i,
                    "value after reset",
                );
                check_number(
                    result.signal,
                    if i >= first_signal { 0.0 } else { f64::NAN },
                    i,
                    "signal after reset",
                );
            }
        }
    }

    #[test]
    fn relative_vigor_index_uses_an_exact_nonzero_range_guard() {
        for (high, low, close, expected) in [(0.0, 1.0, 1.0, -1.0), (1e-309, 0.0, 1e-309, 1.0)] {
            let mut subject = RelativeVigorIndex::new(&RelativeVigorIndexParams {
                length: 1,
                ..Default::default()
            })
            .unwrap();
            for _ in 0..4 {
                subject.update_ohlc(0.0, high, low, close);
            }
            assert_eq!(subject.value(), expected);
        }
    }

    #[test]
    fn relative_vigor_index_factory_and_metadata() {
        let id = Identifier::RelativeVigorIndex;
        assert_eq!(Identifier::from_str("relativeVigorIndex"), Some(id));
        assert_eq!(id.as_str(), "relativeVigorIndex");
        assert_eq!(
            create_indicator(id, "{}").unwrap().metadata().mnemonic,
            "rvi(10, fir)"
        );
        assert_eq!(
            create_indicator(id, r#"{"length":3}"#)
                .unwrap()
                .metadata()
                .mnemonic,
            "rvi(3, fir)"
        );
        let metadata = create_indicator(id, r#"{"length":8,"triggerMode":"lag"}"#)
            .unwrap()
            .metadata();
        assert_eq!(metadata.identifier, id);
        assert_eq!(metadata.mnemonic, "rvi(8, lag)");
        assert_eq!(metadata.description, DESCRIPTION);
        assert_eq!(metadata.outputs.len(), 2);
        for (output, (mnemonic, kind)) in metadata.outputs.iter().zip([
            ("rvi(8, lag)", RelativeVigorIndexOutput::Value),
            ("rvi-signal(8, lag)", RelativeVigorIndexOutput::Signal),
        ]) {
            assert_eq!(output.mnemonic, mnemonic);
            assert_eq!(output.kind, kind as _);
            assert_eq!(output.shape, Shape::Scalar);
        }
        assert_eq!(
            descriptor_of(id).unwrap().input_requirement,
            InputRequirement::BarInput
        );
        for parameters in [
            r#"{"length":0}"#,
            r#"{"length":1.5}"#,
            r#"{"length":true}"#,
            r#"{"length":null}"#,
            r#"{"triggerMode":"EMA"}"#,
            r#"{"triggerMode":null}"#,
            r#"{"barComponent":1}"#,
        ] {
            assert!(
                create_indicator(id, parameters).is_err(),
                "accepted {parameters}"
            );
        }
    }
}
