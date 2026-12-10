use std::collections::{HashMap, HashSet};
use std::fmt::Write as _;
use std::path::Path;

use zpano::entities::scalar::Scalar;
use zpano::indicators::core::descriptor::descriptor_of;
use zpano::indicators::core::identifier::Identifier;
use zpano::indicators::core::indicator::{Indicator, Output};
use zpano::indicators::core::outputs::band::Band;
use zpano::indicators::core::outputs::heatmap::Heatmap;
use zpano::indicators::core::outputs::levels::Levels;
use zpano::indicators::core::outputs::polyline::Polyline;
use zpano::indicators::core::outputs::shape::Shape;
use zpano::indicators::core::pane::Pane;
use zpano::indicators::core::role::Role;
use zpano::indicators::factory::create_indicator;

use crate::csv::{
    CsvRecord, DataKind, data_kind_series_type, parse_data_kind, resolve_filter, resolve_records,
};
use crate::timezone::DataTimeZone;

const DEFAULT_LINE_PALETTE: &[&str] = &[
    "#2196F3", "#FF9800", "#4CAF50", "#ef5350", "#9C27B0", "#00BCD4", "#795548", "#607D8B",
];

const DEFAULT_BAND_PALETTE: &[&str] = &[
    "rgba(33,150,243,0.12)",
    "rgba(255,152,0,0.12)",
    "rgba(76,175,80,0.12)",
    "rgba(156,39,176,0.12)",
    "rgba(0,188,212,0.12)",
];

const DEFAULT_AREA_PALETTE: &[&str] = &[
    "rgba(38,166,154,0.35)",
    "rgba(33,150,243,0.30)",
    "rgba(255,152,0,0.30)",
    "rgba(156,39,176,0.30)",
];

const TOP_KEYS: &[&str] = &["description", "data", "layout", "indicators"];
const DATA_KEYS: &[&str] = &[
    "dataTimeZone",
    "file",
    "type",
    "delimiter",
    "hasHeader",
    "key",
    "mnemonic",
    "description",
    "from",
    "to",
    "last",
    "warmup",
];
const LAYOUT_KEYS: &[&str] = &[
    "width",
    "widthMin",
    "widthMax",
    "axisLeft",
    "axisRight",
    "crosshair",
    "volumeInPricePane",
    "linearView",
    "nav",
    "timeTicksFormat",
    "timeAnnotationFormat",
    "timeTicks",
    "pricePaneHeight",
    "indicatorPaneHeight",
    "heatmapPaneHeight",
    "interpolation",
];
const INDICATOR_KEYS: &[&str] = &[
    "identifier",
    "params",
    "key",
    "pane",
    "horizontals",
    "outputs",
];
const HORIZONTAL_KEYS: &[&str] = &["value", "color", "width", "dash"];
const OUTPUT_OVERRIDE_KEYS: &[&str] = &[
    "enabled",
    "key",
    "mnemonic",
    "pane",
    "group",
    "renderAs",
    "baseline",
    "color",
    "width",
    "dash",
    "interpolation",
    "gradient",
    "invertGradient",
    "horizontals",
];

#[derive(Debug, Clone, PartialEq)]
pub enum StrictJson {
    Null,
    Bool(bool),
    Int(i64),
    Float(f64),
    Str(String),
    Array(Vec<StrictJson>),
    Object(Vec<(String, StrictJson)>),
}

impl StrictJson {
    pub fn parse(input: &str) -> Result<StrictJson, String> {
        let bytes = input.as_bytes();
        let mut cursor: usize = 0;
        skip_json_ws(bytes, &mut cursor);
        if cursor >= bytes.len() {
            return Err("decode config: empty JSON input".to_string());
        }
        let value = parse_json_value(bytes, &mut cursor)
            .map_err(|err| format!("decode config: {}", err))?;
        skip_json_ws(bytes, &mut cursor);
        if cursor < bytes.len() {
            return Err("decode config: unexpected trailing JSON content".to_string());
        }
        Ok(value)
    }

    #[cfg(test)]
    pub fn get(&self, key: &str) -> Option<&StrictJson> {
        match self {
            StrictJson::Object(entries) => entries
                .iter()
                .find(|(entry_key, _)| entry_key == key)
                .map(|(_, val)| val),
            _ => None,
        }
    }

    pub fn to_compact_json(&self) -> String {
        let mut out = String::new();
        self.write_compact(&mut out);
        out
    }

    pub fn to_indented_json(&self) -> String {
        let mut out = String::with_capacity(1024);
        self.write_indented(&mut out, 0);
        out.push('\n');
        out
    }

    fn write_compact(&self, out: &mut String) {
        match self {
            StrictJson::Null => out.push_str("null"),
            StrictJson::Bool(flag) => out.push_str(if *flag { "true" } else { "false" }),
            StrictJson::Int(num) => {
                let _ = write!(out, "{}", num);
            }
            StrictJson::Float(num) => write_json_float(out, *num),
            StrictJson::Str(text) => write_escaped_string(out, text),
            StrictJson::Array(items) => {
                out.push('[');
                for (idx, item) in items.iter().enumerate() {
                    if idx > 0 {
                        out.push(',');
                    }
                    item.write_compact(out);
                }
                out.push(']');
            }
            StrictJson::Object(entries) => {
                out.push('{');
                for (idx, (key, val)) in entries.iter().enumerate() {
                    if idx > 0 {
                        out.push(',');
                    }
                    write_escaped_string(out, key);
                    out.push(':');
                    val.write_compact(out);
                }
                out.push('}');
            }
        }
    }

    fn write_indented(&self, out: &mut String, depth: usize) {
        match self {
            StrictJson::Null => out.push_str("null"),
            StrictJson::Bool(flag) => out.push_str(if *flag { "true" } else { "false" }),
            StrictJson::Int(num) => {
                let _ = write!(out, "{}", num);
            }
            StrictJson::Float(num) => write_json_float(out, *num),
            StrictJson::Str(text) => write_escaped_string(out, text),
            StrictJson::Array(items) => {
                if items.is_empty() {
                    out.push_str("[]");
                    return;
                }
                out.push_str("[\n");
                let next_depth = depth + 2;
                for (idx, item) in items.iter().enumerate() {
                    push_spaces(out, next_depth);
                    item.write_indented(out, next_depth);
                    if idx + 1 < items.len() {
                        out.push(',');
                    }
                    out.push('\n');
                }
                push_spaces(out, depth);
                out.push(']');
            }
            StrictJson::Object(entries) => {
                if entries.is_empty() {
                    out.push_str("{}");
                    return;
                }
                out.push_str("{\n");
                let next_depth = depth + 2;
                for (idx, (key, val)) in entries.iter().enumerate() {
                    push_spaces(out, next_depth);
                    write_escaped_string(out, key);
                    out.push_str(": ");
                    val.write_indented(out, next_depth);
                    if idx + 1 < entries.len() {
                        out.push(',');
                    }
                    out.push('\n');
                }
                push_spaces(out, depth);
                out.push('}');
            }
        }
    }
}

fn push_spaces(out: &mut String, count: usize) {
    for _ in 0..count {
        out.push(' ');
    }
}

fn write_escaped_string(out: &mut String, text: &str) {
    out.push('"');
    for ch in text.chars() {
        match ch {
            '"' => out.push_str("\\\""),
            '\\' => out.push_str("\\\\"),
            '\u{0008}' => out.push_str("\\b"),
            '\u{000c}' => out.push_str("\\f"),
            '\n' => out.push_str("\\n"),
            '\r' => out.push_str("\\r"),
            '\t' => out.push_str("\\t"),
            ctrl if (ctrl as u32) < 0x20 => {
                let _ = write!(out, "\\u{:04x}", ctrl as u32);
            }
            normal => out.push(normal),
        }
    }
    out.push('"');
}

fn write_json_float(out: &mut String, raw_val: f64) {
    if !raw_val.is_finite() {
        out.push_str("null");
        return;
    }
    let val = if raw_val == 0.0 { 0.0 } else { raw_val };
    if val.fract() == 0.0 && (-9_007_199_254_740_991.0..=9_007_199_254_740_991.0).contains(&val) {
        let _ = write!(out, "{}", val as i64);
    } else {
        let _ = write!(out, "{}", val);
    }
}

fn skip_json_ws(bytes: &[u8], cursor: &mut usize) {
    while *cursor < bytes.len() {
        match bytes[*cursor] {
            b' ' | b'\t' | b'\r' | b'\n' => *cursor += 1,
            _ => break,
        }
    }
}

fn parse_json_value(bytes: &[u8], cursor: &mut usize) -> Result<StrictJson, String> {
    skip_json_ws(bytes, cursor);
    if *cursor >= bytes.len() {
        return Err("unexpected end of JSON input".to_string());
    }
    match bytes[*cursor] {
        b'"' => parse_json_string(bytes, cursor).map(StrictJson::Str),
        b'{' => parse_json_object(bytes, cursor),
        b'[' => parse_json_array(bytes, cursor),
        b't' => parse_json_literal(bytes, cursor, b"true", StrictJson::Bool(true)),
        b'f' => parse_json_literal(bytes, cursor, b"false", StrictJson::Bool(false)),
        b'n' => parse_json_literal(bytes, cursor, b"null", StrictJson::Null),
        lead if lead == b'-' || lead.is_ascii_digit() => parse_json_number(bytes, cursor),
        other => Err(format!("unexpected byte 0x{:02x}", other)),
    }
}

fn parse_json_literal(
    bytes: &[u8],
    cursor: &mut usize,
    expected: &[u8],
    result: StrictJson,
) -> Result<StrictJson, String> {
    if *cursor + expected.len() > bytes.len()
        || &bytes[*cursor..*cursor + expected.len()] != expected
    {
        return Err("invalid JSON literal".to_string());
    }
    *cursor += expected.len();
    Ok(result)
}

fn parse_hex_u16(segment: &[u8]) -> Result<u16, String> {
    let mut total: u16 = 0;
    for &byte in segment {
        let digit = match byte {
            b'0'..=b'9' => u16::from(byte - b'0'),
            b'a'..=b'f' => u16::from(byte - b'a' + 10),
            b'A'..=b'F' => u16::from(byte - b'A' + 10),
            _ => return Err("invalid unicode escape".to_string()),
        };
        total = (total << 4) | digit;
    }
    Ok(total)
}

fn parse_json_string(bytes: &[u8], cursor: &mut usize) -> Result<String, String> {
    if *cursor >= bytes.len() || bytes[*cursor] != b'"' {
        return Err("expected '\"'".to_string());
    }
    *cursor += 1;
    let mut result = String::new();

    while *cursor < bytes.len() {
        let byte = bytes[*cursor];
        if byte == b'"' {
            *cursor += 1;
            return Ok(result);
        }
        if byte < 0x20 {
            return Err("unescaped control character in JSON string".to_string());
        }
        if byte == b'\\' {
            *cursor += 1;
            if *cursor >= bytes.len() {
                return Err("unterminated escape sequence".to_string());
            }
            let esc = bytes[*cursor];
            *cursor += 1;
            match esc {
                b'"' => result.push('"'),
                b'\\' => result.push('\\'),
                b'/' => result.push('/'),
                b'b' => result.push('\u{0008}'),
                b'f' => result.push('\u{000c}'),
                b'n' => result.push('\n'),
                b'r' => result.push('\r'),
                b't' => result.push('\t'),
                b'u' => {
                    if *cursor + 4 > bytes.len() {
                        return Err("incomplete unicode escape".to_string());
                    }
                    let code_unit = parse_hex_u16(&bytes[*cursor..*cursor + 4])?;
                    *cursor += 4;
                    if (0xD800..=0xDBFF).contains(&code_unit) {
                        if *cursor + 6 > bytes.len()
                            || bytes[*cursor] != b'\\'
                            || bytes[*cursor + 1] != b'u'
                        {
                            return Err("unpaired high surrogate".to_string());
                        }
                        let low_unit = parse_hex_u16(&bytes[*cursor + 2..*cursor + 6])?;
                        if !(0xDC00..=0xDFFF).contains(&low_unit) {
                            return Err("invalid low surrogate".to_string());
                        }
                        *cursor += 6;
                        let combined = 0x10000
                            + (((u32::from(code_unit) - 0xD800) << 10)
                                | (u32::from(low_unit) - 0xDC00));
                        let decoded = char::from_u32(combined)
                            .ok_or_else(|| "invalid codepoint".to_string())?;
                        result.push(decoded);
                    } else if (0xDC00..=0xDFFF).contains(&code_unit) {
                        return Err("unpaired low surrogate".to_string());
                    } else {
                        let decoded = char::from_u32(u32::from(code_unit))
                            .ok_or_else(|| "invalid codepoint".to_string())?;
                        result.push(decoded);
                    }
                }
                _ => return Err("invalid string escape".to_string()),
            }
        } else {
            let remaining = std::str::from_utf8(&bytes[*cursor..])
                .map_err(|_| "invalid UTF-8 in JSON string".to_string())?;
            let ch = remaining
                .chars()
                .next()
                .ok_or_else(|| "unexpected end of string".to_string())?;
            result.push(ch);
            *cursor += ch.len_utf8();
        }
    }

    Err("unterminated JSON string".to_string())
}

fn parse_json_number(bytes: &[u8], cursor: &mut usize) -> Result<StrictJson, String> {
    let start = *cursor;
    if bytes[*cursor] == b'-' {
        *cursor += 1;
        if *cursor >= bytes.len() {
            return Err("incomplete negative number".to_string());
        }
    }

    if bytes[*cursor] == b'0' {
        *cursor += 1;
        if *cursor < bytes.len() && bytes[*cursor].is_ascii_digit() {
            return Err("leading zeros are not allowed in JSON numbers".to_string());
        }
    } else if bytes[*cursor].is_ascii_digit() {
        while *cursor < bytes.len() && bytes[*cursor].is_ascii_digit() {
            *cursor += 1;
        }
    } else {
        return Err("expected digit in JSON number".to_string());
    }

    let mut is_float = false;
    if *cursor < bytes.len() && bytes[*cursor] == b'.' {
        is_float = true;
        *cursor += 1;
        let frac_start = *cursor;
        while *cursor < bytes.len() && bytes[*cursor].is_ascii_digit() {
            *cursor += 1;
        }
        if *cursor == frac_start {
            return Err("expected digit after decimal point".to_string());
        }
    }

    if *cursor < bytes.len() && (bytes[*cursor] == b'e' || bytes[*cursor] == b'E') {
        is_float = true;
        *cursor += 1;
        if *cursor < bytes.len() && (bytes[*cursor] == b'+' || bytes[*cursor] == b'-') {
            *cursor += 1;
        }
        let exp_start = *cursor;
        while *cursor < bytes.len() && bytes[*cursor].is_ascii_digit() {
            *cursor += 1;
        }
        if *cursor == exp_start {
            return Err("expected digit in exponent".to_string());
        }
    }

    let slice = std::str::from_utf8(&bytes[start..*cursor])
        .map_err(|_| "invalid number UTF-8".to_string())?;
    if !is_float {
        if let Ok(int_val) = slice.parse::<i64>() {
            return Ok(StrictJson::Int(int_val));
        }
    }
    let float_val: f64 = slice
        .parse()
        .map_err(|err| format!("invalid JSON number \"{}\": {}", slice, err))?;
    if !float_val.is_finite() {
        return Err(format!("non-finite JSON number \"{}\"", slice));
    }
    Ok(StrictJson::Float(float_val))
}

fn parse_json_array(bytes: &[u8], cursor: &mut usize) -> Result<StrictJson, String> {
    *cursor += 1;
    skip_json_ws(bytes, cursor);
    let mut items: Vec<StrictJson> = Vec::new();
    if *cursor < bytes.len() && bytes[*cursor] == b']' {
        *cursor += 1;
        return Ok(StrictJson::Array(items));
    }
    loop {
        let item = parse_json_value(bytes, cursor)?;
        items.push(item);
        skip_json_ws(bytes, cursor);
        if *cursor >= bytes.len() {
            return Err("unterminated JSON array".to_string());
        }
        match bytes[*cursor] {
            b',' => {
                *cursor += 1;
                skip_json_ws(bytes, cursor);
            }
            b']' => {
                *cursor += 1;
                return Ok(StrictJson::Array(items));
            }
            _ => return Err("expected ',' or ']' in JSON array".to_string()),
        }
    }
}

fn parse_json_object(bytes: &[u8], cursor: &mut usize) -> Result<StrictJson, String> {
    *cursor += 1;
    skip_json_ws(bytes, cursor);
    let mut entries: Vec<(String, StrictJson)> = Vec::new();
    if *cursor < bytes.len() && bytes[*cursor] == b'}' {
        *cursor += 1;
        return Ok(StrictJson::Object(entries));
    }
    loop {
        skip_json_ws(bytes, cursor);
        if *cursor >= bytes.len() || bytes[*cursor] != b'"' {
            return Err("expected string key in JSON object".to_string());
        }
        let key = parse_json_string(bytes, cursor)?;
        skip_json_ws(bytes, cursor);
        if *cursor >= bytes.len() || bytes[*cursor] != b':' {
            return Err("expected ':' after JSON object key".to_string());
        }
        *cursor += 1;
        let val = parse_json_value(bytes, cursor)?;
        if let Some(existing) = entries.iter_mut().find(|(entry_key, _)| entry_key == &key) {
            existing.1 = val;
        } else {
            entries.push((key, val));
        }
        skip_json_ws(bytes, cursor);
        if *cursor >= bytes.len() {
            return Err("unterminated JSON object".to_string());
        }
        match bytes[*cursor] {
            b',' => {
                *cursor += 1;
            }
            b'}' => {
                *cursor += 1;
                return Ok(StrictJson::Object(entries));
            }
            _ => return Err("expected ',' or '}' in JSON object".to_string()),
        }
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum PaneDestination {
    Price,
    Own,
    None,
}

#[derive(Debug, Clone)]
pub struct HorizontalSpec {
    pub value: f64,
    pub color: String,
    pub width: f64,
    pub dash: String,
}

#[derive(Debug, Clone, Default)]
pub struct OutputOverride {
    pub enabled: Option<bool>,
    pub key: String,
    pub mnemonic: String,
    pub pane: String,
    pub group: String,
    pub render_as: String,
    pub baseline: Option<f64>,
    pub color: String,
    pub width: Option<f64>,
    pub dash: String,
    pub interpolation: String,
    pub gradient: Option<StrictJson>,
    pub invert_gradient: Option<bool>,
    pub horizontals: Vec<HorizontalSpec>,
}

#[derive(Debug, Clone)]
pub struct IndicatorConfig {
    pub identifier: String,
    pub params_json: String,
    pub key: String,
    pub pane: String,
    pub horizontals: Vec<HorizontalSpec>,
    pub outputs: Vec<(String, OutputOverride)>,
}

impl IndicatorConfig {
    fn find_override(&self, output_idx: usize) -> Option<&OutputOverride> {
        let target_key = output_idx.to_string();
        self.outputs
            .iter()
            .find(|(raw_key, _)| raw_key == &target_key)
            .map(|(_, ov)| ov)
    }
}

#[derive(Debug, Clone)]
pub struct DataConfig {
    pub data_time_zone: String,
    pub file: String,
    pub data_type: String,
    pub delimiter: String,
    pub has_header: bool,
    pub key: String,
    pub mnemonic: String,
    pub description: String,
    pub from_ts: Option<String>,
    pub to_ts: Option<String>,
    pub last: Option<i64>,
    pub warmup: Option<bool>,
}

#[derive(Debug, Clone)]
pub struct LayoutOptions {
    pub width: Option<StrictJson>,
    pub width_min: Option<i64>,
    pub width_max: Option<i64>,
    pub axis_left: Option<bool>,
    pub axis_right: Option<bool>,
    pub crosshair: Option<bool>,
    pub volume_in_price_pane: Option<bool>,
    pub linear_view: String,
    pub nav: Option<bool>,
    pub time_ticks_format: String,
    pub time_annotation_format: String,
    pub time_ticks: Option<i64>,
    pub price_pane_height: Option<StrictJson>,
    pub indicator_pane_height: Option<StrictJson>,
    pub heatmap_pane_height: Option<StrictJson>,
    pub interpolation: String,
}

#[derive(Debug, Clone)]
pub struct StudyConfig {
    pub description: String,
    pub data: DataConfig,
    pub layout: LayoutOptions,
    pub indicators: Vec<IndicatorConfig>,
}

struct PreliminaryOutput {
    output_idx: usize,
    mnemonic: String,
    description: String,
    out_shape: Shape,
    role: Option<Role>,
    dest: PaneDestination,
    override_spec: OutputOverride,
    has_override: bool,
}

struct ResolvedOutputSpec {
    indicator_idx: usize,
    output_idx: usize,
    series_key: String,
    mnemonic: String,
    description: String,
    output_shape: Shape,
    role: Option<Role>,
    target_pane: PaneDestination,
    group_key: String,
    override_spec: OutputOverride,
}

fn check_allowed_keys(
    entries: &[(String, StrictJson)],
    allowed: &[&str],
    context: &str,
) -> Result<(), String> {
    for (key, _) in entries {
        if !allowed.contains(&key.as_str()) {
            return Err(format!(
                "decode config: unknown field \"{}\" in {}",
                key, context
            ));
        }
    }
    Ok(())
}

fn find_field<'a>(entries: &'a [(String, StrictJson)], key: &str) -> Option<&'a StrictJson> {
    entries
        .iter()
        .find(|(entry_key, _)| entry_key == key)
        .map(|(_, val)| val)
}

fn expect_str(
    entries: &[(String, StrictJson)],
    key: &str,
    default_val: &str,
) -> Result<String, String> {
    match find_field(entries, key) {
        None | Some(StrictJson::Null) => Ok(default_val.to_string()),
        Some(StrictJson::Str(text)) => Ok(text.clone()),
        Some(_) => Err(format!("decode config: {} must be a string", key)),
    }
}

fn expect_opt_str(entries: &[(String, StrictJson)], key: &str) -> Result<Option<String>, String> {
    match find_field(entries, key) {
        None | Some(StrictJson::Null) => Ok(None),
        Some(StrictJson::Str(text)) => Ok(Some(text.clone())),
        Some(_) => Err(format!("decode config: {} must be a string or null", key)),
    }
}

fn expect_bool(
    entries: &[(String, StrictJson)],
    key: &str,
    default_val: bool,
) -> Result<bool, String> {
    match find_field(entries, key) {
        None | Some(StrictJson::Null) => Ok(default_val),
        Some(StrictJson::Bool(flag)) => Ok(*flag),
        Some(_) => Err(format!("decode config: {} must be a boolean", key)),
    }
}

fn expect_opt_bool(entries: &[(String, StrictJson)], key: &str) -> Result<Option<bool>, String> {
    match find_field(entries, key) {
        None | Some(StrictJson::Null) => Ok(None),
        Some(StrictJson::Bool(flag)) => Ok(Some(*flag)),
        Some(_) => Err(format!("decode config: {} must be a boolean or null", key)),
    }
}

fn expect_opt_int(entries: &[(String, StrictJson)], key: &str) -> Result<Option<i64>, String> {
    match find_field(entries, key) {
        None | Some(StrictJson::Null) => Ok(None),
        Some(StrictJson::Int(num)) => Ok(Some(*num)),
        Some(_) => Err(format!("decode config: {} must be an integer or null", key)),
    }
}

fn expect_num(
    entries: &[(String, StrictJson)],
    key: &str,
    default_val: f64,
) -> Result<f64, String> {
    match find_field(entries, key) {
        None | Some(StrictJson::Null) => Ok(default_val),
        Some(StrictJson::Int(num)) => Ok(*num as f64),
        Some(StrictJson::Float(num)) => {
            if !num.is_finite() {
                return Err(format!("decode config: {} must be finite", key));
            }
            Ok(*num)
        }
        Some(_) => Err(format!("decode config: {} must be a number", key)),
    }
}

fn expect_opt_num(entries: &[(String, StrictJson)], key: &str) -> Result<Option<f64>, String> {
    match find_field(entries, key) {
        None | Some(StrictJson::Null) => Ok(None),
        Some(StrictJson::Int(num)) => Ok(Some(*num as f64)),
        Some(StrictJson::Float(num)) => {
            if !num.is_finite() {
                return Err(format!("decode config: {} must be finite", key));
            }
            Ok(Some(*num))
        }
        Some(_) => Err(format!("decode config: {} must be a number or null", key)),
    }
}

fn clone_non_null(entries: &[(String, StrictJson)], key: &str) -> Option<StrictJson> {
    match find_field(entries, key) {
        None | Some(StrictJson::Null) => None,
        Some(other) => Some(other.clone()),
    }
}

fn parse_horizontals(
    raw_val: Option<&StrictJson>,
    context: &str,
) -> Result<Vec<HorizontalSpec>, String> {
    let items = match raw_val {
        None | Some(StrictJson::Null) => return Ok(Vec::new()),
        Some(StrictJson::Array(arr)) => arr,
        Some(_) => {
            return Err(format!(
                "decode config: {}.horizontals must be an array",
                context
            ));
        }
    };
    let mut specs = Vec::with_capacity(items.len());
    for (idx, item) in items.iter().enumerate() {
        let obj = match item {
            StrictJson::Object(entries) => entries,
            _ => {
                return Err(format!(
                    "decode config: {}.horizontals[{}] must be an object",
                    context, idx
                ));
            }
        };
        check_allowed_keys(
            obj,
            HORIZONTAL_KEYS,
            &format!("{}.horizontals[{}]", context, idx),
        )?;
        specs.push(HorizontalSpec {
            value: expect_num(obj, "value", 0.0)?,
            color: expect_str(obj, "color", "")?,
            width: expect_num(obj, "width", 0.0)?,
            dash: expect_str(obj, "dash", "")?,
        });
    }
    Ok(specs)
}

fn parse_output_override(raw_val: &StrictJson, context: &str) -> Result<OutputOverride, String> {
    let obj = match raw_val {
        StrictJson::Object(entries) => entries,
        _ => return Err(format!("decode config: {} must be an object", context)),
    };
    check_allowed_keys(obj, OUTPUT_OVERRIDE_KEYS, context)?;
    Ok(OutputOverride {
        enabled: expect_opt_bool(obj, "enabled")?,
        key: expect_str(obj, "key", "")?,
        mnemonic: expect_str(obj, "mnemonic", "")?,
        pane: expect_str(obj, "pane", "")?,
        group: expect_str(obj, "group", "")?,
        render_as: expect_str(obj, "renderAs", "")?,
        baseline: expect_opt_num(obj, "baseline")?,
        color: expect_str(obj, "color", "")?,
        width: expect_opt_num(obj, "width")?,
        dash: expect_str(obj, "dash", "")?,
        interpolation: expect_str(obj, "interpolation", "")?,
        gradient: clone_non_null(obj, "gradient"),
        invert_gradient: expect_opt_bool(obj, "invertGradient")?,
        horizontals: parse_horizontals(find_field(obj, "horizontals"), context)?,
    })
}

pub fn parse_study_config(raw_json: &str) -> Result<StudyConfig, String> {
    let parsed = StrictJson::parse(raw_json)?;
    let root = match &parsed {
        StrictJson::Object(entries) => entries,
        _ => return Err("decode config: top-level JSON value must be an object".to_string()),
    };
    check_allowed_keys(root, TOP_KEYS, "root")?;

    let description = expect_str(root, "description", "")?;

    let empty_entries: Vec<(String, StrictJson)> = Vec::new();
    let data_obj = match find_field(root, "data") {
        None | Some(StrictJson::Null) => &empty_entries,
        Some(StrictJson::Object(entries)) => entries,
        Some(_) => return Err("decode config: data must be an object".to_string()),
    };
    check_allowed_keys(data_obj, DATA_KEYS, "data")?;

    let data_cfg = DataConfig {
        data_time_zone: expect_str(data_obj, "dataTimeZone", "local")?,
        file: expect_str(data_obj, "file", "")?,
        data_type: expect_str(data_obj, "type", "")?,
        delimiter: expect_str(data_obj, "delimiter", "")?,
        has_header: expect_bool(data_obj, "hasHeader", false)?,
        key: expect_str(data_obj, "key", "")?,
        mnemonic: expect_str(data_obj, "mnemonic", "")?,
        description: expect_str(data_obj, "description", "")?,
        from_ts: expect_opt_str(data_obj, "from")?,
        to_ts: expect_opt_str(data_obj, "to")?,
        last: expect_opt_int(data_obj, "last")?,
        warmup: expect_opt_bool(data_obj, "warmup")?,
    };

    if data_cfg.file.trim().is_empty() {
        return Err("data.file is required".to_string());
    }
    if data_cfg.data_type.trim().is_empty() {
        return Err("data.type is required".to_string());
    }
    if let Some(last_count) = data_cfg.last {
        if last_count <= 0 {
            return Err("data.last must be greater than 0".to_string());
        }
    }

    let layout_obj = match find_field(root, "layout") {
        None | Some(StrictJson::Null) => &empty_entries,
        Some(StrictJson::Object(entries)) => entries,
        Some(_) => return Err("decode config: layout must be an object".to_string()),
    };
    check_allowed_keys(layout_obj, LAYOUT_KEYS, "layout")?;

    let layout_opts = LayoutOptions {
        width: clone_non_null(layout_obj, "width"),
        width_min: expect_opt_int(layout_obj, "widthMin")?,
        width_max: expect_opt_int(layout_obj, "widthMax")?,
        axis_left: expect_opt_bool(layout_obj, "axisLeft")?,
        axis_right: expect_opt_bool(layout_obj, "axisRight")?,
        crosshair: expect_opt_bool(layout_obj, "crosshair")?,
        volume_in_price_pane: expect_opt_bool(layout_obj, "volumeInPricePane")?,
        linear_view: expect_str(layout_obj, "linearView", "")?,
        nav: expect_opt_bool(layout_obj, "nav")?,
        time_ticks_format: expect_str(layout_obj, "timeTicksFormat", "")?,
        time_annotation_format: expect_str(layout_obj, "timeAnnotationFormat", "")?,
        time_ticks: expect_opt_int(layout_obj, "timeTicks")?,
        price_pane_height: clone_non_null(layout_obj, "pricePaneHeight"),
        indicator_pane_height: clone_non_null(layout_obj, "indicatorPaneHeight"),
        heatmap_pane_height: clone_non_null(layout_obj, "heatmapPaneHeight"),
        interpolation: expect_str(layout_obj, "interpolation", "")?,
    };

    let raw_indicators = match find_field(root, "indicators") {
        None | Some(StrictJson::Null) => return Err("indicators is required".to_string()),
        Some(StrictJson::Array(arr)) => arr,
        Some(_) => return Err("decode config: indicators must be an array".to_string()),
    };

    let mut indicators = Vec::with_capacity(raw_indicators.len());
    for (ind_idx, raw_ind) in raw_indicators.iter().enumerate() {
        let ind_obj = match raw_ind {
            StrictJson::Object(entries) => entries,
            _ => {
                return Err(format!(
                    "decode config: indicators[{}] must be an object",
                    ind_idx
                ));
            }
        };
        let ind_ctx = format!("indicators[{}]", ind_idx);
        check_allowed_keys(ind_obj, INDICATOR_KEYS, &ind_ctx)?;

        let params_json = match find_field(ind_obj, "params") {
            None | Some(StrictJson::Null) => "{}".to_string(),
            Some(params_val @ StrictJson::Object(_)) => params_val.to_compact_json(),
            Some(_) => {
                return Err(format!(
                    "decode config: {}.params must be an object",
                    ind_ctx
                ));
            }
        };

        let mut outputs_vec: Vec<(String, OutputOverride)> = Vec::new();
        match find_field(ind_obj, "outputs") {
            None | Some(StrictJson::Null) => {}
            Some(StrictJson::Object(out_entries)) => {
                for (out_key, out_val) in out_entries {
                    let out_ctx = format!("{}.outputs[{}]", ind_ctx, out_key);
                    outputs_vec.push((out_key.clone(), parse_output_override(out_val, &out_ctx)?));
                }
            }
            Some(_) => {
                return Err(format!(
                    "decode config: {}.outputs must be an object",
                    ind_ctx
                ));
            }
        }

        indicators.push(IndicatorConfig {
            identifier: expect_str(ind_obj, "identifier", "")?,
            params_json,
            key: expect_str(ind_obj, "key", "")?,
            pane: expect_str(ind_obj, "pane", "")?,
            horizontals: parse_horizontals(find_field(ind_obj, "horizontals"), &ind_ctx)?,
            outputs: outputs_vec,
        });
    }

    Ok(StudyConfig {
        description,
        data: data_cfg,
        layout: layout_opts,
        indicators,
    })
}

pub fn resolve_delimiter(raw: &str) -> Result<char, String> {
    if raw.is_empty() {
        return Ok(';');
    }
    let mut chars = raw.chars();
    let first = chars
        .next()
        .ok_or_else(|| "data.delimiter must be a single character".to_string())?;
    if chars.next().is_some() {
        return Err(format!(
            "data.delimiter must be a single character, got \"{}\"",
            raw
        ));
    }
    Ok(first)
}

fn parse_pane_destination(raw: &str, fallback: Pane) -> Result<PaneDestination, String> {
    let lowered = raw.trim().to_ascii_lowercase();
    match lowered.as_str() {
        "" => {
            if fallback == Pane::Price {
                Ok(PaneDestination::Price)
            } else {
                Ok(PaneDestination::Own)
            }
        }
        "price" => Ok(PaneDestination::Price),
        "own" => Ok(PaneDestination::Own),
        "none" => Ok(PaneDestination::None),
        _ => Err(format!(
            "invalid pane \"{}\" (expected price, own, or none)",
            raw
        )),
    }
}

fn select_window_indices(
    records: &[CsvRecord],
    cfg: &DataConfig,
    zone: &DataTimeZone,
) -> Result<(Vec<usize>, Vec<usize>), String> {
    let from_time = match &cfg.from_ts {
        Some(raw_from) if !raw_from.trim().is_empty() => Some(
            resolve_filter(raw_from, zone, false)
                .map_err(|err| format!("invalid data.from \"{}\": {}", raw_from, err))?,
        ),
        _ => None,
    };

    let to_time = match &cfg.to_ts {
        Some(raw_to) if !raw_to.trim().is_empty() => Some(
            resolve_filter(raw_to, zone, true)
                .map_err(|err| format!("invalid data.to \"{}\": {}", raw_to, err))?,
        ),
        _ => None,
    };

    if let (Some(lower_ts), Some(upper_ts)) = (from_time, to_time) {
        if lower_ts > upper_ts {
            return Err("data.from must not be after data.to".to_string());
        }
    }

    let mut window_indices: Vec<usize> = Vec::new();
    for (idx, rec) in records.iter().enumerate() {
        let ts = rec.timestamp;
        if let Some(lower_ts) = from_time {
            if ts < lower_ts {
                continue;
            }
        }
        if let Some(upper_ts) = to_time {
            if ts > upper_ts {
                continue;
            }
        }
        window_indices.push(idx);
    }

    if let Some(last_limit) = cfg.last {
        let limit = last_limit as usize;
        if window_indices.len() > limit {
            let drop_count = window_indices.len() - limit;
            window_indices.drain(0..drop_count);
        }
    }

    let warmup = cfg.warmup.unwrap_or(true);
    if !warmup || window_indices.is_empty() {
        let feed_copy = window_indices.clone();
        return Ok((window_indices, feed_copy));
    }

    let last_window_idx = *window_indices.last().unwrap_or(&0);
    let mut feed_indices: Vec<usize> = Vec::with_capacity(last_window_idx + 1);
    for idx in 0..=last_window_idx {
        if let Some(upper_ts) = to_time {
            if records[idx].timestamp > upper_ts {
                continue;
            }
        }
        feed_indices.push(idx);
    }

    Ok((window_indices, feed_indices))
}

fn update_indicator_with_record(
    indicator: &mut dyn Indicator,
    kind: DataKind,
    rec: &CsvRecord,
) -> Output {
    match kind {
        DataKind::Ohlcv => {
            if let Some(bar_sample) = &rec.bar {
                indicator.update_bar(bar_sample)
            } else {
                Vec::new()
            }
        }
        DataKind::Trade => {
            if let Some(trade_sample) = &rec.trade {
                indicator.update_trade(trade_sample)
            } else {
                Vec::new()
            }
        }
        DataKind::Quote => {
            if let Some(quote_sample) = &rec.quote {
                indicator.update_quote(quote_sample)
            } else {
                Vec::new()
            }
        }
        DataKind::Scalar => {
            if let Some(scalar_sample) = &rec.scalar {
                indicator.update_scalar(scalar_sample)
            } else {
                Vec::new()
            }
        }
    }
}

fn slugify_identifier(raw: &str) -> String {
    let mut out = String::new();
    let mut prev_dash = false;
    for ch in raw.trim().to_ascii_lowercase().chars() {
        if ch.is_ascii_lowercase() || ch.is_ascii_digit() || ch == '_' {
            out.push(ch);
            prev_dash = false;
        } else if ch == '%' {
            if !out.is_empty() && !prev_dash {
                out.push('-');
            }
            out.push_str("pct");
            prev_dash = false;
        } else if !out.is_empty() && !prev_dash {
            out.push('-');
            prev_dash = true;
        }
    }
    out.trim_matches('-').to_string()
}

fn derive_primary_key(cfg: &DataConfig) -> String {
    let trimmed = cfg.key.trim();
    if !trimmed.is_empty() {
        return trimmed.to_string();
    }
    let stem = Path::new(&cfg.file)
        .file_stem()
        .and_then(|os_stem| os_stem.to_str())
        .unwrap_or("");
    let slug = slugify_identifier(stem);
    if slug.is_empty() {
        "price".to_string()
    } else {
        slug
    }
}

fn derive_output_key(
    indicator_key: &str,
    indicator_mnemonic: &str,
    output_mnemonic: &str,
    output_idx: usize,
    output_count: usize,
    override_spec: &OutputOverride,
) -> String {
    let trimmed_ov_key = override_spec.key.trim();
    if !trimmed_ov_key.is_empty() {
        return trimmed_ov_key.to_string();
    }
    let trimmed_ind_key = indicator_key.trim();
    if !trimmed_ind_key.is_empty() {
        if output_count <= 1 {
            return trimmed_ind_key.to_string();
        }
        if let Some(raw_suffix) = output_mnemonic.strip_prefix(indicator_mnemonic) {
            let suffix = slugify_identifier(raw_suffix);
            if !suffix.is_empty() {
                return format!("{}-{}", trimmed_ind_key, suffix);
            }
        }
        return format!("{}-{}", trimmed_ind_key, output_idx);
    }
    let slug = slugify_identifier(output_mnemonic);
    if slug.is_empty() {
        format!("series-{}", output_idx)
    } else {
        slug
    }
}

fn allocate_unique_key(candidate: &str, used: &mut HashSet<String>) -> String {
    if used.insert(candidate.to_string()) {
        return candidate.to_string();
    }
    let mut counter: usize = 2;
    loop {
        let suffixed = format!("{}-{}", candidate, counter);
        if used.insert(suffixed.clone()) {
            return suffixed;
        }
        counter += 1;
    }
}

fn resolve_own_pane_group_key(
    ind_idx: usize,
    out_idx: usize,
    out_shape: Shape,
    role: Option<Role>,
    explicit_group: &str,
    overlay_heatmap_and_lines: bool,
    has_own_oscillator: bool,
    has_own_bounded_oscillator: bool,
) -> String {
    let trimmed_group = explicit_group.trim();
    if !trimmed_group.is_empty() {
        return format!("custom:{}", trimmed_group);
    }

    if overlay_heatmap_and_lines && (out_shape == Shape::Heatmap || out_shape == Shape::Scalar) {
        return format!("ind:{}:heatmap_overlay", ind_idx);
    }

    if out_shape == Shape::Heatmap {
        return format!("ind:{}:heatmap:{}", ind_idx, out_idx);
    }

    let bucket = match role {
        Some(Role::Oscillator) | Some(Role::Histogram) => "oscillator",
        Some(Role::BoundedOscillator) => "bounded_oscillator",
        Some(Role::Signal) | Some(Role::Envelope) => {
            if has_own_bounded_oscillator && !has_own_oscillator {
                "bounded_oscillator"
            } else if has_own_oscillator {
                "oscillator"
            } else if has_own_bounded_oscillator {
                "bounded_oscillator"
            } else {
                "signal_envelope"
            }
        }
        Some(Role::Directional) => "directional",
        Some(Role::Volatility) => "volatility",
        Some(Role::CyclePeriod) => "cycle_period",
        Some(Role::CyclePhase) => "cycle_phase",
        Some(Role::RegimeFlag) => "regime_flag",
        Some(Role::Reversal) => "reversal",
        Some(Role::Correlation) => "correlation",
        Some(Role::VolumeFlow) => "volume_flow",
        Some(Role::FractalDimension) => "fractal_dimension",
        Some(Role::Distribution) | Some(Role::Polyline) | Some(Role::SupportResistance) => {
            "distribution"
        }
        _ => "other",
    };

    format!("ind:{}:{}", ind_idx, bucket)
}

fn resolve_output_specs(
    configs: &[IndicatorConfig],
    indicators: &[Box<dyn Indicator>],
    used_keys: &mut HashSet<String>,
) -> Result<Vec<ResolvedOutputSpec>, String> {
    let mut all_specs: Vec<ResolvedOutputSpec> = Vec::new();

    for (ind_idx, ind) in indicators.iter().enumerate() {
        let cfg = &configs[ind_idx];
        let meta = ind.metadata();
        let desc = descriptor_of(meta.identifier);

        let mut output_count = meta.outputs.len();
        if let Some(desc_ref) = desc {
            if desc_ref.outputs.len() > output_count {
                output_count = desc_ref.outputs.len();
            }
        }

        let max_valid_idx = if output_count > 0 {
            output_count - 1
        } else {
            0
        };
        for (raw_key, _) in &cfg.outputs {
            let parsed_idx = raw_key.parse::<usize>().map_err(|_| {
                format!(
                    "indicator[{}] ({}): invalid output index \"{}\" (valid 0..{})",
                    ind_idx, cfg.identifier, raw_key, max_valid_idx
                )
            })?;
            if parsed_idx.to_string() != *raw_key || parsed_idx >= output_count {
                return Err(format!(
                    "indicator[{}] ({}): invalid output index \"{}\" (valid 0..{})",
                    ind_idx, cfg.identifier, raw_key, max_valid_idx
                ));
            }
        }

        let mut prelim: Vec<PreliminaryOutput> = Vec::new();
        let mut own_heatmap_count: usize = 0;
        let mut own_scalar_count: usize = 0;
        let mut has_own_oscillator = false;
        let mut has_own_bounded_oscillator = false;

        for out_idx in 0..output_count {
            let mut out_shape = Shape::Scalar;
            let mut out_role: Option<Role> = None;
            let mut out_pane = Pane::Own;
            let mut mnemonic = format!("{}[{}]", meta.mnemonic, out_idx);
            let mut description = meta.description.clone();

            if out_idx < meta.outputs.len() {
                let out_meta = &meta.outputs[out_idx];
                if !out_meta.mnemonic.is_empty() {
                    mnemonic = out_meta.mnemonic.clone();
                }
                if !out_meta.description.is_empty() {
                    description = out_meta.description.clone();
                }
                out_shape = out_meta.shape;
            }

            if let Some(desc_ref) = desc {
                if out_idx < desc_ref.outputs.len() {
                    let out_desc = &desc_ref.outputs[out_idx];
                    out_shape = out_desc.shape;
                    out_role = Some(out_desc.role);
                    out_pane = out_desc.pane;
                }
            }

            let found_ov = cfg.find_override(out_idx);
            let has_ov = found_ov.is_some();
            let ov = found_ov.cloned().unwrap_or_default();
            if ov.enabled == Some(false) {
                continue;
            }

            let pane_choice = if has_ov && !ov.pane.is_empty() {
                ov.pane.as_str()
            } else {
                cfg.pane.as_str()
            };
            let dest = parse_pane_destination(pane_choice, out_pane).map_err(|err| {
                format!(
                    "indicator[{}] ({}) output {}: {}",
                    ind_idx, cfg.identifier, out_idx, err
                )
            })?;

            if has_ov
                && !ov.render_as.is_empty()
                && ov.render_as != "line"
                && ov.render_as != "lineArea"
            {
                return Err(format!(
                    "indicator[{}] ({}) output {}: invalid renderAs \"{}\" (expected line or lineArea)",
                    ind_idx, cfg.identifier, out_idx, ov.render_as
                ));
            }

            if dest == PaneDestination::Own && (!has_ov || ov.group.is_empty()) {
                if out_shape == Shape::Heatmap {
                    own_heatmap_count += 1;
                }
                if out_shape == Shape::Scalar {
                    own_scalar_count += 1;
                }
                if out_role == Some(Role::Oscillator) {
                    has_own_oscillator = true;
                }
                if out_role == Some(Role::BoundedOscillator) {
                    has_own_bounded_oscillator = true;
                }
            }

            prelim.push(PreliminaryOutput {
                output_idx: out_idx,
                mnemonic,
                description,
                out_shape,
                role: out_role,
                dest,
                override_spec: ov,
                has_override: has_ov,
            });
        }

        let overlay_heatmap_and_lines = own_heatmap_count == 1 && own_scalar_count > 0;

        for item in prelim {
            let display_mnemonic =
                if item.has_override && !item.override_spec.mnemonic.trim().is_empty() {
                    item.override_spec.mnemonic.trim().to_string()
                } else {
                    item.mnemonic.clone()
                };

            let base_key = derive_output_key(
                &cfg.key,
                &meta.mnemonic,
                &item.mnemonic,
                item.output_idx,
                output_count,
                &item.override_spec,
            );
            let series_key = allocate_unique_key(&base_key, used_keys);

            let group_key = if item.dest == PaneDestination::Own {
                resolve_own_pane_group_key(
                    ind_idx,
                    item.output_idx,
                    item.out_shape,
                    item.role,
                    &item.override_spec.group,
                    overlay_heatmap_and_lines,
                    has_own_oscillator,
                    has_own_bounded_oscillator,
                )
            } else {
                String::new()
            };

            all_specs.push(ResolvedOutputSpec {
                indicator_idx: ind_idx,
                output_idx: item.output_idx,
                series_key,
                mnemonic: display_mnemonic,
                description: item.description,
                output_shape: item.out_shape,
                role: item.role,
                target_pane: item.dest,
                group_key,
                override_spec: item.override_spec,
            });
        }
    }

    Ok(all_specs)
}

fn json_num(val: f64) -> StrictJson {
    if !val.is_finite() {
        return StrictJson::Null;
    }
    let clean = if val == 0.0 { 0.0 } else { val };
    if clean.fract() == 0.0 && (-9_007_199_254_740_991.0..=9_007_199_254_740_991.0).contains(&clean)
    {
        StrictJson::Int(clean as i64)
    } else {
        StrictJson::Float(clean)
    }
}

fn build_series_entry(
    series_type: &str,
    mnemonic: &str,
    description: &str,
    data: Vec<StrictJson>,
    annotation_type: &str,
) -> StrictJson {
    let mut entries: Vec<(String, StrictJson)> = Vec::with_capacity(5);
    entries.push(("type".to_string(), StrictJson::Str(series_type.to_string())));
    if !mnemonic.is_empty() {
        entries.push((
            "mnemonic".to_string(),
            StrictJson::Str(mnemonic.to_string()),
        ));
    }
    if !description.is_empty() {
        entries.push((
            "description".to_string(),
            StrictJson::Str(description.to_string()),
        ));
    }
    if !annotation_type.is_empty() {
        entries.push((
            "annotationType".to_string(),
            StrictJson::Str(annotation_type.to_string()),
        ));
    }
    entries.push(("data".to_string(), StrictJson::Array(data)));
    StrictJson::Object(entries)
}

fn build_primary_series_data(
    kind: DataKind,
    records: &[CsvRecord],
    window_indices: &[usize],
    window_times: &[String],
) -> Vec<StrictJson> {
    let mut points: Vec<StrictJson> = Vec::with_capacity(window_indices.len());
    match kind {
        DataKind::Ohlcv => {
            for (pos, &rec_idx) in window_indices.iter().enumerate() {
                let rec = &records[rec_idx];
                if let Some(bar_val) = &rec.bar {
                    let mut fields = Vec::with_capacity(6);
                    fields.push((
                        "time".to_string(),
                        StrictJson::Str(window_times[pos].clone()),
                    ));
                    fields.push(("open".to_string(), json_num(bar_val.open)));
                    fields.push(("high".to_string(), json_num(bar_val.high)));
                    fields.push(("low".to_string(), json_num(bar_val.low)));
                    fields.push(("close".to_string(), json_num(bar_val.close)));
                    if rec.has_bar_volume {
                        fields.push(("volume".to_string(), json_num(bar_val.volume)));
                    }
                    points.push(StrictJson::Object(fields));
                }
            }
        }
        DataKind::Trade => {
            for (pos, &rec_idx) in window_indices.iter().enumerate() {
                let rec = &records[rec_idx];
                if let Some(trade_val) = &rec.trade {
                    let mut fields = Vec::with_capacity(3);
                    fields.push((
                        "time".to_string(),
                        StrictJson::Str(window_times[pos].clone()),
                    ));
                    fields.push(("price".to_string(), json_num(trade_val.price)));
                    if rec.has_trade_volume {
                        fields.push(("volume".to_string(), json_num(trade_val.volume)));
                    }
                    points.push(StrictJson::Object(fields));
                }
            }
        }
        DataKind::Quote => {
            for (pos, &rec_idx) in window_indices.iter().enumerate() {
                let rec = &records[rec_idx];
                if let Some(quote_val) = &rec.quote {
                    let mut fields = Vec::with_capacity(5);
                    fields.push((
                        "time".to_string(),
                        StrictJson::Str(window_times[pos].clone()),
                    ));
                    fields.push(("askPrice".to_string(), json_num(quote_val.ask_price)));
                    fields.push(("bidPrice".to_string(), json_num(quote_val.bid_price)));
                    if rec.has_quote_sizes {
                        fields.push(("askSize".to_string(), json_num(quote_val.ask_size)));
                        fields.push(("bidSize".to_string(), json_num(quote_val.bid_size)));
                    }
                    points.push(StrictJson::Object(fields));
                }
            }
        }
        DataKind::Scalar => {
            for (pos, &rec_idx) in window_indices.iter().enumerate() {
                let rec = &records[rec_idx];
                if let Some(scalar_val) = &rec.scalar {
                    points.push(StrictJson::Object(vec![
                        (
                            "time".to_string(),
                            StrictJson::Str(window_times[pos].clone()),
                        ),
                        ("value".to_string(), json_num(scalar_val.value)),
                    ]));
                }
            }
        }
    }
    points
}

fn build_indicator_series_entry(
    spec: &ResolvedOutputSpec,
    emitted_outputs: &[Vec<Output>],
    window_times: &[String],
) -> StrictJson {
    let win_len = window_times.len();
    match spec.output_shape {
        Shape::Band => {
            let mut band_points = Vec::with_capacity(win_len);
            for (pos, time_str) in window_times.iter().enumerate() {
                let row_out = &emitted_outputs[pos][spec.indicator_idx];
                let mut upper_val = StrictJson::Null;
                let mut lower_val = StrictJson::Null;
                if spec.output_idx < row_out.len() {
                    if let Some(band_val) = row_out[spec.output_idx].downcast_ref::<Band>() {
                        if !band_val.is_empty() {
                            upper_val = json_num(band_val.upper);
                            lower_val = json_num(band_val.lower);
                        }
                    }
                }
                band_points.push(StrictJson::Object(vec![
                    ("time".to_string(), StrictJson::Str(time_str.clone())),
                    ("upper".to_string(), upper_val),
                    ("lower".to_string(), lower_val),
                ]));
            }
            build_series_entry("band", &spec.mnemonic, &spec.description, band_points, "")
        }
        Shape::Heatmap => {
            let mut heatmap_points = Vec::with_capacity(win_len);
            let mut fallback_first = 0.0;
            let mut fallback_last = 0.0;
            let mut fallback_res = 0.0;
            let mut has_fallback = false;

            for row_by_ind in emitted_outputs.iter().take(win_len) {
                let row_out = &row_by_ind[spec.indicator_idx];
                if spec.output_idx < row_out.len() {
                    if let Some(hm_val) = row_out[spec.output_idx].downcast_ref::<Heatmap>() {
                        if hm_val.parameter_first.is_finite() && hm_val.parameter_last.is_finite() {
                            fallback_first = hm_val.parameter_first;
                            fallback_last = hm_val.parameter_last;
                            if hm_val.parameter_resolution.is_finite()
                                && hm_val.parameter_resolution > 0.0
                            {
                                fallback_res = hm_val.parameter_resolution;
                            }
                            has_fallback = true;
                            break;
                        }
                    }
                }
            }

            for (pos, time_str) in window_times.iter().enumerate() {
                let row_out = &emitted_outputs[pos][spec.indicator_idx];
                let mut param_first = fallback_first;
                let mut param_last = fallback_last;
                let mut param_res = fallback_res;
                let mut min_val = StrictJson::Null;
                let mut max_val = StrictJson::Null;
                let mut values_list: Vec<StrictJson> = Vec::new();

                if spec.output_idx < row_out.len() {
                    if let Some(hm_val) = row_out[spec.output_idx].downcast_ref::<Heatmap>() {
                        if hm_val.parameter_first.is_finite() {
                            param_first = hm_val.parameter_first;
                        } else if !has_fallback {
                            param_first = 0.0;
                        }
                        if hm_val.parameter_last.is_finite() {
                            param_last = hm_val.parameter_last;
                        } else if !has_fallback {
                            param_last = 0.0;
                        }
                        if hm_val.parameter_resolution.is_finite()
                            && hm_val.parameter_resolution > 0.0
                        {
                            param_res = hm_val.parameter_resolution;
                        }
                        if !hm_val.is_empty() {
                            min_val = json_num(hm_val.value_min);
                            max_val = json_num(hm_val.value_max);
                            values_list =
                                hm_val.values.iter().map(|&raw_v| json_num(raw_v)).collect();
                        }
                    }
                }

                let mut hm_fields = Vec::with_capacity(7);
                hm_fields.push(("time".to_string(), StrictJson::Str(time_str.clone())));
                hm_fields.push(("parameterFirst".to_string(), json_num(param_first)));
                hm_fields.push(("parameterLast".to_string(), json_num(param_last)));
                if param_res != 0.0 {
                    hm_fields.push(("parameterResolution".to_string(), json_num(param_res)));
                }
                hm_fields.push(("valueMin".to_string(), min_val));
                hm_fields.push(("valueMax".to_string(), max_val));
                hm_fields.push(("values".to_string(), StrictJson::Array(values_list)));
                heatmap_points.push(StrictJson::Object(hm_fields));
            }

            build_series_entry(
                "heatmap",
                &spec.mnemonic,
                &spec.description,
                heatmap_points,
                "",
            )
        }
        Shape::Levels => {
            let mut level_points: Vec<StrictJson> = Vec::new();
            for pos in (0..win_len).rev() {
                let row_out = &emitted_outputs[pos][spec.indicator_idx];
                if spec.output_idx >= row_out.len() {
                    continue;
                }
                if let Some(levels_val) = row_out[spec.output_idx].downcast_ref::<Levels>() {
                    if levels_val.is_empty() {
                        continue;
                    }
                    for lv in &levels_val.levels {
                        if lv.value.is_finite() {
                            level_points.push(StrictJson::Object(vec![(
                                "value".to_string(),
                                json_num(lv.value),
                            )]));
                        }
                    }
                    break;
                }
            }
            build_series_entry(
                "annotation",
                &spec.mnemonic,
                &spec.description,
                level_points,
                "hline-multi",
            )
        }
        Shape::Polyline => {
            let mut segments: Vec<StrictJson> = Vec::new();
            for pos in (0..win_len).rev() {
                let row_out = &emitted_outputs[pos][spec.indicator_idx];
                if spec.output_idx >= row_out.len() {
                    continue;
                }
                if let Some(poly_val) = row_out[spec.output_idx].downcast_ref::<Polyline>() {
                    if poly_val.points.len() < 2 {
                        continue;
                    }
                    for pt_idx in 0..(poly_val.points.len() - 1) {
                        let pt1 = poly_val.points[pt_idx];
                        let pt2 = poly_val.points[pt_idx + 1];
                        let win_idx1 = (pos as isize) - (pt1.offset as isize);
                        let win_idx2 = (pos as isize) - (pt2.offset as isize);
                        if win_idx1 < 0
                            || (win_idx1 as usize) >= win_len
                            || win_idx2 < 0
                            || (win_idx2 as usize) >= win_len
                        {
                            continue;
                        }
                        if !pt1.value.is_finite() || !pt2.value.is_finite() {
                            continue;
                        }
                        segments.push(StrictJson::Object(vec![
                            (
                                "time1".to_string(),
                                StrictJson::Str(window_times[win_idx1 as usize].clone()),
                            ),
                            ("value1".to_string(), json_num(pt1.value)),
                            (
                                "time2".to_string(),
                                StrictJson::Str(window_times[win_idx2 as usize].clone()),
                            ),
                            ("value2".to_string(), json_num(pt2.value)),
                        ]));
                    }
                    break;
                }
            }
            build_series_entry(
                "annotation",
                &spec.mnemonic,
                &spec.description,
                segments,
                "line",
            )
        }
        Shape::Scalar => {
            let mut scalar_points = Vec::with_capacity(win_len);
            for (pos, time_str) in window_times.iter().enumerate() {
                let row_out = &emitted_outputs[pos][spec.indicator_idx];
                let mut val_json = StrictJson::Null;
                if spec.output_idx < row_out.len() {
                    if let Some(scalar_val) = row_out[spec.output_idx].downcast_ref::<Scalar>() {
                        val_json = json_num(scalar_val.value);
                    }
                }
                scalar_points.push(StrictJson::Object(vec![
                    ("time".to_string(), StrictJson::Str(time_str.clone())),
                    ("value".to_string(), val_json),
                ]));
            }
            build_series_entry(
                "scalar",
                &spec.mnemonic,
                &spec.description,
                scalar_points,
                "",
            )
        }
    }
}

struct PaneState {
    series: Vec<String>,
    height: StrictJson,
    value_format: String,
    value_margin_factor: f64,
    heatmap: Option<StrictJson>,
    bands: Vec<StrictJson>,
    line_areas: Vec<StrictJson>,
    horizontals: Vec<StrictJson>,
    lines: Vec<StrictJson>,
    annotations: Vec<StrictJson>,
}

impl PaneState {
    fn new(height: StrictJson, series: Vec<String>) -> Self {
        Self {
            series,
            height,
            value_format: ",.2f".to_string(),
            value_margin_factor: 0.05,
            heatmap: None,
            bands: Vec::new(),
            line_areas: Vec::new(),
            horizontals: Vec::new(),
            lines: Vec::new(),
            annotations: Vec::new(),
        }
    }

    fn into_json(self) -> StrictJson {
        let mut entries: Vec<(String, StrictJson)> = Vec::new();
        if !self.series.is_empty() {
            entries.push((
                "series".to_string(),
                StrictJson::Array(self.series.into_iter().map(StrictJson::Str).collect()),
            ));
        }
        if self.height != StrictJson::Null {
            entries.push(("height".to_string(), self.height));
        }
        if !self.value_format.is_empty() {
            entries.push((
                "valueFormat".to_string(),
                StrictJson::Str(self.value_format),
            ));
        }
        entries.push((
            "valueMarginPercentageFactor".to_string(),
            json_num(self.value_margin_factor),
        ));
        if let Some(hm_json) = self.heatmap {
            entries.push(("heatmap".to_string(), hm_json));
        }
        if !self.bands.is_empty() {
            entries.push(("bands".to_string(), StrictJson::Array(self.bands)));
        }
        if !self.line_areas.is_empty() {
            entries.push(("lineAreas".to_string(), StrictJson::Array(self.line_areas)));
        }
        if !self.horizontals.is_empty() {
            entries.push((
                "horizontals".to_string(),
                StrictJson::Array(self.horizontals),
            ));
        }
        if !self.lines.is_empty() {
            entries.push(("lines".to_string(), StrictJson::Array(self.lines)));
        }
        if !self.annotations.is_empty() {
            entries.push((
                "annotations".to_string(),
                StrictJson::Array(self.annotations),
            ));
        }
        StrictJson::Object(entries)
    }
}

fn normalize_dimension_json(val: StrictJson) -> StrictJson {
    match val {
        StrictJson::Float(num) => json_num(num),
        other => other,
    }
}

fn serialize_horizontal(spec: &HorizontalSpec) -> StrictJson {
    let mut fields: Vec<(String, StrictJson)> = Vec::with_capacity(4);
    fields.push(("value".to_string(), json_num(spec.value)));
    if !spec.color.is_empty() {
        fields.push(("color".to_string(), StrictJson::Str(spec.color.clone())));
    }
    if spec.width != 0.0 {
        fields.push(("width".to_string(), json_num(spec.width)));
    }
    if !spec.dash.is_empty() {
        fields.push(("dash".to_string(), StrictJson::Str(spec.dash.clone())));
    }
    StrictJson::Object(fields)
}

struct PaletteCounters {
    line_idx: usize,
    band_idx: usize,
    area_idx: usize,
}

impl PaletteCounters {
    fn next_line_color(&mut self, custom: &str) -> String {
        let trimmed = custom.trim();
        if !trimmed.is_empty() {
            return trimmed.to_string();
        }
        let chosen = DEFAULT_LINE_PALETTE[self.line_idx % DEFAULT_LINE_PALETTE.len()];
        self.line_idx += 1;
        chosen.to_string()
    }

    fn next_band_color(&mut self, custom: &str) -> String {
        let trimmed = custom.trim();
        if !trimmed.is_empty() {
            return trimmed.to_string();
        }
        let chosen = DEFAULT_BAND_PALETTE[self.band_idx % DEFAULT_BAND_PALETTE.len()];
        self.band_idx += 1;
        chosen.to_string()
    }

    fn next_area_color(&mut self, custom: &str) -> String {
        let trimmed = custom.trim();
        if !trimmed.is_empty() {
            return trimmed.to_string();
        }
        let chosen = DEFAULT_AREA_PALETTE[self.area_idx % DEFAULT_AREA_PALETTE.len()];
        self.area_idx += 1;
        chosen.to_string()
    }
}

fn append_spec_to_pane(
    pane_state: &mut PaneState,
    spec: &ResolvedOutputSpec,
    default_interp: &str,
    hm_height: &StrictJson,
    palettes: &mut PaletteCounters,
) {
    let custom_interp = spec.override_spec.interpolation.trim();
    let interp = if custom_interp.is_empty() {
        default_interp
    } else {
        custom_interp
    };
    let line_width = match spec.override_spec.width {
        Some(width_val) if width_val > 0.0 => width_val,
        _ => 1.5,
    };

    match spec.output_shape {
        Shape::Heatmap => {
            let gradient_val = spec
                .override_spec
                .gradient
                .clone()
                .unwrap_or_else(|| StrictJson::Str("viridis".to_string()));
            let invert = spec.override_spec.invert_gradient.unwrap_or(false);
            let mut hm_fields: Vec<(String, StrictJson)> = Vec::with_capacity(3);
            hm_fields.push((
                "series".to_string(),
                StrictJson::Str(spec.series_key.clone()),
            ));
            let skip_grad = matches!(&gradient_val, StrictJson::Str(text) if text.is_empty());
            if !skip_grad {
                hm_fields.push(("gradient".to_string(), gradient_val));
            }
            hm_fields.push(("invertGradient".to_string(), StrictJson::Bool(invert)));
            pane_state.heatmap = Some(StrictJson::Object(hm_fields));
            pane_state.height = hm_height.clone();
            pane_state.value_format = ",.0f".to_string();
        }
        Shape::Band => {
            let mut band_fields: Vec<(String, StrictJson)> = Vec::with_capacity(3);
            band_fields.push((
                "series".to_string(),
                StrictJson::Str(spec.series_key.clone()),
            ));
            band_fields.push((
                "color".to_string(),
                StrictJson::Str(palettes.next_band_color(&spec.override_spec.color)),
            ));
            if !interp.is_empty() {
                band_fields.push((
                    "interpolation".to_string(),
                    StrictJson::Str(interp.to_string()),
                ));
            }
            pane_state.bands.push(StrictJson::Object(band_fields));
        }
        Shape::Levels | Shape::Polyline => {
            let ann_type = if spec.output_shape == Shape::Levels {
                "hline-multi"
            } else {
                "line"
            };
            let mut ann_fields: Vec<(String, StrictJson)> = Vec::with_capacity(5);
            ann_fields.push(("type".to_string(), StrictJson::Str(ann_type.to_string())));
            ann_fields.push((
                "series".to_string(),
                StrictJson::Str(spec.series_key.clone()),
            ));
            let chosen_color = palettes.next_line_color(&spec.override_spec.color);
            if !chosen_color.is_empty() {
                ann_fields.push(("color".to_string(), StrictJson::Str(chosen_color)));
            }
            if line_width != 0.0 {
                ann_fields.push(("width".to_string(), json_num(line_width)));
            }
            if !spec.override_spec.dash.is_empty() {
                ann_fields.push((
                    "dash".to_string(),
                    StrictJson::Str(spec.override_spec.dash.clone()),
                ));
            }
            pane_state.annotations.push(StrictJson::Object(ann_fields));
        }
        Shape::Scalar => {
            let render_as_area = spec.override_spec.render_as == "lineArea"
                || (spec.override_spec.render_as.is_empty() && spec.role == Some(Role::Histogram));
            if render_as_area {
                let baseline = spec.override_spec.baseline.unwrap_or(0.0);
                let mut area_fields: Vec<(String, StrictJson)> = Vec::with_capacity(4);
                area_fields.push((
                    "series".to_string(),
                    StrictJson::Str(spec.series_key.clone()),
                ));
                area_fields.push(("value".to_string(), json_num(baseline)));
                area_fields.push((
                    "color".to_string(),
                    StrictJson::Str(palettes.next_area_color(&spec.override_spec.color)),
                ));
                if !interp.is_empty() {
                    area_fields.push((
                        "interpolation".to_string(),
                        StrictJson::Str(interp.to_string()),
                    ));
                }
                pane_state.line_areas.push(StrictJson::Object(area_fields));
            } else {
                let mut line_fields: Vec<(String, StrictJson)> = Vec::with_capacity(5);
                line_fields.push((
                    "series".to_string(),
                    StrictJson::Str(spec.series_key.clone()),
                ));
                let chosen_color = palettes.next_line_color(&spec.override_spec.color);
                if !chosen_color.is_empty() {
                    line_fields.push(("color".to_string(), StrictJson::Str(chosen_color)));
                }
                if line_width != 0.0 {
                    line_fields.push(("width".to_string(), json_num(line_width)));
                }
                if !spec.override_spec.dash.is_empty() {
                    line_fields.push((
                        "dash".to_string(),
                        StrictJson::Str(spec.override_spec.dash.clone()),
                    ));
                }
                if !interp.is_empty() {
                    line_fields.push((
                        "interpolation".to_string(),
                        StrictJson::Str(interp.to_string()),
                    ));
                }
                pane_state.lines.push(StrictJson::Object(line_fields));
            }
        }
    }

    for horiz in &spec.override_spec.horizontals {
        pane_state.horizontals.push(serialize_horizontal(horiz));
    }
}

fn build_study_layout(
    cfg: &StudyConfig,
    primary_key: &str,
    specs: &[ResolvedOutputSpec],
) -> StrictJson {
    let opts = &cfg.layout;
    let trimmed_interp = opts.interpolation.trim();
    let default_interp = if trimmed_interp.is_empty() {
        "linear"
    } else {
        trimmed_interp
    };

    let price_height = opts
        .price_pane_height
        .clone()
        .map(normalize_dimension_json)
        .unwrap_or(StrictJson::Int(300));
    let ind_height = opts
        .indicator_pane_height
        .clone()
        .map(normalize_dimension_json)
        .unwrap_or(StrictJson::Int(80));
    let hm_height = opts
        .heatmap_pane_height
        .clone()
        .map(normalize_dimension_json)
        .unwrap_or(StrictJson::Int(120));

    let mut price_pane = PaneState::new(price_height, vec![primary_key.to_string()]);
    let mut indicator_panes: Vec<PaneState> = Vec::new();
    let mut pane_index_by_group: HashMap<String, usize> = HashMap::new();
    let mut first_own_pane_by_indicator: HashMap<usize, usize> = HashMap::new();
    let mut palettes = PaletteCounters {
        line_idx: 0,
        band_idx: 0,
        area_idx: 0,
    };

    for spec in specs {
        match spec.target_pane {
            PaneDestination::None => continue,
            PaneDestination::Price => {
                append_spec_to_pane(
                    &mut price_pane,
                    spec,
                    default_interp,
                    &hm_height,
                    &mut palettes,
                );
            }
            PaneDestination::Own => {
                let pane_idx = if let Some(&existing_idx) = pane_index_by_group.get(&spec.group_key)
                {
                    existing_idx
                } else {
                    let new_idx = indicator_panes.len();
                    pane_index_by_group.insert(spec.group_key.clone(), new_idx);
                    indicator_panes.push(PaneState::new(ind_height.clone(), Vec::new()));
                    new_idx
                };

                if !first_own_pane_by_indicator.contains_key(&spec.indicator_idx)
                    && spec.output_shape != Shape::Heatmap
                {
                    first_own_pane_by_indicator.insert(spec.indicator_idx, pane_idx);
                }
                append_spec_to_pane(
                    &mut indicator_panes[pane_idx],
                    spec,
                    default_interp,
                    &hm_height,
                    &mut palettes,
                );
                first_own_pane_by_indicator
                    .entry(spec.indicator_idx)
                    .or_insert(pane_idx);
            }
        }
    }

    for (ind_idx, ind_cfg) in cfg.indicators.iter().enumerate() {
        if ind_cfg.horizontals.is_empty() {
            continue;
        }
        let serialized: Vec<StrictJson> = ind_cfg
            .horizontals
            .iter()
            .map(serialize_horizontal)
            .collect();
        if let Some(&target_idx) = first_own_pane_by_indicator.get(&ind_idx) {
            indicator_panes[target_idx].horizontals.extend(serialized);
        } else if ind_cfg.pane.trim().eq_ignore_ascii_case("price") {
            price_pane.horizontals.extend(serialized);
        }
    }

    let width = opts
        .width
        .clone()
        .map(normalize_dimension_json)
        .unwrap_or_else(|| StrictJson::Str("100%".to_string()));
    let width_min = if opts.width_min.is_none() && opts.width_max.is_none() {
        Some(600)
    } else {
        opts.width_min
    };

    let axis_left = opts.axis_left.unwrap_or(true);
    let axis_right = opts.axis_right.unwrap_or(false);
    let crosshair = opts.crosshair.unwrap_or(true);
    let volume_in_price = opts.volume_in_price_pane.unwrap_or(true);
    let show_nav = opts.nav.unwrap_or(true);
    let time_ann_fmt = if opts.time_annotation_format.trim().is_empty() {
        "%Y-%m-%d"
    } else {
        opts.time_annotation_format.trim()
    };
    let time_ticks_fmt = if opts.time_ticks_format.trim().is_empty() {
        "%Y-%m-%d"
    } else {
        opts.time_ticks_format.trim()
    };

    let mut layout_entries: Vec<(String, StrictJson)> = Vec::with_capacity(16);
    if !cfg.description.is_empty() {
        layout_entries.push((
            "description".to_string(),
            StrictJson::Str(cfg.description.clone()),
        ));
    }
    layout_entries.push(("width".to_string(), width));
    if let Some(min_px) = width_min {
        layout_entries.push(("widthMin".to_string(), StrictJson::Int(min_px)));
    }
    if let Some(max_px) = opts.width_max {
        layout_entries.push(("widthMax".to_string(), StrictJson::Int(max_px)));
    }
    layout_entries.push((
        "margin".to_string(),
        StrictJson::Object(vec![
            ("left".to_string(), StrictJson::Int(0)),
            ("top".to_string(), StrictJson::Int(5)),
            ("right".to_string(), StrictJson::Int(0)),
            ("bottom".to_string(), StrictJson::Int(5)),
        ]),
    ));
    layout_entries.push(("axisLeft".to_string(), StrictJson::Bool(axis_left)));
    layout_entries.push(("axisRight".to_string(), StrictJson::Bool(axis_right)));
    layout_entries.push(("crosshair".to_string(), StrictJson::Bool(crosshair)));
    layout_entries.push((
        "volumeInPricePane".to_string(),
        StrictJson::Bool(volume_in_price),
    ));
    if !opts.linear_view.is_empty() {
        layout_entries.push((
            "linearView".to_string(),
            StrictJson::Str(opts.linear_view.clone()),
        ));
    }
    layout_entries.push((
        "timeAnnotationFormat".to_string(),
        StrictJson::Str(time_ann_fmt.to_string()),
    ));
    layout_entries.push((
        "timeTicksFormat".to_string(),
        StrictJson::Str(time_ticks_fmt.to_string()),
    ));
    if let Some(ticks_val) = opts.time_ticks {
        layout_entries.push(("timeTicks".to_string(), StrictJson::Int(ticks_val)));
    }
    if !show_nav {
        layout_entries.push(("nav".to_string(), StrictJson::Bool(false)));
    }
    layout_entries.push(("pricePane".to_string(), price_pane.into_json()));
    layout_entries.push((
        "indicatorPanes".to_string(),
        StrictJson::Array(
            indicator_panes
                .into_iter()
                .map(PaneState::into_json)
                .collect(),
        ),
    ));
    if show_nav {
        layout_entries.push((
            "navigationPane".to_string(),
            StrictJson::Object(vec![
                ("height".to_string(), StrictJson::Int(30)),
                ("hasLine".to_string(), StrictJson::Bool(false)),
                ("hasArea".to_string(), StrictJson::Bool(true)),
                ("hasTimeAxis".to_string(), StrictJson::Bool(true)),
            ]),
        ));
    }

    StrictJson::Object(layout_entries)
}

pub fn build_study(
    cfg: &StudyConfig,
    records: &[CsvRecord],
) -> Result<(StrictJson, StrictJson), String> {
    let kind = parse_data_kind(&cfg.data.data_type)?;
    let zone = DataTimeZone::load(&cfg.data.data_time_zone)?;
    let resolved = resolve_records(records, &zone)?;
    let records = resolved.as_slice();
    let (window_indices, feed_indices) = select_window_indices(records, &cfg.data, &zone)?;

    let mut indicators: Vec<Box<dyn Indicator>> = Vec::with_capacity(cfg.indicators.len());
    for (ind_idx, entry) in cfg.indicators.iter().enumerate() {
        let ident = Identifier::from_str(&entry.identifier).ok_or_else(|| {
            format!(
                "indicator[{}] ({}): unknown indicator identifier \"{}\"",
                ind_idx, entry.identifier, entry.identifier
            )
        })?;
        let ind = create_indicator(ident, &entry.params_json)
            .map_err(|err| format!("indicator[{}] ({}): {}", ind_idx, entry.identifier, err))?;
        indicators.push(ind);
    }

    let mut used_keys: HashSet<String> = HashSet::new();
    let primary_key = allocate_unique_key(&derive_primary_key(&cfg.data), &mut used_keys);
    let trimmed_mnemonic = cfg.data.mnemonic.trim();
    let primary_mnemonic = if trimmed_mnemonic.is_empty() {
        primary_key.as_str()
    } else {
        trimmed_mnemonic
    };

    let specs = resolve_output_specs(&cfg.indicators, &indicators, &mut used_keys)?;

    let mut emit_position_by_record: HashMap<usize, usize> =
        HashMap::with_capacity(window_indices.len());
    for (win_pos, &rec_idx) in window_indices.iter().enumerate() {
        emit_position_by_record.insert(rec_idx, win_pos);
    }

    let ind_count = indicators.len();
    let mut emitted_outputs: Vec<Vec<Output>> = (0..window_indices.len())
        .map(|_| (0..ind_count).map(|_| Vec::new()).collect())
        .collect();

    for &rec_idx in &feed_indices {
        let rec = &records[rec_idx];
        let win_pos = emit_position_by_record.get(&rec_idx).copied();
        for (ind_idx, ind) in indicators.iter_mut().enumerate() {
            let out = update_indicator_with_record(ind.as_mut(), kind, rec);
            if let Some(pos) = win_pos {
                emitted_outputs[pos][ind_idx] = out;
            }
        }
    }

    let window_times: Vec<String> = window_indices
        .iter()
        .map(|&rec_idx| records[rec_idx].time_text.clone())
        .collect();

    let mut series_entries: Vec<(String, StrictJson)> = Vec::with_capacity(specs.len() + 1);
    series_entries.push((
        primary_key.clone(),
        build_series_entry(
            data_kind_series_type(kind),
            primary_mnemonic,
            &cfg.data.description,
            build_primary_series_data(kind, records, &window_indices, &window_times),
            "",
        ),
    ));

    for spec in &specs {
        if spec.target_pane == PaneDestination::None {
            continue;
        }
        series_entries.push((
            spec.series_key.clone(),
            build_indicator_series_entry(spec, &emitted_outputs, &window_times),
        ));
    }

    let mut data_entries: Vec<(String, StrictJson)> = Vec::with_capacity(2);
    if !cfg.description.is_empty() {
        data_entries.push((
            "description".to_string(),
            StrictJson::Str(cfg.description.clone()),
        ));
    }
    data_entries.push(("series".to_string(), StrictJson::Object(series_entries)));

    let data_doc = StrictJson::Object(data_entries);
    let layout_doc = build_study_layout(cfg, &primary_key, &specs);
    Ok((data_doc, layout_doc))
}
