mod csv;
mod layout;
mod study;
mod timezone;

use std::env;
use std::fs;
use std::path::{MAIN_SEPARATOR, Path, PathBuf};
use std::process;

use crate::csv::{load_csv_file, parse_data_kind};
use crate::study::{build_study, parse_study_config, resolve_delimiter};

const STRIP_SUFFIXES: &[&str] = &[
    "-data.json",
    "-layout.json",
    ".data.json",
    ".layout.json",
    ".json",
];

pub fn resolve_input_file(settings_path: &str, configured_path: &str) -> String {
    let cfg_path = Path::new(configured_path);
    if cfg_path.is_absolute() {
        return configured_path.to_string();
    }
    let settings_parent = Path::new(settings_path).parent();
    if let Some(parent_dir) = settings_parent {
        if !parent_dir.as_os_str().is_empty() {
            let candidate: PathBuf = parent_dir.join(cfg_path);
            if candidate.exists() {
                return candidate.to_string_lossy().into_owned();
            }
            if cfg_path.exists() {
                return configured_path.to_string();
            }
            return candidate.to_string_lossy().into_owned();
        }
    }
    configured_path.to_string()
}

pub fn resolve_output_paths(output_arg: &str) -> (String, String) {
    let mut trimmed = output_arg.trim();
    if trimmed.is_empty() {
        return (
            "study-data.json".to_string(),
            "study-layout.json".to_string(),
        );
    }

    let trimmed_path = Path::new(trimmed);
    if trimmed.ends_with('/') || trimmed.ends_with(MAIN_SEPARATOR) || trimmed_path.is_dir() {
        let data_out = trimmed_path.join("study-data.json");
        let layout_out = trimmed_path.join("study-layout.json");
        return (
            data_out.to_string_lossy().into_owned(),
            layout_out.to_string_lossy().into_owned(),
        );
    }

    for suffix in STRIP_SUFFIXES {
        if let Some(base) = trimmed.strip_suffix(suffix) {
            if !base.is_empty() {
                trimmed = base;
                break;
            }
        }
    }

    (
        format!("{}-data.json", trimmed),
        format!("{}-layout.json", trimmed),
    )
}

pub fn run(args: &[String]) -> Result<(), String> {
    if args.is_empty() || args.len() > 2 {
        return Err("usage: istudy <settings.json> [output-prefix-or-dir]".to_string());
    }

    let settings_path = &args[0];
    let raw_settings = fs::read_to_string(settings_path)
        .map_err(|err| format!("read settings \"{}\": {}", settings_path, err))?;

    let cfg =
        parse_study_config(&raw_settings).map_err(|err| format!("{}: {}", settings_path, err))?;

    let delimiter = resolve_delimiter(&cfg.data.delimiter)?;
    let kind = parse_data_kind(&cfg.data.data_type)?;
    let csv_path = resolve_input_file(settings_path, &cfg.data.file);
    let records = load_csv_file(&csv_path, kind, delimiter, cfg.data.has_header)?;
    let (data_doc, layout_doc) = build_study(&cfg, &records)?;

    let out_arg = if args.len() == 2 {
        args[1].as_str()
    } else {
        ""
    };
    let (data_out_path, layout_out_path) = resolve_output_paths(out_arg);

    if let Some(parent_dir) = Path::new(&data_out_path).parent() {
        let parent_str = parent_dir.to_string_lossy();
        if !parent_str.is_empty() && parent_str != "." {
            fs::create_dir_all(parent_dir)
                .map_err(|err| format!("create output directory \"{}\": {}", parent_str, err))?;
        }
    }

    fs::write(&data_out_path, data_doc.to_indented_json())
        .map_err(|err| format!("write \"{}\": {}", data_out_path, err))?;
    fs::write(&layout_out_path, layout_doc.to_indented_json())
        .map_err(|err| format!("write \"{}\": {}", layout_out_path, err))?;

    println!("wrote {} and {}", data_out_path, layout_out_path);
    Ok(())
}

fn main() {
    let cli_args: Vec<String> = env::args().skip(1).collect();
    if let Err(err) = run(&cli_args) {
        eprintln!("istudy: {}", err);
        process::exit(1);
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::csv::{DataKind, parse_csv, parse_timestamp};
    use crate::study::StrictJson;

    #[test]
    fn test_parse_timestamp_valid_and_invalid() {
        let valid_cases = [
            ("1999/01/04", "1999-01-04T00:00:00Z"),
            ("1999/01/04 00:00", "1999-01-04T00:00:00Z"),
            ("1999/01/04 00:00:00", "1999-01-04T00:00:00Z"),
            ("1999/01/04 00:00:00.0000000", "1999-01-04T00:00:00Z"),
            ("1999-01-04", "1999-01-04T00:00:00Z"),
            ("1999-01-04 00:00", "1999-01-04T00:00:00Z"),
            ("1999-01-04 00:00:00", "1999-01-04T00:00:00Z"),
            ("1999-01-04 00:00:00.0000000", "1999-01-04T00:00:00Z"),
            ("19990104", "1999-01-04T00:00:00Z"),
            ("19990104 00:00", "1999-01-04T00:00:00Z"),
            ("19990104 00:00:00", "1999-01-04T00:00:00Z"),
            ("19990104 00:00:00.0000000", "1999-01-04T00:00:00Z"),
            ("2020-02-29T14:35:09.5Z", "2020-02-29T14:35:09.5Z"),
            ("2020-06-15 09:30:01.03125", "2020-06-15T09:30:01.03125Z"),
            (
                "2020-06-15T09:30:01.1234567Z",
                "2020-06-15T09:30:01.1234567Z",
            ),
            ("1999-01-04T0430", "1999-01-04T04:30:00Z"),
            ("19990104T043030.25Z", "1999-01-04T04:30:30.25Z"),
            ("1999-01-04T10:00+02", "1999-01-04T08:00:00Z"),
            ("1999-01-04 10:00:00-05:30", "1999-01-04T15:30:00Z"),
            ("1999-01-04T10:00:00.100+0130", "1999-01-04T08:30:00.1Z"),
        ];

        for (raw_ts, expected_utc) in valid_cases {
            let parsed = parse_timestamp(raw_ts).expect(raw_ts);
            assert_eq!(parsed.format_utc(), expected_utc);
        }

        let invalid_cases = [
            "",
            "1999010",
            "1999/01-04",
            "1999-01/04",
            "1999-02-29",
            "2021-04-31",
            "2021-13-01",
            "2021-00-10",
            "1999-01-04_00:00",
            "1999-01-04 04:30.5",
            "1999-01-04 0430.5",
            "1999-01-04 0430:00",
            "1999-01-04 04:3000",
            "1999-01-04 00:00:00.",
            "1999-01-04 00:00:00.12345678",
            "1999-01-04 24:00:00",
            "1999-01-04 12:60:00",
            "1999-01-04 12:00:60",
            "1999-01-04 12:00:00+2",
            "1999-01-04 12:00:00+24:00",
            "1999-01-04 12:00:00+02:60",
            "1999-01-04 12:00:00UTC",
        ];

        for invalid_raw in invalid_cases {
            assert!(
                parse_timestamp(invalid_raw).is_err(),
                "expected error for {}",
                invalid_raw
            );
        }
    }

    #[test]
    fn test_csv_entities_and_strict_config_validation() {
        let ohlcv_csv =
            "\u{feff}# header comment\ntime,open,high,low,close\n2024-01-01,10,12,9,11\n";
        let ohlcv_records = parse_csv(ohlcv_csv, DataKind::Ohlcv, ',', true).unwrap();
        assert_eq!(ohlcv_records.len(), 1);
        assert!(!ohlcv_records[0].has_bar_volume);
        assert_eq!(ohlcv_records[0].bar.unwrap().close, 11.0);

        let trade_csv = "2024-01-01T10:00:00Z;55.25;100\n";
        let trade_records = parse_csv(trade_csv, DataKind::Trade, ';', false).unwrap();
        assert_eq!(trade_records.len(), 1);
        assert!(trade_records[0].has_trade_volume);
        assert_eq!(trade_records[0].trade.unwrap().price, 55.25);

        let scalar_csv = "2024-01-01;42.5\n";
        let scalar_records = parse_csv(scalar_csv, DataKind::Scalar, ';', false).unwrap();
        assert_eq!(scalar_records.len(), 1);
        assert_eq!(scalar_records[0].scalar.unwrap().value, 42.5);

        assert!(
            parse_study_config(
                "{\"data\":{\"file\":\"a.csv\",\"type\":\"ohlcv\"},\"indicators\":[],\"extra\":1}"
            )
            .is_err()
        );
        assert!(
            parse_study_config(
                "{\"data\":{\"file\":\"a.csv\",\"type\":\"ohlcv\"},\"indicators\":[]} trailing"
            )
            .is_err()
        );
        assert!(
            parse_study_config(
                "{\"data\":{\"file\":\"a.csv\",\"type\":\"ohlcv\",\"last\":0},\"indicators\":[]}"
            )
            .is_err()
        );
        assert!(parse_study_config("{\"data\":{\"file\":\"a.csv\",\"type\":\"ohlcv\"}}").is_err());
    }

    #[test]
    fn test_lars_von_thienen_heatmap_data() {
        let mut text = String::new();
        for i in 0..140 {
            let price = 100.0
                + i as f64 * 0.15
                + 10.0 * (2.0 * std::f64::consts::PI * i as f64 / 18.0).sin();
            text.push_str(&format!(
                "2024-01-01T{:02}:{:02}:00Z;{:.4};1000\n",
                i / 60,
                i % 60,
                price
            ));
        }
        let records = parse_csv(&text, DataKind::Trade, ';', false).unwrap();
        let number = |value: &StrictJson| match value {
            StrictJson::Int(value) => *value as f64,
            StrictJson::Float(value) => *value,
            _ => panic!("expected a JSON number, got {value:?}"),
        };
        for (identifier, expected_count, step) in [
            ("goertzelCycleSpectrum", 3, ",\"step\":1"),
            ("completeCycleScanner", 2, ""),
        ] {
            let cfg = parse_study_config(&format!(
                r#"{{
                "data":{{"file":"synthetic.csv","type":"trade","dataTimeZone":"UTC"}},
                "indicators":[{{"identifier":"{identifier}","params":{{
                    "window":128,"minPeriod":5,"maxPeriod":48,"smoothing":1600{step}
                }}}}]
            }}"#
            ))
            .unwrap();
            let (data, _) = build_study(&cfg, &records).unwrap();
            let data = StrictJson::parse(&data.to_indented_json()).unwrap();
            let StrictJson::Object(series) = data.get("series").unwrap() else {
                panic!("expected series object")
            };
            let mut count = 0;
            for (key, entry) in series {
                if entry.get("type") != Some(&StrictJson::Str("heatmap".to_string())) {
                    continue;
                }
                count += 1;
                let StrictJson::Array(points) = entry.get("data").unwrap() else {
                    panic!("expected heatmap array")
                };
                assert_eq!(points.len(), 140, "{key}");
                for (i, point) in points.iter().enumerate() {
                    assert_eq!(number(point.get("parameterFirst").unwrap()), 5.0, "{key}");
                    assert_eq!(number(point.get("parameterLast").unwrap()), 48.0, "{key}");
                    assert_eq!(
                        number(point.get("parameterResolution").unwrap()),
                        1.0,
                        "{key}"
                    );
                    let StrictJson::Array(values) = point.get("values").unwrap() else {
                        panic!("expected values array")
                    };
                    if i < 127 {
                        assert_eq!(point.get("valueMin"), Some(&StrictJson::Null), "{key}");
                        assert_eq!(point.get("valueMax"), Some(&StrictJson::Null), "{key}");
                        assert!(
                            values.iter().all(|value| *value == StrictJson::Null),
                            "{key}"
                        );
                        continue;
                    }
                    assert_eq!(values.len(), 44, "{key} column {i}");
                    let values: Vec<f64> = values.iter().map(&number).collect();
                    assert!(
                        values.iter().all(|value| value.is_finite()),
                        "{key} column {i}"
                    );
                    let minimum = values.iter().copied().fold(f64::INFINITY, f64::min);
                    let maximum = values.iter().copied().fold(f64::NEG_INFINITY, f64::max);
                    assert_eq!(
                        number(point.get("valueMin").unwrap()),
                        minimum,
                        "{key} column {i}"
                    );
                    assert_eq!(
                        number(point.get("valueMax").unwrap()),
                        maximum,
                        "{key} column {i}"
                    );
                }
            }
            assert_eq!(count, expected_count, "{identifier}");
        }
    }

    #[test]
    fn test_quote_study_overrides_and_output_paths() {
        let quote_csv = concat!(
            "2024-01-01T10:00:00Z;101.0;100.0;200;300\n",
            "2024-01-01T10:01:00Z;102.0;101.0;250;350\n",
            "2024-01-01T10:02:00Z;103.0;102.0;260;360\n",
            "2024-01-01T10:03:00Z;104.0;103.0;270;370\n",
        );
        let records = parse_csv(quote_csv, DataKind::Quote, ';', false).unwrap();
        assert_eq!(records[0].quote.unwrap().ask_price, 101.0);
        assert_eq!(records[0].quote.unwrap().bid_price, 100.0);

        let cfg_text = r##"{
          "data": { "file": "quotes.csv", "type": "quote", "key": "book" },
          "layout": { "nav": false, "linearView": "bars" },
          "indicators": [
            {
              "identifier": "bollingerBands",
              "params": { "length": 3 },
              "key": "bb",
              "outputs": {
                "0": { "enabled": false },
                "2": { "enabled": false },
                "3": { "group": "shared_osc", "color": "#112233" },
                "4": { "group": "shared_osc", "renderAs": "lineArea", "baseline": 0.5 }
              }
            }
          ]
        }"##;
        let cfg = parse_study_config(cfg_text).unwrap();
        let (data_doc, layout_doc) = build_study(&cfg, &records).unwrap();

        let series_obj = match data_doc.get("series").unwrap() {
            StrictJson::Object(entries) => entries,
            _ => panic!("series must be object"),
        };
        assert_eq!(series_obj.len(), 5);
        assert_eq!(layout_doc.get("nav"), Some(&StrictJson::Bool(false)));
        assert!(layout_doc.get("navigationPane").is_none());

        let (data_out, layout_out) = resolve_output_paths("out/my-study.json");
        assert_eq!(data_out, "out/my-study-data.json");
        assert_eq!(layout_out, "out/my-study-layout.json");

        let (default_data, default_layout) = resolve_output_paths("");
        assert_eq!(default_data, "study-data.json");
        assert_eq!(default_layout, "study-layout.json");
    }

    #[test]
    fn test_conditional_rdsa_integration() {
        let settings_path = "src/cmd/istudy/settings.json";
        let rdsa_path = "../to-convert/indicator-study/input/xams_rdsa_gb00b03mlx29.csv";
        if !Path::new(settings_path).exists() || !Path::new(rdsa_path).exists() {
            return;
        }
        let raw_settings = fs::read_to_string(settings_path).unwrap();
        let cfg = parse_study_config(&raw_settings).unwrap();
        let delimiter = resolve_delimiter(&cfg.data.delimiter).unwrap();
        let kind = parse_data_kind(&cfg.data.data_type).unwrap();
        let records = load_csv_file(rdsa_path, kind, delimiter, cfg.data.has_header).unwrap();
        assert_eq!(records.len(), 5550);
        let (data_doc, layout_doc) = build_study(&cfg, &records).unwrap();
        assert!(data_doc.to_indented_json().len() > 1_000_000);
        assert!(layout_doc.to_indented_json().len() > 500);
    }
}

#[cfg(test)]
mod timezone_tests {
    use super::*;
    use crate::csv::{parse_csv, resolve_filter};
    use crate::study::StrictJson;
    use crate::timezone::DataTimeZone;

    fn string(value: &StrictJson) -> &str {
        match value {
            StrictJson::Str(text) => text,
            _ => panic!("expected string"),
        }
    }

    #[test]
    fn test_shared_timezone_fixtures() {
        let fixtures =
            StrictJson::parse(include_str!("../../../../testdata/istudy/timezones.json")).unwrap();
        for key in ["valid", "invalid"] {
            let StrictJson::Array(cases) = fixtures.get(key).unwrap() else {
                panic!("expected cases")
            };
            for case in cases {
                let zone = case.get("zone").unwrap();
                let raw = string(case.get("input").unwrap());
                let cfg_json = format!(
                    r#"{{"data":{{"file":"input.csv","type":"scalar","dataTimeZone":{}}},"indicators":[]}}"#,
                    zone.to_compact_json()
                );
                let cfg = parse_study_config(&cfg_json).unwrap();
                let result = parse_csv(
                    &format!("{raw};1"),
                    crate::csv::DataKind::Scalar,
                    ';',
                    false,
                )
                .and_then(|records| build_study(&cfg, &records));
                if let Some(expected) = case.get("expected") {
                    let (data, _) = result.unwrap_or_else(|e| panic!("{raw}: {e}"));
                    let StrictJson::Array(points) = data
                        .get("series")
                        .unwrap()
                        .get("input")
                        .unwrap()
                        .get("data")
                        .unwrap()
                    else {
                        panic!("expected data")
                    };
                    assert_eq!(
                        string(points[0].get("time").unwrap()),
                        string(expected),
                        "{raw}"
                    );
                } else {
                    assert!(result.is_err(), "{raw}");
                }
            }
        }
    }

    #[test]
    fn test_dst_filter_bounds() {
        let zone = DataTimeZone::load("America/New_York").unwrap();
        for date in ["2026-03-08", "2026-11-01"] {
            let upper = resolve_filter(date, &zone, true).unwrap();
            let end = resolve_filter(&format!("{date}T23:59:59.9999999"), &zone, false).unwrap();
            assert_eq!(upper.epoch_seconds, end.epoch_seconds);
            assert_eq!(upper.nanosecond - end.nanosecond, 99);
        }
        assert_eq!(
            resolve_filter("2026-11-01T01:30:00-04:00", &zone, false)
                .unwrap()
                .format_utc(),
            "2026-11-01T05:30:00Z"
        );
    }
}

#[cfg(test)]
mod layout_tests {
    use super::*;
    use crate::csv::parse_csv;
    use crate::study::StrictJson;

    fn expect_json(actual: &StrictJson, expected: &StrictJson, subset: bool) {
        match expected {
            StrictJson::Object(fields) => {
                let StrictJson::Object(got) = actual else {
                    panic!("expected object")
                };
                if !subset {
                    assert_eq!(got.len(), fields.len(), "{actual:?}");
                }
                for (key, value) in fields {
                    expect_json(
                        actual.get(key).unwrap_or_else(|| panic!("missing {key}")),
                        value,
                        subset,
                    );
                }
            }
            StrictJson::Array(items) => {
                let StrictJson::Array(got) = actual else {
                    panic!("expected array")
                };
                assert_eq!(got.len(), items.len());
                for (a, b) in got.iter().zip(items) {
                    expect_json(a, b, subset);
                }
            }
            _ => assert_eq!(actual, expected),
        }
    }
    fn at_path<'a>(mut value: &'a StrictJson, path: &StrictJson) -> &'a StrictJson {
        let StrictJson::Array(parts) = path else {
            panic!("expected path")
        };
        for part in parts {
            value = match part {
                StrictJson::Str(key) => value.get(key).unwrap(),
                StrictJson::Int(index) => {
                    let StrictJson::Array(items) = value else {
                        panic!("expected array")
                    };
                    &items[*index as usize]
                }
                _ => panic!("invalid path"),
            };
        }
        value
    }
    #[test]
    fn test_shared_layout_fixtures() {
        let fixtures =
            StrictJson::parse(include_str!("../../../../testdata/istudy/layouts.json")).unwrap();
        let StrictJson::Array(cases) = fixtures.get("cases").unwrap() else {
            panic!("expected cases")
        };
        for case in cases {
            let cfg = parse_study_config(&case.get("settings").unwrap().to_compact_json()).unwrap();
            let StrictJson::Str(content) = case.get("csv").unwrap() else {
                panic!("expected CSV")
            };
            let records = parse_csv(
                content,
                parse_data_kind(&cfg.data.data_type).unwrap(),
                ';',
                false,
            )
            .unwrap();
            let mut previous = None;
            for _ in 0..2 {
                let (_, layout) = build_study(&cfg, &records).unwrap();
                if let Some(before) = &previous {
                    expect_json(&layout, before, false);
                }
                previous = Some(layout.clone());
                if let Some(expected) = case.get("expected") {
                    expect_json(&layout, expected, false);
                }
                if let Some(expected) = case.get("expectedSubset") {
                    expect_json(&layout, expected, true);
                }
                if let Some(StrictJson::Array(checks)) = case.get("expectedCounts") {
                    for check in checks {
                        let StrictJson::Array(items) = at_path(&layout, check.get("path").unwrap())
                        else {
                            panic!("expected array")
                        };
                        assert_eq!(
                            StrictJson::Int(items.len() as i64),
                            *check.get("value").unwrap()
                        );
                    }
                }
                if let Some(StrictJson::Array(checks)) = case.get("arraySuffixes") {
                    for check in checks {
                        let StrictJson::Array(items) = at_path(&layout, check.get("path").unwrap())
                        else {
                            panic!("expected array")
                        };
                        let StrictJson::Array(suffix) = check.get("value").unwrap() else {
                            panic!("expected suffix")
                        };
                        expect_json(
                            &StrictJson::Array(items[items.len() - suffix.len()..].to_vec()),
                            &StrictJson::Array(suffix.clone()),
                            false,
                        );
                    }
                }
            }
        }
        let StrictJson::Array(invalid) = fixtures.get("invalidSettings").unwrap() else {
            panic!("expected invalid cases")
        };
        for cfg in invalid {
            assert!(parse_study_config(&cfg.to_compact_json()).is_err());
        }
    }
}
