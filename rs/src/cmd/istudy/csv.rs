use crate::timezone::DataTimeZone;
use std::fs;
use zpano::entities::bar::Bar;
use zpano::entities::quote::Quote;
use zpano::entities::scalar::Scalar;
use zpano::entities::trade::Trade;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum DataKind {
    Ohlcv,
    Trade,
    Quote,
    Scalar,
}

pub fn parse_data_kind(raw: &str) -> Result<DataKind, String> {
    let normalized = raw.trim().to_ascii_lowercase();
    match normalized.as_str() {
        "ohlcv" | "bar" => Ok(DataKind::Ohlcv),
        "trade" => Ok(DataKind::Trade),
        "quote" => Ok(DataKind::Quote),
        "scalar" => Ok(DataKind::Scalar),
        _ => Err(format!(
            "unsupported data type \"{}\" (expected ohlcv, trade, quote, or scalar)",
            raw
        )),
    }
}

pub fn data_kind_series_type(kind: DataKind) -> &'static str {
    match kind {
        DataKind::Ohlcv => "bar",
        DataKind::Trade => "trade",
        DataKind::Quote => "quote",
        DataKind::Scalar => "scalar",
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord)]
pub struct UtcTimestamp {
    pub epoch_seconds: i64,
    pub nanosecond: u32,
}

impl UtcTimestamp {
    pub fn format_utc(&self) -> String {
        let utc_days = self.epoch_seconds.div_euclid(86400);
        let sec_of_day = self.epoch_seconds.rem_euclid(86400);
        let hour = sec_of_day / 3600;
        let rem_seconds = sec_of_day % 3600;
        let minute = rem_seconds / 60;
        let second = rem_seconds % 60;
        let (year, month, day) = civil_from_days(utc_days);
        let base = format!(
            "{:04}-{:02}-{:02}T{:02}:{:02}:{:02}",
            year, month, day, hour, minute, second
        );
        if self.nanosecond == 0 {
            return format!("{}Z", base);
        }
        let frac_full = format!("{:09}", self.nanosecond);
        let frac_trimmed = frac_full.trim_end_matches('0');
        format!("{}.{}Z", base, frac_trimmed)
    }
}

#[derive(Debug, Clone)]
pub struct CsvRecord {
    pub timestamp: UtcTimestamp,
    pub clock: UtcTimestamp,
    pub suffix: String,
    pub time_text: String,
    pub line_number: usize,
    pub bar: Option<Bar>,
    pub has_bar_volume: bool,
    pub trade: Option<Trade>,
    pub has_trade_volume: bool,
    pub quote: Option<Quote>,
    pub has_quote_sizes: bool,
    pub scalar: Option<Scalar>,
}

fn is_leap_year(year: i32) -> bool {
    year % 4 == 0 && (year % 100 != 0 || year % 400 == 0)
}

fn days_in_month(year: i32, month: u32) -> u32 {
    match month {
        1 | 3 | 5 | 7 | 8 | 10 | 12 => 31,
        4 | 6 | 9 | 11 => 30,
        2 => {
            if is_leap_year(year) {
                29
            } else {
                28
            }
        }
        _ => 0,
    }
}

pub(crate) fn days_from_civil(year: i32, month: u32, day: u32) -> i64 {
    let adj_year = i64::from(year) - if month <= 2 { 1 } else { 0 };
    let era = adj_year.div_euclid(400);
    let year_of_era = adj_year - era * 400;
    let month_prime = i64::from(month) + if month <= 2 { 9 } else { -3 };
    let day_of_year = (153 * month_prime + 2) / 5 + i64::from(day) - 1;
    let day_of_era = year_of_era * 365 + year_of_era / 4 - year_of_era / 100 + day_of_year;
    era * 146097 + day_of_era - 719468
}

pub(crate) fn civil_from_days(days: i64) -> (i32, u32, u32) {
    let shifted = days + 719468;
    let era = shifted.div_euclid(146097);
    let day_of_era = shifted - era * 146097;
    let year_of_era =
        (day_of_era - day_of_era / 1460 + day_of_era / 36524 - day_of_era / 146096) / 365;
    let year_base = year_of_era + era * 400;
    let day_of_year = day_of_era - (365 * year_of_era + year_of_era / 4 - year_of_era / 100);
    let month_prime = (5 * day_of_year + 2) / 153;
    let day = (day_of_year - (153 * month_prime + 2) / 5 + 1) as u32;
    let month = (if month_prime < 10 {
        month_prime + 3
    } else {
        month_prime - 9
    }) as u32;
    let year = (year_base + if month <= 2 { 1 } else { 0 }) as i32;
    (year, month, day)
}

fn parse_fixed_digits(segment: &[u8]) -> Result<u32, String> {
    let mut total: u32 = 0;
    for &byte in segment {
        if !byte.is_ascii_digit() {
            return Err("non-digit character".to_string());
        }
        total = total * 10 + u32::from(byte - b'0');
    }
    Ok(total)
}

pub(crate) fn parse_timezone(raw: &[u8]) -> Result<i64, String> {
    if raw == b"Z" {
        return Ok(0);
    }
    if raw.len() < 3 || (raw[0] != b'+' && raw[0] != b'-') {
        return Err("invalid timezone".to_string());
    }

    let sign: i64 = if raw[0] == b'-' { -1 } else { 1 };
    let body = &raw[1..];
    let tz_hour: u32;
    let mut tz_minute: u32 = 0;

    if body.len() == 2 {
        tz_hour = parse_fixed_digits(body)?;
    } else if body.len() == 4 {
        tz_hour = parse_fixed_digits(&body[0..2])?;
        tz_minute = parse_fixed_digits(&body[2..4])?;
    } else if body.len() == 5 {
        if body[2] != b':' {
            return Err("invalid timezone separator".to_string());
        }
        tz_hour = parse_fixed_digits(&body[0..2])?;
        tz_minute = parse_fixed_digits(&body[3..5])?;
    } else {
        return Err("invalid timezone length".to_string());
    }

    if tz_hour > 23 || tz_minute > 59 {
        return Err("timezone offset out of range".to_string());
    }
    Ok(sign * (i64::from(tz_hour) * 3600 + i64::from(tz_minute) * 60))
}

fn build_validated_timestamp(
    year: i32,
    month: u32,
    day: u32,
    hour: u32,
    minute: u32,
    second: u32,
    nanosecond: u32,
    offset_seconds: i64,
) -> Result<UtcTimestamp, String> {
    let max_day = days_in_month(year, month);
    if max_day == 0 || day < 1 || day > max_day {
        return Err("calendar date does not exist".to_string());
    }
    let days = days_from_civil(year, month, day);
    let epoch_seconds =
        days * 86400 + i64::from(hour) * 3600 + i64::from(minute) * 60 + i64::from(second)
            - offset_seconds;
    Ok(UtcTimestamp {
        epoch_seconds,
        nanosecond,
    })
}

pub fn parse_timestamp(raw: &str) -> Result<UtcTimestamp, String> {
    let trimmed = raw.trim();
    let mut rest = trimmed.as_bytes();
    if rest.len() < 8 {
        return Err("timestamp too short".to_string());
    }

    let year = parse_fixed_digits(&rest[0..4])? as i32;
    let sep_candidate = rest[4];
    let month: u32;
    let day: u32;

    if sep_candidate == b'/' || sep_candidate == b'-' {
        if rest.len() < 10 || rest[7] != sep_candidate {
            return Err("inconsistent or incomplete date format".to_string());
        }
        month = parse_fixed_digits(&rest[5..7])?;
        day = parse_fixed_digits(&rest[8..10])?;
        rest = &rest[10..];
    } else if sep_candidate.is_ascii_digit() {
        month = parse_fixed_digits(&rest[4..6])?;
        day = parse_fixed_digits(&rest[6..8])?;
        rest = &rest[8..];
    } else {
        return Err("invalid date separator".to_string());
    }

    if !(1..=12).contains(&month) || !(1..=31).contains(&day) {
        return Err("date out of range".to_string());
    }

    if rest.is_empty() {
        return build_validated_timestamp(year, month, day, 0, 0, 0, 0, 0);
    }

    if rest[0] != b' ' && rest[0] != b'T' {
        return Err("expected ' ' or 'T' between date and time".to_string());
    }
    rest = &rest[1..];
    if rest.len() < 4 {
        return Err("incomplete time component".to_string());
    }

    let hour = parse_fixed_digits(&rest[0..2])?;
    if hour > 23 {
        return Err("invalid hour".to_string());
    }
    rest = &rest[2..];

    let mut has_colon = false;
    if !rest.is_empty() && rest[0] == b':' {
        has_colon = true;
        rest = &rest[1..];
    }
    if rest.len() < 2 {
        return Err("incomplete minute component".to_string());
    }
    let minute = parse_fixed_digits(&rest[0..2])?;
    if minute > 59 {
        return Err("invalid minute".to_string());
    }
    rest = &rest[2..];

    let mut second: u32 = 0;
    let mut nanosecond: u32 = 0;
    let mut offset_seconds: i64 = 0;

    if !rest.is_empty() {
        let lead = rest[0];
        if lead == b'Z' || lead == b'+' || lead == b'-' {
            offset_seconds = parse_timezone(rest)?;
            rest = &[];
        } else if lead == b'.' {
            return Err("fractional minutes are not supported".to_string());
        } else {
            if has_colon {
                if lead != b':' {
                    return Err("expected ':' before seconds".to_string());
                }
                rest = &rest[1..];
            } else if lead == b':' {
                return Err("unexpected ':' before seconds".to_string());
            }

            if rest.len() < 2 {
                return Err("incomplete second component".to_string());
            }
            second = parse_fixed_digits(&rest[0..2])?;
            if second > 59 {
                return Err("invalid second".to_string());
            }
            rest = &rest[2..];

            if !rest.is_empty() && rest[0] == b'.' {
                rest = &rest[1..];
                let mut digit_count: usize = 0;
                while digit_count < rest.len() && rest[digit_count].is_ascii_digit() {
                    digit_count += 1;
                }
                if !(1..=7).contains(&digit_count) {
                    return Err("fractional seconds must have between 1 and 7 digits".to_string());
                }
                let mut scale: u32 = 100_000_000;
                for idx in 0..digit_count {
                    nanosecond += u32::from(rest[idx] - b'0') * scale;
                    scale /= 10;
                }
                rest = &rest[digit_count..];
            }

            if !rest.is_empty() {
                offset_seconds = parse_timezone(rest)?;
                rest = &[];
            }
        }
    }

    if !rest.is_empty() {
        return Err("unexpected trailing characters".to_string());
    }

    build_validated_timestamp(
        year,
        month,
        day,
        hour,
        minute,
        second,
        nanosecond,
        offset_seconds,
    )
}

pub fn parse_upper_bound_timestamp(raw: &str) -> Result<UtcTimestamp, String> {
    let trimmed = raw.trim();
    let parsed = parse_timestamp(trimmed)?;
    if !trimmed.contains(' ') && !trimmed.contains('T') {
        return Ok(UtcTimestamp {
            epoch_seconds: parsed.epoch_seconds + 86399,
            nanosecond: 999_999_999,
        });
    }
    Ok(parsed)
}

fn parse_finite_float(raw: &str, field_name: &str) -> Result<f64, String> {
    if raw.is_empty() {
        return Err(format!("invalid {} \"{}\"", field_name, raw));
    }
    let value: f64 = raw
        .parse()
        .map_err(|err| format!("invalid {} \"{}\": {}", field_name, raw, err))?;
    if !value.is_finite() {
        return Err(format!("non-finite {} \"{}\"", field_name, raw));
    }
    Ok(value)
}

fn parse_csv_record(fields: &[&str], kind: DataKind) -> Result<CsvRecord, String> {
    if fields.len() < 2 {
        return Err(format!("expected at least 2 columns, got {}", fields.len()));
    }

    let timestamp = parse_timestamp(fields[0])
        .map_err(|err| format!("invalid timestamp \"{}\": {}", fields[0], err))?;
    let (clock, suffix) = parse_clock(fields[0])?;
    let epoch_sec = timestamp.epoch_seconds;

    match kind {
        DataKind::Ohlcv => {
            if fields.len() != 5 && fields.len() != 6 {
                return Err(format!(
                    "ohlcv expects 5 or 6 columns, got {}",
                    fields.len()
                ));
            }
            let open_price = parse_finite_float(fields[1], "open")?;
            let high_price = parse_finite_float(fields[2], "high")?;
            let low_price = parse_finite_float(fields[3], "low")?;
            let close_price = parse_finite_float(fields[4], "close")?;
            let mut volume = 0.0;
            let mut has_volume = false;
            if fields.len() == 6 && !fields[5].is_empty() {
                volume = parse_finite_float(fields[5], "volume")?;
                has_volume = true;
            }
            Ok(CsvRecord {
                timestamp,
                clock,
                suffix,
                time_text: String::new(),
                line_number: 0,
                bar: Some(Bar::new(
                    epoch_sec,
                    open_price,
                    high_price,
                    low_price,
                    close_price,
                    volume,
                )),
                has_bar_volume: has_volume,
                trade: None,
                has_trade_volume: false,
                quote: None,
                has_quote_sizes: false,
                scalar: None,
            })
        }
        DataKind::Trade => {
            if fields.len() != 2 && fields.len() != 3 {
                return Err(format!(
                    "trade expects 2 or 3 columns, got {}",
                    fields.len()
                ));
            }
            let price = parse_finite_float(fields[1], "price")?;
            let mut volume = 0.0;
            let mut has_volume = false;
            if fields.len() == 3 && !fields[2].is_empty() {
                volume = parse_finite_float(fields[2], "volume")?;
                has_volume = true;
            }
            Ok(CsvRecord {
                timestamp,
                clock,
                suffix,
                time_text: String::new(),
                line_number: 0,
                bar: None,
                has_bar_volume: false,
                trade: Some(Trade::new(epoch_sec, price, volume)),
                has_trade_volume: has_volume,
                quote: None,
                has_quote_sizes: false,
                scalar: None,
            })
        }
        DataKind::Quote => {
            if fields.len() != 3 && fields.len() != 5 {
                return Err(format!(
                    "quote expects 3 or 5 columns, got {}",
                    fields.len()
                ));
            }
            let ask_price = parse_finite_float(fields[1], "askPrice")?;
            let bid_price = parse_finite_float(fields[2], "bidPrice")?;
            let mut ask_size = 0.0;
            let mut bid_size = 0.0;
            let mut has_sizes = false;
            if fields.len() == 5 && (!fields[3].is_empty() || !fields[4].is_empty()) {
                if fields[3].is_empty() || fields[4].is_empty() {
                    return Err(
                        "quote askSize and bidSize must both be provided or both be empty"
                            .to_string(),
                    );
                }
                ask_size = parse_finite_float(fields[3], "askSize")?;
                bid_size = parse_finite_float(fields[4], "bidSize")?;
                has_sizes = true;
            }
            Ok(CsvRecord {
                timestamp,
                clock,
                suffix,
                time_text: String::new(),
                line_number: 0,
                bar: None,
                has_bar_volume: false,
                trade: None,
                has_trade_volume: false,
                quote: Some(Quote::new(
                    epoch_sec, bid_price, ask_price, bid_size, ask_size,
                )),
                has_quote_sizes: has_sizes,
                scalar: None,
            })
        }
        DataKind::Scalar => {
            if fields.len() != 2 {
                return Err(format!("scalar expects 2 columns, got {}", fields.len()));
            }
            let value = parse_finite_float(fields[1], "value")?;
            Ok(CsvRecord {
                timestamp,
                clock,
                suffix,
                time_text: String::new(),
                line_number: 0,
                bar: None,
                has_bar_volume: false,
                trade: None,
                has_trade_volume: false,
                quote: None,
                has_quote_sizes: false,
                scalar: Some(Scalar::new(epoch_sec, value)),
            })
        }
    }
}

pub fn parse_csv(
    content: &str,
    kind: DataKind,
    delimiter: char,
    has_header: bool,
) -> Result<Vec<CsvRecord>, String> {
    let mut records: Vec<CsvRecord> = Vec::new();
    let mut line_number: usize = 0;
    let mut header_skipped = false;

    for raw_line in content.lines() {
        let line = if line_number == 0 {
            raw_line.strip_prefix('\u{feff}').unwrap_or(raw_line)
        } else {
            raw_line
        };
        line_number += 1;

        let trimmed = line.trim();
        if trimmed.is_empty() || trimmed.starts_with('#') || trimmed.starts_with("//") {
            continue;
        }
        if has_header && !header_skipped {
            header_skipped = true;
            continue;
        }

        let fields: Vec<&str> = trimmed.split(delimiter).map(str::trim).collect();
        let mut record = parse_csv_record(&fields, kind)
            .map_err(|err| format!("line {}: {}", line_number, err))?;
        record.line_number = line_number;
        records.push(record);
    }

    Ok(records)
}

pub fn load_csv_file(
    path: &str,
    kind: DataKind,
    delimiter: char,
    has_header: bool,
) -> Result<Vec<CsvRecord>, String> {
    let content =
        fs::read_to_string(path).map_err(|err| format!("open csv \"{}\": {}", path, err))?;
    parse_csv(&content, kind, delimiter, has_header).map_err(|err| format!("{}: {}", path, err))
}

pub fn parse_clock(raw: &str) -> Result<(UtcTimestamp, String), String> {
    let timestamp = parse_timestamp(raw)?;
    let text = raw.trim();
    let suffix = text
        .find([' ', 'T'])
        .and_then(|i| {
            text[i + 1..]
                .find(['Z', '+', '-'])
                .map(|j| &text[i + 1 + j..])
        })
        .unwrap_or("");
    let offset = if suffix.is_empty() {
        0
    } else {
        parse_timezone(suffix.as_bytes())?
    };
    Ok((
        UtcTimestamp {
            epoch_seconds: timestamp.epoch_seconds + offset,
            nanosecond: timestamp.nanosecond,
        },
        suffix.into(),
    ))
}

pub fn resolve_filter(raw: &str, zone: &DataTimeZone, upper: bool) -> Result<UtcTimestamp, String> {
    let (mut clock, suffix) = parse_clock(raw)?;
    if upper && !raw.trim().contains([' ', 'T']) {
        clock.epoch_seconds += 86399;
        clock.nanosecond = 999_999_999;
    }
    let (seconds, _) = zone.resolve(clock.epoch_seconds, &suffix, true)?;
    Ok(UtcTimestamp {
        epoch_seconds: seconds,
        nanosecond: clock.nanosecond,
    })
}

pub fn resolve_records(
    records: &[CsvRecord],
    zone: &DataTimeZone,
) -> Result<Vec<CsvRecord>, String> {
    records
        .iter()
        .map(|original| {
            let mut rec = original.clone();
            let (seconds, suffix) = zone
                .resolve(rec.clock.epoch_seconds, &rec.suffix, false)
                .map_err(|err| format!("line {}: {}", rec.line_number, err))?;
            rec.timestamp = UtcTimestamp {
                epoch_seconds: seconds,
                nanosecond: rec.clock.nanosecond,
            };
            rec.time_text = rec.clock.format_utc().trim_end_matches('Z').to_string() + &suffix;
            if let Some(entity) = &mut rec.bar {
                entity.time = seconds;
            }
            if let Some(entity) = &mut rec.quote {
                entity.time = seconds;
            }
            if let Some(entity) = &mut rec.trade {
                entity.time = seconds;
            }
            if let Some(entity) = &mut rec.scalar {
                entity.time = seconds;
            }
            Ok(rec)
        })
        .collect()
}
