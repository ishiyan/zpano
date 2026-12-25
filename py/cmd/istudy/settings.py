from __future__ import annotations

import os
from typing import Any

from .study import StudyConfig, decode_study_settings, parse_study_settings


def load_study_settings(settings_path: str) -> tuple[StudyConfig, str]:
    layers: list[dict[str, Any]] = []
    seen: dict[str, str] = {}
    data_settings_path: str | None = None
    path = settings_path
    while True:
        try:
            with open(path, "r", encoding="utf-8") as handle:
                layer = decode_study_settings(handle.read())
        except OSError as err:
            raise ValueError(f'read settings "{path}": {err}') from err
        except ValueError as err:
            raise ValueError(f"{path}: {err}") from err

        has_include = "include" in layer
        if layers or has_include:
            try:
                canonical = os.path.realpath(path, strict=True)
            except OSError as err:
                raise ValueError(f'resolve settings "{path}": {err}') from err
            if canonical in seen:
                raise ValueError(
                    f'{settings_path}: include cycle: "{path}" refers to settings '
                    f'already loaded as "{seen[canonical]}"'
                )
            seen[canonical] = path

        data = layer.get("data")
        if data_settings_path is None and isinstance(data, dict) and "file" in data:
            data_settings_path = path

        layers.append(layer)
        if not has_include:
            break
        include = layer.pop("include")
        if not isinstance(include, str) or not include.strip(" \t\r\n"):
            raise ValueError(f"{path}: include must be a nonblank path string")
        path = os.path.join(os.path.dirname(path), include)

    merged = layers.pop()
    for layer in reversed(layers):
        _merge_settings(merged, layer)
    try:
        cfg = parse_study_settings(merged)
    except ValueError as err:
        raise ValueError(f"{settings_path}: {err}") from err
    return cfg, data_settings_path or settings_path


def _merge_settings(base: dict[str, Any], patch: dict[str, Any]) -> None:
    for key, value in patch.items():
        before = base.get(key)
        if isinstance(before, dict) and isinstance(value, dict):
            _merge_settings(before, value)
        else:
            base[key] = value
