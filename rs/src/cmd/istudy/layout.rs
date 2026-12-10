//! Merge opaque viewer options over the automatic layout.
use crate::study::StrictJson;

fn tool_option(key: &str) -> bool {
    matches!(
        key,
        "pricePaneHeight" | "indicatorPaneHeight" | "heatmapPaneHeight" | "interpolation"
    )
}

pub fn viewer_options(entries: &[(String, StrictJson)]) -> Result<StrictJson, String> {
    for (key, value) in entries {
        if matches!(key.as_str(), "pricePane" | "navigationPane")
            && !matches!(value, StrictJson::Object(_) | StrictJson::Null)
        {
            return Err(format!("layout.{key} must be an object or null"));
        }
        if key == "indicatorPanes" && !matches!(value, StrictJson::Null) {
            let StrictJson::Array(panes) = value else {
                return Err("layout.indicatorPanes must be an array or null".into());
            };
            for (i, pane) in panes.iter().enumerate() {
                if !matches!(pane, StrictJson::Object(_)) {
                    return Err(format!("layout.indicatorPanes[{i}] must be an object"));
                }
            }
        }
    }
    Ok(StrictJson::Object(
        entries
            .iter()
            .filter(|(key, _)| !tool_option(key))
            .cloned()
            .collect(),
    ))
}

pub fn merge_layout(mut base: StrictJson, patch: &StrictJson, context: &str) -> StrictJson {
    let (StrictJson::Object(before), StrictJson::Object(after)) = (&mut base, patch) else {
        return patch.clone();
    };
    for (key, value) in after {
        let Some((_, original)) = before.iter_mut().find(|(name, _)| name == key) else {
            before.push((key.clone(), value.clone()));
            continue;
        };
        if let (StrictJson::Array(items), StrictJson::Array(additions)) = (&mut *original, value) {
            if context == "root" && key == "indicatorPanes" {
                for (i, pane) in additions.iter().enumerate() {
                    if i < items.len() {
                        items[i] = merge_layout(items[i].clone(), pane, "pane");
                    } else {
                        items.push(pane.clone());
                    }
                }
                continue;
            }
            if context == "pane"
                && matches!(
                    key.as_str(),
                    "series" | "annotations" | "lines" | "bands" | "lineAreas" | "horizontals"
                )
            {
                for item in additions {
                    if key != "series" || !items.contains(item) {
                        items.push(item.clone());
                    }
                }
                continue;
            }
        }
        let child = if context == "root" && matches!(key.as_str(), "pricePane" | "navigationPane") {
            "pane"
        } else {
            "other"
        };
        *original = merge_layout(original.clone(), value, child);
    }
    base
}
