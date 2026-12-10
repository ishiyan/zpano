"""Merge viewer options into the generated study layout."""
from copy import deepcopy
from typing import Any

TOOL_LAYOUT_OPTIONS = {"pricePaneHeight", "indicatorPaneHeight", "heatmapPaneHeight", "interpolation"}
_ADDITIVE_ARRAYS = {"annotations", "lines", "bands", "lineAreas", "horizontals"}


def viewer_options(raw: dict[str, Any]) -> dict[str, Any]:
    for key in ("pricePane", "navigationPane"):
        if raw.get(key) is not None and not isinstance(raw[key], dict):
            raise ValueError(f"layout.{key} must be an object or null")
    panes = raw.get("indicatorPanes")
    if panes is not None:
        if not isinstance(panes, list):
            raise ValueError("layout.indicatorPanes must be an array or null")
        for i, pane in enumerate(panes):
            if not isinstance(pane, dict):
                raise ValueError(f"layout.indicatorPanes[{i}] must be an object")
    return deepcopy({key: value for key, value in raw.items() if key not in TOOL_LAYOUT_OPTIONS})


def merge_layout(base: Any, override: Any, context: str = "root") -> Any:
    if not isinstance(base, dict) or not isinstance(override, dict):
        return deepcopy(override)
    merged = deepcopy(base)
    for key, value in override.items():
        original = merged.get(key)
        if isinstance(original, list) and isinstance(value, list):
            if context == "root" and key == "indicatorPanes":
                for i, pane in enumerate(value):
                    if i < len(original):
                        original[i] = merge_layout(original[i], pane, "pane")
                    else:
                        original.append(deepcopy(pane))
                continue
            if context == "pane" and (key in _ADDITIVE_ARRAYS or key == "series"):
                for item in value:
                    if key != "series" or item not in original:
                        original.append(deepcopy(item))
                continue
        child = "pane" if context == "root" and key in ("pricePane", "navigationPane") else "other"
        merged[key] = merge_layout(original, value, child)
    return merged
