use std::collections::HashSet;
use std::fmt::Write as _;
use std::path::{MAIN_SEPARATOR, Path};

const STRIP_SUFFIXES: &[&str] = &[
    "-data.json",
    "-layout.json",
    ".data.json",
    ".layout.json",
    ".json",
];

pub fn resolve_output_paths(output_arg: &str, name: &str) -> (String, String) {
    let mut trimmed = output_arg.trim();
    if trimmed.is_empty() {
        return (format!("{name}-data.json"), format!("{name}-layout.json"));
    }

    let trimmed_path = Path::new(trimmed);
    if trimmed.ends_with('/') || trimmed.ends_with(MAIN_SEPARATOR) || trimmed_path.is_dir() {
        let data_out = trimmed_path.join(format!("{name}-data.json"));
        let layout_out = trimmed_path.join(format!("{name}-layout.json"));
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

pub fn slugify_identifier(raw: &str) -> String {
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

pub fn allocate_unique_key(candidate: &str, used: &mut HashSet<String>) -> String {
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

    #[allow(dead_code)]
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

