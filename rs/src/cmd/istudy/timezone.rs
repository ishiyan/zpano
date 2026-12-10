//! Data-zone resolution from the selected system TZif database (no packages).
use crate::csv::{civil_from_days, days_from_civil, parse_timezone};
use std::{env, fs, path::Path};

fn invalid() -> String {
    "invalid TZif data or future rule".into()
}

struct Reader<'a> {
    data: &'a [u8],
    pos: usize,
}
impl<'a> Reader<'a> {
    fn take(&mut self, n: usize) -> Result<&'a [u8], String> {
        let end = self.pos.checked_add(n).ok_or_else(invalid)?;
        let value = self.data.get(self.pos..end).ok_or_else(invalid)?;
        self.pos = end;
        Ok(value)
    }
    fn u32(&mut self) -> Result<u32, String> {
        Ok(u32::from_be_bytes(self.take(4)?.try_into().unwrap()))
    }
    fn header(&mut self) -> Result<(u8, [usize; 6]), String> {
        if self.take(4)? != b"TZif" {
            return Err(invalid());
        }
        let version = self.take(16)?[0];
        if ![0, b'2', b'3'].contains(&version) {
            return Err(invalid());
        }
        let mut counts = [0; 6];
        for c in &mut counts {
            *c = self.u32()? as usize;
        }
        Ok((version, counts))
    }
}
fn block_size(c: [usize; 6], w: usize) -> Result<usize, String> {
    let values = [
        c[3].checked_mul(w + 1),
        c[4].checked_mul(6),
        Some(c[5]),
        c[2].checked_mul(w + 4),
        Some(c[0]),
        Some(c[1]),
    ];
    values.into_iter().try_fold(0usize, |total, value| {
        total
            .checked_add(value.ok_or_else(invalid)?)
            .ok_or_else(invalid)
    })
}

#[derive(Clone, Copy)]
struct Rule {
    kind: u8,
    a: i64,
    b: i64,
    c: i64,
    seconds: i64,
}
struct Future {
    standard: i64,
    daylight: i64,
    rules: Option<(Rule, Rule)>,
}
struct Posix<'a> {
    text: &'a [u8],
    pos: usize,
}
impl Posix<'_> {
    fn peek(&self) -> Option<u8> {
        self.text.get(self.pos).copied()
    }
    fn name(&mut self) -> Result<(), String> {
        let start = self.pos;
        if self.peek() == Some(b'<') {
            self.pos += 1;
            let begin = self.pos;
            while self.peek().is_some_and(|c| c != b'>') {
                self.pos += 1;
            }
            if self.pos == begin || self.peek() != Some(b'>') {
                return Err(invalid());
            }
            self.pos += 1;
        } else {
            while self.peek().is_some_and(|c| c.is_ascii_alphabetic()) {
                self.pos += 1;
            }
            if self.pos - start < 3 {
                return Err(invalid());
            }
        }
        Ok(())
    }
    fn number(&mut self, max: i64) -> Result<i64, String> {
        let start = self.pos;
        let mut n = 0;
        while let Some(c) = self.peek().filter(u8::is_ascii_digit) {
            n = n * 10 + i64::from(c - b'0');
            self.pos += 1;
            if n > max {
                return Err(invalid());
            }
        }
        if self.pos == start {
            return Err(invalid());
        }
        Ok(n)
    }
    fn seconds(&mut self) -> Result<i64, String> {
        let sign = if self.peek() == Some(b'-') { -1 } else { 1 };
        if matches!(self.peek(), Some(b'+' | b'-')) {
            self.pos += 1;
        }
        let mut n = self.number(167)? * 3600;
        if self.peek() == Some(b':') {
            self.pos += 1;
            n += self.number(59)? * 60;
            if self.peek() == Some(b':') {
                self.pos += 1;
                n += self.number(59)?;
            }
        }
        Ok(sign * n)
    }
    fn expect(&mut self, c: u8) -> Result<(), String> {
        if self.peek() != Some(c) {
            return Err(invalid());
        }
        self.pos += 1;
        Ok(())
    }
    fn rule(&mut self) -> Result<Rule, String> {
        self.expect(b',')?;
        let mut r = Rule {
            kind: b'N',
            a: 0,
            b: 0,
            c: 0,
            seconds: 7200,
        };
        if self.peek() == Some(b'M') {
            self.pos += 1;
            r.kind = b'M';
            r.a = self.number(12)?;
            self.expect(b'.')?;
            r.b = self.number(5)?;
            self.expect(b'.')?;
            r.c = self.number(6)?;
            if r.a < 1 || r.b < 1 {
                return Err(invalid());
            }
        } else {
            if self.peek() == Some(b'J') {
                self.pos += 1;
                r.kind = b'J';
            }
            r.a = self.number(365)?;
            if r.kind == b'J' && r.a == 0 {
                return Err(invalid());
            }
        }
        if self.peek() == Some(b'/') {
            self.pos += 1;
            r.seconds = self.seconds()?;
        }
        Ok(r)
    }
}
impl Future {
    fn parse(text: &[u8]) -> Result<Option<Self>, String> {
        if text.is_empty() {
            return Ok(None);
        }
        let mut p = Posix { text, pos: 0 };
        p.name()?;
        let standard = -p.seconds()?;
        if p.peek().is_none() {
            return Ok(Some(Self {
                standard,
                daylight: standard,
                rules: None,
            }));
        }
        p.name()?;
        let daylight = if p.peek() == Some(b',') {
            standard + 3600
        } else {
            -p.seconds()?
        };
        let start = p.rule()?;
        let end = p.rule()?;
        if p.peek().is_some() {
            return Err(invalid());
        }
        Ok(Some(Self {
            standard,
            daylight,
            rules: Some((start, end)),
        }))
    }
    fn offset_at(&self, sec: i64) -> i64 {
        let Some((start, end)) = self.rules else {
            return self.standard;
        };
        let (year, _, _) = civil_from_days(sec.div_euclid(86400));
        let a = transition(year, start, self.standard);
        let b = transition(year, end, self.daylight);
        let dst = if a < b {
            sec >= a && sec < b
        } else {
            sec >= a || sec < b
        };
        if dst { self.daylight } else { self.standard }
    }
}
fn transition(year: i32, r: Rule, offset: i64) -> i64 {
    let jan = days_from_civil(year, 1, 1);
    let mut day = r.a;
    if r.kind == b'J' {
        day -= 1;
        if r.a >= 60 && year % 4 == 0 && (year % 100 != 0 || year % 400 == 0) {
            day += 1;
        }
    } else if r.kind == b'M' {
        let month = r.a as u32;
        let first = days_from_civil(year, month, 1);
        let weekday = (first + 4).rem_euclid(7);
        let mut date = 1 + (r.c - weekday).rem_euclid(7) + (r.b - 1) * 7;
        let next = if month == 12 {
            days_from_civil(year + 1, 1, 1)
        } else {
            days_from_civil(year, month + 1, 1)
        };
        if date > next - first {
            date -= 7;
        }
        day = first - jan + date - 1;
    }
    (jan + day) * 86400 + r.seconds - offset
}

struct Tzif {
    times: Vec<i64>,
    indices: Vec<usize>,
    offsets: Vec<i64>,
    initial: usize,
    future: Option<Future>,
}
impl Tzif {
    fn parse(data: &[u8]) -> Result<Self, String> {
        let mut reader = Reader { data, pos: 0 };
        let (version, mut c) = reader.header()?;
        let mut width = 4;
        if version != 0 {
            reader.take(block_size(c, 4)?)?;
            c = reader.header()?.1;
            width = 8;
        }
        if c[4] == 0 || c[4] > 256 || c[5] == 0 {
            return Err(invalid());
        }
        if block_size(c, width)? > data.len() - reader.pos {
            return Err(invalid());
        }
        let mut times = Vec::with_capacity(c[3]);
        for i in 0..c[3] {
            let sec = if width == 8 {
                i64::from_be_bytes(reader.take(8)?.try_into().unwrap())
            } else {
                i64::from(reader.u32()? as i32)
            };
            if i > 0 && sec <= times[i - 1] {
                return Err(invalid());
            }
            times.push(sec);
        }
        let indices: Vec<usize> = reader.take(c[3])?.iter().map(|&i| i as usize).collect();
        if indices.iter().any(|&i| i >= c[4]) {
            return Err(invalid());
        }
        let mut offsets = Vec::with_capacity(c[4]);
        let mut initial = None;
        for i in 0..c[4] {
            offsets.push(i64::from(reader.u32()? as i32));
            let tail = reader.take(2)?;
            if tail[0] > 1 || tail[1] as usize >= c[5] {
                return Err(invalid());
            }
            if tail[0] == 0 && initial.is_none() {
                initial = Some(i);
            }
        }
        reader.take(c[5] + c[2] * (width + 4) + c[0] + c[1])?;
        let footer = &data[reader.pos..];
        let future = if width == 8 {
            if footer.len() < 2 || footer[0] != b'\n' || footer[footer.len() - 1] != b'\n' {
                return Err(invalid());
            }
            Future::parse(&footer[1..footer.len() - 1])?
        } else {
            None
        };
        Ok(Self {
            times,
            indices,
            offsets,
            initial: initial.unwrap_or(0),
            future,
        })
    }
    fn offset_at(&self, sec: i64) -> i64 {
        if let Some(f) = &self.future {
            if self.times.last().is_none_or(|&last| sec >= last) {
                return f.offset_at(sec);
            }
        }
        let pos = self.times.partition_point(|&time| time <= sec);
        self.offsets[if pos == 0 {
            self.initial
        } else {
            self.indices[pos - 1]
        }]
    }
    fn resolve(&self, wall: i64) -> Result<i64, String> {
        let mut offsets = self.offsets.clone();
        if let Some(f) = &self.future {
            offsets.extend([f.standard, f.daylight]);
        }
        offsets.sort_unstable();
        offsets.dedup();
        let candidates: Vec<i64> = offsets
            .into_iter()
            .filter(|&offset| self.offset_at(wall - offset) == offset)
            .collect();
        match candidates.as_slice() {
            [offset] => Ok(*offset),
            [] => Err("nonexistent local time".into()),
            _ => Err("ambiguous local time".into()),
        }
    }
}

pub struct DataTimeZone {
    local: bool,
    fixed: Option<(i64, String)>,
    zone: Option<Tzif>,
}
impl DataTimeZone {
    pub fn load(raw: &str) -> Result<Self, String> {
        let name = raw.trim();
        if name.is_empty() || name.eq_ignore_ascii_case("local") {
            return Ok(Self {
                local: true,
                fixed: None,
                zone: None,
            });
        }
        let fixed = if name.eq_ignore_ascii_case("UTC") || name.eq_ignore_ascii_case("Z") {
            Some((0, "Z".into()))
        } else if name.starts_with(['+', '-']) {
            Some((
                parse_timezone(name.as_bytes())
                    .map_err(|err| format!("data.dataTimeZone \"{name}\": {err}"))?,
                name.into(),
            ))
        } else {
            None
        };
        let zone = if fixed.is_none() {
            if name
                .split('/')
                .any(|p| p.is_empty() || p == "." || p == ".." || p.contains('\\'))
            {
                return Err("invalid data.dataTimeZone".into());
            }
            let root = env::var("TZDIR")
                .ok()
                .filter(|s| !s.is_empty())
                .unwrap_or_else(|| "/usr/share/zoneinfo".into());
            let bytes = fs::read(Path::new(&root).join(name))
                .map_err(|e| format!("data.dataTimeZone \"{name}\": {e}"))?;
            Some(Tzif::parse(&bytes).map_err(|e| format!("data.dataTimeZone \"{name}\": {e}"))?)
        } else {
            None
        };
        Ok(Self {
            local: false,
            fixed,
            zone,
        })
    }
    pub fn resolve(&self, wall: i64, source: &str, filter: bool) -> Result<(i64, String), String> {
        let (offset, mut suffix) = if self.local || (filter && !source.is_empty()) {
            (
                if source.is_empty() {
                    0
                } else {
                    parse_timezone(source.as_bytes())?
                },
                source.to_string(),
            )
        } else if let Some((offset, suffix)) = &self.fixed {
            (*offset, suffix.clone())
        } else {
            (self.zone.as_ref().unwrap().resolve(wall)?, "+".into())
        };
        if !suffix.is_empty() && suffix != "Z" {
            if offset % 60 != 0 || offset.abs() >= 86400 {
                return Err("timezone offset cannot be represented as ±HH:MM".into());
            }
            let sign = if offset < 0 || (offset == 0 && suffix.starts_with('-')) {
                '-'
            } else {
                '+'
            };
            let abs = offset.abs();
            suffix = format!("{sign}{:02}:{:02}", abs / 3600, abs % 3600 / 60);
        }
        Ok((wall - offset, suffix))
    }
}
