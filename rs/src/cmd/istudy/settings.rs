use std::collections::HashMap;
use std::fs;
use std::path::{Path, PathBuf};

use crate::study::{StrictJson, StudyConfig, parse_study_settings};

pub fn load_study_settings(settings_path: &str) -> Result<(StudyConfig, PathBuf), String> {
    let mut layers = Vec::new();
    let mut seen = HashMap::new();
    let mut data_settings_path = None;
    let mut path = PathBuf::from(settings_path);
    let mut merged = loop {
        let raw = fs::read_to_string(&path)
            .map_err(|err| format!("read settings \"{}\": {err}", path.display()))?;
        let json = StrictJson::parse(&raw).map_err(|err| format!("{}: {err}", path.display()))?;
        let StrictJson::Object(mut layer) = json else {
            return Err(format!(
                "{}: decode config: top-level JSON value must be an object",
                path.display()
            ));
        };

        let include_index = layer.iter().position(|(key, _)| key == "include");
        if !layers.is_empty() || include_index.is_some() {
            let canonical = fs::canonicalize(&path)
                .map_err(|err| format!("resolve settings \"{}\": {err}", path.display()))?;
            if let Some(earlier) = seen.insert(canonical, path.clone()) {
                return Err(format!(
                    "{settings_path}: include cycle: \"{}\" refers to settings already loaded as \"{}\"",
                    path.display(),
                    earlier.display()
                ));
            }
        }

        if data_settings_path.is_none()
            && let Some((_, StrictJson::Object(data))) = layer.iter().find(|(key, _)| key == "data")
            && data.iter().any(|(key, _)| key == "file")
        {
            data_settings_path = Some(path.clone());
        }
        let Some(index) = include_index else {
            break layer;
        };
        let (_, include) = layer.remove(index);
        let StrictJson::Str(include) = include else {
            return Err(format!(
                "{}: include must be a nonblank path string",
                path.display()
            ));
        };
        if include.trim_matches([' ', '\t', '\r', '\n']).is_empty() {
            return Err(format!(
                "{}: include must be a nonblank path string",
                path.display()
            ));
        }
        layers.push(layer);
        path = path.parent().unwrap_or(Path::new("")).join(include);
    };

    for layer in layers.into_iter().rev() {
        merge_settings(&mut merged, layer);
    }
    let cfg = parse_study_settings(&merged).map_err(|err| format!("{settings_path}: {err}"))?;
    Ok((
        cfg,
        data_settings_path.unwrap_or_else(|| PathBuf::from(settings_path)),
    ))
}

fn merge_settings(base: &mut Vec<(String, StrictJson)>, patch: Vec<(String, StrictJson)>) {
    for (key, value) in patch {
        let Some((_, before)) = base.iter_mut().find(|(name, _)| *name == key) else {
            base.push((key, value));
            continue;
        };
        match (before, value) {
            (StrictJson::Object(before), StrictJson::Object(after)) => {
                merge_settings(before, after)
            }
            (before, value) => *before = value,
        }
    }
}
