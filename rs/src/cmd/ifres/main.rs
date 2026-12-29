#[path = "../chart.rs"]
mod chart;

use chart::StrictJson as Json;
use std::collections::HashSet;
use std::path::Path;
use zpano::entities::scalar::Scalar;
use zpano::indicators::core::descriptor::descriptor_of;
use zpano::indicators::core::frequency_response::{self, Component, FrequencyResponse, Updater};
use zpano::indicators::core::identifier::Identifier;
use zpano::indicators::core::indicator::Indicator;
use zpano::indicators::core::input_requirement::InputRequirement;
use zpano::indicators::core::metadata::Metadata;
use zpano::indicators::core::outputs::shape::Shape;
use zpano::indicators::factory::create_indicator;

use std::env;
use std::fs;
use std::process;

const SIGNAL_LENGTH: usize = 1024;
const MAX_WARMUP: usize = 10000;
const PHASE_DEGREES_UNWRAPPING_LIMIT: f64 = 179.0;

/// Adapts a boxed Indicator to the frequency_response Updater trait.
struct IndicatorUpdater {
    ind: Box<dyn Indicator>,
}

impl Updater for IndicatorUpdater {
    fn metadata(&self) -> Metadata {
        self.ind.metadata()
    }

    fn update(&mut self, sample: f64) -> f64 {
        let s = Scalar::new(0, sample);
        let output = self.ind.update_scalar(&s);
        // Extract the first scalar value from output.
        if let Some(first) = output.first() {
            if let Some(scalar) = first.downcast_ref::<Scalar>() {
                return scalar.value;
            }
        }
        f64::NAN
    }
}

fn detect_warmup(updater: &mut IndicatorUpdater) -> usize {
    for i in 0..MAX_WARMUP {
        if updater.ind.is_primed() {
            return i;
        }
        updater.update(0.0);
    }
    MAX_WARMUP
}

fn print_component(name: &str, c: &Component) {
    print!("  {:<25} min={:10.4}  max={:10.4}", name, c.min, c.max);

    let n = c.data.len();
    if n == 0 {
        println!();
        return;
    }

    let preview = 3;
    if n <= preview * 2 {
        print!("  data={:?}", c.data);
    } else {
        print!(
            "  data=[{:.4} {:.4} {:.4} ... {:.4} {:.4} {:.4}]",
            c.data[0],
            c.data[1],
            c.data[2],
            c.data[n - 3],
            c.data[n - 2],
            c.data[n - 1]
        );
    }

    println!();
}

fn print_frequency_response(fr: &FrequencyResponse, warmup: usize) {
    println!("=== {} (warmup={}) ===", fr.label, warmup);
    println!("  Spectrum length: {}", fr.normalized_frequency.len());

    print_component("PowerPercent", &fr.power_percent);
    print_component("PowerDecibel", &fr.power_decibel);
    print_component("AmplitudePercent", &fr.amplitude_percent);
    print_component("AmplitudeDecibel", &fr.amplitude_decibel);
    print_component("PhaseDegrees", &fr.phase_degrees);
    print_component("PhaseDegreesUnwrapped", &fr.phase_degrees_unwrapped);

    println!();
}

fn component(source: &Component) -> Json {
    Json::Object(vec![
        ("min".into(), Json::Float(source.min)),
        ("max".into(), Json::Float(source.max)),
        (
            "data".into(),
            Json::Array(source.data.iter().copied().map(Json::Float).collect()),
        ),
    ])
}

fn string_field<'a>(object: &'a Json, key: &str) -> Result<&'a str, String> {
    match object.get(key) {
        None => Ok(""),
        Some(Json::Str(value)) => Ok(value),
        _ => Err(format!("{key} must be a string")),
    }
}

fn run(args: &[String]) -> Result<(), String> {
    let summary = args.first().is_some_and(|arg| arg == "--summary");
    let args = &args[usize::from(summary)..];
    if args.is_empty() || args.len() > 2 || (summary && args.len() != 1) {
        return Err(
            "usage: ifres <settings.json> [output-prefix-or-dir] | ifres --summary <settings.json>"
                .into(),
        );
    }
    let config = Json::parse(&fs::read_to_string(&args[0]).map_err(|err| err.to_string())?)?;
    let description = string_field(&config, "description")?;
    let length = match config.get("signalLength") {
        None => SIGNAL_LENGTH,
        Some(Json::Int(size)) if *size >= 4 && (*size as usize).is_power_of_two() => *size as usize,
        _ => return Err("signalLength must be a power of two >= 4".into()),
    };
    let empty = Json::Object(Vec::new());
    let layout = config.get("layout").unwrap_or(&empty);
    if !matches!(layout, Json::Object(_)) {
        return Err("layout must be an object".into());
    }
    let entries = match config.get("indicators").unwrap_or(&config) {
        Json::Array(entries) if !entries.is_empty() => entries,
        _ => return Err("expected a nonempty indicators array".into()),
    };
    let mut used = HashSet::new();
    let mut series = Vec::new();
    let mut frequencies = Vec::new();
    for (index, entry) in entries.iter().enumerate() {
        let name = string_field(entry, "identifier")?;
        let ident = Identifier::from_str(name)
            .ok_or_else(|| format!("indicators[{index}]: unknown identifier '{name}'"))?;
        if !descriptor_of(ident)
            .is_some_and(|descriptor| descriptor.input_requirement == InputRequirement::ScalarInput)
        {
            return Err(format!("{name} requires non-scalar input"));
        }
        let params = entry.get("params").unwrap_or(&empty);
        if !matches!(params, Json::Object(_)) {
            return Err(format!("{name}: params must be an object"));
        }
        let params_json = params.to_compact_json();
        let make = || create_indicator(ident, &params_json).map(|ind| IndicatorUpdater { ind });
        let mut probe = make()?;
        if !probe
            .metadata()
            .outputs
            .first()
            .is_some_and(|output| output.shape == Shape::Scalar)
        {
            return Err(format!("{name} requires a scalar first output"));
        }
        let warmup = detect_warmup(&mut probe);
        let response = frequency_response::calculate(
            length,
            &mut make()?,
            warmup,
            PHASE_DEGREES_UNWRAPPING_LIMIT,
        )?;
        if summary {
            print_frequency_response(&response, warmup);
            continue;
        }
        let mut key = string_field(entry, "key")?.trim().to_owned();
        if key.is_empty() {
            key = chart::slugify_identifier(&response.label);
        }
        if key.is_empty() {
            key = format!("series-{}", index + 1);
        }
        if index == 0 {
            frequencies = response
                .normalized_frequency
                .into_iter()
                .map(Json::Float)
                .collect();
        }
        series.push((
            chart::allocate_unique_key(&key, &mut used),
            Json::Object(vec![
                ("mnemonic".into(), Json::Str(response.label)),
                ("warmup".into(), Json::Int(warmup as i64)),
                ("powerPercent".into(), component(&response.power_percent)),
                ("powerDecibel".into(), component(&response.power_decibel)),
                (
                    "amplitudePercent".into(),
                    component(&response.amplitude_percent),
                ),
                (
                    "amplitudeDecibel".into(),
                    component(&response.amplitude_decibel),
                ),
                ("phaseDegrees".into(), component(&response.phase_degrees)),
                (
                    "phaseDegreesUnwrapped".into(),
                    component(&response.phase_degrees_unwrapped),
                ),
            ]),
        ));
    }
    if summary {
        return Ok(());
    }
    let data = Json::Object(vec![
        ("description".into(), Json::Str(description.into())),
        ("signalLength".into(), Json::Int(length as i64)),
        ("frequencies".into(), Json::Array(frequencies)),
        ("series".into(), Json::Object(series)),
    ]);
    let (data_path, layout_path) =
        chart::resolve_output_paths(args.get(1).map_or("", String::as_str), "fres");
    if let Some(parent) = Path::new(&data_path).parent() {
        fs::create_dir_all(parent).map_err(|err| err.to_string())?;
    }
    fs::write(data_path, data.to_compact_json()).map_err(|err| err.to_string())?;
    fs::write(layout_path, layout.to_indented_json()).map_err(|err| err.to_string())
}

fn main() {
    if let Err(error) = run(&env::args().skip(1).collect::<Vec<_>>()) {
        eprintln!("ifres: {error}");
        process::exit(1);
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn component_gaps() {
        let source = Component {
            min: f64::NEG_INFINITY,
            max: f64::INFINITY,
            data: vec![0.0, f64::NAN, 1.25],
        };
        assert_eq!(
            component(&source).to_compact_json(),
            r#"{"min":null,"max":null,"data":[0,null,1.25]}"#
        );
    }
}
